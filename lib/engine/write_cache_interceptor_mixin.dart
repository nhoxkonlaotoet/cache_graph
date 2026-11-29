part of 'interceptors_cache.dart';

mixin WriteCacheInterceptorMixin on BaseCacheInterceptorMixin {
  ApiCacheRelationshipDatabase get relationshipDatabase;

  Future<void> cache(Response<dynamic> response) async {
    final options = response.requestOptions;
    final config = cacheConfigFor(options);
    if (options.extra[_cacheHitExtraKey] == true ||
        config == null ||
        !cacheDatabase.isAvailable) {
      return;
    }

    try {
      final cacheKey = cacheKeyFor(options);
      await cacheDatabase.saveResponse(
        cacheKey: cacheKey,
        path: cachePathFor(options),
        responseBody: await encodeStoredBody(jsonEncode(response.data), cacheKey),
        scope: config.scope,
        allowStale: config.allowStale,
        appSessionId: ApiCacheSession.appSessionId,
        loginSessionId: ApiCacheSession.loginSessionId,
        ttl: config.ttl,
      );
    } catch (_) {
      // Cache write is best-effort and must not change the API result.
    }
  }

  Future<void> invalidateRelatedCaches(Response<dynamic> response) async {
    final options = response.requestOptions;
    const writeMethods = {'POST', 'PUT', 'PATCH', 'DELETE'};
    // A cacheable non-GET request is a read, so it does not invalidate others.
    if (!writeMethods.contains(options.method.toUpperCase()) ||
        cacheConfigFor(options) != null ||
        !cacheDatabase.isAvailable ||
        !relationshipDatabase.isAvailable) {
      return;
    }

    try {
      final staleRelationships = await relationshipDatabase.queryStalePaths(
        normalizePath(options.uri.path),
        requestBody: requestBodyFor(options),
      );
      final stalePaths = staleRelationships.map((item) => item.path).toList();
      if (stalePaths.isEmpty) return;
      debugPrint(
        '[ApiCache] ${options.method.toUpperCase()} ${options.uri.path} '
        'will stale: ${stalePaths.join(', ')}',
      );

      final cacheKeys = await cacheDatabase.queryCacheKeysForPaths(stalePaths);
      if (cacheKeys.isEmpty) return;
      final refetchPaths = staleRelationships
          .where((item) => item.reFetch)
          .map((item) => item.path)
          .toList();
      final refetchCacheKeys = refetchPaths.isEmpty
          ? const <String>[]
          : await cacheDatabase.queryCacheKeysForPaths(refetchPaths);
      debugPrint('[ApiCache] soft-delete invalidated cache entries: ${cacheKeys.join('\n')}');
      await cacheDatabase.markResponsesDeleted(cacheKeys);
      if (refetchCacheKeys.isNotEmpty) {
        debugPrint(
          '[ApiCache] silent refetch entries: ${refetchCacheKeys.join('\n')}',
        );
        silentRefetchAll(refetchCacheKeys);
      }
    } catch (_) {
      // Invalidating cache must not change a successful mutation response.
    }
  }

}
