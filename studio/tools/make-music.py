"""임시 배경 음악을 만든다. 표준 라이브러리만 쓴다(음원 파일을 쓰지 않으므로 권리 문제가 없다).
실행: python studio/tools/make-music.py [곡 …]   결과: game/assets/music/*.wav
곡마다 길이가 딱 맞게 되풀이된다. 지역 곡(지역, 지역_2, 지역_3)은 평소(_calm)와 전투(_fight)를 겹쳐 틀 수 있게 빠르기와 길이가 같다."""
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
    "fiddle": table([(k, 1 / k ** 1.1 * (1.5 if k in (3, 4) else 1)) for k in range(1, 12)]),
    "flute": table([(1, 1), (2, .22), (3, .1)]),
    "pluck": table([(k, 1 / k * abs(math.sin(k * math.pi * .22))) for k in range(1, 13)]),
    "choir": table([(1, 1), (2, .7), (3, .25), (4, .4), (5, .3), (6, .08)]),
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
        long, k, low = {"snare": (.2, 20, .55), "hat": (.05, 70, 0.0), "shaker": (.09, 34, .1), "clap": (.16, 24, .4), "crash": (1.1, 4.5, .05)}[kind]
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


# --- 지역 곡 ---
# 지역마다 빠르기, 화음, 악기가 다른 곡을 여러 개 두고 구역마다 바꿔 튼다.
# 한 곡은 24마디: 가(8) 나(8) 다(8). 다의 앞 네 마디는 북을 덜어 숨을 고르고, 뒤 네 마디에서 다시 몰아친다

def lead(s, chords, motifs, vol, tone, octave=5, first=0, fall=1.4, wet=.35, double=None):
    """motifs의 하나는 화음 하나(네 박)의 가락: [(화음의 몇째 음, 박)]. 음이 None이면 쉼. 화음 음만 쓰므로 어긋나지 않는다"""
    for i, c in enumerate(chords):
        root, rest = chord(c)
        tones, at_ = [root] + rest, (first + i) * 4.0
        for k, long in motifs[i % len(motifs)]:
            if k is not None:
                n = tones[k % len(tones)]
                o = octave + k // len(tones) + (1 if NOTE[n] < NOTE[root] else 0) - (1 if NOTE[root] > 6 else 0)
                s.note(at_, long * .96, hz(n, o), tone, vol, attack=.012, fall=fall, wet=wet, bend=.003)
                if double:
                    s.note(at_, long * .96, hz(n, o - 1) * 1.003, double, vol * .6, attack=.012, fall=fall, wet=wet)
            at_ += long


def power(s, chords, steps, vol, first=0, tone="saw", long=.42, octave=3):
    """근음과 5도를 겹친 두꺼운 화음을 박자에 맞춰 끊어 친다"""
    for i, c in enumerate(chords):
        root, rest = chord(c)
        f = hz(root, octave - (1 if NOTE[root] > 6 else 0))
        for p in steps:
            for m, v in ((1, 1), (1.498, .8), (2.004, .7)):
                s.note((first + i) * 4 + p, long, f * m, tone, vol * v, attack=.005, fall=3.5, wet=.12)


def drums(s, first, bars, kit, kick, snare, hat, vol=1.0, fill=True):
    """kit: (낮은북, 맞받는 북, 잔북). 네 마디마다 마지막 두 박을 몰아친다"""
    for b in range(bars):
        at_ = (first + b) * 4
        last = fill and b % 4 == 3
        for p in kick:
            s.drum(at_ + p, kit[0], .95 * vol)
        for p in snare:
            if not last or p < 2:
                s.drum(at_ + p, kit[1], .62 * vol)
        for i, p in enumerate(hat):
            s.drum(at_ + p, kit[2], (.24 if i % 2 == 0 else .15) * vol)
        if last:
            for k in range(8):
                s.drum(at_ + 2 + k * .25, "tom" if k % 3 else kit[1], (.32 + .05 * k) * vol)
        if b % 8 == 0:
            s.drum(at_, "crash", .5 * vol)


# 북을 치는 자리
DRIVE = ([0, 1, 2, 3], [1, 3], SIXTEENTH)
BREAK = ([0, .75, 1.5, 2.5], [1, 3], EIGHTH + [1.75, 3.75])
GALLOP = ([0, .5, .75, 1, 1.5, 1.75, 2, 2.5, 2.75, 3, 3.5, 3.75], [1, 3], EIGHTH)
ROLL = ([0, .75, 1.5, 2, 2.75, 3.5], [1, 2.25, 3], SIXTEENTH)
HALF = ([0, 1.5], [2], EIGHTH)
JIG = ([0, 1.5, 2, 3.5], [1, 3], [i / 3 for i in range(12)])

# 가락의 틀(한 마디씩)
M1 = [[(4, 1), (3, .5), (4, .5), (5, 1), (3, 1)], [(4, 1.5), (3, .5), (2, 1), (1, 1)], [(3, .5), (4, .5), (5, 1), (6, 1), (4, 1)], [(5, 1.5), (4, .5), (3, 2)]]
M2 = [[(3, .75), (3, .75), (4, .5), (5, 1), (4, 1)], [(3, .75), (3, .75), (2, .5), (1, 2)], [(4, .75), (4, .75), (5, .5), (7, 1), (5, 1)], [(6, 1), (5, 1), (4, 2)]]
M3 = [[(1, .5), (2, .5), (3, .5), (4, .5), (5, 2)], [(4, .5), (3, .5), (4, .5), (2, .5), (3, 2)], [(1, .5), (2, .5), (4, .5), (5, .5), (6, 2)], [(7, 1), (5, .5), (6, .5), (4, 2)]]
M4 = [[(5, 2), (4, 1), (3, 1)], [(4, 3), (None, 1)], [(6, 2), (5, 1), (4, 1)], [(5, 3), (3, 1)]]
M5 = [[(4, .25), (4, .25), (5, .5), (4, .5), (3, .5), (4, 1), (None, 1)], [(3, .25), (3, .25), (4, .5), (3, .5), (2, .5), (3, 1), (None, 1)],
      [(5, .25), (5, .25), (6, .5), (5, .5), (4, .5), (5, 1), (6, 1)], [(7, .5), (6, .5), (5, .5), (4, .5), (3, 2)]]
M6 = [[(3, 1 / 3), (4, 1 / 3), (5, 1 / 3), (6, 1), (5, 2 / 3), (4, 1 / 3), (3, 1)], [(4, 1 / 3), (3, 1 / 3), (4, 1 / 3), (2, 1), (3, 2 / 3), (2, 1 / 3), (1, 1)],
      [(3, 1 / 3), (4, 1 / 3), (5, 1 / 3), (7, 1), (6, 2 / 3), (5, 1 / 3), (4, 1)], [(5, 2 / 3), (4, 1 / 3), (3, 2 / 3), (4, 1 / 3), (3, 2)]]

A8 = ["A:C E G", "F:A C E", "C:E G B", "G:B D G"] * 2
# 곡마다: 빠르기, 가·나·다의 화음, 북, 낮은음 자리, 가락 세 개
SONGS = {
    # 스타폴 시티: 전자 악기. 네온 거리를 달린다
    "starfall": [
        (134, A8, ["D:F A C", "F:A C E", "A:C E G", "E:Ab B D"] * 2, ["F:A C E", "G:B D F", "A:C E G", "A:C E G"] * 2, (DRIVE, DRIVE), (M1, M3, M2)),
        (146, ["E:G B E", "C:E G B", "D:Gb A D", "B:D Gb A"] * 2, ["C:E G B", "D:Gb A D", "E:G B E", "G:B D G"] * 2, ["A:C E A", "C:E G B", "B:Eb Gb A", "E:G B E"] * 2, (BREAK, DRIVE), (M5, M1, M3)),
        (124, ["D:F A D", "Bb:D F A", "G:Bb D F", "A:Db E G"] * 2, ["Bb:D F A", "C:E G C", "D:F A D", "F:A C F"] * 2, ["G:Bb D G", "A:Db E G", "Bb:D F A", "A:Db E G"] * 2, (ROLL, BREAK), (M2, M5, M4)),
    ],
    # 오숀: 현악기와 피리. 셋으로 쪼개지는 뱃노래의 박자
    "ohsone": [
        (120, ["E:G B E", "D:Gb A D", "C:E G C", "D:Gb A D"] * 2, ["G:B D G", "D:Gb A D", "A:C E A", "E:G B E"] * 2, ["C:E G C", "D:Gb A D", "E:G B E", "E:G B E"] * 2, (JIG, JIG), (M6, M4, M6)),
        (132, ["B:D Gb B", "G:B D G", "A:Db E A", "Gb:A Db Gb"] * 2, ["D:Gb A D", "A:Db E A", "E:G B E", "B:D Gb B"] * 2, ["G:B D G", "A:Db E A", "B:D Gb B", "B:D Gb B"] * 2, (GALLOP, JIG), (M1, M6, M3)),
        (112, ["A:C E A", "G:B D G", "F:A C F", "E:Ab B E"] * 2, ["F:A C F", "C:E G C", "G:B D G", "D:F A D"] * 2, ["D:F A D", "F:A C F", "E:Ab B D", "A:C E A"] * 2, (JIG, GALLOP), (M4, M6, M2)),
    ],
    # 무툴루스: 피리와 나무 울림, 낮은 현. 깊은 숲을 달리는 사냥
    "mutulus": [
        (128, ["D:F A C", "C:E G C", "Bb:D F A", "A:C E G"] * 2, ["G:Bb D G", "D:F A D", "Bb:D F A", "C:E G C"] * 2, ["F:A C F", "C:E G C", "G:Bb D G", "D:F A D"] * 2, (ROLL, GALLOP), (M3, M6, M1)),
        (142, ["E:G B D", "A:C E A", "C:E G B", "D:Gb A D"] * 2, ["C:E G C", "G:B D G", "A:C E A", "B:D Gb A"] * 2, ["A:C E G", "E:G B E", "D:Gb A D", "E:G B E"] * 2, (GALLOP, BREAK), (M5, M4, M3)),
    ],
    # 아키츠: 뜯는 현과 큰북. 반음이 섞인 다섯 음
    "akitsu": [
        (138, ["D:G A D", "D:Eb G Bb", "G:Bb D G", "A:D Eb A"] * 2, ["Eb:G Bb D", "D:G A D", "Bb:D Eb G", "A:D Eb G"] * 2, ["G:Bb D G", "Eb:G Bb D", "A:D Eb A", "D:G A D"] * 2, (ROLL, GALLOP), (M5, M3, M5)),
        (152, ["E:F A B", "E:A B E", "A:B E F", "B:E F A"] * 2, ["F:A B E", "E:A B E", "A:B E A", "E:F A B"] * 2, ["A:B E F", "F:A B E", "B:E F A", "E:A B E"] * 2, (GALLOP, ROLL), (M2, M5, M1)),
        (126, ["G:Ab C D", "G:C D G", "C:D G Ab", "D:G Ab C"] * 2, ["Ab:C D G", "G:C D G", "Eb:G Ab C", "D:G Ab C"] * 2, ["C:D G Ab", "Ab:C D G", "D:G Ab C", "G:C D G"] * 2, (HALF, ROLL), (M3, M2, M5)),
    ],
    # 외우주: 합창과 종, 낮은 현. 넓고 무겁다
    "outer": [
        (128, ["C:Eb G C", "Ab:C Eb G", "F:Ab C F", "G:B D G"] * 2, ["Ab:C Eb Ab", "Bb:D F Bb", "C:Eb G C", "Eb:G Bb Eb"] * 2, ["F:Ab C F", "Ab:C Eb G", "G:B D F", "C:Eb G C"] * 2, (BREAK, GALLOP), (M4, M3, M1)),
        (140, ["Gb:A Db Gb", "D:Gb A D", "E:Ab B E", "Db:F Ab B"] * 2, ["A:Db E A", "E:Ab B E", "B:D Gb B", "Gb:A Db Gb"] * 2, ["D:Gb A D", "E:Ab B E", "Db:F Ab B", "Gb:A Db Gb"] * 2, (GALLOP, DRIVE), (M2, M4, M3)),
    ],
}
# 지역의 악기: 가락, 가락을 받치는 소리, 끊어 치는 화음, 낮은음, 잘게 구르는 소리, 평소의 화음, 평소의 가락, 북
BANDS = {
    "starfall": ("saw", "square", "saw", "saw", "square", "pad", "square", ("kick", "snare", "hat")),
    "ohsone": ("fiddle", "flute", "string", "bass", "wood", "string", "flute", ("taiko", "clap", "shaker")),
    "mutulus": ("flute", "fiddle", "string", "bass", "wood", "choir", "flute", ("tom", "clap", "shaker")),
    "akitsu": ("pluck", "fiddle", "pluck", "saw", "wood", "flute", "pluck", ("taiko", "clap", "shaker")),
    "outer": ("choir", "string", "string", "saw", "bell", "choir", "bell", ("taiko", "snare", "hat")),
}


def title(name, number):
    """첫 곡은 번호 없이 지역 이름만 쓴다"""
    return name if number == 0 else "%s_%d" % (name, number + 1)


def region(name, number, fight):
    bpm, a, b, d, beats, tunes_ = SONGS[name][number]
    top, under, chug, low, roll, bed, calm_top, kit = BANDS[name]
    c = a + b + d
    s = Song(bpm, 24)
    third = 1 / 3 if JIG in beats else .25
    if not fight:
        pads(s, c, .17, 4 if name != "outer" else 3, bed)
        bass(s, c, [(0, 0), (2.5, 0)], .28, long=1.3)
        arp(s, c, [0, None, 2, None, 3, None, 1, 4], .5, .1, calm_top, 5, fall=3.5, wet=.6)
        lead(s, b, M4, .09, calm_top, 5, 8, fall=1.0, wet=.7)
        drums(s, 0, 24, kit, [0], [], [1.5, 3.5], .35, False)
        s.save(title(name, number) + "_calm", .125)
        return
    drums(s, 0, 8, kit, *beats[0])
    drums(s, 8, 8, kit, *beats[1])
    drums(s, 16, 4, kit, *HALF, .85)
    drums(s, 20, 4, kit, *beats[1], 1.08)
    steps = [i * third for i in range(round(4 / third))]
    bass(s, c, [(p, 1 if i % 8 == 6 else 0) for i, p in enumerate(steps) if third < .3 or i % 3 != 1], .4, tone=low, long=third * .92)
    power(s, a, [0, 1.5, 3], .1, 0, chug)
    power(s, b, [0, .75, 1.5, 2.5, 3.25], .1, 8, chug)
    power(s, d, [0, 1, 2, 3], .1, 16, chug, .5)
    arp(s, c, [0, 2, 3, 4, 3, 2] if third > .3 else [0, 2, 3, 4, 2, 3, 4, 5], third, .055, roll, 5, fall=10, wet=.3)
    lead(s, a, tunes_[0], .15, top, 5, 0, double=under)
    lead(s, b, tunes_[1], .16, top, 5, 8, double=under)
    lead(s, d, tunes_[2], .16, top, 5, 16, double=under)
    s.save(title(name, number) + "_fight", .21)


# 지역 보스: 지역의 악기를 그대로 쓰되 더 빠르고 화음이 어둡다
BOSSES = {
    "starfall": (156, ["A:C E A", "A:C Eb Gb", "F:A C F", "E:Ab B D"] * 2, ["D:F A D", "F:Ab B D", "A:C E A", "E:Ab B D"] * 2, ["F:A C F", "G:B D F", "Ab:B D F", "A:C E A"] * 2, (DRIVE, GALLOP), (M5, M3, M2)),
    "ohsone": (144, ["E:G B E", "F:A C E", "E:G Bb Db", "B:Eb Gb A"] * 2, ["C:E G C", "B:Eb Gb A", "E:G B E", "G:Bb Db E"] * 2, ["A:C E A", "F:A C E", "B:Eb Gb A", "E:G B E"] * 2, (GALLOP, ROLL), (M2, M1, M3)),
    "mutulus": (150, ["D:F A D", "D:F Ab B", "Bb:D F Bb", "A:Db E G"] * 2, ["G:Bb D G", "Eb:G Bb D", "D:F A D", "A:Db E G"] * 2, ["Bb:D F A", "C:E G Bb", "Db:E G Bb", "D:F A D"] * 2, (ROLL, GALLOP), (M1, M5, M2)),
    "akitsu": (164, ["D:Eb G A", "D:G A D", "Bb:D Eb G", "A:Bb D Eb"] * 2, ["G:Bb D Eb", "Eb:G A D", "A:D Eb G", "D:Eb G A"] * 2, ["Bb:D Eb A", "A:Bb D G", "Eb:G A D", "D:G A D"] * 2, (GALLOP, ROLL), (M5, M2, M3)),
    "outer": (150, ["C:Eb G C", "C:Eb Ab C", "F:Ab C F", "G:B D F"] * 2, ["Ab:C Eb Ab", "Bb:D F Ab", "C:Eb Gb A", "G:B D F"] * 2, ["Db:F Ab Db", "C:Eb G C", "B:D F Ab", "G:B D F"] * 2, (ROLL, GALLOP), (M3, M4, M1)),
}


def boss(name):
    bpm, a, b, d, beats, tunes_ = BOSSES[name]
    top, under, chug, low, roll, _bed, _calm, kit = BANDS[name]
    c = a + b + d
    s = Song(bpm, 24)
    drums(s, 0, 8, kit, *beats[0])
    drums(s, 8, 8, kit, *beats[1])
    drums(s, 16, 4, kit, *HALF)
    drums(s, 20, 4, kit, *beats[0], 1.1)
    bass(s, c, [(x, 1 if i % 8 == 7 else 0) for i, x in enumerate(SIXTEENTH)], .42, tone=low, long=.22)
    pads(s, c, .08, 4, "choir")
    power(s, c, [0, .75, 1.5, 2, 2.75, 3.5], .11, 0, chug)
    arp(s, c, [0, 1, 2, 3, 2, 1, 2, 4], .25, .06, roll, 5, fall=9)
    for k, (part, motif) in enumerate(((a, tunes_[0]), (b, tunes_[1]), (d, tunes_[2]))):
        lead(s, part, motif, .17, top, 5, k * 8, double=under)
    s.save("boss" if name == "starfall" else "boss_" + name, .22)


ALL = {"ship": (ship,)}
for place, songs in SONGS.items():
    ALL["boss" if place == "starfall" else "boss_" + place] = (boss, place)
    for i in range(len(songs)):
        ALL[title(place, i) + "_calm"] = (region, place, i, False)
        ALL[title(place, i) + "_fight"] = (region, place, i, True)


def run(name):
    ALL[name][0](*ALL[name][1:])


if __name__ == "__main__":
    with Pool(9) as pool:
        pool.map(run, sys.argv[1:] or list(ALL), chunksize=1)
