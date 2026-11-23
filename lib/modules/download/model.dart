import 'dart:async';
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
  // 下载列表：等待中、下载中、失败的任务；下载完成后移出
  final List<DownloadTask> tasks = [];
  // 同时下载的数量
  int parallelCount = 3;

  // 添加到下载列表
  Future<void> download(List<MusicItem> musics) async {
    for (final music in musics) {
      // 已经在下载列表里：不重复添加
      if (tasks.any((t) => t.music.id == music.id)) {
        BotToast.showText(text: '「${music.name}」已在下载列表中');
        continue;
      }
      String? savePath;
      if (!Platform.isAndroid) {
        // 桌面端：加入列表前先让用户选好保存位置，取消就不下载
        savePath = await FilePicker.platform.saveFile(
          dialogTitle: '保存音乐',
          fileName: _fileName(music),
          allowedExtensions: ['m4a'],
          type: FileType.custom,
        );
        if (savePath == null) continue;
      }
      tasks.add(DownloadTask(music, savePath: savePath));
      BotToast.showText(text: '「${music.name}」已加入下载列表');
    }
    _schedule();
  }

  // 取消或移除：等待中、失败的直接移除；下载中的中断请求（Dio 会删掉写了一半的文件）
  void cancel(DownloadTask task) {
    task.cancelToken.cancel();
    tasks.remove(task);
    _schedule();
  }

  // 重试失败的任务：重新排队
  void retry(DownloadTask task) {
    task.status = DownloadStatus.waiting;
    _schedule();
  }

  // 调度：同时下载的数量没满时，按顺序启动等待中的任务
  void _schedule() {
    var running = tasks.where((t) => t.status == DownloadStatus.downloading).length;
    // 遍历副本：_run 结束时会修改 tasks
    for (final task in tasks.toList()) {
      if (running >= parallelCount) break;
      if (task.status != DownloadStatus.waiting) continue;
      task.status = DownloadStatus.downloading;
      task.reset();
      running++;
      // 不等待：几个任务并行执行，各自结束时再调度下一个
      unawaited(_run(task));
    }
    notifyListeners();
  }

  // 执行一个任务：有缓存就复制，没有就从网络下载
  Future<void> _run(DownloadTask task) async {
    final music = task.music;
    try {
      task.savePath ??= await _androidSavePath(music);
      final cached = await audioCacheManage.getFileFromCache(music2cacheKey(music));
      if (cached != null) {
        if (task.cancelToken.isCancelled) return;
        await cached.file.copy(task.savePath!);
      } else {
        final m = await service.getMusicUrl(music.id);
        await _dio.download(
          m.url,
          task.savePath!,
          options: Options(headers: m.headers),
          cancelToken: task.cancelToken,
          onReceiveProgress: (received, total) {
            task.updateProgress(received, total);
            notifyListeners();
          },
        );
      }
      tasks.remove(task);
      BotToast.showText(text: '下载完成：${task.savePath}');
    } catch (e) {
      // 用户取消的：任务已经在 cancel 里移除了
      if (task.cancelToken.isCancelled) return;
      task.status = DownloadStatus.fail;
      logs.e('下载失败：${music.name}', error: e);
      BotToast.showText(text: '「${music.name}」下载失败');
    } finally {
      _schedule();
    }
  }

  // Android：保存到「下载/哔哔音乐」，同名时加序号
  Future<String> _androidSavePath(MusicItem music) async {
    // 判断是否授权
    var status = await Permission.manageExternalStorage.status;
    if (!status.isGranted) {
      var per = await Permission.manageExternalStorage.request();
      if (!per.isGranted) {
        throw '未授权';
      }
    }
    final dir = (await getDownloadDir())!;
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    // 其他任务已经占用的路径也要避开：它们可能还没开始写文件
    final taken = tasks.map((t) => t.savePath).whereType<String>().toSet();
    return _uniquePath(dir.path, _fileName(music), taken);
  }
}

Future<Directory?> getDownloadDir() async {
  if (Platform.isAndroid) {
    return Directory('/storage/emulated/0/Download/哔哔音乐');
  }
  return await getDownloadsDirectory();
}

// 文件名：B 站的音频是 MP4 容器里的 AAC，扩展名用 m4a
String _fileName(MusicItem music) => '${_safeFileName(music.name)}.m4a';

// 把文件名里的非法字符换成「_」：Windows 和 Android 都不允许 \ / : * ? " < > | 和控制字符；
// 再去掉首尾空白和末尾的点（Windows 不允许文件名以点结尾）
String _safeFileName(String name) {
  final s = name
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_')
      .trim()
      .replaceAll(RegExp(r'\.+$'), '');
  return s.isEmpty ? 'music' : s;
}

// 文件已存在、或被其他任务占用时加序号：歌名 (1).m4a、歌名 (2).m4a……不覆盖已有文件
String _uniquePath(String dir, String name, Set<String> taken) {
  final base = path.basenameWithoutExtension(name);
  final ext = path.extension(name); // 含点，如 .m4a
  var p = path.join(dir, name);
  for (var i = 1; taken.contains(p) || File(p).existsSync(); i++) {
    p = path.join(dir, '$base($i)$ext');
  }
  return p;
}