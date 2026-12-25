"""Dresses, rigs and exports every person. python tools/art/people.py <makehuman data folder> [names]"""
import sys,os; sys.path.insert(0,os.path.dirname(__file__))
import bpy,bmesh,math,json,random,numpy as np
from human import Human
from mathutils import Vector as V, noise
from mathutils.bvhtree import BVHTree
from scipy.spatial import cKDTree
from scipy.interpolate import griddata
K=.0526; SKIN,HAIR,MAIN,SECOND,LEATHER,METAL,FIXED,EYE,TRIM=range(9)
BONES=['hips','spine','chest','neck','head','uarm.L','farm.L','hand.L','uarm.R','farm.R','hand.R','thigh.L','shin.L','foot.L','thigh.R','shin.R','foot.R']
PARENT=[-1,0,1,2,3,2,5,6,2,8,9,0,11,12,0,14,15]; BI={b:i for i,b in enumerate(BONES)}
HEADJ={'hips':'root','spine':'spine04','chest':'spine02','neck':'neck01','head':'head','uarm':'upperarm01','farm':'lowerarm01','hand':'wrist','thigh':'upperleg01','shin':'lowerleg01','foot':'foot'}
def mapbone(b):
    s=b[-2:] if b[-2:] in('.L','.R') else ''; n=b[:-2] if s else b
    if n.startswith(('root','pelvis','spine05')): return [('hips',1)]
    if n.startswith('spine04'): return [('hips',.4),('spine',.6)]
    if n.startswith('spine03'): return [('spine',1)]
    if n.startswith(('spine','breast','clavicle')): return [('chest',1)]
    if n.startswith('shoulder'): return [('chest',.55),('uarm'+s,.45)]
    if n.startswith('upperarm'): return [('uarm'+s,1)]
    if n.startswith('lowerarm'): return [('farm'+s,1)]
    if n.startswith(('wrist','metacarpal','finger')): return [('hand'+s,1)]
    if n.startswith('neck'): return [('neck',1)]
    if n.startswith('upperleg'): return [('thigh'+s,1)]
    if n.startswith('lowerleg'): return [('shin'+s,1)]
    if n.startswith(('foot','toe')): return [('foot'+s,1)]
    return [('head',1)]
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def nz(p,f,o=0): return np.array([noise.noise(V((q[0]*f+o,q[1]*f,q[2]*f))) for q in p])
class Body:
    def __init__(s,H,rec):
        s.h=H; H.v=H.base.copy(); [f() for f in ()]
        for t in rec['macro']: H.macro(*t[0],**t[1])
        for t,k in rec.get('extra',()): H.target(t,k)
        n=len(H.v); W=np.zeros((n,17))
        for b,l in H.w.items():
            for v,x in l:
                for m,q in mapbone(b): W[v,BI[m]]+=x*q
        s.miss=W.sum(1)<.01
        s.J=np.array([H.bonejoint((HEADJ[b.split('.')[0]]+(b[-2:] if '.' in b else ''))+'____head') for b in BONES])
        s.curl(); s.v=H.v.copy(); s.floor=s.v[H.verts('body'),1].min(); s.v[:,1]-=s.floor; s.J[:,1]-=s.floor
        ok=~s.miss
        if s.miss.any(): t=cKDTree(s.v[ok]); W[s.miss]=W[ok][t.query(s.v[s.miss])[1]]
        s.W=W/W.sum(1,keepdims=True); s.used=[]
        b=H.verts('body'); s.bt=cKDTree(s.v[b]); s.bi=b
        hv=s.v[b][s.W[b][:,BI['head']]>.9]; s.hc=(hv.min(0)+hv.max(0))/2; s.hr=(hv.max(0)-hv.min(0))/2; s.eye=(H.v[H.verts('helper-l-eye')].mean(0)-[0,s.floor,0],H.v[H.verts('helper-r-eye')].mean(0)-[0,s.floor,0]); s.mouth=(H.bonejoint('oris01____tail')+H.bonejoint('oris05____head'))/2-[0,s.floor,0]
        sk=s.v[H.verts('helper-skirt')]; s.zc=(sk[:,2].max()+sk[:,2].min())/2; s.top=sk[:,1].max(); s.bot=sk[:,1].min(); th=np.arctan2(sk[:,0],sk[:,2]-s.zc); r=np.hypot(sk[:,0],sk[:,2]-s.zc); s.sk=(np.concatenate([np.c_[th+o,sk[:,1]*.3] for o in (-math.tau,0,math.tau)]),np.tile(r,3)); s.knee=s.J[BI['shin.L'],1]; s.crotch=s.J[BI['thigh.L'],1]
    def curl(s):   # close the fingers a little, as if they held something
        H=s.h
        for sd in 'LR':
            for f in range(1,6):
                js=[H.bonejoint(f'finger{f}-{i}.{sd}____head') for i in (1,2,3)]; tail=H.bonejoint(f'finger{f}-3.{sd}____tail'); wr=H.bonejoint(f'wrist.{sd}____head'); idx=H.bonejoint(f'finger2-1.{sd}____head'); pk=H.bonejoint(f'finger5-1.{sd}____head')
                ax=(idx-pk); ax/=np.linalg.norm(ax); ax=ax*(1 if sd=='L' else -1)
                if f==1: d=tail-js[0]; ax=np.cross(d/np.linalg.norm(d),(pk-idx)/np.linalg.norm(pk-idx)); ax/=np.linalg.norm(ax)
                for i in (2,1,0):
                    ang=(.35 if f==1 else (.75,.85,.6)[i]); ids={}
                    for q in range(i,3):
                        for v,x in H.w.get(f'finger{f}-{q+1}.{sd}',[]): ids[v]=ids.get(v,0)+x
                    if not ids: continue
                    k=np.array(list(ids)); w=np.array([ids[a] for a in k])[:,None]; p=H.v[k]-js[i]; c,sn=math.cos(ang),math.sin(ang); R=p*c+np.cross(ax,p)*sn+ax*(p@ax)[:,None]*(1-c); H.v[k]=H.v[k]*(1-w)+(R+js[i])*w
    def r(s,th,y): return griddata(s.sk[0],s.sk[1],(th,np.clip(y,s.bot+.05,s.top-.02)*.3),method='linear')
    def weights(s,p,mode):
        if mode=='head': w=np.zeros((len(p),17)); w[:,4]=1; return w
        if mode=='skirt':
            w=np.zeros((len(p),17)); dn=ss(s.top,s.crotch-1.0,p[:,1])*.85; sd=ss(-1.0,1.0,p[:,0]); kn=ss(s.knee+1.2,s.knee-2.2,p[:,1])*.75; w[:,0]=1-dn
            for q,a in (('L',sd),('R',1-sd)): w[:,BI['thigh.'+q]]=dn*a*(1-kn); w[:,BI['shin.'+q]]=dn*a*kn
            return w
        d,i=s.bt.query(p,k=4); q=1/(d+.02); q/=q.sum(1,keepdims=True); return (s.W[s.bi[i]]*q[...,None]).sum(1)
class Out:
    def __init__(o): o.p=[];o.f=[];o.w=[];o.c=[];o.s=[];o.n=0
    def add(o,B,verts,faces,slot,color=(1,1,1),mode='body',keep=1.0,smooth=0,sub=0,snap=None):
        """one piece of clothing or skin: tidy the mesh, thin it out, give it weights and paint"""
        me=bpy.data.meshes.new('t'); verts=np.asarray(verts); u=sorted({i for f in faces for i in f}); mp={a:i for i,a in enumerate(u)}; me.from_pydata(verts[u].tolist(),[],[[mp[i] for i in f] for f in faces]); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.004)
        for _ in range(smooth): bmesh.ops.smooth_vert(bm,verts=[v for v in bm.verts if not v.is_boundary],factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
        bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
        if keep<1:
            ob=bpy.data.objects.new('t',me); bpy.context.collection.objects.link(ob); m=ob.modifiers.new('d','DECIMATE'); m.ratio=keep; me=bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(ob)
        p=np.array([v.co for v in me.vertices]); f=np.array([q.vertices[:] for q in me.polygons]); 
        o.p.append(p); o.f.append(f+o.n); o.n+=len(p); o.w.append(B.weights(p,mode)); c=color(p) if callable(color) else np.tile(np.array(color,float),(len(p),1)); o.c.append(c); o.s.append(slot(p) if callable(slot) else np.full(len(p),slot)); return p
    def join(o,B,ao=True,ground=True):
        P=np.concatenate(o.p); F=np.concatenate(o.f); W=np.concatenate(o.w); C=np.concatenate(o.c); S=np.concatenate(o.s); N=np.zeros_like(P); fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); [np.add.at(N,F[:,i],fn) for i in range(3)]; N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9
        if ao:
            t=BVHTree.FromPolygons(P.tolist(),F.tolist()); rr=np.random.default_rng(1); D=rr.normal(size=(40,3)); D/=np.linalg.norm(D,axis=1,keepdims=True); A=np.ones(len(P))
            for i in range(len(P)):
                q=V(P[i]+N[i]*.10); h=tot=0
                for d in D:
                    k=float(d@N[i]); 
                    if k<0: d=-d; k=-k
                    k*=.6+.4*max(d[1],0); r=t.ray_cast(q,V(d),4.5); tot+=k
                    if r[0] is not None: h+=k*(1-r[3]/4.5)**.6
                A[i]=1-(.80 if S[i] not in (0,7) else .45)*h/tot
            C=C*A[:,None]
        i=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,i,1); w/=w.sum(1,keepdims=True); return dict(p=P*K,n=N,c=np.clip(C,0,1.6),slot=S,b=i,w=w,f=F)
# ---------------------------------------------------------------- pieces
def sel(B,g,fn): H=B.h; return [H.faces[f] for f in H.groups[g] if fn(B.v[H.faces[f]].mean(0),B.W[H.faces[f]].mean(0))]
def vnorm(B,faces):
    N=np.zeros_like(B.v)
    for f in faces: a=B.v[f]; n=np.cross(a[2]-a[0],a[3%len(f)]-a[1]) if len(f)==4 else np.cross(a[1]-a[0],a[2]-a[0]); N[f]+=n
    return N/(np.linalg.norm(N,axis=1,keepdims=True)+1e-9)
def head(o,B,keep=.30,red=1.0,dead=False):
    H=B.h; hd=BI['head']; nk=BI['neck']; F=sel(B,'body',lambda c,w:w[hd]+w[nk]>.55 or (w[hd]+w[nk]+w[2]>.9 and c[1]>B.J[nk,1]-.4 and abs(c[0])<1.4))
    inner=lambda c:abs(c[0])<.27 and c[2]<B.mouth[2]-.16 and abs(c[1]-B.mouth[1])<.20 and c[2]>B.hc[2]
    F=[f for f in F if not inner(B.v[f].mean(0))]; sc=B.hr[1]/1.25
    def paint(p):
        c=np.ones((len(p),3)); g=lambda q,r:np.exp(-(((p-q)/np.array(r)/sc)**2).sum(1)); q=(p-B.hc)/B.hr
        for e in B.eye:
            x=np.sign(e[0]); c*=1-.22*g(e+[0,-.01,.1],(.20,.13,.3))[:,None]; b=g(e+[x*.04,.165,.15],(.21,.042,.4)); c=c*(1-b[:,None]*.66); c+= g(e+[x*.20,-.36,.2],(.22,.18,.5))[:,None]*np.array([.10,-.05,-.06])*red
        c+=g([0,B.mouth[1]+.29*sc,B.hc[2]+B.hr[2]],(.13,.13,.35))[:,None]*np.array([.09,-.05,-.06])*red; l=g(B.mouth+[0,0,.05],(.19,.062,.5))[:,None]; c=c*(1-l)+l*np.array([.86,.60,.56]); ear=ss(.88,1,np.abs(q[:,0]))[:,None]; c=c*(1-ear*.25*np.array([.2,1,1])); c*= (1-.18*ss(-.55,-1.1,q[:,1]))[:,None]
        c*=(1+.10*nz(p,2.2))[:,None]
        if dead:
            for e in B.eye: c*=1-.62*g(e+[0,0,.1],(.24,.18,.4))[:,None]
            m=ss(.1,.4,nz(p,1.7,9))[:,None]; c=c*(1-m)+m*np.array([.75,.45,.40]); cz=ss(.75,.1,q[:,2])*ss(-.7,-.2,-np.abs(q[:,1])); c*=(1-.15*cz)[:,None]
        return c
    o.add(B,B.v,F,SKIN,paint,keep=keep)
    for g,e in (('helper-l-eye',B.eye[0]),('helper-r-eye',B.eye[1])):
        def ec(p,e=e): d=np.hypot(p[:,0]-e[0],p[:,1]-e[1])/sc; f=ss(.075,.055,d)*(p[:,2]>e[2]); return np.array([.62,.58,.54])*(1-f[:,None])+f[:,None]*np.array([.10,.08,.07]) if not dead else np.tile([.95,.90,.55],(len(p),1))
        o.add(B,B.v,sel(B,g,lambda c,w:c[2]>e[2]-.05),EYE,ec)
def hands(o,B,keep=.10,bare=False):
    for s in ('.L','.R'): i,j=BI['hand'+s],BI['farm'+s]; o.add(B,B.v,sel(B,'body',lambda c,w:w[i]>.5 or (w[j]>.4 and w[i]>.05)),SKIN,lambda p:np.tile([.96,.88,.86],(len(p),1))*(1+.1*nz(p,2))[:,None],keep=keep)
def torso(o,B,slot=MAIN,off=.13,low=None,sleeve=1.0,keep=.38,fold=.10,color=None,neck=.15,smooth=3,grime=1.0,cuff=.10):
    low=B.top-.5 if low is None else low; ar=[BI[a] for a in ('uarm.L','farm.L','hand.L','uarm.R','farm.R','hand.R')]
    def along(c): j='L' if c[0]>0 else 'R'; a,b=B.J[BI['uarm.'+j]],B.J[BI['hand.'+j]]; return float((c-a)@(b-a)/((b-a)@(b-a)))
    F=sel(B,'helper-tights',lambda c,w:(c[1]>low or w[ar].sum()>.6) and (w[ar].sum()<.5 or along(c)<sleeve) and c[1]<B.J[BI['neck'],1]+neck); N=vnorm(B,F); v=B.v.copy(); u=sorted({i for f in F for i in f}); u=np.array(u); p=v[u]; armw=B.W[u][:,ar].sum(1); al=np.array([along(q) for q in p]); el=np.exp(-((al-.52)/.16)**2)
    wr=nz(p*[1,2.2,1],1.5)*fold+np.abs(nz(p*[1,3.5,1],1.1,4))*fold*.8*(armw>.5)*(1+el); fl=ss(.75,1.0,al)*(armw>.5)*cuff+.05*(armw>.5); v[u]=p+N[u]*(off+wr+fl)[:,None]; v[u,1]-= (armw>.5)*.06*ss(.2,.9,al)
    o.add(B,v,F,slot,color or cloth(B,grime),keep=keep,smooth=smooth)
def cloth(B,grime=1.0,hem=None):
    def f(p):
        c=np.ones((len(p),3))*(1+.13*nz(p,.9,3)+.07*nz(p,3.1,8))[:,None]; lo=ss(5.5,1.2,p[:,1])*.45*grime; c=c*(1-lo[:,None]*np.array([.45,.55,.70])); return c
    return f
def skirt(o,B,slot=MAIN,hem=None,flare=.5,folds=9,amp=.22,rag=0,n=30,rows=6,off=.20,color=None,open_=0,top=None,seed=0):
    top=B.top+.10 if top is None else top; T=np.linspace(0,math.tau,n,endpoint=False); P=[]; rr=random.Random(seed+3); ph=[rr.uniform(-.5,.5) for _ in range(n)]
    for j in range(rows+1):
        t=j/rows; y=top+(hem-top)*t; r=B.r(((T+math.pi)%math.tau)-math.pi,np.full(n,y)); r=np.nan_to_num(r,nan=1.5); base=B.r(((T+math.pi)%math.tau)-math.pi,np.full(n,min(y,B.crotch))); r=np.maximum(r,np.nan_to_num(base,nan=1.5)*.96)
        w=np.sin(T*folds+np.array(ph)*1.4+t*.6)*amp*ss(.1,1,np.array([t]))[0]; q=r+off*(.35+.65*min(1,t*4))+flare*t**1.3+w; yy=y+ (np.array([rr.uniform(-rag,rag*.3) for _ in T]) if j==rows else 0); P.append(np.c_[np.sin(T)*q,np.full(n,y)+(yy-y),B.zc+np.cos(T)*q])
    vv=np.concatenate(P); F=[[j*n+i,(j+1)*n+i,(j+1)*n+(i+1)%n,j*n+(i+1)%n] for j in range(rows) for i in range(n) if not(open_ and j>rows*.25 and min(T[i],math.tau-T[i])<open_)]
    c0=color or cloth(B); 
    def c(p): e=ss(hem+.35,hem+.1,p[:,1])[:,None]; return c0(p)*(1-.25*e)
    o.add(B,vv,F,slot,c,'skirt'); G=[f[::-1] for f in F]; ins=vv*[.965,1,1]+[0,0,0]; ins[:,2]=B.zc+(vv[:,2]-B.zc)*.965; o.add(B,ins,G,slot,(.28,.27,.27),'skirt')
def legs(o,B,slot=SECOND,off=.05,top=None,bot=1.0,keep=.30,color=None):
    top=top or B.top; lg=[BI[x+s] for x in ('thigh','shin','foot') for s in ('.L','.R')]; F=sel(B,'helper-tights',lambda c,w:c[1]<top and w[lg].sum()+w[0]>.6 and c[1]>bot and abs(c[0])<3.2); N=vnorm(B,F); v=B.v.copy(); u=np.array(sorted({i for f in F for i in f})); p=v[u]; v[u]=p+N[u]*(off+np.abs(nz(p*[1,3,1],1.3,5))*.10)[:,None]; o.add(B,v,F,slot,color or cloth(B),keep=keep,smooth=1)
def boots(o,B,top=2.6,slot=LEATHER,off=.16,keep=.4,turn=True):
    F=sel(B,'helper-tights',lambda c,w:c[1]<top and w[[BI['foot.L'],BI['foot.R'],BI['shin.L'],BI['shin.R']]].sum()>.6); N=vnorm(B,F); v=B.v.copy(); u=np.array(sorted({i for f in F for i in f})); p=v[u]; k=ss(top-.5,top,p[:,1])*.12 if turn else 0; v[u]=p+N[u]*(off+k+nz(p,1.6,2)*.05)[:,None]; v[u,1]=np.maximum(v[u,1],0)
    o.add(B,v,F,slot,lambda q:np.ones((len(q),3))*((.62+.4*ss(0,1.2,q[:,1]))*(1+.2*nz(q,1.5)))[:,None],keep=keep,smooth=2)
def ring(o,B,y,w=.32,off=.24,slot=LEATHER,color=(1,1,1),buckle=True,n=28,sag=.12):
    T=np.linspace(0,math.tau,n,endpoint=False); r=np.nan_to_num(B.r(((T+math.pi)%math.tau)-math.pi,np.full(n,y)),nan=1.6)+off; P=[np.c_[np.sin(T)*(r+d),np.full(n,y+dy)-sag*np.cos(T),B.zc+np.cos(T)*(r+d)] for d,dy in ((-.10,-w/2),(.04,-w/2),(.04,w/2),(-.10,w/2))]; o.add(B,np.concatenate(P),[[j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i] for j in range(3) for i in range(n)],slot,color,'body')
    if buckle: z=B.zc+r[0]+.05; box(o,B,(0,y-sag,z),(.22,.24,.06),METAL,(.9,.75,.45)); lathe(o,B,[(.0,.5),(.26,.46),(.34,.1),(.3,-.25),(.0,-.4)],LEATHER,(1,1,1),at=(1.55,y-.42,B.zc+.35),n=7,mode='body')
def box(o,B,c,h,slot,color,mode='body',rot=None):
    v=np.array([[x*h[0],y*h[1],z*h[2]] for x in(-1,1) for y in(-1,1) for z in(-1,1)],float); v=v if rot is None else v@rot.T; o.add(B,v+c,[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]],slot,color,mode)
def lathe(o,B,prof,slot,color,at,n=16,mode='head',tilt=None,wob=0,sx=1,sz=1,bend=None,seed=1):
    rr=random.Random(seed); P=[]
    for r,y in prof:
        for i in range(n): a=i*math.tau/n; q=r*(1+wob*noise.noise(V((math.cos(a)*1.6+seed*3.1,y*1.2,math.sin(a)*1.6)))); P.append([math.sin(a)*q*sx,y+wob*1.2*r*noise.noise(V((math.sin(a)*1.3,seed*2.7,math.cos(a)*1.3))),math.cos(a)*q*sz])
    P=np.array(P); 
    if bend is not None: k=np.clip(P[:,1],0,None); P[:,0]+=bend[0]*k**2; P[:,2]+=bend[1]*k**2
    if tilt is not None: c,s=math.cos(tilt),math.sin(tilt); P=np.c_[P[:,0],P[:,1]*c-P[:,2]*s,P[:,1]*s+P[:,2]*c]
    o.add(B,P+np.array(at),[[j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i] for j in range(len(prof)-1) for i in range(n)][::1],slot,color,mode)
# ---------------------------------------------------------------- things worn on the head
def scalp(B,p,wide=0.0,ear=True):
    q=(p-B.hc)/B.hr; x,y,z=np.abs(q[:,0]),q[:,1],q[:,2]; line=np.where(z>.35,.42+.25*(z-.35)/.65,np.where(z>-.15,.02+.40*(z+.15)/.5,-.62+.64*np.clip((z+.75)/.6,0,1)**1.5))-wide; m=(y-line)*1.0; 
    if ear: m=np.minimum(m,3.2*(np.sqrt(((z+.12)/.30)**2+((y+.02)/.34)**2)-1)*.35+np.where(x<.86,9,0))
    return m
def cap(o,B,slot,thick,color,wide=0,ear=True,rough=.05,keep=.2,crown=None,back=0,edge=.22,smooth=1,mask=None,mode='head',drop=0):
    H=B.h; F=[H.faces[f] for f in H.groups['body']]; m=np.full(len(B.v),-1.); b=H.verts('body'); m[b]=scalp(B,B.v[b],wide,ear); q=(B.v-B.hc)/B.hr
    if crown: m=np.minimum(m,(crown-q[:,1])*.8)
    if mask is not None: m[b]=mask(B.v[b])
    m[B.W[:,4]+B.W[:,3]<.5]=-1; F=[f for f in F if m[f].max()>0 and m[f].min()>-.22]; N=vnorm(B,F); u=np.array(sorted({i for f in F for i in f})); v=B.v.copy(); p=v[u]; k=ss(-.02,edge,m[u]); st=nz(p*[2.6,.55,2.6],2.6,1); v[u]=p+N[u]*(-.05+k*(thick+rough*st))[:,None]; v[u,2]-=k*back*ss(.2,-.8,q[u][:,2]); v[u,1]-=k*drop
    sh=lambda c:lambda p:np.array(c)*(1+.42*nz(p*[2.6,.5,2.6],2.4,1)+.10)[:,None]*np.ones((len(p),3)); o.add(B,v,F,slot,color if callable(color) else (sh(color) if slot==HAIR else cloth0(color)),mode,keep=keep,smooth=smooth)
def cloth0(c): return lambda p:np.array(c)*(1+.14*nz(p,1.4,2))[:,None]
def fall(o,B,slot,color,bottom,off=.06,front=.35,puff=0,keep=1.0,taper=0):   # long hair, or a veil, from the helper shape
    F=sel(B,'helper-hair',lambda c,w:c[1]>bottom-.3 and not((c[2]-B.hc[2])/B.hr[2]>front and (c[1]-B.hc[1])/B.hr[1]<.62)); v=B.v.copy(); u=np.array(sorted({i for f in F for i in f})); d=v[u]-[0,0,B.hc[2]-.2]; d[:,1]=np.maximum(0,v[u,1]-B.hc[1])*.8; d/=np.linalg.norm(d,axis=1,keepdims=True)+1e-9; v[u]+=d*(off+nz(v[u]*[2,.4,2],1.7)*.06)[:,None]; v[u,1]=np.maximum(v[u,1],bottom+nz(v[u]*[3,0,3],1.3)*.25); lo=ss(B.hc[1],bottom,v[u,1])[:,None]; v[u]=v[u]*(1-lo*taper)+lo*taper*(v[u]*[.55,1,1]+[0,0,-.1])
    c=(lambda p:np.array(color)*(1+.42*nz(p*[2.6,.4,2.6],2.2,1)+.08)[:,None]) if slot==HAIR else cloth0(color); o.add(B,v,F,slot,c,'body',smooth=1); o.add(B,v*[.96,1,.97],[f[::-1] for f in F],slot,(.35,.33,.33),'body',smooth=1)
def beard(o,B,thick,slot=HAIR,color=(1,1,1),length=0,tache=True):
    def mask(p):
        q=(p-B.hc)/B.hr; k=B.hr[1]/1.25; d=(p-B.mouth)/k; y=d[:,1]; side=np.clip(1-q[:,2]*1.15,0,1); jaw=(-.06+.62*side**1.5-y)*.8        # chin, then up the jaw to the ear
        jaw=np.minimum(jaw,(q[:,2]+.02)*1.4); jaw=np.minimum(jaw,(y+.80+.25*side)*.8); lips=np.sqrt((d[:,0]/.23)**2+((y+.005)/.085)**2)-1; m=np.minimum(jaw,lips*.25)
        if tache: t=1-np.sqrt((d[:,0]/.31)**2+((y-.125+.25*np.abs(d[:,0]))/.085)**2); m=np.where(q[:,2]>.5,np.maximum(m,t*.25),m)
        return m
    H=B.h; n0=len(o.p); cap(o,B,slot,thick,color,mask=mask,rough=.09,edge=.12,keep=.4,smooth=0)
    if length:
        p=o.p[n0]; q=(p-B.hc)/B.hr; k=ss(-.05,-.50,p[:,1]-B.mouth[1])*ss(.1,.7,q[:,2]); p[:,1]-=k*length*(1+.4*nz(p*3,1.5)); p[:,2]+=k*.18*length; p[:,0]*=1-.35*k*min(1,length)
H_={'linen':(.80,.76,.67),'straw':(.74,.60,.34)}
ACC={}
def acc(sex):
    def d(f): ACC[f.__name__]=(sex,f); return f
    return d
@acc('man')
def hair_short(o,B): cap(o,B,HAIR,.17,(1,1,1),wide=.05,rough=.12,back=.05)
@acc('man')
def hair_long(o,B): cap(o,B,HAIR,.17,(1,1,1),wide=.05,rough=.10); fall(o,B,HAIR,(1,1,1),B.J[3,1]-.25,off=-.02,front=.05)
@acc('man')
def hair_bald(o,B): cap(o,B,HAIR,.13,(1,1,1),wide=.05,rough=.10,crown=.42)
@acc('man')
def tonsure(o,B): cap(o,B,HAIR,.16,(1,1,1),wide=.08,rough=.08,crown=.74)
@acc('man')
def beard_short(o,B): beard(o,B,.10)
@acc('man')
def beard_full(o,B): beard(o,B,.22,length=.45)
@acc('man')
def beard_long(o,B): beard(o,B,.26,length=2.3)
@acc('man')
def cap_felt(o,B): c=B.hc; r=B.hr[0]; lathe(o,B,[(r*1.12,.38*B.hr[1]),(r*1.22,.46*B.hr[1]),(r*1.20,.66*B.hr[1]),(r*.98,1.02*B.hr[1]),(r*.55,1.26*B.hr[1]),(.02,1.30*B.hr[1])],SECOND,cloth0((.9,.9,.9)),c+[0,0,-.08],16,wob=.10,sz=1.24,tilt=-.10)
@acc('man')
def hat_straw(o,B): c=B.hc; r=B.hr[0]; k=lambda p:np.array(H_['straw'])*(1+.35*nz(p*[1,6,1],2.5))[:,None]; lathe(o,B,[(r*1.12,.50*B.hr[1]),(r*2.05,.36*B.hr[1]),(r*2.10,.39*B.hr[1]),(r*1.18,.58*B.hr[1]),(r*1.10,.98*B.hr[1]),(r*.72,1.20*B.hr[1]),(.02,1.24*B.hr[1])],FIXED,k,c+[0,0,-.05],18,wob=.09,sz=1.16,tilt=-.08); lathe(o,B,[(r*1.17,.58*B.hr[1]),(r*1.17,.74*B.hr[1])],LEATHER,(.8,.8,.8),c+[0,0,-.05],18,wob=.05,sz=1.16,tilt=-.08)
@acc('man')
def hood(o,B): cap(o,B,SECOND,.28,(1,1,1),wide=.95,ear=False,rough=.06,back=.25,smooth=3,mask=lambda p:np.minimum(scalp(B,p,1.2,False),(.52-((p-B.hc)/B.hr)[:,2])+np.maximum(0,((p-B.hc)/B.hr)[:,1]-.55)*1.6)); n=B.J[3]; lathe(o,B,[(1.05,.95),(1.35,.25),(2.35,-.42),(3.1,-1.35),(3.0,-1.5)],SECOND,cloth0((.92,.92,.92)),n+[0,-.15,.05],22,mode='body',sz=.62,wob=.06)
@acc('man')
def helmet(o,B): c=B.hc; r=B.hr[0]; m=lambda p:np.array([1,1,1])*(1+.25*nz(p,2.2))[:,None]; lathe(o,B,[(r*1.14,.28*B.hr[1]),(r*1.62,.06*B.hr[1]),(r*1.64,.10*B.hr[1]),(r*1.18,.38*B.hr[1]),(r*1.16,.74*B.hr[1]),(r*.88,1.12*B.hr[1]),(r*.42,1.33*B.hr[1]),(.02,1.38*B.hr[1])],METAL,m,c+[0,0,-.02],18,sz=1.22,tilt=-.05); cap(o,B,METAL,.13,(.42,.42,.44),wide=1.4,ear=False,rough=.03,mask=lambda p:np.minimum(scalp(B,p,1.4,False),(.60-((p-B.hc)/B.hr)[:,2])+np.maximum(0,((p-B.hc)/B.hr)[:,1]-.45)*1.4)); lathe(o,B,[(1.1,.8),(1.35,.2),(2.2,-.35),(2.75,-.95)],METAL,(.45,.45,.47),B.J[3]+[0,-.15,.05],20,mode='body',sz=.62)
@acc('man')
def hat_wizard(o,B): c=B.hc; r=B.hr[0]; lathe(o,B,[(r*1.12,.44*B.hr[1]),(r*2.35,.20*B.hr[1]),(r*2.42,.25*B.hr[1]),(r*1.24,.56*B.hr[1]),(r*1.05,1.0*B.hr[1]),(r*.80,1.7*B.hr[1]),(r*.52,2.4*B.hr[1]),(r*.26,3.0*B.hr[1]),(.02,3.35*B.hr[1])],SECOND,cloth0((1,1,1)),c+[0,0,-.05],18,wob=.14,sz=1.12,tilt=-.06,bend=(.05,-.075)); lathe(o,B,[(r*1.22,.56*B.hr[1]),(r*1.13,.82*B.hr[1])],LEATHER,(.8,.8,.8),c+[0,0,-.05],18,wob=.1,sz=1.12,tilt=-.06)
@acc('man')
def crown(o,B): c=B.hc; r=B.hr[0]; n=24; P=[]; F=[]; [P.extend([[math.sin(i*math.tau/n)*r*1.14*k,y*B.hr[1],math.cos(i*math.tau/n)*r*1.14*1.2*k] for i in range(n)]) for y,k in ((.44,1),(.62,1.02))]; P.extend([[math.sin(i*math.tau/n)*r*1.2,(.96 if i%4==0 else .70)*B.hr[1],math.cos(i*math.tau/n)*r*1.2*1.2] for i in range(n)]); F=[[j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i] for j in (0,1) for i in range(n)]; P=np.array(P)+c+[0,0,-.05]; g=(1.1,.82,.36); o.add(B,P,F,METAL,g,'head'); o.add(B,P*[.99,1,.99],[f[::-1] for f in F],METAL,(.6,.44,.2),'head'); [box(o,B,c+[math.sin(a)*r*1.18,.56*B.hr[1],math.cos(a)*r*1.4-.05],(.10,.10,.08),FIXED,q,'head') for a,q in ((0,(.5,.05,.06)),(1.2,(.08,.2,.4)),(-1.2,(.08,.2,.4)))]
@acc('woman')
def fem_long(o,B): cap(o,B,HAIR,.17,(1,1,1),wide=.05,ear=False,rough=.08); fall(o,B,HAIR,(1,1,1),B.J[2,1]+.3,off=0,front=.10,taper=.12)
@acc('woman')
def fem_bun(o,B): cap(o,B,HAIR,.18,(1,1,1),wide=.05,rough=.09); lathe(o,B,[(.02,-.55),(.48,-.40),(.66,0),(.50,.42),(.02,.56)],HAIR,lambda p:np.array([1,1,1])*(1+.4*nz(p*[1,3,1],2))[:,None],B.hc+[0,.12,-B.hr[2]*1.18],12,wob=.12)
@acc('woman')
def fem_braid(o,B):
    cap(o,B,HAIR,.17,(1,1,1),wide=.05,rough=.09); P=[]; n=8; rows=16
    for j in range(rows+1): t=j/rows; y=B.hc[1]-.5-t*3.6; r=(.34-.14*t)*(1+.28*abs(math.sin(j*1.57))); z=B.hc[2]-B.hr[2]*.95-.45*math.sin(min(1,t*2)*1.5)+.1*t; P+= [[.55*ss(.1,.6,np.array([t]))[0]+math.sin(i*math.tau/n)*r,y,z+math.cos(i*math.tau/n)*r] for i in range(n)]
    o.add(B,P,[[(j+1)*n+i,(j+1)*n+(i+1)%n,j*n+(i+1)%n,j*n+i] for j in range(rows) for i in range(n)],HAIR,lambda p:np.array([1,1,1])*(1+.4*nz(p,3))[:,None],'body')
@acc('woman')
def coif(o,B): cap(o,B,FIXED,.26,H_['linen'],wide=.20,ear=False,rough=.05,back=.22,smooth=3,edge=.12)
@acc('woman')
def veil(o,B): cap(o,B,FIXED,.22,H_['linen'],wide=.15,ear=False,rough=.04,smooth=2,edge=.12); fall(o,B,FIXED,H_['linen'],B.J[2,1]+.9,off=.14,front=.02)
# ---------------------------------------------------------------- who there is
ym=lambda **k:(('male','young'),k); T={}
def who(name,**rec):
    def d(f): T[name]=(rec,f); return f
    return d
mix=(('caucasian',1),)
def work(o,B,hem=None,**k): head(o,B); hands(o,B); torso(o,B); skirt(o,B,hem=hem or B.knee+1.4,flare=.55); ring(o,B,B.top-.05); legs(o,B); boots(o,B); 
def gown(o,B,ap=True):
    head(o,B); hands(o,B); torso(o,B,fold=.07); skirt(o,B,hem=.55,flare=1.15,folds=11,amp=.26,rows=8); ring(o,B,B.top+.05,w=.18,off=.22,buckle=False); boots(o,B,top=1.6)
    if ap: # apron over the front
        T_=np.linspace(-.80,.80,9); R=[]; rows=8
        for j in range(rows+1): t=j/rows; y=B.top-(B.top-2.0)*t; r=np.maximum(np.nan_to_num(B.r(T_,np.full(9,y)),nan=1.5),np.nan_to_num(B.r(T_,np.full(9,min(y,B.crotch))),nan=1.5)*.96)+.30+.30*min(1,t*4)+1.05*t**1.3*(B.top-2.0)/(B.top-.55); R.append(np.c_[np.sin(T_)*r,np.full(9,y),B.zc+np.cos(T_)*r+.03*np.sin(T_*9+j)])
        o.add(B,np.concatenate(R),[[j*9+i,(j+1)*9+i,(j+1)*9+i+1,j*9+i+1] for j in range(rows) for i in range(8)],TRIM,cloth(B,1.3),'skirt')
who('man',macro=[ym()])(work)
who('stout',macro=[(('male','young'),dict(k=.6)),(('male','old'),dict(k=.4)),],extra=[('macrodetails/universal-male-young-averagemuscle-maxweight',.65)])(lambda o,B:work(o,B,B.knee+.2))
who('oldman',macro=[(('male','old'),dict(weight='minweight',k=1))])(lambda o,B:work(o,B,B.knee-1.2))
who('woman',macro=[(('female','young'),{})])(gown)
who('matron',macro=[(('female','young'),dict(k=.55)),(('female','old'),dict(k=.45))],extra=[('macrodetails/universal-female-young-averagemuscle-maxweight',.6)])(gown)
who('oldwoman',macro=[(('female','old'),dict(weight='minweight'))])(gown)
who('boy',macro=[(('male','child'),{})])(lambda o,B:work(o,B,B.knee+.5))
who('girl',macro=[(('female','child'),{})])(lambda o,B:gown(o,B,False))
@who('soldier',macro=[(('male','young'),dict(muscle='maxmuscle'))])
def _(o,B):
    mail=lambda p:np.array([.50,.51,.54])*(1+.35*np.sin(p[:,1]*26)*np.sin((p[:,0]+p[:,2])*22)*.5+.15*nz(p,2))[:,None]
    head(o,B); hands(o,B); torso(o,B,METAL,off=.17,color=mail,fold=.05,sleeve=.86); skirt(o,B,METAL,hem=B.knee+1.7,flare=.45,amp=.08,color=mail,n=30,rows=5)
    F=sel(B,'helper-tights',lambda c,w:c[1]>B.top-.5 and w[[5,6,7,8,9,10]].sum()<.35 and c[1]<B.J[3,1]-.1); N=vnorm(B,F); v=B.v.copy(); u=np.array(sorted({i for f in F for i in f})); v[u]+=N[u]*.33; o.add(B,v,F,MAIN,cloth(B),keep=.5,smooth=3); skirt(o,B,MAIN,hem=B.knee+.9,flare=.75,amp=.16,off=.30,open_=.16); ring(o,B,B.top-.05,off=.44,w=.36)
    z=B.zc; f=lambda y:float(np.nan_to_num(B.r(np.array([0.]),np.array([y])),nan=1.3)[0])
    legs(o,B); boots(o,B,top=3.4)
@who('robe',macro=[(('male','old'),{})])
def _(o,B): head(o,B); hands(o,B); torso(o,B,off=.22,fold=.12,cuff=.75,smooth=4); skirt(o,B,hem=.35,flare=1.25,folds=9,amp=.30,rows=8,off=.26); ring(o,B,B.top-.05,w=.16,off=.36,slot=TRIM,buckle=False); boots(o,B,top=1.4); n=B.J[3]; lathe(o,B,[(1.0,.55),(1.35,.12),(2.2,-.40),(2.85,-1.15),(2.75,-1.3)],SECOND,cloth0((1,1,1)),n+[0,-.15,.05],22,mode='body',sz=.62,wob=.08)
@who('zombie',macro=[(('male','old'),dict(weight='minweight',k=1.15))])
def _(o,B):
    gr=lambda p:cloth(B,1.6)(p)*(1-.5*ss(.05,.35,nz(p,1.1,20)))[:,None]; head(o,B,dead=True); hands(o,B); 
    dead=lambda p:np.array([.92,.86,.80])*(1+.35*nz(p,1.4))[:,None]*(1-.45*ss(.15,.4,nz(p,1.7,9)))[:,None]
    arm=[BI[a] for a in('uarm.L','farm.L','uarm.R','farm.R')]; o.add(B,B.v,sel(B,'helper-tights',lambda c,w:w[arm].sum()>.7),SKIN,dead,keep=.4); legs(o,B,SKIN,off=-.02,bot=-1,color=dead); torso(o,B,color=gr,sleeve=.42,fold=.16); skirt(o,B,hem=B.knee+.6,rag=1.7,flare=.3,amp=.2,color=gr); ring(o,B,B.top-.05,buckle=False,slot=TRIM,w=.14)
@who('giant',macro=[(('male','young'),dict(muscle='maxmuscle',weight='maxweight',k=1.0))],extra=[('macrodetails/african-male-old',.15)])
def _(o,B):
    fur=lambda p:np.array([.42,.31,.21])*(1+.7*nz(p*[2,.7,2],2.6))[:,None]; sk=lambda p:np.array([.98,.92,.90])*(1+.14*nz(p,1.5))[:,None]; F=sel(B,'helper-tights',lambda c,w:c[1]<B.J[3,1]+.2); o.add(B,B.v,F,SKIN,sk,keep=.45); head(o,B); hands(o,B)
    skirt(o,B,FIXED,hem=B.knee+.6,rag=1.0,flare=.6,amp=.25,off=.3,color=fur); ring(o,B,B.top-.05,w=.5,off=.42); boots(o,B,top=2.9); torso(o,B,FIXED,off=.35,low=B.J[2,1]+1.2,sleeve=.22,color=fur,fold=.3,neck=-.2,smooth=1)
def save(path,G,meta):
    """little-endian floats: a header line of JSON, then the numbers"""
    blob=b''; idx={}
    for n,g in G.items():
        g['c']=np.nan_to_num(g['c'],nan=.6); q={'v':len(g['p']),'i':g['f'].size,'at':len(blob)}; col=np.clip(g['c']*160,0,255).astype('u1'); blob+=g['p'].astype('<f4').tobytes()+g['n'].astype('<f4').tobytes()+np.c_[col,g['slot'].astype('u1')].tobytes()+g['b'].astype('u1').tobytes()+(g['w']*255).round().astype('u1').tobytes()+g['f'].astype('<u4').tobytes(); idx[n]=q
    head=json.dumps({'mesh':idx,**meta}).encode(); head+=b' '*(-len(head)%4); open(path,'wb').write(len(head).to_bytes(4,'little')+head+blob); print(path,len(blob)//1024,'KB')
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True); H=Human(sys.argv[1]); want=sys.argv[2:] ; G={}; M={}; bodies={}
    for n,(rec,f) in T.items():
        if want and n not in want: continue
        B=Body(H,rec); o=Out(); f(o,B); G[n]=o.join(B); M[n]={'j':(B.J*K).round(5).tolist(),'hc':(B.hc*K).round(5).tolist(),'hr':(B.hr*K).round(5).tolist(),'tall':round(float(B.v[B.bi,1].max()*K),4)}; print(n,len(G[n]['p']),len(G[n]['f']),M[n]['tall'])
        for a,(sx,fa) in ACC.items():
            if sx==n: o=Out(); fa(o,B); G['+'+a]=o.join(B,ao=False); print('  ',a,len(G['+'+a]['f']))
    save('assets/mesh/people.bin',G,{'bones':BONES,'parent':PARENT,'who':M})
