#!/usr/bin/env python3
"""Local mock of the Reels API (the Learn tab), for building the app before the backend ships it.

It answers the v2 routes in the Reels RFC (WeBuddhist-Backend PR #1313, docs/rfc-reels.md) with
sample reels, and serves their media (HLS, MP4, covers, carousel images) like the CDN will.
State (likes, saves, comments, joins, not-interested, uploads) lives in memory and resets on restart.

    python3 build_media.py        # once: encode the sample videos
    python3 build_carousels.py    # once: compose the sample carousels
    python3 server.py [--port 8790]

Serves http://<host>:8790/api/v2; the app's REELS_API_BASE_URL is http://<host>:8790/api/v1  (localhost on the iOS simulator,
10.0.2.2 on the Android emulator, this Mac's LAN IP on a phone).

Auth: any `Authorization: Bearer <token>` counts as one signed-in mock user; no header is a guest.
"""
import argparse, base64, json, mimetypes, re, threading, time, uuid
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

HERE = Path(__file__).resolve().parent
MEDIA = HERE / "media"
PREFIX = "/api/v2"
NS = "webuddhist-reels-mock/"
ME = {"id": str(uuid.uuid5(uuid.NAMESPACE_URL, NS + "user/me")), "first_name": "Mock", "last_name": "User",
      "display_name": "Mock User", "email": "mock.user@example.com", "avatar_url": None}
PROCESSING_SECONDS = 8  # a published mock reel goes PROCESSING -> READY after this long

mimetypes.add_type("application/vnd.apple.mpegurl", ".m3u8")
mimetypes.add_type("video/mp2t", ".ts")
mimetypes.add_type("image/webp", ".webp")


def uid(key):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, NS + key))


def now():
    return datetime.now(timezone.utc)


def iso(dt):
    return dt.strftime("%Y-%m-%dT%H:%M:%SZ")


class ApiError(Exception):
    def __init__(self, status, code, message):
        super().__init__(message)
        self.status, self.code, self.message = status, code, message


# ---------------------------------------------------------------- data

SPACES = {
    "lbdfi": {"id": uid("space/lbdfi"), "name": "Tipitaka Chanting Talks",
              "avatar": "spaces/lbdfi.webp", "joined": True},
    "abhidhamma": {"id": uid("space/abhidhamma"), "name": "Abhidhamma Study Circle",
                   "avatar": "spaces/abhidhamma.webp", "joined": False},
}
SPACE_BY_ID = {s["id"]: s for s in SPACES.values()}

LOCK = threading.Lock()
REELS = {}        # id -> reel record
LIKES = {}        # id -> set of user ids (only ME is tracked; base counts are seeded)
SAVES = {}        # id -> saved_at for ME
NOT_INTERESTED = set()
COMMENTS = {}     # reel id -> [comment]
COMMENT_INDEX = {}
UPLOADS = {}      # upload id -> {kind, path, status, space_id, content_type}
EVENTS = []
SESSIONS = {}     # for_you session id -> ordered reel ids


def load_reels():
    base = now() - timedelta(hours=2)
    order = 0
    clips = json.loads((HERE / "clips.json").read_text())["videos"]
    for clip in clips:
        rid = uid_media(clip["key"])
        probe = MEDIA / "reels" / rid / "probe.json"
        if not probe.exists():
            continue
        meta = json.loads(probe.read_text())
        add_seed_reel(rid, clip, "video", meta, None, base - timedelta(hours=order * 7))
        order += 1
    car = HERE / "carousels.json"
    if car.exists():
        for c in json.loads(car.read_text())["carousels"]:
            rid = uid_media(c["key"])
            add_seed_reel(rid, c, "carousel", None, c["images"], base - timedelta(hours=order * 7 - 3))
            order += 1


def uid_media(key):
    # same namespace as build_media.py / build_carousels.py
    return str(uuid.uuid5(uuid.NAMESPACE_URL, f"webuddhist-reels-mock/{key}"))


def add_seed_reel(rid, src, rtype, meta, images, ready_at):
    seed = int(rid[:6], 16)
    REELS[rid] = {
        "id": rid, "type": rtype, "space": src["space"], "caption": src["caption"],
        "language": src.get("language", "EN"), "full_teaching": src.get("full_teaching"),
        "published_at": ready_at, "created_at": ready_at, "ready_at": ready_at,
        "status": "PUBLISHED", "processing_status": "READY", "processing_error": None,
        "video_meta": meta, "images": images, "media_dir": f"reels/{rid}",
        "base_likes": 20 + seed % 480, "base_shares": seed % 60, "views": 300 + seed % 9000,
        "base_saves": seed % 90,
    }
    COMMENTS[rid] = []
    for i, text in enumerate(SEED_COMMENTS[: seed % 4 + 1]):
        add_comment(rid, text, author=SEED_AUTHORS[(seed + i) % len(SEED_AUTHORS)],
                    created=ready_at + timedelta(minutes=13 * (i + 1)), likes=(seed >> i) % 12)


SEED_AUTHORS = [
    {"first_name": "Pema", "last_name": "D.", "display_name": "Pema D."},
    {"first_name": "Anan", "last_name": "S.", "display_name": "Anan S."},
    {"first_name": "Mai", "last_name": "T.", "display_name": "Mai T."},
    {"first_name": "Ravi", "last_name": "K.", "display_name": "Ravi K."},
]
SEED_COMMENTS = ["Sadhu sadhu sadhu 🙏", "I needed this today.", "Saving this to watch again tonight.",
                 "Could the space share the full talk?"]


def add_comment(rid, text, author=None, parent=None, created=None, likes=0):
    cid = str(uuid.uuid4())
    a = dict(author or ME)
    a.setdefault("email", None)
    a.setdefault("avatar_url", None)
    c = {"id": cid, "post_id": rid, "parent_comment_id": parent, "user_email": a.get("email"),
         "user": {k: a.get(k) for k in ("first_name", "last_name", "display_name", "email", "avatar_url")},
         "text": text, "created_at": iso(created or now()), "updated_at": iso(created or now()),
         "like_count": likes, "liked_by_me": False, "_mine": author is None}
    COMMENTS[rid].append(c)
    COMMENT_INDEX[cid] = c
    return c


# ---------------------------------------------------------------- DTOs

def reel_dto(r, host, signed_in, manage=False):
    sp = SPACES[r["space"]]
    media = f"http://{host}/media/{r['media_dir']}"
    likes = r["base_likes"] + (1 if r["id"] in LIKES else 0)
    dto = {
        "id": r["id"], "format": "REEL", "type": r["type"],
        "space": {"id": sp["id"], "name": sp["name"], "avatar_url": f"http://{host}/media/{sp['avatar']}",
                  "is_following": bool(signed_in and sp["joined"])},
        "caption": r["caption"], "original_caption": r["caption"], "language": r["language"],
        "published_at": iso(r["published_at"]), "created_at": iso(r["created_at"]),
        "video": None, "images": None, "full_teaching": None,
        "counts": {"likes": likes, "comments": len(COMMENTS.get(r["id"], [])),
                   "shares": r["base_shares"]},
        "viewer": {"liked": bool(signed_in and r["id"] in LIKES),
                   "saved": bool(signed_in and r["id"] in SAVES)},
    }
    ready = r["processing_status"] == "READY"
    if r["type"] == "video" and ready:
        m = r["video_meta"]
        dto["video"] = {"hls_url": f"{media}/hls/master.m3u8" if r.get("has_hls", True) else None,
                        "mp4_url": f"{media}/1080.mp4", "duration_ms": m["duration_ms"],
                        "width": m["width"], "height": m["height"], "cover_url": f"{media}/cover.webp"}
    if r["type"] == "carousel" and ready:
        dto["images"] = [{"url": f"{media}/{im['file']}", "thumbnail_url": f"{media}/{im['thumb']}",
                          "width": im["width"], "height": im["height"], "alt_text": im.get("alt_text")}
                         for im in r["images"]]
    ft = r.get("full_teaching")
    # A stored full_teaching is not validated; one without a type or title is
    # left out rather than failing every feed that holds the reel.
    if isinstance(ft, dict) and ft.get("type") and ft.get("title"):
        dto["full_teaching"] = {"type": ft["type"], "title": ft["title"], "url": ft.get("url"),
                                "target_id": ft.get("target_id")}
    if manage:
        dto["status"] = r["status"]
        dto["processing_status"] = r["processing_status"]
        dto["processing_error"] = r["processing_error"]
        dto["counts"]["views"] = r["views"]
        dto["counts"]["saves"] = r["base_saves"] + (1 if r["id"] in SAVES else 0)
    return dto


def visible(r):
    return r["status"] == "PUBLISHED" and r["processing_status"] == "READY"


def tick_processing():
    for r in REELS.values():
        if r["processing_status"] == "PROCESSING" and time.time() >= r.get("_ready_after", 0):
            r["processing_status"] = "READY"
            r["ready_at"] = r["published_at"] = now()


# ---------------------------------------------------------------- handlers

def require_auth(ctx):
    if not ctx["signed_in"]:
        raise ApiError(401, "not_authenticated", "Sign in to do this.")


def get_reel(rid, manage=False):
    r = REELS.get(rid)
    if not r or (not manage and not visible(r)):
        raise ApiError(404, "not_found", "Reel not found")
    return r


def enc_cursor(d):
    return base64.urlsafe_b64encode(json.dumps(d).encode()).decode()


def dec_cursor(s):
    try:
        return json.loads(base64.urlsafe_b64decode(s.encode()))
    except Exception:
        raise ApiError(422, "invalid_cursor", "cursor is not valid")


def h_feed(ctx):
    q = ctx["q"]
    tab = q.get("tab", "for_you")
    limit = max(1, min(30, int(q.get("limit", 10))))
    langs = {x.strip().upper() for x in q["languages"].split(",")} if q.get("languages") else None
    if tab not in ("for_you", "following"):
        raise ApiError(422, "invalid_tab", "tab must be for_you or following")
    if tab == "following":
        require_auth(ctx)
    cur = dec_cursor(q["cursor"]) if q.get("cursor") else None
    if cur:
        ids = SESSIONS.get(cur["s"])
        if ids is None:
            raise ApiError(422, "invalid_cursor", "feed session expired")
        sid, off = cur["s"], cur["o"]
    else:
        cands = [r for r in REELS.values() if visible(r) and r["id"] not in NOT_INTERESTED
                 and (not langs or r["language"] in langs)]
        if tab == "following":
            cands = [r for r in cands if SPACES[r["space"]]["joined"]]
            cands.sort(key=lambda r: (r["ready_at"], r["id"]), reverse=True)
        else:
            seed = uuid.uuid4().hex
            cands.sort(key=lambda r: (r["base_likes"] * (1.5 if SPACES[r["space"]]["joined"] else 1))
                       * (0.85 + (int(uuid.uuid5(uuid.NAMESPACE_URL, r["id"] + seed).hex[:4], 16) % 300) / 1000),
                       reverse=True)
        ids = [r["id"] for r in cands]
        start = q.get("start_post_id")
        if tab == "for_you" and start in REELS and visible(REELS[start]):
            ids = [start] + [i for i in ids if i != start]
        sid, off = uuid.uuid4().hex, 0
        SESSIONS[sid] = ids
    page = ids[off: off + limit]
    nxt = enc_cursor({"s": sid, "o": off + limit}) if off + limit < len(ids) else None
    reels = [reel_dto(REELS[i], ctx["host"], ctx["signed_in"]) for i in page if i in REELS]
    return 200, {"reels": reels, "next_cursor": nxt}


def h_list_posts(ctx):
    q = ctx["q"]
    if q.get("format", "POST").upper() != "REEL":
        raise ApiError(404, "mock_reels_only", "This mock serves reels only (format=REEL).")
    manage = q.get("view") == "manage"
    if manage:
        require_auth(ctx)
    skip, limit = int(q.get("skip", 0)), max(1, min(100, int(q.get("limit", 20))))
    rs = [r for r in REELS.values() if (manage or visible(r))
          and (not q.get("space_id") or SPACES[r["space"]]["id"] == q["space_id"])]
    rs.sort(key=lambda r: (r["published_at"], r["id"]), reverse=True)
    return 200, {"reels": [reel_dto(r, ctx["host"], ctx["signed_in"], manage) for r in rs[skip: skip + limit]],
                 "skip": skip, "limit": limit, "total": len(rs)}


def h_get_post(ctx, rid):
    manage = ctx["q"].get("view") == "manage"
    return 200, reel_dto(get_reel(rid, manage), ctx["host"], ctx["signed_in"], manage)


def h_like(ctx, rid):
    require_auth(ctx)
    r = get_reel(rid)
    m = ctx["method"]
    if m == "POST":
        is_new = rid not in LIKES
        LIKES.setdefault(rid, set()).add(ME["id"])
        return 200, {"post_id": rid, "user_id": ME["id"], "liked": True,
                     "like_count": r["base_likes"] + 1, "created_at": iso(now()), "is_new": is_new}
    if m == "DELETE":
        LIKES.pop(rid, None)
        return 204, None
    likers = [{"user_id": ME["id"], **{k: ME[k] for k in ("first_name", "last_name", "display_name", "avatar_url")},
               "created_at": iso(now())}] if rid in LIKES else []
    return 200, {"likes": likers, "skip": 0, "limit": 20, "total": len(likers)}


def h_saved(ctx, rid):
    require_auth(ctx)
    get_reel(rid)
    if ctx["method"] == "PUT":
        SAVES.setdefault(rid, now())
    else:
        SAVES.pop(rid, None)
    return 204, None


def h_saved_list(ctx):
    require_auth(ctx)
    q = ctx["q"]
    limit = max(1, min(30, int(q.get("limit", 20))))
    off = dec_cursor(q["cursor"])["o"] if q.get("cursor") else 0
    ids = [i for i, _ in sorted(SAVES.items(), key=lambda kv: kv[1], reverse=True)
           if i in REELS and visible(REELS[i])]
    page = ids[off: off + limit]
    nxt = enc_cursor({"o": off + limit}) if off + limit < len(ids) else None
    return 200, {"reels": [reel_dto(REELS[i], ctx["host"], True) for i in page], "next_cursor": nxt}


def h_share(ctx, rid):
    require_auth(ctx)
    r = get_reel(rid)
    r["base_shares"] += 1
    return 200, {"url": f"https://webuddhist.com/r/{rid[:8]}", "deep_link": f"webuddhist://reels/{rid}"}


def h_comments(ctx, rid):
    get_reel(rid)
    if ctx["method"] == "POST":
        require_auth(ctx)
        text = (ctx["body"] or {}).get("text", "").strip()
        if not text:
            raise ApiError(422, "empty_comment", "text is required")
        c = add_comment(rid, text, parent=(ctx["body"] or {}).get("parent_comment_id"))
        return 201, strip(c)
    q = ctx["q"]
    skip, limit = int(q.get("skip", 0)), int(q.get("limit", 20))
    cs = sorted(COMMENTS[rid], key=lambda c: c["created_at"], reverse=True)
    return 200, {"comments": [strip(c) for c in cs[skip: skip + limit]], "skip": skip, "limit": limit,
                 "total": len(cs)}


def strip(c):
    return {k: v for k, v in c.items() if not k.startswith("_")}


def h_delete_comment(ctx, cid):
    require_auth(ctx)
    c = COMMENT_INDEX.get(cid)
    if not c:
        raise ApiError(404, "not_found", "Comment not found")
    if not c["_mine"]:
        raise ApiError(403, "forbidden", "Only the author or a space admin can delete this comment.")
    COMMENTS[c["post_id"]].remove(c)
    del COMMENT_INDEX[cid]
    return 204, None


def h_report(ctx, _id):
    require_auth(ctx)
    return 204, None


def h_not_interested(ctx, rid):
    require_auth(ctx)
    get_reel(rid, manage=True)
    (NOT_INTERESTED.add if ctx["method"] == "PUT" else NOT_INTERESTED.discard)(rid)
    return 204, None


def h_events(ctx):
    evs = (ctx["body"] or {}).get("events", [])
    if len(evs) > 100:
        raise ApiError(422, "too_many_events", "A batch holds at most 100 events.")
    for e in evs:
        EVENTS.append(e)
        r = REELS.get(e.get("post_id"))
        if r and e.get("type") == "engaged_view":
            r["views"] += 1
    print(f"  events: {', '.join(e.get('type', '?') for e in evs)}", flush=True)
    return 204, None


def h_join(ctx, space_id):
    require_auth(ctx)
    sp = SPACE_BY_ID.get(space_id)
    if not sp:
        raise ApiError(404, "not_found", "Space not found (only mock spaces can be joined here)")
    sp["joined"] = ctx["method"] == "POST"
    return (200, {"space_id": space_id, "joined": True}) if sp["joined"] else (204, None)


# --- publishing

UPLOAD_LIMITS = {"video": (300 * 1024 * 1024, {"video/mp4", "video/quicktime"}),
                 "cover": (16 * 1024 * 1024, {"image/jpeg", "image/png", "image/webp"}),
                 "image": (16 * 1024 * 1024, {"image/jpeg", "image/png", "image/webp", "image/heic"})}


def h_upload_targets(ctx):
    require_auth(ctx)
    b = ctx["body"] or {}
    if b.get("space_id") not in SPACE_BY_ID:
        raise ApiError(403, "forbidden", "You can't create content in this space.")
    files = b.get("files") or []
    kinds = [f.get("kind") for f in files]
    if not files:
        raise ApiError(422, "no_media", "Add a video or at least one image.")
    if "video" in kinds and "image" in kinds:
        raise ApiError(422, "mixed_media", "A reel is one video or a set of images, not both.")
    if kinds.count("image") > 10:
        raise ApiError(422, "too_many_images", "A carousel can have at most 10 images.")
    out = []
    for f in files:
        lim = UPLOAD_LIMITS.get(f.get("kind"))
        if not lim:
            raise ApiError(422, "unsupported_format", f"Unknown kind {f.get('kind')}")
        if f.get("content_type") not in lim[1]:
            raise ApiError(422, "unsupported_format", f"{f.get('content_type')} isn't allowed for {f['kind']}.")
        if int(f.get("size_bytes", 0)) > lim[0]:
            raise ApiError(422, "file_too_large", f"That file is over the {lim[0] // 1048576} MB limit.")
        up = str(uuid.uuid4())
        ext = Path(f.get("filename", "")).suffix.lower() or mimetypes.guess_extension(f["content_type"]) or ""
        UPLOADS[up] = {"kind": f["kind"], "status": "PENDING", "space_id": b["space_id"],
                       "content_type": f["content_type"], "path": MEDIA / "uploads" / f"{up}{ext}"}
        out.append({"upload_id": up, "kind": f["kind"], "url": f"http://{ctx['host']}/mock-s3/{up}",
                    "fields": {"key": f"uploads/{up}{ext}"}, "max_bytes": lim[0],
                    "expires_at": iso(now() + timedelta(hours=24))})
    return 200, {"uploads": out}


def h_upload_completion(ctx, up):
    require_auth(ctx)
    u = UPLOADS.get(up)
    if not u:
        raise ApiError(404, "unknown_upload", "Upload not found")
    if not u["path"].exists():
        raise ApiError(409, "upload_missing", "The file hasn't arrived yet.")
    u["status"] = "UPLOADED"
    for r in REELS.values():
        if up in r.get("_uploads", []) and all(UPLOADS[x]["status"] == "UPLOADED" for x in r["_uploads"]):
            if r["processing_status"] == "UPLOADING":
                r["processing_status"] = "PROCESSING"
                r["_ready_after"] = time.time() + PROCESSING_SECONDS
    return 204, None


def h_create_post(ctx):
    require_auth(ctx)
    b = ctx["body"] or {}
    if str(b.get("format", "POST")).upper() != "REEL":
        raise ApiError(404, "mock_reels_only", "This mock serves reels only (format=REEL).")
    sp = SPACE_BY_ID.get(b.get("space_id"))
    if not sp:
        raise ApiError(403, "forbidden", "You can't create content in this space.")
    if len(b.get("caption") or "") > 2200:
        raise ApiError(422, "caption_too_long", "Captions can be at most 2,200 characters.")
    if not b.get("language"):
        raise ApiError(422, "unknown_language", "language is required")
    media = b.get("media") or []
    ups = [UPLOADS.get(m.get("upload_id")) for m in media]
    if not media:
        raise ApiError(422, "no_media", "Add a video or at least one image.")
    if any(u is None for u in ups):
        raise ApiError(422, "unknown_upload", "One of the uploads doesn't exist.")
    kinds = {u["kind"] for u in ups}
    if len(kinds) > 1 or kinds == {"cover"}:
        raise ApiError(422, "mixed_media", "A reel is one video or a set of images, not both.")
    rtype = "video" if kinds == {"video"} else "carousel"
    if rtype == "video" and len(media) != 1:
        raise ApiError(422, "mixed_media", "A video reel has exactly one video.")
    if rtype == "carousel" and b.get("cover"):
        raise ApiError(422, "cover_on_carousel", "Carousels don't take a cover.")
    rid = str(uuid.uuid4())
    d = MEDIA / "reels" / rid
    d.mkdir(parents=True, exist_ok=True)
    ids = [m["upload_id"] for m in media]
    cover = (b.get("cover") or {}).get("upload_id")
    if cover:
        ids.append(cover)
    images, meta = None, None
    if rtype == "carousel":
        images = []
        for i, m in enumerate(media):
            images.append({"file": f"_upload_{i}", "thumb": f"_upload_{i}", "width": 1080, "height": 1350,
                           "alt_text": m.get("alt_text"), "_upload": m["upload_id"]})
    else:
        meta = {"width": 1080, "height": 1920, "duration_ms": 0, "fps": 30}
    REELS[rid] = {"id": rid, "type": rtype, "space": next(k for k, v in SPACES.items() if v is sp),
                  "caption": b.get("caption") or "", "language": b["language"],
                  "full_teaching": b.get("full_teaching"), "published_at": now(), "created_at": now(),
                  "ready_at": now(), "status": "PUBLISHED", "processing_status": "UPLOADING",
                  "processing_error": None, "video_meta": meta, "images": images, "media_dir": f"reels/{rid}",
                  "base_likes": 0, "base_shares": 0, "views": 0, "base_saves": 0, "_uploads": ids,
                  "has_hls": False, "_cover_upload": cover}
    COMMENTS[rid] = []
    for x in ids:
        UPLOADS[x]["status"] = "ATTACHED" if UPLOADS[x]["status"] == "PENDING" else UPLOADS[x]["status"]
    if all(UPLOADS[x]["path"].exists() for x in ids):
        REELS[rid]["processing_status"] = "PROCESSING"
        REELS[rid]["_ready_after"] = time.time() + PROCESSING_SECONDS
        for x in ids:
            UPLOADS[x]["status"] = "UPLOADED"
    link_uploaded_media(REELS[rid])
    return 201, reel_dto(REELS[rid], ctx["host"], True, manage=True)


def link_uploaded_media(r):
    """No transcoding here: point the reel's media files at the uploaded originals."""
    d = MEDIA / r["media_dir"]
    for x in r["_uploads"]:
        u = UPLOADS[x]
        if not u["path"].exists():
            continue
        if u["kind"] == "video":
            target = d / "1080.mp4"
        elif u["kind"] == "cover":
            target = d / "cover.webp"
        else:
            i = next(n for n, im in enumerate(r["images"]) if im["_upload"] == x)
            target = d / f"image_{i}{u['path'].suffix}"
            r["images"][i]["file"] = r["images"][i]["thumb"] = target.name
        if not target.exists():
            target.symlink_to(u["path"])


def h_patch_post(ctx, rid):
    require_auth(ctx)
    r = get_reel(rid, manage=True)
    b = ctx["body"] or {}
    if "format" in b:
        raise ApiError(422, "unknown_format", "A reel's format can't change.")
    for k in ("caption", "language", "full_teaching", "status"):
        if k in b:
            r[k] = b[k]
    return 200, reel_dto(r, ctx["host"], True, manage=True)


def h_delete_post(ctx, rid):
    require_auth(ctx)
    get_reel(rid, manage=True)
    del REELS[rid]
    # Drop what pointed at it, so the saved list and likes don't hit a gone reel.
    SAVES.pop(rid, None)
    LIKES.pop(rid, None)
    for c in COMMENTS.pop(rid, []):
        COMMENT_INDEX.pop(c["id"], None)
    NOT_INTERESTED.discard(rid)
    return 204, None


ROUTES = [
    ("GET", r"/feed/reels", h_feed),
    ("GET", r"/posts", h_list_posts),
    ("POST", r"/posts", h_create_post),
    ("POST", r"/posts/events", h_events),
    ("GET", r"/posts/([0-9a-f-]{36})", h_get_post),
    ("PATCH", r"/posts/([0-9a-f-]{36})", h_patch_post),
    ("DELETE", r"/posts/([0-9a-f-]{36})", h_delete_post),
    ("GET|POST|DELETE", r"/posts/([0-9a-f-]{36})/likes", h_like),
    ("PUT|DELETE", r"/posts/([0-9a-f-]{36})/saved", h_saved),
    ("POST", r"/posts/([0-9a-f-]{36})/shares", h_share),
    ("GET|POST", r"/posts/([0-9a-f-]{36})/comments", h_comments),
    ("POST", r"/posts/([0-9a-f-]{36})/reports", h_report),
    ("PUT|DELETE", r"/posts/([0-9a-f-]{36})/not-interested", h_not_interested),
    ("DELETE", r"/comments/([0-9a-f-]{36})", h_delete_comment),
    ("POST", r"/comments/([0-9a-f-]{36})/reports", h_report),
    ("GET", r"/users/me/saved-reels", h_saved_list),
    ("POST|DELETE", r"/spaces/([0-9a-f-]{36})/join", h_join),
    ("POST", r"/media/uploads/reels", h_upload_targets),
    ("PUT", r"/media/uploads/([0-9a-f-]{36})/completion", h_upload_completion),
]


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version = "ReelsMock/1"

    def log_message(self, fmt, *args):
        print(f"{self.command} {self.path.split('?')[0][:90]} -> {args[1] if len(args) > 1 else ''}", flush=True)

    def do_GET(self):
        self.dispatch()

    def do_HEAD(self):
        self.dispatch()

    do_POST = do_PUT = do_PATCH = do_DELETE = do_GET

    def do_OPTIONS(self):
        self.send(204, None)

    def dispatch(self):
        url = urlparse(self.path)
        try:
            if url.path.startswith("/media/"):
                return self.static(url.path[len("/media/"):])
            if url.path.startswith("/mock-s3/") and self.command in ("POST", "PUT"):
                return self.receive_upload(url.path.rsplit("/", 1)[1])
            if not url.path.startswith(PREFIX):
                raise ApiError(404, "not_found", "Not Found")
            path = url.path[len(PREFIX):].rstrip("/") or "/"
            length = int(self.headers.get("Content-Length") or 0)
            raw = self.rfile.read(length) if length else b""
            body = json.loads(raw) if raw and "json" in (self.headers.get("Content-Type") or "") else None
            auth = self.headers.get("Authorization") or ""
            ctx = {"method": self.command, "q": {k: v[-1] for k, v in parse_qs(url.query).items()},
                   "body": body, "host": self.headers.get("Host", "localhost:8790"),
                   "signed_in": auth.lower().startswith("bearer ") and len(auth) > 7}
            for methods, pattern, fn in ROUTES:
                m = re.fullmatch(pattern, path)
                if m and self.command in methods.split("|"):
                    with LOCK:
                        tick_processing()
                        status, payload = fn(ctx, *m.groups())
                    return self.send(status, payload)
            raise ApiError(404, "not_found", "Not Found")
        except ApiError as e:
            self.send(e.status, {"detail": {"code": e.code, "message": e.message}})
        except (ValueError, KeyError) as e:
            self.send(422, {"detail": {"code": "invalid_request", "message": str(e)}})

    def send(self, status, payload, ctype="application/json"):
        data = b"" if payload is None else json.dumps(payload, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "*")
        self.send_header("Access-Control-Allow-Methods", "GET,POST,PUT,PATCH,DELETE,OPTIONS")
        if data:
            self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(data)

    def static(self, rel):
        p = (MEDIA / rel).resolve()
        if MEDIA.resolve() not in p.parents or not p.is_file():
            raise ApiError(404, "not_found", "Not Found")
        size = p.stat().st_size
        start, end = 0, size - 1
        rng = self.headers.get("Range")
        m = re.match(r"bytes=(\d*)-(\d*)", rng or "")
        if m:
            if m.group(1):
                start = int(m.group(1))
                end = int(m.group(2)) if m.group(2) else end
            else:
                start = size - int(m.group(2))
            end = min(end, size - 1)
        self.send_response(206 if m else 200)
        self.send_header("Content-Type", mimetypes.guess_type(p.name)[0] or "application/octet-stream")
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Cache-Control", "public, max-age=3600")
        if m:
            self.send_header("Content-Range", f"bytes {start}-{end}/{size}")
        self.send_header("Content-Length", str(end - start + 1))
        self.end_headers()
        if self.command == "HEAD":
            return
        with open(p, "rb") as f:
            f.seek(start)
            left = end - start + 1
            while left > 0:
                chunk = f.read(min(1 << 16, left))
                if not chunk:
                    break
                try:
                    self.wfile.write(chunk)
                except (BrokenPipeError, ConnectionResetError):
                    return
                left -= len(chunk)

    def receive_upload(self, up):
        u = UPLOADS.get(up)
        if not u:
            raise ApiError(404, "unknown_upload", "Upload not found")
        length = int(self.headers.get("Content-Length") or 0)
        data = self.rfile.read(length)
        ctype = self.headers.get("Content-Type") or ""
        if ctype.startswith("multipart/form-data"):  # presigned POST form: keep only the file part
            boundary = ctype.split("boundary=")[-1].encode()
            for part in data.split(b"--" + boundary):
                head, _, content = part.partition(b"\r\n\r\n")
                if b'name="file"' in head:
                    data = content[:-2] if content.endswith(b"\r\n") else content
        u["path"].parent.mkdir(parents=True, exist_ok=True)
        u["path"].write_bytes(data)
        with LOCK:
            for r in REELS.values():
                if up in r.get("_uploads", []):
                    link_uploaded_media(r)
        self.send(204, None)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8790)
    ap.add_argument("--host", default="0.0.0.0")
    a = ap.parse_args()
    load_reels()
    print(f"Reels mock: {len(REELS)} reels in {len(SPACES)} spaces on http://{a.host}:{a.port}{PREFIX}", flush=True)
    ThreadingHTTPServer((a.host, a.port), Handler).serve_forever()


if __name__ == "__main__":
    main()
