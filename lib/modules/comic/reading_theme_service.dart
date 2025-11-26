import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/reading_theme.dart';

/// Service for persisting reading theme preferences
/// Follows Repository + Service pattern
class ReadingThemeService {
  static const String _keyReadingTheme = 'reading_theme';
  static const ReadingTheme _defaultTheme = ReadingTheme.light;

  /// Load saved reading theme from SharedPreferences
  Future<ReadingTheme> getReadingTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final themeString = prefs.getString(_keyReadingTheme);
      
      if (themeString == null) {
        return _defaultTheme;
      }
      
      return _parseTheme(themeString);
    } catch (e) {
      // Return default on error
      return _defaultTheme;
    }
  }

  /// Save reading theme to SharedPreferences
  Future<void> saveReadingTheme(ReadingTheme theme) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyReadingTheme, theme.name);
    } catch (e) {
      // Silently handle error - theme will still work for current session
    }
  }

  /// Parse theme from string
  ReadingTheme _parseTheme(String value) {
    switch (value) {
      case 'light':
        return ReadingTheme.light;
      case 'sepia':
        return ReadingTheme.sepia;
      case 'dark':
        return ReadingTheme.dark;
      default:
        return _defaultTheme;
    }
  }
}

