import 'package:cache_graph/api_cache_delegate.dart';
import 'package:cache_graph/engine/api_cache_cipher.dart';
import 'package:cache_graph/engine/interceptors_cache.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final key = List<int>.generate(32, (i) => i);
  final otherKey = List<int>.generate(32, (i) => 31 - i);
  const cacheKey = 'https://host/api/v1/customer/m?page=0';
  const body = '{"data":[{"name":"Tạp hóa Phong Phú"}]}';

  tearDown(() {
    ApiCacheDelegate.encryptionKey = () => null;
    ApiCacheDelegate.logError = null;
  });

  test('encrypts with a fresh nonce and decrypts back', () async {
    final first = await ApiCacheCipher.encrypt(body, key: key, cacheKey: cacheKey);
    final second = await ApiCacheCipher.encrypt(body, key: key, cacheKey: cacheKey);
    expect(first, startsWith(ApiCacheCipher.prefix));
    expect(first, isNot(contains('Phong')));
    expect(first, isNot(second));
    expect(await ApiCacheCipher.decrypt(first, key: key, cacheKey: cacheKey), body);
  });

  test('wrong key, other cache key or tampered data do not decrypt', () async {
    final stored = await ApiCacheCipher.encrypt(body, key: key, cacheKey: cacheKey);
    expect(await ApiCacheCipher.decrypt(stored, key: otherKey, cacheKey: cacheKey), isNull);
    expect(await ApiCacheCipher.decrypt(stored, key: key, cacheKey: '$cacheKey&page=1'), isNull);
    final tampered = '${stored.substring(0, stored.length - 4)}AAAA';
    expect(await ApiCacheCipher.decrypt(tampered, key: key, cacheKey: cacheKey), isNull);
    expect(await ApiCacheCipher.decrypt(body, key: key, cacheKey: cacheKey), isNull);
  });

  test('interceptor stores encrypted bodies only when a key is configured', () async {
    final interceptor = ReadCacheInterceptor();

    expect(await interceptor.encodeStoredBody(body, cacheKey), body);
    expect(await interceptor.decodeStoredBody(body, cacheKey), body);

    ApiCacheDelegate.encryptionKey = () => key;
    final stored = await interceptor.encodeStoredBody(body, cacheKey);
    expect(ApiCacheCipher.isEncrypted(stored), isTrue);
    expect(await interceptor.decodeStoredBody(stored, cacheKey), body);
    // A plain entry written before encryption was enabled is a miss.
    expect(await interceptor.decodeStoredBody(body, cacheKey), isNull);

    ApiCacheDelegate.encryptionKey = () => null;
    // An encrypted entry is a miss once encryption is turned off.
    expect(await interceptor.decodeStoredBody(stored, cacheKey), isNull);
  });

  test('a key of the wrong length is ignored and reported', () async {
    Object? reported;
    ApiCacheDelegate.logError = (e, _) async => reported = e;
    ApiCacheDelegate.encryptionKey = () => [1, 2, 3];
    final interceptor = ReadCacheInterceptor();
    expect(await interceptor.encodeStoredBody(body, cacheKey), body);
    expect(reported, isA<ArgumentError>());
  });
}
