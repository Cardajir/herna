"""Sounds of Zombie Squad from the npm package game-sound-effects (CC0): SFX=<package>/public/sounds python3 assets/tools/squad_sounds.py assets/sounds"""
import subprocess,numpy as np,glob,os,sys
S=os.environ['SFX'];O=sys.argv[1];R=32000
def rd(n):
    p=glob.glob(f'{S}/**/{n}.mp3',recursive=True)[0]
    return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',p,'-f','f32le','-ac','1','-ar',str(R),'-'],capture_output=True).stdout,np.float32).copy()
def cut(a,t0,t1,fade=.05):
    a=a[int(t0*R):int(t1*R)].copy();k=min(len(a),int(fade*R));a[-k:]*=np.linspace(1,0,k)**2;k=int(.002*R);a[:k]*=np.linspace(0,1,k);return a
def onset(a,t0=0):
    i=int(t0*R);b=np.abs(a[i:]);return (i+int(np.argmax(b>.25*b[:R//2].max())))/R
def pitch(a,f): return np.interp(np.arange(0,len(a)-1,f),np.arange(len(a)),a).astype(np.float32)
def thump(a,f0,f1,t,g):
    n=int(t*R);x=np.arange(n)/R;f=f1+(f0-f1)*np.exp(-x*30);w=np.sin(2*np.pi*np.cumsum(f)/R)*np.exp(-x*(5/t))*g
    o=np.zeros(max(n,len(a)),np.float32);o[:len(a)]+=a/np.abs(a).max()*.8;o[:n]+=w;return np.tanh(o*1.3)
def wr(n,a,peak=.89):
    a=a/np.abs(a).max()*peak
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ac','1','-ar',str(R),'-i','-','-c:a','libvorbis','-q:a','3',f'{O}/{n}.ogg'],input=a.astype('<f4').tobytes(),check=True)
g3=rd('gunshot-3');g4=rd('gunshot-4');g2=rd('gunshot-2')
for n,a,t in (('shot_a',g3,0),('shot_b',g3,.65),('shot_c',g4,.25),('shot_d',g4,1.1)):
    o=max(0,onset(a,t)-.003);wr(n,thump(cut(a,o,o+.2,.12),170,70,.11,.55))
o=max(0,onset(g2)-.003);wr('shotgun',thump(pitch(cut(g2,o,o+.3,.15),.72),130,45,.28,1.0))
o=max(0,onset(g4,1.5)-.003);wr('rail',thump(pitch(cut(g4,o,o+.35,.2),.55),900,90,.25,.5))
for i,n in enumerate(['explosionCrunch_002','explosionCrunch_004','lowFrequency_explosion_000']): a=rd(n);wr('boom_%s'%'abc'[i],thump(cut(a,0,min(1.5,len(a)/R),.6),110,32,.7,.8))
for i in range(1,6): wr('groan_%s'%'abcde'[i-1],cut(rd(f'zombie-{i}'),0,1.5,.3))
wr('roar_a',pitch(cut(rd('roar-1'),0,2.2,.5),.8));wr('roar_b',pitch(cut(rd('roar-3'),0,2.6,.5),.78))
for i in range(1,6): wr('splat_%s'%'abcde'[i-1],cut(rd(f'squish-{i}'),0,.35,.1))
wr('siren',cut(rd('siren-1'),0,2.6,.6));wr('zap',cut(rd('electric-1'),2.45,2.95,.25));j=cut(rd('airplane-1'),2.0,4.4,1.2);j[:int(.7*R)]*=np.linspace(0,1,int(.7*R))**2;wr('jet',j)
wr('reload',cut(rd('reload-1'),0,.49,.05));wr('thunder',cut(rd('thunder-1'),0,3.2,1.2));wr('flame',cut(rd('thrusterFire_000'),0,1.2,.5))
