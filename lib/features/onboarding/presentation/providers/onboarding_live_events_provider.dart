import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Events live right now, for the onboarding live events page, in the
/// content language. Loaded when onboarding opens, before Tradition: a new
/// user has no traditions saved yet, so the backend lists public spaces of
/// every tradition (for a signed-in user it keeps only spaces in their saved
/// traditions, plus spaces they joined). Re-fetches when the language
/// changes. A failure reads as no events: the page is then left out.
final onboardingLiveEventsProvider =
    FutureProvider.autoDispose<List<GroupEvent>>((ref) async {
      final language = ref.watch(contentLanguageProvider);
      final result = await ref
          .watch(groupProfileRepositoryProvider)
          .getLiveEvents(language: language);
      return result.fold((_) => const <GroupEvent>[], (events) => events);
    });
