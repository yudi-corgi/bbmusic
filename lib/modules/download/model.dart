import 'dart:io';

import 'package:bbmusic/modules/download/types.dart';
import 'package:bbmusic/modules/player/source.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:bbmusic/origin_sdk/service.dart';
import 'package:bbmusic/utils/http.dart';
import 'package:bbmusic/utils/logs.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:file_picker/file_picker.dart';

final _dio = createDio();

class DownloadModel extends ChangeNotifier {
  // 下载列表
  final List<DownloadItem> list = [];
  // 并行数量
  int parallelCount = 3;
  // 正在下载中的歌曲
  final Set<String> _downloading = {};

  // 添加下载任务
  void addDownloadTask(DownloadItem item) {
    list.add(item);
    notifyListeners();
  }

  // 下载
  void download(List<MusicItem> musics) async {
    for (var item in musics) {
      final key = music2cacheKey(item);
      // Set.add 返回 false 表示已经在里面：正在下载，不重复下载
      if (!_downloading.add(key)) {
        BotToast.showText(text: '「${item.name}」正在下载中');
        continue;
      }
      // B 站的音频是 MP4 容器里的 AAC，扩展名用 m4a
      final name = '${_safeFileName(item.name)}.m4a';
      String? resultPath;
      try {
        if (Platform.isAndroid) {
          resultPath = await _downloadForAndroid(item, name);
        } else {
          resultPath = await _downloadForDesktop(item, name);
        }
        // 桌面端取消保存时为 null，不提示
        if (resultPath != null) {
          BotToast.showText(text: '下载完成: $resultPath');
        }
      } catch (e) {
        BotToast.showText(text: '下载失败');
        logs.e('下载失败, $e');
      } finally {
        _downloading.remove(key);
      }
    }
  }
}

Future<Directory?> getDownloadDir() async {
  if (Platform.isAndroid) {
    return Directory('/storage/emulated/0/Download/哔哔音乐');
  }
  return await getDownloadsDirectory();
}

Future<String?> _downloadForDesktop(
  MusicItem music,
  String name,
) async {
  String? outputFile = await FilePicker.platform.saveFile(
    dialogTitle: '保存音乐',
    fileName: name,
    allowedExtensions: ['m4a'],
    type: FileType.custom,
  );

  if (outputFile == null) {
    return null;
  }
  final addr = outputFile;

  // 查询缓存文件
  final key = music2cacheKey(music);
  final cacheFile = await audioCacheManage.getFileFromCache(key);
  if (cacheFile?.file != null) {
    final file = cacheFile!.file;
    await file.copy(addr);
    return addr;
  }

  // 从网络下载
  BotToast.showText(text: '开始下载「${music.name}」');
  final m = await service.getMusicUrl(music.id);

  await _dio.download(
    m.url,
    addr,
    options: Options(headers: m.headers),
  );
  return addr;
}

Future<String> _downloadForAndroid(
  MusicItem music,
  String name,
) async {
  // 判断是否授权
  var status = await Permission.manageExternalStorage.status;
  if (!status.isGranted) {
    var per = await Permission.manageExternalStorage.request();
    if (!per.isGranted) {
      throw '未授权';
    }
  }

  // 获取目录下的文件列表
  final dir = await getDownloadDir();
  // 判断目录是否存在
  if (!dir!.existsSync()) {
    dir.createSync(recursive: true);
  }

  // 查询缓存文件
  final key = music2cacheKey(music);
  final cacheFile = await audioCacheManage.getFileFromCache(key);
  // 保存路径，同名文件已存在时加序号，不覆盖
  String savePath = _uniquePath(dir.path, name);
  if (cacheFile?.file != null) {
    // 文件保存
    await cacheFile!.file.copy(savePath);
  } else {
    // 没有缓存文件，从网络下载
    BotToast.showText(text: '开始下载「${music.name}」');
    final m = await service.getMusicUrl(music.id);
    await _dio.download(
      m.url,
      savePath,
      options: Options(headers: m.headers),
    );
  }

  return savePath;
}

// 把文件名里的非法字符换成「_」：Windows 和 Android 都不允许 \ / : * ? " < > | 和控制字符；
// 再去掉首尾空白和末尾的点（Windows 不允许文件名以点结尾）
String _safeFileName(String name) {
  final s = name
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_')
      .trim()
      .replaceAll(RegExp(r'\.+$'), '');
  return s.isEmpty ? 'music' : s;
}

// 文件已存在时加序号：歌名 (1).m4a、歌名 (2).m4a……不覆盖已有文件
String _uniquePath(String dir, String name) {
  final base = path.basenameWithoutExtension(name);
  final ext = path.extension(name); // 含点，如 .m4a
  var p = path.join(dir, name);
  for (var i = 1; File(p).existsSync(); i++) {
    p = path.join(dir, '$base ($i)$ext');
  }
  return p;
}