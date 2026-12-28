# py -3.13 -I label_hangar.py -> labelled jpgs of the detailed hangar (x along the hangar, y = -metres out to port, z up)
import os,sys
H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H)
s=open(H+'/label.py',encoding='utf8').read(); exec(compile(s[:s.index('A={}')].replace('__file__',repr(H+'/label.py')),'label','exec'))
q=lambda x,v,z:(x,-v,z)
go('12_hangar',(0,0,2600,1500),30,[
 ('Control room','watches the floor and the crane',q(-13.8,40.2,29.0),(40,40),'l'),
 ('Squad lift','brings six robots at a time|up from the vault',q(-16.0,24.1,20.6),(30,560),'l'),
 ('Robots in charging racks','',q(-15.4,33.9,20.4),(30,330),'l'),
 ('Crane with a missile box','reloads the roof launcher',q(-3.6,34.4,27.8),(1290,30),'c'),
 ('Lift 5 is up','drop pods arrive on it',q(-3,45.2,24.9),(1840,40),'c'),
 ('Lift 6 is below','door stays shut',q(4,45.2,23.4),(2570,70),'r'),
 ('Fuel and power','',q(15,44.8,20.1),(2570,1200),'r'),
 ('Drop pod on its loader','drives under the ship|and lifts the pod in',q(-3.8,28.2,19.8),(340,1330),'l'),
 ('Service stand','',q(4.6,27.2,20.3),(1180,1370),'c'),
 ('Sliding floor','rolls out over the strip',q(12,24.45,17.5),(2000,1370),'c')])
go('13_boarding',(0,0,2600,1500),30,[
 ('Robots boarding','the ramp fits inside|with the floor slid in',q(-10.5,35.2,20.8),(40,420),'l'),
 ('Crew door','stairs to the barracks|and the robot vault',q(-14.2,45.1,20.0),(40,1350),'l'),
 ('Drop pod waiting on the lift','',q(-5.7,50.6,20.4),(60,130),'l'),
 ('Roof launcher up','for its reload',q(-3.8,34.8,26.2),(1700,30),'c'),
 ('Pod going into its tube','',q(-1.2,31.9,20.4),(1180,1420),'c'),
 ('Walkway','',q(9,44,27.7),(2150,60),'c'),
 ('Wheels and motor','drive the floor along its rails',q(-5.2,24.9,16.8),(2090,1370),'c')])
go('14_anvil_loading',(0,0,2600,1500),30,[
 ('Tank under the Anvil','clamps come down and lift it',q(1,33.5,19.6),(520,1390),'c'),
 ('Next tank rolls off lift 6','',q(5.7,46.8,19.6),(2570,130),'r'),
 ('Third tank on lift 5','',q(-7.3,47.4,19.1),(1500,30),'c'),
 ('Soldiers waiting to board','',q(-12.5,26.4,19.6),(30,640),'l'),
 ('Fuel hose','',q(11.4,40.6,18.3),(2570,1290),'r')])
go('15_double_lift',(60,60,1960,2140),32,[
 ('Winch room','one drum and motor per platform',q(-3.5,51,27.6),(90,90),'l'),
 ('Hangar','',q(-7.5,33,18.2),(1930,160),'r'),
 ('Platform at the top','pins lock it level with the floor',q(-9.6,55.8,17.6),(1930,1000),'r'),
 ('Platform on its way up','two tanks at once',q(8,55.8,1.2),(90,1000),'l'),
 ('Barracks','either side of the shaft',q(13.5,54,1.6),(90,1760),'l'),
 ('Counterweight','goes down as the|platform goes up',q(-11,51.5,-9),(1930,1760),'r'),
 ('Garage gallery','gates stay shut until|the platform is down',q(-1.6,45.9,-11.5),(1010,2020),'c')])
go('16_floor_sliding',(0,0,2600,1500),30,[
 ('Lift doors shut','before the floor moves',q(6,45.2,22),(2570,230),'r'),
 ('Arms','keep the floor straight',q(13.2,42,17.6),(2570,1050),'r'),
 ('Folding chain','carries power and fuel|to the moving floor',q(9.7,39,16.8),(2570,1260),'r'),
 ('Toothed track','the motors climb along it',q(-5.75,8,16.4),(700,1390),'c'),
 ('Rail','three of them take the weight',q(-11.5,9,16.5),(40,820),'l'),
 ('Marshaller','',q(14.2,9.6,17.6),(1700,1420),'c')])
