"""フロスト(砂術)"""

from form_lib import *


def draw(f):
    for i in range(6):
        a=60*i; g=lambda r,o=0:polar(*polar(0,212,r,a),abs(o),a+(48 if o>0 else -48)) if o else polar(0,212,r,a)
        f.bar("M0,212 L%g,%g"%g(166),20,"bone")
        for r,l in ((70,46),(114,40)):
            for s in (1,-1): f.bar("M%g,%g L%g,%g"%(*g(r),*g(r,l*s)),14,"bone")
    f.p(G(*sum((list(polar(0,212,34,60*i)) for i in range(6)),[])),"bone")
