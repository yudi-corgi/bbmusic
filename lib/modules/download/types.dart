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
  // 用来取消正在进行的网络请求
  final cancelToken = CancelToken();

  DownloadTask(this.music, {this.savePath});

  // 下载进度 0~1；总大小未知时为 null，进度条显示为来回滚动的样式
  double? get progress => total > 0 ? received / total : null;

  // 下载速度（字节/秒），大约每秒更新一次
  int speed = 0;
  // 上次计算速度的时间，以及当时已下载的字节数
  DateTime _speedTime = DateTime.now();
  int _speedBytes = 0;

  // 开始下载前清零：重试时进度从头算；排队等待的时间也不能算进速度里
  void reset() {
    received = 0;
    total = -1;
    speed = 0;
    _speedTime = DateTime.now();
    _speedBytes = 0;
  }

  // 收到新数据：更新进度；距离上次计算超过 1 秒，就按这段时间的增量重新计算速度
  void updateProgress(int received, int total) {
    this.received = received;
    this.total = total;
    final now = DateTime.now();
    final ms = now.difference(_speedTime).inMilliseconds;
    if (ms >= 1000) {
      speed = (received - _speedBytes) * 1000 ~/ ms;
      _speedTime = now;
      _speedBytes = received;
    }
  }

}

enum DownloadStatus {
  waiting, // 等待中：同时下载的数量已满，排队
  downloading, // 下载中
  fail, // 失败：可以重试或移除
}