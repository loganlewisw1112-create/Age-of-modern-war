extends RefCounted
## G18 Vhessar v2 pilot 3, redesign 2 (owner 2026-12-10 12:52: "shedu and lancer look like fucking toys -- lets
## completely rethink both"). Lancer answers: Q7 biomechanical war-serpent (angular blade-edged armour plates over
## exposed cable musculature, venom conduits glowing between the plates, a hood built from jagged blades), Q8
## permanently reared (still slithers; the front third always stands like a striking cobra, hood-prow ~5 m), Q9
## jaw-gun head (a long armoured split skull whose jaws open to fire the beam from deep in the throat; the fangs are
## twin side cannons), Q10 mind core armoured and only glimpsed through slits and vents, Q11 worn black-green alloy,
## tarnished bronze edges, acid glow only in the conduits, core slits and throat. Still Q3 A / Q13 A: no legs, no boxes,
## no single eye; built, not grown. Role (v1 slot): main battle unit, overcharge lance signature.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")

const SPRITE_CANVAS := Vector2i(150, 110)
const LEN := 11.0     # nose to tail tip along the body
const SN := 4.2       # the reared front third
# M4 sprites (builder s1-machines): sheet contract (SPRITE_BRIEF.md). Sizes from shotlists_v2.json.
const NAME := "Lancer"
const SIZE_M := 12.6
const CELL := Vector2i(252, 158)
const PIV := Vector2(126, 106)
const DARK := Color8(24, 38, 27)   # a venom light gone dark (EMP / death): near-black green, never Machine grey


static func radius(s: float) -> float:
	var t := s / LEN
	if t < 0.08:
		return lerpf(0.42, 0.46, t / 0.08)
	if t < 0.38:
		return lerpf(0.46, 0.78, (t - 0.08) / 0.3)
	if t < 0.55:
		return 0.78
	return lerpf(0.78, 0.1, pow((t - 0.55) / 0.45, 1.1))


## Centreline at arc length s from the nose. Ground part: sidewinder wave / coil; the neck rears from s = SN and
## bends forward at the top so the head aims level.
static func centre(s: float, a: Dictionary) -> Vector3:
	var ph := float(a.get("ph", 0.0))
	var wav := float(a.get("wav", 0.8))
	var coil := float(a.get("coil", 0.0))
	var sg := maxf(s, SN)
	var r := radius(sg)
	var g := sg - SN
	var zb := (r * 0.85 + 0.08) * (1.0 - 0.3 * float(a.get("sag", 0.0)))   # sag: the hull settles onto its belly plates
	var wave := Vector3(-g, wav * sin(TAU * g / 5.5 + ph) - wav * sin(ph), zb)
	var R := lerpf(2.3, 1.3, clampf(g / (LEN - SN), 0.0, 1.0))
	var phi := g / 1.9
	var spiral := Vector3(-2.3 + cos(phi) * R, -sin(phi) * R, zb + 0.3 * phi / TAU)
	var p := wave.lerp(spiral, coil)
	if s >= SN:
		return p
	var th := float(a.get("th", lerpf(0.5, 1.4, float(a.get("raise", 0.8)))))
	var hang := float(a.get("hang", -0.08))
	var u := 0.0
	var q := p
	while u < SN - s - 0.001:
		var du := minf(0.05, SN - s - u)
		var f := (u + du * 0.5) / SN
		var ang := lerpf(th, hang, smoothstep(0.42, 1.0, f))
		q += Vector3(cos(ang), 0, sin(ang)) * du
		u += du
	return q


## Venom light by glow level: lit (hi) above th, dim (lo) down to 0.12, dark below (EMP flicker, death).
static func gc(glow: float, hi: Color, lo: Color, th := 0.3) -> Color:
	return hi if glow > th else (lo if glow > 0.12 else DARK)


static func frame_at(s: float, a: Dictionary) -> Array:   # [point, tangent toward the nose, side, up]
	var p := centre(s, a)
	var t := (centre(maxf(s - 0.06, 0.0), a) - centre(minf(s + 0.06, LEN), a)).normalized()
	var side := t.cross(Vector3(0, 0, 1))
	if side.length() < 0.05:
		side = Vector3(0, -1, 0)
	side = side.normalized()
	var up := side.cross(t).normalized()
	return [p, t, side, up]


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var Tl := T
	var kk: Array = K.rp(K.ALLOY_K)
	var al: Array = K.rp(K.ALLOY)
	var brz: Array = K.rp(K.BRONZE)
	var cab: Array = K.rp(K.CABLE)
	var glow := float(a.get("glow", 0.5))
	var vg: Array = K.rp(gc(glow, K.ACID, K.ACID_D))
	# ---- inner body: a dark spine core wrapped in twisted cable "muscle"
	var core: Array = []
	var cr: Array = []
	for i in 41:
		var s := LEN * i / 40.0
		core.append(centre(s, a))
		cr.append(Vector2(radius(s), radius(s)) * 0.62)
	core.reverse()
	cr.reverse()
	var pt := M.part(S, 1)
	K.tube(pt, Tl, core, cr, Vector3(0, 0, 1), func(_t, _a): return kk, 10, 2)
	for c in 5:
		var cn: Array = []
		var crr: Array = []
		for i in 33:
			var s := LEN * (1.0 - i / 32.0) * 0.97
			var f := frame_at(s, a)
			var an := TAU * c / 5.0 + s * 1.3
			var rr := radius(s)
			cn.append(f[0] + f[2] * sin(an) * rr * 0.72 + f[3] * cos(an) * rr * 0.72)
			crr.append(Vector2(rr * 0.2, rr * 0.2))
		K.tube(pt, Tl, cn, crr, Vector3(0, 0, 1), func(_t, _a): return cab, 6, 1)
	# ---- venom conduits glowing along both flanks, between the plate rows
	for sd: float in [-1.0, 1.0]:
		var vn: Array = []
		var vr: Array = []
		for i in 30:
			var s := 0.8 + (LEN - 2.2) * i / 29.0
			var f := frame_at(s, a)
			var rr := radius(s)
			vn.append(f[0] + f[2] * sd * rr * 0.86 + f[3] * rr * 0.05)
			vr.append(Vector2(0.05, 0.05))
		K.tube(pt, Tl, vn, vr, Vector3(0, 0, 1), func(_t, _a): return vg, 5, 1, {"glass": true})
	# ---- armour: rings of angular blade-plates over the top and flanks, tips swept back; belly plates below
	var ap := M.part(S, 1, 0.02)
	var nseg := 24
	for i in range(1, nseg):
		var s := LEN * i / float(nseg)
		var f := frame_at(s, a)
		var rr := radius(s)
		var pl := rr * 0.95 + 0.12
		for j in 7:
			var an := lerpf(-1.65, 1.65, j / 6.0)
			var nrm: Vector3 = f[2] * sin(an) + f[3] * cos(an)
			var c: Vector3 = f[0] + nrm * rr * 0.98
			var team := j == 3 and i % 4 == 2
			var ramp: Array = K.rp(K.CLOTH) if team else (brz if (j == 3 and i % 4 == 0) else (al if (i + j) % 3 == 0 else kk))
			H.shard_n(ap, Tl, c, nrm, -f[1], H.blade(rr * 0.62, pl, 0.6, i * 11 + j), 0.07 + rr * 0.05, ramp, {"team": team})
		for j in 3:   # belly plates
			var an := PI + lerpf(-0.5, 0.5, j / 2.0)
			var nrm: Vector3 = f[2] * sin(an) + f[3] * cos(an)
			H.shard_n(ap, Tl, f[0] + nrm * rr * 0.9, nrm, -f[1], H.blade(rr * 0.6, pl * 0.8, 0.0, 500 + i * 3 + j), 0.05, kk)
		if i % 2 == 0 and s > SN - 0.5 and s < LEN - 2.0:   # dorsal blade fins
			var top: Vector3 = f[0] + f[3] * (rr + 0.12)
			H.shard_n(ap, Tl, top + f[3] * 0.18, f[2], f[3] * 0.4 - f[1], H.blade(0.07, 0.55 + 0.2 * rr, 0.8, 700 + i), 0.05, brz if i % 4 == 0 else kk)
	# ---- mind core: buried in a raised armoured hump mid-back; the coiled brain glows only through slits and vents
	var fc := frame_at(SN + 1.6, a)
	var cp := M.part(S, 1, 0.03)
	var cb: Vector3 = fc[0] + fc[3] * radius(SN + 1.6) * 0.9
	for k in 3:   # stacked hump plates, front to back
		var c: Vector3 = cb + fc[1] * (0.55 - 0.55 * k) + fc[3] * (0.38 - 0.06 * k)
		H.shard_n(cp, Tl, c, fc[3] + fc[1] * 0.15, -fc[1], H.blade(1.2, 0.9, 0.3, 900 + k), 0.22, kk if k != 1 else al)
	for sd: float in [-1.0, 1.0]:
		for k in 4:   # glowing slits between the hump plates and the hull, vent fins over them
			var c: Vector3 = cb + fc[1] * (0.7 - 0.45 * k) + fc[2] * sd * 0.6 + fc[3] * 0.12
			var q := [c - fc[1] * 0.16, c + fc[1] * 0.16, c + fc[1] * 0.16 + fc[3] * 0.09, c - fc[1] * 0.16 + fc[3] * 0.09]
			M.face(cp, Tl, q, c - fc[2] * sd, K.rp(gc(glow, K.CRYSTAL, K.ACID_D)), {"glass": true, "edge": false})
			H.shard_n(cp, Tl, c + fc[3] * 0.16 + fc[2] * sd * 0.05, fc[2] * sd + fc[3], -fc[1], H.blade(0.12, 0.5, 0.0, 950 + k), 0.04, brz)
	# ---- tail: ends in a blade stinger
	var ft := frame_at(LEN - 0.15, a)
	H.shard_n(ap, Tl, ft[0] - ft[1] * 0.5, ft[3], -ft[1], H.blade(0.3, 1.3, 0.8, 990), 0.08, brz)
	# ---- head: a long armoured split skull; jaws open on a glowing throat emitter; fang cannons down the sides
	var fh := frame_at(0.0, a)
	var hd: Vector3 = fh[1]
	var hdir := Vector3(hd.x, hd.y, 0.0)
	if hdir.length() < 0.1:
		hdir = Vector3(1, 0, 0)
	hdir = (hdir.normalized() + Vector3(0, 0, float(a.get("aim", -0.06)))).normalized()
	var hs := hdir.cross(Vector3(0, 0, 1)).normalized()
	var hu := hs.cross(hdir).normalized()
	var h0: Vector3 = fh[0]
	var hp := M.part(S, 1, 0.06)
	var jaw := float(a.get("jaw", 0.0))
	K.tube(hp, Tl, [h0 - hdir * 0.4, h0 + hdir * 0.3], [Vector2(0.5, 0.42), Vector2(0.46, 0.36)], hu, func(_t, _a): return kk, 8, 1)
	# skull plates: a long wedge of overlapping blades, ridge along the top, swept-back brow blades
	H.shard_n(hp, Tl, h0 + hdir * 0.6 + hu * 0.34, hu + hdir * 0.08, hdir, H.blade(0.78, 1.9, 0.4, 1001), 0.16, al)
	H.shard_n(hp, Tl, h0 + hdir * 0.1 + hu * 0.42, hu, -hdir, H.blade(0.6, 1.2, 0.6, 1002), 0.12, kk)
	for sd: float in [-1.0, 1.0]:
		H.shard_n(hp, Tl, h0 + hdir * 0.55 + hs * sd * 0.4 + hu * 0.12, hs * sd + hu * 0.4, hdir, H.blade(0.4, 1.6, 0.5, 1010 + int(sd)), 0.1, kk)
		H.shard_n(hp, Tl, h0 - hdir * 0.15 + hs * sd * 0.46 + hu * 0.34, hs * sd + hu, -hdir + hs * sd * 0.3, H.blade(0.22, 0.9, 0.9, 1020 + int(sd)), 0.06, brz)
		# twin slit sensors per side (never one eye)
		for e in 2:
			var e0: Vector3 = h0 + hdir * (0.85 - 0.3 * e) + hs * sd * 0.47 + hu * (0.2 - 0.04 * e)
			M.dpoly(hp, Tl, [e0 + hdir * 0.13, e0 + hu * 0.025, e0 - hdir * 0.11, e0 - hu * 0.025], gc(glow, K.ACID, K.ACID_D, 0.2), hs * sd)
		# fang cannon: a barrel down each side of the jaw inside a fang-shaped shroud, muzzle glowing
		var b0: Vector3 = h0 - hdir * 0.1 + hs * sd * 0.52 - hu * 0.12
		var b1: Vector3 = b0 + hdir * 1.85 - hu * 0.1
		K.tube(hp, Tl, [b0, b1], [Vector2(0.1, 0.1), Vector2(0.085, 0.085)], hu, func(t, _a): return brz if fposmod(t * 5.0, 1.0) < 0.15 else kk, 8, 2)
		H.spike(hp, Tl, b1 - hdir * 0.45 + hu * 0.05, b1 + hdir * 0.35 - hu * 0.32, 0.13, K.rp(K.BRONZE_L))
		K.blob(hp, Tl, b1 + hdir * 0.02, Vector3(0.06, 0.07, 0.07), K.rp(gc(glow, K.ACID, K.ACID_D, 0.2)), 0.0, 0.0, 0.0, 6)
	# lower jaw: hinged at the back of the skull, drops open to bare the throat emitter
	var hinge: Vector3 = h0 - hdir * 0.1 - hu * 0.2
	var jd: Vector3 = (hdir * cos(0.75 * jaw) - hu * sin(0.75 * jaw)).normalized()
	var ju := jd.cross(hs).normalized() * -1.0
	H.shard_n(hp, Tl, hinge + jd * 0.85 - ju * 0.06, -ju, jd, H.blade(0.62, 1.7, 0.5, 1030), 0.14, kk)
	for i in 5:   # jaw teeth: blade rows
		var tb: Vector3 = hinge + jd * (0.6 + 0.22 * i) + ju * 0.05
		for sd: float in [-1.0, 1.0]:
			H.spike(hp, Tl, tb + hs * sd * 0.2, tb + hs * sd * 0.18 + ju * 0.22, 0.04, K.rp(K.FANG))
	# throat emitter: a glowing ring deep in the mouth (always faintly lit; blazes when firing)
	var tg: Vector3 = h0 + hdir * 0.35 - hu * 0.08
	K.tube(hp, Tl, [tg - hdir * 0.1, tg + hdir * 0.08], [Vector2(0.3, 0.26), Vector2(0.28, 0.24)], hdir.cross(hs), func(_t, _a): return K.rp(K.BRONZE_L), 10, 1)
	K.blob(hp, Tl, tg + hdir * 0.1, Vector3(0.12, 0.22, 0.2) * (0.6 + 0.6 * maxf(glow, jaw)), K.rp(gc(glow, K.CRYSTAL if jaw > 0.2 else K.ACID_D, K.ACID_D, 0.12)), 0.0, 0.0, 0.0, 8)
	# ---- hood: two wings of jagged blades fanned out sideways from the neck behind the head (a cobra hood built of
	# blades); folded they lie back along the neck, flared they make a wide shield with the head at its top centre.
	var flare := float(a.get("flare", 0.3))
	var hdp := M.part(S, 1, -0.02)
	for sd: float in [-1.0, 1.0]:
		for layer in 2:
			var nb := 6 if layer == 0 else 5
			for i in nb:
				var u := (float(i) + 0.5 * layer) / 5.0          # 0 top .. 1 bottom of the hood
				var s := 1.0 + 1.9 * u
				var f := frame_at(s, a)
				var beta := lerpf(0.75, -0.85, u)                  # top blades sweep up, bottom ones down
				var latv: Vector3 = hs * -sd
				var lat: Vector3 = (latv * cos(beta) + Vector3(0, 0, 1) * sin(beta)).normalized()
				var folded: Vector3 = (Vector3(0, 0, -0.9) + latv * 0.3 - hdir * 0.35).normalized()
				var dr := float(a.get("droop", 0.0))   # sprites (EMP / death): the folded hood slumps back along the neck, never down like legs
				if dr > 0.0:
					folded = folded.lerp((-(f[1] as Vector3) * 0.9 + latv * 0.45 - hu * 0.15).normalized(), dr).normalized()
				var dirb: Vector3 = folded.lerp(lat, clampf(flare * 1.1, 0.0, 1.0)).normalized()
				var ln: float = lerpf(1.2, 2.5, sin(PI * clampf(u * 0.9 + 0.1, 0.0, 1.0))) * (1.0 if layer == 0 else 0.7)
				var root: Vector3 = f[0] - hdir * 0.25 + latv * radius(s) * 0.5
				var tipz: float = root.z + dirb.z * ln
				if tipz < 0.15:   # ground guard (sprites: drooped / fallen hood): a blade never cuts into the ground
					dirb = (dirb + Vector3(0, 0, (0.15 - tipz) / ln)).normalized()
				var c: Vector3 = root + dirb * ln * 0.5
				var nrm: Vector3 = (hdir - hdir.dot(dirb) * dirb).normalized()
				c += -hdir * 0.08 * layer
				var team := layer == 0 and i == nb - 1
				H.shard_n(hdp, Tl, c, nrm, dirb, H.blade(0.8 if layer == 0 else 0.6, ln, 0.9, 1100 + layer * 20 + i + int(sd) * 50), 0.09,
					K.rp(K.CLOTH) if team else (al if layer == 0 else kk), {"team": team})
				if flare > 0.15 and glow > 0.12:
					M.dline(hdp, Tl, c - dirb * ln * 0.35 - nrm * 0.07, c + dirb * ln * 0.4 - nrm * 0.07, K.ACID if flare > 0.6 else K.ACID_D, -nrm)
	var out_d := {"T": Tl, "focus": h0 + hdir * 0.5}
	# ---- beam (attack states): from the throat emitter between the open jaws
	var beam := float(a.get("beam", 0.0))
	if beam > 0.0 and K.FX:   # effect: skipped on the body pass
		var bp := M.part(S, 1, 0.1)
		var bb0 := tg + hdir * 0.15
		var bb1 := bb0 + hdir * float(a.get("bl", 12.0)) * beam
		K.tube(bp, Tl, [bb0, bb0.lerp(bb1, 0.5), bb1], [Vector2(0.22, 0.22) * (0.6 + 0.6 * beam), Vector2(0.17, 0.17) * (0.6 + 0.6 * beam), Vector2(0.12, 0.12)], hu,
			func(_t, _a): return K.rp(K.CRYSTAL), 8, 2, {"glass": true})
		K.blob(bp, Tl, bb0 + hdir * 0.1, Vector3(0.45, 0.45, 0.45) * (0.6 + 0.6 * beam), K.rp(K.ACID), 0.0, 0.0, 0.0, 8)
	# ---- overcharge charge-up (effect): venom motes drawn into a growing orb in the open throat
	var chg := float(a.get("charge", 0.0))
	if chg > 0.0 and K.FX:
		var qp := M.part(S, 1, 0.12)
		K.blob(qp, Tl, tg + hdir * 0.3, Vector3(1, 1, 1) * (0.15 + 0.35 * chg), K.rp(K.CRYSTAL), 0.0, 0.0, 0.0, 8)
		for i in 8:
			var an := TAU * i / 8.0 + chg * 2.0
			var d: Vector3 = (hs * cos(an) + hu * sin(an) - hdir * 0.4).normalized()
			K.blob(qp, Tl, tg + hdir * 0.3 + d * (0.6 + 1.6 * (1.0 - chg)), Vector3(1, 1, 1) * 0.12, K.rp(K.ACID), 0.0, 0.0, 0.0, 5)
	# ---- EMP sparks (effect): short bright streaks jumping off the plates
	var spk := float(a.get("spark", 0.0))
	if spk > 0.0 and K.FX:
		var sp := M.part(S, 1, 0.12)
		var sd0 := int(a.get("sseed", 0)) * 37
		for i in int(4 + 8 * spk):
			var s := LEN * (0.05 + 0.75 * H.rnd(sd0 + i))
			var f := frame_at(s, a)
			var an := lerpf(-1.6, 1.6, H.rnd(sd0 + 50 + i))
			var nrm: Vector3 = (f[2] as Vector3) * sin(an) + (f[3] as Vector3) * cos(an)
			var p0: Vector3 = (f[0] as Vector3) + nrm * radius(s) * 1.15
			var d: Vector3 = (nrm + Vector3(H.rnd(sd0 + 90 + i) - 0.5, H.rnd(sd0 + 130 + i) - 0.5, 0.3)).normalized()
			var p1: Vector3 = p0 + d * (0.35 + 0.4 * H.rnd(sd0 + 170 + i))
			var kink: Vector3 = p0.lerp(p1, 0.5) + (f[1] as Vector3) * 0.15
			H.spike(sp, Tl, p0, kink, 0.07, K.rp(K.CRYSTAL if i % 2 else K.ACID))
			H.spike(sp, Tl, kink, p1, 0.06, K.rp(K.ACID))
	return out_d


static func poses() -> Dictionary:
	return {
		"neutral": {"ph": 0.0, "wav": 0.8, "raise": 0.75, "flare": 0.35, "glow": 0.5},
		"slither": {"ph": 1.7, "wav": 1.4, "raise": 0.4, "flare": 0.2, "glow": 0.5},
		"fire": {"ph": 0.6, "wav": 0.6, "raise": 0.9, "flare": 0.9, "jaw": 1.0, "beam": 0.75, "glow": 1.0},
		"overcharge": {"ph": 0.0, "wav": 0.2, "coil": 0.7, "raise": 1.0, "flare": 1.0, "jaw": 1.0, "beam": 1.0, "glow": 1.0, "aim": 0.04},
		"coil": {"coil": 1.0, "raise": 0.6, "flare": 0.7, "jaw": 0.3, "glow": 0.8},
	}


## M4 sprite sets (builder s1-machines). Key frames = the approved concept poses above; the motion is built round them.
static func _p(over: Dictionary) -> Dictionary:
	var a: Dictionary = poses().neutral.duplicate()
	a.merge(over, true)
	return a


static func _mix(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
	var o := p.duplicate()
	for k in q:
		o[k] = lerpf(float(p.get(k, 0.0)), float(q[k]), t) if (q[k] is float or q[k] is int) else q[k]
	return o


static func sets() -> Dictionary:
	var N: Dictionary = poses().neutral
	var idle: Array = []   # hood breathing, a slow sway and head scan; the venom light pulses
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(_p({"flare": 0.35 + 0.08 * sin(t), "raise": 0.75 + 0.03 * sin(t), "ph": 0.12 * sin(t), "aim": -0.06 + 0.04 * cos(t),
			"glow": 0.5 + 0.12 * sin(t)}))
	var mv: Array = []   # sidewinder loop: the wave travels tail-ward a full period over 8 frames, the reared head rides level
	for j in 8:
		var t := TAU * j / 8.0
		mv.append(_p({"ph": 1.7 - t, "wav": 1.4, "raise": 0.4 + 0.04 * sin(2.0 * t), "flare": 0.2, "aim": -0.06 + 0.02 * sin(t)}))
	var A := {"ph": 0.3, "wav": 0.7}
	var bf_k := [   # beam_fire: the hood-prow rears and flares (wind-up), jaws drop, beam, follow-through, recover
		{"raise": 0.9, "flare": 0.65, "jaw": 0.15, "glow": 0.7, "aim": 0.02},
		{"raise": 1.0, "flare": 1.0, "jaw": 0.6, "glow": 1.0, "aim": 0.1, "hang": 0.05},
		{"raise": 0.9, "flare": 1.0, "jaw": 1.0, "glow": 1.0, "aim": -0.02, "beam": 0.6, "bl": 7.0},
		{"raise": 0.9, "flare": 1.0, "jaw": 1.0, "glow": 1.0, "aim": -0.04, "beam": 1.0, "bl": 7.0},
		{"raise": 0.88, "flare": 0.9, "jaw": 0.8, "glow": 0.9, "aim": -0.02, "beam": 0.45, "bl": 7.0},
		{"raise": 0.8, "flare": 0.5, "jaw": 0.2, "glow": 0.6}]
	var bf: Array = []
	for q: Dictionary in bf_k:
		var d := A.duplicate()
		d.merge(q, true)
		bf.append(_p(d))
	var oc_k := [   # overcharge_lance: the coil braces, the hood flares to full, the throat gathers the charge, huge beam
		{"coil": 0.25, "wav": 0.6, "raise": 0.85, "flare": 0.55, "glow": 0.7},
		{"coil": 0.5, "wav": 0.4, "raise": 0.95, "flare": 0.85, "jaw": 0.3, "glow": 0.85, "charge": 0.3},
		{"coil": 0.7, "wav": 0.2, "raise": 1.0, "flare": 1.0, "jaw": 0.8, "glow": 1.0, "charge": 0.65, "aim": 0.12},
		{"coil": 0.7, "wav": 0.2, "raise": 1.0, "flare": 1.0, "jaw": 1.0, "glow": 1.0, "charge": 1.0, "aim": 0.1},
		{"coil": 0.7, "wav": 0.2, "raise": 1.0, "flare": 1.0, "jaw": 1.0, "glow": 1.0, "beam": 1.0, "bl": 8.0, "aim": 0.04},
		{"coil": 0.7, "wav": 0.2, "raise": 0.96, "flare": 1.0, "jaw": 1.0, "glow": 1.0, "beam": 1.0, "bl": 8.0, "aim": 0.07},
		{"coil": 0.6, "wav": 0.3, "raise": 0.95, "flare": 0.9, "jaw": 0.8, "glow": 0.9, "beam": 0.45, "bl": 8.0, "aim": 0.04},
		{"coil": 0.35, "wav": 0.5, "raise": 0.85, "flare": 0.6, "jaw": 0.2, "glow": 0.7}]
	var oc: Array = []
	for q: Dictionary in oc_k:
		oc.append(_p(q))
	var guard: Dictionary = poses().coil
	var sh: Array = []   # shield_tilt: coils round the core and raises the blade hood as a shield; plays once and holds
	for t: float in [0.35, 0.7, 0.92, 1.0]:
		sh.append(_mix(N, guard, t))
	var dis: Array = []   # disrupted (EMP): hull sags, head and hood droop, conduits / slits / throat flicker dark, sparks
	var gl := [0.05, 0.4, 0.05, 0.22, 0.0, 0.0]
	var sk := [1.0, 0.6, 1.0, 0.5, 0.35, 0.25]
	for j in 6:
		var t := minf(1.0, (j + 1) / 4.0)
		dis.append(_p({"sag": t, "raise": lerpf(0.75, 0.22, t), "hang": lerpf(-0.08, -0.55, t), "flare": lerpf(0.35, 0.0, t), "jaw": 0.25 * t,
			"aim": lerpf(-0.06, -0.3, t), "droop": t, "glow": gl[j], "spark": sk[j], "sseed": j}))
	var dth: Array = []   # death: the reared third topples forward, the hood folds, the hull settles; glow fades; lies still
	var dg := [0.4, 0.28, 0.16, 0.06, 0.0, 0.0]
	for j in 6:
		var t := smoothstep(0.0, 1.0, minf(1.0, j / 4.0))
		dth.append(_p({"th": lerpf(1.175, 0.06, t), "hang": lerpf(-0.08, -0.32, t), "wav": lerpf(0.8, 0.55, t), "sag": t, "flare": lerpf(0.35, 0.0, t),
			"jaw": 0.45 * t, "aim": lerpf(-0.06, -0.2, t), "droop": t, "glow": dg[j]}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"move": {"kind": "move", "fps": 10, "loop": true, "frames": mv},
		"beam_fire": {"kind": "attack", "fps": 10, "loop": false, "frames": bf},
		"overcharge_lance": {"kind": "signature", "fps": 8, "loop": false, "frames": oc},
		"shield_tilt": {"kind": "defense", "fps": 6, "loop": false, "frames": sh},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
