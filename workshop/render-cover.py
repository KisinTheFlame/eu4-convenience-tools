"""Render the Workshop cover from the verified native-window screenshot."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[1]
source = Image.open(root / "docs/images/window-english.png").convert("RGB")
# Empty native panel texture, to the right of the conquest controls.
texture = source.crop((450, 240, 735, 425))
cover = texture.resize((1024, 1024), Image.Resampling.LANCZOS)
draw = ImageDraw.Draw(cover)
gold = (198, 168, 103)
muted_gold = (113, 98, 62)
white = (239, 236, 220)
draw.rectangle((22, 22, 1001, 1001), outline=muted_gold, width=3)
draw.rectangle((32, 32, 991, 991), outline=gold, width=1)
fonts = Path("C:/Windows/Fonts")
title = ImageFont.truetype(str(fonts / "georgiab.ttf"), 80)
small = ImageFont.truetype(str(fonts / "georgia.ttf"), 25)
draw.text((80, 76), "Convenience", font=title, fill=gold)
draw.text((80, 165), "Tools", font=title, fill=white)
# Keep the complete native window, including its gold frame and Close button.
initial = Image.open(root / "docs/images/window.png").convert("RGB")
window = initial.crop((24, 24, 783, 504))
# Use the English controls above the unhovered native footer. This cover
# composite leaves the tooltip out; the source evidence images are unchanged.
window.paste(source.crop((24, 24, 783, 434)), (0, 0))
window = window.resize((900, 569), Image.Resampling.LANCZOS)
cover.paste(window, (62, 315))
draw = ImageDraw.Draw(cover)
draw.text((512, 944), "Powered by Harmony", font=small, fill=gold, anchor="mm")
output = root / "mod/thumbnail.png"
cover.save(output, optimize=True)
assert output.stat().st_size < 1_000_000, "Steam cover must be under 1 MB"
print(f"Rendered {output}: 1024 x 1024, {output.stat().st_size} bytes")
