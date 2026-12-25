"""Building blocks for the models. Blender 5 as a module: pip install bpy. Y is up here and +Z faces the camera; the exporter turns it round."""
import bpy, bmesh, math, random, sys, numpy as np
from mathutils import Vector as V, Matrix, noise
THATCH,PLASTER,TIMBER,STONE,SLATE,BOARDS,ROCK,BARK,CLOTH,LEATHER,MUD=range(11)
BRICK,PALE,TILE,RENDER,METAL,COBBLE,TARMAC,PAVE=range(16,24)      # the later ages, in the second strip
def LAY(layer,tag): return (layer%16+16*tag+.25,-(layer//16))
SCALE={THATCH:1.1,PLASTER:1.6,TIMBER:.9,STONE:1.15,SLATE:1.2,BOARDS:.85,ROCK:1.0,BARK:.8,CLOTH:.35,LEATHER:.5,MUD:1.0,BRICK:1.05,PALE:.9,TILE:.8,RENDER:1.6,METAL:1.1,COBBLE:1.0,TARMAC:1.4,PAVE:1.2}
PLAIN,WINDOW,GLOW,LEAF=0,1,2,3
class Kit:
    def __init__(k,seed=1):
        k.bm=bmesh.new(); k.uv=k.bm.loops.layers.uv.new('UVMap'); k.lay=k.bm.loops.layers.uv.new('Layer'); k.col=k.bm.loops.layers.float_color.new('Col'); k.r=random.Random(seed); k.m=Matrix()
    def face(k,pts,layer,tint=(1,1,1),uvs=None,tag=0,smooth=False,axis=None):
        ps=[k.m@V(p) for p in pts]; vs=[k.bm.verts.new(p) for p in ps]
        try: f=k.bm.faces.new(vs)
        except ValueError: return
        f.smooth=smooth; n=(ps[1]-ps[0]).cross(ps[2]-ps[0]); a=max(range(3),key=lambda i:abs(n[i])); s=SCALE.get(layer,1)
        for i,l in enumerate(f.loops):
            p=ps[i]
            l[k.uv].uv=[c/s for c in (uvs[i] if uvs else ((p.z,p.y) if a==0 else ((p.x,p.z) if a==1 else (p.x,p.y))))]
            l[k.lay].uv=LAY(layer,tag); l[k.col]=(*tint,1)
        return f
    def grid(k,f,nu,nv,layer,tint=(1,1,1),uvf=None,tag=0,smooth=True,flip=False):
        """surface from f(u,v) -> point, shared vertices so it can be smooth"""
        P=[[k.bm.verts.new(k.m@V(f(i/nu,j/nv))) for i in range(nu+1)] for j in range(nv+1)]; s=SCALE.get(layer,1)
        for j in range(nv):
            for i in range(nu):
                q=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]
                if flip: q=q[::-1]
                try: fc=k.bm.faces.new([P[b][a] for a,b in q])
                except ValueError: continue
                fc.smooth=smooth
                for (a,b),l in zip(q,fc.loops):
                    uv=uvf(a/nu,b/nv) if uvf else (a/nu,b/nv); l[k.uv].uv=(uv[0]/s,uv[1]/s); l[k.lay].uv=LAY(layer,tag)
                    t=tint(a/nu,b/nv) if callable(tint) else tint; l[k.col]=(*t,1)
    def beam(k,a,b,w=.09,h=None,layer=TIMBER,tint=(1,1,1),jit=.012,up=(0,1,0),taper=1.0,seg=1):
        """rough-hewn length of wood from a to b"""
        a,b=V(a),V(b); h=h or w; d=(b-a); L=d.length; d.normalize(); u=V(up)
        if abs(d.dot(u))>.95: u=V((0,0,1))
        s=d.cross(u).normalized(); u=s.cross(d); off=k.r.random()*5; t=k.r.uniform(.82,1.12); tint=tuple(c*t for c in tint); R=[]
        for i in range(seg+1):
            f=i/seg; c=a+d*(L*f); z=1+(taper-1)*f
            R.append([c+s*(x*w/2*z+k.r.uniform(-jit,jit))+u*(y*h/2*z+k.r.uniform(-jit,jit)) for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))])
        for i in range(seg):
            for j in range(4):
                jj=(j+1)%4; x0=L*i/seg+off; x1=L*(i+1)/seg+off; y=(j*.23+off)%1
                k.face([R[i][j],R[i][jj],R[i+1][jj],R[i+1][j]][::-1],layer,tint,[(x0,y),(x0,y+w),(x1,y+w),(x1,y)][::-1])
        k.face(R[0],layer,tuple(c*.8 for c in tint)); k.face(R[-1][::-1],layer,tuple(c*.8 for c in tint))
    def box(k,c,s,layer,tint=(1,1,1),n=1,jit=0,tag=0,taper=1.0,skip=()):
        """box standing on c, n cuts a side so light can vary across it"""
        c=V(c); hx,hy,hz=s[0]/2,s[1],s[2]/2
        P=lambda x,y,z:(c.x+x*hx*(1+(taper-1)*y),c.y+y*hy,c.z+z*hz*(1+(taper-1)*y))
        J={}
        def pt(x,y,z):
            key=(round(x,4),round(y,4),round(z,4))
            if key not in J: p=P(x,y,z); J[key]=tuple(q+k.r.uniform(-jit,jit) for q in p)
            return J[key]
        F={'+x':lambda a,b:(1,b,-a),'-x':lambda a,b:(-1,b,a),'+z':lambda a,b:(a,b,1),'-z':lambda a,b:(-a,b,-1),'+y':lambda a,b:(a,1,-(2*b-1)),'-y':lambda a,b:(a,0,(2*b-1))}
        for nm,f in F.items():
            if nm in skip: continue
            for i in range(n):
                for j in range(n): k.face([pt(*f(2*(i+a)/n-1,(j+b)/n)) for a,b in ((0,0),(1,0),(1,1),(0,1))],layer,tint,tag=tag)
    def tube(k,pts,rad,layer,tint=(1,1,1),sg=8,cap=True,jit=0,tag=0,smooth=True):
        """round thing along a list of points with a radius at each"""
        pts=[V(p) for p in pts]; off=k.r.random()*3; rings=[]; s0=None; L=0; Ls=[0]
        for i in range(1,len(pts)): L+=(pts[i]-pts[i-1]).length; Ls.append(L)
        for i,p in enumerate(pts):
            d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
            s=s0 if s0 else d.cross(V((0,0,1)) if abs(d.z)<.9 else V((1,0,0))); s=(s-d*s.dot(d)).normalized(); s0=s; t=d.cross(s)
            rings.append([k.bm.verts.new(k.m@(p+(s*math.cos(a)+t*math.sin(a))*rad[i]*(1+k.r.uniform(-jit,jit)))) for a in [j*math.tau/sg for j in range(sg)]])
        sc=SCALE.get(layer,1); circ=max(rad)*math.tau; m=max(1,round(circ/sc)) * sc if circ>sc*.6 else circ
        for i in range(len(pts)-1):
            for j in range(sg):
                q=[(i,j),(i,j+1),(i+1,j+1),(i+1,j)]
                try: f=k.bm.faces.new([rings[a][b%sg] for a,b in q])
                except ValueError: continue
                f.smooth=smooth
                for (a,b),l in zip(q,f.loops):
                    u=(b/sg*m+off,Ls[a]) ; u=(u[1]+off,b/sg*m) if layer in (TIMBER,) else u
                    l[k.uv].uv=(u[0]/sc,u[1]/sc); l[k.lay].uv=LAY(layer,tag); l[k.col]=(*(tint(a/(len(pts)-1)) if callable(tint) else tint),1)
        if cap:
            for ring,fl in ((rings[0],0),(rings[-1],1)):
                try: f=k.bm.faces.new(ring[::-1] if not fl else ring)
                except ValueError: continue
                for l in f.loops: p=l.vert.co; l[k.uv].uv=(p.x/sc,p.z/sc); l[k.lay].uv=LAY(layer,tag); l[k.col]=(*(tint(fl) if callable(tint) else tint),1)
    def blob(k,c,r,layer,tint=(1,1,1),sub=2,rough=.25,freq=1.6,tag=0,flat=False):
        b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=sub,radius=1); off=V((k.r.random()*50,)*3); M={}
        for v in b.verts: p=v.co*(1+rough*noise.noise(v.co*freq+off)); M[v.index]=k.bm.verts.new(k.m@V((c[0]+p.x*r[0],c[1]+p.y*r[1],c[2]+p.z*r[2])))
        s=SCALE.get(layer,1)
        for f in b.faces:
            g=k.bm.faces.new([M[v.index] for v in f.verts]); g.smooth=not flat; n=f.normal; a=max(range(3),key=lambda i:abs(n[i]))
            for l in g.loops: p=l.vert.co; l[k.uv].uv=((p.z/s,p.y/s) if a==0 else ((p.x/s,p.z/s) if a==1 else (p.x/s,p.y/s))); l[k.lay].uv=LAY(layer,tag); l[k.col]=(*tint,1)
        b.free()
    def thatch(k,w,d,h,y,th=.16,tint=(1,1,1),sag=.05,nx=12,nz=7,seed=0,curve=.10,hip=0.0):
        """a real roof: thick, uneven, sagging along the ridge, ragged at the eaves"""
        def top(u,s,side,lift):   # u along ridge 0..1, s 0 eave .. 1 ridge
            x=(u-.5)*w*(1-hip*s); z=side*(d/2)*(1-s); yy=y+h*s-math.sin(s*math.pi)*curve*h-sag*math.sin(u*math.pi)*s
            n=noise.noise(V((x*2.3+seed,s*3,z*2.3)))*.045+noise.noise(V((x*8+seed,s*7,z*8)))*.018
            e=noise.noise(V((x*9+seed*3,side,0)))*.05*(1-s)**4
            slope=math.atan2(h,d/2); return (x,yy+math.cos(slope)*(lift+n)+e*0,z+side*(math.sin(slope)*(lift+n)+e))
        T=lambda s:tuple(c*(.80+.25*s) for c in tint); sl=math.hypot(h,d/2)
        for side in (1,-1):
            k.grid(lambda u,v:top(u,v,side,th*(1 if v>.02 else .72)),nx,nz,THATCH,lambda u,v:T(v),lambda u,v:(u*w+seed,v*sl+side),flip=side<0)
            k.grid(lambda u,v:top(u,.0,side,th*.72*v),nx,1,THATCH,(.55*tint[0],.5*tint[1],.45*tint[2]),lambda u,v:(u*w,v*th),flip=side<0)
            k.grid(lambda u,v:top(u,v,side,0),nx,2,THATCH,(.35,.32,.28),lambda u,v:(u*w,v*sl),flip=side>0)
            for e in (0,1): k.grid(lambda u,v:top(e,u,side,th*v*(1 if u>.02 else .72)),nz,1,THATCH,(.66*tint[0],.60*tint[1],.52*tint[2]),lambda u,v:(v*th,u*sl),flip=(side>0)==(e==0))
        R=[top(i/nx,1,1,th) for i in range(nx+1)]; R[0]=(R[0][0]-.03,*R[0][1:]); R[-1]=(R[-1][0]+.03,*R[-1][1:])
        k.tube([(p[0],p[1]-.02,0) for p in R],[.085+.012*k.r.random() for _ in R],THATCH,tuple(c*.92 for c in tint),7)
        for i in range(1,nx): # hazel spars pinning the ridge
            if i%2: p=R[i]; k.beam((p[0]-.05,p[1]-.02,.11),(p[0]+.05,p[1]+.065,0),.014,tint=(.8,.8,.8),jit=.002); k.beam((p[0]+.05,p[1]+.065,0),(p[0]-.05,p[1]-.02,-.11),.014,tint=(.8,.8,.8),jit=.002)
    def slates(k,w,d,h,y,layer=SLATE,th=.07,tint=(1,1,1),nx=6,nz=4):
        sl=math.hypot(h,d/2)
        for side in (1,-1):
            f=lambda u,v,l=0:((u-.5)*w,y+h*v+l*.8-.02*math.sin(u*math.pi)*v+k.r.uniform(-.004,.004),side*((d/2)*(1-v)+l*.5))
            k.grid(lambda u,v:f(u,v,th),nx,nz,layer,tint,lambda u,v:(u*w,v*sl),smooth=False,flip=side<0)
            k.grid(lambda u,v:f(u,v),nx,1,layer,(.35,.33,.32),lambda u,v:(u*w,v*sl),flip=side>0)
            k.grid(lambda u,v:f(u,0,th*v),nx,1,layer,(.6,.6,.6),lambda u,v:(u*w,v*th),flip=side<0)
            for e in (0,1): k.grid(lambda u,v:f(e,u,th*v),nz,1,layer,(.6,.6,.6),lambda u,v:(v*th,u*sl),flip=(side>0)==(e==0))
        k.beam((-w/2,y+h+th*.8,0),(w/2,y+h+th*.8,0),.07,.05,STONE,(.8,.8,.8))
    def finish(k,name,ao=True,smooth_ao=False):
        bmesh.ops.triangulate(k.bm,faces=k.bm.faces); me=bpy.data.meshes.new(name); k.bm.to_mesh(me); k.bm.free(); me.validate(); o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o)
        if ao: bake_ao(o)
        return o
def bake_ao(o,n=48,dist=1.1,ground=True,strength=.85):
    """sky light reaching every corner, worked out with rays and kept in the vertex colour"""
    from mathutils.bvhtree import BVHTree
    me=o.data; vs=[v.co.copy() for v in me.vertices]; ps=[tuple(p.vertices) for p in me.polygons]
    if ground: b=len(vs); vs+= [V((-9,0,-9)),V((9,0,-9)),V((9,0,9)),V((-9,0,9))]; ps.append((b,b+3,b+2,b+1))
    t=BVHTree.FromPolygons(vs,ps); rr=random.Random(3); dirs=[]
    while len(dirs)<n:
        d=V((rr.gauss(0,1),rr.gauss(0,1),rr.gauss(0,1)))
        if d.length>.1: dirs.append(d.normalized())
    ca=me.color_attributes['Col'].data; cache={}
    for p in me.polygons:
        c=p.center
        for li in p.loop_indices:
            vi=me.loops[li].vertex_index; nn=me.loops[li].normal if hasattr(me.loops[li],'normal') else p.normal; key=(vi,round(p.normal.x,1),round(p.normal.y,1),round(p.normal.z,1))
            if key not in cache:
                q=me.vertices[vi].co.lerp(c,.12)+p.normal*.012; hit=0;tot=0
                for d in dirs:
                    w=d.dot(p.normal)
                    if w<=0: d=-d; w=-w
                    w*=.55+.45*max(d.y,0); r=t.ray_cast(q,d,dist); tot+=w
                    if r[0] is not None: hit+=w*(1-r[3]/dist)**.7
                cache[key]=1-strength*hit/max(tot,1e-6)
            a=cache[key]; col=ca[li].color; ca[li].color=(col[0]*a,col[1]*a,col[2]*a,1)
def export(objs,path):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:   # to Blender's idea of up; the exporter turns it back
        o.data.transform(Matrix.Rotation(math.pi/2,4,'X')); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path,use_selection=True,export_format='GLB',export_materials='NONE',export_vertex_color='NAME',export_vertex_color_name='Col',export_all_vertex_colors=False,export_normals=True,export_tangents=False,export_animations=False,export_yup=True)
def fresh(): bpy.ops.wm.read_factory_settings(use_empty=True)
