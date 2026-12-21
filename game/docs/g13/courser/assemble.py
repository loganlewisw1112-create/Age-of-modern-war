import json
from PIL import Image
man=json.load(open('g12_fit/manifest.json'))
def names(kit):
    n=[l.split('|')[0] for l in open('poses_kit.txt' if kit else 'poses_base.txt').read().split('\n') if l.strip()]
    return [x for x in n if x!='chk']
report={}
for id in ['a_g13_courser','a_g13_courser_k1','a_g13_courser_k2']:
    e=man['vehicles'][id]; ex=names(id!='a_g13_courser')
    for k,suf in [(1,''),(2,'@2x')]:
        for m in ['','_mask']:
            p=f'g12_fit/units/{id}{suf}{m}.png'; sh=Image.open(p).convert('RGBA')
            cw,ch=76*k,58*k; n0=sh.width//cw
            out=Image.new('RGBA',(cw*(n0+len(ex)),ch*8),(0,0,0,0)); out.paste(sh,(0,0))
            for j,nm in enumerate(ex):
                out.paste(Image.open(f'extra/{id}/{nm}_k{k}{m}.png').convert('RGBA'),((n0+j)*cw,0))
            out.save(p)
    e['frames']=e['frames'][:28]+ex
    sets={'deploy12':[f'deploy12_{i}' for i in range(6)],'deployed12':['deploy12_5','deployed12_1','deployed12_2','deployed12_3'],
          'dfire12':[f'dfire12_{i}' for i in range(5)],'atgm12':[f'atgm12_{i}' for i in range(4)],
          'undeploy12':[f'deploy12_{i}' for i in range(5,-1,-1)]}
    if id!='a_g13_courser':
        sets['launch12']=[f'launch12_{i}' for i in range(6)]; sets['launched']='launched'; sets['recover12']=[f'launch12_{i}' for i in range(5,-1,-1)]
    e['courser12']=dict(sets=sets, kit={'a_g13_courser':'base: twin 25 mm, ATGM pod, telescoping mast, hunch','a_g13_courser_k1':'upgrade 1: + rear quad-drone launcher','a_g13_courser_k2':'upgrade 2: + drone launcher + wedge dozer nose'}[id],
        note='Frames after reload12/turn: Courser-only sets, drawn through tools/art/g12_rb.gd _cell in this cell (tools/art/g13_courser_extra.gd); undeploy12 / recover12 play deploy12 / launch12 backwards.')
    report[id]=len(e['frames'])
json.dump(man,open('g12_fit/manifest.json','w'),indent=1)
print(report)
