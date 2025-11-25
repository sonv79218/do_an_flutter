import 'package:flutter/foundation.dart';
import '../data/models/comic_model.dart';

class HomeController extends ChangeNotifier {
  int _currentIndex = 0;
  bool _isLoadingTrending = false;
  bool _isLoadingRecommended = false;
  
  List<Comic> _trendingComics = [];
  List<Comic> _recommendedComics = [];

  int get currentIndex => _currentIndex;
  bool get isLoadingTrending => _isLoadingTrending;
  bool get isLoadingRecommended => _isLoadingRecommended;
  List<Comic> get trendingComics => _trendingComics;
  List<Comic> get recommendedComics => _recommendedComics;

  HomeController() {
    _loadInitialData();
  }

  void changeTab(int index) {
    _currentIndex = index;
    notifyListeners();
  }

  // Load initial data
  void _loadInitialData() {
    _trendingComics = _getTrendingComics();
    _recommendedComics = _getRecommendedComics();
    notifyListeners();
  }

  // Refresh trending comics
  Future<void> refreshTrending() async {
    _isLoadingTrending = true;
    notifyListeners();
    
    await Future.delayed(const Duration(milliseconds: 500));
    _trendingComics = _getTrendingComics();
    
    _isLoadingTrending = false;
    notifyListeners();
  }

  // Refresh recommended comics
  Future<void> refreshRecommended() async {
    _isLoadingRecommended = true;
    notifyListeners();
    
    await Future.delayed(const Duration(milliseconds: 500));
    _recommendedComics = _getRecommendedComics();
    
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
  List<Comic> _getTrendingComics() {
    return [
      Comic(
        id: '1',
        title: 'One Piece',
        image: 'assets/images/one_piece.jpg',
        author: 'Eiichiro Oda',
        description: 'Follow Monkey D. Luffy and his pirate crew as they search for the ultimate treasure known as "One Piece" to become the next Pirate King.',
        chapters: List.generate(10, (i) => 'Chapter ${i + 1}'),
        rating: 4.8,
        views: 5000000,
      ),
      Comic(
        id: '2',
        title: 'Naruto',
        image: 'assets/images/naruto.jpg',
        author: 'Masashi Kishimoto',
        description: 'A young ninja who seeks recognition from his peers and dreams of becoming the Hokage, the leader of his village.',
        chapters: List.generate(10, (i) => 'Chapter ${i + 1}'),
        rating: 4.7,
        views: 4500000,
      ),
      Comic(
        id: '3',
        title: 'Demon Slayer',
        image: 'assets/images/demon_slayer.jpg',
        author: 'Koyoharu Gotouge',
        description: 'A boy fights demons to save his sister and avenge his family in this action-packed adventure.',
        chapters: List.generate(10, (i) => 'Chapter ${i + 1}'),
        rating: 4.9,
        views: 6000000,
      ),
      Comic(
        id: '4',
        title: 'Attack on Titan',
        image: 'assets/images/attack_on_titan.jpg',
        author: 'Hajime Isayama',
        description: 'Humans fight against giant humanoid creatures called Titans in a desperate struggle for survival.',
        chapters: List.generate(10, (i) => 'Chapter ${i + 1}'),
        rating: 4.8,
        views: 5500000,
      ),
      Comic(
        id: '5',
        title: 'Jujutsu Kaisen',
        image: 'assets/images/jujutsu.jpg',
        author: 'Gege Akutami',
        description: 'A high school student enters the world of Jujutsu Sorcerers to fight cursed spirits.',
        chapters: List.generate(10, (i) => 'Chapter ${i + 1}'),
        rating: 4.6,
        views: 4000000,
      ),
      Comic(
        id: '6',
        title: 'My Hero Academia',
        image: 'assets/images/my_hero.jpg',
        author: 'Kohei Horikoshi',
        description: 'In a world where most people have superpowers, a boy without powers dreams of becoming a hero.',
        chapters: List.generate(10, (i) => 'Chapter ${i + 1}'),
        rating: 4.7,
        views: 4800000,
      ),
      Comic(
        id: '7',
        title: 'Bleach',
        image: 'assets/images/bleach.jpg',
        author: 'Tite Kubo',
        description: 'A teenager with the ability to see ghosts becomes a Soul Reaper.',
        chapters: List.generate(10, (i) => 'Chapter ${i + 1}'),
        rating: 4.5,
        views: 3500000,
      ),
    ];
  }

  // Get recommended comics (business logic - will be replaced with repository call later)
  List<Comic> _getRecommendedComics() {
    return [
      Comic(
        id: '8',
        title: 'One Piece',
        image: 'assets/images/one_piece.jpg',
        author: 'Eiichiro Oda',
        description: 'Follow Monkey D. Luffy and his pirate crew as they search for the ultimate treasure known as "One Piece" to become the next Pirate King.',
        chapters: List.generate(10, (i) => 'Chapter ${i + 1}'),
        rating: 4.8,
        views: 5000000,
      ),
      Comic(
        id: '9',
        title: 'Naruto',
        image: 'assets/images/naruto.jpg',
        author: 'Masashi Kishimoto',
        description: 'A young ninja who seeks recognition from his peers and dreams of becoming the Hokage, the leader of his village.',
        chapters: List.generate(10, (i) => 'Chapter ${i + 1}'),
        rating: 4.7,
        views: 4500000,
      ),
      Comic(
        id: '10',
        title: 'Demon Slayer',
        image: 'assets/images/demon_slayer.jpg',
        author: 'Koyoharu Gotouge',
        description: 'A boy fights demons to save his sister and avenge his family in this action-packed adventure.',
        chapters: List.generate(10, (i) => 'Chapter ${i + 1}'),
        rating: 4.9,
        views: 6000000,
      ),
      Comic(
        id: '11',
        title: 'Attack on Titan',
        image: 'assets/images/attack_on_titan.jpg',
        author: 'Hajime Isayama',
        description: 'Humans fight against giant humanoid creatures called Titans in a desperate struggle for survival.',
        chapters: List.generate(10, (i) => 'Chapter ${i + 1}'),
        rating: 4.8,
        views: 5500000,
      ),
    ];
  }
}
