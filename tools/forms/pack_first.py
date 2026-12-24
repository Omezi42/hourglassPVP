"""パック 第1弾: 黒檀の台に橙の宝石、金の撚り柱"""

from form_lib import *

GLASS = dict(bulb="round")


def draw(f):
    f.back()
    for i in range(12):
        y = 128 + 29 * i
        f.two("p", turn(E(124, y + 14, 21, 13), -24, 124, y + 14), "gold", k=(-6, -4), rim=2)
    f.two("p", R(100, 116, 48, 16, 7), "brass").two("p", R(100, 470, 48, 16, 7), "brass")
    f.front()
    f.p(R(-74, 132, 148, 20, 9), "gold", k=(-8, -5)).p(R(-74, 448, 148, 20, 9), "gold", k=(-8, -5))
    f.p(R(-166, 74, 332, 46, 12), "soot").p(R(-150, 62, 300, 16, 7), "gold", k=(-8, -5))
    f.p(R(-166, 482, 332, 46, 12), "soot").p(R(-178, 522, 356, 22, 9), "gold", k=(-8, -5))
    for x in (-122, -61, 0, 61, 122):
        for y in (97, 505):
            f.p(E(x, y, 17), "gold", k=(-4, -3), rim=1.6)
            f.p(gem(x, y, 12), "sand", k=(-6, -4), rim=1.6)
    for x, y in ((-54, 52), (-28, 38), (0, 32), (28, 38), (54, 52)):
        f.p(E(x, y, 13), "gold", k=(-4, -3), rim=1.6).p(gem(x, y, 9), "sand", k=(-4, -3), rim=1.4)


def gem(x, y, r):
    return G(x, y - r, x + r, y - r * 0.2, x + r * 0.62, y + r, x - r * 0.62, y + r, x - r, y - r * 0.2)
