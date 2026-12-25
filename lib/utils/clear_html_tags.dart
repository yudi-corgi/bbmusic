String clearHtmlTags(String htmlText) {
  RegExp exp = RegExp(r"<[^>]*>", multiLine: true, caseSensitive: true);
  return htmlText
      .replaceAll(exp, '')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll(RegExp(r'&nbsp;|&amp;'), ' ')
      .replaceAll(RegExp(r'】'), '-')
      .replaceAll('【', '');
}

/// 将 mm:ss 格式的时间转换为 秒
int duration2seconds(String durationStr) {
  if (durationStr.isEmpty) {
    return 0;
  }
  List<String> parts = durationStr.split(':');
  if (parts.length < 2) {
    return 0;
  }
  int minutes = int.tryParse(parts[0]) ?? 0;
  int seconds = int.tryParse(parts[1]) ?? 0;
  return minutes * 60 + seconds;
}

/// 将秒数转换为时长文本：不足 1 小时显示 mm:ss，达到 1 小时显示 hh:mm:ss
String seconds2duration(int seconds) {
  final h = seconds ~/ 3600;
  final m = seconds % 3600 ~/ 60;
  final s = seconds % 60;

  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');

  if (h == 0) {
    return '$mm:$ss';
  }

  return '${h.toString().padLeft(2, '0')}:$mm:$ss';
}
