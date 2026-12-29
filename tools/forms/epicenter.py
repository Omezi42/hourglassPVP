"""爆心"""

from form_lib import *



def draw(f):
    star=lambda x,y,r,q,n,o=0:G(*sum(([*polar(x,y,(r if i%4 else r*1.2) if i%2==0 else q,i*180/n+o)] for i in range(2*n)),[]))
    f.p(star(0,212,74,36,8),"bone").p(ringp(0,212,122,104),"bone")
    for i in range(12): a=30*i; f.p("M"+" L".join("%g,%g"%polar(0,212,158,a+b) for b in (-11,-5,0,5,11))+" L"+" L".join("%g,%g"%polar(0,212,140,a+b) for b in (11,5,0,-5,-11))+" Z","bone")
    for i in range(8): a=22.5+45*i; f.p(G(*polar(0,212,204,a),*polar(0,212,170,a+6),*polar(0,212,170,a-6)),"bone")
