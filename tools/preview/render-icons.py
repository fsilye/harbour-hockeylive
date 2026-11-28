#!/usr/bin/env python3
"""Render the launcher icon: icons/<size>/harbour-hockeylive.png.

Sailfish OS style: a round tile with a soft diagonal gradient and a lighter
top, one simple white glyph with a soft shadow, no text. The glyph is a
goalie mask seen from the front: white fibreglass shell, cat-eye cage,
throat guard and a red stripe.

Drawn with Pillow at 1024 px and scaled down to every size.

Usage: python3 tools/preview/render-icons.py [--preview FILE]
"""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SIZES = [86, 108, 128, 172]
N = 1024
CX = N / 2


def layer():
    return Image.new("RGBA", (N, N), (0, 0, 0, 0))


def mask_from(draw_fn):
    m = Image.new("L", (N, N), 0)
    draw_fn(ImageDraw.Draw(m))
    return m


def vertical_gradient(top, bottom):
    g = Image.new("RGBA", (1, N))
    for y in range(N):
        f = y / (N - 1)
        g.putpixel((0, y), tuple(int(top[i] + (bottom[i] - top[i]) * f) for i in range(4)))
    return g.resize((N, N))


def diagonal_gradient(c1, c2):
    # gradient along the top-left -> bottom-right diagonal
    small = Image.new("RGBA", (64, 64))
    px = small.load()
    for y in range(64):
        for x in range(64):
            f = (x + y) / 126.0
            px[x, y] = tuple(int(c1[i] + (c2[i] - c1[i]) * f) for i in range(4))
    return small.resize((N, N), Image.BICUBIC)


def shell_points():
    """Front outline of the helmet: a dome tapering to the chin."""
    pts = []
    cy, rx, ry = 470, 262, 300
    for i in range(361):
        a = math.radians(i)
        x = math.sin(a)
        y = -math.cos(a)            # -1 top .. 1 bottom
        taper = 1.0 if y < 0 else 1.0 - 0.30 * y * y
        pts.append((CX + x * rx * taper, cy + y * ry))
    return pts


def opening_points():
    """Face opening behind the cage: a U-shaped shield, wide at the eyes."""
    right = []
    top, bottom = 380, 740
    for i in range(0, 181):
        t = i / 180.0                     # 0 top .. 1 bottom
        y = top + (bottom - top) * t
        half = 196 - 86 * t ** 1.6        # 196 at the eyes .. 110 at the chin
        if t > 0.86:                      # rounded chin
            half *= math.sqrt(max(0.0, 1 - ((t - 0.86) / 0.14) ** 2))
        if t < 0.05:                      # rounded top corners
            half *= 0.80 + 4.0 * t
        right.append((CX + half, y))
    left = [(2 * CX - x, y) for (x, y) in reversed(right)]
    return right + left


def render():
    img = layer()

    # --- round tile ----------------------------------------------------------
    R = 488
    tile = mask_from(lambda d: d.ellipse([CX - R, CX - R, CX + R, CX + R], fill=255))
    img.paste(diagonal_gradient((40, 176, 236, 255), (10, 62, 140, 255)), (0, 0), tile)
    # lighter top (soft light from above)
    glow = mask_from(lambda d: d.ellipse([CX - 420, 20, CX + 420, 560], fill=110))
    glow = ImageChops.multiply(glow.filter(ImageFilter.GaussianBlur(90)), tile)
    img = Image.composite(Image.new("RGBA", (N, N), (255, 255, 255, 255)), img,
                          glow.point(lambda v: v // 3))
    # thin bright rim along the top edge
    rim = layer()
    ImageDraw.Draw(rim).arc([CX - R + 6, CX - R + 6, CX + R - 6, CX + R - 6], 200, 340,
                           fill=(255, 255, 255, 90), width=10)
    img = Image.alpha_composite(img, rim.filter(ImageFilter.GaussianBlur(4)))

    shell = shell_points()
    opening = opening_points()
    guard = [(CX - 96, 730), (CX + 96, 730), (CX + 76, 850), (CX, 882), (CX - 76, 850)]

    # --- soft shadow of the glyph ---------------------------------------------
    sh = mask_from(lambda d: (d.polygon(shell, fill=255), d.polygon(guard, fill=255)))
    sh = ImageChops.offset(sh.filter(ImageFilter.GaussianBlur(26)), 14, 30)
    sh = ImageChops.multiply(sh.point(lambda v: int(v * 0.45)), tile)
    img = Image.composite(Image.new("RGBA", (N, N), (4, 26, 64, 255)), img, sh)

    # --- throat guard ---------------------------------------------------------
    gmask = mask_from(lambda d: d.polygon(guard, fill=255))
    img.paste(vertical_gradient((236, 242, 248, 255), (196, 208, 222, 255)), (0, 0), gmask)
    ImageDraw.Draw(img).line([(CX - 66, 806), (CX + 66, 806)], fill=(168, 182, 198, 255), width=8)

    # --- helmet shell ---------------------------------------------------------
    smask = mask_from(lambda d: d.polygon(shell, fill=255))
    img.paste(vertical_gradient((255, 255, 255, 255), (208, 220, 232, 255)), (0, 0), smask)
    # shading on the right side for volume
    side = mask_from(lambda d: d.ellipse([CX + 40, 140, CX + 420, 820], fill=90))
    side = ImageChops.multiply(side.filter(ImageFilter.GaussianBlur(60)), smask)
    img = Image.composite(Image.new("RGBA", (N, N), (150, 170, 196, 255)), img, side)

    # red stripe over the middle of the dome, down to the cage
    stripe = [(CX - 46, 150), (CX + 46, 150), (CX + 58, 380), (CX - 58, 380)]
    band = ImageChops.multiply(mask_from(lambda d: d.polygon(stripe, fill=255)), smask)
    img.paste(vertical_gradient((244, 80, 74, 255), (200, 36, 46, 255)), (0, 0), band)

    # --- face opening and cage ------------------------------------------------
    omask = mask_from(lambda d: d.polygon(opening, fill=255))
    img.paste(vertical_gradient((18, 48, 86, 255), (8, 26, 52, 255)), (0, 0), omask)
    cage = layer()
    dc = ImageDraw.Draw(cage)
    bar = (226, 232, 240, 255)
    # cat-eye cage: a centre bar splits two large eye windows, below them
    # a sparse grid
    dc.line([(CX, 360), (CX, 760)], fill=bar, width=22)
    for x in (-98, 98):
        dc.line([(CX + x, 490), (CX + x, 760)], fill=bar, width=20)
    for y in (490, 600, 690):
        dc.line([(CX - 230, y), (CX + 230, y)], fill=bar, width=20)
    cmask = ImageChops.multiply(cage.getchannel("A"), omask)
    cage.putalpha(cmask)
    cshadow = Image.new("RGBA", (N, N), (0, 0, 0, 255))
    cshadow.putalpha(ImageChops.multiply(ImageChops.offset(cmask, 5, 8).point(lambda v: int(v * 0.5)), omask))
    img = Image.alpha_composite(img, cshadow)
    img = Image.alpha_composite(img, cage)
    # rim around the opening
    ImageDraw.Draw(img).line(opening + [opening[0]], fill=(170, 186, 204, 255), width=12, joint="curve")

    # highlight on the dome
    hl = mask_from(lambda d: d.ellipse([CX - 190, 168, CX - 30, 290], fill=150))
    hl = ImageChops.multiply(hl.filter(ImageFilter.GaussianBlur(30)), smask)
    img = Image.composite(Image.new("RGBA", (N, N), (255, 255, 255, 255)), img, hl)

    # keep everything inside the tile
    img.putalpha(ImageChops.multiply(img.getchannel("A"), tile))
    return img


def main():
    img = render()
    if len(sys.argv) > 2 and sys.argv[1] == "--preview":
        img.save(sys.argv[2])
        return
    for s in SIZES:
        out = os.path.join(ROOT, "icons", "%dx%d" % (s, s), "harbour-hockeylive.png")
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.resize((s, s), Image.LANCZOS).save(out, optimize=True)
        print("wrote " + out)


if __name__ == "__main__":
    main()
