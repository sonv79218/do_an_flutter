import 'package:flutter/material.dart';
import '../../modules/library/library_screen.dart';
import '../../modules/search/search_screen.dart';
import '../../modules/profile/profile_screen.dart';
import '../../config/app_colors.dart';
import 'tab_item.dart'; // file chứa class TabItem
import '../../config/app_routes.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<TabItem> _tabs = [];

  @override
  void initState() {
    super.initState();
    _tabs.addAll([
      TabItem(
        title: 'Home',
        screen: _homeModule(),
        icon: const Icon(Icons.home),
      ),
      TabItem(
        title: 'Library',
        screen: const LibraryScreen(),
        icon: const Icon(Icons.library_books),
      ),
      TabItem(
        title: 'Search',
        screen: const SearchScreen(),
        icon: const Icon(Icons.search),
      ),
      TabItem(
        title: 'Profile',
        screen: const ProfileScreen(),
        icon: const Icon(Icons.person),
      ),
    ]);
  }

  // Home module đẹp hơn
  Widget _homeModule() {
    // Dummy dữ liệu
    final List<Map<String, String>> trending = [
      {'title': 'One Piece', 'image': 'assets/images/one_piece.jpg'},
      {'title': 'Naruto', 'image': 'assets/images/naruto.jpg'},
      {'title': 'Demon Slayer', 'image': 'assets/images/demon_slayer.jpg'},
      {'title': 'Attack on Titan', 'image': 'assets/images/attack_on_titan.jpg'},
    ];

    final List<Map<String, String>> recommended = [
      {'title': 'One Piece', 'image': 'assets/images/one_piece.jpg'},
      {'title': 'Naruto', 'image': 'assets/images/naruto.jpg'},
      {'title': 'Demon Slayer', 'image': 'assets/images/demon_slayer.jpg'},
      {'title': 'Attack on Titan', 'image': 'assets/images/attack_on_titan.jpg'},
    ];

    // Hàm reload dữ liệu
    Future<void> _reloadData() async {
      await Future.delayed(const Duration(milliseconds: 500)); // giả lập fetch
      setState(() {
        trending.shuffle();
        recommended.shuffle();
      });
    }

    return RefreshIndicator(
      onRefresh: _reloadData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner, Trending, Recommended như hiện tại
            Container(
              width: double.infinity,
              height: 180,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'Welcome to Comic App!',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              'Trending Comics',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 170,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: trending.length,
                itemBuilder: (context, index) {
                  final comic = trending[index];
                  return _comicCard(comic);
                },
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              'Recommended',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Column(
              children:
              recommended.map((comic) => _comicCardRecommended(comic)).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // Trending card (horizontal)
  Widget _comicCard(Map<String, String> comic) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.comicDetail,
          arguments: comic,
        );
      },
      child: Container(
        width: 120,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: Image.asset(
                comic['image'] ?? 'assets/images/placeholder.jpg',
                width: 120,
                height: 140,
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(4.0),
              child: Text(
                comic['title'] ?? 'Unknown',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Recommended card (vertical)
  Widget _comicCardRecommended(Map<String, String> comic) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.comicDetail,
          arguments: comic,
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
              child: Image.asset(
                comic['image'] ?? 'assets/images/placeholder.jpg',
                width: 120,
                height: 140,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                comic['title'] ?? 'Unknown',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tabs[_currentIndex].title),
        backgroundColor: AppColors.primary,
      ),
      body: _tabs[_currentIndex].screen,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: _tabs
            .map((tab) => BottomNavigationBarItem(
          icon: tab.icon,
          label: tab.title,
        ))
            .toList(),
      ),
    );
  }
}
