import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/supabase_config.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/datasources/remember_me_storage.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource(SupabaseConfig.client);
});

final rememberMeStorageProvider = Provider<RememberMeStorage>((ref) {
  return RememberMeStorage();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(authRemoteDataSourceProvider),
    ref.watch(rememberMeStorageProvider),
  );
});

/// Drives GoRouter's redirect logic — the single source of truth for
/// "is someone logged in, and who are they" across the whole app.
final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).userChanges;
});

/// Handles the imperative actions (sign up / login / logout / password
/// reset) and exposes loading + error state for the auth screens, so
/// screens just call `ref.read(authControllerProvider.notifier).login(...)`
/// and watch `authControllerProvider` for an AsyncValue to render.
class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? school,
    String? studentClass,
  }) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() => _repo.signUp(
          fullName: fullName,
          email: email,
          password: password,
          phone: phone,
          school: school,
          studentClass: studentClass,
        ));
    state = result.hasError ? AsyncError(result.error!, result.stackTrace!) : const AsyncData(null);
    return !result.hasError;
  }

  Future<bool> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => _repo.login(email: email, password: password, rememberMe: rememberMe),
    );
    state = result.hasError ? AsyncError(result.error!, result.stackTrace!) : const AsyncData(null);
    return !result.hasError;
  }

  Future<void> logout() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.logout());
  }

  Future<bool> sendPasswordReset(String email) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() => _repo.sendPasswordResetEmail(email));
    state = result.hasError ? AsyncError(result.error!, result.stackTrace!) : const AsyncData(null);
    return !result.hasError;
  }

  Future<bool> resendVerification(String email) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() => _repo.resendVerificationEmail(email));
    state = result.hasError ? AsyncError(result.error!, result.stackTrace!) : const AsyncData(null);
    return !result.hasError;
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, void>(AuthController.new);
