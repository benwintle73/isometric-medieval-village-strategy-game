"""A shower on leaves and thatch, eleven seconds that join up. Made from nothing but noise."""
import numpy as np, subprocess, os, wave, tempfile
SR=44100; N=11*SR; rng=np.random.default_rng(11); OUT=os.path.join(os.path.dirname(__file__),'..','assets','audio','amb_rain.ogg')
def band(x,lo,hi):      # done round a circle, so the end meets the start
    F=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(F/(1+(lo/np.maximum(f,1))**4)/(1+(f/hi)**4),len(x))
x=.6*band(rng.standard_normal(N),500,5200)+.5*band(rng.standard_normal(N),120,900)
drops=np.zeros(N)
for _ in range(1500):
    i=rng.integers(N); n=int(rng.uniform(.004,.02)*SR); y=np.arange(n)/SR; d=np.sin(2*np.pi*rng.uniform(900,3600)*y)*np.exp(-y*260)*rng.uniform(.1,.7)**2
    drops[(i+np.arange(n))%N]+=d
x=x/np.abs(x).max()+.9*drops; x*=1+.12*np.sin(2*np.pi*2*np.arange(N)/N); x*=.55/np.abs(x).max()
f=tempfile.mktemp('.wav')
with wave.open(f,'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
subprocess.run(['ffmpeg','-y','-loglevel','error','-i',f,'-c:a','libvorbis','-q:a','3',OUT],check=True); os.remove(f)
