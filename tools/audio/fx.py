# Feier-Geräusche: python3 fx.py levelup|aufstieg out.wav
import numpy as np, sys, wave
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from synth import midi, SR, rng

def write(x, path):
    x = x / np.max(np.abs(x)) * 0.8
    st = np.stack([x, np.roll(x, 180)], 1)
    with wave.open(path, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((st * 32767).astype('<i2').tobytes())

def tone(f, dur, dec, harm=(1, .3, .12), att=0.004):
    n = int(SR * dur); t = np.arange(n) / SR
    return sum(a * np.sin(2 * np.pi * f * (k + 1) * t) for k, a in enumerate(harm)) * np.minimum(1, t / att) * np.exp(-t / dec)

def brass(notes, dur, n_total, start):
    x = np.zeros(n_total); s = int(SR * start); n = int(SR * dur); t = np.arange(n) / SR
    for note in notes:
        for det in (-0.1, 0.1):
            ph = midi(note) * (1 + det / 100) * t % 1
            x[s:s + n] += (2 * ph - 1) * 0.5
    e = np.minimum(1, t / 0.04) * np.where(t < dur - 0.3, 1, np.exp(-(t - (dur - 0.3)) / 0.12))
    x[s:s + n] *= 1  # envelope below
    seg = x[s:s + n] * e
    seg = np.convolve(seg, np.ones(5) / 5, mode='same')
    out = np.zeros(n_total); out[s:s + n] = seg
    return out

which = sys.argv[1]; out = sys.argv[2]
if which == 'levelup':
    L = int(SR * 1.8); x = np.zeros(L)
    for k, note in enumerate([72, 76, 79, 84, 88]):
        s = int(SR * k * 0.07); y = tone(midi(note), 1.2, 0.35); x[s:s + len(y)] += y * 0.25
    # Funkeln
    for k in range(14):
        s = int(SR * (0.35 + k * 0.05)); y = tone(midi(96 + rng.integers(-3, 4)), 0.3, 0.06, (1,)); x[s:s + len(y)] += y * 0.06
    # weicher Schlussakkord
    s = int(SR * 0.4)
    for note in (72, 76, 79):
        y = tone(midi(note), 1.4, 0.6, (1, .2)); x[s:s + len(y)] += y * 0.12
    write(x, out)
elif which == 'aufstieg':
    L = int(SR * 3.4); x = np.zeros(L)
    # Pauken-Wirbel
    for k in range(18):
        s = int(SR * k * 0.035); n = int(SR * 0.25); t = np.arange(n) / SR
        y = np.sin(2 * np.pi * 70 * t * (1 + 0.3 * np.exp(-t / 0.02))) * np.exp(-t / 0.12) * (0.2 + 0.8 * k / 18)
        x[s:s + n] += y * 0.35
    # Fanfare: G-C-E-G, dann großer C-Dur-Akkord
    for (st, notes, d) in [(0.62, [67], .18), (0.82, [72], .18), (1.02, [76], .18), (1.22, [79, 72, 76], 1.9)]:
        x += brass([n for n in notes], d, L, st) * (0.16 if len(notes) == 1 else 0.12)
    # Becken
    s = int(SR * 1.22); n = int(SR * 1.8); t = np.arange(n) / SR
    cym = np.diff(np.concatenate([[0], rng.standard_normal(n)])) * np.exp(-t / 0.5) * 0.08
    x[s:s + n] += cym
    # Glocken obendrauf
    for k, note in enumerate([84, 88, 91, 96]):
        s = int(SR * (1.25 + k * 0.08)); y = tone(midi(note), 1.2, 0.4); x[s:s + len(y)] += y * 0.08
    write(x, out)
