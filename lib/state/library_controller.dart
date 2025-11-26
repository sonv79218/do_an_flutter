import 'package:flutter/foundation.dart';
import '../data/models/comic_model.dart';

class LibraryController extends ChangeNotifier {
  bool _isLoading = false;
  List<Comic> _libraryComics = [];

  bool get isLoading => _isLoading;
  List<Comic> get libraryComics => _libraryComics;

  LibraryController() {
    _loadInitialData();
  }

  // Load initial data
  void _loadInitialData() {
    _libraryComics = _getLibraryComics();
    notifyListeners();
  }

  // Refresh library comics
  Future<void> refreshLibrary() async {
    _isLoading = true;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 500));
    _libraryComics = _getLibraryComics();

    _isLoading = false;
    notifyListeners();
  }

  // Get library comics (business logic - will be replaced with repository call later)
  List<Comic> _getLibraryComics() {
    return [
      Comic(
        id: 'lib1',
        title: 'One Piece',
        image: 'assets/images/one_piece.jpg',
        author: 'Eiichiro Oda',
        description: 'Follow Monkey D. Luffy and his pirate crew as they search for the ultimate treasure known as "One Piece" to become the next Pirate King. This epic adventure spans decades and features incredible world-building, memorable characters, and thrilling battles.',
        chapters: List.generate(15, (i) => Chapter(
          id: 'lib1_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.8,
        views: 5000000,
      ),
      Comic(
        id: 'lib2',
        title: 'Naruto',
        image: 'assets/images/naruto.jpg',
        author: 'Masashi Kishimoto',
        description: 'A young ninja who seeks recognition from his peers and dreams of becoming the Hokage, the leader of his village. Follow Naruto\'s journey as he grows from a mischievous outcast to a powerful ninja.',
        chapters: List.generate(12, (i) => Chapter(
          id: 'lib2_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.7,
        views: 4500000,
      ),
      Comic(
        id: 'lib3',
        title: 'Demon Slayer',
        image: 'assets/images/demon_slayer.jpg',
        author: 'Koyoharu Gotouge',
        description: 'A boy fights demons to save his sister and avenge his family in this action-packed adventure. Tanjiro\'s determination and kindness shine through as he battles terrifying demons.',
        chapters: List.generate(10, (i) => Chapter(
          id: 'lib3_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.9,
        views: 6000000,
      ),
      Comic(
        id: 'lib4',
        title: 'Attack on Titan',
        image: 'assets/images/attack_on_titan.jpg',
        author: 'Hajime Isayama',
        description: 'Humans fight against giant humanoid creatures called Titans in a desperate struggle for survival. This dark and intense story explores themes of freedom, sacrifice, and the cost of war.',
        chapters: List.generate(14, (i) => Chapter(
          id: 'lib4_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.8,
        views: 5500000,
      ),
      Comic(
        id: 'lib5',
        title: 'Jujutsu Kaisen',
        image: 'assets/images/jujutsu.jpg',
        author: 'Gege Akutami',
        description: 'A high school student enters the world of Jujutsu Sorcerers to fight cursed spirits. Yuji Itadori joins a secret organization to protect the world from supernatural threats.',
        chapters: List.generate(11, (i) => Chapter(
          id: 'lib5_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.6,
        views: 4000000,
      ),
      Comic(
        id: 'lib6',
        title: 'My Hero Academia',
        image: 'assets/images/my_hero.jpg',
        author: 'Kohei Horikoshi',
        description: 'In a world where most people have superpowers, a boy without powers dreams of becoming a hero. Izuku Midoriya\'s journey to become the greatest hero is filled with challenges and growth.',
        chapters: List.generate(13, (i) => Chapter(
          id: 'lib6_ch${i + 1}',
          title: 'Chapter ${i + 1}',
          type: ChapterType.image,
        )),
        rating: 4.7,
        views: 4800000,
      ),
    ];
  }
}

