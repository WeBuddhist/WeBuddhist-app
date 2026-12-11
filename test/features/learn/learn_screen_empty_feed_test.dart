import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/learn/data/datasource/reels_remote_datasource.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reels_providers.dart';
import 'package:flutter_pecha/features/learn/presentation/screens/learn_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A server with no reels yet.
class _EmptyFeed extends ReelsRemoteDatasource {
  _EmptyFeed() : super(dio: Dio());

  @override
  Future<ReelFeedPage> fetchFeed({
    required ReelFeedTab tab,
    String? cursor,
    int limit = 10,
    String? startPostId,
    List<String>? languages,
    String? translationLanguage,
  }) async => const ReelFeedPage(reels: []);

  @override
  Future<void> sendEvents(List<ReelEvent> events) async {}
}

void main() {
  testWidgets(
    'leaving an empty feed throws nothing and stops listening to it',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final remote = _EmptyFeed();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reelViewerSignedInProvider.overrideWithValue(true),
            reelsRemoteDatasourceProvider.overrideWithValue(remote),
            reelFeedProvider.overrideWith(
              (ref, tab) => ReelFeedNotifier(
                tab: tab,
                datasource: remote,
                translationLanguage: () => 'en',
              ),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LearnScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nothing to watch yet'), findsOneWidget);

      // An empty feed never builds its pager. Switching tabs disposes the For
      // you feed: that used to be the pager controller's first use, which read
      // a provider from a disposed widget and threw.
      await tester.tap(find.text('Following'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // The throw also left the dead widget listening to its feed, so every
      // later change to it (a like, a comment count) hit a disposed widget.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(LearnScreen)),
      );
      const reel = Reel(
        id: 'r1',
        type: ReelType.carousel,
        space: ReelSpace(id: 's', name: 'S'),
        caption: '',
        language: 'EN',
        images: [ReelImage(url: 'https://x/1.webp')],
        counts: ReelCounts(),
        viewer: ReelViewer(),
      );
      container
          .read(reelFeedProvider(ReelFeedTab.forYou).notifier)
          .restoreReel(reel, 0);
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
    },
  );
}
