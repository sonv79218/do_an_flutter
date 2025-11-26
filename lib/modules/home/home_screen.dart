import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../modules/library/library_screen.dart';
import '../../modules/search/search_screen.dart';
import '../../modules/profile/profile_screen.dart';
import '../../config/app_colors.dart';
import '../../data/models/comic_model.dart';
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

  // Home module with separated Image Comics and Text Comics sections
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

                  // Image Comics Section
                  _buildImageComicsSection(controller),
                  const SizedBox(height: 32),

                  // Text Comics Section
                  _buildTextComicsSection(controller),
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

  /// Build Image Comics Section with Trending and Recommended
  Widget _buildImageComicsSection(HomeController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Row(
          children: [
            Icon(
              Icons.image,
              color: AppColors.primary,
              size: 24,
            ),
            const SizedBox(width: 8),
            const Text(
              'Image Comics',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Trending Image Comics
        _buildTrendingSection(
          controller,
          controller.imageTrendingComics,
          controller.isLoadingTrending,
        ),
        const SizedBox(height: 24),

        // Recommended Image Comics
        _buildRecommendedSection(
          controller,
          controller.imageRecommendedComics,
          controller.isLoadingRecommended,
        ),
      ],
    );
  }

  /// Build Text Comics Section with Trending and Recommended
  Widget _buildTextComicsSection(HomeController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Row(
          children: [
            Icon(
              Icons.text_fields,
              color: AppColors.primary,
              size: 24,
            ),
            const SizedBox(width: 8),
            const Text(
              'Text Comics',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Trending Text Comics
        _buildTrendingSection(
          controller,
          controller.textTrendingComics,
          controller.isLoadingTrending,
        ),
        const SizedBox(height: 24),

        // Recommended Text Comics
        _buildRecommendedSection(
          controller,
          controller.textRecommendedComics,
          controller.isLoadingRecommended,
        ),
      ],
    );
  }

  /// Reusable Trending Section Widget
  Widget _buildTrendingSection(
    HomeController controller,
    List<Comic> comics,
    bool isLoading,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Trending',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (isLoading)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 211,
          child: comics.isEmpty
              ? const Center(
                  child: Text('No trending comics available'),
                )
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: comics.length,
                  itemBuilder: (context, index) {
                    return TrendingComicCard(
                      comic: comics[index],
                    );
                  },
                ),
        ),
      ],
    );
  }

  /// Reusable Recommended Section Widget
  Widget _buildRecommendedSection(
    HomeController controller,
    List<Comic> comics,
    bool isLoading,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recommended for You',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (isLoading)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 12),
        comics.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text('No recommended comics available'),
                ),
              )
            : Column(
                children: comics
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
