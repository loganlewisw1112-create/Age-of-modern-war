extends RefCounted
## G18 Vhessar v2, M8: WAR ZIGGURAT (ai_ziggurat), AI 4-legged walking fortress, 16-18 m (builder b8). Owner M8 interview
## (SPEC_v2 "M8 interview"): AQ1 grounded military mech style, super-advanced, carved serpent sigils, glowing runes, rivets
## and panels, glowing sensor arrays, missiles and plasma cannons; AQ2 black-green + bronze, green glow; AQ3 armoured
## lattice core glimpsed, flaring on attacks; AQ7 "a, b, can act as mobile field command center and small 5 unit
## garrision for vhessar warriors": walking fortress (main heavy plasma cannon, missile batteries, side plasma turrets),
## artillery mode (plants its legs for long-range siege fire), mobile field command centre, garrison for 5 warriors.
## Owner 03:32: guns at the rifle_v2 bar (ML.plasma_cannon_v2, ML.missile_rack_v2). ORCH defaults: no tail or cobra
## hood; Vhessar identity from runes, sigils, colour, sensor arrays and the lattice.
## Builder defaults (b8): NOT the Machine Mega Walker (grey box body on 4 splayed spider legs with high knees, twin forward
## guns): a stepped black-green ziggurat hull of four riveted terraced tiers with bronze trim, corner buttresses, rune
## pylons and team war-banners, carried on 4 massive armoured column legs (knees out fore and aft, big clawed feet); the
## command deck crowns it with a sensor-array band and an antenna mast array; the core glows in the third tier's face.
## Vehicle contract (g18_vh2_sheet.gd: NAME, SIZE_M, CELL, PIV, sets(), build(S, T, a); effects gated by K.FX).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_ai_lib.gd")
const ML = preload("res://tools/art/g18_vh2_mech_lib.gd")

const NAME := "War Ziggurat"
const SIZE_M := 17.0
const CELL := Vector2i(340, 330)
const PIV := Vector2(170, 250)
const SPRITE_CANVAS := Vector2i(260, 250)
const HZ := 7.2      # hull underside height standing
const SPW := {"h": 2.8, "bulk": 1.05, "hood_w": 1.3, "hood_h": 0.75, "tail": 1.1, "bands": 6.0, "head_k": 1.3}
## tiers: [z0, z1, bottom half-extent (x, y), top half-extent (x, y), panel columns]
const TIERS := [[0.0, 2.6, Vector2(4.4, 3.9), Vector2(3.9, 3.4), 3], [2.6, 4.6, Vector2(3.4, 3.0), Vector2(3.0, 2.6), 3],
	[4.6, 6.2, Vector2(2.5, 2.2), Vector2(2.15, 1.85), 3], [6.2, 7.3, Vector2(1.5, 1.3), Vector2(1.15, 1.0), 2]]
const RAMP := 2.6    # ramp leaf length; a second leaf telescopes out to 2 x RAMP


## a keys: glow pulse flare bob yaw pitch roll; ph stride (walk); dep 0..1 (siege deploy: legs spread and plant, piles
## down, hull drops); gar 0..1 (garrison: hull kneels) hatch 0..1 (ramp) march 0..1 (warriors out); elev (main gun
## elevation, rad) charge shot recoil (main gun); racks 0..1 msl 0..1 (missile batteries); ty tp tfire (side turrets);
## hit (dust rings at the feet), sag fall flick spark sseed.
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var glow := float(a.get("glow", 0.75))
	var flare := float(a.get("flare", 0.0))
	var dep := float(a.get("dep", 0.0))
	var gar := float(a.get("gar", 0.0))
	var sag := float(a.get("sag", 0.0))
	var fall := float(a.get("fall", 0.0))
	var spread := maxf(dep, gar)
	var hz := HZ - 2.6 * spread - 1.6 * gar - 0.7 * sag + float(a.get("bob", 0.0))
	hz = lerpf(hz, 2.4, fall)
	var Tz := M.sub(T, Vector3(0, 0, hz), float(a.get("yaw", 0.0)), float(a.get("pitch", 0.0)) - 0.04 * sag + 0.1 * fall, float(a.get("roll", 0.0)) + 0.14 * fall)
	_legs(S, T, Tz, a, glow, spread, fall)
	for i in 4:
		_tier(S, Tz, i, TIERS[i], glow, flare)
	_crown(S, Tz, a, glow, flare, fall)
	_weapons(S, Tz, a, glow, flare)
	_garrison(S, T, Tz, a, glow, hz)
	_fx(S, T, Tz, a, spread)
	return {"focus": M.wm(Tz, Vector3(0.2, 0, 8.3))}


## ---- legs (rule 3): 4 massive armoured column legs (ML.leg "plant"), knees out fore and aft, clawed 4-toe feet, team
## thigh plates, sigils; hip sockets with hanging armour skirts. Siege deploy: feet spread, bronze anchor piles drive
## through the feet into the ground and hydraulic brace struts lock from the hull corners to the feet.
static func _legs(S: Array, Tg: Dictionary, Tz: Dictionary, a: Dictionary, glow: float, spread: float, fall: float) -> void:
	var stride := float(a.get("stride", 0.0))
	var ph := float(a.get("ph", 0.0))
	var offs: Array = [0.0, 0.5, 0.75, 0.25]
	var k := 0
	var pt := M.part(S, 1, 0.02)
	for sx: float in [1.0, -1.0]:
		for sy: float in [1.0, -1.0]:
			var hl := Vector3(sx * 3.3, sy * 2.9, 0.2)
			var hip: Vector3 = ML.sub_fwd(Tz, hl)
			var ft := Vector3(sx * lerpf(4.7, 6.3, spread), sy * lerpf(4.4, 5.9, spread), 0.0)
			if stride > 0.0:
				var off: float = offs[k]
				var g := K.gait(ph + off, stride, 0.8, 0.75)
				ft += Vector3(g.x, 0.0, g.y)
			if fall > 0.0:
				ft = ft.lerp(Vector3(sx * 6.9, sy * 6.3, 0.0), fall)
			var f := Vector3(sx, sy * 0.3, 0.0).normalized()
			ML.leg(S, Tg, hip, ft, f, 0.95, {"lens": [3.8, 3.7, 0.5], "kind": "plant", "side": sy, "team": true, "glow": glow, "toes": 4, "foot_l": 3.0,
				"sigil": true, "seed": 90 + 10 * k})
			# hip socket + hanging armour skirts
			ML.shell(S, Tz, hl + Vector3(0, 0, 0.5), hl + Vector3(0, 0, -0.55), Vector3(sx, 0, 0), Vector2(1.25, 1.2), Vector2(1.1, 1.05), {"col": K.ALLOY_K})
			for j in 2:
				var nn := Vector3(sx * (0.25 + 0.75 * j), sy * (1.0 - 0.75 * j), -0.25).normalized()
				ML.panel(S, Tz, hl + Vector3(nn.x, nn.y, 0.0) * 1.35 + Vector3(0, 0, -0.55), nn, Vector3(0, 0, -1), 1.5, 1.7, 0.12, {"kind": "fang", "split": 2,
					"rim": 0.05, "rivets": 3, "runes": 2, "glow": glow, "seed": 120 + k * 2 + j, "bias": 0.015})
			if spread > 0.05:
				var sd := Vector3(0, 0, 1).cross(f).normalized()
				for j in 2:
					var pp := ft + f * 0.35 + sd * (j * 2.0 - 1.0) * 0.75
					M.cyl(pt, Tg, pp + Vector3(0, 0, 1.25), Vector3(0, 0, 1), 0.3, 0.35, 6, K.rp(K.BRONZE), {}, PI / 6.0)
					H.spike(pt, Tg, pp + Vector3(0, 0, 2.0 - 0.6 * spread), pp + Vector3(0, 0, 0.9 - 1.6 * spread), 0.2, K.rp(K.BRONZE_L))
				if spread > 0.3:
					ML.piston(S, Tg, ML.sub_fwd(Tz, Vector3(sx * 4.25, sy * 3.75, 0.5)), ft - f * 0.6 + Vector3(0, 0, 1.7), 0.2, {"bias": 0.01})
			k += 1


## ---- one ziggurat tier: frustum body, riveted split panels on all four slopes (sigils on the front, team insets on the
## flanks and back, runes), bronze trim along the top edges, corner buttresses with bronze bands, a lit rune band under
## each top edge, lit louvre vents on the lower flanks. Gaps are left for the mantlet (tier 2), core (tier 3), command
## deck sensors (tier 4) and the garrison ramp (tier 1 back).
static func _tier(S: Array, Tz: Dictionary, i: int, td: Array, glow: float, flare: float) -> void:
	var z0: float = td[0]
	var z1: float = td[1]
	var b0: Vector2 = td[2]
	var b1: Vector2 = td[3]
	var nc: int = td[4]
	var up := Vector3(0, 0, 1)
	var c := Vector3(0, 0, (z0 + z1) * 0.5)
	var pt := M.part(S, 1, 0.0)
	var P0: Array = [Vector3(b0.x, b0.y, z0), Vector3(-b0.x, b0.y, z0), Vector3(-b0.x, -b0.y, z0), Vector3(b0.x, -b0.y, z0)]
	var P1: Array = [Vector3(b1.x, b1.y, z1), Vector3(-b1.x, b1.y, z1), Vector3(-b1.x, -b1.y, z1), Vector3(b1.x, -b1.y, z1)]
	for k in 4:
		var k2 := (k + 1) % 4
		M.face(pt, Tz, [P0[k], P0[k2], P1[k2], P1[k]], c, K.rp(K.ALLOY_K))
	M.face(pt, Tz, P1, c, K.rp(K.ALLOY))
	if i == 0:
		M.face(pt, Tz, P0, c, K.rp(ML.RECESS))
	var FA: Array = [[Vector3(1, 0, 0), Vector3(0, 1, 0), b0.x, b1.x, b0.y, b1.y, "f"], [Vector3(0, 1, 0), Vector3(-1, 0, 0), b0.y, b1.y, b0.x, b1.x, "l"],
		[Vector3(-1, 0, 0), Vector3(0, -1, 0), b0.x, b1.x, b0.y, b1.y, "b"], [Vector3(0, -1, 0), Vector3(1, 0, 0), b0.y, b1.y, b0.x, b1.x, "r"]]
	var gv := clampf(glow + 0.3 * flare, 0.0, 1.0)
	for fa: Array in FA:
		var ax: Vector3 = fa[0]
		var tn: Vector3 = fa[1]
		var d0: float = fa[2]
		var d1: float = fa[3]
		var w0: float = fa[4]
		var w1: float = fa[5]
		var nm: String = fa[6]
		var sv := ax * (d1 - d0) + up * (z1 - z0)
		var sl := sv.length()
		var svn := sv / sl
		var nrm := (ax * (z1 - z0) - up * (d1 - d0)).normalized()
		var mid := ax * (d0 + d1) * 0.5 + up * (z0 + z1) * 0.5
		var hw := (w0 + w1) * 0.5
		var wc := 2.0 * hw / float(nc)
		var mj := -1 if nc % 2 == 0 else int(nc / 2.0)
		if not (i == 3 and nm == "f"):
			for j in nc:
				var mc := j == mj
				if mc and ((nm == "f" and (i == 1 or i == 2)) or (nm == "b" and i == 0)):
					continue
				var team := mc and nm != "f"
				var sig := (nm == "f" and not mc) or (nm != "f" and not mc and i == 1)
				var cc := mid + tn * (-hw + wc * (j + 0.5)) + nrm * 0.03
				ML.panel(S, Tz, cc, nrm, svn, wc * 0.92, sl * 0.86, 0.16, {"kind": "trap", "split": 2, "rim": 0.06, "rivets": 3 if i < 3 else 2, "rr": 0.07,
					"team": team, "team_k": Vector2(0.55, 0.5), "sigil": sig, "sig_k": 0.45, "runes": 0 if (team or sig) else 3, "glow": glow, "seed": 200 + i * 20 + j,
					"bias": 0.01, "lines": 2})
				if (nm == "l" or nm == "r") and not mc and i <= 1:
					ML.vent(S, Tz, cc - svn * sl * 0.22 + nrm * 0.2, nrm, svn, wc * 0.55, sl * 0.3, {"slats": 4, "glow": gv, "open": flare, "bias": 0.03})
		ML.rune_line(S, Tz, mid + svn * sl * 0.44 - tn * hw * 0.85 + nrm * 0.05, mid + svn * sl * 0.44 + tn * hw * 0.85 + nrm * 0.05, nrm, 0.09, gv, 8, 230 + i)
	for k in 4:
		var k2 := (k + 1) % 4
		var p0: Vector3 = P0[k]
		var p1: Vector3 = P1[k]
		ML.shell(S, Tz, P1[k], P1[k2], up, Vector2(0.11, 0.11), Vector2(0.11, 0.11), {"col": K.BRONZE, "bias": 0.02})
		var dg := Vector3(p0.x, p0.y, 0.0).normalized()
		ML.shell(S, Tz, p0 + dg * 0.12 + up * 0.05, p1 + dg * 0.1 - up * 0.05, dg, Vector2(0.34, 0.34), Vector2(0.26, 0.26), {"col": K.ALLOY, "bias": 0.02, "keel": 0.4})
		for t: float in [0.2, 0.8]:
			M.cyl(pt, Tz, p0.lerp(p1, t) + dg * 0.14, (p1 - p0).normalized(), 0.36, 0.06, 6, K.rp(K.BRONZE), {}, PI / 6.0)


## ---- command crown: lattice core in tier 3's face (AQ3), the command deck's sensor band (front 8-lens cluster, side
## and rear 3-lens arrays: never one eye), deck roof sigil plate, antenna/sensor mast array with lit rune tips and a hex
## sensor plate (AQ7 mobile field command centre), four rune pylons on tier 2 and team war-banners front and back.
static func _crown(S: Array, Tz: Dictionary, a: Dictionary, glow: float, flare: float, fall: float) -> void:
	var up := Vector3(0, 0, 1)
	var gg := clampf(glow + 0.25 * flare, 0.0, 1.0)
	var flick := int(a.get("flick", -1))
	ML.core(S, Tz, Vector3(2.42, 0, 5.35), Vector3(1, 0, 0.22), up, 0.48, {"glow": glow, "pulse": float(a.get("pulse", 0.4)), "flare": flare, "flick": flick,
		"crack": fall * 0.7, "seed": 3})
	ML.sensor_array(S, Tz, Vector3(1.42, 0, 6.78), Vector3(1, 0, 0.12), up, 1.35, "cluster", {"glow": gg, "flick": flick})
	for sd: float in [1.0, -1.0]:
		ML.sensor_array(S, Tz, Vector3(0.2, sd * 1.22, 6.78), Vector3(0, sd, 0.15), up, 0.62, "turret", {"glow": gg, "flick": flick})
	ML.sensor_array(S, Tz, Vector3(-1.38, 0, 6.78), Vector3(-1, 0, 0.15), up, 0.62, "turret", {"glow": gg, "flick": flick})
	ML.panel(S, Tz, Vector3(0, 0, 7.36), up, Vector3(1, 0, 0), 1.9, 2.1, 0.1, {"kind": "hex", "rim": 0.05, "rivets": 3, "sigil": true, "sig_k": 0.5, "glow": glow, "bias": 0.01})
	var pt := M.part(S, 1, 0.02)
	var lean := Vector3(-0.25, 0.15, 0.0) * fall
	# main mast
	var m0 := Vector3(-0.25, 0, 7.4)
	var m1 := Vector3(-0.25, 0, 10.32) + lean * 3.0
	ML.shell(S, Tz, m0, m1, Vector3(1, 0, 0), Vector2(0.2, 0.2), Vector2(0.08, 0.08), {"col": K.ALLOY, "keel": 0.0})
	for t: float in [0.15, 0.45, 0.75]:
		M.cyl(pt, Tz, m0.lerp(m1, t), (m1 - m0).normalized(), 0.22 - 0.1 * t, 0.06, 6, K.rp(K.BRONZE), {}, PI / 6.0)
	for j in 2:
		var sp := m0.lerp(m1, 0.55 + 0.25 * j)
		var hw := 0.85 - 0.3 * j
		ML.shell(S, Tz, sp + Vector3(0, hw, 0), sp - Vector3(0, hw, 0), up, Vector2(0.05, 0.05), Vector2(0.05, 0.05), {"col": K.BRONZE})
		for sd: float in [1.0, -1.0]:
			H.spike(pt, Tz, sp + Vector3(0, sd * hw, 0), sp + Vector3(0.1, sd * (hw + 0.3), -0.18), 0.05, K.rp(K.BRONZE_L))
			M.cyl(pt, Tz, sp + Vector3(0, sd * hw, -0.12), up, 0.05, 0.08, 6, K.rp(ML.gl(gg)), ML.gopt(gg))
	ML.sensor_array(S, Tz, m0.lerp(m1, 0.68) + Vector3(0.14, 0, 0), Vector3(1, 0, 0), up, 0.38, "turret", {"glow": gg, "flick": flick})
	M.cyl(pt, Tz, m1 + up * 0.22, up, 0.1, 0.22, 6, K.rp(K.CRYSTAL) if gg > 0.12 else K.rp(ML.DARK), ML.gopt(gg))
	# side antennas + sensor plate
	for sd: float in [1.0, -1.0]:
		var q0 := Vector3(-0.75, sd * 0.62, 7.4)
		var q1 := Vector3(-1.0, sd * 0.95, 9.5) + lean * 2.0
		ML.shell(S, Tz, q0, q1, Vector3(1, 0, 0), Vector2(0.09, 0.09), Vector2(0.04, 0.04), {"col": K.ALLOY_K, "keel": 0.0})
		M.cyl(pt, Tz, q0.lerp(q1, 0.3), (q1 - q0).normalized(), 0.12, 0.05, 6, K.rp(K.BRONZE))
		M.cyl(pt, Tz, q1, (q1 - q0).normalized(), 0.06, 0.12, 6, K.rp(ML.gl(gg)), ML.gopt(gg))
	ML.shell(S, Tz, Vector3(0.55, -0.55, 7.4), Vector3(0.75, -0.75, 8.15), up, Vector2(0.07, 0.07), Vector2(0.06, 0.06), {"col": K.ALLOY})
	ML.panel(S, Tz, Vector3(0.85, -0.85, 8.35), Vector3(1, -0.35, 0.55), up, 0.95, 0.95, 0.07, {"kind": "hex", "rim": 0.04, "rivets": 0, "runes": 3, "glow": gg, "seed": 250,
		"rune_at": Vector2(0.0, 0.0)})
	# rune pylons on tier 2's top corners
	for sx: float in [1.0, -1.0]:
		for sy: float in [1.0, -1.0]:
			var b := Vector3(sx * 2.78, sy * 2.38, 4.62)
			var tp := b + up * 2.1
			ML.shell(S, Tz, b, tp, Vector3(sx, sy, 0).normalized(), Vector2(0.3, 0.3), Vector2(0.14, 0.14), {"col": K.ALLOY_K, "keel": 0.3})
			H.spike(pt, Tz, tp - up * 0.05, tp + up * 0.7, 0.16, K.rp(K.BRONZE_L))
			M.cyl(pt, Tz, b + up * 0.15, up, 0.4, 0.12, 6, K.rp(K.BRONZE), {}, PI / 6.0)
			var on := Vector3(sx, sy, 0).normalized()
			ML.rune_line(S, Tz, b + up * 0.35 + on * 0.33, tp - up * 0.2 + on * 0.17, on, 0.08, gg, 4, 260)
	# team war-banners: front under the cannon, back either side of the ramp
	_banner(S, Tz, Vector3(4.28, 0, 1.25), Vector3(1, 0, 0.19), 1.6, 2.1, glow)
	for sd: float in [1.0, -1.0]:
		_banner(S, Tz, Vector3(-4.28, sd * 2.4, 1.25), Vector3(-1, 0, 0.19), 1.15, 2.0, glow)


## Team war-banner (rule 5): a swallow-tailed team cloth hung from a bronze bar, a bronze sigil on it.
static func _banner(S: Array, T: Dictionary, c: Vector3, n: Vector3, w: float, l: float, glow: float) -> void:
	var nn := n.normalized()
	var fr: Array = AL.pframe(nn, Vector3(0, 0, 1))
	var u: Vector3 = fr[0]
	var v: Vector3 = fr[1]
	var pt := M.part(S, 1, 0.03)
	var ol: Array = [Vector2(-w * 0.5, l * 0.5), Vector2(w * 0.5, l * 0.5), Vector2(w * 0.5, -l * 0.5), Vector2(0.0, -l * 0.22), Vector2(-w * 0.5, -l * 0.5)]
	AL.shard_x(pt, T, c + nn * 0.08, nn, v, ol, 0.05, K.rp(K.CLOTH), {"team": true})
	ML.shell(S, T, c + v * l * 0.52 + u * w * 0.62 + nn * 0.12, c + v * l * 0.52 - u * w * 0.62 + nn * 0.12, nn, Vector2(0.07, 0.07), Vector2(0.07, 0.07), {"col": K.BRONZE, "bias": 0.03})
	if K.HD:
		AL.sigil(M.part(S, 1, 0.035), T, c + nn * 0.15 + v * l * 0.08, u, v, nn, w * 0.5, K.BRONZE_L, ML.gl(glow))


## ---- weapons: main heavy plasma cannon (plasma_cannon_v2) in a riveted sigil mantlet on trunnions in tier 2's face;
## two missile batteries (missile_rack_v2, 3 x 3) on tier 3's flanks on lift brackets; two side plasma turrets (twin
## plasma_cannon_v2 in a faceted housing with a 3-lens array) on tier 1's flanks.
static func _weapons(S: Array, Tz: Dictionary, a: Dictionary, glow: float, flare: float) -> void:
	var up := Vector3(0, 0, 1)
	var el := float(a.get("elev", 0.03))
	var f := Vector3(cos(el), 0, sin(el))
	var fu := Vector3(-sin(el), 0, cos(el))
	var P := Vector3(3.25, 0, 3.55)
	ML.panel(S, Tz, P + f * 0.3, f, fu, 2.3, 2.1, 0.18, {"kind": "hex", "split": 2, "rim": 0.07, "rivets": 3, "sigil": true, "sig_k": 0.36, "sig_at": Vector2(0.0, 0.26),
		"glow": glow, "bias": 0.02})
	for sd: float in [1.0, -1.0]:
		ML.actuator(S, Tz, P + Vector3(0, sd * 1.3, 0), Vector3(0, 1, 0), 0.62, 0.28, glow, {"bias": 0.02})
	var shot := float(a.get("shot", 0.0))
	var cn := ML.plasma_cannon_v2(S, Tz, P - f * 2.0, f, fu, 10.0, 0.42, {"glow": glow, "charge": float(a.get("charge", 0.0)), "recoil": float(a.get("recoil", 0.0)),
		"team": true, "coils": 6, "seed": 5, "bias": 0.03})
	if shot > 0.0 and K.FX:
		var md: Vector3 = cn.dir
		var mz: Vector3 = cn.muzzle
		AL.muzzle_flash(S, Tz, mz, md, 1.7 * (1.0 - 0.5 * shot))
		if el > 0.3:
			ML.bolt(S, Tz, mz + md * (3.0 + 9.0 * shot), md, 3.0, 0.55)
		else:
			AL.beam(S, Tz, mz, md, 4.0 + 12.0 * shot, 0.38)
	# missile batteries
	var rk := float(a.get("racks", 0.0))
	var msl := float(a.get("msl", 0.0))
	for sd: float in [1.0, -1.0]:
		var base := Vector3(-1.35, sd * 2.72, 4.78 + 0.35 * rk)
		var fd := Vector3(1, sd * 0.05, 0.14 + 0.75 * rk).normalized()
		var fired: Array = []
		for i in int(9.0 * msl):
			fired.append(i)
		var mr := ML.missile_rack_v2(S, Tz, base, fd, up, 3, 3, Vector3(2.4, 0.95, 1.05), {"open": clampf(rk * 1.3 - 0.2, 0.0, 1.0), "glow": glow, "fired": fired,
			"team": true, "runes": 2, "seed": 70, "sigil": true, "bias": 0.02})
		ML.actuator(S, Tz, Vector3(-0.3, sd * 2.62, 4.75), Vector3(0, 1, 0), 0.34, 0.3, glow, {"bias": 0.015})
		ML.piston(S, Tz, Vector3(-1.6, sd * 2.55, 4.62), base + fd * 0.5 - Vector3(0, 0, 0.45), 0.1, {"bias": 0.015})
		if msl > 0.0 and K.FX:
			for k in 3:
				AL.missile(S, Tz, (mr.mouth as Vector3) + fd * (1.5 + 6.0 * msl * (1.0 + 0.3 * k)) + Vector3(0, sd * 0.4 * k, 0.6 * k * msl), fd, 1.1, 2.4 + 2.0 * msl)
	# side plasma turrets
	var ty := float(a.get("ty", 0.0))
	var tpi := float(a.get("tp", 0.0))
	var tf := float(a.get("tfire", 0.0))
	for sd: float in [1.0, -1.0]:
		ML.actuator(S, Tz, Vector3(0.9, sd * 3.66, 1.45), Vector3(0, sd, 0.2), 0.62, 0.12, glow, {"bias": 0.01})
		var Tt := M.sub(Tz, Vector3(0.9, sd * 3.95, 1.5), sd * (PI * 0.5 - 0.75 - ty), tpi)
		ML.shell(S, Tt, Vector3(-0.7, 0, 0), Vector3(0.55, 0, 0.0), up, Vector2(0.58, 0.48), Vector2(0.46, 0.4), {"col": K.ALLOY_K, "keel": 0.35, "bias": 0.015})
		ML.panel(S, Tt, Vector3(-0.1, 0, 0.6), Vector3(0.1, 0, 1), Vector3(1, 0, 0), 0.8, 1.1, 0.07, {"kind": "wedge", "split": 2, "rim": 0.03, "rivets": 3, "runes": 2,
			"glow": glow, "seed": 280, "bias": 0.02})
		for s2: float in [1.0, -1.0]:
			ML.panel(S, Tt, Vector3(-0.1, s2 * 0.58, 0.05), Vector3(0, s2, 0.1), Vector3(1, 0, 0), 0.7, 1.15, 0.06, {"kind": "trap", "rivets": 2, "team": true,
				"team_k": Vector2(0.5, 0.45), "bias": 0.02})
		ML.sensor_array(S, Tt, Vector3(0.6, 0, 0.32), Vector3(1, 0, 0), up, 0.42, "turret", {"glow": glow})
		for s2: float in [1.0, -1.0]:
			var tc := ML.plasma_cannon_v2(S, Tt, Vector3(-0.3, s2 * 0.3, -0.06), Vector3(1, 0, 0), up, 2.7, 0.11, {"glow": glow, "charge": tf * 0.6, "coils": 4,
				"seed": 8, "bias": 0.025})
			if tf > 0.0 and K.FX:
				var tmz: Vector3 = tc.muzzle
				AL.muzzle_flash(S, Tt, tmz, Vector3(1, 0, 0), 0.45)
				ML.bolt(S, Tt, tmz + Vector3(1.6 + 1.2 * s2 + 2.0 * tf, 0, 0), Vector3(1, 0, 0), 1.0, 0.12)


## ---- garrison (AQ7): the rear ramp (two telescoping riveted leaves, sigil + team, bronze treads) swings down from tier
## 1's back; the bay behind glows (lattice-lit); 5 Vhessar warriors (kit predators) file down the ramp and fan out.
static func _garrison(S: Array, Tg: Dictionary, Tz: Dictionary, a: Dictionary, glow: float, hz: float) -> void:
	var hatch := float(a.get("hatch", 0.0))
	var hinge := Vector3(-4.42, 0, 0.05)
	var Lt := RAMP * (1.0 + clampf(hatch * 1.6 - 0.6, 0.0, 1.0))
	var phi := asin(clampf((hz + 0.05) / (2.0 * RAMP), 0.0, 1.0))
	var al := lerpf(1.38, PI + phi, hatch)
	var d := Vector3(cos(al), 0, sin(al))
	var n := Vector3(-sin(al), 0, cos(al))
	var pt := M.part(S, 1, 0.03)
	ML.panel(S, Tz, hinge + d * RAMP * 0.5 + n * 0.1, n, d, 2.3, RAMP, 0.16, {"split": 2, "rim": 0.06, "rivets": 3, "sigil": true, "sig_k": 0.4, "sig_at": Vector2(0.0, 0.2),
		"team": true, "team_k": Vector2(0.5, 0.3), "team_at": Vector2(0.0, -0.22), "glow": glow, "bias": 0.03})
	ML.actuator(S, Tz, hinge, Vector3(0, 1, 0), 0.3, 1.25, glow, {"bias": 0.03})
	if hatch > 0.05:
		if Lt > RAMP + 0.05:
			ML.panel(S, Tz, hinge + d * (RAMP + (Lt - RAMP) * 0.5) + n * 0.06, n, d, 2.0, Lt - RAMP, 0.12, {"rivets": 2, "rim": 0.04, "runes": 3, "glow": glow, "seed": 300,
				"bias": 0.03})
		for j in int(Lt / 0.55):
			M.cyl(pt, Tz, hinge + d * (0.35 + 0.55 * j) - n * 0.05, Vector3(0, 1, 0), 0.05, 0.95, 6, K.rp(K.BRONZE))
		# lit bay doorway in tier 1's back face
		var zb := 0.15
		var zt := 2.35
		var xb := -4.4 + 0.5 * zb / 2.6 - 0.04
		var xt := -4.4 + 0.5 * zt / 2.6 - 0.04
		M.face(M.part(S, 1, 0.02), Tz, [Vector3(xb, 1.1, zb), Vector3(xb, -1.1, zb), Vector3(xt, -1.1, zt), Vector3(xt, 1.1, zt)], Vector3(0, 0, 1.2), K.rp(ML.RECESS))
		for j in 3:
			var y := (j - 1) * 0.7
			ML.rune_line(S, Tz, Vector3(xb - 0.02, y, zb + 0.3), Vector3(xt - 0.02, y, zt - 0.3), Vector3(-1, 0, 0.19), 0.1, glow, 0)
		ML.shell(S, Tz, Vector3(xt - 0.08, 1.3, zt + 0.12), Vector3(xt - 0.08, -1.3, zt + 0.12), Vector3(-1, 0, 0.2), Vector2(0.14, 0.14), Vector2(0.14, 0.14), {"col": K.BRONZE})
	var march := float(a.get("march", 0.0))
	if march > 0.0 and hatch > 0.8:
		var foot: Vector3 = ML.sub_fwd(Tz, hinge + d * Lt)
		for i in 5:
			var u := clampf(march * 2.0 - i * 0.25, 0.0, 1.4)
			if u <= 0.02:
				continue
			var p: Vector3
			if u <= 1.0:
				p = ML.sub_fwd(Tz, hinge + d * (0.7 + (Lt - 0.9) * u) - n * 0.1)
			else:
				p = Vector3(foot.x - (u - 1.0) * 6.0, (i - 2) * 0.95 * (u - 1.0) / 0.4, 0.0)
			var Tw := M.sub(Tg, p, PI + (i - 2) * 0.12)
			K.predator(S, Tw, SPW, {"ph": 0.22 * i, "stride": 0.55, "glow": 0.8})


## Effects: dust rings at the feet (plant), disrupted sparks.
static func _fx(S: Array, Tg: Dictionary, Tz: Dictionary, a: Dictionary, spread: float) -> void:
	if not K.FX:
		return
	if a.has("hit"):
		var h := float(a.hit)
		for sx: float in [1.0, -1.0]:
			for sy: float in [1.0, -1.0]:
				var c := Vector3(sx * lerpf(4.7, 6.3, spread), sy * lerpf(4.4, 5.9, spread), 0.0)
				AL.hover_shadow(S, Tg, c, Vector2(1.2 + 2.2 * h, 1.2 + 2.2 * h), 0.8)
	if float(a.get("spark", 0.0)) > 0.0:
		var pts: Array = [M.wm(Tz, Vector3(2.6, 0, 5.4)), M.wm(Tz, Vector3(1.4, 0, 6.8)), M.wm(Tz, Vector3(0, 3.6, 1.5)), M.wm(Tz, Vector3(0, -3.6, 1.5)),
			M.wm(Tz, Vector3(-0.25, 0, 10.0)), M.wm(Tz, Vector3(3.6, 0, 3.6))]
		AL.sparks(S, M.pose(Tg.o, 0.0), pts, int(a.get("sseed", 0)), float(a.spark))


static func mix(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
	var o := {}
	for key in p.keys() + q.keys():
		if o.has(key):
			continue
		if not (p.has(key) and q.has(key)):
			o[key] = p[key] if p.has(key) else q[key]
			continue
		var x = p[key]
		var y = q[key]
		if (x is float or x is int) and (y is float or y is int) and not (key in ["flick", "sseed"]):
			o[key] = lerpf(float(x), float(y), t)
		elif x is Vector3 and y is Vector3:
			o[key] = (x as Vector3).lerp(y, t)
		else:
			o[key] = x if t < 0.5 else y
	return o


static func with(p: Dictionary, o: Dictionary) -> Dictionary:
	var d := p.duplicate()
	for key in o:
		d[key] = o[key]
	return d


## Concept poses: neutral, then main cannon wind-up, missile batteries, siege deploy + artillery fire, garrison hatch.
static func poses() -> Dictionary:
	return {
		"neutral": {"glow": 0.75, "pulse": 0.45},
		"plasma_cannon": {"glow": 1.0, "pulse": 1.0, "flare": 0.9, "charge": 1.0, "elev": 0.04, "pitch": -0.02},
		"missile_battery": {"glow": 1.0, "pulse": 0.8, "flare": 0.6, "racks": 1.0, "msl": 0.45},
		"siege_deploy": {"glow": 1.0, "pulse": 1.0, "flare": 1.0, "dep": 1.0, "elev": 0.62, "shot": 0.45, "recoil": 0.6, "hit": 0.3},
		"garrison_hatch": {"glow": 0.9, "pulse": 0.6, "gar": 1.0, "hatch": 1.0, "march": 1.0},
	}


## Kit pieces alone for the close-up panels: the main plasma_cannon_v2 (breech and emitter crown).
static func kit() -> Dictionary:
	return {
		"cannon": func(S: Array) -> void:
			ML.plasma_cannon_v2(S, M.pose(Vector2.ZERO, 0.0), Vector3(-5.0, 0, 1.2), Vector3(1, 0, 0), Vector3(0, 0, 1), 10.0, 0.42, {"glow": 0.9, "charge": 0.35,
				"team": true, "coils": 6}),
	}


## In-game sets (shot list ai_ziggurat). Key frames are the concept poses.
static func sets() -> Dictionary:
	var P := poses()
	var nu: Dictionary = P.neutral
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(with(nu, {"bob": 0.04 * sin(t), "pulse": 0.45 + 0.35 * sin(t), "ty": 0.15 * sin(t)}))
	var wk: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		wk.append(with(nu, {"ph": j / 8.0, "stride": 2.2, "bob": 0.12 * cos(2.0 * t), "roll": 0.02 * sin(t), "pitch": 0.01 * sin(2.0 * t)}))
	var pc: Dictionary = P.plasma_cannon
	var pcf: Array = [with(mix(nu, pc, 0.4), {"charge": 0.3}), with(pc, {"charge": 0.7}), pc, with(pc, {"charge": 0.0, "shot": 0.2, "recoil": 1.0}),
		with(pc, {"charge": 0.0, "shot": 0.7, "recoil": 0.6}), with(mix(pc, nu, 0.6), {"charge": 0.0, "recoil": 0.2})]
	var mb: Dictionary = P.missile_battery
	var mbf: Array = [with(nu, {"racks": 0.35, "flare": 0.3}), with(mb, {"msl": 0.0}), with(mb, {"msl": 0.2}), with(mb, {"msl": 0.55}), with(mb, {"msl": 0.9}),
		with(mix(mb, nu, 0.6), {"msl": 1.0})]
	var sg: Dictionary = P.siege_deploy
	var dp := with(sg, {"shot": 0.0, "recoil": 0.0, "hit": 0.0, "charge": 0.0})
	var sdf: Array = []
	for j in 8:
		var t := (j + 1) / 8.0
		var fr := with(mix(nu, dp, t), {"elev": 0.03 + 0.59 * clampf(t * 1.6 - 0.6, 0.0, 1.0)})
		if j == 4 or j == 5:
			fr["hit"] = 0.3 + 0.3 * (j - 4)
		sdf.append(fr)
	var aff: Array = [with(dp, {"charge": 0.5}), with(dp, {"charge": 1.0}), with(sg, {"shot": 0.15, "recoil": 1.0}), with(sg, {"shot": 0.5, "recoil": 0.7}),
		with(sg, {"shot": 0.85, "recoil": 0.3, "hit": 0.0}), with(dp, {"recoil": 0.1})]
	var udf: Array = []
	for j in 6:
		var t := (j + 1) / 6.0
		udf.append(with(mix(dp, nu, t), {"elev": 0.62 - 0.59 * clampf(t * 1.6, 0.0, 1.0)}))
	var gh: Dictionary = P.garrison_hatch
	var ghf: Array = [with(nu, {"gar": 0.4}), with(gh, {"hatch": 0.0, "march": 0.0}), with(gh, {"hatch": 0.5, "march": 0.0}), with(gh, {"march": 0.25}),
		with(gh, {"march": 0.6}), gh]
	var pdf: Array = []
	for j in 4:
		pdf.append(with(nu, {"ty": 0.4 * sin(TAU * j / 4.0), "tp": 0.45, "tfire": 0.0 if j == 0 else 0.4 + 0.2 * j, "flare": 0.4}))
	var dis: Array = []
	for j in 6:
		dis.append(with(nu, {"sag": minf(1.0, (j + 1) / 4.0), "glow": [0.5, 0.15, 0.4, 0.1, 0.25, 0.12][j], "flick": j, "sseed": j,
			"spark": [1.0, 0.7, 1.0, 0.5, 0.4, 0.3][j]}))
	var dth: Array = []
	for j in 6:
		var t := j / 5.0
		dth.append(with(nu, {"sag": minf(1.0, t * 2.0), "fall": clampf((t - 0.15) * 1.2, 0.0, 1.0), "glow": maxf(0.0, 0.6 - t), "spark": 0.6 if j < 2 else 0.0,
			"sseed": 20 + j, "flick": j, "elev": -0.08 * t}))
	return {
		"idle": {"kind": "idle", "fps": 5, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 8, "loop": true, "frames": wk},
		"plasma_cannon": {"kind": "attack", "fps": 8, "loop": false, "frames": pcf},
		"missile_battery": {"kind": "attack", "fps": 8, "loop": false, "frames": mbf},
		"siege_deploy": {"kind": "signature", "fps": 8, "loop": false, "frames": sdf},
		"artillery_fire": {"kind": "attack", "fps": 8, "loop": false, "frames": aff},
		"undeploy": {"kind": "move", "fps": 8, "loop": false, "frames": udf},
		"garrison_hatch": {"kind": "signature", "fps": 6, "loop": false, "frames": ghf},
		"point_defense": {"kind": "defense", "fps": 8, "loop": false, "frames": pdf},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
