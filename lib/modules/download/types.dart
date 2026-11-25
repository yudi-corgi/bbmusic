import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:dio/dio.dart';

// 下载任务：只存在于内存里，App 关闭后未完成的任务直接丢弃
class DownloadTask {
  final MusicItem music;
  // 保存路径：桌面端在加入任务时由用户选好；Android 在开始下载时才确定（同名加序号）
  String? savePath;
  DownloadStatus status = DownloadStatus.waiting;
  // 已下载的字节数、总字节数（未知时为 -1）
  int received = 0;
  int total = -1;
  // 用来中断正在进行的网络请求（取消、暂停）。
  // 一个 CancelToken 被 cancel 之后就一直是取消状态，所以每次开始下载时换一个新的
  CancelToken cancelToken = CancelToken();
  // 下载流程（_run）是否还在执行。暂停、取消后请求要过一会儿才真正结束，
  // 结束前不能重新开始，否则两次下载会同时写同一个临时文件
  bool active = false;

  DownloadTask(this.music, {this.savePath});

  // 保存到本地：只存恢复任务需要的信息。
  // 进度不存（看临时文件的长度）；状态只记是否失败，其他的重启后一律是已暂停
  Map<String, dynamic> toJson() => {
        'music': music.toJson(),
        'savePath': savePath,
        'total': total,
        'failed': status == DownloadStatus.fail,
      };

  DownloadTask.fromJson(Map<String, dynamic> json)
      : music = MusicItem.fromJson(json['music']),
        savePath = json['savePath'],
        total = json['total'],
        status = json['failed'] == true ? DownloadStatus.fail : DownloadStatus.paused;

  // 下载进度 0~1；总大小未知时为 null，进度条显示为来回滚动的样式
  double? get progress => total > 0 ? received / total : null;
  // 下载速度（字节/秒），由定时器每秒更新一次
  int speed = 0;
  // 上次计算速度的时间，以及当时已下载的字节数
  DateTime _speedTime = DateTime.now();
  int _speedBytes = 0;

  // 开始下载（或从断点继续）时调用：已下载从 offset 算起，速度重新计算。
  // 排队、暂停的时间不能算进速度里，所以计时也从现在开始
  void startProgress(int offset) {
    received = offset;
    speed = 0;
    _speedTime = DateTime.now();
    _speedBytes = offset;
  }

    // 收到新数据：更新进度
  void updateProgress(int received, int total) {
    this.received = received;
    this.total = total;
  }

  // 定时器每秒调用一次：按这段时间里新增的字节数计算速度。
  // 不放在收到数据时算：断网后收不到数据，速度会一直停在断网前的值；
  // 由定时器来算，这一秒没收到数据，增量就是 0，速度也就是 0
  void updateSpeed() {
    final now = DateTime.now();
    final ms = now.difference(_speedTime).inMilliseconds;
    if (ms <= 0) return;
    speed = (received - _speedBytes) * 1000 ~/ ms;
    _speedTime = now;
    _speedBytes = received;
  }

}

enum DownloadStatus {
  waiting, // 等待中：同时下载的数量已满，排队
  downloading, // 下载中
  paused, // 已暂停：保留已下载的部分，继续时从断点下载
  fail, // 失败：保留已下载的部分，重试时从断点下载
}