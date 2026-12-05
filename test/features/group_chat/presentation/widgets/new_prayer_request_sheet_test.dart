import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_chat/data/models/chat_message_dto.dart';
import 'package:flutter_pecha/features/group_chat/data/models/chat_prayer_intention_dto.dart';
import 'package:flutter_pecha/features/group_chat/domain/prayer_room_scope.dart';
import 'package:flutter_pecha/features/group_chat/presentation/providers/prayer_requests_providers.dart';
import 'package:flutter_pecha/features/group_chat/presentation/widgets/new_prayer_request_sheet.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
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

ChatMessageDTO _editing(ChatPrayerIntentionDTO intention) {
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
  );
}

/// [event] is event-1 as the server sends it; by default it allows every
/// intention.
Future<void> _pump(
  WidgetTester tester, {
  required Future<List<ChatPrayerIntentionDTO>> catalog,
  ChatMessageDTO? editing,
  Future<GroupEvent>? event,
}) {
  final eventDetail =
      event ?? Future.value(const GroupEvent(id: 'event-1', groupId: 'g1'));
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        prayerIntentionsProvider.overrideWith(
          () => AutoDisposeScreenCacheNotifier((ref, bind) => catalog),
        ),
        groupEventDetailProvider.overrideWith(
          () => GroupEventDetailNotifier(
            (ref, eventId, bind) async => Right(await eventDetail),
          ),
        ),
        screenCacheStoreProvider.overrideWithValue(FakeScreenCacheStore()),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NewPrayerRequestSheet(
            scope: const PrayerRoomScope.event('event-1'),
            editing: editing,
          ),
        ),
      ),
    ),
  );
}

GroupEvent _allowing(List<String> slugs) =>
    GroupEvent(id: 'event-1', groupId: 'g1', prayerIntentionSlugs: slugs);

bool _sendEnabled(WidgetTester tester) =>
    tester.widget<ElevatedButton>(find.byType(ElevatedButton)).enabled;

String? _hint(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).decoration?.hintText;

void main() {
  testWidgets('the hint follows the selected intention', (tester) async {
    await _pump(tester, catalog: Future.value([_calm, _overcome]));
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
      catalog: catalog.future,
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
    await _pump(tester, catalog: Future.value([_calm, _blank]));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Blank'));
    await tester.pump();
    expect(_hint(tester), _defaultHint);
  });

  testWidgets('offers only the intentions the event allows', (tester) async {
    await _pump(
      tester,
      catalog: Future.value([_calm, _overcome, _blank]),
      event: Future.value(_allowing(['overcome'])),
    );
    await tester.pumpAndSettle();

    expect(find.text('Overcome'), findsOneWidget);
    expect(find.text('Calm'), findsNothing);
    expect(find.text('Blank'), findsNothing);
  });

  testWidgets('an intention the event turns out not to allow can\'t be sent', (
    tester,
  ) async {
    final event = Completer<GroupEvent>();
    await _pump(
      tester,
      catalog: Future.value([_calm, _overcome]),
      event: event.future,
    );
    await tester.pumpAndSettle();

    // Picked while the event was still loading, when every one was offered.
    await tester.tap(find.text('Calm'));
    await tester.enterText(find.byType(TextField), 'May all be well');
    await tester.pump();
    expect(_sendEnabled(tester), isTrue);

    event.complete(_allowing(['overcome']));
    await tester.pumpAndSettle();
    expect(find.text('Calm'), findsNothing);
    expect(_sendEnabled(tester), isFalse);

    await tester.tap(find.text('Overcome'));
    await tester.pump();
    expect(_sendEnabled(tester), isTrue);
  });

  testWidgets('an edit keeps its intention after the event drops it', (
    tester,
  ) async {
    await _pump(
      tester,
      catalog: Future.value([_calm, _overcome]),
      event: Future.value(_allowing(['overcome'])),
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
      catalog: Future.value([_calm, _overcome]),
      editing: _editing(_calm).copyWith(body: 'a' * 300),
    );
    await tester.pumpAndSettle();

    // Saved before the limit: shown in red and Save stays off.
    expect(find.text('300/280'), findsOneWidget);
    expect(_sendEnabled(tester), isFalse);

    await tester.enterText(find.byType(TextField), 'a' * 280);
    await tester.pump();
    expect(find.text('280/280'), findsOneWidget);
    expect(_sendEnabled(tester), isTrue);
  });
}
