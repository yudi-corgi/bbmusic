import 'package:bbmusic/database/entity/cloud_music_order.entity.dart';
import 'package:bbmusic/database/entity/download_record.entity.dart';
import 'package:bbmusic/database/entity/local_music_list.entity.dart';
import 'package:bbmusic/database/entity/local_music_order.entity.dart';
import 'package:bbmusic/database/entity/open_music_order_url.entity.dart';
import 'package:bbmusic/database/entity/player_list.entity.dart';
import 'package:bbmusic/database/entity/search_history.entity.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

part 'database.g.dart';

@DriftDatabase(tables: [
  CloudMusicOrderEntity,
  LocalMusicOrderEntity,
  LocalMusicListEntity,
  OpenMusicOrderUrlEntity,
  PlayerListEntity,
  SearchHistoryEntity,
  DownloadRecordEntity,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase._([QueryExecutor? executor]) : super(executor ?? _openConnection());

  static final AppDatabase instance = AppDatabase._();

  @override
  int get schemaVersion => 3;

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'bbmusic_database',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    );
  }

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      // 全新安装：按当前的实体定义创建所有表和索引
      onCreate: (m) async {
        await m.createAll();
      },
      // 老用户升级：from 是数据库文件里的版本，to 是代码里的 schemaVersion
      onUpgrade: (m, from, to) async {
        await transaction(() async {
          if (from < 2) {
            // 旧版把「本地」也写进了云端歌单的表里，它应该只存在于内存中
            await customStatement(
              "DELETE FROM cloud_music_order WHERE origin = 'local'",
            );

            // 订阅地址去重后建唯一索引：每个 url 只保留最早插入的一条
            await customStatement(
              'DELETE FROM open_music_order_url WHERE rowid NOT IN '
              '(SELECT MIN(rowid) FROM open_music_order_url GROUP BY url)',
            );
            await m.create(ukOpenMusicOrderUrl);

            // 同一歌单内的重复歌曲去重后建联合唯一索引
            await customStatement(
              'DELETE FROM local_music_list WHERE rowid NOT IN '
              '(SELECT MIN(rowid) FROM local_music_list GROUP BY order_id, music_id)',
            );
            await m.create(ukLocalMusicListOrderMusic);
          }
          if (from < 3) {
            // 新增下载记录表
            await m.createTable(downloadRecordEntity);
          }
        });
      },
    );
  }

}
