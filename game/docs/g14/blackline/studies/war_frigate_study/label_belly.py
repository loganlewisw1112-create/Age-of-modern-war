# py -3.13 -I label_belly.py -> labelled jpgs of the belly deck (x along the ship, y = -metres out to port, z up)
import json,math,os,sys
H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H)
s=open(H+'/label.py',encoding='utf8').read(); exec(compile(s[:s.index('A={}')].replace('__file__',repr(H+'/label.py')),'label','exec'))
q=lambda x,v,z:(x,-v,z); flat=aim
def aim(p,az,el,roll):      # perspective pictures: pull the point toward the middle the way dump.gd does
    if not PV: return flat(p,az,el,roll)
    a,e=math.radians(az),math.radians(el); v=(math.cos(e)*math.cos(a),math.cos(e)*math.sin(a),math.sin(e)); r=[p[i]-PV[1][i] for i in range(3)]; w=1-sum(x*y for x,y in zip(r,v))/PV[0]
    return flat(tuple(PV[1][i]+r[i]/w for i in range(3)),az,el,roll)
PV=None
def px(X,Y): return ('px',X,Y)      # point given straight in picture pixels
_go=go
def go(name,crop,S,L):
    c=json.load(open(f'{H}/out/{name}.cam.json')); global aim; old=aim
    aim=lambda p,*k: ((p[1]-c['ox'])/c['k'],(p[2]-c['oy'])/c['k']) if p[0]=='px' else old(p,*k)
    _go.__globals__['aim']=aim
    try: _go(name,crop,S,L)
    finally: aim=old; _go.__globals__['aim']=old
def g(name,*a):
    global PV
    c=json.load(open(f'{H}/out/{name}.cam.json')); PV=(c['persp'],c['at']) if c.get('persp') else None; go(name,*a)
g('35_landed',(0,0,2600,1300),36,[
 ('Great ramp','30 m wide, 14 m down',q(124.0,6.0,-46.4),(1500,1130),'r'),
 ('Eight landing legs','they fold into the hull in flight',q(35.0,-55.0,-42.0),(620,1010),'l')])
g('36_great_ramp',(0,0,2600,1463),36,[
 ('Great ramp','three lanes, 30 m wide',q(112.0,4.8,-42.6),(620,960),'r'),
 ('End pieces','five planks slide out and|sit flat on rough ground',q(130.0,-11.0,-46.4),(620,1180),'r'),
 ('Lift rams','two on each side',px(914,757),(660,700),'r'),
 ('Landing leg','',q(103.0,57.0,-43.0),(2140,560),'r')])
g('37_belly_deck',(0,0,3400,1880),44,[
 ('Great ramp','down to the ground, facing the bow',q(100.0,-3.0,-40.0),(60,1010),'l'),
 ('Assembly floor','both roads meet here',q(63.0,-8.0,-34.0),(620,860),'c'),
 ('Way down from the garage','14 m down, 66 m long',q(20.0,-29.0,-26.0),(1000,560),'c'),
 ('Garage floor','one deck up',q(-32.0,-40.0,-20.0),(1500,170),'c'),
 ('Launch bay','six Anvils on folding belly doors',q(24.0,23.8,-29.0),(1960,1560),'l'),
 ('Belly lift','from the garage',px(1716,930),(2360,1330),'l'),
 ('Blackline hangar','62 vehicles',q(-52.0,33.8,-28.4),(2760,1060),'l'),
 ('Blackline road','past the launch bay to the ramp',q(34.0,29.0,-34.0),(1560,1720),'l'),
 ('Lift from the robot vault','',q(-112.0,0.0,-30.2),(3340,150),'r')])
g('38_ramp_steps',(0,0,1900,2240),40,[
 ('1. Shut','the ramp is the floor inside|and the armour outside',(97.0,-9.0,-34.0),(60,60),'l'),
 ('2. Lowering','the end pieces start to slide out',(126.0,8.0,-77.3),(60,980),'l'),
 ('3. Down','66 m long, about 12 degrees',(132.0,8.0,-127.6),(60,1700),'l'),
 ('Lift rams','',(98.6,-15.9,-108.0),(1840,1390),'r')])
g('39_belly_launch',(0,0,2600,1625),36,[
 ('Folding belly doors','they hang straight down when open',q(40.0,21.6,-44.0),(1300,150),'l'),
 ('Overhead arms','hold each Anvil until it drops',px(1254,580),(860,330),'r'),
 ('Dropped','each with a Hunter Tank',q(46.0,9.0,-66.0),(560,1080),'r'),
 ('Great ramp, shut','',px(200,190),(60,400),'l'),
 ('Docking ring','',q(-55.0,-4.0,-39.8),(2540,1440),'r')])
g('40_blackline_hangar',(0,0,2600,1625),38,[
 ('Lift from the robot vault','',(-108.0,3.4,-25.0),(1240,440),'c'),
 ('Mastodons','ten, facing the way out',(-70.0,10.6,-29.4),(640,560),'c'),
 ('Parking racks','Nightlines and Lifelines,|two high',px(230,690),(60,400),'l'),
 ('Stacker','lifts them down',px(2508,470),(2300,290),'r'),
 ('Floor hatch','to the docking ring',(-54.0,1.0,-34.0),(1180,1500),'c')])
