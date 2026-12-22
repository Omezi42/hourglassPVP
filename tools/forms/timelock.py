"""タイムロック(砂術)"""

from form_lib import *


def draw(f):
    f.p("M-82,196 L-82,130 C-82,18 82,18 82,130 L82,196 L46,196 L46,132 C46,68 -46,68 -46,132 L-46,196 Z","bone").p(R(-130,186,260,214,30)+" "+mirx(E(0,293,78),0),"bone")
    f.p(E(0,293,12),"bone").bar("M0,293 L0,240",13,"bone").bar("M0,293 L36,314",13,"bone")
    for i in range(12): f.bar("M%g,%g L%g,%g"%(*polar(0,293,66,30*i),*polar(0,293,68,30*i)),7,"bone")
