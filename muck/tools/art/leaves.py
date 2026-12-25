"""Photographs sprays of real plant models (Poly Haven, CC0) onto cards. python leaves.py <models folder> <cells folder>  then with 'pack' to make the sheet"""
import sys,os,math,random
SRC,OUT=sys.argv[1],sys.argv[2]; os.makedirs(OUT,exist_ok=True)
CELLS=['oak0','oak1','oak2','oak3','fir0','fir1','fir2','bush0','grass0','grass1','grass2','nettle','flower0','flower1','fern','wheat']
if len(sys.argv)>3 and sys.argv[3]=='pack':
    import numpy as np; from PIL import Image,ImageFilter
    S=512; o=Image.new('RGBA',(4*S,4*S))
    for i,c in enumerate(CELLS):
        im=Image.open(f'{OUT}/{c}.png').convert('RGBA').resize((S,S),Image.LANCZOS); a=np.asarray(im,float)/255; rgb,al=a[...,:3].copy(),a[...,3:]
        acc=rgb*al; w=al.copy()   # bleed colour under the cut-out so edges never go dark
        for r in (2,6,18,60):
            b=np.asarray(Image.fromarray((np.clip(np.concatenate([rgb*al,al],2),0,1)*255).astype('uint8'),'RGBA').split()[3].filter(ImageFilter.GaussianBlur(r)),float)[...,None]/255
            c3=np.stack([np.asarray(Image.fromarray((np.clip(rgb[...,k]*al[...,0],0,1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(r)),float)/255 for k in range(3)],2)
            t=np.where(b>.004,c3/np.maximum(b,.004),0); acc+=t*(1-np.clip(w,0,1))*(b>.004); w=np.clip(w+(b>.004),0,1)
        rgb=np.where(al>.6,rgb,np.clip(acc,0,1)); al=np.clip((al-.12)*1.6,0,1); al[:3]=al[-3:]=0; al[:,:3]=al[:,-3:]=0
        o.paste(Image.fromarray((np.concatenate([rgb,al],2)*255).astype('uint8'),'RGBA'),(i%4*S,i//4*S))
    o.save('assets/tex/leaves.webp',quality=86,exact=True,alpha_quality=90); bg=Image.new('RGBA',o.size,(80,84,70,255)); bg.alpha_composite(o); bg.convert('RGB').resize((1024,1024)).save(f'{OUT}/sheet.png'); print(os.path.getsize('assets/tex/leaves.webp')); sys.exit()
import bpy,numpy as np; from mathutils import Vector as V, Matrix
def load(k,mats):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'{SRC}/{k}/{k}.gltf')
    for m in bpy.data.materials:
        for key,(d,a) in mats.items():
            if m.name.endswith(key):
                m.use_nodes=True; n=m.node_tree; n.nodes.clear(); o=n.nodes.new('ShaderNodeOutputMaterial'); t=n.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{SRC}/{k}/{d}'); b=n.nodes.new('ShaderNodeBsdfDiffuse'); tr=n.nodes.new('ShaderNodeBsdfTranslucent'); mx=n.nodes.new('ShaderNodeMixShader'); mx.inputs[0].default_value=.35 if a else 0
                n.links.new(t.outputs[0],b.inputs[0]); n.links.new(t.outputs[0],tr.inputs[0]); n.links.new(b.outputs[0],mx.inputs[1]); n.links.new(tr.outputs[0],mx.inputs[2])
                if a:
                    at=n.nodes.new('ShaderNodeTexImage'); at.image=bpy.data.images.load(f'{SRC}/{k}/{a}'); at.image.colorspace_settings.name='Non-Color'; cut=n.nodes.new('ShaderNodeBsdfTransparent'); m2=n.nodes.new('ShaderNodeMixShader'); n.links.new(at.outputs[0],m2.inputs[0]); n.links.new(cut.outputs[0],m2.inputs[1]); n.links.new(mx.outputs[0],m2.inputs[2]); n.links.new(m2.outputs[0],o.inputs[0])
                else: n.links.new(mx.outputs[0],o.inputs[0])
    for o in bpy.data.objects:
        if o.type=='MESH': bpy.context.view_layer.objects.active=o; o.data.transform(o.matrix_world); o.matrix_world=Matrix()
    return [o for o in bpy.data.objects if o.type=='MESH']
def studio(c,size,d,up=(0,0,1),res=640,bright=1.0):
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=20; s.cycles.use_denoising=False; s.cycles.max_bounces=5; s.cycles.transparent_max_bounces=40; s.render.film_transparent=True; s.render.resolution_x=s.render.resolution_y=res; s.view_settings.view_transform='Standard'; s.render.image_settings.color_mode='RGBA'
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.75*bright
    l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=2.6*bright; l.data.angle=.4; l.rotation_euler=(.5,.3,0); s.collection.objects.link(l)
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); cam.data.type='ORTHO'; cam.data.ortho_scale=size; d=V(d).normalized(); z=d; x=V(up).cross(z).normalized(); y=z.cross(x); cam.matrix_world=Matrix.Translation(V(c)+d*50)@Matrix((x,y,z)).transposed().to_4x4(); cam.data.clip_end=200; s.collection.objects.link(cam); s.camera=cam; return cam
def shot(n): bpy.context.scene.render.filepath=f'{OUT}/{n}.png'; bpy.ops.render.render(write_still=True); print('shot',n)
def keep(o,fn):   # drop faces whose centre fails the test
    import bmesh; me=o.data; n=len(me.polygons); c=np.empty(n*3,np.float32); me.polygons.foreach_get('center',c); ok=fn(c.reshape(-1,3)); bm=bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.faces[i] for i in np.nonzero(~ok)[0]],context='FACES'); bm.to_mesh(me); bm.free()
def clumps(k,mats,names,R,seedv):
    o=load(k,mats)[0]; me=o.data; n=len(me.polygons); c=np.empty(n*3,np.float32); me.polygons.foreach_get('center',c); c=c.reshape(-1,3); mi=np.empty(n,np.int32); me.polygons.foreach_get('material_index',mi); lf=[i for i,m in enumerate(me.materials) if 'leaves' in m.name][0]; L=c[mi==lf]; print(k,c.min(0),c.max(0))
    rng=np.random.default_rng(seedv); mid=np.median(L,0); far=L[np.linalg.norm((L-mid)/(L.std(0)+1e-6),axis=1)>1.35]; base=me.copy()
    for nm in names:
        best=None
        for _ in range(60):
            p=far[rng.integers(len(far))]; q=mid+(p-mid)*.93; cnt=(np.linalg.norm(L[::20]-q,axis=1)<R).sum()
            if best is None or cnt>best[0]: best=(cnt,q)
        q=best[1]; o.data=base.copy(); keep(o,lambda a:np.linalg.norm((a-q)*(1,1,1),axis=1)+rng.uniform(-.18,.18,len(a))*R<R); d=V(q-mid); d.z*=.3; d.z+=.25*d.length; studio(q,R*2.12,d); shot(nm); bpy.data.meshes.remove(o.data) if 0 else None
which=sys.argv[3]
if which=='oak': clumps('tree_small_02',{'leaves':('tree_small_02_leaves_diff_1k.jpg','leaves_alpha.png'),'branches':('tree_small_02_branch_diff_1k.jpg',None),'trunk':('tree_small_02_diff_1k.jpg',None)},['oak0','oak1','oak2','oak3'],.62,4)
if which=='fir':
    obs=load('fir_sapling_medium',{'twigs':('fir_sapling_medium_twigs_diff_1k.jpg','twigs_alpha.png'),'branches':('fir_sapling_medium_branches_diff_1k.jpg',None),'dead':('fir_sapling_medium_branches_diff_1k.jpg',None)})
    for o in obs: b=np.array([v.co for v in o.data.vertices]); print(o.name,b.min(0),b.max(0))
    for i,nm in enumerate(['fir0','fir1','fir2']):   # a bough seen from above, its root at the bottom edge
        for o in obs: o.hide_render=o is not obs[0]
        o=obs[0]
        if i==0: base=o.data.copy(); vv=np.array([v.co for v in base.vertices]); lo,hi=vv.min(0),vv.max(0); H=hi[2]-lo[2]; ctr=vv[vv[:,2]>hi[2]-.1*H].mean(0)
        o.data=base.copy(); a0=[.4,2.3,4.4][i]; z0,z1=lo[2]+H*[.18,.34,.26][i],lo[2]+H*[.40,.52,.46][i]; dr=np.array([math.cos(a0),math.sin(a0)])
        def pick(c): r=c[:,:2]-ctr[:2]; al=r@dr; la=np.abs(r@np.array([-dr[1],dr[0]])); return (c[:,2]>z0)&(c[:,2]<z1)&(al>.02)&(la<.10*H+.42*al)
        keep(o,pick); b=np.array([v.co for v in o.data.vertices]); r=(b[:,:2]-ctr[:2])@dr; Lr=np.percentile(r,99.7); c=np.array([*(ctr[:2]+dr*Lr/2),(z0+z1)/2]); studio(c,Lr*1.04,(0,0,1),(dr[0],dr[1],0),bright=1.5); shot(nm)
def plant(nm,k,d,a,pick,pad=1.03,dirn=(1,.6,.35),bright=1.3,extra=None):
    obs=load(k,{'':(d,a)}); obs.sort(key=lambda o:o.name); print(k,[o.name for o in obs]); r=random.Random(5)
    for o in obs: o.hide_render=True
    P=[]
    for i,(ix,x,y,ro,sc) in enumerate(pick):
        s=obs[ix%len(obs)]; q=s.copy(); bpy.context.collection.objects.link(q); q.hide_render=False; b=np.array([v.co for v in s.data.vertices]); m=(b.min(0)+b.max(0))/2; q.matrix_world=Matrix.Translation((x,y,0))@Matrix.Rotation(ro,4,'Z')@Matrix.Scale(sc,4)@Matrix.Translation((-m[0],-m[1],-b[:,2].min())); P+= [q.matrix_world@v.co for v in s.data.vertices]
    dn=V(dirn).normalized(); x=V((0,0,1)).cross(dn).normalized(); y=dn.cross(x); X=[p.dot(x) for p in P]; Y=[p.dot(y) for p in P]; sz=max(max(X)-min(X),max(Y)-min(Y))*pad; c=x*((max(X)+min(X))/2)+y*(min(Y)+sz/2-.01*sz); studio(c,sz,dn,bright=bright); shot(nm); print(nm,'size',sz)
if which=='small':
    G=('grass_medium_01','grass_medium_01_diff_1k.jpg','Alpha.png'); plant('grass0',*G,[(1,0,0,0,1)]); plant('grass1',*G,[(2,0,0,1,1),(3,.1,.05,2,1),(4,-.12,.05,0,1),(0,.05,-.1,0,1)]); plant('grass2',*G,[(1,0,0,2.2,1),(0,.2,.1,1,1),(2,-.22,.1,3,1)])
    plant('nettle','nettle_plant','nettle_plant_diff_1k.jpg','Alpha.png',[(0,0,0,0,1),(1,.1,.12,1,1),(2,-.14,.05,2,1)]); plant('flower0','dandelion_01','dandelion_01_diff_1k.jpg','Alpha.png',[(0,0,0,0,1),(1,.14,.05,1,1),(2,-.16,.0,2,1)],dirn=(1,.6,.7)); plant('flower1','celandine_01','celandine_01_diff_1k.jpg','Alpha.png',[(0,0,0,0,1),(1,.12,.04,1,1),(2,-.12,.06,2,1)],dirn=(1,.6,.7))
    plant('fern','fern_02','fern_02_diff_1k.jpg','Alpha.png',[(0,0,0,0,1),(1,.05,.02,2,1)]); plant('bush0','shrub_03','shrub_03_diff_1k.jpg','Alpha.png',[(0,0,0,0,1),(1,.2,.1,1,1),(2,-.2,.05,2,1)])
if which=='wheat':
    bpy.ops.wm.read_factory_settings(use_empty=True); r=random.Random(2); import bmesh; bm=bmesh.new(); col=bm.loops.layers.float_color.new('Col')
    def tube(P,R,c):
        rr=[]
        for i,p in enumerate(P): rr.append([bm.verts.new(V(p)+V((math.cos(a)*R[i],math.sin(a)*R[i],0))) for a in (0,2.1,4.2)])
        for i in range(len(P)-1):
            for j in range(3):
                f=bm.faces.new((rr[i][j],rr[i][(j+1)%3],rr[i+1][(j+1)%3],rr[i+1][j]))
                for l in f.loops: l[col]=(*c,1)
    for i in range(46):
        x=r.uniform(-.42,.42); y=r.uniform(-.2,.2); h=r.uniform(.62,.86); lx=r.uniform(-.12,.12)+x*.12; g=r.uniform(.8,1.1); s=(.60*g,.42*g,.15*g); P=[(x+lx*(t/5)**2,y,h*t/5) for t in range(6)]; tube(P,[.0055]*6,s); tx,ty,tz=P[-1]; e=(.72*g,.48*g,.16*g)
        for k in range(9):
            for sd in (-1,1): t=k/9; bx=tx+lx*.4*t; tube([(bx,ty,tz+t*.15),(bx+sd*.014,ty,tz+t*.15+.012),(bx+sd*.010,ty,tz+t*.15+.03)],[.002,.0075,.002],e); tube([(bx+sd*.010,ty,tz+t*.15+.03),(bx+sd*.04,ty+r.uniform(-.02,.02),tz+t*.15+.12)],[.0016,.0006],e)
        if r.random()<.6: a=r.uniform(.2,.6)*h; tube([(x,y,a),(x+.06*r.choice((-1,1)),y,a+.10),(x+.13*r.choice((-1,1)),y,a+.04)],[.006,.007,.001],(.52,.40,.15))
    me=bpy.data.meshes.new('w'); bm.to_mesh(me); o=bpy.data.objects.new('w',me); bpy.context.collection.objects.link(o); m=bpy.data.materials.new('w'); m.use_nodes=True; n=m.node_tree; n.nodes.clear(); a=n.nodes.new('ShaderNodeAttribute'); a.attribute_name='Col'; b=n.nodes.new('ShaderNodeBsdfDiffuse'); oo=n.nodes.new('ShaderNodeOutputMaterial'); n.links.new(a.outputs[0],b.inputs[0]); n.links.new(b.outputs[0],oo.inputs[0]); me.materials.append(m); studio((0,0,.5),1.04,(0,-1,.05),bright=1.0); shot('wheat')
