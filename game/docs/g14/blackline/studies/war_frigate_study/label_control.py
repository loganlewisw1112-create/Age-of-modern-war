# py -3.13 -I label_control.py -> labelled jpgs of launch control. Label points are picture pixels.
import os,shutil,json
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__))
s=open(H+'/label_belly.py',encoding='utf8').read(); exec(compile(s[:s.index("g('35_landed'")],'label_belly','exec'))
a,b=(Image.open(f'{H}/out/46_{k}.png').convert('RGB') for k in ('open','shut')); S=Image.new('RGB',(a.width,a.height*2+16),(11,14,19)); S.paste(a,(0,0)); S.paste(b,(0,a.height+16)); S.save(f'{H}/out/46_shutters.png'); c=json.load(open(f'{H}/out/46_open.cam.json')); c['h']=S.height; json.dump(c,open(f'{H}/out/46_shutters.cam.json','w'))
g('41_launch_control',(0,0,3200,2000),42,[
 ("Boss's deck",'boss, deputy and six traffic|controllers',px(792,436),(60,90),'l'),
 ('Slanted glass','sees over the spine doors|even when they are shut',px(1386,690),(960,60),'l'),
 ('Flight desks','craft coming in',px(449,1056),(60,1480),'l'),
 ('Strip table','the strip in small, 1 to 45',px(739,1228),(60,1740),'l'),
 ('Robot desks','five desks for the Blacklines',px(1003,1426),(620,1850),'l'),
 ('Ten system desks','doors, floors, lifts, fuel, weapons',px(1412,1426),(1230,1850),'l'),
 ('14 hangar desks','one for each dropship',px(1624,1393),(1990,1850),'l'),
 ('Tall windows','straight down the strip',px(1742,1188),(2640,1850),'l'),
 ('Heavy pad','with an Anvil',px(2270,911),(2560,520),'l')])
g('42_boss_deck',(0,0,2600,1625),38,[
 ('Boss','gives the go for every wave',px(1690,1090),(1960,1490),'l'),
 ('Red handle','stops every launch at once',px(1300,915),(1300,1490),'c'),
 ('Deputy','brings craft back in',px(900,1090),(640,1490),'r'),
 ('Traffic controllers','three on each side',px(130,1040),(40,1310),'l'),
 ('Wave leaving','two dropships at a time',px(1160,190),(960,110),'r')])
g('43_launch_floor',(0,0,2600,1625),38,[
 ('Status board','green ready, yellow loading,|blue already gone',px(420,340),(40,60),'l'),
 ('Hangar desks','the number is the hangar',px(230,960),(40,1420),'l'),
 ('System desks','',px(1990,1110),(2560,1440),'r'),
 ('Strip table','',px(1230,1500),(560,1540),'r')])
g('44_strip_table',(0,0,2600,1625),38,[
 ('Dropships in place','each piece moves when|the real one moves',px(1090,900),(560,480),'r'),
 ('Heavy pad','with the Anvil',px(860,1265),(1120,1500),'c'),
 ('Shirt colour is the job','yellow launch, blue lifts, green repair,|red weapons, white safety',px(1860,880),(2560,1330),'r')])
g('45_hangar_desk',(0,0,2600,1625),38,[
 ('Hangar number and state light','green means ready',px(1440,700),(1480,470),'l'),
 ('Hangar camera','',px(960,790),(700,440),'r'),
 ('Checklist','every light must be green',px(1700,860),(2570,640),'r'),
 ('Launch handle','slides the floor out|and frees the dropship',px(1420,1130),(1840,1440),'l')])
g('46_shutters',(0,0,2200,2616),40,[
 ('Open','',px(418,307),(40,60),'l'),
 ('Shut','plates slide up from below and|down from the roof in a fight',px(520,1640),(40,1376),'l')])
g('47_rings',(0,0,2600,1625),38,[
 ('Computers','14 racks',px(930,684),(930,330),'c'),
 ('Armoured door','two Blacklines on guard',px(2090,520),(2560,180),'r'),
 ('Flight desks','craft coming in',px(2190,760),(2560,1000),'r'),
 ('Strip table','',px(1450,794),(1610,1130),'c'),
 ('Robot desks','they watch every Blackline|on the ship',px(383,1013),(40,1290),'l')])
