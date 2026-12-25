extends RefCounted
## G18 Vhessar v2, builder b2-machines: shared serpent-machine hull for strider, sentinel_obelisk and throne_sled.
## Adapted (copied, then generalised) from the approved Lancer pilot (g18_vh2_lancer.gd, redesign 2, owner 12:52 Q7-Q11):
## rings of angular blade-plates over twisted cable musculature, venom conduits between the plate rows, blade hood,
## jaw-gun head with twin slit sensors per side, mind core glimpsed only through slits. Q3 A / Q13 A: no legs, no boxes,
## no single eye; slithers on belly plates, coils to brace or deploy.
## Every function takes c (the unit's hull config) and a (the pose).
##   c: len, sn (reared length from the nose), r0 / rm / t1 / t2 / rt (radius profile), wl (wave length), cr0 / cr1 /
##      crise / ch0 / csx / cdir (coil spiral), nseg (plate rings), off (Vector3 shift of the whole hull)
##   a: ph, wav, wl, coil, raise or th, hang, bend, nyaw, flare, jaw, aim, glow, beam ...
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const DARK := Color8(24, 38, 27)   # M4 (s1-machines): a venom light gone dark (EMP / death): near-black green, never Machine grey


## M4 sprites: venom light by glow level: lit (hi) above th, dim (lo) down to 0.12, dark below (EMP flicker, death).
## At the concept glow levels (>= 0.5) every colour is what the approved sheets show.
static func gc(glow: float, hi: Color, lo: Color, th := 0.3) -> Color:
	return hi if glow > th else (lo if glow > 0.12 else DARK)


static func _g(a: Dictionary, c: Dictionary, key: String, def: float) -> float:
	return float(a.get(key, c.get(key, def)))


static func radius(s: float, c: Dictionary) -> float:
	var L := float(c["len"])
	var t := s / L
	var r0 := float(c.get("r0", 0.42))
	var rm := float(c.get("rm", 0.78))
	var t1 := float(c.get("t1", 0.38))
	var t2 := float(c.get("t2", 0.55))
	var rt := float(c.get("rt", rm * 0.13))
	if t < 0.08:
		return lerpf(r0, r0 * 1.1, t / 0.08)
	if t < t1:
		return lerpf(r0 * 1.1, rm, (t - 0.08) / (t1 - 0.08))
	if t < t2:
		return rm
	return lerpf(rm, rt, pow((t - t2) / (1.0 - t2), 1.1))


## Centreline at arc length s from the nose. Ground part (s >= sn): sidewinder wave blended into a coil spiral;
## the reared part integrates up from the ground part: angle th at its base, hang at the head (smoothstep from bend).
static func centre(s: float, a: Dictionary, c: Dictionary) -> Vector3:
	var L := float(c["len"])
	var SN := _g(a, c, "sn", 2.0)
	var off: Vector3 = a.get("off", c.get("off", Vector3.ZERO))
	var ph := float(a.get("ph", 0.0))
	var wav := float(a.get("wav", 0.6))
	var wl := _g(a, c, "wl", 5.5)
	var coil := float(a.get("coil", 0.0))
	var sg := maxf(s, SN)
	var r := radius(sg, c)
	var g := sg - SN
	var zb := (r * 0.85 + 0.08) * (1.0 - 0.3 * float(a.get("sag", 0.0)))   # sag (EMP / death): settles onto the belly plates
	var p := Vector3(-g, wav * sin(TAU * g / wl + ph) - wav * sin(ph), zb)
	if coil > 0.0:
		var ra := _g(a, c, "cr0", 2.3)
		var rb := _g(a, c, "cr1", 1.3)
		var sx := _g(a, c, "csx", 1.0)
		var cd := _g(a, c, "cdir", 1.0)
		var R := lerpf(ra, rb, clampf(g / (L - SN), 0.0, 1.0))
		var phi := g / maxf(0.3, (ra + rb) * 0.5)
		var zc := maxf(zb, zb + _g(a, c, "ch0", 0.0) + _g(a, c, "crise", 0.3) * phi / TAU)
		var sp := Vector3(cd * (-ra + cos(phi) * R) * sx, -sin(phi) * R, zc)
		p = p.lerp(sp, coil)
	if s >= SN:
		return p + off
	var th := float(a.get("th", lerpf(0.5, 1.4, float(a.get("raise", 0.8)))))
	var hang := float(a.get("hang", -0.08))
	var b0 := float(a.get("bend", 0.42))
	var yw := float(a.get("nyaw", 0.0))
	var u := 0.0
	var q := p
	while u < SN - s - 0.001:
		var du := minf(0.05, SN - s - u)
		var f := (u + du * 0.5) / SN
		var ang := lerpf(th, hang, smoothstep(b0, 1.0, f))
		var swy := float(a.get("sway", 0.0)) * sin(TAU * 0.8 * f)
		q += Vector3(cos(ang) * cos(yw), cos(ang) * sin(yw) + swy, sin(ang)).normalized() * du
		u += du
	return q + off


static func frame_at(s: float, a: Dictionary, c: Dictionary) -> Array:   # [point, tangent toward the nose, side, up]
	var L := float(c["len"])
	var p := centre(s, a, c)
	var t := (centre(maxf(s - 0.06, 0.0), a, c) - centre(minf(s + 0.06, L), a, c)).normalized()
	var side := t.cross(Vector3(0, 0, 1))
	if side.length() < 0.05:
		var yw := float(a.get("nyaw", 0.0))
		side = Vector3(sin(yw), -cos(yw), 0)
	side = side.normalized()
	var up := side.cross(t).normalized()
	return [p, t, side, up]


## The hull: dark spine core, twisted cable musculature, glowing venom conduits on both flanks, rings of angular
## blade-plates (tips swept back) over the top and flanks, belly plates, dorsal blade fins, blade stinger tail.
static func hull(S: Array, T: Dictionary, a: Dictionary, c: Dictionary) -> void:
	var L := float(c["len"])
	var SN := _g(a, c, "sn", 2.0)
	var kk: Array = K.rp(K.ALLOY_K)
	var al: Array = K.rp(K.ALLOY)
	var brz: Array = K.rp(K.BRONZE)
	var cab: Array = K.rp(K.CABLE)
	var glow := float(a.get("glow", 0.5))
	var vg: Array = K.rp(gc(glow, K.ACID, K.ACID_D))
	var s0 := float(c.get("hull_s0", 0.0))   # where the plated hull starts (the head covers the nose)
	var core: Array = []
	var cr: Array = []
	for i in 41:
		var s := lerpf(s0, L, i / 40.0)
		core.append(centre(s, a, c))
		cr.append(Vector2(radius(s, c), radius(s, c)) * 0.62)
	core.reverse()
	cr.reverse()
	var pt := M.part(S, 1)
	K.tube(pt, T, core, cr, Vector3(0, 0, 1), func(_t, _a): return kk, 10, 2)
	for ci in int(c.get("cables", 5)):
		var cn: Array = []
		var crr: Array = []
		for i in 33:
			var s := lerpf(s0, L * 0.97, 1.0 - i / 32.0)
			var f := frame_at(s, a, c)
			var an := TAU * ci / float(c.get("cables", 5)) + s * 1.3 / float(c.get("twist_k", 1.0))
			var rr := radius(s, c)
			cn.append((f[0] as Vector3) + (f[2] as Vector3) * sin(an) * rr * 0.72 + (f[3] as Vector3) * cos(an) * rr * 0.72)
			crr.append(Vector2(rr * 0.2, rr * 0.2))
		K.tube(pt, T, cn, crr, Vector3(0, 0, 1), func(_t, _a): return cab, 6, 1)
	for sd: float in [-1.0, 1.0]:   # venom conduits
		var vn: Array = []
		var vr: Array = []
		for i in 30:
			var s := lerpf(s0 + L * 0.07, L * 0.8, i / 29.0)
			var f := frame_at(s, a, c)
			var rr := radius(s, c)
			vn.append((f[0] as Vector3) + (f[2] as Vector3) * sd * rr * 0.86 + (f[3] as Vector3) * rr * 0.05)
			vr.append(Vector2(0.05, 0.05) * float(c.get("vk", 1.0)))
		K.tube(pt, T, vn, vr, Vector3(0, 0, 1), func(_t, _a): return vg, 5, 1, {"glass": true})
	var ap := M.part(S, 1, 0.02)
	var nseg := int(c.get("nseg", 24))
	var pw := float(c.get("plate_w", 0.62))
	var fin0 := float(c.get("fin0", SN - 0.5))
	var fin1 := float(c.get("fin1", L - 2.0))
	var fink := _g(a, c, "fin_k", 1.0)
	var tm := int(c.get("team_every", 4))
	for i in range(1, nseg):
		var s := lerpf(s0, L, i / float(nseg))
		var f := frame_at(s, a, c)
		var rr := radius(s, c)
		var pl := rr * 0.95 + 0.12 * float(c.get("plate_l", 1.0))
		for j in 7:
			var an := lerpf(-1.65, 1.65, j / 6.0)
			var nrm: Vector3 = (f[2] as Vector3) * sin(an) + (f[3] as Vector3) * cos(an)
			var cc: Vector3 = (f[0] as Vector3) + nrm * rr * 0.98
			var team := i % tm == 2 and (j == 3 or (bool(c.get("team_w1", false)) and not K.HD and (j == 2 or j == 4)))   # M4: team band widened at 1x only (c.team_w1) so it reads at game size
			var ramp: Array = K.rp(K.CLOTH) if team else (brz if (j == 3 and i % tm == 0) else (al if (i + j) % 3 == 0 else kk))
			H.shard_n(ap, T, cc, nrm, -(f[1] as Vector3), H.blade(rr * pw, pl, 0.6, i * 11 + j), 0.04 + rr * 0.05, ramp, {"team": team})
		for j in 3:   # belly plates
			var an := PI + lerpf(-0.5, 0.5, j / 2.0)
			var nrm: Vector3 = (f[2] as Vector3) * sin(an) + (f[3] as Vector3) * cos(an)
			H.shard_n(ap, T, (f[0] as Vector3) + nrm * rr * 0.9, nrm, -(f[1] as Vector3), H.blade(rr * 0.6, pl * 0.8, 0.0, 500 + i * 3 + j), 0.04, kk)
		if i % 2 == 0 and s > fin0 and s < fin1:   # dorsal blade fins
			var top: Vector3 = (f[0] as Vector3) + (f[3] as Vector3) * (rr + 0.08)
			H.shard_n(ap, T, top + (f[3] as Vector3) * 0.15 * fink, f[2], (f[3] as Vector3) * 0.4 - (f[1] as Vector3), H.blade(0.07 * fink, (0.45 + 0.25 * rr) * fink, 0.8, 700 + i), 0.04,
				brz if i % 4 == 0 else kk)
	var ft := frame_at(L - 0.1, a, c)   # blade stinger tail
	var sl := float(c.get("sting", 1.3))
	H.shard_n(ap, T, (ft[0] as Vector3) - (ft[1] as Vector3) * sl * 0.38, ft[3], -(ft[1] as Vector3), H.blade(sl * 0.23, sl, 0.8, 990), 0.06, brz)


## Mind core: armoured hump plates over the back at arc length s; the coiled brain glows only through slits under
## bronze vent fins. k scales it. blaze 0..1 brightens the slits (signature states).
static func core_hump(S: Array, T: Dictionary, a: Dictionary, c: Dictionary, s: float, k: float) -> void:
	var fc := frame_at(s, a, c)
	var cp := M.part(S, 1, 0.03)
	var f1: Vector3 = fc[1]
	var f2: Vector3 = fc[2]
	var f3: Vector3 = fc[3]
	var cb: Vector3 = (fc[0] as Vector3) + f3 * radius(s, c) * 0.9
	var kk: Array = K.rp(K.ALLOY_K)
	for i in 3:
		var cc: Vector3 = cb + f1 * (0.55 - 0.55 * i) * k + f3 * (0.38 - 0.06 * i) * k
		H.shard_n(cp, T, cc, f3 + f1 * 0.15, -f1, H.blade(1.2 * k, 0.9 * k, 0.3, 900 + i), 0.2 * k, kk if i != 1 else K.rp(K.ALLOY))
	var cg: Color = gc(float(a.get("glow", 0.5)), K.ACID, K.ACID_D, 0.2)
	for sd: float in [-1.0, 1.0]:
		for i in 4:
			var cc: Vector3 = cb + f1 * (0.7 - 0.45 * i) * k + f2 * sd * 0.6 * k + f3 * 0.12 * k
			var q := [cc - f1 * 0.19 * k, cc + f1 * 0.15 * k + f3 * 0.02 * k, cc + f1 * 0.19 * k + f3 * 0.09 * k, cc - f1 * 0.15 * k + f3 * 0.07 * k]
			M.face(cp, T, q, cc - f2 * sd, K.rp(cg), {"glass": true, "edge": false})
			M.face(cp, T, q, cc + f2 * sd * 2.0, K.rp(cg), {"glass": true, "edge": false})
			H.shard_n(cp, T, cc + f3 * 0.3 * k + f2 * sd * 0.12 * k, f2 * sd * 0.3 + f3, -f1, H.blade(0.1 * k, 0.5 * k, 0.0, 950 + i), 0.03, K.rp(K.BRONZE))


## Head frame from the nose tangent: hdir (pitch from the neck + aim), horizontal side hs, up hu.
static func head_frame(a: Dictionary, c: Dictionary) -> Dictionary:
	var fh := frame_at(0.0, a, c)
	var t: Vector3 = fh[1]
	var yw := float(a.get("nyaw", 0.0))
	var fwd := Vector3(cos(yw), sin(yw), 0)
	var pitch := atan2(t.z, Vector2(t.x, t.y).length()) + float(a.get("aim", -0.06))
	var hdir := (fwd * cos(pitch) + Vector3(0, 0, 1) * sin(pitch)).normalized()
	var hs := Vector3(fwd.y, -fwd.x, 0)
	var hu := hs.cross(hdir).normalized()
	return {"h0": fh[0], "hdir": hdir, "hs": hs, "hu": hu}


## Jaw-gun head (Lancer vocabulary) scaled by c.hk: long armoured split skull, swept brow blades, twin slit sensors
## per side, optional fang cannons (c.cannons), lower jaw on a hinge over a throat emitter. Optional for the Strider:
## c.prow (length of a two-fang blade prow, a.fang opens the scissor) and c.lance (pulse-lance barrel under the skull).
static func head(S: Array, T: Dictionary, a: Dictionary, c: Dictionary) -> Dictionary:
	var hk := float(c.get("hk", 1.0))
	var kk: Array = K.rp(K.ALLOY_K)
	var al: Array = K.rp(K.ALLOY)
	var brz: Array = K.rp(K.BRONZE)
	var glow := float(a.get("glow", 0.5))
	var hf := head_frame(a, c)
	var h0: Vector3 = hf.h0
	var hdir: Vector3 = hf.hdir
	var hs: Vector3 = hf.hs
	var hu: Vector3 = hf.hu
	var hp := M.part(S, 1, 0.06)
	var jaw := float(a.get("jaw", 0.0))
	K.tube(hp, T, [h0 - hdir * 0.4 * hk, h0 + hdir * 0.3 * hk], [Vector2(0.5, 0.42) * hk, Vector2(0.46, 0.36) * hk], hu, func(_t, _a): return kk, 8, 1)
	H.shard_n(hp, T, h0 + hdir * 0.6 * hk + hu * 0.34 * hk, hu + hdir * 0.08, hdir, H.blade(0.78 * hk, 1.9 * hk, 0.4, 1001), 0.16 * hk, al)
	H.shard_n(hp, T, h0 + hdir * 0.1 * hk + hu * 0.42 * hk, hu, -hdir, H.blade(0.6 * hk, 1.2 * hk, 0.6, 1002), 0.12 * hk, kk)
	for sd: float in [-1.0, 1.0]:
		H.shard_n(hp, T, h0 + (hdir * 0.55 + hs * sd * 0.4 + hu * 0.12) * hk, hs * sd + hu * 0.4, hdir, H.blade(0.4 * hk, 1.6 * hk, 0.5, 1010 + int(sd)), 0.1 * hk, kk)
		H.shard_n(hp, T, h0 + (-hdir * 0.15 + hs * sd * 0.46 + hu * 0.34) * hk, hs * sd + hu, -hdir + hs * sd * 0.3, H.blade(0.22 * hk, 0.9 * hk, 0.9, 1020 + int(sd)), 0.06 * hk, brz)
		for e in 2:   # twin slit sensors per side (never one eye)
			var e0: Vector3 = h0 + (hdir * (0.85 - 0.3 * e) + hs * sd * 0.47 + hu * (0.2 - 0.04 * e)) * hk
			var sk := maxf(hk, 0.75)
			M.dpoly(hp, T, [e0 + hdir * 0.13 * sk, e0 + hu * 0.03 * sk, e0 - hdir * 0.11 * sk, e0 - hu * 0.03 * sk], gc(glow, K.ACID, K.ACID_D, 0.2), hs * sd)
		if bool(c.get("brow_slits", false)):
			var e1: Vector3 = h0 + (hdir * 1.05 + hs * sd * 0.3 + hu * 0.3) * hk
			var en: Vector3 = (hdir + hs * sd * 0.6 + hu * 0.3).normalized()
			var ea: Vector3 = (hs * sd * 0.8 - hdir * 0.5).normalized() * 0.16
			var eb: Vector3 = hu * 0.035
			M.dpoly(hp, T, [e1 + ea, e1 + eb, e1 - ea * 0.8 - hu * 0.02, e1 - eb], gc(glow, K.ACID, K.ACID_D, 0.2), en)
		if bool(c.get("cannons", true)):
			var b0: Vector3 = h0 + (-hdir * 0.1 + hs * sd * 0.52 - hu * 0.12) * hk
			var b1: Vector3 = b0 + (hdir * 1.85 - hu * 0.1) * hk
			K.tube(hp, T, [b0, b1], [Vector2(0.1, 0.1) * hk, Vector2(0.085, 0.085) * hk], hu, func(t, _a): return brz if fposmod(t * 5.0, 1.0) < 0.15 else kk, 8, 2)
			H.spike(hp, T, b1 + (-hdir * 0.45 + hu * 0.05) * hk, b1 + (hdir * 0.35 - hu * 0.32) * hk, 0.13 * hk, K.rp(K.BRONZE_L))
			K.blob(hp, T, b1 + hdir * 0.02 * hk, Vector3(0.06, 0.07, 0.07) * hk, K.rp(gc(glow, K.ACID, K.ACID_D, 0.2)), 0.0, 0.0, 0.0, 6)
	var hinge: Vector3 = h0 - (hdir * 0.1 + hu * 0.2) * hk
	var jd: Vector3 = (hdir * cos(0.75 * jaw) - hu * sin(0.75 * jaw)).normalized()
	var ju := jd.cross(hs).normalized() * -1.0
	H.shard_n(hp, T, hinge + (jd * 0.85 - ju * 0.06) * hk, -ju, jd, H.blade(0.62 * hk, 1.7 * hk, 0.5, 1030), 0.14 * hk, kk)
	for i in 5:   # jaw teeth: blade rows
		var tb: Vector3 = hinge + (jd * (0.6 + 0.22 * i) + ju * 0.05) * hk
		for sd: float in [-1.0, 1.0]:
			H.spike(hp, T, tb + hs * sd * 0.2 * hk, tb + (hs * sd * 0.18 + ju * 0.22) * hk, 0.04 * hk, K.rp(K.FANG))
	var tg: Vector3 = h0 + (hdir * 0.35 - hu * 0.08) * hk
	if jaw > 0.25:
		K.tube(hp, T, [tg - hdir * 0.1 * hk, tg + hdir * 0.08 * hk], [Vector2(0.3, 0.26) * hk, Vector2(0.28, 0.24) * hk], hdir.cross(hs), func(_t, _a): return K.rp(K.BRONZE_L), 10, 1)   # the throat glows only with the jaw open: closed, a head-on view must never read as one eye
		K.blob(hp, T, tg + hdir * 0.1 * hk, Vector3(0.12, 0.22, 0.2) * hk * (0.6 + 0.6 * maxf(glow, jaw)), K.rp(K.CRYSTAL), 0.0, 0.0, 0.0, 8)

	var out := {"h0": h0, "hdir": hdir, "hs": hs, "hu": hu, "tg": tg, "muzzle": tg + hdir * 0.15 * hk}
	# ---- two-fang blade prow (Strider): a hooked blade from each jaw corner, scissor-opening with a.fang
	var prow := float(c.get("prow", 0.0))
	if prow > 0.0:
		var fo := float(a.get("fang", 0.0))
		for sd: float in [-1.0, 1.0]:
			var root: Vector3 = h0 + (hdir * 0.55 + hs * sd * 0.5 - hu * 0.12) * hk
			# M5 fix (f1, review rev-a: the splayed prow read as two clawed legs): closed, the fangs point forward and
			# meet in a scissor beak; a.fang (blade_cut only) opens the scissor SIDEWAYS in the head plane, never down
			var d1: Vector3 = (hdir + hs * sd * (0.04 + 0.6 * fo)).normalized()
			var m1: Vector3 = root + d1 * prow * 0.62
			var d2: Vector3 = (hdir - hs * sd * (0.4 - 0.25 * fo)).normalized()
			var nr: Vector3 = (hs * sd - d1 * d1.dot(hs * sd)).normalized()
			H.shard_n(hp, T, root.lerp(m1, 0.5), nr, d1, H.blade(0.26 * prow, prow * 0.62, 0.9, 1200 + int(sd)), 0.05, kk)
			var nr2: Vector3 = (hs * sd - d2 * d2.dot(hs * sd)).normalized()
			H.shard_n(hp, T, m1 + d2 * prow * 0.2, nr2, d2, H.blade(0.2 * prow, prow * 0.42, 0.6, 1210 + int(sd)), 0.04, brz)
			H.spike(hp, T, root + d1 * prow * 0.1 - hs * sd * 0.03, m1 + d2 * prow * 0.42 - hs * sd * 0.02, 0.035, K.rp(K.BRONZE_L))   # bronze cutting edge
			M.dline(hp, T, root + d1 * prow * 0.15 - hu * 0.02, m1 - hu * 0.02, gc(glow, K.ACID if fo > 0.3 else K.ACID_D, K.ACID_D, 0.2), nr)   # venom groove
			out["fang" + ("r" if sd > 0.0 else "l")] = m1 + d2 * prow * 0.42
	# ---- pulse lance (Strider): ringed barrel under the skull, between the fangs
	var lance := float(c.get("lance", 0.0))
	if lance > 0.0:
		var ext := float(a.get("lance_ext", 0.0))
		var l0: Vector3 = h0 - (hu * 0.3 + hdir * 0.1) * hk
		var l1: Vector3 = l0 + hdir * (lance + 0.6 * ext)
		K.tube(hp, T, [l0, l0.lerp(l1, 0.5), l1], [Vector2(0.09, 0.09), Vector2(0.075, 0.075), Vector2(0.06, 0.06)], hu,
			func(t, _a): return brz if fposmod(t * 6.0, 1.0) < 0.22 else kk, 8, 2)
		for i in 3:   # bronze fin vanes round the barrel
			var vc: Vector3 = l0.lerp(l1, 0.35 + 0.2 * i)
			for sd: float in [-1.0, 1.0]:
				H.shard_n(hp, T, vc + hs * sd * 0.09, hu, hdir, H.blade(0.12, 0.32, 0.4, 1300 + i * 2 + int(sd)), 0.025, brz)
		H.spike(hp, T, l1 - hdir * 0.05, l1 + hdir * 0.35, 0.07, K.rp(K.BRONZE_L))
		if float(a.get("beam", 0.0)) > 0.0 and K.FX:
			K.blob(hp, T, l1 + hdir * 0.02, Vector3(0.07, 0.08, 0.08) * (0.8 + 0.8 * glow), K.rp(K.ACID), 0.0, 0.0, 0.0, 6)
		out["lance"] = l1 + hdir * 0.05
	return out


## Blade hood: fans of jagged blades from the neck behind the head. Folded they lie down the neck; flared they spread
## into a shield round the head. c: hood_n (blades in the outer row), hood_l (length scale), hood_s0 / hood_s1
## (neck range), hood_b0 / hood_b1 (spread angles), hood_layers. a.tilt bends the fan toward the head direction
## (skyward crown when the head aims up).
static func hood(S: Array, T: Dictionary, a: Dictionary, c: Dictionary, hd: Dictionary) -> void:
	var flare := float(a.get("flare", 0.3))
	var tilt := float(a.get("tilt", 0.0))
	var hdir: Vector3 = hd.hdir
	var hs: Vector3 = hd.hs
	var hu: Vector3 = hd.hu
	var hdp := M.part(S, 1, -0.02)
	var nb0 := int(c.get("hood_n", 6))
	var hl := float(c.get("hood_l", 1.0))
	var s0 := float(c.get("hood_s0", 1.0))
	var s1 := float(c.get("hood_s1", 2.9))
	var b0 := float(c.get("hood_b0", 0.75))
	var b1 := float(c.get("hood_b1", -0.85))
	var al: Array = K.rp(K.ALLOY)
	var kk: Array = K.rp(K.ALLOY_K)
	for sd: float in [-1.0, 1.0]:
		for layer in int(c.get("hood_layers", 2)):
			var nb := nb0 if layer == 0 else nb0 - 1
			for i in nb:
				var u := (float(i) + 0.5 * layer) / float(nb0 - 1)
				var s := lerpf(s0, s1, u)
				var f := frame_at(s, a, c)
				var beta := lerpf(b0, b1, u)
				var latv: Vector3 = hs * -sd
				var lat: Vector3 = (latv * cos(beta) + hu * sin(beta)).normalized()
				lat = (lat + hdir * tilt).normalized()
				var folded: Vector3 = (-(f[1] as Vector3) * 0.9 + latv * 0.3 - hu * 0.3).normalized()
				var dirb: Vector3 = folded.lerp(lat, clampf(flare * 1.1, 0.0, 1.0)).normalized()
				var ln: float = lerpf(1.2, 2.5, sin(PI * clampf(u * 0.9 + 0.1, 0.0, 1.0))) * (1.0 if layer == 0 else 0.7) * hl
				var root: Vector3 = (f[0] as Vector3) - hdir * 0.25 * hl + latv * radius(s, c) * 0.5
				var tipz: float = root.z + dirb.z * ln
				if tipz < 0.15:   # ground guard: a folded blade never cuts into the ground
					dirb = (dirb + Vector3(0, 0, (0.15 - tipz) / ln)).normalized()
				var cc: Vector3 = root + dirb * ln * 0.5
				var nrm: Vector3 = (hdir - hdir.dot(dirb) * dirb)
				if nrm.length() < 0.05:
					nrm = hu
				nrm = nrm.normalized()
				cc += -hdir * 0.08 * layer * hl
				var team := layer == 0 and i == nb - 1
				H.shard_n(hdp, T, cc, nrm, dirb, H.blade((0.8 if layer == 0 else 0.6) * hl, ln, 0.9, 1100 + layer * 20 + i + int(sd) * 50), 0.08 * hl,
					K.rp(K.CLOTH) if team else (al if layer == 0 else kk), {"team": team})
				if flare > 0.15 and float(a.get("glow", 0.5)) > 0.12:
					M.dline(hdp, T, cc - dirb * ln * 0.35 - nrm * 0.07, cc + dirb * ln * 0.4 - nrm * 0.07, K.ACID if flare > 0.6 else K.ACID_D, -nrm)


## Venom-light beam (glass), optional pulse rings along it.
static func beam(S: Array, T: Dictionary, p0: Vector3, dir: Vector3, L: float, w: float, pulses := 0) -> void:
	if not K.FX:   # effect: skipped on the body pass of the sprite sheet tool
		return
	var bp := M.part(S, 1, 0.1)
	var p1 := p0 + dir * L
	var up := Vector3(0, 0, 1) if absf(dir.z) < 0.9 else Vector3(1, 0, 0)
	K.tube(bp, T, [p0, p0.lerp(p1, 0.5), p1], [Vector2(w, w), Vector2(w, w) * 0.8, Vector2(w, w) * 0.55], up, func(_t, _a): return K.rp(K.CRYSTAL), 8, 2, {"glass": true})
	K.blob(bp, T, p0 + dir * 0.1, Vector3(w, w, w) * 2.0, K.rp(K.ACID), 0.0, 0.0, 0.0, 8)
	for i in pulses:   # pulse shock rings: thin jagged hoops of venom light round the beam
		var pc := p0 + dir * L * (0.15 + 0.8 * i / float(maxi(pulses, 1)))
		var rw := w * (4.5 - 2.0 * i / float(maxi(pulses, 1)))
		var e1 := dir.cross(up).normalized()
		var e2 := e1.cross(dir).normalized()
		var ring: Array = []
		var rr: Array = []
		for j in 13:
			var a0 := TAU * j / 12.0
			ring.append(pc + (e1 * cos(a0) + e2 * sin(a0)) * rw * (1.0 if j % 2 == 0 else 0.8))
			rr.append(Vector2(0.03, 0.03))
		K.tube(bp, T, ring, rr, dir, func(_t, _a): return K.rp(K.ACID), 5, 1, {"glass": true})


## Flak bolt: a glowing blade-dart with a fading venom trail.
static func bolt(S: Array, T: Dictionary, p: Vector3, dir: Vector3, L: float) -> void:
	if not K.FX:   # effect: skipped on the body pass of the sprite sheet tool
		return
	var bp := M.part(S, 1, 0.1)
	var sd := dir.cross(Vector3(1, 0, 0)).normalized()
	H.shard_n(bp, T, p, sd, dir, H.blade(0.32, L * 0.7, 0.8, 3100), 0.05, K.rp(K.ACID), {"glass": true})
	H.shard_n(bp, T, p, dir.cross(sd), dir, H.blade(0.22, L * 0.55, 0.8, 3110), 0.05, K.rp(K.CRYSTAL), {"glass": true})
	K.tube(bp, T, [p - dir * L * 0.3, p - dir * L * 1.6], [Vector2(0.06, 0.06), Vector2(0.01, 0.01)], sd, func(_t, _a): return K.rp(K.ACID_D), 5, 1, {"glass": true})


## Flak burst: a star of jagged glowing shards round a small hot core.
static func burst(S: Array, T: Dictionary, p: Vector3, r: float, seed: int) -> void:
	if not K.FX:   # effect: skipped on the body pass of the sprite sheet tool
		return
	var bp := M.part(S, 1, 0.1)
	K.blob(bp, T, p, Vector3(r, r, r) * 0.16, K.rp(K.CRYSTAL), 0.0, 0.0, 0.0, 6)
	for i in 14:
		var th := TAU * H.rnd(seed + i)
		var ph := acos(1.0 - 2.0 * H.rnd(seed + 40 + i))
		var d := Vector3(sin(ph) * cos(th), sin(ph) * sin(th), cos(ph))
		var ln := r * (0.6 + 0.5 * H.rnd(seed + 80 + i))
		var nn := d.cross(Vector3(0.3, 0.5, 0.8)).normalized()
		H.shard_n(bp, T, p + d * ln * 0.55, nn, d, H.blade(0.16 * r, ln, 0.8, seed + 120 + i), 0.02, K.rp(K.ACID if i % 3 else K.CRYSTAL), {"glass": true})


## Phase afterimage: the hull's top blade-plates repeated at off as thin glowing glass plates, thinning out
## (dissolving) as k drops. (Decal lines only draw on surfaces in the concept renderer, so the ghost is thin glass.)
static func ghost(S: Array, T: Dictionary, a: Dictionary, c: Dictionary, off: Vector3, k: float) -> void:
	if not K.FX:   # effect: skipped on the body pass of the sprite sheet tool
		return
	var gp := M.part(S, 1, -0.05)
	var L := float(c["len"])
	var ramp: Array = K.rp(K.CRYSTAL if k > 0.8 else K.ACID)
	var nseg := int(c.get("nseg", 24))
	for i in range(1, nseg):
		var s := L * i / float(nseg)
		var f := frame_at(s, a, c)
		var rr := radius(s, c)
		for j in 5:
			if H.rnd(i * 7 + j * 3 + int(k * 10.0)) > 0.3 + 0.6 * k:
				continue
			var an := lerpf(-1.3, 1.3, j / 4.0)
			var nrm: Vector3 = (f[2] as Vector3) * sin(an) + (f[3] as Vector3) * cos(an)
			var cc: Vector3 = (f[0] as Vector3) + off + nrm * rr * 0.9
			H.shard_n(gp, T, cc, nrm, -(f[1] as Vector3), H.blade(rr * 0.55, rr * 0.9 + 0.1, 0.6, i * 11 + j), 0.01, ramp, {"glass": true})


## M4 sprites: EMP sparks (effect): short kinked bright streaks jumping off the plates. a.spark 0..1, a.sseed.
static func sparks(S: Array, T: Dictionary, a: Dictionary, c: Dictionary) -> void:
	var spk := float(a.get("spark", 0.0))
	if spk <= 0.0 or not K.FX:
		return
	var L := float(c["len"])
	var sp := M.part(S, 1, 0.12)
	var sd0 := int(a.get("sseed", 0)) * 37
	var sk := float(c.get("spark_k", 1.0))
	for i in int(4 + 8 * spk):
		var s := L * (0.05 + 0.75 * H.rnd(sd0 + i))
		var f := frame_at(s, a, c)
		var an := lerpf(-1.6, 1.6, H.rnd(sd0 + 50 + i))
		var nrm: Vector3 = (f[2] as Vector3) * sin(an) + (f[3] as Vector3) * cos(an)
		var p0: Vector3 = (f[0] as Vector3) + nrm * radius(s, c) * 1.15
		var d: Vector3 = (nrm + Vector3(H.rnd(sd0 + 90 + i) - 0.5, H.rnd(sd0 + 130 + i) - 0.5, 0.3)).normalized()
		var p1: Vector3 = p0 + d * (0.35 + 0.4 * H.rnd(sd0 + 170 + i)) * sk
		var kink: Vector3 = p0.lerp(p1, 0.5) + (f[1] as Vector3) * 0.15 * sk
		H.spike(sp, T, p0, kink, 0.07 * sk, K.rp(K.CRYSTAL if i % 2 else K.ACID))
		H.spike(sp, T, kink, p1, 0.06 * sk, K.rp(K.ACID))


## M4 sprites: merge a pose over a base, and lerp two poses (numbers lerp, everything else takes q's value).
static func over(base: Dictionary, q: Dictionary) -> Dictionary:
	var o := base.duplicate()
	o.merge(q, true)
	return o


static func mix(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
	var o := p.duplicate()
	for k in q:
		var v = q[k]
		if (v is float or v is int) and (p.get(k, 0.0) is float or p.get(k, 0.0) is int):
			o[k] = lerpf(float(p.get(k, v)), float(v), t)
		elif v is Vector3 and p.get(k) is Vector3:
			o[k] = (p[k] as Vector3).lerp(v, t)
		else:
			o[k] = v
	return o
