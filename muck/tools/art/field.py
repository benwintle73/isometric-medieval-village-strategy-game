"""Real recordings, all CC0, cut from the clips collected in ESC-50 (github.com/karolpiczak/ESC-50, folder audio/, sources in its LICENSE file).
field.py <folder with the clips>"""
import sys,os,subprocess
import numpy as np, soundfile as sf
from scipy.signal import butter,sosfilt
A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/audio/'); D=sys.argv[1]; SR=44100
CUT={ # name: loudness, high-pass, then pieces of (clip, from, to)
'cry':(.13,220,[('3-152007-C-20',.05,1.70),('3-152007-C-20',2.85,4.75)]),
'snore0':(.10,60,[('3-151557-B-28',1.35,3.2)]),'snore1':(.10,60,[('2-52001-A-28',0,1.9)]),
'moo':(.14,60,[('3-163727-A-3',0,2.15)]),'cluck':(.09,250,[('3-187549-B-6',1.15,2.0)]),'rooster':(.10,250,[('3-154957-A-1',.25,3.0)]),
'sneeze0':(.12,80,[('2-82538-A-21',.25,1.2)]),'sneeze1':(.12,120,[('3-150231-A-21',.35,1.05)]),
'laugh0':(.11,80,[('3-119459-A-26',.05,2.0)]),'laugh1':(.11,150,[('3-118487-A-26',.65,2.1)])}
LOOP={'amb_day':(.022,500,['4-187769-A-14','4-223127-A-14','4-187769-B-14','2-122616-A-14']),'amb_night':(.022,300,['4-202749-A-13','4-181362-A-13','4-195707-A-13'])}
def get(f): a,r=sf.read(f'{D}/{f}.wav'); assert r==SR; return a if a.ndim==1 else a.mean(1)
def out(n,a,q):
    print(n,'%.1fs peak %.2f'%(len(a)/SR,abs(a).max())); sf.write('/tmp/_f.wav',a.astype(np.float32),SR); subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/_f.wav','-ac','1','-c:a','libvorbis','-q:a',str(q),A+n+'.ogg'],check=True); os.remove('/tmp/_f.wav')
def level(a,l): e=np.sqrt(np.convolve(a*a,np.ones(2205)/2205,'same')); on=e>e.max()*.25; a=a/np.sqrt(np.mean(a[on]**2))*l; return np.tanh(a*1.3)/1.3
for n,(l,hp,ps) in CUT.items():
    got=[]
    for f,s,e in ps:
        a=sosfilt(butter(2,hp,'high',fs=SR,output='sos'),get(f))[int(s*SR):int(e*SR)]; w=np.ones(len(a)); i,o=int(.012*SR),int(.18*SR); w[:i]=np.linspace(0,1,i); w[-o:]*=np.linspace(1,0,o)**1.5; got+=[level(a*w,l),np.zeros(int(.12*SR))]
    out(n,np.concatenate(got[:-1]),4)
for n,(l,hp,fs) in LOOP.items():
    X=int(1.1*SR); fi=np.sin(np.linspace(0,np.pi/2,X)); tr=[]
    for f in fs:
        a=sosfilt(butter(2,hp,'high',fs=SR,output='sos'),get(f)); a=np.trim_zeros(a); a=a/np.sqrt(np.mean(a*a))*l; a=np.clip(a,-l*5,l*5); a[:X]*=fi; a[-X:]*=fi[::-1]; tr.append(a)
    N=sum(len(a)-X for a in tr); y=np.zeros(N); p=0
    for a in tr: y[(p+np.arange(len(a)))%N]+=a; p+=len(a)-X
    out(n,y,3)
