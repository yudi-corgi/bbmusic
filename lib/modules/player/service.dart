import 'package:audio_service/audio_service.dart';
import 'package:bbmusic/modules/player/instance.dart';
import 'package:just_audio/just_audio.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';

class AudioPlayerHandler extends BaseAudioHandler {
  final BBPlayer player = BBPlayer();
  double get _speed => player.audio.speed;
  MusicItem? get current => player.current;

  AudioPlayerHandler() {
    // 状态都从播放器读取，所以不论播放、暂停、切歌是从哪里触发的（界面、通知栏、定时关闭、自动切歌），
    // 只要播放状态变化就同步给系统
    player.audio.playerStateStream.listen((state) {
      _updateMediaItem();
      _broadcastState();
    });
    // 切歌、准备播放的状态变化，也要同步给系统
    player.playPending.addListener(_broadcastState);
    _updateMediaItem();
    // 调整倍速不会触发 playerStateStream，单独同步，系统才会按新的速度推算通知栏的进度
    player.audio.speedStream.listen((speed) {
      _broadcastState();
    });
    // 时长变化时按当前歌曲重新生成，不能沿用 mediaItem.value：切歌时时长可能先于播放状态变化，
    // 那时 mediaItem.value 还是上一首，会把上一首重新推给系统，通知栏、锁屏闪回上一首
    player.audio.durationStream.listen((_) => _updateMediaItem());
  }
  // 状态的同步交给构造函数里的监听，这里只负责转发
  @override
  Future<void> play({MusicItem? music}) => player.play(music: music);

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.audio.seek(position);

  @override
  Future<void> skipToPrevious() => player.prev();

  @override
  Future<void> skipToNext() => player.next();

  void _updateMediaItem() {
    if (player.current != null) {
      final newItem = music2mediaItem(player.current!);
      mediaItem.add(newItem.copyWith(
        duration: player.audio.duration ?? newItem.duration,
      ));
    }
  }

  void _broadcastState() {
    // 切歌、准备播放期间，按「正在播放」报告（见 BBPlayer.playPending）
    final playing = player.audio.playing || player.playPending.value;
    final controls = [
      MediaControl.skipToPrevious,
      if (playing) MediaControl.pause else MediaControl.play,
      MediaControl.skipToNext,
    ];
    var processingState = const {
      // idle：停止、重置、播放失败时。系统收到 idle 会移除通知
      ProcessingState.idle: AudioProcessingState.idle,
      ProcessingState.loading: AudioProcessingState.loading,
      ProcessingState.buffering: AudioProcessingState.buffering,
      ProcessingState.ready: AudioProcessingState.ready,
      ProcessingState.completed: AudioProcessingState.completed,
    }[player.audio.processingState]!;
    // 加载失败后、2 秒后自动切歌之前，播放器是 idle。
    // 系统收到 idle 或 playing 为 false 会结束前台服务、释放唤醒锁，App 在后台随即被挂起，切歌的定时器要等打开 App 才执行。
    // 所以只有真正停下时才报告 idle，否则报告 loading
    if (processingState == AudioProcessingState.idle && playing) {
      processingState = AudioProcessingState.loading;
    }
    playbackState.add(playbackState.value.copyWith(
      controls: controls,
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices:
          List.generate(controls.length, (i) => i).toList(),
      processingState: processingState,
      playing: playing,
      updatePosition: player.audio.position,
      bufferedPosition: player.audio.bufferedPosition,
      speed: _speed,
      queueIndex: player.audio.currentIndex,
    ));
  }
}

MediaItem music2mediaItem(MusicItem music) {
  return MediaItem(
    id: music.id,
    title: music.name,
    album: music.author,
    artist: music.author,
    duration: Duration(seconds: music.duration),
    artUri: Uri.parse(music.cover),
  );
}
