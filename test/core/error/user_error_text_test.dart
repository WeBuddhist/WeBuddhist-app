import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/error/load_error_kind.dart';
import 'package:flutter_pecha/core/error/user_error_text.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// A failed request as the error interceptor hands it on: the typed
/// exception inside a [DioException] whose text is the technical one.
DioException _dio(int status, [Object? error]) {
  final request = RequestOptions(path: '/v2/texts');
  return DioException(
    requestOptions: request,
    type: DioExceptionType.badResponse,
    error: error,
    message: 'HTTP $status: Server error',
    response: Response(requestOptions: request, statusCode: status),
  );
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  final offline = <Object>[
    const NetworkFailure('No internet connection'),
    const NetworkException('No internet connection'),
    const SocketException('Failed host lookup'),
    TimeoutException('slow'),
    DioException(
      requestOptions: RequestOptions(path: '/v2/texts'),
      type: DioExceptionType.connectionTimeout,
    ),
  ];

  /// Failures that are not the connection's fault and have no message of
  /// their own.
  final ourSide = <Object?>[
    _dio(422, const ServerException('HTTP 422: Server error')),
    _dio(422),
    _dio(500, const ServerException('Server error (500)')),
    const ServerFailure('getPlans: Server error (500)'),
    const UnknownFailure('getPlans: Exception: Failed to load plans'),
    Exception('Failed to load segment: HTTP 422: Server error'),
    StateError('LIBRARY_CHANTS_TAG_ID is not configured'),
    'Failed to load chants: HTTP 422: Server error',
    null,
  ];

  group('a failed load', () {
    test('only a failed connection says to check the connection', () {
      for (final error in offline) {
        expect(loadErrorText(l10n, error), l10n.unableToLoad, reason: '$error');
      }
      for (final error in ourSide) {
        expect(
          loadErrorText(l10n, error),
          l10n.error_server_message,
          reason: '$error',
        );
      }
    });

    test('each other cause has its own message', () {
      expect(
        loadErrorText(l10n, _dio(404, const NotFoundException('gone'))),
        l10n.noContentAvailable,
      );
      // A refused session or key: the service's fault, not "sign in again".
      expect(
        loadErrorText(l10n, const AuthenticationFailure('Unauthorized')),
        l10n.error_server_message,
      );
      expect(loadErrorText(l10n, _dio(401)), l10n.error_server_message);
      expect(
        loadErrorText(l10n, _dio(403, const AuthorizationException('no'))),
        l10n.error_no_permission,
      );
      expect(loadErrorText(l10n, _dio(429)), l10n.error_too_many_requests);
    });

    test('the heading names the cause too', () {
      expect(
        loadErrorKindTitle(l10n, LoadErrorKind.connection),
        l10n.error_offline_title,
      );
      expect(
        loadErrorKindTitle(l10n, LoadErrorKind.server),
        l10n.error_server_title,
      );
      expect(loadErrorKindTitle(l10n, LoadErrorKind.missing), isNull);
    });
  });

  group('a failed action', () {
    test('only a failed connection says to check the internet', () {
      for (final error in offline) {
        expect(
          actionErrorText(l10n, error),
          l10n.error_offline_message,
          reason: '$error',
        );
      }
      for (final error in ourSide) {
        expect(
          actionErrorText(l10n, error),
          l10n.error_server_message,
          reason: '$error',
        );
      }
    });

    test('each other cause has its own message', () {
      expect(
        actionErrorText(l10n, const NotFoundFailure('gone')),
        l10n.error_server_message,
      );
      expect(
        actionErrorText(l10n, const AuthenticationFailure('Unauthorized')),
        l10n.error_server_message,
      );
      expect(
        actionErrorText(l10n, const AuthorizationFailure('Forbidden')),
        l10n.error_no_permission,
      );
      expect(
        actionErrorText(l10n, const RateLimitFailure('Slow down')),
        l10n.error_too_many_requests,
      );
    });

    test('a refusal with no message of its own is a plain "went wrong"', () {
      expect(
        actionErrorText(
          l10n,
          const ValidationFailure('SOME_NEW_CODE', code: 'SOME_NEW_CODE'),
        ),
        l10n.something_went_wrong,
      );
      expect(
        actionErrorText(
          l10n,
          _dio(400, const ValidationException('End must be after start')),
        ),
        l10n.something_went_wrong,
      );
    });
  });

  group('a failed action the screen has its own message for', () {
    const own = "Couldn't enrol. Please try again.";

    test('its own message, unless the person can act on the cause', () {
      for (final error in ourSide) {
        expect(actionErrorTextOr(l10n, error, own), own, reason: '$error');
      }
      expect(
        actionErrorTextOr(l10n, const ValidationFailure('ALREADY'), own),
        own,
      );
      expect(
        actionErrorTextOr(l10n, const AuthenticationFailure('401'), own),
        own,
      );
      for (final error in offline) {
        expect(
          actionErrorTextOr(l10n, error, own),
          l10n.error_offline_message,
          reason: '$error',
        );
      }
      expect(
        actionErrorTextOr(l10n, const AuthorizationFailure('Forbidden'), own),
        l10n.error_no_permission,
      );
      expect(
        actionErrorTextOr(l10n, const RateLimitFailure('Slow down'), own),
        l10n.error_too_many_requests,
      );
    });
  });

  test('nothing from the error itself is ever shown', () {
    final all = [
      ...offline,
      ...ourSide,
      _dio(400, const ValidationException('End must be after start')),
      const ValidationFailure('IN_PERSON_COUNT_EXISTS'),
    ];
    for (final error in all) {
      for (final text in [
        loadErrorText(l10n, error),
        actionErrorText(l10n, error),
      ]) {
        for (final leak in [
          'HTTP',
          '422',
          '500',
          'Exception',
          'getPlans',
          'Failed to',
          'LIBRARY',
          'IN_PERSON',
          'End must',
        ]) {
          expect(text, isNot(contains(leak)), reason: '$error');
        }
      }
    }
  });
}
