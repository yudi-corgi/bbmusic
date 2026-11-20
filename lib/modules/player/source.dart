import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:audio_service/audio_service.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:bbmusic/origin_sdk/service.dart';
import 'package:bbmusic/utils/logs.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart';
import 'package:just_audio/just_audio.dart';

// 音频缓存的 key，也是缓存目录名（临时目录下）
const audioCacheKey = "bbmusicMediaCache";
final audioCacheManage = CacheManager(Config(audioCacheKey));

/// 边下边播的音源：一首歌只下载一次，播放器的每个 Range 请求各自从下载缓冲区里按位置读取，
/// 数据还没下载到时等待，下载失败时以错误结束。
class BBMusicSource extends StreamAudioSource {
  final MusicItem music;
  String get _cacheKey => music2cacheKey(music);

  // 下载任务：只启动一次，并发的请求等同一个下载
  Future<void>? _initFuture;
  // 按文件总长度一次性分配；[0, _received) 是已下载的数据
  late Uint8List _buffer;
  int _total = 0;
  int _received = 0;
  String _contentType = 'video/mp4';
  // 下载失败的原因
  Object? _error;
  // 下载有新进展（收到数据、失败）时发一次通知，叫醒等待中的读取器
  final _changed = StreamController<void>.broadcast();

  BBMusicSource(this.music);

  @override
  MediaItem get tag {
    return MediaItem(
      id: music.id,
      title: music.name,
      artUri: Uri.parse(music.cover),
    );
  }

  Future<void> _init() => _initFuture ??= _startDownload();

  static const _timeout = Duration(seconds: 15);

  // 开始下载：收到响应头（知道总长度）就返回，数据在后台继续接收
  Future<void> _startDownload() async {
    final client = Client();
    try {
      final musicUrl = await service.getMusicUrl(music.id);
      final request = Request('GET', Uri.parse(musicUrl.url));
      request.headers.addAll(musicUrl.headers ?? {});
      // 和 Dio 的配置保持一致：15 秒拿不到响应头就算失败
      final response = await client.send(request).timeout(_timeout);
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }

      _contentType = response.headers['content-type'] ?? _contentType;
      final length = response.contentLength;

      // 总长度未知就没法边下边播，只能整首下载完再给播放器
      if (length == null) {
        logs.w('音频响应没有 Content-Length，等待整首下载完成');
        _buffer = await response.stream.toBytes();
        _total = _received = _buffer.length;
        client.close();
        _saveCache(musicUrl.url);
        return;
      }

      _total = length;
      _buffer = Uint8List(length);
      late StreamSubscription<List<int>> sub;
      // 连续 15 秒没收到数据就算失败（连接卡死时不会自己报错）
      sub = response.stream.timeout(_timeout).listen(
        (data) {
          if (_received + data.length > _total) {
            sub.cancel();
            client.close();
            _fail(Exception('数据超出声明的长度 $_total'));
            return;
          }
          _buffer.setRange(_received, _received + data.length, data);
          _received += data.length;
          _changed.add(null);
        },
        onDone: () {
          client.close();
          if (_received < _total) {
            _fail(Exception('下载不完整：$_received / $_total'));
            return;
          }
          _saveCache(musicUrl.url);
        },
        onError: (Object e) {
          client.close();
          _fail(e);
        },
        cancelOnError: true,
      );
    } catch (e) {
      client.close();
      BotToast.showText(text: '加载失败');
      logs.e("加载失败", error: e);
      rethrow;
    }
  }

  void _fail(Object e) {
    logs.e("下载失败", error: e);
    _error = e;
    _changed.add(null);
  }

  // 整首下载完成后写入缓存；下载失败、不完整时不写，避免缓存坏文件
  Future<void> _saveCache(String url) async {
    try {
      final ext = url.split('?').first.split('.').last;
      await audioCacheManage.putFile(
        url,
        _buffer,
        key: _cacheKey,
        fileExtension: ext,
        maxAge: const Duration(days: 365 * 100),
      );
    } catch (e) {
      logs.e("写入缓存失败", error: e);
    }
  }

  // 读取器：从 start 输出到 end（不含）。数据没到就等通知，下载失败就以错误结束
  Stream<List<int>> _read(int start, int end) async* {
    var pos = start;
    while (pos < end) {
      if (_error != null) throw _error!;
      if (_received > pos) {
        final to = min(_received, end);
        // 视图，不复制；这一段已经写好，之后不会再变
        yield Uint8List.sublistView(_buffer, pos, to);
        pos = to;
      } else {
        // 检查和订阅之间没有 await，不会漏掉通知
        await _changed.stream.first;
      }
    }
  }

  // 读取缓存
  Future<StreamAudioResponse?> _getCacheFile(int? start, int? end) async {
    final cacheFile = await audioCacheManage.getFileFromCache(_cacheKey);

    if (cacheFile?.file != null) {
      if (cacheFile!.file.existsSync()) {
        var file = cacheFile.file;
        final sourceLength = file.lengthSync();
        return StreamAudioResponse(
          rangeRequestsSupported: true,
          sourceLength: sourceLength,
          contentLength: (end ?? sourceLength) - (start ?? 0),
          offset: start,
          contentType: "video/mp4",
          stream: file.openRead(start, end).asBroadcastStream(),
        );
      }
    }
    return null;
  }

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    // 缓存判断
    final cacheFile = await _getCacheFile(start, end);
    if (cacheFile != null) {
      return cacheFile;
    }
    // 加载阶段失败会在这里抛出，代理返回 500，setAudioSources 随之报错
    await _init();
    // 下载中途已经失败：直接报错，不再交出一个注定失败的流
    if (_error != null) throw _error!;
    start ??= 0;
    // 播放器要「到结尾」，就给到文件真正的结尾
    end ??= _total;

    return StreamAudioResponse(
      sourceLength: _total,
      contentLength: end - start,
      offset: start,
      stream: _read(start, end),
      contentType: _contentType,
      rangeRequestsSupported: true,
    );
  }
}

String music2cacheKey(MusicItem music) {
  return "${music.origin.value}-${music.id}";
}
