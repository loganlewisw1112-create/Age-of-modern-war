# py -3.13 -I label_barracks.py -> labelled jpgs of the barracks and the reserve store (x along the bay, y = -metres out to port, z up)
import json,math,os,sys
H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H)
s=open(H+'/label.py',encoding='utf8').read(); exec(compile(s[:s.index('A={}')].replace('__file__',repr(H+'/label.py')),'label','exec'))
q=lambda x,v,z:(x,-v,z); flat=aim
def aim(p,az,el,roll):      # perspective pictures: pull the point toward the middle the way dump.gd does
    if not PV: return flat(p,az,el,roll)
    a,e=math.radians(az),math.radians(el); v=(math.cos(e)*math.cos(a),math.cos(e)*math.sin(a),math.sin(e)); r=[p[i]-PV[1][i] for i in range(3)]; w=1-sum(x*y for x,y in zip(r,v))/PV[0]
    return flat(tuple(PV[1][i]+r[i]/w for i in range(3)),az,el,roll)
PV=None
def g(name,*a):
    global PV
    c=json.load(open(f'{H}/out/{name}.cam.json')); PV=(c['persp'],c['at']) if c.get('persp') else None; go(name,*a)
g('22_barracks',(0,0,3200,2050),36,[
 ('Mess hall','336 seats, more than|one block needs',q(-7.6,38,9.0),(40,330),'l'),
 ('Galley','cooks serve along|one long counter',q(9.0,43.3,9.1),(3160,330),'r'),
 ('Bunk decks','two of them, 144 beds each,|one company to a deck',q(-10.7,41.3,6.0),(40,900),'l'),
 ('Washroom','showers and basins',q(15.0,45.0,4.9),(3160,820),'r'),
 ('Doors to the stairs','on every deck',q(-14.0,45.4,9.4),(40,620),'l'),
 ('Gear room','lockers for helmets, vests and packs',q(-4.0,44.0,-3.6),(1000,1930),'c'),
 ('Armoury','rifles handed over|a counter',q(6.0,42.1,-3.4),(2080,1890),'c'),
 ('Gym','',q(14.2,45.0,-3.4),(3160,1500),'r')])
g('23_mess_hall',(0,0,2600,1450),32,[
 ('Platoon shields','',(-0.0,-23.4,11.6),(60,60),'l'),
 ('Screen','news and the world below',(-6.5,-45.2,11.8),(1760,60),'c'),
 ('Way to the stairs','',(-14,-45.4,9.8),(1560,300),'c'),
 ('Serving counter','slide your tray along,|cooks fill the plate',(4.0,-43.3,9.2),(2560,800),'r')])
g('24_bunk_room',(0,0,2400,1600),32,[
 ('Bunks three high','24 beds to a room',q(-3.6,40.2,7.35),(40,60),'l'),
 ('Curtain and reading lamp','every bed is its own small room',q(-1.7,44.6,7.0),(1240,40),'l'),
 ('Locker under the mattress','two drawers each',q(1.0,44.55,5.3),(2360,420),'r'),
 ('Off duty: a card game','',q(-0.5,41.9,4.8),(420,1500),'l'),
 ('Near beds cut away','so you can see in',q(2.63,40.0,4.32),(2360,1440),'r')])
g('25_gear_room',(0,0,2800,1200),32,[
 ('Green: kit is in the locker','red: kit is being worn',q(-8.08,44.7,-2.0),(60,40),'l'),
 ('Helmet, vest, pack and boots','',q(-7.1,44.9,-2.9),(860,40),'l'),
 ('Buddy check','',q(-1.8,41.9,-3.0),(1300,1120),'c'),
 ('Rifle racks','',q(8.4,45.1,-2.0),(2760,120),'r'),
 ('Counter','every rifle is|signed for',q(5.0,41.9,-3.9),(2100,1080),'c'),
 ('Rocket tubes','',q(9.95,43.6,-3.2),(2760,1080),'r')])
g('26_stairs_to_hangar',(0,0,2000,2500),36,[
 ('Hangar','the dropship waits here',(-15,-38.0,18.3),(40,40),'l'),
 ('Launch strip level','',(-14,-39,15.2),(30,900),'l'),
 ('Mess hall','',(-15,-38,8.3),(30,1310),'l'),
 ('Bunks','',(-15,-38,4.1),(30,1640),'l'),
 ('Bunks','',(-15,-38,-0.1),(30,1960),'l'),
 ('Gear and armoury','',(-15,-40,-4.3),(300,2430),'l'),
 ('Stair tower','a platoon climbs 22 metres,|two side by side',(-11.7,-49.5,12.9),(1960,200),'r')])
g('27_reserve_store',(0,0,2800,1800),36,[
 ('4,032 robots asleep','14 racks like this one,|half the store is shown',q(24.0,1.6,9.4),(1980,60),'l'),
 ('Crane','one in every aisle, pulls out|a whole crate of six',q(23.5,1.0,4.0),(1500,1640),'c'),
 ('Hand-over spot','crane lowers the crate|onto a cart',q(7.4,1.6,-4.4),(760,1620),'c'),
 ('Self-driving cart','follows the white line',q(1.8,4.6,-3.9),(60,1500),'l'),
 ('Armoured door to the vault','',q(-0.4,3.0,0.88),(40,760),'l'),
 ('Awake and walking','straight into the vault',q(-7.2,0.0,-2.5),(40,1000),'l'),
 ('Crate of six','three in front, three behind',q(33.6,1.5,-3.0),(2760,1640),'r')])
g('28_reserve_aisle',(0,0,1900,2100),32,[
 ('Crane mast','runs on a floor rail',(12.3,0.0,3.4),(1870,60),'r'),
 ('Crate coming out','lights on, robots waking',(13.6,-1.2,3.2),(40,560),'l'),
 ('Asleep, lights dimmed','',(10.5,2.0,0.6),(1870,1330),'r'),
 ('Fault light','green ready, amber needs a check',(12.45,-1.5,1.12),(40,1290),'l')])
