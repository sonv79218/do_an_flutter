import 'package:flutter/material.dart';
import '../../config/app_routes.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  // Dummy data truyện với nhiều thông tin hơn
  final List<Map<String, String>> _comics = const [
    {
      'title': 'One Piece',
      'image': 'assets/images/one_piece.jpg',
      'author': 'Eiichiro Oda',
      'description': 'A story about Monkey D. Luffy and his pirate crew.'
    },
    {
      'title': 'Naruto',
      'image': 'assets/images/naruto.jpg',
      'author': 'Masashi Kishimoto',
      'description': 'A young ninja who seeks recognition and dreams to become Hokage.'
    },
    {
      'title': 'Demon Slayer',
      'image': 'assets/images/demon_slayer.jpg',
      'author': 'Koyoharu Gotouge',
      'description': 'A boy fights demons to save his sister.'
    },
    {
      'title': 'Attack on Titan',
      'image': 'assets/images/attack_on_titan.jpg',
      'author': 'Hajime Isayama',
      'description': 'Humans fight against giant humanoid creatures called Titans.'
    },
  ];


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _comics.length,
        itemBuilder: (context, index) {
          final comic = _comics[index];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: ListTile(
              leading: Image.asset(
                comic['image']!, // đường dẫn tới assets
                width: 50,
                fit: BoxFit.cover,
              ),

              title: Text(comic['title']!),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                // Navigate to comic detail
                Navigator.pushNamed(context, AppRoutes.comicDetail,   arguments: {
                  'title': comic['title'],
                  'image': comic['image'],
                  'author': comic['author'],
                  'description': comic['description'],
                },);
              },
            ),
          );
        },
      ),
    );
  }
}
