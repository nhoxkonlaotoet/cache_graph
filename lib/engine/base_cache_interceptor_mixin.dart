part of 'interceptors_cache.dart';

mixin BaseCacheInterceptorMixin on Interceptor {
  ApiCacheResponseDatabase get cacheDatabase;

  bool get isApiCacheEnabled;

  /// GET requests use explicit rules first, then `*`. Other methods are cached
  /// only by an explicit rule with [ApiCacheConfig.allowNonGet].
  ApiCacheConfig? cacheConfigFor(RequestOptions options) {
    final isGet = options.method.toUpperCase() == 'GET';
    ApiCacheConfig? allPathsConfig;
    for (final config in ApiCacheDelegate.configs()) {
      if (!config.isValid || !_hasSessionFor(config.scope)) continue;
      if (!isGet && !config.allowNonGet) continue;
      if (config.paths.contains('*')) {
        if (isGet) allPathsConfig ??= config;
      } else if (config.matches(options.uri.path)) {
        return config;
      }
    }
    return allPathsConfig;
  }

  bool _hasSessionFor(ApiCacheScope scope) {
    return switch (scope) {
      ApiCacheScope.time || ApiCacheScope.appSession => true,
      ApiCacheScope.loginSession => ApiCacheSession.loginSessionId != null,
    };
  }

  String cacheKeyFor(RequestOptions options) {
    final uri = options.uri;
    final query = <String>{};
    uri.queryParametersAll.forEach((key, values) {
      for (final value in values) {
        query.add(
          '${Uri.encodeQueryComponent(key)}=${Uri.encodeQueryComponent(value)}',
        );
      }
    });
    final sortedQuery = query.toList()..sort();
    final base = uri.hasAuthority ? '${uri.origin}${uri.path}' : uri.path;
    final key = sortedQuery.isEmpty ? base : '$base?${sortedQuery.join('&')}';
    final method = options.method.toUpperCase();
    if (method == 'GET') return key;
    // Non-GET keys keep the request in the URL fragment, so they never collide
    // with GET keys and are never refetched as a GET.
    return '$key#$method:${Uri.encodeComponent(requestBodyFor(options))}';
  }

  String cachePathFor(RequestOptions options) => normalizePath(options.uri.path);

  String normalizePath(String path) => path.replaceFirst(RegExp(r'^/'), '');

  String requestBodyFor(RequestOptions options) {
    final data = options.data;
    if (data == null) return '';
    if (data is String) return data;
    try {
      return jsonEncode(data);
    } catch (_) {
      return data.toString();
    }
  }

  /// The configured key, or null when bodies are stored as plain text.
  /// A key of the wrong length is ignored and reported through `logError`.
  List<int>? encryptionKey() {
    final key = ApiCacheDelegate.encryptionKey();
    if (key == null) return null;
    if (key.length == ApiCacheCipher.keyLength) return key;
    ApiCacheDelegate.logError?.call(
      ArgumentError('ApiCache encryptionKey must be ${ApiCacheCipher.keyLength} bytes'),
      StackTrace.current,
    );
    return null;
  }

  /// Body to store: encrypted when a key is configured.
  Future<String> encodeStoredBody(String body, String cacheKey) async {
    final key = encryptionKey();
    return key == null ? body : ApiCacheCipher.encrypt(body, key: key, cacheKey: cacheKey);
  }

  /// Body read back, or null when it was stored in the other mode or cannot be decrypted.
  Future<String?> decodeStoredBody(String stored, String cacheKey) async {
    final key = encryptionKey();
    if (key == null) return ApiCacheCipher.isEncrypted(stored) ? null : stored;
    return ApiCacheCipher.decrypt(stored, key: key, cacheKey: cacheKey);
  }

  dynamic decodeResponseBody(String? raw) {
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return raw;
    }
  }

  void silentRefetchAll(Iterable<String> cacheKeys) {
    for (final cacheKey in cacheKeys) {
      final uri = Uri.tryParse(cacheKey);
      if (uri == null || !uri.hasScheme || !uri.hasAuthority) continue;
      // Non-GET entries cannot be replayed through `reFetch`; once stale, the
      // next matching request goes to the network.
      if (uri.hasFragment) continue;
      unawaited(_silentRefetch(uri));
    }
  }

  Future<void> _silentRefetch(Uri uri) async {
    try {
      await ApiCacheDelegate.reFetch?.call(uri);
    } catch (_) {
      // A background refresh must never surface an error to the active request.
    }
  }
}
