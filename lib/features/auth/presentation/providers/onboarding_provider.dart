import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/onboarding_storage.dart';

final onboardingStorageProvider = Provider((ref) => OnboardingStorage());

/// AsyncValue<bool> — while loading, the router keeps the splash screen
/// up rather than guessing which way to redirect.
final onboardingCompleteProvider = FutureProvider<bool>((ref) {
  return ref.watch(onboardingStorageProvider).isComplete();
});
