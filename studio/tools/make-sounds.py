"""효과음을 만든다. 표준 라이브러리만 쓴다(음원 파일을 쓰지 않으므로 권리 문제가 없다).
실행: python studio/tools/make-sounds.py   결과: game/assets/sounds/*.wav
공격 예고(cue, warn, ring)는 뜻이 있는 소리라 만들지 않는다. 게임이 지금의 소리를 그대로 쓴다.
크기는 예전 소리(balance.gd의 SOUNDS)의 가장 큰 50밀리초에 맞추고, 여러 겹으로 채운다."""
import array, math, os, random, wave

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "sounds")
TAU = 2 * math.pi


def tone(f0, f1, long, vol, fall, shape="sine", at=0.0, attack=.002, glide=0.0):
    """glide가 크면 처음에 빨리 떨어진다"""
    out, ph = [], 0.0
    for i in range(int(long * RATE)):
        t = i / RATE
        k = 1 - math.exp(-t * glide) if glide else t / long
        ph += (f0 + (f1 - f0) * k) / RATE
        p = ph % 1.0
        v = {"sine": math.sin(TAU * p), "tri": 4 * abs(p - .5) - 1, "square": math.tanh(4 * math.sin(TAU * p)) * .7, "saw": 2 * p - 1}[shape]
        out.append(v * vol * min(1, t / attack) * math.exp(-t * fall) * min(1, (long - t) * 120))
    return at, out


def noise(c0, c1, long, vol, fall, at=0.0, attack=.001, floor=0.0, rng=random.Random(3)):
    """낮은 소리만 남기는 문턱이 c0에서 c1로 움직인다. floor 아래는 깎는다"""
    out, a, b, d = [], 0.0, 0.0, 0.0
    for i in range(int(long * RATE)):
        t = i / RATE
        cut = c0 * (c1 / c0) ** (t / long)
        k = 1 - math.exp(-TAU * cut / RATE)
        a += (rng.uniform(-1, 1) - a) * k
        b += (a - b) * k
        if floor:
            d += (b - d) * (1 - math.exp(-TAU * floor / RATE))
        out.append((b - d) * vol * min(1, t / attack) * math.exp(-t * fall) * min(1, (long - t) * 120))
    return at, out


def bell(freq, long, vol, fall, at=0.0):
    """쇠가 울리는 소리: 정수배가 아닌 배음"""
    n = int(long * RATE)
    out = [0.0] * n
    for ratio, part, quick in ((1, 1, 1), (2.76, .5, 1.7), (5.4, .28, 2.6), (8.93, .14, 4)):
        for i in range(n):
            t = i / RATE
            out[i] += math.sin(TAU * freq * ratio * t) * part * vol * math.exp(-t * fall * quick) * min(1, t * 1500) * min(1, (long - t) * 120)
    return at, out


SOUNDS = {
    # 베기: 칼바람 → 살짝 묵직한 맞음 → 짧은 쇳소리
    "slash": [noise(9000, 1800, .11, 1.0, 26, floor=900), tone(210, 90, .09, .8, 34, "tri", glide=40), bell(2300, .09, .12, 40)],
    "heavy": [noise(5000, 500, .17, 1.0, 20), tone(170, 48, .2, 1.3, 16, glide=30), noise(900, 200, .12, .9, 24, at=.012), bell(1300, .16, .12, 22)],
    "kill": [noise(7000, 300, .3, 1.0, 12), tone(260, 45, .26, .9, 12, "tri", glide=18), noise(3000, 1500, .05, .8, 50, at=.05), noise(2500, 900, .05, .6, 50, at=.1)],
    "block": [bell(1180, .3, .7, 14), noise(8000, 2500, .04, .8, 70, floor=1200), tone(320, 180, .07, .6, 40, "tri")],
    "hurt": [tone(190, 70, .2, 1.0, 14, "saw", glide=20), noise(1600, 300, .16, 1.1, 18), tone(95, 55, .2, .8, 12)],
    "shock": [tone(120, 30, .7, 1.5, 5.5, glide=14), noise(4000, 120, .65, 1.2, 6), noise(9000, 3000, .06, .6, 50), noise(500, 90, .6, .9, 5, at=.05)],
    "throw": [noise(1500, 5200, .17, 1.0, 10, floor=500, attack=.03), tone(420, 240, .15, .35, 14, "tri")],
    "catch": [tone(330, 660, .1, .7, 20, "tri"), bell(1560, .16, .3, 22, at=.03), noise(3000, 900, .05, .5, 60)],
    "fail": [tone(120, 92, .11, .9, 18, "square"), noise(700, 300, .06, .5, 40)],
    "effect": [tone(740, 930, .09, .7, 30, "tri"), tone(1480, 1860, .07, .3, 40)],
    "perfect": [bell(1568, .42, .7, 9), bell(2349, .4, .5, 10, at=.055), noise(10000, 5000, .05, .4, 60, floor=3000)],
    "shot_hit": [noise(6000, 1200, .05, 1.0, 60), tone(420, 170, .05, .8, 50, "tri")],
    "gun": [noise(11000, 700, .13, 1.3, 30), tone(240, 60, .1, 1.1, 34, glide=50), noise(1500, 400, .16, .4, 16, at=.02)],
    "bow": [tone(330, 130, .12, .8, 26, "tri", glide=45), noise(2500, 7000, .12, .7, 20, floor=900, attack=.01), tone(660, 640, .05, .3, 60)],
    "zap": [tone(1500, 260, .16, .5, 14, "saw", glide=20), noise(9000, 2500, .16, .9, 16, floor=1500), tone(2900, 700, .06, .4, 40, "square"), noise(9000, 5000, .03, .8, 80, at=.07, floor=2000)],
    "swish": [noise(900, 4200, .08, .8, 4, floor=350, attack=.05), noise(4200, 700, .13, .8, 18, at=.075, floor=350, attack=.004)],
    "bell": [bell(988, .7, .8, 5), bell(1482, .5, .25, 7, at=.01)],
    "reward": [bell(784, .45, .6, 7), bell(988, .45, .6, 7, at=.08), bell(1175, .6, .7, 6, at=.16), bell(1568, .7, .5, 5, at=.25)],
    "break": [noise(7000, 800, .28, 1.0, 13), bell(1700, .12, .3, 30, at=.02), bell(2250, .12, .25, 32, at=.06), bell(1350, .14, .25, 28, at=.11), tone(140, 60, .14, .8, 22)],
}
# 예전 소리의 크기: [모양, 길이]
OLD = {"slash": ("square", .06), "heavy": ("square", .10), "kill": ("noise", .15), "block": ("tri", .08), "hurt": ("saw", .15), "shock": ("noise_sine", .5),
    "throw": ("sine", .12), "catch": ("sine", .12), "fail": ("square", .08), "effect": ("tri", .05), "perfect": ("sine", .18), "shot_hit": ("square", .03),
    "gun": ("noise", .04), "bow": ("tri", .07), "zap": ("saw", .12), "swish": ("sine", .1), "bell": ("sine", .25), "reward": ("sine", .25), "break": ("noise", .2)}
LEVEL = {"square": .5, "noise": .404, "tri": .577, "saw": .577, "sine": .707, "noise_sine": .483}


def loudest(data):
    """가장 큰 50밀리초의 크기"""
    w = int(.05 * RATE)
    return max(math.sqrt(sum(v * v for v in data[i:i + w]) / w) for i in range(0, max(len(data) - w // 2, 1), w // 4))


def old_level(shape, long):
    n = int(long * RATE)
    return loudest([LEVEL[shape] * (1 - i / n) for i in range(n)] + [0.0] * RATE) * 30000 / 32768


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, layers in SOUNDS.items():
        size = max(int(at * RATE) + len(v) for at, v in layers)
        mix = [0.0] * size
        for at, v in layers:
            for i, x in enumerate(v):
                mix[int(at * RATE) + i] += x
        want = old_level(*OLD[name])
        gain = want / loudest(mix + [0.0] * int(.05 * RATE))
        gain = min(gain, 1.35 / max(map(abs, mix)))
        data = [math.tanh(v * gain * 1.05) for v in mix]
        with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(array.array("h", [int(v * 32000) for v in data]).tobytes())
        print("%-9s %.2f초  크기 %.3f (예전 %.3f)  최대 %.2f" % (name, size / RATE, loudest(data + [0.0] * int(.05 * RATE)), want, max(map(abs, data))))
