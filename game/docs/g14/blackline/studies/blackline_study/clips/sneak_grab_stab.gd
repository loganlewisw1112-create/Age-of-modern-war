extends RefCounted
## Silent kill from behind: rifle onto the back, knife out on the creep, left hand clamps the mouth, blade into the neck, body lowered without a sound. Combat to combat, 0.53 m forward.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const V = preload("../victims.gd")
const LEN := 4.2
const D := 1.45                # where he stands
const E := Vector2(0.53, 0.18) # ground covered
const GRAB := 1.10
const STAB := 1.27
const OUT := 1.64              # blade leaves
const LIMP := 1.58
const DOWN := 2.72
static var g0: Transform3D

static func info() -> Dictionary:
	return {"title": "Silent knife kill", "len": LEN, "loop": false, "cw": 60, "ch": 40, "px": 0.42, "py": 0.68}

static func ground(t: float) -> Vector2:
	return E * float(trk([[0.15, 0.0], [1.15, 1.0]], t))

# ---------------------------------------------------------------- him
static func alive(t: float) -> Dictionary:      # up to LIMP; his own space, root puts him at D
	var v := V.stand()
	v.root = V.place(0.0, Vector3(D, 0, 0))
	v.pel = trk([[0.0, Vector3(0, 0.008, 0.920)], [0.7, Vector3(0, -0.008, 0.921)], [GRAB, Vector3(0, 0, 0.920)], [1.22, Vector3(-0.085, 0.0, 0.915)], [1.36, Vector3(-0.075, 0.01, 0.905)], [LIMP, Vector3(-0.075, 0.015, 0.865)]], t)
	ypr(v, "p", trk([[GRAB, Vector3.ZERO], [1.24, Vector3(-0.05, 0.24, 0)], [LIMP, Vector3(-0.10, 0.12, 0)]], t))
	ypr(v, "c", trk([[0.0, Vector3(0.05, -0.05, 0)], [GRAB, Vector3(0.02, -0.04, 0)], [1.23, Vector3(-0.05, 0.30, 0)], [STAB + 0.05, Vector3(0.10, 0.34, -0.06)], [LIMP, Vector3(0.0, 0.16, 0)]], t))
	ypr(v, "h", trk([[0.0, Vector3(0.25, -0.03, 0)], [0.45, Vector3(0.22, -0.05, 0)], [0.85, Vector3(-0.12, -0.02, 0)], [GRAB, Vector3(-0.14, -0.02, 0)], [1.23, Vector3(-0.32, 0.62, -0.10)], [LIMP, Vector3(-0.35, 0.50, -0.20)]], t))
	var up: float = trk([[GRAB + 0.02, 0.0], [1.25, -0.55], [1.38, -0.62], [LIMP, -0.25]], t)
	v.fl = roll_sole(Vector3(0.05, -0.12, 0), -0.15, -0.15, up)
	v.flpitch = up
	var up2: float = trk([[GRAB + 0.04, 0.0], [1.28, -0.50], [1.44, -0.30], [LIMP, -0.40]], t)
	v.fr = roll_sole(Vector3(-0.05, 0.12, 0), 0.22, 0.22, up2)
	v.frpitch = up2
	if g0 == Transform3D():
		g0 = gun_local(V.stand())
	vgun(v, g0, R.ss(1.16, 1.42, t), 0.10 * sin((t - 1.2) * 14.0) * R.ss(1.2, 1.3, t))
	return v

static func dying(t: float) -> Dictionary:      # alive + his hands clawing at the arm over his mouth
	var v := alive(t)
	if t < GRAB:
		return v
	var p := world(minf(t, LIMP))
	var X: Transform3D = (v.root as Transform3D).affine_inverse()
	var wr: Vector3 = p.lh.p
	var el := elbow(p, "l")
	var arm := (el - wr).normalized()
	var on_l := {"p": wr.lerp(el, 0.42) + Vector3(0.050, -0.030, -0.035), "x": Vector3(-0.45, 0.35, 0.80), "z": Vector3(0.75, -0.55, 0.2), "curl": 0.85}
	var on_r := {"p": wr.lerp(el, 0.10) + Vector3(0.060, 0.045, -0.055), "x": Vector3(-0.45, -0.45, 0.75), "z": Vector3(0.85, 0.35, 0.3), "curl": 0.85}
	for h: Dictionary in [on_l, on_r]:
		h.p = X * (h.p as Vector3)
	var wl := R.ss(GRAB + 0.04, 1.25, t)
	var wr2 := R.ss(GRAB + 0.09, 1.33, t)
	v.lh = R.mix_item(V.grip(v, "rifle", "l"), on_l, wl)
	v.rh = R.mix_item(V.grip(v, "rifle", "r"), on_r, wr2)
	v.polel = Vector3(-0.1, -0.9, -0.7)
	v.poler = Vector3(0.0, 0.9, -0.7)
	return v

static func lean(a: float, u: Vector3, yaw: float) -> Basis:       # torso tipped by a towards u (away from his face), then turned about its own axis
	var z := Vector3(0, 0, cos(a)) + u * sin(a)
	return Basis(z.normalized(), yaw) * V._b3(Vector3(0, 0, sin(a)) - u * cos(a), z)

## From here on he is authored, limp: drops, is caught with a jerk against the arm under his shoulder, folds down to sit, then is laid on his back beside the left boot.
static func limp(t: float) -> Dictionary:
	var a0 := V.bake(dying(LIMP))
	var v := a0.duplicate()
	var az: float = trk([[LIMP, PI], [1.98, PI + 0.04], [2.36, PI + 0.12], [DOWN, PI + 0.26]], t)
	var u := Vector3(cos(az), sin(az), 0)
	var f := -u
	var rt := Vector3(-f.y, f.x, 0)
	v.pel = trk([[LIMP, Vector3(1.375, 0.015, 0.865)], [1.72, Vector3(1.365, 0.005, 0.775)], [1.84, Vector3(1.355, 0.0, 0.655)], [1.94, Vector3(1.350, -0.01, 0.630)], [2.18, Vector3(1.365, -0.05, 0.350)], [2.36, Vector3(1.390, -0.09, 0.135)], [2.46, Vector3(1.400, -0.10, 0.118)], [DOWN, Vector3(1.415, -0.11, 0.115)]], t)
	var w: Vector3 = trk([[LIMP, Vector3(0.10, 0.15, 0.52)], [1.84, Vector3(0.12, 0.30, 0.66)], [1.95, Vector3(0.18, 0.33, 0.74)], [2.18, Vector3(0.46, 0.50, 0.92)], [2.36, Vector3(0.86, 0.72, 1.12)], [2.48, Vector3(1.08, 0.92, 1.28)], [DOWN, Vector3(1.52, 1.49, 1.62)], [2.80, Vector3(1.52, 1.49, 1.62)], [2.96, Vector3(1.52, 1.49, 1.54)]], t)
	v.pB = lean(w.x, u, trk([[LIMP, -0.10], [2.0, 0.0]], t))
	v.cB = lean(w.y, u, trk([[LIMP, 0.0], [1.9, 0.08], [DOWN, 0.0]], t))
	v.hB = lean(w.z, u, trk([[LIMP, -0.35], [1.95, -0.22], [DOWN, -0.10], [2.80, -0.10], [3.02, -0.42]], t))
	v.hoff = Vector3(0, 0, 0.004)
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var stand: Vector3 = a0["f" + k] + (a0["f" + k + "B"] as Basis).z * V.ANK
		var laid := Vector3(1.415, -0.11, 0) + f * (0.80 if k == "r" else 0.60) + rt * (0.15 if k == "r" else -0.24) + Vector3(0, 0, 0.078)
		var g := R.ss(1.90, DOWN - 0.06, t) if k == "r" else R.ss(2.00, DOWN + 0.04, t)
		var an := stand.lerp(laid, g) + Vector3(0, 0, 0.02 * sin(PI * g))
		var roll := R.ss(1.66, 1.98, t) * (1.0 - g) * 0.35 * s
		var be := g * (1.25 if k == "r" else 0.55)
		v["f" + k + "B"] = V._b3(f * cos(be) + Vector3(0, 0, sin(be)) + rt * s * (0.10 + 0.55 * g), Vector3(0, 0, cos(be)) - f * sin(be) + rt * roll)
		v["f" + k] = an - (v["f" + k + "B"] as Basis).z * V.ANK
		var bent := R.ss(LIMP, 1.93, t)
		v["k" + k] = f * lerpf(1.0, 0.35, g) + Vector3(0, 0, 0.5 * bent + 0.5 * g) + rt * s * (0.10 + 0.30 * bent + (0.0 if k == "r" else 0.75 * g))
	var F := V.frames(v)
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var sh: Vector3 = F["shoulder_" + k]
		var y := (v.cB as Basis).y * s
		var h := minf(0.520, sh.z - 0.045)
		var r := sqrt(maxf(0.0, 0.530 * 0.530 - h * h))
		var side := (Vector3(y.x, y.y, 0).normalized() + f * (0.20 if k == "l" else 0.6)).normalized()
		var sw: float = trk([[LIMP, 0.0], [1.76, 0.12], [1.94, -0.08], [2.10, 0.05], [2.26, 0.0]], t)
		var g := {"p": sh + Vector3(0, 0, -h) + side * r + f * sw, "x": (Vector3(0, 0, -h) + side * r + f * sw * 0.5).normalized(), "z": y + Vector3(0, 0, -0.9 * (r / 0.53)), "curl": 0.5}
		if k == "r":
			var lapw := R.ss(1.76, 2.16, t)
			g = R.mix_item(g, local(F.chest, Vector3(0.175, -0.020, -0.020), Vector3(0.10, -0.95, -0.25), Vector3(1.0, 0.1, 0.0), 0.5), lapw)
			y = y.lerp(y * 1.3 - (v.cB as Basis).z * 0.7, lapw)
		var lo := R.ss(LIMP - 0.02, 1.86, t)
		v[k + "h"] = R.mix_item(a0[k + "h"], g, lo)
		v["pole" + k] = (a0["pole" + k] as Vector3).lerp(y * 0.6 + u * 0.7 + Vector3(0, 0, -0.1), lo)
	return V._mix(a0, v, R.ss(LIMP - 0.01, 1.72, t)) if t < 1.72 else v

static func him(t: float) -> Dictionary:
	if t <= LIMP:
		return dying(t)
	var v := limp(t)
	v.die = R.ss(LIMP - 0.1, LIMP + 0.5, t)
	vgun(v, g0, 1.0, 0.06 * sin((t - 1.2) * 14.0) * (1.0 - R.ss(1.6, 2.3, t)) - 0.30 * R.ss(2.0, 2.6, t))
	return v

static func wet(t: float) -> Array:
	return [["chest", Vector3(0.030, 0.068, 0.372), Vector3(0.2, 1, 0.3), 0.030 * R.ss(STAB, STAB + 0.2, t) + 0.014 * R.ss(OUT, 2.2, t)], ["chest", Vector3(0.105, 0.075, 0.300), Vector3(1, 0.3, 0.4), 0.045 * R.ss(1.45, 2.4, t)]]

# ---------------------------------------------------------------- Blackline, in the world
static func world(t: float) -> Dictionary:
	var e := Vector3(E.x, E.y, 0)
	var p := R.combat()
	p.pel = trk([[0.0, PEL], [0.22, Vector3(-0.05, 0.0, 0.870)], [0.50, Vector3(0.10, 0.04, 0.835)], [0.80, Vector3(0.40, 0.04, 0.850)], [1.04, Vector3(0.80, 0.055, 0.955)], [GRAB, Vector3(0.84, 0.055, 0.965)], [STAB, Vector3(0.83, 0.06, 0.960)], [LIMP, Vector3(0.76, 0.07, 0.945)],
		[1.95, Vector3(0.54, 0.13, 0.790)], [2.35, Vector3(0.42, 0.19, 0.600)], [DOWN - 0.04, Vector3(0.50, 0.13, 0.490)], [2.80, Vector3(0.50, 0.13, 0.490)], [3.06, Vector3(0.45, 0.17, 0.555)], [3.36, Vector3(0.44, 0.18, 0.830)], [3.70, PEL + e + Vector3(0.01, 0, -0.02)], [4.05, PEL + e]], t)
	ypr(p, "p", trk([[0.0, CP], [0.50, Vector3(0.42, -0.34, 0)], [0.80, Vector3(0.10, -0.26, 0)], [GRAB, Vector3(-0.18, -0.12, 0)], [LIMP, Vector3(-0.12, -0.10, 0)], [2.35, Vector3(-0.10, -0.34, 0)], [2.95, Vector3(-0.08, -0.36, 0)], [3.70, CP]], t))
	ypr(p, "c", trk([[0.0, CC], [0.26, Vector3(0.28, -0.60, 0)], [0.54, Vector3(-0.42, -0.84, -0.12)], [0.82, Vector3(0.22, -0.48, 0)], [1.03, Vector3(0.34, -0.26, 0)], [GRAB, Vector3(0.30, -0.24, 0)], [STAB, Vector3(-0.34, -0.17, 0), "x"], [LIMP, Vector3(-0.22, -0.16, 0)], [2.05, Vector3(-0.30, -0.62, 0)], [DOWN - 0.04, Vector3(-0.24, -1.22, 0)],
		[2.80, Vector3(-0.24, -1.22, -0.02)], [2.94, Vector3(-0.46, -1.0, -0.05)], [3.13, Vector3(-0.68, -0.99, -0.32)], [3.46, Vector3(0.24, -0.56, 0)], [3.90, CC]], t))
	ypr(p, "h", trk([[0.0, CH], [0.25, Vector3(0.0, -0.06, 0.0)], [0.80, Vector3(0.0, -0.02, 0)], [GRAB, Vector3(-0.05, -0.10, 0.05)], [LIMP, Vector3(-0.02, -0.16, 0.12)], [2.10, Vector3(0.05, -0.55, 0)], [DOWN, Vector3(0.0, -0.85, 0)], [2.86, Vector3(0.02, -0.80, 0)], [3.02, Vector3(0.62, -0.10, 0), "s"], [3.20, Vector3(0.58, -0.10, 0)], [3.42, Vector3(-0.30, -0.10, 0)], [3.85, CH]], t))
	p.hoff = trk([[0.0, CO], [0.20, Vector3(0.02, 0.02, -0.02)], [0.90, Vector3(0.02, 0.02, -0.02)], [GRAB, Vector3(0.0, 0.055, -0.01)], [1.60, Vector3(0.0, 0.055, -0.01)], [2.0, Vector3(0.02, 0.0, -0.02)], [3.45, Vector3(0.02, 0.02, -0.02)], [3.90, CO]], t)
	put_foot(p, "r", foot([[0, 0.24, FR, 0.55, 0.10], [0.72, 1.74, Vector3(0.62, 0.22, 0), 0.30, 0.055], [2.02, 3.14, Vector3(0.00, 0.33, 0), 0.32, 0.07], [3.46, 9, FR + e, 0.55, 0]],
		[[0.14, 0.0], [0.24, -0.45], [0.50, 0.05], [0.66, -0.22], [0.72, -0.20], [0.82, 0.0], [0.98, 0.0], [GRAB, -0.30], [1.62, -0.20], [1.74, -0.35], [1.90, -0.30], [2.02, -0.50], [2.35, -1.05], [DOWN, -1.18], [2.95, -1.18], [3.12, -0.75], [3.40, -0.12], [3.50, 0.0]], [[0, 0.0]], t))
	put_foot(p, "l", foot([[0, 0.80, FL, -0.04, 0.09], [1.08, 1.98, Vector3(1.04, -0.23, 0), -0.05, 0.05], [2.28, 9, FL + e, -0.04, 0]],
		[[0.62, 0.0], [0.80, -0.50], [1.0, 0.10], [1.08, 0.06], [1.15, 0.0], [1.80, 0.0], [1.98, 0.22], [2.12, 0.0], [2.28, -0.18], [2.38, 0.0]], [[0, 0.0]], t))
	legs(p)
	var w: float = trk([[0.03, 0.0], [0.27, 0.45], [0.50, 1.0], [3.18, 1.0], [3.46, 0.45], [3.86, 0.0]], t)
	stow(p, w)
	# the knife and the hand that has it
	var f := R.frames(p)
	const DRAW := 0.55
	const SEAT := 3.12
	if t > DRAW and t < SEAT:
		var s := R.sheathed(p)
		var clear := R.item((s.p as Vector3) - (s.x as Vector3) * 0.19 + Vector3(0.10, -0.01, 0.03), (s.x as Vector3) + Vector3(0.45, 0, 0), s.z)
		var across := local(f.chest, Vector3(0.45, 0.02, -0.02), Vector3(0.75, -0.45, -0.35), Vector3(0.45, 0.0, 0.85))
		var low := local(f.chest, Vector3(0.24, 0.26, 0.02), Vector3(0.95, -0.25, 0.35), Vector3(-0.35, 0.1, 0.9))
		var ks: Array = [[DRAW, s], [0.64, clear], [0.73, across], [0.86, low], [1.02, low]]
		if t > 1.0:
			var c: Dictionary = V.frames(alive(minf(t, LIMP))).chest
			var dir := Vector3(0.42, -0.76, -0.50).normalized()
			var up := Vector3(0.55, 0.62, -0.56)
			var inn := local(c, V.NECK_R - dir * 0.040, dir, up)
			var tw := local(c, V.NECK_R - dir * 0.034, (dir + Vector3(0.10, 0.0, 0.08)).normalized(), Vector3(0.9, 0.1, -0.2))
			ks = [[DRAW, s], [0.64, clear], [0.73, across], [0.86, low], [1.02, low], [1.17, local(c, V.NECK_R - dir * 0.30 + Vector3(-0.03, 0.05, 0.02), dir, up)], [STAB, inn, "x"], [STAB + 0.07, inn], [1.50, tw], [LIMP, tw]]
			if t > LIMP:
				var d: Dictionary = V.frames(him(t)).chest
				tw = local(d, V.NECK_R - dir * 0.034, (dir + Vector3(0.10, 0.0, 0.08)).normalized(), Vector3(0.9, 0.1, -0.2))
				var rip := local(d, V.NECK_R - dir * 0.30 + Vector3(-0.02, 0.04, 0.0), dir, Vector3(0.9, 0.1, -0.2))
				var prop := R.item(B.bp(d, Vector3(0.10, 0.300, 0.190)), Vector3(0.80, 0.45, 0.40), Vector3(-0.2, -0.35, 0.9))     # fist under his arm, blade clear of him
				var tuck := R.item(B.bp(f.chest, Vector3(0.33, 0.20, 0.02)), Vector3(0.55, -0.35, 0.75), Vector3(-0.8, 0.0, 0.6))
				ks = [[LIMP, tw], [OUT + 0.08, rip], [1.86, prop], [2.64, prop], [2.80, tuck], [2.93, across], [3.03, clear], [SEAT, s]]
		p["knife"] = path(ks, t)
		p.knife["hot"] = R.ss(0.62, 0.90, t) * (1.0 - R.ss(2.80, 3.02, t))
		p["rh"] = "knife"
		tie(p, "r")
	elif t <= DRAW:
		p["rh"] = path([[0.27, flank(p)], [0.41, local(f.chest, Vector3(0.44, 0.12, 0.0), Vector3(0.3, -0.7, -0.6), Vector3(0.8, 0.5, 0.2), 0.35)], [DRAW, R.grip(R.full(p), "knife", "r")]], t) if t > 0.27 else "rifle"
	else:
		p["rh"] = "rifle" if t >= 3.46 else path([[SEAT, R.grip(R.full(p), "knife", "r")], [3.23, local(f.chest, Vector3(0.40, 0.10, 0.10), Vector3(0.4, -0.3, -0.8), Vector3(0.7, 0.6, 0.2), 0.35)], [3.46, flank(p)]], t)
		tie(p, "r")
	# left hand: off the gun, up, over his mouth, down with him, back to the gun
	var gl := R.grip(R.full(p), "rifle", "l")
	var free := local(f.chest, Vector3(0.33, -0.20, 0.10), Vector3(0.75, 0.35, 0.45), Vector3(0.2, -0.9, 0.3), 0.35)
	if t < 0.06 or t > 3.84:
		p["lh"] = "rifle"
	elif t < 0.95:
		p["lh"] = path([[0.06, gl], [0.30, free], [0.80, local(f.chest, Vector3(0.36, -0.20, 0.26), Vector3(0.70, 0.35, 0.60), Vector3(0.1, -0.95, 0.2), 0.25)], [0.95, item_world(Vector3(D - 0.36, -0.30, 1.50), Vector3(0.85, 0.35, 0.35), Vector3(0.1, -0.9, 0.3), 0.18)]], t)
	else:
		var hd: Dictionary = V.frames(alive(minf(t, LIMP)) if t <= LIMP else him(t)).head
		var mouth := local(hd, Vector3(0.138, -0.052, 0.050), Vector3(0.10, 1.0, 0.02), Vector3(1.0, -0.10, 0.0), 0.50)
		if t < DOWN + 0.04:
			p["lh"] = path([[0.95, item_world(Vector3(D - 0.36, -0.30, 1.50), Vector3(0.85, 0.35, 0.35), Vector3(0.1, -0.9, 0.3), 0.18)], [1.03, item_world(Vector3(D + 0.10, -0.22, 1.60), Vector3(0.75, 0.65, 0.05), Vector3(0.65, -0.75, 0.1), 0.20)], [GRAB, mouth, "x"]], t)
		else:
			p["lh"] = path([[DOWN + 0.04, mouth], [2.95, item_world((mouth.p as Vector3) + Vector3(-0.05, 0.05, 0.16), Vector3(0.6, 0.3, -0.7), Vector3(0.7, -0.3, 0.6), 0.25)], [3.36, free], [3.84, gl]], t)
	tie(p, "l")
	p.polel = trk([[0.05, p.polel], [0.30, Vector3(-0.5, -0.8, -0.6)], [0.95, Vector3(-0.2, -0.9, -0.5)], [GRAB, Vector3(0.45, -0.8, -0.9)], [LIMP, Vector3(0.40, -0.8, -0.9)], [2.4, Vector3(-0.3, -0.9, 0.1)], [2.95, Vector3(-0.4, -0.9, -0.1)], [3.75, p.polel]], t)
	p.poler = trk([[0.05, p.poler], [0.25, Vector3(-0.7, 0.8, -0.3)], [0.55, Vector3(1.0, 0.7, -0.2)], [0.84, Vector3(-0.8, 0.7, -0.5)], [1.17, Vector3(-0.4, 1.0, 0.25)], [1.60, Vector3(-0.4, 1.0, 0.0)], [2.0, Vector3(-0.5, 0.9, -0.4)], [3.05, Vector3(1.0, 0.8, -0.1)], [3.40, Vector3(-0.8, 0.8, -0.2)], [3.85, p.poler]], t)
	return p

static func item_world(p: Vector3, x: Vector3, z: Vector3, curl := 0.9) -> Dictionary:
	return {"p": p, "x": x, "z": z, "curl": curl}

static func pose(t: float) -> Dictionary:
	return to_body(world(t), ground(t))

static func props(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t)
	var o := Vector3(g.x, g.y, 0)
	sling(S, T, pose(t), R.ss(0.05, 0.25, t) * (1.0 - R.ss(3.60, 3.84, t)))
	if V.none():
		return
	var v := V.bake(him(t))
	v.root = Transform3D(Basis.IDENTITY, -o)
	v.wet = wet(t)
	V.build(S, T, v)
	var c: Vector3 = V.pt(alive(STAB), "chest", V.NECK_R) - o
	V.hurt(S, T, c, Vector3(0.1, 1.0, 0.25), t - STAB, 0.7, 3)
	c = V.pt(him(OUT + 0.02), "chest", V.NECK_R) - o
	V.hurt(S, T, c, Vector3(-0.2, 1.0, 0.35), t - OUT - 0.02, 1.0, 5)
	V.stain(S, T, Vector3(0.86, -0.16, 0) - o, 0.11 * R.ss(2.7, 4.1, t))
	V.thud(S, Vector3(1.40, -0.10, 0) - o, t - 2.40, 0.10)
	V.thud(S, Vector3(1.00, -0.22, 0) - o, t - DOWN + 0.02, 0.08)

# ---------------------------------------------------------------- shared helpers (copied between the close-combat clips)
## Smooth track through keys [[time, value, "x"?], ...] without stopping at each key. "x" = arrive at full speed (an impact).
static func trk(ks: Array, t: float):
	var n := ks.size()
	if t <= float(ks[0][0]):
		return ks[0][1]
	if t >= float(ks[n - 1][0]):
		return ks[n - 1][1]
	var i := 0
	while t > float(ks[i + 1][0]):
		i += 1
	var h: float = float(ks[i + 1][0]) - float(ks[i][0])
	var s: float = (t - float(ks[i][0])) / h
	var hit: bool = ks[i + 1].size() > 2
	if ks[i][1] is Vector3:
		var o := Vector3.ZERO
		for c in 3:
			o[c] = _h(ks[i][1][c], ks[i + 1][1][c], _sl(ks, i, c) * h, (1.3 * (ks[i + 1][1][c] - ks[i][1][c])) if hit else _sl(ks, i + 1, c) * h, s)
		return o
	return _h(ks[i][1], ks[i + 1][1], _sl(ks, i, -1) * h, (1.3 * (float(ks[i + 1][1]) - float(ks[i][1]))) if hit else _sl(ks, i + 1, -1) * h, s)

static func _h(a: float, b: float, m0: float, m1: float, s: float) -> float:
	return a * (2 * s * s * s - 3 * s * s + 1) + m0 * (s * s * s - 2 * s * s + s) + b * (3 * s * s - 2 * s * s * s) + m1 * (s * s * s - s * s)

static func _sl(ks: Array, i: int, c: int) -> float:   # slope at key i; zero at the ends and at turning points, so nothing overshoots
	if i == 0 or i == ks.size() - 1:
		return 0.0
	var v: Array = []
	for j in [i - 1, i, i + 1]:
		v.append(float(ks[j][1]) if c < 0 else float(ks[j][1][c]))
	var h0 := float(ks[i][0]) - float(ks[i - 1][0])
	var h1 := float(ks[i + 1][0]) - float(ks[i][0])
	var d0: float = (v[1] - v[0]) / h0
	var d1: float = (v[2] - v[1]) / h1
	if d0 * d1 <= 0.0:
		return 0.0
	var a := 2.0 * h1 + h0
	var b := h1 + 2.0 * h0
	return (a + b) / (a / d0 + b / d1)

## Sole point of a foot that stands at flat point g, rolled about its ball (pitch < 0) or heel (pitch > 0).
static func roll_sole(g: Vector3, yaw0: float, yaw: float, b: float) -> Vector3:
	if b > 0.0:
		return g - R.fwd(yaw0, 0) * 0.11 + R.fwd(yaw, b) * 0.11
	return g + R.fwd(yaw0, 0) * 0.135 - R.fwd(yaw, b) * 0.135

## Steps. st = [[land, leave, flat point, yaw, lift of the step that follows], ...]; pit / yw = tracks of extra pitch and yaw. Returns [sole, yaw, pitch, contact].
static func foot(st: Array, pit: Array, yw: Array, t: float) -> Array:
	var b: float = trk(pit, t)
	var dy: float = trk(yw, t)
	for i in st.size():
		var q: Array = st[i]
		if t <= float(q[1]) or i == st.size() - 1:
			return [roll_sole(q[2], q[3], float(q[3]) + dy, b), float(q[3]) + dy, b, "flat" if absf(b) < 0.004 else ("ball" if b < 0.0 else "heel")]
		var n: Array = st[i + 1]
		if t < float(n[0]):
			var s := (t - float(q[1])) / (float(n[0]) - float(q[1]))
			var p0 := roll_sole(q[2], q[3], float(q[3]) + float(trk(yw, q[1])), trk(pit, q[1]))
			var p1 := roll_sole(n[2], n[3], float(n[3]) + float(trk(yw, n[0])), trk(pit, n[0]))
			var o := p0.lerp(p1, s * s * (3.0 - 2.0 * s))
			o.z += float(q[4]) * pow(sin(PI * s), 1.3)
			o.z = maxf(o.z, maxf(0.135 * sin(-b), 0.11 * sin(b)) + 0.002)
			return [o, lerpf(q[3], n[3], s * s * (3.0 - 2.0 * s)) + dy, b, ""]
	return []

static func put_foot(p: Dictionary, k: String, f: Array) -> void:
	p["f" + k] = f[0]
	p["f" + k + "yaw"] = f[1]
	p["f" + k + "pitch"] = f[2]
	p["c" + k] = f[3]

## Hips can never be further from a foot than the leg is long.
static func legs(p: Dictionary, reach := 1.012) -> void:
	for n in 4:
		var f := R.frames(p)
		for k in ["l", "r"]:
			var v: Vector3 = f["ankle_goal_" + k] - f["hip_" + k]
			if v.length() > reach:
				p.pel += v.normalized() * (v.length() - reach)

static func bas(F: Dictionary) -> Basis:
	return Basis(B.bd(F, Vector3(1, 0, 0)), B.bd(F, Vector3(0, 1, 0)), B.bd(F, Vector3(0, 0, 1)))

## Hold the rifle by its grip: wrist of the right hand at h, bore x, top z.
static func gun(p: Dictionary, h: Vector3, x: Vector3, z: Vector3) -> void:
	x = x.normalized()
	z = (z - x * z.dot(x)).normalized()
	p["rd"] = x
	p["ru"] = z
	p["rp"] = h - x * 0.195 - z.cross(x) * 0.040 + z * 0.105

## The rifle never leaves the reach of the hands that hold it.
static func reach(p: Dictionary, mx := 0.598) -> void:
	for n in 6:
		var f := R.frames(p)
		for k in ["r", "l"]:
			if p.get(k + "h", "rifle") is String and p.get(k + "h", "rifle") == "rifle":
				var h: Dictionary = R.grip(p, "rifle", k)
				var v: Vector3 = f["shoulder_" + k] - h.p
				if v.length() > mx:
					p.rp += v.normalized() * (v.length() - mx)

const FL := Vector3(0.27, -0.12, 0)     # combat feet
const FR := Vector3(-0.31, 0.15, 0)

## Smooth orientation track: ks = [[time, forward, up], ...] -> Basis(forward, right, up).
static func qt(ks: Array, t: float) -> Basis:
	var a: Array = []
	var b: Array = []
	var last := Quaternion.IDENTITY
	for k: Array in ks:
		var x: Vector3 = (k[1] as Vector3).normalized()
		var z: Vector3 = k[2]
		z = (z - x * z.dot(x)).normalized()
		var q := Basis(x, z.cross(x), z).get_rotation_quaternion()
		if not a.is_empty() and q.dot(last) < 0.0:
			q = -q
		last = q
		var hit: Array = ["x"] if k.size() > 3 else []
		a.append([k[0], Vector3(q.x, q.y, q.z)] + hit)
		b.append([k[0], q.w] + hit)
	var v: Vector3 = trk(a, t)
	return Basis(Quaternion(v.x, v.y, v.z, trk(b, t)).normalized())

## Soft dust without a hard rim: age d s, size metres, dir = drift.
static func haze(S: Array, c: Vector3, d: float, size := 0.25, dir := Vector3.ZERO, life := 0.6, a := 0.11) -> void:
	if d < 0.0 or d > life:
		return
	var pt := R.M.part(S, 8)
	var g := d / life
	for j in 6:
		var an := j * 2.399 + c.x * 9.0
		var o := Vector3(cos(an), sin(an), 0) * size * (0.35 + 0.75 * sqrt(g)) * (0.5 + 0.12 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.12 + 0.45 * g) * (0.5 + 0.12 * j))
		R.puff(pt, c + o, size * (0.20 + 0.38 * sqrt(g)), Color(0.68, 0.65, 0.56, a * (1.0 - g)))



# ---------------------------------------------------------------- takedown helpers (copied between the takedown clips)
const CP := Vector3(0.24, -0.16, 0)     # R.combat(): yaw pitch roll of pelvis, chest, head; neck shift; hips
const CC := Vector3(0.36, -0.46, 0)
const CH := Vector3(0.02, -0.20, 0.16)
const CO := Vector3(0.045, 0.060, -0.062)
const PEL := Vector3(-0.055, 0, 0.945)

static func ypr(p: Dictionary, k: String, v: Vector3) -> void:
	p[k + "yaw"] = v.x
	p[k + "pitch"] = v.y
	p[k + "roll"] = v.z

## Everything placed in the world slides back by the ground already covered.
static func to_body(p: Dictionary, g: Vector2) -> Dictionary:
	var v := Vector3(g.x, g.y, 0)
	for k in ["pel", "fl", "fr", "rp"]:
		if p.has(k):
			p[k] -= v
	for k in ["lh", "rh", "knife", "pistol"]:
		if p.has(k) and p[k] is Dictionary:
			p[k] = p[k].duplicate()
			p[k].p -= v
	return p

static func local(F: Dictionary, p: Vector3, x: Vector3, z: Vector3, curl := 0.9) -> Dictionary:   # hand or item given in a frame
	return {"p": B.bp(F, p), "x": B.bd(F, x), "z": B.bd(F, z), "curl": curl}

static func elbow(p: Dictionary, k: String) -> Vector3:
	return B.ik(R.frames(p)["shoulder_" + k], R.grip(R.full(p), p.get(k + "h", "rifle"), k).p, B.UA, B.FA, p["pole" + k])[0]

## Rifle on its sling: w 0 = in front of the eye, 1 = flat across the back, muzzle down to the left. It swings round the right side.
static func stow(p: Dictionary, w: float) -> void:
	R.sight(p, Vector3(1, 0, 0))
	if w <= 0.0:
		return
	var F: Dictionary = R.frames(p).chest
	var C := bas(F)
	var o := B.bp(F, Vector3.ZERO)
	var up := (p.ru as Vector3)
	up = (up - (p.rd as Vector3) * up.dot(p.rd)).normalized()
	var x0: Vector3 = C.inverse() * (p.rd as Vector3)
	var z0: Vector3 = C.inverse() * up
	var b := qt([[0.0, x0, z0], [0.45, Vector3(0.10, 0.22, -1.0), Vector3(0.45, -0.9, 0)], [0.72, Vector3(-0.06, -0.06, -1.0), Vector3(-0.20, -1.0, 0)], [1.0, Vector3(0.0, -0.50, -0.86), Vector3(0.0, -0.86, 0.50)]], w)
	var q: Vector3 = trk([[0.0, C.inverse() * ((p.rp as Vector3) - o)], [0.45, Vector3(0.10, 0.375, 0.36)], [0.72, Vector3(-0.200, 0.345, 0.44)], [1.0, Vector3(-0.186, 0.200, 0.460)]], w)
	p["rp"] = o + C * q
	p["rd"] = C * b.x
	p["ru"] = C * b.z

## The sling strap, for props().
static func sling(S: Array, T: Dictionary, p: Dictionary, w: float) -> void:
	if w <= 0.02:
		return
	var f := R.frames(p, T)
	var q: Array = [B.bp(f.rifle, Vector3(0.05, 0.0, 0.036))]
	for c in [Vector3(-0.02, 0.092, 0.430), Vector3(0.120, 0.030, 0.345), Vector3(0.138, -0.075, 0.150), Vector3(0.030, -0.158, 0.080), Vector3(-0.115, -0.090, 0.060)]:
		q.append(B.bp(f.chest, c))
	q.append(B.bp(f.rifle, Vector3(0.62, 0.0, 0.045)))
	B.cable(R.M.part(S, 6), T, q, 0.0075)

## His slung weapon, fixed to his chest: from where he held it (w 0) to hanging down his front (w 1).
static func vgun(v: Dictionary, held: Transform3D, w: float, sw := 0.0) -> void:
	var F: Dictionary = V.frames(v).chest
	var h := Transform3D(Basis(Vector3(0.08 + sw, -0.42, -0.90).normalized(), Vector3.ZERO, Vector3.ZERO), Vector3(0.190, 0.130, 0.250))
	var x: Vector3 = R._dir(held.basis.x, h.basis.x, w)
	var z: Vector3 = R._dir(held.basis.z, Vector3(0.95, 0.10, 0.05), w)
	var X: Transform3D = (v.get("root", Transform3D.IDENTITY) as Transform3D).affine_inverse()
	var a: Vector3 = B.bp(F, held.origin.lerp(h.origin, w))
	var d: Vector3 = B.bd(F, x)
	d.z = lerpf(d.z, minf(d.z, 0.06), R.ss(0.45, 0.25, a.z))       # on the ground it lies flat
	x = V.fb(F).inverse() * lift(a, d, 0.84, 0.035)
	v.rp = X * a
	v.rd = X.basis * (B.bd(F, x) as Vector3)
	v.ru = X.basis * (B.bd(F, z) as Vector3)

## Direction d turned up just enough that the far end of a stick of length n stays lo above the ground.
static func lift(a: Vector3, d: Vector3, n: float, lo: float) -> Vector3:
	d = d.normalized()
	var s := maxf(d.z, (lo - a.z) / n)
	if s <= d.z:
		return d
	var f := Vector3(d.x, d.y, 0)
	return f.normalized() * sqrt(maxf(0.0, 1.0 - s * s)) + Vector3(0, 0, s)

## Right hand on the grip when the rifle hangs at the right side (half way to the back).
static func flank(p: Dictionary) -> Dictionary:
	var q := R.full(p)
	stow(q, 0.45)
	return R.grip(q, "rifle", "r")

static func gun_local(v: Dictionary) -> Transform3D:     # his rifle in his chest frame
	var F := V.frames(v)
	var C := Transform3D(V.fb(F.chest), B.bp(F.chest, Vector3.ZERO))
	return C.affine_inverse() * V.gun_x(v)

## Smooth path of a hand or item through [[time, {"p","x","z","curl"?}, "x"?], ...].
static func path(ks: Array, t: float) -> Dictionary:
	if t <= float(ks[0][0]):
		return ks[0][1]
	if t >= float(ks[-1][0]):
		return ks[-1][1]
	var a: Array = []
	var b: Array = []
	var c: Array = []
	var h: Array = []
	for k: Array in ks:
		var e: Array = ["x"] if k.size() > 2 else []
		a.append([k[0], k[1].p] + e)
		b.append([k[0], k[1].x, k[1].z] + e)
		c.append([k[0], float(k[1].get("curl", 0.9))])
		h.append([k[0], float(k[1].get("hot", 0.0))])
	var q := qt(b, t)
	return {"p": trk(a, t), "x": q.x, "z": q.z, "curl": trk(c, t), "hot": trk(h, t)}

## A free hand never leaves the reach of its arm (the item it holds goes with it).
static var cut := {"l": 0.0, "r": 0.0}        # how far a free hand had to be pulled back into reach
static func tie(p: Dictionary, k: String, mx := 0.600) -> void:
	var f := R.frames(p)
	var h: Dictionary = R.grip(R.full(p), p[k + "h"], k)
	var v: Vector3 = f["shoulder_" + k] - h.p
	if v.length() <= mx:
		return
	v = v.normalized() * (v.length() - mx)
	cut[k] = v.length()
	if p[k + "h"] is String and p.has(p[k + "h"]):
		p[p[k + "h"]] = p[p[k + "h"]].duplicate()
		p[p[k + "h"]].p += v
	elif p[k + "h"] is Dictionary:
		p[k + "h"] = p[k + "h"].duplicate()
		p[k + "h"].p += v
