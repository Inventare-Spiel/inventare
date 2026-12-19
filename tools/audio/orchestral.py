# Neue Hintergrundmusik: locker, aber mit etwas Epik. Je Option eine ruhige Version (Menü/Insel)
# und eine Match-Version (gleiches Thema, mehr Antrieb). Noten -> MIDI -> FluidSynth mit FluidR3_GM (MIT).
# Aufruf: python3 orchestral.py <A|B|C> <ruhig|match> <out.wav>
import random, subprocess, sys, tempfile, os
import numpy as np
import mido

SF2 = '/usr/share/sounds/sf2/FluidR3_GM.sf2'
SR = 44100
rnd = random.Random(7)
N = {n: i for i, n in enumerate(['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'])}
N.update({'Db': 1, 'Eb': 3, 'Gb': 6, 'Ab': 8, 'Bb': 10})


def p(s):  # 'F#5' -> MIDI-Nummer
    return 12 * (int(s[-1]) + 1) + N[s[:-1]]


class Song:
    def __init__(self, bpm, beats_per_bar=4):
        self.bpm, self.bpb = bpm, beats_per_bar
        self.ev = []  # (beat, kind, chan, a, b)
        self.progs = {}

    def inst(self, ch, prog, vol=100, pan=64, rev=60, bank=0):
        self.progs[ch] = (prog, vol, pan, rev, bank)

    def note(self, ch, pitch, beat, dur, vel=80, human=0.02):
        if isinstance(pitch, str):
            pitch = p(pitch)
        b = max(0, beat + rnd.uniform(-human, human))
        v = max(1, min(127, int(vel + rnd.randint(-5, 5))))
        self.ev.append((b, 1, ch, pitch, v))
        self.ev.append((b + dur * 0.97, 0, ch, pitch, 0))

    def chord(self, ch, pitches, beat, dur, vel=70, roll=0.0):
        for i, x in enumerate(pitches):
            self.note(ch, x, beat + i * roll, dur - i * roll, vel)

    def cc(self, ch, beat, num, val):
        self.ev.append((beat, 2, ch, num, int(val)))

    def ramp(self, ch, b0, b1, v0, v1, num=11, steps=24):
        for i in range(steps + 1):
            self.cc(ch, b0 + (b1 - b0) * i / steps, num, v0 + (v1 - v0) * i / steps)

    def render(self, out, total_beats, tail_s=4.0):
        mid = mido.MidiFile(ticks_per_beat=480)
        tr = mido.MidiTrack()
        mid.tracks.append(tr)
        tr.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(self.bpm)))
        for ch, (prog, vol, pan, rev, bank) in self.progs.items():
            if bank:
                tr.append(mido.Message('control_change', channel=ch, control=0, value=bank))
            tr.append(mido.Message('program_change', channel=ch, program=prog))
            tr.append(mido.Message('control_change', channel=ch, control=7, value=vol))
            tr.append(mido.Message('control_change', channel=ch, control=10, value=pan))
            tr.append(mido.Message('control_change', channel=ch, control=91, value=rev))
            tr.append(mido.Message('control_change', channel=ch, control=93, value=20))
        evs = sorted(self.ev, key=lambda e: (e[0], e[1]))
        last = 0
        for b, kind, ch, a, v in evs:
            t = int(round(b * 480))
            d = max(0, t - last)
            last = max(last, t)
            if kind == 1:
                tr.append(mido.Message('note_on', channel=ch, note=a, velocity=v, time=d))
            elif kind == 0:
                tr.append(mido.Message('note_off', channel=ch, note=a, velocity=0, time=d))
            else:
                tr.append(mido.Message('control_change', channel=ch, control=a, value=max(0, min(127, v)), time=d))
        end = int((total_beats + tail_s * self.bpm / 60) * 480)
        tr.append(mido.MetaMessage('end_of_track', time=max(0, end - last)))
        with tempfile.TemporaryDirectory() as td:
            mp = os.path.join(td, 's.mid')
            wp = os.path.join(td, 's.wav')
            mid.save(mp)
            subprocess.run(['fluidsynth', '-ni', '-g', '0.6', '-r', str(SR), '-o', 'synth.reverb.room-size=0.75',
                            '-o', 'synth.reverb.width=0.9', '-o', 'synth.reverb.level=0.7', '-F', wp, SF2, mp],
                           check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            import wave
            with wave.open(wp) as w:
                x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).reshape(-1, 2).astype(np.float32) / 32768
        L = int(total_beats * 60 / self.bpm * SR)
        body = x[:L].copy()
        tail = x[L:L + int(tail_s * SR)]
        body[:len(tail)] += tail  # Hall vom Ende läuft in den Anfang: nahtlose Schleife
        body /= max(1e-6, np.abs(body).max()) / 0.89
        import wave
        with wave.open(out, 'wb') as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((body * 32767).astype(np.int16).tobytes())


# GM-Programme (0-basiert)
PIANO, EPIANO, NYLON, ABASS, FBASS, VIOLIN, CELLO, TREM, PIZZ, HARP, TIMP = 0, 4, 24, 32, 33, 40, 42, 44, 45, 46, 47
STR1, STR2, SSTR, CHOIR, TRUMPET, HORN, BRASS, FLUTE, CLAR, OBOE, WHISTLE, TAIKO, CELESTA, MARIMBA = 48, 49, 50, 52, 56, 60, 61, 73, 71, 68, 78, 116, 8, 12
DR = 9


def drums(s, beat, n, vel=60):
    s.note(DR, n, beat, 0.2, vel, human=0.01)


def triad(root, kind, octave=4):
    r = p(root + str(octave))
    return [r, r + (3 if kind == 'm' else 4), r + 7]


def option_a(match):
    """„Aufbruch“: Abenteuer-Stimmung, 92 BPM, D-Dur. Harfe und Pizzicato tragen locker,
    im B-Teil kommen Hörner, volle Streicher und weiche Pauken."""
    s = Song(96 if match else 90)
    s.inst(0, HARP, 92, 50, 50); s.inst(1, PIZZ, 88, 80, 50); s.inst(2, STR1, 78, 64, 80); s.inst(3, FLUTE, 96, 70, 70)
    s.inst(4, HORN, 104, 54, 80); s.inst(5, TIMP, 100, 64, 60); s.inst(6, CELLO, 92, 40, 60); s.inst(7, CHOIR, 70, 64, 90)
    s.inst(8, TREM, 80, 74, 70)
    s.progs[DR] = (0, 90, 64, 40, 0)
    A = [('D', ''), ('B', 'm'), ('G', ''), ('A', ''), ('D', ''), ('F#', 'm'), ('G', ''), ('A', '')]
    B = [('B', 'm'), ('G', ''), ('D', ''), ('A', ''), ('B', 'm'), ('G', ''), ('E', 'm'), ('A', '')]
    prog = A + A + B + A
    mel = [[('F#5', 1), ('A5', 1), ('D6', 1.5), ('C#6', .5)], [('B5', 2), ('A5', 1), ('F#5', 1)],
           [('G5', 1), ('B5', 1), ('D6', 1), ('B5', 1)], [('A5', 3), ('E5', 1)],
           [('F#5', 1), ('A5', 1), ('D6', 1.5), ('E6', .5)], [('C#6', 2), ('A5', 1), ('C#6', 1)],
           [('B5', 1.5), ('A5', .5), ('G5', 1), ('B5', 1)], [('A5', 4)]]
    horn = [[('B3', 2), ('F#3', 1), ('B3', 1)], [('D4', 3), ('C#4', .5), ('B3', .5)], [('A3', 2), ('F#3', 2)],
            [('E3', 1.5), ('A3', .5), ('C#4', 2)], [('B3', 1), ('C#4', 1), ('D4', 1), ('E4', 1)],
            [('F#4', 3), ('E4', .5), ('D4', .5)], [('E4', 2), ('D4', 1), ('B3', 1)], [('C#4', 2), ('A3', 1), ('E4', 1)]]
    for bar, (root, kind) in enumerate(prog):
        t = bar * 4
        sec = bar // 8  # 0 A1, 1 A2 mit Flöte, 2 B episch, 3 A3
        ch = triad(root, kind, 4)
        lo = p(root + '2') if p(root + '2') >= p('E2') else p(root + '3')
        # Harfe: weiche Achtel-Arpeggien
        arp = [ch[0], ch[1], ch[2], ch[0] + 12, ch[2], ch[1] + 12, ch[2] + 12, ch[1] + 12]
        for k in range(8):
            s.note(0, arp[k], t + k * .5, 1.2, 62 if k % 2 else 72)
        # Pizzicato-Bass: Grundton und Quinte
        for k, off in enumerate([0, 7, 12, 7] if not match else [0, 0, 7, 0, 12, 0, 7, 0]):
            step = 1 if not match else .5
            s.note(1, lo + 12 + off, t + k * step, .4, 74 if k % 2 == 0 else 60)
        # Streicher-Teppich
        sv = {0: 48, 1: 56, 2: 80, 3: 58}[sec] + (8 if match else 0)
        s.chord(2, [lo + 12] + ch, t, 4, sv)
        if sec == 2:
            s.note(6, lo + 12, t, 4, 72)
            s.chord(7, ch, t, 4, 58)
        if sec in (1, 3):
            pos = t
            for n, d in mel[bar % 8]:
                s.note(3, n, pos, d * .95, 78)
                pos += d
        if sec == 2:
            pos = t
            for n, d in horn[bar % 8]:
                s.note(4, p(n) + 12, pos, d * .98, 90 if match else 80)
                pos += d
            # Pauken weich auf der Eins, Wirbel vor dem Höhepunkt
            s.note(5, lo + 12 if lo + 12 <= p('F3') else lo, t, 1.5, 70 if not match else 88)
            if bar % 4 == 3:
                for k in range(8):
                    s.note(5, p('A2'), t + 2 + k * .25, .25, 40 + k * 6)
        if sec == 3 and bar % 2 == 1:
            s.note(4, ch[2] - 12, t, 3.5, 58)  # Horn-Echo
        # leichte Percussion
        for k in range(4):
            drums(s, t + k + .5, 70, 34 if not match else 46)  # Maracas
        if match:
            # Match: Taiko-Puls und Streicher-Tremolo, gleiches Thema, mehr Antrieb
            for k, v in [(0, 92), (1.5, 70), (2, 84), (3, 70), (3.5, 64)]:
                drums(s, t + k, 41 if k else 36, v)
            if bar % 8 == 7:
                drums(s, t + 3, 49, 70)
            s.chord(8, [ch[0] + 12, ch[2] + 12], t, 4, 52 if sec != 2 else 66)
        if bar % 8 == 7 and sec in (1,):
            s.note(5, p('A2'), t + 3, 1, 50)
    s.render(sys.argv[3], len(prog) * 4)


def option_b(match):
    """„Insel-Saga“: Wiegender 6/8, E-Moll/G-Dur, Flöte/Whistle über Harfe, im B-Teil Chor, Hörner, Trommeln."""
    bpb = 3  # 6/8: ein Takt = 3 Viertel
    s = Song(126, bpb)  # gleiches Tempo in beiden Versionen: der Übergang kann im Takt überblenden
    s.inst(0, HARP, 96, 54, 50); s.inst(1, CELLO, 86, 44, 60); s.inst(2, STR1, 76, 64, 80); s.inst(3, WHISTLE, 84, 72, 70)
    s.inst(4, HORN, 104, 56, 80); s.inst(5, TIMP, 96, 64, 60); s.inst(6, NYLON, 82, 84, 40); s.inst(7, CHOIR, 72, 64, 90)
    s.progs[DR] = (0, 90, 64, 40, 0)
    A = [('E', 'm'), ('C', ''), ('G', ''), ('D', ''), ('E', 'm'), ('C', ''), ('A', 'm'), ('B', 'm')]
    B = [('C', ''), ('G', ''), ('D', ''), ('E', 'm'), ('C', ''), ('G', ''), ('D', ''), ('D', '')]
    prog = A + A + B + B + A
    # Melodie in Achteln (0.5), je Takt 6 Achtel
    mel = [['E5', 1, 'G5', .5, 'A5', 1, 'B5', .5], ['C6', 1, 'B5', .5, 'A5', 1.5], ['G5', 1, 'A5', .5, 'B5', 1, 'D6', .5], ['A5', 3],
           ['B5', 1, 'A5', .5, 'G5', 1, 'E5', .5], ['G5', 1, 'A5', .5, 'E5', 1.5], ['C5', 1, 'D5', .5, 'E5', 1, 'A5', .5], ['F#5', 3]]
    big = [['E5', 1.5, 'G5', 1.5], ['D5', 3], ['A4', 1.5, 'D5', 1.5], ['B4', 3], ['C5', 1, 'D5', .5, 'E5', 1.5], ['D5', 1.5, 'B4', 1.5], ['A4', 3], ['F#4', 1.5, 'A4', 1.5]]
    for bar, (root, kind) in enumerate(prog):
        t = bar * bpb
        sec = bar // 8  # 0 A, 1 A+Melodie, 2 B, 3 B voll, 4 A+Melodie
        ch = triad(root, kind, 4)
        lo = p(root + '2') if p(root + '2') >= p('E2') else p(root + '3')
        arp = [ch[0], ch[2], ch[1] + 12, ch[2] + 12, ch[1] + 12, ch[2]]
        for k in range(6):
            s.note(0, arp[k], t + k * .5, 1.0, 70 if k in (0, 3) else 58)
        s.note(1, lo + 12, t, 1.4, 70); s.note(1, lo + 19, t + 1.5, 1.4, 58)
        if sec >= 1:
            for k in (0, 1.5):
                s.chord(6, [ch[0] - 12, ch[1] - 12, ch[2] - 12], t + k, 1.2, 46, roll=.03)
        sv = {0: 44, 1: 52, 2: 70, 3: 84, 4: 54}[sec] + (6 if match else 0)
        s.chord(2, [lo + 12] + ch, t, 3, sv)
        if sec in (1, 4):
            m = mel[bar % 8]; pos = t
            for i in range(0, len(m), 2):
                s.note(3, m[i], pos, m[i + 1] * .95, 74); pos += m[i + 1]
        if sec in (2, 3):
            m = big[bar % 8]; pos = t
            for i in range(0, len(m), 2):
                s.note(4, m[i], pos, m[i + 1] * .98, 70 if sec == 2 else 88); pos += m[i + 1]
            if sec == 3:
                s.chord(7, ch, t, 3, 62)
                pos = t
                for i in range(0, len(m), 2):
                    s.note(3, p(m[i]) + 12, pos, m[i + 1] * .95, 70); pos += m[i + 1]
            s.note(5, lo + 12 if lo + 12 <= p('F3') else lo, t, 1.2, 64 if sec == 2 else 84)
            if sec == 3 and bar % 8 == 7:
                for k in range(12):
                    s.note(5, p('D3'), t + k * .25, .25, 40 + k * 4)
        # Handtrommel im 6/8
        for k, v in [(0, 54), (1.5, 44), (2.5, 34)]:
            drums(s, t + k, 64 if k else 63, v + (14 if match else 0))
        if match:
            for k, v in [(0, 96), (1, 60), (1.5, 84), (2.5, 66)]:
                drums(s, t + k, 36 if k in (0, 1.5) else 45, v)
            s.chord(8, [ch[0] + 12, ch[2] + 12], t, 3, 50)
    if match:
        s.inst(8, TREM, 80, 74, 70)
    s.render(sys.argv[3], len(prog) * bpb)


def option_c(match):
    """„Goldene Stunde“: Lockerer Groove mit E-Piano und Besen, 84 BPM, A-Moll/C-Dur.
    Cello und Horn bringen Epik, im zweiten Teil Streicher-Aufschwung mit Pauke."""
    s = Song(84 if not match else 92)
    s.inst(0, EPIANO, 92, 60, 60); s.inst(1, ABASS, 104, 64, 30); s.inst(2, STR2, 74, 64, 80); s.inst(3, CELLO, 96, 44, 60)
    s.inst(4, HORN, 100, 80, 80); s.inst(5, TIMP, 96, 64, 60); s.inst(6, CELESTA, 70, 84, 80); s.inst(7, CHOIR, 64, 64, 90)
    s.progs[DR] = (40 if not match else 0, 92, 64, 30, 0)  # Besen-Set, im Match normales Set
    A = [('A', 'm7'), ('F', 'maj7'), ('C', ''), ('G', ''), ('A', 'm7'), ('F', 'maj7'), ('D', 'm7'), ('E', 'sus')]
    B = [('F', 'maj7'), ('G', ''), ('E', 'm7'), ('A', 'm7'), ('F', 'maj7'), ('G', ''), ('A', 'm7'), ('E', 'sus')]
    prog = A + A + B + A
    shapes = {'m7': [0, 3, 7, 10], 'maj7': [0, 4, 7, 11], '': [0, 4, 7, 14], 'sus': [0, 5, 7, 10]}
    cello = [['E4', 2, 'C4', 1, 'B3', 1], ['A3', 3, 'C4', 1], ['G3', 2, 'E4', 2], ['D4', 4],
             ['E4', 1, 'G4', 1, 'A4', 1.5, 'G4', .5], ['F4', 2, 'E4', 1, 'C4', 1], ['D4', 2, 'F4', 1, 'A3', 1], ['B3', 4]]
    horn = [['A4', 2, 'C5', 2], ['D5', 3, 'B4', 1], ['G4', 2, 'B4', 1, 'E5', 1], ['C5', 4],
            ['A4', 2, 'C5', 2], ['D5', 2, 'E5', 2], ['C5', 1.5, 'B4', .5, 'A4', 2], ['G#4', 4]]
    for bar, (root, kind) in enumerate(prog):
        t = bar * 4
        sec = bar // 8
        r = p(root + '3')
        if r > p('E3'):
            r -= 12
        ch = [r + 12 + i for i in shapes[kind]]
        # E-Piano: lockerer Rhythmus
        for k, d, v in [(0, 1.4, 62), (1.5, .9, 50), (2.5, 1.4, 56), (3.5, .5, 44)]:
            s.chord(0, ch, t + k, d, v, roll=.015)
        # Kontrabass mit Swing
        for k, off in [(0, 0), (1.5, 7), (2, 12), (3.5, 10 if 'm' in kind or kind == 'sus' else 11)]:
            s.note(1, r - 12 + off if off < 12 else r + off - 12, t + k, .6, 80)
        sv = {0: 40, 1: 50, 2: 76, 3: 50}[sec] + (8 if match else 0)
        s.chord(2, [r] + ch[:3], t, 4, sv)
        if sec in (1, 3):
            m = cello[bar % 8]; pos = t
            for i in range(0, len(m), 2):
                s.note(3, m[i], pos, m[i + 1] * .96, 78); pos += m[i + 1]
            if bar % 2 == 0:
                s.note(6, ch[-1] + 12, t + 3.5, .5, 50); s.note(6, ch[1] + 24, t + 3.75, .5, 44)
        if sec == 2:
            m = horn[bar % 8]; pos = t
            for i in range(0, len(m), 2):
                s.note(4, m[i], pos, m[i + 1] * .98, 82 if not match else 94); pos += m[i + 1]
            s.chord(7, ch[:3], t, 4, 54)
            s.note(3, r, t, 4, 64)
            s.note(5, r if r <= p('F3') else r - 12, t, 1.5, 68 if not match else 86)
            if bar % 4 == 3:
                for k in range(8):
                    s.note(5, p('E3') - 12 + 12, t + 2 + k * .25, .25, 40 + k * 6)
        # Schlagzeug
        sw = .17  # Swing
        if not match:
            for k in range(4):
                drums(s, t + k, 36 if k in (0, 2) else 38, 56 if k in (0, 2) else 40)
                drums(s, t + k + .5 + sw, 42, 30)
                drums(s, t + k, 42, 36)
        else:
            for k in range(4):
                drums(s, t + k, 36 if k in (0, 2) else 38, 84 if k in (0, 2) else 70)
                drums(s, t + k + .5, 42, 44); drums(s, t + k, 42, 52)
            drums(s, t + 2.5, 36, 64)
            if bar % 8 == 7:
                for k in range(4):
                    drums(s, t + 2 + k * .5, 45 + (3 - k) * 2, 70 + k * 6)
            if bar % 8 == 0:
                drums(s, t, 49, 72)
    if match:
        s.inst(8, TREM, 80, 74, 70)
    s.render(sys.argv[3], len(prog) * 4)


def option_search(_):
    """Gegnersuche: Insel-Saga-Motiv in Moll, treibende Streicher-Ostinati, Taikos, Blechbläser-Stöße,
    Chor und eine Steigerung über 16 Takte."""
    s = Song(124)
    s.inst(0, STR1, 96, 64, 70); s.inst(1, CELLO, 104, 44, 50); s.inst(2, BRASS, 100, 64, 70); s.inst(3, HORN, 108, 54, 80)
    s.inst(4, TIMP, 110, 64, 60); s.inst(5, CHOIR, 84, 64, 90); s.inst(6, TREM, 90, 80, 70); s.inst(7, TAIKO, 112, 60, 50)
    s.inst(8, PIZZ, 90, 74, 40)
    s.progs[DR] = (0, 100, 64, 40, 0)
    prog = [('E', 'm'), ('C', ''), ('D', ''), ('B', 'm')] * 2 + [('E', 'm'), ('C', ''), ('A', 'm'), ('B', '')] * 2
    motif = ['E5', 'G5', 'A5', 'B5']
    for bar, (root, kind) in enumerate(prog):
        t = bar * 4
        grow = bar / 15  # 0 -> 1
        ch = triad(root, kind, 3)
        if kind == '' and root == 'B':
            ch = [p('B3'), p('D#4'), p('F#4')]
        lo = ch[0] - 12 if ch[0] - 12 >= p('E2') else ch[0]
        # Cello/Bass-Ostinato in Achteln
        for k in range(8):
            s.note(1, lo + (12 if k in (3, 6) else 0), t + k * .5, .4, 84 if k % 2 == 0 else 70)
        # Streicher-Sechzehntel ab Takt 5
        if bar >= 4:
            for k in range(16):
                s.note(8, ch[(k // 2) % 3] + 12, t + k * .25, .2, 56 + int(20 * grow) + (10 if k % 4 == 0 else 0))
        s.chord(6, [c + 12 for c in ch], t, 4, 48 + int(30 * grow))
        # Taiko-Muster
        for k, v in [(0, 110), (.75, 70), (1.5, 90), (2, 100), (3, 84), (3.5, 96)]:
            s.note(7, p('C3'), t + k, .5, v)
        drums(s, t, 36, 90); drums(s, t + 2, 36, 80); drums(s, t + 2.5, 36, 60)
        if bar % 4 == 3:
            for k in range(8):
                s.note(4, p('E2') + 7, t + 2 + k * .25, .25, 50 + k * 8)
        else:
            s.note(4, lo if lo <= p('F3') else lo - 12, t, 1.5, 96)
        # Blechbläser-Stöße und Motiv
        s.chord(2, [c + 12 for c in ch], t, .5, 92)
        s.chord(2, [c + 12 for c in ch], t + 1.5, .5, 80)
        if bar >= 8:
            for k, n in enumerate(motif):
                s.note(3, p(n) - 12 + (2 if root == 'C' and k == 3 else 0), t + k, .95, 92)
            s.chord(5, [c + 12 for c in ch], t, 4, 64)
        if bar == 15:
            drums(s, t + 3, 49, 90)
            for k in range(4):
                drums(s, t + 2 + k * .5, 47 - k * 2, 90)
        if bar % 4 == 0:
            drums(s, t, 49, 64 + int(30 * grow))
    s.render(sys.argv[3], len(prog) * 4)


opt, mode = sys.argv[1], sys.argv[2]
{'A': option_a, 'B': option_b, 'C': option_c, 'S': option_search}[opt](mode == 'match')
