import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import 'report_models.dart';

export 'report_models.dart';

class ReportsApiException implements Exception {
  ReportsApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ReportsRepository {
  ReportsRepository(this._client);
  final ApiClient _client;

  /// [period]: 'month', 'quarter' (last 3 months) or 'year' (last 12).
  Future<UserReport> getForUser(
    String userId, {
    String period = 'month',
  }) async {
    final res = await _client.dio.get(
      '/users/$userId/reports',
      queryParameters: {'period': period},
    );
    final body = res.data;
    if (body is! Map || body['success'] != true) {
      final msg =
          (body is Map ? body['error'] : null)?.toString() ??
          'Request failed (status ${res.statusCode})';
      throw ReportsApiException(msg, statusCode: res.statusCode);
    }
    final data = body['data'];
    if (data is! Map) {
      throw ReportsApiException('Malformed response: expected object in data');
    }
    return UserReport.fromJson(data.cast<String, dynamic>());
  }
}

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository(ref.watch(apiClientProvider));
});
