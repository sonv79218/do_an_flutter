import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// Unified transaction model for coin top-up and spend history.
/// Stored in `users/{uid}/transactions/{txnId}`.
class TopUpHistoryModel {
  final String orderId;
  final int amount; // VND
  final int coin; // coins gained (positive) or spent (negative)
  final bool isPaid;
  final bool isPending;
  final DateTime timestamp;

  const TopUpHistoryModel({
    required this.orderId,
    required this.amount,
    required this.coin,
    required this.isPaid,
    required this.isPending,
    required this.timestamp,
  });

  /// Create from Firestore document map.
  /// Supports both coin recharge (TOPUP) and coin spending (SPEND) records.
  ///
  /// Firestore document expected fields:
  /// - `amount` (int) — VND price, only set on TOPUP
  /// - `coin` (int) — coins gained/spent
  /// - `status` (String) — "SUCCESS" → isPaid, "PENDING" → isPending
  /// - `createdAt` (Timestamp) — transaction timestamp
  /// - `type` (String, optional) — "TOPUP" or "SPEND"
  /// - `comicId`, `comicTitle`, `chapterNumber` (optional, SPEND only)
  factory TopUpHistoryModel.fromMap(Map<String, dynamic> data, String id) {
    final status = (data['status'] ?? '').toString().toUpperCase();

    return TopUpHistoryModel(
      orderId: id,
      amount: data['amount'] as int? ?? 0,
      coin: data['coin'] as int? ?? 0,
      isPaid: status == 'SUCCESS',
      isPending: status == 'PENDING',
      timestamp: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// True if this is a coin top-up transaction (coin > 0).
  bool get isTopup => coin > 0;

  /// True if this is a coin spend transaction (coin < 0).
  bool get isSpend => coin < 0;

  /// Format amount (VND) with currency symbol, e.g. "1000₫".
  String get formattedAmount {
    return '$amount₫';
  }

  /// Format timestamp as readable string, e.g. "24/3/2026 14:05".
  String get formattedDate {
    return DateFormat('d/M/yyyy HH:mm').format(timestamp);
  }

  /// Convert to a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'orderId': orderId,
      'amount': amount,
      'coin': coin,
      'isPaid': isPaid,
      'isPending': isPending,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  /// Create a copy with updated fields.
  TopUpHistoryModel copyWith({
    String? orderId,
    int? amount,
    int? coin,
    bool? isPaid,
    bool? isPending,
    DateTime? timestamp,
  }) {
    return TopUpHistoryModel(
      orderId: orderId ?? this.orderId,
      amount: amount ?? this.amount,
      coin: coin ?? this.coin,
      isPaid: isPaid ?? this.isPaid,
      isPending: isPending ?? this.isPending,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}
