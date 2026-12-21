import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:bbmusic/components/dialog/confirm_dialog.dart';
import 'package:bbmusic/constants/cache_key.dart';
import 'package:bbmusic/database/database.dart';
import 'package:bbmusic/modules/data_sync/data_sync.dart';
import 'package:bbmusic/modules/download/model.dart';
import 'package:bbmusic/modules/open_music_order/model.dart';
import 'package:bbmusic/modules/open_music_order/utils.dart';
import 'package:bbmusic/modules/player/model.dart';
import 'package:bbmusic/modules/player/source.dart';
import 'package:bbmusic/modules/search/search.dart';
import 'package:bbmusic/modules/setting/export_dialog.dart';
import 'package:bbmusic/modules/setting/music_order_origin/model.dart';
import 'package:bbmusic/modules/user_music_order/local/constants.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:bbmusic/utils/export_crypto.dart';
import 'package:bbmusic/utils/logs.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart' show OrderingTerm, RowIdExtension;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalDataManage {
  final db = AppDatabase.instance;

  @Deprecated('旧版导出用的取数方法，已被 getDataForDB 取代')
  Future<Map<String, dynamic>> getData(BuildContext context) async {
    final player = Provider.of<PlayerModel>(context, listen: false);
    final orderOrigin =
        Provider.of<MusicOrderOriginSettingModel>(context, listen: false);
    var data = <String, dynamic>{};
    // 播放列表
    data[CacheKey.playerList] = player.playerList;
    // 搜索历史
    data[CacheKey.searchHistory] = await getSearchHistoryData();
    // 广场源
    data[CacheKey.openMusicOrderUrls] = await getMusicOrderUrl();
    // 云端歌单源
    data[CacheKey.cloudMusicOrderSetting] = orderOrigin.list
        .where((t) => t.name != LocalOriginConst.name)
        .map((l) => l.toJson())
        .toList();
    // 本地歌单
    if (orderOrigin.userMusicOrderList.isNotEmpty) {
      data[CacheKey.localMusicOrderList] = orderOrigin.userMusicOrderList
          .firstWhere((t) => t.id == LocalOriginConst.name)
          .list;
    } else {
      data[CacheKey.localMusicOrderList] = [];
    }
    return data;
  }

  Future<Map<String, dynamic>> getDataForDB() async {
    var data = <String, List<dynamic>>{};
    // 播放列表
    final playerList = await (db.select(db.playerListEntity)..orderBy([(t) => OrderingTerm.asc(t.rowId)])).get();
    data[CacheKey.playerList] = playerList;
    // 搜索历史
    final searchHistory = await db.managers.searchHistoryEntity.get();
    data[CacheKey.searchHistory] = searchHistory.map((m) => m.name).toList();
    // 广场源
    final openMusicOrderUrls = await db.managers.openMusicOrderUrlEntity.get();
    data[CacheKey.openMusicOrderUrls] =
        openMusicOrderUrls.map((m) => m.url).toList();
    // 云端歌单
    final cloudMusicOrderList = await db.managers.cloudMusicOrderEntity.get();
    data[CacheKey.cloudMusicOrderSetting] = cloudMusicOrderList.map((o) {
      return {
        'id': o.id,
        'name': o.origin,
        'sub_name': o.subName,
        'config': jsonDecode(o.config ?? '{}'),
      };
    }).toList();

    // 本地歌单
    final localMusicOrderList = await db.managers.localMusicOrderEntity.get();
    final localMusicList = await (db.select(db.localMusicListEntity)
      ..orderBy([(t) => OrderingTerm.asc(t.rowId)]))
    .get();
    data[CacheKey.localMusicOrderList] = localMusicOrderList.map((o) {
      return {
        'id': o.id,
        'name': o.name,
        'desc': o.desc,
        'cover': o.cover,
        'author': o.author,
        'musicList': localMusicList.where((m) => m.orderId == o.id).map(
          (m) {
            return {
              'id': m.musicId,
              "orderId": m.orderId,
              "dbId": m.id,
              'name': m.name,
              'cover': m.cover,
              'author': m.author,
              'duration': m.duration,
              'origin': m.origin,
            };
          },
        ).toList(),
      };
    }).toList();

    return data;
  }

  export(BuildContext context) async {

    // 导出弹窗提示
    final options = await showExportDialog(context);
    if (options == null) return;

    // 只保留用户选中的数据项；导入时文件里没有的项会跳过
    final data = await getDataForDB();
    data.removeWhere((key, _) => !options.keys.contains(key));
    final String jsonStr;

    // 导出包含云端歌单配置，则加密文件
    if (options.keys.contains(CacheKey.cloudMusicOrderSetting)) {
      final plainText = jsonEncode(data);
      final cancel = BotToast.showLoading();
      try {
        final encrypted = await Isolate.run(
          () => encryptWithPassword(plainText, options.password)
        );
        jsonStr = jsonEncode(encrypted);
      } finally {
        cancel();
      }
    } else {
      // 不含云端歌单配置：文件里没有 Token，明文导出，可以直接分享
      jsonStr = jsonEncode(data);
    }

    // 权限判断
    if (Platform.isAndroid) {
      var status = await Permission.manageExternalStorage.status;
      if (!status.isGranted) {
        var per = await Permission.manageExternalStorage.request();
        if (!per.isGranted) {
          throw '未授权';
        }
      }
    }
    // 写入文件
    String now = (DateTime.timestamp().millisecondsSinceEpoch ~/ 1000).toString();

    if (Platform.isMacOS || Platform.isWindows || Platform.isLinux) {
      String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: '导出配置',
        fileName: 'export_$now.json',
        allowedExtensions: ['json'],
        type: FileType.custom,
      );

      if (outputFile == null) {
        return;
      }

      File file = File(outputFile);
      await file.writeAsString(jsonStr);
      BotToast.showText(text: '已导出到文件 $outputFile');
    } else {
      final downloadDir = await getDownloadDir();
      String filePath = path.join(downloadDir!.path, "export_$now.json");
      File file = File(filePath);
      await file.writeAsString(jsonStr);
      BotToast.showText(text: '已导出到文件 $filePath');
    }
  }

  @Deprecated('旧版导入方法，数据写入 SharedPreferences，已被 import 取代')
  importLocal(BuildContext context) async {
    final localStorage = await SharedPreferences.getInstance();

    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ["json"],
    );

    if (result != null) {
      // 获取文件内容
      File file = File(result.files.single.path!);
      String content = await file.readAsString();
      if (content.isEmpty) {
        return;
      }
      // json 转 map
      Map<String, dynamic> data = jsonDecode(content);
      final playerList = data[CacheKey.playerList];
      // 播放列表
      if (playerList is List && playerList.isNotEmpty) {
        await localStorage.setStringList(
          CacheKey.playerList,
          playerList.map((p) => jsonEncode(p)).toList(),
        );
      }
      // 搜索历史
      final searchHistory = data[CacheKey.searchHistory];
      if (searchHistory is List && searchHistory.isNotEmpty) {
        localStorage.setStringList(
          CacheKey.searchHistory,
          searchHistory.map((e) => e.toString()).toList(),
        );
      }
      // 广场源
      final openMusicOrderUrls = data[CacheKey.openMusicOrderUrls];
      if (openMusicOrderUrls is List && openMusicOrderUrls.isNotEmpty) {
        localStorage.setStringList(
          CacheKey.openMusicOrderUrls,
          openMusicOrderUrls.map((e) => e.toString()).toList(),
        );
      }
      // 云端歌单源
      final cloudList = data[CacheKey.cloudMusicOrderSetting];
      if (cloudList is List && cloudList.isNotEmpty) {
        localStorage.setString(
          CacheKey.cloudMusicOrderSetting,
          jsonEncode(cloudList),
        );
      }
      // 本地歌单
      final localList = data[CacheKey.localMusicOrderList];
      if (localList is List && localList.isNotEmpty) {
        localStorage.setString('umo_local', jsonEncode(localList));
      }

      BotToast.showText(text: "导入成功");
    }
  }

  // 导入
  import(BuildContext context) async {

    // 在第一个 await 之前取出 Model，之后就不需要再用 context
    final player = Provider.of<PlayerModel>(context, listen: false);
    final originModel = Provider.of<MusicOrderOriginSettingModel>(context, listen: false);
    final openModel = Provider.of<OpenMusicOrderModel>(context, listen: false);

    // 导入 json 文件
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ["json"],
    );
    if (result == null) return;

    try {
      // 获取文件内容
      File file = File(result.files.single.path!);
      String content = await file.readAsString();
      if (content.isEmpty) {
        return;
      }
      // json 转 map
      Map<String, dynamic> data = jsonDecode(content);

      // 加密的导出文件：先输入密码解密，还原出原始数据
      if (data['encrypted'] == true) {

        if (!context.mounted) return;
        final password = await showImportPasswordDialog(context);
        if (password == null) return;

        final cancel = BotToast.showLoading();
        try {
          final encrypted = data;
          final plainText = await Isolate.run(
            () => decryptWithPassword(encrypted, password),
          );
          data = jsonDecode(plainText);
        } on SecretBoxAuthenticationError {
          BotToast.showText(text: '密码错误');
          return;
        } finally {
          cancel();
        }
      }

      // 局部函数，用于提取数据后转为列表
      List<dynamic> listOf(String key) => (data[key] as List<dynamic>?) ?? [];

      await dataSyncDB(
        // 播放列表
        playerList: listOf(CacheKey.playerList).map((p) => MusicItem.fromJson(p)).toList(), 
        // 搜索历史
        searchHistory: listOf(CacheKey.searchHistory).map((p) => p.toString()).toList(), 
        // 歌单广场地址
        openMusicOrderUrls: listOf(CacheKey.openMusicOrderUrls).map((p) => p.toString()).toList(), 
        // 云端歌单列表
        cloudMusicOrder: listOf(CacheKey.cloudMusicOrderSetting).map((p) => OriginSettingItem.fromJson(p)).toList(), 
        // 本地歌单列表
        localMusicOrder: listOf(CacheKey.localMusicOrderList).map((p) => MusicOrderItem.fromJson(p)).toList(),
      );

      // 只刷新文件里有的项；搜索历史每次打开搜索页时从数据库读取，不需要刷新
      if (data.containsKey(CacheKey.playerList)) {
        await player.reloadPlayerList();
      }
      if (data.containsKey(CacheKey.cloudMusicOrderSetting) ||
          data.containsKey(CacheKey.localMusicOrderList)) {
        await originModel.reload();
      }
      if (data.containsKey(CacheKey.openMusicOrderUrls)) {
        openModel.reload();
      }

      BotToast.showText(text: "导入成功");
    } catch (e) {
      BotToast.showText(text: "导入失败");
      logs.e('导入失败', error: e);
    }
  }

  // 清除所有数据，恢复到初始状态
  clearAll(BuildContext context) async {
    // 在第一个 await 之前取出 Model，之后就不需要再用 context
    final player = Provider.of<PlayerModel>(context, listen: false);
    final originModel = Provider.of<MusicOrderOriginSettingModel>(context, listen: false);
    final openModel = Provider.of<OpenMusicOrderModel>(context, listen: false);

    final confirmed = await showConfirmDialog(
      context,
      title: '清除所有数据',
      content: '将删除本机的播放列表、搜索历史、广场订阅、云端歌单配置、本地歌单，'
          '以及图片和音频缓存，且无法恢复。\n'
          'GitHub 仓库中的歌单不受影响。建议先导出数据备份。',
      confirmText: '清除',
      destructive: true,
    );
    if (!confirmed) return;

    try {
      // 重置播放器：停止播放并清空当前歌曲
      await player.reset();

      // 事务操作，删除数据表数据
      await db.transaction(() async {
        await db.managers.playerListEntity.delete();
        await db.managers.searchHistoryEntity.delete();
        await db.managers.openMusicOrderUrlEntity.delete();
        await db.managers.cloudMusicOrderEntity.delete();
        await db.managers.localMusicListEntity.delete();
        await db.managers.localMusicOrderEntity.delete();
      });

      // 本地缓存清除并通知各个页面重新读取数据
      await player.reloadPlayerList();
      await originModel.reload();
      openModel.reload();
    } catch (e) {
      BotToast.showText(text: '清除失败');
      logs.e('清除所有数据失败', error: e);
      return;
    }

    // 数据已经清除，缓存清理失败不影响结果，只是提示不同
    try {
      await clearCache();
      BotToast.showText(text: '已清除所有数据');
    } catch (e) {
      BotToast.showText(text: '数据已清除，部分缓存正在使用，未能清理');
      logs.e('缓存清理失败', error: e);
    }

  }

  // 清理缓存
  Future<void> clearCache() async {
    PaintingBinding.instance.imageCache.clear(); // 清理图片（解码后 Dart 内存）
    // emptyCache 只清掉了缓存记录：flutter_cache_manager 3.4.0 删除文件时只用了文件名、没拼缓存目录
    // （cache_store.dart:185），找不到文件就跳过，文件本身一直留在磁盘上。所以清掉记录后再自己删除文件
    await DefaultCacheManager().emptyCache();    // 图片（CachedNetworkImage 的磁盘缓存）
    await audioCacheManage.emptyCache();         // 音频
    Object? error;
    for (final file in await _cacheFiles()) {
      try {
        await file.delete();
      } catch (e) {
        // 正在使用的文件（如正在播放的歌）删不掉，跳过，继续删其他的
        error = e;
      }
    }
    if (error != null) throw error;
  }

  // 缓存占用的空间（字节）。
  // 不用 CacheManager 自带的 getCacheSize：它只统计下载时记录的大小，歌曲是 putFile 存的，没有记录
  Future<int> cacheSize() async {
    var total = 0;
    for (final file in await _cacheFiles()) {
      total += await file.length();
    }
    return total;
  }

  // 删除缓存目录里没有记录的文件（孤儿文件）。
  // flutter_cache_manager 的自动清理只删了记录、没删文件。
  // 这些文件再也不会被读到，也不会再被删除，所以启动时补删一次
  Future<void> cleanOrphanCache() async {
    try {
      for (final manager in _cacheManagers) {
        final repo = manager.config.repo;
        // CacheManager 创建时已经打开过，这里再 open 只是等它读完索引，不会重复读取
        await repo.open();
        final names = (await repo.getAllObjects()).map((o) => o.relativePath).toSet();
        await repo.close();

        var count = 0;
        for (final file in await _filesIn(await _cacheDir(manager))) {
          if (names.contains(path.basename(file.path))) continue;
          // 刚写入的文件可能还没来得及写记录（先存文件、再写记录），跳过最近 10 分钟的
          final age = DateTime.now().difference(await file.lastModified());
          if (age < const Duration(minutes: 10)) continue;
          await file.delete();
          count++;
        }
        if (count > 0) {
          logs.i('删除了 ${manager.config.cacheKey} 里 $count 个没有记录的缓存文件');
        }
      }
    } catch (e) {
      // 文件被占用等原因删除失败，下次启动再试
      logs.e('清理孤儿缓存文件失败', error: e);
    }
  }

  // 两个缓存：封面（CachedNetworkImage）和歌曲
  List<CacheManager> get _cacheManagers => [DefaultCacheManager(), audioCacheManage];

  // 缓存目录：临时目录下，以 cacheKey 命名
  Future<Directory> _cacheDir(CacheManager manager) async {
    final temp = await getTemporaryDirectory();
    return Directory(path.join(temp.path, manager.config.cacheKey));
  }

  // 目录下的所有文件，目录不存在时为空
  Future<List<File>> _filesIn(Directory dir) async {
    if (!await dir.exists()) return [];
    return dir.list(recursive: true).where((f) => f is File).cast<File>().toList();
  }

  // 两个缓存目录里的所有文件
  Future<List<File>> _cacheFiles() async {
    return [
      for (final manager in _cacheManagers) ...await _filesIn(await _cacheDir(manager)),
    ];
  }

}
