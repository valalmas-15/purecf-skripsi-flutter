import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.selection.baseOffset == 0) {
      return newValue;
    }

    // Remove anything that's not a digit
    String text = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    double value = double.parse(text);

    // Indonesian locale uses dots as thousands separators
    final formatter = NumberFormat.decimalPattern('id');
    String newText = formatter.format(value);

    return newValue.copyWith(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }

  /// Utility to get double from formatted string
  static double parse(String text) {
    return double.tryParse(text.replaceAll('.', '')) ?? 0.0;
  }

  /// Utility to format value to string safely
  static String format(dynamic value) {
    if (value == null) return '0';
    double doubleValue = 0.0;
    if (value is num) {
      doubleValue = value.toDouble();
    } else if (value is String) {
      doubleValue = double.tryParse(value.replaceAll('.', '')) ?? 0.0;
    }
    return NumberFormat.decimalPattern('id').format(doubleValue);
  }
}
