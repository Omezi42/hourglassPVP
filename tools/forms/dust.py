"""ダスト"""

from form_lib import *

GLASS = dict(bulb="ball", gy=350, H=122)

FLUFF = (0.74, 0.035, 335)


def fluffy(points, puff):
    """点をめぐる輪郭。点と点のあいだを、外へふくらむ綿の房でつなぐ。"""
    cx=sum(x for x,_ in points)/len(points); cy=sum(y for _,y in points)/len(points)
    d="M%g,%g"%points[0]
    for (a,b),(c,e) in zip(points,points[1:]+points[:1]):
        push=lambda x,y,s:(x+(x-cx)*s,y+(y-cy)*s)
        d+=" C%.1f,%.1f %.1f,%.1f %g,%g"%(*push(a,b,puff),*push(c,e,puff),c,e)
    return d+" Z"


def draw(f):
    ring=[polar(0,308,176 if i%2 else 164,i*30+8) for i in range(12)]
    f.back().p(fluffy([(x*1.02,y+6) for x,y in ring],.34),FLUFF,dl=-.05,k=(-14,-12))
    f.p(fluffy([polar(0,300,132 if i%2 else 124,i*36+4) for i in range(10)],.30),FLUFF,dl=.03,k=(-12,-11)).flat(E(0,350,96,130),"night",dl=.03)
    for x,y in ((-150,250),(156,280),(-160,372),(158,392),(-112,166),(116,176)): f.flat("M%d,%d C%d,%d %d,%d %d,%d"%(x-14,y,x-8,y-14,x+8,y-14,x+14,y),FLUFF,dl=-.14,w=4)
    f.two('p',E(48,168,27,31),"white",k=(-4,-4),rim=1.5,mark=False).flat(E(-40,174,14,18),"ink").flat(E(54,174,14,18),"ink").flat(E(-45,167,5),"white").flat(E(49,167,5),"white")
    f.front().p("M-78,240 C-92,216 -60,204 -46,218 C-40,196 -8,196 0,214 C10,194 42,196 46,218 C62,204 92,218 78,240 C60,250 30,246 0,248 C-30,246 -60,250 -78,240 Z",FLUFF,dl=.05,k=(-5,-5))
    f.p("M-196,520 C-218,484 -176,456 -146,474 C-140,440 -86,432 -72,462 C-54,436 -8,438 0,464 C14,436 62,436 74,462 C92,432 142,442 148,476 C184,458 216,488 196,520 C186,546 150,544 136,532 C112,550 76,548 62,534 C38,550 -24,550 -44,534 C-66,550 -112,548 -130,532 C-150,546 -186,544 -196,520 Z",FLUFF,dl=.0,k=(-9,-9))
    f.flat("M-146,474 C-138,476 -130,484 -128,494 M-72,462 C-64,466 -58,474 -56,484 M74,462 C68,466 62,472 60,482 M148,476 C140,478 134,484 132,494",FLUFF,dl=-.14,w=4)
    for x,y,r in ((-200,120,11),(-174,84,7),(192,96,12),(210,146,6)): f.p(E(x,y,r),FLUFF,dl=.02,k=(-2,-2),rim=1.4)
