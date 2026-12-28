# python -I nightsheet.py : builds the Nightline sheets from out/night/*.png into out/designs/ (layout code comes from mastsheet.py)
src=open('mastsheet.py',encoding='utf8').read().split("sheet('out/designs/")[0].replace('out/mast','out/night')
exec(src)
sheet('out/designs/NIGHTLINE_OUTSIDE.png','Nightline, the Blackline RDT-12','8.8 m long, body 2.8 m wide. The same van shape as the RDT-12, in plain Blackline black. Red only on its sensors and lamps. No crew: it drives itself.',2720,[
 (980,[(1,['closed_0'],'Closed up, from the front','Sloped nose, long body and roof rack from the RDT-12. Plain black glass, grey stripes.'),(1,['closed_180'],'Closed up, from behind','Two-door look at the back, two small tail lights, ladder, smoke tubes at both rear corners.')]),
 (960,[(1,['exit_180'],'Squad going out','The whole rear is one ramp. The side doors slide back and a step comes out. The roof gun covers the exit.')]),
 (430,[(1,['closed_0.0','closed_45.0','closed_90.0','closed_135.0'],'Around the vehicle, 1 to 4','')]),
 (430,[(1,['closed_180.0','closed_225.0','closed_270.0','closed_315.0'],'Around the vehicle, 5 to 8','')]),
 (980,[(1,['size_0'],'Size, next to the Mastodon','Both vehicles in the same paint, with one Blackline in front. All at the same scale.')])])
sheet('out/designs/NIGHTLINE_BAY.png','Nightline troop bay','Roof and near wall removed to show the inside. Pale edges are the cuts. Every robot is the real model at its real size.',2560,[
 (980,[(1,['cut_left_180'],'Loaded: 8 Blacklines on the walls, heavy and spotter in their docks','Four seats on each wall, all facing in, with a 0.78 m walkway to the ramp. The spare big gun is on the front wall, in two halves.')]),
 (820,[(1.15,['cut_right_270'],'From the other side','Breaching charges hang by the ramp. The computers that drive the van are beside the spotter.'),(1,['cut_front_90'],'From the front','Front wall removed. Magazines beside the heavy, shells and spare drones beside the spotter.')]),
 (960,[(1,['cut_exit_180'],'Going out','They stand up into the walkway and go straight down the ramp. A fold-down rack by the ramp takes a crippled robot home.')])])
sheet('out/designs/NIGHTLINE_GUN.png','Nightline roof gun and side doors','One hidden gun and smoke. It is a quiet way in and out, not a fighting vehicle.',2560,[
 (1120,[(1,['gun_45'],'Gun up, from the front','It rises behind the windscreen and turns all the way round.'),(1.5,['gun_up_0'],'Roof gun up close','Same silenced gun as on the Mastodon doors. It stows sideways under the roof; two lids drop inward to let it up.')]),
 (720,[(1,['open_135'],'Doors and ramp open','The heavy kneels just inside the left door, the spotter inside the right one.')])])
