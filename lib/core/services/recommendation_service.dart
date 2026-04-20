import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_app/data/models/comic.dart';
import 'package:my_app/core/services/history_service.dart';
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
  Future<List<Comic>> getRecommendedComics(String userId) async {
    try {
      // 1. Check cache
      if (_isCacheValid(userId)) {
        print('[RecommendationService] Using cache: ${_cachedRecommendations!.length} comics');
        return _cachedRecommendations!;
      }

      print('[RecommendationService] Fetching user favorite genres...');

      // 2. Lấy favoriteGenres + danh sách đã đọc (optional)
      final results = await Future.wait([
        _fetchFavoriteGenres(userId),
        _historyService.getReadComicIds(userId),
      ]);

      final List<String> favoriteGenres = results[0] as List<String>;
      final List<String> readComicIds = results[1] as List<String>;

      print('[RecommendationService] Favorite genres: $favoriteGenres');
      print('[RecommendationService] Already read: ${readComicIds.length}');

      List<Comic> recommendations;

      // 3. Nếu user chưa có sở thích → fallback popular
      if (favoriteGenres.isEmpty) {
        print('[RecommendationService] No favorite genres → fallback popular');
        recommendations = await _getPopularComics();
      } else {
        // 4. Query truyện theo genre
        print('[RecommendationService] Querying comics by genres...');
        recommendations = await _queryComics(favoriteGenres, []);
      }

      // 5. Filter: chỉ cần >= 1 genre trùng
      recommendations = recommendations.where((comic) {
        final comicGenres = List<String>.from(comic.genres ?? []);
        return comicGenres.any((g) => favoriteGenres.contains(g));
      }).toList();

      print('[RecommendationService] After genre filter: ${recommendations.length} comics');

      // 6. (Optional) Loại truyện đã đọc
      recommendations = recommendations
          .where((comic) => !readComicIds.contains(comic.id))
          .toList();

      print('[RecommendationService] After removing read comics: ${recommendations.length} comics');

      // 7. Sort theo số genre trùng (truyện hợp gu hơn lên đầu)
      recommendations.sort((a, b) {
        int matchA = a.genres.where((g) => favoriteGenres.contains(g)).length;
        int matchB = b.genres.where((g) => favoriteGenres.contains(g)).length;
        return matchB.compareTo(matchA);
      });

      // 8. Giới hạn kết quả
      recommendations = recommendations.take(_maxResults).toList();

      print('[RecommendationService] Final recommendations: ${recommendations.length} comics');

      // 9. Cache lại
      _updateCache(userId, recommendations);

      return recommendations;
    } catch (e) {
      print('[RecommendationService] Error: $e');

      // fallback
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

}
