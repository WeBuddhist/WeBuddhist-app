import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/core/storage/storage_keys.dart';
import 'package:flutter_pecha/core/storage/storage_service.dart';
import 'package:flutter_pecha/features/app_icon/data/app_icon_platform.dart';
import 'package:flutter_pecha/features/app_icon/domain/app_icon.dart';
import 'package:flutter_pecha/features/app_icon/presentation/providers/app_icon_providers.dart';
import 'package:flutter_pecha/features/app_icon/presentation/widgets/lbdfi_splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _itcc = GroupProfile(id: itccSpaceId, slug: itccSpaceSlug);
const _other = GroupProfile(id: 'other-space', slug: 'other');

LbdfiIconEligibility _eligibility({
  bool authSettled = true,
  bool isMember = true,
  bool joinedThisSession = false,
  bool leftThisSession = false,
  bool? joinedOnServer,
  bool listedInSpaces = false,
}) => lbdfiIconEligibility(
  authSettled: authSettled,
  isMember: isMember,
  joinedThisSession: joinedThisSession,
  leftThisSession: leftThisSession,
  joinedOnServer: joinedOnServer,
  listedInSpaces: listedInSpaces,
);

class _MemoryStorage implements StorageService {
  _MemoryStorage([Map<String, Object?>? values]) : values = {...?values};

  final Map<String, Object?> values;

  @override
  Future<T?> get<T>(String key) async => values[key] as T?;

  @override
  Future<bool> set<T>(String key, T value) async {
    values[key] = value;
    return true;
  }

  @override
  Future<bool> delete(String key) async => values.remove(key) != null;

  @override
  Future<bool> clear() async {
    values.clear();
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePlatform implements AppIconPlatform {
  _FakePlatform({this.showing = AppIcon.webuddhist, this.refuse = false});

  AppIcon showing;
  bool refuse;
  final applied = <AppIcon>[];

  @override
  Future<bool> get isSupported async => true;

  @override
  bool get appliesInBackground => false;

  @override
  Future<AppIcon?> current() async => showing;

  @override
  Future<bool> apply(AppIcon icon) async {
    if (refuse) return false;
    applied.add(icon);
    showing = icon;
    return true;
  }
}

/// Lets a test move eligibility the way sign-out or leaving ITCC would.
final _eligibilityInput = StateProvider<LbdfiIconEligibility>(
  (ref) => LbdfiIconEligibility.unknown,
);

Future<ProviderContainer> _container({
  required _MemoryStorage storage,
  required _FakePlatform platform,
  LbdfiIconEligibility eligibility = LbdfiIconEligibility.unknown,
}) async {
  final container = ProviderContainer(
    overrides: [
      storageServiceProvider.overrideWithValue(storage),
      appIconPlatformProvider.overrideWithValue(platform),
      lbdfiIconEligibilityProvider.overrideWith(
        (ref) => ref.watch(_eligibilityInput),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.read(_eligibilityInput.notifier).state = eligibility;
  await container.read(appIconSupportedProvider.future);
  container.read(appIconProvider);
  await _settle();
  return container;
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('lbdfiIconEligibility', () {
    test('the server saying the member is in ITCC makes them eligible', () {
      expect(_eligibility(joinedOnServer: true), LbdfiIconEligibility.eligible);
    });

    test('members past the first page of spaces are still eligible', () {
      // ITCC is not in the (first page of the) list, but the server says yes.
      expect(
        _eligibility(joinedOnServer: true, listedInSpaces: false),
        LbdfiIconEligibility.eligible,
      );
    });

    test('joining ITCC this session counts before the server catches up', () {
      expect(
        _eligibility(joinedThisSession: true, joinedOnServer: false),
        LbdfiIconEligibility.eligible,
      );
    });

    test(
      'a listed ITCC is enough to offer the icon while the server is out',
      () {
        expect(
          _eligibility(listedInSpaces: true),
          LbdfiIconEligibility.eligible,
        );
      },
    );

    test('guests and signed-out people are not eligible', () {
      expect(
        _eligibility(isMember: false, joinedOnServer: true),
        LbdfiIconEligibility.ineligible,
      );
    });

    test('nothing is decided while auth is loading', () {
      expect(
        _eligibility(authSettled: false, isMember: false),
        LbdfiIconEligibility.unknown,
      );
    });

    test('leaving ITCC this session makes the member ineligible', () {
      expect(
        _eligibility(
          leftThisSession: true,
          joinedOnServer: true,
          listedInSpaces: true,
        ),
        LbdfiIconEligibility.ineligible,
      );
    });

    test('the server saying no, with no list showing ITCC, is ineligible', () {
      expect(
        _eligibility(joinedOnServer: false),
        LbdfiIconEligibility.ineligible,
      );
    });

    test('a stored list without ITCC proves nothing on its own', () {
      // Someone who joined on another phone after the list was stored.
      expect(_eligibility(), LbdfiIconEligibility.unknown);
    });

    test('a list and the server that disagree decide nothing', () {
      expect(
        _eligibility(joinedOnServer: false, listedInSpaces: true),
        LbdfiIconEligibility.unknown,
      );
    });
  });

  group('isItccSpace', () {
    test('matches ITCC by id, or by slug when the id is missing', () {
      expect(isItccSpace(_itcc), isTrue);
      expect(isItccSpace(const GroupProfile(id: '', slug: 'itcc')), isTrue);
      expect(isItccSpace(_other), isFalse);
    });
  });

  group('AppIcon platform names', () {
    test('iOS uses null for the primary icon', () {
      expect(AppIcon.fromPlatformName(null, isIOS: true), AppIcon.webuddhist);
      expect(AppIcon.fromPlatformName('LBDFIIcon', isIOS: true), AppIcon.lbdfi);
    });

    test('Android matches the alias, fully qualified or not', () {
      expect(
        AppIcon.fromPlatformName('org.pecha.app.MainActivity', isIOS: false),
        AppIcon.webuddhist,
      );
      expect(
        AppIcon.fromPlatformName('LbdfiIcon', isIOS: false),
        AppIcon.lbdfi,
      );
      expect(AppIcon.fromPlatformName(null, isIOS: false), isNull);
    });
  });

  group('shouldResetAppIcon', () {
    const lbdfi = AppIconState(selected: AppIcon.lbdfi, loaded: true);

    test('resets the LBDFI icon once the member is ineligible', () {
      expect(
        shouldResetAppIcon(
          state: lbdfi,
          eligibility: LbdfiIconEligibility.ineligible,
        ),
        isTrue,
      );
    });

    test('leaves it while eligibility is unknown or eligible', () {
      for (final eligibility in [
        LbdfiIconEligibility.unknown,
        LbdfiIconEligibility.eligible,
      ]) {
        expect(
          shouldResetAppIcon(state: lbdfi, eligibility: eligibility),
          isFalse,
        );
      }
    });

    test(
      'does nothing on the WeBuddhist icon or before the choice is read',
      () {
        expect(
          shouldResetAppIcon(
            state: const AppIconState(loaded: true),
            eligibility: LbdfiIconEligibility.ineligible,
          ),
          isFalse,
        );
        expect(
          shouldResetAppIcon(
            state: const AppIconState(selected: AppIcon.lbdfi),
            eligibility: LbdfiIconEligibility.ineligible,
          ),
          isFalse,
        );
      },
    );
  });

  group('AppIconNotifier', () {
    test('restores the stored choice', () async {
      final container = await _container(
        storage: _MemoryStorage({
          StorageKeys.appIconSelected: 'lbdfi',
          StorageKeys.appIconLbdfiPromptAsked: true,
        }),
        platform: _FakePlatform(),
      );
      final state = container.read(appIconProvider);
      expect(state.loaded, isTrue);
      expect(state.selected, AppIcon.lbdfi);
      expect(state.lbdfiPromptAsked, isTrue);
    });

    test(
      'falls back to what the device shows when nothing is stored',
      () async {
        final container = await _container(
          storage: _MemoryStorage(),
          platform: _FakePlatform(showing: AppIcon.lbdfi),
        );
        expect(container.read(appIconProvider).selected, AppIcon.lbdfi);
      },
    );

    test('select applies and stores the icon', () async {
      final storage = _MemoryStorage();
      final platform = _FakePlatform();
      final container = await _container(storage: storage, platform: platform);

      final ok = await container
          .read(appIconProvider.notifier)
          .select(AppIcon.lbdfi);

      expect(ok, isTrue);
      expect(platform.applied, [AppIcon.lbdfi]);
      expect(container.read(appIconProvider).selected, AppIcon.lbdfi);
      expect(storage.values[StorageKeys.appIconSelected], 'lbdfi');
    });

    test('ensureLoaded completes once the stored choice is read', () async {
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(
            _MemoryStorage({StorageKeys.appIconSelected: 'lbdfi'}),
          ),
          appIconPlatformProvider.overrideWithValue(_FakePlatform()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(appIconProvider.notifier).ensureLoaded();

      expect(container.read(appIconProvider).loaded, isTrue);
      expect(container.read(appIconProvider).selected, AppIcon.lbdfi);
    });

    test('a refused change keeps the old icon', () async {
      final storage = _MemoryStorage();
      final container = await _container(
        storage: storage,
        platform: _FakePlatform(refuse: true),
      );

      final ok = await container
          .read(appIconProvider.notifier)
          .select(AppIcon.lbdfi);

      expect(ok, isFalse);
      expect(container.read(appIconProvider).selected, AppIcon.webuddhist);
      expect(storage.values, isNot(contains(StorageKeys.appIconSelected)));
    });
  });

  group('the one-time LBDFI prompt', () {
    test('is due for an eligible member who was never asked', () async {
      final container = await _container(
        storage: _MemoryStorage(),
        platform: _FakePlatform(),
        eligibility: LbdfiIconEligibility.eligible,
      );
      expect(container.read(lbdfiIconPromptDueProvider), isTrue);

      await container.read(appIconProvider.notifier).markLbdfiPromptAsked();

      expect(container.read(lbdfiIconPromptDueProvider), isFalse);
    });

    test(
      'is never due for non-members, guests or unknown eligibility',
      () async {
        for (final eligibility in [
          LbdfiIconEligibility.ineligible,
          LbdfiIconEligibility.unknown,
        ]) {
          final container = await _container(
            storage: _MemoryStorage(),
            platform: _FakePlatform(),
            eligibility: eligibility,
          );
          expect(container.read(lbdfiIconPromptDueProvider), isFalse);
          expect(container.read(appIconSettingVisibleProvider), isFalse);
        }
      },
    );

    test('the setting stays visible while the LBDFI icon is on', () async {
      final container = await _container(
        storage: _MemoryStorage({StorageKeys.appIconSelected: 'lbdfi'}),
        platform: _FakePlatform(showing: AppIcon.lbdfi),
      );
      expect(container.read(appIconSettingVisibleProvider), isTrue);
    });
  });

  group('AppIconSync', () {
    test(
      'puts WeBuddhist back when the member signs out or leaves ITCC',
      () async {
        final storage = _MemoryStorage({StorageKeys.appIconSelected: 'lbdfi'});
        final platform = _FakePlatform(showing: AppIcon.lbdfi);
        final container = await _container(
          storage: storage,
          platform: platform,
          eligibility: LbdfiIconEligibility.eligible,
        );
        container.read(appIconSyncProvider);
        await _settle();
        expect(platform.applied, isEmpty);

        container.read(_eligibilityInput.notifier).state =
            LbdfiIconEligibility.ineligible;
        await _settle();

        expect(platform.applied, [AppIcon.webuddhist]);
        expect(container.read(appIconProvider).selected, AppIcon.webuddhist);
        expect(storage.values[StorageKeys.appIconSelected], 'webuddhist');
      },
    );

    test('leaves the icon alone while eligibility is unknown', () async {
      final platform = _FakePlatform(showing: AppIcon.lbdfi);
      final container = await _container(
        storage: _MemoryStorage({StorageKeys.appIconSelected: 'lbdfi'}),
        platform: platform,
      );
      container.read(appIconSyncProvider);
      await _settle();

      expect(platform.applied, isEmpty);
      expect(container.read(appIconProvider).selected, AppIcon.lbdfi);
    });
  });

  group('LbdfiSplashScreen', () {
    testWidgets('shows the LBDFI name and moves on after the hold', (
      tester,
    ) async {
      var completed = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: LbdfiSplashScreen(onIntroComplete: () => completed++),
        ),
      );

      expect(find.text(LbdfiSplashScreen.fullName), findsOneWidget);
      expect(find.bySemanticsLabel('LBDFI'), findsOneWidget);

      await tester.pump(
        LbdfiSplashScreen.holdDuration - const Duration(milliseconds: 1),
      );
      expect(completed, 0);
      await tester.pump(const Duration(milliseconds: 1));
      expect(completed, 1);
    });

    testWidgets('without the intro it reports completion at once', (
      tester,
    ) async {
      var completed = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: LbdfiSplashScreen(
            playIntro: false,
            onIntroComplete: () => completed++,
          ),
        ),
      );
      await tester.pump();
      expect(completed, 1);
    });
  });
}
