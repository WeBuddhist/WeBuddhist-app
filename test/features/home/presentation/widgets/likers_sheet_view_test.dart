import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/home/presentation/widgets/likers_sheet_view.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pages of 20; calls past the last page or while loading do nothing.
class _Pager extends StatefulWidget {
  const _Pager({super.key, required this.total, this.failAt});

  final int total;

  /// The request made with this many rows loaded fails.
  final int? failAt;

  @override
  State<_Pager> createState() => _PagerState();
}

class _PagerState extends State<_Pager> {
  int loaded = 20;
  int requests = 0;
  bool loading = false;
  String? error;

  Future<void> loadMore() async {
    if (loading || loaded >= widget.total) return;
    requests++;
    setState(() {
      loading = true;
      error = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (!mounted) return;
    setState(() {
      loading = false;
      if (loaded == widget.failAt) {
        error = 'failed';
      } else {
        loaded = (loaded + 20).clamp(0, widget.total);
      }
    });
  }

  @override
  Widget build(BuildContext context) => LikersSheetView(
    title: 'Likes',
    likers: [for (var i = 0; i < loaded; i++) (name: 'P$i', avatarUrl: null)],
    isLoading: loading,
    error: error,
    onLoadMore: loadMore,
  );
}

void main() {
  final key = GlobalKey<_PagerState>();

  Future<void> pump(
    WidgetTester tester, {
    required Size size,
    required int total,
    int? failAt,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: _Pager(key: key, total: total, failAt: failAt)),
      ),
    );
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  const tall = Size(1000, 4000);
  const phone = Size(400, 800);

  testWidgets('a tall screen loads every page without scrolling', (
    tester,
  ) async {
    await pump(tester, size: tall, total: 45);
    await settle(tester);
    expect(key.currentState!.loaded, 45);
    expect(key.currentState!.requests, 2);
  });

  testWidgets('a list that overflows waits for a scroll', (tester) async {
    await pump(tester, size: phone, total: 45);
    await settle(tester);
    expect(key.currentState!.requests, 0);

    // The first drag only makes the sheet taller.
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await settle(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await settle(tester);
    expect(key.currentState!.loaded, greaterThan(20));
  });

  testWidgets('a failed page is not retried on a tall screen', (tester) async {
    await pump(tester, size: tall, total: 45, failAt: 20);
    await settle(tester);
    expect(key.currentState!.requests, 1);
  });

  testWidgets('after an error only "Try again" loads', (tester) async {
    await pump(tester, size: phone, total: 45, failAt: 20);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await settle(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await settle(tester);
    expect(key.currentState!.requests, 1);

    await tester.drag(find.byType(ListView), const Offset(0, 60));
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await settle(tester);
    expect(key.currentState!.requests, 1);

    await tester.tap(find.byType(TextButton));
    await settle(tester);
    expect(key.currentState!.requests, 2);
  });
}
