import 'package:flutter/material.dart';

/// Centralized genre definitions for the comic app
/// 
/// All genres are lowercase, underscored for consistency with Firestore queries.
/// Display names are localized (Vietnamese).
class AppGenres {
  AppGenres._();

  // ==================== CONSTANTS ====================

  static const List<String> all = [
    'action',
    'adventure',
    'comedy',
    'drama',
    'fantasy',
    'historical',
    'horror',
    'isekai',
    'josei',
    'mature',
    'mystery',
    'psychological',
    'romance',
    'school',
    'sci_fi',
    'seinen',
    'shoujo',
    'shounen',
    'slice_of_life',
    'sports',
    'supernatural',
    'thriller',
    'tragedy',
  ];

  // ==================== DISPLAY NAMES ====================

  static const Map<String, String> displayNames = {
    'action': 'Hành động',
    'adventure': 'Phiêu lưu',
    'comedy': 'Hài hước',
    'drama': 'Drama',
    'fantasy': 'Fantasy',
    'historical': 'Lịch sử',
    'horror': 'Kinh dị',
    'isekai': 'Isekai',
    'josei': 'Josei',
    'mature': 'Mature',
    'mystery': ' Bí ẩn',
    'psychological': 'Tâm lý',
    'romance': 'Tình cảm',
    'school': 'Học đường',
    'sci_fi': 'Khoa học',
    'seinen': 'Seinen',
    'shoujo': 'Shoujo',
    'shounen': 'Shounen',
    'slice_of_life': 'Đời thường',
    'sports': 'Thể thao',
    'supernatural': 'Siêu nhiên',
    'thriller': 'Giật gân',
    'tragedy': 'Bi kịch',
  };

  // ==================== ICONS ====================

  static const Map<String, IconData> icons = {
    'action': Icons.flash_on,
    'adventure': Icons.explore,
    'comedy': Icons.sentiment_very_satisfied,
    'drama': Icons.theater_comedy,
    'fantasy': Icons.auto_fix_high,
    'historical': Icons.history_edu,
    'horror': Icons.bug_report,
    'isekai': Icons.swap_horiz,
    'josei': Icons.woman,
    'mature': Icons.explicit,
    'mystery': Icons.search,
    'psychological': Icons.psychology,
    'romance': Icons.favorite,
    'school': Icons.school,
    'sci_fi': Icons.science,
    'seinen': Icons.person,
    'shoujo': Icons.favorite_border,
    'shounen': Icons.whatshot,
    'slice_of_life': Icons.coffee,
    'sports': Icons.sports_soccer,
    'supernatural': Icons.auto_awesome,
    'thriller': Icons.warning,
    'tragedy': Icons.sentiment_dissatisfied,
  };

  // ==================== COLORS ====================

  static const Map<String, Color> colors = {
    'action': Color(0xFFE53935),
    'adventure': Color(0xFF43A047),
    'comedy': Color(0xFFFFB300),
    'drama': Color(0xFF8E24AA),
    'fantasy': Color(0xFF3949AB),
    'historical': Color(0xFF6D4C41),
    'horror': Color(0xFF212121),
    'isekai': Color(0xFF00ACC1),
    'josei': Color(0xFFD81B60),
    'mature': Color(0xFF424242),
    'mystery': Color(0xFF5E35B1),
    'psychological': Color(0xFF00897B),
    'romance': Color(0xFFFF5252),
    'school': Color(0xFF1E88E5),
    'sci_fi': Color(0xFF00BCD4),
    'seinen': Color(0xFF757575),
    'shoujo': Color(0xFFF48FB1),
    'shounen': Color(0xFFFF6D00),
    'slice_of_life': Color(0xFF8BC34A),
    'sports': Color(0xFF4CAF50),
    'supernatural': Color(0xFF7C4DFF),
    'thriller': Color(0xFFD32F2F),
    'tragedy': Color(0xFF795548),
  };

  // ==================== CATEGORIES ====================

  /// Popular genres for quick selection (home screen, etc.)
  static const List<String> popular = [
    'action',
    'romance',
    'comedy',
    'fantasy',
    'school',
    'drama',
  ];

  /// Genres suitable for all ages
  static const List<String> safeForAll = [
    'action',
    'adventure',
    'comedy',
    'fantasy',
    'romance',
    'school',
    'slice_of_life',
    'sports',
  ];

  // ==================== HELPERS ====================

  /// Get display name for a genre
  static String getDisplayName(String genre) {
    return displayNames[genre.toLowerCase()] ?? genre;
  }

  /// Get icon for a genre
  static IconData getIcon(String genre) {
    return icons[genre.toLowerCase()] ?? Icons.category;
  }

  /// Get color for a genre
  static Color getColor(String genre) {
    return colors[genre.toLowerCase()] ?? Colors.grey;
  }

  /// Check if genre is valid
  static bool isValid(String genre) {
    return all.contains(genre.toLowerCase());
  }

  /// Normalize genre string to valid genre
  /// Returns the normalized genre or null if no match found
  static String? normalize(String input) {
    if (input.isEmpty) return null;

    final normalized = input.toLowerCase().trim();

    // Direct match
    if (all.contains(normalized)) {
      return normalized;
    }

    // Check alias map
    if (_aliasMap.containsKey(normalized)) {
      return _aliasMap[normalized];
    }

    return null;
  }

  /// Normalize a list of genres, filtering out invalid ones
  static List<String> normalizeList(List<String> inputs) {
    final result = <String>{};
    for (final input in inputs) {
      final normalized = normalize(input);
      if (normalized != null) {
        result.add(normalized);
      }
    }
    return result.toList();
  }

  /// Validate that all genres in list are valid
  static bool validateList(List<String> genres) {
    if (genres.isEmpty) return false;
    return genres.every((g) => isValid(g));
  }

  /// Get all genres as selectable items for UI
  static List<GenreItem> getAllAsItems() {
    return all.map((genre) => GenreItem(
      id: genre,
      name: getDisplayName(genre),
      icon: getIcon(genre),
      color: getColor(genre),
    )).toList();
  }

  /// Get popular genres as selectable items
  static List<GenreItem> getPopularAsItems() {
    return popular.map((genre) => GenreItem(
      id: genre,
      name: getDisplayName(genre),
      icon: getIcon(genre),
      color: getColor(genre),
    )).toList();
  }

  // ==================== ALIAS MAP ====================

  /// Map common variations/spellings to standard genres
  /// This handles legacy data and user input variations
  static const Map<String, String> _aliasMap = {
    // Vietnamese
    'hanh dong': 'action',
    'hành động': 'action',
    'hanh-dong': 'action',
    'tinh cam': 'romance',
    'tình cảm': 'romance',
    'tinh-cam': 'romance',
    'love': 'romance',
    'hai huoc': 'comedy',
    'hài hước': 'comedy',
    'hai-huoc': 'comedy',
    'drama': 'drama',
    'fantasy': 'fantasy',
    'giai tri': 'comedy',
    'giải trí': 'comedy',
    'lich su': 'historical',
    'lịch sử': 'historical',
    'historical': 'historical',
    'kinh di': 'horror',
    'kinh dị': 'horror',
    'horror': 'horror',
    'isekai': 'isekai',
    'josei': 'josei',
    'mature': 'mature',
    'bi an': 'mystery',
    'bí ẩn': 'mystery',
    'mystery': 'mystery',
    'tam ly': 'psychological',
    'tâm lý': 'psychological',
    'psychological': 'psychological',
    'school': 'school',
    'hoc duong': 'school',
    'học đường': 'school',
    'khoa hoc': 'sci_fi',
    'khoa học': 'sci_fi',
    'science fiction': 'sci_fi',
    'sci-fi': 'sci_fi',
    'seinen': 'seinen',
    'shoujo': 'shoujo',
    'shounen': 'shounen',
    'doi thuong': 'slice_of_life',
    'đời thường': 'slice_of_life',
    'slice of life': 'slice_of_life',
    'the thao': 'sports',
    'thể thao': 'sports',
    'sports': 'sports',
    'sieu nhien': 'supernatural',
    'siêu nhiên': 'supernatural',
    'supernatural': 'supernatural',
    'giat gan': 'thriller',
    'giật gân': 'thriller',
    'thriller': 'thriller',
    'bi kich': 'tragedy',
    'bi kịch': 'tragedy',
    'tragedy': 'tragedy',
    'adventure': 'adventure',
    'phieu luu': 'adventure',
    'phiêu lưu': 'adventure',

    // English variations
    'act': 'action',
    'fighting': 'action',
    'fight': 'action',
    'romance': 'romance',
    'romantic': 'romance',
    'comedic': 'comedy',
    'humor': 'comedy',
    'comic': 'comedy',
    'dramatic': 'drama',
    'magical': 'fantasy',
    'history': 'historical',
    'hist': 'historical',
    'scary': 'horror',
    'another world': 'isekai',
    'reincarnation': 'isekai',
    'psycho': 'psychological',
    'psych': 'psychological',
    'school life': 'school',
    'science': 'sci_fi',
    'slice': 'slice_of_life',
    'daily life': 'slice_of_life',
    'magic': 'fantasy',
    'action adventure': 'action',
    'martial arts': 'action',
    'martial': 'action',
  };

  // ==================== MIGRATION HELPERS ====================

  /// Get all unique aliases for a genre (for migration UI)
  static List<String> getAliasesFor(String genre) {
    return _aliasMap.entries
        .where((e) => e.value == genre)
        .map((e) => e.key)
        .toList();
  }

  /// Count how many times each alias appears in legacy data
  /// This is useful for migration planning
  static Map<String, int> countAliasUsage(Map<String, String> legacyData) {
    final counts = <String, int>{};
    for (final value in legacyData.values) {
      final normalized = value.toLowerCase().trim();
      counts[normalized] = (counts[normalized] ?? 0) + 1;
    }
    return counts;
  }
}

/// Data class for genre UI items
class GenreItem {
  final String id;
  final String name;
  final IconData icon;
  final Color color;

  const GenreItem({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GenreItem && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
