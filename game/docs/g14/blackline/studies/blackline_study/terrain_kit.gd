extends RefCounted
## Shared helpers of the terrain clips (ladder, ledge, wall, water, wire, rope, window, roof). Made by `terrain`; every one of those clips preloads it.
## Part 1 is the helper block of clips/vault.gd, unchanged. Part 2: rifle on the back, gripping bars and ropes, reach solver, water.
const R = preload("rig.gd")
const B = preload("blackline_model.gd")

# ---------------------------------------------------------------- shared helpers (same text in every clip of this set)
## Smooth curve through rows [[t, a, b, ...], ...] for every column: flows through the keys, never overshoots, rests on equal keys.
static func ch(ks: Array, t: float) -> Array:
	var n := ks.size()
	var o := []
	if t <= float(ks[0][0]):
		return ks[0].slice(1)
	if t >= float(ks[n - 1][0]):
		return ks[n - 1].slice(1)
	var i := 0
	while t > float(ks[i + 1][0]):
		i += 1
	var h: float = ks[i + 1][0] - ks[i][0]
	var s := (t - float(ks[i][0])) / h
	for c in range(1, ks[0].size()):
		var a: float = ks[i][c]
		var b: float = ks[i + 1][c]
		var m0 := _tan(ks, i, c) * h
		var m1 := _tan(ks, i + 1, c) * h
		o.append((2 * s * s * s - 3 * s * s + 1) * a + (s * s * s - 2 * s * s + s) * m0 + (3 * s * s - 2 * s * s * s) * b + (s * s * s - s * s) * m1)
	return o

static func _tan(ks: Array, i: int, c: int) -> float:
	if i == 0 or i == ks.size() - 1:
		return 0.0
	var h0: float = ks[i][0] - ks[i - 1][0]
	var h1: float = ks[i + 1][0] - ks[i][0]
	var d0: float = (ks[i][c] - ks[i - 1][c]) / h0
	var d1: float = (ks[i + 1][c] - ks[i][c]) / h1
	if d0 * d1 <= 0.0:
		return 0.0
	return 3.0 * (h0 + h1) / ((2.0 * h1 + h0) / d0 + (h1 + 2.0 * h0) / d1)

static func c1(ks: Array, t: float) -> float:
	return ch(ks, t)[0]

static func c3(ks: Array, t: float) -> Vector3:
	var a := ch(ks, t)
	return Vector3(a[0], a[1], a[2])

## Body part turned by yaw, pitch, roll (same signs as the rig's angles, also good straight down).
static func trn(y: float, p: float, r: float) -> Basis:
	return Basis(Vector3(0, 0, 1), y) * Basis(Vector3(0, 1, 0), -p) * Basis(Vector3(1, 0, 0), r)

static func trk(ks: Array, t: float) -> Basis:   # rows [t, yaw, pitch, roll]
	var a := ch(ks, t)
	return trn(a[0], a[1], a[2])

const HROLL := 0.1587   # head roll of R.combat() in trn() terms: atan(0.16)

## One planted spell of a foot in the world: {d down, u up, s flat sole point, y yaw, p [[t, pitch]..] (toe up +), L pivot from the ankle to the toe, h lift of the swing after it, tk toe drop in that swing}
static func _pl(q: Dictionary, t: float) -> Array:
	var a := c1(q.get("p", [[0.0, 0.0]]), t)
	var y: float = q.y
	var f := Vector3(cos(y), sin(y), 0)
	var L: float = q.get("L", 0.135) if a < 0.0 else -0.11
	var y2 := c1(q.yk, t) if q.has("yk") else y      # yk: the heel swings while the toe stays put
	return [(q.s as Vector3) + f * L - R.fwd(y2, a) * L, y2, a]

static func step(d: Dictionary, k: String, pl: Array, t: float, g := Vector3.ZERO) -> void:
	for i in pl.size():
		var q: Dictionary = pl[i]
		if t <= float(q.u) or i == pl.size() - 1:
			var r := _pl(q, t)
			if t < float(q.d):   # swing into this plant
				var q0: Dictionary = pl[i - 1]
				var a := _pl(q0, q0.u)
				var b := _pl(q, q.d)
				var s := (t - float(q0.u)) / (float(q.d) - float(q0.u))
				var e := s * s * (3.0 - 2.0 * s)
				var up := pow(sin(PI * pow(s, float(q0.get("sk", 0.85)))), 1.3)
				var x: Vector3 = (a[0] as Vector3).lerp(b[0], e)
				r = [x + Vector3(0, float(q0.get("out", 0.0)) * up, float(q0.get("h", 0.08)) * up), lerpf(a[1], b[1], e), lerpf(a[2], b[2], R.ss(0.05, 0.95, s)) - float(q0.get("tk", 0.0)) * sin(PI * s)]
			else:
				var an: float = r[2]
				if float(q.get("L", 0.135)) == 0.135 or an >= 0.0:
					d["c" + k] = "heel" if an > 0.01 else ("ball" if an < -0.01 else "flat")
				else:
					var pn: Dictionary = d.get("pins", {})
					pn["toe " + k] = (r[0] as Vector3) + R.fwd(r[1], an) * float(q.L) - g
					d["pins"] = pn
			d["f" + k] = (r[0] as Vector3) - g
			d["f" + k + "yaw"] = r[1]
			d["f" + k + "pitch"] = r[2]
			return

## The rig's own knee direction, so a clip can blend from it.
static func kdef(d: Dictionary, k: String) -> Vector3:
	var y: float = d["f" + k + "yaw"]
	return Vector3(cos(y), sin(y), 0) * 0.65 + (d.pB as Basis).x * 0.35

## Rifle: w = 1 hung from the eye along rd (head in the gun), w = 0 carried at lp / ld / lu in the chest's own frame.
static func gun(d: Dictionary, w: float, rd: Vector3, rec: float, lp: Vector3, ld: Vector3, lu: Vector3, ru := Vector3(0, 0, 1)) -> void:
	R.sight(d, rd, rec, ru)
	d["rd"] = (d.rd as Vector3).normalized()
	if w >= 1.0:
		return
	var f: Dictionary = R.frames(d).chest
	d["ru"] = ((d.ru as Vector3) - (d.rd as Vector3) * (d.ru as Vector3).dot(d.rd)).normalized()
	var a := Basis(d.rd, (d.ru as Vector3).cross(d.rd), d.ru)
	var x: Vector3 = B.bd(f, ld).normalized()
	var z: Vector3 = B.bd(f, lu)
	z = (z - x * z.dot(x)).normalized()
	var b := Basis(x, z.cross(x), z)
	var q := b.orthonormalized().slerp(a.orthonormalized(), clampf(w, 0.0, 1.0))
	d["rp"] = (B.bp(f, lp) as Vector3).lerp(d.rp, w)
	d["rd"] = q.x
	d["ru"] = q.z

static func kicks(shots: Array, t: float, tau: float, lp := 0.0) -> float:
	var k := 0.0
	for q: float in shots:
		var d := fposmod(t - q, lp) if lp > 0.0 else t - q
		if d >= 0.0 and d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02)
	return k

## Dust as R.dust, but thinner and wider so it never clumps into a hard-edged blob.
static func dust(S: Array, c: Vector3, d: float, size := 0.25, dir := Vector3.ZERO, life := 0.6, al := 0.11) -> void:
	if d < 0.0 or d > life:
		return
	var pt := R.M.part(S, 8)
	var g := d / life
	for j in 7:
		var a := j * 2.399 + c.x * 9.0
		var o := Vector3(cos(a), sin(a), 0) * size * (0.45 + 0.75 * sqrt(g)) * (0.4 + 0.12 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.10 + 0.45 * g) * (0.4 + 0.12 * j))
		R.puff(pt, c + o, size * (0.24 + 0.42 * sqrt(g)), Color(0.62, 0.60, 0.52, al * minf(1.0, 0.15 + d * 9.0) * (1.0 - g)))

## One running footfall: contact at time tn, on the ground for st seconds, sole lands at world x.
static func strike(tn: float, st: float, x: float, y: float, yaw := 0.0, h := 0.27, tk := 0.75) -> Dictionary:
	return {"d": tn, "u": tn + st, "s": Vector3(x, y, 0), "y": yaw, "p": [[tn, 0.13], [tn + 0.22 * st, 0.0], [tn + 0.50 * st, 0.0], [tn + st, -0.80]], "h": h, "tk": tk, "sk": 0.72}

## Foot as one rigid thing [sole point, Basis(toe, right, up)], for legs that leave the ground plane.
static func fget(d: Dictionary, k: String) -> Array:
	var f: Array = R._foot(d, k)
	return [f[0], Basis(f[1], (f[2] as Vector3).cross(f[1]), f[2])]

static func fput(d: Dictionary, k: String, a: Array, b: Array, w: float) -> void:   # blend a -> b
	if w <= 0.0 or w >= 1.0:
		d["f" + k] = (b if w >= 1.0 else a)[0]
		d["f" + k + "B"] = (b if w >= 1.0 else a)[1]
		return
	d["f" + k] = (a[0] as Vector3).lerp(b[0], w)
	d["f" + k + "B"] = ((a[1] as Basis).orthonormalized()).slerp((b[1] as Basis).orthonormalized(), w)

static func bas(toe: Vector3, up: Vector3) -> Basis:
	var x := toe.normalized()
	var z := (up - x * x.dot(up)).normalized()
	return Basis(x, z.cross(x), z)

## Keeps a knee out of the ground: tips its direction up just enough.
static func kfloor(d: Dictionary, k: String, zmin := 0.085) -> void:
	if (R.frames(d)["knee_" + k] as Vector3).z >= zmin:
		return
	var k0: Vector3 = (d["k" + k] as Vector3).normalized()
	var k1 := Vector3(k0.x, k0.y, 0).normalized() * 0.4 + Vector3(0, 0, 1)
	var a := 0.0
	var b := 1.0
	for i in 12:
		var m := (a + b) * 0.5
		d["k" + k] = k0.lerp(k1, m)
		if (R.frames(d)["knee_" + k] as Vector3).z >= zmin:
			b = m
		else:
			a = m
	d["k" + k] = k0.lerp(k1, b)

# ---------------------------------------------------------------- part 2
static func basf(F: Dictionary) -> Basis:
	return Basis(B.bd(F, Vector3(1, 0, 0)), B.bd(F, Vector3(0, 1, 0)), B.bd(F, Vector3(0, 0, 1)))

## Rifle in the chest's frame: [grip wrist point, bore, top]. BACK = locked flat on the back, butt behind the right shoulder, muzzle down left.
const BACK := [Vector3(-0.222, 0.024, 0.196), Vector3(-0.03, -0.36, -0.93), Vector3(0, 0.93, -0.36)]
const SIDE := [Vector3(-0.060, 0.400, -0.020), Vector3(0.02, 0.10, -1.0), Vector3(1.0, 0.0, 0.02)]

static func wrist(d: Dictionary) -> Vector3:   # right wrist on the pistol grip
	return R.grip(d, "rifle", "r").p

static func put_gun(d: Dictionary, w: Vector3, x: Vector3, z: Vector3) -> void:   # rifle by its grip
	x = x.normalized()
	z = (z - x * z.dot(x)).normalized()
	d["rd"] = x
	d["ru"] = z
	d["rp"] = w - x * 0.195 - z.cross(x) * 0.040 + z * 0.105

## w = 0: rifle where the pose has it; 0.5: hanging down the right side; 1: on the back. The right hand keeps the grip; let go after w = 1.
static func sling(d: Dictionary, w: float) -> void:
	if w <= 0.0:
		return
	var F: Dictionary = R.frames(d).chest
	var Q := basf(F)
	var o: Vector3 = B.bp(F, Vector3.ZERO)
	var a: Vector3 = Q.inverse() * (wrist(d) - o) if d.has("rp") else SIDE[0]
	var qa := (Q.inverse() * bas(d.rd, d.ru)).orthonormalized() if d.has("rd") else bas(SIDE[1], SIDE[2])
	var q1 := bas(SIDE[1], SIDE[2])
	var q2 := bas(BACK[1], BACK[2])
	var p: Vector3
	var q: Basis
	if w < 0.5:
		p = a.lerp(SIDE[0], w * 2.0)
		q = qa.slerp(q1, w * 2.0)
	else:
		p = (SIDE[0] as Vector3).lerp(BACK[0], w * 2.0 - 1.0) + Vector3(-0.05, 0.05, 0) * sin(PI * (w * 2.0 - 1.0))
		q = q1.slerp(q2, w * 2.0 - 1.0)
	p = o + Q * p
	var tip := p.z + (Q * q.x).z * 0.95      # crouched low, the hand lifts so the muzzle never digs into the ground
	p.z += 0.06 * log(1.0 + exp((0.04 - tip) / 0.06))
	put_gun(d, p, Q * q.x, Q * q.z)

static func on_back(d: Dictionary) -> void:
	d["rp"] = Vector3.ZERO
	d["rd"] = Vector3(1, 0, 0)
	d["ru"] = Vector3(0, 0, 1)
	sling(d, 1.0)

## A hand closed round something at c: x = wrist to knuckles, z = back of the hand.
static func grab(c: Vector3, x: Vector3, z: Vector3, curl := 0.95) -> Dictionary:
	x = x.normalized()
	z = (z - x * z.dot(x)).normalized()
	return {"p": c - x * 0.070 + z * 0.040, "x": x, "z": z, "curl": curl}

## A palm flat on a surface at c with normal n, fingers along x.
static func palm(c: Vector3, x: Vector3, n: Vector3, curl := 0.08) -> Dictionary:
	x = x.normalized()
	return {"p": c - x * 0.06 + n.normalized() * 0.042, "x": x, "z": n, "curl": curl}

static func off_hand(p: Vector3, x: Vector3, z: Vector3, curl := 0.4) -> Dictionary:
	return {"p": p, "x": x.normalized(), "z": z, "curl": curl}

## Moves the hips the least that puts every foot and every hand in ks within reach. Hands held as items only.
static func fit(d: Dictionary, ks := ["l", "r"], arm := 0.597, leg := 1.012, legs := ["l", "r"]) -> void:
	for n in 24:
		var f := R.frames(d)
		var mv := Vector3.ZERO
		for k: String in legs:
			var v: Vector3 = f["ankle_goal_" + k] - f["hip_" + k]
			if v.length() > leg:
				mv += v.normalized() * (v.length() - leg)
		for k: String in ks:
			if d.get(k + "h") is Dictionary:
				var v: Vector3 = (d[k + "h"].p as Vector3) - (f["shoulder_" + k] as Vector3)
				if v.length() > arm:
					mv += v.normalized() * (v.length() - arm)
		if mv.length() < 0.0004:
			return
		d["pel"] = (d.pel as Vector3) + mv * 0.8

## Hands that hold the body: hs = [[side, wrist point (body space), from, to], ...]. Hips come within reach while a hold lasts; the pull fades in and out, so nothing jumps when a hand lets go.
static func hang(d: Dictionary, hs: Array, t: float, fin := 0.0, fout := 0.14, arm := 0.597, legs := []) -> void:
	for h: Array in hs:
		var w := (1.0 if t >= float(h[2]) else (R.ss(float(h[2]) - fin, float(h[2]), t) if fin > 0.0 else 0.0)) * (1.0 - R.ss(float(h[3]), float(h[3]) + fout, t))
		if w <= 0.0:
			continue
		var p0: Vector3 = d.pel
		for n in 20:
			var v: Vector3 = (h[1] as Vector3) - (R.frames(d)["shoulder_" + h[0]] as Vector3)
			if v.length() <= arm:
				break
			d["pel"] = (d.pel as Vector3) + v.normalized() * (v.length() - arm)
		d["pel"] = p0.lerp(d.pel, w)

## Pulls a free hand in when it would be out of reach (blends between two holds).
static func clamp_hand(d: Dictionary, k: String, arm := 0.597) -> void:
	var h = d.get(k + "h")
	if h is Array:
		h = R.grip(d, h, k)
	if h is Dictionary:
		var s: Vector3 = R.frames(d)["shoulder_" + k]
		h = (h as Dictionary).duplicate()
		h.p = s + ((h.p as Vector3) - s).limit_length(arm)
		d[k + "h"] = h

## Foot flat against / on anything: sole point, toe direction, sole normal.
static func sole(d: Dictionary, k: String, p: Vector3, toe: Vector3, up: Vector3) -> void:
	d["f" + k] = p
	d["f" + k + "B"] = bas(toe, up)

static func pin(d: Dictionary, nm: String, p: Vector3) -> void:
	var q: Dictionary = d.get("pins", {})
	q[nm] = p
	d["pins"] = q

## The same for clips whose body space also climbs (climb(t)): the stock checker knows no vertical travel, so these are kept under their own key.
static func hold(d: Dictionary, nm: String, p: Vector3) -> void:
	var q: Dictionary = d.get("holds", {})
	q[nm] = p
	d["holds"] = q

## Smooth track of a rigid thing: ks = [[t, position, Basis], ...] -> [position, Basis]. Flows through the keys, rests at the ends.
static func frm(ks: Array, t: float) -> Array:
	var a := []
	var b := []
	var last := Quaternion.IDENTITY
	for q: Array in ks:
		var v: Vector3 = q[1]
		var u := (q[2] as Basis).orthonormalized().get_rotation_quaternion()
		if not b.is_empty() and u.dot(last) < 0.0:
			u = -u
		last = u
		a.append([q[0], v.x, v.y, v.z])
		b.append([q[0], u.x, u.y, u.z, u.w])
	var c := ch(b, t)
	return [c3(a, t), Basis(Quaternion(c[0], c[1], c[2], c[3]).normalized())]

## Closed smooth loop through rows (Catmull-Rom in time), so nothing stops at a key.
static func loop3(ks: Array, p: float) -> Vector3:
	p = fposmod(p, 1.0)
	var n := ks.size() - 1           # last row repeats the first
	var i := 0
	while i < n - 1 and p > float(ks[i + 1][0]):
		i += 1
	var g := func(j: int) -> Array:
		var w := floori(float(j) / n)
		var q: Array = ks[j - w * n]
		return [float(q[0]) + w, Vector3(q[1], q[2], q[3])]
	var a: Array = g.call(i - 1)
	var b: Array = g.call(i)
	var c: Array = g.call(i + 1)
	var e: Array = g.call(i + 2)
	var h: float = c[0] - b[0]
	var s: float = (p - b[0]) / h
	var m0: Vector3 = ((c[1] as Vector3) - a[1]) / (c[0] - a[0]) * h
	var m1: Vector3 = ((e[1] as Vector3) - b[1]) / (e[0] - b[0]) * h
	return (2*s*s*s - 3*s*s + 1) * (b[1] as Vector3) + (s*s*s - 2*s*s + s) * m0 + (3*s*s - 2*s*s*s) * (c[1] as Vector3) + (s*s*s - s*s) * m1

## A foot as a list of plants in the world. Ground plant: as in step() ({d, u, s, y, p}). Any-surface plant: {d, u, "b": ball contact, "q": [[t, Basis(toe, right, up)], ...]}; "L" = pivot along the sole (0.135 ball).
## Swing after a plant: h = lift (float up, or Vector3), tk = toe drop, via = [[s 0..1, sole point, Basis], ...].
static func fat(q: Dictionary, t: float) -> Array:
	if q.has("b"):
		var u: Basis = frm(q.q.map(func(e): return [e[0], Vector3.ZERO, e[1]]), t)[1]
		return [((q.mv.call(t) if q.has("mv") else q.b) as Vector3) - u.x * float(q.get("L", 0.135)), u]      # mv: the thing it stands on moves
	var r := _pl(q, t)
	return [r[0], trn(r[1], r[2], 0.0)]

static func feet(d: Dictionary, k: String, pl: Array, t: float, g := Vector3.ZERO) -> void:
	for i in pl.size():
		var q: Dictionary = pl[i]
		if t > float(q.u) and i < pl.size() - 1:
			continue
		var r := fat(q, t)
		if t < float(q.d) and i > 0:
			var q0: Dictionary = pl[i - 1]
			var s := (t - float(q0.u)) / (float(q.d) - float(q0.u))
			var a := fat(q0, q0.u)
			var b := fat(q, q.d)
			if q0.has("via"):
				r = frm([[0.0, a[0], a[1]]] + q0.via + [[1.0, b[0], b[1]]], s)
			else:
				var up := pow(sin(PI * pow(s, float(q0.get("sk", 0.85)))), 1.3)
				var h = q0.get("h", 0.08)
				var hv: Vector3 = h if h is Vector3 else Vector3(0, 0, h)
				r = [(a[0] as Vector3).lerp(b[0], s * s * (3.0 - 2.0 * s)) + hv * up, (a[1] as Basis).slerp(b[1], R.ss(0.05, 0.95, s)) * Basis(Vector3(0, 1, 0), float(q0.get("tk", 0.0)) * sin(PI * s))]
			d.erase("c" + k)
		elif t >= float(q.d) and t <= float(q.u):
			if q.has("mv"):
				pass
			elif q.has("b"):
				pin(d, "foot " + k, (q.b as Vector3) - g)
			else:
				var an: float = c1(q.get("p", [[0.0, 0.0]]), t)
				d["c" + k] = "heel" if an > 0.01 else ("ball" if an < -0.01 else "flat")
		d["f" + k] = (r[0] as Vector3) - g
		d["f" + k + "B"] = r[1]
		return

## Knee direction from foot and hips that never flips when the toe hangs straight down.
static func kbase(d: Dictionary, k: String) -> Vector3:
	var f: Vector3 = (d["f" + k + "B"] as Basis).x * Vector3(1, 1, 0)
	var x: Vector3 = (d.pB as Basis).x
	return (f * 0.65 if f.dot(x) > 0.0 else f * 0.65 - x * f.dot(x) * 0.65) + x * 0.35

## Wall plant: ball at b on a wall whose outward normal is n, toes along up; a = heel off the wall (rad).
static func wallb(n: Vector3, up: Vector3, a: float) -> Basis:
	return bas(up * cos(a) - n * sin(a), n * cos(a) + up * sin(a))

## A hand as a list of holds: {a: from, b: to, h: "rifle" or a held item in the world, arc: Vector3 bulge of the move after it}; "in": "chest" = item in the chest's frame, "body" = body space.
static func hands(d: Dictionary, k: String, hs: Array, t: float, g := Vector3.ZERO, pinit := true) -> void:
	var get := func(e: Dictionary) -> Dictionary:
		if e.h is String:
			return R.grip(d, e.h, k)
		var i: Dictionary = (e.h as Dictionary).duplicate()
		if e.get("in", "") == "chest":
			var F: Dictionary = R.frames(d).chest
			i.p = B.bp(F, i.p)
			i.x = B.bd(F, i.x)
			i.z = B.bd(F, i.z)
		elif e.get("in", "") == "":
			i.p = (i.p as Vector3) - g
		return i
	for n in hs.size():
		var e: Dictionary = hs[n]
		if t <= float(e.b) or n == hs.size() - 1:
			if t >= float(e.a) or n == 0:
				d[k + "h"] = e.h if e.h is String else get.call(e)
				if pinit and not e.h is String and e.get("in", "") == "":
					pin(d, "hand " + k, e.get("pin", e.h.p) - g)
			else:
				var e0: Dictionary = hs[n - 1]
				var s := R.ss(float(e0.b), float(e.a), t)
				var i := R.mix_item(get.call(e0), get.call(e), s)
				i.p = (i.p as Vector3) + (e0.get("arc", Vector3.ZERO) as Vector3) * sin(PI * s)
				d[k + "h"] = i
				clamp_hand(d, k)
			return

## Any pose as plain points and bases, its root and angles worked in. Poses in this form can be blended with blend(), whatever clip they come from.
static func solid(p0: Dictionary, shift := Vector3.ZERO) -> Dictionary:
	var X: Transform3D = p0.get("root", Transform3D.IDENTITY)
	X.origin += shift
	var f := R.frames(p0)
	var p := R.full(p0)
	var o := {"pel": X * (p.pel as Vector3), "pB": X.basis * basf(f.pelvis), "cB": X.basis * basf(f.chest), "hB": X.basis * basf(f.head), "hoff": X.basis * (p.hoff as Vector3), "rp": X * (p.rp as Vector3), "rd": X.basis * (p.rd as Vector3).normalized(), "ru": X.basis * (p.ru as Vector3), "lgrip": p.lgrip, "polel": X.basis * (p.polel as Vector3), "poler": X.basis * (p.poler as Vector3)}
	for k in ["l", "r"]:
		var a := fget(p, k)
		o["f" + k] = X * (a[0] as Vector3)
		o["f" + k + "B"] = X.basis * (a[1] as Basis)
		o["k" + k] = X.basis * (f["kd_" + k] as Vector3).normalized()
		if p.get("c" + k, "") != "":
			o["c" + k] = p["c" + k]
	return o

static func blend(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	if w <= 0.0 or w >= 1.0:
		return (a if w <= 0.0 else b).duplicate()
	var o := {}
	for k: String in a:
		if not b.has(k):
			continue
		if a[k] is Basis:
			o[k] = (a[k] as Basis).orthonormalized().slerp((b[k] as Basis).orthonormalized(), w)
		elif a[k] is String:
			if a[k] == b[k]:
				o[k] = a[k]
		else:
			o[k] = lerp(a[k], b[k], w)
	var x: Vector3 = (o.rd as Vector3).normalized()
	o["rd"] = x
	o["ru"] = ((o.ru as Vector3) - x * (o.ru as Vector3).dot(x)).normalized()
	return o

## The whole pose moved by v (points only).
static func moved(d: Dictionary, v: Vector3) -> Dictionary:
	var o := d.duplicate()
	for k in ["pel", "fl", "fr", "rp"]:
		o[k] = (o[k] as Vector3) + v
	for k in ["lh", "rh"]:
		if o.get(k) is Dictionary:
			o[k] = (o[k] as Dictionary).duplicate()
			o[k].p = (o[k].p as Vector3) + v
	var q := {}
	for n in o.get("pins", {}):
		q[n] = (o.pins[n] as Vector3) + v
	o["pins"] = q
	return o

## Rifle held as in pose p0, carried over to this chest.
static func gun_like(d: Dictionary, p0: Dictionary) -> void:
	var a: Dictionary = R.frames(p0).chest
	var b: Dictionary = R.frames(d).chest
	var Q := basf(b) * basf(a).inverse()
	d["rp"] = B.bp(b, Vector3.ZERO) + Q * ((p0.rp as Vector3) - B.bp(a, Vector3.ZERO))
	d["rd"] = Q * (p0.rd as Vector3).normalized()
	d["ru"] = Q * (p0.ru as Vector3)

## Everything above z = lift is drawn through root, so a pose on a ledge is the plain pose plus a height.
static func raise(d: Dictionary, h: float) -> void:
	if h == 0.0:
		return
	var v := Vector3(0, 0, h)
	for k in ["pel", "fl", "fr", "rp"]:
		if d.has(k):
			d[k] = (d[k] as Vector3) - v
	for k in ["lh", "rh"]:
		if d.get(k) is Dictionary:
			d[k] = (d[k] as Dictionary).duplicate()
			d[k].p = (d[k].p as Vector3) - v
	var q := {}
	for n in d.get("pins", {}):
		q[n] = (d.pins[n] as Vector3) - v
	if not q.is_empty():
		d["pins"] = q
	d["root"] = Transform3D(Basis.IDENTITY, v)

static func rod(S: Array, T: Dictionary, a: Vector3, b: Vector3, r: float, rp := R.STEEL, n := 8) -> void:
	R.M.cyl(R.M.part(S, 0), T, (a + b) * 0.5, b - a, r, a.distance_to(b) * 0.5, n, rp, {"edge": false})

static func hsh(i: float) -> float:
	return fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)

# ---------------------------------------------------------------- water. Three flat translucent sheets: the deeper a part is, the more sheets lie over it.
const W_TOP := Color(0.25, 0.37, 0.36, 0.52)
const W_DEEP := Color(0.09, 0.16, 0.17, 0.60)

## The renderer paints translucent patches in order of their mean depth. A zero-width spike of h metres at the first corner moves that mean without drawing anything.
static func shore(y: float) -> float:      # how far the water's edge runs in and out
	return 0.10 * sin(y * 1.3 + 0.6) + 0.05 * sin(y * 3.1) + 0.02 * sin(y * 7.3)

static func sheet(pt: Dictionary, z: float, r: float, col: Color, h: float, sl := 0.0) -> void:
	var x1 := r if sl <= 0.0 else z / sl
	if x1 <= 0.5 - r:
		return
	var a := Vector3(-r, -r, z + sl * r)
	var w := PackedVector3Array([a, a + Vector3(0, 0, h), a])
	if x1 >= r - 0.5:
		x1 = r
		w.append_array(PackedVector3Array([Vector3(x1, -r, z - sl * x1), Vector3(x1, r, z - sl * x1)]))
	else:
		for i in 61:
			var y := -r + 2.0 * r * i / 60.0
			var x := x1 + shore(y)
			w.append(Vector3(x, y, z - sl * x))
	w.append(Vector3(-r, r, z + sl * r))
	pt.dec.append({"k": "poly", "w": w, "col": col, "n": Vector3.ZERO})

static func wline(pt: Dictionary, a: Vector3, b: Vector3, w: float, col: Color) -> void:   # flat stroke lying on the water
	var n := (b - a).cross(Vector3(0, 0, 1)).normalized() * w * 0.5
	var m := (a + b) * 0.5
	pt.dec.append({"k": "poly", "w": PackedVector3Array([a, m + n, b, m - n]), "col": col, "n": Vector3.ZERO})

## z = height of the surface, g = metres travelled, t / lp = time and loop length (drift closes over lp). P = pattern length: ground covered in one loop / a whole number.
static func water(S: Array, z: float, g := Vector2.ZERO, t := 0.0, lp := 0.0, P := 4.0, r := 9.0, al := 0.8, murk := 0.0, sl := 0.0, lite := false) -> void:      # al = how much the surface moves, murk = extra cover just under it, sl = the bed rises by this per metre of x (the sheet then ends at the shore)
	var pt := R.M.part(S, 0)
	if sl > 0.0:      # toward a shore: many thin layers, so the bottom comes up softly
		for i in 6:
			sheet(pt, z - 0.72 + 0.12 * i, r, Color(W_DEEP.r, W_DEEP.g, W_DEEP.b, 0.27), -320.0 + 14.0 * i, sl)
		sheet(pt, z, r, Color(W_TOP.r, W_TOP.g, W_TOP.b, 0.63), -220.0, sl)
	elif lite:      # clear shallow light: a body just under the surface stays easy to read
		sheet(pt, z - 0.62, r, Color(0.17, 0.29, 0.30, 0.55), -300.0)
		sheet(pt, z - 0.30, r, Color(0.21, 0.35, 0.36, 0.38), -260.0)
		sheet(pt, z, r, Color(0.36, 0.54, 0.53, 0.40), -220.0)
	else:
		sheet(pt, z - 0.55, r, W_DEEP, -300.0)
		sheet(pt, z - 0.22, r, W_DEEP, -260.0)
		if murk > 0.0:
			sheet(pt, z - 0.05, r, Color(W_DEEP.r, W_DEEP.g, W_DEEP.b, murk), -240.0)
		sheet(pt, z, r, W_TOP, -220.0)
	var ph := TAU * t / lp if lp > 0.0 else t * 1.5
	var N := 26
	for i in N:      # short wavelets fixed in the world
		var x0 := hsh(i) * P
		var y0 := (hsh(i + 50.0) - 0.5) * 8.0
		var a := (hsh(i + 90.0) - 0.5) * 0.35 + 1.45
		var l := 0.10 + 0.22 * hsh(i + 130.0)
		var br := 0.5 + 0.5 * sin(ph + TAU * hsh(i + 170.0))
		for n in range(-3, 4):
			var x := fposmod(x0 - g.x, P) + n * P
			if absf(x) > 6.0:
				continue
			if z - sl * (x + 0.1) < 0.02:
				continue
			var c := Vector3(x + 0.03 * sin(ph + i), y0 - g.y, z - sl * x + 0.004)
			var u := Vector3(cos(a), sin(a), 0) * l * (0.6 + 0.4 * br)
			var bow := Vector3(0.05 * l, 0, 0)      # a slight crescent
			var col := Color(0.56, 0.72, 0.71, (0.10 + 0.17 * br) * al) if i % 3 else Color(0.05, 0.10, 0.11, (0.12 + 0.14 * br) * al)
			wline(pt, c - u - bow, c, 0.034, col)
			wline(pt, c, c + u - bow, 0.034, col)

## Rings that run out from c: age d s.
static func ring(S: Array, c: Vector3, d: float, r0 := 0.10, v := 0.55, life := 1.2, al := 0.5, sq := 1.0, sl := 0.0) -> void:
	if d < 0.0 or d > life:
		return
	var pt := R.M.part(S, 0)
	var g := d / life
	var r := r0 + v * d
	var n := 28
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := c + Vector3(cos(a) * r, sin(a) * r * sq, 0.006 - sl * cos(a) * r)
		var q := c + Vector3(cos(b) * r, sin(b) * r * sq, 0.006 - sl * cos(b) * r)
		wline(pt, p, q, 0.028 * (1.0 - 0.4 * g) + 0.01, Color(0.66, 0.80, 0.80, al * (1.0 - g) * minf(1.0, d * 8.0) * (0.8 + 0.2 * hsh(i))))

## Water streaming off a body that comes up: pts = [[group, local point], ...], pose_at(t) -> pose, tz = first moment to look for each point leaving the water at height z.
static func stream(S: Array, T: Dictionary, pts: Array, pose_at: Callable, t: float, t0: float, level, run := 1.5) -> void:      # level: height, or a Callable(time) -> height
	var zf := func(u: float) -> float: return level.call(u) if level is Callable else float(level)
	var z: float = zf.call(t)
	var pt := R.M.part(S, 8)
	var cache := {}
	var at := func(q: Array, u: float) -> Vector3:
		var key := int(round(u / 0.04))
		if not cache.has(key):
			cache[key] = R.frames(pose_at.call(key * 0.04))
		return B.bp(cache[key][q[0]], q[1])
	for i in pts.size():
		var q: Array = pts[i]
		var te := t0
		while te < t and (at.call(q, te) as Vector3).z < float(zf.call(te)) + 0.03:
			te += 0.04
		if te >= t:
			continue
		var age := t - te
		if age < run:        # an unbroken trickle that thins out from the top
			var a: Vector3 = at.call(q, t)
			var w := 1.0 - age / run
			var h := (a.z - z) * (0.35 + 0.65 * w)
			for s: float in [0.0, 0.006]:
				R.M.dline(pt, T, a + Vector3(s, s, 0), a + Vector3(s, s, -h), Color(0.74, 0.86, 0.88, 0.62 * w))
		for j in 12:
			var ts := te + 0.10 + j * 0.085 * (1.0 + 0.09 * j) + 0.05 * hsh(i * 13.0 + j)
			if ts < t and t - ts < 0.7:
				drop(S, T, at.call(q, ts), t - ts, z, Vector3(0.10 * (hsh(i + j * 7.0) - 0.5), 0.10 * (hsh(i * 3.0 + j) - 0.5), 0))

## Water running off: drops fall from p at age d.
static func drop(S: Array, T: Dictionary, p: Vector3, d: float, z: float, v := Vector3.ZERO) -> void:
	if d < 0.0:
		return
	var q := p + v * d - Vector3(0, 0, 4.905 * d * d)
	if q.z < z:
		return
	var pt := R.M.part(S, 8)
	R.M.dline(pt, T, q + Vector3(0, 0, 0.02 + 0.05 * d), q, Color(0.72, 0.84, 0.86, 0.80))
