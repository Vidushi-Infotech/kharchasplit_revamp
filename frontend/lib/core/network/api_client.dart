import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/api_config.dart';
import '../services/connectivity_service.dart';
import '../services/token_storage.dart';
import '../state/connectivity_provider.dart';
import '../outbox/outbox_interceptor.dart';
import 'cache_interceptor.dart';
import 'offline_interceptor.dart';
import 'request_meta_interceptor.dart';
import 'retry_interceptor.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    ref.read(tokenStorageProvider),
    ref.read(connectivityServiceProvider),
  );
  ref.onDispose(client.dispose);
  return client;
});

/// How a token refresh went.
enum RefreshResult {
  ok,

  /// The server refused the refresh token: the session is over.
  rejected,

  /// No answer (network, timeout) or a server error: try again later.
  failed,
}

/// Whether a /auth/refresh status means the session is over (the server
/// looked at the token and said no), rather than a failure to ask.
bool refreshRejected(int? status) =>
    status == 400 || status == 401 || status == 403;

class ApiClient {
  ApiClient(this.tokens, this._connectivity) {
    dio = Dio(_baseOptions());
    _installCertificatePinning();
    // Offline read cache: stores good GET responses and answers from them
    // while the device is offline (before the offline interceptor rejects).
    dio.interceptors.add(CacheInterceptor(tokens, _connectivity));
    // Offline writes (expenses, payments) go to the outbox instead of
    // failing; also edits of expenses that only exist in the outbox.
    dio.interceptors.add(OutboxInterceptor(tokens, _connectivity));
    // Offline interceptor runs next so requests fail fast and don't
    // bother going through the auth interceptor while we're offline.
    dio.interceptors.add(OfflineInterceptor(_connectivity));
    // Version header + Idempotency-Key. Before the retry interceptor, so a
    // retried create carries the same key as the first attempt.
    dio.interceptors.add(RequestMetaInterceptor());
    // Transient-failure retry for GETs and idempotent creates. Sits before auth so a retried
    // request goes back through the auth interceptor and picks up a
    // refreshed token if one landed in between.
    dio.interceptors.add(RetryInterceptor(dio));
    dio.interceptors.add(_AuthInterceptor(this));
    // Last: a GET that still failed for lack of a connection (after the
    // retries) is answered from the offline cache when possible.
    dio.interceptors.add(CacheFallbackInterceptor());
    // …and a write that failed for lack of a connection goes to the outbox.
    dio.interceptors.add(OutboxFallbackInterceptor(tokens));
  }

  /// Shared by the main client and the token-refresh client so both get
  /// the same timeouts. `validateStatus < 500` means 4xx arrive as normal
  /// responses (handled per-repository via the `{success, error}` envelope)
  /// and only 5xx / transport failures become [DioException]s.
  static BaseOptions _baseOptions() => BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        sendTimeout: ApiConfig.sendTimeout,
        contentType: 'application/json',
        responseType: ResponseType.json,
        validateStatus: (s) => s != null && s < 500,
      );

  final ConnectivityService _connectivity;

  /// Wire SHA-256 certificate pinning into the underlying HttpClient.
  /// No-op when [ApiConfig.certPinSha256] is empty (dev / staging) or when
  /// the base URL is plaintext HTTP (localhost). When pins are configured
  /// and the served leaf cert's SHA-256 doesn't match any pin, the request
  /// fails before any bytes are exchanged — defeats CA-trust-store / MITM
  /// attacks even on hostile networks or compromised devices.
  void _installCertificatePinning() {
    final pins = ApiConfig.certPinSha256
        .map((p) => p.toLowerCase())
        .toSet();
    if (pins.isEmpty) return;
    if (!ApiConfig.baseUrl.startsWith('https://')) return;

    final adapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        client.badCertificateCallback = (cert, host, port) {
          // Reach this when the system trust store would normally reject;
          // pinning is the additional defence.
          final fingerprint = sha256.convert(cert.der).toString().toLowerCase();
          return pins.contains(fingerprint);
        };
        return client;
      },
      validateCertificate: (cert, host, port) {
        if (cert == null) return false;
        final fingerprint = sha256.convert(cert.der).toString().toLowerCase();
        return pins.contains(fingerprint);
      },
    );
    dio.httpClientAdapter = adapter;
  }

  late final Dio dio;
  final TokenStorage tokens;
  final _unauthorizedController = StreamController<void>.broadcast();
  Completer<RefreshResult>? _refreshing;

  Stream<void> get onUnauthorized => _unauthorizedController.stream;

  Future<RefreshResult> refreshAccessToken() {
    if (_refreshing != null) return _refreshing!.future;
    final completer = Completer<RefreshResult>();
    _refreshing = completer;
    _doRefresh().then((result) {
      completer.complete(result);
    }).whenComplete(() {
      _refreshing = null;
    });
    return completer.future;
  }

  /// Must never throw: [refreshAccessToken] completes its shared completer
  /// from this future's value, so an uncaught error (e.g. secure storage
  /// failing) would leave every request that is waiting on the refresh
  /// hanging forever.
  ///
  /// Only the server saying no to the refresh token ([RefreshResult.rejected]:
  /// signed out elsewhere, removed in Sessions, unused for a year) ends
  /// the session. A slow or missing network, a timeout or a server error
  /// is [RefreshResult.failed]: the session stays and the next request
  /// tries again — it used to sign people out.
  Future<RefreshResult> _doRefresh() async {
    try {
      final refreshToken = await tokens.readRefreshToken();
      if (refreshToken == null) return RefreshResult.rejected;
      // Bare client on purpose (no auth / retry interceptors — a refresh
      // must not recurse into itself), but with the same timeouts as the
      // main client so it can't hang either.
      final res = await Dio(_baseOptions()).post(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = res.data is Map ? res.data['data'] as Map? : null;
      final newAccess = data?['accessToken'] as String?;
      if (newAccess != null) {
        await tokens.saveTokens(
          accessToken: newAccess,
          refreshToken: refreshToken,
        );
        return RefreshResult.ok;
      }
      return refreshRejected(res.statusCode)
          ? RefreshResult.rejected
          : RefreshResult.failed;
    } catch (_) {
      return RefreshResult.failed;
    }
  }

  void dispose() {
    _unauthorizedController.close();
    dio.close(force: true);
  }
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this.client);
  final ApiClient client;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await client.tokens.readAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    if (response.statusCode == 401 &&
        !response.requestOptions.path.contains('/auth/refresh') &&
        response.requestOptions.extra['_retried'] != true) {
      final result = await client.refreshAccessToken();
      if (result == RefreshResult.ok) {
        response.requestOptions.extra['_retried'] = true;
        try {
          final retry = await client.dio.fetch(response.requestOptions);
          return handler.resolve(retry);
        } on DioException catch (e) {
          return handler.reject(e);
        }
      }
      // Signed out only when the server refused the session; a failed
      // refresh (no network, server down) keeps it for the next try.
      if (result == RefreshResult.rejected) {
        await client.tokens.clear();
        client._unauthorizedController.add(null);
      }
    }
    handler.next(response);
  }
}
