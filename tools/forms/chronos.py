"""クロノス"""

from form_lib import *

GLASS = dict(bulb="round", gy=290, H=142)


def draw(f):
    f.back().p(gear(0,290,216,24,20)+" "+mirx(E(0,290,168),0),"gold",dl=-.05,k=(-10,-9)).flat(ringp(0,290,192,186),"gold",dl=-.24)
    for i in range(12):
        a=math.radians(30*i); r=178; x,y=r*math.sin(a),290-r*math.cos(a); f.flat(turn(R(x-(3 if i%3 else 6),y-(7 if i%3 else 11),6 if i%3 else 12,14 if i%3 else 22,2),30*i,x,y),"night")
    f.p(ringp(0,290,158,144),"night",dl=.10,k=(-6,-5),mark=False)
    f.bar(turn("M-150,290 C-150,256 -84,236 0,236 C84,236 150,256 150,290",-24,0,290),10,"brass",dl=-.16,mark=False)
    f.front().p(R(-66,138,132,20,9),"gold",k=(-7,-5)).p(R(-66,422,132,20,9),"gold",k=(-7,-5))
    f.bar(turn("M-150,290 C-150,324 -84,344 0,344 C84,344 150,324 150,290",-24,0,290),12,"gold",mark=False).p(E(-137,351,19),"sky",k=(-6,-5),mark=False).p(E(137,229,13),"rose",k=(-4,-4),mark=False)
    f.p(S("M0,440 L34,440 C38,484 76,512 132,520 L140,540 L0,540"),"gold",dl=-.04,k=(-9,-7)).p(G(0,20,20,50,0,80,-20,50),"violet",dl=.1,k=(-6,-6))
