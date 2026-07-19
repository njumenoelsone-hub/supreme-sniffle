import 'package:shared_preferences/shared_preferences.dart';

/// Tracks whether the student has already swiped through onboarding, so
/// it's only ever shown once (first cold start).
class OnboardingStorage {
  static const _key = 'onboarding_complete';

  Future<bool> isComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }

  Future<void> markComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }
}
