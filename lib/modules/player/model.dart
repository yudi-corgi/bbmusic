import 'dart:async';

import 'package:bbmusic/modules/player/service.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter/material.dart';
import 'package:bbmusic/modules/player/const.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';

class PlayerModel extends ChangeNotifier {
  // 播放器实例
  AudioPlayer? get _audio => _playerHandler?.player.audio;
  Duration? get duration => _audio?.duration;
  // 后台播放实例
  AudioPlayerHandler? _playerHandler;
  // 当前歌曲
  MusicItem? get current => _playerHandler?.current;
  // 播放出错的提示，没有出错时为 null
  String? get error => _playerHandler?.player.error.value;
  // 歌曲是否加载
  bool get isLoading => _playerHandler?.player.isLoading ?? false;
  // 是否正在播放
  bool get isPlaying {
    return _playerHandler?.player.isPlaying ?? false;
  }

  // 播放列表
  List<MusicItem> get playerList {
    return _playerHandler?.player.playerList ?? [];
  }

  // 当前生效的列表：随机模式下是随机列表
  List<MusicItem> get activeList {
    return _playerHandler?.player.activeList ?? [];
  }

  // 播放模式
  PlayerMode get playerMode {
    return _playerHandler?.player.playerMode ?? PlayerMode.listLoop;
  }

  init({
    required AudioPlayerHandler playerHandler,
  }) async {
    // 后台服务
    _playerHandler = playerHandler;
    await playerHandler.player.init();
    playerHandler.player.error.addListener(notifyListeners);
    _audio?.playerStateStream.listen((event) {
      notifyListeners();
    });
  }

  // 播放
  Future<void> play({MusicItem? music}) async {
    await _playerHandler?.play(music: music);
    notifyListeners();
  }

  // 暂停
  Future<void> pause() async {
    await _playerHandler?.pause();
    notifyListeners();
  }

  // 上一首
  Future<void> prev() async {
    await _playerHandler?.skipToPrevious();
    notifyListeners();
  }

  // 下一首
  Future<void> next() async {
    await _playerHandler?.skipToNext();
    notifyListeners();
  }

  // 播放速度
  double get speed => _audio?.speed ?? 1.0;

  // 设置播放速度。audio.setSpeed 会先同步更新 speed 再等待平台，
  // 所以不等它完成就通知界面，拖动滑块时数值能立即跟上
  void setSpeed(double speed) {
    unawaited(_playerHandler?.player.setSpeed(speed));
    notifyListeners();
  }

  // 跳转播放进度
  Future<void>? seek(Duration position) => _playerHandler?.seek(position);

  // 切换播放模式
  void togglePlayerMode({PlayerMode? mode}) {
    _playerHandler?.player.togglePlayerMode(mode: mode);
    notifyListeners();
  }

  // 添加到播放列表中
  void addPlayerList(List<MusicItem> musics) {
    _playerHandler?.player.addPlayerList(musics);
    notifyListeners();
    BotToast.showText(text: musics.length == 1 ? '已添加到播放列表' : '已添加 ${musics.length} 首到播放列表');
  }

  // 添加到下一首播放
  void addPlayerListToNextPlay(List<MusicItem> musics) {
    _playerHandler?.player.addPlayerListToNextPlay(musics);
    notifyListeners();
    BotToast.showText(text: musics.length == 1 ? '已设为下一首播放' : '已将 ${musics.length} 首设为接下来播放');
  }

  // 在播放列表中移除
  void removePlayerList(List<MusicItem> musics) {
    _playerHandler?.player.removePlayerList(musics);
    notifyListeners();
  }

  // 替换整个播放列表（播放全部）
  Future<void> replacePlayerList(List<MusicItem> musics) async {
    await _playerHandler?.player.replacePlayerList(musics);
    notifyListeners();
  }

  // 清空播放列表
  void clearPlayerList() {
    _playerHandler?.player.clearPlayerList();
    notifyListeners();
  }

  // 调整播放列表顺序
  void movePlayerList(int oldIndex, int newIndex) {
    _playerHandler?.player.movePlayerList(oldIndex, newIndex);
    notifyListeners();
  }

  // 重载播放列表
  Future<void> reloadPlayerList() async {
    await _playerHandler?.player.reloadPlayerList();
    notifyListeners();
  }

  // 重置播放器：停止播放并清空当前歌曲
  Future<void> reset() async {
    await _playerHandler?.player.reset();
    notifyListeners();
  }

  void togglePlayDoneAutoClose() {
    _playerHandler?.player.autoClose.togglePlayDoneAutoClose();
    notifyListeners();
  }

  get playDoneAutoClose {
    return _playerHandler?.player.autoClose.openPlayDoneAutoClose ?? false;
  }

  autoCloseHandler(Duration duration) {
    return _playerHandler?.player.autoClose.close(duration);
  }

  // 监听播放进度
  StreamSubscription<Duration>? listenPosition(
    void Function(Duration)? onData,
  ) {
    return _audio?.positionStream.listen(onData);
  }
}
