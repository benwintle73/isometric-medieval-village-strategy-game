"""Speaks every line in defs.gd TALK and packs the lot into voices/: full for computers and tablets, small for phones.
voices.py say <folder with k.onnx and vo/> <out folder> <part> <parts>     then     voices.py pack <out folder>
Voices are Kokoro-82M (Apache 2.0): british men and women, and two pitched up for the children."""
import sys,re,os,json,struct,subprocess,hashlib
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../..')
src=open(R+'/defs.gd').read(); src=src[src.index('const TALK'):]; src=src[:src.index('\n}')]
TALK={k:json.loads('['+v+']') for k,v in re.findall(r'"(\w+)": \[(.*)\]',src)}
ADULT=['love','baby','milk','fight','soldier','wizard','priest','select','pester','idle','idle_m','idle_f','chop','mine','pardon','nookie']   # never said by a child
CAST={'man0':('bm_george',1.0),'man1':('bm_fable',1.0),'man2':('bm_lewis',1.0),'girl0':('bf_emma',1.0),'girl1':('bf_isabella',1.0),'girl2':('bf_lily',1.0),'kid0':('bf_emma',1.20),'kid1':('bf_lily',1.24)}
# how it is said, where the spelling would mislead
SAID=[(r"m'lord","milord"),(r"^Me\b","My"),(r"\bme way\b","my way"),(r"\bme (back|throat|toes)\b",r"mi \1"),(r"\?!","?"),(r"^Hey hey!","Hay, hay!")]
def jobs():
    for v in CAST:
        for k,ls in TALK.items():
            if v[:3]=='kid' and k in ADULT or v[:3]!='kid' and k=='kid': continue
            if k.endswith('_m') and v[:3]!='man' or k.endswith('_f') and v[:4]!='girl': continue
            for l in ls: yield v,l
def name(v,l): return v+'_'+hashlib.md5(l.encode()).hexdigest()[:10]
if __name__=='__main__' and sys.argv[1]=='say':
    import numpy as np, soundfile as sf, onnxruntime as rt
    from kokoro_onnx import Kokoro
    d,o,part,parts=sys.argv[2],sys.argv[3],int(sys.argv[4]),int(sys.argv[5]); os.makedirs(o,exist_ok=True)
    np.savez(f'{o}/v{part}.npz',**{f[:-4]:np.fromfile(f'{d}/vo/{f}',np.float32).reshape(-1,1,256) for f in os.listdir(d+'/vo')})
    so=rt.SessionOptions(); so.intra_op_num_threads=1; K=Kokoro.from_session(rt.InferenceSession(d+'/k.onnx',so,providers=['CPUExecutionProvider']),f'{o}/v{part}.npz')
    for i,(v,l) in enumerate(jobs()):
        f=f'{o}/{name(v,l)}'
        if i%parts!=part or os.path.exists(f+'.ogg'): continue
        t=l
        for a,b in SAID: t=re.sub(a,b,t)
        who,up=CAST[v]; a,sr=K.create(t,who,speed=.96/up**1.1,lang='en-gb'); a=a/max(1e-6,np.sqrt(np.mean(a[np.abs(a)>.02]**2)))*.16
        a=np.tanh(a*1.1)/1.1; a=np.concatenate([a,np.zeros(int(sr*.06))]); sf.write(f+'.wav',a,int(sr*up))
        subprocess.run(['ffmpeg','-v','error','-y','-i',f+'.wav','-ar','24000','-ac','1','-c:a','libvorbis','-q:a','0',f+'.ogg'],check=True)
elif __name__=='__main__':   # every ogg file opens with the same 3.6 KB of tables, so those are kept once and put back on when a line is played
    import numpy as np, soundfile as sf
    from concurrent.futures import ThreadPoolExecutor
    from scipy.signal import resample_poly
    o=sys.argv[2]; os.makedirs(R+'/voices',exist_ok=True)
    def one(job):
        v,l,kind,opts=job; a,r=sf.read(f'{o}/{name(v,l)}.wav',dtype='float32'); a=resample_poly(a,240,round(r/100)).astype(np.float32); f=f'{o}/{name(v,l)}_{kind}'; sf.write(f+'.pcm.wav',a,24000)
        subprocess.run(['ffmpeg','-v','error','-y','-i',f+'.pcm.wav',*opts,'-ac','1','-fflags','+bitexact','-flags:a','+bitexact','-c:a','libvorbis','-f','ogg',f+'.oga'],check=True); b=open(f+'.oga','rb').read(); os.remove(f+'.pcm.wav'); os.remove(f+'.oga'); return v,l,b,round(len(a)/24000,3)
    for kind,opts in (('full',['-q:a','5']),('small',['-ar','16000','-q:a','1'])):
        got=list(ThreadPoolExecutor(4).map(one,[(v,l,kind,opts) for v,l in jobs()])); b=got[0][2]; cut=[i for i in range(len(b)-4) if b[i:i+4]==b'OggS'][2]; lead=b[:cut]; raw=lead; head={'lead':cut,'say':{}}
        for v,l,b,d in got: assert b[:cut]==lead; head['say'].setdefault(v,{})[l]=[len(raw),len(b)-cut,d]; raw+=b[cut:]
        h=json.dumps(head).encode(); open(f'{R}/voices/voices_{kind}.bin','wb').write(struct.pack('<I',len(h))+h+raw); print(kind,len(got),'lines',len(raw)//1024,'KB')
