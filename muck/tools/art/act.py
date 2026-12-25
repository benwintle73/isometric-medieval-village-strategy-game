"""Has every line in defs.gd TALK acted by Qwen3-TTS VoiceDesign (Apache 2.0): no real person's voice, each one is made from a description.
act.py <model folder> <out folder> [seed] [float32|bfloat16] [how many]     then     voices.py pack <out folder>"""
import sys,os,time
a=sys.argv; sys.argv=['x']; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import voices as V
import torch, numpy as np, soundfile as sf
from qwen_tts import Qwen3TTSModel
WHO={
'man0':"A hearty English farmer in his forties, warm gravelly baritone, rural West Country accent.",
'man1':"A cheeky young Englishman of about twenty-five, light tenor voice, Northern English accent.",
'man2':"A grumpy old Englishman in his late sixties, deep, dry, weathered voice, Yorkshire accent.",
'girl0':"A warm, wry English woman in her thirties, medium-pitched voice, rural West Country accent.",
'girl1':"A lively young English woman of about twenty-three, bright voice, London accent.",
'girl2':"A formidable English woman in her fifties, rich low voice, Northern English accent.",
'kid0':"A cheerful English boy of about eight, clear high child's voice.",'kid1':"A bright English girl of about seven, clear high child's voice."}
HOW={'nookie':"Bursting with naughty excitement and delight, whooping, laughing, calling out loudly.",'love':"Smitten and hopeful, a little breathless, comic.",'baby':"Astonished, overjoyed and slightly horrified new father, comic.",'fight':"Shouting a battle cry, brave and a bit ridiculous.",
'scared':"Panicking, yelling while running away, comic terror.",'hungry':"Hungry and sorry for themselves, moaning, comic.",'thirsty':"Parched and pleading, comic.",'cold':"Shivering, teeth chattering, miserable.",'homeless':"Put out and dignified about it.",'pester':"Exasperated, fed up at being poked, comic irritation.",
'pardon':"Embarrassed but pleased with themselves, trying not to laugh.",'kid':"Excited and playful.",'dear':"Outraged at the price, muttering.",'cow':"Coaxing a stubborn cow, patient and friendly.",'milk':"Startled and amused.",'soldier':"Puffed up and over-confident.",'wizard':"Mysterious and theatrical, slightly unhinged.",'priest':"Solemn and pompous, then mischievous.",
'chop':"Working hard, a little out of breath, satisfied.",'mine':"Working hard, straining, grumbling.",'select':"Answering when called, relaxed and natural.",'order':"Agreeing to a job, natural, off-hand."}
for s in 'mf': HOW.update({f'n{i}_'+s:h for i,h in enumerate(["Flat, let down and unimpressed, comic deadpan, a little sigh first.","Mildly pleased, contented hum, lazy and warm, comic.","Pleasantly surprised, cheeky giggle, voice rising with excitement.","Very excited and out of breath, whooping and laughing, getting louder and higher.","Wildly over the top, hysterically happy, whooping and shouting at the top of their voice, laughing, ridiculous comic triumph."])})
OTHER="Chatting to a neighbour, natural, dry humour, relaxed timing."
ONLY=open(a[2]+'/only.txt').read().split() if os.path.exists(a[2]+'/only.txt') else []      # retakes
def key(l): return next(k for k,ls in V.TALK.items() if l in ls)
if __name__=='__main__':
    d,o=a[1:3]; seed=int(a[3]) if len(a)>3 else 1; dt=getattr(torch,a[4]) if len(a)>4 else torch.bfloat16; most=int(a[5]) if len(a)>5 else 10**6; os.makedirs(o,exist_ok=True); torch.set_num_threads(4)
    todo=sorted([(v,l) for v,l in V.jobs() if not os.path.exists(f'{o}/{V.name(v,l)}.wav') and (not ONLY or V.name(v,l) in ONLY)],key=lambda j:len(j[1]))[:most]; print(len(todo),'to do',flush=True)
    m=Qwen3TTSModel.from_pretrained(d,device_map='cpu',dtype=dt); B=16
    for i in range(0,len(todo),B):
        js=todo[i:i+B]; torch.manual_seed(seed*1000+i); t=time.time(); n=max(len(l) for _,l in js)
        with torch.inference_mode(): ws,sr=m.generate_voice_design(text=[l for _,l in js],language=['English']*len(js),instruct=[f"{WHO[v]} {HOW.get(key(l),OTHER)} Sounds like a real person, not a narrator." for v,l in js],max_new_tokens=int(30+n*1.6))
        for (v,l),w in zip(js,ws): sf.write(f'{o}/{V.name(v,l)}.wav',w.astype(np.float32),sr)
        print(i+len(js),'%.0fs for %.0fs of speech'%(time.time()-t,sum(len(w) for w in ws)/sr),flush=True)
