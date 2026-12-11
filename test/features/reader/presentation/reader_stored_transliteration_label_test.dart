import 'package:flutter/widgets.dart';
import 'package:flutter_pecha/features/reader/domain/transliteration/stored_transliteration.dart';
import 'package:flutter_pecha/features/reader/presentation/utils/reader_stored_transliteration_label.dart';
import 'package:flutter_test/flutter_test.dart';

StoredTransliteration _stored(
  String id,
  String audience,
  String script, {
  String? source = 'https://kagyumonlam.org',
}) => StoredTransliteration(
  editionId: id,
  script: script,
  audience: audience,
  source: source,
  stale: false,
);

void main() {
  Future<List<String>> labels(
    WidgetTester tester,
    List<StoredTransliteration> options,
  ) async {
    late List<String> names;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          names = [
            for (final option in options)
              storedTransliterationLabel(context, option, options),
          ];
          return const SizedBox.shrink();
        },
      ),
    );
    return names;
  }

  testWidgets('each is named by the language it is written for', (
    tester,
  ) async {
    final names = await labels(tester, [
      _stored('a', 'en', 'Latn'),
      _stored('b', 'fr', 'Latn'),
      _stored('c', 'zh', 'Hant'),
    ]);
    expect(names, ['English', 'Français', '中文']);
  });

  testWidgets('two for the same readers are told apart by script', (
    tester,
  ) async {
    final names = await labels(tester, [
      _stored('a', 'zh', 'Hant'),
      _stored('b', 'zh', 'Latn'),
      _stored('c', 'en', 'Latn'),
    ]);
    expect(names, ['中文 · 繁體', '中文 · Roman', 'English']);
  });

  testWidgets('two in the same script are told apart by source', (
    tester,
  ) async {
    final names = await labels(tester, [
      _stored('a', 'en', 'Latn'),
      _stored('b', 'en', 'Latn', source: 'https://www.rigpa.org/prayers'),
    ]);
    expect(names, ['English · kagyumonlam.org', 'English · rigpa.org']);
  });

  testWidgets('one that names no readers goes by its script', (tester) async {
    final names = await labels(tester, [_stored('a', '', 'Hant')]);
    expect(names, ['中文']);
  });
}
