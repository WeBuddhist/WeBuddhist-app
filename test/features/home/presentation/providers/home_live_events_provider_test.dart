import 'package:flutter_pecha/features/connect/presentation/providers/connect_space_providers.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/home/presentation/providers/home_live_events_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  group('homeLiveNowProvider', () {
    ProviderContainer containerWith(AsyncValue<List<GroupEvent>> events) {
      final container = ProviderContainer(
        overrides: [homeLiveEventsProvider.overrideWith((ref) => events)],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('is empty while the events load', () {
      final container = containerWith(const AsyncValue.loading());
      expect(container.read(homeLiveNowProvider), isEmpty);
    });

    test('keeps only the sessions that are on now', () {
      final container = containerWith(
        AsyncValue.data([
          const GroupEvent(id: 'on', groupId: 'g1'),
          GroupEvent(
            id: 'over',
            groupId: 'g1',
            endDate: DateTime.now().subtract(const Duration(days: 1)),
          ),
        ]),
      );
      expect(container.read(homeLiveNowProvider).map((event) => event.id), [
        'on',
      ]);
    });
  });

  group('homeLiveSettledProvider', () {
    bool settledWith(
      AsyncValue<List<GroupEvent>> events, {
      bool spacesLoading = false,
    }) {
      final container = ProviderContainer(
        overrides: [
          homeLiveEventsProvider.overrideWith((ref) => events),
          joinedSpacesProvider.overrideWith(
            (ref) => JoinedSpaces(spaces: const [], isLoading: spacesLoading),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container.read(homeLiveSettledProvider);
    }

    test('is not settled while the events load', () {
      expect(settledWith(const AsyncValue.loading()), isFalse);
    });

    test('is not settled while the joined spaces load', () {
      expect(
        settledWith(const AsyncValue.data([]), spacesLoading: true),
        isFalse,
      );
    });

    test('is settled once both are known, or the events failed', () {
      expect(settledWith(const AsyncValue.data([])), isTrue);
      expect(
        settledWith(AsyncValue.error(Exception('x'), StackTrace.empty)),
        isTrue,
      );
    });

    test('stays settled while the events load again', () {
      expect(
        settledWith(
          const AsyncLoading<List<GroupEvent>>().copyWithPrevious(
            const AsyncData([]),
          ),
        ),
        isTrue,
      );
    });
  });
}
