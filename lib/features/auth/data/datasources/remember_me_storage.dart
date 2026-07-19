import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the "Remember Me" choice.
///
/// Supabase's SDK always persists the session token to secure storage so
/// the app can restore it across restarts. "Remember Me" in the spec
/// means: if the student did NOT check it, we should NOT silently log
/// them back in on the next cold start — we sign them out at launch
/// instead, and let them log in again. If they DID check it, we leave
/// the Supabase session untouched and it auto-restores.
class RememberMeStorage {
  static const _key = 'remember_me_enabled';
  final FlutterSecureStorage _storage;

  RememberMeStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  Future<void> setRememberMe(bool value) =>
      _storage.write(key: _key, value: value.toString());

  Future<bool> getRememberMe() async {
    final value = await _storage.read(key: _key);
    // Default to true so we don't accidentally log out existing users
    // who signed in before this feature existed.
    return value == null ? true : value == 'true';
  }

  Future<void> clear() => _storage.delete(key: _key);
}
