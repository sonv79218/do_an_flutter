import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

final firestore = FirebaseFirestore.instance;
final random = Random();

/// =======================
/// 🖼️ IMAGE POOL
/// =======================
final imagePool = [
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

String getRandomImage() {
  return imagePool[random.nextInt(imagePool.length)];
}

List<String> getRandomImages(int count) {
  final shuffled = List.of(imagePool)..shuffle();
  return shuffled.take(count).toList();
}

/// =======================
/// 🔍 KEYWORDS
/// =======================
List<String> buildKeywords({
  required String title,
  required List<String> genres,
  required List<String> tags,
}) {
  final keywords = <String>{};
  final t = title.toLowerCase();

  keywords.add(t);
  keywords.add(t.replaceAll(' ', ''));

  for (final w in t.split(' ')) {
    if (w.isNotEmpty) keywords.add(w);
  }

  keywords.addAll(genres);
  keywords.addAll(tags);

  return keywords.toList();
}

/// =======================
/// 📚 BASE DATA (REALISTIC)
/// =======================
final baseComics = [
  {
    'title': 'Shadow Cultivation',
    'genres': ['action', 'fantasy'],
    'tags': ['cultivation', 'system', 'dark']
  },
  {
    'title': 'My School Life',
    'genres': ['romance', 'school'],
    'tags': ['slice-of-life', 'comedy']
  },
  {
    'title': 'Dragon King Return',
    'genres': ['action', 'adventure'],
    'tags': ['revenge', 'overpowered']
  },
  {
    'title': 'Demon Slayer Legacy',
    'genres': ['action', 'drama'],
    'tags': ['demon', 'sword']
  },
  {
    'title': 'Magic Academy',
    'genres': ['fantasy', 'school'],
    'tags': ['magic', 'isekai']
  },
];

/// =======================
/// 🚀 SEED COMICS
/// =======================
Future<void> seedComics({int total = 100}) async {
  final now = DateTime.now();

  WriteBatch batch = firestore.batch();
  int count = 0;

  for (int i = 1; i <= total; i++) {
    final base = baseComics[random.nextInt(baseComics.length)];

    final title = "${base['title']} ${random.nextInt(999)}";

    final genres = List<String>.from(base['genres'] as List);
    final tags = List<String>.from(base['tags'] as List);

    final isOngoing = random.nextBool();

    final totalChapters = isOngoing
        ? random.nextInt(200) + 50
        : random.nextInt(300) + 100;

    final view = random.nextInt(1000000) + (isOngoing ? 200000 : 500000);
    final like = (view * (0.05 + random.nextDouble() * 0.1)).toInt();

    final keywords = buildKeywords(
      title: title,
      genres: genres,
      tags: tags,
    );

    final docRef = firestore.collection('comics').doc('comic_$i');

    batch.set(docRef, {
      'title': title,
      'slug': title.toLowerCase().replaceAll(' ', '-'),
      'description': 'A popular ${genres.join(", ")} story about ${tags.join(", ")}.',

      'author': 'Author ${random.nextInt(50)}',
      'authorId': 'author_${random.nextInt(50)}',
      'artist': 'Artist ${random.nextInt(50)}',

      'status': isOngoing ? 'ongoing' : 'completed',
      'approvalStatus': 'approved',

      'genres': genres,
      'tags': tags,
      'titleKeywords': keywords,

      'isFree': random.nextBool(),

      /// ✅ COVER RANDOM TỪ MẢNG
      'coverUrl': getRandomImage(),

      'totalChapters': totalChapters,
      'viewCount': view,
      'likeCount': like,

      'followCount': (view * 0.2).toInt(),
      'commentCount': random.nextInt(5000),

      'createdAt': Timestamp.fromDate(
        now.subtract(Duration(days: random.nextInt(1000))),
      ),
      'updatedAt': Timestamp.fromDate(now),
    });

    count++;

    if (count == 500) {
      await batch.commit();
      batch = firestore.batch();
      count = 0;
    }
  }

  if (count > 0) await batch.commit();

  print('✅ Seeded comics');
}

/// =======================
/// 📖 SEED CHAPTERS
/// =======================
Future<void> seedChapters(int totalComics) async {
  for (int i = 1; i <= totalComics; i++) {
    final comicId = 'comic_$i';

    final chapterCount = random.nextInt(10) + 5;

    WriteBatch batch = firestore.batch();
    int count = 0;

    for (int j = 1; j <= chapterCount; j++) {
      final docRef = firestore
          .collection('comics')
          .doc(comicId)
          .collection('chapters')
          .doc('chapter_$j');

      final imageCount = random.nextInt(5) + 3;

      batch.set(docRef, {
        'title': 'Chương $j',
        'number': j,
        'approvalStatus': 'approved',

        'coin': j <= 5 ? 0 : 10,
        'isFree': j <= 5,

        /// ✅ IMAGE RANDOM TỪ MẢNG
        'imageUrls': getRandomImages(imageCount),
        'imageCount': imageCount,

        'viewCount': random.nextInt(50000),

        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      count++;

      if (count == 500) {
        await batch.commit();
        batch = firestore.batch();
        count = 0;
      }
    }

    if (count > 0) await batch.commit();

    print('📚 Comic $i done');
  }

  print('✅ Done chapters');
}

/// =======================
/// 🎯 RUN ALL
/// =======================
Future<void> seedAll() async {
  await seedComics(total: 100);
  await seedChapters(100);
}