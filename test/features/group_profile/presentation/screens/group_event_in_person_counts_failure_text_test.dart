import 'dart:ui';

import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_profile/presentation/screens/group_event_in_person_counts_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('a reason the app knows has its own message', () {
    expect(
      inPersonCountFailureText(
        l10n,
        const ValidationFailure('IN_PERSON_COUNT_EXISTS'),
      ),
      l10n.group_event_in_person_exists,
    );
    expect(
      inPersonCountFailureText(
        l10n,
        const ValidationFailure('NO_MANUAL_EVENT_ACCUMULATION'),
      ),
      l10n.group_event_in_person_no_accumulation,
    );
  });

  test('any other reason is the app\'s message, not the server\'s', () {
    for (final failure in const <Failure>[
      ValidationFailure('SOME_NEW_CODE'),
      ValidationFailure('Count must be a positive integer'),
      ServerFailure('Failed to save in-person count: 500'),
      UnknownFailure('DioException [bad response]: HTTP 422'),
      ServerFailure(''),
    ]) {
      expect(
        inPersonCountFailureText(l10n, failure),
        l10n.group_event_in_person_save_error,
        reason: failure.message,
      );
    }
  });

  test('no connection says so', () {
    expect(
      inPersonCountFailureText(
        l10n,
        const NetworkFailure('No internet connection'),
      ),
      l10n.error_offline_message,
    );
  });
}
