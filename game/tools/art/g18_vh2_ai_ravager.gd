extends RefCounted
## G18 Vhessar v2, M8: RAVAGER (ai_ravager), AI assault brute about 6 m tall (builder b6). Owner M8 interview (SPEC_v2
## "M8 interview"): AQ1 grounded military mech style, super-advanced, carved serpent sigils, glowing runes, rivets and
## panels, glowing sensor array, missiles and plasma; AQ2 black-green + bronze, green glow; AQ3 armoured lattice core
## glimpsed, flaring on attacks; AQ5 "assault brute with energised pulsing strong fists pounding and smashing, shoulder
## pop out missile racks and back pop out artillery pod(s), leap attacks, super agile attacks, armoured, less ape like
## and more MONSTER like in how it moves, one of its attacks its fists slightly transforms into blades and it swings its
## fists around itself in 180 degrees". b8 (owner 03:32 gun bar): back pods are ML.mortar_v2, fists carry wrist capacitor
## cells and a knuckle bar. ORCH defaults: no tail or cobra hood; Vhessar identity from runes, sigils,
## colour, sensor arrays and the lattice. Builder defaults: a horizontal hunched spine under an armoured carapace of
## overlapping riveted plates, the head slung low and forward between the shoulders with an 8-lens sensor cluster and
## mandible jaw plates, elbows flared wide (crab / mantis menace, not an ape), short digitigrade raptor legs with claws.
## Vehicle contract (g18_vh2_sheet.gd: NAME, SIZE_M, CELL, PIV, sets(), build(S, T, a); effects gated by K.FX).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_ai_lib.gd")
const ML = preload("res://tools/art/g18_vh2_mech_lib.gd")

const NAME := "Ravager"
const SIZE_M := 6.0
const CELL := Vector2i(220, 190)   # s10 M8: +30 px up (measured extents: up 140 px missile_artillery shells, L/R 98 blade_sweep, down 30)
const PIV := Vector2(110, 150)
const SPRITE_CANVAS := Vector2i(220, 150)
const PZ := 3.45     # pelvis height standing
const FS := 1.25     # fist length (m)
const SPUR_EL := 0.2    # s10d M8: overhead-arm elbow spur rake above level (11.5 deg; the elbow is far above the hull line)


## a keys: bob crouch pitch (torso pitch, + rears up) yaw (torso sweep) ph stride (knuckle gallop) air (leap height)
## lf rf (feet, ground), lfist rfist (fist centres, ground frame) lfd rfd (fist knuckle directions), glow pulse flare
## charge (fist energy 0..1), blade 0..1, racks 0..1, pods 0..1, msl 0..1, shells 0..1, hit (slam ring 0..1), arc
## ([a0, a1] blade sweep light), sag, flick, spark, sseed, fall, hy hp (head).
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var glow := float(a.get("glow", 0.75))
	var sag := float(a.get("sag", 0.0))
	var fall := float(a.get("fall", 0.0))
	var air := float(a.get("air", 0.0))
	if fall > 0.0:   # death: rolls onto its flank and sinks
		T = M.sub(T, Vector3(0, 0, -0.9 * fall), 0.0, -0.25 * fall, 0.0)
	var Tg := T
	if air > 0.0:
		Tg = M.sub(T, Vector3(0.0, 0.0, air), 0.0, float(a.get("air_pitch", 0.0)))
	var crouch := float(a.get("crouch", 0.0)) + 0.4 * sag
	var stride := float(a.get("stride", 0.0))
	var ph := float(a.get("ph", 0.0))
	var bob := float(a.get("bob", 0.0))
	var pz := PZ - 0.75 * crouch + bob
	var Tb := M.sub(Tg, Vector3(-1.5, 0.0, pz), float(a.get("yaw", 0.0)), float(a.get("pitch", 0.0)) - 0.15 * sag)
	# ---- legs (rule 3): short digitigrade raptor legs, armoured, actuators, pistons, clawed feet
	var lf: Vector3 = a.get("lf", Vector3(-0.9, 1.25, 0.0))
	var rf: Vector3 = a.get("rf", Vector3(-1.5, -1.25, 0.0))
	if stride > 0.0:
		var gL := K.gait(ph, stride, 0.45)
		var gR := K.gait(ph + 0.15, stride, 0.45)
		lf = Vector3(-1.2 + gL.x, 1.25, gL.y)
		rf = Vector3(-1.2 + gR.x, -1.25, gR.y)
	if air > 0.0:   # tucked in the air (s10 M8: alf / arf = optional air foot offsets, z relative to the pelvis height)
		var alf: Vector3 = a.get("alf", Vector3(-2.3, 1.1, -2.1))
		var arf: Vector3 = a.get("arf", Vector3(-2.5, -1.1, -2.0))
		lf = Vector3(alf.x, alf.y, pz + alf.z)
		rf = Vector3(arf.x, arf.y, pz + arf.z)
	# s10 M8 sweep tags (part index ranges only; no geometry). s10d M8: + inert head / head_c (skull without the neck, for the
	# sweep's horn and screen-horn checks), groups ([name, i0, i1, class], class prong / bulk / fx; later entries override
	# earlier ones) and spurs ([root, tip, raised 0..1] in world space)
	var tg := {"legs": [], "hull": [], "cand": [], "bores": [], "groups": [], "spurs": []}
	for sd: float in [1.0, -1.0]:
		var hip: Vector3 = ML.sub_fwd(Tb, Vector3(0.0, sd * 0.95, -0.15))
		var n0 := S.size()
		ML.leg(S, Tg, hip, lf if sd > 0.0 else rf, Vector3(1, sd * 0.15, 0), 0.42, {"lens": [1.45, 1.35, 0.8], "kind": "digi", "side": sd, "glow": glow,
			"toes": 3, "foot_l": 1.3, "seed": 70 if sd > 0.0 else 80, "sigil": true, "knee_out": sd * 0.35})
		(tg["legs"] as Array).append([n0, S.size()])
		(tg["groups"] as Array).append(["legs", n0, S.size(), "bulk"])
	tg["blade_out"] = float(a.get("blade", 0.0)) > 0.05
	var n1 := S.size()
	var rdg := _torso(S, Tb, a, glow)
	var n2 := S.size()
	var nk := _head(S, Tb, a, glow)
	tg["hull"] = [[n1, n2], [n2, S.size()]]
	tg["head"] = [n2, nk]
	tg["head_c"] = M.wm(Tb, Vector3(3.35, 0, 0.62))
	(tg["groups"] as Array).append_array([["hull", n1, n2, "bulk"], ["dorsal_ridge", rdg, rdg + 1, "bulk"], ["neck", nk, S.size(), "bulk"]])
	var r := _arms(S, Tg, Tb, a, glow, sag)
	for sr: Array in r["sides"]:
		(tg["cand"] as Array).append(["arm", sr[0], sr[1]])
	(tg["groups"] as Array).append_array(r["groups"])
	tg["spurs"] = r["spurs"]
	r.erase("groups")
	r.erase("spurs")
	var n3 := S.size()
	var gi := (tg["groups"] as Array).size()
	tg["bores"] = _weapons(S, Tb, a, glow, tg["groups"])
	(tg["cand"] as Array).append(["weapons", n3, S.size()])
	(tg["groups"] as Array).insert(gi, ["weapons", n3, S.size(), "bulk"])
	var n4 := S.size()
	_fx(S, Tg, Tb, a, r)
	(tg["groups"] as Array).append(["fx", n4, S.size(), "fx"])
	r["focus"] = M.wm(Tb, Vector3(3.6, 0, 0.55))
	r["tags"] = tg
	return r


## Hunched torso: abdomen, transverse shoulder yoke, chest prow over the core, armoured carapace of overlapping riveted
## plates (sigils, runes, team), flank vents lit by the core, hip block with team plates.
static func _torso(S: Array, Tb: Dictionary, a: Dictionary, glow: float) -> int:   # s10d: returns the dorsal ridge part index (tag only)
	var flare := float(a.get("flare", 0.0))
	ML.shell(S, Tb, Vector3(-0.4, 0, 0.0), Vector3(2.0, 0, 0.95), Vector3(0, 0, 1), Vector2(0.85, 0.75), Vector2(1.2, 1.0), {"col": K.ALLOY_K, "keel": 0.35})
	ML.shell(S, Tb, Vector3(2.1, 1.35, 1.5), Vector3(2.1, -1.35, 1.5), Vector3(0.3, 0, 1), Vector2(0.8, 0.78), Vector2(0.8, 0.78), {"col": K.ALLOY_K, "keel": 0.45})
	# upper chest: a big sigil plate facing forward and two yoke plates over the top (no bare slab)
	ML.panel(S, Tb, Vector3(2.78, 0, 1.45), Vector3(1, 0, 0.55), Vector3(0, 0, 1), 1.5, 0.95, 0.13, {"split": 2, "rim": 0.05, "rivets": 3, "sigil": true, "sig_k": 0.42, "glow": glow, "kind": "trap", "bias": 0.02})
	for sd: float in [1.0, -1.0]:
		ML.panel(S, Tb, Vector3(2.25, sd * 0.62, 2.2), Vector3(0.3, sd * 0.35, 1), Vector3(1, 0, -0.35), 1.1, 1.15, 0.14, {"kind": "fang", "split": 2, "rim": 0.05, "rivets": 3, "runes": 3, "glow": glow, "seed": 17, "bias": 0.025})
	ML.shell(S, Tb, Vector3(1.7, 0, 0.95), Vector3(3.05, 0, 0.5), Vector3(0, 0, 1), Vector2(0.95, 0.85), Vector2(0.62, 0.55), {"col": K.ALLOY, "keel": 0.2})
	# lattice core under the chest prow, facing forward-down (AQ3), flares on attacks
	ML.core(S, Tb, Vector3(2.75, 0, -0.1), Vector3(1, 0, -0.5), Vector3(0.5, 0, 1), 0.42, {"glow": glow, "pulse": float(a.get("pulse", 0.4)), "flare": flare,
		"flick": int(a.get("flick", -1)), "crack": float(a.get("fall", 0.0)) * 0.7, "team": false, "seed": 3})
	for sd: float in [1.0, -1.0]:
		# chest plates either side of the core
		ML.panel(S, Tb, Vector3(2.55, sd * 0.62, 0.35), Vector3(0.8, sd * 0.7, -0.15), Vector3(-0.1, 0, 1), 0.75, 0.95, 0.12,
			{"split": 2, "rim": 0.04, "rivets": 3, "runes": 3, "glow": glow, "seed": 11 if sd > 0.0 else 12, "kind": "trap"})
		ML.vent(S, Tb, Vector3(0.9, sd * 1.12, 0.45), Vector3(0, sd, 0.1), Vector3(1, 0, 0.35), 0.5, 1.0, {"slats": 5, "glow": glow + 0.3 * flare, "open": flare})
		ML.vent(S, Tb, Vector3(-0.1, sd * 0.98, 0.25), Vector3(0, sd, 0.1), Vector3(1, 0, 0.3), 0.4, 0.75, {"slats": 4, "glow": glow + 0.3 * flare, "open": flare})
		# carapace: four rows of overlapping plates from the shoulders back to the hips, tips pointing back
		for i in 4:
			var x := 1.95 - 0.72 * i
			var z := 1.8 + 0.3 * sin(PI * (0.25 + 0.22 * i)) - 0.08 * i
			ML.panel(S, Tb, Vector3(x, sd * 0.58, z), Vector3(-0.25, sd * 0.6, 1), Vector3(-1, sd * 0.05, -0.12), 1.2 - 0.08 * i, 1.05, 0.14,
				{"kind": "fang", "split": 2, "rim": 0.05, "rivets": 3, "runes": 2 if i % 2 == 0 else 0, "glow": glow, "seed": 20 + i,
				"sigil": i == 1, "sig_at": Vector2(0, -0.08), "team": i == 2, "team_k": Vector2(0.5, 0.45), "team_at": Vector2(0, -0.12), "bias": 0.02 + 0.005 * i})
	# low serrated dorsal ridge between the plate rows (no tall fins)
	var rdg := S.size()
	var rp := M.part(S, 1, 0.03)
	for i in 6:
		var x := 2.2 - 0.48 * i
		var z := 2.06 + 0.26 * sin(PI * (0.25 + 0.15 * i)) - 0.04 * i
		H.shard_n(rp, Tb, Vector3(x, 0, z), Vector3(0, 1, 0), Vector3(-1, 0, 0.75), [Vector2(-0.03, -0.2), Vector2(0.03, -0.2), Vector2(0.02, 0.22), Vector2(-0.01, 0.3)],
			0.05, K.rp(K.BRONZE))
		M.cyl(rp, Tb, Vector3(x + 0.1, 0, z - 0.12), Vector3(0, 1, 0), 0.07, 0.12, 6, K.rp(K.BRONZE_L))
	# hips: block, rear team plate, side tassets (team)
	ML.shell(S, Tb, Vector3(-0.1, 1.0, -0.1), Vector3(-0.1, -1.0, -0.1), Vector3(-0.3, 0, 1), Vector2(0.55, 0.5), Vector2(0.55, 0.5), {"col": K.ALLOY_K})
	ML.panel(S, Tb, Vector3(-0.75, 0, 0.15), Vector3(-1, 0, 0.35), Vector3(0, 0, -1), 1.35, 1.0, 0.12,
		{"split": 2, "rim": 0.04, "rivets": 3, "team": true, "team_k": Vector2(0.55, 0.42), "kind": "fang", "sigil": false, "runes": 0})
	for sd: float in [1.0, -1.0]:
		ML.panel(S, Tb, Vector3(0.1, sd * 1.15, -0.4), Vector3(0.05, sd, -0.15), Vector3(0, sd * 0.1, -1), 0.85, 0.95, 0.1,
			{"kind": "fang", "split": 2, "rivets": 2, "team": true, "team_k": Vector2(0.5, 0.45), "team_at": Vector2(0, -0.12), "rim": 0.03})
	return rdg


## Head slung low and forward between the shoulders: wedge skull, jutting brow, 8-lens sensor cluster with slits (never
## one eye), mandible jaw plates with bronze fangs, cabled neck with pistons.
static func _head(S: Array, Tb: Dictionary, a: Dictionary, glow: float) -> int:   # s10d: returns the neck start index (tag only)
	var Th := M.sub(Tb, Vector3(3.35, 0, 0.62), float(a.get("hy", 0.0)), float(a.get("hp", 0.0)) - 0.1)
	var gg := clampf(glow + 0.25 * float(a.get("flare", 0.0)), 0.0, 1.0)
	ML.shell(S, Th, Vector3(-0.55, 0, 0.1), Vector3(0.5, 0, 0.0), Vector3(0, 0, 1), Vector2(0.55, 0.45), Vector2(0.45, 0.36), {"col": K.ALLOY_K, "keel": 0.3})
	ML.panel(S, Th, Vector3(0.52, 0, 0.04), Vector3(1, 0, 0.05), Vector3(0, 0, 1), 0.8, 0.56, 0.07, {"kind": "hex", "rivets": 0, "lines": 0})
	ML.sensor_array(S, Th, Vector3(0.6, 0, 0.06), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.74, "cluster", {"glow": gg, "flick": int(a.get("flick", -1))})
	ML.panel(S, Th, Vector3(0.32, 0, 0.42), Vector3(0.35, 0, 1), Vector3(1, 0, -0.25), 1.05, 0.8, 0.09, {"kind": "wedge", "split": 2, "rim": 0.03, "rivets": 3, "runes": 2,
		"glow": glow, "seed": 31})
	for sd: float in [1.0, -1.0]:
		ML.panel(S, Th, Vector3(0.42, sd * 0.36, -0.3), Vector3(0.25, sd, -0.55), Vector3(1, sd * 0.12, -0.35), 0.36, 0.95, 0.07,
			{"kind": "fang", "rivets": 2, "runes": 1, "glow": glow, "seed": 33, "bias": 0.01})
		ML.panel(S, Th, Vector3(-0.05, sd * 0.5, 0.08), Vector3(0, sd, 0.25), Vector3(-1, 0, -0.1), 0.5, 0.8, 0.07, {"kind": "trap", "rivets": 2, "lines": 1})
	ML.panel(S, Th, Vector3(0.3, 0, -0.45), Vector3(0.15, 0, -1), Vector3(1, 0, 0.1), 0.7, 0.75, 0.08, {"kind": "fang", "rivets": 2, "lines": 1})
	var fp := M.part(S, 1, 0.02)
	for i in 4:   # bronze fangs along the lower jaw front
		var y := (i - 1.5) * 0.15
		H.spike(fp, Th, Vector3(0.55, y, -0.42), Vector3(0.72, y * 1.1, -0.72), 0.05, K.rp(K.BRONZE_L))
	# neck
	var nk := S.size()
	var nb := Vector3(2.75, 0, 0.85)
	var nh: Vector3 = ML.sub_fwd(Th, Vector3(-0.45, 0, -0.05))
	ML.piston(S, Tb, nb, nh, 0.14, {"sleeve": 0.5})
	for sd: float in [1.0, -1.0]:
		ML.piston(S, Tb, nb + Vector3(0, sd * 0.3, -0.1), ML.sub_fwd(Th, Vector3(-0.4, sd * 0.28, -0.15)), 0.08)
	ML.cables(S, Tb, nb + Vector3(0, 0, 0.25), ML.sub_fwd(Th, Vector3(-0.5, 0, 0.2)), 3, 0.06, 0.05, Vector3(0, 0, 1))
	return nk


## Arms: shoulders under massive layered pauldrons (team), elbows flared wide, huge forearms, energised fists.
static func _arms(S: Array, Tg: Dictionary, Tb: Dictionary, a: Dictionary, glow: float, sag: float) -> Dictionary:
	var out := {"fists": [], "sides": [], "groups": [], "spurs": []}   # s10d: groups / spurs = sweep tags only
	var racks := float(a.get("racks", 0.0))
	for sd: float in [1.0, -1.0]:
		var a0 := S.size()
		var sh := Vector3(2.15, sd * 1.6, 1.6)
		var fc: Vector3 = a.get("lfist" if sd > 0.0 else "rfist", Vector3(1.25, sd * 2.3, 0.62))
		var fd: Vector3 = a.get("lfd" if sd > 0.0 else "rfd", Vector3(0.35, sd * 0.1, -1))
		var stride := float(a.get("stride", 0.0))
		if stride > 0.0:   # knuckle gallop: the fists reach and plant ahead of the feet
			var g := K.gait(float(a.get("ph", 0.0)) + (0.5 if sd > 0.0 else 0.62), stride * 1.2, 0.6)
			fc = Vector3(1.4 + g.x, sd * 2.25, 0.62 + g.y)
		if sag > 0.0:
			fc = fc.lerp(Vector3(1.0, sd * 1.9, 0.62), sag)
		var fcl: Vector3 = ML.sub_inv(Tb, fc)
		var fdl: Vector3 = ML.sub_inv_dir(Tb, fd.normalized())
		var wr := fcl - fdl * FS * 0.5
		var hint := Vector3(-0.6, sd * 1.0, 0.15)
		var ar := ML.arm(S, Tb, sh, wr, hint, 0.4, {"lens": [2.05, 2.2], "fore_k": 1.4, "team": true, "runes": 3, "glow": glow, "seed": 40 if sd > 0.0 else 50})
		ML.actuator(S, Tb, sh, Vector3(0, 1, 0), 0.45, 0.4, glow)
		var fu: Vector3 = ar.up
		var el: Vector3 = ar.elbow
		var fg: Vector3 = ar.fdir
		var es := fg.cross(fu).normalized()
		var fl := el.distance_to(wr)
		for s2: float in [1.0, -1.0]:   # forearm side armour, energy conduits to the fist, bronze bands
			ML.panel(S, Tb, el.lerp(wr, 0.5) + es * s2 * 0.58, es * s2, fg, 0.78, fl * 0.78, 0.1,
				{"split": 3, "rim": 0.03, "rivets": 3, "runes": 2, "glow": glow, "seed": 47 + int(s2), "bias": 0.015, "kind": "trap"})
			ML.rune_line(S, Tb, el.lerp(wr, 0.15) - fu * 0.55 + es * s2 * 0.25, el.lerp(wr, 0.95) - fu * 0.55 + es * s2 * 0.25, -fu, 0.07,
				clampf(glow + 0.3 * float(a.get("charge", 0.0)), 0.0, 1.0))
		var spi := S.size()   # s10d: the spurs get their own part (same material and bias) so the sweep can group them
		var spp := M.part(S, 1, 0.012)
		# s10d M8 (review r8a F1, ORCH seq 383): with the arm lifted, the spurs (rake mirrored upward by s10) stood as a pair of
		# thin upright prongs on top of the silhouette (horn read; blade_sweep f1-4 facings 0-2, f5-6 facings 5-7). Angle only:
		#  - fist carried high (ground z > 1.0 m: blade_sweep, guard, smash and leap wind-ups) with the forearm level or down:
		#    the spurs fold flat along the forearm toward the wrist, parallel (s10f: no splay), never below level (wl);
		#  - forearm pointing up (fists overhead: fist_smash, leap_slam): the spurs rake out and back off the elbow at a fixed
		#    world angle SPUR_EL above level (never down, never near vertical, whatever the torso or air pitch), fanned (wu).
		# The knuckle stance (fist on the ground) keeps the approved rake. Pose key spur_old = the s10 rake (sweep only).
		var fw: Vector3 = M.wdir(Tb, fg)
		var wu := clampf((fw.z - 0.2) / 0.3, 0.0, 1.0)
		var wl := clampf((fc.z - 1.0) / 0.8, 0.0, 1.0)
		if bool(a.get("spur_old", false)):
			wu = 0.0
			wl = 0.0
		var lw := maxf(wu, wl)
		var ex: Vector3 = M.wdir(Tb, Vector3(1, 0, 0))   # Tb axes in the world: world -> Tb-local by dot products
		var ey: Vector3 = M.wdir(Tb, Vector3(0, 1, 0))
		var ez: Vector3 = M.wdir(Tb, Vector3(0, 0, 1))
		var bk := Vector3(-ex.x, -ex.y, 0.0).normalized()
		var ot := Vector3(ey.x * sd, ey.y * sd, 0.0).normalized()
		var fdw := Vector3(fw.x, fw.y, maxf(fw.z, 0.05)).normalized()
		var fol := Vector3(fdw.dot(ex), fdw.dot(ey), fdw.dot(ez))   # fold direction (Tb-local)
		for k in 2:   # elbow spurs: bronze spikes raking back off the elbow (monster menace)
			# s10 M8 sweep: with the forearm raised (brace guard) -fg points down and the spurs hung under the elbow like
			# struts; mirror the rake upward then (no change while the forearm points down, the knuckle stance)
			var sv := -fg * 0.9 + es * (k - 0.5) * 0.5 + Vector3(-0.35, sd * 0.25, 0.25)
			sv.z = absf(sv.z)
			var sr := el + es * (k - 0.5) * 0.35 - fg * 0.2
			var tp := el + sv
			if lw > 0.0:
				var sl := sv.length()
				# s10f M8 (ORCH seq 439 / 477: in blade_sweep f1 r1, f4 r7 and f6 r6 a splayed spur stood proud of the arm outline
				# inside the head column above the crown, up to 28.9 px): the folded spurs lie parallel along the forearm (fold
				# splay 0.4 -> 0). Angle only; experiments scratch/s10f_exp_m0..m5.json (m1 = this rule)
				var tf := sr + fol.normalized() * sl * 0.9
				var dw := ((bk * (0.75 - 0.35 * k) + ot * (0.4 + 0.35 * k)).normalized() * cos(SPUR_EL) + Vector3(0, 0, sin(SPUR_EL))).normalized()
				var tr := sr + Vector3(dw.dot(ex), dw.dot(ey), dw.dot(ez)) * sl
				tp = tp.lerp(tf, wl * (1.0 - wu)).lerp(tr, wu)
				# world elevation clamped to 5.7 .. 55 deg while lifted (never down, never within 30 deg of vertical; the
				# forearm splay and the blends could tip one spur below level or steep)
				var upl := Vector3(ex.z, ey.z, ez.z)   # world up in Tb-local
				var v := tp - sr
				var vl := v.length()
				var hv := v - upl * v.dot(upl)
				var e2 := clampf(atan2(v.dot(upl), hv.length()), 0.1, 0.96)
				tp = sr + (hv.normalized() * cos(e2) + upl * sin(e2)) * vl
			H.spike(spp, Tb, sr, tp, 0.13, K.rp(K.BRONZE_L))
			(out["spurs"] as Array).append([M.wm(Tb, sr), M.wm(Tb, tp), lw])
		var bp := M.part(S, 1, 0.012)
		for t: float in [0.3, 0.72]:
			M.cyl(bp, Tb, el.lerp(wr, t), fg, 0.66, 0.06, 8, K.rp(K.BRONZE))
		var f0 := S.size()
		var f := _fist(S, Tb, wr, fdl, fu, FS, sd, a, glow)
		(out.fists as Array).append(f)
		var p0 := S.size()
		# pauldron: three layered tiers over the shoulder; the top tier lifts and swings back when the rack pops out
		var lift := racks
		var tn := Vector3(0.1, sd * 0.4, 1).rotated(Vector3(0, 1, 0), -0.9 * lift)
		ML.panel(S, Tb, sh + Vector3(-0.15 - 0.45 * lift, sd * 0.15, 0.65 + 0.35 * lift), tn, Vector3(-0.25, sd, -0.3).rotated(Vector3(0, 1, 0), -0.9 * lift), 1.35, 1.45, 0.15,
			{"split": 3, "rim": 0.05, "rivets": 3, "team": true, "team_k": Vector2(0.55, 0.5), "bias": 0.03})
		ML.panel(S, Tb, sh + Vector3(-0.05, sd * 0.62, 0.15), Vector3(0.1, sd, 0.3), Vector3(0, sd * 0.3, -1), 1.15, 1.05, 0.13,
			{"kind": "fang", "rivets": 3, "sigil": true, "glow": glow, "rim": 0.04, "bias": 0.025})
		ML.panel(S, Tb, sh + Vector3(0.6, sd * 0.32, 0.12), Vector3(1, sd * 0.4, 0.35), Vector3(0, sd * 0.2, -1), 0.95, 1.0, 0.12,
			{"kind": "fang", "rivets": 3, "runes": 3, "glow": glow, "seed": 45, "bias": 0.025})
		(out["sides"] as Array).append([a0, S.size()])
		(out["groups"] as Array).append_array([["arm", a0, S.size(), "bulk"], ["elbow_spurs", spi, spi + 1, "prong"], ["fist", f0, p0, "bulk"],
			["blade", f.blade[0], f.blade[1], "listed"], ["fist_charge_fx", f.chg[0], f.chg[1], "fx"], ["pauldrons", p0, S.size(), "bulk"]])
	return out


## Energised fist (AQ5): an armoured gauntlet, four riveted knuckle plates over a glowing energy block, coil rings at
## the wrist (pulse), back-of-hand sigil plate, thumb; blade 0..1: the knuckle plates fold back and a long serrated
## blade slides out along the fist (blade_sweep). wr = wrist, fd = knuckle direction, up = back of the hand.
static func _fist(S: Array, T: Dictionary, wr: Vector3, fd: Vector3, up: Vector3, s: float, sd: float, a: Dictionary, glow: float) -> Dictionary:
	var f := fd.normalized()
	var u := (up - f * up.dot(f)).normalized()
	if u.length() < 0.1:
		u = Vector3(0, 0, 1)
	var e := f.cross(u).normalized()
	var pulse := float(a.get("pulse", 0.4))
	var chg := float(a.get("charge", 0.0))
	var bl := float(a.get("blade", 0.0))
	var eg := clampf(0.55 + 0.25 * pulse + 0.4 * chg, 0.0, 1.0)
	var pe := wr + f * s * 0.62
	ML.shell(S, T, wr, pe, u, Vector2(s * 0.42, s * 0.34), Vector2(s * 0.48, s * 0.38), {"col": K.ALLOY_K, "keel": 0.3, "bias": 0.04})
	var pt := M.part(S, 1, 0.045)
	# energy block behind the knuckles (glows through the gaps), coil rings at the wrist
	K.blob(pt, T, pe - f * s * 0.02, Vector3(s * 0.12, s * 0.36, s * 0.2), K.rp(ML.gl(eg)), 0.0, 0.0, 0.0, 6)
	for i in 2:
		var p := wr + f * s * (0.08 + 0.14 * i)
		M.cyl(pt, T, p, f, s * 0.5, s * 0.03, 8, K.rp(K.BRONZE))
		M.cyl(pt, T, p + f * s * 0.06, f, s * 0.46, s * 0.02, 8, K.rp(ML.gl(eg)), ML.gopt(eg))
	# b8 (owner 03:32 bar): wrist capacitor cells in bronze cradles on both cheeks of the gauntlet, a bronze knuckle bar
	for k in 3:
		for s2: float in [1.0, -1.0]:
			var cp := wr + f * s * (0.1 + 0.15 * k) + e * s2 * s * 0.47 - u * s * 0.06
			M.cyl(pt, T, cp, e * s2, s * 0.1, s * 0.02, 6, K.rp(K.BRONZE), {}, PI / 6.0)
			M.cyl(pt, T, cp + e * s2 * s * 0.04, e * s2, s * 0.075, s * 0.03, 6, K.rp(ML.gl(eg)), ML.gopt(eg), PI / 6.0)
			M.cyl(pt, T, cp + e * s2 * s * 0.075, e * s2, s * 0.04, s * 0.01, 6, K.rp(K.BRONZE_L), {}, PI / 6.0)
	ML.shell(S, T, pe + e * s * 0.46 + u * s * 0.12 + f * s * 0.05, pe - e * s * 0.46 + u * s * 0.12 + f * s * 0.05, u, Vector2(s * 0.05, s * 0.045), Vector2(s * 0.05, s * 0.045),
		{"col": K.BRONZE, "bias": 0.056})
	# knuckles: four armoured segments, each with a riveted fang plate
	var kb := 1.0 - 0.6 * bl
	for i in 4:
		var o := (i - 1.5) * s * 0.22
		var k0 := pe + e * o
		var k1 := k0 + f * s * 0.3 * kb - u * s * 0.05
		ML.shell(S, T, k0, k1, u, Vector2(s * 0.095, s * 0.16), Vector2(s * 0.09, s * 0.14), {"col": K.ALLOY, "bias": 0.05})
		ML.panel(S, T, k0.lerp(k1, 0.6) + u * s * 0.17, (u + f * 0.35).normalized(), f, s * 0.2, s * 0.36, s * 0.05,
			{"kind": "fang", "rivets": 1, "lines": 0, "bias": 0.055, "rim": s * 0.012})
		H.spike(pt, T, k1 + u * s * 0.05, k1 + f * s * 0.16 * kb + u * s * 0.05, s * 0.05, K.rp(K.BRONZE_L))
	ML.panel(S, T, wr.lerp(pe, 0.55) + u * s * 0.4, u, f, s * 0.75, s * 0.6, s * 0.06, {"kind": "trap", "rivets": 2, "sigil": true, "glow": eg, "rim": s * 0.015, "bias": 0.05})
	ML.shell(S, T, wr + f * s * 0.3 - e * sd * s * 0.45, wr + f * s * 0.72 - e * sd * s * 0.5 - u * s * 0.12, u, Vector2(s * 0.12, s * 0.11), Vector2(s * 0.09, s * 0.09),
		{"col": K.ALLOY, "bias": 0.05})
	var tip := pe + f * s * 0.35
	var b0 := S.size()
	if bl > 0.01:   # blade mode: a long serrated blade, flat face along the back of the hand (never edge-on upright)
		var L := 2.6 * bl
		var bc := pe + f * (L * 0.5 + s * 0.05) + u * s * 0.05
		var ol: Array = H.blade(s * 0.62, L, 1.0, 7)
		var bp := M.part(S, 1, 0.06)
		var ob: Array = []
		for q: Vector2 in ol:
			ob.append(Vector2(q.x * 1.12, q.y * 1.04))
		H.shard_n(bp, T, bc - u * 0.01, u, f, ob, s * 0.06, K.rp(K.BRONZE))
		AL.shard_x(bp, T, bc, u, f, ol, s * 0.08, K.rp(K.ALLOY_K))
		ML.rune_line(S, T, bc - f * L * 0.38 + u * s * 0.07, bc + f * L * 0.32 + u * s * 0.07, u, s * 0.035, eg, 4, 77)
		tip = bc + f * L * 0.62
	var b1 := S.size()
	if chg > 0.05 and K.FX:
		AL.charge(S, T, pe + f * s * 0.4, s * 0.28, chg, 5 if sd > 0.0 else 6)
		for k in 3:
			AL.field_arc(S, pe + e * (k - 1) * s * 0.3 + u * s * 0.2, pe + f * s * 0.6 + e * (k - 1) * s * 0.15, T, 1.0, 90 + k, {"r": 0.035})
	return {"tip": tip, "c": pe, "blade": [b0, b1], "chg": [b1, S.size()]}   # s10d: blade / chg = sweep tags only


## Shoulder missile racks (pop out up through the pauldrons) and back artillery pods (rise out of the carapace).
static func _weapons(S: Array, Tb: Dictionary, a: Dictionary, glow: float, gr: Array = []) -> Array:   # s10d: gr = sweep group tags only
	var bores: Array = []
	var racks := float(a.get("racks", 0.0))
	var pods := float(a.get("pods", 0.0))
	var msl := float(a.get("msl", 0.0))
	var shells := float(a.get("shells", 0.0))
	for sd: float in [1.0, -1.0]:
		# shoulder rack: sunk inside the pauldron at rest, rises 0.75 m and tilts up to fire
		var base := Vector3(1.55, sd * 1.5, 1.75 + 0.8 * racks)
		var fd := Vector3(1, sd * 0.12, 0.05 + 0.45 * racks).normalized()
		var fired: Array = []
		for i in int(6.0 * msl):
			fired.append(i)
		var mr := ML.missile_rack_v2(S, Tb, base, fd, Vector3(0, 0, 1), 2, 3, Vector3(1.15, 0.8, 0.55),
			{"open": clampf(racks * 1.4 - 0.3, 0.0, 1.0), "glow": glow, "fired": fired, "team": true, "runes": 2, "seed": 60, "bias": 0.035 if racks > 0.3 else 0.0})
		if racks > 0.05:
			ML.piston(S, Tb, Vector3(1.9, sd * 1.5, 1.6), base + fd * 0.6 - Vector3(0, 0, 0.25), 0.07)
			ML.piston(S, Tb, Vector3(1.6, sd * 1.3, 1.6), base + fd * 0.2 - Vector3(0, 0, 0.25), 0.07)
		var w1 := S.size()
		if msl > 0.0 and K.FX:
			for k in 3:
				AL.missile(S, Tb, (mr.mouth as Vector3) + fd * (1.0 + 3.2 * msl * (1.0 + 0.35 * k)) + Vector3(0, sd * 0.25 * k, 0.4 * k * msl), fd, 0.75, 1.6 + 1.4 * msl)
		gr.append(["missile_fx", w1, S.size(), "fx"])
		var w2 := S.size()
		# back artillery pod: a short heavy plasma mortar lying in the carapace, raised on a cradle and elevated to fire
		var pv := Vector3(0.55, sd * 0.5, 1.95 + 0.55 * pods)
		# s10b M8 (ORCH board seq 331): the raised pods stand near vertical (was (0.55, 0.08, 0.85), 57 deg): at 57 deg the muzzle
		# faces looked at the camera (dot 0.92 in facing 1) and read as a pair of eyes on stalks. Near vertical, the max muzzle
		# dot over all 8 facings is 0.62 (scratch/s10b_rv1.cand.json, D90). Pose key pdir kept for exploration.
		var pr: Vector3 = a.get("pdir", Vector3(0.0, 0.08, 1.0))
		var pd := Vector3(-1, 0, 0.12).normalized().lerp(Vector3(pr.x, sd * pr.y, pr.z).normalized(), pods).normalized()
		var pu := Vector3(0, 0, 1) - pd * pd.z
		pu = pu.normalized() if pu.length() > 0.05 else Vector3(-1, 0, 0)
		if pods > 0.05:
			ML.actuator(S, Tb, pv - Vector3(0, 0, 0.2), Vector3(0, 1, 0), 0.22, 0.2, glow)
			ML.piston(S, Tb, pv + Vector3(-0.6, 0, -0.45), pv + pd * 0.4, 0.07)
			ML.piston(S, Tb, pv + Vector3(0.3, sd * 0.15, -0.45), pv + pd * 0.15 - Vector3(0, 0, 0.1), 0.06)
		# b8 (owner 03:32 gun bar): the pod is now ML.mortar_v2 (was plasma_cannon v1)
		var mchg := float(a.get("mchg", 0.8 if (pods > 0.5 and shells < 0.05) else 0.0))   # s10b: pose key mchg overrides the muzzle charge
		var cn := ML.mortar_v2(S, Tb, pv - pd * 0.62, pd, pu, 1.95, 0.155, {"glow": glow, "charge": mchg,
			"recoil": shells, "team": true, "seed": 7, "bias": 0.04 if pods > 0.3 else 0.0})
		bores.append([M.wm(Tb, cn.muzzle), M.wdir(Tb, cn.dir), 0.155, pods < 0.3, "mortar"])
		var w3 := S.size()
		if shells > 0.0 and K.FX:
			var cd: Vector3 = cn.dir
			AL.muzzle_flash(S, Tb, cn.muzzle, cd, 0.55)
			AL.missile(S, Tb, (cn.muzzle as Vector3) + cd * float(a.get("strav", 1.0)) * (2.5 + 4.0 * shells), cd, 0.9, 2.2)   # s10b: strav
		gr.append(["mortar_fx", w3, S.size(), "fx"])
		var w4 := S.size()
		# b8: rear muzzle shutter over the stowed mortar (the stowed muzzle rings must not read as a pair of eyes from the
		# back); it swings up out of the way as the pods rise
		if pods < 0.3:
			var sh_a := 1.6 * pods / 0.3
			var sn := Vector3(-cos(sh_a), 0, 0.15 + sin(sh_a)).normalized()
			ML.panel(S, Tb, Vector3(-1.02 + 0.3 * pods, sd * 0.5, 2.12 + 0.6 * pods), sn, Vector3(0, sd, 0), 0.72, 0.82, 0.08,
				{"kind": "fang", "split": 2, "rim": 0.03, "rivets": 3, "sigil": true, "sig_k": 0.4, "glow": glow, "team": true, "team_k": Vector2(0.45, 0.3),
				"team_at": Vector2(0.0, -0.3), "bias": 0.05})
			ML.piston(S, Tb, Vector3(-0.45, sd * 0.85, 2.3), Vector3(-0.98, sd * 0.85, 2.38), 0.05)
		# hatch plate over the pod: swings outward off the carapace as it rises
		var hn := Vector3(0, sd * sin(1.3 * pods), cos(1.3 * pods)).normalized()
		ML.panel(S, Tb, Vector3(0.45, sd * (0.5 + 0.45 * pods), 2.25 + 0.15 * pods), hn, Vector3(-1, 0, 0), 0.7, 1.4, 0.1,
			{"kind": "fang", "rim": 0.04, "rivets": 3, "runes": 2, "glow": glow, "seed": 64, "bias": 0.045})
		gr.append_array([["mortar_pod", w2, w3, "bulk"], ["pod_hatches", w4, S.size(), "bulk"]])
	return bores


## Effects: slam ring, sweep light, disrupted sparks.
static func _fx(S: Array, Tg: Dictionary, Tb: Dictionary, a: Dictionary, r: Dictionary) -> void:
	if not K.FX:
		return
	if a.has("hit"):
		var h := float(a.hit)
		AL.hover_shadow(S, Tg, Vector3(2.4, 0, 0), Vector2(1.5 + 3.0 * h, 1.5 + 3.0 * h), 1.0)
		AL.hover_shadow(S, Tg, Vector3(2.4, 0, 0), Vector2(0.8 + 2.0 * h, 0.8 + 2.0 * h), 0.6)
	if a.has("arc"):
		var ar: Array = a.arc
		ML.sweep_arc(S, Tb, Vector3(0.6, 0, 0.9), Vector3(1, 0, 0), Vector3(0, 1, 0), 4.6, float(ar[0]), float(ar[1]), 0.9)
		ML.sweep_arc(S, Tb, Vector3(0.6, 0, 1.0), Vector3(1, 0, 0), Vector3(0, 1, 0), 3.7, float(ar[0]) + 0.3, float(ar[1]), 0.45)
	if float(a.get("spark", 0.0)) > 0.0:
		var pts: Array = [M.wm(Tb, Vector3(2.9, 0, -0.1)), M.wm(Tb, Vector3(0.9, 1.2, 0.5)), M.wm(Tb, Vector3(0.9, -1.2, 0.5)), M.wm(Tb, Vector3(-0.1, 1.0, 0.2)),
			M.wm(Tb, Vector3(-0.1, -1.0, 0.2))]
		AL.sparks(S, M.pose(Tg.o, 0.0), pts, int(a.get("sseed", 0)), float(a.spark))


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


## Concept poses: neutral knuckle stance, then the four key attacks.
static func poses() -> Dictionary:
	return {
		"neutral": {"glow": 0.75, "pulse": 0.45, "crouch": 0.1, "pitch": -0.05},
		"fist_smash": {"glow": 1.0, "pulse": 1.0, "flare": 1.0, "charge": 1.0, "crouch": 0.35, "pitch": 0.55, "hp": -0.3,
			"lfist": Vector3(0.2, 2.2, 9.0), "rfist": Vector3(0.2, -2.2, 9.0), "lfd": Vector3(0.15, 0.35, 1), "rfd": Vector3(0.15, -0.35, 1),
			"lf": Vector3(-0.4, 1.35, 0.0), "rf": Vector3(-1.9, -1.3, 0.0)},
		"leap_slam": {"glow": 1.0, "pulse": 1.0, "flare": 0.8, "charge": 0.8, "air": 2.2, "air_pitch": -0.12, "crouch": 0.2, "pitch": 0.25, "hp": -0.2,
			"lfist": Vector3(0.0, 1.7, 7.3), "rfist": Vector3(0.0, -1.7, 7.3), "lfd": Vector3(-0.3, 0.4, 1), "rfd": Vector3(-0.3, -0.4, 1)},
		"missile_artillery": {"glow": 1.0, "pulse": 0.8, "flare": 0.7, "racks": 1.0, "pods": 1.0, "msl": 0.45, "shells": 0.6, "crouch": 0.35, "pitch": -0.1,
			"lfist": Vector3(1.6, 2.5, 0.62), "rfist": Vector3(1.6, -2.5, 0.62), "lf": Vector3(-0.8, 1.45, 0.0), "rf": Vector3(-1.2, -1.45, 0.0)},
		"blade_sweep": {"glow": 1.0, "pulse": 1.0, "flare": 0.8, "blade": 1.0, "crouch": 0.4, "pitch": -0.08, "yaw": 0.45, "arc": [-2.2, 0.4],
			"lfist": Vector3(0.2, 3.6, 1.7), "rfist": Vector3(3.3, -1.9, 1.5), "lfd": Vector3(-0.35, 1, 0.05), "rfd": Vector3(1, -0.15, 0.0),
			"lf": Vector3(-0.6, 1.5, 0.0), "rf": Vector3(-1.6, -1.2, 0.0)},
	}


## Kit pieces alone for the sheet's close-up panels: the energised fist and the fist in blade mode.
static func kit() -> Dictionary:
	return {
		"fist": func(S: Array) -> void:
			_fist(S, M.pose(Vector2.ZERO, 0.0), Vector3(-0.6, 0, 1.0), Vector3(1, 0, 0), Vector3(0, 0, 1), FS, 1.0, {"pulse": 1.0, "charge": 0.0}, 0.9),
		"mortar": func(S: Array) -> void:
			ML.mortar_v2(S, M.pose(Vector2.ZERO, 0.0), Vector3(-0.9, 0, 0.8), Vector3(1, 0, 0.3), Vector3(0, 0, 1), 1.95, 0.155, {"glow": 0.9, "team": true}),
		"fist_blade": func(S: Array) -> void:
			_fist(S, M.pose(Vector2.ZERO, 0.0), Vector3(-0.6, 0, 1.0), Vector3(1, 0, 0), Vector3(0, 0, 1), FS, 1.0, {"pulse": 1.0, "blade": 1.0}, 0.9),
	}


## s10 M8: blade_sweep key pose turned by the torso yaw: fist centres and knuckle directions rotate about the yaw pivot
## (-1.5, 0) so the blades sweep with the body (the arc light already turns with it).
static func _swept(bs: Dictionary, yw: float, arc: Array, k := 1.0, dz := 0.0) -> Dictionary:   # s10b: k (radius scale), dz (lift)
	var d := yw - float(bs["yaw"])
	var o := with(bs, {"yaw": yw, "arc": arc})
	for kk: String in ["lfist", "rfist"]:
		var p: Vector3 = bs[kk]
		var q := Vector3((p.x + 1.5) * k, p.y * k, 0.0).rotated(Vector3(0, 0, 1), d)
		o[kk] = Vector3(q.x - 1.5, q.y, p.z + dz)
	for kk: String in ["lfd", "rfd"]:
		o[kk] = (bs[kk] as Vector3).rotated(Vector3(0, 0, 1), d)
	return o


## In-game sets (shot list ai_ravager). Key frames are the concept poses.
static func sets() -> Dictionary:
	var P := poses()
	var nu: Dictionary = P.neutral
	var idle: Array = []
	for j in 6:
		var t := TAU * j / 6.0
		idle.append(with(nu, {"bob": 0.04 * sin(t), "pulse": 0.45 + 0.35 * sin(t), "hy": 0.2 * sin(t), "pitch": -0.05 + 0.02 * sin(t)}))
	var mv: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		mv.append(with(nu, {"ph": j / 8.0, "stride": 1.6, "bob": 0.12 * cos(2.0 * t), "pitch": -0.1 + 0.05 * sin(2.0 * t), "yaw": 0.06 * sin(t)}))
	var fsm: Dictionary = P.fist_smash
	var down := with(nu, {"crouch": 0.6, "pitch": -0.3, "flare": 0.8, "charge": 0.6, "hp": 0.1, "lfist": Vector3(2.6, 1.3, 0.62), "rfist": Vector3(2.6, -1.3, 0.62),
		"lfd": Vector3(0.4, -0.2, -1), "rfd": Vector3(0.4, 0.2, -1)})
	# s10 M8 sweep: the impact pose pitches a little less (-0.3 -> -0.15, crouch 0.6 -> 0.5) so the far leg stays in view
	down = with(down, {"crouch": 0.5, "pitch": -0.15})
	var smash: Array = [mix(nu, fsm, 0.45), fsm, with(mix(fsm, down, 0.55), {"charge": 1.0}), with(down, {"hit": 0.2}), with(down, {"hit": 0.7, "charge": 0.2}), mix(down, nu, 0.55)]
	var lp: Dictionary = P.leap_slam
	var coil := with(nu, {"crouch": 0.75, "pitch": -0.1, "charge": 0.4, "flare": 0.6, "lf": Vector3(0.1, 1.55, 0.0), "rf": Vector3(-0.4, -1.55, 0.0)})
	# s10 M8: in the air the legs swing forward under the body, reaching down (tucked legs vanished behind the chest)
	var tko := {"alf": Vector3(-0.6, 1.3, -2.9), "arf": Vector3(-0.8, -1.3, -2.85)}
	var apx := tko
	var lnd := tko
	var leap: Array = [coil, with(with(mix(coil, lp, 0.4), {"air": 0.8}), tko), with(lp, apx), with(with(lp, {"air": 2.6, "air_pitch": -0.25}), apx),
		with(with(mix(lp, down, 0.6), {"air": 1.0}), lnd),
		with(down, {"hit": 0.3}), with(down, {"hit": 0.8, "charge": 0.3}), mix(down, nu, 0.5)]
	var ma: Dictionary = P.missile_artillery
	# s10b M8 (ORCH board seq 331, shutter timing): frame 0 pods 0.3 -> 0.1 (the shutters are only cracked open and the muzzles
	# stay behind them; at 0.3 the shutter was gone and the muzzles looked straight back at the camera, dot 0.96 in facing 5);
	# frames 1-3 mchg 0: no glowing charge disc / ball in the muzzles before the mortars fire (frames 4-6 carry the flash)
	var art: Array = [with(nu, {"racks": 0.35, "pods": 0.1, "flare": 0.4}), with(mix(nu, ma, 0.7), {"msl": 0.0, "shells": 0.0, "mchg": 0.0}), with(ma, {"msl": 0.0, "shells": 0.0, "mchg": 0.0}),
		with(ma, {"msl": 0.15, "shells": 0.0, "mchg": 0.0}), with(ma, {"msl": 0.5, "shells": 0.3}), with(ma, {"msl": 0.9, "shells": 0.7}), with(ma, {"msl": 1.0, "shells": 1.0}),
		with(mix(ma, nu, 0.6), {"msl": 1.0, "shells": 0.0})]
	# s10 M8 sweep: the sweep is carried higher and a little closer (fists 1.5-1.7 m -> 3.0-3.2 m, radius x0.75): low fists
	# reaching toward the camera projected onto the feet line and read as planted extra limbs (up to 25.8 px into the band)
	var bs: Dictionary = with(P.blade_sweep, {"lfd": Vector3(-0.35, 1, 0.6), "rfd": Vector3(1, -0.15, 0.6), "lfist": Vector3(-0.22, 2.7, 3.2),
		"rfist": Vector3(2.1, -1.42, 3.0)})
	var hg := with(nu, {"crouch": 0.4, "lfist": Vector3(2.2, 0.6, 3.6), "rfist": Vector3(2.2, -0.6, 3.3), "lfd": Vector3(0.2, -1, 0.3), "rfd": Vector3(0.2, 1, 0.3)})
	var nf := with(nu, {"lfist": Vector3(1.25, 2.3, 0.62), "rfist": Vector3(1.25, -2.3, 0.62), "lfd": Vector3(0.35, 0.1, -1), "rfd": Vector3(0.35, -0.1, -1)})
	# s10b M8: wound-up frames 1-2 carried closer (radius x0.85) and 0.4 m higher: the right forearm reaching toward the camera
	# projected 0.6-3.3 px into the feet band in facings 3-4 (strut); now -6.4 / -3.9 px (scratch/s10b_rv1.cand.json)
	var sf: Array = [with(_swept(bs, -1.2, [-0.2, -0.1], 0.85, 0.4), {"lf": Vector3(-1.8, 1.4, 0.0)}), _swept(bs, -0.6, [-1.0, -0.4], 0.85, 0.4), _swept(bs, 0.0, [-1.6, -0.2]), bs, _swept(bs, 0.9, [-1.6, 0.9]),
		with(_swept(bs, 1.3, [-0.4, 1.3]), {"blade": 0.7})]
	# s10 M8 sweep: the half-out blades of frames 0 and 7 keep the raised knuckle direction (mixing toward the knuckle stance
	# pointed them down into the ground, a strut read in facings 1 and 7)
	# frames 0 / 7: fists raised before the face (the brace high guard), blades sliding out crossed / retracting
	var sweep: Array = [with(hg, {"blade": 0.5, "flare": 0.5})] + sf + [with(hg, {"blade": 0.2, "flare": 0.3})]
	# s10 M8 sweep: high guard (fists before the face, elbows tucked); the low guard hung the elbows to the feet line (strut read)
	var guard := with(nu, {"crouch": 0.55, "pitch": 0.1, "lfist": Vector3(2.2, 0.6, 3.6), "rfist": Vector3(2.2, -0.6, 3.3), "lfd": Vector3(0.2, -1, 0.3),
		"rfd": Vector3(0.2, 1, 0.3)})
	var brace: Array = []
	for t: float in [0.35, 0.7, 0.92, 1.0]:
		brace.append(mix(nu, guard, t))
	var dis: Array = []
	for j in 6:
		dis.append(with(nu, {"sag": minf(1.0, (j + 1) / 4.0), "glow": [0.5, 0.15, 0.4, 0.1, 0.25, 0.12][j], "flick": j, "sseed": j, "spark": [1.0, 0.7, 1.0, 0.5, 0.4, 0.3][j],
			"hp": 0.3 * minf(1.0, j / 3.0)}))
	var dth: Array = []
	for j in 6:
		var t := j / 5.0
		dth.append(with(nu, {"sag": minf(1.0, t * 2.0), "fall": clampf((t - 0.15) * 1.2, 0.0, 1.0), "glow": maxf(0.0, 0.6 - t), "spark": 0.6 if j < 2 else 0.0, "sseed": 20 + j,
			"flick": j}))
	return {
		"idle": {"kind": "idle", "fps": 6, "loop": true, "frames": idle},
		"move": {"kind": "move", "fps": 10, "loop": true, "frames": mv},
		"fist_smash": {"kind": "attack", "fps": 9, "loop": false, "frames": smash},
		"leap_slam": {"kind": "attack", "fps": 9, "loop": false, "frames": leap},
		"missile_artillery": {"kind": "attack", "fps": 9, "loop": false, "frames": art},
		"blade_sweep": {"kind": "signature", "fps": 10, "loop": false, "frames": sweep},
		"brace": {"kind": "defense", "fps": 8, "loop": false, "frames": brace},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
