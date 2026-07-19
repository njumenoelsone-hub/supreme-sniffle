import '../entities/app_user.dart';

/// Contract the presentation layer codes against. The concrete
/// implementation (Supabase) lives in the data layer — this makes the
/// auth feature testable with a fake/mock repository.
abstract class AuthRepository {
  /// Emits the current user (or null when signed out) any time auth
  /// state changes — used to drive GoRouter redirects reactively.
  Stream<AppUser?> get userChanges;

  AppUser? get currentUser;

  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? school,
    String? studentClass,
  });

  Future<AppUser> login({
    required String email,
    required String password,
    required bool rememberMe,
  });

  Future<void> logout();

  Future<void> sendPasswordResetEmail(String email);

  Future<void> resetPassword({required String newPassword});

  Future<void> resendVerificationEmail(String email);

  /// Re-fetches the profile row (e.g. after email verification or
  /// profile edits) so cached state stays fresh.
  Future<AppUser> refreshProfile();
}
