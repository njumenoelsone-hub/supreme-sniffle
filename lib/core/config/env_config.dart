/// Centralized environment configuration.
///
/// Values are injected at build/run time via --dart-define (or --dart-define-from-file)
/// so that no secret ever lives in source control.
///
/// Example run command:
/// flutter run --dart-define-from-file=env.json
///
/// env.json (NOT committed — add to .gitignore):
/// {
///   "SUPABASE_URL": "https://xxxxx.supabase.co",
///   "SUPABASE_ANON_KEY": "eyJ...",
///   "OPENAI_PROXY_URL": "https://xxxxx.supabase.co/functions/v1/ai-tutor"
/// }
///
/// IMPORTANT: The real OpenAI API key must NEVER ship inside the Flutter app.
/// It lives only in a Supabase Edge Function (server-side), which the app calls.
class EnvConfig {
  EnvConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// Edge Function endpoint that proxies AI Tutor requests to OpenAI.
  static const String aiTutorFunctionUrl = String.fromEnvironment(
    'AI_TUTOR_FUNCTION_URL',
    defaultValue: '',
  );

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static void assertConfigured() {
    if (!isConfigured) {
      throw StateError(
        'Missing Supabase configuration. Run with '
        '--dart-define-from-file=env.json (see EnvConfig docs).',
      );
    }
  }
}
