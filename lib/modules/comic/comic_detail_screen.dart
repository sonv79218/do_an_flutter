import 'package:flutter/material.dart';
import '../../config/app_routes.dart';

class ComicDetailScreen extends StatelessWidget {
  const ComicDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Lấy dữ liệu truyện từ arguments
    final comic = ModalRoute.of(context)?.settings.arguments as Map<String, String>?;
    print('Comic received: $comic');
    final title = comic?['title'] ?? 'Unknown Comic';
    final image = comic?['image'] ?? 'assets/images/placeholder.jpg';
    final author = comic?['author'] ?? 'Unknown Author';
    final description = comic?['description'] ?? 'No description available.';

    // Dummy chapter list
    final chapters = List.generate(10, (index) => 'Chapter ${index + 1}');

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ảnh bìa
            Center(
              child: Image.asset(
                image,
                width: 200,
                height: 300,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 16),

            // Thông tin truyện
            Text(
              title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Author: $author',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            Text(
              'Description: $description',
            ),
            const SizedBox(height: 16),

            // Danh sách chapter
            const Text(
              'Chapters',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: chapters.length,
              itemBuilder: (context, index) {
                final chapter = chapters[index];
                return ListTile(
                  title: Text(chapter),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.pushNamed(
                      context,
                      AppRoutes.reader,
                      arguments: {
                        'title': title,
                        'chapter': chapter,
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
