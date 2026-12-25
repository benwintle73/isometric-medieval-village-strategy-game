"""Synthesises every sound in the game. Needs numpy and ffmpeg. Run once; the results are committed."""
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
save('bell',mix(6.5,[(0,bell(196,4),1),(1.15,bell(196,4),.9),(2.3,bell(196,4),.85)]),.85)
save('bell_one',bell(196,4),.7)
save('chop',knock(150)+.5*filt(noise(.16),1200,5000)*np.exp(-t(.16)*70),.6)
save('hammer',mix(.3,[(0,knock(420,.12,.7),1),(.13,knock(400,.12,.5),.4)]),.45)
x=t(.28); save('scythe',filt(noise(.28),2200,8000)*np.sin(np.pi*x/.28)**2,.28)
save('dig',filt(noise(.22),150,1100)*np.exp(-t(.22)*18),.4)
save('pick',filt(noise(.14),900,4200)*np.sin(np.pi*t(.14)/.14),.22)
save('coin',mix(.5,[(0,np.sin(2*np.pi*2300*t(.3))*np.exp(-t(.3)*16),1),(.07,np.sin(2*np.pi*3050*t(.4))*np.exp(-t(.4)*12),.8)]),.28)
save('put',knock(110,.2,.9),.4)
save('place',mix(.4,[(0,knock(130,.2,.8),1),(.09,knock(170,.2,.6),.7)]),.5)
save('click',knock(700,.05,.8),.22)
save('page',filt(noise(.35),1400,7000)*(np.sin(np.pi*t(.35)/.35)**3)*(.6+.4*np.sin(2*np.pi*23*t(.35))),.25)
save('built',mix(1.5,[(0,pluck(392,1),.8),(.11,pluck(494,1),.8),(.22,pluck(587,1.2),.9),(.36,pluck(784,1.1),.9)]),.55)
save('bad',mix(.6,[(0,pluck(147,.5,.2),1),(.12,pluck(139,.5,.2),1)]),.45)
def croak(f,d,rough=34):
    x=t(d); m=.5+.5*np.sign(np.sin(2*np.pi*rough*x)); s=np.sign(np.sin(2*np.pi*np.cumsum(f*(1+.25*np.sin(np.pi*x/d)))/SR)); return filt(s*m+.4*noise(d)*m,120,900)*np.sin(np.pi*x/d)**.7
save('slub1',croak(86,.42),.5); save('slub2',croak(108,.3,42),.5); save('grub',croak(46,1.1,19),.75)
save('munch',mix(.5,[(0,filt(noise(.1),500,3000)*np.exp(-t(.1)*30),1),(.18,filt(noise(.1),500,3000)*np.exp(-t(.1)*30),.9),(.33,filt(noise(.1),500,3000)*np.exp(-t(.1)*30),.8)]),.35)
save('hit',knock(95,.18,1.4),.55); save('thud',mix(.6,[(0,knock(60,.4,.8),1),(.03,filt(noise(.35),200,1800)*np.exp(-t(.35)*14),.6)]),.75)
save('death',mix(3,[(0,bell(147,3),1),(.02,pluck(147,2.5,.2),.5),(.5,pluck(139,2.2,.2),.4)]),.5)
save('sting',mix(1.8,[(0,pluck(110,1.6,.3),1),(0,pluck(116.5,1.6,.3),.8),(.18,pluck(155.6,1.4,.3),.9),(.02,filt(noise(1.2),60,300)*np.sin(np.pi*t(1.2)/1.2)**2,.8)]),.65)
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
save('amb_rain',loop(filt(noise(D),900,9000)*.6+filt(noise(D),200,900)*.3),.30,3)
# music: a small lute tune in D dorian, 6/8, with a drone and recorder. AABA then a quieter C part
N={k:v for k,v in zip(['A2','D3','E3','F3','G3','A3','B3','C4','D4','E4','F4','G4','A4','B4','C5','D5','E5'],[45,50,52,53,55,57,59,60,62,64,65,67,69,71,72,74,76])}
hz=lambda n:440*2**((N[n]-69)/12)
q=.255
A="D4 F4 A4 G4 E4 C4 | D4 E4 F4 E4 - A3 | D4 F4 A4 C5 B4 G4 | A4 - F4 D4 - -"
B="C5 - B4 A4 - G4 | A4 F4 D4 E4 - C4 | F4 E4 D4 C4 E4 G4 | A4 G4 E4 D4 - -"
C="A4 - - F4 - - | G4 - - E4 - - | F4 - E4 D4 - C4 | E4 - - A3 - -"
ch={'A':['D3','A2','D3','D3'],'B':['F3','D3','A2','D3'],'C':['D3','E3','D3','A2']}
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
music('AABACCAB','music_day',7); music('CCBC','music_winter',9)
