extends RefCounted
## G13 LOG-01d-R: the Human A tunnel freight carrier ("Dray"), model only. Local axes as the rest of the kit: f forward
## (+f is end A), r right, z up, metres. See docs/g13/carrier/RESEARCH.md for what it is based on and why each part exists.
##
## Real basis: a self-propelled modular transporter (all-wheel steer, hydraulic height, battery power pack) with a
## flat deck, two hinged drive-on ramps (one each end, so it never turns round), four retractable corner towers that
## carry the lamps, the lidar and the tie-down arms, and a chain-lane pallet bed that sinks flush for vehicles.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const A = preload("res://tools/art/g13_air_models.gd")
const MG = preload("res://tools/art/g13_maglev_models.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")

const UH := Color8(98, 108, 92)       # bunker grey-green, as the air wing and the maglev
const UD := Color8(62, 70, 62)
const UP := Color8(128, 138, 120)
const STEEL := Color8(132, 138, 138)
const STEEL_D := Color8(74, 78, 76)
const DARK := Color8(34, 36, 36)
const TREAD := Color8(88, 92, 90)
const HAZ_Y := Color8(214, 168, 58)
const HAZ_K := Color8(36, 36, 34)
const LENS := Color8(120, 214, 176)
const WHITE := Color8(255, 246, 214)
const AMB := Color8(255, 176, 48)
const RED := Color8(220, 40, 36)
const GREEN := Color8(70, 220, 110)
const CHROME := Color8(186, 192, 190)
const SCORCH := Color8(26, 24, 22)

## Sizes in metres (the doc's size table repeats these).
const DECK_HL := 5.5        # deck half length (11.0 m)
const HW := 1.9             # half width (3.8 m overall)
const RAMP_L := 2.4         # each ramp
const RAMP_HW := 1.65
const ZD_KNEEL := 0.80
const ZD_TRAVEL := 0.90
const ZD_HIGH := 1.05
const TYRE_R := 0.35        # tyre radius (0.70 m across, 0.24 m wide), two per bogie side
const TYRE_W := 0.24
const PAIR_R := 1.60        # bogie pair centre, each side (tyre outer face flush with the 1.90 m deck edge)
const AX_PITCH := 1.30      # axle line pitch: the gap between tyres (0.60 m) is less than one tyre across
const AXLES := [-3.9, -2.6, -1.3, 0.0, 1.3, 2.6, 3.9]
const BAYS := [-3.25, -1.95, -0.65, 0.65, 1.95, 3.25]      # battery pods, one in each gap between axle lines
const BAY_HL := 0.22
const BAY_R0 := 1.5
const BAY_Z0 := 0.36
const WINCH_F := 4.85       # winch drum position at each end
const WINCH_Z := 0.36
const CHAIN_R := [-1.2, 0.0, 1.2]    # chain conveyor channel centres, 0.30 m wide
const APC_LF := 0.03        # APC origin when centred: its hull spans -3.50 .. +3.56 about the middle (nose toward -f)
const ARM_R := 1.74         # arm hinge line, inside the 3.80 m deck width (hinge ends reach 1.82)
const ARM_RAD := 0.115
const ARM_L := 0.9
const BOGIE_Y := Color8(186, 146, 52)    # painted bogie beam and swing arms
## The game APC (a_apc), measured from the model's own points by measure_apc() (the numbers below are what it printed):
## hull x -3.53 .. 3.56, wheels radius 0.54 at x 2.35, 1.15, -0.75, -1.95 and y 1.02 .. 1.45, widest part the mirrors (1.84),
## solid top 2.94 (remote weapon station), whip tips 3.38. The model is read-only from --apc-src, never copied here.
const APC_X0 := -3.53
const APC_X1 := 3.56
const APC_WHEELS := [2.35, 1.15, -0.75, -1.95]
const APC_WR := 0.54
const APC_WY0 := 1.02
const APC_WY1 := 1.45
const APC_SIDE := 1.84
const APC_TOP := 2.94
const APC_WHIP_TOP := 3.38
const ARM_F := [-2.32, 1.98]    # arm hinge stations: the APC's front and rear wheel hubs (APC_LF - 2.35, APC_LF + 1.95)
const TOWERS := [Vector2(5.2, 1.76), Vector2(5.2, -1.76), Vector2(-5.2, 1.76), Vector2(-5.2, -1.76)]


static func _f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


## Everything. a: zd deck height (m), rampA / rampB 0 (folded up as an end gate) .. 1 (down on the floor), tw tower height
## 0 (flush) .. 1, clamp 0 .. 1 (tie-down arms and track chocks closed), load "none" / "goods" / "apc", lf load position
## along the deck (m), npal pallets aboard (of 18), dir +1 end A leads / -1 end B leads, lamps bool (night), spin wheel
## phase, dmg 0 / 1 / 2.
static func build(S: Array, T: Dictionary, a := {}) -> void:
	var zd := _f(a, "zd", ZD_TRAVEL)
	var dmg := int(a.get("dmg", 0))
	var Tb := body_pose(T, dmg)
	_wheels(S, T, zd, a, dmg)
	_chassis(S, Tb, zd, a, dmg)
	_deck(S, Tb, zd, a)
	_ramp(S, Tb, zd, 1.0, _f(a, "rampA"), a, dmg)
	_ramp(S, Tb, zd, -1.0, _f(a, "rampB"), a, dmg)
	for t: Vector2 in TOWERS:
		_tower(S, Tb, zd, t, a, dmg)
	_load(S, Tb, zd, a)
	_decals(S, Tb, zd, a, dmg)
	if dmg >= 2:
		_shed(S, T)
		_fallen_head(S, M.sub(T, Vector3(TOWERS[1].x - 1.3, -HW - 0.8, 0.0), -PI / 2.0))


const LIST_LIGHT := 0.045    # rad: light damage, one flat tyre (0.09 m down at the deck edge)
const LIST_HEAVY := 0.12     # rad (7 deg): heavy damage, three flat tyres and the low side's suspension bled down


## The body frame: rolled toward the flat-tyre side (-r, the side the yaw 90 camera sees) when damaged.
static func body_pose(T: Dictionary, dmg: int) -> Dictionary:
	if dmg <= 0:
		return T
	return M.sub(T, Vector3.ZERO, 0.0, 0.0, LIST_LIGHT if dmg == 1 else LIST_HEAVY)


# ---------------------------------------------------------------- running gear: SPMT axle lines
## Seven axle lines, each side one pendulum bogie: a pair of tyres on a painted beam under a turntable. The whole bogie swivels.
static func _wheels(S: Array, T: Dictionary, zd: float, a: Dictionary, dmg: int) -> void:
	var pt := M.part(S, 0.5)
	var n := 0
	for fx: float in AXLES:
		for s: float in [-1.0, 1.0]:
			var wr := TYRE_R
			var zc := zd      # where this bogie's column meets the deck (follows the heavy list, so nothing floats)
			if dmg >= 1 and n == 12:
				wr = 0.16          # flat: the camera side, last axle line
			if dmg >= 2:
				zc = zd + s * PAIR_R * sin(LIST_HEAVY)
				if s < 0.0:
					wr = 0.26          # the whole low side sits squashed
					if n == 12 or n == 10 or n == 8:
						wr = 0.16      # three flat tyres in a row
			bogie(pt, T, fx, s * PAIR_R, s, zc, _steer(a, fx, s * PAIR_R), float(a.get("spin", 0.0)), wr, false)
			n += 1


## One bogie at (fx, rc) on side s: pair of tyres (light rims, hub nut, four lugs that turn with spin), the beam over them,
## the swing arm and chrome height cylinder on the outer side, the turntable column and slewing ring up to the deck, and the
## turntable base that stays square to the deck. cut = the outer tyre removed (cut-away view for the detail cell).
static func bogie(pt: Dictionary, T: Dictionary, fx: float, rc: float, s: float, zd: float, steer: float, spin: float,
		wr := TYRE_R, cut := false) -> void:
	var tyre: Array = L.rp(Color8(52, 54, 50))
	var hubc: Array = L.rp(Color8(188, 194, 186))
	var side: Array = L.rp(Color8(122, 124, 118))
	var Tw := M.sub(T, Vector3(fx, rc, 0.0), steer)      # bogie, tyres, beam and column turn together
	var zb := TYRE_R * 2.0
	var wsc := wr / TYRE_R
	for k: float in [-1.0, 1.0]:      # the pair: two tyres side by side
		if cut and k == s:
			continue
		var r0 := k * 0.02
		var r1 := k * (0.02 + TYRE_W)
		L.cylr(pt, Tw, 0.0, wr, minf(r0, r1), maxf(r0, r1), wr, tyre, 12, {"cap_t": 1, "edge": false})
		var dr := k if not cut else -k         # which way the visible face looks
		var fo := k * (0.02 + TYRE_W) if not cut else k * 0.02
		L.cylr(pt, Tw, 0.0, wr, minf(fo, fo + dr * 0.012), maxf(fo, fo + dr * 0.012), 0.31 * wsc, side, 12, {"edge": false})            # sidewall
		L.cylr(pt, Tw, 0.0, wr, minf(fo, fo + dr * 0.03), maxf(fo, fo + dr * 0.03), 0.17 * wsc, hubc, 8, {"edge": false})              # rim
		L.cylr(pt, Tw, 0.0, wr, minf(fo, fo + dr * 0.045), maxf(fo, fo + dr * 0.045), 0.07 * wsc, L.rp(DARK), 6, {"edge": false})       # hub nut
		if dr == s:      # four tread lugs, a full tone lighter than the tyre, turn with the wheel
			for j in 4:
				var ang := spin + TAU * j / 4.0
				for rad in [0.22, 0.28]:
					M.dpx(pt, Tw, Vector3(cos(ang) * rad * wsc, fo + dr * 0.02, wr + sin(ang) * rad * wsc), Color8(210, 214, 202), Vector3(0, dr, 0))
	L.bx(pt, Tw, -0.17, 0.17, -0.31, 0.31, zb, zb + 0.07, L.rp(BOGIE_Y), Vector3.ZERO, {"edge": false})                   # bogie beam over the pair
	L.cylz(pt, Tw, 0.0, 0.0, zb + 0.07, zd - 0.16, 0.175, L.rp(STEEL), 10, {"edge": false})                               # turntable column, 0.35 m across
	L.cylz(pt, Tw, 0.0, 0.0, zb + 0.07, zb + 0.11, 0.215, L.rp(DARK), 10, {"edge": false})                                # slewing ring
	var ro := s * (0.02 + TYRE_W + 0.05)
	L.rod(pt, Tw, Vector3(0.0, ro, TYRE_R), Vector3(-0.2, ro, zb + 0.06), 0.06, L.rp(BOGIE_Y), 5)                         # trailing swing arm
	L.rod(pt, Tw, Vector3(0.18, ro, zb + 0.07), Vector3(0.04, ro, TYRE_R + 0.05), 0.05, L.rp(CHROME), 5)                    # height cylinder
	L.bx(pt, T, fx - 0.24, fx + 0.24, minf(s * 0.9, rc + s * 0.24), maxf(s * 0.9, rc + s * 0.24), zd - 0.16, zd - 0.08, L.rp(UD), Vector3.ZERO, {"edge": false})     # turntable base on the deck underside


## Steering angle of the hub at (f, r): "steer" 0 straight, "mode" 1 crab (every hub the same angle, the carrier slides
## sideways to centre on a bay), 2 spin (hubs square to the circle round the middle: turn on the spot, used only inside a bay).
static func _steer(a: Dictionary, f: float, r: float) -> float:
	var mode := int(a.get("mode", 0))
	if mode == 1:
		return _f(a, "steer")
	if mode == 2:
		return atan2(f, -r) * _f(a, "steer", 1.0)
	return 0.0


# ---------------------------------------------------------------- frame, battery bays, winches
static func _chassis(S: Array, T: Dictionary, zd: float, a: Dictionary, dmg: int) -> void:
	var pt := M.part(S, 1.0)
	L.bx(pt, T, -WINCH_F + 0.4, WINCH_F - 0.4, -0.92, 0.92, zd - 0.42, zd - 0.16, L.rp(UD), Vector3(0.08, 0.08, 0.08))      # spine: power pack and hydraulics
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -DECK_HL, DECK_HL, minf(s * 1.5, s * HW), maxf(s * 1.5, s * HW), zd - 0.10, zd + 0.02, L.rp(UH), Vector3(0.02, 0.02, 0.04))   # side member
		L.bx(pt, T, -DECK_HL, DECK_HL, minf(s * 1.5, s * HW), maxf(s * 1.5, s * HW), zd + 0.0, zd + 0.1, L.rp(UP), Vector3(0.0, 0.0, 0.05))      # side curb
		for f: float in [-3.4, 0.0, 3.4]:                                                                  # tie-down eyes in the curb
			L.bx(pt, T, f - 0.1, f + 0.1, s * (HW - 0.12) - 0.07, s * (HW - 0.12) + 0.07, zd + 0.1, zd + 0.16, L.rp(STEEL_D))
		for gi in BAYS.size():      # battery bays: a hatched pod in each gap between axle lines, green light when healthy
			_bay(pt, T, zd, s, BAYS[gi], gi, dmg)
	# team band on the curb, centre stripe on the underframe nose
	for e: float in [-1.0, 1.0]:
		L.bx(pt, T, e * DECK_HL - 0.12, e * DECK_HL + 0.12, -HW, HW, zd - 0.3, zd - 0.02, L.rp(UD), Vector3.ZERO, {})
		M.dline(pt, T, Vector3(e * (DECK_HL + 0.125), -1.5, zd - 0.16), Vector3(e * (DECK_HL + 0.125), 1.5, zd - 0.16), HAZ_Y, Vector3(e, 0, 0))
	M.dpoly(pt, T, [Vector3(-1.2, HW + 0.006, zd - 0.14), Vector3(1.2, HW + 0.006, zd - 0.14), Vector3(1.2, HW + 0.006, zd - 0.02), Vector3(-1.2, HW + 0.006, zd - 0.02)],
		L.TEAM, Vector3(0, 1, 0), true)
	M.dpoly(pt, T, [Vector3(1.2, -HW - 0.006, zd - 0.14), Vector3(-1.2, -HW - 0.006, zd - 0.14), Vector3(-1.2, -HW - 0.006, zd - 0.02), Vector3(1.2, -HW - 0.006, zd - 0.02)],
		L.TEAM, Vector3(0, -1, 0), true)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, 0.15, 0.95, s * (HW - 0.2) - 0.02, s * (HW - 0.2) + 0.02, zd + 0.1, zd + 0.3, L.rp(STEEL_D))    # hand rail
	for s: float in [-1.0, 1.0]:      # hydraulic and cable runs along the spine
		M.dline(pt, T, Vector3(-WINCH_F + 0.4, s * 0.925, zd - 0.24), Vector3(WINCH_F - 0.4, s * 0.925, zd - 0.24), Color8(40, 70, 90), Vector3(0, s, 0))
		M.dline(pt, T, Vector3(-WINCH_F + 0.4, s * 0.925, zd - 0.3), Vector3(WINCH_F - 0.4, s * 0.925, zd - 0.3), Color8(150, 60, 40), Vector3(0, s, 0))

	# the lamp bar on each nose, under the ramp hinge: leading end white, trailing end red (seen from outside the gate)
	var on := bool(a.get("lamps", false))
	for e: float in [-1.0, 1.0]:
		var lead := float(a.get("dir", 1.0)) * e > 0.0
		var lc := WHITE if lead else RED
		if not on:
			lc = lc.darkened(0.4)
		L.bx(pt, T, e * DECK_HL, e * (DECK_HL + 0.1), -1.3, 1.3, zd - 0.33, zd - 0.14, L.rp(DARK))
		for i in 9:
			var r := -1.12 + i * 0.28
			if dmg >= 1 and e < 0.0 and i == 3:
				continue
			M.dpoly(pt, T, [Vector3(e * (DECK_HL + 0.105), r, zd - 0.31), Vector3(e * (DECK_HL + 0.105), r + 0.2, zd - 0.31),
				Vector3(e * (DECK_HL + 0.105), r + 0.2, zd - 0.17), Vector3(e * (DECK_HL + 0.105), r, zd - 0.17)], lc, Vector3(e, 0, 0))
	for e: float in [-1.0, 1.0]:      # winch bays under both ends
		_winch(pt, T, zd, e)


## One battery pod on side s at f: dark-green hatch with a frame, louvres, a handle and a status light (red and the hatch
## thrown open on the damaged one).
static func _bay(pt: Dictionary, T: Dictionary, zd: float, s: float, f: float, gi: int, dmg: int) -> void:
	var r0 := minf(s * BAY_R0, s * HW)
	var r1 := maxf(s * BAY_R0, s * HW)
	var blown := dmg >= 2 and gi == 2 and s < 0.0
	var z0 := BAY_Z0
	var z1 := zd - 0.10
	L.bx(pt, T, f - BAY_HL, f + BAY_HL, r0, r1, z0, z1, L.rp(UH if not blown else SCORCH), Vector3(0.02, 0.02, 0.03), {})
	var rr := s * (HW + 0.006)
	var nl := Vector3(0, s, 0)
	var fr := Color8(150, 158, 150)
	for q in 2:      # hatch frame
		var zq := z0 + 0.04 if q == 0 else z1 - 0.04
		M.dline(pt, T, Vector3(f - BAY_HL + 0.03, rr, zq), Vector3(f + BAY_HL - 0.03, rr, zq), fr, nl)
	for q in 2:
		var fq := f - BAY_HL + 0.03 if q == 0 else f + BAY_HL - 0.03
		M.dline(pt, T, Vector3(fq, rr, z0 + 0.04), Vector3(fq, rr, z1 - 0.04), fr, nl)
	for q in 3:      # louvres
		var fq := f - 0.1 + q * 0.1
		M.dline(pt, T, Vector3(fq, rr, z0 + 0.09), Vector3(fq, rr, z0 + 0.2), DARK, nl)
	M.dline(pt, T, Vector3(f - 0.13, rr, z1 - 0.09), Vector3(f + 0.13, rr, z1 - 0.09), RED if blown else GREEN, nl)
	M.dpx(pt, T, Vector3(f + BAY_HL - 0.06, rr, (z0 + z1) * 0.5 + 0.02), HAZ_Y, nl)       # handle
	if blown:      # the hatch door hangs open on its bottom hinge, its pale inner face out; a black opening, flames out of it
		var ro := s * HW
		var out := Vector3(0, s, 0)
		var hz0 := z0 + 0.015
		var hz1 := z1 - 0.01
		M.dpoly(pt, T, [Vector3(f - 0.21, ro + s * 0.008, hz0), Vector3(f + 0.21, ro + s * 0.008, hz0), Vector3(f + 0.21, ro + s * 0.008, hz1),
			Vector3(f - 0.21, ro + s * 0.008, hz1)], Color8(4, 4, 4), out)                                     # the opening, black
		M.dline(pt, T, Vector3(f - 0.17, ro + s * 0.01, hz0 + 0.03), Vector3(f + 0.17, ro + s * 0.01, hz0 + 0.03), Color8(255, 90, 20), out)       # embers on the sill
		for k in 3:      # three flame tongues out of the opening, licking up the skirt past the curb
			var fk := f - 0.12 + k * 0.12
			var top := hz1 + 0.4 + 0.2 * float(k % 2) + 0.15 * float(k == 1)
			M.dpoly(pt, T, [Vector3(fk - 0.08, ro + s * 0.012, hz0 + 0.08), Vector3(fk + 0.08, ro + s * 0.012, hz0 + 0.08), Vector3(fk + 0.04, ro + s * 0.012, top * 0.6 + hz0 * 0.4),
				Vector3(fk + 0.01, ro + s * 0.012, top), Vector3(fk - 0.05, ro + s * 0.012, top * 0.55 + hz0 * 0.45)], Color8(255, 120, 30), out)
			M.dpoly(pt, T, [Vector3(fk - 0.04, ro + s * 0.016, hz0 + 0.1), Vector3(fk + 0.04, ro + s * 0.016, hz0 + 0.1), Vector3(fk, ro + s * 0.016, (top + hz0) * 0.5)],
				Color8(255, 226, 110), out)
		var Th := M.sub(T, Vector3(f, ro + s * 0.02, z0 + 0.02), 0.0, 0.0, s * 1.15)      # hinge at the sill, door swung down and out (it rests on the floor)
		L.bx(pt, Th, -0.21, 0.21, minf(0.0, s * 0.035), maxf(0.0, s * 0.035), -0.44, 0.0, L.rp(Color8(206, 210, 198)), Vector3.ZERO, {})
		M.dline(pt, Th, Vector3(-0.2, s * 0.037, -0.02), Vector3(0.2, s * 0.037, -0.02), HAZ_Y, out)             # hinge strip
		M.dline(pt, Th, Vector3(-0.14, s * 0.037, -0.22), Vector3(0.14, s * 0.037, -0.22), Color8(70, 74, 70), out)   # stiffener on the inner face
		M.dpx(pt, Th, Vector3(0.12, s * 0.037, -0.36), SCORCH, out)


## The winch bays at both ends: a 0.5 m drum with yellow flanges and wound cable in a frame, cable out over a fairlead roller.
static func _winch(pt: Dictionary, T: Dictionary, zd: float, e: float, cut_near := false) -> void:
	var f := e * WINCH_F
	for s: float in [-1.0, 1.0]:      # frame plates (the near one is cut away in the detail cell)
		if not (cut_near and s < 0.0):
			L.bx(pt, T, f - 0.34, f + 0.34, s * 0.98 - 0.03, s * 0.98 + 0.03, WINCH_Z - 0.3, zd - 0.16, L.rp(STEEL_D))
		L.cylr(pt, T, f, WINCH_Z, s * 0.82, s * 0.90, 0.34, L.rp(HAZ_Y), 10, {"edge": false})        # flange
	L.cylr(pt, T, f, WINCH_Z, -0.82, 0.82, 0.25, L.rp(STEEL), 12, {"edge": false})                  # drum, 0.5 m
	for k in 6:      # cable wraps
		M.dline(pt, T, Vector3(f, -0.7 + k * 0.28, WINCH_Z + 0.255), Vector3(f + e * 0.2, -0.7 + k * 0.28, WINCH_Z + 0.2), Color8(190, 190, 180), Vector3(0, 0, 1))
	L.cylr(pt, T, e * (DECK_HL - 0.12), zd - 0.26, -0.4, 0.4, 0.07, L.rp(STEEL), 8, {"edge": false})  # fairlead roller at the deck end
	M.dline(pt, T, Vector3(f + e * 0.1, 0.0, WINCH_Z + 0.25), Vector3(e * (DECK_HL - 0.12), 0.0, zd - 0.19), Color8(230, 230, 220), Vector3(0, 0, 1))


# ---------------------------------------------------------------- deck: recessed chain conveyors, stakes
static func _deck(S: Array, T: Dictionary, zd: float, a: Dictionary) -> void:
	var pt := M.part(S, 1.05)
	var f0 := -DECK_HL + 0.12
	var f1 := DECK_HL - 0.12
	var goods := String(a.get("load", "none")) == "goods"
	# deck plate in strips; the three conveyor channels are real recesses between them
	var strips := [[-1.5, -1.35], [-1.05, -0.15], [0.15, 1.05], [1.35, 1.5]]
	for st: Array in strips:
		L.bx(pt, T, f0, f1, st[0], st[1], zd - 0.16, zd, L.rp(TREAD))
		var k := f0 + 0.25
		while k < f1:
			M.dline(pt, T, Vector3(k, st[0] + 0.03, zd + 0.003), Vector3(k, st[1] - 0.03, zd + 0.003), Color8(120, 126, 124), Vector3(0, 0, 1))
			k += 0.5
	for r: float in CHAIN_R:
		L.bx(pt, T, f0, f1, r - 0.15, r + 0.15, zd - 0.17, zd - 0.14, L.rp(DARK), Vector3.ZERO, {"edge": false})      # channel floor, 0.14 m down
		for side: float in [-1.0, 1.0]:      # chain: a row of light links and dark pins on each side of the channel
			var k := f0 + 0.1
			var i := 0
			while k < f1:
				M.dpx(pt, T, Vector3(k, r + side * 0.075, zd - 0.138), Color8(176, 182, 174) if i % 2 == 0 else Color8(96, 100, 94), Vector3(0, 0, 1))
				k += 0.125
				i += 1
		var kk := f0 + 0.05
		while kk < f1:      # roller axle every 0.25 m
			M.dline(pt, T, Vector3(kk, r - 0.14, zd - 0.139), Vector3(kk, r + 0.14, zd - 0.139), Color8(70, 74, 70), Vector3(0, 0, 1))
			kk += 0.25
	for s: float in [-1.0, 1.0]:      # guide lip along each outer edge
		L.bx(pt, T, f0, f1, minf(s * 1.5, s * 1.58), maxf(s * 1.5, s * 1.58), zd, zd + 0.09, L.rp(UP), Vector3(0.0, 0.0, 0.03))
	# goods mode: stakes and a restraint rail along each side (folded flat for a vehicle)
	var up := 1.0 if (goods or bool(a.get("stakes", false))) else 0.0
	for s: float in [-1.0, 1.0]:
		for k in 6:
			var f := -4.4 + k * 1.76
			L.bx(pt, T, f - 0.07, f + 0.07, s * 1.80 - 0.07, s * 1.80 + 0.07, zd + 0.09, zd + 0.15 + 1.35 * up, L.rp(STEEL_D))
		L.bx(pt, T, -4.5, 4.5, s * 1.80 - 0.05, s * 1.80 + 0.05, zd + 0.15 + 1.35 * up, zd + 0.22 + 1.35 * up, L.rp(HAZ_Y))


# ---------------------------------------------------------------- ramps (one each end)
static func _ramp(S: Array, T: Dictionary, zd: float, e: float, down: float, a: Dictionary, dmg: int) -> void:
	var pt := M.part(S, 1.2)
	# a bifold ramp: stowed it is a 1.2 m end gate (inner leaf up, outer leaf folded back down against it), lowered both
	# leaves lie as one slope to the floor.
	var u := clampf(down, 0.0, 1.0)
	var seg := RAMP_L * 0.5
	var floor_ang := asin(clampf(zd / RAMP_L, 0.0, 0.95))
	var yaw := 0.0 if e > 0.0 else PI
	var a1 := lerpf(deg_to_rad(90.0), -floor_ang, u)
	var a2 := lerpf(-PI, 0.0, u)
	var kinked := dmg >= 2 and e > 0.0
	if kinked:
		yaw += 0.10                                     # bent hinge pin
		a1 = lerpf(deg_to_rad(90.0), -floor_ang - 0.30, u)    # the inner leaf sags steeper
		a2 += 0.85 * u                                  # and the outer leaf is kinked up off the floor at the fold
	var T1 := M.sub(T, Vector3(e * DECK_HL, 0.0, zd - 0.04), yaw, a1)
	var T2 := M.sub(T1, Vector3(seg, 0.0, 0.0), 0.0, a2, 0.45 * u if kinked else 0.0)     # kinked: the outer leaf twisted too
	var on := bool(a.get("lamps", false))
	var lead := float(a.get("dir", 1.0)) * e > 0.0
	var lc := WHITE if lead else RED
	if not on:
		lc = lc.darkened(0.35)
	for k in 2:
		var Tk := T1 if k == 0 else T2
		L.bx(pt, Tk, 0.0, seg, -RAMP_HW, RAMP_HW, -0.05, 0.05, L.rp(UP), Vector3(0.0, 0.0, 0.02))
		for s: float in [-1.0, 1.0]:      # guide flares, taller toward the tip
			L.bx(pt, Tk, 0.0, seg, minf(s * RAMP_HW, s * (RAMP_HW + 0.15)), maxf(s * RAMP_HW, s * (RAMP_HW + 0.15)), -0.05, 0.13, L.rp(UD), Vector3(0.08, 0.0, 0.0))
		for q in 6:
			M.dline(pt, Tk, Vector3(0.1 + q * 0.2, -RAMP_HW, 0.052), Vector3(0.1 + q * 0.2, RAMP_HW, 0.052), Color8(120, 126, 124), Vector3(0, 0, 1))
		for q in 5:   # hazard chevrons on the underside / outer face
			var x0 := 0.1 + q * 0.24
			M.dpoly(pt, Tk, [Vector3(x0, -RAMP_HW, -0.052), Vector3(x0 + 0.12, -RAMP_HW, -0.052), Vector3(x0 + 0.12, RAMP_HW, -0.052), Vector3(x0, RAMP_HW, -0.052)],
				HAZ_Y if q % 2 == 0 else HAZ_K, Vector3(0, 0, -1))
	M.dline(pt, T2, Vector3(seg, -RAMP_HW, 0.05), Vector3(seg, RAMP_HW, 0.05), HAZ_Y, Vector3(0, 0, 1))
	if kinked:      # the crease at the fold: a bright bent edge on top, scraped dark just below it
		M.dline(pt, T2, Vector3(0.02, -RAMP_HW, 0.056), Vector3(0.02, RAMP_HW, 0.056), Color8(240, 240, 226), Vector3(0, 0, 1))
		M.dline(pt, T1, Vector3(seg - 0.06, -RAMP_HW, 0.056), Vector3(seg - 0.06, RAMP_HW, 0.056), Color8(40, 40, 38), Vector3(0, 0, 1))
	L.bx(pt, T2, seg - 0.12, seg, -0.07, 0.07, 0.05, 0.14, L.rp(HAZ_Y))        # winch hook


# ---------------------------------------------------------------- corner towers
static func _tower(S: Array, T: Dictionary, zd: float, t: Vector2, a: Dictionary, dmg: int) -> void:
	var pt := M.part(S, 1.3)
	var tw := clampf(_f(a, "tw", 1.0), 0.0, 1.0)
	var h := 0.22 + 1.78 * tw
	var fx := t.x
	var r := t.y
	var s := signf(r)
	var lead := float(a.get("dir", 1.0)) * signf(fx) > 0.0
	var on := bool(a.get("lamps", false))
	var snapped := dmg >= 2 and fx > 0.0 and r < 0.0
	var hh := h * 0.5 if snapped else h
	L.bx(pt, T, fx - 0.2, fx + 0.2, r - 0.14, r + 0.14, zd + 0.1, zd + 0.1 + hh, L.rp(UH), Vector3(0.02, 0.02, 0.02))
	if tw > 0.35 and not snapped:
		M.dline(pt, T, Vector3(fx - 0.2, r + s * 0.145, zd + 0.1 + h * 0.3), Vector3(fx + 0.2, r + s * 0.145, zd + 0.1 + h * 0.3), HAZ_Y, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(fx - 0.2, r + s * 0.145, zd + 0.1 + h * 0.5), Vector3(fx + 0.2, r + s * 0.145, zd + 0.1 + h * 0.5), HAZ_K, Vector3(0, s, 0))
	# head: lidar dome, amber beacon, two lamps facing along the lane
	var zt := zd + 0.1 + h
	if snapped:      # broken off at half height: a jagged stub with torn rods (the head fell off the low side, see _fallen_head)
		var zs := zd + 0.1 + hh
		L.bx(pt, T, fx - 0.2, fx + 0.2, r - 0.14, r + 0.14, zs, zs + 0.06, L.rp(SCORCH))
		L.rod(pt, T, Vector3(fx - 0.1, r, zs), Vector3(fx - 0.05, r + 0.05, zs + 0.3), 0.035, L.rp(STEEL_D), 4)
		L.rod(pt, T, Vector3(fx + 0.1, r, zs), Vector3(fx + 0.15, r - 0.03, zs + 0.2), 0.035, L.rp(STEEL_D), 4)
		return
	L.bx(pt, T, fx - 0.26, fx + 0.26, r - 0.19, r + 0.19, zt, zt + 0.3, L.rp(DARK), Vector3(0.05, 0.05, 0.05))
	L.cylz(pt, T, fx, r, zt + 0.3, zt + 0.34, 0.17, L.rp(STEEL), 10, {"edge": false})                  # lidar dome: rim, dark glass 0.28 m, glint
	L.cylz(pt, T, fx, r, zt + 0.34, zt + 0.52, 0.14, L.rp(Color8(26, 52, 62)), 10, {"glass": true}, 0.1)
	for gq in 4:
		M.dpx(pt, T, Vector3(fx + 0.14 * cos(gq * PI * 0.5 + 0.8), r + 0.14 * sin(gq * PI * 0.5 + 0.8), zt + 0.47), LENS, Vector3(cos(gq * PI * 0.5 + 0.8), sin(gq * PI * 0.5 + 0.8), 0))
	if dmg >= 1 and fx > 0.0 and r > 0.0:
		M.dline(pt, T, Vector3(fx - 0.1, r, zt + 0.52), Vector3(fx + 0.12, r, zt + 0.40), SCORCH, Vector3(0, 0, 1))
	var sg := signf(fx)
	var lc := WHITE if lead else RED
	if not on:
		lc = lc.darkened(0.35)
	if dmg >= 1 and fx > 0.0 and r < 0.0:
		lc = Color8(30, 30, 30)       # a dead lamp
	M.dpoly(pt, T, [Vector3(fx + sg * 0.265, r - 0.14, zt + 0.06), Vector3(fx + sg * 0.265, r + 0.14, zt + 0.06), Vector3(fx + sg * 0.265, r + 0.14, zt + 0.22),
		Vector3(fx + sg * 0.265, r - 0.14, zt + 0.22)], lc, Vector3(sg, 0, 0))
	var bc := AMB if (on or bool(a.get("beacon", false))) else AMB.darkened(0.45)
	L.cylz(pt, T, fx, r, zt + 0.52, zt + 0.62, 0.07, L.rp(bc), 6, {"edge": false})
	M.dpx(pt, T, Vector3(fx, r + s * 0.195, zt + 0.15), LENS, Vector3(0, s, 0))


## The head of the snapped end A tower (heavy damage) fell off the listing low side and lies on its side on the floor below it:
## the dark cap (lamp face still on it), then the teal lidar dome with its glints and the amber beacon, pointing along local +r
## (T turns that toward the middle of the carrier, so the camera sees it in profile).
static func _fallen_head(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1.3)
	var hf := 0.0
	var hr := 0.0
	var z0 := 0.005
	var zc := z0 + 0.19
	L.bx(pt, T, hf - 0.26, hf + 0.26, hr, hr + 0.3, z0, z0 + 0.38, L.rp(DARK), Vector3(0.03, 0.03, 0.03))                   # the cap
	M.dpoly(pt, T, [Vector3(hf + 0.265, hr + 0.06, z0 + 0.06), Vector3(hf + 0.265, hr + 0.24, z0 + 0.06), Vector3(hf + 0.265, hr + 0.24, z0 + 0.32),
		Vector3(hf + 0.265, hr + 0.06, z0 + 0.32)], WHITE.darkened(0.3), Vector3(1, 0, 0))                                   # its lamp face
	L.cylr(pt, T, hf, zc, hr + 0.3, hr + 0.34, 0.17, L.rp(STEEL), 10, {"edge": false})                                         # dome rim
	L.cylr(pt, T, hf, zc, hr + 0.34, hr + 0.52, 0.14, L.rp(Color8(70, 150, 168)), 10, {"edge": false})                         # lidar dome
	for gq in 3:
		M.dpx(pt, T, Vector3(hf - 0.06 + gq * 0.06, hr + 0.44, zc + 0.12), LENS, Vector3(0, 0, 1))
	L.cylr(pt, T, hf, zc, hr + 0.52, hr + 0.64, 0.08, L.rp(AMB), 6, {"edge": false})                                           # beacon
	M.dpx(pt, T, Vector3(hf, hr + 0.6, zc + 0.08), Color8(255, 236, 160), Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(hf - 0.1, hr - 0.02, z0 + 0.3), Vector3(hf - 0.05, hr - 0.3, z0 + 0.02), Color8(30, 30, 30), Vector3.ZERO)    # torn cable end


# ---------------------------------------------------------------- the load
## Height of the floor-to-deck surface at f: the deck, then a ramp lying down to the floor at either end.
static func _h(f: float, zd: float) -> float:
	var d := absf(f) - DECK_HL
	if d <= 0.0:
		return zd
	return maxf(0.0, zd * (1.0 - d / ramp_run(zd)))


## Horizontal run of a lowered ramp (the leaf is RAMP_L long along the slope).
static func ramp_run(zd: float) -> float:
	return sqrt(RAMP_L * RAMP_L - zd * zd)


## True when the APC is on the deck far enough for chocks and conveyor covers to be in place.
static func _aboard(a: Dictionary) -> bool:
	var lf := _f(a, "lf", APC_LF)
	return (lf > -1.4 and lf < 1.5) or _f(a, "clamp") > 0.0


static func _load(S: Array, T: Dictionary, zd: float, a: Dictionary) -> void:
	var kind := String(a.get("load", "none"))
	if kind == "apc":
		_apc(S, T, zd, a)
	elif kind == "goods":
		var n := clampi(int(a.get("npal", 18)), 0, 18)
		var pt := M.part(S, 1.5)
		for i in n:
			var col := i % 3
			var row := i / 3
			MG.pallet(S, T, -4.5 + row * 1.8, (col - 1) * 1.2 + 0.0, zd + 0.02, i)
		if n >= 18:    # cargo net over the top: a cross strap every second row and a long strap down the middle
			var z_top := zd + 0.02 + 0.14 + 0.62
			for row in range(0, 6, 2):
				M.dline(pt, T, Vector3(-4.5 + row * 1.8 + 0.9, -1.75, z_top + 0.02), Vector3(-4.5 + row * 1.8 + 0.9, 1.75, z_top + 0.02), HAZ_Y, Vector3(0, 0, 1))
	if kind == "apc":
		_arms(S, T, zd, a)


# ---------------------------------------------------------------- the game APC (a_apc), loaded read-only
## Directory holding the preview models (upg_models4.gd and the files it preloads), set from --apc-src by the sheet script.
## Nothing of that folder is copied into the repo.
static var apc_dir := ""
static var _apc_mod = null


static func apc_ready() -> bool:
	if _apc_mod == null and apc_dir != "":
		var p := apc_dir.path_join("upg_models4.gd")
		if FileAccess.file_exists(p):
			_apc_mod = load(p)
	return _apc_mod != null


## The APC scene in pose TA (its own drawing, unaltered). ph = metres rolled, for the wheel spokes. Empty without --apc-src.
static func apc_parts(TA: Dictionary, ph := 0.0) -> Array:
	var S2: Array = []
	if not apc_ready():
		return S2
	_apc_mod.P.a = {"ph": ph}
	_apc_mod.apc(S2, TA, {})
	return S2


## Bounds of the APC's own faces and decals in its local metres (identity pose): {"lo": Vector3, "hi": Vector3, "face_hi": float}.
static func measure_apc() -> Dictionary:
	var S2 := apc_parts(M.pose(Vector2.ZERO, 0.0))
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := -lo
	var fhi := -1e9
	for p: Dictionary in S2:
		for fc: Dictionary in p.f:
			for q: Vector3 in fc.w:
				lo = Vector3(minf(lo.x, q.x), minf(lo.y, q.y), minf(lo.z, q.z))
				hi = Vector3(maxf(hi.x, q.x), maxf(hi.y, q.y), maxf(hi.z, q.z))
				fhi = maxf(fhi, q.z)
		for d: Dictionary in p.dec:
			var ws: Array = []
			if d.k == "poly":
				ws = Array(d.w)
			elif d.k == "line":
				ws = [d.a, d.b]
			else:
				ws = [d.a]
			for q: Vector3 in ws:
				lo = Vector3(minf(lo.x, q.x), minf(lo.y, q.y), minf(lo.z, q.z))
				hi = Vector3(maxf(hi.x, q.x), maxf(hi.y, q.y), maxf(hi.z, q.z))
	return {"lo": lo, "hi": hi, "face_hi": fhi}


## Where the APC sits for position lf: pitch from its front and rear wheels, then the lowest of its wheel rims and hull
## underside samples (measured against deck, ramp and floor) sets the height, so it rests on the deck lip, never in it.
static func apc_pose(lf: float, zd: float) -> Dictionary:
	var ff: float = lf - APC_WHEELS[0]
	var fr: float = lf - APC_WHEELS[3]
	var pitch := atan2(_h(ff, zd) - _h(fr, zd), fr - ff)
	var sp := sin(pitch)
	var cp := cos(pitch)
	var pts: Array = []
	for wx: float in APC_WHEELS:
		for i in 13:
			var an := deg_to_rad(180.0 + 15.0 * i)
			pts.append(Vector2(wx + cos(an) * APC_WR, APC_WR + sin(an) * APC_WR))
	for i in 29:
		pts.append(Vector2(-3.4 + i * 0.25, 0.45))       # lower hull underside
	var z0 := -1e9
	for q: Vector2 in pts:
		var wf := lf - (q.x * cp - q.y * sp)
		z0 = maxf(z0, _h(wf, zd) - (q.x * sp + q.y * cp))
	return {"z0": z0 + 0.025, "pitch": pitch}


static func _apc(S: Array, T: Dictionary, zd: float, a: Dictionary) -> void:
	var lf := _f(a, "lf", APC_LF)
	var ps := apc_pose(lf, zd)
	var z0: float = ps.z0
	var TA := M.sub(T, Vector3(lf, 0.0, z0), PI, ps.pitch)
	M.merge(S, apc_parts(TA, float(a.get("aph", 0.0))), 2.0, 0.0, 7)
	if not _aboard(a):
		return
	var pt := M.part(S, 1.4)
	var cl := clampf(_f(a, "clamp"), 0.0, 1.0)
	for s: float in [-1.0, 1.0]:      # the outer conveyor channels close under flush hatch plates, in the APC's wheel paths
		L.bx(pt, T, -DECK_HL + 0.14, DECK_HL - 0.14, s * 1.2 - 0.15, s * 1.2 + 0.15, zd - 0.05, zd - 0.005, L.rp(TREAD), Vector3.ZERO, {"edge": false})
		for e: float in [-1.0, 1.0]:      # wheel chocks: yellow wedges ahead of the front wheel and behind the rear wheel, on each wheel path
			var fw := lf - APC_WHEELS[0] - 0.48 if e < 0.0 else lf - APC_WHEELS[3] + 0.48      # wall face touches the tyre
			var gap := 0.5 * (1.0 - cl)
			var wall := fw - gap if e < 0.0 else fw + gap
			var c0 := wall - 0.5 if e < 0.0 else wall
			var ti := Vector3(0.0, 0.5, 0.0) if e < 0.0 else Vector3(0.5, 0.0, 0.0)
			L.bx(pt, T, c0, c0 + 0.5, s * 1.2 - 0.2, s * 1.2 + 0.2, zd, zd + 0.30, L.rp(HAZ_Y), ti, {})
			M.dline(pt, T, Vector3(wall + (0.01 if e < 0.0 else -0.0), s * 1.2 - 0.2, zd + 0.15), Vector3(wall + (0.01 if e < 0.0 else -0.0), s * 1.2 + 0.2, zd + 0.15), HAZ_K, Vector3(e, 0, 0))
			L.bx(pt, T, c0 + 0.1, c0 + 0.4, s * 1.2 - 0.03, s * 1.2 + 0.03, zd + 0.05, zd + 0.34 - 0.04, L.rp(HAZ_K), Vector3.ZERO, {"edge": false})     # lifting handle


## Tie-down arms: four yellow arms hinged on the curb inside the 3.80 m deck width, 0.9 m long. Open they lie flat along the curb;
## closed they stand up and inward and a chain with an orange lever binder runs from the dark hook at the tip to a hook ring on the
## outer hub of the APC's front or rear wheel (the APC has no lashing eyes and is not altered).
static func _arms(S: Array, T: Dictionary, zd: float, a: Dictionary) -> void:
	var pt := M.part(S, 1.45)
	var cl := clampf(_f(a, "clamp"), 0.0, 1.0)
	var phi := deg_to_rad(66.0) * cl
	var seated := absf(_f(a, "lf", APC_LF) - APC_LF) < 0.01
	var z0 := zd + 0.025
	for s: float in [-1.0, 1.0]:
		for ae: float in ARM_F:
			var sg := -signf(ae)
			var base := Vector3(ae, s * ARM_R, zd + 0.19)
			var d := Vector3(sg * cos(phi), 0.0, sin(phi))
			var tip := base + d * ARM_L
			L.cylr(pt, T, ae, zd + 0.19, s * ARM_R - 0.08, s * ARM_R + 0.08, 0.12, L.rp(STEEL_D), 8, {"edge": false})          # hinge
			L.rod(pt, T, base, tip, ARM_RAD, L.rp(HAZ_Y), 6)
			L.bx(pt, T, tip.x - 0.13, tip.x + 0.13, tip.y - 0.11, tip.y + 0.11, tip.z - 0.14, tip.z + 0.04, L.rp(DARK), Vector3.ZERO, {})      # hook block
			if cl > 0.05 and seated:
				var hub := Vector3(ae, s * (APC_WY1 + 0.02), z0 + APC_WR)
				L.bx(pt, T, hub.x - 0.08, hub.x + 0.08, minf(hub.y, hub.y + s * 0.07), maxf(hub.y, hub.y + s * 0.07), hub.z - 0.08, hub.z + 0.08, L.rp(STEEL), Vector3.ZERO, {})   # hook ring on the wheel
				var sag := 0.04 + 0.25 * (1.0 - cl)
				var n := 8
				for i in n:
					var p0 := tip.lerp(hub, float(i) / n)
					var p1 := tip.lerp(hub, float(i + 1) / n)
					p0.z -= sag * sin(PI * float(i) / n)
					p1.z -= sag * sin(PI * float(i + 1) / n)
					L.rod(pt, T, p0, p1, 0.06, L.rp(Color8(226, 230, 220) if i % 2 == 0 else Color8(40, 40, 38)), 4)
				var mid := tip.lerp(hub, 0.5)
				mid.z -= sag
				L.bx(pt, T, mid.x - 0.14, mid.x + 0.14, mid.y - 0.09, mid.y + 0.09, mid.z - 0.09, mid.z + 0.09, L.rp(Color8(240, 110, 30)), Vector3.ZERO, {})     # lever binder


# ---------------------------------------------------------------- bogie detail (cut-away at k times the game scale)
## One running-gear station for the detail cell: one bogie of the left side (the side the camera sees) with a piece of the deck frame above it
## (deck plate and side member opened over the middle bogie so its turntable base and column show). The scene is built in carrier metres and
## then scaled about the origin by k, so the renderer draws it at k times the pixel density: a detail view, not game scale.
static func detail_bogie(S: Array, T: Dictionary, steer: float, cut: bool, zd: float, k: float, spin := 0.0) -> void:
	var S2: Array = []
	var Tt := M.sub(T, Vector3(0.0, PAIR_R, 0.0))      # the left side (-r) is the one the game camera sees
	var pt := M.part(S2, 0.5)
	bogie(pt, Tt, 0.0, -PAIR_R, -1.0, zd, steer, spin, TYRE_R, cut)
	var pf := M.part(S2, 1.0)
	var cutc := Color8(255, 214, 90)       # the cut faces, yellow
	for seg: Array in [[-1.3, -0.75], [0.75, 1.3]]:
		L.bx(pf, Tt, seg[0], seg[1], -HW, -1.5, zd - 0.10, zd + 0.02, L.rp(UH), Vector3(0.02, 0.02, 0.04))               # side member
		L.bx(pf, Tt, seg[0], seg[1], -HW, -1.5, zd + 0.0, zd + 0.1, L.rp(UP), Vector3(0.0, 0.0, 0.05))                   # curb
		L.bx(pf, Tt, seg[0], seg[1], -1.5, -0.9, zd - 0.16, zd, L.rp(TREAD), Vector3.ZERO, {})                            # deck plate, attached to the member
	for f: float in [-0.75, 0.75]:      # cut faces across member, curb and plate
		L.bx(pf, Tt, f - 0.015, f + 0.015, -HW, -0.9, zd - 0.16, zd + 0.1, L.rp(cutc), Vector3.ZERO, {"edge": false})
	for f: float in [-1.0, 1.0]:      # frame ribs under the plate: member to spine
		L.bx(pf, Tt, f * 0.9 - 0.04, f * 0.9 + 0.04, -HW, -0.7, zd - 0.16, zd - 0.02, L.rp(UD), Vector3.ZERO, {"edge": false})
	L.bx(pf, Tt, -1.3, 1.3, -0.9, -0.7, zd - 0.42, zd - 0.16, L.rp(UD), Vector3.ZERO, {})                                 # spine
	scale_scene(S2, k)
	for p: Dictionary in S2:
		S.append(p)


## Screen points (pixels in the cell) for the numbered marks of the bogie detail cell: name -> Vector2.
static func detail_marks(T: Dictionary, steer: float, zd: float, k: float) -> Dictionary:
	var Tt := M.sub(T, Vector3(0.0, PAIR_R, 0.0))
	var Tw := M.sub(Tt, Vector3(0.0, -PAIR_R, 0.0), steer)
	var zb := TYRE_R * 2.0
	var o: Vector2 = T.o
	var q := {
		"outer": M.wm(Tw, Vector3(0.0, -0.26, 0.3)), "inner": M.wm(Tw, Vector3(0.35, 0.14, 0.28)), "gap": M.wm(Tw, Vector3(0.35, 0.0, 0.28)),
		"inner_cut": M.wm(Tw, Vector3(0.1, -0.02, 0.22)),
		"turntable": M.wm(M.sub(Tt, Vector3(0.0, -PAIR_R, 0.0)), Vector3(0.152, -0.152, zb + 0.09)), "column": M.wm(Tw, Vector3(0.12, 0.1, zd - 0.14)),
		"plate": M.wm(Tt, Vector3(0.9, -1.15, zd)), "member": M.wm(Tt, Vector3(0.9, -1.9, zd - 0.04)),
		"arm": M.wm(Tw, Vector3(-0.1, -0.31, 0.5)), "cyl": M.wm(Tw, Vector3(0.11, -0.31, 0.58))}
	var out := {}
	for n: String in q:
		out[n] = M.scr_w(o, (q[n] as Vector3) * k)
	return out


## The winch bay at one end, cut open: the near frame plate and the deck over the drum are left out, so the drum with its yellow flanges and
## wound cable, the fairlead roller at the deck end, and the cable running out over the lowered ramp to the hook are all seen. k times game scale.
static func detail_winch(S: Array, T: Dictionary, k: float) -> Dictionary:
	var zd := ZD_TRAVEL
	var S2: Array = []
	var Tt := M.sub(T, Vector3(-WINCH_F, 0.0, 0.0))
	var pt := M.part(S2, 1.0)
	_winch(pt, Tt, zd, 1.0, true)
	L.bx(pt, Tt, WINCH_F - 1.4, WINCH_F - 0.4, -0.92, 0.92, zd - 0.42, zd - 0.16, L.rp(UD), Vector3(0.08, 0.08, 0.08))        # spine and power pack
	L.bx(pt, Tt, DECK_HL - 0.12, DECK_HL + 0.12, -HW, HW, zd - 0.3, zd - 0.02, L.rp(UD), Vector3.ZERO, {})                  # end block
	L.bx(pt, Tt, WINCH_F - 1.4, DECK_HL - 0.12, 0.92, 1.5, zd - 0.16, zd, L.rp(TREAD))                                      # deck plate, far half only
	L.bx(pt, Tt, WINCH_F - 1.4, DECK_HL - 0.12, 1.5, HW, zd - 0.10, zd + 0.02, L.rp(UH))                                    # far side member
	L.bx(pt, Tt, WINCH_F - 1.4, DECK_HL - 0.12, 1.5, HW, zd, zd + 0.1, L.rp(UP))
	for f: float in [WINCH_F - 1.4, DECK_HL - 0.12]:
		L.bx(pt, Tt, f - 0.012, f + 0.012, 0.92, HW, zd - 0.16, zd + 0.1, L.rp(Color8(255, 214, 90)), Vector3.ZERO, {"edge": false})
	var run := 1.3      # the cable runs out over the floor ramp (not drawn here, so the drum stays in view) to the hook block
	L.bx(pt, Tt, DECK_HL + run - 0.1, DECK_HL + run + 0.1, -0.12, 0.12, 0.02, 0.2, L.rp(HAZ_Y))
	M.dline(pt, Tt, Vector3(DECK_HL - 0.12, 0.0, zd - 0.19), Vector3(DECK_HL + run - 0.1, 0.0, 0.2), Color8(240, 240, 230), Vector3(0, 0, 1))
	M.dline(pt, Tt, Vector3(DECK_HL - 0.12, 0.05, zd - 0.19), Vector3(DECK_HL + run - 0.1, 0.05, 0.2), Color8(60, 60, 56), Vector3(0, 0, 1))
	scale_scene(S2, k)
	for p: Dictionary in S2:
		S.append(p)
	var q := {"drum": M.wm(Tt, Vector3(WINCH_F, 0.0, WINCH_Z + 0.26)), "flange": M.wm(Tt, Vector3(WINCH_F, 0.85, WINCH_Z)),
		"fairlead": M.wm(Tt, Vector3(DECK_HL - 0.12, 0.0, zd - 0.19)), "cable": M.wm(Tt, Vector3(DECK_HL + run * 0.55, 0.0, 0.5 * zd * 0.45 + 0.15)),
		"hook": M.wm(Tt, Vector3(DECK_HL + run - 0.06, 0.0, 0.14)), "frame": M.wm(Tt, Vector3(WINCH_F, 0.98, WINCH_Z + 0.2)), "spine": M.wm(Tt, Vector3(WINCH_F - 0.9, 0.0, zd - 0.3))}
	var out := {}
	for n: String in q:
		out[n] = M.scr_w(T.o, (q[n] as Vector3) * k)
	return out


## Uniform scale of a built scene about the world origin (faces, decals, part sums). Normals stay as they are.
static func scale_scene(S: Array, k: float) -> void:
	for p: Dictionary in S:
		p.sum = (p.sum as Vector3) * k
		for fc: Dictionary in p.f:
			var w := PackedVector3Array()
			for q: Vector3 in fc.w:
				w.append(q * k)
			fc.w = w
			fc.c = (fc.c as Vector3) * k
		for d: Dictionary in p.dec:
			if d.k == "poly":
				var w2 := PackedVector3Array()
				for q: Vector3 in d.w:
					w2.append(q * k)
				d.w = w2
			else:
				d.a = (d.a as Vector3) * k
				if d.k == "line":
					d.b = (d.b as Vector3) * k


# ---------------------------------------------------------------- stencils, scuffs, damage
static func _decals(S: Array, T: Dictionary, zd: float, a: Dictionary, dmg: int) -> void:
	var pt := M.part(S, 1.6)
	for s: float in [-1.0, 1.0]:
		MG._stencil(pt, T, 3.6, s * (HW + 0.008), zd - 0.14, 0.16, 4)
	if dmg >= 1:      # scorch: big dark blotches on the deck and curb (pale surfaces, so they read at 1x), soot streaks up the skirts
		var pd := M.part(S, 1.06)
		for b in [[-2.7, -0.7, 0.85, 0.6, 1.0], [0.3, 0.7, 0.7, 0.55, 2.0], [2.7, -0.5, 0.8, 0.6, 3.0], [-0.4, -1.2, 0.45, 0.3, 4.0], [4.1, 0.8, 0.5, 0.4, 5.0]]:
			_blot(pd, T, b[0], b[1], b[2], b[3], zd + 0.012, b[4])
		_blot(pd, T, -2.2, -1.7, 0.4, 0.15, zd + 0.102, 6.0)
		_blot(pd, T, 1.9, -1.7, 0.5, 0.15, zd + 0.102, 7.0)
		for sc in [[-3.2, 1.0, 1.4], [1.0, -1.0, 2.2], [4.0, 1.0, 0.9]]:
			M.dpoly(pt, T, [Vector3(sc[0], sc[1] * (HW + 0.01), zd - 0.2), Vector3(sc[0] + sc[2], sc[1] * (HW + 0.01), zd - 0.2),
				Vector3(sc[0] + sc[2] * 0.8, sc[1] * (HW + 0.01), zd + 0.02), Vector3(sc[0] + 0.2, sc[1] * (HW + 0.01), zd - 0.02)], SCORCH, Vector3(0, sc[1], 0))
		M.dline(pt, T, Vector3(2.6, HW + 0.01, zd - 0.22), Vector3(3.0, HW + 0.01, zd + 0.0), Color8(20, 20, 18), Vector3(0, 1, 0))
		M.dline(pt, T, Vector3(2.4, HW + 0.01, zd - 0.1), Vector3(3.2, HW + 0.01, zd - 0.2), Color8(150, 154, 150), Vector3(0, 1, 0))
	if dmg >= 2:
		L.bx(pt, T, 0.4, 1.6, -0.55, 0.55, zd + 0.01, zd + 0.1, L.rp(SCORCH))        # a blown battery hatch
		M.dpoly(pt, T, [Vector3(0.6, -0.3, zd + 0.11), Vector3(1.4, 0.0, zd + 0.11), Vector3(0.9, 0.35, zd + 0.11)], Color8(255, 120, 40), Vector3(0, 0, 1))
		for k in 4:      # deck fire: flame tongues standing up from the burnt patch (their smoke is drawn by smoke_layer)
			var fc := 0.75 + k * 0.22
			var rc := -0.25 + 0.16 * float(k % 2)
			var top := zd + 0.45 + 0.18 * float(k % 2) + 0.12 * float(k == 2)
			M.dpoly(pt, T, [Vector3(fc - 0.12, rc, zd + 0.1), Vector3(fc + 0.12, rc, zd + 0.1), Vector3(fc + 0.05, rc, top - 0.15), Vector3(fc, rc, top),
				Vector3(fc - 0.06, rc, top - 0.2)], Color8(255, 120, 30))
			M.dpoly(pt, T, [Vector3(fc - 0.06, rc + 0.01, zd + 0.11), Vector3(fc + 0.06, rc + 0.01, zd + 0.11), Vector3(fc, rc + 0.01, (top + zd) * 0.5)], Color8(255, 226, 110))


## One scorch blotch on a flat surface at (cf, cr): a soot ring with a near-black core, irregular outline.
static func _blot(pt: Dictionary, T: Dictionary, cf: float, cr: float, rf: float, rr: float, z: float, sd: float) -> void:
	for ring in 2:
		var k := 1.0 if ring == 0 else 0.62
		var pts: Array = []
		for i in 10:
			var an := TAU * i / 10.0
			var j := 0.78 + 0.22 * sin(sd + i * 2.3)
			pts.append(Vector3(cf + cos(an) * rf * k * j, cr + sin(an) * rr * k * j, z + 0.001 * ring))
		M.dpoly(pt, T, pts, Color8(46, 38, 30) if ring == 0 else Color8(10, 9, 8), Vector3(0, 0, 1))


## Pallets shed on the floor beside the carrier (heavy damage), one stacked askew on another.
static func _shed(S: Array, T: Dictionary) -> void:
	MG.pallet(S, T, -3.0, -3.4, 0.02, 3)
	MG.pallet(S, T, -4.6, -3.2, 0.02, 7)
	MG.pallet(S, T, -3.2, -3.5, 0.78, 11)


## Lamp points for the night glow: [local point, colour, radius px]. Leading end white, trailing end red.
static func lamp_points(a: Dictionary) -> Array:
	var zd := _f(a, "zd", ZD_TRAVEL)
	var d := float(a.get("dir", 1.0))
	var out: Array = []
	for e: float in [-1.0, 1.0]:
		var lead := d * e > 0.0
		var col: Color = WHITE if lead else RED
		for i in 5:
			out.append([Vector3(e * (DECK_HL + 0.12), -1.0 + i * 0.5, zd - 0.24), col, 9 if lead else 5])
	for t: Vector2 in TOWERS:
		var lead := d * signf(t.x) > 0.0
		out.append([Vector3(t.x + signf(t.x) * 0.3, t.y, zd + 0.1 + 0.22 + 1.78 + 0.14), WHITE if lead else RED, 11 if lead else 6])
		out.append([Vector3(t.x, t.y, zd + 0.1 + 0.22 + 1.78 + 0.57), AMB, 7])
	return out


## Every number the sheet prints, from the constants above (metres). g13_carrier_sheet.gd writes it to facts.json.
static func lf_front_chock_end() -> float:
	return APC_LF - APC_WHEELS[0] - 0.48 - 0.5      # far end of the chock ahead of the front wheel (toward -f)


static func facts() -> Dictionary:
	var zd := ZD_TRAVEL
	var zt := zd + 0.1 + 2.0                       # tower head base at travel
	var out := {}
	out["deck_len"] = 2.0 * DECK_HL
	out["len_gates"] = 2.0 * (DECK_HL + 0.12)
	out["width"] = 2.0 * HW
	out["width_arms"] = 2.0 * (ARM_R + 0.08)
	out["zd_low"] = ZD_KNEEL
	out["zd_travel"] = ZD_TRAVEL
	out["zd_high"] = ZD_HIGH
	out["ramp_len"] = RAMP_L
	out["ramp_run_low"] = ramp_run(ZD_KNEEL)
	out["ramp_deg"] = rad_to_deg(asin(ZD_KNEEL / RAMP_L))
	out["len_one_ramp"] = 2.0 * (DECK_HL + 0.12) + ramp_run(ZD_KNEEL)
	out["len_two_ramps"] = 2.0 * (DECK_HL + 0.12 + ramp_run(ZD_KNEEL))
	out["tower_top"] = zt + 0.62                   # beacon top
	out["tower_head_top"] = zt + 0.3
	out["tower_dome_top"] = zt + 0.52
	out["tower_r"] = 1.76
	out["tower_down_top"] = zd + 0.1 + 0.22 + 0.62 # towers sunk: stub plus head and beacon
	out["axle_lines"] = AXLES.size()
	out["tyres"] = AXLES.size() * 4
	out["tyre_dia"] = TYRE_R * 2.0
	out["tyre_w"] = TYRE_W
	out["pair_w"] = 2.0 * TYRE_W + 0.04
	out["axle_pitch"] = AXLES[1] - AXLES[0]
	out["tyre_gap"] = AXLES[1] - AXLES[0] - TYRE_R * 2.0
	out["column_dia"] = 0.35
	out["spine_bottom_low"] = ZD_KNEEL - 0.42
	out["bays"] = BAYS.size() * 2
	out["axles"] = AXLES
	out["pair_r"] = PAIR_R
	out["arm_r"] = ARM_R
	out["arm_len"] = ARM_L
	out["arm_tip_z"] = zd + 0.19 + ARM_L * sin(deg_to_rad(66.0))
	out["winch_drum"] = 0.5
	out["deck_use_len"] = 2.0 * (DECK_HL - 0.12)
	out["deck_use_w"] = 3.0
	out["channel_w"] = 0.30
	out["pallets"] = 18
	# the APC, centred at APC_LF with its nose toward -f; the constants are checked against measure_apc() when it is available
	var z0 := zd + 0.025
	out["apc_hull_len"] = APC_X1 - APC_X0
	out["apc_span_f0"] = APC_LF - APC_X1
	out["apc_span_f1"] = APC_LF - APC_X0
	var gate := DECK_HL - 0.05
	out["apc_gap_front"] = gate + (APC_LF - APC_X1)
	out["apc_gap_rear"] = gate - (APC_LF - APC_X0)
	out["apc_gap_side"] = HW - APC_SIDE
	out["apc_width"] = 2.0 * APC_SIDE
	out["apc_top"] = z0 + APC_TOP
	out["apc_whip_top"] = z0 + APC_WHIP_TOP
	out["apc_wheel_y0"] = APC_WY0
	out["apc_wheel_y1"] = APC_WY1
	out["apc_wheel_r"] = APC_WR
	out["apc_wheels"] = APC_WHEELS
	out["arm_hinge_outer"] = ARM_R + 0.08
	out["arm_tip_z_over_deck"] = 0.19 + ARM_L * sin(deg_to_rad(66.0))
	## Profile of the APC as drawn (metres, read from the model's boxes for the cross-section diagram; the APC is not altered)
	out["apc_profile"] = {"lower_y": 0.98, "lower_z": [0.45, 1.1], "upper_y": 1.36, "upper_z": [1.05, 2.28], "stow_y": 1.62,
		"stow_z": [1.3, 1.75], "mirror_y": [1.62, 1.84], "mirror_z": [2.1, 2.4], "rws_y": [-0.05, 0.93], "rws_z": [2.28, 2.94],
		"whip_y": 1.2, "whip_z": [2.28, 3.38]}
	out["chock_len"] = 0.5
	out["chock_h"] = 0.30
	out["chock_front_clear"] = gate + lf_front_chock_end()
	if apc_ready():
		var m := measure_apc()
		out["apc_measured_lo"] = [m.lo.x, m.lo.y, m.lo.z]
		out["apc_measured_hi"] = [m.hi.x, m.hi.y, m.hi.z]
		out["apc_measured_face_top"] = m.face_hi
		var ok: bool = absf(m.lo.x - APC_X0) < 0.02 and absf(m.hi.x - APC_X1) < 0.02 and absf(m.hi.y - APC_SIDE) < 0.02 and absf(m.face_hi - APC_TOP) < 0.02 and absf(m.hi.z - APC_WHIP_TOP) < 0.02
		out["apc_constants_match_measure"] = ok
		if not ok:
			print("G13_CARRIER WARNING constants differ from the APC measured: ", m)
	return out


# ---------------------------------------------------------------- smoke (a pixel layer laid over the finished render)
## The mesh renderer draws flat, outlined solids, so a plume built from boxes comes out as grey blocks. Smoke is drawn
## after the render instead, straight into the 1x image: soft round puffs, dark and dense over the fire, wider, lighter and
## thinner as they rise, edges broken by an ordered dither, so the carrier and the floor show through. Same method in the
## sprites. T = the cell pose the model was built with.
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]


static func smoke_layer(img: Image, T: Dictionary, a: Dictionary) -> void:
	var dmg := int(a.get("dmg", 0))
	if dmg < 2:
		return
	var zd := _f(a, "zd", ZD_TRAVEL)
	var Tb := body_pose(T, dmg)
	var o := M.scr(T, Vector3.ZERO)
	var vs := absf((M.scr(T, Vector3(0, 0, 1)) - o).y)       # screen px per metre up
	# [source on the body, its facing, puffs]: the blown hatch on the low side, the deck fire
	var srcs := [[Vector3(BAYS[2], -HW - 0.03, zd + 0.25), Vector3(0, -1, 0), 11], [Vector3(1.0, -0.1, zd + 0.55), Vector3(0, 0, 1), 10]]
	for sc: Array in srcs:
		var p0 := M.scr(Tb, sc[0])
		var n: Vector3 = sc[1]
		var seen := n.z > 0.5 or M.wdir(Tb, n).dot(M.VIEW) > 0.0
		for i in range(int(sc[2]) - 1, -1, -1):       # top puff first, so the dense low ones lie over it
			if not seen and i < 3:
				continue                                  # behind the carrier: only the part that rises above it shows
			var rise := 0.2 + i * 0.5
			var c := p0 + (M.scr(T, Vector3(0.03 * i * i + 0.05 * i, 0.0, rise)) - o)
			var rp := (0.3 + 0.11 * i) * vs
			var g := 0.09 + 0.03 * i
			var al := 0.92 - 0.06 * i
			_puff(img, c, rp, g, al)
			_puff(img, c + Vector2(-0.6 * rp, 0.25 * rp + float(i % 2)), rp * 0.62, g + 0.02, al * 0.85)
			_puff(img, c + Vector2(0.55 * rp, 0.1 * rp - float(i % 2)), rp * 0.55, g + 0.03, al * 0.8)


## One puff in screen pixels: centre c, radius r, grey g (0..1), alpha al. Lit from the upper left like the rest of the kit.
static func _puff(img: Image, c: Vector2, r: float, g: float, al: float) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in range(int(floor(c.y - r - 1.0)), int(ceil(c.y + r + 1.0))):
		for x in range(int(floor(c.x - r - 1.0)), int(ceil(c.x + r + 1.0))):
			if x < 0 or y < 0 or x >= w or y >= h:
				continue
			var dx := (x + 0.5 - c.x) / r
			var dy := (y + 0.5 - c.y) / r
			var d := sqrt(dx * dx + dy * dy)
			if d > 1.0:
				continue
			var t := (d - 0.62) / 0.38
			if t > 0.0 and (float(BAYER[(y & 3) * 4 + (x & 3)]) + 0.5) / 16.0 < t:
				continue      # broken, dithered edge
			var v := clampf(g + 0.07 * clampf(-0.6 * dx - 0.8 * dy, -1.0, 1.0), 0.0, 1.0)
			img.set_pixel(x, y, img.get_pixel(x, y).blend(Color(v, v * 0.98, v * 0.95, al * (1.0 - 0.3 * d))))
