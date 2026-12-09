#!/usr/bin/env python3
"""Build sample reel media in the shape the Reels RFC (WeBuddhist-Backend PR #1313) serves.

For each video clip: HLS at 1080p/720p/480p/360p (H.264 High + AAC 48 kHz, 2 s segments,
a keyframe every 2 s), a 1080p fast-start MP4 fallback, and a cover (WebP + JPEG).
Output: media/reels/<reel_id>/{hls/master.m3u8, 1080.mp4, cover.webp, cover.jpg}.

Usage: python3 build_media.py   (needs ffmpeg/ffprobe and cwebp; skips reels already built)
"""
import json
import os, subprocess, sys, uuid
from pathlib import Path

HERE = Path(__file__).resolve().parent
CLIPS = HERE / "clips.json"
# Where the Dharma Clipper renders live; clips.json paths are relative to it.
CLIPS_DIR = Path(os.environ.get("CLIPS_DIR", HERE.parent.parent.parent / "dhamma-clipper" / "studio" / "out"))
OUT = HERE / "media" / "reels"
LEVELS = [(1080, 1920, "5000k"), (720, 1280, "2800k"), (480, 854, "1400k"), (360, 640, "800k")]


def reel_id(key: str) -> str:
    return str(uuid.uuid5(uuid.NAMESPACE_URL, f"webuddhist-reels-mock/{key}"))


def run(cmd):
    try:
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    except subprocess.CalledProcessError as e:
        sys.exit(f"{cmd[0]} failed ({e.returncode}):\n{e.stderr}")


def probe(src):
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                          "stream=width,height,r_frame_rate:format=duration", "-of", "json", src],
                         check=True, capture_output=True, text=True).stdout
    d = json.loads(out)
    s = d["streams"][0]
    num, den = s["r_frame_rate"].split("/")
    return {"width": s["width"], "height": s["height"], "fps": round(int(num) / int(den)),
            "duration_ms": int(float(d["format"]["duration"]) * 1000)}


def build(clip):
    rid = reel_id(clip["key"])
    dest = OUT / rid
    # probe.json is written last, so it marks a reel that finished building.
    if (dest / "probe.json").exists():
        return rid, json.loads((dest / "probe.json").read_text())
    (dest / "hls").mkdir(parents=True, exist_ok=True)
    src = str(CLIPS_DIR / clip["src"])
    meta = probe(src)
    gop = str(meta["fps"] * 2)
    master = ["#EXTM3U", "#EXT-X-VERSION:6", "#EXT-X-INDEPENDENT-SEGMENTS"]
    for w, h, br in LEVELS:
        level = dest / "hls" / f"{h if w >= h else w}p"
        level.mkdir(exist_ok=True)
        run(["ffmpeg", "-y", "-i", src,
             "-vf", f"scale={w}:{h}:force_original_aspect_ratio=decrease,pad={w}:{h}:(ow-iw)/2:(oh-ih)/2",
             "-c:v", "libx264", "-profile:v", "high", "-preset", "veryfast", "-b:v", br,
             "-maxrate", br, "-bufsize", str(int(br[:-1]) * 2) + "k",
             "-g", gop, "-keyint_min", gop, "-sc_threshold", "0",
             "-c:a", "aac", "-ar", "48000", "-b:a", "128k",
             "-f", "hls", "-hls_time", "2", "-hls_playlist_type", "vod",
             "-hls_flags", "independent_segments",
             "-hls_segment_filename", str(level / "seg_%03d.ts"), str(level / "index.m3u8")])
        bw = int(br[:-1]) * 1000 + 128000
        master += [f"#EXT-X-STREAM-INF:BANDWIDTH={bw},RESOLUTION={w}x{h},CODECS=\"avc1.640028,mp4a.40.2\"",
                   f"{level.name}/index.m3u8"]
    run(["ffmpeg", "-y", "-i", src, "-c", "copy", "-movflags", "+faststart", str(dest / "1080.mp4")])
    offset = clip.get("cover_offset_s", 1.0)
    run(["ffmpeg", "-y", "-ss", str(offset), "-i", src, "-frames:v", "1", "-vf", "thumbnail=30",
         str(dest / "cover.jpg")])
    run(["cwebp", "-quiet", "-q", "82", str(dest / "cover.jpg"), "-o", str(dest / "cover.webp")])
    (dest / "hls" / "master.m3u8").write_text("\n".join(master) + "\n")
    (dest / "probe.json").write_text(json.dumps(meta))
    return rid, meta


def main():
    clips = json.loads(CLIPS.read_text())["videos"]
    for i, clip in enumerate(clips, 1):
        rid, meta = build(clip)
        print(f"[{i}/{len(clips)}] {clip['key']} -> {rid} ({meta['duration_ms'] // 1000}s)", flush=True)


if __name__ == "__main__":
    sys.exit(main())
