import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_app/data/models/comic.dart';

/// Service for managing reading and search history
/// 
/// Responsibilities:
/// - Save reading history when user opens a comic
/// - Save search history when user searches
/// - Clean up old history entries
class HistoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Save reading history when user opens a comic
  /// 
  /// Collection: users/{userId}/library/{comicId}
  /// This uses the existing library collection structure
  Future<void> saveReadingHistory({
    required Comic comic,
    required String userId,
  }) async {
    try {
      final libraryRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('library')
          .doc(comic.id);

      await libraryRef.set({
        'comicId': comic.id,
        'comicTitle': comic.title,
        'genres': comic.genres,
        'coverUrl': comic.coverUrl,
        'lastReadAt': FieldValue.serverTimestamp(),
        'readCount': FieldValue.increment(1),
      }, SetOptions(merge: true));

      print('[HistoryService] Reading history saved for: ${comic.title}');
    } catch (e) {
      print('[HistoryService] Error saving reading history: $e');
    }
  }

  /// Save search history when user performs a search
  /// 
  /// Collection: search_history/{userId}/items/{autoId}
  Future<void> saveSearchHistory({
    required String keyword,
    required String userId,
  }) async {
    // Don't save empty keywords
    if (keyword.trim().isEmpty) {
      print('[HistoryService] Skipped empty search keyword');
      return;
    }

    try {
      // Check for duplicate recent search (within last 5 minutes)
      final isDuplicate = await _isRecentDuplicate(userId, keyword.trim());
      if (isDuplicate) {
        print('[HistoryService] Skipped duplicate search: $keyword');
        return;
      }

      // Add new search history
      final searchRef = _firestore
          .collection('search_history')
          .doc(userId)
          .collection('items')
          .doc();

      await searchRef.set({
        'keyword': keyword.trim().toLowerCase(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('[HistoryService] Search history saved: $keyword');

      // Cleanup old entries (keep only latest 20)
      await _cleanupSearchHistory(userId);
    } catch (e) {
      print('[HistoryService] Error saving search history: $e');
    }
  }

  /// Check if keyword was recently searched (within 5 minutes)
  Future<bool> _isRecentDuplicate(String userId, String keyword) async {
    try {
      final fiveMinutesAgo = DateTime.now().subtract(const Duration(minutes: 5));
      
      final snapshot = await _firestore
          .collection('search_history')
          .doc(userId)
          .collection('items')
          .where('keyword', isEqualTo: keyword.toLowerCase())
          .where('createdAt', isGreaterThan: Timestamp.fromDate(fiveMinutesAgo))
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Cleanup old search history entries (keep latest 20)
  Future<void> _cleanupSearchHistory(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('search_history')
          .doc(userId)
          .collection('items')
          .orderBy('createdAt', descending: false)
          .get();

      if (snapshot.docs.length > 20) {
        // Get docs to delete (keep only latest 20)
        final docsToDelete = snapshot.docs
            .sublist(0, snapshot.docs.length - 20);

        final batch = _firestore.batch();
        for (final doc in docsToDelete) {
          batch.delete(doc.reference);
        }
        await batch.commit();
        
        print('[HistoryService] Cleaned up ${docsToDelete.length} old search entries');
      }
    } catch (e) {
      print('[HistoryService] Error cleaning up search history: $e');
    }
  }

  /// Get reading history for recommendation (excluding already read comics)
  Future<List<String>> getReadComicIds(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('library')
          .get();

      return snapshot.docs.map((doc) => doc.id).toList();
    } catch (e) {
      print('[HistoryService] Error getting read comics: $e');
      return [];
    }
  }

  /// Get reading history genres
  Future<List<String>> getReadingGenres(String userId) async {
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
        if (data['genres'] != null) {
          genres.addAll(List<String>.from(data['genres']));
        }
      }
      return genres;
    } catch (e) {
      print('[HistoryService] Error getting reading genres: $e');
      return [];
    }
  }

  /// Get recent search keywords
  Future<List<String>> getRecentSearches(String userId) async {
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
          .where((k) => k.isNotEmpty)
          .toList();
    } catch (e) {
      print('[HistoryService] Error getting recent searches: $e');
      return [];
    }
  }

  /// Clear all search history for a user
  Future<void> clearSearchHistory(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('search_history')
          .doc(userId)
          .collection('items')
          .get();

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      
      print('[HistoryService] Search history cleared');
    } catch (e) {
      print('[HistoryService] Error clearing search history: $e');
    }
  }
}
