import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// Languages whose plural rules put 0 in the `one` category. gen-l10n turns
/// `=1 {…}` into that category too, so a `=1` or `one` branch that spells the
/// number out ("1 comment") is what these languages show for a count of 0.
const _zeroIsOne = ['hi', 'si'];

void main() {
  for (final language in _zeroIsOne) {
    test('$language: no plural spells out "1" where 0 also lands', () {
      final arb =
          jsonDecode(File('lib/core/l10n/app_$language.arb').readAsStringSync())
              as Map<String, dynamic>;
      final spelledOut = <String>[];
      arb.forEach((key, value) {
        if (key.startsWith('@') || value is! String) return;
        if (!value.contains('plural')) return;
        // An explicit zero case is used for 0 before the category is.
        if (RegExp(r'(=0|\bzero)\s*\{').hasMatch(value)) return;
        final one = RegExp(r'(=1|\bone)\s*\{([^{}]*)\}');
        if (one.allMatches(value).any((m) => m[2]!.contains(RegExp(r'\d')))) {
          spelledOut.add(key);
        }
      });
      expect(
        spelledOut,
        isEmpty,
        reason:
            'Use the count placeholder, not a literal number, in the =1/one '
            'branch of these keys (in Tolgee too, or the next sync puts it '
            'back): a count of 0 shows that branch in $language.',
      );
    });

    test('$language: a count of 0 reads as 0', () {
      final l10n = lookupAppLocalizations(Locale(language));
      expect(l10n.connect_post_comments_count(0), contains('0'));
      expect(l10n.connect_post_comments_count(0), isNot(contains('1')));
      expect(l10n.home_practices_sessions(0), contains('0'));
      expect(l10n.days_count(1), contains('1'));
    });
  }
}
