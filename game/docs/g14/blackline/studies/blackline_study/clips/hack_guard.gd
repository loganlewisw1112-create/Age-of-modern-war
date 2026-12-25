extends RefCounted
## Two robots, one job. The guard leads in, clears the ground behind the console and taps the hacker's shoulder with its back to it. The hacker locks the rifle on its back,
## takes a knee, a data spike slides out of its right wrist into the port, its left hand works the panel; its head never moves. The guard covers sector after sector round it, steps into the
## line of fire when a rifleman comes in, takes two rounds on the armour and drops him with three. Screen solid red: spike out, rifle up, both leave, each covering the other's back.
## Starts and ends on the walk, rifles up. World space (no ground()): squad engine of squad_patrol for bodies and steps, terrain_kit for hands and sling.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const Q = preload("squad_patrol.gd")
const K = preload("../terrain_kit.gd")
const V = preload("../victims.gd")
const M = R.M
const LEN := 10.4
const HP := Vector2(-0.70, 0.22)     # where the hacker kneels
const HH := TAU - 0.45               # and which way it faces
const HW := Vector2(-0.99, 0.36)     # where it waits for the word
const TAPS := [2.74, 2.93]
const PLUG := 4.22
const DONE := 7.30                   # solid red
const OUT := 7.62                    # spike clear of the port
const FIRE := 6.20
const HITS := [6.03, 6.13]           # his rounds on the guard's armour
const SHOT := 6.24                   # the first of ours lands
const MID := Vector3(1.60, 0, 0)       # the whole scene is moved this far, so its middle is the middle of the picture
const FOE := Vector3(-5.05, 0.02, 0)

static var acts: Array = []
static var fall: Array = []
static var gunfall: Array = []

static func info() -> Dictionary:
	return {"title": "Hack and guard", "len": LEN, "loop": false, "cw": 116, "ch": 70, "px": 0.5, "py": 0.66}

static func setup() -> void:
	if not acts.is_empty():
		return
	var g := {"o": 0.3, "seed": 1.0, "lo": [[0.0, 1.0]], "w": [[1.95, 1.0], [2.28, 0.0], [3.10, 0.0], [3.42, 1.0]],
		"go": [{"a": -1.05, "b": 1.96, "n": 7, "ft": "l", "ra": 0.0, "rb": 0.42, "pts": [Vector2(3.10, 1.42), Vector2(0.75, 1.32), Vector2(-0.85, 1.18), Vector2(-1.76, 0.54)]},
			{"a": 3.20, "b": 4.00, "n": 3, "ft": "r", "ra": 0.25, "rb": 0.32, "pts": [Vector2(-1.76, 0.54), Vector2(-1.92, -0.12)]},
			{"a": 4.10, "b": 5.30, "n": 4, "ft": "l", "ra": 0.25, "rb": 0.30, "pts": [Vector2(-1.92, -0.12), Vector2(-2.10, 0.36), Vector2(-1.96, 0.92)]},
			{"a": 5.64, "b": 6.08, "n": 2, "ft": "r", "ra": 0.10, "rb": 0.16, "pts": [Vector2(-1.96, 0.92), Vector2(-1.98, 0.16)]},
			{"a": 8.42, "b": 11.6, "n": 7, "ft": "r", "ra": 0.40, "rb": 0.0, "pts": [Vector2(-1.98, 0.16), Vector2(-5.6, 0.75)]}],
		"ex": [[2.06, 2.24, "r"], [2.27, 2.45, "l"]],
		"h": [[0.95, PI], [1.35, PI + 0.42], [1.80, PI + 0.30], [2.40, PI / 2.0], [3.10, PI / 2.0], [3.72, PI + 0.32], [4.20, PI + 0.32], [5.10, PI - 0.62], [5.62, PI - 0.62], [5.98, PI], [8.5, PI]],
		"ay": [[0.55, 0.0], [1.15, 0.62], [1.55, 0.50], [1.85, -0.20], [2.20, 0.10], [3.10, 0.10], [3.55, 0.22], [3.85, 0.20], [4.30, -0.16], [4.75, 0.05], [5.15, -0.22], [5.48, -0.20], [5.62, 0.42], [5.98, 0.05], [6.85, 0.05], [7.25, 0.32], [7.65, 0.30], [8.15, -0.28], [8.6, -0.22], [9.3, 0.12], [9.9, 0.05]],
		"look": [[2.10, 0.0], [2.32, 0.30], [2.62, 0.34], [2.90, -0.10], [3.20, 0.30]], "lk": [[0.0, -0.08]],
		"shots": [FIRE, FIRE + 0.08, FIRE + 0.16], "tr": [], "gp": [[5.55, 0.0], [5.98, -0.075], [6.9, -0.075], [7.3, 0.0]]}
	var h := {"o": 0.9, "seed": 4.0, "lo": [[1.02, 1.0], [1.40, 0.0], [7.9, 0.0], [8.2, 1.0]], "w": [[1.05, 1.0], [1.45, 0.0], [8.62, 0.0], [8.98, 1.0]],
		"go": [{"a": -1.00, "b": 2.42, "n": 8, "ft": "r", "ra": 0.0, "rb": 0.42, "pts": [Vector2(5.20, 1.72), Vector2(1.60, 1.42), Vector2(-0.35, 1.24), HW]},
			{"a": 3.04, "b": 3.42, "n": 2, "ft": "l", "ra": 0.12, "rb": 0.16, "pts": [HW, HP]},
			{"a": 8.18, "b": 11.5, "n": 7, "ft": "l", "ra": 0.35, "rb": 0.0, "pts": [HP, Vector2(-4.30, 0.62)]}],
		"h": [[1.18, PI], [1.75, PI + 1.25], [2.32, HH]],
		"ay": [[0.0, -0.50], [0.9, -0.62], [1.45, -0.55], [1.8, 0.0], [8.6, 0.0], [9.2, 0.40], [9.9, 0.62]],
		"look": [[1.2, -0.50], [1.5, 0.45], [2.25, 0.20], [2.55, 0.0]], "lk": [[1.5, -0.10], [2.6, -0.06]],
		"k": [[3.12, 0.0], [3.60, 1.04], [3.72, 1.0], [7.78, 1.0], [8.24, 0.0]]}
	acts = [Q.compile(g), Q.compile(h)]
	# the side steps round the hacker: lead foot out, the other closes up, they never cross
	var pl: Dictionary = acts[0].pl
	for q: Array in [["l", 5, -1.0, 3.44, null], ["r", 5, 3.43, 3.74, null], ["l", 6, 3.72, -1.0, null], ["l", 7, 4.42, 4.72, Vector3(-2.22, 0.50, 0)], ["r", 7, 4.70, 5.00, Vector3(-1.86, 0.20, 0)], ["l", 8, 4.98, -1.0, null], ["r", 8, 5.28, -1.0, null]]:
		var e: Dictionary = pl[q[0]][q[1]]
		if float(q[2]) > 0.0:
			e.d = q[2]
		if float(q[3]) > 0.0:
			e.u = q[3]
		if q[4] != null:
			e.s = q[4]

# ---------------------------------------------------------------- the guard
static func inv(d: Dictionary, h: Dictionary) -> Dictionary:      # a hand given in the world, in the robot's own space
	var X := (d.root as Transform3D).affine_inverse()
	return {"p": X * (h.p as Vector3), "x": X.basis * (h.x as Vector3), "z": X.basis * (h.z as Vector3), "curl": h.curl}

static func tap(t: float) -> float:      # height of the palm over the shoulder
	var u := 0.16
	for q: float in TAPS:
		u = minf(u, 0.10 * minf(1.0, absf(t - q) / 0.085))
	return u if t > TAPS[0] - 0.09 and t < TAPS[1] + 0.09 else 0.10

## Where the feet cross (side steps) the engine swings one round the other in a sharp hook: its way through the air is averaged, never where it stands.
static func smooth(c: Dictionary, d: Dictionary, t: float) -> void:
	var X := (d.root as Transform3D).affine_inverse()
	for k: String in ["l", "r"]:
		var pl: Array = c.pl[k]
		for i in pl.size() - 1:
			var h := minf(0.085, minf(t - float(pl[i].u), float(pl[i + 1].d) - t))
			if h <= 0.0:
				continue
			var s := Vector3.ZERO
			for j in 9:
				var q := Q.actor(c, t + h * (j - 4) / 4.0)
				s += (q.root as Transform3D) * (q["f" + k] as Vector3) / 9.0
			d["f" + k] = X * s

static func guard(t: float) -> Dictionary:
	var d := Q.actor(acts[0], t)
	if t > 3.2 and t < 6.1:
		smooth(acts[0], d, t)
	var k := Q.kicks(HITS, t, 0.05)      # rounds on the breast plate: the shoulders give a little, the sight does not
	if k > 0.0 and t < 6.7:
		d.croll = float(d.croll) + 0.035 * k
		d.cyaw = float(d.cyaw) - 0.030 * k
	if t > 2.34 and t < 3.36:
		var o := hacker(minf(t, 3.03))
		var F: Dictionary = R.frames(o).chest
		var X: Transform3D = o.root
		var c: Vector3 = X * (B.bp(F, Vector3(-0.075, 0.150, 0.372)) as Vector3)
		var on := inv(d, {"p": c + Vector3(-0.115, 0.035, 0.050 + tap(t)), "x": Vector3(0.93, -0.18, -0.24), "z": Vector3(0.22, 0.0, 0.97), "curl": 0.22})
		var w := R.ss(2.34, 2.62, t) * (1.0 - R.ss(3.03, 3.34, t))
		var a: Dictionary = R.grip(d, "rifle", "l")
		var i := R.mix_item(a, on, w)
		i.p = (i.p as Vector3) + Vector3(0.10, -0.06, 0.06) * sin(PI * w)
		d["lh"] = i
		d["polel"] = (d.polel as Vector3).lerp(Vector3(-0.10, -0.55, -1.0), w)
		K.clamp_hand(d, "l")
	return d

# ---------------------------------------------------------------- the hacker. Everything on the console is given in the space of the kneeling robot (= console space)
const PORT := Vector3(0.545, 0.315, 0.890)
const KEYS := [Vector2(0.0, 0.0), Vector2(0.055, 0.10), Vector2(0.02, -0.09), Vector2(0.09, 0.03), Vector2(0.0, 0.13), Vector2(0.07, -0.06), Vector2(0.03, 0.06), Vector2(0.10, 0.12), Vector2(0.01, -0.04), Vector2(0.08, -0.11)]
const STEP := 0.13

static func stroke(t: float) -> Vector3:      # left finger tips on the panel: snap to a key, press, dead stop
	var u := (t - 4.42) / STEP
	var i := maxi(0, floori(u))
	var f := clampf(u - i, 0.0, 1.0) if u > 0.0 else 0.0
	if (i / 9) % 3 == 1 and i % 9 > 5:      # now and then it waits for the answer
		i -= i % 9 - 5
		f = 1.0
	var a: Vector2 = KEYS[(i * 7 + i / 4) % KEYS.size()]
	var b: Vector2 = KEYS[((i + 1) * 7 + (i + 1) / 4) % KEYS.size()]
	var q := a.lerp(b, R.ss(0.0, 0.66, f))
	var z := 0.030 * sin(PI * clampf(f / 0.68, 0.0, 1.0)) - 0.010 * sin(PI * clampf((f - 0.68) / 0.32, 0.0, 1.0))
	return Vector3(0.545 + q.x, -0.190 + q.y, 0.905 + 0.545 * q.x + z)

static func spike(t: float) -> float:      # how far it is out of the wrist
	return 0.235 * (R.ss(3.74, 3.86, t) * (1.0 - R.ss(OUT + 0.02, OUT + 0.14, t)))

static func hacker(t: float) -> Dictionary:
	var c: Dictionary = acts[1]
	if t > 3.72 and t < 7.9:
		c = c.duplicate()
		c["still"] = true
	var d := Q.actor(c, t)
	if t < 2.9 or t > 9.2:
		return d
	var kn := R.ss(3.20, 3.80, t) * (1.0 - R.ss(7.70, 8.18, t))
	# leans to its work; the head locks on the screen
	d.cpitch = lerpf(d.cpitch, -0.27, kn)
	d.cyaw = lerpf(d.cyaw, 0.02, kn)
	d.pel = (d.pel as Vector3) + Vector3(0.02, 0, 0) * kn
	d.hyaw = lerpf(d.hyaw, -0.03, kn)
	d.hpitch = lerpf(d.hpitch, -0.33, kn)
	d.hroll = lerpf(d.hroll, 0.0, kn)
	d.hoff = (d.hoff as Vector3).lerp(Vector3(0.030, 0, -0.012), kn)
	var kick := 0.012 * exp(-maxf(0.0, t - PLUG) / 0.05) * (1.0 if t >= PLUG else 0.0)      # the plug goes home
	d.cpitch -= kick
	K.sling(d, R.ss(2.98, 3.52, t) * (1.0 - 0.5 * R.ss(7.80, 8.24, t) - 0.5 * R.ss(8.48, 8.90, t)))
	var x := Vector3(1, 0, 0)
	var s := PORT - Vector3(0.235, 0, 0.034)
	var ready := {"p": Vector3(0.20, 0.42, 0.98), "x": Vector3(0.95, 0.0, 0.20), "z": Vector3(-0.10, 0.25, 0.96), "curl": 0.95}
	var before := {"p": s - Vector3(0.115, 0, 0), "x": x, "z": Vector3(0, 0, 1), "curl": 1.0}
	var seat := {"p": s, "x": x, "z": Vector3(0, 0, 1), "curl": 1.0}
	K.hands(d, "r", [{"a": -1.0, "b": 3.52, "h": "rifle", "arc": Vector3(-0.04, 0.17, 0.0)}, {"a": 3.76, "b": 3.99, "h": ready, "in": "body"}, {"a": 4.13, "b": 4.15, "h": before, "in": "body"},
		{"a": PLUG, "b": OUT - 0.12, "h": seat, "in": "body"}, {"a": OUT, "b": OUT + 0.03, "h": before, "in": "body"}, {"a": 7.80, "b": 9.0, "h": "rifle"}], t, Vector3.ZERO, false)
	if t > OUT + 0.03 and t < 7.80:      # back to the grip behind the shoulder, out round the ribs
		var w := R.ss(OUT + 0.03, 7.80, t)
		d.rh.p = (d.rh.p as Vector3) + Vector3(-0.04, 0.17, 0.0) * sin(PI * w)
		K.clamp_hand(d, "r")
	var tip := stroke(clampf(t, 4.42, DONE - 0.12))
	var hx := Vector3(0.90, 0.10, -0.42).normalized()
	var typ := {"p": tip - hx * 0.135 + Vector3(0, 0, 0.040), "x": hx, "z": Vector3(0.40, 0, 0.92), "curl": 0.40}
	K.hands(d, "l", [{"a": -1.0, "b": 3.00, "h": "rifle", "arc": Vector3(0.02, -0.12, 0.0)}, {"a": 3.36, "b": 3.60, "h": K.off_hand(Vector3(0.20, -0.33, -0.02), Vector3(0.8, 0.2, -0.3), Vector3(0, -1, 0.2)), "in": "chest", "arc": Vector3(0.0, -0.03, 0.05)},
		{"a": 4.34, "b": DONE + 0.06, "h": typ, "in": "body", "arc": Vector3(-0.02, -0.06, 0.03)}, {"a": 7.72, "b": 7.98, "h": K.off_hand(Vector3(0.22, -0.33, 0.04), Vector3(0.8, 0.2, -0.1), Vector3(0, -1, 0.2)), "in": "chest"}, {"a": 8.90, "b": 9.9, "h": "rifle"}], t, Vector3.ZERO, false)
	var we := R.ss(3.0, 3.4, t) * (1.0 - R.ss(8.6, 9.0, t))
	d["poler"] = (d.poler as Vector3).lerp(Vector3(-0.55, 0.75, -0.80), we)
	d["polel"] = (d.polel as Vector3).lerp(Vector3(-0.35, -0.80, -0.80), we)
	return R.full(d)

static func squad(t: float) -> Array:
	setup()
	var o := [guard(t), hacker(t)]
	for d: Dictionary in o:
		d["root"] = Transform3D((d.root as Transform3D).basis, (d.root as Transform3D).origin + MID)
	return o

# ---------------------------------------------------------------- the rifleman (VICTIM rules of victims.gd)
static func foe_up(t: float) -> Dictionary:
	var d := V.aim()
	var x := K.c1([[4.95, -2.55], [5.55, -0.42], [5.86, 0.0]], t)      # jogs in, stops, shoulders it
	var up := R.ss(5.52, 5.86, t)
	var k := Q.kicks(HITS, t + 0.03, 0.05)
	var run := 1.0 - R.ss(5.45, 5.80, t)
	d.pel = Vector3(x - 0.02, 0.0, 0.850 - 0.02 * run + 0.022 * run * sin((t - 4.95) * TAU / 0.30))
	d.cpitch = lerpf(-0.34, -0.20, up) + 0.02 * k
	d.ppitch = -0.05 - 0.13 * run
	var fl := [{"d": 0.0, "u": 5.02, "s": Vector3(-2.35, -0.10, 0), "y": -0.03, "p": [[4.90, 0.0], [5.02, -0.8]], "h": 0.17, "tk": 0.5}, {"d": 5.24, "u": 5.40, "s": Vector3(-1.18, -0.10, 0), "y": -0.03, "p": [[5.24, 0.10], [5.29, 0.0], [5.40, -0.8]], "h": 0.13, "tk": 0.4}, {"d": 5.66, "u": 99.0, "s": Vector3(0.28, -0.11, 0), "y": -0.03, "p": [[5.66, 0.2], [5.76, 0.0]]}]
	var fr := [{"d": 0.0, "u": 5.19, "s": Vector3(-1.80, 0.11, 0), "y": 0.12, "p": [[5.10, 0.0], [5.19, -0.8]], "h": 0.17, "tk": 0.5}, {"d": 5.42, "u": 5.60, "s": Vector3(-0.52, 0.11, 0), "y": 0.12, "p": [[5.42, 0.15], [5.48, 0.0], [5.60, -0.5]], "h": 0.06}, {"d": 5.80, "u": 99.0, "s": Vector3(-0.27, 0.13, 0), "y": 0.7, "p": [[5.80, -0.2], [5.86, 0.0]]}]
	K.step(d, "l", fl, t)
	K.step(d, "r", fr, t)
	d.rp = Vector3(0.115 + x - 0.014 * k, 0.085, 1.385 - 0.07 * (1.0 - up))
	d.rd = R.fwd(0.0, -0.55 * (1.0 - up) + 0.02 * k)
	d.root = V.place(0.0, FOE)
	return d

static func foe(t: float) -> Dictionary:
	if t < SHOT:
		return foe_up(t)
	if fall.is_empty():
		var p := foe_up(SHOT)
		p.root = V.place(0.0, FOE)
		fall = V.ragdoll(p, {"all": Vector3(-0.45, 0.05, 0.0), "neck": Vector3(-1.5, 0.35, 0.0), "crown": Vector3(-0.8, 0, 0)}, 2.4, {"tone": 0.35, "fade": 0.20})
		gunfall = V.toss(V.gun_x(p), Vector3(0.1, 0.55, 0.5), Vector3(0.8, 1.8, 1.4), 2.4)
	var o := V.at(fall, t - SHOT)
	V.put_gun(o, V.at_x(gunfall, t - SHOT))
	o.die = R.ss(SHOT, SHOT + 0.6, t)
	return o

# ---------------------------------------------------------------- the console
const TAN := [Color8(74, 66, 50), Color8(106, 96, 74), Color8(138, 126, 98), Color8(166, 153, 121), Color8(188, 175, 142), Color8(216, 206, 176)]
const RUB := [Color8(20, 21, 22), Color8(32, 34, 35), Color8(46, 48, 50), Color8(62, 65, 67), Color8(80, 83, 85), Color8(112, 116, 118)]
const GREEN := Color8(92, 214, 150)
const AMBER := Color8(255, 176, 44)
const REDD := Color8(255, 40, 28)

static func rnd(i: float) -> float:
	return fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)

static func glow(t: float) -> Array:      # [colour, strength] of the screen
	if t < PLUG:
		return [GREEN, 0.55]
	if t >= DONE:
		var q := t - DONE
		return [REDD, 1.0 + 0.5 * exp(-q / 0.12)]
	var j := floorf(t / 0.05)
	var hot := R.ss(5.3, 7.1, t)
	var red := rnd(j * 3.0) < hot * 0.85
	return [REDD if red else AMBER, 0.55 + 0.45 * rnd(j)]

static func quad(pt: Dictionary, F: Dictionary, o: Vector3, u: Vector3, v: Vector3, n: Vector3, a: float, b: float, c: float, d: float, col: Color, h := 0.004) -> void:      # rectangle a..b along u, c..d along v
	M.dpoly(pt, F, [o + u * a + v * c + n * h, o + u * b + v * c + n * h, o + u * b + v * d + n * h, o + u * a + v * d + n * h], col, n)

static func console(S: Array, T: Dictionary, t: float) -> void:
	var F := B.fx(T, Vector3(HP.x, HP.y, 0), Vector3(cos(HH), sin(HH), 0), Vector3(0, 0, 1))
	var G := glow(t)
	var col: Color = G[0]
	var g: float = G[1]
	var p := M.part(S, 0)
	var ne := {"edge": false}
	# feet and skid, case, rubber corners
	for y: float in [-0.36, 0.36]:
		B.bx(p, F, 0.58, 1.16, y - 0.045, y + 0.045, 0.0, 0.075, RUB, 0.012)
	B.lz(p, F, [[0.075, 0.88, 0.0, 0.265, 0.430, 0.035], [0.840, 0.88, 0.0, 0.265, 0.430, 0.035]], TAN)
	p = M.part(S, 0)
	for x: float in [0.622, 1.138]:
		for y: float in [-0.422, 0.422]:
			for z: float in [0.085, 0.730]:
				B.bx(p, F, x - 0.034, x + 0.034, y - 0.034, y + 0.034, z, z + 0.110, RUB, 0.012)
	# operator's side: recessed rack, drawers, port block
	B.bx(p, F, 0.606, 0.622, -0.350, 0.170, 0.130, 0.790, RUB, 0.004)
	for i in 4:
		var z := 0.150 + 0.158 * i
		B.bx(p, F, 0.592, 0.612, -0.335, 0.155, z, z + 0.140, R.STEEL if i % 2 else RUB, 0.006)
		for j in 5:
			M.dline(p, F, Vector3(0.590, -0.30 + j * 0.055, z + 0.03), Vector3(0.590, -0.30 + j * 0.055, z + 0.11), Color8(14, 15, 16), Vector3(-1, 0, 0))
		var on := t >= PLUG + 0.55 * (i + 1)
		B.disc(p, F, Vector3(0.590, 0.10, z + 0.07), Vector3(-1, 0, 0), 0.016, (REDD if t >= DONE or on and t > 5.6 else AMBER) if on else GREEN, 8)
	B.bx(p, F, 0.550, 0.720, 0.235, 0.395, 0.780, 0.965, RUB, 0.014)
	var live := t >= PLUG and t < OUT - 0.10
	B.disc(p, F, PORT + Vector3(0.003, 0, 0), Vector3(-1, 0, 0), 0.044, Color8(12, 12, 14), 12)
	B.disc(p, F, PORT + Vector3(0.001, 0, 0), Vector3(-1, 0, 0), 0.036, REDD if live else (AMBER if t < PLUG else Color8(90, 20, 16)), 12)
	B.disc(p, F, PORT - Vector3(0.001, 0, 0), Vector3(-1, 0, 0), 0.022, Color8(12, 12, 14), 12)
	# side that the player sees: vents, light bar, handle, stencil
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		B.plate(p, F, [Vector3(0.70, e * 0.430, 0.16), Vector3(1.06, e * 0.430, 0.16), Vector3(1.06, e * 0.430, 0.60), Vector3(0.70, e * 0.430, 0.60)], n, 0.012, 0.012, TAN, ne)
		for i in 6:
			quad(p, F, Vector3(0.74, e * 0.442, 0.215 + 0.042 * i), Vector3(1, 0, 0), Vector3(0, 0, 1), n, 0.0, 0.28, 0.0, 0.020, Color8(30, 29, 26))
		quad(p, F, Vector3(0.74, e * 0.442, 0.505), Vector3(1, 0, 0), Vector3(0, 0, 1), n, 0.0, 0.20, 0.0, 0.060, Color8(60, 56, 46))
		B.rod(p, F, Vector3(0.79, e * 0.466, 0.665), Vector3(0.97, e * 0.466, 0.665), 0.014, RUB)
		for x: float in [0.79, 0.97]:
			B.rod(p, F, Vector3(x, e * 0.425, 0.665), Vector3(x, e * 0.466, 0.665), 0.014, RUB)
		B.bx(p, F, 0.68, 1.08, e * 0.436 - 0.014, e * 0.436 + 0.014, 0.735, 0.790, RUB, 0.006)
		for i in 6:      # six lights fall one after the other
			var on := t >= PLUG + 0.50 * i + 0.1
			var lc := REDD if t >= DONE or (on and t > 5.2 + 0.36 * i) else (AMBER if on else GREEN)
			quad(p, F, Vector3(0.700 + 0.062 * i, e * 0.450, 0.746), Vector3(1, 0, 0), Vector3(0, 0, 1), n, 0.0, 0.046, 0.0, 0.034, lc)
	# back: connectors, cables along the ground to a power pack
	p = M.part(S, 0)
	for y: float in [-0.18, 0.0, 0.18]:
		B.rod(p, F, Vector3(1.14, y, 0.30), Vector3(1.185, y, 0.30), 0.034, R.STEEL, 8)
	B.cable(p, T, [B.bp(F, Vector3(1.18, 0.18, 0.30)), B.bp(F, Vector3(1.30, 0.20, 0.12)), B.bp(F, Vector3(1.42, 0.30, 0.022)), B.bp(F, Vector3(1.66, 0.42, 0.022)), B.bp(F, Vector3(1.86, 0.44, 0.10))], 0.020, RUB, 6)
	B.cable(p, T, [B.bp(F, Vector3(1.18, 0.0, 0.30)), B.bp(F, Vector3(1.32, 0.0, 0.10)), B.bp(F, Vector3(1.48, 0.12, 0.020)), B.bp(F, Vector3(1.70, 0.30, 0.020)), B.bp(F, Vector3(1.86, 0.34, 0.14))], 0.016, RUB, 6)
	B.cable(p, T, [B.bp(F, Vector3(1.18, -0.18, 0.30)), B.bp(F, Vector3(1.34, -0.24, 0.08)), B.bp(F, Vector3(1.60, -0.40, 0.020)), B.bp(F, Vector3(2.10, -0.46, 0.020)), B.bp(F, Vector3(2.70, -0.70, 0.016))], 0.018, RUB, 6)
	p = M.part(S, 0)
	B.lz(p, F, [[0.0, 2.06, 0.40, 0.20, 0.15, 0.03], [0.34, 2.06, 0.40, 0.20, 0.15, 0.03]], TAN)
	B.lz(p, F, [[0.34, 2.06, 0.40, 0.17, 0.12, 0.03], [0.375, 2.06, 0.40, 0.16, 0.11, 0.03]], RUB)
	quad(p, F, Vector3(1.94, 0.550, 0.20), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0), 0.0, 0.24, 0.0, 0.05, RUB[1])
	quad(p, F, Vector3(1.96, 0.552, 0.215), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0), 0.0, 0.05, 0.0, 0.02, GREEN if t < DONE else REDD)
	# desk: sloping key shelf
	p = M.part(S, 0)
	var sl := Vector3(0.24, 0, 0.13).normalized()
	var sn := Vector3(-sl.z, 0, sl.x)
	M.prism(p, F, [Vector3(0.485, -0.400, 0.842), Vector3(0.485, 0.205, 0.842), Vector3(0.775, 0.205, 1.000), Vector3(0.775, -0.400, 1.000)], Vector3(0.03, 0, -0.050), TAN)
	var o := Vector3(0.485, 0, 0.842)
	quad(p, F, o, sl, Vector3(0, 1, 0), sn, 0.035, 0.215, -0.385, 0.010, RUB[1])
	for i in 4:
		for j in 9:
			var hitk := t > 4.42 and t < DONE and int(rnd(floorf(t / STEP) * 7.0) * 36.0) == i * 9 + j
			quad(p, F, o, sl, Vector3(0, 1, 0), sn, 0.047 + 0.041 * i, 0.079 + 0.041 * i, -0.375 + 0.042 * j, -0.341 + 0.042 * j, col if hitk else RUB[4], 0.007)
	quad(p, F, o, sl, Vector3(0, 1, 0), sn, 0.035, 0.215, 0.030, 0.185, RUB[2])
	for i in 6:
		B.disc(p, F, o + sl * (0.075 + 0.10 * (i / 3)) + Vector3(0, 0.056 + 0.051 * (i % 3), 0) + sn * 0.004, sn, 0.017, [RUB[5], AMBER if t > PLUG else GREEN, RUB[4], REDD if t > 5.4 else GREEN, RUB[5], RUB[4]][i], 10)
	# screen: a thick slanted slab with a hood
	p = M.part(S, 0)
	var v := Vector3(0.150, 0, 0.400).normalized()
	var n := Vector3(-v.z, 0, v.x)
	var b := Vector3(0.760, 0, 0.985)
	var SF := B.fx(T, B.bp(F, b), B.bd(F, Vector3(0, 1, 0)), B.bd(F, v))      # x across, z up the screen; y = away from the operator
	var yy := B.bd(SF, Vector3(0, 1, 0)).dot(B.bd(F, n))
	var bk := -signf(yy)      # local y that points to the back
	B.bx(p, SF, -0.375, 0.375, minf(0.0, bk * 0.115), maxf(0.0, bk * 0.115), 0.0, 0.415, TAN, 0.016)
	B.lz(p, F, [[0.840, 0.945, 0.0, 0.170, 0.350, 0.02], [1.130, 0.965, 0.0, 0.100, 0.300, 0.02]], RUB)
	for y: float in [-0.360, 0.360]:
		B.bx(p, SF, y - 0.022, y + 0.022, minf(-bk * 0.050, bk * 0.02), maxf(-bk * 0.050, bk * 0.02), 0.0, 0.430, RUB, 0.006)
	B.bx(p, SF, -0.382, 0.382, minf(-bk * 0.070, bk * 0.02), maxf(-bk * 0.070, bk * 0.02), 0.405, 0.435, RUB, 0.006)
	p = M.part(S, 0)
	var u := Vector3(0, 1, 0)
	quad(p, F, b, u, v, n, -0.335, 0.335, 0.030, 0.392, Color8(12, 14, 14), 0.003)
	if t < PLUG:      # idle: a map and some green text
		quad(p, F, b, u, v, n, -0.320, 0.320, 0.045, 0.378, Color8(18, 46, 38), 0.005)
		for i in 7:
			quad(p, F, b, u, v, n, -0.295, -0.295 + 0.10 + 0.16 * rnd(i + 3.0), 0.075 + 0.040 * i, 0.091 + 0.040 * i, GREEN.darkened(0.15), 0.007)
		quad(p, F, b, u, v, n, 0.040, 0.295, 0.075, 0.345, Color8(34, 84, 66), 0.007)
		quad(p, F, b, u, v, n, 0.12, 0.20, 0.17, 0.24, GREEN, 0.009)
	elif t < DONE:
		var f := floorf(t / 0.05)
		var bg := col.darkened(0.70 - 0.22 * g)
		quad(p, F, b, u, v, n, -0.320, 0.320, 0.045, 0.378, bg, 0.005)
		for i in 8:      # code runs up the glass, blocks fall over to red
			var w := rnd(i + floorf(t * 14.0) * 1.0)
			quad(p, F, b, u, v, n, -0.300, -0.300 + 0.58 * w, 0.062 + 0.039 * i, 0.084 + 0.039 * i, col if rnd(i * 5.0 + f) > 0.25 else col.lightened(0.45), 0.007)
		var bar := R.ss(PLUG + 0.2, DONE - 0.05, t)
		for i in 12:
			if rnd(i * 9.0) < bar:
				var ux := -0.300 + 0.150 * (i % 4)
				var vz := 0.070 + 0.100 * (i / 4)
				quad(p, F, b, u, v, n, ux, ux + 0.140, vz, vz + 0.088, REDD, 0.009)
	else:
		quad(p, F, b, u, v, n, -0.335, 0.335, 0.030, 0.392, REDD.lerp(Color(1.0, 0.86, 0.78), exp(-(t - DONE) / 0.08)), 0.005)
	# mast with a lamp, whip aerial
	p = M.part(S, 0)
	B.rod(p, F, Vector3(1.06, -0.34, 0.84), Vector3(1.06, -0.34, 1.62), 0.013, RUB)
	B.rod(p, F, Vector3(1.06, 0.34, 0.84), Vector3(1.06, 0.34, 1.34), 0.016, RUB)
	var blink := fmod(t, 0.5) < 0.25
	var lc := GREEN if t < PLUG else (REDD if t >= DONE or blink and t > 5.4 else (AMBER if blink else AMBER.darkened(0.6)))
	B.lz(p, F, [[1.34, 1.06, 0.34, 0.030, 0.030, 0.010], [1.405, 1.06, 0.34, 0.030, 0.030, 0.010]], R.flat(lc), ne)
	B.lz(p, F, [[1.405, 1.06, 0.34, 0.034, 0.034, 0.010], [1.42, 1.06, 0.34, 0.034, 0.034, 0.010]], RUB)
	# light in the air in front of the glass
	var pt := M.part(S, 8)
	for i in 3:
		R.puff(pt, B.bp(F, b + v * 0.21 + n * (0.05 + 0.03 * i)), 0.20 + 0.10 * i, Color(col.r, col.g, col.b, (0.030 if t < PLUG else 0.055) * g))
	R.puff(pt, B.bp(F, Vector3(1.06, 0.34, 1.372)), 0.075, Color(lc.r, lc.g, lc.b, 0.20))

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	console(S, T, t)
	if t > 4.9 and not V.none():
		V.build(S, T, foe(t))
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, MID))

static func hitpoint(t: float, i: int) -> Vector3:
	var d := guard(t)
	return (d.root as Transform3D) * (B.bp(R.frames(d).chest, Vector3(0.135, [-0.115, 0.03][i], [0.20, 0.27][i])) as Vector3)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	fx(S, T, t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, MID))

static func fx(S: Array, T: Dictionary, t: float) -> void:
	var gm := func(t0): return R.rifle_muzzle(guard(t0))
	R.shots(S, T, t, 0.0, acts[0].shots, [], gm)
	var tp := M.part(S, 8)
	for i in 3:      # three red streaks that end in him
		var e := t - float(acts[0].shots[i])
		if e >= 0.0 and e < 0.075:
			var m: Dictionary = gm.call(float(acts[0].shots[i]))
			var to: Vector3 = FOE + Vector3(0.08, [0.03, -0.04, 0.02][i], [1.20, 1.27, 1.33][i])
			var far := to.distance_to(m.p)
			var a := 0.12 + 34.0 * e
			if a < far:
				R.streak(tp, T, (m.p as Vector3).lerp(to, a / far), (m.p as Vector3).lerp(to, minf(1.0, (a + 1.0) / far)))
	K.dust(S, Vector3(-1.95, 1.25, 0), t - 5.66, 0.11, Vector3(0.02, 0.06, 0), 0.45, 0.08)
	# the data spike: a bright needle that runs out over the back of the hand
	var L := spike(t)
	if L > 0.003:
		var d := hacker(t)
		var X: Transform3D = d.root
		var h: Dictionary = d.rh
		var hx := (h.x as Vector3).normalized()
		var hz: Vector3 = ((h.z as Vector3) - hx * hx.dot(h.z)).normalized()
		var F := B.fx(T, X * ((h.p as Vector3) + hz * 0.034), X.basis * hx, X.basis * hz)
		var p := M.part(S, 6)
		B.bx(p, F, -0.045, 0.030, -0.017, 0.017, -0.006, 0.014, B.PH, 0.005)
		B.rod(p, F, Vector3(0.0, 0, 0.002), Vector3(L * 0.80, 0, 0.002), 0.0100, R.flat(Color8(196, 206, 216)))
		B.rod(p, F, Vector3(L * 0.80, 0, 0.002), Vector3(L + 0.004, 0, 0.002), 0.0075, R.flat(B.RED))
		if t > PLUG and t < OUT - 0.12:      # data runs up the needle
			var q := fmod(t * 7.0, 1.0)
			R.puff(p, B.bp(F, Vector3(L * (1.0 - q * 0.8), 0, 0.002)), 0.016, Color(1.0, 0.75, 0.62, 0.95))
			R.puff(p, B.bp(F, Vector3(L, 0, 0.0)), 0.060, Color(1.0, 0.18, 0.10, 0.22))
	var c := Vector3(HP.x, HP.y, 0) + Vector3(cos(HH), sin(HH), 0) * PORT.x + Vector3(-sin(HH), cos(HH), 0) * PORT.y + Vector3(0, 0, PORT.z)
	R.sparks(S, T, c, t - PLUG, 7, 1.3, Vector3(-0.7, 0.5, 0.6), 0.30, 3)
	K.dust(S, Vector3(HP.x, HP.y, 0) + Vector3(-0.42, 0.38, 0), t - 3.58, 0.11, Vector3(-0.04, 0.03, 0), 0.5, 0.09)
	# his two rounds: flash, yellow streak, stopped by the guard
	if V.none():
		return
	var pt := M.part(S, 8)
	for i in 2:
		var t0: float = HITS[i] - 0.03
		var e := t - t0
		if e < 0.0 or e > 0.5:
			continue
		var f := foe_up(t0)
		var mz: Vector3 = FOE + (f.rp as Vector3) + (f.rd as Vector3) * 0.86
		var to := hitpoint(HITS[i], i)
		if e < 0.045:
			for q: Vector3 in [Vector3(0.20, 0, 0), Vector3(0.09, 0.03, 0.07), Vector3(0.09, -0.03, -0.06), Vector3(0.08, 0.06, 0.0)]:      # a torn little star, no ball
				M.cyl(pt, T, mz + q * 0.5, q, 0.020, q.length() * 0.5, 4, R.flat(Color8(255, 226, 150)), {"edge": false}, 0.0, 0.002)
			var a := clampf(e / 0.03, 0.0, 1.0)
			M.cyl(pt, T, mz.lerp(to, clampf(a - 0.12, 0.0, 1.0)), to - mz, 0.010, 0.34, 5, R.flat(Color8(255, 214, 120)), {"edge": false})
		R.sparks(S, T, to, e - 0.03, 12, 3.0, Vector3(-1.0, 0.2, 0.5), 0.30, 5 + i)
		if e > 0.03 and e < 0.055:
			for q: Vector3 in [Vector3(-0.13, 0, 0.05), Vector3(-0.06, 0.06, 0.09), Vector3(-0.08, -0.04, -0.06)]:
				M.cyl(pt, T, to + q * 0.5, q, 0.016, q.length() * 0.5, 4, R.flat(Color8(255, 236, 190)), {"edge": false}, 0.0, 0.002)
	V.hurt(S, T, FOE + Vector3(0.10, 0.02, 1.22), Vector3(-1, 0, 0.1), t - SHOT, 0.8, 2)
	V.thud(S, FOE + Vector3(-0.65, 0, 0), t - SHOT - 0.62, 0.30)
