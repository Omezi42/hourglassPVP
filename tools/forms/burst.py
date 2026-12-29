"""バースト"""

from form_lib import *

GLASS = dict(gy=290, H=114)


def draw(f):
    star=lambda r,q,n,o:G(*sum(([*polar(0,290,r*(1.0 if i%4 else 1.16) if i%2==0 else q,i*180/n+o)] for i in range(2*n)),[]))
    f.back()
    for x,y,a,s in ((-176,60,20,1),(182,96,-30,.9),(-186,480,-20,.8),(170,500,40,1.1)): f.p(turn(place("M-26,-14 C-10,-24 14,-24 26,-10 L18,18 L2,10 L-12,20 Z",s,x,y),a,x,y),"clay",dl=-.02,k=(-6,-5)).flat(turn(place("M-18,-4 C-6,-12 10,-12 20,-2",s,x,y),a,x,y),"bone",w=5)
    f.p(star(202,132,12,0),"red",k=(-9,-8)).p(star(176,122,12,0),"fire",dl=.02,k=(-7,-6),mark=False).p(star(148,116,12,0),"flame",k=(-6,-5),mark=False)
    f.flat(E(0,290,106,130),"white",a=.9).flat(E(0,290,97,120),(0.25,0.08,330))
    for a in (28,75,118,205,250,322):
        x,y=polar(0,290,212,a); f.p(E(x,y,8),"sand",k=(-3,-3),rim=1.4)
    f.front().p("M-70,186 L-46,164 L-20,176 L0,160 L24,178 L48,162 L70,186 C44,192 -44,192 -70,186 Z","clay",k=(-5,-5)).p("M-70,398 C-40,388 40,388 70,398 L56,424 L26,412 L4,428 L-24,412 L-52,424 Z","clay",dl=-.04,k=(-5,-5))
    f.flat("M-56,182 C-20,188 20,188 56,182","bone",w=5)
