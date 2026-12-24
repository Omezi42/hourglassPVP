"""写し砂"""

from form_lib import *



def draw(f):
    f.p(vessel(-78,190,162,98),"bone")
    v=vessel(92,226,162,98); parts=v.split(" M")
    f.flat("M12,356 C12,280 78,270 80,226 C78,182 12,172 12,96 M172,96 C172,172 106,182 104,226 C106,270 172,280 172,356","bone",w=11,mark=True).bar("M44,74 L184,74",17,"bone").bar("M0,378 L184,378",17,"bone")
