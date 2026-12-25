extends RefCounted
## One round through the head: it snaps back, the whole machine locks for a heartbeat, then every joint lets go at once and it drops where it stood. From R.combat().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const H = preload("power_up.gd")      # trk
const C = preload("collapse.gd")      # rigid body on the ground, knee_up
const LEN := 2.3
const HIT := 0.14
const CUT := 0.46           # the strings go
const OPEN := 0.55          # the right hand opens
const Z := Vector3(0, 0, 1)
static var path: Array = []

static func info() -> Dictionary:
	return {"title": "Headshot", "len": LEN, "loop": false, "cw": 58, "ch": 34, "px": 0.46, "py": 0.74}

## yaw, pitch, roll -> Basis(forward, right, up); pitch may pass straight down
static func bq(v: Vector3) -> Basis:
	return Basis(Z, v.x) * Basis(Vector3(0, 1, 0), -v.y) * Basis(Vector3(1, 0, 0), v.z)

static func fall(t: float) -> float:      # metres fallen since the cut, with a hair of drag from the dead servos
	var d := maxf(0.0, t - CUT)
	return 4.4 * d * d

static func body(t: float) -> Dictionary:
	var c := R.full(R.combat())
	var p := {"cl": "flat", "cr": "flat"}
	var lock := (1.0 - R.ss(CUT, CUT + 0.05, t)) * R.ss(HIT, HIT + 0.03, t)
	var shiver := sin(t * 190.0) * 0.004 * lock * (1.0 - 0.6 * R.ss(HIT, CUT, t))
	var pz := maxf(0.300, 0.957 - fall(t))
	var hitz := CUT + sqrt((0.957 - 0.300) / 4.4)      # hips meet the heel
	var s := clampf((0.957 - pz) / 0.657, 0.0, 1.0)
	pz += 0.022 * sin(PI * clampf((t - hitz) / 0.15, 0.0, 1.0))
	var back: float = H.trk([[0.0, 0.0], [HIT, 0.0], [HIT + 0.07, 1.0], [CUT, 0.92]], t)
	p.pel = Vector3(-0.055 - 0.035 * back, 0.010 * back, 0.945 + 0.012 * back).lerp(Vector3(-0.235, 0.060, 0.0), s)
	p.pel.z = pz if t > CUT else 0.945 + 0.012 * back
	p.pel += Vector3(H.trk([[hitz, 0.0], [hitz + 0.30, 0.030], [1.6, 0.045]], t), 0, 0)
	p.pB = bq(H.trk([[0.0, Vector3(0.24, -0.16, 0)], [HIT, Vector3(0.24, -0.16, 0)], [HIT + 0.07, Vector3(0.28, -0.08, 0.0)], [CUT, Vector3(0.28, -0.08, 0.0)], [hitz, Vector3(0.10, -0.42, 0.10), "x"], [hitz + 0.24, Vector3(0.04, -0.92, 0.16)], [1.5, Vector3(0.04, -0.98, 0.17)]], t))
	# chest: driven back, locked, then folds forward over the knees a beat after the hips have stopped
	p.cB = bq(H.trk([[0.0, Vector3(0.36, -0.46, 0)], [HIT, Vector3(0.36, -0.46, 0)], [HIT + 0.08, Vector3(0.50, -0.14, 0.02)], [CUT, Vector3(0.50, -0.16, 0.03)], [CUT + 0.18, Vector3(0.42, -0.30, 0.08)], [hitz + 0.02, Vector3(0.28, -0.66, 0.12)],
		[hitz + 0.29, Vector3(0.10, -1.98, 0.10), "x"], [hitz + 0.36, Vector3(0.09, -1.90, 0.12)], [hitz + 0.45, Vector3(0.08, -1.97, 0.14), "x"], [1.75, Vector3(0.07, -2.00, 0.15)]], t))
	# head: gone back and to the side in two hundredths, hangs there, then only follows
	p.hB = bq(H.trk([[0.0, Vector3(0.02, -0.20, 0.16)], [HIT, Vector3(0.02, -0.20, 0.16)], [HIT + 0.035, Vector3(0.34, 0.62, -0.22)], [HIT + 0.075, Vector3(0.42, 0.86, -0.34)], [HIT + 0.13, Vector3(0.40, 0.76, -0.30)], [CUT + 0.04, Vector3(0.40, 0.76, -0.30)],
		[CUT + 0.22, Vector3(0.38, 0.45, -0.38)], [hitz + 0.05, Vector3(0.26, -1.05, 0.05)], [hitz + 0.16, Vector3(0.18, -1.35, 0.12)], [hitz + 0.33, Vector3(0.30, -1.62, 0.20), "x"], [hitz + 0.42, Vector3(0.36, -1.52, 0.30)], [1.60, Vector3(0.44, -1.60, 0.40)]], t))
	p.hB = Basis(Vector3(0, 1, 0), shiver * 6.0) * (p.hB as Basis)
	p.hoff = H.trk([[0.0, c.hoff], [HIT, c.hoff], [HIT + 0.06, Vector3(-0.045, 0.020, -0.010)], [CUT, Vector3(-0.040, 0.020, -0.012)], [hitz + 0.33, Vector3(0.010, 0, 0.0)]], t)
	p.pel += Vector3(0, shiver, 0)
	# right knee goes to the ground on its toes; the left leg folds and lies out to the side
	p.fr = H.trk([[0.0, c.fr], [CUT, c.fr], [hitz - 0.02, Vector3(-0.410, 0.155, 0.172), "x"]], t)
	p.frB = bq(H.trk([[0.0, Vector3(0.55, 0, 0)], [CUT, Vector3(0.55, 0, 0)], [hitz - 0.02, Vector3(0.32, -1.35, 0)]], t))
	p.fr.z = maxf(p.fr.z, 0.137 * -(p.frB as Basis).x.z)
	p.kr = H.trk([[0.0, Vector3(0.88, 0.42, 0)], [CUT, Vector3(0.88, 0.42, 0)], [hitz - 0.02, Vector3(1.0, 0.18, -0.75)]], t)
	var sl: float = H.trk([[CUT + 0.10, 0.0], [hitz, 0.75], [hitz + 0.25, 1.0]], t)
	p.fl = (c.fl as Vector3).lerp(Vector3(0.330, -0.250, 0.045), sl)
	p.flB = bq(Vector3(-0.04 - 0.35 * sl, 0.0, 0.85 * sl))
	p.kl = Vector3(1.0, 0.0, 0.0).lerp(Vector3(0.30, -1.0, 0.02), R.ss(CUT + 0.04, hitz + 0.12, t))
	p.kl = C.knee_up(p, "l", Vector3(0.3, -1, 0.4), 0.075)
	p.kr = C.knee_up(p, "r", Vector3(0.3, 1, 0), 0.050)
	if t > CUT:
		p.erase("cr")
	if t > CUT + 0.08:
		p.erase("cl")
	return p

static func gun(t: float) -> Array:      # still in the hands: thrown up a little by the jolt, muzzle climbing
	var p := R.full(body(t))
	var w: float = H.trk([[HIT, 0.0], [HIT + 0.09, 1.0]], t)
	var a := R.sight(R.full(R.combat()), Vector3(1, 0, 0))
	var F: Dictionary = R.frames(p).chest
	var F0: Dictionary = R.frames(R.combat()).chest
	var off: Vector3 = (a.rp as Vector3) - (B.bp(F0, Vector3.ZERO) as Vector3)
	var sag := maxf(0.0, t - CUT)
	var rd := R.fwd(0.16 * w, 0.30 * w - 2.2 * sag)
	return [(a.rp as Vector3).lerp((B.bp(F, Vector3.ZERO) as Vector3) + off + Vector3(-0.030, 0.045, -0.085), w), rd, (Z + Vector3(0, 0.20 * w, 0)).normalized()]

static func drop() -> Array:
	if path.is_empty():
		var a := C.gx(gun(OPEN - 0.02))
		var b := C.gx(gun(OPEN))
		var q := (b.basis * a.basis.transposed()).get_rotation_quaternion()
		path = C.sim(b, (b.origin - a.origin) / 0.02 + Vector3(0.75, -0.75, 0.25), q.get_axis() * q.get_angle() / 0.02 + Vector3(-2.2, 0.3, -1.4), C.gun_pts(), Vector3(0.45, 0.034, 0.10), LEN, 0.22, 0.45)
	return path

static func pose(t: float) -> Dictionary:
	if t <= HIT:
		return R.combat()
	var c := R.full(R.combat())
	var p := R.full(body(t))
	p.lgrip = float(c.lgrip) - 0.065 * R.ss(HIT, HIT + 0.07, t)      # the support hand is dragged back along the rifle
	if t < OPEN:
		var g := gun(t)
		p.rp = g[0]
		p.rd = g[1]
		p.ru = g[2]
	else:
		var X := C.at(drop(), t - OPEN)
		p.rp = X * -C.GC
		p.rd = X.basis.x
		p.ru = X.basis.z
	var f := R.frames(p)
	# arms: strings cut, they float for an instant while the shoulders fall away, then whip down and lie where they land
	var sr: Vector3 = f.shoulder_r
	var sl: Vector3 = f.shoulder_l
	var wr: Vector3 = sr + (H.trk([[OPEN, Vector3(0.30, 0.05, -0.36)], [OPEN + 0.12, Vector3(0.30, 0.18, -0.20)], [0.92, Vector3(0.24, 0.26, -0.20)], [1.10, Vector3(0.22, 0.26, -0.42)], [1.24, Vector3(0.20, 0.32, -0.40)], [1.5, Vector3(0.16, 0.33, -0.40)]], t) as Vector3)
	var wl: Vector3 = sl + (H.trk([[CUT + 0.03, Vector3(0.40, -0.05, -0.20)], [CUT + 0.17, Vector3(0.36, -0.20, -0.17)], [0.86, Vector3(0.22, -0.32, -0.30)], [1.08, Vector3(0.02, -0.44, -0.30)], [1.24, Vector3(-0.06, -0.46, -0.30)], [1.5, Vector3(-0.09, -0.46, -0.32)]], t) as Vector3)
	wr.z = maxf(wr.z, 0.060)
	wl.z = maxf(wl.z, 0.060)
	var fl := R.ss(1.0, 1.2, t)
	var hr := {"p": wr, "x": Vector3(0.7, 0.1, -0.6).lerp(Vector3(0.80, 0.45, -0.06), fl), "z": Vector3(0.3, 0.9, 0.3).lerp(Vector3(0.0, 0.1, 1), fl), "curl": 0.42}
	var hl := {"p": wl, "x": Vector3(0.7, -0.3, -0.5).lerp(Vector3(-0.85, -0.40, -0.06), fl), "z": Vector3(0.3, -0.9, 0.3).lerp(Vector3(0.0, 0.1, -1), fl), "curl": 0.42}
	p.rh = "rifle" if t < OPEN else (["rifle", hr, R.ss(OPEN, OPEN + 0.06, t)] if t < OPEN + 0.06 else hr)
	p.lh = "rifle" if t < CUT + 0.02 else (["rifle", hl, R.ss(CUT + 0.02, CUT + 0.12, t)] if t < CUT + 0.12 else hl)
	p.polel = (c.polel as Vector3).lerp(Vector3(-0.3, -0.8, 0.3), R.ss(CUT + 0.1, 1.05, t))
	p.poler = (c.poler as Vector3).lerp(Vector3(-0.2, 0.9, 0.4), R.ss(CUT, 0.95, t))
	# the eye is shot out at once; the rest of the lights burn on through the frozen moment
	p.lit = R.curve([[HIT, 1.0], [HIT + 0.02, 0.0], [HIT + 0.05, 0.0], [HIT + 0.07, 0.75, "l"], [CUT, 0.70], [CUT + 0.02, 0.0]], t)
	return p

static func on(t0: float, g: String, q: Vector3) -> Vector3:
	return B.bp(R.frames(pose(t0))[g], q)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var d := t - HIT
	if d < 0.0:
		return
	var e: Vector3 = on(HIT + 0.01, "head", Vector3(0.10, -0.02, 0.07))
	var x: Vector3 = on(HIT + 0.03, "head", Vector3(-0.13, 0.02, 0.14))
	if d < 0.03:
		R.streak(R.M.part(S, 8), T, e + Vector3(1.15, 0.06, 0.02), e)
	R.flash(S, e, d, 0.17, 0.07)
	R.sparks(S, T, e, d, 12, 2.6, Vector3(1.0, -0.2, 0.5), 0.35, 1)
	R.sparks(S, T, x, d - 0.01, 22, 4.2, Vector3(-1.0, 0.15, 0.45), 0.50, 2)
	var pt := R.M.part(S, 8)
	if d < 0.55:      # what was inside leaves through the back: smoke and splinters
		var g := d / 0.55
		for j in 6:
			R.puff(pt, x + Vector3(-0.62 * sqrt(g) * (0.35 + 0.13 * j), 0.05 * sin(j * 2.4), 0.05 * j * g + 0.10 * g), 0.035 + 0.085 * sqrt(g), Color(0.20, 0.20, 0.22, 0.26 * (1.0 - g)))
	var dark := R.flat(Color8(52, 55, 62))
	for i in 7:
		var h := fposmod(sin(i * 12.98) * 43758.5, 1.0)
		var b := R.bounce(x, Vector3(-1.6 - 1.9 * h, (h - 0.45) * 1.9, 0.9 + 1.5 * fposmod(h * 7.3, 1.0)), d, 0.010, 0.45, 0.30, h * 6.0, 20.0)
		R.M.cyl(pt, T, b[0], b[1], 0.009 + 0.008 * h, 0.018 + 0.016 * h, 4, dark, {"edge": false})
	var hw: Vector3 = on(t, "head", Vector3(-0.12, 0.02, 0.15))
	for q: Array in [[0.10, 5], [0.21, 6], [0.80, 7], [1.02, 9], [1.45, 5]]:
		R.sparks(S, T, on(HIT + float(q[0]), "head", Vector3(-0.12, 0.02, 0.15)), d - float(q[0]), q[1], 1.6, Vector3(-0.6, 0.2, 0.8), 0.30, q[1])
	R.smoke(S, hw, t, 0.045, 8.0, Color(0.26, 0.26, 0.28, 0.26), 0.55, HIT + 0.04)
	C.dust(S, Vector3(0.10, 0.18, 0.02), t - 0.84, 0.17)
	C.dust(S, Vector3(0.45, 0.0, 0.02), t - 1.13, 0.24, Vector3(0.10, 0, 0), 0.75)
