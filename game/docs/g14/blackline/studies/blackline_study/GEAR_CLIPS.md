# Gear clips brief (read after CLIP_GUIDE.md and WAVE2.md; this file wins where they differ)
The owner approved the back charges, the seeker and the assault transport on 2026-12-23 ("Approve all three"). Looks are final: change nothing in gear.gd, transport.gd, blackline_model.gd or any file you did not make.
Blackline belongs to Human A (older texts say Machine). Enemies: the soldier or the rival machine in victims.gd.

## Rules for every clip here
- Charges come off the back magnets the way gear.gd says (straight off for the first 6 cm, then swing), from a dock that is visibly full before and empty after. Hands really hold what they hold.
- Throws have weight: step, hip, shoulder, arm, follow-through; the thing flies a true ballistic arc at 9.81 m/s2, bounces, rolls and stops by friction. Robots brace, turn away or take cover before a blast, the way trained men do. No juggling, no magic.
- The rifle goes to one hand or its sling for the throw and comes back to the shoulder at once, head down behind the sight. Never a blind or unaimed shot.
- Blasts: short, hard, believable for a 12 cm charge: flash one or two frames, pressure dust ring, fragments, thin smoke. No film fireball. EMP: no blue lightning storm: a sharp ice-blue pulse, short arcs crawling on metal, lights and optics die, things go limp. Smoke must read as volume but stay thin enough per puff (stacked opacity under ~0.6 per area where you can); the renderer no longer draws lines round piled-up smoke and fire.
- Thermite: white-orange glare at the seat, sparks that fall and bounce, metal runs. Look away from it.
- Red tracers every few rounds only. No green lights, no new team colour.
- Loop only if it says loop. Length is a guide; the story decides. Canvas only as big as the action needs, but the target must be in the picture.

## The clips
`gren`
1. throw_frag, 3.5-4.5 s: from cover, hand back to dock, arm it (toothed ring turns, red), overarm throw over the wall, drops back down, blast beyond, up and aiming over the wall into the dust, two aimed shots.
2. roll_charge, 3-4 s: low against a doorway or gap, bowls a charge underarm along the floor so it curls round the corner; it clatters, spins down, goes off inside; robot enters the smoke rifle up.
3. kick_grenade_back, 2.5-3.5 s: aiming, an enemy grenade lands and rolls at its feet; one glance, a hard flat side-foot kick with real balance, grenade skips back, robot is already turned and low when it bursts, then aims again. No showing off.
4. throw_emp, 4-5 s: EMP charge lobbed at a rival machine that is firing at it; pulse; the rival locks, lights die, falls stiff; Blackline shields itself first (turns its back, optics shut for a beat), then walks two shots into it.
5. smoke_screen, 5-6 s: two smoke charges dropped/thrown left and right in one flowing move, white wall grows and drifts, robot sinks into it and is gone but for the red eye, then the muzzle and head come out of it a few metres along, aiming.
`seek`
6. thermite_stick, 5-6 s: sprint-in, slaps the thermite charge on an armoured hatch or gun breech (claws bite), breaks off fast, looks away, burn-through, metal runs, the thing sags or locks up.
7. plant_breach, 5-6 s: against a steel door: square charge on the hinge side, claws bite, amber X arms, back along the wall, helmet turned away, blast, door slams in, robot flows in rifle first.
8. seeker_throw_roll, 5-6 s: seeker off the back, thrown low like a bowl, lands on its edge, wobbles, steadies, drives off fast on its own weaving round an obstacle, leaving the picture or stopping at a corner to look.
9. seeker_spider_leap, 5-6 s: the disc rolls up behind a wall, unfolds into the six-legged spider, climbs up and over the wall, crouches, leaps on a soldier's back or a rival machine and goes off. Restrained: no gore.
10. seeker_latch, 5-6 s: spider skitters under or up a parked enemy vehicle or gun, clamps on the weak spot, legs pull tight, countdown lamp blinks faster and faster, blast, the thing is knocked out.
  In 8-10 the seeker is tiny (13 cm disc, 25 cm spider): choose the crop and K so that it reads; a normal 2.1 m robot in the same picture shows the scale at least once in each clip. zz_seeker.gd holds the whole seeker motion.
`team`
11. squad_wallbreach, 9-12 s: all six: stack along a building wall, one sticks two or three breach charges in a man-high frame, all turn away and brace, wall section blows in, dust, six flow through the hole in pairs, each to its own sector, short aimed fights inside. Actor engine of squad_patrol / squad_breach (study both, make it clearly different from squad_breach, which goes through a door).
12. ship_transport_storm, 12-16 s, cinematic: the six-wheeled assault transport comes in fast under fire, suspension working over a ditch or rubble, gun turret firing aimed bursts, brakes hard with the nose dipping, swings its tail to the enemy, ramp drops, six robots storm out in pairs over the ramp and fan out behind cover, gun covers over their heads, transport rolls clear. Named ship_ because it goes through the cinematic renderer (two layers, see SHIP_CLIPS.md, clips/ship_land_storm.gd): solid scenery and soldiers in props that can stand in front of a robot must ALSO be drawn in effects() when FX.layered. Views and K in info() as in the ship clips.
13. crushed, 3-4 s: one of the ways to die: a wrecked-leg Blackline in the path of an enemy heavy vehicle (build a plain enemy truck or tracked hull from veh_kit.gd in props; not our transport) fires aimed to the end, is hit and run over: real weight, the vehicle lifts as a wheel or track goes over it, the body is pressed, parts skid out, eye fades. Machine parts and oil only.

## When a clip is final
- Normal clips (all but 12): post `fact clip.ready {"clip":"name"}` AND run `echo name >> out/finish_squad.txt` in the study folder. If you change it later and it has been rendered (final/sprites/name.json exists), delete that json of your own clip and it renders again.
- ship_transport_storm: post `fact ship.clip.done {"clip":"ship_transport_storm"}` AND run `echo ship_transport_storm >> out/finish.txt`.
- That starts the final render, so only when it really is final. Never render final videos yourself.
- --check=1 must pass or you explain each line. Judge at K=3 (normal clips) as the player sees it, main view and one other direction, and look at 12+ consecutive frames of the fastest moment.

## Working rules
- The PC is short of memory and is rendering at the same time: ONE Godot at a time per agent, few frames per preview, never a loop of long dumps. Scratch only in out/<your id>/, deleted when you finish.
- Checkpoint on the board every 8 tool calls: `fact checkpoint {"next_action","done_so_far"}`. No git. Nothing in the game folder is edited. No questions to the owner, no skill or review offers.
- Other sessions' files (support.gd, breaker_gun.gd, heavy_rifle.gd, sup*.py, SUPPORT_GROUP.md) are not yours.
