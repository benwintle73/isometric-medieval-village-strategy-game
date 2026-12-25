"""Every building. python tools/art/buildings.py"""
import sys,os; sys.path.insert(0,os.path.dirname(__file__)); from kit import *
def frame_house(k,w,d,h,r,plinth=.2,tint=(1,1,1),th=(1,1,1),over=.24,door=-.3,wins=(.36,),side=True,roof='thatch'):
    x,z=w/2,d/2; k.box((0,0,0),(w+.09,plinth,d+.09),STONE,n=4,jit=.012); k.box((0,plinth-.01,0),(w,h-plinth+.02,d),PLASTER,tint,n=6,jit=.006,skip=('-y','+y'))
    for sx in (-1,1):   # gables
        n=5
        for i in range(n):
            a,b=i/n*2-1,(i+1)/n*2-1; p=[(sx*x,h,a*z),(sx*x,h,b*z),(sx*x,h+r*(1-abs(b)),b*z),(sx*x,h+r*(1-abs(a)),a*z)]
            p=[q for j,q in enumerate(p) if j==0 or (V(q)-V(p[j-1])).length>1e-4]; k.face(p if sx<0 else p[::-1],PLASTER,tint)
    B=lambda a,b,s=.085:k.beam(a,b,s,seg=2,tint=(.92,.9,.88))
    for sx in (-1,1):
        for sz in (-1,1): B((sx*x,plinth-.02,sz*z),(sx*x,h+.02,sz*z),.115)
        B((sx*x,h,-z),(sx*x,h,z),.1); B((sx*x,plinth+.03,-z),(sx*x,plinth+.03,z)); B((sx*x,h,0),(sx*x,h+r-.02,0),.08); B((sx*(x+.005),h+.02,-z*.55),(sx*(x+.005),h+r*.62,-z*.02),.06); B((sx*(x+.005),h+.02,z*.55),(sx*(x+.005),h+r*.62,z*.02),.06)
        B((sx*(x+.005),plinth+.05,z*.95),(sx*(x+.005),h-.06,z*.45),.065); B((sx*(x+.005),plinth+.05,-z*.95),(sx*(x+.005),h-.06,-z*.45),.065)
    for sz in (-1,1):
        B((-x,h,sz*z),(x,h,sz*z),.1); B((-x,plinth+.03,sz*z),(x,plinth+.03,sz*z)); 
        for q in (-.5,0,.5): 
            if sz<0 or abs(q*w-door)>.28 and all(abs(q*w-v)>.2 for v in wins): B((q*w,plinth,sz*(z+.005)),(q*w,h,sz*(z+.005)),.07)
    doorway(k,(door,0,z+.01))
    for v in wins: window(k,(v,plinth+(h-plinth)*.36,z+.015))
    if side: window(k,(x+.015,plinth+(h-plinth)*.36,.03),True)
    if roof=='thatch': k.thatch(w+over*1.7,d+over*2,r*(1+over*2/d)+.03,h-r*over*2/d,tint=th,seed=k.r.random()*20)
    else: k.slates(w+over*1.5,d+over*2,r*(1+over*2/d)+.02,h-r*over*2/d)
def doorway(k,p,w=.42,h=.90,side=False):
    x,y,z=p; k.box((x,y+.02,z-.05),(w,h,.05),BOARDS,(.12,.1,.09)); k.box((x,y+.03,z-.02),(w-.03,h-.04,.05),BOARDS,(.80,.72,.66),jit=.004)
    for s in (-1,1): k.beam((x+s*w/2,y,z),(x+s*w/2,y+h+.03,z),.075)
    k.beam((x-w/2-.06,y+h+.04,z+.01),(x+w/2+.06,y+h+.04,z+.01),.095)
    for q in (.22,.6): k.box((x-.03,y+q,z+.03),(w-.12,.035,.012),ROCK,(.32,.31,.32))
    k.box((x+w*.3,y+.40,z+.03),(.03,.07,.035),ROCK,(.4,.4,.42)); k.box((x,0,z+.12),(w+.12,.05,.22),STONE,(.9,.9,.9),jit=.012)
def window(k,p,side=False,w=.25,h=.28):
    x,y,z=p; keep=k.m.copy(); k.m=k.m@Matrix.Translation((x,y,z))@(Matrix.Rotation(math.pi/2,4,'Y') if side else Matrix())
    k.box((0,0,-.03),(w,h,.03),PLASTER,(.10,.11,.13),tag=WINDOW)
    for s in (-1,1): k.beam((s*w/2,-.03,0),(s*w/2,h+.03,0),.045); k.beam((s*(w/2+.10),.01,.012),(s*(w/2+.10),h-.01,.012),.15,.02,BOARDS,(.72,.66,.6),up=(0,0,1))
    k.beam((-w/2-.05,-.02,.012),(w/2+.05,-.02,.012),.06); k.beam((-w/2-.04,h+.02,0),(w/2+.04,h+.02,0),.05); k.beam((0,0,-.002),(0,h,-.002),.022,jit=.002); k.beam((-w/2,h/2,-.002),(w/2,h/2,-.002),.022,jit=.002); k.m=keep
def chimney(k,p,y0,y1,s=.32):
    x,z=p; k.box((x,y0,z),(s,y1-y0,s),STONE,(.92,.9,.88),n=3,jit=.014,taper=.86); k.box((x,y1,z),(s*1.0,.07,s*1.0),STONE,(.7,.68,.66),jit=.01); k.box((x,y1+.065,z),(s*.5,.012,s*.5),MUD,(.12,.1,.1))
def barrel(k,p,s=1.0):
    x,y,z=p; k.tube([(x,y+a*s,z) for a in (0,.08,.17,.26,.34)],[b*s for b in (.115,.14,.15,.14,.115)],BOARDS,(.85,.75,.66),12)
    for a in (.06,.28): k.tube([(x,y+a*s,z),(x,y+(a+.028)*s,z)],[.143*s,.146*s],ROCK,(.34,.33,.33),12,False)
def sack(k,p,s=1.0,t=(.62,.54,.42)): x,y,z=p; k.blob((x,y+.12*s,z),(.13*s,.15*s,.12*s),CLOTH,t,2,.3); k.tube([(x,y+.24*s,z),(x+.01,y+.32*s,z)],[.035*s,.06*s],CLOTH,t,7)
def logs(k,p,n=3,L=.6,ang=0):
    x,y,z=p; r=.062
    for row in range(n):
        for i in range(n-row): q=(i-(n-row-1)/2)*2.05*r; k.tube([(x-L/2,y+r+row*1.75*r,z+q),(x+L/2+k.r.uniform(-.05,.05),y+r+row*1.75*r,z+q)],[r,r*.95],BARK,(1,.95,.9),7,jit=.08)
def bucket(k,p,s=1.0,t=(.85,.75,.66)): x,y,z=p; k.tube([(x,y,z),(x,y+.15*s,z)],[.062*s,.085*s],BOARDS,t,10); k.tube([(x,y+.10*s,z),(x,y+.12*s,z)],[.083*s,.085*s],ROCK,(.35,.35,.35),10,False); k.tube([(x,y+.151*s,z),(x,y+.153*s,z)],[.07*s,.07*s],MUD,(.14,.17,.2),10)
def wheel(k,c,r=.2):
    x,y,z=c; P=[(x+math.cos(i*math.tau/14)*r,y+math.sin(i*math.tau/14)*r,z) for i in range(15)]; k.tube(P,[.022]*15,TIMBER,(.8,.76,.72),5,False)
    for i in range(6): a=i*math.tau/6; k.beam((x,y,z),(x+math.cos(a)*r,y+math.sin(a)*r,z),.02,jit=.001)
    k.tube([(x,y,z-.04),(x,y,z+.04)],[.035,.035],TIMBER,(.7,.7,.7),7)
O=[]
def model(name,seed=1):
    def go(f):
        k=Kit(seed); f(k); O.append(k.finish(name)); print(name,len(O[-1].data.polygons)); return f
    return go
fresh()
@model('hut0',3)
def _(k): frame_house(k,1.62,1.34,1.10,.86,th=(1,1,1)); chimney(k,(-.44,-.32),1.0,2.12); barrel(k,(.86,0,.86)); logs(k,(.98,0,-.38),3,.34); k.box((.36,.40,.77),(.30,.07,.10),BOARDS,(.8,.7,.6)); [k.blob((.25+i*.075,.50,.77),(.045,.05,.045),CLOTH,[(.45,.16,.14),(.62,.52,.2),(.30,.38,.17)][i%3],1) for i in range(4)]
@model('hut1',8)
def _(k): frame_house(k,1.62,1.34,1.08,.92,tint=(1.0,.88,.76),th=(.86,.84,.82),door=.32,wins=(-.36,)); chimney(k,(.42,-.30),1.0,2.14); logs(k,(-.55,0,.93),2,.42); bucket(k,(.80,0,.86)); k.beam((-.99,0,.2),(-.86,1.0,.05),.035,tint=(1,.95,.9)); 
@model('hut2',14)
def _(k): frame_house(k,1.62,1.34,1.10,.84,tint=(.93,.95,.86),th=(1.08,.98,.82)); chimney(k,(-.44,-.32),1.0,2.10); sack(k,(.80,0,.80)); sack(k,(.92,0,.60),.9); barrel(k,(.62,0,.90),.85); wheel(k,(-.78,.22,.80),.21)
@model('well',5)
def _(k):
    n=14
    for row in range(4):
        for i in range(n): a=(i+.5*(row%2))*math.tau/n; k.m=Matrix.Rotation(-a,4,'Y')@Matrix.Translation((.36,row*.095,0)); t=k.r.uniform(.75,1.05); k.box((0,0,0),(.13,.092,.155),STONE,(t,t,t*.97),jit=.012)
    k.m=Matrix(); k.tube([(0,.24,0),(0,.245,0)],[.31,.31],MUD,(.10,.15,.18),14)
    for x in (-.40,.40): k.beam((x,0,0),(x,1.12,0),.075,seg=2)
    k.tube([(-.47,.86,0),(.50,.86,0)],[.045,.045],TIMBER,(.9,.85,.8),8); k.tube([(.02+i*.025,.86,0) for i in range(7)],[.06]*7,CLOTH,(.55,.46,.33),8); k.beam((.50,.86,0),(.50,.72,.06),.025); k.beam((.50,.72,.06),(.60,.72,.06),.025); k.tube([(.05,.86,.055),(.05,.55,.055)],[.009,.009],CLOTH,(.55,.46,.33),4); bucket(k,(.05,.41,.055),.95); bucket(k,(.46,0,.40),.95)
    k.thatch(1.12,.92,.36,1.02,th=.10,nx=7,nz=4,seed=4)
@model('coop',9)
def _(k):
    for x in (-.46,.46):
        for z in (-.52,.18): k.beam((x,0,z),(x,.40,z),.08)
    k.box((0,.36,-.17),(1.06,.52,.80),BOARDS,(.88,.78,.68),n=4,jit=.006)
    for sx in (-1,1): k.face([(sx*.53,.88,-.57),(sx*.53,.88,.23),(sx*.53,1.26,-.17)][::(-1 if sx>0 else 1)][::1],BOARDS,(.8,.7,.6))
    for x in (-.53,.53):
        for z in (-.57,.23): k.beam((x,.34,z),(x,.90,z),.06)
    k.beam((-.56,.88,.24),(.56,.88,.24),.06); k.box((-.12,.42,.235),(.28,.32,.012),MUD,(.12,.1,.09)); k.beam((-.28,.40,.25),(-.28,.76,.25),.035); k.beam((.04,.40,.25),(.04,.76,.25),.035); k.beam((-.31,.77,.25),(.07,.77,.25),.04)
    k.beam((-.12,.39,.25),(-.12,.02,.84),.22,.022,BOARDS,up=(0,1,0))
    for i in range(7): f=(i+.5)/7; k.beam((-.24,.40-.38*f,.26+.59*f),(0,.40-.38*f,.26+.59*f),.022)
    k.thatch(1.44,1.22,.50,.76,th=.12,nx=9,nz=5,seed=7,tint=(.95,.92,.88)); k.box((.60,0,.62),(.44,.12,.18),BOARDS,(.75,.68,.6)); k.box((.60,.095,.62),(.38,.02,.12),THATCH,(1.1,.95,.6)); [k.blob((-.62+k.r.uniform(-.22,.22),.0,.55+k.r.uniform(-.2,.2)),(.12,.03,.10),THATCH,(1,.92,.7),1) for i in range(5)]
@model('pasture',12)
def _(k):
    def rail(a,b,posts):
        a,b=V(a),V(b)
        for i in range(posts+1): p=a.lerp(b,i/posts); h=k.r.uniform(.56,.66); k.beam(p,p+V((k.r.uniform(-.03,.03),h,k.r.uniform(-.03,.03))),.085,tint=(1.05,1,.95),taper=.8)
        for i in range(posts):
            for y in (.22,.44): p,q=a.lerp(b,i/posts-.03),a.lerp(b,(i+1)/posts+.03); k.beam(p+V((0,y+k.r.uniform(-.03,.03),0)),q+V((0,y+k.r.uniform(-.03,.03),0)),.05,.07,tint=(1.15,1.08,1),jit=.01)
    rail((-2.42,0,-1.92),(2.42,0,-1.92),5); rail((-2.42,0,1.92),(-.55,0,1.92),2); rail((.55,0,1.92),(2.42,0,1.92),2); rail((-2.42,0,-1.92),(-2.42,0,1.92),4); rail((2.42,0,-1.92),(2.42,0,1.92),4)
    k.m=Matrix.Translation((1.5,0,-1.5)); [k.beam((-.5,.13,s*.16),(.5,.13,s*.16),.035,.24,BOARDS) for s in (-1,1)]; [k.beam((s*.5,.13,-.17),(s*.5,.13,.17),.035,.24,BOARDS) for s in (-1,1)]; k.box((0,.02,0),(.98,.17,.30),MUD,(.17,.24,.27)); k.m=Matrix()
    for i in range(3): bucket(k,(-2.05+i*.26,0,-1.55+.05*i),1.25,(.9,.8,.7))
    for i in range(3): k.tube([(-1.95+.02*i,.12+.0*i,-.9+i*.35),(-1.55+.02*i,.12,-.88+i*.35)],[.15,.15],THATCH,(1.15,1.02,.72),9,jit=.06) if i<2 else None
@model('field',2)
def _(k):
    k.grid(lambda u,v:((u-.5)*3.96,.015+.055*max(0,math.sin(v*math.tau*10))+.012*noise.noise(V((u*30,v*40,0)))-(.05 if u in(0,1) or v in (0,1) else 0),(v-.5)*3.96),16,60,MUD,lambda u,v:(.98,.90,.82) if math.sin(v*math.tau*10)>0 else (.66,.60,.55),lambda u,v:(u*3.96,v*3.96),flip=True)
@model('bakery',21)
def _(k):
    frame_house(k,2.45,1.34,1.12,.86,tint=(1,.92,.80),th=(.95,.90,.84),door=-.78,wins=(-.08,)); k.box((.78,.0,.70),(.86,.50,.60),STONE,n=3,jit=.014); k.blob((.78,.50,.70),(.44,.36,.36),PLASTER,(.80,.62,.48),3,.12); k.box((.78,.44,1.0),(.30,.24,.06),STONE,(.7,.65,.6)); k.box((.78,.46,1.025),(.22,.17,.02),MUD,(.95,.38,.10),tag=GLOW); chimney(k,(.78,.52),.6,2.42,.32)
    k.beam((-.35,1.16,.70),(-.35,1.16,1.06),.035); k.box((-.35,.80,1.0),(.02,.26,.0201),ROCK,(.3,.3,.3)); k.box((-.35,.78,1.0),(.05,.22,.32),BOARDS,(1.1,.9,.6)); sack(k,(-1.3,0,.84)); sack(k,(-1.12,0,.92),.9); sack(k,(-1.24,.22,.86),.85); logs(k,(1.34,0,.72),3,.34); k.box((.12,0,1.0),(.62,.32,.26),BOARDS,(.9,.8,.7)); [k.blob((-.08+i*.13,.36,1.0),(.065,.045,.085),LEATHER,(.72,.46,.22),1,.1) for i in range(4)]
@model('tower',31)
def _(k):
    k.box((0,0,0),(1.72,.16,1.72),STONE,(.8,.78,.75),n=4,jit=.02); k.box((0,.12,0),(1.42,2.0,1.42),STONE,n=8,jit=.013,taper=.90)
    for sx in (-1,1):
        for sz in (-1,1): k.box((sx*.69,.1,sz*.69),(.26,1.2,.26),STONE,(.9,.88,.86),n=3,jit=.012,taper=.72)
    for i in range(5):   # corbels under the wall-walk
        for s in (-1,1): q=-.56+i*.28; k.box((q,1.98,s*.70),(.10,.16,.16),STONE,(.8,.8,.8)); k.box((s*.70,1.98,q),(.16,.16,.10),STONE,(.8,.8,.8))
    k.box((0,2.12,0),(1.66,.10,1.66),BOARDS,(.8,.75,.7),n=3)
    for s in (-1,1):
        k.box((0,2.2,s*.76),(1.64,.20,.14),STONE,n=4,jit=.01); k.box((s*.76,2.2,0),(.14,.20,1.64),STONE,n=4,jit=.01)
        for q in (-.69,-.23,.23,.69): k.box((q,2.38,s*.76),(.25,.24,.15),STONE,jit=.012); k.box((s*.76,2.38,q),(.15,.24,.25),STONE,jit=.012)
    doorway(k,(0,.05,.73),.46,.92)
    for y,x,sd in ((1.35,0,0),(1.0,.70,1),(1.55,.68,1)): k.box((x if sd else 0,y,0 if sd else .682-.0*y),(.03 if sd else .08,.34,.08 if sd else .03),MUD,(.08,.08,.09))
    k.beam((0,2.2,0),(0,3.35,0),.05); k.grid(lambda u,v:(.03+u*.62,2.86+v*.40-u*.08*(1),.05*math.sin(u*7)*u),8,3,CLOTH,(.50,.13,.11)); k.grid(lambda u,v:(.03+u*.62,2.86+v*.40-u*.08*(1),.05*math.sin(u*7)*u-.004),8,3,CLOTH,(.50,.13,.11),flip=True)
    k.beam((.95,.35,.45),(.95,.35,1.05),.05); [k.beam((.95,0,z),(.95,.62,z),.05) for z in (.45,1.05)]; [(k.beam((1.02,0,.55+i*.16),(.96,1.12,.55+i*.16),.026,tint=(1.1,1,.9),jit=.002),k.tube([(.96,1.10,.55+i*.16),(.953,1.26,.55+i*.16)],[.025,.002],ROCK,(.62,.64,.68),5)) for i in range(3)]
    k.tube([(-.62,.30,.86),(-.63,.32,.90)],[.24,.22],BOARDS,(.42,.20,.17),14); k.blob((-.63,.32,.905),(.06,.06,.03),ROCK,(.55,.55,.58),2,0)
@model('church',41)
def _(k):
    k.m=Matrix.Translation((.36,0,0)); k.box((0,0,0),(2.12,.18,1.56),STONE,(.82,.8,.78),n=4,jit=.012); k.box((0,.14,0),(2.02,1.06,1.42),STONE,(1.06,1.04,1.0),n=6,jit=.01,skip=('+y',))
    for sx in (-1,1): p=[(sx*1.01,1.2,-.71),(sx*1.01,1.2,.71),(sx*1.01,2.1,0)]; k.face(p if sx<0 else p[::-1],STONE,(1.04,1.02,.98))
    k.slates(2.34,1.92,1.10,1.02)
    for x in (-.95,-.3,.35,1.0): k.box((x,0,.80),(.16,.95,.22),STONE,(.95,.93,.9),n=2,jit=.01,taper=.8)
    for i,x in enumerate((-.62,.03,.68)):
        for (yy,w,h) in ((.44,.22,.42),): k.box((x,yy,.715),(w,h,.03),PLASTER,[(.16,.26,.42),(.42,.16,.13),(.40,.32,.12)][i],tag=WINDOW); k.box((x,yy+h,.715),(w*.62,.10,.03),PLASTER,[(.16,.26,.42),(.42,.16,.13),(.40,.32,.12)][i],tag=WINDOW); [k.beam((x+s*(w/2+.02),yy-.02,.725),(x+s*(w/2+.02),yy+h,.725),.05,layer=STONE,tint=(1.1,1.08,1.04)) for s in (-1,1)]; [k.beam((x+s*(w/2+.02),yy+h,.725),(x,yy+h+.17,.725),.05,layer=STONE,tint=(1.1,1.08,1.04)) for s in (-1,1)]; k.beam((x,yy,.735),(x,yy+h+.08,.735),.02,layer=STONE)
    k.m=Matrix.Translation((-.98,0,0)); k.box((0,0,0),(1.02,.2,1.02),STONE,(.8,.78,.76),n=3,jit=.012); k.box((0,.16,0),(.92,2.20,.92),STONE,(1.04,1.02,.98),n=8,jit=.01,taper=.95); k.box((0,2.34,0),(.98,.08,.98),STONE,(.85,.83,.8),n=2)
    for i in range(4): k.m=Matrix.Translation((-.98,0,0))@Matrix.Rotation(i*math.pi/2,4,'Y'); k.grid(lambda u,v:((u-.5)*1.06*(1-v),2.40+1.35*v,.53*(1-v)),4,5,SLATE,uvf=lambda u,v:(u*1.06,v*1.45),smooth=False); k.box((0,1.72,.445),(.24,.40,.03),MUD,(.10,.10,.11)); [k.beam((-.12,1.78+j*.09,.465),(.12,1.78+j*.09,.465),.03,tint=(.8,.8,.8)) for j in range(4)]
    k.m=Matrix.Translation((-.98,0,0)); doorway(k,(0,.06,.49),.44,.92); k.beam((0,3.70,0),(0,4.12,0),.035,layer=ROCK,tint=(.75,.62,.30)); k.beam((-.12,3.95,0),(.12,3.95,0),.032,layer=ROCK,tint=(.75,.62,.30)); k.m=Matrix()
@model('wizard',51)
def _(k):
    n=16; R=lambda y:.80-.12*y-.03*math.sin(y*3)
    k.grid(lambda u,v:(math.cos(u*math.tau)*R(v*1.9)+.05*v*v,v*1.9,-math.sin(u*math.tau)*R(v*1.9)),20,8,STONE,(.92,.88,.90),lambda u,v:(u*4.6,v*1.9),smooth=False)
    k.tube([(.05,1.84,0),(.05,1.95,0)],[.74,.80],TIMBER,(.85,.8,.75),16)
    for i in range(8): a=i*math.tau/8; k.beam((.05+math.cos(a)*.60,1.55,math.sin(a)*.60),(.05+math.cos(a)*.78,1.90,math.sin(a)*.78),.06)
    k.tube([(.05,1.95,0),(.06,2.50,0)],[.76,.70],PLASTER,(.86,.82,.86),16,False)
    for i in range(8): a=(i+.5)*math.tau/8; k.beam((.05+math.cos(a)*.765,1.95,math.sin(a)*.765),(.06+math.cos(a)*.705,2.50,math.sin(a)*.705),.06)
    P=[(0,2.42,0,1.02),(.02,2.72,0,.74),(.06,3.06,0,.50),(.14,3.42,.0,.30),(.27,3.74,0,.15),(.42,3.95,0,.03)]; k.tube([p[:3] for p in P],[p[3] for p in P],SLATE,(.80,.78,.86),18,True,smooth=False)
    k.beam((.42,3.94,0),(.42,4.14,0),.02,layer=ROCK,tint=(.8,.66,.3)); k.blob((.42,4.17,0),(.055,.055,.055),ROCK,(1.1,.86,.35),1,0,tag=GLOW)
    doorway(k,(0,.03,.79),.42,.92); k.m=Matrix.Translation((.04,0,0))
    for a in (0,1.25,-1.25): k.m=Matrix.Translation((.05,0,0))@Matrix.Rotation(a,4,'Y'); window(k,(0,2.06,.745),False,.22,.27)
    k.m=Matrix.Rotation(.62,4,'Y'); window(k,(0,1.12,.70),False,.18,.28); k.m=Matrix()
    k.tube([(.86,.10,.66),(.86,.16,.66),(.86,.30,.66),(.86,.34,.66)],[.10,.17,.19,.16],ROCK,(.26,.26,.28),12); k.tube([(.86,.335,.66),(.86,.338,.66)],[.15,.15],MUD,(.30,.55,.24),12,tag=GLOW); [k.beam((.86+math.cos(a)*.16,0,.66+math.sin(a)*.16),(.86+math.cos(a)*.12,.14,.66+math.sin(a)*.12),.03,layer=ROCK,tint=(.3,.3,.3)) for a in (0,2.1,4.2)]
    [k.tube([(.86+math.cos(a)*.20,.03,.66+math.sin(a)*.20),(.86,.05,.66)],[.03,.025],BARK,(.5,.45,.4),5) for a in (.5,1.8,3.1,4.6)]; barrel(k,(-.72,0,.72),.9)
@model('site',61)
def _(k):   # unit scaffold, stretched to fit
    for x in (-.94,.94):
        for z in (-.94,.94): k.beam((x,0,z),(x+k.r.uniform(-.03,.03),1.35,z),.065,tint=(1.2,1.1,1))
    for y in (.55,1.1):
        for s in (-.94,.94): k.beam((-1,y,s),(1,y,s),.045,tint=(1.2,1.1,1)); k.beam((s,y,-1),(s,y,1),.045,tint=(1.2,1.1,1))
    k.beam((-.9,.05,.98),(.9,1.1,.98),.04,tint=(1.2,1.1,1)); k.box((0,1.12,.80),(1.7,.03,.28),BOARDS,(1.1,1,.9))
@model('crypt',71)
def _(k):
    g=(.72,.76,.72); k.box((0,0,0),(2.6,.22,2.4),STONE,g,n=4,jit=.02); k.box((0,.2,-.15),(1.95,1.25,1.65),STONE,g,n=6,jit=.016); [k.tube([(x,.22,.92),(x,.30,.92),(x,.32,.92),(x,1.34,.92),(x,1.36,.92),(x,1.46,.92)],[.20,.20,.14,.12,.18,.18],STONE,(.86,.9,.86),10) for x in (-.82,-.38,.38,.82)]
    k.box((0,1.44,.05),(2.3,.16,2.2),STONE,g,n=4,jit=.012); [k.face(p,STONE,g) for p in ([(-1.12,1.6,1.14),(1.12,1.6,1.14),(0,2.12,1.14)],[(1.12,1.6,-1.0),(-1.12,1.6,-1.0),(0,2.12,-1.0)])]
    k.m=Matrix.Rotation(math.pi/2,4,'Y'); k.slates(2.3,2.46,.56,1.58,tint=(.75,.8,.75)); k.m=Matrix(); k.box((0,.22,.69),(.62,1.0,.03),MUD,(.05,.06,.06)); k.m=Matrix.Translation((.42,.22,.86))@Matrix.Rotation(-.5,4,'Y'); k.box((0,0,0),(.55,.95,.09),STONE,(.6,.64,.6),n=2,jit=.012); k.m=Matrix()
    for s in (-1,1): k.blob((s*.06,.98,.71),(.022,.016,.012),ROCK,(.55,1.0,.35),1,0,tag=GLOW)
    for q in ((-1.1,.5),(1.15,.2),(-.95,1.25)): k.blob((q[0],.24,q[1]),(.2,.14,.17),ROCK,(.8,.85,.75),2,.5,flat=True)
    k.blob((0,1.80,1.17),(.13,.15,.08),PLASTER,(.86,.84,.76),2,.05); [k.blob((s*.045,1.82,1.245),(.028,.03,.02),MUD,(.08,.07,.07),1,0) for s in (-1,1)]
@model('grave',81)
def _(k): k.box((0,0,-.12),(.36,.42,.09),STONE,(.9,.92,.88),n=3,jit=.012); k.blob((0,.42,-.12),(.18,.11,.045),STONE,(.9,.92,.88),2,.05); k.blob((0,-.02,.26),(.22,.12,.40),MUD,(.95,.9,.82),2,.2)
@model('chest',82)
def _(k):
    k.box((0,0,0),(.52,.24,.34),BOARDS,(.72,.56,.44),n=2); k.tube([(-.26,.24,0),(.26,.24,0)],[.17,.17],BOARDS,(.78,.62,.48),12)
    for x in (-.18,.18): k.box((x,0,0),(.05,.26,.36),ROCK,(.42,.38,.32)); k.tube([(x-.025,.24,0),(x+.025,.24,0)],[.18,.18],ROCK,(.42,.38,.32),12,False)
    k.box((0,.17,.17),(.09,.12,.03),ROCK,(.95,.74,.32))
@model('trap',83)
def _(k): k.tube([(0,.0,0),(0,.02,0)],[.40,.38],MUD,(.30,.26,.24),12); [k.tube([(math.cos(a)*r,0,math.sin(a)*r),(math.cos(a)*r*1.05,.36,math.sin(a)*r)],[.032,.002],ROCK,(.55,.55,.58),5) for a,r in [(i*math.tau/6,.24) for i in range(6)]+[(0,0)]]
@model('teapot',84)
def _(k):
    t=(1.15,.88,.38); k.tube([(0,y,0) for y in (0,.03,.12,.24,.34,.42,.44)],[.16,.20,.29,.31,.25,.15,.14],ROCK,t,18,tag=GLOW); k.tube([(0,y,0) for y in (.44,.48,.51,.55,.60)],[.15,.10,.03,.05,.01],ROCK,t,14,tag=GLOW); k.tube([(.26,.16,0),(.40,.24,0),(.46,.40,0),(.55,.46,0)],[.07,.055,.035,.032],ROCK,t,9,tag=GLOW); k.tube([(-.27,.34,0),(-.42,.38,0),(-.48,.25,0),(-.40,.13,0),(-.28,.12,0)],[.025]*5,ROCK,t,7,tag=GLOW)
@model('shovel',85)
def _(k): k.tube([(0,.30,0),(.16,1.10,0)],[.025,.022],TIMBER,(1.4,1.2,1),8,tag=0); k.tube([(.07,1.12,0),(.25,1.08,0)],[.028,.028],TIMBER,(1.4,1.2,1),8); k.grid(lambda u,v:((u-.5)*.26*(1 if v>.35 else .35+v*1.8)-.045+.05*v,-.02+.36*v,.05*math.cos((u-.5)*3)),8,8,ROCK,(.95,.98,1.1),tag=GLOW); k.grid(lambda u,v:((u-.5)*.26*(1 if v>.35 else .35+v*1.8)-.045+.05*v,-.02+.36*v,.05*math.cos((u-.5)*3)-.008),8,8,ROCK,(.95,.98,1.1),tag=GLOW,flip=True)
@model('crown',88)
def _(k):
    g=(1.20,.86,.30); k.grid(lambda u,v:(.27*math.cos(u*math.tau),v*(.20+.13*abs(math.cos(u*math.tau*4))**3),-.27*math.sin(u*math.tau)),96,6,ROCK,g,tag=GLOW); k.grid(lambda u,v:(.255*math.cos(u*math.tau),v*(.20+.13*abs(math.cos(u*math.tau*4))**3),-.255*math.sin(u*math.tau)),96,6,ROCK,g,tag=GLOW,flip=True)
    for y in (.02,.13): k.tube([(.275*math.cos(a),y,.275*math.sin(a)) for a in [i*math.tau/24 for i in range(25)]],[.018]*25,ROCK,g,7,tag=GLOW)
    for i in range(8): a=i*math.tau/8; k.blob((.262*math.cos(a),.345,.262*math.sin(a)),(.032,.032,.032),ROCK,g,2,.02,tag=GLOW); a+=math.tau/16; k.blob((.275*math.cos(a),.075,.275*math.sin(a)),(.026,.032,.026),ROCK,((1.1,.12,.14),(.15,.35,1.0))[i%2],2,.02,tag=GLOW)
@model('cheese',89)
def _(k):
    y=(1.15,.82,.30); r=(.98,.62,.20); A,B=.35,math.tau-.35; k.grid(lambda u,v:(.42*math.cos(A+(B-A)*u),v*.30,-.42*math.sin(A+(B-A)*u)),40,4,PLASTER,r); k.grid(lambda u,v:(.42*(1-v)*math.cos(A+(B-A)*u),.30,-.42*(1-v)*math.sin(A+(B-A)*u)),40,5,PLASTER,r)
    for a,f in ((A,False),(B,True)): k.grid(lambda u,v:(.42*u*math.cos(a),v*.30,-.42*u*math.sin(a)),6,4,PLASTER,y,flip=f)
    for a,s in ((A,1),(B,-1)):
        for q,h,z in ((.14,.09,.030),(.26,.20,.040),(.34,.08,.028)): k.blob((q*math.cos(a)+.004,h,-q*math.sin(a)),(z,z,z*.6),MUD,(.62,.40,.12),2,.03)
@model('nest',86)
def _(k):
    P=[(.05,.0,0,.62),(.02,.22,0,.86),(0,.5,.02,.98),(-.02,.85,0,.94),(.02,1.2,0,.74),(.05,1.5,0,.44),(.08,1.68,0,.12)]
    k.grid(lambda u,v:(lambda i,f:(lambda a,b:((a[0]+(b[0]-a[0])*f)+math.cos(u*math.tau)*(a[3]+(b[3]-a[3])*f)*(1+.05*abs(math.sin(v*34))+.10*noise.noise(V((math.cos(u*math.tau)*2,v*5,math.sin(u*math.tau)*2)))),a[1]+(b[1]-a[1])*f,-math.sin(u*math.tau)*(a[3]+(b[3]-a[3])*f)*(1+.05*abs(math.sin(v*34)))))(P[i],P[i+1]))(min(5,int(v*6)),v*6-min(5,int(v*6))),24,30,LEATHER,lambda u,v:tuple(c*(.45+.45*abs(math.sin(v*34+3*noise.noise(V((math.cos(u*math.tau),v*3,math.sin(u*math.tau))))))+.35*noise.noise(V((math.cos(u*math.tau)*4,v*14,math.sin(u*math.tau)*4)))) for c in (.62,.55,.46)),lambda u,v:(u*4,v*2))
    for q in ((.10,.55,.93,.17),(.66,1.0,.60,.13),(-.62,.72,.66,.12)): k.blob(q[:3],(q[3],q[3],q[3]*.4),MUD,(.05,.04,.03),2,.05)
@model('ruin',87)
def _(k): [k.box((math.cos(i*2.4)*.11*i,0,math.sin(i*2.4)*.10*i),(.34,.14+.05*(i%3),.26),[STONE,TIMBER][i%2],(.7,.66,.62),jit=.05) for i in range(12)]
for i,(sx,t) in enumerate((((.62,.50,.52),(1,1,1)),((.70,.78,.56),(.92,.92,.95)),((.52,.40,.60),(1.05,1.02,.95)))):
    k=Kit(90+i); k.blob((0,sx[1]*.45,0),sx,ROCK,t,3,.55,1.3); k.blob((sx[0]*.8,.10,.25),(.28,.22,.26),ROCK,t,2,.5); k.blob((-.45,.08,.35),(.22,.17,.20),ROCK,t,2,.5); O.append(k.finish(f'rock{i}'))
export(O,'assets/mesh/buildings.glb'); print(sum(len(o.data.polygons) for o in O))
