import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../services/genre_preference_service.dart';

/// Service for sending notifications to users when a new comic is created/approved
/// Uses genrePairs matching to target interested users
class ComicNotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GenrePreferenceService _genreService = GenrePreferenceService();

  // Backend API endpoint
  static const String _backendUrl = 'http://10.0.2.2:3000/api/notifications/newcomic';

  /// Generate all unique pairs (nC2) from a list of genres
  /// Delegates to GenrePreferenceService.generateGenrePairs
  List<String> generateGenrePairs(List<String> genres) {
    return GenrePreferenceService.generateGenrePairs(genres);
  }

  /// Get target user IDs that have matching genrePairs
  /// Queries users collection using arrayContains for each genre pair
  /// Returns unique userIds using Set to avoid duplicates
  ///
  /// Example:
  /// If comic has genres ["drama", "comedy"], generates pairs: ["comedy_drama"]
  /// Queries users where genrePairs arrayContains "comedy_drama"
  Future<Set<String>> getTargetUserIds(List<String> genres) async {
    if (genres.isEmpty) {
      return {};
    }

    try {
      // Generate genre pairs from comic genres
      final genrePairs = generateGenrePairs(genres);

      if (genrePairs.isEmpty) {
        print('[ComicNotification] No genre pairs generated from: $genres');
        return {};
      }

      print('[ComicNotification] Generated genre pairs: $genrePairs');

      final Set<String> userIds = <String>{};

      // Query users for each genre pair using arrayContains
      // Note: Firestore can only use one arrayContains per query
      // So we need to query each pair separately and combine results
      for (final pair in genrePairs) {
        try {
          final querySnapshot = await _firestore
              .collection('users')
              .where('genrePairs', arrayContains: pair)
              .get();

          for (final doc in querySnapshot.docs) {
            userIds.add(doc.id);
          }

          print('[ComicNotification] Found ${querySnapshot.docs.length} users for pair: $pair');
        } catch (e) {
          // Log error but continue with other pairs
          print('[ComicNotification] Error querying users for pair "$pair": $e');
        }
      }

      print('[ComicNotification] Total unique target users: ${userIds.length}');
      return userIds;
    } catch (e) {
      print('[ComicNotification] Error getting target user IDs: $e');
      return {};
    }
  }

  /// Get FCM tokens for a list of user IDs
  /// Retrieves fcmToken field from each user document
  /// Filters out null/empty tokens
  // Future<List<String>> getUserTokens(Set<String> userIds) async {
  //   if (userIds.isEmpty) {
  //     return [];
  //   }
  //
  //   try {
  //     final List<String> tokens = <String>[];
  //
  //     // Batch fetch user documents to get fcmTokens
  //     // Firestore allows max 10 documents per batched get
  //     final userIdList = userIds.toList();
  //     const batchSize = 10;
  //
  //     for (int i = 0; i < userIdList.length; i += batchSize) {
  //       final batch = userIdList.skip(i).take(batchSize).toList();
  //
  //       // Get all documents in parallel
  //       final futures = batch.map((uid) => _firestore.collection('users').doc(uid).get());
  //       final docs = await Future.wait(futures);
  //
  //       for (final doc in docs) {
  //         if (doc.exists && doc.data() != null) {
  //           final data = doc.data()!;
  //           final fcmToken = data['fcmToken'] as String?;
  //
  //           if (fcmToken != null && fcmToken.isNotEmpty) {
  //             tokens.add(fcmToken);
  //           }
  //         }
  //       }
  //     }
  //
  //     print('[ComicNotification] Found ${tokens.length} valid FCM tokens from ${userIds.length} users');
  //     return tokens;
  //   } catch (e) {
  //     print('[ComicNotification] Error getting user tokens: $e');
  //     return [];
  //   }
  // }
  Future<Map<String, String>> getUserTokensMap(Set<String> userIds) async {
    final Map<String, String> userTokenMap = {};

    for (final uid in userIds) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      final token = doc.data()?['fcmToken'];
      if (token != null && token.isNotEmpty) {
        userTokenMap[uid] = token; // 👈 map userId -> token
      }
    }

    return userTokenMap;
  }
  /// Send notification request to backend API
  /// Backend will handle actual FCM push notification delivery
  Future<bool> _sendNotificationToBackend({
    required String comicId,
    required String comicTitle,
    required List<String> comicGenres,
    required List<String> tokens,
    required List<String> userIds,
  }) async {
    if (tokens.isEmpty) {
      print('[ComicNotification] No tokens to send, skipping notification');
      return false;
    }

    try {
      // Get Firebase ID token for authorization
      final user = _auth.currentUser;
      if (user == null) {
        print('[ComicNotification] No authenticated user, cannot get ID token');
        return false;
      }

      final idToken = await user.getIdToken();

      // Prepare request body
      final body = {
        'comicId': comicId,
        'comicTitle': comicTitle,
        'comicGenres': comicGenres,
        'tokens': tokens,
        'userIds': userIds, // 👈 include userIds for backend processing
      };

      // Send POST request
      final response = await http.post(
        Uri.parse(_backendUrl),
        headers: {
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        print('[ComicNotification] Successfully sent notification to backend');
        print('[ComicNotification] Response: ${response.body}');
        return true;
      } else {
        print('[ComicNotification] Backend error: ${response.statusCode}');
        print('[ComicNotification] Response: ${response.body}');
        return false;
      }
    } catch (e) {
      print('[ComicNotification] Error sending notification to backend: $e');
      return false;
    }
  }

  /// Main notification flow - orchestrates the entire process
  /// 1. Generates genrePairs from comic genres
  /// 2. Queries matching users (by genrePairs)
  /// 3. Gets FCM tokens from those users
  /// 4. Sends notification via backend API
  ///
  /// Early returns (no error) if:
  /// - genres is empty
  /// - no matching users found
  /// - no tokens found
  ///
  /// Returns true if notification was sent successfully
  Future<bool> notifyUsersForNewComic({
    required String comicId,
    required String comicTitle,
    required List<String> comicGenres,
  }) async {
    print('[ComicNotification] Starting notification process for comic: $comicId - "$comicTitle"');
    // Validation: skip if genres empty
    if (comicGenres.isEmpty) {
      print('[ComicNotification] Comic has no genres, skipping notification');
      return false;
    }

    try {
      print('[ComicNotification] Starting notification flow for comic: $comicTitle');
      print('[ComicNotification] Comic genres: $comicGenres');

      // Step 1: Get target user IDs based on genrePairs
      final userIds = await getTargetUserIds(comicGenres);

      if (userIds.isEmpty) {
        print('[ComicNotification] No target users found, skipping notification');
        return false;
      }

      // Step 2: Get FCM tokens from target users
      // final tokens = await getUserTokens(userIds);
// Step 2 (NEW)
      final userTokenMap = await getUserTokensMap(userIds);

      if (userTokenMap.isEmpty) {
        print('[ComicNotification] No tokens');
        return false;
      }

// Tách ra 2 list
      final tokens = userTokenMap.values.toList();
      final targetUserIds = userTokenMap.keys.toList();
      if (tokens.isEmpty) {
        print('[ComicNotification] No FCM tokens found for target users, skipping notification');
        return false;
      }

      // Step 3: Send notification via backend API
      final success = await _sendNotificationToBackend(
        comicId: comicId,
        comicTitle: comicTitle,
        comicGenres: comicGenres,
        tokens: tokens,
          userIds: targetUserIds,
      );

      if (success) {
        print('[ComicNotification] Notification sent successfully for comic: $comicId');
      } else {
        print('[ComicNotification] Failed to send notification for comic: $comicId');
      }

      return success;
    } catch (e) {
      // Non-critical - log but don't throw
      print('[ComicNotification] Error in notification flow: $e');
      return false;
    }
  }
}
