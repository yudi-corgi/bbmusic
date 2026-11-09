import 'package:bbmusic/database/database.dart';
import 'package:bbmusic/database/uuid.dart';

const defaultUrls = [
  'https://lvyueyang.github.io/bb-music-order-open/list.json'
];

Future<List<String>> getMusicOrderUrl() async {
  final db = AppDatabase.instance;
  final res = await db.managers.openMusicOrderUrlEntity.get();
  if (res.isEmpty) {
    // 数据库中还没有订阅地址：先写入默认地址，之后的增删都以数据库为准
    for (final url in defaultUrls) {
      await db.managers.openMusicOrderUrlEntity.create(
        (o) => o(id: generateUUID(), url: url),
      );
    }
    // 返回可修改的新列表，defaultUrls 是 const，不能直接返回
    return [...defaultUrls];
  }
  return res.map((e) => e.url).toList();
}
