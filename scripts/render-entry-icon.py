"""Draw an original 41x40 native-panel entry icon and its size comparison."""
from pathlib import Path
import math
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[1]
scale = 8
size = (41, 40)
icon = Image.new("RGBA", (size[0] * scale, size[1] * scale))
draw = ImageDraw.Draw(icon)

def box(values):
    return tuple(round(v * scale) for v in values)

def polygon(points, fill, outline=None, width=1):
    vertices = [(round(x * scale), round(y * scale)) for x, y in points]
    draw.polygon(vertices, fill=fill)
    if outline:
        draw.line(vertices + [vertices[0]], fill=outline, width=round(width * scale), joint="curve")

# A blue enamel medallion with a warm metal rim, rather than a government seal.
draw.ellipse(box((1, 1, 40, 40)), fill="#101923")
draw.ellipse(box((1, 0, 39, 38)), fill="#705331")
draw.ellipse(box((2, 1, 38, 37)), fill="#b9934b")
draw.arc(box((2, 1, 38, 37)), 190, 340, fill="#fff3bb", width=scale)
draw.ellipse(box((4, 3, 36, 35)), fill="#101d29")
pixels = icon.load()
for y in range(5 * scale, 34 * scale):
    for x in range(6 * scale, 35 * scale):
        distance = math.hypot(x / scale - 20.5, y / scale - 19)
        if distance < 14.6:
            light = max(0, 1 - math.hypot(x / scale - 13, y / scale - 10) / 27)
            pixels[x, y] = (24 + int(14 * light), 48 + int(30 * light), 60 + int(38 * light), 255)

bolt = [(23, 6), (10, 22), (19, 22), (16, 33), (31, 16), (22, 16)]
polygon([(x + 0.8, y + 0.9) for x, y in bolt], "#101923", "#101923", 2)
polygon(bolt, "#e3c66a", "#705331", 0.7)
draw.line([(23 * scale, 7 * scale), (12 * scale, 21 * scale), (20 * scale, 21 * scale)], fill="#fff3bb", width=scale)
icon = icon.resize(size, Image.Resampling.LANCZOS)
images = root / "docs/images"
images.mkdir(parents=True, exist_ok=True)
icon.save(images / "entry-icon.png")
texture_path = root / "mod/gfx/interface/convenience_tools_entry.dds"
texture_path.parent.mkdir(parents=True, exist_ok=True)
icon.save(texture_path, format="DDS", pixel_format="DXT5")

preview = Image.new("RGB", (720, 400), "#18303c")
preview.paste(icon.resize((328, 320), Image.Resampling.NEAREST), (24, 52), icon.resize((328, 320), Image.Resampling.NEAREST))
preview.paste(icon, (437, 175), icon)
small = icon.resize((31, 30), Image.Resampling.LANCZOS)
preview.paste(small, (595, 180), small)
labels = ImageDraw.Draw(preview)
font = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 23)
for x, words in [(24, "8x"), (409, "41 x 40"), (562, "31 x 30")]:
    labels.text((x, 15), words, font=font, fill="#e3c66a")
preview.save(images / "entry-icon-preview.png", optimize=True)
print(images / "entry-icon-preview.png")
