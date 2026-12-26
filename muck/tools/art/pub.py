"""The pub in all six ages, and what they put up for Christmas and the other days. python tools/art/pub.py"""
import os
D0=os.path.dirname(os.path.abspath(__file__)); exec(open(os.path.join(D0,'homes.py')).read().split('# ---- thatch.')[0])      # the same tools, without the houses
RED=(.60,.09,.08); GRN=(.10,.26,.15); W=(.95,.94,.90); AMBER=(1.0,.70,.30)
def mug(k,p,s=1.0,col=(.70,.52,.30)):
    x,y,z=p; k.tube([(x,y,z),(x,y+.15*s,z)],[.062*s,.056*s],BOARDS,col,10); k.blob((x,y+.16*s,z),(.066*s,.04*s,.066*s),CLOTH,(1.0,.97,.88),1,.15); k.tube([(x+.055*s,y+.03*s,z),(x+.12*s,y+.05*s,z),(x+.12*s,y+.11*s,z),(x+.055*s,y+.13*s,z)],[.014*s]*4,BOARDS,col,5)
def table(k,x,z,n=2,col=(.72,.56,.40)):
    k.box((x,.30,z),(.62,.045,.34),BOARDS,col); [k.beam((x+a*.24,0,z+b*.10),(x+a*.20,.31,z+b*.06),.05) for a in(-1,1) for b in(-1,1)]; [(k.box((x,.17,z+b*.30),(.62,.04,.13),BOARDS,col),[k.beam((x+a*.22,0,z+b*.30),(x+a*.22,.18,z+b*.30),.04) for a in(-1,1)]) for b in(-1,1)]
    [mug(k,(x-.18+i*.34/max(1,n-1),.345,z+(-.05 if i%2 else .06)),.8) for i in range(n)]
def sign(k,x,y,z,col=RED,s=1.0):      # hangs out over the door: a mug on a board
    k.box((x,y,z+.17),(.04,.05,.42),TIMBER,(.8,.7,.6)); [k.tube([(x,y,z+q),(x,y-.09,z+q)],[.008,.008],ROCK,IRON,4) for q in(.10,.32)]; k.box((x,y-.45*s,z+.21),(.045,.36*s,.32*s),BOARDS,col)
    for q in(-1,1): k.box((x+q*.026,y-.37*s,z+.20),(.012,.17*s,.13*s),RENDER,GOLD); k.box((x+q*.028,y-.22*s,z+.20),(.014,.05*s,.16*s),RENDER,W); k.box((x+q*.026,y-.34*s,z+.29),(.012,.10*s,.035*s),RENDER,GOLD)
def lit(k,p,w,h,side=False,n=(1,1)): pane(k,p,w,h,side,bars=n)
@model('pub',501)
def _(k):
    at(k,(-.30,0,-.22)); frame_house(k,1.90,1.10,1.24,.80,tint=(1.0,.90,.74),th=(1,.95,.86),door=-.35,wins=(.18,.62),side=True); at(k,(0,0,0))
    chimney(k,(-1.0,-.40),1.2,2.25); sign(k,-1.12,1.18,.34); table(k,.62,.70,3); barrel(k,(1.12,0,.18),1.0); barrel(k,(1.26,0,-.14),1.0); barrel(k,(1.16,.52,.02),.8); barrel(k,(-1.22,0,.66),.8); lamp(k,(-.22,.62),.9) if False else None
@model('a1pub',502)
def _(k):
    gable(k,2.20,1.12,1.56,.52,BRICK,(1.05,.98,.94),TILE,c=(-.16,-.22)); band(k,2.20,1.12,.92,.05,W,c=(-.16,-.22)); door(k,(-.16,0,.345),.34,.76,GRN); [k.box((-.16+s*.62,.18,.36),(.66,.62,.07),BOARDS,GRN) for s in(-1,1)]; [lit(k,(-.16+s*.62,.24,.40),.54,.50,n=(3,2)) for s in(-1,1)]
    k.box((-.16,.94,.36),(1.96,.17,.05),BOARDS,GRN); mug(k,(-.16,.95,.41),.9,GOLD); [lit(k,(-.16+x,1.06,.345),.26,.36) for x in(-.72,0,.72)]; [stack(k,(-.16+s*.86,-.22),1.6,2.36,.22) for s in(-1,1)]; sign(k,-1.16,1.42,.30,GRN); table(k,.80,.74,2); barrel(k,(1.26,0,.12),.95); barrel(k,(1.26,0,-.30),.95)
@model('a2pub',503)
def _(k):
    k.box((-.10,0,-.18),(2.40,1.96,1.12),BRICK,(.90,.66,.60),n=3); band(k,2.40,1.12,1.90,.12,(.92,.84,.64),c=(-.10,-.18)); band(k,2.40,1.12,1.06,.07,(.92,.84,.64),c=(-.10,-.18)); k.box((-.10,0,.40),(2.36,1.0,.09),TILE,(.34,.07,.07)); door(k,(-.10,0,.455),.42,.80,(.20,.05,.04))
    [lit(k,(-.10+s*.72,.26,.45),.74,.56,n=(4,2)) for s in(-1,1)]; k.box((-.10,.98,.44),(2.2,.20,.06),RENDER,(.10,.05,.04)); mug(k,(-.10,1.00,.50),1.1,GOLD); [mug(k,(-.10+s*.80,1.01,.50),.8,GOLD) for s in(-1,1)]; [lit(k,(-.10+x,1.22,.385),.30,.52) for x in(-.84,-.28,.28,.84)]
    k.box((-.10,1.96,.30),(.90,.34,.14),BRICK,(.90,.66,.60)); k.box((-.10,2.30,.30),(1.0,.06,.20),RENDER,(.92,.84,.64)); [stack(k,(-.10+s*1.0,-.4),1.9,2.7,.24) for s in(-1,1)]; [lamp(k,(-.10+s*1.12,.72),1.1) for s in(-1,1)]; barrel(k,(.72,0,.74),.9); barrel(k,(.44,0,.80),.75)
@model('a3pub',504)
def _(k):
    k.box((0,0,0),(2.84,.05,1.84),PAVE); flat(k,2.10,1.10,1.34,RENDER,(.20,.21,.23),(-.24,-.28)); k.box((-.24,.10,.28),(1.90,.92,.02),RENDER,(1.0,.80,.50),tag=WINDOW); [bar(k,(-1.18+j*.314,.08,.30),(-1.18+j*.314,1.04,.30),.024,ROCK,IRON) for j in range(7)]
    k.box((-.24,1.10,.32),(1.90,.22,.06),BOARDS,(.86,.56,.32)); mug(k,(-.90,1.36,.10),2.0,GOLD); [k.tube([(-1.22+j*.34,1.10-.06*(j%2),.62),(-1.05+j*.34,1.04+.06*(j%2),.62)],[.008]*2,ROCK,IRON,4) for j in range(8)]; [k.blob((-1.14+j*.34,1.04,.62),(.035,.045,.035),RENDER,AMBER,1,0,tag=WINDOW) if False else k.box((-1.14+j*.34,1.0,.62),(.05,.06,.05),RENDER,AMBER,tag=WINDOW) for j in range(8)]
    [bar(k,(x,.05,.62),(x,1.12,.62),.03,ROCK,IRON) for x in(-1.24,1.38)]; table(k,-.72,.62,2,(.80,.62,.44)); table(k,.40,.62,3,(.80,.62,.44)); k.tube([(1.12,.05,-.30),(1.12,1.10,-.30)],[.17,.17],METAL,(.90,.62,.36),16); k.blob((1.12,1.10,-.30),(.17,.10,.17),METAL,(.90,.62,.36),2,0)
@model('cpub',505)
def _(k):      # fermented something, in a hole
    tent(k,(-.55,-.30),.72,1.40,9,1); fire(k,(.45,.30),1.1); [(k.tube([(x,0,z),(x,.20,z)],[.13,.12],BARK,(1,.9,.8),9)) for x,z in((.05,.62),(.85,.58),(.98,.02),(.10,-.05))]; k.tube([(1.10,0,-.52),(1.10,.10,-.52),(1.10,.34,-.52),(1.10,.44,-.52)],[.16,.24,.22,.15],LEATHER,HIDE[1],12); k.tube([(1.10,.43,-.52),(1.10,.435,-.52)],[.14,.14],MUD,(.60,.36,.12),12); tusk(k,(-1.2,0,.45),.7,-1); [mug(k,(x,.20,z),.75,BONE) for x,z in((.05,.62),(.98,.02))]; boulders(k,((-1.0,.70,.13),(-.20,.80,.10)))
@model('epub',506)
def _(k):
    mud(k,1.70,1.10,1.06,c=(-.45,-.24)); dark(k,(-.80,0,.315),.32,.74); [k.box((x,.56,.312),(.18,.20,.03),MUD,(.95,.72,.40),tag=WINDOW) for x in(-.35,.05)]; frieze(k,-1.22,.32,.92,.315); awn(k,.46,1.30,-.60,.30,.92,(OCHRE,W)); jars(k,((.62,-.40),(.86,-.44),(1.10,-.38),(.74,-.18),(1.0,-.16))); table(k,.40,.70,2,(.95,.80,.55)); palm(k,-1.24,.66,1.4); jars(k,((1.24,.60),))
model('tmug',507)(lambda k:mug(k,(0,-.08,0),.95))
# ---- days worth having: stood on one tile in the middle of the village
@model('xtree',511)
def _(k):
    k.tube([(0,0,0),(0,.30,0)],[.20,.24],BOARDS,RED,12); k.tube([(0,.2,0),(0,.6,0)],[.06,.05],BARK,(1,.9,.8),8)
    for i in range(6): y=.42+i*.30; r=.74-i*.112; n=11; [k.beam((C(a)*.03,y+.26,Sn(a)*.03),(C(a)*r,y-.02,Sn(a)*r),.13-.012*i,.05,THATCH,(.16+.03*(j%2),.40,.18),taper=.5) for j in range(n) for a in[T*j/n+i*.3]]; k.tube([(0,y,0),(0,y+.40,0)],[r*.80,.03],THATCH,(.13,.33,.15),12)
    for i in range(34): f=i/34; y=.48+f*1.50; r=.70*(1-f)+.10; a=i*2.4; k.blob((C(a)*r,y,Sn(a)*r),(.05,.05,.05),RENDER,((.80,.10,.09),GOLD,(.16,.30,.70),(.90,.88,.84))[i%4],1,0); f2=a+1.1; k.box((C(f2)*r,y+.05,Sn(f2)*r),(.035,.045,.035),RENDER,(1,.85,.5),tag=WINDOW)
    for j in range(5): a=math.pi/2+T*j/5; b=a+T/10; c=a-T/10; [k.face([(0,2.42,q*.03),(C(c)*.06,2.42+Sn(c)*.06,0),(C(a)*.17,2.42+Sn(a)*.17,0),(C(b)*.06,2.42+Sn(b)*.06,0)][::q],RENDER,(1,.80,.30)) for q in(1,-1)]
    for x,z,s,c in((.62,.40,.26,RED),(.42,.68,.20,GRN),(-.55,.55,.24,(.20,.28,.56)),(-.75,.20,.18,GOLD)): k.box((x,0,z),(s,s*.8,s),CLOTH,c); k.box((x,0,z),(s*1.03,s*.82,s*.18),CLOTH,W); k.box((x,0,z),(s*.18,s*.82,s*1.03),CLOTH,W)
@model('eggs',512)
def _(k):
    k.tube([(0,0,0),(0,.10,0),(0,.30,0)],[.34,.42,.48],THATCH,(1.0,.80,.52),16,False); k.tube([(0,.24,0),(0,.26,0)],[.44,.44],THATCH,(.9,.85,.45),16); k.tube([(C(math.pi*i/12)*.46,.28+Sn(math.pi*i/12)*.62,0) for i in range(13)],[.035]*13,THATCH,(.9,.7,.45),6)
    cols=((.86,.40,.52),(.36,.62,.80),(.95,.80,.34),(.52,.72,.40),(.66,.48,.78),(.94,.92,.86))
    for i in range(13): a=i*2.4; r=.09*i**.5; k.blob((C(a)*r,.36+.10*(1-r*2),Sn(a)*r),(.095,.13,.095),RENDER,cols[i%6],2,0)
    for i,(x,z) in enumerate(((.66,.30),(-.62,.42),(.30,.72),(-.30,-.66),(.72,-.35))): k.blob((x,.09,z),(.08,.10,.08),RENDER,cols[i],2,0)
def pumpkin(k,x,z,s,y=0,face=True):
    for j in range(9): a=T*j/9; k.blob((x+C(a)*.13*s,y+.17*s,z+Sn(a)*.13*s),(.12*s,.17*s,.12*s),RENDER,(.92,.42+.04*(j%2),.08),2,0)
    k.tube([(x,y+.30*s,z),(x+.03*s,y+.42*s,z)],[.035*s,.025*s],BARK,(.5,.7,.35),6)
    if face: [k.box((x+q*.09*s,y+.18*s,z+.228*s),(.07*s,.07*s,.03*s),RENDER,(1,.75,.25),tag=WINDOW) for q in(-1,1)]; k.box((x,y+.09*s,z+.232*s),(.18*s,.05*s,.025*s),RENDER,(1,.75,.25),tag=WINDOW)
@model('pumpkins',513)
def _(k): pumpkin(k,0,.10,1.7); pumpkin(k,.55,.35,1.1); pumpkin(k,-.55,.40,1.25); pumpkin(k,.30,-.40,1.0,0,False); k.beam((-.45,0,-.45),(-.45,1.35,-.45),.06); k.beam((-.85,1.0,-.45),(-.05,1.0,-.45),.05); k.tube([(-.45,.45,-.45),(-.45,1.05,-.45)],[.24,.17],CLOTH,(.22,.17,.26),10); pumpkin(k,-.45,-.45,.95,1.10)
@model('bonfire',514)
def _(k):
    fire(k,(0,0),1.9); [k.beam((C(T*i/9)*.46,0,Sn(T*i/9)*.46),(C(T*i/9)*.05,.85,Sn(T*i/9)*.05),.09,layer=BARK) for i in range(9)]
@model('maypole',515)
def _(k):
    k.tube([(0,0,0),(0,2.7,0)],[.055,.04],BARK,(1.4,1.3,1.1),10); k.blob((0,2.74,0),(.08,.08,.08),RENDER,GOLD,2,0); [k.blob((C(T*i/12)*.24,2.45,Sn(T*i/12)*.24),(.08,.07,.08),THATCH,(.35,.6,.25),1,.2) for i in range(12)]; [k.blob((C(T*i/8)*.25,2.50,Sn(T*i/8)*.25),(.05,.05,.05),CLOTH,((.9,.35,.45),W,(.95,.8,.3))[i%3],1,.1) for i in range(8)]
    cols=(RED,W,(.16,.34,.62),GOLD,(.30,.50,.24),PINK,(.55,.35,.65),(.9,.5,.2))
    for i in range(8): a=T*i/8; k.tube([(C(a)*(.06+.86*t),2.52-2.1*t**1.25,Sn(a)*(.06+.86*t)) for t in[j/8 for j in range(9)]],[.022]*9,CLOTH,cols[i],4,False)
@model('hearts',516)
def _(k):
    k.tube([(C(math.pi*i/14)*.70,.1+Sn(math.pi*i/14)*1.6,0) for i in range(15)],[.05]*15,BARK,(1.2,1.1,.9),7); [k.blob((C(math.pi*i/26)*.70+k.r.uniform(-.05,.05),.1+Sn(math.pi*i/26)*1.6,k.r.uniform(-.07,.07)),(.10,.09,.10),THATCH if i%2 else CLOTH,(.30,.55,.24) if i%2 else ((.86,.14,.20),PINK)[i//2%2],1,.2) for i in range(27)]
    for q in(-1,1): k.blob((q*.12,1.38,.0),(.15,.15,.07),RENDER,(.80,.07,.12),2,0)
    k.face([(-.255,1.33,.05),(0,1.04,.05),(.255,1.33,.05),(0,1.40,.07)],RENDER,(.80,.07,.12)); k.face([(.255,1.33,-.05),(0,1.04,-.05),(-.255,1.33,-.05),(0,1.40,-.07)],RENDER,(.80,.07,.12))
@model('clover',517)
def _(k):
    [k.beam((x,0,0),(x,1.9,0),.06) for x in(-.85,.85)]
    for i in range(13): x=-.85+1.7*i/12; y=1.85-.28*(1-(2*i/12-1)**2); y2=1.85-.28*(1-(2*(i+1)/12-1)**2); [k.face([(x,y,0),(x+.07,y-.22,0),(x+.13,y2 if i<12 else y,0)][::q],CLOTH,((.10,.45,.18),W,(.92,.46,.12))[i%3]) for q in(1,-1)] if i<12 else None
    barrel(k,(0,0,0),1.2); mug(k,(-.10,.52,.05),1.0); mug(k,(.13,.52,-.03),1.0); [k.blob((C(a)*.09,1.0+Sn(a)*.09+.0,0),(.075,.075,.03),THATCH,(.12,.50,.20),2,0) for a in(math.pi/2,math.pi*7/6,math.pi*11/6)]; k.beam((0,.70,0),(0,.95,0),.03)
@model('sheaves',518)
def _(k):
    k.box((0,.40,0),(1.5,.06,.62),BOARDS,(.75,.6,.45)); [k.beam((a*.62,0,b*.22),(a*.62,.41,b*.22),.06) for a in(-1,1) for b in(-1,1)]
    for x,z in((-.88,.45),(.90,.38),(-.80,-.55),(.75,-.60)): k.tube([(x,0,z),(x,.26,z),(x,.62,z)],[.17,.08,.22],THATCH,(1.25,1.02,.55),12,False); k.blob((x,.62,z),(.22,.10,.22),THATCH,(1.3,1.05,.55),2,.4)
    pumpkin(k,-.50,0,.75,.46,False); [k.blob((-.12+i*.13,.53,.06*(-1)**i),(.09,.07,.12),RENDER,(.80,.52,.24),2,0) for i in range(3)]; k.tube([(.45,.46,0),(.45,.58,0)],[.15,.15],RENDER,(1,.78,.34),16); [k.blob((.62,.50,-.12+i*.11),(.055,.055,.055),RENDER,((.75,.10,.08),(.45,.62,.2))[i%2],1,0) for i in range(3)]
export(O,'assets/mesh/party.glb'); print(sum(len(o.data.polygons) for o in O))
