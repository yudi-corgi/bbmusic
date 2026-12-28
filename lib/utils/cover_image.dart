import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

/// 封面是否为直接存在歌单数据里的图片（从本地选择的），否则是网络地址
bool isEmbeddedCover(String cover) => cover.startsWith('data:image/');

// 解码结果按封面内容缓存：Flutter 按字节对象识别图片，每次重建都重新解码会闪烁
final _decoded = <String, Uint8List>{};

/// 取出封面的图片数据，内容损坏时返回空，由图片组件的 errorBuilder 处理
Uint8List embeddedCoverBytes(String cover) {
  return _decoded.putIfAbsent(cover, () {
    try {
      return base64Decode(cover.substring(cover.indexOf(',') + 1));
    } on FormatException {
      return Uint8List(0);
    }
  });
}

/// 把选择的图片缩小到长边不超过 [maxSide] 像素、压缩成 JPEG，转成可以直接存进歌单的文本。
/// 不存图片路径：原图删除、导出到其他设备后路径就失效了
Future<String> embedCover(Uint8List bytes, {int maxSide = 640}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  // 解码时直接缩小，避免把几千万像素的原图整张读进内存；小图不放大
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (width, height) {
      final scale = min(1.0, maxSide / max(width, height));
      return ui.TargetImageSize(
        width: max(1, (width * scale).round()),
        height: max(1, (height * scale).round()),
      );
    },
  );
  final image = (await codec.getNextFrame()).image;
  codec.dispose();

  // JPEG 没有透明通道，透明的部分垫成白色，否则会变黑
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder)
    ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src)
    ..drawImage(image, ui.Offset.zero, ui.Paint());
  final flat = await recorder.endRecording().toImage(image.width, image.height);
  image.dispose();
  final data = (await flat.toByteData())!;
  final jpg = img.encodeJpg(
    img.Image.fromBytes(width: flat.width, height: flat.height, bytes: data.buffer, numChannels: 4),
    quality: 80,
  );
  flat.dispose();
  return 'data:image/jpeg;base64,${base64Encode(jpg)}';
}
