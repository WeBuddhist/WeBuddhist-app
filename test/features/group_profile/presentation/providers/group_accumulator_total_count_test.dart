import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_accumulator.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_accumulator_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

GroupAccumulatorDetail _detail({int? totalCount}) => GroupAccumulatorDetail(
  id: 'acc-1',
  presetAccumulatorId: 'preset-1',
  groupId: 'group-1',
  title: 'Green Tara mantra',
  targetCount: 108,
  totalCount: totalCount,
);

int? _read(GroupAccumulatorDetailNotifier Function() detail) {
  final container = ProviderContainer(
    overrides: [groupAccumulatorDetailProvider.overrideWith(detail)],
  );
  addTearDown(container.dispose);
  // Listen, as a card does, so the autoDispose providers stay alive.
  final sub = container.listen(
    groupAccumulatorTotalCountProvider('acc-1'),
    (_, _) {},
  );
  return sub.read();
}

void main() {
  group('groupAccumulatorTotalCountProvider', () {
    test('is null while the detail loads', () {
      expect(_read(GroupAccumulatorDetailNotifier.pending), isNull);
    });

    test("gives the detail's total", () {
      expect(
        _read(
          () => GroupAccumulatorDetailNotifier.fixed(
            Right(_detail(totalCount: 3188)),
          ),
        ),
        3188,
      );
    });

    test('keeps a real zero as zero', () {
      expect(
        _read(
          () => GroupAccumulatorDetailNotifier.fixed(
            Right(_detail(totalCount: 0)),
          ),
        ),
        0,
      );
    });

    test('is null when the detail fails', () {
      expect(
        _read(
          () => GroupAccumulatorDetailNotifier.fixed(
            const Left(NetworkFailure('offline')),
          ),
        ),
        isNull,
      );
    });
  });
}
