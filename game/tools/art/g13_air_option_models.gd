extends RefCounted
## G13 slice 5, design round 2 (owner 2026-12-08): "gryphon needs new wing design and foldout function + new nose shape
## and cockpit shape /// seraph heavy medevac needs complete redesign ... /// furies/drone swarm(s) - these drones need
## complete redesign ... and need better functionality //////// the other two are PERFECT".
## Three options each for UA-02 Gryphon, UA-04 Seraph and UA-05 Furies, for the owner to pick from. Same kit and
## conventions as tools/art/g13_air_models.gd (f = forward, r = right, z = up, metres; fly = wings out and lift on,
## else stowed). Wyvern and Basilisk are approved and are not touched here. Proposals only.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const A = preload("res://tools/art/g13_air_models.gd")

const UH := A.UH
const UD := A.UD
const UP := A.UP
const DARK := A.DARK
const STEEL := A.STEEL
const STEEL_D := A.STEEL_D
const GLASS := A.GLASS
const RED := A.RED
const WHITE := A.WHITE
const AMBER := A.AMBER
const LENS := A.LENS
const OLIVE := A.OLIVE
const HAZ_Y := A.HAZ_Y
const HAZ_K := A.HAZ_K
const CONC := Color8(150, 146, 134)
const ALT := 3.4
## Owner 2026-12-08: the Gryphon and Seraph body, wings and tail are the same dark gunmetal (UD) as their engines.
const MAG := Color8(150, 10, 18)         # maglev coil lines: deep red (owner 2026-12-08)
const MAG_D := Color8(92, 8, 12)

## Downwash on/off switch for render_air()'s two passes.
static var air := true


## L.render for the air sheets. The sprite outline pass (C.selout) treats any pixel with alpha >= 0.6 as solid, and the
## see-through downwash laid over the 0.4-alpha ground shadow crosses that line, so it came out edged in black specks.
## Here the craft is rendered and outlined with the air switched off, then the air is laid on top afterwards: every
## pixel the air changes takes its colour from a second pass with the air on (blended half-way where the outline had
## already marked the pixel). Same arguments and result as L.render.
static func render_air(build: Callable, yaw := 0.0, w := 380, h := 280, piv := Vector2(180, 190), seed := 1) -> Dictionary:
	var passes: Array = []
	for on: bool in [false, true]:
		air = on
		var cv = L.P.Canvas.new(w, h)
		var S: Array = []
		build.call(S, M.pose(piv, yaw))
		M.shadow(cv, S, piv)
		M.render_z(cv, S, piv, seed)
		passes.append(cv)
	air = true
	var cv0 = passes[0]
	var raw0: Image = (cv0.img as Image).duplicate()
	L.C.selout(cv0)
	var out: Image = cv0.img
	var raw1: Image = passes[1].img
	for y in h:
		for x in w:
			var c1 := raw1.get_pixel(x, y)
			var c0 := raw0.get_pixel(x, y)
			if c1.is_equal_approx(c0):
				continue
			var cs := out.get_pixel(x, y)
			out.set_pixel(x, y, c1 if cs.is_equal_approx(c0) else cs.lerp(c1, 0.5))
	return {"img": L.H.tint(out, cv0.mask, L.TEAM), "raw": out, "mask": cv0.mask, "pivot": piv}

## [id, option letter, name, flying line, stowed line]
const GRYPHON := [
	["gry_a", "A", "STO-WING GULL WING + TANDEM ARMOURED COCKPITS", "PILOT LOW IN FRONT - COMMANDER HIGH BEHIND",
		"WINGS TWIST + SWING BACK ON THE SIDES - 8.8 M"],
	["gry_b", "B", "JOINED BOX WING + GREENHOUSE NOSE", "FRONT + REAR WINGS MEET AT THE TIPS - GLASS NOSE",
		"OUTER FRAME FOLDS UP ON A SLANTED HINGE - 8.8 M"],
	["gry_c", "C", "FORWARD-SWEPT WING + CANARDS + SHARK NOSE", "CHINED NOSE - FLAT-PANE WRAPAROUND SCREEN",
		"WINGS FOLD DOWN LIKE BEETLE WING CASES - 8.8 M"]]
const SERAPH := [
	["ser_a", "A", "MANTA - BLENDED BODY + 3 LIFT FANS", "BUTTERFLY DOORS OPEN ON TOP - WARD 8 M ACROSS",
		"OUTER WINGS FOLD UP - 8 M WIDE"],
	["ser_b", "B", "SKYCRANE + DROP-OFF FIELD HOSPITAL POD", "4 TILTING DUCTED FANS - POD LOWERED ON CABLES",
		"FANS TILTED TO CRUISE - OUTER WINGS UP - 8.8 M"],
	["ser_c", "C", "ARK - DOUBLE DECK + SPONSON FANS + HOISTS", "6 SPONSON LIFT FANS - LITTER COMING UP ON HOIST",
		"GULL WINGS FOLD UP OVER THE ROOF - 8 M WIDE"]]
const FURIES := [
	["fur_a", "A", "STRIX - LOITERING MUNITION + SWAP NOSES", "KAMIKAZE DIVE / BOMBLETS / JAMMER NOSE",
		"WINGS FLAT IN THE TUBE - 3 NOSES ON THE RACK"],
	["fur_b", "B", "HARPY - HOVER ATTACK SWARM (NO PERCHING)", "GRENADE DROP / KAMIKAZE DIVE / JAMMER",
		"ARMS FOLDED INTO A DART - BESIDE ITS TUBE"],
	["fur_c", "C", "HALO - RING WING DRONE HUNTER", "TWO FLAT OUT + ONE TAIL-SITTER HOVERING",
		"NO FOLDING - 6 LOADED IN THE REVOLVER DRUM"]]

## Round 3 (owner 2026-12-08: "option a cockpick but NEEDS new wing design and folding mechanism"): six wings, each on the
## Gryphon A body and nose. The fold picked here is reused, made more efficient, on the Seraph redesign.
const WINGS := [
	["gry_w1", "W1", "SWING WING (F-14 / TU-160)", "WINGS STRAIGHT OUT FOR LIFT - 16.4 M SPAN",
		"WINGS SWEEP BACK OVER THE ROOF - 7.9 M"],
	["gry_w2", "W2", "3-STAGE TELESCOPING WING (MAK-10)", "2 NESTED PANELS SLIDE OUT ON RAILS - 16.4 M",
		"PANELS SLIDE BACK INSIDE THE ROOT WING - 8.8 M"],
	["gry_w3", "W3", "Z-FOLD WING (FAIREY GANNET)", "3-PIECE WING FLAT OUT - 16.4 M SPAN",
		"MIDDLE PANEL UP + TIP DOWN BESIDE IT - 8.8 M"],
	["gry_w4", "W4", "TURNTABLE WING (V-22 STOW)", "ONE-PIECE WING ON A ROOF RING - V-TAIL",
		"WING TURNS 90 DEG + LIES ALONG THE ROOF - 7.9 M"],
	["gry_w5", "W5", "RING WING - NO FOLD", "CLOSED RING ROUND THE CABIN - STIFF + SHORT",
		"NOTHING FOLDS - 9.2 M ALWAYS"],
	["gry_w6", "W6", "TANDEM STUB WINGS - PODS ON THE TIPS", "4 PODS DO THE LIFTING - STUBS CARRY THEM",
		"NOTHING FOLDS - 7.9 M ALWAYS"]]

## Gryphon under-wing options (owner 2026-12-08: "the gryphon needs either compact dual engines under each wing (matching
## the main 4 body engines) AND/OR drop down dual missle tubes/defensive chaffe measures"). [kit, letter, name]
const UNDERWING := [
	[1, "U1", "DUAL COMPACT MAGLEV ENGINES UNDER EACH WING - FACING BACK"],
	[2, "U2", "DROP-DOWN TWIN MISSILE TUBES + CHAFF / FLARE POD"],
	[3, "U3", "BOTH: DUAL REAR-FACING ENGINES + MISSILES + CHAFF"]]

## Round 4 (owner 2026-12-08: "6th option would look great on the medevac"): three Seraphs on the W6 layout, tandem stub
## wings with the lift units on their tips and nothing folding. Fly line, then the landed line (doors open).
const SERAPH_W6 := [
	["ser_s1", "S1", "LIFELINE - 4 BIG JET PODS + GLASS BUBBLE NOSE", "STUB WINGS FORE + AFT - HOIST OVER THE SIDE DOOR",
		"SIDE DOOR SPLITS: TOP SWINGS UP + BOTTOM IS A RAMP"],
	["ser_s2", "S2", "SANCTUARY - 6 JET PODS + 2 DECKS", "LOSES ANY ONE POD AND STILL LANDS - 16 LITTERS",
		"SIDE DOOR + REAR RAMP OPEN - BOTH DECKS LOADING"],
	["ser_s3", "S3", "MERCY - 4 COLD-AIR DUCTED FANS", "NO HOT JET BLAST - MEDICS WORK UNDER IT",
		"FANS IDLE - SIDE RAMP + REAR RAMP DOWN"]]


static func build(id: String, S: Array, T: Dictionary, fly: bool) -> void:
	var Ta := M.sub(T, Vector3(0, 0, ALT)) if fly else T
	match id:
		"gry_a": gry_a(S, Ta, fly)
		"gry_b": gry_b(S, Ta, fly)
		"gry_c": gry_c(S, Ta, fly)
		"ser_a": ser_a(S, Ta, fly)
		"ser_b": ser_b(S, Ta, fly)
		"ser_c": ser_c(S, Ta, fly)
		"fur_a": fur_a(S, T, fly)
		"fur_b": fur_b(S, T, fly)
		"fur_c": fur_c(S, T, fly)
		"gry_w1": gry_w1(S, Ta, fly)
		"gry_w2": gry_w2(S, Ta, fly)
		"gry_w3": gry_w3(S, Ta, fly)
		"gry_w4": gry_w4(S, Ta, fly)
		"gry_w5": gry_w5(S, Ta, fly)
		"gry_w6": gry_w6(S, Ta, fly)
		"ser_s1": ser_w6(S, Ta, fly, 1)
		"ser_s2": ser_w6(S, Ta, fly, 2)
		"ser_s3": ser_w6(S, Ta, fly, 3)


# ------------------------------------------------------------------ helpers
## Section with a chine: flat narrow top, sharp chine at mid height, flat belly. 8 points in _oct order, so it lofts
## smoothly from a cabin _oct section.
static func _chine8(rw: float, zc: float, rh: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(rw * 0.45, zc + rh), Vector2(rw * 0.9, zc + rh * 0.35), Vector2(rw, zc - rh * 0.05),
		Vector2(rw * 0.7, zc - rh), Vector2(-rw * 0.7, zc - rh), Vector2(-rw, zc - rh * 0.05), Vector2(-rw * 0.9, zc + rh * 0.35),
		Vector2(-rw * 0.45, zc + rh)])


## Wide flat lifting-body section (Manta), 8 points in _oct order.
static func _flat8(w: float, zc: float, t: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(w * 0.5, zc + t * 0.5), Vector2(w * 0.95, zc + t * 0.12), Vector2(w * 0.95, zc - t * 0.1),
		Vector2(w * 0.55, zc - t * 0.5), Vector2(-w * 0.55, zc - t * 0.5), Vector2(-w * 0.95, zc - t * 0.1), Vector2(-w * 0.95, zc + t * 0.12),
		Vector2(-w * 0.5, zc + t * 0.5)])


## Glass on chosen loft faces: {"i,j": ramp} for section pair i and face j.
static func _mats(pairs: Array, rp: Array) -> Dictionary:
	var d := {}
	for q: Array in pairs:
		for j: int in q[1]:
			d["%d,%d" % [int(q[0]), j]] = rp
	return d


## Rotates points about the axis a -> b by ang (radians).
static func _rot_pts(pts: Array, a: Vector3, b: Vector3, ang: float) -> Array:
	var B := Basis((b - a).normalized(), ang)
	var o: Array = []
	for p in pts:
		o.append(B * ((p as Vector3) - a) + a)
	return o


## Plate / prism whose points and thickness are first turned about the hinge axis a -> b.
static func _prism_rot(pt: Dictionary, T: Dictionary, pts: Array, down: Vector3, rp: Array, a: Vector3, b: Vector3, ang: float) -> void:
	var B := Basis((b - a).normalized(), ang)
	M.prism(pt, T, _rot_pts(pts, a, b, ang), B * down, rp)


## Ducted (ring) fan: open duct with its inside shown, dark fan disc, hub and four stator vanes. up = axis vertical
## (lift), else axis along f (cruise). Cold plume down when up and flying.
static func _ringfan(pt: Dictionary, T: Dictionary, c: Vector3, R: float, d: float, up: bool, fly: bool, ramp: Array = []) -> void:
	var Tf := A._pv(T, c, Vector3.ZERO, 0.0, PI * 0.5 if up else 0.0)
	var rp: Array = ramp if not ramp.is_empty() else L.rp(UD)
	L.cylf(pt, Tf, c.x - d * 0.5, c.x + d * 0.5, R, c.z, rp, 18, {"caps": false}, -1.0, c.y)
	L.cylf(pt, Tf, c.x - d * 0.5, c.x + d * 0.5, R * 0.94, c.z, L.rp(Color8(50, 54, 54)), 18, {"caps": false, "flip": true}, -1.0, c.y)
	A._disc(pt, Tf, Vector3(c.x, c.y, c.z), Vector3(1, 0, 0), R * 0.9, Color8(30, 32, 34), 16)
	for k in 4:
		var t := TAU * (k + 0.5) / 4.0
		M.dline(pt, Tf, Vector3(c.x + 0.02, c.y, c.z), Vector3(c.x + 0.02, c.y + cos(t) * R * 0.9, c.z + sin(t) * R * 0.9), STEEL_D, Vector3(1, 0, 0))
	A._disc(pt, Tf, Vector3(c.x + 0.03, c.y, c.z), Vector3(1, 0, 0), R * 0.22, STEEL, 8)
	L.ring(pt, Tf, c.x + d * 0.5 - 0.02, c.z, R, HAZ_Y, 16, c.y)
	if up and fly:
		_downwash(pt, Tf, Vector3(c.x - d * 0.5, c.y, c.z), Vector3(-1, 0, 0), R * 0.8, 2.6)


## Cold air pushed out of a lift fan or maglev pod (owner 2026-12-08: "fix how the air being pushed underneath each
## looks"). Replaces the old solid two-triangle spike. Real rotor downwash is a column that leaves the duct about as
## wide as the fan, contracts slightly, then spreads and slows as it falls, turning as it goes (swirl from the blades).
## Drawn as: a bright see-through core at the exit, stacked rings that widen and fade with distance (broken, because the
## air is turbulent), a faint body fill, and four swirl streaks that twist down the column. Nothing is opaque, so the
## ground and units below still show through. render_air() keeps the outline pass from edging
## the air in black. m = exit centre, dir = the way the air goes, r = exit radius, ln = length. ph (0..1) animates it:
## the rings drift down one spacing and the swirl turns a quarter, so ph 1 matches ph 0 and a loop is seamless.
static func _downwash(pt: Dictionary, T: Dictionary, m: Vector3, dir: Vector3, r: float, ln: float, rings := 4, ph := 0.0) -> void:
	if not air:
		return
	var d := dir.normalized()
	var u := d.cross(Vector3(0, 0, 1))
	if u.length() < 0.1:
		u = d.cross(Vector3(1, 0, 0))
	u = u.normalized()
	var v := d.cross(u).normalized()
	var n := 18
	var core: Array = []
	for j in n:
		var q := TAU * j / n
		core.append(m + d * 0.02 + (u * cos(q) + v * sin(q)) * r * 0.8)
	M.dpoly(pt, T, core, Color(0.9, 0.94, 0.97, 0.2))
	for i in rings:
		var t := 0.3 + 0.7 * (fposmod(float(i + 1) / rings + ph / rings - 0.001, 1.0) + 0.001)   # ph 0..1: rings drift down one spacing per loop
		var c := m + d * ln * t
		var rr := r * (0.9 + 0.75 * t * t)
		var ring: Array = []
		for j in n:
			var q := TAU * j / n + t * 0.9
			ring.append(c + (u * cos(q) + v * sin(q)) * rr)
		M.dpoly(pt, T, ring, Color(0.86, 0.9, 0.93, 0.06 * (1.0 - t * 0.6)))
		for j in n:
			if (j + i) % 4 == 3:
				continue
			M.dline(pt, T, ring[j], ring[(j + 1) % n], Color(0.92, 0.95, 0.98, lerpf(0.42, 0.12, t)))
	for j in 4:
		var q0 := TAU * j / 4.0 + 0.3 + ph * TAU / 4.0   # the swirl turns a quarter per loop (4 streaks: seamless)
		var prev: Vector3 = m + d * ln * 0.15 + (u * cos(q0) + v * sin(q0)) * r * 0.85
		for s in range(1, 5):
			var t := 0.15 + 0.85 * s / 4.0
			var q := q0 + 0.9 * t
			var p := m + d * ln * t + (u * cos(q) + v * sin(q)) * r * (0.85 + 0.75 * t * t)
			M.dline(pt, T, prev, p, Color(0.92, 0.95, 0.98, 0.26 * (1.0 - t * 0.7)))
			prev = p


## Red cross on a white square on a face with normal nl: centre c, axes u, v (half sizes included).
static func _cross(pt: Dictionary, T: Dictionary, c: Vector3, u: Vector3, v: Vector3, nl: Vector3) -> void:
	M.dpoly(pt, T, [c - u - v, c + u - v, c + u + v, c - u + v], WHITE, nl)
	M.dpoly(pt, T, [c - u * 0.22 - v * 0.8, c + u * 0.22 - v * 0.8, c + u * 0.22 + v * 0.8, c - u * 0.22 + v * 0.8], RED, nl)
	M.dpoly(pt, T, [c - u * 0.8 - v * 0.22, c + u * 0.8 - v * 0.22, c + u * 0.8 + v * 0.22, c - u * 0.8 + v * 0.22], RED, nl)


# ------------------------------------------------------------------ UA-02 Gryphon: the parts all three options keep
## Cabin and tail, the four armoured corner pods on their spindles, gear sponsons, door gunners, the two pop-out 4-tube
## launchers, flare / chaff dispensers, the two laser-jammer turrets, the rear ramp and the T-tail fin (stab = with the
## horizontal tail). The nose and the wing are each option's own.
static func gry_common(S: Array, pt: Dictionary, T: Dictionary, fly: bool, gun: Vector3, stab := true, fin := true, pod_z := 2.0,
		spindles := true, fire := false) -> void:
	var h: Array = L.rp(UD)
	var hd: Array = L.rp(UD)
	M.loft(pt, T, [[-10.0, A._oct(0.45, 3.8, 0.4)], [-7.5, A._oct(1.55, 3.1, 1.25)], [-4.5, A._oct(2.0, 2.5, 1.85)],
		[7.2, A._oct(1.95, 2.45, 1.75)]], h, {"cap1": false})
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(4.6, s * 2.01, 1.1), Vector3(5.9, s * 2.0, 1.1), Vector3(5.9, s * 2.0, 3.0), Vector3(4.6, s * 2.01, 3.0)], DARK, Vector3(0, s, 0))
		L.rod(pt, T, Vector3(5.25, s * 1.9, 2.15), Vector3(6.2, s * 2.7, 2.05), 0.05, L.rp(DARK), 4)
		A._bxs(pt, T, -2.6, 2.6, s * 1.85, s * 2.4, 0.6, 1.5, hd, Vector3(0.4, 0.4, 0.0))
		for i in 5:
			M.dpx(pt, T, Vector3(-5.2 - i * 0.28, s * 1.98, 1.4), HAZ_K, Vector3(0, s, 0))
			M.dpx(pt, T, Vector3(-5.2 - i * 0.28, s * 1.98, 1.62), HAZ_K, Vector3(0, s, 0))
		var bay := [Vector3(-1.5, s * 2.01, 1.85), Vector3(0.5, s * 2.01, 1.85), Vector3(0.5, s * 2.01, 2.65), Vector3(-1.5, s * 2.01, 2.65)]
		if fly:
			M.dpoly(pt, T, bay, DARK, Vector3(0, s, 0))
			# round 4 (owner): the launcher slides out, then tilts up 34 deg and 10 deg outward on a hinge at its rear
			# foot, so its missiles pass well over the front pods and ahead of the swing wing.
			var Tl := M.part(S, 1)
			var Tlp := A._pv(T, Vector3(-1.4, s * 2.75, 1.9), Vector3.ZERO, s * 0.17, 0.6)
			L.rod(Tl, T, Vector3(-1.2, s * 1.9, 2.0), Vector3(-1.2, s * 2.6, 2.0), 0.07, L.rp(STEEL), 4)          # slide rail
			L.rod(Tl, T, Vector3(0.1, s * 1.95, 1.95), Vector3(-0.26, s * 2.94, 2.69), 0.08, L.rp(STEEL), 4)     # lift ram
			A._bxs(Tl, Tlp, -1.4, 0.45, s * 2.4, s * 3.1, 1.9, 2.6, hd)
			A._haz(Tl, Tlp, Vector3(-1.4, s * 3.11, 2.6), Vector3(0.45, s * 3.11, 2.6), 6, Vector3(0, s, 0))
			for k in 4:
				var tc := Vector3(0.46, s * (2.6 + (k % 2) * 0.32), 2.08 + floori(k / 2.0) * 0.33)
				A._disc(Tl, Tlp, tc, Vector3(1, 0, 0), 0.12, DARK, 8)
				M.dpx(Tl, Tlp, tc + Vector3(0.01, 0, 0), WHITE, Vector3(1, 0, 0))
				if fire and k < 2:   # two missiles away along the launcher axis
					var d := 2.2 + k * 4.6
					L.cylf(Tl, Tlp, tc.x + d, tc.x + d + 1.3, 0.09, tc.z, L.rp(WHITE), 8, {}, 0.02, tc.y)
					A._plume(Tl, Tlp, Vector3(tc.x + d, tc.y, tc.z), Vector3(-1, 0, 0), 0.1, 1.6 + k * 0.8)
		else:
			for i in 4:
				M.dline(pt, T, bay[i], bay[(i + 1) % 4], DARK, Vector3(0, s, 0))
		for f: float in [6.0, -4.5]:
			if spindles:
				A._bxs(pt, T, f - 0.45, f + 0.45, s * 1.8, s * 3.0, pod_z - 0.15, pod_z + 0.15, hd)
			_magpod(pt, T, Vector3(f, s * 3.32, pod_z), 0.6, 1.5, fly)   # owner 2026-12-08: the Seraph's maglev engines
		M.dline(pt, T, Vector3(-7.4, s * 1.5, 1.95), Vector3(-9.9, s * 0.45, 3.45), DARK, Vector3(0, s, -0.3))
	if fin:   # round 3 (owner): tail cut to real proportions, fin 2.2 m above the roof, tailplane 5.6 m (34% of the span)
		M.prism(pt, T, [Vector3(-7.7, -0.11, 4.15), Vector3(-10.1, -0.11, 4.05), Vector3(-10.75, -0.11, 6.3), Vector3(-9.55, -0.11, 6.3)], Vector3(0, 0.22, 0), h)
		M.dpx(pt, T, Vector3(-10.1, 0.0, 6.45), RED, Vector3(0, 0, 1))
	if stab and fin:
		A._plate(pt, T, [Vector3(-9.35, 0.0, 6.42), Vector3(-10.15, 2.8, 6.42), Vector3(-10.75, 2.8, 6.42), Vector3(-10.9, 0.0, 6.42),
			Vector3(-10.75, -2.8, 6.42), Vector3(-10.15, -2.8, 6.42)], 0.14, h)
	L.cylz(pt, T, -6.2, 0.0, 4.2, 4.55, 0.36, L.rp(STEEL_D), 10, {}, 0.24)
	M.dpx(pt, T, Vector3(-6.0, 0.18, 4.5), LENS, Vector3(1, 1, 0.5))
	L.cylz(pt, T, -5.4, 0.0, 0.42, 0.68, 0.32, L.rp(STEEL_D), 10, {}, 0.36)
	L.cylz(pt, T, gun.x, 0.0, gun.z - 0.18, gun.z + 0.15, 0.3, L.rp(DARK), 10, {}, 0.34)                      # chin minigun
	for k in 3:
		L.rod(pt, T, Vector3(gun.x + 0.15, -0.07 + k * 0.07, gun.z - 0.05), Vector3(gun.x + 1.2, -0.07 + k * 0.07, gun.z - 0.08), 0.03, L.rp(STEEL_D), 3)
	if not fly:
		for s: float in [-1.0, 1.0]:
			for f: float in [-1.4, 1.4]:
				L.wheel(S, T, f, s * 2.15, 0.45, 0.36)


## Gryphon A: gull wing (inner panels rise from the cabin roof to a crank, outer panels level and tapered) that folds the
## Grumman Sto-Wing way: each outer panel turns on a slanted hinge so its leading edge goes down and swings back to lie
## flat against the side, outside the pods, like an Avenger or Hellcat on a carrier deck. Nose: an armoured wedge with
## two stepped tandem cockpits (pilot low in front, commander high behind, after attack-helicopter tandem seating), so
## both see straight down into a landing zone.
static func gry_a(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var gl: Array = L.rp(GLASS)
	gry_common(S, pt, T, fly, Vector3(10.2, 0, 1.15))
	nose_a(pt, T)
	# gull wing: centre over the cabin, inner panels up to the crank at r 4.3
	_gull_wing(S, pt, T, fly)


## The approved Gryphon nose (round 2, option A): armoured wedge with stepped tandem cockpits.
static func nose_a(pt: Dictionary, T: Dictionary) -> void:
	var h: Array = L.rp(UD)
	var gl: Array = L.rp(GLASS)
	M.loft(pt, T, [[7.2, A._oct(1.95, 2.45, 1.75)], [8.8, A._oct(1.5, 2.1, 1.35, 0.4)], [10.2, A._oct(0.7, 1.7, 0.65, 0.45)],
		[10.9, A._oct(0.15, 1.6, 0.12)]], h, {"cap0": false})
	M.loft(pt, T, [[8.5, A._sec(0.5, 3.0, 0.22)], [9.2, A._sec(0.62, 3.0, 0.42)], [9.9, A._sec(0.5, 2.6, 0.3)], [10.45, A._sec(0.1, 2.3, 0.05)]], gl)
	M.loft(pt, T, [[6.4, A._sec(0.6, 4.25, 0.2)], [7.2, A._sec(0.72, 4.3, 0.48)], [8.3, A._sec(0.64, 4.0, 0.44)], [8.9, A._sec(0.2, 3.6, 0.1)]], gl)
	for f: float in [9.55, 7.75]:   # canopy frames
		var z := 3.42 if f > 9.0 else 4.78
		M.dline(pt, T, Vector3(f, -0.55, z - 0.12), Vector3(f, 0.55, z - 0.12), DARK, Vector3(0, 0, 1))
	A._bxs(pt, T, 6.6, 8.6, -0.9, 0.9, 3.9, 4.2, h, Vector3(0.0, 0.3, 0.2))                                  # armoured cab base


static func _gull_wing(S: Array, pt: Dictionary, T: Dictionary, fly: bool) -> void:
	var h: Array = L.rp(UH)
	L.bx(pt, T, -2.2, 2.4, -1.1, 1.1, 4.0, 4.45, h, Vector3(0.6, 0.6, 0.2))
	A._plate(pt, T, [Vector3(2.2, -1.0, 4.55), Vector3(2.2, 1.0, 4.55), Vector3(-1.8, 1.0, 4.55), Vector3(-1.8, -1.0, 4.55)], 0.24, h)
	for s: float in [-1.0, 1.0]:
		A._plate(pt, T, [Vector3(2.2, s * 1.0, 4.55), Vector3(2.2, s * 4.3, 5.75), Vector3(-1.8, s * 4.3, 5.75), Vector3(-1.8, s * 1.0, 4.55)], 0.24, h)
		A._haz(pt, T, Vector3(2.2, s * 4.28, 5.76), Vector3(-1.8, s * 4.28, 5.76), 8, Vector3(0, 0, 1))
		var Tw := T if fly else A._pv(T, Vector3(-0.2, s * 4.3, 5.75), Vector3.ZERO, s * PI * 0.5, -PI * 0.5)
		A._plate(pt, Tw, [Vector3(2.2, s * 4.3, 5.75), Vector3(0.7, s * 8.2, 5.6), Vector3(-1.0, s * 8.2, 5.6), Vector3(-1.8, s * 4.3, 5.75)], 0.22, h)
		A._team(pt, Tw, [Vector3(1.3, s * 6.7, 5.7), Vector3(0.9, s * 7.7, 5.63), Vector3(-1.1, s * 7.7, 5.63), Vector3(-1.5, s * 6.7, 5.7)])
		M.dpx(pt, Tw, Vector3(-0.2, s * 8.2, 5.5), RED if s < 0.0 else LENS, Vector3(0, s, 0))
	if not fly:
		A._gear(S, pt, T, 9.4, 0.0, 1.0, 0.4, 0.3)


## Gryphon B: joined box wing. A low front wing sweeps back and up, a high rear wing sweeps forward and down from the top
## of the fin, and they meet at a tip plate: a stiff diamond frame (after the joined-wing / box-wing studies). Fold: the
## outer frame of each side, both wings and the tip plate together, turns up about one slanted hinge line. Nose: a
## rounded greenhouse with a wraparound windscreen and chin windows, for seeing the ground while hovering.
static func gry_b(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var hd: Array = L.rp(UD)
	gry_common(S, pt, T, fly, Vector3(9.9, 0, 1.3), false)
	M.loft(pt, T, [[7.2, A._oct(1.95, 2.45, 1.75)], [8.6, A._oct(1.7, 2.5, 1.55, 0.42)], [9.7, A._oct(1.1, 2.45, 1.0, 0.48)],
		[10.4, A._oct(0.3, 2.4, 0.3, 0.5)]], h, {"cap0": false, "mats": _mats([[0, [0, 6]], [1, [0, 1, 2, 4, 5, 6, 7]], [2, [0, 6, 7]]], L.rp(GLASS))})
	for s: float in [-1.0, 1.0]:
		var a := Vector3(0.2, s * 4.4, 2.1)
		var b := Vector3(-4.9, s * 4.4, 4.98)
		var tip := Vector3(-1.0, s * 7.5, 3.1)
		var ang := 1.7
		if (_rot_pts([tip], a, b, -ang)[0] as Vector3).z > (_rot_pts([tip], a, b, ang)[0] as Vector3).z:
			ang = -ang
		if fly:
			ang = 0.0
		# inner front and rear wings (fixed)
		A._plate(pt, T, [Vector3(2.6, s * 1.9, 1.3), Vector3(1.35, s * 4.4, 2.1), Vector3(-0.94, s * 4.4, 2.1), Vector3(-0.4, s * 1.9, 1.3)], 0.2, h)
		A._plate(pt, T, [Vector3(-8.4, s * 0.15, 7.0), Vector3(-4.24, s * 4.4, 4.98), Vector3(-5.56, s * 4.4, 4.98), Vector3(-9.9, s * 0.15, 7.0)], 0.2, h)
		A._haz(pt, T, Vector3(1.35, s * 4.39, 2.11), Vector3(-0.94, s * 4.39, 2.11), 6, Vector3(0, 0, 1))
		A._haz(pt, T, Vector3(-4.24, s * 4.39, 4.99), Vector3(-5.56, s * 4.39, 4.99), 4, Vector3(0, 0, 1))
		# outer frame: both outer panels and the tip plate, turned together about the hinge line a -> b
		_prism_rot(pt, T, [Vector3(1.35, s * 4.4, 2.1), Vector3(-0.2, s * 7.5, 3.1), Vector3(-1.6, s * 7.5, 3.1), Vector3(-0.94, s * 4.4, 2.1)],
			Vector3(0, 0, -0.18), h, a, b, ang)
		_prism_rot(pt, T, [Vector3(-4.24, s * 4.4, 4.98), Vector3(-1.2, s * 7.5, 3.5), Vector3(-2.4, s * 7.5, 3.5), Vector3(-5.56, s * 4.4, 4.98)],
			Vector3(0, 0, -0.18), h, a, b, ang)
		_prism_rot(pt, T, [Vector3(-0.1, s * 7.5, 2.85), Vector3(-1.7, s * 7.5, 2.85), Vector3(-2.5, s * 7.5, 3.75), Vector3(-1.1, s * 7.5, 3.75)],
			Vector3(0, s * 0.14, 0), hd, a, b, ang)
		var tp := _rot_pts([Vector3(0.2, s * 6.0, 2.83), Vector3(-0.6, s * 6.9, 3.0), Vector3(-1.5, s * 6.9, 3.0), Vector3(-1.1, s * 6.0, 2.83),
			Vector3(-0.8, s * 7.62, 3.3)], a, b, ang)
		A._team(pt, T, [tp[0], tp[1], tp[2], tp[3]])
		M.dpx(pt, T, tp[4], RED if s < 0.0 else LENS, Vector3(0, s, 0))
	if not fly:
		A._gear(S, pt, T, 8.8, 0.0, 1.0, 0.4, 0.3)


## Gryphon C: shoulder wing whose outer panels sweep FORWARD (after the X-29 / Su-47), with small canards on the nose
## shoulders. Fold: each outer panel swings down about its root hinge and hangs just past vertical outside the pods,
## like a beetle closing its wing cases. Nose: a long chined "shark" nose with a flat-paned wraparound windscreen.
static func gry_c(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	gry_common(S, pt, T, fly, Vector3(10.0, 0, 1.1))
	M.loft(pt, T, [[7.2, A._oct(1.95, 2.45, 1.75)], [8.6, _chine8(1.8, 2.35, 1.5)], [10.0, _chine8(1.2, 1.95, 0.9)],
		[11.4, _chine8(0.08, 1.6, 0.06)]], h, {"cap0": false, "mats": _mats([[1, [0, 6, 7]], [0, [1, 5]]], L.rp(GLASS))})
	for f: float in [8.6, 10.0]:
		M.dline(pt, T, Vector3(f, -0.8, 3.86 if f < 9.0 else 2.86), Vector3(f, 0.8, 3.86 if f < 9.0 else 2.86), DARK, Vector3(0, 0, 1))
	L.bx(pt, T, -2.6, 1.4, -1.1, 1.1, 4.0, 4.45, h, Vector3(0.6, 0.6, 0.2))
	A._plate(pt, T, [Vector3(1.0, -4.4, 4.6), Vector3(1.0, 4.4, 4.6), Vector3(-2.4, 4.4, 4.6), Vector3(-2.4, -4.4, 4.6)], 0.28, h)
	for s: float in [-1.0, 1.0]:
		A._plate(pt, T, [Vector3(7.2, s * 0.9, 4.0), Vector3(6.2, s * 2.4, 4.0), Vector3(5.6, s * 2.4, 4.0), Vector3(5.8, s * 0.9, 4.0)], 0.1, h)  # canard
		A._haz(pt, T, Vector3(1.0, s * 4.38, 4.61), Vector3(-2.4, s * 4.38, 4.61), 8, Vector3(0, 0, 1))
		var Tw := T if fly else A._pv(T, Vector3(0.0, s * 4.4, 4.33), Vector3.ZERO, 0.0, 0.0, -s * 1.66)
		A._plate(pt, Tw, [Vector3(1.0, s * 4.4, 4.6), Vector3(2.6, s * 8.3, 4.6), Vector3(0.2, s * 8.3, 4.6), Vector3(-2.4, s * 4.4, 4.6)], 0.26, h)
		A._team(pt, Tw, [Vector3(1.3, s * 6.6, 4.61), Vector3(2.0, s * 7.8, 4.61), Vector3(0.0, s * 7.8, 4.61), Vector3(-0.9, s * 6.6, 4.61)])
		M.dpx(pt, Tw, Vector3(1.4, s * 8.3, 4.48), RED if s < 0.0 else LENS, Vector3(0, s, 0))
	if not fly:
		A._gear(S, pt, T, 9.6, 0.0, 0.9, 0.4, 0.3)


# ------------------------------------------------------------------ UA-04 Seraph options
## Seraph A "Manta": a blended wing body, the whole fuselage a wide flat lifting body (a hospital ward 8 m across), with
## three lift fans buried in it under butterfly doors on top and louvres underneath: one in the nose and two side by side
## aft (after Aurora's fan-in-wing SPRINT design). Two cruise jets on the back, twin canted fins, a rear ramp for
## stretchers. Outer wings fold up at the body edge.
static func ser_a(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var hd: Array = L.rp(UD)
	M.loft(pt, T, [[-11.0, _flat8(1.6, 3.1, 1.0)], [-8.5, _flat8(3.0, 2.9, 2.4)], [-4.0, _flat8(4.0, 2.7, 3.4)], [2.0, _flat8(4.0, 2.7, 3.4)],
		[7.0, _flat8(3.2, 2.6, 2.8)], [10.0, _flat8(1.8, 2.4, 1.6)], [11.5, _flat8(0.4, 2.2, 0.4)]], h,
		{"mats": _mats([[5, [0, 6, 7]], [4, [0, 6]]], L.rp(GLASS))})
	# lift fans: nose (6.0, 0) and the aft pair (-2.5, +-1.15)
	for c: Vector3 in [Vector3(6.0, 0.0, 4.08), Vector3(-2.5, -1.15, 4.42), Vector3(-2.5, 1.15, 4.42)]:
		var R := 1.05 if c.y == 0.0 else 0.95
		if fly:
			A._disc(pt, T, c + Vector3(0, 0, 0.01), Vector3(0, 0, 1), R, Color8(30, 32, 34), 16)
			for k in 6:
				var t := TAU * k / 6.0
				M.dline(pt, T, c + Vector3(0, 0, 0.02), c + Vector3(cos(t) * R, sin(t) * R, 0.02), STEEL_D, Vector3(0, 0, 1))
			for sd: float in [-1.0, 1.0]:
				var Td := A._pv(T, Vector3(c.x, c.y + sd * R, c.z), Vector3.ZERO, 0.0, 0.0, -sd * 1.25)
				A._plate(pt, Td, [Vector3(c.x - R, c.y + sd * R, c.z + 0.06), Vector3(c.x + R, c.y + sd * R, c.z + 0.06),
					Vector3(c.x + R, c.y, c.z + 0.06), Vector3(c.x - R, c.y, c.z + 0.06)], 0.06, hd)
				A._haz(pt, Td, Vector3(c.x - R, c.y + sd * 0.05, c.z + 0.07), Vector3(c.x + R, c.y + sd * 0.05, c.z + 0.07), 6, Vector3(0, 0, 1))
			_downwash(pt, T, Vector3(c.x, c.y, 1.05), Vector3(0, 0, -1), R * 0.85, 3.0)
		else:
			var q := [Vector3(c.x - R, c.y - R, c.z + 0.01), Vector3(c.x + R, c.y - R, c.z + 0.01), Vector3(c.x + R, c.y + R, c.z + 0.01), Vector3(c.x - R, c.y + R, c.z + 0.01)]
			for i in 4:
				M.dline(pt, T, q[i], q[(i + 1) % 4], DARK, Vector3(0, 0, 1))
			M.dline(pt, T, Vector3(c.x - R, c.y, c.z + 0.01), Vector3(c.x + R, c.y, c.z + 0.01), DARK, Vector3(0, 0, 1))
	_cross(pt, T, Vector3(1.5, 0.0, 4.41), Vector3(1.3, 0, 0), Vector3(0, 1.3, 0), Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		L.cylf(pt, T, -10.0, -6.0, 0.55, 4.25, hd, 12, {}, -1.0, s * 1.3)                                     # cruise jets
		A._disc(pt, T, Vector3(-5.99, s * 1.3, 4.25), Vector3(1, 0, 0), 0.42, DARK)
		L.cylf(pt, T, -10.4, -10.0, 0.4, 4.25, L.rp(DARK), 12, {}, 0.5, s * 1.3)
		if fly:
			A._plume(pt, T, Vector3(-10.4, s * 1.3, 4.25), Vector3(-1, 0, 0), 0.38, 1.4)
		M.prism(pt, T, [Vector3(-7.6, s * 2.6, 3.9), Vector3(-10.4, s * 1.5, 3.5), Vector3(-11.4, s * 2.3, 5.6), Vector3(-9.6, s * 3.1, 5.6)],
			Vector3(0, s * 0.1, 0), h)
		for i in 7:   # ward windows along the upper flank
			var f := 4.0 - i * 1.4
			M.dpoly(pt, T, [Vector3(f, s * 3.8, 3.2), Vector3(f + 0.5, s * 3.8, 3.2), Vector3(f + 0.5, s * 3.72, 3.5), Vector3(f, s * 3.72, 3.5)], GLASS, Vector3(0, s, 0.4))
		A._bxs(pt, T, 4.5, 5.2, s * 3.75, s * 4.0, 1.6, 2.0, L.rp(HAZ_Y))
		A._bxs(pt, T, -5.5, -4.8, s * 3.75, s * 4.0, 1.6, 2.0, L.rp(HAZ_Y))
		A._haz(pt, T, Vector3(2.0, s * 3.82, 2.72), Vector3(-4.0, s * 3.82, 2.72), 10, Vector3(0, s, 0))
		var Tw := T if fly else A._pv(T, Vector3(-2.0, s * 3.8, 2.7), Vector3.ZERO, 0.0, 0.0, s * 1.8)
		A._plate(pt, Tw, [Vector3(2.0, s * 3.8, 2.85), Vector3(-4.2, s * 10.0, 2.85), Vector3(-6.8, s * 10.0, 2.85), Vector3(-6.0, s * 3.8, 2.85)], 0.3, h)
		_cross(pt, Tw, Vector3(-4.6, s * 7.3, 2.86), Vector3(0.8, 0, 0), Vector3(0, 0.8, 0), Vector3(0, 0, 1))
		A._team(pt, Tw, [Vector3(-4.0, s * 9.0, 2.86), Vector3(-4.3, s * 9.7, 2.86), Vector3(-6.7, s * 9.7, 2.86), Vector3(-6.4, s * 9.0, 2.86)])
		M.dpx(pt, Tw, Vector3(-5.5, s * 10.0, 2.7), RED if s < 0.0 else LENS, Vector3(0, s, 0))
	M.dline(pt, T, Vector3(-8.5, -1.6, 1.75), Vector3(-10.8, -0.8, 2.6), DARK, Vector3(0, -1, -0.3))
	M.dline(pt, T, Vector3(-8.5, 1.6, 1.75), Vector3(-10.8, 0.8, 2.6), DARK, Vector3(0, 1, -0.3))
	if not fly:
		A._gear(S, pt, T, 8.0, 0.0, 1.6, 0.42, 0.3)
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, -3.0, s * 2.4, 0.5, 0.4)
			L.wheel(S, T, -1.6, s * 2.4, 0.5, 0.4)


## Seraph B "Skycrane + field hospital": a slim crane fuselage with a glass bubble cab, twin booms and four ducted fans
## that tilt from lift to cruise at the boom corners. Under the spine it clamps a detachable hospital pod (16
## stretchers, operating bay, side doors). It can lower the pod on four cables and set it down as a field aid station
## that treats the wounded on the spot, then fly off and fetch it later, or carry it home full (after the palletised
## aeromedical pods and the Russian EMERCOM medical modules).
static func ser_b(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var hd: Array = L.rp(UD)
	M.loft(pt, T, [[-11.0, A._oct(0.5, 5.6, 0.5)], [-6.0, A._oct(1.2, 5.4, 1.1)], [7.5, A._oct(1.4, 5.2, 1.3)], [10.5, A._oct(1.25, 4.8, 1.35, 0.45)],
		[12.0, A._oct(0.3, 4.6, 0.3)]], h, {"mats": _mats([[3, [0, 1, 2, 4, 5, 6, 7]], [2, [0, 6]]], L.rp(GLASS))})
	M.loft(pt, T, [[8.6, V._ell(0.5, 3.75, 0.35, 8)], [9.6, V._ell(0.8, 3.65, 0.55, 8)], [10.8, V._ell(0.6, 3.75, 0.45, 8)],
		[11.4, V._ell(0.1, 3.9, 0.1, 8)]], L.rp(GLASS))                                                        # crane operator's chin bubble, faces aft-down at the pod
	# high wing, booms, tail
	A._plate(pt, T, [Vector3(2.0, -4.0, 6.6), Vector3(2.0, 4.0, 6.6), Vector3(-1.2, 4.0, 6.6), Vector3(-1.2, -4.0, 6.6)], 0.3, h)
	L.bx(pt, T, -1.6, 2.2, -0.9, 0.9, 6.1, 6.4, h, Vector3(0.4, 0.4, 0.2))
	for s: float in [-1.0, 1.0]:
		L.cylf(pt, T, -10.4, 4.2, 0.42, 6.2, hd, 10, {}, -1.0, s * 3.4)
		M.prism(pt, T, [Vector3(-8.8, s * 3.4, 6.4), Vector3(-10.4, s * 3.4, 6.4), Vector3(-10.9, s * 3.4, 8.4), Vector3(-9.8, s * 3.4, 8.4)], Vector3(0, s * 0.14, 0), h)
		_ringfan(pt, T, Vector3(5.6, s * 3.4, 6.2), 1.2, 0.7, fly, fly)
		_ringfan(pt, T, Vector3(-7.4, s * 3.4, 6.2), 1.2, 0.7, fly, fly)
		A._haz(pt, T, Vector3(2.0, s * 3.98, 6.61), Vector3(-1.2, s * 3.98, 6.61), 6, Vector3(0, 0, 1))
		var Tw := T if fly else A._pv(T, Vector3(0.0, s * 4.0, 6.6), Vector3.ZERO, 0.0, 0.0, s * 1.75)
		A._plate(pt, Tw, [Vector3(2.0, s * 4.0, 6.6), Vector3(1.4, s * 10.0, 6.6), Vector3(-0.8, s * 10.0, 6.6), Vector3(-1.2, s * 4.0, 6.6)], 0.26, h)
		A._team(pt, Tw, [Vector3(1.8, s * 8.0, 6.61), Vector3(1.5, s * 9.5, 6.61), Vector3(-0.8, s * 9.5, 6.61), Vector3(-1.0, s * 8.0, 6.61)])
		M.dpx(pt, Tw, Vector3(0.3, s * 10.0, 6.45), RED if s < 0.0 else LENS, Vector3(0, s, 0))
		L.cylf(pt, T, -7.5, -3.8, 0.45, 6.55, hd, 10, {}, -1.0, s * 0.95)                                   # cruise jets on the spine
		A._disc(pt, T, Vector3(-3.79, s * 0.95, 6.55), Vector3(1, 0, 0), 0.34, DARK)
		if fly:
			A._plume(pt, T, Vector3(-7.5, s * 0.95, 6.55), Vector3(-1, 0, 0), 0.32, 1.3)
	A._plate(pt, T, [Vector3(-9.4, -3.4, 8.5), Vector3(-9.4, 3.4, 8.5), Vector3(-10.9, 3.4, 8.5), Vector3(-10.9, -3.4, 8.5)], 0.16, h)
	# the hospital pod, on its four clamps (lowered on cables in the flying view)
	var drop := 2.4 if fly else 0.0
	var pp := M.part(S, 1)
	var wp: Array = L.rp(Color8(178, 180, 168))
	L.bx(pp, T, -5.6, 6.0, -2.0, 2.0, 0.9 - drop, 4.0 - drop, wp, Vector3(0.5, 0.5, 0.35))
	L.bx(pp, T, -5.4, 5.8, -1.7, 1.7, 0.55 - drop, 0.9 - drop, L.rp(DARK))                                  # skids it stands on
	_cross(pp, T, Vector3(0.2, 0.0, 4.01 - drop), Vector3(1.5, 0, 0), Vector3(0, 1.5, 0), Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		_cross(pp, T, Vector3(3.2, s * 2.01, 2.4 - drop), Vector3(0.85, 0, 0), Vector3(0, 0, 0.85), Vector3(0, s, 0))
		var dz := [Vector3(-3.8, s * 2.01, 1.05 - drop), Vector3(-1.6, s * 2.01, 1.05 - drop), Vector3(-1.6, s * 2.01, 3.2 - drop), Vector3(-3.8, s * 2.01, 3.2 - drop)]
		for i in 4:
			M.dline(pp, T, dz[i], dz[(i + 1) % 4], DARK, Vector3(0, s, 0))
		for i in 3:
			var f := 0.3 + i * 1.2
			M.dpoly(pp, T, [Vector3(f, s * 2.01, 3.0 - drop), Vector3(f + 0.6, s * 2.01, 3.0 - drop), Vector3(f + 0.6, s * 2.01, 3.4 - drop), Vector3(f, s * 2.01, 3.4 - drop)], GLASS, Vector3(0, s, 0))
		for f: float in [4.5, -4.2]:
			A._bxs(pt, T, f - 0.3, f + 0.3, s * 0.4, s * 0.9, 3.9, 4.25, L.rp(HAZ_Y))                            # clamps
			if fly:
				L.rod(pt, T, Vector3(f, s * 0.65, 3.9), Vector3(f, s * 0.65, 4.0 - drop), 0.04, L.rp(DARK), 4)


## Seraph C "Ark": a tall double-deck hull (8 stretchers on each deck) with a whale-like nose and two rows of windows.
## Long sponsons on both sides carry the lift fans, three per side, under round grilles you can see from above. A high
## inverted-gull wing folds up over the roof at the crank. Two rescue hoists on davit arms over the side doors lift
## casualties in a litter while it hovers; tall tail, cruise jets on the tail cone.
static func ser_c(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var hd: Array = L.rp(UD)
	M.loft(pt, T, [[-12.0, A._oct(0.6, 4.6, 0.6)], [-9.5, A._oct(1.6, 3.9, 2.0)], [-6.0, A._oct(2.2, 3.4, 2.9)], [8.0, A._oct(2.2, 3.4, 2.9)],
		[10.5, A._oct(1.8, 3.3, 2.2, 0.45)], [12.0, A._oct(0.6, 3.2, 0.7, 0.4)]], h,
		{"mats": _mats([[4, [0, 6, 7]], [3, [0, 6]]], L.rp(GLASS))})
	for s: float in [-1.0, 1.0]:
		for row: float in [2.0, 4.3]:   # two decks of windows
			for i in 8:
				var f := 6.6 - i * 1.6
				M.dpoly(pt, T, [Vector3(f, s * 2.21, row), Vector3(f + 0.5, s * 2.21, row), Vector3(f + 0.5, s * 2.21, row + 0.45), Vector3(f, s * 2.21, row + 0.45)], GLASS, Vector3(0, s, 0))
		_cross(pt, T, Vector3(-4.5, s * 2.22, 3.6), Vector3(1.1, 0, 0), Vector3(0, 0, 1.1), Vector3(0, s, 0))
		var dz := [Vector3(1.0, s * 2.21, 1.2), Vector3(3.4, s * 2.21, 1.2), Vector3(3.4, s * 2.21, 3.4), Vector3(1.0, s * 2.21, 3.4)]
		for i in 4:
			M.dline(pt, T, dz[i], dz[(i + 1) % 4], DARK, Vector3(0, s, 0))
		# sponson with three lift-fan grilles on top
		A._bxs(pt, T, -7.0, 7.4, s * 2.15, s * 3.7, 0.7, 2.0, hd, Vector3(1.2, 0.8, 0.2))
		for f: float in [4.4, 0.0, -4.4]:
			var c := Vector3(f, s * 2.95, 2.01)
			A._disc(pt, T, c, Vector3(0, 0, 1), 0.62, Color8(30, 32, 34), 14)
			for k in 5:
				M.dline(pt, T, c + Vector3(-0.5 + k * 0.25, -0.5, 0.01), c + Vector3(-0.5 + k * 0.25, 0.5, 0.01), STEEL_D, Vector3(0, 0, 1))
			if fly:
				_downwash(pt, T, Vector3(f, s * 2.95, 0.7), Vector3(0, 0, -1), 0.6, 2.8)
		A._bxs(pt, T, 7.6, 8.4, s * 3.0, s * 3.4, 0.6, 1.1, L.rp(HAZ_Y))
		# rescue hoist on a davit arm over the side door
		L.rod(pt, T, Vector3(2.2, s * 2.1, 5.3), Vector3(2.2, s * 3.4, 5.5), 0.08, L.rp(STEEL), 4)
		L.bx(pt, T, 2.0, 2.4, s * 3.3 - 0.15, s * 3.3 + 0.15, 5.2, 5.6, L.rp(HAZ_Y))
		var hook := 4.8 if not fly else (-3.0 if s > 0.0 else 4.6)
		M.dline(pt, T, Vector3(2.2, s * 3.35, 5.2), Vector3(2.2, s * 3.35, hook), DARK)
		if fly and s > 0.0:   # a litter coming up on the hoist
			L.bx(pt, T, 1.2, 3.2, s * 3.05, s * 3.65, hook - 0.25, hook, L.rp(OLIVE))
			M.dline(pt, T, Vector3(1.3, s * 3.35, hook), Vector3(2.2, s * 3.35, hook + 0.8), DARK)
			M.dline(pt, T, Vector3(3.1, s * 3.35, hook), Vector3(2.2, s * 3.35, hook + 0.8), DARK)
		# inverted gull wing: down from the roof to the crank, outer panel folds up over the roof
		A._plate(pt, T, [Vector3(1.8, s * 1.3, 6.35), Vector3(1.8, s * 4.0, 5.7), Vector3(-1.4, s * 4.0, 5.7), Vector3(-1.4, s * 1.3, 6.35)], 0.3, h)
		A._haz(pt, T, Vector3(1.8, s * 3.98, 5.71), Vector3(-1.4, s * 3.98, 5.71), 6, Vector3(0, 0, 1))
		var Tw := T if fly else A._pv(T, Vector3(0.0, s * 4.0, 5.7), Vector3.ZERO, 0.0, 0.0, s * 2.35)
		A._plate(pt, Tw, [Vector3(1.8, s * 4.0, 5.7), Vector3(1.2, s * 10.0, 6.1), Vector3(-0.9, s * 10.0, 6.1), Vector3(-1.4, s * 4.0, 5.7)], 0.26, h)
		A._team(pt, Tw, [Vector3(1.4, s * 8.2, 6.0), Vector3(1.2, s * 9.6, 6.08), Vector3(-0.9, s * 9.6, 6.08), Vector3(-1.1, s * 8.2, 6.0)])
		M.dpx(pt, Tw, Vector3(0.2, s * 10.0, 5.95), RED if s < 0.0 else LENS, Vector3(0, s, 0))
		L.cylf(pt, T, -10.2, -7.2, 0.5, 5.0, hd, 12, {}, -1.0, s * 1.7)
		A._disc(pt, T, Vector3(-7.19, s * 1.7, 5.0), Vector3(1, 0, 0), 0.38, DARK)
		if fly:
			A._plume(pt, T, Vector3(-10.2, s * 1.7, 5.0), Vector3(-1, 0, 0), 0.34, 1.3)
		A._plate(pt, T, [Vector3(-10.4, 0.0, 7.6), Vector3(-11.4, s * 3.0, 7.6), Vector3(-12.4, s * 3.0, 7.6), Vector3(-12.6, 0.0, 7.6)], 0.16, h)
	L.bx(pt, T, -1.5, 1.9, -1.3, 1.3, 6.1, 6.4, h, Vector3(0.3, 0.3, 0.2))
	M.prism(pt, T, [Vector3(-8.4, -0.14, 6.0), Vector3(-11.8, -0.14, 5.0), Vector3(-12.8, -0.14, 9.6), Vector3(-11.0, -0.14, 9.6)], Vector3(0, 0.28, 0), h)
	_cross(pt, T, Vector3(5.0, 0.0, 6.31), Vector3(1.0, 0, 0), Vector3(0, 1.0, 0), Vector3(0, 0, 1))
	if not fly:
		A._gear(S, pt, T, 10.0, 0.0, 1.0, 0.42, 0.3)


# ------------------------------------------------------------------ UA-05 Furies options (drawn three times real size)
## Furies A "Strix": a tube-launched loitering munition after the Switchblade 600 and Coyote. Tandem wings spring open
## after the cold-gas shot (front pair forward, rear pair back, both folded flat on the back in the tube), a cruciform
## tail and a bladeless pusher ring. The nose is a module the magazine changes between shots: seeker warhead
## (kamikaze), bomblet dispenser (6 grenades, drops them and flies home) or jammer / decoy (flies home).
static func fur_a(S: Array, T: Dictionary, fly: bool) -> void:
	if fly:
		A._x(func(S2, T2): strix(S2, M.sub(T2, Vector3(1.7, -1.2, 1.0), 0.1, -0.35), true, 0), S, T, 3.0)
		A._x(func(S2, T2): strix(S2, M.sub(T2, Vector3(-0.3, 0.2, 1.4), 0.0), true, 1), S, T, 3.0)
		A._x(func(S2, T2): strix(S2, M.sub(T2, Vector3(-2.1, 1.5, 1.1), -0.1), true, 2), S, T, 3.0)
	else:
		A._x(func(S2, T2): A._canister(S2, M.sub(T2, Vector3(-0.3, 0.95, 0.0))), S, T, 3.0)
		A._x(func(S2, T2): strix(S2, M.sub(T2, Vector3(0.1, -0.3, 0.0)), false, 0), S, T, 3.0)
		for k in 3:   # the three nose modules on the magazine's rack
			A._x(func(S2, T2): _nose(M.part(S2, 1), M.sub(T2, Vector3(1.3, -1.0 + k * 0.4, 0.0)), k, 0.12), S, T, 3.0)


static func _nose(pt: Dictionary, T: Dictionary, mode: int, zc: float) -> void:
	match mode:
		0:
			L.cylf(pt, T, 0.55, 0.85, 0.095, zc, L.rp(UD), 10, {}, 0.05)
			L.cylf(pt, T, 0.85, 0.97, 0.05, zc, L.rp(RED), 8, {}, 0.02)
			M.dpx(pt, T, Vector3(0.97, 0, zc), AMBER, Vector3(1, 0, 0))
		1:
			L.cylf(pt, T, 0.55, 0.92, 0.11, zc, L.rp(OLIVE), 8, {}, 0.08)
			for k in 3:
				M.dpx(pt, T, Vector3(0.62 + k * 0.1, 0.0, zc - 0.1), DARK, Vector3(0, 0, -1))
				M.dpx(pt, T, Vector3(0.62 + k * 0.1, 0.11, zc), DARK, Vector3(0, 1, 0))
		_:
			L.cylf(pt, T, 0.55, 0.92, 0.095, zc, L.rp(WHITE), 10, {}, 0.06)
			L.rod(pt, T, Vector3(0.7, 0.0, zc + 0.09), Vector3(0.8, 0.0, zc + 0.3), 0.01, L.rp(DARK), 3)
			L.rod(pt, T, Vector3(0.7, 0.0, zc - 0.09), Vector3(0.8, 0.0, zc - 0.3), 0.01, L.rp(DARK), 3)


static func strix(S: Array, T: Dictionary, fly: bool, mode: int) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var hd: Array = L.rp(UD)
	var zc := 0.14
	L.cylf(pt, T, -0.85, 0.55, 0.1, zc, h, 10)
	_nose(pt, T, mode, zc)
	L.ring(pt, T, 0.55, zc, 0.1, HAZ_Y, 10)
	for k in 4:   # cruciform tail fins (they fold flat in the tube too, shown open)
		var t := TAU * (k + 0.5) / 4.0
		var u := Vector3(0, cos(t), sin(t))
		M.prism(pt, T, [Vector3(-0.55, 0, zc) + u * 0.09, Vector3(-0.85, 0, zc) + u * 0.09, Vector3(-0.9, 0, zc) + u * 0.24, Vector3(-0.75, 0, zc) + u * 0.24],
			u.cross(Vector3(1, 0, 0)) * 0.012, hd)
	L.cylf(pt, T, -1.08, -0.88, 0.16, zc, hd, 12, {"caps": false})
	L.cylf(pt, T, -1.08, -0.88, 0.15, zc, L.rp(DARK), 12, {"caps": false, "flip": true})
	A._disc(pt, T, Vector3(-0.98, 0, zc), Vector3(1, 0, 0), 0.14, Color8(30, 32, 34), 10)
	if fly:
		_downwash(pt, T, Vector3(-1.08, 0, zc), Vector3(-1, 0, 0), 0.12, 0.35)
	for s: float in [-1.0, 1.0]:
		var Tf := T if fly else A._pv(T, Vector3(0.33, s * 0.05, zc + 0.11), Vector3.ZERO, -s * PI * 0.5)
		A._plate(pt, Tf, [Vector3(0.42, s * 0.05, zc + 0.12), Vector3(0.36, s * 0.62, zc + 0.12), Vector3(0.24, s * 0.62, zc + 0.12), Vector3(0.24, s * 0.05, zc + 0.12)], 0.015, h)
		var Tr := T if fly else A._pv(T, Vector3(-0.25, s * 0.05, zc + 0.13), Vector3.ZERO, s * PI * 0.5)
		A._plate(pt, Tr, [Vector3(-0.25, s * 0.05, zc + 0.135), Vector3(-0.32, s * 0.75, zc + 0.135), Vector3(-0.47, s * 0.75, zc + 0.135), Vector3(-0.42, s * 0.05, zc + 0.135)], 0.015, h)
		A._team(pt, Tr, [Vector3(-0.29, s * 0.5, zc + 0.137), Vector3(-0.31, s * 0.7, zc + 0.137), Vector3(-0.46, s * 0.7, zc + 0.137), Vector3(-0.44, s * 0.5, zc + 0.137)])
	if not fly:
		L.bx(pt, T, -0.5, 0.4, -0.08, 0.08, 0.0, 0.05, L.rp(STEEL_D))


## Furies B "Harpy": a dart in the tube that opens into a hover drone (after the SQUID ballistic-launch multirotor): four
## arms swing out with a small bladeless ring fan on each end. The mass-produced bunker-defence swarm: launched when a
## threat comes in range, it drops its two grenades, dives on a target (kamikaze) or jams, then flies back into the
## magazine's reload feed. No perching and no legs (owner 2026-12-08): a Harpy is flying on a task or in the magazine.
static func fur_b(S: Array, T: Dictionary, fly: bool) -> void:
	if fly:
		A._x(func(S2, T2): harpy(S2, M.sub(T2, Vector3(1.6, -1.3, 1.6), 0.3), 1, 0), S, T, 3.0)
		A._x(func(S2, T2): harpy(S2, M.sub(T2, Vector3(-1.3, 0.9, 1.1), -0.4, 0.7), 1, 1), S, T, 3.0)   # kamikaze dive
		A._x(func(S2, T2): harpy(S2, M.sub(T2, Vector3(0.3, 0.5, 2.0), 0.2, -0.6), 1, 2), S, T, 3.0)
	else:
		A._x(func(S2, T2): A._canister(S2, M.sub(T2, Vector3(-0.3, 0.95, 0.0))), S, T, 3.0)
		A._x(func(S2, T2): harpy(S2, M.sub(T2, Vector3(0.0, -0.3, 0.0)), 0, 0), S, T, 3.0)


## A low concrete roof edge (unused since perching was dropped, 2026-12-08).
static func _roof(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 0)
	L.bx(pt, T, -0.5, 0.5, -0.5, 0.5, 0.0, 0.55, L.rp(CONC))
	L.bx(pt, T, -0.5, 0.5, -0.5, -0.38, 0.55, 0.62, L.rp(CONC))


## state 0 = folded dart, 1 = flying (fans lift). No perching and no legs (owner 2026-12-08). mode: 0 grenades,
## 1 kamikaze, 2 jammer.
static func harpy(S: Array, T: Dictionary, state: int, mode: int) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var hd: Array = L.rp(UD)
	var zc := 0.2
	M.loft(pt, T, [[-0.6, V._ell(0.06, zc, 0.05)], [-0.45, V._ell(0.12, zc, 0.11)], [0.35, V._ell(0.13, zc, 0.12)], [0.6, V._ell(0.04, zc, 0.04)]], h)
	A._disc(pt, T, Vector3(0.55, 0, zc - 0.02), Vector3(1, 0, -0.4), 0.05, Color8(20, 30, 34), 8)              # camera ball
	M.dpx(pt, T, Vector3(0.58, 0, zc - 0.02), LENS, Vector3(1, 0, 0))
	if mode == 0:
		for s: float in [-1.0, 1.0]:
			L.cylf(pt, T, -0.12, 0.08, 0.045, zc - 0.13, L.rp(OLIVE), 6, {}, -1.0, s * 0.05)
	elif mode == 1:
		L.ring(pt, T, 0.42, zc, 0.11, RED, 10)
	else:
		L.rod(pt, T, Vector3(-0.3, 0, zc + 0.1), Vector3(-0.45, 0, zc + 0.42), 0.01, L.rp(DARK), 3)
	var open := state != 0
	for k in 4:
		var fs := 1.0 if k < 2 else -1.0
		var s := 1.0 if k % 2 == 0 else -1.0
		var root := Vector3(fs * 0.22, s * 0.1, zc + 0.06)
		var tip := root + (Vector3(fs * 0.38, s * 0.38, 0.04) if open else Vector3(fs * 0.36, s * 0.02, 0.06))
		L.beam(pt, T, root, tip, 0.04, 0.03, hd)
		var c := tip + Vector3(0, 0, 0.02)
		if open:
			L.cylz(pt, T, c.x, c.y, c.z - 0.04, c.z + 0.04, 0.15, hd, 14, {"caps": false})
			L.cylz(pt, T, c.x, c.y, c.z - 0.04, c.z + 0.04, 0.14, L.rp(DARK), 14, {"caps": false, "flip": true})
			A._disc(pt, T, c - Vector3(0, 0, 0.035), Vector3(0, 0, 1), 0.14, Color8(30, 32, 34), 12)    # duct floor
			# Rotor back (owner 2026-12-08: "harpy needs its rotors back"): a 3-blade prop on a motor hub, just above
			# the duct lip so it reads from above. Each arm's prop sits at its own angle; counter-rotating pairs.
			var rz := c.z + 0.055
			var a0 := k * 0.95 + 0.4
			for b in 3:
				var t := a0 + TAU * b / 3.0
				var ax := Vector3(cos(t), sin(t), 0)
				var pp := Vector3(-sin(t), cos(t), 0) * (1.0 if fs * s > 0 else -1.0)
				A._plate(pt, T, [Vector3(c.x, c.y, rz) + ax * 0.025 - pp * 0.018, Vector3(c.x, c.y, rz) + ax * 0.13 - pp * 0.006,
					Vector3(c.x, c.y, rz) + ax * 0.13 + pp * 0.014, Vector3(c.x, c.y, rz) + ax * 0.025 + pp * 0.02], 0.008, L.rp(STEEL))
			A._disc(pt, T, Vector3(c.x, c.y, rz + 0.012), Vector3(0, 0, 1), 0.03, STEEL_D, 8)               # motor hub
			if state == 1:   # spinning: a faint blur disc over the blades
				A._disc(pt, T, Vector3(c.x, c.y, rz + 0.016), Vector3(0, 0, 1), 0.135, Color(0.85, 0.88, 0.9, 0.2), 16)
				_downwash(pt, T, c - Vector3(0, 0, 0.06), Vector3(0, 0, -1), 0.13, 0.6)
		else:
			L.cylf(pt, T, c.x - 0.08, c.x + 0.08, 0.05, c.z, hd, 8, {}, -1.0, c.y)
	if state == 1 and mode == 0:   # a grenade just dropped
		L.cylf(pt, T, -0.06, 0.06, 0.04, zc - 0.7, L.rp(OLIVE), 6)
		M.dline(pt, T, Vector3(0, 0, zc - 0.62), Vector3(0, 0, zc - 0.3), Color(1, 1, 1, 0.4))


## Furies C "Halo": a slim dart inside a closed ring wing (0.46 m across), so it already fits the 0.5 m tube and needs
## no folding: it is the fastest to reload and relaunch. The ring is also its thruster, a bladeless fluidic slot round
## the inside of the ring. Hovers as a tail-sitter on the ring, then darts flat out; its job is hunting enemy drones and
## helicopters (kamikaze proximity charge) besides the kamikaze and jammer roles. The stowed view shows the revolver
## magazine: six loaded tubes, noses showing.
static func fur_c(S: Array, T: Dictionary, fly: bool) -> void:
	if fly:
		A._x(func(S2, T2): halo(S2, M.sub(T2, Vector3(1.8, -1.3, 1.3), 0.1), true, 0), S, T, 3.0)
		A._x(func(S2, T2): halo(S2, M.sub(T2, Vector3(0.2, 0.0, 1.5), 0.0), true, 2), S, T, 3.0)
		A._x(func(S2, T2): halo(S2, M.sub(T2, Vector3(-1.5, 1.4, 1.1), 0.0, PI * 0.5), true, 1), S, T, 3.0)
	else:
		A._x(func(S2, T2): _revolver(S2, M.sub(T2, Vector3(0.0, 0.0, 0.0))), S, T, 3.0)


static func halo(S: Array, T: Dictionary, fly: bool, mode: int) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var hd: Array = L.rp(UD)
	var zc := 0.25
	M.loft(pt, T, [[-0.9, V._ell(0.05, zc, 0.05)], [-0.6, V._ell(0.075, zc, 0.075)], [0.6, V._ell(0.07, zc, 0.07)], [0.95, V._ell(0.01, zc, 0.01)]], h)
	M.dpx(pt, T, Vector3(0.93, 0, zc), AMBER, Vector3(1, 0, 0))
	if mode == 0:
		L.ring(pt, T, 0.62, zc, 0.072, RED, 10)
	elif mode == 2:
		L.cylf(pt, T, 0.3, 0.6, 0.075, zc, L.rp(WHITE), 10)
	for k in 4:   # canard fins inside the tube diameter
		var t := TAU * (k + 0.5) / 4.0
		var u := Vector3(0, cos(t), sin(t))
		M.prism(pt, T, [Vector3(0.55, 0, zc) + u * 0.06, Vector3(0.4, 0, zc) + u * 0.06, Vector3(0.43, 0, zc) + u * 0.15, Vector3(0.5, 0, zc) + u * 0.15],
			u.cross(Vector3(1, 0, 0)) * 0.01, hd)
	# the ring wing on four struts: outer skin, inner skin (seen through), fluidic slot lip
	L.cylf(pt, T, -0.85, -0.4, 0.23, zc, h, 18, {"caps": false})
	L.cylf(pt, T, -0.85, -0.4, 0.215, zc, L.rp(Color8(50, 54, 54)), 18, {"caps": false, "flip": true})
	L.ring(pt, T, -0.42, zc, 0.23, HAZ_Y, 18)
	L.ring(pt, T, -0.6, zc, 0.23, Color8(52, 56, 56), 18)
	for k in 4:
		var t := TAU * k / 4.0
		L.rod(pt, T, Vector3(-0.6, 0, zc) + Vector3(0, cos(t), sin(t)) * 0.07, Vector3(-0.6, 0, zc) + Vector3(0, cos(t), sin(t)) * 0.215, 0.01, L.rp(DARK), 3)
	A._team(pt, T, [Vector3(-0.45, -0.05, zc + 0.232), Vector3(-0.8, -0.05, zc + 0.232), Vector3(-0.8, 0.05, zc + 0.232), Vector3(-0.45, 0.05, zc + 0.232)])
	if fly:
		_downwash(pt, T, Vector3(-0.85, 0, zc), Vector3(-1, 0, 0), 0.2, 0.45)


## The revolver magazine: six launch tubes round a drum, the Halos loaded nose out (no folding).
static func _revolver(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var zc := 0.78
	L.bx(pt, T, -1.3, 1.1, -0.75, 0.75, 0.0, 0.12, L.rp(STEEL_D))
	L.cylf(pt, T, -1.25, 1.05, 0.2, zc, L.rp(DARK), 10)                                                       # drum axle
	for k in 6:
		var t := TAU * k / 6.0 + PI / 6.0
		var c := Vector3(0, cos(t) * 0.52, zc + sin(t) * 0.52)
		L.cylf(pt, T, -1.15, 1.0, 0.25, c.z, L.rp(STEEL_D), 12, {}, -1.0, c.y)
		A._disc(pt, T, Vector3(1.01, c.y, c.z), Vector3(1, 0, 0), 0.23, Color8(30, 32, 34), 12)
		A._disc(pt, T, Vector3(1.02, c.y, c.z), Vector3(1, 0, 0), 0.07, Color8(82, 90, 86), 8)                   # Halo nose in the bore
		M.dpx(pt, T, Vector3(1.03, c.y, c.z), AMBER, Vector3(1, 0, 0))
	L.hazard(pt, T, 0.7, 0.9, zc, 0.78)
	L.cylf(pt, T, -1.3, -1.15, 0.8, zc, L.rp(UD), 16)                                                        # breech plate (cold gas)


# ------------------------------------------------------------------ UA-02 Gryphon round 3: six wings on the A body
## W1 swing wing (F-14, Tu-160): a fixed glove on the roof and one-piece panels on pivots at the glove edge. Straight
## out for lift and slow flight; swung back over the roof to fit the hangar.
static func gry_w1(S: Array, T: Dictionary, fly: bool) -> void:
	gryphon(S, T, fly, 0.0 if fly else 1.0)


## The approved UA-02 Gryphon (owner 2026-12-08): option A nose, W1 swing wing, realistic tail. sweep 0 = wings
## straight out (hover, slow flight), about 0.5 = swept for fast cruise, 1 = stowed over the roof (hangar, deck, tube).
static func gryphon_cell(S: Array, T: Dictionary, fly: bool, sweep: float, fire := false, kit := 0) -> void:
	gryphon(S, M.sub(T, Vector3(0, 0, ALT)) if fly else T, fly, sweep, fire, kit)


static func gryphon(S: Array, T: Dictionary, fly: bool, sweep: float, fire := false, kit := 0) -> void:
	# Owner 2026-12-08: no team colours on the Gryphon, and wings sized to the 22 m airframe for real cruise lift.
	# Span 25.2 m (span / length about 1.15, near the C-17's 1.2), root chord 3.6 m, tip 1.8 m, on a big roof glove.
	# Fully swept (77 deg, like the F-14's deck oversweep) the panels lie over the roof and under the tailplane, 7.9 m wide.
	var pt := M.part(S, 1)
	var h: Array = L.rp(UD)
	gry_common(S, pt, T, fly, Vector3(10.2, 0, 1.15), true, true, 2.0, true, fire)
	nose_a(pt, T)
	L.bx(pt, T, -2.8, 3.2, -1.4, 1.4, 4.0, 4.6, h, Vector3(0.9, 0.6, 0.2))
	for s: float in [-1.0, 1.0]:
		A._plate(pt, T, [Vector3(3.0, s * 1.0, 4.75), Vector3(1.4, s * 2.8, 4.75), Vector3(-2.6, s * 2.8, 4.75), Vector3(-2.6, s * 1.0, 4.75)], 0.28, h)
		A._disc(pt, T, Vector3(0.2, s * 2.6, 5.02), Vector3(0, 0, 1), 0.4, STEEL_D, 12)
		var Tw := A._pv(T, Vector3(0.2, s * 2.6, 5.0), Vector3.ZERO, s * 1.35 * sweep)
		A._plate(pt, Tw, [Vector3(1.4, s * 2.8, 5.0), Vector3(-2.0, s * 12.6, 4.88), Vector3(-3.8, s * 12.6, 4.88), Vector3(-2.2, s * 2.8, 5.0)], 0.26, h)
		A._haz(pt, Tw, Vector3(1.4, s * 2.85, 5.01), Vector3(-2.2, s * 2.85, 5.01), 10, Vector3(0, 0, 1))
		M.dline(pt, Tw, Vector3(-1.55, s * 2.9, 5.01), Vector3(-3.25, s * 9.0, 4.92), Color8(40, 44, 44), Vector3(0, 0, 1))        # flap hinge
		M.dline(pt, Tw, Vector3(-3.25, s * 9.0, 4.92), Vector3(-3.35, s * 12.4, 4.89), Color8(40, 44, 44), Vector3(0, 0, 1))       # aileron hinge
		M.dline(pt, Tw, Vector3(-3.25, s * 9.0, 4.92), Vector3(-3.6, s * 9.0, 4.92), Color8(40, 44, 44), Vector3(0, 0, 1))
		M.dline(pt, Tw, Vector3(1.0, s * 3.2, 5.01), Vector3(-1.75, s * 12.4, 4.89), Color8(40, 44, 44), Vector3(0, 0, 1))        # slat line
		M.dpx(pt, Tw, Vector3(-2.9, s * 12.6, 4.8), RED if s < 0.0 else LENS, Vector3(0, s, 0))
		# owner 2026-12-08: nothing hangs under the wings; only a small flush chaff / flare dispenser strip set into the
		# top of each wing near the tip, ahead of the aileron (simple, streamlined, hardly noticeable)
		for i in 6:
			for j in 2:
				M.dpx(pt, Tw, Vector3(-2.05 - j * 0.22 - i * 0.04, s * (9.6 + i * 0.34), 4.91), DARK, Vector3(0, 0, 1))
		if kit > 0:
			_wing_kit(pt, Tw, s, sweep, fly, kit)
	if not fly:
		A._gear(S, pt, T, 9.4, 0.0, 1.0, 0.4, 0.3)


## The root wing shared by W2 and W3: one straight box across the roof, r -4.4 to 4.4.
static func _root_wing(pt: Dictionary, T: Dictionary) -> void:
	var h: Array = L.rp(UH)
	L.bx(pt, T, -2.0, 2.3, -1.2, 1.2, 4.0, 4.4, h, Vector3(0.6, 0.4, 0.2))
	A._plate(pt, T, [Vector3(2.0, -4.4, 4.7), Vector3(2.0, 4.4, 4.7), Vector3(-1.8, 4.4, 4.7), Vector3(-1.8, -4.4, 4.7)], 0.32, h)
	A._team(pt, T, [Vector3(0.9, -3.8, 4.71), Vector3(0.9, -2.4, 4.71), Vector3(-0.9, -2.4, 4.71), Vector3(-0.9, -3.8, 4.71)])


## W2 three-stage telescoping wing (Makhonine MAK-10): two thinner panels nest inside the root wing and run out on
## rails, so the span more than doubles with no hinge at all.
static func gry_w2(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	gry_common(S, pt, T, fly, Vector3(10.2, 0, 1.15))
	nose_a(pt, T)
	_root_wing(pt, T)
	for s: float in [-1.0, 1.0]:
		if fly:
			A._plate(pt, T, [Vector3(1.85, s * 4.4, 4.64), Vector3(1.85, s * 6.3, 4.64), Vector3(-1.65, s * 6.3, 4.64), Vector3(-1.65, s * 4.4, 4.64)], 0.24, L.rp(UD))
			A._plate(pt, T, [Vector3(1.7, s * 6.3, 4.59), Vector3(1.5, s * 8.2, 4.59), Vector3(-1.2, s * 8.2, 4.59), Vector3(-1.5, s * 6.3, 4.59)], 0.16, h)
			for f: float in [1.2, -0.9]:   # slide rails
				M.dline(pt, T, Vector3(f, s * 4.4, 4.65), Vector3(f, s * 6.3, 4.65), STEEL_D, Vector3(0, 0, 1))
				M.dline(pt, T, Vector3(f * 0.9, s * 6.3, 4.6), Vector3(f * 0.9, s * 8.1, 4.6), STEEL_D, Vector3(0, 0, 1))
			A._haz(pt, T, Vector3(2.0, s * 4.41, 4.71), Vector3(-1.8, s * 4.41, 4.71), 8, Vector3(0, 0, 1))
			M.dpx(pt, T, Vector3(-1.0, s * 8.2, 4.5), RED if s < 0.0 else LENS, Vector3(0, s, 0))
		else:   # tip caps over the nested panels
			A._bxs(pt, T, -1.85, 2.05, s * 4.4, s * 4.55, 4.34, 4.74, L.rp(STEEL_D))
			M.dpx(pt, T, Vector3(0.0, s * 4.56, 4.55), RED if s < 0.0 else LENS, Vector3(0, s, 0))
	if not fly:
		A._gear(S, pt, T, 9.4, 0.0, 1.0, 0.4, 0.3)


## W3 Z-fold (Fairey Gannet): the middle panel hinges up at r 4.4 and the tip hinges back down beside it, so the
## folded wing is a short double panel standing on each side of the roof.
static func gry_w3(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	gry_common(S, pt, T, fly, Vector3(10.2, 0, 1.15))
	nose_a(pt, T)
	_root_wing(pt, T)
	for s: float in [-1.0, 1.0]:
		var Tm := T if fly else A._pv(T, Vector3(0.0, s * 4.4, 4.7), Vector3.ZERO, 0.0, 0.0, s * PI * 0.5)
		A._plate(pt, Tm, [Vector3(2.0, s * 4.4, 4.7), Vector3(1.8, s * 6.5, 4.7), Vector3(-1.6, s * 6.5, 4.7), Vector3(-1.8, s * 4.4, 4.7)], 0.28, h)
		A._haz(pt, T, Vector3(2.0, s * 4.4, 4.72), Vector3(-1.8, s * 4.4, 4.72), 8, Vector3(0, 0, 1))
		var To := Tm if fly else A._pv(Tm, Vector3(0.0, s * 6.5, 4.7), Vector3.ZERO, 0.0, 0.0, s * (PI - 0.06))
		A._plate(pt, To, [Vector3(1.8, s * 6.5, 4.7), Vector3(1.3, s * 8.2, 4.66), Vector3(-1.0, s * 8.2, 4.66), Vector3(-1.6, s * 6.5, 4.7)], 0.22, L.rp(UD))
		A._haz(pt, Tm, Vector3(1.8, s * 6.5, 4.72), Vector3(-1.6, s * 6.5, 4.72), 8, Vector3(0, 0, 1))
		M.dpx(pt, To, Vector3(-0.8, s * 8.2, 4.55), RED if s < 0.0 else LENS, Vector3(0, s, 0))
	if not fly:
		A._gear(S, pt, T, 9.4, 0.0, 1.0, 0.4, 0.3)


## W4 turntable wing (V-22 Osprey stow): one stiff wing on a bearing ring on the roof turns 90 degrees and lies along
## the top of the cabin. A V-tail replaces the T-tail so the wing has room to lie over the tail.
static func gry_w4(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	gry_common(S, pt, T, fly, Vector3(10.2, 0, 1.15), false, false)
	nose_a(pt, T)
	for s: float in [-1.0, 1.0]:   # V-tail
		M.prism(pt, T, [Vector3(-6.8, s * 0.4, 4.05), Vector3(-9.5, s * 0.4, 3.95), Vector3(-10.6, s * 3.0, 5.7), Vector3(-9.1, s * 3.0, 5.7)],
			Vector3(0, 0, -0.22), h)
		M.dpx(pt, T, Vector3(-10.0, s * 3.0, 5.6), RED if s < 0.0 else LENS, Vector3(0, s, 0))
	L.cylz(pt, T, 0.0, 0.0, 4.1, 5.0, 1.1, L.rp(STEEL_D), 16, {}, 1.2)
	L.ring(pt, T, 0.0, 4.75, 1.1, HAZ_Y, 16)
	var Tw := T if fly else A._pv(T, Vector3(0.0, 0.0, 5.3), Vector3.ZERO, PI * 0.5)
	A._plate(pt, Tw, [Vector3(1.8, 0.0, 5.32), Vector3(1.8, 6.6, 5.3), Vector3(1.0, 8.2, 5.26), Vector3(-0.9, 8.2, 5.26), Vector3(-1.6, 6.6, 5.3),
		Vector3(-1.6, -6.6, 5.3), Vector3(-0.9, -8.2, 5.26), Vector3(1.0, -8.2, 5.26), Vector3(1.8, -6.6, 5.3)], 0.3, h)
	A._team(pt, Tw, [Vector3(1.0, 4.6, 5.33), Vector3(1.0, 6.0, 5.33), Vector3(-0.9, 6.0, 5.33), Vector3(-0.9, 4.6, 5.33)])
	A._team(pt, Tw, [Vector3(1.0, -6.0, 5.33), Vector3(1.0, -4.6, 5.33), Vector3(-0.9, -4.6, 5.33), Vector3(-0.9, -6.0, 5.33)])
	M.dpx(pt, Tw, Vector3(0.0, -8.2, 5.15), RED, Vector3(0, -1, 0))
	M.dpx(pt, Tw, Vector3(0.0, 8.2, 5.15), LENS, Vector3(0, 1, 0))
	if not fly:
		A._gear(S, pt, T, 9.4, 0.0, 1.0, 0.4, 0.3)


## W5 closed ring wing (annular / Lee-Richards): an elliptical ring round the top of the cabin, its lower arcs joined to
## the cabin sides. Stiff, short span, nothing to fold: the same 8.8 m in the air and in the hangar.
static func gry_w5(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	gry_common(S, pt, T, fly, Vector3(10.2, 0, 1.15))
	nose_a(pt, T)
	var n := 32
	var zc := 4.3
	var ar := 4.6
	var az := 2.5
	var fc := 2.2
	for i in n:
		var t0 := TAU * i / n
		var t1 := TAU * (i + 1) / n
		var tm := (t0 + t1) * 0.5
		var pm := Vector2(ar * cos(tm), zc + az * sin(tm))
		if absf(pm.x) < 2.05 and pm.y < 4.3:
			continue
		var p0 := Vector2(ar * cos(t0), zc + az * sin(t0))
		var p1 := Vector2(ar * cos(t1), zc + az * sin(t1))
		var nl := Vector2(cos(tm) / ar, sin(tm) / az).normalized()
		var sw := 0.6 * absf(cos(tm)) - fc   # sides swept back a little
		M.prism(pt, T, [Vector3(1.6 - sw, p0.x, p0.y), Vector3(1.6 - sw, p1.x, p1.y), Vector3(-1.6 - sw, p1.x, p1.y), Vector3(-1.6 - sw, p0.x, p0.y)],
			Vector3(0, -nl.x * 0.24, -nl.y * 0.24), h)
	for s: float in [-1.0, 1.0]:
		var tt := 1.05
		var pa := Vector2(ar * cos(tt), zc + az * sin(tt))
		var pb := Vector2(ar * cos(tt + 0.35), zc + az * sin(tt + 0.35))
		A._team(pt, T, [Vector3(fc + 1.0, s * pa.x, pa.y + 0.01), Vector3(fc + 1.0, s * pb.x, pb.y + 0.01), Vector3(fc - 1.2, s * pb.x, pb.y + 0.01),
			Vector3(fc - 1.2, s * pa.x, pa.y + 0.01)])
		M.dpx(pt, T, Vector3(fc - 1.2, s * (ar + 0.02), zc), RED if s < 0.0 else LENS, Vector3(0, s, 0))
	if not fly:
		A._gear(S, pt, T, 9.4, 0.0, 1.0, 0.4, 0.3)


## W6 tandem stub wings: no main wing. Two short wings, one forward and one aft, carry the four pods on their tips; the
## pods do all the lifting in the hover and the stubs give some lift in cruise. Nothing folds.
static func gry_w6(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	gry_common(S, pt, T, fly, Vector3(10.2, 0, 1.15), true, true, 3.6, false)
	nose_a(pt, T)
	for f: float in [6.0, -4.5]:
		for s: float in [-1.0, 1.0]:
			A._plate(pt, T, [Vector3(f + 1.2, s * 1.8, 3.85), Vector3(f + 0.8, s * 2.85, 3.8), Vector3(f - 0.8, s * 2.85, 3.8), Vector3(f - 1.1, s * 1.8, 3.85)], 0.34, h)
			A._haz(pt, T, Vector3(f + 0.7, s * 2.8, 3.73), Vector3(f - 0.7, s * 2.8, 3.73), 4, Vector3(0, 0, 1))
	if not fly:
		A._gear(S, pt, T, 9.4, 0.0, 1.0, 0.4, 0.3)


# ------------------------------------------------------------------ UA-04 Seraph round 4: the W6 layout
## Seraph on the W6 layout: a 24 m wide-body ambulance cabin (16 litters, 4 crew, 6 medics, 2 security), tandem stub wings
## fore and aft with the lift units on their tips, nothing folding. Big side door that splits (top half swings up as a
## rain shelter, bottom half drops as a litter ramp), rear ramp, rescue hoist on a davit over the door, red crosses,
## small realistic tail. kind 1 Lifeline (4 big jet pods, glass bubble nose), 2 Sanctuary (6 jet pods, two decks,
## armoured nose), 3 Mercy (4 cold-air ducted fans, sharp chined nose).
## The approved UA-04 Seraph (owner 2026-12-08): S1 Lifeline with the Gryphon's tandem armoured cockpits.
static func seraph_cell(S: Array, T: Dictionary, fly: bool) -> void:
	ser_w6(S, M.sub(T, Vector3(0, 0, ALT)) if fly else T, fly, 4)


static func ser_w6(S: Array, T: Dictionary, fly: bool, kind: int) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UD)
	var hd: Array = L.rp(UD)
	var gl: Array = L.rp(GLASS)
	var cab := A._oct(2.4, 3.0, 2.3)
	M.loft(pt, T, [[-12.0, A._oct(0.6, 4.5, 0.5)], [-9.0, A._oct(1.9, 3.7, 1.8)], [-6.0, cab], [7.5, cab]], h, {"cap1": false})
	match kind:
		1:   # glass bubble nose: windscreen, side and chin windows
			M.loft(pt, T, [[7.5, cab], [9.5, A._oct(2.1, 2.8, 1.95, 0.4)], [11.2, A._oct(1.3, 2.4, 1.3, 0.45)], [12.3, A._oct(0.4, 2.1, 0.45)]], h,
				{"cap0": false, "mats": _mats([[1, [0, 6, 7, 1, 5, 2, 4]], [2, [0, 6, 7]]], gl)})
		2:   # bluff armoured nose with slit screens
			M.loft(pt, T, [[7.5, cab], [9.2, A._oct(2.3, 3.0, 2.2, 0.35)], [10.8, A._oct(1.9, 2.7, 1.6, 0.4)], [11.7, A._oct(1.2, 2.4, 0.9, 0.45)]], h,
				{"cap0": false, "mats": _mats([[1, [0, 6]]], gl)})
			for f: float in [8.0, 9.6]:
				for s: float in [-1.0, 1.0]:
					M.dline(pt, T, Vector3(f, s * 2.42, 0.9), Vector3(f, s * 2.42, 4.6), Color8(52, 56, 56), Vector3(0, s, 0))
		4:   # owner pick (round 4): S1 with the Gryphon option A cockpit, scaled 1.25x to the wider cabin
			M.loft(pt, T, [[7.5, cab], [7.7, A._oct(2.44, 3.0, 2.19)]], h, {"cap0": false, "cap1": false})
			A._x(func(S2: Array, T2: Dictionary) -> void: nose_a(M.part(S2, 1), T2), S, M.sub(T, Vector3(-1.3, 0, -0.06)), 1.25)
		3:   # sharp chined nose
			M.loft(pt, T, [[7.5, cab], [9.5, _chine8(2.0, 2.9, 1.8)], [11.5, _chine8(1.0, 2.5, 0.9)], [13.0, _chine8(0.15, 2.2, 0.12)]], h,
				{"cap0": false, "mats": _mats([[1, [7, 0, 6]], [2, [7]]], gl)})
	for s: float in [-1.0, 1.0]:
		var sn := Vector3(0, s, 0)
		var rows: Array = [1.9, 3.9] if kind == 2 else [3.5]
		for row: float in rows:   # cabin windows
			for i in 6:
				var f := -1.0 - i * 1.0
				M.dpoly(pt, T, [Vector3(f, s * 2.41, row), Vector3(f + 0.45, s * 2.41, row), Vector3(f + 0.45, s * 2.41, row + 0.42), Vector3(f, s * 2.41, row + 0.42)], GLASS, sn)
		_cross(pt, T, Vector3(-4.0 if kind == 2 else -4.2, s * 2.42, 2.3 if kind != 2 else 2.95), Vector3(0.75, 0, 0), Vector3(0, 0, 0.75), sn)
		# side door, f 1.0 to 4.2: shut in flight, split open when landed
		var d0 := Vector3(1.0, s * 2.41, 0.8)
		var d1 := Vector3(4.2, s * 2.41, 3.6)
		if fly:
			var q := [d0, Vector3(d1.x, d0.y, d0.z), d1, Vector3(d0.x, d0.y, d1.z)]
			for i in 4:
				M.dline(pt, T, q[i], q[(i + 1) % 4], DARK, sn)
			M.dline(pt, T, Vector3(1.0, s * 2.41, 2.2), Vector3(4.2, s * 2.41, 2.2), DARK, sn)
		else:
			M.dpoly(pt, T, [d0, Vector3(4.2, d0.y, 0.8), Vector3(4.2, d0.y, 3.6), Vector3(1.0, d0.y, 3.6)], Color8(34, 36, 36), sn)
			for z: float in [1.3, 2.1, 2.9]:   # litter racks inside
				M.dline(pt, T, Vector3(1.2, s * 2.415, z), Vector3(4.0, s * 2.415, z), OLIVE, sn)
			var Tu := A._pv(T, Vector3(0.0, s * 2.42, 3.6), Vector3.ZERO, 0.0, 0.0, s * 1.75)
			M.prism(pt, Tu, [Vector3(1.0, s * 2.42, 3.6), Vector3(4.2, s * 2.42, 3.6), Vector3(4.2, s * 2.42, 2.2), Vector3(1.0, s * 2.42, 2.2)], Vector3(0, -s * 0.1, 0), h)
			var Tl := A._pv(T, Vector3(0.0, s * 2.42, 0.8), Vector3.ZERO, 0.0, 0.0, -s * 2.18)
			M.prism(pt, Tl, [Vector3(1.0, s * 2.42, 0.8), Vector3(4.2, s * 2.42, 0.8), Vector3(4.2, s * 2.42, 2.2), Vector3(1.0, s * 2.42, 2.2)], Vector3(0, -s * 0.1, 0), hd)
			A._haz(pt, Tl, Vector3(1.0, s * 2.5, 2.2), Vector3(4.2, s * 2.5, 2.2), 6, sn)
		# rescue hoist on a davit over the door
		L.rod(pt, T, Vector3(2.6, s * 2.0, 5.25), Vector3(2.6, s * 3.2, 5.45), 0.07, L.rp(STEEL), 4)
		L.bx(pt, T, 2.4, 2.8, s * 3.1 - 0.15, s * 3.1 + 0.15, 5.15, 5.55, L.rp(HAZ_Y))
		M.dline(pt, T, Vector3(2.6, s * 3.15, 5.15), Vector3(2.6, s * 3.15, 4.6), DARK)
		# gear sponson
		A._bxs(pt, T, -5.6, -1.4, s * 2.3, s * 2.9, 0.5, 1.5, hd, Vector3(0.4, 0.4, 0.0))
		# lift units on stub-wing tips, fore and aft (and mid-body on Sanctuary)
		var stations: Array = [6.9, -0.8, -7.0] if kind == 2 else [6.9, -6.4]
		for f: float in stations:
			var tip := 4.6 if kind == 1 or kind == 4 else 4.3
			A._plate(pt, T, [Vector3(f + 1.1, s * 2.3, 4.6), Vector3(f + 0.8, s * (tip - 0.45), 4.55), Vector3(f - 0.8, s * (tip - 0.45), 4.55),
				Vector3(f - 1.0, s * 2.3, 4.6)], 0.34, h)
			A._haz(pt, T, Vector3(f + 0.8, s * (tip - 0.5), 4.56), Vector3(f - 0.8, s * (tip - 0.5), 4.56), 4, Vector3(0, 0, 1))
			match kind:
				1: A._pod(pt, T, Vector3(f, s * tip, 4.35), 0.78, 1.8, fly)
				4: _magpod(pt, T, Vector3(f, s * tip, 4.35), 0.78, 1.8, fly)
				2: A._pod(pt, T, Vector3(f, s * tip, 4.35), 0.6, 1.5, fly)
				3: _ringfan(pt, T, Vector3(f, s * 4.45, 4.4), 1.3, 0.9, true, fly)
		# realistic tail
		A._plate(pt, T, [Vector3(-10.6, 0.0, 7.22), Vector3(-11.3, s * 3.0, 7.22), Vector3(-11.9, s * 3.0, 7.22), Vector3(-12.05, 0.0, 7.22)], 0.14, h)
	M.prism(pt, T, [Vector3(-8.9, -0.11, 5.0), Vector3(-11.4, -0.11, 4.85), Vector3(-11.95, -0.11, 7.1), Vector3(-10.8, -0.11, 7.1)], Vector3(0, 0.22, 0), h)
	M.dpx(pt, T, Vector3(-11.3, 0.0, 7.25), RED, Vector3(0, 0, 1))
	# roof: red cross, light bar
	_cross(pt, T, Vector3(3.2, 0.0, 5.31), Vector3(1.0, 0, 0), Vector3(0, 1.0, 0), Vector3(0, 0, 1))
	L.bx(pt, T, 5.4, 5.7, -0.9, 0.9, 5.3, 5.45, L.rp(DARK))
	for k in 6:
		M.dpx(pt, T, Vector3(5.71, -0.75 + k * 0.3, 5.38), RED if k % 2 == 0 else WHITE, Vector3(1, 0, 0))
	L.cylz(pt, T, -6.4, 0.0, 5.2, 5.5, 0.34, L.rp(STEEL_D), 10, {}, 0.24)   # laser jammer
	# rear ramp
	if fly:
		for s: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(-6.3, s * 1.75, 0.75), Vector3(-9.0, s * 1.2, 2.2), DARK, Vector3(0, s, -0.3))
	else:
		M.prism(pt, T, [Vector3(-6.3, -1.6, 0.75), Vector3(-6.3, 1.6, 0.75), Vector3(-9.6, 1.6, 0.05), Vector3(-9.6, -1.6, 0.05)], Vector3(0, 0, -0.08), hd)
		A._haz(pt, T, Vector3(-9.55, -1.6, 0.1), Vector3(-9.55, 1.6, 0.1), 8, Vector3(0, 0, 1))
		for s: float in [-1.0, 1.0]:
			for f: float in [-4.8, -2.2]:
				L.wheel(S, T, f, s * 2.6, 0.48, 0.38)
		A._gear(S, pt, T, 9.6, 0.0, 1.0, 0.42, 0.32)


## Seraph lift pod (owner 2026-12-08: "the 4 jet engines for this aircraft use AIR/MAGLEV tech to hover without ANY
## flames"): no combustion at all. A rim-driven fan rides on magnetic (maglev) bearings inside the pod and is turned by
## the electromagnet coils in the casing (the glowing bands), like a rim-driven electric ducted fan. It moves only cold
## air: fan face at the intake, stator vanes in a wide exit duct, a pale see-through downwash and no flame or heat.
## Turned nose-up (exhaust down) to hover, along f to cruise.
static func _magpod(pt: Dictionary, T: Dictionary, c: Vector3, r: float, hl: float, hover: bool, thrust := false) -> void:
	var Tp := A._pv(T, c, Vector3.ZERO, 0.0, PI * 0.5 if hover else 0.0)
	L.cylf(pt, Tp, c.x - hl, c.x + hl, r, c.z, L.rp(UD), 16, {}, -1.0, c.y)
	L.cylf(pt, Tp, c.x + hl, c.x + hl + 0.16, r * 0.94, c.z, L.rp(STEEL_D), 16, {}, -1.0, c.y)   # intake lip
	var fi := Vector3(c.x + hl + 0.17, c.y, c.z)
	A._disc(pt, Tp, fi, Vector3(1, 0, 0), r * 0.8, Color8(30, 34, 38), 14)                       # fan face
	for k in 9:   # rim-driven fan blades, tips fixed to the maglev rotor ring
		var t := TAU * k / 9.0
		M.dline(pt, Tp, fi + Vector3(0.01, cos(t) * r * 0.2, sin(t) * r * 0.2), fi + Vector3(0.01, cos(t + 0.45) * r * 0.78, sin(t + 0.45) * r * 0.78), STEEL, Vector3(1, 0, 0))
	L.ring(pt, Tp, fi.x + 0.005, c.z, r * 0.8, MAG, 16, c.y)                                      # rotor ring
	A._disc(pt, Tp, fi + Vector3(0.02, 0, 0), Vector3(1, 0, 0), r * 0.18, STEEL, 8)
	for k in 3:   # electromagnet coil bands that drive the rotor
		var f := c.x + hl * 0.55 - k * hl * 0.5
		L.ring(pt, Tp, f, c.z, r * 1.005, MAG if hover else MAG_D, 18, c.y)
		L.ring(pt, Tp, f - 0.08, c.z, r * 1.005, MAG_D, 18, c.y)
	L.cylf(pt, Tp, c.x - hl - 0.25, c.x - hl, r * 0.96, c.z, L.rp(STEEL_D), 16, {}, r, c.y)       # wide exit duct, no nozzle
	var fo := Vector3(c.x - hl - 0.26, c.y, c.z)
	A._disc(pt, Tp, fo, Vector3(-1, 0, 0), r * 0.86, Color8(44, 48, 52), 14)
	for k in 6:   # stator vanes
		var t := TAU * k / 6.0
		M.dline(pt, Tp, fo + Vector3(-0.01, 0, 0), fo + Vector3(-0.01, cos(t) * r * 0.86, sin(t) * r * 0.86), STEEL_D, Vector3(-1, 0, 0))
	if hover or thrust:   # cold air only: pale, see-through, no flame
		_downwash(pt, Tp, fo, Vector3(-1, 0, 0), r * 0.85, 2.2)


## Gryphon under-wing kit, drawn in the wing's pose Tw for side s. Every store hangs on a pylon that swivels against the
## wing sweep (like the F-14 / Tornado pivoting pylons) so it keeps pointing forward, drops down out of the wing when
## needed, and retracts flush into a blister in the wing when stowed. kit 1 dual compact maglev engines (yoke-mounted,
## vertical to lift), kit 2 twin missile tubes + chaff / flare pod, kit 3 dual engines inboard + missiles + chaff outboard.
static func _wing_kit(pt: Dictionary, Tw: Dictionary, s: float, sweep: float, fly: bool, kit: int) -> void:
	var hd: Array = L.rp(UD)
	var st: Array = []   # [span y, type] type 0 engine, 1 missiles, 2 chaff
	match kit:
		1: st = [[5.6, 0], [8.4, 0]]
		2: st = [[7.0, 1], [10.6, 2]]
		3: st = [[5.2, 0], [7.4, 0], [9.6, 1], [11.7, 2]]
	for e in st:
		var y: float = e[0]
		var k := (y - 2.8) / 9.8
		var fm := ((1.4 - 3.4 * k) + (-2.2 - 1.6 * k)) * 0.5
		var zb := 5.0 - 0.12 * k - 0.26
		var Ts := A._pv(Tw, Vector3(fm, s * y, zb), Vector3.ZERO, -s * 1.35 * sweep)
		var ry := s * y
		if not fly:   # retracted flush into a wing blister
			var hl := 1.1 if int(e[1]) != 2 else 0.7
			A._bxs(pt, Ts, fm - hl, fm + hl, ry - 0.36, ry + 0.36, zb - 0.16, zb, hd, Vector3(0.3, 0.3, 0.1))
			M.dline(pt, Ts, Vector3(fm - hl + 0.3, ry, zb - 0.17), Vector3(fm + hl - 0.3, ry, zb - 0.17), DARK, Vector3(0, 0, -1))
			continue
		match int(e[1]):
			0:   # owner 2026-12-08: compact maglev engine facing BACK (intake forward, cold air out the rear) for cruise
				# thrust, hung on a pylon blade under the wing
				var c := Vector3(fm + 0.3, ry, zb - 0.72)
				L.bx(pt, Ts, fm - 0.5, fm + 0.8, ry - 0.08, ry + 0.08, c.z + 0.3, zb, hd, Vector3(0.3, 0.0, 0.0))
				_magpod(pt, Ts, c, 0.44, 0.95, false, true)
			1:   # twin missile tubes dropped on two arms
				var zc := zb - 1.05
				for q: float in [-1.0, 1.0]:
					L.rod(pt, Ts, Vector3(fm + q * 0.8, ry, zb), Vector3(fm + q * 0.8, ry, zc + 0.25), 0.08, L.rp(STEEL_D), 4)
				L.bx(pt, Ts, fm - 1.3, fm + 1.3, ry - 0.62, ry + 0.62, zc + 0.22, zc + 0.36, hd)
				for q: float in [-1.0, 1.0]:
					var rc := ry + q * 0.31
					L.cylf(pt, Ts, fm - 1.6, fm + 1.7, 0.28, zc, hd, 12, {}, -1.0, rc)
					L.ring(pt, Ts, fm + 1.2, zc, 0.285, HAZ_Y, 12, rc)
					A._disc(pt, Ts, Vector3(fm + 1.71, rc, zc), Vector3(1, 0, 0), 0.22, DARK, 10)
					L.cylf(pt, Ts, fm + 1.5, fm + 1.95, 0.12, zc, L.rp(WHITE), 8, {}, 0.02, rc)   # missile nose showing
			2:   # chaff / flare dispenser pod, a trail of flares behind it in flight
				L.rod(pt, Ts, Vector3(fm, ry, zb), Vector3(fm, ry, zb - 0.4), 0.08, L.rp(STEEL_D), 4)
				L.cylf(pt, Ts, fm - 1.1, fm + 1.1, 0.34, zb - 0.75, hd, 12, {}, 0.16, ry)
				L.ring(pt, Ts, fm + 0.6, zb - 0.75, 0.345, HAZ_Y, 12, ry)
				for i in 5:
					for j in 3:
						M.dpx(pt, Ts, Vector3(fm - 0.7 + i * 0.25, ry + s * 0.345, zb - 0.95 + j * 0.15), DARK, Vector3(0, s, 0))
				for i in 4:
					M.dpx(pt, Ts, Vector3(fm - 1.8 - i * 0.9, ry + s * 0.1 * i, zb - 1.0 - i * 0.45), AMBER if i % 2 == 0 else WHITE)
