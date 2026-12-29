"""Three fire engines, and a bucket. python tools/art/engine.py"""
import os
D0=os.path.dirname(os.path.abspath(__file__)); exec(open(os.path.join(D0,'town.py')).read().split("@model('hearse',221)")[0]); O.clear()
RED=(.62,.06,.04); CREAM=(.90,.84,.70); WOOD=(.62,.42,.26); BRASS=(.93,.70,.28)
def lad(k,x,y,z0,z1,w=.17,col=(.80,.66,.46),n=8):
    [bar(k,(x+s*w/2,y,z0),(x+s*w/2,y,z1),.03,TIMBER,col) for s in(-1,1)]; [bar(k,(x-w/2,y,z0+(z1-z0)*(i+.5)/n),(x+w/2,y,z0+(z1-z0)*(i+.5)/n),.022,TIMBER,col) for i in range(n)]
def coil(k,p,r=.10,col=(.70,.60,.44)): x,y,z=p; [k.tube([(x,y+r*C(i*T/14),z+r*Sn(i*T/14)) for i in range(15)],[.022]*15,CLOTH,col,6,False)]; [k.tube([(x+.045,y+r*.8*C(i*T/14),z+r*.8*Sn(i*T/14)) for i in range(15)],[.022]*15,CLOTH,col,6,False)]
@model('a1engine',801)
def _(k):    # a red tub on wheels with a long handle to pump up and down
    [wh(k,s*.36,z,r,(.75,.22,.12),10,.022,TIMBER) for s in(-1,1) for z,r in((-.58,.28),(.44,.22))]; [bar(k,(-.36,r,z),(.36,r,z),.035,ROCK,IRON) for z,r in((-.58,.28),(.44,.22))]
    k.box((0,.32,-.16),(.56,.26,1.22),BOARDS,RED,n=2); band(k,.56,1.22,.56,.03,BRASS,ROCK,(0,-.16),.015); band(k,.56,1.22,.33,.025,BRASS,ROCK,(0,-.16),.01)
    k.tube([(0,.56,-.20),(0,.78,-.20),(0,.92,-.20),(0,1.02,-.20)],[.15,.15,.12,.03],ROCK,BRASS,14); k.tube([(0,.90,-.20),(0,1.02,.06),(0,1.00,.34)],[.035,.03,.022],ROCK,BRASS,8)
    bar(k,(0,.80,-.86),(0,.80,.46),.045,TIMBER,WOOD); [bar(k,(-.42,.80,z),(.42,.80,z),.04,TIMBER,WOOD) for z in(-.86,.46)]; [bar(k,(s*.12,.56,-.20),(s*.12,.84,-.20),.03,ROCK,IRON) for s in(-1,1)]
    k.box((0,.575,-.16),(.52,.02,1.18),BOARDS,(.20,.12,.08)); coil(k,(.30,.50,-.40)); coil(k,(-.34,.50,-.40)); shafts(k,(.75,.22,.12)); [k.tube([(s*.22,.58,-.66),(s*.22,.70,-.66)],[.06,.08],CLOTH,(.40,.26,.16),10) for s in(-1,1)]
@model('a2engine',802)
def _(k):    # brass boiler, smoke, and a motor that coughs
    [(tyre(k,s*.35,z,.20)) for s in(-1,1) for z in(-.62,.66)]; k.box((0,.20,0),(.58,.12,1.96),RENDER,RED); k.box((0,.325,0),(.54,.012,1.92),BOARDS,(.24,.16,.10)); band(k,.58,1.96,.29,.02,BRASS,ROCK,(0,0),.008)
    k.tube([(0,.32,-.58),(0,.40,-.58),(0,.86,-.58),(0,.96,-.58)],[.25,.24,.24,.16],ROCK,BRASS,18); [k.tube([(0,y,-.58),(0,y+.035,-.58)],[.255,.255],ROCK,(.30,.20,.12),18) for y in(.46,.64,.82)]; k.tube([(0,.94,-.58),(0,1.18,-.58),(0,1.24,-.58)],[.075,.07,.10],ROCK,IRON,12)
    k.box((0,.32,-.06),(.40,.22,.38),RENDER,RED); k.tube([(.12,.54,-.06),(.12,.70,-.06)],[.05,.05],ROCK,BRASS,10); k.tube([(-.12,.54,-.06),(-.12,.66,-.06),(-.12,.72,.10)],[.045,.04,.03],ROCK,BRASS,10)
    k.box((0,.32,.72),(.38,.30,.44),RENDER,RED,n=2,taper=.94); k.box((0,.31,.95),(.35,.32,.03),ROCK,BRASS); [k.tube([(s*.25,.48,.90),(s*.25,.48,.99)],[.04,.08],ROCK,BRASS,12) for s in(-1,1)]; [k.tube([(s*.25,.48,.992),(s*.25,.48,.997)],[.066,.066],RENDER,(1,.93,.7),12,tag=GLOW) for s in(-1,1)]
    k.box((0,.40,.30),(.54,.08,.22),LEATHER,(.20,.08,.06)); k.box((0,.46,.20),(.54,.20,.05),LEATHER,(.20,.08,.06)); [lad(k,s*.34,.62,-.90,.40,.13) for s in(-1,1)]; [bar(k,(s*.34,.30,z),(s*.34,.62,z),.025,ROCK,BRASS) for s in(-1,1) for z in(-.80,.30)]
    k.tube([(.20,.66,.60),(.20,.74,.60),(.20,.80,.60)],[.075,.06,.015],ROCK,BRASS,12)
@model('a3engine',803)
def _(k):    # big, red, and very loud
    [tyre(k,s*.40,z,.20) for s in(-1,1) for z in(-.72,-.44,.72)]; k.box((0,.17,-.02),(.84,.16,2.30),RENDER,(.12,.12,.13)); k.box((0,.30,-.46),(.84,.52,1.36),RENDER,RED,n=2); k.box((0,.30,.72),(.84,.66,.82),RENDER,RED,n=2,taper=.96)
    k.box((0,.40,-.46),(.848,.07,1.36),RENDER,CREAM); k.box((0,.40,.72),(.848,.07,.80),RENDER,CREAM); g=(.16,.22,.27); k.box((0,.62,1.115),(.70,.25,.03),RENDER,g); [k.box((s*.408,.62,.80),(.03,.24,.44),RENDER,g) for s in(-1,1)]
    [[k.box((s*.424,.52,-.98+i*.35),(.012,.24,.31),ROCK,STEEL) for i in range(4)] for s in(-1,1)]; k.box((0,.96,.86),(.56,.05,.14),RENDER,(.12,.12,.13)); [k.box((s*.17,1.0,.86),(.20,.075,.11),RENDER,(.20,.45,1.0),tag=GLOW) for s in(-1,1)]
    [k.box((s*.30,.34,1.14),(.16,.08,.02),RENDER,(1,.97,.86),tag=GLOW) for s in(-1,1)]; k.box((0,.33,1.14),(.32,.10,.02),ROCK,STEEL); k.box((0,.20,1.16),(.86,.10,.06),ROCK,STEEL); [k.box((s*.32,.36,-1.145),(.12,.10,.02),RENDER,(.9,.10,.06)) for s in(-1,1)]
    lad(k,-.14,.90,-1.14,.24,.24,(.78,.80,.84),10); lad(k,-.14,.96,-1.05,.24,.18,(.78,.80,.84),10); coil(k,(.22,.93,-.60),.13); k.tube([(.22,.82,.02),(.22,.98,.02),(.22,1.06,.20)],[.05,.04,.025],ROCK,BRASS,10)
export(O,'assets/mesh/engine.glb'); print(sum(len(o.data.polygons) for o in O),[o.name for o in O])
