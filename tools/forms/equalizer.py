"""イコライザー"""

from form_lib import *

GLASS = dict(gy=296, H=106)

BODY = (0.30, 0.03, 260)


def draw(f):
    f.back()
    for i in range(13):
        a=-135+i*22.5; m="leaf" if i<6 else ("flame" if i<10 else "red"); d=turn(R(-10,82,20,30,6),a,0,296)
        f.p(d,m,dl=.06 if i<9 else -.05,k=(-3,-3))
    f.p(E(0,296,172),BODY,dl=.02,k=(-16,-14))
    for i in range(24): f.flat(turn("M0,132 L0,154",15*i,0,296),BODY,dl=.13 if i>13 or i<3 else -.10,w=9)
    f.p(E(0,296,136),BODY,dl=.12,k=(-10,-9)).flat(turn(R(-7,166,14,34,6),45,0,296),"white").flat(E(0,296,97,118),(0.20,0.05,250))
    f.front().p(R(-60,178,120,15,7),"steel",k=(-5,-4)).p(R(-60,400,120,15,7),"steel",k=(-5,-4))
    f.p(R(-122,494,244,54,14),BODY,dl=.02,k=(-9,-7))
    for i in range(5): f.p(E(-80+i*40,520,11),("leaf","leaf","flame","fire","red")[i],dl=.06,k=(-3,-3),rim=1.4,mark=False)
