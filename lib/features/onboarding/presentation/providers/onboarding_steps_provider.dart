import 'package:flutter_pecha/core/storage/preferences_service.dart';
import 'package:flutter_pecha/core/storage/storage_keys.dart';
import 'package:flutter_pecha/features/onboarding/presentation/utils/onboarding_analytics.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The onboarding pages for the signed-in account, in order.
///
/// A phone sign-in shares no name, so a phone account is created with a
/// placeholder name and a generated username; phone accounts pick their own
/// display name and username on an extra [OnboardingStep.profile] page.
/// Accounts that already finished onboarding never see it.
///
/// The argument says whether events are live; see [onboardingStepsFor].
final onboardingStepsProvider = Provider.autoDispose
    .family<List<OnboardingStep>, bool>((ref, hasLiveEvents) {
      // Stored at sign-in, before auth state flips, so it is set by the time
      // onboarding opens.
      final signInMethod = SharedPreferencesService.instance.getSync<String>(
        StorageKeys.signInMethod,
      );
      return onboardingStepsFor(signInMethod, hasLiveEvents: hasLiveEvents);
    });

/// [signInMethod] is what was stored under [StorageKeys.signInMethod] at
/// sign-in: `google`, `apple` or `phone`. [hasLiveEvents] adds the live
/// events page after tradition; the wrapper sets it once the list has loaded.
List<OnboardingStep> onboardingStepsFor(
  String? signInMethod, {
  bool hasLiveEvents = false,
}) {
  final isPhoneAccount = signInMethod == 'phone';
  return [
    OnboardingStep.welcome,
    if (isPhoneAccount) OnboardingStep.profile,
    OnboardingStep.language,
    OnboardingStep.tradition,
    if (hasLiveEvents) OnboardingStep.liveEvents,
    OnboardingStep.finish,
  ];
}
