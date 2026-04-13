import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/models/topup_history_model.dart';
import '../models/coin_package.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Payment Service for handling payment-related API calls
class PaymentService {
  static const String _baseUrl = 'http://10.0.2.2:3000/api';
  final FirebaseFirestore _firestore;

  PaymentService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Get coin packages from backend API
  // Future<List<CoinPackage>> getCoinPackages() async {
  //   try {
  //     final token = await _getToken();
  //     if (token == null) {
  //       throw Exception('User not authenticated');
  //     }
  //
  //     final response = await http.get(
  //       Uri.parse('$_baseUrl/payments/packages'),
  //       headers: {
  //         'Content-Type': 'application/json',
  //         'Authorization': 'Bearer $token',
  //       },
  //     );
  //
  //     if (response.statusCode == 200) {
  //       final List<dynamic> data = json.decode(response.body);
  //       return data.map((json) => CoinPackage.fromJson(json)).toList();
  //     } else if (response.statusCode == 401) {
  //       throw Exception('Unauthorized. Please login again.');
  //     } else {
  //       throw Exception('Failed to load packages: ${response.statusCode}');
  //     }
  //   } catch (e) {
  //     print('Error fetching coin packages: $e');
  //     rethrow;
  //   }
  // }

  Future<List<CoinPackage>> getCoinPackages() async {
    final snapshot = await FirebaseFirestore.instance
        .collection("coin_packages")
        .where("isActive", isEqualTo: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return CoinPackage(
        id: doc.id,
        code: data["code"],
        coins: data["coins"],
        price: data["price"],
        currency: data["currency"],
        provider: List<String>.from(data["provider"] ?? []),
      );
    }).toList();
  }
  /// DEMO PAYMENT
  Future<void> demoRecharge({
    required int coins,
    required int amount,
  }) async {

    await http.post(
      Uri.parse("$_baseUrl/payments/demo"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "coins": coins,
        "amount": amount
      }),
    );
  }
  /// Get Bearer token from Firebase Auth
  Future<String?> _getToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return await user.getIdToken();
  }

  /// Create MoMo payment order
  /// Returns the payUrl to redirect user for payment
  Future<String> createMoMoPayment(String packageId) async {
    try {
      final token = await _getToken();
      if (token == null) {
        throw Exception('User not authenticated');
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/payments/momo/create'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          "provider": "momo",
          'packageId': packageId,
        }),
      );

      if (response.statusCode == 201) {
        print("MoMo response body: ${response.body}");
        print("RAW BODY: ${response.body}");
        print("MoMo response status code: ${response.statusCode}");

        final data = json.decode(response.body);
        final payUrl = data['data']?['deeplink'] ?? data['data']?['payUrl'];
        final deeplink = data['data']?['deeplink'];

        if (deeplink == null) {
          throw Exception("MoMo deeplink missing: $data");
        }

        return deeplink as String;
      } else if (response.statusCode == 401) {
        throw Exception('Unauthorized. Please login again.');
      } else {
        throw Exception('Failed to create MoMo payment: ${response.statusCode}');
      }
    } catch (e) {
      print('Error creating MoMo payment: $e');
      rethrow;
    }
  }

  /// Create ZaloPay payment order
  /// Returns the payUrl to redirect user for payment
  Future<String> createZaloPayPayment(String packageId) async {
    try {
      final token = await _getToken();
      if (token == null) {
        throw Exception('User not authenticated');
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/payments/zalopay/create'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'packageId': packageId,
        }),
      );

      if (response.statusCode == 201) {
        print("ZaloPay response body: ${response.body}");

        final data = json.decode(response.body);
        final payUrl = data['data']?['deeplink'] ?? data['data']?['payUrl'];

        if (payUrl == null) {
          throw Exception("ZaloPay payUrl missing: $data");
        }

        return payUrl as String;
      } else if (response.statusCode == 401) {
        throw Exception('Unauthorized. Please login again.');
      } else {
        throw Exception('Failed to create ZaloPay payment: ${response.statusCode}');
      }
    } catch (e) {
      print('Error creating ZaloPay payment: $e');
      rethrow;
    }
  }

  /// Get top-up history from API
  // Future<List<TopUpHistoryModel>> getTopUpHistory() async {
  //   try {
  //     final token = await _getToken();
  //     if (token == null) {
  //       throw Exception('User not authenticated');
  //     }
  //
  //     final response = await http.get(
  //       Uri.parse('$_baseUrl/payment/history'),
  //       headers: {
  //         'Content-Type': 'application/json',
  //         'Authorization': 'Bearer $token',
  //       },
  //     );
  //
  //     if (response.statusCode == 200) {
  //       final List<dynamic> data = json.decode(response.body);
  //       return data.map((json) => TopUpHistoryModel.fromJson(json)).toList();
  //     } else if (response.statusCode == 401) {
  //       throw Exception('Unauthorized. Please login again.');
  //     } else {
  //       throw Exception('Failed to load history: ${response.statusCode}');
  //     }
  //   } catch (e) {
  //     print('Error fetching top-up history: $e');
  //     rethrow;
  //   }
  // }
  Future<List<TopUpHistoryModel>> getTopUpHistory(String uid) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('transactions')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return TopUpHistoryModel.fromMap(data, doc.id);
      }).toList();
    } catch (e) {
      print('Error fetching top-up history: $e');
      rethrow;
    }
  }
  // ==================== FIRESTORE TRANSACTIONS ====================

  /// Save a successful top-up transaction to Firestore.
  ///
  /// Writes to both the global `transactions/{txnId}` collection and the
  /// user's subcollection `users/{uid}/transactions/{txnId}` atomically.
  ///
  /// Also increments the user's coin balance by [amount].
  ///
  /// Uses a Firestore [runTransaction] to ensure all writes succeed together
  /// or all roll back on failure.
  ///
  /// Example data structure:
  /// {
  ///   "type": "TOPUP",
  ///   "userId": "<uid>",
  ///   "packageCode": "<package_id>",
  ///   "amount": 100,
  ///   "price": 10000,
  ///   "currency": "VND",
  ///   "method": "momo",
  ///   "status": "SUCCESS",
  ///   "createdAt": FieldValue.serverTimestamp()
  /// }
  ///
  /// Throws if:
  /// - [uid] or [txnId] is empty/null
  /// - [data] is null
  /// - Any Firestore write fails
  Future<void> saveTransaction({
    required String uid,
    required String txnId,
    required Map<String, dynamic> data,
  }) async {
    // --- Input validation ---
    if (uid.isEmpty) {
      throw ArgumentError.notNull('uid');
    }
    if (txnId.isEmpty) {
      throw ArgumentError.notNull('txnId');
    }
    if (data == null) {
      throw ArgumentError.notNull('data');
    }

    final amount = data['amount'] as int? ?? 0;

    // --- References ---
    final globalTxnRef = _firestore.collection('transactions').doc(txnId);
    final userTxnRef  = _firestore.collection('users').doc(uid)
                                   .collection('transactions').doc(txnId);
    final userRef     = _firestore.collection('users').doc(uid);

    // --- Atomic batch write ---
    await _firestore.runTransaction((txn) async {
      // 1) Write to global transactions collection
      txn.set(globalTxnRef, {
        ...data,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 2) Write to user's subcollection
      txn.set(userTxnRef, {
        ...data,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 3) Increment user's coin balance
      //    Uses Firestore increment — safe under concurrent writes
      txn.update(userRef, {
        'coins': FieldValue.increment(amount),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Get a single transaction by ID (from the global collection).
  Future<Map<String, dynamic>?> getTransaction(String txnId) async {
    final doc = await _firestore.collection('transactions').doc(txnId).get();
    if (!doc.exists) return null;
    return doc.data();
  }

  /// Stream of a user's top-up history (from their subcollection).
  Stream<List<Map<String, dynamic>>> watchUserTransactions(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('transactions')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.data()).toList());
  }
}



