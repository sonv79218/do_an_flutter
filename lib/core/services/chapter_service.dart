import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_app/data/models/chapter.dart';

/// Service class for Chapter CRUD operations
/// Handles Firestore operations for comic chapters
class ChapterService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _collectionName = 'chapters';

  /// Get reference to chapters subcollection for a specific comic
  CollectionReference<Map<String, dynamic>> _chaptersCollection(String comicId) =>
      _firestore.collection('comics').doc(comicId).collection(_collectionName);

  // ==================== CREATE ====================

  /// Create a new chapter
  /// Returns the created chapter ID
  Future<String> createChapter({
    required String comicId,
    required int number,
    required String title,
    required List<String> imageUrls,
    required bool isFree,
    required int coin,
    String? authorId,
    ChapterApprovalStatus approvalStatus = ChapterApprovalStatus.approved,
  }) async {
    try {
      final docRef = _chaptersCollection(comicId).doc();
      final now = DateTime.now();

      final chapter = Chapter(
        id: docRef.id,
        number: number,
        title: title,
        imageUrls: imageUrls,
        imageCount: imageUrls.length,
        coin: coin,
        isFree: isFree,
        authorId: authorId,
        approvalStatus: approvalStatus,
        createdAt: now,
        updatedAt: now,
      );

      await docRef.set(chapter.toMap());

      // Update total chapters count (only for approved chapters)
      if (approvalStatus == ChapterApprovalStatus.approved) {
        await _updateTotalChapters(comicId, 1);
      }

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create chapter: $e');
    }
  }

  // ==================== READ ====================

  /// Get all chapters for a comic (for admin/author view)
  Stream<List<Chapter>> getChaptersByComic(String comicId) {
    return _chaptersCollection(comicId)
        .orderBy('number')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Chapter.fromFirestore(doc)).toList(),
        );
  }

  /// Get all approved chapters for a comic (for user view)
  Stream<List<Chapter>> getApprovedChaptersByComic(String comicId) {
    return _chaptersCollection(comicId)
        .where('approvalStatus', isEqualTo: ChapterApprovalStatus.approved.value)
        .orderBy('number')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Chapter.fromFirestore(doc)).toList(),
        );
  }

  /// Get pending chapters across all comics (for admin approval)
  Stream<List<Map<String, dynamic>>> getAllPendingChapters() {
    // Query all comics and filter for pending chapters
    return _firestore
        .collection('comics')
        .snapshots()
        .asyncMap((comicsSnapshot) async {
      final List<Map<String, dynamic>> pendingChapters = [];

      for (final comicDoc in comicsSnapshot.docs) {
        final comicId = comicDoc.id;
        final comicData = comicDoc.data();

        final chaptersSnapshot = await _chaptersCollection(comicId)
            .where('approvalStatus', isEqualTo: ChapterApprovalStatus.pending.value)
            .orderBy('createdAt', descending: true)
            .get();

        for (final chapterDoc in chaptersSnapshot.docs) {
          pendingChapters.add({
            'comicId': comicId,
            'comicTitle': comicData['title'] as String? ?? '',
            'comicCoverUrl': comicData['coverUrl'] as String? ?? '',
            'chapter': Chapter.fromFirestore(chapterDoc),
          });
        }
      }

      return pendingChapters;
    });
  }

  /// Get pending chapters for a specific author
  Stream<List<Chapter>> getPendingChaptersByAuthor(String authorId, String comicId) {
    return _chaptersCollection(comicId)
        .where('approvalStatus', isEqualTo: ChapterApprovalStatus.pending.value)
        .where('authorId', isEqualTo: authorId)
        .orderBy('number')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Chapter.fromFirestore(doc)).toList(),
        );
  }

  /// Get pending chapter count for a comic (for author notification)
  Stream<int> getPendingChapterCount(String comicId) {
    return _chaptersCollection(comicId)
        .where('approvalStatus', isEqualTo: ChapterApprovalStatus.pending.value)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Get a single chapter by ID
  Future<Chapter?> getChapterById(String comicId, String chapterId) async {
    try {
      final doc = await _chaptersCollection(comicId).doc(chapterId).get();
      if (!doc.exists) return null;
      return Chapter.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to get chapter: $e');
    }
  }

  /// Check if chapter number exists for a comic
  Future<bool> chapterNumberExists(String comicId, int number, {String? excludeId}) async {
    try {
      final snapshot = await _chaptersCollection(comicId)
          .where('number', isEqualTo: number)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return false;

      if (excludeId != null && snapshot.docs.first.id == excludeId) {
        return false;
      }

      return true;
    } catch (e) {
      throw Exception('Failed to check chapter number: $e');
    }
  }
  // ==================== UPDATE ====================

  /// Update chapter approval status
  Future<void> updateApprovalStatus({
    required String comicId,
    required String chapterId,
    required ChapterApprovalStatus status,
  }) async {
    try {
      final chapterRef = _chaptersCollection(comicId).doc(chapterId);

      // Get current chapter to check if status changed
      final chapterDoc = await chapterRef.get();
      if (!chapterDoc.exists) {
        throw Exception('Chapter not found');
      }

      final currentChapter = Chapter.fromFirestore(chapterDoc);
      final wasApproved = currentChapter.approvalStatus == ChapterApprovalStatus.approved;
      final isApproved = status == ChapterApprovalStatus.approved;

      await chapterRef.update({
        'approvalStatus': status.value,
        'updatedAt': Timestamp.now(),
      });

      // Update comic totalChapters count based on status change
      if (!wasApproved && isApproved) {
        // Was pending/rejected, now approved
        await _updateTotalChapters(comicId, 1);
      } else if (wasApproved && !isApproved) {
        // Was approved, now pending/rejected
        await _updateTotalChapters(comicId, -1);
      }
    } catch (e) {
      throw Exception('Failed to update chapter status: $e');
    }
  }

  /// Update chapter metadata (title, number, price, etc.)
  Future<void> updateChapter({
    required String comicId,
    required String chapterId,
    int? number,
    String? title,
    bool? isFree,
    int? coin,
    List<String>? imageUrls,
  }) async {
    try {
      final Map<String, dynamic> updates = {
        'updatedAt': Timestamp.now(),
      };

      if (number != null) updates['number'] = number;
      if (title != null) updates['title'] = title;
      if (isFree != null) updates['isFree'] = isFree;
      if (coin != null) updates['coin'] = coin;
      if (imageUrls != null) {
        updates['imageUrls'] = imageUrls;
        updates['imageCount'] = imageUrls.length;
      }

      await _chaptersCollection(comicId).doc(chapterId).update(updates);
    } catch (e) {
      throw Exception('Failed to update chapter: $e');
    }
  }

  // ==================== DELETE ====================

  /// Delete a chapter
  Future<void> deleteChapter(String comicId, String chapterId) async {
    try {
      // Get chapter to check if it was approved
      final chapterDoc = await _chaptersCollection(comicId).doc(chapterId).get();
      final wasApproved = chapterDoc.exists &&
          (chapterDoc.data()?['approvalStatus'] as String?) == 'approved';

      await _chaptersCollection(comicId).doc(chapterId).delete();

      // Update comic totalChapters count
      if (wasApproved) {
        await _updateTotalChapters(comicId, -1);
      }
    } catch (e) {
      throw Exception('Failed to delete chapter: $e');
    }
  }

  // ==================== HELPER METHODS ====================

  /// Update total chapters count for a comic
  Future<void> _updateTotalChapters(String comicId, int delta) async {
    try {
      await _firestore.collection('comics').doc(comicId).update({
        'totalChapters': FieldValue.increment(delta),
      });
    } catch (e) {
      // Log error but don't throw - totalChapters is a cache value
      print('Failed to update totalChapters: $e');
    }
  }
}
