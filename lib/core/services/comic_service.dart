import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_app/data/models/comic.dart';
import 'package:my_app/features/admin_app/utils/slug_utils.dart';
import 'package:my_app/core/utils/keyword_utils.dart';
import 'package:my_app/core/services/comic_notification_service.dart';

/// Service class for Comic CRUD operations
/// Handles Firestore metadata only
/// Images are uploaded via Cloudinary (handled in UI layer)
class ComicService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ComicNotificationService _notificationService = ComicNotificationService();

  static const String _collectionName = 'comics';

  /// Get reference to comics collection
  CollectionReference<Map<String, dynamic>> get _comicsCollection =>
      _firestore.collection(_collectionName);

  // ==================== CREATE ====================

  /// Create a new comic with cover URL from Cloudinary
  /// Automatically generates titleKeywords for search optimization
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

      // Generate keywords for search (Vietnamese + synonyms)
      final titleKeywords = KeywordUtils.generateKeywords(title, genres, tags);
      print('[ComicService] Generated ${titleKeywords.length} keywords for: $title');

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
        titleKeywords: titleKeywords.toList(),
      );

      // Save to Firestore
      await docRef.set(comic.toMap());

      print('[ComicService] Created comic with ID: $comicId');
      print('[ComicService] Title keywords: ${titleKeywords.take(5).join(', ')}...');

      // If comic is approved on creation, send notifications asynchronously
      if (approvalStatus == ApprovalStatus.approved) {
        // Fire and forget - don't block comic creation
        print('comicGenre' + genres.toString());
        Future.microtask(() {
          _notificationService.notifyUsersForNewComic(
            comicId: comicId,
            comicTitle: title,
            comicGenres: genres,
          );
        });
      }

      return comicId;
    } catch (e) {
      print('[ComicService] Error creating comic: $e');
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

  /// Search comics using pre-computed titleKeywords
  /// 
  /// Steps:
  /// 1. Normalize the search keyword (remove Vietnamese accents, lowercase)
  /// 2. Split into individual words
  /// 3. Query Firestore using arrayContainsAny on titleKeywords
  /// 4. Only return approved comics
  /// 
  /// [keyword] - Search term (can be in Vietnamese or English)
  /// [limit] - Maximum number of results (default 30)
  /// 
  /// Returns list of matching comics, sorted by relevance (viewCount)
  Future<List<Comic>> searchComics(String keyword, {int limit = 30}) async {
    try {
      // Normalize and split the search keyword
      final keywords = KeywordUtils.splitSearchQuery(keyword);
      
      if (keywords.isEmpty) {
        print('[ComicService] No valid keywords from search term: "$keyword"');
        return [];
      }

      print('[ComicService] Searching with keywords: ${keywords.join(', ')}');

      // Firestore arrayContainsAny limited to 10 items
      final searchKeywords = keywords.take(10).toList();

      // Query using arrayContainsAny on titleKeywords
      final querySnapshot = await _comicsCollection
          .where('titleKeywords', arrayContainsAny: searchKeywords)
          .where('approvalStatus', isEqualTo: ApprovalStatus.approved.value)
          .orderBy('viewCount', descending: true)
          .limit(limit)
          .get();

      final results = querySnapshot.docs
          .map((doc) => Comic.fromFirestore(doc))
          .toList();

      print('[ComicService] Found ${results.length} comics for search: "$keyword"');

      return results;
    } catch (e) {
      print('[ComicService] Error searching comics: $e');
      throw Exception('Failed to search comics: $e');
    }
  }

  /// Advanced search with multiple criteria
  /// Combines keyword search with genre/status filters
  Future<List<Comic>> advancedSearch({
    String? keyword,
    String? genre,
    ComicStatus? status,
    bool? isFree,
    int limit = 30,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _comicsCollection;

      // Always filter approved comics for user-facing search
      query = query.where('approvalStatus', isEqualTo: ApprovalStatus.approved.value);

      // Add keyword search if provided
      if (keyword != null && keyword.isNotEmpty) {
        final keywords = KeywordUtils.splitSearchQuery(keyword).take(10).toList();
        if (keywords.isNotEmpty) {
          query = query.where('titleKeywords', arrayContainsAny: keywords);
        }
      }

      // Add genre filter
      if (genre != null) {
        query = query.where('genres', arrayContains: genre);
      }

      // Add status filter
      if (status != null) {
        query = query.where('status', isEqualTo: status.name);
      }

      // Add free/paid filter
      if (isFree != null) {
        query = query.where('isFree', isEqualTo: isFree);
      }

      // Order by view count for relevance
      query = query.orderBy('viewCount', descending: true).limit(limit);

      final querySnapshot = await query.get();

      final results = querySnapshot.docs
          .map((doc) => Comic.fromFirestore(doc))
          .toList();

      print('[ComicService] Advanced search found ${results.length} results');

      return results;
    } catch (e) {
      print('[ComicService] Error in advanced search: $e');
      throw Exception('Failed to advanced search comics: $e');
    }
  }

  /// Legacy search method - kept for backward compatibility
  /// Note: This is a basic prefix search, not as effective as keyword search
  @Deprecated('Use searchComics() with keywords instead')
  Future<List<Comic>> searchComicsBasic(String searchTerm) async {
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
  /// Automatically regenerates titleKeywords when title, genres, or tags change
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

      // Get current comic to access existing data for keyword generation
      Comic? currentComic;
      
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

      // Regenerate titleKeywords if title, genres, or tags changed
      if (title != null || genres != null || tags != null) {
        currentComic = await getComicById(comicId);
        if (currentComic != null) {
          final newTitle = title ?? currentComic.title;
          final newGenres = genres ?? currentComic.genres;
          final newTags = tags ?? currentComic.tags;
          
          final newKeywords = KeywordUtils.generateKeywords(newTitle, newGenres, newTags);
          updates['titleKeywords'] = newKeywords.toList();
          
          print('[ComicService] Regenerated ${newKeywords.length} keywords for comic: $comicId');
        }
      }

      await _comicsCollection.doc(comicId).update(updates);
      
      print('[ComicService] Updated comic: $comicId');
    } catch (e) {
      print('[ComicService] Error updating comic: $e');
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

      // If status changed to approved, send notifications
      if (status == ApprovalStatus.approved) {
        // Get comic details for notification
        final comic = await getComicById(comicId);
        if (comic != null && comic.genres.isNotEmpty) {
          // Fire and forget - don't block approval
          Future.microtask(() {
            _notificationService.notifyUsersForNewComic(
              comicId: comicId,
              comicTitle: comic.title,
              comicGenres: comic.genres,
            );
          });
        }
      }

      print('[ComicService] Updated approval status for comic $comicId to ${status.value}');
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

  // ==================== KEYWORD MIGRATION ====================

  /// Migrate keywords for all comics
  /// Use this to regenerate keywords for existing comics
  /// Call this once when deploying the keyword feature
  Future<MigrationResult> migrateAllKeywords({int batchSize = 50}) async {
    print('[ComicService] Starting keyword migration...');
    
    final result = MigrationResult();
    
    try {
      // Get all comics
      final querySnapshot = await _comicsCollection
          .where('titleKeywords', isNull: true)
          .limit(batchSize)
          .get();
      
      final comicsWithoutKeywords = querySnapshot.docs.length;
      print('[ComicService] Found $comicsWithoutKeywords comics without keywords');
      
      // Migrate comics without keywords
      for (final doc in querySnapshot.docs) {
        try {
          final comic = Comic.fromFirestore(doc);
          final keywords = KeywordUtils.generateKeywords(
            comic.title,
            comic.genres,
            comic.tags,
          );
          
          await doc.reference.update({'titleKeywords': keywords.toList()});
          result.migrated++;
          
          print('[ComicService] Migrated keywords for: ${comic.title}');
        } catch (e) {
          result.failed++;
          print('[ComicService] Failed to migrate comic ${doc.id}: $e');
        }
      }
      
      // Also update comics with basic keywords (to upgrade to enhanced keywords)
      final basicKeywordsSnapshot = await _comicsCollection
          .where('titleKeywords', isNotEqualTo: null)
          .limit(batchSize)
          .get();
      
      print('[ComicService] Checking ${basicKeywordsSnapshot.docs.length} comics for keyword upgrade...');
      
      for (final doc in basicKeywordsSnapshot.docs) {
        try {
          final comic = Comic.fromFirestore(doc);
          final newKeywords = KeywordUtils.generateKeywords(
            comic.title,
            comic.genres,
            comic.tags,
          );
          
          // Update with enhanced keywords
          await doc.reference.update({'titleKeywords': newKeywords.toList()});
          result.migrated++;
          
          if (result.migrated % 10 == 0) {
            print('[ComicService] Progress: ${result.migrated} comics migrated');
          }
        } catch (e) {
          result.failed++;
        }
      }
      
      print('[ComicService] Migration complete!');
      print('[ComicService] Migrated: ${result.migrated}, Failed: ${result.failed}');
      
      return result;
    } catch (e) {
      print('[ComicService] Migration error: $e');
      throw Exception('Failed to migrate keywords: $e');
    }
  }
}

/// Result of a migration operation
class MigrationResult {
  int migrated = 0;
  int failed = 0;
  
  @override
  String toString() => 'MigrationResult(migrated: $migrated, failed: $failed)';
}
