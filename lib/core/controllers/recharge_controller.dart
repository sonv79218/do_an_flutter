import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/coin_package.dart';
import '../services/notification_service.dart';

/// Recharge Controller - manages coin top-up state
///
/// Responsibilities:
/// - Hold current coin balance
/// - Manage package selection
/// - Handle recharge with Firestore
/// - Send notification on successful topup
///
/// Does NOT:
/// - Handle UI rendering
class RechargeController extends ChangeNotifier {
  // Firestore instance
  final FirebaseFirestore _firestore;
  
  // Current user's coin balance
  int _currentCoins;
  
  // Available coin packages
  final List<CoinPackage> _packages;
  
  // Currently selected package
  CoinPackage? _selectedPackage;
  
  // Loading state for recharge operation
  bool _isLoading;
  
  // Error message
  String? _errorMessage;

  /// Initialize with default packages and optional initial coins
  RechargeController({
    int initialCoins = 0,
    List<CoinPackage>? packages,
    FirebaseFirestore? firestore,
  })  : _currentCoins = initialCoins,
        _packages = packages ?? [],
        _firestore = firestore ?? FirebaseFirestore.instance,
        _isLoading = false;

  // ==================== GETTERS ====================

  /// Current coin balance
  int get currentCoins => _currentCoins;

  /// Available coin packages
  List<CoinPackage> get packages => List.unmodifiable(_packages);

  /// Currently selected package (null if none selected)
  CoinPackage? get selectedPackage => _selectedPackage;

  /// Check if recharge is in progress
  bool get isLoading => _isLoading;

  /// Check if a package is selected
  bool get hasSelection => _selectedPackage != null;
  
  /// Get error message
  String? get errorMessage => _errorMessage;

  // ==================== ACTIONS ====================

  /// Select a coin package
  /// [package] - The package to select
  void selectPackage(CoinPackage package) {
    if (_isLoading) return;
    
    _selectedPackage = package;
    notifyListeners();
  }

  /// Clear package selection
  void clearSelection() {
    if (_isLoading) return;
    
    _selectedPackage = null;
    notifyListeners();
  }

  /// Confirm and process recharge
  /// Updates coins in Firestore using FieldValue.increment()
  /// Returns true on success
  Future<bool> confirmRecharge() async {
    // Validate selection
    if (_selectedPackage == null || _isLoading) {
      return false;
    }

    // Clear any previous error
    _errorMessage = null;
    
    // Start loading
    _isLoading = true;
    notifyListeners();

    try {
      // Get current user
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        _errorMessage = 'Vui lòng đăng nhập lại';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final uid = currentUser.uid;
      final coinsToAdd = _selectedPackage!.coins;

      // Update Firestore using FieldValue.increment() for atomic operation
      await _firestore.collection('users').doc(uid).update({
        'coins': FieldValue.increment(coinsToAdd),
      });

      // Update local balance
      _currentCoins += coinsToAdd;

      // Create topup notification
      final notificationService = NotificationService();
      await notificationService.createTopupNotification(
        userId: uid,
        coinsAdded: coinsToAdd,
      );

      // Clear selection after successful recharge
      _selectedPackage = null;

      // Stop loading
      _isLoading = false;
      notifyListeners();

      return true;
    } on FirebaseException catch (e) {
      // Handle Firestore errors
      _errorMessage = _mapFirestoreError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      // Handle other errors
      _errorMessage = 'Lỗi nạp xu. Vui lòng thử lại';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Map Firestore error codes to user-friendly messages
  String _mapFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'not-found':
        return 'Không tìm thấy tài khoản';
      case 'permission-denied':
        return 'Không có quyền thực hiện';
      case 'network-error':
        return 'Lỗi kết nối mạng';
      default:
        return 'Lỗi nạp xu. Vui lòng thử lại';
    }
  }

  /// Update coin balance directly
  /// Used when syncing with backend
  void updateCoins(int newBalance) {
    _currentCoins = newBalance;
    notifyListeners();
  }

  /// Sync coins from Firestore
  /// Call this when controller is created or when user profile changes
  Future<void> syncCoinsFromFirestore() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      final doc = await _firestore.collection('users').doc(currentUser.uid).get();
      if (doc.exists && doc.data() != null) {
        final coins = doc.data()!['coins'] as int? ?? 0;
        _currentCoins = coins;
        notifyListeners();
      }
    } catch (e) {
      // Silently fail - keep local balance
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Reset controller state (for testing)
  void reset() {
    _currentCoins = 0;
    _selectedPackage = null;
    _isLoading = false;
    notifyListeners();
  }
}

