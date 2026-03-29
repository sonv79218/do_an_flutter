import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/models/user_model.dart';

import 'comic_list_screen.dart';
import 'user_library_screen.dart';
import 'user_profile_screen.dart';
import 'notification_screen.dart';
import 'author_home_screen.dart';

/// Wrapper widget that adds pull-to-refresh capability to a screen
class RefreshableScreen extends StatefulWidget {
  final Widget child;
  final Future<void> Function() onRefresh;

  const RefreshableScreen({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  @override
  State<RefreshableScreen> createState() => RefreshableScreenState();
}

class RefreshableScreenState extends State<RefreshableScreen> {
  Future<void> refresh() => widget.onRefresh();

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

/// User Home Screen with Bottom Navigation and Pull-to-Refresh
class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  int _currentIndex = 0;

  // Keys for each screen's RefreshableScreenState
  final GlobalKey<RefreshableScreenState> _comicListKey = GlobalKey<RefreshableScreenState>();
  final GlobalKey<RefreshableScreenState> _libraryKey = GlobalKey<RefreshableScreenState>();
  final GlobalKey<RefreshableScreenState> _authorKey = GlobalKey<RefreshableScreenState>();
  final GlobalKey<RefreshableScreenState> _notificationKey = GlobalKey<RefreshableScreenState>();
  final GlobalKey<RefreshableScreenState> _profileKey = GlobalKey<RefreshableScreenState>();

  Future<void> _onRefresh() async {
    switch (_currentIndex) {
      case 0:
        await _comicListKey.currentState?.refresh();
        break;
      case 1:
        await _libraryKey.currentState?.refresh();
        break;
      case 2:
        final role = context.read<AuthController>().userRole;
        if (role == UserRole.author) {
          await _authorKey.currentState?.refresh();
        }
        break;
      case 3:
        await _notificationKey.currentState?.refresh();
        break;
      case 4:
        await _profileKey.currentState?.refresh();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();
    final role = authController.userRole;

    // Build screens based on role
    final screens = <Widget>[
      RefreshableScreen(
        key: _comicListKey,
        onRefresh: () async {
          // ComicListScreen uses StreamBuilder, so refresh is handled by its internal state
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: const ComicListScreen(),
      ),
      RefreshableScreen(
        key: _libraryKey,
        onRefresh: () async {
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: const UserLibraryScreen(),
      ),
    ];

    int authorIndex = 2;
    if (role == UserRole.author) {
      screens.add(
        RefreshableScreen(
          key: _authorKey,
          onRefresh: () async {
            await Future.delayed(const Duration(milliseconds: 500));
          },
          child: const AuthorHomeScreen(),
        ),
      );
      authorIndex = 2;
    }

    final notificationIndex = role == UserRole.author ? 3 : 2;
    screens.add(
      RefreshableScreen(
        key: _notificationKey,
        onRefresh: () async {
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: const NotificationScreen(),
      ),
    );

    final profileIndex = role == UserRole.author ? 4 : 3;
    screens.add(
      RefreshableScreen(
        key: _profileKey,
        onRefresh: () async {
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: const UserProfileScreen(),
      ),
    );

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: IndexedStack(
          index: _currentIndex,
          children: screens,
        ),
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
