import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/core/storage/storage_keys.dart';
import 'package:flutter_pecha/core/storage/storage_service.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/app_icon/data/app_icon_platform.dart';
import 'package:flutter_pecha/features/app_icon/domain/app_icon.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_space_providers.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_profile.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _logger = AppLogger('AppIconProviders');

final appIconPlatformProvider = Provider<AppIconPlatform>(
  (ref) => FlutterDynamicIconPlatform(),
);

/// Whether this device can change its home-screen icon at all.
final appIconSupportedProvider = FutureProvider<bool>(
  (ref) => ref.watch(appIconPlatformProvider).isSupported,
);

/// The server's answer to whether the signed-in member is in ITCC, asked for
/// that space alone so it does not depend on paging or on a stored list. Null
/// for guests, while the first answer is out, and when the check failed.
final itccJoinedOnServerProvider = FutureProvider<bool?>((ref) async {
  final signedIn = ref.watch(
    authProvider.select((a) => !a.isLoading && a.isLoggedIn && !a.isGuest),
  );
  if (!signedIn) return null;
  // Ask again whenever the member's spaces change: a fresh list after
  // launch, or a join or leave in the app.
  ref.watch(myGroupsProvider.select((groups) => groups.valueOrNull));
  ref.watch(pendingJoinedGroupsProvider.select((g) => g.any(isItccSpace)));
  ref.watch(
    pendingUnjoinedGroupIdsProvider.select((ids) => ids.contains(itccSpaceId)),
  );
  final result = await ref
      .read(groupProfileRepositoryProvider)
      .checkFollowStatus(itccSpaceId, GroupType.community);
  return result.fold((failure) {
    _logger.warning('Could not check ITCC membership: ${failure.message}');
    return null;
  }, (joined) => joined);
});

/// Whether the member may use the LBDFI icon: signed in and in the ITCC space.
final lbdfiIconEligibilityProvider = Provider<LbdfiIconEligibility>((ref) {
  final auth = ref.watch(authProvider);
  return lbdfiIconEligibility(
    authSettled: !auth.isLoading,
    isMember: auth.isLoggedIn && !auth.isGuest,
    joinedThisSession: ref.watch(
      pendingJoinedGroupsProvider.select((g) => g.any(isItccSpace)),
    ),
    leftThisSession: ref.watch(
      pendingUnjoinedGroupIdsProvider.select(
        (ids) => ids.contains(itccSpaceId),
      ),
    ),
    joinedOnServer: ref.watch(itccJoinedOnServerProvider).valueOrNull,
    listedInSpaces: ref.watch(
      joinedSpacesProvider.select((j) => j.spaces.any(isItccSpace)),
    ),
  );
});

class AppIconState {
  const AppIconState({
    this.selected = AppIcon.webuddhist,
    this.lbdfiPromptAsked = false,
    this.loaded = false,
  });

  /// The icon the member chose on this device.
  final AppIcon selected;

  /// Whether the one-time "Use the LBDFI icon?" prompt has been shown.
  final bool lbdfiPromptAsked;

  /// False until the stored choice has been read.
  final bool loaded;

  AppIconState copyWith({AppIcon? selected, bool? lbdfiPromptAsked}) =>
      AppIconState(
        selected: selected ?? this.selected,
        lbdfiPromptAsked: lbdfiPromptAsked ?? this.lbdfiPromptAsked,
        loaded: loaded,
      );
}

/// The app icon the member chose, kept on this device.
class AppIconNotifier extends StateNotifier<AppIconState> {
  AppIconNotifier(this._storage, this._platform) : super(const AppIconState()) {
    _loaded = _load();
  }

  final StorageService _storage;
  final AppIconPlatform _platform;
  late final Future<void> _loaded;

  /// Completes once the stored choice has been read. Awaited before the
  /// first frame, so the launch splash matches the icon the member chose.
  Future<void> ensureLoaded() => _loaded;

  Future<void> _load() async {
    AppIcon? selected;
    var asked = false;
    try {
      selected = AppIcon.fromStorage(
        await _storage.get<String>(StorageKeys.appIconSelected),
      );
      asked =
          await _storage.get<bool>(StorageKeys.appIconLbdfiPromptAsked) ??
          false;
    } catch (e, st) {
      _logger.error('Failed to read the app icon choice', e, st);
    }
    // Nothing stored (first run, or storage was cleared): ask the device, so
    // an LBDFI icon that is showing can still be reset.
    selected ??= await _platform.current() ?? AppIcon.webuddhist;
    if (!mounted || state.loaded) return;
    state = AppIconState(
      selected: selected,
      lbdfiPromptAsked: asked || state.lbdfiPromptAsked,
      loaded: true,
    );
  }

  /// Shows [icon] on the home screen. Call only from something the member
  /// tapped (or to reset, see [AppIconSync]). False if the device refused.
  Future<bool> select(AppIcon icon) async {
    if (state.loaded && state.selected == icon) return true;
    final applied = await _platform.apply(icon);
    if (!applied || !mounted) return false;
    state = AppIconState(
      selected: icon,
      lbdfiPromptAsked: state.lbdfiPromptAsked,
      loaded: true,
    );
    try {
      await _storage.set<String>(
        StorageKeys.appIconSelected,
        icon.storageValue,
      );
    } catch (e, st) {
      _logger.error('Failed to save the app icon choice', e, st);
    }
    return true;
  }

  /// Records that the LBDFI prompt was shown, so it is never shown again.
  Future<void> markLbdfiPromptAsked() async {
    if (state.lbdfiPromptAsked) return;
    state = state.copyWith(lbdfiPromptAsked: true);
    try {
      await _storage.set<bool>(StorageKeys.appIconLbdfiPromptAsked, true);
    } catch (e, st) {
      _logger.error('Failed to save that the app icon prompt was shown', e, st);
    }
  }
}

final appIconProvider = StateNotifierProvider<AppIconNotifier, AppIconState>(
  (ref) => AppIconNotifier(
    ref.watch(storageServiceProvider),
    ref.read(appIconPlatformProvider),
  ),
);

/// Whether to show the App icon row in Settings: to ITCC members, and to
/// anyone still showing the LBDFI icon, who must always have a way back.
final appIconSettingVisibleProvider = Provider<bool>((ref) {
  if (ref.watch(appIconSupportedProvider).valueOrNull != true) return false;
  final state = ref.watch(appIconProvider);
  if (!state.loaded) return false;
  return state.selected != AppIcon.webuddhist ||
      ref.watch(lbdfiIconEligibilityProvider) == LbdfiIconEligibility.eligible;
});

/// Whether to offer the LBDFI icon now: an ITCC member on the WeBuddhist
/// icon who has never been asked.
final lbdfiIconPromptDueProvider = Provider<bool>((ref) {
  if (ref.watch(appIconSupportedProvider).valueOrNull != true) return false;
  final state = ref.watch(appIconProvider);
  return state.loaded &&
      !state.lbdfiPromptAsked &&
      state.selected == AppIcon.webuddhist &&
      ref.watch(lbdfiIconEligibilityProvider) == LbdfiIconEligibility.eligible;
});

/// Whether the LBDFI icon must go back to WeBuddhist: the member signed out,
/// or is known not to be in ITCC any more.
bool shouldResetAppIcon({
  required AppIconState state,
  required LbdfiIconEligibility eligibility,
}) =>
    state.loaded &&
    state.selected == AppIcon.lbdfi &&
    eligibility == LbdfiIconEligibility.ineligible;

/// Puts the WeBuddhist icon back when [shouldResetAppIcon] says so. Watched
/// from the app root so it runs wherever the member is (sign-out leaves the
/// tab shell).
class AppIconSync {
  AppIconSync(this._ref) {
    _ref.listen<bool>(
      _resetDueProvider,
      (_, due) => _resetIfDue(due),
      fireImmediately: true,
    );
  }

  final Ref _ref;
  bool _resetting = false;

  Future<void> _resetIfDue(bool due) async {
    if (!due || _resetting) return;
    _resetting = true;
    try {
      _logger.info('Resetting the app icon to WeBuddhist');
      await _ref.read(appIconProvider.notifier).select(AppIcon.webuddhist);
    } finally {
      _resetting = false;
    }
  }
}

final _resetDueProvider = Provider<bool>(
  (ref) => shouldResetAppIcon(
    state: ref.watch(appIconProvider),
    eligibility: ref.watch(lbdfiIconEligibilityProvider),
  ),
);

final appIconSyncProvider = Provider<AppIconSync>((ref) => AppIconSync(ref));
