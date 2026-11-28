/// Maps successful write requests to GET paths whose cache must be invalidated.
class ApiCacheRelationship {
  /// Write endpoints that trigger this relationship.
  final List<ApiCacheWritePath> writePaths;
  /// GET endpoints whose cached entries should be invalidated.
  final List<ApiCacheStalePath> stalePaths;

  /// Creates a relationship between [writePaths] and [stalePaths].
  const ApiCacheRelationship({
    required this.writePaths,
    required this.stalePaths,
  });

  /// Parses a write-to-GET relationship from JSON.
  factory ApiCacheRelationship.fromJson(Map<String, dynamic> json) {
    return ApiCacheRelationship(
      writePaths: _writePathsFrom(json['writePaths']),
      stalePaths: _stalePathsFrom(json['stalePaths']),
    );
  }

  /// Whether both sides of the relationship contain at least one path.
  bool get isValid => writePaths.isNotEmpty && stalePaths.isNotEmpty;

  static List<ApiCacheWritePath> _writePathsFrom(dynamic value) {
    if (value is! List) return const [];
    return value
        .map(ApiCacheWritePath.fromJson)
        .where((path) => path.path.isNotEmpty)
        .toList();
  }

  static List<ApiCacheStalePath> _stalePathsFrom(dynamic value) {
    if (value is! List) return const [];
    return value
        .map(ApiCacheStalePath.fromJson)
        .where((path) => path.path.isNotEmpty)
        .toList();
  }
}

/// Write endpoint that may invalidate related GET responses.
class ApiCacheWritePath {
  /// Normalized endpoint path without the URL origin.
  final String path;
  /// Optional regular expression that the write request body must match.
  final String bodyRegex;

  /// Creates a write endpoint with an optional [bodyRegex] filter.
  const ApiCacheWritePath({required this.path, this.bodyRegex = ''});

  /// Parses a write endpoint from a JSON object.
  factory ApiCacheWritePath.fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) return const ApiCacheWritePath(path: '');
    return ApiCacheWritePath(
      path: json['path']?.toString().trim() ?? '',
      bodyRegex: json['bodyRegex']?.toString().trim() ?? '',
    );
  }
}

/// GET endpoint to invalidate after a related write succeeds.
class ApiCacheStalePath {
  /// Normalized GET path whose stored responses should be invalidated.
  final String path;
  /// Whether to request fresh data in the background after invalidation.
  final bool refetch;

  /// Creates an invalidation target with optional background [refetch].
  const ApiCacheStalePath({required this.path, this.refetch = false});

  /// Parses an invalidation target from a path string or JSON object.
  factory ApiCacheStalePath.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      return ApiCacheStalePath(
        path: json['path']?.toString().trim() ?? '',
        refetch: json['refetch'] == true,
      );
    }
    return ApiCacheStalePath(path: json?.toString().trim() ?? '');
  }
}
