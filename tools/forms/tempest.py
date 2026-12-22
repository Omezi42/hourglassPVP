"""砂塵嵐(砂術)"""

from form_lib import *


def draw(f):
    for k in range(3):
        P=[]
        for i in range(29):
            t=i/28; a=120*k+t*330; r=26+168*t**.85; P.append((polar(0,214,r,-a),4+32*math.sin(math.pi*min(1,t*1.02))**.8*(1-.35*t)))
        for (a,w),(b,_) in zip(P,P[1:]): f.bar("M%g,%g L%g,%g"%(*a,*b),w,"bone")
    f.p(E(0,214,15),"bone")
