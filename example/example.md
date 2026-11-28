# Cache Graph example

Create a Dio client once during app startup. Configure the cache before opening its SQLite database so the current relationships are loaded when the database opens.

```dart
import 'package:cache_graph/api_cache.dart';
import 'package:cache_graph/model/api_cache_config.dart';
import 'package:cache_graph/model/api_cache_relationship.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';

Future<Dio> createCachedDio(String userId) async {
  WidgetsFlutterBinding.ensureInitialized();

  final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));

  ApiCache.configure(
    isEnabled: () => true,
    configs: () => const [
      ApiCacheConfig(
        paths: ['v1/customers'],
        ttl: Duration(minutes: 15),
        scope: ApiCacheScope.loginSession,
        allowStale: true,
      ),
    ],
    relationships: () => const [
      ApiCacheRelationship(
        writePaths: [ApiCacheWritePath(path: 'v1/customers')],
        stalePaths: [ApiCacheStalePath(path: 'v1/customers', refetch: true)],
      ),
    ],
    reFetch: (uri) async {
      await dio.getUri(uri);
    },
  );

  dio.interceptors.addAll([
    ApiCache.readCacheInterceptor,
    ApiCache.writeCacheInterceptor,
    ApiCache.staleCacheInterceptor,
  ]);

  ApiCache.startLoginSession();
  await ApiCache.openDatabase(id: userId);
  return dio;
}
```

Use the returned client for both reads and writes:

```dart
final dio = await createCachedDio('current-user-id');

await dio.get('/v1/customers');
await dio.get('/v1/customers'); // May be served from SQLite.
await dio.post('/v1/customers', data: {'name': 'Example'});
// The POST invalidates cached GET responses for this path.

await ApiCache.closeDatabase(); // Call on logout, not after every request.
dio.close();
```

A `loginSession` rule applies only after `startLoginSession()`. In production, keep the Dio client and database open for the signed-in session. The example URL and user ID are placeholders; replace them with your app's values. For a fallback policy covering every GET endpoint, use `paths: ['*']`.
