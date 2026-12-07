import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/localization/app_language.dart';
import 'package:flutter_pecha/core/localization/languages_providers.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_request.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_skin.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala_draft.dart';
import 'package:flutter_pecha/features/mala/domain/repositories/space_mantra_repository.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/mala_providers.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/space_malas_providers.dart';
import 'package:flutter_pecha/features/mala/presentation/screens/space_mala_form_screen.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/mala_bead_tile.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/space_bead_style_picker.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/space_mala_request_sent_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _FixedContentLanguage extends StateNotifier<String>
    implements ContentLanguageNotifier {
  _FixedContentLanguage() : super('en');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRepository implements SpaceMantraRepository {
  Failure? requestFailure;
  final sent = <({String spaceId, SpaceMalaDraft draft, File? image})>[];

  /// The form only requests; publishing a mala directly is not its job.
  @override
  Future<Either<Failure, SpaceMalaCreated>> createSpaceMala(
    String spaceId,
    SpaceMalaDraft draft, {
    required String language,
    File? image,
  }) => throw StateError('The form must not create a mala directly');

  @override
  Future<Either<Failure, List<SpaceMala>>> getSpaceMalas(
    String spaceId, {
    required String language,
  }) async => const Right([]);

  @override
  Future<Either<Failure, List<MalaSkin>>> getSpaceSkins(String spaceId) async =>
      const Right([]);

  @override
  Future<Either<Failure, List<MalaRequest>>> getSpaceMalaRequestsInReview(
    String spaceId,
  ) async => const Right([]);

  @override
  Future<Either<Failure, MalaRequest>> requestSpaceMala(
    String spaceId,
    SpaceMalaDraft draft, {
    File? image,
  }) async {
    sent.add((spaceId: spaceId, draft: draft, image: image));
    final failure = requestFailure;
    if (failure != null) return Left(failure);
    // As the server answers: the name trimmed, the beads as sent.
    return Right(
      MalaRequest(
        id: 'r1',
        spaceId: spaceId,
        status: MalaRequestStatus.inReview,
        name: draft.name.trim(),
        beadsPerRound: draft.beadsPerRound,
      ),
    );
  }
}

final _en = lookupAppLocalizations(const Locale('en'));

/// Pumps a page with a button that opens the form, and records what the
/// form closed with in [results].
Future<void> _pump(
  WidgetTester tester,
  _FakeRepository repository,
  List<SpaceMalaRequestSent?> results, {
  bool wholeFlow = false,
  List<MalaSkin> skins = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        spaceMantraRepositoryProvider.overrideWithValue(repository),
        spaceMalaSkinsProvider.overrideWith((ref, spaceId) async => skins),
        malaBeadImageBytesProvider.overrideWith((ref, url) async => null),
        contentLanguageProvider.overrideWith((ref) => _FixedContentLanguage()),
        resolvedContentLanguagesProvider.overrideWithValue(
          AppLanguage.bundledFallback,
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder:
              (context) => Scaffold(
                body: TextButton(
                  onPressed:
                      () async =>
                          wholeFlow
                              ? await openAddSpaceMala(context, 'g1')
                              : results.add(
                                await SpaceMalaFormScreen.show(context, 'g1'),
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
}

Future<void> _fillAndSend(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const ValueKey('space-mala-name')),
    'Tara',
  );
  await tester.enterText(find.byKey(const ValueKey('space-mala-script')), 'x');
  await tester.pump();
  await tester.tap(find.byKey(const ValueKey('space-mala-send')));
  await tester.pumpAndSettle();
}

FilledButton _sendButton(WidgetTester tester) => tester.widget<FilledButton>(
  find.byKey(const ValueKey('space-mala-send')),
);

void main() {
  testWidgets('Send stays off until a name and a mantra are in', (
    tester,
  ) async {
    await _pump(tester, _FakeRepository(), []);

    expect(find.text(_en.space_mala_request_title), findsOneWidget);
    expect(find.text(_en.space_mala_send_helper), findsOneWidget);
    expect(_sendButton(tester).onPressed, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('space-mala-name')),
      'Tara',
    );
    await tester.pump();
    expect(_sendButton(tester).onPressed, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('space-mala-script')),
      'ༀ་ཏཱ་རེ།',
    );
    await tester.pump();
    expect(_sendButton(tester).onPressed, isNotNull);
    expect(find.text(_en.space_mala_send_helper), findsNothing);
  });

  testWidgets('a pronunciation alone is not enough: the script is required', (
    tester,
  ) async {
    await _pump(tester, _FakeRepository(), []);

    expect(find.text(_en.space_mala_request_banner_title), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('space-mala-name')),
      'Tara',
    );
    await tester.enterText(
      find.byKey(const ValueKey('space-mala-pronunciation')),
      'Om Tare',
    );
    await tester.pump();

    expect(_sendButton(tester).onPressed, isNull);
    expect(find.text(_en.space_mala_send_helper), findsOneWidget);
  });

  testWidgets('Send requests the draft and closes with what was sent', (
    tester,
  ) async {
    final repository = _FakeRepository();
    final results = <SpaceMalaRequestSent?>[];
    await _pump(tester, repository, results);

    await tester.enterText(
      find.byKey(const ValueKey('space-mala-name')),
      'Tara',
    );
    await tester.enterText(
      find.byKey(const ValueKey('space-mala-script')),
      'ༀ་ཏཱ་རེ།',
    );
    await tester.enterText(
      find.byKey(const ValueKey('space-mala-pronunciation')),
      'Om Tare',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('space-mala-beads-54')),
    );
    await tester.tap(find.byKey(const ValueKey('space-mala-beads-54')));
    await tester.ensureVisible(find.byKey(const ValueKey('space-mala-notes')));
    await tester.enterText(
      find.byKey(const ValueKey('space-mala-notes')),
      'Our monthly puja',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('space-mala-send')));
    await tester.pumpAndSettle();

    final sent = repository.sent.single;
    expect(sent.spaceId, 'g1');
    expect(sent.image, isNull);
    expect(sent.draft.name, 'Tara');
    expect(sent.draft.pronunciations, {'en': 'Om Tare'});
    expect(sent.draft.beadsPerRound, 54);
    expect(sent.draft.notes, 'Our monthly puja');
    expect(results.single?.name, 'Tara');
    expect(results.single?.beadsPerRound, 54);
    expect(find.byType(SpaceMalaFormScreen), findsNothing);
  });

  testWidgets('a failed send keeps the form and says so', (tester) async {
    final repository =
        _FakeRepository()..requestFailure = const NetworkFailure('offline');
    await _pump(tester, repository, []);

    await tester.enterText(
      find.byKey(const ValueKey('space-mala-name')),
      'Tara',
    );
    await tester.enterText(
      find.byKey(const ValueKey('space-mala-script')),
      'x',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('space-mala-send')));
    await tester.pumpAndSettle();

    expect(find.byType(SpaceMalaFormScreen), findsOneWidget);
    expect(find.text(_en.space_mala_request_failed), findsOneWidget);
    expect(_sendButton(tester).onPressed, isNotNull);
  });

  testWidgets('back closes an empty form at once', (tester) async {
    final results = <SpaceMalaRequestSent?>[];
    await _pump(tester, _FakeRepository(), results);

    await tester.tap(find.byTooltip(_en.back));
    await tester.pumpAndSettle();

    expect(find.byType(SpaceMalaFormScreen), findsNothing);
    expect(results, [null]);
  });

  testWidgets('back with input asks first, and Keep editing stays', (
    tester,
  ) async {
    final repository = _FakeRepository();
    await _pump(tester, repository, []);
    await tester.enterText(
      find.byKey(const ValueKey('space-mala-name')),
      'Tara',
    );
    await tester.enterText(
      find.byKey(const ValueKey('space-mala-script')),
      'x',
    );
    await tester.pump();

    await tester.tap(find.byTooltip(_en.back));
    await tester.pumpAndSettle();
    expect(find.text(_en.space_mala_request_discard_title), findsOneWidget);

    await tester.tap(find.text(_en.group_post_keep_editing));
    await tester.pumpAndSettle();
    expect(find.byType(SpaceMalaFormScreen), findsOneWidget);
    // Keep editing only closes the dialog; it never creates the mala.
    expect(repository.sent, isEmpty);

    await tester.tap(find.byTooltip(_en.back));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_en.group_post_discard));
    await tester.pumpAndSettle();
    expect(find.byType(SpaceMalaFormScreen), findsNothing);
  });

  testWidgets('Default shows the backend default skin and sends no skin', (
    tester,
  ) async {
    const pearl = MalaSkin(
      id: 'pearl',
      name: 'ellipse',
      url: 'https://x/pearl.webp',
      isDefault: true,
    );
    const jade = MalaSkin(id: 'jade', name: 'jade', url: 'https://x/jade.webp');
    // Tall enough that the bead row isn't under the pinned Create bar.
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakeRepository();
    await _pump(tester, repository, [], skins: const [jade, pearl]);

    bool previews(String id) =>
        find
            .byWidgetPredicate((w) => w is MalaSkinPreview && w.skin.id == id)
            .evaluate()
            .isNotEmpty;

    // The row draws what Default will really save.
    expect(previews('pearl'), isTrue);
    expect(find.text(_en.mala_bead_default), findsOneWidget);

    await tester.tap(find.text(_en.mala_bead_style));
    await tester.pumpAndSettle();
    // The default skin is the Default tile, not a second tile of its own.
    expect(
      find.byKey(const ValueKey('space-mala-skin-default')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('space-mala-skin-pearl')), findsNothing);
    expect(find.byKey(const ValueKey('space-mala-skin-jade')), findsOneWidget);

    await tester.tap(find.text(_en.mala_use_this_style));
    await tester.pumpAndSettle();
    await _fillAndSend(tester);

    expect(repository.sent.single.draft.malaSkinId, isNull);
  });

  testWidgets('Request sent shows the bead Default stands for', (tester) async {
    const pearl = MalaSkin(
      id: 'pearl',
      name: 'ellipse',
      url: 'https://x/pearl.webp',
      isDefault: true,
    );
    final results = <SpaceMalaRequestSent?>[];
    await _pump(tester, _FakeRepository(), results, skins: const [pearl]);

    await _fillAndSend(tester);

    expect(results.single?.skin, pearl);
  });

  test('backendDefaultSkin is the skin the list marks default', () {
    const plain = MalaSkin(id: 'a', name: 'a', url: 'u');
    const marked = MalaSkin(id: 'b', name: 'b', url: 'u', isDefault: true);
    expect(backendDefaultSkin(const [plain, marked]), marked);
    expect(backendDefaultSkin(const [plain]), isNull);
  });

  testWidgets('closing a sheet does not bring the keyboard back', (
    tester,
  ) async {
    await _pump(tester, _FakeRepository(), []);
    await tester.enterText(
      find.byKey(const ValueKey('space-mala-name')),
      'Tara',
    );
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.ensureVisible(find.byTooltip(_en.group_event_languages_add));
    await tester.tap(find.byTooltip(_en.group_event_languages_add));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);

    // Dismiss the sheet by tapping above it.
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('a 403 says only admins can request a mala', (tester) async {
    final repository =
        _FakeRepository()..requestFailure = const AuthorizationFailure('no');
    await _pump(tester, repository, []);

    await _fillAndSend(tester);

    expect(find.text(_en.space_mala_request_forbidden), findsOneWidget);
    expect(find.byType(SpaceMalaFormScreen), findsOneWidget);
  });

  testWidgets('the whole flow ends on Request sent, and Back to space '
      'closes it', (tester) async {
    await _pump(tester, _FakeRepository(), [], wholeFlow: true);

    await _fillAndSend(tester);

    expect(find.byType(SpaceMalaFormScreen), findsNothing);
    expect(find.byType(SpaceMalaRequestSentSheet), findsOneWidget);
    expect(find.text(_en.space_mala_request_sent_title), findsOneWidget);
    expect(find.text(_en.space_mala_request_sent_body), findsOneWidget);
    expect(find.text('Tara'), findsOneWidget);
    expect(find.text(_en.space_mala_beads_sent_now('108')), findsOneWidget);
    expect(find.text(_en.space_mala_in_review), findsOneWidget);

    await tester.tap(find.text(_en.space_mala_back_to_space));
    await tester.pumpAndSettle();
    expect(find.byType(SpaceMalaRequestSentSheet), findsNothing);
  });

  testWidgets('leaving the form shows no sheet', (tester) async {
    await _pump(tester, _FakeRepository(), [], wholeFlow: true);

    await tester.tap(find.byTooltip(_en.back));
    await tester.pumpAndSettle();

    expect(find.byType(SpaceMalaFormScreen), findsNothing);
    expect(find.byType(SpaceMalaRequestSentSheet), findsNothing);
  });
}
