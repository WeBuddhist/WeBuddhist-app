import 'package:flutter_pecha/features/group_profile/domain/entities/group_post_permission.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_post_providers.dart';
import 'package:flutter_pecha/features/space_practices/presentation/providers/space_practices_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// (can create, can edit accumulators) for a viewer, once the rights load.
Future<(bool, bool)> _rights({
  String? role,
  bool canCreateContent = false,
  bool isSuperAdmin = false,
}) async {
  final container = ProviderContainer(
    overrides: [
      groupMyPermissionProvider.overrideWith(
        () => GroupMyPermissionNotifier(
          (ref, groupId, bind) => GroupPostPermission(
            groupId: groupId,
            role: role,
            canCreateContent: canCreateContent,
            isSuperAdmin: isSuperAdmin,
          ),
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  final create = container.listen(
    canManageSpacePracticesProvider('s1'),
    (_, _) {},
  );
  final edit = container.listen(
    canEditSpaceAccumulatorsProvider('s1'),
    (_, _) {},
  );
  await container.read(groupMyPermissionProvider('s1').future);
  return (create.read(), edit.read());
}

void main() {
  // The backend lets OWNER, ADMIN and AUTHOR create an accumulator, but only
  // OWNER and ADMIN (or a super admin) edit or delete one.
  test('owners and admins create and edit accumulators', () async {
    expect(await _rights(role: 'OWNER', canCreateContent: true), (true, true));
    expect(await _rights(role: 'admin', canCreateContent: true), (true, true));
  });

  test('authors create but do not edit or delete accumulators', () async {
    expect(await _rights(role: 'AUTHOR', canCreateContent: true), (
      true,
      false,
    ));
  });

  test('a super admin edits any space\'s accumulators', () async {
    expect(await _rights(isSuperAdmin: true).then((r) => r.$2), isTrue);
  });

  test('members and viewers do neither', () async {
    expect(await _rights(role: 'MEMBER'), (false, false));
    expect(await _rights(role: 'VIEWER'), (false, false));
    expect(await _rights(), (false, false));
  });
}
