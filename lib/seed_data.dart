import 'package:cloud_firestore/cloud_firestore.dart';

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
  for (int i = 1; i <= 10; i++)
  await FirebaseFirestore.instance
      .collection('comics')
      .doc(comicId)
      .collection('chapters')
      .doc('chapter_$i')
      .set({
    'title': 'Chapter_$i',
    'number': i,
    'coin':  i <= 2 ? 0 : 10,
    'isFree': i <= 2,
    'imageUrls': urls,
    'imageCount': urls.length,
    'createdAt': FieldValue.serverTimestamp(),
  });


  print("DONE ✅");
}