import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_pecha/features/auth/data/session/firebase_sign_in.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';

class _User extends Fake implements User {
  _User(this.token);

  final String token;

  @override
  String? get displayName => null;

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async => token;
}

class _UserCredential extends Fake implements UserCredential {
  _UserCredential(this.user);

  @override
  final User? user;
}

/// Firebase Auth whose phone verification the test drives by hand.
class _Auth extends Fake implements FirebaseAuth {
  late PhoneVerificationCompleted verificationCompleted;
  late PhoneCodeSent codeSent;

  /// Each sign-in takes the next: a token, or a completer holding it open.
  final List<Object> signIns = [];
  final List<AuthCredential> credentials = [];

  @override
  Future<void> verifyPhoneNumber({
    String? phoneNumber,
    PhoneMultiFactorInfo? multiFactorInfo,
    required PhoneVerificationCompleted verificationCompleted,
    required PhoneVerificationFailed verificationFailed,
    required PhoneCodeSent codeSent,
    required PhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
    String? autoRetrievedSmsCodeForTesting,
    Duration timeout = const Duration(seconds: 30),
    int? forceResendingToken,
    MultiFactorSession? multiFactorSession,
  }) async {
    this.verificationCompleted = verificationCompleted;
    this.codeSent = codeSent;
    codeSent('v-1', 7);
  }

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    credentials.add(credential);
    final next = signIns.removeAt(0);
    if (next is Completer<String>) {
      return _UserCredential(_User(await next.future));
    }
    if (next is String) return _UserCredential(_User(next));
    throw next;
  }

  @override
  Future<void> signOut() async {}
}

class _Google extends Fake implements GoogleSignIn {
  /// Each authenticate call throws the next.
  final List<GoogleSignInException> failures = [];
  int authenticates = 0;

  @override
  Future<void> initialize({
    String? clientId,
    String? serverClientId,
    String? nonce,
    String? hostedDomain,
  }) async {}

  @override
  Future<GoogleSignInAccount> authenticate({
    List<String> scopeHint = const <String>[],
  }) async {
    authenticates++;
    throw failures.removeAt(0);
  }

  @override
  Future<void> signOut() async {}
}

GoogleSignInException _googleError(
  GoogleSignInExceptionCode code, [
  String? description,
]) => GoogleSignInException(code: code, description: description);

void main() {
  group('splitDisplayName', () {
    test('splits at the first space', () {
      expect(splitDisplayName('Tenzin Dolma'), (
        first: 'Tenzin',
        last: 'Dolma',
      ));
      expect(splitDisplayName('Tenzin Dolma Lhamo'), (
        first: 'Tenzin',
        last: 'Dolma Lhamo',
      ));
    });

    test('a single name has no last name', () {
      expect(splitDisplayName('Tenzin'), (first: 'Tenzin', last: null));
    });

    test('ignores surrounding and repeated whitespace', () {
      expect(splitDisplayName('  Tenzin   Dolma  '), (
        first: 'Tenzin',
        last: 'Dolma',
      ));
    });

    test('nothing in, nothing out', () {
      expect(splitDisplayName(null), (first: null, last: null));
      expect(splitDisplayName('   '), (first: null, last: null));
    });
  });

  test('a cancelled sign-in is told apart from a failed one', () {
    expect(
      const FirebaseSignInException(
        FirebaseSignInException.cancelled,
      ).isCancelled,
      isTrue,
    );
    expect(
      const FirebaseSignInException('invalid-verification-code').isCancelled,
      isFalse,
    );
  });

  group('an SMS code Android reads while it is typed in', () {
    late _Auth auth;
    late FirebaseSignInImpl signIn;

    setUp(() {
      auth = _Auth();
      signIn = FirebaseSignInImpl(auth: auth, googleSignIn: _Google());
    });

    test('is used once: the typed code joins the automatic sign-in', () async {
      final held = Completer<String>();
      auth.signIns.add(held);
      final start =
          await signIn.verifyPhoneNumber('+919876543210')
              as PhoneVerificationCodeSent;

      // Android read the SMS; its sign-in is on the wire.
      auth.verificationCompleted(
        PhoneAuthProvider.credential(verificationId: 'v-1', smsCode: '123456'),
      );
      // The keyboard filled the same code in.
      final typed = signIn.signInWithSmsCode(
        verificationId: 'v-1',
        smsCode: '123456',
      );
      held.complete('firebase-phone');

      expect((await typed).idToken, 'firebase-phone');
      expect((await start.autoVerified)?.idToken, 'firebase-phone');
      expect(auth.credentials, hasLength(1));
    });

    test('a mistyped code is forgotten, so the right one is tried', () async {
      auth.signIns.addAll([
        FirebaseAuthException(code: 'invalid-verification-code'),
        'firebase-phone',
      ]);
      await signIn.verifyPhoneNumber('+919876543210');

      await expectLater(
        signIn.signInWithSmsCode(verificationId: 'v-1', smsCode: '000000'),
        throwsA(
          isA<FirebaseSignInException>().having(
            (e) => e.code,
            'code',
            'invalid-verification-code',
          ),
        ),
      );
      final proof = await signIn.signInWithSmsCode(
        verificationId: 'v-1',
        smsCode: '123456',
      );

      expect(proof.idToken, 'firebase-phone');
      expect(auth.credentials, hasLength(2));
    });
  });

  group('Google on Android', () {
    test(
      'a failure the next try usually gets past is tried once more',
      () async {
        final google =
            _Google()
              ..failures.addAll([
                _googleError(GoogleSignInExceptionCode.unknownError, 'boom'),
                _googleError(GoogleSignInExceptionCode.canceled),
              ]);
        final signIn = FirebaseSignInImpl(auth: _Auth(), googleSignIn: google);

        await expectLater(
          signIn.signInWithGoogle(),
          throwsA(
            isA<FirebaseSignInException>().having(
              (e) => e.isCancelled,
              'isCancelled',
              isTrue,
            ),
          ),
        );
        expect(google.authenticates, 2);
      },
    );

    test('a reauth failure that happens again is an error, not a cancel',
        () async {
      final reauth = _googleError(
        GoogleSignInExceptionCode.canceled,
        '[16] Account reauth failed.',
      );
      final google = _Google()..failures.addAll([reauth, reauth]);
      final signIn = FirebaseSignInImpl(auth: _Auth(), googleSignIn: google);

      await expectLater(
        signIn.signInWithGoogle(),
        throwsA(
          isA<FirebaseSignInException>()
              .having((e) => e.code, 'code', 'google-reauth-failed')
              .having((e) => e.message, 'message', contains('[16]')),
        ),
      );
      expect(google.authenticates, 2);
    });

    test('a real cancel is not asked again', () async {
      final google =
          _Google()
            ..failures.add(_googleError(GoogleSignInExceptionCode.canceled));
      final signIn = FirebaseSignInImpl(auth: _Auth(), googleSignIn: google);

      await expectLater(
        signIn.signInWithGoogle(),
        throwsA(isA<FirebaseSignInException>()),
      );
      expect(google.authenticates, 1);
    });

    test('which failures are retried', () {
      bool retried(GoogleSignInException e, [TargetPlatform? platform]) =>
          isRetryableGoogleFailure(e, platform ?? TargetPlatform.android);

      expect(
        retried(_googleError(GoogleSignInExceptionCode.interrupted)),
        isTrue,
      );
      expect(
        retried(_googleError(GoogleSignInExceptionCode.unknownError)),
        isTrue,
      );
      expect(
        retried(
          _googleError(
            GoogleSignInExceptionCode.canceled,
            '[16] Account reauth failed.',
          ),
        ),
        isTrue,
      );
      expect(
        retried(_googleError(GoogleSignInExceptionCode.canceled)),
        isFalse,
      );
      expect(
        retried(
          _googleError(GoogleSignInExceptionCode.clientConfigurationError),
        ),
        isFalse,
      );
      expect(
        retried(
          _googleError(GoogleSignInExceptionCode.unknownError),
          TargetPlatform.iOS,
        ),
        isFalse,
      );
    });
  });
}
