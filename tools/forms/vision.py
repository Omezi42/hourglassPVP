"""ヴィジョン"""

from form_lib import *

GLASS = dict(gy=372, H=106)


def draw(f):
    f.back()
    for i in range(13):
        a=-108+18*i; f.p(turn("M-13,420 L-30,130 C-34,70 34,70 30,130 L13,420 Z",a,0,300),"teal",dl=-.12 if i%2 else -.05,k=(-5,-4))
    for i in range(13):
        a=-108+18*i; f.flat(turn(E(0,122,18,22),a,0,300),"flame",dl=-.05).flat(turn(E(0,122,12,16),a,0,300),"sky",dl=-.06).flat(turn(E(0,125,6,8),a,0,300),"night")
    for i in range(9):
        a=-88+22*i; f.p(turn("M-12,380 L-24,216 C-26,176 26,176 24,216 L12,380 Z",a,0,320),"leaf",dl=-.06+.04*(i%2),k=(-4,-4),mark=False).flat(turn(E(0,212,11,13),a,0,320),"flame",dl=-.05).flat(turn(E(0,213,6,8),a,0,320),"night")
    f.two('bar',"M30,490 L30,540",12,"flame",dl=-.06).two('flat',"M30,540 L12,552 M30,540 L48,552","flame",dl=-.06,w=9)
    f.p(S("M0,84 C34,84 46,108 44,140 C42,180 56,210 84,240 C126,290 130,390 108,440 C90,490 44,506 0,506"),"night",dl=.24,k=(-15,-11)).flat(E(0,372,95,118),(0.27,0.10,265))
    f.bar("M0,84 L0,44",5,"night",dl=.2).two('flat',"M4,84 L26,46","night",dl=.24,w=5)
    for x,y in ((0,38),(-28,42),(28,42)): f.p(E(x,y,9),"sky",dl=.02,k=(-3,-3),rim=1.4)
    f.two('p',E(20,124,13,15),"white",k=(-3,-3),rim=1.4,mark=False).two('flat',E(19,126,6,8),"ink").p(G(-11,144,11,144,0,170),"flame",k=(-3,-3),rim=1.6,mark=False)
    f.front().p(R(-60,256,120,15,7),"gold",k=(-5,-4)).p(R(-60,468,120,15,7),"gold",k=(-5,-4))
