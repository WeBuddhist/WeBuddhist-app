# Learn Feature

> **LLM context doc** — read this before changing anything under `lib/features/learn/`.

## Purpose

The Learn tab: a full-screen vertical feed of short videos and image
carousels ("reels") that practice spaces publish, like YouTube Shorts. Two
feeds: **For you** (ranked, guests can watch) and **Following** (spaces the
user joined, newest first, sign-in only).

- Backend contract: WeBuddhist-Backend RFC `docs/rfc-reels.md` (PR #1313,
  issue #1309). A reel is a post with `format: REEL`.
- Design: Figma file `0TE5qdViUvrisFZfNqODpX`, page "Learn feed", section
  "Learn feed — Watch" (node `28902:30`). Search and the verified tick in
  the design are left out on purpose until the backend has them.

## Turning it on

Hidden unless the env file sets `LEARN_TAB_ENABLED=true`. Until the backend
serves the reel routes, point them at the local mock:

```
LEARN_TAB_ENABLED=true
REELS_API_BASE_URL=http://localhost:8790/api/v1   # Android emulator: 10.0.2.2
```

and run `python3 tool/reels_mock/server.py` (see `tool/reels_mock/README.md`).
`REELS_API_BASE_URL` has the same shape as `BASE_API_URL`; only the reel
routes use it. Sign in normally: the mock accepts any bearer token.

## User-facing functionality

- Vertical paging; the next page loads when three reels are left.
- Video: HLS with MP4 fallback, loops, tap to pause (dim, play button, seek
  bar with time), drag the bar to seek, hold the right edge for 2x.
- Carousel: swipe sideways, `n/N` counter, dots.
- Double-tap likes (heart burst). Rail: like, comments, save, share, •••.
- ••• sheet: Not interested (with Undo), Report (reuses the chat report
  sheet's reasons), Auto-advance (opt-in, on this device).
- Space row: avatar and name open the space page; Join until joined.
- Full teaching chip: opens `full_teaching.url`. Plan and text teachings
  parse but don't show yet (their screens need data loaded first).
- Guests watch; every interaction opens `LoginDrawer`. Following shows a
  sign-in prompt for guests and "Join practice spaces" when empty.
- View events (`view_started`, `engaged_view`, `watch_time`, `completed`,
  `full_teaching_tap`) are batched to `POST /posts/events` every 10 s.

## Architecture

```
learn/
├── data/
│   ├── datasource/reels_remote_datasource.dart   # every reel route (v2)
│   └── models/reel_model.dart                    # ReelDTO → Reel
├── domain/entities/reel.dart                     # Reel, ReelFeedPage, ReelEvent…
└── presentation/
    ├── providers/
    │   ├── reels_providers.dart   # reels Dio, feed per tab, auto-advance
    │   ├── reel_actions.dart      # optimistic like/save/join/not interested
    │   └── reel_events.dart       # event batching, per-reel view session
    ├── screens/learn_screen.dart  # tabs, feed pager, handlers, empty states
    └── widgets/
        ├── learn_style.dart       # motion tokens, Figma colours and type
        ├── reel_chrome.dart       # veils, rail, post info, gestures, heart
        ├── reel_video_page.dart   # player, pause, scrub, 2x
        ├── reel_carousel_page.dart
        ├── reel_rail.dart, reel_post_info.dart, reel_progress_bar.dart
        ├── reel_media_fit.dart    # cover near 9:16, contain otherwise
        └── reel_comments_sheet.dart, reel_more_sheet.dart
```

- Feeds live for the app's lifetime (returning to the tab resumes in
  place) and start over when the user signs in or out.
- `PageView(allowImplicitScrolling: true)` keeps the visible reel and its
  neighbours built, so at most three video players exist.
- Playback follows `ModalRoute.isCurrentOf`: a pushed page or the sign-in
  sheet pauses it; the feed's own sheets don't.
- The tab is `MainTab.learn` (index 4, appended so older indexes keep their
  meaning) and drawn in the middle of the bar, which turns black on Learn.

## Cross-feature dependencies

- **connect** — comment model and composer, relative time, Discover spaces
- **group_chat** — report sheet and reason wire values
- **group_profile** — space page route, `GroupViewSource.learn`
- **auth** — `LoginDrawer`, `authProvider`
- **core** — Dio client and interceptors, `ProtectedRoutes`, l10n, url opener

## How to make changes (LLM playbook)

### Do

- Keep sizes, colours and timings in `learn_style.dart`; check them against
  the Figma frames.
- Add reel routes to `ApiConfig` and `ProtectedRoutes` (interactions are
  protected; feed, post and comments are optional-auth).
- Update both feeds through `ReelActions` so a change shows everywhere.

### Don't

- Don't add a fourth live player; reuse the pager's keep-alive window.
- Don't block guests from watching.
- Don't show search or a verified tick until the backend provides them.
