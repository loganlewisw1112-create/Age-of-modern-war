# py -3.13 -I label.py  -> labelled jpgs of the cutaways. Leader lines end on real ship points (x, y, z metres).
import json,os,sys
H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H)
from still import aim
from PIL import Image,ImageDraw,ImageFont
B=lambda s:ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',s); R=lambda s:ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf',s)
def go(name,crop,S,L):
    im=Image.open(f'{H}/out/{name}.png').convert('RGB'); c=json.load(open(f'{H}/out/{name}.cam.json')); d=ImageDraw.Draw(im); boxes=[]
    for t,sub,p,(lx,ly),al in L:
        a,b=aim(p,c['az'],c['el'],c['roll']); X=a*c['k']+c['ox']; Y=b*c['k']+c['oy']
        f,g=B(S),R(int(S*.72)); subs=sub.split('|') if sub else []; w=max([d.textlength(t,font=f)]+[d.textlength(q,font=g) for q in subs]); h=S*1.3+len(subs)*S*.95; pad=S*.4
        x0=lx if al=='l' else lx-w/2 if al=='c' else lx-w; bx=(x0-pad,ly-pad*.6,x0+w+pad,ly+h+pad*.5)
        ex=min(max(X,bx[0]+10),bx[2]-10); ey=bx[3] if Y>bx[3] else bx[1] if Y<bx[1] else (bx[1]+bx[3])/2
        if bx[1]<=Y<=bx[3]: ex=bx[2] if X>bx[2] else bx[0]
        for wd,col in ((7,(8,10,14)),(3,(255,255,255))): d.line((ex,ey,X,Y),fill=col,width=wd)
        d.ellipse((X-9,Y-9,X+9,Y+9),fill=(255,255,255),outline=(8,10,14),width=3); d.rounded_rectangle(bx,10,fill=(14,18,24),outline=(120,134,150),width=2)
        d.text((x0,ly),t,font=f,fill=(255,255,255))
        for i,q in enumerate(subs): d.text((x0,ly+S*1.3+i*S*.95),q,font=g,fill=(190,202,214))
        boxes.append((t,bx))
        if not(0<X<c['w'] and 0<Y<c['h'] and crop[0]<bx[0] and crop[1]<bx[1] and crop[2]>bx[2] and crop[3]>bx[3]): print('OFF PICTURE',name,t,[int(v) for v in bx],int(X),int(Y))
    for i in range(len(boxes)):
        for j in range(i):
            a,b=boxes[i][1],boxes[j][1]
            if a[0]<b[2] and b[0]<a[2] and a[1]<b[3] and b[1]<a[3]: print('OVERLAP',name,boxes[i][0],'/',boxes[j][0])
    im.crop(crop).save(f'{H}/out/{name}.jpg',quality=92); print('OK',name)
A={}
A['9_cutaway_long']=((0,60,4800,2250),44,[
 ('Bridge','three decks in the Gate',(-172,-3,79),(60,360),'l'),
 ('Launch control','looks straight down the strip',(-160,-5,34),(1330,560),'l'),
 ('Blackline dropship lifting off','',(-95,0,47),(2050,690),'l'),
 ('Launch doors','the spine opens along its whole length',(-20,-22,37),(2560,820),'l'),
 ('14 side hangars','seven a side, floors slide out',(1,-30,24),(3480,770),'l'),
 ('Anvil in hangar 3','',(69,-34,26),(3900,960),'l'),
 ('Blackline store','spare robots, racks to the ceiling',(141,-10,4),(4740,1130),'r'),
 ('Reactor hall','one reactor opened,|hot cell below',(-170,-10,-12),(600,1850),'c'),
 ('Heavy lift','four tanks a trip,|up to the heavy pad',(-140,-6,-12.5),(1090,1950),'c'),
 ('Blackline vault','robots, weapons, repairs',(-67,-18,1),(1610,2050),'c'),
 ('Blackline vehicles','Mastodon, Nightline,|Lifeline',(-85,-12,-30),(2160,2050),'c'),
 ('Vehicle garage','runs under all the hangars',(-33,-10,-19),(2700,2050),'c'),
 ('Launch bay','Anvils drop out|through the floor',(12,-11,-30),(3220,2050),'c'),
 ('Great ramp','opens on landing',(95,-4,-34),(3700,2050),'c'),
 ('Barracks','mess hall, cabins,|gear and armoury',(62,-40,6),(4180,2050),'c')])
A['10_cutaway_across']=((0,0,2700,1900),32,[
 ('Hangar 6','an Anvil with its tank underneath',(48,39,25),(30,40),'l'),
 ('Launch strip','dropships roll out on|their sliding floors',(18,0,24),(1330,40),'l'),
 ('Hangar 5','dropship on its floor',(38,-32,24),(2670,60),'r'),
 ('Barracks','mess hall on top,|cabins, gear and|armoury below',(51,-42,9),(2670,620),'r'),
 ('Garage gallery','vehicles wait here|for their lift',(50,-49,-11),(2670,1010),'r'),
 ('Garage main floor','',(50,-22,-19.8),(2670,1250),'r'),
 ('Nightline','Blackline vehicle,|by the launch bay',(42,-29,-32),(2670,1420),'r'),
 ("Soldiers' stairs",'one tower at every lift',(51,49,6),(30,1230),'l'),
 ('Blackline vault','robots in racks four levels high',(41,-6,-3),(30,1400),'l'),
 ('Drive ramp','from the garage to the belly deck',(44,29,-31),(30,1560),'l'),
 ('Anvil dropping away','with a tank in its clamps',(46,-9,-63),(1760,1600),'l')])
A['11_lifts']=((0,0,2850,1800),34,[
 ('Winch room','two winches, one for each platform',(72,-51,28.3),(30,40),'l'),
 ('Tank level with hangar 3','',(63.3,-54,20),(1010,40),'l'),
 ('Hangar 5','',(31.5,-47,21.8),(1660,40),'l'),
 ('Two tanks on one platform','',(-4.7,-55,11),(2820,60),'r'),
 ('Two tanks on the way up','',(74.7,-55,4.5),(30,1330),'l'),
 ("Soldiers' stairs",'barracks to hangar in one climb',(52.7,-51,8),(30,1530),'l'),
 ('Barracks bunks','window rooms beside each lift',(49.5,-50,3),(860,1640),'c'),
 ('Juggernaut boarding','rides crouched to fit',(29.3,-51,-9),(1540,1640),'c'),
 ('Garage gallery','vehicles wait for their lift',(19,-50,-11),(2130,1640),'c'),
 ('Garage main floor','',(-10,-44,-19),(2820,1660),'r')])
for n in sys.argv[1:] or A: go(n,*A[n])
