import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:bbmusic/constants/cache_key.dart';
import 'package:bbmusic/database/database.dart';
import 'package:bbmusic/modules/player/const.dart';
import 'package:bbmusic/modules/player/source.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:bbmusic/utils/utils.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _storageKeyCurrent = CacheKey.playerCurrent;
final _storageKeyPlayerMode = CacheKey.playerMode;
final _storageKeyPosition = CacheKey.playerPosition;
final _storageKeyHistoryList = CacheKey.playerHistoryList;

class BBPlayer {
  // 计时器
  Timer? _timer;
  // 歌曲是否加载
  bool isLoading = false;
  // 是否正在播放
  bool get isPlaying {
    return audio.playing;
  }

  // 播放器实例
  final audio = AudioPlayer();
  // 当前歌曲
  MusicItem? current;
  // 播放列表
  final List<MusicItem> playerList = [];
  // 已播放，用于计算随机
  final List<String> _playerHistory = [];
  // 播放模式
  PlayerMode playerMode = PlayerMode.listLoop;

  late AutoCloseMusic autoClose;

  final db = AppDatabase.instance;

  Future<void> init() async {
    autoClose = AutoCloseMusic(onPause: () {
      pause();
    });
    await _initLocalStorage();
    var throttleEndNext = Throttle(const Duration(seconds: 1));

    // 监听播放状态
    audio.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.loading) {
        isLoading = true;
      }
      if (state.processingState == ProcessingState.ready) {
        isLoading = false;
      }
      if (state.processingState == ProcessingState.completed) {
        // 会重复触发，添加节流方法
        throttleEndNext.call(() {
          if (autoClose.isPlayDoneAutoClose) {
            autoClose.isPlayDoneAutoClose = false;
            return pause();
          }
          return endNext();
        });
      }
      // notifyListeners();
    });
    // audio.bufferedPositionStream.listen((duration) {
    //   print('缓冲进度：$duration;  总进度：${audio.bufferedPositionStream}');
    // });
    // 记住播放进度
    var t = DateTime.now();
    audio.positionStream.listen((event) {
      var n = DateTime.now();
      if (t.add(const Duration(seconds: 5)).isBefore(n)) {
        _cachePosition();
        t = n;
      }
    });
  }

  // 销毁
  void dispose() {
    audio.dispose();
    _timer?.cancel();
  }

  Future<void> playError(e) async {
    BotToast.showText(text: "播放歌曲失败：$e");
    log("播放歌曲失败：$e");
    // 下一首
    // 延时 2 s 后再播放下一首
    await Future.delayed(const Duration(seconds: 2));
    await next();
  }

  // 播放
  Future<void> play({MusicItem? music}) async {
    log('PLAY: $music');
    log('current: $current');

    try {
      if (music != null) {
        // 判断播放列表是否已存在
        if (playerList.where((e) => e.id == music.id).isEmpty) {
          // 不存在，添加到播放列表
          addPlayerList([music]);
        }

        if (current?.id != music.id) {
          current = music;
          _updateLocalStorage();
          log("播放新歌曲");
          await audio.seek(Duration.zero);
          await _play(music: music);
          _addPlayerHistory();
        } else {
          // 和 current 相等
          if (isPlaying) {
            // 播放中暂停
            log("播放中暂停");
            await audio.pause();
          } else {
            // 暂停中恢复播放
            log("暂停中恢复播放");
            await _play();
          }
        }
      } else {
        if (current != null) {
          if (isPlaying) {
            // 播放中暂停
            log("播放中暂停");
            await audio.pause();
          } else {
            // 停止中恢复播放
            log("停止中恢复播放");
            await _play();
          }
        } else {
          // 没有播放列表
          if (playerList.isNotEmpty) {
            // 播放列表不为空
            current = playerList.first;
            _updateLocalStorage();
            if (current != null) {
              await _play(music: current);
              _addPlayerHistory();
            }
          }
        }
      }
      _updateLocalStorage();
    } catch (e) {
      audio.stop();
      audio.clearAudioSources();
      final msg = "歌曲 ${music?.name ?? "未知"} 播放失败";
      BotToast.showText(text: "$msg：$e");
      log("$msg：$e");
      // 下一首
      // 延时 2 s 后再播放下一首
      await Future.delayed(const Duration(seconds: 2));
      await next();
    }
    // notifyListeners();
  }

  // 暂停
  Future<void> pause() async {
    await audio.pause();
    // notifyListeners();
  }

  // 上一首
  Future<void> prev() async {
    await audio.seek(Duration.zero);
    if (current == null) return;

    if (playerMode == PlayerMode.random) {
      // 随机模式：按播放历史回退，跳过已经不在播放列表里的歌
      final ind = _playerHistory.indexOf(current!.id);
      for (var i = ind - 1; i >= 0; i--) {
        final music = playerList.where((p) => p.id == _playerHistory[i]).firstOrNull;
        if (music == null) continue;
        // 回退：把它后面的记录（包括当前歌曲）移出历史。
        // 否则播放时它会被挪到历史末尾，连续点击会在两首之间来回跳
        _playerHistory.removeRange(i + 1, _playerHistory.length);
        await play(music: music);
        break;
      }
    } else {
      // 其他模式：播放列表里的上一首，与「下一首」对称
      final index = playerList.indexWhere((p) => p.id == current!.id);
      if (index > 0) {
        await play(music: playerList[index - 1]);
      } else if (index == 0 && playerList.length > 1) {
        await play(music: playerList.last);
      }
    }
    _updateLocalStorage();
  }

  // 下一首
  Future<void> next({bool notSeek = false}) async {
    if (current == null) return;
    if (playerMode == PlayerMode.random || playerMode == PlayerMode.listLoop) {
      await endNext(notSeek: notSeek);
    } else {
      // 单曲循环、顺序播放：手动切歌时按列表取下一首，最后一首时回到第一首
      int index = playerList.indexWhere((p) => p.id == current!.id);
      if (!notSeek) {
        await audio.seek(Duration.zero);
      }
      if (playerList.length == 1) {
        // 只有一个时就是单曲循环
        await play(music: current);
      } else if (index == playerList.length - 1) {
        await play(music: playerList[0]);
      } else {
        await play(music: playerList[index + 1]);
      }
    }
    _updateLocalStorage();
  }

  // 结束播放
  Future<void> endNext({bool notSeek = false}) async {
    log("播放结束");
    if (current == null) return;

    signalLoop() async {
      if (!notSeek) {
        await audio.seek(Duration.zero);
      }
      await play(music: current);
    }

    // 单曲循环
    if (playerMode == PlayerMode.signalLoop) {
      await signalLoop();
      if (!audio.playing) {
        audio.play();
      }
      _updateLocalStorage();
      return;
    }
    // 随机
    if (playerMode == PlayerMode.random) {
      List<MusicItem> list =
          playerList.where((p) => !_playerHistory.contains(p.id)).toList();
      int len = list.length;
      if (!notSeek) {
        await audio.seek(Duration.zero);
      }
      if (len == 0) {
        _playerHistory.clear();
        int nn = playerList.length;
        var r = Random().nextInt(nn);
        await play(music: playerList[r]);
      } else {
        var r = Random().nextInt(len);
        await play(music: list[r]);
      }
      if (!audio.playing) {
        audio.play();
      }
      _updateLocalStorage();
      return;
    }
    int index = playerList.indexWhere((p) => p.id == current!.id);
    // 列表顺序播放
    if (playerMode == PlayerMode.listOrder) {
      if (index != playerList.length - 1) {
        if (!notSeek) {
          await audio.seek(Duration.zero);
        }
        await play(music: playerList[index + 1]);
        if (!audio.playing) {
          audio.play();
        }
      }
      // 列表顺序结尾停止
    }
    // 列表循环
    if (playerMode == PlayerMode.listLoop) {
      if (!notSeek) {
        await audio.seek(Duration.zero);
      }
      if (playerList.length == 1) {
        // 只有一个时就是单曲循环
        await signalLoop();
      } else if (index == playerList.length - 1) {
        await play(music: playerList[0]);
      } else {
        await play(music: playerList[index + 1]);
      }
      if (!audio.playing) {
        audio.play();
      }
    }
    _updateLocalStorage();
  }

  // 切换播放模式
  void togglePlayerMode({PlayerMode? mode}) {
    if (mode != null) {
      playerMode = mode;
    } else {
      const l = [
        PlayerMode.signalLoop,
        PlayerMode.listLoop,
        PlayerMode.random,
        PlayerMode.listOrder,
      ];
      int index = l.indexWhere((p) => playerMode == p);

      if (index == l.length - 1) {
        playerMode = l[0];
      } else {
        playerMode = l[index + 1];
      }
    }
    _updateLocalStorage();
    // notifyListeners();
  }

  // 添加到播放列表中：已在列表里的歌曲保持原位，只追加新的
  Future<void> addPlayerList(List<MusicItem> musics) async {
    final ids = playerList.map((e) => e.id).toSet();
    // Set.add 返回 false 表示已存在：既跳过列表里已有的，也跳过 musics 自身的重复
    final news = musics.where((m) => ids.add(m.id)).toList();
    if (news.isEmpty) return;

    playerList.addAll(news);
    await db.managers.playerListEntity.bulkCreate((o) {
      return news.map((m) {
        return o(
          id: m.id,
          cover: Value(m.cover),
          name: m.name,
          duration: m.duration,
          author: Value(m.author),
          origin: m.origin.value,
        );
      });
    });
  }

  // 下一首播放
  Future<void> addPlayerListToNextPlay(List<MusicItem> musics) async {

    // 跳过正在播放的那首，以及 musics 自身的重复
    final ids = <String>{if (current != null) current!.id};
    final news = musics.where((m) => ids.add(m.id)).toList();
    if (news.isEmpty) return;

    // 已在列表里的先移除，相当于「挪过来」
    final newIds = news.map((m) => m.id).toSet();
    playerList.removeWhere((p) => newIds.contains(p.id));

    // 当前歌曲的位置要在移除之后再算；找不到时是 -1，插到最前面
    final index = playerList.indexWhere((p) => p.id == current?.id);
    playerList.insertAll(index + 1, news);

    // DB 保存
    await _savePlayerList();
  }

  // 在播放列表中移除
  Future<void> removePlayerList(List<MusicItem> musics) async {
    playerList.removeWhere((w) => musics.where((e) => e.id == w.id).isNotEmpty);
    final ids = musics.map((m) => m.id);
    await db.managers.playerListEntity.filter((f) => f.id.isIn(ids)).delete();
  }

  // 清空播放列表
  Future<void> clearPlayerList() async {
    playerList.clear();
    await db.playerListEntity.deleteAll();
  }

  // 把内存里的播放列表整体写回数据库，顺序靠 rowid 体现：整表删除后按当前顺序重新插入
  Future<void> _savePlayerList() async {
    final list = List.of(playerList);
    await db.transaction(() async {
      await db.playerListEntity.deleteAll();
      await db.managers.playerListEntity.bulkCreate((o) {
        return list.map((m) {
          return o(
            id: m.id,
            cover: Value(m.cover),
            name: m.name,
            duration: m.duration,
            author: Value(m.author),
            origin: m.origin.value,
          );
        });
      });
    });
  }

  // 调整播放列表顺序：把 oldIndex 位置的歌曲移到 newIndex
  Future<void> movePlayerList(int oldIndex, int newIndex) async {
    final item = playerList.removeAt(oldIndex);
    playerList.insert(newIndex, item);
    await _savePlayerList();
  }

  // 重置播放器：停止播放，卸载音频，清空当前歌曲和播放历史
  // 播放列表不在这里处理，由 clearPlayerList / reloadPlayerList 负责
  Future<void> reset() async {
    // 停止播放并释放解码器
    await audio.stop();
    // 卸载已加载的音频
    await audio.clearAudioSources();
    current = null;
    _playerHistory.clear();
    _updateLocalStorage();
  }

  // 添加到播放历史（用于随机播放）
  void _addPlayerHistory() {
    if (current != null) {
      _playerHistory.removeWhere((e) => e == current!.id);
      _playerHistory.add(current!.id);
    }
  }

  Future<void> _play({MusicItem? music, bool isPlay = true}) async {
    if (music != null) {
      await audio.setAudioSources([BBMusicSource(music)]);
    }
    if (isPlay) {
      await audio.play();
    } else {
      await audio.pause();
    }
  }

  // 缓存播放进度
  Future<void> _cachePosition() async {
    final localStorage = await SharedPreferences.getInstance();
    localStorage.setInt(
      _storageKeyPosition,
      audio.position.inMilliseconds,
    );
  }

  // 更新缓存
  void _updateLocalStorage() {
    _timer?.cancel();
    _timer = Timer(const Duration(microseconds: 500), () async {
      final localStorage = await SharedPreferences.getInstance();
      localStorage.setString(
        _storageKeyCurrent,
        current != null ? jsonEncode(current) : "",
      );
      localStorage.setString(
        _storageKeyPlayerMode,
        playerMode.value.toString(),
      );
      localStorage.setStringList(
        _storageKeyHistoryList,
        _playerHistory,
      );
    });
  }

  // 读取缓存
  Future<void> _initLocalStorage() async {
    final localStorage = await SharedPreferences.getInstance();
    // 当前歌曲
    String? c = localStorage.getString(_storageKeyCurrent);
    if (c != null && c.isNotEmpty) {
      var data = jsonDecode(c) as Map<String, dynamic>;
      current = MusicItem(
        id: data['id'],
        name: data['name'],
        cover: data['cover'],
        author: data['author'],
        duration: data['duration'],
        origin: OriginType.getByValue(data['origin']),
      );

      _play(music: current!, isPlay: false).then((res) {
        // 设置播放进度
        final pos = localStorage.getInt(_storageKeyPosition) ?? 0;
        if (pos > 0) {
          audio.seek(Duration(milliseconds: pos));
        }
      });
    }

    // 播放模式
    String? m = localStorage.getString(_storageKeyPlayerMode);
    if (m != null && m.isNotEmpty) {
      playerMode = PlayerMode.getByValue(int.parse(m));
    }

    // 播放历史
    List<String>? h = localStorage.getStringList(_storageKeyHistoryList);
    if (h != null && h.isNotEmpty) {
      _playerHistory.clear();
      _playerHistory.addAll(h);
    }

    // 重载播放列表
    reloadPlayerList();
  }

  // 重载播放列表
  Future<void> reloadPlayerList() async {
    List<PlayerListEntityData> pl = await (db.select(db.playerListEntity)
      ..orderBy([(t) => OrderingTerm.asc(t.rowId)]))
    .get();
    playerList.clear();
    final ms = pl.map((p) {
      return MusicItem(
        id: p.id,
        name: p.name,
        cover: p.cover ?? '',
        author: p.author ?? '',
        duration: p.duration,
        origin: OriginType.getByValue(p.origin),
      );
    }).toList();
    playerList.addAll(ms);
  }
}

/// 定时关闭
class AutoCloseMusic {
  bool openPlayDoneAutoClose = false; // 是否开启等待播放完成后再关闭
  bool isPlayDoneAutoClose = false;
  DateTime? closeTime;
  Timer? autoCloseTimer;

  final Function onPause;

  AutoCloseMusic({
    required this.onPause,
  });

  void togglePlayDoneAutoClose() {
    openPlayDoneAutoClose = !openPlayDoneAutoClose;
  }

  // 自动关闭
  void close(Duration duration) {
    isPlayDoneAutoClose = false;
    if (autoCloseTimer != null) {
      autoCloseTimer!.cancel();
    }

    // 设置时间为 5 min 后
    final now = DateTime.now();
    closeTime = now.add(duration);

    autoCloseTimer = Timer(duration, () {
      if (openPlayDoneAutoClose) {
        isPlayDoneAutoClose = true;
      } else {
        onPause();
      }
    });
  }

  void cancel() {
    closeTime = null;
    isPlayDoneAutoClose = false;
    if (autoCloseTimer != null) {
      autoCloseTimer!.cancel();
    }
  }
}

log(String value) {
  // 判断是否是生产环境
  if (!kReleaseMode) {
    print(value);
  }
}
