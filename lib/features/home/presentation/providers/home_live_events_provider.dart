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

/// [homeLiveEventsProvider]'s events whose session is on now, looked at
/// again every minute: a session can end while Home stays open. Empty while
/// they load. The live section shows these, and Home leads with the verse of
/// the day when there are none.
final homeLiveNowProvider = Provider.autoDispose<List<GroupEvent>>((ref) {
  final timer = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  final now = DateTime.now();
  return [
    for (final event
        in ref.watch(homeLiveEventsProvider).valueOrNull ??
            const <GroupEvent>[])
      if (event.isLiveAt(now)) event,
  ];
});

/// How long Home waits to learn whether a session is live before it shows
/// the verse of the day on top anyway: a slow network shouldn't leave the top
/// of Home as a placeholder.
const homeLiveSettleTimeout = Duration(seconds: 3);

/// Whether Home knows yet if a session is live: today's events are read (or
/// failed) and the spaces the user is in are known. Until then Home holds a
/// placeholder where the verse of the day goes, so the verse doesn't show on
/// top and then move below My practices when a live session turns up.
final homeLiveSettledProvider = Provider.autoDispose<bool>((ref) {
  final events = ref.watch(homeLiveEventsProvider);
  if (!events.hasValue && !events.hasError) return false;
  return !ref.watch(joinedSpacesProvider.select((spaces) => spaces.isLoading));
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
