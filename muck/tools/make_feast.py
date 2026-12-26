"""The noises for the days worth having: two rockets, two jigs, a carol, a creak in the night, and the horn that means trouble.
The tunes are all old enough to belong to everybody: The Irish Washerwoman, Shepherd's Hey, Deck the Halls."""
import os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'make_audio.py')).read().split('# effects')[0])
N={'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11}
def hz(n): return 440*2**((N[n[0]]+('#' in n)+12*(int(n[-1])+1)-69)/12)
def fiddle(f,d):
    n=int((d+.05)*SR); x=np.arange(n)/SR; vib=1+.004*np.sin(2*np.pi*5.8*x)*np.minimum(1,x*6); ph=np.cumsum(f*vib)/SR; s=sum(np.sin(2*np.pi*ph*k)/k**1.15*(1+.35*np.cos(k*1.7)) for k in range(1,13) if f*k<9000)
    return filt(s+.10*filt(rng.standard_normal(n),2000,7000),220,5200)*env(n,.012,.06)
def pipe(f,d):
    n=int((d+.04)*SR); x=np.arange(n)/SR; return (np.sin(2*np.pi*f*x*(1+.0008*np.sin(2*np.pi*5.2*x)))+.22*np.sin(4*np.pi*f*x)+.06*filt(rng.standard_normal(n),f*.8,f*2.2))*env(n,.018,.05)
def drum(g=1): return knock(95,.18,.35)*g
def tune(s,b): 
    o=[];at=0
    for w in s.split():
        n,l=w.split(':') if ':' in w else (w,'1'); l=float(l)
        if n!='-': o.append((at*b,n,l*b))
        at+=l
    return o,at*b
def room(x,k=.22):
    y=x.copy()
    for d,g in ((.031,.6),(.047,.5),(.083,.38),(.127,.27),(.19,.18)): i=int(d*SR); y[i:]+=x[:-i]*g*k*2
    return y
def band(s,b,voices,beat,extra=[]):
    n,l=tune(s,b); p=[]
    for f,o,g in voices: p+=[(a,f(hz(q)*2**o,d*.94),g) for a,q,d in n]
    p+=[(i*beat,drum(1 if i%2==0 else .55),.7) for i in range(int(l/beat))]+extra; return room(mix(l+.5,p))
wash="D5 C5 B4 G4 G4 D4 G4 G4 B4 G4 B4 D5 C5 B4 C5 A4 A4 E4 A4 A4 C5 A4 C5 E5 D5 C5 B4 G4 G4 D4 G4 G4 B4 G4 B4 D5 C5 B4 C5 B4 C5 A4 D5 C5 B4 G4 G4 G4:3"
save('jig',band(wash,.158,[(fiddle,0,.8),(pipe,1,.35)],.158*3),.62,4)
hey="G4 A4 B4 G4 C5:1 B4 A4:2 F#4 G4 A4 F#4 B4:1 A4 G4:2 G4 A4 B4 G4 C5:1 B4 A4 D5 B4 G4 A4 F#4 G4:4 D5:2 B4 D5 C5:1 B4 A4:2 D5:2 B4 D5 C5:1 B4 A4:2 G4 A4 B4 G4 C5:1 B4 A4 D5 B4 G4 A4 F#4 G4:4"
save('jig2',band(hey,.155,[(pipe,1,.7),(fiddle,0,.45)],.31),.62,4)
deck="C5:3 A#4:1 A4:2 G4:2 F4:2 G4:2 A4:2 F4:2 G4 A4 A#4 G4 A4:3 G4:1 F4:2 E4:2 F4:4 C5:3 A#4:1 A4:2 G4:2 F4:2 G4:2 A4:2 F4:2 G4 A4 A#4 G4 A4:3 G4:1 F4:2 E4:2 F4:4"
n,l=tune(deck,.142); sl=[(i*.142,filt(noise(.09),5200,11000)*np.exp(-t(.09)*46),.55 if i%4==0 else .25) for i in range(int(l/.142))]
save('carol',room(mix(l+2,[(a,bell(hz(q)*2,1.8),.5) for a,q,d in n]+[(a,pipe(hz(q),d),.35) for a,q,d in n]+sl),.3),.62,4)
def boom(d,f,hi):
    x=t(d); b=filt(noise(d),35,hi)*np.exp(-x*5.5)+1.2*np.sin(2*np.pi*f*x*np.exp(-x*1.5))*np.exp(-x*7); c=np.zeros(len(x))
    for _ in range(46): i=int(rng.uniform(.18,d-.15)*SR); m=int(.012*SR); c[i:i+m]+=rng.standard_normal(m)*np.linspace(1,0,m)*rng.uniform(.1,.55)*(1-i/len(x))
    return b+.55*filt(c,1800,9000)
for i,(f,hi) in enumerate(((62,1500),(84,2400))):
    w=t(.52); up=np.sin(2*np.pi*np.cumsum(np.linspace(900+300*i,2300+500*i,len(w)))/SR)*np.linspace(.05,1,len(w))*np.exp(-((w-.42)/.2)**2)+.35*filt(noise(.52),1500,7000)*np.linspace(.6,.1,len(w))
    save(f'rocket{i}',room(mix(2.5,[(0,up,.22),(.55,boom(1.8,f,hi),1)]),.35),.8,4)
x=t(4.2); door=filt(np.sign(np.sin(2*np.pi*np.cumsum(np.interp(x,[0,1.2,1.9,4.2],[70,150,95,60]))/SR))*np.interp(x,[0,.2,1.5,1.9,4.2],[0,.6,.9,0,0]),350,2600)
owl=lambda a:(a,mix(1.3,[(0,pipe(370,.16),.8),(.32,pipe(392,.55)*np.linspace(1,.6,len(pipe(392,.55))),1)]),.55)
save('spook',room(mix(5.4,[(0,door,.7),owl(2.0),owl(3.7),(1.2,filt(noise(4.0),180,700)*np.sin(np.pi*t(4.0)/4.0)**2,.5)]),.45),.6,4)
def horn(f,d): n=int(d*SR); x=np.arange(n)/SR; ph=np.cumsum(f*np.interp(x,[0,.12,d],[.93,1,1.0]))/SR; return filt(sum(np.sin(2*np.pi*ph*k)/k**.8 for k in range(1,14))+.1*rng.standard_normal(n),90,1500)*env(n,.09,.25)
save('horn',room(mix(4.2,[(0,horn(147,1.1),1),(1.25,horn(147,.35),1),(1.7,horn(220,2.0),1)]),.45),.75,4)
