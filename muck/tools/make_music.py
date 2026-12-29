"""A tune for every age, and the noise each invention makes. Needs numpy and ffmpeg: python tools/make_music.py"""
import os; src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'make_audio.py')).read()
exec('\n'.join(l for l in src.split('# music: a small lute')[0].split('\n') if not l.startswith(('save(','0 and'))).replace("; save('","; 0 and save('"))      # its instruments, none of its files
P={'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11}
def hz(n,up=0): k=P[n[0]]+n.count('#')-n[1:].count('b')+12*(int(n[-1])+1)+up; return 440*2**((k-69)/12)
def line(s,u):      # "C5:2 -:1 | E5:1" -> (when, note, how long)
    at=0; o=[]
    for w in s.replace('|',' ').split():
        n,d=w.split(':'); d=float(d)*u
        if n!='-': o.append((at,n,d))
        at+=d
    return o
def flute(f,d,air=.05,vib=.006):
    d=max(d,.12); x=t(d); v=1+vib*np.sin(2*np.pi*5.2*x)*np.minimum(1,x*3)-.02*np.exp(-x*30); ph=2*np.pi*np.cumsum(f*v)/SR; return (np.sin(ph)+.30*np.sin(2*ph)+.10*np.sin(3*ph)+air*filt(noise(d),f*.8,f*4)*2)*env(len(x),.05,min(.10,d*.4))
def thump(f,d=.45): x=t(d); return np.sin(2*np.pi*np.cumsum(f*(1+1.1*np.exp(-x*38)))/SR)*np.exp(-x*9)+.25*filt(noise(d),hi=900)*np.exp(-x*45)
def tek(d=.12,lo=1400): return filt(noise(d),lo,7000)*np.exp(-t(d)*48)
def log_(f): x=t(.4); return (np.sin(2*np.pi*f*x)+.4*np.sin(2*np.pi*3.9*f*x)*np.exp(-x*30))*np.exp(-x*14)
def grunt(f,v,d=.32): x=np.linspace(0,1,int(d*SR)); return filt(vowel(buzz(f*(1.12-.25*x)),v,.88),70,2400)*np.sin(np.pi*x)**.5*env(len(x),.02,.12)
def harpsi(f,d): return pluck(f,d,1.0,.9975)*.7+pluck(f*2,d,1.0,.996)*.35
def piano(f,d):
    d=max(d,.5); x=t(d); s=0
    for det in (-.0016,.0019):
        for k in range(1,8): s=s+np.sin(2*np.pi*f*k*(1+det)*np.sqrt(1+.0004*k*k)*x)*np.exp(-x*(1.6+.8*k)*(f/330)**.35)/k**1.25
    return (s+.25*filt(noise(d),900,3500)*np.exp(-x*90))*env(len(x),.002,.12)
def epiano(f,d): x=t(d); return np.sin(2*np.pi*f*x+1.4*np.exp(-x*5)*np.sin(2*np.pi*f*x)+.25*np.exp(-x*18)*np.sin(2*np.pi*14*f*x))*np.exp(-x*1.3)*env(len(x),.004,.2)
def synth(f,d): x=t(d); s=sum(2*((f*(1+q)*x)%1)-1 for q in(-.004,0,.0045)); return filt(s,120,2600)*env(len(x),.015,min(.12,d*.4))*(.6+.4*np.exp(-x*4))
def bass(f,d): x=t(d); return (np.sin(2*np.pi*f*x)+.35*np.sin(4*np.pi*f*x)+.12*np.sin(6*np.pi*f*x))*np.exp(-x*2.2)*env(len(x),.006,.06)
def hall(m,name,wet=1.0,peak=.6):
    r=np.zeros_like(m)
    for dl,g in [(.031,.24),(.047,.2),(.083,.15),(.127,.11),(.19,.07)]: r+=np.roll(m,int(dl*SR))*g*wet
    save(name,m+r,peak,4)
def turn(d,L): m=mix(d+3,L); n=int(d*SR); m[:len(m)-n]+=m[n:]; return m[:n]      # the last notes ring on into the first
W=lambda s:rng.uniform(-s,s)
# ---- furs: bone flute over log drums, and the lads joining in
u=.235; bar=8*u; L=[]
A="D5:3 F5:1 G5:4 | A5:2 G5:2 F5:4 | D5:3 F5:1 G5:2 F5:2 | D5:6 -:2"; B="A5:2 A5:1 C6:1 A5:2 G5:2 | F5:2 G5:2 A5:4 | G5:2 F5:1 G5:1 F5:2 D5:2 | C5:2 D5:6"
form=['d','A','A','g','B','A','g','A']
for si,s in enumerate(form):
    st=si*4*bar
    for b in range(4):
        for k,(e,g) in enumerate([(0,1),(3,.55),(4,.85),(6,.5),(7,.35)]): L.append((st+b*bar+e*u+abs(W(.006)),thump(62 if k in(0,2) else 88),g*.95))
        for e in range(1,8,2): L.append((st+b*bar+e*u+abs(W(.008)),tek(.09,2600),.10))
        if s!='d' or b>1:
            for e,n in [(0,'D4'),(2,'F4'),(3,'D4'),(5,'A3'),(6,'C4')]: L.append((st+b*bar+e*u+abs(W(.006)),log_(hz(n)),.24))
        if s=='g':
            for e,v,f in ([(0,'o',98),(2,'o',98),(4,'a',130)] if b%2==0 else [(0,'o',98),(1.5,'o',110),(3,'a',146),(5,'a',98)]): L+= [(st+b*bar+e*u+abs(W(.015)),grunt(f*k,v),.34) for k in(1,1.5,.75)]
        if si%2 and b==3: L.append((st+b*bar+4*u,grunt(150,'a',.4),.34))
    if s in 'AB':
        for at,n,d in line({'A':A,'B':B}[s],u): L.append((st+at,flute(hz(n),d*.95,.10,.012),.22))
hall(turn(len(form)*4*bar,L),'music_cave',1.3)
# ---- linen: a lute from further south, a reed pipe and a hand drum
u=.205; bar=8*u; L=[]
A="D5:3 Eb5:1 F#5:2 G5:2 | F#5:1 Eb5:1 D5:2 C5:1 D5:3 | Eb5:2 F#5:1 G5:1 A5:2 G5:1 F#5:1 | G5:1 F#5:1 Eb5:2 D5:4"; B="A5:3 Bb5:1 A5:2 G5:2 | A5:1 G5:1 F#5:2 Eb5:1 F#5:3 | G5:2 F#5:1 Eb5:1 F#5:1 Eb5:1 D5:1 C5:1 | D5:8"
form='dAABABdBA'
for si,s in enumerate(form):
    st=si*4*bar
    for b in range(4):
        for e,k in [(0,'D'),(1,'t'),(3,'t'),(4,'D'),(6,'t')]+([(7,'t')] if b%2 else []): L.append((st+b*bar+e*u+abs(W(.005)),thump(98,.4) if k=='D' else tek(.13,900),.85 if k=='D' else .34))
        for e in range(8): L.append((st+b*bar+e*u,tek(.05,5000),.05+.04*(e%2)))
        for e,n in [(0,'D3'),(3,'D3'),(4,'A2' if b%2 else 'D3'),(6,'A3')]: L.append((st+b*bar+e*u,pluck(hz(n),1.3,.25,.998),.42))
    if s!='d':
        for at,n,d in line({'A':A,'B':B}[s],u):
            L.append((st+at+abs(W(.006)),pluck(hz(n)/2,min(1.4,d+.5),.5,.997),.60))
            if d>=2*u: L.append((st+at+u,pluck(hz(n)/2,.6,.4),.26))
            if si>1: L.append((st+at+.01,flute(hz(n),d*.97,.09,.014),.15))
hall(turn(len(form)*4*bar,L),'music_nile',1.2)
# ---- wigs: a harpsichord showing off in three-four
u=.20; bar=6*u; L=[]
A="G4:1 B4:1 D5:2 D5:2 | E5:1 D5:1 C5:2 A4:2 | F#4:1 A4:1 C5:2 C5:2 | D5:1 C5:1 B4:2 G4:2 | G4:1 B4:1 D5:2 G5:2 | F#5:1 E5:1 D5:2 C5:2 | B4:1 A4:1 B4:1 C5:1 A4:2 | G4:4 D4:2"
B="B4:2 B4:1 C5:1 D5:2 | G5:3 F#5:1 E5:2 | A4:2 A4:1 B4:1 C5:2 | F#5:3 E5:1 D5:2 | E5:1 F#5:1 G5:2 B4:2 | C5:1 D5:1 E5:2 A4:2 | B4:1 D5:1 C5:1 B4:1 A4:1 F#4:1 | G4:6"
ch={'A':['G2 B3 D4','A2 C4 E4','D3 C4 F#4','G2 B3 D4','G3 B3 D4','D3 A3 F#4','D3 A3 C4','G2 B3 D4'],'B':['G2 B3 D4','E3 B3 G4','A2 C4 E4','D3 A3 F#4','E3 B3 G4','A2 C4 E4','D3 A3 C4','G2 B3 D4']}
form='AABBAB'
for si,s in enumerate(form):
    st=si*8*bar
    for b in range(8):
        for k,n in enumerate(ch[s][b].split()): L.append((st+b*bar+k*2*u+abs(W(.006)),harpsi(hz(n),1.0 if k else 1.5),.42 if k==0 else .26))
    for at,n,d in line({'A':A,'B':B}[s],u):
        L.append((st+at+abs(W(.006)),harpsi(hz(n),min(1.5,d+.45)),.62))
        if d>=3*u: L+=[(st+at+d-2*u+i*.055,harpsi(hz(n,2 if i%2==0 else 0),.4),.30) for i in range(4)]
        if si in(3,5): L.append((st+at,flute(hz(n),d*.95,.03),.09))
hall(turn(len(form)*8*bar,L),'music_wigs',1.2)
# ---- soot: a pub piano that has had a few, and a train
u=.152; bar=8*u; L=[]
A="E4:1 G4:1 C5:2 E5:1 G4:1 C5:2 | E5:1 G5:2 E5:1 D5:1 C5:3 | F4:1 A4:1 C5:2 F5:1 A4:1 C5:2 | E5:1 D#5:1 E5:1 C5:1 G4:4 | A4:1 C#5:1 E5:2 G5:1 E5:1 C#5:2 | D5:1 F#5:2 A5:1 F#5:2 D5:2 | G5:1 F5:1 D5:1 B4:2 D5:1 F5:2 | E5:1 C5:1 G4:1 C5:5"
B="A5:2 F5:1 C5:2 F5:1 A5:2 | G5:2 E5:1 C5:2 E5:1 G5:2 | F5:1 E5:1 D5:1 B4:2 G4:1 B4:2 | C5:1 E5:2 G5:1 C5:4 | A5:2 F5:1 C5:2 F5:1 A5:2 | G5:2 E5:1 C5:2 E5:1 G5:2 | F#5:1 A5:1 D5:2 F#5:1 D5:1 A4:2 | G5:1 D5:1 F5:1 B4:1 C5:4"
C={'C':('C3','G2','E4 G4'),'F':('F2','C3','A3 C4'),'A':('A2','E3','G3 C#4'),'D':('D3','A2','F#3 C4'),'G':('G2','D3','F3 B3')}; ch={'A':'CCFCADGC','B':'FCGCFCDC'}
form='AABBABA'
for si,s in enumerate(form):
    st=si*8*bar
    for b in range(8):
        lo,hi,c=C[ch[s][b]]
        for e in(0,4): L.append((st+b*bar+e*u,piano(hz(lo if e==0 else hi),.7),.55)); L+=[(st+b*bar+(e+2)*u,piano(hz(n),.3),.28) for n in c.split()]
        for e in range(0,8,2): L.append((st+b*bar+e*u,filt(noise(.16),300,2600)*np.exp(-t(.16)*22),.10 if e%4 else .17))
    for at,n,d in line({'A':A,'B':B}[s],u): j=abs(W(.008)); L+=[(st+at+j,piano(hz(n),d+.25),.50),(st+at+j,piano(hz(n)*2,d+.2),.20)]
hall(turn(len(form)*8*bar,L),'music_soot',.7)
# ---- glass: something for the lift
u=60/98/2; bar=8*u; L=[]
CH=[('A2','A3 C4 E4 G4'),('F2','A3 C4 E4 F4'),('C3','G3 B3 E4 G4'),('G2','G3 B3 D4 A4')]
A="E5:1 G5:2 A5:1 G5:2 E5:2 | D5:1 E5:2 D5:1 C5:4 | E5:1 G5:2 C6:1 B5:2 G5:2 | A5:3 G5:1 D5:4"; B="A5:1 -:1 A5:1 G5:1 E5:2 G5:2 | A5:1 G5:1 E5:2 C5:4 | G5:1 -:1 G5:1 E5:1 G5:2 B5:2 | A5:2 G5:1 E5:1 D5:4"
form='iAABiAB'
for si,s in enumerate(form):
    st=si*4*bar
    for b,(r,c) in enumerate(CH):
        for e,d in ((0,3),(3,5)): L+=[(st+(b*8+e)*u+i*.006,epiano(hz(n),d*u),.20) for i,n in enumerate(c.split())]
        for e,d,up in ((0,1.6,0),(3,1,0),(4,1.4,0),(6,.8,12),(7,.8,0)): L.append((st+(b*8+e)*u,bass(hz(r,up),d*u),.55))
        if not(si==0 and b<2):
            for e in(0,4,5) if b%2 else (0,3,4): L.append((st+(b*8+e)*u if e!=4 else st+(b*8+4)*u,thump(52,.35),.80)) if e!=4 else None
            for e in(2,6): L.append((st+(b*8+e)*u,filt(noise(.18),900,8000)*np.exp(-t(.18)*24)+.5*knock(190,.18,.1),.30))
            for e in range(16): L.append((st+(b*8+e*.5)*u+(.018 if e%2 else 0),filt(noise(.05),7000)*np.exp(-t(.05)*70),.09 if e%2 else .15))
    if s!='i':
        for at,n,d in line({'A':A,'B':B}[s],u): L+=[(st+at,synth(hz(n),d*.92),.10),(st+at+3*u,synth(hz(n),d*.7),.03)]
hall(turn(len(form)*4*bar,L),'music_glass',.7)
# ---- domes: floating, with something singing over the top that may not be a person
def pad_(f,d): x=t(d); s=sum(np.sin(2*np.pi*f*(1+q)*x+.6*np.sin(2*np.pi*f*(1-q)*x)) for q in(-.003,.0,.0035)); return filt(s,120,1800)*np.minimum(1,x/(d*.35))*np.minimum(1,(d-x)/(d*.3))
def pip(f,d): x=t(d); return (np.sin(2*np.pi*f*x+1.1*np.exp(-x*14)*np.sin(2*np.pi*2*f*x)))*np.exp(-x*6.5)*env(len(x),.003,.05)
def ghost(f,d,fr): x=t(d); q=fr+(f-fr)*(1-np.exp(-x*16)); v=1+.011*np.sin(2*np.pi*5.4*x)*np.minimum(1,x*2.5); ph=2*np.pi*np.cumsum(q*v)/SR; return (np.sin(ph)+.18*np.sin(2*ph)+.05*np.sin(3*ph))*env(len(x),.05,.14)
u=60/92/2; bar=8*u; L=[]
CH=[('D2','D4 F#4 A4 E5'),('B1','D4 F#4 B4 C#5'),('G2','D4 G4 B4 F#5'),('A2','E4 A4 B4 C#5')]
A="F#5:3 E5:1 A5:4 | F#5:3 D5:1 C#5:4 | B4:2 D5:2 G5:3 F#5:1 | E5:6 -:2"; B="A5:2 B5:2 A5:3 F#5:1 | D5:2 F#5:2 B5:4 | B5:1 A5:1 G5:2 D5:4 | C#5:3 E5:1 A5:4"
form='iAAiBBA'
for si,s in enumerate(form):
    st=si*4*bar
    for b,(r,c) in enumerate(CH):
        n=c.split(); L+=[(st+b*bar,pad_(hz(q),bar*1.15),.085) for q in n[:3]]
        for e,d in ((0,2.6),(3,1.4),(5,2.2)): L.append((st+(b*8+e)*u,bass(hz(r),d*u),.45))
        for e in range(16):
            q=n[(0,2,1,3,2,1,3,2)[e%8]]; v=.10+.05*(e%4==0)+.03*np.sin(e+b); L+=[(st+(b*8+e*.5)*u,pip(hz(q,12 if e%8 in(3,6) else 0),.5),v),(st+(b*8+e*.5+1.5)*u,pip(hz(q,12),.4),v*.28)]
        if s!='i' or b>1:
            for e in(0,4): L.append((st+(b*8+e)*u,thump(48,.35),.62))
            for e in(2,6): L.append((st+(b*8+e)*u,filt(noise(.16),1400,9000)*np.exp(-t(.16)*30),.18))
            for e in(1,3,5,7): L.append((st+(b*8+e)*u,filt(noise(.04),8000)*np.exp(-t(.04)*90),.10))
    if s!='i':
        fr=hz('D5')
        for at,n,d in line({'A':A,'B':B}[s],u): L.append((st+at,ghost(hz(n),d*1.02,fr),.13)); fr=hz(n)
hall(turn(len(form)*4*bar,L),'music_future',1.1)
# ---- robots: a word or two each
def bip(f0,f1,d,m=3.0): x=t(d); f=np.interp(x,[0,d],[f0,f1]); ph=2*np.pi*np.cumsum(f)/SR; return np.sin(ph+m*np.sin(ph*.5)*np.exp(-x*6))*env(len(x),.006,.03)
for i,w in enumerate((((520,700,.10),(700,640,.07),(880,1180,.13)),((900,620,.12),(560,760,.09)),((640,640,.06),(820,820,.06),(640,1000,.08),(1000,720,.15)))):
    at=0; o=[]
    for a,b,d in w: o.append((at,bip(a,b,d),.8)); at+=d+.035
    save('beep%d'%i,mix(at+.1,o),.45,4)
# ---- what each invention sounds like
x=t(2.6); roar=filt(noise(2.6),60,1400)*np.interp(x,[0,.12,.6,2.6],[0,1,.55,0])*(1+.5*filt(rng.standard_normal(len(x)),hi=14)/.03*.2)
save('inv_fire',mix(2.7,[(0,filt(noise(.12),1500,8000)*np.exp(-t(.12)*40),.7),(.28,filt(noise(.12),1500,8000)*np.exp(-t(.12)*40),.8),(.55,roar[:int(2.0*SR)],1)]+[(.8+i*.13+W(.05),tek(.04,1800),.5) for i in range(12)]+[(.6,thump(55,.9),1.2)]),.6,4)
save('inv_wheel',mix(2.6,[(i*.17*(1-.03*i),thump(74+3*i,.25)+.4*filt(noise(.25),200,1200)*np.exp(-t(.25)*16),.5+.05*i) for i in range(9)]+[(1.45,blip(300,900,.18) if 'blip' in globals() else tek(),.3),(1.75,filt(noise(.7),400,3500)*np.exp(-t(.7)*6),.9),(1.75,thump(60,.6),.8)]),.6,4)
ring=lambda f:sum(a*np.sin(2*np.pi*f*r*t(1.6))*np.exp(-t(1.6)*k) for r,a,k in((1,1,3),(2.76,.7,4.5),(5.4,.45,7),(8.9,.25,11)))
save('inv_iron',mix(2.8,[(0,ring(620),.9),(0,knock(300,.15,.9),.8),(.42,ring(655),.8),(.42,knock(300,.15,.9),.7),(.84,ring(700),1),(.84,knock(300,.15,.9),.9),(1.15,filt(noise(1.5),2500,9000)*np.exp(-t(1.5)*2.4),.30)]),.55,4)
save('inv_print',mix(2.6,[(q,g*1.0,1) for q,g in [(0,filt(np.sign(np.sin(2*np.pi*np.cumsum(np.interp(t(.7),[0,.7],[46,80]))/SR)),300,1500)*.35),(.75,thump(70,.4)*1.2),(.75,knock(240,.2,.9)),(1.15,filt(noise(.35),1400,7000)*np.sin(np.pi*t(.35)/.35)**3*.5),(1.55,thump(70,.4)*1.2),(1.55,knock(240,.2,.9)),(1.95,filt(noise(.35),1400,7000)*np.sin(np.pi*t(.35)/.35)**3*.5)]]),.55,4)
d=2.0; x=t(d); wh=sum(np.sin(2*np.pi*np.cumsum(f*(1-.10*np.exp(-x*9)-.05*(x>1.7)*(x-1.7)))/SR) for f in(587,740,880))+.9*filt(noise(d),900,5000)
save('inv_steam',mix(3.4,[(i*.19,filt(noise(.18),200,2600)*np.exp(-t(.18)*17),.9) for i in range(6)]+[(1.2,wh*np.interp(x,[0,.08,1.6,2.0],[0,1,.9,0]),.30)]),.5,4)
def zap(d): x=t(d); return filt(np.sign(np.sin(2*np.pi*100*x))*(rng.standard_normal(len(x))*.8+.6)*(filt(rng.standard_normal(len(x)),hi=30)>0),500,9000)*env(len(x),.002,.04)
hum=sum(np.sin(2*np.pi*f*t(1.7))/k for k,f in enumerate((100,200,300,500),1))*np.interp(t(1.7),[0,.3,1.4,1.7],[0,1,.8,0])
save('inv_zap',mix(3.0,[(0,zap(.12),.9),(.25,zap(.07),.7),(.55,zap(.38),1),(.95,thump(58,.6),.9),(1.0,hum,.22),(1.05,bell(1175,1.8),.22),(1.2,bell(1568,1.7),.22)]),.55,4)
wake=[(0,filt(np.interp(t(1.1),[0,1.1],[0,1])*np.sin(2*np.pi*np.cumsum(np.interp(t(1.1),[0,1.1],[60,330]))/SR),60,1600)*env(int(1.1*SR),.05,.1),.45),(1.12,knock(260,.15,.6),.7),(1.2,bip(420,900,.16),.55),(1.42,bip(900,700,.10),.5),(1.56,bip(700,1250,.20),.6)]
save('inv_robot',mix(3.0,wake+[(1.95,bell(1175,1.0),.20),(2.05,bell(1760,.9),.16)]),.55,4)
