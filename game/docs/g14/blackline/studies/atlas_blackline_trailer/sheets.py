# python -I sheets.py : builds the sheets from out/*.png into out/designs/ (layout code comes from blackline_study/mastsheet.py)
import os; os.makedirs('out/designs',exist_ok=True)
src=open('../blackline_study/mastsheet.py',encoding='utf8').read().split("sheet('out/designs/")[0].replace('out/mast','out')
exec(src)
D='out/designs/'
sheet(D+'1_CLOSED.png','Atlas Blackline trailer, closed','Hitched to the standard HT-90. 23.6 m long together, 3.8 m wide, 4.4 m to the trailer roof. Nothing on the outside gives it away until it opens.',2720,[
 (1720,[(1,['closed_0'],'From the front','Ribbed grey cargo box with no name or badge, only a size code and handling marks. The unit on its nose looks like a fridge unit and hides the heat from the charging docks.')]),
 (1620,[(1,['closed_180'],'From behind','The back looks like normal container doors. It is one ramp. The side doors, roof hatch and smoke lids show only as thin seams.')])])
sheet(D+'2_INSIDE.png','Inside, all 26 robots docked','Roof and near wall removed to show the inside. Pale edges are the cuts. Every robot is the real model at its real size.',2720,[
 (1640,[(1,['cut_left_180'],'24 Blacklines on the walls, heavy and spotter at the front','Twelve slim docks on each wall, all facing in. The walkway is 2.34 m clear between the two rows, and 1.28 m between the heavy and the spotter.')]),
 (1640,[(1,['cut_right_270'],'From the other side','Roof gun and its lift against the front wall, a mechanic in each wall pocket with a camera screen above it. The big gun of the heavy waits by the ramp in its two halves, one on each wall.')])])
sheet(D+'3_UNLOADING.png','Unloading','Rear ramp and both side doors at once. The roof gun and smoke tubes come up to cover it.',2720,[
 (1640,[(1,['exit_180'],'Squad going out','The ramp folds out in two leaves. Each side door is a piece of the wall that drops outward, with steps on its inside.')])])
sheet(D+'4_ROOF_GUN.png','Roof gun up','12.7 mm heavy machine gun on a ring that turns all the way round. One of the 24 Blacklines rides a lift up to it.',2720,[
 (1640,[(1,['gun_0'],'On the vehicle','Two roof lids swing up and fold flat to the sides and the ring rises through the gap. Stowed, everything sits below the roof.')]),
 (1312,[(1,['gunclose_0'],'Up close, from the front','Both hands on the grips, eye level with the sight. Two shield plates with a gap for the barrel.'),(1,['gunclose_180'],'Up close, from behind','The gun rises first, then the lift carries the gunner up. The belt box feeds from the left.')])])
sheet(D+'5_MECHANIC.png','Wall mechanic','A flat hover drone, 0.84 m tall and 12 cm thick. Two of them, one per wall. They never leave the trailer.',2740,[
 (1326,[(1,['far_180'],'Docked in the wall','It sits almost flush in its charging pocket beside the first dock.'),(1,['work_180'],'Working on a robot','One arm grips, the other welds the shoulder while the robot stays docked.')]),
 (1326,[(1,['push_180'],'Coming out of the wall','A folding arm pushes it 0.6 m out, clear of the first robot, before the fans open.'),(1,['gap_180'],'Passing the spotter, under the stowed gun','The fans tuck in front of and behind the slab to make it narrow.')])])
sheet(D+'6_ROOM_INSIDE.png','Room inside, and the mechanic\'s flight','One mechanic drawn at many points of its flight, orange in the drawings. All distances are measured on the model.',2720,[
 (1500,[(1,['route_180'],'From its wall pocket to both ends of the trailer','Out past the first robot, back along both rows to the last dock, and forward between the heavy and the spotter to the front wall.')]),
 (700,[(1,['plan_top'],'The same flight from above, roof removed','Both side doors open. It never comes closer than 11 cm to anything. In tight spots the fans tuck in front of and behind the slab.')]),
 (1060,[(1,['plan_end0'],'Past the docked robots','Plenty of room on both sides, even off centre.'),(1,['plan_end2'],'Under the stowed roof gun','Between the heavy and the spotter, fans tucked.')]),
 (1060,[(1,['plan_end3'],'Under the raised gun','The gunner stands on the lift above it.'),(1,['plan_end1'],'The heavy on its way out','It picks up its big gun at the ramp.')])])
sheet(D+'7_AMMO_POWER_REPAIR.png','Ammunition, fire protection, batteries, spare parts','The wall in front is removed, and the docks of the heavy and spotter are left out so the corners behind them show.',2740,[
 (1326,[(1,['ammo_180'],'Rifle magazines at every dock','Six full magazines on the wall beside each dock, 144 in all. One robot is left out to show them.'),(1,['store_270'],'Armoured ammunition locker, shutter open','Roof gun belts and the big magazines of the heavy. The outer wall behind it is weak on purpose, so a blast goes out.')]),
 (1326,[(1,['power_180'],'Battery bank and fire bottles','Six battery modules feed the docks. Four bottles, two each side, feed a pipe with a nozzle over every dock.'),(1,['fix_180'],'Spare parts under the right mechanic','Spare arm, joint motors, fans and tool heads. Above the mechanic, a screen shows the four outside cameras.')])])
sheet(D+'8_PARKED_ALONE.png','Parked without the truck','Generator door and battery lockers are drawn open here. Shut, they look like a fridge unit and plain toolboxes.',2740,[
 (1640,[(1,['park_0'],'On its landing legs','Batteries keep the docks charging in silence. The generator tops them up.')]),
 (1080,[(1,['park-g_0'],'Quiet generator in the false fridge unit','Engine, generator, silencer and control box behind the louvred door.'),(1,['park-l_0'],'Battery lockers under the floor','Two each side, two modules in each.')]),
 (1080,[(1,['closed-c_0'],'Hidden cameras','Lenses sit in the holes of the upper corner blocks. All four corners have them, so they see all the way round.'),(1,['fix-s_180'],'What they show inside','Ahead, behind, left and right, on a screen above each mechanic.')])])
