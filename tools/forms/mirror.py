"""ミラー"""

from form_lib import *

GLASS = dict(bulb="round", gy=286, H=140, rings="glass")


def draw(f):
    f.back().two('p',"M96,430 L128,424 L176,540 L138,540 Z","rose",dl=-.08).p(E(0,284,168,238),"rose",k=(-14,-10)).p(E(0,284,142,210),"rose",dl=-.18,k=(9,7),mark=False).p(E(0,284,134,202),"sky",dl=-.10,k=(-12,-9))
    f.flat(G(-110,166,-40,92,40,92,-134,300,-134,260),"white",a=.35).flat(G(66,120,96,142,-88,430,-112,396),"white",a=.22)
    for a in range(0,360,30):
        x,y=155*math.sin(math.radians(a)),284-224*math.cos(math.radians(a))
        if a%60: f.p(E(x,y,8),"pink",k=(-3,-2),rim=1.4,mark=False)
    f.front().p(S("M0,16 C26,40 60,36 74,62 C50,82 24,74 0,88"),"pink",k=(-6,-5)).p(R(-58,136,116,18,8),"rose",k=(-6,-4)).p(R(-60,420,120,18,8),"rose",k=(-6,-4)).p(S("M0,496 C40,498 84,512 104,540 L0,540"),"rose",dl=-.04,k=(-8,-6))
