#!/usr/bin/env python3
"""Generate the BayouOS BIOS boot splash (syslinux, 640x480 PNG).

Usage: python3 source/tools/make-splash.py source/overlay/boot/splash.png
Requires Pillow. The generated PNG is committed, so this only needs to be
re-run if you change the design.
"""
import sys
from PIL import Image, ImageDraw, ImageFont

W, H = 640, 480
NIGHT, PURPLE, GOLD, GREEN = (20, 20, 32), (155, 89, 182), (242, 169, 0), (76, 175, 80)


def font(size):
    for path in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
                 "/usr/share/fonts/TTF/DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            pass
    return ImageFont.load_default()


img = Image.new("RGB", (W, H), NIGHT)
d = ImageDraw.Draw(img)

# vertical purple->night gradient
for y in range(H):
    t = y / H
    c = tuple(int(PURPLE[i] * (1 - t) * 0.55 + NIGHT[i] * (0.45 + 0.55 * t)) for i in range(3))
    d.line([(0, y), (W, y)], fill=c)

# moon
d.ellipse((520, 30, 590, 100), fill=(240, 230, 200))
d.ellipse((540, 22, 610, 92), fill=tuple(int(PURPLE[i] * 0.5 + NIGHT[i] * 0.5) for i in range(3)))

# cypress trees silhouette along the bottom + water
import random
random.seed(7)
water_y = 400
for x in range(-20, W + 20, 38):
    h = random.randint(70, 150)
    w = random.randint(14, 24)
    d.polygon([(x, water_y), (x + w // 2, water_y - h), (x + w, water_y)], fill=(12, 30, 22))
    d.rectangle((x + w // 2 - 2, water_y - 10, x + w // 2 + 2, water_y), fill=(12, 30, 22))
d.rectangle((0, water_y, W, H), fill=(14, 22, 40))
for y in range(water_y + 8, H, 12):
    for x in range(random.randint(0, 40), W, 90):
        d.line([(x, y), (x + 30, y)], fill=(60, 50, 90), width=1)

# title
title, sub = "BayouOS", "Live developer & sysadmin toolkit"
ft, fs = font(64), font(20)
tw = d.textlength(title, font=ft)
d.text(((W - tw) / 2 + 3, 33), title, font=ft, fill=(0, 0, 0))
d.text(((W - tw) / 2, 30), title, font=ft, fill=GOLD)
sw = d.textlength(sub, font=fs)
d.text(((W - sw) / 2, 108), sub, font=fs, fill=GREEN)

img.save(sys.argv[1] if len(sys.argv) > 1 else "splash.png", optimize=True)
print("wrote", sys.argv[1] if len(sys.argv) > 1 else "splash.png")
