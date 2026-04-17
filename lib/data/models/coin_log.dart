import 'package:cloud_firestore/cloud_firestore.dart';

/// Enum representing the type of coin transaction
enum CoinLogType {
  deposit,
  spend;

  /// Create from Firestore string value
  static CoinLogType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'deposit':
        return CoinLogType.deposit;
      case 'spend':
        return CoinLogType.spend;
      default:
        return CoinLogType.spend;
    }
  }

  /// Convert to Firestore string value
  String toFirestoreString() {
    return name;
  }
}

/// Model representing a single coin transaction log entry.
/// Stored globally in `coin_logs` collection.
class CoinLog {
  final String id;
  final String uid;
  final CoinLogType type;
  final int coins;
  final int balanceAfter;
  final String description;
  final DateTime createdAt;

  const CoinLog({
    required this.id,
    required this.uid,
    required this.type,
    required this.coins,
    required this.balanceAfter,
    required this.description,
    required this.createdAt,
  });

  /// Create CoinLog from Firestore document
  factory CoinLog.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return CoinLog(
      id: doc.id,
      uid: data['uid'] as String? ?? '',
      type: CoinLogType.fromString(data['type'] as String? ?? 'spend'),
      coins: data['coins'] as int? ?? 0,
      balanceAfter: data['balanceAfter'] as int? ?? 0,
      description: data['description'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Create CoinLog from Firestore map (with document ID)
  factory CoinLog.fromMap(Map<String, dynamic> data, String id) {
    return CoinLog(
      id: id,
      uid: data['uid'] as String? ?? '',
      type: CoinLogType.fromString(data['type'] as String? ?? 'spend'),
      coins: data['coins'] as int? ?? 0,
      balanceAfter: data['balanceAfter'] as int? ?? 0,
      description: data['description'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'type': type.toFirestoreString(),
      'coins': coins,
      'balanceAfter': balanceAfter,
      'description': description,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Check if this is a deposit transaction
  bool get isDeposit => type == CoinLogType.deposit;

  /// Check if this is a spend transaction
  bool get isSpend => type == CoinLogType.spend;

  /// Get formatted coins display (e.g., "+100" or "-10")
  String get formattedCoins {
    final prefix = isDeposit ? '+' : '';
    return '$prefix$coins xu';
  }

  @override
  String toString() {
    return 'CoinLog(id: $id, type: $type, coins: $coins, description: $description)';
  }
}
