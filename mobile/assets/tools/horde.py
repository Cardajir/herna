"""The people of Zombie Squad: soldiers, six kinds of zombies and three bosses from Microsoft Rocketbox.
Every clip is baked into vertex positions (one row of a texture per frame, see scripts/horde.gdshader), so
hundreds of them cost one draw call per kind. Writes raw arrays to /tmp/out/horde, then run
godot --headless --path . --script res://assets/tools/horde_pack.gd
Usage: ROCKETBOX=<Assets folder> python3 assets/tools/horde.py [name ...]"""
import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from crowd import *
OUT='/tmp/out/horde/'; os.makedirs(OUT,exist_ok=True)
X='all_animations_max_motextr_xy/'; ST='all_animations_max_motextr_static/'
H=512
# ---------------------------------------------------------------- bodies
def grow(rest,par,S):
    """longer bones: the rest skeleton with every child pushed out by the scale of its parent"""
    out={}
    for b in KEEP:
        p=par[b]
        while p and p not in KEEP: p=par[p]
        if not p: out[b]=rest[b].copy(); continue
        off=(rest[p].inverted()@rest[b]).translation; s=S.get(p,(1,1,1))
        t=out[p]@Vector((off[0]*s[0],off[1]*s[1],off[2]*s[2])); m=rest[b].copy(); m.translation=t; out[b]=m
    return out
def skin2(co,w,rest,M,S):
    n=len(co); h=np.c_[co,np.ones(n)]; out=np.zeros((n,3))
    for j,b in enumerate(KEEP):
        s=S.get(b,(1,1,1)); T=np.array(M[b]@Matrix.Diagonal((*s,1))@rest[b].inverted()); out+=w[:,j:j+1]*(h@T.T)[:,:3]
    return out
def both(**k):
    d={}
    for n,v in k.items():
        n=n.replace('_',' ')
        for q in ([n] if n.split()[0] in('Spine','Spine1','Spine2','Neck','Head','Pelvis') else ['L '+n,'R '+n]): d['Bip01 '+q]=v
    return d
HULK=both(Spine1=(1.05,1.35,1.35),Spine2=(1.05,1.6,1.5),Clavicle=(1.45,1.7,1.7),UpperArm=(1.12,1.95,1.95),Forearm=(1.12,2.1,2.1),Hand=(1.5,1.7,1.7),Thigh=(.95,1.4,1.4),Calf=(.95,1.35,1.35),Foot=(1.2,1.2,1.2),Spine=(1,1.25,1.3),Head=(.95,.95,.95),Neck=(.8,1.5,1.5))
ARM={**both(Spine2=(1.05,1.35,1.3),Clavicle=(1.2,1.4,1.4),Thigh=(1,1.15,1.15),Calf=(1,1.15,1.15)),'Bip01 R UpperArm':(1.3,2.3,2.3),'Bip01 R Forearm':(1.25,2.9,2.9),'Bip01 R Hand':(2.1,2.4,2.4),'Bip01 R Clavicle':(1.6,2.1,2.1)}
FAT=both(Spine=(1,1.7,1.5),Spine1=(1,2.0,1.65),Spine2=(1,1.55,1.35),Thigh=(.95,1.35,1.3),UpperArm=(1,1.3,1.3),Pelvis=(1,1.35,1.3))
THIN=both(Spine1=(1,.9,.9),UpperArm=(1.05,.85,.85),Forearm=(1.12,.85,.85),Hand=(1.25,1.1,1.1),Thigh=(1,.9,.9))
# ---------------------------------------------------------------- paint
def blobs(n,seed,count,lo,hi):
    r=np.random.default_rng(seed); y,x=np.mgrid[0:n,0:n]; a=np.zeros((n,n),np.float32)
    for _ in range(count):
        cx,cy,rad=r.random()*n,r.random()*n,n*(lo+(hi-lo)*r.random()); a=np.maximum(a,np.clip(1-np.hypot(x-cx,y-cy)/rad,0,1))
    return a
def zed(seed,glow=0,skin=None,cloth=None,gain=1.0):
    """dead skin and blood from crowd.py; glow = number of glowing sores, kept in the alpha channel"""
    def f(m,im):
        z=np.asarray(zombie(m,im,seed),np.float32)/255; rgb=np.clip(z[...,:3]*gain,0,1)
        if skin is not None:
            o=np.asarray(im,np.float32)/255; r,b=o[...,0],o[...,2]; k=np.clip((r-b)*6-.35,0,1)[...,None] if m!='head' else np.ones_like(z[...,:1])*.8
            rgb=rgb*(1-k)+rgb*np.array(skin)*k
        if cloth is not None and m!='head': rgb=rgb*np.array(cloth)
        g=np.zeros(rgb.shape[:2],np.float32)
        if glow:
            g=blobs(rgb.shape[0],seed+5,glow if m!='head' else max(3,glow//8),.012,.04); rim=np.clip(g*3,0,1)[...,None]
            rgb=rgb*(1-.55*rim)+np.array([.25,.42,.05])*.55*rim; g=np.clip(g*1.7-.25,0,1)
        return Image.fromarray((np.clip(np.dstack([rgb,g]),0,1)*255).astype(np.uint8))
    return f
def army(m,im):
    a=np.asarray(mil(m,im).convert('RGBA'),np.float32); a[...,3]=0
    if m!='head': a[...,:3]=np.clip(a[...,:3]*np.array([.92,1.0,.80]),0,255)
    return Image.fromarray(a.astype(np.uint8))
# ---------------------------------------------------------------- poses
def turn(m,ang,ax='X',at=(0,0,0)):
    T=Matrix.Translation(at)@Matrix.Rotation(ang,4,ax)@Matrix.Translation(-Vector(at))
    for k in m: m[k]=T@m[k]
def limb(m,par,a,b,c,d1,d2,mix):
    aim(m,par,'Bip01 '+a,'Bip01 '+b,d1,mix); aim(m,par,'Bip01 '+b,'Bip01 '+c,d2,mix)
def fall(back,wild=1.0):
    def f(m,par,t):
        k=min(1,t*2.2); s=1 if back else -1
        for sd,x in (('R',-1),('L',1)):
            if back: limb(m,par,sd+' UpperArm',sd+' Forearm',sd+' Hand',(x*.9,-.35,.25),(x*.55,-.6,.5+.3*x),k*wild)
            else: limb(m,par,sd+' UpperArm',sd+' Forearm',sd+' Hand',(x*.45,-.5,.7),(x*-.1,-.45,.9),k*wild)
            kn=math.sin(min(1,t*1.25)*math.pi)
            limb(m,par,sd+' Thigh',sd+' Calf',sd+' Foot',(x*.22,-.15-.55*kn*(1 if x>0 else .55),-1),(x*.12,.15+.75*kn,-1),k)
        aim(m,par,'Bip01 Neck','Bip01 Head',(.15,-.25+.5*t*s,1),k)
        turn(m,(-1 if back else 1)*math.radians(87)*min(1,t*1.12)**2.0,'X')
        turn(m,math.radians(14)*t,'Z')
    return f
def reach(a,b,low=0):
    g=z_reach(a,b)
    return g
def hulk_walk(m,par,t):
    s=math.sin(t*2*math.pi)
    for k in ['Bip01 Spine1']: pass
    for sd,x in (('R',-1),('L',1)):
        limb(m,par,sd+' UpperArm',sd+' Forearm',sd+' Hand',(x*.72,-.25-.35*s*x,-.75),(x*.18,-.62-.25*s*x,-.72),1)
    aim(m,par,'Bip01 Neck','Bip01 Head',(0,-.5,1))
def slam(m,par,t):
    """both fists up, a beat of warning, down"""
    up=min(1,t/.45); dn=max(0,min(1,(t-.58)/.14)); up=up*up*(3-2*up)
    for sd,x in (('R',-1),('L',1)):
        d1=Vector((x*.5,-.35,-.8)).lerp(Vector((x*.35,.1,1)),up).lerp(Vector((x*.3,-.85,-.62)),dn); d2=Vector((x*.1,-.7,-.5)).lerp(Vector((x*-.25,.15,1)),up).lerp(Vector((x*.0,-.75,-.85)),dn)
        limb(m,par,sd+' UpperArm',sd+' Forearm',sd+' Hand',d1,d2,1)
    lean=math.radians(-9*up+34*dn); hip=m['Bip01 Spine'].translation.copy()
    T=Matrix.Translation(hip)@Matrix.Rotation(lean,4,'X')@Matrix.Translation(-hip)
    for k in ['Bip01 Spine']+kids('Bip01 Spine',par): m[k]=T@m[k]
def roar(m,par,t):
    s=math.sin(min(1,t*1.6)*math.pi/2) if t<.75 else max(0,(1-t)/.25); q=math.sin(t*40)*.05
    for sd,x in (('R',-1),('L',1)): limb(m,par,sd+' UpperArm',sd+' Forearm',sd+' Hand',Vector((x*.5,-.2,-.8)).lerp(Vector((x*1,.15,-.1+q)),s),Vector((x*.2,-.6,-.6)).lerp(Vector((x*.55,-.55,.35+q)),s),1)
    hip=m['Bip01 Spine'].translation.copy(); T=Matrix.Translation(hip)@Matrix.Rotation(math.radians(-14*s),4,'X')@Matrix.Translation(-hip)
    for k in ['Bip01 Spine']+kids('Bip01 Spine',par): m[k]=T@m[k]
    aim(m,par,'Bip01 Neck','Bip01 Head',(q,-.1+.6*s,1))
def spit(m,par,t):
    s=math.sin(t*math.pi); hip=m['Bip01 Spine'].translation.copy(); a=math.radians(-22*math.sin(min(1,t*2)*math.pi)+30*max(0,math.sin((t-.45)/.55*math.pi)) if t>.45 else -22*math.sin(min(1,t*2)*math.pi))
    for sd,x in (('R',-1),('L',1)): limb(m,par,sd+' UpperArm',sd+' Forearm',sd+' Hand',(x*.7,.3*s-.2,-.7),(x*.5,-.3,-.7),1)
    T=Matrix.Translation(hip)@Matrix.Rotation(a,4,'X')@Matrix.Translation(-hip)
    for k in ['Bip01 Spine']+kids('Bip01 Spine',par): m[k]=T@m[k]
# ---------------------------------------------------------------- the rifle
def box(x0,x1,y,z0,z1,slope=0):
    v=[(x0,-y,z0+slope),(x0,y,z0+slope),(x0,y,z1),(x0,-y,z1),(x1,-y,z0),(x1,y,z0),(x1,y,z1),(x1,-y,z1)]
    f=[(0,2,1),(0,3,2),(4,5,6),(4,6,7),(0,1,5),(0,5,4),(3,7,6),(3,6,2),(1,2,6),(1,6,5),(0,4,7),(0,7,3)]
    return v,f
def carbine():
    V=[];F=[]
    for p in [(-.06,.20,.024,-.035,.045),(.20,.46,.022,-.022,.032),(.46,.66,.010,-.006,.014),(.62,.68,.015,-.011,.019),(-.30,-.06,.018,-.04,.035,-.05),(.05,.12,.017,-.20,-.03),(-.05,0,.016,-.13,-.03),(0,.13,.018,.055,.095),(.40,.42,.008,.03,.085)]:
        v,f=box(*p[:5],slope=p[5] if len(p)>5 else 0); d=len(V); V+=v; F+=[tuple(i+d for i in t) for t in f]
    return np.array(V,float),np.array(F)
# ---------------------------------------------------------------- bake
def bake(name,path,paint,clips,near,far,S={},drop=('opacity',),gun=False,shadow=.75):
    """clips: [[clip, source animation, first frame, number of frames or 0 for the whole loop, pose, loop], ...]"""
    src={c[1]:anim(c[1]) for c in clips}
    td=path+'/Textures'; ob,rest,par=avatar(f'{path}/Export/{path.split("/")[-1]}.fbx',td,near)
    A=atlas(ob,td,drop,H,paint); glow=A.getchannel('A').copy(); A.putalpha(255); A=shade(A,bake_ao(ob,A.size),shadow)
    if gun:
        px=A.load()
        for y in range(12):
            for x in range(12): px[x,y]=(34,35,37,255)
    A.putalpha(glow.point(lambda a:128+a//2)); A.save(OUT+name+'.webp',quality=88)  # never fully clear: webp drops the colour there
    full=ob.data.copy(); R2=grow(rest,par,S); MM={k:retarget(s,R2,par,'static' not in k) for k,s in src.items()}
    for lod,tris in (('',near),('_far',far)):
        if not tris: continue
        ob.data=full.copy(); ob.data.materials.clear(); decimate(ob,tris); ob.data.calc_loop_triangles(); me=ob.data
        co=np.array([v.co[:] for v in me.vertices]); w=weights(ob)
        tri=np.array([t.vertices[:] for t in me.loop_triangles]); lp=np.array([t.loops[:] for t in me.loop_triangles])
        uv=np.array([u.uv[:] for u in me.uv_layers[0].data])[lp]
        gv0=None
        if gun and lod=='' or gun: gv0,gt=carbine(); nb=len(co)
        rows=[];nrows=[];meta={}
        for clip,an,start,count,pose,loop in clips:
            M=MM[an]; L=len(M)-1; n=count; meta[clip]=[len(rows),n,loop]
            for i in range(n):
                f=int(round(i*L/n)) if loop else start
                m={k:v.copy() for k,v in M[f%len(M)].items()}; t=i/n if loop else i/(n-1)
                if pose: pose(m,par,t)
                v=skin2(co,w,rest,m,S); T=tri
                if clip.startswith('die') or clip in('slam','roar','spit'): v[:,2]-=np.percentile(v[:,2],.6)
                if gun:
                    rh=np.array(m['Bip01 R Hand'].translation); lh=np.array(m['Bip01 L Hand'].translation)
                    if clip.startswith('die'): fw=np.array(m['Bip01 R Hand'].to_3x3()@Vector((1,0,0)))
                    else: fw=(lh-rh)*np.array([.3,1,.35])+np.array([0,-.35,.02])
                    fw/=np.linalg.norm(fw); sd=np.cross(fw,[0,0,1.]); sd/=np.linalg.norm(sd)+1e-6; up=np.cross(sd,fw)
                    g=rh+np.array([0,-.06,.06])+np.outer(gv0[:,0]*1.12,fw)+np.outer(gv0[:,1]*1.3,sd)+np.outer(gv0[:,2]*1.12,up); v=np.r_[v,g]; T=np.r_[tri,gt+nb]
                fn=np.cross(v[T[:,1]]-v[T[:,0]],v[T[:,2]]-v[T[:,0]]); N=np.zeros_like(v)
                for c in range(3): np.add.at(N,T[:,c],fn)
                N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9; rows.append(v); nrows.append(N)
        U=uv
        if gun: U=np.r_[uv,np.full((len(gt),3,2),0.)+np.array([5/(H*2),1-5/A.height])]
        key=np.c_[T.reshape(-1),np.round(U.reshape(-1,2)*4096)]; un,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True)
        sel=T.reshape(-1)[ix]; P=np.array(rows)[:,sel]; NN=np.array(nrows)[:,sel]; UU=U.reshape(-1,2)[ix]; I=inv.reshape(-1,3)
        conv=lambda a:np.stack([a[...,0],a[...,2],-a[...,1]],-1).astype('<f4')
        with open(OUT+name+lod+'.bin','wb') as f:
            f.write(conv(P).tobytes()); f.write(conv(NN).tobytes()); f.write(np.c_[UU[:,0],1-UU[:,1]].astype('<f4').tobytes()); f.write(I[:,[0,2,1]].astype('<i4').tobytes())
        json.dump({'verts':len(sel),'tris':len(I),'frames':len(rows),'clips':meta,'height':float(np.array(rows)[0][:,2].max())},open(OUT+name+lod+'.json','w'))
        print(name+lod,'tris',len(I),'verts',len(sel),'frames',len(rows),flush=True)
DR=X+'m_walk_drunk.max.fbx';BR=X+'m_walk_bruised.max.fbx';IN=X+'m_run_injured.max.fbx';RS=X+'m_run_slow_01.max.fbx';RF=X+'m_run_fast_01.max.fbx';FI=X+'f_walk_injured.max.fbx';SL=X+'m_walk_slow_01.max.fbx';ID=ST+'m_idle_neutral_01.max.fbx'
def zclips(walk,pose,n=12): return [['walk',walk,0,n,pose,True],['die_back',walk,0,8,fall(True),False],['die_front',walk,0,8,fall(False),False]]
AD='Avatars/Adults/';PR='Avatars/Professions/'
J={
 'soldier':lambda:bake('soldier',PR+'Military_Male_03',army,[['walk',RS,0,10,p_aim,True],['hold',ID,0,1,p_aim,True],['die_back',ID,0,8,fall(True),False]],950,420,gun=True,drop=('knife','pistol')),
 'walker_a':lambda:bake('walker_a',AD+'Male_Adult_09',zed(1),zclips(DR,reach(.15,-.1)),850,300),
 'walker_b':lambda:bake('walker_b',AD+'Female_Adult_08',zed(11),zclips(FI,reach(-.05,.2)),850,300),
 'walker_c':lambda:bake('walker_c',PR+'Business_Male_03',zed(21,gain=1.25),zclips(BR,reach(.3,.25)),850,300),
 'walker_d':lambda:bake('walker_d',PR+'Medical_Male_01',zed(33,gain=.9),zclips(DR,reach(-.1,.15)),850,300),
 'walker_e':lambda:bake('walker_e',PR+'Construction_Male_02',zed(45),zclips(BR,reach(.1,-.15)),850,300),
 'runner':lambda:bake('runner',PR+'Sports_Male_02',zed(51,skin=(1.0,.84,.76)),zclips(IN,reach(.25,.05),10),900,320,S=THIN),
 'brute':lambda:bake('brute',AD+'Male_Adult_20',zed(61,skin=(.98,.9,.84),cloth=(1.15,.75,.6)),zclips(SL,hulk_walk)+[['slam',ID,0,12,slam,False]],1700,520,S=HULK),
 'bomber':lambda:bake('bomber',PR+'Fire_Male_03',zed(71,46),zclips(DR,reach(-.3,-.35)),1100,360,S=FAT),
 'spitter':lambda:bake('spitter',PR+'Medical_Female_01',zed(81,26,skin=(.72,1.05,.5),cloth=(.82,.95,.66)),zclips(FI,reach(-.45,-.5))+[['spit',ID,0,10,spit,False]],1000,340,S=THIN),
 'boss_tank':lambda:bake('boss_tank',PR+'Sports_Male_04',zed(91,skin=(1.0,.84,.78)),zclips(SL,hulk_walk)+[['slam',ID,0,11,slam,False],['roar',ID,0,9,roar,False]],4200,0,S=HULK),
 'boss_toxic':lambda:bake('boss_toxic',PR+'Fire_Male_01',zed(101,60,gain=1.35),zclips(DR,hulk_walk)+[['slam',ID,0,11,slam,False],['roar',ID,0,9,roar,False]],4200,0,S={**HULK,**FAT}),
 'boss_arm':lambda:bake('boss_arm',PR+'Police_Male_02',zed(111,14,gain=1.9,cloth=(1.1,.95,.85)),zclips(SL,hulk_walk)+[['slam',ID,0,11,slam,False],['roar',ID,0,9,roar,False]],4200,0,S=ARM,drop=('opacity','pistol')),
}
if __name__=='__main__':
    for k in sys.argv[1:] or J: J[k]()
