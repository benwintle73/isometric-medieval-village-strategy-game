"""What people do to their houses when they come into money: r, a room on the side, and s, another floor as well. python tools/art/homes.py"""
import os,re
D_=os.path.dirname(os.path.abspath(__file__)); src=lambda f:open(os.path.join(D_,f)).read().replace('__file__',repr(os.path.join(D_,f)))
def parts(f):      # the tools out of another file, without the models it makes
    s=src(f).split('\nfresh()'); return s[0]
GOLD=(.95,.70,.28); PINK=(.86,.42,.55)
exec(parts('buildings.py')); exec(parts('ages.py'))
def glaze(k,p,w,h,n=2,side=False,rows=1): pane(k,p,w,h,side,(.16,.17,.19),(n,rows-1),None,False,(.20,.28,.34))
for l in re.findall(r"^(?:HIDE|REDX|GOLD|PINK|def (?:mud|jars|palm|frieze|dark|awn|tent|fire|tusk|skull|boulders|hay)\b).*(?:\n    .*)*",src('more.py'),re.M): exec(l)
O=[]; fresh()
# ---- thatch. A cross wing with its own door, then the whole house goes up a floor
def cottage(k,i,up):
    global doorway
    t=((1,1,1),(1.0,.88,.76))[i]; th=((1,1,1),(.90,.86,.80))[i]; H=1.98 if up else 1.10
    at(k,(.24,0,-.10)); frame_house(k,1.26,1.20,H,.74,tint=t,th=th,over=.18,door=-.28,wins=(.30,) if not up else (),side=not up)
    if up:
        z=.615; k.beam((-.67,1.06,z),(.67,1.06,z),.10,seg=2); k.beam((.645,1.06,-.6),(.645,1.06,.6),.10,seg=2)
        window(k,(.30,.50,z)); window(k,(.30,1.34,z)); window(k,(-.28,1.34,z)); window(k,(.645,.50,.03),True); window(k,(.645,1.34,.03),True)
        k.box((.30,.42,z+.10),(.34,.07,.10),BOARDS,(.8,.7,.6)); [k.blob((.18+j*.08,.51,z+.10),(.045,.05,.045),CLOTH,[(.45,.16,.14),(.62,.52,.2),(.30,.38,.17)][j%3],1) for j in range(4)]
    chimney(k,(-.30,-.28),H-.1,H+.98); at(k,(-.60,0,.06),-math.pi/2)
    keep=doorway; doorway=lambda *a,**q:None; frame_house(k,1.24,.68,.96,.50,tint=t,th=th,over=.10,door=9,wins=(),side=False); doorway=keep; at(k,(-.60,0,.06)); window(k,(0,.44,.63)); at(k,(0,0,0))
    barrel(k,(.92,0,.72),.9) if i==0 else logs(k,(.62,0,.82),2,.42)
def two(n,f,seed):
    for up in (0,1): model(n+'rs'[up]+'0',seed+up)(lambda k:f(k,0,up)); model(n+'rs'[up],seed+up+2)(lambda k:f(k,1,up))
two('hut',cottage,401)
# ---- brick
def brick(k,i,up):
    layer,t,roof,rt,dc=((BRICK,(1.05,1,.98),SLATE,(1,1,1.03),(.10,.20,.30)),(PALE,(1.0,.88,.66),TILE,(1,1,1),(.32,.08,.07)))[i]; trim=(.93,.90,.82); H=2.24 if up else 1.52
    k.box((0,0,0),(1.86,.10,1.34),STONE,(.92,.92,.9)); c=(.26,-.06); gable(k,1.24,1.16,H,.50,layer,t,roof,rt,c=c); [band(k,1.24,1.16,y,.045,trim,c=c) for y in ((.80,1.50) if up else (.80,))]; band(k,1.24,1.16,H-.06,.06,trim,out=.05,c=c); z=.53
    door(k,(.26,.08,z),col=dc)
    for f in range(3 if up else 2):
        y=(.26,.95,1.62)[f]; [pane(k,(.26+x,y,z-.005),.22,.38) for x in ((-.40,.40) if f==0 else (-.40,0,.40))]; [pane(k,(.88,y,q),.22,.38,True) for q in (-.32,.20)]
    [stack(k,(.26+s*.46,-.06),H+.16,H+.80,.20,layer,t) for s in (-1,1)]
    at(k,(-.62,0,.02),math.pi/2); gable(k,1.24,.60,1.00,.36,layer,t,roof,rt,over=.07); at(k,(0,0,0)); band(k,.60,1.24,.94,.05,trim,c=(-.62,.02),out=.02); pane(k,(-.62,.28,.645),.30,.46,bars=(2,2))
    [bush(k,(x,.82),.11) for x in (-.80,-.44,.66)] if i==0 else paling(k,(.52,0,.90),(.94,0,.90),4)
two('a1hut',brick,411)
# ---- soot
def sooty(k,i,up):
    layer,t,trim,dc=((BRICK,(.86,.80,.80),(.95,.88,.70),(.08,.22,.14)),(PALE,(.84,.68,.46),(.62,.26,.20),(.10,.12,.30)))[i]; H=2.60 if up else 1.86; c=(.22,-.04); z=.545
    gable(k,1.36,1.16,H,.56,layer,t,SLATE,(.86,.88,.95),c=c); band(k,1.36,1.16,0,.14,(.8,.78,.74),STONE,c=c); [band(k,1.36,1.16,y,.05,trim,c=c,out=.015) for y in (.62,1.06,1.50,2.20) if y<H]; band(k,1.36,1.16,H-.06,.08,trim,out=.06,c=c)
    [stack(k,(.22+s*.52,-.04),H+.20,H+.92,.22,layer,t,3) for s in (-1,1)]
    for s in (-1,1):
        x=.22+s*.42; k.box((x,.10,z+.06),(.40,.78,.18),layer,t); pane(k,(x,.30,z+.155),.28,.46,bars=(1,1)); k.box((x,.88,z+.07),(.48,.05,.26),RENDER,trim); [pane(k,(x,y,z),.26,.42,bars=(1,1)) for y in ((1.18,1.92) if up else (1.18,))]
    door(k,(.22,.12,z+.01),.24,.68,dc,frame=trim,step=False); k.box((.22,0,z+.10),(.36,.11,.22),STONE,(.92,.9,.88)); [pane(k,(.22,y,z),.18,.42,bars=(0,1)) for y in ((1.18,1.92) if up else (1.18,))]; [pane(k,(.905,y,.08),.24,.42,True) for y in ((.34,1.18,1.92) if up else (.34,1.18))]
    # a conservatory if you please, or a shop for the hat
    k.box((-.70,0,-.10),(.48,.30,1.0),layer,t); [bar(k,(-.94+j*.16,.30,.40),(-.94+j*.16,.92,.40),.03,ROCK,IRON) for j in range(4)]; k.box((-.70,.30,-.10),(.45,.62,.97),RENDER,GLASS,tag=WINDOW); [bar(k,(-.94,.30,-.60+j*.25),(-.94,.92,-.60+j*.25),.03,ROCK,IRON) for j in range(5)]; k.box((-.70,.92,-.10),(.52,.05,1.04),RENDER,trim); at(k,(-.70,.97,-.10),math.pi/2); k.slates(1.02,.50,.20,0,METAL,.03,(.62,.66,.64),nx=2,nz=2); at(k,(0,0,0))
    rail(k,(-.94,0,.93),(-.10,0,.93)); rail(k,(.54,0,.93),(.94,0,.93))
two('a2hut',sooty,421)
# ---- glass
def flash(k,i,up):
    k.box((0,0,0),(1.90,.05,1.90),PAVE); wall,clad=(((1,1,1),(1.35,.92,.60)),((.93,.94,.95),(.62,.60,.58)))[i]
    flat(k,1.12,1.0,1.36,RENDER,wall,(.30,-.14)); glaze(k,(.30,.12,.545),.94,.74,3); flat(k,.62,.86,1.10,PALE if i else BOARDS,(.82,.48,.36) if i else clad,(-.60,-.20)); glaze(k,(-.60,.14,.355),.44,.50,2)
    if up: flat(k,1.30,.84,1.16,RENDER,wall,(.18,-.22),1.04); k.box((.18,1.06,.365),(1.28,.78,.03),BOARDS if not i else PALE,clad if not i else (.82,.48,.36)); glaze(k,(.18,1.20,.385),1.0,.48,3); glaze(k,(.835,1.20,-.24),.60,.46,1,True); y=1.92; k.box((-.10,1.90,-.30),(.66,.46,.70),RENDER,(.24,.26,.30)); glaze(k,(-.10,1.98,.055),.54,.30,2); band(k,.66,.70,2.34,.05,W,c=(-.10,-.30)); sun(k,(.52,1.99,-.25),.42,.5,.3)
    else: sun(k,(.12,1.10,-.25)); sun(k,(.62,1.10,-.25),.36)
    [bar(k,(-.90+j*.12,.92,.33),(-.90+j*.12,1.10,.33),.012,ROCK,(.75,.77,.8)) for j in range(6)]; bar(k,(-.92,1.10,.33),(-.28,1.10,.33),.02,ROCK,(.8,.82,.85))
    car(k,(-.60,.46),((.10,.22,.42),(.62,.09,.07))[i]); [bush(k,(x,.82),.10) for x in (.10,.32,.54,.76)]
two('a3hut',flash,431)
# ---- furs: a second tent, and then a tent on stilts, which is a very bad idea
@model('chutr',441)
def _(k): tent(k,(.28,-.18),.66,1.50,9,1); tent(k,(-.52,-.02),.46,.92,8,2); fire(k,(.10,.74),.8); tusk(k,(-.10,0,.52),.70,-1); boulders(k,((.86,.60,.10),))
@model('chuts',442)
def _(k): tent(k,(.30,-.14),.64,1.10,9,1); tent(k,(-.54,.02),.44,.84,8,2); [k.beam((.30+a*.50,0,-.30+b*.42),(.30+a*.38,1.30,-.30+b*.32),.09,layer=BARK) for a in (-1,1) for b in (-1,1)]; [k.box((-.18+j*.12,1.28,-.30),(.115,.05,.96),BOARDS,(k.r.uniform(.6,.85),)*3,jit=.01) for j in range(9)]; keep=k.m; k.m=Matrix.Translation((.30,1.32,-.30)); tent(k,(0,0),.46,.92,8,3); k.m=keep; [k.beam((x,0,.52),(x,1.30,.20),.04,layer=BARK) for x in (.06,.26)]; [k.beam((.04,.20+j*.22,.47-j*.055),(.28,.20+j*.22,.47-j*.055),.03,layer=BARK) for j in range(5)]; fire(k,(-.20,.80),.8); skull(k,(.30,2.04,.02),.8)
# ---- mud brick
def nile(k,up):
    mud(k,1.14,1.16,1.0,c=(.28,-.14)); mud(k,.66,.96,.78,c=(-.60,-.10)); dark(k,(.10,0,.445),.32,.70); [k.box((x,.56,.442),(.16,.18,.03),MUD,(.95,.72,.40),tag=WINDOW) for x in (.46,.70)]; k.box((-.60,.40,.385),(.18,.18,.03),MUD,(.95,.72,.40),tag=WINDOW); frieze(k,-.24,.80,.88,.445)
    if up: mud(k,1.02,.94,.84,c=(.30,-.20),y=1.0); mud(k,.44,.44,.44,c=(.08,-.36),y=1.84); [k.box((x,1.34,.275),(.18,.24,.03),MUD,(.95,.72,.40),tag=WINDOW) for x in (.02,.30,.58)]; frieze(k,-.16,.76,1.70,.275); keep=k.m; k.m=Matrix.Translation((0,.78,0)); awn(k,-.86,-.36,-.50,.30,.60,(W,BLUE)); k.m=keep
    else: keep=k.m; k.m=Matrix.Translation((0,1.0,0)); awn(k,-.14,.72,-.56,.26,.66,(OCHRE,W)); k.m=keep
    palm(k,-.84,.66,1.3); jars(k,((.84,.66),(.70,.78)))
model('ehutr',443)(lambda k:nile(k,0)); model('ehuts',444)(lambda k:nile(k,1))
# ---- them from up the road
@model('camp',445)
def _(k):
    red=((.50,.16,.46),(.80,.74,.62)); 
    for x,z,r,h in ((-.80,-.40,.74,1.50),(.86,-.55,.62,1.25)): tent(k,(x,z),r,h,10,3,cols=red)
    fire(k,(.10,.55),1.2); k.beam((.05,0,-.75),(.05,2.5,-.75),.06); [k.face([(.05,2.45,-.75),(.05,1.75,-.75),(.95,2.0,-.68)][::q],CLOTH,(.52,.12,.48)) for q in (-1,1)]
    [k.beam((x,0,1.10),(x+k.r.uniform(-.05,.05),.62,1.16),.075,layer=BARK,taper=.3) for x in [-1.5+j*.17 for j in range(6)]+[.70+j*.17 for j in range(6)]]; barrel(k,(-.10,0,-.35)); barrel(k,(.20,0,-.28),.9); sack(k,(-.32,0,.05)); [k.beam((1.25+q*.10,0,.35),(1.32-q*.06,1.05,.30),.022) for q in (-1,0,1)]
export(O,'assets/mesh/homes.glb'); print(sum(len(o.data.polygons) for o in O))
