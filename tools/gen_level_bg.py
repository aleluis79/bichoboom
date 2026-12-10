#!/usr/bin/env python3
"""Genera los fondos tematicos por nivel de Bichoboom.

Para cada tema genera 3 capas parallax (sky 5760x3240, far/mid 3840x2160)
en assets/backgrounds/levels/, mas algunas texturas FX pequenas en
assets/backgrounds/fx/ (nubes, lluvia, hojas, niebla, avion, pajaro).

Uso: python3 tools/gen_level_bg.py [tema...]   (sin argumentos: todos)
"""
import os
import sys
import math
import random

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_graphics import Img, write_png, clamp, lerp, col4, mix, save  # noqa: E402


def _fast_circle(self, cx, cy, rad, col):
    """circle() optimizado: scanlines con mezcla alpha por fila.

    El circle() de gen_graphics hace supersampling por borde y es
    inusable para formas grandes (los halos del cielo tardaban horas).
    Sin AA, pero estas formas son grandes y suaves de todas formas.
    """
    sr, sg, sb = col[0], col[1], col[2]
    a = (col[3] if len(col) > 3 else 255) / 255.0
    x0 = max(0, int(cx - rad))
    x1 = min(self.w - 1, int(cx + rad))
    y0 = max(0, int(cy - rad))
    y1 = min(self.h - 1, int(cy + rad))
    if a >= 1.0:
        row = bytes((sr, sg, sb, 255))
        for y in range(y0, y1 + 1):
            dy2 = rad * rad - (y - cy) ** 2
            if dy2 <= 0:
                continue
            dx = int(dy2 ** 0.5)
            xa = max(0, int(cx - dx))
            xb = min(self.w - 1, int(cx + dx))
            if xb < xa:
                continue
            base = (y * self.w + xa) * 4
            self.px[base:base + (xb - xa + 1) * 4] = row * (xb - xa + 1)
        return
    px = self.px
    for y in range(y0, y1 + 1):
        dy2 = rad * rad - (y - cy) ** 2
        if dy2 <= 0:
            continue
        dx = int(dy2 ** 0.5)
        xa = max(0, int(cx - dx))
        xb = min(self.w - 1, int(cx + dx))
        if xb < xa:
            continue
        base = (y * self.w + xa) * 4
        for x in range(xa, xb + 1):
            j = base + (x - xa) * 4
            da = px[j + 3] / 255.0
            na = a + da * (1 - a)
            if na <= 0:
                continue
            px[j] = int((sr * a + px[j] * da * (1 - a)) / na)
            px[j + 1] = int((sg * a + px[j + 1] * da * (1 - a)) / na)
            px[j + 2] = int((sb * a + px[j + 2] * da * (1 - a)) / na)
            px[j + 3] = int(na * 255)


Img.circle = _fast_circle

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LV = 'assets/backgrounds/levels'
FX = 'assets/backgrounds/fx'

# liensos: cielo mas grande (el ParallaxBackground escala por zoom y debe
# cubrir la vista al hacer zoom out); capas 2x con el diseno 1920x1080 centrado
SW, SH, OX, OY = 5760, 3240, 960, 540
W, H = 3840, 2160
GROUND = 940.0  # linea de suelo en coordenadas de diseno


# ---------------------------------------------------------------- utilidades
def grad(img, W_, H_, c_top, c_mid, c_bot, oy=OY):
    """Gradiente de 3 paradas por fila, escrito directo en el bytearray."""
    for ty in range(H_):
        t = clamp((ty - oy) / 1080.0, 0.0, 1.0)
        if t < 0.5:
            r, g, b = mix(c_top, c_mid, t / 0.5)
        else:
            r, g, b = mix(c_mid, c_bot, (t - 0.5) / 0.5)
        img.px[ty * W_ * 4:(ty + 1) * W_ * 4] = bytes((r, g, b, 255)) * W_


def sun(img, cx, cy, rad, col=(255, 244, 190)):
    for f, aa in [(3.0, 0.10), (2.2, 0.16), (1.6, 0.24), (1.2, 0.35)]:
        img.circle(cx, cy, rad * f, (col[0], col[1], col[2], aa * 255))
    img.circle(cx, cy, rad, (col[0], col[1], col[2], 255))


def glow(img, cx, cy, rad, col, power=2.2, intensity=0.5):
    """Halo radial suave: el alfa decae (1-d^2)^power desde el centro.

    A diferencia de apilar circulos con alfa plano (que deja anillos
    escalonados visibles), aqui el degradado es continuo.
    """
    sr, sg, sb = col[0], col[1], col[2]
    x0 = max(0, int(cx - rad))
    x1 = min(img.w - 1, int(cx + rad))
    y0 = max(0, int(cy - rad))
    y1 = min(img.h - 1, int(cy + rad))
    r2 = rad * rad
    px = img.px
    for y in range(y0, y1 + 1):
        dy2 = (y - cy) ** 2
        base = y * img.w * 4
        for x in range(x0, x1 + 1):
            d2 = ((x - cx) ** 2 + dy2) / r2
            if d2 >= 1.0:
                continue
            a = (1.0 - d2) ** power * intensity
            j = base + x * 4
            da = px[j + 3] / 255.0
            na = a + da * (1.0 - a)
            if na <= 0:
                continue
            px[j] = int((sr * a + px[j] * da * (1.0 - a)) / na)
            px[j + 1] = int((sg * a + px[j + 1] * da * (1.0 - a)) / na)
            px[j + 2] = int((sb * a + px[j + 2] * da * (1.0 - a)) / na)
            px[j + 3] = int(na * 255)


def stars(img, n, seed, y0=40, y1=700, x0=0, x1=None):
    rnd = random.Random(seed)
    x1 = x1 if x1 is not None else img.w
    for _ in range(n):
        x = rnd.randint(x0, x1 - 1)
        y = rnd.randint(y0, y1)
        s = rnd.choice([1, 1, 1, 2, 2, 3])
        a = rnd.randint(140, 255)
        img.rect(x, y, x + s, y + s, (255, 255, 240, a))
        if s >= 2 and rnd.random() < 0.4:
            img.rect(x - 2, y + s // 2, x + s + 2, y + s // 2 + 1, (255, 255, 240, a // 2))
            img.rect(x + s // 2, y - 2, x + s // 2 + 1, y + s + 2, (255, 255, 240, a // 2))


def cloud_blob(img, cx, cy, s, col):
    for dx, dy, rr in [(0, 0, 60), (55, 8, 46), (-55, 10, 44), (25, -25, 40), (-25, -22, 36), (90, 14, 30), (-90, 16, 28)]:
        img.circle(cx + dx * s, cy + dy * s, rr * s, col)


def fill_poly(img, pts, col):
    """Relleno de poligono opaco por scanlines (poly() de gen_graphics
    hace blend por pixel y es inutil para siluetas de pantalla completa)."""
    r, g, b = col[0], col[1], col[2]
    a = col[3] if len(col) > 3 else 255
    edges = []
    n = len(pts)
    for i in range(n):
        x0_, y0_ = pts[i]
        x1_, y1_ = pts[(i + 1) % n]
        if y0_ != y1_ and min(y0_, y1_) < img.h and max(y0_, y1_) > 0:
            edges.append((x0_, y0_, x1_, y1_))
    if not edges:
        return
    ys = max(0, int(min(p[1] for p in pts)))
    ye = min(img.h - 1, int(max(p[1] for p in pts)) + 1)
    if a >= 255:
        row = bytes((r, g, b, 255))
    else:
        row = None
    for y in range(ys, ye + 1):
        xints = []
        for (x0_, y0_, x1_, y1_) in edges:
            if y0_ < y0_ + 0 or True:
                if (y0_ <= y < y1_) or (y1_ <= y < y0_):
                    t = (y + 0.5 - y0_) / (y1_ - y0_)
                    xints.append(x0_ + t * (x1_ - x0_))
        xints.sort()
        for i in range(0, len(xints) - 1, 2):
            xa = max(0, int(xints[i]))
            xb = min(img.w - 1, int(xints[i + 1]))
            if xb < xa:
                continue
            base = (y * img.w + xa) * 4
            ln = (xb - xa + 1) * 4
            if row is not None:
                img.px[base:base + ln] = row * (xb - xa + 1)
            else:
                for x in range(xa, xb + 1):
                    j = base + (x - xa) * 4
                    da = img.px[j + 3] / 255.0
                    na = a / 255.0 + da * (1 - a / 255.0)
                    if na <= 0:
                        continue
                    img.px[j] = int((r * a / 255.0 + img.px[j] * da * (1 - a / 255.0)) / na)
                    img.px[j + 1] = int((g * a / 255.0 + img.px[j + 1] * da * (1 - a / 255.0)) / na)
                    img.px[j + 2] = int((b * a / 255.0 + img.px[j + 2] * da * (1 - a / 255.0)) / na)
                    img.px[j + 3] = int(na * 255)


def jagged(img, base_y, peaks, col, bottom=None):
    """Montana/banda irregular: poligono de picos relleno hasta el fondo."""
    bottom = bottom if bottom is not None else H
    pts = [(0, bottom)]
    for px, py in peaks:
        pts.append((px, py))
    pts += [(W + 100, bottom)]
    fill_poly(img, pts, col)


def pine(img, x, y, s, col):
    img.rect(x - 7 * s, y - 30 * s, x + 7 * s, y, col)
    for i in range(3):
        w = (64 - i * 14) * s
        ty = y - (40 + i * 42) * s
        img.poly([(x - w / 2, ty + 50 * s), (x, ty), (x + w / 2, ty + 50 * s)], col)


def bush(img, x, y, s, col, light=None):
    img.rect(x - 8 * s, y - 4, x + 8 * s, y + 66 * s, (120, 82, 48, 255))
    img.circle(x, y - 10 * s, 46 * s, col)
    img.circle(x - 34 * s, y + 8 * s, 34 * s, col)
    img.circle(x + 34 * s, y + 10 * s, 32 * s, col)
    if light:
        img.circle(x - 10 * s, y - 26 * s, 30 * s, light)


def rock(img, x, y, s, col, light=None):
    img.circle(x, y - 20 * s, 46 * s, col)
    img.circle(x - 40 * s, y - 6 * s, 30 * s, col)
    img.circle(x + 42 * s, y - 4 * s, 26 * s, col)
    if light:
        img.circle(x - 12 * s, y - 38 * s, 20 * s, light)


def spire(img, x, y, w, h, col, edge=None):
    img.poly([(x - w / 2, y), (x - w * 0.1, y - h), (x + w * 0.35, y - h * 0.72), (x + w / 2, y)], col)
    if edge:
        img.line(x - w * 0.08, y - h * 0.95, x + w * 0.05, y - h * 0.15, max(2, w * 0.06), edge)


def bare_tree(img, x, y, s, col):
    img.line(x, y, x - 4 * s, y - 90 * s, 10 * s, col)
    img.line(x - 3 * s, y - 55 * s, x - 40 * s, y - 95 * s, 6 * s, col)
    img.line(x - 3 * s, y - 70 * s, x + 34 * s, y - 108 * s, 6 * s, col)
    img.line(x - 4 * s, y - 88 * s, x - 20 * s, y - 130 * s, 5 * s, col)
    img.line(x + 2 * s, y - 40 * s, x + 28 * s, y - 66 * s, 5 * s, col)


def building(img, x, y, w, h, col, win=None, seed=0):
    rnd = random.Random(seed)
    img.rect(x - w / 2, y - h, x + w / 2, y, col)
    if win:
        for wy in range(int(y - h) + 18, int(y) - 14, 34):
            for wx in range(int(x - w / 2) + 12, int(x + w / 2) - 12, 26):
                if rnd.random() < 0.55:
                    img.rect(wx, wy, wx + 12, wy + 16, win)


def fence(img, x0, x1, y, col, h=54):
    for x in range(int(x0), int(x1), 46):
        img.rect(x, y - h, x + 12, y, col)
    img.rect(x0, y - h + 12, x1, y - h + 20, col)
    img.rect(x0, y - 22, x1, y - 14, col)


# ---------------------------------------------------------------- temas
def theme_sky(name):
    img = Img(SW, SH)
    if name == 'pradera':
        grad(img, SW, SH, (96, 180, 248), (150, 215, 252), (205, 242, 255))
        sun(img, 1560 + OX, 200 + OY, 92)
        for nx, ny, ns in [(220, 170, 1.0), (700, 110, 0.7), (1150, 250, 0.85), (1760, 330, 0.6), (450, 340, 0.55)]:
            cloud_blob(img, nx + OX, ny + OY, ns, (255, 255, 255, 235))
    elif name == 'cantera':
        grad(img, SW, SH, (140, 185, 230), (205, 205, 205), (245, 222, 185))
        sun(img, 420 + OX, 260 + OY, 70, (255, 240, 205))
        for nx, ny, ns in [(300, 150, 0.8), (900, 220, 0.6), (1400, 130, 0.9), (1780, 280, 0.5)]:
            cloud_blob(img, nx + OX, ny + OY, ns, (255, 250, 240, 200))
        # velo de polvo en el horizonte
        for x in range(0, SW, 60):
            a = 26 + int(14 * math.sin(x / 340.0))
            img.rect(x, 620 + OY, x + 60, SH, (235, 214, 180, a))
    elif name == 'cristal':
        grad(img, SW, SH, (120, 215, 245), (185, 235, 250), (252, 225, 242))
        sun(img, 1650 + OX, 170 + OY, 80, (255, 250, 235))
        for nx, ny, ns in [(250, 160, 0.9), (760, 260, 0.65), (1200, 140, 0.8), (1750, 300, 0.55)]:
            cloud_blob(img, nx + OX, ny + OY, ns, (255, 255, 255, 225))
        # destellos fijos en el cielo
        rnd = random.Random(3)
        for _ in range(26):
            x, y = rnd.randint(80, SW - 80), rnd.randint(60, 620)
            img.circle(x, y, rnd.choice([3, 4, 5]), (255, 255, 255, 200))
    elif name == 'puente':
        grad(img, SW, SH, (252, 178, 96), (250, 122, 108), (150, 82, 140))
        sun(img, 1350 + OX, 640 + OY, 130, (255, 226, 160))
        for nx, ny, ns in [(260, 200, 1.0), (820, 130, 0.7), (1300, 300, 0.8), (1780, 180, 0.6)]:
            cloud_blob(img, nx + OX, ny + OY, ns, (255, 190, 170, 220))
    elif name == 'niebla':
        grad(img, SW, SH, (158, 182, 205), (190, 205, 220), (222, 230, 238))
        for nx, ny, ns in [(350, 180, 0.9), (1000, 260, 0.7), (1600, 150, 0.8)]:
            cloud_blob(img, nx + OX, ny + OY, ns, (235, 240, 246, 190))
    elif name == 'otono':
        grad(img, SW, SH, (250, 226, 160), (252, 236, 195), (250, 243, 220))
        sun(img, 380 + OX, 230 + OY, 78, (255, 240, 190))
        for nx, ny, ns in [(280, 150, 0.8), (900, 240, 0.6), (1450, 160, 0.9), (1780, 300, 0.55)]:
            cloud_blob(img, nx + OX, ny + OY, ns, (255, 252, 240, 225))
    elif name == 'noche':
        grad(img, SW, SH, (10, 16, 46), (22, 28, 66), (52, 52, 100))
        stars(img, 260, 11)
        # luna con halo
        mx, my = 1520 + OX, 220 + OY
        for f, aa in [(2.8, 0.05), (2.0, 0.08), (1.5, 0.12), (1.15, 0.18)]:
            img.circle(mx, my, 86 * f, (230, 232, 255, aa * 255))
        img.circle(mx, my, 86, (240, 240, 222, 255))
        img.circle(mx - 30, my - 18, 16, (214, 214, 198, 255))
        img.circle(mx + 22, my + 26, 11, (214, 214, 198, 255))
        img.circle(mx + 8, my - 34, 8, (214, 214, 198, 255))
    elif name == 'ciudad':
        grad(img, SW, SH, (70, 155, 235), (140, 205, 248), (205, 235, 252))
        sun(img, 1700 + OX, 180 + OY, 82)
        for nx, ny, ns in [(300, 140, 0.9), (800, 300, 0.75), (1350, 180, 1.0), (1750, 340, 0.6)]:
            cloud_blob(img, nx + OX, ny + OY, ns, (255, 255, 255, 235))
    elif name == 'tormenta':
        grad(img, SW, SH, (52, 58, 72), (86, 94, 110), (128, 136, 150))
        # banda de nubes oscuras arriba
        rnd = random.Random(5)
        for x in range(-100, SW + 100, 260):
            cloud_blob(img, x + rnd.randint(-60, 60), 130 + OY + rnd.randint(-40, 60),
                       rnd.uniform(1.2, 1.9), (40, 45, 58, 235))
        for x in range(-100, SW + 100, 340):
            cloud_blob(img, x + rnd.randint(-80, 80), 330 + OY + rnd.randint(-30, 50),
                       rnd.uniform(0.9, 1.4), (62, 68, 84, 210))
    elif name == 'volcan':
        grad(img, SW, SH, (58, 26, 40), (150, 52, 42), (232, 108, 44))
        # resplandor bajo
        for x in range(0, SW, 80):
            img.rect(x, 760 + OY, x + 80, SH, (255, 150, 60, 22))
    save(img, f'{LV}/{name}_sky.png')


def theme_far(name):
    img = Img(W, H)
    b = 1180  # base de las siluetas lejanas (coordenada canvas)
    if name == 'pradera':
        for hx, hy, hr, col in [(150, 900, 420, (150, 205, 130)), (750, 950, 500, (140, 198, 122)),
                                (1450, 880, 460, (155, 210, 135)), (1900, 960, 380, (140, 198, 122))]:
            img.circle(hx + OX, hy + OY + hr * 0.45, hr, col)
        img.rect(0, 1010 + OY, W, H, (140, 198, 122, 255))
    elif name == 'cantera':
        # cerros escalonados de cantera
        for (sx, sw, sh, col) in [(60, 700, 300, (206, 178, 140)), (620, 560, 220, (188, 160, 124)),
                                  (1240, 760, 340, (200, 172, 134)), (1700, 420, 240, (186, 158, 122))]:
            y = 980 - sh
            img.rect(sx + OX, y + OX * 0 + 60 + OY, sx + sw + OX, b, col)
            img.rect(sx + 40 + OX, y + 20 + OY, sx + sw - 40 + OX, y + 60 + OY, mix(col, (255, 255, 255), 0.18))
            img.rect(sx + 90 + OX, y + OY, sx + sw - 90 + OX, y + 20 + OY, mix(col, (255, 255, 255), 0.10))
        img.rect(0, 980 + OY, W, H, (188, 160, 124, 255))
    elif name == 'cristal':
        for (sx, sw, sh, col) in [(140, 200, 430, (196, 236, 248, 235)), (520, 150, 300, (214, 244, 252, 225)),
                                  (900, 240, 520, (186, 230, 246, 235)), (1350, 170, 340, (210, 242, 250, 225)),
                                  (1720, 220, 460, (192, 234, 248, 235))]:
            spire(img, sx + OX, 1000 + OY, sw, sh, col, (255, 255, 255, 200))
        img.rect(0, 1000 + OY, W, H, (186, 230, 246, 200))
    elif name == 'puente':
        for hx, hy, hr, col in [(100, 980, 460, (148, 92, 152)), (700, 1020, 520, (128, 76, 136)),
                                (1400, 960, 480, (142, 86, 148)), (1900, 1030, 420, (124, 72, 132))]:
            img.circle(hx + OX, hy + OY + hr * 0.42, hr, col)
        img.rect(0, 1040 + OY, W, H, (128, 76, 136, 255))
    elif name == 'niebla':
        jagged(img, b, [(0, 830), (250, 700), (520, 810), (820, 660), (1150, 800), (1450, 690),
                        (1750, 820), (2000, 730), (2200, 810)], (168, 188, 208, 210))
        jagged(img, b, [(0, 900), (300, 790), (650, 880), (1000, 760), (1350, 890), (1700, 780),
                        (2050, 880), (2300, 820)], (150, 172, 196, 235))
        img.rect(0, 980 + OY, W, H, (150, 172, 196, 235))
    elif name == 'otono':
        for hx, hy, hr, col in [(150, 920, 440, (224, 182, 96)), (780, 970, 500, (210, 164, 82)),
                                (1450, 900, 460, (228, 188, 102)), (1900, 980, 400, (208, 160, 80))]:
            img.circle(hx + OX, hy + OY + hr * 0.45, hr, col)
        img.rect(0, 1020 + OY, W, H, (210, 164, 82, 255))
    elif name == 'noche':
        jagged(img, b, [(0, 760), (300, 560), (560, 740), (900, 520), (1250, 750), (1550, 580),
                        (1850, 760), (2150, 620), (2400, 740)], (26, 32, 66, 255))
        jagged(img, b, [(0, 880), (350, 700), (700, 860), (1100, 680), (1500, 870), (1900, 720),
                        (2300, 860)], (20, 25, 54, 255))
        img.rect(0, 960 + OY, W, H, (20, 25, 54, 255))
    elif name == 'ciudad':
        rnd = random.Random(8)
        # skyline de rascacielos vistos desde arriba (techo de los edificios)
        x = 0
        while x < W + 200:
            bw = rnd.randint(120, 220)
            bh = rnd.randint(160, 460)
            top = 1020 - bh
            col = rnd.choice([(96, 116, 148), (84, 102, 132), (108, 128, 158)])
            img.rect(x, top + OY, x + bw, H, col)
            img.rect(x, top + OY, x + bw, top + 14 + OY, mix(col, (255, 255, 255), 0.25))
            for wy in range(int(top) + 30, H, 44):
                for wx in range(int(x) + 14, int(x + bw) - 14, 30):
                    if rnd.random() < 0.4:
                        img.rect(wx, wy + OY, wx + 13, wy + 18 + OY, (250, 230, 150, 220))
            x += bw + rnd.randint(30, 90)
    elif name == 'tormenta':
        jagged(img, b, [(0, 850), (280, 720), (560, 830), (900, 700), (1250, 840), (1600, 720),
                        (1950, 850), (2300, 760)], (74, 80, 96, 255))
        img.rect(0, 950 + OY, W, H, (74, 80, 96, 255))
    elif name == 'volcan':
        # montanas oscuras con un volcan activo al centro
        jagged(img, b, [(0, 800), (260, 620), (520, 790), (820, 640), (1050, 430), (1180, 470),
                        (1300, 640), (1600, 780), (1900, 600), (2200, 800)], (64, 34, 40, 255))
        # crater en llamas: halo radial suave (los circulos apilados con
        # alfa plano generaban anillos escalonados que parecia rayos)
        cx, cy = 1120 + OX, 445 + OY
        glow(img, cx, cy, 175, (255, 140, 45), 2.4, 0.55)
        glow(img, cx, cy, 90, (255, 180, 70), 2.0, 0.5)
        img.circle(cx, cy, 46, (255, 170, 60, 255))
        img.circle(cx, cy, 26, (255, 220, 120, 255))
        img.rect(0, 1040 + OY, W, H, (56, 30, 36, 255))
    save(img, f'{LV}/{name}_far.png')


def theme_mid(name):
    img = Img(W, H)
    g = GROUND + OY  # 1480: linea de suelo
    if name == 'pradera':
        for bx, s, col in [(90, 1.0, (84, 160, 84)), (520, 0.8, (94, 172, 92)), (980, 1.1, (78, 150, 80)),
                           (1500, 0.9, (88, 164, 88)), (1840, 1.05, (80, 155, 82))]:
            bush(img, bx + OX, g - 60, s, col, mix(col, (255, 255, 255), 0.14))
        # flores
        rnd = random.Random(2)
        for _ in range(40):
            x = rnd.randint(0, W - 1)
            y = g - rnd.randint(0, 26)
            c = rnd.choice([(255, 120, 140), (255, 210, 90), (255, 255, 255)])
            img.circle(x, y, 5, c)
    elif name == 'cantera':
        for rx, s in [(140, 1.1), (620, 0.8), (1080, 1.3), (1620, 0.9), (1900, 0.7)]:
            rock(img, rx + OX, g - 24, s, (172, 146, 114), (196, 172, 140))
        fence(img, 760 + OX, 1020 + OX, g - 4, (128, 96, 62))
        fence(img, 1700 + OX, 1900 + OX, g - 4, (128, 96, 62))
    elif name == 'cristal':
        for cx, w, h, col in [(200, 90, 190, (168, 226, 244)), (620, 60, 120, (196, 238, 250)),
                              (1150, 110, 230, (160, 220, 242)), (1600, 70, 140, (196, 238, 250)),
                              (1900, 90, 180, (170, 228, 246))]:
            spire(img, cx + OX, g + 6, w, h, col, (255, 255, 255, 230))
    elif name == 'puente':
        for bx, s in [(120, 1.1), (560, 0.85), (1050, 1.25), (1560, 0.95), (1880, 1.05)]:
            bush(img, bx + OX, g - 58, s, (74, 48, 96))
    elif name == 'niebla':
        for px, s in [(120, 1.2), (430, 0.9), (820, 1.35), (1300, 1.0), (1650, 1.25), (1950, 0.85)]:
            pine(img, px + OX, g + 4, s, (118, 140, 162))
    elif name == 'otono':
        cols = [(222, 122, 48), (232, 162, 60), (204, 84, 40), (226, 140, 52)]
        rnd = random.Random(4)
        for i, bx in enumerate([110, 540, 1010, 1520, 1860]):
            s = rnd.uniform(0.8, 1.2)
            col = cols[i % len(cols)]
            bush(img, bx + OX, g - 60, s, col, mix(col, (255, 235, 160), 0.25))
    elif name == 'noche':
        for px, s in [(120, 1.25), (450, 0.95), (840, 1.4), (1320, 1.05), (1680, 1.3), (1960, 0.9)]:
            pine(img, px + OX, g + 4, s, (16, 21, 46))
    elif name == 'ciudad':
        building(img, 220 + OX, g + 8, 220, 300, (64, 76, 100), (250, 230, 150, 220), 21)
        building(img, 760 + OX, g + 8, 160, 190, (74, 86, 110), (250, 230, 150, 220), 22)
        # tanque de agua y antenas sobre los techos
        img.rect(730 + OX, g - 250, 800 + OX, g - 190, (120, 92, 70))
        img.poly([(720 + OX, g - 250), (810 + OX, g - 250), (765 + OX, g - 285)], (96, 72, 54))
        img.line(220 + OX, g - 300, 220 + OX, g - 380, 6, (50, 58, 76))
        img.circle(220 + OX, g - 386, 6, (240, 80, 70))
    elif name == 'tormenta':
        for px, s in [(160, 1.15), (560, 0.9), (1020, 1.3), (1520, 1.0), (1900, 1.1)]:
            bare_tree(img, px + OX, g + 4, s, (42, 46, 58))
    elif name == 'volcan':
        for rx, s in [(150, 1.2), (600, 0.9), (1080, 1.35), (1580, 1.0), (1920, 0.8)]:
            rock(img, rx + OX, g - 20, s, (40, 26, 30))
            img.line(rx + OX - 20 * s, g - 40 * s, rx + OX + 26 * s, g - 8 * s, 5, (250, 130, 45, 220))
        # grieta de lava en el piso
        fill_poly(img, [(0, g + 2), (500, g - 6), (1100, g + 4), (1700, g - 8), (W, g + 2), (W, g + 26), (0, g + 26)],
                  (235, 110, 40, 255))
        fill_poly(img, [(0, g + 8), (700, g + 2), (1500, g + 10), (W, g + 4), (W, g + 20), (0, g + 20)],
                  (255, 180, 80, 230))
    save(img, f'{LV}/{name}_mid.png')


# ---------------------------------------------------------------- texturas FX
def gen_fx():
    # nube blanca / rosada / oscura (480x200)
    for name, col in [('cloud_w', (255, 255, 255, 245)), ('cloud_p', (255, 196, 178, 235)),
                      ('cloud_d', (96, 102, 118, 235))]:
        img = Img(480, 200)
        cloud_blob(img, 240, 110, 1.5, col)
        img.circle(150, 140, 60, col)
        img.circle(340, 142, 55, col)
        save(img, f'{FX}/{name}.png')
    # gota de lluvia
    img = Img(6, 30)
    img.rect(1, 0, 5, 30, (190, 214, 255, 90))
    img.rect(2, 4, 4, 30, (215, 232, 255, 200))
    save(img, f'{FX}/rain.png')
    # pajaro (ala en M)
    img = Img(64, 28)
    img.line(4, 22, 30, 8, 5, (46, 46, 58, 255))
    img.line(30, 8, 58, 22, 5, (46, 46, 58, 255))
    save(img, f'{FX}/bird.png')
    # hoja de otono
    img = Img(28, 28)
    img.ellipse(14, 13, 11, 8, (224, 120, 44, 255))
    img.line(6, 20, 22, 8, 2, (160, 70, 30, 255))
    save(img, f'{FX}/leaf.png')
    # brasa ( nucleo caliente )
    img = Img(20, 20)
    for r in range(10, 0, -1):
        a = clamp(1.0 - r / 10.0)
        c = mix((255, 90, 30), (255, 220, 130), a)
        img.circle(10, 10, r, (c[0], c[1], c[2], 255))
    save(img, f'{FX}/ember.png')
    # banco de niebla (elipse suave)
    img = Img(640, 200)
    for y in range(200):
        for x in range(0, 640, 2):
            d = math.hypot((x - 320) / 300.0, (y - 100) / 80.0)
            a = clamp(1.0 - d) ** 1.6 * 0.85
            img.blend(x, y, 235, 240, 248, a)
            img.blend(x + 1, y, 235, 240, 248, a)
    save(img, f'{FX}/fog.png')
    # avioncito
    img = Img(120, 44)
    img.ellipse(60, 26, 44, 10, (225, 228, 235, 255))
    img.poly([(48, 26), (86, 26), (66, 8)], (200, 205, 215, 255))
    img.poly([(10, 24), (30, 24), (22, 10), (14, 10)], (200, 205, 215, 255))
    img.rect(96, 22, 112, 30, (190, 196, 208, 255))
    save(img, f'{FX}/plane.png')


THEMES = ['pradera', 'cantera', 'cristal', 'puente', 'niebla',
          'otono', 'noche', 'ciudad', 'tormenta', 'volcan']


def main():
    wanted = sys.argv[1:] or THEMES
    os.makedirs(os.path.join(ROOT, LV), exist_ok=True)
    os.makedirs(os.path.join(ROOT, FX), exist_ok=True)
    for t in wanted:
        print(f'tema {t}:')
        theme_sky(t)
        theme_far(t)
        theme_mid(t)
    if not sys.argv[1:]:
        print('fx:')
        gen_fx()
    print('Listo.')


if __name__ == '__main__':
    main()