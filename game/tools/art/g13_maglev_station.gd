extends RefCounted
## G13 slice 8 LOG-05-R: the maglev terminal floor's working parts as metre-scale models on the project kit
## (owner decision 7, 2026-12-10: a dedicated terminal floor with full-length platforms, a visible bending switch,
## a transfer table, a vehicle ramp to the freight lift and a troop / evacuation concourse). Local f along the track,
## r across, z up; z = 0 is the trough floor and the bunker floor sits at the platform height G.DECK.
## Design proposals for the owner's review only: nothing here is wired into the game.
##
## Mechanisms, from real systems:
##   - bending switch: a continuous steel trough beam on short spans, each second support carrying an electro-mechanical
##     rack-and-pinion drive that pushes the beam sideways on cross rails until it lies in a smooth S into the other
##     track, then locking pins drop (Transrapid bending switches: welded steel multi-span beams, drives on every
##     second support, locking mechanisms);
##   - transfer table: a deck carrying one car-length of trough that rolls sideways across a pit on cross rails
##     (Transrapid "transfer tables"; also how depots shunt cars between parallel tracks);
##   - platform screen doors in front of the hovering cars (standard on automated metros);
##   - freight lift: a vehicle platform in its own shaft between four guide columns (Specs/05 freight lifts).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const A = preload("res://tools/art/g13_air_models.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")

const FLOOR := Color8(108, 110, 102)     # bunker floor slab
const FLOOR_D := Color8(88, 90, 84)
const PLAT := Color8(126, 128, 118)
const STEEL := G.STEEL
const STEEL_D := G.STEEL_D
const DARK := G.DARK
const UH := G.UH
const UD := G.UD
const AMBER := G.AMBER
const GLASS_P := Color(0.55, 0.78, 0.86, 0.35)   # platform screen door glass
const SIG_G := Color8(90, 220, 120)
const SIG_R := Color8(236, 62, 52)

const TRACK := 5.6           # track centre spacing (3.8 m trough + 1.8 m between)
const SW_L := 36.0           # bending switch length (6 spans of 6 m), compressed from the real ~78 m low-speed switch;
                             # long enough that a 20 m car's bogies stay inside the trough through the S
const SW_SPANS := 6


static func _haz(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, n: int, nl: Vector3) -> void:
	G._haz(pt, T, a, b, n, nl)


## Platform beside a track, f0..f1, from r = r0 to r1 (r0 is the track edge side). opt: doors 0 (shut) .. 1 (open),
## door_f (centres of the door openings), canopy (columns + light beam), sign.
static func platform(S: Array, T: Dictionary, f0: float, f1: float, r0: float, r1: float, opt := {}) -> void:
	var pt := M.part(S, -0.5)
	var s := signf(r1 - r0)
	var ra := minf(r0, r1)
	var rb := maxf(r0, r1)
	L.bx(pt, T, f0, f1, ra, rb, -0.45, G.DECK, L.rp(PLAT))
	var e := r0 + s * 0.05
	M.dline(pt, T, Vector3(f0, r0 + s * 0.18, G.DECK + 0.005), Vector3(f1, r0 + s * 0.18, G.DECK + 0.005), G.HAZ_Y, Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(f0, r0 + s * 0.32, G.DECK + 0.005), Vector3(f1, r0 + s * 0.32, G.DECK + 0.005), G.HAZ_Y, Vector3(0, 0, 1))
	var n := int(floor((f1 - f0) / 4.0))
	for i in n:   # floor tile seams
		var f := f0 + (i + 1) * 4.0
		M.dline(pt, T, Vector3(f, ra + 0.4, G.DECK + 0.004), Vector3(f, rb - 0.1, G.DECK + 0.004), Color8(112, 114, 104), Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(f0, r0, G.DECK), Vector3(f1, r0, G.DECK), Color8(150, 150, 140), Vector3(0, -s, 0))
	# platform screen doors: glass panels on a low sill with openings at the car doors
	var dp := M.part(S, 0.6)
	var op := clampf(float(opt.get("doors", 0.0)), 0.0, 1.0)
	var df: Array = opt.get("door_f", [])
	var x := r0 + s * 0.5
	var f := f0 + 0.3
	while f < f1 - 0.3:
		var fe := minf(f + 2.0, f1 - 0.3)
		var gap := false
		for c in df:
			if fe > float(c) - 0.9 and f < float(c) + 0.9:
				gap = true
		var p0 := Vector3(f, x, G.DECK)
		if gap:   # door leaves slide apart
			var w := (fe - f) * 0.5 * (1.0 - op * 0.9)
			for q in [[f, f + w], [fe - w, fe]]:
				_screen(dp, T, float(q[0]), float(q[1]), x, s, true)
		else:
			_screen(dp, T, f, fe, x, s, false)
		f = fe + 0.1
	if bool(opt.get("canopy", true)):
		var cp := M.part(S, 0.8)
		var xc := r1 - s * 0.6
		var k := 0
		var fc := f0 + 2.0
		while fc < f1 - 1.0:
			L.bx(cp, T, fc - 0.2, fc + 0.2, xc - 0.2, xc + 0.2, G.DECK, G.DECK + 4.6, L.rp(STEEL_D))
			k += 1
			fc += 8.0
		L.bx(cp, T, f0 + 1.6, f1 - 1.0, minf(xc, r0 + s * 1.2) - 0.15, maxf(xc, r0 + s * 1.2) + 0.15, G.DECK + 4.6, G.DECK + 4.9, L.rp(UD))
		M.dline(cp, T, Vector3(f0 + 2.0, r0 + s * 1.3, G.DECK + 4.59), Vector3(f1 - 1.4, r0 + s * 1.3, G.DECK + 4.59), Color8(255, 236, 190), Vector3(0, 0, -1))
		if opt.has("sign"):
			var sf := float(opt.sign)
			L.bx(cp, T, sf - 1.4, sf + 1.4, xc - 0.06, xc + 0.06, G.DECK + 3.4, G.DECK + 4.1, L.rp(DARK))
			M.dpoly(cp, T, [Vector3(sf - 1.2, xc - s * 0.07, G.DECK + 3.55), Vector3(sf + 1.2, xc - s * 0.07, G.DECK + 3.55),
				Vector3(sf + 1.2, xc - s * 0.07, G.DECK + 3.95), Vector3(sf - 1.2, xc - s * 0.07, G.DECK + 3.95)], AMBER, Vector3(0, -s, 0))


static func _screen(pt: Dictionary, T: Dictionary, f0: float, f1: float, x: float, s: float, door: bool) -> void:
	if f1 - f0 < 0.05:
		return
	L.bx(pt, T, f0, f1, x - 0.06, x + 0.06, G.DECK, G.DECK + 0.25, L.rp(STEEL_D))
	L.bx(pt, T, f0, f1, x - 0.03, x + 0.03, G.DECK + 0.25, G.DECK + 2.1, L.rp(Color8(118, 160, 172)), Vector3.ZERO, {"glass": true, "edge": false})
	M.dline(pt, T, Vector3(f0, x, G.DECK + 2.1), Vector3(f1, x, G.DECK + 2.1), STEEL, Vector3(0, -s, 0))
	M.dline(pt, T, Vector3(f0, x, G.DECK + 0.25), Vector3(f0, x, G.DECK + 2.1), STEEL, Vector3(0, -s, 0))
	if door:
		M.dline(pt, T, Vector3(f0, x, G.DECK + 2.05), Vector3(f1, x, G.DECK + 2.05), G.HAZ_Y, Vector3(0, -s, 0))


## Smooth S from 0 to 1 (the bent beam's centre line, zero slope at both ends so it lies into either track).
static func _s(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _ds(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 6.0 * t * (1.0 - t)


## Centre-line offset of the switch beam at f (0..SW_L) for a throw `bend` 0 (straight) .. 1 (into the next track).
static func sw_y(f: float, bend: float, d := TRACK) -> float:
	return d * bend * _s(f / SW_L)


static func sw_yaw(f: float, bend: float, d := TRACK) -> float:
	return atan(d * bend * _ds(f / SW_L) / SW_L)


## Bending switch from f = 0 (fixed end, trunk side) to SW_L, throwing toward +r. opt: lock 0..1 (locking pins down),
## exits (draw the two exit troughs beyond the switch to f = SW_L + exit), pit (draw the switch pit floor).
static func bending_switch(S: Array, T: Dictionary, bend: float, opt := {}) -> void:
	var d := TRACK
	var lock := float(opt.get("lock", 1.0 if bend <= 0.001 or bend >= 0.999 else 0.0))
	var pp := M.part(S, -1.5)
	if bool(opt.get("pit", true)):
		L.bx(pp, T, -0.5, SW_L + 0.5, -2.6, d + 2.6, -0.9, -0.45, L.rp(FLOOR_D))
		_haz(pp, T, Vector3(-0.5, -2.6, -0.449), Vector3(SW_L + 0.5, -2.6, -0.449), 30, Vector3(0, 0, 1))
		_haz(pp, T, Vector3(-0.5, d + 2.6, -0.449), Vector3(SW_L + 0.5, d + 2.6, -0.449), 30, Vector3(0, 0, 1))
	var span := SW_L / SW_SPANS
	for i in SW_SPANS + 1:   # supports: cross rails + piers; drives on every second support
		var f := i * span
		var y := sw_y(f, bend, d)
		var sp := M.part(S, -1.2)
		if i > 0:
			for q: float in [-0.5, 0.5]:
				L.bx(sp, T, f + q - 0.12, f + q + 0.12, -1.8, d + 1.8 if i < SW_SPANS else d + 1.8, -0.47, -0.3, L.rp(STEEL))
		L.bx(sp, T, f - 0.7, f + 0.7, y - 1.5, y + 1.5, -0.45, -0.1, L.rp(STEEL_D))   # sliding pier shoe
		if i % 2 == 0 and i > 0:
			var xd := -2.2
			L.bx(sp, T, f - 0.8, f + 0.8, xd - 0.9, xd + 0.25, -0.45, 0.6, L.rp(UD), Vector3(0.1, 0.1, 0.1))   # drive unit
			_haz(sp, T, Vector3(f - 0.8, xd - 0.91, 0.5), Vector3(f + 0.8, xd - 0.91, 0.5), 5, Vector3(0, -1, 0))
			L.rod(sp, T, Vector3(f, xd + 0.25, 0.0), Vector3(f, y - 1.5, 0.0), 0.12, L.rp(STEEL), 6)   # rack push rod
			for k in 6:
				M.dpx(sp, T, Vector3(f, lerpf(xd + 0.3, y - 1.6, k / 5.0), 0.13), DARK, Vector3(0, 0, 1))
		if i == SW_SPANS:   # locking pin housings at the free end, one per track
			for yy: float in [0.0, d]:
				L.bx(sp, T, f + 0.3, f + 1.2, yy - 0.5, yy + 0.5, -0.45, 0.05, L.rp(DARK))
				var lit: bool = absf(y - yy) < 0.05 and lock > 0.5
				L.cylz(sp, T, f + 0.75, yy, 0.05, 0.05 + (0.15 if lit else 0.55), 0.18, L.rp(G.HAZ_Y), 8)
	for i in SW_SPANS:   # the steel trough beam, one welded span at a time, posed on the curve
		var fa := i * span
		var fb := fa + span
		var fm := (fa + fb) * 0.5
		var yaw := sw_yaw(fm, bend, d)
		var Ts := M.sub(T, Vector3(fm, sw_y(fm, bend, d), 0.0), yaw)
		var hl := span * 0.5 / cos(yaw) + 0.02
		var S2: Array = []
		G.guideway(S2, Ts, -hl, hl, {"steel": true, "glow": float(opt.get("glow", 0.0))})
		M.merge(S, S2, -1.0, 0.0, 60 + i)
		var jp := M.part(S, -0.8)
		M.dline(jp, Ts, Vector3(hl, -G.TW, G.TH + 0.01), Vector3(hl, G.TW, G.TH + 0.01), DARK, Vector3(0, 0, 1))
	# signals at the trunk end: green arrow to the route that is set and locked
	var sg := M.part(S, -0.7)
	L.bx(sg, T, -1.6, -1.2, -2.7, -2.3, -0.45, 3.0, L.rp(DARK))
	var set_div := bend > 0.999 and lock > 0.5
	var set_str := bend < 0.001 and lock > 0.5
	L.bx(sg, T, -1.65, -1.15, -2.75, -2.25, 2.4, 2.75, L.rp(SIG_G if set_str else SIG_R))
	L.bx(sg, T, -1.65, -1.15, -2.75, -2.25, 1.9, 2.25, L.rp(SIG_G if set_div else SIG_R))
	var ex := float(opt.get("exits", 0.0))
	if ex > 0.0:
		var S3: Array = []
		G.guideway(S3, T, SW_L + 1.2, SW_L + 1.2 + ex, {})
		G.guideway(S3, M.sub(T, Vector3(0, d, 0)), SW_L + 1.2, SW_L + 1.2 + ex, {})
		G.guideway(S3, T, -ex, -0.6, {})
		M.merge(S, S3, -1.0)


## Transfer table: a 22 m deck carrying one car-length of trough that rolls sideways across a pit on four cross
## rails between n tracks spaced TRACK apart (track 0 at r = 0). pos = deck centre r in tracks (0 .. n-1).
## opt: car (a car id riding on the deck), lift (that car's lift), clamp 0..1 (deck lock bolts), exits (stub troughs).
static func transfer_table(S: Array, T: Dictionary, pos: float, n := 3, opt := {}) -> void:
	var hl := 11.0
	var span := (n - 1) * TRACK
	var pp := M.part(S, -1.6)
	L.bx(pp, T, -hl - 0.4, hl + 0.4, -3.0, span + 3.0, -1.4, -0.45, L.rp(FLOOR_D))   # pit
	for e: float in [-1.0, 1.0]:
		_haz(pp, T, Vector3(e * (hl + 0.4), -3.0, -0.449), Vector3(e * (hl + 0.4), span + 3.0, -0.449), 24, Vector3(0, 0, 1))
	for fr: float in [-8.0, -2.7, 2.7, 8.0]:   # cross rails
		L.bx(pp, T, fr - 0.15, fr + 0.15, -2.8, span + 2.8, -1.4, -1.2, L.rp(STEEL))
	var y := pos * TRACK
	var Td := M.sub(T, Vector3(0, y, 0))
	var dp := M.part(S, -1.2)
	L.bx(dp, Td, -hl, hl, -2.6, 2.6, -1.2, -0.45, L.rp(UD))                        # deck girder
	for fr: float in [-8.0, -2.7, 2.7, 8.0]:
		for q: float in [-1.6, 1.6]:
			L.cylr(dp, Td, fr, -1.05, q - 0.2, q + 0.2, 0.3, L.rp(DARK), 8)           # rail wheels
	L.bx(dp, Td, -3.0, 3.0, 2.0, 2.9, -1.2, 0.2, L.rp(UH), Vector3(0.1, 0.1, 0.1))    # traverse drive house
	_haz(dp, Td, Vector3(-3.0, 2.91, 0.1), Vector3(3.0, 2.91, 0.1), 8, Vector3(0, 1, 0))
	for e: float in [-1.0, 1.0]:
		_haz(dp, Td, Vector3(e * hl, -2.6, -0.44), Vector3(e * hl, 2.6, -0.44), 8, Vector3(e, 0, 0))
		var cl := clampf(float(opt.get("clamp", 1.0)), 0.0, 1.0)
		L.bx(dp, Td, e * hl - 0.3, e * hl + 0.3, -0.4, 0.4, -0.45, -0.45 + 0.5 * cl, L.rp(G.HAZ_Y))   # lock bolt
	var S2: Array = []
	var lift := float(opt.get("lift", 0.0))
	G.guideway(S2, Td, -hl + 0.1, hl - 0.1, {"steel": true, "beam": true, "glow": lift, "glow_f": [-9.0, 9.0]})
	if opt.has("car"):
		G.build(String(opt.car), S2, Td, {"lift": lift})
	M.merge(S, S2, -1.0, 0.0, 70)
	if float(opt.get("exits", 0.0)) > 0.0:
		var S3: Array = []
		for k in n:
			G.guideway(S3, M.sub(T, Vector3(0, k * TRACK, 0)), hl + 0.6, hl + 0.6 + float(opt.exits), {"beam": true})
			G.guideway(S3, M.sub(T, Vector3(0, k * TRACK, 0)), -hl - 0.6 - float(opt.exits), -hl - 0.6, {"beam": true})
		M.merge(S, S3, -1.0)


## Roll-on dock and freight lift at the end of the vehicle track: the carrier's end ramp drops onto a dock plate at
## floor height, vehicles drive onto the lift platform between four guide columns. lift_z = platform height above
## the floor (0 = at this floor, negative = coming up the shaft).
static func vehicle_dock(S: Array, T: Dictionary, f0: float, lift_z := 0.0, opt := {}) -> void:
	var pt := M.part(S, -0.5)
	var z := G.DECK
	L.bx(pt, T, f0, f0 + 5.0, -2.4, 2.4, -0.45, z, L.rp(PLAT))                    # dock plate
	_haz(pt, T, Vector3(f0, -2.3, z + 0.005), Vector3(f0, 2.3, z + 0.005), 10, Vector3(0, 0, 1))
	for k in 5:
		M.dline(pt, T, Vector3(f0 + 0.6 + k * 0.9, -2.2, z + 0.004), Vector3(f0 + 0.6 + k * 0.9, 2.2, z + 0.004), Color8(100, 102, 96), Vector3(0, 0, 1))
	var lf := f0 + 5.4
	var sp := M.part(S, -1.4)
	L.bx(sp, T, lf - 0.3, lf + 13.3, -3.6, 3.6, -3.0, -0.45, L.rp(Color8(40, 42, 40)))   # shaft
	var lp := M.part(S, -0.4)
	L.bx(lp, T, lf, lf + 13.0, -3.3, 3.3, z - 0.35 + lift_z, z + lift_z, L.rp(STEEL_D))   # lift platform 13 x 6.6 m
	for k in 6:
		M.dline(lp, T, Vector3(lf + 0.5 + k * 2.4, -3.1, z + lift_z + 0.005), Vector3(lf + 0.5 + k * 2.4, 3.1, z + lift_z + 0.005), DARK, Vector3(0, 0, 1))
	_haz(lp, T, Vector3(lf, -3.3, z + lift_z + 0.01), Vector3(lf + 13.0, -3.3, z + lift_z + 0.01), 26, Vector3(0, 0, 1))
	_haz(lp, T, Vector3(lf, 3.3, z + lift_z + 0.01), Vector3(lf + 13.0, 3.3, z + lift_z + 0.01), 26, Vector3(0, 0, 1))
	var cp := M.part(S, 0.7)
	for cf: float in [lf - 0.6, lf + 13.6]:   # guide columns and the head beam
		for cr: float in [-3.9, 3.9]:
			L.bx(cp, T, cf - 0.35, cf + 0.35, cr - 0.35, cr + 0.35, -0.45, z + 6.0, L.rp(UH))
			_haz(cp, T, Vector3(cf - 0.36, cr - 0.36, z + 0.2), Vector3(cf - 0.36, cr - 0.36, z + 1.4), 4, Vector3(-1, 0, 0))
	for cr: float in [-3.9, 3.9]:
		L.bx(cp, T, lf - 0.95, lf + 13.95, cr - 0.4, cr + 0.4, z + 6.0, z + 6.6, L.rp(UD))
	L.bx(cp, T, lf + 5.5, lf + 7.5, -3.9, 3.9, z + 6.0, z + 6.7, L.rp(UD))
	L.cylz(cp, T, lf + 6.5, -2.0, z + 5.0, z + 6.0, 0.5, L.rp(DARK), 10)   # hoist drum housing
	if bool(opt.get("label_lamp", true)):
		L.cylz(cp, T, lf - 0.6, -3.9, z + 6.0, z + 6.3, 0.2, L.rp(AMBER), 8)


## Troop and evacuation concourse at floor height: ticket-less gates (a row of barrier posts), a muster area with
## painted bays, benches and a departures board.
static func concourse(S: Array, T: Dictionary, f0: float, f1: float, r0: float, r1: float) -> void:
	var pt := M.part(S, -0.6)
	var z := G.DECK
	L.bx(pt, T, f0, f1, r0, r1, -0.45, z, L.rp(FLOOR))
	var gp := M.part(S, 0.5)
	var gr := r0 + 1.2
	var f := f0 + 3.0
	while f < f1 - 3.0:   # gate line
		L.bx(gp, T, f - 0.15, f + 0.15, gr - 0.6, gr + 0.6, z, z + 1.05, L.rp(UD))
		M.dline(gp, T, Vector3(f + 0.16, gr - 0.5, z + 0.9), Vector3(f + 0.16, gr + 0.5, z + 0.9), SIG_G, Vector3(1, 0, 0))
		f += 1.6
	for i in 3:   # muster bays painted on the floor
		var fa := f0 + 4.0 + i * ((f1 - f0 - 8.0) / 3.0)
		var fb := fa + (f1 - f0 - 8.0) / 3.0 - 1.0
		var ra := r0 + 3.0
		var rb := r1 - 1.0
		for q in [[Vector3(fa, ra, z + 0.005), Vector3(fb, ra, z + 0.005)], [Vector3(fb, ra, z + 0.005), Vector3(fb, rb, z + 0.005)],
				[Vector3(fb, rb, z + 0.005), Vector3(fa, rb, z + 0.005)], [Vector3(fa, rb, z + 0.005), Vector3(fa, ra, z + 0.005)]]:
			M.dline(pt, T, q[0], q[1], G.HAZ_Y, Vector3(0, 0, 1))
		M.dpoly(pt, T, [Vector3(fa + 0.8, ra + 0.8, z + 0.006), Vector3(fa + 2.4, ra + 0.8, z + 0.006),
			Vector3(fa + 2.4, ra + 1.6, z + 0.006), Vector3(fa + 0.8, ra + 1.6, z + 0.006)], G.HAZ_Y, Vector3(0, 0, 1))
	var bp := M.part(S, 0.5)
	var fm := (f0 + f1) * 0.5
	L.bx(bp, T, fm - 2.5, fm + 2.5, r0 + 0.2, r0 + 0.4, z + 1.4, z + 3.4, L.rp(DARK))   # departures board on the back wall
	M.dpoly(bp, T, [Vector3(fm - 2.3, r0 + 0.41, z + 2.2), Vector3(fm + 2.3, r0 + 0.41, z + 2.2),
		Vector3(fm + 2.3, r0 + 0.41, z + 3.2), Vector3(fm - 2.3, r0 + 0.41, z + 3.2)], AMBER, Vector3(0, 1, 0))
	for k in 4:
		M.dline(bp, T, Vector3(fm - 2.1, r0 + 0.42, z + 2.35 + k * 0.2), Vector3(fm + 1.4 - k * 0.3, r0 + 0.42, z + 2.35 + k * 0.2),
			DARK, Vector3(0, 1, 0))


## Traction substation and cryogenic plant: feeds the guideway coils from the superconducting inter-bunker line
## (owner decision 8) and keeps the cars' magnets cold. The raid target that stops trains and power sharing together.
static func substation(S: Array, T: Dictionary, f0: float, r0: float) -> void:
	var pt := M.part(S, -0.4)
	var z := G.DECK
	L.bx(pt, T, f0, f0 + 16.0, r0, r0 + 12.0, -0.45, z, L.rp(FLOOR))
	for i in 3:   # transformer / converter cabinets
		var f := f0 + 1.0 + i * 5.0
		L.bx(pt, T, f, f + 3.6, r0 + 1.0, r0 + 4.6, z, z + 3.0, L.rp(UH), Vector3(0.1, 0.1, 0.1))
		for k in 5:
			M.dline(pt, T, Vector3(f + 0.4 + k * 0.6, r0 + 4.61, z + 0.4), Vector3(f + 0.4 + k * 0.6, r0 + 4.61, z + 2.6), DARK, Vector3(0, 1, 0))
		G._haz(pt, T, Vector3(f, r0 + 4.62, z + 0.15), Vector3(f + 3.6, r0 + 4.62, z + 0.15), 8, Vector3(0, 1, 0))
		L.cylz(pt, T, f + 1.8, r0 + 2.8, z + 3.0, z + 3.6, 0.35, L.rp(Color8(170, 160, 140)), 8)   # bushing
	for i in 2:   # helium cold boxes
		var f := f0 + 3.0 + i * 6.0
		L.cylz(pt, T, f, r0 + 8.5, z, z + 4.2, 1.2, L.rp(Color8(190, 194, 188)), 12)
		L.cylz(pt, T, f, r0 + 8.5, z + 4.2, z + 4.6, 0.9, L.rp(STEEL), 12)

	L.bx(pt, T, f0 + 0.5, f0 + 15.5, r0 + 5.6, r0 + 6.2, z + 2.6, z + 2.9, L.rp(STEEL_D))   # cable tray
	for k in 3:
		M.dline(pt, T, Vector3(f0 + 0.5, r0 + 5.7 + k * 0.2, z + 2.91), Vector3(f0 + 15.5, r0 + 5.7 + k * 0.2, z + 2.91), G.COIL_ON, Vector3(0, 0, 1))


## The switch chamber in the link just outside the terminal's portal (owner 2026-12-10: the switch moves off the
## floor so the platform runs the full 80 m). A widened, lined cavern: flat floor, far wall with lining ribs and the
## superconducting power line, the bending switch throwing the trunk into track A or B, and the portal frames of the
## two terminal tracks at the far end. The near wall and the roof are cut away.
static func switch_chamber(S: Array, T: Dictionary, bend: float, opt := {}) -> void:
	var d := TRACK
	var pt := M.part(S, -2.2)
	var f0 := -16.0
	var f1 := SW_L + 14.0
	var wy := -4.6
	L.bx(pt, T, f0, f1, wy, d + 4.6, -1.0, -0.9, L.rp(Color8(84, 86, 80)))       # chamber floor
	var wp := M.part(S, -2.1)
	L.bx(wp, T, f0, f1, wy - 0.6, wy, -1.0, 8.5, L.rp(Color8(118, 116, 106)))       # far wall (lined)
	var k := 0
	var f := f0 + 1.5
	while f < f1:
		L.bx(wp, T, f - 0.25, f + 0.25, wy, wy + 0.25, -0.9, 8.5, L.rp(Color8(104, 102, 94)))   # lining rib
		f += 3.0
		k += 1
	L.bx(wp, T, f0, f1, wy, wy + 0.5, 5.2, 5.5, L.rp(STEEL_D))                       # power-line tray
	for q in 3:
		M.dline(wp, T, Vector3(f0, wy + 0.12 + q * 0.12, 5.51), Vector3(f1, wy + 0.12 + q * 0.12, 5.51), G.COIL_ON, Vector3(0, 0, 1))
	for kk in int((f1 - f0) / 6.0):
		M.dline(wp, T, Vector3(f0 + 2.0 + kk * 6.0, wy + 0.01, 7.6), Vector3(f0 + 3.6 + kk * 6.0, wy + 0.01, 7.6), Color8(255, 236, 190), Vector3(0, 1, 0))
	var S2: Array = []
	bending_switch(S2, T, bend, {"exits": 12.0, "lock": float(opt.get("lock", 1.0)), "pit": true})
	M.merge(S, S2, 0.0)
	# the terminal's portal frames at the end of the chamber, one per track
	var pp := M.part(S, -0.3)
	var pf := SW_L + 13.2
	for yy: float in [0.0, d]:
		for s: float in [-1.0, 1.0]:
			L.bx(pp, T, pf, pf + 0.8, yy + s * 2.5 - 0.35, yy + s * 2.5 + 0.35, -0.9, 6.0, L.rp(UD))
			G._haz(pp, T, Vector3(pf - 0.01, yy + s * 2.5 + 0.36, 0.0), Vector3(pf - 0.01, yy + s * 2.5 + 0.36, 5.4), 9, Vector3(0, 1, 0))
		L.bx(pp, T, pf, pf + 0.8, yy - 2.85, yy + 2.85, 6.0, 6.8, L.rp(UD))
		M.dpoly(pp, T, [Vector3(pf - 0.01, yy - 1.0, 6.15), Vector3(pf - 0.01, yy + 1.0, 6.15), Vector3(pf - 0.01, yy + 1.0, 6.6),
			Vector3(pf - 0.01, yy - 1.0, 6.6)], AMBER, Vector3(-1, 0, 0))



## A closed tunnel shell (a stub of lined bore) whose mouth is at f = fm on the track centred at r, running away
## from the floor in direction dirn (+1 toward +f, -1 toward -f) for `length` metres. Roof, both walls and the far end
## are solid, so a car inside it is hidden by geometry (no popping); a portal frame dresses the mouth. Cars must be
## at most `length` long to vanish whole: the trains' longest car is the 20 m nose.
## cut = laid open (AIR_WING_DESIGNS: rooms and shafts behind a door are drawn laid open): no roof, both walls cut down to
## a 1.2 m parapet, so whatever stands behind the tunnel (the weapons lift room) stays in view.
static func tunnel_shell(S: Array, T: Dictionary, fm: float, dirn: float, r: float, length := 22.0, half := 3.4, h := 7.4, cut := false) -> void:
	var f0 := minf(fm, fm + dirn * length)
	var f1 := maxf(fm, fm + dirn * length)
	var pt := M.part(S, 2.5)
	var dark: Array = L.rp(Color8(38, 40, 38))
	var lined: Array = L.rp(Color8(104, 104, 96))
	var hw := 1.2 if cut else h
	if not cut:
		L.bx(pt, T, f0, f1, r - half, r + half, h, h + 0.9, lined)                # roof
	L.bx(pt, T, f0, f1, r + half - 0.6, r + half, -0.9, hw, lined)                # near wall
	L.bx(pt, T, f0, f1, r - half, r - half + 0.6, -0.9, hw, dark if not cut else lined)   # far wall
	if cut:
		for q: float in [-1.0, 1.0]:
			G._haz(pt, T, Vector3(f0, r + q * (half - 0.3), hw + 0.01), Vector3(f1, r + q * (half - 0.3), hw + 0.01), int(length), Vector3(0, 0, 1))
	var fe := f1 if dirn > 0.0 else f0
	L.bx(pt, T, fe - 0.6, fe + 0.6, r - half, r + half, -0.9, hw, dark)           # closed far end
	L.bx(pt, T, f0, f1, r - half, r + half, -0.95, -0.9, dark)                    # floor
	for k in (0 if cut else int(length / 3.0)):   # lining ring joints on the roof
		var f := f0 + 1.5 + k * 3.0
		M.dline(pt, T, Vector3(f, r - half, h + 0.91), Vector3(f, r + half, h + 0.91), Color8(88, 88, 82), Vector3(0, 0, 1))
	var fp := M.part(S, 2.6)   # portal frame at the mouth
	for q: float in [-1.0, 1.0]:
		L.bx(fp, T, fm - 0.6, fm + 0.6, r + q * half - 0.5, r + q * half + 0.5, -0.45, h + 0.9, L.rp(G.UD))
		G._haz(fp, T, Vector3(fm - dirn * 0.61, r + q * half - 0.5, 0.3), Vector3(fm - dirn * 0.61, r + q * half - 0.5, h - 0.5), 10, Vector3(-dirn, 0, 0))
	L.bx(fp, T, fm - 0.6, fm + 0.6, r - half - 0.5, r + half + 0.5, h + 0.2, h + 1.2, L.rp(G.UD))
	M.dpoly(fp, T, [Vector3(fm - dirn * 0.61, r - 1.0, h + 0.4), Vector3(fm - dirn * 0.61, r + 1.0, h + 0.4), Vector3(fm - dirn * 0.61, r + 1.0, h + 1.0),
		Vector3(fm - dirn * 0.61, r - 1.0, h + 1.0)], G.AMBER, Vector3(-dirn, 0, 0))


## Cars of a train whose nose tip is at head: [[id, centre_f, half_length], ...] (nose first).
static func cars_at(cars: Array, head: float) -> Array:
	var out: Array = [["nose", head - G.NOSE_L * 0.5, G.NOSE_L * 0.5]]
	var f := head - G.NOSE_L - 0.32 - 9.0
	for c in cars:
		out.append([c, f, 9.0])
		f -= G.PITCH
	return out


## Draw a train car by car, skipping each car that lies wholly beyond the entry mouth (f <= f_in) or wholly past
## the exit mouth (f >= f_out): those are inside tunnel shells. per = pose overrides by car id.
static func train_between(S: Array, T: Dictionary, cars: Array, head: float, a: Dictionary, f_in: float, f_out: float, per := {}) -> void:
	var k := 0
	for p in cars_at(cars, head):
		var c := float(p[1])
		var h := float(p[2])
		if c + h <= f_in or c - h >= f_out:
			continue
		var pa: Dictionary = a.duplicate()
		if per.has(String(p[0])):
			pa.merge(per[String(p[0])], true)
		var S2: Array = []
		G.build(String(p[0]), S2, M.sub(T, Vector3(c, 0, 0)), pa)
		M.merge(S, S2, 1.0 + k * 0.001, 0.0, 20 + k)
		k += 1
