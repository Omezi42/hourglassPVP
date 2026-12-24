"""カリヨン"""

from form_lib import *

GLASS = dict(gy=346, H=104)

WOOD2 = (0.40, 0.06, 285)


def draw(f):
    bell="M-6,-30 C-24,-26 -26,0 -34,18 L34,18 C26,0 24,-26 6,-30 Z"
    f.back()
    f.p(S("M0,-2 C10,40 60,80 120,104 L116,124 L0,124"),"night",dl=.22,k=(-10,-8)).p(R(-108,122,216,426,4),WOOD2,k=(-12,-9))
    f.p("M-38,196 L-38,152 C-38,126 38,126 38,152 L38,196 Z",(0.24,0.06,290),k=(5,4),mark=False)
    f.flat(S("M0,218 C70,218 92,246 92,290 L92,476 L0,476"),(0.24,0.06,290))
    for y,n in ((214,0),(328,.03),(442,.0)): f.bar("M-206,%d L-96,%d"%(y,y),15,"wood",dl=.04).bar("M96,%d L206,%d"%(y,y),15,"wood",dl=-.02)
    for y,s in ((262,1.02),(378,1.14),(494,1.28)):
        for x in (-160,160): f.flat("M%d,%g L%d,%g"%(x,y-46,x,y-24*s),"iron",dl=.1,w=6,mark=True); f.p(E(x,y+20*s,8*s),"brass",dl=-.18,k=(-2,-2),rim=1.6).p(place(bell,s,x,y),"gold",dl=0 if x<0 else -.05,k=(-7,-5)).flat("M%g,%g L%g,%g"%(x-26*s,y+7*s,x+26*s,y+7*s),"gold",dl=-.2,w=5)
    f.p(E(0,190,7),"brass",dl=-.18,k=(-2,-2),mark=False).p(place(bell,.9,0,170),"gold",k=(-6,-5),mark=False)
    f.p(R(-124,528,248,22,5),WOOD2,dl=.05,k=(-8,-6))
    f.front().p(R(-60,232,120,15,7),"gold",k=(-5,-4)).p(R(-60,448,120,15,7),"gold",k=(-5,-4))
