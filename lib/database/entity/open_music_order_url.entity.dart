import 'package:drift/drift.dart';

// 歌单广场源
@TableIndex(name: 'uk_open_music_order_url', columns: {#url}, unique: true)
class OpenMusicOrderUrlEntity extends Table {
  @override
  String get tableName => 'open_music_order_url';

  TextColumn get id => text()();
  // 歌单广场源 URL
  TextColumn get url => text()();
  // 创建时间
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
