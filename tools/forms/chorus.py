"""大合唱"""

from form_lib import *



def draw(f):
    def face(x,y,s):
        f.p(E(x,y,70*s,76*s)+" "+E(x,y+30*s,24*s,27*s)+" "+rod(x-44*s,y-8*s,x-16*s,y-20*s,10*s)+" "+rod(x+44*s,y-8*s,x+16*s,y-20*s,10*s),"bone")
        f.p("M%g,404 C%g,%g %g,%g %g,%g C%g,%g %g,%g %g,404 Z"%(x-78*s,x-76*s,y+110*s,x-40*s,y+90*s,x,y+90*s,x+40*s,y+90*s,x+76*s,y+110*s,x+78*s),"bone")
    face(-132,212,.82); face(132,212,.82); face(0,238,1.0)
    note="M0,0 C-16,-2 -26,8 -22,18 C-16,30 6,24 8,10 L8,-44 L34,-34 L34,-50 L0,-64 Z"
    for x,y,s in ((-60,110,1.1),(20,86,1.3),(96,104,1.0),(-150,104,.9),(168,96,.8)): f.p(place(note,s,x,y),"bone")
