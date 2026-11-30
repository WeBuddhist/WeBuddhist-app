import 'package:flutter_pecha/features/mala/domain/entities/accumulator_group.dart';
import 'package:flutter_pecha/features/mala/presentation/utils/accumulator_group_ended.dart';
import 'package:flutter_test/flutter_test.dart';

AccumulatorGroup _group(String id, {DateTime? endDate}) => AccumulatorGroup(
  groupAccumulatorId: id,
  groupId: 'group-$id',
  userTotalCount: 0,
  isJoined: true,
  endDate: endDate,
);

void main() {
  final now = DateTime(2026, 11, 30, 12);
  final groups = [
    _group('open'),
    _group('ended', endDate: DateTime(2026, 11, 29)),
    _group('later', endDate: DateTime(2026, 12, 5)),
  ];

  test('a group past its end date has ended', () {
    expect(accumulatorGroupHasEnded(groups, 'ended', now), isTrue);
  });

  test('a group with no end date, or one still ahead, has not ended', () {
    expect(accumulatorGroupHasEnded(groups, 'open', now), isFalse);
    expect(accumulatorGroupHasEnded(groups, 'later', now), isFalse);
  });

  test('a group that ends while the screen is open is caught at submit', () {
    // The same group, checked again once its end date has gone by.
    expect(accumulatorGroupHasEnded(groups, 'later', now), isFalse);
    final afterEnd = DateTime(2026, 12, 6);
    expect(accumulatorGroupHasEnded(groups, 'later', afterEnd), isTrue);
  });

  test('a group missing from the list has not ended', () {
    expect(accumulatorGroupHasEnded(groups, 'unknown', now), isFalse);
    expect(accumulatorGroupHasEnded(const [], 'ended', now), isFalse);
  });
}
