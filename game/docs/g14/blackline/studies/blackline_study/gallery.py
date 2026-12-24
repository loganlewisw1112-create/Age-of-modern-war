# python -I gallery.py : one self-contained page that plays every finished clip (final/Blackline_clips.html)
import os,base64,json
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H)
G=[('Mastodon','mast_unload mast_drive mast_gun mast_missiles mast_cover mast_hit mast_destroyed'),
('Dropship: missions','ship_fob ship_raid ship_rooftop ship_sabotage ship_assault ship_night_raid ship_jet_drop ship_hot_drop ship_pod_salvo ship_land_storm ship_extract ship_two_ship ship_gunship ship_missile_defence ship_shootdown'),
('Dropship: loading, launch and upkeep','ship_load ship_pods_load ship_pods_load_combat ship_takeoff ship_flight ship_rearm'),
('Three squads, 18 robots','battle_18'),('Full squad: assault','squad_patrol squad_wedge squad_bound squad_contact squad_breach squad_wallbreach squad_encircle squad_trench squad_ambush squad_takedown'),
('Full squad: stealth and defence','squad_creep squad_freeze squad_circle squad_barricade squad_protect_repair squad_laststand squad_retreat'),('Teamwork','hack_guard door_stack bounding_pairs drag_cripple'),
('The seeker','seeker_throw_roll seeker_spider_leap seeker_latch'),('Grenades and charges','throw_frag roll_charge kick_grenade_back throw_emp smoke_screen thermite_stick plant_breach'),('Movement','walk run sprint stealth_creep idle turn turn_left'),('Aiming and firing','aim fire advance_fire crouch_fire lean_fire prone_dive prone_fire torso_twist_run_fire strafe_left_fire strafe_right_fire backpedal_fire snap_turn_kill'),
('Weapon handling','mag_switch full_reload pistol_draw pistol_fire arm_swap weapon_check blade_sharpen'),('Combat mobility','slide_cover vault dodge_roll drop_landing shoulder_charge boost_over window_crash'),
('Climbing, ropes and heights','ladder_climb ledge_pullup wall_run roof_leap fast_rope rappel catch_fall wire_crawl'),('Water','seal_ashore water_rise swim'),
('Close combat','rifle_butt kick blade_stab knife_combo block_counter sweep_stomp'),('Silent takedowns','sneak_grab_stab neck_snap drag_body step_over_body'),
('Machine moves','all_fours_run head_reverse_walk joint_getup dormant_wake head_tilt'),('Senses and signals','head_scan look_around hand_signals power_up'),
('Taking hits','flinch blast_stagger thrown_getup emp_reboot being_repaired'),('Fighting while wrecked','burning_advance drag_leg_walk one_arm_pistol headless_fire crippled_crawl'),
('Destroyed','collapse blown_apart headshot_death cut_in_half crushed core_overload'),('Build and recharge','factory_assembly rack_wake recharge')]
import sys; sys.path.insert(0,H); import gallery_trailer as TR; TG=TR.G      # the Atlas trailer has its own part of the page
known=set(' '.join(c for _,c in TG).split())|set(' '.join(c for _,c in G).split())|{'ship_transport_storm'};      # the six-wheel transport is not approved (owner, 2026-12-24): never on the page
import glob
new=sorted((f for f in glob.glob('final/sprites/*.json') if os.path.basename(f)[:-5] not in known and os.path.exists('clips/'+os.path.basename(f)[:-5]+'.gd')),key=os.path.getmtime,reverse=True)
if new: G.insert(0,(f'New: {len(new)} clips, newest first',' '.join(os.path.basename(f)[:-5] for f in new)))
G=TG+G
def ar(c):
    w,h=json.load(open(f'final/sprites/{c}.json'))['cell']; return 1.778 if [w,h]==[1920,1080] else round(w/(2*h+1) if w>355 else (2*w+1)/h,3)
data={}; body=''; n=0
for g,cs in G:
    cards=''
    for c in cs.split():
        if not os.path.exists(f'final/sprites/{c}.json'): print('missing',c); cards+=f'<p>{c.replace("_"," ").capitalize()}: still rendering, it will appear here by itself.</p>'; continue
        t=json.load(open(f'final/sprites/{c}.json'))['title']; n+=1
        CL='<button data-v="close" aria-pressed="false">Close camera</button>' if os.path.exists(f'final/video/{c}_close.mp4') else ''; B8='<button data-v="8" aria-pressed="false">8 directions</button>' if os.path.exists(f'final/video/{c}_8.mp4') else ''; cards+=f'<article data-c="{c}" style="--a:{ar(c)}"><header><h3>{t}</h3><nav><button data-v="closeup" aria-pressed="true">Normal</button><button data-v="slow" aria-pressed="false">Slow</button>{CL}{B8}</nav></header><video muted loop playsinline></video></article>'
    if cards: body+=f'<section><h2>{g}</h2><div class="grid">{cards}</div></section>'
body=TR.top()+body
# finished stills, first on the page: title, picture shown, full-size picture it opens
STILLS=[('Blackline army on the march','army.jpg','BLACKLINE_ARMY_FULL_SIZE.png'),('Every Blackline unit, smallest to biggest','lineup.jpg','BLACKLINE_LINEUP_FULL_SIZE.png')]
STILLS=[q for q in STILLS if os.path.exists('final/stills/'+q[1]) and os.path.exists('final/stills/'+q[2])]
if STILLS: body='<section><h2>Stills</h2>'+''.join(f'<figure style="margin:0 0 22px"><figcaption style="margin-bottom:6px"><h3>{t}</h3></figcaption><a href="stills/{b}" target="_blank" title="Open full size"><img src="stills/{a}" alt="{t}" style="width:100%;height:auto;display:block;border-radius:4px"></a></figure>' for t,a,b in STILLS)+'</section>'+body
html='''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Blackline: all clips</title><style>
body{margin:0;padding:24px;background:#141517;color:#e9e7e1;font:15px/1.4 system-ui,sans-serif}h1{font-size:24px;margin:0 0 4px}p{margin:0 0 20px;color:#a9aaa6}h2{font-size:18px;margin:28px 0 10px;border-top:1px solid #34363a;padding-top:14px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,540px),1fr));gap:18px}article{min-width:0}header{display:flex;flex-wrap:wrap;justify-content:space-between;align-items:center;gap:6px;margin-bottom:6px}h3{font-size:15px;margin:0}
nav{display:flex;gap:4px}button{background:#25272a;color:#c9c9c4;border:0;border-radius:4px;padding:5px 9px;font:13px system-ui;cursor:pointer}button[aria-pressed=true]{background:#d23a2a;color:#fff}button:focus-visible{outline:2px solid #fff}
video{width:100%;aspect-ratio:var(--a,3.26);display:block;background:#6e7e6a;min-height:120px;border-radius:4px}</style><h1>Blackline: all clips</h1><p>N clips. Each has normal speed and slow motion; most also show all 8 game directions.</p>NAVBODY<script>const V=VERS,U={};if(sessionStorage.y){const y=+sessionStorage.y,h=+sessionStorage.h;delete sessionStorage.y;history.scrollRestoration='manual';addEventListener('load',()=>scrollTo(0,y<400?0:y+document.body.scrollHeight-h))}
async function show(a,v){const e=a.querySelector('video');const u='video/'+a.dataset.c+'_'+v+'.mp4';if(location.protocol=='file:')e.src=u;else{a.w=u;if(!U[u])U[u]=URL.createObjectURL(await(await fetch(u+'?'+V)).blob());if(a.w!=u)return;e.src=U[u]}e.play().catch(()=>{});a.querySelectorAll('button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.v===v))}
const O=new IntersectionObserver(es=>es.forEach(x=>{const e=x.target.querySelector('video');if(x.isIntersecting){if(!e.src&&!x.target.w)show(x.target,'closeup');else e.play().catch(()=>{})}else e.pause()}),{rootMargin:'200px'});
if(location.protocol!='file:')setInterval(async()=>{try{const t=await(await fetch('Blackline_clips.html?'+Date.now(),{cache:'no-store'})).text();const m=t.match(/const V=(\\d+)/);if(m&&+m[1]>V){sessionStorage.y=scrollY;sessionStorage.h=document.body.scrollHeight;location.replace('Blackline_clips.html?'+m[1])}}catch(e){}},15000);
document.querySelectorAll('article').forEach(a=>{O.observe(a);a.addEventListener('click',e=>{if(e.target.dataset.v)show(a,e.target.dataset.v)})})</script></html>'''
open('final/Blackline_clips.html','w',encoding='utf-8').write(html.replace('NAVBODY',TR.NAV+body).replace('N clips',f'{n} clips').replace('VERS',str(int(__import__('time').time()))))
print('OK',n,'clips',round(os.path.getsize('final/Blackline_clips.html')/1e6,1),'MB')
