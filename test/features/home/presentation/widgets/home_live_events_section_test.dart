import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/widgets/live_indicators.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/home/presentation/providers/home_live_events_provider.dart';
import 'package:flutter_pecha/features/home/presentation/widgets/home_live_events_section.dart';
import 'package:flutter_pecha/features/home/presentation/widgets/verse_of_day_carousel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, AsyncValue<List<GroupEvent>> events) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [homeLiveEventsProvider.overrideWith((ref) => events)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: SingleChildScrollView(child: HomeLiveEventsSection()),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows nothing while loading or when nothing is live', (
    tester,
  ) async {
    await _pump(tester, const AsyncValue.loading());
    expect(find.byType(HomeLiveEventCard), findsNothing);

    await _pump(tester, const AsyncValue.data([]));
    expect(find.byType(HomeLiveEventCard), findsNothing);
    expect(find.byType(LiveBadge), findsNothing);
  });

  testWidgets('leaves out an event whose session is over', (tester) async {
    await _pump(
      tester,
      AsyncValue.data([
        GroupEvent(
          id: 'over',
          groupId: 'g1',
          title: 'Over',
          endDate: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ]),
    );
    expect(find.byType(HomeLiveEventCard), findsNothing);
  });

  testWidgets('one card for a live event, no page dots', (tester) async {
    await _pump(
      tester,
      const AsyncValue.data([
        GroupEvent(id: 'e1', groupId: 'g1', title: 'Morning prayers'),
      ]),
    );
    expect(find.byType(HomeLiveEventCard), findsOneWidget);
    expect(find.text('Events'), findsOneWidget);
    expect(find.bySemanticsLabel('LIVE, Morning prayers'), findsOneWidget);
    expect(find.byType(VerseOfDayPageDots), findsNothing);
  });

  testWidgets('pages through several live events', (tester) async {
    await _pump(
      tester,
      const AsyncValue.data([
        GroupEvent(id: 'e1', groupId: 'g1', title: 'First'),
        GroupEvent(id: 'e2', groupId: 'g1', title: 'Second'),
      ]),
    );
    expect(find.byType(VerseOfDayPageDots), findsOneWidget);
    expect(find.bySemanticsLabel('LIVE, First'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('LIVE, Second'), findsOneWidget);
  });
}
