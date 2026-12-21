import json, statistics
from PIL import Image, ImageChops, ImageStat
rows=[]
for n in ['raid','convoy','scout','ram']:
    for c in ['wide','close']:
        g=Image.open(f'courser_{n}_{c}.gif'); fr=[]
        try:
            while True: fr.append(g.convert('RGB').copy()); g.seek(g.tell()+1)
        except EOFError: pass
        d=[sum(ImageStat.Stat(ImageChops.difference(fr[i],fr[i+1])).mean)/3 for i in range(len(fr)-1)]
        med=statistics.median(d)
        boom={fi for fi,ev in enumerate(json.load(open(f'{n}_{c}.meta.json'))['fx']) for e in ev if e['k'] in ('boom','impact','backblast')}
        spikes=[(i,round(x,1)) for i,x in enumerate(d) if x>4*med and not any(abs(i-b)<=2 for b in boom) and i>3 and i<len(d)-5]
        blank=[i for i,f in enumerate(fr) if ImageStat.Stat(f).stddev[0]<2]
        meta=json.load(open(f'{n}_{c}.meta.json'))
        W,H=meta['w'],meta['h']; k=meta['k']
        # courser on screen every frame (centre inside the frame)
        off=0
        for fi,(o,p) in enumerate(zip(meta['o'],meta['courser'])):
            x=o[0]+k*8*(p[0]-p[1]); y=o[1]+k*(4*(p[0]+p[1]))
            if not (0<=x<W and 0<=y<H): off+=1
        rows.append((n,c,len(fr),round(med,2),spikes,blank,off))
        print(n,c,'frames',len(fr),'median diff',round(med,2),'pops',spikes,'blank',blank,'courser offscreen frames',off)
