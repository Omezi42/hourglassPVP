"""ゲート"""

from form_lib import *

GLASS = dict(bulb="tube", gy=330, H=130)


def draw(f):
    f.back().p("M-196,540 L-196,190 C-196,80 -110,26 0,26 C110,26 196,80 196,190 L196,540 Z","stone",k=(-15,-10)).flat("M0,26 C110,26 196,80 196,190 L196,540 L166,540 L166,200 C166,110 90,50 0,26 Z","stone",dl=-.14)
    for a in range(-80,81,20): f.flat(turn("M0,30 L0,76",a,0,210),"stone",dl=-.22,w=4)
    for y in (260,320,380,440,500): f.two('flat',"M144,%d L194,%d"%(y,y),"stone",dl=-.22,w=4)
    f.flat("M-140,540 L-140,204 C-140,116 -76,76 0,76 C76,76 140,116 140,204 L140,540 Z","ink")
    f.front()
    for x in (-116,-82,82,116): f.p("M%d,120 L%d,120 L%d,500 L%d,528 L%d,500 Z"%(x-7,x+7,x+7,x,x-7),"iron",dl=.10,k=(-4,-3),rim=1.6)
    for y in (168,470): f.p(R(-140,y,280,16,4),"iron",dl=.12,k=(-5,-4),rim=1.6)
    f.p("M-32,24 L32,24 L22,92 L-22,92 Z","stone",dl=.09,k=(-7,-6)).p(E(0,56,12),"gold",k=(-4,-4),rim=1.5,mark=False)
