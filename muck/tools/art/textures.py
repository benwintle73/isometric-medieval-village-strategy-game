"""Cuts the CC0 scans from Poly Haven down to one strip of 512px layers. python textures.py <folder of 1k jpgs>"""
import sys, numpy as np
from PIL import Image, ImageFilter
S=512; src=sys.argv[1]; out='assets/tex'
def load(n,k): return Image.open(f'{src}/{n}_{k}.jpg').convert('RGB')
def tile(im):   # hide the seam of a crop by folding the far edge over the near one
    a=np.asarray(im,float); m=S//6; w=np.linspace(0,1,m)[:,None,None]
    a[:m]=a[:m]*w+a[-m:][::1]*(1-w) if 0 else a[:m]; return a
def crop(im,box): return im.crop(box).resize((S+96,S+96),Image.LANCZOS)
def seamless(im):
    a=np.asarray(im,float); m=96
    w=np.linspace(0,1,m); b=a[:S,:S].copy()
    b[:m]=a[:m,:S]*w[:,None,None]+a[S:S+m,:S]*(1-w)[:,None,None]
    c=a[:S,S:S+m].copy(); c[:m]=a[:m,S:S+m]*w[:,None,None]+a[S:S+m,S:S+m]*(1-w)[:,None,None]
    b[:,:m]=b[:,:m]*w[None,:,None]+c*(1-w)[None,:,None]; return b
def grade(a,mean,sat=1.0,con=1.0):   # move to a chosen average colour, keep the texture
    g=a.mean(2,keepdims=True); a=g+(a-g)*sat; m=a.mean((0,1)); return np.clip((a-m)*con+np.array(mean),0,255)
L=[ # name, crop in 1k or None, average colour, saturation, contrast
 ('reed_roof_04',(60,140,1000,1024),(150,124,84),.9,1.15),        # 0 thatch
 ('grey_plaster_03',None,(196,182,156),.9,1.25),                  # 1 plaster
 ('weathered_brown_planks',None,(98,76,58),.7,1.1),               # 2 timber
 ('castle_wall_slates',None,(146,138,124),.8,1.05),               # 3 stone
 ('roof_slates_03',None,(92,98,104),.9,1.2),                      # 4 slate
 ('old_planks_02',None,(116,96,76),.8,1.1),                       # 5 boards
 ('mossy_rock',None,(122,120,108),.6,.95),                        # 6 rock
 ('bark_brown_02',None,(98,84,68),.7,1.0),                        # 7 bark
 ('rough_linen',None,(200,200,200),0,2.4),                        # 8 cloth, tinted in the shader
 ('brown_leather',None,(200,200,200),0,3.0),                      # 9 leather, tinted
 ('brown_mud_03',None,(100,82,62),.9,1.0),                        # 10 mud
 ('leafy_grass',None,(98,108,56),.85,.9),                         # 11 grass
 ('forrest_ground_01',None,(108,112,62),.8,.8),                   # 12 rough grass
 ('coast_sand_05',None,(150,134,104),.8,1.1),                     # 13 shore
 ('snow_02',None,(206,212,222),.8,.8),                            # 14 snow
 ('stony_dirt_path',None,(118,98,76),.7,.85),                     # 15 path
]
L2=[ # brick, steam and concrete
 ('red_brick_03',None,(134,80,64),.95,1.1),                       # 16 brick
 ('brick_wall_13',None,(196,186,168),.8,1.35),                    # 17 pale brick, tinted
 ('roof_09',None,(150,96,74),1.0,1.1),                            # 18 clay tile
 ('painted_plaster_wall',None,(214,212,206),.4,1.0),              # 19 painted render
 ('corrugated_iron_02',None,(158,162,164),.4,1.7),                # 20 ribbed metal
 ('cobblestone_floor_08',None,(118,114,106),.6,.95),              # 21 cobbles
 ('asphalt_02',None,(78,80,82),.4,.7),                            # 22 tarmac
 ('concrete_pavement_02',None,(142,140,134),.5,1.1),              # 23 paving
]
second='ages' in sys.argv[2:]
if second: L=L2
R=len(L)//4
cd=Image.new('RGB',(S*4,S*R)); cn=Image.new('RGB',(S*4,S*R))
for i,(n,c,mean,sat,con) in enumerate(L):
    d,m=load(n,'d'),load(n,'n')
    if c: a=seamless(crop(d,c)); b=seamless(crop(m,c))
    else: a=np.asarray(d.resize((S,S),Image.LANCZOS),float); b=np.asarray(m.resize((S,S),Image.LANCZOS),float)
    # even out large blotches so the repeat does not show
    low=np.asarray(Image.fromarray(a.astype('uint8')).filter(ImageFilter.GaussianBlur(90)),float); a=a-(low-low.mean((0,1)))*.6
    a=grade(a,mean,sat,con); p=(i%4*S,i//4*S)
    cd.paste(Image.fromarray(a.astype('uint8')),p); cn.paste(Image.fromarray(np.clip(b,0,255).astype('uint8')),p)
x='2' if second else ''; cd.save(f'{out}/albedo{x}.webp',quality=86); cn.save(f'{out}/normal{x}.webp',quality=86); print('ok')
