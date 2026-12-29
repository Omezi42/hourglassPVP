"""果たし合い"""

from form_lib import *



def draw(f):
    def sword(a): 
        T=lambda d:turn(d,a,0,200); f.p(T("M-15,40 L0,2 L15,40 L15,262 L4,262 L4,60 L-4,60 L-4,262 L-15,262 Z"),"bone").p(T(R(-52,270,104,20,9)),"bone").p(T(R(-11,296,22,66,6)),"bone").p(T(E(0,380,17)),"bone")
    sword(38); sword(-38)
    for x,y,s in ((0,40,1),(-150,214,.7),(150,214,.7)): f.p(place("M0,-28 C4,-8 8,-4 28,0 C8,4 4,8 0,28 C-4,8 -8,4 -28,0 C-8,-4 -4,-8 0,-28",s,x,y),"bone")
