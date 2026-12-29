"""フューズ"""

from form_lib import *

GLASS = dict(gx=-14, gy=356, H=112)

BALL = (0.33, 0.04, 275)


def draw(f):
    f.back()
    f.flat("M70,168 C90,110 150,120 160,84 C164,66 156,54 150,46","bone",dl=-.16,w=17,mark=True).flat("M70,168 C90,110 150,120 160,84","wood",dl=.06,w=6)
    f.p(turn(R(36,146,96,54,8),32,84,172),BALL,dl=.10,k=(-10,-8))
    f.p(E(-14,356,186),BALL,k=(-20,-17)).flat("M-160,316 C-150,254 -112,212 -62,198","white",w=16,a=.6).flat("M-168,354 L-168,360","white",w=14,a=.5)
    f.flat(E(-14,356,98,122),(0.24,0.08,55))
    star=lambda r,q,n,o:G(*sum(([*polar(146,44,r if i%2==0 else q,i*180/n+o)] for i in range(2*n)),[]))
    f.p(star(50,24,8,0),"fire",k=(-4,-4)).flat(star(32,16,8,20),"flame").flat(E(146,44,9),"white")
    for x,y,r in ((196,96,7),(204,30,6),(92,12,7),(104,60,5)): f.p(E(x,y,r),"flame",k=(-2,-2),rim=1.4)
    f.front().p(R(-74,232,120,15,7),"brass",k=(-5,-4)).p(R(-74,464,120,15,7),"brass",k=(-5,-4))
