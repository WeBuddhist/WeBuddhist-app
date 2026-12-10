#!/usr/bin/env python3
"""Compose the sample carousel reels: short Abhidhamma lines (Pāli term + an English gloss written
for this mock) set over a background image.

Backgrounds: backgrounds/<name>.png|jpg|webp if present (AI-generated art goes there), otherwise a
soft gradient. Every allowed carousel shape is covered: 4:5, 3:4 and 9:16, from 1 to 10 slides.
Output: media/reels/<reel_id>/slide_NN.webp (1080 wide), thumb_NN.webp (360 wide), share.jpg,
plus carousels.json (read by server.py) and the space avatars in media/spaces/.

Usage: python3 build_carousels.py   (needs ImageMagick 7 `magick` and `cwebp`)
"""
import json, subprocess, sys, uuid
from pathlib import Path

HERE = Path(__file__).resolve().parent
MEDIA = HERE / "media"
BG_DIR = HERE / "backgrounds"
SERIF = "Iowan-Old-Style-Roman"
SERIF_BOLD = "Iowan-Old-Style-Bold"
SERIF_ITALIC = "Iowan-Old-Style-Italic"
SIZES = {"4:5": (1080, 1350), "3:4": (1080, 1440), "9:16": (1080, 1920)}
GRADIENTS = {  # fallback when there's no AI background
    "lotus-pond": ("#1f3b3a", "#c9a46a"), "dawn-stupa": ("#2b1d3a", "#e7a86b"),
    "candle-shrine": ("#1b1410", "#b5652b"), "mountain-monastery": ("#17283b", "#9fb7c9"),
    "bodhi-leaves": ("#13261a", "#8fae5d"), "still-water": ("#0f1c2a", "#6f8fa8"),
}

CAROUSELS = [
    {"key": "car-four-realities", "shape": "4:5", "bg": "lotus-pond",
     "caption": "The Abhidhamma names only four things as ultimately real. Everything else we "
                "experience is built from these.\n\nSwipe through the four.",
     "slides": [("Abhidhammattha Saṅgaha", "Four things are ultimately real", "Chapter 1"),
                ("Citta", "Consciousness: the bare knowing of an object", None),
                ("Cetasika", "Mental factors: fifty-two qualities that arise together with mind", None),
                ("Rūpa", "Matter: twenty-eight kinds of material phenomena", None),
                ("Nibbāna", "The unconditioned: the cooling of craving", None)]},
    {"key": "car-matika", "shape": "9:16", "bg": "dawn-stupa",
     "caption": "How does the Abhidhamma begin? With three short lines that sort every state of mind.",
     "slides": [("Kusalā dhammā", "States that are wholesome", None),
                ("Akusalā dhammā", "States that are unwholesome", None),
                ("Abyākatā dhammā", "States that are neither", None),
                ("Dhammasaṅgaṇī", "The opening lines of the first book of the Abhidhamma Piṭaka", None)]},
    {"key": "car-universals", "shape": "3:4", "bg": "candle-shrine",
     "caption": "Seven mental factors are present in every single moment of consciousness, wholesome "
                "or not. Which one do you notice most?",
     "slides": [("Sabbacittasādhāraṇa", "Seven factors in every moment of mind", None),
                ("Phassa", "Contact: mind meets its object", None),
                ("Vedanā", "Feeling: pleasant, painful or neutral", None),
                ("Saññā", "Perception: recognising and marking", None),
                ("Cetanā", "Volition: the intention that organises the rest", None),
                ("Ekaggatā", "One-pointedness: resting on one object", None),
                ("Jīvitindriya", "Life faculty: keeping the others alive", None),
                ("Manasikāra", "Attention: turning the mind towards the object", None)]},
    {"key": "car-beautiful", "shape": "9:16", "bg": "mountain-monastery",
     "caption": "Some qualities arise in every beautiful state of mind. Here are nine of them, "
                "one per slide.",
     "slides": [("Sobhana cetasika", "The beautiful mind", "Nine of the factors in every beautiful state"),
                ("Saddhā", "Faith: confidence that settles the mind", None),
                ("Sati", "Mindfulness: not forgetting what is present", None),
                ("Hiri", "Moral shame: recoiling from wrong out of self-respect", None),
                ("Ottappa", "Moral dread: recoiling from wrong out of care for others", None),
                ("Alobha", "Non-greed: the mind that lets go", None),
                ("Adosa", "Non-hatred: the mind of goodwill", None),
                ("Tatramajjhattatā", "Balance: the mind that holds things evenly", None),
                ("Passaddhi", "Tranquillity: the settling of agitation", None),
                ("Lahutā", "Lightness: the mind without heaviness", None)]},
    {"key": "car-conditions", "shape": "4:5", "bg": "bodhi-leaves",
     "caption": "The Paṭṭhāna, the last book of the Abhidhamma, maps how every state depends on others. "
                "Three of its twenty-four conditions:",
     "slides": [("Paṭṭhāna", "How things depend on each other", "The book of conditional relations"),
                ("Hetu paccayo", "Root condition: like a root holding up a tree", None),
                ("Ārammaṇa paccayo", "Object condition: mind arises leaning on an object", None),
                ("Adhipati paccayo", "Predominance condition: one factor leads the rest", None),
                ("Twenty-four conditions", "Nothing arises alone", None)]},
    {"key": "car-mind-moment", "shape": "9:16", "bg": "still-water",
     "caption": "One moment of mind, in three phases.",
     "slides": [("Uppāda · ṭhiti · bhaṅga", "A moment of mind arises, stands and dissolves", None)]},
]


def reel_id(key):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, f"webuddhist-reels-mock/{key}"))


def run(cmd):
    try:
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    except subprocess.CalledProcessError as e:
        # The tool's own message (a missing font, a bad path) is the useful part.
        sys.exit(f"{cmd[0]} failed ({e.returncode}):\n{e.stderr}")


def background(name, w, h, out):
    for ext in ("png", "jpg", "jpeg", "webp"):
        src = BG_DIR / f"{name}.{ext}"
        if src.exists():
            run(["magick", str(src), "-resize", f"{w}x{h}^", "-gravity", "center", "-extent", f"{w}x{h}",
                 str(out)])
            return
    a, b = GRADIENTS[name]
    run(["magick", "-size", f"{w}x{h}", f"gradient:{a}-{b}", "-rotate", "0", str(out)])


def slide(bg, w, h, kicker, line, note, index, total, out):
    pad = 96
    tw = w - 2 * pad
    cmd = ["magick", str(bg),
           # darken for legibility
           "(", "-size", f"{w}x{h}", "gradient:#00000040-#000000a6", ")", "-compose", "over", "-composite",
           "-gravity", "center",
           "(", "-background", "none", "-fill", "#f3e6cc", "-font", SERIF_ITALIC, "-pointsize", "54",
           "-size", f"{tw}x", f"caption:{kicker}", ")", "-geometry", f"+0-{int(h * 0.14)}",
           "-compose", "over", "-composite",
           "(", "-background", "none", "-fill", "white", "-font", SERIF_BOLD, "-pointsize", "76",
           "-interline-spacing", "8", "-size", f"{tw}x", f"caption:{line}", ")", "-geometry", "+0+40",
           "-compose", "over", "-composite"]
    if note:
        cmd += ["(", "-background", "none", "-fill", "#e8dcc4", "-font", SERIF, "-pointsize", "40",
                "-size", f"{tw}x", f"caption:{note}", ")", "-geometry", f"+0+{int(h * 0.2)}",
                "-compose", "over", "-composite"]
    if total > 1:
        cmd += ["-gravity", "southeast", "-fill", "#ffffffb3", "-font", SERIF, "-pointsize", "34",
                "-annotate", "+56+56", f"{index}/{total}"]
    cmd += [str(out)]
    run(cmd)


def avatar(letter, colors, out):
    a, b = colors
    run(["magick", "-size", "256x256", f"gradient:{a}-{b}", "-gravity", "center", "-fill", "white",
         "-font", SERIF_BOLD, "-pointsize", "130", "-annotate", "+0+6", letter, str(out)])


def webp(src, out, width):
    run(["cwebp", "-quiet", "-q", "84", "-resize", str(width), "0", str(src), "-o", str(out)])


def main():
    (MEDIA / "spaces").mkdir(parents=True, exist_ok=True)
    for key, letter, colors in [("lbdfi", "T", ("#5a2d0c", "#c27c2c")),
                                ("abhidhamma", "A", ("#1f3b3a", "#5f8f7a"))]:
        png = MEDIA / "spaces" / f"{key}.png"
        avatar(letter, colors, png)
        webp(png, MEDIA / "spaces" / f"{key}.webp", 256)
        png.unlink()
    out = []
    for c in CAROUSELS:
        rid = reel_id(c["key"])
        d = MEDIA / "reels" / rid
        d.mkdir(parents=True, exist_ok=True)
        w, h = SIZES[c["shape"]]
        bg = d / "_bg.png"
        background(c["bg"], w, h, bg)
        images = []
        for i, (kicker, line, note) in enumerate(c["slides"], 1):
            png = d / f"_slide_{i:02d}.png"
            slide(bg, w, h, kicker, line, note, i, len(c["slides"]), png)
            webp(png, d / f"slide_{i:02d}.webp", w)
            webp(png, d / f"thumb_{i:02d}.webp", 360)
            if i == 1:
                run(["magick", str(png), "-quality", "85", str(d / "share.jpg")])
            png.unlink()
            images.append({"file": f"slide_{i:02d}.webp", "thumb": f"thumb_{i:02d}.webp", "width": w,
                           "height": h, "alt_text": f"{kicker}. {line}." + (f" {note}." if note else "")})
        bg.unlink()
        out.append({"key": c["key"], "space": "abhidhamma", "language": "EN", "caption": c["caption"],
                    "full_teaching": None, "images": images})
        print(f"{c['key']} -> {rid} ({len(images)} slides, {c['shape']}, "
              f"{'AI' if any((BG_DIR / (c['bg'] + '.' + e)).exists() for e in ('png', 'jpg', 'jpeg', 'webp')) else 'gradient'} background)")
    (HERE / "carousels.json").write_text(json.dumps({"carousels": out}, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main()
