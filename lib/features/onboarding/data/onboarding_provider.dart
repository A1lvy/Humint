import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kOnboardingCompleteKey = 'onboarding_complete';
const String kSelectedMajorKey = 'selected_major';

/// State notifier for tracking and persisting onboarding status.
class OnboardingNotifier extends StateNotifier<bool> {
  OnboardingNotifier([super.initialStatus = false]);

  Future<void> complete({required String major}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kOnboardingCompleteKey, true);
    await prefs.setString(kSelectedMajorKey, major);
    state = true;
  }

  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kOnboardingCompleteKey);
    await prefs.remove(kSelectedMajorKey);
    state = false;
  }
}

final onboardingProvider =
    StateNotifierProvider<OnboardingNotifier, bool>((ref) {
  return OnboardingNotifier();
});
