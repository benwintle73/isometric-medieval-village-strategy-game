"""The Folly: a base, and one storey for each age, to be piled up in whatever order they happen. python tools/art/folly.py"""
import os
D_=os.path.dirname(os.path.abspath(__file__)); src=lambda f:open(os.path.join(D_,f)).read().replace('__file__',repr(os.path.join(D_,f)))
exec(src('buildings.py').split('\nfresh()')[0]); exec(src('ages.py').split('\nfresh()')[0]); O=[]; fresh()
GOLD=(.95,.70,.28); SAND=(1.10,.88,.60); H=1.2
four=lambda k,f:([(setattr(k,'m',Matrix.Translation((0,Y[0],0))@Matrix.Rotation(i*math.pi/2,4,'Y')),f(i)) for i in range(4)],setattr(k,'m',Matrix()))
Y=[0]
def base(k):
    k.box((0,0,0),(2.86,.16,2.86),STONE,(.86,.86,.84),4); k.box((0,.16,0),(2.60,.16,2.60),STONE,(1,.98,.94),4); k.box((0,.32,0),(2.34,.14,2.34),STONE,(.92,.90,.86),4)
    [k.box((0,j*.155,1.43+.12-j*.10),(.80,.16,.24),STONE,(1.05,1.03,1)) for j in range(2)]; k.box((0,.34,1.18),(.62,.10,.03),METAL,(.85,.60,.28))
    [(k.box((a*1.26,.16,b*1.26),(.20,.34,.20),STONE,(1,.97,.92)),k.blob((a*1.26,.58,b*1.26),(.12,.12,.12),STONE,(1.02,1,.95),2,.02)) for a in(-1,1) for b in(-1,1)]
def cave(k):      # stones on end, with stones on top
    k.box((0,0,0),(1.30,1.0,1.30),ROCK,(.60,.57,.54),4,.07)
    def side(i):
        for x in(-.92,0,.92):
            if x>.5: continue
            w=k.r.uniform(.34,.44); k.box((x+k.r.uniform(-.04,.04),0,.86),(w,.96+k.r.uniform(-.03,.03),.32),ROCK,(k.r.uniform(.86,1.04),)*3,3,.035,taper=.86)
        k.box((-.46,.93,.86),(1.16,.24,.42),ROCK,(.98,.96,.92),4,.035); k.box((.62,.95,.86),(.98,.22,.40),ROCK,(.90,.88,.86),4,.035); k.blob((k.r.uniform(-.5,.5),.10,1.10),(.16,.12,.13),ROCK,(.9,.9,.88),2,.2)
        [k.box((.44+j*.12,.42+.06*(j%2),.655),(.06,.13,.02),RENDER,(.62,.22,.12)) for j in range(3)]
    four(k,side); k.box((0,1.0,0),(1.9,.2,1.9),ROCK,(.80,.77,.73),4,.03)
def nile(k):      # sloping walls, painted people, lotus columns
    k.box((0,0,0),(1.94,1.02,1.94),MUD,SAND,4,.008,taper=.90); k.box((0,1.0,0),(2.06,.08,2.06),MUD,(1.15,.95,.68)); k.box((0,1.06,0),(1.92,.14,1.92),MUD,SAND,2)
    def side(i):
        for x in(-.72,-.30,.30,.72): k.tube([(x,0,.99),(x,.10,.99),(x*.98,.74,.97),(x*.98,.88,.97),(x*.98,1.0,.97)],[.11,.085,.075,.13,.10],MUD,(1.18,.98,.70),12); k.tube([(x*.98,.70,.97),(x*.98,.77,.97)],[.084,.092],RENDER,((.16,.42,.52),(.70,.24,.14))[i%2],12,False)
        k.box((0,0,.955),(.32,.66,.06),MUD,(.16,.11,.08)); [k.box((-.87+j*.145,1.01,1.035),(.075,.06,.01),RENDER,((.16,.42,.52),(.72,.26,.14),(.92,.70,.28))[j%3]) for j in range(13)]
        for x in(-.51,.51): y=.30; k.box((x,y,.945),(.07,.20,.02),RENDER,(.92,.88,.80)); k.blob((x,y+.26,.95),(.045,.05,.02),RENDER,(.42,.22,.12),2,0); k.box((x,y-.14,.95),(.05,.14,.02),RENDER,(.42,.22,.12)); k.beam((x,y+.18,.95),(x+.14,y+.26,.94),.025,layer=RENDER,tint=(.42,.22,.12))
    four(k,side)
def thatch(k):      # timber frame, leaning out, and a skirt of straw
    k.box((0,0,0),(1.72,.42,1.72),STONE,(.95,.93,.88),3); k.box((0,.42,0),(1.86,.68,1.86),PLASTER,(1,.97,.88),3)
    def side(i):
        z=.945; [k.beam((x,.42,z),(x,1.10,z),.085) for x in(-.90,-.40,.40,.90)]; [k.beam((-.95,y,z),(.95,y,z),.09,seg=3) for y in(.44,1.08)]; k.beam((-.88,.46,z),(-.44,1.04,z),.06); k.beam((.88,.46,z),(.44,1.04,z),.06)
        window(k,(0,.62,z)); 
        k.box((-.46,.40,.99),(.10,.07,.26),TIMBER); k.box((.46,.40,.99),(.10,.07,.26),TIMBER)
        if i%2==0: k.box((0,0,.875),(.34,.40,.05),BOARDS,(.55,.42,.32))
        k.grid(lambda u,v:((u-.5)*(2.36-.5*v),1.02+.20*v+.012*Sn(u*40),1.18-.25*v),16,3,THATCH,(1,.92,.72),lambda u,v:(u*2.3,v*.4)); k.face([(-1.18,1.02,1.18),(1.18,1.02,1.18),(.93,1.0,.93),(-.93,1.0,.93)][::-1],THATCH,(.6,.5,.38))
    four(k,side); k.box((0,1.10,0),(1.84,.10,1.84),BOARDS,(.7,.58,.45))
def brick(k):      # sash windows, white columns, a balustrade
    trim=(.95,.93,.86); k.box((0,0,0),(1.80,1.04,1.80),BRICK,(1.05,1,.98),3); band(k,1.80,1.80,0,.12,(.90,.88,.84),STONE,out=.05); band(k,1.80,1.80,.98,.10,trim,out=.12)
    def side(i):
        for x in(-.88,-.34,.34,.88): k.tube([(x,.12,.98),(x,.16,.98),(x,.88,.98),(x,.98,.98)],[.085,.065,.058,.085],RENDER,trim,12)
        [pane(k,(x,.28,.905),.26,.50) for x in(-.61,.61)]
        if i%2==0: door(k,(0,.12,.91),.30,.60,(.10,.20,.30),step=False)
        else: pane(k,(0,.28,.905),.30,.50)
        [k.tube([(-.93+j*.133,1.08,.93),(-.93+j*.133,1.13,.93),(-.93+j*.133,1.19,.93)],[.025,.042,.022],RENDER,trim,7) for j in range(15)]; bar(k,(-1.0,1.21,.93),(1.0,1.21,.93),.07,RENDER,trim)
    four(k,side)
def steam(k):      # a clock on each side that says something different, pipes and wheels
    k.box((0,0,0),(1.74,1.10,1.74),BRICK,(.72,.64,.62),3); band(k,1.74,1.74,0,.10,IRON,METAL,out=.06); band(k,1.74,1.74,1.08,.12,IRON,METAL,out=.10)
    def ring(k,x,y,z,r,w,t,n=20): k.tube([(x+C(T*j/n)*r,y+Sn(T*j/n)*r,z) for j in range(n+1)],[w]*(n+1),METAL,t,7,False)
    def side(i):
        z=.885; [bar(k,(x,.08,z+.02),(x,1.10,z+.02),.11,METAL,IRON) for x in(-.85,.85)]
        k.tube([(0,.62,z-.03),(0,.62,z+.05)],[.37,.37],RENDER,(1,.96,.84),24); k.grid(lambda u,v:(C(u*T)*.36*v,.62+Sn(u*T)*.36*v,z+.055),24,1,RENDER,(1.1,1.04,.88),tag=WINDOW); ring(k,0,.62,z+.06,.38,.035,(.80,.56,.24))
        [bar(k,(Sn(T*j/12)*.28,.62+C(T*j/12)*.28,z+.065),(Sn(T*j/12)*.33,.62+C(T*j/12)*.33,z+.065),.02,RENDER,DARK) for j in range(12)]
        a=(.6,2.3,4.0,5.4)[i]; b=(4.1,1.0,2.6,.3)[i]; bar(k,(0,.62,z+.075),(Sn(a)*.17,.62+C(a)*.17,z+.075),.035,RENDER,DARK); bar(k,(0,.62,z+.08),(Sn(b)*.28,.62+C(b)*.28,z+.08),.022,RENDER,DARK)
        k.tube([(-.62,.10,z+.07),(-.62,.80,z+.07),(-.62,1.02,z+.02)],[.055]*3,METAL,(.80,.50,.30),9); [k.tube([(-.62,y,z+.07),(-.62,y+.05,z+.07)],[.075]*2,METAL,(.60,.38,.22),9) for y in(.22,.66)]
        ring(k,.60,.28,z+.05,.14,.028,(.70,.46,.22),14); [bar(k,(.60-C(q)*.13,.28-Sn(q)*.13,z+.05),(.60+C(q)*.13,.28+Sn(q)*.13,z+.05),.022,METAL,(.62,.40,.20)) for q in(0,1.05,2.1)]
    four(k,side); [stack(k,(a*.66,-.66),1.1,1.34,.16,BRICK,(.7,.62,.6),1) for a in(-1,1)]
def glass(k):      # all windows, a balcony, and nowhere to put a wardrobe
    k.box((0,0,0),(1.66,1.10,1.66),RENDER,(.42,.44,.47),2)
    def side(i):
        for y in(.06,.60):
            for j in range(5): k.box((-.68+j*.34,y,.835),(.31,.46,.03),RENDER,GLASS if (i*3+j*2+int(y*10))%4 else (.30,.36,.40),tag=WINDOW)
        [bar(k,(-.86+j*.344,.02,.86),(-.86+j*.344,1.10,.86),.03,RENDER,(.88,.90,.92)) for j in range(6)]
        k.box((0,.535,1.0),(1.96,.05,.34),RENDER,(.94,.95,.96)); [k.box((-.72+j*.48,.585,1.15),(.46,.19,.015),RENDER,(.55,.68,.72)) for j in range(4)]; bar(k,(-.97,.79,1.15),(.97,.79,1.15),.025,METAL,(.80,.82,.85))
        [bush(k,(x,.98),.001) for x in()]; k.blob(((-.6,.55,.1,-.2)[i],.66,1.02),(.10,.11,.09),THATCH,(.40,.60,.30),2,.3)
    four(k,side); k.box((0,1.10,0),(2.02,.10,2.02),RENDER,(.96,.97,.98)); four(k,lambda i:k.box((0,1.12,1.012),(1.94,.045,.02),RENDER,((.2,.9,1.0),(1.0,.35,.75))[i%2],tag=GLOW))
T_=[('follyc',cave),('follye',nile),('follyt',thatch),('follyb',brick),('follys',steam),('follyg',glass)]
model('follybase',600)(base); [model(n,601+i)(f) for i,(n,f) in enumerate(T_)]
@model('folly',610)      # for the picture on the button and where it will go
def _(k):
    base(k); keep=globals()['four']
    def lift(f,y,s):
        n=len(k.bm.verts); f(k); k.bm.verts.ensure_lookup_table()
        for v in k.bm.verts[n:]: v.co=V((v.co.x*s,v.co.y*s+y,v.co.z*s))
    y=.46
    for f,s in((nile,1.0),(thatch,.90),(brick,.80),(steam,.70)): lift(f,y,s); y+=H*s
    k.blob((0,y+.16,0),(.20,.24,.20),METAL,GOLD,2,0)
export(O,'assets/mesh/folly.glb'); print(sum(len(o.data.polygons) for o in O))
