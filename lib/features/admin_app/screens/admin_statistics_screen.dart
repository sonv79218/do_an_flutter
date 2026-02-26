import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_app/data/models/comic.dart';

/// Admin Statistics Screen
/// Shows detailed statistics and analytics
class AdminStatisticsScreen extends StatelessWidget {
  const AdminStatisticsScreen({super.key});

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
            const Text(
              'Thống kê chi tiết',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Top Comics by Views
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.trending_up),
                        SizedBox(width: 8),
                        Text(
                          'Top truyện xem nhiều nhất',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('comics')
                          .orderBy('viewCount', descending: true)
                          .limit(5)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Text('Lỗi: ${snapshot.error}');
                        }

                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final docs = snapshot.data?.docs ?? [];

                        if (docs.isEmpty) {
                          return const Text('Chưa có dữ liệu');
                        }

                        return Column(
                          children: docs.asMap().entries.map((entry) {
                            final index = entry.key;
                            final doc = entry.value;
                            final comic = Comic.fromMap(
                              doc.data() as Map<String, dynamic>,
                              doc.id,
                            );

                            // final comic = Comic.fromMap(
                            //   entry.value.data() as Map<String, dynamic>,
                            // );
                            return _buildRankingItem(
                              context,
                              rank: index + 1,
                              title: comic.title,
                              value: '${comic.viewCount} lượt xem',
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Top Comics by Likes
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.favorite),
                        SizedBox(width: 8),
                        Text(
                          'Top truyện được yêu thích',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('comics')
                          .orderBy('likeCount', descending: true)
                          .limit(5)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Text('Lỗi: ${snapshot.error}');
                        }

                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final docs = snapshot.data?.docs ?? [];

                        if (docs.isEmpty) {
                          return const Text('Chưa có dữ liệu');
                        }

                        return Column(
                          children: docs.asMap().entries.map((entry) {
                            final index = entry.key;
                            final doc = entry.value;
                            final comic = Comic.fromMap(
                              doc.data() as Map<String, dynamic>,
                              doc.id,
                            );

                            // final comic = Comic.fromMap(
                            //   entry.value.data() as Map<String, dynamic>,
                            // );
                            return _buildRankingItem(
                              context,
                              rank: index + 1,
                              title: comic.title,
                              value: '${comic.likeCount} lượt thích',
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Recent Comics
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.new_releases),
                        SizedBox(width: 8),
                        Text(
                          'Truyện mới thêm gần đây',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('comics')
                          .orderBy('createdAt', descending: true)
                          .limit(5)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Text('Lỗi: ${snapshot.error}');
                        }

                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final docs = snapshot.data?.docs ?? [];

                        if (docs.isEmpty) {
                          return const Text('Chưa có dữ liệu');
                        }

                        return Column(
                          children: docs.map((doc) {
                            // final comic = Comic.fromMap(
                            //   doc.data() as Map<String, dynamic>,
                            // );
                            final comic = Comic.fromMap(
                              doc.data() as Map<String, dynamic>,
                              doc.id,
                            );

                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.book),
                              title: Text(comic.title),
                              subtitle: Text(
                                'Ngày tạo: ${_formatDate(comic.createdAt)}',
                              ),
                              trailing: Text(
                                '${comic.totalChapters} chương',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            );
                          }).toList(),
                        );
                      },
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

  Widget _buildRankingItem(
    BuildContext context, {
    required int rank,
    required String title,
    required String value,
  }) {
    Color rankColor;
    switch (rank) {
      case 1:
        rankColor = Colors.amber;
        break;
      case 2:
        rankColor = Colors.grey;
        break;
      case 3:
        rankColor = Colors.brown;
        break;
      default:
        rankColor = Colors.grey[400]!;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: rankColor,
            radius: 16,
            child: Text(
              '$rank',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}




