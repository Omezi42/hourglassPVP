"""砂王の呼び声"""

from form_lib import *



def draw(f):
    f.p("M-120,176 L-150,64 L-78,110 L0,34 L78,110 L150,64 L120,176 Z","bone").p(R(-122,186,244,26,8),"bone").p(E(-152,52,13),"bone").p(E(152,52,13),"bone").p(E(0,22,14),"bone")
    for x,h in ((-132,64),(0,72),(132,64)): f.p(vessel(x,402-h,h,h*.62),"bone")
