import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

/// [intentions] is what the server offers in the room the sheet asks
/// about; every scope it asks for is added to [asked].
Future<void> _pump(
  WidgetTester tester, {
  required Future<List<ChatPrayerIntentionDTO>> intentions,
  ChatMessageDTO? editing,
  PrayerRoomScope? scope = const PrayerRoomScope.event('event-1'),
  List<PrayerRoomScope?>? asked,
  bool voice = false,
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
        home: Scaffold(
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

bool _sendEnabled(WidgetTester tester) =>
    tester.widget<ElevatedButton>(find.byType(ElevatedButton)).enabled;

String? _hint(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).decoration?.hintText;

void main() {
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
    // The recorder's native side answers, but refuses to record.
    const channel = MethodChannel('com.llfbandit.record/messages');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'hasPermission') {
        throw PlatformException(code: 'record', message: 'unavailable');
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await _pump(tester, intentions: Future.value([_calm]), voice: true);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PrayerMicButton));
    await tester.pumpAndSettle();

    expect(find.text(_en.event_prayer_voice_failed), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    // Typing clears it.
    await tester.enterText(find.byType(TextField), 'May all be well');
    await tester.pump();
    expect(find.text(_en.event_prayer_voice_failed), findsNothing);
  });
}
