"""ウェル"""

from form_lib import *

GLASS = dict(bulb="box", gy=300, H=140)


def draw(f):
    f.back().two('p',R(118,130,22,300,4),"wood",dl=-.03).flat(R(-118,150,236,300,4),"night",a=.0)
    f.p(R(-132,150,264,16,6),"wood",dl=.03).p(E(0,158,26,17),"dark",k=(-5,-4))
    f.front().p("M0,26 L194,132 L168,158 L0,66 L-168,158 L-194,132 Z","clay",k=(-8,-9)).flat("M0,26 L194,132 L168,158 L0,66 Z","clay",dl=-.13).flat("M-40,48 L-30,76 M-84,72 L-72,102 M-128,96 L-114,128 M40,48 L30,76 M84,72 L72,102 M128,96 L114,128","clay",dl=-.2,w=4)
    f.p(S("M0,424 L172,424 L182,540 L0,540"),"stone",k=(-12,-8)).p(R(-186,412,372,28,10),"stone",dl=.06,k=(-10,-6))
    for r,y in enumerate((448,480,512)):
        for x in range(-180,170,60): f.flat("M%d,%d L%d,%d"%(x+(r%2)*30+8,y,x+(r%2)*30+8,y+24),"stone",dl=-.2,w=4)
        f.flat("M-176,%d L176,%d"%(y+28,y+28),"stone",dl=-.2,w=4) if r<2 else 0
