import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/storage/storage_keys.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_space_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/screens/your_spaces_screen.dart';
import 'package:flutter_pecha/features/connect/presentation/widgets/connect_unread_dot.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_rooms_list.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Shaped like the joined-spaces API: counts in joiner_count and
// follower_count, member_count left out.
const _spaces = [
  GroupProfile(id: 'a', title: 'WeBuddhist', joinerCount: 1200),
  GroupProfile(id: 'b', title: 'Light of Buddhadharma', joinerCount: 2),
  GroupProfile(
    id: 'c',
    title: 'Dharma Voices',
    groupType: GroupType.page,
    followerCount: 1,
  ),
];

/// The member's spaces as the server has them; a refresh reads them again.
final _serverSpaces = StateProvider<List<GroupProfile>>((ref) => _spaces);

/// How many times the screen asked for the spaces again.
int _refreshes = 0;

/// What the next refresh finds on the server, e.g. an approved private space.
List<GroupProfile>? _onNextRefresh;

Future<ProviderContainer> _open(WidgetTester tester) async {
  _refreshes = 0;
  _onNextRefresh = null;
  late final ProviderContainer container;
  container = ProviderContainer(
    overrides: [
      joinedSpacesProvider.overrideWith(
        (ref) =>
            JoinedSpaces(spaces: ref.watch(_serverSpaces), isLoading: false),
      ),
      joinedSpacesRefresherProvider.overrideWithValue(() async {
        _refreshes++;
        if (_onNextRefresh case final spaces?) {
          container.read(_serverSpaces.notifier).state = spaces;
        }
      }),
      unreadSpacesProvider.overrideWithValue(const {
        'b': SpaceUnread(chat: true),
      }),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder:
              (context) => Scaffold(
                body: TextButton(
                  onPressed:
                      () => YourSpacesScreen.show(context, currentSpaceId: 'a'),
                  child: const Text('open'),
                ),
              ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('lists the spaces with a dot only on the unread one', (
    tester,
  ) async {
    await _open(tester);

    expect(find.text('Your spaces'), findsOneWidget);
    expect(find.text('1.2k members'), findsOneWidget);
    expect(find.text('2 members'), findsOneWidget);
    expect(find.text('1 follower'), findsOneWidget);
    expect(find.text('0 members'), findsNothing);
    expect(find.text('Find your space'), findsOneWidget);
    expect(find.byType(ConnectUnreadDot), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Light of Buddhadharma'),
          matching: find.byType(Row),
        ),
        matching: find.byType(ConnectUnreadDot),
      ),
      findsOneWidget,
    );
  });

  testWidgets('lists the most recently opened spaces first', (tester) async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.connectRecentSpaceIds: ['c', 'b'],
    });
    await _open(tester);

    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    expect(top('Dharma Voices'), lessThan(top('Light of Buddhadharma')));
    expect(top('Light of Buddhadharma'), lessThan(top('WeBuddhist')));
  });

  testWidgets('reloads the spaces each time it opens', (tester) async {
    await _open(tester);
    expect(_refreshes, 1);
  });

  testWidgets('pulling down shows a private space approved meanwhile', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Approved Sangha'), findsNothing);

    // An admin approved the join request on the server.
    _onNextRefresh = [
      ..._spaces,
      const GroupProfile(id: 'd', title: 'Approved Sangha', joinerCount: 5),
    ];
    await tester.fling(find.text('WeBuddhist'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(_refreshes, 2);
    expect(find.text('Approved Sangha'), findsOneWidget);
  });

  testWidgets('choosing a space remembers it and closes the panel', (
    tester,
  ) async {
    final container = await _open(tester);

    await tester.tap(find.text('Light of Buddhadharma'));
    await tester.pumpAndSettle();

    expect(find.byType(YourSpacesScreen), findsNothing);
    expect(container.read(connectLastSpaceProvider).spaceId, 'b');
  });
}
