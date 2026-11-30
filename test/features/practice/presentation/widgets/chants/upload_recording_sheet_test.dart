import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/practice/data/models/space_chant_book_admin_models.dart';
import 'package:flutter_pecha/features/practice/data/repositories/space_chant_book_admin_repository.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/space_chant_book_admin_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/upload_recording_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

/// Records uploads and answers the first [failures] of them with a failure.
class _FakeRepository implements SpaceChantBookAdminRepository {
  _FakeRepository({this.failures = 0});

  int failures;
  final uploads = <({String spaceId, String? title})>[];

  @override
  Future<Either<Failure, SpaceAudioAssetModel>> uploadAudio({
    required String spaceId,
    required File file,
    String? title,
    int? durationMs,
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    uploads.add((spaceId: spaceId, title: title));
    if (failures > 0) {
      failures--;
      return const Left(NetworkFailure('offline'));
    }
    return Right(
      SpaceAudioAssetModel(
        id: 'new',
        spaceId: spaceId,
        title: title ?? '',
        fileName: 'my voice.mp3',
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _spaces = [
  RecordingDestination(spaceId: 's1', name: 'Lodhen Warlord'),
  RecordingDestination(spaceId: 's2', name: 'Tuesday Group'),
];

/// Shows the sheet and returns what it closes with.
Future<Future<UploadedRecording?>> _open(
  WidgetTester tester,
  _FakeRepository repository, {
  List<RecordingDestination> destinations = _spaces,
  String? chantTitle,
}) async {
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        spaceChantBookAdminRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(),
      ),
    ),
  );
  final result = showModalBottomSheet<UploadedRecording>(
    context: navigatorKey.currentContext!,
    isScrollControlled: true,
    builder:
        (_) => UploadRecordingSheet(
          path: '/tmp/my voice.mp3',
          fileName: 'my voice.mp3',
          sizeBytes: 2516582,
          destinations: destinations,
          chantTitle: chantTitle,
        ),
  );
  await tester.pumpAndSettle();
  return result;
}

void main() {
  testWidgets('the name starts as the file name; Done uploads it there', (
    tester,
  ) async {
    final repository = _FakeRepository();
    final result = await _open(tester, repository, chantTitle: 'Refuge');

    expect(find.text('Refuge'), findsOneWidget);
    expect(find.text('2.4 MB'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'my voice');

    await tester.tap(find.text('Tuesday Group'));
    await tester.enterText(find.byType(TextField), 'Lama Dechen');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(repository.uploads.single, (spaceId: 's2', title: 'Lama Dechen'));
    final uploaded = await result;
    expect(uploaded!.asset.id, 'new');
    expect(uploaded.destination.name, 'Tuesday Group');
  });

  testWidgets('one space: no Add to', (tester) async {
    await _open(tester, _FakeRepository(), destinations: [_spaces.first]);
    expect(find.text('Add to'), findsNothing);
  });

  testWidgets('a failed upload says so; tapping it tries again', (
    tester,
  ) async {
    final repository = _FakeRepository(failures: 1);
    final result = await _open(tester, repository);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't upload · Tap to try again"), findsOneWidget);

    await tester.tap(find.text("Couldn't upload · Tap to try again"));
    await tester.pumpAndSettle();
    expect(repository.uploads, hasLength(2));
    expect((await result)!.asset.id, 'new');
  });

  testWidgets('Cancel uploads nothing', (tester) async {
    final repository = _FakeRepository();
    final result = await _open(tester, repository);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repository.uploads, isEmpty);
    expect(await result, isNull);
  });
}
