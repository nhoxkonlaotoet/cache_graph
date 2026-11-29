import 'dart:convert';

import 'package:cryptography/cryptography.dart';

/// AES-256-GCM for cached response bodies.
///
/// Stored format: `gcm1:` + base64(nonce 12 bytes + ciphertext + MAC 16 bytes).
/// The cache key is bound as associated data, so an entry copied to another
/// row does not decrypt.
class ApiCacheCipher {
  ApiCacheCipher._();

  static const prefix = 'gcm1:';
  static const keyLength = 32;
  static final _algorithm = AesGcm.with256bits();

  static bool isEncrypted(String value) => value.startsWith(prefix);

  static Future<String> encrypt(String plainText, {required List<int> key, required String cacheKey}) async {
    final box = await _algorithm.encrypt(
      utf8.encode(plainText),
      secretKey: SecretKey(key),
      aad: utf8.encode(cacheKey),
    );
    return prefix + base64Encode(box.concatenation());
  }

  /// Returns null when [value] is not encrypted, or the key, cache key or data do not match.
  static Future<String?> decrypt(String value, {required List<int> key, required String cacheKey}) async {
    if (!isEncrypted(value)) return null;
    try {
      final box = SecretBox.fromConcatenation(
        base64Decode(value.substring(prefix.length)),
        nonceLength: _algorithm.nonceLength,
        macLength: _algorithm.macAlgorithm.macLength,
      );
      final clear = await _algorithm.decrypt(
        box,
        secretKey: SecretKey(key),
        aad: utf8.encode(cacheKey),
      );
      return utf8.decode(clear);
    } catch (_) {
      return null;
    }
  }
}
