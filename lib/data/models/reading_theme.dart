/// Reading theme enum for text-based chapters
enum ReadingTheme {
  light,
  sepia,
  dark,
}

/// Extension to get theme display name
extension ReadingThemeExtension on ReadingTheme {
  String get displayName {
    switch (this) {
      case ReadingTheme.light:
        return 'Light';
      case ReadingTheme.sepia:
        return 'Sepia';
      case ReadingTheme.dark:
        return 'Dark';
    }
  }
}

