# Blackline dropship, second design (owner brief 2026-12-22)
The first design (dropship.gd) was rejected: "looks like SHIT". Do not reuse its look.
Owner: "I WANT it to look like the anvil dropship BUT specifically made for the blackline units (dont forget the launch pods that sit under the belly/main bay of the dropship)".

## The Anvil (approved Human A art; read only)
C:\Users\logan\Downloads\NEW handoffs\anvil_dropship_handoff\anvil_dropship_handoff\game
- model code: tools/art/g13_anvil_dropship_model.gd (1874 lines, metres, x forward, y right, z up)
- sheets: docs/g13/anvil_dropship/*.png: facings, ops, states, scale, gear_turrets, gear_retract, roof_bay

## Decisions
- SAME SHIP, MACHINE VERSION. Anvil recognisable at a glance: long spine fuselage with a heavier forward body, four big round corner thruster housings with dark slatted intake grilles tucked close to the hull, V tail boom, aft ball turrets on the rear wings, forward missile pods on the thrusters, roof missile bay, clamshell gear, dense riveted panel detail over the whole hull.
- Machine changes: black armour (Blackline hull colours), red light strips and sensors, NO cockpit glass, no nose art, no human markings; a sensor head where the cockpit was. Thruster flame red-orange, not blue. Team colour only on small roof panels, as on the Anvil.
- BIGGER than the Anvil: 18 robots. 12 standing in racks in the main bay, 6 in the belly launch pods.
- BELLY: BOTH kinds of pod under the main bay. Three robot drop pods (two Blacklines in each) in the middle, missile launch pods either side of them. This belly is a signature feature: clearly visible from the side and front, never hidden by thrusters or gear.
- REAR MAIN BAY DOOR: big, opens under the tail. In flight the robots go out of it one at a time on jetpacks. NO ropes, no rope arms.
- Three ways out: (1) hover, rear door open, jetpack descent one by one; (2) pods launched at the ground; (3) lands and all storm out of the rear door. Landing gear must be tall enough to clear the belly pods.

## Drop pod, second version
Each pod holds TWO Blacklines, "figure out a dope fucking way to have them fold into eachother almost inside the pod". Keep pod.gd's approved-looking style (grid fins, braking jets, burnt nose, petals) but resize for two and for hanging under the ship.

## Jetpack
A deployment pack worn on the back only for the rear-door descent. They CANNOT fly: it only brakes the fall and is then dropped. Small, black, sharp, two or more nozzles, red-orange burn; must clear the rifle, the arms and the waist rail of charges (gear.gd).

## Owner change 2026-12-22: SIX underbelly drop pods (two rows of three), missile launchers outside them. Two robots per pod.

## Owner change 2026-12-22: pods HALF the size (about 2.2 m long, slimmest honest diameter); the two robots inside are folded up in fetal position and unfold on deploy.
