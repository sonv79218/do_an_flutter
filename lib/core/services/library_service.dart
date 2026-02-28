import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/models/library_item.dart';

/// Library Service for User App
/// Manages user's library: reading progress, favorites, and history
class LibraryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get library collection reference for a user
  CollectionReference _getLibraryCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('library');
  }

  /// Update reading progress when user opens a chapter
  /// Creates or updates library document
  Future<void> updateReadingProgress({
    required String userId,
    required String comicId,
    required String chapterId,
    required int chapterNumber,
    required int totalChapters,
  }) async {
    try {
      final libraryRef = _getLibraryCollection(userId).doc(comicId);
      final now = DateTime.now();

      // Calculate progress percentage
      final progress = totalChapters > 0 
          ? chapterNumber / totalChapters 
          : 0.0;

      await libraryRef.set({
        'comicId': comicId,
        'lastChapterId': chapterId,
        'lastChapterNumber': chapterNumber,
        'lastReadAt': Timestamp.fromDate(now),
        'progress': progress,
        'updatedAt': Timestamp.fromDate(now),
      }, SetOptions(merge: true));

      print('Library updated for comic: $comicId, chapter: $chapterNumber, progress: ${(progress * 100).toStringAsFixed(1)}%');
    } catch (e) {
      print('Error updating reading progress: $e');
      rethrow;
    }
  }

  /// Toggle favorite status for a comic
  Future<void> toggleFavorite({
    required String userId,
    required String comicId,
    required bool isFavorite,
  }) async {
    try {
      final libraryRef = _getLibraryCollection(userId).doc(comicId);
      final now = DateTime.now();

      await libraryRef.set({
        'comicId': comicId,
        'isFavorite': isFavorite,
        'updatedAt': Timestamp.fromDate(now),
      }, SetOptions(merge: true));

      print('Favorite toggled for comic: $comicId to: $isFavorite');
    } catch (e) {
      print('Error toggling favorite: $e');
      rethrow;
    }
  }

  /// Get currently reading comics (progress < 1.0)
  /// Ordered by lastReadAt descending
  Stream<List<LibraryItem>> getCurrentlyReading(String userId) {
    return _getLibraryCollection(userId)
        .where('progress', isLessThan: 1.0)
        .orderBy('lastReadAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => LibraryItem.fromFirestore(doc))
          .toList();
    });
  }

  /// Get favorite comics
  /// Ordered by updatedAt descending
  Stream<List<LibraryItem>> getFavorites(String userId) {
    return _getLibraryCollection(userId)
        .where('isFavorite', isEqualTo: true)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => LibraryItem.fromFirestore(doc))
          .toList();
    });
  }

  /// Get all reading history
  /// Ordered by lastReadAt descending
  Stream<List<LibraryItem>> getReadingHistory(String userId) {
    return _getLibraryCollection(userId)
        .orderBy('lastReadAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => LibraryItem.fromFirestore(doc))
          .toList();
    });
  }

  /// Get single library item
  Future<LibraryItem?> getLibraryItem(String userId, String comicId) async {
    try {
      final doc = await _getLibraryCollection(userId).doc(comicId).get();
      if (!doc.exists) return null;
      return LibraryItem.fromFirestore(doc);
    } catch (e) {
      print('Error getting library item: $e');
      return null;
    }
  }

  /// Remove comic from library
  Future<void> removeFromLibrary({
    required String userId,
    required String comicId,
  }) async {
    try {
      await _getLibraryCollection(userId).doc(comicId).delete();
      print('Removed from library: $comicId');
    } catch (e) {
      print('Error removing from library: $e');
      rethrow;
    }
  }

  /// Clear all reading history
  Future<void> clearHistory(String userId) async {
    try {
      final batch = _firestore.batch();
      final snapshot = await _getLibraryCollection(userId).get();
      
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      
      await batch.commit();
      print('History cleared');
    } catch (e) {
      print('Error clearing history: $e');
      rethrow;
    }
  }
}

