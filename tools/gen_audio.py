#!/usr/bin/env python3
"""Sintetiza todos los efectos de sonido y la musica de Bichoboom (WAV 16-bit)."""
import wave, struct, math, os, random

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SR = 22050

def save_wav(name, samples):
    path = os.path.join(ROOT, 'assets/audio', name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = b''.join(struct.pack('<h', max(-32767, min(32767, int(s * 32767)))) for s in samples)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(data)
    print('  ->', name, f'({len(samples)/SR:.2f}s)')

def env(n, i, a=0.005, r=None):
    """envelope: attack a seconds, release to end"""
    t = i / SR
    r = r if r is not None else n / SR
    atk = min(1.0, t / max(a, 1e-4))
    rel = min(1.0, (n / SR - t) / max(r * 0.5, 1e-4))
    return atk * rel

def tone(freq, dur, vol=.5, shape='sine', a=.005, decay=None):
    n = int(dur * SR)
    out = []
    for i in range(n):
        t = i / SR
        ph = (freq * t) % 1.0
        if shape == 'sine': s = math.sin(2 * math.pi * ph)
        elif shape == 'square': s = 1.0 if ph < .5 else -1.0
        elif shape == 'tri': s = 4 * abs(ph - .5) - 1
        elif shape == 'saw': s = 2 * ph - 1
        elif shape == 'noise': s = random.uniform(-1, 1)
        e = env(n, i, a)
        if decay: e *= math.exp(-decay * t)
        out.append(s * vol * e)
    return out

def sweep(f0, f1, dur, vol=.5, shape='sine', decay=None):
    n = int(dur * SR)
    out = []; ph = 0.0
    for i in range(n):
        t = i / SR
        f = f0 + (f1 - f0) * (t / dur)
        ph += f / SR
        p = ph % 1.0
        if shape == 'sine': s = math.sin(2 * math.pi * p)
        elif shape == 'square': s = 1.0 if p < .5 else -1.0
        elif shape == 'saw': s = 2 * p - 1
        else: s = random.uniform(-1, 1)
        e = env(n, i, .003)
        if decay: e *= math.exp(-decay * t)
        out.append(s * vol * e)
    return out

def layered(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, v in enumerate(t): out[i] += v
    return out

def mix_into(base, addition, offset):
    for i, v in enumerate(addition):
        j = offset + i
        if 0 <= j < len(base): base[j] += v

random.seed(3)

def gen_sfx():
    print('sfx:')
    # UI click
    save_wav('click.wav', tone(880, .07, .35, 'tri', decay=40))
    # hover
    save_wav('hover.wav', tone(660, .05, .18, 'sine', decay=50))
    # tensar resortera (crujido ascendente)
    save_wav('stretch.wav', layered(sweep(140, 320, .35, .3, 'saw'), tone(90, .35, .2, 'noise', decay=6)))
    # lanzamiento (whoosh)
    save_wav('launch.wav', layered(sweep(900, 200, .28, .4, 'noise', decay=8), sweep(300, 700, .2, .25, 'sine')))
    # impactos
    save_wav('hit_wood.wav', layered(tone(180, .1, .5, 'tri', decay=30), tone(400, .05, .3, 'noise', decay=60)))
    save_wav('hit_stone.wav', layered(tone(110, .13, .55, 'sine', decay=25), tone(900, .04, .25, 'noise', decay=80)))
    save_wav('hit_glass.wav', layered(tone(2600, .1, .25, 'sine', decay=30), tone(3900, .08, .18, 'sine', decay=35), tone(1500, .06, .2, 'noise', decay=60)))
    # roturas
    save_wav('break_wood.wav', layered(sweep(500, 120, .25, .3, 'noise', decay=10), tone(160, .2, .35, 'tri', decay=14)))
    save_wav('break_stone.wav', layered(sweep(400, 80, .35, .35, 'noise', decay=8), tone(90, .3, .4, 'sine', decay=10)))
    n = layered(tone(3200, .25, .2, 'sine', decay=12), tone(4400, .2, .15, 'sine', decay=15), sweep(3000, 800, .2, .2, 'noise', decay=18))
    save_wav('break_glass.wav', n)
    # enemigos
    save_wav('enemy_hit.wav', sweep(650, 320, .16, .4, 'square'))
    save_wav('enemy_die.wav', layered(sweep(420, 90, .35, .35, 'square'), tone(200, .3, .2, 'noise', decay=8)))
    # habilidades
    save_wav('dash.wav', layered(sweep(400, 1600, .22, .3, 'saw', decay=6), sweep(1200, 2400, .15, .2, 'sine')))
    save_wav('split.wav', layered(tone(880, .08, .3, 'tri'), tone(1100, .08, .3, 'tri'), tone(1320, .12, .3, 'tri')))
    # combo
    save_wav('combo.wav', tone(1200, .1, .3, 'tri', decay=20))
    # victoria / derrota
    win = []
    for k, f in enumerate([523, 659, 784, 1047]):
        seg = tone(f, .22, .4, 'tri')
        mix_into(win, seg, int(k * .2 * SR))
    win = layered(win, tone(1047, .8, .3, 'sine', a=.01, decay=2))
    save_wav('win.wav', win)
    lose = layered(sweep(400, 180, .5, .35, 'square'), sweep(300, 120, .6, .25, 'sine'))
    save_wav('lose.wav', lose)
    # rebote suave / touchdown
    save_wav('thud.wav', tone(120, .12, .3, 'sine', decay=25))

def note_freq(midi): return 440 * 2 ** ((midi - 69) / 12)

def gen_music():
    """Tema alegre y largo (~73s) con forma A-B-A'-puente-A''.

    Varias secciones con progresiones y melodias distintas para que el
    loop no suene repetitivo. Bajo, hi-hat, kick suave, armonia y arpegio.
    """
    print('musica:')
    bpm = 132
    beat = 60.0 / bpm
    eighth = beat * 0.5

    # cada seccion: 8 compases. roots = acorde por compas (midi).
    # mel: corcheas (None = silencio). En el puente las notas son redondas.
    sections = [
        # A: C G Am F, brillante
        {"roots": [48, 43, 45, 41], "hat": True, "harm": True,
         "mel": [72, 74, 76, 79, 76, 74, 72, None, 74, 76, 79, 81, 79, 76, 74, None,
                 72, 74, 76, 79, 81, 79, 76, 74, 76, 74, 72, 71, 69, 71, 72, None]},
        # B: F C Dm G, mas movido
        {"roots": [41, 48, 50, 43], "hat": True,
         "mel": [77, None, 76, 77, 79, None, 77, 76, 74, 76, 77, 76, 74, None, 72, None,
                 71, 72, 74, 76, 74, 72, 71, 69, 67, 69, 71, 72, 74, None, 71, None]},
        # A': C G F G, variacion en registro alto
        {"roots": [48, 43, 41, 43], "hat": True, "harm": True,
         "mel": [84, 83, 81, 79, 76, None, 72, 76, 77, None, 76, 74, 72, None, 69, None,
                 72, 74, 76, 79, 81, 84, 81, 79, 76, 74, 72, 74, 76, None, 72, None]},
        # Puente: Am F C G, tranquilo (sin hat, con pad)
        {"roots": [45, 41, 48, 43], "soft": True,
         "mel": [69, None, None, None, 72, None, None, None, 65, None, None, None, 69, None, None, None,
                 67, None, None, None, 72, None, None, None, 67, None, 64, None, 67, None, None, None]},
        # A'': C G Am F, cierre con todo
        {"roots": [48, 43, 45, 41], "hat": True, "harm": True,
         "mel": [72, 76, 79, 84, 83, 81, 79, 76, 77, 81, 84, 83, 81, 79, 76, 74,
                 72, 76, 79, 84, 86, 84, 81, 79, 81, 79, 76, 72, 74, 76, 72, None]},
    ]

    total_bars = sum(len(s["mel"]) // 8 for s in sections)
    out = [0.0] * (int(total_bars * 4 * beat * SR) + SR)
    hat = tone(6000, .03, .05, 'noise', decay=90)
    bar = 0
    for sec in sections:
        roots = sec["roots"]
        soft = sec.get("soft", False)
        kick = sweep(140, 45, .12, .1 if soft else .18, 'sine', decay=18)
        for bm in range(len(sec["mel"]) // 8):
            root = roots[bm % 4]
            mstart = bar * 4 * beat
            # melodia (y armonia en tercera en las secciones brillantes)
            for e in range(8):
                m = sec["mel"][bm * 8 + e]
                if m is None:
                    continue
                dur = beat * (0.95 if soft else 0.48)
                vol = 0.14 if soft else 0.16
                pos = int((mstart + e * eighth) * SR)
                mix_into(out, tone(note_freq(m), dur, vol, 'tri', a=.01), pos)
                if sec.get("harm"):
                    mix_into(out, tone(note_freq(m - 3), dur * .9, vol * .45, 'tri', a=.01), pos)
            # bajo: fundamental + quinta
            mix_into(out, tone(note_freq(root), beat * .85, .22, 'sine', a=.01, decay=1.5), int(mstart * SR))
            mix_into(out, tone(note_freq(root), beat * .4, .16, 'sine', a=.01, decay=2), int((mstart + 2 * beat) * SR))
            mix_into(out, tone(note_freq(root + 7), beat * .4, .13, 'sine', a=.01, decay=2), int((mstart + 3.5 * beat) * SR))
            # hi-hat en contratiempos
            if sec.get("hat"):
                for h in (0.5, 1.5, 2.5, 3.5):
                    mix_into(out, hat, int((mstart + h * beat) * SR))
            # kick suave en los tiempos fuerte y debil
            mix_into(out, kick, int(mstart * SR))
            mix_into(out, kick, int((mstart + 2 * beat) * SR))
            # arpegio en corcheas (o pad largo en el puente)
            if soft:
                mix_into(out, tone(note_freq(root + 12), beat * 3.8, .05, 'sine', a=.3, decay=0.6), int(mstart * SR))
            else:
                for s in range(8):
                    a = root + [12, 19, 24, 19][s % 4]
                    mix_into(out, tone(note_freq(a), beat * .24, .055, 'sine', a=.005, decay=18),
                             int((mstart + s * eighth) * SR))
            bar += 1
    # normalizar y fade para que el loop no corte
    peak = max(1e-6, max(abs(v) for v in out))
    out = [v / peak * .8 for v in out]
    fade = int(.05 * SR)
    for i in range(fade):
        t = i / fade
        out[len(out) - fade + i] *= (1 - t)
        out[i] *= t
    save_wav('music.wav', out)

if __name__ == '__main__':
    gen_sfx()
    gen_music()
    print('Audio listo.')