import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_app/features/admin_app/screens/comic_form_screen.dart';
/// Admin Dashboard Screen
/// Shows overview statistics and quick actions
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          // Refresh data
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Welcome Card
            // Card(
            //   child: Padding(
            //     padding: const EdgeInsets.all(16),
            //     child: Column(
            //       crossAxisAlignment: CrossAxisAlignment.start,
            //       children: [
            //         Row(
            //           children: [
            //             const Icon(Icons.admin_panel_settings, size: 32),
            //             const SizedBox(width: 12),
            //             Column(
            //               crossAxisAlignment: CrossAxisAlignment.start,
            //               children: [
            //                 const Text(
            //                   'Admin Dashboard',
            //                   style: TextStyle(
            //                     fontSize: 20,
            //                     fontWeight: FontWeight.bold,
            //                   ),
            //                 ),
            //                 Text(
            //                   'Quản lý nội dung truyện tranh',
            //                   style: TextStyle(
            //                     fontSize: 14,
            //                     color: Colors.grey[600],
            //                   ),
            //                 ),
            //               ],
            //             ),
            //           ],
            //         ),
            //       ],
            //     ),
            //   ),
            // ),
            //
            // const SizedBox(height: 16),

            // Statistics Cards
            const Text(
              'Thống kê tổng quan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            // Stats Grid
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('comics').snapshots(),
              builder: (context, comicsSnapshot) {
                final totalComics = comicsSnapshot.data?.docs.length ?? 0;

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').snapshots(),
                  builder: (context, usersSnapshot) {
                    final totalUsers = usersSnapshot.data?.docs.length ?? 0;

                    return GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.5,
                      children: [
                        _buildStatCard(
                          context,
                          icon: Icons.book,
                          title: 'Tổng số truyện',
                          value: totalComics.toString(),
                          color: Colors.blue,
                        ),
                        _buildStatCard(
                          context,
                          icon: Icons.library_books,
                          title: 'Tổng số chương',
                          value: '-', // Will calculate from subcollections
                          color: Colors.green,
                        ),
                        _buildStatCard(
                          context,
                          icon: Icons.people,
                          title: 'Người dùng',
                          value: totalUsers.toString(),
                          color: Colors.orange,
                        ),
                        _buildStatCard(
                          context,
                          icon: Icons.visibility,
                          title: 'Lượt xem',
                          value: '-',
                          color: Colors.purple,
                        ),
                      ],
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 24),

            // Quick Actions
            const Text(
              'Thao tác nhanh',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            _buildQuickActionCard(
              context,
              icon: Icons.add_circle_outline,
              title: 'Thêm truyện mới',
              subtitle: 'Tạo truyện tranh mới',
              color: Colors.blue,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ComicFormScreen(),
                  ),
                );
              },
            ),

            _buildQuickActionCard(
              context,
              icon: Icons.upload_file,
              title: 'Upload chương',
              subtitle: 'Thêm chương mới cho truyện',
              color: Colors.green,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Chức năng đang phát triển')),
                );
              },
            ),

            _buildQuickActionCard(
              context,
              icon: Icons.bar_chart,
              title: 'Xem thống kê',
              subtitle: 'Thống kê chi tiết theo truyện',
              color: Colors.orange,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Chức năng đang phát triển')),
                );
              },
            ),

            const SizedBox(height: 24),

            // Recent Activity
            const Text(
              'Hoạt động gần đây',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildActivityItem(
                      icon: Icons.add,
                      title: 'Truyện mới được thêm',
                      subtitle: 'Cập nhật gần đây',
                      time: 'Hôm nay',
                    ),
                    const Divider(),
                    _buildActivityItem(
                      icon: Icons.edit,
                      title: 'Chương được cập nhật',
                      subtitle: 'Sửa đổi nội dung',
                      time: 'Hôm qua',
                    ),
                    const Divider(),
                    _buildActivityItem(
                      icon: Icons.person_add,
                      title: 'Người dùng mới đăng ký',
                      subtitle: 'Tăng trưởng',
                      time: '2 ngày trước',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 30, color: color),
            // const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            // const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.2),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget _buildActivityItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required String time,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.grey[200],
        child: Icon(icon, size: 20),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: Text(
        time,
        style: TextStyle(
          fontSize: 12,
          color: Colors.grey[600],
        ),
      ),
    );
  }
}




