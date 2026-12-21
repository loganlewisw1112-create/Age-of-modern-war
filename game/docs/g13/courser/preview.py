import json
from PIL import Image, ImageDraw
man=json.load(open('g12_fit/manifest.json'))['vehicles']
tile=Image.open('/home/claude/repo/game/assets/generated/terrain/grass_0.png').convert('RGBA').resize((128,64),Image.NEAREST)
def bg(w,h):
    return Image.new('RGBA',(w,h),(92,104,70,255))
def _unused(w,h):
    b=Image.new('RGBA',(w,h),(60,70,46,255))
    for y in range(-64,h+64,32):
        for x in range(-128,w+128,128):
            b.alpha_composite(tile,(x+(64 if (y//32)%2 else 0),y)) if 0<=x+(64 if (y//32)%2 else 0)<w and 0<=y<h else None
    return b
for id,e in man.items():
    sh=Image.open(f'g12_fit/units/{id}@2x.png').convert('RGBA'); F=e['frames']; ix={n:i for i,n in enumerate(F)}
    S=e['courser12']['sets']
    seq=[('move',[f'move12_{i}' for i in range(8)]*2),('fire',['fire12_%d'%i for i in range(5)]*2+['idle']*2),('turn',['turn_l12']*3+['turn_r12']*3),
         ('deploy',S['deploy12']),('deployed idle',S['deployed12']*2),('deployed fire',S['dfire12']*2),('ATGM',S['atgm12']+['deploy12_5']*2),('undeploy',S['undeploy12'])]
    if 'launch12' in S: seq[4:4]=[('drone launch',S['launch12']+['launched']*4),('drone recover',S['recover12'])]
    if 'launch12' in S:  # launch from the deployed pose is drawn hull-level; show the kit sequence on its own
        pass
    cw,ch=152,116; Z=2; cols=4
    W=cw*Z*cols; H=ch*Z*2+28
    base=bg(W,H)
    frames=[]
    for label,lst in seq:
        for nm in lst:
            im=base.copy()
            for r in range(8):
                c=sh.crop((ix[nm]*cw,r*ch,(ix[nm]+1)*cw,(r+1)*ch)).resize((cw*Z,ch*Z),Image.NEAREST)
                im.alpha_composite(c,((r%cols)*cw*Z,(r//cols)*ch*Z+28))
            d=ImageDraw.Draw(im); d.rectangle((0,0,W,27),fill=(24,26,22,255)); d.text((10,8),f'{id}  ·  {label}  ·  {nm}  ·  8 facings @2x',fill=(230,226,200,255))
            frames.append(im.convert('RGB'))
    smp=Image.new('RGB',(W//2,(H//2)*len(frames)))
    for j,f in enumerate(frames): smp.paste(f.resize((W//2,H//2)),(0,j*(H//2)))
    P0=smp.quantize(colors=255,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
    q=[f.quantize(palette=P0,dither=Image.Dither.NONE) for f in frames]
    q[0].save(f'{id}_preview.gif',save_all=True,append_images=q[1:],duration=120,loop=0,optimize=True)
    # contact sheet: every frame, facings 1 and 5
    n=len(F); sc=Image.new('RGBA',(cw*n,ch*2+0),(0,0,0,0))
    for j in range(n):
        for rr,r in enumerate([1,5]):
            sc.alpha_composite(sh.crop((j*cw,r*ch,(j+1)*cw,(r+1)*ch)),(j*cw,rr*ch))
    b=Image.new('RGBA',sc.size,(92,104,70,255)); b.alpha_composite(sc); b.convert('RGB').save(f'{id}_contact.png')
    print(id,len(frames),'preview frames')
