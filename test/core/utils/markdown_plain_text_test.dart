import 'package:flutter_pecha/core/utils/markdown_plain_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('markdownToPlainText', () {
    test('drops emphasis and heading marks', () {
      expect(
        markdownToPlainText('# Puja\n\n**Morning** _prayers_ ~~today~~'),
        'Puja Morning prayers today',
      );
    });

    test('keeps a link label and drops its address', () {
      expect(
        markdownToPlainText('[Join us](https://example.com) at the hall'),
        'Join us at the hall',
      );
    });

    test('drops images and inline HTML tags, keeps their words', () {
      expect(
        markdownToPlainText(
          '![cover](https://example.com/a.png)Recite <small>three times</small>',
        ),
        'Recite three times',
      );
    });

    test('keeps list items and paragraphs apart on one line', () {
      expect(
        markdownToPlainText('Bring:\n\n- a mala\n- a cushion\n\nThanks'),
        'Bring: a mala a cushion Thanks',
      );
    });

    test('decodes entities and leaves plain text alone', () {
      expect(markdownToPlainText('Tea &amp; prayers'), 'Tea & prayers');
      expect(markdownToPlainText('Just words'), 'Just words');
      expect(markdownToPlainText('   '), isEmpty);
    });
  });
}
