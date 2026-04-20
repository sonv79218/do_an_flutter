import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/services/recommendation_service.dart';
import '../../../core/services/history_service.dart';
import '../../../core/constants/genres.dart';
import '../../../data/models/comic.dart';
import 'comic_detail_screen.dart';

/// Comic List Screen for User App (Read-only)
/// Shows all available comics with personalized recommendations
/// Uses CustomScrollView with slivers for smooth scrolling
class ComicListScreen extends StatefulWidget {
  const ComicListScreen({super.key});

  @override
  State<ComicListScreen> createState() => ComicListScreenState();
}

class ComicListScreenState extends State<ComicListScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final RecommendationService _recommendationService = RecommendationService();
  final HistoryService _historyService = HistoryService();

  // Scroll controller for main CustomScrollView
  final ScrollController _scrollController = ScrollController();

  // Scroll controllers for horizontal lists
  final ScrollController _hotScrollController = ScrollController();
  final ScrollController _freeScrollController = ScrollController();

  // GlobalKey for RefreshIndicator
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();

  String _searchQuery = '';
  String? _selectedGenre;
  Set<String> _availableGenres = {};

  // Search state
  List<Comic> _searchResults = [];
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  // Recommendation state
  List<Comic> _recommendedComics = [];
  bool _isLoadingRecommendations = true;
  String? _recommendationError;

  // Hot comics state
  List<Comic> _hotComics = [];
  bool _isLoadingHotComics = true;
  String? _hotComicsError;

  // All comics data for the grid - WITH PAGINATION
  List<Comic> _allComics = [];
  bool _isLoadingAllComics = true;
  bool _isLoadingMoreComics = false;  // Loading next page
  String? _allComicsError;
  int _currentPage = 1;
  static const int _pageSize = 20;
  bool _hasMoreComics = true;
  DocumentSnapshot? _lastComicDocument;  // For pagination

  // Free comics state
  List<Comic> _freeComics = [];
  bool _isLoadingFreeComics = true;
  String? _freeComicsError;

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
    _loadHotComics();
    _loadFreeComics();
    _loadAllComics(); // First page load

    // Setup scroll listeners for horizontal lists
    _hotScrollController.addListener(_onHotScroll);
    _freeScrollController.addListener(_onFreeScroll);

    // Setup main scroll listener for pagination (inside the screen)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.addListener(_onScrollPosition);
    });
  }

  @override
  void dispose() {
    _hotScrollController.removeListener(_onHotScroll);
    _freeScrollController.removeListener(_onFreeScroll);
    _scrollController.removeListener(_onScrollPosition);
    _hotScrollController.dispose();
    _freeScrollController.dispose();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ==================== SCROLL LISTENERS ====================

  void _onScrollPosition() {
    if (_isLoadingAllComics || _isLoadingMoreComics) return;
    if (!_hasMoreComics) return;
    if (_searchQuery.isNotEmpty && _searchQuery != ' ') return;
    if (_selectedGenre != null) return;

    // Check if scrolled near bottom (for pagination)
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (currentScroll / maxScroll > 0.8) {
      _loadAllComics(); // Load next page
    }
  }

  void _onHotScroll() {
    if (_isLoadingHotComics) return;
    if (_isNearEnd(_hotScrollController, threshold: 0.8)) {
      _loadHotComics();
    }
  }

  void _onFreeScroll() {
    if (_isLoadingFreeComics) return;
    if (_isNearEnd(_freeScrollController, threshold: 0.8)) {
      _loadFreeComics();
    }
  }

  bool _isNearEnd(ScrollController controller, {double threshold = 0.8}) {
    if (!controller.hasClients) return false;
    final maxScroll = controller.position.maxScrollExtent;
    final currentScroll = controller.position.pixels;
    return currentScroll / maxScroll > threshold;
  }

  // ==================== PUBLIC METHODS FOR EXTERNAL CONTROL ====================

  /// Trigger refresh from external source (e.g., BottomNavigationBar tab tap)
  /// Returns a Future that completes when refresh is done
  Future<void> triggerRefresh() async {
    // First, scroll to top
    if (_scrollController.hasClients) {
      await _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }

    // Then trigger RefreshIndicator
    _refreshIndicatorKey.currentState?.show();

    // Also trigger internal refresh
    await _refreshAllComics();
  }

  /// Check if currently at top of scroll
  bool isAtTop() {
    if (!_scrollController.hasClients) return true;
    return _scrollController.position.pixels <= 0;
  }

  Future<void> _loadAllComics({bool refresh = false}) async {
    // If refreshing, reset everything
    if (refresh) {
      _currentPage = 1;
      _hasMoreComics = true;
      _lastComicDocument = null;
      _allComics = [];
    }

    setState(() {
      if (refresh) {
        _isLoadingAllComics = true;
      } else if (!_isLoadingAllComics) {
        _isLoadingMoreComics = true;
      }
      _allComicsError = null;
    });

    // If no more comics to load, skip
    if (!_hasMoreComics && !refresh) {
      setState(() => _isLoadingMoreComics = false);
      return;
    }

    try {
      // Build query
      Query<Map<String, dynamic>> query = _firestore
          .collection('comics')
          .where('approvalStatus', isEqualTo: 'approved')
          .orderBy('createdAt', descending: true)
          .limit(_pageSize);

      // Use cursor-based pagination if not on first page
      if (_lastComicDocument != null) {
        query = query.startAfterDocument(_lastComicDocument!);
      }

      final snapshot = await query.get();

      final newComics = snapshot.docs
          .map((doc) => Comic.fromFirestore(doc))
          .toList();

      print('[ComicListScreen] Page $_currentPage: Loaded ${newComics.length} comics');

      // Check if we have more pages
      _hasMoreComics = newComics.length >= _pageSize;

      // Save last document for next page
      if (snapshot.docs.isNotEmpty) {
        _lastComicDocument = snapshot.docs.last;
      }

      // Update available genres from all comics
      if (refresh || _currentPage == 1) {
        final genres = <String>{};
        for (final comic in newComics) {
          for (final genre in comic.genres) {
            if (genre.isNotEmpty) {
              genres.add(genre);
            }
          }
        }
        _availableGenres = genres;
      } else {
        // Add genres from new comics
        for (final comic in newComics) {
          for (final genre in comic.genres) {
            if (genre.isNotEmpty) {
              _availableGenres.add(genre);
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          if (refresh) {
            _allComics = newComics;
          } else {
            _allComics.addAll(newComics);
          }
          _currentPage++;
          _isLoadingAllComics = false;
          _isLoadingMoreComics = false;
        });
      }
    } catch (e) {
      print('[ComicListScreen] Error loading all comics: $e');
      if (mounted) {
        setState(() {
          _allComicsError = e.toString();
          _isLoadingAllComics = false;
          _isLoadingMoreComics = false;
        });
      }
    }
  }

  Future<void> _refreshAllComics() async {
    print('[ComicListScreen] Refreshing all comics from page 1...');
    await _loadAllComics(refresh: true);
  }

  Future<void> _loadFreeComics() async {
    setState(() {
      _isLoadingFreeComics = true;
      _freeComicsError = null;
    });

    try {
      final snapshot = await _firestore
          .collection('comics')
          .where('approvalStatus', isEqualTo: 'approved')
          .where('isFree', isEqualTo: true)
          .limit(10)
          .get();

      final freeComics = snapshot.docs
          .map((doc) => Comic.fromFirestore(doc))
          .toList();

      print('[ComicListScreen] Loaded ${freeComics.length} free comics');

      if (mounted) {
        setState(() {
          _freeComics = freeComics;
          _isLoadingFreeComics = false;
        });
      }
    } catch (e) {
      print('[ComicListScreen] Error loading free comics: $e');
      if (mounted) {
        setState(() {
          _freeComicsError = e.toString();
          _isLoadingFreeComics = false;
        });
      }
    }
  }

  Future<void> _loadHotComics() async {
    setState(() {
      _isLoadingHotComics = true;
      _hotComicsError = null;
    });

    try {
      final snapshot = await _firestore
          .collection('comics')
          .where('approvalStatus', isEqualTo: 'approved')
          .orderBy('viewCount', descending: true)
          .limit(10)
          .get();

      final hotComics = snapshot.docs
          .map((doc) => Comic.fromFirestore(doc))
          .toList();

      print('[ComicListScreen] Loaded ${hotComics.length} hot comics');

      if (mounted) {
        setState(() {
          _hotComics = hotComics;
          _isLoadingHotComics = false;
        });
      }
    } catch (e) {
      print('[ComicListScreen] Error loading hot comics: $e');
      if (mounted) {
        setState(() {
          _hotComicsError = e.toString();
          _isLoadingHotComics = false;
        });
      }
    }
  }

  Future<void> _loadRecommendations() async {
    final authController = context.read<AuthController>();
    final userId = authController.user?.uid;

    if (userId == null) {
      print('[ComicListScreen] No user logged in, skipping recommendations');
      setState(() => _isLoadingRecommendations = false);
      return;
    }

    setState(() {
      _isLoadingRecommendations = true;
      _recommendationError = null;
    });

    try {
      final recommendations = await _recommendationService.getRecommendedComics(userId);
      print('[ComicListScreen] Loaded ${recommendations.length} recommended comics');

      if (mounted) {
        setState(() {
          _recommendedComics = recommendations;
          _isLoadingRecommendations = false;
        });
      }
    } catch (e) {
      print('[ComicListScreen] Error loading recommendations: $e');
      if (mounted) {
        setState(() {
          _recommendationError = e.toString();
          _isLoadingRecommendations = false;
        });
      }
    }
  }

  Future<void> _refreshRecommendations() async {
    print('[ComicListScreen] Refreshing recommendations...');
    _recommendationService.clearCache();
    await _loadRecommendations();
  }

  Future<void> _saveSearchHistory(String keyword) async {
    final authController = context.read<AuthController>();
    final userId = authController.user?.uid;

    if (userId != null && keyword.trim().isNotEmpty) {
      await _historyService.saveSearchHistory(
        keyword: keyword,
        userId: userId,
      );
      _refreshRecommendations();
    }
  }

  Future<void> _searchComics(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _searchQuery = query;
    });

    try {
      final searchLower = query.toLowerCase();
      final snapshot = await _firestore
          .collection('comics')
          .where('approvalStatus', isEqualTo: 'approved')
          .get();

      final results = snapshot.docs
          .map((doc) => Comic.fromFirestore(doc))
          .where((comic) => comic.title.toLowerCase().contains(searchLower))
          .toList();

      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    } catch (e) {
      print('[ComicListScreen] Error searching comics: $e');
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _searchResults = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searchQuery.isEmpty
            ? const Text('Truyện Tranh')
            : TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Tìm kiếm truyện...',
                  hintStyle: const TextStyle(color: Colors.black87),
                  border: InputBorder.none,
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear, color: Colors.black87),
                    onPressed: _clearSearch,
                  ),
                ),
                style: const TextStyle(color: Colors.black87, fontSize: 16),
                autofocus: true,
                onChanged: (value) => _searchComics(value),
              ),
        actions: [
          if (_searchQuery.isEmpty) ...[
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                setState(() => _searchQuery = ' ');
              },
            ),
            IconButton(
              icon: const Icon(Icons.filter_list),
              onPressed: _showFilterDialog,
            ),
          ],
        ],
      ),
      body: RefreshIndicator(
        key: _refreshIndicatorKey,
        onRefresh: _refreshAllComics,
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            // Welcome Banner
            _buildBannerSliver(),

            // Filter Chips (if active)
            if (_selectedGenre != null || _searchQuery.isNotEmpty)
              _buildFilterChipsSliver(),

            // Search Results (when searching)
            if (_searchQuery.isNotEmpty)
              _buildSearchResultsSliver(),

            // Recommendation Section (when not searching/filtering)
            if (_searchQuery.isEmpty && _selectedGenre == null)
              _buildRecommendationSliver(),

            // Hot Comics Section (when not searching/filtering)
            if (_searchQuery.isEmpty && _selectedGenre == null)
              _buildHotComicsSliver(),

            // Free Comics Section (when not searching/filtering and has data)
            if (_searchQuery.isEmpty && _selectedGenre == null && _freeComics.isNotEmpty)
              _buildFreeComicsSliver(),

            // Section Header
            if (_searchQuery.isEmpty || _searchQuery == ' ')
              _buildSectionHeader('Tất cả truyện'),

            // Comic Grid with pagination (only show when not searching)
            if (_searchQuery.isEmpty || _searchQuery == ' ')
              _buildComicGridSliver(),
          ],
        ),
      ),
    );
  }

  // ==================== SLIVER BUILDERS ====================

  SliverToBoxAdapter _buildBannerSliver() {
    final authController = context.watch<AuthController>();
    final theme = Theme.of(context);

    return SliverToBoxAdapter(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.primaryColor,
              theme.primaryColor.withOpacity(0.7),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Xin chào, ${authController.username}!',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Khám phá những bộ truyện mới nhất',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  SliverToBoxAdapter _buildFilterChipsSliver() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (_selectedGenre != null)
              Chip(
                label: Text(AppGenres.getDisplayName(_selectedGenre!)),
                avatar: Icon(
                  AppGenres.getIcon(_selectedGenre!),
                  size: 16,
                  color: AppGenres.getColor(_selectedGenre!),
                ),
                onDeleted: () => setState(() => _selectedGenre = null),
              ),
            if (_searchQuery.isNotEmpty && _searchQuery != ' ')
              Chip(
                label: Text('Tìm: "$_searchQuery"'),
                onDeleted: () => _clearSearch(),
              ),
          ],
        ),
      ),
    );
  }

  SliverToBoxAdapter _buildSearchResultsSliver() {
    if (_isSearching) {
      return const SliverToBoxAdapter(
        child: SizedBox(
          height: 200,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_searchResults.isEmpty && _searchQuery.isNotEmpty && _searchQuery != ' ') {
      return SliverToBoxAdapter(
        child: SizedBox(
          height: 200,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.search_off, color: Colors.grey[400], size: 48),
                const SizedBox(height: 16),
                Text(
                  'Không tìm thấy truyện nào',
                  style: TextStyle(color: Colors.grey[600], fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Kết quả tìm kiếm (${_searchResults.length})',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ),
          _buildComicGridFromList(_searchResults),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  SliverToBoxAdapter _buildRecommendationSliver() {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with refresh button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      color: Theme.of(context).primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Dành cho bạn',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 20),
                  onPressed: _refreshRecommendations,
                  tooltip: 'Làm mới đề xuất',
                ),
              ],
            ),
          ),

          // Recommendation Content with fixed height
          SizedBox(
            height: 220,
            child: _buildRecommendationContent(),
          ),
          const Divider(height: 24),
        ],
      ),
    );
  }

  SliverToBoxAdapter _buildHotComicsSliver() {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                const Text(
                  '🔥 HOT',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Truyện hot',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),

          // Hot Comics Content with fixed height
          SizedBox(
            height: 220,
            child: _buildHotComicsContent(),
          ),
          const Divider(height: 24),
        ],
      ),
    );
  }

  Widget _buildHotComicsContent() {
    if (_isLoadingHotComics) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_hotComicsError != null) {
      return _buildHotComicsError();
    }

    if (_hotComics.isEmpty) {
      return _buildHotComicsEmpty();
    }

    print('[ComicListScreen] Displaying ${_hotComics.length} hot comics');

    return ListView.builder(
      controller: _hotScrollController,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: _hotComics.length,
      itemBuilder: (context, index) => _buildRecommendedCard(_hotComics[index], isHot: true),
    );
  }

  Widget _buildHotComicsError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: Colors.red[300], size: 40),
          const SizedBox(height: 8),
          const Text(
            'Không thể tải truyện hot',
            style: TextStyle(color: Colors.grey),
          ),
          TextButton(
            onPressed: _loadHotComics,
            child: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  Widget _buildHotComicsEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.local_fire_department, color: Colors.grey[400], size: 40),
          const SizedBox(height: 8),
          Text(
            'Chưa có truyện hot',
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
        ],
      ),
    );
  }

  SliverToBoxAdapter _buildFreeComicsSliver() {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'FREE',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Miễn phí',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),

          // Free Comics Content with fixed height
          SizedBox(
            height: 220,
            child: _buildFreeComicsContent(),
          ),
          const Divider(height: 24),
        ],
      ),
    );
  }

  Widget _buildFreeComicsContent() {
    if (_isLoadingFreeComics) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_freeComicsError != null) {
      return _buildFreeComicsError();
    }

    if (_freeComics.isEmpty) {
      return const SizedBox.shrink();
    }

    print('[ComicListScreen] Displaying ${_freeComics.length} free comics');

    return ListView.builder(
      controller: _freeScrollController,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: _freeComics.length,
      itemBuilder: (context, index) => _buildRecommendedCard(_freeComics[index], isFree: true),
    );
  }

  Widget _buildFreeComicsError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: Colors.red[300], size: 40),
          const SizedBox(height: 8),
          const Text(
            'Không thể tải truyện miễn phí',
            style: TextStyle(color: Colors.grey),
          ),
          TextButton(
            onPressed: _loadFreeComics,
            child: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  SliverToBoxAdapter _buildSectionHeader(String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            // Show page indicator when not filtering
            if ((_searchQuery.isEmpty || _searchQuery == ' ') && _selectedGenre == null && !_isLoadingAllComics)
              Text(
                'Trang $_currentPage',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                ),
              ),
          ],
        ),
      ),
    );
  }

  SliverToBoxAdapter _buildComicGridSliver() {
    if (_isLoadingAllComics) {
      return const SliverToBoxAdapter(
        child: SizedBox(
          height: 300,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_allComicsError != null) {
      return SliverToBoxAdapter(
        child: _buildErrorState(_allComicsError!),
      );
    }

    final filteredComics = _filterComics(_allComics);

    if (filteredComics.isEmpty) {
      return SliverToBoxAdapter(child: _buildEmptyState());
    }

    return SliverToBoxAdapter(
      child: Column(
        children: [
          // Comic Grid
          _buildComicGridFromList(filteredComics),
          
          // Loading more indicator (when not filtering)
          if ((_searchQuery.isEmpty || _searchQuery == ' ') && _selectedGenre == null && _isLoadingMoreComics)
            const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          
          // No more data indicator (when not filtering)
          if ((_searchQuery.isEmpty || _searchQuery == ' ') && _selectedGenre == null && !_hasMoreComics && _allComics.length > _pageSize)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Đã hiển thị tất cả truyện',
                style: TextStyle(color: Colors.grey[500]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildComicGridFromList(List<Comic> comics) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.65,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: comics.length,
      itemBuilder: (context, index) {
        return _buildComicCard(comics[index]);
      },
    );
  }


  // ==================== CONTENT BUILDERS ====================

  Widget _buildRecommendationContent() {
    if (_isLoadingRecommendations) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_recommendationError != null) {
      return _buildRecommendationError();
    }

    if (_recommendedComics.isEmpty) {
      return _buildRecommendationEmpty();
    }

    print('[ComicListScreen] Displaying ${_recommendedComics.length} recommendations');

    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: _recommendedComics.length,
      itemBuilder: (context, index) => _buildRecommendedCard(_recommendedComics[index]),
    );
  }

  Widget _buildRecommendationError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: Colors.red[300], size: 40),
          const SizedBox(height: 8),
          const Text(
            'Không thể tải đề xuất',
            style: TextStyle(color: Colors.grey),
          ),
          TextButton(
            onPressed: _refreshRecommendations,
            child: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.auto_awesome, color: Colors.grey[400], size: 40),
          const SizedBox(height: 8),
          Text(
            'Chưa có đề xuất',
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Hãy đọc truyện để nhận gợi ý!',
            style: TextStyle(color: Colors.grey[400], fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return SizedBox(
      height: 300,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: Colors.red[300], size: 48),
            const SizedBox(height: 16),
            Text('Lỗi: $error', style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SizedBox(
      height: 300,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              (_searchQuery.isNotEmpty && _searchQuery != ' ') || _selectedGenre != null
                  ? Icons.search_off
                  : Icons.book_outlined,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              (_searchQuery.isNotEmpty && _searchQuery != ' ') || _selectedGenre != null
                  ? 'Không tìm thấy truyện nào'
                  : 'Chưa có truyện nào',
              style: const TextStyle(color: Colors.grey, fontSize: 16),
            ),
            if ((_searchQuery.isNotEmpty && _searchQuery != ' ') || _selectedGenre != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => setState(() {
                  _clearSearch();
                  _selectedGenre = null;
                }),
                child: const Text('Xóa bộ lọc'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==================== COMIC GRID ====================


  List<Comic> _filterComics(List<Comic> comics) {
    // Filter by genre
    List<Comic> filteredComics = comics;
    if (_selectedGenre != null) {
      filteredComics = filteredComics.where((comic) {
        return comic.genres.contains(_selectedGenre);
      }).toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      final searchLower = _searchQuery.toLowerCase();
      filteredComics = filteredComics.where((comic) {
        return comic.title.toLowerCase().contains(searchLower) ||
            comic.author.toLowerCase().contains(searchLower);
      }).toList();
    }

    return filteredComics;
  }

  // ==================== CARD WIDGETS ====================

  Widget _buildComicCard(Comic comic) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ComicDetailScreen(comic: comic),
            ),
          );
          _refreshRecommendations();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover Image
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildComicCover(comic),
                  if (comic.isFree) _buildFreeBadge(),
                ],
              ),
            ),
            // Comic Info
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    comic.title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    comic.author,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  _buildStatsRow(comic),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendedCard(Comic comic, {bool isHot = false, bool isFree = false}) {
    return Container(
      width: 140,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ComicDetailScreen(comic: comic),
              ),
            );
            _refreshRecommendations();
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cover Image
              Expanded(
                flex: 3,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildComicCover(comic),
                    if (isHot) _buildHotBadge()
                    else if (isFree) _buildFreeBadge()
                    else _buildRecommendationBadge(),
                  ],
                ),
              ),
              // Comic Info
              Expanded(
                flex: 1,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        comic.title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        comic.author,
                        style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== HELPER WIDGETS ====================

  Widget _buildComicCover(Comic comic) {
    if (comic.coverUrl.isNotEmpty) {
      return Image.network(
        comic.coverUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholderCover(),
      );
    }
    return _buildPlaceholderCover();
  }

  Widget _buildPlaceholderCover() {
    return Container(
      color: Colors.grey[300],
      child: const Icon(Icons.book, size: 48, color: Colors.grey),
    );
  }

  Widget _buildFreeBadge() {
    return Positioned(
      top: 8,
      right: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.green,
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'MIỄN PHÍ',
          style: TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildRecommendationBadge() {
    return Positioned(
      top: 4,
      left: 4,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor,
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'Đề xuất',
          style: TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildHotBadge() {
    return Positioned(
      top: 4,
      left: 4,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '🔥',
              style: TextStyle(fontSize: 9),
            ),
            SizedBox(width: 2),
            Text(
              'HOT',
              style: TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(Comic comic) {
    return Row(
      children: [
        Icon(Icons.remove_red_eye, size: 14, color: Colors.grey[600]),
        const SizedBox(width: 4),
        Text(
          '${comic.viewCount}',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        const SizedBox(width: 12),
        Icon(Icons.favorite, size: 14, color: Colors.grey[600]),
        const SizedBox(width: 4),
        Text(
          '${comic.likeCount}',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }

  // ==================== DIALOGS ====================

  void _showSearchDialog() {
    final controller = TextEditingController(text: _searchQuery);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Tìm kiếm truyện'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Tên truyện',
              prefixIcon: Icon(Icons.search),
              hintText: 'Nhập tên truyện...',
            ),
            autofocus: true,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) async {
              final keyword = value.trim();
              Navigator.pop(context);
              if (keyword.isNotEmpty) await _saveSearchHistory(keyword);
              setState(() => _searchQuery = keyword);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                final keyword = controller.text.trim();
                Navigator.pop(context);
                if (keyword.isNotEmpty) await _saveSearchHistory(keyword);
                setState(() => _searchQuery = keyword);
              },
              child: const Text('Tìm'),
            ),
          ],
        );
      },
    );
  }

  void _showFilterDialog() {
    final sortedGenres = _availableGenres.toList()..sort();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Lọc theo thể loại'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                  leading: Icon(
                    Icons.all_inclusive,
                    color: _selectedGenre == null ? Theme.of(context).primaryColor : null,
                  ),
                  title: Text(
                    'Tất cả',
                    style: TextStyle(
                      fontWeight: _selectedGenre == null ? FontWeight.bold : FontWeight.normal,
                      color: _selectedGenre == null ? Theme.of(context).primaryColor : null,
                    ),
                  ),
                  selected: _selectedGenre == null,
                  onTap: () {
                    setState(() => _selectedGenre = null);
                    Navigator.pop(dialogContext);
                  },
                ),
                const Divider(),
                if (sortedGenres.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Chưa có thể loại nào', style: TextStyle(color: Colors.grey)),
                  )
                else
                  ...sortedGenres.map((genre) {
                    final genreColor = AppGenres.getColor(genre);
                    return ListTile(
                      leading: Icon(
                        AppGenres.getIcon(genre),
                        color: _selectedGenre == genre ? genreColor : null,
                      ),
                      title: Text(
                        AppGenres.getDisplayName(genre),
                        style: TextStyle(
                          fontWeight: _selectedGenre == genre ? FontWeight.bold : FontWeight.normal,
                          color: _selectedGenre == genre ? genreColor : null,
                        ),
                      ),
                      selected: _selectedGenre == genre,
                      onTap: () {
                        setState(() => _selectedGenre = genre);
                        Navigator.pop(dialogContext);
                      },
                    );
                  }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Đóng'),
            ),
          ],
        );
      },
    );
  }
}
