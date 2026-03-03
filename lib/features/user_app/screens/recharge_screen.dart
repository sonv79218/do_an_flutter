import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_app/core/controllers/recharge_controller.dart';
import 'package:my_app/core/models/coin_package.dart';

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
                Text(
                  '${controller.currentCoins}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Build selectable package cards list
  Widget _buildPackageList(BuildContext context) {
    return Consumer<RechargeController>(
      builder: (context, controller, child) {
        return ListView.separated(
          itemCount: controller.packages.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final package = controller.packages[index];
            final isSelected = controller.selectedPackage == package;
            
            return _PackageCard(
              package: package,
              isSelected: isSelected,
              onTap: () => _onPackageTapped(context, controller, package),
            );
          },
        );
      },
    );
  }

  /// Handle package selection
  void _onPackageTapped(
    BuildContext context,
    RechargeController controller,
    CoinPackage package,
  ) {
    controller.selectPackage(package);
    _showConfirmationDialog(context, controller, package);
  }

  /// Show confirmation dialog
  void _showConfirmationDialog(
    BuildContext context,
    RechargeController controller,
    CoinPackage package,
  ) {
    showDialog(
      context: context,
      builder: (context) => _ConfirmationDialog(
        package: package,
        onCancel: () {
          Navigator.of(context).pop();
          controller.clearSelection();
        },
        onConfirm: () async {
          final success = await controller.confirmRecharge();
          
          if (!context.mounted) return;
          
          Navigator.of(context).pop();
          
          if (success) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Nạp xu thành công'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 2),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Nạp xu thất bại. Vui lòng thử lại'),
                backgroundColor: Colors.red,
              ),
            );
          }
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
class _ConfirmationDialog extends StatelessWidget {
  final CoinPackage package;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const _ConfirmationDialog({
    required this.package,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<RechargeController>(
      builder: (context, controller, child) {
        final isLoading = controller.isLoading;
        
        return AlertDialog(
          title: const Text('Xác nhận thanh toán'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoRow('Gói:', '${package.coins} xu'),
              const SizedBox(height: 8),
              _buildInfoRow('Số tiền:', package.formattedPrice),
              const SizedBox(height: 8),
              _buildInfoRow('Phương thức:', 'Thanh toán demo'),
            ],
          ),
          actions: [
            // Cancel button
            TextButton(
              onPressed: isLoading ? null : onCancel,
              child: const Text('Hủy'),
            ),
            
            // Confirm button
            ElevatedButton(
              onPressed: isLoading ? null : onConfirm,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
              child: isLoading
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
      },
    );
  }

  /// Build info row for dialog content
  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(value),
      ],
    );
  }
}


