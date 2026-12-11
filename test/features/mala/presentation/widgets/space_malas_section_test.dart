import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_request.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/space_malas_providers.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/mala_in_review_badge.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/space_malas_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

final _en = lookupAppLocalizations(const Locale('en'));

const _tara = MalaRequest(
  id: 'r1',
  spaceId: 'g1',
  status: MalaRequestStatus.inReview,
  name: 'Test Tara',
  beadsPerRound: 108,
);

void main() {
  /// Reads of the space's own malas, which the section must not ask for.
  late int malaReads;

  setUp(() => malaReads = 0);

  Future<void> pump(
    WidgetTester tester,
    Future<Either<Failure, List<MalaRequest>>> requests,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          spaceMalasProvider('g1').overrideWith((ref) async {
            malaReads++;
            return const Right([
              SpaceMala(id: 'a', title: 'Green Tara', text: 'x'),
            ]);
          }),
          spaceMalaRequestsInReviewProvider(
            'g1',
          ).overrideWith((ref) => requests),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SpaceMalasSection(spaceId: 'g1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void expectNothingDrawn() {
    expect(find.text(_en.space_malas_heading), findsNothing);
    expect(find.byType(SpaceMalaRequestTile), findsNothing);
    expect(find.byType(SpaceMalaTile), findsNothing);
  }

  testWidgets('shows the requests in review, not the space\'s own malas', (
    tester,
  ) async {
    await pump(tester, Future.value(const Right([_tara])));

    expect(find.text(_en.space_malas_heading), findsOneWidget);
    expect(find.byType(SpaceMalaRequestTile), findsOneWidget);
    expect(find.text('Test Tara'), findsOneWidget);
    expect(find.byType(MalaInReviewBadge), findsOneWidget);
    expect(find.text(_en.space_mala_in_review), findsOneWidget);
    expect(find.byType(SpaceMalaTile), findsNothing);
    expect(find.text('Green Tara'), findsNothing);
    expect(malaReads, 0);
  });

  testWidgets('draws nothing with no requests in review', (tester) async {
    await pump(tester, Future.value(const Right([])));

    expectNothingDrawn();
    expect(malaReads, 0);
  });

  testWidgets('draws nothing when the requests fail to load', (tester) async {
    await pump(tester, Future.value(const Left(ServerFailure('boom'))));

    expectNothingDrawn();
    expect(tester.takeException(), isNull);
  });

  testWidgets('draws nothing while the requests load', (tester) async {
    final pending = Completer<Either<Failure, List<MalaRequest>>>();
    await pump(tester, pending.future);

    expectNothingDrawn();

    pending.complete(const Right([_tara]));
    await tester.pumpAndSettle();
    expect(find.text('Test Tara'), findsOneWidget);
  });
}
