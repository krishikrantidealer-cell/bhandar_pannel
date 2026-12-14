import 'session_token_store_stub.dart'
    if (dart.library.html) 'session_token_store_web.dart' as impl;

/// Tab-scoped session token storage (sessionStorage on Web, no-op elsewhere).
class SessionTokenStore {
  static String? read(String key) => impl.readSessionToken(key);
  static void write(String key, String value) =>
      impl.writeSessionToken(key, value);
  static void clear(String key) => impl.clearSessionToken(key);
}
