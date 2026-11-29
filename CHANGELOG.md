# Changelog

## 1.2.0

- Added optional AES-256-GCM encryption of cached response bodies: pass a 32-byte key with `ApiCache.configure(encryptionKey: ...)`. The cache key is bound as associated data. Entries stored in the other mode or with another key are treated as cache misses.

## 1.1.0

- Added Dart API documentation and a runnable Flutter example with English and Vietnamese UI.
- Updated English and Vietnamese package guides.
- Added `ApiCacheConfig.allowNonGet` (`allowNonGet` / `allow_non_get` in JSON) to cache read-only non-GET endpoints by explicit path; their cache key includes the method and request body.

## 1.0.0+1

- Initial release of the Dio response cache with SQLite storage.
- Added configurable GET cache rules, TTL, app and login session scopes, and wildcard paths.
- Added relationship-based invalidation, stale fallback, and background refresh.
