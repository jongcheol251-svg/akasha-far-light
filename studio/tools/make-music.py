"""임시 배경 음악을 만든다. 표준 라이브러리만 쓴다(음원 파일을 쓰지 않으므로 권리 문제가 없다).
실행: python studio/tools/make-music.py [곡 …]   결과: game/assets/music/*.wav
곡마다 길이가 딱 맞게 되풀이된다. 지역 곡은 평소(_calm)와 전투(_fight)를 겹쳐 틀 수 있게 빠르기와 길이가 같다."""
import array, math, os, random, sys, wave
from multiprocessing import Pool

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "music")
SIZE = 2048
NOTE = {n: i for i, n in enumerate("C Db D Eb E F Gb G Ab A Bb B".split())}


def table(parts):
    t = [sum(a * math.sin(2 * math.pi * k * i / SIZE) for k, a in parts) for i in range(SIZE)]
    top = max(map(abs, t))
    return [v / top for v in t]


TONES = {
    "pad": table([(1, 1), (2, .45), (3, .28), (4, .12), (5, .08)]),
    "bass": table([(1, 1), (2, .5), (3, .3), (4, .15)]),
    "saw": table([(k, 1 / k) for k in range(1, 9)]),
    "square": table([(k, 1 / k) for k in range(1, 10, 2)]),
    "bell": table([(1, 1), (3, .35), (4, .5), (9, .12)]),
    "wood": table([(1, 1), (4, .3), (10, .08)]),
    "string": table([(k, 1 / k ** 1.3) for k in range(1, 12)]),
}


def hz(name, octave):
    return 440.0 * 2 ** ((NOTE[name] + (octave - 4) * 12 - 9) / 12)


class Song:
    def __init__(self, bpm, bars, beats=4):
        self.beat = int(RATE * 60 / bpm)
        self.beats = beats
        self.n = self.beat * beats * bars
        self.buf = [0.0] * self.n
        self.wet = [0.0] * self.n
        self.rng = random.Random(7)

    def note(self, at, long, freq, tone, vol, attack=.01, fall=3.0, wet=.25, bend=0.0):
        """at과 long은 박. fall이 0이면 끝까지 이어지고, 크면 빨리 사그라든다"""
        start, n, t = int(at * self.beat), int(long * self.beat), TONES[tone]
        a, r = max(int(attack * RATE), 1), min(int(.06 * RATE) if fall else int(.5 * RATE), max(n // 2, 1))
        step, ph, buf, wt, N = freq * SIZE / RATE, 0.0, self.buf, self.wet, self.n
        drop = math.exp(-fall / RATE) if fall else 1.0
        env = vol
        for i in range(n):
            g = env * (i / a if i < a else 1.0) * ((n - i) / r if n - i < r else 1.0)
            v = t[int(ph) & 2047] * g
            j = (start + i) % N
            buf[j] += v
            wt[j] += v * wet
            ph += step * (1 + bend * math.sin(i * 5.2 * 2 * math.pi / RATE))
            env *= drop

    def drum(self, at, kind, vol):
        start, N, buf, rnd = int(at * self.beat), self.n, self.buf, self.rng.random
        if kind in ("kick", "tom", "taiko"):
            hi, lo, long, k = {"kick": (130, 44, .28, 13), "tom": (190, 90, .3, 10), "taiko": (120, 58, .6, 6)}[kind]
            ph = 0.0
            for i in range(int(long * RATE)):
                t = i / RATE
                ph += (lo + (hi - lo) * math.exp(-t * 28)) / RATE
                buf[(start + i) % N] += math.sin(2 * math.pi * ph) * math.exp(-t * k) * vol * min(1.0, (long - t) * 40)
            return
        long, k, low = {"snare": (.2, 20, .55), "hat": (.05, 70, 0.0), "shaker": (.09, 34, .1), "clap": (.16, 24, .4)}[kind]
        last = 0.0
        for i in range(int(long * RATE)):
            t = i / RATE
            x = rnd() * 2 - 1
            v = x * low + (x - last) * (1 - low) * .6
            last = x
            if kind == "snare":
                v += .6 * math.sin(2 * math.pi * 185 * t)
            buf[(start + i) % N] += v * math.exp(-t * k) * vol * min(1.0, i / 20)

    def save(self, name, loud=.2):
        # 짧은 울림. 되풀이되는 자리에서 끊기지 않게 두 바퀴 돌리고 둘째 바퀴를 쓴다
        N, out = self.n, self.buf[:]
        for size, back in ((1117, .74), (1361, .71), (1531, .69)):
            ring, p, low = [0.0] * size, 0, 0.0
            for lap in (0, 1):
                for i, x in enumerate(self.wet):
                    y = ring[p]
                    low += (y - low) * .45
                    ring[p] = x + low * back
                    p = p + 1 if p + 1 < size else 0
                    if lap:
                        out[i] += y * .5
        rms = math.sqrt(sum(v * v for v in out) / N)
        g = loud / max(rms, 1e-9)
        data = array.array("h", (int(math.tanh(v * g * 1.1) * 30000) for v in out))
        os.makedirs(OUT, exist_ok=True)
        with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(data.tobytes())
        print("%-16s %5.1f초  크기 %.3f  최대 %d  이음매 %d" % (name, N / RATE, math.sqrt(sum((v / 32768) ** 2 for v in data) / N), max(map(abs, data)), abs(data[0] - data[-1])))


def chord(text):
    """'A:C E' → 첫 음은 낮은음, 나머지는 화음"""
    root, rest = text.split(":")
    return root, rest.split()


def pads(s, chords, vol=.16, octave=4, tone="pad", each=4):
    for i, c in enumerate(chords):
        root, rest = chord(c)
        for n in [root] + rest:
            o = octave if NOTE[n] >= NOTE[root] or n == root else octave + 1
            f = hz(n, o - (1 if NOTE[root] > 7 else 0))
            s.note(i * each, each + .4, f, tone, vol / 2, attack=.5, fall=0, wet=.5)
            s.note(i * each, each + .4, f * 1.004, tone, vol / 2, attack=.7, fall=0, wet=.5)


def bass(s, chords, steps, vol=.4, each=4, octave=2, tone="bass", long=.45):
    for i, c in enumerate(chords):
        root = chord(c)[0]
        for at, up in steps:
            s.note(i * each + at, long, hz(root, octave + up), tone, vol, attack=.006, fall=2.5, wet=.05)


def arp(s, chords, pattern, step, vol, tone, octave=5, each=4, fall=5.0, wet=.4, long=None):
    for i, c in enumerate(chords):
        root, rest = chord(c)
        tones = [root] + rest
        for k in range(int(each / step)):
            p = pattern[k % len(pattern)]
            if p is None:
                continue
            n = tones[p % len(tones)]
            o = octave + p // len(tones) + (1 if NOTE[n] < NOTE[root] else 0) - (1 if NOTE[root] > 7 else 0)
            s.note(i * each + k * step, long or step * 1.8, hz(n, o), tone, vol * (1.0 if k % 4 == 0 else .78), attack=.004, fall=fall, wet=wet)


def tune(s, line, vol, tone, octave=5, start=0.0, fall=1.2, wet=.45, bend=.004):
    """'A4.5'가 아니라 [(음, 옥타브 차이, 박)]. 음이 None이면 쉼"""
    at = start
    for n, up, long in line:
        if n:
            s.note(at, long * .96, hz(n, octave + up), tone, vol, attack=.02, fall=fall, wet=wet, bend=bend)
        at += long


def beat(s, bars, kick, snare, hat, vol=1.0, kinds=("kick", "snare", "hat")):
    for b in range(bars):
        for kind, places, v in zip(kinds, (kick, snare, hat), (.75, .4, .16)):
            for p in places:
                s.drum(b * s.beats + p, kind, v * vol)


EIGHTH = [i * .5 for i in range(8)]
SIXTEENTH = [i * .25 for i in range(16)]


def ship():
    c = ["D:Gb A Db", "A:Db E B", "B:D Gb A", "G:B D Gb"] * 2 + ["G:B D A", "A:Db E B", "Gb:A Db E", "B:D Gb A"]
    s = Song(76, 12)
    pads(s, c, .2)
    arp(s, c, [0, None, 2, None, 3, None, 1, None], .5, .11, "bell", 5, fall=2.0, wet=.6)
    bass(s, c, [(0, 0)], .24, long=3.0)
    tune(s, [("Gb", 0, 3), ("E", 0, 1), ("E", 0, 2), ("Db", 0, 2), ("D", 0, 3), ("E", 0, 1), ("D", 0, 4)], .1, "pad", 5, 16)
    tune(s, [("B", 0, 3), ("A", 0, 1), ("A", 0, 2), ("E", 0, 2), ("Gb", 0, 3), ("A", 0, 1), ("Gb", 0, 4)], .1, "pad", 5, 32)
    s.save("ship", .13)


def starfall(fight):
    c = ["A:C E G", "F:A C E", "C:E G B", "G:B D A"] * 2 + ["D:F A C", "F:A C E", "A:C E G", "E:Ab B D"] + ["F:A C E", "G:B D A", "A:C E G", "A:C E G"]
    s = Song(112, 16)
    if not fight:
        pads(s, c, .18)
        bass(s, c, [(0, 0), (1.5, 0), (3, 0)], .3)
        arp(s, c, [0, None, None, 2, None, None, 3, None], .5, .12, "square", 5, fall=4, wet=.6)
        s.save("starfall_calm", .13)
        return
    beat(s, 16, [0, 1, 2, 3], [1, 3], [x + .5 for x in range(4)] + [.25, 2.25])
    bass(s, c, [(x, int(i % 2)) for i, x in enumerate(EIGHTH)], .34, tone="saw", long=.4)
    arp(s, c, [0, 2, 3, 2, 1, 2, 3, 4], .25, .09, "square", 5, fall=9)
    lead = [("E", 0, 1.5), ("D", 0, .5), ("C", 0, 1), ("E", 0, 1), ("A", 0, 1.5), ("G", 0, .5), ("E", 0, 2), ("G", 0, 1.5), ("E", 0, .5), ("D", 0, 1), ("C", 0, 1), ("D", 0, 3), (None, 0, 1)]
    tune(s, lead, .13, "saw", 5, 16)
    tune(s, [("F", 0, 2), ("A", 0, 2), ("C", 1, 2), ("A", 0, 2), ("E", 0, 2), ("A", 0, 2), ("Ab", 0, 2), ("B", 0, 2)], .13, "saw", 5, 32)
    tune(s, [("A", 0, 1.5), ("C", 1, .5), ("A", 0, 2), ("B", 0, 1.5), ("D", 1, .5), ("B", 0, 2), ("A", 0, 6), (None, 0, 2)], .13, "saw", 5, 48)
    s.save("starfall_fight", .16)


def ohsone(fight):
    c = ["E:G B D", "A:Db E G", "C:E G B", "D:Gb A E"] * 2 + ["B:D Gb A", "C:E G B", "G:B D Gb", "D:Gb A E"]
    s = Song(92, 12)
    if not fight:
        pads(s, c, .2)
        arp(s, c, [0, 2, 3, 4, 3, 2], 1 / 3, .1, "wood", 5, fall=6, wet=.6)
        bass(s, c, [(0, 0), (2.5, 0)], .28, long=1.2)
        s.save("ohsone_calm", .13)
        return
    beat(s, 12, [0, 1.5, 2.5], [1, 3], EIGHTH, 1.0, ("kick", "tom", "shaker"))
    bass(s, c, [(0, 0), (.75, 0), (1.5, 1), (2, 0), (2.75, 0), (3.5, 1)], .38)
    arp(s, c, [4, 3, 2, 3, 1, 2], 1 / 3, .1, "bell", 5, fall=8)
    tune(s, [("B", 0, 2), ("D", 1, 1), ("B", 0, 1), ("Db", 1, 2), ("A", 0, 2), ("B", 0, 1), ("G", 0, 1), ("E", 0, 2), ("Gb", 0, 3), (None, 0, 1)], .14, "string", 5, 16)
    tune(s, [("D", 1, 2), ("B", 0, 2), ("C", 1, 2), ("B", 0, 1), ("G", 0, 1), ("B", 0, 2), ("D", 1, 2), ("A", 0, 3), (None, 0, 1)], .14, "string", 5, 32)
    s.save("ohsone_fight", .16)


def akitsu(fight):
    c = ["D:G A D", "D:G A Bb", "Bb:D G A", "A:D Eb G"] * 2 + ["G:Bb D A", "Eb:G Bb D", "A:D Eb G", "D:G A D"] * 2
    s = Song(118, 16)
    pluck = [("D", 0, 1), ("Eb", 0, .5), ("D", 0, .5), ("Bb", -1, 1), ("A", -1, 1), ("G", -1, 1.5), ("A", -1, .5), ("D", 0, 2),
             ("G", 0, 1), ("A", 0, .5), ("G", 0, .5), ("Eb", 0, 1), ("D", 0, 1), ("A", -1, 1), ("Bb", -1, 1), ("A", -1, 2)]
    if not fight:
        pads(s, c, .15, 3, "string")
        for k in (0, 32):
            tune(s, pluck, .2, "wood", 5, k, fall=3.2, wet=.6, bend=0)
        for b in range(0, 16, 2):
            s.drum(b * 4, "taiko", .4)
        s.save("akitsu_calm", .13)
        return
    beat(s, 16, [0, .75, 1.5, 2, 3, 3.5], [1, 3], SIXTEENTH[::2] + [1.75, 3.75], .9, ("taiko", "clap", "shaker"))
    bass(s, c, [(0, 0), (.5, 0), (1.5, 0), (2, 0), (2.5, 0), (3.5, 1)], .36, tone="saw", long=.35)
    for k in (0, 16, 32, 48):
        tune(s, pluck, .17, "string", 5, k, fall=2.6, bend=.003)
    arp(s, c, [0, 1, 2, 3, 2, 1, 2, 3], .25, .06, "wood", 6, fall=12)
    s.save("akitsu_fight", .16)


def outer(fight):
    c = ["C:Eb G Bb", "Ab:C Eb G", "F:Ab C G", "G:C D G"] * 2 + ["Ab:C Eb Bb", "Bb:D F C", "C:Eb G D", "C:Eb G Bb"]
    s = Song(84, 12)
    if not fight:
        pads(s, c, .2, 3, "string")
        pads(s, c, .1, 5)
        arp(s, c, [3, None, None, None, 2, None, 4, None], .5, .1, "bell", 6, fall=1.5, wet=.8)
        s.save("outer_calm", .13)
        return
    beat(s, 12, [0, .5, 2, 2.75], [1, 3], SIXTEENTH, 1.0)
    bass(s, c, [(x, 0) for x in SIXTEENTH if x % 1 != .75], .3, tone="saw", long=.22)
    arp(s, c, [0, 3, 2, 4, 1, 3, 2, 5], .25, .07, "bell", 5, fall=7, wet=.6)
    tune(s, [("G", 0, 3), ("Ab", 0, 1), ("G", 0, 2), ("Eb", 0, 2), ("F", 0, 3), ("G", 0, 1), ("D", 0, 4)], .15, "string", 5, 16)
    tune(s, [("C", 1, 3), ("Bb", 0, 1), ("D", 1, 2), ("Bb", 0, 2), ("G", 0, 3), ("Eb", 0, 1), ("C", 0, 4)], .15, "string", 5, 32)
    s.save("outer_fight", .16)


def boss():
    c = ["C:Eb G C", "C:Eb Ab C", "F:Ab C F", "G:B D F"] * 2 + ["Ab:C Eb G", "Bb:D F Ab", "C:Eb G Bb", "G:B D F"] * 2
    s = Song(138, 16)
    beat(s, 16, [0, .5, 1.5, 2, 2.5, 3.25], [1, 3], SIXTEENTH)
    for b in range(3, 16, 4):
        for k, p in enumerate((2, 2.25, 2.5, 2.75, 3, 3.25, 3.5, 3.75)):
            s.drum(b * 4 + p, "tom", .3 + .03 * k)
    bass(s, c, [(x, 0) for x in SIXTEENTH if x not in (.25, 2.25)], .3, tone="saw", long=.22)
    pads(s, c, .1, 4, "string")
    arp(s, c, [0, 1, 2, 3, 2, 1, 2, 4], .25, .08, "square", 5, fall=9)
    a = [("G", 0, 1), ("C", 1, 1), ("Eb", 1, 1.5), ("D", 1, .5), ("C", 1, 2), ("Ab", 0, 2), ("F", 0, 1), ("Ab", 0, 1), ("C", 1, 1.5), ("Ab", 0, .5), ("B", 0, 2), ("G", 0, 2)]
    d = [("Eb", 1, 1.5), ("C", 1, .5), ("Ab", 0, 2), ("F", 1, 1.5), ("D", 1, .5), ("Bb", 0, 2), ("Eb", 1, 1), ("D", 1, 1), ("C", 1, 2), ("B", 0, 2), ("D", 1, 2)]
    for k, line in ((0, a), (16, a), (32, d), (48, d)):
        tune(s, line, .15, "saw", 5, k)
    s.save("boss", .17)


ALL = {"ship": ship, "boss": boss}
for f in (starfall, ohsone, akitsu, outer):
    ALL[f.__name__ + "_calm"] = (f, False)
    ALL[f.__name__ + "_fight"] = (f, True)


def run(name):
    f = ALL[name]
    f[0](f[1]) if isinstance(f, tuple) else f()


if __name__ == "__main__":
    with Pool(5) as pool:
        pool.map(run, sys.argv[1:] or list(ALL), chunksize=1)
