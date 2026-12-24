# py -3.13 -I label_reactor.py -> labelled jpgs of the reactor hall. q(x, v, z) = ship metres, v to port.
import os,shutil,json
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__))
s=open(H+'/label_belly.py',encoding='utf8').read(); exec(compile(s[:s.index("g('35_landed'")],'label_belly','exec'))
_g=g
def g(name,*a):      # only the pictures named on the command line, or all
    if len(sys.argv)<2 or name in sys.argv[1:]: _g(name,*a)
g('57_reactor_hall',(0,0,3200,2050),42,[
 ('Reactor 2','opened to show the inside',q(-166.0,-11.0,-8.0),(1330,1910),'c'),
 ('Reactor 1','',q(-168.0,15.0,2.6),(1900,60),'c'),
 ('Feeds for the seven drives','',q(-189.0,-3.0,11.0),(1250,60),'c'),
 ('Crane','can lift the core out|of a reactor',q(-158.0,1.1,22.6),(2300,60),'l'),
 ('Power stores','they empty in a flash|for guns and shields',q(-160.0,-36.0,18.6),(60,60),'l'),
 ('Two turbines a side','',q(-161.0,-40.4,-1.5),(60,1660),'l'),
 ('Pumps','push the heat out|to the fins',q(-160.0,-38.6,-17.6),(60,1800),'l'),
 ('Hot cell','robot arms work here',q(-158.0,-6.0,-28.0),(2000,1890),'l'),
 ('Beam heater','starts the reactor',q(-160.0,25.0,-7.6),(3140,1800),'r')])
g('58_reactor_opened',(0,0,2600,2300),42,[
 ('Burning gas','held in place by magnets,|it never touches a wall',px(1560,1240),(2540,1180),'r'),
 ('Centre column','the copper legs of|all twelve magnets',px(1300,780),(60,60),'l'),
 ('Magnets','twelve standing, six lying|in rings, close to the cold|of deep space',px(1800,950),(2540,70),'r'),
 ('Inner wall','blocks that catch the heat|and can be changed',px(930,1420),(60,1360),'l'),
 ('Shield','stops the rays, so people|can walk beside it',px(600,2010),(60,2060),'l'),
 ('Blue lights','the reactor is running',px(1970,1884),(2540,2120),'r')])
g('59_machine_room',(0,0,3200,2700),44,[
 ('Power stores','they fill slowly and empty|in a flash, for guns and shields',q(-170.0,30.4,18.0),(60,60),'l'),
 ('Transformers','',q(-157.9,45.4,13.4),(3140,560),'r'),
 ('Turbine','its top is off to show the blades',q(-170.4,33.0,-2.2),(60,1220),'l'),
 ('Generator','',q(-163.6,32.2,-2.6),(1500,2560),'c'),
 ('Heat exchangers','',q(-158.9,46.0,0.5),(3140,1100),'r'),
 ('Helium pumps','cold gas back to the reactor',q(-174.6,31.0,-12.0),(60,1900),'l'),
 ('Pipes to the outside fins','red goes out hot,|blue comes back cold',q(-161.2,47.0,-14.0),(3140,1960),'r')])
g('60_control_gallery',(0,0,2800,1800),40,[
 ('Reactor 2','',px(650,850),(40,60),'l'),
 ('Reactor 1','',px(2330,850),(2760,60),'r'),
 ('Chief of the watch','',px(1270,1100),(1270,1700),'c'),
 ('Six desks','',px(1850,1060),(2760,1700),'r')])
g('61_drive_feeds',(0,0,2600,2500),42,[
 ('One feed for each drive','set out as the drives|are on the stern',q(-188.6,0.0,6.0),(60,60),'l'),
 ('Copper bars','bring the power',q(-187.0,9.4,15.4),(2540,70),'r'),
 ('White pipes','bring the hydrogen that|the drives throw out',q(-188.2,8.96,0.0),(2540,1130),'r'),
 ('Seven pumps','from the tanks behind this wall',q(-188.6,10.5,-14.6),(2540,2380),'r'),
 ('Red valves','shut any line by hand',q(-187.4,-10.5,-11.85),(60,1900),'l')])
g('62_hot_cell',(0,0,2800,1900),42,[
 ('New wall blocks','',q(-173.4,-8.0,-24.3),(60,500),'l'),
 ('Used blocks','cool down in wells|under the floor',q(-165.6,-11.6,-28.2),(60,1700),'l'),
 ('Robot arms','cut out old blocks|and fit new ones',px(1755,690),(1120,60),'c'),
 ('Lift from the hall','with a sealed box|of used blocks',q(-157.0,-1.5,-24.0),(2740,1720),'r'),
 ('Thick windows','the crew stays|on the other side',q(-162.0,13.4,-26.4),(2740,120),'r')])
g('63_centre_column',(0,0,2400,2700),42,[
 ('Centre column','drawn out for repair',q(-171.0,13.2,12.0),(60,60),'l'),
 ('Crane','',q(-164.0,11.5,22.4),(2340,60),'r'),
 ('Cap','set down on the floor',q(-178.6,3.2,-19.0),(60,2520),'l'),
 ('Sealed box','takes used blocks away,|no person near',q(-157.0,13.2,-14.6),(2340,2470),'r'),
 ('Beam heater','',q(-160.5,24.0,-7.6),(2340,1500),'r'),
 ('Amber lights','this reactor is off',q(-164.6,7.0,-13.9),(1200,2560),'c')])
