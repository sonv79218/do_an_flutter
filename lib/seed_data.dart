import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> seedMockComics() async {
  final firestore = FirebaseFirestore.instance;
  final now = DateTime.now();

  final mockComics = [
    {
      'id': 'comic_mock_naruto',
      'title': 'Naruto',
      'slug': 'naruto',
      'description': 'Câu chuyện về ninja làng Lá và hành trình trở thành Hokage.',
      'author': 'Masashi Kishimoto',
      'authorId': 'author_manga_1',
      'artist': 'Masashi Kishimoto',
      'status': 'completed',
      'approvalStatus': 'approved',
      'genres': ['action', 'adventure'],
      'tags': ['ninja', 'shounen', 'classic'],
      'isFree': true,
      'coverUrl': 'https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919796/lfjniow6tdxjg1xulxsr.jpg',
      'totalChapters': 700,
      'viewCount': 1200000,
      'likeCount': 98000,
    },
    {
      'id': 'comic_mock_one_piece',
      'title': 'One Piece',
      'slug': 'one-piece',
      'description': 'Luffy và băng hải tặc Mũ Rơm đi tìm kho báu huyền thoại One Piece.',
      'author': 'Eiichiro Oda',
      'authorId': 'author_manga_2',
      'artist': 'Eiichiro Oda',
      'status': 'ongoing',
      'approvalStatus': 'approved',
      'genres': ['action', 'adventure'],
      'tags': ['pirate', 'shounen', 'treasure'],
      'isFree': true,
      'coverUrl': 'https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919797/pyubarvajmbu5n2sbko8.jpg',
      'totalChapters': 1100,
      'viewCount': 1500000,
      'likeCount': 120000,
    },
    {
      'id': 'comic_mock_jujutsu',
      'title': 'Jujutsu Kaisen',
      'slug': 'jujutsu-kaisen',
      'description': 'Yuji Itadori tham gia thế giới chú thuật để chống lại lời nguyền.',
      'author': 'Gege Akutami',
      'authorId': 'author_manga_3',
      'artist': 'Gege Akutami',
      'status': 'ongoing',
      'approvalStatus': 'approved',
      'genres': ['action', 'supernatural'],
      'tags': ['curse', 'school', 'dark-fantasy'],
      'isFree': false,
      'coverUrl': 'https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919796/i4ozqtgqrhusfymdozpr.jpg',
      'totalChapters': 250,
      'viewCount': 860000,
      'likeCount': 74000,
    },
    {
      'id': 'comic_mock_demon_slayer',
      'title': 'Demon Slayer',
      'slug': 'demon-slayer',
      'description': 'Tanjiro chiến đấu để cứu em gái và tiêu diệt quỷ.',
      'author': 'Koyoharu Gotouge',
      'authorId': 'author_manga_4',
      'artist': 'Koyoharu Gotouge',
      'status': 'completed',
      'approvalStatus': 'approved',
      'genres': ['action', 'drama'],
      'tags': ['demon', 'sword', 'family'],
      'isFree': true,
      'coverUrl': 'https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919796/ju0yzdzsfrzzcklrtrts.jpg',
      'totalChapters': 205,
      'viewCount': 920000,
      'likeCount': 85000,
    },
  ];

  for (final comic in mockComics) {
    final comicId = comic['id'] as String;
    await firestore.collection('comics').doc(comicId).set({
      'title': comic['title'],
      'slug': comic['slug'],
      'description': comic['description'],
      'author': comic['author'],
      'authorId': comic['authorId'],
      'artist': comic['artist'],
      'status': comic['status'],
      'approvalStatus': comic['approvalStatus'],
      'genres': comic['genres'],
      'tags': comic['tags'],
      'isFree': comic['isFree'],
      'coverUrl': comic['coverUrl'],
      'totalChapters': comic['totalChapters'],
      'viewCount': comic['viewCount'],
      'likeCount': comic['likeCount'],
      'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 30))),
      'updatedAt': Timestamp.fromDate(now),
      'titleKeywords': [
        ((comic['title'] as String).toLowerCase()),
        ((comic['title'] as String).toLowerCase()).replaceAll(' ', ''),
      ],
    });
  }

  print('Seeded ${mockComics.length} mock comics ✅');
}

Future<void> seedMockChapters(String comicId) async {
  final firestore = FirebaseFirestore.instance;
  final now = DateTime.now();

  final chapterCount = comicId == 'comic_mock_one_piece'
      ? 5
      : comicId == 'comic_mock_naruto'
          ? 5
          : comicId == 'comic_mock_jujutsu'
              ? 4
              : comicId == 'comic_mock_demon_slayer'
                  ? 4
                  : 3;

  for (int i = 1; i <= chapterCount; i++) {
    await firestore
        .collection('comics')
        .doc(comicId)
        .collection('chapters')
        .doc('chapter_$i')
        .set({
      'title': 'Chương $i',
      'number': i,
      'approvalStatus': 'approved',
      'coin': i <= 2 ? 0 : 10,
      'isFree': i <= 2,
      'imageUrls': [
        'https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919796/lfjniow6tdxjg1xulxsr.jpg',
        'https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919796/jlqv2re05m8ajssa98pa.jpg',
        'https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919796/i4ozqtgqrhusfymdozpr.jpg',
      ],
      'imageCount': 3,
      'authorId': 'author_mock',
      'createdAt': Timestamp.fromDate(now.subtract(Duration(days: chapterCount - i))),
      'updatedAt': Timestamp.fromDate(now),
    });
  }

  print('Seeded $chapterCount mock chapters for $comicId ✅');
}

Future<void> seedMockComicsWithChapters() async {
  await seedMockComics();
  await seedMockChapters('comic_mock_naruto');
  await seedMockChapters('comic_mock_one_piece');
  await seedMockChapters('comic_mock_jujutsu');
  await seedMockChapters('comic_mock_demon_slayer');
}

Future<void> seedChapter() async {
  final urls = [
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919796/lfjniow6tdxjg1xulxsr.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919796/jlqv2re05m8ajssa98pa.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919796/i4ozqtgqrhusfymdozpr.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919796/ju0yzdzsfrzzcklrtrts.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919797/x5nidymb60njkmxfj5re.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919801/begnu2oikgamesinsoyd.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919797/iy7ykdqygq0xfuwv49cp.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919797/eary9qanaau1u1fzgkdm.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919797/zx1n9zadqsqai8kgyrxf.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919797/plnwkk04olzyy7vjfvcw.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919801/mtw4jezjpjdaysboicxn.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919797/v1iyijmhej5sy32mqnpc.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919803/wjcflxyydaavsxgfkunj.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919797/kjc1w7szjb5sstromaw0.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919797/pyubarvajmbu5n2sbko8.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919797/n5tvqkr2ilzikgln80ft.jpg",
    "https://res.cloudinary.com/dtzkf4maf/image/upload/v1773919797/ao5jhacffnlcottea0zj.jpg"
  ];

  final comicId = 'JB93dT7vtyxvQIgTQsmo';

  for (int i = 1; i <= 10; i++) {
    await FirebaseFirestore.instance
        .collection('comics')
        .doc(comicId)
        .collection('chapters')
        .doc('chapter_$i')
        .set({
      'title': 'Chương $i',
      'number': i,
      'approvalStatus': 'approved',
      'coin': i <= 2 ? 0 : 10,
      'isFree': i <= 2,
      'imageUrls': urls,
      'imageCount': urls.length,
      'authorId': null,

      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  print("DONE ✅");
}