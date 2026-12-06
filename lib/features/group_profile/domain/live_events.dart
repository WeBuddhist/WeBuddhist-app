import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';

/// The [events] live at [now] (see [GroupEvent.isLiveAt]), featured first,
/// then the ones with the most participants. The sort is stable, so the
/// backend's order breaks ties. `GET /events` does not send `featured` today,
/// so in practice the order is by participants.
List<GroupEvent> liveEventsAt(List<GroupEvent> events, DateTime now) {
  final live = [
    for (final (index, event) in events.indexed)
      if (event.isLiveAt(now)) (index, event),
  ];
  live.sort((a, b) {
    final featured = (b.$2.featured ? 1 : 0) - (a.$2.featured ? 1 : 0);
    if (featured != 0) return featured;
    final participants = b.$2.participantCount - a.$2.participantCount;
    if (participants != 0) return participants;
    return a.$1 - b.$1;
  });
  return [for (final (_, event) in live) event];
}
