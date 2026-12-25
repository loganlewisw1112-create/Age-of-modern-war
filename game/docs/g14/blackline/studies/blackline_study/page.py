# page.py <clip> : one self-contained page with every version of a clip playing in it
import sys,base64
C=sys.argv[1]
h='<!doctype html><meta charset="utf-8"><title>Blackline clips</title><style>body{background:#18191b;color:#eceae4;font:16px system-ui;margin:20px}h1{font-size:22px}h2{font-size:18px;margin:22px 0 8px}img{max-width:100%;display:block;border-radius:6px}</style><h1>Blackline: '+C.replace('_',' ')+'</h1>'
for n,t in(('slow','4x slow motion'),('closeup','Close-up, normal speed'),('8_directions','Game sprites, all 8 directions'),('true_size','True screen size: closest and normal zoom')):
    h+=f'<h2>{t}</h2><img alt="{t}" src="data:image/gif;base64,{base64.b64encode(open(f"blackline_{C}_{n}.gif","rb").read()).decode()}">'
open('blackline_clips.html','w',encoding='utf-8').write(h)
