"""The cemetery, the flower bed and the garden, without the flowers: flora.gd grows those. python tools/art/garden.py"""
import sys,os; sys.path.insert(0,os.path.dirname(__file__)); src=open(os.path.join(os.path.dirname(__file__),'trees.py')).read(); exec(src[:src.index('def broad(')])
fresh()
def edge(k,a,b,w=.085,h=.09):      # a row of set stones
    a,b=V(a),V(b); n=max(2,round((b-a).length/.15)); d=(b-a)/n; t=math.atan2(-d.z,d.x)
    for i in range(n): c=a+d*(i+.5); q=k.r.uniform(.78,1.08); k.m=Matrix.Translation(c)@Matrix.Rotation(t+k.r.uniform(-.06,.06),4,'Y'); k.box((0,0,0),(d.length*.94,h*k.r.uniform(.8,1.2),w),STONE,(q,q,q*.96),jit=.010)
    k.m=Matrix()
def soil(k,x,z,a,b): k.grid(lambda u,v:(x+(u-.5)*a,.03+.05*math.sin(u*math.pi)**.5*math.sin(v*math.pi)**.5+k.r.uniform(-.008,.008),z-(v-.5)*b),7,7,MUD,(.46,.38,.33))
def bed(k,x,z,a,b): soil(k,x,z,a,b); p=[(x-a/2,0,z+b/2),(x+a/2,0,z+b/2),(x+a/2,0,z-b/2),(x-a/2,0,z-b/2)]; [edge(k,p[i],p[(i+1)%4]) for i in range(4)]
k=Kit(3); bed(k,0,0,.86,.86); O.append(k.finish('flowers'))
k=Kit(5); r=k.r
for x in(-1,1):
    for z in(-1,1): bed(k,x*.76,z*.76,.90,.90)
for i in range(-6,7):      # stepping stones both ways
    for f in((0,i*.215),(i*.215,0)):
        if abs(i)<2 and f[0] and i or abs(i)<2: continue
        q=r.uniform(.85,1.1); k.m=Matrix.Translation((f[0]+r.uniform(-.02,.02),0,f[1]+r.uniform(-.02,.02)))@Matrix.Rotation(r.uniform(-.2,.2),4,'Y'); k.box((0,-.01,0),(.36 if f[0]==0 else .19,.035,.19 if f[0]==0 else .36),STONE,(q,q*.98,q*.93),jit=.012,n=2)
k.m=Matrix(); k.tube([(0,-.01,0),(0,.02,0)],[.36,.35],STONE,(.92,.90,.86),14)
k.tube([(0,0,0),(0,.05,0),(0,.09,0),(0,.36,0),(0,.42,0)],[.15,.145,.075,.060,.11],STONE,(1.05,1.03,.98),12); k.tube([(0,.42,0),(0,.47,0),(0,.52,0)],[.12,.23,.26],STONE,(1.08,1.06,1.0),16); k.tube([(0,.515,0),(0,.522,0)],[.225,.225],MUD,(.14,.24,.30),16)      # bird bath
k.beam((-.36,.20,-1.16),(.36,.20,-1.16),.17,.035); [k.beam((x,0,z),(x,.20,z),.045) for x in(-.30,.30) for z in(-1.10,-1.22)]; [k.beam((x,.20,-1.24),(x,.44,-1.27),.04) for x in(-.30,.30)]; k.beam((-.36,.40,-1.265),(.36,.40,-1.265),.03,.09)
for x in(-.27,.27): k.beam((x,0,1.36),(x,1.02,1.36),.055)      # the arch you walk in under
pts=[(-.27*math.cos(a),1.0+.20*math.sin(a),1.36) for a in [i*math.pi/6 for i in range(7)]]; [k.beam(pts[i],pts[i+1],.045) for i in range(6)]
H_=[((-1.38,-1.38),(1.38,-1.38)),((-1.38,-1.30),(-1.38,1.36)),((1.38,-1.30),(1.38,1.36)),((-1.30,1.36),(-.36,1.36)),((.36,1.36),(1.30,1.36))]
for a,b in H_: k.box(((a[0]+b[0])/2,0,(a[1]+b[1])/2),(abs(a[0]-b[0])+.17,.36,abs(a[1]-b[1])+.17),THATCH,(.10,.16,.07),n=3,jit=.02)      # dark inside
O.append(k.finish('garden')); L=[]; r=random.Random(8)
def hedge(a,b,h=.40,w=.13):
    a,b=V(a),V(b); n=int((b-a).length*78); d=(b-a).normalized(); s=V((-d.z,0,d.x))
    for i in range(n):
        t=r.random(); q=r.choice((0,1,2)); up=r.uniform(.05,h); f=[s,-s,V((0,1,0))][q]; c=a.lerp(b,t)+(f*w+V((0,up,0)) if q<2 else V((0,h,0))+s*r.uniform(-w,w)); f=(f+V((r.gauss(0,.35),r.gauss(0,.2)+.15,r.gauss(0,.35)))).normalized()
        x=f.cross(V((0,1,0))) if abs(f.y)<.9 else V((1,0,0)); x.normalize(); y=x.cross(f); e=r.uniform(-1.5,1.5); x,y=x*math.cos(e)+y*math.sin(e),y*math.cos(e)-x*math.sin(e); m=r.uniform(.085,.12); card(L,c,x*m,y*m,r.choice((0,1,2,3)),(.42+.62*(c.y/h))*r.uniform(.85,1.08),1,f,r.random())
for a,b in H_: hedge((a[0],0,a[1]),(b[0],0,b[1]))
for i in range(46):      # climbing over the arch
    a=r.random()*math.pi*1.9-math.pi*.45; p=V((-.27*math.cos(a),1.0+.20*math.sin(a),1.36)) if 0<=a<=math.pi else V(((-.27 if a<0 else .27),r.uniform(.1,1.0),1.36)); f=V((r.gauss(0,1),r.gauss(0,1)+.3,r.gauss(0,1)+.6)).normalized(); x=f.cross(V((0,1,0))).normalized(); y=x.cross(f); m=r.uniform(.06,.085); card(L,p+f*.05,x*m,y*m,r.choice((0,1,2)),r.uniform(.75,1.05),1,f,r.random())
leaves('garden_leaf',L,None,.2)
# --- the cemetery, 4 by 3: a dry stone wall, a roofed gate at the front, a tall cross at the back
k=Kit(21); r=k.r
def wall(a,b,h=.30,w=.15):
    a,b=V(a),V(b); L_=(b-a).length; d=(b-a)/L_; t=math.atan2(-d.z,d.x)
    for row in range(3):
        n=max(1,round(L_/.24))
        for i in range(n): p=a+d*(L_*(i+.5+.4*(row%2-.5))/n); q=r.uniform(.70,1.02); k.m=Matrix.Translation((p.x,row*h/3,p.z))@Matrix.Rotation(t+r.uniform(-.05,.05),4,'Y'); k.box((0,0,0),(L_/n*.96,h/3*r.uniform(.96,1.12),w*r.uniform(.85,1.1)),STONE,(q,q,q*.96),jit=.012)
    k.m=Matrix()
wall((-1.9,0,-1.4),(1.9,0,-1.4)); wall((-1.9,0,-1.4),(-1.9,0,1.4)); wall((1.9,0,-1.4),(1.9,0,1.4)); wall((-1.9,0,1.4),(.08,0,1.4)); wall((.92,0,1.4),(1.9,0,1.4))
for x in(.12,.88):
    for z in(1.22,1.58): k.beam((x,0,z),(x,.92,z),.07,seg=2)
    k.beam((x,.92,1.14),(x,.92,1.66),.065)
k.beam((.02,.95,1.22),(.98,.95,1.22),.06); k.beam((.02,.95,1.58),(.98,.95,1.58),.06)
for s in(-1,1): k.face([(-.02,.93,1.40+s*.36),(1.02,.93,1.40+s*.36),(1.02,1.27,1.40),(-.02,1.27,1.40)][::s],SLATE,(.9,.92,.95)); k.face([(-.02,.91,1.40+s*.36),(1.02,.91,1.40+s*.36),(1.02,1.25,1.40),(-.02,1.25,1.40)][::-s],BOARDS,(.5,.45,.4))
k.beam((-.03,1.27,1.40),(1.03,1.27,1.40),.06)
for i in range(5): q=r.uniform(.8,1.05); k.box((.5+r.uniform(-.04,.04),-.01,1.42-i*.24),(.42,.03,.20),STONE,(q,q,q*.95),jit=.015)
k.box((0,0,-1.02),(.42,.10,.30),ROCK,(.9,.9,.88),n=2,jit=.01); k.box((0,.10,-1.02),(.28,.10,.20),ROCK,(.95,.95,.92),n=2,jit=.01); k.box((0,.20,-1.02),(.10,.86,.08),ROCK,(1,1,.97),n=3,jit=.006,taper=.85); k.box((0,.72,-1.02),(.42,.095,.075),ROCK,(1,1,.97),n=2,jit=.006)
O.append(k.finish('cemetery'))
# --- headstones, all a bit different, each with its mound
def mound(k): k.blob((0,-.02,.30),(.17,.10,.34),MUD,(.80,.76,.70),2,.2)
k=Kit(31); mound(k); k.box((0,0,0),(.27,.34,.07),ROCK,(.9,.92,.88),n=3,jit=.01); k.blob((0,.34,0),(.135,.09,.035),ROCK,(.9,.92,.88),2,.05); O.append(k.finish('tomb0'))
k=Kit(32); mound(k); k.box((0,0,0),(.09,.50,.07),ROCK,(.95,.95,.90),n=2,jit=.01); k.box((0,.28,0),(.30,.09,.065),ROCK,(.95,.95,.90),n=2,jit=.01); O.append(k.finish('tomb1'))
k=Kit(33); mound(k); k.m=Matrix.Rotation(.10,4,'Z'); k.box((0,-.02,0),(.24,.44,.07),ROCK,(.80,.82,.78),n=3,jit=.016,taper=.9); k.m=Matrix(); O.append(k.finish('tomb2'))
k=Kit(34); mound(k); k.beam((0,0,0),(0,.46,0),.055); k.beam((-.14,.32,.01),(.14,.32,.01),.05); O.append(k.finish('tomb3'))
# --- somebody wrapped up in a sheet, tied in three places
k=Kit(35); T_=(.80,.75,.66); pts=[(-.52,.10,0),(-.46,.12,0),(-.36,.125,0),(-.28,.12,0),(-.05,.13,0),(.22,.12,0),(.44,.10,0),(.55,.09,0)]; k.tube(pts,[.03,.085,.095,.080,.135,.115,.070,.035],CLOTH,T_,12,True,.05)
for i,q in((3,.088),(4,.140),(5,.122)): k.tube([(pts[i][0]-.012,pts[i][1],0),(pts[i][0]+.012,pts[i][1],0)],[q,q],CLOTH,(.42,.34,.22),12)
O.append(k.finish('shroud'))
# --- the undertaker's things: a tall hat with a band, and a handcart he pushes ahead of him, handles at the back
k=Kit(41); B_=(.10,.10,.11); k.tube([(0,0,0),(0,.012,0)],[.185,.18],CLOTH,B_,18); k.tube([(0,.012,0),(0,.10,0),(0,.235,0),(0,.245,0)],[.112,.106,.120,.114],CLOTH,B_,18); k.tube([(0,.014,0),(0,.05,0)],[.1155,.1135],CLOTH,(.34,.32,.33),18,False); O.append(k.finish('tallhat'))
def wheel(k,x,z,r=.21):
    k.tube([(x,r+math.cos(i*math.tau/16)*r,z+math.sin(i*math.tau/16)*r) for i in range(17)],[.022]*17,TIMBER,(.55,.50,.46),5,False)
    for i in range(6): a=i*math.tau/6; k.beam((x,r,z),(x,r+math.cos(a)*r,z+math.sin(a)*r),.022,jit=.001)
    k.tube([(x-.04,r,z),(x+.04,r,z)],[.036,.036],TIMBER,(.5,.48,.45),7)
k=Kit(42)
for x in(-.31,.31): wheel(k,x,.0)
k.beam((-.31,.21,0),(.31,.21,0),.035)
for x in(-.20,.20): k.beam((x,.33,.62),(x,.35,-.42),.035,seg=2); k.beam((x,.35,-.40),(x*.95,.47,-.74),.033); k.beam((x,.33,-.50),(x,.03,-.46),.032)
for i in range(5): q=r.uniform(.42,.60); k.box((-.18+i*.09,.355,.06),(.085,.025,1.08),BOARDS,(q,q*.92,q*.85),n=2,jit=.004)
for x in(-.235,.235): k.box((x,.36,.06),(.022,.10,1.08),BOARDS,(.42,.37,.34),n=3,jit=.004)
k.box((0,.36,.61),(.48,.10,.022),BOARDS,(.42,.37,.34),n=2,jit=.004)
O.append(k.finish('handcart')); export(O,'assets/mesh/garden.glb')
