import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_events_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/utils/connect_event_filter_utils.dart';
import 'package:flutter_pecha/features/home/presentation/widgets/home_my_events_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth() : super(const AuthState(isLoggedIn: true));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Stands in for the content language the real list watches.
final _language = StateProvider<String>((ref) => 'en');

/// Records which language's list was asked to load.
class _Events extends ConnectEventsNotifier {
  _Events(Ref ref, this.loads, String language)
    : super(
        ref: ref,
        includeUnfollowed: false,
        language: language,
        source: null,
      );

  final List<String> loads;

  @override
  void ensureLoaded() => loads.add(language);
}

void main() {
  testWidgets('a list made again for a new language is loaded too', (
    tester,
  ) async {
    final loads = <String>[];
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith((ref) => _Auth()),
        myConnectEventsProvider(
          ConnectEventFormatFilter.all,
        ).overrideWith((ref) => _Events(ref, loads, ref.watch(_language))),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: HomeMyEventsSection()),
        ),
      ),
    );
    await tester.pump();
    expect(loads, contains('en'));

    container.read(_language.notifier).state = 'bo';
    await tester.pump();
    await tester.pump();

    expect(loads, contains('bo'));
  });
}
