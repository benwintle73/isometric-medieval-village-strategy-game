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
'man3':"A big booming Scotsman in his fifties, deep rolling voice, strong Glasgow accent.",
'man4':"A posh, silly English gentleman in his thirties, nasal upper-class voice, clipped aristocratic accent.",
'man5':"A soft-spoken charming Irishman in his thirties, warm lilting voice, strong Irish accent.",
'girl3':"A sharp, quick Scottish woman in her forties, strong Edinburgh accent, bright and bossy.",
'girl4':"A posh, breathy English lady in her late twenties, upper-class accent, dramatic.",
'girl5':"A chuckling Welsh grandmother in her late sixties, slightly croaky, sing-song Welsh accent.",
'kid0':"A cheerful English boy of about eight, clear high child's voice.",'kid1':"A bright English girl of about seven, clear high child's voice."}
HOW={'nookie':"Bursting with naughty excitement and delight, whooping, laughing, calling out loudly.",'love':"Smitten and hopeful, a little breathless, comic.",'baby':"Astonished, overjoyed and slightly horrified new father, comic.",'fight':"Shouting a battle cry, brave and a bit ridiculous.",
'scared':"Panicking, yelling while running away, comic terror.",'hungry':"Hungry and sorry for themselves, moaning, comic.",'thirsty':"Parched and pleading, comic.",'cold':"Shivering, teeth chattering, miserable.",'homeless':"Put out and dignified about it.",'pester':"Exasperated, fed up at being poked, comic irritation.",
'pardon':"Embarrassed but pleased with themselves, trying not to laugh.",'kid':"Excited and playful.",'dear':"Outraged at the price, muttering.",'cow':"Coaxing a stubborn cow, patient and friendly.",'milk':"Startled and amused.",'soldier':"Puffed up and over-confident.",'wizard':"Mysterious and theatrical, slightly unhinged.",'priest':"Solemn and pompous, then mischievous.",
'chop':"Working hard, a little out of breath, satisfied.",'mine':"Working hard, straining, grumbling.",'select':"Answering when called, relaxed and natural.",'order':"Agreeing to a job, natural, off-hand."}
for s in 'mf': HOW.update({f'n{i}_'+s:h for i,h in enumerate(["Flat, let down and unimpressed, comic deadpan, a little sigh first.","Mildly pleased, contented hum, lazy and warm, comic.","Pleasantly surprised, cheeky giggle, voice rising with excitement.","Very excited and out of breath, whooping and laughing, getting louder and higher.","Wildly over the top, hysterically happy, whooping and shouting at the top of their voice, laughing, ridiculous comic triumph."])})
HOW.update({'gym':"Straining with a heavy weight, out of breath, comic.",'flex_m':"Showing off, enormously proud, swaggering, comic.",'flex_f':"Proud, strong and cheeky, laughing.",'salon_f':"Gossiping with friends, scandalised, giggling, fast and lively.",'glow_f':"Preening, delighted, playful and vain.",'barber_m':"A nervous customer in a barber's chair, comic.",'trim_m':"Very pleased with himself, smug, comic.",
'flirt_m':"Flirting, cheeky, trying to be charming, a smile in the voice.",'flirt_f':"Flirting, playful and teasing, a smile in the voice.",'coy_m':"Flustered and flattered, stammering a little, comic.",'coy_f':"Flattered, giggling, playful.",'fish':"Quiet, boastful, patient fisherman, comic.",'ward':"A patient in a hospital bed, nervous, dry, comic.",'pig':"Feeding a pig, fond, comic.",'sheep':"Coaxing a sheep while shearing it, friendly, comic.",'coat':"Pleased with a new woolly coat, comic."})
HOW.update({k:"A patient telling the doctor what is wrong, miserable and worried, comic." for k in V.TALK if k[:4]=='sick'}); HOW.update({k:"A brisk, blunt doctor talking to a patient, dry, comic." for k in V.TALK if k[:4]=='doc_'}); HOW.update({'propose_m':"Down on one knee, proposing marriage, nervous, hopeful, heartfelt, comic.",'yes_f':"Overjoyed, accepting a proposal, laughing with delight.",'no_f':"Turning down a proposal, amused and dry, comic.",'won_m':"Overjoyed, whooping and shouting for joy.",'lost_m':"Crushed, dignified, small voice, comic."}); HOW.update({'vicar':"A vicar holding a wedding, solemn, then flustered, comic.",'vow_m':"Getting married, nervous and happy, comic.",'vow_f':"Getting married, happy and dry, comic.",'guest':"Whispering to a neighbour at a wedding, gossipy, comic."})
OTHER="Chatting to a neighbour, natural, dry humour, relaxed timing."
ONLY=open(a[2]+'/only.txt').read().split() if os.path.exists(a[2]+'/only.txt') else []      # retakes
AGE={'c':"Speaking like a caveman: slow, blunt, grunting and simple.",'p':"A weary builder in ancient Egypt, dry.",'t':"A medieval peasant, earthy.",'b':"An over-polite eighteenth-century voice, fussy and grand.",'s':"A Victorian street voice, cockney and cheeky.",'g':"A modern person today, casual and dry."}
HOW.update({'risen':"Shocked to see a dead relative walking, comic.",'raid':"Raising the alarm, shouting to the neighbours, comic."})
HOW.update({'pub':"Leaning on the bar in a noisy pub, one drink in, dry and jolly, comic.",'tipsy':"Merrily tipsy, slurring a little, swaying, far too friendly, very funny.",'xmas':"Christmas morning, jolly and loud, comic.",'newyear':"Shouting happily over fireworks at New Year, comic.",'easter':"Easter morning, cheerful and puzzled, comic.",'paddy':"A warm, lively Irish accent, telling a joke on Saint Patrick's day, sing-song and cheeky.",'spook':"Halloween, putting on a spooky voice and then giving up, comic.",'valentine':"Romantic and hopeless, soft, nervous, comic.",'harvest':"Proud and merry at a harvest festival, country voice, comic.",'summer':"Out of breath from dancing on midsummer's day, laughing, comic."})
HOW.update({'cheese':"At a noisy village cheese fair, shouting over the crowd, jolly, comic.",'race':"Yelling encouragement at a race, wildly excited, comic.",'lodger':"A traveller at a shabby inn, polite but appalled, dry, comic.",'wreck':"A workman pulling a building down, cheerful, out of breath, comic.",'boom':"Panicking and running from an explosion about to happen, shouting, very excited, comic.",'police':"A tired, pompous village constable, stern but comic.",'thief':"A shifty burglar caught in the act, whispering, sly, comic."}); HOW.update({'fire':"Shouting over a house fire, panicking, running with buckets, very funny.",'quake':"In the middle of an earthquake, alarmed, wobbling, comic.",'storm':"In a thunderstorm, jumpy, shouting over the wind, comic.",'twister':"Shouting over a howling tornado, astonished, very excited, comic."}); HOW['feast']="At a noisy feast, merry and loud, comic."
HOW.update({'mill':"A miller covered in flour beside a creaking water wheel, cheerful, dry, comic.",'smoke':"Just come out of a smoky shed, coughing a little, pleased and dry, comic.",'rats':"Horrified at rats in the food store, loud, indignant, comic."})
HOW.update({'swing':"On a swing, going higher and higher, squealing with laughter, shouting.",'seesaw':"Bouncing up and down on a seesaw, giggling, cheeky, breathless.",'slide':"Just come down a slide at top speed, laughing, thrilled, shouting.",'play':"Playing with friends, silly, giggling, showing off."})
def how(k): return HOW.get(k,OTHER) if k[1]!='_' else AGE[k[0]]+' '+HOW.get(k[2:],OTHER)
def key(l): return next(k for k,ls in V.TALK.items() if l in ls)
if __name__=='__main__':
    d,o=a[1:3]; seed=int(a[3]) if len(a)>3 else 1; dt=getattr(torch,a[4]) if len(a)>4 else torch.bfloat16; most=int(a[5]) if len(a)>5 else 10**6; os.makedirs(o,exist_ok=True); torch.set_num_threads(4)
    todo=sorted([(v,l) for v,l in V.jobs() if not os.path.exists(f'{o}/{V.name(v,l)}.wav') and (not ONLY or V.name(v,l) in ONLY) and v in os.environ.get('WHO',v).split(',')],key=lambda j:len(j[1]))[:most]; print(len(todo),'to do',flush=True)
    m=Qwen3TTSModel.from_pretrained(d,device_map='cpu',dtype=dt); B=16
    for i in range(0,len(todo),B):
        js=todo[i:i+B]; torch.manual_seed(seed*1000+i); t=time.time(); n=max(len(l) for _,l in js)
        with torch.inference_mode(): ws,sr=m.generate_voice_design(text=[l for _,l in js],language=['English']*len(js),instruct=[f"{WHO[v]} {how(key(l))} Sounds like a real person, not a narrator." for v,l in js],max_new_tokens=int(30+n*1.6))
        for (v,l),w in zip(js,ws): sf.write(f'{o}/{V.name(v,l)}.wav',w.astype(np.float32),sr)
        print(i+len(js),'%.0fs for %.0fs of speech'%(time.time()-t,sum(len(w) for w in ws)/sr),flush=True)
