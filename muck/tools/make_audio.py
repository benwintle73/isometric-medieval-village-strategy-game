"""Synthesises every sound in Muck & Magic. Needs numpy and ffmpeg. Run once; the results are committed."""
import numpy as np, subprocess, os, wave
SR=44100; OUT=os.path.join(os.path.dirname(__file__),'..','assets','audio'); rng=np.random.default_rng(5)
def t(d): return np.arange(int(d*SR+1e-6))/SR
def env(n,a,r):
    e=np.ones(n); A=int(a*SR); R=int(r*SR); e[:A]=np.linspace(0,1,A); e[-R:]*=np.linspace(1,0,R)**1.6; return e
def filt(x,lo=None,hi=None):
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); g=np.ones_like(f)
    if lo: g*=1/(1+(lo/np.maximum(f,1))**4)
    if hi: g*=1/(1+(f/hi)**4)
    return np.fft.irfft(X*g,len(x))
def noise(d): return rng.standard_normal(int(d*SR+1e-6))
def save(n,x,peak=.8,q=5):
    x=np.asarray(x); x=x/np.max(np.abs(x))*peak; ch=1 if x.ndim==1 else 2
    p=f'{OUT}/{n}.wav'; w=wave.open(p,'wb'); w.setnchannels(ch); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p,'-c:a','libvorbis','-q:a',str(q),f'{OUT}/{n}.ogg'],check=True); os.remove(p)
def pluck(f,d,bright=.5,decay=.996):
    n=int(d*SR); N=int(SR/f); b=filt(rng.uniform(-1,1,max(N,64))[:N] if N>=64 else rng.uniform(-1,1,N),hi=1500+6000*bright); out=np.zeros(n); buf=b.copy()
    i=0
    while i<n:
        m=min(N,n-i); out[i:i+m]=buf[:m]; buf=decay*(.5*buf+.5*np.roll(buf,1)); i+=N
    return out*env(n,.002,min(.2,d*.4))
def bell(f,d):
    x=t(d); s=0
    for r,a,k in [(.5,.6,.5),(1,1,.8),(1.19,.55,1.1),(1.5,.4,1.4),(2,.5,1.7),(2.74,.25,2.6),(3.76,.16,3.8),(5.4,.08,6)]: s=s+a*np.sin(2*np.pi*f*r*x+rng.uniform(0,6))*np.exp(-x*k*1.1)
    s[:900]+=rng.standard_normal(900)*np.linspace(.5,0,900); return s*env(len(x),.002,.3)
def mix(d,parts):
    o=np.zeros(int(d*SR))
    for at,x,g in parts:
        i=int(at*SR); x=x[:max(0,len(o)-i)]; o[i:i+len(x)]+=x*g
    return o
def knock(f,d=.16,n=.5): x=t(d); return np.sin(2*np.pi*f*x*(1-.4*x/d))*np.exp(-x*32)+n*filt(noise(d),hi=2500)*np.exp(-x*60)
# effects
save('hammer',mix(.3,[(0,knock(420,.12,.7),1),(.13,knock(400,.12,.5),.4)]),.45)
x=t(.28); save('scythe',filt(noise(.28),2200,8000)*np.sin(np.pi*x/.28)**2,.28)
save('pick',filt(noise(.14),900,4200)*np.sin(np.pi*t(.14)/.14),.22)
save('coin',mix(.5,[(0,np.sin(2*np.pi*2300*t(.3))*np.exp(-t(.3)*16),1),(.07,np.sin(2*np.pi*3050*t(.4))*np.exp(-t(.4)*12),.8)]),.28)
save('place',mix(.4,[(0,knock(130,.2,.8),1),(.09,knock(170,.2,.6),.7)]),.5)
save('click',knock(700,.05,.8),.22)
save('page',filt(noise(.35),1400,7000)*(np.sin(np.pi*t(.35)/.35)**3)*(.6+.4*np.sin(2*np.pi*23*t(.35))),.25)
save('built',mix(1.5,[(0,pluck(392,1),.8),(.11,pluck(494,1),.8),(.22,pluck(587,1.2),.9),(.36,pluck(784,1.1),.9)]),.55)
save('bad',mix(.6,[(0,pluck(147,.5,.2),1),(.12,pluck(139,.5,.2),1)]),.45)

# ---- grunts, moos and groans (the talking is in tools/art/voices.py)
VOW={'a':(730,1090,2440),'o':(570,840,2410),'u':(300,870,2240),'e':(530,1840,2480),'i':(270,2290,3010),'r':(490,1350,1690)}
def buzz(f):   # glottis: f is a pitch curve
    ph=np.cumsum(f)/SR; return 2*(ph%1)-1
def vowel(src,v,shift=1.0):
    X=np.fft.rfft(src); fr=np.fft.rfftfreq(len(src),1/SR); g=np.zeros_like(fr)
    for F,b,a in zip(VOW[v],(90,120,170),(1,.55,.25)): F*=shift; g+=a/(1+((fr-F)/b)**2)
    return np.fft.irfft(X*g,len(src))
def mumble(f0,word,shift,rate=.13,lilt=.18):
    parts=[]; at=0
    for i,v in enumerate(word):
        d=rate*rng.uniform(.8,1.35); n=int(d*SR); x=np.linspace(0,1,n)
        f=f0*(1+lilt*np.sin(np.pi*(i/len(word))*1.5+x*1.2)+rng.uniform(-.06,.06))*(1+.02*np.sin(2*np.pi*6*x*d))
        s=vowel(buzz(f),v,shift)*np.sin(np.pi*x)**.45
        if rng.random()<.6: k=int(.02*SR); s[:k]+=filt(rng.standard_normal(k),1200,5000)*.25*np.max(np.abs(s))
        parts.append((at,s,1)); at+=d*.86
    return mix(at+.12,parts)
save('huh',mumble(118,'uo',1.0,.16,.3),.5,4)
x=t(1.25); f=np.interp(x,[0,.2,.8,1.25],[118,165,150,96]); save('moo',filt(vowel(buzz(f),'u',.78)*1.0+vowel(buzz(f*1.003),'o',.7)*np.clip(x*2-.3,0,1)*.7,70,2300)*env(len(x),.12,.35),.6,4)
def cl(f,d): y=t(d); return vowel(buzz(f*(1+.35*np.sin(np.pi*y/d))),'e',1.45)*np.sin(np.pi*y/d)**.6
save('cluck',mix(.95,[(0,cl(420,.07),.6),(.14,cl(440,.07),.7),(.28,cl(430,.07),.6),(.46,cl(560,.3),1)]),.4,4)
x=t(2.4); f=np.interp(x,[0,.5,1.5,2.4],[330,560,540,300]); save('howl',filt((np.sin(2*np.pi*np.cumsum(f)/SR)+.35*np.sin(4*np.pi*np.cumsum(f)/SR)+.05*noise(2.4))*env(len(x),.25,.9),200,2500),.5,4)
x=t(1.6); f=62+10*np.sin(2*np.pi*.9*x)+6*rng.standard_normal(1)[0]; save('groan',filt(vowel(buzz(np.full(len(x),1.)*f),'o',.85)*(1+.5*np.sin(2*np.pi*23*x))*env(len(x),.3,.6),50,1800),.6,4)
x=t(.7); save('buzz',filt(buzz(190+25*np.sin(2*np.pi*7*x))*(.6+.4*np.sin(2*np.pi*31*x))*env(len(x),.1,.25),180,3200),.35,4)
save('stomp',mix(1.6,[(0,knock(42,.6,.7),1),(.75,knock(40,.6,.7),.9)]),.85,4)
x=t(.9); save('fire',filt(noise(.9),120,2600)*np.exp(-x*3.2)*np.minimum(1,x*30)+.9*np.pad(knock(55,.5,1.2),(0,len(x)-int(.5*SR)))*1.2,.75,4)
def shim(fs,d,g=.07): return mix(d,[(i*g,np.sin(2*np.pi*f*t(d-i*g))*np.exp(-t(d-i*g)*4.5)+.3*np.sin(2*np.pi*2.76*f*t(d-i*g))*np.exp(-t(d-i*g)*9),.7) for i,f in enumerate(fs)])
save('magic',shim([880,1109,1319,1760,2217,2637],1.6),.4,4); save('baby',shim([1047,1319,1568,2093],1.2,.1),.4,4); save('love',shim([784,988,1175],1.0,.12),.36,4)
save('swing',filt(noise(.18),900,5200)*np.sin(np.pi*t(.18)/.18)**2,.3,4); save('clang',mix(.5,[(0,np.sin(2*np.pi*1870*t(.45))*np.exp(-t(.45)*14)+.7*np.sin(2*np.pi*2710*t(.45))*np.exp(-t(.45)*18)+.4*np.sin(2*np.pi*4230*t(.45))*np.exp(-t(.45)*25),1),(0,knock(300,.1,1.2),.8)]),.4,4)
BR=lambda f,d:filt(buzz(np.full(int(d*SR),f)*(1+.004*np.sin(2*np.pi*5.5*t(d))[:int(d*SR)])),120,2600)*env(int(d*SR),.03,.12)
save('win',mix(3.2,[(0,BR(392,.2),.8),(.2,BR(392,.2),.8),(.4,BR(392,.2),.8),(.6,BR(523,.55),1),(1.15,BR(494,.25),.8),(1.4,BR(523,1.4),1),(1.4,BR(659,1.4),.7),(1.4,BR(784,1.4),.7),(1.4,BR(262,1.4),.7)]),.55,4)
save('lose',mix(3,[(0,BR(311,.45),1),(.5,BR(294,.45),1),(1.0,BR(277,.45),1),(1.5,BR(262,1.3)*(1+.3*np.sin(2*np.pi*6*t(1.3))),1)]),.5,4)
# ambience loops, crossfaded onto themselves
def loop(x,f=1.0):
    n=int(f*SR); y=x[:-n].copy(); w=np.linspace(0,1,n); y[:n]=x[:n]*np.sqrt(w)+x[-n:]*np.sqrt(1-w); return y
def birds(d,n,lo,hi):
    o=np.zeros(int(d*SR))
    for _ in range(n):
        at=rng.uniform(0,d-1); f=rng.uniform(lo,hi); 
        for k in range(rng.integers(2,6)):
            L=rng.uniform(.05,.13); x=t(L); s=np.sin(2*np.pi*(f*x+rng.uniform(-3000,4500)*x*x))*np.sin(np.pi*x/L)**2; i=int((at+k*rng.uniform(.1,.17))*SR); s=s[:max(0,len(o)-i)]; o[i:i+len(s)]+=s*rng.uniform(.2,1)
    return o
D=21
wind=filt(noise(D),80,420)*(.6+.4*np.sin(2*np.pi*t(D)/7))
river=filt(noise(D),500,2600)*.25
save('amb_day',loop(wind*.5+river*.18*8/3+birds(D,17,2600,4600)*.8),.35,3)
cr=np.zeros(int(D*SR)); x=t(D); cr=np.sin(2*np.pi*4300*x)*(np.sin(2*np.pi*15*x)>0)*(np.sin(2*np.pi*.62*x)>.2)*.10
owl=mix(D,[(a+b,filt(np.sin(2*np.pi*(390-20*t(.45))*t(.45))*np.sin(np.pi*t(.45)/.45),hi=900),g) for a in (4,13.5) for b,g in ((0,.5),(.7,.35),(1.0,.6))])
save('amb_night',loop(wind*.5+cr+owl*.5),.30,3)
save('amb_winter',loop(filt(noise(D),180,900)*(.5+.5*np.sin(2*np.pi*x/10)**2)+.5*filt(noise(D),900,1500)*(.5+.5*np.sin(2*np.pi*x/6.7))**3),.34,3)
0 and save('amb_rain',loop(filt(noise(D),900,9000)*.6+filt(noise(D),200,900)*.3),.30,3)
# music: a small lute tune in D dorian, 6/8, with a drone and recorder. AABA then a quieter C part
N={k:v for k,v in zip(['A2','D3','E3','F3','G3','A3','B3','C4','D4','E4','F4','G4','A4','B4','C5','D5','E5'],[45,50,52,53,55,57,59,60,62,64,65,67,69,71,72,74,76])}
hz=lambda n:440*2**((N[n]-69)/12)
q=.165
A="G4 B4 D5 B4 G4 B4 | A4 C5 E5 D5 - B4 | G4 B4 D5 B4 G4 B4 | A4 F4 A4 G4 - -"
B="D5 - B4 D5 E5 D5 | C5 - A4 C5 D5 C5 | B4 - G4 B4 C5 B4 | A4 B4 A4 G4 - D4"
C="E4 - G4 B4 - - | A4 - F4 D4 - - | C4 - E4 G4 - A4 | B4 - A4 G4 - -"
ch={'A':['G3','A2','G3','D3'],'B':['G3','A3','G3','D3'],'C':['E3','D3','C4','G3']}
def tune(s): return [n for n in s.replace('|','').split()]
def rec(f,d):
    x=t(d); v=1+.004*np.sin(2*np.pi*5*x)*np.minimum(1,x*3); ph=2*np.pi*np.cumsum(f*v)/SR; return (np.sin(ph)+.22*np.sin(2*ph)+.07*np.sin(3*ph)+.02*filt(noise(d),1500,5000))*env(len(x),.05,.09)
def music(form,name,rest):
    secs=len(form)*24*q+rest; L=[];
    for si,s in enumerate(form):
        mel=tune({'A':A,'B':B,'C':C}[s]); st=si*24*q
        for i,n in enumerate(mel):
            if n=='-': continue
            h=1
            while i+h<len(mel) and mel[i+h]=='-': h+=1
            at=st+i*q+rng.uniform(-.008,.008)
            L.append((max(0,at),pluck(hz(n),min(2.2,h*q+.9),.45),.55*(1.15 if i%3==0 else .85)))
            if s in 'BC' or si==3: L.append((at+.01,rec(hz(n)*(2 if s!='C' else 1),h*q*.95),.10))
        for m in range(4):
            r=ch[s][m]
            for k,(b,g) in enumerate([(0,.6),(3,.36)]): L.append((st+(m*6+b)*q,pluck(hz(r)*(1 if k==0 else 1.5),1.9,.25,.998),g))
            if s!='C':
                for b in (0,3,5): L.append((st+(m*6+b)*q,filt(knock(78,.18,.5),hi=500),.28 if b==0 else .15))
    m=mix(secs,L); r=np.zeros_like(m)   # a little hall
    for dl,g in [(.031,.24),(.047,.2),(.083,.15),(.127,.11),(.19,.07)]:
        k=int(dl*SR); r[k:]+=m[:-k]*g
    s=np.stack([m+np.roll(r,130),m+np.roll(r,-190)],1); save(name,s,.6,4)
music('AABBACCAABBC','music_day',8)
q=.27; music('CCAC','music_winter',9)

# ---- axe, pick and a falling tree
save('chop',mix(.32,[(0,knock(210,.16,1.1),1),(.004,filt(noise(.05),900,5000)*np.exp(-t(.05)*70),.5),(.03,knock(140,.2,.3),.6)]),.5)
save('chip',mix(.35,[(0,filt(noise(.06),1800,9000)*np.exp(-t(.06)*80),.7),(0,np.sin(2*np.pi*2650*t(.3))*np.exp(-t(.3)*26),.35),(0,np.sin(2*np.pi*4120*t(.3))*np.exp(-t(.3)*34),.2),(0,knock(260,.12,.8),.5)]),.4)
x=t(.9); creak=filt(np.sign(np.sin(2*np.pi*np.cumsum(np.interp(x,[0,.9],[38,85]))/SR))*np.interp(x,[0,.5,.9],[.2,.6,1]),350,1900)
y=t(1.1); crash=filt(noise(1.1),250,4200)*np.exp(-y*5)+1.4*filt(noise(1.1),40,190)*np.exp(-y*7)*3
save('timber',mix(2.1,[(0,creak,.35),(.88,crash,1)]),.65)

# ---- rude noises, all home made
def flap(f,d,wet=.3,lo=70,hi=1500):   # lips or otherwise: a ragged pulse train through a small, warm pipe
    n=int(d*SR); x=np.linspace(0,1,n); f=np.interp(x,np.linspace(0,1,len(f)),f); j=filt(rng.standard_normal(n),hi=28); f=f*(1+.22*j/np.max(np.abs(j))); ph=np.cumsum(f)/SR
    k=ph%1; amp=1+.5*np.interp(np.floor(ph),np.arange(int(ph[-1])+2),rng.uniform(-1,1,int(ph[-1])+2)); s=np.exp(-k*7)*amp; s-=np.mean(s); s=s+wet*rng.standard_normal(n)*np.exp(-k*5)
    X=np.fft.rfft(s); fr=np.fft.rfftfreq(n,1/SR); g=sum(a/(1+((fr-F)/b)**2) for F,b,a in((170,110,1),(430,160,.8),(950,300,.35),(1900,600,.12))); return filt(np.fft.irfft(X*g,n),lo,hi*2)*env(n,.012,.05)
save('fart0',flap([95,120,105,80],.55),.6,4)
save('fart1',flap([150,210,300,420],.42,.2),.5,4)
save('fart2',mix(1.25,[(0,flap([70,62,66,58,75],.85,.5),1),(.93,flap([110,150],.12,.3),.8),(1.08,flap([130,170],.09,.3),.6)]),.62,4)
save('fart3',mix(.8,[(i*.11,flap([120+i*14,100+i*14],.085,.3),1-.08*i) for i in range(6)]),.52,4)
save('cowfart',flap([52,44,48,40,55,38],1.5,.7,45,900),.65,4)
def burp(p,d,sh):
    n=int(d*SR); x=np.linspace(0,1,n); f=np.interp(x,np.linspace(0,1,len(p)),p)*(1+.10*filt(rng.standard_normal(n),hi=40)/.04*.2); r=1+.6*np.sign(np.sin(2*np.pi*np.cumsum(f/2)/SR)); a=vowel(buzz(f)*r,'o',sh); b=vowel(buzz(f)*r,'a',sh); return filt(a*(1-x)+b*x+.02*rng.standard_normal(n)*np.max(np.abs(a)),80,3200)*env(n,.02,.12)
save('burp0',burp([85,120,105,70],.6,.95),.6,4); save('burp1',burp([130,175,150,120],.38,1.15),.5,4); save('burp2',burp([72,90,84,95,60],1.05,.88),.62,4)
def hic(f): n=int(.13*SR); return vowel(buzz(np.linspace(f,f*2.1,n)),'i',1.05)*env(n,.008,.03)
save('hic',mix(.5,[(0,hic(190),1),(.13,knock(120,.12,.2),.3)]),.4,4)
def snore(d,f,up):
    n=int(d*SR); x=np.linspace(0,1,n); k=np.cumsum(np.full(n,f)*(1+.25*x*up))/SR%1; return filt(rng.standard_normal(n)*np.exp(-k*3.5)+.5*np.exp(-k*9),110,1500)*np.sin(np.pi*x)**.7
wh=lambda d,a,b: (np.sin(2*np.pi*np.cumsum(np.linspace(a,b,int(d*SR)))/SR)+.25*filt(noise(d),900,2600))[:int(d*SR)]*np.sin(np.pi*np.linspace(0,1,int(d*SR)))
save('snore0',mix(2.4,[(0,snore(1.05,33,1),1),(1.25,wh(.95,1150,640),.10)]),.5,4); save('snore1',mix(2.2,[(0,snore(.5,40,1),.8),(.55,snore(.55,30,1),1),(1.35,flap([60,45],.5,.6),.12)]),.5,4)
def blip(a,b,d): n=int(d*SR); return np.sin(2*np.pi*np.cumsum(np.geomspace(a,b,n))/SR)*np.exp(-np.linspace(0,5,n))
save('glug',mix(1.0,[(i*.19,blip(230+20*(i%2),520+50*i,.13),1) for i in range(5)]),.45,4)
save('munch',mix(1.1,[(i*.27+rng.uniform(0,.03),filt(noise(.12),350,3800)*np.exp(-t(.12)*30)*(1+.8*np.sign(np.sin(2*np.pi*55*t(.12)))),1) for i in range(4)]),.35,4)
save('slurp',filt(noise(.65),700,5200)*np.interp(t(.65),[0,.45,.6,.65],[.15,1,.5,0])*(1+.7*np.sin(2*np.pi*np.cumsum(np.interp(t(.65),[0,.65],[24,48]))/SR)),.32,4)
save('kiss',mix(.6,[(0,filt(noise(.22),1500,6000)*np.linspace(.1,1,int(.22*SR)+0)[:len(noise(.22))]*.35,1),(.22,blip(700,2300,.06),1),(.22,filt(noise(.03),1200,7000),.5)]),.42,4)
def boing(f,d): x=t(d); return np.sin(2*np.pi*np.cumsum(f*(1+.45*np.sin(2*np.pi*(15-6*x/d)*x)*np.exp(-x*3)))/SR)*np.exp(-x*4.2)
save('boing',mix(1.0,[(0,boing(185,.95)+.35*boing(372,.95),1),(0,knock(150,.1,.4),.5)]),.45,4)
save('bed',mix(1.7,[(i*.27,filt(np.sign(np.sin(2*np.pi*np.cumsum(np.interp(t(.13),[0,.13],[620,900] if i%2 else [860,640]))/SR)),500,3000)*np.sin(np.pi*t(.13)/.13),.5) for i in range(5)]+[(1.4,knock(110,.2,.6),1)]),.3,4)
save('squirt',mix(.8,[(0,filt(noise(.2),1800,7000)*np.sin(np.pi*t(.2)/.2)**.6,1),(.36,filt(noise(.22),1600,6500)*np.sin(np.pi*t(.22)/.22)**.6,1)]),.25,4)
w=lambda f,d: np.sin(2*np.pi*f*t(d)*(1+.0009*np.sin(2*np.pi*5.5*t(d))))*env(len(t(d)),.03,.05)+.10*filt(noise(d),f*.8,f*1.2)*env(len(t(d)),.03,.05)
save('whistle',mix(2.3,[(a,w(f,d),1) for a,f,d in((0,1175,.2),(.22,1319,.2),(.44,1568,.36),(.85,1319,.2),(1.07,1175,.2),(1.29,988,.2),(1.51,1175,.55))]),.18,4)

def wail(f,d): n=int(d*SR); x=np.linspace(0,1,n); p=np.interp(x,[0,.15,.6,1],[f*.8,f*1.12,f,f*.72])*(1+.025*np.sin(2*np.pi*7*x*d)); g=buzz(p)*(1+.35*np.sign(np.sin(2*np.pi*np.cumsum(p/2)/SR))*np.clip(x*2-.8,0,1)); a=vowel(g,'a',1.55)+.4*vowel(g,'e',1.5); return filt(a,300,6500)*np.interp(x,[0,.08,.8,1],[0,1,.8,0])
save('cry',mix(3.0,[(0,wail(430,.85),1),(.98,filt(noise(.14),900,5000)*np.sin(np.pi*t(.14)/.14),.10),(1.14,wail(470,.75),.95),(2.02,wail(415,.9),.8)]),.45,4)
