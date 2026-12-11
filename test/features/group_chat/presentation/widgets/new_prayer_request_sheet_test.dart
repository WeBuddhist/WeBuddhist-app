import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pecha/core/error/load_error_kind.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_chat/data/models/chat_message_dto.dart';
import 'package:flutter_pecha/features/group_chat/data/models/chat_prayer_intention_dto.dart';
import 'package:flutter_pecha/features/group_chat/data/models/chat_prayer_request_source_dto.dart';
import 'package:flutter_pecha/features/group_chat/domain/prayer_room_scope.dart';
import 'package:dio/dio.dart';
import 'package:flutter_pecha/features/group_chat/data/datasource/speech_to_text_remote_datasource.dart';
import 'package:flutter_pecha/features/group_chat/presentation/providers/prayer_requests_providers.dart';
import 'package:flutter_pecha/features/group_chat/presentation/providers/speech_to_text_providers.dart';
import 'package:flutter_pecha/features/group_chat/presentation/widgets/prayer_voice_controls.dart';
import 'package:flutter_pecha/features/group_chat/presentation/widgets/new_prayer_request_sheet.dart';
import 'package:fpdart/fpdart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_pecha/core/cache/screen_cache/screen_cache_providers.dart';

import '../../../../helpers/fake_screen_cache_store.dart';
import 'package:flutter_pecha/core/cache/screen_cache/screen_cache_notifier.dart';

/// Read from the English strings so a copy change in Tolgee doesn't break it.
final _en = lookupAppLocalizations(const Locale('en'));
final _defaultHint = _en.event_prayer_hint;
String _intentionHint(String topics) => _en.event_prayer_hint_intention(topics);

const _calm = ChatPrayerIntentionDTO(
  slug: 'calm',
  label: 'Calm',
  color: '#FFFFFF',
  description: 'Illness · Conflict · Stress',
);

const _overcome = ChatPrayerIntentionDTO(
  slug: 'overcome',
  label: 'Overcome',
  color: '#4A78C2',
  description: 'Danger · Harm · Enemies',
);

const _blank = ChatPrayerIntentionDTO(
  slug: 'blank',
  label: 'Blank',
  color: '#E8A33D',
);

ChatMessageDTO _editing(
  ChatPrayerIntentionDTO intention, {
  PrayerRequestEventDTO? event,
}) {
  return ChatMessageDTO(
    id: 'a',
    roomId: 'room-1',
    senderId: 'u1',
    senderEmail: 'u1@example.com',
    senderName: 'Tenzin',
    body: 'May all be well',
    createdAt: '2026-09-11T10:04:00+00:00',
    messageType: ChatMessageDTO.typePrayer,
    intention: intention,
    event: event,
  );
}

/// Answers permission_handler for the microphone with [status] (its
/// platform codes: 0 denied, 1 granted, 4 permanently denied), and
/// [onRequest] when asked. Returns the calls it got.
List<String> _mockMicrophonePermission(
  WidgetTester tester, {
  required int status,
  int? onRequest,
}) {
  const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
  final messenger = tester.binding.defaultBinaryMessenger;
  final calls = <String>[];
  var current = status;
  messenger.setMockMethodCallHandler(channel, (call) async {
    calls.add(call.method);
    switch (call.method) {
      case 'checkPermissionStatus':
        return current;
      case 'requestPermissions':
        current = onRequest ?? current;
        return {7: current};
      case 'openAppSettings':
        return true;
    }
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  return calls;
}

/// [intentions] is what the server offers in the room the sheet asks
/// about; every scope it asks for is added to [asked].
Future<void> _pump(
  WidgetTester tester, {
  required Future<List<ChatPrayerIntentionDTO>> intentions,
  ChatMessageDTO? editing,
  PrayerRoomScope? scope = const PrayerRoomScope.event('event-1'),
  List<PrayerRoomScope?>? asked,
  bool voice = false,
  Widget? home,
}) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        prayerIntentionsProvider.overrideWith(
          () => AutoDisposeScreenCacheFamilyNotifier((ref, scope, bind) {
            asked?.add(scope);
            return intentions;
          }),
        ),
        screenCacheStoreProvider.overrideWithValue(FakeScreenCacheStore()),
        speechToTextDatasourceProvider.overrideWithValue(
          voice
              ? SpeechToTextRemoteDatasource(
                dio: Dio(),
                baseUrl: 'https://stt.example.test',
              )
              : null,
        ),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home:
            home ??
            Scaffold(
              body: NewPrayerRequestSheet(
                scope: scope,
                editing: editing,
                submit:
                    scope == null
                        ? (body, intention) async => Right(editing!)
                        : null,
              ),
            ),
      ),
    ),
  );
}

/// Ten intentions: twice what fits side by side.
final _twoRows = [
  for (var i = 1; i <= 10; i++)
    ChatPrayerIntentionDTO(
      slug: 'intention-$i',
      label: 'Intention $i',
      color: '#4A78C2',
    ),
];

/// Opens the sheet the way the app does, through [NewPrayerRequestSheet.show],
/// on a phone-sized screen with a status bar of [statusBar] and the keyboard
/// up. The route decides how high the sheet may grow, so pumping the widget
/// alone would not show it.
Future<void> _openOnPhone(
  WidgetTester tester, {
  required double statusBar,
  bool voice = false,
  bool startListening = false,
  bool keyboard = true,
  ChatMessageDTO? editing,
  Future<List<ChatPrayerIntentionDTO>>? intentions,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(393, 852);
  tester.view.padding = FakeViewPadding(top: statusBar);
  tester.view.viewPadding = FakeViewPadding(top: statusBar);
  addTearDown(tester.view.reset);

  await _pump(
    tester,
    intentions: intentions ?? Future.value(_twoRows),
    voice: voice,
    home: Scaffold(
      body: Builder(
        builder:
            (context) => TextButton(
              onPressed:
                  () => NewPrayerRequestSheet.show(
                    context,
                    scope: const PrayerRoomScope.event('event-1'),
                    startListening: startListening,
                    editing: editing,
                  ),
              child: const Text('open'),
            ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  // [keyboard] false leaves the screen at full height, as before the
  // keyboard has risen.
  if (!keyboard) return;
  tester.view.viewInsets = const FakeViewPadding(bottom: 336);
  await tester.pumpAndSettle();
}

bool _sendEnabled(WidgetTester tester) =>
    tester.widget<ElevatedButton>(find.byType(ElevatedButton)).enabled;

String? _hint(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).decoration?.hintText;

void main() {
  for (final (name, statusBar) in [('iPhone 16', 59.0), ('Android', 24.0)]) {
    testWidgets('with the keyboard up the sheet stays below the status bar '
        'and the last intention can be reached ($name)', (tester) async {
      await _openOnPhone(tester, statusBar: statusBar);

      final sheet = tester.getRect(find.byType(NewPrayerRequestSheet));
      expect(sheet.top, greaterThanOrEqualTo(statusBar));

      final last = find.text('Intention 10');
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      final submitTop = tester.getTopLeft(find.byType(ElevatedButton)).dy;
      expect(tester.getBottomLeft(last).dy, lessThanOrEqualTo(submitTop));
      // The button itself stays above the keyboard.
      expect(
        tester.getBottomLeft(find.byType(ElevatedButton)).dy,
        lessThanOrEqualTo(852 - 336),
      );
    });
  }

  testWidgets('with the keyboard up on an iPhone the intention names show '
      'whole above the button, without scrolling', (tester) async {
    _mockMicrophonePermission(tester, status: 1, onRequest: 1);
    await _openOnPhone(tester, statusBar: 59, voice: true);
    expect(find.byType(PrayerMicButton), findsOneWidget);

    final submitTop = tester.getTopLeft(find.byType(ElevatedButton)).dy;
    for (var i = 1; i <= 5; i++) {
      expect(
        tester.getBottomLeft(find.text('Intention $i')).dy,
        lessThanOrEqualTo(submitTop),
        reason: 'Intention $i is cut by the button',
      );
    }
  });

  testWidgets('more intentions than fit stay on one row that scrolls '
      'sideways', (tester) async {
    await _openOnPhone(tester, statusBar: 59);

    final rowY = tester.getTopLeft(find.text('Intention 1')).dy;
    for (var i = 2; i <= 10; i++) {
      expect(tester.getTopLeft(find.text('Intention $i')).dy, rowY);
    }
    // The sixth shows in part, the last is off to the right.
    expect(tester.getTopLeft(find.text('Intention 6')).dx, lessThan(393));
    expect(tester.getTopLeft(find.text('Intention 10')).dx, greaterThan(393));

    await tester.ensureVisible(find.text('Intention 10'));
    await tester.pumpAndSettle();
    expect(tester.getTopRight(find.text('Intention 10')).dx, lessThan(393));
    expect(tester.getTopLeft(find.text('Intention 10')).dy, rowY);
  });

  testWidgets('scrolling and choosing an intention keep the keyboard, '
      'and the sheet where it is', (tester) async {
    await _openOnPhone(tester, statusBar: 59);
    final sheet = find.byType(NewPrayerRequestSheet);
    final button = find.byType(ElevatedButton);
    expect(tester.testTextInput.isVisible, isTrue);
    final top = tester.getRect(sheet).top;
    final buttonY = tester.getTopLeft(button).dy;

    await tester.drag(find.byType(TextField), const Offset(0, -80));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Intention 2'), const Offset(-200, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Intention 5'));
    await tester.pumpAndSettle();

    expect(tester.testTextInput.isVisible, isTrue);
    expect(tester.getRect(sheet).top, top);
    expect(tester.getTopLeft(button).dy, buttonY);
  });

  testWidgets('opens with the keyboard up, ready for typing, and the mic '
      'or an intention keeps it', (tester) async {
    _mockMicrophonePermission(tester, status: 0, onRequest: 0);
    await _openOnPhone(tester, statusBar: 59, voice: true, keyboard: false);

    expect(tester.testTextInput.isVisible, isTrue);
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
      isTrue,
    );

    await tester.tap(find.text('Intention 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrayerMicButton));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('opened from the mic, there is no keyboard either', (
    tester,
  ) async {
    _mockMicrophonePermission(tester, status: 0, onRequest: 0);
    await _openOnPhone(
      tester,
      statusBar: 59,
      voice: true,
      startListening: true,
      keyboard: false,
    );

    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('while the mic is busy the keyboard and the sheet stay, '
      'and typing is not taken', (tester) async {
    // The system never answers about the microphone, so the tap on the mic
    // leaves the recorder busy: what the field sees through a recording.
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) => Completer<Object?>().future,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await _openOnPhone(tester, statusBar: 59, voice: true);
    await tester.enterText(find.byType(TextField), 'May all be well');
    await tester.pumpAndSettle();
    final sheet = find.byType(NewPrayerRequestSheet);
    final place = tester.getRect(sheet);
    bool? cursor() =>
        tester.widget<TextField>(find.byType(TextField)).showCursor;
    expect(cursor(), isTrue);

    await tester.tap(find.byType(PrayerMicButton));
    await tester.pumpAndSettle();

    expect(tester.testTextInput.isVisible, isTrue);
    // No cursor blinking in a field that takes no typing.
    expect(cursor(), isFalse);
    expect(tester.getRect(sheet), place);
    tester.testTextInput.enterText('typed while recording');
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'May all be well',
    );
  });

  testWidgets('while the mic is busy a screen reader reads the text but '
      'cannot focus or type into it', (tester) async {
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) => Completer<Object?>().future,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final semantics = tester.ensureSemantics();

    await _openOnPhone(tester, statusBar: 59, voice: true);
    await tester.enterText(find.byType(TextField), 'May all be well');
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PrayerMicButton));
    await tester.pumpAndSettle();

    final node = tester.getSemantics(find.byType(EditableText));
    final data = node.getSemanticsData();
    expect(data.value, 'May all be well');
    expect(data.flagsCollection.isReadOnly, isTrue);
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    expect(data.hasAction(SemanticsAction.focus), isFalse);
    expect(data.hasAction(SemanticsAction.setText), isFalse);
    // The keyboard stays all the same.
    expect(tester.testTextInput.isVisible, isTrue);
    semantics.dispose();
  });

  testWidgets('an edit opens the row on its intention, however far along', (
    tester,
  ) async {
    await _openOnPhone(
      tester,
      statusBar: 59,
      keyboard: false,
      editing: _editing(_twoRows[5]),
    );

    final chosen = tester.getRect(find.text('Intention 6'));
    expect(chosen.left, greaterThanOrEqualTo(0));
    expect(chosen.right, lessThanOrEqualTo(393));
    // Centred, so it is clear there is more on both sides.
    expect(chosen.center.dx, moreOrLessEquals(393 / 2, epsilon: 1));
  });

  testWidgets('an edit whose catalog arrives late still opens on its '
      'intention', (tester) async {
    // The sheet is up, spinner turning, before the intentions arrive.
    await _openOnPhone(
      tester,
      statusBar: 59,
      keyboard: false,
      editing: _editing(_twoRows[9]),
      intentions: Future.delayed(
        const Duration(milliseconds: 600),
        () => _twoRows,
      ),
    );

    final chosen = tester.getRect(find.text('Intention 10'));
    expect(chosen.left, greaterThanOrEqualTo(0));
    expect(chosen.right, lessThanOrEqualTo(393));
  });

  testWidgets('an edit whose saved list lacks its intention opens on it once '
      'the refreshed list has it', (tester) async {
    // What the screen cache does: the saved list first, then the fresh one.
    await _openOnPhone(
      tester,
      statusBar: 59,
      keyboard: false,
      editing: _editing(_twoRows[9]),
      intentions: Future.value(_twoRows.sublist(0, 9)),
    );
    expect(find.text('Intention 10'), findsNothing);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewPrayerRequestSheet)),
    );
    container
        .read(
          prayerIntentionsProvider(
            const PrayerRoomScope.event('event-1'),
          ).notifier,
        )
        .state = AsyncData(_twoRows);
    await tester.pumpAndSettle();

    final chosen = tester.getRect(find.text('Intention 10'));
    expect(chosen.left, greaterThanOrEqualTo(0));
    expect(chosen.right, lessThanOrEqualTo(393));
  });

  testWidgets('a new request never moves the row by itself, whatever is '
      'picked', (tester) async {
    await _openOnPhone(tester, statusBar: 59, keyboard: false);
    final first = tester.getTopLeft(find.text('Intention 1')).dx;

    await tester.tap(find.text('Intention 5'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Intention 1')).dx, first);
  });

  testWidgets('the row stays at its start for an early intention, and for '
      'a new request whatever is picked', (tester) async {
    await _openOnPhone(
      tester,
      statusBar: 59,
      keyboard: false,
      editing: _editing(_twoRows[1]),
    );
    final first = tester.getTopLeft(find.text('Intention 1')).dx;
    expect(first, greaterThanOrEqualTo(0));

    await tester.tap(find.text('Intention 5'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Intention 1')).dx, first);
  });

  testWidgets('only the mic row eases its size, not the text above it', (
    tester,
  ) async {
    await _pump(tester, intentions: Future.value([_calm]), voice: true);
    await tester.pumpAndSettle();

    final eased = find.byType(AnimatedSize);
    expect(
      find.descendant(of: eased, matching: find.byType(PrayerVoiceToolbar)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: eased, matching: find.byType(TextField)),
      findsNothing,
    );
  });

  testWidgets('the hint follows the selected intention', (tester) async {
    await _pump(tester, intentions: Future.value([_calm, _overcome]));
    await tester.pumpAndSettle();

    expect(_hint(tester), _defaultHint);

    await tester.tap(find.text('Calm'));
    await tester.pump();
    expect(_hint(tester), _intentionHint('Illness · Conflict · Stress'));

    await tester.tap(find.text('Overcome'));
    await tester.pump();
    expect(_hint(tester), _intentionHint('Danger · Harm · Enemies'));
  });

  testWidgets('an edited request takes its description from the catalog', (
    tester,
  ) async {
    final catalog = Completer<List<ChatPrayerIntentionDTO>>();
    await _pump(
      tester,
      intentions: catalog.future,
      editing: _editing(
        const ChatPrayerIntentionDTO(
          slug: 'calm',
          label: 'Calm',
          color: '#FFFFFF',
        ),
      ),
    );
    await tester.pump();

    expect(_hint(tester), _defaultHint);

    catalog.complete([_calm, _overcome]);
    await tester.pumpAndSettle();
    expect(_hint(tester), _intentionHint('Illness · Conflict · Stress'));
  });

  testWidgets('an intention without a description keeps the default hint', (
    tester,
  ) async {
    await _pump(tester, intentions: Future.value([_calm, _blank]));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Blank'));
    await tester.pump();
    expect(_hint(tester), _defaultHint);
  });

  testWidgets('offers what the server gives for the event', (tester) async {
    final asked = <PrayerRoomScope?>[];
    await _pump(tester, intentions: Future.value([_overcome]), asked: asked);
    await tester.pumpAndSettle();

    expect(asked.toSet(), {const PrayerRoomScope.event('event-1')});
    expect(find.text('Overcome'), findsOneWidget);
    expect(find.text('Calm'), findsNothing);
  });

  testWidgets('an edit from the own list asks for the room it was posted in', (
    tester,
  ) async {
    final asked = <PrayerRoomScope?>[];
    await _pump(
      tester,
      scope: null,
      intentions: Future.value([_calm]),
      editing: _editing(
        _calm,
        event: const PrayerRequestEventDTO(id: 'event-9'),
      ),
      asked: asked,
    );
    await tester.pumpAndSettle();

    expect(asked.toSet(), {const PrayerRoomScope.event('event-9')});
  });

  testWidgets('an edit keeps its intention when the room no longer offers it', (
    tester,
  ) async {
    await _pump(
      tester,
      intentions: Future.value([_overcome]),
      editing: _editing(_calm),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'May all be well, always');
    await tester.pump();
    expect(_sendEnabled(tester), isTrue);
  });

  testWidgets('counts toward 280 and won\'t send an older longer request', (
    tester,
  ) async {
    await _pump(
      tester,
      intentions: Future.value([_calm, _overcome]),
      editing: _editing(_calm).copyWith(body: 'a' * 300),
    );
    await tester.pumpAndSettle();

    // Saved before the limit: shown in red, says why, and Save stays off.
    expect(find.text('300/280'), findsOneWidget);
    expect(find.text(_en.event_prayer_too_long), findsOneWidget);
    expect(_sendEnabled(tester), isFalse);

    await tester.enterText(find.byType(TextField), 'a' * 280);
    await tester.pump();
    expect(find.text('280/280'), findsOneWidget);
    expect(find.text(_en.event_prayer_too_long), findsNothing);
    expect(_sendEnabled(tester), isTrue);
  });

  group('a recording that did not become text', () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    test('no connection and too many recordings say so', () {
      expect(
        prayerVoiceFailureText(
          l10n,
          const SpeechToTextException(kind: LoadErrorKind.connection),
        ),
        l10n.error_offline_message,
      );
      expect(
        prayerVoiceFailureText(
          l10n,
          const SpeechToTextException(
            detail: 'Too many recordings today.',
            kind: LoadErrorKind.rateLimited,
          ),
        ),
        l10n.error_too_many_requests,
      );
    });

    test('anything else is the app\'s message, never the worker\'s', () {
      for (final error in <Object>[
        const SpeechToTextException(
          detail: 'Please sign in again',
          kind: LoadErrorKind.signedOut,
        ),
        const SpeechToTextException(
          detail: 'Recording is too long.',
          kind: LoadErrorKind.server,
        ),
        const SpeechToTextException(),
        StateError('recorder stopped'),
      ]) {
        expect(
          prayerVoiceFailureText(l10n, error),
          l10n.event_prayer_voice_failed,
          reason: '$error',
        );
      }
    });
  });

  testWidgets('no speech-to-text worker: no mic', (tester) async {
    await _pump(tester, intentions: Future.value([_calm]));
    await tester.pumpAndSettle();

    expect(find.byType(PrayerMicButton), findsNothing);
    expect(find.text(_en.event_prayer_voice_hint), findsNothing);
  });

  testWidgets('with a worker the mic invites speaking, then adding more', (
    tester,
  ) async {
    await _pump(tester, intentions: Future.value([_calm]), voice: true);
    await tester.pumpAndSettle();

    expect(find.byType(PrayerMicButton), findsOneWidget);
    expect(find.text(_en.event_prayer_voice_hint), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'May all be well');
    await tester.pump();
    expect(find.text(_en.event_prayer_voice_add_more), findsOneWidget);
  });

  testWidgets('a recording that cannot start says so beside the mic', (
    tester,
  ) async {
    // The device can't say whether the microphone is allowed.
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'permission', message: 'unavailable');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    // The recorder's native side, which the failed start cleans up.
    const record = MethodChannel('com.llfbandit.record/messages');
    messenger.setMockMethodCallHandler(record, (call) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(record, null));

    await _pump(tester, intentions: Future.value([_calm]), voice: true);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'May all be well');
    await tester.pump();

    await tester.tap(find.byType(PrayerMicButton));
    await tester.pumpAndSettle();

    expect(find.text(_en.event_prayer_voice_failed), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    // Moving the cursor, as a tap into the text does, leaves it.
    tester
        .widget<TextField>(find.byType(TextField))
        .controller!
        .selection = const TextSelection.collapsed(offset: 3);
    await tester.pump();
    expect(find.text(_en.event_prayer_voice_failed), findsOneWidget);

    // Typing clears it.
    await tester.enterText(find.byType(TextField), 'May all beings be well');
    await tester.pump();
    expect(find.text(_en.event_prayer_voice_failed), findsNothing);
  });

  testWidgets('a microphone the system no longer asks about leads to '
      'Settings once the sheet has said so', (tester) async {
    final calls = _mockMicrophonePermission(tester, status: 4);

    await _pump(tester, intentions: Future.value([_calm]), voice: true);
    await tester.pumpAndSettle();

    // Said before any tap.
    expect(find.text(_en.event_prayer_voice_mic_off), findsOneWidget);

    await tester.tap(find.byType(PrayerMicButton));
    await tester.pumpAndSettle();

    expect(calls, contains('openAppSettings'));
    expect(calls, isNot(contains('requestPermissions')));
  });

  testWidgets('a "no" in the system prompt does not open Settings', (
    tester,
  ) async {
    final calls = _mockMicrophonePermission(tester, status: 0, onRequest: 0);

    await _pump(tester, intentions: Future.value([_calm]), voice: true);
    await tester.pumpAndSettle();
    expect(find.text(_en.event_prayer_voice_hint), findsOneWidget);

    await tester.tap(find.byType(PrayerMicButton));
    await tester.pumpAndSettle();

    expect(calls, contains('requestPermissions'));
    expect(calls, isNot(contains('openAppSettings')));
    expect(find.text(_en.event_prayer_voice_mic_off), findsOneWidget);
  });
}
