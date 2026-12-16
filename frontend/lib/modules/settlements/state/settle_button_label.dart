import '../../../core/constants/app_strings.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../models/group_model.dart';
import '../../../models/user_model.dart';

/// The Record a payment button: "Settle up" when the amount pays off all
/// you owe this person in the group, "Record" for a part payment (or when
/// we don't know the balance). [owed] > 0 = what you owe them.
String settleButtonLabel({required double? owed, required double? amount}) {
  if (owed == null || owed <= 0.004 || amount == null) {
    return AppStrings.recordLabel;
  }
  return amount >= owed - 0.004 ? AppStrings.settleUp : AppStrings.recordLabel;
}

/// The Settle up screen's bottom button: "Settle up ₹582.50" when it clears
/// what you owe them, "Record ₹200.00 payment" for a part payment, plain
/// "Settle up" before an amount is typed.
String settleSubmitLabel({
  required double? owed,
  required double? amount,
  required String currency,
}) {
  if (amount == null || amount <= 0) return AppStrings.settleUp;
  final text = CurrencyFormatter.format(amount, currency: currency);
  return settleButtonLabel(owed: owed, amount: amount) == AppStrings.settleUp
      ? AppStrings.settleUpAmount(text)
      : AppStrings.recordAmount(text);
}

/// The person being paid, from any of the shared groups' members.
UserModel? findSettleRecipient(List<GroupModel> groups, String userId) {
  for (final g in groups) {
    for (final m in g.members) {
      if (m.id == userId) return m;
    }
  }
  return null;
}
