"""逆さ砂"""

from form_lib import *



def draw(f):
    f.p(turn(vessel(0,212,116,72),28,0,212),"bone")
    def arc(a,b,r): P=[polar(0,212,r,a+(b-a)*i/18) for i in range(19)]; return "M"+" L".join("%g,%g"%p for p in P)
    for o in (0,180):
        f.bar(arc(-34+o,52+o,172),22,"bone"); t=polar(0,212,172,80+o); u=polar(0,212,212,52+o); v=polar(0,212,130,52+o); f.p(G(*t,*u,*v),"bone")
