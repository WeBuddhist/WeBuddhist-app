import 'package:flutter_pecha/features/connect/presentation/utils/connect_ended_utils.dart';
import 'package:flutter_pecha/features/mala/domain/entities/accumulator_group.dart';

/// Whether the group accumulation [groupAccumulatorId] in [groups] is past
/// its end date at [now]. One missing from [groups] has not ended, since the
/// list may not have loaded yet.
bool accumulatorGroupHasEnded(
  List<AccumulatorGroup> groups,
  String groupAccumulatorId,
  DateTime now,
) {
  for (final group in groups) {
    if (group.groupAccumulatorId == groupAccumulatorId) {
      return isPastEndDate(group.endDate, now);
    }
  }
  return false;
}
