extends RefCounted
## SHOT DOWN. Low run with twelve aboard; a missile gets through the flares and bursts on the front right thruster. The ship is thrown at the dead corner, two drop pods are let go to save weight, the three
## good thrusters fight it all the way down. It hits with 5 m/s of sink and 19 m/s of way on, folds its legs, loses pods, launcher and the dead thruster, ploughs in sideways and stops leaning over.
## Silence. The rear door is blown off its hinge and the robots come out, two aiming at once; one has lost an arm, one is dragged, one climbs through the torn side. They hold a ring round the wreck. One-shot.
## The fall is one simulated body (fall()), every torn part another (loose()). World metres, travel along +x; ground() is the camera.
## REUSE  C.wreck(S, T, {opts})  draws the crashed ship at rest: see there.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const M = R.M
const K = preload("../veh_kit.gd")
const V = preload("../victims.gd")
const Q = preload("squad_patrol.gd")
const FX = preload("../ship_fx.gd")
const D = preload("../dropship2.gd")
const Z := Vector3(0, 0, 1)
const LEN := 22.0
const T_HIT := 1.9
const T_GEAR := 3.6                 # the gear goes down to break the fall; the front right leg is jammed
const TEAR := 1.25                  # how long the dead thruster is dragged before it breaks off
const T_DOOR := 9.75                # the door is blown

static func info() -> Dictionary:
	return {"title": "Dropship: shot down", "len": LEN, "loop": false, "cw": 460, "ch": 300, "px": 0.5, "py": 0.70, "views": [315, 0], "K": 4}

static func hs(i: float, k: float) -> float:
	return fposmod(sin(i * 12.9898 + k * 78.233) * 43758.5453, 1.0)

# ================================================================ how it falls: keyed attitude in the air, lift integrated, then a rigid body that ploughs through soil
const MC := Vector3(0.3, 0.0, 4.9)      # centre of mass, ship frame
const SDT := 1.0 / 240.0
# attitude after the hit [seconds since, bank, nose, yaw] in degrees: thrown at the dead corner, caught, over-corrected, lost again
const ATT := [[0.0, 0.0, -3.0, 0.0], [0.10, 1.5, 1.0, 3.0], [0.75, 23.0, -9.5, 24.0], [1.55, 9.0, -2.5, 15.0], [2.35, 20.0, -8.0, -4.0], [2.90, 12.0, -2.0, -19.0], [3.45, 13.0, 1.0, -25.0], [4.2, 14.0, 2.0, -31.0]]
const LIFT := [[0.0, 0.80], [0.30, 0.70], [0.9, 0.89], [1.7, 1.02], [2.3, 0.90], [2.9, 0.86], [3.4, 0.97], [4.2, 1.0]]      # share of the weight the three good thrusters carry
# contact: name, point in the ship frame, soil stiffness, ploughing, friction
const PTS := [["eng0", Vector3(7.7, 5.9, 2.70), 7.0, 6.5, 0.60], ["eng1", Vector3(7.7, -5.8, 2.75), 7.0, 0.5, 0.35], ["eng2", Vector3(-7.7, 5.8, 3.90), 9.0, 0.3, 0.30], ["eng3", Vector3(-7.7, -5.8, 2.70), 9.0, 0.3, 0.30],
	["foreR0", Vector3(4.9, 1.6, 2.1), 9.0, 0.8, 0.37], ["foreL0", Vector3(4.9, -1.6, 2.1), 9.0, 0.5, 0.35], ["foreR1", Vector3(8.9, 1.6, 1.95), 9.0, 0.8, 0.37], ["foreL1", Vector3(8.9, -1.6, 1.95), 9.0, 0.5, 0.35], ["flR", Vector3(6.5, 2.6, 3.2), 9.0, 1.2, 0.36], ["flL", Vector3(6.5, -2.6, 3.2), 9.0, 0.5, 0.3], ["nose", Vector3(12.6, 0.2, 2.40), 9.0, 0.6, 0.30],
	["spR0", Vector3(-5.6, 2.8, 3.15), 14.0, 0.4, 0.32], ["spR1", Vector3(-9.2, 2.6, 2.98), 14.0, 0.4, 0.32], ["spL0", Vector3(-5.6, -2.8, 2.95), 14.0, 0.3, 0.30], ["spL1", Vector3(-9.2, -2.6, 2.98), 14.0, 0.3, 0.30],
	["leg1", Vector3(6.3, -3.5, 0.0), 3.2, 0.3, 0.35], ["leg2", Vector3(-5.7, 3.6, 0.0), 3.2, 0.3, 0.35], ["leg3", Vector3(-5.7, -3.6, 0.0), 3.2, 0.3, 0.35]]
static var tr: Array = []           # ship transforms from T_HIT on, 240 a second
static var ev := {}                 # name -> time of first contact; "off0" = the dead thruster tears off

static func att(d: float) -> Basis:
	var a := Q.ch(ATT, d)
	return Basis(Z, deg_to_rad(a[2])) * Basis(Vector3(0, 1, 0), -deg_to_rad(a[1])) * Basis(Vector3(1, 0, 0), -deg_to_rad(a[0]))

static func fly_in(t: float) -> Dictionary:
	return FX.fly(FX.path("shootdown", [[-3.0, -26.0 * 3.0, 1.0, 8.9, 0.0], [0.0, 0.0, 0.0, 8.8, 0.0], [0.9, 23.0, -1.2, 8.7, -2.0], [T_HIT, 48.0, 0.0, 8.9, 0.0], [3.5, 88.0, 0.5, 8.9, 0.0]], 4.0, {"in": true, "out": true, "bob": 0.0}), t)

static func fall() -> void:
	if not tr.is_empty():
		return
	var X0: Transform3D = fly_in(T_HIT).X
	var Xa: Transform3D = fly_in(T_HIT - 0.02).X
	var fix := att(0.0).inverse() * X0.basis      # keys start where the flight ends
	var o := X0 * MC
	var v := (o - Xa * MC) / 0.02
	var b := X0.basis
	var w := Vector3.ZERO
	var ii := Vector3(1.0 / 30.0, 1.0 / 62.0, 1.0 / 62.0)
	var air := true
	var gone := {}
	var peak := {}
	for n in int((LEN - T_HIT + 0.1) / SDT):
		var d := n * SDT
		var t := T_HIT + d
		tr.append(Transform3D(b, o - b * MC))
		if air:
			var nb := (att(d + SDT) * Basis.IDENTITY.slerp(fix, 1.0 - R.ss(0.0, 0.6, d))).orthonormalized()
			var dq := att(d + 0.02) * att(d - 0.02).inverse()
			w = Vector3(dq.y.z - dq.z.y, dq.z.x - dq.x.z, dq.x.y - dq.y.x) * 0.5 / 0.04
			var L := Q.c1(LIFT, d) * 9.81
			var a := b.z * L - Z * 9.81
			a -= Vector3(v.x, v.y * 1.6, 0) * 0.115      # drag
			v += a * SDT
			o += v * SDT
			b = nb
		var F := Vector3.ZERO
		var W := Vector3.ZERO
		var hit := false
		for q: Array in PTS:
			var nm: String = q[0]
			if gone.has(nm):
				continue
			if nm.begins_with("leg") and t < T_GEAR + 0.75:
				continue
			var r := b * ((q[1] as Vector3) - MC)
			var dep := -(o.z + r.z)
			if dep <= 0.0:
				continue
			hit = true
			if not ev.has(nm):
				ev[nm] = t
			var vp := v + w.cross(r)
			peak[nm] = maxf(peak.get(nm, 0.0), dep)
			var fn := float(q[2]) * dep
			if vp.z > 0.0 or dep < float(peak[nm]) - 0.04:      # soil does not spring back
				fn *= clampf(1.0 - (float(peak[nm]) - dep) * 5.0, 0.0, 1.0)
			fn = maxf(0.0, fn - 2.6 * minf(0.0, vp.z) * minf(1.0, dep * 5.0) - 0.5 * maxf(0.0, vp.z) * minf(1.0, dep * 5.0))
			if nm.begins_with("leg"):
				fn = minf(fn, 3.2 if dep < 0.6 else (1.55 if nm == "leg3" else 2.0))
			var h := Vector3(vp.x, vp.y, 0)
			var f := Z * fn
			f -= h.normalized() * (float(q[4]) * fn + float(q[3]) * minf(dep, 1.2)) * minf(1.0, h.length() / 0.35)
			F += f
			W += r.cross(f)
			if nm.begins_with("leg") and dep > (0.95 if nm != "leg3" else 9.0):
				gone[nm] = t
				ev[nm + "_f"] = t
			if nm == "eng0" and t > float(ev[nm]) + TEAR:
				gone[nm] = t
				ev["off0"] = t
		if air and hit:
			air = false
			ev["touch"] = t
		if not air:
			var thr := Q.c1(LIFT, d) * 9.81 * (1.0 - R.ss(0.05, 0.8, t - float(ev.touch))) * 0.8
			v += (F - Z * 9.81 + b.z * thr) * SDT
			w += b * ((b.transposed() * W) * ii) * SDT
			w *= 1.0 - 0.25 * SDT
			var slow := R.ss(0.5, 0.0, v.length() + 4.0 * w.length()) if hit else 0.0
			v *= 1.0 - slow * 5.0 * SDT
			w *= 1.0 - slow * 5.0 * SDT
			o += v * SDT
			if w.length() > 1e-7:
				b = (Basis(w.normalized(), w.length() * SDT) * b).orthonormalized()
			if not ev.has("stop") and v.length() < 0.12 and w.length() < 0.03:
				ev["stop"] = t
			if ev.has("stop"):      # settled: the last creep dies out
				v *= 1.0 - 2.5 * SDT
				w *= 1.0 - 2.5 * SDT
				if t > float(ev.stop) + 1.2:
					for j in int((LEN + 0.1 - t) / SDT) + 2:
						tr.append(tr[-1])
					break

static func shipX(t: float) -> Transform3D:
	if t < T_HIT:
		return fly_in(t).X
	fall()
	var f := clampf((t - T_HIT) / SDT, 0.0, tr.size() - 1.001)
	var a: Transform3D = tr[int(f)]
	var b: Transform3D = tr[int(f) + 1]
	return a if a == b else a.interpolate_with(b, f - int(f))

# ================================================================ damage: cutting, burning, tearing metal (ship frame, metres)
static var BURN := B.ramp([[8, 7, 7], [15, 13, 12], [24, 21, 19], [36, 31, 28], [54, 46, 41], [92, 80, 72]])      # charred armour
static var RAW := B.ramp([[40, 36, 34], [66, 62, 60], [92, 89, 88], [122, 120, 120], [150, 149, 150], [205, 204, 206]])      # torn edge, bare metal

static func _split2(w: PackedVector3Array, F: Transform3D, a: Vector2, b: Vector2) -> Array:      # [outside the line a-b, inside (left of it)]
	var n := Vector2(a.y - b.y, b.x - a.x)
	var ds := PackedFloat32Array()
	var lo := false
	var hi := false
	for v in w:
		var q := F * v
		var d := (Vector2(q.x, q.y) - a).dot(n)
		ds.append(d)
		lo = lo or d < -1e-5
		hi = hi or d > 1e-5
	if not lo:
		return [PackedVector3Array(), w]
	if not hi:
		return [w, PackedVector3Array()]
	var o := PackedVector3Array()
	var i := PackedVector3Array()
	for k in w.size():
		var j := (k + 1) % w.size()
		if ds[k] >= 0.0:
			i.append(w[k])
		if ds[k] <= 0.0:
			o.append(w[k])
		if (ds[k] > 0.0 and ds[j] < 0.0) or (ds[k] < 0.0 and ds[j] > 0.0):
			var m := w[k].lerp(w[j], ds[k] / (ds[k] - ds[j]))
			i.append(m)
			o.append(m)
	return [o, i]

static func _less(w: PackedVector3Array, F: Transform3D, hole: Array) -> Array:      # what is left of a polygon: [] = nothing lost, else [pieces]
	var out: Array = []
	var rest := w
	for k in hole.size():
		var q := _split2(rest, F, hole[k], hole[(k + 1) % hole.size()])
		if (q[0] as PackedVector3Array).size() >= 3:
			out.append(q[0])
		rest = q[1]
		if rest.size() < 3:
			return []
	return [out]

## Cuts a convex hole (anticlockwise, in the u-v plane of F) out of everything whose middle lies at w0 .. w1 along F's third axis.
static func bite(S: Array, F: Transform3D, hole: Array, w0: float, w1: float) -> void:
	for p: Dictionary in S:
		var fs: Array = []
		for f: Dictionary in p.f:
			var h := (F * (f.c as Vector3)).z
			var r: Array = _less(f.w, F, hole) if h > w0 and h < w1 else []
			if r.is_empty():
				fs.append(f)
				continue
			for w: PackedVector3Array in r[0]:
				var g := f.duplicate()
				g.w = w
				var c := Vector3.ZERO
				for v in w:
					c += v
				g.c = c / w.size()
				fs.append(g)
		p.f = fs
		var ds: Array = []
		for d: Dictionary in p.dec:
			if d.has("w"):
				var h := (F * (d.w[0] as Vector3)).z
				var r: Array = _less(d.w, F, hole) if h > w0 and h < w1 else []
				if r.is_empty():
					ds.append(d)
				else:
					for w: PackedVector3Array in r[0]:
						var g := d.duplicate()
						g.w = w
						ds.append(g)
				continue
			var m: Vector3 = F * ((d.a as Vector3) if not d.has("b") else ((d.a as Vector3) + (d.b as Vector3)) * 0.5)
			var ins: bool = m.z > w0 and m.z < w1
			for k in hole.size():
				var a: Vector2 = hole[k]
				var b: Vector2 = hole[(k + 1) % hole.size()]
				ins = ins and (Vector2(m.x, m.y) - a).dot(Vector2(a.y - b.y, b.x - a.x)) > 0.0
			if not ins:
				ds.append(d)
		p.dec = ds
	_sums(S)

static func _sums(S: Array) -> void:
	for p: Dictionary in S:
		p.sum = Vector3.ZERO
		p.n = p.f.size()
		for f in p.f:
			p.sum += f.c

static func keep(S: Array, test: Callable) -> Array:      # takes out what fails the test and returns it as a scene of its own
	var out: Array = []
	for p: Dictionary in S:
		var q := M.part(out, p.layer, p.bias)
		for k in ["f", "dec"]:
			var a: Array = []
			for f: Dictionary in p[k]:
				var c: Vector3
				if f.has("c"):
					c = f.c
				elif f.has("w"):
					c = Vector3.ZERO
					for v in f.w:
						c += v / f.w.size()
				else:
					c = f.a if not f.has("b") else ((f.a as Vector3) + (f.b as Vector3)) * 0.5
				if test.call(c):
					a.append(f)
				else:
					q[k].append(f)
			p[k] = a
	_sums(S)
	_sums(out)
	return out

## Burnt round c: black near it, patchy further out; lights near it are dead.
static func soot(S: Array, c: Vector3, r: float, seed := 0.0) -> void:
	var n := 0
	for p: Dictionary in S:
		for f: Dictionary in p.f:
			n += 1
			var d := (f.c as Vector3).distance_to(c) / r
			if d < 1.0 and hs(n, seed) > pow(d, 2.2):
				f.rp = BURN
				f.team = false
		for f: Dictionary in p.dec:
			var a: Vector3 = f.w[0] if f.has("w") else f.a
			var d := a.distance_to(c) / r
			if d < 1.0:
				var col: Color = f.col
				if col.r > col.g * 1.6 and d < 0.85:
					f.col = Color(0.05, 0.04, 0.04, col.a if col.a > 0.9 else 0.0)
				else:
					f.col = col.lerp(Color(0.05, 0.045, 0.04, col.a), 0.75 * (1.0 - d * d))
				f.team = false

## Torn lips along an open line of points: each a bent tongue of skin with a bright raw edge. out = the way they bend.
static func lips(S: Array, T: Dictionary, line: Array, out: Vector3, len_: float, seed := 0.0, rp: Array = []) -> void:
	var pt := M.part(S, 1)
	var c := Vector3.ZERO
	for v: Vector3 in line:
		c += v / line.size()
	for i in line.size() - 1:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var m := maxi(1, int(round(a.distance_to(b) / 0.42)))
		for j in m:
			var h := hs(i * 7.0 + j, seed)
			var p := a.lerp(b, (j + 0.02) / m)
			var q := a.lerp(b, (j + 0.98) / m)
			var away := ((p + q) * 0.5 - c).normalized()
			var l := len_ * (0.35 + 0.9 * h)
			var mid := (p + q) * 0.5 + out * l * 0.55 + away * l * 0.10
			var tip := p.lerp(q, 0.25 + 0.5 * hs(j, seed + i)) + out * l + away * l * (0.35 + 0.5 * h)
			for e: float in [-1.0, 1.0]:      # both sides show
				var o := out.cross(q - p).normalized() * 0.012 * e
				M.face(pt, T, [p + o, q + o, mid.lerp(q, 0.3) + o, mid.lerp(p, 0.3) + o], mid - o * 40.0, rp if not rp.is_empty() else D.PY)
				M.face(pt, T, [mid.lerp(p, 0.3) + o, mid.lerp(q, 0.3) + o, tip + o], mid - o * 40.0, rp if not rp.is_empty() else D.PY, {"dt": 1})
			M.dline(pt, T, mid.lerp(p, 0.3), tip, Color8(150, 146, 144))
			M.dline(pt, T, mid.lerp(q, 0.3), tip, Color8(112, 108, 106))

# ---------------------------------------------------------------- the damaged pieces, each built once
const E0 := Vector3(7.7, 5.81, 0.0)      # axis of the front right thruster
const WA := deg_to_rad(66.0)             # where the missile opened it, seen from its axis
const GASH := [Vector2(-5.20, 3.95), Vector2(-4.80, 3.62), Vector2(-3.30, 3.64), Vector2(-2.75, 4.20), Vector2(-2.70, 5.30), Vector2(-3.55, 5.74), Vector2(-4.85, 5.62), Vector2(-5.35, 4.85)]      # hole in the right wall, x and z
const RIP := [Vector2(-3.20, 4.38), Vector2(-1.90, 4.52), Vector2(-0.75, 4.95), Vector2(-1.55, 5.45), Vector2(-3.20, 5.60)]      # a rip that runs forward from it, over the tubes

static func _rim(c: Vector3) -> bool:      # part of the missile drum on the outer rim
	return Vector2(c.y - 8.13, c.z - 4.80).length() < 0.80 and absf(c.x - 7.7) < 2.9 and Vector2(c.x - 7.7, c.y - 5.81).length() > 2.02

static func eng0_make(S: Array, T: Dictionary) -> void:
	D.thruster(S, T, D.ENG[0][0], D.ENG[0][1], 0.0, 0.0)
	D._grow(S, 0)
	keep(S, func(c: Vector3) -> bool: return not _rim(c))
	var u := Vector3(-sin(WA), cos(WA), 0)
	var n := Vector3(cos(WA), sin(WA), 0)
	var F := Transform3D(Basis(Vector3(u.x, 0, n.x), Vector3(u.y, 0, n.y), Vector3(0, 1, 0)), Vector3(-u.dot(E0), 0, -n.dot(E0)))      # u along the drum, v up, w out from the axis
	bite(S, F, [Vector2(-1.25, 4.05), Vector2(-0.35, 3.62), Vector2(0.75, 3.85), Vector2(1.35, 4.55), Vector2(1.55, 5.95), Vector2(-1.50, 5.95), Vector2(-1.55, 4.75)], 0.25, 3.6)
	bite(S, F, [Vector2(0.9, 4.0), Vector2(1.95, 4.35), Vector2(1.90, 4.75), Vector2(1.1, 4.9)], 0.25, 3.6)
	var G := Transform3D(Basis(Vector3(u.x, n.x, 0), Vector3(u.y, n.y, 0), Vector3(0, 0, 1)), Vector3(-u.dot(E0), -n.dot(E0), 0))      # from above: the slats
	bite(S, G, [Vector2(-1.95, 0.55), Vector2(-0.75, 0.10), Vector2(0.15, -0.55), Vector2(0.70, 0.25), Vector2(1.95, 0.75), Vector2(1.6, 2.3), Vector2(-1.6, 2.3)], 4.95, 5.75)
	var pt := M.part(S, 1)      # what shows inside: burnt lining, glowing blades, pipes
	K.ring(pt, T, E0, Z, 1.88, 3.66, 1.88, 4.86, BURN, true, 24)
	K.ring(pt, T, E0, Z, 1.30, 3.60, 0.62, 5.05, K.SC, false, 12)
	for i in 9:
		var a := WA - 1.3 + 0.33 * i
		var d := Vector3(cos(a), sin(a), 0)
		var l := 0.45 + 0.75 * hs(i, 3.0)
		B.rod(pt, T, E0 + d * 0.6 + Z * (4.2 + 0.5 * hs(i, 4.0)), E0 + d * (1.0 + l) + Z * (4.1 + 0.9 * hs(i, 5.0)), 0.035 + 0.03 * hs(i, 6.0), K.SC if i % 2 == 0 else B.FR, 5)
	for i in 4:
		var a := WA - 0.8 + 0.5 * i
		var d := Vector3(cos(a), sin(a), 0)
		B.cable(pt, T, [E0 + d * 1.3 + Z * 4.6, E0 + d * 1.9 + Z * (4.4 - 0.2 * (i % 2)), E0 + d * (2.1 + 0.2 * hs(i, 8.0)) + Z * (3.75 - 0.3 * hs(i, 9.0))], 0.03, B.CB, 3)
	var arc := func(a0: float, a1: float, z0: float, z1: float, k: int) -> Array:
		var o: Array = []
		for i in k + 1:
			var s := float(i) / k
			var x := lerpf(a0, a1, s)
			var r := sqrt(maxf(0.0, 2.1 * 2.1 - x * x))
			o.append(E0 + u * x + n * r + Z * lerpf(z0, z1, s))
		return o
	lips(S, T, arc.call(-1.25, -0.35, 4.05, 3.62, 2), n, 0.55, 1.0, BURN)
	lips(S, T, arc.call(-0.35, 0.90, 3.62, 3.90, 3), n, 0.62, 2.0, BURN)
	lips(S, T, arc.call(1.50, 1.90, 4.85, 4.75, 1), n, 0.40, 3.0, BURN)
	lips(S, T, arc.call(-1.50, -1.52, 5.4, 4.6, 2), (n - u * 0.8).normalized(), 0.60, 4.0, BURN)
	lips(S, T, arc.call(1.52, 1.40, 5.5, 4.9, 2), (n + u * 0.8).normalized(), 0.60, 5.0, BURN)
	soot(S, E0 + n * 1.6 + Z * 4.8, 3.6, 6.0)

static func eng0() -> Array:
	return FX._piece("c_eng0", [0.0], false, func(S: Array) -> void: eng0_make(S, M.pose(Vector2.ZERO, 0.0)))

static func hull(stage: int) -> Array:      # 0 scorched by the hit, 1 right wall torn open as well
	return FX._piece("c_hull%d" % stage, [0.0], false, func(S: Array) -> void:
		var T := M.pose(Vector2.ZERO, 0.0)
		D.fore(S, T)
		for s: float in [-1.0, 1.0]:
			D.side(S, T, s)
			D.fin(S, T, s)
			D.wing_pod(S, T, s)
		D.roof(S, T)
		D.boom(S, T)
		D._grow(S, 0)
		soot(S, Vector3(7.3, 3.3, 4.6), 2.7, 11.0)
		if stage == 1:
			var F := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3.ZERO)      # x, z | y
			bite(S, F, GASH, 1.2, 3.4)
			bite(S, F, RIP, 1.2, 3.4)
			var at := func(q: Vector2) -> Vector3: return Vector3(q.x, lerpf(2.13, 1.85, (q.y - 3.4) / 2.41), q.y)
			var ln: Array = GASH.map(at)
			lips(S, T, [ln[5], ln[6], ln[7], ln[0]], Vector3(-0.35, 1, 0.1).normalized(), 0.50, 21.0)
			lips(S, T, [ln[0], ln[1], ln[2]], Vector3(0, 0.8, -0.6).normalized(), 0.32, 22.0)
			lips(S, T, [ln[3], ln[4], ln[5]], Vector3(0.5, 1, 0.2).normalized(), 0.55, 23.0)
			var rl: Array = RIP.map(at)
			lips(S, T, [rl[1], rl[2], rl[3]], Vector3(0.35, 1, -0.1).normalized(), 0.42, 24.0)
			lips(S, T, [(rl[0] as Vector3).lerp(rl[1], 0.35), rl[1]], Vector3(0, 1, -0.5).normalized(), 0.30, 26.0)
			lips(S, T, [rl[3], (rl[3] as Vector3).lerp(rl[4], 0.7)], Vector3(0, 1, 0.5).normalized(), 0.38, 27.0)
			var dk := M.part(S, 0)      # dark behind the rip
			M.face(dk, T, [Vector3(-3.0, 1.25, 4.2), Vector3(-0.5, 1.25, 4.2), Vector3(-0.5, 1.25, 5.7), Vector3(-3.0, 1.25, 5.7)], Vector3(-2, 0, 5), BURN, {"dt": -2})
			for x: float in [-2.45, -1.75, -1.10]:
				B.rod(dk, T, Vector3(x, 1.60, 4.2), Vector3(x + 0.05, 1.52, 5.7), 0.035, K.SC, 5)
			B.cable(dk, T, [Vector3(-2.9, 1.5, 5.1), Vector3(-2.0, 1.62, 4.85), Vector3(-1.0, 1.5, 5.1)], 0.03, B.CB, 3)
			var pt := M.part(S, 1)      # frames and pipes that hang out of the wall
			for q: Array in [[-3.55, 5.55, 0.9], [-4.35, 5.55, 0.62], [-4.95, 5.0, 0.45]]:
				B.rod(pt, T, Vector3(q[0], 1.88, q[1]), Vector3(float(q[0]) + 0.10, 2.12, float(q[1]) - float(q[2])), 0.030, B.ST, 5)
			B.cable(pt, T, [Vector3(-3.2, 1.9, 5.3), Vector3(-3.45, 2.15, 4.9), Vector3(-3.3, 2.2, 4.45)], 0.022, B.CB, 3)
			B.cable(pt, T, [Vector3(-4.6, 1.9, 5.45), Vector3(-4.5, 2.2, 5.05), Vector3(-4.75, 2.25, 4.6)], 0.022, B.CB, 3)
			soot(S, Vector3(-3.6, 2.2, 4.2), 2.3, 25.0))

static func cabin() -> Array:      # racks 6 and 7 went with the wall
	return FX._piece("c_cabin", [0.0], false, func(S: Array) -> void:
		D.cabin(S, M.pose(Vector2.ZERO, 0.0), 0.0)
		for i in [6, 7]:
			S[1 + i].f = []
			S[1 + i].dec = []
		soot(S, Vector3(-4.2, 0.9, 4.8), 2.6, 27.0))

static func leaf() -> Array:      # rear door, level, its rams torn off
	return FX._piece("c_leaf", [0.0], false, func(S: Array) -> void:
		D.door(S, M.pose(Vector2.ZERO, 0.0), 1.0, 0.0)
		D._grow(S, 0)
		keep(S, func(c: Vector3) -> bool: return c.z < 3.62)
		soot(S, Vector3(-9.0, -1.9, 3.4), 1.1, 31.0))

## The sill beam, broken off and sagged onto the leaf: the half-way step out of the cabin. Wreck frame.
static func step() -> Array:
	return FX._piece("c_step", [0.0], false, func(S: Array) -> void:
		var T := M.pose(Vector2.ZERO, 0.0)
		var pt := M.part(S, 1)
		var n := Vector3(-stepz(-8.0, 0.0) + stepz(-9.0, 0.0), -stepz(0.0, 1.0) + stepz(0.0, 0.0), 1.0).normalized()
		n.x = -(stepz(-8.0, 0.0) - stepz(-9.0, 0.0))
		n = n.normalized()
		var y0 := -0.92
		for i in 6:      # tread plates, two of them dished and lifted at the seam
			var y1 := y0 + 0.56
			var e := 0.05 * hs(i, 61.0)
			var q: Array = []
			for c: Vector2 in [Vector2(STEP0, y0 + 0.012), Vector2(STEP0, y1 - 0.012), Vector2(STEP1 - e, y1 - 0.012), Vector2(STEP1 - 0.05 + e, y0 + 0.012)]:
				q.append(Vector3(c.x, c.y, stepz(c.x, c.y)) - n * 0.05)
			B.plate(pt, T, q, n, 0.05, 0.02, D.PY if i % 3 else K.SC)
			y0 = y1
		var a := Vector3(STEP1 + 0.05, -0.90, stepz(STEP1, -0.90) - 0.05)      # the torn web under it, down to the leaf
		var b := Vector3(STEP1 + 0.05, 2.42, stepz(STEP1, 2.42) - 0.05)
		for i in 7:
			var u0 := i / 7.0
			var u1 := (i + 0.90) / 7.0
			var p := a.lerp(b, u0)
			var q := a.lerp(b, u1)
			var d := 0.30 + 0.35 * hs(i, 62.0)
			M.face(pt, T, [p, q, Vector3(q.x + 0.10, q.y, maxf(0.20, q.z - d)), Vector3(p.x + 0.07, p.y, maxf(0.20, p.z - d * 0.8))], Vector3(-5.0, 0.8, 0.5), BURN, {"dt": -1})
		for y: float in [-0.86, 2.38]:      # ends
			var z := stepz(STEP1, y) - 0.05
			for e: float in [-1.0, 1.0]:
				M.face(pt, T, [Vector3(STEP1 + 0.05, y, z), Vector3(STEP0, y, stepz(STEP0, y) - 0.05), Vector3(STEP0, y, 0.25), Vector3(STEP1 + 0.10, y, 0.25)], Vector3(-9.3, y - e, 0.5), BURN, {"dt": -1}))

static func raw_make(S: Array, name: String) -> void:
	var T := M.pose(Vector2.ZERO, 0.0)
	if name == "rim":
		var A: Array = []
		D.thruster(A, T, D.ENG[0][0], D.ENG[0][1], 0.0, 0.0)
		D._grow(A, 0)
		S.append_array(keep(A, func(c: Vector3) -> bool: return not _rim(c)))
		soot(S, Vector3(8.4, 8.1, 4.8), 2.4, 41.0)
	elif name == "launchR":
		D.launcher(S, T, 1.0, 0.0)
		D._grow(S, 0)
		keep(S, func(c: Vector3) -> bool: return c.y > 2.0)
	elif name == "launchL":
		D.launcher(S, T, -1.0, 0.0)
		D._grow(S, 0)
	elif name.begins_with("leg1"):
		var top := name == "leg1top"
		D.leg(S, T, 1, 1.0)
		D._grow(S, 0)
		keep(S, func(c: Vector3) -> bool: return (c.z >= 2.35) == top)
	else:
		D.draw_pod(S, T, int(name.right(1)), 0.0)

static func raw(name: String) -> Array:      # whole parts that come off, ship frame
	return FX._piece("c_" + name, [0.0], false, func(S: Array) -> void: raw_make(S, name))

# ================================================================ loose parts: every one a rigid body from the moment it comes off
## name, when, middle and half size of the box it moves as (ship frame), extra velocity and spin (ship frame), bounce, grip
static var bodies := {}

static func rigid(X: Transform3D, v: Vector3, w: Vector3, h: Vector3, e: float, mu: float) -> Array:      # box on soil, 120 steps a second, until it lies still
	var out: Array = [X]
	var dt := 1.0 / 120.0
	var ii := Vector3(3.0 / (h.y * h.y + h.z * h.z), 3.0 / (h.x * h.x + h.z * h.z), 3.0 / (h.x * h.x + h.y * h.y))
	var pts: Array = []
	for a in 8:      # round ends roll better than a box
		var an := TAU * (a + 0.5) / 8.0
		for x: float in [-1.0, 1.0]:
			pts.append(Vector3(h.x * x, h.y * 1.05 * cos(an), h.z * 1.05 * sin(an)))
	var o := X.origin
	var b := X.basis
	var still := 0
	for n in int(14.0 * 120.0):
		v.z -= 9.81 * dt
		var touch := 0
		for it in 3:
			for q: Vector3 in pts:
				var r := b * q
				if o.z + r.z > 0.0005:
					continue
				touch += 1
				var vp := v + w.cross(r)
				if vp.z >= 0.0:
					continue
				var a := r.cross(Z)
				var kn: float = 1.0 + (b * ((b.transposed() * a) * ii)).cross(r).z
				var j := -vp.z * (1.0 + (e if it == 0 and vp.z < -0.8 else 0.0)) / kn
				v += Z * j
				w += b * ((b.transposed() * (r.cross(Z * j))) * ii)
				vp = v + w.cross(r)
				var vt := Vector3(vp.x, vp.y, 0)
				if vt.length() > 0.0001:
					var u := vt.normalized()
					a = r.cross(u)
					var kt: float = 1.0 + (b * ((b.transposed() * a) * ii)).cross(r).dot(u)
					var f := -u * minf(mu * j, vt.length() / kt)
					v += f
					w += b * ((b.transposed() * (r.cross(f))) * ii)
		if touch > 0:
			v *= 0.982
			w *= 0.955
		o += v * dt
		if w.length() > 0.0001:
			b = (Basis(w.normalized(), w.length() * dt) * b).orthonormalized()
		var lo := 0.0
		for q: Vector3 in pts:
			lo = minf(lo, o.z + (b * q).z)
		o.z -= lo * 0.5
		out.append(Transform3D(b, o))
		still = still + 1 if v.length() < 0.10 and w.length() < 0.10 and touch > 0 else 0
		if still > 12:
			break
	return out

static func velo(p: Vector3, t: float) -> Vector3:      # world speed of a point of the ship
	return (shipX(t + 0.01) * p - shipX(t - 0.01) * p) / 0.02

static func shed(nm: String, t0: float, c: Vector3, h: Vector3, dv: Vector3, dw: Vector3, e := 0.25, mu := 0.55, carry := 1.0, pre := Transform3D.IDENTITY) -> void:
	var X := shipX(t0) * pre
	var A := Transform3D(X.basis, X * c)
	var xa := shipX(t0 - 0.01).basis
	var dq := shipX(t0 + 0.01).basis * xa.inverse()
	var w := Vector3(dq.y.z - dq.z.y, dq.z.x - dq.x.z, dq.x.y - dq.y.x) * 0.5 / 0.02
	bodies[nm] = {"t": t0, "c": c, "pre": pre, "path": rigid(A, velo(pre * c, t0) * carry + X.basis * dv, w + X.basis * dw, h, e, mu)}

static func loose(nm: String, t: float) -> Transform3D:      # ship frame -> world for a part that has come off
	var q: Dictionary = bodies[nm]
	var p: Array = q.path
	var f := clampf((t - float(q.t)) * 120.0, 0.0, p.size() - 1.001)
	var a: Transform3D = p[int(f)]
	var X := a.interpolate_with(p[mini(int(f) + 1, p.size() - 1)], f - int(f)) if int(f) + 1 < p.size() - 1 else p[-1] as Transform3D
	return X * Transform3D(Basis.IDENTITY, -(q.c as Vector3))

static func off(nm: String, t: float) -> bool:
	return bodies.has(nm) and t >= float(bodies[nm].t)

static var ready_ := false
static func setup() -> void:
	if ready_:
		return
	ready_ = true
	fall()
	shed("rim", T_HIT + 0.02, Vector3(7.4, 8.13, 4.8), Vector3(2.3, 0.62, 0.62), Vector3(-2.0, 7.0, 4.5), Vector3(3.0, 5.0, -4.0), 0.25, 0.5)
	for q: Array in [[3, 2.72], [4, 3.02]]:      # let go: a kick straight down
		shed("pod%d" % q[0], q[1], Vector3(D.TUBE[q[0]].x, D.TUBE[q[0]].y, D.NOSE + 1.07), Vector3(0.62, 0.62, 1.05), Vector3(-0.5, 0.8, -4.0), Vector3(0.4, 0.7, 0.0), 0.2, 0.5)
	for i: int in [5, 0, 1, 2]:      # torn out when they meet the ground
		var t := float(ev.touch) - 0.1
		var tip := Vector3(D.TUBE[i].x, D.TUBE[i].y, D.NOSE)
		while (shipX(t) * tip).z > -0.18 and t < 9.0:
			t += 0.02
		var s := signf(tip.y)
		shed("pod%d" % i, t, tip + Z * 1.07, Vector3(0.62, 0.62, 1.05), Vector3(-1.0 - 0.8 * (i % 3), s * (1.5 + 0.7 * i), 2.6 + 0.4 * (i % 2)), Vector3(2.0 - i, 4.0 + i, 1.5 * s), 0.25, 0.5, 0.80)
	var g := Vector3(2.5, 2.75, 2.98)
	var tl := float(ev.touch)
	while (shipX(tl) * g).z > 0.05 and tl < 9.0:
		tl += 0.02
	shed("launchR", tl, Vector3(2.4, 2.75, 3.43), Vector3(1.7, 0.60, 0.46), Vector3(-0.5, 1.8, 2.8) if tl < 8.5 else Vector3(0, 0.5, 0), Vector3(3.0, 3.0, 2.0) if tl < 8.5 else Vector3(-0.8, 0.5, 0), 0.2, 0.5, 0.85)
	var ch := float(ev.touch)
	while (shipX(ch) * Vector3(12.25, 0, 1.45)).z > 0.0 and ch < 9.0:
		ch += 0.02
	shed("chin", ch, FX.tp(FX.CHIN), Vector3(0.7, 0.55, 0.55), Vector3(1.0, 1.0, 3.4), Vector3(2.0, 7.0, 3.0), 0.3, 0.5, 0.8)
	shed("leg1", ev.leg1_f, Vector3(6.3, -3.3, 1.2), Vector3(0.75, 0.75, 1.15), Vector3(-2.0, -2.0, 3.0), Vector3(-2.0, -5.0, 2.0), 0.25, 0.5, 0.75)
	shed("eng0", ev.off0, Vector3(7.7, 5.81, 4.35), Vector3(1.75, 1.75, 1.30), Vector3(-1.0, 3.4, 3.4), Vector3(-2.6, 0.5, -0.8), 0.22, 0.55, 0.85)

# ================================================================ drawing the ship as it is at time t
static func bend(i: int, a: float, k := 0.0) -> Transform3D:      # wing i folded up by a at its root, twisted by k
	var s := 1.0 if i % 2 == 0 else -1.0
	var c := Vector3(7.7 if i < 2 else -7.7, s * 2.0, 4.70)
	return FX._about(c, Basis(Vector3(1, 0, 0), s * a) * Basis(Vector3(0, 1, 0), k))

static func crush(nm: String, t: float, dur := 0.45) -> float:      # 0..1 after that point met the ground, with a rebound
	if not ev.has(nm):
		return 0.0
	var d := t - float(ev[nm])
	return 0.0 if d <= 0.0 else R.ss(0.0, 1.0, d / dur) + 0.10 * sin(minf(d / dur, 2.5) * 4.0) * exp(-2.5 * d / dur) * R.ss(0.6, 1.0, d / dur)

static func bends(t: float) -> Array:
	return [bend(0, 0.10 * R.ss(0.0, 0.3, t - T_HIT) + 0.42 * crush("eng0", t, 0.8), -0.05), bend(1, 0.06 * crush("eng0", t, 0.5), 0.03 * crush("eng0", t)), bend(2, 0.30 * crush("eng2", t, 0.5), 0.10 * crush("eng2", t)), bend(3, -0.05 * crush("eng2", t, 0.4), -0.04 * crush("eng2", t))]

static func volts(t: float, k: float) -> float:      # power for one group of lights: 1 steady, then stutter, then dead with a rare flicker
	if t < T_HIT:
		return 1.0
	var n := floorf(t * 18.0 + k * 3.0)
	if t < T_HIT + 0.5:
		return 1.0 if hs(n, k) > 0.45 else 0.15
	if not ev.has("touch") or t < float(ev.touch):
		return 1.0 if hs(n, k) > 0.10 else 0.2
	if t < float(ev.stop):
		return 1.0 if hs(n, k) > 0.42 else 0.0
	var on := 0.10 if t < float(ev.stop) + 3.0 else 0.05
	if fposmod(k, 1.0) > 0.5:
		on *= 2.0
	return 1.0 if hs(floorf(t * 14.0), k) < on else 0.0

static func thrust(t: float) -> Array:      # plumes and tilts of the four thrusters
	if t < T_HIT:
		var s := fly_in(t)
		return [s.plumes, s.tilts]
	var d := t - T_HIT
	var acc := 0.0      # roll they have to stop
	acc = (Q.c1(ATT.map(func(q): return [q[0], q[1]]), d + 0.30) - 2.0 * Q.c1(ATT.map(func(q): return [q[0], q[1]]), d + 0.10) + Q.c1(ATT.map(func(q): return [q[0], q[1]]), d - 0.10)) / 0.04
	var nose := Q.c1(ATT.map(func(q): return [q[0], q[2]]), d + 0.1)
	var roar := R.ss(0.15, 0.7, d)
	var die := 1.0 - R.ss(0.1, 0.9, t - float(ev.touch))
	var fl := 0.06 * sin(t * 47.0) + 0.05 * sin(t * 71.0)
	var p := [0.0, 0.0, 0.0, 0.0]
	p[0] = maxf(0.0, 0.5 * hs(floorf(t * 20.0), 4.0) - 0.15) * (1.0 - R.ss(0.0, 0.5, d))
	p[1] = clampf(lerpf(0.72, 1.12, roar) - acc * 0.0012 + fl, 0.35, 1.25) * die
	p[2] = clampf(lerpf(0.72, 1.18, roar) - acc * 0.0020 + fl, 0.5, 1.25) * die
	p[3] = clampf(lerpf(0.72, 0.62, roar) + acc * 0.0014 - fl * 2.0, 0.30, 1.1) * die
	if t > float(ev.touch):      # they choke one after the other
		for i in 4:
			p[i] = float(p[i]) * (1.0 if hs(floorf(t * 22.0), i) > 0.45 else 0.25)
	var ya := (Q.c1(ATT.map(func(q): return [q[0], q[3]]), d + 0.35) - Q.c1(ATT.map(func(q): return [q[0], q[3]]), d + 0.15)) * 0.045
	var lean := clampf(-0.35 - nose * 0.05, -0.8, 0.9) * R.ss(0.2, 0.8, d)
	var ti := [0.15, clampf(lean + ya, -0.9, 1.1), clampf(lean - ya, -0.9, 1.1), clampf(lean + ya, -0.9, 1.1)]
	if t > float(ev.touch):
		for i in 4:
			ti[i] = lerpf(ti[i], [0.15, 0.55, -0.7, 0.25][i], R.ss(0.3, 1.2, t - float(ev.touch)))
	return [p, ti]

static var _box := {}
static func _low(nm: String, parts: Array, X: Transform3D) -> float:      # lowest corner of a piece in the world
	if not _box.has(nm):
		var bb := AABB()
		var first := true
		for p in parts:
			for f in p.f:
				for v: Vector3 in f.w:
					bb = AABB(v, Vector3.ZERO) if first else bb.expand(v)
					first = false
		_box[nm] = bb
	var z := INF
	for i in 8:
		z = minf(z, (X * (_box[nm] as AABB).get_endpoint(i)).z)
	return z

static var pan := Transform3D.IDENTITY      # world -> scene, set for every frame
static func put(o: Array, nm: String, parts: Array, X0: Transform3D, wake := 1.0) -> void:      # what is under the ground is not drawn
	if tidy and bodies.has(nm) and nm != "launchR":
		return
	var n := o.size()
	var X := pan * X0
	FX._put(o, parts, X, wake)
	if _low(nm, parts, X) < 0.0:
		K.clip_ground(o, n, 0.0)

static func whole(nm: String, make: Callable, key: Array = [0.0]) -> Array:      # an untouched piece of the ship, grown to metres
	return FX._piece(nm, key, true, make)

static func door_x(t: float) -> Transform3D:      # the leaf: blown open, falls, slams, hangs on its right hinge
	var X := shipX(t)
	var shut := FX._about(Vector3(D.X0 * D.U, 0, D.HB + 0.03), Basis(Vector3(0, 1, 0), D.door_ang(0.0, 0.0) + 0.03))
	var A := X * shut
	var u := t - T_DOOR
	if u <= 0.0:
		return A
	var E := rest_leaf()
	var f := clampf(u / 0.52, 0.0, 1.0)      # falls: slow, then fast; then two short bounces
	var s := 0.25 * f + 0.75 * f * f
	if u > 0.52:
		s = 1.0 - 0.10 * absf(sin((u - 0.52) * 13.0)) * exp(-7.0 * (u - 0.52))
	return A.interpolate_with(E, s) if u < 1.6 else E

static var _leafE := Transform3D.IDENTITY
static func rest_leaf() -> Transform3D:
	if _leafE != Transform3D.IDENTITY:
		return _leafE
	var X := shipX(LEN)
	var h := X * Vector3(D.X0 * D.U, 1.75, D.HB + 0.03)      # the hinge that holds
	var x := X.basis.x * Vector3(1, 1, 0)
	x = x.normalized()
	var a := asin(clampf((h.z - 0.10) / 2.80, 0.0, 0.9))
	var b := Basis(Vector3(-x.y, x.x, 0).cross(Z).normalized(), Vector3(-x.y, x.x, 0), Z)      # x, y right, z up: level
	b = Basis(b.y, -a) * b      # its far end points down: x of the leaf looks forward and up
	b = Basis(Z, -0.09) * b
	_leafE = Transform3D(b, h - b * Vector3(D.X0 * D.U, 1.75, D.HB + 0.03))
	return _leafE

static var _drawn: Array = []      # [t, parts] of the last moments drawn
static func ship_parts(t: float) -> Array:
	for q: Array in _drawn:
		if absf(float(q[0]) - t) < 1e-6:
			return q[1]
	setup()
	var g := ground(t)
	pan = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
	var o := _ship(t)
	_drawn.push_front([t, o])
	if _drawn.size() > 2:
		_drawn.pop_back()
	return o

static func _ship(t: float) -> Array:
	var o: Array = []
	var T := M.pose(Vector2.ZERO, 0.0)
	var X := shipX(t)
	var th := thrust(t)
	var bd := bends(t)
	var gash: bool = off("pod5", t)
	put(o, "hull", hull(1 if gash else 0), X, volts(t, 1.7))
	var hd := whole("head", func(S: Array) -> void:
		D.head(S, T)
		FX._split(S, FX._chin))
	put(o, "head", [hd[0]], X, volts(t, 2.9))
	var gaze := Vector2(0.9 + 0.3 * sin(t * 2.0), -0.45)
	put(o, "chin", [hd[1]], (loose("chin", t) if off("chin", t) else X) * FX._about(FX.tp(FX.CHIN), FX._basis(gaze) * FX._basis(FX.REST.chin).inverse()), volts(t, 3.1))
	for s: float in [-1.0, 1.0]:
		var nm := "rear_l" if s < 0.0 else "rear_r"
		var tu := whole(nm, func(S: Array) -> void:
			D.turret(S, T, s, 0.0)
			FX._split(S, func(k: String, i: int, ps: Array) -> bool: return i >= 34 if k == "f" else (ps[0] as Vector3).z > 1.36))
		var W := X * (bd[2 if s > 0.0 else 3] as Transform3D)
		put(o, nm + "a", [tu[0]], W, 1.0)
		put(o, nm + "b", [tu[1]], W * FX._about(FX.tp(Vector3(-5.5, s * 2.12, 1.82)), FX._basis(gun(s, t)) * Basis(Z, PI + s * 0.25).inverse()), volts(t, 4.0 + s))
	put(o, "launchL", raw("launchL"), X, volts(t, 5.2))
	if t < float(bodies.launchR.t):
		put(o, "launchR0", whole("launch1", func(S: Array) -> void: D.launcher(S, T, 1.0, 0.0), [0.0, 0.0]), X, volts(t, 5.9))
	else:
		put(o, "launchR", raw("launchR"), loose("launchR", t), 0.0)
	put(o, "roofbay", whole("roof", func(S: Array) -> void: D.roof_bay(S, T, 0.0, 0.0), [0.0, 0.0, 0.0]), X, volts(t, 6.3))
	if t < T_DOOR:
		put(o, "door", whole("door", func(S: Array) -> void: D.door(S, T, 0.0, 0.0), [0.0, 0.0, 0.0]), X, volts(t, 7.7))
	else:
		put(o, "leaf", leaf(), door_x(t), 0.0)
		var fall := clampf((t - T_DOOR) / 0.30, 0.0, 1.0)
		put(o, "step", step(), W_at() * Transform3D(Basis.IDENTITY, Z * 0.42 * (1.0 - fall * fall)), 0.0)
	if gash or t >= T_DOOR:
		put(o, "cabin", cabin(), X, volts(t, 8.6))
	for i in 4:
		var hurt: bool = i == 0 and t >= T_HIT
		var e: Array = eng0() if hurt else whole("eng%d" % i, func(S: Array) -> void: D.thruster(S, T, D.ENG[i][0], D.ENG[i][1], 0.0, 0.0))
		var W := X * (bd[i] as Transform3D)
		put(o, "e%da%d" % [i, int(hurt)], [e[0]], W, volts(t, 9.0 + i * 1.3))
		var H := W * FX.nozzle(i, th[1][i])
		if i == 0 and off("eng0", t):
			H = loose("eng0", t) * FX.nozzle(0, 0.15)
		put(o, "e%db%d" % [i, int(hurt)], e.slice(1), H, volts(t, 9.4 + i * 1.3))
	if t < T_HIT + 0.02:
		pass
	else:
		put(o, "rim", raw("rim"), loose("rim", t), 0.0)
	legs(o, X, t, T)
	for i in 6:
		var nm := "pod%d" % i
		var gone := off(nm, t)
		if not (i == 5 and gone):
			var dr := 2.0 if gone else 0.0
			if not gone and i in [3, 4]:
				dr = 0.12 * R.ss(float(bodies[nm].t) - 0.35, float(bodies[nm].t) - 0.05, t)
			put(o, "tube%d_%d" % [i, int(gone)], FX._piece("tube%d" % i, [0.0, dr], false, func(S: Array) -> void:
				D.tube(S, T, i, dr)
				if dr <= 1.0:
					D.draw_pod(S, T, i, dr)), X, volts(t, 10.0 + i * 0.77))
		if gone:
			put(o, nm, raw(nm), loose(nm, t), 0.0 if i in [5, 0, 1, 2] else 1.0)
	return o

static func gun(s: float, t: float) -> Vector2:      # rear turrets hunt for the launcher, then hang
	var a := Vector2(PI - s * (0.9 + 0.35 * sin(t * 1.3 + s)), -0.25)
	if t < T_HIT:
		return a
	return a.lerp(Vector2(PI - s * 0.55, -0.42), R.ss(0.0, 0.9, t - float(ev.touch)))

static func legs(o: Array, X: Transform3D, t: float, T: Dictionary) -> void:
	var gear := R.ss(T_GEAR, T_GEAR + 0.95, t)
	for i in 4:
		var gd := gear if i > 0 else 0.0
		var A := X
		if i == 2 and ev.has("leg2_f"):      # buckles and folds aft under the hull
			gd = minf(gd, 1.0 - 0.86 * R.ss(0.0, 0.42, t - float(ev.leg2_f) + 0.10))
		if i == 3:
			gd = minf(gd, 1.0 - 0.52 * crush("leg3", t, 0.7))
		if i == 1 and off("leg1", t):
			put(o, "leg1", raw("leg1"), loose("leg1", t), 0.0)
			put(o, "leg1top", raw("leg1top"), X, 0.0)
			continue
		gd = snappedf(gd, 0.02)
		var lg := FX._piece("leg%d" % i, [0.0, gd], true, func(S: Array) -> void: D.leg(S, T, i, gd))
		put(o, "leg%d_%d" % [i, int(gd * 50.0)], lg, A, volts(t, 14.0 + i))

# ================================================================ camera: follows the ship softly, so that the blow and the brake are felt
static func eye(t: float) -> Vector2:
	var o := Vector2.ZERO
	var n := 0.0
	for i in range(-6, 7):
		var w := 1.0 - absf(i) / 7.0
		var c := shipX(clampf(t + i * 0.075, 0.0, LEN)) * Vector3(0, 0, 4)
		if t + i * 0.075 < 0.0:
			c.x += 25.0 * (t + i * 0.075)
		o += Vector2(c.x, c.y - clampf((c.z - 5.0) * 0.95, 0.0, 7.6)) * w
		n += w
	return o / n

static var _eyes: PackedVector2Array = []
static func ground(t: float) -> Vector2:
	setup()
	if _eyes.is_empty():
		var a: PackedVector2Array = []
		for i in int(LEN * 25.0) + 3:
			a.append(eye(i / 25.0) + CAM_END * R.ss(7.6, 10.4, i / 25.0))
		_eyes = a
	var f := clampf(t * 25.0, 0.0, _eyes.size() - 1.001)
	return _eyes[int(f)].lerp(_eyes[int(f) + 1], f - int(f))
const CAM_END := Vector2(-2.8, 6.4)

# ================================================================ the ground it tears open. Everything below in world metres.
static var SOIL := [Color8(30, 24, 18), Color8(42, 34, 25), Color8(56, 46, 34), Color8(71, 59, 44), Color8(86, 73, 55), Color8(102, 88, 67)]
static var DEEP := [Color8(19, 15, 12), Color8(27, 22, 16), Color8(36, 29, 21), Color8(46, 38, 28), Color8(58, 48, 35), Color8(70, 58, 43)]
const CUTS := [["eng0", 1.15, 1.0], ["foreR1", 1.35, 0.95], ["spR1", 1.0, 0.7], ["leg2", 0.34, 0.45], ["leg3", 0.26, 0.3], ["leg1", 0.32, 0.45], ["eng2", 0.6, 0.45]]
static var plough: Array = []      # [time, part]
static var spray: Array = []       # [time, point, speed vector, strength]

static func where(nm: String, t: float) -> Vector3:
	for q: Array in PTS:
		if q[0] == nm:
			return shipX(t) * (q[1] as Vector3)
	return Vector3.ZERO

static func dig() -> void:
	var T := M.pose(Vector2.ZERO, 0.0)
	var n := 0
	for c: Array in CUTS:
		var nm: String = c[0]
		if not ev.has(nm):
			continue
		var end: float = float(ev.stop) + 0.05
		if nm == "eng0":
			end = ev.off0
		elif ev.has(nm + "_f"):
			end = float(ev[nm + "_f"]) + 0.12
		var t: float = ev[nm]
		var last := where(nm, t)
		var side := Vector3.ZERO
		while t < end:
			t += 0.02
			var p := where(nm, t)
			var go := (p - last) * Vector3(1, 1, 0)
			if go.length() < 0.38 and t < end - 0.03:
				continue
			n += 1
			var dep := clampf(-p.z, 0.0, 1.0)
			if dep > 0.02:
				var v := velo((PTS.filter(func(q): return q[0] == nm)[0][1]), t)
				spray.append([t, Vector3(p.x, p.y, 0.05), v, float(c[2]) * minf(1.0, dep * 2.5 + 0.35)])
				var u := go.normalized()
				var s := Vector3(-u.y, u.x, 0)
				if side == Vector3.ZERO:
					side = s
				var S: Array = []
				var pt := M.part(S, 0)
				var w: float = float(c[1]) * (0.55 + 0.6 * minf(1.0, dep * 2.0))
				var a := Vector3(last.x, last.y, 0) - u * 0.06
				var b := Vector3(p.x, p.y, 0)
				var z := 0.015 + 0.002 * (n % 5)
				var j0 := 0.8 + 0.4 * hs(n, 1.0)
				var j1 := 0.8 + 0.4 * hs(n + 1, 1.0)
				M.face(pt, T, [a - side * w * j0 + Z * z, b - s * w * j1 + Z * z, b + s * w * j1 + Z * z, a + side * w * j0 + Z * z], Vector3(a.x, a.y, -5), DEEP, {"edge": false, "dt": -1 if n % 3 else 0})
				M.face(pt, T, [a - side * w * 0.45 + Z * (z + 0.012), b - s * w * 0.35 + Z * (z + 0.012), b + s * w * 0.4 + Z * (z + 0.012), a + side * w * 0.38 + Z * (z + 0.012)], Vector3(a.x, a.y, -5), DEEP, {"edge": false, "dt": -2})
				for e: float in [-1.0, 1.0]:      # turned-up earth on both sides: one ridge, broken here and there
					var hh := func(k: float) -> float: return (0.16 + 0.34 * hs(floorf(k * 0.5), e + 5.0) + 0.12 * hs(k, e + 6.0)) * (0.35 + 0.8 * minf(1.0, dep * 1.7)) * sqrt(float(c[1]))
					var ww := func(k: float) -> float: return (0.35 + 0.40 * hs(floorf(k * 0.5), e + 7.0) + 0.18 * hs(k, e + 8.0)) * sqrt(float(c[1]))
					var i0 := a + side * e * w * j0 * 0.86
					var i1 := b + s * e * w * j1 * 0.86
					var c0 := a + side * e * (w * j0 + 0.36 * (ww.call(n) as float)) + Z * (hh.call(n) as float)
					var c1 := b + s * e * (w * j1 + 0.36 * (ww.call(n + 1.0) as float)) + Z * (hh.call(n + 1.0) as float)
					var o0 := a + side * e * (w * j0 + (ww.call(n) as float) * 1.25)
					var o1 := b + s * e * (w * j1 + (ww.call(n + 1.0) as float) * 1.25)
					var ins := (c0 + c1) * 0.5 - Z * 3.0
					for f: Array in [[i0, i1, c1], [i0, c1, c0]]:
						M.face(pt, T, f, ins - s * e * 0.0, DEEP, {"edge": false})
					for f: Array in [[o0, o1, c1], [o0, c1, c0]]:
						M.face(pt, T, f, ins, SOIL, {"edge": false})
					if hs(n, e + 9.0) > 0.45:
						var r := 0.10 + 0.22 * hs(n, e + 10.0)
						clod(pt, T, o0 + s * e * (0.1 + 1.3 * hs(n, e + 11.0)) * float(c[1]), r, r * 0.8, n * 1.7 + e, SOIL)
				plough.append([t, S])
				side = s
			last = p
	# the heap in front of the parts that dug in
	var S: Array = []
	var pt := M.part(S, 0)
	for q: Array in [["foreR1", 1.5, 10], ["spR1", 0.9, 6]]:
		var p := where(q[0], LEN)
		var x := shipX(LEN).basis.x * Vector3(1, 1, 0)
		var y := Vector3(-x.y, x.x, 0)
		for k in int(q[2]):
			var h := hs(k, 41.0)
			var h2 := hs(k, 42.0)
			clod(pt, T, Vector3(p.x, p.y, 0) + x * (h * 3.4 - 1.6) * float(q[1]) * 0.7 + y * (0.15 + 0.9 * h2) * float(q[1]), 0.5 + 0.45 * hs(k, 43.0), 0.35 + 0.4 * h2, k * 2.0, SOIL if k % 3 else DEEP)
	plough.append([float(ev.stop) - 0.25, S])
	for q: Array in plough:
		for p in q[1]:
			for f in p.f:
				f["big"] = true

static func clod(pt: Dictionary, T: Dictionary, c: Vector3, r: float, h: float, sd: float, rp: Array) -> void:      # a lump of earth on the ground
	var top := c + Vector3(hs(sd, 1.0) - 0.5, hs(sd, 2.0) - 0.5, 0) * r * 0.6 + Z * h
	var p: Array = []
	for i in 5:
		var a := TAU * i / 5.0 + sd
		p.append(c + Vector3(cos(a), sin(a), 0) * r * (0.75 + 0.45 * hs(sd, 3.0 + i)))
	for i in 5:
		M.face(pt, T, [p[i], p[(i + 1) % 5], top], c - Z, rp, {"edge": false})

static func bit(pt: Dictionary, T: Dictionary, c: Vector3, r: float, a: float, sd: float, rp: Array) -> void:      # a lump in the air
	var x := Vector3(cos(a + sd), sin(a + sd), sin(a * 0.7 + sd)).normalized() * r
	var y := x.cross(Z).normalized() * r * 0.7
	var u := x.cross(y).normalized() * r * 0.55
	for q: Array in [[x, y, u], [y, -x, u], [-x, -y, u], [-y, x, u], [y, x, -u], [-x, y, -u], [-y, -x, -u], [x, -y, -u]]:
		M.face(pt, T, [c + q[0], c + q[1], c + q[2]], c, rp, {"edge": false})

static func earth(S: Array, T: Dictionary, t: float) -> void:      # fountains of soil, lumps and dust behind the parts that plough
	if t < float(ev.touch) or t > float(ev.stop) + 4.0:
		return
	var pt := M.part(S, 8)
	for i in spray.size():
		var q: Array = spray[i]
		var d := t - float(q[0])
		if d < 0.0 or d > 3.4:
			continue
		var p: Vector3 = q[1]
		var v: Vector3 = (q[2] as Vector3) * Vector3(1, 1, 0)
		var sp := clampf(v.length() / 14.0, 0.0, 1.3)
		var k: float = float(q[3]) * sp
		if k < 0.05:
			continue
		var u := v.normalized()
		var s := Vector3(-u.y, u.x, 0)
		if d < 1.5:
			for j in 4:
				var h := hs(i * 3.0 + j, 51.0)
				var h2 := hs(i * 3.0 + j, 52.0)
				var w := v * (0.25 + 0.45 * h) + s * (h2 - 0.38) * 10.0 * k + Z * (3.0 + 7.0 * h) * sqrt(k)
				var c := p + w * d - Z * 4.905 * d * d
				if c.z > 0.03:
					bit(pt, T, c, (0.11 + 0.34 * h2 * h2) * (0.8 + 0.5 * k), d * (9.0 + 9.0 * h), h * 7.0, SOIL if j else DEEP)
		if d < 0.95:      # slabs of sod peeled up on both sides, that stand, break and fall
			for e: float in [-1.0, 1.0]:
				var h := hs(i, 57.0 + e)
				var up := (3.6 + 3.8 * h) * sqrt(k)
				var hh := up * d - 4.905 * d * d
				if hh < 0.08:
					continue
				var o := p + s * e * (0.55 + 1.5 * d) * (0.6 + 0.7 * k) + v * 0.22 * d
				var l := 0.42 + 0.35 * h
				var base := maxf(0.0, hh - 1.25 - 0.5 * h)
				var a0 := o - u * l + Z * base
				var a1 := o + u * l * 0.9 + Z * base
				var t1 := o + s * e * (0.30 + 1.0 * d) + u * l * 0.7 + Z * hh
				var t0 := o + s * e * (0.24 + 0.9 * d) - u * l * 0.4 + Z * hh * (0.72 + 0.2 * h)
				for f: Array in [[a0, a1, t1, 1.0], [a0, t1, t0, 1.0], [a0, a1, t1, -1.0], [a0, t1, t0, -1.0]]:
					M.face(pt, T, [f[0], f[1], f[2]], (a0 + t1) * 0.5 + s * e * 5.0 * float(f[3]), SOIL if h > 0.4 else DEEP, {"edge": false})
		if d < 0.85 and i % 2 == 0:      # a curling sheet
			var g := d / 0.85
			var hgt := (6.2 * (1.0 - exp(-6.0 * d)) - 3.6 * d * d) * sqrt(k)
			var h := hs(i, 53.0)
			var l := u * (0.5 + 0.5 * h) + s * (h - 0.4) * 1.4
			FX.tubes(pt, [p, p + (l * 0.4 + Z * 0.45) * hgt, p + (l * 0.95 + Z * 0.85) * hgt, p + (l * 1.5 + Z * 0.95) * hgt], [0.45 + 0.45 * g, 0.60 + 0.75 * g, 0.50 + 0.95 * g, 0.06], [Color(0.20, 0.16, 0.11, 0.22 * (1.0 - g)), Color(0.27, 0.215, 0.145, 0.30 * (1.0 - g)), Color(0.35, 0.285, 0.20, 0.22 * (1.0 - g)), Color(0.45, 0.38, 0.28, 0.0)], 7)
		if i % 2 == 0:
			var g := d / 3.4
			var h := hs(i, 54.0)
			FX.soft(pt, p + v * 0.10 * (1.0 - exp(-2.0 * d)) + s * (h - 0.4) * (1.0 + 3.0 * g) + Z * (0.4 + (1.2 + 1.8 * h) * sqrt(g) * 1.3), (0.9 + 3.0 * sqrt(g)) * (0.65 + 0.5 * k), Color(0.52, 0.45, 0.34, 0.15 * minf(1.0, k * 1.6) * minf(1.0, d * 6.0) * pow(1.0 - g, 1.4)))

# ================================================================ fire and smoke
static func tongues(S: Array, p: Vector3, size: float, t: float, sd: float, on := 1.0) -> void:      # a small steady fire
	var pt := M.part(S, 8)
	for j in 4:
		var f := t * 9.0 + j * 0.31 + sd
		var h := lerpf(hs(floorf(f), sd + j), hs(floorf(f) + 1.0, sd + j), fposmod(f, 1.0))
		var o := p + Vector3(cos(j * 1.9 + sd), sin(j * 1.9 + sd), 0) * size * (0.0 if j == 0 else 0.45)
		var l := size * (1.0 + 1.3 * h) * on * (1.0 if j == 0 else 0.7)
		var e := (Z + Vector3(0.22 + 0.16 * sin(t * 5.0 + j + sd), 0.10 * cos(t * 6.0 + j * 2.0), 0)) * l
		for q: Array in [[0.40, 1.0, Color(1.0, 0.30, 0.05, 0.16)], [0.28, 0.74, Color(1.0, 0.58, 0.14, 0.20)], [0.15, 0.45, Color(1.0, 0.92, 0.60, 0.30)]]:
			var r: float = float(q[0]) * size
			var c: Color = q[2]
			FX.tubes(pt, [o, o + e * 0.30 * float(q[1]), o + e * 0.70 * float(q[1]), o + e * float(q[1])], [r * 0.7, r, r * 0.55, 0.01], [c, c, Color(c.r, c.g * 0.85, c.b * 0.7, c.a), Color(c.r, c.g * 0.6, c.b * 0.5, 0.0)], 7)

static func plume(S: Array, at: Callable, t: float, t0: float, size: float, thick: float, sd: float, tall := 4.5) -> void:      # thin black smoke: lobes that rise, swell and lean with the wind
	if t < t0:
		return
	var pt := M.part(S, 8)
	var rate := 30.0
	var n0 := floorf(t * rate)
	for j in range(int(tall * rate), -1, -1):
		var b := (n0 - j) / rate
		var a := t - b
		if b < t0 or a < 0.0 or a > tall:
			continue
		var g := a / tall
		var h := hs(n0 - j, sd)
		var h2 := hs(n0 - j, sd + 1.0)
		var w := sin(b * 2.1 + sd) * 0.5 + sin(b * 3.7 + sd * 2.0) * 0.3
		var c := (at.call(b) as Vector3) + Z * (0.2 + (1.9 + 0.5 * h) * a - 0.10 * a * a) + Vector3(0.75 * a + 0.09 * a * a + (w * 0.30 + (h - 0.5) * 0.5) * a, -0.25 * a + (w * 0.16 + (h2 - 0.5) * 0.5) * a, 0)
		var r := (0.30 + 0.50 * a) * size * (0.75 + 0.5 * h2)
		var run := clampf(((at.call(b) as Vector3) - (at.call(b - 0.05) as Vector3)).length() / 0.05 / 9.0, 0.0, 1.0)      # a moving fire draws its smoke out, a standing one piles it up
		if run < 0.25 and int(n0 - j) % 3 != 0:
			continue
		var al := thick * minf(1.0, 0.3 + a * 2.5) * pow(1.0 - g, 0.8) * lerpf(0.36, 0.72, run)
		R.puff(pt, c, r, Color(0.205, 0.198, 0.195, al * 0.26))
		R.puff(pt, c - Vector3(0.1, 0.1, 0) * r, r * 0.66, Color(0.20, 0.194, 0.19, al * 0.34))

# ================================================================ the attack
const MIS := {"v0": 30.0, "acc": 260.0, "speed": 150.0, "size": 1.15, "bow": 0.12, "enemy": true}
static func hitpoint() -> Vector3:
	return shipX(T_HIT) * (E0 + Vector3(cos(WA), sin(WA), 0) * 1.9 + Z * 4.55)

static func guards(S: Array, T: Dictionary, t: float) -> void:      # fire from the ground on the way in, flares, the missile
	var rows: Array = []
	for q: Array in [[0.10, 30.0, 26.0, Vector3(2, 2.0, 4.6), true], [0.18, 30.0, 26.0, Vector3(0, 2.6, 2.6), false], [0.26, 30.0, 26.0, Vector3(5, 2.0, 5.2), true], [0.72, 44.0, 25.0, Vector3(-3, 2.0, 4.9), true], [0.80, 44.0, 25.0, Vector3(1, 3.0, 2.0), false], [0.88, 44.0, 25.0, Vector3(3, 2.05, 4.3), true], [1.34, 66.0, 24.0, Vector3(7, 1.6, 4.4), true], [1.42, 66.0, 24.0, Vector3(4, 3.0, 2.2), false], [2.70, 86.0, 27.0, Vector3(1, 2.5, 2.0), false], [2.78, 86.0, 27.0, Vector3(3, 2.0, 5.0), true]]:
		var a := Vector3(q[1], q[2], 1.3)
		var to: Vector3 = shipX(float(q[0]) + 0.12) * (q[3] as Vector3)
		rows.append([q[0], a, to, q[4]])
		if q[4]:
			var ta: float = float(q[0]) + FX.fly_time(a, to)
			FX.ricochet(S, T, shipX(t) * (q[3] as Vector3), Vector3(0.2, 1, 0.3).normalized(), t - ta, int(float(q[0]) * 50.0))
	FX.incoming(S, T, t, rows)
	FX.flares(S, T, t, [1.18, 1.24, 1.32, 1.40, 1.50, 1.60, 1.72], func(t0: float, i: int) -> Dictionary: return FX.flare_port(fly_in(t0), i))
	var to := hitpoint()
	var from := Vector3(to.x + 17.0, 27.0, 1.5)
	var dir := (to - from).normalized() * 0.75 + Vector3(-0.35, 0, 0.5)
	var tf := FX.missile_time(from, dir, to, MIS)
	FX.missile(S, T, t - (T_HIT - tf), from, dir, to, MIS)

static func shards(S: Array, T: Dictionary, t: float) -> void:      # slats, plates and bolts thrown off by the hit
	var d := t - T_HIT
	if d < 0.0 or d > 2.6:
		return
	var pt := M.part(S, 8)
	var p := hitpoint()
	var v0 := velo(E0 + Z * 4.6, T_HIT)
	for i in 26:
		var h := hs(i, 61.0)
		var h2 := hs(i, 62.0)
		var v := v0 * (0.90 - 0.22 * h) + Vector3(cos(h * TAU), sin(h * TAU) + 0.5, 0) * (2.0 + 7.0 * h2) + Z * (1.0 + 8.0 * hs(i, 63.0))
		var c := p + Vector3(h - 0.5, -h2 * 1.5, 0.4) + v * d - Z * 4.905 * d * d
		if c.z < 0.05:
			continue
		var a := d * (7.0 + 14.0 * h) + i
		var x := Vector3(cos(a), sin(a) * 0.6, sin(a)).normalized()
		var y := x.cross(Vector3(0.3, h, 1).normalized()).normalized()
		var l := (0.95 + 0.8 * h2) if i % 3 == 0 else 0.22 + 0.42 * h2      # every third one is a slat of the grille
		var w := 0.075 if i % 3 == 0 else l * 0.7
		M.prism(pt, T, [c - x * l - y * w, c + x * l - y * w, c + x * l + y * w, c - x * l + y * w], x.cross(y) * 0.05, D.PY if i % 2 else BURN, {"edge": false})
		if i % 4 == 1 and d < 1.1:
			var pts: Array = []
			var cs: Array = []
			for j in 6:
				var b := maxf(0.0, d - 0.05 * j)
				pts.append(p + v * b - Z * 4.905 * b * b)
				cs.append(Color(0.20, 0.19, 0.18, 0.26 * (1.0 - j / 5.0) * (1.0 - d / 1.1)))
			FX.tubes(pt, pts, [0.05, 0.10, 0.15, 0.20, 0.25, 0.30], cs, 5)
			M.dline(pt, T, c, c - v.normalized() * 0.3, Color8(255, 170, 90))

static func burnpt(t: float) -> Vector3:      # the burning inside of the dead thruster
	var X := loose("eng0", t) if off("eng0", t) else shipX(t) * (bends(t)[0] as Transform3D)
	return X * (E0 + Vector3(0.25, 0.7, 4.5))

static func fires(S: Array, T: Dictionary, t: float) -> void:
	var d := t - T_HIT
	if d < 0.0:
		return
	var p0 := hitpoint()
	var v0 := velo(E0 + Z * 4.6, T_HIT)
	FX.blast(S, T, p0 + v0 * (1.0 - exp(-3.2 * d)) / 3.2, d, 2.0, {"air": true})
	if d < 0.10:      # flash
		var pt := M.part(S, 9)
		for e in 4:
			R.puff(pt, p0 + v0 * d, (4.2 - 0.9 * e) * (0.7 + 4.0 * d), [Color(1.0, 0.45, 0.12, 0.10), Color(1.0, 0.7, 0.3, 0.12), Color(1.0, 0.9, 0.7, 0.16), Color(1, 1, 0.95, 0.30)][e])
	if d < 0.62:      # the fireball itself: solid lobes that roll, redden and tear off behind
		var pt := M.part(S, 8)
		for j in 11:
			var h := hs(j, 71.0)
			var g := d / (0.36 + 0.26 * h)
			if g >= 1.0:
				continue
			var a := j * 2.4
			var c := p0 + v0 * (d * 0.93 - 0.9 * d * d * h) + Vector3(cos(a), sin(a) * 0.9 + 0.35, 0.9 * hs(j, 72.0) - 0.15) * (0.5 + 3.6 * (1.0 - exp(-7.0 * d))) * (0.4 + 0.6 * h)
			var r := (1.0 + 1.5 * h) * (0.45 + 0.75 * sqrt(g)) * (1.0 - 0.55 * g * g)
			for q: Array in [[1.0, Color(0.55 - 0.3 * g, 0.16 - 0.06 * g, 0.05, 0.30)], [0.82, Color(1.0 - 0.35 * g, 0.36 - 0.18 * g, 0.07, 0.42)], [0.60, Color(1.0, 0.62 - 0.3 * g, 0.18 - 0.1 * g, 0.50 * (1.0 - 0.5 * g))], [0.36, Color(1.0, 0.93 - 0.35 * g, 0.66 - 0.5 * g, 0.62 * (1.0 - g))]]:
				R.puff(pt, c + Vector3(0.05, 0.05, 0.1), r * float(q[0]), q[1])
	var v := velo(E0 + Z * 4.6, t)
	var k := R.ss(0.0, 0.25, d)
	var rest := R.ss(float(ev.stop) - 1.0, float(ev.stop) + 1.0, t)
	# the fire lies back in the slipstream while it moves, stands up when it does not
	var pt := M.part(S, 8)
	var b := burnpt(t) + Z * 1.1 * rest
	var lean := -(v.limit_length(24.0)) * 0.05
	for j in 6:
		var f := t * 11.0 + j * 0.37
		var h := lerpf(hs(floorf(f), j), hs(floorf(f) + 1.0, j), fposmod(f, 1.0))
		var o := b + Vector3(cos(j * 1.05), sin(j * 1.05), 0) * (0.0 if j == 0 else 0.95)
		var e := (Z * lerpf(0.55, 1.0, rest) + lean + Vector3(0.15 * sin(t * 9.0 + j * 2.0), 0.15 * cos(t * 8.0 + j), 0)) * (1.9 + 2.3 * h) * k * lerpf(1.25, 1.0, rest)
		for q: Array in [[0.60, 1.0, Color(1.0, 0.30, 0.05, 0.15)], [0.42, 0.75, Color(1.0, 0.56, 0.14, 0.18)], [0.22, 0.48, Color(1.0, 0.92, 0.62, 0.28)]]:
			var c: Color = q[2]
			FX.tubes(pt, [o, o + e * 0.33 * float(q[1]), o + e * 0.72 * float(q[1]), o + e * float(q[1])], [float(q[0]) * 0.8, float(q[0]), float(q[0]) * 0.55, 0.02], [c, c, Color(c.r, c.g * 0.85, c.b * 0.7, c.a * 0.9), Color(c.r, c.g * 0.6, c.b * 0.5, 0.0)], 7)
	plume(S, func(q: float) -> Vector3: return burnpt(maxf(q, T_HIT)) + Z * 0.8, t, T_HIT, 1.25, 0.46, 1.0, 3.2 if t < float(ev.stop) else 4.6)
	for j in 3:
		var c := fposmod(t * 2.6 + j * 0.33, 1.0) / 2.6
		R.sparks(S, T, burnpt(maxf(T_HIT, t - c)), c, 6, 4.0, Z + lean, 0.38, int(floorf(t * 2.6 + j * 0.33)) + j * 7)
	if t > float(ev.off0):      # what is left of the wing burns a little, the rear right thruster smokes
		var w := func(q: float) -> Vector3: return shipX(q) * (bends(q)[0] as Transform3D) * Vector3(7.6, 3.6, 4.6)
		tongues(S, w.call(t), 0.95, t, 3.0, R.ss(0.0, 0.8, t - float(ev.off0)))
	if t > float(ev.eng2) + 1.2:
		plume(S, func(q: float) -> Vector3: return shipX(q) * (bends(q)[2] as Transform3D) * Vector3(-7.7, 5.8, 5.4), t, float(ev.eng2) + 1.2, 0.85, 0.26, 5.0, 3.4)
	if off("pod5", t):      # something burns inside, behind the torn wall
		var w := func(q: float) -> Vector3: return shipX(q) * Vector3(-2.2, 1.72, 4.55)
		var ag: float = t - float(bodies.pod5.t)
		tongues(S, w.call(t), 0.45, t, 9.0, R.ss(0.2, 1.0, ag))
	var N := shipX(LEN)
	for q: Array in [[7.0, 4.6, 5.0, 0.55], [7.3, 2.9, 7.6, 0.75], [7.9, 8.6, 9.8, 0.42], [6.9, -11.3, -8.3, 0.60], [6.6, -16.5, -5.6, 0.40]]:      # fuel burning on the ground
		if t > float(q[0]):
			var g := N * Vector3(q[1], q[2], 0)
			tongues(S, Vector3(g.x, g.y, 0.05), q[3], t, float(q[0]) * 7.0, R.ss(0.0, 0.5, t - float(q[0])) * (1.0 - 0.35 * R.ss(10.0, 20.0, t)))
	# metal on stones
	if t > float(ev.touch) and t < float(ev.stop):
		for c: Array in [["eng0", 3], ["spR1", 5], ["foreR1", 7], ["eng2", 9]]:
			if not ev.has(c[0]) or (c[0] == "eng0" and t > float(ev.off0) + 0.4):
				continue
			for j in 3:
				var n := floorf(t * 14.0) - j
				var t0 := n / 14.0
				if t0 < float(ev[c[0]]) or hs(n, c[1]) < 0.35:
					continue
				var u := velo((PTS.filter(func(q): return q[0] == c[0])[0][1]), t0)
				var g := where(c[0], t0)
				R.sparks(S, T, Vector3(g.x, g.y, 0.15), t - t0, 10, 0.55 * u.length(), u.normalized() + Z * 0.5, 0.45, int(n) + int(c[1]))

static func jets(S: Array, t: float) -> void:
	if t > float(ev.touch) + 1.0:
		return
	var th := thrust(t)
	var X := shipX(t)
	var bd := bends(t)
	for i in 4:
		var k: float = th[0][i]
		if k > 0.02:
			var j := FX.jet({"X": X * (bd[i] as Transform3D), "tilts": th[1]}, i)
			FX.flame(S, j.p, j.x, 1.2, k, t, i)

static func state(t: float) -> Dictionary:
	var th := thrust(t)
	return {"X": shipX(t), "plumes": th[0], "tilts": th[1]}

static func prop_world(S: Array, _T: Dictionary, t: float) -> void:      # furrow, in scene space
	if plough.is_empty():
		dig()
	for q: Array in plough:
		if t >= float(q[0]):
			FX._put(S, q[1], pan, 1.0)

# ================================================================ men and robots. Their places are metres in the wreck's own frame W: x = toward its nose, y = to its right, z = 0 the field
static var W := Transform3D.IDENTITY       # W -> world
static var L := Transform3D.IDENTITY       # ship frame -> W, at rest
static var Lf := Transform3D.IDENTITY      # leaf of the rear door -> W, at rest
const XE := D.X0 * D.U                     # sill
const HW := -51.742                        # heading of the wreck, degrees

static func U(x: float, y: float) -> Vector2:      # place given by world axes from the wreck (x right in the main picture, y toward the camera) -> W
	return Vector2(x, y).rotated(-deg_to_rad(HW))

static func frame() -> void:
	var X := shipX(LEN)
	W = Transform3D(Basis(Z, atan2(X.basis.x.y, X.basis.x.x)), Vector3(X.origin.x, X.origin.y, 0))
	L = W.affine_inverse() * X
	Lf = W.affine_inverse() * rest_leaf()

static func _plane(F: Transform3D, z: float, x: float, y: float) -> Vector3:      # height and slopes of the plane z in frame F
	var n := F.basis.z
	var p := F * Vector3(0, 0, z)
	var gx := -n.x / n.z
	var gy := -n.y / n.z
	return Vector3(p.z + gx * (x - p.x) + gy * (y - p.y), gx, gy)

const STEP0 := -9.02      # the broken sill beam, x from and to
const STEP1 := -9.70
static func W_at() -> Transform3D:
	if W == Transform3D.IDENTITY:
		frame()
	return W

static func stepz(x: float, y: float) -> float:
	return 0.5 * (_plane(L, D.FLOOR, STEP0, y).x + _plane(Lf, D.HB + 0.05, STEP1, y).x) + 0.01 * (x - STEP0)

## Height of what a foot stands on, and its slope along x and y.
static func surf(x: float, y: float) -> Vector3:
	if x < -13.0 or absf(y - 0.8) > 3.2 or x > -2.0:
		return Vector3.ZERO
	var c := _plane(L, D.FLOOR, x, y)
	var u := L.affine_inverse() * Vector3(x, y, c.x)
	if u.x >= XE and absf(u.y) < 2.10:
		return c
	if x > STEP1 and x < -8.8 and y > -0.92 and y < 2.44:
		return Vector3(stepz(x, y), 0.01, stepz(x, y + 1.0) - stepz(x, y))
	c = _plane(Lf, D.HB + 0.05, x, y)
	u = Lf.affine_inverse() * Vector3(x, y, c.x)
	if u.x < XE and u.x > XE - 2.85 and absf(u.y) < 1.72:
		return c
	return Vector3.ZERO

static func over(x: float, y: float) -> float:
	var z := surf(x, y).x
	if x > -13.0:
		for q: Vector2 in [Vector2(0.10, 0), Vector2(-0.10, 0), Vector2(0, 0.10), Vector2(0, -0.10)]:
			z = maxf(z, surf(x + q.x, y + q.y).x - 0.05)
	return z

static func settle(c: Dictionary) -> Dictionary:      # no footfall across an edge
	for k: String in ["l", "r"]:
		for q: Dictionary in c.pl[k]:
			var s: Vector3 = q.s
			if s.x < -13.5 or s.x > -2.0 or absf(s.y - 0.8) > 3.6:
				continue
			var f := Vector3(cos(float(q.y)), sin(float(q.y)), 0)
			var best := s
			var bd := 9.0
			for i in range(-11, 12):
				var p := s + f * 0.03 * i
				var a := surf(p.x + f.x * 0.17, p.y + f.y * 0.17)
				var b := surf(p.x - f.x * 0.14, p.y - f.y * 0.14)
				var m := surf(p.x, p.y)
				var g := m.y * f.x + m.z * f.y
				if absf(a.x - m.x - g * 0.17) < 0.03 and absf(b.x - m.x + g * 0.14) < 0.03 and absf(i) < bd:
					bd = absf(i)
					best = p
			q.s = best
	return c

static func planted(q: Dictionary, k: String, c: Dictionary, t: float) -> Array:
	var P := Q.plant(q, k, c, t)
	var y: float = P[1]
	var a: float = P[2]
	var f := Vector3(cos(y), sin(y), 0)
	var l := 0.19 if P[4] != null else (0.135 if a < 0.0 else -0.11)
	var pv: Vector3 = q.s
	var g := surf(pv.x, pv.y)
	pv.z = g.x + float(q.get("up", 0.0))
	var up := Vector3(-g.y, -g.z, 1).normalized()
	var fw := (f - up * f.dot(up)).normalized()
	pv += fw * l
	var fa := fw * cos(a) + up * sin(a)
	return [pv - fa * l, fa, up * cos(a) - fw * sin(a), P[3], P[4] if P[4] == null else pv]

static func foot(c: Dictionary, k: String, t: float) -> Array:
	var P: Array = c.pl[k]
	for i in P.size():
		var q: Dictionary = P[i]
		if t <= float(q.u):
			if t >= float(q.d):
				return planted(q, k, c, t)
			var q0: Dictionary = P[i - 1]
			if not q.has("amp"):
				var amp := 0.0
				for n in 11:
					var s := 0.10 + 0.08 * n
					var f := airf(c, k, q0, q, lerpf(q0.u, q.d, s))
					for r: float in [-0.12, 0.0, 0.15]:
						var v: Vector3 = (f[0] as Vector3) + (f[1] as Vector3) * r
						amp = maxf(amp, (over(v.x, v.y) + 0.030 * sin(PI * s) - v.z) / hump(s))
				q["amp"] = minf(amp, 0.36)
			var o := airf(c, k, q0, q, t)
			o[0] = (o[0] as Vector3) + Z * float(q.amp) * hump(o[5])
			return o
	return planted(P[-1], k, c, t)

static func hump(s: float) -> float:
	return R.ss(0.0, 0.34, s) * (1.0 - R.ss(0.62, 1.0, s))

static func airf(c: Dictionary, k: String, q0: Dictionary, q: Dictionary, t: float) -> Array:
	var A := planted(q0, k, c, q0.u)
	var E := planted(q, k, c, q.d)
	var fA := Q.plant(q0, k, c, q0.u)
	var fE := Q.plant(q, k, c, q.d)
	var o := Q.foot(c, k, t)
	var s: float = o[5] if o.size() > 5 else (t - float(q0.u)) / (float(q.d) - float(q0.u))
	var e := s * s * (3.0 - 2.0 * s)
	var w: Vector3 = (o[0] as Vector3) + ((A[0] as Vector3) - (fA[0] as Vector3)).lerp((E[0] as Vector3) - (fE[0] as Vector3), e)
	var g := surf((q0.s as Vector3).x, (q0.s as Vector3).y).lerp(surf((q.s as Vector3).x, (q.s as Vector3).y), e)
	var y: float = o[1]
	var up := Vector3(-g.y, -g.z, 1).normalized()
	var f := Vector3(cos(y), sin(y), 0)
	var fw := (f - up * f.dot(up)).normalized()
	var a: float = o[2]
	return [w, fw * cos(a) + up * sin(a), up * cos(a) - fw * sin(a), "", null, s, y]

static func ride(P: Vector2, h: float) -> float:      # height the hips ride at: the ground, averaged over a stride
	if P.x < -13.6 or P.x > -1.5 or absf(P.y - 0.8) > 3.8:
		return 0.0
	var o := 0.0
	var d := Vector2(cos(h), sin(h))
	for i in range(-6, 7):
		var p := P + d * 0.11 * i
		var z := surf(p.x, p.y).x
		o += z * (7.0 - absf(i)) / 49.0
	return o

static func reachable(c: Dictionary, k: String, t: float, s: Vector3) -> bool:
	var P := Q.pos(c, t)
	var b := Basis(Z, Q.key(c, "h", t)) * Vector3(0.0, 0.125 if k == "l" else -0.125, 0)
	var g := surf(s.x, s.y).x
	if ride(P, Q.key(c, "h", t)) + 0.60 - g < 0.40 and t > float(c.go[0].a) + 0.3:      # the body has dropped past the foot
		return false
	return Vector3(P.x + b.x - s.x, P.y + b.y - s.y, ride(P, Q.key(c, "h", t)) + 0.80 - g - 0.12).length() < 0.99

static func fit(c: Dictionary) -> Dictionary:      # down a step: the foot lands when the leg can reach, and leaves before it has to stretch
	for k: String in ["l", "r"]:
		for q: Dictionary in c.pl[k]:
			var s: Vector3 = q.s
			if s.x < -13.5 or s.x > -6.0 or absf(s.y - 0.8) > 3.6:
				continue
			var d0: float = q.d
			var u0: float = q.u
			var n := 0
			while d0 > 0.0 and n < 12 and u0 - float(q.d) > 0.09 and not reachable(c, k, q.d, s):
				q.d = float(q.d) + 0.01
				n += 1
			n = 0
			while u0 < 90.0 and n < 14 and float(q.u) - maxf(float(q.d), 0.0) > 0.08 and not reachable(c, k, q.u, s):
				q.u = float(q.u) - 0.01
				n += 1
	return c

static func sink(c: Dictionary, t: float, pel: Vector3) -> float:      # the hips come down before the long step, not in it
	var P0 := Q.pos(c, t)
	if P0.x < -14.0 or P0.x > -6.2 or absf(P0.y - 0.8) > 4.0:
		return 0.0
	var o := 0.0
	for j in range(-2, 3):
		var u := t + j * 0.05
		var P := Q.pos(c, u)
		var h := Q.key(c, "h", u)
		var b := Basis(Z, h)
		var hz := ride(P, h) + pel.z
		var worst := 0.0
		for k: String in ["l", "r"]:
			var f := foot(c, k, u)
			var a: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * 0.12
			var hp := Vector3(P.x, P.y, hz) + b * Vector3(pel.x, pel.y + (-0.125 if k == "l" else 0.125), 0)
			var e := Vector2(hp.x - a.x, hp.y - a.y).length()
			worst = maxf(worst, hp.z - a.z - sqrt(maxf(0.0, 1.0 - e * e)))
		o += worst * (3 - absi(j)) / 9.0
	return minf(o * 1.3, 0.24) * R.ss(6.2, 7.6, -P0.x)

static func man(c: Dictionary, t: float) -> Dictionary:      # Q.actor on this ground
	var d := Q.actor(c, t)
	var P := Q.pos(c, t)
	if P.x < -14.2 or P.x > -1.0 or absf(P.y - 0.8) > 4.4:
		return d
	var H := Q.key(c, "h", t)
	var inv := Basis(Z, -H)
	var rz := ride(P, H)
	d.pel = d.pel as Vector3
	d.pel.z -= sink(c, t, d.pel)
	for k: String in ["l", "r"]:
		var f := foot(c, k, t)
		d["f" + k] = inv * ((f[0] as Vector3) - Vector3(P.x, P.y, rz))
		var fx: Vector3 = inv * (f[1] as Vector3)
		var fz: Vector3 = inv * (f[2] as Vector3)
		d["f" + k + "yaw"] = atan2(fx.y, fx.x)
		d["f" + k + "pitch"] = asin(clampf(fx.z, -1.0, 1.0))
		var g := surf(P.x, P.y)
		if absf(g.y) + absf(g.z) > 1e-4:
			d["f" + k + "B"] = Basis(fx, fz.cross(fx), fz)
		d["c" + k] = f[3]
		if f[4] != null:
			d["pins"] = {"toe " + k: inv * ((f[4] as Vector3) - Vector3(P.x, P.y, rz))}
	for n in 3:
		var F := R.frames(d)
		for k: String in ["l", "r"]:
			if String(d["c" + k]) == "":
				var v: Vector3 = (F["ankle_goal_" + k] as Vector3) - (F["hip_" + k] as Vector3)
				if v.length() > 1.0:
					d["f" + k] = (d["f" + k] as Vector3) - v.normalized() * (v.length() - 1.0)
				var top := -maxf(0.30, sqrt(maxf(0.0, 0.2116 - v.x * v.x - v.y * v.y)))      # no knee folds up past the hip
				if v.z > top:
					d["f" + k] = (d["f" + k] as Vector3) + Z * (top - v.z)
	Q.legs(d)
	d["root"] = Transform3D(Basis(Z, H), Vector3(P.x, P.y, rz))
	return R.full(d)

# ---------------------------------------------------------------- who does what
## at = where he comes to a stop (world axes, see U), "in" = where he starts running, t = when he stops, end = when he is hit, by = who does it, push
static func foes() -> Array:
	return [
		{"in": [-25.5, 11.5], "at": [-20.3, 11.5], "t": 11.55, "end": 12.02, "push": Vector3(-2.0, 0.3, 0.3), "mark": [-9.5, 10.5]},
		{"in": [-25.5, 4.8], "at": [-20.6, 6.2], "t": 12.35, "end": 13.05, "push": Vector3(-1.6, -0.9, 0.2), "mark": [-9.0, 8.5]},
		{"in": [-15.5, 26.0], "at": [-13.6, 20.6], "t": 11.75, "end": 12.30, "push": Vector3(-2.2, 2.0, 0.5), "mark": [-7.0, 13.0]},
		{"in": [21.0, 17.5], "at": [14.0, 15.8], "t": 15.05, "end": 15.96, "push": Vector3(1.8, 0.8, 0.2), "mark": [4.5, 11.0]},
		{"in": [-26.0, 1.0], "at": [-20.8, 1.6], "t": 15.40, "end": 16.22, "push": Vector3(-1.9, -0.2, 0.3), "mark": [-11.5, 3.5]},
		{"in": [10.0, 26.0], "at": [6.8, 20.8], "t": 15.60, "end": 16.55, "push": Vector3(0.9, 1.4, 0.2), "mark": [3.4, 14.0]},
		{"in": [22.0, 7.0], "at": [15.0, 8.2], "t": 16.60, "end": 17.30, "push": Vector3(1.9, -0.1, 0.2), "mark": [7.0, 8.0]},
		{"in": [-26.0, 15.0], "at": [-20.2, 15.8], "t": 17.20, "end": 18.05, "push": Vector3(-1.7, 0.5, 0.2), "mark": [-9.0, 13.0]},
		{"in": [21.0, -9.0], "at": [15.3, -8.2], "t": 19.10, "end": 19.95, "push": Vector3(1.6, -0.9, 0.3), "mark": [9.0, -2.0]},
		{"in": [-26.0, 8.4], "at": [-17.8, 7.2], "t": 19.75, "end": 19.30, "push": Vector3(-0.4, -0.3, 0.2), "mark": [-12.0, 6.0]},
		{"in": [-9.0, 27.0], "at": [-7.4, 21.6], "t": 17.65, "end": 18.72, "push": Vector3(-0.9, 2.6, 0.5), "mark": [-4.0, 14.5]}]

## in: rack he stands in; mv = [from, to, points, knee, extra]; fire = [t, rounds, foe | place]
static func plan() -> Array:
	return [
		{"nm": "A1", "p": Vector2(-8.30, -0.10), "h0": PI, "hot": 1, "mv": [[10.36, 11.45, [Vector2(-9.6, -0.05), Vector2(-12.35, -1.05)], 0.0, {"wr": 1, "to": 0}], [13.55, 14.75, [U(-12.9, 9.2)], 1.0, {"wr": 1, "to": 1}]],
			"fire": [[11.58, 3, 0], [11.90, 3, 0], [12.62, 3, 1], [12.96, 2, 1], [15.10, 3, U(-24.0, 9.0)], [16.60, 2, U(-24.0, 9.6)], [18.95, 3, U(-24.0, 9.0)]]},
		{"nm": "A2", "p": Vector2(-8.30, 1.80), "h0": PI, "hot": 1, "mv": [[10.42, 11.50, [Vector2(-9.6, 1.85), Vector2(-12.30, 3.45)], 0.0, {"wr": 1, "to": 2}], [14.65, 15.95, [Vector2(-15.7, 6.9)], 0.0, {"wr": 1, "to": 10}]],
			"fire": [[11.68, 3, 2], [12.16, 3, 2], [16.35, 2, U(-9.0, 24.0)], [17.80, 3, 10], [18.15, 3, 10], [18.62, 3, 10], [20.10, 2, U(-8.0, 24.0)]]},
		{"nm": "E10", "p": Vector2(-7.20, 1.90), "h0": PI, "mv": [[11.30, 17.55, [Vector2(-9.6, 1.9), Vector2(-13.6, 2.2), Vector2(-14.0, 6.6), Vector2(-9.6, 11.2), Vector2(0.0, 11.0), Vector2(6.0, 10.4), U(11.3, -3.4)], 0.0, {"to": 8}]],
			"fire": [[18.15, 2, U(20.0, -10.0)], [19.42, 3, 8], [19.86, 3, 8]]},
		{"nm": "E9", "p": Vector2(-7.20, -0.20), "h0": PI, "mv": [[11.42, 16.80, [Vector2(-9.6, -0.05), Vector2(-13.8, 1.3), Vector2(-14.8, 6.6), Vector2(-10.0, 12.2), Vector2(-1.0, 11.8), U(12.2, 2.6)], 1.0, {"to": 6}]],
			"fire": [[17.10, 3, 6], [18.50, 2, U(21.0, 2.0)], [20.35, 2, U(21.0, 1.0)]]},
		{"nm": "E6", "p": Vector2(-6.30, 1.90), "h0": PI, "mv": [[11.84, 16.40, [Vector2(-9.6, 1.9), Vector2(-13.4, 2.3), Vector2(-13.8, 6.8), Vector2(-9.2, 12.0), U(10.4, 8.6)], 1.0, {"to": 6}]],
			"fire": [[16.72, 3, 6], [17.20, 3, 6], [18.90, 2, U(19.0, 12.0)]]},
		{"nm": "E4", "p": Vector2(-6.30, -0.20), "h0": PI, "mv": [[12.22, 15.50, [Vector2(-9.6, -0.05), Vector2(-13.6, 1.4), Vector2(-14.6, 6.0), U(1.6, 15.4)], 1.0, {"to": 5}]],
			"fire": [[15.75, 3, 5], [16.05, 2, 5], [16.45, 3, 5], [18.30, 2, U(5.0, 23.5)]]},
		{"nm": "E3", "p": Vector2(-5.40, 1.90), "h0": PI, "mv": [[12.72, 15.20, [Vector2(-9.6, 1.9), Vector2(-12.6, 1.9), Vector2(-18.2, 0.6)], 1.0, {"to": 7}]],
			"fire": [[15.60, 3, U(-24.0, 16.5)], [16.45, 2, U(-24.0, 15.4)], [17.45, 3, 7], [17.95, 3, 7], [19.55, 2, U(-24.0, 16.0)]]},
		{"nm": "E8", "p": Vector2(-5.40, -0.20), "h0": PI, "mv": [[12.98, 15.85, [Vector2(-9.6, -0.05), Vector2(-12.6, -0.5), Vector2(-13.0, -5.6), U(-13.7, 1.6)], 0.0, {"to": 4}]],
			"fire": [[16.12, 3, 4], [17.55, 2, U(-24.0, 0.0)], [19.9, 2, U(-24.0, 0.5)]]},
		{"nm": "ARM", "p": Vector2(-4.50, -0.20), "h0": PI, "one": 1, "mv": [[13.50, 17.35, [Vector2(-9.6, 0.1), Vector2(-12.7, -0.6), U(-13.9, 5.6)], 0.0, {"to": 9}]],
			"fire": [[17.85, 1, U(-24.0, 7.6)], [18.96, 1, 9], [19.24, 1, 9]]},
		{"nm": "OUT", "p": Vector2(-3.55, 4.75), "h0": 1.35, "out": 1, "mv": [[13.75, 15.00, [Vector2(-4.6, 8.7)], 1.0, {"wr": 1, "to": 3}]],
			"fire": [[15.88, 3, 3], [17.00, 2, U(18.0, 17.5)], [18.45, 2, U(18.0, 16.0)]]}]

static var acts: Array = []
static var rounds: Array = []
static var falls: Array = []
static var guns: Array = []
static var F_: Array = []

static func aimpt(q, t := -1.0) -> Vector3:
	if q is Vector2:
		return Vector3(q.x, q.y, 0.95)
	var f: Dictionary = F_[int(q)]
	var a: Vector2 = f.at
	if t > 0.0 and float(f.end) < float(f.t):      # on the run: where he will be
		a += f.go * V_RUN * (t + 0.04 - float(f.end))
	return Vector3(a.x, a.y, 1.16)

static func cast() -> void:
	if not acts.is_empty():
		return
	setup()
	frame()
	F_ = foes()
	for f: Dictionary in F_:
		for k in ["in", "at", "mark"]:
			f[k] = U(f[k][0], f[k][1])
		f.push = Basis(Z, -deg_to_rad(HW)) * (f.push as Vector3)
		var a: Vector2 = f.at
		var v: Vector2 = a - (f.in as Vector2)
		f["go"] = v.normalized()
		f["b"] = []
		var t: float = float(f.t) + 0.30
		while t < float(f.end):
			f.b.append([t, 4])
			t += 0.72
		if float(f.end) < float(f.t):      # caught on the run
			f["at"] = a - f.go * V_RUN * (float(f.t) - float(f.end) - 0.25)
	for q: Dictionary in plan():
		acts.append(fit(settle(make(q))))
	for n in 3:
		for i in acts.size():
			lay(i)
	for i in acts.size():
		var c: Dictionary = acts[i]
		for j in c.shots.size():
			var t0: float = c.shots[j]
			var p := rob(i, t0)
			var m: Dictionary = R.pistol_muzzle(p) if c.has("one") else R.rifle_muzzle(p)
			rounds.append({"t": t0, "i": i, "p": m.p, "d": (m.x as Vector3).normalized(), "y": m.y, "port": m.port, "L": ((c.mark[j] as Vector3) - (m.p as Vector3)).length(), "tr": c.has("one") or (c.tr as Array).has(j), "j": j})
	for i in F_.size():
		var f: Dictionary = F_[i]
		var p := foe_up(i, f.end)
		var u: Vector3 = f.push
		var run: Vector3 = Vector3(f.go.x, f.go.y, 0) * V_RUN * clampf((float(f.t) - float(f.end)) * 4.0, 0.0, 0.85)
		falls.append(V.ragdoll(p, {"all": u * 0.35 + run, "chest": u, "sh_l": u * 0.8, "neck": u * 0.8, "crown": u * 0.4}, 2.4, {"tone": 0.4, "fade": 0.22}))
		guns.append(V.toss(V.gun_x(p), u * 0.3 + run * 0.8 + Z * 0.7, Vector3(1.4, 2.6 - i % 3, 1.0), 2.0))

static func lay(i: int) -> void:
	var c: Dictionary = acts[i]
	if c.has("one"):
		return
	for b: Dictionary in c.bs:
		var m: Dictionary = R.rifle_muzzle(rob(i, b.t))
		var w: Vector3 = b.at - (m.p as Vector3)
		var x: Vector3 = m.x
		var f := w.length() / (w.length() + 1.15)
		b["ay"] = float(b.ay) + f * wrapf(atan2(w.y, w.x) - atan2(x.y, x.x), -PI, PI)
		b["gp"] = float(b.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(x.z, -1.0, 1.0)))
	aimkeys(c)

static func aimkeys(c: Dictionary) -> void:
	var ay: Array = c.ay0.duplicate()
	var gp: Array = [[0.0, 0.0]]
	for b: Dictionary in c.bs:
		var a: float = b.t - 0.06
		var e: float = b.t + 0.08 * int(b.n) + 0.06
		var sw: float = maxf(a - 0.30, float(ay[-1][0]) + 0.01)
		if sw < a - 0.02:
			ay.append([sw, ay[-1][1]])
			gp.append([sw, gp[-1][1]])
		ay.append_array([[a, b.ay], [e, b.ay]])
		gp.append_array([[a, b.gp], [e, b.gp]])
	for q: Array in c.rel:      # on the move the gun comes back to the middle
		var o: Array = []
		var done := false
		for k: Array in ay:
			if float(k[0]) > float(q[0]) and not done:
				o.append_array([[q[0], Q.c1(ay, q[0])], [q[1], 0.0]])
				done = true
			if float(k[0]) <= float(q[0]) or float(k[0]) > float(q[1]):
				o.append(k)
		if not done:
			o.append_array([[q[0], ay[-1][1]], [q[1], 0.0]])
		ay = o
	c["ay"] = ay
	c["gp"] = gp

static func make(q: Dictionary) -> Dictionary:
	var a := q.duplicate()
	var at: Vector2 = q.p
	var go: Array = []
	var h: Array = [[0.0, q.h0]]
	var hot0: bool = q.has("hot")
	var w: Array = [[0.0, 1.0 if hot0 or q.has("out") else 0.0]]
	var k: Array = [[0.0, 0.0]]
	var bs: Array = []
	var rel: Array = []
	var lk: Array = [[0.0, 0.0]]
	var kn := 0.0
	for f: Array in q.fire:
		bs.append({"t": float(f[0]), "n": int(f[1]), "at": aimpt(f[2], f[0]), "ay": 0.0, "gp": 0.0})
	for j in (q.mv as Array).size():
		var r: Array = q.mv[j]
		var o: Dictionary = r[4]
		var s: float = r[0]
		var e: float = r[1]
		var pts: Array = [at] + (r[2] as Array)
		var len := 0.0
		for i in pts.size() - 1:
			len += (pts[i] as Vector2).distance_to(pts[i + 1])
		var steps := maxi(2, int(round((e - s) / lerpf(0.37, 0.285, clampf((len / (e - s) - 1.6) / 2.4, 0.0, 1.0)))))
		go.append({"a": s, "b": e, "n": steps, "ft": "r" if j % 2 else "l", "ra": minf(0.45, (e - s) * 0.35), "rb": minf(0.5 + 0.6 * clampf((len / (e - s) - 4.5) / 1.5, 0.0, 1.0), (e - s) * 0.35), "v0": 0.0, "pts": pts})
		var to: Vector3 = aimpt(o.to)
		var hf := atan2(to.y - pts[-1].y, to.x - pts[-1].x)
		var tmp := {"go": [go[-1].duplicate(true)]}
		Q.compile(tmp)
		h.append([s - 0.08, h[-1][1]])
		if o.has("wr"):      # gun up all the way: it turns to its field while it moves
			h.append([e - 0.05, float(h[-1][1]) + wrapf(hf - float(h[-1][1]), -PI, PI)])
		else:
			var t := s + 0.20
			while t < e - 0.46:
				var v := Q.pos(tmp, t + 0.10) - Q.pos(tmp, t - 0.04)
				h.append([t, float(h[-1][1]) + wrapf(v.angle() - float(h[-1][1]), -PI, PI)])
				t += 0.14
			h.append([e + 0.04, float(h[-1][1]) + wrapf(hf - float(h[-1][1]), -PI, PI)])
			w.append_array([[e - 0.42, 0.0], [e - 0.02, 1.0]])
			var g := 1.0 if j % 2 == 0 else -1.0
			for x in 4:      # eyes sweep while it runs
				var tt := s + 0.9 + 1.3 * x
				if tt + 0.8 < e - 0.5:
					lk.append_array([[tt, 0.0], [tt + 0.16, 0.5 * g], [tt + 0.62, 0.45 * g], [tt + 0.80, 0.0]])
					g = -g
		if j > 0:
			rel.append([s - 0.14, s + 0.2])
		if kn > 0.0:
			k.append_array([[s - 0.14, 1.0], [s + 0.26, 0.0]])
		kn = r[3]
		if kn > 0.0:
			k.append_array([[e - 0.10, 0.0], [e + 0.36, 1.03], [e + 0.48, 1.0]])
		at = pts[-1]
	a.erase("mv")
	a["go"] = go
	a["h"] = h
	a["w"] = w
	a["k"] = k
	a["lo"] = [[0.0, 1.0]]
	a["look"] = lk
	a["lk"] = [[0.0, -0.05]]
	a["seed"] = float((q.p as Vector2).x) * 7.0 + float((q.p as Vector2).y)
	a["ay0"] = [[0.0, 0.0]]
	a["rel"] = rel
	a["bs"] = bs
	var mk: Array = []
	for b: Dictionary in bs:
		for i in int(b.n):
			mk.append(b.at + Vector3(0, 0.08 * sin(i * 2.1 + b.t * 9.0), 0.06 * sin(i * 3.7 + b.t * 5.0)))
	a["shots"] = Q.bursts(q.fire)
	a["mark"] = mk
	a["tr"] = Q.trac(q.fire)
	aimkeys(a)
	return Q.compile(a)

# ---------------------------------------------------------------- one robot
static func rob(i: int, t: float) -> Dictionary:
	var c: Dictionary = acts[i]
	c["hu"] = R.ss(T_DOOR - 0.6, T_DOOR, t)
	if c.has("out") and t < T_OUT + 1.15:
		return climb(c, t)
	var p := man(c, t)
	if c.has("one"):
		return one(c, p, t)
	return p

## Lost its left arm at the elbow; the rifle is on its back, the pistol does the work.
static func one(c: Dictionary, d: Dictionary, t: float) -> Dictionary:
	var up := R.ss(17.10, 17.45, t)
	var H := Q.key(c, "h", t)
	var X: Transform3D = d.root
	var ay := 0.0
	var pit := 0.0
	for b: Dictionary in c.bs:      # from mark to mark: a hard swing, then still
		var e := X.affine_inverse() * (b.at as Vector3) - R.eye(d)
		var w := R.ss(float(b.t) - 0.42, float(b.t) - 0.16, t)
		ay = lerpf(ay, atan2(e.y, e.x), w)
		pit = lerpf(pit, atan2(e.z, Vector2(e.x, e.y).length()), w)
	var k := Q.kicks(c.shots, t - 0.02, 0.045)
	var slow := Q.kicks(c.shots, t - 0.02, 0.12)
	d.cyaw = lerpf(float(d.cyaw), -0.45 + 0.8 * ay, up) + 0.018 * k
	d.cpitch = lerpf(float(d.cpitch) - 0.10, -0.18, up) + 0.02 * slow
	d.croll = float(d.croll) - 0.06
	d.hyaw = lerpf(float(d.hyaw), ay, up)
	d.hpitch = lerpf(float(d.hpitch), pit - 0.08, up)
	d.hroll = -0.05
	d.hoff = Vector3(0.035, 0.010, -0.030).rotated(Z, ay) * up
	var flip := 0.20 * k + 0.025 * slow
	var f0 := R.fwd(ay, pit)
	var e := R.eye(d)
	for n in 3:      # the bore, not the eye, has to bear on the mark
		e = R.eye(d)
		f0 = R.fwd(ay, pit)
		var last := {}
		for b: Dictionary in c.bs:
			if t > float(b.t) - 0.16:
				last = b
		if last.is_empty():
			break
		var g := X.affine_inverse() * (last.at as Vector3) - (e + f0 * 0.56 + Z * -0.030)
		ay = atan2(g.y, g.x)
		pit = atan2(g.z, Vector2(g.x, g.y).length())
	f0 = R.fwd(ay, pit)
	var aim := R.item(e + f0 * (0.560 - 0.036 * k) + Z * (-0.052 + 0.014 * k), f0 * cos(flip) + Z * sin(flip), Z * cos(flip) - f0 * sin(flip))
	var F: Dictionary = R.frames(d)
	var lowd := (Vector3(0.62, 0.10, -0.78)).normalized()
	var low := R.item((F.shoulder_r as Vector3) + Vector3(0.36, -0.02, -0.38), lowd, Vector3(0.78, 0, 0.62))
	d.pistol = R.mix_item(low, aim, up)
	d.rh = "pistol"
	d.lh = "rifle"
	d.poler = Vector3(-0.10, 0.75, -0.75).rotated(Z, ay)
	for n in 4:
		var v: Vector3 = (R.frames(d).shoulder_r as Vector3) - (R.grip(d, "pistol", "r").p as Vector3)
		if v.length() > 0.600:
			d.pistol.p += v.normalized() * (v.length() - 0.600)
	var ch: Dictionary = F.chest
	d.rp = B.bp(ch, Vector3(-0.176, -0.215, 0.440))
	d.rd = B.bd(ch, Vector3(0.05, 0.52, -0.85))
	d.ru = B.bd(ch, Vector3(0.0, -0.85, -0.52))
	var ph := TAU * Q.phase(c, t)
	var ud := Vector3(0.12 + 0.24 * cos(ph), -0.34, -1.0).normalized()
	d.lh = {"p": (F.shoulder_l as Vector3) + ud * 0.603, "x": ud, "z": Vector3(0, -1, 0), "curl": 0.5}
	d.polel = Vector3(-1.0, -0.2, 0.0)
	d.hide = ["arml"]
	d.lit = 1.0 if hs(floorf(t * 20.0), 81.0) > 0.12 else 0.4
	return R.full(d)

static func stump(S: Array, T: Dictionary, p: Dictionary, t: float) -> void:      # the cut upper arm, torn cables, sparks (pose p in scene space)
	var X: Transform3D = p.root
	var q := p.duplicate()
	q.erase("root")
	var f := R.frames(q, T)
	var s: Vector3 = f.shoulder_l
	var el: Vector3 = B.ik(s, q.lh.p, B.UA, B.FA, q.polel)[0]
	var ax := (el - s).normalized()
	var n := S.size()
	B.lit = float(p.lit)
	var tmp: Array = []
	B.arm(tmp, T, f.chest, q.lh.p, q.polel, -1.0, true)
	for pt: Dictionary in tmp:
		pt.f = pt.f.filter(func(v): return ((v.c as Vector3) - el).dot(ax) < -0.075)
		pt.dec = pt.dec.filter(func(v): return ((v.a if v.has("a") else v.w[0]) as Vector3 - el).dot(ax) < -0.085)
		S.append(pt)
	B.lit = 1.0
	_sums(S.slice(n))
	var pt := M.part(S, 5)
	var u := ax.cross(Vector3(1, 0, 0)).normalized()
	var w := ax.cross(u)
	for i in 5:
		var a := i * TAU / 5.0 + 0.4
		var o := (u * cos(a) + w * sin(a)) * 0.030
		var c0 := el - ax * 0.095 + o
		var c1 := c0 + ax * 0.08 + o * 0.5
		B.cable(pt, T, [c0, c1, c1 + ax * 0.03 + o * 0.6 - Z * (0.05 + 0.01 * i)], 0.0065, [B.CB, R.flat(Color8(150, 40, 30)), B.ST][i % 3])
	R._move(S, n, S.size(), X)
	for j in 2:
		var t0 := (floorf(t * 1.7) - j) / 1.7
		R.sparks(S, T, X * el, t - t0 - 0.2 * hs(t0, 3.0), 9, 1.9, X.basis * (ax + Vector3(-0.2, -0.5, 0.2)), 0.36, int(t0 * 10.0))

# ---------------------------------------------------------------- the one that comes out through the side
const T_OUT := 12.35      # it lets go of the hull
static func climb(c: Dictionary, t: float) -> Dictionary:
	var end := man(c, T_OUT + 1.15)      # where it stands afterwards
	var E: Transform3D = end.root
	var face := E.basis.get_euler().z
	var s0 := L * Vector3(-3.95, 1.20, D.FLOOR)      # inside
	var s1 := L * Vector3(-4.02, 1.86, D.FLOOR)      # on the torn edge
	var a := R.ss(0.0, 1.0, (t - 11.05) / 0.75)
	var in_ := Transform3D(Basis(Z, face), s0.lerp(s1, a))
	var squat := R.combat(0.0)
	var g := R.ss(11.3, 11.8, t)
	squat.pel = Vector3(-0.10, 0.0, lerpf(0.88, 0.66, g))
	squat.ppitch = lerpf(-0.15, -0.38, g)
	squat.cpitch = lerpf(-0.25, -0.52, g)
	squat.hpitch = lerpf(-0.05, -0.02, g)
	squat.hyaw = 0.45 * sin(clampf((t - 11.55) / 0.55, 0.0, 1.0) * TAU) * R.ss(11.5, 11.6, t)
	squat.fl = Vector3(0.20, -0.15, 0)
	squat.fr = Vector3(-0.24, 0.15, 0)
	squat.rp = Vector3(0.15, 0.13, lerpf(1.18, 0.95, g))
	squat.rd = Vector3(0.80, -0.35, -0.48)
	squat.ru = Vector3(0.4, -0.2, 0.9)
	var grp: Vector3 = in_.affine_inverse() * (L * Vector3(-3.10, 2.02, 4.72))      # left hand on the torn frame
	if t < T_OUT:
		var u := R.ss(T_OUT - 0.30, T_OUT, t)      # it gathers itself and pushes off
		squat.pel += Vector3(0.24, 0, -0.10 + 0.26 * u) * u
		var hold := R.ss(11.25, 11.6, t) * (1.0 - R.ss(T_OUT - 0.10, T_OUT, t))
		Q.reach(squat)
		var F := R.frames(squat)
		var sh: Vector3 = F.shoulder_l
		var h := sh + (grp - sh).limit_length(0.58)
		var it := {"p": h, "x": (h - sh).normalized(), "z": Vector3(0.6, 0.6, 0.3), "curl": 0.9}
		squat.lh = R.mix_item(R.grip(squat, "rifle", "l"), it, hold)
		squat["root"] = in_
		squat.cl = ""
		squat.cr = ""
		return R.full(squat)
	# the hop: thrown out and down, lands on both feet, takes it in the knees
	var d := t - T_OUT
	var p0 := s1 + Basis(Z, face) * Vector3(0.12, 0, 0)
	var p1 := E.origin
	var drop := p0.z - p1.z
	var vz := 1.25
	var tf := (vz + sqrt(vz * vz + 2.0 * 9.81 * drop)) / 9.81
	var air := R.combat(0.0)
	air.pel = Vector3(-0.02, 0, 0.84)
	air.ppitch = -0.28
	air.cpitch = -0.40
	air.hpitch = -0.18
	air.fl = Vector3(0.16, -0.15, 0.10)
	air.fr = Vector3(-0.14, 0.15, 0.16)
	air.flpitch = -0.25
	air.frpitch = -0.45
	air.rp = squat.rp + Vector3(0, 0, 0.18)
	air.rd = squat.rd
	air.ru = squat.ru
	var land := end.duplicate()
	land.erase("root")
	land.erase("pins")
	if d < tf:
		var q := R.mix(squat, air, R.ss(0.0, 0.16, d))
		q = R.mix(q, _absorb(land, 0.10), R.ss(tf - 0.20, tf, d))
		q["root"] = Transform3D(Basis(Z, face), Vector3(lerpf(p0.x, p1.x, d / tf), lerpf(p0.y, p1.y, d / tf), p0.z + vz * d - 4.905 * d * d))
		q.cl = ""
		q.cr = ""
		Q.reach(q)
		return R.full(q)
	var e := d - tf
	var dip: float = 0.10 + 0.20 * sin(minf(e / 0.16, 1.0) * PI * 0.5)
	dip = dip * (1.0 - R.ss(0.18, 0.62, e))
	var q := _absorb(land, dip)
	Q.reach(q)
	q["root"] = E
	return R.full(q)

static func _absorb(p: Dictionary, k: float) -> Dictionary:
	var q := p.duplicate()
	q.pel = (p.pel as Vector3) - Vector3(0.25 * k, 0, k)
	q.ppitch = float(p.ppitch) - 0.7 * k
	q.cpitch = float(p.cpitch) - 1.1 * k
	q.hpitch = float(p.hpitch) + 0.3 * k
	q.rp = (p.rp as Vector3) - Vector3(-0.35 * k, 0, 1.15 * k)
	return q

# ---------------------------------------------------------------- one drags another
const DC = preload("drag_cripple.gd")
const PAIR := [14.10, 21.40]
static var _haul: Array = []
static func haul(t: float) -> float:      # metres pulled
	var u := clampf(t - float(PAIR[0]), 0.0, float(PAIR[1]) - float(PAIR[0]))
	var T1: float = float(PAIR[1]) - float(PAIR[0])
	var v := 1.36
	var a := 0.7
	if u < a:
		return 0.5 * v * u * u / a
	if u < T1 - 0.9:
		return v * (u - a * 0.5)
	var e := u - (T1 - 0.9)
	return v * (T1 - 0.9 - a * 0.5) + v * (e - 0.5 * e * e / 0.9)

static func lane(s: float) -> Vector2:      # where the puller is
	if _haul.is_empty():
		var P: Array = [Vector2(-4.0, 0.86), Vector2(-6.0, 0.86), Vector2(-9.4, 0.90), Vector2(-12.4, 0.70), Vector2(-14.8, -0.9), Vector2(-16.0, -2.4)]
		var l := 0.0
		_haul = [[0.0, P[1]]]
		for i in range(1, P.size() - 1):
			for j in range(1, 21):
				var q: Vector2 = (P[i] as Vector2).cubic_interpolate(P[i + 1], P[i - 1], P[mini(i + 2, P.size() - 1)], j / 20.0)
				l += q.distance_to(_haul[-1][1])
				_haul.append([l, q])
	if s < 0.0:
		return Vector2(-6.0 - s, 0.86)
	for i in range(1, _haul.size()):
		if s <= float(_haul[i][0]):
			return (_haul[i - 1][1] as Vector2).lerp(_haul[i][1], (s - float(_haul[i - 1][0])) / maxf(1e-5, float(_haul[i][0]) - float(_haul[i - 1][0])))
	return _haul[-1][1]

## The puller's feet: each footfall is laid once, on the straight line it had at that moment, and stays there though the lane bends and drops.
static var _tread := {}
static func _straight(q: Dictionary, s: float, f: Vector3) -> Vector3:
	var x: Vector2 = q.x
	var P: Vector2 = (q.P as Vector2) - x * (s - float(q.s))
	var w := Vector3(P.x, P.y, 0) + Basis(Z, x.angle()) * f
	w.z = f.z + float(q.z)
	return w

static func tread(k: String, s: float, p: Dictionary) -> Array:
	if not _tread.has(k):
		var o: Array = []
		var end := haul(99.0)
		var a := -1.0
		var n := int(ceil((end + 2.0) / 0.01))
		for i in range(-100, n + 1):
			var u := i * 0.01
			var on: bool = String(DC.puller(u)["c" + k]) != ""
			if on and a < 0.0 and (o.is_empty() or u > float(o[-1].b)):
				a = u + 10.0
			if a >= 0.0 and (not on or i == n):
				var q := {"a": a - 10.0, "b": u - 0.01}
				q["s"] = clampf((float(q.a) + float(q.b)) * 0.5, 0.0, end)
				q["P"] = lane(q.s)
				q["x"] = (lane(float(q.s) - 1.0) - lane(q.s)).normalized()
				var f: Vector3 = DC.puller(q.s)["f" + k]
				q["z"] = 0.0
				var w := _straight(q, q.s, f)
				q["z"] = surf(w.x, w.y).x
				o.append(q)
				a = -1.0
		_tread[k] = o
	var f: Vector3 = p["f" + k]
	var L_: Array = _tread[k]
	for i in L_.size():
		var q: Dictionary = L_[i]
		if s <= float(q.b) + 1e-4:
			if s >= float(q.a) - 1e-4 or i == 0:
				return [_straight(q, s, f), (q.x as Vector2).angle()]
			var q0: Dictionary = L_[i - 1]
			var u := (s - float(q0.b)) / (float(q.a) - float(q0.b))
			var e := R.ss(0.0, 1.0, u)
			var w := _straight(q0, s, f).lerp(_straight(q, s, f), e)
			w.z = f.z + lerpf(q0.z, q.z, R.ss(0.45, 1.0, u) if float(q.z) < float(q0.z) else R.ss(0.0, 0.55, u))
			return [w, lerp_angle((q0.x as Vector2).angle(), (q.x as Vector2).angle(), e)]
	var q: Dictionary = L_[-1]
	return [_straight(q, s, f), (q.x as Vector2).angle()]

static func pair(t: float) -> Array:
	var s := haul(t)
	var tl := s / DC.V
	var P := lane(s)
	var Pb := lane(s - 1.0)      # the load follows a metre behind
	var x2 := (Pb - P).normalized()
	var yaw := x2.angle()
	var p: Dictionary = DC.puller(tl)
	var c: Dictionary = DC.cripple(tl)
	# the load lies on whatever is under it: one height at its hips, one at its heels
	var d2 := lane(s - 1.75) - P
	var za := ride(P + x2 * 0.75, yaw)
	var zb := ride(P + x2 * 1.75, yaw)
	var pit := atan2(zb - za, 1.0)
	var yc := atan2((lane(s - 1.75) - lane(s - 0.7)).y, (lane(s - 1.75) - lane(s - 0.7)).x)
	var b := Basis(Z, yc) * Basis(Vector3(0, 1, 0), -pit)
	var hip := P + x2 * 0.83
	c["root"] = Transform3D(b, Vector3(hip.x, hip.y, za + 0.08 * (zb - za)) - b * Vector3(0.83, 0, 0))
	var rz := ride(P, yaw)
	var X := Transform3D(Basis(Z, yaw), Vector3(P.x, P.y, rz))
	for k: String in ["l", "r"]:
		var f := tread(k, s, p)
		p["f" + k] = X.affine_inverse() * (f[0] as Vector3)
		p["f" + k + "yaw"] = float(p["f" + k + "yaw"]) + wrapf(float(f[1]) - yaw, -PI, PI)
	var h: Vector3 = X.affine_inverse() * ((c.root as Transform3D) * DC.strap(tl))
	var sl: Vector3 = R.frames(p).shoulder_l
	var hp := h + Vector3(-0.060, -0.005, 0.085)
	var reach := (hp - sl).length()
	if reach > 0.59:
		p.pel = (p.pel as Vector3) + (hp - sl).normalized() * (reach - 0.59)
		p.rp = (p.rp as Vector3) + (hp - sl).normalized() * (reach - 0.59)
	p.lh = {"p": hp, "x": Vector3(0.50, 0.05, -0.86), "z": Vector3(0.80, -0.30, 0.45), "curl": 1.0}
	Q.legs(p)
	for n in 5:      # both hands stay inside the reach of the arms on the step down
		var F := R.frames(p)
		var v: Vector3 = (F.shoulder_r as Vector3) - (R.grip(p, p.rh, "r").p as Vector3)
		if v.length() > 0.598:
			p.rp = (p.rp as Vector3) + v.normalized() * (v.length() - 0.598)
	p["root"] = X
	return [R.full(p), R.full(c)]

static func everyone(t: float) -> Array:      # in W
	cast()
	var o: Array = []
	for i in acts.size():
		o.append(rob(i, t))
	o.append_array(pair(t))
	return o

static func squad(t: float) -> Array:
	cast()
	if t < float(ev.touch) + 0.3 or (t < T_DOOR and not off("pod5", t)):
		return []
	var g := ground(t)
	pan = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
	var X := pan * W
	var o := everyone(t)
	if t < float(ev.stop) + 1.3:      # still in their racks: they ride with the hull
		X = pan * shipX(t) * L.affine_inverse()
		for p: Dictionary in o:
			p["cl"] = ""
			p["cr"] = ""
			p.erase("pins")
	for p: Dictionary in o:
		p["root"] = X * (p.root as Transform3D)
	return o

# ================================================================ the soldiers who come to finish them
const V_RUN := 4.3
static func runner(d: float, v: float, sd: float) -> Dictionary:      # d = metres run
	var cyc := 2.70
	var ph := fposmod(d / cyc + sd, 1.0)
	var p := V.full({})
	var bob := cos(2.0 * TAU * (ph - 0.05))
	p.pel = Vector3(0.02, 0.0, 0.855 - 0.030 * bob)
	p.pyaw = 0.16 * cos(TAU * ph)
	p.ppitch = -0.20
	p.cyaw = -0.14 * cos(TAU * ph) + 0.08
	p.cpitch = -0.34 + 0.02 * bob
	p.hpitch = -0.04
	for k: String in ["l", "r"]:
		var q := fposmod(ph + (0.0 if k == "l" else 0.5), 1.0)
		var y := -0.095 if k == "l" else 0.095
		var x: float
		var z := 0.0
		var a := 0.0
		const DU := 0.32
		if q < DU:
			var u := q / DU
			x = lerpf(0.36, 0.36 - cyc * DU, u)
			a = 0.18 * (1.0 - R.ss(0.0, 0.2, u)) - 0.75 * R.ss(0.55, 1.0, u)
			z = 0.12 * R.ss(0.55, 1.0, u)
		else:
			var u := (q - DU) / (1.0 - DU)
			var x0 := 0.36 - cyc * DU
			x = lerpf(x0, 0.36, R.ss(0.0, 1.0, u)) - 0.12 * sin(PI * u) * (1.0 - u)
			z = lerpf(0.12, 0.0, u) + 0.34 * pow(sin(PI * pow(u, 0.85)), 1.3)
			a = lerpf(-0.75, 0.18, R.ss(0.25, 0.95, u))
		p["f" + k] = Vector3(x, y, z)
		p["f" + k + "pitch"] = a
	p.rp = Vector3(0.150, 0.140, 1.20 - 0.015 * bob)
	p.rd = Vector3(0.62, -0.62, -0.30)
	p.ru = Vector3(0.35, -0.25, 0.9)
	return p

static func foe_up(i: int, t: float) -> Dictionary:
	var f: Dictionary = F_[i]
	var at: Vector2 = f.at
	var go: Vector2 = f.go
	var tm: Vector2 = f.mark
	var arr: float = f.t
	var left := maxf(0.0, arr - t)      # brakes over the last 0.6 s
	var dist := V_RUN * (left - 0.3) if left > 0.6 else V_RUN * left * left / 1.2
	var c := at - go * dist
	if float(f.end) < arr:
		c = at + go * V_RUN * (t - float(f.end))
		dist = 10.0 - V_RUN * (t - arr)
	var yr := go.angle()
	var ya := (tm - at).angle()
	var w := R.ss(arr - 0.40, arr + 0.10, t)
	var p := runner(20.0 - dist, V_RUN, i * 0.37)
	if w > 0.0:
		var a := V.aim()
		var k := 0.0
		for b: Array in f.b:
			for j in int(b[1]):
				var d := t - float(b[0]) - 0.10 * j
				if d >= 0.0 and d < 0.4:
					k += exp(-d / 0.05)
		a.rp = (a.rp as Vector3) - Vector3(0.018, 0, 0) * k
		a.cpitch = float(a.cpitch) + 0.02 * k
		p = R.mix(p, a, w) if w < 1.0 else a
		if w < 1.0:
			p = V.full(p)
	p["root"] = V.place(yr + wrapf(ya - yr, -PI, PI) * w, Vector3(c.x, c.y, 0))
	return p

static func foe(i: int, t: float) -> Dictionary:
	var d := t - float(F_[i].end)
	if d < 0.0:
		return foe_up(i, t)
	var p := V.at(falls[i], d)
	V.put_gun(p, V.at_x(guns[i], d))
	return p

static func soldiers(S: Array, T: Dictionary, t: float) -> void:
	for i in F_.size():
		if t > float(F_[i].t) - 1.9 and t > 10.5:
			V.build(S, T, foe(i, t))

# ================================================================ their fire (all in W)
const VT := 95.0
static func puffs(pt: Dictionary, c: Vector3, d: float, size: float, dir: Vector3, life: float, al := 0.16) -> void:
	if d < 0.0 or d > life:
		return
	var g := d / life
	for j in 4:
		var a := j * 2.399 + c.x * 9.0 + c.y * 5.0
		var o := Vector3(cos(a), sin(a), 0) * size * (0.3 + 0.7 * sqrt(g)) * (0.5 + 0.18 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.15 + 0.6 * g) * (0.4 + 0.25 * j))
		R.puff(pt, c + o, size * (0.26 + 0.42 * sqrt(g)), Color(0.64, 0.61, 0.52, al * (1.0 - g)))

static func battle(S: Array, T: Dictionary, t: float) -> void:
	var pt := M.part(S, 8)
	for s: Dictionary in rounds:
		var d := t - float(s.t)
		if d < 0.0 or d > 1.2:
			continue
		var p: Vector3 = s.p
		var x: Vector3 = s.d
		var len: float = s.L
		if d < 0.045:
			R.puff(pt, p + x * 0.05, 0.10, Color(1.0, 0.40, 0.14, 0.50))
			R.puff(pt, p + x * 0.03, 0.05, Color(1.0, 0.85, 0.6, 0.8))
		if d < 0.34:
			var g := d / 0.34
			for j in 2:
				R.puff(pt, p + x * (0.06 + (0.12 + 0.12 * j) * sqrt(g)) + Z * (0.02 + 0.12 * g), 0.04 + 0.065 * sqrt(g), Color(0.80, 0.82, 0.84, 0.13 * (1.0 - g)))
		if s.tr:
			var a := 0.12 + VT * d
			if a < len:
				R.streak(pt, T, p + x * a, p + x * minf(len, a + 2.2), 0.017)
		if float(s.d.z) < -0.01 or len > 6.0:
			var gd := p + x * len
			if gd.z < 1.0 and absf(gd.z - 0.95) < 0.12 and len > 9.0:
				puffs(pt, Vector3(gd.x, gd.y, 0.0) + x * Vector3(1, 1, 0) * 4.0, d - len / VT - 0.05, 0.22, Vector3(0, 0, 0.15), 0.5, 0.16)
		if d < 0.7 and int(s.j) % 2 == 0:
			var hh := float((int(s.j) * 37) % 11) / 11.0
			var c := R.bounce(s.port, (s.y as Vector3) * (1.35 + 0.5 * hh) + Z * (1.25 + 0.45 * hh), d, 0.008, 0.42, 0.32, hh * 6.0)
			M.cyl(pt, T, c[0], c[1], 0.0085, 0.028, 4, R.flat(Color8(196, 150, 70)), {"edge": false})
	for i in F_.size():
		var f: Dictionary = F_[i]
		for b: Array in f.b:
			for j in int(b[1]):
				var t0 := float(b[0]) + 0.10 * j
				var d := t - t0
				if d < 0.0 or d > 0.8 or t0 > float(f.end) - 0.01:
					continue
				var p := V.gun_x(foe_up(i, t0)) * Vector3(0.86, 0, 0)
				var e := Vector3(f.mark.x + 0.35 * sin(j * 2.3 + i), f.mark.y + 0.45 * sin(j * 4.1 + i * 2.0), 0.05 + 0.2 * (j % 3))
				var x := (e - p).normalized()
				var len := p.distance_to(e)
				if d < 0.045:
					R.puff(pt, p + x * 0.06, 0.15, Color(1.0, 0.80, 0.38, 0.55))
					R.puff(pt, p + x * 0.04, 0.07, Color(1.0, 0.97, 0.82, 0.9))
				var a := VT * d
				if a < len:
					var q0 := p + x * a
					var q1 := p + x * minf(len, a + 1.8)
					M.cyl(pt, T, (q0 + q1) * 0.5, x, 0.013, q0.distance_to(q1) * 0.5, 4, R.flat(Color8(250, 238, 150)), {"edge": false})
				puffs(pt, Vector3(e.x, e.y, 0.05), d - len / VT, 0.24, Vector3(-0.1, 0, 0.25), 0.5, 0.18)
		var d := t - float(f.end)
		if d > 0.0 and d < 1.8:
			V.hurt(S, T, (f.at3 if f.has("at3") else (falls[i][0].pel as Vector3) + Z * 0.45), (f.push as Vector3).normalized() * -0.4 + Z * 0.3, d, 0.7, i + 2)
			V.thud(S, (V.at(falls[i], 0.7).pel as Vector3) * Vector3(1, 1, 0), d - 0.5, 0.32, 0.8)
	for c: Dictionary in acts:
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				if float(q.u) < 1e5 and float(q.v1) > 2.4 and t > float(q.u) - 0.04 and t < float(q.u) + 0.32 and (q.s as Vector3).x < -12.3:
					puffs(pt, (q.s as Vector3) + R.fwd(q.y, 0) * 0.12, t - float(q.u) + 0.04, 0.12, -R.fwd(q.y, 0) * 0.14, 0.34, 0.14)
	# the door: charges in the hinge, smoke out of the cabin, the leaf slams
	var dr := t - T_DOOR
	if dr > 0.0 and dr < 4.0:
		var c := L * Vector3(XE - 0.25, 0, D.FLOOR + 1.1)
		for q: Array in [[-1.5, 0.0], [1.5, 0.02], [-1.5, 1.9], [1.5, 1.9]]:
			var e := L * Vector3(XE - 0.15, q[0], D.FLOOR - 0.2 + float(q[1]))
			R.flash(S, e, dr, 0.9, 0.12)
			R.sparks(S, T, e, dr, 14, 7.0, Vector3(-1, 0, 0.2), 0.5, int(float(q[1]) * 10.0) + int(q[0]) + 9)
		for j in 14:
			var a := dr - 0.02 * j
			if a < 0.0 or a > 2.4:
				continue
			var h := hs(j, 91.0)
			var g := a / 2.4
			FX.soft(pt, c + Vector3(-(0.3 + 4.2 * h) * (1.0 - exp(-2.2 * a)), (hs(j, 92.0) - 0.5) * (1.5 + 2.5 * g), -0.6 + 1.5 * hs(j, 93.0) + 1.6 * g), 0.55 + 1.5 * sqrt(g), Color(0.36, 0.345, 0.33, 0.30 * pow(1.0 - g, 1.3)))
		var sl := dr - 0.50
		if sl > 0.0 and sl < 1.4:
			for j in 12:
				var e := Lf * Vector3(XE - 2.85 * hs(j, 94.0), 1.7 * (1.0 if j % 2 else -1.0), D.HB)
				FX.soft(pt, Vector3(e.x - 0.2, e.y + (1.0 if j % 2 else -1.0) * (0.2 + 1.3 * (1.0 - exp(-4.0 * sl))), 0.15 + 0.5 * sl), 0.35 + 0.8 * sqrt(sl), Color(0.55, 0.49, 0.38, 0.12 * pow(1.0 - sl / 1.4, 1.3)))
	var ld := t - T_OUT - 0.50      # the climber lands
	var lp := Q.pos(acts[9], T_OUT + 1.1)
	puffs(pt, Vector3(lp.x, lp.y, 0), ld, 0.55, Vector3.ZERO, 0.7, 0.18)

# ================================================================ drawing
static func shade(S: Array, parts: Array) -> void:      # paints nothing, throws the shadow
	for p in parts:
		var q := M.part(S, p.layer)
		for f in p.f:
			if f.get("big", true):
				q.f.append({"w": f.w, "n": Vector3.ZERO, "c": f.c, "rp": f.rp, "team": false, "t": 0, "dt": 0, "edge": false, "glass": false})
		q.sum = p.sum
		q.n = p.n

static func props(S: Array, T: Dictionary, t: float) -> void:
	cast()
	shade(S, ship_parts(t))
	prop_world(S, T, t)
	var n := S.size()
	soldiers(S, T, t)
	R._move(S, n, S.size(), pan * W)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	cast()
	S.append_array(ship_parts(t))
	if spray.is_empty():
		dig()
	var E: Array = []
	guards(E, T, t)
	jets(E, t)
	if t < float(ev.touch) + 1.5:
		FX.downwash(E, T, t, state, Callable(), 0.9)
	shards(E, T, t)
	fires(E, T, t)
	earth(E, T, t)
	R._move(E, 0, E.size(), pan)
	S.append_array(E)
	if t > T_DOOR:
		var G: Array = []
		battle(G, T, t)
		R._move(G, 0, G.size(), pan * W)
		S.append_array(G)
	var ps := squad(t)
	if ps.size() > 8:
		stump(S, T, ps[8], t)

# ================================================================ the wreck for other clips
## The crashed ship as it lies at the end of this clip: torn, burnt, door down, parts strewn round it.
##   effects():  C.wreck(S, T, {"X": place, "t": t})        props():  C.wreck_ground(S, T, {"X": place})      (const C = preload("ship_shootdown.gd"))
## opt: X      Transform3D of the wreck's frame in the scene (x = toward its nose, y = to its right, z = 0 the field; it lies rolled 13 degrees to its right). Default: identity
##      t      seconds, for the lights, the fires and the smoke        fire  true: flames and smoke        open  true: rear door down, false: shut
##      strewn true: all lost parts where they came to rest (up to 29 m behind it), false: only the thruster and the launcher beside it        soil  true: furrow and heaped earth
## Places for feet, all in the wreck's frame: C.cast() once, then C.surf(x, y).x = height of the cabin floor, the door leaf or the field.
static var tidy := false
static func _placed(opt: Dictionary) -> Transform3D:
	setup()
	if W == Transform3D.IDENTITY:
		frame()
	if spray.is_empty():
		dig()
	return (opt.get("X", Transform3D.IDENTITY) as Transform3D) * W.affine_inverse()

static func _lying(opt: Dictionary) -> Array:
	var keep_ := pan
	pan = _placed(opt)
	tidy = not opt.get("strewn", true)
	var o := _ship(LEN if opt.get("open", true) else T_DOOR - 0.02)
	tidy = false
	pan = keep_
	return o

static func wreck(S: Array, T: Dictionary, opt := {}) -> void:
	S.append_array(_lying(opt))
	if opt.get("fire", true):
		var E: Array = []
		fires(E, T, 14.0 + float(opt.get("t", 0.0)))
		R._move(E, 0, E.size(), _placed(opt))
		S.append_array(E)

static func wreck_ground(S: Array, T: Dictionary, opt := {}) -> void:
	shade(S, _lying(opt))
	if opt.get("soil", true):
		var keep_ := pan
		pan = _placed(opt)
		prop_world(S, T, LEN)
		pan = keep_
