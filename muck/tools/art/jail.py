"""The jail in six ages, with a pillory out in front, and a sack marked with nothing at all. python tools/art/jail.py"""
import os
D0=os.path.dirname(os.path.abspath(__file__)); exec(open(os.path.join(D0,'pub.py')).read().split("@model('pub',501)")[0])
STEEL=(.30,.31,.34); NAVY=(.08,.13,.30)
def bars(k,p,w,h,n=5,side=False):      # a hole in the wall with somebody's hands round the bars
    x,y,z=p; f=(lambda a,b,c:(x+c,y+b,z+a)) if side else (lambda a,b,c:(x+a,y+b,z+c))
    k.box(f(0,0,.004),(.03,h,w) if side else (w,h,.03),RENDER,(.04,.04,.05))
    for i in range(n): a=-w/2+w*(i+.5)/n; bar(k,f(a,-.01,.035),f(a,h+.01,.035),.026,ROCK,STEEL)
    for b in(-.02,h+.02): bar(k,f(-w/2-.05,b,.035),f(w/2+.05,b,.035),.045,ROCK,STEEL)
def pillory(k,x,z,layer=TIMBER,col=(.78,.68,.58),post=.09):      # head and hands. Bring your own turnips
    k.box((x,0,z-.16),(.74,.05,.60),BOARDS,(.70,.58,.46)); [k.box((x+s*.32,.05,z),(post,.74,post),layer,col) for s in(-1,1)]
    for y in(.50,.61): k.box((x,y,z),(.60,.10,.05),BOARDS,(.82,.66,.48))
    [k.tube([(x+q,yy,z+.022),(x+q,yy,z+.030)],[r,r],RENDER,(.05,.04,.03),12) for q,r,yy in((-.17,.04,.607),(.17,.04,.607))]; k.box((x+.27,.60,z+.03),(.05,.07,.03),ROCK,STEEL)
    [k.blob((x+a,.03,z+b),(.035,.03,.035),RENDER,c,1,.2) for a,b,c in((-.30,.16,(.62,.10,.07)),(.12,.22,(.70,.12,.08)),(.38,.12,(.80,.62,.24)),(-.05,.30,(.62,.10,.07)))]
def plate(k,p,w,h,col,txt=W): x,y,z=p; k.box((x,y,z),(w,h,.03),RENDER,col); [k.box((x-w*.36+w*.72*(i+.5)/6,y+h*.28,z+.018),(w*.07,h*.44,.01),RENDER,txt) for i in range(6)]
@model('jail',701)
def _(k):      # a stone box with a thatched lid
    c=(-.44,-.20); k.box((c[0],0,c[1]),(1.70,1.10,1.16),STONE,(.92,.90,.86),n=8,jit=.03); k.box((c[0],1.02,c[1]),(1.82,.10,1.28),TIMBER,(.8,.7,.6)); at(k,(c[0],0,c[1])); k.thatch(2.02,1.46,.52,1.10,seed=7); at(k,(0,0,0)); z=.40
    door(k,(-.94,0,z),.34,.76,(.34,.24,.16)); [bar(k,(-.94+q*.16,.18+i*.36,z+.05),(-.94-q*.16,.18+i*.36,z+.05),.03,ROCK,STEEL) for i in range(2) for q in(1,)]; bars(k,(-.22,.38,z+.01),.62,.42); bars(k,(.42,.44,-.20),.40,.34,3,True)
    pillory(k,1.02,.56); lamp(k,(-1.36,.62),.95); barrel(k,(.52,0,.62),.8)
@model('a1jail',702)
def _(k):      # the lock-up
    c=(-.40,-.20); gable(k,1.76,1.16,1.26,.50,BRICK,(.98,.86,.80),SLATE,c=c); band(k,1.76,1.16,.98,.07,W,c=c); z=.39
    door(k,(-.90,0,z),.36,.80,NAVY); bars(k,(-.14,.34,z+.01),.66,.46,6); bars(k,(.485,.40,-.2),.46,.38,4,True); plate(k,(-.40,1.02,z+.02),.70,.17,NAVY); [stack(k,(-1.02,-.36),1.4,2.1,.24)]
    pillory(k,1.04,.56); lamp(k,(-1.30,.66),1.0)
@model('a2jail',703)
def _(k):      # a police station. It has a blue lamp and a great deal of paperwork
    c=(-.36,-.20); k.box((c[0],0,c[1]),(1.92,1.96,1.18),BRICK,(.96,.62,.52),n=6); [band(k,1.92,1.18,y,.07,(.90,.84,.70),c=c) for y in(.94,1.66)]; band(k,1.92,1.18,1.90,.12,(.90,.84,.70),c=c,out=.03); z=.40
    door(k,(-.36,0,z),.40,.82,NAVY); [bars(k,(x,.30,z+.01),.42,.44,4) for x in(-.98,.26)]; [lit(k,(x,1.12,z),.30,.42,n=(1,1)) for x in(-.98,-.36,.26)]; plate(k,(-.36,.98,z+.02),.90,.18,NAVY); [stack(k,(x,-.3),1.9,2.5,.24) for x in(-1.1,.38)]
    [(bar(k,(x,0,.66),(x,.86,.66),.045,ROCK,IRON),k.box((x,.86,.66),(.15,.20,.15),RENDER,(.20,.42,1.0),tag=WINDOW),k.box((x,1.06,.66),(.19,.04,.19),ROCK,IRON)) for x in(-.70,-.02)]
    pillory(k,1.04,.56,ROCK,IRON,.06)
@model('a3jail',704)
def _(k):      # glass, concrete, and a car
    k.box((0,0,0),(2.94,.05,1.94),PAVE,(.60,.61,.64)); flat(k,1.70,1.56,1.02,RENDER,(.90,.91,.93),(-.46,-.34)); z=.18
    k.box((-.46,.98,z+.01),(1.72,.24,.03),RENDER,(.10,.24,.58)); plate(k,(-.46,1.00,z+.03),1.0,.20,(.10,.24,.58)); k.box((-.86,.08,z+.005),(.62,.78,.02),RENDER,(.72,.84,.95),tag=WINDOW); bars(k,(.04,.34,z+.01),.50,.42,6)
    car(k,(-.62,.05,.62),(.90,.91,.94),math.pi/2); k.box((-.62,.50,.62),(.12,.05,.30),RENDER,(.20,.42,1.0),tag=WINDOW)
    k.tube([(.62,.05,-.52),(.62,2.14,-.52)],[.04,.04],METAL,(.7,.72,.76),8); k.box((.62,1.84,-.52),(.08,.24,.24),RENDER,(.20,.42,1.0),tag=WINDOW); pillory(k,1.04,.56,METAL,(.72,.74,.78),.05)
@model('cjail',705)
def _(k):      # a cage of branches, a big rock for a door, and what is left of the last one
    n=15
    for i in range(n): a=i*T/n; k.beam((-.42+C(a)*.80,0,-.20+Sn(a)*.62),(-.42+C(a)*.62,1.06+.10*(i%3),-.20+Sn(a)*.46),.075,layer=BARK)
    [k.tube([(-.42+C(a)*r,y,-.20+Sn(a)*r*.77) for a in[j*T/18 for j in range(19)]],[.03]*19,LEATHER,(.62,.44,.28),5) for y,r in((.40,.75),(.86,.68))]
    tent(k,(-.42,-.20),.60,1.50,8,1) if False else [k.beam((-1.10,1.12,-.55+i*.16),(.24,1.12,-.55+i*.16),.07,layer=BARK) for i in range(6)]
    k.blob((-.42,.34,.52),(.32,.36,.18),ROCK,(.86,.84,.80),3,.25,2); skull(k,(-1.36,.12,.62),1.1); skull(k,(.50,.95,-.60),.9); k.beam((.50,0,-.60),(.50,.95,-.60),.06,layer=BARK); pillory(k,1.04,.56,BARK,(1,.9,.8)); boulders(k,((-1.30,-.66,.15),(.44,.70,.10)))
@model('ejail',706)
def _(k):
    mud(k,1.70,1.10,1.14,c=(-.42,-.20)); z=.38; dark(k,(-.92,0,z+.005),.34,.74); bars(k,(-.20,.34,z+.01),.60,.42); bars(k,(.44,.40,-.2),.42,.36,4,True); frieze(k,-1.16,.32,.90,z+.01)
    pillory(k,1.04,.56); jars(k,((-1.34,.62),(-1.16,.74)))
model('swag',707)(lambda k:(k.blob((0,0,0),(.17,.19,.15),CLOTH,(.72,.62,.44),3,.18,3),k.tube([(0,.15,0),(0,.21,.02),(0,.27,.03)],[.075,.045,.085],CLOTH,(.66,.56,.40),9)))
export(O,'assets/mesh/jail.glb'); print(sum(len(o.data.polygons) for o in O))
