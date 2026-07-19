import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../datasources/remember_me_storage.dart';
import '../../../../core/errors/app_exception.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remote;
  final RememberMeStorage _rememberMe;

  AuthRepositoryImpl(this._remote, this._rememberMe);

  @override
  AppUser? get currentUser {
    final authUser = _remote.currentAuthUser;
    if (authUser == null) return null;
    // Synchronous cache is not available here without extra state; the
    // provider layer keeps the full AppUser cached after first fetch and
    // calls refreshProfile() to update it. This getter is only used for
    // a quick "is anyone logged in at all" check.
    return null;
  }

  @override
  Stream<AppUser?> get userChanges async* {
    await for (final state in _remote.onAuthStateChange) {
      final authUser = state.session?.user;
      if (authUser == null) {
        yield null;
      } else {
        try {
          yield await _remote.fetchProfile(authUser.id);
        } catch (_) {
          yield null;
        }
      }
    }
  }

  @override
  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? school,
    String? studentClass,
  }) async {
    try {
      return await _remote.signUp(
        fullName: fullName,
        email: email,
        password: password,
        phone: phone,
        school: school,
        studentClass: studentClass,
      );
    } on sb.AuthException catch (e) {
      throw mapAuthError(e.message);
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<AppUser> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    try {
      final user = await _remote.login(email: email, password: password);
      await _rememberMe.setRememberMe(rememberMe);
      return user;
    } on sb.AuthException catch (e) {
      throw mapAuthError(e.message);
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> logout() async {
    await _remote.logout();
    await _rememberMe.clear();
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _remote.sendPasswordResetEmail(email);
    } on sb.AuthException catch (e) {
      throw mapAuthError(e.message);
    }
  }

  @override
  Future<void> resetPassword({required String newPassword}) async {
    try {
      await _remote.resetPassword(newPassword: newPassword);
    } on sb.AuthException catch (e) {
      throw mapAuthError(e.message);
    }
  }

  @override
  Future<void> resendVerificationEmail(String email) async {
    try {
      await _remote.resendVerificationEmail(email);
    } on sb.AuthException catch (e) {
      throw mapAuthError(e.message);
    }
  }

  @override
  Future<AppUser> refreshProfile() async {
    final authUser = _remote.currentAuthUser;
    if (authUser == null) {
      throw const AppException('Not logged in.');
    }
    return _remote.fetchProfile(authUser.id);
  }

  /// Called once at app startup (see main.dart) — enforces the
  /// "Remember Me" contract by signing out a restored session if the
  /// student had previously opted out of staying logged in.
  Future<void> enforceRememberMeOnStartup() async {
    final remembered = await _rememberMe.getRememberMe();
    if (!remembered && _remote.currentAuthUser != null) {
      await _remote.logout();
    }
  }
}
