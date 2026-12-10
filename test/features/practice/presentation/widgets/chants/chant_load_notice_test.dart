import 'dart:ui';

import 'package:flutter_pecha/core/error/load_error_kind.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_load_notice.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('chantLoadErrorText', () {
    test('a server error is the chants\' own "can\'t load right now"', () {
      for (final kind in [LoadErrorKind.server, null]) {
        expect(chantLoadErrorText(l10n, kind), (
          l10n.error_server_title,
          l10n.chants_error_server_message,
        ));
      }
    });

    test('only a failed connection says to check the connection', () {
      expect(chantLoadErrorText(l10n, LoadErrorKind.connection), (
        l10n.error_offline_title,
        l10n.unableToLoad,
      ));
      for (final kind in LoadErrorKind.values) {
        if (kind == LoadErrorKind.connection) continue;
        expect(
          chantLoadErrorText(l10n, kind).$2.toLowerCase(),
          isNot(contains('connection')),
          reason: '$kind',
        );
      }
    });

    test('nothing there keeps the screen\'s plain heading', () {
      expect(chantLoadErrorText(l10n, LoadErrorKind.missing), (
        null,
        l10n.noContentAvailable,
      ));
    });
  });
}
