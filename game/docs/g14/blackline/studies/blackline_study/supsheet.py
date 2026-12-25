# python supsheet.py : builds the two still sheets from out/support/*.png into out/designs/
from PIL import Image,ImageDraw,ImageFont
BG=(24,26,28);PN=(110,126,106);TX=(238,236,230);DM=(176,180,176)
f=lambda n,s:ImageFont.truetype(f'C:/Windows/Fonts/{n}.ttf',s)
H1,H2,P=f('segoeuib',44),f('segoeuib',25),f('segoeui',21)
def art(n):
    i=Image.open(f'out/support/{n}.png'); return i.crop(i.getbbox())
def sheet(out,title,sub,W,rows):
    M=36;y=150;boxes=[]
    for h,cells in rows:
        u=(W-M*2-(len(cells)-1)*20)/sum(c[0] for c in cells);x=M
        for w,n,t,s in cells: boxes.append((round(x),y,round(x+w*u),y+h,n,t,s));x+=w*u+20
        y+=h+92
    S=Image.new('RGB',(W,y+10),BG);d=ImageDraw.Draw(S)
    d.text((M,24),title,font=H1,fill=TX);d.text((M,88),sub,font=P,fill=DM)
    for a,b,c,e,n,t,s in boxes:
        d.rectangle((a,b,c,e),fill=PN); ims=[art(q) for q in n]; tot=sum(i.width for i in ims)+40*(len(ims)-1); hi=max(i.height for i in ims)
        if tot>c-a-10 or hi>e-b-10: print('TOO BIG',n,tot,hi,'panel',c-a,e-b)
        x=(a+c-tot)//2
        for i in ims: S.paste(i,(x,(b+e+hi)//2-i.height if len(ims)>1 else (b+e-i.height)//2),i); x+=i.width+40
        d.text((a,e+8),t,font=H2,fill=TX);d.text((a,e+42),s,font=P,fill=DM)
        if max(d.textlength(t,font=H2),d.textlength(s,font=P))>c-a: print('TEXT WIDE',t)
    S.save(out);print(out,S.size)
sheet('out/designs/BG60_BREAKER_GUN.png','BG-60 breaker gun','Custom 60 mm gun for the Blackline heavy. 2.75 m long, 3 shells in the magazine, fires semi-automatic.',2440,[
 (500,[(1,['rifle_right_0'],'Right side','Sprung butt, sliding breech, open cradle, twin sprung recoil dampers, fluted barrel, suppressor with an open two-chamber brake.')]),
 (640,[(1,['rifle_34_0'],'Set down on its legs','Front legs and rear foot fold out. The mouth is 60 mm wide.'),(1,['gun_carry_0'],'From behind, ready to carry','The top handle folds up. The lock plate on this side clips to the waist rail.')]),
 (330,[(1,['rifle_left_0'],'Ready to fire','Barrel forward, three shells in the magazine.'),(1,['rifle_recoil_0'],'The moment it fires','Barrel and breech slide back 20 cm and squeeze the springs. Two shells left.')]),
 (520,[(1,['rifle_mag_0'],'Magazine and shell','Full, one left, and a single 60 mm shell, 42 cm long. The open sides show what is left.'),(1,['rifle_split_0'],'Split for travel','The barrel slides off the body, so it is carried in two parts.')]),
 (600,[(1,['rifle_size_0'],'Size against the normal Blackline rifle','Top: BG-60, 2.75 m. Bottom: PR-20, 1.06 m.')])])
sheet('out/designs/PAIR_GEAR.png','Heavy and spotter gear','The heavy\'s folding .45 micro carbine, and the spotter\'s new backpack.',2440,[
 (620,[(1.15,['smg_open_0'],'MC-45 micro carbine, open','0.97 m open, sized for the heavy. The magazine shows the rounds left.'),(1,['smg_34_0'],'From the front','AR layout. Armoured one-piece body, red-lens sight built in, laser, shrouded silencer.')]),
 (680,[(1,['smg_fold_0'],'Folded for the waist','The brace lies along the side and the front grip folds forward.'),(1,['smg_size_0'],'Size against the normal Blackline rifle','Top: MC-45 folded, 0.84 m. Bottom: PR-20, 1.06 m.')]),
 (1180,[(1,['pack_back_0'],'Backpack, from behind','Ten 60 mm shells, a drum pair, four .45 magazines, four drone tubes.'),(1,['pack_up_0'],'Radar up, one drone tube open','The flat radar rises on a mast. A wind sensor sits on top.'),(1,['pack_plate_0'],'Guard plate stowed','The folded plate clips over the back of the pack.')])])
sheet('out/designs/HEAVY_SPOTTER_PAIR.png','Blackline heavy and spotter','Working names: Deadline (heavy, 2.5 m) and Sightline (spotter, 2.1 m). They always deploy as a pair.',3400,[
 (1220,[(1.1,['stand_0'],'Carrying the gun','A rail on the waist holds the weight. The hands only steer, by the grip and the top handle.'),(1.2,['brace_0'],'Set up to fire','The gun rests on the guard plate. The spotter has its radar up and a drone out.')]),
 (1120,[(1,['load_180'],'Packing up','The spotter lifts the gun onto the heavy\'s back mount while the heavy already has its .45 up.'),(1,['load_90'],'Packing up, from the left','Two jaws close on the gun. The heavy never stops covering.')]),
 (1290,[(1.1,['hip_180'],'Alone: 1. At the hip','Gun locked to the rail.'),(0.68,['swap1_180'],'2. Muzzle up','The gun tips and slides round.'),(0.68,['swap3_180'],'3. Locked on the back','The jaws close, hands are free.'),(1.02,['cqb_90'],'4. Carbine up','Seen from the left.')]),
 (1130,[(1,['launch_0'],'Eyes in the sky','Drones leave the pack\'s tubes. The radar is up.'),(1.35,['stand_180'],'Standing, from behind','Back mount folded flat, carbine at the waist. The spotter wears the full pack.')]),
 (200,[(1,['g3_stand_0','g3_brace_0','g3_load_180','g3_load_90','g3_swap3_180','g3_cqb_0','g3_cqb_walk_0','g3_launch_0','g3_stand_180'],'Three times game size','The detail level you approved for Blackline.')])])
sheet('out/designs/CARBINE_HOLD.png','How the heavy handles the carbine','Close-quarters technique, with the BG-60 locked on its back.',3000,[
 (1270,[(1,['cqb_0'],'Holding the carbine','Brace in the shoulder, eye behind the sight, elbows down.'),(1,['cqb_45'],'From the front','Square to the target. The front hand wraps the angled grip.'),(1,['cqb_-45'],'From the side','Knees bent, weight forward, head up.')]),
 (1270,[(1,['cqb_90'],'From the left','Left forearm under the gun, elbow down.'),(1,['cqb_walk_0'],'Moving with it up','Short heel-first steps keep the sight level.'),(1,['cqb_low_0'],'Low ready','The muzzle drops, the brace stays in the shoulder.')])])
