import 'package:flutter_pecha/features/practice/data/models/chant_book_owner.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MyRecitationCollectionItemModel', () {
    test('preserves fractional display_order values', () {
      final item = MyRecitationCollectionItemModel.fromJson({
        'id': 'item-1',
        'text_id': 'text-1',
        'title': 'Morning chant',
        'display_order': 1.4,
      });

      expect(item.displayOrder, 1.4);
    });

    test('parses playable recordings sorted by display_order', () {
      final item = MyRecitationCollectionItemModel.fromJson({
        'id': 'item-1',
        'text_id': 'text-1',
        'audio': [
          {
            'id': 'a-2',
            'title': ' Second ',
            'url': 'https://cdn/2.mp3',
            'duration_ms': 61000,
            'display_order': 2,
          },
          {'id': 'a-blank', 'title': 'Blank', 'url': '  ', 'display_order': 0},
          {'id': 'a-null', 'title': 'No url', 'url': null},
          {
            'id': 'a-1',
            'title': 'First',
            'url': 'https://cdn/1.mp3',
            'display_order': 1,
            'reciter_name': 'Dechen Angmo',
            'image_url': 'https://cdn/1.webp',
          },
          'not a map',
        ],
      });

      expect(item.hasAudio, isTrue);
      expect(item.audio.map((a) => a.id), ['a-1', 'a-2']);
      expect(item.audio.first.reciterName, 'Dechen Angmo');
      expect(item.audio.first.imageUrl, 'https://cdn/1.webp');
      expect(item.audio.last.title, 'Second');
      expect(item.audio.last.durationMs, 61000);
      expect(item.audio.last.reciterName, isNull);
    });

    test('has no audio when the field is missing or not a list', () {
      for (final raw in [null, 'x', <Object>[]]) {
        final item = MyRecitationCollectionItemModel.fromJson({
          'id': 'item-1',
          'text_id': 'text-1',
          'audio': raw,
        });
        expect(item.audio, isEmpty);
        expect(item.hasAudio, isFalse);
      }
    });

    test('treats a blank reciter_name or image_url as absent', () {
      final audio = MyRecitationCollectionItemAudioModel.fromJson({
        'id': 'a',
        'url': 'https://cdn/a.mp3',
        'reciter_name': '  ',
        'image_url': '',
      });
      expect(audio.reciterName, isNull);
      expect(audio.imageUrl, isNull);
      expect(audio.title, '');
    });
  });

  group('MyRecitationCollectionModel', () {
    test('reads audio_item_count when the backend sends it', () {
      final model = MyRecitationCollectionModel.fromJson({
        'id': 'c-1',
        'name': 'Morning',
        'item_count': 6,
        'audio_item_count': 2,
      });
      expect(model.audioItemCount, 2);
      expect(model.hasAudio, isTrue);
    });

    test('names the source owner of an import, else the owner', () {
      final imported = MyRecitationCollectionModel.fromJson({
        'id': 'c-1',
        'name': 'Evening',
        'reference': {
          'owner': {'name': ' Tuesday Group '},
        },
        'owner': {'name': 'Someone else'},
      });
      expect(imported.ownerName, 'Tuesday Group');
      expect(imported.isImported, isTrue);

      final public = MyRecitationCollectionModel.fromJson({
        'id': 'c-2',
        'name': 'Morning',
        'owner': {'name': 'Dechen'},
      });
      expect(public.ownerName, 'Dechen');
      expect(public.isImported, isFalse);

      final own = MyRecitationCollectionModel.fromJson({
        'id': 'c-3',
        'name': 'Mine',
        'owner': {'name': '  '},
      });
      expect(own.ownerName, isNull);
    });

    test('defaults to no audio while the field is absent', () {
      final model = MyRecitationCollectionModel.fromJson({
        'id': 'c-1',
        'name': 'Morning',
        'item_count': 6,
      });
      expect(model.audioItemCount, 0);
      expect(model.hasAudio, isFalse);
    });
  });

  group('MyRecitationCollectionDetailModel', () {
    test('keeps each item audio through the detail response', () {
      final detail = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c-1',
        'name': 'Morning',
        'items': [
          {
            'id': 'i-1',
            'text_id': 't-1',
            'display_order': 1,
            'audio': [
              {'id': 'a', 'title': 'A', 'url': 'https://cdn/a.mp3'},
            ],
          },
        ],
      });
      expect(detail.items.single.audio.single.url, 'https://cdn/a.mp3');
    });

    test('an imported collection is marked, with its source owner', () {
      final imported = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c-2',
        'name': 'Evening',
        'reference': {
          'id': 'src',
          'source_type': 'GROUP',
          'owner': {'id': 'u', 'name': ' Tenzin '},
        },
      });
      expect(imported.isImported, isTrue);
      expect(imported.ownerName, 'Tenzin');

      final own = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c-3',
        'name': 'Mine',
        'reference': null,
      });
      expect(own.isImported, isFalse);
      expect(own.ownerName, isNull);
    });
  });

  group('UpdateMyRecitationCollectionItemDisplayOrderRequest', () {
    test('serializes display_order for the PATCH endpoint', () {
      const request = UpdateMyRecitationCollectionItemDisplayOrderRequest(
        displayOrder: 2.5,
      );

      expect(request.toJson(), {'display_order': 2.5});
    });
  });

  group('space books', () {
    test('a space detail carries its space, status and owner', () {
      final detail = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c1',
        'group_id': 's1',
        'name': 'Refuge',
        'status': 'DRAFT',
        'items': [],
      });

      expect(detail.isSpaceBook, isTrue);
      expect(detail.spaceId, 's1');
      expect(detail.status, ChantBookStatus.draft);
      expect(detail.owner, const SpaceChantBookOwner('s1'));
    });

    test('a personal book has no space and belongs to the user', () {
      final detail = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c1',
        'name': 'Mine',
        'status': 'PRIVATE',
      });

      expect(detail.isSpaceBook, isFalse);
      expect(detail.owner, ChantBookOwner.me);
      expect(detail.status, ChantBookStatus.private);
    });

    test('a list row reads group_id and status, unknown status is null', () {
      final row = MyRecitationCollectionModel.fromJson({
        'id': 'c1',
        'name': 'Refuge',
        'group_id': 's1',
        'status': 'ARCHIVED',
      });

      expect(row.spaceId, 's1');
      expect(row.status, isNull);
    });

    test('v2 names the space space_id, on a detail and on a list row', () {
      final detail = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c1',
        'space_id': 's1',
        'name': 'Refuge',
        'status': 'PUBLIC',
        'reference': null,
        'owner': {'name': "Buddha's Words", 'avatar_url': null},
        'items': [],
      });
      final row = MyRecitationCollectionModel.fromJson({
        'id': 'c1',
        'space_id': 's1',
        'name': 'Refuge',
      });

      expect(detail.spaceId, 's1');
      expect(detail.isSpaceBook, isTrue);
      expect(detail.owner, const SpaceChantBookOwner('s1'));
      expect(row.spaceId, 's1');
      expect(row.isSpaceBook, isTrue);
    });

    test('space_id wins over group_id, and a blank one is no space', () {
      final both = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c1',
        'space_id': 's1',
        'group_id': 'old',
        'name': 'Refuge',
      });
      final blank = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c1',
        'space_id': ' ',
        'name': 'Mine',
      });

      expect(both.spaceId, 's1');
      expect(blank.spaceId, isNull);
    });

    test('space recordings use asset_url and keep the list order', () {
      final item = MyRecitationCollectionItemModel.fromJson({
        'id': 'i1',
        'text_id': 't1',
        'display_order': 3,
        'audio': [
          {'id': 'a2', 'title': 'Lama', 'asset_url': 'https://cdn/2.mp3'},
          {'id': 'a1', 'title': 'Nuns', 'asset_url': 'https://cdn/1.mp3'},
        ],
      });

      expect(item.displayOrder, 3);
      expect(item.audio.map((a) => a.id), ['a2', 'a1']);
      expect(item.audio.first.url, 'https://cdn/2.mp3');
    });
  });

  group('whose book it is', () {
    test("the user's own book: no space, no reference, no owner", () {
      final detail = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c1',
        'name': 'Mine',
        'status': 'PRIVATE',
        'reference': null,
        'owner': null,
        'items': [],
      });

      expect(detail.isOwn, isTrue);
    });

    test("a space's book is not the user's own, however it was opened", () {
      final detail = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c1',
        'space_id': 's1',
        'name': 'Refuge',
        'reference': null,
        'owner': null,
        'items': [],
      });

      expect(detail.isOwn, isFalse);
    });

    test('a book imported by reference is not the user\'s own', () {
      final detail = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c1',
        'name': 'Shared',
        'reference': {
          'id': 'r1',
          'source_type': 'USER',
          'owner': {'name': 'tashi'},
          'imported_at': '2026-11-20T00:00:00',
        },
        'owner': {'name': 'tashi'},
        'items': [],
      });

      expect(detail.isImported, isTrue);
      expect(detail.isOwn, isFalse);
      expect(detail.ownerName, 'tashi');
    });

    test("another person's public book is not the user's own", () {
      // Read by its link, never imported: an owner but no reference.
      final detail = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c1',
        'name': 'Shared',
        'reference': null,
        'owner': {'name': 'tashi'},
        'items': [],
      });

      expect(detail.isImported, isFalse);
      expect(detail.hasOwner, isTrue);
      expect(detail.isOwn, isFalse);
    });

    test('withItems keeps whose book it is', () {
      final detail = MyRecitationCollectionDetailModel.fromJson({
        'id': 'c1',
        'name': 'Shared',
        'owner': {'name': 'tashi'},
        'items': [],
      }).withItems(const []);

      expect(detail.hasOwner, isTrue);
      expect(detail.isOwn, isFalse);
    });
  });

  group('UpdateMyRecitationCollectionRequest', () {
    test('sends only the fields given', () {
      expect(const UpdateMyRecitationCollectionRequest(name: 'New').toJson(), {
        'name': 'New',
      });
      expect(
        const UpdateMyRecitationCollectionRequest(
          status: ChantBookStatus.public,
        ).toJson(),
        {'status': 'PUBLIC'},
      );
    });
  });
}
