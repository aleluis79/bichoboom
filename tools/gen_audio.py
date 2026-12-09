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
    """Loop alegre ~15s: bajo + melodia + arpegio."""
    print('musica:')
    bpm = 132
    beat = 60 / bpm
    # melodia (compas de 4 beats, patron de 8 compases)
    mel = [
        72, 74, 76, 79, 76, 74, 72, 67,
        69, 71, 72, 76, 72, 71, 69, 67,
        72, 74, 76, 79, 81, 79, 76, 74,
        76, 74, 72, 71, 69, 71, 72, 72,
    ]
    bass_pat = [48, 45, 41, 43]  # compases: C Am F G
    total = int(beat * 32 * SR)
    out = [0.0] * total
    rnd = random.Random(1)
    for i in range(32):
        start = int(i * beat * SR)
        # melodia: corcheas
        for h in range(2):
            m = mel[(i * 2 + h) % len(mel)]
            seg = tone(note_freq(m), beat * .48, .16, 'tri', a=.01)
            mix_into(out, seg, start + int(h * beat * .5 * SR))
        # bajo
        b = bass_pat[(i // 8) % 4]
        seg = tone(note_freq(b), beat * .9, .22, 'sine', a=.01, decay=1.5)
        mix_into(out, seg, start)
        # chasquido de hi-hat
        hat = tone(6000, .03, .05, 'noise', decay=90)
        mix_into(out, hat, start)
        mix_into(out, hat, start + int(beat * .5 * SR))
        # arpegio suave
        for h in range(4):
            a = bass_pat[(i // 8) % 4] + [12, 16, 19, 16][h]
            seg = tone(note_freq(a), beat * .24, .06, 'sine', a=.005, decay=18)
            mix_into(out, seg, start + int(h * beat * .25 * SR))
    # normalizar y crossfade final simple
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