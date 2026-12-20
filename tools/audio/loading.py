# Musik für den Ladebildschirm (Hörproben 1-3). Option 3 „Horizont“ läuft in web/splash/horizont.mp3.
# Aufruf: python3 loading.py <1|2|3> <out.wav>, danach mit ffmpeg einblenden und als MP3 speichern.
import sys
import os
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'orchestral.py')).read()
src = src[:src.index("opt, mode = sys.argv[1]")]
exec(src)

MEL = [['E5', 1, 'G5', .5, 'A5', 1, 'B5', .5], ['C6', 1, 'B5', .5, 'A5', 1.5], ['G5', 1, 'A5', .5, 'B5', 1, 'D6', .5], ['A5', 3],
       ['B5', 1, 'A5', .5, 'G5', 1, 'E5', .5], ['G5', 1, 'A5', .5, 'E5', 1.5], ['C5', 1, 'D5', .5, 'E5', 1, 'A5', .5], ['F#5', 3]]
A = [('E', 'm'), ('C', ''), ('G', ''), ('D', ''), ('E', 'm'), ('C', ''), ('A', 'm'), ('B', 'm')]

def dawn(out):
    """Insel-Saga erwacht: nur Harfe und Streicher, werden langsam lauter, dann setzt die Flöte ein."""
    s = Song(108, 3)
    s.inst(0, HARP, 92, 54, 60); s.inst(2, STR1, 80, 64, 90); s.inst(3, FLUTE, 80, 72, 80); s.inst(1, CELLO, 80, 44, 70)
    prog = A + A
    for bar, (root, kind) in enumerate(prog):
        t = bar * 3
        ch = triad(root, kind, 4)
        lo = p(root + '2') if p(root + '2') >= p('E2') else p(root + '3')
        arp = [ch[0], ch[2], ch[1] + 12, ch[2] + 12, ch[1] + 12, ch[2]]
        for k in range(6):
            s.note(0, arp[k], t + k * .5, 1.4, 52 + bar * 2 if k in (0, 3) else 44 + bar * 2)
        s.chord(2, [lo + 12] + ch, t, 3, 30 + bar * 3)
        s.note(1, lo + 12, t, 3, 40 + bar * 2)
        if bar >= 8:
            m = MEL[bar % 8]; pos = t
            for i in range(0, len(m), 2):
                s.note(3, m[i], pos, m[i + 1] * .95, 66); pos += m[i + 1]
    s.render(out, len(prog) * 3)

def musicbox(out):
    """Spieluhr: das Insel-Saga-Thema langsam auf Celesta, darunter warmer Streicherteppich."""
    s = Song(96, 3)
    s.inst(0, CELESTA, 96, 70, 80); s.inst(1, HARP, 70, 50, 60); s.inst(2, SSTR, 70, 64, 100); s.inst(3, CELLO, 70, 44, 70)
    prog = A + A
    for bar, (root, kind) in enumerate(prog):
        t = bar * 3
        ch = triad(root, kind, 4)
        lo = p(root + '2') if p(root + '2') >= p('E2') else p(root + '3')
        m = MEL[bar % 8]; pos = t
        for i in range(0, len(m), 2):
            s.note(0, p(m[i]) + (12 if bar >= 8 else 0), pos, m[i + 1] * .9, 70); pos += m[i + 1]
        for k in (0, 1.5):
            s.chord(1, [ch[0] - 12, ch[2] - 12], t + k, 1.4, 40, roll=.04)
        s.chord(2, [lo + 12] + ch, t, 3, 44)
        s.note(3, lo + 12, t, 3, 46)
    s.render(out, len(prog) * 3)

def horizon(out):
    """Horizont: ruhiger Klangteppich aus Chor und Streichern, ein Horn ruft das Motiv aus der Ferne,
    am Ende eine leise Paukenwelle, als würde gleich etwas beginnen."""
    s = Song(60)
    s.inst(0, STR1, 84, 64, 100); s.inst(1, CHOIR, 76, 64, 110); s.inst(2, HORN, 90, 50, 100); s.inst(3, TIMP, 80, 64, 80)
    s.inst(4, HARP, 70, 80, 80); s.inst(5, CELLO, 84, 44, 80)
    prog = [('E', 'm'), ('C', ''), ('G', ''), ('D', ''), ('E', 'm'), ('C', ''), ('A', 'm'), ('B', 'm')]
    motif = [('E4', 1), ('G4', .5), ('A4', .5), ('B4', 2)]
    for bar, (root, kind) in enumerate(prog):
        t = bar * 4
        ch = triad(root, kind, 4)
        lo = p(root + '2') if p(root + '2') >= p('E2') else p(root + '3')
        s.chord(0, [lo + 12] + ch, t, 4, 46 + (bar % 4) * 4)
        s.chord(1, ch, t, 4, 40 + (bar % 4) * 4)
        s.note(5, lo + 12, t, 4, 56)
        for k in range(4):
            s.note(4, ch[k % 3] + 12, t + k + .5, 2, 34)
        if bar in (1, 5):
            pos = t
            for n, d in motif:
                s.note(2, n, pos, d * .97, 62); pos += d
        if bar in (3, 7):
            for k in range(12):
                s.note(3, p('E2') + 7, t + 1 + k * .25, .25, 20 + k * 3)
    s.render(out, len(prog) * 4)

{'1': dawn, '2': musicbox, '3': horizon}[sys.argv[1]](sys.argv[2])
