# Testing

Two kinds of tests:

| Kind | Where | Runs | Command |
|---|---|---|---|
| Unit and widget tests | `test/` | In CI on every PR | `flutter test` |
| Integration tests (the real app on the iOS Simulator) | `integration_test/` | By hand before a release | `ci/scripts/e2e.sh` |

This page is about the integration tests. The guide they were built from is
[docs/implementation/BUTTON_CRAWLER_TEST.md](docs/implementation/BUTTON_CRAWLER_TEST.md)
(issue #1196).

## Run them

You need macOS with Xcode, an iOS Simulator, and the settings file for the
server you test against: `.env.staging` for test, `.env.dev` for dev (both
made by `ci/scripts/create_env_files.sh`).

From the repository root:

```sh
ci/scripts/e2e.sh                                  # smoke test + guest crawler, on test
ci/scripts/e2e.sh --env dev                        # the same, on dev
ci/scripts/e2e.sh integration_test/smoke_test.dart # one test only
ci/scripts/e2e.sh --device "iPhone 17"             # another simulator (name or UDID)
```

Options can be combined, e.g.
`ci/scripts/e2e.sh --env dev --device "iPhone 17" integration_test/smoke_test.dart`.

| Option | Default | Meaning |
|---|---|---|
| `--env test\|dev` | `test` | Which server. There is no production option: the script and the tests both refuse it. |
| `--device <name or UDID>` | `iPhone 17 Pro Max` | Which simulator. Use one nobody else is using: the tests take it over. List them with `xcrun simctl list devices available`. |
| `--out <dir>` | `build/e2e` | Where results go. |
| test files | smoke + guest crawler | Which tests to run. |

### Which server to use

| Server | When |
|---|---|
| **test** (default) | Before a release. It is the server the testing TestFlight build uses, so what fails here would fail for testers. |
| **dev** | To check the app against a backend change that has not reached test yet. Dev data is less complete (e.g. missing ambient sounds), so read failures there with that in mind. |
| **production** | Never. The crawler taps everything; one wrong skip could change real data. |

### How long it takes

The first run builds the app (several minutes). After that the smoke test
takes about a minute and the guest crawl 10 to 20 minutes. Leave the
simulator alone while it runs.

### Results

Results go to `build/e2e/<timestamp>-<env>/`:

- `report.md`: the crawler's coverage table and lists (see below)
- `shots/`: a screenshot of every screen and every page a tap opened
- `<test>.log`: the full output of each test

The script exits 0 only if every test passed.

## What they cover

| Test | What it checks |
|---|---|
| `smoke_test.dart` | The app talks to the chosen server (not production), analytics are off, and it starts up to the login screen. |
| `crawler_guest_test.dart` | As a guest: opens the four tabs (Home, Practice, Connect, Me) and 13 screens a guest can reach (Settings, About, Legal, Terms, Privacy, Notification settings, Practice explore, My practices, Bookmarks, Poems, Community feed, Group events, Calendar), and taps every enabled button, switch, chip and list row on each. |

A signed-in crawl (Chats, Groups, Mala, Timers, Profile...) is not written yet. It
needs a dedicated test account on the test server and a Firebase test phone
number to sign in with.

## Safety

- The tests load `.env.staging` (or `.env.dev` with `--env dev`) and fail at
  once if it points at production.
- PostHog, Clarity and Crashlytics are switched off for the run, so test taps
  are not counted as real use.
- Every run starts from a fresh install: preferences, keychain and Hive boxes
  are wiped first.
- Native sheets never open: the share sheet, links (Safari, App Store),
  notification and other permission prompts are answered by fakes in
  `integration_test/support/harness.dart`.
- The crawler never taps sign-in, sign-out, delete, reset, join, leave,
  invite, send, post, report or block buttons (`defaultSkip` in
  `integration_test/support/crawler.dart`). Dialogs and sheets a tap opens are
  closed again, never tapped inside.

## Reading the report

```
| Screen | Tapped | Route | Changed | Sound | No change | Errors |
```

Each tap gets one outcome:

| Outcome | Meaning | Fails the test? |
|---|---|---|
| Route | A page, dialog or sheet opened (screenshot taken, then closed). | No |
| Changed | Something on the screen changed (text, toggle, selection). | No |
| Sound | Not detected yet; taps that only play audio show as No change. | No |
| No change | Nothing visible happened. | No, listed for review |
| Errors | An exception or a layout overflow. | **Yes** |

Under the table:

- **Taps with no observable effect**: each is either a dead button (file
  it) or an effect the crawler can't see, such as audio or haptics.
- **Errors**: fix the app, or file an issue. Change the crawler only when it
  misreads the screen, and say why in the commit.

Buttons without a label show as `(GestureDetector 48x48 at 12,640)`. Give
them a `tooltip:` or `Semantics(label:)`: that makes the app accessible and
the report readable.

## Adding to it

- A new screen for guests: add its route to `guestScreens` in
  `crawler_guest_test.dart`. Leave out login-only screens
  (`AppRoutes.guestBlockedRoutes` and the like): a guest is sent Home there.
- A button the crawler must never tap: add its label to `defaultSkip`, or
  better a `Key` to `defaultSkipKeys`, with a comment saying why.
- Keep `support/crawler.dart` generic; screens and skips for one test belong
  in that test file.
