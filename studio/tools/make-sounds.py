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
# 박자를 맞춘 소리: 모험가마다 다른 '때리는 소리' 뒤에 누구나 같은 맑은 끝소리가 따른다
END = [bell(1568, .42, .34, 9), bell(2349, .4, .26, 10, at=.055)]
SOUNDS.update({
    # 챙! 방패가 칼을 튕겨 낸다
    "perfect_lisha": [noise(15000, 6000, .025, 1.7, 90, floor=3000), tone(190, 52, .17, 1.5, 20, glide=45), bell(1180, .5, .75, 8), bell(1772, .55, .5, 7), bell(2640, .6, .3, 6, at=.012), tone(700, 1500, .16, .22, 9, "tri", at=.04)] + END,
    # 철컥! 탄창이 물리고 슬레이트가 닫힌다
    "perfect_boden": [noise(9000, 3000, .02, 1.2, 80, floor=900), bell(640, .07, .6, 50), noise(7000, 1200, .05, 1.6, 55, at=.05, floor=400), tone(230, 80, .09, 1.4, 34, at=.05, glide=40), bell(1450, .12, .45, 32, at=.052)] + END,
    # 쾅, 짤랑: 도장을 찍고 동전이 쏟아진다
    "perfect_sirius": [tone(150, 42, .22, 1.8, 15, glide=35), noise(3500, 300, .1, 1.1, 30), bell(3250, .14, .4, 24, at=.045), bell(3900, .13, .36, 26, at=.08), bell(2950, .15, .36, 22, at=.12), bell(4300, .12, .3, 28, at=.155)] + END,
    # 촥! 덩굴이 채고 심장이 뛴다
    "perfect_bryn": [noise(2500, 9000, .045, 1.1, 14, floor=900, attack=.006), noise(13000, 2500, .04, 1.7, 65, at=.03, floor=1300), tone(110, 46, .2, 1.6, 14, at=.035, glide=26), tone(260, 820, .17, .5, 9, at=.06)] + END,
    # 스릉, 착! 검이 손에 붙는다
    "perfect_baekha": [noise(6000, 12000, .06, .9, 8, floor=3800, attack=.008), bell(3100, .1, .28, 22), noise(6000, 900, .05, 1.6, 55, at=.045, floor=300), tone(320, 95, .09, 1.4, 34, at=.045, glide=45), bell(2093, .5, .45, 8, at=.05)] + END,
    # 휙, 콱! 몸이 스쳐 지나가고 정령이 문다
    "perfect_rubelia": [noise(1500, 7000, .06, 1.1, 8, floor=500, attack=.01), tone(420, 1050, .1, .55, 14, "tri"), noise(5000, 700, .06, 1.5, 42, at=.05), tone(260, 68, .13, 1.5, 24, at=.05, glide=35), bell(1046, .4, .35, 10, at=.055)] + END,
    # 철컹, 파직! 톱니가 물리고 번개가 튄다
    "perfect_louis": [noise(7000, 900, .05, 1.5, 50, floor=350), bell(430, .16, .9, 24), tone(170, 50, .15, 1.5, 22, glide=36), bell(1240, .1, .4, 34, at=.018), tone(1900, 380, .15, .4, 15, "saw", at=.05, glide=20), noise(12000, 3500, .15, .8, 17, at=.05, floor=2000)] + END,
    # 톡, 팅! 시위가 박자에 맞아 울린다
    "perfect_robin": [noise(6000, 1500, .025, 1.3, 75, floor=500), tone(880, 560, .06, 1.2, 46, "tri", glide=40), tone(200, 85, .1, 1.1, 28, glide=30), tone(784, 780, .34, .5, 9, "tri", at=.01), tone(1175, 1170, .34, .4, 9, "tri", at=.045), noise(2500, 8000, .12, .5, 14, at=.02, floor=1200, attack=.02)] + END,
    # 치익, 땅! 김이 솟고 뚜껑이 울린다
    "perfect_florain": [noise(12000, 2500, .03, 1.4, 60, floor=900), tone(210, 80, .1, 1.3, 28, glide=34), noise(10000, 6000, .34, .75, 8, floor=2600, attack=.004), bell(1318, .6, .65, 6, at=.012), tone(430, 940, .06, .6, 30, at=.03)] + END,
    # 촤르륵, 탁! 덱이 한 번에 넘어가고 마지막 장이 탁자를 친다
    "perfect_cheshire": [noise(9000, 4000, .012, 1.0, 95, at=i * .013, floor=1800) for i in range(8)] + [noise(4200, 700, .03, 1.7, 70, at=.115, floor=300), tone(330, 110, .08, 1.2, 40, at=.115, glide=40), bell(1760, .4, .4, 9, at=.12), bell(2637, .3, .28, 12, at=.16)] + END,
    # 웅, 짱! 램프 속의 영혼들이 함께 운다
    "perfect_iskazena": [tone(233, 466, .16, 1.0, 9, "tri", glide=9), tone(277, 554, .16, .7, 9, "tri", glide=9), noise(7000, 900, .05, 1.5, 50, at=.05, floor=300), bell(932, .55, .55, 7, at=.05), bell(1397, .5, .35, 8, at=.07), tone(92, 60, .2, 1.2, 14, at=.05, glide=20)] + END,
    # 알맞은 때가 열렸다고 알리는 작은 소리
    "tick_cheshire": [noise(9000, 3500, .014, 1.0, 90, floor=1500), noise(9000, 3500, .014, .8, 90, at=.03, floor=1500)],
    "tick_iskazena": [tone(466, 440, .09, .8, 24, "tri"), bell(932, .1, .3, 30)],
    "tick_boden": [noise(9000, 4000, .015, 1.0, 90, floor=1500), tone(1900, 1500, .04, .7, 60)],
    "tick_louis": [bell(1500, .06, .8, 55), noise(8000, 3000, .012, .8, 90, floor=1500)],
    "tick_florain": [noise(4500, 10000, .12, .9, 10, floor=2600, attack=.02)],
    "tick_robin": [tone(360, 210, .09, 1.0, 30, "tri", glide=30), noise(3000, 900, .015, .5, 90)],
    "tick_bryn": [noise(2600, 7000, .07, .9, 26, floor=1200, attack=.02), tone(190, 120, .08, .8, 34, glide=30)],
    "tick_sirius": [bell(2600, .15, .6, 20), bell(3450, .11, .45, 26, at=.035)],
})
SOUNDS.update({
    # 맞기 직전: 칼날이 반짝이는 짧고 높은 소리
    "tick_baekha": [bell(1760, .18, .8, 16), noise(9000, 14000, .03, .5, 60, floor=5000)],
    "tick_lisha": [bell(2637, .16, .9, 18), noise(12000, 6000, .02, .7, 90, floor=3000)],
    "tick_rubelia": [bell(2093, .14, .8, 20), tone(1050, 1600, .08, .4, 20, "tri")],
    # 보스 대결 장면: 두 그림이 미끄러져 들어오고, 이름이 쾅 박힌다
    "versus_in": [noise(500, 7000, .32, 1.2, 3, floor=200, attack=.22), tone(90, 260, .3, .7, 3, "tri", attack=.2)],
    "versus": [tone(130, 34, .75, 1.9, 5, glide=26), noise(9000, 400, .16, 1.6, 22, floor=120), bell(392, 1.1, .7, 4, at=.01), bell(587, 1.0, .45, 4.5, at=.02), noise(1600, 200, .7, .7, 5, at=.03)],
    # 출항: 엔진이 데워지고, 떠오르고, 멀리 날아간다
    "launch_hum": [tone(38, 66, 2.6, 1.3, .35, "tri", attack=1.6), noise(240, 900, 2.6, .9, .3, floor=60, attack=1.8)],
    "launch_go": [noise(5000, 260, 2.4, 1.6, 1.5, floor=120, attack=.03), tone(210, 44, 2.2, 1.3, 1.7, glide=2.2), tone(520, 1900, .7, .3, 4, "saw", attack=.2, glide=5)],
})
SOUNDS.update({
    # 전투 구역 돌입: 두 판이 갈라지는 바람 소리와 낮은 북
    "dive": [noise(900, 9000, .3, 1.0, 6, floor=300, attack=.05), tone(150, 48, .5, 1.5, 8, glide=16), tone(520, 1040, .12, .3, 14, "tri", attack=.04, at=.03)],
    # 적 증원: 짧은 경보 두 번 뒤에 낮은 북
    "reinforce": [tone(415, 415, .13, .55, 6, "square"), tone(622, 622, .2, .6, 5, "square", at=.15), noise(2600, 500, .08, .5, 26, floor=300), tone(120, 44, .4, 1.4, 10, at=.15, glide=20)],
    # 전투 종료: 마지막 울림 뒤에 화음이 차례로 열린다
    "cleared": [tone(110, 55, .6, 1.0, 5, glide=10), bell(523, 1.0, .5, 4, at=.04), bell(784, 1.0, .5, 4, at=.12), bell(1047, 1.1, .5, 3.6, at=.2), bell(1319, 1.3, .55, 3.2, at=.3)],
    # 매혹: 낮게 감기는 숨과 두 음의 유리종
    "charm": [noise(700, 2600, .4, .5, 5, floor=300, attack=.12), bell(698, .55, .5, 6), bell(880, .6, .45, 5, at=.12), tone(349, 440, .45, .25, 5, "tri", attack=.08)],
    # 정령이 붙들 때: 불, 바람, 물의 세 음이 겹친다
    "spirit": [bell(1047, .4, .5, 9), bell(1319, .4, .45, 9, at=.05), bell(1568, .45, .4, 8, at=.1), noise(1500, 6000, .22, .5, 9, floor=700, attack=.04)],
    # 매운맛의 절정: 기름에 지글거리는 소리
    "sizzle": [noise(11000, 5000, .4, 1.1, 6, floor=2500), noise(3000, 900, .1, .9, 30), tone(220, 120, .12, .5, 22, "tri")],
    # 공명: 두 음이 차례로 울리고 하나로 겹친다
    "resonate": [bell(587, 1.0, .5, 4), bell(880, 1.0, .5, 4, at=.14), bell(1175, 1.2, .55, 3.2, at=.28), tone(147, 294, .5, .5, 4, "tri", attack=.1)],
    # 각성: 깊은 북과 별빛처럼 올라가는 종
    "awaken": [tone(98, 40, .8, 1.5, 4.5, glide=18), noise(400, 9000, .6, .8, 3.5, floor=200, attack=.3), bell(523, 1.4, .45, 3, at=.2), bell(784, 1.4, .45, 3, at=.32), bell(1047, 1.5, .45, 2.6, at=.44), bell(1568, 1.6, .4, 2.4, at=.56)],
    # 정점: 불꽃이 확 붙는다
    "blaze": [noise(900, 7000, .35, 1.1, 6, floor=250, attack=.05), tone(196, 392, .25, .6, 7, "tri", attack=.03), bell(1175, .5, .4, 7, at=.08)],
    # 새 지역 도착: 별빛이 쏟아지다 잦아들고 종이 한 번 울린다
    "arrive": [noise(6000, 400, 1.0, 1.0, 2.6, floor=150, attack=.12), tone(62, 46, 2.2, 1.2, 1.3, "tri", attack=.3), bell(392, 1.9, .5, 2.2, at=.32), bell(587, 1.8, .35, 2.4, at=.36)],
})
SOUNDS.update({
    # 커피 내리기: 주전자의 김, 졸졸 떨어지는 물방울, 부푸는 원두, 마지막 잔 놓는 소리
    "brew": [noise(3000, 5200, 3.1, .34, .15, floor=900, attack=.5)] + [tone(620 + 90 * (i * 7 % 5) + i * 9, 900 + 70 * (i * 3 % 4) + i * 12, .07, .5, 26, "sine", at=.62 + i * .105 + .02 * (i * 5 % 3)) for i in range(21)] + [noise(700, 420, 2.2, .5, .3, floor=120, attack=.4, at=.5), bell(1244, .4, .4, 12, at=2.95), tone(240, 150, .06, .8, 40, "tri", at=2.94)],
})
# 무기를 휘두르는 바람 소리. 맞지 않아도 난다. 가장 큰 때가 0.03~0.05초라 칼날이 지나는 때와 맞는다
def whoosh(low, high, long, floor, rise=.035, fall=14):
    return [noise(low, high, rise + .02, .8, 2, floor=floor, attack=rise), noise(high, low, long, .85, fall, at=rise, floor=floor, attack=.004)]


SOUNDS.update({
    "swing_blade": whoosh(1800, 8200, .13, 900) + [bell(3150, .1, .05, 30, at=.03)],
    "swing_blade2": whoosh(1400, 6600, .14, 700) + [bell(2700, .1, .05, 30, at=.03)],
    "swing_big": whoosh(420, 3000, .26, 150, .05, 10) + [tone(140, 62, .2, .5, 12, attack=.03)],
    "swing_axe": whoosh(650, 3900, .18, 260, .04, 13),
    "swing_twin": whoosh(2200, 9000, .09, 1100, .025, 20) + [(at + .055, v) for at, v in whoosh(1800, 7600, .1, 900, .02, 20)],
    "swing_fist": whoosh(500, 2600, .09, 180, .025, 24) + [tone(190, 110, .07, .35, 30, attack=.02)],
    "swing_fist_big": whoosh(380, 2300, .17, 120, .035, 15) + [tone(150, 58, .16, .7, 16, attack=.02)],
    "swing_chain": whoosh(1100, 5200, .16, 500, .035, 14) + [bell(2050 + 330 * (i * 2 % 3), .07, .1, 45, at=.012 + i * .026) for i in range(5)],
    "swing_chain_big": whoosh(600, 3800, .24, 240, .045, 11) + [bell(1700 + 290 * (i * 2 % 3), .08, .13, 38, at=.012 + i * .03) for i in range(7)],
})
# 한자 도장: 손바닥으로 치는 짝, 가슴에 오는 쿵, 나무 도장의 딱, 큰북의 여운
SOUNDS.update({
    "stamp": [noise(9500, 1400, .07, 1.5, 42, floor=500, rng=random.Random(9)), tone(260, 46, .34, 1.9, 10, glide=34), tone(760, 300, .05, 1.0, 55, "tri", glide=60), noise(1300, 220, .2, 1.3, 15, at=.008, rng=random.Random(10)), tone(74, 52, .75, .8, 4.6, attack=.01, at=.02), noise(420, 120, .4, .5, 7, at=.03, rng=random.Random(11))],
})
# 크기를 정할 기준: 박자 소리는 예전보다 조금 크게, 알림은 작게
BOOST = {"swing_big": .46, "swing_fist_big": .46, "swing_chain_big": .46, "swing_": .38, "perfect_": 1.2, "tick_lisha": .62, "tick_rubelia": .62, "tick_baekha": .62, "tick_": .42}

# 예전 소리의 크기: [모양, 길이]
OLD = {"stamp": ("noise_sine", .5), **{name: ("sine", .1) for name in SOUNDS if name.startswith("swing_")}, "brew": ("sine", .12), "charm": ("sine", .12), "spirit": ("sine", .12), "sizzle": ("noise", .08), "resonate": ("sine", .25), "awaken": ("sine", .4), "blaze": ("sine", .2), "reinforce": ("sine", .14), "slash": ("square", .06), "heavy": ("square", .10), "kill": ("noise", .15), "block": ("tri", .08), "hurt": ("saw", .15), "shock": ("noise_sine", .5),
    "throw": ("sine", .12), "catch": ("sine", .12), "fail": ("square", .08), "effect": ("tri", .05), "perfect": ("sine", .18), "shot_hit": ("square", .03),
    "gun": ("noise", .04), "bow": ("tri", .07), "zap": ("saw", .12), "swish": ("sine", .1), "versus_in": ("sine", .2), "versus": ("noise_sine", .5), "launch_hum": ("sine", .3), "launch_go": ("noise_sine", .5), "bell": ("sine", .25), "reward": ("sine", .25), "break": ("noise", .2), "dive": ("noise_sine", .3), "cleared": ("sine", .35), "arrive": ("noise_sine", .4)}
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
        boost = next((v for k, v in BOOST.items() if name.startswith(k)), 1.0)
        want = old_level(*OLD.get(name, ("sine", .18 if name.startswith("perfect_") else .06))) * boost
        gain = want / loudest(mix + [0.0] * int(.05 * RATE))
        gain = min(gain, 1.35 / max(map(abs, mix)))
        data = [math.tanh(v * gain * 1.05) for v in mix]
        with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(array.array("h", [int(v * 32000) for v in data]).tobytes())
        print("%-16s %.2f초  크기 %.3f (예전 %.3f)  최대 %.2f" % (name, size / RATE, loudest(data + [0.0] * int(.05 * RATE)), want, max(map(abs, data))))
