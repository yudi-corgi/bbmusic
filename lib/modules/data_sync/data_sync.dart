import 'dart:convert';

import 'package:bbmusic/constants/cache_key.dart';
import 'package:bbmusic/database/database.dart';
import 'package:bbmusic/database/uuid.dart';
import 'package:bbmusic/modules/setting/music_order_origin/model.dart';
import 'package:bbmusic/modules/user_music_order/github/constants.dart';
import 'package:bbmusic/modules/user_music_order/github/github.dart';
import 'package:bbmusic/modules/user_music_order/local/constants.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:bbmusic/utils/logs.dart';
import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String localMusicOrderCacheKey = 'umo_local'; // 本地歌单列表缓存键

// 将之前存储在本地缓存中的数据同步到数据库中
Future<void> autoSyncLocalDataToDatabase() async {
  try {
    final localStorage = await SharedPreferences.getInstance();
    // 数据库地址
    // final dbPath = await getApplicationSupportDirectory();
    // 是否已经同步过
    final isSync = localStorage.getBool(CacheKey.isSyncDB) ?? false;

    if (!isSync) {
      // 播放列表
      final playerList = localStorage.getStringList(CacheKey.playerList) ?? [];
      // 搜索历史
      final searchHistory =
          localStorage.getStringList(CacheKey.searchHistory) ?? [];
      // 歌单广场地址
      final openMusicOrderUrls =
          localStorage.getStringList(CacheKey.openMusicOrderUrls) ?? [];
      // 云端歌单列表
      final cloudMusicOrderStr =
          localStorage.getString(CacheKey.cloudMusicOrderSetting) ?? "[]";
      final cloudMusicOrder = jsonDecode(cloudMusicOrderStr) as List<dynamic>;
      // 本地歌单列表
      final localMusicOrderStr =
          localStorage.getString(localMusicOrderCacheKey) ?? "[]";
      final localMusicOrder = jsonDecode(localMusicOrderStr) as List<dynamic>;

      await dataSyncDB(
        playerList: playerList.map(
          (p) {
            final d = jsonDecode(p) as Map<String, dynamic>;
            return MusicItem.fromJson(d);
          },
        ).toList(),
        searchHistory: searchHistory,
        openMusicOrderUrls: openMusicOrderUrls,
        cloudMusicOrder: cloudMusicOrder.map((p) {
          final d = p as Map<String, dynamic>;
          return OriginSettingItem.fromJson(d);
        }).toList(),
        localMusicOrder: localMusicOrder.map((p) {
          final d = p as Map<String, dynamic>;
          return MusicOrderItem.fromJson(d);
        }).toList(),
        isReplace: true,
      );

      await localStorage.setBool(CacheKey.isSyncDB, true);
      logs.i('同步数据成功');
    }

    // 将本地缓存中的数据删除
    for (var key in [
      CacheKey.playerList,
      CacheKey.searchHistory,
      CacheKey.openMusicOrderUrls,
      CacheKey.cloudMusicOrderSetting,
      localMusicOrderCacheKey
    ]) {
      await localStorage.remove(key);
    }
  } catch (e) {
    logs.e("同步数据失败", error: e);
  }
}

Future<void> dataSyncDB({
  // 播放列表
  required List<MusicItem> playerList,
  // 搜索历史
  required List<String> searchHistory,
  // 歌单广场地址
  required List<String> openMusicOrderUrls,
  // 云端歌单列表
  required List<OriginSettingItem> cloudMusicOrder,
  // 本地歌单列表
  required List<MusicOrderItem> localMusicOrder,
  // 是否覆盖
  bool? isReplace = false,
}) async {
  final db = AppDatabase.instance;

  await db.transaction(() async {
    // 同步播放列表到数据库
    if (playerList.isNotEmpty) {
      if (isReplace == true) {
        await db.managers.playerListEntity.delete();
      }
      for (var data in playerList) {
        await db.managers.playerListEntity.create(
          (o) {
            return o(
              id: data.id,
              cover: Value(data.cover ?? ''),
              name: data.name,
              duration: data.duration,
              author: Value(data.author ?? ''),
              origin: data.origin.value,
            );
          },
          mode: InsertMode.replace,
        );
      }
    }

    // 同步搜索历史到数据库
    if (searchHistory.isNotEmpty) {
      if (isReplace == true) {
        await db.managers.searchHistoryEntity.delete();
      }
      for (var p in searchHistory) {
        await db.managers.searchHistoryEntity.create(
          (o) {
            return o(
              name: p,
            );
          },
          mode: InsertMode.replace,
        );
      }
    }

    // 同步歌单广场地址到数据库
    if (openMusicOrderUrls.isNotEmpty) {
      if (isReplace == true) {
        await db.managers.openMusicOrderUrlEntity.delete();
      }
      for (var p in openMusicOrderUrls) {
        await db.managers.openMusicOrderUrlEntity.create(
          (o) {
            return o(
              id: generateUUID(),
              url: p,
            );
          },
          mode: InsertMode.insertOrIgnore,
        );
      }
    }

    // 同步云端歌单列表到数据库
    // 「本地」由 MusicOrderOriginSettingModel.load() 在内存中插入，不落库
    final cloudList = cloudMusicOrder
        .where((p) => p.name != LocalOriginConst.name)
        .toList();
    if (cloudList.isNotEmpty) {
      if (isReplace == true) {
        await db.managers.cloudMusicOrderEntity.delete();
      }
      // 已有存储位置的身份键，用来跳过重复的（必须在上面的清空之后查询）
      final existing = await db.managers.cloudMusicOrderEntity.get();
      final keys = existing
          .map((e) => _originKey(e.origin, jsonDecode(e.config)))
          .toSet();
      for (var p in cloudList) {

        // 若已包含，则跳过
        if (!keys.add(_originKey(p.name, p.config))) continue;

        // 创建云端歌单
        await db.managers.cloudMusicOrderEntity.create(
          (o) {
            return o(
              id: generateUUID(),
              origin: p.name,
              subName: p.subName ?? '',
              config: jsonEncode(p.config),
            );
          },
          mode: InsertMode.replace,
        );
      }
    }

    // 同步本地歌单列表到数据库
    if (localMusicOrder.isNotEmpty) {
      if (isReplace == true) {
        await db.managers.localMusicOrderEntity.delete();
        await db.managers.localMusicListEntity.delete();
      }
      for (var data in localMusicOrder) {
        
        // 同名歌单：歌曲合并进已有的歌单，否则新建
        final sameName = await db.managers.localMusicOrderEntity.filter((f) => f.name.equals(data.name)).get();

        final String orderId;
        if (sameName.isNotEmpty) {
          // 获取同名歌单 ID
          orderId = sameName.first.id;
        } else {
          // 不存在则新建
          final info = await db.managers.localMusicOrderEntity.createReturning((o) {
            return o(
              id: generateUUID(),
              name: data.name,
              desc: Value(data.desc),
              cover: Value(data.cover),
              author: Value(data.author),
            );
          });
          orderId = info.id;
        }

        // 关联歌曲与歌单
        for (var m in data.musicList) {
          await db.managers.localMusicListEntity.create(
            (o) {
              return o(
                id: generateUUID(),
                orderId: orderId,
                musicId: m.id,
                name: m.name,
                duration: m.duration,
                cover: Value(m.cover),
                author: Value(m.author),
                origin: m.origin.value,
              );
            },
            mode: InsertMode.insertOrIgnore,
          );
        }
      }
    }
  });
}

// 根据歌单配置组装唯一键，用于判重
String _originKey(String origin, Map<String, dynamic> config) {
  
  // GitHub 源
  if (origin == GithubOriginConst.name) {
    // 仓库地址
    final repoUrl = '${config[GithubOriginConst.configFieldRepoUrl] ?? ''}';
    final repo = RepoInfo.format(repoUrl);
    return [
      origin,
      // 仓库地址规范成 owner/repo，GitHub 的用户名和仓库名不区分大小写
      repo == null ? repoUrl.trim() : '${repo.owner}/${repo.repo}'.toLowerCase(),
      '${config[GithubOriginConst.configFieldBranch] ?? ''}'.trim(),
      '${config[GithubOriginConst.configFieldFilepath] ?? ''}'.trim(),
    ].join('|');
  }

  // 其他类型，没有专门的规则，用完整配置比较
  return '$origin|${jsonEncode(config)}';
}
