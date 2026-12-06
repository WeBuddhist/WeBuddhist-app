import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/home/presentation/providers/home_live_events_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('myLiveEvents', () {
    test('keeps events of joined spaces and events the user joined', () {
      const events = [
        GroupEvent(id: 'mine', groupId: 'joined'),
        GroupEvent(id: 'other', groupId: 'stranger'),
        GroupEvent(id: 'attending', groupId: 'stranger', isJoined: true),
        GroupEvent(id: 'also-mine', groupId: 'joined-too'),
      ];
      final kept = myLiveEvents(
        events,
        joinedSpaceIds: {'joined', 'joined-too'},
      );
      expect(kept.map((event) => event.id), ['mine', 'attending', 'also-mine']);
    });

    test('keeps only joined events when the user is in no space', () {
      const events = [
        GroupEvent(id: 'a', groupId: 'g1'),
        GroupEvent(id: 'b', groupId: 'g2', isJoined: true),
      ];
      expect(myLiveEvents(events, joinedSpaceIds: const {}).single.id, 'b');
    });
  });
}
