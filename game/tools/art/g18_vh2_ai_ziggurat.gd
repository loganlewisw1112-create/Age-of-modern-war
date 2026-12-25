extends RefCounted
## G18 Vhessar v2, M8 r3: USHUMGAL WAR-TITAN (internal id ai_ziggurat), AI mega mech (r2 builder z1, r3 builder z2). r1 (stepped temple tower
## on 4 column legs) was rejected 2026-12-11 08:37 and is kept in docs/g19/vhessar_v2/scratched/ziggurat_m8a/.
## Owner answers (SPEC_v2 "War Ziggurat redesign r2 interview"):
##  ZQ1 serpent war-titan: long, low armoured predator body in a lizard sprawl (legs out to the sides, knees high, body
##      slung low between them, head low and forward); armoured cobra-hood head with the android sensor-array face (AQ4);
##      10 m heavy plasma cannon along the spine; missile cells in the back plates; the garrison drops from the belly.
##  ZQ2 r1 faults "boxy building shape, not scary, weak legs": no box or tower massing (lofted faceted predator hull),
##      threat posture (head low and forward, hood flares wide, heavy armoured jaw), massive legs (thick armoured thighs,
##      lift rams, big actuators, wide 4-toe clawed feet). Detail density stays rich.
##  ZQ3 melee: jaw_crush (hood flares, head lunges, armoured jaw crushes) and claw_stomp (front half rears, both clawed
##      forefeet slam down). ORCH default: a heavy armoured tail for the reptile read, planted as a brace in artillery mode.
##  ZQ4 name "Ushumgal War-Titan"; id stays ai_ziggurat.
## Still in force: AQ1 military AI-machine finish (riveted panels, panel lines, actuators, pistons, vents, carved serpent
## sigils, glowing runes, glowing sensor arrays); AQ2 black-green alloy + bronze, green glow; AQ3 armoured lattice core
## glimpsed through vents; AQ7 walking fortress (main cannon, missile cells, side plasma turrets), artillery mode, field
## command centre (sensor band, mast array, command deck behind the hood), garrison for 5 Vhessar warriors. Owner 03:32
## gun bar: ML.plasma_cannon_v2 / ML.missile_rack_v2 read-only; the forward bore is shuttered by a bronze iris except
## while charging and firing (never a single eye).
## Builder defaults (z1): the cannon rides right of the spine through a notch in the hood (asymmetric, keeps the hood
## centre and the face clear from the front); the command deck sits left of the cannon cradle; the garrison ramp is the
## belly's left keel door, it swings down and out between the left legs.
## Vehicle contract (g18_vh2_sheet.gd: NAME, SIZE_M, CELL, PIV, sets(), build(S, T, a)); effects gated by K.FX.
## build() also returns inert "tags" (part index ranges, axes, bores, lenses) for the z1 3D sweep.
## r3 (owner ZQ5 12:00 + ZQ6 12:05 on the liked r2 sheet; ZIGGURAT_R3_BRIEF): a raised armoured riding deck on the spine
## with 4 Vhessar saddles in a row (high bronze-trimmed cantles, rune-etched black-green armour, grab bars, stirrups, team
## saddle cloths) for a squad of 4 seated Viper warriors (approved unit files, read-only, built at true size: Tactician
## with the reins, Breacher, Heavy, Marksman; weapons as approved, forward / low, blades sheathed low); the front rider's
## reins run to bronze bridle rings at the hood base. The r2 belly garrison bay is kept exactly (ZQ6). The titan is the
## r2 metre model scaled x1.3 (SC) after it is built (riders, saddles, reins and garrison warriors stay true size); legs
## x1.35 thicker (LK) with layered thigh plates, knee cops with bronze bosses, shin greaves, ankle guards and toe caps.
## ORCH defaults: the cannon sits further right of the deck (TR y), the missile cells move to the flank plates, the
## command sensor band to a left-shoulder pod, the mast array to the rear of the deck; a solid side plate backs the hood
## (edge-on read from the side). New set rider_dismount: the titan kneels, the 4 riders climb down the left flank and back.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_ai_lib.gd")
const ML = preload("res://tools/art/g18_vh2_mech_lib.gd")

const NAME := "Ushumgal War-Titan"
const VL = preload("res://tools/art/g18_vh2_viper_lib.gd")

const SIZE_M := 22.0
const CELL := Vector2i(612, 494)
const PIV := Vector2(306, 351)
const SPRITE_CANVAS := Vector2i(468, 390)
const SC := 1.3       # r3: the whole titan (r2 metre model) is scaled after build (ZQ5 "bigger", ZQ6 "as big as it needs")
const LK := 1.35      # r3: leg thickness relative to the body (ZQ5 "beefier")
const DY := 0.3       # r3 riding deck centreline (body y, r2 units), left of the cannon cradle
const DZ := 2.78      # r3 riding deck top (body z, r2 units)
const SADX := [7.5, 5.8, 4.1, 2.4]   # r3 saddle centres (body x, r2 units), front to back: 2.21 m apart at true size
const RIDERS := ["viper_tactician", "viper_breacher", "viper_heavy", "viper_marksman"]
const RYAW := [0.3, -0.55, 0.3, -0.55]   # M8 s13: Heavy 0.25 -> 0.3 (r3c 0.25 left walk f5-7 facing 1 at +0.06 m with the body yaw sway: rider horn rule)
const _RYAW_R3C := [0.3, -0.55, 0.25, -0.55]   # r3c: Heavy 0.55 -> 0.25 (its cannon left the head column: rider horn rule)
const HYAW_OFF := 0.3   # M8 s13: the dismounting Heavy keeps the seated yaw offset (climb +PI/2, ground 0 put its pod over its hood in facings 7 / 1)
const _RYAW_R3B := [0.3, -0.55, 0.55, -0.55]   # r3b: seated riders turn their torsos and blade-hoods out to the flanks (front rider half-turned, reins in hand)
const SEAT := 0.72   # r3b: rider pelvis above the deck top (true m): riders sit on top of the deck, torso + hood clear of it
static var _NB := {}  # rider unit -> part count of its VL.body (the seated legs are culled from those parts)
const HZ := 4.6       # hull centreline height standing
const XO := -5.75     # hip pivot (body origin) x on the ground frame
const HJ0 := Vector3(13.0, 0.0, -0.3)   # head joint (body frame) at rest
const HK := 1.7      # head scale (big blunt cobra head)
const TR := Vector3(9.0, -2.3, 2.75)    # M8 s13: +0.25 (r3c left the muzzle 2.8 px below the hull line in facing 1: strut rule)
const _TR_R3C := Vector3(9.0, -2.3, 2.5)     # r3c: +0.45 (strut rule: the muzzle no longer projects below the hull line from the front)
const _TR_R3B := Vector3(9.0, -2.3, 2.05)    # main cannon trunnion (body frame): r3 lower, right of the riding deck, below the saddle line (r2: y -1.3, z 2.55)
const SPW := {"h": 2.9, "bulk": 1.05, "hood_w": 1.3, "hood_h": 0.75, "tail": 1.1, "bands": 6.0, "head_k": 1.3}
## torso sections along body x (hip pivot = 0): [x, z, half-width, top, bottom]: hips wide, waist pinched, chest deep
const SEC := [[-1.1, 0.15, 1.75, 1.35, 1.3], [0.0, 0.05, 2.4, 1.7, 1.55], [2.0, 0.05, 2.3, 1.75, 1.65], [4.2, 0.1, 2.1, 1.7, 1.7],
	[6.6, 0.15, 2.4, 1.85, 1.8], [8.8, 0.2, 2.75, 1.95, 1.85], [10.3, 0.1, 2.45, 1.75, 1.65], [11.1, -0.1, 1.9, 1.45, 1.4]]
const LEGS := [[9.4, 1.0, true], [9.4, -1.0, true], [0.7, 1.0, false], [0.7, -1.0, false]]   # [hip x, side, front]


## a keys: glow pulse flare (core/vents) bob yaw pitch roll; ph stride (walk); hood 0..1 (flare; death < 0 folds);
## lunge draw jaw hyaw hpitch (head); rear 0..1 claw 0..1 slam 0..1 (claw stomp); dep 0..1 (siege: legs splay and
## plant, piles, tail plants, body drops); elev (cannon, rad) charge shot recoil open (bore iris); racks msl (missile
## cells); ty tp tfire (side turrets); gar hatch march (garrison); hit fhit jhit (dust rings: all feet / forefeet / jaw);
## sag fall flick spark sseed; refs (scale pose: Ravager + Viper beside it).
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var s0 := S.size()
	var glow := float(a.get("glow", 0.75))
	var dep := float(a.get("dep", 0.0))
	var gar := float(a.get("gar", 0.0))
	var sag := float(a.get("sag", 0.0))
	var fall := float(a.get("fall", 0.0))
	var rear := float(a.get("rear", 0.0))
	var slam := float(a.get("slam", 0.0))
	var hz := HZ - 1.2 * dep - 1.45 * gar - 0.6 * sag + float(a.get("bob", 0.0)) + 0.25 * rear
	hz = lerpf(hz, 2.05, fall)
	var pitch := 0.27 * rear * (1.0 - slam) + float(a.get("pitch", 0.0)) - 0.03 * sag
	var yaw := float(a.get("yaw", 0.0))
	var roll := float(a.get("roll", 0.0)) + 0.1 * fall
	var Tb := M.sub(T, Vector3(XO, 0, hz), yaw, pitch, roll)
	var tg := {"torso": [], "head": [], "tail": [], "legs": [], "leg_axes": [], "cand": [], "bores": [], "eyes": [], "crew": [], "riders": [], "saddles": []}
	var i0 := S.size()
	_torso(S, Tb, a, glow)
	_deck(S, Tb, a, glow)
	(tg.torso as Array).append([i0, S.size()])
	_weapons(S, Tb, a, glow, tg)
	var Th := _head_frame(Tb, a)
	i0 = S.size()
	_neck(S, Tb, Th, glow)
	var eyes := _head(S, Th, a, glow)
	_hood(S, Tb, Th, a, glow)
	(tg.head as Array).append([i0, S.size()])
	(tg.eyes as Array).append(eyes)
	i0 = S.size()
	_tail(S, T, a, glow, hz, pitch, yaw, roll)
	(tg.tail as Array).append([i0, S.size()])
	_legs(S, T, Tb, a, glow, tg)
	_garrison(S, T, Tb, a, glow, hz, tg)
	_fx(S, T, Tb, Th, a)
	# r3: scale the built titan about its ground origin (tags follow)
	var O := M.wm(T, Vector3.ZERO)
	_xf_parts(S, s0, O, SC, Vector3.ZERO)
	for e: Array in tg.leg_axes:
		for q in 3:
			e[q] = _sw(O, e[q])
		e[3] = float(e[3]) * SC
	for e: Array in tg.bores:
		e[0] = _sw(O, e[0])
		e[2] = float(e[2]) * SC
	for e: Array in tg.cand:
		e[3] = _sw(O, e[3])
	for e: Array in tg.eyes:
		for q in e.size():
			e[q] = _sw(O, e[q])
	var rp: Array = tg.ramp
	rp[2] = _sw(O, rp[2])
	# true-size parts on the scaled titan: the r2 garrison warriors (ZQ6), saddles + riders + reins (ZQ5)
	for c: Array in tg.crew:
		K.predator(S, M.sub(T, (c[0] as Vector3) * SC, float(c[1])), SPW, {"ph": float(c[2]), "stride": 0.55, "glow": 0.8})
	_riders(S, T, Tb, Th, a, O, glow, tg)
	if bool(a.get("refs", false)):
		_refs(S, T)
	tg["head_c"] = _sw(O, M.wm(Th, Vector3(1.5 * HK, 0, 0.3)))
	tg["face_n"] = M.wm(Th, Vector3(0.86, 0, 0.5)) - M.wm(Th, Vector3.ZERO)
	tg["fwd"] = M.wm(Tb, Vector3(1, 0, 0)) - M.wm(Tb, Vector3.ZERO)
	tg["hull_ref"] = _sw(O, M.wm(Tb, Vector3(5.0, 0, 0)))
	return {"focus": _sw(O, M.wm(Th, Vector3(2.4 * HK, 0, 0.35))), "tags": tg}


## ---- shared shapes
## Faceted 9-point cross-section (keel ridge on top, chamfered shoulders, flat-ish belly) in the y-z plane at c.
static func _ring(c: Vector3, hw: float, tp: float, bt: float) -> Array:
	return [c + Vector3(0, 0, tp), c + Vector3(0, 0.62 * hw, 0.86 * tp), c + Vector3(0, hw, 0.12 * tp), c + Vector3(0, 0.86 * hw, -0.55 * bt),
		c + Vector3(0, 0.42 * hw, -bt), c + Vector3(0, -0.42 * hw, -bt), c + Vector3(0, -0.86 * hw, -0.55 * bt), c + Vector3(0, -hw, 0.12 * tp),
		c + Vector3(0, -0.62 * hw, 0.86 * tp)]


## Lofted armour hull through rings (each [centre, hw, top, bottom]); caps at both ends. Faces are faceted (no tubes).
static func _loft(S: Array, T: Dictionary, rings: Array, col: Color, cap0 := true, cap1 := true, bias := 0.0) -> void:
	var pt := M.part(S, 1, bias)
	var R: Array = []
	for r: Array in rings:
		R.append(_ring(r[0], r[1], r[2], r[3]))
	for i in rings.size() - 1:
		var A: Array = R[i]
		var B: Array = R[i + 1]
		var ref: Vector3 = ((rings[i][0] as Vector3) + (rings[i + 1][0] as Vector3)) * 0.5
		for k in 9:
			var k2 := (k + 1) % 9
			M.face(pt, T, [A[k], A[k2], B[k2], B[k]], ref, K.rp(col))
	if cap0:
		var c0: Vector3 = rings[0][0]
		var d0: Vector3 = (rings[1][0] as Vector3) - c0
		M.face(pt, T, R[0], c0 + d0.normalized() * 0.5, K.rp(col))
	if cap1:
		var n := rings.size() - 1
		var c1: Vector3 = rings[n][0]
		var d1: Vector3 = c1 - (rings[n - 1][0] as Vector3)
		M.face(pt, T, R[n], c1 - d1.normalized() * 0.5, K.rp(col))


## Torso section interpolated at body x.
static func _sec_at(x: float) -> Array:
	var n := SEC.size()
	if x <= float(SEC[0][0]):
		return SEC[0]
	for i in n - 1:
		var s0: Array = SEC[i]
		var s1: Array = SEC[i + 1]
		if x <= float(s1[0]):
			var t := (x - float(s0[0])) / (float(s1[0]) - float(s0[0]))
			return [x, lerpf(s0[1], s1[1], t), lerpf(s0[2], s1[2], t), lerpf(s0[3], s1[3], t), lerpf(s0[4], s1[4], t)]
	return SEC[n - 1]


## ---- torso (ZQ1 long low predator hull, ZQ2 no box): lofted faceted hull, overlapping riveted flank plates (team,
## sigils, runes), lit louvre vents (AQ3 core glimpsed), belly keel plates, shoulder and hip pauldrons, dorsal ridge
## blades, rump plates (team + sigil from the back), the dorsal lattice core housing between the missile cells.
static func _torso(S: Array, Tb: Dictionary, a: Dictionary, glow: float) -> void:
	var flare := float(a.get("flare", 0.0))
	var gv := clampf(glow + 0.3 * flare, 0.0, 1.0)
	var rings: Array = []
	for s: Array in SEC:
		rings.append([Vector3(float(s[0]), 0, float(s[1])), float(s[2]), float(s[3]), float(s[4])])
	_loft(S, Tb, rings, K.ALLOY_K)
	var up := Vector3(0, 0, 1)
	for sd: float in [1.0, -1.0]:
		var j := 0
		for x: float in [0.9, 3.0, 5.15, 7.35]:
			var s := _sec_at(x)
			var hw: float = s[2]
			var tp: float = s[3]
			var c := Vector3(x, sd * hw * 0.93, float(s[1]) + 0.2 * tp)
			var team := (j == 1 and sd > 0.0) or (j == 3 and sd < 0.0) or (j == 2 and sd < 0.0) or (j == 0 and sd > 0.0)
			ML.panel(S, Tb, c, Vector3(0, sd, 0.32).normalized(), Vector3(1, 0, -0.08), 1.75, 2.35, 0.16, {"kind": "fang", "split": 2, "rim": 0.06, "rivets": 3,
				"team": team, "team_k": Vector2(0.55, 0.5), "sigil": (not team) and j % 2 == 0, "sig_k": 0.42, "runes": 0 if team else 3, "glow": glow,
				"seed": 140 + j + (10 if sd < 0.0 else 0), "bias": 0.015, "lines": 2})
			# upper flank scale plate overlapping it (layered armour)
			ML.panel(S, Tb, Vector3(x + 0.55, sd * hw * 0.6, float(s[1]) + tp * 0.84), Vector3(0, sd * 0.55, 1.0).normalized(), Vector3(1, 0, 0), 1.25, 2.0, 0.12,
				{"kind": "wedge", "rivets": 2, "rim": 0.04, "runes": 2, "glow": glow, "seed": 160 + j, "bias": 0.02})
			if j == 1 or j == 2:
				ML.vent(S, Tb, Vector3(x + 0.2, sd * hw * 0.9, float(s[1]) - 0.45 * float(s[4])), Vector3(0, sd, -0.45).normalized(), Vector3(1, 0, 0), 0.75, 1.5,
					{"slats": 4, "glow": gv, "open": flare, "bias": 0.025})
			# belly keel plates (left bay door region is the garrison ramp)
			if not (sd > 0.0 and (j == 1 or j == 2)):
				ML.panel(S, Tb, Vector3(x, sd * hw * 0.55, float(s[1]) - float(s[4]) * 0.86), Vector3(0, sd * 0.45, -1.0).normalized(), Vector3(1, 0, 0), 1.2, 2.0, 0.12,
					{"kind": "rect", "rivets": 2, "seed": 180 + j, "bias": 0.015})
			j += 1
		# shoulder pauldron over the foreleg socket and hip plate over the hind socket
		ML.panel(S, Tb, Vector3(9.5, sd * 2.45, 1.35), Vector3(0, sd * 0.7, 0.75).normalized(), Vector3(-0.3, 0, -1).normalized(), 2.9, 2.6, 0.22, {"kind": "fang",
			"split": 2, "rim": 0.07, "rivets": 3, "team": sd > 0.0, "sigil": sd < 0.0, "sig_k": 0.4, "glow": glow, "seed": 190, "bias": 0.03})
		ML.panel(S, Tb, Vector3(0.6, sd * 2.2, 1.25), Vector3(0, sd * 0.7, 0.75).normalized(), Vector3(0.3, 0, -1).normalized(), 2.6, 2.4, 0.2, {"kind": "fang",
			"split": 2, "rim": 0.07, "rivets": 3, "team": sd < 0.0, "sigil": sd > 0.0, "sig_k": 0.4, "glow": glow, "seed": 192, "bias": 0.03})
		ML.rune_line(S, Tb, Vector3(1.6, sd * 2.36, 0.05), Vector3(8.4, sd * 2.5, 0.12), Vector3(0, sd, 0), 0.09, gv, 10, 33)
		ML.cables(S, Tb, Vector3(2.0, sd * 2.0, -1.25), Vector3(8.6, sd * 2.4, -1.3), 3, 0.09, 0.25, up, {"bias": 0.01})
	# dorsal ridge blades between the missile cells and down the rump
	for x: float in [-0.7, 0.35]:   # r3: the riding deck holds the ridge from x 2.0
		var s := _sec_at(x)
		ML.panel(S, Tb, Vector3(x, 0, float(s[1]) + float(s[3]) + 0.32), Vector3(0, 1, 0), Vector3(0.45, 0, 1).normalized(), 0.95, 0.85, 0.1, {"kind": "fang",
			"rim": 0.04, "rivets": 0, "runes": 0, "seed": 200, "bias": 0.02})
	# rump: rear armour (team + sigil, read from the back)
	ML.panel(S, Tb, Vector3(-1.2, 0, 0.35), Vector3(-1, 0, 0.35).normalized(), up, 2.5, 1.9, 0.16, {"kind": "hex", "split": 2, "rim": 0.06, "rivets": 3, "team": true,
		"team_k": Vector2(0.5, 0.42), "team_at": Vector2(0.0, -0.18), "sigil": true, "sig_k": 0.32, "sig_at": Vector2(0.0, 0.22), "glow": glow, "bias": 0.03})
	# dorsal lattice core housing (AQ3): between the tail root and the missile cells, lit through rune-cut louvres
	ML.core(S, Tb, Vector3(1.45, 0, 1.75), up, Vector3(1, 0, 0), 0.72, {"glow": glow, "pulse": float(a.get("pulse", 0.4)), "flare": flare, "flick": int(a.get("flick", -1)),
		"crack": float(a.get("fall", 0.0)) * 0.7, "team": true, "seed": 3, "bias": 0.02})


## ---- r3 riding deck (ZQ5) + command kit (AQ7; ORCH default r3: sensor band on a left-shoulder pod, mast array at the rear
## of the deck): a narrow raised armoured spine deck (the riders' legs hang either side of it) with riveted top plates, team
## side skirts, rune bands, bronze edge rails and grab rungs down the left flank (rider_dismount); a faceted command pod on
## the left shoulder with the 8-lens sensor band forward and a 3-lens array to the side, a rear 3-lens array (never one
## eye); the antenna / sensor mast array with lit rune tips.
static func _deck(S: Array, Tb: Dictionary, a: Dictionary, glow: float) -> void:
	var up := Vector3(0, 0, 1)
	var flick := int(a.get("flick", -1))
	var fall := float(a.get("fall", 0.0))
	var gg := clampf(glow + 0.25 * float(a.get("flare", 0.0)), 0.0, 1.0)
	var pt := M.part(S, 1, 0.02)
	ML.shell(S, Tb, Vector3(2.0, DY, DZ - 0.6), Vector3(8.95, DY, DZ - 0.6), up, Vector2(0.48, 0.6), Vector2(0.44, 0.6), {"col": K.ALLOY_K, "keel": 0.0, "bias": 0.012})
	ML.shell(S, Tb, Vector3(1.95, DY, DZ + 0.015), Vector3(9.0, DY, DZ + 0.015), up, Vector2(0.4, 0.03), Vector2(0.37, 0.03), {"col": K.BRONZE, "keel": 0.0, "bias": 0.016})
	for j in 4:
		var x: float = SADX[j]
		for sd: float in [1.0, -1.0]:
			var tm := (j % 2 == 0) == (sd > 0.0)
			ML.panel(S, Tb, Vector3(x - 0.15, DY + sd * 0.5, DZ - 0.42), Vector3(0, sd, 0.12).normalized(), Vector3(1, 0, 0), 0.62, 1.55, 0.08, {"kind": "rect", "rim": 0.04,
				"rivets": 3, "team": tm, "team_k": Vector2(0.6, 0.55), "runes": 0 if tm else 3, "glow": glow, "seed": 600 + j, "bias": 0.02})
		ML.panel(S, Tb, Vector3(x - 0.9, DY, DZ + 0.01), up, Vector3(1, 0, 0), 0.8, 0.5, 0.05, {"kind": "hex", "rivets": 2, "runes": 1, "glow": glow, "seed": 620 + j, "bias": 0.025})
		var s := _sec_at(x)
		for q in 3:
			var u := (q + 1) / 3.0
			var y := lerpf(DY + 0.75, float(s[2]) * 0.93, u)
			var z := lerpf(DZ - 0.55, float(s[1]) + 0.05 * float(s[3]), u)
			ML.shell(S, Tb, Vector3(x - 0.35, y, z), Vector3(x + 0.35, y, z), up, Vector2(0.05, 0.05), Vector2(0.05, 0.05), {"col": K.BRONZE, "bias": 0.03})
	for sd: float in [1.0, -1.0]:
		ML.rune_line(S, Tb, Vector3(2.1, DY + sd * 0.49, DZ - 0.12), Vector3(8.8, DY + sd * 0.45, DZ - 0.12), Vector3(0, sd, 0), 0.07, glow, 12, 640)
		ML.shell(S, Tb, Vector3(2.0, DY + sd * 0.47, DZ), Vector3(8.95, DY + sd * 0.43, DZ), up, Vector2(0.045, 0.045), Vector2(0.045, 0.045), {"col": K.BRONZE, "bias": 0.02})
	# command pod on the left shoulder (sensor band forward)
	ML.shell(S, Tb, Vector3(8.6, 2.05, 1.95), Vector3(10.3, 2.0, 1.85), up, Vector2(0.62, 0.5), Vector2(0.5, 0.42), {"col": K.ALLOY_K, "keel": 0.3, "bias": 0.012})
	ML.panel(S, Tb, Vector3(9.4, 2.05, 2.5), Vector3(0, 0.1, 1).normalized(), Vector3(1, 0, 0), 0.9, 1.5, 0.08, {"kind": "hex", "rim": 0.05, "rivets": 3, "sigil": true,
		"sig_k": 0.42, "glow": glow, "bias": 0.02})
	ML.panel(S, Tb, Vector3(9.45, 2.62, 2.0), Vector3(0, 1, 0.25).normalized(), Vector3(1, 0, 0), 0.6, 1.5, 0.07, {"kind": "rect", "rivets": 3, "team": true,
		"team_k": Vector2(0.5, 0.6), "glow": glow, "seed": 210, "bias": 0.02})
	ML.sensor_array(S, Tb, Vector3(10.38, 2.0, 2.0), Vector3(1, 0, 0.2), up, 0.85, "cluster", {"glow": gg, "flick": flick, "bias": 0.02})
	ML.sensor_array(S, Tb, Vector3(9.0, 2.6, 2.15), Vector3(0, 1, 0.15), up, 0.5, "turret", {"glow": gg, "flick": flick, "bias": 0.02})
	ML.sensor_array(S, Tb, Vector3(0.9, 1.2, 1.85), Vector3(-1, 0, 0.15), up, 0.55, "turret", {"glow": gg, "flick": flick, "bias": 0.02})
	# antenna / sensor mast array at the rear of the deck, off the riders' column (left)
	var MO := Vector3(-6.7, 0.55, -1.35)
	var lean := Vector3(-0.3, 0.25, -0.1) * fall
	var m0 := Vector3(7.9, 1.35, 2.6) + MO
	var m1 := Vector3(7.5, 1.55, 6.1) + MO + lean * 3.0
	ML.shell(S, Tb, m0, m1, Vector3(1, 0, 0), Vector2(0.2, 0.2), Vector2(0.08, 0.08), {"col": K.ALLOY, "keel": 0.0})
	for t: float in [0.15, 0.45, 0.75]:
		M.cyl(pt, Tb, m0.lerp(m1, t), (m1 - m0).normalized(), 0.22 - 0.1 * t, 0.06, 6, K.rp(K.BRONZE), {}, PI / 6.0)
	for j in 2:
		var sp := m0.lerp(m1, 0.55 + 0.25 * j)
		var hw := 0.85 - 0.3 * j
		ML.shell(S, Tb, sp + Vector3(0, hw, 0), sp - Vector3(0, hw, 0), up, Vector2(0.05, 0.05), Vector2(0.05, 0.05), {"col": K.BRONZE})
		for s2: float in [1.0, -1.0]:
			M.cyl(pt, Tb, sp + Vector3(0, s2 * hw, -0.12), up, 0.05, 0.08, 6, K.rp(ML.gl(gg)), ML.gopt(gg))
	ML.sensor_array(S, Tb, m0.lerp(m1, 0.66) + Vector3(0.14, 0, 0), Vector3(1, 0, 0), up, 0.38, "turret", {"glow": gg, "flick": flick})
	M.cyl(pt, Tb, m1 + up * 0.22, up, 0.1, 0.22, 6, K.rp(K.CRYSTAL) if gg > 0.12 else K.rp(ML.DARK), ML.gopt(gg))
	for s2: float in [1.0, -1.0]:
		var q0 := Vector3(7.3, 1.2 + s2 * 0.55, 2.55) + MO
		var q1 := Vector3(6.9, 1.25 + s2 * 0.95, 4.6) + MO + lean * 2.0
		ML.shell(S, Tb, q0, q1, Vector3(1, 0, 0), Vector2(0.09, 0.09), Vector2(0.04, 0.04), {"col": K.ALLOY_K, "keel": 0.0})
		M.cyl(pt, Tb, q1, (q1 - q0).normalized(), 0.06, 0.12, 6, K.rp(ML.gl(gg)), ML.gopt(gg))


## ---- weapons: main heavy plasma cannon (plasma_cannon_v2, 10 m) on a riveted saddle cradle right of the spine, with
## trunnion actuators, elevation rams and a bronze iris over the bore (open only while charging / firing); missile cells
## (missile_rack_v2, vertical launch) flush in the back plates either side of the ridge; two side plasma turrets.
static func _weapons(S: Array, Tb: Dictionary, a: Dictionary, glow: float, tg: Dictionary) -> void:
	var up := Vector3(0, 0, 1)
	var el := float(a.get("elev", 0.08))
	var f := Vector3(cos(el), 0, sin(el))
	var fu := Vector3(-sin(el), 0, cos(el))
	var chg := float(a.get("charge", 0.0))
	var opn := clampf(float(a.get("open", 0.0)), 0.0, 1.0)
	var i0 := S.size()
	# cradle saddle + trunnions + rams
	ML.shell(S, Tb, Vector3(7.4, -2.3, 1.75), Vector3(10.6, -2.3, 1.65), up, Vector2(0.95, 0.5), Vector2(0.8, 0.45), {"col": K.ALLOY_K, "keel": 0.4, "bias": 0.01})
	for sd: float in [1.0, -1.0]:
		ML.panel(S, Tb, TR + Vector3(0.0, sd * 1.02, -0.45), Vector3(0, sd, 0.1).normalized(), Vector3(1, 0, 0.25).normalized(), 1.2, 2.2, 0.12, {"kind": "fang",
			"rim": 0.05, "rivets": 3, "sigil": sd < 0.0, "sig_k": 0.4, "team": sd > 0.0, "team_k": Vector2(0.5, 0.45), "glow": glow, "bias": 0.02})
		ML.actuator(S, Tb, TR + Vector3(0, sd * 0.86, 0), Vector3(0, 1, 0), 0.55, 0.2, glow, {"bias": 0.02})
		ML.piston(S, Tb, Vector3(7.5, -2.3 + sd * 0.55, 1.95), TR + f * 3.4 - fu * 0.55 + Vector3(0, sd * 0.5, 0), 0.18, {"bias": 0.02})
	var cn := ML.plasma_cannon_v2(S, Tb, TR - f * 1.8, f, fu, 10.0, 0.42, {"glow": glow, "charge": chg, "recoil": float(a.get("recoil", 0.0)), "team": true, "coils": 6,
		"seed": 5, "bias": 0.03})
	var mz: Vector3 = cn.muzzle
	var md: Vector3 = cn.dir
	var em := mz - md * 0.42 * 3.0
	if opn < 0.5:
		_iris(S, Tb, em, md, fu, 0.42, glow)
	(tg.cand as Array).append(["cannon", i0, S.size(), M.wm(Tb, TR)])
	(tg.bores as Array).append([M.wm(Tb, mz), M.wm(Tb, md) - M.wm(Tb, Vector3.ZERO), 0.42, opn < 0.5, "main", chg > 0.05 or float(a.get("shot", 0.0)) > 0.0])
	var shot := float(a.get("shot", 0.0))
	if shot > 0.0 and K.FX:
		AL.muzzle_flash(S, Tb, mz, md, 1.7 * (1.0 - 0.5 * shot))
		# M8 s13b: "fx_reach" (m) is set only on plasma_cannon f4 and artillery_fire f4: it caps the beam length / bolt head
		# offset there (the uncapped 12.4 m beam and 10.65 m bolt ran past the 612x494 cell). Absent everywhere else = unchanged.
		var rch := float(a.get("fx_reach", 0.0))
		if el > 0.3:
			ML.bolt(S, Tb, mz + md * (rch if rch > 0.0 else 3.0 + 9.0 * shot), md, 2.2 if rch > 0.0 else 3.0, 0.55)
		else:
			AL.beam(S, Tb, mz, md, rch if rch > 0.0 else 4.0 + 12.0 * shot, 0.38)
	# missile cells in the back plates (vertical launch, hatches open = wind-up)
	var rk := float(a.get("racks", 0.0))
	var msl := float(a.get("msl", 0.0))
	for sd: float in [1.0, -1.0]:
		i0 = S.size()
		var base := Vector3(4.6 if sd > 0.0 else 4.3, sd * 1.9, 0.15 + 0.3 * rk)   # r3: flank plates (deck holds the spine)
		var fd := Vector3(0.16 + 0.25 * rk, sd * (0.55 + 0.06 * rk), 1).normalized()
		var fired: Array = []
		for i in int(10.0 * msl):
			fired.append(i)
		var mr := ML.missile_rack_v2(S, Tb, base, fd, Vector3(1, 0, 0), 2, 5 if sd > 0.0 else 4, Vector3(1.45, 1.25, 4.0 if sd > 0.0 else 3.3), {"open": clampf(rk * 1.3 - 0.2, 0.0, 1.0),
			"glow": glow, "fired": fired, "team": sd > 0.0, "runes": 2, "seed": 70, "sigil": true, "bias": 0.02})
		(tg.cand as Array).append(["cells", i0, S.size(), M.wm(Tb, base)])
		if msl > 0.0 and K.FX:
			for k in 3:
				AL.missile(S, Tb, (mr.mouth as Vector3) + fd * (1.5 + 6.0 * msl * (1.0 + 0.3 * k)) + Vector3(0.6 * k * msl, sd * 0.4 * k, 0), fd, 1.1, 2.4 + 2.0 * msl)
	# side plasma turrets (point defense) on the flanks behind the forelegs
	var ty := float(a.get("ty", 0.0))
	var tpi := float(a.get("tp", 0.0))
	var tf := float(a.get("tfire", 0.0))
	for sd: float in [1.0, -1.0]:
		i0 = S.size()
		var tpos := Vector3(6.9, sd * 2.55, 0.75)
		ML.actuator(S, Tb, tpos - Vector3(0, sd * 0.2, 0), Vector3(0, sd, 0.1), 0.62, 0.12, glow, {"bias": 0.01})
		var Tt := M.sub(Tb, tpos + Vector3(0, sd * 0.28, 0), sd * (PI * 0.5 - 0.8 - ty), tpi)
		ML.shell(S, Tt, Vector3(-0.7, 0, 0), Vector3(0.55, 0, 0.0), up, Vector2(0.58, 0.48), Vector2(0.46, 0.4), {"col": K.ALLOY_K, "keel": 0.35, "bias": 0.015})
		ML.panel(S, Tt, Vector3(-0.1, 0, 0.6), Vector3(0.1, 0, 1), Vector3(1, 0, 0), 0.8, 1.1, 0.07, {"kind": "wedge", "split": 2, "rim": 0.03, "rivets": 3, "runes": 2,
			"glow": glow, "seed": 280, "bias": 0.02})
		for s2: float in [1.0, -1.0]:
			ML.panel(S, Tt, Vector3(-0.1, s2 * 0.58, 0.05), Vector3(0, s2, 0.1), Vector3(1, 0, 0), 0.7, 1.15, 0.06, {"kind": "trap", "rivets": 2, "team": true,
				"team_k": Vector2(0.5, 0.45), "bias": 0.02})
		ML.sensor_array(S, Tt, Vector3(0.6, 0, 0.32), Vector3(1, 0, 0), up, 0.42, "turret", {"glow": glow})
		for s2: float in [1.0, -1.0]:
			var tc := ML.plasma_cannon_v2(S, Tt, Vector3(-0.3, s2 * 0.3, -0.06), Vector3(1, 0, 0), up, 2.7, 0.11, {"glow": glow, "charge": tf * 0.6, "coils": 4,
				"seed": 8, "bias": 0.025})
			if tf <= 0.05:
				_iris(S, Tt, (tc.muzzle as Vector3) - Vector3(0.33, 0, 0), Vector3(1, 0, 0), up, 0.11, glow)
			(tg.bores as Array).append([M.wm(Tt, tc.muzzle), M.wm(Tt, Vector3(1, 0, 0)) - M.wm(Tt, Vector3.ZERO), 0.11, tf <= 0.05, "turret", tf > 0.05])
			if tf > 0.0 and K.FX:
				var tmz: Vector3 = tc.muzzle
				AL.muzzle_flash(S, Tt, tmz, Vector3(1, 0, 0), 0.45)
				ML.bolt(S, Tt, tmz + Vector3(1.6 + 1.2 * s2 + 2.0 * tf, 0, 0), Vector3(1, 0, 0), 1.0, 0.12)
		(tg.cand as Array).append(["turret", i0, S.size(), M.wm(Tb, tpos)])


## Muzzle cap (03:32 bar: the bore never reads as an eye): a pointed four-leaf armour cone (diamond silhouette from the
## front, alloy and bronze leaves, bronze edge lines) closed over the emitter and its prong crown; it opens only to charge.
static func _iris(S: Array, T: Dictionary, em: Vector3, f: Vector3, up: Vector3, r: float, glow: float) -> void:
	var e1 := up.cross(f).normalized()
	var e2 := f.cross(e1).normalized()
	var pt := M.part(S, 1, 0.05)
	var apex := em + f * r * 2.6
	var rim: Array = []
	for k in 4:
		var an := TAU * k / 4.0
		rim.append(em + (e1 * cos(an) + e2 * sin(an)) * r * 1.8 - f * r * 0.5)
	for k in 4:
		var k2 := (k + 1) % 4
		M.face(pt, T, [rim[k], rim[k2], apex], em - f * r, K.rp(K.ALLOY_K if k % 2 == 0 else K.BRONZE))
		ML.shell(S, T, rim[k], rim[k2], f, Vector2(r * 0.12, r * 0.12), Vector2(r * 0.12, r * 0.12), {"col": K.BRONZE_L, "bias": 0.055})
		if K.HD:
			M.dline(pt, T, apex + f * 0.01, (rim[k] as Vector3) + f * 0.01, K.BRONZE_L, f)


## ---- head pose: low and forward (ZQ2 threat posture); draw (coil back), lunge (strike), rear / sag / fall.
static func _head_frame(Tb: Dictionary, a: Dictionary) -> Dictionary:
	var lunge := float(a.get("lunge", 0.0))
	var draw := float(a.get("draw", 0.0))
	var rear := float(a.get("rear", 0.0)) * (1.0 - float(a.get("slam", 0.0)))
	var sag := float(a.get("sag", 0.0))
	var fall := float(a.get("fall", 0.0))
	var jw := float(a.get("jaw", 0.0))
	var hj := HJ0 + Vector3(3.4 * lunge - 0.4 * draw, 0, -0.78 * lunge * (1.0 - jw) - 0.1 * draw - 0.7 * sag + 0.5 * rear)
	hj = hj.lerp(Vector3(13.6, 0.6, -1.4), fall)
	var hp := -0.1 - 0.12 * lunge + 0.35 * jw * lunge + 0.12 * draw - 0.55 * rear * 0.42 - 0.25 * sag + float(a.get("hpitch", 0.0))
	hp = lerpf(hp, 0.02, fall)
	return M.sub(Tb, hj, float(a.get("hyaw", 0.0)) + 0.25 * fall, hp, 0.15 * fall)


## Neck: lofted armour from the chest to the head joint (Bezier), riveted dorsal plates, bronze collars, hydraulic neck
## rams and cable bundles either side (machine, not flesh).
static func _neck(S: Array, Tb: Dictionary, Th: Dictionary, glow: float) -> void:
	var p0 := Vector3(11.0, 0, -0.1)
	var p3: Vector3 = ML.sub_fwd(Th, Vector3(-0.35, 0, 0.1))
	var hd: Vector3 = ML.sub_fwd(Th, Vector3(1, 0, 0)) - ML.sub_fwd(Th, Vector3.ZERO)
	var p1 := p0 + Vector3(0.9, 0, -0.1)
	var p2 := p3 - hd * 0.8
	var rings: Array = []
	var cs: Array = []
	for i in 5:
		var t := i / 4.0
		var u := 1.0 - t
		var c := p0 * u * u * u + p1 * 3.0 * u * u * t + p2 * 3.0 * u * t * t + p3 * t * t * t
		cs.append(c)
		rings.append([c, lerpf(1.95, 2.1, t), lerpf(1.5, 1.65, t), lerpf(1.45, 1.55, t)])
	_loft(S, Tb, rings, K.ALLOY_K, false, false)
	var up := Vector3(0, 0, 1)
	for i in 4:
		var c: Vector3 = (cs[i] as Vector3).lerp(cs[i + 1], 0.5)
		var tp := lerpf(1.5, 1.05, (i + 0.5) / 4.0)
		var d: Vector3 = ((cs[i + 1] as Vector3) - (cs[i] as Vector3)).normalized()
		ML.panel(S, Tb, c + up * (tp + 0.06), (up - d * d.dot(up)).normalized(), d, lerpf(1.9, 1.3, i / 3.0), 1.15, 0.12, {"kind": "fang", "rim": 0.05, "rivets": 2,
			"runes": 2 if i % 2 == 0 else 0, "sigil": i == 1, "sig_k": 0.4, "glow": glow, "seed": 300 + i, "bias": 0.02})
	for sd: float in [1.0, -1.0]:
		ML.piston(S, Tb, Vector3(9.9, sd * 1.75, 0.6), (cs[3] as Vector3) + Vector3(0, sd * 1.05, 0.35), 0.2, {"bias": 0.02})
		ML.cables(S, Tb, Vector3(10.2, sd * 1.6, -0.6), (cs[4] as Vector3) + Vector3(0, sd * 0.95, -0.4), 3, 0.08, 0.25, up, {"bias": 0.015})
		var pt := M.part(S, 1, 0.02)
		for i in [1, 3]:
			var c2: Vector3 = cs[i]
			M.cyl(pt, Tb, c2 + Vector3(0, sd * lerpf(1.95, 1.3, i / 4.0) * 0.98, 0), Vector3(0, sd, 0), 0.3, 0.06, 6, K.rp(K.BRONZE), {}, PI / 6.0)


## ---- head (ZQ1 armoured cobra head, AQ4 android sensor-array face): a big, blunt faceted skull (HK scale), a sloped face
## plate carrying the 7-lens android array + slits, 3-lens cheek arrays (never one eye), brow scale plates swept back (no
## horns), bronze upper fangs, and the heavy armoured underslung crusher jaw on actuator hinges with pistons; the maw glows
## when open.
static func _head(S: Array, Th: Dictionary, a: Dictionary, glow: float) -> Array:
	var k := HK
	var jaw := clampf(float(a.get("jaw", 0.0)) + 0.35 * float(a.get("fall", 0.0)), 0.0, 1.0)
	var flick := int(a.get("flick", -1))
	var gg := clampf(glow + 0.25 * float(a.get("flare", 0.0)), 0.0, 1.0)
	var up := Vector3(0, 0, 1)
	_loft(S, Th, [[Vector3(-0.3, 0, 0.15) * k, 1.3 * k, 0.95 * k, 0.5 * k], [Vector3(1.0, 0, 0.2) * k, 1.45 * k, 1.0 * k, 0.5 * k], [Vector3(2.1, 0, 0.05) * k, 1.25 * k, 0.75 * k, 0.5 * k],
		[Vector3(2.75, 0, -0.05) * k, 0.95 * k, 0.55 * k, 0.42 * k]], K.ALLOY_K)
	var fwd := Vector3(0.86, 0, 0.5)
	var fu := Vector3(-0.5, 0, 0.86)
	ML.panel(S, Th, Vector3(2.88, 0, 0.12) * k, fwd, fu, 2.05 * k, 1.35 * k, 0.14 * k, {"kind": "hex", "split": 2, "rim": 0.07, "rivets": 4, "rr": 0.06, "bias": 0.02, "lines": 1})
	var sa := ML.sensor_array(S, Th, Vector3(2.98, 0, 0.18) * k, fwd, fu, 1.75 * k, "face", {"glow": gg, "flick": flick, "bias": 0.03})
	var eyes: Array = []
	for p: Vector3 in sa.lenses:
		eyes.append(M.wm(Th, p))
	for sd: float in [1.0, -1.0]:
		ML.sensor_array(S, Th, Vector3(1.55, sd * 1.42, 0.38) * k, Vector3(0.35, sd, 0.2).normalized(), up, 0.62 * k, "turret", {"glow": gg, "flick": flick, "bias": 0.02})
		ML.panel(S, Th, Vector3(1.0, sd * 0.62, 1.12) * k, Vector3(0, sd * 0.35, 1).normalized(), Vector3(-1, 0, -0.08).normalized(), 1.05 * k, 2.2 * k, 0.1 * k, {"kind": "fang",
			"rim": 0.05, "rivets": 3, "runes": 2, "glow": glow, "seed": 320, "bias": 0.025})
		ML.panel(S, Th, Vector3(1.2, sd * 1.4, 0.0) * k, Vector3(0, sd, -0.1), Vector3(1, 0, 0), 0.7 * k, 2.1 * k, 0.1 * k, {"kind": "wedge", "rim": 0.05, "rivets": 3, "team": true,
			"team_k": Vector2(0.5, 0.55), "bias": 0.025})
		ML.rune_line(S, Th, Vector3(0.2, sd * 1.47, 0.5) * k, Vector3(2.3, sd * 1.22, 0.42) * k, Vector3(0, sd, 0.2).normalized(), 0.1, gg, 4, 340)
	ML.panel(S, Th, Vector3(0.9, 0, 1.22) * k, up, Vector3(1, 0, 0), 0.9 * k, 1.6 * k, 0.08 * k, {"kind": "hex", "rivets": 0, "sigil": true, "sig_k": 0.55, "glow": glow, "bias": 0.03})
	var pt := M.part(S, 1, 0.02)
	for sd: float in [1.0, -1.0]:
		for i in 4:
			var b := Vector3(1.3 + 0.5 * i, sd * (0.98 - 0.08 * i), -0.42) * k
			H.spike(pt, Th, b, b + Vector3(0.05, 0, -0.28 - 0.04 * (3 - i)) * k, 0.08 * k, K.rp(K.BRONZE_L))
		H.spike(pt, Th, Vector3(2.85, sd * 0.55, -0.4) * k, Vector3(2.95, sd * 0.5, -0.95) * k, 0.12 * k, K.rp(K.BRONZE_L))
	# lower jaw: hinged at the cheek, opens downward
	var hinge := Vector3(0.25, 0, -0.45) * k
	var Tj := M.sub(Th, hinge, 0.0, -0.55 * jaw, 0.0)
	_loft(S, Tj, [[Vector3(-0.1, 0, -0.15) * k, 1.25 * k, 0.25 * k, 0.55 * k], [Vector3(1.6, 0, -0.25) * k, 1.22 * k, 0.25 * k, 0.62 * k],
		[Vector3(2.9, 0, -0.2) * k, 0.98 * k, 0.25 * k, 0.52 * k], [Vector3(3.35, 0, -0.12) * k, 0.7 * k, 0.22 * k, 0.36 * k]], K.ALLOY)
	ML.panel(S, Tj, Vector3(1.6, 0, -0.84) * k, Vector3(0, 0, -1), Vector3(1, 0, 0), 1.6 * k, 2.9 * k, 0.14 * k, {"kind": "fang", "split": 2, "rim": 0.07, "rivets": 4, "sigil": true,
		"sig_k": 0.4, "glow": glow, "bias": 0.02})
	var pj := M.part(S, 1, 0.025)
	for sd: float in [1.0, -1.0]:
		ML.panel(S, Tj, Vector3(1.6, sd * 1.12, -0.32) * k, Vector3(0, sd, -0.25).normalized(), Vector3(1, 0, 0), 0.7 * k, 2.7 * k, 0.1 * k, {"kind": "wedge", "rim": 0.05,
			"rivets": 4, "runes": 3, "glow": glow, "seed": 330, "bias": 0.025})
		for i in 5:
			var b := Vector3(0.75 + 0.55 * i, sd * (0.92 - 0.05 * i), 0.08) * k
			H.spike(pj, Tj, b, b + Vector3(0.04, 0, 0.3 + 0.04 * i) * k, 0.09 * k, K.rp(K.BRONZE_L))
		ML.actuator(S, Th, hinge + Vector3(0, sd * 1.28, 0) * k, Vector3(0, 1, 0), 0.42 * k, 0.14 * k, glow, {"bias": 0.03})
		ML.piston(S, Th, Vector3(-0.35, sd * 1.25, 0.35) * k, ML.sub_fwd(Tj, Vector3(1.0, sd * 1.25, -0.45) * k), 0.12 * k, {"bias": 0.03})
	H.spike(pj, Tj, Vector3(3.3, 0.3, 0.0) * k, Vector3(3.45, 0.28, 0.45) * k, 0.12 * k, K.rp(K.BRONZE_L))
	H.spike(pj, Tj, Vector3(3.3, -0.3, 0.0) * k, Vector3(3.45, -0.28, 0.45) * k, 0.12 * k, K.rp(K.BRONZE_L))
	if jaw > 0.12:
		var q0 := Vector3(0.4, 0, -0.42) * k
		M.face(M.part(S, 1, 0.01), Th, [q0 + Vector3(0, 0.85, 0) * k, q0 + Vector3(0, -0.85, 0) * k, ML.sub_fwd(Tj, Vector3(0.6, -0.8, 0.1) * k), ML.sub_fwd(Tj, Vector3(0.6, 0.8, 0.1) * k)],
			q0 + Vector3(0, 0, 1.0) * k, K.rp(ML.RECESS))
		M.cyl(M.part(S, 1, 0.02), Th, q0 + Vector3(0.05, 0, -0.15 * jaw) * k, Vector3(1, 0, 0), 0.32 * k, 0.05 * k, 6, K.rp(ML.gl(gg)), ML.gopt(gg))
	return eyes


## ---- cobra hood (ZQ1, ZQ2 flare; r3c owner ZQ7 "hood folds at rest"): a dish of radial riveted armour plates on bronze ribs
## round the neck, root actuators, bronze blade rims; inner faces carry team enamel (front read), the coiled-serpent sigils and
## rune arcs. hood 0..1 spreads and lengthens the dish (to ~12 m r2); the plates the main cannon passes over are cut short.
## hood -1 (rest, the default): like a real cobra the hood lies back FOLDED along the neck, below the riders: each side's 7 plates
## shingle back along the neck top / side (upper plates face up, lower ones out), bronze ribs on top, tips on the shoulders in
## front of the deck (below the saddle line), a centre channel left clear for the reins; the solid side plate becomes a cheek
## guard on the neck flank. hood -1..0 blends folded -> rest dish (the flare wind-up frames).
static func _hood(S: Array, Tb: Dictionary, Th: Dictionary, a: Dictionary, glow: float) -> void:
	var hood := float(a.get("hood", -1.0))
	var fold := clampf(-hood, 0.0, 1.0)
	var fl := clampf(hood, 0.0, 1.0)
	var lean := 0.3
	var nf := Vector3(cos(lean), 0, sin(lean))
	var vu := Vector3(-sin(lean), 0, cos(lean))
	var ul := Vector3(0, 1, 0)
	var hc := Vector3(-1.7, 0, -0.45 + 0.45 * fl)
	var gv := clampf(glow + 0.3 * fl, 0.0, 1.0)
	# cannon line in head coordinates (notch)
	var el := float(a.get("elev", 0.08))
	var cb: Vector3 = ML.sub_inv(Th, TR - Vector3(cos(el), 0, sin(el)) * 1.8)
	var cd: Vector3 = ML.sub_inv_dir(Th, Vector3(cos(el), 0, sin(el)))
	var nth := 999.0
	var nrr := 0.0
	var dn := cd.dot(nf)
	if absf(dn) > 0.05:
		var t := (hc - cb).dot(nf) / dn
		if t > 0.0 and t < 10.0:
			var hp := cb + cd * t - hc
			nth = rad_to_deg(atan2(hp.dot(ul), hp.dot(vu)))
			nrr = Vector2(hp.dot(ul), hp.dot(vu)).length()
	var TH: Array = [9.0, 27.0, 45.0, 64.0, 84.0, 106.0, 130.0]
	var LN: Array = [6.8, 6.4, 5.3, 4.1, 3.1, 2.4, 1.8]
	for sd: float in [1.0, -1.0]:
		for i in 7:
			var th: float = TH[i] * sd * (1.0 + 0.16 * fl)
			var L: float = LN[i] * (1.0 + (0.35 if i < 5 else 0.15) * fl)
			var dth := absf(th - nth)
			if fold < 0.5 and dth < 11.5 + rad_to_deg(atan2(0.8, maxf(nrr, 0.5))):
				L = clampf(nrr - 1.0, 1.7, L)
			var ra := deg_to_rad(th)
			var rd := (vu * cos(ra) + ul * sin(ra)).normalized()
			var r0 := 1.3
			var c := hc + rd * (r0 + L) * 0.5
			var n := (nf - rd * 0.28).normalized()
			var pl := L - r0
			var pw := 0.42 * L + 0.3
			var rb0 := hc + rd * r0 - nf * 0.2
			var rb1 := hc + rd * (L * 0.96) - nf * 0.18
			var tip := hc + rd * L
			var ap := hc + rd * (r0 + 0.2) - nf * 0.15
			if fold > 0.0:
				var R := Vector3(-1.6 - 0.1 * i, sd * (1.0 + 0.17 * i), 1.95 - 0.33 * i)
				var rf := Vector3(-1.0, sd * 0.12, 0.2 - 0.05 * i).normalized()
				var Lf := 2.7 - 0.12 * i
				var ai := 0.2 + 0.22 * i
				var nfo := Vector3(0.0, sd * sin(ai), cos(ai))
				c = c.lerp(R + rf * Lf * 0.5, fold)
				rd = rd.lerp(rf, fold).normalized()
				n = n.lerp(nfo, fold)
				pl = lerpf(pl, Lf, fold)
				pw = lerpf(pw, 1.05, fold)
				rb0 = rb0.lerp(R + rf * 0.15 + nfo * 0.17, fold)
				rb1 = rb1.lerp(R + rf * (Lf * 0.95) + nfo * 0.17, fold)
				tip = tip.lerp(R + rf * Lf, fold)
				ap = ap.lerp(R + rf * 0.3 - nfo * 0.05, fold)
			n = (n - rd * n.dot(rd)).normalized()
			var team := i == 2 or i == 4
			var sig := i == 0
			ML.panel(S, Th, c, n, -rd, pw, pl, 0.24, {"kind": "wedge", "split": 2, "rim": 0.06, "rivets": 3, "team": team, "team_k": Vector2(0.55, 0.5),
				"sigil": sig, "sig_k": 0.5, "runes": 0 if (team or sig) else 3, "glow": glow, "seed": 400 + i + (10 if sd < 0.0 else 0), "bias": 0.02, "lines": 2})
			# bronze rib spar behind the plate (on top of the stack when folded) + blade rim at the tip
			ML.shell(S, Th, rb0, rb1, n, Vector2(0.12, 0.1), Vector2(0.07, 0.06), {"col": K.BRONZE, "bias": 0.01})
			var tp2 := tip + n * 0.08
			var tw := pw * 0.5
			var e := n.cross(rd).normalized()
			ML.shell(S, Th, tp2 + e * tw, tp2 - e * tw, rd, Vector2(0.06, 0.05), Vector2(0.06, 0.05), {"col": K.BRONZE_L, "bias": 0.03})
			if i % 2 == 1:
				ML.actuator(S, Th, ap, e, 0.26, 0.1, glow, {"bias": 0.02})
			# r3: no tip spikes (the side read was a crest of thin spikes)
		# rune arcs on the inner hood (dish only)
		if fold < 0.5:
			for k in 3:
				var a0 := deg_to_rad(sd * (20.0 + 30.0 * k) * (1.0 + 0.16 * fl))
				var a1 := deg_to_rad(sd * (40.0 + 30.0 * k) * (1.0 + 0.16 * fl))
				var rr := 2.5 * (1.0 + 0.3 * fl)
				var pa := hc + (vu * cos(a0) + ul * sin(a0)) * rr + nf * 0.2
				var pb := hc + (vu * cos(a1) + ul * sin(a1)) * rr + nf * 0.2
				ML.rune_line(S, Th, pa, pb, nf, 0.1, gv, 3, 410 + k)
		# r3 solid hood side plate (edge-on from the side the dish reads as one armoured plate); folded: cheek guard on the neck flank
		var hk := 1.0 + 0.3 * fl
		var spc := (hc + vu * 3.5 * hk + ul * sd * 0.3 + nf * 0.2).lerp(Vector3(-2.0, sd * 2.4, 0.85), fold)
		var spn := (ul * sd).lerp(Vector3(0.0, sd, 0.3).normalized(), fold).normalized()
		var spu := vu.lerp(Vector3(-1.0, 0.0, 0.08).normalized(), fold)
		spu = (spu - spn * spu.dot(spn)).normalized()
		ML.panel(S, Th, spc, spn, spu, lerpf(2.0, 1.15, fold), lerpf(4.4 * hk, 2.4, fold), 0.3, {"kind": "fang", "split": 2, "rim": 0.07, "rivets": 4,
			"team": sd > 0.0, "team_k": Vector2(0.5, 0.5), "sigil": sd < 0.0, "sig_k": 0.45, "runes": 3, "glow": glow, "seed": 430, "bias": 0.015, "lines": 2})
		# r3c: the bridle rings moved off the hood to the neck root (_riders)


## ---- tail (ORCH default, ZQ3: heavy armoured brace, no tail attack): lofted faceted segments tapering from the rump,
## riveted dorsal and side plates (team bands), a bronze-edged dorsal blade ridge and an armoured anchor spade at the tip.
## It is held off the ground; in artillery mode it plants (dep) and the spade digs in.
static func _tail(S: Array, T: Dictionary, a: Dictionary, glow: float, hz: float, pitch: float, yaw: float, roll: float) -> void:
	var dep := float(a.get("dep", 0.0))
	var fall := float(a.get("fall", 0.0))
	var ty := float(a.get("tsway", 0.0))
	var Tt := M.sub(T, Vector3(XO, 0, hz), yaw, 0.0, roll)
	var z0 := 0.1 - 1.1 * sin(pitch)
	var tipz := lerpf(lerpf(2.3, 0.35, dep), 0.4, fall) - hz
	ty += 0.3 * (1.0 - dep)
	var n := 7
	var rings: Array = []
	var cs: Array = []
	for i in n:
		var t := i / float(n - 1)
		var x := -1.1 - 6.6 * t
		var z := z0 + (tipz - z0) * pow(t, 1.35)
		var p := Vector3(x + 1.1, 0, 0).rotated(Vector3(0, 0, 1), ty * pow(t, 1.6) + 0.2 * fall * t) + Vector3(-1.1, 0, z)
		cs.append(p)
		rings.append([p, lerpf(1.75, 0.4, t), lerpf(1.35, 0.32, t), lerpf(1.3, 0.3, t)])
	_loft(S, Tt, rings, K.ALLOY_K, false, true)
	var up := Vector3(0, 0, 1)
	for i in n - 1:
		var c: Vector3 = (cs[i] as Vector3).lerp(cs[i + 1], 0.5)
		var t := (i + 0.5) / float(n - 1)
		var hw := lerpf(1.75, 0.4, t)
		var tp := lerpf(1.35, 0.32, t)
		var d: Vector3 = ((cs[i + 1] as Vector3) - (cs[i] as Vector3)).normalized()
		var nu := (up - d * d.dot(up)).normalized()
		var sv := nu.cross(d).normalized()
		ML.panel(S, Tt, c + nu * (tp + 0.05), nu, d, hw * 1.25, 1.05, 0.1, {"kind": "fang", "rim": 0.04, "rivets": 2, "team": i == 1 or i == 3, "team_k": Vector2(0.5, 0.5),
			"runes": 0 if (i == 1 or i == 3) else 2, "sigil": i == 2, "sig_k": 0.5, "glow": glow, "seed": 500 + i, "bias": 0.02})
		for sd: float in [1.0, -1.0]:
			ML.panel(S, Tt, c + sv * sd * hw * 0.92, (sv * sd + nu * 0.15).normalized(), d, tp * 1.3, 1.0, 0.08, {"kind": "rect", "rivets": 2, "runes": 1 if i % 2 == 0 else 0,
				"glow": glow, "seed": 520 + i, "bias": 0.015})
		ML.panel(S, Tt, c + nu * (tp + 0.42), sv, (d * 0.6 + nu).normalized(), 0.75 * (1.0 - 0.5 * t), 0.7 * (1.0 - 0.4 * t), 0.08, {"kind": "fang", "rim": 0.03, "rivets": 0,
			"bias": 0.025})
	# anchor spade at the tip
	var tipc: Vector3 = cs[n - 1]
	var td: Vector3 = (tipc - (cs[n - 2] as Vector3)).normalized()
	var pt := M.part(S, 1, 0.02)
	var sp_n := Vector3(0, 0, 1).cross(td).normalized()
	H.shard_n(pt, Tt, tipc + td * 0.75 - up * 0.1 * dep, sp_n, (td - up * (0.2 + 0.9 * dep)).normalized(), [Vector2(-0.55, -0.7), Vector2(0.55, -0.7), Vector2(0.3, 0.6),
		Vector2(0.0, 1.0), Vector2(-0.3, 0.6)], 0.12, K.rp(K.BRONZE))
	if dep > 0.3:
		ML.piston(S, Tt, (cs[n - 3] as Vector3) - up * 0.3, tipc + td * 0.4 - up * 0.2, 0.12, {"bias": 0.02})


## ---- legs (ZQ2 massive, ZQ1 sprawl): 4 armoured legs out to the sides, knees high (ML.leg "plant", knee forced out
## and up), r 1.3-1.4 m thighs, 4-toe clawed feet; each with a riveted hip pauldron, twin hydraulic lift rams from the
## hull to the thigh and an outward knee spur. Walk: diagonal pairs. Siege: feet splay, bronze anchor piles driven.
## Claw stomp: forefeet raised high with the claws spread, then slammed.
static func _legs(S: Array, T: Dictionary, Tb: Dictionary, a: Dictionary, glow: float, tg: Dictionary) -> void:
	var stride := float(a.get("stride", 0.0))
	var ph := float(a.get("ph", 0.0))
	var dep := float(a.get("dep", 0.0))
	var gar := float(a.get("gar", 0.0))
	var fall := float(a.get("fall", 0.0))
	var rear := float(a.get("rear", 0.0))
	var slam := float(a.get("slam", 0.0))
	var claw := float(a.get("claw", 0.0))
	var offs: Array = [0.0, 0.5, 0.5, 0.0]
	var up := Vector3(0, 0, 1)
	var pt := M.part(S, 1, 0.02)
	for k in 4:
		var L: Array = LEGS[k]
		var hx: float = L[0]
		var sd: float = L[1]
		var front: bool = L[2]
		var i0 := S.size()
		var hb := Vector3(hx, sd * (2.35 if front else 2.25), -0.25)
		var hip: Vector3 = ML.sub_fwd(Tb, hb)
		var ft := Vector3(XO + (10.5 if front else 0.2), sd * (7.9 if front else 7.8), 0.0)
		if front:
			ft += Vector3(1.2, sd * 3.0, 0) * clampf(2.0 * (float(a.get("lunge", 0.0)) + float(a.get("draw", 0.0))), 0.0, 1.0)
		else:
			ft += Vector3(0.6, sd * 3.6, 0) * rear * (1.0 - slam)
			# M8 s13: rear-leg brace while the hood flares or the front rears (legvis: the far rear leg hid behind the flared
			# hood / reared chest in claw_stomp, jaw_crush f1 and the flared pose). Feet only move out and back; no new parts.
			ft += Vector3(3.6 * rear, sd * 2.0 * maxf(clampf(float(a.get("hood", 0.0)), 0.0, 1.0), rear), 0)   # forward + out: across the 3/4 line of sight
		ft += Vector3((0.7 if front else -0.7) * dep, sd * 1.0 * dep, 0) + Vector3(0, sd * 0.4 * gar, 0)
		if stride > 0.0:
			var off: float = offs[k]
			var g := K.gait(ph + off, stride, 0.9, 0.62)
			ft += Vector3(g.x, 0.0, g.y)
		if front and rear > 0.0:
			var lift: Vector3 = ML.sub_fwd(Tb, Vector3(14.0, sd * 7.6, -4.0 + 1.2 * claw))
			ft = ft.lerp(lift, rear * (1.0 - slam))
		if front and slam > 0.0:
			ft += Vector3(1.6 * slam, sd * 1.6 * slam, 0)
		if fall > 0.0:
			ft = ft.lerp(Vector3(ft.x + (1.0 if front else -1.0), sd * 9.2, 0.0), fall)
		var fa := (0.35 if front else 0.55) + 0.35 * claw * (1.0 if front else 0.0)
		var f := Vector3(cos(fa), sd * sin(fa), 0.0)
		var r := (1.3 if front else 1.4) * LK   # r3: x1.35 thicker
		var lg := ML.leg(S, T, hip, ft, f, r, {"lens": [5.0, 4.8, 0.5], "kind": "plant", "knee_out": 3.0 * sd, "side": sd, "team": true, "glow": glow, "toes": 4,
			"foot_l": 4.6, "sigil": true, "seed": 90 + 10 * k})
		var kn: Vector3 = lg.knee
		# hip socket drum + pauldron
		ML.actuator(S, Tb, hb, Vector3(0, sd, 0), 1.35 * LK, 0.65, glow, {"bias": 0.02})
		# twin lift rams hull -> thigh
		for s2: float in [1.0, -1.0]:
			var rb: Vector3 = ML.sub_fwd(Tb, hb + Vector3(s2 * 1.4, -sd * 0.35, 1.35))
			ML.piston(S, T, rb, hip.lerp(kn, 0.62) + up * 1.25 + Vector3(s2 * 0.95, 0, 0), 0.36, {"bias": 0.02})
		# knee spur (outward, never up at the head)
		var ko := Vector3(0, sd, 0)
		H.spike(pt, T, kn + ko * (r + 0.2) + up * 0.5, kn + ko * (r + 1.4) + up * 0.9, 0.26, K.rp(K.BRONZE_L))
		_leg_armour(S, T, hip, kn, lg.ankle, ft, f, sd, r, glow, k)
		# siege anchor piles through the feet
		if dep > 0.05:
			var sdv := up.cross(f).normalized()
			for j in 2:
				var pp := ft + f * 0.4 + sdv * (j * 2.0 - 1.0) * 0.8
				M.cyl(pt, T, pp + up * 1.3, up, 0.32, 0.38, 6, K.rp(K.BRONZE), {}, PI / 6.0)
				H.spike(pt, T, pp + up * (2.1 - 0.6 * dep), pp + up * (0.9 - 1.6 * dep), 0.22, K.rp(K.BRONZE_L))
		(tg.legs as Array).append([i0, S.size()])
		(tg.leg_axes as Array).append([M.wm(T, hip), M.wm(T, kn), M.wm(T, lg.ankle), r])


## ---- garrison (ZQ1 belly drop, AQ7 5 warriors): the belly's left keel door is the ramp: it swings down and out between
## the left legs (riveted leaves, sigil + team, bronze treads), the bay behind glows (lattice-lit); the hull kneels; 5 Vhessar
## warriors (kit predators) file down the ramp and fan out.
static func _garrison(S: Array, T: Dictionary, Tb: Dictionary, a: Dictionary, glow: float, hz: float, tg: Dictionary) -> void:
	var hatch := float(a.get("hatch", 0.0))
	var s := _sec_at(5.2)
	var hw: float = s[2]
	var bt: float = s[4]
	var hg := Vector3(5.2, 0.86 * hw, float(s[1]) - 0.55 * bt)
	var hgw: Vector3 = M.wm(Tb, hg)
	var RL := 3.7
	var phi_open := -asin(clampf((hgw.z - 0.05) / RL, 0.0, 1.0))
	var phi := lerpf(deg_to_rad(191.0), TAU + phi_open, hatch)
	var d := Vector3(0, cos(phi), sin(phi))
	var n := Vector3(0, -sin(phi), cos(phi))
	var i0 := S.size()
	ML.panel(S, Tb, hg + d * RL * 0.5 + n * 0.08, n, d, 3.5, RL, 0.16, {"split": 2, "rim": 0.06, "rivets": 3, "sigil": true, "sig_k": 0.4, "sig_at": Vector2(0.0, 0.25),
		"team": true, "team_k": Vector2(0.5, 0.3), "team_at": Vector2(0.0, -0.22), "glow": glow, "bias": 0.03})
	ML.actuator(S, Tb, hg, Vector3(1, 0, 0), 0.3, 1.8, glow, {"bias": 0.03})
	var pt := M.part(S, 1, 0.03)
	if hatch > 0.05:
		for j in int(RL / 0.55):
			M.cyl(pt, Tb, hg + d * (0.35 + 0.55 * j) + n * 0.2, Vector3(1, 0, 0), 0.05, 1.5, 6, K.rp(K.BRONZE))
		# lit bay in the belly
		var cz := float(s[1]) - bt * 0.97
		M.face(M.part(S, 1, 0.02), Tb, [Vector3(3.5, 1.4, cz), Vector3(6.9, 1.4, cz), Vector3(6.9, -0.5, cz), Vector3(3.5, -0.5, cz)], Vector3(5.2, 0.4, cz + 1.0), K.rp(ML.RECESS))
		for j in 3:
			var y := 1.1 - 0.7 * j
			ML.rune_line(S, Tb, Vector3(3.8, y, cz - 0.02), Vector3(6.6, y, cz - 0.02), Vector3(0, 0, -1), 0.1, glow, 0)
	tg["ramp"] = [i0, S.size(), M.wm(Tb, hg)]
	var march := float(a.get("march", 0.0))
	if march > 0.0 and hatch > 0.8:
		var foot: Vector3 = ML.sub_fwd(Tb, hg + d * RL)
		for i in 5:
			var u := clampf(march * 2.0 - i * 0.25, 0.0, 1.4)
			if u <= 0.02:
				continue
			var p: Vector3
			if u <= 1.0:
				p = ML.sub_fwd(Tb, hg + d * (0.6 + (RL - 0.8) * u) + n * 0.15)
			else:
				p = Vector3(foot.x + (i - 2) * 1.1 * (u - 1.0) / 0.4, foot.y + (u - 1.0) * 5.0, 0.0)
			(tg.crew as Array).append([p, PI * 0.5 + (i - 2) * 0.12, 0.22 * i])   # r3: built true size after the scale (build)


## Effects: dust rings (all feet / forefeet slam / jaw crush), disrupted sparks.
static func _fx(S: Array, T: Dictionary, Tb: Dictionary, Th: Dictionary, a: Dictionary) -> void:
	if not K.FX:
		return
	var dep := float(a.get("dep", 0.0))
	if a.has("hit"):
		var h := float(a.hit)
		for L: Array in LEGS:
			var front: bool = L[2]
			var sd: float = L[1]
			var c := Vector3(XO + (10.5 if front else 0.2) + (0.7 if front else -0.7) * dep, sd * ((7.9 if front else 7.8) + 1.0 * dep), 0.0)
			AL.hover_shadow(S, T, c, Vector2(1.4 + 2.4 * h, 1.4 + 2.4 * h), 0.8)
	if a.has("fhit"):
		var h := float(a.fhit)
		for sd: float in [1.0, -1.0]:
			var c := Vector3(XO + 10.5 + 1.6, sd * 9.5, 0.0)
			AL.hover_shadow(S, T, c, Vector2(2.0 + 3.5 * h, 2.0 + 3.5 * h), 0.9)
			ML.sweep_arc(S, T, c + Vector3(0, 0, 0.15), Vector3(1, 0, 0), Vector3(0, 1, 0), 1.6 + 3.2 * h, 0.0, TAU * 0.98, 0.35)
	if a.has("jhit"):
		var h := float(a.jhit)
		var c: Vector3 = M.wm(Th, Vector3(3.4 * HK, 0, -1.0))
		var cl := Vector3(c.x, c.y, 0.0)
		AL.hover_shadow(S, M.pose(T.o, 0.0), cl, Vector2(1.5 + 2.5 * h, 1.5 + 2.5 * h), 0.9)
	if float(a.get("spark", 0.0)) > 0.0:
		var pts: Array = [M.wm(Tb, Vector3(1.45, 0, 2.2)), M.wm(Th, Vector3(2.9 * HK, 0, 0.2)), M.wm(Tb, Vector3(6.9, 2.7, 0.8)), M.wm(Tb, Vector3(6.9, -2.7, 0.8)),
			M.wm(Tb, Vector3(7.6, 1.5, 5.8)), M.wm(Tb, TR + Vector3(3.0, 0, 0))]
		AL.sparks(S, M.pose(T.o, 0.0), pts, int(a.get("sseed", 0)), float(a.spark))


## Scale pose only: the approved Ravager (~6 m) and a Viper tactician (~3 m) beside the titan, loaded read-only at run time.
static func _refs(S: Array, T: Dictionary) -> void:
	var RV = load("res://tools/art/g18_vh2_ai_ravager.gd")
	if RV != null:
		var rp: Dictionary = RV.poses()
		RV.build(S, M.sub(T, Vector3(24.0, 4.0, 0), 2.2), rp[rp.keys()[0]])
	var VP = load("res://tools/art/g18_vh2_viper_tactician.gd")
	if VP != null:
		var vp: Dictionary = VP.poses()
		VP.build(S, M.sub(T, Vector3(19.0, 5.5, 0), 2.2), vp[vp.keys()[0]])


## ---- r3 helpers
static func _sw(O: Vector3, p: Vector3) -> Vector3:
	return O + (p - O) * SC


## Scales (k, about O) then moves (off) every part from index i0: faces, decals and the depth sums.
static func _xf_parts(S: Array, i0: int, O: Vector3, k: float, off: Vector3) -> void:
	for i in range(i0, S.size()):
		var p: Dictionary = S[i]
		for fc: Dictionary in p.f:
			var w: PackedVector3Array = fc.w
			for j in w.size():
				w[j] = O + (w[j] - O) * k + off
			fc["w"] = w
			fc["c"] = O + ((fc.c as Vector3) - O) * k + off
		for d: Dictionary in p.dec:
			if d.has("a"):
				d["a"] = O + ((d.a as Vector3) - O) * k + off
			if d.has("b"):
				d["b"] = O + ((d.b as Vector3) - O) * k + off
			if d.has("w"):
				var w2: PackedVector3Array = d.w
				for j in w2.size():
					w2[j] = O + (w2[j] - O) * k + off
				d["w"] = w2
		var nn := float(p.n)
		p["sum"] = O * nn + ((p.sum as Vector3) - O * nn) * k + off * nn


## Drops the faces (and decals) of one rider body part whose centre lies below z (the standing legs inside the saddle).
static func _cull_part(p: Dictionary, z: float) -> void:
	var keep: Array = []
	var sm := Vector3.ZERO
	for fc: Dictionary in p.f:
		if (fc.c as Vector3).z >= z:
			keep.append(fc)
			sm += fc.c as Vector3
	p["f"] = keep
	var kd: Array = []
	if not keep.is_empty():
		for d: Dictionary in p.dec:
			var q := Vector3(0, 0, z)
			if d.has("a"):
				q = d.a
			elif d.has("w") and (d.w as PackedVector3Array).size() > 0:
				q = (d.w as PackedVector3Array)[0]
			if q.z >= z:
				kd.append(d)
	p["dec"] = kd
	if not p.has("draw"):
		p["sum"] = sm
		p["n"] = keep.size()


static func _nb(U, nm: String, yaw: float, pz: Dictionary) -> int:
	if not _NB.has(nm):
		var S3: Array = []
		VL.body(S3, M.pose(Vector2.ZERO, yaw), U.SP, pz, {})
		_NB[nm] = S3.size()
	return int(_NB[nm])


## Bridle ring (head frame) at the hood base behind the dish, side sd.
static func _ring_local(a: Dictionary, sd: float) -> Vector3:
	var hood := float(a.get("hood", 0.0))
	var fold := clampf(-hood, 0.0, 1.0)
	var fl := clampf(hood, 0.0, 1.0)
	var lean := 0.3 + 0.5 * fold
	var nf := Vector3(cos(lean), 0, sin(lean))
	var vu := Vector3(-sin(lean), 0, cos(lean))
	return Vector3(-1.7, 0, -0.45 + 0.45 * fl) + Vector3(0, sd * 1.5, 0) - nf * 0.45 + vu * 0.35


## ---- r3 riders (ZQ5): 4 saddles in a row on the riding deck; the approved Viper squad (read-only unit files) seated at true
## size with the approved neutral upper body (weapons forward / low, glaives and blades sheathed low: rider horn rule); the
## standing legs are culled inside the saddle and seated legs drawn astride (stirrups). The Tactician in front holds the
## reins (bronze chains to the bridle rings at the hood base). a.riders 0..4 (default 4); a.dis 0..1 (rider_dismount: off
## the saddle, down the left flank rungs, onto the ground; staggered front to back).
static func _riders(S: Array, T: Dictionary, Tb: Dictionary, Th: Dictionary, a: Dictionary, O: Vector3, glow: float, tg: Dictionary) -> void:
	var n := int(a.get("riders", 4))
	var dis := float(a.get("dis", 0.0))
	var fw := M.wdir(Tb, Vector3(1, 0, 0))
	var wyaw := atan2(fw.y, fw.x)
	var fh := Vector3(fw.x, fw.y, 0.0).normalized()
	var lv := M.wdir(Tb, Vector3(0, 1, 0))
	lv = Vector3(lv.x, lv.y, 0.0).normalized()
	var pit := float(Tb.pitch)
	var rol := float(Tb.roll)
	var lh0 := Vector3.ZERO
	var seated0 := false
	for i in 4:
		var Ts := M.pose(T.o, wyaw, _sw(O, M.wm(Tb, Vector3(SADX[i], DY, DZ))), pit, rol)
		var sd0 := S.size()
		_saddle(S, Ts, glow, i)
		(tg.saddles as Array).append([sd0, S.size()])
		if i >= n:
			continue
		var U = load("res://tools/art/g18_vh2_%s.gd" % RIDERS[i])
		if U == null:
			continue
		var u := clampf(dis * 1.45 - 0.15 * i, 0.0, 1.0)
		var P: Dictionary = U.poses()
		var pz: Dictionary = (P[P.keys()[0]] as Dictionary).duplicate(true)
		pz["crouch"] = 0.0
		pz["lean"] = 0.04
		pz["flare"] = 1.0
		if i == 2:   # M8 s13: the Heavy's own sprite-set pod mount and glaive sling (viper_heavy sets(): POD, sling 0.25), seated and
			pz["pod"] = Vector3(0.3, 0.1, -0.45)   # dismounting: the concept-pose pod stood upright over its hood (gap2 upright check,
			pz["sling"] = 0.25                      # facings 0-2 every frame; climb facing 7 horn +0.43 m)
		var yaw := wyaw + float(RYAW[i])
		var gp := Vector3.ZERO
		if u > 0.0:
			var B := M.wm(Ts, Vector3(0.0, 1.05, 0.0))
			var C := _sw(O, M.wm(Tb, Vector3(float(SADX[i]), 3.05, 0.1)))
			var C2 := Vector3(C.x, C.y, 0.0) + lv * 1.6
			var D := Vector3(C.x, C.y, 0.0) + lv * 10.0
			yaw = wyaw + PI * 0.5 + (HYAW_OFF if i == 2 else 0.0)
			if u <= 0.2:
				gp = B
			elif u <= 0.45:
				gp = B.lerp(C, (u - 0.2) / 0.25)
				pz["crouch"] = 0.1 if i == 2 else 0.4   # r3c: the Heavy climbs upright (crouched, its pod rose over its hood)
			elif u <= 0.6:
				var t := (u - 0.45) / 0.15
				gp = C.lerp(C2, t) + Vector3(0, 0, 0.6 * sin(t * PI))
				pz["crouch"] = 0.1 if i == 2 else 0.5
			elif u <= 0.85:
				gp = C2.lerp(D, (u - 0.6) / 0.25)
				pz["crouch"] = 0.1
			else:
				gp = D + fh * 1.2 * (u - 0.85) / 0.15
				yaw = wyaw + (HYAW_OFF if i == 2 else 0.0)
		var S2: Array = []
		var r: Dictionary = U.build(S2, M.pose(T.o, yaw), pz)
		var nb := _nb(U, RIDERS[i], yaw, pz)
		var off := gp
		if u <= 0.0:
			off = M.wm(Ts, Vector3(0.0, 0.0, SEAT)) - M.wm(r.T, Vector3.ZERO)
		_xf_parts(S2, 0, Vector3.ZERO, 1.0, off)
		var cut := M.wm(Ts, Vector3(0.0, 0.0, SEAT - 0.12)).z
		var j0 := S.size()
		var jb := j0
		for pi in S2.size():
			var p: Dictionary = S2[pi]
			if pi < nb and u <= 0.0:
				_cull_part(p, cut)
				if (p.f as Array).is_empty() and (p.dec as Array).is_empty() and not p.has("draw"):
					continue
			S.append(p)
			if pi < nb:
				jb = S.size()
		(tg.riders as Array).append({"unit": RIDERS[i], "i0": j0, "nb": jb, "i1": S.size(), "hd": M.wm(r.Th, Vector3(0.15, 0, 0)) + off,
			"hood": M.wm(r.Thd, Vector3.ZERO) + off, "seated": u <= 0.0, "u": u})
		if u <= 0.0:
			_straddle(S, Ts)
			if i == 0:
				seated0 = true
				lh0 = (r.lh as Vector3) + off
	if seated0:
		var T0 := M.pose(T.o, 0.0)
		var pr := M.part(S, 1, 0.05)
		var hb := lh0 - Vector3(0, 0, 0.04)
		var hs := Vector3(-fh.y, fh.x, 0.0)
		ML.shell(S, T0, hb - hs * 0.32, hb + hs * 0.32, Vector3(0, 0, 1), Vector2(0.06, 0.06), Vector2(0.06, 0.06), {"col": K.BRONZE_L, "bias": 0.05})
		for sd: float in [1.0, -1.0]:
			# r3c ZQ7: bridle rings on the neck root (withers), in the folded hood's centre channel and behind the flared dish, so the
			# reins stay attached whether the hood folds or flares (r3b rings sat on the hood back plate); bronze lug into the neck armour
			var rg := _sw(O, M.wm(Tb, Vector3(10.15, sd * 0.42, 2.35)))
			var rm := _sw(O, M.wm(Tb, Vector3(10.15, sd * 0.42, 1.7)))
			ML.shell(S, T0, rm, rg, fh, Vector2(0.13, 0.13), Vector2(0.1, 0.1), {"col": K.BRONZE, "bias": 0.05})
			M.cyl(pr, T0, rg - lv * sd * 0.06, lv * sd, 0.3, 0.12, 10, K.rp(K.BRONZE_L), {}, 0.0)
			var h := hb + hs * 0.3 * sd
			var mid := h.lerp(rg, 0.5) - Vector3(0, 0, 0.35)
			ML.shell(S, T0, h, mid, Vector3(0, 0, 1), Vector2(0.07, 0.07), Vector2(0.07, 0.07), {"col": K.BRONZE_L, "bias": 0.05})
			ML.shell(S, T0, mid, rg, Vector3(0, 0, 1), Vector2(0.07, 0.07), Vector2(0.07, 0.07), {"col": K.BRONZE_L, "bias": 0.05})
			for q in 7:
				var t := (q + 0.5) / 7.0
				var p := h.lerp(mid, t * 2.0) if t < 0.5 else mid.lerp(rg, t * 2.0 - 1.0)
				var dv := (mid - h).normalized() if t < 0.5 else (rg - mid).normalized()
				var ax := dv.cross(Vector3(0, 0, 1)).normalized() if q % 2 == 0 else Vector3(0, 0, 1).cross(dv).cross(dv).normalized()
				M.cyl(pr, T0, p - ax * 0.03, ax, 0.12, 0.06, 8, K.rp(K.BRONZE), {}, 0.0)


## r3 saddle (ZQ5 "vhessar sadles"), true metres in the saddle frame (x forward, z up, origin on the deck top): rune-etched
## black-green saddle tree and seat, a high bronze-trimmed cantle (backrest) with the coiled-serpent sigil, a pommel with a
## bronze grab bar, team saddle cloths over the deck sides, bronze stirrups on straps.
static func _saddle(S: Array, Ts: Dictionary, glow: float, i: int) -> void:
	var up := Vector3(0, 0, 1)
	var fx := Vector3(1, 0, 0)
	ML.shell(S, Ts, Vector3(-0.55, 0, 0.27), Vector3(0.6, 0, 0.27), up, Vector2(0.4, 0.28), Vector2(0.3, 0.25), {"col": K.ALLOY_K, "keel": 0.0, "bias": 0.02})
	ML.panel(S, Ts, Vector3(0.0, 0, 0.56), up, fx, 0.6, 0.95, 0.04, {"kind": "hex", "rivets": 4, "runes": 2, "glow": glow, "seed": 700 + i, "bias": 0.03})
	# r3b low cantle: 0.38 m above the seat (r3 0.73 m)
	ML.panel(S, Ts, Vector3(-0.62, 0, 0.74), Vector3(1, 0, 0.2).normalized(), up, 0.9, 0.38, 0.1, {"kind": "fang", "split": 2, "rim": 0.05, "rivets": 2, "team": true,
		"team_k": Vector2(0.8, 0.75), "glow": glow, "seed": 710 + i, "bias": 0.03})
	ML.shell(S, Ts, Vector3(-0.68, -0.44, 0.93), Vector3(-0.68, 0.44, 0.93), up, Vector2(0.05, 0.05), Vector2(0.05, 0.05), {"col": K.BRONZE_L, "bias": 0.04})
	for s2: float in [1.0, -1.0]:
		ML.shell(S, Ts, Vector3(-0.6, s2 * 0.45, 0.45), Vector3(-0.68, s2 * 0.44, 0.93), fx, Vector2(0.05, 0.05), Vector2(0.05, 0.05), {"col": K.BRONZE, "bias": 0.04})
	ML.shell(S, Ts, Vector3(0.58, 0, 0.47), Vector3(0.68, 0, 0.74), fx, Vector2(0.15, 0.13), Vector2(0.1, 0.09), {"col": K.ALLOY_K, "bias": 0.03})
	ML.shell(S, Ts, Vector3(0.72, -0.3, 0.8), Vector3(0.72, 0.3, 0.8), up, Vector2(0.045, 0.045), Vector2(0.045, 0.045), {"col": K.BRONZE_L, "bias": 0.045})
	for s2: float in [1.0, -1.0]:
		ML.shell(S, Ts, Vector3(0.66, s2 * 0.3, 0.56), Vector3(0.72, s2 * 0.3, 0.8), fx, Vector2(0.04, 0.04), Vector2(0.04, 0.04), {"col": K.BRONZE, "bias": 0.045})
	for sd: float in [1.0, -1.0]:
		ML.panel(S, Ts, Vector3(-0.05, sd * 0.62, -0.12), Vector3(0, sd, 0.1).normalized(), fx, 0.8, 1.1, 0.04, {"kind": "rect", "rim": 0.05, "rivets": 2, "team": true,
			"team_k": Vector2(0.8, 0.75), "bias": 0.03})
		ML.shell(S, Ts, Vector3(0.15, sd * 0.42, 0.35), Vector3(0.3, sd * 0.72, -0.66), fx, Vector2(0.03, 0.02), Vector2(0.03, 0.02), {"col": ML.DARK, "bias": 0.035})
		ML.shell(S, Ts, Vector3(0.14, sd * 0.74, -0.74), Vector3(0.5, sd * 0.74, -0.74), up, Vector2(0.06, 0.035), Vector2(0.06, 0.035), {"col": K.BRONZE_L, "bias": 0.04})
		for e: float in [0.14, 0.5]:
			ML.shell(S, Ts, Vector3(e, sd * 0.74, -0.74), Vector3(0.32, sd * 0.73, -0.6), up, Vector2(0.03, 0.03), Vector2(0.03, 0.03), {"col": K.BRONZE, "bias": 0.04})


## r3 seated rider legs (the Viper's standing legs are culled inside the saddle): armoured thighs over the saddle cloth,
## greaved shins down to clawed feet in the stirrups (Viper camo + alloy, bronze knee disc).
static func _straddle(S: Array, Ts: Dictionary) -> void:
	var up := Vector3(0, 0, 1)
	var fx := Vector3(1, 0, 0)
	var pt := M.part(S, 1, 0.04)
	for sd: float in [1.0, -1.0]:
		var h0 := Vector3(-0.05, sd * 0.2, 0.72)
		var kn := Vector3(0.38, sd * 0.6, 0.36)
		var an := Vector3(0.2, sd * 0.76, -0.5)
		var to := Vector3(0.52, sd * 0.76, -0.68)
		ML.shell(S, Ts, h0, kn, up, Vector2(0.2, 0.19), Vector2(0.15, 0.14), {"col": VL.CAMO_B, "keel": 0.0, "bias": 0.04})
		ML.shell(S, Ts, kn, an, fx, Vector2(0.13, 0.13), Vector2(0.09, 0.09), {"col": K.ALLOY_K, "bias": 0.04})
		ML.shell(S, Ts, an, to, up, Vector2(0.09, 0.07), Vector2(0.06, 0.05), {"col": K.ALLOY_K, "bias": 0.045})
		M.cyl(pt, Ts, kn + Vector3(0.1, sd * 0.04, 0.02), Vector3(1, sd * 0.3, 0.2).normalized(), 0.12, 0.04, 6, K.rp(K.BRONZE), {}, 0.0)
		for c in 3:
			H.spike(pt, Ts, to + Vector3(0.0, sd * (c - 1) * 0.05, 0.0), to + Vector3(0.2, sd * (c - 1) * 0.07, -0.07), 0.035, K.rp(VL.BONE_W))


## r3 leg armour (ZQ5 "beefier and more armored"): 3 layered riveted thigh plates (team, sigil, runes), a knee cop with a
## bronze boss, 2 shin greaves, a bronze ankle collar + guard plate and an armoured toe cap with a sigil.
static func _leg_armour(S: Array, T: Dictionary, hip: Vector3, kn: Vector3, ank: Vector3, ft: Vector3, f: Vector3, sd: float, r: float, glow: float, k: int) -> void:
	var up := Vector3(0, 0, 1)
	var pt := M.part(S, 1, 0.035)
	var d1 := (kn - hip).normalized()
	var v1 := Vector3(0, sd * 0.75, 0.66)
	var n1 := (v1 - d1 * d1.dot(v1)).normalized()
	for j in 3:
		var t := 0.24 + 0.26 * j
		ML.panel(S, T, hip.lerp(kn, t) + n1 * r * 0.97, n1, d1, r * 1.5, 1.85, 0.16, {"kind": "fang", "split": 2, "rim": 0.06, "rivets": 3, "team": j == 1,
			"team_k": Vector2(0.5, 0.45), "sigil": j == 2, "sig_k": 0.4, "runes": 3 if j == 0 else 0, "glow": glow, "seed": 800 + 10 * k + j, "bias": 0.03 + 0.005 * j, "lines": 1})
	var d2 := (ank - kn).normalized()
	var kv := Vector3(0, sd, 0.45).normalized()
	var kc := kn + kv * r * 0.92
	ML.panel(S, T, kc, kv, Vector3(1, 0, 0), r * 1.45, r * 1.45, 0.2, {"kind": "hex", "split": 2, "rim": 0.07, "rivets": 4, "glow": glow, "seed": 840 + k, "bias": 0.04})
	M.cyl(pt, T, kc + kv * 0.2, kv, r * 0.36, 0.12, 8, K.rp(K.BRONZE), {}, 0.0)
	M.cyl(pt, T, kc + kv * 0.36, kv, r * 0.18, 0.06, 8, K.rp(K.BRONZE_L), {}, 0.0)
	var fh := Vector3(f.x, f.y, 0.0).normalized()
	var v2 := fh * 0.75 + Vector3(0, sd * 0.66, 0)
	var n2 := (v2 - d2 * d2.dot(v2)).normalized()
	for j in 2:
		var t := 0.3 + 0.36 * j
		ML.panel(S, T, kn.lerp(ank, t) + n2 * r * 0.8, n2, d2, r * 1.25, 1.95, 0.15, {"kind": "trap", "split": 2, "rim": 0.05, "rivets": 3, "team": j == 1,
			"team_k": Vector2(0.45, 0.4), "runes": 3 if j == 0 else 0, "glow": glow, "seed": 850 + 10 * k + j, "bias": 0.035})
	M.cyl(pt, T, ank, d2, r * 0.8, 0.22, 8, K.rp(K.BRONZE), {}, 0.0)
	ML.panel(S, T, ank + n2 * r * 0.72, n2, d2, r * 1.3, 1.05, 0.14, {"kind": "hex", "rim": 0.06, "rivets": 3, "bias": 0.04})
	ML.panel(S, T, ank.lerp(ft, 0.5) + up * (0.5 + 0.25 * r) + fh * 0.6, (up + fh * 0.35).normalized(), fh, r * 1.6, 2.1, 0.14, {"kind": "fang", "rim": 0.05, "rivets": 4,
		"sigil": true, "sig_k": 0.35, "glow": glow, "seed": 870 + k, "bias": 0.04})


static func mix(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
	var o := {}
	for key in p.keys() + q.keys():
		if o.has(key):
			continue
		if not (p.has(key) and q.has(key)):
			o[key] = p[key] if p.has(key) else q[key]
			continue
		var x = p[key]
		var y = q[key]
		if (x is float or x is int) and (y is float or y is int) and not (key in ["flick", "sseed"]):
			o[key] = lerpf(float(x), float(y), t)
		elif x is Vector3 and y is Vector3:
			o[key] = (x as Vector3).lerp(y, t)
		else:
			o[key] = x if t < 0.5 else y
	return o


static func with(p: Dictionary, o: Dictionary) -> Dictionary:
	var d := p.duplicate()
	for key in o:
		d[key] = o[key]
	return d


## Key frames (all sets); poses() exports the concept subset.
static func keys() -> Dictionary:
	return {
		"neutral": {"glow": 0.75, "pulse": 0.45, "hood": -1.0},   # r3c ZQ7: the hood folds at rest
		"plasma_cannon": {"glow": 1.0, "pulse": 1.0, "flare": 0.9, "charge": 1.0, "open": 1.0, "hood": 0.65, "elev": 0.17, "jaw": 0.15},
		"jaw_crush": {"glow": 1.0, "pulse": 0.9, "flare": 0.8, "hood": 1.0, "lunge": 0.8, "jaw": 0.85},
		"claw_stomp": {"glow": 1.0, "pulse": 0.8, "flare": 0.7, "hood": 0.9, "rear": 1.0, "claw": 1.0, "jaw": 0.45},
		"siege_deploy": {"glow": 1.0, "pulse": 1.0, "flare": 1.0, "dep": 1.0, "elev": 0.61, "open": 1.0, "charge": 0.3, "shot": 0.45, "recoil": 0.6, "hit": 0.3},
		"garrison_hatch": {"glow": 0.9, "pulse": 0.6, "gar": 1.0, "hatch": 1.0, "march": 1.0},
		"missile_battery": {"glow": 1.0, "pulse": 0.8, "flare": 0.6, "racks": 1.0, "msl": 0.45},
		"rider_dismount": {"glow": 0.9, "pulse": 0.6, "gar": 1.0, "dis": 0.6},
	}


## Concept poses: neutral first (turnaround + in-game sprite), then the action panels and the scale pose.
static func poses() -> Dictionary:
	var P := keys()
	return {"neutral": P.neutral, "plasma_cannon": P.plasma_cannon, "jaw_crush": P.jaw_crush, "claw_stomp": P.claw_stomp, "siege_deploy": P.siege_deploy,
		"garrison_hatch": P.garrison_hatch, "rider_dismount": P.rider_dismount, "empty": with(P.neutral, {"riders": 0}), "flared": with(P.neutral, {"hood": 1.0}),
		"scale": with(P.neutral, {"refs": true})}


## Kit pieces alone for the close-up panels: the main plasma_cannon_v2 (breech) and the iris-shuttered emitter.
static func kit() -> Dictionary:
	return {
		"cannon": func(S: Array) -> void:
			var T0 := M.pose(Vector2.ZERO, 0.0)
			var cn := ML.plasma_cannon_v2(S, T0, Vector3(-5.0, 0, 1.2), Vector3(1, 0, 0), Vector3(0, 0, 1), 10.0, 0.42, {"glow": 0.9, "charge": 0.0, "team": true, "coils": 6})
			_iris(S, T0, (cn.muzzle as Vector3) - Vector3(1.26, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.42, 0.9),
	}


## In-game sets (frozen shot list ai_ziggurat). Every attack has a wind-up.
static func sets() -> Dictionary:
	var P := keys()
	var nu: Dictionary = P.neutral
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(with(nu, {"bob": 0.05 * sin(t), "pulse": 0.45 + 0.35 * sin(t), "hyaw": 0.06 * sin(t), "hood": -1.0 + 0.03 * sin(t), "tsway": 0.08 * sin(t), "ty": 0.15 * sin(t)}))
	var wk: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		wk.append(with(nu, {"ph": j / 8.0, "stride": 2.8, "bob": -0.16 * absf(sin(t)) + 0.05, "yaw": 0.045 * sin(t), "hyaw": -0.045 * sin(t), "roll": 0.025 * sin(t),
			"tsway": -0.12 * sin(t), "pitch": 0.012 * sin(2.0 * t)}))
	var pc: Dictionary = P.plasma_cannon
	var pcf: Array = [with(mix(nu, pc, 0.4), {"charge": 0.0, "open": 0.0}), with(pc, {"charge": 0.7}), pc, with(pc, {"charge": 0.0, "shot": 0.2, "recoil": 1.0}),
		with(pc, {"charge": 0.0, "shot": 0.7, "recoil": 0.6, "fx_reach": 8.0}), with(mix(pc, nu, 0.6), {"charge": 0.0, "recoil": 0.2, "open": 0.0})]
	var mb: Dictionary = P.missile_battery
	var mbf: Array = [with(nu, {"racks": 0.35, "flare": 0.3}), with(mb, {"msl": 0.0}), with(mb, {"msl": 0.2}), with(mb, {"msl": 0.55}), with(mb, {"msl": 0.9}),
		with(mix(mb, nu, 0.6), {"msl": 1.0})]
	var jc: Dictionary = P.jaw_crush
	var jcf: Array = [with(nu, {"hood": 0.1, "draw": 0.5, "jaw": 0.3, "flare": 0.4}), with(jc, {"lunge": 0.0, "draw": 1.0, "jaw": 0.95}),
		with(jc, {"lunge": 0.6, "jaw": 1.0}), with(jc, {"lunge": 1.0, "jaw": 0.05, "jhit": 0.4}), with(jc, {"lunge": 0.95, "jaw": 0.0, "jhit": 0.9}),
		with(mix(jc, nu, 0.6), {"lunge": 0.3, "jaw": 0.1})]
	var cs: Dictionary = P.claw_stomp
	var csf: Array = [with(mix(nu, cs, 0.3), {"claw": 0.2}), with(mix(nu, cs, 0.7), {"claw": 0.6}), cs, with(cs, {"hood": 1.0, "jaw": 0.6}),
		with(cs, {"slam": 1.0, "rear": 0.0, "fhit": 0.3, "jaw": 0.3}), with(cs, {"slam": 1.0, "rear": 0.0, "fhit": 0.7, "jaw": 0.2}),
		with(mix(cs, nu, 0.5), {"slam": 1.0, "rear": 0.0, "fhit": 1.0, "claw": 0.5}), with(mix(cs, nu, 0.85), {"slam": 1.0, "rear": 0.0, "claw": 0.1})]
	var sg: Dictionary = P.siege_deploy
	var dp := with(sg, {"shot": 0.0, "recoil": 0.0, "hit": 0.0, "charge": 0.0, "open": 0.0})
	var sdf: Array = []
	for j in 8:
		var t := (j + 1) / 8.0
		var fr := with(mix(nu, dp, t), {"elev": 0.08 + 0.53 * clampf(t * 1.6 - 0.6, 0.0, 1.0)})
		if j == 4 or j == 5:
			fr["hit"] = 0.3 + 0.3 * (j - 4)
		sdf.append(fr)
	var aff: Array = [with(dp, {"charge": 0.5, "open": 1.0}), with(dp, {"charge": 1.0, "open": 1.0}), with(sg, {"shot": 0.15, "recoil": 1.0}), with(sg, {"shot": 0.5, "recoil": 0.7}),
		with(sg, {"shot": 0.85, "recoil": 0.3, "hit": 0.0, "fx_reach": 8.3}), with(dp, {"recoil": 0.1})]
	var udf: Array = []
	for j in 6:
		var t := (j + 1) / 6.0
		udf.append(with(mix(dp, nu, t), {"elev": 0.61 - 0.53 * clampf(t * 1.6, 0.0, 1.0)}))
	var gh: Dictionary = P.garrison_hatch
	var ghf: Array = [with(nu, {"gar": 0.4}), with(gh, {"hatch": 0.0, "march": 0.0}), with(gh, {"hatch": 0.5, "march": 0.0}), with(gh, {"march": 0.25}),
		with(gh, {"march": 0.6}), gh]
	var pdf: Array = []
	for j in 4:
		pdf.append(with(nu, {"ty": 0.4 * sin(TAU * j / 4.0), "tp": 0.45, "tfire": 0.0 if j == 0 else 0.4 + 0.2 * j, "flare": 0.4}))
	var dis: Array = []
	for j in 6:
		# M8 s13: the cannon tips up 0.1 rad x sag as the hull sags (the sag pitched the muzzle 2.7 px below the hull line in
		# facing 1: strut rule); death already lifts it.
		dis.append(with(nu, {"sag": minf(1.0, (j + 1) / 4.0), "elev": 0.08 + 0.1 * minf(1.0, (j + 1) / 4.0), "glow": [0.5, 0.15, 0.4, 0.1, 0.25, 0.12][j], "flick": j, "sseed": j, "hood": -1.0,
			"spark": [1.0, 0.7, 1.0, 0.5, 0.4, 0.3][j], "jaw": 0.25}))
	var dth: Array = []
	for j in 6:
		var t := j / 5.0
		dth.append(with(nu, {"sag": minf(1.0, t * 2.0), "fall": clampf((t - 0.15) * 1.2, 0.0, 1.0), "glow": maxf(0.0, 0.6 - t), "spark": 0.6 if j < 2 else 0.0,
			"sseed": 20 + j, "flick": j, "elev": 0.08 + 0.14 * t, "hood": -1.0}))
	var rd: Dictionary = P.rider_dismount
	var rdf: Array = [with(nu, {"gar": 0.5}), with(rd, {"dis": 0.3}), rd, with(rd, {"dis": 1.0}), with(rd, {"dis": 0.62}), with(nu, {"gar": 0.45})]
	return {
		"idle": {"kind": "idle", "fps": 5, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 8, "loop": true, "frames": wk},
		"plasma_cannon": {"kind": "attack", "fps": 8, "loop": false, "frames": pcf},
		"missile_battery": {"kind": "attack", "fps": 8, "loop": false, "frames": mbf},
		"jaw_crush": {"kind": "attack", "fps": 8, "loop": false, "frames": jcf},
		"claw_stomp": {"kind": "attack", "fps": 8, "loop": false, "frames": csf},
		"siege_deploy": {"kind": "signature", "fps": 8, "loop": false, "frames": sdf},
		"artillery_fire": {"kind": "attack", "fps": 8, "loop": false, "frames": aff},
		"undeploy": {"kind": "move", "fps": 8, "loop": false, "frames": udf},
		"garrison_hatch": {"kind": "signature", "fps": 6, "loop": false, "frames": ghf},
		"rider_dismount": {"kind": "signature", "fps": 6, "loop": false, "frames": rdf},
		"point_defense": {"kind": "defense", "fps": 8, "loop": false, "frames": pdf},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
