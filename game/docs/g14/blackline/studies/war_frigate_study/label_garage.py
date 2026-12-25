# py -3.13 -I label_garage.py -> labelled jpgs of the vehicle garage (x along the bay, y = -metres out to port, z up)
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
g('29_garage',(0,0,3200,2300),40,[
 ('Gallery','7.5 m above the main floor',q(-2.0,37.5,-12.5),(1060,560),'r'),
 ('Hangar lift','two tanks to a platform,|two platforms to a hangar',q(-5.7,54.0,-9.5),(2500,60),'l'),
 ('Ammunition point','',q(-17.3,53.6,-10.6),(1460,240),'r'),
 ('Fuel point','',q(14.0,54.6,-10.4),(3160,470),'r'),
 ('Workshops under the gallery','turrets off, engines out',q(-12.0,39.5,-19.6),(60,880),'l'),
 ('Main battle tanks','six to a bay, chained to the deck',q(-13.0,13.0,-17.6),(60,1240),'l'),
 ('Carriers','',q(10.2,30.0,-16.6),(3160,1500),'r'),
 ('Middle road','runs the whole length',q(6.0,1.6,-20.0),(560,2160),'l')])
g('30_garage_hall',(0,0,2600,1625),36,[
 ('Gate to the heavy lift','',(-153.0,-6.0,-9.0),(1240,250),'c'),
 ('Overhead crane','',(-43.0,-8.0,-7.6),(1760,330),'l'),
 ('Ramp','main floor up to the gallery',(-52.0,-28.0,-14.6),(2560,400),'r'),
 ('Hangar lifts','on the gallery, both sides',(-80.75,45.7,-9.0),(40,430),'l'),
 ('Down to the belly deck','and the great ramp',(-52.0,24.9,-19.2),(330,650),'l'),
 ('Belly lift','this plate drops to|the launch deck below',(-66.0,3.4,-20.0),(1000,1010),'r'),
 ('Mastodon','',(-19.0,2.0,-18.6),(1060,1330),'r')])
g('31_workshop',(0,0,2800,1400),36,[
 ('Turret lifted off','main battle tank',q(-9.4,40.0,-16.6),(40,250),'l'),
 ('Spare guns','',q(-7.0,47.4,-15.4),(1140,60),'c'),
 ('Turret ring','',q(-6.7,40.6,-18.9),(500,1230),'c'),
 ('Spare engine','ready to go in',q(0.5,40.4,-19.0),(1230,1230),'c'),
 ('Engine coming out','one crane lift',q(6.6,41.4,-16.3),(1760,60),'l'),
 ('Track repair','',q(12.6,39.3,-19.58),(2760,1330),'r'),
 ('Spare track, rolled up','',q(12.0,46.8,-18.2),(2760,250),'r')])
g('32_lift_bottom',(0,0,2800,1800),36,[
 ('Backed on','so upstairs they drive|straight off, nose first',q(-7.7,52.6,-9.8),(1000,60),'l'),
 ('Laser tank backing on','the guide waves it in',q(5.7,49.0,-9.4),(2100,120),'l'),
 ('Safety arm','green light: lift is down',q(-10.75,45.7,-9.0),(40,300),'l'),
 ('Shells','up from the magazine|in an armoured hoist',q(-17.2,49.8,-11.0),(40,560),'l'),
 ('Fuel hoses','',q(15.0,54.8,-10.4),(2760,430),'r'),
 ('Edge of the gallery','main floor is below',q(-6.0,36.1,-11.6),(900,1700),'c')])
g('33_walker_bay',(0,0,2800,1600),36,[
 ('Juggernaut','six legs, 10 m across',q(-13.6,26.0,-15.2),(420,120),'l'),
 ('Service tower','its bridge slides out|to the machine',q(0.0,33.0,-14.8),(1500,60),'l'),
 ('Light mechs','',q(15.4,28.0,-14.8),(2760,420),'r'),
 ('Reload missiles','',q(-7.6,20.0,-19.0),(40,560),'l'),
 ('Blackline squad','walking in up the rear ramp',q(-3.2,11.6,-18.4),(300,1420),'l'),
 ('Mastodon','',q(12.6,9.6,-17.4),(2760,1500),'r')])
g('34_heavy_lift',(0,0,2300,2300),38,[
 ('Launch strip level','the heavy pad',(-18.0,4.0,16.0),(40,90),'l'),
 ('One lift, 30 x 33 m','six main battle tanks,|a Juggernaut and two mechs',(4.0,-7.6,-4.0),(2260,90),'r'),
 ('Guide rails','on the walls',(-15.0,10.6,6.0),(40,1560),'l'),
 ('Telescoping rams','one at each corner',(11.0,12.5,-14.0),(40,2010),'l'),
 ('Garage floor','next load waits behind the rail',(26.0,-5.0,-18.6),(2260,2120),'r')])
