extends RefCounted
## G18 Vhessar v2, M8: LATTICE TROOPER (ai_trooper), AI war-android fielded in squads (builder b6). Owner M8 interview
## (SPEC_v2 "M8 interview"): AQ1 grounded military mech style, super-advanced, carved serpent sigils and glowing runes,
## rivets and panels, glowing sensor array, future assault rifle; AQ2 black-green + bronze, green glow; AQ3 armoured
## lattice core glimpsed through vents, flaring on attacks; AQ4 tall war-android 3-3.5 m, android head with a
## sensor-array face, chest lattice core, future assault rifle. ORCH defaults: no tail or cobra hood on the mechs; Vhessar
## identity from runes, sigils, colour, sensor arrays and the lattice. Builder defaults: digitigrade legs (the Vhessar
## predator stance, never the Machine faction's upright robot), serpent-jaw cheek guards on the head, a back micro-missile
## pod that pops over the right shoulder in the overdrive volley, a forearm guard shield for cover_brace.
## Infantry contract (g18_vh2_sheet.gd + g18_vh2_concept.gd). No SP: the body is not the predator kit; the concept
## height callout uses meta "top" of the neutral pose (head crown, the rifle is held low).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_ai_lib.gd")
const ML = preload("res://tools/art/g18_vh2_mech_lib.gd")

const NAME := "Lattice Trooper"
const SIZE_M := 3.3
const CELL := Vector2i(100, 90)
const PIV := Vector2(50, 66)
const SPRITE_CANVAS := Vector2i(96, 64)
const HZ := 1.85       # hip height standing
const RIFLE := 1.55    # rifle length (m): ~0.47 of the 3.3 m height (owner 03:32 gun upgrade)
# s10c M8 sweep fixes (ORCH seq 360; moves / angles only; pose keys of the same name override them for the sweep explore)
const PD_Z := 0.1      # pauldron plate drop (m)
const PD_T := 0.3      # pauldron top-tier flatten (slope change)
const POD_B := 0.15    # raised pod mount shifted back (m)
const POD_O := 0.1     # raised pod mount shifted outboard (m)
const POD_D := 0.35    # raised pod mount lowered (m)
const POD_P := 0.43    # raised pod pitched down (rad)
const MSL_Y := 2.2     # missiles yawed outboard from the pod axis (rad)
const MSL_P := -0.1    # missiles pitched up from the pod axis (rad)
const MSL_S := -1.0    # second missile stagger side (+1 inboard as built, -1 outboard)
const SAG_L := 0.35    # disrupted chest slump per sag (rad)
const POD_S := 0.1     # stowed pod lowered (m)
const BOLT_0 := 0.6    # first plasma bolt ahead of the muzzle (m)
const BOLT_D := 0.55   # plasma bolt spacing (m)
# death rifle (aim, ay) per frame: f2-3 the dropping rifle swings down and out to the side, never a strut under the body
const DTH_RIFLE := [Vector2(-0.34, 0.0), Vector2(-0.34, 0.0), Vector2(-1.2, 0.5), Vector2(-1.2, 0.5), Vector2(-0.34, 0.0), Vector2(-0.34, 0.0)]


## Child-local point -> parent-local point for a one-level sub pose (M.sub).
static func up_(Ts: Dictionary, p: Vector3) -> Vector3:
	return M._rot(Ts, p)


## Parent-local point -> child-local point for a one-level sub pose without roll.
static func inv(Ts: Dictionary, q: Vector3) -> Vector3:
	var d: Vector3 = q - (Ts.pos as Vector3)
	var yw: float = Ts.yaw
	var f := d.x * cos(-yw) - d.y * sin(-yw)
	var r := d.x * sin(-yw) + d.y * cos(-yw)
	var z := d.z
	var pt: float = Ts.pitch
	return Vector3(f * cos(pt) + z * sin(pt), r, -f * sin(pt) + z * cos(pt))


## a keys: ph stride lift (walk), bob, lean, crouch, twist, hy hp (head), aim (rifle elevation), lf rf (foot points),
## glow pulse flare (core), pod 0..1 (missile pod up), hatch 0..1, guard 0..1 (forearm shield), sag 0..1 (disrupted),
## flick (int), spark, fall (death), flash, bolts (count of plasma bolts in flight), msl (missile launched 0..1), spin.
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var glow := float(a.get("glow", 0.75))
	var flare := float(a.get("flare", 0.0))
	var sag := float(a.get("sag", 0.0))
	var crouch := float(a.get("crouch", 0.0)) + 0.3 * sag
	var lean := float(a.get("lean", 0.18)) + float(a.get("slean", SAG_L)) * sag
	var bob := float(a.get("bob", 0.0))
	var fall := float(a.get("fall", 0.0))
	var flick := int(a.get("flick", -1))
	if fall > 0.0:   # death: the frame tips forward about the feet and sinks
		T = M.sub(T, Vector3(0.0, 0.0, -0.25 * fall), 0.0, -1.3 * fall)
	var hz := HZ - 0.5 * crouch + bob
	var tw := float(a.get("twist", 0.0))
	var Tp := M.sub(T, Vector3(0.0, 0.0, hz), tw * 0.4)
	var Tc := M.sub(Tp, Vector3(-0.02, 0.0, 0.42), tw * 0.6, -lean)
	var Th := M.sub(Tc, Vector3(0.2, float(a.get("hx", 0.0)), 0.95), float(a.get("hy", 0.0)), lean * float(a.get("hl", 0.85)) + float(a.get("hp", 0.0)))
	# ---- legs (rule 3): digitigrade, armoured, actuators, pistons, clawed feet
	var fl: Vector3 = a.get("lf", Vector3(0.26, 0.4, 0.0))
	var fr: Vector3 = a.get("rf", Vector3(-0.22, -0.4, 0.0))
	var stride := float(a.get("stride", 0.0))
	if stride > 0.0:
		var ph := float(a.get("ph", 0.0))
		var gL := K.gait(ph, stride, float(a.get("lift", 0.25)))
		var gR := K.gait(ph + 0.5, stride, float(a.get("lift", 0.25)))
		fl = Vector3(0.05 + gL.x, 0.28, gL.y)
		fr = Vector3(0.05 + gR.x, -0.28, gR.y)
	var tg := {"legs": [], "hull": [], "cand": [], "bores": []}   # s10 M8 sweep tags (part index ranges only; no geometry)
	for sd: float in [1.0, -1.0]:
		var hip := Vector3(-0.02, sd * 0.23, hz)
		var n0 := S.size()
		var fp: Vector3 = fl if sd > 0.0 else fr
		ML.leg(S, T, hip, fp, Vector3(1, sd * 0.1, 0), 0.19, {"lens": [0.92, 0.88, 0.5], "kind": "digi", "side": sd, "glow": glow, "toes": 3,
			"foot_l": 0.5, "seed": 3 if sd > 0.0 else 7, "sigil": true, "knee_out": sd * 0.12})
		(tg["legs"] as Array).append([n0, S.size()])
	var n1 := S.size()
	_pelvis(S, Tp, Tc, glow)
	_chest(S, Tc, a, glow, flare)
	var n2 := S.size()
	_head(S, Tc, Th, glow, flick, flare)
	var n3 := S.size()
	tg["hull"] = [[n1, n2], [n2, n3]]
	tg["head"] = [n2, n3]
	tg["head_c"] = M.wm(Th, Vector3.ZERO)
	var r := _arms_rifle(S, Tc, a, lean, glow, sag)
	(tg["cand"] as Array).append(["rifle", r["rifle"][0], r["rifle"][1]])
	(tg["cand"] as Array).append(["arms", r["arms"][0], r["arms"][1]])
	tg["bores"] = [[M.wm(Tc, r["mz_l"]), M.wdir(Tc, r["fw_l"]), 0.035, false, "rifle"]]
	var n4 := S.size()
	_pod(S, Tc, a, glow)
	(tg["cand"] as Array).append(["pod", n4, S.size()])
	if float(a.get("spark", 0.0)) > 0.0:
		# sparks only from the core, waist and hips (never from the head or shoulders: no horn-like streaks over the head)
		var pts: Array = [M.wm(Tc, Vector3(0.34, 0, 0.25)), M.wm(Tc, Vector3(0.0, 0.34, 0.2)), M.wm(Tc, Vector3(0.0, -0.34, 0.2)),
			M.wm(Tp, Vector3(0.1, 0.25, -0.05)), M.wm(Tp, Vector3(0.1, -0.25, -0.05))]
		AL.sparks(S, M.pose(T.o, 0.0), pts, int(a.get("sseed", 0)), float(a.spark) * 0.5)
	r["focus"] = M.wm(Th, Vector3(0.06, 0, 0))
	r["tags"] = tg
	return r


## Pelvis block, armour skirt (team enamel front, sides, back) and the exposed mechanical waist (spine, pistons, cables).
static func _pelvis(S: Array, Tp: Dictionary, Tc: Dictionary, glow: float) -> void:
	ML.shell(S, Tp, Vector3(0, 0.25, 0.02), Vector3(0, -0.25, 0.02), Vector3(1, 0, 0), Vector2(0.15, 0.13), Vector2(0.15, 0.13), {"col": K.ALLOY_K})
	for sd: float in [1.0, -1.0]:
		ML.panel(S, Tp, Vector3(0.2, sd * 0.12, -0.12), Vector3(1, sd * 0.3, 0.3), Vector3(0.15, 0, -1), 0.2, 0.4, 0.035,
			{"kind": "fang", "team": true, "team_k": Vector2(0.5, 0.45), "team_at": Vector2(0, -0.12), "rivets": 2, "split": 2, "rim": 0.01, "bias": 0.01})
		ML.panel(S, Tp, Vector3(0.0, sd * 0.3, -0.12), Vector3(0.1, sd, -0.15), Vector3(0, sd * 0.12, -1), 0.26, 0.44, 0.035,
			{"kind": "fang", "team": true, "team_k": Vector2(0.5, 0.45), "team_at": Vector2(0, -0.12), "rivets": 2, "split": 2, "rim": 0.01, "bias": 0.01})
	ML.panel(S, Tp, Vector3(-0.2, 0, -0.12), Vector3(-1, 0, -0.15), Vector3(-0.12, 0, -1), 0.36, 0.46, 0.04,
		{"kind": "fang", "team": true, "team_k": Vector2(0.5, 0.4), "team_at": Vector2(0, -0.15), "rivets": 3, "split": 2, "rim": 0.012, "bias": 0.01})
	ML.panel(S, Tp, Vector3(0.22, 0, 0.0), Vector3(1, 0, -0.2), Vector3(0, 0, -1), 0.14, 0.22, 0.03, {"kind": "fang", "runes": 1, "glow": glow, "rivets": 1, "seed": 2})
	# waist: built in the chest frame down to the pelvis top
	var pt0 := inv(Tc, Vector3(0, 0, 0.1))
	var pb := inv(Tc, Vector3(-0.12, 0, 0.1))
	for k in 3:   # vertebrae down the back
		var p := pb.lerp(Vector3(-0.14, 0, 0.02), (k + 0.5) / 3.0)
		ML.shell(S, Tc, p - Vector3(0, 0, 0.04), p + Vector3(0, 0, 0.04), Vector3(-1, 0, 0), Vector2(0.07, 0.05), Vector2(0.07, 0.05), {"col": K.ALLOY, "keel": 0.6})
		M.cyl(M.part(S, 1, 0.01), Tc, p + Vector3(0, 0, 0.05), Vector3(0, 0, 1), 0.06, 0.012, 6, K.rp(K.BRONZE))
	for sd: float in [1.0, -1.0]:
		ML.piston(S, Tc, inv(Tc, Vector3(0.06, sd * 0.15, 0.1)), Vector3(0.06, sd * 0.17, 0.04), 0.028)
		ML.piston(S, Tc, inv(Tc, Vector3(-0.06, sd * 0.16, 0.1)), Vector3(-0.08, sd * 0.19, 0.04), 0.024)
	ML.cables(S, Tc, pt0 + Vector3(0.08, 0, 0), Vector3(0.1, 0, 0.02), 3, 0.022, 0.0, Vector3(1, 0, 0))
	ML.panel(S, Tc, Vector3(0.17, 0, -0.1), Vector3(1, 0, -0.25), Vector3(0, 0, -1), 0.22, 0.22, 0.035, {"split": 2, "rivets": 2, "kind": "trap", "bias": 0.01})


## Chest (AQ4 chest lattice core behind vents): V carcass, layered pectoral plates (runes / sigil), the core housing
## between them, side vents lit by the core, abdominal plate, collar, pauldrons (team), back power pack (team, sigil).
static func _chest(S: Array, Tc: Dictionary, a: Dictionary, glow: float, flare: float) -> void:
	ML.shell(S, Tc, Vector3(0, 0, -0.02), Vector3(-0.02, 0, 0.68), Vector3(1, 0, 0), Vector2(0.24, 0.19), Vector2(0.4, 0.27), {"col": K.ALLOY_K, "keel": 0.3})
	ML.core(S, Tc, Vector3(0.27, 0, 0.3), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.105, {"glow": glow, "pulse": float(a.get("pulse", 0.4)), "flare": flare,
		"flick": int(a.get("flick", -1)), "spin": float(a.get("spin", 0.0)), "crack": float(a.get("fall", 0.0)) * 0.6})
	for sd: float in [1.0, -1.0]:
		ML.panel(S, Tc, Vector3(0.22, sd * 0.21, 0.42), Vector3(1, sd * 0.8, 0.25), Vector3(0, -sd * 0.2, 1), 0.26, 0.36, 0.045,
			{"split": 2, "rim": 0.012, "rivets": 3, "runes": 3 if sd < 0.0 else 0, "sigil": sd > 0.0, "sig_at": Vector2(0, -0.08), "glow": glow, "seed": 5})
		ML.panel(S, Tc, Vector3(0.21, sd * 0.15, 0.1), Vector3(1, sd * 0.55, -0.3), Vector3(0, -sd * 0.1, 1), 0.2, 0.2, 0.035, {"kind": "trap", "rivets": 2, "bias": 0.005})
		ML.vent(S, Tc, Vector3(0.0, sd * 0.335, 0.32), Vector3(0, sd, 0), Vector3(0, 0, 1), 0.13, 0.22, {"slats": 4, "glow": glow + 0.3 * flare, "open": flare})
		# pauldrons: three layered tiers + a front guard over a shoulder actuator; team enamel on the top tier
		# s10c M8 sweep (ORCH seq 360 a): the plates drop pdz below the actuator and the top tier lies pdt flatter (inner edge
		# lower), so the pauldron tops sit below the screen crown of the head in every facing (was 0.5-1.1 px above)
		var s0 := Vector3(0.0, sd * 0.53, 0.62)
		ML.actuator(S, Tc, s0 + Vector3(0, -sd * 0.02, -0.04), Vector3(0, 1, 0), 0.1, 0.09, glow)
		var pdt := float(a.get("pdt", PD_T))
		s0.z -= float(a.get("pdz", PD_Z))
		ML.panel(S, Tc, s0 + Vector3(0.0, sd * 0.03, 0.1), Vector3(0.12, sd * (0.55 - pdt), 1), Vector3(0, sd, -0.45 + pdt), 0.42, 0.46, 0.055,
			{"split": 2, "rim": 0.015, "rivets": 3, "team": true, "team_k": Vector2(0.55, 0.45), "team_at": Vector2(0, -0.08), "bias": 0.03})
		ML.panel(S, Tc, s0 + Vector3(0.0, sd * 0.15, -0.04), Vector3(0.12, sd, 0.3), Vector3(0, sd * 0.35, -1), 0.32, 0.3, 0.045,
			{"kind": "fang", "runes": 2, "glow": glow, "seed": 8 if sd > 0.0 else 9, "rivets": 2, "bias": 0.025})
		ML.panel(S, Tc, s0 + Vector3(0.0, sd * 0.2, -0.17), Vector3(0.1, sd, 0.05), Vector3(0, sd * 0.12, -1), 0.26, 0.22, 0.04,
			{"kind": "fang", "rivets": 2, "bias": 0.02, "team": true, "team_k": Vector2(0.45, 0.4)})
		ML.panel(S, Tc, s0 + Vector3(0.15, sd * 0.05, -0.02), Vector3(1, sd * 0.35, 0.35), Vector3(0, sd * 0.2, -1), 0.22, 0.28, 0.04,
			{"kind": "fang", "rivets": 2, "bias": 0.02})
	# collar behind the neck (low, swept back: nothing upright on the head)
	ML.panel(S, Tc, Vector3(-0.08, 0, 0.7), Vector3(-0.3, 0, 1), Vector3(-1, 0, 0.15), 0.42, 0.26, 0.04, {"kind": "wedge", "rivets": 3, "rim": 0.012, "runes": 3, "glow": glow, "seed": 12})
	ML.panel(S, Tc, Vector3(0.14, 0, 0.64), Vector3(0.6, 0, 1), Vector3(1, 0, -0.3), 0.34, 0.2, 0.035, {"kind": "trap", "rivets": 2})
	# back power pack: riveted housing, sigil + team plate, heat-sink fan, cable runs to the shoulders
	ML.panel(S, Tc, Vector3(-0.3, 0, 0.36), Vector3(-1, 0, 0.12), Vector3(0, 0, 1), 0.44, 0.48, 0.05,
		{"split": 3, "rim": 0.014, "rivets": 3, "team": true, "team_k": Vector2(0.6, 0.22), "team_at": Vector2(0, 0.28), "sigil": true, "sig_at": Vector2(0, -0.12), "glow": glow, "bias": 0.01})
	ML.panel(S, Tc, Vector3(-0.2, 0, 0.6), Vector3(-0.4, 0, 1), Vector3(-1, 0, 0), 0.4, 0.24, 0.04, {"rivets": 2, "kind": "trap"})
	var fp := M.part(S, 1, 0.01)
	for sd: float in [1.0, -1.0]:
		ML.panel(S, Tc, Vector3(-0.22, sd * 0.25, 0.36), Vector3(-0.25, sd, 0), Vector3(0, 0, 1), 0.2, 0.42, 0.04, {"kind": "trap", "rivets": 2, "runes": 2, "glow": glow, "seed": 14})
		for k in 3:
			var c := Vector3(-0.4, sd * (0.07 + 0.065 * k), 0.5 - 0.06 * k)
			H.shard_n(fp, Tc, c, Vector3(0, sd, 0.2), Vector3(-0.9, sd * 0.25, 0.6), [Vector2(-0.025, -0.1), Vector2(0.025, -0.1), Vector2(0.02, 0.09), Vector2(-0.01, 0.12)],
				0.016, K.rp(K.ALLOY))
		ML.cables(S, Tc, Vector3(-0.3, sd * 0.18, 0.6), Vector3(-0.05, sd * 0.45, 0.66), 2, 0.02, 0.03, Vector3(0, 0, 1))


## Android head (AQ4): wedge skull, a sensor-array face (7 lenses + 2 slits, never one eye), jutting brow, serpent-jaw
## cheek guards, swept-back crest plate (flat: no horns), cabled neck with pistons.
static func _head(S: Array, Tc: Dictionary, Th: Dictionary, glow: float, flick: int, flare: float) -> void:
	ML.shell(S, Th, Vector3(-0.17, 0, 0.02), Vector3(0.1, 0, 0.0), Vector3(0, 0, 1), Vector2(0.12, 0.13), Vector2(0.13, 0.14), {"col": K.ALLOY_K, "keel": 0.2})
	ML.panel(S, Th, Vector3(0.125, 0, -0.01), Vector3(1, 0, 0.05), Vector3(0, 0, 1), 0.26, 0.28, 0.03, {"kind": "hex", "rivets": 0, "lines": 0, "col": K.ALLOY_K})
	ML.sensor_array(S, Th, Vector3(0.155, 0, 0.0), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.26, "face", {"glow": clampf(glow + 0.25 * flare, 0.0, 1.0), "flick": flick})
	ML.panel(S, Th, Vector3(0.09, 0, 0.13), Vector3(0.45, 0, 1), Vector3(1, 0, -0.15), 0.3, 0.2, 0.03, {"kind": "wedge", "rivets": 2, "rim": 0.008, "lines": 0, "bias": 0.01})
	for sd: float in [1.0, -1.0]:
		ML.panel(S, Th, Vector3(0.07, sd * 0.145, -0.07), Vector3(0.25, sd, -0.1), Vector3(0.55, 0, -1), 0.13, 0.25, 0.025,
			{"kind": "fang", "rivets": 2, "runes": 1, "glow": glow, "seed": 20, "bias": 0.01})
		ML.rune_line(S, Th, Vector3(-0.14, sd * 0.135, 0.06), Vector3(0.0, sd * 0.14, 0.06), Vector3(0, sd, 0), 0.012, glow)
	ML.panel(S, Th, Vector3(-0.07, 0, 0.15), Vector3(-0.1, 0, 1), Vector3(-1, 0, -0.12), 0.18, 0.3, 0.03, {"kind": "fang", "split": 2, "rivets": 2, "bias": 0.012})
	ML.panel(S, Th, Vector3(-0.18, 0, 0.0), Vector3(-1, 0, 0.2), Vector3(0, 0, 1), 0.18, 0.2, 0.03, {"rivets": 2, "lines": 1})
	# neck: central hex piston spine, two side pistons, cable bundle
	var nb := Vector3(0.1, 0, 0.6)
	var nh: Vector3 = up_(Th, Vector3(-0.06, 0, -0.12))
	ML.piston(S, Tc, nb, nh, 0.035, {"sleeve": 0.5})
	for sd: float in [1.0, -1.0]:
		ML.piston(S, Tc, nb + Vector3(-0.04, sd * 0.08, 0.0), up_(Th, Vector3(-0.1, sd * 0.07, -0.1)), 0.02)
	ML.cables(S, Tc, nb + Vector3(-0.07, 0, 0.0), up_(Th, Vector3(-0.15, 0, -0.06)), 3, 0.018, 0.02, Vector3(-1, 0, 0))


## Arms and the future assault rifle (AQ4). Right hand on the pistol grip; left on the fore-grip, or behind the forearm
## guard shield (guard), or hanging (sag).
static func _arms_rifle(S: Array, Tc: Dictionary, a: Dictionary, lean: float, glow: float, sag: float) -> Dictionary:
	var aim := float(a.get("aim", -0.2)) - 0.9 * sag
	var ay := float(a.get("ay", 0.0))
	var fw := Vector3(cos(lean + aim) * cos(ay), sin(ay), sin(lean + aim)).normalized()
	var upv := Vector3(-sin(lean + aim), 0, cos(lean + aim))
	var grip: Vector3 = a.get("grip", Vector3(0.3, -0.17, 0.3))
	var guard := float(a.get("guard", 0.0))
	var r0 := S.size()
	var rf := ML.rifle_v2(S, Tc, grip, fw, upv, RIFLE, {"glow": glow, "heat": float(a.get("heat", 0.0)), "team": true})
	var out := {"muzzle": rf.muzzle, "rifle": [r0, S.size()], "mz_l": rf.muzzle, "fw_l": fw}
	if K.FX:   # firing: muzzle flash and plasma bolts down range
		var mz: Vector3 = rf.muzzle
		if float(a.get("flash", 0.0)) > 0.0:
			AL.muzzle_flash(S, Tc, mz, fw, 0.2 * float(a.flash))
		for k in int(a.get("bolts", 0)):   # s10c: start / spacing BOLT_0 / BOLT_D keep every bolt inside the cell
			ML.bolt(S, Tc, mz + fw * (float(a.get("b0", BOLT_0)) + float(a.get("bd", BOLT_D)) * k), fw, 1.0, 0.065)
	var a0 := S.size()
	for sd: float in [1.0, -1.0]:
		var sh := Vector3(0.0, sd * 0.5, 0.58)
		var wr: Vector3
		var hint: Vector3
		if sd < 0.0:
			wr = grip - fw * 0.07 + upv * 0.03
			hint = Vector3(-0.4, -1.0, -0.5)
		else:
			var fore: Vector3 = rf.fore
			wr = fore - Vector3(0.03, -0.03, -0.03)
			hint = Vector3(-0.2, 1.0, -0.7)
			if guard > 0.0:
				wr = wr.lerp(Vector3(0.5, 0.12, 0.62), guard)
				hint = hint.lerp(Vector3(-0.3, 1.0, -1.0), guard)
			if sag > 0.0:
				wr = wr.lerp(Vector3(0.16, 0.5, -0.12), sag)
		var ar := ML.arm(S, Tc, sh, wr, hint, 0.1, {"lens": [0.6, 0.62], "fore_k": 1.25, "team": true, "glow": glow, "seed": 30 if sd > 0.0 else 40})
		_hand(S, Tc, wr, ar.fdir, ar.up, 0.13, 0.8 if (sd < 0.0 or (guard < 0.5 and sag < 0.5)) else 0.3)
		if sd > 0.0 and guard > 0.0:   # forearm guard: a folded riveted shield that unfolds into a wall plate
			var el: Vector3 = ar.elbow
			var fg: Vector3 = ar.fdir
			var gc := el.lerp(wr, 0.5) + Vector3(0.09, 0, 0)
			var gn := Vector3(1, 0.15, 0.1).normalized()
			var gv := (fg - gn * fg.dot(gn)).normalized()
			ML.panel(S, Tc, gc, gn, gv, lerpf(0.2, 0.5, guard), lerpf(0.36, 0.78, guard), 0.04,
				{"split": 3, "rim": 0.016, "rivets": 3, "team": true, "team_k": Vector2(0.5, 0.18), "team_at": Vector2(0, 0.32), "sigil": true, "glow": glow, "bias": 0.05})
	out["arms"] = [a0, S.size()]
	return out


## Android hand: a riveted palm block, three two-segment fingers curled by k, a thumb; s = hand length.
static func _hand(S: Array, T: Dictionary, wr: Vector3, dir: Vector3, up: Vector3, s: float, k: float) -> void:
	var f := dir.normalized()
	var u := (up - f * up.dot(f)).normalized()
	var sd := f.cross(u).normalized()
	var pe := wr + f * s * 0.5
	ML.shell(S, T, wr, pe, u, Vector2(s * 0.32, s * 0.2), Vector2(s * 0.36, s * 0.16), {"col": K.ALLOY_K, "keel": 0.3, "bias": 0.04})
	for i in 3:
		var b := pe + sd * (i - 1) * s * 0.21
		var d1 := (f * (1.0 - k * 0.5) - u * k * 0.8).normalized()
		var m := b + d1 * s * 0.28
		var d2 := (f * (1.0 - k) - u * (0.4 + k)).normalized()
		ML.shell(S, T, b, m, u, Vector2(s * 0.08, s * 0.07), Vector2(s * 0.07, s * 0.06), {"col": K.ALLOY, "bias": 0.04})
		ML.shell(S, T, m, m + d2 * s * 0.22, u, Vector2(s * 0.07, s * 0.06), Vector2(s * 0.04, s * 0.04), {"col": K.ALLOY_K, "bias": 0.04})
	ML.shell(S, T, wr + f * s * 0.2 + sd * s * 0.3, wr + f * s * 0.45 + sd * s * 0.38 - u * s * 0.25, u, Vector2(s * 0.08, s * 0.07), Vector2(s * 0.06, s * 0.05),
		{"col": K.ALLOY, "bias": 0.04})


## Back micro-missile pod (AQ1 missiles, rule 4 wind-up): stowed upright on the back-right; with pod it swings on a
## piston arm over the right shoulder, the hatch opens (hatch), missiles launch (msl).
static func _pod(S: Array, Tc: Dictionary, a: Dictionary, glow: float) -> void:
	var pod := float(a.get("pod", 0.0))
	# s10c M8 sweep (ORCH seq 360 b): the raised mount sits back / outboard / lower and the pod pitches down so no part of it
	# rises above the head crown inside the 0.35 m head column (was +0.14 m at 0.32 m); missiles leave tilted outboard
	var raised := Vector3(-0.2 - float(a.get("pob", POD_B)), -0.36 - float(a.get("poo", POD_O)), 0.86 - float(a.get("pod_d", POD_D)))
	var base := Vector3(-0.37, -0.19, 0.1 - float(a.get("pos", POD_S))).lerp(raised, pod)
	var lean := float(a.get("lean", 0.18))
	var pe := lean + 0.25 - float(a.get("pop", POD_P))
	var fd := Vector3(-0.15, 0, 1).normalized().lerp(Vector3(cos(pe), 0, sin(pe)), pod).normalized()
	var upv := Vector3(-1, 0, 0).lerp(Vector3(0, 0, 1), pod).normalized()
	upv = (upv - fd * upv.dot(fd)).normalized()
	var fired: Array = []
	var msl := float(a.get("msl", 0.0))
	for i in int(6.0 * msl):
		fired.append(i)
	var mr := ML.missile_rack_v2(S, Tc, base, fd, upv, 2, 3, Vector3(0.46, 0.28, 0.21), {"open": float(a.get("hatch", 0.0)), "glow": glow, "fired": fired, "team": true, "runes": 1, "seed": 50, "bias": 0.03})
	ML.piston(S, Tc, Vector3(-0.32, -0.16, 0.3), base + fd * 0.12 - upv * 0.05, 0.03)
	ML.actuator(S, Tc, Vector3(-0.33, -0.17, 0.3), Vector3(0, 1, 0), 0.05, 0.04, glow)
	if msl > 0.0 and K.FX:
		var dd: Vector3 = mr.dir
		var hd := atan2(dd.y, dd.x) - float(a.get("my", MSL_Y))
		var el := asin(clampf(dd.z, -1.0, 1.0)) + float(a.get("mp", MSL_P))
		dd = Vector3(cos(el) * cos(hd), cos(el) * sin(hd), sin(el))
		var ms := float(a.get("ms", MSL_S))
		for k in 2:
			AL.missile(S, Tc, (mr.mouth as Vector3) + dd * (0.7 + 1.6 * msl * (1.0 + 0.6 * k)) + Vector3(0, ms * 0.14 * k, 0.08 * k), dd, 0.45, 0.9 + 0.9 * msl)


## Lerp two pose dicts (floats, Vector3; other values switch at t = 0.5).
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
		if (x is float or x is int) and (y is float or y is int) and not (x is int and y is int and key in ["flick", "sseed"]):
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


## Concept-sheet poses: neutral (turnaround), then the key attack / signature / defense / disrupted poses.
static func poses() -> Dictionary:
	return {
		"neutral": {"glow": 0.75, "pulse": 0.4, "lean": 0.18, "crouch": 0.12, "aim": -0.34, "hy": 0.0, "grip": Vector3(0.28, -0.24, 0.14)},
		"rifle_burst": {"glow": 0.85, "pulse": 0.7, "flare": 0.45, "lean": 0.3, "crouch": 0.3, "aim": 0.0, "heat": 0.9, "flash": 1.0, "bolts": 3,
			"lf": Vector3(0.42, 0.3, 0.0), "rf": Vector3(-0.38, -0.32, 0.0), "twist": -0.1, "hp": 0.0},
		"overdrive": {"glow": 1.0, "pulse": 1.0, "flare": 1.0, "lean": 0.18, "crouch": 0.35, "aim": 0.05, "heat": 1.0, "flash": 1.0, "bolts": 5, "pod": 1.0,
			"hatch": 1.0, "msl": 0.5, "lf": Vector3(0.45, 0.34, 0.0), "rf": Vector3(-0.42, -0.3, 0.0), "spin": 0.6, "ay": 0.22},
		"cover_brace": {"glow": 0.7, "pulse": 0.35, "lean": 0.32, "crouch": 0.95, "guard": 1.0, "aim": 0.0, "grip": Vector3(0.34, -0.2, 0.46),
			"lf": Vector3(0.55, 0.36, 0.0), "rf": Vector3(-0.55, -0.32, 0.0), "ay": 0.2},
		"disrupted": {"glow": 0.22, "pulse": 0.0, "sag": 1.0, "flick": 3, "spark": 1.0, "sseed": 4, "hy": 0.35, "hp": 0.1, "hx": 0.03, "slean": 0.05,
			"lf": Vector3(0.3, 0.34, 0.0), "rf": Vector3(-0.1, -0.24, 0.0), "twist": 0.15},
	}


## Weapon and core pieces alone for the sheet's kit panels.
static func kit() -> Dictionary:
	return {
		"rifle": func(S: Array) -> void:
			ML.rifle_v2(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.0), Vector3(1, 0, 0), Vector3(0, 0, 1), RIFLE, {"glow": 0.8, "team": true}),
	}


## In-game animated sets (M4 contract; shot list ai_trooper). Key frames are the concept poses.
static func sets() -> Dictionary:
	var P := poses()
	var nu: Dictionary = P.neutral
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(with(nu, {"bob": 0.01 * sin(t), "pulse": 0.4 + 0.2 * sin(t), "hy": 0.25 * sin(t), "aim": -0.34 + 0.03 * sin(t), "spin": t * 0.2}))
	var walk: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(with(nu, {"ph": j / 8.0, "stride": 0.95, "lift": 0.3, "bob": 0.03 * cos(2.0 * t), "lean": 0.28, "twist": 0.08 * sin(t), "aim": -0.15}))
	var rb: Dictionary = P.rifle_burst
	# s10b M8 sweep: frames 1-4 aim 0.3 rad (17 deg) off the body axis (ay): aimed straight down the body axis the muzzle faced
	# the camera in facing 1 (bore dot 0.84-0.86) and the bolts fired away from the camera rose through the head column above
	# the crown in facing 5 (screen horn, 4.7 px); explore scratch/s10b_tr1.cand.json (rb3_ay0.3: bore max 0.76)
	var burst: Array = [   # wind-up: shoulders the rifle, core flares, sensors lock; then three bursts, recover
		mix(nu, rb, 0.5).merged({"flash": 0.0, "bolts": 0, "heat": 0.3}, true),
		with(rb, {"flash": 0.0, "bolts": 0, "heat": 0.5, "ay": 0.3}),
		with(rb, {"bolts": 2, "ay": 0.3}),
		with(rb, {"aim": 0.04, "bolts": 4, "ay": 0.3}),
		with(rb, {"aim": 0.02, "bolts": 3, "flash": 0.0, "ay": 0.3}),
		mix(rb, nu, 0.6).merged({"flash": 0.0, "bolts": 0, "heat": 0.4}, true),
	]
	var od: Dictionary = P.overdrive
	var over: Array = [   # wind-up: core vents open and flare, pod swings over the shoulder, hatch opens; volley; recover
		with(nu, {"flare": 0.4, "pod": 0.3}),
		with(mix(nu, od, 0.5), {"pod": 0.75, "hatch": 0.0, "flash": 0.0, "bolts": 0, "msl": 0.0}),
		with(od, {"hatch": 0.6, "flash": 0.0, "bolts": 0, "msl": 0.0}),
		with(od, {"msl": 0.2, "bolts": 2}),
		with(od, {"msl": 0.5}),
		with(od, {"msl": 1.0, "ay": 0.15}),
		with(od, {"msl": 1.0, "ay": 0.3, "hatch": 0.5, "flash": 0.0, "bolts": 2}),
		with(mix(od, nu, 0.6), {"pod": 0.3, "hatch": 0.0, "msl": 0.0, "flash": 0.0, "bolts": 0}),
	]
	var cb: Dictionary = P.cover_brace
	var brace: Array = []
	for t: float in [0.35, 0.7, 0.92, 1.0]:
		brace.append(mix(nu, cb, t))
	var ds: Dictionary = P.disrupted
	var dis: Array = []   # s10c: frame 5 spark seed 11 (seed 5 threw a streak over the head crown on screen, facing 0)
	for j in 6:
		var t := minf(1.0, (j + 1) / 4.0)
		dis.append(with(mix(nu, ds, t), {"flick": j, "sseed": [0, 1, 2, 3, 4, 11][j], "glow": [0.5, 0.15, 0.4, 0.1, 0.25, 0.12][j], "spark": [1.0, 0.7, 1.0, 0.5, 0.4, 0.3][j]}))
	var dth: Array = []
	for j in 6:
		var t := j / 5.0
		var dr: Vector2 = DTH_RIFLE[j]   # s10c: (aim, ay) of the dropping rifle per frame
		dth.append(with(nu, {"aim": dr.x, "ay": dr.y, "crouch": minf(1.0, t * 2.0) * 0.6, "sag": minf(1.0, t * 1.6), "fall": clampf((t - 0.2) * 1.25, 0.0, 1.0), "glow": maxf(0.0, 0.6 - t),
			"spark": 0.6 if j < 2 else 0.0, "sseed": 9 + j, "flick": j}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 10, "loop": true, "frames": walk},
		"rifle_burst": {"kind": "attack", "fps": 10, "loop": false, "frames": burst},
		"overdrive_volley": {"kind": "signature", "fps": 9, "loop": false, "frames": over},
		"cover_brace": {"kind": "defense", "fps": 8, "loop": false, "frames": brace},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
