import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// Languages whose plural rules put 0 in the `one` category. gen-l10n turns
/// `=1 {…}` into that category too, so a `=1` or `one` branch that spells the
/// number out ("1 comment") is what these languages show for a count of 0.
const _zeroIsOne = ['hi', 'si'];

/// The text of each `=1` and `one` branch in [message], without the
/// placeholders inside it: "1 person from {count}" gives "1 person from ".
Iterable<String> _oneBranches(String message) sync* {
  for (final branch in RegExp(r'(=1|\bone)\s*\{').allMatches(message)) {
    final text = StringBuffer();
    var depth = 1;
    for (var i = branch.end; i < message.length && depth > 0; i++) {
      final char = message[i];
      if (char == '{') {
        depth++;
      } else if (char == '}') {
        depth--;
      } else if (depth == 1) {
        text.write(char);
      }
    }
    yield text.toString();
  }
}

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
        if (_oneBranches(value).any((text) => text.contains(RegExp(r'\d')))) {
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
