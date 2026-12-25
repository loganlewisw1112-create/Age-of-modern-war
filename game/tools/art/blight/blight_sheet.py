"""Blight concept sheet (M2 redo): renders views, key poses, glow on/off, a size lineup against the game's own
soldier and tank sprites, and true-scale in-game facings through Godot's 3D renderer, then lays out the sheet.
    python3 blight_sheet.py <unit>
"""
import json
import math
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

CF = "/mnt/skills/examples/canvas-design/canvas-fonts/"
F_TITLE = CF + "BigShoulders-Bold.ttf"
F_LABEL = "/usr/share/fonts/opentype/inter/Inter-Bold.otf"
F_TEXT = "/usr/share/fonts/opentype/inter/Inter-Regular.otf"
F_MONO = CF + "GeistMono-Regular.ttf"
BG = (19, 21, 19)
TXT = (232, 228, 214)
DIM = (140, 146, 132)
ACC = (255, 150, 54)
PPM1 = 11.31   # px per metre on the screen plane at the game's 1x scale (9.8 px per metre of height)
MESH = "/tmp/bk/mesh/{}_{}.bin"

WEAK = [("FUNGUS", (214, 204, 180)), ("BONE", (222, 206, 160)), ("ROOT", (112, 96, 78)),
                    ("RAW FLESH", (178, 42, 38)), ("GILL", (204, 74, 64)), ("BLOOD", (110, 10, 12)),
                    ("YELLOW CHITIN", (190, 160, 92)), ("SPORE", (214, 188, 92)), ("SLIME", (206, 198, 156)),
                    ("GLOW", (255, 170, 60))]
MID = WEAK[:6] + [("BLACK CRUST", (34, 30, 32))] + WEAK[7:]
ELITE = [("BLACK CRUST", (34, 30, 32)), ("CRUST HI", (58, 52, 54)), ("MOLTEN", (255, 120, 28)),
         ("MOLTEN HOT", (255, 196, 92)), ("CHAMBER", (104, 30, 40)), ("GILL", (204, 74, 64)),
         ("SLURRY", (236, 170, 40)), ("BONE", (222, 206, 160)), ("GLOW", (255, 170, 60))]
UNITS = {
    "blightmother": {
        "name": "BLIGHTMOTHER", "line": "TITAN  /  ELITE TIER  /  FUNGAL COLOSSUS  /  BUILDING-SIZED",
        "k": 0.95, "kp": 0.62, "th": 5.0, "vw": 1000, "vh": 1000, "tq": 0.35, "am": 1.0, "dm": 1.0,
        "kl": 2, "lw": 1100, "lh": 900, "gw": 320, "gh": 280, "gth": 4.5,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]], "spc": {'shift': [-3.7574908513895156, -1.3715912298218054, 0.0], 'k': 1.3, 'th': 4.0, 'w': 1000, 'h': 900},
        "atk": {'shift': [-4.607542854717919, -4.875504983274844, 0.0], 'k': 3.0, 'th': 1.3, 'w': 980, 'h': 760},
        "extra": [{'pose': 'storm', 'label': 'SPORE STORM  /  A SQUAD TURNS', 'shift': [-5.824110819653749, -2.125966406223798, 0.0], 'k': 1.7, 'th': 3.0, 'w': 980, 'h': 760}, {'pose': 'birth', 'label': 'BIRTH  /  GNASHERS POUR OUT', 'shift': [-5.8405364584954995, -2.6642323241385784, 0.0], 'k': 1.9, 'th': 2.4, 'w': 980, 'h': 760, 'objs': [['gnasher:attack', [6.659175687202447, 3.9211451346477606, 0.0], 0.2], ['gnasher:attack', [6.611337273739242, 1.135878273789124, 0.0], -0.4], ['gnasher:idle', [3.8053292648527206, 4.156858090680442, 0.0], 0.8]]}],
        "special": "LIVING NEST",
        "spec": [
                 ("LOOK", "A walking mountain of fungus under a vast gilled cap, birthing sacs along her flanks, root-legs like trunks"),
                 ("MOVES", "Very slow; the ground rots behind her"),
                 ("ATTACK", "Crushes tanks and squads underfoot; a spore storm turns whole squads"),
                 ("DEFENCE", "Enormous health; the birthing sacs are weak spots"),
                 ("DEATH", "Collapses into a huge fungal mound that keeps sporing"),
                 ("SPECIAL", "Living Nest: births Gnashers and Blisters as she walks and spreads rot")],
        "palette": ELITE,
    },
    "behemoth": {
        "name": "BEHEMOTH", "line": "TITAN  /  ELITE TIER  /  BUG COLOSSUS  /  BUILDING-SIZED",
        "k": 0.85, "kp": 0.62, "th": 4.0, "vw": 1000, "vh": 1000, "tq": 0.35, "am": 1.0, "dm": 1.0,
        "kl": 2, "lw": 1100, "lh": 900, "gw": 320, "gh": 280, "gth": 4.5,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]], "spc": {'shift': [-8.9240407720501, -3.2575291708267877, 0.0], 'k': 2.0, 'th': 1.4, 'w': 1000, 'h': 760},
        "atk": {'shift': [-9.155137166317019, -2.9160698664333813, 0.0], 'k': 2.4, 'th': 2.6, 'w': 980, 'h': 760},
        "extra": [{'pose': 'trample', 'label': 'TRAMPLE  /  SQUAD AND TANK CRUSHED', 'shift': [-6.951358075070604, -2.53744377517034, 0.0], 'k': 1.8, 'th': 1.6, 'w': 980, 'h': 760}, {'pose': 'barrage', 'label': 'MORTAR BARRAGE', 'shift': [-6.575608989931652, -2.4002846521881596, 0.0], 'k': 1.2, 'th': 5.5, 'w': 980, 'h': 760}],
        "special": "QUAKE",
        "spec": [
                 ("LOOK", "A colossal armoured beetle with a hill-like shell, fungus forests in its cracks, living mortar-mouths on its back"),
                 ("MOVES", "Slow; every step shakes the ground"),
                 ("ATTACK", "Tusks lift and gore tanks; it tramples squads flat; mortar-mouths lob sacs"),
                 ("DEFENCE", "Massive armour; the underside and joints are weak"),
                 ("DEATH", "Crashes down; its shell becomes a permanent hill of cover"),
                 ("SPECIAL", "Quake: slams the ground; tunnels collapse and bunker floors cave in")],
        "palette": ELITE,
    },
    "maelstrom": {
        "name": "MAELSTROM", "line": "TITAN  /  ELITE TIER  /  LASHER COLOSSUS  /  BUILDING-SIZED",
        "k": 0.9, "kp": 0.62, "th": 5.5, "vw": 1000, "vh": 1000, "tq": 0.35, "am": 1.0, "dm": 1.0,
        "kl": 2, "lw": 1100, "lh": 900, "gw": 320, "gh": 280, "gth": 4.5,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]], "spc": {'shift': [-7.98466805920272, -2.9146313633713365, 0.0], 'k': 1.6, 'th': 1.6, 'w': 1000, 'h': 760},
        "atk": {'shift': [-7.045295346355342, -2.571733555915885, 0.0], 'k': 2.0, 'th': 3.4, 'w': 980, 'h': 800},
        "extra": [{'pose': 'lift', 'label': 'LIFT  /  A TANK RAISED TO BE SMASHED', 'shift': [-6.404160086203927, -2.869971008611849, 0.0], 'k': 1.5, 'th': 6.0, 'w': 980, 'h': 900}, {'pose': 'tear', 'label': 'TEAR  /  A BUILDING RIPPED OPEN', 'shift': [-8.9240407720501, -3.2575291708267877, 0.0], 'k': 1.8, 'th': 3.4, 'w': 980, 'h': 760}],
        "special": "FRENZY",
        "spec": [
                 ("LOOK", "A towering whirlwind of black tentacles around a house-sized core, molten veins flashing"),
                 ("MOVES", "Fast for its size; climbs over buildings and walls"),
                 ("ATTACK", "Sweeps up whole squads; lifts tanks and smashes them; tears buildings open"),
                 ("DEFENCE", "Hard to hit as it whirls; the core is the only real kill spot"),
                 ("DEATH", "Thrashes for a long time, then collapses into a dead heap"),
                 ("SPECIAL", "Frenzy: whirls across the battlefield in a line, wrecking everything")],
        "palette": ELITE,
    },
    "swarmer": {
        "name": "SWARMER", "line": "FLYER  /  WEAK TIER  /  ANTI-AIR SWARM  /  BEAR-SIZED",
        "k": 8.0, "kp": 4.4, "th": 2.4, "vw": 760, "vh": 760, "tq": 0.35, "am": 1.5,
        "gw": 160, "gh": 170, "gth": 2.6,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "LATCH",
        "spec": [
                 ("LOOK", "A long-bodied bug with four fast buzzing wings, cracked yellowed chitin, a hooked chewing mouth"),
                 ("MOVES", "Very fast and erratic, in clouds"),
                 ("ATTACK", "Chews into aircraft and drones; dives on infantry and strips them"),
                 ("DEFENCE", "Low each; strength is numbers"),
                 ("DEATH", "Spins out of the sky and pops spores on impact"),
                 ("SPECIAL", "Latch: several on one aircraft bring it down")],
        "palette": WEAK,
    },
    "snatcher": {
        "name": "SNATCHER", "line": "FLYER  /  MID TIER  /  INFANTRY GRABBER  /  HORSE-SIZED",
        "k": 5.5, "kp": 3.2, "th": 2.4, "vw": 880, "vh": 840, "tq": 0.35, "am": 1.3,
        "gw": 200, "gh": 200, "gth": 2.8,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "DROP",
        "spec": [
                 ("LOOK", "A lean predator bug with two pairs of long wings, hooked grasping forelegs, fungus along its wing veins"),
                 ("MOVES", "Fast, swooping low"),
                 ("ATTACK", "Dives, grabs a soldier and carries him off screaming"),
                 ("DEFENCE", "Medium; slower and exposed while carrying"),
                 ("DEATH", "Crashes, and the soldier it carried falls"),
                 ("SPECIAL", "Drop: lets go from height, or delivers him to a Nest")],
        "palette": MID,
    },
    "broodwing": {
        "name": "BROODWING", "line": "FLYER  /  ELITE TIER  /  AIR TRANSPORT  /  BIGGER THAN A TANK",
        "k": 2.4, "kp": 1.5, "th": 4.0, "vw": 1000, "vh": 920, "tq": 0.35, "am": 1.2,
        "kl": 2, "gw": 260, "gh": 240, "gth": 4.6,
        "atk": {"shift": [-2.8181181385421366, -1.028693422366354, 0.0], "k": 3.4, "th": 2.6, "w": 1000, "h": 820, "objs": [['cleaver:attack', [3.7246395737060154, 0.295059393992246, 0.0], 0.3], ['cleaver:idle', [1.398688495257126, 2.000917412897233, 1.6], -0.5]]},
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0], ["cleaver:idle", [1.4, -1.2, 2.2], 0.4], ["gnasher:attack", [0.4, 1.4, 0.0], -0.3], ["cleaver:idle", [2.8, 1.0, 0.0], 0.8]],
        "special": "AIR DROP",
        "spec": [
                 ("LOOK", "A huge armoured beetle, black wing cases and molten veins, a cradle of chitin ribs for passengers"),
                 ("MOVES", "Slow, heavy, loud flight"),
                 ("ATTACK", "Drops its passengers onto a squad; the landing kills"),
                 ("DEFENCE", "Heavy armour, but a big target for anti-air"),
                 ("DEATH", "Crashes hard; some passengers survive"),
                 ("SPECIAL", "Air Drop: drops War-bugs or Gnashers behind enemy lines")],
        "palette": ELITE,
    },
    "drifter": {
        "name": "DRIFTER", "line": "FLYER  /  WEAK TIER  /  FLOATING SPORE BOMB  /  HORSE-SIZED BLADDER",
        "k": 5.0, "kp": 3.2, "th": 2.6, "vw": 720, "vh": 840, "tq": 0.35, "am": 1.2,
        "gw": 180, "gh": 200, "gth": 3.0,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "WIND DRIFT",
        "spec": [
                 ("LOOK", "A see-through floating bladder with spores swirling inside, trailing thin tendrils"),
                 ("MOVES", "Drifts with the wind and barely steers"),
                 ("ATTACK", "Bursts over soldiers and rains infecting spores"),
                 ("DEFENCE", "Very low"),
                 ("DEATH", "Bursts into spore rain wherever it is"),
                 ("SPECIAL", "Wind Drift: cheap, uncontrolled, released in clusters")],
        "palette": WEAK,
    },
    "dangler": {
        "name": "DANGLER", "line": "FLYER  /  ELITE TIER  /  FLOATING SPOTTER  /  BIGGER THAN A TANK",
        "k": 1.9, "kp": 1.2, "th": 4.4, "vw": 780, "vh": 1000, "tq": 0.35, "am": 1.25,
        "kl": 2, "gw": 240, "gh": 260, "gth": 5.0,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "OVERWATCH", "spc": {"shift": [-0.7336340283741081, -0.9065214351638786, 0.0], "k": 2.6, "th": 4.0, "w": 1000, "h": 900}, "atk": {"shift": [1.690870883125282, 0.6172160534198124, 0.0], "k": 5.5, "th": 2.6, "w": 760, "h": 760},
        "extra": [{'pose': 'drop', 'label': 'DROP  /  CRUSHES A SQUAD', 'shift': [-0.28181181385421367, -0.1028693422366354, 0.0], 'k': 3.2, 'th': 1.4, 'w': 980, 'h': 760}, {'pose': 'squeeze', 'label': 'SQUEEZE  /  TILL THEY BURST', 'shift': [-2.46023319530698, -0.2593311101846558, 0.0], 'k': 4.0, 'th': 1.2, 'w': 900, 'h': 760}, {'pose': 'slap', 'label': 'SLAP  /  BODIES FLUNG', 'shift': [-3.9303782581792865, 0.2685642337161813, 0.0], 'k': 3.8, 'th': 1.6, 'w': 900, 'h': 760}],
        "spec": [
                 ("LOOK", "A huge floating squid-like monstrosity: crusted mantle, arrowhead fins, huge eyes, hooked arms, a beak"),
                 ("MOVES", "A very slow drift that it can steer"),
                 ("ATTACK", "Drops onto squads to crush them; squeezes, slaps and feeds soldiers to its beak"),
                 ("DEFENCE", "Tough skin, but slow and huge"),
                 ("DEATH", "Crashes and sprawls, arms splayed over the dead"),
                 ("SPECIAL", "Overwatch: arms spread, eyes scan a huge area; arms catch low drones")],
        "palette": ELITE,
    },
    "lasher": {
        "name": "LASHER", "line": "LASHER  /  ELITE TIER  /  PACK KILLER  /  BEAR-SIZED",
        "k": 10.0, "kp": 6.0, "th": 0.9, "vw": 760, "vh": 660, "tq": 0.35, "am": 1.4,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "POUNCE",
        "spec": [
                 ("LOOK", "A hard black core wrapped in dozens of writhing tentacle-limbs; no clear front"),
                 ("MOVES", "Very fast, whirling in bursts; changes direction instantly"),
                 ("ATTACK", "Pounces and shreds a soldier in a blur of limbs"),
                 ("DEFENCE", "Hard core, limbs that absorb hits, and speed"),
                 ("DEATH", "Limbs lash wildly, then go limp around a cracked core"),
                 ("SPECIAL", "Pounce: leaps onto a target from medium range")],
        "palette": ELITE,
    },
    "alpha": {
        "name": "LASHER ALPHA", "line": "LASHER  /  ELITE TIER  /  PACK LEADER  /  CAR-SIZED",
        "k": 5.0, "kp": 3.0, "th": 1.6, "vw": 900, "vh": 820, "tq": 0.35, "am": 1.4,
        "special_objs": [["idle", [0.0, 0.0, 0.0], 0.0], ["lasher:idle", [2.0, -2.2, 0.0], 0.5], ["lasher:idle", [1.8, 2.4, 0.0], -0.6]],
        "special": "PACK HUNT",
        "spec": [
                 ("LOOK", "A bigger Lasher, longer tentacles ending in bone hooks, its core studded with glowing pits"),
                 ("MOVES", "Fast, but steadier than a Lasher"),
                 ("ATTACK", "Hooked tentacles that impale soldiers and lift them off the ground"),
                 ("DEFENCE", "A heavier core"),
                 ("DEATH", "Its tentacles thrash for a few seconds, hitting anything nearby"),
                 ("SPECIAL", "Pack Hunt: nearby Lashers split up to flank and surround targets")],
        "palette": ELITE,
    },
    "thresher": {
        "name": "THRESHER", "line": "LASHER  /  ELITE TIER  /  INFANTRY SHREDDER  /  HORSE-SIZED",
        "k": 7.0, "kp": 4.2, "th": 1.0, "vw": 880, "vh": 700, "tq": 0.35, "am": 1.5,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "SPIN",
        "spec": [
                 ("LOOK", "Tentacles grown into long, blade-edged ribbons around the core"),
                 ("MOVES", "Fast, spinning as it moves"),
                 ("ATTACK", "Spins like a blender through packed infantry, cutting them apart"),
                 ("DEFENCE", "Hard to hit mid-spin; exposed when it stops"),
                 ("DEATH", "Its ribbons tangle and it crashes"),
                 ("SPECIAL", "Spin: an area attack through whole squads, then it must stop")],
        "palette": ELITE,
    },
    "vaulter": {
        "name": "VAULTER", "line": "LASHER  /  ELITE TIER  /  BACKLINE HUNTER  /  BEAR-SIZED",
        "k": 9.0, "kp": 4.6, "th": 1.2, "vw": 720, "vh": 700, "tq": 0.35, "am": 1.4,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "VAULT",
        "spec": [
                 ("LOOK", "Lean, with two thick hind tentacles coiled like springs"),
                 ("MOVES", "Huge leaps over walls, trenches and rivers"),
                 ("ATTACK", "Lands on backline targets: artillery crews, officers and medics"),
                 ("DEFENCE", "Light; exposed after it lands"),
                 ("DEATH", "Tumbles and twitches"),
                 ("SPECIAL", "Vault: hunts medics first, because killing medics stops the cure")],
        "palette": ELITE,
    },
    "hatchripper": {
        "name": "HATCHRIPPER", "line": "LASHER  /  ELITE TIER  /  ANTI-VEHICLE  /  HORSE-SIZED",
        "k": 8.5, "kp": 4.2, "th": 1.0, "vw": 780, "vh": 660, "tq": 0.35, "am": 1.6,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "CREW KILL",
        "spec": [
                 ("LOOK", "Tentacles ending in thin, drill-like probing tips"),
                 ("MOVES", "Fast; climbs onto vehicles"),
                 ("ATTACK", "Forces tentacles through hatches, slits and vents and drags the crew out"),
                 ("DEFENCE", "Medium; exposed while clinging"),
                 ("DEATH", "Falls off and twitches"),
                 ("SPECIAL", "Crew Kill: the vehicle is left intact but empty, crew dead beside it")],
        "palette": ELITE,
    },
    "hush": {
        "name": "HUSH", "line": "LASHER  /  ELITE TIER  /  AMBUSHER  /  BEAR-SIZED",
        "k": 10.0, "kp": 6.0, "th": 0.9, "vw": 760, "vh": 660, "tq": 0.35, "am": 1.4,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "PLAY DEAD",
        "spec": [
                 ("LOOK", "When still, a tight, dead-looking black husk with its control glow dark"),
                 ("MOVES", "Fast when active, motionless when hidden"),
                 ("ATTACK", "Explodes out of the husk and skewers anything that passes close"),
                 ("DEFENCE", "Hidden while still"),
                 ("DEATH", "The husk cracks open, empty"),
                 ("SPECIAL", "Play Dead: enemies cannot tell it from a dead or cut-off Blight unit")],
        "palette": ELITE,
    },
    "stinghound": {
        "name": "STINGHOUND", "line": "WAR-BUG  /  WEAK TIER  /  PACK HUNTER  /  BEAR-SIZED",
        "k": 10.0, "kp": 6.0, "th": 0.8, "vw": 760, "vh": 600, "tq": 0.35, "am": 1.4,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0], ["idle", [0.4, -1.6, 0.0], 0.9], ["idle", [-0.6, 1.5, 0.0], -0.7]],
        "special": "PACK STING",
        "spec": [
                 ("LOOK", "A lean, wasp-waisted hunting bug with a barbed stinger and flared stub wings"),
                 ("MOVES", "Very fast, in packs of 4"),
                 ("ATTACK", "Stings that inject spores; victims stagger and begin to turn"),
                 ("DEFENCE", "Low"),
                 ("DEATH", "Curls around its stinger"),
                 ("SPECIAL", "Pack Sting: the pack piles onto one target")],
        "palette": WEAK,
    },
    "retcher": {
        "name": "RETCHER", "line": "WAR-BUG  /  WEAK TIER  /  RANGED SWARM  /  BEAR-SIZED",
        "k": 10.0, "kp": 5.0, "th": 0.6, "vw": 700, "vh": 560, "tq": 0.35, "am": 1.9,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "SPEW",
        "spec": [
                 ("LOOK", "A squat, bloated bug with a split toothy jaw and an acid crop bulging in its throat"),
                 ("MOVES", "Medium speed"),
                 ("ATTACK", "Vomits acid in an arc that strips the skin off infantry"),
                 ("DEFENCE", "Low"),
                 ("DEATH", "Its crop ruptures in an acid splash"),
                 ("SPECIAL", "Spew: a wide cone of acid")],
        "palette": WEAK,
    },
    "rupture": {
        "name": "RUPTURE", "line": "WAR-BUG  /  WEAK TIER  /  SUICIDE BUG  /  BEAR-SIZED",
        "k": 10.0, "kp": 4.6, "th": 0.6, "vw": 700, "vh": 560, "tq": 0.35, "am": 1.6,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "CHAIN BURST",
        "spec": [
                 ("LOOK", "A skittering bug swollen with pressurised acid and bone shrapnel, shell cracked and glowing"),
                 ("MOVES", "Fast"),
                 ("ATTACK", "Sprints into a squad and bursts, shredding everyone around it"),
                 ("DEFENCE", "Very low"),
                 ("DEATH", "Bursts anyway"),
                 ("SPECIAL", "Chain Burst: a nearby Rupture bursts with it")],
        "palette": WEAK,
    },
    "flenser": {
        "name": "FLENSER", "line": "WAR-BUG  /  MID TIER  /  MANTIS KILLER  /  HORSE-SIZED",
        "k": 7.5, "kp": 4.6, "th": 1.3, "vw": 700, "vh": 820, "tq": 0.35, "am": 1.4,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "AMBUSH STANCE",
        "spec": [
                 ("LOOK", "A tall mantis with serrated raptorial arms and a human ribcage fused into its thorax"),
                 ("MOVES", "Stalks slowly, then strikes too fast to see"),
                 ("ATTACK", "Grabs a soldier and flays him with its hooked arms"),
                 ("DEFENCE", "Medium"),
                 ("DEATH", "Folds up like a dead mantis"),
                 ("SPECIAL", "Ambush Stance: goes still and is hard to spot")],
        "palette": MID,
    },
    "stinger": {
        "name": "STINGER", "line": "WAR-BUG  /  MID TIER  /  SCORPION INFECTOR  /  CAR-SIZED",
        "k": 6.0, "kp": 3.8, "th": 1.2, "vw": 860, "vh": 760, "tq": 0.35, "am": 1.4,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "FAST TURN",
        "spec": [
                 ("LOOK", "An armoured scorpion-bug with crushing pincers and a tail bulb full of spores"),
                 ("MOVES", "Medium speed"),
                 ("ATTACK", "Pins a soldier in its pincers and stings him"),
                 ("DEFENCE", "Heavy front"),
                 ("DEATH", "Its tail bulb bursts in spores"),
                 ("SPECIAL", "Fast Turn: its sting makes victims turn within seconds")],
        "palette": MID,
    },
    "mourner": {
        "name": "MOURNER", "line": "WAR-BUG  /  MID TIER  /  TERROR MELEE  /  HORSE-SIZED",
        "k": 7.5, "kp": 4.4, "th": 1.0, "vw": 820, "vh": 680, "tq": 0.35, "am": 1.4,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "DIRGE",
        "spec": [
                 ("LOOK", "A carapace crusted with fused human faces, mouths open, walking on legs that end in human hands"),
                 ("MOVES", "Slow, creeping"),
                 ("ATTACK", "Claws, and a moaning aura that breaks morale"),
                 ("DEFENCE", "Medium"),
                 ("DEATH", "The faces go silent one by one"),
                 ("SPECIAL", "Dirge: the aura spreads wider; mouths glow")],
        "palette": MID,
    },
    "pitlurker": {
        "name": "PITLURKER", "line": "WAR-BUG  /  MID TIER  /  AMBUSHER  /  CAR-SIZED",
        "k": 6.0, "kp": 4.0, "th": 0.8, "vw": 860, "vh": 640, "tq": 0.35, "am": 1.2,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "DIG IN",
        "spec": [
                 ("LOOK", "A trapdoor-spider bug that waits under a lid of earth, long hooked legs, fangs"),
                 ("MOVES", "Stays hidden, then lunges"),
                 ("ATTACK", "Bursts from the pit and drags a soldier under"),
                 ("DEFENCE", "Hidden until it strikes"),
                 ("DEATH", "Curls up"),
                 ("SPECIAL", "Dig In: makes a new pit; only leg tips show under the lid")],
        "palette": MID,
    },
    "sunderer": {
        "name": "SUNDERER", "line": "WAR-BUG  /  ELITE TIER  /  ANTI-VEHICLE  /  CAR-SIZED",
        "k": 4.8, "kp": 3.0, "th": 1.1, "vw": 900, "vh": 700, "tq": 0.35, "am": 1.5,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "SHEAR",
        "spec": [
                 ("LOOK", "A stag beetle with huge serrated saw mandibles, black chitin and molten veins"),
                 ("MOVES", "Slow and heavy"),
                 ("ATTACK", "Clamps a vehicle and saws it in half, crew included"),
                 ("DEFENCE", "Very heavy front armour"),
                 ("DEATH", "Its mandibles lock shut"),
                 ("SPECIAL", "Shear: cuts through a wall or gate")],
        "palette": ELITE,
    },
    "weaver": {
        "name": "WEAVER", "line": "WAR-BUG  /  ELITE TIER  /  WEB LAYER  /  BIGGER THAN A TANK",
        "k": 2.4, "kp": 1.6, "th": 2.6, "vw": 980, "vh": 760, "tq": 0.35, "am": 1.4,
        "kl": 2, "gw": 240, "gh": 180, "gth": 2.0,
        "atk": {"shift": [-4.781868764569735, -2.0648804126225606, 0.0], "k": 5.0, "th": 1.0, "w": 1000, "h": 760},
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "WEB FIELD",
        "spec": [
                 ("LOOK", "A giant spider-bug, black and molten, spinning sticky fungal webs"),
                 ("MOVES", "Slow; climbs buildings"),
                 ("ATTACK", "Webs whole squads and cocoons them for the Nests"),
                 ("DEFENCE", "Tough"),
                 ("DEATH", "Collapses in its own web"),
                 ("SPECIAL", "Web Field: webs an area, trapping infantry and light vehicles")],
        "palette": ELITE,
    },
    "cleaver": {
        "name": "CLEAVER", "line": "WAR-BUG  /  WEAK TIER  /  MAIN BATTLE LINE  /  HORSE-SIZED",
        "k": 9.0, "kp": 5.2, "th": 1.0, "vw": 820, "vh": 700, "tq": 0.35, "am": 1.4,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0], ["idle", [-1.7, -2.3, 0.0], 0.35], ["idle", [-2.9, 1.9, 0.0], -0.35]],
        "special": "ENDLESS",
        "spec": [
                 ("LOOK", "A six-legged bug with two huge scythe forelimbs; white fungus splits its chitin"),
                 ("MOVES", "A fast skittering run that climbs walls and rubble"),
                 ("ATTACK", "Scythe forelimbs that cut soldiers in half and pry open light vehicles"),
                 ("DEFENCE", "Medium; its legs can be shot off and it keeps coming on the rest"),
                 ("DEATH", "Its legs curl and fungus erupts from the cracked shell"),
                 ("SPECIAL", "Endless: the cheapest War-bug and the bulk of Surge waves")],
        "palette": WEAK,
    },
    "quiller": {
        "name": "QUILLER", "line": "WAR-BUG  /  WEAK TIER  /  RANGED ANTI-INFANTRY  /  BEAR-SIZED",
        "k": 10.0, "kp": 5.6, "th": 0.7, "vw": 760, "vh": 640, "tq": 0.35, "am": 2.0,
        "special": "PIN DOWN", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [
                 ("LOOK", "A squat bug with a fan of hollow spines on its back, fungus packed between them"),
                 ("MOVES", "Medium speed; plants its legs to fire"),
                 ("ATTACK", "Volleys of barbed spines that pin soldiers to the ground and carry spores"),
                 ("DEFENCE", "Low to medium"),
                 ("DEATH", "Fires one last wild volley"),
                 ("SPECIAL", "Pin Down: its volleys suppress infantry in cover")],
        "palette": WEAK,
    },
    "gorer": {
        "name": "GORER", "line": "WAR-BUG  /  MID TIER  /  CHARGER  /  CAR-SIZED",
        "k": 5.5, "kp": 3.3, "th": 1.5, "vw": 900, "vh": 800, "tq": 0.35, "am": 1.35,
        "special": "CHARGE", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [
                 ("LOOK", "A rhino-beetle with a forward-curving horn of fused chitin, fungus plates over its back"),
                 ("MOVES", "Slow to start, then a fast straight-line charge"),
                 ("ATTACK", "A charge that scatters infantry, flips light vehicles and gores whatever it hits"),
                 ("DEFENCE", "Thick front, exposed belly"),
                 ("DEATH", "Skids to a stop and splits open"),
                 ("SPECIAL", "Charge: flips a light vehicle")],
        "palette": MID,
    },
    "lobber": {
        "name": "LOBBER", "line": "WAR-BUG  /  MID TIER  /  ARTILLERY  /  CAR-SIZED",
        "k": 5.0, "kp": 2.6, "th": 1.8, "vw": 820, "vh": 860, "tq": 0.35, "am": 1.9,
        "special": "BARRAGE", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [
                 ("LOOK", "A swollen abdomen raised like a mortar tube, braced on four thick legs; sacs ripening"),
                 ("MOVES", "Slow; braces to fire"),
                 ("ATTACK", "Lobs acid-and-spore sacs in high arcs; the splash burns and infects"),
                 ("DEFENCE", "Weak up close; needs escorts"),
                 ("DEATH", "Its abdomen bursts and sprays acid around it"),
                 ("SPECIAL", "Barrage: a fast salvo, then it regrows its sacs")],
        "palette": MID,
    },
    "flakmaw": {
        "name": "FLAKMAW", "line": "WAR-BUG  /  MID TIER  /  ANTI-AIR  /  HORSE-SIZED",
        "k": 7.5, "kp": 3.2, "th": 1.6, "vw": 760, "vh": 760, "tq": 0.35, "am": 1.7,
        "special": "FLAK SCREEN", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [
                 ("LOOK", "A wide throat on its back pointing at the sky like a gun mouth, ringed by fungal gills"),
                 ("MOVES", "Medium speed"),
                 ("ATTACK", "Spits bursts of hardened spore-shrapnel that shred aircraft and drones"),
                 ("DEFENCE", "Medium; useless against ground units"),
                 ("DEATH", "Its throat collapses"),
                 ("SPECIAL", "Flak Screen: fills an area of sky with shrapnel")],
        "palette": MID,
    },
    "delver": {
        "name": "DELVER", "line": "WAR-BUG  /  MID TIER  /  TUNNELER  /  CAR-SIZED",
        "k": 5.5, "kp": 3.4, "th": 0.9, "vw": 900, "vh": 720, "tq": 0.35, "am": 1.35,
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0], ["cleaver:idle", [3.6, -1.6, 0.0], 0.6], ["cleaver:idle", [3.4, 1.9, 0.0], -0.5]],
        "special": "TUNNEL RAID",
        "spec": [
                 ("LOOK", "An armoured digging bug with shovel forelimbs and a ringed, plated body"),
                 ("MOVES", "Digs fast underground, slow on the surface"),
                 ("ATTACK", "Bursts up through bunker floors, claws and throws soldiers"),
                 ("DEFENCE", "Heavy front plate"),
                 ("DEATH", "Dies in its tunnel and collapses it"),
                 ("SPECIAL", "Tunnel Raid: carries a squad underground and bursts up behind the lines")],
        "palette": MID,
    },
    "crusher": {
        "name": "CRUSHER", "line": "WAR-BUG  /  ELITE TIER  /  HEAVY ASSAULT  /  BIGGER THAN A TANK",
        "k": 3.2, "kp": 2.0, "th": 1.6, "vw": 900, "vh": 720, "tq": 0.35, "am": 1.5,
        "kl": 2, "gw": 220, "gh": 160, "gth": 1.0,
        "atk": {"shift": [-4.2018194980195585, -1.3208758102345102, 0.0], "k": 6.0, "th": 1.0, "w": 1000, "h": 760},
        "special": "BREACH", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [
                 ("LOOK", "A massive, low black beetle, molten veins between its plates, a battering-ram head"),
                 ("MOVES", "Slow and unstoppable; walks through walls"),
                 ("ATTACK", "Rams buildings, walls and tanks and crushes vehicles under its forelegs"),
                 ("DEFENCE", "Very heavy front armour; weak glowing vents along its sides"),
                 ("DEATH", "Collapses; its shell stays on the field as cover"),
                 ("SPECIAL", "Breach: smashes through walls, gates and bunker doors")],
        "palette": ELITE,
    },
    "sower": {
        "name": "SOWER", "line": "WAR-BUG  /  ELITE TIER  /  STRATEGIC LAUNCHER  /  BIGGER THAN A TANK",
        "k": 2.6, "kp": 1.6, "th": 1.4, "vw": 1000, "vh": 660, "tq": 0.35, "am": 1.6,
        "kl": 2, "gw": 240, "gh": 160, "gth": 1.0,
        "spc": {"shift": [-8.317195292644229, -3.4618293522380137, 0.0], "k": 6.5, "th": 0.7, "w": 1000, "h": 720},
        "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "special": "SEED POD",
        "spec": [
                 ("LOOK", "A giant centipede-bug, black and molten, a row of pod-launching vents along its spine"),
                 ("MOVES", "Very slow; roots its many legs down to fire"),
                 ("ATTACK", "Fires pods from its vents"),
                 ("DEFENCE", "Heavy, but a high-value target"),
                 ("DEATH", "Its spine splits and unripe pods spill out"),
                 ("SPECIAL", "Seed Pod: a pod lands among the enemy and cracks into a new Nest")],
        "palette": ELITE,
    },
    "brooder": {
        "name": "BROODER", "line": "WAR-BUG  /  MID TIER  /  EGG-LAYER  /  CAR-SIZED",
        "k": 6.0, "kp": 3.6, "th": 0.8, "vw": 900, "vh": 640, "tq": 0.35, "am": 1.3,
        "special": "LAY PODS", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [
                 ("LOOK", "A long bug dragging a swollen, segmented egg sac; pods ripening; an egg-laying tail spike"),
                 ("MOVES", "Slow, dragging its abdomen"),
                 ("ATTACK", "Mandibles; avoids fights, but takes heads when it has to"),
                 ("DEFENCE", "Medium front; the egg sac is a big soft weak spot"),
                 ("DEATH", "Its abdomen splits and unripe pods spill out"),
                 ("SPECIAL", "Lay Pods: plants pods that hatch units; corpses make good nurseries")],
        "palette": MID,
    },
    "broodcap": {
        "name": "BROODCAP", "line": "FUNGAL HORROR  /  ELITE TIER  /  CARRIER  /  BIGGER THAN A TANK",
        "k": 3.2, "kp": 2.1, "th": 3.6, "vw": 980, "vh": 1000, "tq": 0.35, "am": 1.1, "dm": 1.2, "kl": 2,
        "gw": 220, "gh": 200, "gth": 3.0,
        "atk": {"shift": [-4.586500654110407, -1.141933338616932, 0.0], "k": 10.0, "th": 0.9, "w": 1000, "h": 760},
        "special": "DROP BROOD", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0], ["gnasher:attack", [3.4, 2.6, 2.4], 0.6, 0.55],
                                                  ["gnasher:attack", [4.4, -0.6, 0.0], -0.2, 0.55], ["gnasher:idle", [4.9, 2.4, 0.0], 0.3, 0.55],
                                                  ["gnasher:attack", [3.2, 4.4, 0.0], 0.9, 0.55]],
        "death_objs": [["death", [0.0, 0.0, 0.0], 0.0], ["gnasher:death", [2.4, -2.2, 0.0], 0.5, 0.5],
                       ["gnasher:idle", [-0.6, 2.8, 0.0], 1.4, 0.5], ["gnasher:death", [4.4, 1.6, 0.0], -0.6, 0.5]],
        "spec": [("LOOK", "A giant walking mushroom cap on a forest of root-legs; gills heavy with Gnasher sacs"),
                 ("MOVES", "Slow and steady"),
                 ("ATTACK", "Tramples"),
                 ("DEFENCE", "Very tough"),
                 ("DEATH", "The cap collapses and the sacs burst, releasing half-grown Gnashers"),
                 ("SPECIAL", "Drop Brood: on command, releases a pack of Gnashers behind enemy lines")],
        "palette": ELITE,
    },
    "gnawroot": {
        "name": "GNAWROOT", "line": "FUNGAL HORROR  /  ELITE TIER  /  SIEGE  /  CAR-SIZED TRUNK",
        "k": 6.2, "kp": 3.6, "th": 1.4, "vw": 900, "vh": 800, "tq": 0.35, "am": 1.5, "dm": 1.1,
        "special": "UNDERMINE", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [("LOOK", "A black-crusted fungal trunk split by molten fissures; roots as thick as arms"),
                 ("MOVES", "Slow; roots itself and stays"),
                 ("ATTACK", "Sends roots under buildings, walls and bunker floors, cracking and rotting them"),
                 ("DEFENCE", "Tough, but cannot move while rooted"),
                 ("DEATH", "The roots wither, leaving cracked ground"),
                 ("SPECIAL", "Undermine: the building it is eating collapses")],
        "palette": ELITE,
    },
    "howler": {
        "name": "HOWLER", "line": "FUNGAL HORROR  /  MID TIER  /  TERROR AND DETECTION  /  HORSE-SIZED",
        "k": 8.5, "kp": 5.0, "th": 1.5, "vw": 760, "vh": 820, "tq": 0.35, "am": 1.25, "dm": 1.2,
        "special": "LISTEN", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [("LOOK", "Tall hollow fungal pipes like organ pipes, toothed mouths, glow pulsing deep inside"),
                 ("MOVES", "A slow creep on a skirt of root-tendrils"),
                 ("ATTACK", "A shriek that panics infantry, breaks morale and ruins aim; no direct damage"),
                 ("DEFENCE", "Weak; stays back"),
                 ("DEATH", "The pipes crack and wheeze out"),
                 ("SPECIAL", "Listen: pipes bend to the ground, spot hidden and cloaked units, share them")],
        "palette": MID,
    },
    "mawroot": {
        "name": "MAW ROOT", "line": "FUNGAL HORROR  /  MID TIER  /  AMBUSHER  /  CAR-SIZED MOUTH",
        "k": 7.5, "kp": 4.6, "th": 0.9, "vw": 900, "vh": 760, "tq": 0.35, "am": 1.5, "dm": 1.0, "view_pose": "attack",
        "special": "BURROW", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [("LOOK", "A hidden mound of fungal folds that erupts into a ring of tooth petals around a throat"),
                 ("MOVES", "Stays put once planted; can slowly uproot and tunnel to a new spot"),
                 ("ATTACK", "Erupts under soldiers or animals and drags them below"),
                 ("DEFENCE", "Invisible until it strikes"),
                 ("DEATH", "Collapses into a pit"),
                 ("SPECIAL", "Burrow: sinks and relocates underground")],
        "palette": MID,
    },
    "blister": {
        "name": "BLISTER", "line": "FUNGAL HORROR  /  WEAK TIER  /  SPORE BOMB  /  HORSE-SIZED",
        "k": 10.5, "kp": 6.0, "th": 0.9, "vw": 820, "vh": 640, "tq": 0.35, "am": 1.35, "dm": 1.6,
        "special": "DETONATE", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [("LOOK", "A walking see-through sac, spores swirling inside like yellow smoke, on stubby root-legs"),
                 ("MOVES", "A slow waddle"),
                 ("ATTACK", "None; leaks a thin infecting spore haze from a puckered vent"),
                 ("DEFENCE", "Any hit punctures it, which is the point"),
                 ("DEATH", "Bursts into a big spore cloud that the wind carries"),
                 ("SPECIAL", "Detonate: the player bursts it on command")],
        "palette": WEAK,
    },
    "dragger": {
        "name": "DRAGGER", "line": "FUNGAL HORROR  /  WEAK TIER  /  WORKER  /  BEAR-SIZED",
        "k": 10.0, "kp": 6.0, "th": 0.5, "vw": 860, "vh": 620, "tq": 0.35, "am": 1.3, "dm": 1.3,
        "special": "HAUL", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [("LOOK", "A flowing slime-mould mass with dozens of thick root-tendrils and no fixed shape"),
                 ("MOVES", "A fast ooze that squeezes through gaps"),
                 ("ATTACK", "A weak tendril lash; avoids fights"),
                 ("DEFENCE", "Low"),
                 ("DEATH", "Spreads out into a dead stain"),
                 ("SPECIAL", "Haul: builds Nests and drags bodies, carcasses, logs and the wounded back to them")],
        "palette": WEAK,
    },
    "strangler": {
        "name": "STRANGLER", "line": "FUNGAL HORROR  /  WEAK TIER  /  SNARE  /  HORSE-SIZED",
        "k": 9.0, "kp": 5.2, "th": 1.3, "vw": 760, "vh": 760, "tq": 0.35, "am": 1.9, "dm": 1.3,
        "special": "REEL", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [("LOOK", "A fungal stalk-body on root legs, crowned with pale, sticky coiled cords"),
                 ("MOVES", "A medium-speed root-walk"),
                 ("ATTACK", "Fires cords at range, snares a soldier, reels him in and wraps him to infect him"),
                 ("DEFENCE", "Low; fire cuts its cords"),
                 ("DEATH", "The cords go slack and it spills spores"),
                 ("SPECIAL", "Reel: pulls soldiers out of cover, trenches or garrisoned buildings")],
        "palette": WEAK,
    },
    "shelfback": {
        "name": "SHELFBACK", "line": "FUNGAL HORROR  /  MID TIER  /  FRONTLINE  /  HORSE-SIZED",
        "k": 10.0, "kp": 6.2, "th": 1.2, "vw": 820, "vh": 760, "tq": 0.35, "am": 1.3,
        "special": "PIN", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [("LOOK", "A hunched, headless brute plated in shelf fungus; a gill-lined slit splits the chest"),
                 ("MOVES", "Slow plod on short root-legs and club knuckles; shoulders through fences and light walls"),
                 ("ATTACK", "Club smashes that crush infantry and dent light armour"),
                 ("DEFENCE", "Plates break off as it takes damage, soaking hits until they are gone"),
                 ("DEATH", "Topples into a mound that keeps puffing spores for a while"),
                 ("SPECIAL", "Pin: grabs a light vehicle and holds it for the others")],
        "palette": MID,
    },
    "melter": {
        "name": "MELTER", "line": "FUNGAL HORROR  /  ELITE TIER  /  ANTI-TANK  /  CAR-SIZED",
        "k": 7.5, "kp": 4.6, "th": 1.3, "vw": 820, "vh": 700, "tq": 0.35,
        "atk": {"shift": [-5.235129482151675, -1.6980633984355067, 0.0], "k": 11.0, "th": 0.6, "w": 1000, "h": 700},
        "special": "SPLASH", "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
        "spec": [("LOOK", "A swollen digestion chamber under a jagged black crust; a lamprey funnel-maw"),
                 ("MOVES", "Slow, heavy crawl on six crusted, spiked root-legs"),
                 ("ATTACK", "Sprays digestive slurry that dissolves tank armour and the crew inside"),
                 ("DEFENCE", "Hard crust in front, soft chamber behind: weak from the sides and rear"),
                 ("DEATH", "The chamber ruptures into a slurry pool that burns anything in it"),
                 ("SIGNATURE", "Control glow in throat, slurry sacs and stalk roots; spore stalks on the spine")],
        "palette": [("BLACK CRUST", (34, 30, 32)), ("CRUST HI", (58, 52, 54)), ("MOLTEN", (255, 120, 28)),
                    ("MOLTEN HOT", (255, 196, 92)), ("CHAMBER", (104, 30, 40)), ("GILL", (204, 74, 64)),
                    ("SLURRY", (236, 170, 40)), ("BONE", (222, 206, 160)), ("GLOW", (255, 170, 60))],
    },
    "gnasher": {
        "name": "GNASHER", "line": "FUNGAL HORROR  /  WEAK TIER  /  HORDE  /  BEAR-SIZED",
        "k": 13.0, "kp": 8.0, "th": 0.95, "vw": 760, "vh": 680, "tq": 0.35,
        "special": "PACK", "special_objs": [["attack", [0.7, 0.0, 0.0], 0.0], ["attack", [-1.6, -2.2, 0.0], 0.45],
                                             ["idle", [-2.6, 2.0, 0.0], -0.4]],
        "spec": [("LOOK", "Squat wet puffball, no eyes, split top to bottom by a vertical maw"),
                 ("MOVES", "Loping four-legged run on thick twisted root-limbs; packs pour over terrain"),
                 ("ATTACK", "Lunges and bites, tearing chunks out of its target; bites infect"),
                 ("DEFENCE", "Low. Cheap, spawns three at a time"),
                 ("DEATH", "Collapses and pops in a spore burst"),
                 ("SIGNATURE", "Control glow in throat, gums and hump pores; spore stalks on the back")],
        "palette": [("FUNGUS", (214, 204, 180)), ("BONE", (222, 206, 160)), ("ROOT", (112, 96, 78)),
                    ("RAW FLESH", (178, 42, 38)), ("GILL", (204, 74, 64)), ("BLOOD", (110, 10, 12)),
                    ("YELLOW CHITIN", (190, 160, 92)), ("SPORE", (214, 188, 92)), ("SLIME", (206, 198, 156)),
                    ("GLOW", (255, 170, 60))],
    },
}

# Titan kill framings (tight close-ups centred on each kill).
import math as _m
def _sh(x, y, tq=0.35):
    c, s_ = _m.cos(tq), _m.sin(tq)
    return [-(c * x - s_ * y), -(s_ * x + c * y), 0.0]
def _rp(x, y, z, tq=0.35):
    c, s_ = _m.cos(tq), _m.sin(tq)
    return [c * x - s_ * y, s_ * x + c * y, z]
UNITS["blightmother"]["atk"] = {"shift": _sh(6.0, 3.0), "k": 3.4, "th": 1.3, "w": 980, "h": 760}
UNITS["blightmother"]["extra"] = [
    {"pose": "storm", "label": "SPORE STORM  /  A SQUAD TURNS", "shift": _sh(7.0, 0.0), "k": 3.2, "th": 1.8, "w": 980, "h": 760},
    {"pose": "birth", "label": "BIRTH  /  GNASHERS POUR OUT", "shift": _sh(6.8, 0.8), "k": 2.6, "th": 1.6, "w": 980, "h": 760,
     "objs": [["gnasher:attack", _rp(7.6, 1.4, 0.0), 0.2], ["gnasher:attack", _rp(6.6, -1.2, 0.0), -0.4], ["gnasher:idle", _rp(5.4, 2.6, 0.0), 0.8]]}]
UNITS["behemoth"]["atk"] = {"shift": _sh(9.8, 0.0), "k": 3.6, "th": 2.6, "w": 980, "h": 760}
UNITS["behemoth"]["extra"] = [
    {"pose": "trample", "label": "TRAMPLE  /  SQUAD AND TANK CRUSHED", "shift": _sh(7.4, 0.0), "k": 2.6, "th": 1.2, "w": 980, "h": 760},
    {"pose": "barrage", "label": "MORTAR BARRAGE", "shift": _sh(8.0, 0.0), "k": 1.8, "th": 6.5, "w": 980, "h": 760}]
UNITS["maelstrom"]["atk"] = {"shift": _sh(7.2, 0.0), "k": 3.2, "th": 3.4, "w": 980, "h": 800}
UNITS["maelstrom"]["extra"] = [
    {"pose": "lift", "label": "LIFT  /  A TANK RAISED TO BE SMASHED", "shift": _sh(6.5, 1.0), "k": 3.0, "th": 8.6, "w": 980, "h": 800},
    {"pose": "tear", "label": "TEAR  /  A BUILDING RIPPED OPEN", "shift": _sh(10.0, 0.0), "k": 2.8, "th": 3.2, "w": 980, "h": 800}]

UNITS["shroudwalker"] = {
    "name": "SHROUDWALKER", "line": "TITAN  /  ELITE TIER  /  FUNGAL COLOSSUS  /  TALLEST ON THE FIELD",
    "k": 0.62, "kp": 0.42, "th": 17.0, "vw": 1000, "vh": 1150, "tq": 0.35, "am": 1.0, "dm": 1.0,
    "kl": 1, "lw": 1200, "lh": 1000, "gw": 460, "gh": 480, "gth": 16.0, "gz": 1,
    "special_objs": [["special", [0.0, 0.0, 0.0], 0.0]],
    "spc": {"shift": _sh(9.0, 0.0), "k": 1.6, "th": 3.0, "w": 1000, "h": 800},
    "atk": {"shift": _sh(12.6, 0.0), "k": 1.9, "th": 5.5, "w": 1000, "h": 900},
    "extra": [{"pose": "attack", "label": "SPEAR  /  A LEG THROUGH A TANK", "shift": _sh(15.6, 2.6), "k": 3.2, "th": 1.6, "w": 980, "h": 760}],
    "special": "SHROUD",
    "spec": [("LOOK", "A vast body hidden in its own spore fog, on six impossibly long stilt-legs; sticky tendrils sweep the ground"),
             ("MOVES", "Slow, enormous strides over buildings; the fog travels with it"),
             ("ATTACK", "Tendrils haul soldiers up into the fog; a stilt-leg spears tanks; parasites rain down"),
             ("DEFENCE", "Hard to target inside the fog; the legs are its weak points"),
             ("DEATH", "The legs buckle and it crashes out of the fog; the fog lingers"),
             ("SPECIAL", "Shroud: a huge spore fog that blinds vision and sensors and infects")],
    "palette": ELITE,
}

UNITS["shroudwalker"]["atk"] = {"shift": _sh(12.8, 0.0), "k": 2.6, "th": 5.0, "w": 1000, "h": 900, "nocrop": True}
UNITS["shroudwalker"]["extra"] = [
    {"pose": "devour", "label": "DEVOUR  /  REMAINS RAIN FROM THE FOG", "shift": _sh(11.8, -1.0), "k": 1.7, "th": 9.0, "w": 1000, "h": 1000, "nocrop": True},
    {"pose": "skewer", "label": "SKEWER  /  THREE MEN ON ONE LEG", "shift": _sh(14.5, 4.0), "k": 3.6, "th": 3.0, "w": 900, "h": 900, "nocrop": True},
    {"pose": "rip", "label": "RIP  /  TORN IN HALF MID-AIR", "shift": _sh(11.0, -3.2), "k": 3.6, "th": 4.0, "w": 900, "h": 900, "nocrop": True},
    {"pose": "pdrop", "label": "PARASITE DROP  /  THEY FIGHT FOR THE MEAT", "shift": _sh(12.0, -6.0), "k": 2.8, "th": 2.4, "w": 1000, "h": 820, "nocrop": True,
     "objs": [["gnasher:attack", _rp(12.6, -5.2, 0.0), 0.3], ["stinghound:attack", _rp(10.8, -6.9, 0.0), -0.6], ["gnasher:idle", _rp(13.6, -7.4, 3.5), 1.2],
              ["gnasher:attack", _rp(12.2, -7.6, 0.0), 2.4]]},
    {"pose": "attack", "label": "SPEAR  /  A LEG THROUGH A TANK", "shift": _sh(15.6, 2.6), "k": 3.2, "th": 1.6, "w": 980, "h": 760, "nocrop": True}]

UNITS["shroudwalker"]["atk"] = {"shift": _sh(12.6, -1.0), "k": 4.2, "th": 5.5, "w": 900, "h": 1000, "nocrop": True}
for _X, _k, _th, _c in zip(UNITS["shroudwalker"]["extra"], (3.0, 7.0, 7.0, 5.0, 4.6), (9.0, 3.2, 2.8, 1.0, 1.2),
                           ((11.4, -1.2), (14.8, 4.3), (11.4, -2.9), (12.2, -6.2), (15.6, 2.6))):
    _X.update({"k": _k, "th": _th, "shift": _sh(*_c), "w": 900, "h": 1000 if _X["pose"] == "devour" else 900})

UNITS["shroudwalker"]["spc"] = {"shift": _sh(11.6, -1.0), "k": 3.4, "th": 1.4, "w": 1000, "h": 820}

# Behemoth + Maelstrom kill close-ups: fine victims, framed on the kill, no re-centring crop.
UNITS["behemoth"]["atk"] = {"shift": _sh(10.0, -0.4), "k": 4.0, "th": 2.4, "w": 1000, "h": 900, "nocrop": True}
UNITS["behemoth"]["spc"] = {"shift": _sh(10.6, -0.8), "k": 3.2, "th": 1.0, "w": 1000, "h": 820}
UNITS["behemoth"]["extra"] = [
    {"pose": "trample", "label": "TRAMPLE  /  SQUAD AND TANK CRUSHED", "shift": _sh(7.5, 0.0), "k": 2.8, "th": 1.0, "w": 1100, "h": 900, "nocrop": True},
    {"pose": "barrage", "label": "MORTAR BARRAGE  /  ACID SACS LAND ON A SQUAD", "shift": _sh(11.0, 0.0), "k": 2.4, "th": 3.0, "w": 1000, "h": 900, "nocrop": True}]
UNITS["maelstrom"]["atk"] = {"shift": _sh(7.6, 0.0), "k": 4.0, "th": 3.0, "w": 1000, "h": 900, "nocrop": True}
UNITS["maelstrom"]["spc"] = {"shift": _sh(9.0, 0.0), "k": 3.0, "th": 1.2, "w": 1000, "h": 820}
UNITS["maelstrom"]["extra"] = [
    {"pose": "lift", "label": "LIFT  /  A TANK RAISED TO BE SMASHED", "shift": _sh(7.0, 0.0), "k": 2.6, "th": 6.5, "w": 1000, "h": 1100, "nocrop": True},
    {"pose": "tear", "label": "TEAR  /  A BUILDING RIPPED OPEN", "shift": _sh(10.5, 1.0), "k": 3.0, "th": 3.2, "w": 1000, "h": 900, "nocrop": True}]

import turned_cfg
turned_cfg.register(UNITS)


def font(path, size):
    return ImageFont.truetype(path, size)


def job_for(unit, U, tmp):
    R = []
    def m(pose):
        return MESH.format(*pose.split(":")) if ":" in pose else MESH.format(unit, pose)

    import os

    def withv(objs):
        out = []
        for o in objs:
            out.append(o)
            v = o["mesh"].replace(".bin", "_v.bin")
            if os.path.exists(v):
                out.append(dict(o, mesh=v))
            fj = o["mesh"].replace(".bin", "_fog.json")
            if os.path.exists(fj):
                out.append({"fog": fj, "pos": o["pos"], "yaw": o.get("yaw", 0.0)})
        return out
    k, kp, th = U["k"], U["kp"], U["th"]
    for name, yaw in (("front", math.pi / 4), ("tq", U["tq"]), ("side", -math.pi / 4), ("back", math.pi * 1.25)):
        R.append({"out": f"{tmp}/{unit}_view_{name}.png", "w": U["vw"], "h": U["vh"], "ppm": PPM1 * k, "th": th,
                  "glow": 1, "objects": withv([{"mesh": m(U.get("view_pose", "idle")), "pos": [0, 0, 0], "yaw": yaw}])})
    pw, ph = int(U["vw"] * kp / k * 1.25), int(U["vh"] * kp / k * 1.1)
    for name, pose, glow, mul in (("idle_on", "idle", 1, 1.0), ("idle_off", "idle", 0, 1.0), ("attack", "attack", 1, U.get("am", 1.15)),
                                  ("death", "death", 1, U.get("dm", 1.15))):
        objs = [{"mesh": m(pose), "pos": [0, 0, 0], "yaw": U["tq"]}]
        if name == "attack" and "atk" in U:
            A = U["atk"]
            objs = [{"mesh": m(pose), "pos": A["shift"], "yaw": U["tq"]}]
            for e in A.get("objs", []):
                objs.append({"mesh": m(e[0]), "pos": [A["shift"][0] + e[1][0], A["shift"][1] + e[1][1], e[1][2]], "yaw": U["tq"] + e[2]})
            R.append({"out": f"{tmp}/{unit}_pose_{name}.png", "w": A["w"], "h": A["h"], "ppm": PPM1 * A["k"], "th": A["th"], "glow": 1,
                      "objects": withv(objs)})
            continue
        if name == "death" and "death_objs" in U:
            objs = [{"mesh": m(e[0]), "pos": e[1], "yaw": U["tq"] + e[2], "scale": (e[3] if len(e) > 3 else 1.0)} for e in U["death_objs"]]
        R.append({"out": f"{tmp}/{unit}_pose_{name}.png", "w": int(pw * mul), "h": int(ph * mul), "ppm": PPM1 * kp,
                  "th": th * 0.9, "glow": glow, "objects": withv(objs)})
    objs = [{"mesh": m(e[0]), "pos": e[1], "yaw": U["tq"] + e[2], "scale": (e[3] if len(e) > 3 else 1.0)} for e in U["special_objs"]]
    if "spc" in U:
        A = U["spc"]
        R.append({"out": f"{tmp}/{unit}_pose_special.png", "w": A["w"], "h": A["h"], "ppm": PPM1 * A["k"], "th": A["th"], "glow": 1,
                  "objects": withv([{"mesh": m("special"), "pos": A["shift"], "yaw": U["tq"]}])})
    else:
        R.append({"out": f"{tmp}/{unit}_pose_special.png", "w": int(pw * 2.0), "h": int(ph * 1.6), "ppm": PPM1 * kp,
                  "th": th * 0.6, "glow": 1, "objects": withv(objs)})
    for i, X in enumerate(U.get("extra", [])):
        ob = [{"mesh": m(X["pose"]), "pos": X["shift"], "yaw": U["tq"]}]
        for e in X.get("objs", []):
            ob.append({"mesh": m(e[0]), "pos": [X["shift"][0] + e[1][0], X["shift"][1] + e[1][1], e[1][2]], "yaw": U["tq"] + e[2]})
        R.append({"out": f"{tmp}/{unit}_extra_{i}.png", "w": X["w"], "h": X["h"], "ppm": PPM1 * X["k"], "th": X["th"], "glow": 1, "objects": withv(ob)})
    kl = U.get("kl", 4)
    R.append({"out": f"{tmp}/{unit}_lineup.png", "w": U.get("lw", 700), "h": U.get("lh", 520), "ppm": PPM1 * kl, "th": 0.0, "glow": 1,
              "objects": withv([{"mesh": m("idle"), "pos": [0, 0, 0], "yaw": 0.0}])})
    for r in range(8):
        R.append({"out": f"{tmp}/{unit}_game_r{r}.png", "w": U.get("gw", 140), "h": U.get("gh", 120), "ppm": PPM1, "th": U.get("gth", 0.0), "glow": 1,
                  "objects": withv([{"mesh": m("idle"), "pos": [0, 0, 0], "yaw": r * math.pi / 4}])})
    return {"renders": R}


def crop(path, grow=14, pivot=None):
    im = Image.open(path).convert("RGB")
    a = np.asarray(im).astype(int)
    bg = a[3, 3]
    diff = np.abs(a - bg).max(2) > 22
    ys, xs = np.where(diff)
    x0, x1 = max(xs.min() - grow, 0), min(xs.max() + grow, im.width)
    y0, y1 = max(ys.min() - grow, 0), min(ys.max() + grow, im.height)
    out = im.crop((x0, y0, x1, y1))
    if pivot is not None:
        return out, (pivot[0] - x0, pivot[1] - y0), tuple(int(c) for c in bg)
    return out


def row(cells, label_font, gap=14, lab_h=40):
    h = max(c[0].height for c in cells)
    w = sum(c[0].width for c in cells) + gap * (len(cells) + 1)
    out = Image.new("RGB", (w, h + lab_h), BG)
    d = ImageDraw.Draw(out)
    x = gap
    for im, lab in cells:
        out.paste(im, (x, h - im.height))
        d.text((x + 2, h + 8), lab, font=label_font, fill=TXT)
        x += im.width + gap
    return out


def sheet(unit):
    U = UNITS[unit]
    tmp = "/tmp/bk/out"
    jf = f"/tmp/bk/job_{unit}.json"
    json.dump(job_for(unit, U, tmp), open(jf, "w"))
    if not __import__("os").environ.get("NORENDER"):   # NORENDER=1 recomposes the sheet from existing renders
        r = subprocess.run(["xvfb-run", "-a", "godot", "--rendering-driver", "opengl3", "--path", "/tmp/bk", "-s",
                            "blight_render.gd", "--", f"--job={jf}"], capture_output=True, text=True, timeout=280)
        if "BLIGHT_RENDER_OK" not in r.stdout:
            raise SystemExit(r.stdout[-2000:] + r.stderr[-2000:])
    lf, sf = font(F_LABEL, 21), font(F_LABEL, 17)
    rows = []
    views = [(crop(f"{tmp}/{unit}_view_{n}.png"), lab) for n, lab in
             (("front", "FRONT"), ("tq", "THREE-QUARTER"), ("side", "SIDE"), ("back", "BACK"))]
    rows.append(("VIEWS", row(views, lf)))
    def _pc(n):
        if n == "attack" and U.get("atk", {}).get("nocrop"):
            return Image.open(f"{tmp}/{unit}_pose_{n}.png").convert("RGB")
        return crop(f"{tmp}/{unit}_pose_{n}.png")
    poses = [(_pc(n), lab) for n, lab in
             (("idle_on", "IDLE  /  GLOW ON"), ("idle_off", "CUT OFF  /  GLOW DARK"), ("attack", "ATTACK"),
              ("special", "SPECIAL  /  " + U["special"]), ("death", "DEATH"))]
    def _padw(im, w=290):   # keep labels from running into each other under narrow poses
        if im.width >= w:
            return im
        bgc = im.getpixel((2, 2))
        o = Image.new("RGB", (w, im.height), bgc)
        o.paste(im, ((w - im.width) // 2, 0))
        return o
    poses = [(_padw(im), lab) for im, lab in poses]
    rows.append(("KEY POSES", row(poses, lf)))
    if U.get("extra"):
        ex = [((Image.open(f"{tmp}/{unit}_extra_{i}.png").convert("RGB") if X.get("nocrop") else crop(f"{tmp}/{unit}_extra_{i}.png")), X["label"])
              for i, X in enumerate(U["extra"])]
        rows.append(("MORE ATTACKS  /  CLOSE-UPS", row(ex, lf)))
    # Size lineup: the game's soldier and tank sprites (1x, scaled 4x nearest) beside the unit at the same scale.
    cim, cpiv, bg = crop(f"{tmp}/{unit}_lineup.png", 10, (U.get("lw", 700) / 2, U.get("lh", 520) / 2))
    sol = Image.open("/tmp/bk/ref_soldier.png").convert("RGBA")
    sol = sol.crop(sol.getbbox())
    spiv = (16 - Image.open("/tmp/bk/ref_soldier.png").getbbox()[0], 27 - Image.open("/tmp/bk/ref_soldier.png").getbbox()[1])
    kl = U.get("kl", 4)
    sol = sol.resize((sol.width * kl, sol.height * kl), Image.NEAREST)
    mbt0 = Image.open("/tmp/bk/ref_mbt.png").convert("RGBA")
    bb = mbt0.getbbox()
    mbt = mbt0.crop(bb).resize(((bb[2] - bb[0]) * kl, (bb[3] - bb[1]) * kl), Image.NEAREST)
    mpiv = ((35 - bb[0]) * kl, (32 - bb[1]) * kl)
    spiv = (spiv[0] * kl, spiv[1] * kl)
    above = int(max(spiv[1], cpiv[1], mpiv[1])) + 16
    below = int(max(sol.height - spiv[1], cim.height - cpiv[1], mbt.height - mpiv[1])) + 16
    W = sol.width + cim.width + mbt.width + 120
    strip = Image.new("RGB", (W, above + below), bg)
    x = 30
    strip.paste(sol, (x, above - spiv[1]), sol)
    x += sol.width + 30
    strip.paste(cim, (x, above - int(cpiv[1])))
    x += cim.width + 30
    strip.paste(mbt, (x, above - mpiv[1]), mbt)
    game = []
    for r in range(8):
        g = crop(f"{tmp}/{unit}_game_r{r}.png", 4)
        gz = U.get("gz", 3)
        game.append((g.resize((g.width * gz, g.height * gz), Image.NEAREST), f"R{r}"))
    gr = row(game, sf, 10, 34)
    lu = row([(strip, "SOLDIER  /  " + U["name"] + "  /  TANK   ONE SCALE")], lf)
    rows.append(("SIZE", lu))
    rows.append((f"IN GAME AT TRUE SCALE  /  1X SHOWN {U.get('gz', 3)}X  /  8 FACINGS", gr))
    sw = Image.new("RGB", (len(U["palette"]) * 132 + 14, 118), BG)
    d = ImageDraw.Draw(sw)
    for i, (n, c) in enumerate(U["palette"]):
        d.rectangle((14 + i * 132, 6, 14 + i * 132 + 120, 70), fill=c)
        d.text((14 + i * 132, 80), n, font=font(F_LABEL, 15), fill=DIM)
    rows.append(("PALETTE  /  " + U["line"].split("/")[1].strip(), sw))
    # Assemble.
    W = max(max(r[1].width for r in rows) + 28, 1700)
    head = 272
    H = head + sum(r[1].height + 62 for r in rows) + 30
    out = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(out)
    d.text((28, 18), "BLIGHT", font=font(F_TITLE, 46), fill=DIM)
    d.text((26, 58), U["name"], font=font(F_TITLE, 120), fill=TXT)
    d.text((30, 196), U["line"], font=font(F_LABEL, 26), fill=ACC)
    tx = max(760, int(d.textlength(U["line"], font=font(F_LABEL, 26))) + 90, int(d.textlength(U["name"], font=font(F_TITLE, 120))) + 90)
    for i, (k_, v) in enumerate(U["spec"]):
        y = 30 + i * 34
        d.text((tx, y), k_, font=font(F_LABEL, 18), fill=ACC)
        d.text((tx + 140, y), v, font=font(F_TEXT, 19), fill=TXT)
    d.text((tx, 30 + len(U["spec"]) * 34 + 6),
           "M2 CONCEPT SHEET  /  REDO 1  /  GODOT 4.7.2 3D RENDER  /  GAME CAMERA, LIGHT AND SCALE",
           font=font(F_MONO, 14), fill=DIM)
    y = head
    for title, im in rows:
        d.rectangle((14, y, W - 14, y + 1), fill=(56, 60, 52))
        d.text((16, y + 14), title, font=font(F_LABEL, 20), fill=DIM)
        y += 50
        out.paste(im, (0, y))
        y += im.height + 12
    path = f"/tmp/bk/out/blight_{unit}_concept.png"
    out.save(path)
    print(json.dumps({"unit": unit, "sheet": path, "size": out.size}))


if __name__ == "__main__":
    sheet(sys.argv[1])
