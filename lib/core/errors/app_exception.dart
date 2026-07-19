/// Thrown by repositories and caught in the presentation layer to show
/// a clean message instead of a raw PostgrestException/AuthException.
class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

/// Maps common Supabase auth error codes to friendly, student-facing copy.
AppException mapAuthError(Object error) {
  final raw = error.toString().toLowerCase();

  if (raw.contains('invalid login credentials')) {
    return const AppException('Incorrect email or password. Please try again.');
  }
  if (raw.contains('email not confirmed')) {
    return const AppException('Please verify your email before logging in.');
  }
  if (raw.contains('user already registered') || raw.contains('already exists')) {
    return const AppException('An account with this email already exists.');
  }
  if (raw.contains('password should be at least')) {
    return const AppException('Password must be at least 6 characters.');
  }
  if (raw.contains('rate limit')) {
    return const AppException('Too many attempts. Please wait a moment and try again.');
  }
  if (raw.contains('network')) {
    return const AppException('No internet connection. Please check your network.');
  }
  return AppException('Something went wrong. Please try again.\n($error)');
}
