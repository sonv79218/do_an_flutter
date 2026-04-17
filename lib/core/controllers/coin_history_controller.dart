import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:my_app/core/services/coin_log_service.dart';
import 'package:my_app/data/models/coin_log.dart';

/// Enum for filtering coin logs
enum CoinHistoryFilter {
  all,
  deposit,
  spend;

  String get label {
    switch (this) {
      case CoinHistoryFilter.all:
        return 'Tất cả';
      case CoinHistoryFilter.deposit:
        return 'Nạp xu';
      case CoinHistoryFilter.spend:
        return 'Tiêu xu';
    }
  }
}

/// Controller for managing coin history state.
/// Uses Provider pattern for state management.
class CoinHistoryController extends ChangeNotifier {
  final CoinLogService _coinLogService;

  // List of all coin logs
  List<CoinLog> _allLogs = [];

  // Filtered logs based on current filter
  List<CoinLog> _filteredLogs = [];

  // Current filter
  CoinHistoryFilter _currentFilter = CoinHistoryFilter.all;

  // Loading state
  bool _isLoading = false;

  // Error message
  String? _errorMessage;

  // Stream subscription for real-time updates
  StreamSubscription<List<CoinLog>>? _subscription;

  // ==================== CONSTRUCTOR ====================

  CoinHistoryController({CoinLogService? coinLogService})
      : _coinLogService = coinLogService ?? CoinLogService();

  // ==================== GETTERS ====================

  /// Get filtered logs based on current filter
  List<CoinLog> get logs => _filteredLogs;

  /// Get all logs (unfiltered)
  List<CoinLog> get allLogs => _allLogs;

  /// Current filter
  CoinHistoryFilter get currentFilter => _currentFilter;

  /// Check if loading
  bool get isLoading => _isLoading;

  /// Get error message
  String? get errorMessage => _errorMessage;

  /// Check if has logs
  bool get hasLogs => _filteredLogs.isNotEmpty;

  /// Check if no logs at all
  bool get isEmpty => _allLogs.isEmpty;

  // ==================== FILTERING ====================

  /// Set the current filter and update filtered logs
  void setFilter(CoinHistoryFilter filter) {
    if (_currentFilter == filter) return;

    _currentFilter = filter;
    _applyFilter();
    notifyListeners();
  }

  /// Apply current filter to all logs
  void _applyFilter() {
    switch (_currentFilter) {
      case CoinHistoryFilter.all:
        _filteredLogs = List.from(_allLogs);
        break;
      case CoinHistoryFilter.deposit:
        _filteredLogs = _allLogs.where((log) => log.isDeposit).toList();
        break;
      case CoinHistoryFilter.spend:
        _filteredLogs = _allLogs.where((log) => log.isSpend).toList();
        break;
    }
  }

  // ==================== DATA LOADING ====================

  /// Load coin logs once (one-time fetch)
  Future<void> loadLogs(String uid) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _allLogs = await _coinLogService.getCoinLogsByUser(uid);
      _applyFilter();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Không thể tải lịch sử giao dịch';
      print('[CoinHistoryController] Error loading logs: $e');
      notifyListeners();
    }
  }

  /// Listen to real-time updates of coin logs
  void listenToLogs(String uid) {
    // Cancel previous subscription if any
    _subscription?.cancel();

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _coinLogService.streamCoinLogsByUser(uid).listen(
      (logs) {
        _allLogs = logs;
        _applyFilter();
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        _errorMessage = 'Lỗi kết nối thời gian thực';
        print('[CoinHistoryController] Stream error: $e');
        notifyListeners();
      },
    );
  }

  /// Stop listening to updates
  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
  }

  /// Refresh logs (reload from Firestore)
  Future<void> refreshLogs(String uid) async {
    await loadLogs(uid);
  }

  // ==================== DISPOSE ====================

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
