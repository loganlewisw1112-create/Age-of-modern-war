extends RefCounted
## G18 Vhessar v2 (owner redesign interview 2026-12-10 12:03-12:16, "go" 12:17): shared look and anatomy kit.
## Owner: "the vhessar should be SCARY and big green scaly creatures with snake tongues with terrifying attacks and
## intelligence"; v1 units "look like toys". Locked answers this kit implements:
##   Q1 A apex-predator intelligence (cobra hood that flares, forked tongue, slit pupils, multi-fanged jaw)
##   Q2 A 9-11 ft (line 2.8 m, elite 3.3 m, Thrall 2.3 m)   Q9 A digitigrade bipeds with a heavy tail, every caste
##   Q7 A venom predator: mamba-green back, yellow-green belly, black chevron banding, hood eye-mark, acid eyes/venom,
##        tarnished bronze + bone kit                       Q10 A caste = hood size/shape, NO horns anywhere
##   Q3 A serpent-forged machines (segmented serpent hulls, scale-plate alloy, cobra-hood prows, fang emitters,
##        a coiled serpent-brain mind core in a green-lit crystal tank; no legs, no boxes, no single eye)
## Geometry is built in local metres (f forward, r right, z up, ground origin under the body) with the project mesh
## kit (g7_cn_mesh.gd faces + render_z) so the same model renders as an 8x concept sheet and as the game sprite.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

# ------------------------------------------------------------------ palette (Q7 A venom predator)
const GREEN := Color8(58, 122, 52)       # mamba-green back scales
const GREEN_D := Color8(30, 72, 34)      # deep green (flanks in shade, limbs)
const GREEN_L := Color8(104, 160, 64)    # light green transition to the belly
const BELLY := Color8(186, 198, 86)      # yellow-green belly scutes
const BAND := Color8(20, 28, 18)         # black chevron banding
const ACID := Color8(196, 255, 58)       # acid yellow-green: eyes, venom, glow
const ACID_D := Color8(98, 160, 24)
const MOUTH := Color8(96, 30, 44)        # mouth interior
const TONGUE := Color8(25, 22, 25)       # black forked tongue
const FANG := Color8(236, 228, 200)      # fangs, claws, bone
const BONE := Color8(214, 200, 162)
const BONE_D := Color8(150, 132, 98)
const BRONZE := Color8(150, 104, 50)     # tarnished bronze kit
const BRONZE_L := Color8(196, 146, 72)
const VERD := Color8(76, 128, 104)       # verdigris on old bronze
const LEATHER := Color8(84, 54, 34)
const ROBE := Color8(36, 38, 28)         # dark priest robes (green-black, never Machine gunmetal)
const ROBE_L := Color8(62, 58, 40)
const ALLOY := Color8(40, 58, 42)        # serpent-forged green-black alloy (armour, machine hulls)
const ALLOY_L := Color8(70, 96, 64)
const CRYSTAL := Color8(150, 236, 120)   # mind-core tank glass
const CLOTH := Color8(150, 150, 150)     # team cloth (grey = team mask)
const DUST := Color(0.55, 0.48, 0.36, 0.5)
# grim palette (owner 2026-12-10 12:52 redesign: Shedu Q6 darkened venom, Lancer Q11 worn black-green alloy)
const SKIN_K := Color8(18, 30, 20)       # near-black green back
const SKIN_D2 := Color8(32, 48, 32)      # dark flank
const BELLY_P := Color8(132, 134, 96)    # sickly pale belly
const BONE_Y := Color8(184, 164, 112)    # yellowed bone
const BONE_S := Color8(108, 88, 60)      # stained bone
const ALLOY_K := Color8(34, 46, 37)      # worn near-black green alloy
const CABLE := Color8(30, 26, 20)        # cable musculature
const RAW := Color8(92, 28, 30)          # raw flesh in wounds / mouth

static var FX := true    # effects pass (the sheet tools render twice and lay effects over the outlined body)
static var HD := false   # fine detail (scale rows, scute lines, cuneiform) only at >= 2x
static var DENS := 1     # tessellation multiplier: 1 for sprites, 2-3 for the smooth concept renderer (vh2r)


static func rp(c: Color) -> Array:
	return L.rp(c)


static func W(T: Dictionary) -> Dictionary:
	return M.pose(T.o, 0.0)


static func ik(a0: Vector3, end: Vector3, la: float, lb: float, hint: Vector3) -> Vector3:
	var d := end - a0
	var dl := clampf(d.length(), 0.001, la + lb - 0.001)
	var dn := d.normalized()
	var x := (la * la - lb * lb + dl * dl) / (2.0 * dl)
	var h := sqrt(maxf(0.0, la * la - x * x))
	var side := (hint - dn * hint.dot(dn))
	if side.length() < 0.01:
		side = Vector3(0, 0, 1)
	return a0 + dn * x + side.normalized() * h


static func gait(ph: float, stride: float, lift: float, duty := 0.6) -> Vector2:
	var p := fposmod(ph, 1.0)
	if p < duty:
		return Vector2(lerpf(stride * 0.5, -stride * 0.5, p / duty), 0.0)
	var t := (p - duty) / (1.0 - duty)
	return Vector2(lerpf(-stride * 0.5, stride * 0.5, t), lift * sin(PI * t))


# ------------------------------------------------------------------ smooth tubes (the organic-form workhorse)
static func _cr(p0, p1, p2, p3, t: float):
	return ((p1 * 2.0) + (p2 - p0) * t + (p0 * 2.0 - p1 * 5.0 + p2 * 4.0 - p3) * (t * t) + (p1 * 3.0 - p0 - p2 * 3.0 + p3) * (t * t * t)) * 0.5


## Catmull-Rom resample of nodes (Vector3) and radii (Vector2: half-width, half-height) to `seg` steps per span.
static func spline(nodes: Array, radii: Array, seg: int) -> Array:
	var P: Array = []
	var R: Array = []
	var n := nodes.size()
	for i in n - 1:
		var p0: Vector3 = nodes[maxi(i - 1, 0)]
		var p1: Vector3 = nodes[i]
		var p2: Vector3 = nodes[i + 1]
		var p3: Vector3 = nodes[mini(i + 2, n - 1)]
		var r0: Vector2 = radii[maxi(i - 1, 0)]
		var r1: Vector2 = radii[i]
		var r2: Vector2 = radii[i + 1]
		var r3: Vector2 = radii[mini(i + 2, n - 1)]
		for s in seg:
			var t := float(s) / seg
			P.append(_cr(p0, p1, p2, p3, t))
			R.append(_cr(r0, r1, r2, r3, t))
	P.append(nodes[n - 1])
	R.append(radii[n - 1])
	return [P, R]


## Tube through `nodes` (local metres in T) with elliptic sections `radii` (x = across, y = dorsal-ventral).
## `up` = the dorsal reference direction. Colour per face from col(t 0..1 along, a angle: 0 = dorsal, PI = ventral)
## -> ramp Array. n = facets around. caps closes both ends. Returns the resampled spine for attaching parts.
static func tube(pt: Dictionary, T: Dictionary, nodes: Array, radii: Array, up: Vector3, col: Callable, n := 12,
		seg := 3, opt := {}) -> Array:
	n *= DENS
	seg *= DENS
	var sp := spline(nodes, radii, seg)
	var P: Array = sp[0]
	var R: Array = sp[1]
	var m := P.size()
	var rings: Array = []
	for i in m:
		var tg: Vector3 = ((P[mini(i + 1, m - 1)] as Vector3) - (P[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := tg.cross(up)
		if side.length() < 0.01:
			side = tg.cross(Vector3(1, 0, 0))
		side = side.normalized()
		var dors := side.cross(tg).normalized()
		var rr: Vector2 = R[i]
		var ring: Array = []
		for k in n:
			var a := TAU * k / n
			ring.append((P[i] as Vector3) + side * sin(a) * rr.x + dors * cos(a) * rr.y)
		rings.append(ring)
	for i in m - 1:
		var t := (i + 0.5) / float(m - 1)
		var c := ((P[i] as Vector3) + (P[i + 1] as Vector3)) * 0.5
		for k in n:
			var k2 := (k + 1) % n
			var a := TAU * (k + 0.5) / n
			M.face(pt, T, [rings[i][k], rings[i + 1][k], rings[i + 1][k2], rings[i][k2]], c, col.call(t, a), opt)
	if bool(opt.get("caps", true)):
		for e in [0, m - 1]:
			var cc: Vector3 = P[e]
			var nb: Vector3 = P[1] if e == 0 else P[m - 2]
			M.face(pt, T, rings[e], nb, col.call(0.0 if e == 0 else 1.0, 0.0), opt)
	return [P, R]


## Ellipsoid blob (muscle mass, joint, eye socket) at c with semi-axes ax, rotated yaw/pitch/roll.
static func blob(pt: Dictionary, T: Dictionary, c: Vector3, ax: Vector3, ramp: Array, yaw := 0.0, pitch := 0.0, roll := 0.0, n := 10) -> void:
	var Tb := M.sub(T, c, yaw, pitch, roll)
	var nodes: Array = []
	var radii: Array = []
	for i in 7:
		var u := -1.0 + 2.0 * i / 6.0
		var s := sqrt(maxf(0.0, 1.0 - u * u))
		nodes.append(Vector3(u * ax.x, 0, 0))
		radii.append(Vector2(maxf(0.002, s * ax.y), maxf(0.002, s * ax.z)))
	tube(pt, Tb, nodes, radii, Vector3(0, 0, 1), func(_t, _a): return ramp, n, 1, {"caps": false})


## Cone / claw / fang from a to b with base radius r.
static func cone(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r: float, ramp: Array, n := 6) -> void:
	tube(pt, T, [a, a.lerp(b, 0.5), b], [Vector2(r, r), Vector2(r * 0.55, r * 0.55), Vector2(r * 0.04, r * 0.04)],
		Vector3(0, 0, 1) if absf((b - a).normalized().z) < 0.9 else Vector3(1, 0, 0), func(_t, _a): return ramp, n, 1, {"caps": false})


# ------------------------------------------------------------------ the scale colouring (Q7 A)
## Body colour: mamba back, light flank, yellow-green belly scutes, black chevron bands across the back every
## `bands` of the length (phase shifts them), glow 0..1 unused on skin (eyes and venom carry the acid colour).
static func skin_col(bands: float, phase := 0.0, dark := false, belly := true, bw := -0.45) -> Callable:
	var g: Array = rp(GREEN_D if dark else GREEN)
	var gl: Array = rp(GREEN_L)
	var be: Array = rp(BELLY)
	var bd: Array = rp(BAND)
	return func(t: float, a: float) -> Array:
		var ca := cos(a)   # +1 dorsal, -1 ventral
		if belly and ca < bw:
			return be
		if ca < bw + 0.4:
			return gl
		if bands > 0.0 and ca > 0.4 and fposmod(t * bands + phase, 1.0) < 0.22:
			return bd
		return g


static func flat_col(c: Color) -> Callable:
	var r: Array = rp(c)
	return func(_t, _a): return r


# ------------------------------------------------------------------ the head (Q1 A, Q10 A: no horns)
## Predator head in its own frame Th (f forward along the snout, z up). k = size, jaw 0..1 open, tongue 0..1 out,
## eye g 0..1 (acid glow, 0 = dead). Long flat skull, heavy brow ridges over slit pupils, wide hinged jaw, two long
## upper fangs + tooth rows, black forked tongue. Returns the mouth point and the snout tip (local to Th).
static func head(pt: Dictionary, Th: Dictionary, k: float, jaw: float, tongue: float, g := 1.0) -> Dictionary:
	var sk := skin_col(0.0)
	# upper skull + snout
	tube(pt, Th, [Vector3(-0.2, 0, 0.02), Vector3(-0.05, 0, 0.04), Vector3(0.12, 0, 0.035), Vector3(0.28, 0, 0.0), Vector3(0.38, 0, -0.025)].map(func(v): return v * k),
		[Vector2(0.17, 0.085), Vector2(0.185, 0.09), Vector2(0.14, 0.075), Vector2(0.09, 0.055), Vector2(0.045, 0.03)].map(func(v): return v * k),
		Vector3(0, 0, 1), sk, 12, 2)
	# brow ridges (no horns): heavy scaled ridges over the eyes, swept back into the skull
	for s: float in [-1.0, 1.0]:
		# angry supraocular plates: low and forward over the eye, rising and widening back into the skull
		tube(pt, Th, [Vector3(0.23, s * 0.07, 0.06) * k, Vector3(0.14, s * 0.12, 0.085) * k, Vector3(0.02, s * 0.14, 0.1) * k, Vector3(-0.12, s * 0.12, 0.09) * k],
			[Vector2(0.02, 0.018) * k, Vector2(0.04, 0.03) * k, Vector2(0.045, 0.035) * k, Vector2(0.02, 0.02) * k], Vector3(0, 0, 1), flat_col(GREEN_D), 6, 2)
		# eye: acid sclera with a black vertical slit pupil, sunk under the brow
		var ec := ACID.lerp(Color8(60, 70, 40), 1.0 - clampf(g, 0.0, 1.0))
		var e0 := Vector3(0.13, s * 0.128, 0.045) * k
		M.dpoly(pt, Th, [e0 + Vector3(0.06, -s * 0.012, -0.012) * k, e0 + Vector3(0.01, s * 0.004, 0.022) * k, e0 + Vector3(-0.05, 0, 0.012) * k, e0 + Vector3(-0.01, -s * 0.006, -0.022) * k], ec, Vector3(0.25, s, 0.2))
		M.dline(pt, Th, e0 + Vector3(0.004, s * 0.004, 0.02) * k, e0 + Vector3(0.0, s * 0.002, -0.02) * k, BAND, Vector3(0.25, s, 0.2))
		# nostril pit + heat pit
		M.dpx(pt, Th, Vector3(0.355, s * 0.025, 0.0) * k, BAND, Vector3(1, s * 0.3, 0.2))
		if HD:
			for i in 4:   # scale rows along the cheek
				M.dline(pt, Th, Vector3(0.22 - 0.09 * i, s * 0.115, 0.02) * k, Vector3(0.18 - 0.09 * i, s * 0.12, -0.04) * k, GREEN_D, Vector3(0, s, 0))
	# lower jaw hinged at the back of the skull, drops open (up to ~70 deg)
	var Tj := M.sub(Th, Vector3(-0.12, 0, -0.04) * k, 0.0, -1.2 * jaw)
	tube(pt, Tj, [Vector3(0.0, 0, 0), Vector3(0.18, 0, -0.01), Vector3(0.36, 0, -0.005), Vector3(0.47, 0, 0.0)].map(func(v): return v * k),
		[Vector2(0.16, 0.06), Vector2(0.13, 0.05), Vector2(0.08, 0.035), Vector2(0.035, 0.02)].map(func(v): return v * k),
		Vector3(0, 0, 1), func(_t, a): return rp(BELLY) if cos(a) < 0.0 else rp(MOUTH if jaw > 0.15 else GREEN_L), 10, 2)
	# teeth: two long upper fangs + rows (upper set hangs from the skull, lower from the jaw)
	var fr: Array = rp(FANG)
	for s: float in [-1.0, 1.0]:
		cone(pt, Th, Vector3(0.29, s * 0.05, -0.035) * k, Vector3(0.32 + 0.04 * jaw, s * 0.045, -0.04 - (0.11 + 0.07 * jaw)) * k, 0.016 * k, fr, 5)
		for i in 4:
			var f := 0.24 - 0.07 * i
			cone(pt, Th, Vector3(f, s * (0.07 + 0.012 * i), -0.045) * k, Vector3(f + 0.005, s * (0.07 + 0.012 * i), -0.075) * k, 0.006 * k, fr, 4)
			cone(pt, Tj, Vector3(f + 0.12, s * (0.055 + 0.01 * i), 0.02) * k, Vector3(f + 0.12, s * (0.055 + 0.01 * i), 0.05) * k, 0.006 * k, fr, 4)
	# forked tongue: flicks out of the mouth, splits into two tines
	if tongue > 0.02:
		var tl := 0.38 * tongue
		var base := Vector3(0.25, 0, -0.05) * k
		var mid := base + Vector3(tl * 0.7, 0, -0.01 - 0.03 * sin(tongue * 6.0)) * k
		L.rod(pt, Th, base, mid, 0.012 * k, rp(TONGUE), 4)
		for s: float in [-1.0, 1.0]:
			L.rod(pt, Th, mid, mid + Vector3(tl * 0.3, s * 0.035, 0.01 * s) * k, 0.007 * k, rp(TONGUE), 3)
	return {"mouth": Vector3(0.38, 0, -0.05) * k, "snout": Vector3(0.4, 0, -0.02) * k}


## Cobra hood (Q1 A, Q10 A caste mark) around the neck in frame Tn (f forward, z up the neck). w = caste width (m),
## hgt = hood height along the neck, flare 0..1 (folded -> fully spread). Front face: belly scutes; back: green with
## the black-and-acid eye-mark. rim: optional Color for a bronze circlet along the rim (Hierarch caste).
static func hood(pt: Dictionary, Tn: Dictionary, w: float, hgt: float, flare: float, rim = null, mark := true) -> void:
	var half := lerpf(0.12, w * 0.5, clampf(flare, 0.0, 1.0))
	var cols := 9 * DENS
	var rows := 6 * DENS
	var grid: Array = []
	for i in rows:
		var u := float(i) / (rows - 1)              # 0 bottom .. 1 top of the hood
		var wid := half * pow(sin(PI * (0.06 + 0.86 * u)), 0.6)
		var row: Array = []
		for j in cols:
			var v := -1.0 + 2.0 * j / (cols - 1)  # -1 .. 1 across
			var curve := -0.06 * w + v * v * wid * (0.75 - 0.3 * flare)   # dished: wraps forward round the neck at the edges
			row.append(Vector3(curve, v * wid, (-0.62 + 0.97 * u) * hgt))
		grid.append(row)
	var front: Array = rp(BELLY.darkened(0.12))
	var throat: Array = rp(BAND)
	var back: Array = rp(GREEN)
	var bd: Array = rp(BAND)
	for i in rows - 1:
		for j in cols - 1:
			var q := [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
			var c: Vector3 = (q[0] + q[2]) * 0.5
			# front side (faces +f) and back side (faces -f) as two faces
			var uc := (i + 0.5) / float(rows - 1)
			var tb := (uc > 0.2 and uc < 0.4) or (uc > 0.6 and uc < 0.8)   # two black throat bands across the pale hood front
			M.face(pt, Tn, q, c - Vector3(0.2, 0, 0), throat if tb else front, {"edge": false})
			var edge := j < DENS or j >= cols - 1 - DENS
			M.face(pt, Tn, q, c + Vector3(0.2, 0, 0), bd if edge else back, {"edge": false})
	# front scute lines (yellow throat scutes) and the back eye-mark (scary false eyes on the back of the hood)
	for i in 4:
		var z := hgt * (-0.5 + 0.2 * i)
		M.dline(pt, Tn, Vector3(0.02, -half * 0.35, z), Vector3(0.02, half * 0.35, z), BELLY.darkened(0.35), Vector3(1, 0, 0))
	if mark and flare > 0.3:
		for s: float in [-1.0, 1.0]:
			var c0 := Vector3(-0.07, s * half * 0.42, hgt * 0.02)
			var rr := half * 0.2
			var ring: Array = []
			var dot: Array = []
			for a in 8:
				var t := TAU * a / 8.0
				ring.append(c0 + Vector3(-0.005, cos(t) * rr, sin(t) * rr * 1.2))
				dot.append(c0 + Vector3(-0.01, cos(t) * rr * 0.45, sin(t) * rr * 0.6))
			M.dpoly(pt, Tn, ring, BAND, Vector3(-1, 0, 0))
			M.dpoly(pt, Tn, dot, ACID.lerp(BAND, 0.25), Vector3(-1, 0, 0))
	if rim != null:   # bronze circlet riding the hood rim (Hierarch: no horns, a crown of metal)
		var top: Array = []
		for j in cols:
			top.append(grid[rows - 1][j])
		for j in cols - 1:
			L.rod(pt, Tn, top[j] + Vector3(0, 0, 0.02), top[j + 1] + Vector3(0, 0, 0.02), 0.025, rp(rim), 5)
		for i in rows - 1:
			for e in [0, cols - 1]:
				L.rod(pt, Tn, grid[i][e], grid[i + 1][e], 0.018, rp(rim), 4)


## Point on the torso surface in the body frame Tb (kept in step with the torso tube in predator()): z body-local
## height / k (-0.04 .. 0.86), a angle (0 = spine, PI = sternum, +PI/2 = right flank), off >= 1 pushes it outward.
## The pectoral swell (z 0.5-0.75, front) is included so straps lie over the chest instead of through it.
static func torso_pt(k: float, bu: float, z: float, a: float, off := 1.04) -> Vector3:
	var zs := [-0.04, 0.26, 0.55, 0.86]
	var cx := [0.0, 0.05, 0.1, 0.08]
	var ra := [0.23, 0.24, 0.4, 0.44]
	var rd := [0.19, 0.19, 0.3, 0.26]
	var zz := clampf(z, -0.04, 0.86)
	var i := 0
	while i < 2 and zz > float(zs[i + 1]):
		i += 1
	var t: float = (zz - float(zs[i])) / (float(zs[i + 1]) - float(zs[i]))
	var x: float = lerpf(cx[i], cx[i + 1], t) * k
	var r_a: float = lerpf(ra[i], ra[i + 1], t) * k * bu
	var r_d: float = lerpf(rd[i], rd[i + 1], t) * k * bu
	var front := maxf(0.0, -cos(a))
	var pec := front * maxf(0.0, 1.0 - absf(zz - 0.62) / 0.16) * 0.09 * k * bu
	return Vector3(x - cos(a) * (r_d * off + pec), sin(a) * r_a * off, z * k)


# ------------------------------------------------------------------ the predator body (Q2 A, Q9 A)
## Every Vhessar caste. sp: h (standing height to the crown of the head, m; line 2.8, elite 3.3, Thrall 2.3),
## bulk (1 = line soldier), hood_w / hood_h (caste mark, Q10 A), rim (Color or null: Hierarch circlet), tail (m),
## hunch 0..1, bands (chevron count on the tail).
## a (pose): ph (walk phase, < 0 standing), stride, lift, bob, lean (+ forward, rad, on top of the predator stoop),
## crouch 0..1, twist, hy / hp (head yaw / + = head down), jaw 0..1, tongue 0..1, flare 0..1 (hood), neck 0..1
## (strike: the neck shoots forward), tail (sway), la / ra: [swing fwd, raise out, elbow bend] rad, fall 0..1 +
## fall_dir (+1 back, -1 forward), glow 0..1 (eyes), kneel 0..1.
## Returns frames and points for kit: T (body), Tn (neck base), Th (head), Tsl / Tsr (shoulders), Tel / Ter
## (forearms), lh / rh (hand points, world), lf / rf (forearm dirs, world), chest / hip points (body frame).
static func predator(S: Array, T: Dictionary, sp: Dictionary, a: Dictionary) -> Dictionary:
	var h := float(sp.get("h", 2.8))
	var k := h / 2.8
	var bu := float(sp.get("bulk", 1.0))
	var crouch := float(a.get("crouch", 0.0))
	var kneel := float(a.get("kneel", 0.0))
	var fall := float(a.get("fall", 0.0))
	var Tw := T
	if fall > 0.0:
		var fd := float(a.get("fall_dir", -1.0))
		var piv := Vector3(-0.3 * fd * k, 0.0, 0.0)
		Tw = M.sub(M.sub(T, piv, 0.0, fd * 1.4 * fall), -piv)
	var ph := float(a.get("ph", -1.0))
	var stride := float(a.get("stride", 0.9)) * k
	var lift := float(a.get("lift", 0.3)) * k
	var hipz := 1.12 * k * (1.0 - 0.28 * crouch - 0.35 * kneel) + float(a.get("bob", 0.0)) * k
	var stoop := 0.42 + 0.3 * float(sp.get("hunch", 0.0))
	var lean := float(a.get("lean", 0.0)) + stoop
	var Tb := M.sub(Tw, Vector3(0, 0, hipz), float(a.get("twist", 0.0)), -lean)
	var out := {"T": Tb}
	var sk := skin_col(0.0)
	var skd := skin_col(3.0, 0.1, true, false)
	# ---- legs: digitigrade (thick thigh forward, shin back, long raised metatarsus, three huge toe claws)
	for s: float in [-1.0, 1.0]:
		var lp := M.part(S, 1, 0.01)
		var gp := Vector2.ZERO
		if ph >= 0.0:
			gp = gait(ph + (0.5 if s > 0.0 else 0.0), stride, lift)
		var foot := Vector3(gp.x + 0.12 * k, s * 0.24 * k, gp.y)
		if kneel > 0.0 and s > 0.0:
			foot = foot.lerp(Vector3(-0.55 * k, s * 0.24 * k, 0.0), kneel)
		var footw := M.wm(Tw, foot)
		var hip := M.wm(Tb, Vector3(-0.02 * k, s * 0.19 * k * bu, -0.02 * k))
		var ankle := M.wm(Tw, foot + Vector3(-0.26 * k, 0.0, 0.34 * k))
		var knee := ik(hip, ankle, 0.56 * k, 0.6 * k, M.wdir(Tw, Vector3(1, 0, 0.2)))
		var Tx := W(T)
		tube(lp, Tx, [hip + Vector3(0, 0, 0.08 * k), hip.lerp(knee, 0.4), hip.lerp(knee, 0.75), knee], [Vector2(0.19, 0.2) * k * bu, Vector2(0.21, 0.2) * k * bu, Vector2(0.16, 0.16) * k * bu, Vector2(0.115, 0.115) * k * bu],
			M.wdir(Tw, Vector3(-1, 0, 0)), skd, 10, 2)
		blob(lp, Tx, knee, Vector3(0.12, 0.12, 0.12) * k * bu, rp(GREEN_D))
		tube(lp, Tx, [knee, knee.lerp(ankle, 0.5), ankle], [Vector2(0.12, 0.125) * k * bu, Vector2(0.1, 0.095) * k * bu, Vector2(0.075, 0.07) * k * bu],
			M.wdir(Tw, Vector3(-1, 0, 0)), skd, 8, 2)
		tube(lp, Tx, [ankle, ankle.lerp(footw, 0.5), footw + Vector3(0, 0, 0.04 * k)], [Vector2(0.075, 0.07) * k, Vector2(0.065, 0.06) * k, Vector2(0.075, 0.045) * k],
			Vector3(0, 0, 1), flat_col(GREEN_D), 8, 1)
		var fdir := M.wdir(Tw, Vector3(1, 0, 0))
		var sdir := M.wdir(Tw, Vector3(0, 1, 0))
		for t: float in [-1.0, 0.0, 1.0]:   # three toes ending in hooked claws
			var tb := footw + Vector3(0, 0, 0.04 * k)
			var tt := tb + fdir * (0.2 + 0.05 * (1.0 - absf(t))) * k + sdir * t * 0.09 * k
			tube(lp, Tx, [tb, tt], [Vector2(0.03, 0.025) * k, Vector2(0.02, 0.018) * k], Vector3(0, 0, 1), flat_col(GREEN_D), 6, 1)
			cone(lp, Tx, tt, tt + fdir * 0.1 * k + Vector3(0, 0, -0.04 * k), 0.022 * k, rp(BAND), 5)
		cone(lp, Tx, ankle + Vector3(0, 0, -0.1 * k), ankle - fdir * 0.1 * k + Vector3(0, 0, -0.18 * k), 0.02 * k, rp(BAND), 4)   # dewclaw
		out["knee" + ("r" if s > 0.0 else "l")] = knee
		out["ankle" + ("r" if s > 0.0 else "l")] = ankle
	var pt := M.part(S, 1)
	# ---- tail: heavy, banded, swaying counterweight
	var tl := float(sp.get("tail", 1.2)) * k
	var sw := float(a.get("tail", 0.0))
	tube(pt, Tb, [Vector3(-0.05 * k, 0, 0.02 * k), Vector3(-0.2 * k - tl * 0.15, sw * 0.05 * k, -0.12 * k), Vector3(-0.2 * k - tl * 0.45, sw * 0.25 * k, -0.42 * k),
		Vector3(-0.2 * k - tl * 0.75, sw * 0.5 * k + 0.12 * k, -0.6 * k + 0.15 * crouch * k), Vector3(-0.2 * k - tl, sw * 0.8 * k + 0.05 * k, -0.62 * k + 0.2 * crouch * k)],
		[Vector2(0.21, 0.2) * k * bu, Vector2(0.19, 0.17) * k * bu, Vector2(0.13, 0.11) * k, Vector2(0.07, 0.06) * k, Vector2(0.015, 0.012) * k],
		Vector3(0, 0, 1), skin_col(float(sp.get("bands", 6.0)), 0.3), 10, 3)
	# ---- torso: narrow waist, deep keel chest, massive shoulders (dorsal = back of the body)
	var tz := 0.86 * k
	tube(pt, Tb, [Vector3(0.0, 0, -0.04 * k), Vector3(0.05 * k, 0, 0.26 * k), Vector3(0.1 * k, 0, 0.55 * k), Vector3(0.08 * k, 0, tz)],
		[Vector2(0.23, 0.19) * k * bu, Vector2(0.24, 0.19) * k * bu, Vector2(0.4, 0.3) * k * bu, Vector2(0.44, 0.26) * k * bu],
		Vector3(-1, 0, 0), skin_col(4.0, 0.6, false, true, -0.72), 14, 3)
	var mus: Array = rp(GREEN)
	blob(pt, Tb, Vector3(-0.02 * k, 0, 0.02 * k), Vector3(0.22, 0.27, 0.18) * k * bu, rp(GREEN_D))   # pelvis: ties the thighs into the body
	var bel: Array = rp(BELLY)
	for s: float in [-1.0, 1.0]:
		blob(pt, Tb, Vector3(0.2 * k, s * 0.15 * k * bu, 0.62 * k), Vector3(0.16, 0.13, 0.09) * k * bu, rp(GREEN_L), s * 0.2, 0.3)       # pectoral
		blob(pt, Tb, Vector3(-0.05 * k, s * 0.2 * k * bu, 0.72 * k), Vector3(0.12, 0.14, 0.22) * k * bu, mus, 0.0, 1.2)          # lat / back
		blob(pt, Tb, Vector3(0.02 * k, s * 0.14 * k * bu, 0.9 * k), Vector3(0.14, 0.12, 0.08) * k * bu, mus, 0.0, -0.4)          # trapezius
	for i in 4:   # belly scute plates
		var z := 0.06 * k + 0.12 * k * i
		M.dline(pt, Tb, Vector3(0.2 * k * bu, -0.11 * k, z), Vector3(0.2 * k * bu, 0.11 * k, z), BELLY.darkened(0.3), Vector3(1, 0, 0))
	# ---- neck (S-curve, thick) -> head; the strike shoots it forward
	var nk := float(a.get("neck", 0.0))
	var n0 := Vector3(0.1 * k, 0, tz - 0.02 * k)
	var n1 := Vector3((0.16 + 0.35 * nk) * k, 0, tz + (0.28 - 0.05 * nk) * k)
	var n2 := Vector3((0.32 + 0.6 * nk) * k, 0, tz + (0.5 - 0.14 * nk) * k)
	var hy := float(a.get("hy", 0.0))
	tube(pt, Tb, [n0, n1, n2], [Vector2(0.21, 0.2) * k * bu, Vector2(0.17, 0.16) * k, Vector2(0.14, 0.13) * k], Vector3(-1, 0, 0), skin_col(0.0), 12, 2)
	var Tn := M.sub(Tb, n1, hy * 0.5, lean * 0.6)
	out["Tn"] = Tn
	var Th := M.sub(Tb, n2 + Vector3(0.02 * k, 0, 0.02 * k), hy, lean - float(a.get("hp", 0.0)))
	out["Th"] = Th
	var hp := M.part(S, 1, 0.05)
	var hd := head(hp, Th, k * float(sp.get("head_k", 1.25)), float(a.get("jaw", 0.0)), float(a.get("tongue", 0.0)), float(a.get("glow", 1.0)))
	out["mouth"] = M.wm(Th, hd.mouth)
	# hood: behind the head, spread around the upper neck (caste width/height), flares before strikes
	var Thd := M.sub(Tb, (n1 + n2) * 0.5 + Vector3(-0.1 * k, 0, 0.0), hy * 0.7, lean * 0.85 - 0.25)
	hood(M.part(S, 1, -0.02), Thd, float(sp.get("hood_w", 0.8)) * k, float(sp.get("hood_h", 0.55)) * k, float(a.get("flare", 0.3)), sp.get("rim", null))
	# ---- arms: huge shoulders, thick forearms, three-clawed hands
	for s: float in [-1.0, 1.0]:
		var key := "ra" if s > 0.0 else "la"
		var ap: Array = a.get(key, [0.05, 0.22, 0.5])
		var sh := Vector3(0.04 * k, s * 0.4 * k * bu, 0.8 * k)
		var Ts := M.sub(Tb, sh, 0.0, float(ap[0]) + lean * 0.85, s * float(ap[1]))
		var ua := 0.42 * k
		var fa := 0.4 * k
		var Te := M.sub(Ts, Vector3(0, 0, -ua), 0.0, float(ap[2]))
		var ap2 := M.part(S, 1, 0.02 * s)
		blob(ap2, Ts, Vector3(0, s * 0.01 * k, -0.07 * k), Vector3(0.15, 0.15, 0.2) * k * bu, mus)                                    # deltoid
		tube(ap2, Ts, [Vector3(0, 0, 0), Vector3(0.02 * k, 0, -ua * 0.5), Vector3(0, 0, -ua)], [Vector2(0.12, 0.12) * k * bu, Vector2(0.115, 0.13) * k * bu, Vector2(0.075, 0.075) * k * bu],
			Vector3(-1, 0, 0), skin_col(2.0, 0.2, false, false), 10, 2)
		tube(ap2, Te, [Vector3(0, 0, 0), Vector3(0.01 * k, 0, -fa * 0.45), Vector3(0, 0, -fa)], [Vector2(0.08, 0.08) * k * bu, Vector2(0.095, 0.085) * k * bu, Vector2(0.055, 0.05) * k * bu],
			Vector3(-1, 0, 0), skin_col(2.0, 0.6, false, false), 10, 2)
		var hc := Vector3(0, 0, -fa - 0.05 * k)
		blob(ap2, Te, hc, Vector3(0.07, 0.06, 0.05) * k, rp(GREEN_D))
		for f in 3:   # clawed fingers curling forward
			var fy := (-0.03 + 0.03 * f) * k
			var f0 := hc + Vector3(0.04 * k, fy, -0.03 * k)
			var f1 := f0 + Vector3(0.08 * k, 0, -0.07 * k)
			tube(ap2, Te, [f0, f1], [Vector2(0.024, 0.024) * k, Vector2(0.018, 0.018) * k], Vector3(0, 0, 1), flat_col(GREEN_D), 5, 1)
			cone(ap2, Te, f1, f1 + Vector3(0.1 * k, 0, -0.08 * k), 0.018 * k, rp(BAND), 5)
		var hw := M.wm(Te, hc)
		out[key.substr(0, 1) + "h"] = hw
		out[key.substr(0, 1) + "f"] = (hw - M.wm(Te, Vector3.ZERO)).normalized()
		out["Ts" + key.substr(0, 1)] = Ts
		out["Te" + key.substr(0, 1)] = Te
	out["chest"] = Vector3(0.2 * k, 0, 0.6 * k)
	out["k"] = k
	return out
