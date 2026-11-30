import 'package:flutter_pecha/shared/utils/helper_functions.dart';
import 'package:flutter_test/flutter_test.dart';

const _zwsp = '​';

void main() {
  group('withDisplayLineBreakOpportunities', () {
    test('breaks a Tibetan name only after syllable separators', () {
      expect(
        withDisplayLineBreakOpportunities('བཀྲིས་ཚེ་རིང།'),
        'བཀྲིས་$_zwspཚེ་$_zwspརིང།$_zwsp',
      );
    });

    test('keeps Tibetan stacks and vowel signs together', () {
      const name = 'བསྒྲུབས་བརྒྱུད་སྒྲོལ་མ་བསྟན་འཛིན་';
      final result = withDisplayLineBreakOpportunities(name);

      expect(result.replaceAll(_zwsp, ''), name);
      for (final syllable in result.split(_zwsp)) {
        if (syllable.isEmpty) continue;
        expect(syllable.endsWith('་') || syllable.endsWith('།'), isTrue);
      }
    });

    test('still breaks a long Latin username between characters', () {
      expect(
        withDisplayLineBreakOpportunities('averylongusername'),
        'averylongusername'.split('').join(_zwsp),
      );
    });

    test('leaves short or spaced names unchanged', () {
      expect(withDisplayLineBreakOpportunities('ta4tsering'), 'ta4tsering');
      expect(
        withDisplayLineBreakOpportunities('Tenzin Tsering Dhakar'),
        'Tenzin Tsering Dhakar',
      );
    });
  });

  group('withWordBreakOpportunities', () {
    test('does not split emoji', () {
      final result = withWordBreakOpportunities('longusername🙏🏽ok');
      expect(result.split(_zwsp), contains('🙏🏽'));
    });
  });
}
