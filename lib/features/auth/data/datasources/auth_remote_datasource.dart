import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user_model.dart';

/// Thin wrapper around the Supabase SDK. Nothing here knows about
/// Riverpod or the UI — it only talks to `auth` and `profiles`.
class AuthRemoteDataSource {
  final SupabaseClient _client;

  AuthRemoteDataSource(this._client);

  User? get currentAuthUser => _client.auth.currentUser;

  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  Future<AppUserModel> fetchProfile(String userId) async {
    final authUser = _client.auth.currentUser;
    if (authUser == null) {
      throw StateError('fetchProfile called with no authenticated user.');
    }
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .single();
    return AppUserModel.fromProfileRow(row, authUser: authUser);
  }

  Future<AppUserModel> signUp({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? school,
    String? studentClass,
  }) async {
    // Passed via raw_user_meta_data -> consumed by the handle_new_user()
    // trigger (Module 2) which creates the matching `profiles` row.
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        if (phone != null) 'phone': phone,
        if (school != null) 'school': school,
        if (studentClass != null) 'class': studentClass,
      },
    );

    final authUser = response.user;
    if (authUser == null) {
      throw const AuthException('Sign up failed. Please try again.');
    }

    // The DB trigger runs synchronously on insert into auth.users, so the
    // profile row should already exist by the time signUp() returns.
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', authUser.id)
        .single();

    return AppUserModel.fromProfileRow(row, authUser: authUser);
  }

  Future<AppUserModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    final authUser = response.user;
    if (authUser == null) {
      throw const AuthException('Login failed. Please try again.');
    }

    final row = await _client
        .from('profiles')
        .select()
        .eq('id', authUser.id)
        .single();

    return AppUserModel.fromProfileRow(row, authUser: authUser);
  }

  Future<void> logout() => _client.auth.signOut();

  Future<void> sendPasswordResetEmail(String email) {
    return _client.auth.resetPasswordForEmail(email);
  }

  Future<void> resetPassword({required String newPassword}) {
    return _client.auth
        .updateUser(UserAttributes(password: newPassword));
  }

  Future<void> resendVerificationEmail(String email) {
    return _client.auth.resend(type: OtpType.signup, email: email);
  }
}
