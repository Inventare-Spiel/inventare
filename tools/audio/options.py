# Fünf Vorschläge für die Hintergrundmusik (Start und Spiel). Aufruf: python3 options.py <1-5> <out.wav>
import numpy as np, sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from synth import Track, save, kick, snare, hat, pad, pluck, bass, bell, midi, SR, rng

def env(n, a, d):
    t = np.arange(n) / SR
    return np.minimum(1, t / max(a, 1e-4)) * np.exp(-t / d)

def square(t0, T, note, dur, g=0.05, duty=0.5, vib=0.0):
    n = int(SR * dur); t = np.arange(n) / SR; f = midi(note) * (1 + vib * np.sin(2 * np.pi * 5.5 * t) * np.minimum(1, t / 0.15))
    ph = np.cumsum(f) / SR % 1
    x = np.where(ph < duty, 1.0, -1.0)
    T.add(x * np.minimum(1, t / 0.005) * np.minimum(1, (dur - t) / 0.02) * g, t0)

def tri_bass(t0, T, note, dur, g=0.22):
    n = int(SR * dur); t = np.arange(n) / SR; ph = midi(note) * t % 1
    T.add((4 * np.abs(ph - 0.5) - 1) * np.minimum(1, (dur - t) / 0.02) * g, t0)

def noise_hat(t0, T, g=0.03, d=0.02):
    n = int(SR * 0.06); T.add(np.diff(np.concatenate([[0], rng.standard_normal(n)])) * env(n, 0.001, d) * g, t0)

def steeldrum(t0, T, note, g=0.12):
    n = int(SR * 0.8); t = np.arange(n) / SR; f = midi(note)
    x = np.sin(2 * np.pi * f * t + 1.2 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t / 0.15)) + 0.25 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t / 0.1)
    T.add(x * env(n, 0.002, 0.35) * g, t0)

def epiano(t0, T, notes, dur, g=0.05):
    n = int(SR * (dur + 0.6)); t = np.arange(n) / SR; x = np.zeros(n)
    for note in notes:
        f = midi(note); x += np.sin(2 * np.pi * f * t + 0.7 * np.sin(2 * np.pi * f * t) * np.exp(-t / 0.3)) * (1 + 0.15 * np.sin(2 * np.pi * 4.5 * t))
    e = env(n, 0.004, 1.2) * np.where(t < dur, 1, np.exp(-(t - dur) / 0.15))
    T.add(x * e * g, t0)

def saw_lead(t0, T, note, dur, g=0.04):
    n = int(SR * (dur + 0.2)); t = np.arange(n) / SR; x = np.zeros(n)
    for det in (-0.08, 0.08):
        ph = midi(note) * (1 + det / 100) * t % 1; x += 2 * ph - 1
    x = np.convolve(x, np.ones(6) / 6, mode='same')
    e = np.minimum(1, t / 0.02) * np.where(t < dur, 1, np.exp(-(t - dur) / 0.08))
    T.add(x * e * g, t0)

def clap(t0, T, g=0.08):
    n = int(SR * 0.15); nz = rng.standard_normal(n); t = np.arange(n) / SR
    e = (np.exp(-t / 0.004) + np.exp(-np.maximum(0, t - 0.01) / 0.004) * (t > 0.01) + np.exp(-np.maximum(0, t - 0.02) / 0.03) * (t > 0.02))
    T.add(np.diff(np.concatenate([[0], nz])) * e * g, t0)

def pizz(t0, T, note, g=0.1):
    n = int(SR * 0.5); t = np.arange(n) / SR; f = midi(note)
    x = sum(np.sin(2 * np.pi * f * k * t) / k * np.exp(-t * k * 6) for k in range(1, 6))
    T.add(x * env(n, 0.003, 0.18) * g, t0)

def brass(t0, T, notes, dur, g=0.03):
    for note in notes: saw_lead(t0, T, note, dur, g)

opt = int(sys.argv[1]); out = sys.argv[2]

if opt == 1:  # Chiptune: fröhlich, 8-Bit, 140 BPM, C-Dur
    T = Track(140, 16); b = T.beat
    prog = [(48, [60, 64, 67]), (45, [57, 60, 64]), (41, [53, 57, 60]), (43, [55, 59, 62])]
    mel = [72, 76, 79, 76, 74, 72, 74, 76, 77, 76, 74, 72, 71, 72, 74, 79]
    for bar in range(16):
        r, ch = prog[bar % 4]; t0 = bar * 4 * b
        for k in range(8): tri_bass(t0 + k * b / 2, T, r + (12 if k % 2 else 0), b / 2 * 0.9)
        for k in range(16): square(t0 + k * b / 4, T, ch[k % 3] + 12, b / 4 * 0.8, g=0.018, duty=0.25)
        for k in range(4): noise_hat(t0 + k * b + b / 2, T, 0.03)
        kick(t0, T, 0.35); kick(t0 + 2 * b, T, 0.35); snare(t0 + b, T, 0.7); snare(t0 + 3 * b, T, 0.7)
        if bar >= 4:
            for k in range(4):
                n = mel[(bar * 4 + k) % 16] + (0 if bar < 12 else 2 if k == 3 else 0)
                square(t0 + k * b, T, n, b * 0.85, g=0.035, duty=0.5, vib=0.004)
    save(T.buf, out)

elif opt == 2:  # Insel: Steeldrum und Offbeat, 104 BPM, F-Dur
    T = Track(104, 16); b = T.beat
    prog = [(41, [57, 60, 65]), (46, [58, 62, 65]), (48, [60, 64, 67]), (41, [57, 60, 65])]
    mel = [(0, 77, .5), (.5, 76, .5), (1, 74, .5), (1.5, 72, 1), (3, 74, .5), (3.5, 77, .5),
           (4, 79, 1), (5, 77, .5), (5.5, 74, .5), (6, 72, 2), (8, 72, .5), (8.5, 74, .5), (9, 77, 1),
           (10, 79, .5), (10.5, 81, .5), (11, 79, 1), (12, 77, .5), (12.5, 76, .5), (13, 74, 1), (14, 77, 2)]
    for bar in range(16):
        r, ch = prog[bar % 4]; t0 = bar * 4 * b
        for (x, d) in [(0, 1), (1.5, .5), (2, 1), (3.5, .5)]: bass(t0 + x * b, T, r, d, g=0.3)
        for k in range(4): epiano(t0 + k * b + b / 2, T, ch, b * 0.35, g=0.03)  # Offbeat-Akkorde
        kick(t0, T, 0.35); kick(t0 + 2 * b, T, 0.35); clap(t0 + b, T, 0.05); clap(t0 + 3 * b, T, 0.05)
        for k in range(8): noise_hat(t0 + k * b / 2, T, 0.012 if k % 2 == 0 else 0.02)
        for k in range(8):
            if (bar + k) % 3 == 0: steeldrum(t0 + k * b / 2, T, ch[k % 3] + 12, g=0.05)
    for base in (16, 48):
        for (x, n, d) in mel: steeldrum((base + x) * b, T, n, g=0.13)
    save(T.buf, out)

elif opt == 3:  # Funky Business: Groove mit E-Piano und Bläsern, 98 BPM, a-Moll/Dorisch
    T = Track(98, 16); b = T.beat
    prog = [(45, [57, 60, 64, 67]), (50, [57, 62, 65, 69]), (45, [57, 60, 64, 67]), (52, [56, 59, 62, 64])]
    for bar in range(16):
        r, ch = prog[bar % 4]; t0 = bar * 4 * b
        for (x, d, o) in [(0, .5, 0), (.75, .25, 12), (1.5, .25, 0), (2, .5, 0), (2.75, .25, 7), (3.25, .25, 12), (3.5, .5, 10)]:
            bass(t0 + x * b, T, r - 12 + o + 12, d, g=0.3, saw=0.2)
        epiano(t0 + 0.5 * b, T, ch, b * 0.4, g=0.03); epiano(t0 + 1.75 * b, T, ch, b * 0.25, g=0.025); epiano(t0 + 2.5 * b, T, ch, b * 0.4, g=0.03)
        kick(t0, T, 0.4); kick(t0 + 1.75 * b, T, 0.25); kick(t0 + 2.5 * b, T, 0.35)
        snare(t0 + b, T, 0.9); snare(t0 + 3 * b, T, 0.9); snare(t0 + 3.75 * b, T, 0.3)
        for k in range(16): noise_hat(t0 + k * b / 4 + (0.02 if k % 2 else 0), T, 0.01 if k % 2 else 0.018, 0.015)
        if bar % 4 == 3 and bar >= 4:
            brass(t0 + 3 * b, T, [69, 72, 76], b * 0.3, g=0.02); brass(t0 + 3.5 * b, T, [71, 74, 77], b * 0.4, g=0.02)
        if bar >= 8:
            for (x, n, d) in [(0, 76, .5), (.5, 79, .25), (1, 81, .75), (2, 79, .5), (2.5, 76, .5), (3, 74, .5)]:
                if bar % 2 == 0: saw_lead(t0 + x * b, T, n, d * b, g=0.03)
    save(T.buf, out)

elif opt == 4:  # Synthwave: Retro-80er, treibend, 110 BPM, e-Moll
    T = Track(110, 16); b = T.beat
    prog = [(40, [64, 67, 71]), (36, [60, 64, 67]), (43, [62, 67, 71]), (38, [62, 66, 69])]
    mel = [(0, 79, 1), (1, 78, .5), (1.5, 76, 1.5), (3, 74, .5), (3.5, 76, .5), (4, 79, 1), (5, 81, 1), (6, 83, 2),
           (8, 83, .5), (8.5, 81, .5), (9, 79, 1), (10, 78, 1), (11, 76, 1), (12, 74, 1), (13, 76, 1), (14, 79, 2)]
    for bar in range(16):
        r, ch = prog[bar % 4]; t0 = bar * 4 * b
        pad(t0, T, ch, 4 * b, g=0.03, bright=0.35)
        for k in range(8): bass(t0 + k * b / 2, T, r + (12 if k % 2 else 0), 0.5 * b, g=0.24, saw=0.5)
        kick(t0, T, 0.45); kick(t0 + b, T, 0.45); kick(t0 + 2 * b, T, 0.45); kick(t0 + 3 * b, T, 0.45)
        snare(t0 + b, T, 1.2); snare(t0 + 3 * b, T, 1.2)
        for k in range(8): noise_hat(t0 + k * b / 2 + b / 4, T, 0.02)
        for k in range(16): pluck(t0 + k * b / 4, T, ch[k % 3] + 12, g=0.035, dec=0.08)
    for base in (16, 48):
        for (x, n, d) in mel: saw_lead((base + x) * b, T, n, d * b, g=0.035)
    save(T.buf, out)

elif opt == 5:  # Abenteuer: Pizzicato und Bläser, verspielt-orchestral, 120 BPM, D-Dur
    T = Track(120, 16); b = T.beat
    prog = [(38, [62, 66, 69]), (43, [62, 67, 71]), (45, [61, 64, 69]), (38, [62, 66, 69])]
    mel = [(0, 74, .5), (.5, 76, .5), (1, 78, 1), (2, 81, 1), (3, 78, 1), (4, 79, 1), (5, 76, 1), (6, 74, 2),
           (8, 74, .5), (8.5, 76, .5), (9, 78, 1), (10, 81, 1), (11, 83, 1), (12, 81, 1), (13, 79, 1), (14, 78, 2)]
    for bar in range(16):
        r, ch = prog[bar % 4]; t0 = bar * 4 * b
        for k in range(4): pizz(t0 + k * b, T, r + (0 if k % 2 == 0 else 7), g=0.2)
        for k in range(8): pizz(t0 + k * b / 2, T, ch[(k * 2) % 3] + 12, g=0.07)
        pad(t0, T, ch, 4 * b, g=0.02, bright=0.1)
        kick(t0, T, 0.3); snare(t0 + b, T, 0.5); kick(t0 + 2 * b, T, 0.3); snare(t0 + 3 * b, T, 0.5)
        for k in range(4): noise_hat(t0 + k * b + b / 2, T, 0.012)
        if bar % 4 == 3: brass(t0 + 2 * b, T, [r + 24, r + 28, r + 31], b * 1.5, g=0.022)
    for base in (16, 48):
        for (x, n, d) in mel: bell((base + x) * b, T, n, d, g=0.08); saw_lead((base + x) * b, T, n - 12, d * b * 0.9, g=0.015)
    save(T.buf, out)
