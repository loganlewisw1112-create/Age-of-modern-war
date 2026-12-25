from PIL import Image,ImageChops
import glob,os,collections
S=collections.defaultdict(list)
for f in sorted(glob.glob('out/fast/*.png')):
    n=os.path.basename(f);a=Image.open(f).convert('RGBA');b=Image.open('out/advance_fire/'+n).convert('RGBA')
    if a.size!=b.size: print('size',n,a.size,b.size);continue
    d=[max(p) for p in ImageChops.difference(a,b).getdata()];S[n.split('_')[0]].append((sum(x>0 for x in d),sum(x>12 for x in d),max(d)))
for k,v in S.items(): print(k,'frames',len(v),'px differing',sum(x[0] for x in v)/len(v),'visibly(>12)',sum(x[1] for x in v)/len(v),'max',max(x[2] for x in v))
