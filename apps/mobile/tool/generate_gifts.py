#!/usr/bin/env python3
"""Generate the transparent PNG gift catalogue used by the Flutter app.

Run from apps/mobile: python3 tool/generate_gifts.py
"""
from __future__ import annotations

import json
import math
import os
from dataclasses import dataclass

from PIL import Image, ImageDraw, ImageFilter

BASE = 512
SS = 2
SIZE = BASE * SS
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "gifts")
CATALOG_PATH = os.path.join(OUT_DIR, "catalog.json")


def sc(value: float) -> int:
    return int(round(value * SS))


def color(value: str, alpha: int = 255):
    value = value.lstrip("#")
    return (int(value[0:2], 16), int(value[2:4], 16), int(value[4:6], 16), alpha)


WHITE = color("#FFFFFF")
TRANSPARENT = (0, 0, 0, 0)


def E(d: ImageDraw.ImageDraw, cx, cy, rx, ry, fill):
    d.ellipse([sc(cx - rx), sc(cy - ry), sc(cx + rx), sc(cy + ry)], fill=fill)


def R(d: ImageDraw.ImageDraw, x1, y1, x2, y2, radius, fill):
    d.rounded_rectangle(
        [sc(x1), sc(y1), sc(x2), sc(y2)], radius=sc(radius), fill=fill
    )


def POLY(d: ImageDraw.ImageDraw, points, fill):
    d.polygon([(sc(x), sc(y)) for x, y in points], fill=fill)


def LINE(d: ImageDraw.ImageDraw, points, fill, width):
    d.line([(sc(x), sc(y)) for x, y in points], fill=fill, width=sc(width), joint="curve")


def ARC(d: ImageDraw.ImageDraw, x1, y1, x2, y2, start, end, fill, width):
    d.arc(
        [sc(x1), sc(y1), sc(x2), sc(y2)],
        start=start,
        end=end,
        fill=fill,
        width=sc(width),
    )


def sparkle(d: ImageDraw.ImageDraw, cx, cy, radius, fill):
    POLY(
        d,
        [
            (cx, cy - radius),
            (cx + radius * 0.22, cy - radius * 0.22),
            (cx + radius, cy),
            (cx + radius * 0.22, cy + radius * 0.22),
            (cx, cy + radius),
            (cx - radius * 0.22, cy + radius * 0.22),
            (cx - radius, cy),
            (cx - radius * 0.22, cy - radius * 0.22),
        ],
        fill,
    )


def sparkles(d: ImageDraw.ImageDraw, p: "Palette"):
    sparkle(d, 92, 110, 18, p.light_alpha(150))
    sparkle(d, 426, 140, 13, WHITE[:3] + (130,))
    sparkle(d, 405, 408, 15, p.accent_alpha(120))
    sparkle(d, 108, 396, 9, p.light_alpha(95))


def rot_ellipse(cx, cy, rx, ry, angle):
    points = []
    rad = math.radians(angle)
    cos_a, sin_a = math.cos(rad), math.sin(rad)
    for i in range(48):
        t = 2 * math.pi * i / 48
        x = rx * math.cos(t)
        y = ry * math.sin(t)
        points.append((cx + x * cos_a - y * sin_a, cy + x * sin_a + y * cos_a))
    return points


def draw_rot_ellipse(d, cx, cy, rx, ry, angle, fill):
    POLY(d, rot_ellipse(cx, cy, rx, ry, angle), fill)


def heart_points(cx, cy, size, angle=0):
    pts = []
    rad = math.radians(angle)
    cos_a, sin_a = math.cos(rad), math.sin(rad)
    scale = size / 32.0
    for i in range(64):
        t = 2 * math.pi * i / 64
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        px, py = x * scale, -y * scale
        pts.append((cx + px * cos_a - py * sin_a, cy + px * sin_a + py * cos_a))
    return pts


def star_points(cx, cy, outer, inner, points=5, rotation=-90):
    result = []
    for i in range(points * 2):
        radius = outer if i % 2 == 0 else inner
        angle = math.radians(rotation + i * 180 / points)
        result.append((cx + radius * math.cos(angle), cy + radius * math.sin(angle)))
    return result


def paste_mask(im: Image.Image, mask: Image.Image, fill):
    layer = Image.new("RGBA", (SIZE, SIZE), TRANSPARENT)
    layer.paste(fill, (0, 0), mask)
    im.alpha_composite(layer)


@dataclass(frozen=True)
class Palette:
    primary: str
    dark: str
    light: str
    accent: str
    leaf: str
    leaf_dark: str

    def c(self, which: str, alpha: int = 255):
        return color(getattr(self, which), alpha)

    def light_alpha(self, alpha):
        return self.c("light", alpha)

    def accent_alpha(self, alpha):
        return self.c("accent", alpha)


BASE_PALETTES = {
    "rose": Palette("#E84A6A", "#9E173D", "#FF9DB4", "#FFD1DC", "#3FAE64", "#1D6B3B"),
    "heart": Palette("#FF4D6D", "#A80F34", "#FF9BB0", "#FFD0DA", "#3FAE64", "#1D6B3B"),
    "star": Palette("#FFD45A", "#B4770B", "#FFF3A6", "#FFF9D9", "#3FAE64", "#1D6B3B"),
    "diamond": Palette("#68D8FF", "#1D7FBF", "#C9F5FF", "#EAFBFF", "#3FAE64", "#1D6B3B"),
    "crown": Palette("#FFD45A", "#B4770B", "#FFF0A6", "#FF6B9A", "#3FAE64", "#1D6B3B"),
    "ring": Palette("#FFD45A", "#B4770B", "#FFF0A6", "#72E0FF", "#3FAE64", "#1D6B3B"),
    "cake": Palette("#FF8FB1", "#A93661", "#FFD1DF", "#FFD45A", "#3FAE64", "#1D6B3B"),
    "teddy": Palette("#B97A4A", "#6E3B1E", "#E0B088", "#FFD1DC", "#3FAE64", "#1D6B3B"),
    "balloon": Palette("#FF5C8A", "#A81347", "#FFA6C1", "#FFFFFF", "#3FAE64", "#1D6B3B"),
    "giftbox": Palette("#FF5C8A", "#A81347", "#FFA6C1", "#FFD45A", "#3FAE64", "#1D6B3B"),
    "rocket": Palette("#E8EDF7", "#566078", "#FFFFFF", "#FF5C5C", "#3FAE64", "#1D6B3B"),
    "planet": Palette("#FF9F5A", "#A94E17", "#FFD1A6", "#5CD6FF", "#3FAE64", "#1D6B3B"),
    "moon": Palette("#FFE58A", "#B48312", "#FFF6C4", "#FFFFFF", "#3FAE64", "#1D6B3B"),
    "sun": Palette("#FFC93C", "#B4770B", "#FFE58A", "#FF8A3D", "#3FAE64", "#1D6B3B"),
    "lightning": Palette("#FFD93D", "#B8860B", "#FFF3A6", "#FFFFFF", "#3FAE64", "#1D6B3B"),
    "flame": Palette("#FF6B3D", "#A92A0C", "#FFB36B", "#FFD93D", "#3FAE64", "#1D6B3B"),
    "clover": Palette("#55C56A", "#1D6B3B", "#A6F0B0", "#FFD45A", "#3FAE64", "#1D6B3B"),
    "horseshoe": Palette("#FFD45A", "#B4770B", "#FFF0A6", "#5C6B7A", "#3FAE64", "#1D6B3B"),
    "champagne": Palette("#FFD45A", "#B4770B", "#FFF0A6", "#FFF7E0", "#3FAE64", "#1D6B3B"),
    "microphone": Palette("#B8C2D6", "#4A5368", "#E8EDF7", "#FF5C8A", "#3FAE64", "#1D6B3B"),
    "guitar": Palette("#D98B4A", "#7A3E14", "#F0C090", "#FFD45A", "#3FAE64", "#1D6B3B"),
    "trophy": Palette("#FFD45A", "#B4770B", "#FFF0A6", "#8B5E3C", "#3FAE64", "#1D6B3B"),
    "medal": Palette("#FFD45A", "#B4770B", "#FFF0A6", "#FF5C5C", "#3FAE64", "#1D6B3B"),
    "car": Palette("#FF5C5C", "#9E1E1E", "#FFA6A6", "#8CC5DF", "#3FAE64", "#1D6B3B"),
    "yacht": Palette("#F4F8FF", "#65718A", "#FFFFFF", "#5CD6FF", "#3FAE64", "#1D6B3B"),
}

THEMES = {
    "": ("", "Klasik", 1),
    "_altin": ("Altın ", "Altın", 6),
    "_neon": ("Neon ", "Neon", 25),
    "_koz": ("Kozmik ", "Kozmik", 100),
}
THEME_COLORS = {
    "_altin": ("#F0B23C", "#7A4300", "#FFE0A0"),
    "_neon": ("#FF4FD8", "#7C166F", "#FFA8F0"),
    "_koz": ("#7C5CFF", "#22135C", "#C5B4FF"),
}


def theme_palette(key: str, theme: str) -> Palette:
    base = BASE_PALETTES[key]
    if not theme:
        return base
    primary, dark, light = THEME_COLORS[theme]
    return Palette(primary, dark, light, base.accent, base.leaf, base.leaf_dark)


def draw_rose(im, d, p):
    LINE(d, [(256, 302), (256, 448)], p.c("leaf_dark"), 18)
    LINE(d, [(256, 302), (256, 448)], p.c("leaf"), 12)
    draw_rot_ellipse(d, 207, 346, 40, 18, -28, p.c("leaf_dark"))
    draw_rot_ellipse(d, 207, 344, 37, 15, -28, p.c("leaf"))
    draw_rot_ellipse(d, 307, 376, 42, 18, 30, p.c("leaf_dark"))
    draw_rot_ellipse(d, 307, 374, 39, 15, 30, p.c("leaf"))
    for i in range(7):
        angle = math.radians(i * 360 / 7)
        cx = 256 + math.cos(angle) * 56
        cy = 218 + math.sin(angle) * 56
        draw_rot_ellipse(d, cx, cy, 64, 45, math.degrees(angle) + 90, p.c("dark") if i % 2 == 0 else p.c("primary"))
    for i in range(5):
        angle = math.radians(i * 360 / 5 + 18)
        cx = 256 + math.cos(angle) * 31
        cy = 218 + math.sin(angle) * 31
        draw_rot_ellipse(d, cx, cy, 52, 37, math.degrees(angle) + 90, p.c("primary") if i % 2 == 0 else p.c("light"))
    E(d, 256, 218, 36, 36, p.c("dark"))
    E(d, 256, 218, 27, 27, p.c("primary"))
    E(d, 247, 208, 12, 9, p.light_alpha(170))


def draw_heart(im, d, p):
    POLY(d, heart_points(256, 246, 184), p.c("primary"))


def draw_star(im, d, p):
    POLY(d, star_points(256, 268, 180, 78), p.c("dark"))
    POLY(d, star_points(256, 252, 173, 74), p.c("primary"))
    POLY(d, star_points(242, 232, 70, 30), p.light_alpha(90))


def draw_diamond(im, d, p):
    POLY(d, [(190, 151), (322, 151), (361, 216), (382, 301), (256, 438), (130, 301), (151, 216)], p.c("dark"))
    POLY(d, [(190, 148), (322, 148), (360, 213), (152, 213)], p.c("light"))
    POLY(d, [(152, 213), (256, 213), (130, 300)], p.c("primary"))
    POLY(d, [(256, 213), (360, 213), (382, 300)], p.c("dark"))
    POLY(d, [(190, 148), (256, 213), (360, 213), (322, 148)], p.light_alpha(210))
    POLY(d, [(130, 300), (256, 300), (256, 438)], p.c("primary"))
    POLY(d, [(256, 300), (382, 300), (256, 438)], p.c("dark"))
    POLY(d, [(256, 213), (256, 300), (177, 300)], p.light_alpha(135))
    LINE(d, [(152, 213), (256, 300), (360, 213)], WHITE[:3] + (95,), 3)
    LINE(d, [(130, 300), (382, 300)], WHITE[:3] + (70,), 3)
    sparkle(d, 240, 180, 16, WHITE[:3] + (190,))


def draw_crown(im, d, p):
    POLY(d, [(132, 330), (154, 188), (220, 272), (256, 160), (292, 272), (358, 188), (380, 330)], p.c("primary"))
    POLY(d, [(132, 330), (380, 330), (380, 374), (132, 374)], p.c("dark"))
    R(d, 132, 320, 380, 378, 16, p.c("primary"))
    R(d, 132, 344, 380, 378, 10, p.c("dark"))
    for cx, cy, radius in [(154, 188, 21), (256, 160, 24), (358, 188, 21), (190, 332, 15), (256, 332, 17), (322, 332, 15)]:
        E(d, cx, cy, radius, radius, p.c("accent"))
        E(d, cx - radius * 0.18, cy - radius * 0.22, radius * 0.36, radius * 0.3, WHITE[:3] + (150,))
    LINE(d, [(132, 360), (380, 360)], p.light_alpha(90), 4)


def draw_ring(im, d, p):
    d.ellipse([sc(150), sc(218), sc(362), sc(436)], outline=p.c("dark"), width=sc(40))
    d.ellipse([sc(150), sc(218), sc(362), sc(436)], outline=p.c("primary"), width=sc(28))
    ARC(d, 168, 236, 344, 418, 195, 330, p.light_alpha(150), 7)
    POLY(d, [(256, 124), (316, 196), (256, 278), (196, 196)], p.c("dark"))
    POLY(d, [(256, 128), (306, 196), (256, 266), (206, 196)], p.c("accent"))
    POLY(d, [(256, 128), (256, 196), (206, 196)], WHITE[:3] + (135,))
    POLY(d, [(256, 196), (306, 196), (256, 266)], p.c("dark", 70))


def draw_cake(im, d, p):
    E(d, 256, 446, 155, 25, WHITE[:3] + (35,))
    R(d, 148, 310, 364, 431, 24, p.c("dark"))
    R(d, 148, 300, 364, 412, 24, p.c("primary"))
    R(d, 164, 254, 348, 335, 20, p.c("light"))
    R(d, 178, 211, 334, 276, 18, color("#FFF5FA"))
    for x in [188, 222, 256, 290, 324]:
        E(d, x, 279, 15, 15, color("#FFF5FA"))
    for x in [205, 256, 307]:
        LINE(d, [(x, 210), (x, 166)], p.c("accent"), 7)
        POLY(d, [(x, 148), (x + 13, 170), (x, 181), (x - 13, 170)], p.c("accent"))
        E(d, x, 169, 5, 8, WHITE[:3] + (180,))
    for x, y, c in [(186, 315, p.c("accent")), (228, 340, p.c("light")), (288, 322, p.c("accent")), (326, 344, p.c("light")), (260, 365, p.c("accent"))]:
        draw_rot_ellipse(d, x, y, 7, 3, 25, c)


def draw_teddy(im, d, p):
    E(d, 184, 177, 38, 38, p.c("dark"))
    E(d, 328, 177, 38, 38, p.c("dark"))
    E(d, 184, 177, 30, 30, p.c("primary"))
    E(d, 328, 177, 30, 30, p.c("primary"))
    E(d, 184, 177, 16, 16, p.c("accent"))
    E(d, 328, 177, 16, 16, p.c("accent"))
    E(d, 256, 358, 104, 110, p.c("dark"))
    E(d, 256, 348, 100, 105, p.c("primary"))
    E(d, 172, 330, 34, 76, p.c("dark"))
    E(d, 340, 330, 34, 76, p.c("dark"))
    E(d, 172, 325, 29, 70, p.c("primary"))
    E(d, 340, 325, 29, 70, p.c("primary"))
    E(d, 256, 232, 94, 89, p.c("dark"))
    E(d, 256, 224, 90, 85, p.c("primary"))
    E(d, 256, 249, 45, 34, p.c("light"))
    E(d, 225, 207, 9, 11, p.c("dark"))
    E(d, 287, 207, 9, 11, p.c("dark"))
    E(d, 256, 239, 13, 10, p.c("dark"))
    LINE(d, [(256, 248), (256, 258)], p.c("dark"), 5)
    ARC(d, 235, 247, 257, 270, 20, 150, p.c("dark"), 4)
    ARC(d, 255, 247, 277, 270, 30, 160, p.c("dark"), 4)
    E(d, 256, 348, 58, 64, p.c("light"))
    E(d, 211, 438, 35, 24, p.c("dark"))
    E(d, 301, 438, 35, 24, p.c("dark"))


def draw_balloon(im, d, p):
    LINE(d, [(256, 315), (247, 365), (265, 410), (250, 455)], p.light_alpha(190), 5)
    POLY(d, [(242, 302), (270, 302), (256, 326)], p.c("dark"))
    E(d, 256, 208, 104, 114, p.c("dark"))
    E(d, 256, 200, 100, 110, p.c("primary"))
    E(d, 220, 160, 28, 42, WHITE[:3] + (80,))
    sparkle(d, 348, 180, 15, WHITE[:3] + (155,))


def draw_giftbox(im, d, p):
    R(d, 142, 244, 370, 426, 28, p.c("dark"))
    R(d, 142, 234, 370, 420, 28, p.c("primary"))
    R(d, 126, 198, 386, 266, 20, p.c("dark"))
    R(d, 126, 190, 386, 258, 20, p.c("primary"))
    R(d, 236, 190, 276, 420, 4, p.c("accent"))
    R(d, 142, 298, 370, 342, 4, p.c("accent"))
    draw_rot_ellipse(d, 218, 172, 52, 30, -20, p.c("accent"))
    draw_rot_ellipse(d, 294, 172, 52, 30, 20, p.c("accent"))
    E(d, 256, 184, 22, 22, p.c("dark"))
    E(d, 256, 181, 16, 16, p.c("accent"))
    R(d, 166, 252, 204, 264, 6, WHITE[:3] + (65,))
    sparkle(d, 210, 220, 12, WHITE[:3] + (120,))


def draw_rocket(im, d, p):
    POLY(d, [(232, 365), (194, 438), (236, 417)], p.c("dark"))
    POLY(d, [(280, 365), (318, 438), (276, 417)], p.c("dark"))
    POLY(d, [(256, 74), (318, 198), (318, 365), (194, 365), (194, 198)], p.c("dark"))
    POLY(d, [(256, 82), (310, 202), (310, 356), (202, 356), (202, 202)], p.c("primary"))
    POLY(d, [(256, 82), (310, 202), (256, 216), (202, 202)], p.c("light"))
    E(d, 256, 251, 43, 43, p.c("dark"))
    E(d, 256, 251, 34, 34, p.c("accent"))
    E(d, 244, 239, 12, 9, WHITE[:3] + (140,))
    POLY(d, [(220, 382), (256, 470), (292, 382)], p.c("accent"))
    POLY(d, [(236, 382), (256, 438), (276, 382)], p.light_alpha(210))
    POLY(d, [(244, 382), (256, 413), (268, 382)], WHITE[:3] + (210,))
    LINE(d, [(222, 300), (290, 300)], p.c("dark", 55), 4)


def draw_planet(im, d, p):
    d.ellipse([sc(96), sc(206), sc(416), sc(316)], outline=p.c("accent"), width=sc(24))
    d.ellipse([sc(96), sc(206), sc(416), sc(316)], outline=p.c("dark", 85), width=sc(5))
    E(d, 256, 256, 116, 116, p.c("dark"))
    E(d, 250, 246, 111, 111, p.c("primary"))
    E(d, 214, 208, 25, 18, p.light_alpha(75))
    E(d, 296, 286, 29, 18, p.c("dark", 85))
    E(d, 222, 294, 18, 12, p.c("dark", 65))
    E(d, 306, 218, 13, 10, p.c("dark", 65))
    ARC(d, 96, 206, 416, 316, 0, 180, p.c("accent"), 24)
    ARC(d, 96, 206, 416, 316, 0, 180, p.c("light", 120), 5)
    sparkle(d, 370, 150, 14, p.light_alpha(180))


def draw_moon(im, d, p):
    mask = Image.new("L", (SIZE, SIZE), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse([sc(142), sc(122), sc(370), sc(350)], fill=255)
    md.ellipse([sc(214), sc(94), sc(422), sc(302)], fill=0)
    paste_mask(im, mask, p.c("dark"))
    mask2 = Image.new("L", (SIZE, SIZE), 0)
    md2 = ImageDraw.Draw(mask2)
    md2.ellipse([sc(142), sc(114), sc(370), sc(342)], fill=255)
    md2.ellipse([sc(214), sc(86), sc(422), sc(294)], fill=0)
    paste_mask(im, mask2, p.c("light"))
    E(d, 190, 260, 12, 9, p.primary_alpha(60) if hasattr(p, "primary_alpha") else p.c("primary", 45))
    sparkle(d, 380, 176, 15, p.light_alpha(185))
    sparkle(d, 118, 310, 10, WHITE[:3] + (130,))


def draw_sun(im, d, p):
    for i in range(12):
        angle = math.radians(i * 30)
        inner = 120
        outer = 185 if i % 2 == 0 else 165
        half = math.radians(8)
        POLY(
            d,
            [
                (256 + inner * math.cos(angle - half), 256 + inner * math.sin(angle - half)),
                (256 + outer * math.cos(angle), 256 + outer * math.sin(angle)),
                (256 + inner * math.cos(angle + half), 256 + inner * math.sin(angle + half)),
            ],
            p.c("accent"),
        )
    E(d, 256, 256, 111, 111, p.c("dark"))
    E(d, 256, 250, 106, 106, p.c("primary"))
    E(d, 256, 246, 82, 82, p.c("light"))
    E(d, 222, 214, 26, 18, WHITE[:3] + (75,))


def draw_lightning(im, d, p):
    pts = [(284, 66), (160, 282), (244, 282), (202, 448), (354, 218), (266, 218)]
    POLY(d, [(x + 7, y + 9) for x, y in pts], p.c("dark"))
    POLY(d, pts, p.c("primary"))
    POLY(d, [(276, 96), (200, 254), (252, 254), (238, 372), (314, 238), (258, 238)], p.light_alpha(130))
    sparkle(d, 344, 112, 14, WHITE[:3] + (160,))


def draw_flame(im, d, p):
    outer = [
        (256, 62), (315, 142), (336, 218), (320, 296), (286, 370), (256, 420),
        (214, 390), (178, 326), (168, 258), (196, 188), (222, 232), (230, 154),
    ]
    POLY(d, [(x + 5, y + 7) for x, y in outer], p.c("dark"))
    POLY(d, outer, p.c("primary"))
    inner = [(256, 168), (300, 238), (292, 308), (256, 372), (222, 326), (216, 262), (242, 214)]
    POLY(d, inner, p.c("accent"))
    core = [(256, 246), (276, 292), (266, 342), (254, 374), (236, 326), (238, 286)]
    POLY(d, core, p.light_alpha(210))


def draw_clover(im, d, p):
    LINE(d, [(256, 320), (256, 458)], p.c("leaf_dark"), 16)
    LINE(d, [(256, 320), (256, 458)], p.c("leaf"), 10)
    for cx, cy, angle in [(256, 176, 0), (336, 256, 90), (256, 336, 180), (176, 256, -90)]:
        POLY(d, heart_points(cx + 4, cy + 6, 126, angle), p.c("dark"))
        POLY(d, heart_points(cx, cy, 120, angle), p.c("primary"))
    E(d, 256, 254, 19, 19, p.c("accent"))
    E(d, 250, 248, 7, 6, WHITE[:3] + (130,))


def draw_horseshoe(im, d, p):
    ARC(d, 138, 126, 374, 392, 180, 360, p.c("dark"), 68)
    LINE(d, [(138, 258), (138, 384)], p.c("dark"), 68)
    LINE(d, [(374, 258), (374, 384)], p.c("dark"), 68)
    ARC(d, 138, 126, 374, 392, 180, 360, p.c("primary"), 52)
    LINE(d, [(138, 258), (138, 384)], p.c("primary"), 52)
    LINE(d, [(374, 258), (374, 384)], p.c("primary"), 52)
    ARC(d, 166, 154, 346, 364, 190, 350, p.light_alpha(120), 8)
    for cx, cy in [(160, 210), (184, 168), (256, 148), (328, 168), (352, 210), (138, 306), (138, 352), (374, 306), (374, 352)]:
        E(d, cx, cy, 7, 7, p.c("dark"))
    LINE(d, [(138, 384), (138, 402)], p.c("primary"), 52)
    LINE(d, [(374, 384), (374, 402)], p.c("primary"), 52)


def draw_champagne(im, d, p):
    for cx in (198, 314):
        POLY(d, [(cx - 37, 108), (cx + 37, 108), (cx + 24, 252), (cx - 24, 252)], p.light_alpha(90))
        POLY(d, [(cx - 30, 174), (cx + 30, 174), (cx + 22, 252), (cx - 22, 252)], p.c("primary"))
        LINE(d, [(cx, 249), (cx, 397)], p.light_alpha(210), 9)
        E(d, cx, 406, 43, 11, p.c("primary"))
        E(d, cx - 10, 140, 5, 15, WHITE[:3] + (105,))
        for dx, dy, r in [(-12, 130, 4), (9, 151, 5), (-5, 205, 4), (12, 224, 3)]:
            E(d, cx + dx, dy, r, r, WHITE[:3] + (160,))
    sparkle(d, 256, 102, 15, p.light_alpha(170))


def draw_microphone(im, d, p):
    R(d, 199, 90, 313, 274, 57, p.c("dark"))
    R(d, 204, 96, 308, 268, 52, p.c("primary"))
    for y in range(126, 242, 19):
        LINE(d, [(220, y), (292, y)], p.c("dark", 85), 4)
    POLY(d, [(226, 260), (286, 260), (308, 422), (204, 422)], p.c("dark"))
    POLY(d, [(234, 266), (278, 266), (294, 408), (218, 408)], p.c("primary"))
    R(d, 191, 414, 321, 438, 12, p.c("dark"))
    R(d, 210, 392, 302, 414, 10, p.c("accent"))
    E(d, 231, 132, 9, 21, WHITE[:3] + (65,))


def draw_guitar(im, d, p):
    E(d, 205, 330, 87, 100, p.c("dark"))
    E(d, 302, 342, 104, 113, p.c("dark"))
    E(d, 205, 324, 81, 94, p.c("primary"))
    E(d, 302, 336, 98, 107, p.c("primary"))
    E(d, 264, 333, 39, 39, p.c("dark"))
    E(d, 264, 333, 27, 27, p.c("accent"))
    R(d, 266, 168, 307, 330, 8, p.c("dark"))
    R(d, 272, 168, 301, 330, 5, p.c("primary"))
    R(d, 260, 90, 313, 174, 18, p.c("dark"))
    for x in (271, 283, 295, 307):
        LINE(d, [(x, 180), (x, 315)], p.light_alpha(115), 2)
    for x in (268, 282, 296, 310):
        E(d, x, 107, 7, 7, p.c("accent"))
    POLY(d, [(170, 300), (208, 285), (222, 340), (184, 356)], p.c("accent"))
    R(d, 238, 346, 292, 354, 4, p.c("dark"))


def draw_trophy(im, d, p):
    ARC(d, 126, 136, 218, 276, 90, 270, p.c("dark"), 18)
    ARC(d, 294, 136, 386, 276, 270, 450, p.c("dark"), 18)
    POLY(d, [(178, 128), (334, 128), (315, 272), (256, 316), (197, 272)], p.c("dark"))
    POLY(d, [(184, 134), (328, 134), (309, 265), (256, 306), (203, 265)], p.c("primary"))
    POLY(d, [(256, 306), (276, 370), (236, 370)], p.c("dark"))
    LINE(d, [(256, 302), (256, 382)], p.c("primary"), 20)
    R(d, 202, 374, 310, 404, 10, p.c("dark"))
    R(d, 180, 402, 332, 436, 16, p.c("primary"))
    POLY(d, star_points(256, 218, 43, 19), p.c("accent"))
    POLY(d, [(210, 160), (226, 160), (214, 238), (205, 216)], p.light_alpha(110))


def draw_medal(im, d, p):
    POLY(d, [(188, 74), (238, 74), (276, 236), (214, 252)], p.c("accent"))
    POLY(d, [(324, 74), (274, 74), (236, 236), (298, 252)], p.c("dark"))
    POLY(d, [(306, 82), (270, 82), (246, 206), (286, 218)], p.light_alpha(75))
    POLY(d, [(188, 74), (238, 74), (255, 162), (214, 184)], p.light_alpha(55))
    E(d, 256, 320, 112, 112, p.c("dark"))
    E(d, 256, 312, 106, 106, p.c("primary"))
    E(d, 256, 312, 78, 78, p.c("light"))
    POLY(d, star_points(256, 312, 56, 24), p.c("accent"))
    POLY(d, star_points(244, 296, 20, 8), WHITE[:3] + (110,))
    E(d, 218, 276, 11, 7, WHITE[:3] + (90,))


def draw_car(im, d, p):
    R(d, 100, 262, 412, 378, 38, p.c("dark"))
    R(d, 100, 250, 412, 366, 38, p.c("primary"))
    POLY(d, [(158, 268), (205, 182), (309, 182), (356, 268)], p.c("dark"))
    POLY(d, [(166, 262), (212, 192), (302, 192), (348, 262)], p.c("primary"))
    POLY(d, [(218, 198), (252, 198), (252, 258), (178, 258)], p.c("accent"))
    POLY(d, [(262, 198), (296, 198), (342, 258), (262, 258)], p.c("accent"))
    R(d, 126, 284, 170, 306, 9, p.c("light"))
    R(d, 348, 284, 386, 306, 9, p.c("light"))
    E(d, 174, 370, 44, 44, p.c("dark"))
    E(d, 344, 370, 44, 44, p.c("dark"))
    E(d, 174, 370, 23, 23, p.c("light"))
    E(d, 344, 370, 23, 23, p.c("light"))
    E(d, 174, 370, 10, 10, p.c("dark"))
    E(d, 344, 370, 10, 10, p.c("dark"))


def draw_yacht(im, d, p):
    LINE(d, [(256, 118), (256, 338)], p.c("dark"), 10)
    POLY(d, [(238, 150), (238, 318), (140, 318)], p.c("light"))
    POLY(d, [(274, 172), (274, 318), (366, 318)], p.c("primary"))
    POLY(d, [(238, 150), (238, 318), (178, 318)], WHITE[:3] + (85,))
    POLY(d, [(274, 172), (274, 300), (342, 300)], p.c("light", 100))
    POLY(d, [(256, 104), (292, 122), (256, 140)], p.c("accent"))
    POLY(d, [(86, 326), (426, 326), (378, 404), (138, 404)], p.c("dark"))
    POLY(d, [(86, 326), (426, 326), (390, 382), (130, 382)], p.c("primary"))
    LINE(d, [(130, 382), (390, 382)], p.light_alpha(110), 6)
    E(d, 206, 354, 10, 7, p.c("accent"))
    E(d, 242, 354, 10, 7, p.c("accent"))
    E(d, 278, 354, 10, 7, p.c("accent"))
    LINE(d, [(96, 424), (176, 424)], p.c("accent"), 7)
    LINE(d, [(212, 438), (330, 438)], p.c("accent"), 7)
    LINE(d, [(352, 424), (420, 424)], p.light_alpha(100), 7)


MOTIFS = [
    {"key": "rose", "id": "gul", "name": "Gül", "category": "Romantik", "cost": 10, "draw": draw_rose},
    {"key": "heart", "id": "kalp", "name": "Kalp", "category": "Romantik", "cost": 15, "draw": draw_heart},
    {"key": "star", "id": "yildiz", "name": "Yıldız", "category": "Sembol", "cost": 20, "draw": draw_star},
    {"key": "diamond", "id": "elmas", "name": "Elmas", "category": "Lüks", "cost": 80, "draw": draw_diamond},
    {"key": "crown", "id": "tac", "name": "Taç", "category": "Lüks", "cost": 150, "draw": draw_crown},
    {"key": "ring", "id": "yuzuk", "name": "Yüzük", "category": "Romantik", "cost": 60, "draw": draw_ring},
    {"key": "cake", "id": "pasta", "name": "Pasta", "category": "Parti", "cost": 25, "draw": draw_cake},
    {"key": "teddy", "id": "ayicik", "name": "Ayıcık", "category": "Romantik", "cost": 40, "draw": draw_teddy},
    {"key": "balloon", "id": "balon", "name": "Balon", "category": "Parti", "cost": 30, "draw": draw_balloon},
    {"key": "giftbox", "id": "hediye", "name": "Hediye Kutusu", "category": "Parti", "cost": 35, "draw": draw_giftbox},
    {"key": "rocket", "id": "roket", "name": "Roket", "category": "Macera", "cost": 120, "draw": draw_rocket},
    {"key": "planet", "id": "gezegen", "name": "Gezegen", "category": "Macera", "cost": 200, "draw": draw_planet},
    {"key": "moon", "id": "ay", "name": "Ay Işığı", "category": "Sembol", "cost": 90, "draw": draw_moon},
    {"key": "sun", "id": "gunes", "name": "Güneş", "category": "Sembol", "cost": 75, "draw": draw_sun},
    {"key": "lightning", "id": "simsek", "name": "Şimşek", "category": "Sembol", "cost": 50, "draw": draw_lightning},
    {"key": "flame", "id": "alev", "name": "Alev", "category": "Sembol", "cost": 45, "draw": draw_flame},
    {"key": "clover", "id": "yonca", "name": "Yonca", "category": "Sembol", "cost": 55, "draw": draw_clover},
    {"key": "horseshoe", "id": "nal", "name": "Nal", "category": "Sembol", "cost": 70, "draw": draw_horseshoe},
    {"key": "champagne", "id": "sampanya", "name": "Şampanya", "category": "Parti", "cost": 110, "draw": draw_champagne},
    {"key": "microphone", "id": "mikrofon", "name": "Mikrofon", "category": "Parti", "cost": 130, "draw": draw_microphone},
    {"key": "guitar", "id": "gitar", "name": "Gitar", "category": "Parti", "cost": 180, "draw": draw_guitar},
    {"key": "trophy", "id": "kupa", "name": "Kupa", "category": "Sembol", "cost": 220, "draw": draw_trophy},
    {"key": "medal", "id": "madalya", "name": "Madalya", "category": "Sembol", "cost": 100, "draw": draw_medal},
    {"key": "car", "id": "araba", "name": "Spor Araba", "category": "Macera", "cost": 300, "draw": draw_car},
    {"key": "yacht", "id": "yat", "name": "Yat", "category": "Macera", "cost": 400, "draw": draw_yacht},
]


def polish_gift(image: Image.Image) -> Image.Image:
    """Add a soft floor shadow without introducing a background."""
    alpha = image.getchannel("A")
    shadow = Image.new("RGBA", image.size, TRANSPARENT)
    shadow.paste((0, 0, 0, 115), (0, 12), alpha)
    shadow = shadow.filter(ImageFilter.GaussianBlur(14))
    canvas = Image.new("RGBA", image.size, TRANSPARENT)
    canvas.alpha_composite(shadow)
    canvas.alpha_composite(image)

    return canvas


def render_gift(motif, theme):
    palette = theme_palette(motif["key"], theme)
    image = Image.new("RGBA", (SIZE, SIZE), TRANSPARENT)
    draw = ImageDraw.Draw(image)
    motif["draw"](image, draw, palette)
    bbox = image.getchannel("A").getbbox()
    if bbox:
        image = image.crop(bbox)
        scale = min(430 / image.width, 430 / image.height)
        image = image.resize(
            (max(1, round(image.width * scale)), max(1, round(image.height * scale))),
            Image.Resampling.LANCZOS,
        )
        normalized = Image.new("RGBA", (BASE, BASE), TRANSPARENT)
        normalized.alpha_composite(
            image,
            ((BASE - image.width) // 2, (BASE - image.height) // 2),
        )
        image = normalized
    return polish_gift(image)


def build_catalog():
    catalog = []
    for motif in MOTIFS:
        for theme, (prefix, label, multiplier) in THEMES.items():
            gift_id = motif["id"] + theme
            name = prefix + motif["name"]
            category = motif["category"] if not theme else ("Lüks" if theme == "_altin" else "Parti" if theme == "_neon" else "Efsane")
            cost = min(50000, motif["cost"] * multiplier)
            catalog.append(
                {
                    "id": gift_id,
                    "name": name,
                    "category": category,
                    "cost": cost,
                    "popular": not theme,
                    "variant": label,
                    "asset": f"assets/gifts/{gift_id}.png",
                }
            )
    return catalog


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    catalog = build_catalog()
    for motif in MOTIFS:
        for theme in THEMES:
            gift_id = motif["id"] + theme
            render_gift(motif, theme).save(os.path.join(OUT_DIR, gift_id + ".png"), optimize=True)
    with open(CATALOG_PATH, "w", encoding="utf-8") as handle:
        json.dump(catalog, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
    print(f"Generated {len(catalog)} gift assets in {os.path.abspath(OUT_DIR)}")


if __name__ == "__main__":
    main()
