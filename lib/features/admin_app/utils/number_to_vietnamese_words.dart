/// Convert numbers to Vietnamese words
/// Example: 12353 → "Mười hai nghìn ba trăm năm mươi ba đồng"
class NumberToVietnameseWords {
  // Basic number words
  static const List<String> _ones = [
    '', 'một', 'hai', 'ba', 'bốn', 'năm', 'sáu', 'bảy', 'tám', 'chín'
  ];

  static const List<String> _teens = [
    'mười', 'mười một', 'mười hai', 'mười ba', 'mười bốn',
    'mười lăm', 'mười sáu', 'mười bảy', 'mười tám', 'mười chín'
  ];

  // Scale words
  static const List<String> _scales = [
    '', 'nghìn', 'triệu', 'tỷ', 'nghìn tỷ', 'triệu tỷ'
  ];

  /// Convert number to Vietnamese words
  /// Returns empty string for 0 or invalid input
  static String convert(int number) {
    if (number == 0) {
      return 'Không đồng';
    }

    if (number < 0) {
      return 'Âm ${convert(-number)}';
    }

    // Handle very large numbers (max 999,999,999,999,999)
    if (number > 999999999999999) {
      return 'Số quá lớn';
    }

    final result = _convertInternal(number);
    return result.isEmpty ? '' : '${_capitalize(result)} đồng';
  }

  /// Internal conversion logic
  static String _convertInternal(int number) {
    if (number == 0) return '';

    // Split into groups of 3 digits (thousands, millions, billions, etc.)
    final groups = <int>[];
    int temp = number;
    
    while (temp > 0) {
      groups.add(temp % 1000);
      temp ~/= 1000;
    }

    final parts = <String>[];
    
    for (int i = groups.length - 1; i >= 0; i--) {
      final group = groups[i];
      if (group > 0) {
        final groupText = _convertGroup(group, i == 0);
        if (groupText.isNotEmpty) {
          parts.add(groupText);
          if (i > 0 && i < _scales.length) {
            parts.add(_scales[i]);
          }
        }
      } else if (i > 0 && parts.isNotEmpty) {
        // Add "không trăm" for middle zero groups if needed
        // This is optional and depends on Vietnamese convention
      }
    }

    return parts.join(' ');
  }

  /// Convert a 3-digit group (0-999) to words
  static String _convertGroup(int number, bool isLastGroup) {
    if (number == 0) return '';

    final hundreds = number ~/ 100;
    final remainder = number % 100;
    final tens = remainder ~/ 10;
    final ones = remainder % 10;

    final parts = <String>[];

    // Hundreds
    if (hundreds > 0) {
      parts.add(_ones[hundreds]);
      parts.add('trăm');
    }

    // Tens and ones
    if (remainder > 0) {
      if (remainder < 10) {
        // 0-9: only ones
        if (hundreds > 0) {
          parts.add('lẻ');
        }
        parts.add(_convertOnes(ones, false));
      } else if (remainder < 20) {
        // 10-19: special handling
        if (remainder == 10) {
          parts.add('mười');
        } else if (remainder == 15) {
          parts.add('mười lăm');
        } else {
          parts.add('mười');
          parts.add(_convertOnes(ones, false));
        }
      } else {
        // 20-99: tens + ones
        parts.add(_convertTens(tens));
        if (ones > 0) {
          parts.add(_convertOnes(ones, tens > 1));
        }
      }
    }

    return parts.join(' ');
  }

  /// Convert tens digit to words (2-9)
  static String _convertTens(int tens) {
    if (tens == 0) return '';
    if (tens == 1) return 'mười';
    return '${_ones[tens]} mươi';
  }

  /// Convert ones digit to words (1-9)
  /// applySpecialRules: use "lăm" for 5 in tens position
  static String _convertOnes(int ones, bool applySpecialRules) {
    if (ones == 0) return '';
    if (ones == 1 && applySpecialRules) {
      return 'mốt'; // Special case: 21, 31, etc. → "hai mươi mốt"
    }
    if (ones == 5 && applySpecialRules) {
      return 'lăm'; // Special case: 25, 35, etc. → "hai mươi lăm"
    }
    return _ones[ones];
  }

  /// Capitalize first letter
  static String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  /// Format with units (useful for display)
  /// Example: 12353 → "Mười hai nghìn ba trăm năm mươi ba đồng"
  static String formatWithUnits(int number) {
    return convert(number);
  }

  /// Quick test examples
  static void test() {
    final tests = [
      0, 1, 5, 10, 11, 15, 20, 21, 25, 99,
      100, 101, 111, 115, 121, 999,
      1000, 1001, 1111, 9999,
      10000, 12353, 99999,
      100000, 123456, 999999,
      1000000, 1234567, 9999999,
      1000000000, 1234567890,
    ];

    for (final num in tests) {
      print('$num → ${convert(num)}');
    }
  }
}






