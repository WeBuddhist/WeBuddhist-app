import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/plans/data/models/user/user_subtasks_dto.dart';
import 'package:flutter_pecha/features/plans/data/models/user/user_tasks_dto.dart';
import 'package:flutter_pecha/features/plans/presentation/widgets/plan_navigation/plan_subtask_completion.dart';
import 'package:flutter_pecha/features/plans/presentation/widgets/plan_track/activity_list.dart';
import 'package:flutter_pecha/features/timer/domain/entities/preset_timer.dart';
import 'package:flutter_pecha/features/timer/presentation/models/active_timer_args.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _RecordingCompletion implements PlanSubtaskCompletionService {
  final calls = <(String, int, String)>[];

  int refreshes = 0;

  @override
  Future<bool> completeTimer({
    required String planId,
    required int dayNumber,
    required String subtaskId,
  }) async {
    calls.add((planId, dayNumber, subtaskId));
    return true;
  }

  @override
  void refreshPlanDay(String? planId, int? dayNumber) => refreshes++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _timer = UserSubtasksDto(
  id: 'timer-1',
  isCompleted: false,
  contentType: 'TIMER',
  content: 'Sit quietly and rest in the breath.',
  durationMs: 600000,
);

UserTasksDto _task(List<UserSubtasksDto> subtasks) => UserTasksDto(
  id: 'task-1',
  title: 'Meditate',
  estimatedTime: null,
  displayOrder: 0,
  isCompleted: false,
  subTasks: subtasks,
);

/// The plan day, with a stand-in timer route that rings at once when
/// [ranToEnd] and records the timer it was given.
Future<void> _pump(
  WidgetTester tester, {
  required UserTasksDto task,
  required _RecordingCompletion completion,
  required List<PresetTimer> opened,
  bool ranToEnd = true,
  bool readOnly = false,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder:
            (_, __) => Scaffold(
              body: ActivityList(
                language: 'en',
                tasks: [task],
                today: 2,
                totalDays: 7,
                planId: 'plan-1',
                dayNumber: 2,
                readOnly: readOnly,
                onActivityToggled: (_) {},
              ),
            ),
      ),
      GoRoute(
        path: '/home/timers/active',
        builder: (context, state) {
          final args = state.extra! as ActiveTimerArgs;
          opened.add(args.timer);
          return Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: ranToEnd ? args.onRanToEnd : null,
                  child: const Text('Ring'),
                ),
                TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Done'),
                ),
              ],
            ),
          );
        },
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [planSubtaskCompletionProvider.overrideWithValue(completion)],
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the timer row with its length and the note', (
    tester,
  ) async {
    await _pump(
      tester,
      task: _task([_timer]),
      completion: _RecordingCompletion(),
      opened: [],
    );

    expect(find.text('Meditate'), findsOneWidget);
    expect(find.text('10 min'), findsOneWidget);
    expect(find.text('Sit quietly and rest in the breath.'), findsOneWidget);
  });

  testWidgets('a full run opens the timer and completes the subtask', (
    tester,
  ) async {
    final completion = _RecordingCompletion();
    final opened = <PresetTimer>[];
    await _pump(
      tester,
      task: _task([_timer]),
      completion: completion,
      opened: opened,
    );

    await tester.tap(find.text('10 min'));
    await tester.pumpAndSettle();
    expect(opened.single.durationMs, 600000);
    expect(opened.single.name, 'Meditate');
    expect(opened.single.id, isEmpty);

    await tester.tap(find.text('Ring'));
    await tester.pumpAndSettle();
    // Completed at the bell; the day refreshes only once the screen closes.
    expect(completion.calls, [('plan-1', 2, 'timer-1')]);
    expect(completion.refreshes, 0);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(completion.calls, hasLength(1));
    expect(completion.refreshes, 1);
  });

  testWidgets('a timer-only task opens the timer from its title too', (
    tester,
  ) async {
    final opened = <PresetTimer>[];
    await _pump(
      tester,
      task: _task([_timer]),
      completion: _RecordingCompletion(),
      opened: opened,
    );

    await tester.tap(find.text('Meditate'));
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
  });

  testWidgets('every timer of a task has its own row', (tester) async {
    final completion = _RecordingCompletion();
    await _pump(
      tester,
      task: _task([
        _timer,
        UserSubtasksDto(
          id: 'timer-2',
          isCompleted: false,
          contentType: 'TIMER',
          content: '',
          durationMs: 300000,
        ),
      ]),
      completion: completion,
      opened: [],
    );

    expect(find.text('10 min'), findsOneWidget);
    await tester.tap(find.text('5 min'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ring'));
    await tester.pumpAndSettle();
    expect(completion.calls, [('plan-1', 2, 'timer-2')]);
  });

  testWidgets('a timer stopped early completes nothing', (tester) async {
    final completion = _RecordingCompletion();
    await _pump(
      tester,
      task: _task([_timer]),
      completion: completion,
      opened: [],
      ranToEnd: false,
    );

    await tester.tap(find.text('10 min'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ring'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(completion.calls, isEmpty);
  });

  testWidgets('a read-only page runs the timer but completes nothing', (
    tester,
  ) async {
    final completion = _RecordingCompletion();
    await _pump(
      tester,
      task: _task([_timer]),
      completion: completion,
      opened: [],
      readOnly: true,
    );

    await tester.tap(find.text('10 min'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ring'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(completion.calls, isEmpty);
  });
}
