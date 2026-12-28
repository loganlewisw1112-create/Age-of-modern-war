# the Atlas Blackline trailer on the clip page: clip groups, still sheets and plans. Used by gallery.py.
import os,re,html
from PIL import Image
D='../atlas_blackline_trailer/'; O='final/stills/trailer/'
G=[('Trailer clips: three-truck night raid','box_raid'),
('Trailer clips: driving and unloading','box_drive box_assault box_night box_inside'),
('Trailer clips: roof gun and heavy pair','box_gun box_gundrive box_pair box_pairdock'),
('Trailer clips: mechanics and coming back','box_mend box_arm box_two box_board box_pickup box_limp'),
('Trailer clips: parked, ambush and smoke','box_unhitch box_ambush box_smoke box_smokeout'),
('Trailer clips: hit and destroyed','box_hit box_hitin box_wreck box_total box_jack')]
SHEETS=[('1_CLOSED','Closed, hitched to the truck'),('2_INSIDE','Inside, all 26 robots docked'),('3_UNLOADING','Unloading'),('4_ROOF_GUN','Roof gun up'),('5_MECHANIC','Wall mechanic'),('6_ROOM_INSIDE','Room inside and the mechanic\'s flight, measured'),('7_AMMO_POWER_REPAIR','Ammunition, fire protection, batteries, spare parts'),('8_PARKED_ALONE','Parked without the truck')]
OPEN=('Decided by the owner','Measured on the model')      # plan parts shown unfolded
NAV='<p>Atlas Blackline trailer: <a class="j" href="#trailer">stills</a> <a class="j" href="#trailer-plans">plans</a> <a class="j" href="#trailer-clips">clips</a></p>'
def line(s):
    s=html.escape(s,quote=False); s=re.sub(r'`([^`]+)`',r'<code>\1</code>',s); return re.sub(r'\*\*([^*]+)\*\*',r'<b>\1</b>',s)
def md(t):
    out=[]; lst=None; rows=[]
    def end():
        nonlocal lst,rows
        if lst: out.append(f'</{lst}>'); lst=None
        if rows: out.append('<div class="tw"><table>'+''.join('<tr>'+''.join(f'<{"th" if i==0 else "td"}>{line(c.strip())}</{"th" if i==0 else "td"}>' for c in r.strip().strip('|').split('|'))+'</tr>' for i,r in enumerate(rows))+'</table></div>'); rows=[]
    for l in t.strip().split('\n'):
        if l.startswith('|'):
            if lst: end()
            if not re.fullmatch(r'[|\-: ]+',l): rows.append(l)
            continue
        m=re.match(r'(- |\d+\. )(.*)',l)
        if m:
            k='ul' if m[1]=='- ' else 'ol'
            if lst!=k: end(); out.append(f'<{k}>'); lst=k
            out.append(f'<li>{line(m[2])}</li>'); continue
        end()
        if l.strip(): out.append(f'<p>{line(l)}</p>')
    end(); return ''.join(out)
def top():
    os.makedirs(O,exist_ok=True); fig=''
    for n,t in SHEETS:
        s=f'{D}out/designs/{n}.png'
        if not os.path.exists(s): print('missing',s); continue
        j=f'{O}{n}.jpg'
        if not os.path.exists(j) or os.path.getmtime(j)<os.path.getmtime(s):
            im=Image.open(s).convert('RGB'); im.save(f'{O}{n}.png'); im.resize((1360,round(im.height*1360/im.width)),Image.LANCZOS).save(j,quality=88)
        w,h=Image.open(j).size
        fig+=f'<figure><figcaption><h3>{html.escape(t)}</h3></figcaption><a href="stills/trailer/{n}.png" target="_blank" title="Open full size"><img src="stills/trailer/{n}.jpg?{int(os.path.getmtime(j))}" width="{w}" height="{h}" loading="lazy" alt="{html.escape(t)}"></a></figure>'
    parts=re.split(r'^## ',open(D+'DESIGN.md',encoding='utf-8').read(),flags=re.M); plan=md(parts[0].split('\n',1)[1])
    for q in parts[1:]:
        h,b=q.split('\n',1); plan+=f'<details{" open" if h.strip() in OPEN else ""}><summary>{line(h.strip())}</summary>{md(b)}</details>'
    c=D+'clearances.txt'
    if os.path.exists(c): plan+=f'<details><summary>Every measured clearance</summary><pre>{html.escape(open(c,encoding="utf-8").read())}</pre></details>'
    return '''<style>.tr figure{margin:0;min-width:0}.tr figcaption{margin-bottom:6px}.tr img{width:100%;height:auto;display:block;border-radius:4px}.tr .grid{align-items:start;grid-template-columns:repeat(auto-fill,minmax(min(100%,300px),1fr))}.j{color:#e0b98a;margin-right:12px}
.plan{max-width:80ch}.plan p,.plan ul,.plan ol{margin:0 0 12px;color:#c9c9c4}.plan ul,.plan ol{padding-left:22px}.plan li{margin-bottom:4px}.plan b{color:#e9e7e1}.plan code{font-size:13px;color:#e0b98a;overflow-wrap:anywhere}
.plan details{border-top:1px solid #34363a;padding:10px 0}.plan summary{cursor:pointer;font-weight:600;color:#e9e7e1}.plan details[open]>summary{margin-bottom:10px}.plan summary:focus-visible{outline:2px solid #fff}
.tw{overflow-x:auto;margin-bottom:12px}.plan table{border-collapse:collapse;width:100%}.plan th,.plan td{text-align:left;vertical-align:top;padding:6px 12px 6px 0;border-bottom:1px solid #2b2d30}.plan th{color:#a9aaa6;font-weight:600}.plan pre{overflow:auto;max-height:420px;font-size:12px;color:#c9c9c4;background:#1b1d1f;padding:12px;border-radius:4px}</style>
<section class="tr" id="trailer"><h2>Atlas Blackline trailer: still sheets</h2><div class="grid">'''+fig+'</div></section><section class="tr" id="trailer-plans"><h2>Atlas Blackline trailer: plans</h2><div class="plan">'+plan+'</div></section><div id="trailer-clips"></div>'
