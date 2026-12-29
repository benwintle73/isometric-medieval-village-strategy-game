"""Which lines are spoken by which voice, and packing the recordings into voices/: full for computers and tablets, small for phones.
act.py records them; then     voices.py pack <folder with the recordings>"""
import sys,re,os,json,struct,subprocess,hashlib
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../..')
src=open(R+'/defs.gd').read(); src=src[src.index('const TALK'):]; src=src[:src.index('\n}')]
src+=open(R+'/era.gd').read()      # what they say in each age
TALK={k:json.loads('['+v+']') for k,v in re.findall(r'"(\w+)": \[(.*)\]',src)}
PLAY=('swing','seesaw','slide','play')      # only ever children
THIRD=lambda k:k[1:2]=='_' and k!='kid' or k in('risen','raid','pub','tipsy','xmas','newyear','easter','paddy','spook','valentine','harvest','summer','cheese','race','lodger','wreck','boom','police','thief','fire','quake','storm','twister','mill','smoke','rats')      # shared out: see Sim.knows
ADULT=['love','baby','milk','fight','soldier','wizard','priest','select','pester','idle','idle_m','idle_f','chop','mine','pardon','nookie','gym','flex_m','flex_f','salon_f','glow_f','barber_m','trim_m','flirt_m','flirt_f','coy_m','coy_f','fish','ward','pig','sheep','coat','sick_leg','sick_belly','sick_rash','sick_flu','sick_itch','doc_leg','doc_belly','doc_rash','doc_flu','doc_itch','doc_hurt','vicar','guest','vow_m','vow_f','propose_m','yes_f','no_f','won_m','lost_m']+[f'n{i}_{s}' for i in range(5) for s in 'mf']   # never said by a child
N=int(os.environ.get('CAST','6')); CAST=[f'man{i}' for i in range(N)]+[f'girl{i}' for i in range(N)]+['kid0','kid1']
def jobs():
    for v in CAST:
        for k,ls in TALK.items():
            kid=k=='kid' or k[1:]=='_kid' or k in PLAY
            if v[:3]=='kid' and (k in ADULT or THIRD(k) and not kid) or v[:3]!='kid' and kid: continue
            if k.endswith('_m') and v[:3]!='man' or k.endswith('_f') and v[:4]!='girl': continue
            for i,l in enumerate(ls):
                if not THIRD(k) or kid or i%3==int(v[-1])%3: yield v,l
def name(v,l): return v+'_'+hashlib.md5(l.encode()).hexdigest()[:10]
def tidy(a,r):      # silence off both ends, everybody equally loud
    import numpy as np
    from scipy.signal import butter,sosfilt
    a=sosfilt(butter(2,70,'high',fs=r,output='sos'),a); e=np.sqrt(np.convolve(a*a,np.ones(r//50)/(r//50),'same')); on=np.where(e>e.max()*.05)[0]; a=a[max(0,on[0]-r//50):on[-1]+r//12]; e=e[max(0,on[0]-r//50):][:len(a)]
    a=a/np.sqrt(np.mean(a[e>e.max()*.2]**2))*.17; a=np.tanh(a*1.15)/1.15; n=r//25; a[-n:]*=np.linspace(1,0,n); return np.concatenate([a,np.zeros(r//25)]).astype(np.float32)
if __name__=='__main__':   # every ogg file opens with the same 3.6 KB of tables, so those are kept once and put back on when a line is played
    import numpy as np, soundfile as sf
    from concurrent.futures import ThreadPoolExecutor
    from scipy.signal import resample_poly
    o=sys.argv[2]; os.makedirs(R+'/voices',exist_ok=True)
    def one(job):
        v,l,kind,opts=job; a,r=sf.read(f'{o}/{name(v,l)}.wav',dtype='float32'); a=resample_poly(tidy(a,r),240,round(r/100)).astype(np.float32); f=f'{o}/{name(v,l)}_{kind}'; sf.write(f+'.pcm.wav',a,24000)
        subprocess.run(['ffmpeg','-v','error','-y','-i',f+'.pcm.wav',*opts,'-ac','1','-fflags','+bitexact','-flags:a','+bitexact','-c:a','libvorbis','-f','ogg',f+'.oga'],check=True); b=open(f+'.oga','rb').read(); os.remove(f+'.pcm.wav'); os.remove(f+'.oga'); return v,l,b,round(len(a)/24000,3)
    for kind,opts in (('full',['-q:a','5']),('small',['-ar','16000','-q:a','1'])):
        got=list(ThreadPoolExecutor(4).map(one,[(v,l,kind,opts) for v,l in jobs()])); b=got[0][2]; cut=[i for i in range(len(b)-4) if b[i:i+4]==b'OggS'][2]; lead=b[:cut]; raw=lead; head={'lead':cut,'say':{}}
        for v,l,b,d in got: assert b[:cut]==lead; head['say'].setdefault(v,{})[l]=[len(raw),len(b)-cut,d]; raw+=b[cut:]
        h=json.dumps(head).encode(); open(f'{R}/voices/voices_{kind}.bin','wb').write(struct.pack('<I',len(h))+h+raw); print(kind,len(got),'lines',len(raw)//1024,'KB')
