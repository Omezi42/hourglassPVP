"""予言"""

from form_lib import *



def draw(f):
    star=lambda x,y,r,q,n,o=0:G(*sum(([*polar(x,y,r if i%2==0 else q,i*180/n+o)] for i in range(2*n)),[]))
    T=lambda d:turn(d,-6,0,214)
    f.p(T(R(-92,74,184,276,18)+" "+R(-78,88,156,248,10)),"bone").p(T(star(0,200,70,30,8)),"bone").p(T(R(-50,296,100,14,7)),"bone")
    for a in range(-60,61,30): f.bar("M%g,%g L%g,%g"%(*polar(-8,214,166 if abs(a)<40 else 158,a),*polar(-8,214,200,a)),13,"bone")
    for x in (-150,150):
        for d in (-26,10,46): f.bar("M%g,%g L%g,%g"%(x*(.94),300+d*.6,x*1.24,310+d),13,"bone")
