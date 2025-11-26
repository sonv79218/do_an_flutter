import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Controller for managing app theme state and persistence
class ThemeController extends ChangeNotifier {
  static const String _keyThemeMode = 'theme_mode';
  
  ThemeMode _themeMode = ThemeMode.system;
  bool _isInitialized = false;

  ThemeMode get themeMode => _themeMode;
  
  /// Check if theme is currently dark (considering system mode)
  bool get isDarkMode {
    if (_themeMode == ThemeMode.dark) return true;
    if (_themeMode == ThemeMode.light) return false;
    // For system mode, we can't determine without BuildContext
    // This will be handled in the widget
    return false;
  }

  ThemeController() {
    _loadThemeMode();
  }

  /// Load theme mode from SharedPreferences
  Future<void> _loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final themeModeString = prefs.getString(_keyThemeMode);
      
      if (themeModeString != null) {
        _themeMode = _parseThemeMode(themeModeString);
      }
    } catch (e) {
      // Use default system mode on error
      _themeMode = ThemeMode.system;
    }
    
    _isInitialized = true;
    notifyListeners();
  }

  /// Parse theme mode from string
  ThemeMode _parseThemeMode(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  /// Save theme mode to SharedPreferences
  Future<void> _saveThemeMode(ThemeMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String value;
      switch (mode) {
        case ThemeMode.light:
          value = 'light';
          break;
        case ThemeMode.dark:
          value = 'dark';
          break;
        case ThemeMode.system:
        default:
          value = 'system';
          break;
      }
      await prefs.setString(_keyThemeMode, value);
    } catch (e) {
      // Silently handle error - theme will still work for current session
    }
  }

  /// Set theme to light mode
  Future<void> setLight() async {
    _themeMode = ThemeMode.light;
    await _saveThemeMode(_themeMode);
    notifyListeners();
  }

  /// Set theme to dark mode
  Future<void> setDark() async {
    _themeMode = ThemeMode.dark;
    await _saveThemeMode(_themeMode);
    notifyListeners();
  }

  /// Set theme to system mode
  Future<void> setSystem() async {
    _themeMode = ThemeMode.system;
    await _saveThemeMode(_themeMode);
    notifyListeners();
  }

  /// Toggle between light and dark mode (ignores system mode)
  /// If currently system, switches to dark
  Future<void> toggleTheme() async {
    if (_themeMode == ThemeMode.light) {
      await setDark();
    } else if (_themeMode == ThemeMode.dark) {
      await setLight();
    } else {
      // If system mode, switch to dark
      await setDark();
    }
  }
  
  /// Check if controller is initialized
  bool get isInitialized => _isInitialized;
}
