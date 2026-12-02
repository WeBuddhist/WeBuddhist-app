import 'package:flutter_pecha/core/l10n/generated/app_localizations_en.dart';
import 'package:flutter_pecha/features/plans/data/models/plan_subtasks_model.dart';
import 'package:flutter_pecha/features/plans/data/models/plan_tasks_model.dart';
import 'package:flutter_pecha/features/plans/data/models/response/featured_day_response.dart';
import 'package:flutter_pecha/features/plans/data/models/user/user_subtasks_dto.dart';
import 'package:flutter_pecha/features/plans/data/models/user/user_tasks_dto.dart';
import 'package:flutter_pecha/features/plans/domain/subtask_navigation.dart';
import 'package:flutter_pecha/features/plans/presentation/widgets/plan_timer_row.dart';
import 'package:flutter_pecha/features/reader/data/models/navigation_context.dart';
import 'package:flutter_test/flutter_test.dart';

/// An enrolled TIMER subtask as the API sends it.
Map<String, dynamic> _timerJson({int? durationMs = 600000, String? note}) => {
  'id': 'timer-1',
  'content_type': 'TIMER',
  'content': note,
  'duration_ms': durationMs,
  'display_order': 3,
  'is_completed': false,
};

UserSubtasksDto _text(String id, int order) => UserSubtasksDto(
  id: id,
  isCompleted: false,
  contentType: PlanContentTypes.text,
  content: 'Chant this',
  displayOrder: order,
);

UserTasksDto _task(List<UserSubtasksDto> subtasks) => UserTasksDto(
  id: 'task-1',
  title: 'Meditate',
  estimatedTime: null,
  displayOrder: 0,
  isCompleted: false,
  subTasks: subtasks,
);

void main() {
  group('validTimerDurationMs', () {
    int? valid(int? ms, {String type = 'TIMER'}) =>
        PlanContentTypes.validTimerDurationMs(type, ms);

    test('accepts 1 second to 23:59:59', () {
      expect(valid(1000), 1000);
      expect(valid(600000), 600000);
      expect(valid(86399000), 86399000);
      expect(valid(600000, type: ' timer '), 600000);
    });

    test('rejects missing, out-of-range and non-timer values', () {
      expect(valid(null), isNull);
      expect(valid(999), isNull);
      expect(valid(0), isNull);
      expect(valid(86399001), isNull);
      expect(valid(600000, type: 'TEXT'), isNull);
    });
  });

  group('timer subtask DTOs', () {
    test('UserSubtasksDto reads duration_ms and round-trips it', () {
      final dto = UserSubtasksDto.fromJson(_timerJson(note: 'Rest'));
      expect(dto.durationMs, 600000);
      expect(dto.timerDurationMs, 600000);
      expect(dto.content, 'Rest');
      expect(UserSubtasksDto.fromJson(dto.toJson()).durationMs, 600000);
    });

    test('a note-less timer has empty content, not a crash', () {
      final dto = UserSubtasksDto.fromJson(_timerJson());
      expect(dto.content, '');
    });

    test('PlanSubtasksModel reads duration_ms and round-trips it', () {
      final model = PlanSubtasksModel.fromJson(_timerJson());
      expect(model.timerDurationMs, 600000);
      expect(model.content, isNull);
      expect(PlanSubtasksModel.fromJson(model.toJson()).durationMs, 600000);
    });

    test('a float duration_ms is read as an int', () {
      final json = _timerJson()..['duration_ms'] = 600000.0;
      expect(UserSubtasksDto.fromJson(json).durationMs, 600000);
    });

    test('other types have no timer length', () {
      final json = _timerJson()..['content_type'] = 'TEXT';
      expect(UserSubtasksDto.fromJson(json).timerDurationMs, isNull);
    });

    // Before this fix, `content as String` threw on a note-less timer.
    test('FeaturedDaySubtask accepts a timer with null content', () {
      final subtask = FeaturedDaySubtask.fromJson(_timerJson());
      expect(subtask.content, '');
      expect(subtask.durationMs, 600000);
    });
  });

  group('PlanSubtaskNavigation and timers', () {
    final timer = UserSubtasksDto.fromJson(_timerJson());

    test('a timer-only task is navigable but has no reader item', () {
      final task = _task([timer]);
      expect(PlanSubtaskNavigation.isUserTaskNavigable(task), isTrue);
      expect(PlanSubtaskNavigation.hasUserTaskReaderContent(task), isFalse);
      expect(PlanSubtaskNavigation.timerSubtasksForUserTask(task), [timer]);
      expect(PlanSubtaskNavigation.fromUserTasks([task]), isEmpty);
    });

    test('a timer beside text keeps the text in the reader', () {
      final task = _task([_text('text-1', 0), timer]);
      final items = PlanSubtaskNavigation.fromUserTasks([task]);

      expect(PlanSubtaskNavigation.hasUserTaskReaderContent(task), isTrue);
      expect(PlanSubtaskNavigation.timerSubtasksForUserTask(task), [timer]);
      expect(items, hasLength(1));
      expect(items.single.subtaskIds, ['text-1']);
    });

    test('Start runs the timer only once the reader part is done', () {
      UserSubtasksDto text({required bool done}) => UserSubtasksDto(
        id: 'text-1',
        isCompleted: done,
        contentType: PlanContentTypes.text,
        content: 'Chant this',
        displayOrder: 0,
      );
      UserSubtasksDto? start(List<UserSubtasksDto> subtasks) =>
          PlanSubtaskNavigation.timerToStartForUserTask(_task(subtasks));
      final doneTimer = UserSubtasksDto.fromJson(
        _timerJson()..['is_completed'] = true,
      );

      expect(start([text(done: false), timer]), isNull);
      expect(start([text(done: true), timer]), same(timer));
      expect(start([text(done: true), doneTimer]), isNull);
      expect(start([doneTimer, timer]), same(timer));
      expect(start([doneTimer]), same(doneTimer));
    });

    test('a timer with a bad length is skipped', () {
      final bad = UserSubtasksDto.fromJson(_timerJson(durationMs: 500));
      final task = _task([bad]);
      expect(PlanSubtaskNavigation.timerSubtasksForUserTask(task), isEmpty);
      expect(PlanSubtaskNavigation.isUserTaskNavigable(task), isFalse);
    });

    test('the preview model finds the timer too', () {
      final task = PlanTasksModel(
        id: 'task-1',
        title: 'Meditate',
        subtasks: [PlanSubtasksModel.fromJson(_timerJson())],
      );
      expect(PlanSubtaskNavigation.isPlanTaskNavigable(task), isTrue);
      expect(PlanSubtaskNavigation.hasPlanTaskReaderContent(task), isFalse);
      expect(
        PlanSubtaskNavigation.timerSubtasksForPlanTask(task).single.id,
        'timer-1',
      );
    });
  });

  group('timer row', () {
    final l10n = AppLocalizationsEn();

    test('formats the length in hours, minutes and seconds as needed', () {
      expect(planTimerLengthLabel(600000, l10n), '10 min');
      expect(planTimerLengthLabel(45000, l10n), '45 sec');
      expect(planTimerLengthLabel(5400000, l10n), '1hr 30min');
      expect(planTimerLengthLabel(86399000, l10n), '23hr 59min 59sec');
    });

    test('uses Tibetan digits for Tibetan', () {
      expect(planTimerLengthLabel(600000, l10n, tibetan: true), '༡༠ min');
    });

    test('the timer is a bare duration with default bells and no sound', () {
      final preset = planSubtaskTimer(name: 'Meditate', durationMs: 600000);
      expect(preset.id, isEmpty);
      expect(preset.durationMs, 600000);
      expect(preset.bellAtStart, isTrue);
      expect(preset.bellAtEnd, isTrue);
      expect(preset.ambientSoundId, isNull);
    });
  });
}
