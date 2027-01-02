"""シープ"""

from form_lib import *

GLASS = dict(bulb="round", gy=338, H=118, fit=0.98)

WOOL = (0.94, 0.022, 85)
FACE = (0.36, 0.035, 50)


def draw(f):
    def fleece(cx, cy, rx, ry, n, r):
        for i in range(n):
            a = 2 * math.pi * i / n - math.pi / 2
            x, y = cx + rx * math.cos(a), cy + ry * math.sin(a)
            f.p(E(x, y, r), WOOL, dl=-0.03 - 0.10 * (x - cx) / (2 * rx) - 0.05 * (y - cy) / (2 * ry), k=(-11, -9))
    f.back()
    for x in (-104, 104):
        f.p(R(x - 27, 470, 54, 84, 12), FACE, k=(-7, -4)).p(R(x - 31, 530, 62, 28, 9), "ink", k=(-6, -4))
    f.p(E(0, 330, 170, 186), WOOL, dl=-0.06, k=(-14, -11))
    fleece(0, 330, 150, 164, 13, 56)
    f.flat(E(0, 338, 116, 142), (0.25, 0.04, 60))
    f.front()
    for x, y, r in ((-66, 92, 40), (66, 92, 40), (-26, 66, 42), (28, 66, 42)):
        f.p(E(x, y, r), WOOL, dl=0.02 - x * 0.0006, k=(-9, -8))
    f.p("M-50,112 C-84,84 -136,92 -148,120 C-140,148 -88,152 -52,138 Z", FACE, k=(-6, -6))
    f.p("M50,112 C84,84 136,92 148,120 C140,148 88,152 52,138 Z", FACE, dl=-0.04, k=(-6, -6))
    f.p(S("M0,88 C42,88 60,108 58,138 C56,176 34,204 0,204"), FACE, dl=0.05, k=(-9, -8))
    for x, y, r in ((-30, 88, 27), (30, 88, 27), (0, 80, 30)):
        f.p(E(x, y, r), WOOL, dl=0.03 - x * 0.0006, k=(-7, -6))
    f.flat(E(-24, 140, 8, 11), "white").flat(E(24, 140, 8, 11), "white").flat(E(-22, 142, 5, 7), "ink").flat(E(26, 142, 5, 7), "ink")
    for x in (-68, -24, 24, 68):
        f.p(E(x, 488 - abs(x) * 0.18, 30), WOOL, dl=-0.05 - x * 0.0006, k=(-8, -7))
