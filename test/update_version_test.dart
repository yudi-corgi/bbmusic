import 'package:bbmusic/utils/update_version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isUpdateVersion', () {
    test('段数相同', () {
      expect(isUpdateVersion('1.6.0', '1.5.1'), isTrue);
      expect(isUpdateVersion('1.5.1', '1.6.0'), isFalse);
      expect(isUpdateVersion('1.5.1', '1.5.1'), isFalse);
      expect(isUpdateVersion('2.0.0', '1.9.9'), isTrue);
    });

    test('按数字比较，不按字符串比较', () {
      // 按字符串比较的话 "10" < "9"
      expect(isUpdateVersion('1.10.0', '1.9.0'), isTrue);
    });

    test('新版本段数更多：缺少的段当作 0', () {
      expect(isUpdateVersion('1.5.1', '1.5'), isTrue);
      expect(isUpdateVersion('1.5.0', '1.5'), isFalse);
    });

    test('旧版本段数更多：缺少的段当作 0', () {
      expect(isUpdateVersion('1.5', '1.5.1'), isFalse);
      expect(isUpdateVersion('1.6', '1.5.1'), isTrue);
    });

    test('有不是数字的段：当作 0，不抛异常', () {
      expect(isUpdateVersion('1.6.0-beta', '1.5.1'), isTrue);
      expect(isUpdateVersion('abc', '1.5.1'), isFalse);
    });

    test('空字符串返回 false', () {
      expect(isUpdateVersion('', '1.5.1'), isFalse);
      expect(isUpdateVersion('1.5.1', ''), isFalse);
    });
  });
}
