"""砂の壁"""

from form_lib import *



def draw(f):
    for i in range(4): f.p(R(-196+i*106,86,74,52,5),"bone")
    for r,y in enumerate((148,204,260,316)):
        w=98.5; xs=[-196+i*w for i in range(4)] if r%2==0 else [-196-w/2+i*w for i in range(5)]
        for x in xs: a,b=max(-196,x),min(196,x+w-9); f.p(R(a,y,b-a,47,5),"bone")
    f.p("M-206,404 C-150,372 150,372 206,404 Z","bone")
