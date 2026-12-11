import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/error/load_error_kind.dart';
import 'package:flutter_pecha/features/plans/domain/entities/plan.dart';
import 'package:flutter_pecha/features/plans/domain/usecases/plans_usecases.dart';
import 'package:flutter_pecha/features/plans/presentation/providers/plan_search_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _GetPlans implements GetPlansUseCase {
  _GetPlans(this.result);

  Either<Failure, List<Plan>> result;

  @override
  Future<Either<Failure, List<Plan>>> call(GetPlansParams params) async =>
      result;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Searches for "refuge" and waits for the answer, past the typing delay.
Future<PlanSearchState> _search(Either<Failure, List<Plan>> result) async {
  final notifier = PlanSearchNotifier(
    getPlansUseCase: _GetPlans(result),
    languageCode: 'en',
  );
  addTearDown(notifier.dispose);
  notifier.search('refuge');
  await notifier.loadMore();
  return notifier.state;
}

void main() {
  test('a failed search keeps why it failed', () async {
    final server = await _search(
      const Left(ServerFailure('getPlans: Server error (500)')),
    );
    expect(server.error, isNotNull);
    expect(server.errorKind, LoadErrorKind.server);

    final offline = await _search(
      const Left(NetworkFailure('getPlans: No internet connection')),
    );
    expect(offline.errorKind, LoadErrorKind.connection);
  });

  test('a search that works has no error', () async {
    final state = await _search(const Right([]));

    expect(state.error, isNull);
    expect(state.errorKind, isNull);
  });
}
