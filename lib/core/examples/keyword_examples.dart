/// Examples for using the Keyword Generation and Search System
/// 
/// This file demonstrates how to:
/// 1. Generate keywords when creating a comic
/// 2. Search for comics using keywords
/// 3. Use the keyword utilities
/// 
/// Run these examples to understand the system

import 'package:my_app/core/utils/keyword_utils.dart';
import 'package:my_app/core/services/comic_service.dart';
import 'package:my_app/data/models/comic.dart';

// ============================================================================
// EXAMPLE 1: Generate Keywords for a New Comic
// ============================================================================

Future<void> example1_CreateComicWithKeywords() async {
  print('\n=== EXAMPLE 1: Create Comic with Keywords ===\n');

  const title = 'truyện tranh phiêu lưu';
  const genres = ['action', 'adventure'];
  const tags = ['pirates', 'treasure'];

  // Generate keywords automatically (done in ComicService.createComic)
  final keywords = KeywordUtils.generateKeywords(title, genres, tags);

  print('Title: $title');
  print('Genres: ${genres.join(', ')}');
  print('Tags: ${tags.join(', ')}');
  print('\nGenerated Keywords (${keywords.length}):');
  
  for (final keyword in keywords.toList()..sort()) {
    print('  - $keyword');
  }

  // The Comic object will be saved with these keywords
  // ComicService.createComic() automatically handles this
}

// ============================================================================
// EXAMPLE 2: Search for Comics
// ============================================================================

Future<void> example2_SearchComics() async {
  print('\n=== EXAMPLE 2: Search Comics ===\n');

  final comicService = ComicService();

  // User searches for "truyen tranh phiêu lưu" (adventure comics)
  const searchQuery = 'truyện tranh phiêu lưu';
  
  // Keywords are automatically normalized
  final keywords = KeywordUtils.splitSearchQuery(searchQuery);
  print('User searched: "$searchQuery"');
  print('Search keywords: ${keywords.join(', ')}');

  // Search using the service
  final results = await comicService.searchComics(searchQuery);

  print('\nFound ${results.length} results:');
  for (final comic in results.take(5)) {
    print('  - ${comic.title} (${comic.viewCount} views)');
  }
}

// ============================================================================
// EXAMPLE 3: Advanced Search with Filters
// ============================================================================

Future<void> example3_AdvancedSearch() async {
  print('\n=== EXAMPLE 3: Advanced Search ===\n');

  final comicService = ComicService();

  // Search for free romance comics
  final results = await comicService.advancedSearch(
    keyword: 'tinh yeu',
    genre: 'romance',
    isFree: true,
    limit: 20,
  );

  print('Found ${results.length} free romance comics:');
  for (final comic in results) {
    print('  - ${comic.title}');
  }
}

// ============================================================================
// EXAMPLE 4: Vietnamese to English Synonyms
// ============================================================================

void example4_SynonymMapping() {
  print('\n=== EXAMPLE 4: Synonym Mapping ===\n');

  final testCases = [
    ('tinh yeu', 'romance'),
    ('phieu luu', 'adventure'),
    ('hanh dong', 'action'),
    ('hai huoc', 'comedy'),
    ('hoc duong', 'school'),
    ('kinh di', 'horror'),
    ('xuyen khong', 'isekai'),
    ('tai sinh', 'reincarnation'),
  ];

  print('Vietnamese → English Synonyms:\n');

  for (final (vietnamese, english) in testCases) {
    final keywords = KeywordUtils.generateKeywords(vietnamese, [], []);
    final hasEnglish = keywords.contains(english);
    print('  "$vietnamese" → "$english": ${hasEnglish ? '✓' : '✗'}');
  }

  print('\nEnglish → Vietnamese Synonyms:\n');

  final reverseTestCases = [
    ('romance', 'tinh yeu'),
    ('adventure', 'phieu luu'),
    ('action', 'hanh dong'),
  ];

  for (final (english, vietnamese) in reverseTestCases) {
    final keywords = KeywordUtils.generateKeywords(english, [], []);
    final hasVietnamese = keywords.contains(vietnamese);
    print('  "$english" → "$vietnamese": ${hasVietnamese ? '✓' : '✗'}');
  }
}

// ============================================================================
// EXAMPLE 5: Migrate Existing Comics
// ============================================================================

Future<void> example5_MigrateKeywords() async {
  print('\n=== EXAMPLE 5: Migrate Keywords ===\n');

  final comicService = ComicService();

  print('Starting keyword migration for existing comics...');
  print('This will regenerate keywords for all comics without them.\n');

  final result = await comicService.migrateAllKeywords();

  print('Migration complete!');
  print('Migrated: ${result.migrated} comics');
  print('Failed: ${result.failed} comics');
}

// ============================================================================
// EXAMPLE 6: Search Query Processing
// ============================================================================

void example6_SearchQueryProcessing() {
  print('\n=== EXAMPLE 6: Search Query Processing ===\n');

  final queries = [
    'truyện tranh phiêu lưu',
    'ONE PIECE',
    'Naruto',
    'tình yêu học đường',
    'adventure fantasy',
    'is',
  ];

  print('Search Query Processing:\n');

  for (final query in queries) {
    final normalized = KeywordUtils.normalizeSearchKeyword(query);
    final keywords = KeywordUtils.splitSearchQuery(query);
    print('  "$query"');
    print('    → Normalized: "$normalized"');
    print('    → Keywords: ${keywords.join(', ')}');
    print('');
  }
}

// ============================================================================
// EXAMPLE 7: Real-world Comic Title Examples
// ============================================================================

void example7_RealWorldTitles() {
  print('\n=== EXAMPLE 7: Real-world Comic Titles ===\n');

  final comics = [
    (
      title: 'Đảo Hải Tặc',
      genres: ['action', 'adventure', 'comedy'],
      tags: ['pirates', 'treasure', 'ocean'],
    ),
    (
      title: 'Tình Yêu Tuổi Học Đường',
      genres: ['romance', 'shoujo', 'drama'],
      tags: ['school life', 'first love', 'high school'],
    ),
    (
      title: 'Chuyển Sinh Sang Thế Giới Khác',
      genres: ['fantasy', 'isekai', 'adventure'],
      tags: ['reincarnation', 'magic', 'another world'],
    ),
    (
      title: 'Ma Pháp Sư',
      genres: ['fantasy', 'action', 'adventure'],
      tags: ['magic', 'wizard', 'supernatural'],
    ),
    (
      title: 'Quán Ăn Ma',
      genres: ['horror', 'supernatural', 'drama'],
      tags: ['ghost', 'mystery', 'food'],
    ),
  ];

  print('Keyword Generation for Real-world Titles:\n');

  for (final comic in comics) {
    final keywords = KeywordUtils.generateKeywords(
      comic.title,
      comic.genres,
      comic.tags,
    );

    print('📖 ${comic.title}');
    print('   Genres: ${comic.genres.join(', ')}');
    print('   Tags: ${comic.tags.join(', ')}');
    print('   Keywords (${keywords.length}): ${keywords.take(10).join(', ')}...');
    print('');
  }
}

// ============================================================================
// RUN ALL EXAMPLES
// ============================================================================

Future<void> runAllExamples() async {
  print('╔════════════════════════════════════════════════════════════╗');
  print('║       KEYWORD GENERATION & SEARCH SYSTEM EXAMPLES           ║');
  print('╚════════════════════════════════════════════════════════════╝');

  // Run synchronous examples
  example4_SynonymMapping();
  example6_SearchQueryProcessing();
  example7_RealWorldTitles();

  // Run async examples (requires Firestore)
  // Uncomment these to run with actual Firestore:
  // await example1_CreateComicWithKeywords();
  // await example2_SearchComics();
  // await example3_AdvancedSearch();
  // await example5_MigrateKeywords();

  print('\n✅ All examples completed!');
}

// ============================================================================
// INTEGRATION WITH COMIC SERVICE
// ============================================================================

/// This shows how the keyword system integrates with ComicService:
///
/// 1. When creating a comic:
///    ```dart
///    final comicId = await comicService.createComic(
///      title: 'truyện tranh phiêu lưu',
///      genres: ['action', 'adventure'],
///      tags: ['pirates'],
///      // ... other fields
///    );
///    // Keywords are automatically generated and saved
///    ```
///
/// 2. When searching comics:
///    ```dart
///    final results = await comicService.searchComics('truyện phiêu lưu');
///    // Returns comics matching any of the keywords
///    ```
///
/// 3. When updating a comic:
///    ```dart
///    await comicService.updateComic(
///      comicId: comicId,
///      title: 'New Title', // Keywords will be regenerated
///      genres: ['new', 'genres'], // Keywords will be regenerated
///    );
///    ```
///
/// 4. Advanced search:
///    ```dart
///    final results = await comicService.advancedSearch(
///      keyword: 'romance',
///      genre: 'romance',
///      status: ComicStatus.ongoing,
///      isFree: true,
///    );
///    ```
