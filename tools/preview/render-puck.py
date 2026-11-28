#!/usr/bin/env python3
"""Render the cover background: a hockey puck flying towards the viewer.

Writes qml/images/cover-puck.png (RGBA, transparent background). The cover
shows it semi-transparent behind the scores. Drawn with Pillow at twice the
size and scaled down for smooth edges; a PNG so the phone needs no SVG
support for it.

Usage: python3 tools/preview/render-puck.py
"""
import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "qml", "images", "cover-puck.png")

S = 2                       # supersampling
W, H = 480 * S, 768 * S     # cover aspect (~0.625)
VP = (60 * S, 70 * S)       # vanishing point the puck comes from
C = (268 * S, 520 * S)      # centre of the puck's front face
RX, RY = 172 * S, 146 * S   # front face (seen almost head-on)
TILT = -18                  # degrees
DEPTH = 0.40                # how far the back face lies towards the VP
BACK_SCALE = 0.86           # perspective: the back face is smaller


def layer():
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


def ellipse_points(cx, cy, rx, ry, tilt, n=360):
    t = math.radians(tilt)
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        x, y = rx * math.cos(a), ry * math.sin(a)
        pts.append((cx + x * math.cos(t) - y * math.sin(t),
                    cy + x * math.sin(t) + y * math.cos(t)))
    return pts


def lerp(a, b, f):
    return a + (b - a) * f


def main():
    random.seed(7)
    img = layer()

    back_c = (lerp(C[0], VP[0], DEPTH * 0.35), lerp(C[1], VP[1], DEPTH * 0.35))
    front = ellipse_points(C[0], C[1], RX, RY, TILT)
    back = ellipse_points(back_c[0], back_c[1], RX * BACK_SCALE, RY * BACK_SCALE, TILT)

    # --- speed trails towards the vanishing point -------------------------
    trails = layer()
    d = ImageDraw.Draw(trails)
    for i in range(0, 360, 4):
        x, y = back[i]
        f = random.uniform(0.25, 0.75)
        ex, ey = lerp(x, VP[0], f), lerp(y, VP[1], f)
        alpha = random.randint(40, 120)
        d.line([(x, y), (ex, ey)], fill=(255, 255, 255, alpha), width=random.randint(1, 3) * S)
    # soft wake cone
    wake = layer()
    dw = ImageDraw.Draw(wake)
    dw.polygon([back[200], back[20], VP], fill=(200, 230, 255, 60))
    wake = wake.filter(ImageFilter.GaussianBlur(40 * S))
    trails = trails.filter(ImageFilter.GaussianBlur(2 * S))
    # fade the trails out towards the vanishing point
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    steps = 60
    for k in range(steps, 0, -1):
        f = k / steps
        r = int(f * math.hypot(W, H))
        md.ellipse([C[0] - r, C[1] - r, C[0] + r, C[1] + r], fill=int(255 * (1 - f) ** 0.6))
    trails.putalpha(ImageChops.multiply(trails.getchannel("A"), mask))
    wake.putalpha(ImageChops.multiply(wake.getchannel("A"), mask))
    img = Image.alpha_composite(img, wake)
    img = Image.alpha_composite(img, trails)

    # --- outer glow ---------------------------------------------------------
    glow = layer()
    ImageDraw.Draw(glow).polygon(front, fill=(170, 220, 255, 110))
    glow = glow.filter(ImageFilter.GaussianBlur(26 * S))
    img = Image.alpha_composite(img, glow)

    # --- side band (the cylinder between back and front face) --------------
    band = layer()
    db = ImageDraw.Draw(band)
    for i in range(360):
        j = (i + 1) % 360
        db.polygon([back[i], back[j], front[j], front[i]], fill=(34, 37, 44, 255))
    db.polygon(back, fill=(34, 37, 44, 255))
    # knurled grip texture on the band
    for i in range(0, 360, 3):
        shade = 96 if (i // 3) % 2 == 0 else 44
        db.line([back[i], front[i]], fill=(shade, shade + 4, shade + 10, 255), width=S)
    img = Image.alpha_composite(img, band)

    # --- front face ---------------------------------------------------------
    face = layer()
    df = ImageDraw.Draw(face)
    df.polygon(front, fill=(14, 15, 18, 255))
    # concentric shading: lighter towards the upper left (light source)
    for k in range(30, 0, -1):
        f = k / 30
        pts = ellipse_points(C[0] - (1 - f) * 40 * S, C[1] - (1 - f) * 50 * S, RX * f, RY * f, TILT)
        v = int(lerp(16, 46, 1 - f))
        df.polygon(pts, fill=(v, v + 2, v + 6, 255))
    # raised rim
    rim = ellipse_points(C[0], C[1], RX * 0.92, RY * 0.92, TILT)
    df.line(rim + [rim[0]], fill=(80, 86, 96, 255), width=3 * S)
    img = Image.alpha_composite(img, face)

    # --- highlights -----------------------------------------------------------
    hl = layer()
    dh = ImageDraw.Draw(hl)
    arc = front[150:300]
    dh.line(arc, fill=(255, 255, 255, 230), width=7 * S)
    arc2 = ellipse_points(C[0], C[1], RX * 0.92, RY * 0.92, TILT)[170:260]
    dh.line(arc2, fill=(210, 235, 255, 150), width=3 * S)
    hl = hl.filter(ImageFilter.GaussianBlur(3 * S))
    img = Image.alpha_composite(img, hl)
    sheen = layer()
    ImageDraw.Draw(sheen).ellipse([C[0] - 150 * S, C[1] - 140 * S, C[0] - 10 * S, C[1] - 60 * S],
                                  fill=(255, 255, 255, 38))
    sheen = sheen.filter(ImageFilter.GaussianBlur(24 * S))
    img = Image.alpha_composite(img, sheen)

    # --- ice spray -----------------------------------------------------------
    spray = layer()
    ds = ImageDraw.Draw(spray)
    for _ in range(260):
        a = random.uniform(0, 2 * math.pi)
        r = random.uniform(1.02, 1.45)
        x = C[0] + RX * r * math.cos(a)
        y = C[1] + RY * r * math.sin(a)
        size = random.uniform(1, 4.5) * S
        ds.ellipse([x - size, y - size, x + size, y + size],
                   fill=(235, 248, 255, random.randint(90, 220)))
    spray = spray.filter(ImageFilter.GaussianBlur(1.2 * S))
    img = Image.alpha_composite(img, spray)

    img = img.resize((W // S, H // S), Image.LANCZOS)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    img.save(OUT, optimize=True)
    print("wrote " + OUT)


if __name__ == "__main__":
    main()
