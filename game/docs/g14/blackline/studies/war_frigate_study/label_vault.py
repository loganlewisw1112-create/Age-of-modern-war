# py -3.13 -I label_vault.py -> labelled jpgs of the detailed vault (x along the bay, y = -metres out to port, z up)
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
g('17_vault',(0,0,2600,1700),32,[
 ('Way to the squad lift','one squad of six at a time',q(-17,18.2,0.0),(40,560),'l'),
 ('Squad carrier','rides along the racks and|lifts six robots at once',q(-6.9,17.2,8.5),(640,30),'l'),
 ('Empty racks','these robots are on the floor',q(-14.6,21.7,-1.7),(40,860),'l'),
 ('Charging rack','green full, amber charging|white awake, red empty',q(-14.6,21.7,12.4),(40,150),'l'),
 ('Spare parts','',q(5.5,21.2,12.6),(2560,60),'r'),
 ('Armoury','',q(8.0,21.6,7.7),(1900,40),'c'),
 ('Power packs','',q(12.0,21.0,3.4),(2570,860),'r'),
 ('Repair shop','',q(10.0,20.3,-3.4),(2570,1130),'r'),
 ('Wake-up desk','wakes a squad and|sends it to its lift',q(12.3,11.0,-3.6),(2330,1540),'c'),
 ('Squads waiting on their squares','',q(-3.0,10.6,-4.4),(900,1610),'c')])
g('18_vault_hall',(0,0,2600,1450),32,[
 ('Six robots riding a carrier','',(-13,-17.0,1.9),(1960,560),'c'),
 ('Armoured door','at the end of the hall',(-120.5,0,-1),(1300,330),'c'),
 ('Guide light','leads each squad to its lift',(-24,14.9,-4.4),(760,1090),'l'),
 ('Wake-up desk','',(2.0,-0.7,-3.4),(1700,1330),'l'),
 ('Way to a squad lift','under the red light',(-18.05,18.2,-0.05),(560,640),'l'),
 ('Power packs','',(-8.0,21,1.6),(330,560),'l')])
g('19_squad_carrier',(0,0,2600,1700),32,[
 ('Squad carrier','two masts on floor rails, a|platform for six in between',q(-15.8,17.25,4.4),(40,60),'l'),
 ('Rail drops into the deck','while the carrier is docked',q(-9.0,18.25,0.2),(1330,1420),'c'),
 ('Awake, waiting its turn','',q(-7.85,21.35,1.9),(1500,30),'l'),
 ('Charger','power and coolant go down|into the back plate',q(-1.9,21.7,3.1),(2100,100),'l'),
 ('Shoulder clamps open','',q(-13.0,21.5,1.75),(620,30),'l'),
 ('Motor and hoist','',q(-15.8,16.62,-3.4),(40,1000),'l'),
 ('Asleep, lights dimmed','rifle locked to the chest',q(-14.6,21.2,-2.9),(560,1560),'l')])
g('20_squad_lift',(200,0,2500,1800),32,[
 ('Winch','',(-17.0,-26.7,24.6),(1100,150),'l'),
 ('Lift car at the hangar','six robots step out together',(-16.3,-26.8,20.6),(860,480),'l'),
 ('Hangar 03','',(-16,-40,24),(2110,640),'c'),
 ('Barracks','',(-14.6,-38,4),(2130,1740),'c'),
 ('Shaft inside the wall','about 22 metres up',(-17.8,-26.6,4),(1630,1700),'c'),
 ('Next squad waits its turn','',(-17,-18.2,-3.6),(960,1740),'c'),
 ('Vault racks','',(-49.5,-18.2,4.7),(300,1130),'l'),
 ('Launch strip above the vault','',(-15.5,-16,15.9),(300,600),'l')])
g('21_workshops',(0,0,2000,2200),32,[
 ('Spare parts','arms, legs, heads and chests',q(5.0,21.3,12.6),(60,60),'l'),
 ('Armoury','spare rifles and magazines',q(12.0,21.6,7.6),(1960,560),'r'),
 ('Power packs','a small gantry swaps them',q(2.8,21.1,2.0),(30,1290),'l'),
 ('Repair shop','machines fit a new left arm',q(4.6,20.8,-3.0),(30,1640),'l'),
 ('Tool chest','',q(14.8,21.2,-2.8),(1960,1650),'r')])
