/// `GET /users/:id/reports?period=` — the Reports screen's figures, all in
/// [currency] (the user's home currency). "Spent" is the user's own share
/// of expenses; "paid" is what they put down.
class UserReport {
  const UserReport({
    required this.period,
    required this.currency,
    required this.approx,
    required this.bucket,
    required this.summary,
    required this.categories,
    required this.trend,
    required this.weekdays,
    required this.groups,
    required this.topPeople,
    required this.topExpenses,
    required this.settledPaid,
    required this.settledReceived,
    required this.youOwe,
    required this.owedToYou,
  });

  final String period;
  final String currency;

  /// Some groups' amounts were converted at today's rate.
  final bool approx;

  /// 'day' (month view) or 'month' (3 / 12 months): what one trend bar is.
  final String bucket;
  final ReportSummary summary;
  final List<ReportCategory> categories;
  final List<ReportTrendPoint> trend;

  /// Your share by weekday, Monday first (7 values).
  final List<double> weekdays;
  final List<ReportGroup> groups;
  final List<ReportPerson> topPeople;
  final List<ReportExpense> topExpenses;

  /// Payments made / received in the period.
  final double settledPaid;
  final double settledReceived;

  /// Outstanding now (not tied to the period).
  final double youOwe;
  final double owedToYou;

  bool get isEmpty => summary.spent <= 0 && summary.paid <= 0;

  factory UserReport.fromJson(Map<String, dynamic> j) {
    final s = _map(j['summary']);
    final settled = _map(j['settlements']);
    final weekdays = [for (final v in _list(j['weekdays'])) _d(v)];
    return UserReport(
      period: _s(j['period'], 'month'),
      currency: _s(j['currency'] ?? j['balanceCurrency'], 'INR'),
      approx: j['approx'] == true || j['balancesApprox'] == true,
      bucket: _s(_map(j['window'])['bucket'], 'day'),
      summary: ReportSummary(
        spent: _d(s['spent'] ?? j['totalSpending']),
        prevSpent: _d(s['prevSpent']),
        changePercent: _dn(s['changePercent']),
        paid: _d(s['paid']),
        expenseCount: _d(s['expenseCount']).round(),
        avgPerDay: _d(s['avgPerDay']),
        avgPerExpense: _d(s['avgPerExpense']),
        busiestKey: _map(s['busiest'])['key']?.toString(),
        busiestAmount: _d(_map(s['busiest'])['spent']),
      ),
      categories: [
        for (final c in _list(j['categories']))
          ReportCategory(
            id: _s(_map(c)['category'], 'other'),
            amount: _d(_map(c)['amount']),
            count: _d(_map(c)['count']).round(),
            percent: _d(_map(c)['percent']),
            prevAmount: _d(_map(c)['prevAmount']),
            changePercent: _dn(_map(c)['changePercent']),
          ),
      ],
      trend: [
        for (final t in _list(j['trend']))
          ReportTrendPoint(
            key: _s(_map(t)['key'], ''),
            spent: _d(_map(t)['spent']),
            paid: _d(_map(t)['paid']),
          ),
      ],
      weekdays: weekdays.length == 7 ? weekdays : List.filled(7, 0),
      groups: [
        for (final g in _list(j['groups']))
          ReportGroup(
            id: _s(_map(g)['groupId'], ''),
            name: _s(_map(g)['name'], ''),
            isDirect: _map(g)['isDirect'] == true,
            spent: _d(_map(g)['spent']),
            paid: _d(_map(g)['paid']),
            count: _d(_map(g)['count']).round(),
          ),
      ],
      topPeople: [
        for (final p in _list(j['topPeople']))
          ReportPerson(
            id: _s(_map(p)['userId'], ''),
            name: _s(_map(p)['name'], ''),
            count: _d(_map(p)['count']).round(),
            amount: _d(_map(p)['amount']),
          ),
      ],
      topExpenses: [
        for (final x in _list(j['topExpenses']))
          ReportExpense(
            id: _s(_map(x)['id'], ''),
            description: _s(_map(x)['description'], ''),
            category: _s(_map(x)['category'], 'other'),
            date: DateTime.tryParse(_s(_map(x)['date'], '')),
            groupName: _s(_map(x)['groupName'], ''),
            amount: _d(_map(x)['amount']),
            total: _d(_map(x)['total']),
          ),
      ],
      settledPaid: _d(settled['paid']),
      settledReceived: _d(settled['received']),
      youOwe: _d(j['youOwe']),
      owedToYou: _d(j['owedToYou']),
    );
  }
}

class ReportSummary {
  const ReportSummary({
    required this.spent,
    required this.prevSpent,
    required this.changePercent,
    required this.paid,
    required this.expenseCount,
    required this.avgPerDay,
    required this.avgPerExpense,
    required this.busiestKey,
    required this.busiestAmount,
  });

  final double spent;
  final double prevSpent;

  /// vs the period before; null when there was nothing then.
  final double? changePercent;
  final double paid;
  final int expenseCount;
  final double avgPerDay;
  final double avgPerExpense;

  /// Trend key ('2026-12-03' or '2026-12') of the biggest bar.
  final String? busiestKey;
  final double busiestAmount;
}

class ReportCategory {
  const ReportCategory({
    required this.id,
    required this.amount,
    required this.count,
    required this.percent,
    required this.prevAmount,
    required this.changePercent,
  });

  final String id;
  final double amount;
  final int count;
  final double percent;
  final double prevAmount;
  final double? changePercent;
}

class ReportTrendPoint {
  const ReportTrendPoint({
    required this.key,
    required this.spent,
    required this.paid,
  });

  /// '2026-12-03' (day) or '2026-12' (month).
  final String key;
  final double spent;
  final double paid;
}

class ReportGroup {
  const ReportGroup({
    required this.id,
    required this.name,
    required this.isDirect,
    required this.spent,
    required this.paid,
    required this.count,
  });

  final String id;
  final String name;
  final bool isDirect;
  final double spent;
  final double paid;
  final int count;
}

class ReportPerson {
  const ReportPerson({
    required this.id,
    required this.name,
    required this.count,
    required this.amount,
  });

  final String id;
  final String name;

  /// Expenses shared with you in the period, and their share of them.
  final int count;
  final double amount;
}

class ReportExpense {
  const ReportExpense({
    required this.id,
    required this.description,
    required this.category,
    required this.date,
    required this.groupName,
    required this.amount,
    required this.total,
  });

  final String id;
  final String description;
  final String category;
  final DateTime? date;
  final String groupName;

  /// Your share, and the whole bill.
  final double amount;
  final double total;
}

Map<String, dynamic> _map(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : const {};
List<Object?> _list(Object? v) => v is List ? v : const [];
String _s(Object? v, String fallback) =>
    v == null || v.toString().isEmpty ? fallback : v.toString();
double _d(Object? v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
double? _dn(Object? v) => v == null ? null : _d(v);
