"""Photographs of seven inventions, for the moment an age changes. python tools/art/invent.py [names]"""
import bpy,math,random,sys,os
from mathutils import Vector as V, noise
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','assets','icons')
def mat(n,c,rough=.5,metal=0,var=.35,scale=6,bump=.25,emit=None,wood=False):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; N=t.nodes; L=t.links; b=N['Principled BSDF']; b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    co=N.new('ShaderNodeTexCoord'); mp=N.new('ShaderNodeMapping'); L.new(co.outputs['Object'],mp.inputs[0]); mp.inputs['Scale'].default_value=(scale*(.18 if wood else 1),scale*(1.6 if wood else 1),scale*(1.6 if wood else 1)); nz=N.new('ShaderNodeTexNoise'); nz.inputs['Detail'].default_value=9; nz.inputs['Roughness'].default_value=.65; L.new(mp.outputs[0],nz.inputs['Vector'])
    r=N.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.3; r.color_ramp.elements[1].position=.72; r.color_ramp.elements[0].color=(*[x*(1-var) for x in c],1); r.color_ramp.elements[1].color=(*[min(1,x*(1+var)) for x in c],1); L.new(nz.outputs[0],r.inputs[0]); L.new(r.outputs[0],b.inputs['Base Color'])
    bp=N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.03; L.new(nz.outputs[0],bp.inputs['Height']); L.new(bp.outputs[0],b.inputs['Normal'])
    if emit: b.inputs['Emission Color'].default_value=(*emit[:3],1); b.inputs['Emission Strength'].default_value=emit[3]
    return m
def put(o,m,bev=0,smooth=False):
    o.data.materials.append(m)
    if bev: q=o.modifiers.new('b','BEVEL'); q.width=bev; q.segments=3; q.limit_method='ANGLE'
    if smooth or bev:
        for p in o.data.polygons: p.use_smooth=True
        w=o.modifiers.new('w','EDGE_SPLIT'); w.split_angle=.6
    return o
def box(c,s,m,bev=.012,rot=(0,0,0)): bpy.ops.mesh.primitive_cube_add(size=1,location=c,rotation=rot); o=bpy.context.object; o.scale=s; bpy.ops.object.transform_apply(location=False,rotation=False); return put(o,m,bev)
def cyl(a,b,r,m,r2=None,n=48,bev=.006):
    a,b=V(a),V(b); d=b-a; bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r if r2 is None else r2,depth=d.length,location=(a+b)/2); o=bpy.context.object; o.rotation_mode='QUATERNION'; o.rotation_quaternion=V((0,0,1)).rotation_difference(d); return put(o,m,bev,True)
def ball(c,s,m,rough=0,sub=5,seed=0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1,location=c); o=bpy.context.object; o.scale=s; bpy.ops.object.transform_apply(location=False,rotation=False)
    if rough:
        for v in o.data.vertices: v.co*=1+rough*noise.noise(v.co*4/max(s)*.5+V((seed*7.1,0,0)))
    return put(o,m,0,True)
def ring(c,R,r,m,rot=(math.pi/2,0,0)): bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=64,minor_segments=16,location=c,rotation=rot); return put(bpy.context.object,m,0,True)
wood=lambda c=(.23,.12,.055),s=7:mat('wood',c,.62,0,.55,s,.5,wood=True)
iron=lambda c=(.10,.105,.115),r=.42:mat('iron',c,r,.9,.45,9,.25)
brass=lambda:mat('brass',(.62,.36,.10),.24,1,.18,8,.06)
def flame(at,h,r,seed,k=1.0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=64,radius=1,location=at); o=bpy.context.object
    for v in o.data.vertices:
        z=(v.co.z+1)/2; w=math.sin(math.pi*min(1,z**.62))**.9*(1-z*.35); a=math.atan2(v.co.y,v.co.x); w*=1+.32*noise.noise(V((math.cos(a)*1.3+seed*3,math.sin(a)*1.3,z*3.2-seed)))
        v.co=V((math.cos(a)*w*r+.22*h*z*z*noise.noise(V((seed*5.3,z*2.2,0)))*1.6,math.sin(a)*w*r*.8,z*h))
    m=bpy.data.materials.new('flame'); m.use_nodes=True; t=m.node_tree; N=t.nodes; L=t.links; N.clear(); out=N.new('ShaderNodeOutputMaterial'); mx=N.new('ShaderNodeMixShader'); tr=N.new('ShaderNodeBsdfTransparent'); em=N.new('ShaderNodeEmission'); lw=N.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value=.38
    co=N.new('ShaderNodeTexCoord'); sp=N.new('ShaderNodeSeparateXYZ'); L.new(co.outputs['Generated'],sp.inputs[0]); r_=N.new('ShaderNodeValToRGB'); e=r_.color_ramp.elements; e[0].position=0; e[0].color=(1,.50,.09,1); e[1].position=1; e[1].color=(.70,.035,.002,1); q=e.new(.38); q.color=(1,.26,.02,1); L.new(sp.outputs[2],r_.inputs[0]); L.new(r_.outputs[0],em.inputs[0]); em.inputs[1].default_value=.95*k
    nz=N.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=3.4; mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(2.4,2.4,.9); L.new(co.outputs['Generated'],mp.inputs[0]); L.new(mp.outputs[0],nz.inputs['Vector']); ma=N.new('ShaderNodeMath'); ma.operation='SUBTRACT'; ma.inputs[0].default_value=1.12; L.new(lw.outputs[1],ma.inputs[1]); mu=N.new('ShaderNodeMath'); mu.operation='MULTIPLY'; L.new(ma.outputs[0],mu.inputs[0]); L.new(nz.outputs[0],mu.inputs[1]); mv=N.new('ShaderNodeMath'); mv.operation='MULTIPLY'; mv.inputs[1].default_value=1.45; mv.use_clamp=True; L.new(mu.outputs[0],mv.inputs[0])
    L.new(mv.outputs[0],mx.inputs[0]); L.new(tr.outputs[0],mx.inputs[1]); L.new(em.outputs[0],mx.inputs[2]); L.new(mx.outputs[0],out.inputs[0]); o.data.materials.append(m)
    for p in o.data.polygons: p.use_smooth=True
def ifire():
    w=wood((.075,.04,.022),9); st=mat('stone',(.20,.19,.175),.85,0,.4,7,.6); rr=random.Random(4)
    for j in range(7): a=j*math.tau/7+.3; cyl((math.cos(a)*.62,math.sin(a)*.62,.05),(math.cos(a)*-.10,math.sin(a)*-.10,.36),.075+.02*rr.random(),w,.06,24,.01)
    for j in range(12): a=j*math.tau/12; ball((math.cos(a)*.80,math.sin(a)*.80,.05),(.15+.05*rr.random(),.13,.10+.04*rr.random()),st,.35,4,j)
    ball((0,0,.10),(.34,.34,.10),mat('coal',(.05,.02,.01),.9,0,.5,14,.6,(1,.12,.01,1.2)),.4,5,2)
    flame((0,0,.10),1.75,.42,1); flame((-.17,-.12,.10),1.15,.28,2,1.2); flame((.20,-.08,.10),1.25,.27,5,1.2); flame((0,-.10,.10),.85,.25,7,2.0)
    for j in range(16): a=rr.random()*6.28; h=.8+rr.random()*1.3; ball((math.cos(a)*(.25+.35*rr.random()),math.sin(a)*.3,h),(.012,)*3,mat('spark',(1,.5,.1),.5,emit=(1,.36,.05,1.6)),0,2)
    return (0,0,.86),2.55
def iwheel():
    w=wood((.25,.135,.06),6); d=wood((.12,.065,.03),7); ir=iron()
    ring((0,0,1),.86,.10,w); o=bpy.context.object; o.scale=(1,1,1.35)
    cyl((0,-.20,1),(0,.20,1),.19,d,None,40,.02); cyl((0,-.27,1),(0,-.19,1),.10,ir,None,32,.01); ring((0,-.20,1),.19,.018,ir)
    for j in range(8):
        a=j*math.tau/8+.2; cyl((math.cos(a)*.15,0,1+math.sin(a)*.15),(math.cos(a)*.82,0,1+math.sin(a)*.82),.055,w,.042,20,.004)
        a+=math.pi/8; ball((math.cos(a)*.86,-.135,1+math.sin(a)*.86),(.022,.014,.022),ir,0,3)
    return (0,0,1),2.15
def ianvil():
    ir=iron((.13,.135,.15),.33); st=wood((.13,.075,.04),6); hot=mat('hot',(1,.25,.04),.6,0,.2,8,.2,(1,.20,.02,1.5))
    cyl((0,0,-.55),(0,0,.02),.42,st,.38,40,.03)
    for z in(-.42,-.10): ring((0,0,z),.415,.022,iron(),(0,0,0))
    box((0,0,.09),(.74,.40,.14),ir,.03); box((0,0,.24),(.36,.24,.20),ir,.04); box((.06,0,.44),(.86,.32,.22),ir,.025); cyl((-.36,0,.46),(-.88,0,.52),.13,ir,.02,40,.01)
    box((.12,-.02,.585),(.78,.09,.06),hot,.012,(0,0,.12))
    d=V((.62,0,.78)).normalized(); h=V((.20,-.02,.77)); q=V((0,0,1)).rotation_difference(d); e=math.atan2(d.x,d.z)
    cyl(h,h+d*1.05,.036,wood((.30,.17,.08),6),.045,24,.004); box(h-d*0+V((0,0,0)),(.40,.19,.19),iron((.20,.205,.22),.3),.02,(0,e+math.pi/2-math.pi/2,0))
    rr=random.Random(3)
    for j in range(26): a=rr.uniform(.1,3.04); r=rr.uniform(.15,.75); ball((.12+math.cos(a)*r*1.1,-.12-.2*rr.random(),.62+math.sin(a)*r*.75),(.011+.008*rr.random(),)*3,mat('spark',(1,.6,.1),.5,emit=(1,.50,.10,1.8)),0,2)
    return (.04,0,.55),2.75
def ipress():
    w=wood((.20,.105,.05),5); d=wood((.13,.07,.035),6); ir=iron((.16,.165,.18),.35); pa=mat('paper',(.80,.72,.56),.9,0,.08,5,.05); ink=mat('ink',(.02,.018,.018),.6)
    for x in(-.52,.52): box((x,.10,.95),(.16,.20,1.90),w,.015); box((x,.05,.05),(.20,.80,.12),d,.015)
    box((0,.10,1.78),(1.30,.24,.20),d,.02); box((0,.10,1.38),(.94,.17,.16),w,.015); box((0,-.10,.62),(1.00,1.05,.10),w,.012); box((0,.10,.40),(1.00,.16,.14),d,.015)
    cyl((0,.05,1.80),(0,.05,.96),.065,ir,None,32,.004)
    for j in range(9): ring((0,.05,1.05+j*.036),.066,.011,ir,(0,.10,0))
    cyl((-.10,.05,1.16),(.78,-.42,1.20),.026,d,.036,20,.004); ball((.80,-.43,1.20),(.05,.05,.05),d,0,4); box((0,.0,.90),(.62,.50,.10),ir,.012)
    box((0,-.36,.69),(.62,.44,.03),ir,.006); box((0,-.38,.712),(.54,.38,.008),pa,.001)
    for j in range(8): box((-.02+.01*(j%2),-.24-.036*j,.718),(.40 if j%3 else .30,.013,.004),ink,.0)
    box((0,-.62,1.02),(.60,.012,.66),pa,.001,(-.45,0,0))
    for j in range(13): y=.27-j*.044; box((0,-.632-y*math.sin(.45)*-1-.004,1.02+y*math.cos(.45)),(.46 if j else .30,.004,.018 if j else .045),ink,0,(-.45,0,0))
    return (0,0,.94),2.35
def itrain():
    gr=mat('green',(.025,.085,.045),.28,.2,.2,6,.03); red=mat('red',(.26,.025,.018),.35,.2,.2,6,.03); bk=iron((.03,.03,.033),.38); br=brass(); st=iron((.35,.35,.36),.25)
    cyl((-.85,0,.78),(.30,0,.78),.29,gr,None,64,.01); cyl((-.97,0,.78),(-.80,0,.78),.305,bk,None,64,.02); ball((-.975,0,.78),(.03,.25,.25),bk,0,4)
    for x in(-.62,-.30,.02,.28): ring((x,0,.78),.293,.014,br,(0,math.pi/2,0))
    cyl((-.80,0,1.04),(-.80,0,1.42),.085,bk,.12,40,.01); ring((-.80,0,1.42),.125,.022,br,(0,0,0)); ball((-.12,0,1.09),(.13,.13,.15),br,0,5); cyl((-.42,0,1.02),(-.42,0,1.19),.05,br,.04,32,.01)
    box((.62,0,.80),(.62,.66,.66),gr,.02); box((.62,0,1.32),(.05,.60,.40),gr,.01) if 0 else None
    for x in(.34,.90):
        for y in(-.30,.30): box((x,y,1.28),(.05,.05,.36),gr,.008)
    box((.64,0,1.48),(.84,.80,.05),bk,.02); box((.62,-.335,.82),(.44,.01,.40),red,.004); box((0,0,.42),(1.95,.42,.10),red,.012); box((-1.0,0,.42),(.06,.74,.16),red,.012)
    for y in(-.24,.24): cyl((-1.03,y,.42),(-1.14,y,.42),.05,bk,.07,32,.01)
    cyl((-1.02,0,1.16),(-1.12,0,1.16),.075,br,.09,32,.01); ball((-1.115,0,1.16),(.02,.07,.07),mat('lamp',(1,.8,.4),.4,emit=(1,.7,.3,1.5)),0,4)
    for y in(-.30,.30):
        s=1 if y>0 else -1
        for x,r in((-.72,.19),(-.16,.30),(.50,.30)):
            ring((x,y,r+.02),r-.02,.028,bk); ring((x,y,r+.02),r-.055,.018,red); cyl((x,y-.05*s,r+.02),(x,y+.05*s,r+.02),.05,st,None,28,.005)
            for j in range(10): a=j*math.tau/10; cyl((x,y,r+.02),(x+math.cos(a)*(r-.04),y,r+.02+math.sin(a)*(r-.04)),.011,red,None,10,0)
        cyl((-.16,y+.06*s,.22),(.50,y+.06*s,.22),.022,st,None,16,.003); cyl((-.70,y+.06*s,.42),(-.16,y+.07*s,.22),.018,st,None,16,.003); cyl((-.88,y+.03*s,.44),(-.60,y+.03*s,.44),.085,gr,None,32,.01)
    box((0,0,-.02),(2.5,.06,.05),st,.005,(0,0,0)) if 0 else None
    for y in(-.30,.30): box((0,y,-.03),(2.5,.05,.06),iron((.22,.17,.14),.45),.006)
    for j in range(8): box((-1.12+j*.32,0,-.09),(.13,.92,.07),wood((.10,.06,.035),6),.01)
    sm=bpy.data.materials.new('smoke'); sm.use_nodes=True; t=sm.node_tree; t.nodes.clear(); o=t.nodes.new('ShaderNodeOutputMaterial'); mx=t.nodes.new('ShaderNodeMixShader'); a=t.nodes.new('ShaderNodeBsdfTransparent'); b=t.nodes.new('ShaderNodeBsdfDiffuse'); b.inputs[0].default_value=(.92,.93,.95,1); l=t.nodes.new('ShaderNodeLayerWeight'); l.inputs[0].default_value=.5; r=t.nodes.new('ShaderNodeMath'); r.operation='MULTIPLY_ADD'; r.inputs[1].default_value=-.95; r.inputs[2].default_value=.80; r.use_clamp=True; t.links.new(l.outputs[1],r.inputs[0]); t.links.new(r.outputs[0],mx.inputs[0]); t.links.new(a.outputs[0],mx.inputs[1]); t.links.new(b.outputs[0],mx.inputs[2]); t.links.new(mx.outputs[0],o.inputs[0])
    rr=random.Random(8)
    for j in range(17): k=j/16; ball((-.80+k*1.5+rr.uniform(-.06,.06),rr.uniform(-.08,.08),1.52+.58*k**.6+rr.uniform(-.05,.05)),(.10+.17*k,)*3,sm,.45,4,j)
    return (-.02,0,1.08),3.05
def ibulb():
    br=brass(); g=bpy.data.materials.new('glass'); g.use_nodes=True; t=g.node_tree; t.nodes.clear(); o=t.nodes.new('ShaderNodeOutputMaterial'); mx=t.nodes.new('ShaderNodeMixShader'); a=t.nodes.new('ShaderNodeBsdfTransparent'); a.inputs[0].default_value=(1,.93,.80,1); b=t.nodes.new('ShaderNodeEmission'); b.inputs[0].default_value=(1,.60,.18,1); b.inputs[1].default_value=1.1; gl=t.nodes.new('ShaderNodeBsdfGlossy'); gl.inputs['Roughness'].default_value=.03; l=t.nodes.new('ShaderNodeLayerWeight'); l.inputs[0].default_value=.42; m2=t.nodes.new('ShaderNodeMixShader'); m2.inputs[0].default_value=.38; t.links.new(a.outputs[0],m2.inputs[1]); t.links.new(b.outputs[0],m2.inputs[2]); t.links.new(l.outputs[1],mx.inputs[0]); t.links.new(m2.outputs[0],mx.inputs[1]); t.links.new(gl.outputs[0],mx.inputs[2]); t.links.new(mx.outputs[0],o.inputs[0])
    pr=[(.0,1.72),(.22,1.69),(.42,1.58),(.56,1.38),(.61,1.15),(.56,.90),(.43,.66),(.31,.47),(.26,.30),(.25,.16)]; P=[];F=[];n=64
    from bisect import bisect
    prof=[]
    for i in range(len(pr)-1):
        for k in range(6):
            u=k/6; p0,p1,p2,p3=pr[max(i-1,0)],pr[i],pr[i+1],pr[min(i+2,len(pr)-1)]; prof.append(tuple(.5*((2*p1[c])+(-p0[c]+p2[c])*u+(2*p0[c]-5*p1[c]+4*p2[c]-p3[c])*u*u+(-p0[c]+3*p1[c]-3*p2[c]+p3[c])*u**3) for c in(0,1)))
    prof.append(pr[-1])
    for r,z in prof: P+=[(math.cos(i*math.tau/n)*max(r,.001),math.sin(i*math.tau/n)*max(r,.001),z) for i in range(n)]
    F=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(prof)-1) for i in range(n)]; me=bpy.data.meshes.new('b'); me.from_pydata(P,[],F); ob=bpy.data.objects.new('b',me); bpy.context.collection.objects.link(ob); put(ob,g,0,False); [setattr(p,'use_smooth',True) for p in me.polygons]
    cyl((0,0,.24),(0,0,-.14),.262,br,.25,64,.01)
    for j in range(6): ring((0,0,.19-j*.058),.258,.022,br,(.06,0,0))
    cyl((0,0,-.14),(0,0,-.25),.23,mat('black',(.02,.02,.02),.3),.10,48,.01); cyl((0,0,-.25),(0,0,-.30),.08,br,.06,32,.01)
    fi=mat('fil',(1,.6,.2),.5,emit=(1,.55,.16,6)); wi=iron((.3,.3,.3),.3); cyl((0,0,.25),(0,0,.62),.05,mat('stem',(.7,.7,.66),.2),.035,24,.005)
    for x in(-.24,.24): cyl((x*.15,0,.60),(x,0,1.02),.008,wi,None,8,0)
    q=[]; 
    for i in range(121): u=i/120; q.append(V((-.24+.48*u,.10*math.sin(u*math.pi*9),1.02+.24*abs(math.sin(u*math.pi*4))**.8)))
    for a_,b_ in zip(q,q[1:]): cyl(a_,b_,.011,fi,None,8,0)
    return (0,0,.70),2.35
def irobot():
    sh=mat('shell',(.80,.82,.84),.22,0,.05,3,.02); dk=mat('dark',(.02,.025,.035),.12,0,.05,3,0); me=mat('steel',(.50,.52,.55),.28,1,.12,8,.05); ey=mat('eye',(.1,.9,1),.4,emit=(.10,.85,1.0,7)); hb=mat('heart',(1,.6,.2),.4,emit=(1,.50,.12,5)); ty=mat('tyre',(.025,.025,.028),.75,0,.2,14,.3); co=mat('copper',(.72,.33,.16),.25,1,.12,8,.05)
    def egg(c,s,m,pw=.7):
        P=[];F=[];n=64;r=32; q=lambda v:math.copysign(abs(v)**pw,v)
        for j in range(r+1):
            b=(j/r-.5)*math.pi
            for i in range(n): a=i/n*math.tau; P.append((c[0]+s[0]*q(math.cos(a))*q(max(math.cos(b),0)),c[1]+s[1]*q(math.sin(a))*q(max(math.cos(b),0)),c[2]+s[2]*q(math.sin(b))))
        F=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(r) for i in range(n)]; d=bpy.data.meshes.new('e'); d.from_pydata(P,[],F); o=bpy.data.objects.new('e',d); bpy.context.collection.objects.link(o); put(o,m,0,False); [setattr(p,'use_smooth',True) for p in d.polygons]
    ring((0,0,.34),.27,.085,ty,(0,math.pi/2,0)); cyl((-.05,0,.34),(.05,0,.34),.17,me,None,40,.01); cyl((-.075,0,.34),(.075,0,.34),.06,ey,None,24,.005)
    for x in(-1,1): cyl((x*.14,0,.34),(x*.16,0,.80),.035,me,None,20,.005)
    egg((0,0,1.12),(.40,.33,.42),sh,.82); cyl((0,-.30,1.16),(0,-.345,1.16),.115,me,None,40,.01); cyl((0,-.33,1.16),(0,-.358,1.16),.085,hb,None,40,.005); cyl((0,0,1.48),(0,0,1.66),.06,me,None,24,.005); [ring((0,0,1.53+i*.04),.064,.012,co) for i in range(3)]
    egg((0,-.02,1.92),(.40,.33,.27),sh,.55); egg((0,-.17,1.92),(.33,.22,.18),dk,.5); [egg((x*.145,-.372,1.94),(.052,.03,.07),ey,.95) for x in(-1,1)]
    for i in range(9): u=(i-4)/4; ball((u*.10,-.392+.02*u*u,1.80+.028*u*u),(.011,.008,.011),ey,0)
    cyl((0,0,2.18),(.03,0,2.42),.011,me,None,10,0); ball((.03,0,2.45),(.045,.045,.045),mat('lamp',(1,.2,.15),.4,emit=(1,.12,.08,5)),0)
    def arm(p):
        for a_,b_ in zip(p,p[1:]): cyl(a_,b_,.05,sh,None,24,.008)
        for q in p[:-1]: ball(q,(.078,.078,.078),me,0)
    arm([(.44,0,1.36),(.66,-.10,1.12),(.62,-.42,1.20)]); arm([(-.44,0,1.36),(-.70,-.06,1.52),(-.74,-.16,1.86)])
    for j in(-1,0,1): cyl((-.74+j*.03,-.16,1.87),(-.75+j*.075,-.17,2.02),.018,me,None,12,.004)
    cyl((.60,-.50,1.24),(.60,-.50,1.262),.23,me,None,56,.006); cyl((.53,-.52,1.265),(.53,-.52,1.40),.062,mat('cup',(.86,.86,.84),.3,0,.04),.072,36,.006); ring((.45,-.54,1.335),.038,.012,mat('cup2',(.86,.86,.84),.3,0,.04),(math.pi/2,0,.3))
    to=mat('toast',(.62,.34,.13),.85,0,.3,9,.4); o=None
    for a_ in(-.05,.05): cyl((.70+a_*.5,-.50+a_,1.27),(.70+a_*.5+.10,-.50+a_-.03,1.40),.085,to,None,4,.02)
    return (0,0,1.27),2.75
A={f.__name__:f for f in(ifire,iwheel,ianvil,ipress,itrain,ibulb,irobot)}
for nm in sys.argv[1:] or A:
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; at,size=A[nm]()
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.42,.50,.62,1); w.node_tree.nodes['Background'].inputs[1].default_value=.55
    for p,e,z,c in(((-3,-3.5,4.5),420,1.6,(1,.93,.82)),((3.5,-1.5,2.0),120,2.2,(.65,.78,1)),((1.0,3.8,3.6),380,1.2,(1,.78,.50))): l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=z; l.color=c; o=bpy.data.objects.new('l',l); s.collection.objects.link(o); o.location=p; o.rotation_euler=(V(at)-V(p)).to_track_quat('-Z','Y').to_euler()
    c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=size; o=bpy.data.objects.new('c',c); s.collection.objects.link(o); o.location=V(at)+V((-2.6 if nm=='itrain' else -1.7,-6,2.0 if nm!='ibulb' else .6)); o.rotation_euler=(V(at)-o.location).to_track_quat('-Z','Y').to_euler(); s.camera=o
    s.render.engine='CYCLES'; s.cycles.samples=72; s.cycles.use_denoising=True; s.cycles.transparent_max_bounces=24; s.cycles.max_bounces=5; s.render.resolution_x=s.render.resolution_y=512; s.render.film_transparent=True; s.view_settings.view_transform='Standard'; s.view_settings.look='None'; s.view_settings.exposure=.15 if nm!='ifire' else -.1; s.render.image_settings.file_format='PNG'; s.render.image_settings.color_mode='RGBA'; s.render.filepath=os.path.join(OUT,nm+'.png'); bpy.ops.render.render(write_still=True); print(nm)
