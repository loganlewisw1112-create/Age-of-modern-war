extends RefCounted
## G18 Vhessar v2 M8: the Viper special-forces warrior caste lib (builder b7). Owner M8 interview (SPEC_v2 "M8 interview"):
##   WQ0 new specialised warrior class (tactical, some melee, long range, heavy firepower, agile assassin; + assault WQ1)
##   WQ1 a + b + c: special-forces power armour, hunter camo cloaks + bone blades, the war-guard's ornate bronze-black finish
##   WQ2 caste mark = the ARMOURED BLADE-HOOD: the cobra hood sheathed in segmented plates, a bronze blade edge along the
##       rim, one glowing rune line; NO horns. "some of them actually need advanced guns"
##   WQ3 every warrior also carries a bone glaive or blade
## The body is the shared predator kit (K.predator) and the shared power armour (AL.armour), both read-only. The kit's own
## cobra hood is shrunk out of sight (sp.hood_w / hood_h tiny) and the blade-hood is built here in its place (sp.vh_w /
## vh_h). Anti-toy rule: plates, blades and gun bodies are faceted (H.shard_n, chamfered slabs), never smooth tubes.
## Blade-hood vs the existing caste hoods (castes_1x_zoom4.png): Hierarch huge round fan + circlet, Ritual wide round
## war-hood with false eyes, Planter narrow tall priest hood, Thrall ragged frill. The Viper hood is a mid-width ANGULAR
## coffin shape (straight edges), near-black plate (not green / belly), outlined in bronze, its widest corners ending in
## down-raked bronze blade tips at shoulder height, one rune line tracing the rim. Nothing on it points up.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_armour_lib.gd")
const HL = preload("res://tools/art/g18_vh2_harness_lib.gd")

const UPZ := Vector3(0, 0, 1)
# hunter camo (WQ1 b): mossy olive blotches on black-green; never Machine grey
const CAMO_A := Color8(64, 80, 42)     # olive drab
const CAMO_B := Color8(34, 50, 30)     # deep moss
const CAMO_C := Color8(104, 100, 62)     # dry-grass khaki
const BONE_W := Color8(200, 186, 146)  # war-bone (blades): K.BONE_Y lifted so it reads against the dark armour
const LENS := Color8(150, 236, 120)    # sight lenses (glass)


# ================================================================== small helpers
## A thin flat strip (shard) from a to b lying on a surface with normal nrm (nrm must not be parallel to b - a).
static func strip(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, nrm: Vector3, w: float, ramp: Array, opt := {}) -> void:
	var ln := a.distance_to(b)
	if ln < 0.001:
		return
	H.shard_n(pt, T, (a + b) * 0.5, nrm, b - a, [Vector2(-0.5 * w, -0.5 * ln), Vector2(0.5 * w, -0.5 * ln), Vector2(0.5 * w, 0.5 * ln), Vector2(-0.5 * w, 0.5 * ln)], w * 0.6, ramp, opt)


## A glowing rune line (WQ2): glass dashes from a to b on a surface with normal nrm; at >= 2x each dash carries a glyph
## tick (carved script), at 1x it is one solid line so it still reads. glow 0..1 fades it toward dead alloy (death).
static func rune(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, nrm: Vector3, w: float, glow := 1.0, seed := 0, dashes := 3) -> void:
	var col := AL.glow_col(K.ACID, glow)
	var opt := {"glass": glow > 0.35}
	if not K.HD:
		strip(pt, T, a, b, nrm, w * 1.35, K.rp(col), opt)
		return
	var d := b - a
	var side := nrm.cross(d).normalized()
	var tl := d.length() / dashes * 0.3
	for i in dashes:
		var p0 := a + d * ((float(i) + 0.06) / dashes)
		var p1 := a + d * ((float(i) + 0.88) / dashes)
		strip(pt, T, p0, p1, nrm, w, K.rp(col), opt)
		var tk := p0.lerp(p1, 0.25 + 0.5 * H.rnd(seed + i))
		var sg := 1.0 if H.rnd(seed + 10 + i) > 0.5 else -1.0
		strip(pt, T, tk, tk + side * tl * sg + d.normalized() * tl * 0.35, nrm, w * 0.7, K.rp(col), opt)


## Rivets: tiny bronze pyramids at points pts on a surface with normal nrm (only at >= 2x, where they read).
static func rivets(pt: Dictionary, T: Dictionary, pts: Array, nrm: Vector3, s: float) -> void:
	if not K.HD:
		return
	var n := nrm.normalized()
	for p: Vector3 in pts:
		H.spike(pt, T, p, p + n * s, s * 0.9, K.rp(K.BRONZE_L))


## Coiled-serpent sigil (WQ1 c ornate war-guard): a raised bronze spiral (3 turns) ending in a wedge serpent head, at c
## on a surface with normal nrm, up = head direction, radius R.
static func sigil(pt: Dictionary, T: Dictionary, c: Vector3, nrm: Vector3, up: Vector3, R: float, ramp: Array) -> void:
	var n := nrm.normalized()
	var u := (up - n * up.dot(n)).normalized()
	var s := n.cross(u).normalized()
	var m := 14 if K.HD else 7
	var prev := c
	for i in m + 1:
		var t := float(i) / m
		var an := t * TAU * 1.6
		var rr := R * (0.18 + 0.82 * t)
		var p := c + (s * cos(an) + u * sin(an)) * rr + n * R * 0.08
		if i > 0:
			L.rod(pt, T, prev, p, R * 0.075, ramp, 4)
		prev = p
	H.shard_n(pt, T, prev + u * R * 0.12, n, u, [Vector2(-0.16 * R, -0.12 * R), Vector2(0.16 * R, -0.12 * R), Vector2(0.06 * R, 0.24 * R), Vector2(-0.06 * R, 0.24 * R)], R * 0.12, ramp)


## Camo colour of cloak cell (i, j): smooth blotches (two interfering waves), 4 tones.
static func camo(i: int, j: int, seed: int) -> Color:
	var v := sin(float(i) * 1.9 + float(j) * 0.7 + float(seed)) + sin(float(j) * 2.3 - float(i) * 1.3 + float(seed) * 0.37)
	if v > 0.9:
		return CAMO_C
	if v > 0.0:
		return CAMO_A
	if v > -0.9:
		return CAMO_B
	return K.SKIN_K


# ================================================================== the body
## Hood frame, identical to the one K.predator() builds its kit hood in (x forward, z up the neck).
static func hood_frame(r: Dictionary, sp: Dictionary, a: Dictionary) -> Dictionary:
	var k: float = r.k
	var Tb: Dictionary = r.T
	var nk := float(a.get("neck", 0.0))
	var tz := 0.86 * k
	var n1 := Vector3((0.16 + 0.35 * nk) * k, 0, tz + (0.28 - 0.05 * nk) * k)
	var n2 := Vector3((0.32 + 0.6 * nk) * k, 0, tz + (0.5 - 0.14 * nk) * k)
	var lean := float(a.get("lean", 0.0)) + 0.42 + 0.3 * float(sp.get("hunch", 0.0))
	var hy := float(a.get("hy", 0.0))
	return M.sub(Tb, (n1 + n2) * 0.5 + Vector3(-0.1 * k, 0, 0.0), hy * 0.7, lean * 0.85 - 0.25)


## The Viper body: K.predator (kit hood hidden: give sp.hood_w ~0.24, hood_h ~0.3) + power armour (AL.armour, no
## shoulder spikes near the hood) + the armoured blade-hood (sp.vh_w / vh_h, metres at k = 1) + skull lames + the
## war-guard extras (sigil, runes, war-belt, back power spine). o: wt (plate weight), seed.
## Returns the predator dict plus Thd (hood frame), Tw, yaw, gl (glow 0..1 from a.glow).
static func body(S: Array, T: Dictionary, sp: Dictionary, a: Dictionary, o := {}) -> Dictionary:
	var r := K.predator(S, T, sp, a)
	var k: float = r.k
	var Tw := K.W(T)
	var yaw := float(T.yaw)
	var gl := float(a.get("glow", 1.0))
	var sd := int(o.get("seed", 9000))
	AL.armour(S, r, sp, Tw, yaw, {"wt": float(o.get("wt", 1.0)), "seed": sd, "scutes": 6, "lames": 3, "spikes": false, "team_cap": true, "glow": gl})
	var Thd := hood_frame(r, sp, a)
	var hw := float(sp.get("vh_w", 1.2))
	var hh := float(sp.get("vh_h", 0.8))
	if not K.HD:   # 1x readability (SPRITE_BRIEF: key silhouette parts may be thickened at 1x)
		hw *= 1.12
		hh *= 1.06
	blade_hood(S, Thd, k, hw * k, hh * k, float(a.get("flare", 0.4)), gl, sd + 500)
	skull_lames(S, r.Th, k * float(sp.get("head_k", 1.25)), sd + 600)
	war_guard(S, r, sp, Tw, gl, sd + 700)
	r["Thd"] = Thd
	r["Tw"] = Tw
	r["yaw"] = yaw
	r["gl"] = gl
	return r


## Blade-hood profile: half-width fraction at height u (0 neck .. 1 crown). Piecewise straight = angular coffin outline.
static func _hwf(u: float) -> float:
	if u < 0.36:
		return lerpf(0.34, 1.0, u / 0.36)
	if u < 0.8:
		return lerpf(1.0, 0.8, (u - 0.36) / 0.44)
	return lerpf(0.8, 0.34, (u - 0.8) / 0.2)


## Point on the blade-hood surface: u 0..1 up, v -1..1 across. Dished a little forward at the edges; the crown is swept
## back so the hood lies behind the head, never standing up over it.
static func hood_pt(u: float, v: float, half: float, hgt: float, flare: float) -> Vector3:
	var wid := half * _hwf(u)
	var x := -0.22 * hgt + v * v * wid * (0.42 - 0.16 * flare) - 0.16 * hgt * maxf(0.0, u - 0.5) / 0.5
	return Vector3(x, v * wid, (-0.58 + 0.95 * u) * hgt)


static func _hood_n(u: float, v: float, half: float, hgt: float, flare: float) -> Vector3:   # outward (back) normal
	var du := hood_pt(u + 0.02, v, half, hgt, flare) - hood_pt(u - 0.02, v, half, hgt, flare)
	var dv := hood_pt(u, v + 0.02, half, hgt, flare) - hood_pt(u, v - 0.02, half, hgt, flare)
	var n := du.cross(dv).normalized()
	return -n if n.x > 0.0 else n


## THE CASTE MARK (WQ2): the armoured blade-hood in hood frame Tn. w = full width, hgt = height (metres), flare 0..1 (the
## plates only open from 62% to 100%: armour does not fold flat). Layers: a dark hood membrane (both faces), 5 rows of
## shingled scute lames (near-black alloy), a bronze blade edge along both side rims (saw teeth raked DOWN-outward, the
## widest corner a long blade tip at shoulder height), a plain bronze band over the crown (no teeth up top), bronze hood
## ribs on the inner face, and one glowing rune line tracing the rim on the back. Returns the two blade tips (local).
static func blade_hood(S: Array, Tn: Dictionary, k: float, w: float, hgt: float, flare: float, glow := 1.0, seed := 9500) -> Array:
	var pt := M.part(S, 1, -0.02)
	var fl := clampf(flare, 0.0, 1.0)
	var half := w * 0.5 * lerpf(0.62, 1.0, fl)
	var NR := 7
	var NC := 9
	var grid: Array = []
	for i in NR:
		var row: Array = []
		for j in NC:
			row.append(hood_pt(float(i) / (NR - 1), -1.0 + 2.0 * j / (NC - 1), half, hgt, fl))
		grid.append(row)
	var inner: Array = K.rp(K.SKIN_D2)
	var back: Array = K.rp(K.ALLOY_K)
	var sep := Vector3(0.008 * k, 0, 0)   # the two faces sit apart (coincident two-sided faces render see-through)
	for i in NR - 1:
		for j in NC - 1:
			var q := [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
			var c: Vector3 = (q[0] + q[2]) * 0.5
			M.face(pt, Tn, [q[0] + sep, q[1] + sep, q[2] + sep, q[3] + sep], c - Vector3(0.2, 0, 0), inner, {"edge": false})
			M.face(pt, Tn, [q[0] - sep, q[1] - sep, q[2] - sep, q[3] - sep], c + Vector3(0.2, 0, 0), back, {"edge": false})
	# inner face: bronze hood ribs fanning from the neck to the rim (the cobra's rib bones, armoured)
	var brz: Array = K.rp(K.BRONZE)
	for j in 6:   # each rib follows the dished surface in 4 segments (a straight chord would cut through to the back)
		var v := -0.9 + 1.8 * j / 5.0
		for m in 4:
			var u0 := lerpf(0.08, 0.86, float(m) / 4.0)
			var u1 := lerpf(0.08, 0.86, float(m + 1) / 4.0)
			var a0 := hood_pt(u0, v * lerpf(0.35, 1.0, u0 / 0.86), half, hgt, fl) - _hood_n(u0, v, half, hgt, fl) * 0.02 * k
			var a1 := hood_pt(u1, v * lerpf(0.35, 1.0, u1 / 0.86), half, hgt, fl) - _hood_n(u1, v, half, hgt, fl) * 0.02 * k
			strip(pt, Tn, a0, a1, -_hood_n(u0, v, half, hgt, fl), 0.025 * k, brz)
	# back: 5 rows of shingled scute lames, each row tipped out at the bottom so it overlaps the one below
	var lp := M.part(S, 1, -0.015)
	var rows := 5
	for i in rows:
		var u := lerpf(0.1, 0.72, float(i) / (rows - 1))   # top row stays under the crown band: nothing pokes up
		var ncol := 5 if i < rows - 1 else 4
		var wid := half * _hwf(u)
		for j in ncol:
			var v := (-1.0 + 2.0 * (float(j) + 0.5) / ncol) * 0.86
			var c := hood_pt(u, v, half, hgt, fl)
			var n := _hood_n(u, v, half, hgt, fl)
			var up := hood_pt(u + 0.05, v, half, hgt, fl) - hood_pt(u - 0.05, v, half, hgt, fl)
			var outer := j == 0 or j == ncol - 1
			AL.plate(lp, Tn, c + n * 0.04 * k, n + Vector3(0, 0, -0.2), up, lame(wid * 2.0 * 0.86 / ncol * 1.36, hgt * 0.8 / rows * 1.9, seed + i * 10 + j),
				0.024 * k, K.rp(K.ALLOY_K if (i + j) % 2 == 0 else K.ALLOY), K.BRONZE_L if outer else K.BRONZE)
			if K.HD:   # a bronze rivet at the top of each lame
				rivets(lp, Tn, [c + n * 0.065 * k + up.normalized() * hgt * 0.06], n, 0.012 * k)
	# bronze blade edge along both side rims: saw teeth raked down-outward; the widest corner is the long blade tip
	var tips: Array = []
	for s: float in [-1.0, 1.0]:
		var nb := 6
		for m in nb:
			var u := lerpf(0.04, 0.6, float(m) / (nb - 1))
			var rp0 := hood_pt(u, s, half, hgt, fl)
			var rp1 := hood_pt(u + 0.05, s, half, hgt, fl)
			var tg := (rp1 - rp0).normalized()
			var n := _hood_n(u, s * 0.97, half, hgt, fl)
			var outv := tg.cross(n).normalized()
			if outv.y * s < 0.0:
				outv = -outv
			var main := absf(u - 0.36) < 0.07
			var dirv := (outv + Vector3(0, 0, -0.55 if main else -0.4)).normalized()
			var bl := (0.3 if main else 0.1) * k
			var bw := (0.12 if main else 0.075) * k
			H.shard_n(pt, Tn, rp0 + dirv * bl * 0.32, n, dirv, H.blade(bw, bl, 0.5, seed + 100 + m + int(s) * 20), 0.03 * k, K.rp(K.BRONZE_L if main else K.BRONZE))
			if main:
				tips.append(rp0 + dirv * bl)
		# rim band: a bronze bar running down the edge under the teeth
		for m in 6:
			var u0 := lerpf(0.0, 0.8, float(m) / 6.0)
			var u1 := lerpf(0.0, 0.8, float(m + 1) / 6.0)
			L.rod(pt, Tn, hood_pt(u0, s, half, hgt, fl), hood_pt(u1, s, half, hgt, fl), 0.02 * k, brz, 5)
	# crown: a plain bronze band (no teeth, nothing standing up)
	var crown: Array = [hood_pt(0.8, -1.0, half, hgt, fl)]
	for j in 7:
		crown.append(hood_pt(1.0, -1.0 + 2.0 * j / 6.0, half, hgt, fl))
	crown.append(hood_pt(0.8, 1.0, half, hgt, fl))
	for j in crown.size() - 1:
		L.rod(pt, Tn, crown[j], crown[j + 1], 0.024 * k, K.rp(K.BRONZE_L), 5)
	# the one rune line: a single band of script straight across the hood (never a ring, never a slit: no false eye)
	var rpt := M.part(S, 1, -0.01)
	var nseg := 4
	for j in nseg:
		var v0 := lerpf(-0.84, 0.84, float(j) / nseg)
		var v1 := lerpf(-0.84, 0.84, float(j + 1) / nseg)
		var n0 := _hood_n(0.6, v0, half, hgt, fl)
		var p0 := hood_pt(0.6, v0, half, hgt, fl) + n0 * 0.085 * k
		var p1 := hood_pt(0.6, v1, half, hgt, fl) + _hood_n(0.6, v1, half, hgt, fl) * 0.085 * k
		rune(rpt, Tn, p0, p1, n0, 0.026 * k, glow, seed + 300 + j * 7, 2)
	return tips


## Lamella outline: straight top, short sides, a shallow chevron bottom (segmented armour band, not a tooth).
static func lame(w: float, h: float, seed: int) -> Array:
	var j := 0.06 * (H.rnd(seed) - 0.5)
	return [Vector2(-0.46 * w, 0.5 * h), Vector2(0.46 * w, 0.5 * h), Vector2(0.5 * w, 0.4 * h), Vector2((0.5 + j) * w, -0.44 * h), Vector2(0.0, -0.5 * h), Vector2((-0.5 - j) * w, -0.44 * h), Vector2(-0.5 * w, 0.4 * h)]


## Skull lames: three low segmented plates lying flat along the top of the skull (head frame Th, kh = head scale),
## bronze-edged, swept back and DOWN at the rear: armour on the head with nothing rising from it.
static func skull_lames(S: Array, Th: Dictionary, kh: float, seed := 9600) -> void:
	var pt := M.part(S, 1, 0.052)
	for i in 3:
		var x := (0.16 - 0.12 * i) * kh
		var z := (0.112 + 0.01 * i - 0.02 * maxf(0.0, float(i) - 1.0)) * kh
		AL.plate(pt, Th, Vector3(x, 0, z), Vector3(-0.15 - 0.1 * i, 0, 1), Vector3(-1, 0, -0.1 * i),
			AL.scute((0.13 + 0.02 * i) * kh, 0.13 * kh, seed + i), 0.016 * kh, K.rp(K.ALLOY_K if i % 2 == 0 else K.ALLOY), K.BRONZE)


## War-guard extras over AL.armour (WQ1 a + c): bronze coiled-serpent sigil on the sternum, rune lines on the flank
## plates and down the back, a bronze-plated war-belt with a serpent buckle, and a dorsal power spine (vented plates
## with glowing cells) between the shoulder blades. gl = glow.
static func war_guard(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, gl := 1.0, seed := 9700) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var pt := M.part(S, 1, 0.035)
	# sternum sigil (over the keel, upper chest)
	var sc := K.torso_pt(k, bu, 0.64, PI, 1.2)
	sigil(pt, Tb, sc, Vector3(1, 0, -0.15), UPZ, 0.12 * k, K.rp(K.BRONZE_L))
	# rune lines on the flank plates (front-side), and two down the back either side of the spine
	for s: float in [-1.0, 1.0]:
		var an := PI + s * 1.1
		var a0 := K.torso_pt(k, bu, 0.22, an, 1.2)
		var a1 := K.torso_pt(k, bu, 0.62, an, 1.2)
		var nrm := K.torso_pt(k, bu, 0.42, an, 1.6) - K.torso_pt(k, bu, 0.42, an, 1.0)
		rune(pt, Tb, a0, a1, nrm, 0.02 * k, gl, seed + int(s) * 11, 3)
		var b0 := K.torso_pt(k, bu, 0.25, s * 0.42, 1.16)
		var b1 := K.torso_pt(k, bu, 0.7, s * 0.42, 1.16)
		rune(pt, Tb, b0, b1, Vector3(-1, s * 0.4, -0.3), 0.02 * k, gl, seed + 40 + int(s) * 11, 3)
	# war-belt: a ring of bronze and alloy plates round the waist, a serpent-head buckle at the front
	var bp := M.part(S, 1, 0.04)
	for j in 12:
		var an := TAU * j / 12.0
		var c := K.torso_pt(k, bu, 0.06, an, 1.2)
		var n := K.torso_pt(k, bu, 0.06, an, 1.6) - K.torso_pt(k, bu, 0.06, an, 1.0)
		var isb := j % 2 == 0
		H.shard_n(bp, Tb, c, n, UPZ, [Vector2(-0.075 * k, -0.06 * k), Vector2(0.075 * k, -0.06 * k), Vector2(0.075 * k, 0.05 * k), Vector2(0.0, 0.075 * k), Vector2(-0.075 * k, 0.05 * k)],
			0.03 * k, K.rp(K.BRONZE if isb else K.ALLOY_K))
		rivets(bp, Tb, [c + n.normalized() * 0.03 * k], n, 0.01 * k)
	var bk := K.torso_pt(k, bu, 0.06, PI, 1.32)
	H.shard_n(bp, Tb, bk, Vector3(1, 0, 0.1), UPZ, [Vector2(-0.09 * k, 0.06 * k), Vector2(0.09 * k, 0.06 * k), Vector2(0.05 * k, -0.04 * k), Vector2(0.0, -0.11 * k), Vector2(-0.05 * k, -0.04 * k)],
		0.04 * k, K.rp(K.BRONZE_L))
	for s: float in [-1.0, 1.0]:   # the buckle serpent's two fangs
		H.spike(bp, Tb, bk + Vector3(0.03 * k, s * 0.025 * k, -0.05 * k), bk + Vector3(0.04 * k, s * 0.02 * k, -0.12 * k), 0.012 * k, K.rp(K.FANG))
		K.blob(bp, Tb, bk + Vector3(0.035 * k, s * 0.035 * k, 0.025 * k), Vector3(0.012, 0.012, 0.01) * k, K.rp(AL.glow_col(K.ACID, gl)), 0.0, 0.0, 0.0, 6)
	# dorsal power spine: three stacked vented plates between the shoulder blades, glowing cells in the gaps
	for i in 3:
		var z := 0.5 + 0.12 * i
		var c := K.torso_pt(k, bu, z, 0.0, 1.22)
		H.shard_n(pt, Tb, c, Vector3(-1, 0, -0.2), UPZ, [Vector2(-0.11 * k, -0.05 * k), Vector2(0.11 * k, -0.05 * k), Vector2(0.13 * k, 0.03 * k), Vector2(0.0, 0.07 * k), Vector2(-0.13 * k, 0.03 * k)],
			0.05 * k, K.rp(K.ALLOY if i % 2 else K.ALLOY_K))
		strip(pt, Tb, c + Vector3(-0.045 * k, -0.07 * k, 0.0), c + Vector3(-0.045 * k, 0.07 * k, 0.0), Vector3(-1, 0, -0.2), 0.012 * k, K.rp(K.BAND))
		if i < 2:
			HL.gblob(pt, Tb, c + Vector3(-0.03 * k, 0, 0.065 * k), Vector3(0.025, 0.07, 0.018) * k, AL.glow_col(K.ACID, gl), gl > 0.35, 6)


# ================================================================== the hunter camo cloak (WQ1 b)
## Cloak from the shoulder line down the back (body frame), then hanging free in world z, split into strips over the
## tail. o: a0 (half span round the back, rad), len (free hang at the spine, x k), side (free hang at the flanks), cols,
## seed, tear 0..1 (strip gaps), ghillie (number of hanging rag tatters), team (team band across the back).
static func cloak(S: Array, r: Dictionary, sp: Dictionary, o := {}) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var Tw: Dictionary = r.get("Tw", K.W(Tb))
	var pt := M.part(S, 1, -0.012)
	var NC := int(o.get("cols", 10))
	var a0 := float(o.get("a0", 1.25))
	var lb := float(o.get("len", 0.35)) * k
	var ls := float(o.get("side", 0.8)) * k
	var seed := int(o.get("seed", 9900))
	var tear := float(o.get("tear", 0.34))
	var zs := [0.86, 0.68, 0.48, 0.28, 0.08]
	var cols: Array = []
	for j in NC + 1:
		var an := lerpf(-a0, a0, float(j) / NC)
		var col: Array = []
		for z: float in zs:
			col.append(M.wm(Tb, K.torso_pt(k, bu, z, an, 1.34 + 0.38 * pow((0.86 - z) / 0.78, 1.5))))
		var last: Vector3 = col[col.size() - 1]
		var outd := M.wm(Tb, K.torso_pt(k, bu, 0.08, an, 1.6)) - M.wm(Tb, K.torso_pt(k, bu, 0.08, an, 1.0))
		outd.z = 0.0
		outd = outd.normalized()
		var hang := lerpf(lb, ls, pow(absf(an) / a0, 1.5)) * (0.8 + 0.4 * H.rnd(seed + j))
		for i in 3:
			var t := float(i + 1) / 3.0
			col.append(last + outd * hang * 0.3 * t + Vector3(0, 0, -hang * t))
		cols.append(col)
	var nrow: int = (cols[0] as Array).size()
	for j in NC:
		for i in nrow - 1:
			var free := i >= zs.size() - 1
			if free and j % 3 == 1 and H.rnd(seed + 50 + j) < tear * 2.0:
				continue   # strip gaps over the tail: the cloak hangs in hunter strips
			if i == nrow - 2 and H.rnd(seed + 80 + j * 3) < tear:
				continue   # ragged hem
			var c0: Array = cols[j]
			var c1: Array = cols[j + 1]
			var q := [c0[i], c1[i], c1[i + 1], c0[i + 1]]
			var c: Vector3 = (q[0] + q[2]) * 0.5
			var istm := i == 1 and bool(o.get("team", true))
			var colr := K.CLOTH if istm else camo(i, j, seed)
			var outn := (c - M.wm(Tb, Vector3(0, 0, 0.45 * k)))
			M.face(pt, Tw, q, c - outn, K.rp(colr), {"team": istm, "edge": false})
			M.face(pt, Tw, q, c + outn, K.rp(colr), {"team": istm, "edge": false})
	# bronze cloak clasps on both shoulders and a cord across the gorget
	for s: float in [-1.0, 1.0]:
		var cp := M.wm(Tb, K.torso_pt(k, bu, 0.84, s * a0, 1.4))
		H.shard_n(pt, Tw, cp, M.wm(Tb, K.torso_pt(k, bu, 0.84, s * a0, 1.8)) - cp, UPZ, [Vector2(-0.05 * k, -0.05 * k), Vector2(0.05 * k, -0.05 * k), Vector2(0.06 * k, 0.03 * k), Vector2(0.0, 0.07 * k), Vector2(-0.06 * k, 0.03 * k)], 0.03 * k, K.rp(K.BRONZE_L))
	# ghillie tatters: narrow rag strips hanging from the hem rows (marksman)
	var ng := int(o.get("ghillie", 0))
	for g in ng:
		var j := int(H.rnd(seed + 200 + g) * (NC + 1)) % (NC + 1)
		var col2: Array = cols[j]
		var i := zs.size() - 2 + int(H.rnd(seed + 220 + g) * 3.0)
		var p: Vector3 = col2[mini(i, col2.size() - 1)]
		var ln := (0.18 + 0.25 * H.rnd(seed + 240 + g)) * k
		var dr := Vector3(0.15 * (H.rnd(seed + 260 + g) - 0.5), 0.15 * (H.rnd(seed + 280 + g) - 0.5), -1.0)
		H.shard_n(pt, Tw, p + dr * ln * 0.5, Vector3(H.rnd(seed + 300 + g) - 0.5, H.rnd(seed + 320 + g) - 0.5, 0.0) + Vector3(0.01, 0.01, 0), dr,
			H.blade(0.05 * k, ln, 0.8, seed + 340 + g), 0.006 * k, K.rp(camo(g, g * 3, seed + 7)))


# ================================================================== gun building blocks (shared by every Viper gun)
## Gun frame: origin g (grip / hand point, world), f = barrel direction, u = gun up, s = side.
static func gframe(g: Vector3, d: Vector3, up: Vector3) -> Dictionary:
	var f := d.normalized()
	var u := up - f * up.dot(f)
	if u.length() < 0.01:
		u = Vector3(1, 0, 0) - f * f.x
	u = u.normalized()
	return {"o": g, "f": f, "s": f.cross(u).normalized(), "u": u}


## Point in a gun frame: x along the barrel, y to the side, z up (metres).
static func gp(F: Dictionary, x: float, y: float, z: float) -> Vector3:
	return (F.o as Vector3) + (F.f as Vector3) * x + (F.s as Vector3) * y + (F.u as Vector3) * z


## Chamfered slab (octagonal section) along the barrel from x0 to x1 at (y, z): half width hw, half height hh, chamfer ch,
## taper scales the x1 end. The basic military hardware block: receivers, shrouds, housings, pods.
static func slab(pt: Dictionary, T: Dictionary, F: Dictionary, x0: float, x1: float, y: float, z: float, hw: float, hh: float, ch: float, ramp: Array,
		taper := 1.0, opt := {}) -> void:
	var sec := [Vector2(-hw + ch, hh), Vector2(hw - ch, hh), Vector2(hw, hh - ch), Vector2(hw, -hh + ch), Vector2(hw - ch, -hh), Vector2(-hw + ch, -hh),
		Vector2(-hw, -hh + ch), Vector2(-hw, hh - ch)]
	var A: Array = []
	var B: Array = []
	for q: Vector2 in sec:
		A.append(gp(F, x0, y + q.x, z + q.y))
		B.append(gp(F, x1, y + q.x * taper, z + q.y * taper))
	var c := gp(F, (x0 + x1) * 0.5, y, z)
	for i in 8:
		var j := (i + 1) % 8
		M.face(pt, T, [A[i], A[j], B[j], B[i]], c, ramp, opt)
	M.face(pt, T, A, c, ramp, opt)
	M.face(pt, T, B, c, ramp, opt)


## Cylinder along the barrel axis from x0 to x1 at (y, z), radius r, n sides.
static func gcyl(pt: Dictionary, T: Dictionary, F: Dictionary, x0: float, x1: float, y: float, z: float, r: float, n: int, ramp: Array, opt := {}) -> void:
	M.cyl(pt, T, gp(F, (x0 + x1) * 0.5, y, z), F.f, r, absf(x1 - x0) * 0.5, n, ramp, opt)


## Plasma coil pack: bronze rings with glowing glass rings between them round a barrel from x0 to x1 at (y, z).
static func coils(pt: Dictionary, T: Dictionary, F: Dictionary, x0: float, x1: float, y: float, z: float, r: float, n: int, glow := 1.0) -> void:
	for i in n:
		var x := lerpf(x0, x1, float(i) / maxf(1.0, n - 1.0))
		gcyl(pt, T, F, x - 0.012 * r / 0.03, x + 0.012 * r / 0.03, y, z, r, 8, K.rp(K.BRONZE))
		if i < n - 1:
			var xm := x + (x1 - x0) / maxf(1.0, n - 1.0) * 0.5
			gcyl(pt, T, F, xm - 0.01 * r / 0.03, xm + 0.01 * r / 0.03, y, z, r * 0.8, 8, K.rp(AL.glow_col(K.ACID, glow)), {"glass": glow > 0.35})


## Vent slits: n dark strips across a slab side (face normal nrm in the gun frame, along x from x0 to x1, at height z).
static func vents(pt: Dictionary, T: Dictionary, F: Dictionary, x0: float, x1: float, y: float, z: float, hgt: float, n: int, side := 1.0) -> void:
	var nrm := (F.s as Vector3) * side
	for i in n:
		var x := lerpf(x0, x1, (float(i) + 0.5) / n)
		strip(pt, T, gp(F, x, y, z - hgt * 0.5), gp(F, x, y, z + hgt * 0.5), nrm, (x1 - x0) / n * 0.4, K.rp(K.BAND))


## Glowing plasma cell in a bronze cage: along the barrel from x0 to x1 at (y, z), radius r.
static func cell(pt: Dictionary, T: Dictionary, F: Dictionary, x0: float, x1: float, y: float, z: float, r: float, glow := 1.0) -> void:
	gcyl(pt, T, F, x0, x1, y, z, r, 8, K.rp(AL.glow_col(K.CRYSTAL, glow)), {"glass": glow > 0.35})
	for i in 4:
		var an := TAU * i / 4.0 + 0.4
		var o := Vector2(cos(an), sin(an)) * r * 1.15
		L.rod(pt, T, gp(F, x0 - 0.01, y + o.x, z + o.y), gp(F, x1 + 0.01, y + o.x, z + o.y), r * 0.16, K.rp(K.BRONZE), 4)
	gcyl(pt, T, F, x0 - 0.02, x0, y, z, r * 1.25, 8, K.rp(K.BRONZE_L))
	gcyl(pt, T, F, x1, x1 + 0.02, y, z, r * 1.25, 8, K.rp(K.BRONZE_L))


## Fanged serpent-head muzzle (bronze), front of the barrel at x, (y, z), size sz; returns the muzzle point.
static func fang_muzzle(pt: Dictionary, T: Dictionary, F: Dictionary, x: float, y: float, z: float, sz: float) -> Vector3:
	slab(pt, T, F, x, x + sz * 1.6, y, z, sz * 0.75, sz * 0.62, sz * 0.25, K.rp(K.BRONZE), 0.55)
	for e: float in [-1.0, 1.0]:
		H.spike(pt, T, gp(F, x + sz * 1.3, y + e * sz * 0.35, z - sz * 0.4), gp(F, x + sz * 1.55, y + e * sz * 0.3, z - sz * 1.25), sz * 0.16, K.rp(K.FANG))
		H.shard_n(pt, T, gp(F, x + sz * 0.5, y + e * sz * 0.8, z + sz * 0.2), (F.s as Vector3) * e, -(F.f as Vector3) + (F.u as Vector3) * 0.2, H.blade(sz * 0.5, sz * 1.1, 0.6, 9800 + int(e)), sz * 0.15, K.rp(K.BRONZE_L))
	return gp(F, x + sz * 1.65, y, z)


## Multi-lens sight (three glass lenses in a chamfered housing) on top of a gun, from x0 to x1 at height z.
static func sight(pt: Dictionary, T: Dictionary, F: Dictionary, x0: float, x1: float, z: float, sz: float, glow := 1.0) -> void:
	slab(pt, T, F, x0, x1, 0.0, z, sz, sz * 0.85, sz * 0.3, K.rp(K.ALLOY_K))
	strip(pt, T, gp(F, x0, 0.0, z + sz * 0.86), gp(F, x1, 0.0, z + sz * 0.86), F.u, sz * 0.5, K.rp(K.BRONZE))
	for l: Vector2 in [Vector2(-0.45, -0.25), Vector2(0.45, -0.25), Vector2(0.0, 0.4)]:
		gcyl(pt, T, F, x1, x1 + sz * 0.15, l.x * sz, z + l.y * sz, sz * 0.3, 6, K.rp(AL.glow_col(LENS, glow)), {"glass": glow > 0.35})


# ================================================================== the guns (WQ2 "some of them actually need advanced guns")
## Plasma carbine (Tactician): bullpup, ~1.15 m at k 1.25. Grip at g (hand), barrel along d, up. o: glow, sc (scale).
## Chamfered receiver with bronze trim and a rune line, caged plasma cell in the side window, vented shroud, 3-ring
## coil pack, fanged bronze muzzle, multi-lens sight, foregrip. Returns muzzle, dir, F, fore (foregrip point).
static func plasma_carbine(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, up: Vector3, k: float, o := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.045)
	var sc := float(o.get("sc", 0.85)) * k
	var gl := float(o.get("glow", 1.0))
	var F := gframe(g, d, up)
	var Fs := {"o": g, "f": (F.f as Vector3) * sc, "s": (F.s as Vector3) * sc, "u": (F.u as Vector3) * sc}   # scaled frame
	var kk: Array = K.rp(K.ALLOY_K)
	var al: Array = K.rp(K.ALLOY)
	slab(pt, Tw, Fs, -0.44, -0.12, 0.0, 0.03, 0.035, 0.07, 0.02, kk, 0.9)                         # stock
	H.shard_n(pt, Tw, gp(Fs, -0.45, 0.0, 0.02), -(F.f as Vector3), F.u, [Vector2(-0.03 * sc, -0.09 * sc), Vector2(0.03 * sc, -0.09 * sc), Vector2(0.035 * sc, 0.07 * sc), Vector2(-0.035 * sc, 0.07 * sc)], 0.02 * sc, K.rp(K.BRONZE))
	slab(pt, Tw, Fs, -0.14, 0.3, 0.0, 0.08, 0.052, 0.078, 0.025, al)                               # receiver
	slab(pt, Tw, Fs, -0.06, 0.24, 0.0, 0.165, 0.04, 0.014, 0.008, kk)                              # top deck
	for e: float in [-1.0, 1.0]:   # bronze trim along the receiver's upper edges, cell window, rune
		strip(pt, Tw, gp(Fs, -0.13, e * 0.053, 0.14), gp(Fs, 0.29, e * 0.053, 0.14), (F.s as Vector3) * e, 0.012 * sc, K.rp(K.BRONZE))
		rune(pt, Tw, gp(Fs, -0.1, e * 0.054, 0.035), gp(Fs, 0.12, e * 0.054, 0.035), (F.s as Vector3) * e, 0.012 * sc, gl, 9810 + int(e), 2)
		vents(pt, Tw, Fs, 0.33, 0.58, e * 0.041, 0.085, 0.05, 4, e)
	cell(pt, Tw, Fs, -0.09, 0.14, 0.0, -0.03, 0.03, gl)                                            # plasma cell under the receiver (bullpup)
	slab(pt, Tw, Fs, 0.3, 0.62, 0.0, 0.085, 0.042, 0.048, 0.016, kk, 0.86)                         # shroud
	gcyl(pt, Tw, Fs, 0.6, 0.88, 0.0, 0.085, 0.017, 8, K.rp(K.ALLOY_L))                             # barrel
	coils(pt, Tw, Fs, 0.64, 0.8, 0.0, 0.085, 0.032, 3, gl)
	var mz := fang_muzzle(pt, Tw, Fs, 0.86, 0.0, 0.085, 0.032)
	sight(pt, Tw, Fs, 0.0, 0.15, 0.2, 0.026, gl)
	L.rod(pt, Tw, gp(Fs, 0.02, 0.0, 0.04), gp(Fs, -0.03, 0.0, -0.1), 0.022 * sc, K.rp(K.LEATHER), 6)   # grip
	L.rod(pt, Tw, gp(Fs, 0.44, 0.0, 0.05), gp(Fs, 0.46, 0.0, -0.07), 0.02 * sc, kk, 6)                 # foregrip
	rivets(pt, Tw, [gp(Fs, -0.1, 0.055, 0.13), gp(Fs, 0.26, 0.055, 0.13), gp(Fs, -0.1, -0.055, 0.13), gp(Fs, 0.26, -0.055, 0.13)], F.u, 0.008 * sc)
	return {"muzzle": mz, "dir": F.f, "F": F, "fore": gp(Fs, 0.45, 0.0, -0.06)}


## Rail-plasma sniper rifle (Marksman): ~2.1 m at k 1.25. Two flat rails with glowing coil field between them, long
## multi-lens scope, cheek-rest stock, caged cell, bipod (bip 0 folded .. 1 deployed). Returns muzzle, dir, F, fore.
static func rail_rifle(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, up: Vector3, k: float, o := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.045)
	var sc := float(o.get("sc", 0.85)) * k
	var gl := float(o.get("glow", 1.0))
	var F := gframe(g, d, up)
	var Fs := {"o": g, "f": (F.f as Vector3) * sc, "s": (F.s as Vector3) * sc, "u": (F.u as Vector3) * sc}
	var kk: Array = K.rp(K.ALLOY_K)
	var al: Array = K.rp(K.ALLOY)
	slab(pt, Tw, Fs, -0.55, -0.12, 0.0, 0.02, 0.035, 0.085, 0.025, kk, 0.85)                        # skeleton stock
	slab(pt, Tw, Fs, -0.5, -0.2, 0.0, 0.12, 0.03, 0.02, 0.008, K.rp(K.BRONZE))                     # cheek rest
	slab(pt, Tw, Fs, -0.14, 0.42, 0.0, 0.08, 0.055, 0.075, 0.025, al)                              # receiver
	cell(pt, Tw, Fs, -0.05, 0.25, 0.0, -0.025, 0.032, gl)
	for e: float in [-1.0, 1.0]:
		strip(pt, Tw, gp(Fs, -0.12, e * 0.056, 0.14), gp(Fs, 0.4, e * 0.056, 0.14), (F.s as Vector3) * e, 0.012 * sc, K.rp(K.BRONZE))
		rune(pt, Tw, gp(Fs, 0.0, e * 0.057, 0.06), gp(Fs, 0.36, e * 0.057, 0.06), (F.s as Vector3) * e, 0.012 * sc, gl, 9830 + int(e), 3)
		# the twin rails: flat blades above and below the bore, bronze-edged
		slab(pt, Tw, Fs, 0.4, 1.55, 0.0, 0.08 + e * 0.04, 0.03, 0.012, 0.006, kk, 0.8)
		strip(pt, Tw, gp(Fs, 0.42, 0.0, 0.08 + e * 0.053), gp(Fs, 1.5, 0.0, 0.08 + e * 0.05), (F.u as Vector3) * e, 0.02 * sc, K.rp(K.BRONZE))
	for i in 6:   # coil field between the rails
		var x := 0.5 + 0.18 * i
		slab(pt, Tw, Fs, x, x + 0.03, 0.0, 0.08, 0.034, 0.052, 0.01, K.rp(K.BRONZE))
		if i < 5:
			gcyl(pt, Tw, Fs, x + 0.03, x + 0.18, 0.0, 0.08, 0.012, 6, K.rp(AL.glow_col(K.ACID, gl)), {"glass": gl > 0.35})
	var mz := fang_muzzle(pt, Tw, Fs, 1.55, 0.0, 0.08, 0.03)
	slab(pt, Tw, Fs, -0.06, 0.4, 0.0, 0.215, 0.03, 0.03, 0.01, kk)                                 # scope body
	sight(pt, Tw, Fs, 0.4, 0.5, 0.215, 0.036, gl)
	for x: float in [0.05, 0.3]:
		slab(pt, Tw, Fs, x, x + 0.04, 0.0, 0.17, 0.02, 0.03, 0.006, K.rp(K.BRONZE))                 # scope rings
	L.rod(pt, Tw, gp(Fs, 0.02, 0.0, 0.03), gp(Fs, -0.04, 0.0, -0.11), 0.022 * sc, K.rp(K.LEATHER), 6)
	var bip := float(o.get("bip", 0.0))
	for e: float in [-1.0, 1.0]:   # bipod legs: folded along the rails, or splayed down
		var b0 := gp(Fs, 1.0, e * 0.03, 0.02)
		var bd := ((F.f as Vector3) * (1.0 - bip) * 0.9 + (-(F.u as Vector3) * 0.9 + (F.s as Vector3) * e * 0.35 + (F.f as Vector3) * 0.15) * bip).normalized()
		L.rod(pt, Tw, b0, b0 + bd * 0.42 * sc, 0.012 * sc, kk, 5)
		H.spike(pt, Tw, b0 + bd * 0.42 * sc, b0 + bd * 0.5 * sc, 0.014 * sc, K.rp(K.BRONZE))
	rivets(pt, Tw, [gp(Fs, -0.1, 0.057, 0.13), gp(Fs, 0.38, 0.057, 0.13)], F.s, 0.008 * sc)
	return {"muzzle": mz, "dir": F.f, "F": F, "fore": gp(Fs, 0.45, 0.0, -0.02)}


## Rotary plasma cannon (Heavy): six barrels round the axis (spin rad), octagonal drum, motor block, clamp rings,
## twin coil packs, side cell, carry handle and a feed cable to point feed (world, optional). heat 0..1 glows the
## barrel tips. Grip g = rear handle (hand), fore handle returned. ~1.6 m at k 1.3.
static func rotary_cannon(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, up: Vector3, k: float, o := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.045)
	var sc := float(o.get("sc", 0.85)) * k
	var gl := float(o.get("glow", 1.0))
	var spin := float(o.get("spin", 0.0))
	var heat := float(o.get("heat", 0.0))
	var F := gframe(g, d, up)
	var Fs := {"o": g, "f": (F.f as Vector3) * sc, "s": (F.s as Vector3) * sc, "u": (F.u as Vector3) * sc}
	var kk: Array = K.rp(K.ALLOY_K)
	var al: Array = K.rp(K.ALLOY)
	slab(pt, Tw, Fs, -0.2, 0.12, 0.0, 0.12, 0.1, 0.11, 0.035, kk)                                    # motor block
	gcyl(pt, Tw, Fs, 0.1, 0.48, 0.0, 0.12, 0.15, 8, al)                                              # drum
	for e: float in [-1.0, 1.0]:
		vents(pt, Tw, Fs, -0.16, 0.08, e * 0.101, 0.12, 0.12, 4, e)
		rune(pt, Tw, gp(Fs, 0.14, e * 0.152, 0.16), gp(Fs, 0.44, e * 0.152, 0.16), (F.s as Vector3) * e, 0.014 * sc, gl, 9850 + int(e), 2)
	gcyl(pt, Tw, Fs, 0.12, 0.16, 0.0, 0.12, 0.165, 8, K.rp(K.BRONZE))
	gcyl(pt, Tw, Fs, 0.44, 0.48, 0.0, 0.12, 0.165, 8, K.rp(K.BRONZE))
	for i in 6:   # barrels
		var an := spin + TAU * i / 6.0
		var by := cos(an) * 0.085
		var bz := 0.12 + sin(an) * 0.085
		gcyl(pt, Tw, Fs, 0.48, 1.2, by, bz, 0.026, 6, K.rp(K.ALLOY_L))
		if heat > 0.05:
			gcyl(pt, Tw, Fs, 1.12, 1.21, by, bz, 0.029, 6, K.rp(AL.glow_col(K.ACID, heat)), {"glass": true})
	for x: float in [0.7, 1.1]:
		gcyl(pt, Tw, Fs, x, x + 0.05, 0.0, 0.12, 0.13, 8, K.rp(K.BRONZE))                            # clamp rings
	coils(pt, Tw, Fs, 0.52, 0.66, 0.0, 0.12, 0.06, 3, gl)
	cell(pt, Tw, Fs, -0.1, 0.3, -0.19, 0.08, 0.045, gl)                                             # side cell
	for e: float in [-1.0, 1.0]:   # carry handle (top) and front cowl blades
		L.rod(pt, Tw, gp(Fs, 0.05, 0.0, 0.26), gp(Fs, 0.05 + e * 0.0, 0.0, 0.32), 0.016 * sc, kk, 5)
		H.shard_n(pt, Tw, gp(Fs, 0.6, e * 0.15, 0.12), (F.s as Vector3) * e, F.f, H.blade(0.12 * sc, 0.4 * sc, 0.6, 9860 + int(e)), 0.02 * sc, K.rp(K.BRONZE_L))
	L.rod(pt, Tw, gp(Fs, 0.05, 0.0, 0.32), gp(Fs, 0.4, 0.0, 0.32), 0.016 * sc, kk, 5)
	L.rod(pt, Tw, gp(Fs, 0.4, 0.0, 0.32), gp(Fs, 0.4, 0.0, 0.27), 0.016 * sc, kk, 5)
	L.rod(pt, Tw, gp(Fs, 0.0, 0.0, 0.03), gp(Fs, -0.04, 0.0, -0.12), 0.026 * sc, K.rp(K.LEATHER), 6)   # rear grip
	L.rod(pt, Tw, gp(Fs, 0.55, 0.0, 0.0), gp(Fs, 0.58, 0.0, -0.13), 0.024 * sc, kk, 6)                 # fore handle
	if o.has("feed"):   # armoured feed cable to the back power spine: sagging segmented hose
		var fp: Vector3 = o.feed
		var a := gp(Fs, -0.2, 0.0, 0.08)
		var prev := a
		for i in 8:
			var t := float(i + 1) / 8.0
			var p := a.lerp(fp, t) + Vector3(0, 0, -0.25 * k * sin(PI * t))
			L.rod(pt, Tw, prev, p, 0.03 * k, K.rp(K.CABLE if i % 2 else K.ALLOY_K), 6)
			prev = p
	var mz := gp(Fs, 1.22, 0.0, 0.12)
	return {"muzzle": mz, "dir": F.f, "F": F, "fore": gp(Fs, 0.58, 0.0, -0.12)}


## Shoulder missile pod (Heavy): an angular armoured pod at c (world) firing along f, up. 2 x 3 tubes with bronze
## warheads (venom-glass tips), a hinged armour hatch over the mouths (open 0..1 swings up), team-enamel side panel,
## vents, bronze trim, rune line. Returns the tube mouth points (world). sc = size (k).
static func missile_pod(S: Array, Tw: Dictionary, c: Vector3, f: Vector3, up: Vector3, sc: float, o := {}) -> Array:
	var pt := M.part(S, 1, 0.04)
	var gl := float(o.get("glow", 1.0))
	var op := clampf(float(o.get("open", 0.0)), 0.0, 1.0)
	var F := gframe(c, f, up)
	var Fs := {"o": c, "f": (F.f as Vector3) * sc, "s": (F.s as Vector3) * sc, "u": (F.u as Vector3) * sc}
	slab(pt, Tw, Fs, -0.3, 0.26, 0.0, 0.0, 0.2, 0.15, 0.05, K.rp(K.ALLOY_K), 0.95)
	for e: float in [-1.0, 1.0]:   # team-enamel side panels with bronze frames, vents above
		H.shard_n(pt, Tw, gp(Fs, -0.04, e * 0.205, -0.02), (F.s as Vector3) * e, F.f, [Vector2(-0.08 * sc, -0.2 * sc), Vector2(0.08 * sc, -0.2 * sc), Vector2(0.08 * sc, 0.2 * sc), Vector2(-0.08 * sc, 0.22 * sc)], 0.02 * sc, K.rp(K.CLOTH), {"team": true})
		strip(pt, Tw, gp(Fs, -0.26, e * 0.206, 0.1), gp(Fs, 0.2, e * 0.206, 0.1), (F.s as Vector3) * e, 0.018 * sc, K.rp(K.BRONZE))
		vents(pt, Tw, Fs, -0.25, 0.15, e * 0.205, -0.11, 0.04, 5, e)
	rune(pt, Tw, gp(Fs, -0.26, 0.0, 0.152), gp(Fs, 0.2, 0.0, 0.152), F.u, 0.016 * sc, gl, 9870, 3)
	sight(pt, Tw, Fs, -0.18, -0.06, 0.19, 0.03, gl)
	var mouths: Array = []
	for i in 2:
		for j in 3:
			var y := (-0.12 + 0.12 * j)
			var z := (-0.06 + 0.11 * i)
			gcyl(pt, Tw, Fs, 0.2, 0.27, y, z, 0.045, 8, K.rp(K.BRONZE))
			gcyl(pt, Tw, Fs, 0.265, 0.275, y, z, 0.036, 8, K.rp(K.BAND))
			K.cone(pt, Tw, gp(Fs, 0.23, y, z), gp(Fs, 0.3 + 0.03 * op, y, z), 0.03 * sc, K.rp(K.BRONZE_L), 6)
			HL.gblob(pt, Tw, gp(Fs, 0.29 + 0.03 * op, y, z), Vector3(0.012, 0.012, 0.012) * sc, AL.glow_col(K.ACID, gl), gl > 0.35, 5)
			mouths.append(gp(Fs, 0.3, y, z))
	# the hatch: hinged at the top front edge, swings up and back to bare the warheads
	var hp := gp(Fs, 0.26, 0.0, 0.15)
	var hd := ((-(F.u as Vector3)) * (1.0 - op) + ((F.u as Vector3) * 0.4 - (F.f as Vector3)) * op).normalized()
	var hn := (F.f as Vector3) * (1.0 - op) + (F.u as Vector3) * op
	H.shard_n(pt, Tw, hp + hd * 0.15 * sc + (F.f as Vector3) * 0.02 * sc, hn, hd, [Vector2(-0.21 * sc, -0.15 * sc), Vector2(0.21 * sc, -0.15 * sc), Vector2(0.2 * sc, 0.12 * sc), Vector2(0.0, 0.17 * sc), Vector2(-0.2 * sc, 0.12 * sc)], 0.03 * sc, K.rp(K.ALLOY))
	sigil(pt, Tw, hp + hd * 0.15 * sc + hn.normalized() * 0.025 * sc, hn, hd, 0.07 * sc, K.rp(K.BRONZE_L))
	return mouths


## Plasma shotgun (for the Breacher, b9): short heavy body, three stacked emitters in a flared fang muzzle, pump
## foregrip, drum cell. Returns muzzle, dir, F, fore.
static func plasma_shotgun(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, up: Vector3, k: float, o := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.045)
	var sc := float(o.get("sc", 0.85)) * k
	var gl := float(o.get("glow", 1.0))
	var pump := float(o.get("pump", 0.0))
	var F := gframe(g, d, up)
	var Fs := {"o": g, "f": (F.f as Vector3) * sc, "s": (F.s as Vector3) * sc, "u": (F.u as Vector3) * sc}
	var kk: Array = K.rp(K.ALLOY_K)
	slab(pt, Tw, Fs, -0.36, -0.1, 0.0, 0.03, 0.04, 0.075, 0.02, kk, 0.9)
	slab(pt, Tw, Fs, -0.12, 0.3, 0.0, 0.08, 0.065, 0.09, 0.03, K.rp(K.ALLOY))
	gcyl(pt, Tw, Fs, -0.04, 0.18, 0.0, -0.04, 0.07, 8, K.rp(AL.glow_col(K.CRYSTAL, gl)), {"glass": gl > 0.35})   # drum cell
	gcyl(pt, Tw, Fs, -0.06, -0.04, 0.0, -0.04, 0.08, 8, K.rp(K.BRONZE_L))
	gcyl(pt, Tw, Fs, 0.18, 0.2, 0.0, -0.04, 0.08, 8, K.rp(K.BRONZE_L))
	for e: float in [-1.0, 1.0]:
		strip(pt, Tw, gp(Fs, -0.1, e * 0.066, 0.16), gp(Fs, 0.28, e * 0.066, 0.16), (F.s as Vector3) * e, 0.014 * sc, K.rp(K.BRONZE))
		rune(pt, Tw, gp(Fs, -0.08, e * 0.067, 0.07), gp(Fs, 0.24, e * 0.067, 0.07), (F.s as Vector3) * e, 0.013 * sc, gl, 9880 + int(e), 2)
	for i in 3:
		gcyl(pt, Tw, Fs, 0.3, 0.66, 0.0, 0.04 + 0.05 * i, 0.022, 6, K.rp(K.ALLOY_L))
	slab(pt, Tw, Fs, 0.36 - 0.08 * pump, 0.5 - 0.08 * pump, 0.0, 0.02, 0.05, 0.035, 0.012, kk)    # pump
	coils(pt, Tw, Fs, 0.54, 0.62, 0.0, 0.09, 0.08, 2, gl)
	slab(pt, Tw, Fs, 0.64, 0.76, 0.0, 0.09, 0.07, 0.1, 0.03, K.rp(K.BRONZE), 1.25)                 # flared muzzle
	for e: float in [-1.0, 1.0]:
		H.spike(pt, Tw, gp(Fs, 0.72, e * 0.05, -0.01), gp(Fs, 0.8, e * 0.045, -0.09), 0.012 * sc, K.rp(K.FANG))
	sight(pt, Tw, Fs, 0.0, 0.12, 0.2, 0.024, gl)
	L.rod(pt, Tw, gp(Fs, 0.0, 0.0, 0.03), gp(Fs, -0.04, 0.0, -0.11), 0.022 * sc, K.rp(K.LEATHER), 6)
	return {"muzzle": gp(Fs, 0.77, 0.0, 0.09), "dir": F.f, "F": F, "fore": gp(Fs, 0.43 - 0.08 * pump, 0.0, -0.01)}


## Suppressed needle pistol (for the Shade, b9): slim slide, long baffled suppressor, needle magazine of glass
## needles in the grip. Returns muzzle, dir, F.
static func needle_pistol(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, up: Vector3, k: float, o := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.045)
	var sc := float(o.get("sc", 0.85)) * k
	var gl := float(o.get("glow", 1.0))
	var F := gframe(g, d, up)
	var Fs := {"o": g, "f": (F.f as Vector3) * sc, "s": (F.s as Vector3) * sc, "u": (F.u as Vector3) * sc}
	slab(pt, Tw, Fs, -0.06, 0.2, 0.0, 0.07, 0.025, 0.035, 0.01, K.rp(K.ALLOY_K))
	strip(pt, Tw, gp(Fs, -0.05, 0.0, 0.106), gp(Fs, 0.19, 0.0, 0.106), F.u, 0.014 * sc, K.rp(K.BRONZE))
	gcyl(pt, Tw, Fs, 0.2, 0.5, 0.0, 0.07, 0.024, 8, K.rp(K.ALLOY))
	for i in 4:
		gcyl(pt, Tw, Fs, 0.24 + 0.07 * i, 0.25 + 0.07 * i, 0.0, 0.07, 0.027, 8, K.rp(K.BRONZE))
	rune(pt, Tw, gp(Fs, 0.22, 0.025, 0.08), gp(Fs, 0.48, 0.025, 0.08), F.s, 0.008 * sc, gl, 9890, 2)
	L.rod(pt, Tw, gp(Fs, 0.0, 0.0, 0.05), gp(Fs, -0.04, 0.0, -0.08), 0.02 * sc, K.rp(K.LEATHER), 6)
	for i in 3:   # glass needles visible in the grip window
		L.rod(pt, Tw, gp(Fs, -0.02 + 0.01 * i, 0.022, 0.02), gp(Fs, -0.035 + 0.01 * i, 0.022, -0.06), 0.004 * sc, K.rp(AL.glow_col(K.ACID, gl)), 4)
	return {"muzzle": gp(Fs, 0.5, 0.0, 0.07), "dir": F.f, "F": F}


## Grenade (Tactician): a venom-glass orb in a bronze claw cage with a fuse cap and pin ring, at p (world), radius rr.
static func grenade(pt: Dictionary, Tw: Dictionary, p: Vector3, rr: float, glow := 1.0) -> void:
	HL.gblob(pt, Tw, p, Vector3(rr, rr, rr * 1.1), AL.glow_col(K.ACID, glow), glow > 0.35, 7)
	for i in 4:
		var an := TAU * i / 4.0 + 0.3
		var o := Vector3(cos(an), sin(an), 0.0)
		L.rod(pt, Tw, p + Vector3(0, 0, rr * 1.15), p + o * rr * 1.02 + Vector3(0, 0, rr * 0.1), rr * 0.13, K.rp(K.BRONZE), 4)
		H.spike(pt, Tw, p + o * rr * 1.02 + Vector3(0, 0, rr * 0.1), p + o * rr * 0.75 + Vector3(0, 0, -rr * 1.05), rr * 0.14, K.rp(K.BRONZE))
	M.cyl(pt, Tw, p + Vector3(0, 0, rr * 1.22), UPZ, rr * 0.42, rr * 0.14, 6, K.rp(K.BRONZE_L))
	L.rod(pt, Tw, p + Vector3(rr * 0.4, 0, rr * 1.3), p + Vector3(rr * 0.75, 0, rr * 1.0), rr * 0.07, K.rp(K.BRONZE_L), 4)


## Grenade rig on the war-belt: n grenades hanging from bronze clips round the hip at angles from a0 (body frame).
static func grenade_rig(S: Array, r: Dictionary, sp: Dictionary, n := 3, a0 := PI * 1.28, glow := 1.0) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var pt := M.part(S, 1, 0.045)
	for i in n:
		var an := a0 + 0.24 * i
		var top := K.torso_pt(k, bu, 0.02, an, 1.24)
		var nrm := K.torso_pt(k, bu, 0.02, an, 1.6) - K.torso_pt(k, bu, 0.02, an, 1.0)
		H.shard_n(pt, Tb, top, nrm, UPZ, [Vector2(-0.025 * k, -0.04 * k), Vector2(0.025 * k, -0.04 * k), Vector2(0.025 * k, 0.04 * k), Vector2(-0.025 * k, 0.04 * k)], 0.02 * k, K.rp(K.BRONZE))
		var gw := M.wm(Tb, top + nrm.normalized() * 0.07 * k)
		grenade(pt, K.W(Tb), gw + Vector3(0, 0, -0.08 * k), 0.06 * k, glow)


# ================================================================== bone blades and the glaive (WQ3)
## Forearm bone blade (Tactician; elbow frame Te, forearm runs to -z, -x = back of the forearm): a long serrated
## war-bone blade on a bronze hinge at the wrist. ext 0 = folded back along the forearm, 1 = flicked out past the hand
## (it swings through the back of the arm, never up over the head). Returns the tip (world).
static func forearm_blade(S: Array, Te: Dictionary, k: float, ext: float, glow := 1.0, seed := 9910) -> Vector3:
	var pt := M.part(S, 1, 0.03)
	var fa := 0.4 * k
	var piv := Vector3(-0.095 * k, 0.0, -0.85 * fa)
	var th := PI * clampf(ext, 0.0, 1.0)
	var d := Vector3(-sin(th) * 0.35, 0.0, cos(th)).normalized()
	if ext >= 0.999:
		d = Vector3(0.05, 0.0, -1.0).normalized()
	var c := d.cross(Vector3(0, 1, 0)).normalized()
	if c.x > 0.0:
		c = -c
	# mount: bronze bracket plates on the back of the forearm and a hinge drum at the wrist
	AL.plate(pt, Te, Vector3(-0.1 * k, 0, -0.45 * fa), Vector3(-1, 0, 0), Vector3(0, 0, -1), H.blade(0.1 * k, 0.3 * k, 0.5, seed), 0.03 * k, K.rp(K.ALLOY_K), K.BRONZE)
	M.cyl(pt, Te, piv, Vector3(0, 1, 0), 0.035 * k, 0.045 * k, 8, K.rp(K.BRONZE_L))
	var ln := 0.72 * k
	var tip := AL.curved_blade(pt, Te, piv + d * 0.02 * k, d, c, ln, 0.11 * k, 0.1, 0.05, 0.02 * k, K.rp(BONE_W), glow * 0.8, 0.55)
	# serration: short bone teeth along the back edge
	for i in 4:
		var t := 0.25 + 0.15 * i
		var b := piv + d * ln * t - c * 0.035 * k
		H.spike(pt, Te, b, b - c * 0.06 * k + d * 0.03 * k, 0.012 * k, K.rp(K.BONE_D))
	return M.wm(Te, tip)


## Bone blade (Marksman side-arm, any hand): leather grip, bronze hood-guard, a curved war-bone blade with a venom
## channel. Grip g (world), blade along d, curve to side. Returns tip, base.
static func bone_blade(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, side: Vector3, k: float, ln := 0.6, glow := 1.0) -> Dictionary:
	var pt := M.part(S, 1, 0.04)
	d = d.normalized()
	side = (side - d * side.dot(d)).normalized()
	L.rod(pt, Tw, g - d * 0.12 * k, g + d * 0.06 * k, 0.025 * k, K.rp(K.LEATHER), 6)
	H.spike(pt, Tw, g - d * 0.12 * k, g - d * 0.2 * k, 0.03 * k, K.rp(K.BRONZE))
	AL.collar(pt, Tw, g + d * 0.07 * k, d, side, k, 0.6)
	var base := g + d * 0.09 * k
	var tip := AL.curved_blade(pt, Tw, base, d, side, ln * k, 0.13 * k, 0.16, 0.06, 0.022 * k, K.rp(BONE_W), glow, 0.6)
	return {"tip": tip, "base": base}


## Bone glaive (Heavy, Breacher): alloy haft with bronze bands from lo below the grip g to hi above, a broad war-bone
## blade head (venom channel) on a bronze hood-collar, a bone back-hook, a bronze butt spike, a rune line down the haft.
static func bone_glaive(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, side: Vector3, k: float, lo := 0.6, hi := 0.9, glow := 1.0) -> Dictionary:
	var pt := M.part(S, 1, 0.04)
	d = d.normalized()
	side = (side - d * side.dot(d)).normalized()
	var a := g - d * lo * k
	var b := g + d * hi * k
	AL.haft(pt, Tw, a, b, 0.038 * k)
	H.spike(pt, Tw, a, a - d * 0.24 * k, 0.045 * k, K.rp(K.BRONZE))
	AL.collar(pt, Tw, b, d, side, k, 1.0)
	var tip := AL.curved_blade(pt, Tw, b + d * 0.08 * k, d, side, 0.85 * k, 0.26 * k, 0.2, 0.08, 0.03 * k, K.rp(BONE_W), glow, 0.7)
	H.spike(pt, Tw, b + d * 0.05 * k, b - side * 0.26 * k + d * 0.12 * k, 0.03 * k, K.rp(K.BONE_D))   # back-hook
	rune(pt, Tw, g + d * 0.15 * k + side * 0.04 * k, b - d * 0.05 * k + side * 0.04 * k, side, 0.015 * k, glow, 9920, 3)
	return {"tip": tip, "base": b, "butt": a}


# ================================================================== FX (FX pass only)
## A plasma bolt in flight: glass core streak from p along dir, length ln, a hot head, two shock rings.
static func bolt(S: Array, Tw: Dictionary, p: Vector3, dir: Vector3, ln: float, w: float) -> void:
	if not K.FX:
		return
	var bp := M.part(S, 1, 0.1)
	var dn := dir.normalized()
	var p1 := p + dn * ln
	var up := UPZ if absf(dn.z) < 0.9 else Vector3(1, 0, 0)
	K.tube(bp, Tw, [p, p.lerp(p1, 0.6), p1], [Vector2(w * 0.3, w * 0.3), Vector2(w * 0.7, w * 0.7), Vector2(w, w)], up, func(_t, _a): return K.rp(K.CRYSTAL), 6, 1, {"glass": true})
	HL.gblob(bp, Tw, p1, Vector3(w * 1.8, w * 1.3, w * 1.3), K.ACID, true, 6)


## Muzzle flash: a forward cone of jagged glass shards at p along dir, size r.
static func flash(S: Array, Tw: Dictionary, p: Vector3, dir: Vector3, r: float, seed := 9950) -> void:
	if not K.FX:
		return
	var bp := M.part(S, 1, 0.1)
	var dn := dir.normalized()
	var e1 := dn.cross(UPZ if absf(dn.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	var e2 := e1.cross(dn).normalized()
	for i in 6:
		var an := TAU * i / 6.0 + H.rnd(seed + i)
		var dr := (dn * 1.4 + (e1 * cos(an) + e2 * sin(an)) * (0.5 + 0.4 * H.rnd(seed + 10 + i))).normalized()
		H.shard_n(bp, Tw, p + dr * r * 0.45, dr.cross(e2 if absf(dr.dot(e2)) < 0.9 else e1), dr, H.blade(r * 0.22, r * (0.6 + 0.5 * H.rnd(seed + 20 + i)), 0.8, seed + 30 + i), 0.015,
			K.rp(K.ACID if i % 2 else K.CRYSTAL), {"glass": true})
	HL.gblob(bp, Tw, p + dn * r * 0.2, Vector3(r * 0.35, r * 0.35, r * 0.35), K.CRYSTAL, true, 6)


## Missile in flight with a venom-glass exhaust plume (missile pod).
static func missile(S: Array, Tw: Dictionary, p: Vector3, dir: Vector3, k: float) -> void:
	if not K.FX:
		return
	var bp := M.part(S, 1, 0.08)
	var dn := dir.normalized()
	var up := UPZ if absf(dn.z) < 0.9 else Vector3(1, 0, 0)
	K.tube(bp, Tw, [p - dn * 0.22 * k, p, p + dn * 0.12 * k], [Vector2(0.04, 0.04) * k, Vector2(0.04, 0.04) * k, Vector2(0.004, 0.004) * k], up, func(t, _a): return K.rp(K.BRONZE_L if t > 0.7 else K.ALLOY_K), 6, 1)
	K.tube(bp, Tw, [p - dn * 0.22 * k, p - dn * 0.6 * k, p - dn * 1.1 * k], [Vector2(0.05, 0.05) * k, Vector2(0.09, 0.09) * k, Vector2(0.02, 0.02) * k], up, func(_t, _a): return K.rp(K.ACID), 6, 1, {"glass": true})


# ================================================================== GUNS MK2 (owner 03:32: "the guns could be wayyyy better designed")
## Added after the freeze (add-only). Real firearm anatomy at the 3 m warrior's scale: chunky faceted receiver with panel
## breaks, rivets, bronze trim, rune etching and a serpent sigil; finned vented shroud; exposed glowing plasma coils in a
## rail cage; muzzle brake with ports and a prong cluster; top multi-lens optic with a rangefinder pod; pistol grip with
## trigger guard; fore-grip; stock; a visible glowing power cell / magazine. Every *2 gun returns muzzle, dir, F (unit
## frame at the grip), fore (world point for the support hand) and s (metres scale).

## Scaled sub-frame of a scaled gun frame Fs at local (x, y, z), its axis along dl and up along ul (both gun-local).
static func subf(Fs: Dictionary, x: float, y: float, z: float, dl: Vector3, ul: Vector3) -> Dictionary:
	var sc := (Fs.f as Vector3).length()
	var f := ((Fs.f as Vector3) * dl.x + (Fs.s as Vector3) * dl.y + (Fs.u as Vector3) * dl.z).normalized()
	var u0 := (Fs.f as Vector3) * ul.x + (Fs.s as Vector3) * ul.y + (Fs.u as Vector3) * ul.z
	var u := (u0 - f * u0.dot(f)).normalized()
	return {"o": gp(Fs, x, y, z), "f": f * sc, "s": f.cross(u).normalized() * sc, "u": u * sc}


static func _scaled(F: Dictionary, sc: float) -> Dictionary:
	return {"o": F.o, "f": (F.f as Vector3) * sc, "s": (F.s as Vector3) * sc, "u": (F.u as Vector3) * sc}


## Chunky receiver block from x0 to x1 centred at height z (half width hw, half height hh): chamfered slab, panel breaks
## (dark seams every `pan` m), rivets at the seams, bronze trim on the upper and lower chamfers, a rune line and a raised
## coiled-serpent sigil on both sides at x = sx (skip with sx < x0). Fs is the scaled gun frame.
static func receiver2(pt: Dictionary, T: Dictionary, Fs: Dictionary, x0: float, x1: float, z: float, hw: float, hh: float, gl := 1.0, sx := -99.0,
		pan := 0.12, ramp = null, seed := 9960) -> void:
	var sc := (Fs.f as Vector3).length()
	var ch := minf(hw, hh) * 0.45
	slab(pt, T, Fs, x0, x1, 0.0, z, hw, hh, ch, K.rp(K.ALLOY) if ramp == null else ramp)
	var sv := (Fs.s as Vector3).normalized()
	var uv := (Fs.u as Vector3).normalized()
	for e: float in [-1.0, 1.0]:
		var nrm := sv * e
		var nseam := int((x1 - x0) / pan)
		for i in range(1, nseam):
			var x := x0 + pan * i
			strip(pt, T, gp(Fs, x, e * (hw + 0.002), z - hh + ch), gp(Fs, x, e * (hw + 0.002), z + hh - ch), nrm, 0.008 * sc, K.rp(K.BAND))
			rivets(pt, T, [gp(Fs, x + 0.015, e * (hw + 0.003), z + hh - ch - 0.012), gp(Fs, x + 0.015, e * (hw + 0.003), z - hh + ch + 0.012)], nrm, 0.007 * sc)
		for zz: float in [1.0, -1.0]:   # bronze trim on the chamfers
			strip(pt, T, gp(Fs, x0 + 0.01, e * (hw - ch * 0.5), z + zz * (hh - ch * 0.5)), gp(Fs, x1 - 0.01, e * (hw - ch * 0.5), z + zz * (hh - ch * 0.5)),
				(nrm + uv * zz).normalized(), ch * 0.7 * sc, K.rp(K.BRONZE))
		rune(pt, T, gp(Fs, x0 + 0.03, e * (hw + 0.004), z - hh * 0.45), gp(Fs, x1 - 0.03, e * (hw + 0.004), z - hh * 0.45), nrm, 0.012 * sc, gl, seed + int(e) * 5, 3)
		if sx >= x0:
			sigil(pt, T, gp(Fs, sx, e * (hw + 0.004), z + hh * 0.15), nrm, Fs.f, hh * 0.55 * sc, K.rp(K.BRONZE_L))


## Finned, vented barrel shroud from x0 to x1 at height z, core half size r: octagonal core, n heat-sink fins standing
## proud of it (dark alloy, bronze every third), vent slots along the top between the fins.
static func shroud2(pt: Dictionary, T: Dictionary, Fs: Dictionary, x0: float, x1: float, z: float, r: float, n: int) -> void:
	var sc := (Fs.f as Vector3).length()
	slab(pt, T, Fs, x0, x1, 0.0, z, r, r, r * 0.4, K.rp(K.ALLOY_K))
	for i in n:
		var x := lerpf(x0 + 0.02, x1 - 0.03, float(i) / maxf(1.0, n - 1.0))
		slab(pt, T, Fs, x, x + 0.014, 0.0, z, r * 1.38, r * 1.38, r * 0.55, K.rp(K.BRONZE if i % 3 == 0 else K.ALLOY))
		if i < n - 1:
			var xm := x + (x1 - x0 - 0.05) / maxf(1.0, n - 1.0) * 0.5
			strip(pt, T, gp(Fs, xm, -r * 0.6, z + r + 0.002), gp(Fs, xm, r * 0.6, z + r + 0.002), Fs.u, 0.012 * sc, K.rp(K.BAND))


## Exposed plasma coils in a rail cage from x0 to x1 at height z (cage half size r): inner barrel, glowing coil stack,
## four cage rails, bronze end rings.
static func coil_cage(pt: Dictionary, T: Dictionary, Fs: Dictionary, x0: float, x1: float, z: float, r: float, gl := 1.0) -> void:
	var sc := (Fs.f as Vector3).length()
	gcyl(pt, T, Fs, x0, x1, 0.0, z, r * 0.32, 8, K.rp(K.ALLOY_L))
	coils(pt, T, Fs, x0 + 0.015, x1 - 0.015, 0.0, z, r * 0.72, maxi(3, int((x1 - x0) / 0.035)), gl)
	for c: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		L.rod(pt, T, gp(Fs, x0, c.x * r * 0.9, z + c.y * r * 0.9), gp(Fs, x1, c.x * r * 0.9, z + c.y * r * 0.9), 0.012 * sc, K.rp(K.ALLOY_K), 5)
	for x: float in [x0, x1]:
		gcyl(pt, T, Fs, x - 0.012, x + 0.012, 0.0, z, r * 1.05, 8, K.rp(K.BRONZE))


## Muzzle brake at x (length ln) at height z, half size r: ported block (3 dark ports a side), a cluster of four forward
## prongs and two down-hooked fangs. Returns the muzzle point (world).
static func brake2(pt: Dictionary, T: Dictionary, Fs: Dictionary, x: float, z: float, r: float, ln := 0.12) -> Vector3:
	var sc := (Fs.f as Vector3).length()
	slab(pt, T, Fs, x, x + ln, 0.0, z, r, r, r * 0.4, K.rp(K.ALLOY_K), 0.92)
	for e: float in [-1.0, 1.0]:
		for i in 3:
			var xx := x + ln * (0.2 + 0.28 * i)
			strip(pt, T, gp(Fs, xx, e * (r + 0.002), z - r * 0.55), gp(Fs, xx, e * (r + 0.002), z + r * 0.55), (Fs.s as Vector3) * e, ln * 0.13 * sc, K.rp(K.BAND))
	for c: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		H.spike(pt, T, gp(Fs, x + ln * 0.8, c.x * r * 0.7, z + c.y * r * 0.7), gp(Fs, x + ln * 1.75, c.x * r * 0.55, z + c.y * r * 0.5), r * 0.22 * sc, K.rp(K.BRONZE_L))
	for e: float in [-1.0, 1.0]:
		H.spike(pt, T, gp(Fs, x + ln * 0.6, e * r * 0.5, z - r * 0.9), gp(Fs, x + ln * 1.1, e * r * 0.45, z - r * 2.0), r * 0.2 * sc, K.rp(K.FANG))
	gcyl(pt, T, Fs, x + ln, x + ln + 0.006, 0.0, z, r * 0.35, 8, K.rp(K.BAND))
	return gp(Fs, x + ln * 1.3, 0.0, z)


## Top multi-lens optic from x0 to x1, its axis at height z (half size sz): two mount posts down to zb, chamfered body
## with bronze bezel, a front cluster of three glowing lenses, a rear eyepiece, a side rangefinder pod with two lenses.
static func optic2(pt: Dictionary, T: Dictionary, Fs: Dictionary, x0: float, x1: float, z: float, zb: float, sz: float, gl := 1.0) -> void:
	for x: float in [x0 + (x1 - x0) * 0.25, x0 + (x1 - x0) * 0.7]:
		slab(pt, T, Fs, x - 0.018, x + 0.018, 0.0, (z + zb) * 0.5, sz * 0.45, (z - zb) * 0.5, 0.006, K.rp(K.ALLOY_K))
	slab(pt, T, Fs, x0, x1, 0.0, z, sz, sz * 0.9, sz * 0.35, K.rp(K.ALLOY_K))
	gcyl(pt, T, Fs, x1 - 0.004, x1 + 0.02, 0.0, z, sz * 1.02, 8, K.rp(K.BRONZE_L))
	var lc: Array = K.rp(AL.glow_col(LENS, gl))
	for l: Vector2 in [Vector2(-0.42, -0.28), Vector2(0.42, -0.28), Vector2(0.0, 0.42)]:
		gcyl(pt, T, Fs, x1 + 0.015, x1 + 0.03, l.x * sz, z + l.y * sz, sz * 0.32, 6, lc, {"glass": gl > 0.35})
	gcyl(pt, T, Fs, x0 - 0.03, x0, 0.0, z, sz * 0.55, 8, K.rp(K.BAND))
	var ry := sz * 1.35
	slab(pt, T, Fs, x0 + (x1 - x0) * 0.35, x1 - 0.01, ry, z - sz * 0.2, sz * 0.38, sz * 0.42, sz * 0.15, K.rp(K.ALLOY))
	for zz: float in [-0.12, 0.12]:
		gcyl(pt, T, Fs, x1 - 0.012, x1 + 0.002, ry, z - sz * 0.2 + zz * sz * 1.4, sz * 0.14, 6, lc, {"glass": gl > 0.35})
	strip(pt, T, gp(Fs, x0 + 0.01, 0.0, z + sz * 0.9 + 0.003), gp(Fs, x1 - 0.01, 0.0, z + sz * 0.9 + 0.003), Fs.u, sz * 0.5 * (Fs.f as Vector3).length(), K.rp(K.BRONZE))


## Pistol grip at x (raked back), trigger and guard; the hand point is the grip centre (gun origin). h = grip length.
static func grip2(pt: Dictionary, T: Dictionary, Fs: Dictionary, x: float, z: float, h := 0.17) -> void:
	var Fg := subf(Fs, x, 0.0, z, Vector3(-0.35, 0, -1), Vector3(1, 0, 0))
	slab(pt, T, Fg, -0.02, h, 0.0, 0.0, 0.032, 0.045, 0.014, K.rp(K.LEATHER))
	for i in 3:   # finger ridges
		var t := 0.03 + 0.04 * i
		strip(pt, T, gp(Fg, t, -0.034, 0.046), gp(Fg, t, 0.034, 0.046), Fg.u, 0.006 * (Fs.f as Vector3).length(), K.rp(K.BRONZE))
	slab(pt, T, Fg, h, h + 0.022, 0.0, 0.0, 0.036, 0.05, 0.012, K.rp(K.BRONZE_L))
	var sc := (Fs.f as Vector3).length()
	L.rod(pt, T, gp(Fs, x + 0.03, 0.0, z + 0.03), gp(Fs, x + 0.1, 0.0, z - 0.06), 0.008 * sc, K.rp(K.BRONZE), 4)
	L.rod(pt, T, gp(Fs, x + 0.1, 0.0, z - 0.06), gp(Fs, x - 0.01, 0.0, z - 0.075), 0.008 * sc, K.rp(K.BRONZE), 4)
	L.rod(pt, T, gp(Fs, x + 0.06, 0.0, z + 0.02), gp(Fs, x + 0.045, 0.0, z - 0.025), 0.007 * sc, K.rp(K.ALLOY_L), 4)


## Fore-grip hanging under the gun at x from height z, raked forward; the support hand goes at the returned point.
static func foregrip2(pt: Dictionary, T: Dictionary, Fs: Dictionary, x: float, z: float, h := 0.15) -> Vector3:
	var Fg := subf(Fs, x, 0.0, z, Vector3(0.25, 0, -1), Vector3(1, 0, 0))
	slab(pt, T, Fg, 0.0, h, 0.0, 0.0, 0.03, 0.036, 0.012, K.rp(K.ALLOY_K), 0.9)
	slab(pt, T, Fg, h, h + 0.02, 0.0, 0.0, 0.034, 0.04, 0.01, K.rp(K.BRONZE))
	slab(pt, T, Fs, x - 0.05, x + 0.05, 0.0, z + 0.01, 0.04, 0.012, 0.005, K.rp(K.BRONZE))
	return gp(Fg, h * 0.55, 0.0, 0.0)


## Glowing power cell: a glass cylinder from x0 to x1 at (y, z), radius r, in a bronze cage with end caps and a status
## rune strip (reads as the magazine). Use subf() to angle it.
static func cell2(pt: Dictionary, T: Dictionary, Fs: Dictionary, x0: float, x1: float, y: float, z: float, r: float, gl := 1.0) -> void:
	cell(pt, T, Fs, x0, x1, y, z, r, gl)
	for i in 3:
		var x := lerpf(x0, x1, (float(i) + 0.5) / 3.0)
		gcyl(pt, T, Fs, x - 0.006, x + 0.006, y, z, r * 1.08, 8, K.rp(K.ALLOY_K))


## Skeletal stock from x0 (butt) to x1 at height z (half height hh): top bar, raked lower bar, butt plate with a dark
## pad, cheek riser with bronze trim.
static func stock2(pt: Dictionary, T: Dictionary, Fs: Dictionary, x0: float, x1: float, z: float, hh: float, hw := 0.035) -> void:
	slab(pt, T, Fs, x0, x1, 0.0, z + hh * 0.7, hw, hh * 0.3, hh * 0.12, K.rp(K.ALLOY_K))
	var Fl := subf(Fs, x1, 0.0, z - hh * 0.4, Vector3(x0 - x1, 0, -hh * 0.6), Vector3(0, 0, 1))
	slab(pt, T, Fl, 0.0, Vector2(x0 - x1, hh * 0.6).length(), 0.0, 0.0, hw * 0.85, hh * 0.22, hh * 0.08, K.rp(K.ALLOY))
	slab(pt, T, Fs, x0 - 0.03, x0, 0.0, z, hw * 1.15, hh * 1.05, hh * 0.25, K.rp(K.BRONZE))
	slab(pt, T, Fs, x0 - 0.05, x0 - 0.03, 0.0, z, hw * 1.05, hh * 0.95, hh * 0.25, K.rp(K.BAND))
	slab(pt, T, Fs, x0 + 0.06, x1 - 0.06, 0.0, z + hh * 1.08, hw * 0.8, hh * 0.14, hh * 0.06, K.rp(K.BRONZE_L))


## PLASMA CARBINE MK2 (Tactician): bullpup, ~1.6 m long at k 1.23, held in both hands (grip at g, support hand on the
## fore-grip 0.34 m ahead). Power cell behind the grip shows through a caged side window and as a glowing magazine
## under the stock; chunky receiver with sigil; finned shroud; exposed coil cage; ported prong brake; 3-lens optic.
static func carbine2(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, up: Vector3, k: float, o := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.045)
	var sc := float(o.get("sc", 0.8)) * k
	var gl := float(o.get("glow", 1.0))
	var F := gframe(g, d, up)
	var Fs := _scaled(F, sc)
	stock2(pt, Tw, Fs, -0.5, -0.34, 0.1, 0.1, 0.045)
	# rear receiver: bullpup cell bay, a caged window over the glowing cell, magazine below
	receiver2(pt, Tw, Fs, -0.35, -0.1, 0.12, 0.068, 0.1, gl, -99.0, 0.12, K.rp(K.ALLOY_K), 9961)
	cell2(pt, Tw, Fs, -0.31, -0.13, 0.0, 0.1, 0.052, gl)
	for e: float in [-1.0, 1.0]:
		for i in 3:
			L.rod(pt, Tw, gp(Fs, -0.31 + 0.06 * i, e * 0.07, 0.04), gp(Fs, -0.28 + 0.06 * i, e * 0.07, 0.17), 0.007 * sc, K.rp(K.BRONZE), 4)
	var Fm := subf(Fs, -0.2, 0.0, 0.0, Vector3(-0.25, 0, -1), Vector3(1, 0, 0))
	slab(pt, Tw, Fm, 0.0, 0.17, 0.0, 0.0, 0.05, 0.035, 0.014, K.rp(K.ALLOY))
	cell2(pt, Tw, Fm, 0.02, 0.15, 0.0, 0.0, 0.026, gl)
	strip(pt, Tw, gp(Fm, 0.03, 0.05, 0.0), gp(Fm, 0.15, 0.05, 0.0), Fm.s, 0.02 * sc, K.rp(AL.glow_col(K.ACID, gl)), {"glass": gl > 0.35})
	# main receiver (sigil on both sides), top deck rail, charging handle, ejection vent
	receiver2(pt, Tw, Fs, -0.11, 0.4, 0.12, 0.075, 0.115, gl, 0.16, 0.11, null, 9963)
	slab(pt, Tw, Fs, -0.08, 0.38, 0.0, 0.245, 0.04, 0.012, 0.004, K.rp(K.ALLOY_K))
	for i in 9:
		strip(pt, Tw, gp(Fs, -0.06 + 0.05 * i, -0.04, 0.258), gp(Fs, -0.06 + 0.05 * i, 0.04, 0.258), F.u, 0.012 * sc, K.rp(K.BAND))
	slab(pt, Tw, Fs, 0.02, 0.08, 0.085, 0.17, 0.012, 0.018, 0.006, K.rp(K.BRONZE_L))
	strip(pt, Tw, gp(Fs, 0.22, 0.077, 0.07), gp(Fs, 0.34, 0.077, 0.07), F.s, 0.035 * sc, K.rp(AL.glow_col(K.ACID_D, gl)), {"glass": gl > 0.35})
	grip2(pt, Tw, Fs, 0.0, 0.03)
	var fore := foregrip2(pt, Tw, Fs, 0.34, 0.02)
	shroud2(pt, Tw, Fs, 0.4, 0.74, 0.13, 0.06, 7)
	coil_cage(pt, Tw, Fs, 0.74, 0.92, 0.13, 0.06, gl)
	var mz := brake2(pt, Tw, Fs, 0.92, 0.13, 0.062, 0.13)
	optic2(pt, Tw, Fs, -0.02, 0.24, 0.33, 0.26, 0.045, gl)
	return {"muzzle": mz, "dir": F.f, "F": F, "fore": fore, "s": sc}


## RAIL-PLASMA SNIPER RIFLE MK2 (Marksman): ~2.3 m at k 1.2. Skeletal stock with cheek riser, chunky receiver with
## sigil, angled glowing cell magazine, fore-grip, twin heavy rail blades with a glowing coil field and fin ribs
## between them, long 3-lens optic with rangefinder, ported prong brake, bipod (bip 0 folded .. 1 down).
static func rail_rifle2(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, up: Vector3, k: float, o := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.045)
	var sc := float(o.get("sc", 0.8)) * k
	var gl := float(o.get("glow", 1.0))
	var F := gframe(g, d, up)
	var Fs := _scaled(F, sc)
	stock2(pt, Tw, Fs, -0.78, -0.12, 0.08, 0.11, 0.04)
	receiver2(pt, Tw, Fs, -0.14, 0.55, 0.12, 0.072, 0.11, gl, 0.2, 0.12, null, 9970)
	grip2(pt, Tw, Fs, 0.0, 0.03)
	var Fm := subf(Fs, 0.14, 0.0, 0.02, Vector3(0.3, 0, -1), Vector3(1, 0, 0))
	slab(pt, Tw, Fm, 0.0, 0.2, 0.0, 0.0, 0.05, 0.038, 0.014, K.rp(K.ALLOY))
	cell2(pt, Tw, Fm, 0.02, 0.18, 0.0, 0.0, 0.03, gl)
	var fore := foregrip2(pt, Tw, Fs, 0.4, 0.02)
	for e: float in [-1.0, 1.0]:   # twin rail blades, bronze-edged
		slab(pt, Tw, Fs, 0.55, 1.62, 0.0, 0.12 + e * 0.075, 0.045, 0.024, 0.01, K.rp(K.ALLOY_K), 0.85)
		strip(pt, Tw, gp(Fs, 0.57, 0.0, 0.12 + e * 0.1), gp(Fs, 1.58, 0.0, 0.12 + e * 0.096), (F.u as Vector3) * e, 0.05 * sc, K.rp(K.BRONZE))
		rune(pt, Tw, gp(Fs, 0.6, e * 0.047, 0.12 + e * 0.075), gp(Fs, 1.5, e * 0.047, 0.12 + e * 0.075), (F.s as Vector3) * e, 0.01 * sc, gl, 9975 + int(e), 5)
	gcyl(pt, Tw, Fs, 0.55, 1.62, 0.0, 0.12, 0.014, 6, K.rp(K.ALLOY_L))
	for i in 8:   # coil field + fin ribs between the rails
		var x := 0.6 + 0.125 * i
		slab(pt, Tw, Fs, x, x + 0.016, 0.0, 0.12, 0.06, 0.06, 0.02, K.rp(K.BRONZE if i % 2 == 0 else K.ALLOY))
		if i < 7:
			coils(pt, Tw, Fs, x + 0.03, x + 0.11, 0.0, 0.12, 0.03, 3, gl)
	var mz := brake2(pt, Tw, Fs, 1.62, 0.12, 0.06, 0.15)
	slab(pt, Tw, Fs, -0.1, 0.5, 0.0, 0.33, 0.042, 0.042, 0.016, K.rp(K.ALLOY_K))   # long scope tube
	optic2(pt, Tw, Fs, 0.5, 0.62, 0.33, 0.24, 0.058, gl)
	gcyl(pt, Tw, Fs, -0.16, -0.1, 0.0, 0.33, 0.03, 8, K.rp(K.BAND))
	var bip := float(o.get("bip", 0.0))
	var feet: Array = []
	for e: float in [-1.0, 1.0]:
		var b0 := gp(Fs, 1.05, e * 0.05, 0.03)
		var bd := ((F.f as Vector3) * (1.0 - bip) * 0.95 + (-(F.u as Vector3) * 0.9 + (F.s as Vector3) * e * 0.35 + (F.f as Vector3) * 0.12) * bip).normalized()
		slab(pt, Tw, subf(Fs, 1.05, e * 0.05, 0.03, (F.f as Vector3) * 0.0 + Vector3(bd.dot(F.f), bd.dot(F.s), bd.dot(F.u)), Vector3(0, 0, 1) if bip < 0.5 else Vector3(1, 0, 0)), 0.0, 0.45, 0.0, 0.0, 0.016, 0.012, 0.005, K.rp(K.ALLOY_K))
		H.spike(pt, Tw, b0 + bd * 0.45 * sc, b0 + bd * 0.55 * sc, 0.016 * sc, K.rp(K.BRONZE))
		feet.append(b0 + bd * 0.55 * sc)
	return {"muzzle": mz, "dir": F.f, "F": F, "fore": fore, "s": sc, "feet": feet}


## ROTARY PLASMA CANNON MK2 (Heavy): ~1.8 m at k 1.28, rear grip at g, support hand on the top-side fore handle.
## Finned motor housing with sigil, octagonal drum, six barrels round the axis (spin), three clamp rings, coil pack,
## prong shroud ring, big caged side cell, optic, feed hose to o.feed. heat 0..1 glows the barrel tips.
static func rotary_cannon2(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, up: Vector3, k: float, o := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.045)
	var sc := float(o.get("sc", 0.8)) * k
	var gl := float(o.get("glow", 1.0))
	var spin := float(o.get("spin", 0.0))
	var heat := float(o.get("heat", 0.0))
	var F := gframe(g, d, up)
	var Fs := _scaled(F, sc)
	receiver2(pt, Tw, Fs, -0.42, 0.18, 0.14, 0.13, 0.15, gl, -0.12, 0.14, K.rp(K.ALLOY_K), 9980)
	for i in 5:   # heat-sink fins on the motor housing top
		var x := -0.36 + 0.1 * i
		slab(pt, Tw, Fs, x, x + 0.018, 0.0, 0.3, 0.11, 0.025, 0.01, K.rp(K.BRONZE if i % 2 == 0 else K.ALLOY))
	grip2(pt, Tw, Fs, 0.0, 0.0, 0.18)
	gcyl(pt, Tw, Fs, 0.18, 0.5, 0.0, 0.14, 0.17, 8, K.rp(K.ALLOY))
	for x: float in [0.18, 0.47]:
		gcyl(pt, Tw, Fs, x, x + 0.035, 0.0, 0.14, 0.185, 8, K.rp(K.BRONZE))
	for e: float in [-1.0, 1.0]:
		sigil(pt, Tw, gp(Fs, 0.33, e * 0.17, 0.14), (F.s as Vector3) * e, F.f, 0.07 * sc, K.rp(K.BRONZE_L))
	coils(pt, Tw, Fs, 0.52, 0.66, 0.0, 0.14, 0.075, 4, gl)
	for i in 6:
		var an := spin + TAU * i / 6.0
		var by := cos(an) * 0.095
		var bz := 0.14 + sin(an) * 0.095
		gcyl(pt, Tw, Fs, 0.5, 1.45, by, bz, 0.03, 6, K.rp(K.ALLOY_L))
		gcyl(pt, Tw, Fs, 1.44, 1.47, by, bz, 0.018, 6, K.rp(K.BAND))
		if heat > 0.05:
			gcyl(pt, Tw, Fs, 1.3, 1.45, by, bz, 0.033, 6, K.rp(AL.glow_col(K.ACID, heat)), {"glass": true})
	gcyl(pt, Tw, Fs, 0.5, 1.45, 0.0, 0.14, 0.03, 6, K.rp(K.ALLOY_K))
	for x: float in [0.8, 1.1, 1.36]:
		gcyl(pt, Tw, Fs, x, x + 0.05, 0.0, 0.14, 0.15, 8, K.rp(K.BRONZE if x > 1.3 else K.ALLOY_K))
	for c: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:   # prong cluster on the front ring
		H.spike(pt, Tw, gp(Fs, 1.38, c.x * 0.1, 0.14 + c.y * 0.1), gp(Fs, 1.56, c.x * 0.09, 0.14 + c.y * 0.08), 0.022 * sc, K.rp(K.BRONZE_L))
	cell2(pt, Tw, Fs, -0.3, 0.3, -0.2, 0.08, 0.07, gl)
	optic2(pt, Tw, Fs, 0.0, 0.16, 0.42, 0.32, 0.04, gl)
	var fore := foregrip2(pt, Tw, Fs, 0.62, -0.02, 0.15)
	if o.has("feed"):
		var fp: Vector3 = o.feed
		var a := gp(Fs, -0.42, 0.0, 0.1)
		var prev := a
		for i in 10:
			var t := float(i + 1) / 10.0
			var p := a.lerp(fp, t) + Vector3(0, 0, -0.28 * k * sin(PI * t))
			L.rod(pt, Tw, prev, p, 0.035 * k, K.rp(K.CABLE if i % 2 else K.ALLOY_K), 6)
			prev = p
	return {"muzzle": gp(Fs, 1.5, 0.0, 0.14), "dir": F.f, "F": F, "fore": fore, "s": sc}


## SHOULDER MISSILE POD MK2 (Heavy): armoured launcher at c firing along f. A 2 x 3 tube block in a chamfered housing
## with panel breaks, rivets and bronze trim; team-enamel side panels; heat fins; a 3-lens seeker cluster; a hinged
## armour hatch (open 0..1) carrying the serpent sigil; bronze warheads with venom-glass tips in the tube mouths; a
## mount bracket. Returns the tube mouth points (world).
static func missile_pod2(S: Array, Tw: Dictionary, c: Vector3, f: Vector3, up: Vector3, sc: float, o := {}) -> Array:
	var pt := M.part(S, 1, 0.04)
	var gl := float(o.get("glow", 1.0))
	var op := clampf(float(o.get("open", 0.0)), 0.0, 1.0)
	var F := gframe(c, f, up)
	var Fs := _scaled(F, sc)
	receiver2(pt, Tw, Fs, -0.34, 0.28, 0.0, 0.22, 0.17, gl, -99.0, 0.15, K.rp(K.ALLOY_K), 9990)
	for e: float in [-1.0, 1.0]:
		H.shard_n(pt, Tw, gp(Fs, -0.04, e * 0.226, 0.02), (F.s as Vector3) * e, F.f, [Vector2(-0.07 * sc, -0.2 * sc), Vector2(0.07 * sc, -0.2 * sc), Vector2(0.07 * sc, 0.2 * sc), Vector2(-0.07 * sc, 0.24 * sc)], 0.02 * sc, K.rp(K.CLOTH), {"team": true})
	for i in 4:
		var x := -0.28 + 0.12 * i
		slab(pt, Tw, Fs, x, x + 0.018, 0.0, 0.19, 0.19, 0.03, 0.01, K.rp(K.BRONZE if i % 2 == 0 else K.ALLOY))
	optic2(pt, Tw, Fs, -0.3, -0.16, 0.26, 0.19, 0.04, gl)
	slab(pt, Tw, Fs, -0.2, 0.1, 0.0, -0.22, 0.08, 0.05, 0.02, K.rp(K.BRONZE))   # mount bracket
	var mouths: Array = []
	for i in 2:
		for j in 3:
			var y := -0.13 + 0.13 * j
			var z := -0.065 + 0.13 * i
			gcyl(pt, Tw, Fs, 0.26, 0.32, y, z, 0.05, 8, K.rp(K.BRONZE))
			gcyl(pt, Tw, Fs, 0.315, 0.325, y, z, 0.041, 8, K.rp(K.BAND))
			K.cone(pt, Tw, gp(Fs, 0.27, y, z), gp(Fs, 0.35 + 0.04 * op, y, z), 0.034 * sc, K.rp(K.BRONZE_L), 6)
			HL.gblob(pt, Tw, gp(Fs, 0.345 + 0.04 * op, y, z), Vector3(0.014, 0.014, 0.014) * sc, AL.glow_col(K.ACID, gl), gl > 0.35, 5)
			mouths.append(gp(Fs, 0.36, y, z))
	var hp := gp(Fs, 0.31, 0.0, 0.17)
	var hd := ((-(F.u as Vector3)) * (1.0 - op) + ((F.u as Vector3) * 0.45 - (F.f as Vector3)) * op).normalized()
	var hn := ((F.f as Vector3) * (1.0 - op) + (F.u as Vector3) * op).normalized()
	H.shard_n(pt, Tw, hp + hd * 0.17 * sc + hn * 0.02 * sc, hn, hd, [Vector2(-0.23 * sc, -0.17 * sc), Vector2(0.23 * sc, -0.17 * sc), Vector2(0.22 * sc, 0.13 * sc), Vector2(0.0, 0.19 * sc), Vector2(-0.22 * sc, 0.13 * sc)], 0.035 * sc, K.rp(K.ALLOY))
	sigil(pt, Tw, hp + hd * 0.17 * sc + hn * 0.045 * sc, hn, hd, 0.08 * sc, K.rp(K.BRONZE_L))
	rivets(pt, Tw, [hp + hd * 0.03 * sc + (F.s as Vector3) * 0.18 * sc + hn * 0.04 * sc, hp + hd * 0.03 * sc - (F.s as Vector3) * 0.18 * sc + hn * 0.04 * sc], hn, 0.012 * sc)
	return mouths


## PLASMA SHOTGUN MK2 (for b9's Breacher): bullpup drum, chunky receiver with sigil, three stacked emitters in a wide
## finned shroud, pump fore-grip (pump 0..1 slides it back), flared fang-prong brake, optic. ~1.4 m at k 1.23.
static func plasma_shotgun2(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, up: Vector3, k: float, o := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.045)
	var sc := float(o.get("sc", 0.8)) * k
	var gl := float(o.get("glow", 1.0))
	var pump := float(o.get("pump", 0.0))
	var F := gframe(g, d, up)
	var Fs := _scaled(F, sc)
	stock2(pt, Tw, Fs, -0.55, -0.36, 0.1, 0.1, 0.05)
	receiver2(pt, Tw, Fs, -0.37, 0.36, 0.12, 0.085, 0.12, gl, 0.12, 0.12, null, 9994)
	gcyl(pt, Tw, Fs, -0.32, -0.08, 0.0, -0.02, 0.085, 8, K.rp(AL.glow_col(K.CRYSTAL, gl)), {"glass": gl > 0.35})   # drum cell
	for x: float in [-0.33, -0.2, -0.08]:
		gcyl(pt, Tw, Fs, x - 0.012, x + 0.012, 0.0, -0.02, 0.092, 8, K.rp(K.BRONZE))
	grip2(pt, Tw, Fs, 0.0, 0.03)
	slab(pt, Tw, Fs, 0.36, 0.72, 0.0, 0.13, 0.07, 0.085, 0.03, K.rp(K.ALLOY_K))
	for i in 3:
		gcyl(pt, Tw, Fs, 0.36, 0.84, 0.0, 0.07 + 0.06 * i, 0.024, 6, K.rp(K.ALLOY_L))
	for i in 5:
		var x := 0.4 + 0.07 * i
		slab(pt, Tw, Fs, x, x + 0.014, 0.0, 0.13, 0.092, 0.11, 0.035, K.rp(K.BRONZE if i % 2 == 0 else K.ALLOY))
	var px := 0.3 - 0.08 * pump
	slab(pt, Tw, Fs, px, px + 0.16, 0.0, -0.0, 0.06, 0.04, 0.015, K.rp(K.ALLOY))
	var fore := gp(Fs, px + 0.08, 0.0, -0.03)
	coil_cage(pt, Tw, Fs, 0.72, 0.84, 0.13, 0.09, gl)
	var mz := brake2(pt, Tw, Fs, 0.84, 0.13, 0.1, 0.12)
	optic2(pt, Tw, Fs, -0.04, 0.16, 0.33, 0.24, 0.04, gl)
	return {"muzzle": mz, "dir": F.f, "F": F, "fore": fore, "s": sc}


## SUPPRESSED NEEDLE PISTOL MK2 (for b9's Shade): faceted slide receiver with sigil and panel breaks, glass needle
## magazine in the grip, long finned suppressor with baffle rings, small 3-lens optic. ~0.75 m at k 1.2.
static func needle_pistol2(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, up: Vector3, k: float, o := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.045)
	var sc := float(o.get("sc", 0.8)) * k
	var gl := float(o.get("glow", 1.0))
	var F := gframe(g, d, up)
	var Fs := _scaled(F, sc)
	receiver2(pt, Tw, Fs, -0.08, 0.24, 0.08, 0.035, 0.05, gl, 0.08, 0.08, K.rp(K.ALLOY_K), 9997)
	grip2(pt, Tw, Fs, 0.0, 0.03, 0.15)
	for i in 3:
		L.rod(pt, Tw, gp(Fs, -0.035 + 0.012 * i, 0.034, 0.01), gp(Fs, -0.075 + 0.012 * i, 0.034, -0.11), 0.005 * sc, K.rp(AL.glow_col(K.ACID, gl)), 4)
	gcyl(pt, Tw, Fs, 0.24, 0.6, 0.0, 0.085, 0.032, 8, K.rp(K.ALLOY))
	for i in 6:
		var x := 0.27 + 0.055 * i
		gcyl(pt, Tw, Fs, x, x + 0.012, 0.0, 0.085, 0.042, 8, K.rp(K.BRONZE if i % 2 == 0 else K.ALLOY_K))
	rune(pt, Tw, gp(Fs, 0.27, 0.034, 0.1), gp(Fs, 0.58, 0.034, 0.1), F.s, 0.008 * sc, gl, 9998, 3)
	optic2(pt, Tw, Fs, 0.0, 0.1, 0.18, 0.13, 0.022, gl)
	return {"muzzle": gp(Fs, 0.61, 0.0, 0.085), "dir": F.f, "F": F, "s": sc}


# ================================================================== b9 additions (M8, add-only): Shade + Breacher kit, MK3 guns
## Owner 03:32 "the guns could be wayyyy better designed": b7's MK2 shotgun / needle pistol were never rendered; b9 checked
## them and built MK3 versions to the full bar (faceted sigil receiver, seams + rivets + bronze trim + runes, finned vented
## shroud, glowing coil cage, ported prong brake, multi-lens optic, grips / stock, a visible glowing cell, aggressive
## silhouette). Signatures above are untouched.

## SUPPRESSED NEEDLE PISTOL MK3 "whisper-fang" (Shade): ~0.85 m at k 1.18. Faceted slide receiver (seams, rivets, bronze
## chamfer trim, rune, sigil both sides) with rear slide serrations and a back-swept bronze tang spur; raked grip with a
## glass needle window; extended glowing needle-cell magazine under the grip; laser / sensor pod (2 lenses) under the slide;
## glowing coil cage; long octagonal suppressor with heat fins, side vent ports and a rune; ported prong cap; an underbarrel
## war-bone fang bayonet; mini 3-lens optic with rangefinder pod. Returns muzzle, dir, F, s, fang (bayonet tip).
static func needle_pistol3(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, up: Vector3, k: float, o := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.045)
	var sc := float(o.get("sc", 0.8)) * k
	var gl := float(o.get("glow", 1.0))
	var F := gframe(g, d, up)
	var Fs := _scaled(F, sc)
	var sv: Vector3 = F.s
	var uv: Vector3 = F.u
	receiver2(pt, Tw, Fs, -0.12, 0.25, 0.085, 0.043, 0.058, gl, 0.075, 0.085, K.rp(K.ALLOY_K), 9401)
	for i in 4:   # slide serrations (rear top)
		var x := -0.105 + 0.02 * i
		strip(pt, Tw, gp(Fs, x, -0.03, 0.145), gp(Fs, x, 0.03, 0.145), uv, 0.008 * sc, K.rp(K.BAND))
	H.spike(pt, Tw, gp(Fs, -0.115, 0.0, 0.1), gp(Fs, -0.2, 0.0, 0.065), 0.022 * sc, K.rp(K.BRONZE_L))   # tang spur (back-down)
	grip2(pt, Tw, Fs, 0.0, 0.03, 0.15)
	var Fg := subf(Fs, 0.0, 0.0, 0.03, Vector3(-0.35, 0, -1), Vector3(1, 0, 0))
	for e: float in [-1.0, 1.0]:   # glass needle window in the grip
		strip(pt, Tw, gp(Fg, 0.03, e * 0.034, 0.0), gp(Fg, 0.13, e * 0.034, 0.0), (Fg.s as Vector3) * e, 0.02 * sc, K.rp(AL.glow_col(K.ACID, gl)), {"glass": gl > 0.35})
	cell2(pt, Tw, Fg, 0.178, 0.27, 0.0, 0.0, 0.027, gl)   # extended needle cell
	slab(pt, Tw, Fg, 0.27, 0.292, 0.0, 0.0, 0.036, 0.046, 0.01, K.rp(K.BRONZE_L))
	slab(pt, Tw, Fs, 0.12, 0.215, 0.0, 0.005, 0.026, 0.021, 0.008, K.rp(K.ALLOY))   # laser / sensor pod
	for e: float in [-1.0, 1.0]:
		gcyl(pt, Tw, Fs, 0.214, 0.226, e * 0.011, 0.005, 0.009, 6, K.rp(AL.glow_col(LENS, gl)), {"glass": gl > 0.35})
	glow_cage(pt, Tw, Fs, 0.25, 0.34, 0.085, 0.046, gl)
	shroud2(pt, Tw, Fs, 0.34, 0.67, 0.085, 0.04, 6)   # suppressor: octagonal core + heat fins + top vents
	for e: float in [-1.0, 1.0]:
		vents(pt, Tw, Fs, 0.37, 0.64, e * 0.041, 0.098, 0.026, 5, e)
		rune(pt, Tw, gp(Fs, 0.37, e * 0.042, 0.062), gp(Fs, 0.64, e * 0.042, 0.062), sv * e, 0.008 * sc, gl, 9405 + int(e), 3)
	var mz := brake2(pt, Tw, Fs, 0.67, 0.085, 0.046, 0.09)
	slab(pt, Tw, Fs, 0.27, 0.37, 0.0, 0.022, 0.024, 0.03, 0.008, K.rp(K.BRONZE))   # bayonet lug
	var fang := AL.curved_blade(pt, Tw, gp(Fs, 0.33, 0.0, 0.0), F.f, -uv, 0.42 * sc, 0.075 * sc, 0.12, 0.06, 0.014 * sc, K.rp(BONE_W), gl * 0.8, 0.6)
	optic2(pt, Tw, Fs, -0.03, 0.11, 0.205, 0.143, 0.028, gl)
	return {"muzzle": mz, "dir": F.f, "F": F, "s": sc, "fang": fang}


## Support-hand point on the MK3 shotgun's pump (same frame and options as plasma_shotgun3): use it to solve the left arm.
static func shotgun3_fore(F: Dictionary, k: float, o := {}) -> Vector3:
	var sc := float(o.get("sc", 0.8)) * k
	var px := 0.4 - 0.1 * float(o.get("pump", 0.0))
	return gp(_scaled(F, sc), px + 0.09, 0.0, -0.06)


## PLASMA SHOTGUN MK3 "gate-breaker" (Breacher): ~1.65 m at sc 0.76, k 1.22. Skeletal stock; long chunky receiver (seams,
## rivets, bronze trim, rune, sigil both sides) with a top rail; side-saddle of 4 glowing plasma shells (gun left);
## side-mounted disc DRUM (6 glowing shell ends a face, bronze hub, rim rivets) ahead of the pistol grip; ribbed pump
## fore-end on a feed tube (pump 0..1 racks it back); heavy finned vented shroud; glowing coil cage; wide ported prong
## breaching brake with fangs; 3-lens optic. Returns muzzle, dir, F, fore (= shotgun3_fore), s.
static func plasma_shotgun3(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, up: Vector3, k: float, o := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.045)
	var sc := float(o.get("sc", 0.8)) * k
	var gl := float(o.get("glow", 1.0))
	var pump := float(o.get("pump", 0.0))
	var F := gframe(g, d, up)
	var Fs := _scaled(F, sc)
	var sv: Vector3 = F.s
	var uv: Vector3 = F.u
	stock2(pt, Tw, Fs, -0.6, -0.38, 0.1, 0.11, 0.05)
	receiver2(pt, Tw, Fs, -0.4, 0.36, 0.12, 0.092, 0.125, gl, -0.22, 0.11, null, 9411)
	slab(pt, Tw, Fs, -0.3, 0.34, 0.0, 0.257, 0.042, 0.012, 0.004, K.rp(K.ALLOY_K))   # top rail
	for i in 12:
		strip(pt, Tw, gp(Fs, -0.28 + 0.052 * i, -0.042, 0.27), gp(Fs, -0.28 + 0.052 * i, 0.042, 0.27), uv, 0.012 * sc, K.rp(K.BAND))
	strip(pt, Tw, gp(Fs, 0.1, 0.094, 0.19), gp(Fs, 0.28, 0.094, 0.19), sv, 0.04 * sc, K.rp(AL.glow_col(K.ACID_D, gl)), {"glass": gl > 0.35})   # ejection vent
	# side-saddle: 4 glowing plasma shells upright in a bronze holder (gun left, -s)
	H.shard_n(pt, Tw, gp(Fs, 0.17, -0.1, 0.15), -sv, F.f, [Vector2(-0.07 * sc, -0.15 * sc), Vector2(0.07 * sc, -0.15 * sc), Vector2(0.07 * sc, 0.15 * sc), Vector2(-0.07 * sc, 0.15 * sc)], 0.012 * sc, K.rp(K.BRONZE))
	for i in 4:
		var x := 0.06 + 0.075 * i
		M.cyl(pt, Tw, gp(Fs, x, -0.128, 0.165), uv, 0.021 * sc, 0.05 * sc, 6, K.rp(AL.glow_col(K.CRYSTAL, gl)), {"glass": gl > 0.35})
		M.cyl(pt, Tw, gp(Fs, x, -0.128, 0.107), uv, 0.025 * sc, 0.012 * sc, 6, K.rp(K.BRONZE_L))
	# side disc drum ahead of the grip (axis across the gun)
	var Fd := subf(Fs, 0.24, 0.0, -0.075, Vector3(0, 1, 0), Vector3(0, 0, 1))
	slab(pt, Tw, Fd, -0.068, 0.068, 0.0, 0.0, 0.118, 0.118, 0.048, K.rp(K.ALLOY_K))
	for e: float in [-1.0, 1.0]:
		var fn := (Fd.f as Vector3).normalized() * e
		gcyl(pt, Tw, Fd, e * 0.066, e * 0.084, 0.0, 0.0, 0.034, 8, K.rp(K.BRONZE_L))
		var rv: Array = []
		for i in 6:
			var an := TAU * i / 6.0 + 0.26
			gcyl(pt, Tw, Fd, e * 0.066, e * 0.076, cos(an) * 0.072, sin(an) * 0.072, 0.021, 6, K.rp(AL.glow_col(K.CRYSTAL, gl)), {"glass": gl > 0.35})
			rv.append(gp(Fd, e * 0.069, cos(an + 0.52) * 0.103, sin(an + 0.52) * 0.103))
		rivets(pt, Tw, rv, fn, 0.009 * sc)
	slab(pt, Tw, Fs, 0.14, 0.34, 0.0, 0.02, 0.05, 0.03, 0.01, K.rp(K.BRONZE))   # drum latch bar
	grip2(pt, Tw, Fs, 0.0, 0.03)
	# barrel group: feed tube + ribbed pump under a heavy finned shroud, coil cage, breaching brake
	gcyl(pt, Tw, Fs, 0.34, 0.84, 0.0, 0.03, 0.028, 8, K.rp(K.ALLOY_L))
	var px := 0.4 - 0.1 * pump
	slab(pt, Tw, Fs, px, px + 0.18, 0.0, 0.0, 0.056, 0.043, 0.016, K.rp(K.ALLOY))
	gcyl(pt, Tw, Fs, px + 0.17, px + 0.19, 0.0, 0.0, 0.052, 8, K.rp(K.BRONZE))
	for e: float in [-1.0, 1.0]:
		for i in 4:
			var x := px + 0.03 + 0.035 * i
			strip(pt, Tw, gp(Fs, x, e * 0.057, -0.03), gp(Fs, x, e * 0.057, 0.03), sv * e, 0.011 * sc, K.rp(K.BAND))
	shroud2(pt, Tw, Fs, 0.36, 0.8, 0.155, 0.072, 8)
	for e: float in [-1.0, 1.0]:
		rune(pt, Tw, gp(Fs, 0.4, e * 0.073, 0.13), gp(Fs, 0.76, e * 0.073, 0.13), sv * e, 0.011 * sc, gl, 9415 + int(e), 4)
	glow_cage(pt, Tw, Fs, 0.8, 0.94, 0.155, 0.082, gl)
	var mz := brake2(pt, Tw, Fs, 0.94, 0.155, 0.095, 0.15)
	optic2(pt, Tw, Fs, -0.1, 0.12, 0.345, 0.27, 0.048, gl)
	return {"muzzle": mz, "dir": F.f, "F": F, "fore": shotgun3_fore(F, k, o), "s": sc}


## BREACHING CHARGE (Breacher): a wedge shaped-charge at p. f = its outward face normal (away from the wall / body), up =
## its long axis. Faceted near-black casing with a bronze border, a venom-glass diamond core between two rune strips, a
## 2-lens arming eye on top, three bronze anchor spikes on the back (driven into the wall). arm 0..1 brightens the core
## and opens a glowing ring. s = metres scale. Returns the core point (world).
static func breach_charge(pt: Dictionary, Tw: Dictionary, p: Vector3, f: Vector3, up: Vector3, s: float, gl := 1.0, arm := 0.0) -> Vector3:
	var F := gframe(p, f, up)
	var Fs := _scaled(F, s)
	var sv: Vector3 = F.s
	var uv: Vector3 = F.u
	var fv: Vector3 = F.f
	slab(pt, Tw, Fs, -0.035, 0.035, 0.0, 0.0, 0.075, 0.11, 0.035, K.rp(K.ALLOY_K), 0.85)
	strip(pt, Tw, gp(Fs, 0.032, -0.06, 0.094), gp(Fs, 0.032, 0.06, 0.094), fv, 0.016 * s, K.rp(K.BRONZE_L))
	strip(pt, Tw, gp(Fs, 0.032, -0.06, -0.094), gp(Fs, 0.032, 0.06, -0.094), fv, 0.016 * s, K.rp(K.BRONZE_L))
	for e: float in [-1.0, 1.0]:
		strip(pt, Tw, gp(Fs, 0.032, e * 0.062, -0.09), gp(Fs, 0.032, e * 0.062, 0.09), fv, 0.014 * s, K.rp(K.BRONZE))
		rune(pt, Tw, gp(Fs, 0.036, e * 0.04, -0.07), gp(Fs, 0.036, e * 0.04, 0.07), fv, 0.008 * s, gl, 9420 + int(e), 2)
	var cg := clampf(gl * (0.75 + 0.25 * arm), 0.0, 1.0)
	var core := gp(Fs, 0.04, 0.0, 0.0)
	H.shard_n(pt, Tw, core, fv, uv, [Vector2(-0.032 * s, 0.0), Vector2(0.0, -0.055 * s), Vector2(0.032 * s, 0.0), Vector2(0.0, 0.055 * s)], 0.012 * s, K.rp(AL.glow_col(K.ACID, cg)), {"glass": cg > 0.35})
	slab(pt, Tw, Fs, -0.02, 0.02, 0.0, 0.122, 0.03, 0.014, 0.006, K.rp(K.BRONZE))   # arming eye
	for e: float in [-1.0, 1.0]:
		gcyl(pt, Tw, Fs, 0.018, 0.03, e * 0.013, 0.122, 0.008, 6, K.rp(AL.glow_col(LENS, cg)), {"glass": cg > 0.35})
	for c: Vector2 in [Vector2(0.0, 0.06), Vector2(-0.045, -0.05), Vector2(0.045, -0.05)]:
		H.spike(pt, Tw, gp(Fs, -0.03, c.x, c.y), gp(Fs, -0.11, c.x * 0.8, c.y * 0.8), 0.014 * s, K.rp(K.BRONZE))
	rivets(pt, Tw, [gp(Fs, 0.036, -0.06, 0.075), gp(Fs, 0.036, 0.06, 0.075), gp(Fs, 0.036, -0.06, -0.075), gp(Fs, 0.036, 0.06, -0.075)], fv, 0.008 * s)
	if arm > 0.05:   # armed: a glowing ring round the core
		for i in 6:
			var an := TAU * i / 6.0
			strip(pt, Tw, core + (sv * cos(an) + uv * sin(an)) * 0.07 * s + fv * 0.004, core + (sv * cos(an + 0.9) + uv * sin(an + 0.9)) * 0.07 * s + fv * 0.004, fv, 0.008 * s * (0.5 + arm), K.rp(AL.glow_col(K.ACID, cg)), {"glass": true})
	return core


## Charge rig: n breaching charges clipped across the war-belt front-left (body frame angles from a0), spikes inward.
static func charge_rig(S: Array, r: Dictionary, sp: Dictionary, n := 3, a0 := -0.9, gl := 1.0) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var pt := M.part(S, 1, 0.045)
	for i in n:
		var an := a0 + 0.38 * i
		var c := M.wm(Tb, K.torso_pt(k, bu, 0.1, an, 1.32))
		var nrm := M.wm(Tb, K.torso_pt(k, bu, 0.1, an, 1.8)) - M.wm(Tb, K.torso_pt(k, bu, 0.1, an, 1.0))
		breach_charge(pt, K.W(Tb), c, nrm.normalized(), UPZ, 0.85 * k, gl, 0.0)


## GRAPPLE LAUNCHER (Shade, left forearm; elbow frame Te, forearm runs -z, side s = -1 left / +1 right): chamfered launcher
## body along the outer forearm, a cable winch drum with bronze flanges, bronze barrel collar, rune strip; loaded = the
## 3-claw hook folded in the mouth. Returns {mouth, dir} (world).
static func grapple_launcher(S: Array, Te: Dictionary, k: float, s: float, loaded := 1.0, gl := 1.0) -> Dictionary:
	var pt := M.part(S, 1, 0.035)
	var fa := 0.4 * k
	var Tw := K.W(Te)
	var a := M.wm(Te, Vector3(-0.07 * k, s * 0.065 * k, -0.12 * fa))
	var b := M.wm(Te, Vector3(-0.07 * k, s * 0.065 * k, -0.95 * fa))
	var outv := M.wm(Te, Vector3(-1.0, s * 0.8, 0.0)) - M.wm(Te, Vector3.ZERO)
	var F := gframe(a, b - a, outv)
	var ln := a.distance_to(b)
	var Fs := _scaled(F, 1.0)
	slab(pt, Tw, Fs, 0.0, ln, 0.0, 0.0, 0.048 * k, 0.042 * k, 0.016 * k, K.rp(K.ALLOY_K))
	for x: float in [0.08 * ln, 0.55 * ln]:   # strap bands
		slab(pt, Tw, Fs, x, x + 0.03 * k, 0.0, -0.01 * k, 0.06 * k, 0.05 * k, 0.015 * k, K.rp(K.BRONZE))
	var Fw := subf(Fs, 0.35 * ln, 0.0, 0.055 * k, Vector3(0, 1, 0), Vector3(0, 0, 1))   # winch drum, axis across
	gcyl(pt, Tw, Fw, -0.04 * k, 0.04 * k, 0.0, 0.0, 0.05 * k, 8, K.rp(K.CABLE))
	for e: float in [-1.0, 1.0]:
		gcyl(pt, Tw, Fw, e * 0.04 * k, e * 0.052 * k, 0.0, 0.0, 0.064 * k, 8, K.rp(K.BRONZE_L))
	rune(pt, Tw, gp(Fs, 0.1 * ln, 0.0, 0.043 * k), gp(Fs, 0.3 * ln, 0.0, 0.043 * k), F.u, 0.012 * k, gl, 9430, 2)
	gcyl(pt, Tw, Fs, ln, ln + 0.07 * k, 0.0, 0.0, 0.03 * k, 8, K.rp(K.BRONZE))
	var mouth := gp(Fs, ln + 0.07 * k, 0.0, 0.0)
	if loaded > 0.5:
		grapple_hook(pt, Tw, mouth + (F.f as Vector3) * 0.05 * k, F.f, k * 0.8, 0.25)
	return {"mouth": mouth, "dir": F.f}


## Grapple hook at p (world) flying along dir: bronze shaft, venom-glass tip, 3 claws (open 0 folded .. 1 spread).
static func grapple_hook(pt: Dictionary, Tw: Dictionary, p: Vector3, dir: Vector3, k: float, open := 1.0) -> void:
	var dn := dir.normalized()
	var e1 := dn.cross(UPZ if absf(dn.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	var e2 := e1.cross(dn).normalized()
	L.rod(pt, Tw, p - dn * 0.12 * k, p + dn * 0.04 * k, 0.018 * k, K.rp(K.BRONZE_L), 6)
	H.spike(pt, Tw, p + dn * 0.04 * k, p + dn * 0.11 * k, 0.022 * k, K.rp(AL.glow_col(K.ACID, 1.0)))
	for i in 3:
		var an := TAU * i / 3.0 + 0.5
		var rv := e1 * cos(an) + e2 * sin(an)
		var b0 := p + dn * 0.03 * k
		var b1 := b0 + rv * (0.03 + 0.07 * open) * k - dn * 0.02 * k
		H.spike(pt, Tw, b0, b1, 0.016 * k, K.rp(K.BRONZE))
		H.spike(pt, Tw, b1, b1 - dn * 0.09 * k + rv * 0.015 * k, 0.014 * k, K.rp(K.BRONZE_L))


## Grapple line from a to b (world): dark cable with a glowing venom-light core every other segment, slight sag.
static func grapple_line(S: Array, Tw: Dictionary, a: Vector3, b: Vector3, k: float, sag := 0.0, gl := 1.0) -> void:
	var pt := M.part(S, 1, 0.03)
	var n := 12
	var prev := a
	for i in n:
		var t := float(i + 1) / n
		var p := a.lerp(b, t) + Vector3(0, 0, -sag * 4.0 * t * (1.0 - t))
		L.rod(pt, Tw, prev, p, (0.016 if i % 2 else 0.022) * k, K.rp(K.CABLE if i % 2 else AL.glow_col(K.ACID, gl)), 5)
		prev = p


## Glowing coil cage (MK3 guns, b9): a venom-glass plasma core you can see between the coil rings (coil_cage's glass sits
## inside its bronze rings and reads as plain bronze): glass core, 3-5 slim bronze coil rings, four cage rails, bronze end
## collars, a dark inner barrel showing at the ends.
static func glow_cage(pt: Dictionary, T: Dictionary, Fs: Dictionary, x0: float, x1: float, z: float, r: float, gl := 1.0) -> void:
	var sc := (Fs.f as Vector3).length()
	gcyl(pt, T, Fs, x0, x1, 0.0, z, r * 0.58, 8, K.rp(AL.glow_col(K.CRYSTAL, gl)), {"glass": gl > 0.35})
	var n := clampi(int((x1 - x0) / 0.03), 3, 5)
	for i in n:
		var x := lerpf(x0 + 0.02, x1 - 0.02, (float(i) + 0.5) / n)
		gcyl(pt, T, Fs, x - 0.005, x + 0.005, 0.0, z, r * 0.74, 8, K.rp(K.BRONZE_L))
	for c: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		L.rod(pt, T, gp(Fs, x0, c.x * r * 0.9, z + c.y * r * 0.9), gp(Fs, x1, c.x * r * 0.9, z + c.y * r * 0.9), 0.011 * sc, K.rp(K.ALLOY_K), 5)
	for x: float in [x0, x1]:
		gcyl(pt, T, Fs, x - 0.012, x + 0.012, 0.0, z, r * 1.05, 8, K.rp(K.BRONZE))


## s11g (M8, ADD-ONLY): tail carry by PITCH. The kit tail (K.predator) hangs from the body frame, so a strong forward lean
## lifts it and, seen from the front, it stands up beside the blade-hood (r8f F1). This rotates the kit tail (the first
## faces of the predator torso part) about its root, about the horizontal axis across it, so its root->tip chord has the
## world elevation el (rad, 0 = level, < 0 = tip down). The tail keeps its shape and its sideways sway; nothing is added
## or removed. n0 = S.size() before VL.body(). Returns {"part", "faces", "el0", "el"} (diagnostics); {} if not found.
static func tail_carry(S: Array, n0: int, r: Dictionary, sp: Dictionary, el: float) -> Dictionary:
	var k: float = r.k
	var Tb: Dictionary = r.T
	var root := M.wm(Tb, Vector3(-0.05 * k, 0, 0.02 * k))
	var dm: Array = []
	var dr: Array = []
	for i in 5:
		dm.append(Vector3(-0.3 * i, 0, 0))
		dr.append(Vector2(0.1, 0.1))
	var m: int = (K.spline(dm, dr, 3 * K.DENS)[0] as Array).size()
	var nf: int = (m - 1) * 10 * K.DENS + 2   # tube(..., 10, 3): (rings - 1) x 10 faces + 2 caps
	var pi_ := -1
	for i in range(n0, S.size()):
		var p: Dictionary = S[i]
		if not p.has("f") or (p.f as Array).size() < nf:
			continue
		if ((p.f[0].c as Vector3) - root).length() > 0.35 * k:
			continue
		var cap: Dictionary = p.f[nf - 1]   # the tail's end cap: a tiny ring (r 0.015 k) far behind the root
		var spread := 0.0
		for q in cap.w:
			spread = maxf(spread, (q - (cap.c as Vector3)).length())
		if spread < 0.04 * k and ((cap.c as Vector3) - root).length() > 0.6 * float(sp.get("tail", 1.2)) * k:
			pi_ = i
			break
	if pi_ < 0:
		return {}
	var pt: Dictionary = S[pi_]
	var tip: Vector3 = pt.f[nf - 1].c   # end cap centre = tail tip
	var d := tip - root
	var hz := Vector3(d.x, d.y, 0)
	if hz.length() < 0.001:
		return {}
	var e0 := atan2(d.z, hz.length())
	var ax := hz.normalized().cross(Vector3(0, 0, 1)).normalized()
	var B := Basis(ax, el - e0)
	for j in nf:
		var fc: Dictionary = pt.f[j]
		var w: PackedVector3Array = fc.w
		for q in w.size():
			w[q] = root + B * (w[q] - root)
		fc.w = w
		var c0: Vector3 = fc.c
		var c1 := root + B * (c0 - root)
		fc.c = c1
		fc.n = B * (fc.n as Vector3)
		pt.sum += c1 - c0
	var t1: Vector3 = pt.f[nf - 1].c - root
	return {"part": pi_, "faces": nf, "el0": e0, "el": atan2(t1.z, Vector2(t1.x, t1.y).length())}


## s12c (M8, ADD-ONLY): grapple_hook with the claw ring phase as a parameter (grapple_hook keeps its fixed 0.5 rad).
## ph 0 puts the first claw along the horizontal e1 axis, so seen from behind no claw of the ring stands within 30 deg
## of screen-vertical (Viper Shade grapple_exfil, r8g F1).
static func grapple_hook_ph(pt: Dictionary, Tw: Dictionary, p: Vector3, dir: Vector3, k: float, open := 1.0, ph := 0.5) -> void:
	var dn := dir.normalized()
	var e1 := dn.cross(UPZ if absf(dn.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	var e2 := e1.cross(dn).normalized()
	L.rod(pt, Tw, p - dn * 0.12 * k, p + dn * 0.04 * k, 0.018 * k, K.rp(K.BRONZE_L), 6)
	H.spike(pt, Tw, p + dn * 0.04 * k, p + dn * 0.11 * k, 0.022 * k, K.rp(AL.glow_col(K.ACID, 1.0)))
	for i in 3:
		var an := TAU * i / 3.0 + ph
		var rv := e1 * cos(an) + e2 * sin(an)
		var b0 := p + dn * 0.03 * k
		var b1 := b0 + rv * (0.03 + 0.07 * open) * k - dn * 0.02 * k
		H.spike(pt, Tw, b0, b1, 0.016 * k, K.rp(K.BRONZE))
		H.spike(pt, Tw, b1, b1 - dn * 0.09 * k + rv * 0.015 * k, 0.014 * k, K.rp(K.BRONZE_L))
