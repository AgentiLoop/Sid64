#!/usr/bin/env python3
"""Generate Sid64 app, website and social icons. Needs macOS, Swift and Pillow."""
from pathlib import Path
import subprocess
import tempfile
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "Resources"
SITE = ROOT / "site/public"


def main():
    subprocess.run(["swift", str(ROOT / "scripts/MakeIcon.swift"), str(OUT / "AppIcon.png")], check=True)
    img = Image.open(OUT / "AppIcon.png").convert("RGBA")
    with tempfile.TemporaryDirectory(prefix="Sid64-icon-") as temp:
        iconset = Path(temp) / "AppIcon.iconset"
        iconset.mkdir()
        for size in (16, 32, 128, 256, 512):
            for scale, suffix in ((1, ""), (2, "@2x")):
                img.resize((size * scale, size * scale), Image.Resampling.LANCZOS).save(
                    iconset / f"icon_{size}x{size}{suffix}.png")
        subprocess.run(["iconutil", "-c", "icns", str(iconset), "-o", str(OUT / "AppIcon.icns")], check=True)
    for name, size in (("icon.png", 512), ("favicon.png", 64), ("apple-touch-icon.png", 180)):
        img.resize((size, size), Image.Resampling.LANCZOS).save(SITE / name)

    card = Image.new("RGB", (1200, 630), "#10121b")
    card.paste(img.resize((440, 440), Image.Resampling.LANCZOS), (20, 95),
               img.resize((440, 440), Image.Resampling.LANCZOS))
    draw = ImageDraw.Draw(card)
    font = "/System/Library/Fonts/Helvetica.ttc"
    draw.text((480, 155), "Sid64", font=ImageFont.truetype(font, 100), fill="white")
    draw.text((485, 290), "Commodore 64 & 128", font=ImageFont.truetype(font, 40), fill="#c6c0ff")
    draw.text((485, 355), "At home on Mac.", font=ImageFont.truetype(font, 38), fill="white")
    draw.text((485, 445), "sid64.xcf.ai", font=ImageFont.truetype(font, 28), fill="#b5bdcf")
    card.save(SITE / "og-image.png")
    print("Generated Sid64 app icon, website icons and 1200×630 social card.")


if __name__ == "__main__":
    main()
