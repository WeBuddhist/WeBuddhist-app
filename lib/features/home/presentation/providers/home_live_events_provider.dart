import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_space_providers.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How often Home reads today's live events again while it shows them:
/// sessions start and end through the day.
const homeLiveEventsRefreshInterval = Duration(minutes: 5);

/// Today's events that are live now, public ones included. Empty without a
/// session (signed out, or a guest without an account): Home shows live
/// events of the user's own spaces only.
final todayLiveEventsProvider = FutureProvider.autoDispose<List<GroupEvent>>((
  ref,
) async {
  final hasSession = ref.watch(authProvider.select((auth) => auth.hasSession));
  if (!hasSession) return const [];
  final language = ref.watch(contentLanguageProvider);

  final timer = Timer(homeLiveEventsRefreshInterval, ref.invalidateSelf);
  ref.onDispose(timer.cancel);

  final result = await ref
      .watch(groupProfileRepositoryProvider)
      .getLiveEvents(language: language);
  return result.fold((_) => const [], (events) => events);
});

/// The live events Home leads with: those of the spaces the user is a
/// member of, and any other event they joined (#1274, case 3).
final homeLiveEventsProvider =
    Provider.autoDispose<AsyncValue<List<GroupEvent>>>((ref) {
      final joinedSpaceIds = {
        for (final space in ref.watch(joinedSpacesProvider).spaces) space.id,
      };
      return ref
          .watch(todayLiveEventsProvider)
          .whenData(
            (events) => myLiveEvents(events, joinedSpaceIds: joinedSpaceIds),
          );
    });

/// [events] that belong to one of [joinedSpaceIds] or that the user joined.
@visibleForTesting
List<GroupEvent> myLiveEvents(
  List<GroupEvent> events, {
  required Set<String> joinedSpaceIds,
}) => [
  for (final event in events)
    if (event.isJoined || joinedSpaceIds.contains(event.groupId)) event,
];
