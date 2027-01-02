"""Textures for the effects of Zombie Squad: python3 assets/tools/squad_fx.py assets/textures
fx_atlas.png: soft glow, fire, smoke, spark (white, shape in alpha); fx_splat.png: blood splashes and a scorch mark"""
import sys,numpy as np
from PIL import Image
O=sys.argv[1]; N=128
def noise(n,seed,octs=5,base=4):
    r=np.random.default_rng(seed);a=np.zeros((n,n));amp=1
    for o in range(octs):
        c=base*2**o;g=(r.random((c,c))*255).astype(np.uint8);a+=amp*np.asarray(Image.fromarray(g).resize((n,n),Image.BICUBIC),float)/255;amp*=.55
    return (a-a.min())/(a.max()-a.min())
y,x=np.mgrid[0:N,0:N]/(N-1)*2-1; d=np.hypot(x,y)
ss=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
glow=np.clip(1-d,0,1)**2.2
n1=noise(N,3);fire=ss(.12,.6,(1-d)*1.05+(n1-.5)*1.05)*ss(1,.72,d); fl=.35+.65*ss(.2,1.1,(1-d)+(n1-.4))
n2=noise(N,8);smoke=ss(.05,.75,(1-d)*1.05+(n2-.5)*.9)*ss(1,.7,d)*.9; sl=.55+.45*np.clip(n2*.8+(-y)*.35+.1,0,1)
spark=np.clip(1-np.abs(x)*3.2,0,1)**1.5*np.clip(1-np.abs(y),0,1)**.7
A=np.zeros((N,N*4,4))
for i,(l,a) in enumerate(((np.ones_like(d),glow),(fl,fire),(sl,smoke),(np.ones_like(d),spark))): A[:,i*N:(i+1)*N,:3]=l[...,None];A[:,i*N:(i+1)*N,3]=a
Image.fromarray((A*255).clip(0,255).astype(np.uint8)).save(O+'/fx_atlas.png')
M=256;S=np.zeros((M,M*4,4));yy,xx=np.mgrid[0:M,0:M]/(M-1)*2-1
for k in range(3):
    r=np.random.default_rng(20+k);f=np.zeros((M,M));n=noise(M,40+k,4,5)
    def blob(cx,cy,rad,sq=1,an=0):
        dx,dy=xx-cx,yy-cy;u=dx*np.cos(an)+dy*np.sin(an);v=-dx*np.sin(an)+dy*np.cos(an);return np.clip(1.5-np.hypot(u/sq,v)/rad,0,1.5)
    f=np.maximum(f,blob(0,0,.34))
    for _ in range(9):
        a=r.random()*6.283;q=.18+r.random()*.3;f=np.maximum(f,blob(np.cos(a)*q,np.sin(a)*q,.07+r.random()*.12,1.6,a))
    for _ in range(26):
        a=r.random()*6.283;q=.45+r.random()*.45;f=np.maximum(f,blob(np.cos(a)*q,np.sin(a)*q,.012+r.random()*.035,1+r.random()*2,a))
    al=ss(.42,.62,f+(n-.5)*.35);S[:,k*M:(k+1)*M,:3]=np.array([.27,.018,.014])*(.55+.6*n[...,None]);S[:,k*M:(k+1)*M,3]=al*.9
dd=np.hypot(xx,yy);n=noise(M,77,5,5);S[:,3*M:,:3]=.025;S[:,3*M:,3]=ss(.1,.8,(1-dd)*1.1+(n-.5)*.7)*ss(1,.8,dd)*.85
Image.fromarray((S*255).clip(0,255).astype(np.uint8)).save(O+'/fx_splat.png')
