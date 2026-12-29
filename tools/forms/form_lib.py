"""器の形を書く道具(Architecture.md 10.19節)。形の記述 → SVG とガラスの幅の並び。

設計図の座標は x = -220〜220、y = 0〜560(足元が 560)。光は左上から1つだけで、
面は「明」と「陰」の2つに硬く割る(画面の砂丘と同じ割り方)。

形は SVG のパスの文字列(大文字の M / L / C / Q / Z だけ)でやり取りする。
記述が長くならないよう、よく使う形は1文字の名前にしてある。

    S(d)          右半分(上の中央 → 下の中央)を書くと、左を鏡に映して閉じる
    E(x, y, a, b) 楕円(b を省くと円)
    R(x, y, w, h, r) 角丸の四角
    G(x, y, ...)  頂点を並べた多角形
"""

import math
import re

WIDTH = 440
HEIGHT = 560
CENTER_Y = 300
## 部屋の高さをこの数に割って、ガラスの幅を並べる(glass.gdshader の配列は WIDTH_STEPS + 1)。
WIDTH_STEPS = 48

## 円を4本の3次ベジエで描くときの制御点の比。
CIRCLE = 0.5523
SEGMENT = re.compile(r"([MLCQZ])([^MLCQZ]*)")
NUMBER = re.compile(r"-?\d*\.?\d+")
EXPONENT = re.compile(r"-?\d+(?:\.\d+)?e-\d+")
PAIR = re.compile(r"(-?\d*\.?\d+)[ ,]+(-?\d*\.?\d+)")

# --- 色 -------------------------------------------------------------------


def lch(lightness, chroma, hue):
    """OKLCH(色相は度)→ "#rrggbb"。"""
    a = chroma * math.cos(math.radians(hue))
    b = chroma * math.sin(math.radians(hue))
    l = (lightness + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (lightness - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (lightness - 0.0894841775 * a - 1.291485548 * b) ** 3

    def encode(v):
        return max(0, min(1, 12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055))

    rgb = (
        4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s,
    )
    return "#%02x%02x%02x" % tuple(round(255 * encode(v)) for v in rgb)


def to_lch(r, g, b):
    """sRGB(0〜1)→ OKLCH(色相は度)。"""

    def decode(v):
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4

    r, g, b = map(decode, (r, g, b))
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    lightness = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s
    a = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s
    b = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s
    return lightness, math.hypot(a, b), math.degrees(math.atan2(b, a)) % 360


## 材質の色(OKLCH)。"sand" はそのカードの砂の色になる。
MATERIALS = dict(
    wood=(0.56, 0.095, 56),
    oak=(0.46, 0.08, 50),
    dark=(0.33, 0.05, 40),
    stone=(0.66, 0.022, 85),
    slate=(0.47, 0.035, 265),
    iron=(0.40, 0.025, 275),
    steel=(0.76, 0.025, 250),
    brass=(0.72, 0.115, 78),
    gold=(0.82, 0.14, 88),
    bone=(0.91, 0.035, 88),
    red=(0.53, 0.175, 27),
    rose=(0.72, 0.13, 5),
    leaf=(0.60, 0.13, 140),
    moss=(0.55, 0.10, 128),
    ice=(0.86, 0.06, 225),
    sky=(0.72, 0.10, 235),
    violet=(0.50, 0.15, 300),
    night=(0.27, 0.07, 290),
    copper=(0.62, 0.13, 45),
    clay=(0.60, 0.12, 42),
    fire=(0.72, 0.19, 48),
    flame=(0.86, 0.16, 85),
    ink=(0.20, 0.03, 290),
    white=(0.96, 0.012, 90),
    teal=(0.60, 0.09, 190),
    pink=(0.80, 0.10, 350),
    soot=(0.29, 0.02, 290),
)

## 器が鳴る素材。ここに無い材質(布・羽・塗りの色)は硬い音を持たない。
RINGS_AS = dict(
    wood="wood",
    oak="wood",
    dark="wood",
    stone="stone",
    slate="stone",
    clay="stone",
    bone="stone",
    iron="iron",
    steel="iron",
    soot="iron",
    brass="brass",
    gold="brass",
    copper="brass",
    ice="glass",
)
SOFT = "cloth"
## 硬い材質が、部品の面積のこの割合を占めれば鳴る(布を着た鉄も、当たれば鉄の音がするため)。
RING_SHARE = 0.20

# --- 形 -------------------------------------------------------------------


def _segments(d):
    out = []
    current = None
    for kind, args in SEGMENT.findall(d):
        numbers = [float(v) for v in NUMBER.findall(args)]
        points = [(numbers[i], numbers[i + 1]) for i in range(0, len(numbers), 2)]
        if kind == "M":
            current = points[0]
            out.append(("M", [current]))
            points = points[1:]
            kind = "L"
        step = {"L": 1, "Q": 2, "C": 3}.get(kind)
        if step:
            for i in range(0, len(points), step):
                out.append((kind, [current] + points[i : i + step]))
                current = points[i + step - 1]
    return out


def path_area(d):
    """面の広さ。曲線は折れ線で近似する。"""
    total = 0.0
    loop = []
    for kind, points in _segments(EXPONENT.sub("0", d)) + [("M", [(0, 0)])]:
        if kind == "M":
            total += sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(loop, loop[1:] + loop[:1])) / 2
            loop = [points[0]]
            continue
        steps = 1 if kind == "L" else 8
        for i in range(1, steps + 1):
            row = points
            while len(row) > 1:
                row = [
                    (a[0] + (b[0] - a[0]) * i / steps, a[1] + (b[1] - a[1]) * i / steps)
                    for a, b in zip(row, row[1:])
                ]
            loop.append(row[0])
    return abs(total)


def S(d, cx=0):
    segments = _segments(d)
    out = d
    last = segments[-1][1][-1]
    if abs(last[0] - cx) > 0.01:
        out += " L%g,%g" % (cx, last[1])
        segments.append(("L", [last, (cx, last[1])]))
    for kind, points in reversed(segments):
        if kind != "M":
            back = reversed(points[:-1])
            out += " " + kind + " ".join("%g,%g" % (2 * cx - x, y) for x, y in back)
    return out + " Z"


def _map_points(d, fn):
    """パスの全ての点へ fn(x, y) → "x,y" を掛ける。"""
    return "".join(
        kind + " ".join(fn(float(x), float(y)) for x, y in PAIR.findall(args)) + " "
        for kind, args in SEGMENT.findall(d)
    )


def _close(d):
    return "Z" if d.strip().endswith("Z") else ""


def mir(d):
    """左右を入れ替える。"""
    return _map_points(d, lambda x, y: "%g,%g" % (-x, y)) + _close(d)


def mirx(d, cx):
    """x = cx を軸に左右を入れ替えて閉じる(向きが逆になるので、重ねると穴になる)。"""
    return _map_points(d, lambda x, y: "%g,%g" % (2 * cx - x, y)) + "Z"


def turn(d, degrees, cx=0, cy=CENTER_Y):
    c = math.cos(math.radians(degrees))
    s = math.sin(math.radians(degrees))
    return _map_points(
        d,
        lambda x, y: "%.1f,%.1f"
        % (cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c),
    ) + _close(d)


def place(d, scale, x=0, y=0):
    """原点のまわりに描いた形を、大きさを変えて (x, y) へ置いて閉じる。"""
    return _map_points(d, lambda u, v: "%g,%g" % (x + u * scale, y + v * scale)) + "Z"


def E(x, y, a, b=None):
    b = b or a
    k = CIRCLE
    return (
        f"M{x},{y-b} C{x+a*k},{y-b} {x+a},{y-b*k} {x+a},{y} "
        f"C{x+a},{y+b*k} {x+a*k},{y+b} {x},{y+b} "
        f"C{x-a*k},{y+b} {x-a},{y+b*k} {x-a},{y} "
        f"C{x-a},{y-b*k} {x-a*k},{y-b} {x},{y-b} Z"
    )


def R(x, y, w, h, r=0):
    r = min(r, w / 2, h / 2)
    q = r * 0.45
    return (
        f"M{x+r},{y} L{x+w-r},{y} C{x+w-q},{y} {x+w},{y+q} {x+w},{y+r} "
        f"L{x+w},{y+h-r} C{x+w},{y+h-q} {x+w-q},{y+h} {x+w-r},{y+h} "
        f"L{x+r},{y+h} C{x+q},{y+h} {x},{y+h-q} {x},{y+h-r} "
        f"L{x},{y+r} C{x},{y+q} {x+q},{y} {x+r},{y} Z"
    )


def G(*p):
    return "M" + " L".join("%g,%g" % (p[i], p[i + 1]) for i in range(0, len(p), 2)) + " Z"


def ringp(x, y, a, b):
    """外の半径 a・内の半径 b の輪。"""
    return E(x, y, a) + " " + mirx(E(x, y, b), x)


def polar(x, y, r, degrees):
    """(x, y) から真上を 0 度に時計回りへ測った点。"""
    a = math.radians(degrees)
    return x + r * math.sin(a), y - r * math.cos(a)


def gear(x, y, r, teeth, depth, w=0.5):
    p = []
    for i in range(teeth):
        for f, rr in ((-0.5 * w, r - depth), (-0.34 * w, r), (0.34 * w, r), (0.5 * w, r - depth)):
            a = 2 * math.pi * (i + f) / teeth
            p += [x + rr * math.sin(a), y - rr * math.cos(a)]
    return G(*p)


# --- ガラス ---------------------------------------------------------------

## ガラスの形9種。(首からの割合, 半分の幅)の並びで、上下の部屋は同じ形になる。
BULBS = dict(
    round=[(0, 7), (0.05, 8), (0.16, 24), (0.34, 62), (0.55, 86), (0.75, 88), (0.9, 74), (1, 54)],
    drop=[(0, 7), (0.08, 9), (0.25, 28), (0.5, 58), (0.75, 80), (0.92, 78), (1, 62)],
    cone=[(0, 7), (0.06, 9), (0.86, 88), (0.94, 88), (1, 80)],
    box=[(0, 7), (0.07, 8), (0.2, 78), (0.27, 84), (0.95, 84), (1, 78)],
    tube=[(0, 7), (0.06, 8), (0.2, 44), (0.32, 56), (0.94, 56), (1, 48)],
    bell=[(0, 7), (0.06, 9), (0.2, 38), (0.5, 58), (0.8, 74), (1, 92)],
    ball=[
        (0, 7), (0.05, 9), (0.16, 42), (0.34, 68), (0.55, 78), (0.76, 68), (0.92, 44), (1, 26)
    ],
    gem=[(0, 7), (0.04, 8), (0.5, 90), (0.72, 90), (1, 52)],
    slim=[(0, 6), (0.08, 8), (0.3, 40), (0.6, 56), (0.85, 52), (1, 38)],
)
## 曲線でつながず、角を立てるもの。
SHARP_BULBS = ("gem", "box", "cone")


def _slope(points, i):
    if i < 1 or i > len(points) - 2:
        return 0
    return (points[i + 1][1] - points[i - 1][1]) / (points[i + 1][0] - points[i - 1][0])


def bulb_widths(bulb):
    """首(0)から部屋の端(WIDTH_STEPS)までの、ガラスの半分の幅。"""
    points = BULBS[bulb]
    out = []
    for i in range(WIDTH_STEPS + 1):
        u = i / WIDTH_STEPS
        for j in range(len(points) - 1):
            if u > points[j + 1][0] + 1e-9:
                continue
            (a, x), (b, y) = points[j], points[j + 1]
            h = b - a
            t = (u - a) / h
            if bulb in SHARP_BULBS:
                out.append(x + (y - x) * t)
                break
            start = _slope(points, j) * h if j else 0
            if j + 1 < len(points) - 1:
                end = _slope(points, j + 1) * h
            else:
                end = (points[-1][1] - points[-2][1]) / h * 1.4 * h
            out.append(
                (2 * t**3 - 3 * t * t + 1) * x
                + (t**3 - 2 * t * t + t) * start
                + (-2 * t**3 + 3 * t * t) * y
                + (t**3 - t * t) * end
            )
            break
    return [round(v, 2) for v in out]


# --- 器 -------------------------------------------------------------------


def rod(x1, y1, x2, y2, w):
    """太さ w のまっすぐな帯。ほかの形と1つの d につなげると、そこが切り込みになる。"""
    r = math.hypot(x2 - x1, y2 - y1) or 1
    u, v = (y2 - y1) / r * w / 2, (x1 - x2) / r * w / 2
    return G(x1 + u, y1 + v, x2 + u, y2 + v, x2 - u, y2 - v, x1 - u, y1 - v)


def vessel(x, y, h, w):
    """砂術の模様に使う小さな砂時計の影(h = 高さの半分、w = 幅の半分)。"""
    t, b, n, top = h * 0.16, w * 0.82, w * 0.14, h * 0.79
    curve = "C%g,%g %g,%g %g,%g "
    body = (
        "M%g,%g " % (x - b, y - top)
        + curve % (x - b, y - h * 0.3, x - n, y - h * 0.28, x - n, y)
        + curve % (x - n, y + h * 0.28, x - b, y + h * 0.3, x - b, y + top)
        + "L%g,%g " % (x + b, y + top)
        + curve % (x + b, y + h * 0.3, x + n, y + h * 0.28, x + n, y)
        + curve % (x + n, y - h * 0.28, x + b, y - h * 0.3, x + b, y - top)
        + "Z"
    )
    caps = [R(x - w, edge, 2 * w, t, t / 2) for edge in (y - h, y + h - t)]
    return " ".join([body, *caps])


class Form:
    """器1つ。`back()` / `front()` で描く層を選び、`p` / `bar` / `flat` で面を足していく。

    どれも自分を返すので、つないで書ける。`two('p', ...)` は左右に1つずつ置く。
    fit は、枠からはみ出す絵を足元を動かさずに縮めて収める倍率。ガラスも一緒に縮む。
    """

    def __init__(self, sand, bulb="round", gy=CENTER_Y, H=150, gx=0, rings=None, fit=1):
        self.sand = sand
        self.bulb = bulb
        self.fit = fit
        self.gx = gx * fit
        self.gy = HEIGHT - (HEIGHT - gy) * fit
        self.H = H * fit
        self._back = []
        self._front = []
        self._mark = []
        self._layer = self._back
        self._count = 0
        ## 当たったときに鳴る素材。塗りの色だけで描いた石像のように、材質から決まらない器だけが渡す。
        self._rings = rings
        self._areas = {}

    def front(self):
        self._layer = self._front
        return self

    def back(self):
        self._layer = self._back
        return self

    def tone(self, material, dl=0):
        """材質の (縁の光, 明, 陰)。暗くするほど色相を紫(290度)へ寄せる。"""
        if material == "sand":
            l, c, h = to_lch(*self.sand)
        else:
            l, c, h = MATERIALS[material] if isinstance(material, str) else material
        l += dl
        toward = ((290 - h + 180) % 360) - 180
        h += toward * max(0, -dl) * (1.6 if 55 < h < 115 else 0.45)
        c *= 1 + max(0, -dl) * 0.5

        def at(step, chroma, shift):
            return lch(max(0.08, min(0.985, l + step)), c * chroma, h + toward * shift)

        return at(0.11, 0.85, 0), at(0, 1, 0), at(-0.135 - 0.05 * l, 1.02, 0.22)

    def p(self, d, m="wood", k=(-13, -7), dl=0, mark=True, rim=2.6, a=1):
        """面。k = 明の面のずれ(残りが陰になる)、rim = 縁の光の太さ、mark = 紋章の影に入れるか。"""
        hi, lit, shade = self.tone(m, dl)
        self._count += 1
        self._areas[m] = self._areas.get(m, 0.0) + path_area(d)
        clip = "c%d" % self._count
        opacity = f' opacity="{a}"' if a < 1 else ""
        inner = rim if rim else 0
        shade_layer = (
            f'<path d="{d}" fill="{shade}" fill-rule="evenodd" transform="translate({rim},{rim*.8})"/>'
            if rim
            else ""
        )
        self._layer.append(
            f'<defs><clipPath id="{clip}"><path d="{d}" clip-rule="evenodd"/></clipPath></defs>'
            f'<g{opacity}><path d="{d}" fill="{hi if rim else shade}" fill-rule="evenodd"/>'
            f'<g clip-path="url(#{clip})">{shade_layer}'
            f'<g transform="translate({k[0]},{k[1]})"><path d="{d}" fill="{lit}" fill-rule="evenodd" '
            f'transform="translate({inner*.6},{inner*.9})"/></g></g></g>'
        )
        if mark:
            self._mark.append(f'<path d="{d}" fill="#fff" fill-rule="evenodd"/>')
        return self

    def flat(self, d, m, dl=0, a=1, w=0, mark=False):
        """割らない1色の面。w を渡すと、面でなく線にする。"""
        color = self.tone(m, dl)[1]
        if w:
            paint = (
                f'fill="none" stroke="{color}" stroke-width="{w}" '
                'stroke-linecap="round" stroke-linejoin="round"'
            )
            white = f'fill="none" stroke="#fff" stroke-width="{w}" stroke-linecap="round"'
        else:
            paint = f'fill="{color}" fill-rule="evenodd"'
            white = 'fill="#fff"'
        self._layer.append(f'<path d="{d}" {paint} opacity="{a}"/>')
        if mark:
            self._mark.append(f'<path d="{d}" {white}/>')
        return self

    def bar(self, d, w, m, dl=0, mark=True, cap="round"):
        """太さ w の丸い棒。"""
        hi, lit, shade = self.tone(m, dl)
        line = f'fill="none" stroke-linecap="{cap}" stroke-linejoin="round"'
        self._layer.append(
            f'<path d="{d}" stroke="{shade}" stroke-width="{w}" {line}/>'
            f'<path d="{d}" stroke="{lit}" stroke-width="{w*.62:.1f}" {line} '
            f'transform="translate({-w*.17:.1f},{-w*.12:.1f})"/>'
            f'<path d="{d}" stroke="{hi}" stroke-width="{max(1.6,w*.11):.1f}" {line} '
            f'transform="translate({-w*.33:.1f},{-w*.2:.1f})" opacity=".8"/>'
        )
        if mark:
            self._mark.append(f'<path d="{d}" stroke="#fff" stroke-width="{w}" {line}/>')
        return self

    def two(self, method, d, *args, **kwargs):
        """右に書いた形と、それを左へ映した形。"""
        getattr(self, method)(d, *args, **kwargs)
        getattr(self, method)(mir(d), *args, **kwargs)
        return self

    def caps(self, m, w=62, t=150, b=450, h=16):
        """ガラスの上下の口金。"""
        self.front()
        self.p(R(-w, t - h * 0.7, 2 * w, h, h / 2), m, k=(-6, -4))
        return self.p(R(-w * 1.05, b - h * 0.3, 2.1 * w, h, h / 2), m, k=(-6, -4))

    def rings_as(self):
        """この器が当たったときに鳴る素材。"""
        if self._rings:
            return self._rings
        shares = {}
        for material, area in self._areas.items():
            sound = RINGS_AS.get(material, SOFT)
            shares[sound] = shares.get(sound, 0.0) + area
        total = sum(shares.values())
        hard = [(area, sound) for sound, area in shares.items() if sound != SOFT]
        if not hard or max(hard)[0] < total * RING_SHARE:
            return SOFT
        return max(hard)[1]

    @staticmethod
    def _svg(shapes, width=WIDTH):
        return (
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{-width // 2} 0 {width} {HEIGHT}" '
            f'width="{width}" height="{HEIGHT}">' + "".join(shapes) + "</svg>"
        )

    def _fitted(self, shapes):
        if self.fit == 1:
            return shapes
        move = f"translate(0,{HEIGHT * (1 - self.fit):g}) scale({self.fit:g})"
        return [f'<g transform="{move}">', *shapes, "</g>"]

    def widths(self):
        """首から部屋の端までの、ガラスの半分の幅。"""
        return [w * self.fit for w in bulb_widths(self.bulb)]

    def back_svg(self):
        return self._svg(self._fitted(self._back))

    def front_svg(self):
        return self._svg(self._fitted(self._front))

    def pattern_svg(self):
        """塗りつぶした影。砂術の模様はこれをそのまま使う。"""
        return self._svg(self._fitted(self._mark))

    def mark_svg(self, hollow):
        """紋章。正方形に収め、器(hollow)はガラスの形を抜く。"""
        if not hollow:
            return self._svg(self._fitted(self._mark), HEIGHT)
        side = HEIGHT / 2
        hole = G(-side, 0, side, 0, side, HEIGHT, -side, HEIGHT) + " " + self.glass_outline()
        # ゲームの描画(ThorVG)は clip-rule を読まず fill-rule だけを見る。ブラウザは clip-rule を見る。
        rule = 'fill-rule="evenodd" clip-rule="evenodd"'
        clip = f'<defs><clipPath id="hole"><path d="{hole}" {rule}/></clipPath></defs>'
        return self._svg([clip, '<g clip-path="url(#hole)">', *self._fitted(self._mark), "</g>"], HEIGHT)

    def glass_outline(self):
        widths = self.widths()
        steps = range(-WIDTH_STEPS, WIDTH_STEPS + 1, 4)
        right = [(self.gx + widths[abs(i)], self.gy + self.H * i / WIDTH_STEPS) for i in steps]
        left = [(2 * self.gx - x, y) for x, y in reversed(right)]
        return G(*[v for point in right + left for v in point])
