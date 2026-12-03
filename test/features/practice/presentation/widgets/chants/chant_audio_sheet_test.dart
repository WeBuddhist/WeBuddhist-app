import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';
import 'package:flutter_pecha/features/practice/data/models/space_chant_book_admin_models.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/space_chant_book_admin_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_audio_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../plans/fake_audio_player.dart';
import 'package:fpdart/fpdart.dart';

SpaceAudioAssetModel _asset(String id, String title) => SpaceAudioAssetModel(
  id: id,
  spaceId: 's1',
  title: title,
  fileName: '$id.mp3',
);

MyRecitationCollectionItemAudioModel _offered(String id, String title) =>
    MyRecitationCollectionItemAudioModel(
      id: id,
      title: title,
      url: 'https://cdn/$id.mp3',
    );

/// A player whose stop waits until [stopped] is completed.
class _SlowStopPlayer extends FakeAudioPlayer {
  final stopped = Completer<void>();

  @override
  Future<void> stop() async {
    await stopped.future;
    await super.stop();
  }
}

/// Opens the sheet over [library] with [offered], records each save and
/// answers it with [failWith] (null saves).
Future<List<List<String>>> _open(
  WidgetTester tester, {
  required List<SpaceAudioAssetModel> library,
  List<MyRecitationCollectionItemAudioModel> offered = const [],
  Failure? Function(int call)? failWith,
}) async {
  final saves = <List<String>>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        spaceAudioLibraryProvider(
          's1',
        ).overrideWith((ref) async => Right(library)),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder:
              (context) => Scaffold(
                body: TextButton(
                  onPressed:
                      () => showChantAudioSheet(
                        context,
                        chantTitle: 'Refuge',
                        spaceId: 's1',
                        spaceName: 'Lodhen Warlord',
                        offered: offered,
                        onSave: (ids) async {
                          saves.add(ids);
                          return failWith?.call(saves.length);
                        },
                      ),
                  child: const Text('open'),
                ),
              ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return saves;
}

void main() {
  final library = [
    _asset('a1', 'Monks chanting'),
    _asset('a2', 'Nuns chanting'),
    _asset('a3', 'Lama Zopa'),
  ];

  testWidgets('ticking offers a recording; the first ticked is the default', (
    tester,
  ) async {
    final saves = await _open(tester, library: library);
    expect(find.text('Default voice'), findsNothing);

    // Tick the second recording, then the first.
    final ticks = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.checked != null,
    );
    await tester.tap(ticks.at(1));
    await tester.pumpAndSettle();
    await tester.tap(ticks.at(0));
    await tester.pumpAndSettle();

    expect(saves, [
      ['a2'],
      ['a2', 'a1'],
    ]);
    expect(find.text('Default voice'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
  });

  testWidgets('unticking the default hands it on, with Undo', (tester) async {
    final saves = await _open(
      tester,
      library: library,
      offered: [
        _offered('a1', 'Monks chanting'),
        _offered('a2', 'Nuns chanting'),
      ],
    );
    final ticks = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.checked != null,
    );

    await tester.tap(ticks.at(0));
    await tester.pumpAndSettle();
    expect(saves.last, ['a2']);
    expect(find.text('Nuns chanting is now the default'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(saves.last, ['a1', 'a2']);
  });

  testWidgets('Choose default puts the pick first', (tester) async {
    final saves = await _open(
      tester,
      library: library,
      offered: [_offered('a1', 'Monks chanting'), _offered('a3', 'Lama Zopa')],
    );

    await tester.tap(find.text('Default voice'));
    await tester.pumpAndSettle();
    expect(find.text('Choose default'), findsOneWidget);
    final ticks = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.checked != null,
    );
    await tester.tap(ticks.at(1));
    await tester.pumpAndSettle();

    expect(saves.single, ['a3', 'a1']);
    expect(find.text('Audio'), findsOneWidget);
  });

  testWidgets('a failed save puts the ticks back and offers Retry', (
    tester,
  ) async {
    final saves = await _open(
      tester,
      library: library,
      failWith: (call) => call == 1 ? const NetworkFailure('offline') : null,
    );
    final ticks = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.checked != null,
    );

    await tester.tap(ticks.at(0));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't save. Check your connection."), findsOneWidget);
    expect(find.text('Default voice'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(saves, [
      ['a1'],
      ['a1'],
    ]);
    expect(find.text('Default voice'), findsOneWidget);
  });

  testWidgets('Undo keeps what was ticked after the message appeared', (
    tester,
  ) async {
    final saves = await _open(
      tester,
      library: library,
      offered: [
        _offered('a1', 'Monks chanting'),
        _offered('a2', 'Nuns chanting'),
      ],
    );
    final ticks = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.checked != null,
    );

    // Untick the default, then tick a third while Undo is still offered.
    await tester.tap(ticks.at(0));
    await tester.pumpAndSettle();
    await tester.tap(ticks.at(2));
    await tester.pumpAndSettle();
    expect(saves.last, ['a2', 'a3']);

    // Undo brings the old default back first; the third stays offered.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(saves.last, ['a1', 'a2', 'a3']);
  });

  testWidgets('Retry keeps what was ticked after the save failed', (
    tester,
  ) async {
    final saves = await _open(
      tester,
      library: library,
      failWith: (call) => call == 1 ? const NetworkFailure('offline') : null,
    );
    final ticks = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.checked != null,
    );

    // The first tick fails; a second one saves while Retry is still offered.
    await tester.tap(ticks.at(0));
    await tester.pumpAndSettle();
    await tester.tap(ticks.at(1));
    await tester.pumpAndSettle();
    expect(saves.last, ['a2']);

    // Retry adds the failed tick to the list as it is now.
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(saves.last, ['a2', 'a1']);
  });

  testWidgets('Undo and Retry save nothing once their change is in place', (
    tester,
  ) async {
    final saves = await _open(
      tester,
      library: library,
      failWith: (call) => call == 1 ? const NetworkFailure('offline') : null,
    );
    final ticks = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.checked != null,
    );

    // The tick fails, then the same recording is ticked again by hand.
    await tester.tap(ticks.at(0));
    await tester.pumpAndSettle();
    await tester.tap(ticks.at(0));
    await tester.pumpAndSettle();
    expect(saves.length, 2);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(saves.length, 2);
    expect(saves.last, ['a1']);
  });

  testWidgets('a chant offers at most 10 recordings', (tester) async {
    // Tall enough for all eleven rows.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final many = [for (var i = 0; i < 11; i++) _asset('a$i', 'Voice $i')];
    final saves = await _open(
      tester,
      library: many,
      offered: [for (var i = 0; i < 10; i++) _offered('a$i', 'Voice $i')],
    );

    final ticks = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.checked == false,
    );
    await tester.tap(ticks.last);
    await tester.pumpAndSettle();

    expect(saves, isEmpty);
    expect(find.text('A chant can offer up to 10 recordings'), findsOneWidget);
  });

  group('RecordingPreviewPlayer', () {
    test('plays one recording, and stops it on a second tap', () async {
      final player = FakeAudioPlayer();
      final preview = RecordingPreviewPlayer(createPlayer: () => player);
      addTearDown(preview.dispose);

      await preview.toggle('a1', 'https://s3/a1.mp3');
      expect(preview.playingId, 'a1');
      expect(player.urls, ['https://s3/a1.mp3']);

      await preview.toggle('a1', 'https://s3/a1.mp3');
      expect(preview.playingId, isNull);
    });

    test('taps while the last recording stops leave only the newest playing',
        () async {
      final players = <_SlowStopPlayer>[];
      final preview = RecordingPreviewPlayer(
        createPlayer: () {
          final player = _SlowStopPlayer();
          players.add(player);
          return player;
        },
      );
      addTearDown(preview.dispose);

      await preview.toggle('a1', 'https://s3/a1.mp3');
      final second = preview.toggle('a2', 'https://s3/a2.mp3');
      final third = preview.toggle('a3', 'https://s3/a3.mp3');
      await pumpEventQueue();
      // Nothing starts over the recording still stopping.
      expect(players, hasLength(1));

      players.first.stopped.complete();
      await Future.wait([second, third]);

      expect(preview.playingId, 'a3');
      expect(players.map((p) => p.urls.single), [
        'https://s3/a1.mp3',
        'https://s3/a3.mp3',
      ]);
      players.last.stopped.complete();
    });

    test('a stop while the last recording stops cancels the next', () async {
      final players = <_SlowStopPlayer>[];
      final preview = RecordingPreviewPlayer(
        createPlayer: () {
          final player = _SlowStopPlayer();
          players.add(player);
          return player;
        },
      );
      addTearDown(preview.dispose);

      await preview.toggle('a1', 'https://s3/a1.mp3');
      final second = preview.toggle('a2', 'https://s3/a2.mp3');
      final stopped = preview.stop();
      players.first.stopped.complete();
      await Future.wait([second, stopped]);

      expect(preview.playingId, isNull);
      expect(players, hasLength(1));
    });

    test('closing it mid-preview announces nothing after', () async {
      final preview = RecordingPreviewPlayer(createPlayer: FakeAudioPlayer.new);
      var announcements = 0;
      preview.addListener(() => announcements++);
      await preview.toggle('a1', 'https://s3/a1.mp3');
      announcements = 0;

      // Would throw in debug if stop() notified after dispose.
      preview.dispose();
      await pumpEventQueue();

      expect(preview.playingId, isNull);
      expect(announcements, 0);
    });
  });
}
