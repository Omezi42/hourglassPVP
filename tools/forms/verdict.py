"""時の裁き(砂術)"""

from form_lib import *


def draw(f):
    T=lambda d:turn(d,9,0,96)
    f.p(R(-9,70,18,300,6),"bone").p(S("M0,356 L30,356 C36,376 60,384 84,386 L84,404 L0,404"),"bone").p(E(0,62,20),"bone").p(T("M-164,92 C-90,74 90,74 164,92 L164,104 C90,96 -90,96 -164,104 Z"),"bone")
    for sx in (-1,1):
        x,y=polar(0,96,160,90*sx+9);
        for d in (-52,52): f.bar("M%g,%g L%g,%g"%(x,y,x+d,y+112),6,"bone")
        f.p("M%g,%g L%g,%g C%g,%g %g,%g %g,%g Z"%(x-66,y+110,x+66,y+110,x+52,y+160,x-52,y+160,x-66,y+110),"bone")
