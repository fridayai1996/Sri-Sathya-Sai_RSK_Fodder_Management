import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

class PasswordHasher {
  static final _rand = Random.secure();

  static String generateSalt([int bytes = 16]) {
    final data = List<int>.generate(bytes, (_) => _rand.nextInt(256));
    return base64UrlEncode(data);
  }

  static String hash(String password, String salt) {
    // Iterative salted SHA-256 for local pilot auth (not a replacement for
    // server-side Argon2id/scrypt in production government deployment).
    List<int> digest = utf8.encode('$salt:$password');
    for (var i = 0; i < 1000; i++) {
      digest = sha256.convert(digest).bytes;
    }
    return base64UrlEncode(digest);
  }

  static bool verify(String password, String salt, String expectedHash) {
    final actual = hash(password, salt);
    if (actual.length != expectedHash.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return diff == 0;
  }

  static String generateUuid() {
    final b = List<int>.generate(16, (_) => _rand.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    String hex(int v) => v.toRadixString(16).padLeft(2, '0');
    return '${b.sublist(0, 4).map(hex).join()}'
        '-${b.sublist(4, 6).map(hex).join()}'
        '-${b.sublist(6, 8).map(hex).join()}'
        '-${b.sublist(8, 10).map(hex).join()}'
        '-${b.sublist(10, 16).map(hex).join()}';
  }
}
