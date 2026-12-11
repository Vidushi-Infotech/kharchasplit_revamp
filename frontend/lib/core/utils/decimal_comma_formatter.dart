import 'package:flutter/services.dart';

/// Lets an amount be typed with a decimal comma ("12,50", the key many
/// European keyboards show) by turning it into the decimal point the app
/// reads. Put it first, before any digit filter.
class DecimalCommaFormatter extends TextInputFormatter {
  const DecimalCommaFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.text.contains(',')) return newValue;
    // Same length, so the cursor stays where it was.
    return newValue.copyWith(text: newValue.text.replaceAll(',', '.'));
  }
}
