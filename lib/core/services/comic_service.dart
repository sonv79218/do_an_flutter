import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_app/data/models/comic.dart';
import 'package:my_app/features/admin_app/utils/slug_utils.dart';

/// Service class for Comic CRUD operations
/// Handles Firestore metadata only
/// Images are uploaded via Cloudinary (handled in UI layer)
class ComicService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _collectionName = 'comics';

  /// Get reference to comics collection
  CollectionReference<Map<String, dynamic>> get _comicsCollection =>
      _firestore.collection(_collectionName);

  // ==================== CREATE ====================

  /// Create a new comic with cover URL from Cloudinary
  /// Returns the created comic ID
  Future<String> createComic({
    required String title,
    required String description,
    required String author,
    required String authorId,
    required String artist,
    required ComicStatus status,
    required ApprovalStatus approvalStatus,
    required List<String> genres,
    required List<String> tags,
    // required int coin,
    required bool isFree,
    required String coverUrl,
  }) async {
    try {
      // Generate slug from title
      String slug = SlugUtils.generateSlug(title);

      // Check if slug already exists, make unique if needed
      slug = await _ensureUniqueSlug(slug);

      // Create document reference to get ID
      final docRef = _comicsCollection.doc();
      final comicId = docRef.id;

      // coverUrl should already be a Cloudinary secure_url
      // No upload needed here - UI handles Cloudinary upload

      // Create comic object
      final now = DateTime.now();
      final comic = Comic(
        id: comicId,
        title: title,
        slug: slug,
        description: description,
        author: author,
        authorId: authorId,
        artist: artist,
        status: status,
        approvalStatus: approvalStatus,
        genres: genres,
        tags: tags,
        // coin: coin,
        isFree: isFree,
        coverUrl: coverUrl,
        totalChapters: 0,
        viewCount: 0,
        likeCount: 0,
        createdAt: now,
        updatedAt: now,
      );

      // Save to Firestore
      await docRef.set(comic.toMap());

      return comicId;
    } catch (e) {
      throw Exception('Failed to create comic: $e');
    }
  }

  /// Ensure slug is unique by checking Firestore
  Future<String> _ensureUniqueSlug(String baseSlug) async {
    String slug = baseSlug;
    int counter = 1;

    while (true) {
      final querySnapshot = await _comicsCollection
          .where('slug', isEqualTo: slug)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return slug;
      }

      slug = SlugUtils.makeUnique(baseSlug, counter);
      counter++;
    }
  }

  // ==================== READ ====================

  /// Get all comics with optional filters
  /// For user-facing queries, only returns approved comics by default
  Stream<List<Comic>> getComics({
    ComicStatus? status,
    String? genre,
    bool? isFree,
    int limit = 20,
    bool approvedOnly = true,
  }) {
    Query<Map<String, dynamic>> query = _comicsCollection;

    // For user-facing queries, only show approved comics
    if (approvedOnly) {
      query = query.where('approvalStatus', isEqualTo: ApprovalStatus.approved.value);
    }

    // Filter by status
    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }

    // Filter by genre
    if (genre != null) {
      query = query.where('genres', arrayContains: genre);
    }

    // Filter by free/paid
    if (isFree != null) {
      query = query.where('isFree', isEqualTo: isFree);
    }

    // Order by creation date (newest first)
    query = query.orderBy('createdAt', descending: true).limit(limit);

    return query.snapshots().map(
          (snapshot) =>
          snapshot.docs.map((doc) => Comic.fromFirestore(doc)).toList(),
    );
  }

  /// Get single comic by ID
  Future<Comic?> getComicById(String comicId) async {
    try {
      final doc = await _comicsCollection.doc(comicId).get();
      if (!doc.exists) return null;
      return Comic.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to get comic: $e');
    }
  }

  /// Get comic by slug (for SEO-friendly URLs)
  Future<Comic?> getComicBySlug(String slug) async {
    try {
      final querySnapshot = await _comicsCollection
          .where('slug', isEqualTo: slug)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) return null;
      return Comic.fromFirestore(querySnapshot.docs.first);
    } catch (e) {
      throw Exception('Failed to get comic by slug: $e');
    }
  }

  /// Search comics by title (case-insensitive)
  Future<List<Comic>> searchComics(String searchTerm) async {
    try {
      if (searchTerm.isEmpty) return [];

      // Firestore doesn't support full-text search
      // This is a basic implementation
      final querySnapshot = await _comicsCollection
          .orderBy('title')
          .startAt([searchTerm.toUpperCase()])
          .endAt(['${searchTerm.toLowerCase()}\uf8ff'])
          .limit(20)
          .get();

      return querySnapshot.docs
          .map((doc) => Comic.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to search comics: $e');
    }
  }

  /// Get trending comics (by view count)
  Stream<List<Comic>> getTrendingComics({int limit = 10}) {
    return _comicsCollection
        .orderBy('viewCount', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Comic.fromFirestore(doc)).toList();
    });
  }

  /// Get popular comics (by like count)
  Stream<List<Comic>> getPopularComics({int limit = 10}) {
    return _comicsCollection
        .orderBy('likeCount', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Comic.fromFirestore(doc)).toList();
    });
  }

  // ==================== UPDATE ====================

  /// Update comic metadata
  /// coverUrl should be Cloudinary secure_url
  Future<void> updateComic({
    required String comicId,
    String? title,
    String? description,
    String? author,
    String? artist,
    ComicStatus? status,
    ApprovalStatus? approvalStatus,
    List<String>? genres,
    List<String>? tags,
    int? coin,
    bool? isFree,
    String? coverUrl,
  }) async {
    try {
      final Map<String, dynamic> updates = {
        'updatedAt': Timestamp.now(),
      };

      if (title != null) {
        updates['title'] = title;
        // Regenerate slug if title changed
        final newSlug = await _ensureUniqueSlug(SlugUtils.generateSlug(title));
        updates['slug'] = newSlug;
      }
      if (description != null) updates['description'] = description;
      if (author != null) updates['author'] = author;
      if (artist != null) updates['artist'] = artist;
      if (status != null) updates['status'] = status.name;
      if (approvalStatus != null) updates['approvalStatus'] = approvalStatus.value;
      if (genres != null) updates['genres'] = genres;
      if (tags != null) updates['tags'] = tags;
      if (coin != null) updates['coin'] = coin;
      if (isFree != null) updates['isFree'] = isFree;
      if (coverUrl != null) updates['coverUrl'] = coverUrl;

      await _comicsCollection.doc(comicId).update(updates);
    } catch (e) {
      throw Exception('Failed to update comic: $e');
    }
  }

  /// Update approval status for a comic
  Future<void> updateApprovalStatus(String comicId, ApprovalStatus status) async {
    try {
      await _comicsCollection.doc(comicId).update({
        'approvalStatus': status.value,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to update approval status: $e');
    }
  }

  /// Get pending comics for admin approval
  Stream<List<Comic>> getPendingComics() {
    return _comicsCollection
        .where('approvalStatus', isEqualTo: ApprovalStatus.pending.value)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Comic.fromFirestore(doc)).toList(),
        );
  }

  /// Get all comics by a specific author
  Stream<List<Comic>> getComicsByAuthor(String authorId) {
    return _comicsCollection
        .where('authorId', isEqualTo: authorId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Comic.fromFirestore(doc)).toList(),
        );
  }

  /// Increment view count
  Future<void> incrementViewCount(String comicId) async {
    try {
      await _comicsCollection.doc(comicId).update({
        'viewCount': FieldValue.increment(1),
      });
    } catch (e) {
      throw Exception('Failed to increment view count: $e');
    }
  }

  /// Increment like count
  Future<void> incrementLikeCount(String comicId) async {
    try {
      await _comicsCollection.doc(comicId).update({
        'likeCount': FieldValue.increment(1),
      });
    } catch (e) {
      throw Exception('Failed to increment like count: $e');
    }
  }

  /// Decrement like count
  Future<void> decrementLikeCount(String comicId) async {
    try {
      await _comicsCollection.doc(comicId).update({
        'likeCount': FieldValue.increment(-1),
      });
    } catch (e) {
      throw Exception('Failed to decrement like count: $e');
    }
  }

  /// Update total chapters count
  Future<void> updateTotalChapters(String comicId, int count) async {
    try {
      await _comicsCollection.doc(comicId).update({
        'totalChapters': count,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to update total chapters: $e');
    }
  }

  // ==================== DELETE ====================

  /// Delete comic and all related data
  /// - Deletes Firestore document
  /// - Deletes all chapters (subcollection)
  /// Note: Cloudinary images are not deleted automatically
  Future<void> deleteComic(String comicId) async {
    try {
      // Delete all chapters first (subcollection)
      final chaptersSnapshot = await _comicsCollection
          .doc(comicId)
          .collection('chapters')
          .get();

      for (final chapterDoc in chaptersSnapshot.docs) {
        await chapterDoc.reference.delete();
      }

      // Delete Firestore document
      await _comicsCollection.doc(comicId).delete();
    } catch (e) {
      throw Exception('Failed to delete comic: $e');
    }
  }
}
