import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:my_app/core/controllers/recharge_controller.dart';
import 'package:my_app/core/models/coin_package.dart';
import 'package:my_app/core/services/payment_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:my_app/core/services/payment_service.dart';
import 'package:my_app/momo.dart';
import 'package:my_app/core/services/backend_service.dart';
/// Payment method enum
enum PaymentMethod {
  momo,
  zalopay,
  test,
}
const String _baseUrl = 'http://10.0.2.2:3000/api';
final FirebaseFirestore _firestore = FirebaseFirestore.instance;
/// Extension for PaymentMethod display properties
extension PaymentMethodExtension on PaymentMethod {
  String get displayName {
    switch (this) {
      case PaymentMethod.momo:
        return 'MoMo';
      case PaymentMethod.zalopay:
        return 'ZaloPay';
      case PaymentMethod.test:
        return 'Test Payment';
    }
  }

  IconData get icon {
    switch (this) {
      case PaymentMethod.momo:
        return Icons.qr_code;
      case PaymentMethod.zalopay:
        return Icons.smartphone;
      case PaymentMethod.test:
        return Icons.bug_report;
    }
  }

  Color get color {
    switch (this) {
      case PaymentMethod.momo:
        return const Color(0xFFAD2477);
      case PaymentMethod.zalopay:
        return const Color(0xFF0064E0);
      case PaymentMethod.test:
        return Colors.orange;
    }
  }

  bool get isTestMethod {
    return this == PaymentMethod.test;
  }
}

/// Recharge Screen (Nạp xu)
/// 
/// Allows users to select coin packages and top up their balance
class RechargeScreen extends StatelessWidget {
  const RechargeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nạp xu'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Current coin balance
              _buildBalanceCard(context),
              
              const SizedBox(height: 24),
              
              // Section title
              Text(
                'Chọn gói xu',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: 12),
              
              // Package list
              Expanded(
                child: _buildPackageList(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build current balance display card
  Widget _buildBalanceCard(BuildContext context) {
    return Consumer<RechargeController>(
      builder: (context, controller, child) {
        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.monetization_on,
                  color: Colors.amber,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Text(
                  'Số xu hiện tại: ',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                // ElevatedButton(onPressed: () {
                //   openMoMo();
                // }, child: Text("open momo")),
                const SizedBox(height: 12),
                Text(
                  '${controller.currentCoins}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                ElevatedButton(
                  onPressed:  () => mockMoMoFullCallback(context),
                  child: const Text("Test MoMo Success"),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  _getToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('User not logged in');
    }
    final idToken = await user.getIdToken();
    return idToken;
  }


  Future<void> mockMoMoFullCallback(BuildContext context) async {
    final token = await _getToken();

    final response = await http.post(
      Uri.parse('$_baseUrl/payments/momo/callback'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({
        "partnerCode": "MOMO",
        "orderId": "pay_mo1ad4yz_0adcd829",
        "requestId": "momo_mo1ad5ol_58b71d2b",
        "amount": 10000,
        "orderInfo": "Purchase 100 coins",
        "orderType": "momo_wallet",
        "transId": 'pay_mo1ad4yz_0adcd829',
        "resultCode": 0,
        "message": "Successful",
        "payType": "qr",
        "responseTime": 1776329996018,
        "extraData": "eyJ0cmFuc2FjdGlvbklkIjoicGF5X21vMTkwam8zX2JlMWUxZTM5In0=",
        "signature": "YOUR_GENERATED_SIGNATURE"
      }),
    );

    print(response.body);
  }
  /// Build selectable package cards list
  Widget _buildPackageList(BuildContext context) {
    final paymentService = PaymentService();

    return FutureBuilder<List<CoinPackage>>(
      future: paymentService.getCoinPackages(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  'Lỗi tải gói xu: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    // Trigger rebuild to retry
                    (context as Element).markNeedsBuild();
                  },
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          );
        }

        final packages = snapshot.data ?? [];

        if (packages.isEmpty) {
          return const Center(
            child: Text('Không có gói xu nào khả dụng'),
          );
        }

        return _PackageListView(packages: packages);
      },
    );
  }
}

/// Package list view widget
class _PackageListView extends StatefulWidget {
  final List<CoinPackage> packages;

  const _PackageListView({required this.packages});

  @override
  State<_PackageListView> createState() => _PackageListViewState();
}

class _PackageListViewState extends State<_PackageListView> {
  CoinPackage? _selectedPackage;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: widget.packages.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final package = widget.packages[index];
        final isSelected = _selectedPackage == package;

        return _PackageCard(
          package: package,
          isSelected: isSelected,
          onTap: () {
            setState(() {
              _selectedPackage = package;
            });
            _showConfirmationDialog(context, package);
          },
        );
      },
    );
  }

  /// Show confirmation dialog
  void _showConfirmationDialog(BuildContext context, CoinPackage package) {
    showDialog(
      context: context,
      builder: (context) => _ConfirmationDialog(
        package: package,
        onCancel: () {
          Navigator.of(context).pop();
          setState(() {
            _selectedPackage = null;
          });
        },
      ),
    );
  }
}

/// Package card widget
class _PackageCard extends StatelessWidget {
  final CoinPackage package;
  final bool isSelected;
  final VoidCallback onTap;

  const _PackageCard({
    required this.package,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: isSelected ? 4 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected 
              ? Theme.of(context).primaryColor 
              : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
          child: Row(
            children: [
              // Coin icon
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: const Icon(
                  Icons.monetization_on,
                  color: Colors.amber,
                  size: 32,
                ),
              ),
              
              const SizedBox(width: 16),
              
              // Coin amount
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${package.coins} xu',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      package.formattedPrice,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              
              // Selection indicator
              if (isSelected)
                Icon(
                  Icons.check_circle,
                  color: Theme.of(context).primaryColor,
                  size: 28,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Confirmation dialog for payment
class _ConfirmationDialog extends StatefulWidget {
  final CoinPackage package;
  final VoidCallback onCancel;

  const _ConfirmationDialog({
    required this.package,
    required this.onCancel,
  });

  @override
  State<_ConfirmationDialog> createState() => _ConfirmationDialogState();
}

class _ConfirmationDialogState extends State<_ConfirmationDialog> {
  PaymentMethod _selectedMethod = PaymentMethod.momo;
  final PaymentService _paymentService = PaymentService();
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Xác nhận thanh toán'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          _buildInfoRow('Gói:', '${widget.package.coins} xu'),
          const SizedBox(height: 8),

          _buildInfoRow('Số tiền:', widget.package.formattedPrice),

          const SizedBox(height: 16),

          const Text(
            "Chọn phương thức thanh toán",
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          _buildPaymentMethods(),
        ],
      ),

      actions: [

        TextButton(
          onPressed: _isLoading ? null : widget.onCancel,
          child: const Text('Hủy'),
        ),

        ElevatedButton(
          onPressed: _isLoading ? null : _handlePayment,
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme
                .of(context)
                .primaryColor,
            foregroundColor: Colors.white,
          ),
          child: _isLoading
              ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          )
              : const Text('Thanh toán'),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        Text(value),
      ],
    );
  }

  Widget _buildPaymentMethods() {
    return Column(
      children: [
        PaymentMethod.momo,
        PaymentMethod.zalopay,
        PaymentMethod.test,
      ].map((method) {
        final isTest = method.isTestMethod;
        return RadioListTile<PaymentMethod>(
          value: method,
          groupValue: _selectedMethod,
          onChanged: (value) {
            setState(() {
              _selectedMethod = value!;
            });
          },
          title: Row(
            children: [
              Icon(method.icon, color: method.color),
              const SizedBox(width: 10),
              Text(method.displayName),
              if (isTest) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Test',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
          subtitle: isTest
              ? Text(
            '(For testing only)',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
          )
              : null,
        );
      }).toList(),
    );
  }



  Future<void> _openPaymentUrl(String url) async {
    final uri = Uri.parse(url);

    if (await canLaunchUrl(uri)) {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    }
  }

  Future<void> _handlePayment() async {
    final package = widget.package;

    setState(() {
      _isLoading = true;
    });

    try {
      // Handle test payment directly (no external URL)
      if (_selectedMethod == PaymentMethod.test) {
        await _handleTestPayment(package);
        return;
      }

      // Real payment methods - open external URL
      String? payUrl;
      String? deepLink;

      switch (_selectedMethod) {
      /// MOMO
        case PaymentMethod.momo:
          deepLink = await _paymentService.createMoMoPayment(package.id);
          break;

      /// ZALOPAY
        case PaymentMethod.zalopay:
          payUrl = await _paymentService.createZaloPayPayment(package.id);
          break;

      /// TEST
        case PaymentMethod.test:
        // Handled above, should not reach here
          return;
      }

      openMoMo(deepLink!);
      // _openPaymentUrl(payUrl);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vui lòng hoàn tất thanh toán'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Payment error: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Handle test payment - simulates successful payment
  /// Does NOT open external URL, directly processes transaction
  Future<void> _handleTestPayment(CoinPackage package) async {
    try {
      // Step 1: Get current userId from FirebaseAuth
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception('Vui lòng đăng nhập lại');
      }
      final userId = currentUser.uid;

      // // Step 2: Add coins to user in Firestore
      // final userDocRef = FirebaseFirestore.instance.collection('users').doc(
      //     userId);
      // await userDocRef.update({
      //   'coins': FieldValue.increment(package.coins),
      // });
      //
      // // Step 3: Create transaction record
      // await FirebaseFirestore.instance.collection('transactions').add({
      //   'userId': userId,
      //   'amount': package.coins,
      //   'price': package.priceVnd,
      //   'method': 'TEST',
      //   'status': 'SUCCESS',
      //   'createdAt': FieldValue.serverTimestamp(),
      // });
      final txnId = FirebaseFirestore.instance.collection('transactions').doc().id;
      final paymentService = PaymentService();

      await paymentService.saveTransaction(
        uid: userId,
        txnId: txnId,
        data: {
          'type': 'TOPUP',
          'userId': userId,
          'packageCode': package.id,
          'amount': package.coins,
          'price': package.priceVnd,
          'currency': 'VND',
          'method': 'TEST',
          'status': 'SUCCESS',
        },
      );

      final userDoc = _firestore.collection('users').doc(userId);
      final userSnapshot = await userDoc.get();
      final currentCoins = userSnapshot.data()?['coins'] ?? 0;
      // Step 3.1: Write coin log (DEPOSIT)
      final logRef = FirebaseFirestore.instance
          .collection('coin_logs')
          .doc();

      await logRef.set({
        'uid': userId,
        'type': 'deposit',
        'coins': package.coins,
        'refId': txnId,
        'description': 'Nạp ${package.coins} xu (TEST)',
        'balanceAfter': currentCoins + package.coins, // optional nếu chưa sync realtime
        'createdAt': FieldValue.serverTimestamp(),
      });
      // Step 4: Update local state via RechargeController
      final rechargeController = context.read<RechargeController>();
      rechargeController.syncCoinsFromFirestore();

      // Close dialog and show success
      if (mounted) {
        Navigator.pop(context); // Close confirmation dialog
        Navigator.pop(context); // Close recharge screen

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Thanh toán thành công (Test) +${package.coins} xu'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
      await BackendService().sendCoinSuccessNotification(
        userId: userId,
        coinsAdded: package.coins,
      );

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}





