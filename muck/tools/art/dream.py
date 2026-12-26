"""What each ambition adds: the royal dairy, the market and the crooked cottage, and what goes up along the streets. python tools/art/dream.py"""
import os; H=os.path.dirname(os.path.abspath(__file__))
exec(open(H+'/more.py').read().split('# ---- hospital')[0] if '# ---- hospital' in open(H+'/more.py').read() else open(H+'/more.py').read().split("@model('")[0])
O.clear(); M_=.0
def churn(k,x,z,s=1.0): k.tube([(x,0,z),(x,.24*s,z),(x,.31*s,z),(x,.37*s,z),(x,.40*s,z)],[.10*s,.10*s,.055*s,.055*s,.075*s],METAL,(1.0,.98,.92),12)
def cheese(k,p,r=.12,c=(1.15,.86,.34)): x,y,z=p; k.tube([(x,y,z),(x,y+.02,z),(x,y+.10,z),(x,y+.12,z)],[r*.94,r,r,r*.92],PLASTER,c,16)
def crown(k,p,s=1.0): x,y,z=p; k.box((x,y,z),(.26*s,.05*s,.03),ROCK,GOLD); [k.face([(x+(i-1.5)*.087*s-.043*s,y+.05*s,z+.016),(x+(i-1.5)*.087*s+.043*s,y+.05*s,z+.016),(x+(i-1.5)*.087*s,y+.15*s,z+.016)],ROCK,GOLD) for i in range(4)]
@model('dairy',501)
def _(k):    # lime-washed, spotless, and a crown over the door that nobody asked for
    k.box((-.22,0,-.20),(2.02,1.10,1.22),STONE,(1.18,1.16,1.10),n=3,jit=.01); k.slates(2.36,1.56,.72,1.08,tint=(.78,.86,1.0)) if False else None
    k.m=Matrix.Translation((-.22,0,-.20)); k.thatch(2.44,1.62,.76,1.06,th=.15,tint=(1.02,.96,.84),seed=5); k.m=Matrix()
    doorway(k,(-.22,0,.415),.52,.86); crown(k,(-.22,.98,.45),1.25)
    for x in(-.92,.50): window(k,(x,.46,.415),w=.30,h=.30)
    k.box((1.12,0,-.30),(.62,.07,.92),BOARDS,(1.0,.9,.76)); [k.beam((x,0,z),(x,.98 if z<0 else .84,z),.06) for x in(.86,1.40) for z in(-.74,.16)]; k.face([(.76,1.04,-.84),(.76,.86,.28),(1.48,.86,.28),(1.48,1.04,-.84)],BOARDS,(.92,.80,.64)); k.face([(1.48,1.0,-.84),(1.48,.82,.28),(.76,.82,.28),(.76,1.0,-.84)],BOARDS,(.5,.42,.34))
    for y in(.30,.58): k.box((1.12,y,-.52),(.56,.035,.34),BOARDS,(1.0,.88,.70)); [cheese(k,(1.12+q*.17,y+.036,-.50),.078,((1.15,.86,.34),(1.1,.98,.70),(1.0,.42,.26))[(q+int(y*9))%3]) for q in(-1,0,1)]
    [churn(k,x,z,s) for x,z,s in((-.98,.66,1.0),(-.74,.72,.9),(.44,.68,1.0),(.70,.74,.85))]; cheese(k,(1.0,.07,.0),.15); cheese(k,(1.0,.19,.0),.14,(1.1,.98,.70)); bucket(k,(1.28,.0,.62))
STR=[((.62,.12,.10),(.92,.88,.78)),((.16,.28,.44),(.92,.88,.78)),((.66,.48,.12),(.90,.86,.76)),((.18,.36,.20),(.92,.88,.78))]
def stall(k,x,z,w,c,goods,turn=0):
    k.m=Matrix.Translation((x,0,z))@Matrix.Rotation(turn,4,'Y')
    k.box((0,0,.06),(w,.40,.38),BOARDS,(.92,.80,.64),n=2,jit=.006); k.box((0,.40,.06),(w+.06,.035,.46),BOARDS,(1.1,.98,.80)); [k.beam((q*w/2,0,z_),(q*w/2,h,z_),.045) for q in(-1,1) for z_,h in((-.24,1.12),(.30,.96))]
    n=7; [k.face([(-w/2-.05+(w+.1)*i/n,1.18,-.32),(-w/2-.05+(w+.1)*i/n,.98,.44),(-w/2-.05+(w+.1)*(i+1)/n,.98,.44),(-w/2-.05+(w+.1)*(i+1)/n,1.18,-.32)],CLOTH,c[i%2]) for i in range(n)]
    [k.face([(-w/2-.05+(w+.1)*i/n,.98,.44),(-w/2-.05+(w+.1)*i/n+.02,.88,.45),(-w/2-.05+(w+.1)*(i+1)/n-.02,.88,.45),(-w/2-.05+(w+.1)*(i+1)/n,.98,.44)],CLOTH,c[i%2]) for i in range(n)]; k.face([(w/2+.05,1.17,-.32),(w/2+.05,.97,.44),(-w/2-.05,.97,.44),(-w/2-.05,1.17,-.32)],CLOTH,tuple(q*.5 for q in c[1]))
    r=k.r
    if goods=='veg': [k.blob((-w*.40+i*.082,.475+.02*(i%2),.0+.11*(i%3)),(.045,.043,.045),THATCH,((1.2,.50,.20),(.50,.80,.30),(.95,.26,.18))[i//4%3],1,.15) for i in range(int(w*.8/.082))]
    if goods=='cloth': [k.box((-w*.34+i*.16,.435,.06),(.13,.05+.03*(i%3),.30),CLOTH,STR[i%4][0]) for i in range(int(w*.72/.16)+1)]
    if goods=='bread': [k.blob((-w*.36+i*.13,.475,.03+.10*(i%2)),(.072,.042,.05),PLASTER,(.92,.58,.28),2,.08) for i in range(int(w*.74/.13)+1)]
    if goods=='pots': [k.tube([(-w*.36+i*.17,.435,.05),(-w*.36+i*.17,.50,.05),(-w*.36+i*.17,.58,.05),(-w*.36+i*.17,.61,.05)],[.04,.072,.04,.05],TILE,((1.1,.72,.5),(.6,.7,.8))[i%2],10) for i in range(int(w*.74/.17)+1)]
    k.m=Matrix()
@model('market',502)
def _(k):    # four stalls round a pole, and everybody shouting
    [k.box((-1.2+i*.40,0,-.75+j*.375),(.39,.022,.365),COBBLE,(q,q*.98,q*.94)) for i in range(7) for j in range(5) for q in(k.r.uniform(.82,1.04),)]
    stall(k,-.86,-.46,1.0,STR[0],'veg'); stall(k,.42,-.50,1.06,STR[1],'bread'); stall(k,-.98,.46,.80,STR[2],'pots',.22); stall(k,.98,.42,.80,STR[3],'cloth',-.22)
    k.beam((.0,0,.12),(.0,1.75,.12),.07,seg=3); k.blob((0,1.79,.12),(.06,.06,.06),ROCK,GOLD,2,0)
    for j,(x,z) in enumerate(((-1.36,-.80),(1.36,-.80),(-1.30,.72),(1.30,.72))):
        P=[V((x*u,1.66-.62*u-.30*math.sin(u*math.pi),.12+(z-.12)*u)) for u in[i/9 for i in range(10)]]; k.tube([tuple(p) for p in P],[.006]*10,CLOTH,(.7,.64,.5),4,cap=False)
        for i in range(1,9): p=P[i]; d=(P[i]-P[i-1]).normalized()*.055; k.face([tuple(p-d),tuple(p+V((0,-.13,0))),tuple(p+d)],CLOTH,STR[(i+j)%4][i%2 and 0]); k.face([tuple(p+d),tuple(p+V((0,-.13,0))),tuple(p-d)],CLOTH,STR[(i+j)%4][0])
    barrel(k,(.02,0,.62),.75); sack(k,(.30,0,.66),.9); k.box((-.30,0,.68),(.26,.17,.20),BOARDS,(.9,.78,.6))
def shroom(k,x,z,s=1.0,c=(.75,.12,.08)): k.tube([(x,0,z),(x+.01*s,.10*s,z),(x,.20*s,z)],[.045*s,.032*s,.03*s],PLASTER,(1.05,1.0,.90),8); k.grid(lambda u,v:(x+C(u*T)*.13*s*C(v*math.pi/2),.17*s+.10*s*Sn(v*math.pi/2),z-Sn(u*T)*.13*s*C(v*math.pi/2)),12,5,LEATHER,c); [k.blob((x+C(a)*.085*s,.17*s+.077*s,z+Sn(a)*.085*s),(.02*s,.01*s,.02*s),PLASTER,W,1,0) for a in(0,1.3,2.5,3.8,5.0)]
def glim(k,p,s=1.0,c=(.45,1.0,.42)): x,y,z=p; [bar(k,(x+a*.05*s,y,z+b*.05*s),(x+a*.05*s,y+.15*s,z+b*.05*s),.012,ROCK,IRON) for a in(-1,1) for b in(-1,1)]; k.box((x,y+.01,z),(.085*s,.13*s,.085*s),RENDER,c,tag=GLOW); k.box((x,y+.15*s,z),(.14*s,.03*s,.14*s),ROCK,IRON,taper=.4); k.box((x,y-.02*s,z),(.13*s,.025*s,.13*s),ROCK,IRON)
@model('cot',503)
def _(k):    # it leans, and it was not built that way
    k.m=Matrix.Translation((-.10,0,-.14))@Matrix.Rotation(.055,4,'Z'); k.box((0,0,0),(1.12,.98,1.02),PLASTER,(.62,.60,.50),n=3,jit=.025); [k.beam((s*.56,0,q*.51),(s*.53,1.0,q*.50),.10,seg=3,jit=.02) for s in(-1,1) for q in(-1,1)]; k.beam((-.6,.98,.52),(.6,1.0,.52),.09,seg=3); k.beam((-.10,.02,.525),(.50,.94,.525),.06)
    doorway(k,(-.20,0,.515),.36,.72); window(k,(.30,.42,.515),w=.24,h=.24)
    N=9
    for i in range(N):      # a tall roof that has thought better of it half way up
        q=i/N; q2=(i+1)/N; f=lambda q:(.30*q**2.2,.96+1.35*q,-.02*q); a,b=f(q),f(q2); w0,w1=.86*(1-q)**.85+.02,.86*(1-q2)**.85+.02
        k.grid(lambda u,v:tuple(V((a[0]+C(u*T)*w0,a[1],a[2]-Sn(u*T)*w0*.92)).lerp(V((b[0]+C(u*T)*w1*1.10,b[1]+.05,b[2]-Sn(u*T)*w1*1.10*.92)),v)),16,1,THATCH,(.50+.05*(i%2),.46+.05*(i%2),.40),lambda u,v:(u*3.2,q+v*.2))
    k.grid(lambda u,v:(C(u*T)*.86*(1-v),.97,Sn(u*T)*.80*(1-v)),16,2,THATCH,(.26,.23,.20),lambda u,v:(u*3,v)); k.m=Matrix()
    k.tube([(.46,.0,-.60),(.50,1.2,-.58),(.44,1.75,-.55),(.56,2.02,-.56)],[.13,.11,.10,.09],STONE,(.62,.62,.58),9,jit=.10)
    k.beam((.60,0,.50),(.66,1.18,.50),.05,seg=3); k.beam((.66,1.12,.50),(.88,1.16,.52),.035); glim(k,(.87,.94,.52),1.1)
    k.tube([(.44,.10,.74),(.44,.14,.74),(.44,.27,.74),(.44,.32,.74)],[.09,.16,.165,.13],ROCK,(.10,.10,.11),14); k.tube([(.44,.30,.74),(.44,.305,.74)],[.125,.125],RENDER,(.35,.95,.38),14,tag=GLOW); [k.beam((.44+C(a)*.20,0,.74+Sn(a)*.20),(.44-C(a)*.05,.08,.74-Sn(a)*.05),.04,layer=BARK) for a in(0,2.1,4.2)]
    [shroom(k,x,z,s,c) for x,z,s,c in((-.86,.52,1.0,(.75,.12,.08)),(-.72,.74,.72,(.75,.12,.08)),(-.92,.20,.6,(.55,.30,.62)),(.86,-.10,.85,(.55,.30,.62)))]
    k.beam((-.64,0,.46),(-.56,.98,.42),.028); k.tube([(-.65,.0,.465),(-.64,.12,.46),(-.625,.27,.455)],[.085,.07,.022],THATCH,(.95,.80,.5),8,jit=.2)
# ---- one of these at the corner of a street: more of them the further along you are
@model('dairymark',504)
def _(k): k.beam((0,0,0),(0,1.36,0),.05,seg=2); k.beam((-.02,1.28,0),(.42,1.28,0),.035); [k.face([(.05,1.26,.012*s),(.40,1.26,.012*s),(.40,.74,.012*s),(.225,.62,.012*s),(.05,.74,.012*s)][::s],CLOTH,(.16,.26,.46)) for s in(1,-1)]; crown(k,(.225,1.04,.0),.85); [k.blob((.225+x,.90+y,.018),(a,b,.006),RENDER,c,1,0) for x,y,a,b,c in((0,0,.075,.055,W),(0,-.035,.05,.03,(.86,.62,.58)),(-.085,.02,.03,.015,W),(.085,.02,.03,.015,W))]; churn(k,-.20,.06,.95); churn(k,-.36,-.06,.8)
@model('marketmark',505)
def _(k):
    for x in(-.55,.55): k.beam((x,0,0),(x,1.42,0),.05,seg=2); k.blob((x,1.45,0),(.045,.045,.045),ROCK,GOLD,2,0)
    P=[V((-.55+1.1*i/9,1.36-.24*math.sin(i/9*math.pi),0)) for i in range(10)]; k.tube([tuple(p) for p in P],[.006]*10,CLOTH,(.7,.64,.5),4,cap=False)
    for i in range(1,9): p=P[i]; [k.face([tuple(p+V((-.055,0,0))),tuple(p+V((0,-.15,0))),tuple(p+V((.055,0,0)))][::s],CLOTH,STR[i%4][0]) for s in(1,-1)]
    k.box((.40,0,.12),(.30,.20,.24),BOARDS,(.95,.82,.64)); [k.blob((.31+i%3*.09,.215,.07+i//3*.10),(.045,.042,.045),THATCH,((1.2,.40,.18),(.55,.85,.3))[i%2],1,.15) for i in range(6)]
@model('refugemark',506)
def _(k): k.beam((0,0,0),(.05,.62,0),.055,layer=BARK,seg=2); k.beam((.05,.60,0),(-.02,1.12,.01),.045,layer=BARK,seg=2); k.beam((-.02,1.10,.01),(.24,1.18,.01),.032,layer=BARK); glim(k,(.23,.94,.01),1.35); [shroom(k,x,z,s,c) for x,z,s,c in((-.22,.10,1.0,(.75,.12,.08)),(.20,.16,.62,(.55,.30,.62)),(-.10,.26,.6,(.75,.12,.08)))]
export(O,'assets/mesh/dream.glb'); print(sum(len(o.data.polygons) for o in O))
