import 'package:supabase_flutter/supabase_flutter.dart';
import 'env_config.dart';

/// Wraps Supabase initialization and exposes a single client instance
/// used throughout the app (data sources, repositories, providers).
class SupabaseConfig {
  SupabaseConfig._();

  static SupabaseClient get client => Supabase.instance.client;

  /// Call once in main() before runApp().
  static Future<void> initialize() async {
    EnvConfig.assertConfigured();

    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      anonKey: EnvConfig.supabaseAnonKey,
      authOptions: const FlutterAuthClientOptions(
        // Persists session securely and restores it on app restart
        // (backs the "Remember Me" behavior).
        autoRefreshToken: true,
      ),
      realtimeClientOptions: const RealtimeClientOptions(
        eventsPerSecond: 10,
      ),
    );
  }

  static User? get currentUser => client.auth.currentUser;
  static bool get isLoggedIn => currentUser != null;
  static Stream<AuthState> get authStateChanges =>
      client.auth.onAuthStateChange;
}
