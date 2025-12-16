import 'dart:convert';
import 'dart:typed_data';
import 'package:convert/convert.dart';
import 'package:encrypt/encrypt.dart' as ep;
import 'package:crypto/crypto.dart';
import 'package:pointycastle/digests/sha256.dart';
import 'package:pointycastle/key_derivators/api.dart';
import 'package:pointycastle/key_derivators/pbkdf2.dart';
import 'package:pointycastle/macs/hmac.dart';

class Encrypt {
  late final String password;
  late final Uint8List salt;
  late final Uint8List iv;
  late final ep.Key _key;

  int? appID;
  String? appSign;

  static final Encrypt shared = Encrypt();

  Encrypt() {
    password = "123123";
    salt = base64.decode("YWFhYWFhYWFhYWFhYWFhYQ==");
    iv = base64.decode("YmJiYmJiYmJiYmJiYmJiYg==");
    _validateParameters();
    _key = _deriveKey();
  }

  // 验证参数有效性
  void _validateParameters() {
    if (password.isEmpty) throw ArgumentError('Password cannot be empty');
    if (salt.length < 8) throw ArgumentError('Salt must be at least 8 bytes');
    if (iv.length != 16) throw ArgumentError('IV must be exactly 16 bytes');
  }

  ep.Key _deriveKey() {
    final hmac = HMac(SHA256Digest(), 64); // SHA256 区块大小=64字节

    final generator = PBKDF2KeyDerivator(hmac)
      ..init(Pbkdf2Parameters(salt, 10000, 32)); // 32字节 = 256位

    final keyBytes = generator.process(utf8.encode(password));
    return ep.Key(keyBytes);
  }

  // // 按行加密字符串，换行符不加密
  // String encrypt(String text) {
  //   if (text.isEmpty) return "";
  //   final encrypter = ep.Encrypter(ep.AES(_key, mode: ep.AESMode.cbc));
  //   // 按行加密
  //   final lines = text.split('\n');
  //   final encryptedLines = lines.map((line) {
  //     if (line.isEmpty) return "";
  //     final encrypted = encrypter.encrypt(line, iv: ep.IV(iv));
  //     return base64.encode(encrypted.bytes);
  //   }).toList();
  //   return encryptedLines.join('\n');
  // }

  // // 按行解密字符串，换行符不解密
  // String decrypt(String text) {
  //   if (text.isEmpty) return "";
  //   final encrypter = ep.Encrypter(ep.AES(_key, mode: ep.AESMode.cbc));
  //   final lines = text.split('\n');
  //   final decryptedLines = lines.map((line) {
  //     if (line.isEmpty) return "";
  //     final t = base64.decode(line);
  //     return encrypter.decrypt(ep.Encrypted(t), iv: ep.IV(iv));
  //   }).toList();
  //   return decryptedLines.join('\n');
  // }

  // 加密二进制数据
  Uint8List encryptBytes(Uint8List data) {
    final encrypter = ep.Encrypter(ep.AES(_key, mode: ep.AESMode.cbc));
    final encrypted = encrypter.encryptBytes(data, iv: ep.IV(iv));
    return encrypted.bytes;
  }

  // 解密二进制数据
  List<int> decryptBytes(Uint8List cipherText) {
    final encrypter = ep.Encrypter(ep.AES(_key, mode: ep.AESMode.cbc));
    return encrypter.decryptBytes(ep.Encrypted(cipherText), iv: ep.IV(iv));
  }

  // ================== 无 Base64 版本 ==================
  // 需求：去掉 Base64 以避免 4/3 膨胀；输出为二进制 Uint8List。
  // 由于原实现按行处理且依赖可打印编码，现在采用自定义帧格式：
  // [lineCount(uint32)] { [cipherLen(uint32)] [cipherBytes] } * lineCount
  // cipherBytes 为 AES-CBC(PKCS7) 结果；空行 cipherLen=0。
  // 注意：使用同一固定 IV + CBC 会暴露模式特征，若安全要求更高应改为随机 IV/CTR 并外部传递 IV。
  Uint8List encryptToBytes(String text) {
    if (text.isEmpty) {
      // lineCount = 1 (空字符串视为单一空行) -> 4 bytes + 4 bytes length(0)
      final out = BytesBuilder();
      final bd = ByteData(8);
      bd.setUint32(0, 1); // 1 line
      bd.setUint32(4, 0); // empty line
      out.add(bd.buffer.asUint8List());
      return out.toBytes();
    }
    final encrypter = ep.Encrypter(ep.AES(_key, mode: ep.AESMode.cbc));
    final lines = text.split('\n');
    final out = BytesBuilder();
    final header = ByteData(4)..setUint32(0, lines.length);
    out.add(header.buffer.asUint8List());
    for (final line in lines) {
      if (line.isEmpty) {
        final lenBytes = ByteData(4)..setUint32(0, 0);
        out.add(lenBytes.buffer.asUint8List());
        continue;
      }
      final encrypted = encrypter.encrypt(line, iv: ep.IV(iv));
      final bytes = encrypted.bytes;
      final lenBytes = ByteData(4)..setUint32(0, bytes.length);
      out.add(lenBytes.buffer.asUint8List());
      out.add(bytes);
    }
    return out.toBytes();
  }

  // 解析 encryptToBytes 生成的二进制数据
  String decryptFromBytes(Uint8List data) {
    if (data.isEmpty) return "";
    final bd = ByteData.sublistView(data);
    int offset = 0;
    if (data.length < 4) {
      throw ArgumentError('cipher data too short');
    }
    final lineCount = bd.getUint32(offset);
    offset += 4;
    final encrypter = ep.Encrypter(ep.AES(_key, mode: ep.AESMode.cbc));
    final lines = <String>[];
    for (int i = 0; i < lineCount; i++) {
      if (offset + 4 > data.length) {
        throw ArgumentError('unexpected end while reading length of line $i');
      }
      final clen = bd.getUint32(offset);
      offset += 4;
      if (clen == 0) {
        lines.add("");
        continue;
      }
      if (offset + clen > data.length) {
        throw ArgumentError('unexpected end while reading cipher of line $i');
      }
      final slice = data.sublist(offset, offset + clen);
      offset += clen;
      final plain = encrypter.decrypt(ep.Encrypted(slice), iv: ep.IV(iv));
      lines.add(plain);
    }
    return lines.join('\n');
  }

  String encrypt(String plainText) {
    try {
      String keyRaw = "666888";
      if (keyRaw.isEmpty || keyRaw.length > 16) {
        return plainText; // 与 Java 逻辑一致：长度>16直接返回原文
      }
      if (keyRaw.length < 16) {
        keyRaw = keyRaw.padRight(16, '\u0000');
      }
      final key = ep.Key(Uint8List.fromList(utf8.encode(keyRaw)));
      final encrypter = ep.Encrypter(
        ep.AES(key, mode: ep.AESMode.ecb, padding: 'PKCS7'),
      );
      final encrypted = encrypter.encrypt(plainText);
      return encrypted.base64;
    } catch (e) {
      return plainText; // 异常回退
    }
  }

  String decrypt(String cipherBase64) {
    try {
      String keyRaw = "666888";
      if (keyRaw.isEmpty || keyRaw.length > 16) {
        return cipherBase64; // 与 Java: key 无效时返回输入
      }
      if (keyRaw.length < 16) {
        keyRaw = keyRaw.padRight(16, '\u0000');
      }
      final key = ep.Key(Uint8List.fromList(utf8.encode(keyRaw)));
      final encrypter = ep.Encrypter(
        ep.AES(key, mode: ep.AESMode.ecb, padding: 'PKCS7'),
      );
      try {
        return encrypter.decrypt64(cipherBase64);
      } catch (e) {
        return cipherBase64; // Base64 / 解密失败，按 Java 返回原输入
      }
    } catch (_) {
      return cipherBase64;
    }
  }
}

/// 加密模式：CBC
/// 偏移量模式：PKCS7
/// iv算法：key 的 md5 值截取后16位字符串，并对字符串进行反转；如：abcdefg 反转后：gfedcba
class EncryptUtil {
  /// MD5加密
  static String generateMd5(String data) {
    var content = const Utf8Encoder().convert(data);
    var digest = md5.convert(content);
    return hex.encode(digest.bytes);
  }

  /// 获取偏移量
  /// [key]密钥
  static String getIV(String key) {
    // 对密钥进行MD5加密
    final str = generateMd5(key);
    // 获取加密后16位数
    final str1 = str.substring(str.length - 16, str.length);
    // 反转字符串,得到解密的偏移量
    final str2 = str1.split('').reversed.join();
    return str2;
  }

  /// 获取密钥
  static String getKey() {
    // String str = DeviceCache.hasKey()
    //     ? DeviceCache.key
    //     : '18a8e4a4e7fc6dfa6e90d0b7ecb4ae38';
    return '18a8e4a4e7fc6dfa6e90d0b7ecb4ae38';
  }

  ///aes加密函数
  static String aesEncode(String content) {
    //加密key
    final key = ep.Key.fromUtf8(getKey());
    //偏移量
    final iv = ep.IV.fromUtf8(getIV(getKey()));
    //设置cbc模式
    final encrypter = ep.Encrypter(
      ep.AES(key, mode: ep.AESMode.cbc, padding: 'PKCS7'),
    );
    //加密
    final encrypted = encrypter.encrypt(content, iv: iv);
    return encrypted.base64;
  }

  ///aes解密函数
  static String aesDecrypted(String content, {String? secretKey}) {
    secretKey ??= getKey();
    //加密key
    final key = ep.Key.fromUtf8(secretKey);
    //偏移量
    final iv = ep.IV.fromUtf8(getIV(secretKey));
    //设置cbc模式
    final encrypter = ep.Encrypter(
      ep.AES(key, mode: ep.AESMode.cbc, padding: 'PKCS7'),
    );
    //解密
    return encrypter.decrypt64(content, iv: iv);
  }

  // ================== 与提供的 Java 版 AES/ECB/PKCS5Padding 等价实现 ==================
  // Java 代码逻辑回顾：
  // 1. 若 key == null 或 key.length > 16 -> 返回原文 / 原密文，不加密/不解密。
  // 2. key 长度 < 16 用 \u0000 右侧补齐到 16。
  // 3. 使用 AES/ECB/PKCS5Padding (等价于 PKCS7 for 16-byte block)。
  // 4. 加密结果 Base64；异常时返回原文。
  // 注意：ECB 模式会泄露数据模式，不推荐生产使用，仅为兼容。

  static String aesEncryptEcb(String plainText, String keyRaw) {
    try {
      if (keyRaw.isEmpty || keyRaw.length > 16) {
        return plainText; // 与 Java 逻辑一致：长度>16直接返回原文
      }
      if (keyRaw.length < 16) {
        keyRaw = keyRaw.padRight(16, '\u0000');
      }
      final key = ep.Key(Uint8List.fromList(utf8.encode(keyRaw)));
      final encrypter = ep.Encrypter(
        ep.AES(key, mode: ep.AESMode.ecb, padding: 'PKCS7'),
      );
      final encrypted = encrypter.encrypt(plainText);
      return encrypted.base64;
    } catch (_) {
      return plainText; // 异常回退
    }
  }

  static String aesDecryptEcb(String cipherBase64, String keyRaw) {
    try {
      if (keyRaw.isEmpty || keyRaw.length > 16) {
        return cipherBase64; // 与 Java: key 无效时返回输入
      }
      if (keyRaw.length < 16) {
        keyRaw = keyRaw.padRight(16, '\u0000');
      }
      final key = ep.Key(Uint8List.fromList(utf8.encode(keyRaw)));
      final encrypter = ep.Encrypter(
        ep.AES(key, mode: ep.AESMode.ecb, padding: 'PKCS7'),
      );
      try {
        return encrypter.decrypt64(cipherBase64);
      } catch (_) {
        return cipherBase64; // Base64 / 解密失败，按 Java 返回原输入
      }
    } catch (_) {
      return cipherBase64;
    }
  }
}
