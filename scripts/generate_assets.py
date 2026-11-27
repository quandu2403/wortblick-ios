#!/usr/bin/env python3
"""Generate Xcode asset catalog JSONs and crisp 1024x1024 RGB AppIcon for WortBlick."""

import json
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = ROOT / "App" / "Assets.xcassets"


def write_json(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def generate_app_icon(out_path: Path) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    size = 1024
    # Solid Espresso Obsidian RGB background (Apple rejects alpha channels in AppIcon)
    img = Image.new("RGB", (size, size), (24, 24, 27))
    draw = ImageDraw.Draw(img)

    # Subtle top-to-bottom depth bands
    for y in range(size):
        t = y / size
        r = int(24 + 10 * (1 - t))
        g = int(24 + 12 * (1 - t))
        b = int(27 + 16 * (1 - t))
        draw.line([(0, y), (size, y)], fill=(r, g, b))

    # Subtle Warm Alabaster inner card shadow & border frame
    card_margin = 148
    card_rect = [card_margin, card_margin, size - card_margin, size - card_margin]
    draw.rounded_rectangle(card_rect, radius=160, fill=(32, 34, 42), outline=(63, 63, 70), width=4)

    # Left-aligned glowing German gender tricolor vertical rail (der / die / das)
    rail_x0, rail_x1 = 236, 266
    draw.rounded_rectangle([rail_x0, 290, rail_x1, 434], radius=15, fill=(56, 189, 248))   # der Blue
    draw.rounded_rectangle([rail_x0, 444, rail_x1, 588], radius=15, fill=(251, 113, 133))  # die Coral
    draw.rounded_rectangle([rail_x0, 598, rail_x1, 734], radius=15, fill=(74, 222, 128))   # das Emerald

    # Geometric bold 'W' monogram right of the accent rail in crisp Porcelain
    white = (246, 244, 239)
    stroke = 44
    pts = [
        (338, 355),
        (422, 690),
        (526, 445),
        (630, 690),
        (714, 355),
    ]
    for i in range(len(pts) - 1):
        draw.line([pts[i], pts[i + 1]], fill=white, width=stroke, joint="curve")
    for p in pts:
        r = stroke // 2
        draw.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=white)

    # Subtle amber dot accent (adjectives / highlights)
    draw.ellipse([724, 650, 766, 692], fill=(252, 211, 77))

    img.save(out_path, format="PNG", optimize=True)


def main() -> None:
    write_json(ASSETS_DIR / "Contents.json", {
        "info": {"author": "xcode", "version": 1}
    })

    write_json(ASSETS_DIR / "AccentColor.colorset" / "Contents.json", {
        "colors": [
            {
                "color": {
                    "color-space": "srgb",
                    "components": {
                        "alpha": "1.000",
                        "blue": "0.106",
                        "green": "0.094",
                        "red": "0.094",
                    },
                },
                "idiom": "universal",
            }
        ],
        "info": {"author": "xcode", "version": 1},
    })

    write_json(ASSETS_DIR / "AppIcon.appiconset" / "Contents.json", {
        "images": [
            {
                "filename": "AppIcon.png",
                "idiom": "universal",
                "platform": "ios",
                "size": "1024x1024",
            }
        ],
        "info": {"author": "xcode", "version": 1},
    })

    icon_path = ASSETS_DIR / "AppIcon.appiconset" / "AppIcon.png"
    generate_app_icon(icon_path)
    print(f"Generated {icon_path}")


if __name__ == "__main__":
    main()
