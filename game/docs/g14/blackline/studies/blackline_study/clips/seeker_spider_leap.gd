extends RefCounted
## The seeker goes hunting alone: it rolls up to a wall, tips over onto six legs, climbs, freezes under the top while the rival sentry looks round, goes over,
## crouches and leaps on its back. Clamps, blinks, goes off. Blackline sinks behind the wall, watches it work, turns its face away from the blast, comes up aiming.
## Robot starts and ends EXACTLY in R.combat(), same spot. Scene space: x = through the wall, y = right; SC turns it for the camera.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const G = preload("../gear.gd")
const K = preload("../terrain_kit.gd")
const V = preload("../victims.gd")
const M = G.M
const LEN := 6.4
const Z := Vector3(0, 0, 1)
const TURN := -1.33
const SPOT := Vector3(-0.92, -1.42, 0)     # Blackline
const FOE := Vector3(1.12, 0.22, 0)        # the sentry
const H := 1.00                            # low part of the wall
const HI := 1.28                           # high part
const W := 0.24
const YS := 0.24                           # line it climbs on
const X0 := -0.36                          # where it stands up
const T_TIP := 0.86
const T_UP := 1.22
const T_GO := 1.36
const T_TOP := 3.02
const T_LEAP := 3.26
const T_HIT := 3.52
const T_BOOM := 4.42
const FULL := ["emp", "breach", ""]        # the right dock is empty: that one is out hunting

static func SC() -> Transform3D: return Transform3D(Basis(Z, TURN), Vector3(0.50, -0.05, 0))

static func info() -> Dictionary: return {"title": "Seeker: over the wall", "len": LEN, "loop": false, "cw": 67, "ch": 46, "px": 0.40, "py": 0.72}

# ---------------------------------------------------------------- the seeker on its edge
static func edge(t: float) -> Vector3:   # comes in from behind on a bend, brakes in front of the wall
	var u := K.c1([[-0.2, -0.40], [0.0, 0.0], [0.30, 0.52], [0.62, 0.93], [T_TIP, 1.0], [9.0, 1.0]], t)
	return Vector3(X0 - 1.75 * (1.0 - u), YS + 0.62 * pow(1.0 - u, 2.0), 0)

static func odo(t: float) -> float:
	var s := 0.0
	var n := 40
	for i in n:
		s += edge(t * i / n).distance_to(edge(t * (i + 1) / n))
	return s / G.TYRE

static func ringa(t: float) -> float:
	var e := odo(T_TIP)
	return odo(t) + (G.six(e) - e)

# ---------------------------------------------------------------- the wall as a line to walk along: floor, corner, face, edge, top
static func ride_at(s: float) -> Dictionary:
	const RI := 0.11
	const RO := 0.07
	const L1 := -X0 - 0.05 - RI
	const L2 := RI * PI / 2
	const L3 := H - 0.02 - 0.05 - RI
	const L4 := RO * PI / 2
	var p: Vector3
	var a: float
	if s < L1:
		p = Vector3(X0 + s, 0, 0.05)
		a = 0.0
	elif s < L1 + L2:
		a = (s - L1) / RI
		p = Vector3(-0.05 - RI + sin(a) * RI, 0, 0.05 + RI - cos(a) * RI)
	elif s < L1 + L2 + L3:
		a = PI / 2
		p = Vector3(-0.05, 0, 0.05 + RI + s - L1 - L2)
	elif s < L1 + L2 + L3 + L4:
		a = PI / 2 - (s - L1 - L2 - L3) / RO
		p = Vector3(0.02 - RO * sin(a), 0, H - 0.02 + RO * cos(a))
	else:
		a = 0.0
		p = Vector3(0.02 + s - L1 - L2 - L3 - L4, 0, H + 0.05)
	return {"p": p + Vector3(0, YS, 0), "x": Vector3(cos(a), 0, sin(a)), "z": Vector3(-sin(a), 0, cos(a))}

const S_END := 1.37      # middle of the wall top
static func prog(t: float) -> float:   # quick, a dead stop under the edge, eye over it, then up
	return K.c1([[T_GO, 0.0], [T_GO + 0.18, 0.12], [T_GO + 0.36, 0.30], [2.18, 0.955], [2.32, 1.03], [2.62, 1.03], [2.72, 1.075], [T_TOP, S_END], [9.0, S_END]], t)

static func ride(t: float) -> Dictionary:
	var it := ride_at(prog(t))
	var mv := clampf((prog(t + 0.02) - prog(t - 0.02)) / 0.04, 0.0, 1.0)
	var x: Vector3 = it.x
	var z: Vector3 = it.z
	it.x = x.rotated(z, 0.16 * sin(t * 9.0) * mv)
	it.p = (it.p as Vector3) + z * 0.003 * sin(t * 110.0) * mv + Vector3(0, 0.018 * sin(t * 9.0 - 1.0) * mv, 0)
	return it

static func face(p: Vector3) -> Vector3:   # nearest point of floor, wall face or wall top
	var a := Vector3(minf(p.x, -0.004), p.y, 0)
	var b := Vector3(0, p.y, clampf(p.z, 0.004, H))
	var c := Vector3(clampf(p.x, 0.0, W), p.y, H)
	if p.distance_to(a) < p.distance_to(b):
		return a if p.distance_to(a) < p.distance_to(c) else c
	return b if p.distance_to(b) < p.distance_to(c) else c

static func coil(t: float) -> Dictionary:
	var u := R.ss(T_TOP + 0.02, T_LEAP - 0.04, t)
	var it := ride_at(S_END)
	var q := 0.004 * sin(t * 95.0) * u           # trembles with load
	it.p = (it.p as Vector3) + Vector3(-0.020 * u, q * 0.5, -0.022 * u)
	var a := 0.30 * u
	it.x = Vector3(cos(a), 0.10 * u, sin(a)).normalized()
	it.z = Vector3(-sin(a), 0, cos(a))
	return it

## Clamped between the sentry's shoulder blades: solved in its chest, so it rides along with every move.
static func on_back(t: float) -> Array:
	var f: Dictionary = V.frames(foe(t))
	var c: Dictionary = f.chest
	var u := (t - T_HIT) / 0.09
	var l := G.latch(Vector3(-0.158, -0.015, 0.170), Vector3(-1, 0, 0), Vector3(0, 0.12, 1), u, G.post(Vector3(0.05, 0, 0), Z, 0.208))
	var it: Dictionary = l[0]
	return [{"p": B.bp(c, it.p), "x": B.bd(c, it.x), "z": B.bd(c, it.z)}, (l[1] as Array).map(func(q): return B.bp(c, q))]

static func seek(t: float) -> Array:
	if t < T_TIP:
		var v := (edge(t + 0.01) - edge(t - 0.01)).normalized()
		if v.length() < 0.5:
			v = Vector3(1, 0, 0)
		var lean := -0.16 * R.ss(0.0, 0.15, t) * (1.0 - R.ss(0.35, 0.65, t)) + 0.05 * sin(t * 17.0)
		return [G.roll_item(edge(t), v, 1.0, lean), {"spin": ringa(t), "drive": 1.0, "eye": 0.0}]
	if t < T_GO:
		var u := clampf((t - T_TIP) / (T_UP - T_TIP), 0.0, 1.0)
		var fall := pow(clampf(u / 0.62, 0.0, 1.0), 1.8) * PI / 2
		var st := ride_at(0.0)
		var h := lerpf(G.TYRE, 0.050, smoothstep(0.0, 0.62, u)) + 0.022 * sin(PI * clampf(u / 0.62, 0.0, 1.0)) - 0.016 * sin(PI * clampf((u - 0.55) / 0.45, 0.0, 1.0))
		var lean := 0.05 * sin(T_TIP * 17.0) * (1.0 - smoothstep(0.0, 0.4, u))
		var it := {"p": Vector3(X0, YS, h), "x": Vector3(1, 0, 0), "z": Vector3(0, cos(fall), sin(fall)).rotated(Vector3(1, 0, 0), lean)}
		return [it, {"spin": G.six(ringa(T_TIP)) if u < 0.02 else 0.0, "open": smoothstep(0.04, 0.80, u), "feet": G.stance(st), "eye": smoothstep(0.55, 1.0, u), "drive": 1.0, "look": 0.35 * sin(PI * R.ss(1.16, T_GO, t))}]
	if t < T_TOP:
		var still := R.ss(2.30, 2.38, t) * (1.0 - R.ss(2.62, 2.70, t))
		return [ride(t), {"open": 1.0, "feet": G.skitter(ride, t, 0.078, 0.050, face), "look": still * 0.5 * sin((t - 2.32) * 11.0)}]
	var ground := G.stance(ride_at(S_END), 0.050, 0.122, face)
	if t < T_LEAP:
		return [coil(t), {"open": 1.0, "feet": ground}]
	if t < T_HIT:
		var hit := on_back(T_HIT)
		var l := G.leap(coil(T_LEAP), hit[0], (t - T_LEAP) / (T_HIT - T_LEAP), 0.13, ground, hit[1])
		return [l[0], {"open": 1.0, "feet": l[1]}]
	var k := on_back(t)
	return [k[0], {"open": 1.0, "feet": k[1], "lit": G.beep(t - T_HIT - 0.10, T_BOOM - T_HIT - 0.10)}]

# ---------------------------------------------------------------- the rival sentry
# t, pel dx, dy, dz, pyaw, ppitch, cyaw, cpitch, croll, hyaw, hpitch
const FB := [
	[0.0, 0, 0, 0, 0, 0, 0.02, 0, 0, 0.12, 0],
	[1.10, 0.006, 0.010, 0, 0.02, 0, 0.05, 0, 0.01, 0.34, 0.02],
	[2.02, 0.004, 0.004, 0, 0, 0, 0.02, 0, 0, 0.10, 0],
	[2.30, 0.000, -0.012, 0, -0.05, 0, -0.16, 0, -0.01, -0.72, -0.04],
	[2.62, 0.000, -0.012, 0, -0.05, 0, -0.17, 0, -0.01, -0.78, -0.05],
	[2.95, 0.004, 0.006, 0, 0, 0, 0.02, 0, 0, 0.05, 0.0],
	[T_HIT, 0.004, 0.006, 0, 0, 0, 0.02, 0, 0, 0.08, 0.0],
	[T_HIT + 0.08, 0.055, 0.008, -0.020, 0.0, -0.14, 0.0, -0.34, 0.0, 0.06, 0.30],
	[T_HIT + 0.22, 0.160, 0.010, -0.075, 0.10, -0.16, 0.10, -0.30, 0.05, 0.10, 0.05],
	[T_HIT + 0.40, 0.250, 0.020, -0.050, 0.10, 0.02, -0.15, 0.06, 0.0, -0.45, -0.02],
	[T_HIT + 0.58, 0.262, 0.025, -0.030, -0.10, 0.05, -0.42, 0.12, -0.08, -0.80, -0.05],
	[T_HIT + 0.76, 0.300, 0.030, -0.040, 0.05, 0.02, -0.10, 0.06, 0.06, -0.55, 0.0],
	[T_BOOM, 0.330, 0.020, -0.035, -0.06, 0.03, -0.38, 0.10, -0.06, -0.85, -0.04]]

static func alive(t: float) -> Dictionary:
	var p := V.stand()
	var a := K.ch(FB, t)
	p.pel = (p.pel as Vector3) + Vector3(a[0], a[1], float(a[2]) + 0.002 * sin(t * 2.6))
	p.pyaw += a[3]
	p.ppitch += a[4]
	p.cyaw += a[5]
	p.cpitch += a[6]
	p.croll += a[7]
	p.hyaw += a[8]
	p.hpitch += a[9]
	var fl := Vector3(0.05, -0.12, 0)
	var fr := Vector3(-0.05, 0.12, 0)
	K.feet(p, "l", [{"d": -1.0, "u": T_HIT + 0.36, "s": fl, "y": -0.15, "p": [[T_HIT + 0.20, 0.0], [T_HIT + 0.36, -0.35]], "h": 0.07}, {"d": T_HIT + 0.56, "u": 99.0, "s": fl + Vector3(0.22, -0.05, 0), "y": -0.25, "p": [[T_HIT + 0.56, 0.12], [T_HIT + 0.62, 0.0]]}], t)
	K.feet(p, "r", [{"d": -1.0, "u": T_HIT + 0.09, "s": fr, "y": 0.22, "p": [[T_HIT + 0.02, 0.0], [T_HIT + 0.09, -0.20]], "h": 0.08}, {"d": T_HIT + 0.27, "u": 99.0, "s": fr + Vector3(0.48, 0.03, 0), "y": 0.12, "p": [[T_HIT + 0.27, 0.14], [T_HIT + 0.34, 0.0]]}], t)
	# carbine: hangs across the chest; after the hit the left hand lets go and claws at its own back
	var c: Dictionary = V.frames(p).chest
	var s := V.stand()
	var c0: Dictionary = V.frames(s).chest
	var q := V.fb(c0).inverse()
	p.rp = B.bp(c, q * ((s.rp as Vector3) - (c0.pos as Vector3)))
	p.rd = B.bd(c, q * (s.rd as Vector3))
	p.ru = B.bd(c, q * (s.ru as Vector3))
	var g := R.ss(T_HIT + 0.14, T_HIT + 0.46, t)
	if g > 0.0:
		var claw := 0.030 * sin((t - T_HIT) * 21.0)
		var to := {"p": B.bp(c, Vector3(-0.115, -0.150 + claw * 0.6, 0.440 + claw)), "x": B.bd(c, Vector3(-0.35, 0.55, -0.75)), "z": B.bd(c, Vector3(-0.75, -0.55, 0.20)), "curl": 0.45 + claw * 6.0}
		var m := R.mix_item(V.grip(p, "rifle", "l"), to, g)
		m.p = (m.p as Vector3) + B.bd(c, Vector3(0.12, -0.22, 0.10)) * sin(PI * g)
		p["lh"] = m
		p.polel = (p.polel as Vector3).lerp(B.bd(c, Vector3(0.25, -0.65, 0.75)), g)
	p["root"] = V.place(0.0, FOE)
	return p

static var fall: Array = []
static var gun: Array = []
static func foe(t: float) -> Dictionary:
	V.kind = "robot"
	if t <= T_BOOM:
		return alive(t)
	if fall.is_empty():
		var a := alive(T_BOOM)
		fall = V.ragdoll(a, {"all": Vector3(1.1, 0.0, 0.2), "chest": Vector3(2.6, 0.05, 0.2), "sh_l": Vector3(2.2, 0.0, 0.2), "sh_r": Vector3(2.9, 0.0, 0.2), "neck": Vector3(2.7, 0, 0.1), "crown": Vector3(1.6, 0, 0.0), "face": Vector3(1.6, 0, 0.0), "spine": Vector3(1.0, 0, 0.1), "an_l": Vector3(-0.9, 0, 0), "an_r": Vector3(-0.6, 0, 0), "wr_l": Vector3(0.8, -1.4, 1.2), "el_l": Vector3(0.6, -0.8, 0.6)}, LEN - T_BOOM + 0.1, {"tone": 0.42, "fade": 0.45, "grip": 0.8})
		gun = V.toss(V.gun_x(a), Vector3(1.7, 0.75, 0.9), Vector3(1.0, 2.5, -1.5), LEN - T_BOOM + 0.1)
	var d := t - T_BOOM
	var p := V.at(fall, d)
	V.put_gun(p, V.at_x(gun, d))
	p["wet"] = [["chest", Vector3(-0.186, -0.015, 0.170), Vector3(-1, 0, 0), 0.095]]
	p["die"] = 0.55 if fposmod(d, 0.13) < 0.05 and d < 0.6 else R.ss(0.0, 0.75, d)
	return p

# ---------------------------------------------------------------- Blackline
# t, pel dx, dy, dz, pyaw, ppitch, cyaw, cpitch, croll, hyaw, hpitch (added to R.combat())
const BODY := [
	[0.12, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
	[0.42, 0.010, 0, -0.200, 0.02, -0.06, 0.0, -0.14, 0.0, 0.10, 0.02],
	[0.70, 0.020, 0, -0.455, 0.06, -0.12, 0.10, -0.28, 0.0, 0.55, -0.02],
	[0.84, 0.020, 0, -0.470, 0.06, -0.12, 0.12, -0.31, 0.0, 0.85, -0.12],
	[1.50, 0.020, 0, -0.462, 0.06, -0.12, 0.13, -0.30, 0.0, 0.98, -0.10],
	[2.35, 0.022, 0, -0.464, 0.06, -0.12, 0.13, -0.31, 0.0, 1.02, 0.10],
	[2.60, 0.020, 0, -0.475, 0.06, -0.12, 0.12, -0.35, 0.0, 1.02, 0.08],
	[3.20, 0.020, 0, -0.465, 0.06, -0.12, 0.13, -0.31, 0.0, 1.08, 0.12],
	[3.70, 0.020, 0, -0.470, 0.06, -0.12, 0.12, -0.32, 0.0, 1.02, 0.10],
	[4.02, 0.030, 0, -0.490, 0.02, -0.14, -0.10, -0.40, 0.0, -0.10, -0.25],
	[4.30, 0.045, 0, -0.485, -0.02, -0.16, -0.18, -0.37, 0.0, -0.55, -0.35],
	[T_BOOM + 0.01, 0.045, 0, -0.485, -0.02, -0.16, -0.18, -0.37, 0.0, -0.55, -0.35],
	[T_BOOM + 0.08, 0.022, 0, -0.495, -0.03, -0.17, -0.20, -0.42, 0.02, -0.55, -0.42],
	[T_BOOM + 0.28, 0.035, 0, -0.485, 0.0, -0.15, -0.10, -0.40, 0.0, -0.20, -0.20],
	[4.98, 0.040, 0, -0.200, 0.14, -0.05, 0.26, -0.10, 0.0, 0.32, 0.0],
	[5.24, 0.004, 0, 0.004, 0.16, 0.0, 0.40, 0.0, 0.0, 0.40, 0.0],
	[5.62, 0.0, 0, 0.0, 0.15, 0.0, 0.40, 0.0, 0.0, 0.40, 0.0],
	[6.10, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
	[LEN, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]]

static func pose(t: float) -> Dictionary:
	var p := R.full(R.combat())
	var a := K.ch(BODY, t)
	var ay := float(a[4 + 1]) if t > 4.8 else 0.0     # comes up already turned at the fallen machine
	var br := sin(t * 2.7) * R.ss(0.6, 1.0, t) * (1.0 - R.ss(5.6, 6.0, t))
	p.pel = (p.pel as Vector3) + Vector3(a[0], a[1], float(a[2]) + 0.003 * br)
	p.pyaw += a[3]
	p.ppitch += a[4]
	p.cyaw += a[5]
	p.cpitch += float(a[6]) + 0.004 * br
	p.croll += a[7]
	p.hyaw += a[8]
	p.hpitch += a[9]
	var w := 1.0 - R.ss(0.10, 0.55, t) * (1.0 - R.ss(4.74, 5.14, t))
	p.hoff = Vector3(0.02, 0, 0).lerp((p.hoff as Vector3).rotated(Z, ay), w)
	p.hroll = lerpf(0.0, p.hroll, w)
	var kn := R.ss(0.20, 0.62, t) * (1.0 - R.ss(4.72, 5.16, t))
	K.feet(p, "l", [{"d": -1.0, "u": 99.0, "s": Vector3(0.27, -0.12, 0), "y": -0.04}], t)
	K.feet(p, "r", [{"d": -1.0, "u": 99.0, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "p": [[0.16, 0.0], [0.62, -0.95], [4.72, -0.95], [5.18, 0.0]], "yk": [[0.16, 0.55], [0.62, 0.10], [4.72, 0.10], [5.18, 0.55]]}], t)
	if kn > 0.0:
		p["kr"] = K.kdef({"fryaw": p.fryaw, "pB": K.trn(p.pyaw, p.ppitch, 0.0)}, "r").lerp(Vector3(1.0, 0.16, -0.15), kn)
		K.kfloor(p, "r", 0.075)
	K.gun(p, w, R.fwd(ay, 0.0), 0.0, Vector3(0.215, 0.230, 0.200), Vector3(0.22, -0.80, 0.62), Vector3(0.55, -0.15, 0.80))
	p.polel = Vector3(-0.1, -0.7, -0.9).lerp((p.polel as Vector3).rotated(Z, ay), w)
	p.poler = Vector3(-0.8, 0.6, -0.5).lerp((p.poler as Vector3).rotated(Z, ay), w)
	reach(p)
	p["root"] = SC() * Transform3D(Basis.IDENTITY, SPOT)
	return p

static func reach(p: Dictionary) -> void:
	var v: Vector3 = (R.grip(p, "rifle", "l").p as Vector3) - (R.frames(p).shoulder_l as Vector3)
	var n := v.length()
	if n > 0.54:
		p.rp = (p.rp as Vector3) - v / n * (n - 0.54 - 0.055 * (1.0 - exp(-(n - 0.54) / 0.055)))

# ---------------------------------------------------------------- effects
static func h01(i: float) -> float: return fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)

## A 12 cm charge: two frames of flash, fragments, a pressure ring over the ground, thin smoke. n = the way it is shaped to blow.
static func blast(S: Array, T: Dictionary, c: Vector3, n: Vector3, d: float, k := 1.0) -> void:
	if d < 0.0:
		return
	var pt := M.part(S, 8)
	if d < 0.055:
		var g := d / 0.055
		R.puff(pt, c, k * (0.34 + 0.20 * g), Color(1.0, 0.55, 0.22, 0.34 * (1.0 - 0.6 * g)))
		R.puff(pt, c, k * (0.23 + 0.10 * g), Color(1.0, 0.80, 0.50, 0.55 * (1.0 - 0.6 * g)))
		R.puff(pt, c, k * 0.13, Color(1.0, 0.97, 0.90, 0.95 * (1.0 - 0.5 * g)))
	if d < 0.20:
		for i in 16:
			var v := (Vector3(h01(i) - 0.5, h01(i + 40.0) - 0.5, h01(i + 80.0) - 0.35).normalized() + n * 0.45) * (9.0 + 9.0 * h01(i + 9.0))
			if d < 0.07 + 0.13 * h01(i + 3.0):
				var q := c + v * d
				if q.z > 0.01:
					M.dline(pt, T, c + v * maxf(0.0, d - 0.018), q, Color8(255, 214, 150) if d < 0.06 else Color8(226, 120, 60))
	if d < 0.65:     # dust lifted off the ground by the pressure
		var g := d / 0.65
		var r := k * 1.25 * (1.0 - exp(-d * 7.0))
		for i in 18:
			var a := TAU * i / 18.0 + 0.3 * h01(i)
			R.puff(pt, Vector3(c.x, c.y, 0.04 + 0.12 * g) + Vector3(cos(a), sin(a), 0) * r * (0.85 + 0.25 * h01(i + 5.0)), k * (0.07 + 0.17 * sqrt(g)), Color(0.64, 0.61, 0.53, 0.15 * (1.0 - g)))
	if d > 0.02 and d < 1.9:
		var g := d / 1.9
		for i in 13:
			var a := i * 2.399
			var o := Vector3(cos(a), sin(a), 0) * (0.35 + 0.65 * h01(i + 20.0)) * k * 0.42 * (1.0 - exp(-d * 6.0))
			var up := (0.10 + 0.34 * h01(i + 31.0)) * k * (1.0 - exp(-d * 5.0)) + 0.32 * d * (0.5 + h01(i + 2.0))
			var sh := lerpf(0.26, 0.52, clampf(d * 2.2, 0.0, 1.0))
			R.puff(pt, c + o + n * 0.25 * k * (1.0 - exp(-d * 6.0)) + Vector3(0.10 * d, 0.05 * d, up - 0.10), k * (0.09 + 0.22 * sqrt(g)), Color(sh, sh, sh * 0.98, 0.30 * pow(1.0 - g, 1.5) * minf(1.0, d * 22.0)))

static func bits(S: Array, T: Dictionary, c: Vector3, d: float) -> void:   # what is left of the seeker
	if d < 0.0:
		return
	var pt := M.part(S, 6)
	for i in 7:
		var a := i * 2.4 + 0.5
		var q := R.bounce(c, Vector3(cos(a) * 1.5 - 0.9, sin(a) * 1.6, 1.0 + 1.8 * h01(i + 1.0)), d, 0.008, 0.40, 0.28, i * 1.3, 21.0)
		M.cyl(pt, T, q[0], q[1], 0.0075, 0.016 + 0.010 * h01(i), 5, B.GN if i % 2 == 0 else B.FR, {"edge": false})

static func shadow(S: Array, p: Vector3, n: Vector3, r: float, a := 0.30) -> void:   # contact shadow on any surface
	var pt := M.part(S, 0)
	for i in 12:
		B.disc(pt, R._T(), p + n * (0.0015 + 0.0001 * i), n, r * (1.0 - 0.07 * i), Color(0.03, 0.04, 0.03, a / 8.0), 22)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var p := pose(t)
	G.mount(S, T, p, FULL)
	var n0 := S.size()
	if t < T_BOOM:
		var q := seek(t)
		G.seeker(S, T, q[0], q[1])
		var c: Vector3 = q[0].p
		if t < T_LEAP:
			var f := face(c) if t > T_GO else Vector3(c.x, c.y, 0)
			shadow(S, f, (c - f).normalized() if t > T_GO else Z, 0.075 if t < T_TIP else 0.105, 0.34)
		if t < T_HIT:
			G.halo(M.part(S, 6), G.X(q[0]), Vector3.ZERO, 0.12, G.RED, 0.10)
		else:
			G.halo(M.part(S, 6), G.X(q[0]), Vector3(0, 0, 0.02), 0.13, G.RED, 0.24 * float(q[1].lit))
	var c0: Vector3 = on_back(T_BOOM)[0].p
	var d := t - T_BOOM
	blast(S, T, c0 + Vector3(-0.03, 0, 0), Vector3(-0.7, 0, 0.35), d)
	bits(S, T, c0, d)
	V.kind = "robot"
	V.hurt(S, T, c0 + Vector3(0.05, 0, 0), Vector3(-0.6, 0.1, 0.5), d - 0.03, 1.4, 3)
	if d > 0.0:
		var b := V.pt(foe(t), "chest", V.BACK)
		R.smoke(S, b, t, 0.05, 7.0, Color(0.34, 0.34, 0.35, 0.16), 0.40, T_BOOM + 0.25)
		R.sparks(S, T, b, d - 0.62, 7, 1.5, Vector3(-0.3, 0.3, 1.0), 0.35, 7)
		R.sparks(S, T, b, d - 1.15, 5, 1.2, Vector3(0.2, 0.4, 1.0), 0.30, 12)
		V.thud(S, (V.at(fall, 0.8).pel as Vector3) * Vector3(1, 1, 0) + Vector3(0.25, 0, 0), d - 0.62, 0.32, 0.8)
	K.dust(S, edge(0.72) + Vector3(0.05, 0, 0), t - 0.66, 0.06, Vector3(0.12, 0, 0.01), 0.45, 0.12)
	K.dust(S, Vector3(0.0, YS, H), t - T_LEAP - 0.02, 0.05, Vector3(-0.10, 0, 0.0), 0.4, 0.12)
	R._move(S, n0, S.size(), SC())

static func props(S: Array, T: Dictionary, t: float) -> void:
	var n := S.size()
	# wall in courses of block: high where the robot kneels, broken down to a metre where the seeker climbs
	var cw := 0.42
	for r in 5:
		var z0 := r * 0.25
		var top := HI if r == 4 else z0 + 0.25
		var y := -2.30 - (0.21 if r % 2 == 1 else 0.0)
		while y < 1.12:
			var a := maxf(y, -2.30)
			var b := minf(y + cw, 1.12)
			if r == 4:
				b = minf(b, -0.72)
			if b - a > 0.04:
				R.block(S, T, Vector3(W * 0.5, (a + b) * 0.5, (z0 + top) * 0.5), Vector3(W * 0.5, (b - a) * 0.5 - 0.002, (top - z0) * 0.5 - 0.002), R.CONCRETE, 0.008)
			y += cw
	V.kind = "robot"
	V.build(S, T, foe(t))
	R._move(S, n, S.size(), SC())

## Point a close camera follows (world metres, as in effects()): the seeker, then the spot where it went off.
static func focus(t: float) -> Vector3:
	var o := Vector3.ZERO
	var s := 0.0
	for i in range(-6, 7):
		var w := exp(-i * i / 13.0)
		o += look_at_(clampf(t + i * 0.028, 0.0, LEN)) * w
		s += w
	return o / s

static func look_at_(t: float) -> Vector3:
	return SC() * ((seek(minf(t, T_BOOM - 0.001))[0] as Dictionary).p as Vector3)
