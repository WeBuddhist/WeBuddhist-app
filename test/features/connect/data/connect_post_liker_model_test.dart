import 'package:flutter_pecha/features/connect/data/models/connect_post_liker_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads the display name and avatar', () {
    final page =
        ConnectPostLikersPageModel.fromJson({
          'likes': [
            {
              'user_id': 'u1',
              'first_name': 'Pema',
              'last_name': 'Lhamo',
              'display_name': 'pema ✿',
              'avatar_url': 'https://example.com/a.jpg',
              'created_at': '2026-12-01T00:00:00Z',
            },
            {'user_id': 'u2', 'first_name': 'tashi', 'last_name': 'dorje'},
          ],
          'skip': 0,
          'limit': 20,
          'total': 5,
        }).toEntity();

    expect(page.likers.first.user.displayName, 'pema ✿');
    expect(page.likers.first.user.avatarUrl, 'https://example.com/a.jpg');
    expect(page.likers.first.createdAt, DateTime.utc(2026, 12));
    expect(page.likers.last.user.displayName, 'Tashi Dorje');
    expect(page.hasMore, isTrue);
  });

  test('never falls back to the email', () {
    final page =
        ConnectPostLikersPageModel.fromJson({
          'likes': [
            {'user_id': 'u1', 'user_email': 'pema@example.com'},
          ],
        }).toEntity();

    expect(page.likers.single.user.displayName, 'User');
    expect(page.likers.single.user.email, isEmpty);
    expect(page.total, 1);
    expect(page.hasMore, isFalse);
  });
}
