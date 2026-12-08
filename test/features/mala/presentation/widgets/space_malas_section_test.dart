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

Future<void> _pump(
  WidgetTester tester,
  Either<Failure, List<SpaceMala>> result, {
  List<MalaRequest> requests = const [],
  bool showsRequests = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        spaceMalasProvider('g1').overrideWith((ref) async => result),
        spaceMalaRequestsInReviewProvider(
          'g1',
        ).overrideWith((ref) async => Right(requests)),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SpaceMalasSection(spaceId: 'g1', showsRequests: showsRequests),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows a heading and one tile per mala', (tester) async {
    await _pump(
      tester,
      const Right([
        SpaceMala(id: 'a', title: 'Medicine Buddha', text: 'x'),
        SpaceMala(id: 'b', title: 'Green Tara', text: 'y'),
      ]),
    );

    expect(find.text(_en.space_malas_heading), findsOneWidget);
    expect(find.byType(SpaceMalaTile), findsNWidgets(2));
    expect(find.text('Medicine Buddha'), findsOneWidget);
    expect(find.text('Green Tara'), findsOneWidget);
  });

  testWidgets('draws nothing with no malas', (tester) async {
    await _pump(tester, const Right([]));

    expect(find.text(_en.space_malas_heading), findsNothing);
    expect(find.byType(SpaceMalaTile), findsNothing);
  });

  testWidgets('draws nothing when the list fails', (tester) async {
    await _pump(tester, const Left(NotFoundFailure('not a member')));

    expect(find.text(_en.space_malas_heading), findsNothing);
  });

  testWidgets('admins see requests in review after the malas', (
    tester,
  ) async {
    await _pump(
      tester,
      const Right([SpaceMala(id: 'a', title: 'Medicine Buddha', text: 'x')]),
      requests: const [_tara],
      showsRequests: true,
    );

    expect(find.byType(SpaceMalaTile), findsOneWidget);
    expect(find.byType(SpaceMalaRequestTile), findsOneWidget);
    expect(find.text('Test Tara'), findsOneWidget);
    expect(find.byType(MalaInReviewBadge), findsOneWidget);
    expect(find.text(_en.space_mala_in_review), findsOneWidget);
  });

  testWidgets('a request alone still shows the section', (tester) async {
    await _pump(
      tester,
      const Right([]),
      requests: const [_tara],
      showsRequests: true,
    );

    expect(find.text(_en.space_malas_heading), findsOneWidget);
    expect(find.byType(SpaceMalaRequestTile), findsOneWidget);
  });

  testWidgets('others never see requests', (tester) async {
    await _pump(tester, const Right([]), requests: const [_tara]);

    expect(find.text(_en.space_malas_heading), findsNothing);
    expect(find.byType(SpaceMalaRequestTile), findsNothing);
    expect(find.text('Test Tara'), findsNothing);
  });
}
