// import 'package:flutter_test/flutter_test.dart';
// import 'package:my_app/core/utils/keyword_utils.dart';
//
// void main() {
//   group('KeywordUtils', () {
//     group('Vietnamese Accent Removal', () {
//       test('removes accents from Vietnamese words', () {
//         expect(KeywordUtils.normalizeSearchKeyword('truyện'), 'truyen');
//         expect(KeywordUtils.normalizeSearchKeyword('phiêu'), 'phieu');
//         expect(KeywordUtils.normalizeSearchKeyword('lưu'), 'luu');
//         expect(KeywordUtils.normalizeSearchKeyword('tranh'), 'tranh');
//       });
//
//       test('handles full Vietnamese title', () {
//         final result = KeywordUtils.normalizeSearchKeyword('truyện tranh phiêu lưu');
//         expect(result, 'truyen tranh phieu luu');
//       });
//
//       test('handles uppercase Vietnamese', () {
//         final result = KeywordUtils.normalizeSearchKeyword('TRUYỆN TRANH');
//         expect(result, 'truyen tranh');
//       });
//
//       test('removes punctuation', () {
//         expect(KeywordUtils.normalizeSearchKeyword('truyen, tranh!'), 'truyen tranh");
//         expect(KeywordUtils.normalizeSearchKeyword('action-comedy'), 'action comedy');
//       });
//     });
//
//     group('Keyword Generation', () {
//       test('generates keywords from Vietnamese title', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'truyện tranh phiêu lưu',
//           ['action'],
//           ['fantasy'],
//         );
//
//         expect(keywords.contains('truyen'), true);
//         expect(keywords.contains('tranh'), true);
//         expect(keywords.contains('phieu'), true);
//         expect(keywords.contains('luu'), true);
//         expect(keywords.contains('truyen tranh'), true);
//         expect(keywords.contains('phieu luu'), true);
//       });
//
//       test('includes genre keywords', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'test title',
//           ['action', 'adventure'],
//           ['magic'],
//         );
//
//         expect(keywords.contains('action'), true);
//         expect(keywords.contains('adventure'), true);
//       });
//
//       test('includes tag keywords', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'test title',
//           [],
//           ['isekai', 'reincarnation'],
//         );
//
//         expect(keywords.contains('isekai'), true);
//         expect(keywords.contains('reincarnation'), true);
//       });
//
//       test('adds synonyms for Vietnamese words', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'tinh yeu',
//           [],
//           [],
//         );
//
//         expect(keywords.contains('romance'), true);
//         expect(keywords.contains('love'), true);
//       });
//
//       test('adds reverse synonyms (English to Vietnamese)', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'romance',
//           [],
//           [],
//         );
//
//         expect(keywords.contains('tinh yeu'), true);
//         expect(keywords.contains('tình yêu'), false); // Should be normalized
//       });
//
//       test('removes duplicates using Set', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'action comedy action',
//           ['action'],
//           [],
//         );
//
//         // Should only contain unique values
//         final actionCount = keywords.where((k) => k == 'action').length;
//         expect(actionCount, 1);
//       });
//
//       test('filters out short keywords (length < 2)', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'a b c d e',
//           [],
//           [],
//         );
//
//         expect(keywords.contains('a'), false);
//         expect(keywords.contains('b'), false);
//         expect(keywords.contains('ab'), true);
//       });
//
//       test('generates 2-word combinations', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'high school romance',
//           [],
//           [],
//         );
//
//         expect(keywords.contains('high school'), true);
//         expect(keywords.contains('school romance'), true);
//       });
//
//       test('handles empty inputs', () {
//         final keywords = KeywordUtils.generateKeywords('', [], []);
//         expect(keywords.isEmpty, true);
//       });
//
//       test('handles null-like inputs gracefully', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'test',
//           null,
//           null,
//         );
//         expect(keywords.isNotEmpty, true);
//       });
//     });
//
//     group('Search Query Processing', () {
//       test('splits search query into keywords', () {
//         final keywords = KeywordUtils.splitSearchQuery('truyen tranh phieu luu');
//         expect(keywords, ['truyen', 'tranh', 'phieu', 'luu']);
//       });
//
//       test('normalizes Vietnamese in search query', () {
//         final keywords = KeywordUtils.splitSearchQuery('truyện tranh');
//         expect(keywords, ['truyen', 'tranh']);
//       });
//
//       test('filters short keywords from query', () {
//         final keywords = KeywordUtils.splitSearchQuery('a truyen');
//         expect(keywords, ['truyen']);
//       });
//
//       test('handles empty search query', () {
//         final keywords = KeywordUtils.splitSearchQuery('');
//         expect(keywords.isEmpty, true);
//       });
//
//       test('handles whitespace-only query', () {
//         final keywords = KeywordUtils.splitSearchQuery('   ');
//         expect(keywords.isEmpty, true);
//       });
//     });
//
//     group('Synonym Mapping', () {
//       test('maps adventure synonyms', () {
//         final keywords = KeywordUtils.generateKeywords('phieu luu', [], []);
//         expect(keywords.contains('adventure'), true);
//       });
//
//       test('maps romance synonyms', () {
//         final keywords = KeywordUtils.generateKeywords('tinh yeu', [], []);
//         expect(keywords.contains('romance'), true);
//         expect(keywords.contains('love'), true);
//       });
//
//       test('maps school synonyms', () {
//         final keywords = KeywordUtils.generateKeywords('hoc duong', [], []);
//         expect(keywords.contains('school'), true);
//       });
//
//       test('maps action synonyms', () {
//         final keywords = KeywordUtils.generateKeywords('hanh dong', [], []);
//         expect(keywords.contains('action'), true);
//         expect(keywords.contains('fight'), true);
//       });
//
//       test('maps comedy synonyms', () {
//         final keywords = KeywordUtils.generateKeywords('hai huoc', [], []);
//         expect(keywords.contains('comedy'), true);
//         expect(keywords.contains('funny'), true);
//       });
//
//       test('handles English synonyms to Vietnamese', () {
//         final keywords = KeywordUtils.generateKeywords('adventure', [], []);
//         expect(keywords.contains('phieu luu'), true);
//       });
//     });
//
//     group('Real-world Examples', () {
//       test('One Piece style title', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'Đảo Hải Tặc',
//           ['action', 'adventure', 'comedy'],
//           ['pirates', 'treasure'],
//         );
//
//         // Should have Vietnamese normalized
//         expect(keywords.contains('dao'), true);
//         expect(keywords.contains('hai'), true);
//         expect(keywords.contains('tac'), true);
//
//         // Should have English translations
//         expect(keywords.contains('adventure'), true);
//         expect(keywords.contains('action'), true);
//
//         // Should have genres
//         expect(keywords.contains('action'), true);
//         expect(keywords.contains('comedy'), true);
//       });
//
//       test('Romance manga title', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'Tình Yêu Tuổi Học Đường',
//           ['romance', 'shoujo', 'drama'],
//           ['school life', 'first love'],
//         );
//
//         // Should have normalized Vietnamese
//         expect(keywords.contains('tinh'), true);
//         expect(keywords.contains('yeu'), true);
//         expect(keywords.contains('hoc'), true);
//         expect(keywords.contains('duong'), true);
//
//         // Should have English equivalents
//         expect(keywords.contains('romance'), true);
//         expect(keywords.contains('school'), true);
//       });
//
//       test('Fantasy isekai title', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'Chuyển Sinh Sang Thế Giới Khác',
//           ['fantasy', 'adventure', 'isekai'],
//           ['reincarnation'],
//         );
//
//         // Should have synonyms
//         expect(keywords.contains('isekai'), true);
//         expect(keywords.contains('reincarnation'), true);
//         expect(keywords.contains('fantasy'), true);
//       });
//
//       test('Yaoi/BL title', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'Tình Yêu Cùng Giới',
//           ['yaoi', 'bl', 'romance'],
//           ['boys love'],
//         );
//
//         // Should have all variations
//         expect(keywords.contains('yaoi'), true);
//         expect(keywords.contains('boys love'), true);
//         expect(keywords.contains('bl'), true);
//       });
//     });
//
//     group('Edge Cases', () {
//       test('handles special characters', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'Test@123! Title',
//           [],
//           [],
//         );
//         expect(keywords.isNotEmpty, true);
//       });
//
//       test('handles very long title', () {
//         final longTitle = 'a' * 500;
//         final keywords = KeywordUtils.generateKeywords(longTitle, [], []);
//         expect(keywords.isNotEmpty, true);
//       });
//
//       test('handles multiple spaces', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'test    title   with   spaces',
//           [],
//           [],
//         );
//         expect(keywords.isNotEmpty, true);
//       });
//
//       test('handles numbers in title', () {
//         final keywords = KeywordUtils.generateKeywords(
//           'Naruto 123',
//           [],
//           [],
//         );
//         expect(keywords.contains('naruto'), true);
//       });
//     });
//   });
//
//   group('Comic Search Examples', () {
//     // Example function to demonstrate usage in comic search
//     void demonstrateSearchExample() {
//       // Simulate user searching for "truyện tranh phiêu lưu"
//       final userQuery = 'truyện tranh phiêu lưu';
//       final searchKeywords = KeywordUtils.splitSearchQuery(userQuery);
//
//       print('User searched for: $userQuery');
//       print('Search keywords: ${searchKeywords.join(', ')}');
//
//       // Expected: ['truyen', 'tranh', 'phieu', 'luu']
//       // Firestore query: .where('titleKeywords', arrayContainsAny: ['truyen', 'tranh', 'phieu', 'luu'])
//     }
//
//     // Example function to demonstrate keyword generation when creating comic
//     void demonstrateComicCreationExample() {
//       const title = 'truyện tranh phiêu lưu';
//       const genres = ['action', 'adventure'];
//       const tags = ['pirates', 'ocean'];
//
//       final keywords = KeywordUtils.generateKeywords(title, genres, tags);
//
//       print('Title: $title');
//       print('Genres: ${genres.join(', ')}');
//       print('Tags: ${tags.join(', ')}');
//       print('Generated Keywords (${keywords.length}):');
//
//       for (final keyword in keywords.toList()..sort()) {
//         print('  - $keyword');
//       }
//     }
//
//     test('demonstrate keyword generation', () {
//       demonstrateComicCreationExample();
//     });
//   });
// }
