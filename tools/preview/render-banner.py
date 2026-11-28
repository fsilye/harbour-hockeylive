#!/usr/bin/env python3
"""Render a promotional banner (e.g. for forum.sailfishos.org).

Left: the app icon, name, tagline and the logos of the four leagues.
Right: a skater shooting at a goalie in front of the net.

The league logos belong to the leagues and are not part of this
repository: pass a directory with ehl.png, liiga.png/.webp, shl.png and
metal.png.

Usage: python3 tools/preview/render-banner.py LOGO_DIR OUT.png
"""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import importlib.util  # noqa: E402

S = 2                      # supersampling
W, H = 1600, 640
FONT_BOLD = "/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf"
FONT_REG = "/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf"
ICE_Y = 560                # ice surface (skates touch it)


def P(x, y):
    return (x * S, y * S)


def layer():
    return Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))


def gradient(w, h, stops, horizontal=False):
    """stops: [(pos 0..1, (r, g, b, a)), ...]"""
    n = w if horizontal else h
    line = Image.new("RGBA", (n, 1))
    for i in range(n):
        f = i / max(1, n - 1)
        for k in range(len(stops) - 1):
            p0, c0 = stops[k]
            p1, c1 = stops[k + 1]
            if p0 <= f <= p1:
                t = (f - p0) / max(1e-6, p1 - p0)
                line.putpixel((i, 0), tuple(int(c0[j] + (c1[j] - c0[j]) * t) for j in range(4)))
                break
    if horizontal:
        return line.resize((w, h))
    return line.transpose(Image.ROTATE_270).transpose(Image.FLIP_LEFT_RIGHT).resize((w, h))


def limb(d, a, b, width, fill):
    d.line([P(*a), P(*b)], fill=fill, width=int(width * S))
    r = width * S / 2
    for (x, y) in (a, b):
        d.ellipse([x * S - r, y * S - r, x * S + r, y * S + r], fill=fill)


def background():
    img = gradient(W * S, H * S, [(0, (8, 22, 44, 255)), (0.55, (14, 44, 84, 255)), (1, (10, 30, 60, 255))])
    # arena lights
    glow = layer()
    g = ImageDraw.Draw(glow)
    for cx, r, a in ((1180, 420, 70), (1450, 300, 50), (300, 380, 40)):
        g.ellipse([P(cx - r, -r * 0.6), P(cx + r, r * 0.9)], fill=(120, 190, 255, a))
    img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(90 * S)))
    # light beams from the roof
    beams = layer()
    b = ImageDraw.Draw(beams)
    for x0, x1, x2 in ((1100, 980, 1260), (1420, 1330, 1560)):
        b.polygon([P(x0, -10), P(x1, ICE_Y), P(x2, ICE_Y)], fill=(170, 215, 255, 26))
    img = Image.alpha_composite(img, beams.filter(ImageFilter.GaussianBlur(18 * S)))
    return img


def ice(img):
    ice_l = layer()
    d = ImageDraw.Draw(ice_l)
    top = ICE_Y - 30
    d.rectangle([P(0, top), P(W, H)], fill=(255, 255, 255, 255))
    grad = gradient(W * S, (H - top) * S, [(0, (196, 224, 246, 255)), (0.3, (226, 241, 252, 255)), (1, (176, 210, 236, 255))])
    ice_l.paste(grad, (0, top * S))
    # fade the ice out towards the text side
    fade = gradient(W * S, H * S, [(0, (0, 0, 0, 0)), (0.36, (0, 0, 0, 0)), (0.52, (0, 0, 0, 255)), (1, (0, 0, 0, 255))], horizontal=True)
    ice_l.putalpha(ImageChops.multiply(ice_l.getchannel("A"), fade.getchannel("A")))
    img = Image.alpha_composite(img, ice_l)
    d = ImageDraw.Draw(img)
    # goal crease and goal line
    d.chord([P(1250, ICE_Y - 32), P(1560, ICE_Y + 52)], 180, 360, fill=(120, 182, 236, 200))
    d.line([P(1000, ICE_Y + 4), P(W, ICE_Y + 4)], fill=(214, 62, 66, 220), width=4 * S)
    # board line at the back
    d.line([P(820, ICE_Y - 30), P(W, ICE_Y - 30)], fill=(250, 252, 255, 160), width=3 * S)
    return img


def net(img):
    n = layer()
    d = ImageDraw.Draw(n)
    lp, rp, top, base = 1312, 1500, 352, ICE_Y + 2
    dx, dy = 52, -26                      # depth of the net (back frame)
    mesh = (236, 244, 252, 120)
    # netting: back panel and roof
    for i in range(0, 13):
        x = lp + dx + (rp - lp) * i / 12
        d.line([P(x, top + dy), P(x, base + dy * 0.2)], fill=mesh, width=S)
    for j in range(0, 9):
        y = top + dy + (base - top) * j / 8
        d.line([P(lp + dx, y), P(rp + dx, y)], fill=mesh, width=S)
    for i in range(0, 13):
        x = lp + (rp - lp) * i / 12
        d.line([P(x, top), P(x + dx, top + dy)], fill=mesh, width=S)
    d.line([P(rp, top), P(rp + dx, top + dy)], fill=(236, 244, 252, 200), width=2 * S)
    d.line([P(rp + dx, top + dy), P(rp + dx, base + dy * 0.2)], fill=(236, 244, 252, 200), width=2 * S)
    img = Image.alpha_composite(img, n)
    d = ImageDraw.Draw(img)
    red = (222, 48, 54, 255)
    d.line([P(lp, base), P(lp, top), P(rp, top), P(rp, base)], fill=red, width=9 * S, joint="curve")
    return img


def goalie(img):
    g = layer()
    d = ImageDraw.Draw(g)
    c = (232, 242, 252, 255)
    dark = (40, 70, 110, 255)
    cx = 1404
    # pads flat on the ice (butterfly)
    d.rounded_rectangle([P(cx - 112, ICE_Y - 38), P(cx - 6, ICE_Y + 4)], radius=14 * S, fill=c)
    d.rounded_rectangle([P(cx + 6, ICE_Y - 38), P(cx + 112, ICE_Y + 4)], radius=14 * S, fill=c)
    for k in range(4):                                     # pad rolls
        x = cx - 98 + k * 24
        d.line([P(x, ICE_Y - 32), P(x, ICE_Y - 2)], fill=(190, 208, 228, 255), width=2 * S)
        x = cx + 26 + k * 24
        d.line([P(x, ICE_Y - 32), P(x, ICE_Y - 2)], fill=(190, 208, 228, 255), width=2 * S)
    # body
    d.polygon([P(cx - 58, ICE_Y - 40), P(cx + 58, ICE_Y - 40), P(cx + 62, 420), P(cx + 46, 392),
               P(cx - 46, 392), P(cx - 62, 420)], fill=c)
    d.rounded_rectangle([P(cx - 66, 388), P(cx + 66, 440)], radius=26 * S, fill=c)
    # stripe on the jersey
    d.rectangle([P(cx - 60, 452), P(cx + 60, 470)], fill=(58, 150, 220, 255))
    # glove arm raised towards the shot, catching glove
    limb(d, (cx - 56, 404), (cx - 100, 440), 26, c)
    limb(d, (cx - 100, 440), (cx - 118, 392), 24, c)
    d.ellipse([P(cx - 152, 352), P(cx - 94, 408)], fill=c)
    d.chord([P(cx - 146, 360), P(cx - 100, 402)], 200, 340, fill=(190, 208, 228, 255))
    # blocker arm and stick paddle on the ice
    limb(d, (cx + 56, 404), (cx + 96, 452), 26, c)
    d.rounded_rectangle([P(cx + 80, 432), P(cx + 124, 492)], radius=8 * S, fill=c)
    d.line([P(cx + 102, 488), P(cx + 30, ICE_Y - 6)], fill=c, width=8 * S)
    d.polygon([P(cx - 40, ICE_Y - 8), P(cx + 36, ICE_Y - 10), P(cx + 36, ICE_Y + 2), P(cx - 40, ICE_Y + 2)], fill=c)
    # mask with cage (the app icon's goalie mask, seen from the front)
    d.ellipse([P(cx - 34, 318), P(cx + 34, 398)], fill=c)
    d.rounded_rectangle([P(cx - 20, 348), P(cx + 20, 388)], radius=10 * S, fill=dark)
    for x in (-8, 8):
        d.line([P(cx + x, 346), P(cx + x, 390)], fill=c, width=3 * S)
    for y in (360, 374):
        d.line([P(cx - 20, y), P(cx + 20, y)], fill=c, width=3 * S)
    d.rectangle([P(cx - 7, 318), P(cx + 7, 346)], fill=(222, 48, 54, 255))
    shadow = g.getchannel("A").filter(ImageFilter.GaussianBlur(10 * S))
    sh = Image.new("RGBA", g.size, (4, 20, 40, 255))
    sh.putalpha(ImageChops.offset(shadow, 6 * S, 8 * S).point(lambda v: int(v * 0.4)))
    img = Image.alpha_composite(img, sh)
    return Image.alpha_composite(img, g)


def shooter(img):
    s = layer()
    d = ImageDraw.Draw(s)
    c = (244, 248, 252, 255)
    stick = (238, 244, 250, 255)
    hip = (930, 430)
    shoulder = (990, 346)
    # legs: back leg pushing off, front leg bent
    limb(d, hip, (880, 488), 40, c)
    limb(d, (880, 488), (818, 538), 34, c)
    limb(d, hip, (980, 494), 40, c)
    limb(d, (980, 494), (962, 548), 34, c)
    # skates
    d.rounded_rectangle([P(790, 530), P(850, 552)], radius=8 * S, fill=c)
    d.line([P(786, 556), P(852, 556)], fill=(170, 196, 220, 255), width=3 * S)
    d.rounded_rectangle([P(946, 540), P(1010, 560)], radius=8 * S, fill=c)
    d.line([P(942, 562), P(1012, 562)], fill=(170, 196, 220, 255), width=3 * S)
    # torso leaning into the shot (pants, then jersey)
    limb(d, (hip[0] - 2, hip[1] - 2), (hip[0] + 18, hip[1] - 30), 58, c)
    limb(d, (hip[0] + 14, hip[1] - 34), (shoulder[0] - 4, shoulder[1] + 2), 54, c)
    # neck
    limb(d, (shoulder[0] + 6, shoulder[1] - 6), (1028, 326), 22, c)
    # helmet with visor
    d.ellipse([P(1006, 280), P(1062, 336)], fill=c)
    d.rounded_rectangle([P(1040, 304), P(1070, 318)], radius=6 * S, fill=(120, 170, 220, 255))
    # arms to the stick: top hand near the hip, lower hand forward
    top_hand = (1000, 398)
    low_hand = (1052, 430)
    limb(d, (shoulder[0] - 12, shoulder[1] + 6), (980, 386), 24, c)
    limb(d, (980, 386), top_hand, 22, c)
    limb(d, (shoulder[0] + 18, shoulder[1] + 8), (1036, 386), 24, c)
    limb(d, (1036, 386), low_hand, 22, c)
    # stick: shaft through both hands to the blade on the ice
    blade_heel = (1104, ICE_Y - 6)
    d.line([P(960, 368), P(*blade_heel)], fill=stick, width=9 * S)
    d.line([P(*blade_heel), P(1146, ICE_Y - 10)], fill=stick, width=11 * S)
    for p in (top_hand, low_hand):
        d.ellipse([P(p[0] - 14, p[1] - 14), P(p[0] + 14, p[1] + 14)], fill=c)
    # jersey stripes
    d.line([P(958, 392), P(1000, 372)], fill=(58, 150, 220, 255), width=10 * S)
    shadow = s.getchannel("A").filter(ImageFilter.GaussianBlur(10 * S))
    sh = Image.new("RGBA", s.size, (4, 20, 40, 255))
    sh.putalpha(ImageChops.offset(shadow, 8 * S, 6 * S).point(lambda v: int(v * 0.35)))
    img = Image.alpha_composite(img, sh)
    img = Image.alpha_composite(img, s)
    # ice spray from the skates
    spray = layer()
    sp = ImageDraw.Draw(spray)
    import random
    random.seed(3)
    for _ in range(140):
        a = random.uniform(math.pi * 0.95, math.pi * 1.35)
        r = random.uniform(10, 70)
        x = 830 + r * math.cos(a)
        y = ICE_Y - 6 + r * math.sin(a) * 0.5
        q = random.uniform(1.2, 3.2)
        sp.ellipse([P(x - q, y - q), P(x + q, y + q)], fill=(255, 255, 255, random.randint(120, 230)))
    return Image.alpha_composite(img, spray.filter(ImageFilter.GaussianBlur(0.6 * S)))


def puck(img):
    start = (1152, ICE_Y - 16)
    end = (1270, 368)                     # top corner, glove side
    tr = layer()
    d = ImageDraw.Draw(tr)
    steps = 40
    for i in range(steps):
        f0 = i / steps
        f1 = (i + 1) / steps
        a = int(220 * f1 ** 1.6)
        w = int((2 + 12 * f1) * S)
        p0 = (start[0] + (end[0] - start[0]) * f0, start[1] + (end[1] - start[1]) * f0)
        p1 = (start[0] + (end[0] - start[0]) * f1, start[1] + (end[1] - start[1]) * f1)
        d.line([P(*p0), P(*p1)], fill=(220, 240, 255, a), width=w)
    img = Image.alpha_composite(img, tr.filter(ImageFilter.GaussianBlur(3 * S)))
    d = ImageDraw.Draw(img)
    x, y = end
    d.ellipse([P(x - 15, y - 10), P(x + 15, y + 10)], fill=(12, 14, 18, 255), outline=(150, 170, 196, 255), width=2 * S)
    d.ellipse([P(x - 15, y - 14), P(x + 15, y + 6)], fill=(26, 28, 34, 255), outline=(120, 140, 166, 255), width=2 * S)
    # speed lines
    for k, off in enumerate((-16, 0, 16)):
        d.line([P(x - 70 - k * 12, y + 34 + off), P(x - 30, y + 10 + off * 0.5)], fill=(220, 240, 255, 150), width=2 * S)
    return img


def text_side(img, logo_dir, icon):
    # darken the left side for contrast
    shade = gradient(W * S, H * S, [(0, (6, 16, 34, 215)), (0.40, (6, 16, 34, 150)), (0.56, (6, 16, 34, 0)), (1, (6, 16, 34, 0))], horizontal=True)
    img = Image.alpha_composite(img, shade)

    ic = icon.resize((200 * S, 200 * S), Image.LANCZOS)
    img.alpha_composite(ic, P(64, 70))

    d = ImageDraw.Draw(img)
    title = ImageFont.truetype(FONT_BOLD, 96 * S)
    sub = ImageFont.truetype(FONT_REG, 31 * S)
    small = ImageFont.truetype(FONT_REG, 19 * S)
    d.text(P(292, 78), "Hockey Live", font=title, fill=(255, 255, 255, 255))
    d.text(P(296, 206), "Live scores, standings, schedules", font=sub, fill=(196, 224, 248, 255))
    d.text(P(296, 248), "and statistics for Sailfish OS", font=sub, fill=(196, 224, 248, 255))

    # league logos with country names
    names = [("ehl", "Norway"), ("liiga", "Finland"), ("shl", "Sweden"), ("metal", "Denmark")]
    x = 66
    lh = 78
    chip_w, chip_h = 152, 112
    for key, country in names:
        path = None
        for ext in (".png", ".webp"):
            p = os.path.join(logo_dir, key + ext)
            if os.path.exists(p):
                path = p
                break
        if not path:
            continue
        lg = Image.open(path).convert("RGBA")
        bbox = lg.getchannel("A").getbbox()
        if bbox:
            lg = lg.crop(bbox)
        w = int(lg.size[0] * lh / lg.size[1])
        if w > chip_w - 24:                           # wide logos (SHL)
            w = chip_w - 24
        h = int(lg.size[1] * w / lg.size[0])
        lg = lg.resize((w * S, h * S), Image.LANCZOS)
        # every logo on the same rounded chip, light enough for the dark
        # logos (EHL, Liiga) and dark enough for the white one (SHL)
        chip = layer()
        ImageDraw.Draw(chip).rounded_rectangle([P(x, 352), P(x + chip_w, 352 + chip_h)], radius=18 * S,
                                               fill=(64, 116, 172, 255), outline=(120, 170, 220, 255), width=2 * S)
        img = Image.alpha_composite(img, chip)
        d = ImageDraw.Draw(img)
        img.alpha_composite(lg, P(x + (chip_w - w) // 2, 352 + (chip_h - h) // 2))
        tw = d.textlength(country, font=small) / S
        d.text(P(x + (chip_w - tw) / 2, 474), country, font=small, fill=(150, 186, 220, 255))
        x += chip_w + 26

    d.text(P(66, 548), "Native Silica app  ·  Live updates  ·  Favorite teams  ·  5 languages",
           font=small, fill=(150, 186, 220, 255))
    return img


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 1
    logo_dir, out = sys.argv[1], sys.argv[2]
    spec = importlib.util.spec_from_file_location("icons", os.path.join(HERE, "render-icons.py"))
    icons = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(icons)
    icon = icons.render()

    img = background()
    img = ice(img)
    img = net(img)
    img = goalie(img)
    img = shooter(img)
    img = puck(img)
    img = text_side(img, logo_dir, icon)
    img = img.resize((W, H), Image.LANCZOS).convert("RGB")
    img.save(out, optimize=True)
    print("wrote " + out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
