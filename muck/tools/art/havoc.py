"""Havoc Mode: sharp logs and a gate to go through them, somewhere to watch from, and the things everybody wants. python tools/art/havoc.py"""
import os
D_=os.path.dirname(os.path.abspath(__file__)); src=lambda f:open(os.path.join(D_,f)).read().replace('__file__',repr(os.path.join(D_,f)))
exec(src('buildings.py').split('\nfresh()')[0]); O=[]; fresh()
C,Sn,T=math.cos,math.sin,math.tau
def log(k,x,z,h,r=.085,t=(1,.92,.84)):      # a sharp one
    q=lambda a:k.r.uniform(-a,a); a,b=q(.02),q(.02)
    k.tube([(x,0,z),(x+a*.5,h*.5,z+b*.5),(x+a,h-.17,z+b)],[r*1.04,r,r*.94],BARK,t,8,False,jit=.05)
    k.tube([(x+a,h-.18,z+b),(x+a,h,z+b)],[r*.95,.008],TIMBER,(1.25,1.08,.86),8,False,smooth=False)
def row(k,L,n):      # half way to the next one along
    for i in range(n): log(k,.15+(i+.5)*(L-.15)/n,k.r.uniform(-.02,.02),.98+k.r.uniform(-.09,.09),.082,tuple(k.r.uniform(.84,1.02)*c for c in(1,.93,.85)))
    for y in(.34,.70): k.beam((.05,y,-.10),(L+.03,y,-.10),.055,layer=TIMBER,tint=(.86,.80,.74)); k.beam((.05,y,.10),(L+.03,y,.10),.05,layer=TIMBER,tint=(.86,.80,.74))
def knot(k): log(k,0,0,1.14,.115); k.tube([(0,.66,0),(0,.74,0)],[.128,.128],CLOTH,(.72,.60,.42),10,False); k.tube([(0,.30,0),(0,.37,0)],[.128,.128],CLOTH,(.72,.60,.42),10,False)
model('wallknot',801)(knot); model('wallarm',802)(lambda k:row(k,.5,2)); model('walldiag',803)(lambda k:row(k,.7071,3))
@model('wall',804)      # for the button, and while it is being thought about
def _(k): knot(k); row(k,.5,2); k.m=Matrix.Rotation(math.pi,4,'Y'); row(k,.5,2); k.m=Matrix()
def frame(k):
    for q in(-1,1):
        k.tube([(q*.44,0,0),(q*.44,.8,0),(q*.44,1.62,0)],[.125,.115,.105],BARK,(1,.92,.84),10,jit=.04); k.tube([(q*.44,1.62,0),(q*.44,1.80,0)],[.105,.01],TIMBER,(1.25,1.08,.86),8,False,smooth=False)
        k.beam((q*.40,1.05,0),(q*.14,1.38,0),.06)
    k.beam((-.62,1.42,0),(.62,1.42,0),.13,tint=(.95,.88,.80),seg=2); k.beam((-.56,1.60,0),(.56,1.60,0),.09)
    k.box((0,1.47,.075),(.26,.12,.03),BOARDS,(1.1,.95,.76)); k.beam((-.10,1.47,.08),(-.10,1.62,.02),.015); k.beam((.10,1.47,.08),(.10,1.62,.02),.015)
def leaf(k):      # one side, hung from where nothing is
    for i in range(4): k.box((.045+i*.088,.05,0),(.084,.98+.03*(i%2),.045),BOARDS,tuple(k.r.uniform(.82,1.02)*c for c in(1,.88,.76)),jit=.006)
    for y in(.24,.80): k.box((.18,y,.03),(.35,.055,.022),ROCK,(.32,.31,.32))
    k.beam((.03,.24,-.03),(.33,.80,-.03),.045); k.tube([(.31,.50,.045),(.31,.56,.07),(.31,.62,.045)],[.012]*3,ROCK,(.4,.4,.42),6)
def turned(k,x,a,f): k.m=Matrix.Translation((x,0,0))@Matrix.Rotation(a,4,'Y'); f(k); k.m=Matrix()
model('gateframe',806)(frame); model('gateleaf',807)(leaf)
@model('gate',808)
def _(k): frame(k); turned(k,-.36,0,leaf); k.m=Matrix.Translation((.36,0,0))@Matrix.Rotation(math.pi,4,'Y'); leaf(k); k.m=Matrix()
@model('watch',810)
def _(k):
    H=1.95
    for x in(-1,1):
        for z in(-1,1): k.tube([(x*.40,0,z*.40),(x*.33,H*.55,z*.33),(x*.29,H+.80,z*.29)],[.065,.058,.05],BARK,(1,.92,.84),8,jit=.04)
    for a in range(4):
        k.m=Matrix.Rotation(a*math.pi/2,4,'Y'); k.beam((-.39,.16,.37),(.32,1.10,.33),.045); k.beam((.32,1.12,.335),(-.31,1.86,.31),.045); k.beam((-.42,1.10,.35),(.42,1.10,.35),.055)
        k.beam((-.42,H-.04,.40),(.42,H-.04,.40),.08)
        for i in range(7): k.box((-.36+i*.12,H+.02,.40),(.105,.36+.03*(i%2),.03),BOARDS,tuple(k.r.uniform(.84,1.02)*c for c in(1,.88,.76)),jit=.004)
        k.beam((-.42,H+.36,.415),(.42,H+.36,.415),.05); k.m=Matrix()
    k.box((0,H-.02,0),(.86,.05,.86),BOARDS,(.9,.8,.7),n=3)
    for a in range(4):      # a pointed hat
        k.m=Matrix.Rotation(a*math.pi/2,4,'Y')
        for lift,t,f in((0,(1,.92,.80),True),(-.06,(.55,.46,.36),False)): k.grid(lambda u,v:((u-.5)*1.24*v,H+1.36+lift-.62*v-.05*v*v+.012*Sn(u*21)*v,.62*v),8,5,THATCH,t,lambda u,v:(u*.9*v,v*.8),flip=f)
        k.m=Matrix()
    k.blob((0,H+1.36,0),(.09,.10,.09),THATCH,(.9,.8,.62),2,.2)
    for q in(-1,1): k.beam((q*.12,0,.62),(q*.10,H,.42),.04)
    for i in range(9): k.beam((-.15,.18+i*.20,.605-.0195*(i+.5)),(.15,.18+i*.20,.605-.0195*(i+.5)),.03)
    k.tube([(.32,H+.60,.44),(.32,H+.52,.44),(.32,H+.44,.44)],[.02,.055,.075],METAL,(.95,.68,.28),10)
@model('post',812)      # two across: a roof, a bench, a brazier and a bell with a rope on it
def _(k):
    x=-.36
    for a in(-1,1):
        for z in(-1,1): k.beam((x+a*.44,0,z*.36),(x+a*.44,1.16+.18*(z<0),z*.36),.085)
    for i in range(7): k.box((x-.42+i*.14,.04,-.37),(.13,1.20,.03),BOARDS,tuple(k.r.uniform(.84,1.02)*c for c in(1,.88,.76)),jit=.004)
    for i in range(5): k.box((x-.45,.04,-.30+i*.14),(.03,.62,.13),BOARDS,tuple(k.r.uniform(.84,1.02)*c for c in(1,.88,.76)),jit=.004)
    for lift,t,f in((0,(1,.92,.80),True),(-.05,(.6,.5,.4),False)): k.grid(lambda u,v:(x-.60+1.2*u,1.40+lift-.26*v+.02*Sn(u*9),-.50+1.06*v),8,5,THATCH,t,lambda u,v:(u*.9,v*.9),flip=f)
    k.box((x,.24,-.20),(.70,.05,.24),BOARDS,(1,.86,.70)); [k.box((x+q*.28,0,-.20),(.05,.24,.20),TIMBER) for q in(-1,1)]
    for q in(-.10,.06): k.beam((x+q+.2,.26,-.33),(x+q+.22,1.05,-.34),.025); k.tube([(x+q+.22,1.03,-.34),(x+q+.22,1.20,-.34)],[.03,.004],METAL,(.8,.82,.86),6)
    k.box((x-.16,.50,-.345),(.24,.30,.02),BOARDS,(.62,.14,.10)); k.blob((x-.16,.65,-.33),(.05,.05,.02),METAL,(.9,.88,.8),2,0)
    b=.52; k.tube([(b,0,-.05),(b,1.56,-.05)],[.07,.055],BARK,(1,.92,.84),9,jit=.04); k.beam((b-.03,1.44,-.05),(b+.36,1.44,-.05),.07); k.beam((b,1.18,-.05),(b+.20,1.41,-.05),.045)
    k.tube([(b+.27,1.40,-.05),(b+.27,1.35,-.05),(b+.27,1.24,-.05),(b+.27,1.12,-.05),(b+.27,1.07,-.05)],[.015,.06,.085,.10,.135],METAL,(1.0,.72,.30),14); k.tube([(b+.27,1.10,-.05),(b+.27,.62,-.05)],[.010,.012],CLOTH,(.80,.66,.46),6); k.blob((b+.27,.60,-.05),(.025,.035,.025),CLOTH,(.70,.20,.14),2,0)
    k.tube([(.30,0,.32),(.30,.05,.32),(.30,.32,.32)],[.06,.03,.03],METAL,(.3,.3,.32),8); k.tube([(.30,.30,.32),(.30,.44,.32)],[.09,.14],METAL,(.32,.31,.33),10,False); [k.blob((.30+.05*C(i*2.1),.42,.32+.05*Sn(i*2.1)),(.045,.04,.045),RENDER,(1.0,.42,.10),1,.3,tag=GLOW) for i in range(3)]
@model('goldseam',820)
def _(k):
    k.blob((0,.34,0),(.86,.62,.70),ROCK,(.80,.74,.68),3,.22); k.blob((.62,.18,.38),(.40,.32,.36),ROCK,(.86,.80,.72),3,.22); k.blob((-.62,.16,.34),(.36,.28,.32),ROCK,(.76,.70,.66),3,.22)
    G=(1.15,.78,.22)
    for i in range(34):
        a=k.r.uniform(-.7,3.2); u=k.r.uniform(.05,.95); w=(1-u*u)**.5; k.blob((.88*C(a)*w,.32+u*.60,.72*Sn(a)*w),(k.r.uniform(.06,.13),k.r.uniform(.05,.10),k.r.uniform(.06,.11)),METAL,G,1,.35)
    for p in((.74,.42,.58),(-.60,.36,.52),(.42,.05,.86),(-.30,.05,.92)): k.blob(p,(.08,.06,.07),METAL,G,1,.35)
    k.beam((-.98,0,.62),(-.70,.62,.40),.035); k.tube([(-.86,.56,.52),(-.70,.64,.40),(-.56,.62,.30)],[.012,.028,.010],METAL,(.6,.6,.64),7)
@model('quarry',821)
def _(k):
    k.blob((-.30,.40,-.30),(.80,.70,.52),ROCK,(1.02,1.0,.96),3,.12,flat=True); k.blob((.52,.26,-.34),(.52,.46,.44),ROCK,(.96,.94,.90),3,.12,flat=True)
    for i,(x,y,z) in enumerate(((.10,0,.48),(.56,0,.46),(.33,.26,.47),(-.52,0,.56))): k.m=Matrix.Translation((x,y,z))@Matrix.Rotation(k.r.uniform(-.12,.12),4,'Y'); k.box((0,0,0),(.42,.26,.32),ROCK,(1.16,1.12,1.05),n=2,jit=.012); k.m=Matrix()
    [k.beam((-.96+q*.34,0,.30),(-.80,1.30,.0),.06) for q in(0,1)]; k.beam((-.80,1.28,0),(-.20,1.38,.34),.07); k.tube([(-.22,1.36,.33),(-.22,.62,.33)],[.012,.012],CLOTH,(.8,.66,.46),6); k.box((-.22,.40,.33),(.26,.20,.22),ROCK,(1.16,1.12,1.05),jit=.01)
@model('saltspring',823)
def _(k):
    n=26; k.grid(lambda u,v:(C(-u*T)*1.0*v*(1+.07*Sn(u*T*5)),.03+.07*Sn(v*3.14)*(v>.5),Sn(-u*T)*.86*v*(1+.07*Sn(u*T*4))),n,6,RENDER,(1.05,1.02,.98),lambda u,v:(C(u*T)*v,Sn(u*T)*v),flip=True)
    k.grid(lambda u,v:(C(-u*T)*.62*v*(1+.07*Sn(u*T*5)),.115,Sn(-u*T)*.52*v*(1+.07*Sn(u*T*4))),n,3,RENDER,(.42,.72,.76),lambda u,v:(u,v),flip=True)
    for i in range(16): a=i*T/16+k.r.uniform(-.1,.1); k.blob((C(a)*.84,.06,Sn(a)*.72),(k.r.uniform(.10,.20),k.r.uniform(.08,.24),k.r.uniform(.10,.17)),RENDER,(1.1,1.08,1.05),2,.35)
    k.blob((-.62,.34,-.52),(.26,.40,.24),RENDER,(1.08,1.04,1.0),3,.35); k.blob((-.30,.22,-.68),(.20,.26,.18),RENDER,(1.1,1.06,1.02),2,.35); sack(k,(.86,0,.62),.95,(1.05,1.0,.92)); bucket(k,(.62,0,.84),1.0)
@model('flagpole',830)
def _(k): k.tube([(0,0,0),(0,1.0,0),(0,2.05,0)],[.035,.030,.022],TIMBER,(1,.9,.8),8); k.blob((0,2.08,0),(.04,.04,.04),METAL,(1.0,.72,.30),2,0); [k.blob((.10*C(i*1.7),.05,.10*Sn(i*1.7)),(.07,.06,.07),ROCK,(1,.97,.92),2,.2) for i in range(4)]
export(O,'assets/mesh/havoc.glb'); print(sum(len(o.data.polygons) for o in O))
