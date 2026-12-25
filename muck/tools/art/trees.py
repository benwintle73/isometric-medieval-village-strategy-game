"""Trees, bushes and grass: bark tubes with photographed sprays of leaves. python tools/art/trees.py"""
import sys,os; sys.path.insert(0,os.path.dirname(__file__)); from kit import *
O=[]
def card(L,c,x,y,cell,dark,kind=0,nrm=None,seed=0.0):   # c = centre, x,y = half vectors
    u,v=cell%4/4,cell//4/4; e=.004; uv=[(u+e,v+.25-e),(u+.25-e,v+.25-e),(u+.25-e,v+e),(u+e,v+e)]; L.append(([c-x-y,c+x-y,c+x+y,c-x+y],uv,dark,kind,nrm,seed))
def leaves(name,L,heart=None,flat=.5):
    me=bpy.data.meshes.new(name); P=[p for q in L for p in q[0]]; me.from_pydata(P,[],[[4*i+j for j in range(4)] for i in range(len(L))]); uv=me.uv_layers.new(name='UVMap'); u2=me.uv_layers.new(name='Layer'); col=me.color_attributes.new('Col','FLOAT_COLOR','CORNER'); N=[]
    for i,q in enumerate(L):
        for j in range(4):
            k=4*i+j; uv.data[k].uv=(q[1][j][0],1-q[1][j][1]); u2.data[k].uv=(q[3]+.25,0); d=q[2][j] if isinstance(q[2],(list,tuple)) else q[2]; col.data[k].color=(d,q[5],0,1)
            n=q[4] if q[4] else (P[k]-heart).normalized(); N.append((n+V((0,flat,0))).normalized())
    me.normals_split_custom_set(N); o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); O.append(o); print(name,len(L)*2)
def broad(name,seed,H,crown,n,size,cells,lean=.1,trunk=.13,squash=1.0):
    k=Kit(seed); r=k.r; base=V((0,0,0)); tips=[]; tx=V((r.uniform(-lean,lean),0,r.uniform(-lean,lean))); fork=V((tx.x,H*.42,tx.z)); hrt=V((tx.x*1.3,H*.68,tx.z*1.3))
    def limb(a,b,ra,rb,depth):
        m=(a+b)/2+V((r.uniform(-.1,.1),r.uniform(-.02,.10),r.uniform(-.1,.1)))*(b-a).length; k.tube([a,a.lerp(m,.55)*.5+a.lerp(b,.28)*.5,m,b],[ra,ra*.85,(ra+rb)/2,rb],BARK,lambda t:(.95,.92,.88),7 if depth<1 else 5,False,.06); tips.append(b)
        if depth<2:
            for _ in range(3 if depth==0 else 2): d=(b-a).normalized(); e=b+(d*.55+V((r.gauss(0,.6),r.uniform(.0,.6),r.gauss(0,.6)))).normalized()*(b-a).length*.62; limb(b if r.random()<.6 else m,e,rb*.9,rb*.45,depth+1)
    k.tube([V((0,-.05,0)),V((0,.05,0)),V((tx.x*.2,H*.16,tx.z*.2)),fork],[trunk*1.75,trunk*1.25,trunk,trunk*.82],BARK,lambda t:(.80+.15*t,.80+.13*t,.76+.12*t),9,False,.07)
    for i in range(5): a=i*math.tau/5+r.uniform(-.3,.3); limb(fork,fork+V((math.cos(a)*crown*.62,H*r.uniform(.16,.34),math.sin(a)*crown*.62)),trunk*.62,trunk*.30,0)
    limb(fork,V((tx.x*1.5,H*.80,tx.z*1.5)),trunk*.7,trunk*.3,0); O.append(k.finish(name,ground=1) if 0 else k.finish(name)); L=[]
    for i in range(n):   # leaf sprays gathered into lobes round the limb ends
        t=r.choice(tips); d=V((r.gauss(0,1),r.gauss(0,.8),r.gauss(0,1))).normalized(); p=t+d*crown*r.uniform(.08,.34); q=p-hrt; rad=math.sqrt((q.x/crown)**2+(q.z/crown)**2+(q.y/(H*.36*squash))**2)
        if rad>1.08: p=hrt+q*(1.02/rad); rad=1.02
        n_=(p-hrt).normalized(); s=size*r.uniform(.8,1.2); f=(n_*.6+V((r.gauss(0,.5),r.gauss(0,.35)+.25,r.gauss(0,.5)))).normalized(); x=f.cross(V((0,1,0)))
        x=(x.normalized() if x.length>.1 else V((1,0,0))); y=x.cross(f); a=r.uniform(-.5,.5); x,y=x*math.cos(a)+y*math.sin(a),y*math.cos(a)-x*math.sin(a); dk=min(1.12,max(.30,.42+.62*(rad-.35)+.22*(p.y-hrt.y)/(H*.36))); lob=(p-t).normalized(); card(L,p,x*s*(-1 if r.random()<.5 else 1),y*s,r.choice(cells),dk,0,(n_*.62+lob*.45),r.random())
    leaves(name+'_leaf',L,hrt)
def fir(name,seed,H,W,tiers):
    k=Kit(seed); r=k.r; k.tube([V((0,-.05,0)),V((0,.06,0)),V((.01,H*.5,0)),V((0,H*.97,0))],[.12,.085,.055,.008],BARK,(.72,.66,.60),8,False,.05); O.append(k.finish(name)); L=[]
    for i in range(tiers):
        t=i/(tiers-1); y=H*(.13+.80*t**.92); R=W*(1-t)**.85+.09; m=max(4,round(8-3*t)); a0=r.random()*7
        for j in range(m):
            a=a0+j*math.tau/m+r.uniform(-.2,.2); d=V((math.cos(a),0,math.sin(a))); l=R*r.uniform(.85,1.12); dr=-.34+.55*t+r.uniform(-.08,.08); y_=(d+V((0,dr,0))).normalized(); x=y_.cross(V((0,1,0))).normalized(); tw=r.uniform(-.35,.35); up=x.cross(y_)*-1; x=(x*math.cos(tw)+up*math.sin(tw)); c=V((0,y,0))+y_*l*.5
            card(L,c,x*l*.58,y_*l*.52,4+r.randrange(3),[.42,.42,1.08,1.08],1,(d*.75+V((0,.55,0))),r.random())
    c=V((0,H*.96,0)); [card(L,c,V((math.cos(a),0,math.sin(a)))*.10,V((0,.14,0)),6,1,1,V((math.cos(a),.6,math.sin(a))),r.random()) for a in(0,1.6)]; leaves(name+'_leaf',L,None,.25)
def tuft(name,cells,s,n,kind,w=1.0,seed=1,dark=(.62,.62,1.05,1.05)):
    r=random.Random(seed); L=[]; [card(L,V((r.uniform(-.03,.03),s*.5-.02*s,r.uniform(-.03,.03))),V((math.cos(a),0,math.sin(a)))*s*.5*w,V((0,s*.5,0)),r.choice(cells),list(dark),kind,V((math.sin(a)*.3,1,math.cos(a)*.3)),r.random()) for a in [i*math.pi/n+.4 for i in range(n)]]; leaves(name+'_leaf',L,None,0)
fresh(); broad('tree0',3,2.35,.82,92,.36,(0,1,2,3)); broad('tree1',7,2.75,.86,104,.37,(0,1,2,3),trunk=.15); broad('tree2',12,2.05,.92,96,.36,(0,2,3),lean=.2,squash=.85); fir('tree3',5,2.9,.80,13); fir('tree4',9,2.4,.68,11)
tuft('tuft0',(8,),.40,2,2); tuft('tuft1',(9,),.42,2,2,seed=4); tuft('tuft2',(10,),.42,2,2,seed=5); tuft('flower0',(12,),.24,2,3); tuft('flower1',(13,),.22,2,3); tuft('flower2',(11,),.36,2,3); tuft('flower3',(14,),.38,2,3); tuft('wheat',(15,),.62,3,4,w=.95,dark=(.42,.42,1.12,1.12)); tuft('shoots',(7,),.50,3,4,w=.95,seed=6,dark=(.45,.45,1.05,1.05))
k=Kit(4); r=k.r
for i in range(6):   # a stook of cut corn
    a=i*math.tau/6; k.tube([(math.cos(a)*.17,0,math.sin(a)*.17),(math.cos(a)*.05,.26,math.sin(a)*.05),(math.cos(a)*.10,.48,math.sin(a)*.10)],[.07,.055,.095],THATCH,(1.18,1.0,.66),8,True,.08)
O.append(k.finish('sheaf')); L=[]; [card(L,V((math.cos(a)*.10,.46,math.sin(a)*.10)),V((-math.sin(a),0,math.cos(a)))*.17,V((math.cos(a)*.10,.20,math.sin(a)*.10)),15,1,4,V((math.cos(a),1,math.sin(a))),.5) for a in [i*math.tau/6 for i in range(6)]]; leaves('sheaf_leaf',L,None,0)
export(O,'assets/mesh/trees.glb')
