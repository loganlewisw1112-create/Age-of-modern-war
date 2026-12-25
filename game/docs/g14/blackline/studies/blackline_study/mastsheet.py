# python mastsheet.py : builds the Mastodon sheets from out/mast/*.png into out/designs/
from PIL import Image,ImageDraw,ImageFont
BG=(24,26,28);PN=(110,126,106);TX=(238,236,230);DM=(176,180,176)
f=lambda n,s:ImageFont.truetype(f'C:/Windows/Fonts/{n}.ttf',s)
H1,H2,P=f('segoeuib',44),f('segoeuib',25),f('segoeui',21)
def art(n):
    i=Image.open(f'out/mast/{n}.png'); return i.crop(i.getbbox())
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
sheet('out/designs/MASTODON_OUTSIDE.png','Mastodon, 11.5 m, for Blackline','2.5 m longer than before, all of it troop bay. Low turret, two door guns, folding mast, smoke tubes at all four corners.',2720,[
 (900,[(1,['closed_0'],'Closed up, from the front','Same nose, wheel pods and armour style as the version you approved.'),(1,['closed_180'],'Closed up, from behind','The new length sits between the side door and the rear wheels.')]),
 (1110,[(1,['exit_180'],'Squad going out','The body kneels and the ramp drops. The lights are off, the turret and door guns cover the exit.')]),
 (400,[(1,['closed_0.0','closed_45.0','closed_90.0','closed_135.0'],'Around the vehicle, 1 to 4','')]),
 (400,[(1,['closed_180.0','closed_225.0','closed_270.0','closed_315.0'],'Around the vehicle, 5 to 8','')])])
sheet('out/designs/MASTODON_BAY.png','Mastodon troop bay','Roof and near wall removed to show the inside. Pale edges are the cuts. Every robot is the real model at its real size.',2560,[
 (1150,[(1,['cut_left_180'],'Loaded: 12 Blacklines on the walls, heavy and spotter in their docks','Six seats on each wall, all facing in. The walkway runs from the docks straight to the ramp, 1.18 m clear between their feet.')]),
 (930,[(1.12,['cut_right_270'],'From the other side','Breaching charges hang by the ramp, to grab on the way out.'),(1,['cut_front_90'],'From the front','Front wall removed. Magazines beside the heavy, shells and spare drones beside the spotter.')]),
 (1260,[(1,['cut_exit_180'],'Going out','They stand up into the walkway and go straight down the ramp. Nobody has to climb over a seat.')]),
 (810,[(1.12,['dock_heavy_90','dock_heavy_180'],"The heavy's dock",'Pads press down on both shoulders, arms hold the ribs, a clamp locks its back mount.'),(1,['dock_spotter_0','dock_spotter_180'],"The spotter's dock",'Eight 60 mm shells beside its backpack, and a plate that charges its drones.')]),
 (690,[(1,['dock_heavy_empty_90'],"Heavy's dock, open",'The arms swing out and the pads lift. The light turns green.'),(1,['dock_spotter_empty_0'],"Spotter's dock, open",'Smaller frame, with a rest for the knee and the front foot.')])])
sheet('out/designs/MASTODON_WEAPONS.png','Mastodon weapons','Low outline, short sleeved barrels, and the missiles stay hidden until needed.',2560,[
 (660,[(1,['turret_low_0'],'Turret, missiles hidden','Twin 30 mm cannons. The boxes lie flush in their armoured pockets.'),(1,['turret_up_0'],'Missiles up','Each box swings up on arms and its nose doors open. Two missiles per side.')]),
 (1070,[(1.95,['missiles_0'],'On the vehicle','Turret turned, missiles up, mast raised.'),(0.8,['mast_up_180'],'Sensor mast','Lies flat on the roof when not in use.')]),
 (800,[(1.3,['open_135'],'Door guns in place','One above each side door, aimed out over it. The heavy is kneeling inside the open door.'),(0.55,['door_gun_0'],'Door gun up close','Silenced, belt box on the side, own red-lens sight.')])])
