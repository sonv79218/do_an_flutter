import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import 'admin_dashboard_screen.dart';
import 'comic_management_screen.dart';
import 'admin_statistics_screen.dart';
import 'admin_profile_screen.dart';
import 'user_management_screen.dart';
import 'manage_stories_screen.dart';
import 'manage_chapter_approvals_screen.dart';
//Lý do dùng StatefulWidget:
//Vì có _currentIndex để đổi tab.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    AdminDashboardScreen(),
    ComicManagementScreen(),
    UserManagementScreen(),
    AdminStatisticsScreen(),
    ManageStoriesScreen(),
    ManageChapterApprovalsScreen(),
    AdminProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    print("Current index: $_currentIndex");
    final authController = context.watch<AuthController>();

    return Scaffold(
      appBar: AppBar(
        // tên trang động theo mục đang xem
        title: Text(_getTitle()),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Chip(
                avatar: const Icon(Icons.admin_panel_settings, size: 16),
                label: Text(authController.username),
              ),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
              ),
              accountName: Text(authController.username),
              accountEmail: Text(authController.email),
              currentAccountPicture: const CircleAvatar(
                child: Icon(Icons.admin_panel_settings, size: 32),
              ),
            ),
            // trang chủ
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: const Text('Dashboard'),
              selected: _currentIndex == 0,
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _currentIndex = 0;
                });
              },
            ),
            // quản lý truyện
            ListTile(
              leading: const Icon(Icons.book),
              title: const Text('Quản lý truyện'),
              selected: _currentIndex == 1,
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _currentIndex = 1;
                });
              },
            ),
            // quản lý người dùng
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Quản lý người dùng'),
              selected: _currentIndex == 2,
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _currentIndex = 2;
                });
              },
            ),
            // thống kê
            ListTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text('Thống kê'),
              selected: _currentIndex == 3,
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _currentIndex = 3;
                });
              },
            ),
// 👉 Manage Stories (DUYỆT TRUYỆN)
            ListTile(
              leading: const Icon(Icons.pending_actions),
              title: const Text('Duyệt truyện'),
              selected: _currentIndex == 4,
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _currentIndex = 4;
                });
              },
            ),

            ListTile(
              leading: const Icon(Icons.fact_check),
              title: const Text('Duyệt chương'),
              selected: _currentIndex == 5,
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _currentIndex = 5;
                });
              },
            ),
            const Divider(),
            // tài khoản
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Tài khoản'),
              selected: _currentIndex == 6,
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _currentIndex = 6;
                });
              },
            ),
            //đăng xuất
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Đăng xuất'),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Đăng xuất'),
                    content: const Text('Bạn có chắc muốn đăng xuất?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Hủy'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        child: const Text('Đăng xuất'),
                      ),
                    ],
                  ),
                );

                if (confirm == true && mounted) {
                  await authController.logout();
                }
              },
            ),
          ],
        ),
      ),
      body: IndexedStack(
        key: ValueKey(_currentIndex),
        index: _currentIndex,
        children: _screens,
      ),
    );
  }

  String _getTitle() {
    switch (_currentIndex) {
      case 0:
        return 'Dashboard';
      case 1:
        return 'Quản lý truyện';
      case 2:
        return 'Quản lý người dùng';
      case 3:
        return 'Thống kê';
      case 4:
        return 'Duyệt truyện';
      case 5:
        return 'Duyệt chương';
      case 6:
        return 'Tài khoản';
      default:
        return 'Admin Panel';
    }
  }
}




