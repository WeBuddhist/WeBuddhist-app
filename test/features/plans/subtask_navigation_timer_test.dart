import 'package:flutter_pecha/features/plans/data/models/plan_subtasks_model.dart';
import 'package:flutter_pecha/features/plans/data/models/plan_tasks_model.dart';
import 'package:flutter_pecha/features/plans/data/models/response/featured_day_response.dart';
import 'package:flutter_pecha/features/plans/data/models/user/user_subtasks_dto.dart';
import 'package:flutter_pecha/features/plans/data/models/user/user_tasks_dto.dart';
import 'package:flutter_pecha/features/plans/domain/subtask_navigation.dart';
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
      expect(PlanSubtaskNavigation.timerSubtaskForUserTask(task), same(timer));
      expect(PlanSubtaskNavigation.fromUserTasks([task]), isEmpty);
    });

    test('a timer beside text keeps the text in the reader', () {
      final task = _task([_text('text-1', 0), timer]);
      final items = PlanSubtaskNavigation.fromUserTasks([task]);

      expect(PlanSubtaskNavigation.hasUserTaskReaderContent(task), isTrue);
      expect(PlanSubtaskNavigation.timerSubtaskForUserTask(task), same(timer));
      expect(items, hasLength(1));
      expect(items.single.subtaskIds, ['text-1']);
    });

    test('a timer with a bad length is skipped', () {
      final bad = UserSubtasksDto.fromJson(_timerJson(durationMs: 500));
      final task = _task([bad]);
      expect(PlanSubtaskNavigation.timerSubtaskForUserTask(task), isNull);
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
        PlanSubtaskNavigation.timerSubtaskForPlanTask(task)?.id,
        'timer-1',
      );
    });
  });
}
