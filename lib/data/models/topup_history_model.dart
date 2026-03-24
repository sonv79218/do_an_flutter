import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// Top-up History Model
/// Represents a single top-up transaction
class TopUpHistoryModel {
  final String orderId;
  final int amount;
  final int coin;
  final String status;
  final DateTime createdAt;

  const TopUpHistoryModel({
    required this.orderId,
    required this.amount,
    required this.coin,
    required this.status,
    required this.createdAt,
  });

  /// Create from JSON response
  // factory TopUpHistoryModel.fromMap(Map<String, dynamic> json,String id,) {
  //   return TopUpHistoryModel(
  //     orderId: json['orderId'] as String? ?? '',
  //     amount: json['amount'] as int? ?? 0,
  //     coin: json['coin'] as int? ?? 0,
  //     status: json['status'] as String? ?? 'pending',
  //     createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
  //   );
  // }
  factory TopUpHistoryModel.fromMap(
      Map<String, dynamic> map,
      String id,
      ) {
    final rawStatus = (map['status'] ?? '').toString();

    String normalizedStatus;
    switch (rawStatus) {
      case 'SUCCESS':
        normalizedStatus = 'paid';
        break;
      case 'PENDING':
        normalizedStatus = 'pending';
        break;
      default:
        normalizedStatus = 'failed';
    }

    return TopUpHistoryModel(
      orderId: id,
      amount: map['price'] ?? 0,
      coin: map['amount'] ?? 0,
      status: normalizedStatus,
      createdAt:
      (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'amount': amount,
      'coin': coin,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Check if status is paid
  bool get isPaid => status == 'paid';

  /// Check if status is pending
  bool get isPending => status == 'pending';

  /// Check if status is failed
  bool get isFailed => status == 'failed';

  /// Format amount as VND currency
  String get formattedAmount {
    final formatter = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    return formatter.format(amount);
  }

  /// Format date as dd/MM/yyyy HH:mm
  String get formattedDate {
    final formatter = DateFormat('dd/MM/yyyy HH:mm');
    return formatter.format(createdAt);
  }

  /// Create a copy with updated fields
  TopUpHistoryModel copyWith({
    String? orderId,
    int? amount,
    int? coin,
    String? status,
    DateTime? createdAt,
  }) {
    return TopUpHistoryModel(
      orderId: orderId ?? this.orderId,
      amount: amount ?? this.amount,
      coin: coin ?? this.coin,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}



