import 'package:flutter_pecha/features/group_chat/data/models/chat_prayer_intention_dto.dart';
import 'package:flutter_pecha/features/group_chat/presentation/providers/prayer_requests_providers.dart';
import 'package:flutter_test/flutter_test.dart';

const _healing = ChatPrayerIntentionDTO(
  slug: 'healing',
  label: 'Healing',
  color: '#4A78C2',
);

const _peace = ChatPrayerIntentionDTO(
  slug: 'peace',
  label: 'Peace',
  color: '#FFFFFF',
);

void main() {
  group('intentionsAllowed', () {
    test('keeps the event\'s intentions in the catalog\'s order', () {
      expect(
        intentionsAllowed(
          [_healing, _peace],
          allowedSlugs: ['peace', 'Healing'],
        ),
        [_healing, _peace],
      );
      expect(intentionsAllowed([_healing, _peace], allowedSlugs: ['peace']), [
        _peace,
      ]);
    });

    test('keeps every intention when the event allows all', () {
      expect(intentionsAllowed([_healing, _peace], allowedSlugs: null), [
        _healing,
        _peace,
      ]);
    });
  });
}
