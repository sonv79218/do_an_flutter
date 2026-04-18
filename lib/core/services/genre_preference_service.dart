import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/genres.dart';

const int genreIncrement = 5;
const int readingGenreIncrement = 2;
const Duration readingCooldown = Duration(minutes: 5);

/// Service for managing user's genre preferences
/// Handles genreStats, manualGenres, and favoriteGenres
class GenrePreferenceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==================== UTILITY FUNCTIONS ====================

  /// Generate all unique pairs (nC2) from a list of genres
  /// Each pair is sorted alphabetically and formatted as "genre1_genre2"
  /// Duplicates are removed using Set
  ///
  /// Example:
  /// Input: ["drama", "comedy", "adventure"]
  /// Output: ["adventure_comedy", "adventure_drama", "comedy_drama"]
  static List<String> generateGenrePairs(List<String> genres) {
    if (genres.length < 2) {
      return [];
    }

    // Remove duplicates and sort each pair alphabetically
    final uniqueGenres = genres.toSet().toList();
    final Set<String> pairs = <String>{};

    for (int i = 0; i < uniqueGenres.length; i++) {
      for (int j = i + 1; j < uniqueGenres.length; j++) {
        // Create sorted pair to ensure consistency
        final pair = [uniqueGenres[i], uniqueGenres[j]]..sort();
        pairs.add('${pair[0]}_${pair[1]}');
      }
    }

    return pairs.toList()..sort();
  }

  // ==================== MANUAL GENRES ====================

  /// Save user's manually selected genres with DIFF logic
  /// Handles ADD (+5) and REMOVE (-5) correctly
  /// Uses FieldValue.increment() to avoid overwriting existing stats
  Future<void> saveManualGenres(String userId, List<String> genres) async {
    if (userId.isEmpty) {
      throw Exception('User ID is empty');
    }

    try {
      // Step 1: Fetch existing manual genres for diff calculation
      final existingGenres = await loadManualGenres(userId);
      final normalizedNewGenres = AppGenres.normalizeList(genres);

      // Step 2: Calculate diff
      final oldSet = existingGenres.toSet();
      final newSet = normalizedNewGenres.toSet();

      final addedGenres = newSet.difference(oldSet).toList();
      final removedGenres = oldSet.difference(newSet).toList();

      print('[GenrePreference] Diff: added=$addedGenres, removed=$removedGenres');

      // Step 3: Use batch for atomic write
      final batch = _firestore.batch();
      final userRef = _firestore.collection('users').doc(userId);

      // Save manualGenres array
      batch.set(userRef, {
        'manualGenres': normalizedNewGenres,
        'manualGenresUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Increment for added genres (+5 each)
      for (final genre in addedGenres) {
        batch.update(userRef, {
          'genreStats.$genre': FieldValue.increment(genreIncrement),
        });
      }

      // Decrement for removed genres (-5 each, not below 0)
      // We use increment and let Firestore handle clamping (if possible)
      // For safety, we'll check and clamp in a separate transaction
      for (final genre in removedGenres) {
        batch.update(userRef, {
          'genreStats.$genre': FieldValue.increment(-genreIncrement),
        });
      }

      await batch.commit();

      // Step 4: Clamp genreStats to prevent negative values
      // This is done in a separate write to ensure atomicity of the main batch
      if (removedGenres.isNotEmpty) {
        await _clampNegativeGenreStats(userId, removedGenres);
      }

      print('[GenrePreference] Saved manual genres for user $userId: $normalizedNewGenres');
    } catch (e) {
      print('[GenrePreference] Error saving manual genres: $e');
      rethrow;
    }
  }

  /// Clamp genreStats values to not go below 0
  Future<void> _clampNegativeGenreStats(String userId, List<String> genres) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return;

      final genreStats = userDoc.data()?['genreStats'] as Map<String, dynamic>?;
      if (genreStats == null) return;

      final batch = _firestore.batch();
      final userRef = _firestore.collection('users').doc(userId);

      for (final genre in genres) {
        final currentValue = genreStats[genre] as int?;
        if (currentValue != null && currentValue < 0) {
          batch.update(userRef, {
            'genreStats.$genre': 0,
          });
          print('[GenrePreference] Clamped $genre to 0 (was $currentValue)');
        }
      }

      await batch.commit();
    } catch (e) {
      // Non-critical - just log
      print('[GenrePreference] Warning: Could not clamp negative values: $e');
    }
  }

  /// Load user's manual genres from Firestore
  Future<List<String>> loadManualGenres(String userId) async {
    if (userId.isEmpty) return [];

    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      if (!doc.exists || doc.data() == null) {
        return [];
      }

      final manualGenres = doc.data()!['manualGenres'];
      if (manualGenres is List) {
        return manualGenres.cast<String>();
      }
      return [];
    } catch (e) {
      print('[GenrePreference] Error loading manual genres: $e');
      return [];
    }
  }

  /// Check if user has completed genre selection (manualGenres not null/empty)
  Future<bool> hasCompletedGenreSelection(String userId) async {
    if (userId.isEmpty) return false;

    try {
      final genres = await loadManualGenres(userId);
      return genres.isNotEmpty;
    } catch (e) {
      print('[GenrePreference] Error checking genre selection: $e');
      return false;
    }
  }

  // ==================== GENRE STATS ====================

  /// Update genreStats for a comic being favorited/unfavorited
  /// Uses Firestore batch write for atomicity
  Future<void> updateGenreStatsForFavorite({
    required String userId,
    required List<String> comicGenres,
    required bool isFavorite,
  }) async {
    if (userId.isEmpty || comicGenres.isEmpty) return;

    try {
      final batch = _firestore.batch();
      final userRef = _firestore.collection('users').doc(userId);

      for (final genre in comicGenres) {
        if (isFavorite) {
          batch.update(userRef, {
            'genreStats.$genre': FieldValue.increment(genreIncrement),
          });
        } else {
          batch.update(userRef, {
            'genreStats.$genre': FieldValue.increment(-genreIncrement),
          });
        }
      }

      await batch.commit();
      print('[GenrePreference] Updated genreStats for ${isFavorite ? "favorite" : "unfavorite"}');
    } catch (e) {
      print('[GenrePreference] Error updating genreStats for favorite: $e');
      rethrow;
    }
  }

  /// Update genreStats for reading activity
  /// Increments genre score by +2 per genre
  Future<void> updateGenreStatsForReading({
    required String userId,
    required List<String> comicGenres,
  }) async {
    if (userId.isEmpty || comicGenres.isEmpty) return;

    try {
      final batch = _firestore.batch();
      final userRef = _firestore.collection('users').doc(userId);

      for (final genre in comicGenres) {
        batch.update(userRef, {
          'genreStats.$genre': FieldValue.increment(readingGenreIncrement),
        });
      }
      await batch.commit();
      print('[GenrePreference] Updated genreStats for reading');
    } catch (e) {
      print('[GenrePreference] Error updating genreStats for reading: $e');
      rethrow;
    }
  }

  /// Get genreStats for a user
  Future<Map<String, int>> getGenreStats(String userId) async {
    if (userId.isEmpty) return {};

    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();

      if (!userDoc.exists) {
        return {};
      }

      final genreStats = userDoc.data()?['genreStats'] as Map<String, dynamic>?;

      if (genreStats == null) {
        return {};
      }

      return genreStats.map((key, value) => MapEntry(key, value as int? ?? 0));
    } catch (e) {
      print('[GenrePreference] Error getting genreStats: $e');
      return {};
    }
  }

  // ==================== FAVORITE GENRES ====================

  /// Compute favoriteGenres from genreStats
  /// Sorts genres by score descending, returns top N genres with score > 0
  Future<List<String>> computeFavoriteGenres(String userId, {int topN = 3}) async {
    if (userId.isEmpty) return [];

    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();

      if (!userDoc.exists) {
        return [];
      }

      final genreStats = userDoc.data()?['genreStats'] as Map<String, dynamic>?;

      if (genreStats == null || genreStats.isEmpty) {
        return [];
      }

      // Filter out genres with score <= 0 and sort by score descending
      final sortedGenres = genreStats.entries
          .where((entry) {
            final score = entry.value;
            return score is int && score > 0;
          })
          .toList()
        ..sort((a, b) {
          final scoreA = a.value as int;
          final scoreB = b.value as int;
          return scoreB.compareTo(scoreA);
        });

      // Return top N genres
      final favoriteGenres = sortedGenres
          .take(topN)
          .map((entry) => entry.key)
          .toList();

      print('[GenrePreference] Computed favoriteGenres: $favoriteGenres');
      return favoriteGenres;
    } catch (e) {
      print('[GenrePreference] Error computing favoriteGenres: $e');
      return [];
    }
  }

  /// Save favoriteGenres to user document
  Future<void> saveFavoriteGenres(String userId, List<String> genres) async {
    if (userId.isEmpty) {
      throw Exception('User ID is empty');
    }

    try {
      await _firestore.collection('users').doc(userId).set({
        'favoriteGenres': genres,
        'favoriteGenresUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('[GenrePreference] Saved favoriteGenres: $genres');
    } catch (e) {
      print('[GenrePreference] Error saving favoriteGenres: $e');
      rethrow;
    }
  }

  /// Save favoriteGenres AND genrePairs in a single Firestore operation
  /// This ensures both fields are updated atomically
  ///
  /// Usage:
  /// await saveFavoriteGenresWithPairs(userId, selectedGenres);
  Future<void> saveFavoriteGenresWithPairs(String userId, List<String> genres) async {
    if (userId.isEmpty) {
      throw Exception('User ID is empty');
    }

    try {
      // Clean input: remove duplicates and null/empty values
      final cleanedGenres = genres
          .where((g) => g != null && g.trim().isNotEmpty)
          .map((g) => g!.trim())
          .toSet()
          .toList();

      // Generate genre pairs from cleaned genres
      final genrePairs = generateGenrePairs(cleanedGenres);

      // Save both fields in ONE Firestore call using SetOptions(merge: true)
      await _firestore.collection('users').doc(userId).set({
        'favoriteGenres': cleanedGenres,
        'genrePairs': genrePairs,
        'favoriteGenresUpdatedAt': FieldValue.serverTimestamp(),
        'genrePairsUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('[GenrePreference] Saved favoriteGenres and genrePairs for user $userId');
      print('[GenrePreference] favoriteGenres: $cleanedGenres');
      print('[GenrePreference] genrePairs: $genrePairs');
    } catch (e) {
      print('[GenrePreference] Error saving favoriteGenres with genrePairs: $e');
      rethrow;
    }
  }

  /// Get favoriteGenres for a user
  Future<List<String>> getFavoriteGenres(String userId) async {
    if (userId.isEmpty) return [];

    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();

      if (!userDoc.exists) {
        return [];
      }

      final favoriteGenres = userDoc.data()?['favoriteGenres'];

      if (favoriteGenres is List) {
        return favoriteGenres.cast<String>();
      }

      return [];
    } catch (e) {
      print('[GenrePreference] Error getting favoriteGenres: $e');
      return [];
    }
  }

  /// Get genrePairs for a user
  Future<List<String>> getGenrePairs(String userId) async {
    if (userId.isEmpty) return [];

    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();

      if (!userDoc.exists) {
        return [];
      }

      final genrePairs = userDoc.data()?['genrePairs'];

      if (genrePairs is List) {
        return genrePairs.cast<String>();
      }

      return [];
    } catch (e) {
      print('[GenrePreference] Error getting genrePairs: $e');
      return [];
    }
  }

  /// Full cycle: save manual genres with DIFF, compute and save favoriteGenres
  /// Non-critical steps won't cause failure if they fail
  Future<List<String>> saveManualGenresWithFavorites(
    String userId,
    List<String> genres,
  ) async {
    List<String> favoriteGenres = [];

    // Step 1: Save manual genres with diff logic (CRITICAL - must succeed)
    try {
      await saveManualGenres(userId, genres);
      print('[GenrePreference] Step 1: Saved manual genres with diff successfully');
    } catch (e) {
      // CRITICAL: This must succeed, so rethrow
      print('[GenrePreference] Step 1 FAILED: $e');
      rethrow;
    }

    // Step 2: Compute favoriteGenres (non-critical)
    try {
      favoriteGenres = await computeFavoriteGenres(userId);
      print('[GenrePreference] Step 2: Computed favoriteGenres: $favoriteGenres');
    } catch (e) {
      // Non-critical: log but don't fail
      print('[GenrePreference] Step 2 WARNING: Could not compute favorites: $e');
      // Fallback: use the just-selected genres as favorites
      favoriteGenres = genres;
    }

    // Step 3: Save favoriteGenres (non-critical)
    try {
      await saveFavoriteGenres(userId, favoriteGenres);
      print('[GenrePreference] Step 3: Saved favoriteGenres successfully');
    } catch (e) {
      // Non-critical: log but don't fail
      print('[GenrePreference] Step 3 WARNING: Could not save favorites: $e');
      // Continue anyway - data is still saved
    }
    // Step 4: Generate and save genrePairs (non-critical)
    try{      final genrePairs = generateGenrePairs(favoriteGenres);
      print('[GenrePreference] Generated genrePairs: $genrePairs');
      await _firestore.collection('users').doc(userId).set({
        'genrePairs': genrePairs,
        'genrePairsUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('[GenrePreference] Warning: Could not save genre pairs: $e');
    }
    print('[GenrePreference] Completed saveManualGenresWithFavorites: $favoriteGenres');
    return favoriteGenres;
  }

  // ==================== SKIP ONBOARDING ====================

  /// Skip onboarding - initialize empty preferences
  /// User can still get recommendations from reading history later
  Future<void> skipOnboarding(String userId) async {
    if (userId.isEmpty) return;

    try {
      // Initialize empty genreStats, favoriteGenres, and genrePairs
      await _firestore.collection('users').doc(userId).set({
        'manualGenres': <String>[],
        'favoriteGenres': <String>[],
        'genrePairs': <String>[],
        'genreStats': <String, int>{},
        'onboardingCompletedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('[GenrePreference] Skipped onboarding for user $userId');
    } catch (e) {
      print('[GenrePreference] Error skipping onboarding: $e');
      // Non-critical - just log
    }
  }

  // ==================== READING HISTORY ====================

  /// Save reading history entry
  Future<void> saveReadingHistory({
    required String userId,
    required String comicId,
  }) async {
    if (userId.isEmpty || comicId.isEmpty) return;

    try {
      final historyRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('readingHistory')
          .doc(comicId);

      await historyRef.set({
        'comicId': comicId,
        'lastReadAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('[GenrePreference] Saved reading history for comic: $comicId');
    } catch (e) {
      print('[GenrePreference] Error saving reading history: $e');
    }
  }

  /// Check if user can update genre preferences (cooldown check)
  Future<bool> canUpdateGenrePreferences(String userId, String comicId) async {
    if (userId.isEmpty || comicId.isEmpty) return true;

    try {
      final historyRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('readingHistory')
          .doc(comicId);

      final doc = await historyRef.get();

      if (!doc.exists || doc.data() == null) {
        return true;
      }

      final lastReadAt = doc.data()?['lastReadAt'] as Timestamp?;

      if (lastReadAt == null) {
        return true;
      }

      final elapsed = DateTime.now().difference(lastReadAt.toDate());
      return elapsed >= readingCooldown;
    } catch (e) {
      print('[GenrePreference] Error checking cooldown: $e');
      return true;
    }
  }

  /// Get last read timestamp for a comic
  Future<DateTime?> getLastReadAt(String userId, String comicId) async {
    if (userId.isEmpty || comicId.isEmpty) return null;

    try {
      final historyRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('readingHistory')
          .doc(comicId);

      final doc = await historyRef.get();

      if (!doc.exists) {
        return null;
      }

      final lastReadAt = doc.data()?['lastReadAt'] as Timestamp?;
      return lastReadAt?.toDate();
    } catch (e) {
      print('[GenrePreference] Error getting last read timestamp: $e');
      return null;
    }
  }

  /// Full cycle: track reading, update genreStats, compute and save favoriteGenres
  Future<bool> trackReading({
    required String userId,
    required String comicId,
    required List<String> comicGenres,
  }) async {
    if (userId.isEmpty || comicId.isEmpty || comicGenres.isEmpty) {
      return false;
    }

    // Check cooldown
    final canUpdate = await canUpdateGenrePreferences(userId, comicId);

    if (!canUpdate) {
      print('[GenrePreference] Skipping genre update due to cooldown for comic: $comicId');
      // Still save reading history
      await saveReadingHistory(userId: userId, comicId: comicId);
      return false;
    }

    // Save reading history
    await saveReadingHistory(userId: userId, comicId: comicId);

    // Update genreStats for reading
    await updateGenreStatsForReading(
      userId: userId,
      comicGenres: comicGenres,
    );

    // Compute and save favoriteGenres
    final favoriteGenres = await computeFavoriteGenres(userId);
    await saveFavoriteGenres(userId, favoriteGenres);
    // Step 4: Generate and save genrePairs (non-critical)
    try{      final genrePairs = generateGenrePairs(favoriteGenres);
    print('[GenrePreference] Generated genrePairs: $genrePairs');
    await _firestore.collection('users').doc(userId).set({
      'genrePairs': genrePairs,
      'genrePairsUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    } catch (e) {
      print('[GenrePreference] Warning: Could not save genre pairs: $e');
    }



    return true;
  }

  Future<void> recalculatePreferences(String userId) async {
    try {
      // 1. Compute favoriteGenres từ genreStats
      final favoriteGenres = await computeFavoriteGenres(userId);

      // 2. Generate genrePairs
      final genrePairs = generateGenrePairs(favoriteGenres);

      // 3. Save ALL trong 1 lần
      await _firestore.collection('users').doc(userId).set({
        'favoriteGenres': favoriteGenres,
        'genrePairs': genrePairs,
        'favoriteGenresUpdatedAt': FieldValue.serverTimestamp(),
        'genrePairsUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('[GenrePreference] Recalculated preferences');
    } catch (e) {
      print('[GenrePreference] Error recalculating preferences: $e');
    }
  }
}