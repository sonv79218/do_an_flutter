import 'dart:async';
import 'package:flutter/material.dart';
import 'package:my_app/core/services/comic_search_service.dart';
import 'package:my_app/core/widgets/comic_card.dart';
import 'package:my_app/data/models/comic.dart';

/// Search screen for finding comics.
/// 
/// Features:
/// - Debounced search (300ms delay)
/// - Real-time results display
/// - Loading indicator
/// - Empty state handling
/// - Error handling
/// 
/// Usage:
/// ```dart
/// Navigator.push(
///   context,
///   MaterialPageRoute(builder: (_) => const SearchScreen()),
/// );
/// ```
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  // =========================================================================
  // STATE
  // =========================================================================

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  
  /// Debounce timer for search
  Timer? _debounceTimer;
  
  /// Debounce duration in milliseconds
  static const int _debounceDuration = 300;
  
  /// Search service instance
  final ComicSearchService _searchService = ComicSearchService();

  /// Search results
  List<Comic> _results = [];
  
  /// Loading state
  bool _isLoading = false;
  
  /// Error message
  String? _errorMessage;
  
  /// Current search query
  String _currentQuery = '';
  
  /// Whether to show initial state (popular comics)
  bool _showInitialState = true;

  // =========================================================================
  // LIFECYCLE
  // =========================================================================

  @override
  void initState() {
    super.initState();
    _loadInitialComics();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  // =========================================================================
  // INITIAL DATA
  // =========================================================================

  /// Load initial popular comics to display before search.
  Future<void> _loadInitialComics() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final comics = await _searchService.getPopularComics(limit: 20);
      setState(() {
        _results = comics;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load comics';
        _isLoading = false;
      });
    }
  }

  // =========================================================================
  // SEARCH LOGIC
  // =========================================================================

  /// Called when user types in search field.
  /// Implements debounce to avoid API calls on every keystroke.
  void _onSearchChanged(String query) {
    // Cancel previous timer
    _debounceTimer?.cancel();
    
    // Trim whitespace
    final trimmedQuery = query.trim();
    
    // Update state
    setState(() {
      _currentQuery = trimmedQuery;
      _showInitialState = trimmedQuery.isEmpty;
    });
    
    // If empty, show initial state (popular comics)
    if (trimmedQuery.isEmpty) {
      _debounceTimer?.cancel();
      _results = [];
      _errorMessage = null;
      return;
    }
    
    // Start new debounce timer
    _debounceTimer = Timer(
      const Duration(milliseconds: _debounceDuration),
      () => _performSearch(trimmedQuery),
    );
  }

  /// Perform the actual search.
  Future<void> _performSearch(String query) async {
    if (query.isEmpty) return;
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final comics = await _searchService.searchComics(query);
      
      // Only update if this is still the current query
      // (prevents race conditions from out-of-order responses)
      if (mounted && query == _currentQuery) {
        setState(() {
          _results = comics;
          _isLoading = false;
        });
      }
    } on SearchException catch (e) {
      if (mounted && query == _currentQuery) {
        setState(() {
          _errorMessage = e.message;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted && query == _currentQuery) {
        setState(() {
          _errorMessage = 'An error occurred. Please try again.';
          _isLoading = false;
        });
      }
    }
  }

  /// Called when user submits search (e.g., presses Enter).
  void _onSearchSubmitted(String query) {
    _debounceTimer?.cancel();
    _performSearch(query.trim());
  }

  /// Clear search and return to initial state.
  void _clearSearch() {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() {
      _currentQuery = '';
      _results = [];
      _showInitialState = true;
      _errorMessage = null;
    });
    _loadInitialComics();
  }

  // =========================================================================
  // WIDGET BUILDERS
  // =========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      titleSpacing: 0,
      title: _buildSearchField(),
      actions: [
        if (_currentQuery.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.clear),
            onPressed: _clearSearch,
            tooltip: 'Clear search',
          ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      focusNode: _searchFocusNode,
      onChanged: _onSearchChanged,
      onSubmitted: _onSearchSubmitted,
      decoration: InputDecoration(
        hintText: _showInitialState 
            ? 'Search comics... (e.g., "phieu luu", "romance")'
            : 'Search...',
        border: InputBorder.none,
        hintStyle: TextStyle(
          color: Theme.of(context).hintColor,
        ),
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _isLoading
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : null,
      ),
      style: const TextStyle(fontSize: 16),
      textInputAction: TextInputAction.search,
      autocorrect: false,
      enableSuggestions: false,
    );
  }

  Widget _buildBody() {
    // Show initial state (popular comics) when no search query
    if (_showInitialState) {
      return _buildInitialState();
    }
    
    // Show error state
    if (_errorMessage != null) {
      return _buildErrorState();
    }
    
    // Show empty results state
    if (!_isLoading && _results.isEmpty) {
      return _buildEmptyState();
    }
    
    // Show results
    return _buildResultsList();
  }

  Widget _buildInitialState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            'Popular Comics',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (_isLoading)
          const Expanded(
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_results.isEmpty)
          const Expanded(
            child: Center(
              child: Text('No popular comics available'),
            ),
          )
        else
          Expanded(
            child: _buildResultsList(),
          ),
      ],
    );
  }

  Widget _buildResultsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _showInitialState 
                    ? '${_results.length} Popular'
                    : '${_results.length} Results',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).hintColor,
                ),
              ),
              if (!_showInitialState)
                Text(
                  'Sorted by popularity',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).hintColor,
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _results.length,
            itemBuilder: (context, index) {
              final comic = _results[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ComicCard(
                  comic: comic,
                  onTap: () => _onComicTap(comic),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: Theme.of(context).hintColor,
          ),
          const SizedBox(height: 16),
          Text(
            'No results found',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).hintColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try searching with different keywords',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).hintColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tip: Try "phieu luu" for adventure or "action"',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).hintColor,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            'Oops! Something went wrong',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _errorMessage ?? 'An error occurred',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).hintColor,
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              if (_currentQuery.isNotEmpty) {
                _performSearch(_currentQuery);
              } else {
                _loadInitialComics();
              }
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // ACTIONS
  // =========================================================================

  /// Called when user taps on a comic card.
  void _onComicTap(Comic comic) {
    // Navigate to comic detail screen
    // Navigator.push(
    //   context,
    //   MaterialPageRoute(
    //     builder: (_) => ComicDetailScreen(comicId: comic.id),
    //   ),
    // );
    
    // For now, just show a snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opened: ${comic.title}'),
        duration: const Duration(seconds: 1),
      ),
    );
  }
}

// =========================================================================
// STATIC SEARCH HELPER (for use in other screens)
// =========================================================================

/// Helper class for debounced search in other widgets.
/// Can be used in any widget that needs search functionality.
class DebouncedSearchHelper {
  Timer? _debounceTimer;
  final Duration duration;
  final void Function(String) onSearch;

  DebouncedSearchHelper({
    this.duration = const Duration(milliseconds: 300),
    required this.onSearch,
  });

  void call(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(duration, () => onSearch(query));
  }

  void cancel() {
    _debounceTimer?.cancel();
  }

  void dispose() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
  }
}
