import 'package:flutter_pecha/features/auth/domain/entities/user.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post_comment.dart';
import 'package:flutter_pecha/features/learn/presentation/utils/reel_comment_author.dart';
import 'package:flutter_test/flutter_test.dart';

ConnectPostComment _comment({
  String email = '',
  String? first,
  String? last,
  String? displayName,
}) => ConnectPostComment(
  id: 'c',
  postId: 'p',
  text: 't',
  user: ConnectPostCommentUser(
    email: email,
    firstName: first,
    lastName: last,
    userDisplayName: displayName,
  ),
);

void main() {
  group('isReelCommentMine', () {
    test('a viewer with an email is matched by it, whatever the case', () {
      const viewer = User(email: ' Tara@Example.com ', firstName: 'Tara');
      expect(
        isReelCommentMine(_comment(email: 'tara@example.com'), viewer),
        isTrue,
      );
      expect(
        isReelCommentMine(_comment(email: 'other@example.com'), viewer),
        isFalse,
      );
    });

    test('a viewer with an email is never matched by name', () {
      const viewer = User(email: 'tara@example.com', firstName: 'Tara');
      expect(isReelCommentMine(_comment(first: 'Tara'), viewer), isFalse);
    });

    test('a viewer without an email is matched by first and last name', () {
      const viewer = User(firstName: ' Tara ', lastName: 'Devi');
      expect(
        isReelCommentMine(_comment(first: 'Tara', last: ' Devi'), viewer),
        isTrue,
      );
      expect(
        isReelCommentMine(_comment(first: 'Tara', last: 'Lama'), viewer),
        isFalse,
      );
    });

    test('a missing last name counts as empty on both sides', () {
      const viewer = User(firstName: 'Tara');
      expect(
        isReelCommentMine(_comment(first: 'Tara', last: ''), viewer),
        isTrue,
      );
      expect(
        isReelCommentMine(_comment(first: 'Tara', last: 'Devi'), viewer),
        isFalse,
      );
    });

    test('a comment that has an email is not a no-email viewer\'s', () {
      const viewer = User(firstName: 'Tara', lastName: 'Devi');
      expect(
        isReelCommentMine(
          _comment(email: 'tara@example.com', first: 'Tara', last: 'Devi'),
          viewer,
        ),
        isFalse,
      );
    });

    test('a viewer with no email and no name owns nothing', () {
      expect(isReelCommentMine(_comment(), const User()), isFalse);
      expect(
        isReelCommentMine(_comment(first: ' '), const User(firstName: '')),
        isFalse,
      );
    });

    test('nobody signed in owns nothing', () {
      expect(isReelCommentMine(_comment(first: 'Tara'), null), isFalse);
    });
  });

  group('reelCommentAuthorName', () {
    test('shows the name the commenter has', () {
      expect(
        reelCommentAuthorName(
          _comment(email: 'x@example.com', displayName: 'Tara D').user,
          fallback: 'Member',
        ),
        'Tara D',
      );
    });

    test('never falls back to the email', () {
      expect(
        reelCommentAuthorName(
          _comment(email: 'tara.devi@example.com').user,
          fallback: 'Member',
        ),
        'Member',
      );
    });
  });
}
