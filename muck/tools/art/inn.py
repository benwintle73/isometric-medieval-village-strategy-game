"""The inn in six ages, the village green, and what goes up on it for the Cheese Fair. python tools/art/inn.py"""
import os
D0=os.path.dirname(os.path.abspath(__file__)); exec(open(os.path.join(D0,'pub.py')).read().split("@model('pub',501)")[0])
from mathutils import Vector
BLUE=(.14,.26,.46); CH=(1.0,.74,.26); RIND=(.86,.50,.16)
def bed(k,x,y,z,s=1.0,side=1):      # a bed, painted on both sides of a board that hangs over the door
    k.box((x,y,z+.17),(.04,.05,.46),TIMBER,(.8,.7,.6)); [k.tube([(x,y,z+q),(x,y-.09,z+q)],[.008,.008],ROCK,IRON,4) for q in(.08,.34)]; k.box((x,y-.46*s,z+.21),(.045,.37*s,.38*s),BOARDS,BLUE)
    for q in(-1,1): k.box((x+q*.028,y-.36*s,z+.21),(.012,.06*s,.28*s),RENDER,W); k.box((x+q*.030,y-.30*s,z+.25),(.012,.05*s,.19*s),RENDER,RED); k.box((x+q*.030,y-.30*s,z+.11),(.012,.06*s,.06*s),RENDER,W); [k.box((x+q*.028,y-.42*s,z+.21+w*.13*s),(.012,.16*s,.025*s),RENDER,GOLD) for w in(-1,1)]
def trunk(k,x,z,s=1.0,col=(.62,.34,.18),y=0): k.box((x,y,z),(.34*s,.20*s,.22*s),LEATHER,col); [k.box((x+q*.10*s,y-.002,z),(.03*s,.21*s,.228*s),LEATHER,(.35,.20,.12)) for q in(-1,1)]; k.box((x,y+.10*s,z+.115*s),(.05*s,.05*s,.015*s),METAL,GOLD)
@model('inn',601)
def _(k):      # two floors of thatch, the top one hanging over the road, and a lean-to for the horse
    at(k,(.26,0,-.14)); frame_house(k,1.80,1.16,1.92,.80,tint=(1.0,.93,.80),th=(1.02,.92,.78),door=-.30,wins=(),side=False); z=.60
    k.beam((-.94,1.04,z),(.94,1.04,z),.11,seg=2); k.beam((.91,1.04,-.58),(.91,1.04,.58),.11,seg=2); window(k,(.22,.48,z)); window(k,(.62,.48,z)); [window(k,(x,1.30,z)) for x in(-.60,-.10,.40)]; window(k,(.91,.50,0),True); window(k,(.91,1.30,0),True); at(k,(0,0,0))
    chimney(k,(.90,-.42),1.8,2.98); chimney(k,(-.36,-.42),1.8,2.92,.26); bed(k,-.62,1.56,.44)
    [k.beam((x,0,z),(x,.94-.10*(z>0),z),.09) for x in(-1.36,-.76) for z in(-.60,.36)]; k.grid(lambda u,v:(-1.46+.82*u,.98-.16*v+.10*u,-.72+1.22*v),4,4,THATCH,(1,.9,.76),lambda u,v:(u*.8,v*1.2),flip=True); k.grid(lambda u,v:(-1.46+.82*u,.93-.16*v+.10*u,-.72+1.22*v),4,4,THATCH,(.6,.5,.4),lambda u,v:(u*.8,v*1.2)); k.box((-1.08,0,-.48),(.50,.24,.20),BOARDS,(.8,.66,.5)); k.blob((-1.08,.24,-.48),(.24,.08,.10),THATCH,(1.2,1,.55),2,.3)
    lamp(k,(-.62,.86),.95); trunk(k,.62,.66); trunk(k,.66,.64,.7,(.40,.30,.40),.20); barrel(k,(1.22,0,.66),.9)
@model('a1inn',602)
def _(k):      # a coaching inn, with an arch for the coach to get stuck in
    c=(-.02,-.16); gable(k,2.60,1.12,2.02,.54,BRICK,(1.04,.92,.84),SLATE,c=c); band(k,2.60,1.12,1.0,.07,W,c=c); band(k,2.60,1.12,1.94,.07,W,c=c,out=.05); z=.405
    k.box((.80,0,z),(.70,.92,.05),RENDER,(.10,.08,.07)); k.tube([(.80+C(math.pi*i/10)*.36,.72+Sn(math.pi*i/10)*.22,z+.03) for i in range(11)],[.045]*11,RENDER,W,6); [k.box((.80+s*.36,0,z+.03),(.09,.74,.07),RENDER,W) for s in(-1,1)]; [k.beam((.80+s*.32,.02,z+.04),(.80+s*.62,.66,z+.36),.05,.62,BOARDS,GRN,jit=0) for s in()]
    door(k,(-.42,0,z),.34,.76,BLUE); [lit(k,(x,.26,z+.01),.34,.50,n=(2,2)) for x in(-1.00,.10)]; [lit(k,(x,1.22,z),.28,.46,n=(1,2)) for x in(-1.02,-.52,-.02,.48,.98)]; [stack(k,(x,-.16),2.0,2.86,.24) for x in(-1.06,1.02)]; bed(k,-.74,1.86,z-.04,1.05); lamp(k,(-.10,.82),1.1); trunk(k,-1.0,.68); trunk(k,-.72,.76,.8,(.24,.30,.42)); [bush(k,(x,.62),.11) for x in(1.30,)]
@model('a2inn',603)
def _(k):      # the station hotel: far too many windows, and a clock
    c=(0,-.18); k.box((c[0],0,c[1]),(2.66,2.64,1.12),BRICK,(1.0,.66,.54),n=9); [band(k,2.66,1.12,y,.07,(.94,.86,.68),c=c) for y in(.98,1.76)]; band(k,2.66,1.12,2.56,.10,(.94,.86,.68),c=c,out=.015); z=.385
    [lit(k,(x,y,z),.25,.46,n=(1,1)) for y in(1.18,1.94) for x in(-1.10,-.72,.72,1.10)]; [lit(k,(s*.92,.26,z+.01),.56,.52,n=(3,1)) for s in(-1,1)]; k.box((0,0,z+.04),(.70,2.78,.20),BRICK,(.96,.62,.50)); door(k,(0,0,z+.145),.36,.78,BLUE); [lit(k,(x,1.18,z+.145),.20,.44) for x in(-.16,.16)]
    k.box((0,1.94,z+.13),(.50,.50,.05),RENDER,(.94,.86,.68)); k.tube([(0,2.19,z+.15),(0,2.19,z+.18)],[.20,.20],RENDER,W,18,tag=WINDOW); k.box((0,2.19,z+.182),(.02,.14,.01),RENDER,(.05,.05,.06)); k.box((.045,2.18,z+.182),(.10,.02,.01),RENDER,(.05,.05,.06)); at(k,(0,2.78,z-.10)); pyramid(k,(0,2.78,z-.10),.78,.66,SLATE,(.7,.8,.9)); at(k,(0,0,0))
    [stack(k,(s*1.12,-.3),2.6,3.2,.24) for s in(-1,1)]; k.box((0,.92,z+.36),(.90,.05,.46),RENDER,(.10,.12,.14)); [bar(k,(s*.40,0,z+.54),(s*.40,.92,z+.54),.035,METAL,IRON) for s in(-1,1)]; [lamp(k,(s*.66,.82),1.05) for s in(-1,1)]; trunk(k,1.02,.70); trunk(k,1.04,.68,.75,(.20,.24,.34),.20); bed(k,-.42,1.70,z+.10,.9)
@model('a3inn',604)
def _(k):      # a motorway hotel. All the rooms are the same room
    k.box((0,0,0),(2.94,.05,1.90),PAVE,(.62,.62,.64)); flat(k,2.10,2.16,1.04,RENDER,(.93,.92,.90),(-.34,-.36)); z=.165
    for y in(.86,1.50): k.box((-.34,y-.06,z+.10),(2.12,.05,.30),RENDER,(.22,.24,.28)); [(k.box((-1.14+i*.54,y+.02,z+.005),(.20,.46,.02),RENDER,((.20,.46,.72),(.95,.62,.16))[(i+(y>1))%2]),k.box((-.88+i*.54,y+.16,z+.005),(.24,.28,.02),RENDER,(1.0,.84,.55),tag=WINDOW)) for i in range(4)]; [bar(k,(-1.36+j*.17,y,z+.24),(-1.36+j*.17,y+.22,z+.24),.014,METAL,(.7,.72,.76)) for j in range(13)]; bar(k,(-1.38,y+.22,z+.24),(.70,y+.22,z+.24),.03,METAL,(.7,.72,.76))
    k.box((-.34,.08,z+.005),(2.0,.62,.02),RENDER,(1.0,.88,.62),tag=WINDOW); [bar(k,(-1.34+j*.25,.05,z+.02),(-1.34+j*.25,.74,z+.02),.022,ROCK,IRON) for j in range(9)]
    k.tube([(1.14,.05,-.46),(1.14,2.42,-.46)],[.05,.05],METAL,(.7,.72,.76),10); k.box((1.14,1.70,-.46),(.12,1.0,.50),RENDER,BLUE); [(k.box((1.14+q*.065,1.86,-.46),(.012,.07,.36),RENDER,W,tag=WINDOW),k.box((1.14+q*.067,1.93,-.40),(.012,.08,.24),RENDER,(1,.8,.3),tag=WINDOW),k.box((1.14+q*.067,2.30,-.46),(.012,.22,.22),RENDER,(1,.8,.3),tag=WINDOW)) for q in(-1,1)]; k.box((1.14,1.92,-.205),(.09,.07,.012),RENDER,W,tag=WINDOW)
    car(k,(.92,.05,.56),(.72,.10,.08),math.pi/2); [k.box((x,.052,.62),(.02,.004,.58),RENDER,W) for x in(-1.2,-.62,-.04,.54)]; trunk(k,-.30,.52,.8,(.10,.12,.14),.05)
@model('cinn',605)
def _(k):      # one bear skin, eleven strangers
    tent(k,(-.62,-.22),.88,1.72,11,1); tent(k,(.70,-.34),.62,1.24,9,0); fire(k,(.34,.52),.95); [k.box((x,0,z),(.46,.05,.24),CLOTH,HIDE[i%len(HIDE)]) for i,(x,z) in enumerate(((-.40,.80),(1.02,.42)))]; [k.blob((x,.07,z),(.09,.06,.11),CLOTH,(.8,.7,.56),1,.2) for x,z in((-.58,.80),(1.18,.42))]
    k.beam((-1.32,0,.62),(-1.32,1.30,.62),.07,layer=BARK); tusk(k,(-1.32,1.02,.62),.5,1); skull(k,(-1.32,1.30,.62)); boulders(k,((1.30,-.70,.16),(-1.30,-.76,.14),(.02,.86,.09)))
@model('einn',606)
def _(k):      # flat roofs, a stair up the side and a mattress on top, because it is cooler
    mud(k,1.90,1.16,1.06,c=(-.36,-.20)); at(k,(0,1.04,0)); mud(k,1.10,.92,.92,c=(-.72,-.28)); at(k,(0,0,0)); dark(k,(-.36,0,.385),.34,.76); [k.box((x,.50,.382),(.17,.22,.03),MUD,(.95,.72,.40),tag=WINDOW) for x in(-1.0,.28)]; [k.box((x,1.42,.185),(.16,.22,.03),MUD,(.95,.72,.40),tag=WINDOW) for x in(-1.0,-.46)]; frieze(k,-1.24,.52,.88,.385)
    [k.box((.74,0,-.66+.0+j*.17),(.30,1.04*(7-j)/7,.17),MUD,(1.24,1.02,.72)) for j in range(7)]; k.box((.24,1.12,-.24),(.40,.08,.66),CLOTH,(.92,.88,.78)); k.box((.24,1.18,-.46),(.32,.07,.16),CLOTH,OCHRE); awn(k,-.02,.62,.0,.38,.98,(BLUE,W)) if False else awn(k,-.72,.02,-.60,.42,.94,(BLUE,W)); palm(k,1.16,.44,1.7); jars(k,((.60,.62),(.84,.70),(-1.18,.66))); table(k,.10,.74,1,(.95,.80,.55)) if False else None
# ---- the green: five tiles each way. The middle is left empty, and so is a ring round it, because people run round it
def bench(k,x,z,turn=0): k.m=Matrix.Translation((x,0,z))@Matrix.Rotation(turn,4,'Y'); k.box((0,.24,0),(.70,.04,.22),BOARDS,(.86,.68,.50)); k.box((0,.38,-.11),(.70,.14,.03),BOARDS,(.86,.68,.50)); [k.box((q*.28,0,0),(.05,.44 if False else .24,.20),TIMBER,(.8,.7,.6)) for q in(-1,1)]; [k.box((q*.28,.24,-.11),(.045,.28,.04),TIMBER,(.8,.7,.6)) for q in(-1,1)]; k.m=Matrix()
@model('green',611)
def _(k):
    n=44; k.grid(lambda u,v:((C(-u*T)*2.46*(v+.0001))*(1+.02*Sn(u*T*5)),.010+.012*(1-v),(Sn(-u*T)*2.46*(v+.0001))*(1+.02*Sn(u*T*4))),n,6,THATCH,(.40,.62,.26),lambda u,v:(C(u*T)*v*3.6,Sn(u*T)*v*3.6),flip=True)
    k.grid(lambda u,v:(C(-u*T)*(1.32+.36*v),.028+.006*Sn(v*math.pi),Sn(-u*T)*(1.32+.36*v)),n,2,MUD,(1.15,.95,.70),lambda u,v:(u*9,v*.4),flip=True)      # worn bare
    [k.blob((C(T*i/15+.1)*2.44,.05,Sn(T*i/15+.1)*2.44),(.10+.03*(i%3),.08,.09),ROCK,(1.02,1,.94),2,.2) for i in range(15) if i not in(3,4)]
    k.tube([(0,.0,0),(0,.05,0)],[.46,.42],COBBLE,(1.05,1,.95),20)
    bench(k,-2.05,-1.02,.95); bench(k,1.02,-2.05,-.42)
    k.box((-1.05,0,-2.10),(.07,.62,.07),TIMBER,(.8,.7,.6)); k.box((-.45,0,-2.10),(.07,.62,.07),TIMBER,(.8,.7,.6)); [k.box((-.75,y,-2.10),(.62,.13,.05),BOARDS,(.80,.62,.44)) for y in(.36,.50)]; [k.tube([(-.75+q,.495,-2.07),(-.75+q,.495,-2.065)],[r,r],RENDER,(.04,.03,.03),12) for q,r in((-.20,.036),(0,.062),(.20,.036))]      # the stocks
    k.box((2.02,0,-.95),(.06,.95,.06),TIMBER,(.85,.75,.65)); [k.box((2.02,y,-.95),(.40,.10,.04),BOARDS,c) for y,c in((.80,(.9,.76,.56)),(.66,(.84,.68,.48)))]
    [bush(k,p,r,t) for p,r,t in(((-2.10,.55),.12,(.42,.62,.30)),((-2.18,.30),.09,(.8,.5,.55)),((2.15,-.55),.10,(.42,.62,.30)))]
def cheese(k,p,r,h,cut=False,col=CH,rind=RIND):
    x,y,z=p
    if not cut: k.tube([(x,y,z),(x,y+h*.12,z),(x,y+h*.88,z),(x,y+h,z)],[r*.93,r,r,r*.93],RENDER,rind,22); k.tube([(x,y+h,z),(x,y+h+.004,z)],[r*.92,r*.92],RENDER,col,22); return
    a0,a1=.35,T-.75; n=24; P=lambda a,q,yy:(x+C(a)*q,yy,z+Sn(a)*q); f=[a0+(a1-a0)*i/n for i in range(n+1)]
    for a,b in zip(f,f[1:]): k.face([P(a,r,y),P(a,r,y+h),P(b,r,y+h),P(b,r,y)],RENDER,rind,smooth=False); k.face([(x,y+h,z),P(b,r,y+h),P(a,r,y+h)],RENDER,col)
    for a,s in((a0,1),(a1,-1)): k.face([(x,y,z),(x,y+h,z),P(a,r,y+h),P(a,r,y)][::s],RENDER,(1.0,.84,.42)); [k.blob(P(a,r*q,y+h*w),(.035*r*2,.035*r*2,.035*r*2),RENDER,(.72,.46,.14),1,0) for q,w in((.35,.6),(.6,.3),(.75,.7))]
def stall(k,i,cols):      # on a tile of its own, with the counter towards the middle
    cx,cz=((-2,2),(2,2),(2,-2),(-2,-2))[i]; at(k,(cx,0,cz),math.atan2(-cx,-cz)); w=.92
    k.box((0,0,.30),(w,.40,.26),BOARDS,(.86,.66,.46),n=2); k.box((0,.40,.30),(w+.08,.04,.34),BOARDS,(1,.82,.60)); i!=1 and [k.beam((s*.44,0,q),(s*.44,1.22 if q<0 else 1.05,q),.05) for s in(-1,1) for q in(-.36,.38)]
    for j in range(6 if i!=1 else 0):      # the near one has no roof, or nobody would see past it
        f=lambda u,v,j=j:(-.52+(j+u)*1.04/6,1.27-.24*v-.05*Sn(v*math.pi),-.42+.98*v); k.grid(f,1,5,CLOTH,cols[j%2],flip=True); k.grid(lambda u,v:(f(u,v)[0],f(u,v)[1]-.012,f(u,v)[2]),1,5,CLOTH,tuple(c*.7 for c in cols[j%2])); k.face([(-.52+j*1.04/6,1.03,.56),(-.52+(j+1)*1.04/6,1.03,.56),(-.52+(j+.5)*1.04/6,.92,.57)][::-1],CLOTH,cols[j%2]); k.face([(-.52+j*1.04/6,1.03,.56),(-.52+(j+1)*1.04/6,1.03,.56),(-.52+(j+.5)*1.04/6,.92,.57)],CLOTH,cols[j%2])
    for j in range(4):
        x=-.33+j*.22; c=((CH,RIND),((.98,.93,.78),(.94,.90,.80)),((1,.84,.45),(.70,.12,.10)),((.90,.88,.74),(.40,.46,.40)))[(i+j)%4]; cheese(k,(x,.44,.32),.095,.075,j==1,c[0],c[1])
        if j%2==0: cheese(k,(x,.52,.31),.075,.065,False,c[0],c[1])
    at(k,(0,0,0))
@model('fair',612)
def _(k):
    k.tube([(0,0,0),(0,2.55,0)],[.05,.035],BARK,(1.4,1.3,1.1),9); k.blob((0,2.60,0),(.09,.09,.09),RENDER,GOLD,2,0)
    k.tube([(0,0,0),(0,.24,0)],[.44,.40],BOARDS,(.84,.62,.44),16); k.tube([(0,.24,0),(0,.26,0)],[.49,.49],CLOTH,W,20); cheese(k,(0,.26,0),.40,.32,True); k.m=Matrix.Translation((0,-.26,0)); k.box((0,.86,.02),(.03,.30,.03),TIMBER,(.8,.7,.6)); k.box((0,1.06,.05),(.44,.20,.02),RENDER,RED); k.blob((0,1.16,.065),(.055,.055,.02),RENDER,GOLD,2,0); [k.face([(q*.02,1.12,.066),(q*.02+.03,1.12,.066),(q*.05+.015,1.07,.066)][::-1],RENDER,GOLD) for q in(-1,1)]
    k.m=Matrix(); P=((RED,W),(BLUE,W),(GRN,W),(GOLD,W)); [stall(k,i,P[i]) for i in range(4)]
    for i,(cx,cz) in enumerate(((-2,2),(2,2),(2,-2),(-2,-2))):
        if i==1: continue      # that one would hang right across the middle
        a=Vector((0,2.42,0)); b=Vector((cx*.88,1.28,cz*.88)); f=lambda t:a.lerp(b,t)-Vector((0,.34*Sn(t*math.pi),0)); n=15; k.tube([tuple(f(j/n)) for j in range(n+1)],[.007]*(n+1),CLOTH,(.8,.75,.6),4,False)
        for j in range(n): p,q=f((j+.12)/n),f((j+.88)/n); m=(p+q)/2-Vector((0,.15,0)); [k.face([tuple(p),tuple(q),tuple(m)][::s],CLOTH,(RED,W,BLUE,GOLD,(.30,.50,.24))[(i+j)%5]) for s in(1,-1)]
model('cheesewheel',613)(lambda k:(k.tube([(-.07,0,0),(-.055,0,0),(.055,0,0),(.07,0,0)],[.20,.215,.215,.20],RENDER,RIND,22),[k.tube([(q*.071,0,0),(q*.074,0,0)],[.195,.195],RENDER,CH,22) for q in(-1,1)],[k.blob((q*.074,C(a)*.11,Sn(a)*.11),(.006,.03,.03),RENDER,(.72,.42,.12),1,0) for q in(-1,1) for a in(.4,1.9,3.6,5.0)],[k.box((q*.075,-.02,0),(.006,.05,.17),RENDER,RED) for q in(-1,1)]))
export(O,'assets/mesh/inn.glb'); print(sum(len(o.data.polygons) for o in O))
