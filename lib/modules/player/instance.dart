import 'dart:async';
import 'dart:convert';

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
final _storageKeySpeed = CacheKey.playerSpeed;
final _storageKeyHistoryList = CacheKey.playerHistoryList;
final _storageKeyShuffleList = CacheKey.playerShuffleList;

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
  // 播放出错的提示：出错后停住并一直显示，用户重新播放或切歌时清除
  final error = ValueNotifier<String?>(null);
  // 当前歌曲是否已加载成功：用来区分「加载失败」和「播放中途出错」
  bool _loaded = false;
  // 连续加载失败的次数，加载成功时清零
  int _failCount = 0;
  // 连续加载失败多少首后停住
  static const _maxFailCount = 3;
  // 正在切歌、准备播放：从开始加载要播放的歌曲，到真正开始播放（包括加载失败后等待自动切歌）期间为 true。
  // 后台服务这时按「正在播放」报告给系统。否则切歌前是暂停状态时，歌曲加载失败会先报告 idle，
  // 系统随即停掉媒体服务：锁屏、通知栏闪回出错的歌曲；App 在后台被挂起，自动切歌要等打开 App 才执行。
  // 开始播放、暂停、出错停住、重置时清除
  final playPending = ValueNotifier<bool>(false);
  // 播放列表
  final List<MusicItem> playerList = [];
  // 随机列表：只在随机模式下有内容，和 playerList 是同一批歌曲，顺序打乱
  final List<MusicItem> _shuffleList = [];
  // 播放模式
  PlayerMode playerMode = PlayerMode.listLoop;
  // 是否为随机模式
  bool get _isRandom => playerMode == PlayerMode.random;
  // 当前生效的列表：随机模式用随机列表，其他模式用原始列表
  List<MusicItem> get activeList => _isRandom ? _shuffleList : playerList;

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
      
      // 切到的歌曲已经开始播放
      // 要求 ready：切歌前就在播放时，出错的歌曲 playing 也是 true，但处于 idle，不能在这时清除
      if (playPending.value && state.playing && state.processingState == ProcessingState.ready) {
        playPending.value = false;
      }

      final ps = state.processingState;
      // loading：刚换歌，正在加载；buffering：播放中网络跟不上
      isLoading = ps == ProcessingState.loading || ps == ProcessingState.buffering;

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
    // 播放中途出错（如下载到一半断网）。加载失败也会从这里报告，但那由 _load 处理，这里跳过
    audio.errorStream.listen((e) {
      if (_loaded) playError(e);
    });
    // 记住播放进度
    var t = DateTime.now();
    audio.positionStream.listen((event) {
      var n = DateTime.now();
      if (t.add(const Duration(seconds: 3)).isBefore(n)) {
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

  // 播放中途出错（如下载到一半断网）：停住并记录提示，不自动切歌
  Future<void> playError(Object e) async {
    // 同一次失败可能既抛出异常、又从 errorStream 报告，只处理一次
    if (error.value != null) return;
    final name = current?.name ?? "未知";
    log("歌曲 $name 播放失败：$e");
    await _stopWithError("歌曲 $name 播放失败");
  }

  // 加载失败（如视频已删除、断网）：2 秒后切下一首；
  // 连续失败 _maxFailCount 首就停住，避免断网时把整个列表刷一遍
  Future<void> _loadFailed(Object e) async {
    final music = current;
    _failCount++;
    log("歌曲 ${music?.name} 加载失败（连续第 $_failCount 首）：$e");
    if (_failCount >= _maxFailCount) {
      _failCount = 0;
      await _stopWithError("连续 $_maxFailCount 首歌曲加载失败，已停止播放，请检查网络");
      return;
    }
    // 列表里只有这一首，切不了
    if (activeList.length <= 1) {
      _failCount = 0;
      await _stopWithError("歌曲 ${music?.name} 加载失败");
      return;
    }
    BotToast.showText(text: "歌曲 ${music?.name} 加载失败，2 秒后播放下一首");
    await Future.delayed(const Duration(seconds: 2));
    // 加载中或等待期间用户按了暂停（会清除 playPending），或者已经切了别的歌，就不再自动切
    if (!playPending.value || current?.id != music?.id) return;
    await next();
  }

  // 停住并显示出错提示（底部播放条和播放卡片），用户重新播放或切歌时清除
  Future<void> _stopWithError(String toast) async {
    playPending.value = false;
    error.value = "播放失败，点击播放重试";
    BotToast.showText(text: toast);
    await audio.pause();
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
          _cachePosition(Duration.zero);
          await _play(music: music);
        } else {
          // 和 current 相等
          if (isPlaying) {
            // 播放中暂停
            log("播放中暂停");
            await pause();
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
            await pause();
          } else {
            // 停止中恢复播放
            log("停止中恢复播放");
            await _play();
          }
        } else {
          // 播放列表不为空
          if (activeList.isNotEmpty) {
            current = activeList.first;
            _updateLocalStorage();
            if (current != null) {
              await _play(music: current);
            }
          }
        }
      }
      _updateLocalStorage();
    } catch (e) {
      await playError(e);
    }
    // notifyListeners();
  }

  // 暂停
  Future<void> pause() async {
    // 切歌加载中、或加载失败后等待自动切歌时按了暂停：取消自动切歌
    playPending.value = false;
    await audio.pause();
    _cachePosition();
    // notifyListeners();
  }

  // 上一首
  Future<void> prev() => _skip(-1);

  // 下一首（手动）：所有模式都按当前生效的列表取下一首，首尾相接
  Future<void> next() => _skip(1);

  // 按当前生效的列表切歌，首尾相接。offset：1 为下一首，-1 为上一首
  Future<void> _skip(int offset) async {
    if (current == null) return;
    final list = activeList;
    if (list.isEmpty) return;
    final index = list.indexWhere((p) => p.id == current!.id);
    // 当前歌曲已不在列表里（比如被移除了）时，从第一首开始
    final target = index < 0 ? 0 : (index + offset) % list.length;
    // 目标就是当前歌曲（列表只有这一首）时，从头播放
    if (list[target].id == current!.id) {
      await audio.seek(Duration.zero);
      return;
    }
    await play(music: list[target]);
  }

  // 一首歌自动播完
  Future<void> endNext() async {
    log("播放结束");
    if (current == null) return;
    // 单曲循环：从头重播
    if (playerMode == PlayerMode.signalLoop) {
      await audio.seek(Duration.zero);
      // 不要 await：play() 要等到暂停或播完才返回
      audio.play();
      return;
    }
    // 顺序播放：最后一首播完就停止
    if (playerMode == PlayerMode.listOrder &&
        activeList.lastOrNull?.id == current!.id) {
      return;
    }
    await next();
  }

  // 设置播放速度，重启后保留
  Future<void> setSpeed(double speed) async {
    await audio.setSpeed(speed);
    final localStorage = await SharedPreferences.getInstance();
    await localStorage.setDouble(_storageKeySpeed, speed);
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

     // 每次切换到随机模式都重新生成随机列表；切到其他模式时丢弃
    if (_isRandom) {
      _shuffle();
    } else {
      _shuffleList.clear();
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
    // 随机模式下新歌也追加到随机列表末尾
    if (_isRandom) {
      _shuffleList.addAll(news);
      _updateLocalStorage();
    }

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

    final newIds = news.map((m) => m.id).toSet();
    // 插到当前歌曲后面；move 为 true 时已在列表里的先移除，相当于「挪过来」
    // 随机模式下原始列表只补缺、不挪动，和拖动排序一样不影响原始顺序
    void insertNext(List<MusicItem> list, {bool move = true}) {
      final exists = list.map((p) => p.id).toSet();
      if (move) {
        list.removeWhere((p) => newIds.contains(p.id));
      }
      final toInsert = move ? news : news.where((m) => !exists.contains(m.id)).toList();
      final index = list.indexWhere((p) => p.id == current?.id);
      list.insertAll(index + 1, toInsert);
    }

    insertNext(playerList, move: !_isRandom);
    if (_isRandom) {
      insertNext(_shuffleList);
      _updateLocalStorage();
    }

    // DB 保存
    await _savePlayerList();
  }

  // 在播放列表中移除
  Future<void> removePlayerList(List<MusicItem> musics) async {
    playerList.removeWhere((w) => musics.where((e) => e.id == w.id).isNotEmpty);

    _shuffleList.removeWhere((w) => musics.where((e) => e.id == w.id).isNotEmpty);
    _updateLocalStorage();

    final ids = musics.map((m) => m.id);
    await db.managers.playerListEntity.filter((f) => f.id.isIn(ids)).delete();
  }

  // 清空播放列表
  Future<void> clearPlayerList() async {
    playerList.clear();
    _shuffleList.clear();
    await db.playerListEntity.deleteAll();
  }

  // 用 musics 替换整个播放列表（播放全部）。
  // 不能拆成先调 clearPlayerList 再调 addPlayerList：两次数据库操作谁也没等谁，
  // 插入可能先于删除执行，原来就在播放列表里的歌会违反唯一约束
  Future<void> replacePlayerList(List<MusicItem> musics) async {
    // Set.add 返回 false 表示已存在：跳过 musics 自身的重复
    final ids = <String>{};
    playerList
      ..clear()
      ..addAll(musics.where((m) => ids.add(m.id)));
    // 随机模式：按新的播放列表重新生成随机列表
    if (_isRandom) {
      _shuffle();
      _updateLocalStorage();
    }
    // 删除和插入在同一个事务里，按顺序执行
    await _savePlayerList();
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
    final list = activeList;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    if (_isRandom) {
      _updateLocalStorage();
    } else {
      await _savePlayerList();
    }
  }

  // 重置播放器：停止播放，卸载音频，清空当前歌曲
  // 播放列表不在这里处理，由 clearPlayerList / reloadPlayerList 负责
  Future<void> reset() async {
    // 停止播放并释放解码器
    await audio.stop();
    // 卸载已加载的音频
    await audio.clearAudioSources();
    current = null;
    error.value = null;
    playPending.value = false;
    _loaded = false;
    _updateLocalStorage();
  }

  Future<void> _play({MusicItem? music}) async {
    // 用户重新播放或切歌：清除出错提示
    error.value = null;
    // 出错或启动时恢复失败后，播放器是 idle，原来的音源已不可用（BBMusicSource 失败后不会重试）：
    // 重新创建音源，从原来的进度继续
    final reload = music == null && audio.processingState == ProcessingState.idle;
    final toLoad = music ?? (reload ? current : null);
    if (toLoad != null) {
      // 要播放的歌曲开始加载：从现在起直到开始播放，都按「正在播放」报告给系统
      playPending.value = true;
      try {
        await _load(toLoad, position: reload ? audio.position : null);
      } on PlayerInterruptedException {
        // 加载过程中又切了歌，旧的加载被打断，不算失败
        return;
      } catch (e) {
        await _loadFailed(e);
        return;
      }
    }

    // 注意：Android 上 play() 要到暂停或播完才返回；要判断是否已开始播放，请监听 playerStateStream
    await audio.play();
  }

  // 加载歌曲，加载失败时抛出异常。
  // Android 上加载失败时 setAudioSources 会抛异常；Windows（media_kit）上只从 errorStream 报告，
  // setAudioSources 会一直等着不返回。所以同时监听 errorStream，哪边先报错就算失败
  Future<void> _load(MusicItem music, {Duration? position}) async {
    _loaded = false;
    final failed = Completer<void>();
    final sub = audio.errorStream.listen((e) {
      if (!failed.isCompleted) failed.completeError(e);
    });
    try {
      // Future.any：取最先完成的那个，另一个之后再出错也会被忽略
      await Future.any([
        audio.setAudioSources([BBMusicSource(music)], initialPosition: position),
        failed.future,
      ]);
      _loaded = true;
      _failCount = 0;
    } finally {
      await sub.cancel();
    }
  }

  // 缓存播放进度
  Future<void> _cachePosition([Duration? position]) async {
    final localStorage = await SharedPreferences.getInstance();
    localStorage.setInt(
      _storageKeyPosition,
      (position ?? audio.position).inMilliseconds,
    );
  }

  // 更新缓存
  void _updateLocalStorage() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 500), () async {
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
        _storageKeyShuffleList,
        _shuffleList.map((m) => m.id).toList(),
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

      // 恢复上次的歌曲和进度：只加载、不播放；加载失败（如断网）时只记日志
      final pos = localStorage.getInt(_storageKeyPosition) ?? 0;
      _load(current!, position: Duration(milliseconds: pos)).catchError((e) {
        log('恢复上次播放失败：$e');
      });
    }

    // 播放模式
    String? m = localStorage.getString(_storageKeyPlayerMode);
    if (m != null && m.isNotEmpty) {
      playerMode = PlayerMode.getByValue(int.parse(m));
    }

    // 播放速度：播放器还没加载歌曲时也可以设置，加载后自动生效
    final speed = localStorage.getDouble(_storageKeySpeed);
    if (speed != null) {
      await audio.setSpeed(speed);
    }

    // 旧版本的播放历史，已不再使用
    localStorage.remove(_storageKeyHistoryList);

    // 重载播放列表，并按保存的顺序恢复随机列表
    reloadPlayerList(
      shuffleIds: localStorage.getStringList(_storageKeyShuffleList),
    );
  }

  // 重载播放列表
  // shuffleIds：随机列表的顺序；不传时沿用内存里现有的顺序（导入数据后重载时）
  Future<void> reloadPlayerList({List<String>? shuffleIds}) async {

    final order = shuffleIds ?? _shuffleList.map((m) => m.id).toList();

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
    _restoreShuffleList(order);
  }

  // 生成随机列表：当前歌曲排第一，其余打乱
  void _shuffle() {
    final cur = playerList.where((p) => p.id == current?.id);
    final rest = playerList.where((p) => p.id != current?.id).toList()..shuffle();
    _shuffleList
      ..clear()
      ..addAll(cur)
      ..addAll(rest);
  }

  // 按保存的歌曲 ID 顺序恢复随机列表
  void _restoreShuffleList(List<String> ids) {
    _shuffleList.clear();
    if (!_isRandom) return;
    if (ids.isEmpty) {
      // 没有保存过（比如从旧版本升级上来），直接生成一份
      _shuffle();
    } else {
      final rest = {for (final m in playerList) m.id: m};
      for (final id in ids) {
        // remove 返回被移除的值，不存在时返回 null：已不在播放列表里的 ID 自然被跳过
        final m = rest.remove(id);
        if (m != null) _shuffleList.add(m);
      }
      // 播放列表里有、随机列表里没有的（比如导入新增的），追加到末尾
      _shuffleList.addAll(rest.values);
    }
    _updateLocalStorage();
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
