import 'package:flutter_pecha/features/connect/domain/entities/discover_groups_page.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_profile.dart';

/// The ITCC space (International Tipitaka Chanting Ceremony, organised by
/// LBDFI). Its members may use the LBDFI logo as the app icon. The id is the
/// same on the dev, staging and prod backends; the slug is a fallback in case
/// a space payload arrives without its id.
const String itccSpaceId = '2232d8ed-1ef7-406b-ab15-17c38a526649';
const String itccSpaceSlug = 'itcc';

/// The home-screen icons the app can show. [webuddhist] is the primary icon
/// everyone has; the others are alternate icons a member chooses.
enum AppIcon {
  webuddhist,
  lbdfi;

  /// Name kept in storage.
  String get storageValue => name;

  static AppIcon? fromStorage(String? value) {
    for (final icon in values) {
      if (icon.storageValue == value) return icon;
    }
    return null;
  }

  /// Organisation name shown in the picker. Brand names, so not translated.
  String get label => switch (this) {
    AppIcon.webuddhist => 'WeBuddhist',
    AppIcon.lbdfi => 'LBDFI',
  };

  /// The alternate icon set in ios/Runner/Assets.xcassets (null is the primary
  /// icon). Must match ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES.
  String? get iosIconName => switch (this) {
    AppIcon.webuddhist => null,
    AppIcon.lbdfi => 'LBDFIIcon',
  };

  /// The activity-alias in AndroidManifest.xml that shows this icon.
  String get androidAliasName => switch (this) {
    AppIcon.webuddhist => 'MainActivity',
    AppIcon.lbdfi => 'LbdfiIcon',
  };

  /// The icon whose platform name is [name], as the platform reports the
  /// current one: an iOS alternate icon name (null for the primary icon) or
  /// an Android alias name, fully qualified or not.
  static AppIcon? fromPlatformName(String? name, {required bool isIOS}) {
    if (isIOS) {
      for (final icon in values) {
        if (icon.iosIconName == name) return icon;
      }
      return null;
    }
    if (name == null) return null;
    final simpleName = name.split('.').last;
    for (final icon in values) {
      if (icon.androidAliasName == simpleName) return icon;
    }
    return null;
  }
}

bool isItccSpace(GroupProfile space) =>
    space.id == itccSpaceId || space.slug == itccSpaceSlug;

/// Whether the signed-in member may use the LBDFI icon.
enum LbdfiIconEligibility {
  /// Not settled yet: auth is loading, or the member's spaces have not been
  /// read in full. Nothing is prompted or reset while unknown.
  unknown,

  /// A signed-in member of the ITCC space.
  eligible,

  /// Guest, signed out, or a member who has not joined (or has left) ITCC.
  ineligible,
}

/// The LBDFI icon is for signed-in members who have joined the ITCC space.
///
/// [joinedSpaces] is what `joinedSpacesProvider` holds, joins and leaves made
/// this session included. ITCC missing from it only means the member is not
/// in ITCC when they left it this session ([leftItcc]) or when [apiPage] is
/// their whole list as the API sent it. A list that is loading, failed, cut
/// off by paging or empty proves nothing (an empty page is also what the app
/// shows before it knows who is signed in), so the result is then
/// [LbdfiIconEligibility.unknown] and the icon is left alone.
LbdfiIconEligibility lbdfiIconEligibility({
  required bool authSettled,
  required bool isMember,
  required List<GroupProfile> joinedSpaces,
  required bool leftItcc,
  required DiscoverGroupsPage? apiPage,
}) {
  if (!authSettled) return LbdfiIconEligibility.unknown;
  if (!isMember) return LbdfiIconEligibility.ineligible;
  if (joinedSpaces.any(isItccSpace)) return LbdfiIconEligibility.eligible;
  if (leftItcc) return LbdfiIconEligibility.ineligible;
  final page = apiPage;
  final pageIsWholeList =
      page != null &&
      page.groups.isNotEmpty &&
      page.skip == 0 &&
      page.groups.length >= page.total;
  return pageIsWholeList
      ? LbdfiIconEligibility.ineligible
      : LbdfiIconEligibility.unknown;
}
