## JUGGERNAUT R&D HANGAR v2 - the one and only Juggernaut research, assembly and repair facility (proposal, 2026-12-09).
## One piece, 9 x 12 tiles (36 x 48 m): local f (forward, toward the blast doors) spans -20..28, r spans -18..18; the model
## is drawn shifted by SHIFT so the plot is centred on the origin.
## Fully automated: no people anywhere. No weapons.
##
##   main hall        f -11..8, r -7.5..7.5: sawtooth roof with glazed north lights (slides back and stacks when open;
##                    the camera-side walls are then drawn cut down to a parapet: cutaway view), giant blast doors with
##                    the hex-leg emblem, a high roll-up door for the transfer crane, two roll-up doors to the rear dock. Inside: cradle,
##                    4 robot arms, weapons fitting bay, wall ducts, cable trays and status screens
##   goliath crane    shipyard-style: rigid + flexible legs on ground rails (one beside the hall, one past the rack
##                    depot), girder at 16 m spanning hall + depot over the transfer runway; lifts
##                    through the open roof (turret, missile crates); tier 3 lays the rails on out over the apron
##   apron            20 m deep: walk-out lane, the Anvil pickup pad (the Juggernaut crouches on the ring), the Anvil's
##                    crosswise hover outline and a hatched keep-clear zone 2.6 m beyond it; nothing tall inside it
##   foundry          left rear: furnace hall with glowing mouth, plate press, rolling mill, twin striped stacks,
##                    covered conveyor bridge into the hall
##   rear dock        roll-up doors, dock bumpers, a parked supply trailer, pallets
##   power plant      right rear: generator block + cooling towers (a second pair from tier 2)
##   control tower    right rear corner: automated, sensor band, radar (a second dish at tier 3), research sensor dome
##                    (bigger from tier 2); research also runs on the server bank along the hall's inside wall
##   rack depot       right side: two rows of pallet racks, a rail stacker crane, and the rack-to-cradle transfer
##                    crane (monorail through a high roll-up door in the side wall to a drop point by the cradle)
##
## Config: roof 0..1, doors 0..1, asm 0..4, repair 0..1, research 0..1, ph 0..1 (8-frame loop phase), tier 1..3,
## night 0..1, dmg 0..1, pickup 0..1 / jugg_out 0..1 (design sheets: a Juggernaut on the apron / pad, the Anvil over it).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const J = preload("res://tools/art/g13_juggernaut_model.gd")
const A = preload("res://tools/art/g13_anvil_dropship_model.gd")

const WALL := Color8(98, 104, 96)
const WALL_D := Color8(74, 80, 76)
const ROOF := Color8(86, 92, 86)
const CONC := Color8(132, 130, 120)
const CONC_D := Color8(104, 102, 94)
const ASPH := Color8(70, 72, 70)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const DARK := Color8(44, 46, 48)
const HOLE := Color8(24, 26, 26)
const SEAM := Color8(62, 68, 64)
const HAZ := Color8(214, 168, 58)
const CRANE := Color8(222, 174, 50)
const CRANE_D := Color8(170, 126, 34)
const OLIVE := Color8(96, 100, 74)
const CUT := Color8(36, 34, 32)
## Emissive colours: kept bright by the night pass.
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const RED := Color8(232, 62, 50)
const GREEN := Color8(120, 255, 140)
const WHITE := Color8(236, 236, 226)
const GLOW := Color8(128, 222, 255)
const FIRE := Color8(255, 140, 40)
const FIRE_D := Color8(220, 80, 30)
const MOLTEN := Color8(255, 196, 80)
const WIN_LIT := Color8(255, 214, 140)
const EMISSIVE := [AMBER, HOT, RED, GREEN, WHITE, GLOW, FIRE, FIRE_D, MOLTEN, WIN_LIT]
const GLASS := Color8(58, 96, 116)
const GLASS_HI := Color8(150, 200, 214)
const ROBOT := Color8(214, 150, 50)
const ROBOT_D := Color8(160, 104, 36)
const SMOKE := Color8(150, 148, 142)
const STEAM := Color8(214, 214, 208)
const TEAMG := Color8(152, 152, 152)

const HF0 := -11.0
const HF1 := 8.0
const HR := 7.5
const HH := 9.5
const TOOTH_H := 2.3
const DOOR_R := 5.6
const DOOR_H := 8.0
const JPOS := Vector3(-1.8, 0.0, 0.0)          # the Juggernaut's spot in the cradle
const PAD := Vector3(18.0, 0.0, 0.0)          # Anvil pickup pad centre: the Anvil (21.3 x 12.2 m) hovers crosswise over it
const SHIFT := Vector3(-4.0, 0.0, 0.0)
const ANVIL_HALF := Vector2(6.1, 10.65)      # Anvil half extents when crosswise (along f, along r)
const KEEP := 2.6                            # keep-clear margin beyond the Anvil footprint
const PAD_RAD := 4.0
const CLEAR := 1.3          # keep-clear band round the pad ring
const DOCK_DOORS := [[-5.6, -1.6], [1.6, 5.6]]   # r ranges of the rear roll-up doors (f = HF0)


static func f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


static func _cam(T: Dictionary, n: Vector3) -> bool:
	return M.wdir(T, n).dot(M.VIEW) > 0.05


static func _bx(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float, ramp: Array, ti := Vector3.ZERO, opt := {}) -> void:
	L.bx(pt, T, minf(f0, f1), maxf(f0, f1), minf(r0, r1), maxf(r0, r1), z0, z1, ramp, ti, opt)


static func hangar(S: Array, T0: Dictionary, a := {}) -> void:
	var T := M.sub(T0, SHIFT)
	if f(a, "ground_only") > 0.0:   # construction stage 0: the plot's slab and markings only
		_ground(S, T, a)
		return
	_ground(S, T, a)
	_hall(S, T, a)
	_roof(S, T, a)
	_crane(S, T, a)
	_interior(S, T, a)
	_foundry(S, T, a)
	_dock(S, T, a)
	_power(S, T, a)
	_tower(S, T, a)
	_depot(S, T, a)
	_xfer(S, T, a)
	_perimeter(S, T, a)
	if f(a, "dmg") > 0.0:
		_damage(S, T, a)
	_actors(S, T, a)


## Free actors for design sheets and the showcase GIF (never in the game sprites: there they are units).
##   j_on, j_f, j_r, j_yaw, j_gait (-1 = standing), j_crouch, j_z      a Juggernaut on the plot
##   a_on, a_f, a_r, a_yaw, a_z (spine height), a_rel (clamps open 0..1), a_move, a_dust      an Anvil
## jugg_out / pickup are the two stock poses the design sheets use.
static func _actors(S: Array, T: Dictionary, a: Dictionary) -> void:
	var b := a.duplicate()
	if f(a, "jugg_out") > 0.0:
		b.merge({"j_on": 1.0, "j_f": HF1 + 2.4, "j_gait": 0.3}, true)
	if f(a, "pickup") > 0.0:
		b.merge({"j_on": 1.0, "j_f": PAD.x, "j_yaw": PI * 0.5, "j_crouch": 1.0, "a_on": 1.0, "a_f": PAD.x, "a_yaw": PI * 0.5, "a_z": A.ALT + float(A.LOAD.mech.hang)}, true)
	if f(b, "j_on") > 0.0:
		var ja := {"no_prop": 1.0, "crouch": f(b, "j_crouch")}
		if f(b, "j_gait", -1.0) >= 0.0:
			ja["gait"] = f(b, "j_gait")
		J.juggernaut(S, M.sub(T, Vector3(f(b, "j_f"), f(b, "j_r"), f(b, "j_z")), f(b, "j_yaw")), ja)
	if f(b, "a_on") > 0.0:
		var zs := f(b, "a_z", 20.0)
		A.anvil(S, M.sub(T, Vector3(f(b, "a_f", PAD.x), f(b, "a_r"), 0.0), f(b, "a_yaw", PI * 0.5)),
			{"cargo": "mech", "hide_cargo": 1.0, "zs": zs, "rel": f(b, "a_rel"), "move": f(b, "a_move"), "dust": f(b, "a_dust"), "doors": f(b, "a_rel")})


# ------------------------------------------------------------------ ground: slab, lanes, apron, Anvil pad
static func _ground(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, -1.0)
	var ph := f(a, "ph")
	L.bx(pt, T, -20.0, 28.0, -18.0, 18.0, 0.0, 0.12, L.rp(CONC), Vector3.ZERO, {"edge": false})
	L.bx(pt, T, HF1, 28.0, -15.0, 15.0, 0.12, 0.16, L.rp(ASPH), Vector3.ZERO, {"edge": false})   # apron
	L.bx(pt, T, -20.0, HF0, -8.0, 8.0, 0.12, 0.16, L.rp(ASPH), Vector3.ZERO, {"edge": false})   # rear dock apron
	for k in 21:   # expansion joints
		M.dline(pt, T, Vector3(-20.0 + k * 2.35, -18.0, 0.125), Vector3(-20.0 + k * 2.35, 18.0, 0.125), CONC_D, Vector3(0, 0, 1))
	for e: Array in [[-20.0, 28.0, -18.0, -18.0], [-20.0, 28.0, 18.0, 18.0], [-20.0, -20.0, -18.0, 18.0], [28.0, 28.0, -18.0, 18.0]]:
		M.dline(pt, T, Vector3(e[0], e[2], 0.13), Vector3(e[1], e[3], 0.13), HAZ, Vector3(0, 0, 1))
	# Anvil pickup pad: ring, crouch box, hex-leg mark, light ring
	var n := 28
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		M.dline(pt, T, PAD + Vector3(cos(a0) * PAD_RAD, sin(a0) * PAD_RAD, 0.17), PAD + Vector3(cos(a1) * PAD_RAD, sin(a1) * PAD_RAD, 0.17), WHITE if k % 2 == 0 else HAZ, Vector3(0, 0, 1))
		if k % 4 == 0:
			var on := (k / 4 + int(ph * 8.0)) % 7 == 0 or f(a, "night") > 0.0
			L.cylz(pt, T, PAD.x + cos(a0) * (PAD_RAD + 0.3), sin(a0) * (PAD_RAD + 0.3), 0.16, 0.24, 0.11, L.rp(GREEN if on else STEEL_D), 6)
			if on:
				M.dpx(pt, T, PAD + Vector3(cos(a0) * (PAD_RAD + 0.3), sin(a0) * (PAD_RAD + 0.3), 0.26), GREEN, Vector3(0, 0, 1))
	for e: Array in [[-2.6, 2.6, -2.2, -2.2], [-2.6, 2.6, 2.2, 2.2], [-2.6, -2.6, -2.2, 2.2], [2.6, 2.6, -2.2, 2.2]]:
		M.dline(pt, T, PAD + Vector3(e[0], e[2], 0.17), PAD + Vector3(e[1], e[3], 0.17), HAZ, Vector3(0, 0, 1))
	var hf := ANVIL_HALF.x
	var hr := ANVIL_HALF.y
	for e: Array in [[-hf, hf, -hr, -hr], [-hf, hf, hr, hr], [-hf, -hf, -hr, hr], [hf, hf, -hr, hr]]:   # dashed Anvil hover outline
		var d0 := PAD + Vector3(e[0], e[2], 0.17)
		var d1 := PAD + Vector3(e[1], e[3], 0.17)
		var nd := int(d0.distance_to(d1) / 0.8)
		for k in nd:
			if k % 2 == 0:
				M.dline(pt, T, d0.lerp(d1, float(k) / nd), d0.lerp(d1, float(k + 1) / nd), WHITE, Vector3(0, 0, 1))
	var kf := hf + KEEP
	var kr := hr + KEEP
	for e: Array in [[-kf, kf, -kr, -kr], [-kf, kf, kr, kr], [-kf, -kf, -kr, kr], [kf, kf, -kr, kr]]:   # keep-clear zone, hatched border
		var p0 := PAD + Vector3(e[0], e[2], 0.17)
		var p1 := PAD + Vector3(e[1], e[3], 0.17)
		M.dline(pt, T, p0, p1, HAZ, Vector3(0, 0, 1))
		var nh := int(p0.distance_to(p1) / 0.7)
		var inward := -((p0 + p1) * 0.5 - PAD).normalized() * 0.45
		for k in nh:
			var q := p0.lerp(p1, (k + 0.3) / nh)
			M.dline(pt, T, q, q + inward + (p1 - p0).normalized() * 0.3, HAZ if k % 2 == 0 else DARK, Vector3(0, 0, 1))
	_hexmark(pt, T, PAD + Vector3(0, 0, 0.17), 1.4, Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0), WHITE)
	_pad_lights(S, T, a)
	# walk-out lane from the doors to the pad
	for sd: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(HF1, sd * 5.8, 0.17), Vector3(PAD.x - ANVIL_HALF.x - KEEP, sd * 5.8, 0.17), WHITE, Vector3(0, 0, 1))
		for k in 5:
			var on2 := f(a, "doors") > 0.0 and (k + int(ph * 8.0)) % 2 == 0
			L.cylz(pt, T, HF1 + 0.5 + k * 0.9, sd * 6.2, 0.16, 0.26, 0.11, L.rp(AMBER if on2 else STEEL_D), 6)
			if on2:
				M.dpx(pt, T, Vector3(HF1 + 0.5 + k * 0.9, sd * 6.2, 0.28), AMBER, Vector3(0, 0, 1))
	for k in 2:
		for sd: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(HF1 + 0.4 + k * 0.5, sd * 1.6, 0.17), Vector3(HF1 + 0.8 + k * 0.5, 0.0, 0.17), HAZ, Vector3(0, 0, 1))


## Hex-leg emblem: a hexagon, six legs radiating, a hub. c centre, R radius, n normal, u / v in-plane axes.
## split > 0: the emblem is painted across two door leaves that have moved apart along v by split metres each.
static func _hexmark(pt: Dictionary, T: Dictionary, c: Vector3, R: float, n: Vector3, u: Vector3, v: Vector3, col: Color, split := 0.0) -> void:
	for k in 6:
		var a0 := TAU * k / 6.0 + PI / 6.0
		var a1 := TAU * (k + 1) / 6.0 + PI / 6.0
		var p0 := c + (u * cos(a0) + v * sin(a0)) * R
		var p1 := c + (u * cos(a1) + v * sin(a1)) * R
		M.dline(pt, T, _sp(p0, c, v, split), _sp(p1, c, v, split), col, n)
		var lg := TAU * k / 6.0
		var q0 := c + (u * cos(lg) + v * sin(lg)) * R * 0.25
		var q1 := c + (u * cos(lg) + v * sin(lg)) * R * 0.62
		var q2 := q1 + (u * cos(lg + 0.6) + v * sin(lg + 0.6)) * R * 0.28
		M.dline(pt, T, _sp(q0, c, v, split), _sp(q1, c, v, split), HAZ, n)
		M.dline(pt, T, _sp(q1, c, v, split), _sp(q2, c, v, split), HAZ, n)
	for k in 8:
		var an := TAU * k / 8.0
		M.dpx(pt, T, _sp(c + (u * cos(an) + v * sin(an)) * R * 0.14, c, v, split), col, n)


static func _sp(p: Vector3, c: Vector3, v: Vector3, split: float) -> Vector3:
	if split == 0.0:
		return p
	var s := signf((p - c).dot(v))
	return p + v * s * split


# ------------------------------------------------------------------ Anvil pad lighting
## Lit at night and whenever an Anvil is inbound (pad_on / a_on / pickup): flush yellow edge lights round the Anvil's
## hover outline, green ring lights round the crouch pad, a sequential white strobe lead-in on the approach side (-r),
## two pad floodlight masts aimed at the pad, red obstacle lights on the hall's front corners, and a wind sock.
static func _pad_lights(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.1)
	var ph := f(a, "ph")
	var on := f(a, "night") > 0.0 or f(a, "pad_on") > 0.0 or f(a, "a_on") > 0.0 or f(a, "pickup") > 0.0
	var hf := ANVIL_HALF.x
	var hr := ANVIL_HALF.y
	for e: Array in [[-hf, hf, -hr, -hr], [-hf, hf, hr, hr], [-hf, -hf, -hr, hr], [hf, hf, -hr, hr]]:   # hover-outline edge lights
		var p0 := PAD + Vector3(e[0], e[2], 0.16)
		var p1 := PAD + Vector3(e[1], e[3], 0.16)
		var n := int(p0.distance_to(p1) / 2.4)
		for k in n + 1:
			var q := p0.lerp(p1, float(k) / n)
			L.cylz(pt, T, q.x, q.y, 0.16, 0.24, 0.12, L.rp(HAZ if on else STEEL_D), 6)
			if on:
				M.dpx(pt, T, q + Vector3(0, 0, 0.1), AMBER, Vector3(0, 0, 1))
	var sq := int(ph * 8.0) % 4   # sequential strobe lead-in toward the pad from the approach side
	for k in 4:
		var q2 := Vector3(PAD.x, -17.4 + k * 1.2, 0.16)
		_bx(pt, T, q2.x - 0.5, q2.x + 0.5, q2.y - 0.12, q2.y + 0.12, 0.16, 0.26, L.rp(STEEL_D))
		if on and k == sq:
			M.dline(pt, T, q2 + Vector3(-0.45, 0, 0.12), q2 + Vector3(0.45, 0, 0.12), WHITE, Vector3(0, 0, 1))
			M.dpx(pt, T, q2 + Vector3(0, 0, 0.14), WHITE, Vector3(0, 0, 1))
	for sd: float in [-1.0, 1.0]:   # pad floodlight masts with heads aimed at the pad
		var m := Vector3(PAD.x - hf - KEEP - 0.6, sd * 15.6, 0.12)
		_bx(pt, T, m.x - 0.4, m.x + 0.4, m.y - 0.4, m.y + 0.4, 0.12, 0.5, L.rp(CONC_D))
		L.rod(pt, T, m + Vector3(0, 0, 0.5), m + Vector3(0, 0, 7.5), 0.11, L.rp(STEEL_D), 6)
		var aim := (PAD - m).normalized()
		for k in 2:
			var h := m + Vector3(0, sd * (k - 0.5) * 0.7, 7.6)
			_bx(pt, T, h.x - 0.3, h.x + 0.3, h.y - 0.25, h.y + 0.25, h.z - 0.25, h.z + 0.25, L.rp(DARK))
			M.dpx(pt, T, h + aim * 0.31, WHITE if on else GLASS, aim)
		M.dpx(pt, T, m + Vector3(0, 0, 7.95), RED, Vector3(0, 0, 1))
	for sd: float in [-1.0, 1.0]:   # obstacle lights on the hall's front corners
		M.dpx(pt, T, Vector3(HF1 + 0.1, sd * (HR + 0.1), HH + TOOTH_H + 0.2), RED, Vector3(1, 0, 0))
	var w := Vector3(27.0, -15.6, 0.12)   # wind sock
	L.rod(pt, T, w, w + Vector3(0, 0, 5.0), 0.06, L.rp(STEEL), 4)
	var sw := 0.35 * sin(TAU * ph)
	var tip := w + Vector3(-1.6, 1.0 + sw, 4.7)
	for k in 4:
		var q3 := (w + Vector3(0, 0, 4.95)).lerp(tip, (k + 0.5) / 4.0)
		L.cylz(pt, T, q3.x, q3.y, q3.z - 0.18 + 0.05 * k, q3.z + 0.18 - 0.05 * k, 0.24 - 0.03 * k, L.rp(FIRE if k % 2 == 0 else WHITE), 7, {"edge": false})


# ------------------------------------------------------------------ hall walls with openings
## Wall from p0 to p1 (ground points), outward normal n, holes [[from m, to m, height]] along it. Cut down to a
## parapet when the roof is open and the wall faces the camera.
static func _wall(pt: Dictionary, T: Dictionary, a: Dictionary, p0: Vector3, p1: Vector3, n: Vector3, holes: Array) -> void:
	var cut := f(a, "roof") > 0.5 and _cam(T, n)
	var h := 2.4 if cut else HH
	var d := (p1 - p0).normalized()
	var ln := p0.distance_to(p1)
	var night := f(a, "night") > 0.0
	var spans: Array = []   # [from, to, z0]: full height spans, and the lintel spans over holes
	var x := 0.0
	for hl: Array in holes:
		spans.append([x, float(hl[0]), 0.0])
		var sill := float(hl[3]) if hl.size() > 3 else 0.0
		if sill > 0.0:   # a high opening: wall below it as well
			spans.append([float(hl[0]), float(hl[1]), 0.0, minf(sill, h)])
		if not cut:
			spans.append([float(hl[0]), float(hl[1]), float(hl[2])])
		x = float(hl[1])
	spans.append([x, ln, 0.0])
	for sg: Array in spans:
		var s0 := float(sg[0])
		var s1 := float(sg[1])
		var z0 := float(sg[2])
		var zt := float(sg[3]) if sg.size() > 3 else h
		if s1 - s0 < 0.05 or zt - z0 < 0.05:
			continue
		var a0 := p0 + d * s0
		var a1 := p0 + d * s1
		L.beam(pt, T, a0 - n * 0.3 + Vector3(0, 0, (z0 + zt) * 0.5), a1 - n * 0.3 + Vector3(0, 0, (z0 + zt) * 0.5), 0.6, zt - z0, L.rp(WALL))
		if sg.size() > 3:
			continue
		var nb := int((s1 - s0) / 3.0)
		if z0 == 0.0:
			for k in nb + 1:   # pilasters
				var q := a0.lerp(a1, float(k) / maxf(1.0, nb)) + n * 0.12
				L.beam(pt, T, q, q + Vector3(0, 0, h - 0.05), 0.5, 0.35, L.rp(WALL_D))
			M.dline(pt, T, a0 + n * 0.02 + Vector3(0, 0, 0.5), a1 + n * 0.02 + Vector3(0, 0, 0.5), HAZ, n)
		if not cut:
			for z: float in [3.2, 6.4]:
				if z > z0:
					M.dline(pt, T, a0 + n * 0.02 + Vector3(0, 0, z), a1 + n * 0.02 + Vector3(0, 0, z), SEAM, n)
			var nw := int((s1 - s0) / 2.0)
			for k in nw:   # clerestory window band under the eaves: lit at night
				var q2 := a0.lerp(a1, (k + 0.5) / float(nw)) + n * 0.03
				M.dpoly(pt, T, [q2 - d * 0.55 + Vector3(0, 0, HH - 1.4), q2 + d * 0.55 + Vector3(0, 0, HH - 1.4), q2 + d * 0.55 + Vector3(0, 0, HH - 0.8), q2 - d * 0.55 + Vector3(0, 0, HH - 0.8)], WIN_LIT if night else GLASS, n)
		else:   # the cut face reads as a section
			M.dpoly(pt, T, [a0 + Vector3(0, 0, h + 0.01), a1 + Vector3(0, 0, h + 0.01), a1 - n * 0.6 + Vector3(0, 0, h + 0.01), a0 - n * 0.6 + Vector3(0, 0, h + 0.01)], CUT, Vector3(0, 0, 1))
			var nc := int((s1 - s0) / 0.8)
			for k in nc:
				var q3 := a0.lerp(a1, (k + 0.5) / float(nc))
				M.dpx(pt, T, q3 - n * 0.3 + Vector3(0, 0, h + 0.02), HAZ if k % 2 == 0 else CUT, Vector3(0, 0, 1))
	if f(a, "tier", 1.0) >= 3.0 and not cut:   # tier 3 armour skirt: sloped plates along the base
		var nb2 := int(ln / 1.6)
		for k in nb2:
			var at := ln * (k + 0.5) / nb2
			var skip := false
			for hl: Array in holes:
				if float(hl[2]) < HH and at > float(hl[0]) - 0.8 and at < float(hl[1]) + 0.8 and float(hl[2]) < 7.5:
					skip = true
			if skip:
				continue
			var c := p0 + d * at + n * 0.45
			M.face(pt, T, [c - d * 0.75 + n * 0.35 + Vector3(0, 0, 0.12), c + d * 0.75 + n * 0.35 + Vector3(0, 0, 0.12), c + d * 0.75 - n * 0.3 + Vector3(0, 0, 2.2), c - d * 0.75 - n * 0.3 + Vector3(0, 0, 2.2)], c - n * 1.0 + Vector3(0, 0, 0.5), L.rp(WALL_D))


static func _hall(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.5)
	_wall(pt, T, a, Vector3(HF0, -HR, 0.12), Vector3(HF1, -HR, 0.12), Vector3(0, -1, 0), [])
	_wall(pt, T, a, Vector3(HF0, HR, 0.12), Vector3(HF1, HR, 0.12), Vector3(0, 1, 0), [[XDOOR[0] - HF0, XDOOR[1] - HF0, XDOOR_Z[1], XDOOR_Z[0]]])
	_wall(pt, T, a, Vector3(HF0, -HR, 0.12), Vector3(HF0, HR, 0.12), Vector3(-1, 0, 0), [[DOCK_DOORS[0][0] + HR, DOCK_DOORS[0][1] + HR, 4.6], [DOCK_DOORS[1][0] + HR, DOCK_DOORS[1][1] + HR, 4.6]])
	_wall(pt, T, a, Vector3(HF1, -HR, 0.12), Vector3(HF1, HR, 0.12), Vector3(1, 0, 0), [[HR - DOOR_R, HR + DOOR_R, DOOR_H]])
	var front_cut := f(a, "roof") > 0.5 and _cam(T, Vector3(1, 0, 0))
	var ph := f(a, "ph")
	if not front_cut:
		for k in 9:   # hazard bars on the lintel
			M.dline(pt, T, Vector3(HF1 + 0.01, -DOOR_R + k * 1.4, DOOR_H + 0.1), Vector3(HF1 + 0.01, -DOOR_R + k * 1.4 + 0.7, HH - 0.1), HAZ if k % 2 == 0 else DARK, Vector3(1, 0, 0))
	# blast doors with the emblem across both leaves
	var op := clampf(f(a, "doors"), 0.0, 1.0)
	var dh := 2.4 if front_cut else DOOR_H
	for sd: float in [-1.0, 1.0]:
		var r0 := sd * op * DOOR_R
		var r1 := sd * (DOOR_R + op * DOOR_R)
		_bx(pt, T, HF1 + 0.05, HF1 + 0.75, r0, r1, 0.12, dh, L.rp(Color8(84, 88, 84)))
		for k in 4:
			_bx(pt, T, HF1 + 0.75, HF1 + 0.9, r0 + sd * 0.15, r1 - sd * 0.15, 0.8 + k * (dh - 1.2) / 3.0, 1.05 + k * (dh - 1.2) / 3.0, L.rp(WALL_D))
		M.dline(pt, T, Vector3(HF1 + 0.91, r0 + sd * 0.1, 0.3), Vector3(HF1 + 0.91, r1 - sd * 0.1, 0.3), HAZ, Vector3(1, 0, 0))
		M.dline(pt, T, Vector3(HF1 + 0.91, r0 + sd * 0.05, 0.4), Vector3(HF1 + 0.91, r0 + sd * 0.05, dh - 0.3), DARK, Vector3(1, 0, 0))   # seam
	if not front_cut:
		_hexmark(pt, T, Vector3(HF1 + 0.93, 0.0, 4.3), 2.9, Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0), WHITE, op * DOOR_R)
	for sd: float in [-1.0, 1.0]:   # rotating beacons on the door posts
		var on := op > 0.0 and (int(ph * 8.0) + (1 if sd > 0.0 else 0)) % 2 == 0
		L.cylz(pt, T, HF1 + 0.4, sd * (DOOR_R + 0.4), DOOR_H + 0.05, DOOR_H + 0.4, 0.18, L.rp(AMBER if op > 0.0 else STEEL_D), 8)
		if on:
			M.dpx(pt, T, Vector3(HF1 + 0.6, sd * (DOOR_R + 0.4), DOOR_H + 0.25), AMBER, Vector3(1, 0, 0))
	if op > 0.0:
		M.dpoly(pt, T, [Vector3(HF1 - 0.05, -DOOR_R * op, 0.13), Vector3(HF1 - 0.05, DOOR_R * op, 0.13), Vector3(HF1 - 0.05, DOOR_R * op, DOOR_H), Vector3(HF1 - 0.05, -DOOR_R * op, DOOR_H)], HOLE, Vector3(1, 0, 0))
		for sd: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(HF1 - 0.04, sd * DOOR_R * op * 0.8, 0.2), Vector3(HF1 - 0.04, sd * DOOR_R * op * 0.8, 1.0), AMBER, Vector3(1, 0, 0))
	# rear dock roll-up doors (the transfer crane's high door is drawn with the crane)
	for dd: Array in DOCK_DOORS:
		_rollup(pt, T, Vector3(HF0 - 0.02, float(dd[0]), 0.12), Vector3(HF0 - 0.02, float(dd[1]), 0.12), Vector3(-1, 0, 0), 4.6, 0.0, a)


static func _rollup(pt: Dictionary, T: Dictionary, p0: Vector3, p1: Vector3, n: Vector3, h: float, open: float, a: Dictionary) -> void:
	if f(a, "roof") > 0.5 and _cam(T, n):
		return
	var zo := h * open
	if zo > 0.0:
		M.dpoly(pt, T, [p0, p1, p1 + Vector3(0, 0, zo), p0 + Vector3(0, 0, zo)], HOLE, n)
	M.dpoly(pt, T, [p0 + Vector3(0, 0, zo), p1 + Vector3(0, 0, zo), p1 + Vector3(0, 0, h), p0 + Vector3(0, 0, h)], Color8(118, 120, 112), n)
	var nl := int((h - zo) / 0.3)
	for k in nl:
		M.dline(pt, T, p0 + Vector3(0, 0, zo + 0.15 + k * 0.3) + n * 0.01, p1 + Vector3(0, 0, zo + 0.15 + k * 0.3) + n * 0.01, Color8(92, 94, 88), n)
	M.dline(pt, T, p0 + Vector3(0, 0, zo + 0.05) + n * 0.01, p1 + Vector3(0, 0, zo + 0.05) + n * 0.01, HAZ, n)
	var q0 := p0 + n * 0.05
	var q1 := p1 + n * 0.45
	_bx(pt, T, q0.x, q1.x, q0.y, q1.y, p0.z + h, p0.z + h + 0.5, L.rp(STEEL_D))   # roller box


# ------------------------------------------------------------------ sawtooth roof (north lights), slides back when open
static func _roof(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.9)
	var op := clampf(f(a, "roof"), 0.0, 1.0)
	var night := f(a, "night") > 0.0
	var n := 5
	var tl := (HF1 - HF0) / n
	var away_rear := not _cam(T, Vector3(-1, 0, 0))
	var broken := f(a, "dmg") > 0.0
	for k in n:
		var f0 := HF0 + k * tl
		var tgt := (HF0 + 0.1 + (n - 1 - k) * 0.25) if away_rear else (HF1 - tl - 0.1 - k * 0.25)
		var fs := lerpf(f0, tgt, op)
		var zl := HH + (0.3 * k * op if away_rear else 0.3 * (n - 1 - k) * op)
		var fe := fs + tl - 0.05
		var ref := Vector3((fs + fe) * 0.5, 0.0, zl + 0.6)
		var sl: Array = L.rp(ROOF)
		# sloped back, glazed vertical face toward the doors (+f), gable ends
		M.face(pt, T, [Vector3(fs, -HR, zl), Vector3(fs, HR, zl), Vector3(fe, HR, zl + TOOTH_H), Vector3(fe, -HR, zl + TOOTH_H)], ref, sl)
		M.face(pt, T, [Vector3(fe, -HR, zl), Vector3(fe, HR, zl), Vector3(fe, HR, zl + TOOTH_H), Vector3(fe, -HR, zl + TOOTH_H)], ref, L.rp(STEEL_D))
		for sd: float in [-1.0, 1.0]:
			M.face(pt, T, [Vector3(fs, sd * HR, zl), Vector3(fe, sd * HR, zl), Vector3(fe, sd * HR, zl + TOOTH_H)], ref, L.rp(WALL_D))
		M.face(pt, T, [Vector3(fs, -HR, zl), Vector3(fe, -HR, zl), Vector3(fe, HR, zl), Vector3(fs, HR, zl)], ref, sl)
		var nm := 10
		for j in nm:   # glazing: mullioned panes on the vertical face
			var r0 := -HR + 0.4 + j * (2.0 * HR - 0.8) / nm
			var r1 := r0 + (2.0 * HR - 0.8) / nm - 0.12
			var col := WIN_LIT if night else GLASS
			if broken and (j * 7 + k * 3) % 5 == 0:
				col = HOLE
			M.dpoly(pt, T, [Vector3(fe + 0.02, r0, zl + 0.25), Vector3(fe + 0.02, r1, zl + 0.25), Vector3(fe + 0.02, r1, zl + TOOTH_H - 0.2), Vector3(fe + 0.02, r0, zl + TOOTH_H - 0.2)], col, Vector3(1, 0, 0))
			if col == GLASS:
				M.dline(pt, T, Vector3(fe + 0.03, r0 + 0.1, zl + TOOTH_H - 0.4), Vector3(fe + 0.03, r0 + 0.35, zl + TOOTH_H - 0.7), GLASS_HI, Vector3(1, 0, 0))
		for j in 7:   # standing seams on the slope
			var rr := -HR + 1.0 + j * 2.2
			M.dline(pt, T, Vector3(fs + 0.1, rr, zl + 0.08), Vector3(fe - 0.1, rr, zl + TOOTH_H - 0.05), SEAM, Vector3(-0.5, 0, 1))
		if op < 0.5 and k % 2 == 1:   # roof ventilators
			L.cylz(pt, T, fs + tl * 0.35, 5.2, zl + TOOTH_H * 0.35, zl + TOOTH_H * 0.35 + 0.7, 0.4, L.rp(STEEL_D), 8)
			M.dpx(pt, T, Vector3(fs + tl * 0.35, 5.2, zl + TOOTH_H * 0.35 + 0.72), DARK, Vector3(0, 0, 1))
	if op < 0.5:
		V._team(pt, T, -1.0, 1.0, 1.2, HH + 1.25)
	for c: Vector3 in [Vector3(HF0, -HR, HH + 0.2), Vector3(HF0, HR, HH + 0.2), Vector3(HF1, -HR, HH + TOOTH_H), Vector3(HF1, HR, HH + TOOTH_H)]:
		M.dpx(pt, T, c, RED, Vector3(0, 0, 1))


# ------------------------------------------------------------------ goliath crane on ground rails (shipyard style)
## Two ground rails run beside the hall (r = +-RAIL_R) from behind the hall to the front wall; tier 3 lays them on out
## over the apron. A rigid A-frame leg on one side, a hinged flexible leg on the other (so the span can breathe), a box
## girder with walkway and handrails across at 16 m, a trolley with twin hoist drums and a machinery house; cable reel
## drum on the rigid leg, rail stops at the ends, travel beacons. Fully automated: no cab. It lifts through the open
## roof (turret, missile crates) and parks behind the hall.
const RAIL_R := 8.7     # left rail (r = -RAIL_R), between the hall and the foundry side
const RAIL_RR := 17.4   # right rail out past the rack depot: the goliath spans hall + depot, over the transfer runway


static func _ry(sd: float) -> float:
	return -RAIL_R if sd < 0.0 else RAIL_RR
const CRANE_TOP := 16.0


static func _crane(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2.6)
	var tier := int(f(a, "tier", 1.0))
	var ph := f(a, "ph")
	var rf0 := HF0 + 1.5
	var rf1 := 27.4 if tier >= 3 else HF1 + 1.0
	for sd: float in [-1.0, 1.0]:   # rails on a concrete ground beam, end stops
		var y := _ry(sd)
		_bx(pt, T, rf0, rf1, y - 0.55, y + 0.55, 0.12, 0.22, L.rp(CONC_D))
		for dy: float in [-0.35, 0.35]:
			_bx(pt, T, rf0, rf1, y + dy - 0.06, y + dy + 0.06, 0.22, 0.32, L.rp(STEEL))
		for fe: float in [rf0, rf1]:
			_bx(pt, T, fe - 0.3, fe + 0.3, y - 0.6, y + 0.6, 0.22, 1.0, L.rp(HAZ))
			M.dline(pt, T, Vector3(fe + 0.31 * signf(fe), y - 0.5, 0.6), Vector3(fe + 0.31 * signf(fe), y + 0.5, 0.6), DARK, Vector3(signf(fe), 0, 0))
		for k in int((rf1 - rf0) / 2.0):   # sleeper bolts
			M.dpx(pt, T, Vector3(rf0 + 1.0 + k * 2.0, y, 0.23), DARK, Vector3(0, 0, 1))
	# position by state
	var cf := HF0 + 3.2
	if f(a, "asm") >= 3.0 or f(a, "repair") > 0.0:
		cf = JPOS.x
	if a.has("crane_f"):
		cf = f(a, "crane_f")
	var sag := 0.4 if f(a, "dmg") > 0.0 else 0.0
	var top := CRANE_TOP
	for sd: float in [-1.0, 1.0]:
		var y := _ry(sd)
		var rigid := sd > 0.0
		# bogies: two wheel trucks per leg with drive motors
		for e: float in [-1.0, 1.0]:
			var bf := cf + e * 2.2
			_bx(pt, T, bf - 0.9, bf + 0.9, y - 0.5, y + 0.5, 0.32, 1.1, L.rp(CRANE_D))
			for w: float in [-0.5, 0.5]:
				L.cylr(pt, T, bf + w, 0.55, y - 0.55, y + 0.55, 0.28, L.rp(DARK), 8)
			L.cylr(pt, T, bf, 0.9, y - sd * 0.85, y - sd * 0.5, 0.22, L.rp(STEEL_D), 8)   # drive motor (inner face)
			M.dpx(pt, T, Vector3(bf + e * 0.91, y, 0.9), AMBER if (int(ph * 8.0) + int(e)) % 2 == 0 else ROBOT_D, Vector3(e, 0, 0))   # travel beacon
		_bx(pt, T, cf - 3.2, cf + 3.2, y - 0.45, y + 0.45, 1.1, 1.7, L.rp(CRANE))   # sill beam
		# legs: rigid A-frame (two box legs + cross bracing) or flexible (one tapered leg, hinged at the top)
		var t := top - (sag if sd < 0.0 else 0.0)
		if rigid:
			for e: float in [-1.0, 1.0]:
				L.beam(pt, T, Vector3(cf + e * 2.8, y, 1.7), Vector3(cf + e * 0.7, y, t - 0.2), 0.7, 0.8, L.rp(CRANE))
			for k in 4:   # K-bracing
				var z0 := 3.0 + k * 3.0
				var w0 := 2.8 - (z0 - 1.7) / (t - 1.9) * 2.1
				var w1 := 2.8 - (z0 + 3.0 - 1.7) / (t - 1.9) * 2.1
				L.beam(pt, T, Vector3(cf - w0, y, z0), Vector3(cf + w1, y, minf(z0 + 3.0, t - 0.6)), 0.25, 0.25, L.rp(CRANE_D))
			# cable reel drum + festoon box on the rigid leg
			L.cylr(pt, T, cf - 2.6, 3.2, y - 1.25, y - 0.45, 0.95, L.rp(STEEL_D), 12)   # reel on the inner face (plot edge outside)
			M.dline(pt, T, Vector3(cf - 2.6, y - 1.26, 2.3), Vector3(cf - 2.6, y - 1.26, 4.1), HAZ, Vector3(0, -1, 0))
			L.rod(pt, T, Vector3(cf - 2.6, y - 0.85, 2.25), Vector3(cf - 2.6, y - 0.85, 0.3), 0.07, L.rp(DARK), 4)   # power cable down to the trench
			# access ladder cage up the leg (for robots' maintenance drones: rungs only)
			for k in 10:
				M.dline(pt, T, Vector3(cf + 2.6 - k * 0.2, y + sd * 0.41, 2.0 + k * 1.3), Vector3(cf + 2.9 - k * 0.2, y + sd * 0.41, 2.0 + k * 1.3), STEEL, Vector3(0, sd, 0))
		else:
			L.beam(pt, T, Vector3(cf, y, 1.7), Vector3(cf, y, t - 0.6), 1.0, 1.2, L.rp(CRANE))
			L.beam(pt, T, Vector3(cf - 2.8, y, 1.7), Vector3(cf - 0.5, y, 5.5), 0.4, 0.4, L.rp(CRANE_D))   # stays
			L.beam(pt, T, Vector3(cf + 2.8, y, 1.7), Vector3(cf + 0.5, y, 5.5), 0.4, 0.4, L.rp(CRANE_D))
			L.cylr(pt, T, cf, t - 0.45, y - 0.6, y + 0.6, 0.35, L.rp(STEEL_D), 10)   # top hinge pin
		M.dpx(pt, T, Vector3(cf, y + sd * 0.62, t - 1.0), RED, Vector3(0, sd, 0))
	# main girder: box section with a walkway and handrails on the near side, end carriages
	var g0 := Vector3(cf, -RAIL_R - 0.9, top - sag)
	var g1 := Vector3(cf, RAIL_RR + 0.9, top)
	L.beam(pt, T, g0 + Vector3(0, 0, 0.7), g1 + Vector3(0, 0, 0.7), 1.6, 1.4, L.rp(CRANE))
	for k in 14:   # stiffener ribs on both faces
		var q := g0.lerp(g1, (k + 0.5) / 14.0)
		M.dline(pt, T, q + Vector3(0.81, 0, 0.05), q + Vector3(0.81, 0, 1.35), CRANE_D, Vector3(1, 0, 0))
		M.dline(pt, T, q + Vector3(-0.81, 0, 0.05), q + Vector3(-0.81, 0, 1.35), CRANE_D, Vector3(-1, 0, 0))
	M.dline(pt, T, g0 + Vector3(0.82, 0, 0.25), g1 + Vector3(0.82, 0, 0.25), HAZ, Vector3(1, 0, 0))
	_bx(pt, T, cf + 0.8, cf + 1.6, g0.y, g1.y, top + 1.35, top + 1.45, L.rp(STEEL_D))   # walkway grating
	for k in 9:   # handrail posts + rail
		var q2 := Vector3(cf + 1.55, lerpf(g0.y, g1.y, k / 8.0), top + 1.45)
		L.rod(pt, T, q2, q2 + Vector3(0, 0, 1.0), 0.03, L.rp(HAZ), 3)
	L.rod(pt, T, Vector3(cf + 1.55, g0.y, top + 2.45), Vector3(cf + 1.55, g1.y, top + 2.45), 0.03, L.rp(HAZ), 3)
	# trolley: frame on the girder rails, twin hoist drums, machinery house with louvres, sensor mast
	var ty := 0.0
	_bx(pt, T, cf - 1.4, cf + 1.4, ty - 1.6, ty + 1.6, top + 1.4, top + 1.9, L.rp(STEEL_D))
	for dy: float in [-0.8, 0.8]:
		L.cylr(pt, T, cf - 0.6, top + 2.3, ty + dy - 0.55, ty + dy + 0.55, 0.42, L.rp(DARK), 10)
		M.dline(pt, T, Vector3(cf - 1.0, ty + dy + 0.56, top + 2.3), Vector3(cf - 0.2, ty + dy + 0.56, top + 2.3), STEEL, Vector3(0, 1, 0))
	_bx(pt, T, cf - 0.1, cf + 1.4, ty - 1.4, ty + 1.4, top + 1.9, top + 3.4, L.rp(Color8(206, 160, 46)), Vector3(0.0, 0.0, 0.1))   # machinery house
	for k in 4:
		M.dline(pt, T, Vector3(cf + 1.41, ty - 1.1 + k * 0.6, top + 2.2), Vector3(cf + 1.41, ty - 1.1 + k * 0.6, top + 3.1), CRANE_D, Vector3(1, 0, 0))
	L.rod(pt, T, Vector3(cf + 0.6, ty + 1.1, top + 3.4), Vector3(cf + 0.6, ty + 1.1, top + 4.4), 0.04, L.rp(DARK), 3)
	M.dpx(pt, T, Vector3(cf + 0.6, ty + 1.1, top + 4.45), AMBER if int(ph * 8.0) % 2 == 0 else RED, Vector3(0, 0, 1))
	_team_band(pt, T, cf, g0, g1)
	# hoist: four falls of wire to a hook block, the load by state
	var hz := top - 3.0
	var load := ""
	var off := 0.1 + 3.4 * (1.0 - clampf(f(a, "hoist", 0.53), 0.0, 1.0))   # turret height above its ring (hoist 1 = seated)
	if f(a, "asm") >= 3.0 and f(a, "asm") < 4.0:
		hz = 5.0 + off
		load = "turret"
	elif f(a, "repair") > 0.0:
		hz = 7.4
		load = "crate"
	for dy: float in [-0.45, -0.15, 0.15, 0.45]:
		L.rod(pt, T, Vector3(cf - 0.6, ty + dy, top + 0.05), Vector3(cf - 0.6, ty + dy, hz + 0.45), 0.025, L.rp(DARK), 3)
	_bx(pt, T, cf - 1.0, cf - 0.2, ty - 0.6, ty + 0.6, hz, hz + 0.5, L.rp(HAZ))   # hook block with sheaves
	L.cylr(pt, T, cf - 0.6, hz + 0.25, ty - 0.62, ty + 0.62, 0.22, L.rp(STEEL_D), 8)
	L.rod(pt, T, Vector3(cf - 0.6, ty, hz), Vector3(cf - 0.6, ty, hz - 0.4), 0.08, L.rp(STEEL), 4)
	if load == "turret":   # lifting beam + four slings to the turret's lifting eyes
		_bx(pt, T, cf - 1.9, cf + 0.7, ty - 0.12, ty + 0.12, hz - 0.65, hz - 0.4, L.rp(HAZ))
		var Tb: Dictionary = V._piv(M.sub(T, JPOS + Vector3(0, 0, off)), J.C, 0.0, 0.0, 0.0, 0.25)
		J._turret(S, Tb, {})
		for c: Vector3 in [Vector3(-0.85, 0.95, 0), Vector3(-0.85, -0.95, 0), Vector3(-3.7, 0.8, 0), Vector3(-3.7, -0.8, 0)]:
			L.rod(pt, T, Vector3(cf - 0.6 + c.x * 0.3, ty + c.y * 0.3, hz - 0.65), JPOS + Vector3(c.x + 1.8, c.y, 5.2 + off), 0.02, L.rp(DARK), 3)
	elif load == "crate":
		_bx(pt, T, cf - 1.3, cf + 0.1, ty - 0.55, ty + 0.55, hz - 1.4, hz - 0.5, L.rp(OLIVE))
		M.dline(pt, T, Vector3(cf + 0.11, ty - 0.4, hz - 0.95), Vector3(cf + 0.11, ty + 0.4, hz - 0.95), HAZ, Vector3(1, 0, 0))
		for dy: float in [-0.5, 0.5]:
			L.rod(pt, T, Vector3(cf - 0.6, ty, hz - 0.4), Vector3(cf - 0.6 + dy, ty + dy, hz - 0.5), 0.02, L.rp(DARK), 3)


static func _team_band(pt: Dictionary, T: Dictionary, cf: float, g0: Vector3, g1: Vector3) -> void:
	M.dpoly(pt, T, [Vector3(cf - 0.8, -1.2, g1.z + 1.41), Vector3(cf + 0.8, -1.2, g1.z + 1.41), Vector3(cf + 0.8, 1.2, g1.z + 1.41), Vector3(cf - 0.8, 1.2, g1.z + 1.41)], TEAMG, Vector3(0, 0, 1), true)


# ------------------------------------------------------------------ inside: cradle, arms, weapons bay, wall services
static func _interior(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.3)
	for e: Array in [[-4.8, 4.6, -5.2, -5.2], [-4.8, 4.6, 5.2, 5.2], [-4.8, -4.8, -5.2, 5.2], [4.6, 4.6, -5.2, 5.2]]:
		M.dline(pt, T, JPOS + Vector3(e[0], e[2], 0.14), JPOS + Vector3(e[1], e[3], 0.14), HAZ, Vector3(0, 0, 1))
	M.dline(pt, T, JPOS + Vector3(4.6, 0, 0.14), Vector3(HF1, 0, 0.14), WHITE, Vector3(0, 0, 1))
	if f(a, "roof") <= 0.5 and f(a, "doors") <= 0.0:
		return
	var ph := f(a, "ph")
	var asm := int(f(a, "asm", 0.0))
	var rep := f(a, "repair") > 0.0
	for sd: float in [-1.0, 1.0]:   # services on the inside of the far walls
		if not _cam(T, Vector3(0, sd, 0)):
			var y := sd * (HR - 0.45)
			L.rod(pt, T, Vector3(HF0 + 0.5, y, HH - 1.2), Vector3(HF1 - 0.5, y, HH - 1.2), 0.35, L.rp(STEEL), 8)   # vent duct
			for k in 6:
				L.cylr(pt, T, HF0 + 1.5 + k * 3.0, HH - 1.2, y - 0.4, y + 0.4, 0.42, L.rp(STEEL_D), 8)
			_bx(pt, T, HF0 + 0.5, HF1 - 0.5, y - 0.2, y + 0.2, 6.6, 6.75, L.rp(DARK))   # cable tray
			for k in 3:
				var fx := HF0 + 3.0 + k * 5.5
				M.dpoly(pt, T, [Vector3(fx, y - sd * 0.15, 3.2), Vector3(fx + 1.6, y - sd * 0.15, 3.2), Vector3(fx + 1.6, y - sd * 0.15, 4.2), Vector3(fx, y - sd * 0.15, 4.2)], Color8(30, 60, 70), Vector3(0, -sd, 0))
				for j in 4:
					M.dline(pt, T, Vector3(fx + 0.2 + j * 0.35, y - sd * 0.16, 3.4), Vector3(fx + 0.2 + j * 0.35, y - sd * 0.16, 3.5 + 0.15 * ((j + k + int(ph * 8.0)) % 4)), GLOW, Vector3(0, -sd, 0))
	_weapons_bay(S, T, a)
	# research server bank along the inside of the left wall
	for k in 6:
		var fx := HF0 + 2.0 + k * 1.1
		_bx(pt, T, fx, fx + 0.9, -HR + 0.35, -HR + 1.15, 0.12, 2.4, L.rp(DARK))
		for j in 5:
			var lit := (f(a, "research") > 0.0 and (j + k + int(ph * 8.0)) % 2 == 0) or (j + k) % 4 == 0
			M.dpx(pt, T, Vector3(fx + 0.45, -HR + 1.16, 0.5 + j * 0.4), (GLOW if (j + k) % 2 == 0 else GREEN) if lit else STEEL_D, Vector3(0, 1, 0))
	var cz := 2.95
	_bx(pt, T, JPOS.x - 1.6, JPOS.x + 1.4, -0.7, 0.7, 0.12, cz - 0.3, L.rp(STEEL_D))
	for c: Vector2 in [Vector2(-1.8, -1.2), Vector2(-1.8, 1.2), Vector2(1.5, -1.2), Vector2(1.5, 1.2)]:
		L.beam(pt, T, Vector3(JPOS.x + c.x * 1.3, c.y * 1.6, 0.12), Vector3(JPOS.x + c.x, c.y, cz - 0.05), 0.3, 0.3, L.rp(HAZ))
	_bx(pt, T, JPOS.x - 1.8, JPOS.x + 1.6, -1.3, 1.3, cz - 0.3, cz - 0.02, L.rp(DARK))
	if asm >= 1 or rep:
		var ja := {"asm": float(asm if not rep else 9), "no_prop": 1.0}
		if rep:
			ja["dmg"] = 1.0
			ja["ml_load"] = 0.5
		J.juggernaut(S, M.sub(T, JPOS), ja)
	var tg := [Vector3(3.6, -2.8, 2.0), Vector3(3.6, 2.8, 2.0), Vector3(-3.4, -2.6, 2.4), Vector3(-3.4, 2.6, 2.4)]
	if asm >= 1 and asm < 3:
		tg = [Vector3(1.6, -1.7, 3.2), Vector3(1.6, 1.7, 3.2), Vector3(-2.2, -1.6, 3.3), Vector3(-2.2, 1.6, 3.3)]
	if rep:
		tg = [Vector3(1.2, -1.9, 3.4), Vector3(0.4, 1.9, 3.6), Vector3(-2.0, -2.2, 3.0), Vector3(-1.5, 1.4, 4.4)]
	var bases := [JPOS + Vector3(4.4, -5.4, 0.12), JPOS + Vector3(4.4, 5.4, 0.12), JPOS + Vector3(-5.0, -5.4, 0.12), JPOS + Vector3(-5.0, 5.4, 0.12)]
	for k in 4:
		var active := (asm >= 1 or rep) and f(a, "arms_off") <= 0.0
		var wob := Vector3(0.25 * sin(TAU * ph + k), 0.2 * cos(TAU * ph + k * 2.0), 0.15 * sin(TAU * ph * 2.0 + k))
		var t: Vector3 = (tg[k] as Vector3) + JPOS + wob if active else (bases[k] as Vector3) + Vector3(0, -signf((bases[k] as Vector3).y) * 1.2, 2.6)
		_robot_arm(S, T, bases[k], t, active and (k + int(ph * 8.0)) % 2 == 0, int(ph * 8.0) + k)


static func _robot_arm(S: Array, T: Dictionary, base: Vector3, tgt: Vector3, spark: bool, seed: int) -> void:
	var pt := M.part(S, 1.5)
	L.cylz(pt, T, base.x, base.y, base.z, base.z + 0.4, 0.65, L.rp(DARK), 10)
	L.cylz(pt, T, base.x, base.y, base.z + 0.4, base.z + 1.1, 0.45, L.rp(ROBOT), 10)
	M.dline(pt, T, base + Vector3(-0.66, 0, 0.2), base + Vector3(0.66, 0, 0.2), HAZ, Vector3(0, 0, 1))
	var sh := base + Vector3(0, 0, 1.4)
	var d := tgt - sh
	var tool := tgt - d.normalized() * 0.55
	var el: Vector3 = V._ik(sh, tool, 2.3, 2.1, Vector3(0, 0, 1))
	L.cylr(pt, T, sh.x, sh.z, sh.y - 0.4, sh.y + 0.4, 0.38, L.rp(ROBOT_D), 10)
	L.beam(pt, T, sh, el, 0.42, 0.5, L.rp(ROBOT))
	L.cylz(pt, T, el.x, el.y, el.z - 0.3, el.z + 0.3, 0.3, L.rp(ROBOT_D), 8)
	L.beam(pt, T, el, tool, 0.32, 0.36, L.rp(ROBOT))
	L.rod(pt, T, tool, tgt, 0.09, L.rp(DARK), 5)
	L.rod(pt, T, sh + Vector3(0, 0, 0.4), el + Vector3(0, 0, 0.35), 0.04, L.rp(DARK), 3)
	M.dpx(pt, T, sh + Vector3(0.0, 0.0, 0.45), AMBER, Vector3(0, 0, 1))
	if spark:
		for k in 8:
			var an := k * 0.9 + seed * 1.3
			M.dpx(pt, T, tgt + Vector3(cos(an) * (0.12 + 0.07 * k), sin(an) * 0.22, -0.05 * k), HOT if k % 2 == 0 else WHITE, Vector3(0, 0, 1))
		M.dpx(pt, T, tgt, WHITE, Vector3(0, 0, 1))


static func _weapons_bay(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1.2)
	var f0 := HF0 + 0.7
	for k in 3:   # barrel rack along the left rear corner
		L.cylf(pt, T, f0, f0 + 3.6, 0.15, 0.5 + k * 0.5, L.rp(DARK), 8, {}, -1.0, -6.6)
	_bx(pt, T, f0 + 0.3, f0 + 0.5, -7.1, -6.1, 0.12, 1.9, L.rp(STEEL_D))
	_bx(pt, T, f0 + 3.0, f0 + 3.2, -7.1, -6.1, 0.12, 1.9, L.rp(STEEL_D))
	_bx(pt, T, f0 + 0.5, f0 + 2.0, 6.0, 7.0, 0.12, 1.0, L.rp(STEEL_D))   # launcher pods on a shelf
	for k in 2:
		_bx(pt, T, f0 + 0.6 + k * 0.75, f0 + 1.25 + k * 0.75, 6.15, 6.85, 1.0, 1.35, L.rp(DARK))
		M.dpx(pt, T, Vector3(f0 + 1.26 + k * 0.75, 6.5, 1.18), Color8(206, 92, 70), Vector3(1, 0, 0))
	for k in 4:   # missile crates
		var c := Vector3(f0 + 3.0 + (k % 2) * 1.6, 6.3, 0.12 + (k / 2) * 0.9)
		_bx(pt, T, c.x - 0.7, c.x + 0.7, c.y - 0.6, c.y + 0.6, c.z, c.z + 0.85, L.rp(OLIVE))
		M.dline(pt, T, Vector3(c.x + 0.71, c.y - 0.35, c.z + 0.45), Vector3(c.x + 0.71, c.y + 0.35, c.z + 0.45), HAZ, Vector3(1, 0, 0))


# ------------------------------------------------------------------ foundry (left rear): furnace, press, mill, stacks, bridge
static func _foundry(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.7)
	var ph := f(a, "ph")
	var night := f(a, "night") > 0.0
	var fl := 0.5 + 0.5 * sin(TAU * ph * 2.0)
	var r0 := -17.6
	var r1 := -10.0
	L.bx(pt, T, -19.6, -11.0, r0, r1, 0.12, 7.0, L.rp(WALL_D))
	L.bx(pt, T, -18.8, -12.0, r0 + 1.6, r1 - 1.6, 7.0, 8.6, L.rp(WALL_D))   # monitor roof
	for k in 6:
		M.dpoly(pt, T, [Vector3(-18.6 + k * 1.1, r1 - 1.59, 7.3), Vector3(-17.9 + k * 1.1, r1 - 1.59, 7.3), Vector3(-17.9 + k * 1.1, r1 - 1.59, 8.3), Vector3(-18.6 + k * 1.1, r1 - 1.59, 8.3)], FIRE_D if night else GLASS, Vector3(0, 1, 0))
	for k in 7:   # corrugated cladding lines
		M.dline(pt, T, Vector3(-19.4 + k * 1.2, r1 + 0.01, 0.4), Vector3(-19.4 + k * 1.2, r1 + 0.01, 6.8), SEAM, Vector3(0, 1, 0))
	# furnace mouth on the front face, glowing and flickering
	M.dpoly(pt, T, [Vector3(-10.99, -16.2, 0.4), Vector3(-10.99, -12.6, 0.4), Vector3(-10.99, -12.6, 3.4), Vector3(-10.99, -16.2, 3.4)], DARK, Vector3(1, 0, 0))
	M.dpoly(pt, T, [Vector3(-10.98, -15.8, 0.5), Vector3(-10.98, -13.0, 0.5), Vector3(-10.98, -13.0, 2.6 + 0.4 * fl), Vector3(-10.98, -15.8, 2.6 + 0.4 * fl)], FIRE, Vector3(1, 0, 0))
	M.dpoly(pt, T, [Vector3(-10.97, -15.2, 0.6), Vector3(-10.97, -13.6, 0.6), Vector3(-10.97, -13.6, 1.6 + 0.3 * fl), Vector3(-10.97, -15.2, 1.6 + 0.3 * fl)], MOLTEN, Vector3(1, 0, 0))
	L.bx(pt, T, -11.0, -10.4, -16.6, -12.2, 3.4, 4.0, L.rp(DARK))   # hood
	# plate press: two columns, crown, ram coming down on a glowing plate
	var pz := 3.4 - 1.2 * clampf(sin(TAU * ph) * 1.4, 0.0, 1.0)
	for rr: float in [-17.2, -14.4]:
		L.bx(pt, T, -9.6, -8.8, rr - 0.4, rr + 0.4, 0.12, 5.2, L.rp(STEEL_D))
	L.bx(pt, T, -9.8, -8.6, -17.6, -14.0, 5.2, 6.0, L.rp(STEEL_D))
	L.bx(pt, T, -9.6, -8.8, -16.6, -15.0, pz, 5.2, L.rp(STEEL))
	L.bx(pt, T, -9.8, -8.6, -17.0, -14.6, 0.12, 1.2, L.rp(DARK))
	M.dpoly(pt, T, [Vector3(-9.7, -16.8, 1.21), Vector3(-8.7, -16.8, 1.21), Vector3(-8.7, -14.8, 1.21), Vector3(-9.7, -14.8, 1.21)], MOLTEN if fl > 0.3 else FIRE_D, Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(-8.59, -17.5, 0.4), Vector3(-8.59, -14.1, 0.4), HAZ, Vector3(1, 0, 0))
	# rolling mill: roller line carrying a glowing slab toward the conveyor bridge
	_bx(pt, T, -10.0, -2.6, -12.6, -10.6, 0.12, 0.78, L.rp(DARK))
	for k in 12:
		L.cylr(pt, T, -9.6 + k * 0.6, 0.95, -12.4, -10.8, 0.22, L.rp(STEEL_D), 8)
	var sx := -9.4 + 5.4 * ph   # slab running down the mill
	M.dpoly(pt, T, [Vector3(sx, -12.2, 1.2), Vector3(sx + 1.4, -12.2, 1.2), Vector3(sx + 1.4, -11.0, 1.2), Vector3(sx, -11.0, 1.2)], MOLTEN, Vector3(0, 0, 1))
	L.bx(pt, T, -6.0, -4.8, -12.8, -10.4, 1.4, 2.6, L.rp(STEEL_D))   # roll stand
	L.cylr(pt, T, -5.4, 1.65, -12.6, -10.6, 0.25, L.rp(STEEL), 8)
	# covered conveyor bridge up into the hall port
	L.bx(pt, T, HF0 - 1.6, HF0, -10.0, -5.6, 5.6, 7.0, L.rp(WALL_D))   # covered conveyor bridge into the hall's rear wall
	for k in 4:
		M.dpoly(pt, T, [Vector3(HF0 - 1.6 + k * 0.4, -10.01, 5.9), Vector3(HF0 - 1.3 + k * 0.4, -10.01, 5.9), Vector3(HF0 - 1.3 + k * 0.4, -10.01, 6.6), Vector3(HF0 - 1.6 + k * 0.4, -10.01, 6.6)], FIRE_D if (k + int(ph * 8.0)) % 4 == 0 else (WIN_LIT if night else GLASS), Vector3(0, -1, 0))
	L.beam(pt, T, Vector3(HF0 - 0.8, -9.6, 0.12), Vector3(HF0 - 0.8, -9.6, 5.6), 0.4, 0.4, L.rp(STEEL_D))
	M.dpoly(pt, T, [Vector3(HF0 - 0.01, -9.0, 5.8), Vector3(HF0 - 0.01, -6.0, 5.8), Vector3(HF0 - 0.01, -6.0, 6.8), Vector3(HF0 - 0.01, -9.0, 6.8)], HOLE, Vector3(-1, 0, 0))
	# twin striped stacks with smoke
	for c: Vector2 in [Vector2(-18.4, -16.4), Vector2(-18.4, -13.4)]:
		L.cylz(pt, T, c.x, c.y, 0.12, 8.6, 0.64, L.rp(STEEL_D), 10)
		for k in 8:
			var z0 := 8.6 + k * 1.1
			L.cylz(pt, T, c.x, c.y, z0, z0 + 1.1, 0.62 - k * 0.015, L.rp(RED if k % 2 == 1 else WHITE), 10)
		L.cylz(pt, T, c.x, c.y, 17.4, 17.7, 0.7, L.rp(DARK), 10)
		M.dpx(pt, T, Vector3(c.x, c.y, 17.72), RED, Vector3(0, 0, 1))
		for j in 3:   # smoke puffs rising and drifting with the loop, thinning out
			var t := fposmod(ph + j / 3.0, 1.0)
			_puff(pt, T, Vector3(c.x + 1.8 * t, c.y + 0.5 * t, 18.0 + 2.6 * t), 0.45 + 0.75 * t, SMOKE.lerp(Color8(186, 184, 178), t))
	# hot-metal ladle crossing on its rail
	L.bx(pt, T, -10.8, -10.2, -17.4, -12.0, 5.6, 5.9, L.rp(STEEL_D))
	L.cylz(pt, T, -10.5, -13.0 - 3.0 * ph, 3.6, 4.6, 0.55, L.rp(DARK), 10, {}, 0.7)
	M.dpx(pt, T, Vector3(-10.5, -13.0 - 3.0 * ph, 4.62), MOLTEN, Vector3(0, 0, 1))


# ------------------------------------------------------------------ rear delivery dock
static func _dock(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.6)
	for dd: Array in DOCK_DOORS:   # dock levellers + bumpers
		_bx(pt, T, HF0 - 2.2, HF0, float(dd[0]) + 0.2, float(dd[1]) - 0.2, 0.12, 1.2, L.rp(CONC_D))
		for e: float in [float(dd[0]) + 0.3, float(dd[1]) - 0.3]:
			_bx(pt, T, HF0 - 2.4, HF0 - 2.2, e - 0.15, e + 0.15, 0.4, 1.0, L.rp(DARK))
		M.dline(pt, T, Vector3(HF0 - 2.21, float(dd[0]) + 0.3, 1.21), Vector3(HF0 - 2.21, float(dd[1]) - 0.3, 1.21), HAZ, Vector3(0, 0, 1))
	var tr0 := HF0 - 2.5   # a supply trailer backed up to the left door
	_bx(pt, T, tr0 - 6.4, tr0, -5.2, -2.0, 1.2, 4.2, L.rp(Color8(176, 172, 160)), Vector3(0.0, 0.0, 0.05))
	for k in 4:
		M.dline(pt, T, Vector3(tr0 - 6.2 + k * 1.6, -5.21, 1.4), Vector3(tr0 - 6.2 + k * 1.6, -5.21, 4.0), Color8(150, 148, 138), Vector3(0, -1, 0))
	for fx: float in [tr0 - 5.6, tr0 - 4.6]:
		for sd: float in [-5.25, -1.95]:
			L.cylr(pt, T, fx, 0.55, sd - 0.15, sd + 0.15, 0.45, L.rp(Color8(40, 40, 38)), 10)
	_bx(pt, T, tr0 - 2.0, tr0 - 1.6, -4.6, -2.6, 0.12, 1.2, L.rp(DARK))
	M.dline(pt, T, Vector3(HF0 - 7.0, -6.0, 0.17), Vector3(HF0 - 7.0, 6.0, 0.17), HAZ, Vector3(0, 0, 1))


# ------------------------------------------------------------------ power plant + cooling towers (right rear)
static func _power(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.6)
	var ph := f(a, "ph")
	L.bx(pt, T, -14.4, -10.4, 10.2, 13.4, 0.12, 5.0, L.rp(WALL_D), Vector3(0.0, 0.0, 0.3))
	for k in 4:
		M.dline(pt, T, Vector3(-14.0 + k * 0.9, 13.41, 1.8), Vector3(-14.0 + k * 0.9, 13.41, 4.2), DARK, Vector3(0, 1, 0))
	for k in 3:
		L.bx(pt, T, -10.2, -9.0, 10.4 + k * 1.1, 11.2 + k * 1.1, 0.12, 1.6, L.rp(STEEL_D))
	var towers := [Vector2(-7.6, 14.9), Vector2(-7.6, 11.9)]
	if f(a, "tier", 1.0) >= 2.0:
		towers.append(Vector2(-4.9, 14.9))
		towers.append(Vector2(-4.9, 11.9))
	for i in towers.size():
		var c: Vector2 = towers[i]
		L.cylz(pt, T, c.x, c.y, 0.12, 4.3, 1.35, L.rp(CONC), 14, {}, 1.0)
		L.cylz(pt, T, c.x, c.y, 4.3, 6.9, 1.0, L.rp(CONC), 14, {}, 1.18)
		L.cylz(pt, T, c.x, c.y, 6.9, 7.1, 1.22, L.rp(STEEL_D), 14)
		M.dpx(pt, T, Vector3(c.x, c.y, 7.12), DARK, Vector3(0, 0, 1))
		for k in 3:   # fan blades turning
			var an := TAU * ph / 3.0 + k * TAU / 3.0 + i
			M.dline(pt, T, Vector3(c.x, c.y, 7.12), Vector3(c.x + cos(an) * 1.0, c.y + sin(an) * 1.0, 7.12), STEEL, Vector3(0, 0, 1))
		var t := fposmod(ph + i * 0.27, 1.0)
		L.cylz(pt, T, c.x + 0.4 * t, c.y, 7.3 + 1.0 * t, 8.2 + 1.4 * t, 0.85 + 0.4 * t, L.rp(STEAM), 10, {"edge": false}, 1.1 + 0.4 * t)
	for k in 2:   # pipes drop into a covered trench that runs under the crane rail to the hall
		var y := 10.2 + k * 0.45
		L.rod(pt, T, Vector3(-10.4, y, 3.2 - k * 0.6), Vector3(-9.6, y, 3.2 - k * 0.6), 0.18, L.rp(STEEL), 8)
		L.rod(pt, T, Vector3(-9.6, y, 3.2 - k * 0.6), Vector3(-9.6, y, 0.2), 0.18, L.rp(STEEL), 8)
	_bx(pt, T, -10.0, -9.0, HR, 11.0, 0.12, 0.18, L.rp(STEEL_D))   # trench cover plates
	for k in 6:
		M.dline(pt, T, Vector3(-10.0, HR + 0.3 + k * 0.55, 0.19), Vector3(-9.0, HR + 0.3 + k * 0.55, 0.19), DARK, Vector3(0, 0, 1))


# ------------------------------------------------------------------ control tower (right rear corner): automated, no crew
static func _tower(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.7)
	var ph := f(a, "ph")
	var night := f(a, "night") > 0.0
	var c := Vector2(-17.6, 15.2)
	L.bx(pt, T, c.x - 2.0, c.x + 2.0, c.y - 2.0, c.y + 2.0, 0.12, 3.0, L.rp(WALL_D), Vector3(0.5, 0.5, 0.5))
	L.bx(pt, T, c.x - 1.2, c.x + 1.2, c.y - 1.2, c.y + 1.2, 3.0, 10.5, L.rp(WALL))
	for k in 5:
		M.dline(pt, T, Vector3(c.x + 1.21, c.y - 1.1, 3.5 + k * 1.4), Vector3(c.x + 1.21, c.y + 1.1, 3.5 + k * 1.4), SEAM, Vector3(1, 0, 0))
		M.dline(pt, T, Vector3(c.x - 1.1, c.y - 1.21, 3.5 + k * 1.4), Vector3(c.x + 1.1, c.y - 1.21, 3.5 + k * 1.4), SEAM, Vector3(0, -1, 0))
	L.bx(pt, T, c.x - 1.8, c.x + 1.8, c.y - 1.8, c.y + 1.8, 10.5, 12.0, L.rp(WALL_D), Vector3(0.0, 0.0, 0.2))
	for e: Array in [[Vector3(c.x + 1.81, c.y - 1.5, 10.9), Vector3(c.x + 1.81, c.y + 1.5, 10.9), Vector3(1, 0, 0)], [Vector3(c.x - 1.5, c.y - 1.81, 10.9), Vector3(c.x + 1.5, c.y - 1.81, 10.9), Vector3(0, -1, 0)],
			[Vector3(c.x - 1.5, c.y + 1.81, 10.9), Vector3(c.x + 1.5, c.y + 1.81, 10.9), Vector3(0, 1, 0)], [Vector3(c.x - 1.81, c.y - 1.5, 10.9), Vector3(c.x - 1.81, c.y + 1.5, 10.9), Vector3(-1, 0, 0)]]:
		var p0: Vector3 = e[0]
		var p1: Vector3 = e[1]
		M.dpoly(pt, T, [p0, p1, p1 + Vector3(0, 0, 0.6), p0 + Vector3(0, 0, 0.6)], WIN_LIT if night else GLASS, e[2])
		for k in 3:
			M.dpx(pt, T, p0.lerp(p1, 0.2 + k * 0.3) + Vector3(0, 0, 0.3), GLOW, e[2])
	var dishes := [[Vector3(c.x, c.y, 13.0), 0.95]]
	if f(a, "tier", 1.0) >= 3.0:
		dishes.append([Vector3(c.x - 1.1, c.y - 1.1, 12.7), 0.6])
	for i in dishes.size():
		var dp: Vector3 = dishes[i][0]
		L.cylz(pt, T, dp.x, dp.y, 12.0, dp.z - 0.4, 0.22, L.rp(STEEL_D), 8)
		M.cyl(pt, M.sub(T, dp, TAU * ph * (1.0 if i == 0 else -1.0), 0.0), Vector3.ZERO, Vector3(1, 0, 0.35), float(dishes[i][1]), 0.06, 12, L.rp(WHITE))
	for k in 3:
		L.rod(pt, T, Vector3(c.x - 1.4 + k * 0.5, c.y + 1.4, 12.0), Vector3(c.x - 1.4 + k * 0.5, c.y + 1.4, 13.8 + k * 0.4), 0.03, L.rp(DARK), 3)
	# research sensor dome (the Juggernaut R&D link): bigger from tier 2, a scanning glow line while researching
	var R := 1.25 if f(a, "tier", 1.0) >= 2.0 else 0.85
	var dc := Vector3(c.x + 0.9, c.y - 0.9, 12.0)
	L.cylz(pt, T, dc.x, dc.y, dc.z, dc.z + 0.25, R + 0.05, L.rp(STEEL_D), 14)
	for k in 4:
		var t := float(k) / 4.0
		L.cylz(pt, T, dc.x, dc.y, dc.z + 0.25 + t * R, dc.z + 0.25 + (t + 0.25) * R, R * cos(t * PI * 0.5), L.rp(WHITE), 14, {}, R * cos((t + 0.25) * PI * 0.5) + 0.04)
	if f(a, "research") > 0.0:
		var an := TAU * ph
		M.dline(pt, T, dc + Vector3(cos(an) * R, sin(an) * R, 0.3), dc + Vector3(-cos(an) * R, -sin(an) * R, 0.3), GLOW, Vector3(0, 0, 1))
		for k in 4:
			M.dpx(pt, T, Vector3(c.x + 1.81, c.y - 1.2 + k * 0.8, 10.7), GLOW, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(c.x - 0.4, c.y + 1.4, 15.0), RED if int(ph * 8.0) % 2 == 0 else Color8(110, 30, 30), Vector3(0, 0, 1))


# ------------------------------------------------------------------ automated rack depot (right side of the hall)
## A tidy high-bay block: two continuous rows of pallet racks (3 bays x 3 levels) either side of a stacker-crane aisle,
## end frames with mesh guards, yellow column protectors, aisle markings. Stock is sorted: near row = legs (bottom),
## turrets (middle), hull plates (top); far row = barrel bundles, launcher pods, crated spares. The stacker crane
## (twin mast on a floor rail, top guide rail, lifting carriage with telescopic forks) brings a part out of the aisle's
## handover point under the transfer crane's runway (see _xfer), which carries it into the hall.
const DEP_F0 := -3.0
const DEP_F1 := 7.8
const AISLE_R := 14.1
const ROW_N := [11.9, 13.1]    # near rack row r range
const ROW_FAR := [15.1, 16.3]  # far rack row r range
const BAY := 3.6
const LEVELS := [0.35, 2.35, 4.35]
const RACK_H := 6.3
const NEAR_STOCK := [0, 1, 2]   # per level, bottom up
const FAR_STOCK := [3, 4, 5]
const UPRIGHT := Color8(60, 92, 140)


static func _depot(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.8)
	var ph := f(a, "ph")
	_bx(pt, T, DEP_F0 - 0.6, DEP_F1 + 0.6, ROW_N[0] - 0.7, ROW_FAR[1] + 0.5, 0.12, 0.2, L.rp(CONC_D))
	for e: Array in [[DEP_F0 - 0.6, DEP_F1 + 0.6, ROW_N[0] - 0.7, ROW_N[0] - 0.7], [DEP_F0 - 0.6, DEP_F1 + 0.6, ROW_FAR[1] + 0.5, ROW_FAR[1] + 0.5]]:
		M.dline(pt, T, Vector3(e[0], e[2], 0.21), Vector3(e[1], e[3], 0.21), HAZ, Vector3(0, 0, 1))
	for sd: float in [-1.0, 1.0]:   # aisle edge lines
		M.dline(pt, T, Vector3(DEP_F0, AISLE_R + sd * 0.85, 0.21), Vector3(DEP_F1 + 1.6, AISLE_R + sd * 0.85, 0.21), WHITE, Vector3(0, 0, 1))
	_bx(pt, T, DEP_F0 - 0.3, DEP_F1 + 1.6, AISLE_R - 0.12, AISLE_R + 0.12, 0.2, 0.32, L.rp(STEEL))   # floor rail
	var nb := int(round((DEP_F1 - DEP_F0) / BAY))
	for ri in 2:
		var row: Array = ROW_N if ri == 0 else ROW_FAR
		var r0 := float(row[0])
		var r1 := float(row[1])
		var stock: Array = NEAR_STOCK if ri == 0 else FAR_STOCK
		for b in nb + 1:   # uprights, bracing, column protectors
			var fx := DEP_F0 + b * BAY
			for rr: float in [r0, r1]:
				_bx(pt, T, fx - 0.09, fx + 0.09, rr - 0.09, rr + 0.09, 0.2, RACK_H, L.rp(UPRIGHT))
				if rr == (r0 if ri == 0 else r1):
					_bx(pt, T, fx - 0.16, fx + 0.16, rr - 0.16, rr + 0.16, 0.2, 0.75, L.rp(HAZ))
			L.beam(pt, T, Vector3(fx, r0, 0.6), Vector3(fx, r1, 2.2), 0.05, 0.05, L.rp(STEEL_D))
			L.beam(pt, T, Vector3(fx, r0, 2.6), Vector3(fx, r1, 4.2), 0.05, 0.05, L.rp(STEEL_D))
			L.beam(pt, T, Vector3(fx, r0, 4.6), Vector3(fx, r1, 6.1), 0.05, 0.05, L.rp(STEEL_D))
		for e: float in [DEP_F0, DEP_F0 + nb * BAY]:   # end frames: mesh guard panels
			var sgn := -1.0 if e == DEP_F0 else 1.0
			M.dpoly(pt, T, [Vector3(e + sgn * 0.1, r0, 0.3), Vector3(e + sgn * 0.1, r1, 0.3), Vector3(e + sgn * 0.1, r1, RACK_H - 0.2), Vector3(e + sgn * 0.1, r0, RACK_H - 0.2)], Color8(54, 58, 60), Vector3(sgn, 0, 0))
			for k in 8:
				M.dline(pt, T, Vector3(e + sgn * 0.11, r0, 0.3 + k * 0.75), Vector3(e + sgn * 0.11, r1, 0.3 + k * 0.75 + 0.4), STEEL, Vector3(sgn, 0, 0))
		for b in nb:
			var fa := DEP_F0 + b * BAY
			var fb := fa + BAY
			for lv in LEVELS.size():
				var z := float(LEVELS[lv])
				for rr: float in [r0, r1]:   # orange beam pairs
					_bx(pt, T, fa + 0.09, fb - 0.09, rr - 0.07, rr + 0.07, z, z + 0.17, L.rp(ROBOT))
				var empty := (b == 0 and lv == 0 and ri == 0)   # the leg slot under the runway, being served
				if not empty:
					_bay_item(S, pt, T, Vector3((fa + fb) * 0.5, (r0 + r1) * 0.5, z + 0.17), int(stock[lv]), r1 - r0)
				var face := r0 - 0.08 if ri == 0 else r1 + 0.08
				M.dpoly(pt, T, [Vector3(fa + 0.3, face, z + 0.02), Vector3(fa + 0.7, face, z + 0.02), Vector3(fa + 0.7, face, z + 0.14), Vector3(fa + 0.3, face, z + 0.14)], WHITE, Vector3(0, -1 if ri == 0 else 1, 0))   # bay label
		_bx(pt, T, DEP_F0, DEP_F0 + nb * BAY, r0 - 0.08, r1 + 0.08, RACK_H, RACK_H + 0.1, L.rp(UPRIGHT))   # top ties
	# stacker crane: carriage on the floor rail, twin mast, top guide, lifting carriage, forks
	L.rod(pt, T, Vector3(DEP_F0 - 0.3, AISLE_R, RACK_H + 0.6), Vector3(DEP_F1 + 1.6, AISLE_R, RACK_H + 0.6), 0.07, L.rp(STEEL_D), 4)
	for fx: float in [DEP_F0 - 0.3, DEP_F1 + 1.6]:
		L.beam(pt, T, Vector3(fx, ROW_N[1], RACK_H + 0.6), Vector3(fx, ROW_FAR[0], RACK_H + 0.6), 0.12, 0.12, L.rp(UPRIGHT))
	var busy := f(a, "asm") >= 1.0 or f(a, "repair") > 0.0
	var xs := xfer_state(ph) if busy else {"lift": 0.5, "onfork": false}
	var sf := XF   # parked at the handover point under the runway
	var lz := float(xs.lift)
	_bx(pt, T, sf - 1.1, sf + 1.1, AISLE_R - 0.45, AISLE_R + 0.45, 0.32, 0.9, L.rp(CRANE))
	for w: float in [-0.75, 0.75]:
		L.cylr(pt, T, sf + w, 0.48, AISLE_R - 0.47, AISLE_R + 0.47, 0.18, L.rp(DARK), 8)
	for dm: float in [-0.8, 0.8]:
		_bx(pt, T, sf + dm - 0.12, sf + dm + 0.12, AISLE_R - 0.2, AISLE_R + 0.2, 0.9, RACK_H + 0.45, L.rp(CRANE))
	_bx(pt, T, sf - 0.95, sf + 0.95, AISLE_R - 0.32, AISLE_R + 0.32, RACK_H + 0.45, RACK_H + 0.7, L.rp(CRANE_D))
	_bx(pt, T, sf - 0.7, sf + 0.7, AISLE_R - 0.55, AISLE_R + 0.55, lz, lz + 0.8, L.rp(STEEL_D))
	var reach := 0.0 if bool(xs.onfork) or lz > 0.6 else 1.2 * (0.5 + 0.5 * sin(TAU * ph))
	for dm: float in [-0.45, 0.45]:   # telescopic forks
		_bx(pt, T, sf + dm - 0.07, sf + dm + 0.07, AISLE_R - 0.55 - reach, AISLE_R + 0.55, lz + 0.04, lz + 0.12, L.rp(DARK))
	if bool(xs.onfork):   # the leg lifted out of its slot to the handover point
		_bay_item(S, pt, T, Vector3(sf, AISLE_R, lz + 0.12), 0, 1.0)
	M.dpx(pt, T, Vector3(sf, AISLE_R - 0.56, lz + 0.6), AMBER if busy and int(ph * 8.0) % 2 == 0 else ROBOT_D, Vector3(0, -1, 0))
	M.dpx(pt, T, Vector3(sf + 1.11, AISLE_R, 0.8), GLOW, Vector3(1, 0, 0))   # lidar


## One stored part on the bay beams at c (bay depth dpt): 0 leg in a cradle, 1 turret on a pallet, 2 hull plates,
## 3 barrel bundle, 4 launcher pods, 5 crated spares.
static func _bay_item(S: Array, pt: Dictionary, T: Dictionary, c: Vector3, kind: int, dpt: float) -> void:
	var pal: Array = L.rp(Color8(132, 104, 70))
	match kind:
		0:
			_bx(pt, T, c.x - 1.5, c.x + 1.5, c.y - 0.5, c.y + 0.5, c.z, c.z + 0.12, L.rp(HAZ))
			L.beam(pt, T, c + Vector3(-1.4, 0, 0.45), c + Vector3(0.1, 0, 0.7), 0.5, 0.55, L.rp(Color8(104, 112, 102)))
			L.beam(pt, T, c + Vector3(0.1, 0, 0.55), c + Vector3(1.3, 0, 0.4), 0.42, 0.42, L.rp(Color8(104, 112, 102)))
			M.cyl(pt, T, c + Vector3(0.1, 0, 0.65), Vector3(0, 1, 0), 0.42, 0.36, 10, L.rp(STEEL_D), {}, PI / 10)
			L.cylz(pt, T, c.x + 1.35, c.y, c.z + 0.12, c.z + 0.36, 0.38, L.rp(DARK), 8)
			M.dline(pt, T, c + Vector3(-1.2, 0.29, 0.9), c + Vector3(0.0, 0.29, 1.0), Color8(70, 150, 190), Vector3(0, 1, 0))
		1:
			_bx(pt, T, c.x - 1.5, c.x + 1.5, c.y - 0.55, c.y + 0.55, c.z, c.z + 0.12, pal)
			J._turret(S, M.sub(T, Vector3(c.x + 0.35, c.y, c.z + 0.12 - 4.2)), {})
		2:
			for k in 4:
				_bx(pt, T, c.x - 1.5, c.x + 1.5, c.y - 0.55, c.y + 0.55, c.z + k * 0.24, c.z + k * 0.24 + 0.15, L.rp(Color8(110, 116, 106)))
				_bx(pt, T, c.x - 1.1, c.x - 0.9, c.y - 0.5, c.y + 0.5, c.z + k * 0.24 + 0.15, c.z + k * 0.24 + 0.24, pal)
		3:
			for k in 3:
				for j in 2:
					L.cylf(pt, T, c.x - 1.5, c.x + 1.5, 0.15, c.z + 0.17 + j * 0.3, L.rp(DARK), 8, {}, -1.0, c.y - 0.33 + k * 0.33)
			for e: float in [-0.8, 0.8]:
				M.dline(pt, T, Vector3(c.x + e, c.y - 0.5, c.z + 0.66), Vector3(c.x + e, c.y + 0.5, c.z + 0.66), HAZ, Vector3(0, 0, 1))
		4:
			_bx(pt, T, c.x - 1.5, c.x + 1.5, c.y - 0.55, c.y + 0.55, c.z, c.z + 0.12, pal)
			for k in 2:
				_bx(pt, T, c.x - 1.3 + k * 1.4, c.x - 0.1 + k * 1.4, c.y - 0.4, c.y + 0.4, c.z + 0.12, c.z + 0.75, L.rp(DARK))
				for j in 4:
					M.dpx(pt, T, Vector3(c.x - 0.09 + k * 1.4, c.y - 0.2 + (j % 2) * 0.4, c.z + 0.32 + (j / 2) * 0.25), Color8(206, 92, 70), Vector3(1, 0, 0))
		_:
			_bx(pt, T, c.x - 1.5, c.x + 1.5, c.y - 0.55, c.y + 0.55, c.z, c.z + 1.4, L.rp(OLIVE))
			M.dline(pt, T, Vector3(c.x - 1.2, c.y + 0.56, c.z + 0.7), Vector3(c.x + 1.2, c.y + 0.56, c.z + 0.7), HAZ, Vector3(0, 1, 0))
			M.dline(pt, T, Vector3(c.x - 1.2, c.y - 0.56, c.z + 0.7), Vector3(c.x + 1.2, c.y - 0.56, c.z + 0.7), HAZ, Vector3(0, -1, 0))


# ------------------------------------------------------------------ rack-to-cradle transfer crane (powered monorail)
## The stacker crane lifts a part out of its bay to the handover point under the runway; a hoist trolley takes it,
## the high roll-up door in the hall's side wall opens, and the trolley runs it in on the monorail to a drop point
## beside the cradle, where the robot arms take over. Runway: an I-beam on two outside A-frame trestles over the
## racks, through the door, onto a small inside portal frame; festoon cable loops along it; the trolley has a drive
## unit, twin hoist, a grab frame with four clamp arms and a lidar. One 8-frame loop = one delivery.
const XF := -1.2                  # runway line (f): over the near rack row's first bay, the handover point, the door
const XR0 := 16.3                 # outer end over the far rack row (the goliath rail runs just outside it)
const XR1 := 5.0                  # inner end beside the cradle, clear of the legs
const XZ := 8.95                  # underside of the runway beam
const XDOOR := [-2.6, 0.2]        # f range of the high door in the right wall
const XDOOR_Z := [3.6, 9.25]      # its sill and head


## 0..1 through one delivery: 0-0.25 stacker lifts the part out, 0.25-0.35 hoist takes it, 0.35-0.8 trolley runs in,
## 0.8-1 lowers it at the drop point. Returns {r: trolley r, hz: hook height, door: 0..1, lift: stacker carriage z,
## onfork: bool, onhook: bool}.
static func xfer_state(ph: float) -> Dictionary:
	var s := {"r": AISLE_R, "hz": 6.9, "door": 0.0, "lift": 0.5, "onfork": true, "onhook": false}
	if ph < 0.25:
		s.lift = lerpf(0.5, 5.2, ph / 0.25)
	elif ph < 0.35:
		s.lift = 5.2
		s.hz = lerpf(6.9, 6.2, (ph - 0.25) / 0.1)
		s.onfork = ph < 0.3
		s.onhook = ph >= 0.3
	elif ph < 0.8:
		var u := (ph - 0.35) / 0.45
		s.lift = lerpf(5.2, 0.5, clampf(u * 2.0, 0.0, 1.0))
		s.onfork = false
		s.onhook = true
		s.r = lerpf(AISLE_R, XR1 + 0.4, u * u * (3.0 - 2.0 * u))
		s.hz = 6.6
		s.door = clampf(sin(PI * clampf((u - 0.1) / 0.75, 0.0, 1.0)) * 1.6, 0.0, 1.0)
	else:
		s.onfork = false
		s.onhook = true
		s.r = XR1 + 0.4
		s.hz = lerpf(6.6, 2.4, (ph - 0.8) / 0.2)
		s.lift = 0.5
	return s


static func _xfer(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2.2)
	var ph := f(a, "ph")
	var busy := f(a, "asm") >= 1.0 or f(a, "repair") > 0.0
	var st := xfer_state(ph) if busy else {"r": AISLE_R, "hz": 7.6, "door": 0.0, "lift": 0.5, "onfork": false, "onhook": false}
	var inside_cut := f(a, "roof") > 0.5 and _cam(T, Vector3(0, 1, 0))
	# runway I-beam: flanges + web, end stops
	_bx(pt, T, XF - 0.22, XF + 0.22, XR1 - 0.3, XR0 + 0.3, XZ, XZ + 0.08, L.rp(CRANE_D))
	_bx(pt, T, XF - 0.05, XF + 0.05, XR1 - 0.3, XR0 + 0.3, XZ + 0.08, XZ + 0.5, L.rp(CRANE))
	_bx(pt, T, XF - 0.22, XF + 0.22, XR1 - 0.3, XR0 + 0.3, XZ + 0.5, XZ + 0.58, L.rp(CRANE_D))
	for e: float in [XR1 - 0.3, XR0 + 0.3]:
		_bx(pt, T, XF - 0.25, XF + 0.25, e - 0.12, e + 0.12, XZ - 0.2, XZ + 0.6, L.rp(HAZ))
	M.dline(pt, T, Vector3(XF + 0.23, XR1, XZ + 0.04), Vector3(XF + 0.23, XR0, XZ + 0.04), HAZ, Vector3(1, 0, 0))
	# outside: two A-frame trestles over the racks (feet in the rack's end bays, clear of the aisle)
	for rr: float in [ROW_N[0] - 0.5, ROW_FAR[1] + 0.35]:
		for e: float in [-1.0, 1.0]:
			L.beam(pt, T, Vector3(XF + e * 1.1, rr, 0.2), Vector3(XF + e * 0.12, rr, XZ - 0.02), 0.22, 0.22, L.rp(CRANE))
		L.beam(pt, T, Vector3(XF - 0.75, rr, 3.0), Vector3(XF + 0.75, rr, 3.0), 0.14, 0.14, L.rp(CRANE_D))
		_bx(pt, T, XF - 1.35, XF + 1.35, rr - 0.3, rr + 0.3, 0.12, 0.3, L.rp(CONC_D))
	# inside: a small portal frame carries the inner end (between the robot arms, clear of the legs)
	for e: float in [-1.0, 1.0]:
		L.beam(pt, T, Vector3(XF + e * 1.6, XR1 + 0.6, 0.12), Vector3(XF + e * 1.6, XR1 + 0.6, XZ + 0.58), 0.25, 0.25, L.rp(CRANE))
	L.beam(pt, T, Vector3(XF - 1.6, XR1 + 0.6, XZ + 0.7), Vector3(XF + 1.6, XR1 + 0.6, XZ + 0.7), 0.25, 0.3, L.rp(CRANE))
	M.dline(pt, T, Vector3(XF - 1.5, XR1 + 0.6, 0.14), Vector3(XF + 1.5, XR1 + 0.6, 0.14), HAZ, Vector3(0, 0, 1))
	# drop point marked on the floor + a slim catch stand
	var dp := Vector3(XF, XR1 + 0.4, 0.14)
	for e: Array in [[-1.6, 1.6, -0.6, -0.6], [-1.6, 1.6, 0.6, 0.6], [-1.6, -1.6, -0.6, 0.6], [1.6, 1.6, -0.6, 0.6]]:
		M.dline(pt, T, dp + Vector3(e[0], e[2], 0), dp + Vector3(e[1], e[3], 0), HAZ, Vector3(0, 0, 1))
	_bx(pt, T, XF - 1.3, XF + 1.3, XR1 - 0.05, XR1 + 0.85, 0.12, 2.2, L.rp(STEEL_D))
	# festoon cable loops hanging along the runway to the trolley
	var tr := float(st.r)
	var nl := int(absf(XR0 - tr) / 1.2)
	for k in nl:
		var q0 := Vector3(XF + 0.3, XR0 - k * 1.2, XZ)
		var q1 := Vector3(XF + 0.3, XR0 - (k + 1) * 1.2, XZ)
		var mid := (q0 + q1) * 0.5 + Vector3(0, 0, -0.45)
		L.rod(pt, T, q0, mid, 0.025, L.rp(DARK), 3)
		L.rod(pt, T, mid, q1, 0.025, L.rp(DARK), 3)
	# trolley: drive unit, twin hoist drum, lidar, beacon
	_bx(pt, T, XF - 0.45, XF + 0.45, tr - 0.7, tr + 0.7, XZ - 0.55, XZ - 0.05, L.rp(CRANE))
	L.cylr(pt, T, XF, XZ - 0.3, tr - 0.55, tr + 0.55, 0.22, L.rp(DARK), 8)
	M.dpx(pt, T, Vector3(XF + 0.46, tr - 0.5, XZ - 0.3), GLOW, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(XF, tr, XZ - 0.58), AMBER if busy and int(ph * 8.0) % 2 == 0 else ROBOT_D, Vector3(0, 0, -1))
	var hz := float(st.hz)
	for dy: float in [-0.35, 0.35]:
		L.rod(pt, T, Vector3(XF, tr + dy, XZ - 0.55), Vector3(XF, tr + dy, hz + 0.3), 0.022, L.rp(DARK), 3)
	# grab frame with four clamp arms (closed when carrying)
	var shut := 0.0 if bool(st.onhook) else 0.25
	_bx(pt, T, XF - 1.3, XF + 1.3, tr - 0.45, tr + 0.45, hz, hz + 0.3, L.rp(HAZ))
	for e: float in [-1.0, 1.0]:
		for sd: float in [-1.0, 1.0]:
			L.beam(pt, T, Vector3(XF + e * 1.1, tr + sd * 0.45, hz), Vector3(XF + e * 1.1, tr + sd * (0.62 + shut), hz - 0.75), 0.1, 0.1, L.rp(STEEL_D))
	if bool(st.onhook):
		_bay_item(S, pt, T, Vector3(XF, tr, hz - 1.15), 0, 1.0)
	_xdoor(pt, T, a, float(st.door))


## High roll-up door in the right wall for the transfer crane (the wall opening itself is cut in _hall).
static func _xdoor(pt: Dictionary, T: Dictionary, a: Dictionary, open: float) -> void:
	_rollup(pt, T, Vector3(XDOOR[0], HR + 0.02, XDOOR_Z[0]), Vector3(XDOOR[1], HR + 0.02, XDOOR_Z[0]), Vector3(0, 1, 0), XDOOR_Z[1] - XDOOR_Z[0] - 0.4, open, a)
	if not (f(a, "roof") > 0.5 and _cam(T, Vector3(0, 1, 0))):
		M.dpx(pt, T, Vector3(XDOOR[1] + 0.3, HR + 0.05, XDOOR_Z[0] + 0.5), GREEN if open > 0.9 else RED, Vector3(0, 1, 0))


# ------------------------------------------------------------------ perimeter: floodlight masts, barriers, bollards
static func _perimeter(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.4)
	for c: Vector2 in [Vector2(27.4, -17.4), Vector2(27.4, 15.8), Vector2(-19.4, -8.8), Vector2(-19.4, 8.6)]:
		L.rod(pt, T, Vector3(c.x, c.y, 0.12), Vector3(c.x, c.y, 8.5), 0.12, L.rp(STEEL_D), 6)
		L.bx(pt, T, c.x - 0.5, c.x + 0.5, c.y - 0.3, c.y + 0.3, 8.5, 9.0, L.rp(DARK))
		M.dpx(pt, T, Vector3(c.x + 0.51, c.y, 8.7), WHITE, Vector3(1, 0, 0))
	for k in 6:   # jersey barriers on the plot's front corners
		L.bx(pt, T, 21.4 + k * 1.05, 22.3 + k * 1.05, -17.7, -16.9, 0.12, 0.9, L.rp(CONC), Vector3(0.0, 0.0, 0.25))
	for sd: float in [-1.0, 1.0]:
		for k in 3:
			L.cylz(pt, T, 27.6, sd * (14.2 + k * 0.7), 0.12, 1.0, 0.16, L.rp(HAZ), 6)


## A rounded puff of smoke / steam: three stacked rings (narrow, wide, narrow) centred at c, radius r.
static func _puff(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color) -> void:
	var rp: Array = L.rp(col)
	L.cylz(pt, T, c.x, c.y, c.z - r * 0.55, c.z - r * 0.2, r * 0.6, rp, 9, {"edge": false}, r * 0.95)
	L.cylz(pt, T, c.x, c.y, c.z - r * 0.2, c.z + r * 0.25, r * 0.95, rp, 9, {"edge": false}, r * 0.85)
	L.cylz(pt, T, c.x, c.y, c.z + r * 0.25, c.z + r * 0.6, r * 0.85, rp, 9, {"edge": false}, r * 0.3)


## World points where floodlights pool on the ground at night: [centre, radius m].
static func pools() -> Array:
	var out: Array = []
	for p: Array in [[Vector3(26.0, -15.0, 0.15), 5.0], [Vector3(26.0, 15.0, 0.15), 5.0], [Vector3(-17.0, -6.0, 0.15), 5.0], [Vector3(-17.0, 6.0, 0.15), 5.0], [PAD + Vector3(0, 0, 0.15), 8.5], [Vector3(-1.2, 11.0, 0.15), 3.5]]:
		out.append([(p[0] as Vector3) + SHIFT, p[1]])
	return out


# ------------------------------------------------------------------ damage that reads
static func _damage(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 3.0)
	var ph := f(a, "ph")
	for c: Vector3 in [Vector3(-15.0, -12.0, 7.2), Vector3(-12.0, -15.5, 8.7), Vector3(-2.0, -HR - 0.3, 8.0), Vector3(4.0, HR + 0.2, 6.5)]:   # fires
		var fk := 0.8 + 0.25 * sin(TAU * ph * 2.0 + c.x)
		for j in 3:   # licking flames: bright core, orange body, red tips
			var fc := Vector3(c.x + 0.25 * sin(j * 2.1 + TAU * ph), c.y + 0.2 * cos(j * 1.7), c.z + 0.15 + 0.3 * j * fk)
			L.cylz(pt, T, fc.x, fc.y, fc.z, fc.z + 0.7 * fk, 0.42 - 0.1 * j, L.rp([MOLTEN, FIRE, FIRE_D][j]), 7, {"edge": false}, 0.06)
		for j in 3:   # black smoke column
			var t := fposmod(ph + j / 3.0, 1.0)
			_puff(pt, T, Vector3(c.x + 1.0 * t, c.y + 0.4 * t, c.z + 1.6 + 3.0 * t), 0.5 + 0.7 * t, Color8(52, 50, 48).lerp(Color8(84, 82, 80), t))
	for c: Vector3 in [Vector3(HF1 + 0.95, -3.2, 2.0), Vector3(HF1 + 0.95, 2.4, 5.6), Vector3(-4.0, -HR - 0.32, 3.5)]:   # scorch
		var front := absf(c.x - HF1) < 1.5
		var pts: Array = []
		for i in 8:
			var an := TAU * i / 8.0
			pts.append(c + Vector3(0, cos(an) * 1.1, sin(an) * 0.8) if front else c + Vector3(cos(an) * 1.1, 0, sin(an) * 0.8))
		M.dpoly(pt, T, pts, Color8(34, 32, 30), Vector3(1, 0, 0) if front else Vector3(0, -1, 0))
	for k in 6:   # a cable hanging off the conveyor bridge
		M.dpx(pt, T, Vector3(-5.0, -9.0 - 0.3 * k, 6.0 - 0.6 * k), DARK, Vector3(0, -1, 0))
	if int(ph * 8.0) % 2 == 0:   # sparking at its end
		for k in 5:
			M.dpx(pt, T, Vector3(-5.0 + 0.2 * cos(k * 1.3), -10.8 + 0.2 * sin(k * 1.3), 2.4 + 0.15 * k), HOT if k % 2 == 0 else WHITE, Vector3(0, -1, 0))


## Night pass on a rendered image: everything not emissive drops to a cool dark tone; floodlight pools brighten the
## ground. pool_px: [[screen centre Vector2, rx, ry]].
static func night(img: Image, pool_px: Array) -> void:
	var em := {}
	for c: Color in EMISSIVE:
		em[c.to_rgba32()] = true
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			if em.has(Color(c.r, c.g, c.b, 1.0).to_rgba32()):
				continue
			var lit := 0.0
			for p: Array in pool_px:
				var d := Vector2(x, y) - (p[0] as Vector2)
				var q := (d.x * d.x) / (float(p[1]) * float(p[1])) + (d.y * d.y) / (float(p[2]) * float(p[2]))
				if q < 1.0:
					lit = maxf(lit, 1.0 - q)
			var k := 0.36 + 0.5 * lit
			img.set_pixel(x, y, Color(c.r * k * 0.92 + 0.10 * lit, c.g * k * 0.95 + 0.08 * lit, c.b * k * 1.1 + 0.02 * lit, c.a))
