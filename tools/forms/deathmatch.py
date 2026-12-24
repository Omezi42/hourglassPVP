"""デスマッチ"""

from form_lib import *



def draw(f):
    f.p("M-196,150 C-196,70 -90,40 0,40 C90,40 196,70 196,150 L196,170 C196,96 90,66 0,66 C-90,66 -196,96 -196,170 Z","bone")
    f.p(E(0,190,196,72)+" "+E(0,194,150,46),"bone")
    def tier(y,h,n,w0,w1,drop):
        d="M%g,%g C%g,%g %g,%g %g,%g L%g,%g C%g,%g %g,%g %g,%g Z"%(-w0,y,-w0,y+drop*1.3,w0,y+drop*1.3,w0,y,w1,y+h,w1,y+h+drop*1.3,-w1,y+h+drop*1.3,-w1,y+h)
        for i in range(n):
            a=math.radians(180-(i+.5)*180/n); x=(w0+w1)/2*math.cos(a)*.97; k=abs(math.sin(a)); q=drop*k*.97; b=(6+15*k); t=y+q+h*.24; u=y+q+h*.86
            d+=" M%g,%g L%g,%g C%g,%g %g,%g %g,%g L%g,%g Z"%(x-b,u,x-b,t+b*.8,x-b,t-b*.4,x+b,t-b*.4,x+b,t+b*.8,x+b,u)
        f.p(d,"bone")
    tier(206,76,7,196,190,74)
    f.p("M-190,300 C-186,392 186,392 190,300 L184,340 C180,424 -180,424 -184,340 Z","bone")
    for s in (-1,1): f.bar("M%d,204 L%d,120"%(s*44,-s*30),10,"bone"); f.bar("M%d,190 L%d,204"%(s*22,s*46),9,"bone")
