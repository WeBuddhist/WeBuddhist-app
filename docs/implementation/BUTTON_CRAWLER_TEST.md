# Guide: Button crawler test: what to build, how, and best practices

The crawler is an automated test that opens each main screen of the app, taps every enabled button, switch, chip and list row it can find, and checks what happened. It is ported from Bojang, where it has been on `main` since 2026-11-27 and has already caught crashes, layout overflows and unlabelled buttons before release.

**Reference code** (Bojang, public, pinned at `48b07d53f3`):

| File | What it is |
|---|---|
| [`integration_test/support/crawler.dart`](https://github.com/ProjectMira/bojang/blob/48b07d53f3/integration_test/support/crawler.dart) | The generic crawler. Copy it almost as it is. |
| [`integration_test/crawler_test.dart`](https://github.com/ProjectMira/bojang/blob/48b07d53f3/integration_test/crawler_test.dart) | The app-specific part: which screens to visit and what to skip. Rewrite this one for WeBuddhist. |
| [`integration_test/support/harness.dart`](https://github.com/ProjectMira/bojang/blob/48b07d53f3/integration_test/support/harness.dart) | Starts the real app, plus `wait`, `waitFor`, `tapIt`, `scrollTo`, `shot` and the native-plugin spies. |
| [`ci/scripts/e2e.sh`](https://github.com/ProjectMira/bojang/blob/48b07d53f3/ci/scripts/e2e.sh) | Boots a simulator, runs the tests, takes screenshots and writes `report.md`. |
| [`TESTING.md`](https://github.com/ProjectMira/bojang/blob/48b07d53f3/TESTING.md) | How Bojang documents running it. |

---

## 1. What the crawler does

For each screen it visits:

1. It finds every enabled tappable widget that can actually be hit at its centre: `InkWell`/`InkResponse`, `GestureDetector` with `onTap`, `ElevatedButton`/`TextButton`/`OutlinedButton`, `IconButton`, `FloatingActionButton`, `ListTile`, `Switch`, `Checkbox`, and the chips.
2. It taps each one and waits about a second.
3. It records one outcome per tap:

| Outcome | Meaning | Fails the test? |
|---|---|---|
| `route` | A page, dialog or bottom sheet opened. The crawler takes a screenshot and pops it. | No |
| `changed` | Something on the screen changed (text, toggle, selection). | No |
| `sound` | Nothing visible changed but audio played. | No |
| `none` | Nothing observable happened. It may be a dead button. | No, but it is listed for review |
| `error` | An exception or a layout overflow was reported. | **Yes** |

4. It scrolls down (up to 8 times) and continues with the controls that just came into view, up to `maxTaps` per screen.
5. At the end, even if the test failed, it prints a Markdown coverage table:

```
| Screen | Tapped | Route | Changed | Sound | No change | Errors |
```

Taps with no effect and all errors are listed under the table.

---

## 2. What to build in WeBuddhist-app

```
integration_test/
  support/
    harness.dart     # start the app against staging, helpers, native-channel fakes
    crawler.dart     # copied from Bojang, skip list adapted
  smoke_test.dart    # app starts, backend is NOT production
  crawler_test.dart  # the screens to crawl
ci/scripts/e2e.sh    # one command: simulator, run, screenshots, report.md
TESTING.md           # how to run it, what it covers
```

### Step 1: Dependencies

Add to `dev_dependencies` in `pubspec.yaml`:

```yaml
  integration_test:
    sdk: flutter
```

### Step 2: The harness (`integration_test/support/harness.dart`)

- `initBinding()`: `IntegrationTestWidgetsFlutterBinding.ensureInitialized()` with `framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive`, so timers, network and animations run in real time.
- `launchApp(tester, {seed})`:
  - Load **`.env.staging`** (or `.env.dev`). Never `.env.prod`.
  - Clear `SharedPreferences`, Hive boxes and `flutter_secure_storage` so every run starts clean, then apply `seed`.
  - Run the same start-up as `lib/main.dart` (services, Firebase, `ProviderScope`), then `tester.pumpWidget(...)`.
- Helpers: copy `wait`, `waitFor`, `tapIt`, `tapText`, `scrollTo` and `shot` from Bojang's harness. Use the `wait()` pump loop, **not** `pumpAndSettle`: the app has looping animations (skeletons, audio), so `pumpAndSettle` would time out.
- Native-channel fakes: anything that opens a native sheet or permission dialog blocks the test. Answer these channels in the harness:
  - `share_plus` (`dev.fluttercommunity.plus/share`)
  - `url_launcher` (record the URL and do not open Safari)
  - `permission_handler`, `firebase_messaging` `requestPermission`, `flutter_local_notifications`
  - `image_picker` (return a fixture PNG)
  - `app_links` / Airbridge deep links if they fire on start-up
  - YouTube/WebView screens: skip them in the crawler (see below) rather than faking them.

### Step 3: The crawler (`integration_test/support/crawler.dart`)

Copy Bojang's file, then change only:

- `defaultSkip`: the WeBuddhist tab labels (`Home`, `Practice`, `Connect`, `Me`) and the destructive or outgoing actions listed in section 3.
- `_exactSkips`: labels that must match the whole label (`Back`, the four tab names).
- `_isTappable`: add any custom tappable widgets the app uses that do not wrap one of the listed Material widgets.
- The `FlutterError.onError` filter: keep the network-image 404 exception, and only add more if each one is explained in a comment.

Routing check: the crawler counts open routes by looking for `_ModalScope` widgets and pops with `Navigator.maybeOf(top).pop()`. WeBuddhist uses `go_router` with a `ShellRoute` (its own navigator). Check that popping a go_router page this way returns to the crawled screen. If it does not, pop with `GoRouter.of(context).pop()` while `canPop()` is true.

### Step 4: The test (`integration_test/crawler_test.dart`)

```dart
void main() {
  initBinding();

  testWidgets('crawl every screen', (tester) async {
    addTearDown(printCrawlReport);         // report even when it fails
    await launchApp(tester, seed: seedTestUser);
    await waitFor(tester, find.text('Practice'), timeout: 30, reason: 'main tabs');

    Future<void> tab(String name) => tapIt(tester, find.text(name).last, settle: 2.5);

    for (final name in ['Home', 'Practice', 'Connect', 'Me']) {
      await tab(name);
      await shot('crawl-tab-$name');
      await crawlScreen(tester, name, skip: skip, restore: () => tab(name));
    }

    // Screens pushed from the tabs, each opened, crawled, then popped:
    // Settings (Me), Bookmarks, My practices, Plan preview, a Reader text,
    // Chats, a Group, Group events, Community feed, Poems, Prayer requests,
    // Help/contact ...
    final errors = [
      for (final r in crawlReports)
        for (final t in r.taps.where((t) => t.outcome == 'error'))
          '${r.screen}: ${t.label}: ${t.detail}',
    ];
    expect(errors, isEmpty, reason: 'taps that threw or overflowed');
  }, timeout: const Timeout(Duration(minutes: 30)));
}
```

Run it twice: once as a **guest** and once **signed in** as the test account. The two cases show different screens.

### Step 5: The runner (`ci/scripts/e2e.sh`)

- Pick or boot an iOS Simulator (`--device <udid or name>`; use one no one else is using).
- Run `flutter test integration_test/<file>.dart -d <udid>`.
- Read the output: each `SHOT:<name>` line means "take a screenshot now" (`xcrun simctl io <udid> screenshot`). Collect the `REPORT:` lines into `report.md`.
- Write everything to `build/e2e/<timestamp>/` (`report.md`, `shots/`, `<test>.log`).
- Exit 0 only if every test passed.

### Step 6: Documentation

Add `TESTING.md` with the one command, what it needs, what each test covers and how to read the report.

### Step 7 (later): CI

Add a GitHub workflow on a `macos` runner with `workflow_dispatch` plus a nightly schedule, and upload `build/e2e/` as an artifact. Do **not** add it to the PR `ci.yml`: a crawl takes 10 to 30 minutes and needs a simulator.

---

## 3. What the crawler must never tap

Tapping these would change real data, leave the app or replace the screen being crawled. Put them in the skip list, using a `Key` where the label is translated or ambiguous:

- **Account:** Sign out, Log out, Delete account, the sign-in hand-off button (it replaces the whole app).
- **Sending things to other people:** sending a chat or group message, posting to the community feed, posting a prayer request, comments, reports, accepting or denying join requests, inviting people.
- **Group membership:** Join, Leave, Block.
- **Leaving the app:** external links, store and rate links, Share (unless faked), the YouTube player, WebViews.
- **Navigation the crawler handles itself:** the bottom tabs, the app bar Back button.

Anything that only changes the test account's own state is fine to tap: bookmarks, settings toggles, mala counter, plan progress. Use a dedicated test account for those, never a real person's account.

---

## 4. Best practices

**Safety**
- Never run against production. `smoke_test.dart` should fail fast if `BASE_API_URL` is the production URL.
- Use a dedicated staging test account, and reset its state before each run.
- Skip by `Key` for anything destructive, so a renamed or translated label can't make the crawler tap Delete.

**Reliable results**
- Start from a known state: wipe local storage and seed what the screens need (onboarding done, a plan started, a group joined). Turn off animations where the app has a setting for it.
- Run in English (`Locale('en')`) so the skip labels match. A Tibetan crawl can come later as a separate run.
- Fail only on `error` (exceptions and overflows). Treat `none` as a review list: each one is either a dead button to fix or an effect the crawler can't see (audio, haptics). Mark that in the report.
- Cap each screen (`maxTaps` 25 to 45) and the number of scrolls, so one long list doesn't take the whole run.
- Print the report in `addTearDown`, so a failing run still shows what was covered.

**Keep it maintainable**
- Keep `crawler.dart` generic and put everything app-specific in `crawler_test.dart` (the screens, seeds and skips).
- Every exception you ignore and every label you skip gets a comment explaining why.
- When a tap fails, fix the app. Change the crawler only when it misreads the screen, and explain the change in the commit.
- Give buttons labels (`tooltip:`, `Semantics(label:)`). This makes the app accessible and makes the report readable: unlabelled controls appear as `(GestureDetector 48x48 at 12,640)`.

**Lessons Bojang already paid for** (each one is a commit in its history):
- Use logical pixels for rects: `tester.view.physicalSize / tester.view.devicePixelRatio`.
- Find tappables in the widget tree with `.hitTestable()`. Semantics actions alone miss controls.
- Count nested tappables that share a centre (a button and its `InkWell`) once.
- Ignore a `GestureDetector` that covers most of the screen (tap to dismiss the keyboard) and the status-bar strip (tap to scroll to top).
- Don't read an `Icon`'s glyph character as its label.
- Pop with `Navigator.pop()`, so "Are you sure you want to leave?" `PopScope` prompts don't trap the crawler.
- Don't fake the audio plugin's channels: that breaks its per-player event channels. Use silent fixtures instead.
- Call `tester.ensureSemantics()` before finding by semantics label, and dispose it afterwards.

---

## 5. Done when

- [ ] `ci/scripts/e2e.sh integration_test/crawler_test.dart` runs on the iOS Simulator with one command and exits 0.
- [ ] It crawls the four tabs (Home, Practice, Connect, Me) and at least 10 pushed screens, both as a guest and signed in.
- [ ] It runs only against staging or dev, and nothing in section 3 is ever tapped.
- [ ] `build/e2e/<timestamp>/report.md` has the coverage table, the "no change" list and screenshots.
- [ ] Every `error` it found is fixed or filed as an issue, and every "no change" row is reviewed (dead buttons filed).
- [ ] `TESTING.md` explains how to run it and how to read the report.

