// import 'package:flutter/material.dart';
//
// class AppStateNotifier extends ChangeNotifier {
//   static final AppStateNotifier _instance = AppStateNotifier._internal();
//   factory AppStateNotifier() => _instance;
//   AppStateNotifier._internal();
//
//   // ======================
//   // Sách đang đọc
//   // ======================
//   Map<String, dynamic>? _currentBook;
//   Map<String, dynamic>? get currentBook => _currentBook;
//   void setCurrentBook(Map<String, dynamic>? book) {
//     _currentBook = book;
//     notifyListeners();
//   }
//
//   int _currentPage = 0;
//   int get currentPage => _currentPage;
//   void setCurrentPage(int page) {
//     _currentPage = page;
//     if (_currentBook != null) {
//       _bookProgress[_currentBook?['id']] = _currentPage;
//     }
//     notifyListeners();
//   }
//
//   // ======================
//   // Lưu tiến độ từng sách
//   // ======================
//   Map<String, int> _bookProgress = {};
//   Map<String, int> get bookProgress => _bookProgress;
//
//   void setBookProgress(String bookId, int page) {
//     _bookProgress[bookId] = page;
//     notifyListeners();
//   }
//
//   int getBookProgress(String bookId) {
//     return _bookProgress[bookId] ?? 0;
//   }
//
//   // ======================
//   // Các trạng thái khác có thể thêm
//   // ======================
//   bool _isDarkMode = false;
//   bool get isDarkMode => _isDarkMode;
//   void setDarkMode(bool value) {
//     _isDarkMode = value;
//     notifyListeners();
//   }
// }
