import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_app/data/models/coin_log.dart';

/// Service for managing coin transaction logs.
/// Logs are stored globally in `coin_logs` collection.
class CoinLogService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get reference to coin_logs collection
  CollectionReference<Map<String, dynamic>> get _coinLogsCollection =>
      _firestore.collection('coin_logs');

  // ==================== READ ====================

  /// Get coin logs for a user (one-time fetch)
  /// Sorted by createdAt descending (newest first)
  Future<List<CoinLog>> getCoinLogsByUser(String uid) async {
    try {
      final snapshot = await _coinLogsCollection
          .where('uid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => CoinLog.fromFirestore(doc)).toList();
    } catch (e) {
      print('[CoinLogService] Error fetching logs: $e');
      rethrow;
    }
  }

  /// Stream coin logs for a user (real-time updates)
  /// Sorted by createdAt descending (newest first)
  Stream<List<CoinLog>> streamCoinLogsByUser(String uid) {
    return _coinLogsCollection
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => CoinLog.fromFirestore(doc)).toList());
  }

  /// Get coin logs filtered by type (one-time fetch)
  Future<List<CoinLog>> getCoinLogsByUserAndType(
    String uid,
    CoinLogType type,
  ) async {
    try {
      final snapshot = await _coinLogsCollection
          .where('uid', isEqualTo: uid)
          .where('type', isEqualTo: type.toFirestoreString())
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => CoinLog.fromFirestore(doc)).toList();
    } catch (e) {
      print('[CoinLogService] Error fetching filtered logs: $e');
      rethrow;
    }
  }

  /// Stream coin logs filtered by type (real-time updates)
  Stream<List<CoinLog>> streamCoinLogsByUserAndType(
    String uid,
    CoinLogType type,
  ) {
    return _coinLogsCollection
        .where('uid', isEqualTo: uid)
        .where('type', isEqualTo: type.toFirestoreString())
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => CoinLog.fromFirestore(doc)).toList());
  }

  // ==================== WRITE (for testing/admin) ====================

  /// Create a coin log entry (typically called by backend/services)
  Future<void> createCoinLog({
    required String uid,
    required CoinLogType type,
    required int coins,
    required int balanceAfter,
    required String description,
  }) async {
    try {
      await _coinLogsCollection.add({
        'uid': uid,
        'type': type.toFirestoreString(),
        'coins': coins,
        'balanceAfter': balanceAfter,
        'description': description,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('[CoinLogService] Error creating log: $e');
      rethrow;
    }
  }

  // ==================== HELPERS ====================

  /// Get the latest balance from the most recent log
  Future<int> getLatestBalance(String uid) async {
    try {
      final snapshot = await _coinLogsCollection
          .where('uid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return 0;

      final data = snapshot.docs.first.data();
      return data['balanceAfter'] as int? ?? 0;
    } catch (e) {
      print('[CoinLogService] Error getting latest balance: $e');
      return 0;
    }
  }
}
