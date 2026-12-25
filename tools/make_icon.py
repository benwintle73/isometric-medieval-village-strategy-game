"""Draws the bell on its page. Everything is original geometry."""
from PIL import Image, ImageDraw, ImageFilter
import math, random
random.seed(4); N=1024*2
im=Image.new('RGBA',(N,N)); d=ImageDraw.Draw(im); INK=(52,38,32,255)
def S(*p): return [(x*2,y*2) for x,y in p]
d.rounded_rectangle([60,60,N-60,N-60],340,fill=INK); d.rounded_rectangle([96,96,N-96,N-96],310,fill=(244,229,192,255))
mask=Image.new('L',(N,N)); ImageDraw.Draw(mask).rounded_rectangle([96,96,N-96,N-96],310,fill=255)
hill=Image.new('RGBA',(N,N)); h=ImageDraw.Draw(hill)
h.rectangle([0,0,N,N],fill=(226,150,84,255))
for i in range(28): h.ellipse([N/2-900-60*(28-i)/2, 200+i*8, N/2+900+60*(28-i)/2, 2600], fill=(int(226+i*.8),int(150+i*2.8),int(84+i*3.4),255))
h.ellipse([-500,1380,1500,2900],fill=(122,140,74,255),outline=INK,width=22); h.ellipse([700,1490,2700,3000],fill=(150,158,84,255),outline=INK,width=22)
im.paste(hill,(0,0),mask)
d=ImageDraw.Draw(im)
def beam(a,b,w):
    d.line(S(a,b),fill=INK,width=(w+18)*2); d.line(S(a,b),fill=(139,92,58,255),width=w*2)
beam((262,300),(222,800),44); beam((762,300),(802,800),44); beam((190,286),(834,286),56)
def prof(k=1.0,dx=0):
    L=[(0,330),(60,334),(112,372),(136,440),(150,540),(178,630),(226,690),(232,730)]
    pts=[]
    for i in range(len(L)-1):
        a,b,c,e=L[max(i-1,0)],L[i],L[i+1],L[min(i+2,len(L)-1)]
        for t in range(12):
            u=t/12; pts.append(tuple(.5*(2*b[k]+(c[k]-a[k])*u+(2*a[k]-5*b[k]+4*c[k]-e[k])*u*u+(3*b[k]-a[k]-3*c[k]+e[k])*u**3) for k in (0,1)))
    pts.append(L[-1])
    return [(512-x*k+dx,y) for x,y in pts[::-1]]+[(512+x*k+dx,y) for x,y in pts]
d.ellipse([ (512-52)*2,690*2,(512+52)*2,800*2],fill=(92,70,54,255),outline=INK,width=22)
d.line(S((512,280),(512,345)),fill=INK,width=60)
d.line(S(*prof(1.0)),fill=INK,width=44,joint='curve'); d.polygon(S(*prof(1.0)),fill=(206,150,58,255))
hl=[(512-x,y) for x,y in [(40,360),(84,392),(104,450),(116,545),(146,640),(186,694),(120,694),(84,630),(66,540),(60,450)]]
d.polygon(S(*hl),fill=(240,196,104,255))
sh=[(512+x,y) for x,y in [(60,350),(108,380),(130,445),(144,545),(172,634),(220,694),(150,700),(110,630),(92,540),(84,440)]]
d.polygon(S(*sh),fill=(166,108,46,255))
d.line(S((290,722),(734,722)),fill=INK,width=30); d.line(S((338,640),(686,640)),fill=INK,width=16)
for x,l in [(290,-1),(376,1),(650,-1),(736,1)]:
    d.line(S((x,930),(x+14*l,770)),fill=INK,width=22)
    for i in range(6):
        for sd in (-1,1):
            cx,cy=x+14*l+sd*20,770+i*24
            e=Image.new('RGBA',(120,120)); ImageDraw.Draw(e).ellipse([38,14,82,106],fill=(238,192,86,255),outline=INK,width=12)
            e=e.rotate(-sd*28,resample=3); im.alpha_composite(e,(int(cx*2-60),int(cy*2-60)))
fin=Image.new('RGBA',(N,N)); m=Image.new('L',(N,N)); ImageDraw.Draw(m).rounded_rectangle([60,60,N-60,N-60],340,fill=255)
fin.paste(im,(0,0),m); d=ImageDraw.Draw(fin); d.rounded_rectangle([60,60,N-60,N-60],340,outline=INK,width=36)
f=fin.resize((1024,1024),Image.LANCZOS); f.save('assets/icon.png')
f.resize((256,256),Image.LANCZOS).save('assets/icon.ico',sizes=[(s,s) for s in (16,32,48,64,128,256)])
