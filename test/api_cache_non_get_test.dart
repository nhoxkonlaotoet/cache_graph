import 'package:cache_graph/api_cache_delegate.dart';
import 'package:cache_graph/engine/interceptors_cache.dart';
import 'package:cache_graph/model/api_cache_config.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final allPaths = ApiCacheConfig.fromJson({
    'paths': ['*'],
    'ttlMinutes': 30,
    'allowNonGet': true,
  });
  final readOnlyPost = ApiCacheConfig.fromJson({
    'paths': ['api/v1/staff/permission'],
    'ttlHours': 24,
    'allow_non_get': true,
  });
  final getOnly = ApiCacheConfig.fromJson({
    'paths': ['api/v1/staff/list'],
    'ttlHours': 1,
  });

  setUp(() {
    ApiCacheDelegate.configs = () => [allPaths, readOnlyPost, getOnly];
  });

  tearDown(() {
    ApiCacheDelegate.configs = () => const [];
    ApiCacheDelegate.reFetch = null;
  });

  RequestOptions request(String path, String method, {dynamic data}) =>
      RequestOptions(baseUrl: 'https://host', path: path, method: method, data: data);

  test('allowNonGet is parsed and defaults to false', () {
    expect(readOnlyPost.allowNonGet, isTrue);
    expect(getOnly.allowNonGet, isFalse);
    expect(readOnlyPost.toString(), contains('allowNonGet: true'));
  });

  test('only an explicit allowNonGet rule caches a non-GET request', () {
    final interceptor = ReadCacheInterceptor();
    expect(interceptor.cacheConfigFor(request('/api/v1/staff/permission', 'POST')), same(readOnlyPost));
    expect(interceptor.cacheConfigFor(request('/api/v1/staff/list', 'POST')), isNull);
    expect(interceptor.cacheConfigFor(request('/api/v1/other', 'POST')), isNull);
    expect(interceptor.cacheConfigFor(request('/api/v1/other', 'GET')), same(allPaths));
  });

  test('non-GET cache key includes method and body; GET key is unchanged', () {
    final interceptor = ReadCacheInterceptor();
    final first = interceptor.cacheKeyFor(request('/api/v1/staff/permission', 'POST', data: ['a']));
    final second = interceptor.cacheKeyFor(request('/api/v1/staff/permission', 'POST', data: ['b']));
    expect(first, startsWith('https://host/api/v1/staff/permission#POST:'));
    expect(first, isNot(second));
    expect(Uri.decodeComponent(Uri.parse(first).fragment), 'POST:["a"]');
    expect(
      interceptor.cacheKeyFor(request('/api/v1/staff/list?b=2&a=1', 'GET')),
      'https://host/api/v1/staff/list?a=1&b=2',
    );
  });

  test('background refetch skips non-GET entries', () async {
    final refetched = <Uri>[];
    ApiCacheDelegate.reFetch = (uri) async => refetched.add(uri);
    final interceptor = ReadCacheInterceptor();
    interceptor.silentRefetchAll([
      interceptor.cacheKeyFor(request('/api/v1/staff/permission', 'POST', data: ['a'])),
      interceptor.cacheKeyFor(request('/api/v1/staff/list', 'GET')),
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(refetched, [Uri.parse('https://host/api/v1/staff/list')]);
  });
}
