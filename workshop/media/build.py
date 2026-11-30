#!/usr/bin/env python3
"""Build Steam Workshop covers and 16:9 showcase slides for Convenience Tools.

Outputs generated artifacts into `target/workshop-media/` so only clean source
images and this script are tracked in Git.
"""

from __future__ import annotations

from pathlib import Path
import tomllib
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
IMAGES = ROOT / "docs" / "images"
COVER_SRC = ROOT / "mod" / "thumbnail.png"
OUT = ROOT / "target" / "workshop-media"

# Palette unified with Harmony's flagship Workshop media.
BG_TOP = (13, 21, 32)
BG_BOT = (21, 33, 48)
CARD_BG = (25, 38, 54)
CARD_BG_ALT = (20, 31, 45)
CARD_BORDER = (52, 74, 98)
TEAL = (68, 190, 174)
TEAL_DARK = (24, 72, 68)
GOLD = (218, 179, 102)
GOLD_SOFT = (182, 149, 86)
TEXT_PRIMARY = (244, 238, 227)
TEXT_MUTED = (158, 177, 196)


def load_ids() -> tuple[str, str, str]:
    data = tomllib.loads((ROOT / "workshop" / "item.toml").read_text(encoding="utf-8"))
    pub = int(data.get("published_file_id", 0))
    beta = int(data.get("beta_published_file_id", 0))
    req_pub = int(data.get("required_public_item", 0))
    req_beta = int(data.get("required_beta_item", 0))
    rc = int(data.get("regional_combat_id", 0))
    return str(pub or beta), str(req_pub or req_beta), str(rc)


MOD_ID, HARMONY_ID, REGIONAL_COMBAT_ID = load_ids()


def load_font(candidates: list[Path | str], size: int) -> ImageFont.FreeTypeFont:
    win_fonts = Path("C:/Windows/Fonts")
    for item in candidates:
        p = Path(item)
        if not p.is_absolute():
            p = win_fonts / p
        if p.is_file():
            return ImageFont.truetype(str(p), size)
    raise FileNotFoundError(f"None of these fonts exist: {candidates}")


def font_serif(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    return load_font(["georgiab.ttf", "timesbd.ttf"] if bold else ["georgia.ttf", "times.ttf"], size)


def font_sans(size: int, weight: str = "regular") -> ImageFont.FreeTypeFont:
    if weight == "bold":
        return load_font(["segoeuib.ttf", "arialbd.ttf"], size)
    if weight == "semibold":
        return load_font(["seguisb.ttf", "segoeuib.ttf"], size)
    return load_font(["segoeui.ttf", "arial.ttf"], size)


def font_mono(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    return load_font(["consolab.ttf", "consola.ttf"] if bold else ["consola.ttf"], size)


def make_gradient_canvas(w: int, h: int) -> Image.Image:
    img = Image.new("RGB", (w, h), BG_TOP)
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        rgb = tuple(int(BG_TOP[i] * (1 - t) + BG_BOT[i] * t) for i in range(3))
        for x in range(w):
            px[x, y] = rgb
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    od.ellipse((w - 700, -320, w + 260, 560), fill=(68, 190, 174, 24))
    od.ellipse((-300, h - 520, 620, h + 300), fill=(218, 179, 102, 18))
    overlay = overlay.filter(ImageFilter.GaussianBlur(radius=140))
    return Image.alpha_composite(img.convert("RGBA"), overlay).convert("RGB")


def draw_pill(
    d: ImageDraw.ImageDraw,
    x: int,
    y: int,
    text: str,
    bg: tuple[int, int, int],
    fg: tuple[int, int, int],
    outline: tuple[int, int, int] | None = None,
    size: int = 20,
    pad_x: int = 16,
    pad_y: int = 7,
) -> tuple[int, int]:
    f = font_sans(size, "semibold")
    bb = d.textbbox((0, 0), text, font=f)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    w, h = tw + pad_x * 2, th + pad_y * 2
    d.rounded_rectangle((x, y, x + w, y + h), radius=h // 2, fill=bg, outline=outline, width=2 if outline else 0)
    d.text((x + pad_x, y + pad_y - bb[1]), text, font=f, fill=fg)
    return w, h


def draw_header(d: ImageDraw.ImageDraw, title: str, subtitle: str) -> None:
    d.rectangle((0, 0, 1920, 6), fill=TEAL)
    d.rectangle((0, 0, 620, 6), fill=GOLD)
    d.text((80, 44), title, font=font_serif(48, bold=True), fill=TEXT_PRIMARY)
    d.text((80, 106), subtitle, font=font_sans(24), fill=TEXT_MUTED)
    draw_pill(d, 1522, 48, "BUILT ON HARMONY  ·  EU4 1.37.5", bg=CARD_BG, fg=GOLD, outline=CARD_BORDER, size=19, pad_x=18, pad_y=8)
    d.line((80, 146, 1840, 146), fill=(44, 62, 82), width=2)


def wrap_text(d: ImageDraw.ImageDraw, text: str, font: ImageFont.FreeTypeFont, max_w: int) -> list[str]:
    words = text.split(" ")
    lines: list[str] = []
    cur = ""
    for word in words:
        trial = f"{cur} {word}".strip()
        if d.textlength(trial, font=font) <= max_w:
            cur = trial
        else:
            if cur:
                lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines


def paste_rounded(base: Image.Image, patch: Image.Image, box: tuple[int, int], radius: int = 14) -> None:
    mask = Image.new("L", patch.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, patch.width, patch.height), radius=radius, fill=255)
    base.paste(patch, box, mask)


def fit_cover(im: Image.Image, target_w: int, target_h: int) -> Image.Image:
    src_ratio = im.width / im.height
    dst_ratio = target_w / target_h
    if src_ratio > dst_ratio:
        new_w = int(im.height * dst_ratio)
        x0 = (im.width - new_w) // 2
        im = im.crop((x0, 0, x0 + new_w, im.height))
    else:
        new_h = int(im.width / dst_ratio)
        y0 = (im.height - new_h) // 2
        im = im.crop((0, y0, im.width, y0 + new_h))
    return im.resize((target_w, target_h), Image.Resampling.LANCZOS)


def build_thumbnail_beta() -> Path:
    """Add a clear BETA CHANNEL pill to the Convenience Tools cover (< 1 MiB)."""
    base = Image.open(COVER_SRC).convert("RGBA").resize((1024, 1024), Image.Resampling.LANCZOS)
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    bf = font_sans(30, "bold")
    txt = "BETA CHANNEL"
    bb = d.textbbox((0, 0), txt, font=bf)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    pw, ph = tw + 52, 56
    px0, py0 = 1024 - pw - 36, 1024 - ph - 36
    d.rounded_rectangle((px0, py0, px0 + pw, py0 + ph), radius=ph // 2, fill=(168, 92, 24, 240), outline=(238, 198, 122, 240), width=3)
    d.text((px0 + (pw - tw) // 2, py0 + (ph - th) // 2 - bb[1] - 1), txt, font=bf, fill=(255, 248, 236, 255))
    composed = Image.alpha_composite(base, layer).convert("RGB")
    out = OUT / "thumbnail-beta.png"
    composed.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).save(out, optimize=True)
    assert out.stat().st_size < 1024 * 1024, f"{out.name} exceeds 1 MiB"
    return out


STEAM_PREVIEW_MAX_BYTES = 1024 * 1024


def save_slide(img: Image.Image, out: Path) -> Path:
    """Save a showcase slide under Steam ISteamUGC's 1 MiB preview limit."""
    img.save(out, optimize=True)
    if out.stat().st_size >= STEAM_PREVIEW_MAX_BYTES:
        quantized = img.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        quantized.save(out, optimize=True)
    assert out.stat().st_size < STEAM_PREVIEW_MAX_BYTES, f"{out.name} exceeds 1 MiB: {out.stat().st_size}"
    return out


def build_01_native_panel() -> Path:
    img = make_gradient_canvas(1920, 1080)
    d = ImageDraw.Draw(img)
    draw_header(
        d,
        "ONE-CLICK COUNTRY-WIDE MACRO ACTIONS",
        "Make states, abandon states, and raze across your entire realm from one native EU4 window",
    )

    shot = Image.open(IMAGES / "window-english.png").convert("RGB")
    sx, sy, sw, sh = 80, 186, 1040, 690
    d.rounded_rectangle((sx - 4, sy - 4, sx + sw + 4, sy + sh + 4), radius=20, fill=CARD_BG, outline=GOLD_SOFT, width=3)
    paste_rounded(img, fit_cover(shot, sw, sh), (sx, sy), radius=16)
    draw_pill(d, sx + 20, sy + 18, "LIVE CAPTURE  ·  Native EU4 Window", bg=(20, 34, 48), fg=GOLD, outline=GOLD_SOFT, size=18, pad_x=14, pad_y=6)

    # Bottom-left entry-button inset strip
    entry = Image.open(IMAGES / "entry-in-game.png").convert("RGB")
    ex, ey, ew, eh = 80, 902, 1040, 114
    d.rounded_rectangle((ex, ey, ex + ew, ey + eh), radius=16, fill=CARD_BG, outline=CARD_BORDER, width=2)
    paste_rounded(img, fit_cover(entry, 196, 86), (ex + 16, ey + 14), radius=10)
    d.text((ex + 236, ey + 22), "Quick Entry Beside the Minimap", font=font_sans(23, "bold"), fill=TEXT_PRIMARY)
    d.text((ex + 236, ey + 56), "Click the lightning badge on the minimap strip — pauses automatically and runs at once.", font=font_sans(19), fill=TEXT_MUTED)

    # Right column: 3 hero action cards
    rx, rw, ch, gap = 1164, 676, 258, 28
    actions = [
        ("01", "Make States", "Tries owned areas from highest development down, stopping safely before governing capacity overflows. Automatically skips trade company areas.", GOLD),
        ("02", "Abandon States", "Clears every state allowed by vanilla rules in a single click while preserving your capital state and native restrictions.", TEAL),
        ("03", "Raze Conquered Land", "Razes every eligible owned province at once using exact vanilla monarch-point rewards, development costs, and cooldowns.", GOLD),
    ]
    for i, (num, title, desc, accent) in enumerate(actions):
        cy = 186 + i * (ch + gap)
        d.rounded_rectangle((rx, cy, rx + rw, cy + ch), radius=18, fill=CARD_BG, outline=CARD_BORDER, width=2)
        d.rounded_rectangle((rx, cy + 24, rx + 8, cy + ch - 24), radius=4, fill=accent)
        draw_pill(d, rx + 30, cy + 24, f"ACTION {num}", bg=CARD_BG_ALT, fg=accent, outline=accent, size=16, pad_x=12, pad_y=4)
        d.text((rx + 30, cy + 72), title, font=font_serif(32, bold=True), fill=TEXT_PRIMARY)
        bf = font_sans(21)
        ly = cy + 122
        for line in wrap_text(d, desc, bf, rw - 60)[:4]:
            d.text((rx + 30, ly), line, font=bf, fill=TEXT_MUTED)
            ly += 31

    return save_slide(img, OUT / "01-native-panel.png")


def build_02_vanilla_rules() -> Path:
    img = make_gradient_canvas(1920, 1080)
    d = ImageDraw.Draw(img)
    draw_header(
        d,
        "STRICT VANILLA RULES & RESULT BREAKDOWN",
        "Every province check runs through the game's native rules — hover the result line to see every skip reason",
    )

    shot = Image.open(IMAGES / "result-tooltip.png").convert("RGB")
    sx, sy, sw, sh = 80, 214, 1020, 712
    d.rounded_rectangle((sx - 4, sy - 4, sx + sw + 4, sy + sh + 4), radius=20, fill=CARD_BG, outline=TEAL, width=3)
    paste_rounded(img, fit_cover(shot, sw, sh), (sx, sy), radius=16)
    draw_pill(d, sx + 20, sy + 18, "LIVE CAPTURE  ·  Summary & Skip Tooltip", bg=TEAL_DARK, fg=TEXT_PRIMARY, outline=TEAL, size=18, pad_x=14, pad_y=6)

    rx, rw, ch, gap = 1144, 696, 178, 26
    rules = [
        ("Governing Capacity Guard", "Verifies each area's exact capacity delta before converting; skips any state that would push you over cap.", GOLD),
        ("Trade Company & Core Safe", "Skips areas containing any owned trade company province and never spends admin power on full cores.", TEAL),
        ("Auto-Pause Workflow", "Automatically pauses the game before acting and leaves you paused so you can inspect results safely.", GOLD),
        ("Zero Balance Changes", "Modifies only your own country's provinces through native eligibility checks, costs, rewards, and cooldowns.", TEAL),
    ]
    for i, (title, desc, accent) in enumerate(rules):
        cy = 188 + i * (ch + gap)
        d.rounded_rectangle((rx, cy, rx + rw, cy + ch), radius=16, fill=CARD_BG, outline=CARD_BORDER, width=2)
        d.rounded_rectangle((rx, cy + 20, rx + 7, cy + ch - 20), radius=3, fill=accent)
        d.text((rx + 30, cy + 22), title, font=font_sans(25, "bold"), fill=TEXT_PRIMARY)
        bf = font_sans(20)
        ly = cy + 66
        for line in wrap_text(d, desc, bf, rw - 56)[:3]:
            d.text((rx + 30, ly), line, font=bf, fill=TEXT_MUTED)
            ly += 31

    return save_slide(img, OUT / "02-vanilla-rules.png")


def build_03_multilingual_ecosystem() -> Path:
    img = make_gradient_canvas(1920, 1080)
    d = ImageDraw.Draw(img)
    draw_header(
        d,
        "4 BUILT-IN UI LANGUAGES & HARMONY ECOSYSTEM",
        "Native English, Chinese, Japanese, and Korean interface — subscribe alongside Harmony and Regional Combat",
    )

    # Top row: 3 real language UI snapshots side-by-side
    shots = [
        ("ENGLISH UI", IMAGES / "window-english.png", GOLD),
        ("JAPANESE UI", IMAGES / "window-japanese.png", TEAL),
        ("KOREAN UI", IMAGES / "window-korean.png", GOLD),
    ]
    cw, ch, gap = 560, 390, 40
    for i, (tag, fp, accent) in enumerate(shots):
        x0 = 80 + i * (cw + gap)
        y0 = 184
        d.rounded_rectangle((x0 - 3, y0 - 3, x0 + cw + 3, y0 + ch + 3), radius=18, fill=CARD_BG, outline=accent, width=2)
        paste_rounded(img, fit_cover(Image.open(fp).convert("RGB"), cw, ch), (x0, y0), radius=14)
        draw_pill(d, x0 + 16, y0 + 14, tag, bg=(18, 30, 44), fg=accent, outline=accent, size=16, pad_x=12, pad_y=5)

    # Bottom ecosystem & setup banner
    ey, eh = 626, 386
    d.rounded_rectangle((80, ey, 1840, ey + eh), radius=20, fill=(19, 34, 48), outline=GOLD_SOFT, width=2)
    draw_pill(d, 112, ey + 28, "HOW TO INSTALL  ·  PART OF THE HARMONY ECOSYSTEM", bg=TEAL_DARK, fg=GOLD, outline=GOLD_SOFT, size=18)

    cols = [
        ("STEP 1 · INSTALL HARMONY", f"Workshop ID {HARMONY_ID}", "Subscribe to Harmony and copy version.dll next to eu4.exe once. Harmony delivers HD CJK fonts, no-restart main menu, and faster saves & ticks.", TEAL),
        ("STEP 2 · ENABLE THIS MOD", f"Workshop ID {MOD_ID}", "Subscribe to Convenience Tools and enable it in your Paradox Launcher playset (Harmony itself does not need to be in the playset).", GOLD),
        ("ALSO TRY · REGIONAL COMBAT", f"Workshop ID {REGIONAL_COMBAT_ID}", "Assign any army an operating radius to automatically pursue visible enemies, retake lost provinces, and return to center when idle.", TEAL),
    ]
    bw, bh, bgap = 540, 266, 36
    for i, (head, wid_txt, body, accent) in enumerate(cols):
        bx = 112 + i * (bw + bgap)
        by = ey + 88
        d.rounded_rectangle((bx, by, bx + bw, by + bh), radius=16, fill=CARD_BG, outline=CARD_BORDER, width=2)
        d.rounded_rectangle((bx, by + 22, bx + 7, by + bh - 22), radius=3, fill=accent)
        d.text((bx + 26, by + 22), head, font=font_sans(21, "bold"), fill=TEXT_PRIMARY)
        d.text((bx + 26, by + 56), wid_txt, font=font_mono(18, bold=True), fill=accent)
        bf = font_sans(19)
        ly = by + 98
        for line in wrap_text(d, body, bf, bw - 52)[:5]:
            d.text((bx + 26, ly), line, font=bf, fill=TEXT_MUTED)
            ly += 29

    return save_slide(img, OUT / "03-multilingual-ecosystem.png")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for fn in [build_thumbnail_beta, build_01_native_panel, build_02_vanilla_rules, build_03_multilingual_ecosystem]:
        path = fn()
        print(f"Built {path.relative_to(ROOT)} ({path.stat().st_size / 1024:.1f} KB)")


if __name__ == "__main__":
    main()
