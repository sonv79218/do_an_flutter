import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/models/library_item.dart';
import 'genre_preference_service.dart';

/// Library Service for User App
/// Manages user's library: reading progress, favorites, and history
class LibraryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GenrePreferenceService _genrePreferenceService = GenrePreferenceService();

  /// Get library collection reference for a user
  CollectionReference _getLibraryCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('library');
  }

  /// Update reading progress when user opens a chapter
  /// Creates or updates library document with global progress calculation
  /// Also tracks reading for genre preferences (with 5-minute cooldown)
  /// 
  /// Global progress = (sum of pages of previous chapters + currentPage) / total pages of entire comic
  Future<void> updateReadingProgress({
    required String userId,
    required String comicId,
    required String chapterId,
    required int chapterNumber,
    required int totalChapters,
    required int currentPage, // Current page in the chapter (0-indexed)
    required int chapterTotalPages, // Total pages in the current chapter
    List<String>? comicGenres, required bool isCompleted, // Optional: for genre preference tracking
  }) async {
    try {
      final libraryRef = _getLibraryCollection(userId).doc(comicId);
      final now = DateTime.now();

      // Get existing library item to check for old data
      final existingDoc = await libraryRef.get();
      final existingData = existingDoc.data() as Map<String, dynamic>?;

      // Calculate global progress
      double globalProgress;

      // Check if we have old-style progress (chapter-based) without page data
      if (existingData != null && 
          (existingData['currentPage'] == null || existingData['chapterTotalPages'] == null)) {
        // Backward compatibility: use old chapter-based progress
        globalProgress = totalChapters > 0 ? chapterNumber / totalChapters : 0.0;
      } else {
        // New global progress calculation based on pages
        globalProgress = await _calculateGlobalProgress(
          comicId: comicId,
          currentChapterNumber: chapterNumber,
          currentPage: currentPage,
          chapterTotalPages: chapterTotalPages,
        );
      }

      await libraryRef.set({
        'comicId': comicId,
        'lastChapterId': chapterId,
        'lastChapterNumber': chapterNumber,
        'lastReadAt': Timestamp.fromDate(now),
        'progress': globalProgress,
        'updatedAt': Timestamp.fromDate(now),
        'totalChapters': totalChapters,
        'currentPage': currentPage,
        'chapterTotalPages': chapterTotalPages,
      }, SetOptions(merge: true));

      // Track reading for genre preferences (if genres provided)
      if (comicGenres != null && comicGenres.isNotEmpty) {
        await _genrePreferenceService.trackReading(
          userId: userId,
          comicId: comicId,
          comicGenres: comicGenres,
        );
      }

      print('Library updated for comic: $comicId, chapter: $chapterNumber, page: $currentPage/$chapterTotalPages, global progress: ${(globalProgress * 100).toStringAsFixed(1)}%');
    } catch (e) {
      print('Error updating reading progress: $e');
      rethrow;
    }
  }

  /// Calculate global progress based on total pages across all chapters
  /// 
  /// Formula: (pages read in all previous chapters + current page) / total pages in comic
  Future<double> _calculateGlobalProgress({
    required String comicId,
    required int currentChapterNumber,
    required int currentPage,
    required int chapterTotalPages,
  }) async {
    try {
      // Fetch all chapters to calculate total pages
      final chaptersSnapshot = await _firestore
          .collection('comics')
          .doc(comicId)
          .collection('chapters')
          .orderBy('number', descending: false)
          .get();

      if (chaptersSnapshot.docs.isEmpty) {
        return 0.0;
      }

      // Calculate total pages in entire comic
      // We need to get page count for each chapter
      // For chapters we don't have page data, we'll need to track them differently
      // Since chapters may not have page counts stored, we'll track the chapter's imageUrls length
      
      int totalPagesInComic = 0;
      int pagesReadBeforeCurrentChapter = 0;
      int currentChapterIndex = 0;

      for (int i = 0; i < chaptersSnapshot.docs.length; i++) {
        final chapterDoc = chaptersSnapshot.docs[i];
        final chapterData = chapterDoc.data();
        final chapterNum = chapterData['number'] as int? ?? (i + 1);

        // Get page count for this chapter
        // If it's the current chapter, use the provided chapterTotalPages
        // Otherwise, we need to get it from the chapter data
        int chapterPageCount;
        if (chapterNum == currentChapterNumber) {
          chapterPageCount = chapterTotalPages;
          currentChapterIndex = i;
        } else {
          // Try to get page count from chapter data (imageUrls array length)
          final imageUrls = chapterData['imageUrls'] as List<dynamic>? ?? [];
          chapterPageCount = imageUrls.length;
          
          // If no imageUrls, try pageCount field
          if (chapterPageCount == 0) {
            chapterPageCount = chapterData['pageCount'] as int? ?? 1;
          }
        }

        // Add to total
        totalPagesInComic += chapterPageCount;

        // Count pages read before current chapter
        if (chapterNum < currentChapterNumber) {
          pagesReadBeforeCurrentChapter += chapterPageCount;
        }
      }

      // Add current page (1-indexed for calculation)
      final pagesReadInCurrentChapter = currentPage + 1;

      // Calculate global progress
      final totalPagesRead = pagesReadBeforeCurrentChapter + pagesReadInCurrentChapter;

      if (totalPagesInComic == 0) {
        return 0.0;
      }

      final progress = totalPagesRead / totalPagesInComic;
      
      // Cap at 1.0 to handle edge cases
      return progress > 1.0 ? 1.0 : progress;
    } catch (e) {
      print('Error calculating global progress: $e');
      // Fallback to simple chapter-based calculation
      return 0.0;
    }
  }

  /// Toggle favorite status for a comic
  /// Also updates genreStats and recomputes favoriteGenres
  Future<void> toggleFavorite({
    required String userId,
    required String comicId,
    required bool isFavorite,
    List<String>? comicGenres,
  }) async {
    try {
      final libraryRef = _getLibraryCollection(userId).doc(comicId);
      final now = DateTime.now();

      if (isFavorite) {
        // Save comic to library
        await libraryRef.set({
          'comicId': comicId,
          'isFavorite': true,
          'updatedAt': Timestamp.fromDate(now),
        }, SetOptions(merge: true));
      } else {
        // Delete from library when unfavoriting
        await libraryRef.delete();
      }

      // Update genre preferences if comic genres are provided
      if (comicGenres != null && comicGenres.isNotEmpty) {
        await _genrePreferenceService.updateGenreStatsForFavorite(
          userId: userId,
          comicGenres: comicGenres,
          isFavorite: isFavorite,
        );
        await _genrePreferenceService.recalculatePreferences(userId);
      }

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
        .orderBy('lastReadAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => LibraryItem.fromFirestore(doc))
          .where((item) => item.progress < 1.0)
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

  /// Get completed comics (progress >= 1.0)
  /// Ordered by lastReadAt descending
  Stream<List<LibraryItem>> getCompleted(String userId) {
    return _getLibraryCollection(userId)
        .orderBy('lastReadAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => LibraryItem.fromFirestore(doc))
          .where((item) => item.progress >= 1.0)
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


