extends RefCounted
## G13 slice 4 LOG-03-R: the Human A tunnel railway, models only (docs/g13/rail/RESEARCH.md says what each part comes from).
## Local axes as the rest of the kit: f forward (+f is the engine's long hood), r right, z up, metres. z = 0 is the floor and the rail head: the track is
## flush with the road. Every car is 14.0 m over its couplers on a 2.0 m gauge with inside bearings, so the wheel faces stand outside the frame.
##   build(S, T, car, a)      car: engine | armour | freight | vehicle; a: the state (all keys optional)
##   a.spin      wheel angle in radians (+ rolls toward +f)          a.steer   bogie yaw in radians, end A; end B turns the other way (curve)
##   a.ride      Vector3(heave m, pitch, roll) of the body over the bogies    a.brake  0..1 shoes on the wheels, sparks from 0.6
##   a.lamps     0 off, +1 end A leads, -1 end B leads               a.dmg     0 whole, 1 light, 2 heavy, 3 destroyed (off the rails)
##   a.beacon    bool, a.fan phase 0..1 (-1 leaves the blades out)   a.door    0..1 (engine cab door, armoured car side doors)
##   a.guns      bool draw the turrets, a.yaw1 / yaw2 turret angles, a.rec1 / rec2 recoil 0..1, a.flash1 / flash2, a.load reload phase 0..1, a.ports 0..1
##   a.sides     0..1 drop sides (freight), a.pallets 0..24           a.swing  0..1 deck turned out (vehicle), a.ramp_a / a.ramp_b 0..1, a.lash 0..1
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

const CARS := ["engine", "armour", "freight", "vehicle"]
const HL := 6.45            # half length over the headstocks (12.9 m)
const COUPLE := 7.0         # half length over the couplers (14.0 m)
const GAUGE := 2.0          # between the rail centres
const HW := 1.6             # half width of every body (3.2 m)
const WR := {"engine": 0.46, "armour": 0.46, "freight": 0.42, "vehicle": 0.35}          # wheel radius
const BOGIE_F := {"engine": 4.1, "armour": 4.25, "freight": 4.5, "vehicle": 4.7}        # bogie centre from the car's middle
const AXLES := {"engine": [-1.15, 1.15], "armour": [-1.0, 1.0], "freight": [-0.95, 0.95], "vehicle": [-1.2, -0.4, 0.4, 1.2]}
const DECK_Z := 0.9         # vehicle car deck
const DECK_L := 6.2         # its half length
const SWING := deg_to_rad(24.0)
const RAMP_LEN := 2.6
const T1_F := 3.35          # armoured car: gun turret, twin-gun turret
const T2_F := -3.75

const HULL := Color8(92, 98, 80)          # bunker olive-grey, warmer and darker than the maglev
const HULL_D := Color8(62, 66, 54)
const HULL_L := Color8(118, 124, 102)
const FRAME := Color8(70, 62, 54)         # oily brown underframe
const IRON := Color8(84, 76, 68)
const STEEL := Color8(140, 142, 136)
const STEEL_D := Color8(82, 84, 80)
const DARK := Color8(32, 32, 30)
const TYRE := Color8(108, 104, 98)
const PALE := Color8(206, 204, 190)
const WORN := Color8(128, 126, 118)      # wheel spokes and hubs: worn steel, the brightest tone on a wheel
const SPOKE := Color8(34, 32, 30)
const YEL := Color8(214, 168, 58)
const BLK := Color8(34, 34, 32)
const GLASS := Color8(66, 104, 112)
const GLASS_L := Color8(146, 188, 190)
const RED := Color8(214, 52, 40)
const WHITE := Color8(255, 246, 214)
const AMB := Color8(255, 176, 48)
const SCORCH := Color8(26, 23, 20)
const RUST := Color8(126, 82, 52)
const WOOD := Color8(120, 98, 70)
const UP := Vector3(0, 0, 1)


static func _g(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


static func b(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float, col: Color, ti := Vector3.ZERO, opt := {}) -> void:
	L.bx(pt, T, f0, f1, r0, r1, z0, z1, L.rp(col), ti, opt)


static func ln(pt: Dictionary, T: Dictionary, a: Vector3, c: Vector3, col: Color, nl := Vector3.ZERO) -> void:
	M.dline(pt, T, a, c, col, nl)


static func quad(pt: Dictionary, T: Dictionary, f0: float, f1: float, r: float, z0: float, z1: float, col: Color, s: float) -> void:
	M.dpoly(pt, T, [Vector3(f0, r, z0), Vector3(f1, r, z0), Vector3(f1, r, z1), Vector3(f0, r, z1)], col, Vector3(0, s, 0))


static func endq(pt: Dictionary, T: Dictionary, f: float, r0: float, r1: float, z0: float, z1: float, col: Color, e: float) -> void:
	M.dpoly(pt, T, [Vector3(f, r0, z0), Vector3(f, r1, z0), Vector3(f, r1, z1), Vector3(f, r0, z1)], col, Vector3(e, 0, 0))


static func top(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z: float, col: Color, team := false) -> void:
	M.dpoly(pt, T, [Vector3(f0, r0, z), Vector3(f1, r0, z), Vector3(f1, r1, z), Vector3(f0, r1, z)], col, UP, team)


static func rivets(pt: Dictionary, T: Dictionary, f0: float, f1: float, r: float, z: float, n: int, col: Color, s: float) -> void:
	for i in n:
		M.dpx(pt, T, Vector3(lerpf(f0, f1, (i + 0.5) / n), r, z), col, Vector3(0, s, 0))


# ================================================================== one car
static func build(S: Array, T0: Dictionary, car: String, a := {}) -> void:
	var dmg := int(a.get("dmg", 0))
	var T := T0
	var n0 := S.size()
	if dmg >= 3:      # off the rails: leaning on its far wheels, one end dropped
		T = M.sub(T0, Vector3(0.0, -0.3, 0.2), deg_to_rad(4.0), deg_to_rad(-1.8), deg_to_rad(-11.0))
	_running_gear(S, T, car, a)
	var rd: Vector3 = a.get("ride", Vector3.ZERO)
	var Tb := M.sub(T, Vector3(0, 0, rd.x), 0.0, rd.y, rd.z)
	match car:
		"engine":
			_engine(S, Tb, a, dmg)
		"armour":
			_armour(S, Tb, a, dmg)
		"freight":
			_freight(S, Tb, a, dmg)
		"vehicle":
			_vehicle(S, Tb, a, dmg)
	_couplers(S, Tb, car, a)
	if dmg >= 3:
		_burn(S, n0)
	if dmg > 0:
		_damage(S, Tb, car, dmg)


## A burnt-out car: every surface goes toward soot and rust, glass and team paint are gone.
static func _burn(S: Array, from: int) -> void:
	for i in range(from, S.size()):
		var p: Dictionary = S[i]
		var to := RUST.darkened(0.55) if i % 3 == 0 else SCORCH
		for fc: Dictionary in p.f:
			fc.rp = (fc.rp as Array).map(func(c: Color) -> Color: return c.lerp(to, 0.55))
			fc.team = false
		for d: Dictionary in p.dec:
			d.col = (d.col as Color).lerp(SCORCH, 0.8 if bool(d.get("team", false)) or (d.col as Color).b > (d.col as Color).r else 0.6)
			d.team = false


# ------------------------------------------------------------------ bogies, wheels, brakes
static func _running_gear(S: Array, T: Dictionary, car: String, a: Dictionary) -> void:
	var fc: float = BOGIE_F[car]
	for e: float in [1.0, -1.0]:
		var Tb := M.sub(T, Vector3(e * fc, 0, 0), _g(a, "steer") * e)
		bogie(S, Tb, WR[car], AXLES[car], _g(a, "spin"), _g(a, "brake"), bool(a.get("marks", true)))


## Inside-bearing bogie: bar frame between the wheels, a coil spring nest on the bolster, clasp brake shoes on hangers at both sides of every wheel.
static func bogie(S: Array, T: Dictionary, wr: float, axles: Array, spin: float, brake: float, marks := true) -> void:
	var pt := M.part(S, 0.0)
	var f0: float = axles[0]
	var f1: float = axles[axles.size() - 1]
	b(pt, T, f0 - 0.35, f1 + 0.35, -0.78, 0.78, wr * 0.75, wr + 0.18, FRAME, Vector3.ZERO, {"edge": false})
	b(pt, T, (f0 + f1) * 0.5 - 0.3, (f0 + f1) * 0.5 + 0.3, -1.25, 1.25, wr + 0.12, wr + 0.34, IRON, Vector3.ZERO, {"edge": false})      # bolster
	for s: float in [-1.0, 1.0]:
		var ps := M.part(S, 0.02)
		var fm := (f0 + f1) * 0.5
		if axles.size() == 2:       # coil springs hang in the open between the wheels, as on a diamond-frame bogie
			for k: float in [-0.14, 0.14]:
				L.cylz(ps, T, fm + k, s * 1.12, wr * 0.35, wr + 0.12, 0.11, L.rp(RUST), 6, {"edge": false})
				for j in 3:
					ln(ps, T, Vector3(fm + k - 0.1, s * 1.235, wr * 0.45 + j * 0.13), Vector3(fm + k + 0.1, s * 1.235, wr * 0.5 + j * 0.13), DARK, Vector3(0, s, 0))
			b(ps, T, fm - 0.3, fm + 0.3, s * 1.0, s * 1.24, wr * 0.2, wr * 0.35, IRON, Vector3.ZERO, {"edge": false})
		for ax: float in axles:
			var pw := M.part(S, 0.04)
			var pc := {"cap_t": 2, "edge": false}
			L.cylr(pw, T, ax, wr, s * 0.94, s * 1.12, wr, L.rp(TYRE), 14, pc)
			var rf := s * 1.125
			if marks:
				var ring: Array = []
				for i in 12:
					ring.append(Vector3(ax + cos(TAU * i / 12.0) * wr * 0.72, rf, wr + sin(TAU * i / 12.0) * wr * 0.72))
				M.dpoly(pw, T, ring, SPOKE, Vector3(0, s, 0))
				for i in 4:         # four pale spokes on the dark web: they turn with the distance run
					var t := -spin + PI * 0.5 * i
					var c := Vector3(ax, rf, wr)
					ln(pw, T, c, c + Vector3(cos(t), 0, sin(t)) * wr * 0.74, WORN, Vector3(0, s, 0))
				M.dpx(pw, T, Vector3(ax, rf, wr), WORN, Vector3(0, s, 0))
			ln(pw, T, Vector3(ax - wr * 0.7, rf, wr * 1.7), Vector3(ax + wr * 0.7, rf, wr * 1.7), STEEL_D, Vector3(0, s, 0))
			for e: float in [-1.0, 1.0]:      # shoes: 6 cm off the tread, on it when braked
				var gap := lerpf(0.07, 0.0, brake)
				var fb := ax + e * (wr + gap)
				b(ps, T, minf(fb, fb + e * 0.09), maxf(fb, fb + e * 0.09), s * 0.95, s * 1.11, wr * 0.72, wr * 1.35, RUST if brake < 0.3 else Color8(190, 110, 60), Vector3.ZERO, {"edge": false})
				if brake >= 0.6 and e < 0.0:
					for j in 3:
						M.dpx(ps, T, Vector3(ax + e * wr * (1.0 + 0.25 * j), s * (1.16 + 0.05 * j), 0.05 + 0.07 * j), AMB if j % 2 == 0 else WHITE)


## Willison-type coupler heads (no buffers), two hoses, a drawgear box. They meet the next car's at 7.0 m.
static func _couplers(S: Array, T: Dictionary, car: String, a: Dictionary) -> void:
	var out := _g(a, "couple", 1.0)       # 1 locked at the coupling plane, 0 drawn back with the jaw open
	for e: float in [1.0, -1.0]:
		var pt := M.part(S, 0.06)
		var f1 := lerpf(COUPLE - 0.32, COUPLE, out)
		b(pt, T, minf(e * (HL - 0.1), e * (f1 - 0.25)), maxf(e * (HL - 0.1), e * (f1 - 0.25)), -0.12, 0.12, 0.52, 0.72, IRON, Vector3.ZERO, {"edge": false})
		b(pt, T, minf(e * (f1 - 0.3), e * f1), maxf(e * (f1 - 0.3), e * f1), -0.26, 0.26, 0.46, 0.8, RUST)
		M.dpx(pt, T, Vector3(e * f1, 0.0, 0.66), DARK, Vector3(e, 0, 0))
		for s: float in [-0.42, 0.42]:
			ln(pt, T, Vector3(e * HL, s, 0.62), Vector3(e * (HL + 0.25), s, 0.36), DARK)
			ln(pt, T, Vector3(e * (HL + 0.25), s, 0.36), Vector3(e * f1, s, 0.5 if out > 0.5 else 0.2), DARK)


## Headstock with chevrons, lamps and an obstacle guard. ends: which ends get the guard.
static func _headstock(S: Array, T: Dictionary, z0: float, z1: float, a: Dictionary, guard := true) -> void:
	var lamps := _g(a, "lamps")
	for e: float in [1.0, -1.0]:
		var pt := M.part(S, 0.1)
		b(pt, T, minf(e * (HL - 0.18), e * HL), maxf(e * (HL - 0.18), e * HL), -HW, HW, z0, z1, YEL)
		var f := e * (HL + 0.004)
		var n := 9
		for i in n:
			if i % 2 == 0:
				var r0 := -HW + 2.0 * HW * i / n
				var w := 2.0 * HW / n
				M.dpoly(pt, T, [Vector3(f, r0, z0), Vector3(f, r0 + w, z0), Vector3(f, r0 + w * (1.8 if i < n - 1 else 1.0), z1), Vector3(f, r0 + w * 0.8, z1)], BLK, Vector3(e, 0, 0))
		if guard:
			b(pt, T, minf(e * (HL - 0.3), e * (HL + 0.12)), maxf(e * (HL - 0.3), e * (HL + 0.12)), -1.35, 1.35, 0.12, 0.42, STEEL_D, Vector3(0.12, 0.0, 0.0) if e > 0.0 else Vector3(0.0, 0.12, 0.0))
		for s: float in [-1.0, 1.0]:
			var on := lamps * e
			var c := WHITE if on > 0.0 else RED if on < 0.0 else Color8(120, 118, 104)
			var fz := z1 - 0.14
			M.dpoly(pt, T, [Vector3(f, s * 1.22 - 0.17, fz - 0.15), Vector3(f, s * 1.22 + 0.17, fz - 0.15), Vector3(f, s * 1.22 + 0.17, fz + 0.12), Vector3(f, s * 1.22 - 0.17, fz + 0.12)], c, Vector3(e, 0, 0))


static func lamp_points(a := {}) -> Array:
	var d := _g(a, "lamps")
	var out: Array = []
	for e: float in [1.0, -1.0]:
		for s: float in [-1.22, 1.22]:
			out.append([Vector3(e * HL, s, 1.12), WHITE if d * e > 0.0 else RED, 12 if d * e > 0.0 else 5])
	return out


# ================================================================== UR-1 engine: battery and diesel tunnel locomotive
static func _engine(S: Array, T: Dictionary, a: Dictionary, dmg: int) -> void:
	var z := 1.25
	_headstock(S, T, 0.88, z, a)
	var pf := M.part(S, 0.12)
	b(pf, T, -HL, HL, -1.45, 1.45, 0.98, z, FRAME)
	b(pf, T, -1.9, 1.9, -1.3, 1.3, 0.34, 0.98, HULL_D)                                            # belly tank between the bogies
	for s: float in [-1.0, 1.0]:
		L.cylf(pf, T, -1.6, 0.0, 0.2, 0.66, L.rp(STEEL_D), 8, {"edge": false}, -1.0, s * 1.42)     # brake air reservoirs
		b(pf, T, 0.3, 1.7, s * 1.32 - 0.12, s * 1.32 + 0.12, 0.42, 0.94, HULL)
		rivets(pf, T, -HL, HL, s * 1.456, 1.18, 26, STEEL, s)
	top(pf, T, -HL, HL, -1.45, 1.45, z + 0.003, STEEL_D)
	# long hood: three lift-out battery boxes in a riveted cradle
	for i in 3:
		var pb := M.part(S, 0.2)
		var f0 := 0.35 + i * 1.92
		b(pb, T, f0, f0 + 1.86, -1.18, 1.18, z, 2.72, HULL if dmg < 2 or i != 1 else SCORCH, Vector3(0.0, 0.0, 0.0))
		b(pb, T, f0 + 0.05, f0 + 1.81, -1.12, 1.12, 2.72, 2.9, HULL_L, Vector3(0.08, 0.08, 0.12))
		for s: float in [-1.0, 1.0]:
			var r := s * 1.185
			for k in 4:
				ln(pb, T, Vector3(f0 + 0.3 + k * 0.4, r, 2.2), Vector3(f0 + 0.52 + k * 0.4, r, 2.2), DARK, Vector3(0, s, 0))
				ln(pb, T, Vector3(f0 + 0.3 + k * 0.4, r, 2.38), Vector3(f0 + 0.52 + k * 0.4, r, 2.38), DARK, Vector3(0, s, 0))
			ln(pb, T, Vector3(f0 + 0.05, r, 1.62), Vector3(f0 + 1.8, r, 1.62), HULL_D, Vector3(0, s, 0))
			rivets(pb, T, f0, f0 + 1.86, r, 1.45, 5, STEEL, s)
			quad(pb, T, f0 + 0.75, f0 + 1.1, r, 1.75, 1.98, YEL, s)                                # high-voltage plate
		for q: float in [0.35, 1.5]:       # lifting lugs
			b(pb, T, f0 + q - 0.08, f0 + q + 0.08, -0.08, 0.08, 2.9, 3.05, YEL, Vector3.ZERO, {"edge": false})
	var pn := M.part(S, 0.21)               # the hood's end: grille and the big tunnel lamp
	for k in 6:
		ln(pn, T, Vector3(6.06, -0.85, 1.5 + k * 0.13), Vector3(6.06, 0.85, 1.5 + k * 0.13), DARK if k % 2 == 0 else HULL_L, Vector3(1, 0, 0))
	b(pn, T, 6.04, 6.16, -0.32, 0.32, 2.32, 2.66, STEEL_D)
	endq(pn, T, 6.165, -0.24, 0.24, 2.37, 2.61, WHITE if _g(a, "lamps") > 0.0 else RED if _g(a, "lamps") < 0.0 else Color8(170, 168, 148), 1.0)
	for q: float in [-0.8, 0.8]:
		endq(pn, T, 6.06, q - 0.16, q + 0.16, 2.36, 2.58, YEL, 1.0)
	# cab: windows all round, a shutter over each
	var pc := M.part(S, 0.24)
	var c0 := -2.75
	var c1 := 0.05
	b(pc, T, c0, c1, -1.5, 1.5, z, 2.5, HULL)
	b(pc, T, c0, c1, -1.5, 1.5, 2.5, 3.65, HULL, Vector3(0.14, 0.14, 0.12))
	b(pc, T, c0 - 0.12, c1 + 0.12, -1.56, 1.56, 3.62, 3.8, HULL_D, Vector3(0.1, 0.1, 0.16))
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, s, 0)
		for w in [[-2.5, -1.95], [-0.85, -0.2]]:
			M.dpoly(pc, T, [Vector3(w[0], s * 1.45, 2.68), Vector3(w[1], s * 1.45, 2.68), Vector3(w[1], s * 1.4, 3.38), Vector3(w[0], s * 1.4, 3.38)], GLASS, n)
			ln(pc, T, Vector3(w[0], s * 1.4, 3.38), Vector3(w[1], s * 1.4, 3.38), GLASS_L, n)
		var op := _g(a, "door")            # sliding door runs back along the cab side
		quad(pc, T, -1.8, -1.0, s * 1.505, 1.32, 3.3, DARK if op > 0.05 else HULL_D, s)
		if op > 0.05:
			quad(pc, T, -1.7, -1.2, s * 1.507, 1.34, 2.3, Color8(92, 70, 46), s)                    # seat back and panel light inside
			quad(pc, T, -1.75, -1.55, s * 1.508, 2.5, 2.7, Color8(120, 214, 176), s)
		var d := M.part(S, 0.26)
		var dx := -0.82 * op
		b(d, T, -1.8 + dx, -1.0 + dx, minf(s * 1.5, s * 1.57), maxf(s * 1.5, s * 1.57), 1.32, 3.3, HULL_L)
		M.dpoly(d, T, [Vector3(-1.66 + dx, s * 1.575, 2.62), Vector3(-1.14 + dx, s * 1.575, 2.62), Vector3(-1.14 + dx, s * 1.575, 3.15), Vector3(-1.66 + dx, s * 1.575, 3.15)], GLASS, n)
		M.dpoly(d, T, [Vector3(-1.6 + dx, s * 1.576, 1.9), Vector3(-1.2 + dx, s * 1.576, 1.9), Vector3(-1.2 + dx, s * 1.576, 2.3), Vector3(-1.6 + dx, s * 1.576, 2.3)], L.TEAMG, n, true)
		for k in 3:                       # steps
			b(pf, T, -1.7, -1.1, s * 1.46 - 0.1, s * 1.46 + 0.1, 0.35 + k * 0.3, 0.41 + k * 0.3, STEEL, Vector3.ZERO, {"edge": false})
		for k in 4:                       # hand rail on the hood walkway
			L.rod(pf, T, Vector3(0.4 + k * 1.86, s * 1.4, z), Vector3(0.4 + k * 1.86, s * 1.4, 2.15), 0.035, L.rp(YEL))
		L.rod(pf, T, Vector3(0.4, s * 1.4, 2.15), Vector3(5.98, s * 1.4, 2.15), 0.035, L.rp(YEL))
	for e in [[c1 - 0.07, 1.0], [c0 + 0.07, -1.0]]:
		for q in [[-1.15, -0.12], [0.12, 1.15]]:
			endq(pc, T, e[0], q[0], q[1], 2.98, 3.4, GLASS, e[1])
			ln(pc, T, Vector3(e[0], q[0], 3.4), Vector3(e[0], q[1], 3.4), GLASS_L, Vector3(e[1], 0, 0))
	top(pc, T, -2.2, -0.5, -0.7, 0.7, 3.805, L.TEAMG, true)
	var lit := bool(a.get("beacon", true))
	L.cylz(pc, T, -0.25, 1.05, 3.8, 4.02, 0.14, L.rp(AMB if lit else Color8(120, 84, 30)), 6)
	L.rod(pc, T, Vector3(-2.5, -1.2, 3.8), Vector3(-2.6, -1.2, 4.5), 0.03, L.rp(DARK))
	# short hood: the diesel set, water-bath exhaust scrubber (no stack), roof radiator with its fan
	var ph := M.part(S, 0.22)
	b(ph, T, -6.1, -2.85, -1.25, 1.25, z, 2.78, HULL, Vector3(0.0, 0.25, 0.1))
	for s: float in [-1.0, 1.0]:
		for k in 5:
			quad(ph, T, -5.7 + k * 0.26, -5.55 + k * 0.26, s * 1.235, 1.6, 2.35, DARK, s)
		quad(ph, T, -4.2, -3.1, s * 1.235, 1.45, 2.4, HULL_D, s)
		rivets(ph, T, -4.2, -3.1, s * 1.24, 2.44, 5, STEEL, s)
	L.cylf(ph, T, -4.2, -3.05, 0.24, 2.92, L.rp(STEEL), 8, {}, -1.0, 0.8)                           # scrubber drum
	L.rod(ph, T, Vector3(-4.2, 0.8, 2.92), Vector3(-4.7, 0.8, 2.75), 0.1, L.rp(STEEL_D))
	fan(S, T, Vector3(-4.95, 0.0, 2.8), 0.82, _g(a, "fan", 0.0))


## Radiator fan in its ring; ph < 0 leaves the blades out (the body sheet, the spin layer adds them).
static func fan(S: Array, T: Dictionary, c: Vector3, r: float, ph: float) -> void:
	var pt := M.part(S, 0.3)
	L.cylz(pt, T, c.x, c.y, c.z - 0.05, c.z + 0.1, r + 0.08, L.rp(STEEL_D), 14)
	var ring: Array = []
	for i in 14:
		ring.append(c + Vector3(cos(TAU * i / 14.0) * r, sin(TAU * i / 14.0) * r, 0.104))
	M.dpoly(pt, T, ring, Color8(22, 24, 22), UP)
	if ph >= 0.0:
		for i in 5:
			var t := TAU * (i + ph) / 5.0
			M.dpoly(pt, T, [c + Vector3(0, 0, 0.106), c + Vector3(cos(t) * r * 0.95, sin(t) * r * 0.95, 0.106), c + Vector3(cos(t + 0.55) * r * 0.9, sin(t + 0.55) * r * 0.9, 0.106)], Color8(150, 152, 142), UP)
	M.dpx(pt, T, c + Vector3(0, 0, 0.11), PALE, UP)


# ================================================================== UR-2 armoured gun car
static func _armour(S: Array, T: Dictionary, a: Dictionary, dmg: int) -> void:
	_headstock(S, T, 0.8, 1.2, a)
	var pt := M.part(S, 0.2)
	var hull := HULL if dmg < 3 else HULL_D
	# armoured trough: upright skirt, then a sloped casemate with sloped ends (a loft, so every plate is a real facet)
	var low := PackedVector2Array([Vector2(-1.55, 0.72), Vector2(1.55, 0.72), Vector2(1.6, 1.0), Vector2(1.6, 1.75), Vector2(-1.6, 1.75), Vector2(-1.6, 1.0)])
	M.loft(pt, T, [[-HL + 0.05, low], [HL - 0.05, low]], L.rp(hull))
	var hi := PackedVector2Array([Vector2(-1.6, 1.75), Vector2(1.6, 1.75), Vector2(1.08, 2.85), Vector2(-1.08, 2.85)])
	var hi0 := PackedVector2Array([Vector2(-1.6, 1.75), Vector2(1.6, 1.75), Vector2(1.59, 1.78), Vector2(-1.59, 1.78)])
	var pu := M.part(S, 0.22)
	M.loft(pu, T, [[-HL + 0.1, hi0], [-HL + 1.15, hi], [HL - 1.15, hi], [HL - 0.1, hi0]], L.rp(hull))
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, s, 0)
		rivets(pt, T, -HL, HL, s * 1.605, 1.68, 30, STEEL, s)
		rivets(pt, T, -HL, HL, s * 1.605, 1.06, 30, HULL_L, s)
		for f: float in [-5.0, -2.35, 2.2, 5.0]:
			ln(pt, T, Vector3(f, s * 1.605, 0.75), Vector3(f, s * 1.605, 1.74), HULL_D, n)
			ln(pu, T, Vector3(f, s * 1.6, 1.75), Vector3(f, s * 1.08, 2.84), HULL_D, n)
		for bf: float in [-BOGIE_F.armour, BOGIE_F.armour]:      # the skirt is cut up over the wheels
			quad(pt, T, bf - 1.55, bf + 1.55, s * 1.604, 0.72, 0.9, DARK, s)
		var op := _g(a, "ports", 0.0)
		for f: float in [-1.75, 1.6, 4.6, -5.4]:                 # rifle ports with drop flaps
			var za := 2.2
			var ra := s * lerpf(1.6, 1.08, (za - 1.75) / 1.1)
			M.dpoly(pu, T, [Vector3(f - 0.24, ra, za - 0.13), Vector3(f + 0.24, ra, za - 0.13), Vector3(f + 0.24, ra - s * 0.12, za + 0.13), Vector3(f - 0.24, ra - s * 0.12, za + 0.13)], DARK if op > 0.5 else HULL_L, n)
			if op > 0.5:
				L.rod(pu, T, Vector3(f, ra - s * 0.1, za), Vector3(f, ra + s * 0.45, za - 0.02), 0.035, L.rp(DARK))
		var d := _g(a, "door")            # side door: two leaves in the middle of the car, hinged out
		quad(pt, T, -0.55, 0.55, s * 1.606, 0.8, 1.72, DARK, s)
		if d < 0.5:
			quad(pt, T, -0.52, -0.02, s * 1.608, 0.83, 1.7, HULL_L, s)
			quad(pt, T, 0.02, 0.52, s * 1.608, 0.83, 1.7, HULL_L, s)
			M.dpx(pt, T, Vector3(0.08, s * 1.61, 1.25), DARK, n)
		else:
			for e: float in [-1.0, 1.0]:
				b(pt, T, e * 0.55 - 0.03, e * 0.55 + 0.03, minf(s * 1.6, s * 2.1), maxf(s * 1.6, s * 2.1), 0.83, 1.7, HULL_L)
		b(pt, T, -0.5, 0.5, minf(s * 1.55, s * 1.75), maxf(s * 1.55, s * 1.75), 0.4, 0.47, STEEL, Vector3.ZERO, {"edge": false})
		M.dpoly(pu, T, [Vector3(-0.8, s * 1.35, 2.28), Vector3(0.5, s * 1.35, 2.28), Vector3(0.5, s * 1.21, 2.56), Vector3(-0.8, s * 1.21, 2.56)], L.TEAMG, n, true)
	# roof: observation cupola with periscopes, hatch, ammunition hatches, rail
	top(pu, T, -1.95, 1.7, -0.85, 0.85, 2.853, HULL_L)
	L.cylz(pu, T, -0.1, 0.0, 2.85, 3.3, 0.55, L.rp(HULL), 8, {}, 0.46)
	for i in 8:
		var t := TAU * i / 8.0
		M.dpx(pu, T, Vector3(-0.1 + cos(t) * 0.54, sin(t) * 0.54, 3.12), GLASS_L, Vector3(cos(t), sin(t), 0))
	L.cylz(pu, T, -0.1, 0.0, 3.3, 3.36, 0.3, L.rp(HULL_D), 8)
	for h: float in [0.95, -1.4]:
		top(pu, T, h - 0.3, h + 0.3, -0.35, 0.35, 2.856, HULL_D)
		ln(pu, T, Vector3(h - 0.12, 0.0, 2.86), Vector3(h + 0.12, 0.0, 2.86), STEEL, UP)
	L.rod(pu, T, Vector3(-1.75, 0.7, 2.85), Vector3(-1.75, 0.7, 4.1), 0.03, L.rp(DARK))
	for tf: float in [T1_F, T2_F]:
		L.cylz(pu, T, tf, 0.0, 2.8, 2.95, 1.0, L.rp(STEEL_D), 14, {"edge": false})
	if bool(a.get("guns", true)):
		gun1(S, M.sub(T, Vector3(T1_F, 0, 2.95), _g(a, "yaw1")), a, dmg)
		gun2(S, M.sub(T, Vector3(T2_F, 0, 2.95), _g(a, "yaw2", PI)), a, dmg)


## Main turret: 76 mm gun in a faceted cast turret (z 0 is the ring). rec1 0..1 is 0.4 m of recoil; load opens the breech hatch.
static func gun1(S: Array, T: Dictionary, a: Dictionary, dmg := 0) -> void:
	var pt := M.part(S, 0.5)
	var droop := -0.13 if dmg >= 2 else 0.0
	var sec := func(w: float, z: float) -> PackedVector2Array: return PackedVector2Array([Vector2(-w, 0.0), Vector2(w, 0.0), Vector2(w * 0.72, z), Vector2(-w * 0.72, z)])
	M.loft(pt, T, [[-1.15, sec.call(0.62, 0.72)], [-0.55, sec.call(0.98, 0.84)], [0.5, sec.call(0.98, 0.84)], [1.12, sec.call(0.45, 0.5)]], L.rp(HULL_L))
	top(pt, T, -0.6, 0.1, -0.35, 0.35, 0.845, L.TEAMG, true)
	var op := _g(a, "load")
	b(pt, T, -1.0, -0.62, -0.28, 0.28, 0.8, 0.86 + 0.3 * op, HULL_D)                                  # breech hatch
	if op > 0.3:
		L.cylf(pt, T, -1.55, -0.95, 0.1, 0.95, L.rp(Color8(196, 158, 72)), 6)                          # the round on its tray
	L.cylz(pt, T, 0.05, -0.55, 0.8, 0.98, 0.14, L.rp(DARK), 6)
	var pg := M.part(S, 0.52)
	var Tg := M.sub(T, Vector3(0.95, 0, 0.42), 0.0, 0.03 + droop)
	var x := -0.42 * _g(a, "rec1")
	b(pg, Tg, 0.0, 0.42, -0.3, 0.3, -0.24, 0.24, HULL, Vector3(0.1, 0, 0.05))
	L.cylf(pg, Tg, 0.3, 1.5 + x, 0.13, 0.0, L.rp(STEEL_D), 8, {"edge": false})
	L.cylf(pg, Tg, 1.4 + x, 3.1 + x, 0.085, 0.0, L.rp(STEEL_D), 8, {"edge": false})
	L.cylf(pg, Tg, 3.0 + x, 3.35 + x, 0.15, 0.0, L.rp(DARK), 8, {"edge": false})
	flash(S, Tg, Vector3(3.4 + x, 0, 0), _g(a, "flash1"), 1.0)


## Rear turret: twin 30 mm on an open-sided mount with side ammunition boxes.
static func gun2(S: Array, T: Dictionary, a: Dictionary, dmg := 0) -> void:
	var pt := M.part(S, 0.5)
	b(pt, T, -0.75, 0.6, -0.55, 0.55, 0.0, 0.72, HULL_L, Vector3(0.4, 0.12, 0.1))
	for s: float in [-1.0, 1.0]:
		b(pt, T, -0.6, 0.15, minf(s * 0.55, s * 0.88), maxf(s * 0.55, s * 0.88), 0.08, 0.5, HULL_D)
		ln(pt, T, Vector3(-0.6, s * 0.885, 0.36), Vector3(0.15, s * 0.885, 0.36), YEL, Vector3(0, s, 0))
	b(pt, T, -0.3, 0.05, -0.14, 0.14, 0.72, 0.98, DARK)
	M.dpx(pt, T, Vector3(0.05, 0.0, 0.88), Color8(120, 214, 176), Vector3(1, 0, 0))
	var pg := M.part(S, 0.52)
	var Tg := M.sub(T, Vector3(0.3, 0, 0.42), 0.0, 0.05 - (0.2 if dmg >= 2 else 0.0))
	for s: float in [-1.0, 1.0]:
		var rec := -0.2 * (_g(a, "rec2") if s > 0.0 else _g(a, "rec2b"))
		L.cylf(pg, Tg, 0.0, 0.9, 0.09, 0.0, L.rp(STEEL_D), 6, {"edge": false}, -1.0, s * 0.24)
		L.cylf(pg, Tg, 0.8 + rec, 2.1 + rec, 0.055, 0.0, L.rp(DARK), 6, {"edge": false}, -1.0, s * 0.24)
		flash(S, Tg, Vector3(2.15 + rec, s * 0.24, 0), _g(a, "flash2") if s > 0.0 else _g(a, "flash2b"), 0.55)


static func flash(S: Array, T: Dictionary, at: Vector3, k: float, size: float) -> void:
	if k <= 0.0:
		return
	var pt := M.part(S, 0.9)
	var r := size * k
	for i in 5:
		var t := TAU * i / 5.0
		var u := Vector3(0, cos(t), sin(t))
		M.dpoly(pt, T, [at, at + Vector3(0.45 * r, 0, 0) + u * 0.42 * r, at + Vector3(0.95 * r, 0, 0) + u * 0.1 * r], Color8(255, 150, 50))
	M.dpoly(pt, T, [at + Vector3(0, -0.16 * r, 0), at + Vector3(1.5 * r, 0, 0), at + Vector3(0, 0.16 * r, 0)], Color8(255, 232, 150))
	M.dpoly(pt, T, [at + Vector3(0, 0, -0.16 * r), at + Vector3(1.3 * r, 0, 0), at + Vector3(0, 0, 0.16 * r)], Color8(255, 252, 226))


# ================================================================== UR-3 freight car: drop-side wagon for 24 pallets
const F_DECK := 1.08
const F_SIDE := 1.0      # height of a drop side


static func _freight(S: Array, T: Dictionary, a: Dictionary, dmg: int) -> void:
	_headstock(S, T, 0.72, F_DECK, a, false)
	var pt := M.part(S, 0.1)
	b(pt, T, -HL, HL, -1.5, 1.5, F_DECK - 0.16, F_DECK, FRAME)
	for s: float in [-1.0, 1.0]:       # fish-bellied side sill with truss rods under it
		b(pt, T, -3.1, 3.1, s * 1.38 - 0.08, s * 1.38 + 0.08, 0.55, F_DECK - 0.16, HULL_D, Vector3.ZERO)
		b(pt, T, -HL, HL, s * 1.42 - 0.1, s * 1.42 + 0.1, 0.78, F_DECK - 0.1, HULL_D)
		rivets(pt, T, -HL, HL, s * 1.525, 0.9, 28, STEEL, s)
		b(pt, T, -0.55, 0.55, minf(s * 1.2, s * 1.46), maxf(s * 1.2, s * 1.46), 0.3, 0.55, STEEL_D)             # brake cylinder box
		L.cylr(pt, T, 2.1, 0.62, s * 1.47, s * 1.53, 0.24, L.rp(YEL), 8, {"cap_t": 2, "edge": false})           # hand brake wheel
	for i in 26:                       # plank floor
		var f := -6.2 + i * 0.5
		ln(pt, T, Vector3(f, -1.45, F_DECK + 0.004), Vector3(f, 1.45, F_DECK + 0.004), WOOD if i % 2 == 0 else Color8(98, 80, 58), UP)
	for e: float in [1.0, -1.0]:       # bulkheads: braced steel, 2.1 m
		var pb := M.part(S, 0.12)
		b(pb, T, minf(e * (HL - 0.2), e * (HL - 0.08)), maxf(e * (HL - 0.2), e * (HL - 0.08)), -1.5, 1.5, F_DECK, 3.05, HULL)
		for q: float in [-1.35, -0.45, 0.45, 1.35]:
			b(pb, T, minf(e * (HL - 0.08), e * HL), maxf(e * (HL - 0.08), e * HL), q - 0.06, q + 0.06, F_DECK, 3.05, HULL_D, Vector3.ZERO, {"edge": false})
		b(pb, T, minf(e * (HL - 0.22), e * HL), maxf(e * (HL - 0.22), e * HL), -1.52, 1.52, 3.05, 3.15, YEL)
		endq(pb, T, e * (HL + 0.003), -0.38, 0.38, 2.2, 2.75, L.TEAMG, e)
		M.dpoly(pb, T, [Vector3(e * (HL + 0.004), -0.38, 2.2), Vector3(e * (HL + 0.004), 0.38, 2.2), Vector3(e * (HL + 0.004), 0.38, 2.75), Vector3(e * (HL + 0.004), -0.38, 2.75)], L.TEAMG, Vector3(e, 0, 0), true)
	var dn := _g(a, "sides")           # four drop sides a side, hinged at the floor: 0 up and pinned, 1 hanging down over the sill
	for s: float in [-1.0, 1.0]:
		for i in 5:
			var fp := -6.1 + i * 3.05
			var pp := M.part(S, 0.14)
			b(pp, T, fp - 0.07, fp + 0.07, minf(s * 1.46, s * 1.6), maxf(s * 1.46, s * 1.6), F_DECK - 0.2, F_DECK + F_SIDE + 0.12, STEEL_D)
		for i in 4:
			var f0 := -6.0 + i * 3.05
			var f1 := f0 + 2.85
			var ps := M.part(S, 0.16)
			var t := dn * PI * 0.97
			var up := Vector3(0, s * sin(t), cos(t)) * F_SIDE
			var nn := Vector3(0, s * cos(t), -sin(t))
			var h := Vector3(0, s * 1.52, F_DECK - 0.02)
			var th := nn * 0.07
			if dmg >= 2 and i == 2 and s > 0.0:       # one side torn off
				continue
			var q := [Vector3(f0, 0, 0) + h, Vector3(f1, 0, 0) + h, Vector3(f1, 0, 0) + h + up, Vector3(f0, 0, 0) + h + up]
			M.prism(ps, T, q, th, L.rp(HULL))
			for z: float in [0.33, 0.66]:
				for sg: float in [0.0, 1.0]:
					var o := th * 1.02 if sg > 0.5 else -nn * 0.002
					ln(ps, T, Vector3(f0, 0, 0) + h + up * z + o, Vector3(f1, 0, 0) + h + up * z + o, HULL_D, nn if sg > 0.5 else -nn)
			for q2: float in [0.25, 0.5, 0.75]:
				var fx := lerpf(f0, f1, q2)
				ln(ps, T, Vector3(fx, 0, 0) + h + th * 1.03, Vector3(fx, 0, 0) + h + up + th * 1.03, HULL_L, nn)
			ln(ps, T, Vector3(f0, 0, 0) + h + up, Vector3(f1, 0, 0) + h + up, YEL)
	load_pallets(S, T, int(a.get("pallets", 0)), int(a.get("kind", -1)))


## 24 pallets, two abreast, twelve rows (1.02 m apart): the fill order runs from the middle outwards, so the car stays balanced.
static func pallet_slot(i: int) -> Vector3:
	var row := i / 2
	var k := (row + 1) / 2 * (1 if row % 2 == 1 else -1)
	var f := (k + 0.5 - (1.0 if row % 2 == 1 else 0.0) * 1.0 + 0.0) * 1.01
	f = [0.505, -0.505, 1.515, -1.515, 2.525, -2.525, 3.535, -3.535, 4.545, -4.545, 5.555, -5.555][row]
	return Vector3(f, -0.72 if i % 2 == 0 else 0.72, F_DECK + 0.01)


const PALLETS := [[Color8(112, 118, 84), Color8(66, 72, 48), 0.9], [Color8(142, 118, 80), Color8(88, 70, 46), 1.02], [Color8(96, 104, 108), Color8(58, 64, 68), 0.78], [Color8(128, 124, 108), Color8(196, 158, 72), 0.95]]


static func load_pallets(S: Array, T: Dictionary, n: int, kind := -1) -> void:
	for i in n:
		var p := pallet_slot(i)
		pallet(S, T, p, (i * 7 + i / 3) % 4 if kind < 0 else kind)


## One pallet: a timber base, then crates (0, 1), a tied sheeted stack (2) or drums (3).
static func pallet(S: Array, T: Dictionary, p: Vector3, kind: int) -> void:
	var k: Array = PALLETS[kind % 4]
	var pt := M.part(S, 0.3)
	b(pt, T, p.x - 0.48, p.x + 0.48, p.y - 0.6, p.y + 0.6, p.z, p.z + 0.13, WOOD, Vector3.ZERO, {"edge": false})
	var z0 := p.z + 0.13
	if kind % 4 == 3:
		for df: float in [-0.23, 0.23]:
			for dr: float in [-0.29, 0.29]:
				L.cylz(pt, T, p.x + df, p.y + dr, z0, z0 + 0.88, 0.22, L.rp(Color8(86, 104, 112)), 8, {"edge": false})
				ln(pt, T, Vector3(p.x + df, p.y + dr + 0.22, z0 + 0.45), Vector3(p.x + df + 0.1, p.y + dr + 0.2, z0 + 0.45), YEL)
		return
	b(pt, T, p.x - 0.45, p.x + 0.45, p.y - 0.56, p.y + 0.56, z0, z0 + float(k[2]), k[0], Vector3(0, 0, 0) if kind % 4 != 2 else Vector3(0.1, 0.1, 0.12))
	for s: float in [-1.0, 1.0]:
		ln(pt, T, Vector3(p.x - 0.45, p.y + s * 0.565, z0 + 0.45), Vector3(p.x + 0.45, p.y + s * 0.565, z0 + 0.45), k[1], Vector3(0, s, 0))
		ln(pt, T, Vector3(p.x, p.y + s * 0.565, z0), Vector3(p.x, p.y + s * 0.565, z0 + float(k[2])), k[1], Vector3(0, s, 0))
		ln(pt, T, Vector3(p.x + s * 0.455, p.y - 0.55, z0 + 0.45), Vector3(p.x + s * 0.455, p.y + 0.55, z0 + 0.45), k[1], Vector3(s, 0, 0))
	ln(pt, T, Vector3(p.x, p.y - 0.55, z0 + float(k[2]) + 0.002), Vector3(p.x, p.y + 0.55, z0 + float(k[2]) + 0.002), k[1], UP)


# ================================================================== UR-4 vehicle car: low frame, a deck on a slewing ring, drive-on ramps in the deck
static func _vehicle(S: Array, T: Dictionary, a: Dictionary, dmg: int) -> void:
	_headstock(S, T, 0.55, 0.78, a, false)
	var pt := M.part(S, 0.1)
	b(pt, T, -HL, HL, -1.3, 1.3, 0.52, 0.72, FRAME)
	b(pt, T, -3.0, 3.0, -1.4, 1.4, 0.22, 0.52, HULL_D)                    # slew motor, batteries and air between the bogies
	for s: float in [-1.0, 1.0]:
		rivets(pt, T, -3.0, 3.0, s * 1.405, 0.44, 12, STEEL, s)
		quad(pt, T, -2.4, -1.5, s * 1.406, 0.27, 0.46, YEL, s)
	L.cylz(pt, T, 0.0, 0.0, 0.7, 0.76, 1.25, L.rp(STEEL), 20, {"edge": false})     # the slewing ring, seen when the deck turns out
	for e: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:                                             # locking pins that hold the deck in line
			b(pt, T, e * 5.6 - 0.12, e * 5.6 + 0.12, s * 1.1 - 0.12, s * 1.1 + 0.12, 0.72, 0.76, YEL, Vector3.ZERO, {"edge": false})
	deck(S, M.sub(T, Vector3.ZERO, _g(a, "swing") * SWING), a, dmg)


## The deck in its own pose: a vehicle standing on it turns with it (yaw = car yaw + swing). Ramps slide out of the deck ends, then fold to the floor.
static func deck(S: Array, T: Dictionary, a: Dictionary, dmg := 0) -> void:
	var z := DECK_Z
	var pd := M.part(S, 0.2)
	b(pd, T, -DECK_L, DECK_L, -HW, HW, z - 0.14, z, STEEL_D)
	for s: float in [-1.0, 1.0]:
		quad(pd, T, -DECK_L, DECK_L, s * (HW + 0.004), z - 0.13, z - 0.01, HULL, s)
		for i in 16:
			var f := lerpf(-DECK_L, DECK_L, i / 16.0)
			if i % 2 == 0:
				quad(pd, T, f, f + DECK_L / 8.0, s * (HW + 0.006), z - 0.07, z - 0.0, YEL, s)
	for i in 31:                                       # chequer bars across two wheel paths
		var f := -DECK_L + 0.2 + i * 0.395
		for q in [[-1.5, -0.42], [0.42, 1.5]]:
			ln(pd, T, Vector3(f, q[0], z + 0.003), Vector3(f, q[1], z + 0.003), Color8(116, 116, 108) if i % 2 == 0 else Color8(64, 66, 62), UP)
	top(pd, T, -DECK_L, DECK_L, -0.1, 0.1, z + 0.003, DARK)      # chain slot
	for i in 7:
		M.dpx(pd, T, Vector3(-5.4 + i * 1.8, 0.0, z + 0.006), YEL, UP)
	top(pd, T, -0.55, 0.55, 0.12, 0.4, z + 0.004, L.TEAMG, true)
	for s: float in [-1.0, 1.0]:                       # kerb rails, open for 1.2 m at each end
		b(pd, T, -4.9, 4.9, s * (HW - 0.04) - 0.05, s * (HW - 0.04) + 0.05, z, z + 0.14, HULL_L)
		for f: float in [-3.6, -1.2, 1.2, 3.6]:         # chain winches in the kerb
			b(pd, T, f - 0.14, f + 0.14, s * HW - 0.12, s * HW + 0.1, z - 0.1, z + 0.2, YEL, Vector3.ZERO, {"edge": false})
	var ls := _g(a, "lash")
	if ls > 0.0:
		lash(S, T, ls)
	for e: float in [1.0, -1.0]:
		var k := _g(a, "ramp_a") if e > 0.0 else _g(a, "ramp_b")
		if k <= 0.0:
			continue
		# 0..0.5 the ramp slides out level, 0.5..1 it folds to the floor
		var out := clampf(k * 2.0, 0.0, 1.0) * RAMP_LEN
		var fold := clampf(k * 2.0 - 1.0, 0.0, 1.0) * asin((z - 0.06) / RAMP_LEN)
		var pr := M.part(S, 0.22)
		var d := Vector3(e * cos(fold), 0, -sin(fold)) * out
		for s: float in [-1.0, 1.0]:
			var r0 := s * 0.4
			var r1 := s * 1.5
			var h0 := Vector3(e * DECK_L, 0, z - 0.02)
			var qd := [h0 + Vector3(0, r0, 0), h0 + Vector3(0, r1, 0), h0 + d + Vector3(0, r1, 0), h0 + d + Vector3(0, r0, 0)]
			M.prism(pr, T, qd, Vector3(0, 0, -0.07), L.rp(STEEL))
			var n := 5
			for i in range(1, n):
				var q := h0 + d * (float(i) / n)
				ln(pr, T, q + Vector3(0, r0, 0.012), q + Vector3(0, r1, 0.012), STEEL_D, UP)
			ln(pr, T, h0 + d + Vector3(0, r0, 0.012), h0 + d + Vector3(0, r1, 0.012), YEL, UP)
		if fold > 0.0:
			for s: float in [-1.0, 1.0]:                # a leg drops under the deck end while a ramp is down
				L.rod(pr, T, Vector3(e * (DECK_L - 0.3), s * 1.3, z - 0.1), Vector3(e * (DECK_L - 0.3), s * 1.3, 0.05), 0.07, L.rp(STEEL_D))
				b(pr, T, e * (DECK_L - 0.3) - 0.16, e * (DECK_L - 0.3) + 0.16, s * 1.3 - 0.14, s * 1.3 + 0.14, 0.0, 0.06, DARK)


## Wheel chocks and four chain binders at the deck edge; k 0..1 they come up. A layer over the passenger: nothing here is fitted to one vehicle.
static func lash(S: Array, T: Dictionary, k: float) -> void:
	for e: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var pt := M.part(S, 0.6)
			var z := DECK_Z
			L.beam(pt, T, Vector3(e * 3.6, s * 1.62, z), Vector3(e * (3.6 - 0.5 * k), s * (1.62 - 0.12 * k), z + 0.15 + 0.62 * k), 0.09, 0.09, L.rp(YEL))
			b(pt, T, e * 4.35 - 0.16, e * 4.35 + 0.16, s * 1.0 - 0.4, s * 1.0 + 0.4, z, z + 0.05 + 0.24 * k, Color8(196, 92, 52), Vector3(0.12 if e < 0 else 0.0, 0.12 if e > 0 else 0.0, 0.0))


# ================================================================== damage
static func _damage(S: Array, T: Dictionary, car: String, dmg: int) -> void:
	var zt: float = {"engine": 2.905, "armour": 2.862, "freight": F_DECK + 0.02, "vehicle": DECK_Z + 0.012}[car]
	var pt := M.part(S, 0.7)
	var spots := [[2.4, -0.4, 0.9, 0.5], [-4.4, 0.3, 0.8, 0.5]] if dmg == 1 else [[2.4, -0.3, 1.5, 0.8], [-4.4, 0.2, 1.3, 0.8], [4.6, 0.4, 1.0, 0.6], [-0.9, 0.0, 0.7, 0.4]]
	for i in spots.size():
		var q: Array = spots[i]
		_blot(pt, T, q[0], q[1], q[2], q[3], zt, float(i) * 1.7)
	var zs: float = {"engine": 2.0, "armour": 1.25, "freight": 0.82, "vehicle": 0.72}[car]
	for s: float in [-1.0, 1.0]:
		var rs: float = {"engine": 1.2, "armour": 1.62, "freight": 1.62, "vehicle": 1.62}[car] * s
		for i in 2 + dmg * 2:
			var f := -5.2 + i * (10.4 / (2 + dmg * 2)) + 0.6 * sin(i * 2.1 + dmg)
			quad(pt, T, f, f + 0.5 + 0.25 * (i % 2), rs, zs - 0.12, zs + 0.22 + 0.12 * (i % 3), SCORCH, s)
			M.dpx(pt, T, Vector3(f + 0.2, rs + s * 0.01, zs + 0.05), STEEL, Vector3(0, s, 0))
	if dmg >= 2:
		var pf := M.part(S, 0.8)
		for c in [[2.4, -0.2], [-4.4, 0.2]] if dmg == 2 else [[1.9, -0.2], [-3.4, 0.2], [4.8, 0.1]]:
			flame(pf, T, Vector3(c[0], c[1], zt), 0.7 if dmg == 2 else 0.45)
	if dmg >= 3:
		var pw := M.part(S, 0.75)
		for i in 9:              # torn plates standing out of the hull and lying beside it
			var f := -5.5 + i * 1.35
			var s := 1.0 if i % 2 == 0 else -1.0
			M.prism(pw, T, [Vector3(f, s * 0.9, zt - 0.1), Vector3(f + 0.7, s * 1.1, zt - 0.05), Vector3(f + 0.5, s * 1.35, zt + 0.45), Vector3(f + 0.05, s * 1.2, zt + 0.35)], Vector3(0.0, 0.0, -0.06), L.rp(RUST if i % 3 else SCORCH))
			b(pw, T, f, f + 0.5, s * 2.15 - 0.2, s * 2.15 + 0.2, -0.05, 0.12, HULL_D if i % 2 else SCORCH, Vector3(0.1, 0.0, 0.1))


static func flame(pt: Dictionary, T: Dictionary, p: Vector3, k: float) -> void:
	for i in 4:
		var c := p + Vector3((i - 1.5) * 0.24, 0.14 * float(i % 2), 0.0)
		var h := (0.7 + 0.35 * float(i % 2) + 0.25 * float(i == 2)) * k
		M.dpoly(pt, T, [c + Vector3(-0.14, 0, 0), c + Vector3(0.14, 0, 0), c + Vector3(0.05, 0, h * 0.7), c + Vector3(0, 0, h), c + Vector3(-0.07, 0, h * 0.6)], Color8(255, 120, 30))
		M.dpoly(pt, T, [c + Vector3(-0.07, 0, 0), c + Vector3(0.07, 0, 0), c + Vector3(0, 0, h * 0.55)], Color8(255, 226, 110))


static func _blot(pt: Dictionary, T: Dictionary, cf: float, cr: float, rf: float, rr: float, z: float, sd: float) -> void:
	for ring in 2:
		var k := 1.0 if ring == 0 else 0.62
		var pts: Array = []
		for i in 10:
			var an := TAU * i / 10.0
			var j := 0.76 + 0.24 * sin(sd + i * 2.3)
			pts.append(Vector3(cf + cos(an) * rf * k * j, cr + sin(an) * rr * k * j, z + 0.001 * ring))
		M.dpoly(pt, T, pts, Color8(46, 38, 30) if ring == 0 else Color8(12, 11, 10), UP)
