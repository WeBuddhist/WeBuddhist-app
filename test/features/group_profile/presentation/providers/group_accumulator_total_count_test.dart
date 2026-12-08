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

    testWidgets('a loaded total outlives its card for the cache time', (
      tester,
    ) async {
      var detailBuilds = 0;
      final container = ProviderContainer(
        overrides: [
          groupAccumulatorDetailProvider.overrideWith(() {
            detailBuilds++;
            return GroupAccumulatorDetailNotifier.fixed(
              Right(_detail(totalCount: 3188)),
            );
          }),
        ],
      );
      addTearDown(container.dispose);
      final provider = groupAccumulatorTotalCountProvider('acc-1');

      // The card scrolls on, loads its total, and scrolls off.
      final first = container.listen(provider, (_, _) {});
      await tester.pump();
      expect(first.read(), 3188);
      first.close();
      await tester.pump(const Duration(minutes: 1));

      // Back within the cache time: still loaded, nothing read again.
      final second = container.listen(provider, (_, _) {});
      expect(second.read(), 3188);
      expect(detailBuilds, 1);
      second.close();

      // Left alone past the cache time: dropped.
      await tester.pump(
        groupAccumulatorCardTotalCacheTime + const Duration(seconds: 1),
      );
      expect(container.exists(provider), isFalse);
    });

    testWidgets('a failed read is not kept, so the next card retries', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [
          groupAccumulatorDetailProvider.overrideWith(
            () => GroupAccumulatorDetailNotifier.fixed(
              const Left(NetworkFailure('offline')),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final provider = groupAccumulatorTotalCountProvider('acc-1');

      final sub = container.listen(provider, (_, _) {});
      await tester.pump();
      expect(sub.read(), isNull);
      sub.close();
      // Well inside the cache time a loaded total would be kept for.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(container.exists(provider), isFalse);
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
