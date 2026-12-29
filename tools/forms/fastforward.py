"""早回し"""

from form_lib import *



def draw(f):
    f.p(E(-62,212,132)+" "+E(-62,212,108),"bone").bar("M-62,212 L-62,134",16,"bone").bar("M-62,212 L-8,244",16,"bone").p(E(-62,212,14),"bone")
    for i in range(4): f.bar("M%g,%g L%g,%g"%(*polar(-62,212,94,90*i),*polar(-62,212,82,90*i)),9,"bone")
    for x in (88,146): f.p("M%d,128 L%d,212 L%d,296 L%d,296 L%d,212 L%d,128 Z"%(x-8,x+48,x-8,x-38,x+14,x-38),"bone")
