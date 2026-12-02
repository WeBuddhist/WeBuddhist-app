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

void main() {
  testWidgets('draws segment HTML instead of showing its tags', (
    tester,
  ) async {
    const segment = SegmentDetailWithText(
      id: 'seg-1',
      content:
          'First line<br>Second line <span class="yigchung">small note</span>',
      textTitle: 'A text',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStorageServiceProvider.overrideWithValue(FakeLocalStorage()),
          segmentDetailProvider('seg-1').overrideWith((ref) async => segment),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SegmentDrawer(segmentId: 'seg-1')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SegmentHtmlWidget), findsOneWidget);
    final text = _drawnText(tester);
    expect(text, contains('First line'));
    expect(text, contains('small note'));
    expect(text, isNot(contains('<br>')));
    expect(text, isNot(contains('<span')));
  });
}
