"""기술 아이콘과 유물 계열 표시의 밑그림(SVG)을 만든다. 외부 그림을 쓰지 않고 모두 여기서 도형으로 그린다.
순서: python studio/tools/make-icons.py → studio/art/icons/이름.svg (이름은 '모험가_칸', 공용, 'line_계열')
      Godot으로 game/tools/bake_icons.gd → game/assets/icons/이름.png (둥근 도트 그림)
새 아이콘은 ICONS에 한 줄 더한다. 좌표는 128×128. 32칸으로 줄여 찍으므로 선은 7 이상, 색은 서너 가지로 그린다."""
import math
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "icons")
# 모험가의 색: (바탕 위, 바탕 아래, 강조)
COLORS = {
    "lisha": ("#b8324a", "#3a1030", "#ffd27a"), "boden": ("#d9803a", "#40200f", "#ffe08a"), "sirius": ("#8d97b8", "#22263c", "#ffc23c"),
    "bryn": ("#7b3fa8", "#200d33", "#c58bff"), "baekha": ("#2f62a8", "#0d1836", "#9fe0ff"), "rubelia": ("#a83a56", "#33101c", "#ffb48a"),
    "louis": ("#2f8a9c", "#0e2433", "#8ff3ff"), "robin": ("#5b8f3c", "#14290f", "#d9f08a"), "florain": ("#cf8a2a", "#3a2008", "#ffe9a0"),
    "common": ("#4d5a78", "#171b2a", "#e8f0ff"),
}
W = "#fdfaf2"


def rot(shape, deg, x=64, y=64):
    return f'<g transform="rotate({deg} {x} {y})">{shape}</g>'


def at(shape, x, y, scale=1.0, deg=0):
    return f'<g transform="translate({x} {y}) rotate({deg}) scale({scale})">{shape}</g>'


def path(d, fill=W, stroke="none", width=0, extra=""):
    return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{width}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'


def line(d, color=W, width=7):
    return path(d, "none", color, width)


def circle(x, y, r, fill=W, stroke="none", width=0):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{width}"/>'


# 원점이 가운데이고 위(-y)를 향하는 부품들
def sword(length=74, blade=W, hilt="#ffd27a", wide=7):
    h = length / 2
    return (path(f"M0 {-h} L{wide} {-h+14} L{wide} {h-20} L{-wide} {h-20} L{-wide} {-h+14} Z", blade) + path(f"M0 {-h+6} L0 {h-20}", "none", "#00000033", 2)
            + path(f"M{-wide-9} {h-20} h{2*wide+18} v6 h{-2*wide-18} Z", hilt) + path(f"M-3.5 {h-14} h7 v14 h-7 Z", hilt))


def shield(fill=W, mark="#b8324a"):
    return path("M0 -34 L28 -24 V4 C28 20 14 30 0 37 C-14 30 -28 20 -28 4 V-24 Z", fill) + path("M0 -24 L19 -17 V3 C19 14 10 21 0 26 C-10 21 -19 14 -19 3 V-17 Z", mark)


def arrow_head(color):
    return path("M0 -14 L13 8 L0 2 L-13 8 Z", color)


def bolt(color=W):
    return path("M8 -36 L-18 6 H-2 L-8 36 L20 -8 H3 Z", color)


def drop(color):
    return path("M0 -30 C14 -8 22 2 22 14 A22 22 0 0 1 -22 14 C-22 2 -14 -8 0 -30 Z", color)


def flame(outer, inner):
    return path("M2 -36 C8 -18 26 -10 24 12 C22 28 10 35 0 35 C-12 35 -24 27 -24 11 C-24 0 -16 -5 -13 -14 C-8 -10 -6 -6 -6 0 C2 -10 4 -22 2 -36 Z", outer) + path("M1 -6 C5 4 13 8 12 18 C11 27 5 31 0 31 C-7 31 -13 26 -12 17 C-11 10 -3 6 1 -6 Z", inner)


def swirl(color, width=7):
    return line("M-34 -8 H10 C24 -8 24 -28 10 -28 C2 -28 -1 -22 1 -17", color, width) + line("M-38 6 H24 C40 6 40 28 24 28 C15 28 12 21 15 16", color, width) + line("M-28 20 H-2", color, width)


def paw(color):
    out = path("M0 -4 C14 -4 22 10 18 20 C14 28 6 23 0 23 C-6 23 -14 28 -18 20 C-22 10 -14 -4 0 -4 Z", color)
    for x, y, r in [(-22, -6, 7), (-9, -20, 8), (9, -20, 8), (22, -6, 7)]:
        out += circle(x, y, r, color)
    return out


def gear(r, teeth, color, hole):
    d = ""
    for i in range(teeth * 2):
        for a in (i - 0.32, i + 0.32):
            t = math.pi * a / teeth
            q = r if i % 2 == 0 else r * 0.76
            d += f"{'M' if not d else 'L'}{math.sin(t)*q:.1f} {-math.cos(t)*q:.1f} "
    return path(d + "Z", color) + circle(0, 0, r * 0.32, hole)


def leaf(color, vein="#00000044"):
    return path("M0 -28 C20 -16 20 12 0 28 C-20 12 -20 -16 0 -28 Z", color) + path("M0 -20 V26", "none", vein, 3)


def bow(color, string, tall=40):
    return line(f"M-6 {-tall} C22 {-tall*0.55} 22 {tall*0.55} -6 {tall}", color, 8) + line(f"M-6 {-tall} L-6 {tall}", string, 2.5)


def shaft(color, tip, length=66):
    h = length / 2
    return line(f"M{-h} 0 H{h-8}", color, 5) + path(f"M{h+8} 0 L{h-12} -10 L{h-6} 0 L{h-12} 10 Z", tip) + line(f"M{-h} 0 l-9 -8 M{-h+8} 0 l-9 -8 M{-h} 0 l-9 8 M{-h+8} 0 l-9 8", color, 4)


def fist(color, shade):
    return path("M-26 -14 C-26 -22 -16 -24 -13 -18 C-12 -26 0 -27 2 -19 C5 -26 16 -24 16 -16 C21 -19 28 -15 28 -8 V10 C28 24 16 32 0 32 C-18 32 -28 22 -28 8 Z", color) + line("M-13 -17 V-2 M2 -18 V-2 M16 -15 V-2", shade, 3.5) + line("M-27 6 C-14 0 0 0 8 6 C2 12 -6 14 -12 14", shade, 4)


def hand(color):
    return path("M-20 30 L-30 4 C-33 -4 -23 -8 -19 -1 L-14 8 L-18 -22 C-19 -31 -8 -32 -7 -24 L-3 -3 L-3 -30 C-3 -38 8 -38 8 -30 L8 -3 L14 -25 C17 -33 27 -30 25 -22 L18 4 L25 -6 C30 -12 38 -6 34 1 L20 30 Z", color)


def coin(color, dark):
    return circle(0, 0, 17, color, dark, 3) + line("M-6 -6 L6 6 M6 -6 L-6 6", dark, 4)


def thorns(color, r=34, n=9):
    out = f'<circle cx="0" cy="0" r="{r}" fill="none" stroke="{color}" stroke-width="7"/>'
    for i in range(n):
        out += rot(path(f"M-7 {-r+1} L0 {-r-15} L7 {-r+1} Z", color), 360 / n * i, 0, 0)
    return out


def arc_arrow(color, r=36, start=-120, sweep=200, width=7):
    a, b = math.radians(start), math.radians(start + sweep)
    x1, y1, x2, y2 = r * math.cos(a), r * math.sin(a), r * math.cos(b), r * math.sin(b)
    return line(f"M{x1:.1f} {y1:.1f} A{r} {r} 0 {1 if sweep > 180 else 0} 1 {x2:.1f} {y2:.1f}", color, width) + at(arrow_head(color), round(x2, 1), round(y2, 1), 1.0, start + sweep + 180)


def drone(color, eye):
    return (path("M-20 -8 H20 L14 12 H-14 Z", color) + circle(0, 2, 7, eye) + line("M-20 -6 L-34 -14 M20 -6 L34 -14", color, 5)
            + line("M-46 -16 H-22 M22 -16 H46", color, 5))


def fox(color, dark):
    return path("M-30 -32 L-12 -16 H12 L30 -32 L28 2 C24 20 10 30 0 34 C-10 30 -24 20 -28 2 Z", color) + path("M-16 2 l10 4 l-9 4 Z M16 2 l-10 4 l9 4 Z", dark) + path("M-5 22 H5 L0 29 Z", dark)


def pot(color, dark):
    return path("M-32 0 H32 L27 28 C26 33 22 35 18 35 H-18 C-22 35 -26 33 -27 28 Z", color) + line("M-38 0 H38", color, 8) + line("M-20 12 L-17 25", dark, 4)


def card(color, mark, deg=0):
    """카드 한 장. mark는 가운데 문양"""
    return f'<g transform="rotate({deg})"><rect x="-20" y="-28" width="40" height="56" rx="6" fill="#ffffff" stroke="#1a2140" stroke-width="4"/>{SUITS[mark].replace("COLOR", color)}</g>'


SUITS = {
    "spade": '<path d="M0 -15 C12 -4 17 2 11 8 C7 12 2 10 0 6 C-2 10 -7 12 -11 8 C-17 2 -12 -4 0 -15 Z M-5 15 L0 5 L5 15 Z" fill="COLOR"/>',
    "heart": '<path d="M0 14 C-18 1 -15 -13 -6 -13 C-2 -13 0 -9 0 -7 C0 -9 2 -13 6 -13 C15 -13 18 1 0 14 Z" fill="COLOR"/>',
    "diamond": '<path d="M0 -16 L11 0 L0 16 L-11 0 Z" fill="COLOR"/>',
    "clover": '<path d="M-5 15 L0 3 L5 15 Z" fill="COLOR"/><circle cx="0" cy="-8" r="7" fill="COLOR"/><circle cx="-8" cy="3" r="7" fill="COLOR"/><circle cx="8" cy="3" r="7" fill="COLOR"/>',
}


def hatchet(blade, edge, haft="#7a4a34"):
    """날이 위쪽에 달린 한손 도끼. 가운데가 0, 0"""
    return (f'<path d="M-4 -44 H5 L7 46 H-6 Z" fill="{haft}"/><path d="M4 -40 C24 -46 38 -34 42 -14 C32 -18 18 -16 6 -8 Z" fill="{blade}"/>'
            f'<path d="M32 -37 C38 -32 42 -24 42 -14 C38 -16 35 -17 32 -17 C34 -24 34 -31 32 -37 Z" fill="{edge}"/>')


def wisp(color, core=W):
    """꼬리를 끄는 영혼. 가운데가 0, 0"""
    return (f'<path d="M0 -26 C18 -26 24 -8 18 6 C14 18 4 16 6 34 C-4 28 -8 20 -14 12 C-26 -4 -18 -26 0 -26 Z" fill="{color}"/>'
            f'<circle cx="-5" cy="-8" r="4.5" fill="{core}"/><circle cx="8" cy="-8" r="4.5" fill="{core}"/>')


def make(glyph):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<g id="glyph">{"".join(glyph)}</g>
</svg>
'''


def c(hero):
    return COLORS[hero][2]


def slash(color, width=6):
    return line("M18 92 C40 112 92 100 108 46", color, width)


ICONS = {
    # 공용
    "common_dash": ("common", [at(path("M-30 -22 L2 0 L-30 22 L-20 0 Z", "#9fc4ff"), 50, 64), at(path("M-30 -26 L10 0 L-30 26 L-18 0 Z"), 82, 64), line("M12 46 H34 M8 64 H26 M12 82 H34", "#9fc4ff", 5)]),
    "common_call": ("common", [at(path("M0 -34 L10 -11 L35 -9 L16 8 L22 33 L0 20 L-22 33 L-16 8 L-35 -9 L-10 -11 Z", "#ffd95e"), 64, 62), line("M20 24 L32 36 M108 24 L96 36 M64 104 V114", "#fff2b8", 5)]),
    # 리샤
    "lisha_attack": ("lisha", [slash(c("lisha")), at(sword(86), 66, 58, 1, 38)]),
    "lisha_guard": ("lisha", [at(shield(W, "#7a4bd0"), 64, 63, 1.25)]),
    "lisha_q": ("lisha", [line("M14 104 L38 84 M10 78 L30 66 M40 114 L54 96", c("lisha"), 6), at(shield(W, "#7a4bd0"), 76, 52, 1.0, 38)]),
    "lisha_recall": ("lisha", [at(shield(W, "#7a4bd0"), 64, 60, 0.72), at(arc_arrow(c("lisha"), 46, -40, 250), 64, 64)]),
    "lisha_leap": ("lisha", [line("M4 46 H40 M10 66 H34 M4 86 H40", c("lisha"), 9), path("M44 34 L72 64 L44 94 L54 64 Z", c("lisha")), at(shield(W, "#7a4bd0"), 92, 64, 1.05)]),
    "lisha_e": ("lisha", [line(f"M{64-r} 92 A{r} {r} 0 0 1 {64+r} 92", col, 9) for r, col in [(48, "#ff6b7d"), (38, "#ffb054"), (28, "#fff07a"), (18, "#7de8a0")]] + [at(shield(W, "#7a4bd0"), 64, 86, 0.5)]),
    # 보든
    "boden_attack": ("boden", [path("M22 52 H84 V44 H94 V52 H104 V64 H84 V72 H62 L58 100 H42 L46 72 H34 L26 82 H14 Z"), path("M66 74 H78 L74 104 H62 Z", c("boden")), line("M108 40 L118 32 M110 58 H122 M108 76 L118 84", c("boden"), 5)]),
    "boden_guard": ("boden", [at(shield(W, "#d9803a"), 64, 62, 0.95), at(arc_arrow(c("boden"), 48, -60, 150, 6), 64, 64), at(arc_arrow(c("boden"), 48, 120, 150, 6), 64, 64)]),
    "boden_q": ("boden", [line("M22 104 L52 84 L78 108 L108 88", "#ff4d4d", 5), circle(22, 104, 7, "#ff4d4d"), circle(52, 84, 7, "#ff4d4d"), circle(78, 108, 7, "#ff4d4d"), circle(108, 88, 7, "#ff4d4d"), at(drone(W, "#ff4d4d"), 64, 48, 1.0)]),
    "boden_e": ("boden", [path("M24 52 L70 32 V92 L24 74 Z"), path("M30 76 L44 80 L50 104 H38 Z"), line("M82 46 C90 54 90 70 82 78 M94 36 C108 50 108 74 94 88", c("boden"), 7), path("M54 48 L58 70 H50 Z", "#c0392b"), circle(54, 77, 4, "#c0392b")]),
    # 시리우스
    "sirius_attack": ("sirius", [line("M12 44 H36 M8 64 H30 M12 84 H36", c("sirius"), 6), at(fist(W, "#5b6484"), 78, 62, 1.15, 90)]),
    "sirius_guard": ("sirius", [path("M64 18 L98 32 V66 C98 88 82 100 64 110 C46 100 30 88 30 66 V32 Z"), path("M64 30 L88 40 V66 C88 82 76 91 64 98 C52 91 40 82 40 66 V40 Z", "#5b6484"), at(gear(20, 8, c("sirius"), "#22263c"), 64, 64)]),
    "sirius_q": ("sirius", [line("M12 100 L34 78 M28 112 L46 94", c("sirius"), 6), at(hand(W), 74, 58, 1.1, 35)]),
    "sirius_e": ("sirius", [at(coin(c("sirius"), "#7a5200"), 38, 44), at(coin(c("sirius"), "#7a5200"), 90, 36, 0.85), at(coin(c("sirius"), "#7a5200"), 64, 26, 0.7), path("M30 66 H98 V108 H30 Z"), line("M40 78 H76 M40 88 H88 M40 98 H64", "#5b6484", 4), path("M78 92 l6 8 l12 -16", "none", "#d23b3b", 5)]),
    # 브린
    "bryn_attack": ("bryn", [line("M36 112 L82 26", "#caa57a", 8), path("M80 30 C104 22 118 48 112 82 C104 58 92 48 72 48 Z"), line("M40 92 C52 88 50 80 58 76", c("bryn"), 5)]),
    "bryn_guard": ("bryn", [at(thorns("#b06bff", 44, 10), 64, 64), at(shield(W, "#c58bff"), 64, 64, 0.95)]),
    "bryn_q": ("bryn", [line("M14 108 C30 60 52 104 62 68 C68 44 84 40 92 46", c("bryn"), 8), path("M92 46 C112 38 114 14 96 14 C104 22 100 32 88 32 Z"), path("M30 78 l-10 -8 l14 0 Z M56 84 l12 8 l-2 -14 Z M72 48 l-10 -10 l16 2 Z", c("bryn"))]),
    "bryn_e": ("bryn", [circle(x, y, 14, col) for x, y, col in [(44, 56, "#b46bff"), (72, 56, "#c98aff"), (58, 78, "#a35aee"), (86, 76, "#b46bff"), (72, 98, "#c98aff")]] + [line("M62 44 C62 30 70 22 82 20", "#8fce6a", 6), path("M82 20 C98 16 106 26 104 36 C92 38 84 32 82 20 Z", "#8fce6a"), circle(40, 52, 4, W), circle(68, 52, 4, W), circle(54, 74, 4, W)]),
    # 백하
    "baekha_attack": ("baekha", [at(sword(72, c("baekha"), "#6d8cc0", 5), 34, 62, 1, -18), at(sword(72, c("baekha"), "#6d8cc0", 5), 94, 62, 1, 18), at(sword(94), 64, 62)]),
    "baekha_guard": ("baekha", [at(sword(44, c("baekha"), "#6d8cc0", 6), round(64 + 38 * math.sin(math.radians(a)), 1), round(64 - 38 * math.cos(math.radians(a)), 1), 1, a + 90) for a in range(0, 360, 60)] + [circle(64, 64, 14)]),
    "baekha_q": ("baekha", [path("M8 96 Q64 70 120 96 Q64 122 8 96 Z", c("baekha")), path("M34 96 Q64 84 94 96 Q64 108 34 96 Z", "#2a5fa0"), at(sword(98, W, "#ffd27a", 9), 64, 48, 1, 180), line("M26 30 V58 M102 30 V58", c("baekha"), 8)]),
    "baekha_flight": ("baekha", [at(sword(120, W, "#ffd27a", 9), 64, 100, 1, 90), path("M60 86 L48 54 L62 36 L86 46 L80 62 L94 86 L80 90 L70 68 Z", c("baekha")), circle(76, 22, 13, "#ffe0c0"), line("M4 46 H34 M10 64 H36", c("baekha"), 8)]),
    "baekha_e": ("baekha", [at(flame("#5a2fb8", "#8e5cff"), 64, 60, 1.5), at(sword(96, "#dff6ff", "#2a1450"), 64, 62)]),
    # 루벨리아
    "rubelia_attack": ("rubelia", [at(paw(c("rubelia")), 88, 84, 0.9), at(sword(88), 52, 56, 1, -32)]),
    "rubelia_guard": ("rubelia", [at(sword(84), 52, 64, 1, -45), at(sword(84, c("rubelia")), 76, 64, 1, 45), circle(64, 60, 8, "#ffe9a0")]),
    "rubelia_q": ("rubelia", [at(paw("#7fd4ff"), 42, 42, 0.95), at(paw("#d2a070"), 86, 86, 0.95), line("M72 32 C92 32 98 40 98 54 M56 98 C36 98 30 90 30 76", W, 7), at(arrow_head(W), 98, 58, 1, 180), at(arrow_head(W), 30, 72)]),
    "rubelia_e": ("rubelia", [at(drop("#7fd4ff"), 40, 60, 1.1), path("M66 96 L80 40 L98 58 L112 96 Z", "#d2a070"), line("M84 60 L92 74 L86 84", "#5b3a20", 4), line("M22 106 H112", W, 6)]),
    # 루이
    "louis_attack": ("louis", [path("M60 12 L76 12 L80 78 H56 Z"), path("M64 16 V74 M72 16 V74", "none", "#2f8a9c", 3), path("M44 78 H92 V88 H44 Z", "#d6a04a"), path("M62 88 H74 V114 H62 Z", "#8c5a2a"), at(bolt(c("louis")), 30, 46, 0.65), at(bolt(c("louis")), 104, 46, 0.65)]),
    "louis_guard": ("louis", [at(gear(44, 9, W, "#2f8a9c"), 64, 64), at(bolt("#ffe45e"), 64, 64, 0.8)]),
    "louis_q": ("louis", [at(fox(c("louis"), "#0e2433"), 60, 66, 1.15), at(bolt("#ffe45e"), 104, 36, 0.6)]),
    "louis_flash": ("louis", [at(bolt("#ffe45e"), 72, 58, 1.5, 34), line("M6 84 H40 M14 104 H54 M6 64 H28", c("louis"), 9)]),
    "louis_e": ("louis", [at(gear(30, 8, W, "#0e2433"), 42, 46), at(gear(24, 7, "#d6a04a", "#0e2433"), 88, 66, 1, 12), at(gear(18, 7, c("louis"), "#0e2433"), 54, 96), line("M42 46 L88 66 L54 96", "#ffe45e", 5)]),
    # 로빈
    "robin_attack": ("robin", [at(bow("#caa06a", W, 42), 70, 64), at(shaft(W, "#ff7a3c", 66), 60, 64), at(flame("#ff7a3c", "#ffd95e"), 104, 58, 0.55, 20)]),
    "robin_guard": ("robin", [circle(64, 64, 42, "#5cc6ff"), circle(64, 64, 32, "#1f6aa8"), at(drop("#c9f0ff"), 64, 66, 0.8), path("M34 46 Q42 32 56 30", "none", W, 6)]),
    "robin_q": ("robin", [at(swirl("#c9ffe0"), 62, 48, 1.15), at(shaft(W, c("robin"), 70), 64, 100)]),
    "robin_e": ("robin", [at(flame("#ff7a3c", "#ffd95e"), 64, 38, 0.8), at(drop("#5cc6ff"), 36, 84, 0.9), at(swirl("#c9ffe0", 8), 92, 86, 0.62)]),
    # 플로레인
    "florain_attack": ("florain", [at(bow("#8c5a2a", W, 50), 74, 64), at(shaft(W, "#8fce6a", 78), 60, 64), at(leaf("#8fce6a"), 28, 34, 0.7, -40)]),
    "florain_guard": ("florain", [path("M20 80 C20 44 44 30 64 30 C84 30 108 44 108 80 Z"), path("M12 80 H116 V92 H12 Z", "#8c5a2a"), circle(64, 24, 9, "#8c5a2a"), path("M34 70 C36 54 46 46 56 44", "none", "#cf8a2a", 6)]),
    "florain_q": ("florain", [at(swirl("#e8ffd0"), 60, 78, 1.1), at(leaf("#ff6b4a"), 34, 36, 0.62, -30), at(leaf("#ffd95e"), 66, 28, 0.62, 10), at(leaf("#8fce6a"), 96, 42, 0.62, 45)]),
    # 유물 계열(유물 카드의 작은 표시)
    "line_storm": ("common", [at(bolt("#fff08a"), 64, 64, 1.5)]),
    "line_tide": ("common", [line("M10 52 C30 28 46 28 64 52 C82 76 98 76 118 52", W, 14), line("M10 86 C30 62 46 62 64 86 C82 110 98 110 118 86", "#9fd0ff", 14)]),
    "line_bond": ("common", [f'<circle cx="46" cy="64" r="26" fill="none" stroke="{W}" stroke-width="13"/>', f'<circle cx="84" cy="64" r="26" fill="none" stroke="#c9c4ff" stroke-width="13"/>']),
    "line_mirage": ("common", [circle(38, 52, 17, "#e2a6ff"), circle(68, 50, 17), circle(98, 52, 17, "#e2a6ff"), circle(52, 78, 17), circle(84, 78, 17, "#e2a6ff"), circle(68, 104, 17), line("M68 34 C66 20 78 12 92 14", "#8fce6a", 10)]),
    "line_debt": ("common", [circle(64, 64, 46, "#ffd27a"), line("M46 46 L82 82 M82 46 L46 82", "#8a1f28", 13)]),
    "line_edge": ("common", [at(sword(118, W, "#6fe08a", 11), 64, 64, 1, 45)]),
    "line_venom": ("common", [at(pot(W, "#ffb08a"), 64, 74, 1.35), at(flame("#ff6b3a", "#ffd95e"), 64, 34, 0.8)]),
    "line_frost": ("common", [at(flame("#ff8a4a", "#ffe08a"), 64, 34, 0.95), at(drop("#5cc6ff"), 32, 88, 1.0), at(swirl("#c9ffe0", 11), 96, 90, 0.75)]),
    "line_swift": ("common", [path("M20 24 L58 64 L20 104 L38 64 Z", "#ffcf7a"), path("M58 24 L112 64 L58 104 L78 64 Z")]),
    # 기술에 붙지 않는 유물이 하는 일(offers.gd의 MARKS)
    "mark_power": ("common", [at(sword(96, W, "#ffd27a", 9), 48, 70, 1, 0), line("M92 104 V40", "#ffb054", 13), path("M92 14 L118 48 H66 Z", "#ffb054")]),
    "mark_burst": ("common", [path("M64 6 L76 40 L106 20 L92 52 L124 62 L92 76 L108 108 L76 90 L64 122 L52 90 L20 108 L36 76 L4 62 L36 52 L22 20 L52 40 Z", "#ffb054"), circle(64, 64, 19)]),
    "mark_foe": ("common", [path("M64 14 C98 14 110 38 108 62 C107 76 98 82 96 88 V104 H32 V88 C30 82 21 76 20 62 C18 38 30 14 64 14 Z"), circle(46, 60, 12, "#5a2a78"), circle(82, 60, 12, "#5a2a78"), line("M54 90 V104 M74 90 V104", "#5a2a78", 6)]),
    "mark_guard": ("common", [at(shield(W, "#5cc6ff"), 64, 63, 1.35)]),
    "mark_heart": ("common", [path("M64 112 C20 80 12 60 14 42 C17 20 48 14 64 38 C80 14 111 20 114 42 C116 60 108 80 64 112 Z", "#ff6b7d"), line("M34 44 C36 34 42 32 48 34", W, 8)]),
    "mark_speed": ("common", [path("M44 16 H78 V62 L112 78 C120 82 120 98 112 100 H44 Z"), path("M44 90 H118 V104 H44 Z", "#ffcf7a"), line("M8 36 H32 M4 60 H30 M10 84 H32", "#ffcf7a", 9)]),
    "mark_call": ("common", [at(path("M0 -34 L10 -11 L35 -9 L16 8 L22 33 L0 20 L-22 33 L-16 8 L-35 -9 L-10 -11 Z", "#ffd95e"), 64, 64, 1.5)]),
    "mark_coin": ("common", [at(coin("#ffd95e", "#7a5200"), 44, 78, 1.35), at(coin("#ffe9a0", "#7a5200"), 88, 48, 1.1)]),
    "mark_curse": ("common", [path("M64 10 C104 10 118 44 112 74 C106 104 84 118 64 118 C44 118 22 104 16 74 C10 44 24 10 64 10 Z", "#8a5cff"), line("M64 10 L54 40 L74 58 L56 82 L66 118", "#ffd0ff", 8)]),
    # 개조 부품 카드: 톱니바퀴
    "line_part": ("common", [at(gear(50, 8, W, "#0e2433"), 64, 64), circle(64, 64, 9, "#ffd27a")]),
    "line_far": ("common", [path("M64 6 L76 52 L122 64 L76 76 L64 122 L52 76 L6 64 L52 52 Z")]),
    "florain_e": ("florain", [at(pot(W, "#cf8a2a"), 64, 76, 1.15), line("M44 58 C36 46 52 38 44 24 M64 56 C56 44 72 34 64 18 M84 58 C76 46 92 38 84 24", c("florain"), 6)]),
    # 체셔
    "cheshire_attack": ("cheshire", [at(card("#1f2a5a", "spade"), 34, 74, 1.0, -26), at(card("#2f9a5a", "clover"), 94, 74, 1.0, 26), at(card("#e0304a", "heart"), 64, 58, 1.2)]),
    "cheshire_guard": ("cheshire", [arc_arrow("#9fc0ff", 50, -200, 300, 8), at(card("#ff9a2a", "diamond"), 64, 66, 1.3, 8)]),
    "cheshire_q": ("cheshire", [path("M26 104 C18 72 22 48 28 22 L48 40 C58 36 72 36 82 40 L102 22 C108 48 112 72 104 104 C84 116 46 116 26 104 Z", "#20264a", "#9fc0ff", 5), path("M40 66 L58 74 L42 82 Z M90 66 L72 74 L88 82 Z", "#ffe45e"), line("M46 94 C56 104 74 104 84 94", W, 5)]),
    "cheshire_e": ("cheshire", [at(card("#7f8fd0", "spade"), 44, 58, 1.15, -12), at(card("#1f2a5a", "spade"), 82, 70, 1.15, 12), line("M24 106 H52 M44 98 L54 106 L44 114", "#ffe45e", 6)]),
    # 이스카제나
    "iskazena_attack": ("iskazena", [at(hatchet("#e8ecf6", "#ff4a68"), 56, 66, 1.12, 28), path("M96 20 C118 44 118 82 92 108 C104 82 106 48 96 20 Z", "#ffb0c0")]),
    "iskazena_guard": ("iskazena", [circle(64, 66, 20, "#ffe0e8"), at(wisp("#ff6a86"), 30, 56, 0.95, -30), at(wisp("#ff6a86"), 98, 56, 0.95, 30), at(wisp("#ffb0c0"), 64, 104, 0.8, 180), at(wisp("#ffb0c0"), 64, 26, 0.8)]),
    "iskazena_q": ("iskazena", [arc_arrow("#ffb0c0", 48, -160, 220, 8), at(hatchet("#e8ecf6", "#ff4a68"), 62, 66, 0.95, 62)]),
    "iskazena_e": ("iskazena", [path("M64 114 C18 80 10 58 13 40 C16 18 48 12 64 36 C80 12 112 18 115 40 C118 58 110 80 64 114 Z", "#ff3a5e"), line("M64 38 L54 58 L74 70 L58 90", "#4a0a1c", 7), at(flame("#ffb0c0", W), 64, 24, 0.62)]),
    "line_cards": ("common", [at(card("#1f2a5a", "spade"), 40, 64, 1.25, -16), at(card("#e0304a", "heart"), 84, 64, 1.25, 16)]),
    "line_soul": ("common", [at(wisp("#ff7a96"), 64, 60, 1.75)]),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, (_hero, glyph) in ICONS.items():
        with open(os.path.join(OUT, name + ".svg"), "w", encoding="utf-8", newline="\n") as f:
            f.write(make(glyph))
    print(len(ICONS), "icons")


main()
