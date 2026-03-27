import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/models/user_model.dart';

import 'comic_list_screen.dart';
import 'user_library_screen.dart';
import 'user_profile_screen.dart';
import 'notification_screen.dart';
import 'author_home_screen.dart';

/// User Home Screen with Bottom Navigation
class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();
    final role = authController.userRole;

    // 🔥 Screens dynamic theo role
    final List<Widget> screens = [
      const ComicListScreen(),
      const UserLibraryScreen(),
    ];

    // 👉 nếu là author thì thêm tab Author
    if (role == UserRole.author) {
      screens.add(const AuthorHomeScreen());
    }

    screens.addAll([
      const NotificationScreen(),
      const UserProfileScreen(),
    ]);

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: _buildDestinations(role),
      ),
    );
  }

  // 🔥 Destinations dynamic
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

    // 👉 thêm tab Author nếu role = author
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