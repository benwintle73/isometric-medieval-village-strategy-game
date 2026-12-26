"""The gym and the beauty studio in all four ages, the undertaker's horse and cart and what replaced it. python tools/art/town.py"""
import sys,os; H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H); from kit import *
exec(open(H+'/buildings.py').read().split('O=[]')[0]); old_wheel=wheel
exec(open(H+'/ages.py').read().split('fresh()\n# -')[0].split('from kit import *')[1]); fresh()
BLACK=(.055,.055,.065); GOLD=(.95,.70,.28); PINK=(.86,.42,.55); STEEL=(.62,.64,.68)
def barbell(k,p,L=.62,r=.12,ang=0,col=(.12,.12,.13),layer=ROCK):
    x,y,z=p; u=V((C(ang),0,Sn(ang))); q=V((x,y+r,z)); bar(k,q-u*L/2,q+u*L/2,.024,ROCK,STEEL)
    for s in(-1,1):
        for d,f in((.40,1),(.33,.78)): k.tube([tuple(q+u*s*L*d-u*.02),tuple(q+u*s*L*d+u*.02)],[r*f,r*f],layer,col,14)
def rack(k,p,n=4): x,y,z=p; [bar(k,(x+s*.34,0,z),(x+s*.34,.46,z),.035,ROCK,IRON) for s in(-1,1)]; [bar(k,(x-.36,h,z),(x+.36,h,z),.05,ROCK,IRON) for h in(.20,.42)]; [k.tube([(x-.27+i*.18,h+.055,z-.08),(x-.27+i*.18,h+.055,z+.08)],[.05,.05],ROCK,(.12,.12,.13),8) for i in range(n) for h in(.20,.42)]
def bag(k,p,h=1.25,col=(.42,.16,.10)): x,z=p; bar(k,(x,0,z),(x,h,z),.05,ROCK,IRON); bar(k,(x,h,z),(x+.30,h,z),.045,ROCK,IRON); bar(k,(x+.27,h-.22,z),(x+.27,h,z),.012,ROCK,STEEL); k.tube([(x+.27,h-.86,z),(x+.27,h-.82,z),(x+.27,h-.26,z),(x+.27,h-.22,z)],[.06,.095,.095,.06],LEATHER,col,12)
def bench(k,p,col=(.45,.10,.08)): x,z=p; k.box((x,.20,z),(.20,.05,.62),LEATHER,col); [bar(k,(x+s*.07,0,z+t*.24),(x+s*.07,.20,z+t*.24),.028,ROCK,IRON) for s in(-1,1) for t in(-1,1)]; [bar(k,(x+s*.20,0,z-.24),(x+s*.20,.52,z-.24),.03,ROCK,IRON) for s in(-1,1)]; barbell(k,(x,.44,z-.22),.78,.11)
def arm(k,p,s=1.0,col=GOLD):    # a flexed arm for a sign
    x,y,z=p; k.tube([(x-.17*s,y,z),(x-.02*s,y+.02*s,z),(x+.13*s,y,z)],[.045*s,.075*s,.05*s],ROCK,col,8); k.tube([(x+.13*s,y,z),(x+.13*s,y+.17*s,z)],[.048*s,.034*s],ROCK,col,8); k.blob((x+.12*s,y+.22*s,z),(.055*s,.05*s,.045*s),ROCK,col,1,.05); k.blob((x-.01*s,y+.075*s,z),(.075*s,.05*s,.045*s),ROCK,col,1,.05)
def mirror(k,p,w=.2,h=.3,col=GOLD): x,y,z=p; k.blob((x,y,z),(w,h,.012),ROCK,col,2,0); k.blob((x,y,z+.008),(w*.84,h*.88,.012),RENDER,(.75,.86,.92),2,0)
def awning(k,p,w,cols,d=.34,n=8): x,y,z=p; [k.face([(x-w/2+w*i/n,y,z),(x-w/2+w*i/n,y-.14,z+d),(x-w/2+w*(i+1)/n,y-.14,z+d),(x-w/2+w*(i+1)/n,y,z)],CLOTH,cols[i%2]) for i in range(n)]; [k.face([(x-w/2+w*i/n,y-.14,z+d),(x-w/2+w*i/n,y-.21,z+d+.005),(x-w/2+w*(i+1)/n,y-.21,z+d+.005),(x-w/2+w*(i+1)/n,y-.14,z+d)],CLOTH,cols[i%2]) for i in range(n)]
def scissors(k,p,s=1.0,col=GOLD): x,y,z=p; [(k.beam((x-q*.05*s,y-.05*s,z),(x+q*.09*s,y+.26*s,z),.028*s,.014*s,ROCK,col,jit=0),k.tube([(x-q*.085*s+C(i*T/10)*.05*s,y-.095*s+Sn(i*T/10)*.05*s,z) for i in range(11)],[.013*s]*11,ROCK,col,5,False)) for q in(-1,1)]
def pots(k,ps): [ (k.tube([(x,0,z),(x,.15,z)],[.06,.085],TILE,(1,.9,.8),10), k.blob((x,.24,z),(.10,.12,.10),THATCH,(.40,.62,.30),2,.3,3), [k.blob((x+C(a)*.08,.29+.03*Sn(a*3),z+Sn(a)*.08),(.028,.028,.028),CLOTH,PINK,1,.2) for a in(0,1.3,2.5,3.7,5)]) for x,z in ps]
# ---- gym, 3 by 2
@model('gym',201)
def _(k):    # an open shed, a yard, and things that are heavy
    for x in(-1.25,-.05):
        for z in(-.78,.02): k.beam((x,0,z),(x,1.16 if z<0 else 1.0,z),.10,seg=2)
    k.beam((-1.36,1.16,-.78),(.06,1.16,-.78),.09); k.beam((-1.36,1.0,.02),(.06,1.0,.02),.09); k.m=Matrix.Translation((-.65,1.13,-.38))@Matrix.Rotation(.20,4,'X'); [k.box((-.70+i*.20,0,0),(.19,.05,1.16),BOARDS,(k.r.uniform(.6,.85),)*3,jit=.01) for i in range(8)]; k.m=Matrix()
    for i in range(6): k.box((-1.25+i*.24,.0,-.80),(.225,.92,.035),BOARDS,(.70,.62,.55),jit=.01)
    for i,(x,z,q) in enumerate(((-1.0,-.40,.17),(-.62,-.45,.13),(-.30,-.42,.10))): k.blob((x,q*.8,z),(q,q*.85,q),ROCK,(1,.97,.92),2,.25)
    k.beam((.55,.0,-.60),(.55,1.30,-.60),.08,seg=2); k.beam((1.25,0,-.60),(1.25,1.30,-.60),.08,seg=2); k.beam((.48,1.27,-.60),(1.32,1.27,-.60),.06)
    k.tube([(.86,1.27,-.60),(.86,.95,-.60)],[.012,.012],CLOTH,(.6,.5,.35),6); k.tube([(.86,.34,-.60),(.86,.40,-.60),(.86,.86,-.60),(.86,.96,-.60)],[.08,.13,.12,.04],CLOTH,(.72,.60,.42),12,jit=.03)
    k.tube([(.30,.12,.30),(1.05,.12,.30)],[.035,.035],BARK,(1,.9,.8),8); [k.tube([(x-.06,.16,.30),(x+.06,.16,.30)],[.16,.16],STONE,(.95,.93,.9),12) for x in(.36,.99)]
    logs(k,(-.80,0,.45),2,.60); bucket(k,(-.10,0,.40)); barrel(k,(1.28,0,.10),.8); k.beam((-.05,1.05,.02),(-.05,1.36,.02),.05); k.box((-.40,1.02,.09),(.62,.26,.03),BOARDS,(.80,.70,.55)); arm(k,(-.40,1.09,.125),.62,(.88,.66,.50))
@model('a1gym',202)
def _(k):    # boxing club
    gable(k,1.66,1.20,1.10,.50,BRICK,(1.0,.92,.88),SLATE,c=(-.55,-.22)); band(k,1.66,1.20,1.02,.05,c=(-.55,-.22)); door(k,(-.95,.0,.385),.32,.74,(.40,.09,.07)); pane(k,(-.45,.30,.385),.34,.46); pane(k,(.0,.30,.385),.24,.46); k.box((-.55,.90,.40),(1.16,.20,.04),RENDER,(.14,.16,.24)); arm(k,(-.55,.95,.43),.55); stack(k,(-1.1,-.3),1.2,2.0,.20)
    k.box((.92,0,-.22),(1.0,.10,1.10),BOARDS,(.8,.72,.6)); k.box((.92,.10,-.22),(.92,.015,1.02),CLOTH,(.80,.76,.66))
    for x in(.46,1.38):
        for z in(-.73,.29): bar(k,(x,.1,z),(x,.62,z),.05,ROCK,(.45,.08,.07) if x*z>0 else (.10,.16,.36))
    for y in(.28,.42,.56): [bar(k,(.46,y,z),(1.38,y,z),.016,CLOTH,W) for z in(-.73,.29)]; [bar(k,(x,y,-.73),(x,y,.29),.016,CLOTH,W) for x in(.46,1.38)]
    barbell(k,(.20,0,.72),.66,.12); barbell(k,(-.40,0,.75),.5,.09); lamp(k,(1.36,.72),.95)
@model('a2gym',203)
def _(k):    # iron and sweat, with a saw-tooth roof
    k.box((-.35,0,-.20),(2.10,1.25,1.26),BRICK,(.86,.74,.70),n=3); band(k,2.10,1.26,1.18,.08,(.80,.74,.62),c=(-.35,-.20))
    for i in range(3): x=-1.05+i*.70; k.face([(x-.35,1.25,.43),(x+.35,1.25,.43),(x+.35,1.66,.43)],BRICK,(.86,.74,.70)); k.face([(x-.35,1.25,-.83),(x+.35,1.66,-.83),(x+.35,1.25,-.83)],BRICK,(.86,.74,.70)); k.face([(x-.35,1.27,.47),(x+.35,1.68,.47),(x+.35,1.68,-.87),(x-.35,1.27,-.87)],SLATE,(.85,.87,.9)); k.face([(x+.35,1.25,.43),(x+.35,1.25,-.83),(x+.35,1.66,-.83),(x+.35,1.66,.43)],RENDER,GLASS,tag=WINDOW)
    door(k,(-.35,0,.435),.42,.80,(.12,.13,.15)); [pane(k,(x,.32,.43),.38,.60,bars=(2,3)) for x in(-1.0,.30)]; k.box((-.35,.98,.45),(1.30,.18,.04),RENDER,BLACK); arm(k,(-.35,1.02,.48),.5)
    bag(k,(.90,.10)); rack(k,(1.10,0,-.60)); barbell(k,(.95,0,.62),.78,.15); k.tube([(-1.12,1.2,-.5),(-1.12,2.2,-.5)],[.09,.07],METAL,(.5,.42,.38),10)
@model('a3gym',204)
def _(k):    # all glass, open round the clock
    k.box((0,0,-.12),(2.60,.06,1.50),PAVE,(.9,.9,.92)); k.box((0,.05,-.72),(2.50,1.55,.16),RENDER,(.22,.23,.26)); k.box((-1.20,.05,-.20),(.14,1.55,1.10),RENDER,(.22,.23,.26)); k.box((1.20,.05,-.20),(.14,1.55,1.10),RENDER,(.22,.23,.26)); k.box((0,1.55,-.18),(2.72,.12,1.36),RENDER,(.13,.14,.16)); k.box((0,.06,-.15),(2.3,.012,1.0),TARMAC,(.5,.5,.52))
    for i in range(6): bar(k,(-1.12+i*.448,.06,.36),(-1.12+i*.448,1.56,.36),.026,ROCK,IRON)
    bar(k,(-1.12,.98,.36),(1.12,.98,.36),.026,ROCK,IRON); k.box((0,1.02,-.62),(2.2,.42,.02),RENDER,(1.0,.94,.80),tag=WINDOW)
    bench(k,(-.78,-.10)); bench(k,(-.22,-.10)); rack(k,(-.50,.06,-.52)); [ (k.box((x,.06,-.12),(.26,.07,.62),RENDER,BLACK), bar(k,(x-.11,.1,-.38),(x-.11,.60,-.42),.028,ROCK,STEEL), bar(k,(x+.11,.1,-.38),(x+.11,.60,-.42),.028,ROCK,STEEL), k.box((x,.56,-.42),(.28,.14,.04),RENDER,(.3,.75,.95),tag=GLOW)) for x in(.36,.80)]
    k.box((0,1.62,.42),(1.50,.34,.07),RENDER,BLACK); arm(k,(-.46,1.72,.47),.75,(1.0,.42,.10)); barbell(k,(.26,1.67,.48),.70,.11,0,(1.0,.42,.10)); car(k,(1.05,.72),(.10,.24,.50),math.pi/2)
def shop(age,seed):
    def go(f):
        for n,him in(('beauty',0),('barber',1)): model(age+n,seed+him*50)(lambda k:f(k,him))
    return go
# ---- beauty studio and barber, 2 by 2: the same shops, his and hers
BLUE=(.16,.26,.46); RED=(.62,.12,.12)
def pole(k,x,z,y=.45): k.tube([(x,y,z),(x,y+.50,z)],[.045,.045],RENDER,W,10); [k.tube([(x+C(i*1.1+j*T/2)*.046,y+.02+i*.05,z+Sn(i*1.1+j*T/2)*.046) for i in range(10)],[.014]*10,RENDER,((.75,.10,.12),(.12,.22,.60))[j],4,False) for j in(0,1)]; [k.blob((x,h,z),(.05,.05,.05),ROCK,GOLD,1,0) for h in(y,y+.52)]
@shop('',211)
def _(k,him):    # a cottage, a tub, and a mirror somebody found
    frame_house(k,1.50,1.10,1.02,.74,tint=(.86,.92,1.0) if him else (1.0,.80,.80),th=(1.05,.98,.88)); (pole(k,-.70,.66) if him else pots(k,((-.78,.74),(.80,.70))))
    k.tube([(.42,0,.80),(.42,.03,.80),(.42,.26,.80)],[.20,.22,.25],BOARDS,(.9,.75,.6),14); k.tube([(.42,.262,.80),(.42,.268,.80)],[.225,.225],MUD,(.55,.70,.76),14); [k.blob((.42+C(a)*.13*q,.29,.80+Sn(a)*.13*q),(.05,.04,.05),CLOTH,(1,1,1),1,.1) for a,q in((0,1),(1.2,.6),(2.4,1),(3.7,.8),(5,1))]
    bar(k,(.12,1.02,.56),(.12,1.02,.94),.035,TIMBER,(1,1,1)); k.box((.12,.70,.86),(.035,.30,.28),BOARDS,BLUE if him else PINK); mirror(k,(.36,.62,.585),.085,.13)
@shop('a1',212)
def _(k,him):    # ladies' and gentlemen's hairdresser
    gable(k,1.62,1.14,1.36,.50,PALE,(.84,.90,1.0) if him else (1.0,.84,.86),SLATE,c=(0,-.08)); band(k,1.62,1.14,.86,.05,c=(0,-.08)); door(k,(.48,.0,.50),.30,.74,BLUE if him else PINK); k.box((-.26,.12,.50),(.86,.62,.05),RENDER,BLUE if him else (.50,.20,.30)); k.box((-.26,.20,.52),(.74,.48,.05),RENDER,(.95,.78,.60),tag=WINDOW); [k.blob((-.46+i*.20,.32,.565),(.055,.075,.03),CLOTH,c,2,.2) for i,c in enumerate(((.75,.45,.15),(.12,.09,.07),(.88,.80,.55)))]
    awning(k,(-.10,.96,.51),1.36,(RED if him else PINK,W)); [pane(k,(x,.96,.50),.22,.26) for x in(-.48,0,.48)]; stack(k,(-.62,-.1),1.45,2.1,.2); pots(k,((.84,.72),)); scissors(k,(.80,1.02,.54),.8); 
    if him: pole(k,-.86,.62)
@shop('a2',213)
def _(k,him):    # beauty parlour, with steam
    gable(k,1.62,1.14,1.60,.44,BRICK,(1.02,.92,.90),SLATE,c=(0,-.10)); k.box((0,.0,.49),(1.50,.92,.05),RENDER,((.14,.18,.24) if him else (.16,.34,.34))); k.box((-.24,.16,.51),(.86,.56,.05),RENDER,(1.0,.84,.62),tag=WINDOW); door(k,(.50,0,.52),.30,.74,(RED if him else (.60,.18,.32))); k.box((0,.88,.52),(1.54,.18,.08),RENDER,(RED if him else (.60,.18,.32))); scissors(k,(-.02,.96,.575),.5)
    [pane(k,(x,1.12,.48),.24,.38) for x in(-.48,0,.48)]; mirror(k,(-.44,.44,.55),.12,.18); mirror(k,(-.08,.44,.55),.12,.18); k.tube([(.62,1.6,-.2),(.62,2.35,-.2)],[.075,.065],METAL,(.75,.55,.40),10); lamp(k,(-.86,.80),1.0); (pole(k,.86,.62) if him else pots(k,((.86,.76),)))
@shop('a3',214)
def _(k,him):    # white, pink and lit
    k.box((0,0,0),(1.72,.05,1.70),PAVE,(1,.96,.97)); flat(k,1.60,1.20,1.10,RENDER,(.80,.84,.88) if him else (1,.96,.96),c=(0,-.20),y=.05); k.box((-.18,.14,.36),(1.02,.86,.02),RENDER,(1.0,.88,.80),tag=WINDOW); [bar(k,(x,.12,.38),(x,1.02,.38),.022,ROCK,GOLD) for x in(-.70,-.18,.34)]; bar(k,(-.70,1.02,.38),(.34,1.02,.38),.022,ROCK,GOLD); door(k,(.57,.05,.36),.32,.80,((.20,.24,.30) if him else (.92,.55,.66)),light=False)
    [mirror(k,(x,.58,.39),.13,.20) for x in(-.46,.08)]; k.box((0,1.06,.40),(1.62,.22,.10),RENDER,(.12,.14,.18) if him else PINK); scissors(k,(-.56,1.16,.47),.55,(1,1,1)); [k.blob((.0+i*.14,1.17,.455),(.04,.04,.02),RENDER,(1,.9,.8),1,0,tag=GLOW) if False else k.box((.0+i*.14,1.14,.455),(.07,.07,.02),RENDER,(1.0,.92,.80),tag=GLOW) for i in range(5)]
    (pole(k,.86,.46,.40) if him else pots(k,((-.70,.68),(.24,.68)))); sun(k,(-.2,1.36,-.25),.7,.4)
# ---- fishing hut, 2 by 2: rods, a rack of fish drying, an upturned boat
def fish(k,p,s=1.0,col=(.62,.68,.72)): x,y,z=p; k.blob((x,y,z),(.028*s,.10*s,.016*s),ROCK,col,1,.05); k.face([(x-.03*s,y-.15*s,z),(x+.03*s,y-.15*s,z),(x,y-.08*s,z)],ROCK,col); k.face([(x+.03*s,y-.15*s,z),(x-.03*s,y-.15*s,z),(x,y-.08*s,z)],ROCK,col)
def drying(k,x0,x1,z,h=.72): [k.beam((x,0,z+s*.12),(x,h,z),.035) for x in(x0,x1) for s in(-1,1)]; k.beam((x0-.05,h,z),(x1+.05,h,z),.03); n=round((x1-x0)/.10); [fish(k,(x0+.05+i*(x1-x0-.1)/(n-1),h-.14,z),k.r.uniform(.85,1.1)) for i in range(n)]
def boat(k,x,z,ang,col): k.m=Matrix.Translation((x,0,z))@Matrix.Rotation(ang,4,'Y'); k.grid(lambda u,v:((u-.5)*1.05,.26*math.sin(v*math.pi)*(1-(2*u-1)**4)**.5+.01,-math.cos(v*math.pi)*.20*max(.0,1-(2*u-1)**2)**.6),12,8,BOARDS,col); k.beam((-.50,.03,0),(.50,.03,0),.03); k.m=Matrix()
def rods(k,x,z): [k.beam((x+i*.07,0,z),(x+i*.07-.06,1.30+.08*i,z-.16),.014) for i in range(3)]
@model('fishing',231)
def _(k): gable(k,1.24,.92,.86,.44,BOARDS,(.72,.66,.60),BOARDS,(.60,.56,.52),c=(-.20,-.34)); k.box((-.20,.0,.13),(.34,.70,.03),BOARDS,(.48,.40,.33)); drying(k,-.10,.80,.52); boat(k,-.55,.62,.2,(.55,.62,.62)); rods(k,.52,.20); barrel(k,(.72,0,-.30),.8); bucket(k,(.10,0,.80))
@model('a1fishing',232)
def _(k): gable(k,1.30,.94,.92,.46,BRICK,(1,.95,.92),SLATE,c=(-.18,-.34)); door(k,(-.45,0,.145),.28,.66,BLUE); pane(k,(.10,.30,.135),.24,.30); drying(k,-.10,.80,.52); boat(k,-.55,.62,.2,(.35,.50,.70)); rods(k,.56,.20); barrel(k,(.74,0,-.30),.8)
@model('a2fishing',233)
def _(k): k.box((-.16,0,-.36),(1.40,1.10,.92),METAL,(.66,.72,.74),n=3); [k.face([(-.88,1.10+q,-.36+s*.50),(.56,1.10+q,-.36+s*.50),(.56,1.42+q,-.36),(-.88,1.42+q,-.36)][::s],METAL,(.55,.36,.30)) for s in(-1,1) for q in(0,)]; door(k,(-.45,0,.115),.34,.74,(.20,.30,.34)); pane(k,(.14,.34,.105),.34,.34,bars=(2,1)); drying(k,-.10,.80,.52); boat(k,-.55,.62,.2,(.62,.20,.16)); k.tube([(.36,1.2,-.5),(.36,1.9,-.5)],[.06,.05],METAL,(.5,.42,.38),9); [k.box((.76,i*.14,-.10),(.26,.13,.26),BOARDS,(.8,.72,.6)) for i in range(3)]
@model('a3fishing',234)
def _(k): flat(k,1.44,1.04,.94,RENDER,(.92,.97,1.0),c=(-.14,-.36)); k.box((-.02,.16,.12),(.80,.56,.02),RENDER,(.85,.95,1.0),tag=WINDOW); door(k,(-.62,0,.125),.28,.74,BLUE,light=False); k.box((-.10,.84,.14),(1.40,.18,.06),RENDER,(.10,.34,.60)); keep=k.m.copy(); k.m=Matrix.Translation((-.10,.93,.18))@Matrix.Rotation(math.pi/2,4,'Z'); fish(k,(0,0,0),1.1,(1,1,1)); k.m=keep; drying(k,.05,.80,.52); boat(k,-.55,.62,.2,(.95,.95,.96)); rods(k,.68,.20); sun(k,(-.2,1.2,-.4),.6,.4)
# ---- what comes for you. Front is +z
def wh(k,x,z,r,col=(.55,.50,.46),sp=10,t=.02,layer=TIMBER):
    k.tube([(x,r+C(i*T/20)*r,z+Sn(i*T/20)*r) for i in range(21)],[t]*21,layer,col,5,False); [k.beam((x,r,z),(x,r+C(i*T/sp)*r,z+Sn(i*T/sp)*r),t*.9,None,layer,col,jit=0) for i in range(sp)]; k.tube([(x-.035,r,z),(x+.035,r,z)],[.035,.035],layer,col,8)
def tyre(k,x,z,r=.17): s=1 if x>0 else -1; k.tube([(x-s*.05,r,z),(x+s*.04,r,z)],[r,r],ROCK,(.10,.10,.11),18); k.tube([(x+s*.04,r,z),(x+s*.046,r,z)],[r*.62,r*.55],ROCK,(.80,.82,.86),14)
def coffin(k,p,L=1.0,col=(.45,.28,.16)):
    x,y,z=p; pr=[(-.5,.10),(-.5,-.10),(.22,-.165),(.5,-.09),(.5,.09),(.22,.165)]; a=[(x+q[1],y,z+q[0]*L) for q in pr]; b=[(x+q[1]*.96,y+.17,z+q[0]*L*.99) for q in pr]; k.face(b,BOARDS,col); k.face([(X,Y+.012,Z) for X,Y,Z in b],BOARDS,tuple(c*1.15 for c in col)); [k.face([a[i],a[(i+1)%6],b[(i+1)%6],b[i]],BOARDS,col) for i in range(6)]; [k.face([b[i],b[(i+1)%6],a[(i+1)%6],a[i]],BOARDS,col) for i in range(6)]
    [bar(k,(x+s*.165,y+.09,z+q),(x+s*.165,y+.09,z+q+.12),.018,ROCK,GOLD) for s in(-1,1) for q in(-.25,.06)]; cross(k,(x,y+.19,z+.05),.01); k.box((x,y+.183,z+.02),(.03,.008,.36),ROCK,GOLD); k.box((x,y+.183,z+.10),(.14,.008,.03),ROCK,GOLD)
def shafts(k,col,z0=.72,z1=1.66): [bar(k,(s*.20,.36,z0),(s*.21,.50,z1),.032,TIMBER,col) for s in(-1,1)]; bar(k,(-.24,.36,z0),(.24,.36,z0),.035,TIMBER,col)
def seat(k,z,y,w=.56,col=(.75,.66,.55),layer=BOARDS): k.box((0,y,z),(w,.05,.24),layer,col); k.box((0,y+.05,z-.13),(w,.20,.04),layer,col); k.box((0,.33,z+.30),(w,.035,.26),layer,col)
@model('hearse',221)
def _(k):    # a farm cart, mostly clean
    [wh(k,s*.36,z,r,sp=8,t=.024) for s in(-1,1) for z,r in((-.55,.28),(.42,.22))]; [k.beam((-.36,r,z),(.36,r,z),.04) for z,r in((-.55,.28),(.42,.22))]; [k.beam((s*.20,.30,-.95),(s*.20,.30,.80),.05,seg=2) for s in(-1,1)]
    for i in range(6): q=k.r.uniform(.62,.86); k.box((-.25+i*.10,.33,-.28),(.095,.03,1.36),BOARDS,(q,q*.93,q*.86),n=2,jit=.005)
    for s in(-1,1): [k.beam((s*.31,.33,z),(s*.35,.62,z),.035) for z in(-.92,-.48,-.04,.38)]; [k.beam((s*.33,y,-.95),(s*.33,y,.40),.045,.02,BOARDS,(.72,.64,.55)) for y in(.44,.57)]
    seat(k,.52,.56); shafts(k,(.8,.7,.6))
@model('a1hearse',222)
def _(k):    # black, glass-sided, four carved posts and a rail
    [wh(k,s*.38,z,r,BLACK,12,.018,ROCK) for s in(-1,1) for z,r in((-.60,.30),(.46,.23))]; [bar(k,(-.38,r,z),(.38,r,z),.035,ROCK,IRON) for z,r in((-.60,.30),(.46,.23))]; k.box((0,.32,-.28),(.62,.13,1.36),RENDER,BLACK,n=2); band(k,.62,1.36,.43,.025,GOLD,ROCK,(0,-.28),.012)
    [k.tube([(s*.27,.45,z),(s*.27,.55,z),(s*.27,.80,z),(s*.27,1.02,z)],[.035,.022,.028,.035],ROCK,BLACK,8) for s in(-1,1) for z in(-.92,-.28,.36)]; k.box((0,1.02,-.28),(.70,.06,1.44),RENDER,BLACK); k.box((0,1.08,-.28),(.54,.06,1.20),RENDER,BLACK,taper=.8); band(k,.70,1.44,1.04,.018,GOLD,ROCK,(0,-.28),.008)
    [k.tube([(s*.30,1.08,z),(s*.30,1.14,z),(s*.30,1.24,z),(s*.30,1.32,z)],[.02,.035,.05,.008],CLOTH,BLACK,7) for s in(-1,1) for z in(-.92,.36)]; seat(k,.56,.58,.50,(.12,.12,.13),LEATHER); shafts(k,BLACK); [k.box((s*.36,.66,.42),(.06,.11,.06),RENDER,(1,.82,.45),tag=GLOW) for s in(-1,1)]
@model('a2hearse',223)
def _(k):    # an early motor, all brass and coughing
    [(tyre(k,s*.34,z,.185),k.box((s*.35,.27,z),(.15,.05,.50),RENDER,BLACK,taper=.8)) for s in(-1,1) for z in(-.62,.66)]; k.box((0,.20,-.0),(.56,.09,1.90),RENDER,BLACK); k.box((0,.28,-.42),(.62,.14,1.10),RENDER,BLACK,n=2); band(k,.62,1.10,.40,.02,GOLD,ROCK,(0,-.42),.01)
    k.box((0,.28,.70),(.36,.32,.46),RENDER,BLACK,n=2,taper=.94); k.box((0,.27,.935),(.34,.34,.03),ROCK,GOLD); k.box((0,.31,.945),(.26,.26,.03),ROCK,(.16,.16,.17)); [k.tube([(s*.25,.46,.86),(s*.25,.46,.95)],[.04,.075],ROCK,GOLD,12) for s in(-1,1)]; [k.tube([(s*.25,.46,.952),(s*.25,.46,.957)],[.062,.062],RENDER,(1,.93,.7),12,tag=GLOW) for s in(-1,1)]
    [bar(k,(s*.28,.40,z),(s*.28,.98,z),.04,RENDER,BLACK) for s in(-1,1) for z in(-.94,-.42,.10)]; [bar(k,(s*.28,.55,.46),(s*.28,.98,.40),.028,ROCK,GOLD) for s in(-1,1)]; bar(k,(-.28,.98,.40),(.28,.98,.40),.028,ROCK,GOLD); k.box((0,.97,-.26),(.68,.05,1.42),RENDER,BLACK); k.box((0,1.02,-.26),(.56,.04,1.28),RENDER,BLACK,taper=.85); k.box((0,.40,.14),(.54,.08,.20),LEATHER,(.30,.08,.07)); k.box((0,.46,.06),(.54,.24,.05),LEATHER,(.30,.08,.07)); bar(k,(-.12,.44,.44),(-.12,.64,.32),.018,ROCK,IRON)
@model('a3hearse',224)
def _(k):    # long, black, very clean
    [tyre(k,s*.33,z,.165) for s in(-1,1) for z in(-.66,.66)]; k.box((0,.12,0),(.70,.26,2.10),RENDER,BLACK,n=3,taper=.95); k.box((0,.24,0),(.705,.018,2.0),ROCK,STEEL); k.box((0,.38,.80),(.62,.04,.48),RENDER,BLACK,taper=.9)
    g=(.16,.20,.24); [k.face([(s*.32,.38,.56),(s*.26,.68,.28),(s*.26,.68,.02),(s*.32,.38,.02)][::-s],RENDER,g) for s in(-1,1)]; k.face([(-.31,.38,.57),(.31,.38,.57),(.25,.68,.28),(-.25,.68,.28)],RENDER,g); k.face([(-.30,.38,.02),(-.25,.68,.02),(.25,.68,.02),(.30,.38,.02)],RENDER,g)
    k.box((0,.67,-.36),(.56,.045,1.32),RENDER,BLACK,taper=.92); [bar(k,(s*.31,.38,z),(s*.27,.68,z),.032,RENDER,BLACK) for s in(-1,1) for z in(.02,-.48,-1.0)]; [k.box((s*.22,.27,1.045),(.14,.055,.02),RENDER,(1,.97,.86),tag=GLOW) for s in(-1,1)]; [k.box((s*.25,.28,-1.045),(.12,.06,.02),RENDER,(.85,.08,.06)) for s in(-1,1)]; k.box((0,.25,1.045),(.26,.09,.02),ROCK,STEEL); [k.box((s*.1,.385,-.50),(.05,.012,1.0),ROCK,STEEL) for s in(-1,1)]
for n,c in(('coffin1',(.50,.32,.18)),('coffin2',(.36,.20,.12)),('coffin3',(.62,.46,.30))): k=Kit(9); coffin(k,(0,0,0),1.0,c); O.append(k.finish(n))
# ---- things to hold up: a barbell for each age, and a rod with its line and float. The hands are at the origin
for a in range(4):
    k=Kit(60+a); bar(k,(-.42,0,0),(.42,0,0),.026,TIMBER if a==0 else ROCK,(.9,.8,.7) if a==0 else STEEL)
    for x in(-1,1):
        if a==0: k.blob((x*.40,0,0),(.10,.12,.12),STONE,(.95,.93,.9),2,.15)
        elif a==1: k.blob((x*.42,0,0),(.10,.10,.10),ROCK,(.14,.14,.15),2,0)
        else: [k.tube([(x*(d-.018),0,0),(x*(d+.018),0,0)],[q,q],ROCK,c,16) for d,q,c in((.34,.15,(.12,.12,.13)),(.385,.12,(.12,.12,.13) if a==2 else (1.0,.42,.10)))]
    O.append(k.finish('weight%d'%a))
k=Kit(70); k.tube([(0,-.05,-.12),(0,.25,.35),(0,.52,.80),(0,.66,1.12)],[.016,.013,.009,.005],TIMBER,(1.1,.95,.8),6); k.tube([(0,.66,1.12),(0,.1,1.20),(0,-.60,1.22)],[.003,.003,.003],CLOTH,(.9,.9,.9),4); k.blob((0,-.60,1.22),(.03,.035,.03),ROCK,(.85,.12,.08),1,0); O.append(k.finish('rod'))
export(O,'assets/mesh/town.glb'); print(sum(len(o.data.polygons) for o in O))
