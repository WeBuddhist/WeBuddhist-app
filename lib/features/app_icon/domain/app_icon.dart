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
  /// Not settled yet: auth is loading, or the server has not said whether the
  /// member is in ITCC. Nothing is prompted or reset while unknown.
  unknown,

  /// A signed-in member of the ITCC space.
  eligible,

  /// Guest, signed out, or a member who has not joined (or has left) ITCC.
  ineligible,
}

/// The LBDFI icon is for signed-in members who have joined the ITCC space.
///
/// [joinedThisSession] and [leftThisSession] are joins and leaves made in the
/// app this session, which the server may not reflect yet; they win.
/// [joinedOnServer] is the server's answer to "is this member in ITCC?",
/// asked directly so it holds however many spaces the member has, and null
/// while it is out or if it failed. [listedInSpaces] is whether ITCC is in
/// the member's spaces list, which may be the copy stored from an earlier
/// launch.
///
/// Only the server can make a member ineligible: a stored list may be out of
/// date and a list of joined spaces may be cut off by paging, so a list
/// without ITCC proves nothing, and a list with ITCC that the server
/// contradicts is [LbdfiIconEligibility.unknown] until the next answer.
LbdfiIconEligibility lbdfiIconEligibility({
  required bool authSettled,
  required bool isMember,
  required bool joinedThisSession,
  required bool leftThisSession,
  required bool? joinedOnServer,
  required bool listedInSpaces,
}) {
  if (!authSettled) return LbdfiIconEligibility.unknown;
  if (!isMember) return LbdfiIconEligibility.ineligible;
  if (leftThisSession) return LbdfiIconEligibility.ineligible;
  if (joinedThisSession) return LbdfiIconEligibility.eligible;
  return switch (joinedOnServer) {
    true => LbdfiIconEligibility.eligible,
    false =>
      listedInSpaces
          ? LbdfiIconEligibility.unknown
          : LbdfiIconEligibility.ineligible,
    null =>
      listedInSpaces
          ? LbdfiIconEligibility.eligible
          : LbdfiIconEligibility.unknown,
  };
}
