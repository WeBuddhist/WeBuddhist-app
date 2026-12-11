import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reel_events.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_chrome.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_video_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// The player's platform layer, to stand in for it; video_player brings it in.
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

const _hls = 'https://cdn.example/r1/master.m3u8';
const _mp4 = 'https://cdn.example/r1/1080.mp4';

Reel _reel({String? mp4 = _mp4, String caption = ''}) => Reel(
  id: 'r1',
  type: ReelType.video,
  space: const ReelSpace(id: 's', name: 'S'),
  caption: caption,
  language: 'EN',
  video: ReelVideo(
    hlsUrl: _hls,
    mp4Url: mp4,
    duration: const Duration(seconds: 30),
  ),
  counts: const ReelCounts(),
  viewer: const ReelViewer(),
);

/// Players that open at once and play at 7 s; a test fails one by hand.
class _Players extends VideoPlayerPlatform {
  final opened = <String>[];
  final closed = <int>[];
  final seeks = <(int, Duration)>[];
  final _events = <int, StreamController<VideoEvent>>{};

  void fail(int player) => _events[player]!.addError(
    PlatformException(code: 'VideoError', message: 'segment 4 failed'),
  );

  @override
  Future<void> init() async {}

  @override
  Future<int?> create(DataSource dataSource) async {
    final id = opened.length;
    opened.add(dataSource.uri!);
    // onCancel: without one, cancelling completes on a future from outside
    // the test's fake clock, and the player's dispose would never return.
    _events[id] = StreamController<VideoEvent>(onCancel: () async {})..add(
      VideoEvent(
        eventType: VideoEventType.initialized,
        duration: const Duration(seconds: 30),
        size: const Size(1080, 1920),
      ),
    );
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => _events[playerId]!.stream;

  @override
  Future<void> dispose(int playerId) async => closed.add(playerId);

  @override
  Future<void> seekTo(int playerId, Duration position) async =>
      seeks.add((playerId, position));

  @override
  Future<Duration> getPosition(int playerId) async =>
      const Duration(seconds: 7);

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> play(int playerId) async {}

  @override
  Future<void> pause(int playerId) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Widget buildView(int playerId) => const SizedBox.expand();
}

void main() {
  late _Players players;
  late ReelEventsQueue events;

  setUp(() {
    players = _Players();
    VideoPlayerPlatform.instance = players;
    events = ReelEventsQueue((_) async {});
  });

  tearDown(() => events.dispose());

  Future<void> show(
    WidgetTester tester,
    Reel reel, {
    void Function(Reel reel)? onShare,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ReelVideoPage(
              reel: reel,
              active: true,
              visible: true,
              autoAdvance: false,
              handlers: ReelHandlers(
                onToggleLike: (_) {},
                onDoubleTapLike: (_) => false,
                onComments: (_) {},
                onToggleSave: (_) {},
                onShare: onShare ?? (_) {},
                onMore: (_) {},
                onOpenSpace: (_) {},
                onJoin: (_) {},
                onFullTeaching: (_) {},
              ),
              events: events,
              onFinished: () {},
            ),
          ),
        ),
      ),
    );
    // Opens the player, then lets it report a position.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('a stream that fails mid-play goes on with the MP4, in place', (
    tester,
  ) async {
    await show(tester, _reel());
    expect(players.opened, [_hls]);

    players.fail(0);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(players.closed, contains(0));
    expect(players.opened, [_hls, _mp4]);
    expect(players.seeks, contains((1, const Duration(seconds: 7))));

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('with no other source the failed player is dropped', (
    tester,
  ) async {
    await show(tester, _reel(mp4: null));

    players.fail(0);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(players.closed, contains(0));
    expect(players.opened, [_hls]);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('paused, the rail stays usable while the post info steps aside', (
    tester,
  ) async {
    var shares = 0;
    await show(
      tester,
      _reel(caption: 'A short teaching'),
      onShare: (_) => shares++,
    );

    double postInfoOpacity() =>
        tester
            .widget<AnimatedOpacity>(
              find.byKey(const ValueKey('reel-post-info-fade')),
            )
            .opacity;
    expect(postInfoOpacity(), 1);

    // A single tap on the media pauses (after the double-tap window).
    await tester.tapAt(tester.getCenter(find.byType(ReelVideoPage)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 1));
    expect(postInfoOpacity(), 0, reason: 'paused');
    await tester.tap(find.text('Share'));
    expect(shares, 1);

    await tester.pumpWidget(const SizedBox());
  });
}
