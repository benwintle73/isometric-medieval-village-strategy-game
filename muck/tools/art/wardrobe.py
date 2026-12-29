"""What people wear in the other ages, cut to the same bodies: furs, linen, coats and breeches, waistcoats, jeans, and whatever that is they wear in 2050. python tools/art/wardrobe.py <makehuman data folder>"""
import os; H_DIR=os.path.dirname(os.path.abspath(__file__)); __file__=H_DIR+'/people.py'
exec(open(H_DIR+'/people.py').read().split("if __name__=='__main__':")[0])
who_=dict(T); T.clear(); ACC.clear()
fur=lambda p:np.ones((len(p),3))*(1+.75*nz(p*[2,.7,2],2.6))[:,None]
sk=lambda p:np.array([.98,.92,.90])*(1+.12*nz(p,1.5))[:,None]
ARMS=[BI[a] for a in('uarm.L','farm.L','uarm.R','farm.R')]; LEGS=[BI[a] for a in('thigh.L','shin.L','foot.L','thigh.R','shin.R','foot.R')]
def arms(o,B): o.add(B,B.v,sel(B,'helper-tights',lambda c,w:w[ARMS].sum()>.55),SKIN,sk,keep=.35)
def shins(o,B): o.add(B,B.v,sel(B,'helper-tights',lambda c,w:c[1]<B.knee+1.6 and w[LEGS].sum()>.6),SKIN,sk,keep=.35)
def panel(o,B,w0,w1,y0,y1,slot=TRIM,off=.05,color=None,n=7,rows=12):
    """a strip laid down the front of what is already on: w0 wide at the top (y0), w1 at the bottom (y1)"""
    P=np.concatenate(o.p); F=np.concatenate(o.f); t=BVHTree.FromPolygons(P.tolist(),F.tolist()); g=[]
    for j in range(rows+1):
        k=j/rows; y=y0+(y1-y0)*k; w=w0+(w1-w0)*k; z=[]
        for i in range(n):
            x=(i/(n-1)*2-1)*w; h=t.ray_cast(V((x,y,B.zc+9)),V((0,0,-1))); z.append((h[0].z if h[0] is not None else B.zc+1.2)+off)
        g.append(np.c_[(np.arange(n)/(n-1)*2-1)*w,np.full(n,y),z])
    g=np.array(g); g[1:-1,:,2]=np.maximum(g[1:-1,:,2],(g[:-2,:,2]+g[2:,:,2])/2); o.add(B,g.reshape(-1,3),[[j*n+i,(j+1)*n+i,(j+1)*n+i+1,j*n+i+1] for j in range(rows) for i in range(n-1)],slot,color or cloth(B),'body')
def buttons(o,B,x,ys,c=(.95,.80,.45)):
    P=np.concatenate(o.p); F=np.concatenate(o.f); t=BVHTree.FromPolygons(P.tolist(),F.tolist())
    for y in ys:
        h=t.ray_cast(V((x,y,B.zc+9)),V((0,0,-1)))
        if h[0] is not None: box(o,B,(x,y,h[0].z+.03),(.075,.075,.04),METAL,c)
def neckpiece(o,B,slot=TRIM,r=.98,h=.55): n=B.J[3]; k=B.hr[0]/1.2; lathe(o,B,[(r*1.12*k,-.25),(r*1.18*k,.10),(r*.98*k,h),(r*.80*k,h*.9)],slot,(1,1,1),n+[0,.05,.12],14,mode='body',sz=1.05,wob=.05)
def bib(o,B,y0,y1,slot=TRIM,wide=.8,off=.30,flare=1.05):
    T_=np.linspace(-wide,wide,9); R=[]; rows=8
    for j in range(rows+1): t=j/rows; y=y0-(y0-y1)*t; r=np.maximum(np.nan_to_num(B.r(T_,np.full(9,y)),nan=1.5),np.nan_to_num(B.r(T_,np.full(9,min(y,B.crotch))),nan=1.5)*.96)+off+.25*min(1,t*4)+flare*t**1.3; R.append(np.c_[np.sin(T_)*r,np.full(9,y),B.zc+np.cos(T_)*r])
    o.add(B,np.concatenate(R),[[j*9+i,(j+1)*9+i,(j+1)*9+i+1,j*9+i+1] for j in range(rows) for i in range(8)],slot,cloth(B),'skirt')
# --- furs
def cave(o,B,g=0): head(o,B); hands(o,B); arms(o,B); shins(o,B); torso(o,B,off=.27,sleeve=.24,color=fur,fold=.26,neck=-.05,smooth=1,low=B.top-.4); skirt(o,B,hem=B.knee+(-.9 if g else .5),rag=.9,flare=.55,amp=.22,off=.27,color=fur,n=26,rows=5); ring(o,B,B.top-.05,w=.42,off=.40,buckle=False); boots(o,B,top=1.7,off=.20)
# --- linen
def nile(o,B,g=0):
    head(o,B); hands(o,B); arms(o,B); torso(o,B,off=.12,sleeve=.32 if not g else .20,fold=.05,neck=.0); boots(o,B,top=.55,off=.10)
    if g: shins(o,B); skirt(o,B,hem=1.15,flare=.22,folds=5,amp=.06,off=.16); ring(o,B,B.top+.25,w=.34,off=.24,slot=TRIM,buckle=False); bib(o,B,B.top+.2,2.6,wide=.20,off=.24,flare=.25)
    else: shins(o,B); skirt(o,B,hem=B.knee+.1,flare=.42,folds=17,amp=.09,off=.18); ring(o,B,B.top-.05,w=.46,off=.28,slot=TRIM,buckle=False); bib(o,B,B.top,B.knee+.5,wide=.22,off=.30,flare=.42)
# --- coats and breeches
def coat(o,B,g=0):
    head(o,B); hands(o,B)
    if g: torso(o,B,off=.12,sleeve=.60,fold=.06,cuff=.38,keep=.5); panel(o,B,.95,.22,B.J[3,1]-.15,B.top+.35); arms(o,B); skirt(o,B,hem=.45,flare=1.75,folds=13,amp=.24,rows=8,off=.24); bib(o,B,B.top+.1,2.2,flare=1.55); ring(o,B,B.top+.05,w=.16,off=.20,slot=TRIM,buckle=False); boots(o,B,top=1.2)
    else: torso(o,B,off=.17,fold=.09,cuff=.42,keep=.5); panel(o,B,.62,.50,B.J[3,1]-.1,B.top-.35); buttons(o,B,0,np.linspace(B.J[2,1]+.2,B.top-.1,5)); buttons(o,B,.75,np.linspace(B.J[2,1]+.2,B.top-.1,4)); skirt(o,B,hem=B.knee+.15,flare=.85,folds=7,amp=.16,off=.22,open_=.50); skirt(o,B,slot=TRIM,hem=B.crotch+.2,flare=.12,folds=4,amp=.03,off=.10,rows=3); neckpiece(o,B); legs(o,B,off=.12,bot=B.knee-.5); legs(o,B,slot=FIXED,color=(.66,.63,.55),off=.05,top=B.knee+.2); boots(o,B,top=1.15,off=.12)
# --- waistcoats and bustles
def steam(o,B,g=0):
    head(o,B); hands(o,B)
    if g: torso(o,B,off=.11,fold=.05,neck=.55,cuff=.10); skirt(o,B,slot=SECOND,hem=.40,flare=1.05,folds=15,amp=.20,rows=8,off=.18); ring(o,B,B.top+.08,w=.40,off=.18,buckle=False); neckpiece(o,B,r=.86,h=.62); lathe(o,B,[(.05,.9),(.95,.5),(1.15,-.1),(.8,-.8),(.1,-1.0)],SECOND,cloth(B),(0,B.top-.55,B.zc-1.25),12,mode='skirt',sx=1.25,sz=.75,wob=.12); boots(o,B,top=1.2)
    else: torso(o,B,off=.16,fold=.08,keep=.5); panel(o,B,.80,.34,B.J[3,1]-.05,B.top-.2,SECOND); panel(o,B,.46,.10,B.J[3,1]-.05,B.J[2,1]-.1); buttons(o,B,0,np.linspace(B.J[2,1]-.35,B.top,4)); skirt(o,B,hem=B.crotch-.35,flare=.22,folds=5,amp=.05,off=.18,rows=3,open_=.42); skirt(o,B,slot=TRIM,hem=B.crotch+.55,flare=.05,folds=3,amp=.02,off=.09,rows=2); neckpiece(o,B,r=.90,h=.50); legs(o,B,off=.21,bot=.75,keep=.4); boots(o,B,top=1.0,off=.12)
# --- jeans
def now(o,B,g=0,long=False,frock=False):
    head(o,B); hands(o,B); torso(o,B,off=.12 if not long else .22,sleeve=1.0 if long else (.40 if not g else .30),fold=.07 if not long else .13,cuff=.06,neck=.0 if not long else .10)
    if not long: arms(o,B)
    if frock: shins(o,B); skirt(o,B,hem=B.knee-.15,flare=.85,folds=9,amp=.18,off=.16); ring(o,B,B.top+.1,w=.16,off=.17,slot=TRIM,buckle=False); boots(o,B,top=.75,off=.09)
    else:
        skirt(o,B,hem=B.crotch+(.55 if not long else .15),flare=.10,folds=4,amp=.04,off=.15 if not long else .24,rows=2); legs(o,B,off=.15 if not g else .09,bot=.85,keep=.4); boots(o,B,top=1.0,off=.17,slot=TRIM)
    if long: n=B.J[3]; k=B.hr[0]/1.2; lathe(o,B,[(1.3*k,-.35),(1.55*k,.05),(1.30*k,.45),(1.0*k,.25)],MAIN,cloth(B),n+[0,-.05,-.28],14,mode='body',sz=1.15,wob=.12); box(o,B,(0,B.top+1.0,B.zc+float(np.nan_to_num(B.r(np.array([0.]),np.array([B.top+1.0])),nan=1.3)[0])+.22),(.85,.42,.08),MAIN,(.82,.82,.82))
# --- one piece, wipes clean
LIT=(.42,1.5,1.7)
def nova(o,B,g=0,long=False):
    head(o,B); hands(o,B); torso(o,B,off=.085,fold=.025,cuff=.03,neck=.18,grime=.2); legs(o,B,slot=SECOND,off=.10,bot=.95,keep=.4); skirt(o,B,hem=B.crotch+(.10 if not g else -.55),flare=.10 if not g else .55,folds=3,amp=.02,off=.10,rows=3)
    lathe(o,B,[(B.hr[0]*.86,-.30),(B.hr[0]*.92,.05),(B.hr[0]*.84,.42),(B.hr[0]*.76,.40)],TRIM,(1,1,1),B.J[3]+[0,.05,.08],16,mode='body',sz=1.05); panel(o,B,.13,.13,B.J[3,1]-.15,B.top+.25,FIXED,.05,LIT,n=3); panel(o,B,.95,.62,B.J[3,1]-.35,B.J[3,1]-1.0,TRIM,.03,n=7,rows=5) if not g else bib(o,B,B.top+.05,B.crotch-.4,SECOND,wide=.55,off=.16,flare=.30)
    ring(o,B,B.top+.05,w=.20,off=.15,slot=TRIM,buckle=False,sag=.02); ring(o,B,B.top+.05,w=.05,off=.18,slot=FIXED,color=LIT,buckle=False,sag=.02); boots(o,B,top=2.5 if not g else 3.0,off=.21,slot=TRIM)
    if long: skirt(o,B,slot=TRIM,hem=B.knee-.4,flare=.75,folds=4,amp=.10,off=.22,open_=.75); panel(o,B,1.25,1.05,B.J[3,1]-.05,B.top,TRIM,.08,n=9); panel(o,B,.10,.10,B.J[3,1]-.1,B.top+.1,FIXED,.06,LIT,n=3)
for nm,(rec,f) in who_.items():
    if nm in('soldier','robe','zombie','giant'): continue
    g=nm in('woman','matron','oldwoman','girl')
    for a,fn in(('_c',cave),('_e',nile),('_1',coat),('_2',steam),('_3',now),('_6',nova)):
        if nm in('stout','matron') and a in('_c','_e'): continue
        T[nm+a]=(rec,lambda o,B,fn=fn,g=g:fn(o,B,g))
    if nm in('man','woman','boy','girl'): T[nm+'_4']=(rec,lambda o,B,g=g:now(o,B,g,True))
    if nm in('woman','matron'): T[nm+'_5']=(rec,lambda o,B:now(o,B,1,False,True))
    if nm in('man','woman','stout','matron'): T[nm+'_7']=(rec,lambda o,B,g=g:nova(o,B,g,True))
plain=lambda q=1.0:cloth0((q,q,q))
@acc('man')
def tricorn(o,B):
    c=B.hc; r=B.hr[0]; h=B.hr[1]; n=24; P=[]; prof=[(1.10,.40,0),(1.22,.44,.0),(1.95,.62,.55),(1.98,.68,.55),(1.16,.60,.0),(1.06,1.0,0),(.70,1.16,0),(.02,1.18,0)]
    for q,y,w in prof:
        for i in range(n): a=i*math.tau/n; k=1+w*.30*math.cos(3*a); P.append([math.sin(a)*q*r*k,(y+w*.55*max(0,-math.cos(3*a)))*h,math.cos(a)*q*r*1.12*k-.08])
    o.add(B,np.array(P)+c,[[j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i] for j in range(len(prof)-1) for i in range(n)],FIXED,plain(.10),'head')
def hat(name,prof,col,sz=1.18,tilt=-.05,wob=.02,sex='man',slot=FIXED):
    def f(o,B): r,h=B.hr[0],B.hr[1]; lathe(o,B,[(a*r,b*h) for a,b in prof],slot,cloth0(col),B.hc+[0,0,-.08],18,sz=sz,tilt=tilt,wob=wob)
    ACC[name]=(sex,f)
hat('bowler',[(1.10,.40),(1.62,.42),(1.66,.49),(1.18,.50),(1.16,.86),(.86,1.20),(.45,1.32),(.02,1.35)],(.10,.095,.09))
hat('topper',[(1.10,.40),(1.66,.42),(1.70,.49),(1.12,.50),(1.06,1.10),(1.12,1.75),(1.08,1.78),(.02,1.80)],(.075,.075,.085))
@acc('man')
def flatcap(o,B): c=B.hc; r,h=B.hr[0],B.hr[1]; lathe(o,B,[(r*1.12,.38*h),(r*1.40,.54*h),(r*1.42,.78*h),(r*1.05,1.10*h),(.02,1.18*h)],SECOND,plain(1.05),c+[0,0,.02],16,sz=1.30,tilt=.12,wob=.05); lathe(o,B,[(r*.95,.40*h),(r*1.0,.44*h),(.02,.50*h)],SECOND,plain(.8),c+[0,0,B.hr[2]*.72],12,sz=.72,tilt=.22)
@acc('man')
def ballcap(o,B): c=B.hc; r,h=B.hr[0],B.hr[1]; lathe(o,B,[(r*1.12,.34*h),(r*1.16,.62*h),(r*1.0,.98*h),(r*.62,1.20*h),(.02,1.26*h)],MAIN,plain(.8),c+[0,0,-.06],16,sz=1.20); lathe(o,B,[(r*.92,.36*h),(r*.95,.40*h),(.02,.47*h)],TRIM,plain(1),c+[0,0,B.hr[2]*.95],12,sz=.95,tilt=.12)
@acc('man')
def beanie(o,B): c=B.hc; r,h=B.hr[0],B.hr[1]; lathe(o,B,[(r*1.14,.30*h),(r*1.24,.34*h),(r*1.24,.56*h),(r*1.14,.60*h),(r*1.06,.98*h),(r*.62,1.26*h),(.02,1.32*h)],SECOND,plain(1.2),c+[0,0,-.10],16,sz=1.20,tilt=-.10,wob=.03)
@acc('man')
def headcloth(o,B): cap(o,B,TRIM,.24,(1,1,1),wide=.18,ear=False,rough=.03,smooth=3,edge=.12); fall(o,B,TRIM,(1,1,1),B.J[2,1]+1.0,off=.16,front=.05)
@acc('woman')
def fem_bob(o,B):
    cap(o,B,HAIR,.20,(1,1,1),wide=.10,ear=False,rough=.05); fall(o,B,HAIR,(1,1,1),B.J[3,1]+.05,off=.05,front=.30); r,h=B.hr[0],B.hr[1]; lathe(o,B,[(r*1.20,.44*h),(r*1.23,.46*h),(r*1.23,.60*h),(r*1.18,.62*h)],METAL,(1.15,.85,.32),B.hc+[0,0,-.06],18,sz=1.20)
@acc('woman')
def bonnet(o,B): cap(o,B,HAIR,.16,(1,1,1),wide=.05,rough=.06); r,h=B.hr[0],B.hr[1]; lathe(o,B,[(r*1.50,.10*h),(r*1.56,.0),(r*1.22,-.55*h),(r*1.10,-1.0*h),(.02,-1.10*h)],SECOND,plain(1.1),B.hc+[0,.18*h,-.10],18,tilt=1.70,wob=.04); lathe(o,B,[(r*1.24,-.42*h),(r*1.30,-.46*h),(r*1.22,-.66*h),(r*1.16,-.66*h)],TRIM,(1,1,1),B.hc+[0,.18*h,-.10],18,tilt=1.70)
@acc('woman')
def fem_tail(o,B):
    cap(o,B,HAIR,.16,(1,1,1),wide=.05,rough=.07); P=[]; n=8; rows=9
    for j in range(rows+1): t=j/rows; r=(.12+.42*math.sin(min(1,t*1.5)*math.pi*.62))*(1-t**4*.85); z=B.hc[2]-B.hr[2]*1.0-.75*math.sin(t*2.2)+.10; y=B.hc[1]+.55-2.7*t**1.35; P+=[[math.sin(i*math.tau/n)*r*.8,y+math.cos(i*math.tau/n)*r*.25,z+math.cos(i*math.tau/n)*r*.7] for i in range(n)]
    o.add(B,P,[[(j+1)*n+i,(j+1)*n+(i+1)%n,j*n+(i+1)%n,j*n+i] for j in range(rows) for i in range(n)],HAIR,lambda p:np.ones((len(p),3))*(1+.4*nz(p*[2,.5,2],2))[:,None],'body')
@acc('man')
def visor(o,B): c=B.hc; r,h=B.hr[0],B.hr[1]; lathe(o,B,[(r*1.10,-.02*h),(r*1.20,.02*h),(r*1.21,.30*h),(r*1.10,.34*h)],FIXED,(.10,.30,.40),c+[0,0,.10],18,sz=1.22); lathe(o,B,[(r*1.21,.12*h),(r*1.225,.13*h),(r*1.225,.18*h),(r*1.21,.19*h)],FIXED,LIT,c+[0,0,.11],18,sz=1.22)
@acc('man')
def hair_fin(o,B):      # it took an hour and a magnet
    c=B.hc; r,h=B.hr[0],B.hr[1]; cap(o,B,HAIR,.10,(1,1,1),wide=.03,rough=.03); n=9; P=[]
    for j in range(n):
        a=-.55+j/(n-1)*2.5; y,z=math.cos(a),-math.sin(a)+.05; q=.55+.45*math.sin(min(1,(j+1.2)/n)*math.pi)
        for x,k in((-.22,1.02),(0,1.02+.62*q),(.22,1.02)): P.append([c[0]+x*r*(1.25 if k<1.1 else 1),c[1]+y*h*k,c[2]+z*B.hr[2]*k])
    o.add(B,P,[[j*3+i,j*3+i+1,j*3+i+4,j*3+i+3] for j in range(n-1) for i in range(2)],HAIR,plain(1.1),'body')
@acc('woman')
def fem_orb(o,B):      # two buns and a halo to hold them on
    cap(o,B,HAIR,.18,(1,1,1),wide=.06,rough=.05); c=B.hc; r,h=B.hr[0],B.hr[1]
    for q in(-1,1): lathe(o,B,[(.02,-.52),(.40,-.36),(.54,0),(.40,.36),(.02,.52)],HAIR,plain(1),c+[q*r*.78,h*.98,-.35],9,mode='body')
    lathe(o,B,[(r*1.20,.52*h),(r*1.24,.53*h),(r*1.24,.60*h),(r*1.20,.61*h)],FIXED,LIT,c+[0,0,-.06],18,sz=1.20)
bpy.ops.wm.read_factory_settings(use_empty=True); H=Human(sys.argv[1]); G={}; M={}; keep={}
only=sys.argv[2:]
for n,(rec,f) in T.items():
    if only and not n.endswith(tuple(only)): continue
    b=n[:-2]
    if b not in keep: keep[b]=Body(H,rec)      # H.v is only this body until the next one is made
    B=keep[b]; o=Out(); f(o,B); G[n]=o.join(B); M[n]={'j':(B.J*K).round(5).tolist(),'hc':(B.hc*K).round(5).tolist(),'hr':(B.hr*K).round(5).tolist(),'tall':round(float(B.v[B.bi,1].max()*K),4)}
for a,(sx,fa) in ACC.items(): B=keep.get(sx) or keep.setdefault(sx,Body(H,who_[sx][0])); o=Out(); fa(o,B); G['+'+a]=o.join(B,ao=False)
save('assets/mesh/wardrobe.bin',G,{'bones':BONES,'parent':PARENT,'who':M}); import gzip; q=open('assets/mesh/wardrobe.bin','rb').read(); open('assets/mesh/wardrobe.bin','wb').write(gzip.compress(q,9,mtime=0)); print(len(G),{n:len(g['p']) for n,g in G.items() if n[:3]=='man' or n[0]=='+'})
