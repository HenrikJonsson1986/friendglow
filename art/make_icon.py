"""Turns art/source/icon.png (comfy.py icon) into FriendGlow/Media/icon.tga: background removed
with rembg, cropped to the medallion, 128x128 32-bit uncompressed, bottom-up TGA.

Usage: python -I make_icon.py
"""
from pathlib import Path

from PIL import Image
from rembg import new_session, remove

HERE = Path(__file__).resolve().parent
SRC = HERE / "source" / "icon.png"
OUT = HERE.parent / "FriendGlow" / "Media" / "icon.tga"
SIZE = 128


def main():
    rgba = remove(Image.open(SRC).convert("RGB"), session=new_session("u2net"))
    rgba = rgba.crop(rgba.getchannel("A").point(lambda a: 255 if a > 24 else 0).getbbox())
    side = int(max(rgba.size) * 1.04)
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.paste(rgba, ((side - rgba.width) // 2, (side - rgba.height) // 2))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    square.resize((SIZE, SIZE), Image.LANCZOS).save(OUT, orientation=-1)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
