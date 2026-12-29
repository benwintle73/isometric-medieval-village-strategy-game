"""The later sounds: church bells, a cheer, pigs, sheep, shears and a spade. Same tools as make_audio.py"""
import os
F=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../make_audio.py'); s=open(F).read()
exec(compile(s[:s.index('# effects')].replace('__file__','F'),F,'exec')); i=s.index('VOW'); exec(s[i:s.index("save('huh'")]) ; rng=np.random.default_rng(9)
P=[784,698,659,587,523,494,440,392]
save('bells',mix(6.5,[(i*.27+rng.uniform(0,.03),bell(P[i%8]*.75 if i<16 else P[(i*3)%8]*.75,3.2),.8) for i in range(17)]),.55,4)
def yay(f,d): n=int(d*SR); y=np.linspace(0,1,n); return vowel(buzz(f*(1+.35*np.sin(np.pi*y**.7))*(1+.02*np.sin(2*np.pi*5.5*y*d))),'e' if rng.random()<.5 else 'a',1+.3*(f>180))*np.sin(np.pi*y)**.5
save('cheer',mix(2.4,[(rng.uniform(0,.45),yay(f,rng.uniform(1.1,1.8)),.6) for f in (110,128,142,165,205,232,255,290,330)]+[(.1,filt(noise(2.1),900,6000)*(rng.random(int(2.1*SR))>.9993).astype(float).cumsum()%2*0+filt(noise(2.1),1200,5000)*.10,1)]+[(rng.uniform(.1,2),filt(noise(.05),700,5200)*np.exp(-t(.05)*70),.5) for _ in range(46)]),.6,4)
def oink(f,d): n=int(d*SR); y=np.linspace(0,1,n); return (vowel(buzz(f*(1+.5*np.sin(np.pi*y)))*(1+.9*np.sign(np.sin(2*np.pi*(34+8*y)*y*d))),'u',1.5)+.3*filt(noise(d)[:n],600,2600)*(1+np.sin(2*np.pi*38*y*d)))*np.sin(np.pi*y)**.5
save('oink0',mix(.95,[(0,oink(105,.24),.8),(.30,oink(130,.17),1),(.55,oink(98,.32),.9)]),.5,4); save('oink1',mix(.6,[(0,oink(150,.42),1)]),.5,4)
def baa(f,d): n=int(d*SR); y=np.linspace(0,1,n); return vowel(buzz(f*(1-.12*y)*(1+.05*np.sign(np.sin(2*np.pi*8.5*y*d)))),'a',1.15)*(.55+.45*np.sin(2*np.pi*8.5*y*d)**2)*env(n,.05,.2)
save('baa0',baa(265,.95),.5,4); save('baa1',baa(330,.75),.45,4)
sn=lambda: mix(.16,[(0,filt(noise(.07),2600,9000)*np.linspace(.2,1,int(.07*SR)),.6),(.075,np.sin(2*np.pi*3400*t(.07))*np.exp(-t(.07)*70),.7)])
save('snip',mix(.75,[(i*.24,sn(),1) for i in range(3)]),.3,4)
save('dig',mix(.7,[(0,filt(noise(.22),500,3600)*np.exp(-t(.22)*12),.7),(0,knock(95,.18,.8),.6),(.38,filt(noise(.25),300,1800)*np.exp(-t(.25)*16),.6)]),.45,4)
# gunpowder under a building: the crack, the thump, the rumble, and then the bits landing
def boom():
    d=3.4; x=t(d); low=np.sin(2*np.pi*(34*x+46*(1-np.exp(-x*7))/7))*np.exp(-x*2.6); body=filt(noise(d),30,420)*np.exp(-x*2.3); crack=filt(noise(d),700,9000)*np.exp(-x*22)
    return np.tanh(1.6*mix(d,[(0,low,1.3),(0,body/np.max(np.abs(body)),1.1),(0,crack,.35)]+[(rng.uniform(.7,2.7),knock(rng.uniform(90,520),.14,.7),rng.uniform(.10,.30)) for _ in range(26)]))
save('boom',boom(),.8,5)
# the constable has a whistle, with a pea in it
def whistle(d): x=t(d); f=2450*(1+.035*np.sign(np.sin(2*np.pi*27*x))); return (np.sin(2*np.pi*np.cumsum(f)/SR)+.25*np.sin(4*np.pi*np.cumsum(f)/SR)+.10*filt(noise(d)[:len(x)],1800,6000))*env(len(x),.02,.06)
save('whistle',mix(.95,[(0,whistle(.22),1),(.30,whistle(.60),1)]),.30,4)
# weather, and worse
def thunder(d,near): x=t(d); n=noise(d)[:len(x)]; low=filt(n,18,130); low/=np.max(np.abs(low)); roll=sum(np.exp(-((x-c)/w)**2)*g for c,w,g in ((.18,.16,1),(.7,.35,.75),(1.5,.5,.6),(2.6,.8,.4))); crack=filt(noise(d)[:len(x)],500,8000)*(np.exp(-x*16)+.5*np.exp(-np.abs(x-.13)*40)); return np.tanh(1.8*(low*roll+(.8*crack/np.max(np.abs(crack)) if near else 0)))
save('thunder0',thunder(4.4,True),.8,5); save('thunder1',thunder(4.4,False),.55,5)
def quake(): d=9.0; x=t(d); n=filt(noise(d)[:len(x)],16,95); n/=np.max(np.abs(n)); e=np.sin(np.pi*np.clip(x/d,0,1))**.6; rat=filt(noise(d)[:len(x)],1500,6000)*(np.sin(2*np.pi*11*x)>.55)*e; return np.tanh(2*n*e*(1+.4*np.sin(2*np.pi*6.5*x)))+.10*rat/np.max(np.abs(rat))
save('quake',mix(9.0,[(0,quake(),1)]+[(rng.uniform(1,7.6),knock(rng.uniform(120,700),.16,.7),rng.uniform(.08,.22)) for _ in range(24)]),.7,5)
def loop(x,k=.5): m=int(k*SR); w=np.linspace(0,1,m)**.5; y=x[m:].copy(); y[-m:]=y[-m:]*w[::-1]+x[:m]*w; return y      # the end runs into the beginning
def howl(): d=10.5; x=t(d); g=1+.5*np.sin(2*np.pi*x/5)+.3*np.sin(2*np.pi*x/2+1); a=filt(noise(d)[:len(x)],90,420); b=filt(noise(d)[:len(x)],430,720)*(1+.7*np.sin(2*np.pi*x/2.5+2)); return a/np.max(np.abs(a))*g+.55*b/np.max(np.abs(b))*g
save('amb_wind',loop(howl()),.55,4)
def crackle(): d=6.5; x=t(d); b=filt(noise(d)[:len(x)],60,500); y=.35*b/np.max(np.abs(b))*(1+.3*np.sin(2*np.pi*x/1.5)); return mix(d,[(0,y,1)]+[(rng.uniform(0,6.3),filt(noise(.03),900,7000)*np.exp(-t(.03)*rng.uniform(120,300)),rng.uniform(.15,.9)) for _ in range(150)])
save('amb_fire',loop(crackle()),.5,4)
save('firebell',mix(3.6,[(i*.17,bell(1180 if i%2 else 1110,.9),.7+.2*(i%2)) for i in range(17)]),.45,4)
save('splash',mix(.8,[(0,filt(noise(.7),700,5200)*np.exp(-t(.7)*7),.9),(.02,filt(noise(.3),200,900)*np.exp(-t(.3)*12),.6)]),.4,4)
# rats, and a wheel going round
def squeak(f,d): x=t(d); return np.sin(2*np.pi*np.cumsum(f*(1+.35*np.sin(np.pi*x/d)+.03*np.sin(2*np.pi*34*x)))/SR)*np.sin(np.pi*x/d)**.7
save('squeak',mix(1.1,[(q,squeak(rng.uniform(1900,2900),rng.uniform(.06,.14)),rng.uniform(.4,1)) for q in(0,.13,.31,.44,.62,.80)]),.22,4)
def paddles():
    d=8.5; x=t(d); b=filt(noise(d)[:len(x)],350,3200); b/=np.max(np.abs(b)); y=.30*b*(1+.6*np.sin(2*np.pi*x/.8))
    return mix(d,[(0,y,1)]+[(i*.8+rng.uniform(.0,.06),knock(rng.uniform(95,130),.18,.5),.40) for i in range(10)]+[(i*1.6+.4,np.sin(2*np.pi*np.cumsum(330+90*np.sin(2*np.pi*3*t(.4)))/SR)*np.sin(np.pi*t(.4)/.4)**2*filt(noise(.4),200,1200)[:len(t(.4))]*3,.25) for i in range(5)])
save('amb_mill',loop(paddles()),.40,4)
