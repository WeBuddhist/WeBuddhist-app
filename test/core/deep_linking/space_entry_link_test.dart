import 'package:flutter_pecha/core/deep_linking/space_entry_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SpaceEntryLink.fromUri', () {
    test('reads the event, space and language', () {
      final link = SpaceEntryLink.fromUri(
        Uri.parse('webuddhist://events/evt1?space=itcc&lang=bo'),
      );

      expect(
        link,
        const SpaceEntryLink(eventId: 'evt1', spaceId: 'itcc', language: 'bo'),
      );
      expect(link!.location, '/home/events/evt1?from=deep_link');
    });

    test('has no language when the link has none', () {
      final link = SpaceEntryLink.fromUri(
        Uri.parse('webuddhist://events/evt1?space=itcc&lang='),
      );

      expect(link?.language, isNull);
    });

    test('is not one without a space', () {
      expect(
        SpaceEntryLink.fromUri(Uri.parse('webuddhist://events/evt1?lang=bo')),
        isNull,
      );
    });

    test('is not one for other links', () {
      for (final url in [
        'webuddhist://events?space=itcc',
        'webuddhist://home?space=itcc',
        'https://webuddhist.com/open/events/evt1?space=itcc',
      ]) {
        expect(SpaceEntryLink.fromUri(Uri.parse(url)), isNull, reason: url);
      }
    });
  });
}
