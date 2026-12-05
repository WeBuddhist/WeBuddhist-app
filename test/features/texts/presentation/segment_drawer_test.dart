import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/utils/local_storage_service.dart';
import 'package:flutter_pecha/features/texts/data/models/segment_detail_with_text.dart';
import 'package:flutter_pecha/features/texts/presentation/providers/use_case_providers.dart';
import 'package:flutter_pecha/features/texts/presentation/segment_html_widget.dart';
import 'package:flutter_pecha/features/texts/presentation/widgets/segment_drawer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../reader/fakes/fake_local_storage.dart';

/// All text drawn on screen, joined.
String _drawnText(WidgetTester tester) => tester
    .widgetList<RichText>(find.byType(RichText))
    .map((widget) => widget.text.toPlainText())
    .join('\n');

const _segment = SegmentDetailWithText(
  id: 'seg-1',
  content: 'First line<br>Second line <span class="yigchung">small note</span>',
  textTitle: 'A text',
);

Future<void> _pumpDrawer(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localStorageServiceProvider.overrideWithValue(FakeLocalStorage()),
        segmentDetailProvider('seg-1').overrideWith((ref) async => _segment),
      ],
      child: const MaterialApp(
        home: Scaffold(body: SegmentDrawer(segmentId: 'seg-1')),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The drawn text widget holding [text].
RichText _richTextWith(WidgetTester tester, String text) => tester
    .widgetList<RichText>(find.byType(RichText))
    .firstWhere((widget) => widget.text.toPlainText().contains(text));

void main() {
  testWidgets('draws segment HTML instead of showing its tags', (tester) async {
    await _pumpDrawer(tester);

    expect(find.byType(SegmentHtmlWidget), findsOneWidget);
    final text = _drawnText(tester);
    expect(text, contains('First line'));
    expect(text, contains('small note'));
    expect(text, isNot(contains('<br>')));
    expect(text, isNot(contains('<span')));
  });

  testWidgets('keeps the passage selectable', (tester) async {
    await _pumpDrawer(tester);

    final passage = find.byWidget(_richTextWith(tester, 'First line'));
    expect(
      find.ancestor(of: passage, matching: find.byType(SelectionArea)),
      findsOneWidget,
    );
    // Registered with the selection area, so it can be selected and copied.
    expect(_richTextWith(tester, 'First line').selectionRegistrar, isNotNull);
  });
}
