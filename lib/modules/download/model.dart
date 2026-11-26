import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bbmusic/constants/cache_key.dart';
import 'package:bbmusic/modules/download/types.dart';
import 'package:bbmusic/modules/player/source.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:bbmusic/origin_sdk/service.dart';
import 'package:bbmusic/utils/http.dart';
import 'package:bbmusic/utils/logs.dart';
import 'package:bbmusic/database/database.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;

final _dio = createDio();

class DownloadModel extends ChangeNotifier {
  // 下载列表：等待中、下载中、已暂停、失败的任务；下载完成后移出。
  // 有变化就保存到本地，重新打开 App 后恢复为已暂停
  final List<DownloadTask> tasks = [];
  // 同时下载的数量
  int parallelCount = 3;
  // 桌面端的默认保存目录；为 null 时每次下载都询问保存位置
  String? saveDir;
  // 每秒刷新一次下载速度和界面，只在有任务正在下载时运行
  Timer? _ticker;
  // 已下载的记录，最新的在前
  final List<DownloadRecordEntityData> records = [];
  // 文件已经不在了（被外部删除、挪走）的记录 id。
  // 只存在内存里：点开详情时才检查
  final Set<int> missingFiles = {};
  final _db = AppDatabase.instance;

  // 启动时恢复上次没下完的任务：全部是已暂停，已下载的大小取临时文件的长度。
  // App 被关闭、被系统杀掉、崩溃时都没有可靠的回调，所以不在退出时处理，而是在启动时恢复
  Future<void> init() async {
    try {
      final localStorage = await SharedPreferences.getInstance();
      // 下载设置：放在恢复任务前面，恢复任务出错也不影响读设置
      parallelCount = localStorage.getInt(CacheKey.downloadParallelCount) ?? 3;
      saveDir = localStorage.getString(CacheKey.downloadSaveDir);
      final s = localStorage.getString(CacheKey.downloadTasks);

      if (s != null && s.isNotEmpty) {
        for (final json in jsonDecode(s) as List) {
          final task = DownloadTask.fromJson(json);
          final part = await _partFile(task.music);
          task.received = await part.exists() ? await part.length() : 0;
          tasks.add(task);
        }
        notifyListeners();
      }
      // 删掉没有对应任务的临时文件，比如取消任务时文件被占用、没删掉的
      await _cleanParts(tasks.map((t) => _partName(t.music)).toSet());
    } catch (e) {
      logs.e('恢复下载任务失败', error: e);
    }

    // 读取下载记录：按 id 倒序，最新下载的在前
    try {
      records.addAll(await (_db.select(_db.downloadRecordEntity)
            ..orderBy([(t) => OrderingTerm.desc(t.id)]))
          .get());
      notifyListeners();
    } catch (e) {
      logs.e('读取下载记录失败', error: e);
    }
  }

  // 一首歌的下载记录，没有下载过时为 null。一首歌只有一条记录
  DownloadRecordEntityData? _recordOf(MusicItem music) {
    return records.where((r) => r.musicId == music.id).firstOrNull;
  }

  // 下载完成：写入下载记录，放到「已下载」列表最前面。
  // 这首歌已有记录（原来的文件不在了才会重新下载）：删掉旧记录再插入新的，保证一首歌只有一条，
  // 新记录的 id 更大，重启后按 id 倒序排列时也在最前面。
  // 写记录失败只记日志：文件已经下载好了，不能因此把任务标成失败
  Future<void> _addRecord(DownloadTask task) async {
    final music = task.music;
    try {
      final size = await File(task.savePath!).length();
      // 事务：删除和插入要么都成功，要么都不生效，不会出现旧记录删了、新记录没插进去
      final record = await _db.transaction(() async {
        await (_db.delete(_db.downloadRecordEntity)
              ..where((t) => t.musicId.equals(music.id)))
            .go();
        return _db.into(_db.downloadRecordEntity).insertReturning(
              DownloadRecordEntityCompanion.insert(
                musicId: music.id,
                name: music.name,
                duration: music.duration,
                cover: Value(music.cover),
                author: Value(music.author),
                origin: music.origin.value,
                path: task.savePath!,
                size: size,
              ),
            );
      });
      records.removeWhere((r) => r.musicId == music.id);
      records.insert(0, record);
    } catch (e) {
      logs.e('写入下载记录失败：${music.name}', error: e);
    }
  }

  // 删除下载记录；deleteFile 为 true 时同时删除文件。
  // 文件删不掉（被其他程序占用、没有权限）的，保留它的记录，不然用户就找不到这个文件了。
  // 返回删除失败的数量
  Future<int> deleteRecords(
    List<DownloadRecordEntityData> list, {
    required bool deleteFile,
  }) async {
    final ids = <int>[];
    for (final record in list) {
      if (deleteFile) {
        try {
          final file = File(record.path);
          // 文件已经不在了（被外部删除、挪走）也算删除成功
          if (await file.exists()) await file.delete();
        } catch (e) {
          logs.e('删除文件失败：${record.path}', error: e);
          continue;
        }
      }
      ids.add(record.id);
    }
    if (ids.isNotEmpty) {
      await (_db.delete(_db.downloadRecordEntity)
            ..where((t) => t.id.isIn(ids)))
          .go();
      records.removeWhere((r) => ids.contains(r.id));
      missingFiles.removeAll(ids);
      notifyListeners();
    }
    return list.length - ids.length;
  }

  // 检查记录的文件是否还在，结果记到 missingFiles。
  // 结果有变化才刷新：文件不见了，或者用户又把文件放回去了
  Future<void> checkFile(DownloadRecordEntityData record) async {
    final exists = await File(record.path).exists();
    // Set 的 add / remove 返回是否真的改动了集合
    final changed = exists
        ? missingFiles.remove(record.id)
        : missingFiles.add(record.id);
    if (changed) notifyListeners();
  }

  // 保存任务列表。只在任务有增减、状态变化时保存，进度变化不保存
  Future<void> _save() async {
    final localStorage = await SharedPreferences.getInstance();
    await localStorage.setString(
      CacheKey.downloadTasks,
      jsonEncode(tasks.map((t) => t.toJson()).toList()),
    );
  }

  // 添加到下载列表（支持单条或批量）
  Future<void> download(List<MusicItem> musics) async {
    final batch = musics.length > 1;

    // 第一步：筛掉不用下载的
    final todo = <MusicItem>[];
    for (final music in musics) {
      // 已经在下载列表里（或者这次传进来的歌里有重复的）：不重复添加
      if (tasks.any((t) => t.music.id == music.id) ||
          todo.any((m) => m.id == music.id)) {
        if (!batch) BotToast.showText(text: '「${music.name}」已在下载列表中');
        continue;
      }
      // 已经下载过、文件也还在：不重复下载。
      // 文件不在了（被删除、挪走）可以重新下载，下完替换原来的记录
      final record = _recordOf(music);
      if (record != null && await File(record.path).exists()) {
        if (!batch) BotToast.showText(text: '「${music.name}」已下载过');
        continue;
      }
      todo.add(music);
    }
    final skipped = musics.length - todo.length;
    if (todo.isEmpty) {
      if (batch) BotToast.showText(text: '所选 $skipped 首歌曲都已下载过或已在下载列表中');
      return;
    }

    // 第二步：桌面端确定保存目录。设置了默认目录（且目录还在）就用它；
    // 没有的话，批量下载让用户选一次文件夹，单首下载还是在下面弹「另存为」。
    // 目录不在了（被删除、移动硬盘拔掉了）就跟没设置一样
    String? dir;
    if (!Platform.isAndroid) {
      if (saveDir != null && await Directory(saveDir!).exists()) {
        dir = saveDir;
      } else if (batch) {
        dir = await FilePicker.platform.getDirectoryPath(
          dialogTitle: '选择保存位置',
        );
        // 取消选择：一首都不下载
        if (dir == null) return;
      }
    }

    // 第三步：加入下载列表
    for (final music in todo) {
      String? savePath;
      if (dir != null) {
        // 有保存目录：不询问，直接保存到这里，同名时加序号
        final taken = tasks.map((t) => t.savePath).whereType<String>().toSet();
        savePath = _uniquePath(dir, _fileName(music), taken);
      } else if (!Platform.isAndroid) {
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
      if (!batch) BotToast.showText(text: '「${music.name}」已加入下载列表');
    }
    if (batch) {
      BotToast.showText(
        text: skipped > 0
            ? '已加入 ${todo.length} 首，$skipped 首已下载过或已在下载列表中'
            : '已加入 ${todo.length} 首',
      );
    }
    _schedule();
  }

  // 修改同时下载数。调大了：马上开始排队中的任务；
  // 调小了：正在下载的不中断，等它们下完，正在下载的数量降下来后才开始下一首
  Future<void> setParallelCount(int count) async {
    parallelCount = count;
    _schedule();
    final localStorage = await SharedPreferences.getInstance();
    await localStorage.setInt(CacheKey.downloadParallelCount, count);
  }

  // 修改桌面端的默认保存目录；null 表示每次询问
  Future<void> setSaveDir(String? dir) async {
    saveDir = dir;
    notifyListeners();
    final localStorage = await SharedPreferences.getInstance();
    if (dir == null) {
      await localStorage.remove(CacheKey.downloadSaveDir);
    } else {
      await localStorage.setString(CacheKey.downloadSaveDir, dir);
    }
  }

  // 取消：移出列表，删掉已下载的部分
  void cancel(DownloadTask task) {
    task.cancelToken.cancel();
    tasks.remove(task);
    // 还在下载的：文件还开着，等请求中断后在 _run 里删；其他的直接删
    if (!task.active) unawaited(_deletePart(task.music));
    _schedule();
  }

  // 暂停：中断请求，保留已下载的部分
  void pause(DownloadTask task) {
    task.status = DownloadStatus.paused;
    task.cancelToken.cancel();
    _schedule();
  }

  // 继续（暂停的）或重试（失败的）：重新排队，开始时从断点下载
  void resume(DownloadTask task) {
    task.status = DownloadStatus.waiting;
    _schedule();
  }

  // 调度：同时下载的数量没满时，按顺序启动等待中的任务
  void _schedule() {
    var running = tasks.where((t) => t.status == DownloadStatus.downloading).length;
    // 遍历副本：_run 结束时会修改 tasks
    for (final task in tasks.toList()) {

      if (running >= parallelCount) break;

      // 上一次的下载还没结束（刚暂停又马上继续）：等它结束时再调度
      if (task.status != DownloadStatus.waiting || task.active) continue;

      task.status = DownloadStatus.downloading;
      task.cancelToken = CancelToken();
      running++;
      // 不等待：几个任务并行执行，各自结束时再调度下一个
      unawaited(_run(task));
    }
    _updateTicker();
    notifyListeners();
    // 加入、取消、暂停、继续、下载结束都会走到这里，统一在这里保存
    unawaited(_save());
  }

  // 有任务正在下载时启动定时器，全部停下后关掉
  void _updateTicker() {
    final downloading = tasks.any((t) => t.status == DownloadStatus.downloading);
    if (downloading && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        for (final task in tasks) {
          if (task.status == DownloadStatus.downloading) task.updateSpeed();
        }
        notifyListeners();
      });
    } else if (!downloading) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  // 执行一个任务：有缓存就复制，没有就从网络下载
  Future<void> _run(DownloadTask task) async {
    final music = task.music;
    task.active = true;
    try {
      task.savePath ??= await _androidSavePath(music);
      final cached = await audioCacheManage.getFileFromCache(music2cacheKey(music));
      if (cached != null) {
        if (task.cancelToken.isCancelled) return;
        await cached.file.copy(task.savePath!);
      } else {
        // 先下载到临时文件，下完再移到保存位置：保存位置不会出现写了一半的文件
        final part = await _partFile(music);
        await _downloadToPart(task, part);
        await _moveTo(part, task.savePath!);
      }
      await _addRecord(task);
      tasks.remove(task);
      BotToast.showText(text: '下载完成：${task.savePath}');
    } catch (e) {
      if (task.cancelToken.isCancelled) {
        // 取消的（已经移出列表）：删掉已下载的部分；暂停的：保留，继续时从断点下载
        if (!tasks.contains(task)) await _deletePart(music);
        return;
      }

      task.status = DownloadStatus.fail;
      logs.e('下载失败：${music.name}', error: e);
      BotToast.showText(text: '「${music.name}」下载失败');
    } finally {
      task.active = false;
      _schedule();
    }
  }

  // 下载到临时文件：已经下载过一部分时，用 Range 请求从断点继续，追加写入
  Future<void> _downloadToPart(DownloadTask task, File part) async {
    var offset = await part.exists() ? await part.length() : 0;
    // 上次已经下完（比如在移到保存位置时失败了），不用再下载
    if (offset > 0 && offset == task.total) return;
    task.startProgress(offset);
    notifyListeners();

    final m = await service.getMusicUrl(task.music.id);
    await _dio.download(
      m.url,
      // 传函数而不是路径：Dio 收到响应头之后、开始写文件之前调用它，可以先检查响应头
      (Headers headers) async {
        if (offset > 0 && !_isContinuation(headers, offset, task.total)) {
          // 服务器没有从断点发送（不支持 Range，或文件变了）：清空临时文件，从头下载
          await part.delete();
          offset = 0;
          task.startProgress(0);
        }
        return part.path;
      },
      options: Options(headers: {
        ...?m.headers,
        // 断点续传：只请求 offset 之后的部分
        if (offset > 0) 'Range': 'bytes=$offset-',
      }),
      cancelToken: task.cancelToken,
      // 失败、暂停时保留已下载的部分（默认会删掉）
      deleteOnError: false,
      // 追加写入（默认会清空文件）；文件不存在时会自动创建
      fileAccessMode: FileAccessMode.append,
      onReceiveProgress: (received, total) {
        final firstTotal = task.total <= 0 && total > 0;
        // received、total 都只算这次请求的部分，加上断点的偏移量才是整个文件的
        task.updateProgress(offset + received, total > 0 ? offset + total : -1);
        notifyListeners();
        // 第一次知道总大小时保存：重启后续传要用它核对是不是同一个文件
        if (firstTotal) unawaited(_save());
      },
    );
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

// 下载中的临时文件所在的目录
Future<Directory> _partDir() async {
  final temp = await getTemporaryDirectory();
  return Directory(path.join(temp.path, 'bbmusic_download'));
}

// 一首歌的临时文件名：用歌曲的缓存 key 命名，同一首歌重试、继续、重启后找到的都是同一个文件
String _partName(MusicItem music) => '${_safeFileName(music2cacheKey(music))}.part';

// 一首歌的临时文件
Future<File> _partFile(MusicItem music) async {
  final dir = await _partDir();
  await dir.create(recursive: true);
  return File(path.join(dir.path, _partName(music)));
}

// 删掉一首歌的临时文件
Future<void> _deletePart(MusicItem music) async {
  try {
    final part = await _partFile(music);
    if (await part.exists()) await part.delete();
  } catch (e) {
    // 删不掉也不影响使用，下次启动时会清空
    logs.e('删除下载临时文件失败：${music.name}', error: e);
  }
}

// 删掉临时目录里不在 keep 中的文件
Future<void> _cleanParts(Set<String> keep) async {
  final dir = await _partDir();
  if (!await dir.exists()) return;
  await for (final file in dir.list()) {
    if (file is File && !keep.contains(path.basename(file.path))) {
      await file.delete();
    }
  }
}

// 是否是从断点继续发送的响应：服务器支持 Range 时返回 206，
// 响应头 Content-Range: bytes 起点-终点/总大小；起点要等于断点，总大小要和之前的一致
bool _isContinuation(Headers headers, int offset, int total) {
  final range = headers.value('content-range') ?? '';
  final match = RegExp(r'bytes (\d+)-\d+/(\d+)').firstMatch(range);
  if (match == null) return false;
  return int.parse(match[1]!) == offset &&
      (total <= 0 || int.parse(match[2]!) == total);
}

// 把下载好的临时文件移到保存位置。
// rename 只能在同一个磁盘分区内移动；跨分区（如临时目录在 C 盘、保存到 D 盘，或 Android 的内部存储到共享存储）会失败，改成复制后删除
Future<void> _moveTo(File part, String target) async {
  try {
    await part.rename(target);
  } on FileSystemException {
    await part.copy(target);
    await part.delete();
  }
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