import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_chat/presentation/widgets/chat_camera_preview_screen.dart';
import 'package:flutter_pecha/features/group_chat/presentation/widgets/chat_media_picker_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

void main() {
  testWidgets('several picked photos are swiped through and all sent', (
    tester,
  ) async {
    final files = [File('/tmp/a.jpg'), File('/tmp/b.jpg'), File('/tmp/c.jpg')];
    List<File>? sent;
    String? caption;

    await tester.pumpWidget(
      _host(
        ChatCameraPreviewScreen(
          files: files,
          isVideo: false,
          fromCamera: false,
          onSend: (f, c) {
            sent = f;
            caption = c;
          },
        ),
      ),
    );
    await tester.pump();

    expect(find.text('1 of 3'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  Lamps  ');
    await tester.tap(find.byType(ChatSendButton));
    await tester.pump();

    expect(sent, files);
    expect(caption, 'Lamps');
  });

  testWidgets('a single photo shows no page count', (tester) async {
    await tester.pumpWidget(
      _host(
        ChatCameraPreviewScreen(
          files: [File('/tmp/a.jpg')],
          isVideo: false,
          onSend: (_, _) {},
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(PageView), findsNothing);
    expect(find.text('1 of 1'), findsNothing);
  });
}
