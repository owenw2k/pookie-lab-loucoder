"""Makes what OpenCode shows from one picture of a cat's head without a background.

make.py <picture> <folder for what is made> <desktop app>
"""

import base64
import io
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

# The icon, laid out as macOS lays out its own: a rounded square with room around it.
ICON = 1024
MARGIN = 100
CORNER = 185
CAT_IN_SQUARE = 0.86
BACKGROUND = "#1c1c1e"
# Sharp on a dense screen, both in the app and in a terminal that shows pictures.
FACE = 384


def fitted(cat: Image.Image, size: int) -> Image.Image:
    """The cat, centered in a square of this size."""
    scale = size / max(cat.size)
    small = cat.resize((round(cat.width * scale), round(cat.height * scale)), Image.Resampling.LANCZOS)
    square = Image.new("RGBA", (size, size))
    square.paste(small, ((size - small.width) // 2, (size - small.height) // 2))
    return square


def icon(cat: Image.Image) -> Image.Image:
    # Drawn larger and made smaller, since Pillow draws a corner without smoothing it.
    large = 4
    shape = Image.new("L", (ICON * large, ICON * large))
    ImageDraw.Draw(shape).rounded_rectangle(
        [MARGIN * large, MARGIN * large, (ICON - MARGIN) * large - 1, (ICON - MARGIN) * large - 1],
        CORNER * large,
        fill=255,
    )
    made = Image.new("RGBA", (ICON, ICON), BACKGROUND)
    made.putalpha(shape.resize((ICON, ICON), Image.Resampling.LANCZOS))
    head = fitted(cat, round((ICON - 2 * MARGIN) * CAT_IN_SQUARE))
    made.alpha_composite(head, ((ICON - head.width) // 2, (ICON - head.height) // 2))
    return made


def main(picture_file: str, folder: str, app: str) -> None:
    picture = Image.open(picture_file).convert("RGBA")
    cat = picture.crop(picture.getbbox())
    icon_file = Path(folder, "icon.png")
    icon(cat).save(icon_file)
    face = io.BytesIO()
    fitted(cat, FACE).save(face, "PNG")
    address = "data:image/png;base64," + base64.b64encode(face.getvalue()).decode()
    # What osascript is given to set the icon.
    set_icon = [str(Path(folder, "set-icon.js")), str(icon_file), app]
    Path(folder, "picture.json").write_text(json.dumps({"face": address, "icon": set_icon}))


if __name__ == "__main__":
    main(*sys.argv[1:])
