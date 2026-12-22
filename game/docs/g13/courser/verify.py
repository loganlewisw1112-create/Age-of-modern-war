import json, statistics
from PIL import Image, ImageChops, ImageStat
man=json.load(open('g12_fit/manifest.json'))['vehicles']
res={}
def cell(sh,fr,c,r,k):
    cw,ch=76*k,58*k; return sh.crop((c*cw,r*ch,(c+1)*cw,(r+1)*ch))
def diff(a,b): return sum(ImageStat.Stat(ImageChops.difference(a,b)).mean)
for id,e in man.items():
    sh=Image.open(f'g12_fit/units/{id}@2x.png').convert('RGBA'); mk=Image.open(f'g12_fit/units/{id}@2x_mask.png').convert('RGBA')
    F=e['frames']; ix={n:i for i,n in enumerate(F)}
    fails=[]
    for setn,loop in [('move12',True),('idle',True)]:
        seq=[f'move12_{i}' for i in range(8)] if setn=='move12' else ['idle','idle12_1','idle12_2','idle12_3']
        for r in range(8):
            d=[diff(cell(sh,F,ix[seq[i]],r,2),cell(sh,F,ix[seq[(i+1)%len(seq)]],r,2)) for i in range(len(seq))]
            inner=d[:-1]; seam=d[-1]
            if seam>2.5*max(inner)+1: fails.append((setn,r,round(seam,1),round(max(inner),1)))
    # deploy grows smoothly: mast rises every step
    for r in range(8):
        d=[diff(cell(sh,F,ix[f'deploy12_{i}'],r,2),cell(sh,F,ix[f'deploy12_{i+1}'],r,2)) for i in range(5)]
        if min(d)==0: fails.append(('deploy12 static step',r))
    # team mask present in every cell
    empty=0
    for c in range(len(F)):
        for r in range(8):
            if cell(mk,F,c,r,2).getchannel('A').getbbox() is None: empty+=1
    res[id]=dict(frames=len(F),loop_fails=fails,mask_empty_cells=empty)
    print(id,res[id])
json.dump(res,open('verify.json','w'),indent=1)
