import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'number_to_vietnamese_words.dart';

class VndCurrencyWord extends TextInputFormatter {
  final NumberFormat _numberFormat = NumberFormat('#,###', 'vi_VN');
  static const String _currencySuffix = ' ₫';
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Handle empty input
    if (newValue.text.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Extract only digits from the input
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^\d]'), '');

    // If no digits, return empty
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Parse to integer
    final numericValue = int.tryParse(digitsOnly);
    if (numericValue == null) {
      return oldValue;
    }

    // Format the number with thousand separators
    final formattedNumber = _numberFormat.format(numericValue);
    String _vietnameseWords = NumberToVietnameseWords.convert(numericValue) + ' đồng';
    // Combine with currency suffix
    final formattedText = '(' + _vietnameseWords + ')';

    // Calculate cursor position (always before " ₫")
    // Cursor should be at the end of the number part
    final cursorPosition = formattedNumber.length;

    return TextEditingValue(
      text: formattedText,
      selection: TextSelection.collapsed(offset: cursorPosition),
    );
  }

  /// Extract numeric value from formatted text
  static int? getNumericValue(String formattedText) {
    final digitsOnly = formattedText.replaceAll(RegExp(r'[^\d]'), '');
    return int.tryParse(digitsOnly);
  }

  /// Format a numeric value to VND currency string
  static String formatAmount(int amount) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return '${formatter.format(amount)} ₫';
  }
}

