import 'package:drift/drift.dart';

// 下载记录：下载完成的歌曲
class DownloadRecordEntity extends Table {
  @override
  String get tableName => 'download_record';

  // 自增主键：同一首歌可以下载多次（保存到不同位置），每次一条记录
  IntColumn get id => integer().autoIncrement()();
  // 歌曲 ID（B 站的 ID，播放时用）
  TextColumn get musicId => text()();
  // 歌曲名称
  TextColumn get name => text()();
  // 时长
  IntColumn get duration => integer()();
  // 歌曲封面
  TextColumn get cover => text().nullable()();
  // 歌手
  TextColumn get author => text().nullable()();
  // 歌曲来源
  TextColumn get origin => text()();
  // 保存路径
  TextColumn get path => text()();
  // 文件大小（字节）
  IntColumn get size => integer()();
  // 下载完成的时间
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}