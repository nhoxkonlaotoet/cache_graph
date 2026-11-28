/// Determines which lifetime identifiers a cached response must match.
enum ApiCacheScope { time, appSession, loginSession }

/// Cache policy for one or more GET request paths.
///
/// Set [allowNonGet] to also cache a read-only endpoint that uses another method.
class ApiCacheConfig {
  /// Exact URL paths, or `*` to match every GET path.
  final List<String> paths;
  /// Optional expiration duration; required when [scope] is [ApiCacheScope.time].
  final Duration? ttl;
  /// Lifetime used to validate cache entries.
  final ApiCacheScope scope;
  /// Whether an entry marked stale can serve as an error fallback.
  final bool allowStale;
  /// Exception to the GET-only rule: matching requests of any method (for
  /// example a read-only `POST` with a body filter) are read from and written
  /// to the cache. Their cache key also includes the method and request body.
  /// Only explicit paths are used for non-GET requests; `*` never matches them.
  final bool allowNonGet;

  /// Creates a GET cache policy for [paths].
  const ApiCacheConfig({
    required this.paths,
    required this.ttl,
    this.scope = ApiCacheScope.time,
    this.allowStale = false,
    this.allowNonGet = false,
  });

  @override
  String toString() {
    return 'ApiCacheConfig{paths: $paths, ttl: $ttl, scope: $scope, allowStale: $allowStale, allowNonGet: $allowNonGet}';
  }

  /// Parses a policy from JSON, including TTL and scope aliases.
  factory ApiCacheConfig.fromJson(Map<String, dynamic>? json) {
    final ttlSeconds = _asInt(json?['ttlSeconds'] ?? json?['ttl_seconds']);
    final ttlMinutes = _asInt(json?['ttlMinutes'] ?? json?['ttl_minutes']);
    final ttlHours = _asInt(json?['ttlHours'] ?? json?['ttl_hours']);
    return ApiCacheConfig(
      paths: _pathsFrom(json),
      ttl: ttlSeconds != null
          ? Duration(seconds: ttlSeconds)
          : ttlMinutes != null
              ? Duration(minutes: ttlMinutes)
              : ttlHours != null
                  ? Duration(hours: ttlHours)
                  : null,
      scope: _scopeFrom(json?['scope']),
      allowStale: _asBool(json?['allowStale'] ?? json?['allow_stale']),
      allowNonGet: _asBool(json?['allowNonGet'] ?? json?['allow_non_get']),
    );
  }

  /// Returns whether [requestPath] matches an exact path or the wildcard.
  bool matches(String requestPath) {
    final normalizedRequestPath = requestPath.replaceFirst(RegExp(r'^/'), '');
    return paths.any(
      (path) => path == '*' || normalizedRequestPath == path.replaceFirst(RegExp(r'^/'), ''),
    );
  }

  /// Whether this policy has paths and a valid TTL for its scope.
  bool get isValid =>
      paths.isNotEmpty &&
      (scope != ApiCacheScope.time || (ttl ?? Duration.zero) > Duration.zero);

  static List<String> _pathsFrom(Map<String, dynamic>? json) {
    final configuredPaths = json?['paths'];
    if (configuredPaths is! List) return const [];
    return configuredPaths
        .map((value) => value?.toString().trim() ?? '')
        .where((path) => path.isNotEmpty)
        .toList();
  }

  static ApiCacheScope _scopeFrom(dynamic value) {
    switch (value?.toString().replaceAll('_', '').toLowerCase()) {
      case 'appsession':
        return ApiCacheScope.appSession;
      case 'loginsession':
        return ApiCacheScope.loginSession;
      default:
        return ApiCacheScope.time;
    }
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static bool _asBool(dynamic value) {
    return value == true || value == 1 || value?.toString().toLowerCase() == 'true';
  }
}
