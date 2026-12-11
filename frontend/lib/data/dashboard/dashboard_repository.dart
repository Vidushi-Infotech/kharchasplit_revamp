import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../models/expense_model.dart';

class DashboardApiException implements Exception {
  DashboardApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// "You're owed / you owe" in one currency.
class CurrencyTotals {
  const CurrencyTotals({
    required this.currency,
    required this.youAreOwed,
    required this.youOwe,
  });

  final String currency;
  final double youAreOwed;
  final double youOwe;
}

class DashboardSummary {
  const DashboardSummary({
    required this.youAreOwed,
    required this.youOwe,
    required this.totalBalance,
    required this.recentExpenses,
    this.currency,
    this.approx = false,
    this.byCurrency = const [],
  });

  final double youAreOwed;
  final double youOwe;
  final double totalBalance;
  final List<ExpenseModel> recentExpenses;

  /// The currency of the three totals (the user's home currency); null
  /// from servers before multi-currency (rupees).
  final String? currency;

  /// Groups in other currencies were converted at today's rate.
  final bool approx;

  /// The same totals before converting, one per currency.
  final List<CurrencyTotals> byCurrency;

  static const empty = DashboardSummary(
    youAreOwed: 0,
    youOwe: 0,
    totalBalance: 0,
    recentExpenses: <ExpenseModel>[],
  );
}

class DashboardRepository {
  DashboardRepository(this._client);
  final ApiClient _client;

  Future<DashboardSummary> getForUser(
    String userId, {
    int recentLimit = 10,
  }) async {
    final res = await _client.dio.get(
      '/users/$userId/dashboard',
      queryParameters: {'recentLimit': recentLimit},
    );
    final data = _ensureSuccess(res);
    final rawExpenses = data['recentExpenses'];
    final expenses = rawExpenses is List
        ? rawExpenses
              .whereType<Map<String, dynamic>>()
              .map(ExpenseModel.fromJson)
              .toList()
        : <ExpenseModel>[];
    return DashboardSummary(
      youAreOwed: (data['youAreOwed'] as num?)?.toDouble() ?? 0,
      youOwe: (data['youOwe'] as num?)?.toDouble() ?? 0,
      totalBalance: (data['totalBalance'] as num?)?.toDouble() ?? 0,
      recentExpenses: expenses,
      currency: data['currency'] as String?,
      approx: data['approx'] == true,
      byCurrency: [
        for (final c in (data['byCurrency'] as List?) ?? const [])
          if (c is Map)
            CurrencyTotals(
              currency: c['currency'] as String? ?? 'INR',
              youAreOwed: (c['youAreOwed'] as num?)?.toDouble() ?? 0,
              youOwe: (c['youOwe'] as num?)?.toDouble() ?? 0,
            ),
      ],
    );
  }

  Map<String, dynamic> _ensureSuccess(Response res) {
    final body = res.data;
    if (body is! Map || body['success'] != true) {
      final msg =
          (body is Map ? body['error'] : null)?.toString() ??
          'Request failed (status ${res.statusCode})';
      throw DashboardApiException(msg, statusCode: res.statusCode);
    }
    final data = body['data'];
    if (data is! Map<String, dynamic>) {
      throw DashboardApiException('Malformed dashboard response');
    }
    return data;
  }
}

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.watch(apiClientProvider));
});
