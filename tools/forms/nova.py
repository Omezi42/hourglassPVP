"""ノヴァ"""

from form_lib import *

GLASS = dict(gy=298, H=104)


def draw(f):
    def star5(R1,r,c):
        p=[polar(0,296,R1 if i%2==0 else r,36*i) for i in range(10)]; d=""
        for i in range(0,10,2):
            a,b,e=p[i-1],p[i],p[(i+1)%10]; t=1-c; q=(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t); s=(e[0]+(b[0]-e[0])*t,e[1]+(b[1]-e[1])*t)
            d+=("M" if i==0 else "L")+"%g,%g C%g,%g %g,%g %g,%g L%g,%g "%(*q,*b,*b,*s,*e)
        return d+"Z"
    f.back()
    f.p(star5(224,132,.16),"violet",dl=.02,k=(-14,-12)).p(star5(196,118,.14),"violet",dl=.16,k=(-9,-8),mark=False).flat(star5(168,106,.12),"pink",dl=.10)
    f.flat(E(0,298,98,114),(0.27,0.10,305))
    for x,y,s in ((-150,104,1.1),(156,110,.9),(-190,400,.8),(188,424,1),(-6,500,.8),(96,50,.6)): f.p(place("M0,-28 C4,-8 8,-4 28,0 C8,4 4,8 0,28 C-4,8 -8,4 -28,0 C-8,-4 -4,-8 0,-28",s,x,y),"flame",dl=.05,k=(-3,-3),rim=1.6)
    f.front().p(R(-60,180,120,15,7),"gold",k=(-5,-4)).p(R(-60,398,120,15,7),"gold",k=(-5,-4))
