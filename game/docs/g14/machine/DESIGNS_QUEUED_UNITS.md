# G14 Machine units: design briefs for the queued units (ORCH, 2026-12-10)

Each section is the owner-approved design (chat 2026-12-10) plus ORCH's drawing direction. The shot list
(`shotlists.json`) has the required sets and minimum frames. Stand-in targets are generic. Weapon edges are sharp.

## rift
RIFT - a burrowing fissure-cutter, about 5 m long. It burrows along a line and splits the ground open into a
temporary fissure that blocks movement, to cut a heavy walker off from its support. It deals no damage. It is slow and
exposed when it surfaces. Look: a low wedge-shaped plough body on four wide digging legs, a tall sharp ripper keel
(a splitting blade) that drops from its belly into the ground, two seismic hammer pistons on its back that pump when
it works, cyan seismic emitters along the keel, orange sensor eyes. Not a scorpion, not a boring machine.
- idle; move (slow waddle); burrow (wedge nose digs in)
- cut (attack kind): keel blade drops and locks, hammers pump, sparks, a crack starts under it
- fissure_open (signature): the ground splits along the facing axis into a long jagged fissure (about 12 m), growing
  frame by frame, dust curtains, dark depth with a faint cyan glow; the Rift is at the near end
- fissure_close (signature): the edges grind back together, dust puff, a scar line remains
- surface (defense kind): slow, exposed re-surfacing, keel retracts
- death

## relay
RELAY - a mobile signal node, about 3 m long. Machine hacks and swarms need one nearby; it is the faction's weak point.
Look: a small four-legged carrier with a low hull and a telescoping lattice mast that carries three folding antenna
petals and a cyan signal core; stabiliser spades at the corners. It must look mobile, not like the existing Relay
Lattice building or Coordinator Node.
- idle (mast stowed, core blinks); move (trot, mast folded along the back)
- deploy (signature): spades drop, mast telescopes up, petals unfold, core lights
- pulse (attack kind): cyan rings expand from the core over the ground, petals flex
- pack (defense kind): petals fold, mast drops, it hunkers flat under its top plate
- death: mast topples, arcs, wreck

## jammer
JAMMER - an area hacker with weak HP, about 3.5 m long. A short area pulse stuns a small group of units and shuts off
turrets or production for a few seconds. Look: fragile and spindly: three or four thin stilt legs carrying a pod with
a ring of tuning-fork emitter tines (sharp tips) around a violet core, thin plates, exposed cabling. Not the existing
EW Node (a three-dish vehicle) or Jammer Obelisk (a building).
- idle; move (delicate stilt walk)
- charge (attack kind): tines spread, core glow builds, arcs between tines
- pulse (signature): a violet ring or dome bursts out over the ground, arcs crawl on the ground, a generic stand-in
  post with a status light goes dark and sparks (stunned)
- jam_building (attack kind): tines aim forward, a tight violet beam hits a generic turret-box stand-in whose lights
  go out and whose barrel droops
- hunker (defense kind): legs fold, pod drops to the ground, tines close into a cage
- death: collapses in a heap of thin legs, violet flicker dies

## skitters
SKITTERS - a pack of 6 cheap crawlers, each about 1.2 m long, drawn as one group (staggered poses and phases, pack
footprint about 5 m). They rebuild from wrecks near a Relay. An EMP wipes a whole pack. Each crawler: six needle legs,
a flat wedge body, two sharp mandible cutters, one orange eye. Small unit: detail in @2x, previews enlarged.
- idle (twitching, mandibles click); scuttle (fast, legs blur, pack order shifts)
- leap_bite (attack): they leap onto a generic steel post and bite, sparks
- rebuild (signature): scrap pieces on the ground pull together under a cyan shimmer and two crawlers re-form and
  stand up while the others wait
- scatter (defense kind): the pack bursts apart to a wide spread
- emp_death: cyan arcs jump between them, all drop, legs curl

## wasps
WASPS - a swarm of 5 cheap drones, each about 1.0 m long, drawn as one group flying about 2.5 m up with ground
shadows. They chip at and hunt support units. Each drone: a wasp-waisted body, two ducted rotors on short arms, a
long sharp forward stinger lance with an amber tip, one orange eye. Not the existing Drone Swarm, Micro Drone,
Stinger or Hornet. Small unit: detail in @2x, previews enlarged.
- hover (bobbing, formation breathes); fly (nose down, formation strings out)
- dive (attack): they tip over and dive at the ground in sequence
- sting (signature): the swarm converges on a generic antenna-mast stand-in and jabs it in turn, sparks, the mast's
  light flickers out
- evade (defense kind): they jink apart in different directions
- death: drones are hit one by one, fall with smoke trails, small ground bursts

## shrike
SHRIKE - a fast hit-and-run gunship, about 6 m long, very fragile. It hunts support units. Look: a narrow dagger
fuselage, forward-swept blade wings with sharp tips, two vectoring thruster pods, a chin rotary cannon, thin plates,
orange sensor slit. Flies about 4 m up with a ground shadow. Not the existing Harrier, Hornet, Raptor or Dreadwing.
- hover (thrusters down, slight drift); cruise (thrusters back, wings level, heat shimmer)
- strafe (signature): banks in, cannon tracers stitch a line of ground hits ahead of it, pulls up and away
- fire (attack): a cannon burst from the hover, barrel spin, muzzle flash, casings
- evade_roll (defense kind): a hard barrel roll throwing flares
- crash (death): hit, fire, spirals, hits the ground, wreck

## mantis
MANTIS - a hybrid, about 5 m long. It flies to reposition, then lands to fire as a long-range armour-piercer. It is
vulnerable while landing and lifting off. Look: a praying-mantis machine: a long thin body, two folding wing-rotor
blades on its back, four landing legs, two raptorial fore-limbs with sharp spiked edges that plant as a bipod, and a
long rail lance barrel along the spine that slides forward to fire. Triangular head, orange eyes.
- fly (rotors spun up, legs tucked, lance stowed); land (flare, legs reach, touchdown, rotors fold)
- idle_landed; deploy_snipe (defense kind): fore-limbs stab into the ground as a bipod, body lowers, lance extends
- fire (attack): rail charge glow runs down the lance, flash, hard recoil through the body, a tracer line, dust
- liftoff (signature): bipod pulls free, rotors unfold and spin, a hop, it climbs
- death

## pavise
PAVISE - a small quick escort, about 2.4 m long, with one tall narrow shield. It sticks to one fragile unit and blocks
shots aimed at it. Look: a light two-legged runner (digitigrade legs), a small hunched body, one heavy shield arm
carrying a tall narrow shield (about 3 m tall, taller than the unit, with a pointed base spike to plant it and a sharp
rim), a small balancing arm. Orange eye behind a vision slot in the shield. Not the existing Shield Drone. Small unit:
detail in @2x, previews enlarged.
- idle (shield at rest by its side); move (quick run, shield carried forward)
- raise (defense kind): it plants the shield spike and crouches behind it
- block (signature): tracer shots hit the shield and spark off, the shield flares at each hit, the unit rocks and holds
- shove (attack): a hard shield thrust into a generic stand-in post
- death

## mantlet
MANTLET - a slow, wide medium unit, about 5 m long, with a broad siege shield. It covers a group advancing behind it
like a moving wall, and bashes anything that gets close. Look: a heavy six-legged carrier, low and wide, carrying a
broad curved siege wall across its front (about 6 m wide, 3.5 m tall, layered plates, vision slits, a row of sharp
ram spikes along the bottom edge), with two folding wing panels, heavy rams behind the wall, ground spades.
- idle; move (slow plod, wall forward)
- wall_deploy (signature): spades drop, both wing panels swing out and lock so the wall is about 10 m wide
- block (defense kind): impacts spark across the wall, plates flex, it holds
- bash (attack): the rams fire the wall forward into a generic stand-in, then recover
- death: the wall falls forward, the carrier slumps
