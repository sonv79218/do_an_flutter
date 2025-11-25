import 'package:flutter/material.dart';
import '../../config/app_routes.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  List<Map<String, String>> _results = [];

  // Fake data comics
  final List<Map<String, String>> _allComics = const [
    {'title': 'One Piece', 'image': 'assets/images/one_piece.jpg'},
    {'title': 'Naruto', 'image': 'assets/images/naruto.jpg'},
    {'title': 'Demon Slayer', 'image': 'assets/images/demon_slayer.jpg'},
    {'title': 'Attack on Titan', 'image': 'assets/images/attack_on_titan.jpg'},
    // {'title': 'My Hero Academia', 'image': 'assets/images/my_hero.jpg'},
    // {'title': 'Jujutsu Kaisen', 'image': 'assets/images/jujutsu.jpg'},
    // {'title': 'Bleach', 'image': 'assets/images/bleach.jpg'},
  ];

  void _search(String query) {
    final results = _allComics
        .where((comic) =>
        comic['title']!.toLowerCase().contains(query.toLowerCase()))
        .toList();
    setState(() {
      _results = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Search field
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Enter comic name...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: _search,
            ),
            const SizedBox(height: 16),

            // Results
            Expanded(
              child: _results.isEmpty
                  ? const Center(child: Text('No results'))
                  : ListView.builder(
                itemCount: _results.length,
                itemBuilder: (context, index) {
                  final comic = _results[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      leading: Image.asset(
                        comic['image'] ?? 'assets/images/placeholder.jpg',
                        width: 50,
                        fit: BoxFit.cover,
                      ),
                      title: Text(comic['title']!),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.comicDetail,
                          arguments: comic,
                        );
                      },
                    ),
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}
