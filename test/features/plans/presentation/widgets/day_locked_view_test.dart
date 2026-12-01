import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/plans/domain/day_lock.dart';
import 'package:flutter_pecha/features/plans/presentation/widgets/day_locked_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

/// Shows "locked" or "open" for [lock], rebuilt by [DayUnlockRebuild].
class _Probe extends StatefulWidget {
  const _Probe(this.lock, this.onDue);

  final DayLock lock;
  final VoidCallback onDue;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> with DayUnlockRebuild {
  @override
  void onDayUnlockDue() => widget.onDue();

  @override
  Widget build(BuildContext context) {
    scheduleDayUnlock([widget.lock]);
    return Text(widget.lock.isClosedByAuthor() ? 'locked' : 'open');
  }
}

void main() {
  testWidgets('LOCKED shows only that the day is locked', (tester) async {
    await tester.pumpWidget(
      _app(const DayLockedView(lock: DayLock(mode: DayLockMode.locked))),
    );

    expect(find.text('This day is locked'), findsOneWidget);
    expect(find.textContaining('Opens'), findsNothing);
  });

  testWidgets('LOCKED_UNTIL also shows when it opens, in local time', (
    tester,
  ) async {
    final unlocksAt = DateTime.utc(2026, 12, 8, 5);
    await tester.pumpWidget(
      _app(
        DayLockedView(
          lock: DayLock(mode: DayLockMode.lockedUntil, unlocksAt: unlocksAt),
        ),
      ),
    );

    final local = DateFormat.MMMd('en').add_jm().format(unlocksAt.toLocal());
    expect(find.text('This day is locked'), findsOneWidget);
    expect(find.text('Opens $local'), findsOneWidget);
  });

  testWidgets('a timed lock rebuilds the screen once it opens', (
    tester,
  ) async {
    var due = 0;
    final lock = DayLock(
      mode: DayLockMode.lockedUntil,
      unlocksAt: DateTime.now().add(const Duration(seconds: 1)),
    );
    await tester.pumpWidget(_app(_Probe(lock, () => due++)));
    expect(find.text('locked'), findsOneWidget);

    // Real time has to pass for the clock check; the fake timer then fires.
    await tester.runAsync(() => Future.delayed(const Duration(seconds: 2)));
    await tester.pump(const Duration(seconds: 3));

    expect(due, 1);
    expect(find.text('open'), findsOneWidget);
  });
}
