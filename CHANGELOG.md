# Changelog

## 1.1.0

- Added Dart API documentation and a runnable Flutter example with English and Vietnamese UI.
- Updated English and Vietnamese package guides.
- Added `ApiCacheConfig.allowNonGet` (`allowNonGet` / `allow_non_get` in JSON) to cache read-only non-GET endpoints by explicit path; their cache key includes the method and request body.

## 1.0.0+1

- Initial release of the Dio response cache with SQLite storage.
- Added configurable GET cache rules, TTL, app and login session scopes, and wildcard paths.
- Added relationship-based invalidation, stale fallback, and background refresh.
