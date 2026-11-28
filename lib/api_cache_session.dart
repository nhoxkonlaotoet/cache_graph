import 'dart:math';

/// Identifiers that bound cache entries to the current app and login lifecycles.
class ApiCacheSession {
  ApiCacheSession._();

  static final _random = Random.secure();
  /// Identifier generated once for the current app process.
  static final String appSessionId = _newId();
  static String? _loginSessionId;

  /// Identifier of the current login session, if one has started.
  static String? get loginSessionId => _loginSessionId;

  /// Replaces the login session identifier after a successful login.
  static void startLoginSession() {
    _loginSessionId = _newId();
  }

  static String _newId() => List.generate(
        4,
        (_) => _random.nextInt(0x100000000).toRadixString(16).padLeft(8, '0'),
      ).join();
}
