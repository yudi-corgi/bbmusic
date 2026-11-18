import 'dart:async';

// 节流方法
class Throttle {
  final Duration duration;
  Timer? _timer;

  Throttle(this.duration);

  void call(Function callback) {
    if (_timer?.isActive ?? false) return;  // 冷却中：丢弃
    callback();                             // 第一次：立即执行
    _timer = Timer(duration, () {});        // 开始 1 秒冷却
  }
}

/// url 处理
String thumbUrl(String url, {int size = 120}) {

  var result = url;
  
  // 1. 去掉百度图片中转，获取实际地址
  // 示例：https://image.baidu.com/search/down?url=http://i0.hdslb.com/bfs/archive/b1c79744dcf00a7d40dbbf7a6d27ec4c2d2fbb01.png
  final uri = Uri.tryParse(result);
  if (uri != null && uri.host == 'image.baidu.com' && uri.queryParameters['url'] != null) {
    result = uri.queryParameters['url']!;
  }

  // 2. B 站图片 CDN：让服务器返回缩略图
  if (result.contains('hdslb.com') && !result.contains('@')) {
    // 通过 @120w_120h_1c.webp 这种格式传递宽高来控制缩略图大小
    result = '$result@${size}w_${size}h_1c.webp';
  }

  return result;
}
