import 'dart:ui';

import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/practice/data/datasource/routine_remote_datasource.dart';
import 'package:flutter_pecha/features/practice/data/repositories/routine_repository.dart';
import 'package:flutter_pecha/features/practice/presentation/screens/edit_routine_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  /// From what the datasource threw to what the person reads.
  String shown(Object thrown) =>
      routineErrorText(l10n, routineFailureOf(thrown));

  test('a time another block already has says to choose another', () {
    expect(
      shown(
        const RoutineTimeConflictException(
          'Time block with this time already exists',
        ),
      ),
      l10n.routine_time_conflict,
    );
  });

  test('a routine that already exists says so', () {
    expect(
      shown(
        const RoutineAlreadyExistsException(
          'Routine already exists for this user',
        ),
      ),
      l10n.routine_already_exists,
    );
  });

  test('an item that is gone says to edit the routine', () {
    expect(
      shown(const RoutineNotFoundException('Routine or time block not found')),
      l10n.notFound,
    );
  });

  test('any other failure reads by its cause, never as it came', () {
    expect(
      shown(const RoutineValidationException('time must be HH:MM')),
      l10n.something_went_wrong,
    );
    expect(
      shown(const RoutineApiException('Failed to update routine', 500)),
      l10n.error_server_message,
    );
    expect(
      shown(const NetworkException('No internet connection')),
      l10n.error_offline_message,
    );
    expect(
      routineErrorText(l10n, StateError('block was removed')),
      l10n.error_server_message,
    );
  });
}
