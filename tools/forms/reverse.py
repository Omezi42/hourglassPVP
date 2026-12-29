"""時の逆流"""

from form_lib import *



def draw(f):
    f.p(E(0,218,112)+" "+E(0,218,92),"bone").bar("M0,218 L0,152",15,"bone").bar("M0,218 L-46,240",15,"bone").p(E(0,218,13),"bone")
    for i in range(12):
        if i%3==0: f.bar("M%g,%g L%g,%g"%(*polar(0,218,80,30*i),*polar(0,218,70,30*i)),9,"bone")
    P=[polar(0,218,158,a) for a in range(-40,231,9)]; f.bar("M"+" L".join("%g,%g"%p for p in P),24,"bone")
    a,b,c=polar(0,218,158,-74),polar(0,218,202,-40),polar(0,218,112,-42); f.p(G(*a,*b,*c),"bone")
