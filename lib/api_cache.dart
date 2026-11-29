import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'api_cache_delegate.dart';
import 'db/api_cache_sqlite_startup.dart';
import 'engine/interceptors_cache.dart';
import 'model/api_cache_config.dart';
import 'model/api_cache_relationship.dart';
import 'api_cache_session.dart';

/// Entry point for configuring and using the Dio response cache.
class ApiCache {
  /// Checks SQLite for a cached GET response before Dio sends the request.
  static final readCacheInterceptor = ReadCacheInterceptor();
  /// Returns an allowed stale response after a connection or 502/503 error.
  static final staleCacheInterceptor = StaleCacheInterceptor();
  /// Stores GET responses and invalidates related entries after writes.
  static final writeCacheInterceptor = WriteCacheInterceptor();

  /// Prints a quick integration guide to the debug console.
  static void help() {
    debugPrint("------------START API CACHE HELP----------------");
    debugPrint("Below init dio network:");
    debugPrint("""  dio.interceptors.addAll([
      poolInterceptors,
      ApiCache.readCacheInterceptor, //here
      retryInterceptors,
      interceptors,
      notifyErrorInterceptors,
      ApiCache.writeCacheInterceptor, //here
      ApiCache.staleCacheInterceptor, //here
      perfInterceptor,
    ]);""");
    debugPrint("  ApiCache.configure(reFetch: (uri) => dio.getUri(uri));");
    debugPrint("and");
    debugPrint("  Below login success statement:");
    debugPrint("  ApiCache.configure(...);");
    debugPrint("  ApiCache.startLoginSession();");
    debugPrint("  await ApiCache.openDatabase(id: loginStaffId);");
    debugPrint("and");
    debugPrint("Below logout statement:");
    debugPrint("  await ApiCache.closeDatabase();");
    debugPrint("and");
    debugPrint("Below reload relationships config:");
    debugPrint("  await ApiCache.updateApiCacheRelationshipsDatabase();");
    debugPrint("  //relationships react POST/PUT/PATCH/DELETE request then stale related cache");
    debugPrint("------------END API CACHE HELP----------------");
  }

  /// Registers dynamic cache rules and optional infrastructure callbacks.
  ///
  /// Getter callbacks are evaluated when needed, so updated rules can be
  /// applied without rebuilding the Dio interceptors.
  ///
  /// [encryptionKey] returns a 32-byte key to store response bodies with
  /// AES-256-GCM, or null to store them as plain text. Entries written in the
  /// other mode (or with another key) are treated as cache misses.
  static void configure({
    bool Function()? isEnabled,
    List<ApiCacheConfig> Function()? configs,
    List<ApiCacheRelationship> Function()? relationships,
    DateTime? Function()? clearBefore,
    Future<void> Function(Uri)? reFetch,
    Future<void> Function(dynamic e, StackTrace stack)? logError,
    Future<void> Function(List<Map<String, Object?>> stats)? logCacheStats,
    List<int>? Function()? encryptionKey,
  }) {
    ApiCacheDelegate.configure(
      isEnabled: isEnabled, configs: configs, relationships: relationships,
      clearBefore: clearBefore, reFetch: reFetch, logError: logError,
      logCacheStats: logCacheStats, encryptionKey: encryptionKey,
    );
  }

  /// Opens the SQLite cache database associated with [id].
  ///
  /// Call this after login to keep cache entries separate by account.
  static Future<Database> openDatabase({required String id}) async {
    return ApiCacheSqliteStartup().openApiCacheDatabase(id: id);
  }

  /// Reloads write-to-GET invalidation relationships into the open database.
  static Future<void> updateApiCacheRelationshipsDatabase() async {
    return ApiCacheSqliteStartup().updateApiCacheRelationshipsDatabase();
  }

  /// Starts a new login session for rules using [ApiCacheScope.loginSession].
  static void startLoginSession() => ApiCacheSession.startLoginSession();

  /// Closes the active cache database, usually when the user logs out.
  static Future<void> closeDatabase() => ApiCacheSqliteStartup().close();
}
