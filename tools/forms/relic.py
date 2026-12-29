"""レリック"""

from form_lib import *

GLASS = dict(gy=332, H=106, fit=0.99)

SHELLC = (0.55, 0.10, 195)


def draw(f):
    f.back()
    def feather(s,n):
        for i in range(6):
            a=-62+i*21; L=(166,172,172,168,154,130)[i]
            d="M0,-20 C%g,-34 %g,-24 %g,0 C%g,24 %g,30 0,20 Z"%(L*.5,L*.9,L,L*.9,L*.5)
            q=[(float(p)) for p in ()]; f.p(place(turn(d,a,0,0),1,40,300) if s>0 else mirx(place(turn(d,a,0,0),1,40,300),0),("gold","teal","red")[i%3],dl=n+(-.02 if i%3==1 else 0),k=(-5,-5))
    feather(-1,.02); feather(1,-.03)
    f.two('flat',"M96,196 C140,230 160,290 150,360","gold",dl=.08,w=9)
    f.p(E(0,54,54),"red",dl=.04,k=(-9,-8)).p(E(0,54,54)+" "+mirx(E(0,54,43),0),"gold",k=(-3,-3),rim=2)
    f.two('bar',"M46,160 C74,130 74,100 58,80",14,"gold",dl=-.06).two('bar',"M70,440 C96,470 92,510 66,530",14,"gold",dl=-.08)
    f.p(S("M0,124 C40,124 62,144 62,176 L0,176"),SHELLC,dl=-.08,k=(-8,-7)).p(S("M0,168 L74,168 C96,176 108,196 110,216 L0,216"),SHELLC,dl=-.02,k=(-9,-7))
    f.p(S("M0,208 L112,208 C136,300 128,420 74,482 C50,506 20,516 0,518"),SHELLC,k=(-14,-11)).flat(E(0,332,98,118),(0.25,0.08,320)).flat("M0,452 L0,516",SHELLC,dl=-.18,w=7)
    f.two('flat',E(26,146,7),"gold",dl=.05)
    f.front().p(R(-60,212,120,15,7),"gold",k=(-5,-4)).p(R(-60,430,120,15,7),"gold",k=(-5,-4))
