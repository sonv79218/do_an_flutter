import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/models/user_model.dart';

import 'comic_list_screen.dart';
import 'user_library_screen.dart';
import 'user_profile_screen.dart';
import 'notification_screen.dart';
import 'author_home_screen.dart';

/// User Home Screen with Bottom Navigation and Pull-to-Refresh
/// Supports refresh on tab re-tap
class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  int _currentIndex = 0;

  // GlobalKey to access ComicListScreenState methods
  final GlobalKey<ComicListScreenState> _comicListKey = GlobalKey<ComicListScreenState>();

  // Refresh method for ComicListScreen
  Future<void> _refreshComicList() async {
    await _comicListKey.currentState?.triggerRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();
    final role = authController.userRole;

    // Build screens based on role
    final screens = <Widget>[
      ComicListScreen(key: _comicListKey),
      const UserLibraryScreen(),
    ];

    int authorIndex = 2;
    if (role == UserRole.author) {
      screens.add(const AuthorHomeScreen());
      authorIndex = 2;
    }

    final notificationIndex = role == UserRole.author ? 3 : 2;
    screens.add(const NotificationScreen());

    final profileIndex = role == UserRole.author ? 4 : 3;
    screens.add(const UserProfileScreen());

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          if (index == _currentIndex) {
            // Same tab tapped - trigger refresh
            if (_currentIndex == 0) {
              // Refresh ComicListScreen
              _refreshComicList();
            }
            // Other tabs: scroll to top if possible
            // (Add similar logic for other screens if needed)
          } else {
            // Different tab - just switch
            setState(() {
              _currentIndex = index;
            });
          }
        },
        destinations: _buildDestinations(role),
      ),
    );
  }

  List<NavigationDestination> _buildDestinations(UserRole role) {
    final List<NavigationDestination> items = [
      const NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home),
        label: 'Trang chủ',
      ),
      const NavigationDestination(
        icon: Icon(Icons.library_books_outlined),
        selectedIcon: Icon(Icons.library_books),
        label: 'Thư viện',
      ),
    ];

    if (role == UserRole.author) {
      items.add(
        const NavigationDestination(
          icon: Icon(Icons.edit_outlined),
          selectedIcon: Icon(Icons.edit),
          label: 'Tác giả',
        ),
      );
    }

    items.addAll([
      const NavigationDestination(
        icon: Icon(Icons.notifications_outlined),
        selectedIcon: Icon(Icons.notifications),
        label: 'Thông báo',
      ),
      const NavigationDestination(
        icon: Icon(Icons.person_outline),
        selectedIcon: Icon(Icons.person),
        label: 'Tài khoản',
      ),
    ]);

    return items;
  }
}
