#!/usr/bin/env python3
"""Generate the Iran Saghf Android launcher artwork and set the Persian app label."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import re

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
ASSETS.mkdir(exist_ok=True)
SIZE = 1024
FONT_PATH = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

def font(size):
    return ImageFont.truetype(FONT_PATH, size)

# Full legacy launcher icon, closely matching the IS roof monogram on the splash screen.
icon = Image.new("RGBA", (SIZE, SIZE), (7, 23, 45, 255))
glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
for radius in range(500, 0, -1):
    alpha = int(24 * (1 - radius / 500))
    gd.ellipse((SIZE * .52 - radius, SIZE * .42 - radius,
                SIZE * .52 + radius, SIZE * .42 + radius),
               fill=(56, 190, 220, alpha))
icon = Image.alpha_composite(icon, glow.filter(ImageFilter.GaussianBlur(55)))
draw = ImageDraw.Draw(icon)
margin = 74
draw.rounded_rectangle((margin, margin, SIZE-margin, SIZE-margin),
                       radius=205, fill=(27, 131, 171, 255))
draw.rounded_rectangle((86, 86, 938, 938), radius=190,
                       outline=(92, 220, 235, 255), width=10)
draw.rounded_rectangle((101, 101, 923, 923), radius=178,
                       outline=(31, 147, 184, 255), width=8)
draw.rounded_rectangle((132, 132, 892, 892), radius=166,
                       fill=(9, 35, 61, 255), outline=(183, 245, 248, 190), width=7)
grid = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
grid_draw = ImageDraw.Draw(grid)
for x in range(160, 890, 65):
    grid_draw.line((x, 145, x, 880), fill=(93, 214, 230, 18), width=2)
for y in range(160, 890, 65):
    grid_draw.line((145, y, 880, y), fill=(93, 214, 230, 18), width=2)
icon = Image.alpha_composite(icon, grid)
draw = ImageDraw.Draw(icon)
draw.line([(310, 355), (512, 210), (714, 355)],
          fill=(105, 224, 237, 255), width=25, joint="curve")
draw.line([(385, 335), (639, 335)], fill=(183, 245, 248, 220), width=11)
draw.text((315, 365), "I", font=font(380), fill=(90, 214, 232, 255))
draw.text((475, 365), "S", font=font(380), fill=(255, 255, 255, 255))
wordmark = "IRAN SAGHF"
word_font = font(54)
bbox = draw.textbbox((0, 0), wordmark, font=word_font)
draw.text(((SIZE - (bbox[2]-bbox[0]))/2, 790), wordmark,
          font=word_font, fill=(191, 239, 244, 255))
icon.convert("RGB").save(ASSETS / "iransaghf_launcher.png", optimize=True)

# Transparent adaptive foreground: keep the same roof + IS mark inside Android's safe zone.
foreground = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
fd = ImageDraw.Draw(foreground)
fd.line([(290, 420), (512, 260), (734, 420)],
        fill=(105, 224, 237, 255), width=27, joint="curve")
fd.line([(370, 397), (654, 397)], fill=(183, 245, 248, 235), width=12)
fd.text((300, 410), "I", font=font(390), fill=(90, 214, 232, 255))
fd.text((480, 410), "S", font=font(390), fill=(255, 255, 255, 255))
foreground.save(ASSETS / "iransaghf_launcher_foreground.png", optimize=True)

manifest = ROOT / "android/app/src/main/AndroidManifest.xml"
if manifest.exists():
    content = manifest.read_text(encoding="utf-8")
    content, count = re.subn(r'android:label="[^"]+"',
                             'android:label="ایران سقف"', content, count=1)
    if count == 0:
        raise SystemExit("Could not find android:label in AndroidManifest.xml")
    manifest.write_text(content, encoding="utf-8")
else:
    raise SystemExit("AndroidManifest.xml was not generated")

print("Persian app label and launcher icon source images generated.")
