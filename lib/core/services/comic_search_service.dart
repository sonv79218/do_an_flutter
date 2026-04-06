import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_app/data/models/comic.dart';
import 'package:my_app/core/utils/keyword_utils.dart';

/// Service class for searching comics in Firestore.
/// 
/// Handles:
/// - Query normalization (Vietnamese accent removal)
/// - Keyword extraction
/// - Firestore search with arrayContainsAny
/// - Result sorting by relevance (viewCount, createdAt)
/// 
/// Usage:
/// ```dart
/// final searchService = ComicSearchService();
/// final results = await searchService.searchComics('truyện phiêu lưu');
/// ```
class ComicSearchService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _collectionName = 'comics';
  
  /// Maximum number of keywords to send to Firestore
  /// Firestore arrayContainsAny has a limit of 10 items
  static const int _maxKeywords = 10;
  
  /// Default limit for search results
  static const int _defaultLimit = 20;

  /// Get reference to comics collection
  CollectionReference<Map<String, dynamic>> get _comicsCollection =>
      _firestore.collection(_collectionName);

  // =========================================================================
  // MAIN SEARCH METHOD
  // =========================================================================

  /// Search comics by query string.
  /// 
  /// Steps:
  /// 1. Normalize the query (remove Vietnamese accents, lowercase)
  /// 2. Split into individual keywords
  /// 3. Query Firestore using arrayContainsAny on titleKeywords
  /// 4. Sort results by viewCount DESC, then createdAt DESC
  /// 
  /// [query] - Search query (can be in Vietnamese or English)
  /// [limit] - Maximum number of results (default 20)
  /// [approvedOnly] - Only return approved comics (default true)
  /// 
  /// Returns list of matching comics, sorted by relevance.
  /// Returns empty list if query is empty or no results found.
  Future<List<Comic>> searchComics(
    String query, {
    int limit = _defaultLimit,
    bool approvedOnly = true,
  }) async {
    try {
      // Step 1: Normalize and extract keywords
      final keywords = KeywordUtils.splitSearchQuery(query);
      
      // Step 2: Validate keywords
      if (keywords.isEmpty) {
        print('[ComicSearchService] No valid keywords from query: "$query"');
        return [];
      }

      // Step 3: Limit keywords to Firestore's arrayContainsAny limit
      final searchKeywords = keywords.take(_maxKeywords).toList();
      
      print('[ComicSearchService] Searching for: "$query"');
      print('[ComicSearchService] Keywords: ${searchKeywords.join(', ')}');

      // Step 4: Build Firestore query
      Query<Map<String, dynamic>> firestoreQuery = _comicsCollection;

      // Always filter approved comics for user-facing search
      if (approvedOnly) {
        firestoreQuery = firestoreQuery.where(
          'approvalStatus',
          isEqualTo: ApprovalStatus.approved.value,
        );
      }

      // Use arrayContainsAny for keyword matching
      firestoreQuery = firestoreQuery.where(
        'titleKeywords',
        arrayContainsAny: searchKeywords,
      );

      // Limit results to avoid too much data transfer
      firestoreQuery = firestoreQuery.limit(limit);

      // Step 5: Execute query
      final querySnapshot = await firestoreQuery.get();

      // Step 6: Map to Comic models
      var results = querySnapshot.docs
          .map((doc) => Comic.fromFirestore(doc))
          .toList();

      // Step 7: Sort by relevance (viewCount DESC, then createdAt DESC)
      results = _sortByRelevance(results);

      print('[ComicSearchService] Found ${results.length} results');

      return results;
    } on FirebaseException catch (e) {
      print('[ComicSearchService] Firestore error: ${e.code} - ${e.message}');
      throw SearchException('Failed to search comics: ${e.message}');
    } catch (e) {
      print('[ComicSearchService] Unexpected error: $e');
      throw SearchException('Failed to search comics: $e');
    }
  }

  // =========================================================================
  // ADVANCED SEARCH WITH FILTERS
  // =========================================================================

  /// Advanced search with additional filters.
  /// 
  /// [query] - Search query (optional)
  /// [genre] - Filter by specific genre
  /// [status] - Filter by comic status
  /// [isFree] - Filter by free/paid
  /// [limit] - Maximum results
  /// 
  /// Returns filtered and sorted list of comics.
  Future<List<Comic>> advancedSearch({
    String? query,
    String? genre,
    ComicStatus? status,
    bool? isFree,
    int limit = _defaultLimit,
  }) async {
    try {
      // Process query keywords if provided
      List<String>? searchKeywords;
      if (query != null && query.isNotEmpty) {
        searchKeywords = KeywordUtils.splitSearchQuery(query)
            .take(_maxKeywords)
            .toList();
        
        if (searchKeywords.isEmpty) {
          print('[ComicSearchService] No valid keywords from query: "$query"');
          return [];
        }
        
        print('[ComicSearchService] Advanced search keywords: ${searchKeywords.join(', ')}');
      }

      // Build query
      Query<Map<String, dynamic>> firestoreQuery = _comicsCollection;

      // Always filter approved comics
      firestoreQuery = firestoreQuery.where(
        'approvalStatus',
        isEqualTo: ApprovalStatus.approved.value,
      );

      // Add keyword filter if query provided
      if (searchKeywords != null && searchKeywords.isNotEmpty) {
        firestoreQuery = firestoreQuery.where(
          'titleKeywords',
          arrayContainsAny: searchKeywords,
        );
      }

      // Add genre filter
      if (genre != null) {
        firestoreQuery = firestoreQuery.where('genres', arrayContains: genre);
      }

      // Add status filter
      if (status != null) {
        firestoreQuery = firestoreQuery.where('status', isEqualTo: status.name);
      }

      // Add free/paid filter
      if (isFree != null) {
        firestoreQuery = firestoreQuery.where('isFree', isEqualTo: isFree);
      }

      // Limit results
      firestoreQuery = firestoreQuery.limit(limit);

      // Execute query
      final querySnapshot = await firestoreQuery.get();

      // Map to models and sort
      var results = querySnapshot.docs
          .map((doc) => Comic.fromFirestore(doc))
          .toList();

      // Sort by relevance
      results = _sortByRelevance(results);

      print('[ComicSearchService] Advanced search found ${results.length} results');

      return results;
    } on FirebaseException catch (e) {
      print('[ComicSearchService] Firestore error: ${e.code} - ${e.message}');
      throw SearchException('Failed to search comics: ${e.message}');
    } catch (e) {
      print('[ComicSearchService] Unexpected error: $e');
      throw SearchException('Failed to search comics: $e');
    }
  }

  // =========================================================================
  // SORTING
  // =========================================================================

  /// Sort comics by relevance:
  /// 1. viewCount DESC (most popular first)
  /// 2. createdAt DESC (newest first)
  List<Comic> _sortByRelevance(List<Comic> comics) {
    comics.sort((a, b) {
      // Primary: Sort by viewCount descending
      final viewCountComparison = b.viewCount.compareTo(a.viewCount);
      if (viewCountComparison != 0) {
        return viewCountComparison;
      }
      
      // Secondary: Sort by createdAt descending (newest first)
      return b.createdAt.compareTo(a.createdAt);
    });

    return comics;
  }

  // =========================================================================
  // UTILITY METHODS
  // =========================================================================

  /// Get search suggestions based on partial query.
  /// Useful for autocomplete functionality.
  /// 
  /// Note: Firestore doesn't support prefix search directly.
  /// This method does an exact keyword match and returns comics
  /// that might contain the partial query in their keywords.
  Future<List<Comic>> getSuggestions(String partialQuery, {int limit = 5}) async {
    if (partialQuery.length < 2) return [];

    try {
      // Normalize the partial query
      final normalized = KeywordUtils.normalizeSearchKeyword(partialQuery);
      
      // Search with the normalized query
      final results = await searchComics(normalized, limit: limit);
      
      return results;
    } catch (e) {
      print('[ComicSearchService] Error getting suggestions: $e');
      return [];
    }
  }

  /// Get trending/popular comics (for default display before search).
  /// Returns comics sorted by view count.
  Future<List<Comic>> getPopularComics({int limit = 20}) async {
    try {
      final querySnapshot = await _comicsCollection
          .where('approvalStatus', isEqualTo: ApprovalStatus.approved.value)
          .orderBy('viewCount', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs
          .map((doc) => Comic.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('[ComicSearchService] Error getting popular comics: $e');
      throw SearchException('Failed to get popular comics: $e');
    }
  }

  /// Get recently added comics.
  /// Returns comics sorted by creation date.
  Future<List<Comic>> getRecentComics({int limit = 20}) async {
    try {
      final querySnapshot = await _comicsCollection
          .where('approvalStatus', isEqualTo: ApprovalStatus.approved.value)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs
          .map((doc) => Comic.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('[ComicSearchService] Error getting recent comics: $e');
      throw SearchException('Failed to get recent comics: $e');
    }
  }
}

// =========================================================================
// CUSTOM EXCEPTION
// =========================================================================

/// Exception thrown when search operations fail.
class SearchException implements Exception {
  final String message;
  
  SearchException(this.message);
  
  @override
  String toString() => 'SearchException: $message';
}
