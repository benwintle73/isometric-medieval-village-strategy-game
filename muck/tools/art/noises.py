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
