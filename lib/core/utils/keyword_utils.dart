import 'dart:convert';

/// Utility class for generating searchable keywords from comic metadata.
/// Handles Vietnamese accent removal, synonym mapping, and keyword optimization.
class KeywordUtils {
  KeywordUtils._();

  // ==========================================================================
  // VIETNAMESE ACCENT REMOVAL MAP
  // ==========================================================================

  /// Maps Vietnamese characters with diacritics to their base equivalents.
  /// This is critical for search functionality as users may search with or
  /// without accents.
  static const Map<String, String> _vietnameseMap = {
    // Lowercase vowels with diacritics
    'à': 'a', 'ả': 'a', 'ã': 'a', 'á': 'a', 'ạ': 'a',
    'ă': 'a', 'ằ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ắ': 'a', 'ặ': 'a',
    'â': 'a', 'ầ': 'a', 'ẩ': 'a', 'ẫ': 'a', 'ấ': 'a', 'ậ': 'a',
    'è': 'e', 'ẻ': 'e', 'ẽ': 'e', 'é': 'e', 'ẹ': 'e',
    'ê': 'e', 'ề': 'e', 'ể': 'e', 'ễ': 'e', 'ế': 'e', 'ệ': 'e',
    'ì': 'i', 'ỉ': 'i', 'ĩ': 'i', 'í': 'i', 'ị': 'i',
    'ò': 'o', 'ỏ': 'o', 'õ': 'o', 'ó': 'o', 'ọ': 'o',
    'ô': 'o', 'ồ': 'o', 'ổ': 'o', 'ỗ': 'o', 'ố': 'o', 'ộ': 'o',
    'ơ': 'o', 'ờ': 'o', 'ở': 'o', 'ỡ': 'o', 'ớ': 'o', 'ợ': 'o',
    'ù': 'u', 'ủ': 'u', 'ũ': 'u', 'ú': 'u', 'ụ': 'u',
    'ư': 'u', 'ừ': 'u', 'ử': 'u', 'ữ': 'u', 'ứ': 'u', 'ự': 'u',
    'ỳ': 'y', 'ỷ': 'y', 'ỹ': 'y', 'ý': 'y', 'ỵ': 'y',
    'đ': 'd',
    // Uppercase vowels with diacritics
    'À': 'A', 'Ả': 'A', 'Ã': 'A', 'Á': 'A', 'Ạ': 'A',
    'Ă': 'A', 'Ằ': 'A', 'Ẳ': 'A', 'Ẵ': 'A', 'Ắ': 'A', 'Ặ': 'A',
    'Â': 'A', 'Ầ': 'A', 'Ẩ': 'A', 'Ẫ': 'A', 'Ấ': 'A', 'Ậ': 'A',
    'È': 'E', 'Ẻ': 'E', 'Ẽ': 'E', 'É': 'E', 'Ẹ': 'E',
    'Ê': 'E', 'Ề': 'E', 'Ể': 'E', 'Ễ': 'E', 'Ế': 'E', 'Ệ': 'E',
    'Ì': 'I', 'Ỉ': 'I', 'Ĩ': 'I', 'Í': 'I', 'Ị': 'I',
    'Ò': 'O', 'Ỏ': 'O', 'Õ': 'O', 'Ó': 'O', 'Ọ': 'O',
    'Ô': 'O', 'Ồ': 'O', 'Ổ': 'O', 'Ỗ': 'O', 'Ố': 'O', 'Ộ': 'O',
    'Ơ': 'O', 'Ờ': 'O', 'Ở': 'O', 'Ỡ': 'O', 'Ớ': 'O', 'Ợ': 'O',
    'Ù': 'U', 'Ủ': 'U', 'Ũ': 'U', 'Ú': 'U', 'Ụ': 'U',
    'Ư': 'U', 'Ừ': 'U', 'Ử': 'U', 'Ữ': 'U', 'Ứ': 'U', 'Ự': 'U',
    'Ỳ': 'Y', 'Ỷ': 'Y', 'Ỹ': 'Y', 'Ý': 'Y', 'Ỵ': 'Y',
    'Đ': 'D',
  };

  // ==========================================================================
  // ENGLISH SYNONYMS MAP
  // ==========================================================================

  /// Maps common Vietnamese phrases/words to their English equivalents.
  /// This helps users find content regardless of which language they use
  /// to search.
  static const Map<String, List<String>> _synonymMap = {
    // Adventure related
    'phieu luu': ['adventure', 'adventurous'],
    'phiêu lưu': ['adventure', 'adventurous'],
    
    // Comic related
    'truyen tranh': ['comic', 'manga', 'manhwa', 'manhua'],
    'truyện tranh': ['comic', 'manga', 'manhwa', 'manhua'],
    'tranh': ['comic', 'manga', 'manhwa', 'manhua'],
    
    // Romance related
    'tinh yeu': ['romance', 'romantic', 'love'],
    'tình yêu': ['romance', 'romantic', 'love'],
    'tinh cam': ['romance', 'romantic', 'love'],
    'tình cảm': ['romance', 'romantic', 'love'],
    'ngot ngao': ['romance', 'sweet', 'love'],
    'ngọt ngào': ['romance', 'sweet', 'love'],
    
    // School related
    'hoc duong': ['school', 'school life', 'high school'],
    'học đường': ['school', 'school life', 'high school'],
    'truong hoc': ['school', 'high school'],
    'trường học': ['school', 'high school'],
    
    // Action related
    'hanh dong': ['action', 'fight', 'fighting'],
    'hành động': ['action', 'fight', 'fighting'],
    'chien dau': ['battle', 'fight', 'fighting'],
    'chiến đấu': ['battle', 'fight', 'fighting'],
    
    // Fantasy related
    'chua tuong': ['fantasy', 'magic', 'supernatural'],
    'chúa tể': ['demon lord', 'lord', ' ruler'],
    'ky la': ['fantasy', 'fantastic', 'wonderful'],
    'kỳ lạ': ['fantasy', 'fantastic', 'wonderful'],
    'phep thuat': ['magic', 'magical', 'spell'],
    'phép thuật': ['magic', 'magical', 'spell'],
    'ma phap': ['magic', 'magical', 'mage'],
    'ma pháp': ['magic', 'magical', 'mage'],
    
    // Horror related
    'kinh di': ['horror', 'scary', 'thriller'],
    'kinh dị': ['horror', 'scary', 'thriller'],
    'rung rung': ['horror', 'creepy', 'scary'],
    'rùng rợn': ['horror', 'creepy', 'scary'],
    
    // Comedy related
    'hai huoc': ['comedy', 'funny', 'humor'],
    'hài hước': ['comedy', 'funny', 'humor'],
    'cuoi': ['comedy', 'funny', 'laugh'],
    'cười': ['comedy', 'funny', 'laugh'],
    
    // Drama related
    'kịch tính': ['drama', 'dramatic', 'intense'],
    'drama': ['drama', 'dramatic'],
    
    // Mystery related
    'bi an': ['mystery', 'secret', 'puzzle'],
    'bí ẩn': ['mystery', 'secret', 'puzzle'],
    'huyen ao': ['mystery', 'mysterious', 'supernatural'],
    'huyền ảo': ['mystery', 'mysterious', 'supernatural'],
    
    // Slice of life
    'doi song': ['life', 'daily life', 'slice of life'],
    'đời sống': ['life', 'daily life', 'slice of life'],
    'sinh hoat': ['daily life', 'routine', 'life'],
    'sinh hoạt': ['daily life', 'routine', 'life'],
    
    // Sports
    'the thao': ['sports', 'sport', 'athletic'],
    'thể thao': ['sports', 'sport', 'athletic'],
    'bong da': ['football', 'soccer', 'sports'],
    'bóng đá': ['football', 'soccer', 'sports'],
    'bong chuyen': ['volleyball', 'sports'],
    'bóng chuyền': ['volleyball', 'sports'],
    
    // Mecha
    'co khi': ['mecha', 'robot', 'mechanical'],
    'cơ khí': ['mecha', 'robot', 'mechanical'],
    'robot': ['mecha', 'robot', 'giant robot'],
    
    // Supernatural
    'supernatural': ['supernatural', 'paranormal', 'ghost'],
    'tham': ['supernatural', 'demon', 'evil'],
    'thâm': ['supernatural', 'deep', 'dark'],
    
    // Isekai / reincarnation
    'xuyen khong': ['isekai', 'transported', 'another world'],
    'xuyên không': ['isekai', 'transported', 'another world'],
    'tai sinh': ['reincarnation', 'rebirth', 'isekai'],
    'tái sinh': ['reincarnation', 'rebirth', 'isekai'],
    'meo': ['cat', 'neko'],
    'mèo': ['cat', 'neko'],
    
    // yaoi/bl/yuri/gl
    'yaoi': ['yaoi', 'boys love', 'bl'],
    'boys love': ['yaoi', 'boys love', 'bl'],
    'bl': ['yaoi', 'boys love', 'bl'],
    'yuri': ['yuri', 'girls love', 'gl'],
    'girls love': ['yuri', 'girls love', 'gl'],
    'gl': ['yuri', 'girls love', 'gl'],
    
    // Shoujo / shonen
    'shoujo': ['shoujo', 'romance', 'girls'],
    'shonen': ['shonen', 'action', 'adventure', 'boys'],
    'seinen': ['seinen', 'mature', 'adult'],
    'josei': ['josei', 'mature', 'adult'],
    
    // Full English synonyms (for when users search in English)
    'adventure': ['adventure', 'adventurous', 'phieu luu', 'phiêu lưu'],
    'romance': ['romance', 'romantic', 'love', 'tinh yeu', 'tình yêu'],
    'action': ['action', 'fight', 'fighting', 'hanh dong', 'hành động'],
    'fantasy': ['fantasy', 'magic', 'magical', 'chua tuong', 'chúa tể'],
    'horror': ['horror', 'scary', 'thriller', 'kinh di', 'kinh dị'],
    'comedy': ['comedy', 'funny', 'humor', 'hai huoc', 'hài hước'],
    'school': ['school', 'school life', 'hoc duong', 'học đường'],
    'isekai': ['isekai', 'transported', 'another world'],
    'reincarnation': ['reincarnation', 'rebirth', 'tai sinh', 'tái sinh'],
  };

  // ==========================================================================
  // PUNCTUATION AND SPECIAL CHARACTERS
  // ==========================================================================

  /// Characters to remove during keyword processing.
  /// These characters don't add meaning to search keywords.
  static const String _punctuation = '.,;:!?()[]{}"\'/\\|@#\$%^&*+=~`<>-_\r\n\t';

  // ==========================================================================
  // MAIN KEYWORD GENERATION FUNCTION
  // ==========================================================================

  /// Generates a comprehensive list of searchable keywords from comic metadata.
  ///
  /// The function:
  /// 1. Removes Vietnamese accents and converts to non-accent text
  /// 2. Lowercases everything
  /// 3. Removes punctuation
  /// 4. Generates single words and 2-word combinations
  /// 5. Adds genres and tags
  /// 6. Adds synonyms (English equivalents of Vietnamese terms)
  /// 7. Removes duplicates
  ///
  /// [title] - The comic's title (can be in Vietnamese or English)
  /// [genres] - List of genres (typically in English)
  /// [tags] - List of tags (typically in English)
  ///
  /// Returns a Set<String> of unique, searchable keywords.
  static Set<String> generateKeywords(
    String title,
    List<String> genres,
    List<String> tags,
  ) {
    final keywords = <String>{};

    // Step 1: Add genres and tags (usually already in English)
    for (final genre in genres) {
      if (genre.isNotEmpty) {
        keywords.add(genre.toLowerCase().trim());
      }
    }

    for (final tag in tags) {
      if (tag.isNotEmpty) {
        keywords.add(tag.toLowerCase().trim());
      }
    }

    // Step 2: Process title
    final processedTitle = _normalizeVietnamese(title);
    final titleWords = _splitIntoWords(processedTitle);

    // Step 3: Add single words from title (filter out short ones)
    for (final word in titleWords) {
      if (word.length >= 2) {
        keywords.add(word);
      }
    }

    // Step 4: Add 2-word combinations from title
    for (int i = 0; i < titleWords.length - 1; i++) {
      final twoWords = '${titleWords[i]} ${titleWords[i + 1]}';
      if (twoWords.length >= 4) {
        keywords.add(twoWords);
      }
    }

    // Step 5: Add synonyms for title words
    for (final word in titleWords) {
      final synonyms = _getSynonyms(word);
      keywords.addAll(synonyms);
    }

    // Step 6: Add synonyms for 2-word combinations
    for (int i = 0; i < titleWords.length - 1; i++) {
      final twoWords = '${titleWords[i]} ${titleWords[i + 1]}';
      final synonyms = _getSynonyms(twoWords);
      keywords.addAll(synonyms);
    }

    // Step 7: Process and add synonyms for genres
    for (final genre in genres) {
      final normalizedGenre = _normalizeVietnamese(genre.toLowerCase());
      final synonyms = _getSynonyms(normalizedGenre);
      keywords.addAll(synonyms);
    }

    // Step 8: Clean up final keywords
    keywords.removeWhere((keyword) =>
        keyword.length < 2 || keyword.contains('  ') || keyword.trim().isEmpty);

    // Debug: print generated keywords
    // ignore: avoid_print
    print('[KeywordUtils] Generated ${keywords.length} keywords for: $title');
    // ignore: avoid_print
    print('[KeywordUtils] Keywords: ${keywords.toList().take(10).join(', ')}...');

    return keywords;
  }

  // ==========================================================================
  // NORMALIZATION FUNCTIONS
  // ==========================================================================

  /// Converts Vietnamese text with diacritics to plain text without accents.
  ///
  /// Example:
  /// "truyện tranh phiêu lưu" → "truyen tranh phieu luu"
  static String _normalizeVietnamese(String text) {
    if (text.isEmpty) return '';

    final buffer = StringBuffer();

    for (int i = 0; i < text.length; i++) {
      final char = text[i];
      // Check if character is in the Vietnamese map
      if (_vietnameseMap.containsKey(char)) {
        buffer.write(_vietnameseMap[char]!);
      } else {
        buffer.write(char);
      }
    }

    // Remove punctuation and convert to lowercase
    final result = buffer.toString().toLowerCase();
    return _removePunctuation(result);
  }

  /// Removes punctuation characters from text.
  static String _removePunctuation(String text) {
    final buffer = StringBuffer();

    for (int i = 0; i < text.length; i++) {
      final char = text[i];
      if (!_punctuation.contains(char)) {
        buffer.write(char);
      }
    }

    return buffer.toString();
  }

  /// Splits text into individual words, filtering out empty strings.
  static List<String> _splitIntoWords(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return [];

    return trimmed.split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty && word.length >= 1)
        .toList();
  }

  // ==========================================================================
  // SYNONYM FUNCTIONS
  // ==========================================================================

  /// Gets synonyms for a given word or phrase.
  /// Returns empty list if no synonyms found.
  static List<String> _getSynonyms(String text) {
    final normalized = text.toLowerCase().trim();
    final synonyms = <String>[];

    // Direct lookup in synonym map
    if (_synonymMap.containsKey(normalized)) {
      synonyms.addAll(_synonymMap[normalized]!);
    }

    // Try to find partial matches (for longer texts)
    // This helps catch compound phrases
    for (final entry in _synonymMap.entries) {
      if (normalized.contains(entry.key) || entry.key.contains(normalized)) {
        // Only add if it's not the same as the input
        if (entry.key != normalized) {
          synonyms.addAll(entry.value);
        }
      }
    }

    return synonyms;
  }

  // ==========================================================================
  // UTILITY FUNCTIONS
  // ==========================================================================

  /// Normalizes a search keyword for querying.
  /// This should be called on user input before searching.
  static String normalizeSearchKeyword(String keyword) {
    final normalized = _normalizeVietnamese(keyword);
    // Remove extra whitespace
    return normalized.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Splits a search query into individual keywords.
  /// Used for multi-keyword search queries.
  static List<String> splitSearchQuery(String query) {
    final normalized = normalizeSearchKeyword(query);
    if (normalized.isEmpty) return [];

    return normalized.split(' ')
        .where((word) => word.length >= 2)
        .toList();
  }

  /// Generates keywords for testing purposes.
  /// Returns a formatted string for display.
  static List<String> generateKeywordsPreview(
      String title,
      List<String> genres,
      List<String> tags,
      ) {
    final keywords = generateKeywords(title, genres, tags).toList()
      ..sort();
    return keywords;
  }

  /// Validates if a keyword is suitable for search.
  /// Returns true if the keyword is valid (length >= 2, not empty, etc.)
  static bool isValidKeyword(String keyword) {
    final normalized = keyword.trim().toLowerCase();
    return normalized.length >= 2 && !normalized.contains('  ');
  }

  /// Filters a list of keywords, keeping only valid ones.
  static List<String> filterValidKeywords(List<String> keywords) {
    return keywords.where(isValidKeyword).toList();
  }
}
