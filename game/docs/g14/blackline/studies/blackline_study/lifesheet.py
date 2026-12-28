# python -I lifesheet.py : builds the Lifeline sheets from out/life/*.png into out/designs/ (layout code comes from mastsheet.py)
src=open('mastsheet.py',encoding='utf8').read().split("sheet('out/designs/")[0].replace('out/mast','out/life')
exec(src)
def crop(n,o,cx,cy,w,h):      # fills a whole panel of w x h, centred on a point given as fractions of the drawn area
    i=Image.open(f'out/life/{n}.png'); b=i.getbbox(); x=int(b[0]+cx*(b[2]-b[0])-w/2); y=int(b[1]+cy*(b[3]-b[1])-h/2)
    c=Image.new('RGBA',(w,h),PN+(255,)); c.alpha_composite(i.crop((x,y,x+w,y+h))); c.save(f'out/life/{o}.png')
crop('closed_1','face_close',.77,.66,1314,900); crop('closed_1','arm_close',.24,.30,1314,900); crop('climb_1','wheel_close',.55,.72,1194,1010); crop('cut_left_181','repair_close',.42,.42,1175,900)
sheet('out/designs/LIFELINE_OUTSIDE.png','Lifeline, the Blackline recovery vehicle','7.9 m long with the tail step, 4.5 m wide. The roof is 2.1 m high, the folded arms stand 3.7 m high.',2720,[
 (1010,[(1,['closed_0'],'From the front','Two huge arms always show, folded over its back. Armoured wheel pods, a toothed blade to shove wreckage aside, one red eye.'),(1,['closed_180'],'From behind','The two thick tail doors swing out as shield walls. The white ticks count robots brought home.')]),
 (900,[(1,['face_close'],'The face','One deep eye under a heavy armoured brow. The ridge in the hood hides the gun.'),(1,['arm_close'],'The arms','Each forearm carries its own shield plate, so whatever it holds is covered.')]),
 (470,[(1,['closed_0.0','closed_45.0','closed_90.0','closed_135.0'],'Around the vehicle, 1 to 4','')]),
 (470,[(1,['closed_180.0','closed_225.0','closed_270.0','closed_315.0'],'Around the vehicle, 5 to 8','')]),
 (1180,[(1,['size_0'],'Size, next to the Nightline','With one Blackline in front. All at the same scale.')])])
sheet('out/designs/LIFELINE_AT_WORK.png','Lifeline at work','It stops beside the fallen, the sentries hop off, and the arms load through the roof.',2720,[
 (1180,[(1,['work_180'],'Picking up under guard','One arm swings a dead robot over the open roof. Two Pickers gather the loose pieces. The sentries and the hood gun keep watch.')]),
 (1130,[(1,['both_225'],'Both arms at once','One drops a robot in while the other grabs the next.'),(1.28,['winch_180'],'Pulling in a crippled one','The winch drags the sled up the ramp behind the shield walls. This robot is still alive.')])])
sheet('out/designs/LIFELINE_WHEELS_AND_GUN.png','Lifeline wheels and gun','Six separate wheels. Each has its own armoured arm, spring, motor and steering.',2480,[
 (1010,[(1,['climb_0'],'Climbing over blocks','Front wheel up 34 cm, rear wheel up 17 cm. The body stays level.'),(1,['wheel_close'],'One wheel up close','The arm swings up and squeezes its own spring. The armoured pod moves and turns with the wheel.')]),
 (900,[(1,['pivot_0'],'Turning on the spot','Front and rear wheels turn 52 degrees, so it spins around its own middle.'),(1.05,['lost_180'],'One wheel shot off','The empty arm lifts clear and the other five carry the weight.')]),
 (1010,[(1,['gun_0'],'Gun up','Two doors open in the hood and the gun rises. Shut, you cannot see it.')])])
sheet('out/designs/LIFELINE_BAY.png','Lifeline work bay','Cover and near wall removed to show the inside. Pale edges are the cuts. Every robot is the real model at its real size.',2560,[
 (1060,[(1,['cut_left_180'],'Loaded: four dead or crippled robots on racks, one being repaired','The sled lies on the floor between the racks.')]),
 (900,[(1.1,['cut_right_270'],'From the other side','Glass-sided parts bin, spare arms on the shelf.'),(1,['repair_close'],'Repair place','Two thin arms weld the broken robot.')])])
crop('low_181','low_close',.60,.42,1130,1130)
sheet('out/designs/LIFELINE_ROOF_LOADING.png','Lifeline, loading through the roof','The roof panels slide forward and stack while the arm swings the body across, so nothing stops or waits. The tail stays shut.',2860,[
 (680,[(1,['load1_180'],'1. Grab','One claw closes round the body beside the vehicle. Roof shut.'),(1,['load2_180'],'2. Lift','The rear panel starts to slide forward as the body leaves the ground.'),(1,['load3_180'],'3. Swing over','The roof is open before the body gets there.')]),
 (680,[(1,['load4_180'],'4. Lower','It goes straight down onto a free rack.'),(1,['load5_180'],'5. Let go','The claw opens and lifts clear.'),(1,['load6_180'],'6. Shut','Panels close, arm folds, ready to drive.')]),
 (1130,[(1.45,['both_225'],'Both arms at once','The left arm drops one in while the right arm grabs the next. The hood gun and two Blacklines keep watch.'),(1,['low_close'],'Reaching the lower rack','The upper rack swings up flat against the wall, so the arm can lower a body past it.')])])
crop('step_180','step_close',.77,.70,1040,1000); crop('on_180','on_close',.66,.62,869,860); crop('off_180','off_close',.66,.62,869,860); crop('guard_180','guard_close',.70,.55,869,860); crop('ride_200','ride_close',.60,.70,1314,1000); crop('ride_225','ride_back',.50,.74,1314,1000)
sheet('out/designs/LIFELINE_SENTRIES.png','Lifeline, sentries on the tail step','Each tail door has a short step and grab handles. Two Blacklines hop on, hold on while it drives, and hop off to defend it.',2720,[
 (1000,[(1.5,['ride_180'],'Riding','Loaded and moving. One hand on the rail, rifle ready in the other, one sentry watching each side.'),(1,['step_close'],'The step and handles','48 cm off the ground, 42 cm deep, ridged so feet grip. One rail across and two upright bars per door.')]),
 (860,[(1,['on_close'],'1. Hop on','Left foot up, hand on the rail. The other one is running in.'),(1,['off_close'],'2. Hop off','It stops and they are off, both hands back on the rifle.'),(1,['guard_close'],'3. Defend','They cover the rear corners while the arm loads through the roof.')]),
 (1000,[(1,['ride_close'],'Holding on','Knees bent, leaning out from the door.'),(1,['ride_back'],'Seen from behind','Both fit side by side, inside the width of the wheels.')])])
crop('closed_1','pod_a',.76,.62,869,860); crop('podhalf_1','pod_b',.76,.62,869,860); crop('pods_1','pod_c',.76,.62,869,860); crop('podsall_45','pod_front',.50,.76,1420,1000)
sheet('out/designs/LIFELINE_MISSILES.png','Lifeline, pop-out missile pods','Two small pods in the hood, one each side of the gun. Three tubes each, six missiles in all.',2720,[
 (1160,[(1.55,['launch_0'],'Firing','A push of cold gas kicks each missile out. Its motor lights only once it is clear of the vehicle.'),(1,['pods_0'],'Pods out','Pods up, gun still hidden.')]),
 (860,[(1,['pod_a'],'1. Shut','Two flush armoured lids are all you see.'),(1,['pod_b'],'2. Popping out','The lids swing outward and the pods rise. The far one is ahead of the near one in this picture.'),(1,['pod_c'],'3. Ready','Above the hood, clear of the brow, pointing slightly up.')]),
 (1000,[(1.2,['pod_front'],'Everything open, from the front','Missiles, gun, roof and full steering at once.'),(1,['pods_90'],'From the other side','')])])
