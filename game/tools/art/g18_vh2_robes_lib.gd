extends RefCounted
## G18 Vhessar v2 robes lib (builder b5-robes): the priest-caste dress shared by the Planter, Mender, Thorn-warden and
## Oracle-speaker. Owner Q4 ("a, b, c dependant on unit type"; ORCH mapping: Planters and the Oracle-speaker wear dark
## robes and torn mantles). Q10 A: caste = hood; the Planter caste wears a NARROW TALL priest hood, the Oracle-speaker
## (Hierarch caste) a HUGE veiled hood; NO horns. Q7 A palette: robes K.ROBE / K.ROBE_L (green-black, never Machine
## gunmetal), tarnished bronze and bone fittings, acid eyes and venom.
## Language (ORCH direction): heavy robes hung in world space as layered faceted cloth panels (never a smooth tube
## skirt) with ragged torn hems, tears and slits so the digitigrade legs, claws and tail show; a torn mantle over the
## shoulders; a cloth cowl over the skull so the acid eyes glow from its shadow; bone-bead cords, carved bone plaques;
## team colour on a stole down the front and a hem band round the outer robe (front, side and back); long claws.
## FX helpers (rings, arcs, bursts, tethers, glyph marks) are copied/adapted from the armour lib (read only there).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")

const UPZ := Vector3(0, 0, 1)
const ROBE_K := Color8(26, 30, 22)    # deepest fold of the robe (still green-black)


static func _two(pt: Dictionary, T: Dictionary, q: Array, ramp: Array, opt := {}) -> void:
	var c: Vector3 = Vector3.ZERO
	for p: Vector3 in q:
		c += p
	c /= float(q.size())
	var n: Vector3 = ((q[1] as Vector3) - (q[0] as Vector3)).cross((q[2] as Vector3) - (q[0] as Vector3))
	if n.length() < 1e-7 and q.size() > 3:
		n = ((q[2] as Vector3) - (q[0] as Vector3)).cross((q[3] as Vector3) - (q[0] as Vector3))
	n = n.normalized()
	M.face(pt, T, q, c - n, ramp, opt)
	M.face(pt, T, q, c + n, ramp, opt)


## Horizontal outward direction (world) at torso angle a, height zc.
static func outw(Tb: Dictionary, k: float, bu: float, zc: float, a: float) -> Vector3:
	var o := M.wm(Tb, K.torso_pt(k, bu, zc, a, 1.5)) - M.wm(Tb, K.torso_pt(k, bu, zc, a, 1.0))
	o.z = 0.0
	return o.normalized()


## A hanging cloth panel in world space: top edge tl -> tr, hangs straight down to the hem height (world z, plus the
## ragged tooth pattern) while flaring out along outd. Pleats zig-zag the columns so it stays faceted; tears punch holes
## in the lower rows; the bottom row is the team hem band when o.hem_team. o: rows, cols, jag (tooth depth m), tear,
## pleat (m), team (whole panel team cloth), hem_team, ramp2 (alternate column colour).
static func panel(pt: Dictionary, Tw: Dictionary, tl: Vector3, tr: Vector3, outd: Vector3, flare: float, hem_z: float, ramp: Array, seed: int, o := {}) -> void:
	var rows := int(o.get("rows", 5))
	var cols := int(o.get("cols", 4))
	var jag := float(o.get("jag", 0.16))
	var tear := float(o.get("tear", 0.3))
	var pleat := float(o.get("pleat", 0.035))
	var team := bool(o.get("team", false))
	var hem_team := bool(o.get("hem_team", false))
	var ramp2: Array = o.get("ramp2", ramp)
	var disp: Vector3 = o.get("disp", Vector3.ZERO)   # M4: hem swing with the gait (world m at the hem, eased up the panel)
	var grid: Array = []
	for i in rows + 1:
		var u := float(i) / rows
		var row: Array = []
		for j in cols * 2 + 1:   # half-columns: odd vertices are the tooth tips / pleat crests
			var v := float(j) / (cols * 2)
			var top := tl.lerp(tr, v)
			var hz := hem_z + (jag * (0.35 + 0.65 * H.rnd(seed + j)) if j % 2 == 0 else -jag * 0.25 * H.rnd(seed + 50 + j))
			var L := maxf(0.05, top.z - hz)
			var pl := pleat * (0.4 + u) * (1.0 if j % 2 == 1 else -0.6)
			row.append(top + outd * (flare * pow(u, 0.85) + pl) + Vector3(0, 0, -L * u) + disp * pow(u, 1.3))
		grid.append(row)
	var tm := {"team": true, "edge": false}
	var pl0 := {"edge": false}
	for i in rows:
		for j in cols * 2:
			var id := seed * 7 + i * 31 + j
			if i >= rows - 2 and i < rows - 1 and H.rnd(id) < tear:
				continue   # a tear through the cloth
			var q := [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
			var isteam := team or (hem_team and i == rows - 1)
			_two(pt, Tw, q, K.rp(K.CLOTH) if isteam else (ramp if (j / 2) % 2 == 0 else ramp2), tm if isteam else pl0)


## The robe skirt: two layers of torn panels round the hips with slits at the knees (front-sides) and a slit at the
## back for the tail. Hem heights are world metres above `base`. o: hem (outer hem height), hem_in (inner), flare,
## team_hem (outer hem band in team cloth), seed, zc (attach height, body-local / k).
static func skirt(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, base: Vector3, o := {}) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var pt := M.part(S, 1, 0.025)
	var sd := int(o.get("seed", 900))
	var zc := float(o.get("zc", 0.1))
	var hem := float(o.get("hem", 0.5)) + base.z
	var hem_in := float(o.get("hem_in", 0.28)) + base.z
	var fl := float(o.get("flare", 0.26)) * k
	var th := bool(o.get("team_hem", true))
	var rb: Array = K.rp(K.ROBE)
	var rk: Array = K.rp(ROBE_K)
	var rl: Array = K.rp(K.ROBE_L)
	# M4 walk: each panel swings with the leg on its side (gait phase o.ph, stride o.stride body-local), so the cloth
	# rides on the striding thigh instead of the leg cutting through it; back panels follow at half weight.
	var fw := M.wdir(Tb, Vector3(1, 0, 0))
	fw.z = 0.0
	fw = fw.normalized()
	var sw := [0.0, 0.0]
	if float(o.get("ph", -1.0)) >= 0.0:
		for si in 2:
			sw[si] = K.gait(float(o.ph) + (0.5 if si == 1 else 0.0), float(o.get("stride", 0.9)) * k, 0.0).x
	var swing := func(a: float) -> Vector3:
		var wr := clampf(0.5 + sin(a) * 0.9, 0.0, 1.0)
		var fr := maxf(0.0, -cos(a))
		return fw * (float(sw[0]) * (1.0 - wr) + float(sw[1]) * wr) * (0.45 + 0.4 * fr)
	# inner layer (longer, darker): front-centre, the flanks and the back-sides; gaps at the knees and the tail
	var inner := [[PI, 0.34], [PI * 0.5 + 0.1, 0.36], [-PI * 0.5 - 0.1, 0.36], [0.62, 0.3], [-0.62, 0.3]]
	for e: Array in inner:
		var a: float = e[0]
		var hw: float = e[1]
		var tl := M.wm(Tb, K.torso_pt(k, bu, zc, a - hw, 1.12))
		var tr := M.wm(Tb, K.torso_pt(k, bu, zc, a + hw, 1.12))
		panel(pt, Tw, tl, tr, outw(Tb, k, bu, zc, a), fl * 0.8, hem_in, rk, sd + int(a * 100.0), {"rows": 6, "cols": 3, "jag": 0.2, "tear": 0.25, "ramp2": rb, "disp": swing.call(a)})
	# outer layer (shorter, layered over the inner): front panels either side of the stole, side and back panels
	var outer := [[PI - 0.42, 0.3], [PI + 0.42, 0.3], [PI * 0.5 - 0.15, 0.42], [-PI * 0.5 + 0.15, 0.42], [0.32, 0.27], [-0.32, 0.27]]
	for e: Array in outer:
		var a: float = e[0]
		var hw: float = e[1]
		var tl := M.wm(Tb, K.torso_pt(k, bu, zc + 0.04, a - hw, 1.2))
		var tr := M.wm(Tb, K.torso_pt(k, bu, zc + 0.04, a + hw, 1.2))
		panel(pt, Tw, tl, tr, outw(Tb, k, bu, zc, a), fl, hem + 0.12 * H.rnd(sd + int(a * 50.0)), rb, sd + 300 + int(a * 100.0),
			{"rows": 5, "cols": 3, "jag": 0.18, "tear": 0.3, "hem_team": th, "ramp2": rl, "disp": swing.call(a) * 1.1})


## Robe body: faceted cloth wrapped over the torso (pleated columns), open in a V at the chest so the belly scutes
## show; sleeveless so the scaled arms and long claws stay free.
static func robe_body(S: Array, r: Dictionary, sp: Dictionary, o := {}) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var pt := M.part(S, 1, 0.015)
	var z0 := float(o.get("z0", 0.0))
	var z1 := float(o.get("z1", 0.8))
	var vopen := float(o.get("v", 0.55))
	var rows := 6
	var cols := 20
	var rb: Array = K.rp(K.ROBE)
	var rk: Array = K.rp(ROBE_K)
	for i in rows:
		for j in cols:
			var za := lerpf(z0, z1, float(i) / rows)
			var zb := lerpf(z0, z1, float(i + 1) / rows)
			var a0 := TAU * j / cols
			var a1 := TAU * (j + 1) / cols
			var am := (a0 + a1) * 0.5
			var zm := (za + zb) * 0.5
			var front := absf(wrapf(am - PI, -PI, PI))
			if zm > 0.4 and front < vopen * (zm - 0.4) / (z1 - 0.4) + 0.02:
				continue   # the V opening
			var off0 := 1.1 + (0.05 if j % 2 == 0 else 0.0)
			var off1 := 1.1 + (0.05 if (j + 1) % 2 == 0 else 0.0)
			var q := [K.torso_pt(k, bu, za, a0, off0), K.torso_pt(k, bu, za, a1, off1), K.torso_pt(k, bu, zb, a1, off1), K.torso_pt(k, bu, zb, a0, off0)]
			M.face(pt, Tb, q, Vector3(0.05 * k, 0, zm * k), rk if j % 4 == 1 else rb, {"edge": false})
	# a heavy rolled collar edge along the V (ROBE_L), reads as a hem
	for s: float in [-1.0, 1.0]:
		var p0 := K.torso_pt(k, bu, z1, PI + s * vopen, 1.16)
		var p1 := K.torso_pt(k, bu, 0.4, PI + s * 0.03, 1.16)
		K.tube(pt, Tb, [p0, p0.lerp(p1, 0.5), p1], [Vector2(0.03, 0.03) * k, Vector2(0.032, 0.03) * k, Vector2(0.025, 0.025) * k], Vector3(1, 0, 0),
			K.flat_col(K.ROBE_L), 5, 1)


## Torn mantle (shawl) over the shoulders: two layers of torn blade-strips draped from the neck over the chest, the
## shoulders and down the back (copied in spirit from the armour lib mantle, rebuilt as a full shawl). back_drop =
## world hem height of the longest back strips; front = front strip length (body-local / k).
static func mantle(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, base: Vector3, seed := 4200, o := {}) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var mp := M.part(S, 1, 0.035)
	var back_drop := float(o.get("back_drop", 0.95)) + base.z
	var fz := float(o.get("front_z", 0.5))
	var n := 14
	for layer in 2:
		for i in n:
			var a := TAU * (i + 0.5 * layer) / n
			var fr := -cos(a)    # +1 front, -1 back
			var side := absf(sin(a))
			var top := M.wm(Tb, K.torso_pt(k, bu, 0.9, a, 0.62 + 0.05 * layer))
			var zm := 0.78 - 0.08 * layer if side > 0.75 else lerpf(0.66, fz, maxf(fr, 0.0))
			var mid := M.wm(Tb, K.torso_pt(k, bu, zm, a, 1.32 + 0.06 * layer + 0.12 * side))
			var nb := M.wm(Tb, K.torso_pt(k, bu, zm, a, 2.0)) - M.wm(Tb, K.torso_pt(k, bu, zm, a, 1.0))
			var ramp: Array = K.rp(K.ROBE_L if (i + layer) % 3 == 0 else (K.ROBE if (i + layer) % 3 == 1 else ROBE_K))
			var w := (0.34 if side < 0.75 else 0.26) * k
			H.shard_n(mp, Tw, top.lerp(mid, 0.5), nb, mid - top, H.blade(w, top.distance_to(mid) * 1.15, 0.6, seed + i + 20 * layer), 0.02, ramp)
			if fr < 0.2 and side < 0.85:   # back strips keep falling down the back to a torn edge
				var bz := back_drop + 0.35 * H.rnd(seed + 60 + i) + 0.2 * layer
				if bz < mid.z - 0.12:
					var bot := Vector3(mid.x, mid.y, bz) + nb.normalized() * (0.12 + 0.06 * layer) * k
					H.shard_n(mp, Tw, mid.lerp(bot, 0.5), nb + Vector3(0, 0, 0.1), bot - mid, H.blade(w * 0.95, mid.distance_to(bot) * 1.1, 0.9, seed + 80 + i + 20 * layer), 0.02, ramp)


## Team stole: two broad bands from behind the neck over the shoulders, down the chest and hanging free to a torn end
## at the knees (front), and a crossing band over the back of the neck (back).
static func stole(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, base: Vector3, o := {}) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var pt := M.part(S, 1, 0.045)
	var hz := float(o.get("hem", 0.62)) + base.z
	var tm := {"team": true, "edge": false}
	var cl: Array = K.rp(K.CLOTH)
	for s: float in [-1.0, 1.0]:
		var nodes := [K.torso_pt(k, bu, 0.93, s * 0.9, 0.78), K.torso_pt(k, bu, 0.9, PI + s * 1.35, 1.25), K.torso_pt(k, bu, 0.72, PI + s * 0.5, 1.28),
			K.torso_pt(k, bu, 0.38, PI + s * 0.24, 1.3), K.torso_pt(k, bu, 0.12, PI + s * 0.2, 1.36)]
		var hw := 0.075 * k
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		for i in nodes.size():
			var p: Vector3 = nodes[i]
			var pn: Vector3 = nodes[mini(i + 1, nodes.size() - 1)] - nodes[maxi(i - 1, 0)]
			var a := atan2(p.y, -(p.x - 0.05 * k))
			var nrm := K.torso_pt(k, bu, p.z / k, a, 2.0) - K.torso_pt(k, bu, p.z / k, a, 1.0)
			var acr := pn.cross(nrm).normalized()
			var l := M.wm(Tb, p - acr * hw)
			var rr := M.wm(Tb, p + acr * hw)
			if i > 0:
				_two(pt, Tw, [prev_l, prev_r, rr, l], cl, tm)
			prev_l = l
			prev_r = rr
		# free end hanging down from the belt, torn into two tails
		var od := outw(Tb, k, bu, 0.12, PI + s * 0.2)
		panel(pt, Tw, prev_l, prev_r, od, 0.06 * k, hz, cl, 7700 + int(s), {"rows": 4, "cols": 2, "jag": 0.14, "tear": 0.0, "team": true})
	# back: the stole crosses the nape over the mantle and hangs down the spine as a torn team strip
	for s: float in [-1.0, 1.0]:
		var bn: Array = []
		for i in 5:
			var t := i / 4.0
			bn.append(M.wm(Tb, K.torso_pt(k, bu, lerpf(0.93, 0.74, t), s * lerpf(1.0, 0.08, t), lerpf(1.2, 1.62, t))))
		for i in 4:
			var dn := Vector3(0, 0, 0.045 * k)
			_two(pt, Tw, [bn[i] + dn, bn[i + 1] + dn, bn[i + 1] - dn, bn[i] - dn], cl, tm)
	var bl := M.wm(Tb, K.torso_pt(k, bu, 0.74, -0.1, 1.64))
	var br := M.wm(Tb, K.torso_pt(k, bu, 0.74, 0.1, 1.64))
	panel(pt, Tw, bl, br, outw(Tb, k, bu, 0.5, 0.0), 0.12 * k, float(o.get("back_hem", 0.85)) + base.z, cl, 7800, {"rows": 5, "cols": 2, "jag": 0.16, "tear": 0.0, "team": true})


## Cord belt with bone-bead strings, bronze rings and carved bone plaques hanging at the hips.
static func cords(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, o := {}) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var pt := M.part(S, 1, 0.05)
	var zc := float(o.get("zc", 0.14))
	var nodes: Array = []
	var radii: Array = []
	for i in 17:
		var a := TAU * float(i % 16) / 16.0
		nodes.append(K.torso_pt(k, bu, zc + 0.03 * sin(a), a, 1.3))
		radii.append(Vector2(0.022, 0.022) * k)
	K.tube(pt, Tb, nodes, radii, UPZ, K.flat_col(K.LEATHER), 5, 1, {"caps": false})
	var ang: Array = o.get("strings", [PI - 0.9, PI + 0.9, PI * 0.5, -PI * 0.5])
	if not K.HD:   # 1x: bead strings and plaques are sub-pixel speckle; keep the belt and one bronze ring per string
		for a: float in ang:
			K.blob(pt, Tw, M.wm(Tb, K.torso_pt(k, bu, zc, a, 1.34)) + Vector3(0, 0, -0.02 * k), Vector3(0.035, 0.035, 0.025) * k, K.rp(K.BRONZE), 0.0, 0.0, 0.0, 6)
		return
	var bone: Array = K.rp(K.BONE)
	var bones: Array = K.rp(K.BONE_S)
	var brz: Array = K.rp(K.BRONZE)
	for si in ang.size():
		var a: float = ang[si]
		var top := M.wm(Tb, K.torso_pt(k, bu, zc, a, 1.34))
		var od := outw(Tb, k, bu, zc, a)
		var nb := 5 + si % 2
		var p := top
		for b in nb:
			p = top + od * 0.02 * b + Vector3(0, 0, -(0.06 + 0.055 * b) * k)
			K.blob(pt, Tw, p, Vector3(0.022, 0.022, 0.026) * k, bone if b % 2 == 0 else bones, 0.0, 0.0, 0.0, 6)
		M.dline(pt, Tw, top, p, K.LEATHER)
		# carved bone plaque at the end: a notched tablet with incised venom-light marks (no letters)
		var pc := p + Vector3(0, 0, -0.08 * k) + od * 0.015
		H.shard_n(pt, Tw, pc, od, UPZ, [Vector2(-0.045, 0.06), Vector2(0.045, 0.06), Vector2(0.05, -0.02), Vector2(0.0, -0.075), Vector2(-0.05, -0.02)].map(func(v): return v * k),
			0.012 * k, K.rp(K.BONE_Y))
		var sd := UPZ.cross(od).normalized()
		M.dline(pt, Tw, pc + od * 0.015 * k + sd * -0.025 * k + UPZ * 0.03 * k, pc + od * 0.015 * k + UPZ * -0.035 * k, K.BONE_S, od)
		M.dline(pt, Tw, pc + od * 0.015 * k + sd * 0.025 * k + UPZ * 0.03 * k, pc + od * 0.015 * k + UPZ * -0.035 * k, K.BONE_S, od)
		K.blob(pt, Tw, top + Vector3(0, 0, -0.02 * k), Vector3(0.03, 0.03, 0.02) * k, brz, 0.0, 0.0, 0.0, 6)   # bronze ring


## Long claws over the kit hands (hooked, horn-dark), both hands. len = claw length (body-local / k).
static func claws(S: Array, r: Dictionary, ln := 0.2) -> void:
	var k: float = r.k
	var pt := M.part(S, 1, 0.03)
	var fa := 0.4 * k
	for key in ["Tel", "Ter"]:
		var Te: Dictionary = r[key]
		var hc := Vector3(0, 0, -fa - 0.05 * k)
		for f in 3:
			var fy := (-0.03 + 0.03 * f) * k
			var f1 := hc + Vector3(0.12 * k, fy, -0.1 * k)
			var mid := f1 + Vector3(0.1 * k, fy * 0.5, -0.1 * k) * ln / 0.2
			var tip := mid + Vector3(0.12 * k, fy * 0.3, -0.02 * k) * ln / 0.2
			K.tube(pt, Te, [f1, mid, tip], [Vector2(0.02, 0.022) * k, Vector2(0.013, 0.015) * k, Vector2(0.002, 0.002) * k], UPZ,
				K.flat_col(K.BAND.lerp(K.BONE_S, 0.35)), 5, 2, {"caps": false})


## Acid eyes that glow (glass) and a narrow priest cowl over the skull: the eyes burn out of its shadow.
## Head frame r.Th, head size kh = k * sp.head_k. o: depth (how far forward the cowl reaches, head units), peak
## (rise at the back), veil (bone-bead strings across the face), trim colour.
static func eyes(S: Array, r: Dictionary, sp: Dictionary, g := 1.0) -> void:
	var kh: float = float(r.k) * float(sp.get("head_k", 1.25))
	var Th: Dictionary = r.Th
	var pt := M.part(S, 1, 0.06)
	for s: float in [-1.0, 1.0]:
		var e0 := Vector3(0.135, s * 0.133, 0.045) * kh
		H.shard_n(pt, Th, e0, Vector3(0.25, s, 0.15), Vector3(1, 0, 0.1), [Vector2(-0.012, -0.05), Vector2(0.014, -0.02), Vector2(0.01, 0.045), Vector2(-0.01, 0.02)].map(func(v): return v * kh),
			0.008 * kh, K.rp(K.ACID if g > 0.5 else K.ACID_D), {"glass": g > 0.2})
		M.dline(pt, Th, e0 + Vector3(0.0, s * 0.012, 0.02) * kh, e0 + Vector3(0.0, s * 0.012, -0.02) * kh, K.BAND, Vector3(0.25, s, 0.15))


static func cowl(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, o := {}) -> void:
	var kh: float = float(r.k) * float(sp.get("head_k", 1.25))
	var Th: Dictionary = r.Th
	var pt := M.part(S, 1, 0.055)
	var fx := float(o.get("front", 0.06))
	var peak := float(o.get("peak", 0.12))
	var wide := float(o.get("wide", 1.0))
	var xs := [-0.34, -0.22, -0.1, 0.0, fx]
	var nseg := 10
	var grid: Array = []
	for i in xs.size():
		var x: float = xs[i]
		var t := float(i) / (xs.size() - 1)       # 0 back .. 1 front edge
		var A := lerpf(2.1, 1.55, t)
		var ry := lerpf(0.24, 0.215, t) * wide
		var rz := lerpf(0.2, 0.15, t)
		var row: Array = []
		for j in nseg + 1:
			var an := lerpf(-A, A, float(j) / nseg)
			var pl := 1.0 + (0.07 if j % 2 == 1 else 0.0)
			var pk := peak * (1.0 - t) * pow(maxf(0.0, cos(an)), 3.0)   # peaked crown leaning back into the hood
			var tooth := 0.0
			if i == xs.size() - 1 and j % 2 == 1:
				tooth = 1.0   # torn teeth along the front edge hang over the brow
			row.append(Vector3(x - pk * 0.35 + 0.04 * tooth, sin(an) * ry * pl, 0.03 + cos(an) * rz * pl + pk - 0.04 * tooth) * kh)
		grid.append(row)
	var rb: Array = K.rp(K.ROBE)
	var rk: Array = K.rp(ROBE_K)
	var rl: Array = K.rp(K.ROBE_L)
	for i in xs.size() - 1:
		for j in nseg:
			var q := [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
			_two(pt, Th, q, rl if i == xs.size() - 2 and j % 3 == 0 else (rk if j % 2 == 0 else rb), {"edge": false})
	# torn cowl tail falling from the back of the skull over the hood root and the nape
	var bl := M.wm(Th, grid[0][1])
	var br := M.wm(Th, grid[0][nseg - 1])
	var bk := (M.wm(Th, Vector3(-1, 0, 0)) - M.wm(Th, Vector3.ZERO))
	bk.z = 0.0
	panel(pt, Tw, bl, br, bk.normalized(), 0.12 * kh, minf(bl.z, br.z) - float(o.get("tail", 0.55)) * kh, rb, 5100, {"rows": 4, "cols": 3, "jag": 0.12, "tear": 0.2, "ramp2": rk})
	# veil: bone-bead strings hanging off the cowl's front edge across the face (oracle)
	if o.get("veil", false):
		var fr: Array = grid[xs.size() - 1]
		var bn: Array = K.rp(K.BONE)
		var bz: Array = K.rp(K.BRONZE_L)
		for j in range(1, nseg, 1):
			var tp := M.wm(Th, (fr[j] as Vector3) + Vector3(0.012, 0, 0) * kh)
			var nb := 4 + (j % 3)
			var p := tp
			for b in nb:
				p = tp + Vector3(0, 0, -(0.05 + 0.045 * b) * kh)
				K.blob(pt, Tw, p, Vector3(0.014, 0.014, 0.018) * kh, bz if b == nb - 1 else bn, 0.0, 0.0, 0.0, 5)
			M.dline(pt, Tw, tp, p, K.LEATHER)


## Venom glow lines (veins) knitting over the skin: glass strips on the forearms, chest and thighs (regrow, AI link).
static func veins(S: Array, r: Dictionary, sp: Dictionary, g := 1.0) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var pt := M.part(S, 1, 0.07)
	var fa := 0.4 * k
	var ac: Array = K.rp(K.ACID)
	for key in ["Tel", "Ter", "Tsl", "Tsr"]:
		var Te: Dictionary = r[key]
		var L := fa if key.begins_with("Te") else 0.42 * k
		for i in 3:
			var a := TAU * i / 3.0 + 0.4
			var p0 := Vector3(cos(a) * 0.09 * k * bu, sin(a) * 0.09 * k * bu, -L * 0.1)
			var p1 := Vector3(cos(a + 0.5) * 0.095 * k * bu, sin(a + 0.5) * 0.095 * k * bu, -L * 0.85)
			var nrm := Vector3(cos(a + 0.25), sin(a + 0.25), 0)
			H.shard_n(pt, Te, (p0 + p1) * 0.5, nrm, p1 - p0, H.blade(0.016 * k * g, p0.distance_to(p1), 0.6, 8800 + i), 0.006 * k, ac, {"glass": true})


# ------------------------------------------------------------------ FX (copied from the armour lib, retuned)
static func burst(S: Array, T: Dictionary, p: Vector3, r: float, seed: int, n := 9) -> void:
	if not K.FX:   # effect geometry: FX pass only (the sheet tool lays it over the outlined body)
		return
	var bp := M.part(S, 1, 0.1)
	for i in n:
		var a := TAU * i / float(n) + H.rnd(seed + i)
		var e := (H.rnd(seed + 20 + i) - 0.3) * 1.4
		var dr := Vector3(cos(a) * cos(e), sin(a) * cos(e), sin(e)).normalized()
		var sd := dr.cross(UPZ if absf(dr.z) < 0.9 else Vector3(1, 0, 0)).normalized()
		H.shard_n(bp, T, p + dr * r * 0.5, sd, dr, H.blade(r * 0.18, r * (0.7 + 0.5 * H.rnd(seed + 40 + i)), 0.8, seed + 60 + i), 0.02, K.rp(K.ACID if i % 2 else K.CRYSTAL), {"glass": true})


static func ground_ring(S: Array, T: Dictionary, c: Vector3, R: float, w: float, col: Color, gaps := 0.0, ticks := 0, seed := 7400, rot := 0.0) -> void:
	if not K.FX:   # effect geometry: FX pass only (the sheet tool lays it over the outlined body)
		return
	var gp := M.part(S, 1, 0.04)
	var nseg := 4 if gaps > 0.0 else 1
	for sgi in nseg:
		var a0 := rot + TAU * sgi / nseg
		var a1 := a0 + TAU / nseg * (1.0 - gaps)
		var ring: Array = []
		var rr: Array = []
		var m := 28 if gaps <= 0.0 else 9
		for j in m + 1:
			var an := lerpf(a0, a1, float(j) / m)
			ring.append(c + Vector3(cos(an) * R, sin(an) * R, 0.04))
			rr.append(Vector2(w, w * 0.4))
		K.tube(gp, T, ring, rr, UPZ, func(_t, _a): return K.rp(col), 5, 1, {"glass": true})
	for j in ticks:
		var an := rot + TAU * (j + 0.5) / ticks
		var rd := Vector3(cos(an), sin(an), 0)
		H.shard_n(gp, T, c + rd * (R + 0.12) + Vector3(0, 0, 0.05), UPZ, rd, H.blade(0.16, 0.45, 0.8, seed + j), 0.01, K.rp(K.ACID), {"glass": true})


static func arc(S: Array, T: Dictionary, c: Vector3, e1: Vector3, e2: Vector3, R: float, a0: float, a1: float, w: float, col: Color, n := 16) -> void:
	if not K.FX:   # effect geometry: FX pass only (the sheet tool lays it over the outlined body)
		return
	var gp := M.part(S, 1, 0.06)
	var ring: Array = []
	var rr: Array = []
	for j in n + 1:
		var an := lerpf(a0, a1, float(j) / n)
		ring.append(c + e1 * cos(an) * R + e2 * sin(an) * R)
		rr.append(Vector2(w, w))
	K.tube(gp, T, ring, rr, e1.cross(e2), func(_t, _a): return K.rp(col), 5, 1, {"glass": true})


## Abstract venom-light glyph mark (no letters, no cuneiform): a broken chevron-and-slash sigil of glass shards at c,
## lying in the plane (e1, e2), size s. Variant picks the mark.
static func glyph(S: Array, T: Dictionary, c: Vector3, e1: Vector3, e2: Vector3, s: float, variant: int, col := K.ACID) -> void:
	if not K.FX:   # effect geometry: FX pass only (the sheet tool lays it over the outlined body)
		return
	var gp := M.part(S, 1, 0.08)
	var nrm := e1.cross(e2).normalized()
	var strokes: Array = []
	match variant % 4:   # abstract serpent sigils: fang-chevron with eye dots, zigzag, open hood with an eye, broken diamond
		0: strokes = [[Vector2(-0.5, 0.3), Vector2(0.0, -0.4)], [Vector2(0.0, -0.4), Vector2(0.5, 0.3)], [Vector2(-0.25, 0.55), Vector2(-0.25, 0.55)], [Vector2(0.25, 0.55), Vector2(0.25, 0.55)]]
		1: strokes = [[Vector2(-0.5, -0.4), Vector2(-0.17, 0.4)], [Vector2(-0.17, 0.4), Vector2(0.17, -0.4)], [Vector2(0.17, -0.4), Vector2(0.5, 0.4)]]
		2: strokes = [[Vector2(-0.5, -0.45), Vector2(0.0, 0.5)], [Vector2(0.0, 0.5), Vector2(0.5, -0.45)], [Vector2(0.0, -0.12), Vector2(0.0, -0.12)]]
		_: strokes = [[Vector2(-0.5, 0.0), Vector2(0.0, 0.5)], [Vector2(0.0, 0.5), Vector2(0.5, 0.0)], [Vector2(0.5, 0.0), Vector2(0.0, -0.5)], [Vector2(0.1, 0.0), Vector2(0.1, 0.05)]]
	for st: Array in strokes:
		var a: Vector2 = st[0]
		var b: Vector2 = st[1]
		var pa := c + (e1 * a.x + e2 * a.y) * s
		var pb := c + (e1 * b.x + e2 * b.y) * s
		var L := maxf(pa.distance_to(pb), s * 0.12)
		H.shard_n(gp, T, (pa + pb) * 0.5, nrm, (pb - pa) if pa.distance_to(pb) > 0.001 else e2,
			[Vector2(-0.07 * s, -0.5 * L), Vector2(0.07 * s, -0.5 * L), Vector2(0.05 * s, 0.5 * L), Vector2(0.0, 0.58 * L), Vector2(-0.05 * s, 0.5 * L)], 0.012, K.rp(col), {"glass": true})


## Venom-light tether from p0 to p1 sagging by sag (m), with pulse beads and a glyph ring at the far end.
static func tether(S: Array, T: Dictionary, p0: Vector3, p1: Vector3, sag: float, w: float, pulses := 3, seed := 9100) -> Array:
	if not K.FX:   # effect geometry: FX pass only
		return []
	var tp := M.part(S, 1, 0.1)
	var nodes: Array = []
	var radii: Array = []
	var n := 12
	for i in n + 1:
		var t := float(i) / n
		var p := p0.lerp(p1, t) + Vector3(0, 0, -sag * 4.0 * t * (1.0 - t)) + Vector3(0, 0, 0.05 * sin(t * 18.0)) * (1.0 - absf(t - 0.5) * 2.0)
		nodes.append(p)
		radii.append(Vector2(w, w) * (1.0 - 0.3 * t))
	K.tube(tp, T, nodes, radii, Vector3(0, 0, 1) if absf((p1 - p0).normalized().z) < 0.9 else Vector3(1, 0, 0), func(_t, _a): return K.rp(K.CRYSTAL), 6, 2, {"glass": true})
	# a twisted second strand of acid around the core
	var n2: Array = []
	var r2: Array = []
	var d := (p1 - p0).normalized()
	var e1 := d.cross(UPZ).normalized()
	var e2 := e1.cross(d).normalized()
	for i in n * 2 + 1:
		var t := float(i) / (n * 2)
		var c := p0.lerp(p1, t) + Vector3(0, 0, -sag * 4.0 * t * (1.0 - t))
		n2.append(c + (e1 * cos(t * 22.0) + e2 * sin(t * 22.0)) * w * 2.4)
		r2.append(Vector2(w, w) * 0.35)
	K.tube(tp, T, n2, r2, e2, func(_t, _a): return K.rp(K.ACID), 4, 1, {"glass": true})
	for i in pulses:
		var t := 0.2 + 0.6 * i / float(maxi(pulses - 1, 1))
		var c := p0.lerp(p1, t) + Vector3(0, 0, -sag * 4.0 * t * (1.0 - t))
		K.blob(tp, T, c, Vector3(w, w, w) * 3.2, K.rp(K.ACID), 0.0, 0.0, 0.0, 8)
	return nodes


## Seed-ground sprout: a stem of acid glass and green, with thorned leaf shards, at ground point p, height h.
static func sprout(S: Array, T: Dictionary, p: Vector3, h: float, seed := 9300) -> void:
	var sp := M.part(S, 1, 0.05)
	var stem := [p, p + Vector3(0.03, 0.02, h * 0.4), p + Vector3(-0.02, 0.0, h * 0.75), p + Vector3(0.02, -0.01, h)]
	K.tube(sp, T, stem, [Vector2(0.035, 0.035), Vector2(0.03, 0.03), Vector2(0.022, 0.022), Vector2(0.006, 0.006)], Vector3(1, 0, 0), K.flat_col(K.GREEN_D), 6, 2)
	for i in 6:
		var t := 0.3 + 0.12 * i
		var a := TAU * H.rnd(seed + i) + i * 2.1
		var base := p + Vector3(0, 0, h * t)
		var dr := Vector3(cos(a), sin(a), 0.55 + 0.3 * H.rnd(seed + 10 + i)).normalized()
		H.shard_n(sp, T, base + dr * h * 0.13, dr.cross(UPZ).cross(dr).normalized(), dr, H.blade(h * 0.1, h * (0.28 - 0.02 * i), 0.9, seed + 20 + i), 0.008,
			K.rp(K.GREEN if i % 2 else K.ACID_D))
	K.blob(sp, T, p + Vector3(0, 0, h), Vector3(0.05, 0.05, 0.07), K.rp(K.ACID), 0.0, 0.0, 0.0, 8)   # glowing seed bud
	H.shard_n(sp, T, p + Vector3(0, 0, h + 0.05), Vector3(1, 0, 0), UPZ, H.blade(0.06, 0.16, 0.0, seed + 40), 0.02, K.rp(K.ACID), {"glass": true})


## Bone-thorn spike bursting from cracked ground (thorn wall, root guard): base p, height h, lean dir.
static func thorn(S: Array, T: Dictionary, p: Vector3, h: float, lean: Vector3, seed := 9500) -> void:
	var sp := M.part(S, 1, 0.03)
	var top := p + (UPZ + lean * 0.35).normalized() * h
	var ax := (top - p).normalized()
	var sd := ax.cross(Vector3(1, 0, 0) if absf(ax.x) < 0.9 else Vector3(0, 1, 0)).normalized()
	# main spike: two crossed blade shards (faceted bone) with an acid tip
	H.shard_n(sp, T, p.lerp(top, 0.5), sd, ax, H.blade(h * 0.34, h, 0.9, seed), 0.08 * h, K.rp(K.BONE_Y))
	H.shard_n(sp, T, p.lerp(top, 0.42), ax.cross(sd), ax, H.blade(h * 0.28, h * 0.85, 0.9, seed + 1), 0.07 * h, K.rp(K.BONE_S))
	H.spike(sp, T, top - ax * h * 0.12, top + ax * h * 0.06, h * 0.03, K.rp(K.ACID_D))
	for i in 3:   # side barbs
		var t := 0.3 + 0.18 * i
		var a := TAU * H.rnd(seed + 5 + i)
		var dr := (Vector3(cos(a), sin(a), 0.6)).normalized()
		H.spike(sp, T, p.lerp(top, t), p.lerp(top, t) + dr * h * 0.22, h * 0.035, K.rp(K.BONE_Y))
	# broken ground plates heaved up round the base
	for i in 5:
		var a := TAU * i / 5.0 + H.rnd(seed + 9 + i)
		var dr := Vector3(cos(a), sin(a), 0)
		H.shard_n(sp, T, p + dr * h * 0.16 + Vector3(0, 0, 0.03), (UPZ * 0.6 + dr).normalized(), dr.cross(UPZ), H.blade(h * 0.16, h * 0.2, 0.5, seed + 20 + i), 0.03,
			K.rp(Color8(58, 50, 38)))


## Ritual armlets: a bronze ring and bone-bead bands on each forearm and upper arm (break the bare scaled arms).
static func armlets(S: Array, r: Dictionary, sp: Dictionary) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var pt := M.part(S, 1, 0.035)
	for key in ["Tel", "Ter", "Tsl", "Tsr"]:
		var Te: Dictionary = r[key]
		var fore: bool = key.begins_with("Te")
		var zs: Array = [-0.12 * k, -0.3 * k] if fore else [-0.3 * k]
		for zi in zs.size():
			var z: float = zs[zi]
			var rad: float = (0.1 if fore else 0.125) * k * bu
			if zi == 0:   # bronze ring with a raised ridge
				var nodes: Array = []
				var radii: Array = []
				for i in 13:
					var a := TAU * float(i % 12) / 12.0
					nodes.append(Vector3(cos(a) * rad, sin(a) * rad, z))
					radii.append(Vector2(0.02, 0.028) * k)
				K.tube(pt, Te, nodes, radii, UPZ, K.flat_col(K.BRONZE), 5, 1, {"caps": false})
			elif K.HD:   # a band of bone beads (@2x only: speckle at 1x)
				for i in 9:
					var a := TAU * i / 9.0
					K.blob(pt, Te, Vector3(cos(a) * rad * 1.05, sin(a) * rad * 1.05, z), Vector3(0.022, 0.022, 0.026) * k, K.rp(K.BONE if i % 2 else K.BONE_S), 0.0, 0.0, 0.0, 6)


## The cobra-hood frame exactly as K.predator() builds it (so cloth can lie on the hood): returns the frame and its
## caste width / height / flare.
static func hood_frame(r: Dictionary, sp: Dictionary, a: Dictionary) -> Dictionary:
	var k: float = r.k
	var nk := float(a.get("neck", 0.0))
	var tz := 0.86 * k
	var lean := float(a.get("lean", 0.0)) + 0.42 + 0.3 * float(sp.get("hunch", 0.0))
	var n1 := Vector3((0.16 + 0.35 * nk) * k, 0, tz + (0.28 - 0.05 * nk) * k)
	var n2 := Vector3((0.32 + 0.6 * nk) * k, 0, tz + (0.5 - 0.14 * nk) * k)
	var hy := float(a.get("hy", 0.0))
	var Thd := M.sub(r.T, (n1 + n2) * 0.5 + Vector3(-0.1 * k, 0, 0.0), hy * 0.7, lean * 0.85 - 0.25)
	return {"T": Thd, "w": float(sp.get("hood_w", 0.8)) * k, "h": float(sp.get("hood_h", 0.55)) * k, "flare": float(a.get("flare", 0.3))}


static func hood_pt(w: float, hgt: float, flare: float, u: float, v: float, back: float, grow := 1.0) -> Vector3:
	var half := lerpf(0.12, w * 0.5, clampf(flare, 0.0, 1.0))
	var wid := half * pow(sin(PI * (0.06 + 0.86 * clampf(u, 0.0, 1.0))), 0.6) * grow
	var curve := -0.06 * w + v * v * wid * (0.75 - 0.3 * flare)
	return Vector3(curve - back, v * wid, (-0.62 + 0.97 * u) * hgt)


## Veil over the huge hood (Oracle-speaker): torn dark cloth laid over the back of the cobra hood, overhanging its rim,
## with torn strips hanging from the lower edge and the rims, and a bone-bead fringe along the rim.
static func hood_veil(S: Array, r: Dictionary, sp: Dictionary, a: Dictionary, Tw: Dictionary, seed := 5300) -> void:
	var hf := hood_frame(r, sp, a)
	var Thd: Dictionary = hf.T
	var w: float = hf.w
	var hgt: float = hf.h
	var fl: float = hf.flare
	var pt := M.part(S, 1, 0.0)
	var rows := 7
	var cols := 10
	var grid: Array = []
	for i in rows + 1:
		var u := lerpf(0.05, 1.04, float(i) / rows)
		var row: Array = []
		for j in cols + 1:
			var v := lerpf(-1.08, 1.08, float(j) / cols)
			var p := hood_pt(w, hgt, fl, u, v, 0.1 + (0.025 if j % 2 == 1 else 0.0), 1.06)
			row.append(p)
		grid.append(row)
	var rb: Array = K.rp(K.ROBE)
	var rk: Array = K.rp(ROBE_K)
	for i in rows:
		for j in cols:
			if i < 2 and H.rnd(seed + i * 17 + j) < 0.25:
				continue   # torn holes at the lower edge show the scaled hood beneath
			var q := [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
			_two(pt, Thd, q, rk if j % 3 == 0 else rb, {"edge": false})
	# torn strips hanging from the two rims and the lower edge (world down)
	var bn: Array = K.rp(K.BONE)
	for e: int in [0, cols]:
		for i in range(1, rows, 2):
			var p0 := M.wm(Thd, grid[i][e])
			var p1 := M.wm(Thd, grid[i + 1][e])
			var od := M.wm(Thd, grid[i][e] + Vector3(0, 0.3 * (1.0 if e == cols else -1.0), 0)) - p0
			od.z = 0.0
			panel(pt, Tw, p0, p1, od.normalized(), 0.04, minf(p0.z, p1.z) - (0.35 + 0.3 * H.rnd(seed + 40 + i + e)) * hgt, rk, seed + 60 + i + e,
				{"rows": 3, "cols": 1, "jag": 0.08, "tear": 0.0, "ramp2": rb})
	# bone-bead fringe along the rim edge (the veil's weights)
	for j in range(0, cols + 1, 1):
		var tp := M.wm(Thd, grid[rows][j])
		var p := tp
		if j % 2 == 0:
			for b in 3:
				p = tp + Vector3(0, 0, -(0.03 + 0.04 * b) * hgt)
				K.blob(pt, Tw, p, Vector3(0.018, 0.018, 0.022) * hgt, bn, 0.0, 0.0, 0.0, 5)
			M.dline(pt, Tw, tp, p, K.LEATHER)


## A crystal mind-shard grown into the palm (hand frame Te): a cluster of faceted glass shards splaying from the palm,
## acid veins up the wrist. s = scale (0..1.4). Returns the cluster tip (world).
static func mind_shard(S: Array, r: Dictionary, key: String, s := 1.0) -> Vector3:
	var k: float = r.k
	var Te: Dictionary = r[key]
	var pt := M.part(S, 1, 0.07)
	var fa := 0.4 * k
	var hc := Vector3(0.03 * k, 0, -fa - 0.06 * k)
	var tip := hc
	for i in 7:
		var an := TAU * i / 7.0
		var dr := Vector3(1.0, cos(an) * 0.55, -0.35 + sin(an) * 0.55).normalized() if i > 0 else Vector3(1, 0, -0.3).normalized()
		var L := (0.26 if i == 0 else 0.13 + 0.06 * H.rnd(5400 + i)) * k * s
		var sd := dr.cross(Vector3(0, 0, 1)).normalized()
		H.shard_n(pt, Te, hc + dr * L * 0.5, sd, dr, H.blade(L * 0.36, L, 0.0, 5420 + i), L * 0.18, K.rp(K.CRYSTAL if i % 2 == 0 else K.ACID), {"glass": true})
		if i == 0:
			tip = hc + dr * L
	for i in 3:   # venom-light veins up the wrist into the forearm
		var an := TAU * i / 3.0
		var p0 := Vector3(cos(an) * 0.075 * k, sin(an) * 0.075 * k, -fa * 0.95)
		var p1 := Vector3(cos(an + 0.4) * 0.085 * k, sin(an + 0.4) * 0.085 * k, -fa * 0.35)
		H.shard_n(pt, Te, (p0 + p1) * 0.5, Vector3(cos(an + 0.2), sin(an + 0.2), 0), p1 - p0, H.blade(0.014 * k, p0.distance_to(p1), 0.6, 5440 + i), 0.006 * k, K.rp(K.ACID), {"glass": true})
	return M.wm(Te, tip)


## A ring of glyph marks orbiting centre c in the plane (e1, e2), radius R.
static func glyph_ring(S: Array, T: Dictionary, c: Vector3, e1: Vector3, e2: Vector3, R0: float, n: int, s: float, rot := 0.0, col := K.ACID) -> void:
	var nrm := e1.cross(e2).normalized()
	arc(S, T, c, e1, e2, R0, rot, rot + TAU, 0.012, K.CRYSTAL, 28)
	for i in n:
		var an := rot + TAU * i / n
		var p := c + (e1 * cos(an) + e2 * sin(an)) * R0
		var tg := (e1 * -sin(an) + e2 * cos(an)).normalized()
		glyph(S, T, p, tg, nrm.cross(tg).normalized() * -1.0, s, i, col)


# ------------------------------------------------------------------ M4 sprite-set helpers (shared by the four robed units)
## Pose blend: floats, Vector3s and float arrays lerp; anything else switches at the half.
static func mix(p0: Dictionary, p1: Dictionary, t: float) -> Dictionary:
	var o := {}
	for key in p0.keys() + p1.keys():
		if o.has(key):
			continue
		var v0 = p0.get(key, p1.get(key))
		var v1 = p1.get(key, p0.get(key))
		if (v0 is float or v0 is int) and (v1 is float or v1 is int):
			o[key] = lerpf(float(v0), float(v1), t)
		elif v0 is Vector3 and v1 is Vector3:
			o[key] = (v0 as Vector3).lerp(v1, t)
		elif v0 is Array and v1 is Array:
			var arr: Array = []
			for i in (v0 as Array).size():
				arr.append(lerpf(float(v0[i]), float(v1[i]), t))
			o[key] = arr
		else:
			o[key] = v1 if t >= 0.5 else v0
	return o


static func with(p: Dictionary, extra: Dictionary) -> Dictionary:
	var o := p.duplicate(true)
	for key in extra:
		o[key] = extra[key]
	return o


static func without(p: Dictionary, keys: Array) -> Dictionary:
	var o := p.duplicate(true)
	for key in keys:
		o.erase(key)
	return o
