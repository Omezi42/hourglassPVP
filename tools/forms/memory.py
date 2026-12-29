"""メモリー"""

from form_lib import *

GLASS = dict(gy=258, H=106, bulb="ball")

LEATHER = (0.40, 0.09, 40)


def draw(f):
    f.back()
    for d in ("M-60,400 L-128,548","M60,400 L128,548"): f.bar(d,24,"wood",dl=-.06)
    f.bar("M0,400 L0,520",22,"wood",dl=-.16)
    f.p(R(-196,96,392,320,24),LEATHER,k=(-15,-11)).flat(R(-196,340,392,20,0),LEATHER,dl=-.12)
    f.p(R(-70,46,140,60,14),LEATHER,dl=.03,k=(-8,-7)).p(R(-44,60,88,30,8),"sky",dl=-.16,k=(-5,-4),mark=False)
    f.p(R(104,60,56,42,8),"brass",k=(-6,-5)).p(R(-168,70,64,32,14),"brass",k=(-6,-5))
    f.bar("M150,64 L170,20",12,"brass").p(G(130,2,214,2,204,42,140,42),"gold",k=(-7,-6)).flat(G(146,12,198,12,192,32,152,32),"white",a=.75)
    f.p(E(0,256,150),"brass",k=(-12,-10)).p(E(0,256,128),"dark",k=(10,9),mark=False).flat(E(0,256,112),(0.22,0.05,150))
    for i in range(12): f.flat(turn("M0,122 L0,136",30*i+15,0,256),"brass",dl=.14,w=5)
    f.flat("M-86,196 C-66,166 -40,152 -10,148","white",w=9,a=.35)
    f.front().p(R(-46,146,92,14,7),"gold",k=(-5,-4)).p(R(-46,358,92,14,7),"gold",k=(-5,-4))
    f.two('p',E(172,390,11),"brass",k=(-3,-3),rim=1.5,mark=False).p(E(-172,122,10),"red",k=(-3,-3),rim=1.5,mark=False)
    f.p(R(-90,398,180,24,8),"brass",dl=-.04,k=(-7,-5))
