import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

// 由密码派生密钥时的迭代次数。次数越多，暴力猜密码越慢
const _iterations = 100000;

/// 用密码加密一段文本，返回可以直接写入文件的内容
Future<Map<String, dynamic>> encryptWithPassword(
  String plainText,
  String password,
) async {
  // 盐：每次导出都随机生成，同一个密码每次派生出的密钥都不同
  final random = Random.secure();
  final salt = List<int>.generate(16, (_) => random.nextInt(256));

  final key = await _deriveKey(password, salt, _iterations);
  // nonce（一次性随机数）由库自动生成，放在返回的 box 里
  final box = await AesGcm.with256bits().encrypt(
    utf8.encode(plainText),
    secretKey: key,
  );

  return {
    'encrypted': true,
    'kdf': 'pbkdf2-sha256',
    'iterations': _iterations,
    'salt': base64Encode(salt),
    'nonce': base64Encode(box.nonce),
    'mac': base64Encode(box.mac.bytes),
    'data': base64Encode(box.cipherText),
  };
}

/// 用密码解密 [encryptWithPassword] 生成的内容，返回原来的文本
///
/// 密码错误或内容被改动时，抛出 [SecretBoxAuthenticationError]
Future<String> decryptWithPassword(
  Map<String, dynamic> file,
  String password,
) async {
  final key = await _deriveKey(
    password,
    base64Decode(file['salt']),
    file['iterations'],
  );
  final box = SecretBox(
    base64Decode(file['data']),
    nonce: base64Decode(file['nonce']),
    mac: Mac(base64Decode(file['mac'])),
  );
  final clearBytes = await AesGcm.with256bits().decrypt(box, secretKey: key);
  return utf8.decode(clearBytes);
}

// 由密码派生出 256 位的密钥（PBKDF2-HMAC-SHA256）
Future<SecretKey> _deriveKey(String password, List<int> salt, int iterations) {
  final pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: 256,
  );
  return pbkdf2.deriveKeyFromPassword(password: password, nonce: salt);
}