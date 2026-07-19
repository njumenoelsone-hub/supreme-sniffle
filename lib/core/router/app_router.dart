import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/providers/onboarding_provider.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/sign_up_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/verify_email_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_placeholder_screen.dart';

/// Route path constants — single source of truth so features never
/// hardcode strings when navigating.
class AppRoutes {
  AppRoutes._();
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';
  static const verifyEmail = '/verify-email';
  static const dashboard = '/dashboard';
  // Additional routes (subjects, papers, aiTutor, payments, admin, ...)
  // are added as each module is built, in the same pattern.
}

/// Bridges a Riverpod ProviderContainer to GoRouter's `refreshListenable`,
/// so the router re-evaluates `redirect` every time auth state changes
/// (login, logout, or the email-verification poll in VerifyEmailScreen).
class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
    ref.listen(onboardingCompleteProvider, (_, __) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: true,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final onboardingState = ref.read(onboardingCompleteProvider);
      final path = state.matchedLocation;

      const publicRoutes = {
        AppRoutes.onboarding,
        AppRoutes.login,
        AppRoutes.signUp,
        AppRoutes.forgotPassword,
      };

      // Still resolving auth session or the onboarding flag — hold on
      // the splash screen rather than guessing and causing a flicker.
      if (authState.isLoading || onboardingState.isLoading) {
        return path == AppRoutes.splash ? null : AppRoutes.splash;
      }

      final user = authState.valueOrNull;
      final onboardingComplete = onboardingState.valueOrNull ?? false;

      // --- Not logged in ---
      if (user == null) {
        if (!onboardingComplete) {
          return path == AppRoutes.onboarding ? null : AppRoutes.onboarding;
        }
        if (publicRoutes.contains(path)) return null;
        return AppRoutes.login;
      }

      // --- Logged in but email not verified ---
      if (!user.emailVerified) {
        return path == AppRoutes.verifyEmail ? null : AppRoutes.verifyEmail;
      }

      // --- Logged in and verified: keep them out of auth screens ---
      if (path == AppRoutes.splash ||
          path == AppRoutes.onboarding ||
          publicRoutes.contains(path) ||
          path == AppRoutes.verifyEmail) {
        return AppRoutes.dashboard;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (context, state) => VerifyEmailScreen(
          email: state.extra as String?,
        ),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (context, state) => const DashboardPlaceholderScreen(),
      ),
    ],
  );
});
