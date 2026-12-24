"""パラレル"""

from form_lib import *



def draw(f):
    for x,h in ((0,176),(-104,120),(104,120),(-170,78),(170,78)): f.p(vessel(x,208,h,h*(.5 if x==0 else .40)),"bone")
    f.bar("M-120,392 L120,392",9,"bone").bar("M-120,24 L120,24",9,"bone")
