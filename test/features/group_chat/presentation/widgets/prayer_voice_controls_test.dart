import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_chat/data/datasource/speech_to_text_remote_datasource.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/prayer_voice_recorder.dart';
import 'package:flutter_pecha/features/group_chat/presentation/widgets/prayer_voice_controls.dart';
import 'package:flutter_test/flutter_test.dart';

final _en = lookupAppLocalizations(const Locale('en'));

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 400,
  double textScale = 1,
}) {
  return tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: Center(child: SizedBox(width: width, child: child)),
        ),
      ),
    ),
  );
}

PrayerVoiceRecorder _recorder() => PrayerVoiceRecorder(
  datasource: SpeechToTextRemoteDatasource(
    dio: Dio(),
    baseUrl: 'https://stt.example.test',
  ),
);

void main() {
  testWidgets('screen readers can press the mic', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await _pump(
      tester,
      PrayerMicButton(onPressed: () => taps++, tooltip: 'Speak'),
    );

    tester.semantics.tap(find.semantics.byLabel('Speak'));
    expect(taps, 1);
    handle.dispose();
  });

  testWidgets('screen readers can discard and finish a recording', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final recorder = _recorder();
    addTearDown(recorder.dispose);
    var cancelled = 0;
    var done = 0;
    await _pump(
      tester,
      PrayerVoiceRecordingBar(
        recorder: recorder,
        isDark: false,
        onCancel: () => cancelled++,
        onDone: () => done++,
      ),
    );

    tester.semantics.tap(find.semantics.byLabel(_en.event_prayer_voice_cancel));
    tester.semantics.tap(find.semantics.byLabel(_en.event_prayer_voice_done));
    expect((cancelled, done), (1, 1));
    handle.dispose();
  });

  testWidgets('the recording bar fits a narrow row with large text', (
    tester,
  ) async {
    final recorder = _recorder();
    addTearDown(recorder.dispose);
    await _pump(
      tester,
      PrayerVoiceRecordingBar(
        recorder: recorder,
        isDark: false,
        onCancel: () {},
        onDone: () {},
      ),
      width: 200,
      textScale: 3,
    );

    expect(tester.takeException(), isNull);
    final bar = tester.getRect(find.byType(PrayerVoiceRecordingBar));
    final done = tester.getRect(find.byTooltip(_en.event_prayer_voice_done));
    expect(done.right, lessThanOrEqualTo(bar.right));
  });

  testWidgets('the transcribing note fits a narrow row with large text', (
    tester,
  ) async {
    await _pump(
      tester,
      const PrayerVoiceTranscribing(isDark: false),
      width: 120,
      textScale: 3,
    );

    expect(tester.takeException(), isNull);
  });
}
