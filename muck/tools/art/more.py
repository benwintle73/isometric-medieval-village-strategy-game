"""Hospital and stables through the ages, kennels, pens, and the two ages before the village: caves and pyramids. python tools/art/more.py"""
import sys,os; H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H); from kit import *
exec(open(H+'/town.py').read().split('# ---- gym, 3 by 2')[0].split('from kit import *',1)[1])
def boat(k,x,z,ang,col): k.m=Matrix.Translation((x,0,z))@Matrix.Rotation(ang,4,'Y'); k.grid(lambda u,v:((u-.5)*1.05,.26*math.sin(v*math.pi)*(1-(2*u-1)**4)**.5+.01,-math.cos(v*math.pi)*.20*max(.0,1-(2*u-1)**2)**.6),12,8,BOARDS,col); k.beam((-.50,.03,0),(.50,.03,0),.03); k.m=Matrix()
O=[]
REDX=(.72,.08,.07); HIDE=((.62,.44,.28),(.50,.34,.22),(.74,.58,.40)); BONE=(.93,.90,.80); SAND=(1.12,.92,.62); SANDD=(.92,.72,.46); BLUE=(.10,.30,.58); OCHRE=(.80,.34,.14)
def redcross(k,p,s=.2,tag=0): x,y,z=p; k.box((x,y-s*.17,z),(s,s*.34,.03),RENDER,REDX,tag=tag); k.box((x,y-s*.5,z+.002),(s*.34,s,.03),RENDER,REDX,tag=tag)
def cot(k,x,z,col=(.9,.88,.82)): k.box((x,.14,z),(.30,.06,.70),BOARDS,(.7,.6,.5)); [bar(k,(x+s*.12,0,z+t*.30),(x+s*.12,.15,z+t*.30),.035,TIMBER,(.8,.7,.6)) for s in(-1,1) for t in(-1,1)]; k.box((x,.20,z+.06),(.29,.05,.52),CLOTH,col,jit=.006); k.box((x,.20,z-.26),(.22,.07,.13),CLOTH,(1,1,1),jit=.006)
def hay(k,p,s=1.0): x,y,z=p; k.blob((x,y+.10*s,z),(.26*s,.17*s,.20*s),THATCH,(1.15,1.0,.70),2,.4,3)
def horseshoe(k,p,s=1.0,col=IRON): x,y,z=p; k.tube([(x+C(a)*.10*s,y+Sn(a)*.12*s,z) for a in [math.pi*.80-i*math.pi*1.6/10+0 for i in range(11)]],[.022*s]*11,ROCK,col,6)
def mud(k,w,d,h,c=(0,0),y=0,t=SAND,lip=True):
    x,z=c; k.box((x,y,z),(w,h,d),PLASTER,t,n=4,jit=.012,taper=.93)
    if lip: k.box((x,y+h,z),(w*.93,.09,.07),PLASTER,t) if False else [k.box(p,s,PLASTER,tuple(q*.96 for q in t),jit=.006) for p,s in(((x,y+h,z+d*.44),(w*.95,.11,.08)),((x,y+h,z-d*.44),(w*.95,.11,.08)),((x+w*.44,y+h,z),(.08,.11,d*.88)),((x-w*.44,y+h,z),(.08,.11,d*.88)))]; [k.beam((x-w*.40+i*w*.2,y+h-.10,z+d*.36),(x-w*.40+i*w*.2,y+h-.10,z+d*.53),.05,layer=BARK) for i in range(5)]
def jars(k,ps): [(k.tube([(x,0,z),(x,.05,z),(x,.17,z),(x,.26,z),(x,.30,z)],[.05,.09,.115,.05,.065],TILE,(1.15,.85,.62),12)) for x,z in ps]
def palm(k,x,z,h=1.5): k.tube([(x,0,z),(x+.05,h*.4,z),(x+.02,h*.75,z),(x+.10,h,z)],[.085,.065,.055,.05],BARK,(1.1,.95,.75),8,jit=.08); [k.grid(lambda u,v:(x+.10+C(a)*(u*.62)-Sn(a)*(v-.5)*.16*math.sin(max(.03,u)*math.pi)**.6,h+.22*math.sin(u*math.pi*.8)-.34*u*u,z+Sn(a)*(u*.62)+C(a)*(v-.5)*.16*math.sin(max(.03,u)*math.pi)**.6),7,2,THATCH,(.34,.52,.20),flip=f) for a in [i*T/8+.2 for i in range(8)] for f in(False,True)]
def frieze(k,x0,x1,y,z,h=.09): n=round((x1-x0)/.12); w=(x1-x0)/n; [k.box((x0+w*(i+.5),y,z),(w*.9,h,.015),RENDER,(BLUE,OCHRE,GOLD)[i%3]) for i in range(n)]
def dark(k,p,w,h): k.box(p,(w,h,.03),MUD,(.13,.10,.08)); k.box((p[0],p[1]+h,p[2]+.01),(w+.14,.07,.05),TIMBER,(1,.85,.7))
def awn(k,x0,x1,z0,z1,h,c=(W,OCHRE)): [k.beam((x,0,z1),(x,h,z1),.045) for x in(x0,x1)]; n=6; [k.face([(x0+(x1-x0)*i/n,h+.10,z0),(x0+(x1-x0)*i/n,h,z1),(x0+(x1-x0)*(i+1)/n,h,z1),(x0+(x1-x0)*(i+1)/n,h+.10,z0)][::s],CLOTH,c[i%2]) for i in range(n) for s in(-1,1)]
# ---- hospital, 3 by 2
@model('hospital',301)
def _(k): frame_house(k,1.90,1.20,1.06,.80,tint=(1.05,1.05,1.0),th=(.95,.92,.86)); k.beam((-1.16,0,.80),(-1.16,1.14,.80),.06); k.box((-1.16,.72,.83),(.42,.40,.03),RENDER,(.96,.95,.90)); redcross(k,(-1.16,.92,.86),.28); cot(k,(1.14),.30); barrel(k,(.62,0,.80),.8); bucket(k,(.86,0,.84)); k.beam((-1.32,0,-.4),(-1.32,1.0,-.4),.05); k.beam((-1.32,0,.18),(-1.32,1.0,.18),.05); k.beam((-1.32,.96,-.4),(-1.32,.96,.18),.03); [k.box((-1.32,.60,-.28+i*.18),(.012,.36,.13),CLOTH,(1,.98,.93),jit=.01) for i in range(3)]
@model('a1hospital',302)
def _(k): gable(k,2.30,1.16,1.40,.52,PALE,(.98,.92,.86),SLATE,c=(0,-.12)); band(k,2.30,1.16,.84,.05,c=(0,-.12)); door(k,(0,0,.475),.38,.76,(.55,.10,.09)); [pane(k,(x,.26,.465),.26,.40) for x in(-.88,-.48,.48,.88)]; [pane(k,(x,.96,.465),.24,.32) for x in(-.88,-.48,.48,.88)]; k.box((0,.96,.475),(.34,.34,.04),RENDER,(.96,.95,.92)); redcross(k,(0,1.13,.505),.24); stack(k,(-.8,-.2),1.5,2.15,.2); lamp(k,(.36,.80),1.0); cot(k,1.20,.62)
@model('a2hospital',303)
def _(k): k.box((0,0,-.16),(2.50,1.70,1.12),BRICK,(.92,.80,.76),n=3); band(k,2.50,1.12,.86,.07,(.90,.86,.76),c=(0,-.16)); band(k,2.50,1.12,1.64,.10,(.90,.86,.76),c=(0,-.16)); door(k,(0,0,.415),.46,.80,(.10,.24,.22)); [pane(k,(x,y,.405),.26,.46,bars=(1,2)) for x in(-1.0,-.60,.60,1.0) for y in(.26,1.04)]; k.box((0,1.70,.30),(.80,.30,.20),BRICK,(.92,.80,.76)); k.box((0,1.06,.42),(.40,.40,.04),RENDER,(.96,.95,.92)); redcross(k,(0,1.26,.45),.28); [k.tube([(x,1.7,-.4),(x,2.3,-.4)],[.08,.07],METAL,(.5,.42,.38),10) for x in(-.9,.9)]; lamp(k,(-.40,.78),1.0); lamp(k,(.40,.78),1.0)
@model('a3hospital',304)
def _(k): flat(k,1.60,1.90,1.14,RENDER,(.96,.98,1.0),c=(-.48,-.18)); flat(k,1.10,1.10,1.30,RENDER,(.88,.92,.95),c=(.82,-.10)); [k.box((-.48,.30+i*.54,.40),(1.42,.32,.02),RENDER,(.80,.92,1.0),tag=WINDOW) for i in range(3)]; k.box((.82,.10,.555),(.80,.74,.02),RENDER,(1.0,.94,.84),tag=WINDOW); k.box((.82,.90,.60),(1.0,.08,.36),RENDER,REDX); redcross(k,(-1.0,1.62,.43),.34,GLOW); k.box((.82,.98,.585),(.90,.14,.03),RENDER,W); car(k,(-.46,.72),(.96,.96,.94),math.pi/2); sun(k,(-.5,2.02,-.3),.7,.4)
@model('ehospital',305)
def _(k): mud(k,2.10,1.10,1.10,c=(-.1,-.14)); k.box((-.1,.0,.42),(.36,.72,.03),MUD,(.20,.15,.11)); redcross(k,(.50,.72,.425),.28); [k.tube([(x,0,.62),(x,.1,.62),(x,.86,.62),(x,.96,.62)],[.09,.07,.075,.11],PLASTER,SAND,10) for x in(-.75,.55)]; k.box((-.10,.96,.62),(1.62,.08,.30),TIMBER,(1.1,.9,.7)); cot(k,1.14,.30,(.95,.90,.75)); jars(k,((-1.10,.62),(-1.24,.42)))
# ---- stables, 3 by 2: open at the front so you can see who is in
def stalls(k,layer,tint,roofer,h=1.0,d=1.20,post=(1,1,1)):
    k.box((0,0,-.60),(2.50,h+.18,.07),layer,tint,n=2); [k.box((s*1.24,0,-.10),(.07,h+.04,1.06),layer,tint,n=2) for s in(-1,1)]; [k.box((x,0,-.18),(.05,h*.62,.86),layer,tint) for x in(-.41,.41)]
    [k.beam((x,0,.42),(x,h,.42),.09,tint=post) for x in(-1.22,-.41,.41,1.22)]; k.beam((-1.30,h,.42),(1.30,h,.42),.09,tint=post)
    for x in(-.82,0,.82): hay(k,(x,0,-.30),.8); k.box((x,.30,-.50),(.50,.14,.16),BOARDS,(.7,.6,.5))
    roofer()
def lean(k,layer,tint,h=1.0): k.m=Matrix.Translation((0,h+.13,-.10))@Matrix.Rotation(.17,4,'X'); [k.box((-1.26+i*.36,0,0),(.352,.06,1.40),layer,(tint[0]*q,tint[1]*q,tint[2]*q),jit=.008) for i in range(8) for q in(k.r.uniform(.88,1.06),)]; k.m=Matrix()
@model('stable',311)
def _(k): stalls(k,BOARDS,(.80,.70,.60),lambda:k.thatch(2.74,1.44,.50,1.02,seed=5),.98); horseshoe(k,(0,1.06,.50),.9); bucket(k,(1.0,0,.70)); hay(k,(-1.05,0,.68),.9)
@model('a1stable',312)
def _(k): stalls(k,BRICK,(1,.95,.92),lambda:k.slates(2.72,1.36,.46,1.04),1.02,post=(.30,.42,.34)); horseshoe(k,(0,1.09,.50),.9,GOLD); bucket(k,(1.0,0,.70)); lamp(k,(-1.36,.70),1.0)
@model('a2stable',313)
def _(k): stalls(k,BRICK,(.86,.76,.72),lambda:lean(k,METAL,(.62,.60,.58),1.08),1.06,post=(.25,.26,.28)); k.box((0,1.10,.50),(1.10,.20,.04),RENDER,(.14,.22,.18)); horseshoe(k,(-.36,1.19,.53),.6,GOLD); horseshoe(k,(.36,1.19,.53),.6,GOLD); barrel(k,(1.14,0,.72),.8)
@model('a3stable',314)
def _(k): stalls(k,PALE,(.98,.96,.92),lambda:lean(k,RENDER,(.24,.26,.28),1.10),1.08,post=(.16,.17,.18)); horseshoe(k,(0,1.16,.50),.9,(.9,.9,.92)); sun(k,(.5,1.40,-.1),.7,.4); hay(k,(-1.05,0,.68),.8)
@model('estable',315)
def _(k): stalls(k,PLASTER,SAND,lambda:lean(k,THATCH,(1.1,1.0,.72),1.0),1.0); jars(k,((1.06,.70),)); hay(k,(-1.05,0,.68),.9)
# ---- kennels, 2 by 2
@model('kennel',321)
def _(k):
    for x,t in((-.46,(.62,.24,.18)),(.46,(.26,.36,.46))):
        k.box((x,.04,-.30),(.66,.46,.70),BOARDS,(.86,.74,.60)); k.face([(x-.33,.50,.05),(x+.33,.50,.05),(x,.80,.05)],BOARDS,(.86,.74,.60)); k.face([(x+.33,.50,-.65),(x-.33,.50,-.65),(x,.80,-.65)],BOARDS,(.8,.7,.56))
        for s in(-1,1): k.face([(x+s*.42,.46,.13),(x+s*.42,.46,-.72),(x,.86,-.72),(x,.86,.13)][::s],BOARDS,t); k.face([(x+s*.42,.44,.13),(x+s*.42,.44,-.72),(x,.84,-.72),(x,.84,.13)][::-s],BOARDS,(.4,.34,.28))
        k.blob((x,.24,.052),(.16,.22,.012),MUD,(.12,.09,.07),2,0); k.box((x,.55,.065),(.22,.08,.02),BOARDS,(1.1,1.0,.8))
    k.tube([(-.46,0,.52),(-.46,.08,.52)],[.12,.15],TILE,(1,.8,.7),12); k.tube([(-.46,.075,.52),(-.46,.08,.52)],[.12,.12],MUD,(.45,.62,.72),12); [k.tube([(.34,.03,.50),(.54,.03,.58)],[.02,.02],ROCK,BONE,6)]; [k.blob(p,(.034,.03,.034),ROCK,BONE,1,0) for p in((.33,.03,.48),(.325,.03,.52),(.55,.03,.565),(.54,.03,.60))]
# ---- pens, 4 by 3 with the gate in the middle of the front, as the pasture has
def rails(k,w,d,col=(.9,.8,.7),h=.46):
    X,Z=w/2-.06,d/2-.06
    def run(a,b):
        a,b=V(a),V(b); n=max(1,round((b-a).length/.8)); [k.beam(a.lerp(b,i/n),a.lerp(b,i/n)+V((0,h+.08,0)),.075,tint=col) for i in range(n+1)]; [k.beam(a+V((0,y,0)),b+V((0,y,0)),.055,.04,tint=col,seg=3) for y in(h*.42,h*.92)]
    run((-X,0,-Z),(X,0,-Z)); run((-X,0,-Z),(-X,0,Z)); run((X,0,-Z),(X,0,Z)); g=(.5 if int(w)%2==0 else 0); run((-X,0,Z),(g-.48,0,Z)); run((g+.48,0,Z),(X,0,Z))
@model('sty',331)
def _(k):
    rails(k,4,3); k.grid(lambda u,v:(.25+(u-.5)*2.6,.012+.03*math.sin(u*math.pi)*math.sin(v*math.pi)+k.r.uniform(-.004,.010),.15-(v-.5)*1.9),12,9,MUD,(.62,.48,.40)); k.grid(lambda u,v:(.75+C(u*T)*.50*v,.040,.35-Sn(u*T)*.34*v),16,2,MUD,(.30,.24,.21))
    k.box((-1.30,0,-1.02),(1.10,.44,.62),STONE,(.92,.9,.86),n=2); k.box((-1.20,.0,-.70),(.36,.34,.03),MUD,(.12,.09,.07)); k.m=Matrix.Translation((-1.30,.50,-1.0))@Matrix.Rotation(.20,4,'X'); [k.box((-.54+i*.18,0,0),(.175,.05,.86),BOARDS,(k.r.uniform(.6,.85),)*3,jit=.008) for i in range(7)]; k.m=Matrix(); k.box((.9,.02,-1.08),(1.10,.14,.24),BOARDS,(.8,.7,.6)); k.box((.9,.12,-1.08),(1.0,.05,.17),THATCH,(.8,.62,.36))
@model('fold',332)
def _(k):
    rails(k,4,3,(1.0,.92,.82)); [k.beam((x,0,z),(x,.80 if z<-1.1 else .62,z),.07) for x in(-1.70,-.60) for z in(-1.30,-.62)]; k.thatch(1.36,.90,.26,.72,seed=3) if False else None
    k.m=Matrix.Translation((-1.15,.80,-.96))@Matrix.Rotation(.24,4,'X'); k.box((0,0,0),(1.34,.12,.96),THATCH,(1,.92,.72),n=4,jit=.022); k.m=Matrix(); k.box((-1.15,0,-1.33),(1.16,.66,.04),BOARDS,(.75,.66,.56)); hay(k,(-1.15,0,-.98),.9)
    [k.beam((x,0,-.95+s*.16),(x,.42,-.95-s*.16),.04) for x in(.7,1.5) for s in(-1,1)]; k.box((1.1,.22,-.95),(.80,.18,.22),THATCH,(1.1,1.0,.68),n=3,jit=.03); k.blob((1.52,.14,1.0),(.20,.16,.18),CLOTH,(.96,.94,.88),2,.4,4)
# ---- 1. caves and hides
def tent(k,c,r,h,n=9,seed=0,door=0.0,cols=HIDE):
    x,z=c; k.r.seed(seed+5); P=[]
    for i in range(n): a=door+math.pi/2+T*(i+.5)/n; P.append((x+C(a)*r,0,z+Sn(a)*r))
    top=(x,h,z)
    for i in range(n):
        a,b=V(P[i]),V(P[(i+1)%n]); q=V((x,h*.96,z)); 
        if i==n-1: continue      # the way in
        k.grid(lambda u,v:tuple(a.lerp(b,u).lerp(q,v*.93)*1.0+V((0,.0,0))-(a.lerp(b,.5)-V((x,0,z))).normalized()*(.10*math.sin(u*math.pi)*math.sin(v*math.pi*.9)*(1-v)+.02*Sn(u*9+i))),5,7,LEATHER,(lambda t:lambda u,v:tuple(c_*(.78+.30*v) for c_ in t))(cols[(i*2+seed)%len(cols)]),flip=True)
    [k.beam(tuple(V(p)+(V(p)-V((x,0,z))).normalized()*.05),(x+(x-p[0])*.18,h*1.18,z+(z-p[2])*.18),.045,taper=.6,tint=(.9,.8,.7)) for p in P]
    a,b=V(P[n-1]),V(P[0]); m=(a+b)/2; [k.face([a,b,V((x,h*.93,z))][::q],MUD,(.10,.08,.07)) for q in(-1,1)]; [k.face([a,a.lerp(b,.34),V((x,h*.93,z))+(m-V((x,0,z)))*.06][::q],LEATHER,cols[0]) for q in(-1,1)] 
def fire(k,p,s=1.0,lit=True): x,z=p; [k.blob((x+C(i*T/8)*.17*s,.04,z+Sn(i*T/8)*.17*s),(.06*s,.05*s,.06*s),STONE,(.8,.78,.74),1,.2) for i in range(8)]; [k.beam((x+C(a)*.13*s,.02,z+Sn(a)*.13*s),(x-C(a)*.05*s,.16*s,z-Sn(a)*.05*s),.04*s,layer=BARK,tint=(.35,.28,.24)) for a in(0,1.3,2.5,3.8,5.1)]; lit and [k.blob((x+q*.04,.13*s+.03*i,z),(.05*s*(1-i*.25),.09*s,.05*s*(1-i*.25)),RENDER,(1.0,.55-.08*i,.12),1,.25,tag=GLOW) for i,q in enumerate((0,.6,-.6))]
def tusk(k,p,h,lean=1): x,y,z=p; k.tube([(x,y,z),(x+lean*.10*h,y+h*.45,z),(x+lean*.02*h,y+h*.85,z),(x-lean*.22*h,y+h,z)],[.055,.05,.035,.008],ROCK,BONE,8)
def skull(k,p,s=1.0): x,y,z=p; k.blob((x,y,z),(.10*s,.10*s,.12*s),ROCK,BONE,2,.1); k.box((x,y-.12*s,z+.09*s),(.10*s,.10*s,.12*s),ROCK,BONE,jit=.006,taper=1.2); [k.blob((x+q*.045*s,y+.0*s,z+.105*s),(.028*s,.03*s,.02*s),MUD,(.08,.06,.05),1,0) for q in(-1,1)]; [k.tube([(x+q*.08*s,y+.05*s,z),(x+q*.22*s,y+.08*s,z+.02),(x+q*.27*s,y+.22*s,z+.04)],[.03*s,.024*s,.006*s],ROCK,(.72,.64,.50),7) for q in(-1,1)]
def boulders(k,L_): [k.blob((x,r*.55,z),(r,r*.8,r*.9),ROCK,(q,q*.98,q*.94),2,.35,2) for x,z,r in L_ for q in(k.r.uniform(.8,1.05),)]
for i in range(3):
    @model('chut%d'%i if i else 'chut',341+i)
    def _(k,i=i): tent(k,(0,-.10),.86,1.62,9,i); fire(k,(.52,.80),.8); [tusk(k,(s*.42,0,.66),.80,s) for s in(-1,1)] if i!=1 else skull(k,(0,1.02,.42),1.0); boulders(k,((-.80,.58,.12),(-.90,.30,.10)))
@model('cwell',345)
def _(k): [k.blob((C(i*T/9)*.36,.07,Sn(i*T/9)*.36),(.13,.12,.11),ROCK,(q,q,q*.96),2,.3) for i in range(9) for q in(k.r.uniform(.8,1.05),)]; k.tube([(0,.05,0),(0,.07,0)],[.32,.32],MUD,(.22,.40,.46),16); k.blob((.34,.20,-.10),(.07,.05,.07),LEATHER,HIDE[1],1,.1)
@model('ccoop',346)
def _(k):
    tent(k,(-.30,-.34),.56,.82,7,2,.2); boulders(k,((.70,-.60,.16),(-.86,.40,.12)))
    for x,z in((.50,-.02),(.10,.55),(.74,.52)): k.tube([(x+C(j*T/14)*.17,.05+.02*(j%2),z+Sn(j*T/14)*.17) for j in range(15)],[.055]*15,THATCH,(1.0,.86,.60),7,False); [k.blob((x+C(a)*.05,.07,z+Sn(a)*.05),(.040,.052,.040),ROCK,(1.05,1.0,.92),1,0) for a in(0,2.1,4.2)]
@model('cpasture',347)
def _(k):
    X,Z=2.42,1.92
    def run(a,b):
        a,b=V(a),V(b); n=max(1,round((b-a).length/.55)); Q=[a.lerp(b,i/n) for i in range(n+1)]
        for q in Q: k.beam(q,q+V((k.r.uniform(-.07,.07),k.r.uniform(.52,.76),k.r.uniform(-.07,.07))),.07,layer=BARK,tint=(.95,.85,.75),taper=.6)
        for h in(.20,.42): [k.tube([Q[i]+V((0,h+k.r.uniform(-.05,.05),0)),(Q[i]+Q[i+1])/2+V((0,h+k.r.uniform(-.05,.06),0)),Q[i+1]+V((0,h+k.r.uniform(-.05,.05),0))],[.03,.034,.026],BARK,(.9,.8,.7),6) for i in range(n)]
    run((-X,0,-Z),(X,0,-Z)); run((-X,0,-Z),(-X,0,Z)); run((X,0,-Z),(X,0,Z)); run((-X,0,Z),(-.52,0,Z)); run((.52,0,Z),(X,0,Z)); tusk(k,(-.52,0,Z),1.0,-1); tusk(k,(.52,0,Z),1.0,1); hay(k,(-1.5,0,-1.2),1.1); boulders(k,((1.7,-1.4,.24),))
@model('cfishing',348)
def _(k): tent(k,(-.30,-.30),.62,1.10,8,1); [k.beam((x,0,.52+s*.12),(x,.66,.52),.035,layer=BARK) for x in(.12,.86) for s in(-1,1)]; k.beam((.06,.66,.52),(.92,.66,.52),.03,layer=BARK); [(k.blob((.20+i*.14,.50,.52),(.03,.10,.018),ROCK,(.62,.68,.72),1,.05)) for i in range(5)]; [k.beam((.62+i*.07,0,-.10),(.56+i*.07,1.30+.08*i,-.26),.016) for i in range(3)]; [k.face([(.56+i*.07-.03,1.30+.08*i,-.26),(.56+i*.07+.03,1.30+.08*i,-.26),(.555+i*.07,1.44+.08*i,-.28)][::s],STONE,(.7,.7,.72)) for i in range(3) for s in(-1,1)]
@model('ctower',349)
def _(k):    # a look-out on a rock, with the biggest skull they could find
    boulders(k,((0,-.20,.62),(-.45,.12,.40),(.48,.05,.38),(.10,.42,.30))); [k.beam((x,.4,z),(x*.82,1.90,z*.8-.05),.08,layer=BARK) for x in(-.36,.36) for z in(-.50,.12)]; [k.box((-.32+i*.13,1.52,-.20),(.12,.05,.72),BOARDS,(k.r.uniform(.6,.85),)*3,jit=.01) for i in range(6)]; k.blob((0,2.02,-.20),(.52,.20,.44),LEATHER,HIDE[1],2,.25); skull(k,(0,1.22,.44),1.7); [k.beam((s*.60,0,.70),(s*.52,1.25,.62),.03) for s in(-1,1)]; [k.blob((s*.52,1.30,.62),(.025,.10,.035),STONE,(.75,.75,.78),1,.1) for s in(-1,1)]
@model('cbakery',350)
def _(k):    # whatever it was, it is nearly done
    tent(k,(-.62,-.30),.66,1.16,8,1); fire(k,(.55,.10),1.5); [(k.beam((.55+s*.50,0,.10-q*.12),(.55+s*.50,.66,.10+q*.05),.045,layer=BARK)) for s in(-1,1) for q in(-1,1)]; k.beam((-.05,.60,.10),(1.18,.60,.10),.035,layer=BARK); k.tube([(.26,.60,.10),(.34,.60,.10),(.60,.60,.10),(.78,.60,.10),(.90,.60,.10)],[.05,.12,.16,.12,.04],LEATHER,(.62,.26,.12),10); [k.tube([(.90,.60,.10),(1.02,.60+q*.03,.10)],[.03,.045],ROCK,BONE,6) for q in(-1,1)]; boulders(k,((.0,.70,.13),(1.16,.62,.11))); skull(k,(-.62,.86,.10),.8)
@model('cchurch',351)
def _(k):    # nobody remembers why, but it took ages
    k.r.seed(4); k.tube([(0,-.01,-.05),(0,.03,-.05)],[1.42,1.40],MUD,(.70,.62,.52),24)
    for i in range(10):
        if i==2: continue
        a=T*i/10+.31; x,z=C(a)*1.18,Sn(a)*1.18-.05; k.m=Matrix.Translation((x,0,z))@Matrix.Rotation(-a+math.pi/2+k.r.uniform(-.1,.1),4,'Y'); k.box((0,-.05,0),(.34,1.30*k.r.uniform(.9,1.05),.22),ROCK,(k.r.uniform(.85,1.05),)*3,n=3,jit=.028,taper=.86)
        if i in(0,3,5,7,8): k.box((.36,1.20,0),(1.02,.20,.24),ROCK,(.98,.97,.93),n=3,jit=.02)
    k.m=Matrix(); k.box((0,0,-.35),(.86,.30,.46),ROCK,(1.02,1,.96),n=3,jit=.02); [k.box((s*.36,0,-.86),(.30,1.75,.24),ROCK,(1,.98,.94),n=3,jit=.025,taper=.88) for s in(-1,1)]; k.box((0,1.70,-.86),(1.22,.24,.28),ROCK,(1.02,1,.96),n=3,jit=.02); k.blob((0,1.32,-.86),(.16,.16,.05),ROCK,GOLD,2,0); fire(k,(.0,.52),.9)
@model('cwizard',352)
def _(k): tent(k,(0,-.12),.92,2.15,10,1,cols=((.30,.22,.30),(.42,.28,.24),(.22,.20,.28))); skull(k,(0,1.42,.42),1.5); [skull(k,(s*.86,.62,.62),.8) for s in(-1,1)]; [k.beam((s*.86,0,.60),(s*.86,.56,.60),.045,layer=BARK) for s in(-1,1)]; [k.tube([(x,h,.62-.1),(x,h-.16,.62-.1)],[.004,.02],ROCK,BONE,5) for x,h in((-.3,.95),(-.2,1.0),(.2,1.0),(.3,.95))]; k.blob((.50,.16,.90),(.17,.15,.17),ROCK,(.20,.20,.22),2,.05); k.tube([(.50,.28,.90),(.50,.285,.90)],[.13,.13],RENDER,(.45,1.0,.40),12,tag=GLOW)
@model('chospital',353)
def _(k): tent(k,(-.55,-.20),.84,1.46,9,2,cols=((.86,.78,.66),(.74,.62,.48),(.92,.86,.74))); [k.box((-.55,.86+q*.0,.36),(a,b,.03),LEATHER,(.70,.10,.08)) for a,b,q in((.34,.10,0),)]; k.box((-.55,.74,.352),(.10,.34,.03),LEATHER,(.70,.10,.08)); [(k.box((x,0,.0),(.40,.10,.86),THATCH,(1,.9,.66),n=2,jit=.02),k.blob((x,.12,-.30),(.12,.05,.08),LEATHER,HIDE[2],1,.1)) for x in(.62,1.16)]; fire(k,(.30,.80),.8); tusk(k,(-1.36,0,.50),.9,-1); boulders(k,((1.2,-.70,.16),))
@model('cstable',354)
def _(k): [k.beam((x,0,z),(x*.99,h,z),.10,layer=BARK) for x in(-1.2,-.4,.4,1.2) for z,h in((-.56,1.0),(.42,1.24))]; [k.beam((-1.3,h,z),(1.3,h,z),.09,layer=BARK,seg=3) for z,h in((-.56,1.0),(.42,1.24))]; [k.grid(lambda u,v:((u-.5)*2.7,1.02+.30*v-.07*abs(math.sin(u*math.pi*3))+q*.02,-.72+1.34*v),12,3,LEATHER,(lambda u,v:tuple(c*(.9+.2*(int(u*3)%2)) for c in HIDE[int(u*2.99)])),flip=q<0) for q in(-1,1)]; [hay(k,(x,0,-.30),.8) for x in(-.8,0,.8)]; skull(k,(0,1.24,.50),1.0)
def cavey(k,him): tent(k,(-.22,-.28),.70,1.24,8,1,cols=((.86,.60,.52),(.74,.46,.40),(.90,.74,.62)) if not him else ((.46,.44,.50),(.56,.46,.38),(.36,.36,.42))); k.blob((.52,.10,.62),(.26,.16,.24),ROCK,(1,.98,.94),2,.15); k.tube([(.52,.24,.62),(.52,.25,.62)],[.18,.18],MUD,(.45,.66,.74),12); skull(k,(-.22,.78,.20),.7); [k.beam((-.80,0,.62),(-.80,.62,.62),.045,layer=BARK),k.blob((-.80,.72,.62),(.13,.17,.03),ROCK,(.55,.62,.66),2,.05)]
model('cbeauty',355)(lambda k:(cavey(k,0),pots(k,((.86,.10),)))); model('cbarber',356)(lambda k:(cavey(k,1),[k.face([(.80,.40,.10),(.86,.70,.10),(.92,.40,.10)][::s],STONE,(.7,.7,.72)) for s in(-1,1)],k.beam((.86,0,.08),(.86,.52,.08),.04)))
def nile(k,him): mud(k,1.44,.96,.96,c=(-.06,-.26)); frieze(k,-.70,.58,.80,.235); dark(k,(-.40,0,.245),.32,.62); k.box((.20,.26,.235),(.44,.34,.03),MUD,(.95,.72,.40),tag=WINDOW); awn(k,-.10,.62,.24,.66,.78,(W,BLUE if him else PINK)); jars(k,((-.78,.50),)); k.box((.26,0,.62),(.34,.18,.24),PLASTER,SANDD); mirror(k,(.26,.42,.66),.11,.14); [k.blob((x,1.02,.24),(.12,.06,.014),RENDER,W,2,0) for x in(-.34,.22)]; [k.blob((x,1.02,.25),(.05,.05,.014),RENDER,BLUE if him else (.20,.50,.36),2,0) for x in(-.34,.22)]
model('ebeauty',357)(lambda k:(nile(k,0),palm(k,.80,.30,1.3))); model('ebarber',358)(lambda k:(nile(k,1),scissors(k,(.76,.70,.24),.7)))
@model('egym',359)
def _(k): mud(k,1.30,.90,1.0,c=(-.76,-.34)); dark(k,(-.76,0,.135),.34,.68); arm(k,(-.76,.86,.16),.6,OCHRE); awn(k,.10,1.32,-.80,-.05,.98,(OCHRE,W)); [k.beam((x,0,-.80),(x,1.08,-.80),.045) for x in(.10,1.32)]; [k.box((x,0,z),(q,q,q),PLASTER,SAND,n=2,jit=.008) for x,z,q in((.40,-.40,.30),(.86,-.44,.38),(1.20,-.30,.22))]; barbell(k,(.62,0,.42),.70,.13,0,SANDD,PLASTER); palm(k,-1.30,.50,1.4); jars(k,((-.20,.40),))
# ---- 2. mud brick, sand and very large triangles
for i in range(3):
    @model('ehut%d'%i if i else 'ehut',361+i)
    def _(k,i=i):
        t=(SAND,(1.18,1.02,.78),(1.05,.80,.54))[i]; mud(k,1.56,1.20,1.0,c=(0,-.12),t=t); mud(k,.80,.70,.62,c=(-.30 if i!=1 else .30,-.28),y=1.0,t=t); dark(k,(-.30 if i!=1 else .30,0,.485),.34,.72); [k.box((x,.56,.482),(.16,.18,.03),MUD,(.95,.72,.40),tag=WINDOW) for x in((.18,.50) if i!=1 else (-.50,-.18))]
        (awn(k,.02,.78,.48,.90,.80) if i==0 else palm(k,.86,.66,1.35) if i==1 else frieze(k,-.70,.70,.88,.468)); jars(k,((-.76,.68),(-.62,.80)) if i!=1 else ((-.76,.68),))
@model('ewell',365)
def _(k): k.tube([(0,0,0),(0,.26,0)],[.36,.32],PLASTER,SAND,14); k.tube([(0,.262,0),(0,.268,0)],[.26,.26],MUD,(.16,.34,.40),14); k.beam((.34,0,-.22),(.34,.92,-.22),.07); k.tube([(.42,1.24,.42) if False else (-.02,1.26,.10),(.34,.92,-.22),(.52,.74,-.40)],[.022,.03,.03],BARK,(1,.9,.8),7); k.blob((.52,.70,-.40),(.10,.10,.10),MUD,(.8,.66,.5),1,.2); bar(k,(-.02,.34,.10),(-.02,1.26,.10),.012,CLOTH,(.7,.6,.45)); k.tube([(-.02,.30,.10),(-.02,.42,.10)],[.05,.07],LEATHER,HIDE[1],8)
@model('ecoop',366)
def _(k): mud(k,1.36,.90,.70,c=(-.10,-.32)); [k.box((-.50+i*.40,.14+.22*(i%2),.135),(.20,.18,.03),MUD,(.12,.09,.07)) for i in range(3)]; k.beam((-.10,.36,.14),(.14,.0,.62),.10,.025,BOARDS); jars(k,((.76,.10),)); hay(k,(-.66,0,.56),.8); [k.blob((-.66+x,.24,.56),(.04,.05,.04),ROCK,(1.05,1.0,.92),1,0) for x in(-.06,.05)]
@model('epasture',367)
def _(k):
    X,Z=2.42,1.92; w=lambda a,b:k.box(((a[0]+b[0])/2,0,(a[1]+b[1])/2),(abs(a[0]-b[0])+.16,.44,abs(a[1]-b[1])+.16),PLASTER,SAND,n=5,jit=.014,taper=.985)
    w((-X,-Z),(X,-Z)); w((-X,-Z),(-X,Z)); w((X,-Z),(X,Z)); w((-X,Z),(-.56,Z)); w((.56,Z),(X,Z)); [k.box((s*.60,0,Z),(.26,.78,.26),PLASTER,SAND,n=2,jit=.01,taper=.88) for s in(-1,1)]; awn(k,-2.1,-1.0,-1.80,-1.0,.86,(W,BLUE)); hay(k,(-1.6,0,-1.4),1.1); k.box((1.5,0,-1.55),(1.1,.20,.34),PLASTER,SANDD); k.box((1.5,.18,-1.55),(.94,.03,.22),MUD,(.18,.36,.42)); palm(k,2.1,-1.45,1.6)
@model('ebakery',368)
def _(k): mud(k,1.70,1.14,1.02,c=(-.44,-.16)); dark(k,(-.86,0,.415),.32,.70); k.box((-.22,.36,.405),(.62,.36,.03),MUD,(.95,.66,.34),tag=WINDOW); awn(k,-.62,.20,.42,.80,.82,(OCHRE,W)); dome(k,(.90,0,.0),.46,PLASTER,SANDD,h=1.15); k.box((.90,.04,.455),(.24,.24,.05),RENDER,(1.0,.45,.10),tag=GLOW); k.tube([(.90,.5,-.05),(.90,.76,-.05)],[.09,.07],PLASTER,SANDD,10); [k.blob((-.44+i*.16,.10,.72),(.07,.05,.06),PLASTER,(1.15,.80,.45),1,.1) for i in range(4)]; frieze(k,-1.22,.34,.88,.40)
@model('efishing',369)
def _(k): mud(k,1.10,.84,.80,c=(-.30,-.36)); dark(k,(-.42,0,.065),.28,.58); [k.beam((x,0,.52+s*.12),(x,.66,.52),.035) for x in(.12,.86) for s in(-1,1)]; k.beam((.06,.66,.52),(.92,.66,.52),.03); [k.blob((.20+i*.14,.50,.52),(.03,.10,.018),ROCK,(.62,.68,.72),1,.05) for i in range(5)]; boat(k,-.50,.62,.2,(1.1,.95,.60)); jars(k,((.62,-.30),(.80,-.16)))
@model('etower',370)
def _(k):    # a gate with two fat towers and a flag
    [k.box((s*.52,0,-.10),(.78,1.75,.80),PLASTER,SAND,n=4,jit=.012,taper=.80) for s in(-1,1)]; k.box((0,0,-.12),(.50,1.12,.56),PLASTER,SANDD,n=2); dark(k,(0,0,.18),.30,.76); [k.box((s*.52,1.75,-.10),(.74,.10,.74),PLASTER,SAND) for s in(-1,1)]; [frieze(k,s*.52-.28,s*.52+.28,1.42,.245) for s in(-1,1)]; [(k.beam((s*.52,1.8,-.1),(s*.52,2.55,-.1),.035),k.face([(s*.52,2.5,-.1),(s*.52,2.2,-.1),(s*.52+.42,2.35,-.05)],CLOTH,OCHRE),k.face([(s*.52,2.5,-.1),(s*.52+.42,2.35,-.05),(s*.52,2.2,-.1)],CLOTH,OCHRE)) for s in(-1,1)]; [k.box((s*.52,.55,.29),(.16,.30,.02),RENDER,BLUE) for s in(-1,1)]
@model('echurch',371)
def _(k):    # there it is
    n=9
    for i in range(n): w=2.86*(1-i/n); k.box((0,i*.235,-.10),(w,.24,w),PLASTER,tuple(q*k.r.uniform(.94,1.05) for q in SAND),n=max(1,6-i//2),jit=.012,taper=1-.0/max(w,.1))
    pyramid(k,(0,n*.235-.06,-.10),.34,.34,ROCK,GOLD); k.m=Matrix(); k.box((0,0,1.30),(.62,.86,.36),PLASTER,SANDD,n=2,taper=.86); dark(k,(0,0,1.485),.32,.60); [k.tube([(s*.86,0,1.28),(s*.86,.12,1.28),(s*.86,.80,1.28)],[.12,.09,.07],PLASTER,SAND,10) for s in(-1,1)]; [k.blob((s*.86,.86,1.28),(.10,.10,.10),RENDER,(1,.6,.15),1,.2,tag=GLOW) for s in(-1,1)]
@model('ewizard',372)
def _(k):    # an obelisk, an eye, and a door nobody answers
    mud(k,1.50,1.10,.80,c=(0,-.18)); frieze(k,-.66,.66,.66,.355); dark(k,(0,0,.375),.32,.62); k.box((0,.88,-.22),(.46,1.62,.46),PLASTER,(1.2,1.05,.80),n=3,taper=.66); pyramid(k,(0,2.50,-.22),.31,.26,ROCK,GOLD); k.m=Matrix(); [k.box((0,1.05+i*.22,.002-.018*i),(.16,.12,.02),RENDER,(BLUE,OCHRE)[i%2]) for i in range(5)]; k.blob((0,.94,.42) if False else (-.48,.52,.372),(.12,.06,.012),RENDER,W,2,0); k.blob((-.48,.52,.382),(.05,.05,.012),RENDER,BLUE,2,0); k.blob((.48,.52,.372),(.12,.06,.012),RENDER,W,2,0); k.blob((.48,.52,.382),(.05,.05,.012),RENDER,BLUE,2,0); jars(k,((.76,.62),(-.78,.60)))
# ---- something to carry off to church, and to the table
k=Kit(80); [k.blob((C(a)*.045*q,.02+.02*Sn(a*3),Sn(a)*.045*q),(.026,.026,.026),CLOTH,c,1,.15) for i,(a,q) in enumerate(((0,1),(1.2,1),(2.4,1),(3.7,1),(5,1),(0,0))) for c in(((1,.96,.92),(.92,.42,.52))[i%2],)]; k.tube([(0,0,0),(0,-.12,0)],[.022,.012],THATCH,(.36,.56,.24),6); O.append(k.finish('tposy'))
k=Kit(81); T0=.105
k.grid(lambda u,v:(C(u*T)*(.105+.17*v*v),.02-.62*v,-Sn(u*T)*(.115+.17*v*v)-.10*v),16,8,CLOTH,(1,1,1)); O.append(k.finish('veil'))
export(O,'assets/mesh/more.glb'); print(sum(len(o.data.polygons) for o in O))
