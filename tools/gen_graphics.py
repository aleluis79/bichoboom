#!/usr/bin/env python3
"""Genera todos los recursos graficos de Bichoboom de forma procedural (PNG puro)."""
import zlib, struct, math, os, random

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def write_png(path, w, h, px):
    raw = b''.join(b'\x00' + bytes(px[y*w*4:(y+1)*w*4]) for y in range(h))
    def chunk(t, d):
        c = t + d
        return struct.pack('>I', len(d)) + c + struct.pack('>I', zlib.crc32(c) & 0xffffffff)
    png = b'\x89PNG\r\n\x1a\n'
    png += chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
    png += chunk(b'IDAT', zlib.compress(raw, 9))
    png += chunk(b'IEND', b'')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, 'wb').write(png)
    print('  ->', os.path.relpath(path, ROOT))

def clamp(v, a=0.0, b=1.0): return max(a, min(b, v))
def lerp(a, b, t): return a + (b - a) * t


def col4(c):
    if len(c) == 3: return (c[0], c[1], c[2], 1.0)
    return (c[0], c[1], c[2], c[3] / 255.0)

class Img:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = bytearray(w * h * 4)

    def blend(self, x, y, r, g, b, a):  # a in 0..1
        if a <= 0 or x < 0 or y < 0 or x >= self.w or y >= self.h: return
        i = (y * self.w + x) * 4
        a = clamp(a); da = self.px[i+3] / 255.0
        oa = a + da * (1 - a)
        if oa <= 0: return
        self.px[i]   = int(clamp((r * a + self.px[i]   * da * (1 - a)) / oa, 0, 255))
        self.px[i+1] = int(clamp((g * a + self.px[i+1] * da * (1 - a)) / oa, 0, 255))
        self.px[i+2] = int(clamp((b * a + self.px[i+2] * da * (1 - a)) / oa, 0, 255))
        self.px[i+3] = int(clamp(oa * 255, 0, 255))

    def fill(self, color):
        r, g, b, a = col4(color)
        a = a
        for y in range(self.h):
            for x in range(self.w):
                self.blend(x, y, r, g, b, a)

    def rect(self, x0, y0, x1, y1, color):
        r, g, b, a = col4(color)
        a = a
        for y in range(max(0, int(y0)), min(self.h, int(y1))):
            for x in range(max(0, int(x0)), min(self.w, int(x1))):
                self.blend(x, y, r, g, b, a)

    def ellipse(self, cx, cy, rx, ry, color, ow=0, ocolor=None):
        r, g, b, a = col4(color)
        a = a
        x0, x1 = int(cx - rx - ow - 1), int(cx + rx + ow + 2)
        y0, y1 = int(cy - ry - ow - 1), int(cy + ry + ow + 2)
        for y in range(max(0, y0), min(self.h, y1)):
            for x in range(max(0, x0), min(self.w, x1)):
                dx, dy = (x + .5 - cx) / rx, (y + .5 - cy) / ry
                d = math.sqrt(dx*dx + dy*dy)
                edge = min(rx, ry)
                cov = clamp((1.0 - d) * edge + .5)
                if d <= 1.0:
                    self.blend(x, y, r, g, b, a * cov)
        if ow > 0 and ocolor:
            orr, og, ob, oa = col4(ocolor)
            for y in range(max(0, y0), min(self.h, y1)):
                for x in range(max(0, x0), min(self.w, x1)):
                    dx, dy = (x + .5 - cx) / rx, (y + .5 - cy) / ry
                    d = math.sqrt(dx*dx + dy*dy)
                    dox, doy = (x + .5 - cx) / (rx + ow), (y + .5 - cy) / (ry + ow)
                    do = math.sqrt(dox*dox + doy*doy)
                    edge = min(rx + ow, ry + ow)
                    cov = clamp((1.0 - do) * edge + .5)
                    if d > 1.0 and do <= 1.0:
                        self.blend(x, y, orr, og, ob, oa * cov)

    def circle(self, cx, cy, rad, color, **kw):
        self.ellipse(cx, cy, rad, rad, color, **kw)

    def poly(self, pts, color):
        r, g, b, a = col4(color)
        a = a
        xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
        y0, y1 = int(min(ys)), int(max(ys)) + 1
        x0, x1 = int(min(xs)), int(max(xs)) + 1
        n = len(pts)
        S = 3  # supersampling
        for y in range(max(0, y0), min(self.h, y1)):
            for x in range(max(0, x0), min(self.w, x1)):
                hits = 0
                for sy in range(S):
                    py = y + (sy + .5) / S
                    for sx in range(S):
                        px = x + (sx + .5) / S
                        ins = False
                        j = n - 1
                        for i in range(n):
                            xi, yi = pts[i]; xj, yj = pts[j]
                            if (yi > py) != (yj > py) and px < (xj - xi) * (py - yi) / (yj - yi) + xi:
                                ins = not ins
                            j = i
                        if ins: hits += 1
                if hits:
                    self.blend(x, y, r, g, b, a * hits / (S * S))

    def line(self, x0, y0, x1, y1, w, color):
        r, g, b, a = col4(color)
        a = a
        dist = math.hypot(x1 - x0, y1 - y0)
        steps = max(int(dist * 2), 1)
        for s in range(steps + 1):
            t = s / steps
            px, py = lerp(x0, x1, t), lerp(y0, y1, t)
            rad = w / 2.0
            for yy in range(int(py - rad - 1), int(py + rad + 2)):
                for xx in range(int(px - rad - 1), int(px + rad + 2)):
                    d = math.hypot(xx + .5 - px, yy + .5 - py)
                    self.blend(xx, yy, r, g, b, a * clamp(rad - d + .5))

def mix(c1, c2, t):
    n = min(len(c1), len(c2))
    return tuple(int(lerp(c1[i], c2[i], t)) for i in range(n))

def save(img, name):
    write_png(os.path.join(ROOT, name), img.w, img.h, img.px)

# ---------------------------------------------------------------- personajes
def draw_eyes(img, cx, cy, gap, rad, pose, look=(0, 0)):
    W = (255, 255, 255, 255)
    K = (40, 30, 35, 255)
    for side in (-1, 1):
        ex = cx + side * gap
        if pose == 'hit' or pose == 'dead':
            # ojos en X
            s = rad * 0.8
            img.line(ex - s, cy - s, ex + s, cy + s, 5, K)
            img.line(ex - s, cy + s, ex + s, cy - s, 5, K)
        elif pose == 'tense':
            img.circle(ex, cy, rad * 1.25, W)
            img.circle(ex + look[0], cy + look[1], rad * 0.34, K)
        elif pose == 'fly':
            img.circle(ex, cy, rad, W)
            img.circle(ex + look[0], cy + look[1] - 1, rad * 0.45, K)
            # ceño decidido
            img.line(ex - rad, cy - rad * 1.5 + side * 2, ex + rad, cy - rad * 1.5 - side * 5, 5, K)
        else:  # idle
            img.circle(ex, cy, rad, W)
            img.circle(ex + look[0], cy + look[1], rad * 0.5, K)
            img.circle(ex + look[0] - rad * 0.18, cy + look[1] - rad * 0.2, rad * 0.16, (255, 255, 255, 255))

def draw_mouth(img, cx, cy, pose, color, w=34):
    K = (70, 30, 30, 255)
    if pose == 'tense':
        img.ellipse(cx, cy + 8, 11, 14, K)
        img.ellipse(cx, cy + 12, 7, 7, (200, 90, 90, 255))
    elif pose == 'hit' or pose == 'dead':
        img.ellipse(cx, cy + 8, 15, 12, K)
        img.ellipse(cx + 3, cy + 12, 8, 6, (220, 100, 110, 255))
    elif pose == 'fly':
        img.poly([(cx - w/2, cy), (cx + w/2, cy), (cx, cy + 18)], K)
        img.ellipse(cx, cy + 12, 9, 5, (220, 100, 110, 255))
    else:
        # sonrisa
        for i in range(-6, 7):
            t = i / 6.0
            x = cx + t * w / 2
            y = cy + (1 - t * t) * 10
            img.circle(x, y, 2.6, K)

def make_character(name, body, belly, outline, pose, frame_variant=0):
    S = 160
    img = Img(S, S)
    cx, cy = S / 2, S / 2 + 6
    squash = 0.92 if (pose == 'idle' and frame_variant == 1) else 1.0
    if pose == 'hit': squash = 0.85
    if pose == 'dead': squash = 0.8
    rx, ry = 52, 50 * squash
    cyo = cy + (50 - ry)
    # sombra
    img.ellipse(cx, S - 12, 44, 9, (30, 60, 30, 60))
    # pies
    img.ellipse(cx - 22, S - 22, 15, 10, mix(body, (0, 0, 0, 255), .25), ow=3, ocolor=outline)
    img.ellipse(cx + 22, S - 22, 15, 10, mix(body, (0, 0, 0, 255), .25), ow=3, ocolor=outline)
    # cuerpo
    if name == 'pelu':
        # orejas redondas
        img.circle(cx - 30, cyo - 44, 16, body, ow=4, ocolor=outline)
        img.circle(cx + 30, cyo - 44, 16, body, ow=4, ocolor=outline)
        img.circle(cx - 30, cyo - 44, 8, belly)
        img.circle(cx + 30, cyo - 44, 8, belly)
    if name == 'turbo':
        # aleta de velocidad
        img.poly([(cx + 30, cyo - 40), (cx + 62, cyo - 74), (cx + 48, cyo - 30)], (255, 214, 60, 255))
        img.poly([(cx + 20, cyo - 46), (cx + 40, cyo - 84), (cx + 46, cyo - 40)], (255, 180, 40, 255))
    if name == 'tri':
        # orejas de gato triangulares
        img.poly([(cx - 40, cyo - 30), (cx - 48, cyo - 68), (cx - 12, cyo - 46)], body)
        img.poly([(cx + 40, cyo - 30), (cx + 48, cyo - 68), (cx + 12, cyo - 46)], body)
        img.poly([(cx - 36, cyo - 36), (cx - 41, cyo - 58), (cx - 20, cyo - 44)], belly)
        img.poly([(cx + 36, cyo - 36), (cx + 41, cyo - 58), (cx + 20, cyo - 44)], belly)
    img.ellipse(cx, cyo, rx, ry, body, ow=5, ocolor=outline)
    # vientre
    img.ellipse(cx, cyo + 18 * squash, rx * .62, ry * .52, belly)
    if name == 'turbo':
        # banda de gafas en frente
        img.line(cx - 46, cyo - 26, cx + 46, cyo - 26, 9, (60, 60, 80, 255))
        img.circle(cx - 18, cyo - 28, 13, (200, 235, 255, 255), ow=4, ocolor=(60, 60, 80, 255))
        img.circle(cx + 18, cyo - 28, 13, (200, 235, 255, 255), ow=4, ocolor=(60, 60, 80, 255))
    # mejillas
    if pose != 'dead':
        img.ellipse(cx - 34, cyo + 8, 8, 5, mix(body, (255, 80, 80, 255), .5))
        img.ellipse(cx + 34, cyo + 8, 8, 5, mix(body, (255, 80, 80, 255), .5))
    # cara
    if pose == 'idle':
        draw_eyes(img, cx, cyo - 12, 17, 11, 'idle', look=(0, 1 + frame_variant))
    elif pose == 'tense':
        draw_eyes(img, cx, cyo - 12, 17, 10, 'tense', look=(-2, -3))
    else:
        draw_eyes(img, cx, cyo - 12, 17, 11, pose)
    draw_mouth(img, cx, cyo + 10, pose, body)
    if pose == 'dead':
        # estrellitas
        for a in range(3):
            ang = a * 2.1
            img.circle(cx + math.cos(ang) * 34, cyo - 56 + math.sin(ang) * 8, 4, (255, 230, 90, 255))
    if pose == 'hit':
        for a in range(3):
            ang = a * 2.4 + .5
            img.circle(cx + math.cos(ang) * 40, cyo - 52 + math.sin(ang) * 8, 4, (255, 255, 255, 230))
    return img

CHARS = {
    'pelu': ((245, 154, 35, 255), (255, 222, 170, 255), (150, 84, 20, 255)),
    'turbo': ((58, 160, 255, 255), (200, 235, 255, 255), (25, 90, 160, 255)),
    'tri': ((255, 111, 165, 255), (255, 214, 230, 255), (170, 55, 100, 255)),
}

def make_mascot(pose, frame_variant=0):
    # mascota bomba: cuerpo redondo oscuro, brillo metalico, mecha con chispa
    S = 160
    img = Img(S, S)
    body = (58, 58, 74, 255)
    belly = (110, 112, 132, 255)
    outline = (26, 24, 38, 255)
    squash = 0.9 if (pose == 'idle' and frame_variant == 1) else 1.0
    if pose in ('hit', 'dead'):
        squash = 0.88
    cx = S / 2
    ry = 44 * squash
    rx = 47 * (1 + (1 - squash) * 0.5)
    cy = S - 20 - ry
    img.ellipse(cx, S - 12, rx * 0.9, 8, (30, 60, 30, 70))
    # pies
    img.ellipse(cx - 20, S - 24, 13, 9, mix(body, (0, 0, 0, 255), .3), ow=3, ocolor=outline)
    img.ellipse(cx + 20, S - 24, 13, 9, mix(body, (0, 0, 0, 255), .3), ow=3, ocolor=outline)
    # cuerpo bomba
    img.ellipse(cx, cy, rx, ry, body, ow=5, ocolor=outline)
    # vientre clarito
    img.ellipse(cx, cy + ry * 0.35, rx * 0.55, ry * 0.38, mix(body, belly, .55))
    # brillo metalico
    img.ellipse(cx - rx * 0.38, cy - ry * 0.42, rx * 0.2, ry * 0.12,
                mix(body, (255, 255, 255, 255), .6))
    # tapa de la mecha
    img.ellipse(cx, cy - ry + 4, 13, 8, mix(body, (0, 0, 0, 255), .35), ow=3, ocolor=outline)
    # mecha
    img.line(cx, cy - ry - 2, cx + 6, cy - ry - 14, 3, (150, 110, 70, 255))
    img.line(cx + 6, cy - ry - 14, cx + 14, cy - ry - 16, 3, (150, 110, 70, 255))
    fx, fy = cx + 17, cy - ry - 17
    img.circle(fx, fy, 6, (255, 170, 40, 200))
    img.circle(fx, fy, 3, (255, 235, 140, 255))
    # cara segun pose
    if pose == 'tense':
        draw_eyes(img, cx, cy - 8, 15, 10, 'tense', look=(0, 2))
        draw_mouth(img, cx, cy + 6, 'tense', (90, 40, 30, 255))
    elif pose == 'fly':
        draw_eyes(img, cx, cy - 8, 15, 10, 'fly', look=(0, -2))
        draw_mouth(img, cx, cy + 4, 'fly', (90, 40, 30, 255))
    elif pose in ('hit', 'dead'):
        draw_eyes(img, cx, cy - 8, 15, 10, 'hit')
        draw_mouth(img, cx, cy + 4, 'hit', (90, 40, 30, 255))
    else:
        draw_eyes(img, cx, cy - 8, 15, 10, 'idle', look=(0, 1 + frame_variant))
        draw_mouth(img, cx, cy + 8, 'idle', (90, 40, 30, 255))
    return img


def gen_mascot():
    print('mascota:')
    save(make_mascot('idle', 0), 'assets/characters/mascota_idle_0.png')
    save(make_mascot('idle', 1), 'assets/characters/mascota_idle_1.png')
    for p in ('tense', 'fly', 'hit', 'dead'):
        save(make_mascot(p), f'assets/characters/mascota_{p}.png')


def gen_characters():
    print('characters:')
    for cname, (body, belly, outline) in CHARS.items():
        save(make_character(cname, body, belly, outline, 'idle', 0), f'assets/characters/{cname}_idle_0.png')
        save(make_character(cname, body, belly, outline, 'idle', 1), f'assets/characters/{cname}_idle_1.png')
        for p in ('tense', 'fly', 'hit', 'dead'):
            save(make_character(cname, body, belly, outline, p), f'assets/characters/{cname}_{p}.png')

# ---------------------------------------------------------------- enemigos
ENEMY_KINDS = {
    'purple': ((155, 89, 208, 255), (216, 180, 240, 255), (85, 40, 120, 255)),
    'bruto': ((96, 168, 84, 255), (196, 232, 176, 255), (38, 92, 40, 255)),
    'mini': ((255, 168, 58, 255), (255, 226, 172, 255), (162, 92, 22, 255)),
    'golden': ((255, 206, 52, 255), (255, 240, 172, 255), (172, 120, 22, 255)),
}

def make_enemy(pose, variant=0, kind='purple'):
    S = 150
    img = Img(S, S)
    cx, cy = S / 2, S / 2 + 8
    body, belly, outline = ENEMY_KINDS[kind]
    squash = 0.9 if variant else 1.0
    if pose == 'dead': squash = 0.7
    rx, ry = 50, 46 * squash
    cyo = cy + (46 - ry)
    img.ellipse(cx, S - 14, 42, 9, (30, 60, 30, 60))
    # cuernos
    img.poly([(cx - 26, cyo - 34), (cx - 36, cyo - 62), (cx - 10, cyo - 42)], (240, 230, 200, 255))
    img.poly([(cx + 26, cyo - 34), (cx + 36, cyo - 62), (cx + 10, cyo - 42)], (240, 230, 200, 255))
    img.ellipse(cx, cyo, rx, ry, body, ow=7 if kind == 'bruto' else 5, ocolor=outline)
    img.ellipse(cx, cyo + 16 * squash, rx * .6, ry * .48, belly)
    if kind == 'mini':
        # antenita
        img.line(cx, cyo - ry + 4, cx + 6, cyo - ry - 18, 4, outline)
        img.circle(cx + 7, cyo - ry - 21, 6, (255, 240, 120, 255))
    if kind == 'bruto':
        # cicatriz en la mejilla
        img.line(cx - 30, cyo - 2, cx - 18, cyo + 14, 5, mix(outline, (255, 255, 255, 255), .3))
    if kind == 'golden':
        # coronita
        img.poly([(cx - 22, cyo - ry + 2), (cx - 22, cyo - ry - 16), (cx - 11, cyo - ry - 4),
                  (cx, cyo - ry - 20), (cx + 11, cyo - ry - 4), (cx + 22, cyo - ry - 16),
                  (cx + 22, cyo - ry + 2)], (255, 232, 90, 255))
        img.circle(cx, cyo - ry - 2, 4, (255, 120, 140, 255))
    # pies
    img.ellipse(cx - 20, S - 20, 14, 9, mix(body, (0, 0, 0, 255), .3), ow=3, ocolor=outline)
    img.ellipse(cx + 20, S - 20, 14, 9, mix(body, (0, 0, 0, 255), .3), ow=3, ocolor=outline)
    K = (40, 30, 35, 255)
    if pose == 'dead':
        draw_eyes(img, cx, cyo - 10, 16, 10, 'dead')
        img.ellipse(cx, cyo + 12, 12, 9, K)
        img.ellipse(cx + 4, cyo + 18, 7, 6, (220, 100, 110, 255))
    elif pose == 'hit':
        draw_eyes(img, cx, cyo - 10, 16, 10, 'hit')
        img.ellipse(cx, cyo + 12, 10, 10, K)
    else:
        # ojos enojados
        W = (255, 255, 255, 255)
        for side in (-1, 1):
            ex = cx + side * 16
            img.circle(ex, cyo - 12 + variant, 11, W)
            img.circle(ex - side * 2, cyo - 11 + variant, 5, K)
            img.line(ex - side * 12, cyo - 28 + variant, ex + side * 8, cyo - 20 + variant, 5, K)
        # boca con colmillos
        img.poly([(cx - 16, cyo + 8), (cx + 16, cyo + 8), (cx, cyo + 24)], K)
        img.poly([(cx - 9, cyo + 8), (cx - 3, cyo + 8), (cx - 6, cyo + 15)], (255, 255, 255, 255))
        img.poly([(cx + 9, cyo + 8), (cx + 3, cyo + 8), (cx + 6, cyo + 15)], (255, 255, 255, 255))
    if kind == 'golden' and pose != 'dead':
        # brillitos
        img.circle(cx - 44, cyo - 30, 4, (255, 255, 220, 230))
        img.circle(cx + 46, cyo + 6, 3, (255, 255, 220, 210))
        img.circle(cx + 34, cyo - 44, 3, (255, 255, 220, 210))
    if pose == 'hit':
        img.ellipse(cx, cyo, rx, ry, (255, 255, 255, 110))
    return img

def gen_enemies():
    print('enemies:')
    for kind in ENEMY_KINDS:
        save(make_enemy('idle', 0, kind), f'assets/enemies/{kind}_idle_0.png')
        save(make_enemy('idle', 1, kind), f'assets/enemies/{kind}_idle_1.png')
        save(make_enemy('hit', kind=kind), f'assets/enemies/{kind}_hit.png')
        save(make_enemy('dead', kind=kind), f'assets/enemies/{kind}_dead.png')

# ---------------------------------------------------------------- materiales
def gen_materials():
    print('materials:')
    rnd = random.Random(42)
    S = 128
    # madera
    img = Img(S, S)
    img.fill((176, 118, 62, 255))
    for y in range(S):
        shade = 0.06 * math.sin(y * 0.55) + 0.04 * math.sin(y * 1.7 + 2)
        for x in range(S):
            v = shade + 0.05 * math.sin(x * 0.12 + y * 0.9)
            img.blend(x, y,
                      int(176 + v * 120), int(118 + v * 90), int(62 + v * 60), 1.0)
    for yline in (0, 42, 85):
        img.rect(0, yline, S, yline + 4, (120, 76, 36, 255))
    for _ in range(3):
        kx, ky = rnd.randint(15, S - 15), rnd.randint(10, S - 10)
        img.ellipse(kx, ky, 6, 4, (130, 82, 40, 255))
        img.ellipse(kx, ky, 3, 2, (105, 64, 30, 255))
    img.rect(0, 0, S, 5, (200, 145, 84, 255))
    img.rect(0, S - 5, S, S, (130, 82, 40, 255))
    save(img, 'assets/materials/wood.png')
    # piedra
    img = Img(S, S)
    img.fill((150, 155, 165, 255))
    for _ in range(500):
        x, y = rnd.randint(0, S - 1), rnd.randint(0, S - 1)
        v = rnd.randint(-28, 22)
        img.rect(x, y, x + rnd.randint(1, 3), y + rnd.randint(1, 3), (150 + v, 155 + v, 165 + v, 255))
    for _ in range(5):
        x0, y0 = rnd.randint(0, S), rnd.randint(0, S)
        x, y = x0, y0
        for _i in range(14):
            img.blend(x, y, 90, 95, 105, 1.0)
            img.blend(x + 1, y, 90, 95, 105, .6)
            x += rnd.randint(-2, 3); y += rnd.randint(0, 2)
    img.rect(0, 0, S, 5, (185, 190, 200, 255))
    img.rect(0, S - 5, S, S, (110, 114, 124, 255))
    save(img, 'assets/materials/stone.png')
    # vidrio
    img = Img(S, S)
    for y in range(S):
        for x in range(S):
            t = y / S
            a = 0.42 + 0.18 * math.sin((x + y) * 0.05)
            img.blend(x, y, int(lerp(170, 205, t)), int(lerp(215, 235, t)), 255, a)
    for off in range(-S, S, 52):
        for t in range(S):
            x = off + t
            img.blend(x, t, 255, 255, 255, .55)
            img.blend(x + 1, t, 255, 255, 255, .35)
    img.rect(0, 0, S, 4, (235, 250, 255, 220))
    img.rect(0, 0, 4, S, (235, 250, 255, 220))
    img.rect(S - 4, 0, S, S, (150, 200, 235, 220))
    img.rect(0, S - 4, S, S, (150, 200, 235, 220))
    save(img, 'assets/materials/glass.png')

# ---------------------------------------------------------------- fondos
def gen_backgrounds():
    print('backgrounds:')
    # lienzo 2x (3840x2160) para cubrir la vista al hacer zoom out (min 0.55x).
    # el contenido de diseno (1920x1080) se dibuja centrado con offset OX,OY.
    W, H = 3840, 2160
    OX, OY = 960, 540
    rnd = random.Random(7)
    # cielo: lienzo aun mas grande (5760x3240 = 1.5x) porque el ParallaxBackground
    # escala su contenido por el zoom de la camara; al hacer zoom out (0.55x) el cielo
    # se dibuja a 0.55x y debe cubrir 1920px de pantalla. Con 3840 no alcanzaba
    # (quedaba una franja sin pintar a la derecha). Con 5760 sobra margen.
    SW, SH = 5760, 3240
    # cielo (gradiente por fila, via directa en el bytearray: rapido)
    img = Img(SW, SH)
    top = (110, 190, 250); bot = (200, 240, 255)
    for ty in range(SH):
        t = clamp((ty - OY) / 1080.0, 0.0, 1.0)
        r, g, b = int(lerp(top[0], bot[0], t)), int(lerp(top[1], bot[1], t)), int(lerp(top[2], bot[2], t))
        img.px[ty * SW * 4:(ty + 1) * SW * 4] = bytes((r, g, b, 255)) * SW
    # sol
    for rad in range(240, 0, -1):
        a = 0.5 * (1 - rad / 240)
        img.circle(1560 + OX, 190 + OY, rad, (255, 240, 170, a * .25))
    img.circle(1560 + OX, 190 + OY, 90, (255, 244, 190, 255))
    # nubes
    for (nx, ny, ns) in [(220, 170, 1.0), (700, 120, .7), (1150, 240, .85), (1750, 330, .6), (450, 330, .55)]:
        for dx, dy, rr in [(0, 0, 60), (55, 8, 46), (-55, 10, 44), (25, -25, 40), (-25, -22, 36)]:
            img.circle(nx + OX + dx * ns, ny + OY + dy * ns, rr * ns, (255, 255, 255, 235))
    save(img, 'assets/backgrounds/bg_sky.png')
    # colinas lejanas
    img = Img(W, H)
    for (hx, hy, hr, col) in [(150, 900, 420, (150, 205, 130)), (750, 950, 500, (140, 198, 122)),
                              (1450, 880, 460, (155, 210, 135)), (1900, 960, 380, (140, 198, 122))]:
        img.circle(hx + OX, hy + OY + hr * .45, hr, col)
    save(img, 'assets/backgrounds/bg_hills.png')
    # arboles cercano
    img = Img(W, H)
    def bush(x, y, s, col):
        img.rect(x - 8 * s, y, x + 8 * s, y + 70 * s, (120, 82, 48, 255))
        img.circle(x, y - 10 * s, 46 * s, col)
        img.circle(x - 34 * s, y + 8 * s, 34 * s, col)
        img.circle(x + 34 * s, y + 10 * s, 32 * s, col)
        img.circle(x - 10 * s, y - 26 * s, 30 * s, mix(col, (255, 255, 255, 255), .12))
    for (bx, s, col) in [(90, 1.0, (84, 160, 84)), (520, .8, (94, 172, 92)), (980, 1.1, (78, 150, 80)),
                         (1500, .9, (88, 164, 88)), (1840, 1.05, (80, 155, 82))]:
        bush(bx + OX, 940 + OY, s, col)
    save(img, 'assets/backgrounds/bg_trees.png')
    # suelo
    img = Img(W, 140)
    img.fill((146, 100, 58, 255))
    for _ in range(400):
        x, y = rnd.randint(0, W - 1), rnd.randint(30, 138)
        v = rnd.randint(-25, 20)
        img.rect(x, y, x + 3, y + 2, (146 + v, 100 + v, 58 + v, 255))
    img.rect(0, 0, W, 26, (104, 190, 84, 255))
    for x in range(0, W, 7):
        h = rnd.randint(8, 20)
        img.poly([(x, 26), (x + 3, 26 - h), (x + 6, 26)], (104, 190, 84, 255))
    img.rect(0, 24, W, 32, (86, 160, 70, 255))
    save(img, 'assets/backgrounds/ground.png')

# ---------------------------------------------------------------- particulas e iconos
def gen_particles():
    print('particles:')
    img = Img(32, 32)
    for y in range(32):
        for x in range(32):
            d = math.hypot(x - 16, y - 16) / 16
            if d < 1:
                img.blend(x, y, 255, 255, 255, clamp(1 - d) ** 1.6)
    save(img, 'assets/particles/spark.png')
    img = Img(48, 48)
    for y in range(48):
        for x in range(48):
            d = math.hypot(x - 24, y - 24) / 24
            if d < 1:
                img.blend(x, y, 235, 228, 215, clamp(1 - d) ** 2 * .9)
    save(img, 'assets/particles/dust.png')
    img = Img(16, 16)
    img.rect(1, 1, 15, 15, (255, 255, 255, 255))
    img.rect(0, 0, 16, 2, (0, 0, 0, 60))
    save(img, 'assets/particles/chunk.png')
    img = Img(32, 32)
    pts = []
    for i in range(10):
        r = 15 if i % 2 == 0 else 6.5
        ang = -math.pi / 2 + i * math.pi / 5
        pts.append((16 + math.cos(ang) * r, 16 + math.sin(ang) * r))
    img.poly(pts, (255, 222, 70, 255))
    save(img, 'assets/particles/star.png')

def gen_ui():
    print('ui:')
    # resortera
    img = Img(150, 210)
    wood = (130, 84, 42, 255); dark = (86, 54, 26, 255)
    img.poly([(58, 210), (92, 210), (88, 120), (62, 120)], wood)
    img.poly([(62, 130), (74, 130), (36, 30), (22, 38)], wood)
    img.poly([(88, 130), (76, 130), (114, 30), (128, 38)], wood)
    img.line(52, 208, 66, 128, 8, dark)
    img.circle(30, 36, 13, dark)
    img.circle(120, 36, 13, dark)
    img.ellipse(75, 206, 40, 8, (60, 120, 50, 90))
    save(img, 'assets/ui/slingshot.png')
    def icon(name, fn, S=72):
        im = Img(S, S)
        fn(im, S)
        save(im, f'assets/ui/{name}.png')
    def play(im, S):
        im.poly([(S*.3, S*.2), (S*.3, S*.8), (S*.82, S*.5)], (255, 255, 255, 255))
    def pause(im, S):
        im.rect(S*.26, S*.2, S*.42, S*.8, (255, 255, 255, 255))
        im.rect(S*.58, S*.2, S*.74, S*.8, (255, 255, 255, 255))
    def restart(im, S):
        c = S / 2; r = S * .3
        for a in range(0, 300, 6):
            x = c + math.cos(math.radians(a)) * r
            y = c + math.sin(math.radians(a)) * r
            im.circle(x, y, S * .05, (255, 255, 255, 255))
        im.poly([(c + r - 2, c - S*.22), (c + r + S*.16, c - S*.02), (c + r - S*.18, c + S*.06)], (255, 255, 255, 255))
    def home(im, S):
        im.poly([(S*.5, S*.14), (S*.86, S*.5), (S*.74, S*.5), (S*.74, S*.84), (S*.26, S*.84), (S*.26, S*.5), (S*.14, S*.5)], (255, 255, 255, 255))
    def gear(im, S):
        c = S / 2
        for i in range(8):
            a = i * math.pi / 4
            im.circle(c + math.cos(a) * S * .3, c + math.sin(a) * S * .3, S * .09, (255, 255, 255, 255))
        im.circle(c, c, S * .26, (255, 255, 255, 255))
        im.circle(c, c, S * .11, (0, 0, 0, 0))
        # centro transparente: redibujar hueco
        for y in range(int(c - S*.11), int(c + S*.11)):
            for x in range(int(c - S*.11), int(c + S*.11)):
                d = math.hypot(x - c, y - c)
                if d < S * .11:
                    i2 = (y * im.w + x) * 4
                    im.px[i2+3] = 0
    def star_full(im, S):
        pts = []
        for i in range(10):
            r = S * .46 if i % 2 == 0 else S * .2
            ang = -math.pi / 2 + i * math.pi / 5
            pts.append((S/2 + math.cos(ang) * r, S/2 + math.sin(ang) * r))
        im.poly(pts, (255, 208, 40, 255))
    def star_empty(im, S):
        pts = []
        for i in range(10):
            r = S * .46 if i % 2 == 0 else S * .2
            ang = -math.pi / 2 + i * math.pi / 5
            pts.append((S/2 + math.cos(ang) * r, S/2 + math.sin(ang) * r))
        im.poly(pts, (90, 90, 110, 200))
    def lock(im, S):
        im.rect(S*.28, S*.45, S*.72, S*.8, (255, 210, 60, 255))
        for a in range(0, 181, 10):
            x = S*.5 + math.cos(math.radians(a)) * S*.2
            y = S*.45 - math.sin(math.radians(a)) * S*.2
            im.circle(x, y, S*.05, (255, 210, 60, 255))
    def exit_(im, S):
        im.line(S*.35, S*.25, S*.35, S*.75, S*.07, (255, 255, 255, 255))
        im.line(S*.35, S*.25, S*.72, S*.25, S*.07, (255, 255, 255, 255))
        im.line(S*.72, S*.25, S*.72, S*.75, S*.07, (255, 255, 255, 255))
        im.line(S*.35, S*.75, S*.72, S*.75, S*.07, (255, 255, 255, 255))
        im.line(S*.55, S*.5, S*.92, S*.5, S*.07, (255, 255, 255, 255))
        im.poly([(S*.95, S*.5), (S*.8, S*.38), (S*.8, S*.62)], (255, 255, 255, 255))
    icon('icon_play', play)
    icon('icon_pause', pause)
    icon('icon_restart', restart)
    icon('icon_home', home)
    icon('icon_gear', gear)
    icon('icon_star', star_full)
    icon('icon_star_empty', star_empty)
    icon('icon_lock', lock)
    icon('icon_exit', exit_)

if __name__ == '__main__':
    gen_mascot()
    gen_characters()
    gen_enemies()
    gen_materials()
    gen_backgrounds()
    gen_particles()
    gen_ui()
    print('Graficos listos.')