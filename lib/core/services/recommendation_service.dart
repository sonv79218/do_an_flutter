import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_app/data/models/comic.dart';
import 'package:my_app/core/services/history_service.dart';

/// Service for generating personalized comic recommendations
/// 
/// Recommendations are based on:
/// - User's reading history (preferred genres)
/// - User's search history (keywords)
/// - User's favorite genres
/// 
/// Fallback: Returns popular comics if no history exists
class RecommendationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final HistoryService _historyService = HistoryService();

  /// Cache for recommendations (in-memory)
  static List<Comic>? _cachedRecommendations;
  static String? _cachedUserId;
  static DateTime? _cacheTime;
  static const Duration _cacheDuration = Duration(minutes: 5);

  /// Maximum number of recommendations to return
  static const int _maxResults = 20;

  /// Scoring weights
  static const int _genreMatchScore = 5;
  static const int _keywordMatchScore = 3;
  static const int _highRatingScore = 2;
  static const int _recentScore = 1;

  /// Threshold for "high rating"
  static const double _highRatingThreshold = 4.0;

  /// Threshold for "recent" (days)
  static const int _recentDaysThreshold = 30;

  /// Get recommended comics for a user
  /// 
  /// Steps:
  /// 1. Fetch user preferences (reading history, search history, favorite genres)
  /// 2. Extract preferred genres and keywords
  /// 3. Get list of already read comics to exclude
  /// 4. Query comics by genre and keyword matches
  /// 5. Score and sort results
  /// 6. Return top recommendations
  Future<List<Comic>> getRecommendedComics(String userId) async {
    try {
      // Check cache
      if (_isCacheValid(userId)) {
        print('[RecommendationService] Returning cached recommendations: ${_cachedRecommendations!.length} comics');
        return _cachedRecommendations!;
      }

      // Step 1: Fetch user preferences concurrently
      print('[RecommendationService] Fetching user preferences...');
      final results = await Future.wait([
        _fetchReadingHistory(userId),
        _fetchSearchHistory(userId),
        _fetchFavoriteGenres(userId),
        _historyService.getReadComicIds(userId), // Get already read comics
      ]);

      final readingHistory = results[0] as List<String>;
      final searchKeywords = results[1] as List<String>;
      final favoriteGenres = results[2] as List<String>;
      final readComicIds = results[3] as List<String>;

      print('[RecommendationService] - Reading history genres: ${readingHistory.length}');
      print('[RecommendationService] - Search keywords: ${searchKeywords.length}');
      print('[RecommendationService] - Favorite genres: ${favoriteGenres.length}');
      print('[RecommendationService] - Already read comics: ${readComicIds.length}');

      // Step 2: Extract preferences
      final preferredGenres = _extractPreferredGenres(readingHistory);
      
      // Combine favorite genres with reading history genres
      final allGenres = {...preferredGenres, ...favoriteGenres}.toList();
      final keywords = _cleanKeywords(searchKeywords);

      List<Comic> recommendations;

      // Step 3: If no preferences, return popular comics (excluding read)
      if (allGenres.isEmpty && keywords.isEmpty) {
        print('[RecommendationService] No preferences, fetching popular comics...');
        recommendations = await _getPopularComics();
      } else {
        // Step 4: Query comics
        print('[RecommendationService] Querying comics with ${allGenres.length} genres and ${keywords.length} keywords...');
        recommendations = await _queryComics(allGenres, keywords);
      }

      // Step 5: Exclude already read comics
      // recommendations = recommendations.where((comic) => !readComicIds.contains(comic.id)).toList();
      // print('[RecommendationService] After excluding read comics: ${recommendations.length} comics');

      // Step 6: Score and sort
      recommendations = _scoreAndSort(recommendations, allGenres, keywords);

      // Step 7: Limit results
      recommendations = recommendations.take(_maxResults).toList();

      print('[RecommendationService] Final recommendations: ${recommendations.length} comics');

      // Cache results
      _updateCache(userId, recommendations);

      return recommendations;
    } catch (e) {
      print('[RecommendationService] Error: $e');
      // Fallback to popular comics on error
      try {
        return await _getPopularComics();
      } catch (_) {
        return [];
      }
    }
  }

  /// Clear cache (for manual refresh)
  void clearCache() {
    _cachedRecommendations = null;
    _cachedUserId = null;
    _cacheTime = null;
  }

  /// Check if cache is valid
  bool _isCacheValid(String userId) {
    if (_cachedRecommendations == null || 
        _cachedUserId != userId || 
        _cacheTime == null) {
      return false;
    }
    return DateTime.now().difference(_cacheTime!) < _cacheDuration;
  }

  /// Update cache
  void _updateCache(String userId, List<Comic> recommendations) {
    _cachedUserId = userId;
    _cachedRecommendations = recommendations;
    _cacheTime = DateTime.now();
  }

  // ==================== DATA FETCHING ====================

  /// Fetch reading history genres from library
  Future<List<String>> _fetchReadingHistory(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('library')
          .orderBy('lastReadAt', descending: true)
          .limit(20)
          .get();

      final genres = <String>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        // Genres might be stored with the library item or we need to fetch from comic
        if (data['genres'] != null) {
          genres.addAll(List<String>.from(data['genres']));
        }
      }

      return genres;
    } catch (e) {
      return [];
    }
  }

  /// Fetch search history keywords
  Future<List<String>> _fetchSearchHistory(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('search_history')
          .doc(userId)
          .collection('items')
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      return snapshot.docs
          .map((doc) => (doc.data()['keyword'] as String?) ?? '')
          .where((keyword) => keyword.isNotEmpty)
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Fetch user's favorite genres
  Future<List<String>> _fetchFavoriteGenres(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      if (!doc.exists) return [];

      final data = doc.data();
      if (data == null) return [];

      // Check for favoriteGenres field
      if (data.containsKey('favoriteGenres')) {
        return List<String>.from(data['favoriteGenres'] ?? []);
      }

      // Alternative: Extract from favorite library items
      // This could be implemented if needed
      return [];
    } catch (e) {
      return [];
    }
  }

  // ==================== EXTRACTION ====================

  /// Extract preferred genres from reading history
  Set<String> _extractPreferredGenres(List<String> genres) {
    // Count genre occurrences
    final genreCounts = <String, int>{};
    for (final genre in genres) {
      genreCounts[genre] = (genreCounts[genre] ?? 0) + 1;
    }

    // Return genres that appear more than once (preferred)
    return genreCounts.entries
        .where((e) => e.value >= 1)
        .map((e) => e.key)
        .toSet();
  }

  /// Clean and prepare search keywords for matching
  List<String> _cleanKeywords(List<String> keywords) {
    final cleaned = <String>[];

    for (final keyword in keywords) {
      // Remove common words
      final cleanedKeyword = keyword
          .toLowerCase()
          .replaceAll(RegExp(r'[^\w\s]'), '') // Remove punctuation
          .trim();

      if (cleanedKeyword.length >= 2) {
        cleaned.add(cleanedKeyword);
      }
    }

    return cleaned;
  }

  // ==================== QUERIES ====================

  /// Query comics by genres and keywords
  Future<List<Comic>> _queryComics(List<String> genres, List<String> keywords) async {
    if (genres.isEmpty && keywords.isEmpty) {
      return [];
    }

    final Set<String> fetchedComicIds = {};
    final List<Comic> results = [];

    // Query by genres if available
    if (genres.isNotEmpty) {
      final genreSnapshot = await _firestore
          .collection('comics')
          .where('approvalStatus', isEqualTo: 'approved')
          .where('genres', arrayContainsAny: genres.take(10).toList())
          .limit(50)
          .get();

      for (final doc in genreSnapshot.docs) {
        if (!fetchedComicIds.contains(doc.id)) {
          fetchedComicIds.add(doc.id);
          results.add(Comic.fromFirestore(doc));
        }
      }
    }

    // Query by keywords if available
    if (keywords.isNotEmpty) {
      final keywordSnapshot = await _firestore
          .collection('comics')
          .where('approvalStatus', isEqualTo: 'approved')
          .where('titleKeywords', arrayContainsAny: keywords.take(10).toList())
          .limit(50)
          .get();

      for (final doc in keywordSnapshot.docs) {
        if (!fetchedComicIds.contains(doc.id)) {
          fetchedComicIds.add(doc.id);
          results.add(Comic.fromFirestore(doc));
        }
      }
    }

    return results;
  }

  /// Get popular comics as fallback
  Future<List<Comic>> _getPopularComics() async {
    try {
      final snapshot = await _firestore
          .collection('comics')
          .where('approvalStatus', isEqualTo: 'approved')
          .orderBy('viewCount', descending: true)
          .limit(_maxResults)
          .get();

      return snapshot.docs.map((doc) => Comic.fromFirestore(doc)).toList();
    } catch (e) {
      return [];
    }
  }

  // ==================== SCORING ====================

  /// Scoring weights
  static const int _multiGenreBonus = 2;
  /// Threshold for "high rating"
  /// Score comics and sort by relevance
  /// 
  /// Scoring algorithm:
  /// - +10 per matching genre
  /// - +2 bonus if 3+ genres match (multi-genre bonus)
  /// - +5 per keyword match
  /// - +2 high rating bonus (>4.0)
  /// - +1 if recent (<30 days)
  List<Comic> _scoreAndSort(
    List<Comic> comics,
    List<String> preferredGenres,
    List<String> keywords,
  ) {
    final scoredComics = <_ScoredComic>[];

    for (final comic in comics) {
      int score = 0;
      int matchingGenreCount = 0;

      // Genre match: +10 per matching genre
      for (final genre in comic.genres) {
        if (preferredGenres.contains(genre)) {
          score += _genreMatchScore;
          matchingGenreCount++;
        }
      }

      // Multi-genre bonus: +2 if 3+ genres match
      if (matchingGenreCount >= 3) {
        score += _multiGenreBonus;
      }

      // Keyword match: +5 per matching keyword
      for (final keyword in keywords) {
        if (_matchesKeyword(comic, keyword)) {
          score += _keywordMatchScore;
        }
      }

      // High rating bonus: +2
      // Note: If you have a rating field, uncomment and use it
      // if (comic.rating != null && comic.rating! >= _highRatingThreshold) {
      //   score += _highRatingScore;
      // }

      // Recent bonus: +1 if created within threshold
      final daysSinceCreation = DateTime.now().difference(comic.createdAt).inDays;
      if (daysSinceCreation <= _recentDaysThreshold) {
        score += _recentScore;
      }

      // Boost for high view count
      if (comic.viewCount > 10000) {
        score += 1;
      }

      // Add to results if score > 0 (has at least one match factor)
      if (score > 0) {
        scoredComics.add(_ScoredComic(
          comic: comic, 
          score: score,
          matchingGenreCount: matchingGenreCount,
        ));
      }
    }

    // Sort by score descending, then by matching genre count
    scoredComics.sort((a, b) {
      final scoreCompare = b.score.compareTo(a.score);
      if (scoreCompare != 0) return scoreCompare;
      // Secondary sort: more genre matches = higher priority
      return b.matchingGenreCount.compareTo(a.matchingGenreCount);
    });

    return scoredComics.map((sc) => sc.comic).toList();
  }

  /// Check if comic matches a keyword
  bool _matchesKeyword(Comic comic, String keyword) {
    final keywordLower = keyword.toLowerCase();

    // Check title
    if (comic.title.toLowerCase().contains(keywordLower)) {
      return true;
    }

    // Check titleKeywords array
    for (final titleKeyword in comic.titleKeywords) {
      if (titleKeyword.toLowerCase().contains(keywordLower)) {
        return true;
      }
    }

    // Check author
    if (comic.author.toLowerCase().contains(keywordLower)) {
      return true;
    }

    return false;
  }
}

/// Helper class for scoring
class _ScoredComic {
  final Comic comic;
  final int score;
  final int matchingGenreCount;

  _ScoredComic({
    required this.comic, 
    required this.score,
    this.matchingGenreCount = 0,
  });
}

/// Extension to add titleKeywords field support to Comic
/// If your Comic model doesn't have titleKeywords, add this field:
/// 
/// ```
/// final List<String> titleKeywords;
/// ```
/// 
/// And in fromMap/fromFirestore:
/// ```
/// titleKeywords: List<String>.from(map['titleKeywords'] as List? ?? []),
/// ```
/// 
/// titleKeywords should be populated when creating comics with:
/// - Lowercase versions of title words
/// - Common variations of the title
