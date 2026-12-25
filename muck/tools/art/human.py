"""MakeHuman base mesh and shape targets (CC0 assets) as numpy arrays"""
import numpy as np, json, os, glob
class Human:
    def __init__(h,data):
        h.data=data; V=[];h.faces=[];h.fg=[];h.uv=[];h.fuv=[];g='';h.groups={}
        for l in open(f'{data}/3dobjs/base.obj'):
            t=l.split()
            if not t: continue
            if t[0]=='v': V.append([float(x) for x in t[1:4]])
            elif t[0]=='vt': h.uv.append([float(x) for x in t[1:3]])
            elif t[0]=='g': g=t[1]
            elif t[0]=='f': q=[x.split('/') for x in t[1:]]; h.groups.setdefault(g,[]).append(len(h.faces)); h.faces.append([int(x[0])-1 for x in q]); h.fuv.append([int(x[1])-1 for x in q]); h.fg.append(g)
        h.base=np.array(V); h.v=h.base.copy(); h.uv=np.array(h.uv)
        s=json.load(open(f'{data}/rigs/default.mhskel')); h.sk=s
        w=json.load(open(f'{data}/rigs/default_weights.mhw'))['weights']; h.w=w
    def target(h,name,k=1.0):
        p=f'{h.data}/targets/{name}.target'
        a=np.array([[float(x) for x in l.split()] for l in open(p) if l.strip() and l[0]!='#']).reshape(-1,4); h.v[a[:,0].astype(int)]+=a[:,1:4]*k
    def macro(h,sex,age,muscle='averagemuscle',weight='averageweight',race=(('caucasian',1),),height=None,k=1.0):
        for r,q in race: h.target(f'macrodetails/{r}-{sex}-{age}',q*k)
        h.target(f'macrodetails/universal-{sex}-{age}-{muscle}-{weight}',k)
    def joint(h,name): f=h.groups['joint-'+name]; i=sorted({v for q in f for v in h.faces[q]}); return h.v[i].mean(0)
    def bonejoint(h,j): return h.v[h.sk['joints'][j]].mean(0)
    def verts(h,g): return np.array(sorted({v for q in h.groups[g] for v in h.faces[q]}))
