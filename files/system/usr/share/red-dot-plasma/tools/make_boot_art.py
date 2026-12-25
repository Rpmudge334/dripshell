#!/usr/bin/env python3
"""Pictures for the boot splash, login screen and boot menu. Usage: make_boot_art.py WORD OUT_DIR"""
import sys, pathlib
from PIL import Image, ImageDraw
import dotword
word, out = sys.argv[1], pathlib.Path(sys.argv[2]); RED = (215, 25, 33, 255); WHITE = (255,) * 4
P, S, B = (out / d for d in ("plymouth", "sddm", "grub"))
for d in (P, S, B): d.mkdir(parents=True, exist_ok=True)
def dot(color, size, path, ss=8):
    im = Image.new("RGBA", (size * ss,) * 2); ImageDraw.Draw(im).ellipse([0, 0, size * ss - 1, size * ss - 1], fill=color); im.resize((size, size), Image.LANCZOS).save(path)
def grid(path, logo=None, W=1920, H=1080, ss=4):
    im = Image.new("RGB", (W * ss, H * ss)); d = ImageDraw.Draw(im); r = 1.5
    for i in range(-45, 46):
        for j in range(-25, 26):
            x, y = W / 2 + i * 24, H / 2 + j * 24; d.ellipse([(x - r) * ss, (y - r) * ss, (x + r) * ss, (y + r) * ss], fill=(38, 38, 38))
    im = im.resize((W, H), Image.LANCZOS)
    if logo: lg = Image.open(logo); im.paste(lg, ((W - lg.width) // 2, int(H * .16)), lg)
    im.save(path, optimize=True)
dotword.draw(word, 14, P / "wordmark.png", 760); dotword.draw(word, 6, S / "wordmark.png"); dotword.draw(word, 10, B / "wordmark.png", 900)
dot(WHITE, 12, P / "dot-white.png"); dot(RED, 12, P / "dot-red.png"); dot(WHITE, 10, P / "bullet.png")
Image.new("RGBA", (360, 2), (255, 255, 255, 90)).save(P / "line.png")
grid(S / "background.png"); grid(B / "background.png", B / "wordmark.png"); (B / "wordmark.png").unlink()
for n, w in (("c", 8), ("w", 22), ("e", 22)):          # the red pill behind the selected boot entry
    k = 8; h = 44 * k; im = Image.new("RGBA", (w * k, h)); d = ImageDraw.Draw(im)
    x0, x1 = {"c": (-h, w * k + h), "w": (0, w * k + h), "e": (-h, w * k - 1)}[n]
    d.rounded_rectangle([x0, 0, x1, h - 1], radius=h // 2, fill=RED); im.resize((w, 44), Image.LANCZOS).save(B / f"select_{n}.png")
