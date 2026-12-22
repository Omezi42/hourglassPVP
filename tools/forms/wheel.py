"""ホイール"""

from form_lib import *

GLASS = dict(bulb="round", H=140)


def draw(f):
    f.back().p(ringp(0,300,214,172),"wood",dl=-.06,k=(-10,-9)).p(ringp(0,300,216,204),"iron",dl=.05,k=(-4,-4),mark=False)
    for i in range(10): f.p(turn(R(-13,96,26,204,4),36*i,0,300),"wood",dl=-.0,k=(-5,-4))
    f.p(E(0,300,106),"wood",dl=-.12,k=(-9,-8)).flat(E(0,300,92),"dark",dl=-.12)
    for i in range(10): a=math.radians(36*i+18); f.p(E(192*math.sin(a),300-192*math.cos(a),7),"brass",k=(-3,-2),rim=1.4,mark=False)
    f.front().p(R(-66,146,132,20,9),"brass",k=(-6,-4)).p(R(-66,436,132,20,9),"brass",k=(-6,-4))
