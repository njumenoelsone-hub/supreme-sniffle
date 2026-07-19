import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';

Future<void> main() async {
  WidgetsBinding.ensureInitialized();

  // Module 2: Supabase must be ready before any provider touches auth/data.
  await SupabaseConfig.initialize();

  // Build the container ourselves (instead of letting ProviderScope create
  // one implicitly) so we can run the "Remember Me" startup check — sign
  // the student out here if a session was restored but they had
  // previously unchecked Remember Me — before the first frame is drawn.
  final container = ProviderContainer();
  final authRepo = container.read(authRepositoryProvider);
  if (authRepo is AuthRepositoryImpl) {
    await authRepo.enforceRememberMeOnStartup();
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const GceMasterApp(),
    ),
  );
}

class GceMasterApp extends ConsumerWidget {
  const GceMasterApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'GCE Master',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
