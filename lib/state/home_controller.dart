import 'package:flutter/foundation.dart';
import '../data/models/comic_model.dart';

class HomeController extends ChangeNotifier {
  int _currentIndex = 0;
  bool _isLoadingTrending = false;
  bool _isLoadingRecommended = false;
  
  // Image-based comics
  List<Comic> _imageTrendingComics = [];
  List<Comic> _imageRecommendedComics = [];
  
  // Text-based comics
  List<Comic> _textTrendingComics = [];
  List<Comic> _textRecommendedComics = [];

  int get currentIndex => _currentIndex;
  bool get isLoadingTrending => _isLoadingTrending;
  bool get isLoadingRecommended => _isLoadingRecommended;
  
  // Image-based comics getters
  List<Comic> get imageTrendingComics => _imageTrendingComics;
  List<Comic> get imageRecommendedComics => _imageRecommendedComics;
  
  // Text-based comics getters
  List<Comic> get textTrendingComics => _textTrendingComics;
  List<Comic> get textRecommendedComics => _textRecommendedComics;

  HomeController() {
    _loadInitialData();
  }

  void changeTab(int index) {
    _currentIndex = index;
    notifyListeners();
  }

  // Load initial data
  void _loadInitialData() {
    final allTrending = _getTrendingComics();
    final allRecommended = _getRecommendedComics();
    
    // Separate by type
    _imageTrendingComics = allTrending.where((c) => c.isImageBased).toList();
    _textTrendingComics = allTrending.where((c) => c.isTextBased).toList();
    _imageRecommendedComics = allRecommended.where((c) => c.isImageBased).toList();
    _textRecommendedComics = allRecommended.where((c) => c.isTextBased).toList();
    
    notifyListeners();
  }

  // Refresh trending comics
  Future<void> refreshTrending() async {
    _isLoadingTrending = true;
    notifyListeners();
    
    await Future.delayed(const Duration(milliseconds: 500));
    final allTrending = _getTrendingComics();
    _imageTrendingComics = allTrending.where((c) => c.isImageBased).toList();
    _textTrendingComics = allTrending.where((c) => c.isTextBased).toList();
    
    _isLoadingTrending = false;
    notifyListeners();
  }

  // Refresh recommended comics
  Future<void> refreshRecommended() async {
    _isLoadingRecommended = true;
    notifyListeners();
    
    await Future.delayed(const Duration(milliseconds: 500));
    final allRecommended = _getRecommendedComics();
    _imageRecommendedComics = allRecommended.where((c) => c.isImageBased).toList();
    _textRecommendedComics = allRecommended.where((c) => c.isTextBased).toList();
    
    _isLoadingRecommended = false;
    notifyListeners();
  }

  // Refresh all comics
  Future<void> refreshAll() async {
    await Future.wait([
      refreshTrending(),
      refreshRecommended(),
    ]);
  }

  // Get trending comics (business logic - will be replaced with repository call later)
  // Returns mix of image-based and text-based comics
  List<Comic> _getTrendingComics() {
    return [
      // Image-based comics
      Comic(
        id: '1',
        title: 'One Piece',
        image: 'assets/images/one_piece.jpg',
        author: 'Eiichiro Oda',
        description: 'Follow Monkey D. Luffy and his pirate crew as they search for the ultimate treasure known as "One Piece" to become the next Pirate King.',
        chapters: List.generate(10, (i) => Chapter(
          id: '1_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.8,
        views: 5000000,
      ),
      Comic(
        id: '2',
        title: 'Naruto',
        image: 'assets/images/naruto.jpg',
        author: 'Masashi Kishimoto',
        description: 'A young ninja who seeks recognition from his peers and dreams of becoming the Hokage, the leader of his village.',
        chapters: List.generate(10, (i) => Chapter(
          id: '2_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.7,
        views: 4500000,
      ),
      Comic(
        id: '3',
        title: 'Demon Slayer',
        image: 'assets/images/demon_slayer.jpg',
        author: 'Koyoharu Gotouge',
        description: 'A boy fights demons to save his sister and avenge his family in this action-packed adventure.',
        chapters: List.generate(10, (i) => Chapter(
          id: '3_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.9,
        views: 6000000,
      ),
      Comic(
        id: '4',
        title: 'Attack on Titan',
        image: 'assets/images/attack_on_titan.jpg',
        author: 'Hajime Isayama',
        description: 'Humans fight against giant humanoid creatures called Titans in a desperate struggle for survival.',
        chapters: List.generate(10, (i) => Chapter(
          id: '4_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.8,
        views: 5500000,
      ),
      // Text-based comics
      Comic(
        id: 't1',
        title: 'The Great Novel',
        image: 'assets/images/one_piece.jpg', // Placeholder - text comics can use same images
        author: 'Jane Author',
        description: 'An epic tale of adventure and discovery in a fantasy world filled with magic and mystery.',
        chapters: List.generate(10, (i) => Chapter(
          id: 't1_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.text,
        )),
        rating: 4.7,
        views: 3200000,
      ),
      Comic(
        id: 't2',
        title: 'Mystery',
        image: 'assets/images/naruto.jpg',
        author: 'John Writer',
        description: 'A thrilling mystery novel that keeps readers on the edge of their seats with unexpected twists.',
        chapters: List.generate(10, (i) => Chapter(
          id: 't2_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.text,
        )),
        rating: 4.6,
        views: 2800000,
      ),
      Comic(
        id: 't3',
        title: 'Fantasy Realm',
        image: 'assets/images/demon_slayer.jpg',
        author: 'Sarah Novelist',
        description: 'Journey through magical realms where heroes battle dark forces to save the world.',
        chapters: List.generate(10, (i) => Chapter(
          id: 't3_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.text,
        )),
        rating: 4.8,
        views: 3500000,
      ),
    ];
  }

  // Get recommended comics (business logic - will be replaced with repository call later)
  // Returns mix of image-based and text-based comics
  List<Comic> _getRecommendedComics() {
    return [
      // Image-based comics
      Comic(
        id: 'r1',
        title: 'Jujutsu Kaisen',
        image: 'assets/images/jujutsu.jpg',
        author: 'Gege Akutami',
        description: 'A high school student enters the world of Jujutsu Sorcerers to fight cursed spirits.',
        chapters: List.generate(10, (i) => Chapter(
          id: 'r1_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.6,
        views: 4000000,
      ),
      Comic(
        id: 'r2',
        title: 'My Hero Academia',
        image: 'assets/images/my_hero.jpg',
        author: 'Kohei Horikoshi',
        description: 'In a world where most people have superpowers, a boy without powers dreams of becoming a hero.',
        chapters: List.generate(10, (i) => Chapter(
          id: 'r2_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.7,
        views: 4800000,
      ),
      Comic(
        id: 'r3',
        title: 'Bleach',
        image: 'assets/images/bleach.jpg',
        author: 'Tite Kubo',
        description: 'A teenager with the ability to see ghosts becomes a Soul Reaper.',
        chapters: List.generate(10, (i) => Chapter(
          id: 'r3_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.5,
        views: 3500000,
      ),
      // Text-based comics
      Comic(
        id: 'rt1',
        title: 'Romance Tales',
        image: 'assets/images/attack_on_titan.jpg',
        author: 'Emily Romance',
        description: 'A heartwarming love story that captures the essence of true romance and emotional connections.',
        chapters: List.generate(10, (i) => Chapter(
          id: 'rt1_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.text,
        )),
        rating: 4.5,
        views: 2100000,
      ),
      Comic(
        id: 'rt2',
        title: 'Sci-Fi Adventures',
        image: 'assets/images/jujutsu.jpg',
        author: 'Mike SciFi',
        description: 'Explore distant galaxies and futuristic worlds in this captivating science fiction epic.',
        chapters: List.generate(10, (i) => Chapter(
          id: 'rt2_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.text,
        )),
        rating: 4.7,
        views: 2900000,
      ),
      Comic(
        id: 'rt3',
        title: 'Historical Fiction',
        image: 'assets/images/my_hero.jpg',
        author: 'Anna Historian',
        description: 'Step back in time and experience historical events through the eyes of compelling characters.',
        chapters: List.generate(10, (i) => Chapter(
          id: 'rt3_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.text,
        )),
        rating: 4.6,
        views: 2400000,
      ),
    ];
  }
}
