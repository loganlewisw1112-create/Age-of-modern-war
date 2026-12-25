extends RefCounted
## G18 Vhessar v2 gear kit: war-harness, robes, bronze and bone plate, trophy skulls, serpent-forged weapons.
## Q4 (owner: "a, b, c dependant on unit type"): Ritual soldiers + Thralls wear war-harness (bronze/bone plate, trophy
## skulls; Thralls in scraps), Planters + Oracle-speaker wear dark robes / torn mantles, Bulwark / Exalted / Hierarch
## wear serpent-forged power armour (Hierarch: mantle over armour). Q11 A + C: every unit bites; fang-blades and
## glaives with venom channels, venom launchers, serpent-forged energy rifles and beam weapons.
## All pieces take the frames predator() returns (body Tb, shoulders Ts*, elbows Te*, hands *h).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")


## A strap loop round the torso: centre height zc (body-local / k), tilt: the right side rides higher by tilt.
static func strap(pt: Dictionary, Tb: Dictionary, k: float, bu: float, zc: float, tilt: float, r: float, ramp: Array, off := 1.06) -> void:
	var nodes: Array = []
	var radii: Array = []
	var n := 16
	for i in n + 1:
		var a := TAU * float(i % n) / n
		nodes.append(K.torso_pt(k, bu, zc + tilt * sin(a), a, off))
		radii.append(Vector2(r * 1.6, r * 0.6))
	K.tube(pt, Tb, nodes, radii, Vector3(0, 0, 1), func(_t, _a): return ramp, 6, 1, {"caps": false})


## Bronze plates riveted along a strap (studs) at angles as.
static func studs(pt: Dictionary, Tb: Dictionary, k: float, bu: float, zc: float, tilt: float, as_: Array, size: float, ramp: Array) -> void:
	for a: float in as_:
		var p := K.torso_pt(k, bu, zc + tilt * sin(a), a, 1.1)
		var out := K.torso_pt(k, bu, zc + tilt * sin(a), a, 1.3) - p
		K.blob(pt, Tb, p, Vector3(size * 0.35, size, size * 0.8), ramp, atan2(out.y, out.x), 0.0, 0.0, 8)


## A trophy skull (bone, dark sockets) hanging at world point w on a cord from world point top.
static func skull(pt: Dictionary, Tw: Dictionary, top: Vector3, w: Vector3, s: float, face_dir: Vector3) -> void:
	M.dline(pt, Tw, top, w + Vector3(0, 0, s * 0.8), K.LEATHER)
	var yaw := atan2(face_dir.y, face_dir.x)
	K.blob(pt, Tw, w, Vector3(s * 0.85, s * 0.7, s * 0.75), K.rp(K.BONE), yaw, 0.0, 0.0, 8)
	var T2 := M.sub(Tw, w, yaw)
	K.blob(pt, T2, Vector3(s * 0.55, 0, -s * 0.45), Vector3(s * 0.35, s * 0.45, s * 0.3), K.rp(K.BONE_D), 0.0, 0.0, 0.0, 6)   # jaw
	for e: float in [-1.0, 1.0]:
		var c := Vector3(s * 0.8, e * s * 0.28, s * 0.08)
		var ring: Array = []
		for i in 6:
			var t := TAU * i / 6.0
			ring.append(c + Vector3(0.0, cos(t) * s * 0.17, sin(t) * s * 0.2))
		M.dpoly(pt, T2, ring, K.BAND, Vector3(1, 0, 0))


## War-kilt: cloth panels hanging in world space from the belt (front + back), team colour, ragged hem.
static func kilt(pt: Dictionary, Tb: Dictionary, Tw: Dictionary, k: float, bu: float, zc: float, length: float, ang: Array, width: float, team := true) -> void:
	var ramp: Array = K.rp(K.CLOTH)
	for a: float in ang:
		var top0 := M.wm(Tb, K.torso_pt(k, bu, zc, a - width, 1.22))
		var top1 := M.wm(Tb, K.torso_pt(k, bu, zc, a + width, 1.22))
		var outd := (M.wm(Tb, K.torso_pt(k, bu, zc, a, 1.4)) - M.wm(Tb, K.torso_pt(k, bu, zc, a, 1.0)))
		outd.z = 0.0
		outd = outd.normalized()
		var rows := 4
		var cols := 4
		for i in rows:
			for j in cols:
				var u0 := float(i) / rows
				var u1 := float(i + 1) / rows
				var v0 := float(j) / cols
				var v1 := float(j + 1) / cols
				var q: Array = []
				for uv: Vector2 in [Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0)]:
					var tp := top0.lerp(top1, uv.y)
					var hem := 1.0 - 0.18 * absf(sin(uv.y * 9.0 + a * 3.0)) if uv.x >= 0.999 else 1.0   # ragged hem
					q.append(tp + outd * (0.16 * k * uv.x) + Vector3(0, 0, -length * k * uv.x * hem))
				var c: Vector3 = (q[0] + q[2]) * 0.5
				M.face(pt, Tw, q, c - outd, ramp, {"team": team, "edge": false})
				M.face(pt, Tw, q, c + outd, ramp, {"team": team, "edge": false})


## Torc: a bronze ring round the neck base (body frame, centre c, radius r).
static func torc(pt: Dictionary, Tb: Dictionary, c: Vector3, r: float, th: float, ramp: Array, tilt := 0.35) -> void:
	var nodes: Array = []
	var radii: Array = []
	for i in 17:
		var a := TAU * float(i % 16) / 16.0
		nodes.append(c + Vector3(cos(a) * r, sin(a) * r * 1.05, -cos(a) * r * tilt))
		radii.append(Vector2(th, th))
	K.tube(pt, Tb, nodes, radii, Vector3(0, 0, 1), func(_t, _a): return ramp, 6, 1, {"caps": false})


## Lamellar pauldron: overlapping curved plates down the upper arm (shoulder frame Ts), bronze or alloy.
static func pauldron(pt: Dictionary, Ts: Dictionary, k: float, bu: float, side: float, ramp: Array, n := 2) -> void:
	K.blob(pt, Ts, Vector3(0, side * 0.06 * k * bu, 0.06 * k), Vector3(0.21, 0.2, 0.1) * k * bu, ramp, 0.0, 0.0, side * 0.5, 10)   # dome over the deltoid
	K.blob(pt, Ts, Vector3(0, side * 0.12 * k * bu, 0.1 * k), Vector3(0.12, 0.05, 0.06) * k * bu, K.rp(K.BRONZE_L), 0.0, 0.0, side * 0.5, 8)   # raised boss
	for i in n:
		var z := (-0.04 - 0.085 * i) * k
		var R := (0.19 - 0.01 * i) * k * bu
		var nodes: Array = []
		var radii: Array = []
		for j in 9:
			var ph := lerpf(-1.6, 1.6, j / 8.0)   # 0 = straight out from the body
			nodes.append(Vector3(sin(ph) * R, side * cos(ph) * R, z + 0.03 * k * cos(ph)))
			radii.append(Vector2(0.012 * k, 0.05 * k))
		K.tube(pt, Ts, nodes, radii, Vector3(0, 0, 1), func(_t, _a): return ramp, 6, 1)


## Bone vambrace on the forearm (elbow frame Te, forearm runs to -z).
static func vambrace(pt: Dictionary, Te: Dictionary, k: float, bu: float, fa: float) -> void:
	K.tube(pt, Te, [Vector3(0, 0, -fa * 0.25), Vector3(0.01 * k, 0, -fa * 0.55), Vector3(0, 0, -fa * 0.85)],
		[Vector2(0.105, 0.11) * k * bu, Vector2(0.11, 0.105) * k * bu, Vector2(0.075, 0.07) * k * bu], Vector3(-1, 0, 0),
		func(t, a): return K.rp(K.BONE) if fposmod(t * 3.0, 1.0) < 0.14 else K.rp(K.BONE_D.darkened(0.15)), 10, 1)
	for i in 3:   # bone spurs along the outer edge
		var z := -fa * (0.35 + 0.18 * i)
		K.cone(pt, Te, Vector3(-0.09 * k, 0, z), Vector3(-0.22 * k, 0, z + 0.08 * k), 0.03 * k, K.rp(K.BONE), 5)


## Serpent-forged fang-glaive (world frame Tw): grip at g, shaft along d, blade curves to side c. Venom channel glows.
static func glaive(pt: Dictionary, Tw: Dictionary, g: Vector3, d: Vector3, side: Vector3, k: float, venom := 1.0) -> Dictionary:
	d = d.normalized()
	side = (side - d * side.dot(d)).normalized()
	var up := d.cross(side).normalized()
	var a := g - d * 0.8 * k
	var b := g + d * 1.2 * k
	K.tube(pt, Tw, [a, g, b], [Vector2(0.045, 0.045) * k, Vector2(0.048, 0.048) * k, Vector2(0.045, 0.045) * k], up,
		func(t, _a): return K.rp(K.BRONZE) if fposmod(t * 9.0, 1.0) < 0.14 else K.rp(K.ALLOY), 8, 2)
	K.cone(pt, Tw, a, a - d * 0.28 * k, 0.05 * k, K.rp(K.FANG), 6)   # butt fang
	# cobra-hood collar where the blade seats
	for s: float in [-1.0, 1.0]:
		K.tube(pt, Tw, [b - d * 0.05 * k, b + d * 0.06 * k + side * s * 0.1 * k, b + d * 0.16 * k + side * s * 0.05 * k],
			[Vector2(0.018, 0.08) * k, Vector2(0.018, 0.1) * k, Vector2(0.014, 0.04) * k], up, func(_t, _a): return K.rp(K.BRONZE_L), 6, 2)
	# the blade: a long curved fang of serpent-forged alloy, flat, with a venom channel down the middle
	var nodes: Array = []
	var radii: Array = []
	var bl := 1.05 * k
	for i in 7:
		var u := i / 6.0
		nodes.append(b + d * (0.08 * k + bl * u) + side * (0.38 * k * u * u))
		radii.append(Vector2(lerpf(0.17, 0.006, pow(u, 1.15)) * k, lerpf(0.03, 0.005, u) * k))
	K.tube(pt, Tw, nodes, radii, up, func(t, a2): return K.rp(K.ALLOY_L) if absf(sin(a2)) > 0.9 else K.rp(K.ALLOY), 10, 2)
	if venom > 0.0:
		for i in 5:
			var u0 := i / 5.0 * 0.85
			var u1 := (i + 1) / 5.0 * 0.85
			for s: float in [-1.0, 1.0]:
				var p0: Vector3 = b + d * (0.08 * k + bl * u0) + side * (0.38 * k * u0 * u0) + up * s * lerpf(0.031, 0.007, u0) * k
				var p1: Vector3 = b + d * (0.08 * k + bl * u1) + side * (0.38 * k * u1 * u1) + up * s * lerpf(0.031, 0.007, u1) * k
				M.dline(pt, Tw, p0, p1, K.ACID, up * s)
	return {"tip": b + d * (0.08 * k + bl) + side * 0.38 * k, "base": b, "butt": a}
