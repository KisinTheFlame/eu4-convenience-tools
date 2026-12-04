#!/usr/bin/env python3
"""Build bilingual (EN/ZH) Steam Workshop covers and 16:9 showcase slides for Convenience Tools.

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
TEXT_ZH_SUB = (216, 226, 238)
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


def font_zh(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    return load_font(["msyhbd.ttc", "simhei.ttf"] if bold else ["msyh.ttc", "simsun.ttc"], size)


def font_zh_heading(size: int) -> ImageFont.FreeTypeFont:
    harmony_serif = ROOT.parent / "eu4-harmony" / "fonts" / "simp_chinese_default_heading.ttf"
    return load_font([harmony_serif, "msyhbd.ttc", "simhei.ttf"], size)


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
    *,
    bg: tuple[int, int, int],
    fg: tuple[int, int, int],
    outline: tuple[int, int, int] | None = None,
    size: int = 18,
    pad_x: int = 16,
    pad_y: int = 6,
    cjk: bool = False,
) -> tuple[int, int]:
    f = font_zh(size, bold=True) if cjk else font_sans(size, "semibold")
    bb = d.textbbox((0, 0), text, font=f)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    w, h = tw + pad_x * 2, th + pad_y * 2
    d.rounded_rectangle((x, y, x + w, y + h), radius=h // 2, fill=bg, outline=outline, width=2 if outline else 0)
    d.text((x + pad_x, y + pad_y - bb[1]), text, font=f, fill=fg)
    return w, h


def draw_bilingual_header(
    d: ImageDraw.ImageDraw,
    en_title: str,
    zh_title: str,
    zh_sub: str,
    en_sub: str,
    badge: str = "POWERED BY HARMONY  ·  EU4 1.37.5",
) -> None:
    d.rectangle((0, 0, 1920, 6), fill=TEAL)
    d.rectangle((0, 0, 620, 6), fill=GOLD)

    bf = font_sans(18, "semibold")
    bw = d.textlength(badge, font=bf)
    bx = 1920 - 80 - int(bw) - 34
    d.rounded_rectangle((bx, 42, 1920 - 80, 82), radius=20, fill=(24, 42, 58), outline=CARD_BORDER, width=2)
    d.text((bx + 17, 50), badge, font=bf, fill=GOLD)

    ef = font_serif(42, bold=True)
    zf = font_zh_heading(40)
    d.text((80, 38), en_title, font=ef, fill=TEXT_PRIMARY)
    ew = int(d.textlength(en_title, font=ef))
    sep = "  ·  "
    d.text((80 + ew, 38), sep, font=ef, fill=GOLD)
    sw = int(d.textlength(sep, font=ef))
    d.text((80 + ew + sw, 39), zh_title, font=zf, fill=GOLD)

    zsf = font_zh(21)
    esf = font_sans(20)
    d.text((80, 99), zh_sub, font=zsf, fill=TEXT_ZH_SUB)
    zw = int(d.textlength(zh_sub, font=zsf))
    d.text((80 + zw + 16, 100), "|", font=esf, fill=(84, 106, 130))
    d.text((80 + zw + 36, 101), en_sub, font=esf, fill=TEXT_MUTED)
    d.line((80, 144, 1840, 144), fill=(44, 62, 84), width=2)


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


def wrap_cjk(d: ImageDraw.ImageDraw, text: str, font: ImageFont.FreeTypeFont, max_w: int) -> list[str]:
    no_start = set("。，、；：！？）》」』.,;:!?)")
    lines: list[str] = []
    cur = ""
    for ch in text:
        trial = cur + ch
        if d.textlength(trial, font=font) <= max_w:
            cur = trial
        else:
            if ch in no_start and len(cur) > 1:
                lines.append(cur[:-1])
                cur = cur[-1] + ch
            else:
                if cur:
                    lines.append(cur)
                cur = ch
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
    """Add a clear bilingual BETA badge to the Convenience Tools cover (< 1 MiB)."""
    base = Image.open(COVER_SRC).convert("RGBA").resize((1024, 1024), Image.Resampling.LANCZOS)
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    bf = font_zh(28, bold=True)
    txt = "BETA · 测试版"
    bb = d.textbbox((0, 0), txt, font=bf)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    pw, ph = tw + 52, 56
    px0, py0 = 1024 - pw - 36, 1024 - ph - 36
    d.rounded_rectangle((px0, py0, px0 + pw, py0 + ph), radius=ph // 2, fill=(168, 92, 24, 240), outline=(238, 198, 122, 240), width=3)
    d.text((px0 + (pw - tw) // 2 - bb[0], py0 + (ph - th) // 2 - bb[1] - 1), txt, font=bf, fill=(255, 248, 236, 255))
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
    draw_bilingual_header(
        d,
        "CONVENIENCE TOOLS",
        "一键全国批量操作",
        "原生风格窗口，告别中后期反复建州、拆州与逐省焚掠",
        "Make states, abandon states, and raze realm-wide from one native window",
    )

    shot = Image.open(IMAGES / "window-english.png").convert("RGB")
    sx, sy, sw, sh = 80, 184, 1030, 686
    d.rounded_rectangle((sx - 4, sy - 4, sx + sw + 4, sy + sh + 4), radius=20, fill=CARD_BG, outline=GOLD_SOFT, width=3)
    paste_rounded(img, fit_cover(shot, sw, sh), (sx, sy), radius=16)
    draw_pill(d, sx + 20, sy + 18, "LIVE CAPTURE · 原生风格 EU4 窗口", bg=(20, 34, 48), fg=GOLD, outline=GOLD_SOFT, size=17, pad_x=14, pad_y=6, cjk=True)

    # Bottom-left entry-button inset strip
    entry = Image.open(IMAGES / "entry-in-game.png").convert("RGB")
    ex, ey, ew, eh = 80, 896, 1030, 118
    d.rounded_rectangle((ex, ey, ex + ew, ey + eh), radius=16, fill=CARD_BG, outline=CARD_BORDER, width=2)
    paste_rounded(img, fit_cover(entry, 196, 88), (ex + 16, ey + 15), radius=10)
    d.text((ex + 234, ey + 18), "小地图旁快捷入口  ·  Quick Entry Beside the Minimap", font=font_zh(21, bold=True), fill=TEXT_PRIMARY)
    d.text((ex + 234, ey + 52), "点击按钮栏图标打开窗口；执行任意操作前自动暂停并立即生效。", font=font_zh(18), fill=TEXT_ZH_SUB)
    d.text((ex + 234, ey + 82), "Click the minimap strip button — auto-pauses and runs across your realm at once.", font=font_sans(17), fill=TEXT_MUTED)

    # Right column: 3 bilingual hero action cards
    rx, rw, ch, gap = 1146, 694, 260, 25
    actions = [
        (
            "ACTION 01 · 操作一",
            "一键设立直辖州",
            "Make States",
            "按州内自有发展度从高到低依次建州，严格不超行政容量；跳过含贸易公司州，不补完整核心。",
            "Highest owned development first, skipping areas that exceed governing capacity or hold trade companies.",
            GOLD,
        ),
        (
            "ACTION 02 · 操作二",
            "一键取消直辖州",
            "Abandon States",
            "批量取消全部原版规则允许取消的直辖州，自动保留首都所在州并遵守全部原版限制。",
            "Clears every eligible state in one click while preserving your capital state and native limits.",
            TEAL,
        ),
        (
            "ACTION 03 · 操作三",
            "一键全国焚掠",
            "Raze Conquered Land",
            "对所有符合条件的征服省份批量焚掠，完全沿用原版点数收益、发展度代价与冷却。",
            "Razes every eligible owned province using exact vanilla rewards, costs, and cooldowns.",
            GOLD,
        ),
    ]
    for i, (num, zh_t, en_t, zh_d, en_d, accent) in enumerate(actions):
        cy = 184 + i * (ch + gap)
        d.rounded_rectangle((rx, cy, rx + rw, cy + ch), radius=18, fill=CARD_BG, outline=CARD_BORDER, width=2)
        d.rounded_rectangle((rx, cy + 24, rx + 8, cy + ch - 24), radius=4, fill=accent)
        draw_pill(d, rx + 28, cy + 20, num, bg=CARD_BG_ALT, fg=accent, outline=accent, size=15, pad_x=12, pad_y=4, cjk=True)

        zf = font_zh(27, bold=True)
        ef = font_serif(22, bold=True)
        d.text((rx + 28, cy + 62), zh_t, font=zf, fill=TEXT_PRIMARY)
        zw = int(d.textlength(zh_t, font=zf))
        d.text((rx + 28 + zw + 14, cy + 68), f"·  {en_t}", font=ef, fill=accent)

        zbf = font_zh(19)
        ly = cy + 108
        for line in wrap_cjk(d, zh_d, zbf, rw - 56)[:2]:
            d.text((rx + 28, ly), line, font=zbf, fill=TEXT_ZH_SUB)
            ly += 29
        ebf = font_sans(18)
        ly += 6
        for line in wrap_text(d, en_d, ebf, rw - 56)[:2]:
            d.text((rx + 28, ly), line, font=ebf, fill=TEXT_MUTED)
            ly += 25

    return save_slide(img, OUT / "01-native-panel.png")


def build_02_vanilla_rules() -> Path:
    img = make_gradient_canvas(1920, 1080)
    d = ImageDraw.Draw(img)
    draw_bilingual_header(
        d,
        "VANILLA RULES & SUMMARY",
        "严守原版规则 · 清晰汇总",
        "每项校验均走游戏原生接口，执行完毕清晰汇总完成 / 跳过 / 失败计数",
        "Native game checks everywhere — concise done / skipped / failed summary",
    )

    shot = Image.open(IMAGES / "result-tooltip.png").convert("RGB")
    sx, sy, sw, sh = 80, 188, 1010, 810
    d.rounded_rectangle((sx - 4, sy - 4, sx + sw + 4, sy + sh + 4), radius=20, fill=CARD_BG, outline=TEAL, width=3)
    paste_rounded(img, fit_cover(shot, sw, sh), (sx, sy), radius=16)
    draw_pill(d, sx + 20, sy + 18, "LIVE CAPTURE · 简体中文界面与结果汇总", bg=TEAL_DARK, fg=TEXT_PRIMARY, outline=TEAL, size=17, pad_x=14, pad_y=6, cjk=True)

    rx, rw, ch, gap = 1126, 714, 186, 22
    rules = [
        (
            "行政容量严格保护",
            "Governing Capacity Guard",
            "建州前核验新增容量，超容跳过，无法核验容量变化时立即安全停止。",
            "Verifies each area's capacity delta, skipping oversized areas and stopping if unreadable.",
            GOLD,
        ),
        (
            "贸易公司与核心安全",
            "Trade Company & Core Safe",
            "含任意贸易公司省份的州整体跳过，且只建州不自动消耗行政点补核心。",
            "Skips trade company areas and does not pay to create full cores.",
            TEAL,
        ),
        (
            "自动暂停 · 清晰反馈",
            "Auto-Pause & Clear Summary",
            "执行前自动暂停、完成后保持暂停，底部汇总完成 / 跳过 / 失败计数。",
            "Auto-pauses before acting and keeps you paused to review the summary.",
            GOLD,
        ),
        (
            "零平衡改动 · 仅作用于本国",
            "Zero Balance Changes",
            "只操作玩家本国省份，全部沿用原版资格校验、代价、收益与冷却。",
            "Native eligibility checks, monarch-point rewards, costs, and cooldowns.",
            TEAL,
        ),
    ]
    for i, (zh_t, en_t, zh_d, en_d, accent) in enumerate(rules):
        cy = 188 + i * (ch + gap)
        d.rounded_rectangle((rx, cy, rx + rw, cy + ch), radius=16, fill=CARD_BG, outline=CARD_BORDER, width=2)
        d.rounded_rectangle((rx, cy + 20, rx + 7, cy + ch - 20), radius=3, fill=accent)

        zf = font_zh(23, bold=True)
        ef = font_sans(18, "semibold")
        d.text((rx + 28, cy + 20), zh_t, font=zf, fill=TEXT_PRIMARY)
        zw = int(d.textlength(zh_t, font=zf))
        d.text((rx + 28 + zw + 12, cy + 24), f"·  {en_t}", font=ef, fill=accent)

        zbf = font_zh(18)
        ly = cy + 62
        for line in wrap_cjk(d, zh_d, zbf, rw - 52)[:2]:
            d.text((rx + 28, ly), line, font=zbf, fill=TEXT_ZH_SUB)
            ly += 27
        ebf = font_sans(17)
        ly += 6
        for line in wrap_text(d, en_d, ebf, rw - 52)[:2]:
            d.text((rx + 28, ly), line, font=ebf, fill=TEXT_MUTED)
            ly += 23

    return save_slide(img, OUT / "02-vanilla-rules.png")


def build_03_multilingual_ecosystem() -> Path:
    img = make_gradient_canvas(1920, 1080)
    d = ImageDraw.Draw(img)
    draw_bilingual_header(
        d,
        "5 LANGUAGES & ECOSYSTEM",
        "原生五语界面 · 和鸣生态",
        "内置简中、繁中、英文、日文、韩文界面，与和鸣 Harmony、区域战斗组成官方生态",
        "Native EN / ZH-CN / ZH-TW / JA / KO UI — pairs with Harmony & Regional Combat",
    )

    # Top row: 3 real CJK UI snapshots side-by-side (English is already featured on Slide 1)
    shots = [
        ("简体中文 · CHINESE UI", IMAGES / "window.png", GOLD),
        ("日文 · JAPANESE UI", IMAGES / "window-japanese.png", TEAL),
        ("韩文 · KOREAN UI", IMAGES / "window-korean.png", GOLD),
    ]
    cw, ch, gap = 560, 384, 40
    for i, (tag, fp, accent) in enumerate(shots):
        x0 = 80 + i * (cw + gap)
        y0 = 182
        d.rounded_rectangle((x0 - 3, y0 - 3, x0 + cw + 3, y0 + ch + 3), radius=18, fill=CARD_BG, outline=accent, width=2)
        paste_rounded(img, fit_cover(Image.open(fp).convert("RGB"), cw, ch), (x0, y0), radius=14)
        draw_pill(d, x0 + 16, y0 + 14, tag, bg=(18, 30, 44), fg=accent, outline=accent, size=15, pad_x=12, pad_y=5, cjk=True)

    # Bottom bilingual ecosystem & setup banner
    ey, eh = 608, 408
    d.rounded_rectangle((80, ey, 1840, ey + eh), radius=20, fill=(19, 34, 48), outline=GOLD_SOFT, width=2)
    draw_pill(d, 112, ey + 24, "安装步骤与和鸣生态  ·  HOW TO INSTALL & HARMONY ECOSYSTEM", bg=TEAL_DARK, fg=GOLD, outline=GOLD_SOFT, size=16, cjk=True)

    cols = [
        (
            "STEP 1 · 安装和鸣 Harmony",
            f"Workshop ID {HARMONY_ID}",
            "订阅和鸣并复制 version.dll 到 eu4.exe 旁（仅需一次），解锁高清字体、免重启回主菜单与性能提速。",
            "Subscribe to Harmony and copy version.dll next to eu4.exe once for HD CJK fonts & faster ticks.",
            TEAL,
        ),
        (
            "STEP 2 · 启用便捷工具",
            f"Workshop ID {MOD_ID}",
            "订阅本 Mod 并在启动器播放集中勾选启用（和鸣本体无需放进播放集），进游戏即可使用。",
            "Subscribe and enable Convenience Tools in your Paradox Launcher playset (Harmony needs no slot).",
            GOLD,
        ),
        (
            "生态搭档 · 区域战斗",
            f"Workshop ID {REGIONAL_COMBAT_ID}",
            "给陆军划定作战半径，自动追击范围内可见敌军、收复本国失地并在空闲时返回中心。",
            "Assign any army a radius to hunt visible enemies, retake lost provinces, and return when idle.",
            TEAL,
        ),
    ]
    bw, bh, bgap = 540, 294, 36
    for i, (head, wid_txt, zh_b, en_b, accent) in enumerate(cols):
        bx = 112 + i * (bw + bgap)
        by = ey + 82
        d.rounded_rectangle((bx, by, bx + bw, by + bh), radius=16, fill=CARD_BG, outline=CARD_BORDER, width=2)
        d.rounded_rectangle((bx, by + 22, bx + 7, by + bh - 22), radius=3, fill=accent)
        d.text((bx + 26, by + 20), head, font=font_zh(21, bold=True), fill=TEXT_PRIMARY)
        d.text((bx + 26, by + 54), wid_txt, font=font_mono(18, bold=True), fill=accent)

        zbf = font_zh(18)
        ly = by + 92
        for line in wrap_cjk(d, zh_b, zbf, bw - 52)[:3]:
            d.text((bx + 26, ly), line, font=zbf, fill=TEXT_ZH_SUB)
            ly += 28
        ebf = font_sans(17)
        ly += 8
        for line in wrap_text(d, en_b, ebf, bw - 52)[:3]:
            d.text((bx + 26, ly), line, font=ebf, fill=TEXT_MUTED)
            ly += 24

    return save_slide(img, OUT / "03-multilingual-ecosystem.png")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for fn in [build_thumbnail_beta, build_01_native_panel, build_02_vanilla_rules, build_03_multilingual_ecosystem]:
        path = fn()
        print(f"Built {path.relative_to(ROOT)} ({path.stat().st_size / 1024:.1f} KB)")


if __name__ == "__main__":
    main()
