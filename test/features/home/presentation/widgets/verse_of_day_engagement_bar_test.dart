import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/analytics/share_analytics.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/services/share_count/share_count_service.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/home/domain/entities/verse_of_day_engagement.dart';
import 'package:flutter_pecha/features/home/domain/repositories/home_repository.dart';
import 'package:flutter_pecha/features/home/presentation/providers/use_case_providers.dart';
import 'package:flutter_pecha/features/home/presentation/widgets/verse_of_day_engagement_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth() : super(const AuthState(isLoggedIn: true));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Repo extends Fake implements VerseOfDayRepositoryInterface {
  @override
  Future<Either<Failure, VerseOfDayLikes>> getLikes(String verseId) async =>
      const Left(ServerFailure('x'));

  @override
  Future<Either<Failure, VerseOfDayCommentsPage>> getComments({
    required String verseId,
    int skip = 0,
    int limit = 20,
  }) async => const Left(ServerFailure('x'));
}

class _Counts extends Fake implements ShareCountService {
  _Counts(this.counts);

  final Map<String, int> counts;

  @override
  Future<int?> fetchCount(ShareSurface surface, String contentId) async =>
      counts[contentId];
}

void main() {
  var shareTaps = 0;
  setUp(() => shareTaps = 0);

  Future<void> pump(WidgetTester tester, String id, _Counts counts) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _Auth()),
          verseOfDayDomainRepositoryProvider.overrideWithValue(_Repo()),
          shareCountServiceProvider.overrideWithValue(counts),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 284,
                child: VerseOfDayEngagementBar(
                  verseId: id,
                  trailingAtEnd: false,
                  onCommentTap: () {},
                  onShareCountTap: () => shareTaps++,
                  trailing: const SizedBox(width: 32, height: 32),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the share count, following the verse', (tester) async {
    final counts = _Counts({'a': 1234567, 'b': 6});
    await pump(tester, 'a', counts);
    expect(find.text('1234567'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pump(tester, 'b', counts);
    expect(find.text('6'), findsOneWidget);
    await tester.tap(find.text('6'));
    expect(shareTaps, 1);
  });

  testWidgets('hides a zero or unknown count', (tester) async {
    await pump(tester, 'a', _Counts({'a': 0}));
    expect(find.byType(Text), findsNothing);
    await pump(tester, 'missing', _Counts({}));
    expect(find.byType(Text), findsNothing);
  });
}
