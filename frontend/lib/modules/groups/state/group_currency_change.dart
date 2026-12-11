import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/fx/fx_repository.dart';
import '../../expenses/state/fx_rate_text.dart';

/// Server code when a group with expenses is asked to just re-label its
/// currency (it must convert or keep it).
const currencyHasAmountsCode = 'CURRENCY_HAS_AMOUNTS';

/// Today's rate between two currencies as people read it, the bigger unit
/// first: "1 EUR = ₹101.46" rather than "1 INR = €0.009856". Null when
/// rates are unavailable.
Future<String?> currencyChangeRateLine(Ref ref, String from, String to) async {
  try {
    final r = await ref
        .read(fxRepositoryProvider)
        .rate(from: from, to: to, date: DateTime.now());
    return r.rate >= 1
        ? fxRateLine(from, r.rate, to)
        : fxRateLine(to, 1 / r.rate, from);
  } catch (_) {
    return null;
  }
}

/// [currencyChangeRateLine] for widgets.
final currencyChangeRateProvider = FutureProvider.autoDispose
    .family<String?, ({String from, String to})>(
      (ref, p) => currencyChangeRateLine(ref, p.from, p.to),
    );
