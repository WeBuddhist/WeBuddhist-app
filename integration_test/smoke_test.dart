// Fastest check that the harness works: the settings point at the chosen
// server (test or dev), not production, and the app starts and leaves the
// splash screen.

import 'package:flutter/material.dart';
import 'package:flutter_pecha/env.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  initBinding();

  testWidgets('$e2eEnv server, analytics off, app starts', (tester) async {
    await launchApp(tester);
    expect(allowedApiHosts, contains(apiHost));
    expect(apiHost, isNot('api.webuddhist.com'));
    expect(
      Env.posthogEnabled,
      isFalse,
      reason: 'test taps must not be counted',
    );
    expect(
      Env.clarityEnabled,
      isFalse,
      reason: 'test taps must not be recorded',
    );

    // A fresh install lands on the login screen once the splash is done.
    await waitFor(
      tester,
      find.text('Explore as a guest'),
      timeout: 30,
      reason: 'login screen',
    );
    await shot('smoke-login');
    expect(find.byType(Scaffold), findsWidgets);
  });
}
