#!/usr/bin/env python3
"""
Generate the Carms Word Search app icon into the asset catalog.

Renders a 1024x1024 master then downsamples to the iPad sizes iOS actually
uses. Uses only Pillow (preinstalled on macOS via Homebrew python3).

The design is a miniature 4x4 word-search grid on the same felt-like
background the game uses, with "CARM" picked out diagonally in a soft pink
highlight — a quiet nod to who the app is for.
"""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path

OUT_DIR = Path(__file__).resolve().parent.parent \
    / "CarmsWordSearch/Resources/Assets.xcassets/AppIcon.appiconset"

FELT     = (242, 237, 224)        # app background (0.95, 0.93, 0.88)
TILE     = (252, 250, 245)        # off-white cell
STROKE   = (217, 212, 198)        # cell border
LETTER   = ( 38,  38,  38)        # dark charcoal
HIGHLIGHT= (255, 199, 205)        # soft pink, per WordPalette

# 4x4 miniature grid. The highlighted diagonal spells CARM from (0,0) to (3,3).
GRID = [
    ["C", "T", "R", "E"],
    ["V", "A", "K", "L"],
    ["N", "U", "R", "O"],
    ["P", "Q", "S", "M"],
]
HIGHLIGHT_CELLS = {(0, 0), (1, 1), (2, 2), (3, 3)}  # C A R M


def _find_font(size):
    # Prefer a bold humanist sans; fall back gracefully.
    candidates = [
        "/System/Library/Fonts/Avenir Next.ttc",
        "/System/Library/Fonts/Helvetica.ttc",
        "/System/Library/Fonts/SFNS.ttf",
    ]
    for path in candidates:
        try:
            return ImageFont.truetype(path, size=size, index=0)
        except Exception:
            continue
    return ImageFont.load_default()


def render_master(size=1024):
    img = Image.new("RGB", (size, size), FELT)
    draw = ImageDraw.Draw(img)

    # Grid container — rounded rectangle slightly inset.
    pad = int(size * 0.11)
    container = (pad, pad, size - pad, size - pad)
    container_radius = int(size * 0.06)
    draw.rounded_rectangle(
        container, radius=container_radius, fill=TILE, outline=STROKE,
        width=max(2, size // 180),
    )

    # 4x4 cells inside the container.
    n = 4
    inner_pad = int(size * 0.035)
    inner = (container[0] + inner_pad, container[1] + inner_pad,
             container[2] - inner_pad, container[3] - inner_pad)
    inner_w = inner[2] - inner[0]
    cell = inner_w // n
    cell_radius = max(4, cell // 10)
    font = _find_font(int(cell * 0.55))

    for r in range(n):
        for c in range(n):
            x0 = inner[0] + c * cell
            y0 = inner[1] + r * cell
            x1 = x0 + cell
            y1 = y0 + cell
            inset = max(2, cell // 24)
            rect = (x0 + inset, y0 + inset, x1 - inset, y1 - inset)
            fill = HIGHLIGHT if (r, c) in HIGHLIGHT_CELLS else TILE
            draw.rounded_rectangle(rect, radius=cell_radius, fill=fill,
                                   outline=STROKE, width=max(1, size // 360))

            letter = GRID[r][c]
            # Measure + center.
            bbox = draw.textbbox((0, 0), letter, font=font)
            tw = bbox[2] - bbox[0]
            th = bbox[3] - bbox[1]
            tx = x0 + (cell - tw) / 2 - bbox[0]
            ty = y0 + (cell - th) / 2 - bbox[1]
            draw.text((tx, ty), letter, fill=LETTER, font=font)

    return img


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    master = render_master(1024)

    # Sizes iOS asks for on an iPad-only target.
    targets = {
        "AppIcon-1024.png": 1024,
        "AppIcon-167.png":  167,   # iPad Pro 83.5pt @2x
        "AppIcon-152.png":  152,   # iPad 76pt @2x
    }
    for name, size in targets.items():
        out = OUT_DIR / name
        resized = master.resize((size, size), Image.LANCZOS)
        resized.save(out, "PNG")
        print(f"wrote {out} ({size}x{size})")

    # Rewrite Contents.json to reference the files we just wrote.
    contents = '''{
  "images" : [
    {
      "idiom" : "ipad",
      "size" : "76x76",
      "scale" : "2x",
      "filename" : "AppIcon-152.png"
    },
    {
      "idiom" : "ipad",
      "size" : "83.5x83.5",
      "scale" : "2x",
      "filename" : "AppIcon-167.png"
    },
    {
      "idiom" : "ios-marketing",
      "size" : "1024x1024",
      "scale" : "1x",
      "filename" : "AppIcon-1024.png"
    }
  ],
  "info" : { "version" : 1, "author" : "xcode" }
}
'''
    (OUT_DIR / "Contents.json").write_text(contents)
    print(f"wrote {OUT_DIR / 'Contents.json'}")


if __name__ == "__main__":
    main()
