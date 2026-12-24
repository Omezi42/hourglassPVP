"""サイクル"""

from form_lib import *

GLASS = dict(gy=246, H=100)


def draw(f):
    f.back()
    f.bar("M-6,250 L-128,540",22,"night",dl=.10).bar("M6,250 L128,540",22,"night",dl=.04)
    f.p(ringp(0,246,186,170),"violet",dl=.04,k=(-5,-5)).p(ringp(0,246,134,122),"violet",dl=-.04,k=(-4,-4))
    for i in range(8):
        a=22.5+45*i; f.flat(turn("M0,64 L0,124",a,0,246),"violet",dl=.06,w=8,mark=True); f.flat(turn("M0,112 L-26,72 M0,112 L26,72",a,0,246),"violet",dl=-.02,w=5,mark=True)
    f.p(E(0,246,112),(0.27,0.10,295)).flat(ringp(0,246,112,103),"gold")
    for i in range(8):
        x,y=polar(0,246,180,22.5+45*i); m=("red","flame","leaf","sky","pink","teal","fire","moss")[i]
        f.flat("M%g,%g L%g,%g"%(x,y,x,y+12),"night",dl=.1,w=6,mark=True)
        f.p("M%g,%g C%g,%g %g,%g %g,%g L%g,%g C%g,%g %g,%g %g,%g Z"%(x-26,y+22,x-22,y+2,x+22,y+2,x+26,y+22,x+24,y+40,x+18,y+54,x-18,y+54,x-24,y+40),m,k=(-5,-5),rim=2.2).flat("M%g,%g L%g,%g"%(x-20,y+27,x+20,y+27),"white",w=8,a=.8)
    f.front().p(R(-60,132,120,15,7),"gold",k=(-5,-4)).p(R(-60,346,120,15,7),"gold",k=(-5,-4)).p(R(-168,526,336,26,8),"night",dl=.08,k=(-8,-6))
