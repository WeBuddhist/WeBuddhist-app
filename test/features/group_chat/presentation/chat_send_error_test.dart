import 'dart:ui';

import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_chat/chat_moderation.dart';
import 'package:flutter_pecha/features/group_chat/presentation/chat_send_error.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('chatSendErrorKind', () {
    test('maps AuthorizationFailure to notAMember', () {
      expect(
        chatSendErrorKind(
          const AuthorizationFailure('sendGroupMessage: Forbidden'),
        ),
        ChatSendErrorKind.notAMember,
      );
    });

    test('maps AuthorizationException to notAMember', () {
      expect(
        chatSendErrorKind(const AuthorizationException('Forbidden')),
        ChatSendErrorKind.notAMember,
      );
    });

    test('maps INAPPROPRIATE_LANGUAGE before generic failures', () {
      expect(
        chatSendErrorKind(
          const ValidationFailure(
            'blocked',
            code: ChatModeration.inappropriateLanguage,
          ),
        ),
        ChatSendErrorKind.inappropriate,
      );
    });

    test('maps EVENT_ENDED to eventEnded', () {
      expect(
        chatSendErrorKind(
          const ValidationFailure(
            'Event has ended',
            code: ChatModeration.eventEnded,
          ),
        ),
        ChatSendErrorKind.eventEnded,
      );
    });

    test('other failures stay generic', () {
      expect(
        chatSendErrorKind(const ValidationFailure('bad request')),
        ChatSendErrorKind.generic,
      );
    });
  });

  group('chatSendErrorMessage', () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    test('a known refusal keeps its own message', () {
      expect(
        chatSendErrorMessage(
          l10n,
          const AuthorizationFailure('sendGroupMessage: Forbidden'),
        ),
        l10n.group_chat_not_a_member,
      );
    });

    test('any other failure is the app\'s text by cause, never its own', () {
      expect(
        chatSendErrorMessage(
          l10n,
          const ServerFailure('sendGroupMessage: Server error (500)'),
        ),
        l10n.error_server_message,
      );
      expect(
        chatSendErrorMessage(
          l10n,
          const NetworkFailure('sendGroupMessage: No internet connection'),
        ),
        l10n.error_offline_message,
      );
      expect(
        chatSendErrorMessage(l10n, const ValidationFailure('bad request')),
        l10n.something_went_wrong,
      );
      expect(
        chatSendErrorMessage(
          l10n,
          Exception('DioException [bad response]: HTTP 422'),
        ),
        l10n.error_server_message,
      );
    });
  });
}
