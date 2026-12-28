import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bbmusic/utils/cover_image.dart';
import 'package:flutter_test/flutter_test.dart';

// 画一张左右两侧红色、中间绿色的图片，返回 PNG 数据
Future<Uint8List> _png(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final w = width.toDouble(), h = height.toDouble();
  canvas.drawRect(ui.Rect.fromLTWH(0, 0, w, h), ui.Paint()..color = const ui.Color(0xFFFF0000));
  canvas.drawRect(ui.Rect.fromLTWH(w / 4, 0, w / 2, h), ui.Paint()..color = const ui.Color(0xFF00FF00));
  final image = await recorder.endRecording().toImage(width, height);
  return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

Future<ui.Image> _decode(String cover) async {
  final codec = await ui.instantiateImageCodec(embeddedCoverBytes(cover));
  return (await codec.getNextFrame()).image;
}

void main() {
  test('大图缩小到长边 640，保留完整画面', () async {
    final cover = await embedCover(await _png(1200, 600));
    expect(isEmbeddedCover(cover), isTrue);
    final image = await _decode(cover);
    expect((image.width, image.height), (640, 320));
    final data = (await image.toByteData())!;
    // 左上角仍是原图边缘的红色，说明没有裁掉两侧
    expect(data.getUint8(4 * 5), greaterThan(235));
    expect(data.getUint8(4 * 5 + 1), lessThan(20));
  });

  test('透明的部分变成白色', () async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder);
    final empty = await recorder.endRecording().toImage(20, 20);
    final png = (await empty.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    final image = await _decode(await embedCover(png));
    expect((await image.toByteData())!.getUint8(0), greaterThan(250));
  });

  test('小图不放大', () async {
    final image = await _decode(await embedCover(await _png(60, 90)));
    expect((image.width, image.height), (60, 90));
  });

  test('网络地址不是本地图片；损坏的数据返回空', () {
    expect(isEmbeddedCover('https://i0.hdslb.com/a.jpg'), isFalse);
    expect(isEmbeddedCover(''), isFalse);
    expect(embeddedCoverBytes('data:image/png;base64,###'), isEmpty);
  });

  test('不是图片的文件抛出异常', () {
    expect(embedCover(Uint8List.fromList([1, 2, 3])), throwsA(anything));
  });
}
