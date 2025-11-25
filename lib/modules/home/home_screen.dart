import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../modules/library/library_screen.dart';
import '../../modules/search/search_screen.dart';
import '../../modules/profile/profile_screen.dart';
import '../../config/app_colors.dart';
import 'tab_item.dart';
import '../../state/home_controller.dart';
import 'widget/trending_comic_card.dart';
import 'widget/recommended_comic_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final List<TabItem> _tabs = [];
  late HomeController _homeController;

  @override
  void initState() {
    super.initState();
    _homeController = HomeController();
    _tabs.addAll([
      TabItem(
        title: 'Home',
        screen: null, // Will be created dynamically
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

  @override
  void dispose() {
    _homeController.dispose();
    super.dispose();
  }

  // Home module with trending and recommended sections
  Widget _homeModule() {
    return ChangeNotifierProvider.value(
      value: _homeController,
      child: Consumer<HomeController>(
        builder: (context, controller, child) {
          return RefreshIndicator(
            onRefresh: controller.refreshAll,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Welcome Banner
                  _buildWelcomeBanner(),
                  const SizedBox(height: 24),

                  // Trending Comics Section
                  _buildTrendingSection(controller),
                  const SizedBox(height: 24),

                  // Recommended Comics Section
                  _buildRecommendedSection(controller),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWelcomeBanner() {
    return Container(
      width: double.infinity,
      height: 180,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.primary.withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: -20,
            child: Icon(
              Icons.auto_stories,
              size: 120,
              color: Colors.white.withOpacity(0.2),
            ),
          ),
          const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.auto_stories,
                  size: 48,
                  color: Colors.white,
                ),
                SizedBox(height: 12),
                Text(
                  'Welcome to Comic App!',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Discover amazing stories',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendingSection(HomeController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Trending Comics',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (controller.isLoadingTrending)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: controller.trendingComics.isEmpty
              ? const Center(
                  child: Text('No trending comics available'),
                )
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: controller.trendingComics.length,
                  itemBuilder: (context, index) {
                    return TrendingComicCard(
                      comic: controller.trendingComics[index],
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRecommendedSection(HomeController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recommended for You',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (controller.isLoadingRecommended)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 12),
        controller.recommendedComics.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text('No recommended comics available'),
                ),
              )
            : Column(
                children: controller.recommendedComics
                    .map((comic) => RecommendedComicCard(comic: comic))
                    .toList(),
              ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tabs[_currentIndex].title),
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: _currentIndex == 0
          ? _homeModule()
          : _tabs[_currentIndex].screen ?? const SizedBox(),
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
