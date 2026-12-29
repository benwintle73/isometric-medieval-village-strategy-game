"""The playground: swings along the back, a seesaw in front of them and a slide down the right, in seven ages. What moves is made on its own. python tools/art/play.py"""
import os
D_=os.path.dirname(os.path.abspath(__file__)); src=lambda f:open(os.path.join(D_,f)).read().replace('__file__',repr(os.path.join(D_,f)))
exec(src('buildings.py').split('\nfresh()')[0]); exec(src('ages.py').split('\nfresh()')[0]); O=[]; fresh()
BEAMY=1.34; ZB=-.86; SW=(-.98,-.26); PIV=(-.62,.30,.86); TOP=(1.0,.80,-.82); END=(1.0,.10,.84)      # play.gd knows these as well
STY={
 '':  dict(post=(TIMBER,(1,1,1),.045),rope=(CLOTH,(.80,.66,.46)),seat=(BOARDS,(.95,.80,.62)),plank=(BOARDS,(1,.86,.68)),chute=(BOARDS,(1.15,.98,.78)),floor=(MUD,(1.15,.95,.70))),
 'c': dict(post=(BARK,(1.05,.95,.85),.055),rope=(LEATHER,(.62,.44,.28)),seat=(BARK,(1.1,1,.9)),plank=(BARK,(1.2,1.05,.92)),chute=(ROCK,(1.05,1.02,.98)),floor=(MUD,(1.0,.84,.66))),
 'e': dict(post=(MUD,(1.15,.95,.66),.065),rope=(CLOTH,(1.0,.92,.74)),seat=(BOARDS,(1.1,.86,.56)),plank=(BOARDS,(1.15,.90,.58)),chute=(MUD,(1.25,1.06,.78)),floor=(MUD,(1.45,1.22,.86))),
 'a1':dict(post=(RENDER,(.92,.93,.90),.045),rope=(CLOTH,(.92,.84,.68)),seat=(BOARDS,(.72,.20,.15)),plank=(BOARDS,(.18,.36,.52)),chute=(BOARDS,(1.25,1.05,.82)),floor=(PAVE,(1.15,1.02,.86))),
 'a2':dict(post=(METAL,(.20,.24,.26),.035),rope=(METAL,(.52,.52,.55)),seat=(BOARDS,(.62,.42,.28)),plank=(BOARDS,(.50,.14,.11)),chute=(METAL,(.82,.86,.92)),floor=(COBBLE,(.85,.83,.82))),
 'a3':dict(post=(RENDER,(.95,.24,.16),.05),rope=(METAL,(.72,.74,.78)),seat=(RENDER,(.10,.12,.14)),plank=(RENDER,(.98,.76,.12)),chute=(RENDER,(.12,.52,.92)),floor=(TARMAC,(.55,1.05,.62))),
 'a4':dict(post=(RENDER,(.93,.94,.96),.045),rope=(RENDER,(.25,.88,1.0)),seat=(RENDER,(.13,.15,.19)),plank=(RENDER,(.90,.92,.95)),chute=(RENDER,(.22,.55,.66)),floor=(PAVE,(.62,.70,.80)))}
def swings(k,s,a):
    l,t,r=s['post']; J=.10 if a=='c' else 0
    for x in(-1.36,.10):
        for q in(-1,1): k.tube([(x,0,ZB+q*.40),(x+J*.3,BEAMY*.5,ZB+q*.22),(x,BEAMY+.04,ZB+q*.02)],[r*1.15,r,r*.95],l,t,9,jit=.06 if a=='c' else 0)
        if a!='c': k.beam((x,.46,ZB-.26),(x,.46,ZB+.26),r*1.1,layer=l,tint=t,jit=0)
    k.tube([(-1.46,BEAMY,ZB),(-.62,BEAMY+(.05 if a=='c' else 0),ZB),(.20,BEAMY,ZB)],[r*1.2,r*1.05,r*1.15],l,t,10,jit=.05 if a=='c' else 0)
def hung(k,s,a):      # one swing, hanging from nothing
    l,t=s['rope']; L=BEAMY-.36
    for q in(-1,1): k.tube([(q*.15,0,0),(q*.15,-L,0)],[.011,.011] if a!='c' else [.018,.022],l,t,6)
    l,t=s['seat']
    if a=='c': k.tube([(-.21,-L,0),(.21,-L,0)],[.055,.05],l,t,9,jit=.05)
    else: k.box((0,-L-.025,0),(.40,.04,.17),l,t)
def plank(k,s,a):
    l,t=s['plank']
    if a=='c': k.tube([(-.80,.02,0),(0,.0,0),(.80,.02,0)],[.075,.095,.07],l,t,9,jit=.05)
    else: k.box((0,-.02,0),(1.62,.05,.19),l,t,n=2)
    pl,pt,r=s['post']
    for q in(-1,1): k.tube([(q*.50,.02,0),(q*.50,.21,0)],[.018,.018],pl,pt,7); k.tube([(q*.50,.21,-.11),(q*.50,.21,.11)],[.018,.018],pl,pt,7)
def pivot(k,s,a):
    l,t,r=s['post']; x,y,z=PIV
    if a in('c','e'): k.blob((x,.10,z),(.24,.19,.20),ROCK,(.98,.94,.88) if a=='c' else (1.3,1.1,.8),2,.2)
    else: [k.beam((x+q*.13,0,z+w*.10),(x,y-.03,z+w*.10),r*1.3,layer=l,tint=t,jit=0) for q in(-1,1) for w in(-1,1)]; k.tube([(x,y-.03,z-.14),(x,y-.03,z+.14)],[r,r],l,t,8)
def slide(k,s,a):
    l,t,r=s['post']; cl,ct=s['chute']; x,y,z=TOP; ex,ey,ez=END; w=.17
    def y_(v): return ey+(y-ey)*(1-v)**1.35 if v<1 else ey
    P=lambda u,v:(x+(u-.5)*2*w,y_(v),z+.18+(ez-z-.18)*v)
    k.grid(P,3,12,cl,ct,lambda u,v:(u*.34,v*1.7),flip=True); k.grid(lambda u,v:(P(u,v)[0],P(u,v)[1]-.035,P(u,v)[2]),3,12,cl,tuple(c*.6 for c in ct))
    for q in(-1,1): k.grid(lambda u,v:(x+q*(w+.012),P(0,u)[1]-.04+.14*v,P(0,u)[2]),12,1,cl,tuple(c*.92 for c in ct)); k.grid(lambda u,v:(x+q*(w+.002),P(0,u)[1]-.04+.14*v,P(0,u)[2]),12,1,cl,tuple(c*.92 for c in ct),flip=True)
    if a not in('c','e'):
        k.box((x,y-.04,z),(.40,.05,.38),cl if a in('a3','a4') else BOARDS,ct if a!='a2' else (.6,.42,.3))
        for q in(-1,1):
            [k.beam((x+q*.19,0,z+j),(x+q*.19,y+(.42 if j<0 else .30),z+j),r*1.5,layer=l,tint=t,jit=0) for j in(-.17,.17)]; k.beam((x+q*.19,y+.30,z-.17),(x+q*.19,y+.30,z+.17),r*1.1,layer=l,tint=t,jit=0); k.beam((x+q*.19,0,.20),(x+q*.19,.26,.20),r*1.1,layer=l,tint=t,jit=0)
            k.beam((x+q*.15,0,z-.52),(x+q*.15,y,z-.18),r*1.1,layer=l,tint=t,jit=0)
        [k.beam((x-.16,y*i/5,z-.52+.34*i/5),(x+.16,y*i/5,z-.52+.34*i/5),.04,layer=l if a!='' else TIMBER,tint=t,jit=0) for i in range(1,5)]
def cave(k):      # what is left of a mammoth, which somebody has been sliding down
    x,y,z=TOP; k.blob((x,.34,z-.06),(.44,.46,.42),ROCK,(.62,.50,.42),3,.16); k.blob((x,.16,-.30),(.24,.18,.46),ROCK,(.60,.48,.40),3,.14)
    k.blob((x,.62,z-.40),(.26,.28,.22),ROCK,(.66,.54,.45),2,.12); [k.tube([(x+q*.14,.56,z-.50),(x+q*.24,.34,z-.62),(x+q*.22,.26,z-.52)],[.045,.035,.012],RENDER,(1.05,.98,.84),8) for q in(-1,1)]
    [k.blob((x-.50,.10+j*.13,z+.12-.06*j),(.13,.08,.12),ROCK,(1,.97,.92),2,.15) for j in range(4)]; bush(k,(-1.30,1.30),.13,(.34,.50,.24)); [k.blob((q[0],.05,q[1]),(.08,.06,.07),ROCK,(1,.98,.94),2,.2) for q in((.36,1.32),(.52,1.22),(-1.36,.30))]
def nile(k):      # a very small sphinx, and he does not like it
    x,y,z=TOP; k.box((x,0,z-.02),(.46,y-.03,.60),MUD,(1.28,1.06,.74),n=3,taper=.90); k.box((x,0,-.12),(.30,.34,.76),MUD,(1.22,1.0,.70),n=2,taper=.88)
    k.box((x,y-.03,z),(.40,.03,.44),MUD,(1.35,1.12,.80)); hx,hz=x,z-.36; k.box((hx,.62,hz),(.34,.36,.24),RENDER,(.16,.34,.52),taper=.80); [k.box((hx,.66+j*.09,hz),(.345-.02*j,.03,.245-.01*j),RENDER,(.95,.74,.30)) for j in range(4)]; k.blob((hx,.80,hz-.10),(.12,.15,.08),MUD,(1.45,1.18,.84),2,0)
    [k.box((x-.36,0,z+.16-.13*j),(.22,.17*(j+1),.13),MUD,(1.24,1.02,.72)) for j in range(4)]
    for q in((-1.38,1.34),(.40,1.32)): k.tube([(q[0],0,q[1]),(q[0],.20,q[1])],[.09,.12],TILE,(1.1,.86,.62),10); [k.beam((q[0],.20,q[1]),(q[0]+.16*C(j*1.26),.50,q[1]+.16*Sn(j*1.26)),.022,layer=THATCH,tint=(.42,.62,.28)) for j in range(5)]
def extra(k,a):
    x,y,z=TOP
    if a=='': barrel(k,(-1.28,0,1.26),.9); k.grid(lambda u,v:((x-.28+.56*u),y+.72-.24*abs(u-.5)*2,z-.30+.60*v),6,2,THATCH,(1,.92,.72),lambda u,v:(u*.6,v*.6),flip=True); k.grid(lambda u,v:((x-.28+.56*u),y+.68-.24*abs(u-.5)*2,z-.30+.60*v),6,2,THATCH,(.6,.5,.4),lambda u,v:(u*.6,v*.6)); [k.beam((x+q*.19,y+.3,z+j),(x+q*.19,y+.56,z+j),.06) for q in(-1,1) for j in(-.17,.17)]
    if a=='a1':      # a striped tent on top, and a proper fence
        [k.face([(x+.30*C(i*T/12),y+.42,z+.27*Sn(i*T/12)),(x+.30*C((i+1)*T/12),y+.42,z+.27*Sn((i+1)*T/12)),(x,y+.80,z)][::-1],CLOTH,((.80,.18,.14),(1.05,1,.92))[i%2]) for i in range(12)]; k.blob((x,y+.82,z),(.03,.03,.03),METAL,(.95,.72,.3),2,0)
        [k.beam((x+q*.19,y+.2,z+j),(x+q*.19,y+.46,z+j),.045,layer=RENDER,tint=W,jit=0) for q in(-1,1) for j in(-.17,.17)]; paling(k,(-1.46,0,1.44),(-.10,0,1.44),9)
    if a=='a2':      # an engine that goes nowhere
        k.tube([(x,y+.60,z-.24),(x,y+.60,z+.24)],[.24,.24],METAL,(.45,.12,.10),16); [k.tube([(x,y+.60,z+j),(x,y+.60,z+j+.03)],[.25,.25],METAL,(.85,.62,.28),16) for j in(-.18,0,.15)]
        k.tube([(x,y+.80,z+.10),(x,y+1.02,z+.10),(x,y+1.10,z+.10)],[.06,.06,.10],METAL,IRON,12); k.blob((x,y+.85,z-.10),(.07,.07,.07),METAL,(.95,.70,.32),2,0); [k.beam((x+q*.19,y+.3,z+j),(x+q*.17,y+.52,z+j),.045,layer=METAL,tint=IRON,jit=0) for q in(-1,1) for j in(-.17,.17)]
        rail(k,(-1.46,0,1.44),(.10,0,1.44),.30,14); lamp(k,(.38,1.36),1.05)
    if a=='a3':      # a rocket, and a sign that says no to everything
        k.tube([(x,y+.34,z),(x,y+.62,z),(x,y+.86,z),(x,y+1.10,z)],[.27,.27,.19,.01],RENDER,(.96,.97,.98),16); k.tube([(x,y+.84,z),(x,y+1.10,z)],[.20,.01],RENDER,(.95,.24,.16),16); k.tube([(x-.20,y+.60,z+.10),(x-.31,y+.60,z+.16)],[.08,.08],RENDER,(.12,.52,.92),12); k.tube([(x+.02,y+.60,z+.2),(x+.02,y+.60,z+.285)],[.085,.085],RENDER,GLASS,12,tag=WINDOW)
        [k.beam((x+q*.19,y+.2,z+j),(x+q*.17,y+.40,z+j),.05,layer=RENDER,tint=(.98,.76,.12),jit=0) for q in(-1,1) for j in(-.17,.17)]; k.tube([(.40,0,1.30),(.40,.62,1.30)],[.018,.018],METAL,(.7,.72,.76),8); k.box((.40,.50,1.315),(.32,.26,.02),RENDER,(.97,.98,1)); [k.box((.40,.54+j*.055,1.328),(.24-.05*(j%2),.02,.006),RENDER,(.80,.14,.12)) for j in range(4)]
    if a=='a4':      # a proper rocket. It has been checked. Nobody has said by whom
        L=(.25,.88,1.0); k.tube([(x,y+.30,z),(x,y+.36,z),(x,y+.62,z),(x,y+.90,z),(x,y+1.12,z),(x,y+1.26,z)],[.20,.27,.29,.24,.12,.01],RENDER,(.93,.94,.96),16); k.tube([(x,y+.93,z),(x,y+1.12,z),(x,y+1.27,z)],[.24,.13,.01],RENDER,(1.0,.45,.16),16); k.tube([(x,y+.66,z+.2),(x,y+.66,z+.30)],[.10,.10],RENDER,GLASS,14,tag=WINDOW); k.tube([(x+C(i*T/14)*.115,y+.66+Sn(i*T/14)*.115,z+.295) for i in range(15)],[.014]*15,RENDER,L,5,False,tag=GLOW)
        [k.face([(x+q*.26,y+.62,z),(x+q*.44,y+.16,z),(x+q*.24,y+.32,z)][::f],RENDER,(1.0,.45,.16)) for q in(-1,1) for f in(-1,1)]; [k.beam((x+q*.19,y+.2,z+j),(x+q*.17,y+.40,z+j),.05,layer=RENDER,tint=(.42,.46,.52),jit=0) for q in(-1,1) for j in(-.17,.17)]
        [k.tube([(x_,.05,ZB-.42),(x_,.055,ZB+.42)],[.014,.014],RENDER,L,5,tag=GLOW) for x_ in(-1.36,.10)]; k.blob((-1.22,.22,1.18),(.20,.20,.20),RENDER,(.82,.62,.40),2,0); k.tube([(-1.22+C(i*T/20)*.31,.22+Sn(i*T/20)*.09,1.18+Sn(i*T/20)*.29) for i in range(21)],[.016]*21,RENDER,L,5,False,tag=GLOW)
def ground(k,s,a):
    l,t=s['floor']; n=28
    k.grid(lambda u,v:(C(-u*T)*1.44*v**.8*(1+.03*Sn(u*T*5)),.012+.014*(1-v),Sn(-u*T)*1.44*v**.8*(1+.03*Sn(u*T*4))),n,4,l,t,lambda u,v:(C(u*T)*v*1.4,Sn(u*T)*v*1.4),flip=True)
def yard(k,a):
    s=STY[a]; ground(k,s,a); swings(k,s,a); pivot(k,s,a); slide(k,s,a); {'c':cave,'e':nile}.get(a,lambda q:extra(q,a))(k)
def add(k,f,s,a,p,turn=0): k.m=Matrix.Translation(p)@Matrix.Rotation(turn,4,'Z'); f(k,s,a); k.m=Matrix()
for i,a in enumerate(STY):
    model('y'+a+'playground',700+i)(lambda k:yard(k,a)); model('h'+a+'playground',720+i)(lambda k:hung(k,STY[a],a)); model('p'+a+'playground',740+i)(lambda k:plank(k,STY[a],a))
    @model(a+'playground',700+i)      # all of it, for the pictures and while it goes up
    def _(k): yard(k,a); [add(k,hung,STY[a],a,(x,BEAMY,ZB)) for x in SW]; add(k,plank,STY[a],a,PIV,-.22)
export(O,'assets/mesh/play.glb'); print(sum(len(o.data.polygons) for o in O))
