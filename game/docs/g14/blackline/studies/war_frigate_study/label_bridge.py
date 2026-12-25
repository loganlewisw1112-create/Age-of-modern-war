# py -3.13 -I label_bridge.py -> labelled jpgs of the bridge. q(x, v, z) = ship metres, v to port.
import os,shutil,json
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__))
s=open(H+'/label_belly.py',encoding='utf8').read(); exec(compile(s[:s.index("g('35_landed'")],'label_belly','exec'))
I=[Image.open(f'{H}/out/56_{k}.png').convert('RGB') for k in ('open','half','shut')]; h=I[0].height+12; S=Image.new('RGB',(I[0].width,h*3-12),(11,14,19)); [S.paste(i,(0,h*n)) for n,i in enumerate(I)]; S.save(f'{H}/out/56_lids.png'); c=json.load(open(f'{H}/out/56_open.cam.json')); c['h']=S.height; json.dump(c,open(f'{H}/out/56_lids.cam.json','w'))
g('48_bridge',(0,0,3200,2000),42,[
 ("Admiral's deck",'a balcony over the bridge',q(-186.0,9.0,81.5),(60,90),'l'),
 ('Map table','plans the landing',q(-181.6,1.4,82.3),(1010,60),'l'),
 ('Captain','raised, in the middle',q(-169.7,0.0,78.3),(2540,60),'l'),
 ('Helm','pilot, co-pilot and six more desks',q(-162.7,-4.4,76.4),(3140,1210),'r'),
 ("Captain's cabin",'',q(-188.8,11.5,77.4),(60,1260),'l'),
 ('Star table','shows the way ahead',q(-177.6,0.6,77.4),(60,1430),'l'),
 ('Stairs down','',q(-184.5,-1.3,76.8),(60,1620),'l'),
 ('Battle room','no windows, deep inside|the armour',q(-174.0,-8.0,70.95),(2420,1800),'l')])
g('49_captain',(0,0,2600,1625),38,[
 ('Seven status screens','',px(1000,365),(40,60),'l'),
 ('Captain','',px(1300,1130),(1300,1560),'c'),
 ('Second in command','',px(2110,1250),(2560,1500),'r'),
 ('Launch strip','a wave of dropships leaving',px(1330,760),(2560,60),'r')])
g('50_helm',(0,0,2600,1625),38,[
 ('Pilot','',q(-162.5,1.45,76.3),(40,1500),'l'),
 ('Co-pilot','either one can fly the ship',q(-162.5,-1.45,76.3),(2560,1500),'r'),
 ('Stick in the right hand,','power levers in the left',q(-162.0,1.05,76.05),(1240,1480),'c')])
g('51_star_table',(0,0,2600,1625),38,[
 ('Planet in light','',q(-176.6,0.7,78.3),(560,120),'l'),
 ('Our ship and its course','',px(1630,559),(2560,120),'r'),
 ('Lift door','guarded by a Blackline',q(-175.0,17.6,77.6),(40,640),'l')])
g('52_battle_room',(0,0,2600,1625),38,[
 ('The ship in light','red shapes are the enemy',q(-175.0,0.4,72.9),(1300,90),'c'),
 ('Gun, missile, shield','and drone desks',q(-169.6,8.3,71.9),(40,1180),'l'),
 ('Damage screen','green is sound,|yellow is being repaired',q(-163.8,-8.6,72.4),(2560,1240),'r')])
g('53_admiral',(0,0,2600,1625),38,[
 ('Admiral','sees the whole bridge|and the strip',q(-175.6,0.0,82.9),(2560,90),'r'),
 ('Landing map','green arrows go in,|red pegs are the enemy',px(863,1105),(40,1440),'l'),
 ('Ground force desks','they run the Blacklines',px(330,810),(40,90),'l')])
g('54_cabin',(0,0,3200,1400),42,[
 ('Briefing room','eight seats and a landing map',q(-187.1,-11.0,76.8),(60,110),'l'),
 ('Stairs to the battle room','',q(-186.4,0.0,75.7),(1560,1330),'c'),
 ("Captain's cabin",'bed, desk and a corner to talk',q(-188.0,13.9,76.6),(3140,1240),'r')])
g('55_lifts',(0,0,2600,2150),40,[
 ('Bridge','',q(-157.0,3.0,78.5),(1300,130),'c'),
 ('Lift at the bridge','',q(-174.0,21.3,77.5),(2560,560),'r'),
 ('Lift on its way','the track leans,|the floor stays level',q(-174.0,-28.4,53.4),(40,900),'l'),
 ('Stores and machines','',q(-174.0,32.5,54.0),(2560,1060),'r'),
 ('Launch control','',q(-152.0,-10.0,32.0),(1300,2080),'c'),
 ('Passage','',q(-174.0,-27.0,29.8),(40,1980),'l')])
g('56_lids',(0,0,2200,3024),40,[
 ('Open','the lids hang below the glass',px(700,760),(40,60),'l'),
 ('Closing','every pane has its own lid|and its own motors',px(929,1642),(40,1080),'l'),
 ('Shut','ready for a fight',px(900,2560),(40,2090),'l')])
