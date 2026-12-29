"""ツイン"""

from form_lib import *

GLASS = dict(bulb="round", gx=-76, gy=352, H=146)

COAT = (0.42, 0.11, 325)


def draw(f):
    glass=lambda cx,cy,half:G(*sum(([cx+w*.93,cy+half*(i-24)/24] for i,w in ((j,bulb_widths("round")[abs(j-24)*2]) for j in range(0,49))),[])+sum(([cx-w*.93,cy+half*(i-24)/24] for i,w in ((j,bulb_widths("round")[abs(j-24)*2]) for j in range(48,-1,-1))),[]))
    def body(cx,top,foot,s,dl):
        X=lambda v:cx+v*s
        f.p(R(X(-112),top+26,14*s,foot-top-52,5),COAT,dl=dl,k=(-4,-3)).p(R(X(98),top+26,14*s,foot-top-52,5),COAT,dl=dl-.04,k=(-4,-3))
        f.p(R(X(-124),top,248*s,34*s,14),COAT,dl=dl+.04,k=(-8,-6)).p(R(X(-124),foot-34*s,248*s,34*s,14),COAT,dl=dl+.02,k=(-8,-6))
        f.p(place("M0,-44 C30,-44 40,-10 26,0 L-26,0 C-40,-10 -30,-44 0,-44 Z",s,cx,top+4),"gold",k=(-5,-5)).p(E(cx,top-52*s,12*s),"rose",k=(-4,-4),rim=1.6)
        f.p(R(X(-62),top+30*s,124*s,16*s,7),"gold",k=(-5,-4)).p(R(X(-62),foot-46*s,124*s,16*s,7),"gold",k=(-5,-4))
    f.back()
    body(88,96,468,.94,-.05)
    f.p(glass(88,282,144),"sand",dl=-.10,k=(-10,-6)).flat("M30,170 C20,186 22,206 36,224","white",w=8,a=.5)
    f.front(); body(-76,164,540,1,.03)
