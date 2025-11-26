import 'package:flutter/material.dart';
import '../data/models/reading_theme.dart';

class AppColors {
  static const primary = Color(0xFF6C5CE7);
  static const accent = Color(0xFFFF7675);
  static const background = Color(0xFFF5F6FA);

  // Reading theme colors for text-based chapters
  // Light theme
  static const readingLightBackground = Color(0xFFFFFFFF);
  static const readingLightText = Color(0xFF000000);

  // Sepia theme (warm, book-like)
  static const readingSepiaBackground = Color(0xFFF4E4BC);
  static const readingSepiaText = Color(0xFF5C4A37);

  // Dark theme
  static const readingDarkBackground = Color(0xFF1E1E1E);
  static const readingDarkText = Color(0xFFE0E0E0);

  /// Get background color for a reading theme
  static Color getReadingBackgroundColor(ReadingTheme theme) {
    switch (theme) {
      case ReadingTheme.light:
        return readingLightBackground;
      case ReadingTheme.sepia:
        return readingSepiaBackground;
      case ReadingTheme.dark:
        return readingDarkBackground;
    }
  }

  /// Get text color for a reading theme
  static Color getReadingTextColor(ReadingTheme theme) {
    switch (theme) {
      case ReadingTheme.light:
        return readingLightText;
      case ReadingTheme.sepia:
        return readingSepiaText;
      case ReadingTheme.dark:
        return readingDarkText;
    }
  }

  /// Get control bar color (for top/bottom bars) based on reading theme
  static Color getReadingControlColor(ReadingTheme theme) {
    return getReadingBackgroundColor(theme).withOpacity(0.8);
  }

  /// Get icon color for controls based on reading theme
  static Color getReadingIconColor(ReadingTheme theme) {
    switch (theme) {
      case ReadingTheme.light:
        return Colors.black87;
      case ReadingTheme.sepia:
        return readingSepiaText;
      case ReadingTheme.dark:
        return Colors.white;
    }
  }

  /// Get secondary text color (for chapter names, etc.) based on reading theme
  static Color getReadingSecondaryTextColor(ReadingTheme theme) {
    switch (theme) {
      case ReadingTheme.light:
        return Colors.black54;
      case ReadingTheme.sepia:
        return readingSepiaText.withOpacity(0.7);
      case ReadingTheme.dark:
        return Colors.white70;
    }
  }
}
