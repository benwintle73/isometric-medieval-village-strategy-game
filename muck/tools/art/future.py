"""From 2050 on: white shells, glass domes, things that hover, a robot and what a cow needs to fly. python tools/art/future.py"""
import os
D0=os.path.dirname(os.path.abspath(__file__)); exec(open(os.path.join(D0,'pub.py')).read().split("@model('pub',501)")[0]); O.clear()
SH=(.93,.94,.96); DK=(.13,.15,.19); MID=(.42,.46,.52); CY=(.25,.88,1.0); LIME=(.55,1.0,.45); PINK=(1.0,.35,.75); SUN=(1.0,.72,.28); GL=(.20,.40,.48); GR=(.40,.60,.30); COP=(.80,.50,.32)
def P_(c,e): return (abs(c)**e)*(1 if c>=0 else -1)
def skin_(p): return (p[0]+.7*p[2],p[1]+.5*(p[2]-p[0]))      # looks at it from one corner, so nothing streaks on any side
def soft(k,c,s,tint=SH,e=.42,layer=RENDER,tag=0,n=20,m=7,ev=None):      # a box with all its edges sucked. Stands on c
    x,y,z=c; w,h,d=s; ev=ev or e; co=lambda v:max(C((v-.5)*math.pi),1e-4)
    f=lambda u,v:(x+w/2*P_(C(u*T),e)*P_(co(v),ev),y+h/2+h/2*P_(Sn((v-.5)*math.pi),ev),z-d/2*P_(Sn(u*T),e)*P_(co(v),ev))
    k.grid(f,n,m,layer,tint,lambda u,v:skin_(f(u,v)),tag=tag)
def visor(k,c,s,y,h,e=.42,tint=GL,out=.012):      # a window that goes all the way round the shell
    x,y0,z=c; w,H,d=s
    def f(u,v):
        yy=y+h*v; q=max(-1,min(1,(yy-y0-H/2)/(H/2))); a=math.asin(min(1,abs(q)**(1/e))) ; r=C(a)**e+out/min(w,d)*2
        return (x+w/2*P_(C(u*T),e)*r,yy,z-d/2*P_(Sn(u*T),e)*r)
    k.grid(f,20,2,RENDER,tint,lambda u,v:(u*(w+d)*2,v*h),tag=WINDOW)
def ring(k,c,r,w=.02,tint=CY,tag=GLOW,n=22,rz=None): x,y,z=c; k.tube([(x+C(i*T/n)*r,y,z+Sn(i*T/n)*(rz or r)) for i in range(n+1)],[w]*(n+1),RENDER,tint,4,False,tag=tag)
def hoop(k,c,r,w=.02,tint=CY,tag=GLOW,n=18): x,y,z=c; k.tube([(x+C(i*T/n)*r,y+Sn(i*T/n)*r,z) for i in range(n+1)],[w]*(n+1),RENDER,tint,4,False,tag=tag)      # the same, stood up
def pad(k,w,d,c=(0,0),glow=CY):
    x,z=c; f=lambda a,b,y=0,g=1:(x+a*w/2*(1-.045*b**6)*g,y,z+b*d/2*(1-.045*a**6)*g); t=(.74,.77,.81)
    k.grid(lambda u,v:f(u*2-1,1-v*2,.045,.975),7,7,PAVE,t,lambda u,v:(u*w*.8,v*d*.8))
    def rim(u,v):
        q=u*4%4; i=int(q); r=(q-i)*2-1; a,b=((r,1),(1,-r),(-r,-1),(-1,r))[i]; return f(a,b,(-.03,.03,.045)[round(v*2)],(1,1,.975)[round(v*2)])
    k.grid(rim,24,2,PAVE,t,lambda u,v:(u*(w+d)*1.6,v*.1))
def disc(k,p,r,h,tint=SH,layer=RENDER,tag=0,n=20): x,y,z=p; k.tube([(x,y,z),(x,y+h*.25,z),(x,y+h*.75,z),(x,y+h,z)],[r*.94,r,r,r*.94],layer,tint,n,tag=tag)
def lathe_(k,c,pr,tint=SH,layer=RENDER,tag=0,n=22): x,y,z=c; k.tube([(x,y+q[1],z) for q in pr],[max(q[0],.004) for q in pr],layer,tint,n,tag=tag)
def gate(k,p,w=.34,h=.66,glow=CY):      # a door that knows you are coming
    x,y,z=p; soft(k,(x,y-.02,z-.05),(w+.12,h+.10,.16),DK,.30,m=5,n=12); soft(k,(x,y+.02,z-.005),(w,h,.09),(.62,.72,.80),.25,m=4,n=10,tag=WINDOW); [bar(k,(x+s*(w/2+.035),y+.04,z+.04),(x+s*(w/2+.035),y+h*.94,z+.04),.016,RENDER,glow) for s in()]
    k.tube([(x-w/2-.03,y+.02,z+.035),(x-w/2-.03,y+h*.86,z+.035),(x-w/4,y+h+.03,z+.035),(x+w/4,y+h+.03,z+.035),(x+w/2+.03,y+h*.86,z+.035),(x+w/2+.03,y+.02,z+.035)],[.013]*6,RENDER,glow,5,tag=GLOW)
def hover(k,p,col=(.70,.12,.10),turn=0,y=.16,s=1.0):      # it hovers. That is all it does
    keep=k.m.copy(); k.m=k.m@Matrix.Translation((p[0],y,p[1]))@Matrix.Rotation(turn,4,'Y')@Matrix.Scale(s,4)
    k.grid(lambda u,v:(.22*P_(C(u*T),.6)*P_(C((v-.5)*math.pi),.8),.10+.10*Sn((v-.5)*math.pi)-.02*(Sn(-u*T)),-.50*P_(Sn(u*T),.75)*P_(C((v-.5)*math.pi),.8)),14,6,RENDER,col)
    k.grid(lambda u,v:(.155*C(u*T)*C(v*math.pi/2),.155+.14*Sn(v*math.pi/2),-.02-.27*Sn(u*T)*C(v*math.pi/2)),12,4,RENDER,(.12,.17,.21))
    [k.tube([(q*.20,.06,z),(q*.20,.0,z)],[.085,.065],RENDER,DK,8) for q in(-1,1) for z in(-.28,.28)]; [k.tube([(q*.20,-.002,z),(q*.20,-.012,z)],[.055,.05],RENDER,CY,8,tag=GLOW) for q in(-1,1) for z in(-.28,.28)]
    [k.box((q*.11,.115,.462),(.09,.022,.03),RENDER,(1,.98,.9),tag=GLOW) for q in(-1,1)]; k.box((0,.125,-.468),(.26,.02,.03),RENDER,(1,.18,.12),tag=GLOW); [k.face([(q*.17,.17,-.40),(q*.17,.17,-.24),(q*.23,.31,-.50)][::f],RENDER,col) for q in(-1,1) for f in(-1,1)]; k.m=keep
def plant(k,p,h=.30,r=.12,t=GR): x,z=p; k.tube([(x,0,z),(x,.10,z)],[.07,.09],RENDER,SH,8); k.blob((x,.10+h*.5,z),(r,h*.5,r),THATCH,t,1,.35,3.0,flat=True)
def green(k,c,r,y,n=7,t=GR): [k.blob((c[0]+C(i*2.4)*r*(i/n)**.5,y+.02,c[1]+Sn(i*2.4)*r*(i/n)**.5),(.10+.03*(i%3),.07+.03*(i%2),.10),THATCH,tuple(q*(1+.12*(i%3-1)) for q in t),1,.3,3.0,flat=True) for i in range(n)]
def mast(k,p,y,h=.5,glow=PINK): x,z=p; k.tube([(x,y,z),(x,y+h,z)],[.014,.006],METAL,(.8,.82,.86),6); k.blob((x,y+h+.02,z),(.03,.03,.03),RENDER,glow,1,0,tag=GLOW)
def leaf(k,p,w,d,tilt,turn=0):      # solar panel, shaped like something that grew
    keep=k.m.copy(); k.m=k.m@Matrix.Translation(p)@Matrix.Rotation(turn,4,'Y')@Matrix.Rotation(tilt,4,'X'); [k.grid(lambda u,v:((u-.5)*w*Sn((.08+.84*v)*math.pi)**.6,.02*(1-(2*u-1)**2)-.012*f,(v-.5)*d),4,8,RENDER,(.07,.11,.24) if not f else (.7,.73,.78),smooth=False,flip=not f) for f in(0,1)]; bar(k,(0,.025,-d/2),(0,.025,d/2),.012,RENDER,(.75,.80,.86)); k.m=keep
def sign_(k,p,s,col,kind):      # a picture made of light, over the door
    x,y,z=p
    if kind=='mug': k.tube([(x,y,z),(x,y+.20*s,z)],[.085*s,.10*s],RENDER,col,14,tag=GLOW); hoop(k,(x+.12*s,y+.10*s,z),.055*s,.014*s,col,n=12)
    if kind=='loaf': k.blob((x,y+.09*s,z),(.17*s,.10*s,.07*s),RENDER,col,2,.03,tag=GLOW); [k.beam((x+(j-1)*.09*s-.02*s,y+.06*s,z+.066*s),(x+(j-1)*.09*s+.02*s,y+.15*s,z+.05*s),.016*s,.016*s,RENDER,(.55,.28,.06),jit=0) for j in range(3)]
    if kind=='cross': k.box((x,y,z),(.07*s,.24*s,.04),RENDER,col,tag=GLOW); k.box((x,y+.085*s,z),(.24*s,.07*s,.04),RENDER,col,tag=GLOW)
    if kind=='bell': bar(k,(x-.17*s,y+.09*s,z),(x+.17*s,y+.09*s,z),.02*s,RENDER,col); [k.tube([(x+q*.13*s,y+.09*s,z),(x+q*.17*s,y+.09*s,z)],[.075*s]*2,RENDER,col,12,tag=GLOW) for q in(-1,1)]
    if kind=='fish': k.blob((x,y+.09*s,z),(.14*s,.07*s,.04*s),RENDER,col,2,0,tag=GLOW); [k.face([(x+.11*s,y+.09*s,z),(x+.22*s,y+.17*s,z),(x+.22*s,y+.01*s,z)][::f],RENDER,col,tag=GLOW) for f in(-1,1)]
    if kind=='star': [k.face([(x,y+.1*s,z+.02*f),(x+C(j*T/10+math.pi/2)*(.14 if j%2==0 else .06)*s,y+.1*s+Sn(j*T/10+math.pi/2)*(.14 if j%2==0 else .06)*s,z),(x+C((j+1)*T/10+math.pi/2)*(.14 if j%2 else .06)*s,y+.1*s+Sn((j+1)*T/10+math.pi/2)*(.14 if j%2 else .06)*s,z)][::f],RENDER,col,tag=GLOW) for j in range(10) for f in(-1,1)]
    if kind=='lips': [k.blob((x+q*.05*s,y+.10*s,z),(.08*s,.035*s,.03*s),RENDER,col,1,0,tag=GLOW) for q in(-1,1)]; k.blob((x,y+.055*s,z),(.09*s,.032*s,.03*s),RENDER,col,1,0,tag=GLOW)
    if kind=='pole': [k.tube([(x,y+j*.06*s,z),(x,y+(j+1)*.06*s,z)],[.045*s]*2,RENDER,((1,.25,.25),(.95,.97,1),(.25,.5,1))[j%3],12,tag=GLOW) for j in range(8)]
def pen(k,post,rails,step=.96,h=.62):
    for a,b in (((-2.42,-1.92),(2.42,-1.92)),((-2.42,1.92),(-.55,1.92)),((.55,1.92),(2.42,1.92)),((-2.42,-1.92),(-2.42,1.92)),((2.42,-1.92),(2.42,1.92))):
        a,b=V((a[0],0,a[1])),V((b[0],0,b[1])); n=max(2,round((b-a).length/step))
        for i in range(n+1): post(k,a.lerp(b,i/n),h)
        rails(k,a,b)
    for s in (-1,1): post(k,V((s*.55,0,1.92)),h*1.25)
def ring_x(k,r): [k.tube([(s*.22,C(T*i/30)*r,Sn(T*i/30)*r) for i in range(31)],[.028]*31,RENDER,SH,6,False) for s in(-1,1)]
def ham(k,p,s=1.0): x,y,z=p; k.blob((x,y-.17*s,z),(.09*s,.13*s,.075*s),LEATHER,(.62,.26,.18),1,.08); k.tube([(x,y-.08*s,z),(x,y+.01*s,z)],[.026*s,.02*s],RENDER,(.93,.88,.76),7)
# ------------------------------------------------------------------ homes
@model('a4hut0',901)
def _(k):      # a pebble with a view
    pad(k,1.92,1.92); c=(-.06,.16,-.16); s=(1.62,.92,1.30); k.tube([(-.06,.03,-.16),(-.06,.22,-.16)],[.52,.60],RENDER,DK,24); soft(k,c,s); visor(k,c,s,.52,.30); ring(k,(-.06,.17,-.16),.62,.015); gate(k,(.24,.10,.50),.32,.62); soft(k,(-.36,.98,-.24),(.72,.36,.62),SH,.5); visor(k,(-.36,.98,-.24),(.72,.36,.62),1.10,.14,.5); green(k,(.34,-.20),.26,1.06); mast(k,(-.36,-.24),1.32,.40); hover(k,(-.56,.70),(.72,.14,.10),math.pi/2); plant(k,(.72,.74)); plant(k,(.50,.80),.22,.10)
@model('a4hut1',902)
def _(k):      # a glass dome, with a tree in the sitting room
    pad(k,1.92,1.92); x,z=(0,-.12); lathe_(k,(x,0,z),((.80,0),(.86,.06),(.86,.30),(.80,.36)),SH,n=30); ring(k,(x,.37,z),.80,.016); dome(k,(x,.36,z),.78,RENDER,GL,WINDOW,1.05,24,8)
    for i in range(8): a=i*T/8+.2; k.tube([(x+C(a)*.79*C(t*math.pi/2),.36+.82*Sn(t*math.pi/2),z+Sn(a)*.79*C(t*math.pi/2)) for t in(0,.2,.4,.6,.8,1)],[.022]*6,RENDER,SH,6)
    lathe_(k,(x,1.12,z),((.20,0),(.24,.05),(.14,.12),(.02,.15)),SH); mast(k,(x,z),1.26,.34,LIME); gate(k,(x,.02,z+.86),.34,.66,LIME); [plant(k,(q*.74,.72),.26,.12) for q in(-1,1)]; hover(k,(.50,.76),(.16,.42,.62),math.pi/2,s=.8) if 0 else None
@model('a4hut2',903)
def _(k):      # flats, stacked by somebody who had been drinking
    pad(k,1.92,1.92); k.tube([(0,0,-.20),(0,2.9,-.20)],[.20,.16],RENDER,DK,16)
    for i,(w,t,y) in enumerate(((1.44,0,.16),(1.30,.55,.98),(1.12,-.35,1.78))): at(k,(0,y,-.18),t); soft(k,(0,0,0),(w,.70,1.02),SH,.45); visor(k,(0,0,0),(w,.70,1.02),.24,.26,.45); k.tube([(-w*.3,.71,.0),(w*.3,.71,.0)],[.02,.02],RENDER,(CY,SUN,PINK)[i],6,tag=GLOW); at(k,(0,0,0))
    ring(k,(0,.12,-.18),.60,.016); gate(k,(.0,.04,.42),.32,.60,SUN); green(k,(0,-.2),.28,2.50,6); leaf(k,(.02,2.72,-.24),.5,.7,.35,.5); mast(k,(-.12,-.3),2.5,.6); hover(k,(-.56,.72),(.80,.62,.20),math.pi/2); [plant(k,(q,.78)) for q in(.52,.76)]
def grown(k,i,up):
    pad(k,1.92,1.92); c=(.26,.14,-.16); s=(1.24,.92,1.32); soft(k,c,s); visor(k,c,s,.50,.30); c2=(-.56,.06,-.22); s2=(.74,.74,.98); soft(k,c2,s2,(COP,(.62,.72,.70))[i],.45); visor(k,c2,s2,.34,.22,.45); gate(k,(.40,.08,.50),.32,.62,(CY,LIME)[i]); ring(k,(.26,.13,-.16),.56,.014,(CY,LIME)[i])
    if up:
        k.tube([(.10,.9,-.2),(.10,1.2,-.2)],[.30,.34],RENDER,DK,18); c3=(.02,1.12,-.20); s3=(1.44,.76,1.10); at(k,(0,0,0)); soft(k,c3,s3,SH,.45); visor(k,c3,s3,1.40,.26,.45); green(k,(-.2,-.2),.30,1.92,7); leaf(k,(.42,2.04,-.2),.42,.62,.30,.3); mast(k,(-.42,-.3),1.8,.5,(PINK,CY)[i])
    else: green(k,(.40,-.2),.30,1.08,7); leaf(k,(-.10,1.22,-.2),.42,.64,.30,.3); mast(k,(-.56,-.3),.78,.7,(PINK,CY)[i])
    hover(k,(-.56,.66),((.16,.36,.60),(.74,.14,.12))[i],math.pi/2); plant(k,(.78,.76)); plant(k,(.08,.80),.22,.10)
for up in(0,1):
    for i in(0,1): model('a4hut'+'rs'[up]+('' if i==0 else '0'),910+up*2+i)(lambda k:grown(k,i,up))
# ------------------------------------------------------------------ food and water
@model('a4well',920)
def _(k):      # takes the wet out of the air and gives it a glass
    pad(k,.96,.96); lathe_(k,(0,.04,0),((.36,0),(.30,.10),(.10,.34),(.08,.72),(.16,.92)),SH,n=22); k.blob((0,1.34,0),(.36,.36,.36),RENDER,(.07,.33,.62),2,0,tag=GLOW); ring(k,(0,1.34,0),.46,.022,SH,0); ring(k,(0,1.34,0),.46,.010); [k.tube([(C(a)*.15,.94,Sn(a)*.15),(C(a)*.40,1.12,Sn(a)*.40),(C(a)*.46,1.34,Sn(a)*.46)],[.022,.020,.018],RENDER,SH,7) for a in(.5,2.6,4.7)]; mast(k,(0,0),1.68,.34,CY); k.tube([(.05,.44,.05),(.16,.50,.16),(.22,.46,.22)],[.03,.028,.024],METAL,(.8,.84,.9),8); k.tube([(.22,.09,.22),(.22,.20,.22)],[.06,.075],RENDER,(.55,.80,.92),12)
@model('a4coop',921)
def _(k):      # a hen designed it
    pad(k,1.92,1.92); egg=lambda c,r,h,t:k.tube([(c[0],c[1]+h*(.5-.5*C(v*math.pi/9)),c[2]) for v in range(10)],[max(.006,r*Sn(v*math.pi/9)**.9*(1-.16*(v/9-.4))) for v in range(10)],RENDER,t,18 if r>.3 else 9)
    k.tube([(-.24,.04,-.22),(-.24,.20,-.22)],[.50,.42],RENDER,DK,24); egg((-.24,.10,-.22),.66,1.62,(.96,.92,.84)); [k.tube([(-.24+C(a)*.60,.74+.10*(j%2),-.22+Sn(a)*.60),(-.24+C(a)*.655,.74+.10*(j%2),-.22+Sn(a)*.655)],[.11,.11],RENDER,SUN,14,tag=WINDOW) for j,a in enumerate((.35,1.05,2.1,2.8,3.9,4.9))]; ring(k,(-.24,.16,-.22),.56,.016,SUN); gate(k,(-.24,.06,.36),.30,.46,SUN); mast(k,(-.24,-.22),1.70,.26,SUN)
    soft(k,(.62,.05,.20),(.40,.26,1.30),SH,.3); k.box((.62,.30,.20),(.28,.02,1.18),RENDER,DK); [egg((.62,.31,-.28+j*.24),.055,.14,((.96,.90,.80),(.86,.68,.50))[j%2]) for j in range(5)]; hoop(k,(.62,.36,.20),.20,.018,CY); plant(k,(-.76,.76)); egg((.60,.05,-.66),.20,.50,(.90,.76,.60))
@model('a4pasture',922)
def _(k):      # they come and go by air
    def post(k,p,h): k.tube([tuple(p),(p[0],h*.9,p[2]),(p[0],h,p[2])],[.045,.032,.02],RENDER,SH,8); k.blob((p[0],h+.03,p[2]),(.035,.035,.035),RENDER,CY,0,0,tag=GLOW)
    pen(k,post,lambda k,a,b:[k.tube([a+V((0,y,0)),b+V((0,y,0))],[.012,.012],RENDER,CY,5,tag=GLOW) for y in(.18,.36,.54)],1.2,.66)
    x,z=(1.40,-1.05); disc(k,(x,-.02,z),.74,.09,(.70,.74,.78),n=32); ring(k,(x,.075,z),.64,.018,SUN); ring(k,(x,.075,z),.22,.014,SUN); [k.box((x+q*.11,.066,z),(.05,.012,.30),RENDER,(.95,.97,1)) for q in(-1,1)]; k.box((x,.066,z),(.22,.012,.05),RENDER,(.95,.97,1))
    at(k,(-1.45,0,-1.45)); [k.tube([(q,0,0),(q*.9,.9,0)],[.05,.035],RENDER,SH,9) for q in(-.7,.7)]; soft(k,(0,.86,0),(1.84,.14,1.02),SH,.35,m=6); leaf(k,(0,1.05,0),1.3,.8,.16); k.tube([(-.42,.24,0),(.42,.24,0)],[.20,.20],RENDER,(.80,.85,.90),16); [k.tube([(q,.24,0),(q+.02,.24,0)],[.21,.21],RENDER,CY,16,tag=GLOW) for q in(-.2,.2)]; at(k,(0,0,0)); mast(k,(2.0,-1.62),0,1.15,SUN); [k.box((2.0+.12,1.0,-1.62),(.24,.10,.01),CLOTH,(1.0,.42,.12))]
@model('a4bakery',923)
def _(k):      # press for bread
    pad(k,2.90,1.90); c=(-.14,.10,-.22); s=(2.36,1.06,1.26); soft(k,c,s,SH,.36); visor(k,c,s,.42,.34,.36,(1.0,.74,.40)); soft(k,(.92,.06,-.30),(.80,1.46,.92),COP,.40); visor(k,(.92,.06,-.30),(.80,1.46,.92),.96,.18,.4); gate(k,(-.50,.06,.44),.36,.66,SUN); sign_(k,(-.50,1.20,.10),1.9,(1.0,.70,.30),'loaf'); [k.tube([(-.50+q*.2,1.0,.10),(-.50+q*.2,1.24,.10)],[.012]*2,METAL,(.7,.74,.8),6) for q in(-1,1)]; ring(k,(-.14,.10,-.22),1.1,.014,SUN,rz=.58)
    soft(k,(.52,.05,.62),(.76,.34,.36),SH,.3); [(k.blob((.32+j*.20,.42,.62),(.08,.055,.06),RENDER,(.78,.50,.24),2,.05),) for j in range(3)]; hoop(k,(.52,.40,.62),.17,.014,SUN); leaf(k,(-1.0,1.24,-.3),.5,.8,.25,.2); mast(k,(.92,-.3),1.5,.45,SUN); hover(k,(1.10,.70),(.86,.80,.70),math.pi/2,s=.9); plant(k,(-1.22,.74)); green(k,(.2,-.3),.2,1.17,5)
@model('a4fishing',924)
def _(k):
    pad(k,1.92,1.80); c=(-.10,.12,-.16); s=(1.44,.96,1.14); soft(k,c,s,(.80,.88,.92),.5); k.tube([(-.36,.62,.34),(-.36,.62,.42)],[.27,.27],RENDER,SH,22); k.tube([(-.36,.62,.41),(-.36,.62,.435)],[.22,.22],RENDER,(.14,.50,.62),22,tag=WINDOW); gate(k,(.24,.06,.42),.30,.60); sign_(k,(-.16,1.20,-.10),2.0,CY,'fish'); k.tube([(-.1,1.02,-.1),(-.1,1.28,-.1)],[.014]*2,METAL,(.7,.74,.8),6)
    k.tube([(.66,.05,.40),(.66,.86,.40)],[.22,.22],RENDER,(.12,.42,.58),18,tag=WINDOW); [disc(k,(.66,y,.40),.25,.07) for y in(.03,.84)]; [k.blob((.66+C(j*2.1)*.12,.26+j*.17,.40+Sn(j*2.1)*.12),(.07,.04,.03),LEATHER,(.95,.55,.20),1,0) for j in range(3)]; ring(k,(-.1,.12,-.16),.60,.014); plant(k,(-.78,.70),.22,.10)
@model('a4smoke',925)
def _(k):      # it tastes of smoke. There is no smoke
    pad(k,1.92,1.92); c=(-.14,.08,-.18); s=(1.40,1.0,1.20); soft(k,c,s,(.32,.35,.40),.40); visor(k,c,s,.50,.26,.40,(1.0,.48,.20)); gate(k,(-.34,.05,.44),.32,.62,(1.0,.5,.2)); [k.tube([(-.5+j*.36,1.04,-.18),(-.5+j*.36,1.40+.12*(j%2),-.18),(-.5+j*.36,1.48+.12*(j%2),-.18)],[.12,.10,.13],METAL,(.80,.83,.88),14) for j in range(3)]; [k.tube([(-.5+j*.36,1.481+.12*(j%2),-.18),(-.5+j*.36,1.485+.12*(j%2),-.18)],[.10,.10],RENDER,(1.0,.45,.15),14,tag=GLOW) for j in range(3)]
    k.tube([(.64,.05,.34),(.64,1.10,.34)],[.20,.20],RENDER,(.60,.30,.16),18,tag=WINDOW); [disc(k,(.64,y,.34),.23,.07,DK) for y in(.03,1.06)]; [ham(k,(.64+q*.07,.62+.32*(j%2),.34),.9) for j,q in enumerate((-1,1))]; [soft(k,(x,.05,.74),(.24,.20,.22),(.80,.84,.88),.3,n=16,m=6) for x in(.14,.40)]
@model('a4granary',926)
def _(k):      # food goes in and time stops
    pad(k,1.92,1.92); lathe_(k,(0,.02,-.12),((.80,0),(.84,.08),(.84,1.0),(.78,1.18),(.50,1.36),(.10,1.42)),SH,n=32); [k.tube([(0,y,-.12),(0,y+.16,-.12)],[.85,.85],RENDER,(.16,.46,.70),32,False,tag=WINDOW) for y in(.34,.72)]; ring(k,(0,.62,-.12),.86,.014); ring(k,(0,1.02,-.12),.86,.014)
    k.tube([(0,.44,.66),(0,.44,.80)],[.36,.34],METAL,(.78,.82,.88),26); k.tube([(0,.44,.80),(0,.44,.83)],[.25,.25],RENDER,DK,24); hoop(k,(0,.44,.84),.17,.018,SUN); [bar(k,(0,.44,.85),(C(a)*.16,.44+Sn(a)*.16,.85),.022,METAL,(.9,.92,.95)) for a in(.5,2.6,4.7)]; mast(k,(0,-.12),1.42,.40,CY); [soft(k,(q*.72,.05,.70),(.26,.24,.26),(.84,.70,.42),.3,n=16,m=6) for q in(-1,1)]
@model('a4mill',927)
def _(k):      # the river turns it, out of habit
    pad(k,2.88,1.88); c=(-.40,.08,-.14); s=(1.62,1.14,1.20); soft(k,c,s,SH,.38); visor(k,c,s,.52,.30,.38); gate(k,(-.66,.05,.46),.34,.64); lathe_(k,(.78,.02,-.16),((.42,0),(.46,.10),(.40,.24)),DK); k.tube([(.78,.26,-.16),(.78,1.50,-.16)],[.36,.36],RENDER,(.12,.42,.52),24,tag=WINDOW); [ring(k,(.78,y,-.16),.40,.03,SH,0) for y in(.46,.80,1.14)]; k.tube([(.78,.30,-.16),(.78,.88,-.16),(.78,1.46,-.16)],[.05,.16,.05],RENDER,CY,16,tag=GLOW); lathe_(k,(.78,1.48,-.16),((.42,0),(.44,.10),(.26,.24),(.04,.30)),SH)
    k.tube([(.52,1.62,-.16),(.10,1.56,-.16),(-.2,1.2,-.16)],[.06,.06,.06],RENDER,SH,9); leaf(k,(-.80,1.32,-.16),.5,.8,.25,.2); [soft(k,(x,.05,.72),(.30,.22,.24),(.90,.86,.76),.4,n=16,m=6) for x in(.02,.36)]; soft(k,(.19,.27,.72),(.30,.22,.24),(.90,.86,.76),.4,n=16,m=6)
model('a4mwheel',928)(lambda k:(ring_x(k,.92),[k.grid(lambda u,v:((u-.5)*.44,C(a+.35*v)*(.40+.52*v),Sn(a+.35*v)*(.40+.52*v)),2,5,RENDER,(.72,.80,.86),flip=f) for a in[T*i/9 for i in range(9)] for f in(0,1)],k.tube([(-.64,0,0),(.30,0,0)],[.07,.07],METAL,(.8,.84,.9),12),k.tube([(-.24,0,0),(.24,0,0)],[.40,.40],RENDER,SH,20),[k.tube([(q*.245,0,0),(q*.255,0,0)],[.26,.26],RENDER,CY,20,tag=GLOW) for q in(-1,1)]))
# ------------------------------------------------------------------ the big ones
@model('a4tower',930)
def _(k):      # keeps an eye on things. It has one
    pad(k,1.92,1.92); lathe_(k,(0,.0,-.10),((.80,0),(.74,.16),(.44,.80),(.34,1.60),(.38,2.10),(.62,2.34)),SH,n=30); lathe_(k,(0,2.34,-.10),((.66,0),(.70,.08),(.70,.12),(.66,.16)),DK,n=30); k.tube([(0,2.50,-.10),(0,2.76,-.10)],[.60,.56],RENDER,GL,30,tag=WINDOW); lathe_(k,(0,2.76,-.10),((.64,0),(.66,.06),(.40,.20),(.08,.26)),SH,n=30); ring(k,(0,2.42,-.10),.715,.018,(1,.30,.22)); [ring(k,(0,y,-.10),r,.014) for y,r in((.80,.45),(1.60,.355))]
    k.blob((0,3.16,-.10),(.13,.13,.13),RENDER,(1,.32,.22),2,0,tag=GLOW); [k.tube([(C(a)*.10,3.0,-.10+Sn(a)*.10),(C(a)*.20,3.16,-.10+Sn(a)*.20),(C(a)*.08,3.36,-.10+Sn(a)*.08)],[.018]*3,METAL,(.8,.84,.9),6) for a in(0,2.1,4.2)]; gate(k,(0,.04,.62),.36,.66,(1,.4,.3)); [plant(k,(q*.76,.76),.24,.11) for q in(-1,1)]
@model('a4church',931)
def _(k):      # sails, and all of them full of light
    pad(k,2.90,2.76); z0=.10
    def sail(x,h,w,lean,t):      # a tall curved blade, white outside and glass between
        for f in(0,1): k.grid(lambda u,v:(x+lean*v*v+(w*(1-v)**.8)*Sn((u-.5)*2.2),.06+h*v,z0-1.0*(1-v)**.9*C((u-.5)*2.2)*.0+(u-.5)*2.0*(1-v)**.75*1.05-(0.02*f)),14,12,RENDER,t,lambda u,v:(u*2,v*h),flip=f)
    for s_ in(-1,1):
        for j,(o,h,t) in enumerate(((1.08,1.85,SH),(.66,2.75,(.98,.97,.94)))):
            for f in(0,1): k.grid(lambda u,v:(s_*(o*(1-v)**.55*(.55+.45*Sn(u*math.pi))+.02*f),.05+h*v,z0+(u-.5)*2.3*(1-v)**.5),16,12,RENDER,t if f else (.80,.70,.52),lambda u,v:(u*2,v*h),flip=(f==0)==(s_<0))
    for f in(1,-1): k.face([(-.62,.05,z0+f*1.0),(.62,.05,z0+f*1.0),(.44,1.1,z0+f*.80),(0,2.3,z0+f*.42),(-.44,1.1,z0+f*.80)][::f],RENDER,(.98,.74,.40),tag=WINDOW)
    [bar(k,(x,.06,z0+1.02),(x*.6,1.2,z0+.80),.03,RENDER,SH) for x in(-.36,0,.36)]; gate(k,(0,.04,z0+1.04),.42,.74,SUN); hoop(k,(0,3.12,z0),.24,.022,SUN); cross(k,(0,2.72,z0),.72,(1.0,.80,.40),.05); k.tube([(0,2.4,z0),(0,2.75,z0)],[.05,.03],RENDER,SH,8); [plant(k,(q*1.22,1.14),.40,.14) for q in(-1,1)]; [ring(k,(q*1.18,.08,-.9),.16,.014,SUN) for q in(-1,1)]
@model('a4wizard',932)
def _(k):      # he lives in there. All of him
    pad(k,1.92,1.92); lathe_(k,(0,.0,-.06),((.76,0),(.70,.14),(.34,.34),(.26,.62),(.40,.82)),DK,n=28); [k.tube([(C(a)*.36,.84,-.06+Sn(a)*.36),(C(a)*.80,1.20,-.06+Sn(a)*.80),(C(a)*.86,1.62,-.06+Sn(a)*.86),(C(a)*.62,2.10,-.06+Sn(a)*.62)],[.05,.045,.035,.012],RENDER,SH,9) for a in[T*i/5+.3 for i in range(5)]]
    k.blob((0,1.52,-.06),(.56,.56,.56),RENDER,(.17,.12,.46),3,0,tag=GLOW); [k.tube([(C(i*T/30)*.60,1.52+q*Sn(i*T/30)*.30,-.06+Sn(i*T/30)*.60) for i in range(31)],[.014]*31,RENDER,(CY,PINK)[(q+1)//2],5,False,tag=GLOW) for q in(-1,1)]; ring(k,(0,1.52,-.06),.60,.014,LIME)
    [k.box((C(i*2.399)*.40*(1-(i/20-.5)**2),1.10+i*.043,-.06+Sn(i*2.399)*.44*(1-(i/20-.5)**2)),(.035,.05,.035),RENDER,(CY,LIME)[i%2],tag=GLOW) for i in range(20)]; k.tube([(0,2.22,-.06),(0,2.24,-.06),(0,2.86,-.06)],[.34,.24,.01],RENDER,(.20,.14,.52),18,tag=GLOW); sign_(k,(0,2.40,.18),.9,SUN,'star'); gate(k,(0,.02,.56),.32,.60,PINK); [plant(k,(q*.76,.76),.22,.10,(.42,.36,.62)) for q in(-1,1)]
@model('a4hospital',933)
def _(k):
    pad(k,2.88,1.88); c=(-.10,.08,-.20); s=(2.44,1.12,1.18); soft(k,c,s,SH,.34); visor(k,c,s,.46,.28,.34); soft(k,(-.60,1.02,-.24),(1.02,.72,.92),SH,.42); visor(k,(-.60,1.02,-.24),(1.02,.72,.92),1.28,.22,.42); gate(k,(.16,.05,.42),.46,.70,(1,.35,.35)); sign_(k,(.16,1.24,.10),2.0,(1,.25,.25),'cross'); k.tube([(.16,1.1,.10),(.16,1.3,.10)],[.014]*2,METAL,(.7,.74,.8),6)
    disc(k,(.86,1.12,-.24),.38,.05,(.66,.70,.75)); ring(k,(.86,1.185,-.24),.32,.014,(1,.35,.35)); hover(k,(.86,-.24),(.95,.96,.98),.5,1.26,.72); hover(k,(1.02,.64),(.95,.96,.98),math.pi/2,s=.9); [k.box((1.02,.26,.64),(.40,.05,.02),RENDER,(1,.2,.2),tag=GLOW)] if 0 else None; plant(k,(-1.18,.72)); plant(k,(-.90,.76),.22,.10); mast(k,(-.6,-.24),1.72,.4,(1,.3,.3))
@model('a4stable',934)
def _(k):      # they have a car wash
    pad(k,2.90,1.82); [k.tube([(q*1.26,0,z),(q*1.20,.98,z)],[.07,.05],RENDER,SH,10) for q in(-1,1) for z in(-.60,.34)]; soft(k,(0,.94,-.14),(2.80,.30,1.34),SH,.35,m=8); ring(k,(0,.98,-.14),1.30,.014,LIME,rz=.62); k.box((0,.05,-.70),(2.4,.90,.06),RENDER,GL,tag=WINDOW)
    for q in(-1,0,1): [k.tube([(q*.80+w*.36,.05,-.66),(q*.80+w*.36,.62,-.40),(q*.80+w*.36,.62,.10)],[.03]*3,RENDER,MID,7) for w in((-1,1) if q==0 else (q,))]; k.box((q*.80,.05,-.42),(.52,.16,.26),RENDER,(.70,.62,.36)); disc(k,(q*.80,1.24,-.14),.10,.05,LIME,tag=GLOW)
    leaf(k,(-.7,1.34,-.14),.6,.9,.2,.2); leaf(k,(.7,1.34,-.14),.6,.9,.2,-.2); soft(k,(1.12,.05,.62),(.40,.26,.34),(.84,.74,.40),.35,n=16,m=6); k.tube([(-1.16,.05,.62),(-1.16,.26,.62)],[.13,.15],RENDER,(.55,.80,.92),14); mast(k,(0,-.14),1.24,.5,LIME)
@model('a4jail',935)
def _(k):      # the bars are light. Do not lean on the bars
    pad(k,2.90,1.90); c=(-.58,.08,-.20); s=(1.52,1.14,1.18); soft(k,c,s,(.86,.89,.94),.34); visor(k,c,s,.60,.22,.34); k.box((-.58,.98,.375),(1.10,.10,.03),RENDER,(.20,.45,1.0),tag=GLOW); gate(k,(-.58,.05,.42),.38,.70,(.35,.55,1.0))
    x,z=(.76,-.20); disc(k,(x,.03,z),.56,.10,DK); disc(k,(x,1.10,z),.60,.14,DK); [k.tube([(x+C(a)*.48,.12,z+Sn(a)*.48),(x+C(a)*.48,1.12,z+Sn(a)*.48)],[.014,.014],RENDER,(1,.25,.20),5,tag=GLOW) for a in[T*i/16 for i in range(16)]]; k.box((x,.13,z-.18),(.60,.14,.22),RENDER,MID)
    k.tube([(-.58,1.20,-.2),(-.58,1.34,-.2)],[.10,.07],RENDER,(.20,.45,1.0),14,tag=GLOW); hover(k,(.72,.66),(.94,.96,.98),math.pi/2); k.box((.72,.44,.66),(.10,.035,.24),RENDER,(.2,.45,1.0),tag=GLOW); plant(k,(-1.24,.74),.22,.10); mast(k,(-1.0,-.4),1.1,.5,(.3,.5,1))
@model('a4inn',936)
def _(k):      # eleven strangers in eleven drawers
    pad(k,2.90,1.88); soft(k,(-.10,.05,-.24),(2.50,2.56,1.10),(.24,.27,.32),.22,n=28,m=10); z=.30
    for j in range(3):
        for i in range(4): x=-.96+i*.575; y=.78+j*.58; k.tube([(x,y,z-.10),(x,y,z+.12)],[.235,.225],RENDER,SH,18); k.tube([(x,y,z+.118),(x,y,z+.13)],[.175,.175],RENDER,(SUN,GL,PINK,(1.0,.80,.50))[(i*2+j*3)%4],18,tag=WINDOW)
    gate(k,(-.10,.04,.40),.44,.46,PINK); k.box((-.10,2.60,-.10),(1.5,.03,.03),RENDER,PINK,tag=GLOW); sign_(k,(-.10,2.66,-.10),2.0,PINK,'star'); hover(k,(.98,.70),(.62,.30,.62),math.pi/2); [plant(k,(x,.74)) for x in(-1.20,-.92)]; mast(k,(.9,-.3),2.6,.4)
@model('a4pub',937)
def _(k):      # a small moon with a bar in it
    pad(k,2.86,1.88); k.blob((-.50,.86,-.18),(.84,.80,.76),RENDER,(.80,.78,.74),3,.02,5); [k.blob((-.50+C(a)*.80*C(b),.86+.76*Sn(b),-.18+Sn(a)*.72*C(b)),(r,r,r),RENDER,(.60,.58,.55),2,0) for a,b,r in((2.6,.5,.10),(3.6,.2,.13),(.6,.75,.09),(4.9,.6,.11),(2.0,.9,.07))]; k.tube([(-.50,.62,.50),(-.50,.62,.60)],[.34,.32],RENDER,DK,24); k.tube([(-.50,.62,.59),(-.50,.62,.61)],[.27,.27],RENDER,AMBER,24,tag=WINDOW)
    [k.tube([(-.50+C(i*T/36)*1.06,.92+.20*C(i*T/36),-.18+Sn(i*T/36)*.96*.72) for i in range(37)],[.022]*37,RENDER,(SUN,PINK)[f],6,False,tag=GLOW) for f in(0,)]; c=(.72,.06,-.24); s=(1.10,.86,1.06); soft(k,c,s,SH,.4); visor(k,c,s,.40,.26,.4,AMBER); gate(k,(.66,.04,.34),.36,.62,SUN); sign_(k,(.72,1.10,-.10),2.2,AMBER,'mug'); k.tube([(.72,.9,-.1),(.72,1.12,-.1)],[.016]*2,METAL,(.7,.74,.8),6)
    [(k.tube([(x,.02,.74),(x,.34,.74)],[.03,.03],METAL,(.75,.78,.84),8),disc(k,(x,.32,.74),.17,.03,(.86,.88,.92)),mug(k,(x,.35,.74),.8)) for x in(.10,1.18)]
@model('a4gym',938)
def _(k):      # the weights do not weigh anything. They still charge
    pad(k,2.92,1.80); x,z=(-.30,-.14); lathe_(k,(x,0,z),((.98,0),(1.02,.08),(1.02,.26),(.96,.32)),SH,n=32) if 0 else None; soft(k,(x,.02,z),(2.10,.42,1.50),SH,.6,m=8); k.grid(lambda u,v:(x+C(u*T)*.98*C(v*math.pi/2),.34+.98*Sn(v*math.pi/2),z-Sn(u*T)*.68*C(v*math.pi/2)),28,9,RENDER,(.18,.36,.46),lambda u,v:(u*5,v*1.5),tag=WINDOW)
    for i in range(7): a=i*T/7+.2; k.tube([(x+C(a)*.99*C(t*math.pi/2),.34+.985*Sn(t*math.pi/2),z+Sn(a)*.69*C(t*math.pi/2)) for t in(0,.2,.4,.6,.8,1)],[.022]*6,RENDER,SH,6)
    ring(k,(x,.34,z),1.0,.016,LIME,rz=.70); lathe_(k,(x,1.30,z),((.16,0),(.18,.04),(.04,.10)),SH); gate(k,(x,.03,z+.80),.38,.60,LIME); soft(k,(1.02,.04,-.18),(.74,.90,.98),(.62,.80,.40),.42); visor(k,(1.02,.04,-.18),(.74,.90,.98),.42,.24,.42); sign_(k,(1.02,1.12,-.10),2.2,LIME,'bell'); k.tube([(1.02,.9,-.1),(1.02,1.28,-.1)],[.014]*2,METAL,(.7,.74,.8),6); plant(k,(1.20,.68),.22,.10); plant(k,(.86,.72))
def salon(k,col,shell,what):
    pad(k,1.86,1.86); c=(0,.06,-.14); s=(1.56,.98,1.18); soft(k,c,s,shell,.46); k.tube([(-.36,.56,.38),(-.36,.56,.47)],[.30,.29],RENDER,SH,22); k.tube([(-.36,.56,.465),(-.36,.56,.48)],[.24,.24],RENDER,(1.0,.82,.66),22,tag=WINDOW); gate(k,(.32,.04,.46),.32,.62,col); ring(k,(0,.10,-.14),.70,.016,col,rz=.56)
@model('a4beauty',939)
def _(k): salon(k,PINK,(.96,.86,.88),0); sign_(k,(0,1.24,-.06),3.0,PINK,'lips'); [k.tube([(q*.10,.98,-.06),(q*.10,1.36,-.06)],[.014]*2,METAL,(.7,.74,.8),6) for q in(-1,1)]; [plant(k,(q*.76,.74),.24,.11,(.86,.44,.56)) for q in(-1,1)]; leaf(k,(-.44,1.12,-.3),.36,.5,.25,.2)
@model('a4barber',940)
def _(k): salon(k,(.45,.65,1.0),(.72,.78,.86),0); disc(k,(0,1.00,-.10),.10,.06,DK); sign_(k,(0,1.06,-.10),1.35,CY,'pole'); disc(k,(0,1.70,-.10),.09,.06,DK); [plant(k,(q*.76,.74),.24,.11) for q in(-1,1)]; [k.tube([(.62,.60,.1),(.80,.66,.42),(.70,.60,.62)],[.02,.018,.012],METAL,(.8,.84,.9),7)]
@model('follyz',941)
def _(k):      # a storey that does not quite touch the one underneath
    k.tube([(0,0,0),(0,1.2,0)],[.50,.50],RENDER,(.22,.40,.62),28,tag=WINDOW); [soft(k,(0,y,0),(w,.22,w),SH,.55,m=8,n=36) for y,w in((0,2.0),(.46,1.86),(.98,2.04))]; [ring(k,(0,y,0),r,.02,c) for y,r,c in((.34,.62,CY),(.82,.62,PINK))]; [k.tube([(C(a)*.80,.10,Sn(a)*.80),(C(a+.5)*.90,.60,Sn(a+.5)*.90),(C(a+1.0)*.80,1.12,Sn(a+1.0)*.80)],[.045,.035,.045],RENDER,SH,8) for a in[T*i/6 for i in range(6)]]; [k.blob((C(a)*.86,.72,Sn(a)*.86),(.08,.06,.08),THATCH,GR,1,.3,flat=True) for a in[T*i/9 for i in range(9)]]
# ------------------------------------------------------------------ things that go about
@model('a4hearse',950)
def _(k):      # goes up at the end, for a joke
    k.grid(lambda u,v:(.34*P_(C(u*T),.55)*P_(C((v-.5)*math.pi),.7),.28+.13*P_(Sn((v-.5)*math.pi),.8),-1.04*P_(Sn(u*T),.6)*P_(C((v-.5)*math.pi),.7)),30,8,RENDER,(.05,.05,.06)); ring(k,(0,.27,0),.345,.010,(.75,.78,.95),rz=1.02)
    k.grid(lambda u,v:(.26*C(u*T)*C(v*math.pi/2),.37+.20*Sn(v*math.pi/2),.40-.30*Sn(u*T)*C(v*math.pi/2)),18,5,RENDER,(.10,.13,.17)); k.box((0,.395,-.50),(.42,.02,1.02),RENDER,(.16,.16,.18)); [k.tube([(q*.24,.39,-.98),(q*.24,.68,-.80),(q*.24,.68,-.2),(q*.24,.44,.12)],[.014]*4,METAL,(.85,.87,.92),6) for q in(-1,1)]
    [(k.tube([(q*.22,.20,z),(q*.22,.12,z)],[.12,.09],RENDER,DK,14),k.tube([(q*.22,.118,z),(q*.22,.10,z)],[.08,.07],RENDER,(.60,.62,1.0),14,tag=GLOW)) for q in(-1,1) for z in(-.62,.62)]; [k.box((q*.16,.29,1.0),(.10,.025,.05),RENDER,(1,.98,.92),tag=GLOW) for q in(-1,1)]
@model('coffin4',951)
def _(k): soft(k,(0,0,0),(.34,.20,1.0),(.90,.92,.95),.4,n=24,m=8); k.grid(lambda u,v:(.11*C(u*T)*C(v*math.pi/2),.15+.07*Sn(v*math.pi/2),.20-.20*Sn(u*T)*C(v*math.pi/2)),16,4,RENDER,(.14,.30,.40),tag=WINDOW); k.box((0,.196,-.20),(.03,.012,.30),RENDER,(.70,.74,1.0),tag=GLOW)
@model('weight4',952)
def _(k): bar(k,(-.40,0,0),(.40,0,0),.026,METAL,(.85,.88,.93)); [(k.blob((q*.40,0,0),(.12,.14,.14),RENDER,(.10,.14,.20),2,0),k.tube([(q*.40+C(i*T/16)*.0,C(i*T/16)*.15,Sn(i*T/16)*.15) for i in range(17)],[.012]*17,RENDER,LIME,5,False,tag=GLOW)) for q in(-1,1)]
@model('a4engine',953)
def _(k):
    R_=(.70,.07,.05); soft(k,(0,.22,-.10),(.86,.56,2.06),R_,.30,n=30); soft(k,(0,.34,.62),(.80,.62,.90),R_,.40); visor(k,(0,.34,.62),(.80,.62,.90),.62,.22,.40,(.10,.16,.20)); ring(k,(0,.44,-.10),.44,.012,(1,.95,.85),rz=1.04); [(k.tube([(q*.30,.24,z),(q*.30,.14,z)],[.16,.12],RENDER,DK,16),k.tube([(q*.30,.138,z),(q*.30,.12,z)],[.10,.09],RENDER,CY,16,tag=GLOW)) for q in(-1,1) for z in(-.74,.62)]
    [k.box((q*.16,.97,.62),(.20,.07,.12),RENDER,(.20,.45,1.0),tag=GLOW) for q in(-1,1)]; k.tube([(0,.78,-.50),(0,.90,-.50)],[.20,.16],RENDER,SH,16); k.tube([(0,.92,-.62),(0,1.02,-.20),(0,1.10,.10)],[.08,.07,.05],METAL,(.82,.86,.92),12); k.blob((0,.94,-.50),(.14,.13,.14),RENDER,SH,2,0); [k.box((q*.24,.46,1.055),(.14,.05,.03),RENDER,(1,.98,.9),tag=GLOW) for q in(-1,1)]; [k.tube([(q*.436,.34,-.70),(q*.436,.66,-.70)],[.0,.0],METAL,W,4) for q in()]
@model('hovercar0',954)
def _(k): hover(k,(0,0),(.72,.13,.10),0,0,1.15)
@model('hovercar1',955)
def _(k): hover(k,(0,0),(.14,.36,.62),0,0,1.15)
@model('hovercar2',956)
def _(k): hover(k,(0,0),(.86,.66,.20),0,0,1.15)
@model('robot',957)
def _(k):      # the body, on one wheel
    k.tube([(-.05,.13,0),(.05,.13,0)],[.13,.13],ROCK,(.10,.10,.11),18); k.tube([(-.056,.13,0),(.056,.13,0)],[.07,.07],RENDER,CY,14,tag=GLOW); [k.tube([(q*.075,.13,0),(q*.09,.30,0),(q*.05,.40,0)],[.024,.026,.03],RENDER,MID,8) for q in(-1,1)]
    k.tube([(0,.36,0),(0,.40,0),(0,.58,0),(0,.76,0),(0,.82,0)],[.08,.13,.165,.15,.06],RENDER,SH,20); k.tube([(0,.62,.130),(0,.62,.165)],[.058,.05],RENDER,SUN,14,tag=GLOW); [k.blob((q*.175,.72,0),(.05,.055,.05),RENDER,MID,2,0) for q in(-1,1)]; k.tube([(0,.80,0),(0,.90,0)],[.035,.035],METAL,(.7,.73,.8),8); k.box((0,.46,-.17),(.18,.22,.08),RENDER,COP); [k.tube([(q*.05,.45,-.18),(q*.05,.41,-.18)],[.02,.026],RENDER,DK,8) for q in(-1,1)]
@model('robothead',958)
def _(k): soft(k,(0,0,0),(.27,.21,.23),SH,.55,n=22,m=9); soft(k,(0,.045,.045),(.225,.115,.16),DK,.5,n=20,m=7); [k.blob((q*.05,.105,.123),(.022,.028,.012),RENDER,CY,1,0,tag=GLOW) for q in(-1,1)]; k.tube([(0,.20,0),(.02,.31,-.01)],[.008,.006],METAL,(.7,.73,.8),5); k.blob((.02,.325,-.01),(.022,.022,.022),RENDER,(1,.35,.3),1,0,tag=GLOW)
@model('robotarm',959)
def _(k): k.tube([(0,0,0),(0,-.17,.01)],[.026,.022],RENDER,SH,8); k.blob((0,-.18,.01),(.03,.03,.03),RENDER,MID,1,0); k.tube([(0,-.18,.01),(0,-.33,.07)],[.024,.02],RENDER,SH,8); [k.tube([(q*.01,-.33,.07),(q*.04,-.37,.085),(q*.018,-.41,.10)],[.012,.012,.006],METAL,(.6,.63,.7),6) for q in(-1,1)]
@model('tray',960)
def _(k): k.tube([(0,0,0),(0,.015,0)],[.15,.16],METAL,(.86,.88,.93),18); k.tube([(-.05,.015,0),(-.05,.085,0)],[.034,.04],RENDER,(.95,.95,.98),12); k.blob((.06,.04,.02),(.055,.035,.045),RENDER,(.80,.52,.26),2,.05)
@model('jetpack',961)
def _(k):      # for a cow
    k.box((0,-.04,0),(.40,.05,.10),LEATHER,(.36,.20,.12)); [(k.tube([(q*.16,.02,-.20),(q*.16,.02,.16),(q*.16,.02,.26)],[.075,.085,.02],RENDER,(.80,.16,.10),14),k.tube([(q*.16,.02,-.20),(q*.16,.02,-.27)],[.05,.075],METAL,(.6,.63,.7),14),k.tube([(q*.16,.02,-.26),(q*.16,.02,-.265)],[.06,.06],RENDER,SUN,14,tag=GLOW)) for q in(-1,1)]; [k.tube([(q*.16,.09,-.05),(q*.30,.10,-.16)],[.012,.006],RENDER,SH,5) for q in(-1,1)]
@model('jetflame',962)
def _(k): [k.tube([(q*.16,.02,-.27),(q*.16,.0,-.36),(q*.16,-.04,-.62)],[.055,.05,.004],RENDER,((1,.62,.20),(.55,.85,1.0))[f],10,tag=GLOW) for q in(-1,1) for f in(0,)]
export(O,'assets/mesh/future.glb'); print(sum(len(o.data.polygons) for o in O))
