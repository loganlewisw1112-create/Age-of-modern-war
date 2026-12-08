extends RefCounted
## REBUILD12 lane rb_inf (docs/g12/REBUILD12_CONTRACT.md, "Figures"): the 14 Shadow Coalition foot soldiers of art
## group g12_fit rebuilt as jointed figures. Every frame is a solved pose of one figure (two-bone legs and arms placed
## where the feet and hands go, hip / lean / sway / yaw / breath / head), on the rig of g12_roster_models_inf.gd
## (pose12 for walk, run, idle_1, fire_s, reload, throw, crawl; this file adds the rest stance, the aimed shot, hit and
## the three deaths) and drawn with the same tubes, ramps and hi-def detail. Drawn at FIG_K x the true-scale rig (1.0: 1.8 m = 18 px, owner decision 2026-12-04).
## Each soldier has its own kit (head gear, back gear, chest band, weapon), sampled from the old picture's palette.
## Eight facing rows: k = 0..7 at the headings of g12_roster_models_inf.gd::draw (yaw k * PI / 4).
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const GR = preload("res://tools/art/g7_cn_gear.gd")
const RI = preload("res://tools/art/g12_roster_models_inf.gd")

## Figure size: the 1x scale of the figure against the true-scale rig (C.FIG_S, 1.8 m = 18 px). Owner decision
## 2026-12-04: all Shadow Coalition soldiers at true scale (1.0), the size of every other faction's soldiers. The old
## pictures stood about 56 px tall (2.65 would match them). opt.hk (1 or 2) multiplies it; change only this number.
const FIG_K := 1.0
const SCALE_NOTE := "owner decision 2026-12-04: all Shadow Coalition soldiers at true scale"
## A body on the ground keeps its lowest point within LIE_DY px below the pivot (the cell has 10 px under it).
const LIE_DY := 8.5
## Margins (px at 1x) a body on the ground keeps from the cell edge: the pipeline's auto-fit moves the whole picture
## by up to about (2, 4) px after draw(), so the lying body keeps that much room.
const FIT_MX := 4
const FIT_MY := 6
const R_NVG := "Night-vision goggles on the helmet: https://en.wikipedia.org/wiki/Night-vision_device (opened 2026-12-06: devices are handheld or attached to helmets; panoramic goggles add tubes to widen the view). The flip-up mount, stowed above the brim or down over the eyes, is from the old picture"
const R_WALK := "Walk and run key poses (contact, down, passing, up; run flight phase): R. Williams, The Animator's Survival Kit (book, from memory)"
const R_PMC := "Private security contractors: https://en.wikipedia.org/wiki/Private_military_company (opened 2026-12-06: photos of armed contractors in Iraq, on a merchant ship and in the Green Zone; nothing on clothing). The kit look (plate carrier, ball cap, non-issue camouflage) is from the old picture"
const R_RPG := "RPG-7: https://en.wikipedia.org/wiki/RPG-7 (opened 2026-12-06: steel tube 40 mm, 950 mm long, 7 kg, shoulder-fired, the 85 mm PG-7V warhead sticks out of the muzzle, back-blast needs 2 m clear behind). Gunner + assistant with a 3-round pack is from the old picture"
const R_GHILLIE := "Ghillie suit: https://en.wikipedia.org/wiki/Ghillie_suit (opened 2026-12-06: net or cloth garment covered in loose strips of burlap that break up the outline). The hood / veil and the rifle drag bag are from the old picture"
const R_SAT := "AN/PRC-117G manpack radio: https://en.wikipedia.org/wiki/AN/PRC-117 (opened 2026-12-06: manpack radio, 3.7 kg without batteries, 5.4 kg with, shown with a SATCOM antenna). The short antenna mast on the pack is from the old picture"
const R_OLD := "Old approved picture .plan/s12/base/g12_fit/units/<id>.png (palette, head gear, back gear, chest band sampled from it)"
## Lane rb_inf3 (the 26 of art group g10_coalition). References: pages opened 2026-12-06 (rbfix12); what a page does
## not show is said to come from the old picture.
const R_EXO := "Powered exoskeletons: https://en.wikipedia.org/wiki/Powered_exoskeleton (opened 2026-12-06: lists TALOS and HULC among the full-body and lower-body military prototypes, none fielded; no build details). Hard armour over a powered leg frame is drawn from the old picture"
const R_HULC := "HULC (Human Universal Load Carrier), a lower-body load-carrying exoskeleton: same page as above (https://en.wikipedia.org/wiki/Powered_exoskeleton, opened 2026-12-06). Struts outside the legs, hip and knee actuators and the back load frame are from the old picture"
const R_QUAD := "Four-tube panoramic night-vision goggle: https://en.wikipedia.org/wiki/Night-vision_device (opened 2026-12-06: panoramic goggles add tubes to widen the view; the GPNVG-18 gives 97 degrees). The helmet mount is from the old picture"
const R_EW := "Thor III counter-RCIED jammer: https://en.wikipedia.org/wiki/Thor_III (opened 2026-12-06: three transceivers carried on backpacks, each carried by one soldier). The antenna layout is from the old picture"
const R_MED := "Combat medic: https://en.wikipedia.org/wiki/Combat_medic (opened 2026-12-06: line medics carry an aid bag; many US medics no longer wear red cross markings, Norwegian medics wore red cross armbands in 2007). The back-worn bag with a drag handle and the cross patch are from the old picture"
const R_OLD10 := "Old approved picture .plan/s12/base/g10_coalition/units/<id>.png (palette, sealed black kit, green laser) and its mark in tools/art/g10_coalition.gd::_mark_cell"
const R_LASER := "Infrared / green aiming laser on the weapon rail: https://en.wikipedia.org/wiki/Night-vision_device (opened 2026-12-06: an infrared laser sight is seen only through night vision). The visible green beam is from the old picture"
const GHOST_REFS := [R_EXO, R_HULC, R_QUAD, R_LASER, R_WALK, R_OLD10]

const UNITS := {
	"x_ambush_cell": {"figure": true, "refs": [R_GHILLIE, R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	"x_anchor_tech": {"figure": true, "refs": [R_SAT, R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	"x_broker": {"figure": true, "refs": [R_PMC, R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	"x_cell_at": {"figure": true, "refs": [R_RPG, R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	"x_cell_sapper": {"figure": true, "refs": [R_RPG, R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	"x_death_assault": {"figure": true, "refs": [R_PMC, R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	"x_ghost_infiltrator": {"figure": true, "refs": [R_GHILLIE, R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	"x_pmc_assault": {"figure": true, "refs": [R_PMC, R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	"x_pmc_rifle": {"figure": true, "refs": [R_PMC, R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	"x_pmc_sniper": {"figure": true, "refs": [R_GHILLIE, R_PMC, R_NVG, R_OLD], "scale_note": SCALE_NOTE},
	"x_shadow_decoy": {"figure": true, "refs": [R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	"x_shadow_pathfinder": {"figure": true, "refs": [R_SAT, R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	"x_shadow_signal": {"figure": true, "refs": [R_SAT, R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	"x_sleeper_cell": {"figure": true, "refs": [R_PMC, R_NVG, R_WALK, R_OLD], "scale_note": SCALE_NOTE},
	# lane rb_inf3: the 26 Shadow soldiers of art group g10_coalition, at true scale like the 14 above
	"x_cell_rifle": {"figure": true, "refs": [R_NVG, R_WALK, R_OLD10], "scale_note": SCALE_NOTE},
	"x_cell_medic": {"figure": true, "refs": [R_MED, R_NVG, R_WALK, R_OLD10], "scale_note": SCALE_NOTE},
	"x_backdoor_hacker": {"figure": true, "refs": [R_SAT, R_NVG, R_WALK, R_OLD10], "scale_note": SCALE_NOTE},
	"x_officer": {"figure": true, "refs": [R_SAT, R_NVG, R_WALK, R_OLD10], "scale_note": SCALE_NOTE},
	"x_pmc_ew": {"figure": true, "refs": [R_EW, R_PMC, R_NVG, R_WALK, R_OLD10], "scale_note": SCALE_NOTE},
	"x_anchor_medic": {"figure": true, "refs": [R_EXO, R_MED, R_QUAD, R_LASER, R_WALK, R_OLD10], "scale_note": SCALE_NOTE},
	"x_death_recon": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_death_strike": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_shadow_ew": {"figure": true, "refs": [R_EXO, R_EW, R_QUAD, R_LASER, R_WALK, R_OLD10], "scale_note": SCALE_NOTE},
	"x_ghost_base": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_judge": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_warden": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_shade": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_sergeant": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_mk1": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_mk2": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_mk3": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_ace_01": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_ace_02": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_ace_03": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_ace_04": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_ace_05": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_ace_06": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_ace_07": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_ace_08": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
	"x_ghost_ace_09": {"figure": true, "refs": GHOST_REFS, "scale_note": SCALE_NOTE},
}

const BLACK := Color8(36, 37, 40)
const PLATE := Color8(50, 52, 57)
const HELM := Color8(44, 46, 50)
const BOOT := Color8(28, 28, 30)
const WEB := Color8(46, 48, 44)
const MASKC := Color8(30, 31, 33)
const SKIN := Color8(150, 112, 90)
const TAN := Color8(150, 132, 98)
const OLIVE := Color8(84, 92, 64)
const LEAF := Color8(82, 104, 58)
const LEAF_D := Color8(104, 88, 56)
const RED := Color8(196, 52, 40)
const ORANGE := Color8(226, 110, 40)
const BLUE := Color8(90, 160, 214)
const HAZ := Color8(226, 184, 40)
const STEEL := Color8(118, 120, 116)
const BROWN := Color8(108, 74, 48)
const TEAMG := Color8(152, 152, 152)
const BRASS := Color8(226, 190, 90)
const WARHEAD := Color8(92, 100, 70)
## rb_inf3: a light edge along the top of every weapon so the gun reads at 1x against the near-black figures.
const RIM := Color8(118, 124, 132)
const LASER_G := Color8(90, 255, 120)
const BONE := Color8(210, 202, 186)
const GOLD := Color8(232, 186, 72)
const SCAR := Color8(200, 72, 48)
const CYAN := Color8(80, 200, 220)
const MEDW := Color8(220, 220, 214)
const MEDR := Color8(180, 40, 36)
const VISORS := [Color8(70, 200, 110), Color8(220, 160, 50), Color8(200, 60, 50)]


## The sealed exo-suit kit of the Death / Ghost regiment (TALOS-style hard armour over a powered leg exoskeleton,
## four-tube NVG, green aiming laser), plus what sets each rank, Mk and ace apart.
static func _exo_kit(id: String) -> Dictionary:
	var k := {"exo": true, "suit": Color8(30, 31, 34), "plate": Color8(48, 50, 56), "helm": Color8(40, 42, 47),
		"boot": Color8(26, 26, 28), "web": Color8(40, 42, 44), "bulk": 2.8, "weapon": "rifle", "wl": 7.2, "hat": "exo",
		"face": "mask", "back": "power", "pauldron": true, "band": [], "nvg": true, "quad": true, "laser": true,
		"visor": VISORS[0], "crest": "", "marks": ["chip"], "greave": false}
	match id:
		"x_death_strike":
			k.marks = []
		"x_death_recon":   # lighter suit, long-range sensor visor (red), bone waist band
			k.merge({"weapon": "carbine", "wl": 6.2, "bulk": 2.4, "suppressor": true, "visor": VISORS[2], "marks": ["waist"], "crest": "sensor"}, true)
		"x_anchor_medic":
			k.merge({"weapon": "pistol", "back": "medbag", "marks": ["cross"]}, true)
		"x_shadow_ew":
			k.merge({"weapon": "carbine", "wl": 6.2, "back": "jammer", "ewtip": CYAN, "marks": ["trim"]}, true)
		"x_ghost_base":
			k.merge({"marks": ["chip", "collar"]}, true)
		"x_ghost_judge":   # antenna crown, cyan bracer: the fragile electronic one
			k.merge({"weapon": "carbine", "wl": 6.2, "crest": "antennas", "marks": ["chip", "bracer"], "visor": Color8(80, 200, 220)}, true)
		"x_ghost_warden":  # heavy greaves, folded shield petals on the back
			k.merge({"back": "petals", "greave": true, "bulk": 3.1, "marks": ["chip"]}, true)
		"x_ghost_shade":   # spotter: cloak panels, marksman rifle, lighter build
			k.merge({"weapon": "dmr", "wl": 9.4, "back": "cloak", "bulk": 2.3, "pauldron": false, "marks": ["chip"]}, true)
		"x_ghost_sergeant":  # short command mast, twin shoulder mesh nodes
			k.merge({"weapon": "carbine", "wl": 6.2, "back": "mast", "marks": ["chip", "nodes"]}, true)
		"x_ghost_mk1":     # riveted, scavenged: mismatched olive plates, open battery cells
			k.merge({"plate": Color8(70, 72, 58), "back": "power_open", "marks": ["rivets"], "visor": VISORS[1]}, true)
		"x_ghost_mk2":     # factory-smooth: one clean bone trim
			k.merge({"plate": Color8(44, 46, 52), "marks": ["chip", "trim"]}, true)
		"x_ghost_mk3":     # two hardpoint arms ("wings") on the pack, cyan conductor lace
			k.merge({"back": "wings", "bulk": 3.0, "marks": ["chip", "lace"], "visor": Color8(80, 200, 220)}, true)
		_:
			if id.begins_with("x_ghost_ace_"):   # aces: scar and gold numeral; weapon x helmet crest x visor all differ
				var n := int(id.substr(12))
				var i := n - 1
				var w: String = ["rifle", "carbine", "dmr"][i % 3]
				k.merge({"weapon": w, "wl": {"rifle": 7.2, "carbine": 6.2, "dmr": 9.4}[w], "crest": ["", "fin", "horns"][i / 3],
					"visor": VISORS[(i + i / 3) % 3], "marks": ["scar", "numeral"], "ace": n, "suppressor": i % 2 == 1}, true)
	return k

## kit per soldier: weapon (carbine | rifle | dmr | pistol | at), head gear, back gear, chest band colours.
static func kit(id: String) -> Dictionary:
	var k := {"suit": BLACK, "plate": PLATE, "helm": HELM, "boot": BOOT, "web": WEB, "bulk": 2.4, "visor": Color8(60, 66, 70),
		"weapon": "carbine", "wl": 6.2, "hat": "helmet", "face": "mask", "back": "small", "band": [], "nvg": true}
	if id.begins_with("x_ghost_") and id != "x_ghost_infiltrator" or id in ["x_death_strike", "x_death_recon", "x_anchor_medic", "x_shadow_ew"]:
		k = _exo_kit(id)
	match id:
		"x_cell_rifle":   # the plain cell rifleman: full-length rifle, small pack
			k.merge({"weapon": "rifle", "wl": 7.2}, true)
		"x_cell_medic":   # M-9 style aid bag on the back, red cross patch on the chest, pistol
			k.merge({"weapon": "pistol", "back": "medbag", "marks": ["cross"]}, true)
		"x_backdoor_hacker":   # hood, ruggedised tablet on the left forearm, pack with a stub antenna, pistol
			k.merge({"weapon": "pistol", "hat": "hood", "back": "laptop", "hand": "tablet", "bulk": 2.2, "plate": Color8(42, 44, 48)}, true)
		"x_officer":      # patrol cap with a gold pip, radio with a whip antenna, gold rank chip
			k.merge({"hat": "patrolcap", "back": "radio", "marks": ["chip"]}, true)
		"x_pmc_ew":       # contractor in a ball cap with a manpack jammer (blade and whip antennas)
			k.merge({"hat": "ballcap", "back": "jammer", "ewtip": Color8(170, 180, 150), "web": Color8(84, 78, 60)}, true)
		"x_ambush_cell":
			k.merge({"wl": 5.8, "hat": "hood", "back": "leaf", "suit": Color8(40, 42, 38)}, true)
		"x_anchor_tech":
			k.merge({"weapon": "pistol", "back": "tripod", "band": [BLUE, Color8(220, 226, 230)]}, true)
		"x_broker":
			k.merge({"weapon": "pistol", "hat": "brim", "face": "skin", "back": "none", "hand": "case", "plate": BLACK, "bulk": 2.2}, true)
		"x_cell_at":
			k.merge({"weapon": "at", "wl": 5.6, "back": "rpg", "band": [RED, Color8(120, 30, 26)]}, true)
		"x_cell_sapper":
			k.merge({"weapon": "pistol", "back": "shovel", "hand": "satchel", "band": [HAZ, Color8(40, 38, 34)]}, true)
		"x_death_assault":
			k.merge({"wl": 6.0, "back": "shield", "pauldron": true, "bulk": 2.8, "band": [RED, Color8(40, 30, 28)], "plate": Color8(58, 60, 66)}, true)
		"x_ghost_infiltrator":
			k.merge({"wl": 6.4, "hat": "hood", "back": "rope", "band": [BLUE, Color8(40, 60, 80)], "suppressor": true}, true)
		"x_pmc_assault":
			k.merge({"wl": 5.6, "back": "ram", "pauldron": true, "bulk": 2.7, "band": [RED, ORANGE]}, true)
		"x_pmc_rifle":
			k.merge({"weapon": "rifle", "wl": 7.2, "hat": "ballcap", "back": "ruck", "web": Color8(84, 78, 60)}, true)
		"x_pmc_sniper":
			k.merge({"weapon": "dmr", "wl": 9.4, "hat": "fringe", "back": "case"}, true)
		"x_shadow_decoy":
			k.merge({"back": "balloons"}, true)
		"x_shadow_pathfinder":
			k.merge({"back": "beacon"}, true)
		"x_shadow_signal":
			k.merge({"weapon": "pistol", "back": "dish", "band": [BLUE, Color8(30, 60, 90)]}, true)
		"x_sleeper_cell":
			k.merge({"weapon": "pistol", "hat": "flatcap", "face": "skin", "back": "none", "coat": true, "plate": BLACK, "bulk": 2.2}, true)
	var w := String(k.weapon)
	k["gr"] = "dmr" if w == "dmr" else "carbine"   # what g7_cn_gear draws for the long gun
	k["hold"] = "none" if w == "pistol" else ("dmr" if w == "dmr" else "carbine")
	return k


# ------------------------------------------------------------------ poses
const FRAME_ALIAS := {"walk_a": "walk_0", "walk_b": "walk_3"}


## The jointed pose of frame `fn` (no _nvg_down suffix) for kit kt.
static func pose(kt: Dictionary, fn: String) -> Dictionary:
	var f := String(FRAME_ALIAS.get(fn, fn))
	var pk := {"a12_hold": kt.hold, "a12_len": kt.wl, "weapon": kt.gr, "wlen": kt.wl}
	var J: Dictionary
	match f:
		"idle", "idle_0":
			J = RI.pose12(pk, "idle", "idle")
			if f == "idle_0":   # breath in: chest up, shoulders lift, muzzle rises a touch, weight onto the left foot
				J.breath = 0.35
				J.shrug = 0.25
				J.sway = -0.25
				J.hd = Vector3(0.1, -0.3, 0.1)
				J.fl = RI._foot(0.3, -1.7, 0, 0)
				if J.has("wt"):
					J.wt += Vector3(0, 0, 0.35)
			else:               # at rest: feet shoulder-width, one slightly ahead, weapon at the low ready
				J.fr = RI._foot(-0.3, 1.7, 0, 0)
				J.fl = RI._foot(0.5, -1.6, 0, 0)
				J.yaw = 0.05
		"fire":   # the shot: shouldered, cheek on the stock, muzzle on the line, flash
			J = RI.pose12(pk, "fire_s", "idle")
			J.lean = 0.2
			RI._aim(J, 0.2, float(J.hz), float(kt.wl), 0.0)
			J.flash = true
			J.fx = ""
		"fire_s":  # recoil: shoulder driven back, muzzle climbing, brass out, flash gone
			J = RI.pose12(pk, "fire_s", "idle")
			J.lean = -0.3
			RI._aim(J, -0.3, float(J.hz), float(kt.wl), 1.1)
			J.hd = Vector3(0.2, 0.6, -0.2)
			J.flash = false
			J.fx = "brass"
		"hit":
			J = _hit(kt)
		"die_0", "die_1", "die_2":
			J = _die(kt, int(f.substr(4)))
		_:
			J = RI.pose12(pk, f, "idle")
	J["f"] = f
	_weapon_pose(kt, J, f)
	return J


static func _base(hz: float) -> Dictionary:
	return {"hz": hz, "lean": 0.0, "tilt": 0.0, "breath": 0.0, "sway": 0.0, "yaw": 0.0, "hd": Vector3.ZERO,
		"fr": RI._foot(0, 1.65, 0, 0), "fl": RI._foot(0, -1.65, 0, 0), "kpole": [Vector3(1, 0, 0), Vector3(1, 0, 0)],
		"flash": false, "fx": "", "shrug": 0.0}


## Hit: thrown back off the front foot, head snapped back, the right hand at the wound, the left arm flung out, the
## weapon sagging in the right hand.
static func _hit(kt: Dictionary) -> Dictionary:
	var J := _base(7.0)
	J.lean = -1.0
	J.tilt = -0.12
	J.fr = RI._foot(-1.9, 1.9, 0, -0.2)
	J.fl = RI._foot(0.9, -1.6, 0.5, 0.3)
	J.yaw = 0.3
	J.hd = Vector3(-0.8, 0.3, 0.1)
	J.rh = Vector3(0.6, 0.7, 7.0 + 3.4)
	J.lh = Vector3(-1.4, -3.6, 7.0 + 4.8)
	J["apole"] = [Vector3(0.2, 1.0, -1.0), Vector3(-0.6, -1.0, 0.2)]
	if String(kt.hold) != "none":
		J.wb = J.rh + Vector3(-0.6, 0.3, 0.4)
		J.wt = J.wb + Vector3(float(kt.wl) * 0.75, -0.4, -float(kt.wl) * 0.55)
	J.fx = "wound"
	return J


## Deaths: 0 knees buckling, head dropping, weapon slipping; 1 on the knees and falling forward, weapon on the ground;
## 2 face down, arms out, weapon lying beside him.
static func _die(kt: Dictionary, n: int) -> Dictionary:
	var wl := float(kt.wl)
	match n:
		0:
			var J := _base(5.6)
			J.lean = 1.0
			J.fr = RI._foot(-0.6, 1.8, 0, 0)
			J.fl = RI._foot(0.7, -1.5, 0, 0)
			J.kpole = [Vector3(1, 0.3, 0), Vector3(1, -0.3, 0)]
			J.yaw = -0.2
			J.hd = Vector3(0.9, 0.2, -1.0)
			J.rh = Vector3(2.4, 1.8, 5.6 + 1.2)
			J.lh = Vector3(1.6, -2.4, 5.6 + 0.6)
			if String(kt.hold) != "none":
				J.wb = J.rh + Vector3(-0.8, 0.2, 0.6)
				J.wt = J.wb + Vector3(wl * 0.7, -0.6, -wl * 0.6)
			J.fx = "wound"
			return J
		1:
			var J := _base(3.6)
			J.tilt = 0.55
			J.lean = 1.4
			J.fr = RI._foot(-3.2, 1.6, -0.3, -1.3)
			J.fl = RI._foot(-2.9, -1.6, -0.3, -1.3)
			J.kpole = [Vector3(1, 0.2, -0.3), Vector3(1, -0.2, -0.3)]
			J.hd = Vector3(1.0, -0.4, -0.9)
			J.rh = Vector3(3.6, 2.2, 3.6 + 1.0)
			J.lh = Vector3(3.4, -2.4, 3.6 + 1.4)
			J["apole"] = [Vector3(0.3, 1.0, -0.6), Vector3(0.3, -1.0, -0.6)]
			J["drop"] = [Vector3(3.4, 2.8, 0.3), Vector3(3.4 + wl * 0.9, 1.4, 0.3)]
			return J
		_:
			var J := _base(7.4)
			J.tilt = 1.5
			J.hd = Vector3(-0.3, 0.9, -0.4)
			J.rh = Vector3(1.2, 3.6, 7.4 + 8.6)
			J.lh = Vector3(1.0, -3.4, 7.4 + 4.0)
			J["apole"] = [Vector3(0.6, 1.0, -0.2), Vector3(0.6, -1.0, -0.2)]
			J.fr = RI._foot(0.3, 2.0, 0, -0.6)
			J.fl = RI._foot(0.3, -1.4, 0, -0.6)
			J.kpole = [Vector3(0.2, 1.0, 0.5), Vector3(0.2, -1.0, 0.5)]
			J.sway = 0.2
			J["drop"] = [Vector3(2.0, 5.0, 0.3), Vector3(2.0 + wl * 0.9, 4.0, 0.3)]
			return J


## Per-weapon changes to the pose: the pistol (two-handed, arms out), the RPG on the shoulder, slung or dropped guns.
static func _weapon_pose(kt: Dictionary, J: Dictionary, f: String) -> void:
	var w := String(kt.weapon)
	var hz: float = J.hz
	var lean: float = J.lean
	if w == "pistol":
		J.erase("wb")
		J.erase("wt")
		match f:
			"fire", "fire_s":   # isosceles grip, arms out at shoulder height, recoil lifts the muzzle
				var rec := f == "fire_s"
				J.wb = Vector3(lean + 4.4 - (0.4 if rec else 0.0), 0.3, hz + 4.9)
				J.wt = J.wb + Vector3(1.9, -0.05, 0.55 if rec else 0.05)
				J.rh = J.wb + Vector3(0.1, 0.25, -0.35)
				J.lh = J.wb + Vector3(0.2, -0.35, -0.4)
				J["apole"] = [Vector3(-0.2, 1.0, -0.8), Vector3(-0.2, -1.0, -0.8)]
				J.flash = not rec
				J.fx = "pbrass" if rec else ""
			"reload_0":         # pistol up by the chest, magazine dropped into the left hand
				J.wb = Vector3(lean + 2.6, 0.8, hz + 3.6)
				J.wt = J.wb + Vector3(1.4, -0.1, 1.2)
				J.rh = J.wb + Vector3(0.1, 0.1, -0.3)
				J.lh = Vector3(lean + 2.2, -0.8, hz + 2.0)
				J.fx = "pmag_out"
			"reload_1":         # fresh magazine pushed home with the left palm
				J.wb = Vector3(lean + 3.0, 0.6, hz + 3.9)
				J.wt = J.wb + Vector3(1.7, -0.1, 0.6)
				J.rh = J.wb + Vector3(0.1, 0.1, -0.3)
				J.lh = J.wb + Vector3(0.1, -0.3, -1.0)
				J.fx = "pmag_in"
			"hit", "die_0":
				J.wb = J.rh + Vector3(0.2, 0, -0.2)
				J.wt = J.wb + Vector3(1.0, -0.1, -1.4)
			"die_1", "die_2":
				var d: Array = J.get("drop", [])
				if d.size() == 2:
					J["drop"] = [d[0], (d[0] as Vector3) + Vector3(1.9, -0.2, 0)]
		return
	if w == "at" and f in ["fire", "fire_s", "reload_0", "reload_1"]:
		J["rpg"] = true
		match f:
			"fire", "fire_s":   # tube on the right shoulder, a third of it behind; recoilless, the rocket gone
				var rec := f == "fire_s"
				J.wb = Vector3(lean - 3.2 - (0.2 if rec else 0.0), 1.5, hz + 6.0)
				J.wt = J.wb + Vector3(9.4, -0.6, 0.4 if rec else 0.1)
				J.rh = J.wb + Vector3(4.4, -0.2, -1.0)
				J.lh = J.wb + Vector3(6.2, -0.6, -1.0)
				J.flash = false
				J.fx = "rpg_fire" if not rec else "rpg_smoke"
			"reload_0":         # tube held muzzle up and forward, a new warhead brought to the muzzle in the left hand
				J.wb = Vector3(lean - 0.4, 1.6, hz + 1.8)
				J.wt = J.wb + Vector3(5.6, -0.6, 7.2)
				J.rh = J.wb + Vector3(2.6, -0.2, 3.0)
				J.lh = J.wt + Vector3(0.8, -0.6, -0.6)
				J.fx = "rpg_load"
			"reload_1":         # warhead seated, coming back onto the shoulder
				J.wb = Vector3(lean - 2.6, 1.5, hz + 5.4)
				J.wt = J.wb + Vector3(9.0, -0.6, 1.4)
				J.rh = J.wb + Vector3(4.2, -0.2, -1.0)
				J.lh = J.wb + Vector3(6.2, -0.6, -0.8)
				J.fx = "rpg_armed"


# ------------------------------------------------------------------ drawing
static func _p(R: Dictionary, v: Vector3) -> Vector2:
	return C.fpt(R, v.x, v.y, v.z)


## One cell. k: facing row 0..7; frame: any baseline frame name; o: the pivot on this canvas; opt.hk 1.0 or 2.0.
## The figure is drawn at FIG_K times the true-scale rig (and opt.hk on top); fine detail (seams, snaps, laces,
## glints) is drawn in single pixels, so the @2x sheet carries twice the detail, not a blown-up copy.
static func draw(cv, id: String, k: int, frame: String, o: Vector2, opt := {}) -> void:
	var hk := float(opt.get("hk", 1.0))
	var nvg := frame.ends_with("_nvg_down")
	var fn := frame.trim_suffix("_nvg_down")
	var kt := kit(id)
	kt["nvg_down"] = nvg
	kt["state"] = String(opt.get("state", ""))
	kt["beam"] = fn in ["fire", "fire_s"]
	var J := pose(kt, fn)
	var Z := C.FIG_S * FIG_K * hk
	var a := k * PI / 4.0
	var t := float(J.tilt)
	var oc := o
	if absf(t) > 0.3:   # a body on the ground: laid near the pivot, then drawn once off-cell and moved inside the cell
		oc = _lie_fit(J, a, t, o, Z, hk)
		var pad := int(40 * hk)
		var tc = P.Canvas.new(int(cv.w) + 2 * pad, int(cv.h) + 2 * pad)
		_figure_at(tc, kt, J, a, oc + Vector2(pad, pad), Z)
		var ur: Rect2i = tc.img.get_used_rect()
		if ur.size.x > 0:
			var x0 := ur.position.x - pad
			var x1 := ur.end.x - pad
			var y0 := ur.position.y - pad
			var y1 := ur.end.y - pad
			var dx := 0
			var dy := 0
			var mx := int(FIT_MX * hk)   # room for the pipeline's auto-fit shift, applied after draw()
			var my := int(FIT_MY * hk)
			if x1 > int(cv.w) - mx:
				dx = int(cv.w) - mx - x1
			if x0 + dx < mx:
				dx = mx - x0
			if y1 > int(cv.h) - my:
				dy = int(cv.h) - my - y1
			if y0 + dy < 2:
				dy = 2 - y0
			oc += Vector2(dx, dy)
	_figure_at(cv, kt, J, a, oc, Z)
	if String(kt.state) != "" and bool(kt.get("exo", false)):
		_camo(cv, String(kt.state), hk, a)


## Ghost camouflage states (opt.state), laid over the drawn figure: rest / walk / sprint = active camouflage, the
## figure half see-through with a refracted cool tint, shimmer bands and a bright refraction edge (less hidden the
## faster he moves; sprint leaves an after-image); fire / hit = the camouflage drops with a flare round the outline
## (hit adds a crackle across the suit); battery = low-battery flicker, scan bands where the camouflage drops in and
## out (and a red battery light on the pack); shield = a glow field round the whole figure.
static func _camo(cv, st: String, hk: float, a: float) -> void:
	var img: Image = cv.img
	var ur: Rect2i = img.get_used_rect()
	if ur.size.x == 0:
		return
	var g := int(maxf(1.0, hk))
	var src: Image = img.duplicate()
	var W := img.get_width()
	var H := img.get_height()
	var x0 := maxi(0, ur.position.x - 3 * g)
	var y0 := maxi(0, ur.position.y - 3 * g)
	var x1 := mini(W, ur.end.x + 3 * g)
	var y1 := mini(H, ur.end.y + 3 * g)
	var solid := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < W and y < H and src.get_pixel(x, y).a > 0.5
	var tint := Color8(64, 82, 78)
	var shim := Color8(150, 178, 168)
	var base_a: float = {"rest": 0.5, "walk": 0.6, "sprint": 0.78, "battery": 0.3}.get(st, 1.0)
	var phase: int = {"rest": 0, "walk": 1, "sprint": 2, "battery": 0}.get(st, 0)
	var trail := []
	var fwd := C.sdir(a)
	for y in range(y0, y1):
		for x in range(x0, x1):
			var c := src.get_pixel(x, y)
			var sd: bool = c.a > 0.5
			var edge := false
			if sd:
				edge = not (solid.call(x - 1, y) and solid.call(x + 1, y) and solid.call(x, y - 1) and solid.call(x, y + 1))
			match st:
				"rest", "walk", "sprint", "battery":
					if c.a <= 0.0:
						continue
					if not sd:   # ground shadow fades with the figure
						img.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * (0.5 if st != "battery" else 1.0)))
						continue
					if st == "battery" and ((y / (2 * g)) % 3) != 1:
						continue   # this scan band: camouflage dropped out, the suit shows
					var nc := c.lerp(tint, 0.55)
					var al := base_a
					if ((x + 2 * y) / (3 * g) + phase) % 4 == 0:
						nc = nc.lerp(shim, 0.5)
						al += 0.22
					if edge:
						nc = Color8(160, 190, 178)
						al = minf(1.0, base_a + 0.3)
					img.set_pixel(x, y, Color(nc.r, nc.g, nc.b, al))
					if st == "sprint":
						trail.append(Vector2i(x, y))
				"fire", "hit", "shield":
					var glow := Color(0.62, 0.98, 0.72) if st == "fire" else (Color(0.96, 0.96, 0.9) if st == "hit" else Color(0.42, 0.92, 0.66))
					if sd:
						if edge:
							img.set_pixel(x, y, c.lerp(glow, 0.55 if st != "shield" else 0.35))
						elif st == "hit" and P.hn(x / g, y / g, 7) > 0.9:
							img.set_pixel(x, y, Color8(176, 232, 222))   # camouflage crackle
						continue
					if c.a > 0.5:
						continue
					var rr := 1 if st != "shield" else 2
					var near := 99
					for dy in range(-rr * g, rr * g + 1):
						for dx in range(-rr * g, rr * g + 1):
							if solid.call(x + dx, y + dy):
								near = mini(near, maxi(absi(dx), absi(dy)))
					if near <= rr * g:
						var al2 := (0.55 if near <= g else 0.3) if st == "shield" else 0.5
						img.set_pixel(x, y, c.blend(Color(glow.r, glow.g, glow.b, al2)))
	if st == "sprint":   # after-image left behind as he breaks cover
		var off := Vector2i(int(roundf(-fwd.x * 3.0 * g)), int(roundf(-fwd.y * 3.0 * g)))
		for p: Vector2i in trail:
			var q := p + off
			if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and img.get_pixel(q.x, q.y).a == 0.0:
				img.set_pixel(q.x, q.y, Color(0.45, 0.56, 0.52, 0.28))


static func _figure_at(cv, kt: Dictionary, J: Dictionary, a: float, oc: Vector2, Z: float) -> void:
	var R := {"a": a, "o": oc + C.sdir(a + PI / 2.0) * float(J.sway) * Z, "tilt": J.tilt, "bob": 0.0, "lean": J.lean,
		"hip": J.hz, "sc": Z, "breath": J.breath, "dk": 1.0, "hd": J.hd}
	var R0 := {"a": a, "o": oc, "tilt": 0.0, "bob": 0.0, "lean": 0.0, "hip": 7.4, "sc": Z}
	_figure(cv, kt, J, R, R0, Z, Z / C.FIG_S)   # last argument: detail level, > 1 draws the fine detail
	cv.team = false


## A body on the ground (falling, lying, crawling) is laid so it stays inside the cell: centred on the pivot along its
## heading, then moved up the screen if its lowest point would still pass LIE_DY px (x hk) below the pivot.
static func _lie_fit(J: Dictionary, a: float, t: float, o: Vector2, Z: float, hk: float) -> Vector2:
	var hz: float = J.hz
	var hd: Vector3 = J.hd
	var pts: Array = [(J.fr as Dictionary).p, (J.fl as Dictionary).p, J.rh, J.lh, Vector3(0, 0, hz),
		Vector3(float(J.lean) + 0.3 + hd.x, hd.y, hz + 9.6 + hd.z)]
	if J.has("wt"):
		pts.append(J.wt)
		pts.append(J.wb)
	var fq: Array = []   # [forward, right, height] of each point after the tilt
	for v: Vector3 in pts:
		fq.append(Vector3(v.x * cos(t) + v.z * sin(t) - 7.5 * sin(t), v.y, -v.x * sin(t) + v.z * cos(t) + absf(sin(t)) * 1.6))
	if J.has("drop"):
		for v: Vector3 in J.drop:
			fq.append(Vector3(v.x, v.y, v.z))
	var fmin := INF
	var fmax := -INF
	for q: Vector3 in fq:
		fmin = minf(fmin, q.x)
		fmax = maxf(fmax, q.x)
	var s := (fmin + fmax) * 0.5
	var fv := C.sdir(a)
	var sv := C.sdir(a + PI / 2.0)
	var oc := o - fv * s * Z
	var low := 2.1 * Z
	for q: Vector3 in fq:
		low = maxf(low, (fv.y * (q.x - s) + sv.y * q.y - q.z) * Z + 1.2 * Z)
	if low > LIE_DY * hk:
		oc.y -= low - LIE_DY * hk
	return oc


static func _figure(cv, kt: Dictionary, J: Dictionary, R: Dictionary, R0: Dictionary, Z: float, hk: float) -> void:
	var suit: Array = _ramp(kt.suit)
	var trou: Array = _ramp(P.mul(kt.suit, 0.88))   # trousers a shade darker than the jacket
	var plate: Array = _ramp(kt.plate)
	var boot: Array = _ramp(kt.boot)
	var web: Array = _ramp(kt.web)
	var glove: Array = _ramp(Color8(34, 34, 36))
	var team: Array = _ramp(TEAMG)
	var hz: float = J.hz
	var lean: float = J.lean
	var yaw: float = J.yaw
	var br: float = J.breath
	var bulk: float = kt.bulk
	var lying := absf(float(J.tilt)) > 1.2
	C.ground_shadow(cv, (R0.o as Vector2) + Vector2(0, 0.5 * Z), (7.8 if lying else 4.6) * Z, (1.7 if lying else 1.8) * Z)
	var sway: float = J.sway
	var parts: Array = []
	var kp: Array = J.kpole
	var knees := {}
	if J.has("drop"):
		parts.append({"d": -9.0, "k": "drop"})
	for s: float in [-1.0, 1.0]:
		var ft: Dictionary = J.fr if s > 0 else J.fl
		var fp: Vector3 = ft.p - Vector3(0, sway, 0)
		var hipj := Vector3(0, s * 1.15, hz)
		var knee := RI._ik(hipj, fp, RI.THIGH, RI.SHIN, kp[0] if s > 0 else kp[1])
		knees[s] = [hipj, knee]
		var pit: float = ft.pitch
		var toe := fp + Vector3(1.3 * cos(pit), 0, -0.2 + 1.3 * sin(pit))
		parts.append({"d": C.fdep(R, knee.x, s * 1.2), "k": "leg", "s": s, "a": hipj, "b": knee, "c": fp, "t": toe})
	parts.append({"d": C.fdep(R, 0, 0), "k": "torso"})
	parts.append({"d": C.fdep(R, lean * 0.7 + 1.2, 0), "k": "plate"})
	parts.append({"d": C.fdep(R, lean * 0.5 - 2.6, 0), "k": "pack"})
	parts.append({"d": C.fdep(R, lean + 0.3, 0) + 0.02, "k": "head"})
	var ap: Array = J.get("apole", [Vector3(-0.4, 0.7, -1.0), Vector3(-0.4, -0.7, -1.0)])
	for s: float in [-1.0, 1.0]:
		var hand: Vector3 = J.rh if s > 0 else J.lh
		parts.append({"d": C.fdep(R, (lean + hand.x) * 0.5, s * 2.3) + 0.01, "k": "arm", "s": s, "hand": hand,
			"pole": ap[0] if s > 0 else ap[1]})
	var wb: Vector3 = J.get("wb", Vector3.ZERO)
	var wt: Vector3 = J.get("wt", Vector3.ZERO)
	parts.append({"d": C.fdep(R, (wb.x + wt.x) * 0.5, wb.y) + 0.03, "k": "weapon"})
	if kt.has("hand"):
		var lh: Vector3 = J.lh
		parts.append({"d": C.fdep(R, lh.x, lh.y - 0.6) + 0.015, "k": "hand"})
	parts.sort_custom(func(x, y): return x.d < y.d)
	for q in parts:
		match String(q.k):
			"drop":   # the weapon lying on the ground (deaths), drawn flat on the world rig
				var d: Array = J.drop
				_gun(cv, kt, J, R0, d[0], d[1], Z, false, hk)
			"leg":
				_leg(cv, kt, q, R, Z, hk, trou, plate, boot, web)
			"torso":
				var sh := [RI._rot(Vector3(lean, -2.2, hz + 4.6 + br * 0.8), yaw), RI._rot(Vector3(lean, 2.2, hz + 4.6 + br * 0.8), yaw)]
				if bool(kt.get("coat", false)):   # long coat: skirts over the thighs to the knee
					var coat: Array = _ramp(Color8(42, 40, 40))
					for s: float in [-1.0, 1.0]:
						var kk: Array = knees[s]
						var kn: Vector3 = kk[1]
						var c0 := _p(R, Vector3(0, s * 1.3, hz + 0.8))
						var c1 := _p(R, kn + Vector3(-0.2, s * 0.3, -0.4))
						C.tube(cv, c0, c1, 1.35 * Z, coat)
						_fl(cv, hk, c0.lerp(c1, 0.3), c1, coat[0])   # coat skirt fold
				C.tube(cv, _p(R, Vector3(0, 0, hz + 0.6)), _p(R, Vector3(lean * 0.5, 0, hz + 2.2)), 1.75 * Z, suit)
				C.tube(cv, _p(R, Vector3(lean * 0.6, 0, hz + 2.6)), _p(R, Vector3(lean, 0, hz + 4.1 + br * 0.6)), (bulk + br * 0.3) * 0.88 * Z, suit)
				C.tube(cv, _p(R, sh[0]), _p(R, sh[1]), 1.05 * Z, suit)
				# battle belt with a buckle and a pouch on each hip
				var b0 := _p(R, Vector3(lean * 0.1, -1.85, hz + 0.7))
				var b1 := _p(R, Vector3(lean * 0.1, 1.85, hz + 0.7))
				C.tube(cv, b0, b1, 0.6 * Z, web)
				_fl(cv, hk, b0 + Vector2(0, -0.45 * Z), b1 + Vector2(0, -0.45 * Z), web[3])
				for s: float in [-1.0, 1.0]:
					var bp := _p(R, Vector3(lean * 0.1 + 0.5, s * 2.0, hz + 0.4))
					C.tube(cv, bp, bp + Vector2(0, 0.7 * Z), 0.55 * Z, web)
					_fl(cv, hk, bp + Vector2(-0.45 * Z, -0.2 * Z), bp + Vector2(0.45 * Z, -0.2 * Z), web[0])
				if C.depth(float(R.a), 1.0, 0.0) > -0.3:
					var bk := _p(R, Vector3(lean * 0.1 + 1.9, 0, hz + 0.7))
					_fr(cv, hk, int(bk.x), int(bk.y), int(maxf(1.0, 0.5 * Z)), int(maxf(1.0, 0.35 * Z)), Color8(150, 150, 140))   # buckle
				for s: float in [-1.0, 1.0]:
					var pd := RI._rot(Vector3(lean, s * 2.5, hz + 4.9 + float(J.shrug)), yaw)
					C.blob(cv, _p(R, pd), (1.25 if bool(kt.get("pauldron", false)) else 0.8) * Z, plate)
					if bool(kt.get("pauldron", false)):   # shoulder armour: a second, lower lame
						C.blob(cv, _p(R, pd + Vector3(0, s * 0.3, -1.0)), 0.9 * Z, _ramp(P.mul(kt.plate, 0.85)))
						var bl := _p(R, pd + Vector3(0.2, s * 0.2, 0.3))
						_fp(cv, hk, int(bl.x), int(bl.y), plate[4])   # rivet
			"plate":
				_chest(cv, kt, J, R, Z, hk, suit, plate, web)
			"pack":
				_back(cv, kt, J, R, Z)
			"head":
				_head(cv, kt, J, R, Z, hk)
			"arm":
				var s: float = q.s
				var sh := RI._rot(Vector3(lean, s * 2.8, hz + 4.5 + float(J.shrug)), yaw)
				var hd: Vector3 = q.hand
				var el := RI._ik(sh, hd, RI.UPPER, RI.FORE, q.pole)
				_arm(cv, _p(R, sh), _p(R, el), _p(R, hd), Z, hk, suit, plate, glove, team)
			"weapon":
				if J.has("wb"):
					_gun(cv, kt, J, R, wb, wt, Z, bool(J.flash), hk)
			"hand":
				_carried(cv, kt, J, R, Z)
	_fx(cv, kt, J, R, Z)
	if "numeral" in kt.get("marks", []):
		_ace_badge(cv, kt, J, R, Z)


## art12z: the ace number on a small banner plate carried on a mast from the pack, above the head. Reference: the
## sashimono, the small identification banner a Japanese soldier wore on a pole fixed to the back of his armour
## (socket at the waist, ring at the shoulder); famed elite fighters sometimes carried a personal design on it
## (en.wikipedia.org/wiki/Sashimono, opened 2026-12-08). The rifle held across the chest hid half of a chest digit,
## so the number now stands where no arm or weapon reaches. The plate is drawn turned to the viewer in every facing
## (a real banner is edge-on from the side) so the digit reads in all 8 rows and every frame: a dark plate with a
## gold 3 x 5 digit, 5 x 7 px at 1x (1 px strokes), 10 x 14 px on the hi-def sheet (2 px strokes). The mast is drawn
## only where nothing of the man is drawn already, so it passes behind him.
static func _ace_badge(cv, kt: Dictionary, J: Dictionary, R: Dictionary, Z: float) -> void:
	var hz: float = J.hz
	var lean: float = J.lean
	var hd: Vector3 = J.hd
	var s := int(maxf(1.0, roundf(Z)))
	var base := _p(R, Vector3(lean * 0.5 - 2.3, 0.0, hz + 4.8))   # pack top, between the shoulder blades
	var top := _p(R, Vector3(lean + 0.3 + hd.x, hd.y, hz + 9.6 + hd.z + 2.4))   # over the helmet (and a raised NVG)
	var pw := 5 * s
	var ph := 7 * s
	var x0 := int(roundf(base.x)) - pw / 2
	var y1 := int(floorf(minf(top.y, base.y))) - s   # plate bottom, a gap above the head
	var y0 := y1 - ph
	cv.team = false
	var img: Image = cv.img
	var mc := Color8(52, 52, 50)
	var bx := int(roundf(base.x))
	for y in range(y1, int(roundf(base.y)) + 1):   # the mast, behind the man
		for q in s:
			var x := bx - s / 2 + q
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and img.get_pixel(x, y).a < 0.5:
				cv.px(x, y, mc)
	cv.rect(x0, y0, pw, ph, Color8(26, 26, 28))
	if s > 1:   # hi-def: a lit top edge on the plate
		cv.rect(x0 + 1, y0, pw - 2, 1, Color8(70, 70, 72))
	_digit(cv, Vector2(x0 + pw / 2, y0 + ph / 2), int(kt.get("ace", 1)), Z)


## Fine detail (seams, snaps, laces, glints): drawn only at detail level dl > 1 (the hi-def sheet at true scale), so
## the 1x figure keeps clean shapes and the @2x sheet carries the detail.
static func _fl(cv, dl: float, a: Vector2, b: Vector2, c: Color) -> void:
	if dl > 1.0:
		cv.line_v(a, b, c)


static func _fp(cv, dl: float, x: int, y: int, c: Color) -> void:
	if dl > 1.0:
		cv.px(x, y, c)


static func _fr(cv, dl: float, x: int, y: int, w: int, h: int, c: Color) -> void:
	if dl > 1.0:
		cv.rect(x, y, w, h, c)


## Leg: trousers (thigh and shin), cargo pocket, knee pad with its strap, the boot (shaft, foot, heel, sole, laces),
## trouser bloused over the boot top, folds round the knee. The @2x sheet adds the pocket snap, the outer seam and
## the sole tread.
static func _leg(cv, kt: Dictionary, q: Dictionary, R: Dictionary, Z: float, hk: float, trou: Array, plate: Array, boot: Array, web: Array) -> void:
	var s: float = q.s
	var a := _p(R, q.a)
	var b := _p(R, q.b)
	var c := _p(R, q.c)
	var toe := _p(R, q.t)
	C.tube(cv, a, b, 1.08 * Z, trou)
	C.tube(cv, b, c.lerp(b, 0.15), 0.9 * Z, trou)
	var st := RI._hd_side(a, b)
	var tp := _p(R, (q.a as Vector3).lerp(q.b, 0.55) + Vector3(0, s * 0.9, 0))
	C.tube(cv, tp + Vector2(0, -0.45 * Z), tp + Vector2(0, 0.45 * Z), 0.6 * Z, _ramp(P.mul(kt.suit, 0.8)))   # cargo pocket
	_fl(cv, hk, tp + Vector2(-0.55 * Z, -0.5 * Z), tp + Vector2(0.55 * Z, -0.5 * Z), trou[0])                 # its flap
	if String(kt.weapon) == "pistol" and s > 0:   # drop-leg holster on the right thigh, pistol grip out of it
		var h3: Vector3 = (q.a as Vector3).lerp(q.b, 0.35) + Vector3(-0.2, 1.0, 0)
		var hp := _p(R, h3)
		C.tube(cv, hp + Vector2(0, -0.5 * Z), hp + Vector2(0, 0.8 * Z), 0.62 * Z, _ramp(Color8(30, 30, 30)))
		C.tube(cv, hp + Vector2(0, -0.6 * Z), hp + Vector2(-0.4 * Z, -1.3 * Z), 0.3 * Z, _ramp(GR.GUNM))
	_fl(cv, hk, b.lerp(a, 0.2) + st * 0.35 * Z, b.lerp(a, 0.34) - st * 0.25 * Z, trou[0])   # fold above the knee
	var kn := b + C.sdir(float(R.a)) * 0.25 * Z
	C.blob(cv, kn, 0.72 * Z, plate)                                                         # knee pad
	var sd := RI._hd_side(b, c)
	_fl(cv, hk, kn + sd * 0.7 * Z + Vector2(0, 0.45 * Z), kn - sd * 0.7 * Z + Vector2(0, 0.45 * Z), web[0])   # pad strap
	_fp(cv, hk, int(kn.x - 0.3 * Z), int(kn.y - 0.3 * Z), plate[4])
	if bool(kt.get("exo", false)):   # hard thigh plate and shin greave over a powered leg exoskeleton (TALOS / HULC)
		var gk := 1.18 if bool(kt.greave) else 1.0
		C.tube(cv, a.lerp(b, 0.15), a.lerp(b, 0.78), 1.0 * Z * gk, plate)
		C.tube(cv, b.lerp(c, 0.1), b.lerp(c, 0.72), 0.92 * Z * gk, plate)
		var ox := C.sdir(float(R.a) + PI / 2.0) * s * 1.0 * Z   # strut on the outside of the leg
		var ex: Array = _ramp(Color8(82, 86, 92))
		C.tube(cv, a + ox, b + ox, 0.26 * Z, ex)
		C.tube(cv, b + ox, c.lerp(b, 0.1) + ox, 0.26 * Z, ex)
		C.blob(cv, b + ox, 0.5 * Z, _ramp(Color8(66, 70, 76)))    # knee actuator
		C.blob(cv, a + ox, 0.55 * Z, _ramp(Color8(66, 70, 76)))   # hip actuator
		_fp(cv, hk, int(b.x + ox.x), int(b.y + ox.y), Color8(90, 210, 130))   # actuator status light
		_fl(cv, hk, a.lerp(b, 0.2) - st * 0.6 * Z, a.lerp(b, 0.7) - st * 0.6 * Z, plate[4])   # plate edge
		_fl(cv, hk, b.lerp(c, 0.15) - sd * 0.55 * Z, b.lerp(c, 0.65) - sd * 0.55 * Z, plate[4])
		if bool(kt.greave):   # warden: banded heavy greave
			_fl(cv, hk, b.lerp(c, 0.45) - sd * 0.9 * Z, b.lerp(c, 0.45) + sd * 0.9 * Z, BONE)
	# boot: shaft to above the ankle, then the foot, heel and sole
	var bt := c.lerp(b, 0.24)
	C.tube(cv, bt, c, 0.84 * Z, boot)
	C.tube(cv, c, toe, 0.72 * Z, boot)
	C.blob(cv, c + Vector2(0, 0.1 * Z), 0.8 * Z, boot)
	_fl(cv, hk, bt - sd * 0.95 * Z, bt + sd * 0.95 * Z, trou[1])                              # trouser bloused over the boot
	var dn := Vector2(0, 0.62 * Z)
	_fl(cv, hk, c + dn + Vector2(-0.6 * Z, 0), toe + dn * 0.8, boot[0])                        # sole
	var nl := 3 if hk > 1.0 else 2
	for i in nl:   # laces up the instep
		var lp := c.lerp(toe, 0.15 + 0.5 * i / float(nl)) + Vector2(0, -0.5 * Z)
		_fp(cv, hk, int(lp.x), int(lp.y), boot[4])
	var tc := toe + Vector2(0.1 * Z, -0.2 * Z)
	_fp(cv, hk, int(tc.x), int(tc.y), boot[3])                                                     # toe cap light
	if hk > 1.0:
		_fp(cv, hk, int(tp.x), int(tp.y - 0.3 * Z), trou[4])                                        # pocket snap
		_fl(cv, hk, a + st * 0.9 * Z * s, b + st * 0.75 * Z * s, trou[1])                       # outer seam
		for i in 4:   # sole tread
			var tr := c.lerp(toe, i / 3.0) + dn + Vector2(0, 0.5)
			_fp(cv, hk, int(tr.x), int(tr.y), boot[1])


## Arm: sleeve (upper arm with the team armband, forearm), elbow pad, cuff, glove (gauntlet and hand) with knuckles
## and the gap of the fingers round the grip. @2x adds the sleeve seam and the shoulder pocket.
static func _arm(cv, a: Vector2, e: Vector2, hp: Vector2, Z: float, hk: float, suit: Array, plate: Array, glove: Array, team: Array) -> void:
	C.tube(cv, a, e, 0.92 * Z, suit)
	C.blob(cv, a.lerp(e, 0.4), 0.98 * Z, team, true)   # team armband
	cv.team = false
	var ah := a.lerp(e, 0.4)
	var sa := RI._hd_side(a, e)
	_fl(cv, hk, ah + sa * 0.9 * Z + (e - a).normalized() * 0.5 * Z, ah - sa * 0.9 * Z + (e - a).normalized() * 0.5 * Z, suit[0])   # band edge
	C.tube(cv, e, hp, 0.8 * Z, suit)
	C.blob(cv, e, 0.6 * Z, plate)                                                           # elbow pad
	_fp(cv, hk, int(e.x - 0.25 * Z), int(e.y - 0.25 * Z), plate[4])
	var sd := RI._hd_side(e, hp)
	var cf := e.lerp(hp, 0.68)
	C.tube(cv, cf, hp, 0.74 * Z, glove)                                                     # glove gauntlet
	_fl(cv, hk, cf - sd * 0.8 * Z, cf + sd * 0.8 * Z, suit[0])                                # cuff
	C.blob(cv, hp, 0.76 * Z, glove)                                                         # hand
	var kn := hp + Vector2(-0.3 * Z, -0.35 * Z)
	_fp(cv, hk, int(kn.x), int(kn.y), glove[4])                                                   # knuckles
	_fp(cv, hk, int(kn.x) + 1, int(kn.y), glove[3])
	var fg := hp + Vector2(0.3 * Z, 0.3 * Z)
	_fp(cv, hk, int(fg.x), int(fg.y), glove[0])                                                   # finger gap
	if hk > 1.0:
		_fl(cv, hk, a + sa * 0.5 * Z, e + sa * 0.45 * Z, suit[1])                              # sleeve seam
		var pk := a.lerp(e, 0.18)
		_fr(cv, hk, int(pk.x - 0.4 * Z), int(pk.y - 0.3 * Z), int(0.8 * Z), int(0.6 * Z), suit[1])   # shoulder pocket
		_fl(cv, hk, e.lerp(hp, 0.35) - sd * 0.5 * Z, e.lerp(hp, 0.4) + sd * 0.5 * Z, suit[0])   # forearm fold


## Chest: plate carrier with three rifle-magazine pouches (flaps and snaps), an admin pouch above them, the
## shoulder straps, the cummerbund edge, and the soldier's chest band. Plain clothes: jacket front and shirt.
static func _chest(cv, kt: Dictionary, J: Dictionary, R: Dictionary, Z: float, hk: float, suit: Array, plate: Array, web: Array) -> void:
	var hz: float = J.hz
	var lean: float = J.lean
	var br: float = J.breath
	var yaw: float = J.yaw
	if String(kt.face) == "skin":   # plain clothes: jacket front with lapels and a lighter shirt
		C.tube(cv, _p(R, Vector3(lean * 0.7 + 1.0, 0, hz + 2.2)), _p(R, Vector3(lean * 0.9 + 1.0, 0, hz + 4.2 + br * 0.6)), 1.3 * Z, suit)
		var s0 := _p(R, Vector3(lean * 0.9 + 1.9, 0, hz + 3.4))
		var s1 := _p(R, Vector3(lean * 0.9 + 1.9, 0, hz + 4.6))
		C.tube(cv, s0, s1, 0.38 * Z, _ramp(Color8(110, 112, 116)))
		for s: float in [-1.0, 1.0]:   # lapels
			_fl(cv, hk, _p(R, Vector3(lean * 0.9 + 1.9, s * 0.8, hz + 4.6)), _p(R, Vector3(lean * 0.8 + 1.9, s * 0.2, hz + 2.8)), suit[0])
		var bt := _p(R, Vector3(lean * 0.8 + 2.0, 0.1, hz + 2.4))
		_fp(cv, hk, int(bt.x), int(bt.y), suit[4])   # button
		_band(cv, kt, R, lean, hz, yaw, Z)
		return
	var p0 := _p(R, Vector3(lean * 0.7 + 1.0, 0, hz + 2.0))
	var p1 := _p(R, Vector3(lean * 0.9 + 1.0, 0, hz + 4.3 + br * 0.6))
	C.tube(cv, p0, p1, (1.55 + br * 0.2) * Z, plate)
	for s: float in [-1.0, 1.0]:   # shoulder straps over the top of the plate
		var sh := RI._rot(Vector3(lean + 0.5, s * 1.8, hz + 4.9 + br * 0.8), yaw)
		C.tube(cv, _p(R, sh), _p(R, Vector3(lean * 0.85 + 1.6, s * 1.1, hz + 3.6)), 0.3 * Z, web)
		var cb := _p(R, Vector3(lean * 0.7 + 1.2, s * 1.9, hz + 2.2))   # cummerbund edge
		_fl(cv, hk, cb + Vector2(0, -0.7 * Z), cb + Vector2(0, 0.6 * Z), plate[0])
	if C.depth(float(R.a), 1.0, 0.0) > -0.45:   # front pouches are hidden when he faces away
		var ad0 := _p(R, Vector3(lean * 0.85 + 2.3, -0.9, hz + 3.5))
		var ad1 := _p(R, Vector3(lean * 0.85 + 2.3, 0.9, hz + 3.5))
		C.tube(cv, ad0, ad1, 0.45 * Z, _ramp(P.mul(kt.plate, 1.15)))   # admin pouch
		for r: float in [-1.2, 0.0, 1.2]:
			var m0 := _p(R, Vector3(lean * 0.72 + 2.4, r, hz + 2.75))
			var m1 := _p(R, Vector3(lean * 0.7 + 2.4, r, hz + 1.65))
			C.tube(cv, m0, m1, 0.5 * Z, web)                             # magazine pouch
			_fl(cv, hk, m0 + Vector2(-0.45 * Z, 0.15 * Z), m0 + Vector2(0.45 * Z, 0.15 * Z), web[0])   # flap edge
			_fp(cv, hk, int(m0.x), int(m0.y + 0.4 * Z), web[4])               # snap
			if hk > 1.0:
				_fl(cv, hk, m0 + Vector2(-0.25 * Z, -0.35 * Z), m0 + Vector2(0.25 * Z, -0.35 * Z), web[3])   # magazine tops
		if hk > 1.0:   # MOLLE rows across the plate, the admin pouch zip
			for i in 3:
				var ml := hz + 2.0 + i * 0.5
				var e0 := _p(R, Vector3(lean * 0.75 + 2.2, -1.6, ml))
				var e1 := _p(R, Vector3(lean * 0.75 + 2.2, 1.6, ml))
				for j in 6:
					var mp := e0.lerp(e1, j / 5.0)
					_fp(cv, hk, int(mp.x), int(mp.y), plate[0])
			_fl(cv, hk, ad0 + Vector2(0, -0.1 * Z), ad1 + Vector2(0, -0.1 * Z), plate[3])
	_band(cv, kt, R, lean, hz, yaw, Z)
	_marks(cv, kt, J, R, Z, hk)


## A white square with a red cross (medic patch) centred on p.
static func _medcross(cv, p: Vector2, Z: float) -> void:
	var r := int(maxf(1.0, roundf(1.0 * Z)))
	var t := int(maxf(1.0, roundf(0.7 * Z)))
	var x := int(p.x)
	var y := int(p.y)
	cv.rect(x - r, y - r, 2 * r + 1, 2 * r + 1, MEDW)
	cv.rect(x - r, y - t / 2, 2 * r + 1, t, MEDR)
	cv.rect(x - t / 2, y - r, t, 2 * r + 1, MEDR)


## The marks that tell the rbinf3 soldiers apart (old picture marks, g10_coalition.gd::_mark_cell): gold chip, medic
## cross, ace scar and numeral, Mk1 rivets, Mk2 bone trim, Mk3 cyan lace, sergeant shoulder nodes, recon waist band.
static func _marks(cv, kt: Dictionary, J: Dictionary, R: Dictionary, Z: float, hk: float) -> void:
	var mk: Array = kt.get("marks", [])
	if mk.is_empty():
		return
	var hz: float = J.hz
	var lean: float = J.lean
	var yaw: float = J.yaw
	var front := C.depth(float(R.a), 1.0, 0.0) > -0.45
	var u := int(maxf(1.0, Z))
	cv.team = false
	if "nodes" in mk:
		for s: float in [-1.0, 1.0]:
			C.blob(cv, _p(R, RI._rot(Vector3(lean, s * 2.6, hz + 5.6 + float(J.shrug)), yaw)), 0.45 * Z, _ramp(CYAN))
	if not front:
		return
	if "chip" in mk:
		var cp := _p(R, Vector3(lean * 0.1 + 1.9, -1.2, hz + 0.7))
		cv.rect(int(cp.x), int(cp.y), u, u, GOLD)
	if "cross" in mk:
		_medcross(cv, _p(R, Vector3(lean * 0.85 + 2.5, 0.6, hz + 3.5)), Z)
	if "scar" in mk:   # ace heraldry scar across the chest plate
		var s0 := _p(R, Vector3(lean * 0.9 + 2.5, -1.4, hz + 4.2))
		var s1 := _p(R, Vector3(lean * 0.75 + 2.5, 1.2, hz + 2.0))
		cv.line_v(s0, s1, SCAR)
		if hk > 1.0:
			cv.line_v(s0 + Vector2(1, 0), s1 + Vector2(1, 0), Color8(150, 50, 36))
	# art12z: the ace number is no longer painted on the chest (the rifle hid half of it); see _ace_badge
	if "rivets" in mk:
		for i in 5:
			var rp := _p(R, Vector3(lean * 0.8 + 2.5, -1.4 + i * 0.7, hz + 3.0))
			cv.px(int(rp.x), int(rp.y), BONE)
	if "trim" in mk:
		cv.line_v(_p(R, Vector3(lean * 0.9 + 2.4, -1.5, hz + 4.2)), _p(R, Vector3(lean * 0.9 + 2.4, 1.5, hz + 4.2)), BONE)
	if "lace" in mk:
		cv.line_v(_p(R, Vector3(lean * 0.9 + 2.2, -1.3, hz + 4.6)), _p(R, Vector3(lean * 0.9 + 2.2, 1.3, hz + 4.6)), CYAN)
	if "collar" in mk:
		_fl(cv, hk, _p(R, Vector3(lean * 0.9 + 2.2, -1.3, hz + 4.6)), _p(R, Vector3(lean * 0.9 + 2.2, 1.3, hz + 4.6)), Color8(88, 94, 108))
	if "waist" in mk:
		cv.line_v(_p(R, Vector3(lean * 0.1 + 1.9, -1.8, hz + 0.9)), _p(R, Vector3(lean * 0.1 + 1.9, 1.8, hz + 0.9)), BONE)
	if "bracer" in mk:
		var lh: Vector3 = J.lh
		var bp := _p(R, lh + Vector3(-0.9, 0, 0.6))
		cv.rect(int(bp.x), int(bp.y), u, u, CYAN)


## The weapon from wb (stock / grip end) to wt (muzzle).
static func _gun(cv, kt: Dictionary, J: Dictionary, R: Dictionary, wb3: Vector3, wt3: Vector3, Z: float, flash: bool, hk: float) -> void:
	var wb := _p(R, wb3)
	var wt := _p(R, wt3)
	var d := (wt - wb).normalized() if wt.distance_to(wb) > 0.1 else Vector2(1, 0)
	var n := Vector2(-d.y, d.x)
	if n.y < 0.0:
		n = -n
	var gm: Array = _ramp(GR.GUNM)
	cv.team = false
	if String(kt.weapon) == "pistol":   # slide over the frame, grip and magazine base down from the rear, bore
		C.tube(cv, wb, wt, 0.36 * Z, gm)
		cv.line_v(wb - n * 0.3 * Z, wt - n * 0.3 * Z, RIM)                                   # slide top light (reads at 1x)
		if bool(kt.get("laser", false)):   # green laser under the frame; beam on the shot
			var lm := wb.lerp(wt, 0.7) + n * 0.4 * Z
			cv.px(int(lm.x), int(lm.y), LASER_G)
			if bool(kt.get("beam", false)):
				cv.line_v(lm + d * 1.0 * Z, lm + d * 7.0 * Z, Color(LASER_G.r, LASER_G.g, LASER_G.b, 0.7))
		var g0 := wb.lerp(wt, 0.12)
		C.tube(cv, g0, g0 + n * 1.0 * Z - d * 0.25 * Z, 0.3 * Z, _ramp(Color8(34, 34, 36)))
		cv.px(int(wt.x), int(wt.y), gm[0])
		if hk > 1.0:   # slide serrations
			for i in 3:
				var sp := wb.lerp(wt, 0.08 + i * 0.07) - n * 0.15 * Z
				cv.px(int(sp.x), int(sp.y), gm[0])
		if flash:
			C.blob(cv, wt + d * 1.2 * Z, 0.8 * Z, [GR.FLASH_O, GR.FLASH_O, GR.FLASH, GR.FLASH, GR.FLASH])
		return
	if J.has("rpg"):
		var tube: Array = _ramp(OLIVE)
		C.tube(cv, wb, wt, 0.6 * Z, tube)
		cv.line_v(wb - n * 0.5 * Z, wt - n * 0.5 * Z, Color8(140, 148, 112))   # lit top edge of the tube (reads at 1x)
		C.tube(cv, wb.lerp(wt, 0.36), wb.lerp(wt, 0.5), 0.76 * Z, _ramp(GR.WOOD))   # heat guard
		cv.line_v(wb.lerp(wt, 0.36) - n * 0.4 * Z, wb.lerp(wt, 0.5) - n * 0.4 * Z, _ramp(GR.WOOD)[4])
		C.tube(cv, wb.lerp(wt, 0.42), wb.lerp(wt, 0.42) + n * 1.2 * Z, 0.3 * Z, gm)  # grip
		C.tube(cv, wb.lerp(wt, 0.32), wb.lerp(wt, 0.32) + n * 0.9 * Z, 0.24 * Z, gm)  # rear grip
		C.tube(cv, wb.lerp(wt, 0.58), wb.lerp(wt, 0.58) - n * 0.9 * Z, 0.34 * Z, gm)    # optic
		var ol := wb.lerp(wt, 0.6) - n * 0.9 * Z
		cv.px(int(ol.x), int(ol.y), Color8(150, 210, 255))
		C.blob(cv, wb, 0.85 * Z, gm)                                                  # venturi bell
		cv.px(int(wb.x), int(wb.y), Color8(16, 16, 18))
		var fx := String(J.fx)
		if fx in ["rpg_armed", "rpg_load"] or fx == "":
			var hb := wt + d * (0.3 if fx != "rpg_load" else 3.5) * Z
			if fx == "rpg_load":
				hb = _p(R, J.lh) + d * 1.4 * Z
			C.tube(cv, hb, hb + d * 1.2 * Z, 0.5 * Z, _ramp(WARHEAD))
			C.blob(cv, hb + d * 1.8 * Z, 1.05 * Z, _ramp(WARHEAD))
			C.tube(cv, hb + d * 2.4 * Z, hb + d * 3.2 * Z, 0.4 * Z, _ramp(WARHEAD))
			var tip := hb + d * 3.3 * Z
			cv.px(int(tip.x), int(tip.y), Color8(150, 150, 120))
		return
	_rifle(cv, kt, wb, wt, d, n, flash, Z, hk)


## Carbine / rifle / marksman rifle: stock with butt pad, receiver, pistol grip and trigger guard, curved magazine,
## railed handguard, barrel with front sight and muzzle device, optic with a lens glint (marksman: long scope and
## folded bipod), optional suppressor. @2x adds the ejection port, rail slots, the sling and the lit top edge.
static func _rifle(cv, kt: Dictionary, wb: Vector2, wt: Vector2, d: Vector2, n: Vector2, flash: bool, Z: float, hk: float) -> void:
	var w := String(kt.weapon)
	var dmr := w == "dmr"
	var poly: Array = _ramp(GR.POLY if w != "carbine" else Color8(50, 52, 54))
	var met: Array = _ramp(GR.METAL)
	var gm: Array = _ramp(GR.GUNM)
	C.tube(cv, wb.lerp(wt, 0.05), wb.lerp(wt, 0.21), 0.5 * Z, poly)                     # stock
	C.tube(cv, wb - n * 0.4 * Z, wb + n * 0.6 * Z, 0.3 * Z, gm)                            # butt pad
	C.tube(cv, wb.lerp(wt, 0.2), wb.lerp(wt, 0.5), 0.52 * Z, met)                          # receiver
	var g0 := wb.lerp(wt, 0.3)
	C.tube(cv, g0 + n * 0.3 * Z, g0 + n * 1.25 * Z - d * 0.3 * Z, 0.3 * Z, poly)           # pistol grip
	cv.line_v(g0 + n * 0.65 * Z + d * 0.3 * Z, g0 + n * 0.65 * Z + d * 0.9 * Z, gm[0])     # trigger guard
	var m0 := wb.lerp(wt, 0.43) + n * 0.35 * Z
	var m1 := m0 + n * 1.0 * Z + d * 0.15 * Z
	var m2 := m1 + n * 0.65 * Z + d * 0.4 * Z
	C.tube(cv, m0, m1, 0.36 * Z, gm)                                                       # magazine
	C.tube(cv, m1, m2, 0.36 * Z, gm)
	cv.line_v(m2 - d * 0.35 * Z, m2 + d * 0.35 * Z, gm[0])                                 # base plate
	C.tube(cv, wb.lerp(wt, 0.5), wb.lerp(wt, 0.8), 0.46 * Z, gm)                           # handguard
	C.tube(cv, wb.lerp(wt, 0.8), wt, 0.22 * Z, met)                                        # barrel
	cv.line_v(wb.lerp(wt, 0.79) - n * 0.3 * Z, wb.lerp(wt, 0.79) - n * 0.85 * Z, gm[1])    # front sight
	C.tube(cv, wt - d * 0.55 * Z, wt, 0.32 * Z, gm)                                        # muzzle device
	var tip := wt
	if bool(kt.get("suppressor", false)):
		C.tube(cv, wt, wt + d * 1.7 * Z, 0.42 * Z, gm)
		tip = wt + d * 1.7 * Z
	cv.px(int(tip.x), int(tip.y), gm[0])                                                   # bore
	cv.line_v(wb.lerp(wt, 0.05) - n * 0.45 * Z, tip - n * 0.2 * Z, RIM)                     # lit top edge: reads at 1x
	cv.px(int(m2.x), int(m2.y), RIM)                                                       # magazine base catches the light
	if bool(kt.get("laser", false)):   # aiming laser on the right rail, green beam while aiming the shot
		var lm := wb.lerp(wt, 0.7) + n * 0.5 * Z
		C.tube(cv, lm - d * 0.4 * Z, lm + d * 0.4 * Z, 0.3 * Z, gm)
		cv.px(int(lm.x + d.x * 0.5 * Z), int(lm.y + d.y * 0.5 * Z), LASER_G)
		if bool(kt.get("beam", false)):
			cv.line_v(lm + d * 1.0 * Z, lm + d * 9.0 * Z, Color(LASER_G.r, LASER_G.g, LASER_G.b, 0.7))
	var os :=wb.lerp(wt, 0.24 if dmr else 0.31) - n * (1.0 if dmr else 0.92) * Z
	var oe := wb.lerp(wt, 0.56 if dmr else 0.46) - n * (1.0 if dmr else 0.92) * Z
	cv.line_v(wb.lerp(wt, 0.36) - n * 0.5 * Z, oe.lerp(os, 0.5) + n * 0.3 * Z, gm[0])      # optic mount
	C.tube(cv, os, oe, (0.42 if dmr else 0.4) * Z, gm)                                     # optic
	if dmr:
		C.blob(cv, os, 0.52 * Z, gm)
		C.blob(cv, oe, 0.56 * Z, gm)
		C.tube(cv, wb.lerp(wt, 0.75) + n * 0.4 * Z, wb.lerp(wt, 0.6) + n * 0.6 * Z, 0.2 * Z, gm)   # folded bipod
	cv.px(int(oe.x), int(oe.y), Color8(150, 210, 255))                                     # lens glint
	if hk > 1.0:
		cv.px(int(oe.x) + 1, int(oe.y), Color8(90, 140, 190))
		cv.line_v(wb.lerp(wt, 0.22) - n * 0.42 * Z, wb.lerp(wt, 0.5) - n * 0.42 * Z, met[4])   # lit top edge
		cv.line_v(wb.lerp(wt, 0.32) - n * 0.05 * Z, wb.lerp(wt, 0.4) - n * 0.05 * Z, gm[0])    # ejection port
		for i in 5:   # rail slots
			var rs := wb.lerp(wt, 0.53 + i * 0.05) - n * 0.4 * Z
			cv.px(int(rs.x), int(rs.y), gm[3])
		var s0 := wb.lerp(wt, 0.12) + n * 0.5 * Z
		var s1 := wb.lerp(wt, 0.7) + n * 0.5 * Z
		var sm := s0.lerp(s1, 0.5) + n * 1.0 * Z
		cv.line_v(s0, sm, Color8(40, 40, 36))   # sling
		cv.line_v(sm, s1, Color8(40, 40, 36))
	if flash:
		var m := tip + d * 1.6 * Z
		C.blob(cv, m, 1.1 * Z, [GR.FLASH_O, GR.FLASH_O, GR.FLASH, GR.FLASH, GR.FLASH])
		if d.y > -0.5:   # the flame tongue, left off when the muzzle points up the screen (row 5) so it stays in the cell
			cv.line_v(m, m + d * 2.2 * Z, GR.FLASH)


## A diagonal chest band in the soldier's own colours (dashed), sampled from the old picture.
static func _band(cv, kt: Dictionary, R: Dictionary, lean: float, hz: float, yaw: float, Z: float) -> void:
	var bc: Array = kt.band
	if bc.is_empty() or C.depth(float(R.a), 1.0, 0.0) < -0.5:
		return
	var a3 := RI._rot(Vector3(lean * 0.9 + 1.9, -2.0, hz + 4.6), yaw)
	var b3 := RI._rot(Vector3(lean * 0.7 + 2.1, 1.9, hz + 1.4), yaw)
	var n := int(8 * Z)
	for i in n:
		var t0 := i / float(n)
		var t1 := (i + 1) / float(n)
		C.tube(cv, _p(R, a3.lerp(b3, t0)), _p(R, a3.lerp(b3, t1)), 0.42 * Z, _ramp(bc[(i / int(maxf(1.0, Z))) % 2]))


## Head: neck, head, face (balaclava with an eye slot and eyes, or a bare face with brows and mouth), head gear, comms
## headset, and the NVG on its mount (up on the helmet, down over the eyes in the _nvg_down frames).
static func _head(cv, kt: Dictionary, J: Dictionary, R: Dictionary, Z: float, hk: float) -> void:
	var hz: float = J.hz
	var lean: float = J.lean
	var br: float = J.breath
	var hd: Vector3 = J.hd
	var a: float = R.a
	var fwd := C.sdir(a)
	var side := C.sdir(a + PI / 2.0)
	var dep := C.depth(a, 1.0, 0.0)
	var front := dep > -0.35
	var skin := String(kt.face) == "skin"
	var mask: Array = _ramp(MASKC)
	C.blob(cv, _p(R, Vector3(lean + 0.1 + hd.x * 0.4, hd.y * 0.4, hz + 5.7 + br * 0.6)), 0.85 * Z, mask)   # neck
	var hc := _p(R, Vector3(lean + 0.3 + hd.x, hd.y, hz + 7.6 + br + hd.z))
	C.blob(cv, hc, 1.95 * Z, _ramp(SKIN) if skin else mask)
	if skin:   # hair at the back and sides under the hat
		C.blob(cv, hc - fwd * 0.9 * Z + Vector2(0, -0.4 * Z), 1.5 * Z, _ramp(Color8(40, 34, 30)))
	if front and String(kt.hat) != "exo":   # the face (the exo helmet is sealed)
		var fc := hc + fwd * 1.0 * Z + Vector2(0, 0.35 * Z)
		var ey := fc + Vector2(0, -0.55 * Z)
		if skin:
			C.blob(cv, fc, 1.0 * Z, _ramp(SKIN))
			_fl(cv, hk, ey - side * 0.6 * Z + Vector2(0, -0.3 * Z), ey + side * 0.6 * Z + Vector2(0, -0.3 * Z), Color8(70, 50, 40))   # brows
			for s: float in [-1.0, 1.0]:
				var e := ey + side * s * 0.4 * Z
				_fp(cv, hk, int(e.x), int(e.y), Color8(30, 24, 22))
			var mo := fc + Vector2(0, 0.55 * Z)
			_fl(cv, hk, mo - side * 0.25 * Z, mo + side * 0.25 * Z, Color8(110, 70, 60))   # mouth
		else:
			C.blob(cv, fc, 1.0 * Z, _ramp(Color8(40, 41, 44)))   # balaclava over the face
			if not bool(kt.nvg_down):
				C.tube(cv, ey - side * 0.62 * Z, ey + side * 0.62 * Z, 0.3 * Z, _ramp(SKIN))   # eye slot
				for s: float in [-1.0, 1.0]:
					var e := ey + side * s * 0.33 * Z
					_fp(cv, hk, int(e.x), int(e.y), Color8(24, 22, 22))
				if hk > 1.0:   # knit seam down the nose
					_fl(cv, hk, fc + Vector2(0, -0.2 * Z), fc + Vector2(0, 0.6 * Z), Color8(30, 31, 34))
	var helm: Array = _ramp(kt.helm)
	match String(kt.hat):
		"exo":      # sealed exo-suit helmet: shell, chin guard, dark face shield with the visor glow, crest by rank
			C.blob(cv, hc + Vector2(0, -0.4 * Z), 2.05 * Z, helm)
			C.blob(cv, hc + fwd * 0.6 * Z + Vector2(0, 0.95 * Z), 1.15 * Z, _ramp(P.mul(kt.helm, 0.85)))
			if front:
				var vy := hc + fwd * 1.15 * Z + Vector2(0, -0.25 * Z)
				C.tube(cv, vy - side * 1.0 * Z, vy + side * 1.0 * Z, 0.42 * Z, _ramp(Color8(18, 20, 22)))
				if not bool(kt.nvg_down):
					cv.px(int(vy.x), int(vy.y), kt.visor)
					if hk > 1.0:
						cv.line_v(vy - side * 0.7 * Z, vy + side * 0.7 * Z, P.mul(kt.visor, 0.75))
						cv.px(int(vy.x), int(vy.y), kt.visor)
			var hl := hc + Vector2(-0.8 * Z, -1.8 * Z)
			_fp(cv, hk, int(hl.x), int(hl.y), helm[4])
			_fl(cv, hk, hc - side * 1.9 * Z + Vector2(0, 0.2 * Z), hc - fwd * 1.2 * Z + Vector2(0, 0.6 * Z), helm[0])   # shell seam
			var ac := _ramp(Color8(70, 74, 80))
			match String(kt.crest):
				"fin":     # ace: a low crest fin front to back
					C.tube(cv, hc - fwd * 1.2 * Z + Vector2(0, -2.1 * Z), hc + fwd * 0.9 * Z + Vector2(0, -2.3 * Z), 0.4 * Z, ac)
				"horns":   # ace: two swept sensor horns
					for s: float in [-1.0, 1.0]:
						C.tube(cv, hc + side * s * 1.3 * Z + Vector2(0, -1.5 * Z), hc + side * s * 1.7 * Z - fwd * 0.8 * Z + Vector2(0, -3.0 * Z), 0.3 * Z, ac)
				"antennas":   # judge: antenna crown with cyan tips
					for s: float in [-1.0, 1.0]:
						var tp := hc + side * s * 1.0 * Z - fwd * 0.4 * Z + Vector2(0, -3.8 * Z)
						_rod(cv, Z, hc + side * s * 1.0 * Z - fwd * 0.4 * Z + Vector2(0, -1.6 * Z), tp, Color8(88, 94, 108))
						cv.px(int(tp.x), int(tp.y), CYAN)
				"sensor":  # recon: long-range sensor block on the right of the helmet
					C.tube(cv, hc + side * 1.9 * Z + Vector2(0, -0.6 * Z), hc + side * 1.9 * Z + fwd * 1.0 * Z + Vector2(0, -0.6 * Z), 0.45 * Z, ac)
		"patrolcap":   # officer's patrol cap, peak forward, gold rank pip
			C.tube(cv, hc - side * 1.6 * Z + Vector2(0, -1.0 * Z), hc + side * 1.6 * Z + Vector2(0, -1.0 * Z), 1.05 * Z, _ramp(Color8(46, 48, 46)))
			C.tube(cv, hc + Vector2(0, -1.3 * Z), hc + Vector2(0, -2.2 * Z), 1.5 * Z, _ramp(Color8(50, 52, 50)))
			C.tube(cv, hc + fwd * 0.6 * Z + Vector2(0, -0.8 * Z), hc + fwd * 2.2 * Z + Vector2(0, -0.6 * Z), 0.45 * Z, _ramp(Color8(38, 40, 38)))
			if front:
				var gp := hc + fwd * 1.3 * Z + Vector2(0, -1.6 * Z)
				cv.px(int(gp.x), int(gp.y), GOLD)
		"helmet":   # high-cut ballistic helmet: shell, cut-away rim over the ears, side rails, cover seam, light
			C.blob(cv, hc + Vector2(0, -0.55 * Z), 1.95 * Z, helm)
			var rim0 := hc - side * 1.9 * Z + Vector2(0, -0.1 * Z)
			var rim1 := hc + side * 1.9 * Z + Vector2(0, -0.1 * Z)
			C.tube(cv, rim0, rim1, 0.36 * Z, _ramp(P.mul(kt.helm, 0.7)))
			for s: float in [-1.0, 1.0]:   # accessory rails on the sides
				var rc := hc + side * s * 1.75 * Z + Vector2(0, -0.75 * Z)
				C.tube(cv, rc - fwd * 0.7 * Z, rc + fwd * 0.7 * Z, 0.24 * Z, _ramp(Color8(56, 58, 62)))
			var hl := hc + Vector2(-0.8 * Z, -1.7 * Z)
			_fp(cv, hk, int(hl.x), int(hl.y), helm[4])
			_fp(cv, hk, int(hl.x) + 1, int(hl.y), helm[3])
			_fl(cv, hk, hc + Vector2(-0.4 * Z, 0.9 * Z) - fwd * 0.5 * Z, hc + Vector2(0.3 * Z, 1.7 * Z), helm[0])   # chin strap
			if hk > 1.0:   # loop-pile patch on the crown, rail bolts
				var pt := hc - fwd * 0.6 * Z + Vector2(0, -2.0 * Z)
				_fr(cv, hk, int(pt.x - 0.4 * Z), int(pt.y), int(0.8 * Z), int(0.4 * Z), helm[1])
				for s: float in [-1.0, 1.0]:
					var rb := hc + side * s * 1.75 * Z + Vector2(0, -0.75 * Z)
					_fp(cv, hk, int(rb.x), int(rb.y), Color8(110, 112, 116))
		"hood":     # hood drawn up over a cap, drawstring
			var hoodc: Array = _ramp(P.mul(kt.suit, 1.1))
			C.blob(cv, hc + Vector2(0, -0.35 * Z) - fwd * 0.3 * Z, 2.2 * Z, hoodc)
			C.blob(cv, hc - fwd * 1.6 * Z + Vector2(0, 0.8 * Z), 0.9 * Z, hoodc)
			if front:
				var op := hc + fwd * 1.2 * Z + Vector2(0, 0.1 * Z)
				_fl(cv, hk, op - side * 1.2 * Z + Vector2(0, -0.9 * Z), op - side * 1.1 * Z + Vector2(0, 0.9 * Z), hoodc[0])   # hood opening
				_fl(cv, hk, op + side * 1.2 * Z + Vector2(0, -0.9 * Z), op + side * 1.1 * Z + Vector2(0, 0.9 * Z), hoodc[0])
			_fl(cv, hk, hc + side * 0.4 * Z + Vector2(0, 1.6 * Z), hc + side * 0.5 * Z + Vector2(0, 2.6 * Z), hoodc[4])   # drawstring
		"fringe":   # sniper veil: hood with burlap fringe hanging round the face and shoulders
			C.blob(cv, hc + Vector2(0, -0.4 * Z), 2.2 * Z, _ramp(Color8(70, 70, 56)))
			var nf := 13 if hk > 1.0 else 9
			for i in nf:
				var t := (i / float(nf - 1)) * 2.0 - 1.0
				var root := hc + side * t * 2.0 * Z - fwd * 0.4 * Z + Vector2(0, -0.6 * Z + absf(t) * 0.8 * Z)
				if front and absf(t) < 0.4:
					continue
				var col: Color = [TAN, LEAF_D, Color8(90, 96, 70)][i % 3]
				C.tube(cv, root, root + Vector2(0.2 * t * Z, (2.0 + 0.8 * float(i % 3)) * Z), 0.22 * Z, [P.mul(col, 0.7), P.mul(col, 0.85), col, col, P.mul(col, 1.15)])
		"brim":     # brimmed fedora-style hat with a band
			var hat: Array = _ramp(Color8(30, 30, 32))
			C.tube(cv, hc - side * 2.9 * Z - fwd * 0.6 * Z + Vector2(0, -0.9 * Z), hc + side * 2.9 * Z + fwd * 0.6 * Z + Vector2(0, -0.9 * Z), 0.55 * Z, hat)
			C.tube(cv, hc - side * 2.6 * Z + fwd * 1.4 * Z + Vector2(0, -0.9 * Z), hc + side * 2.6 * Z - fwd * 1.4 * Z + Vector2(0, -0.9 * Z), 0.5 * Z, hat)
			C.tube(cv, hc + Vector2(0, -1.4 * Z), hc + Vector2(0, -2.4 * Z), 1.4 * Z, _ramp(Color8(34, 34, 36)))
			C.tube(cv, hc - side * 1.4 * Z + Vector2(0, -1.4 * Z), hc + side * 1.4 * Z + Vector2(0, -1.4 * Z), 0.3 * Z, _ramp(Color8(70, 30, 28)))   # band
			_fl(cv, hk, hc + Vector2(-0.4 * Z, -3.0 * Z), hc + Vector2(0.4 * Z, -3.0 * Z), hat[0])   # crown crease
		"flatcap":  # flat cap, peak forward
			C.tube(cv, hc - side * 1.5 * Z + Vector2(0, -1.0 * Z), hc + side * 1.5 * Z + Vector2(0, -1.0 * Z), 0.95 * Z, _ramp(Color8(58, 56, 52)))
			C.tube(cv, hc + Vector2(0, -0.9 * Z), hc + fwd * 2.1 * Z + Vector2(0, -0.7 * Z), 0.5 * Z, _ramp(Color8(50, 48, 44)))
			if hk > 1.0:
				_fl(cv, hk, hc - side * 1.2 * Z + Vector2(0, -1.4 * Z), hc + side * 1.2 * Z + Vector2(0, -1.4 * Z), Color8(72, 70, 64))   # tweed fleck
		"ballcap":  # ball cap with the peak forward, a comms headset over it
			var cap: Array = _ramp(Color8(96, 88, 66))
			C.blob(cv, hc + Vector2(0, -0.8 * Z), 1.9 * Z, cap)
			C.tube(cv, hc + Vector2(0, -0.7 * Z), hc + fwd * 2.4 * Z + Vector2(0, -0.4 * Z), 0.5 * Z, _ramp(Color8(86, 80, 60)))
			_fl(cv, hk, hc - side * 1.6 * Z + Vector2(0, -1.0 * Z), hc + side * 1.6 * Z + Vector2(0, -1.0 * Z), cap[1])   # crown seam
			var bt := hc + Vector2(0, -2.6 * Z)
			_fp(cv, hk, int(bt.x), int(bt.y), cap[4])   # cap button
			_fl(cv, hk, hc - side * 1.85 * Z + Vector2(0, -0.2 * Z), hc + side * 1.85 * Z + Vector2(0, -0.2 * Z), Color8(36, 36, 36))   # headset band
	if String(kt.hat) in ["helmet", "ballcap", "hood"]:   # comms headset cups, boom mic on the left
		for s: float in [-1.0, 1.0]:
			if C.depth(a, 0.0, s) < -0.6:
				continue
			C.blob(cv, hc + side * s * 1.75 * Z + Vector2(0, 0.25 * Z), 0.58 * Z, _ramp(Color8(40, 40, 42)))
		if front and C.depth(a, 0.0, -1.0) > -0.6:
			var mc := hc - side * 1.7 * Z + Vector2(0, 0.6 * Z)
			_fl(cv, hk, mc, mc + fwd * 1.3 * Z + Vector2(0, 0.5 * Z), Color8(30, 30, 32))
	if String(kt.back) == "leaf":   # leaf cover tufts on the hood
		for i in 4:
			var t := i / 3.0 * 2.0 - 1.0
			C.blob(cv, hc + side * t * 1.5 * Z + Vector2(0, (-1.6 + absf(t) * 0.6) * Z) - fwd * 0.3 * Z, 0.75 * Z, _ramp(LEAF if i % 2 == 0 else LEAF_D))
	if bool(kt.get("quad", false)):
		_quad_nvg(cv, kt, hc, fwd, side, Z, hk)
	elif bool(kt.nvg) and (bool(kt.nvg_down) or not skin):   # plain clothes: a goggle on a head strap, worn only when down
		GR._nvg_goggles(cv, R, kt, hc + Vector2(0, -0.2 * Z), fwd, side)


## Four-tube panoramic NVG (GPNVG-18 type) on the exo helmet: up on the mount over the brow, or down over the face
## shield with four green-lit tubes; battery pack on the back of the helmet.
static func _quad_nvg(cv, kt: Dictionary, hc: Vector2, fwd: Vector2, side: Vector2, Z: float, hk: float) -> void:
	C.blob(cv, hc - fwd * 1.6 * Z + Vector2(0, -0.7 * Z), 0.6 * Z, _ramp(Color8(44, 46, 50)))   # battery pack
	var mount := hc + Vector2(0, -1.45 * Z) + fwd * 0.3 * Z
	C.blob(cv, mount, 0.45 * Z, _ramp(Color8(52, 54, 58)))
	var lens: Array = [-1.05, -0.38, 0.38, 1.05]
	if bool(kt.nvg_down):
		var g := hc + fwd * 1.7 * Z + Vector2(0, -0.2 * Z)
		C.tube(cv, mount, g, 0.2 * Z, _ramp(GR.GUNM))
		C.tube(cv, g - side * 1.3 * Z, g + side * 1.3 * Z, 0.58 * Z, _ramp(Color8(30, 32, 34)))
		for t: float in lens:
			var lp := g + side * t * Z + fwd * 0.2 * Z
			C.blob(cv, lp, 0.34 * Z, _ramp(Color8(24, 38, 26)))
			cv.px(int(lp.x), int(lp.y), Color8(70, 235, 110))
	else:
		var g := mount + Vector2(0, -0.9 * Z) - fwd * 0.2 * Z
		C.tube(cv, mount, g, 0.22 * Z, _ramp(Color8(56, 58, 62)))
		C.tube(cv, g - side * 1.3 * Z, g + side * 1.3 * Z, 0.6 * Z, _ramp(Color8(70, 72, 78)))
		for t: float in lens:
			var lp := g + side * t * Z + fwd * 0.3 * Z
			C.blob(cv, lp, 0.3 * Z, _ramp(Color8(32, 36, 32)))
		_fl(cv, hk, g - side * 1.2 * Z + Vector2(0, -0.45 * Z), g + side * 1.2 * Z + Vector2(0, -0.45 * Z), Color8(104, 108, 116))


## A rod (pole, leg, handle, strap) that scales with the figure.
static func _rod(cv, Z: float, a: Vector2, b: Vector2, c: Color) -> void:
	C.tube(cv, a, b, 0.2 * Z, [P.mul(c, 0.6), P.mul(c, 0.8), c, P.mul(c, 1.15), P.mul(c, 1.3)])


## Back gear, carried by the torso (lean, hip height, tilt).
static func _back(cv, kt: Dictionary, J: Dictionary, R: Dictionary, Z: float) -> void:
	var hz: float = J.hz
	var lean: float = J.lean
	var bx := lean * 0.5 - 2.3
	var f := String(J.f)
	cv.team = false
	match String(kt.back):
		"small":
			var pk: Array = _ramp(Color8(44, 46, 46))
			var t0 := _p(R, Vector3(bx + 0.2, 0, hz + 4.6))
			C.tube(cv, _p(R, Vector3(bx + 0.2, 0, hz + 1.8)), t0, 1.55 * Z, pk)
			C.blob(cv, _p(R, Vector3(bx - 0.6, 0, hz + 2.4)), 0.8 * Z, pk)   # back pouch
			_fl(cv, Z / C.FIG_S, t0 + Vector2(-1.2 * Z, 0.3 * Z), t0 + Vector2(1.2 * Z, 0.3 * Z), pk[0])   # lid edge
			for zz: float in [2.6, 3.8]:   # compression straps
				var c0 := _p(R, Vector3(bx - 0.4, -1.2, hz + zz))
				_fl(cv, Z / C.FIG_S, c0, _p(R, Vector3(bx - 0.4, 1.2, hz + zz)), pk[3])
		"leaf":   # leaf cape: clumps of foliage over shoulders and back
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			for i in 14:
				var r := rng.randf_range(-2.6, 2.6)
				var z := rng.randf_range(0.6, 5.4)
				C.blob(cv, _p(R, Vector3(bx + 0.3 + rng.randf_range(-0.4, 0.4), r, hz + z)), rng.randf_range(0.8, 1.2) * Z, _ramp(LEAF if i % 3 else LEAF_D))
		"tripod":   # frame pack with a folded sensor tripod: legs below the pack, head above
			var fr: Array = _ramp(Color8(58, 62, 70))
			C.tube(cv, _p(R, Vector3(bx, 0, hz + 0.6)), _p(R, Vector3(bx, 0, hz + 7.0)), 1.7 * Z, fr)
			for s: float in [-1.0, 0.0, 1.0]:
				_rod(cv, Z, _p(R, Vector3(bx - 0.6, s * 1.1, hz + 1.0)), _p(R, Vector3(bx - 0.9, s * 2.2, hz - 3.4)), STEEL)
			C.blob(cv, _p(R, Vector3(bx - 0.3, 0, hz + 7.6)), 0.9 * Z, _ramp(Color8(80, 84, 92)))
			var l := _p(R, Vector3(bx - 0.6, 0, hz + 7.9))
			_rod(cv, Z, l, l, BLUE)
		"rpg":    # RPG-7 slung across the back (when it is not in the hands), warhead up, a rocket pack
			C.tube(cv, _p(R, Vector3(bx, 0, hz + 1.6)), _p(R, Vector3(bx, 0, hz + 4.4)), 1.5 * Z, _ramp(Color8(70, 74, 56)))
			if not J.has("rpg"):
				var a := _p(R, Vector3(bx - 0.9, 1.6, hz - 1.2))
				var b := _p(R, Vector3(bx - 0.9, -1.4, hz + 8.0))
				C.tube(cv, a, b, 0.6 * Z, _ramp(OLIVE))
				var d := (b - a).normalized()
				C.tube(cv, a.lerp(b, 0.4), a.lerp(b, 0.55), 0.75 * Z, _ramp(GR.WOOD))
				C.blob(cv, b + d * 1.4 * Z, 1.0 * Z, _ramp(WARHEAD))
				C.tube(cv, b + d * 2.0 * Z, b + d * 2.8 * Z, 0.4 * Z, _ramp(WARHEAD))
			else:   # the carbine slung on the back while the tube is shouldered
				_rod(cv, Z, _p(R, Vector3(bx - 0.9, 1.5, hz + 6.0)), _p(R, Vector3(bx - 0.9, -1.2, hz - 0.6)), GR.GUNM)
		"shovel":   # entrenching tool strapped to the pack, blade up
			C.tube(cv, _p(R, Vector3(bx, 0, hz + 1.4)), _p(R, Vector3(bx, 0, hz + 4.4)), 1.5 * Z, _ramp(Color8(70, 66, 52)))
			_rod(cv, Z, _p(R, Vector3(bx - 0.8, 0.6, hz + 0.4)), _p(R, Vector3(bx - 0.8, 0.6, hz + 7.4)), _ramp(GR.WOOD)[2])
			C.tube(cv, _p(R, Vector3(bx - 0.8, 0.6, hz + 7.0)), _p(R, Vector3(bx - 0.8, 0.6, hz + 8.8)), 0.8 * Z, _ramp(Color8(96, 100, 88)))
		"shield":   # folded ballistic shield slung on the back, view port
			var sa := _p(R, Vector3(bx - 0.5, 0, hz - 0.4))
			var sb := _p(R, Vector3(bx - 0.5, 0, hz + 6.2))
			C.tube(cv, sa, sb, 2.5 * Z, _ramp(Color8(54, 58, 64)))
			var vp := _p(R, Vector3(bx - 1.0, 0, hz + 5.0))
			if C.depth(float(R.a), 1.0, 0.0) < 0.3:
				_rod(cv, Z, vp - C.sdir(float(R.a) + PI / 2.0) * Z, vp + C.sdir(float(R.a) + PI / 2.0) * Z, Color8(120, 150, 170))
		"rope":   # coiled climbing rope over the pack, grapnel tines above the shoulder
			C.tube(cv, _p(R, Vector3(bx + 0.2, 0, hz + 1.8)), _p(R, Vector3(bx + 0.2, 0, hz + 4.4)), 1.4 * Z, _ramp(Color8(44, 46, 46)))
			for i in 10:
				var t := TAU * i / 10.0
				var t2 := TAU * (i + 1) / 10.0
				C.tube(cv, _p(R, Vector3(bx - 0.5, cos(t) * 1.8, hz + 3.0 + sin(t) * 1.8)), _p(R, Vector3(bx - 0.5, cos(t2) * 1.8, hz + 3.0 + sin(t2) * 1.8)), 0.45 * Z, _ramp(TAN))
			var g := Vector3(bx - 0.3, -1.4, hz + 6.6)
			_rod(cv, Z, _p(R, g + Vector3(0, 0, -2.0)), _p(R, g + Vector3(0, 0, 1.2)), STEEL)
			for s: float in [-1.0, 1.0]:
				_rod(cv, Z, _p(R, g + Vector3(0, 0, 1.2)), _p(R, g + Vector3(0, s * 1.0, 0.4)), STEEL)
		"ram":    # breaching ram on the pack, handles out
			C.tube(cv, _p(R, Vector3(bx + 0.2, 0, hz + 1.8)), _p(R, Vector3(bx + 0.2, 0, hz + 4.6)), 1.5 * Z, _ramp(Color8(44, 46, 46)))
			C.tube(cv, _p(R, Vector3(bx - 0.9, 0, hz - 0.2)), _p(R, Vector3(bx - 0.9, 0, hz + 6.8)), 0.95 * Z, _ramp(Color8(70, 72, 76)))
			C.blob(cv, _p(R, Vector3(bx - 0.9, 0, hz + 6.9)), 1.05 * Z, _ramp(RED))
		"ruck":   # tan rucksack, sleeping roll strapped across the top
			C.tube(cv, _p(R, Vector3(bx - 0.1, 0, hz + 0.8)), _p(R, Vector3(bx - 0.1, 0, hz + 4.8)), 1.95 * Z, _ramp(TAN))
			C.tube(cv, _p(R, Vector3(bx - 0.3, -2.0, hz + 5.8)), _p(R, Vector3(bx - 0.3, 2.0, hz + 5.8)), 0.9 * Z, _ramp(Color8(86, 92, 72)))
			C.blob(cv, _p(R, Vector3(bx - 1.6, 0, hz + 2.2)), 0.9 * Z, _ramp(P.mul(TAN, 0.85)))
		"case":   # rifle drag bag / case on the back, diagonal
			C.tube(cv, _p(R, Vector3(bx + 0.2, 0, hz + 2.0)), _p(R, Vector3(bx + 0.2, 0, hz + 4.4)), 1.3 * Z, _ramp(Color8(60, 62, 52)))
			C.tube(cv, _p(R, Vector3(bx - 0.6, 1.4, hz - 2.0)), _p(R, Vector3(bx - 0.6, -1.2, hz + 7.4)), 1.0 * Z, _ramp(Color8(80, 82, 64)))
		"balloons":   # two packed decoy inflatables, grey canisters with valves
			for s: float in [-1.0, 1.0]:
				C.blob(cv, _p(R, Vector3(bx - 0.5, s * 1.8, hz + 4.0)), 1.9 * Z, _ramp(Color8(150, 154, 160)))
				C.blob(cv, _p(R, Vector3(bx - 0.5, s * 1.8, hz + 6.0)), 0.5 * Z, _ramp(Color8(60, 62, 66)))
		"beacon":   # beacon pole with a light, folded marker flags
			C.tube(cv, _p(R, Vector3(bx + 0.2, 0, hz + 1.6)), _p(R, Vector3(bx + 0.2, 0, hz + 4.6)), 1.5 * Z, _ramp(Color8(44, 46, 46)))
			_rod(cv, Z, _p(R, Vector3(bx - 0.7, 1.0, hz + 0.6)), _p(R, Vector3(bx - 0.7, 1.0, hz + 12.6)), Color8(140, 140, 136))
			C.blob(cv, _p(R, Vector3(bx - 0.7, 1.0, hz + 12.8)), 0.55 * Z, _ramp(ORANGE))
			for i in 2:
				var z := hz + 8.4 + i * 1.6
				C.tube(cv, _p(R, Vector3(bx - 0.7, 1.0, z)), _p(R, Vector3(bx - 1.9, 1.0, z - 0.4)), 0.45 * Z, _ramp(ORANGE if i == 0 else HAZ))
		"dish":   # manpack radio and a small satellite dish on a short mast
			C.tube(cv, _p(R, Vector3(bx, 0, hz + 1.2)), _p(R, Vector3(bx, 0, hz + 5.0)), 1.7 * Z, _ramp(Color8(56, 60, 58)))
			_rod(cv, Z, _p(R, Vector3(bx - 0.6, -0.8, hz + 5.0)), _p(R, Vector3(bx - 0.6, -0.8, hz + 10.6)), GR.ANT)
			var dc := Vector3(bx - 0.4, -0.8, hz + 11.4)
			var fw := C.sdir(float(R.a))
			var sd := C.sdir(float(R.a) + PI / 2.0)
			var c2 := _p(R, dc)
			C.tube(cv, c2 - sd * 1.9 * Z, c2 + sd * 1.9 * Z, (0.6 + 0.9 * absf(fw.y)) * Z, _ramp(Color8(180, 184, 186)))
			_rod(cv, Z, c2, c2 + fw * 1.6 * Z + Vector2(0, -0.4 * Z), GR.ANT)
			_rod(cv, Z, _p(R, Vector3(bx - 0.2, 1.0, hz + 5.0)), _p(R, Vector3(bx - 0.4, 1.4, hz + 13.0)), GR.ANT)   # whip
		"power", "power_open", "petals", "cloak", "mast", "wings":   # exo-suit power pack on the load frame
			var open := String(kt.back) == "power_open"
			var pk: Array = _ramp(Color8(70, 72, 58) if open else Color8(38, 40, 44))
			var t0 := _p(R, Vector3(bx + 0.2, 0, hz + 5.0))
			C.tube(cv, _p(R, Vector3(bx + 0.2, 0, hz + 1.4)), t0, 1.6 * Z, pk)
			C.tube(cv, _p(R, Vector3(bx + 0.9, 0, hz + 1.4)), _p(R, Vector3(bx + 1.2, 0, hz - 0.3)), 0.35 * Z, _ramp(Color8(78, 82, 88)))   # spine strut to the hip belt
			if open:   # Mk1: scavenged pack, battery cells strapped on in the open
				for s: float in [-1.0, 1.0]:
					C.tube(cv, _p(R, Vector3(bx - 1.0, s * 0.6, hz + 1.8)), _p(R, Vector3(bx - 1.0, s * 0.6, hz + 4.2)), 0.42 * Z, _ramp(TAN))
			for zz: float in [2.2, 3.0, 3.8]:   # cooling fins
				_fl(cv, Z / C.FIG_S, _p(R, Vector3(bx - 1.0, -1.0, hz + zz)), _p(R, Vector3(bx - 1.0, 1.0, hz + zz)), pk[3])
			var led := _p(R, Vector3(bx - 1.0, 0.9, hz + 4.6))
			var bat := String(kt.get("state", "")) == "battery"
			cv.rect(int(led.x), int(led.y), int(maxf(1.0, 0.6 * Z)), int(maxf(1.0, 0.6 * Z)), Color8(240, 60, 40) if bat else Color8(80, 230, 120))
			match String(kt.back):
				"petals":   # warden: folded shield petals either side of the pack; fanned out round him in the shield state
					var shield := String(kt.get("state", "")) == "shield"
					for s: float in [-1.0, 1.0]:
						if shield:
							for i in 3:
								var pa := _p(R, Vector3(bx - 0.3, s * 1.2, hz + 5.0))
								var pb := _p(R, Vector3(bx + 1.0 + i * 1.3, s * (2.8 + i * 0.4), hz + 8.6 - i * 2.0))
								C.tube(cv, pa, pb, 0.85 * Z, _ramp(Color8(62, 66, 74)))
								cv.px(int(pb.x), int(pb.y), BONE)
						else:
							var pa := _p(R, Vector3(bx - 0.7, s * 1.1, hz + 0.8))
							var pb := _p(R, Vector3(bx - 0.7, s * 1.1, hz + 7.4))
							C.tube(cv, pa, pb, 0.85 * Z, _ramp(Color8(58, 62, 70)))
							cv.px(int(pb.x), int(pb.y), BONE)
				"cloak":   # shade: long cloak panels from the shoulders
					for s: float in [-1.0, 1.0]:
						var ca := _p(R, Vector3(bx + 0.9, s * 2.0, hz + 4.8))
						var cb := _p(R, Vector3(bx + 0.2, s * 2.3, hz - 2.2))
						C.tube(cv, ca, cb, 1.15 * Z, _ramp(Color8(34, 36, 42)))
						_fl(cv, Z / C.FIG_S, ca.lerp(cb, 0.2), cb, Color8(52, 56, 66))
				"mast":    # sergeant: short command mast with a gold tip and a cross-arm
					var ma := _p(R, Vector3(bx - 0.8, -0.9, hz + 5.0))
					var mb := _p(R, Vector3(bx - 0.8, -0.9, hz + 11.0))
					_rod(cv, Z, ma, mb, GR.ANT)
					_rod(cv, Z, _p(R, Vector3(bx - 0.8, -1.8, hz + 9.6)), _p(R, Vector3(bx - 0.8, 0.0, hz + 9.6)), GR.ANT)
					cv.px(int(mb.x), int(mb.y), GOLD)
				"wings":   # Mk3: two hardpoint arms off the pack with bone-tipped pods
					for s: float in [-1.0, 1.0]:
						var wa := _p(R, Vector3(bx - 0.5, s * 1.0, hz + 5.0))
						var wb2 := _p(R, Vector3(bx - 0.9, s * 3.3, hz + 8.2))
						C.tube(cv, wa, wb2, 0.36 * Z, _ramp(Color8(70, 74, 80)))
						C.blob(cv, wb2, 0.6 * Z, _ramp(BONE))
		"medbag":   # M-9 style thin aid bag: drag handle on top, red cross patch on the flap
			var mb: Array = _ramp(Color8(54, 58, 50))
			var t0 := _p(R, Vector3(bx + 0.1, 0, hz + 5.0))
			C.tube(cv, _p(R, Vector3(bx + 0.1, 0, hz + 1.0)), t0, 1.55 * Z, mb)
			_rod(cv, Z, t0 + Vector2(-0.6 * Z, -0.6 * Z), t0 + Vector2(0.6 * Z, -0.6 * Z), Color8(36, 36, 34))   # drag handle
			if C.depth(float(R.a), 1.0, 0.0) < 0.25:
				_medcross(cv, _p(R, Vector3(bx - 1.5, 0, hz + 3.4)), Z)
		"jammer":   # manpack jammer: box on the frame, blade and whip antennas of different heights
			C.tube(cv, _p(R, Vector3(bx, 0, hz + 1.0)), _p(R, Vector3(bx, 0, hz + 5.4)), 1.7 * Z, _ramp(Color8(56, 58, 56)))
			var hs: Array = [3.0, 5.6, 4.2, 2.4]
			var ys: Array = [-1.2, -0.4, 0.4, 1.2]
			for i in 4:
				var aa := _p(R, Vector3(bx - 0.4, ys[i], hz + 5.4))
				var ab := _p(R, Vector3(bx - 0.4, ys[i], hz + 5.4 + float(hs[i])))
				if i == 2:   # wide blade antenna
					C.tube(cv, aa, ab, 0.42 * Z, _ramp(Color8(70, 72, 70)))
				else:
					_rod(cv, Z, aa, ab, GR.ANT)
				cv.px(int(ab.x), int(ab.y), kt.get("ewtip", CYAN))
			var lt := _p(R, Vector3(bx - 1.2, -0.8, hz + 4.6))
			cv.px(int(lt.x), int(lt.y), Color8(240, 180, 60))   # transmit light
		"laptop":   # hacker: slim pack with a stub antenna
			C.tube(cv, _p(R, Vector3(bx + 0.2, 0, hz + 1.8)), _p(R, Vector3(bx + 0.2, 0, hz + 4.6)), 1.3 * Z, _ramp(Color8(44, 46, 48)))
			var sa := _p(R, Vector3(bx - 0.4, 0.8, hz + 4.6))
			var sb := _p(R, Vector3(bx - 0.4, 0.8, hz + 7.4))
			_rod(cv, Z, sa, sb, GR.ANT)
			cv.px(int(sb.x), int(sb.y), CYAN)
		"radio":    # officer: radio on a small pack, whip antenna, handset cord to the shoulder
			C.tube(cv, _p(R, Vector3(bx + 0.2, 0, hz + 1.8)), _p(R, Vector3(bx + 0.2, 0, hz + 4.8)), 1.4 * Z, _ramp(Color8(48, 50, 46)))
			_rod(cv, Z, _p(R, Vector3(bx - 0.5, 1.0, hz + 4.8)), _p(R, Vector3(bx - 0.8, 1.4, hz + 12.2)), GR.ANT)
			_fl(cv, Z / C.FIG_S, _p(R, Vector3(bx - 0.2, 1.2, hz + 4.2)), _p(R, Vector3(lean, 2.0, hz + 4.8)), Color8(30, 30, 30))
		"none":
			pass


## Ace number (rbfix12): a gold 3 x 5 digit, drawn the right way round (the old picture's table was mirrored).
## Stroke 1 px at 1x (the 1x torso is about 5 x 4 px, a 2 px stroke digit needs 5 x 7 px or more) and 2 px on the
## hi-def sheet (6 x 10 px digit). Screen-space, centred on c.
const DIGIT := {1: [".#.", "##.", ".#.", ".#.", "###"], 2: ["##.", "..#", ".#.", "#..", "###"],
	3: ["##.", "..#", ".#.", "..#", "##."], 4: ["#.#", "#.#", "###", "..#", "..#"], 5: ["###", "#..", "##.", "..#", "##."],
	6: [".##", "#..", "###", "#.#", "###"], 7: ["###", "..#", ".#.", ".#.", ".#."], 8: ["###", "#.#", "###", "#.#", "###"],
	9: ["###", "#.#", "###", "..#", "##."]}


static func _digit(cv, c: Vector2, n: int, Z: float) -> void:
	var g: Array = DIGIT.get(clampi(n, 1, 9), DIGIT[1])
	var s := int(maxf(1.0, roundf(Z)))
	var x0 := int(roundf(c.x)) - (3 * s) / 2
	var y0 := int(roundf(c.y)) - (5 * s) / 2
	cv.team = false
	for r in 5:
		for q in 3:
			if String(g[r])[q] == "#":
				cv.rect(x0 + q * s, y0 + r * s, s, s, GOLD)


## Colour ramp for the Shadow soldiers (rbfix12): C.ramp, with dark colours lifted so the figures read like the
## Human A / B soldiers while staying the darkest faction (idle frame, 8 rows, opaque pixels: Shadow median 32 / p90
## 88 before, Human A 62 / 121, Human B 60 / 122). A base darker than luminance 78 gets mid = 0.5 Y + 39 (same hue),
## lit and glint +36 / +66 above it, shade and deep at 0.8 / 0.6 of it. Brighter colours keep C.ramp.
static func _ramp(base: Color) -> Array:
	var y := (0.299 * base.r + 0.587 * base.g + 0.114 * base.b) * 255.0
	if y >= 78.0:
		return C.ramp(base)
	var ym := 0.5 * y + 39.0
	var k := ym / maxf(y, 1.0)
	var m := Color(clampf(base.r * k, 0.0, 1.0), clampf(base.g * k, 0.0, 1.0), clampf(base.b * k, 0.0, 1.0), base.a)
	return [C._tone(m, 0.60, C.COLD, 0.10, 0.06), C._tone(m, 0.80, C.COLD, 0.05, 0.03), m,
		C._tone(m, (ym + 36.0) / ym, C.WARM, 0.04, -0.04), C._tone(m, (ym + 66.0) / ym, C.WARM, 0.08, -0.12)]


## Things in the left hand: the broker's case, the sapper's satchel (at the hip).
static func _carried(cv, kt: Dictionary, J: Dictionary, R: Dictionary, Z: float) -> void:
	var lh: Vector3 = J.lh
	var f := String(J.f)
	cv.team = false
	match String(kt.hand):
		"case":
			if f.begins_with("die_") or f.begins_with("crawl") or f.begins_with("throw") or f.begins_with("reload") or f.begins_with("fire"):
				var g := Vector3(1.6, -2.6, 0.9) if not f.begins_with("die_") else Vector3(2.4, -3.0, 0.9)
				var R0 := {"a": R.a, "o": R.o, "tilt": 0.0, "bob": 0.0, "sc": R.sc}
				C.tube(cv, _p(R0, g), _p(R0, g + Vector3(0, -0.2, 1.4)), 1.25 * Z, _ramp(BROWN))   # set down
				return
			C.tube(cv, _p(R, lh + Vector3(0, -0.2, -1.3)), _p(R, lh + Vector3(0, -0.2, -2.7)), 1.3 * Z, _ramp(BROWN))
			_rod(cv, Z, _p(R, lh + Vector3(0, -0.2, -0.2)), _p(R, lh + Vector3(0, -0.2, -1.2)), Color8(40, 30, 20))
		"tablet":   # ruggedised tablet strapped to the left forearm, screen lit
			if f.begins_with("die_") or f.begins_with("crawl"):
				return
			var tp := _p(R, lh + Vector3(-0.9, 0, 0.5))
			var u := int(maxf(1.0, Z))
			cv.rect(int(tp.x) - u, int(tp.y), 2 * u + 1, u + 1, Color8(30, 32, 34))
			cv.rect(int(tp.x), int(tp.y), u, u, CYAN)
		"satchel":
			var hz: float = J.hz
			var lean: float = J.lean
			C.tube(cv, _p(R, Vector3(lean * 0.2 + 0.4, -2.4, hz + 0.2)), _p(R, Vector3(lean * 0.2 + 0.4, -2.4, hz - 1.6)), 1.15 * Z, _ramp(Color8(96, 86, 62)))
			_rod(cv, Z, _p(R, Vector3(lean + 0.6, 2.0, hz + 4.8)), _p(R, Vector3(lean * 0.2 + 0.6, -2.4, hz + 0.2)), Color8(60, 54, 40))


## Loose things: brass, magazines, the grenade, the RPG back-blast and rocket, the wound.
static func _fx(cv, kt: Dictionary, J: Dictionary, R: Dictionary, Z: float) -> void:
	var lh: Vector3 = J.lh
	var rh: Vector3 = J.rh
	var wb: Vector3 = J.get("wb", Vector3.ZERO)
	var wt: Vector3 = J.get("wt", Vector3.ZERO)
	var gm: Array = _ramp(GR.GUNM)
	cv.team = false
	match String(J.fx):
		"brass":
			var b := _p(R, wb.lerp(wt, 0.3) + Vector3(0.4, 2.6, 1.4))
			cv.rect(int(b.x), int(b.y), int(Z), int(Z), BRASS)
		"pbrass":
			var b := _p(R, wb + Vector3(0.2, 1.6, 1.4))
			cv.rect(int(b.x), int(b.y), int(Z), int(Z), BRASS)
		"mag_out", "pmag_out":
			var ln := 1.4 if String(J.fx) == "mag_out" else 0.8
			C.tube(cv, _p(R, lh + Vector3(0.2, 0, 0.4)), _p(R, lh + Vector3(0.5, 0, -ln)), 0.5 * Z, gm)
		"mag_in", "pmag_in":
			C.tube(cv, _p(R, lh), _p(R, lh + Vector3(0.1, 0, 1.0)), 0.5 * Z, gm)
		"nade_hand":
			C.blob(cv, _p(R, rh + Vector3(-0.3, 0, 0.5)), 0.75 * Z, _ramp(RI.NADE))
		"nade_fly":
			var g := Vector3(float(J.lean) + 5.4, 0.2, float(J.hz) + 7.6)
			C.blob(cv, _p(R, g), 0.75 * Z, _ramp(RI.NADE))
			cv.line_v(_p(R, g - Vector3(2.2, 0, 1.0)), _p(R, g - Vector3(0.9, 0, 0.4)), Color(0.86, 0.86, 0.8, 0.55))
		"rpg_fire":   # rocket leaving the muzzle, flash, back-blast cone behind the venturi
			var bk := _p(R, wb)
			var mz := _p(R, wt)
			var d := (mz - bk).normalized()
			C.blob(cv, mz + d * 1.4 * Z, 1.5 * Z, [GR.FLASH_O, GR.FLASH_O, GR.FLASH, GR.FLASH, GR.FLASH])
			C.blob(cv, mz + d * 4.2 * Z, 0.9 * Z, _ramp(WARHEAD))
			for i in 4:
				C.blob(cv, bk - d * (1.6 + i * 1.5) * Z + Vector2(0, -0.3 * i * Z), (1.0 + i * 0.45) * Z,
					[GR.FLASH_O, GR.FLASH, Color8(200, 196, 184), Color8(220, 216, 206), Color8(236, 234, 226)] if i < 2 else _ramp(Color8(196, 192, 182)))
		"rpg_smoke":  # rocket gone; smoke hanging behind and a trail ahead
			var bk := _p(R, wb)
			var mz := _p(R, wt)
			var d := (mz - bk).normalized()
			for i in 3:
				C.blob(cv, bk - d * (2.4 + i * 1.8) * Z + Vector2(0, -0.6 * i * Z), (1.3 + i * 0.4) * Z, _ramp(Color8(176, 174, 166)))
			cv.line_v(mz + d * 1.0 * Z, mz + d * 7.0 * Z, Color(0.86, 0.84, 0.8, 0.6))
		"wound":
			var c := _p(R, Vector3(float(J.lean) + 1.8, 0.4, float(J.hz) + 3.6))
			cv.rect(int(c.x), int(c.y), int(Z), int(Z), Color8(150, 24, 20))
