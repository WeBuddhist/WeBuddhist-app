# Reels mock server

A local stand-in for the Reels API behind the Learn tab, so the app can be built before the
backend ships it. It follows the RFC in WeBuddhist-Backend PR #1313 (`docs/rfc-reels.md`):
same routes under `/api/v2`, same `ReelDTO`, same error body (`{"detail": {"code", "message"}}`).

## Run

```bash
python3 build_media.py       # once: 13 sample talks -> HLS (1080/720/480/360), MP4, covers
python3 build_carousels.py   # once: 6 Abhidhamma carousels (1-10 slides; 4:5, 3:4, 9:16)
python3 server.py            # http://0.0.0.0:8790/api/v2
```

Needs `ffmpeg`, `cwebp` and ImageMagick 7 (`brew install ffmpeg webp imagemagick`).
The videos come from the Dharma Clipper renders. `clips.json` lists them relative to `CLIPS_DIR`
(default `../dhamma-clipper/studio/out` beside this repo). Media is generated into `media/` and
isn't committed.

In the app's env file set `LEARN_TAB_ENABLED=true` and `REELS_API_BASE_URL` to
`http://localhost:8790/api/v1` (iOS simulator), `http://10.0.2.2:8790/api/v1` (Android emulator) or
`http://<this Mac's LAN IP>:8790/api/v1` (a phone on the same Wi-Fi). Like `BASE_API_URL` it ends
in `/api/v1`; the app reaches the v2 routes from there.

## What it does

| Route | Notes |
|---|---|
| `GET /feed/reels?tab=for_you\|following` | cursor paging, `start_post_id`, `languages`; Following needs sign-in |
| `GET /posts?format=REEL&space_id=…[&view=manage]` | a space's reels; manage adds status and views/saves |
| `GET /posts/{id}` | one reel |
| `POST`/`DELETE`/`GET /posts/{id}/likes` | |
| `PUT`/`DELETE /posts/{id}/saved`, `GET /users/me/saved-reels` | |
| `POST /posts/{id}/shares` | returns `{url, deep_link}` |
| `GET`/`POST /posts/{id}/comments`, `DELETE /comments/{id}` | seeded with a few comments |
| `POST /posts/{id}/reports`, `POST /comments/{id}/reports` | |
| `PUT`/`DELETE /posts/{id}/not-interested` | hides from both tabs |
| `POST /posts/events` | logged to the console |
| `POST`/`DELETE /spaces/{id}/join` | only the two mock spaces |
| `POST /media/uploads/reels`, `PUT /media/uploads/{id}/completion`, `POST /posts` (REEL), `PATCH`/`DELETE /posts/{id}` | uploads go to `/mock-s3/{id}`; a new reel turns READY 8 s after its files arrive (no transcoding: video reels get MP4 only) |

- Any `Authorization: Bearer …` is one signed-in mock user; no header is a guest (401 on interactions).
- State is in memory and resets on restart.
- `GET /posts` without `format=REEL` is a 404: the mock serves reels only.
