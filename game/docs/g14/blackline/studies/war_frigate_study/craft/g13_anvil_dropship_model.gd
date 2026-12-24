extends RefCounted
## ANVIL DROPSHIP (official name, owner 2026-12-09; proposal): Human A heavy forward-deploy dropship. Metre-scale model on the project mesh kit
## (x forward, y right, z up, origin on the ground under the spine centre). Design proposal for the owner's review:
## nothing here is wired into the game.
##
## Owner changes (2026-12-09, round 3): official name Anvil Dropship; no ball turrets under the cabin or nose; one
## 57 mm ball turret on each rear wing facing aft; pop-out 6-tube roof missile bay (360-degree launcher, air-to-air,
## hidden until needed, drops back down to reload). Round 2: body 25% wider; missile pods under the front wings facing forward; wings shortened so
## the engines sit close to the body; engines are rocket thrusters in the same round housings (no fans or blades, so
## units under the craft are safe), Star Wars gunship style.
## Owner brief (2026-12-09 interview): rotorless; four large corner engines in the QRF Insert VTOL family blended with
## a Halo-style heavy gunship body; carries ONE vehicle up to the heaviest Human A vehicle plus a 4-man squad; holds
## the vehicle Clone Wars style (spine above, clamp arms hugging the hull) together with a Pelican-style belly clamp
## pulling it snug; heavy gunship armament (ball turrets, missiles) with flares; low-hover drop: the clamps open and
## the vehicle falls the last metre or two; the squad leaves by the sliding side doors (fast rope in a hover).
##
## refs (real machines the parts are drawn after):
##   Sikorsky CH-54 Tarhe "Skycrane": a spine with no cargo hold, the load clamped under it -
##     https://en.wikipedia.org/wiki/Sikorsky_CH-54_Tarhe
##   Bell X-22A: four ducted fans at the corners, each duct tilting from hover to cruise -
##     https://en.wikipedia.org/wiki/Bell_X-22
##   Bell V-280 Valor (the QRF Insert VTOL's model): nacelle and pylon shapes, sliding side door -
##     https://en.wikipedia.org/wiki/Bell_V-280_Valor
##   Mil Mi-24: armed transport with a small troop cabin and a chin turret -
##     https://en.wikipedia.org/wiki/Mil_Mi-24
##
## Pose `a` (all optional):
##   cargo "mech" (default: Heavy Battle Mech, gun traversed aft), "tank" (Hunter Tank) or "" (empty)
##   zs    spine underside height above the ground (m)       tz    carried vehicle's ground-contact height (m)
##   rel   clamp opening 0..1                                  move  thruster tilt 0..1 (cruise)
##   doors side doors open with a trooper in each              rope  fast ropes with the squad on them
##   fire  nose + rear turrets and a front-pod missile firing  rg    rear turrets turned off the aft line (radians)   flare flares out behind the tail
##   dmg   1 damaged (scorch, holes, a torn panel, smoke) / 2 critical (front-left thruster out, fire, heavy smoke)
##   smoke smoke grenades fired from the spine dischargers, screen round the drop zone
##   lights belly floodlights on (night drop): light cones and pools on the ground
##   ship  1 or 2: which Anvil (nose art and tail code); cargo "wreck" = recovery of a knocked-out vehicle
##   hide_cargo  clamp geometry of `cargo` without drawing the vehicle (game frames)   chains  recovery chains + beacon
##   plume thrust-plume length (ANIM12 flicker)   gun_rec / gun_flash  turret recoil and flash per ANIM12 fire frame
##   aa    roof missile bay raised 0..1   aa_fire  missiles away   mrot  roof launcher heading (radians)
##   legs  landed: gear down, thrusters cold                   dust  dust ring where the vehicle lands
##   gear  landing gear 1 = down .. 0 = folded into the hull (doors shut); defaults to 1 when legs, else 0
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const AR = preload("res://tools/art/g12_rb_armor_models.gd")
const J = preload("g13_juggernaut_model.gd")

const CGH := Color8(100, 108, 98)     # Counter-Ghost hull: Human A grey-green
const CGD := Color8(72, 78, 76)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const DARK := Color8(44, 46, 48)
const HOLE := Color8(24, 26, 26)
const HAZ := Color8(214, 168, 58)
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const WHITE := Color8(226, 226, 216)
const RED := Color8(196, 52, 48)
const GLASS := Color8(70, 120, 140)
const TEAMG := Color8(152, 152, 152)
const DUST := Color(0.62, 0.55, 0.40, 0.38)
const SMOKE := Color(0.86, 0.86, 0.82, 0.45)
const JET := Color8(150, 214, 255)                  # thruster glow
const PLUME := Color(0.62, 0.84, 1.0, 0.55)         # short thrust plume

const ALT := 3.2         # the carried vehicle flies at the standard 3.2 m drawing altitude
## Clamp geometry per load. hang: spine underside to the load's ground-contact line; pads: jack-post f positions and
## depth; arms: f positions, how far out they swing, and where the hooks close (depth, half-width). The arms telescope,
## so one lifter grips a 2 m tank hull or the 3.8 m-high body of the four-legged Heavy Battle Mech (the heaviest
## Human A vehicle), the way the Clone Wars gunship carries a walker by its body with the legs hanging.
const LOAD := {
	"tank": {"hang": 2.5, "pads": [-2.05, 2.05], "pad_z": -1.18, "arms": [-1.85, 1.85], "out": 1.85, "grip_z": -2.05, "grip_r": 1.22},
	"wreck": {"hang": 2.5, "pads": [-2.05, 2.05], "pad_z": -1.18, "arms": [-1.85, 1.85], "out": 1.85, "grip_z": -2.05, "grip_r": 1.22},
	## The Juggernaut (owner 2026-12-10: the Anvil hugs it as close to its hull as it can). Crouched, its belly is at
	## 2.2 m and its folded turret top at ~5.2 m: the clamp plate sits just clear of it, one jack pad presses the turret
	## roof between the CIWS and the commander's sight, and the arms reach down between the leg hips to hook under the
	## belly edge.
	"mech": {"hang": 5.6, "pads": [-0.5], "pad_z": -1.05, "arms": [-0.72, 0.72], "out": 2.1, "grip_z": -3.38, "grip_r": 1.42},
}
const ENG := [[4.6, 1.0], [4.6, -1.0], [-4.9, 1.0], [-4.9, -1.0]]   # corner engines: [f, side]
const ER := 4.15         # engine centre, metres out from the centre line (tucked in close to the body)


static func f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


static func anvil(S: Array, T: Dictionary, a := {}) -> void:
	var ck := String(a.get("cargo", "mech"))
	var g: Dictionary = LOAD.get(ck, LOAD.tank)
	var zs := f(a, "zs", ALT + float(g.hang) if ck != "" else ALT + 2.5)
	var Tl := M.sub(T, Vector3(0, 0, zs))
	if ck != "" and f(a, "hide_cargo") > 0.0:   # game frames: the carried vehicle is its own unit, drawn by the game
		if f(a, "chains") > 0.0:
			_recovery(S, Tl, -float(g.hang))
		if f(a, "dust") > 0.0:   # the dust ring where the released vehicle lands
			_dust(S, T)
	elif ck != "":
		var tz := f(a, "tz", zs - float(g.hang))
		if ck == "tank":
			AR.hunter_tank(S, M.sub(T, Vector3(0.1, 0, tz)), {})
		elif ck == "wreck":   # recovery: a knocked-out friendly tank, chained under the clamps, still smoking
			AR.hunter_tank(S, M.sub(T, Vector3(0.1, 0, tz)), {"damaged": 1.0})
			_recovery(S, Tl, tz - zs)
		else:
			J.juggernaut(S, M.sub(T, Vector3(0, 0, tz)), {"crouch": 1.0, "no_prop": 1.0})
		if f(a, "dust") > 0.0:
			_dust(S, T)
	_body(S, Tl, a)
	_detail(S, Tl, a)
	_markings(S, Tl, int(f(a, "ship", 1.0)))
	_dischargers(S, Tl, a, zs)
	_floods(S, Tl, a, zs)
	_bay(S, Tl, a)
	_clamps(S, Tl, a, g)
	_engines(S, Tl, a)
	_arms(S, Tl, a, g)
	var gd := _gear_down(a)
	if gd > 0.0:
		_legs(S, Tl, zs, gd)
	if f(a, "doors") > 0.0 or f(a, "rope") > 0.0:
		_squad(S, Tl, a, zs)
	if f(a, "flare") > 0.0:
		_flares(S, Tl)
	if f(a, "dmg") > 0.0:
		_damage(S, Tl, a)


# ------------------------------------------------------------------ hull: cabin + cockpit, spine, tail
static func _body(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	var dk: Array = L.rp(CGD)
	# forward pod: 4-man cabin and the two-seat cockpit, slab-sided like a heavy gunship
	M.loft(pt, T, [[2.9, V._ell(1.69, 0.55, 1.35)], [3.4, V._ell(1.94, 0.45, 1.6)], [6.5, V._ell(2, 0.35, 1.65)],
		[7.9, V._ell(1.69, 0.15, 1.35)], [9.0, V._ell(1.06, -0.05, 0.85)], [9.6, V._ell(0.38, -0.15, 0.32)]], sk)
	_cockpit(pt, T)
	for s: float in [-1.0, 1.0]:
		if f(a, "doors") > 0.0 or f(a, "rope") > 0.0:   # sliding gunship door, open: dark doorway, leaf slid aft
			M.dpoly(pt, T, [Vector3(4.2, s * 2.03, -0.85), Vector3(6.0, s * 2.03, -0.85), Vector3(6.0, s * 2, 1.25), Vector3(4.2, s * 2, 1.25)], HOLE,
				Vector3(0, s, 0.1))
			M.dpoly(pt, T, [Vector3(2.5, s * 1.98, -0.8), Vector3(4.2, s * 2.07, -0.8), Vector3(4.2, s * 2.05, 1.2), Vector3(2.5, s * 1.94, 1.2)], CGD,
				Vector3(0, s, 0.1))
		else:   # door closed: seams and a window
			for e: Array in [[4.2, 4.2], [6.0, 6.0]]:
				M.dline(pt, T, Vector3(e[0], s * 2.04, -0.8), Vector3(e[1], s * 2.03, 1.2), DARK, Vector3(0, s, 0))
			M.dpoly(pt, T, [Vector3(4.7, s * 2.05, 0.55), Vector3(5.5, s * 2.05, 0.55), Vector3(5.5, s * 2.04, 0.95), Vector3(4.7, s * 2.04, 0.95)], GLASS,
				Vector3(0, s, 0.1))
	M.dpoly(pt, T, [Vector3(4.0, -0.62, 2.02), Vector3(6.4, -0.62, 2.0), Vector3(6.4, 0.62, 2.0), Vector3(4.0, 0.62, 2.02)], TEAMG, Vector3(0, 0, 1), true)
	# spine: the load-bearing keel over the cargo, with a dorsal ridge
	L.bx(pt, T, -6.4, 3.3, -1.44, 1.44, 0.0, 1.55, sk, Vector3(0.25, 0.35, 0.28))
	L.bx(pt, T, -1.9, 2.6, -0.62, 0.62, 1.5, 1.95, dk, Vector3(0.3, 0.3, 0.12))
	M.dpoly(pt, T, [Vector3(-1.2, -0.45, 1.97), Vector3(1.8, -0.45, 1.97), Vector3(1.8, 0.45, 1.97), Vector3(-1.2, 0.45, 1.97)], TEAMG, Vector3(0, 0, 1), true)
	for i in 6:   # intake louvres on the ridge
		M.dline(pt, T, Vector3(-1.75 + i * 0.12, -0.56, 1.96), Vector3(-1.75 + i * 0.12, 0.56, 1.96), DARK, Vector3(0, 0, 1))
	M.dpx(pt, T, Vector3(0.0, 0, 2.0), RED, Vector3(0, 0, 1))   # anti-collision beacon
	for s: float in [-1.0, 1.0]:   # cargo floodlights under the spine edge
		for k: float in [-2.6, 2.4]:
			M.dpx(pt, T, Vector3(k, s * 1.4, 0.05), HOT, Vector3(0, s, -0.6))
		M.dline(pt, T, Vector3(-6.2, s * 1.45, 0.75), Vector3(3.2, s * 1.45, 0.75), CGD, Vector3(0, s, 0))   # panel seam
	M.dpoly(pt, T, [Vector3(-3.9, 1.45, 0.45), Vector3(-3.1, 1.45, 0.45), Vector3(-3.1, 1.45, 1.05), Vector3(-3.9, 1.45, 1.05)], HAZ, Vector3(0, 1, 0))   # fuel port
	M.dpoly(pt, T, [Vector3(-3.75, 1.46, 0.58), Vector3(-3.25, 1.46, 0.58), Vector3(-3.25, 1.46, 0.92), Vector3(-3.75, 1.46, 0.92)], DARK, Vector3(0, 1, 0))
	# tail boom rising to twin canted fins
	M.loft(pt, T, [[-6.3, V._ell(1.25, 0.8, 0.72)], [-8.6, V._ell(0.78, 1.35, 0.5)], [-10.3, V._ell(0.33, 1.75, 0.26)]], sk)
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(-8.6, s * 0.38, 1.7), Vector3(-10.0, s * 0.38, 1.8), Vector3(-10.9, s * 1.88, 3.6), Vector3(-10.0, s * 1.88, 3.6)],
			Vector3(0, 0, 0.14), sk)
		M.dpoly(pt, T, [Vector3(-9.95, s * 1.38, 3.05), Vector3(-10.55, s * 1.38, 3.1), Vector3(-10.8, s * 1.77, 3.5), Vector3(-10.2, s * 1.77, 3.5)], TEAMG,
			Vector3(0, s, 0.3), true)
		L.bx(pt, T, -8.4, -7.6, s * 0.69 - 0.18, s * 0.69 + 0.18, 0.75, 1.15, dk)   # flare dispenser
		for j in 3:
			M.dpx(pt, T, Vector3(-8.2 + j * 0.22, s * 0.93, 0.85), HOLE, Vector3(0, s, -0.4))


# ------------------------------------------------------------------ full-hull detail pass
## Owner 2026-12-09: "the same level of detail as the cockpit across the entire dropship". Everything here sits on a
## real surface: panel seams with rivet rows, access hatches with latches, intake and exhaust louvres, blade and whip
## antennas, pitot probes, formation-light strips, landing lights, stencil marks, the cabin door frame with handhold and
## step, scuffed walk lanes, rudder hinges, exhaust staining, hydraulic lines.
const SEAM := Color8(62, 68, 66)
const RIVET := Color8(128, 136, 126)
const STENCIL := Color8(206, 206, 194)
const FORM := Color8(150, 236, 170)   # formation-light strips (dim green)
const STAIN := Color8(70, 74, 70)


## A point on the spine's sloped side face at height z (the box is 2.88 m wide at the base, 2.32 m across the top).
static func _sp(fx: float, z: float, s: float, out := 0.02) -> Vector3:
	return Vector3(fx, s * (1.44 - 0.28 * z / 1.55 + out), z)


## A point on the cabin pod's vertical side facet (octagon side at 22.5 deg either way of horizontal).
static func _pod(fx: float, z: float, s: float, out := 0.02) -> Vector3:
	var secs := [[2.9, 1.69], [3.4, 1.94], [6.5, 2.0], [7.9, 1.69], [9.0, 1.06]]
	var rw := 1.94
	for i in secs.size() - 1:
		var a0: Array = secs[i]
		var a1: Array = secs[i + 1]
		if fx >= float(a0[0]) and fx <= float(a1[0]):
			rw = lerpf(float(a0[1]), float(a1[1]), (fx - float(a0[0])) / (float(a1[0]) - float(a0[0])))
	return Vector3(fx, s * (cos(deg_to_rad(22.5)) * rw + out), z)


static func _rivets(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, n: int, nl: Vector3) -> void:
	for i in n:
		M.dpx(pt, T, a.lerp(b, (i + 0.5) / n), RIVET, nl)


static func _hatch(pt: Dictionary, T: Dictionary, c: Array, nl: Vector3) -> void:   # c = 4 corners
	for i in 4:
		M.dline(pt, T, c[i], c[(i + 1) % 4], SEAM, nl)
	M.dpx(pt, T, (c[1] as Vector3).lerp(c[2], 0.5), RIVET, nl)   # latch


static func _detail(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1.02)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.18)
		# -- spine side: frame seams with rivet rows, a stringer line, hatches, louvres, stencils
		for fx: float in [-6.0, -4.9, -3.6, -2.4, -1.1, 0.2, 1.5, 2.8]:
			M.dline(pt, T, _sp(fx, 0.08, s), _sp(fx, 1.48, s), SEAM, nl)
			_rivets(pt, T, _sp(fx + 0.06, 0.12, s), _sp(fx + 0.06, 1.44, s), 6, nl)
		M.dline(pt, T, _sp(-6.2, 1.12, s), _sp(3.2, 1.12, s), SEAM, nl)   # upper stringer
		_rivets(pt, T, _sp(-6.1, 1.17, s), _sp(3.1, 1.17, s), 30, nl)
		_hatch(pt, T, [_sp(-0.9, 0.95, s), _sp(0.0, 0.95, s), _sp(0.0, 0.3, s), _sp(-0.9, 0.3, s)], nl)   # avionics bay
		_hatch(pt, T, [_sp(1.7, 0.9, s), _sp(2.5, 0.9, s), _sp(2.5, 0.35, s), _sp(1.7, 0.35, s)], nl)
		for i in 6:   # engine-bay louvres either side of the rear stub wing
			M.dline(pt, T, _sp(-6.0 + i * 0.13, 0.35, s, 0.03), _sp(-6.0 + i * 0.13, 0.85, s, 0.03), DARK, nl)
			M.dline(pt, T, _sp(-3.95 + i * 0.13, 0.35, s, 0.03), _sp(-3.95 + i * 0.13, 0.85, s, 0.03), DARK, nl)
		M.dline(pt, T, _sp(-5.4, 0.3, s, 0.03), _sp(-6.3, 0.15, s, 0.03), STAIN, nl)   # exhaust staining aft of the louvres
		M.dline(pt, T, _sp(-3.35, 0.3, s, 0.03), _sp(-4.0, 0.12, s, 0.03), STAIN, nl)
		for i in 3:   # "NO STEP" / lift-point stencils
			M.dline(pt, T, _sp(-2.2 + i * 0.12, 1.32, s, 0.03), _sp(-2.12 + i * 0.12, 1.32, s, 0.03), STENCIL, nl)
		M.dpx(pt, T, _sp(-1.6, 0.2, s, 0.03), STENCIL, nl)   # jacking point mark
		M.dline(pt, T, _sp(-5.6, 1.4, s, 0.03), _sp(-4.6, 1.4, s, 0.03), FORM, nl)   # formation-light strips
		M.dline(pt, T, _sp(0.6, 1.4, s, 0.03), _sp(1.6, 1.4, s, 0.03), FORM, nl)
		# -- cabin pod side: ring seams, door frame, handhold, step, unit number, formation light, landing light
		for fx: float in [3.4, 6.5]:
			M.dline(pt, T, _pod(fx, -0.95, s), _pod(fx, 1.45, s), SEAM, nl)
			_rivets(pt, T, _pod(fx + 0.06, -0.9, s), _pod(fx + 0.06, 1.4, s), 8, nl)
		M.dline(pt, T, _pod(2.95, 1.5, s), _pod(7.6, 1.5, s), SEAM, nl)   # top longeron
		_rivets(pt, T, _pod(3.0, 1.54, s), _pod(7.5, 1.54, s), 16, nl)
		var door_open := f(a, "doors") > 0.0 or f(a, "rope") > 0.0
		for e: Array in [[4.12, -0.92, 4.12, 1.32], [6.08, -0.92, 6.08, 1.32], [4.12, 1.32, 6.08, 1.32]]:   # door frame
			M.dline(pt, T, _pod(e[0], e[1], s, 0.06), _pod(e[2], e[3], s, 0.06), DARK, nl)
		M.dline(pt, T, _pod(4.0, 1.42, s, 0.08), _pod(6.2, 1.42, s, 0.08), STEEL_D, nl)   # door rail
		if not door_open:
			L.rod(pt, T, _pod(5.75, 0.2, s, 0.1), _pod(5.75, 0.7, s, 0.1), 0.03, L.rp(STEEL), 3)   # handle
		L.bx(pt, T, 4.3, 5.9, minf(s * 1.74, s * 1.98), maxf(s * 1.74, s * 1.98), -1.25, -1.12, L.rp(STEEL_D))   # boarding step
		L.rod(pt, T, _pod(3.95, -0.4, s, 0.12), _pod(3.95, 0.9, s, 0.12), 0.03, L.rp(HAZ), 3)   # grab handle by the door
		for i in 3:   # unit number block aft of the cockpit glazing
			M.dline(pt, T, _pod(6.7 + i * 0.16, 0.25, s, 0.03), _pod(6.7 + i * 0.16, 0.55, s, 0.03), STENCIL, nl)
		M.dline(pt, T, _pod(3.6, 1.2, s, 0.03), _pod(4.0, 1.2, s, 0.03), FORM, nl)
		M.dpx(pt, T, Vector3(7.4, s * 0.9, -1.15), HOT, Vector3(0, s * 0.3, -1))   # landing light under the nose
		# -- stub-wing root fairings and the clamp-arm hydraulic lines
		for fe: float in [4.6, -4.9]:
			var r0 := 1.7 if fe > 0.0 else 1.42
			_rivets(pt, T, Vector3(fe - 0.5, s * (r0 + 0.1), 1.25), Vector3(fe + 0.5, s * (r0 + 0.1), 1.25), 6, Vector3(0, 0, 1))
		M.dline(pt, T, _sp(-2.4, 0.06, s, 0.04), _sp(2.4, 0.06, s, 0.04), Color8(34, 34, 34), nl)   # hydraulic run to the clamps
		# -- tail: rudder hinge lines, tip lights, whip antenna
		M.dline(pt, T, Vector3(-10.0, s * 0.45, 1.85), Vector3(-10.75, s * 1.85, 3.55), SEAM, Vector3(0, s, 0.3))
		M.dpx(pt, T, Vector3(-10.85, s * 1.87, 3.62), RED if s < 0.0 else Color8(90, 200, 110), Vector3(0, s, 0.3))
	# -- top: spine seams, walk lane with scuffing, blade antennas, whip antenna, pitot probes, beacon guard
	var up := Vector3(0, 0, 1)
	for fx: float in [-5.7, -2.1, 2.9]:
		M.dline(pt, T, Vector3(fx, -1.13, 1.57), Vector3(fx, 1.13, 1.57), SEAM, up)
		_rivets(pt, T, Vector3(fx + 0.06, -1.1, 1.57), Vector3(fx + 0.06, 1.1, 1.57), 10, up)
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-6.0, s * 1.0, 1.57), Vector3(3.0, s * 1.0, 1.57), Color8(84, 90, 84), up)   # walk-lane edge
	for i in 7:   # scuffs along the walk lane
		M.dpx(pt, T, Vector3(-5.2 + i * 1.2, 0.85 - (i % 2) * 1.7, 1.57), Color8(118, 124, 114), up)
	L.beam(pt, T, Vector3(0.9, 0.0, 1.95), Vector3(1.25, 0.0, 2.35), 0.05, 0.22, L.rp(DARK))   # blade antennas
	L.beam(pt, T, Vector3(-5.3, 0.35, 1.55), Vector3(-5.05, 0.35, 1.9), 0.05, 0.18, L.rp(DARK))
	L.rod(pt, T, Vector3(-8.9, 0.0, 1.85), Vector3(-9.6, 0.0, 3.0), 0.02, L.rp(DARK), 3)   # whip antenna on the boom
	L.cylz(pt, T, -7.2, 0.0, 1.5, 1.7, 0.16, L.rp(DARK), 8, {}, 0.08)   # satcom dome
	for s: float in [-1.0, 1.0]:   # pitot probes either side of the nose
		L.rod(pt, T, Vector3(9.0, s * 0.55, -0.05), Vector3(9.7, s * 0.55, -0.08), 0.025, L.rp(STEEL), 3)
	for s: float in [-1.0, 1.0]:   # nose seams and the radome joint
		M.dline(pt, T, _oct(9.0, 1.08, -0.05, 0.87, 22.5 if s > 0.0 else 157.5), _oct(9.0, 1.08, -0.05, 0.87, -22.5 if s > 0.0 else 202.5), SEAM, Vector3(1, s, 0))
	# -- gear stowed: flush clamshell doors over each bay
	if _gear_down(a) <= 0.0:
		for e: Array in GEAR:
			_bay_doors(pt, T, e, 0.0)
	# -- belly: drain masts, belly light, under-spine hardpoints
	for fx: float in [-5.2, 2.9]:
		L.rod(pt, T, Vector3(fx, 0.0, 0.0), Vector3(fx - 0.15, 0.0, -0.3), 0.03, L.rp(DARK), 3)
	M.dpx(pt, T, Vector3(-4.0, 0.0, -0.02), RED, Vector3(0, 0, -1))


## Detail on one thruster housing (in the housing's own tilting pose): a bolt ring round the rim, vertical stiffening
## ribs on the outer wall, a heat-darkened band above the nozzle, an access panel and a warning chevron.
static func _housing_detail(pt: Dictionary, Te: Dictionary, c: Vector3, s: float) -> void:
	for i in 24:   # rim bolt ring
		var an := TAU * i / 24.0
		M.dpx(pt, Te, Vector3(c.x + cos(an) * 1.42, c.y + sin(an) * 1.42, 1.56), RIVET, Vector3(0, 0, 1))
	for i in 12:   # stiffening ribs
		var an := TAU * (i + 0.5) / 12.0
		var n := Vector3(cos(an), sin(an), 0)
		M.dline(pt, Te, Vector3(c.x, c.y, 0.45) + n * 1.52, Vector3(c.x, c.y, 1.45) + n * 1.52, SEAM, n)
	for i in 16:   # heat-darkened band above the nozzle
		var a0 := TAU * i / 16.0
		var a1 := TAU * (i + 1) / 16.0
		M.dline(pt, Te, Vector3(c.x + cos(a0) * 1.51, c.y + sin(a0) * 1.51, 0.42), Vector3(c.x + cos(a1) * 1.51, c.y + sin(a1) * 1.51, 0.42),
			Color8(58, 56, 52), Vector3(cos(a0), sin(a0), -0.3))
	var o := Vector3(0, s, 0)
	var p0 := Vector3(c.x - 0.4, c.y + s * 1.52, 1.25)
	_hatch(pt, Te, [p0, p0 + Vector3(0.8, 0, 0), p0 + Vector3(0.8, 0, -0.5), p0 + Vector3(0, 0, -0.5)], o)   # access panel
	M.dpoly(pt, Te, [Vector3(c.x + 0.55, c.y + s * 1.53, 0.7), Vector3(c.x + 0.85, c.y + s * 1.53, 0.85), Vector3(c.x + 0.55, c.y + s * 1.53, 1.0)], HAZ, o)   # warning chevron


# ------------------------------------------------------------------ squadron markings and nose art
## Both ships: the squadron badge (a white anvil struck by an orange lightning bolt) on the spine sides and the ship
## number under the cockpit glazing. Tail code: one white band across each fin for Anvil 1, two for Anvil 2.
## Nose art: Anvil 1 has a shark mouth on the nose sides; Anvil 2 a yellow-and-black chequer band round the nose.
static func _markings(S: Array, T: Dictionary, ship: int) -> void:
	var pt := M.part(S, 1.03)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.18)
		var b := func(fx: float, z: float) -> Vector3: return _sp(fx, z, s, 0.035)
		M.dpoly(pt, T, [b.call(-2.3, 0.95), b.call(-1.45, 0.95), b.call(-1.45, 0.82), b.call(-1.7, 0.78), b.call(-1.75, 0.6), b.call(-1.55, 0.5),
			b.call(-2.2, 0.5), b.call(-2.0, 0.6), b.call(-1.95, 0.78), b.call(-2.3, 0.82)], WHITE, nl)   # anvil
		var lb := [b.call(-1.6, 1.1), b.call(-1.9, 0.78), b.call(-1.75, 0.76), b.call(-2.05, 0.42)]
		for i in 3:
			M.dline(pt, T, lb[i], lb[i + 1], ORANGE, nl)   # lightning
		_digit(pt, T, ship, func(u: float, v: float) -> Vector3: return _pod(6.65 + u * 0.32, -0.62 + v * 0.55, s, 0.04), nl)
		var lead0 := Vector3(-8.6, s * 0.38, 1.84)   # tail code bands across the fin (on its upper face)
		var lead1 := Vector3(-10.0, s * 1.88, 3.74)
		var trail0 := Vector3(-10.0, s * 0.38, 1.94)
		var trail1 := Vector3(-10.9, s * 1.88, 3.74)
		for k in ship:
			var t0 := 0.5 + k * 0.14
			var t1 := t0 + 0.07
			M.dpoly(pt, T, [lead0.lerp(lead1, t0), trail0.lerp(trail1, t0), trail0.lerp(trail1, t1), lead0.lerp(lead1, t1)], WHITE, Vector3(0, -s * 0.6, 0.8))
		if ship == 1:   # shark mouth on the nose side facet
			var m := func(fx: float, z: float) -> Vector3: return _pod(fx, z, s, 0.05)
			M.dpoly(pt, T, [m.call(8.1, -0.05), m.call(8.95, 0.05), m.call(8.95, -0.3), m.call(8.1, -0.25)], Color8(120, 30, 30), nl)   # mouth
			for i in 5:   # teeth
				var fx := 8.15 + i * 0.16
				M.dpoly(pt, T, [m.call(fx, -0.05 + i * 0.02), m.call(fx + 0.12, -0.04 + i * 0.02), m.call(fx + 0.06, -0.14 + i * 0.02)], WHITE, nl)
				M.dpoly(pt, T, [m.call(fx, -0.25 + i * 0.01), m.call(fx + 0.12, -0.24 + i * 0.01), m.call(fx + 0.06, -0.15 + i * 0.01)], WHITE, nl)
			M.dpx(pt, T, m.call(8.25, 0.25), WHITE, nl)   # eye
			M.dpx(pt, T, m.call(8.27, 0.25), Color8(20, 20, 20), nl)
	if ship == 2:   # chequer band round the nose, between the windscreen and the tip
		for i in 8:
			for j in 2:
				var a0 := 22.5 + 45.0 * i
				var a1 := a0 + 45.0
				var f0 := 9.05 + j * 0.2
				var f1 := f0 + 0.2
				var ra := lerpf(1.06, 0.38, (f0 - 9.0) / 0.6)
				var rb := lerpf(1.06, 0.38, (f1 - 9.0) / 0.6)
				var za := lerpf(-0.05, -0.15, (f0 - 9.0) / 0.6)
				var zb := lerpf(-0.05, -0.15, (f1 - 9.0) / 0.6)
				var ha := lerpf(0.85, 0.32, (f0 - 9.0) / 0.6)
				var hb := lerpf(0.85, 0.32, (f1 - 9.0) / 0.6)
				var q := [_oct(f0, ra * 1.02, za, ha * 1.02, a0), _oct(f1, rb * 1.02, zb, hb * 1.02, a0), _oct(f1, rb * 1.02, zb, hb * 1.02, a1), _oct(f0, ra * 1.02, za, ha * 1.02, a1)]
				var mid := deg_to_rad((a0 + a1) * 0.5)
				M.dpoly(pt, T, q, HAZ if (i + j) % 2 == 0 else Color8(24, 24, 24), Vector3(0.4, cos(mid), sin(mid)))


## A 7-segment digit (1 or 2) through a surface mapping p(u, v), u 0..1 across, v 0..1 up.
static func _digit(pt: Dictionary, T: Dictionary, n: int, p: Callable, nl: Vector3) -> void:
	var segs := {1: [[1.0, 0.0, 1.0, 0.5], [1.0, 0.5, 1.0, 1.0]],
		2: [[0.0, 1.0, 1.0, 1.0], [1.0, 1.0, 1.0, 0.5], [1.0, 0.5, 0.0, 0.5], [0.0, 0.5, 0.0, 0.0], [0.0, 0.0, 1.0, 0.0]]}
	for e: Array in segs.get(n, segs[1]):
		M.dline(pt, T, p.call(e[0], e[1]), p.call(e[2], e[3]), WHITE, nl)


# ------------------------------------------------------------------ smoke dischargers and belly floodlights
## Two banks of four smoke-grenade tubes on the spine shoulders ahead of the ridge, angled out. On `smoke` the
## grenades arc out and a screen of smoke rises round the drop zone. Four floodlights under the belly (two under
## the cabin, two under the spine aft of the clamps); on `lights` they throw cones and pools onto the ground.
static func _dischargers(S: Array, T: Dictionary, a: Dictionary, zs: float) -> void:
	var pt := M.part(S, 1.05)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, 2.55, 3.25, s * 0.95 - 0.18, s * 0.95 + 0.18, 1.52, 1.62, L.rp(STEEL_D))   # bank base
		for i in 4:
			var b := Vector3(2.65 + i * 0.18, s * 0.95, 1.62)
			L.rod(pt, T, b, b + Vector3(0.06, s * 0.2, 0.22), 0.06, L.rp(DARK), 6)
			M.dpx(pt, T, b + Vector3(0.07, s * 0.22, 0.24), HOLE, Vector3(0, s, 1))
	if f(a, "smoke") <= 0.0:
		return
	var pm := M.part(S, 1.6)
	var gs := 0.45 if f(a, "fx_short") > 0.0 else 1.0
	for s: float in [-1.0, 1.0]:
		for i in 4:   # grenades in flight with their trails
			var b := Vector3(2.7 + i * 0.18, s * 1.1, 1.85)
			var g := b + Vector3(1.5 - i * 1.4, s * (3.5 + i * 0.6), 1.2 - i * 0.5) * gs
			M.dline(pm, T, b, g, Color(0.85, 0.85, 0.8, 0.5))
			M.dpx(pm, T, g, DARK)
	if f(a, "fx_short") > 0.0:   # game cells: the smoke screen itself is drawn by the game as a ground effect
		for s: float in [-1.0, 1.0]:
			for i in 4:
				M.dpx(pm, T, Vector3(2.75 + i * 0.18, s * 1.05, 1.9), Color(0.85, 0.85, 0.8, 0.8))   # muzzle puffs at the tubes
		return
	var gz := -zs + 0.1
	for c: Array in [[-5.0, 7.0, 3.2], [1.0, 8.5, 3.6], [6.5, 6.5, 3.0], [-6.5, -7.0, 3.0], [0.0, -8.5, 3.6], [6.0, -6.5, 3.2], [9.5, 0.0, 2.6], [-9.5, 1.0, 2.6]]:
		var sc: Array = [1.0, 0.97, 0.88, 0.72, 0.5, 0.28]
		for k in 6:   # each smoke cloud: a dome of stacked, billowing puffs
			var rr: float = float(c[2]) * float(sc[k])
			var pts: Array = []
			for i in 14:
				var an := TAU * i / 14.0
				var wob := 1.0 + 0.12 * sin(an * 3.0 + k + float(c[0]))
				pts.append(Vector3(float(c[0]) + cos(an) * rr * wob, float(c[1]) + sin(an) * rr * 0.8 * wob, gz + 0.3 + k * 0.55))
			M.dpoly(pm, T, pts, Color(0.84, 0.84, 0.8, 0.3), Vector3(0, 0, 1))


static func _floods(S: Array, T: Dictionary, a: Dictionary, zs: float) -> void:
	var pt := M.part(S, 1.05)
	var lamps := [Vector3(7.1, 0.55, -1.22), Vector3(7.1, -0.55, -1.22), Vector3(-3.2, 0.9, -0.02), Vector3(-3.2, -0.9, -0.02)]
	for l: Vector3 in lamps:
		L.bx(pt, T, l.x - 0.22, l.x + 0.22, l.y - 0.16, l.y + 0.16, l.z - 0.16, l.z, L.rp(DARK))   # housing
		M.dpx(pt, T, l + Vector3(0, 0, -0.17), HOT if f(a, "lights") > 0.0 else Color8(150, 150, 140), Vector3(0, 0, -1))
	if f(a, "lights") <= 0.0:
		return
	var pl := M.part(S, 0.4)
	var gz := -zs + 0.05
	var pr := 0.55 if f(a, "fx_short") > 0.0 else 1.0   # pool size (smaller in game cells)
	for l: Vector3 in lamps:
		var gc := Vector3(l.x + (1.2 if l.x > 0.0 else -0.8) * pr, l.y * lerpf(1.0, 2.6, pr), gz)
		var pool: Array = []
		for i in 14:
			var an := TAU * i / 14.0
			pool.append(gc + Vector3(cos(an) * 3.2 * pr, sin(an) * 2.6 * pr, 0))
		M.dpoly(pl, T, pool, Color(1.0, 0.93, 0.62, 0.26), Vector3(0, 0, 1))   # light pool on the ground
		var pc := M.part(S, 1.55)
		M.dpoly(pc, T, [l + Vector3(-0.15, 0, -0.17), l + Vector3(0.15, 0, -0.17), gc + Vector3(2.8 * pr, 0, 0), gc + Vector3(-2.8 * pr, 0, 0)],
			Color(1.0, 0.95, 0.7, 0.12))   # beam


# ------------------------------------------------------------------ battle damage
static func _damage(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1.04)
	var lv := f(a, "dmg")
	var up := Vector3(0, 0, 1)
	for c: Array in [[-0.6, 0.35, 0.7], [1.6, -0.5, 0.5], [-4.2, -0.2, 0.55]]:   # scorch marks on the spine roof
		var pts: Array = []
		for i in 9:
			var an := TAU * i / 9.0
			var rr: float = float(c[2]) * (0.7 + 0.3 * sin(an * 3.0 + float(c[0])))
			pts.append(Vector3(float(c[0]) + cos(an) * rr, float(c[1]) + sin(an) * rr * 0.7, 1.575))
		M.dpoly(pt, T, pts, Color8(44, 42, 40), up)
	for sd: float in [-1.0, 1.0]:
		for k in 14:   # bullet holes stitched along both sides, each with a bright torn rim
			var hp := _sp(-3.4 + k * 0.42, 0.55 + 0.35 * sin(k * 1.7 + sd), sd, 0.04)
			M.dpx(pt, T, hp, HOLE, Vector3(0, sd, 0.18))
			M.dpx(pt, T, hp + Vector3(0.05, 0, 0.05), Color8(150, 150, 140), Vector3(0, sd, 0.18))
		for c: Array in [[-1.5, 0.9, 0.55], [2.2, 0.6, 0.45]]:   # scorch on the spine sides
			var pts: Array = []
			for i in 8:
				var an := TAU * i / 8.0
				pts.append(_sp(float(c[0]) + cos(an) * float(c[2]), float(c[1]) + sin(an) * float(c[2]) * 0.6, sd, 0.045))
			M.dpoly(pt, T, pts, Color8(38, 36, 34), Vector3(0, sd, 0.18))
	var tp := [_sp(0.5, 1.0, 1.0, 0.04), _sp(1.4, 1.05, 1.0, 0.04), _sp(1.3, 0.35, 1.0, 0.04), _sp(0.6, 0.4, 1.0, 0.04)]
	M.dpoly(pt, T, tp, HOLE, Vector3(0, 1, 0.18))   # torn-off panel showing the frames behind
	for i in 3:
		M.dline(pt, T, _sp(0.7 + i * 0.3, 0.98, 1.0, 0.05), _sp(0.7 + i * 0.3, 0.42, 1.0, 0.05), STEEL_D, Vector3(0, 1, 0.18))
	M.dpoly(pt, T, [_sp(1.4, 1.05, 1.0, 0.06), _sp(1.75, 1.2, 1.0, 0.25), _sp(1.65, 0.75, 1.0, 0.2)], CGH, Vector3(0, 1, 0.3))   # bent flap
	var pm := M.part(S, 1.6)
	var src := Vector3(-4.9, ER, 1.6)   # rear-right thruster trailing smoke
	if lv >= 2.0:
		src = Vector3(4.6, -ER, 1.6)   # critical: the dead front-left thruster burns
		for i in 7:   # fire in the housing
			var an := TAU * i / 7.0
			M.dpoly(pt, T, [src + Vector3(cos(an) * 0.9, sin(an) * 0.9, -0.05), src + Vector3(cos(an + 0.4) * 0.5, sin(an + 0.4) * 0.5, 0.9 + 0.3 * sin(i * 2.0)),
				src + Vector3(cos(an + 0.8) * 0.9, sin(an + 0.8) * 0.9, -0.05)], AMBER if i % 2 == 0 else HOT)
		for i in 10:   # sparks
			M.dpx(pm, T, src + Vector3(-0.5 - i * 0.35, -0.6 + (i % 3) * 0.6, 0.4 + (i % 4) * 0.3), HOT)
		for i in 5:   # rim scorched black
			var an := TAU * i / 5.0
			M.dpoly(pt, T, [src + Vector3(cos(an) * 1.5, sin(an) * 1.5, -0.04), src + Vector3(cos(an + 0.6) * 1.5, sin(an + 0.6) * 1.5, -0.04),
				src + Vector3(cos(an + 0.3) * 1.1, sin(an + 0.3) * 1.1, -0.04)], Color8(30, 28, 26), up)
	var col := Color(0.25, 0.24, 0.22, 0.55) if lv >= 2.0 else Color(0.55, 0.55, 0.52, 0.45)
	for k in (3 if f(a, "fx_short") > 0.0 else 7):   # smoke trail streaming aft and up (short in game cells)
		var c := src + Vector3(-1.2 - k * 1.5, -0.2 * k, 0.4 + k * 0.45)
		var rr := 0.6 + k * 0.32
		var pts: Array = []
		for i in 10:
			var an := TAU * i / 10.0
			pts.append(c + Vector3(cos(an) * rr, sin(an) * rr * 0.8, 0))
		M.dpoly(pm, T, pts, Color(col.r, col.g, col.b, col.a - k * 0.05), up)


# ------------------------------------------------------------------ recovery mode
## Carrying a knocked-out friendly vehicle home: four safety chains from the cradle plate to the hull's lifting eyes,
## the amber recovery beacon flashing on the belly, the wreck still smoking. hz = the load's ground line, relative.
static func _recovery(S: Array, T: Dictionary, hz: float) -> void:
	var pt := M.part(S, 1.1)
	var deck := hz + 1.27
	for e: Array in [[-2.3, -1.15], [-2.3, 1.15], [2.3, -1.15], [2.3, 1.15]]:
		var top := Vector3(float(e[0]) * 1.05, float(e[1]) * 1.05, -0.3)
		var eye := Vector3(float(e[0]) + 0.1, float(e[1]), deck)
		L.rod(pt, T, top, eye, 0.06, L.rp(Color8(150, 150, 140)), 4)   # recovery chain
		for k in 6:   # chain links
			M.dpx(pt, T, top.lerp(eye, (k + 0.5) / 6.0), Color8(60, 60, 56), Vector3(0, 0, 1))
		L.bx(pt, T, eye.x - 0.15, eye.x + 0.15, eye.y - 0.15, eye.y + 0.15, eye.z - 0.1, eye.z + 0.1, L.rp(HAZ))   # shackle
	for fx: float in [-2.0, 2.0]:   # recovery strobes on both sides of the cradle, seen from every facing
		for sd: float in [-1.0, 1.0]:
			L.cylz(pt, T, fx, sd * 1.25, -0.55, -0.3, 0.16, L.rp(AMBER), 8)
			M.dpx(pt, T, Vector3(fx, sd * 1.25, -0.57), HOT, Vector3(0, sd, -1))
	var pm := M.part(S, 1.6)
	for k in 4:   # the wreck's smoke, swept aft by the downwash
		var c := Vector3(-0.5 - k * 0.9, 0.3, deck + 0.6 + k * 0.35)
		var pts: Array = []
		for i in 9:
			var an := TAU * i / 9.0
			pts.append(c + Vector3(cos(an) * (0.4 + k * 0.2), sin(an) * (0.35 + k * 0.18), 0))
		M.dpoly(pm, T, pts, Color(0.35, 0.34, 0.32, 0.45 - k * 0.08), Vector3(0, 0, 1))


# ------------------------------------------------------------------ cockpit glazing
## Panes laid on the nose facets (the pod is an octagonal loft, so each pane is one flat facet between two sections):
## a centre windscreen and two angled side windscreens, overhead canopy windows, sliding side windows, and chin
## windows for looking down at the load. Each pane: a dark frame, sky reflection over the top, darker glass below, a
## glare streak; two pilots' helmets show through the windscreens; wipers parked on the side screens.
const GL_SKY := Color8(132, 172, 186)
const GL_MID := Color8(78, 122, 140)
const GL_DEEP := Color8(44, 72, 88)
const GL_GLARE := Color8(208, 232, 236)
const FRAME := Color8(36, 38, 40)


static func _oct(f0: float, rw: float, zc: float, rh: float, deg: float) -> Vector3:
	var an := deg_to_rad(deg)
	return Vector3(f0, cos(an) * rw, zc + sin(an) * rh)


static func _cockpit(pt: Dictionary, T: Dictionary) -> void:
	var A := [6.5, 2.0, 0.35, 1.65]    # pod sections (f, rw, zc, rh), as lofted in _body
	var B := [7.9, 1.69, 0.15, 1.35]
	var C := [9.0, 1.06, -0.05, 0.85]
	# centre windscreen on the top facet of the nose taper
	_pane(pt, T, [_oct(B[0], B[1], B[2], B[3], 112.5), _oct(B[0], B[1], B[2], B[3], 67.5), _oct(C[0], C[1], C[2], C[3], 67.5),
		_oct(C[0], C[1], C[2], C[3], 112.5)], 0.0, true)
	for s: float in [-1.0, 1.0]:
		var d0 := 67.5 if s > 0.0 else 112.5
		var d1 := 22.5 if s > 0.0 else 157.5
		var e0 := -22.5 if s > 0.0 else 202.5
		var e1 := -67.5 if s > 0.0 else 247.5
		# angled side windscreen (upper chamfer of the taper), pilot behind it
		var ws := [_oct(B[0], B[1], B[2], B[3], d0), _oct(C[0], C[1], C[2], C[3], d0), _oct(C[0], C[1], C[2], C[3], d1), _oct(B[0], B[1], B[2], B[3], d1)]
		_pane(pt, T, ws, s, false)
		_helmet(pt, T, ws)
		_wiper(pt, T, ws)
		# chin window (lower chamfer of the taper): the crew watch the clamps through it
		_pane(pt, T, [_oct(B[0], B[1], B[2], B[3], e0), _oct(C[0], C[1], C[2], C[3], e0), _oct(C[0], C[1], C[2], C[3], e1), _oct(B[0], B[1], B[2], B[3], e1)], s, false)
		# overhead canopy window (upper chamfer of the cockpit section)
		var ov := [_oct(A[0] + 0.25, A[1], A[2], A[3], d0), _oct(B[0], B[1], B[2], B[3], d0), _oct(B[0], B[1], B[2], B[3], d1), _oct(A[0] + 0.25, A[1], A[2], A[3], d1)]
		ov[0] = (ov[0] as Vector3).lerp(ov[1], 0.18)
		ov[3] = (ov[3] as Vector3).lerp(ov[2], 0.18)
		_pane(pt, T, ov, s, false)
		# sliding side window on the vertical facet, with its sash line
		var r65: float = cos(deg_to_rad(22.5)) * float(A[1])
		var r79: float = cos(deg_to_rad(22.5)) * float(B[1])
		var rr := func(fx: float) -> float: return r65 + (fx - 6.5) / 1.4 * (r79 - r65)
		var sw := [Vector3(6.85, s * rr.call(6.85), 0.92), Vector3(7.75, s * rr.call(7.75), 0.62), Vector3(7.75, s * rr.call(7.75), 0.02),
			Vector3(6.85, s * rr.call(6.85), 0.02)]
		_pane(pt, T, sw, s, false)
		M.dline(pt, T, (sw[0] + sw[1]) * 0.5 + Vector3(0, s * 0.03, 0), (sw[3] + sw[2]) * 0.5 + Vector3(0, s * 0.03, 0), FRAME, Vector3(0, s, 0))


static func _pane(pt: Dictionary, T: Dictionary, q: Array, s: float, centre: bool) -> void:
	var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
	if n.dot(c - Vector3(c.x, 0.0, 0.15)) < 0.0:
		n = -n
	var o := n * 0.02
	var fr: Array = []
	var gl: Array = []
	for v: Vector3 in q:
		fr.append(v + o)
		gl.append(c + (v - c) * 0.82 + o * 2.0)
	M.dpoly(pt, T, fr, FRAME, n)   # frame
	var m0: Vector3 = (gl[0] as Vector3).lerp(gl[3], 0.42)
	var m1: Vector3 = (gl[1] as Vector3).lerp(gl[2], 0.42)
	M.dpoly(pt, T, [gl[0], gl[1], m1, m0], GL_SKY, n)   # sky reflection
	M.dpoly(pt, T, [m0, m1, gl[2], gl[3]], GL_DEEP, n)   # darker glass below
	M.dline(pt, T, (gl[0] as Vector3).lerp(gl[1], 0.25) + o, m0.lerp(m1, 0.55) + o, GL_GLARE, n)   # glare streak
	if not centre:
		M.dline(pt, T, m0 + o, m1 + o, GL_MID, n)


static func _helmet(pt: Dictionary, T: Dictionary, q: Array) -> void:
	var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
	if n.dot(c - Vector3(c.x, 0.0, 0.15)) < 0.0:
		n = -n
	var u: Vector3 = (q[1] - q[0]).normalized()
	var v: Vector3 = (q[3] - q[0]).normalized()
	var h := c + v * 0.12 + n * 0.05
	var pts: Array = []
	for i in 8:
		var an := TAU * i / 8.0
		pts.append(h + u * cos(an) * 0.17 + v * sin(an) * 0.15)
	M.dpoly(pt, T, pts, Color8(30, 36, 40), n)   # helmet seen through the glass
	M.dpx(pt, T, h + u * 0.06 - v * 0.03 + n * 0.01, Color8(150, 120, 60), n)   # visor glint


static func _wiper(pt: Dictionary, T: Dictionary, q: Array) -> void:
	var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
	if n.dot(c - Vector3(c.x, 0.0, 0.15)) < 0.0:
		n = -n
	var b: Vector3 = (q[3] as Vector3).lerp(q[2], 0.5) + (c - (q[3] as Vector3).lerp(q[2], 0.5)) * 0.2 + n * 0.06
	M.dline(pt, T, b, b + ((q[0] as Vector3).lerp(q[1], 0.4) - b) * 0.55, FRAME, n)


# ------------------------------------------------------------------ belly clamp: cradle plate pulled down onto the hull
static func _clamps(S: Array, T: Dictionary, a: Dictionary, g: Dictionary) -> void:
	var pt := M.part(S, 1)
	var st: Array = L.rp(STEEL_D)
	var drop := 0.35 * clampf(f(a, "rel"), 0.0, 1.0)   # the plate lifts clear as the clamps open
	L.bx(pt, T, -2.6, 2.6, -1.2, 1.2, -0.35 + drop, 0.0, L.rp(CGD))
	var pz := float(g.pad_z) + drop * 2.0
	for k: float in g.pads:   # two jack posts with pads pressed onto the load's roof
		L.rod(pt, T, Vector3(k, -0.55, -0.3), Vector3(k, -0.55, pz + 0.1), 0.11, st, 5)
		L.rod(pt, T, Vector3(k, 0.55, -0.3), Vector3(k, 0.55, pz + 0.1), 0.11, st, 5)
		L.bx(pt, T, k - 0.35, k + 0.35, -0.8, 0.8, pz, pz + 0.12, L.rp(DARK))
	M.dline(pt, T, Vector3(-2.6, -1.21, -0.2), Vector3(2.6, -1.21, -0.2), HAZ, Vector3(0, -1, 0))   # hazard edge
	M.dline(pt, T, Vector3(-2.6, 1.21, -0.2), Vector3(2.6, 1.21, -0.2), HAZ, Vector3(0, 1, 0))


# ------------------------------------------------------------------ clamp arms hugging the hull sides (Clone Wars style)
static func _arms(S: Array, T: Dictionary, a: Dictionary, g: Dictionary) -> void:
	var pt := M.part(S, 1.1)
	var rel := clampf(f(a, "rel"), 0.0, 1.0)
	var sk: Array = L.rp(CGH)
	var out := float(g.out)
	var gz := float(g.grip_z)
	var gr := float(g.grip_r)
	if String(a.get("cargo", "mech")) == "":   # empty: arms retracted, hooks tucked under the spine
		out = 1.7
		gz = -1.2
		gr = 1.25
	for k: float in g.arms:
		for s: float in [-1.0, 1.0]:
			var h := Vector3(k, s * 1.35, -0.1)   # hinge under the spine edge; arm swings out and up to open
			var Ta: Dictionary = V._piv(T, h, 0.0, 0.0, -s * 1.05 * rel)
			var p0 := h
			var p1 := Vector3(k, s * out, -0.45)
			var p2 := Vector3(k, s * (out - 0.05), gz + 0.1)
			var p3 := Vector3(k, s * gr, gz)
			if gz < -2.6:   # telescoped: the sliding inner section shows as a darker sleeve
				L.beam(pt, Ta, Vector3(k, s * out, -0.5), Vector3(k, s * out, -1.6), 0.54, 0.46, L.rp(CGD))
			L.beam(pt, Ta, p0, p1, 0.42, 0.34, sk)
			L.beam(pt, Ta, p1, p2, 0.46, 0.38, sk)
			L.beam(pt, Ta, p2, p3, 0.40, 0.28, L.rp(STEEL_D))
			L.rod(pt, Ta, p1 + Vector3(0, -s * 0.1, -0.1), p2 + Vector3(0, -s * 0.35, 0.5), 0.07, L.rp(STEEL), 4)   # ram
			M.dpx(pt, Ta, p1 + Vector3(0, s * 0.24, 0.0), HAZ, Vector3(0, s, 0))
			L.cylr(pt, T, k, -0.1, s * 1.25, s * 1.5, 0.2, L.rp(DARK), 8)


# ------------------------------------------------------------------ four corner rocket thrusters on short stub wings
## Same round housing as before, but no fan: an intake grille on top, a gimballed rocket nozzle underneath with a short
## glowing plume, and the QRF-style thruster pod on the outer rim. The housings tilt forward in cruise.
static func _engines(S: Array, T: Dictionary, a: Dictionary) -> void:
	var tilt := -0.38 * f(a, "move")
	var hot := f(a, "legs") <= 0.0
	for e: Array in ENG:
		var fe: float = e[0]
		var s: float = e[1]
		var pt := M.part(S, 1.2)
		var dead := f(a, "dmg") >= 2.0 and fe > 0.0 and s < 0.0   # critical: the front-left thruster is out
		var r0 := 1.7 if fe > 0.0 else 1.4
		L.beam(pt, T, Vector3(fe, s * r0, 0.75), Vector3(fe, s * (ER - 1.3), 0.95), 1.1, 0.55, L.rp(CGD))   # short stub wing
		L.bx(pt, T, fe - 0.5, fe + 0.5, s * (ER - 1.45) - 0.25, s * (ER - 1.45) + 0.25, 0.65, 1.3, L.rp(CGD))   # tilt gearbox
		var c := Vector3(fe, s * ER, 0.95)
		var Te: Dictionary = V._piv(T, c, 0.0, tilt)
		for k: float in [-0.35, 0.35]:   # tilt actuators from the gearbox to the housing
			L.rod(pt, T, Vector3(fe + k, s * (ER - 1.45), 0.7), Vector3(fe + k * 1.6, s * (ER - 1.35), 0.42), 0.06, L.rp(STEEL), 4)
		M.dline(pt, T, Vector3(fe - 0.45, s * (ER - 1.7), 1.31), Vector3(fe + 0.45, s * (ER - 1.7), 1.31), HAZ, Vector3(0, 0, 1))   # walkway stripe
		var dk: Array = L.rp(CGD)
		L.cylz(pt, Te, c.x, c.y, 0.35, 1.55, 1.5, L.rp(CGH), 16)   # thruster housing
		_housing_detail(pt, Te, c, s)
		var lip: Array = []
		for i in 16:
			lip.append(c + Vector3(cos(TAU * i / 16.0) * 1.32, sin(TAU * i / 16.0) * 1.32, 0.61))
		M.dpoly(pt, Te, lip, HOLE, Vector3(0, 0, 1))   # intake well
		for i in 5:   # intake grille bars, set into the well (inside the rim, not above it)
			var o := -1.0 + i * 0.5
			var hw := sqrt(maxf(0.0, 1.22 * 1.22 - o * o))
			M.dline(pt, Te, c + Vector3(o, -hw, 0.62), c + Vector3(o, hw, 0.62), STEEL_D, Vector3(0, 0, 1))
		L.cylz(pt, Te, c.x, c.y, 1.2, 1.58, 0.42, L.rp(STEEL_D), 10, {}, 0.3)   # combustor cap, flush with the rim
		M.dpx(pt, Te, Vector3(c.x, c.y, 1.59), DARK, Vector3(0, 0, 1))
		var w0 := 1.7 if fe > 0.0 else 1.4
		M.dpoly(pt, Te, [Vector3(fe - 0.35, s * (w0 + 0.25), 1.24), Vector3(fe + 0.35, s * (w0 + 0.25), 1.24), Vector3(fe + 0.35, s * (ER - 1.55), 1.24),
			Vector3(fe - 0.35, s * (ER - 1.55), 1.24)], TEAMG, Vector3(0, 0, 1), true)   # team plate on the stub wing
		# rocket nozzle under the housing, gimballed with it
		L.cylz(pt, Te, c.x, c.y, -0.55, 0.36, 0.95, L.rp(DARK), 12, {}, 0.65)
		L.cylz(pt, Te, c.x, c.y, -0.6, -0.5, 0.98, L.rp(STEEL_D), 12)
		if hot and not dead:
			var pl := M.part(S, 1.25)
			var n0 := Vector3(c.x, c.y, -0.62)   # nozzle exit
			for k in 4:   # crossed flame sheets: a short glowing plume that reads from every facing
				var an := PI * 0.25 * k
				var d := Vector3(cos(an), sin(an), 0.0)
				var pk := f(a, "plume", 1.0)   # plume length: flickers on the ANIM12 frames
				M.dpoly(pl, Te, [n0 - d * 0.8, n0 + d * 0.8, n0 + d * 0.4 + Vector3(0, 0, -1.4 * pk), n0 + Vector3(0, 0, -2.6 * pk), n0 - d * 0.4 + Vector3(0, 0, -1.4 * pk)],
					PLUME)
				M.dpoly(pl, Te, [n0 - d * 0.45, n0 + d * 0.45, n0 + Vector3(0, 0, -1.2 * pk)], Color(0.9, 0.97, 1.0, 0.8))
			var ring: Array = []
			for i in 12:
				ring.append(n0 + Vector3(cos(TAU * i / 12.0) * 0.7, sin(TAU * i / 12.0) * 0.7, 0.0))
			M.dpoly(pl, Te, ring, JET)
		# QRF-style thruster pod on the housing's outer rim, nozzle aft
		L.cylf(pt, Te, c.x - 1.6, c.x + 1.0, 0.4, 1.0, dk, 10, {}, -1.0, c.y + s * 1.58)
		L.cylf(pt, Te, c.x + 1.0, c.x + 1.4, 0.4, 1.0, dk, 10, {}, 0.26, c.y + s * 1.58)
		M.dpx(pt, Te, Vector3(c.x + 1.42, c.y + s * 1.58, 1.0), HOLE, Vector3(1, 0, 0))
		M.dpx(pt, Te, Vector3(c.x - 1.62, c.y + s * 1.58, 1.0), JET if hot and not dead else AMBER, Vector3(-1, 0, 0))
		M.dpx(pt, Te, Vector3(c.x, c.y + s * 1.51, 1.4), RED if s < 0.0 else Color8(90, 200, 110), Vector3(0, s, 0.3))   # nav light on the rim
	# armament: missile pods under the front wings facing forward; one 57 mm ball turret on top of each rear wing,
	# facing aft to cover the dropship's rear; the pop-out roof missile bay is drawn with the hull (_bay)
	var pt2 := M.part(S, 1.15)
	for s: float in [-1.0, 1.0]:
		L.cylz(pt2, T, -4.9, s * 2.15, 1.2, 1.7, 0.2, L.rp(STEEL_D), 10, {}, 0.16)   # short pedestal: the turret sees over the thruster housing
		L.bx(pt2, T, -5.25, -4.55, s * 2.15 - 0.3, s * 2.15 + 0.3, 1.2, 1.32, L.rp(CGD))   # pedestal base plate
		_rear_gun(pt2, T, Vector3(-4.9, s * 2.15, 1.7), PI + s * 0.25 + f(a, "rg") * s, a)   # aft and a little outboard; rg turns it
		var ry := s * 2.2   # missile pod under each FRONT wing, 3 x 2 tubes facing forward, clear of the thruster
		L.bx(pt2, T, 3.7, 5.9, ry - 0.32, ry + 0.32, -0.15, 0.6, L.rp(CGD), Vector3(0.1, 0.0, 0.05))
		L.bx(pt2, T, 4.3, 5.0, ry - 0.1, ry + 0.1, 0.55, 0.78, L.rp(STEEL_D))   # hardpoint to the wing
		for i in 2:
			for j in 3:
				M.dpx(pt2, T, Vector3(5.92, ry - 0.13 + i * 0.26, 0.02 + j * 0.24), HOLE, Vector3(1, 0, 0))
		M.dpoly(pt2, T, [Vector3(3.9, ry - 0.2, 0.62), Vector3(5.2, ry - 0.2, 0.62), Vector3(5.2, ry + 0.2, 0.62), Vector3(3.9, ry + 0.2, 0.62)], TEAMG,
			Vector3(0, 0, 1), true)
	L.rod(pt2, T, Vector3(9.05, 0.0, -0.8), Vector3(9.12, 0.0, -1.05), 0.14, L.rp(STEEL_D), 8)   # chin mount
	_nose_ball(pt2, T, Vector3(9.15, 0.0, -1.32), a)
	if f(a, "fire") > 0.0:   # a missile leaving the front pod, with its smoke trail
		var m0 := Vector3(6.0, 2.2, 0.2)
		var m1 := m0 + Vector3(4.5, 0.3, -0.6) * (0.5 if f(a, "fx_short") > 0.0 else 1.0)
		L.rod(pt2, T, m1 - Vector3(1.1, 0.1, -0.13), m1, 0.1, L.rp(WHITE), 5)
		V._flash(pt2, T, m1 - Vector3(1.15, 0.1, -0.14), Vector3(-1, -0.1, 0.12), 1.4)
		for i in 5:
			M.dline(pt2, T, m0.lerp(m1, i / 5.0), m0.lerp(m1, (i + 0.7) / 5.0) + Vector3(0, 0, 0.05), SMOKE)


## Rear turret, one per rear stub wing (owner 2026-12-09: smaller barrel, sleeker to the wing, a rotating turret for
## each side / rear). A low faceted turret on a flush race ring: wedge-shaped housing, a 30 mm-class barrel in a
## slim shroud with a compact muzzle device, a sensor window on the face, an ammo feed blister. yaw = where it points.
static func _rear_gun(pt: Dictionary, T: Dictionary, c: Vector3, yaw: float, a: Dictionary) -> void:
	L.cylz(pt, T, c.x, c.y, c.z - 0.02, c.z + 0.05, 0.46, L.rp(STEEL_D), 14)   # flush race ring
	var Tg := M.sub(T, c + Vector3(0, 0, 0.05), yaw)   # the turret turns on the ring
	var sk: Array = L.rp(CGD)
	M.prism(pt, Tg, [Vector3(0.62, -0.18, 0.3), Vector3(0.62, 0.18, 0.3), Vector3(0.1, 0.36, 0.34), Vector3(-0.5, 0.32, 0.3), Vector3(-0.5, -0.32, 0.3),
		Vector3(0.1, -0.36, 0.34)], Vector3(0, 0, -0.3), sk)   # low wedge housing
	M.dpoly(pt, Tg, [Vector3(0.45, -0.12, 0.33), Vector3(0.45, 0.12, 0.33), Vector3(0.62, 0.1, 0.31), Vector3(0.62, -0.1, 0.31)], Color8(78, 122, 140),
		Vector3(0.3, 0, 1))   # sensor window
	M.dline(pt, Tg, Vector3(-0.45, -0.3, 0.31), Vector3(0.05, -0.34, 0.35), SEAM, Vector3(0, 0, 1))
	M.dline(pt, Tg, Vector3(-0.45, 0.3, 0.31), Vector3(0.05, 0.34, 0.35), SEAM, Vector3(0, 0, 1))
	L.bx(pt, Tg, -0.4, 0.05, 0.3, 0.42, 0.04, 0.22, L.rp(STEEL_D))   # ammo feed blister
	var g := {}
	if f(a, "fire") > 0.0:
		g = {"rec": 0.6, "flash": 1.0}
	if a.has("gun_rec"):   # ANIM12 fire12: recoil travel and flash per frame
		g = {"rec": f(a, "gun_rec"), "flash": f(a, "gun_flash")}
	var b0 := Vector3(0.55, 0.0, 0.16)
	L.rod(pt, Tg, b0, b0 + Vector3(0.45, 0, 0), 0.07, L.rp(STEEL_D), 6)   # shroud
	V._gun(pt, Tg, b0 + Vector3(0.4, 0, 0), b0 + Vector3(1.55, 0, 0), 0.04, L.rp(DARK), 5, g, 0.15)
	if g.is_empty():
		L.rod(pt, Tg, b0 + Vector3(1.42, 0, 0), b0 + Vector3(1.58, 0, 0), 0.06, L.rp(STEEL_D), 6)   # compact muzzle device


## Nose ball turret under the chin: a small gimballed ball with one light cannon and a sensor window.
static func _nose_ball(pt: Dictionary, T: Dictionary, c: Vector3, a: Dictionary) -> void:
	L.cylz(pt, T, c.x, c.y, c.z + 0.26, c.z + 0.4, 0.34, L.rp(STEEL_D), 12)   # mount ring
	L.cylz(pt, T, c.x, c.y, c.z, c.z + 0.28, 0.42, L.rp(CGH), 12, {}, 0.34)   # ball, upper half
	L.cylz(pt, T, c.x, c.y, c.z - 0.28, c.z, 0.24, L.rp(CGH), 12, {}, 0.42)   # ball, lower half
	M.dline(pt, T, c + Vector3(-0.42, 0, 0.0), c + Vector3(0.42, 0, 0.0), SEAM, Vector3(1, 0, 0))   # gimbal seam
	M.dpoly(pt, T, [c + Vector3(0.4, -0.2, 0.1), c + Vector3(0.4, -0.04, 0.1), c + Vector3(0.36, -0.04, -0.08), c + Vector3(0.36, -0.2, -0.08)],
		Color8(78, 122, 140), Vector3(1, 0, 0))   # sensor window
	var g := {}
	if f(a, "fire") > 0.0:
		g = {"rec": 0.6, "flash": 0.8}
	if a.has("gun_rec"):
		g = {"rec": f(a, "gun_rec"), "flash": f(a, "gun_flash") * 0.8}
	var d := Vector3(1.0, 0.0, -0.18).normalized()
	V._gun(pt, T, c + Vector3(0.0, 0.08, -0.02) + d * 0.3, c + Vector3(0.0, 0.08, -0.02) + d * 1.25, 0.035, L.rp(DARK), 5, g, 0.12)   # small barrel


# ------------------------------------------------------------------ pop-out roof missile bay (air defence)
## Flush hatch on the spine roof. On threat the doors fold up, the launcher rises on its column and turns a full
## 360 degrees to the target, fires its six air-to-air missiles in quick succession, then drops back under the doors
## to reload (the game holds it there for the refresh time). Pose: aa = raised 0..1, aa_fire = missiles away,
## mrot = launcher heading (radians, any value).
const BAY := Vector3(-3.5, 0.0, 1.55)


static func _bay(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1.05)
	var up := clampf(f(a, "aa"), 0.0, 1.0)
	var z := BAY.z + 0.01
	var f0 := BAY.x - 0.75
	var f1 := BAY.x + 0.75
	var hw := 0.62
	if up <= 0.0:   # hidden: two flush doors, seams, hinge line and hazard corners
		M.dpoly(pt, T, [Vector3(f0, -hw, z), Vector3(f1, -hw, z), Vector3(f1, hw, z), Vector3(f0, hw, z)], CGD, Vector3(0, 0, 1))
		M.dline(pt, T, Vector3(f0, 0.0, z + 0.01), Vector3(f1, 0.0, z + 0.01), DARK, Vector3(0, 0, 1))
		for e: Array in [[f0, -hw, f1, -hw], [f1, -hw, f1, hw], [f1, hw, f0, hw], [f0, hw, f0, -hw]]:
			M.dline(pt, T, Vector3(e[0], e[1], z + 0.01), Vector3(e[2], e[3], z + 0.01), DARK, Vector3(0, 0, 1))
		for e: Array in [[f0 + 0.08, -hw + 0.08], [f1 - 0.08, -hw + 0.08], [f0 + 0.08, hw - 0.08], [f1 - 0.08, hw - 0.08]]:
			M.dpx(pt, T, Vector3(e[0], e[1], z + 0.02), HAZ, Vector3(0, 0, 1))
		return
	M.dpoly(pt, T, [Vector3(f0, -hw, z), Vector3(f1, -hw, z), Vector3(f1, hw, z), Vector3(f0, hw, z)], HOLE, Vector3(0, 0, 1))   # open well
	for sd: float in [-1.0, 1.0]:   # thin doors folded up to the sides
		M.prism(pt, T, [Vector3(f0, sd * hw, z), Vector3(f1, sd * hw, z), Vector3(f1, sd * (hw + 0.04), z + 0.45 * up), Vector3(f0, sd * (hw + 0.04), z + 0.45 * up)],
			Vector3(0, sd * 0.04, 0), L.rp(CGD))
	var lift := 0.3 * up   # pops just clear of its opening, stays close to the hull
	L.cylz(pt, T, BAY.x, BAY.y, z - 0.2, z + lift, 0.2, L.rp(STEEL_D), 10)   # lift column
	var Tr := M.sub(T, Vector3(BAY.x, BAY.y, z + lift), f(a, "mrot"))   # turntable, full 360
	L.cylz(pt, Tr, 0.0, 0.0, 0.0, 0.12, 0.46, L.rp(CGD), 14)
	M.dline(pt, Tr, Vector3(-0.46, 0.0, 0.13), Vector3(0.46, 0.0, 0.13), DARK, Vector3(0, 0, 1))
	for sd: float in [-1.0, 1.0]:
		L.bx(pt, Tr, -0.22, 0.22, sd * 0.47 - 0.05, sd * 0.47 + 0.05, 0.08, 0.5, L.rp(CGD))   # trunnion cheeks
	L.cylz(pt, Tr, -0.32, 0.0, 0.12, 0.3, 0.1, L.rp(DARK), 8, {}, 0.06)   # seeker head on the turntable
	M.dpx(pt, Tr, Vector3(-0.22, 0.0, 0.24), Color8(255, 140, 40), Vector3(1, 0, 0.4))
	var Tp := M.sub(Tr, Vector3(0, 0, 0.42), 0.0, 0.45)   # launcher pod pitched up
	L.bx(pt, Tp, -0.7, 0.7, -0.42, 0.42, -0.22, 0.22, L.rp(CGH), Vector3(0.18, 0.12, 0.08))   # chamfered pod
	M.dline(pt, Tp, Vector3(-0.68, -0.43, 0.0), Vector3(0.68, -0.43, 0.0), CGD, Vector3(0, -1, 0))   # side rails
	M.dline(pt, Tp, Vector3(-0.68, 0.43, 0.0), Vector3(0.68, 0.43, 0.0), CGD, Vector3(0, 1, 0))
	M.dpoly(pt, Tp, [Vector3(-0.71, -0.25, -0.12), Vector3(-0.71, 0.25, -0.12), Vector3(-0.71, 0.25, 0.12), Vector3(-0.71, -0.25, 0.12)], HOLE, Vector3(-1, 0, 0))   # blast vent
	M.dpoly(pt, Tp, [Vector3(-0.45, -0.18, 0.23), Vector3(0.25, -0.18, 0.23), Vector3(0.25, 0.18, 0.23), Vector3(-0.45, 0.18, 0.23)], TEAMG, Vector3(0, 0, 1), true)
	var fired := 2 if f(a, "aa_fire") > 0.0 else 0
	var n := 0
	for j in 2:   # 3 x 2 tubes in the front cap: loaded tubes show a white nose, fired tubes are dark
		for i in 3:
			var m := Vector3(0.71, -0.24 + i * 0.24, -0.08 + j * 0.16)
			M.dpx(pt, Tp, m, HOLE, Vector3(1, 0, 0))
			if n >= fired:
				M.dpx(pt, Tp, m + Vector3(0.01, 0.0, 0.02), WHITE, Vector3(1, 0, 0))
			n += 1
	if fired > 0:   # two missiles away in quick succession, smoke curving up toward the target
		var pm := M.part(S, 1.5)
		for k in 2:
			var m0 := Vector3(0.75, -0.24 + k * 0.24, -0.08)
			var pts: Array = []
			for i in 7:
				var t := (i + 1) / 7.0
				var sc := 0.4 if f(a, "fx_short") > 0.0 else 1.0
				pts.append(m0 + Vector3(t * (5.0 - k * 2.2), t * k * 0.5, t * t * (2.8 - k * 1.1)) * sc)
			var prev := m0
			for q: Vector3 in pts:
				M.dline(pm, Tp, prev, q, SMOKE)
				prev = q
			var tip: Vector3 = pts[pts.size() - 1]
			var dir: Vector3 = (tip - pts[pts.size() - 2]).normalized()
			L.rod(pm, Tp, tip - dir * 0.6, tip, 0.05, L.rp(WHITE), 5)
			V._flash(pm, Tp, tip - dir * 0.62, -dir, 0.8)


# ------------------------------------------------------------------ parked: four legs off the pylon roots
## Heavy landing gear, four legs (owner 2026-12-09: stockier for the weight, advanced, functional, realistic; must fold
## seamlessly into the hull for take-off and flight). Each leg is an oleo-pneumatic shock strut: a thick cylinder with
## collars over a polished piston, a scissor torque link, a folding side brace with its retraction jack, a drag brace,
## a hydraulic line, a ball-jointed footpad with a rubber sole. Retraction (gear 1 -> 0): the piston compresses, the
## leg swings FORWARD about its trunnion and up into a bay in the belly (front legs along the cabin pod's lower
## chamfer, rear legs under the spine ahead of the rear wings, clear of the clamps), the pad tucks under the strut,
## then two clamshell doors close flush. Stowed, only the door seams show.
const GEAR := [[4.6, 1.0, 1.35, -0.45, "pod"], [4.6, -1.0, 1.35, -0.45, "pod"], [-4.9, 1.0, 1.3, 0.15, "spine"], [-4.9, -1.0, 1.3, 0.15, "spine"]]   # [f, side, trunnion r, trunnion z, bay surface]
const CHROME := Color8(176, 182, 178)
const STOW := 2.2   # folded strut length, trunnion to knuckle


static func _gear_down(a: Dictionary) -> float:
	return clampf(f(a, "gear", 1.0 if f(a, "legs") > 0.0 else 0.0), 0.0, 1.0)


## A point on the belly surface where gear bay `kind` sits: the cabin pod's lower chamfer facet, or the spine floor.
static func _belly(kind: String, fx: float, r: float) -> Vector3:
	if kind == "spine":
		return Vector3(fx, r, -0.01)
	var secs := [[2.9, 1.69, 0.55, 1.35], [3.4, 1.94, 0.45, 1.6], [6.5, 2.0, 0.35, 1.65], [7.9, 1.69, 0.15, 1.35]]
	var q: Array = secs[0]
	for i in secs.size() - 1:
		var a0: Array = secs[i]
		var a1: Array = secs[i + 1]
		if fx >= float(a0[0]) and fx <= float(a1[0]):
			var t := (fx - float(a0[0])) / (float(a1[0]) - float(a0[0]))
			q = [fx, lerpf(a0[1], a1[1], t), lerpf(a0[2], a1[2], t), lerpf(a0[3], a1[3], t)]
	if fx > 7.9:
		q = secs[3]
	var ri: float = cos(deg_to_rad(67.5)) * float(q[1])
	var ro: float = cos(deg_to_rad(22.5)) * float(q[1])
	var zi: float = float(q[2]) - sin(deg_to_rad(67.5)) * float(q[3])
	var zo: float = float(q[2]) - sin(deg_to_rad(22.5)) * float(q[3])
	var t2 := clampf((absf(r) - ri) / (ro - ri), -0.2, 1.2)
	return Vector3(fx, r, lerpf(zi, zo, t2) - 0.02)


## The two clamshell doors of one bay; open 0 = shut flush (seams only), 1 = hanging open beside the leg.
static func _bay_doors(pt: Dictionary, T: Dictionary, e: Array, open: float) -> void:
	var fe: float = e[0]
	var s: float = e[1]
	var kind: String = e[4]
	var f0 := fe - 0.45
	var f1 := fe + STOW + 0.5
	var rc := float(e[2])
	var ri := s * (rc - 0.72)
	var ro := s * (rc + 0.72)
	var rm := s * rc
	if open <= 0.0:   # flush: outline, centre seam, hinge marks
		var q := [_belly(kind, f0, ri), _belly(kind, f1, ri), _belly(kind, f1, ro), _belly(kind, f0, ro)]
		_hatch(pt, T, q, Vector3(0, 0, -1))
		M.dline(pt, T, _belly(kind, f0, rm), _belly(kind, f1, rm), SEAM, Vector3(0, 0, -1))
		for k in 3:
			var fx := lerpf(f0, f1, 0.2 + k * 0.3)
			M.dpx(pt, T, _belly(kind, fx, ri), RIVET, Vector3(0, 0, -1))
			M.dpx(pt, T, _belly(kind, fx, ro), RIVET, Vector3(0, 0, -1))
		return
	var th := deg_to_rad(84.0) * open
	for hinge: float in [ri, ro]:   # each door swings down about its long outer edge
		var toward := signf(rm - hinge)
		var w := 0.72
		var h0 := _belly(kind, f0, hinge)
		var h1 := _belly(kind, f1, hinge)
		var off := Vector3(0, toward * cos(th) * w, -sin(th) * w)
		M.prism(pt, T, [h0, h1, h1 + off, h0 + off], Vector3(0, -toward * 0.04, 0), L.rp(CGH))
		M.dline(pt, T, h0 + off * 0.92 + Vector3(0.1, 0, 0), h1 + off * 0.92 - Vector3(0.1, 0, 0), HAZ, Vector3(0, -toward, 0))   # door edge stripe
		L.rod(pt, T, h0.lerp(h1, 0.5), h0.lerp(h1, 0.5) + off * 0.6 + Vector3(0, 0, 0.0), 0.03, L.rp(CHROME), 3)   # door jack


static func _legs(S: Array, T: Dictionary, zs: float, gd := 1.0) -> void:
	var pt := M.part(S, 1)
	var t := 1.0 - gd   # 0 = down, 1 = stowed
	var ease := t * t * (3.0 - 2.0 * t)
	for e: Array in GEAR:
		var fe: float = e[0]
		var s: float = e[1]
		_bay_doors(pt, T, e, clampf((1.0 - t) / 0.18, 0.0, 1.0))
		if t >= 0.97:   # inside the bay: hidden behind the closing doors
			continue
		var aft := 1.0 if fe > 0.0 else -1.0
		var top := Vector3(fe, s * float(e[2]), float(e[3]))
		var kd := Vector3(fe + 0.25 * aft, s * 3.05, -zs + 0.55)   # knuckle with the gear down
		var ku := top + Vector3(STOW, 0.0, -0.05)                  # knuckle folded forward into the bay
		var dd := (kd - top).normalized()
		var du := (ku - top).normalized()
		var dir := dd.slerp(du, ease)
		var ln := lerpf(top.distance_to(kd), STOW, ease)
		var knuckle := top + dir * ln
		var d := knuckle - top
		var hb := top + d * lerpf(0.66, 0.86, ease)   # the piston slides home as the leg folds
		L.cylz(pt, T, top.x, top.y, top.z - 0.2, top.z + 0.05, 0.44, L.rp(STEEL_D), 12)   # trunnion block
		L.rod(pt, T, top, hb, 0.31, L.rp(CGD), 12)   # shock-strut cylinder
		L.rod(pt, T, hb - d.normalized() * 0.14, hb, 0.35, L.rp(STEEL_D), 12)   # gland nut
		L.rod(pt, T, top + d * 0.2, top + d * 0.26, 0.34, L.rp(STEEL_D), 12)   # upper collar
		L.rod(pt, T, hb, knuckle, 0.19, L.rp(CHROME), 10)   # polished piston
		M.dline(pt, T, top + Vector3(0, s * 0.27, -0.2), hb + Vector3(0, s * 0.27, 0.1), Color8(30, 30, 30))   # hydraulic line
		var fw := Vector3(0.3, 0, 0).rotated(Vector3(0, 0, 1), 0.0) * aft
		var el := hb.lerp(knuckle, 0.5) + fw * 1.9
		L.beam(pt, T, hb + fw, el, 0.08, 0.1, L.rp(STEEL_D))   # scissor torque link
		L.beam(pt, T, el, knuckle + fw + Vector3(0, 0, 0.1), 0.08, 0.1, L.rp(STEEL_D))
		L.cylr(pt, T, el.x, el.z, el.y - 0.06, el.y + 0.06, 0.07, L.rp(DARK), 6)
		var bh := Vector3(fe - 0.2 * aft, s * (float(e[2]) - 0.55), float(e[3]) + 0.05)   # side brace hinge inside the bay
		var bc := top + d * 0.42
		var bk := bh.lerp(bc, 0.5) + Vector3(0.0, 0.0, -0.25 * (1.0 - ease)) + Vector3(0.25 * ease, 0, 0)
		L.beam(pt, T, bh, bk, 0.14, 0.14, L.rp(CGH))
		L.beam(pt, T, bk, bc, 0.14, 0.14, L.rp(CGH))
		L.cylr(pt, T, bk.x, bk.z, bk.y - 0.1, bk.y + 0.1, 0.1, L.rp(STEEL_D), 8)
		L.rod(pt, T, bh + Vector3(0, 0, 0.12), bc + Vector3(0, -s * 0.05, 0.3), 0.05, L.rp(CHROME), 4)   # retraction jack
		L.beam(pt, T, Vector3(fe - 0.9, s * float(e[2]), float(e[3])), top + d * 0.32, 0.12, 0.12, L.rp(CGH))   # drag brace (folds with the leg)
		var pad := knuckle + Vector3(0, 0, -0.55 * (1.0 - 0.55 * ease))   # the pad tucks up under the strut
		L.bx(pt, T, knuckle.x - 0.2, knuckle.x + 0.2, knuckle.y - 0.2, knuckle.y + 0.2, knuckle.z - 0.15, knuckle.z + 0.12, L.rp(STEEL_D))
		L.cylz(pt, T, pad.x, pad.y, pad.z + 0.24, knuckle.z - 0.12, 0.22, L.rp(STEEL), 10, {}, 0.14)   # ball joint
		L.cylz(pt, T, pad.x, pad.y, pad.z + 0.1, pad.z + 0.32, 0.74, L.rp(CGD), 14, {}, 0.56)   # footpad
		L.cylz(pt, T, pad.x, pad.y, pad.z, pad.z + 0.1, 0.78, L.rp(Color8(34, 34, 34)), 14)   # rubber sole
		for k in 6:   # pad bolts
			var an := TAU * k / 6.0
			M.dpx(pt, T, pad + Vector3(cos(an) * 0.42, sin(an) * 0.42, 0.33), RIVET, Vector3(0, 0, 1))
		M.dpx(pt, T, hb + Vector3(0, s * 0.29, 0.2), HAZ, Vector3(0, s, 0))   # oleo service mark
		if fe > 0.0:
			M.dpx(pt, T, hb + fw * 1.2 + Vector3(0, 0, 0.35), HOT, Vector3(1, 0, -0.2))   # taxi light on the front legs


# ------------------------------------------------------------------ the 4-man squad: door gunners, ropes, on the ground
static func _squad(S: Array, T: Dictionary, a: Dictionary, zs: float) -> void:
	var pt := M.part(S, 1.3)
	var suit: Array = L.rp(Color8(104, 112, 84))
	var helm: Array = L.rp(Color8(60, 66, 60))
	for s: float in [-1.0, 1.0]:   # one trooper standing in each doorway
		L.bx(pt, T, 4.9, 5.25, s * 1.65, s * 1.98, -0.75, -0.05, suit)
		L.bx(pt, T, 4.93, 5.22, s * 1.68, s * 1.95, -0.05, 0.22, helm)
	if f(a, "rope") <= 0.0:
		return
	var s := 1.0
	var top := Vector3(5.6, 2.45, 1.2)
	L.rod(pt, T, Vector3(5.6, 1.9, 1.25), top, 0.05, L.rp(DARK), 3)   # rope bar
	var bot := Vector3(5.6, 2.6, -zs)
	M.dline(pt, T, top, bot, Color8(40, 40, 36))
	for t: float in [0.35, 0.72]:   # two troopers on the rope
		var p := top.lerp(bot, t)
		L.bx(pt, T, p.x - 0.17, p.x + 0.17, p.y - 0.15, p.y + 0.15, p.z - 0.75, p.z - 0.05, suit)
		L.bx(pt, T, p.x - 0.14, p.x + 0.14, p.y - 0.12, p.y + 0.12, p.z - 0.05, p.z + 0.2, helm)
	var g := Vector3(6.4, 3.4, -zs)   # first man down, moving off
	L.bx(pt, T, g.x - 0.17, g.x + 0.17, g.y - 0.15, g.y + 0.15, g.z, g.z + 0.7, suit)
	L.bx(pt, T, g.x - 0.14, g.x + 0.14, g.y - 0.12, g.y + 0.12, g.z + 0.7, g.z + 0.95, helm)


static func _flares(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1.4)
	for s: float in [-1.0, 1.0]:
		var p := Vector3(-8.0, s * 1.0, 0.9)
		for i in 4:
			var q := Vector3(-9.0 - i * 1.3, s * (1.3 + i * 0.9), 0.4 - i * 0.75)
			M.dline(pt, T, p, q, SMOKE)
			M.dpx(pt, T, q, WHITE)
			M.dpx(pt, T, q + Vector3(0.1, 0, 0), HOT)
			M.dpx(pt, T, q + Vector3(0, 0, -0.1), AMBER)
			p = q


static func _dust(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 0.0, -0.5)
	for k: Array in [[4.2, 2.6], [5.6, 3.6]]:
		var pts: Array = []
		for i in 18:
			pts.append(Vector3(cos(TAU * i / 18.0) * k[0], sin(TAU * i / 18.0) * k[1], 0.05))
		M.dpoly(pt, T, pts, DUST, Vector3(0, 0, 1))


# ================================================================== ANVIL DROP FACILITY (12 x 10 tiles)
## The Anvil Dropship's dedicated home (owner 2026-12-09: "drop facility"; two Anvils per facility, a launch pad each,
## a fuel robot and charge station per pad, a maintenance bay per pad; AA post removed, pads enlarged to 24 m for
## clearance on every side, owner 2026-12-09). 16 x 11 tile plot: 64 x 44 m at 4 m per tile. Plot axes: +f front
## (lower right on screen), +r right (lower left). Parts:
##   maintenance bays  one beyond each pad's outer end (f 26.4..31.2 either side): the rail gantry and the pad's two
##                     Repair Mites park here, off the landing area, so the Anvils land and lift with clear pads
##   two launch pads   24 x 24 m each (6 x 6 tiles), centred f -14 and f +14, r -12.4, the Anvil centred on its pad
##                     (about 1.7 m clear at nose and tail, 4.7 m either side): four thruster plates, the cradle box a vehicle
##                     is driven into for pick-up, blast deflector behind, control booth, fire cart, windsock
##   taxi lane         r 0..5, the whole width of the plot
##   vehicle apron     28 x 10 m, r 5..15, f -23..5: seven 4 m bay columns (one tile each), vehicles drive straight in
##                     (painted arrows on the lane and in each bay mouth; no kerbs or wheel stops). A standard vehicle (battle tank, MLRS, APC) takes one column; a large vehicle (Heavy
##                     Battle Mech) takes a marked pair (columns 1+2 or 3+4, yellow, dashed middle line). Hard cap:
##                     five vehicles: 2 mechs + 3 standard, or 5 tanks / MLRS, or any mix up to five that fits
##   fuel station      ONE joined twin station in the front-right corner (f 6.4..23.6, r 5..19.8): a two-bay solar
##                     carport (one bay per robot), a shared bulk fuel tank in a spill kerb, a twin-hose dispenser
##                     island between the bays, a shared power room (two battery cabinets, inverter), a five-panel
##                     ground array, bollards, floodlights, extinguishers. Each robot still serves its own pad.
const BAYS := [-21.0, -17.0, -13.0, -9.0, -5.0, -1.0, 3.0]   # bay column centres (f); bays run r 5..15
const AP0 := -23.0                                             # apron west edge (first bay line)
const PADS := [Vector3(-14.0, -12.4, 0.0), Vector3(14.0, -12.4, 0.0)]   # launch pad centres (24 x 24 m pads)
const PH := 11.6                                                        # pad half-size (concrete), metres
const SHIP_OFF := Vector3(0.6, 0.0, 0.0)                                # Anvil centred on its pad (nose 9.7, tail -10.9)
const STN := Vector3(15.0, 12.4, 0.2)                                 # joined twin fuel station centre
const MITES := [Vector3(14.6, 7.0, 0.0), Vector3(14.6, 3.6, 0.0)]     # Repair Mite charge plates (pad local, mirrored per pad: in the maintenance bay)
const GPARK := 15.0                                                    # gantry parking position, pad local, toward the outer end
const GHALF := 12.1                                                    # gantry half-span: legs on rails just outside the pad edges
const DOCK := [Vector3(-3.0, -4.4, 0.0), Vector3(3.0, -4.4, 0.0)]       # robot charge bays (station local)
const SOLAR := Color8(38, 56, 92)
const SOLAR_L := Color8(86, 116, 160)
const PALE_T := Color8(196, 196, 184)
const ASPH := Color8(64, 66, 66)
const CONC := Color8(128, 130, 124)
const ORANGE := Color8(255, 140, 40)


## cfg: ships = [pad 1, pad 2], each "", "parked", "loading", "liftoff" (gear folding) or "repair" (parked, damaged,
## gantry over it, both repair drones at work); robots = [robot 1, robot 2], each "dock" or "fuel" (fuel = refuelling its pad's parked
## dropship); park = [[kind, first bay column], ...].
static func complex(S: Array, T: Dictionary, cfg := {}) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -31.85, 31.85, -24.85, 19.85, 0.0, 0.12, L.rp(Color8(88, 98, 64)), Vector3.ZERO, {"edge": false})
	L.bx(gr, T, -31.4, 31.4, -24.6, 19.4, 0.0, 0.2, L.rp(ASPH))   # asphalt hardstand
	for k in 2:   # maintenance bay beyond each pad's outer end: gantry and Repair Mites park here, off the landing area
		var sg := -1.0 if k == 0 else 1.0
		var b0 := sg * 26.4
		var b1 := sg * 31.2
		var r0 := -24.2
		var r1 := -0.6
		for e: Array in [[b0, r0, b1, r0], [b1, r0, b1, r1], [b1, r1, b0, r1], [b0, r1, b0, r0]]:
			M.dline(gr, T, Vector3(e[0], e[1], 0.22), Vector3(e[2], e[3], 0.22), HAZ, Vector3(0, 0, 1))
		for i in 11:   # hatching: keep clear of the pad
			var rr := -23.2 + i * 2.1
			M.dline(gr, T, Vector3(b0, rr, 0.22), Vector3(b0 + sg * 1.2, rr + 1.2, 0.22), HAZ, Vector3(0, 0, 1))
	_blast_wall(S, T)
	for k in 2:   # gantry rails just outside both long edges of each pad, running on into its maintenance bay
		var f0 := 1.5 if k == 1 else -31.4
		var f1 := 31.4 if k == 1 else -1.5
		var pr: float = (PADS[k] as Vector3).y
		for rr: float in [pr - GHALF, pr + GHALF]:
			L.bx(gr, T, f0, f1, rr - 0.08, rr + 0.08, 0.2, 0.32, L.rp(STEEL))
			for fx: float in [f0, f1]:
				L.bx(gr, T, fx - 0.2, fx + 0.2, rr - 0.25, rr + 0.25, 0.2, 0.7, L.rp(HAZ))   # rail end stops
	for pc: Vector3 in PADS:
		_landing_pad(S, M.sub(T, pc))
	_apron(S, T)
	for i in 16:   # taxi lane centre line
		M.dline(gr, T, Vector3(-31.0 + i * 4.0, 2.5, 0.22), Vector3(-29.0 + i * 4.0, 2.5, 0.22), HAZ, Vector3(0, 0, 1))
	_lane_arrows(S, T)
	_station(S, M.sub(T, STN))
	var ships: Array = cfg.get("ships", ["", ""])
	var robots: Array = cfg.get("robots", ["dock", "dock"])
	var units := bool(cfg.get("units", true))   # false: the building only (robots, Mites and ships are separate unit sprites)
	for k in 2:
		var pc: Vector3 = PADS[k]
		var ship := String(ships[k])
		var zs := 3.2
		if String(robots[k]) == "fuel" and ship == "parked":   # beside its parked dropship, hose up to the fuel port
			var port := pc + SHIP_OFF + Vector3(-3.5, 1.5, zs + 0.24 + 0.75)
			var at := pc + SHIP_OFF + Vector3(-3.4, 5.7, 0.2)
			var dl := port - at
			fuel_robot(S, M.sub(T, at, PI), {"hose": Vector3(-dl.x, -dl.y, dl.z)})   # target in the robot's own axes (turned 180)
		elif units:   # backed onto its charger in its own bay of the twin carport
			fuel_robot(S, M.sub(T, STN + DOCK[k], -PI * 0.5), {"charging": 1.0})
		var Tp := M.sub(T, pc + SHIP_OFF + Vector3(0, 0, 0.24))
		var sg := -1.0 if k == 0 else 1.0
		var gpos := sg * GPARK   # gantry parked in the maintenance bay, clear of the landing area
		if ship == "parked":
			anvil(S, Tp, {"cargo": "", "zs": zs, "legs": 1.0, "ship": k + 1})
		elif ship == "loading":
			anvil(S, Tp, {"cargo": "tank", "zs": 2.5, "tz": 0.0, "ship": k + 1})
		elif ship == "repair":
			anvil(S, Tp, {"cargo": "", "zs": zs, "legs": 1.0, "ship": k + 1, "dmg": 1.0})
			gpos = -4.9 + SHIP_OFF.x   # rolled over the damaged rear thrusters
		elif ship == "liftoff":
			anvil(S, Tp, {"cargo": "", "zs": 5.4, "gear": 0.45, "ship": k + 1, "move": 0.15})
		gantry(S, M.sub(T, pc + Vector3(gpos, 0, 0.2)), {"hook": 0.55 if ship == "repair" else 0.0, "half": GHALF, "work": 1.0 if ship == "repair" else 0.0})
		for j in 2:   # two repair drones per pad
			var mp: Vector3 = MITES[j]
			var mc: Vector3 = pc + Vector3(sg * mp.x, mp.y, 0.0) + Vector3(0, 0, 0.12)
			_mite_plate(S, M.sub(T, mc))
			if ship == "repair":   # at work: one on the rear-right thruster, one on the rear-left leg
				# one under the rear-right thruster reaching up to its nozzle, one at the rear-left leg's strut
				var wk := [Vector3(-4.2, 2.6, 0.24), Vector3(-6.6, -2.4, 0.24)]
				var tg := [Vector3(1.55, 0.7, 2.6), Vector3(1.6, 0.1, 1.5)]
				repair_mite(S, M.sub(T, pc + SHIP_OFF + (wk[j] as Vector3), PI * 0.5 if j == 0 else 0.0), {"work": tg[j]})
			elif units:
				repair_mite(S, M.sub(T, mc, PI if k == 1 else 0.0), {})   # nose toward its pad
	var park: Array = cfg.get("park", [])
	for e: Array in park:
		_park(S, T, String(e[0]), int(e[1]))


static func _park(S: Array, T: Dictionary, kind: String, col: int) -> void:
	var yaw := PI * 0.5   # driven straight in, nose to the back line
	match kind:
		"mech":
			var fc: float = (float(BAYS[col]) + float(BAYS[col + 1])) * 0.5
			V.heavy_mech(S, M.sub(T, Vector3(fc, 10.0, 0.2), yaw))
		"tank":
			AR.hunter_tank(S, M.sub(T, Vector3(BAYS[col], 9.6, 0.2), yaw), {})
		"laser":
			AR.laser_tank(S, M.sub(T, Vector3(BAYS[col], 9.6, 0.2), yaw), {})
		"mlrs":
			AR.mlrs(S, M.sub(T, Vector3(BAYS[col], 9.8, 0.2), yaw), {})
		"apc":
			V.apc(S, M.sub(T, Vector3(BAYS[col], 9.8, 0.2), yaw))


static func _landing_pad(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	var h := PH
	var e0 := PH - 0.4   # painted edge line
	L.bx(gr, T, -h, h, -h, h, 0.0, 0.24, L.rp(CONC))
	var z := 0.27
	for i in 9:
		var o := -h + (i + 1) * (2.0 * h / 10.0)
		M.dline(gr, T, Vector3(o, -h, z), Vector3(o, h, z), Color8(108, 110, 106), Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(-h, o, z), Vector3(h, o, z), Color8(108, 110, 106), Vector3(0, 0, 1))
	for e: Array in [[-e0, -e0, e0, -e0], [e0, -e0, e0, e0], [e0, e0, -e0, e0], [-e0, e0, -e0, -e0]]:
		M.dline(gr, T, Vector3(e[0], e[1], z), Vector3(e[2], e[3], z), WHITE, Vector3(0, 0, 1))
	for e: Array in ENG:   # thruster circles: heat-resistant plates with a hazard ring, under the centred ship
		var c := Vector3(float(e[0]) + SHIP_OFF.x, float(e[1]) * ER, z)
		var plate: Array = []
		for k in 20:
			plate.append(c + Vector3(cos(TAU * k / 20.0), sin(TAU * k / 20.0), 0) * 1.6)
		M.dpoly(gr, T, plate, Color8(98, 100, 98), Vector3(0, 0, 1))
		for k in 28:
			var a0 := TAU * k / 28.0
			var a1 := TAU * (k + 1) / 28.0
			M.dline(gr, T, c + Vector3(cos(a0), sin(a0), 0) * 1.75, c + Vector3(cos(a1), sin(a1), 0) * 1.75, HAZ, Vector3(0, 0, 1))
	var cx := SHIP_OFF.x
	for i in 24:   # cradle box: the vehicle to be lifted parks inside it
		var t0 := cx - 3.6 + i * 0.3
		M.dline(gr, T, Vector3(t0, -2.2, z), Vector3(t0 + 0.15, -2.2, z), HAZ if i % 2 == 0 else DARK, Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(t0, 2.2, z), Vector3(t0 + 0.15, 2.2, z), HAZ if i % 2 == 0 else DARK, Vector3(0, 0, 1))
	M.dline(gr, T, Vector3(cx - 3.6, -2.2, z), Vector3(cx - 3.6, 2.2, z), HAZ, Vector3(0, 0, 1))
	M.dline(gr, T, Vector3(cx + 3.6, -2.2, z), Vector3(cx + 3.6, 2.2, z), HAZ, Vector3(0, 0, 1))
	M.dpoly(gr, T, [Vector3(e0 - 1.4, -0.8, z), Vector3(e0 + 0.0, 0.0, z), Vector3(e0 - 1.4, 0.8, z)], HAZ, Vector3(0, 0, 1))   # nose arrow
	for i in 13:
		var o := -e0 + i * (2.0 * e0 / 12.0)
		for e: Array in [[o, -e0 + 0.2], [o, e0 - 0.2], [-e0 + 0.2, o], [e0 - 0.2, o]]:
			M.dpx(gr, T, Vector3(e[0], e[1], z + 0.03), Color8(120, 214, 176), Vector3(0, 0, 1))   # edge lights
	var kit := M.part(S, 1)
	L.bx(kit, T, -h - 0.3, -h + 0.35, -h + 0.8, h - 0.8, 0.2, 2.1, L.rp(STEEL_D), Vector3(0.0, 0.5, 0.0))   # blast deflector behind the pad
	M.dline(kit, T, Vector3(-h + 0.35, -h + 1.2, 1.2), Vector3(-h + 0.35, h - 1.2, 1.2), HAZ, Vector3(1, 0, 0))
	L.bx(kit, T, h - 1.9, h - 0.2, -h + 0.1, -h + 2.0, 0.24, 2.4, L.rp(CGD), Vector3(0.1, 0.1, 0.1))   # pad control booth
	M.dpoly(kit, T, [Vector3(h - 0.18, -h + 0.4, 1.3), Vector3(h - 0.18, -h + 1.7, 1.3), Vector3(h - 0.18, -h + 1.7, 2.0), Vector3(h - 0.18, -h + 0.4, 2.0)], GLASS, Vector3(1, 0, 0))
	M.dpoly(kit, T, [Vector3(h - 1.8, -h + 0.2, 2.42), Vector3(h - 0.3, -h + 0.2, 2.42), Vector3(h - 0.3, -h + 1.9, 2.42), Vector3(h - 1.8, -h + 1.9, 2.42)], TEAMG, Vector3(0, 0, 1), true)
	L.bx(kit, T, -h + 0.7, -h + 1.3, -h + 0.1, -h + 0.9, 0.24, 1.0, L.rp(RED))   # fire cart
	L.rod(kit, T, Vector3(-h, -h, 0.0), Vector3(-h, -h, 5.0), 0.06, L.rp(STEEL), 3)   # windsock
	M.cyl(kit, T, Vector3(-h, -h + 0.7, 4.8), Vector3(0, 1, 0), 0.32, 0.7, 6, L.rp(Color8(226, 120, 40)), {"edge": false}, 0.0, 0.12)
	M.dpx(kit, T, Vector3(-h, -h, 5.1), RED)


static func _apron(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	var z := 0.23
	var up := Vector3(0, 0, 1)
	L.bx(gr, T, AP0 - 0.4, AP0 + 28.4, 4.6, 15.6, 0.0, 0.21, L.rp(Color8(118, 120, 114)))   # concrete apron, flush
	for i in 8:   # bay lines, one tile apart; heavy pairs (bays 1+2, 3+4) yellow with a dashed middle line
		var fl := AP0 + i * 4.0
		var heavy := i <= 4
		if i == 1 or i == 3:
			for k in 5:
				M.dline(gr, T, Vector3(fl, 5.5 + k * 2.0, z), Vector3(fl, 6.5 + k * 2.0, z), HAZ, up)
		else:
			M.dline(gr, T, Vector3(fl, 5.2, z), Vector3(fl, 15.0, z), HAZ if heavy else WHITE, up)
	M.dline(gr, T, Vector3(AP0, 15.0, z), Vector3(AP0 + 28.0, 15.0, z), WHITE, up)   # back line
	for i in 7:   # drive-in arrow in each bay mouth, bay number dots
		var fc: float = BAYS[i]
		if i == 0 or i == 2:   # heavy pairs get one big arrow centred on the pair
			_arrow(gr, T, Vector3(fc + 2.0, 6.0, z + 0.01), Vector2(0, 1), 3.0, 1.4, HAZ)
		elif i >= 4:
			_arrow(gr, T, Vector3(fc, 6.0, z + 0.01), Vector2(0, 1), 2.6, 1.0, WHITE)
		for k in i + 1:
			if k < 4:
				M.dpx(gr, T, Vector3(fc - 0.6 + k * 0.4, 13.8, z + 0.01), WHITE, up)
	var kit := M.part(S, 1)
	for fl: float in [AP0 - 0.4, AP0 + 28.4]:   # light masts at the apron ends
		L.rod(kit, T, Vector3(fl, 15.4, 0.2), Vector3(fl, 15.4, 6.0), 0.08, L.rp(STEEL), 4)
		L.bx(kit, T, fl - 0.3, fl + 0.3, 15.1, 15.4, 5.8, 6.1, L.rp(DARK))
		M.dpx(kit, T, Vector3(fl, 15.05, 5.9), HOT, Vector3(0, -1, -0.3))


## A painted ground arrow: base at p, pointing along d (f, r), total length ln, shaft width w.
static func _arrow(pt: Dictionary, T: Dictionary, p: Vector3, d: Vector2, ln: float, w: float, col: Color) -> void:
	var u := Vector3(d.x, d.y, 0).normalized()
	var v := Vector3(-u.y, u.x, 0)
	var sh := ln * 0.55
	M.dpoly(pt, T, [p - v * w * 0.25, p + u * sh - v * w * 0.25, p + u * sh + v * w * 0.25, p + v * w * 0.25], col, Vector3(0, 0, 1))   # shaft
	M.dpoly(pt, T, [p + u * sh - v * w * 0.6, p + u * ln, p + u * sh + v * w * 0.6], col, Vector3(0, 0, 1))   # head


## Lane markings: flow arrows along the taxi lane, lead-in arrows from the lane onto each pad's cradle box, and the
## fuel robots' lane from the station to the pads.
static func _lane_arrows(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	var z := 0.22
	for fx: float in [-26.0, -14.0, -6.0, 6.0, 26.0]:   # two-way lane: one arrow each way per block
		_arrow(gr, T, Vector3(fx - 1.5, 1.3, z), Vector2(1, 0), 3.0, 1.0, WHITE)
		_arrow(gr, T, Vector3(fx + 1.5, 3.7, z), Vector2(-1, 0), 3.0, 1.0, WHITE)
	for pc: Vector3 in PADS:   # lead-in onto the pad: drive into the cradle box
		_arrow(gr, T, Vector3(pc.x + SHIP_OFF.x, -0.2, 0.28), Vector2(0, -1), 4.0, 1.6, HAZ)
	for i in 6:   # robot route: dashed amber line from the station along the lane edge
		M.dline(gr, T, Vector3(6.5 + i * 2.6, 4.6, z), Vector3(7.7 + i * 2.6, 4.6, z), ORANGE, Vector3(0, 0, 1))


# ------------------------------------------------------------------ automated fuel robot
## Tracked robot fuel bowser (no crew). Running gear: two rubber tracks behind armoured side skirts with road-wheel
## hubs. Hull: chamfered lower body with panel seams, cooling grilles, an emergency-stop button each side, a striped
## front bumper with four ultrasonic sensors and two headlamps, tow eyes front and back. Tank: one big fuel tank on
## saddles with two straps, weld bands, a filler cap and vent, a level gauge on the rear dish, a hazard placard and the
## team mark. Main sensor: a pan-tilt sensor head on a neck at the front: chamfered pod, a visor hood, one large
## ORANGE lens (dark bezel, orange iris, bright centre glint) ringed by six small IR emitters, a depth-camera slit
## under it and a spinning lidar puck on top. Mast with an amber beacon and a whip aerial. Rear: hose reel with the
## coiled delivery hose, charge socket with status lamp, tail lamps. Arm: two links with a hydraulic ram on the first,
## joint caps, the hose clipped along it to the coupling. Pose: hose = local target point for the coupling;
## charging = parked on its charger.
static func fuel_robot(S: Array, T: Dictionary, a := {}) -> void:
	L.tracks(S, T, -1.7, 1.7, 0.72, 0.36, 0.55)
	var pt := M.part(S, 1)
	var dk: Array = L.rp(CGD)
	# ---- side skirts with road-wheel hubs
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -1.8, 1.8, s * 0.92 - 0.04, s * 0.92 + 0.04, 0.3, 0.64, L.rp(CGH), Vector3(0.12, 0.12, 0.0))
		for i in 4:
			var fx := -1.2 + i * 0.8
			L.cylr(pt, T, fx, 0.22, s * 0.95, s * 0.99, 0.13, L.rp(STEEL_D), 8)   # hub below the skirt
			M.dpx(pt, T, Vector3(fx, s * 0.97, 0.56), RIVET, Vector3(0, s, 0))   # skirt bolts
		M.dline(pt, T, Vector3(-1.7, s * 0.97, 0.47), Vector3(1.7, s * 0.97, 0.47), SEAM, Vector3(0, s, 0))
	# ---- hull
	L.bx(pt, T, -1.75, 1.75, -0.66, 0.66, 0.3, 0.88, dk, Vector3(0.15, 0.1, 0.05))
	for s: float in [-1.0, 1.0]:
		for fx: float in [-0.9, 0.3]:
			M.dline(pt, T, Vector3(fx, s * 0.67, 0.35), Vector3(fx, s * 0.67, 0.85), SEAM, Vector3(0, s, 0))   # panel seams
		for i in 5:   # cooling grille
			M.dline(pt, T, Vector3(-1.55 + i * 0.1, s * 0.67, 0.45), Vector3(-1.55 + i * 0.1, s * 0.67, 0.78), DARK, Vector3(0, s, 0))
		M.dpx(pt, T, Vector3(0.75, s * 0.67, 0.72), HAZ, Vector3(0, s, 0))   # emergency stop: red button in a yellow ring
		M.dpx(pt, T, Vector3(0.75, s * 0.68, 0.7), RED, Vector3(0, s, 0))
		for i in 3:   # stencil
			M.dline(pt, T, Vector3(-0.6 + i * 0.12, s * 0.67, 0.42), Vector3(-0.53 + i * 0.12, s * 0.67, 0.42), STENCIL, Vector3(0, s, 0))
	# ---- front bumper, ultrasonic sensors, headlamps, tow eyes
	L.bx(pt, T, 1.75, 1.95, -0.78, 0.78, 0.24, 0.46, L.rp(CGD))
	for i in 8:
		M.dpoly(pt, T, [Vector3(1.96, -0.78 + i * 0.195, 0.26), Vector3(1.96, -0.68 + i * 0.195, 0.26), Vector3(1.96, -0.68 + i * 0.195, 0.44),
			Vector3(1.96, -0.78 + i * 0.195, 0.44)], HAZ if i % 2 == 0 else DARK, Vector3(1, 0, 0))
	for k: float in [-0.45, -0.15, 0.15, 0.45]:
		M.dpx(pt, T, Vector3(1.97, k, 0.35), Color8(26, 26, 26), Vector3(1, 0, 0))   # ultrasonic sensors
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(1.9, s * 0.58, 0.6), WHITE, Vector3(1, 0, 0.2))   # headlamps, low and wide
		L.rod(pt, T, Vector3(1.95, s * 0.35, 0.3), Vector3(2.08, s * 0.35, 0.3), 0.04, L.rp(STEEL), 4)   # tow eyes
		L.rod(pt, T, Vector3(-1.95, s * 0.35, 0.3), Vector3(-1.82, s * 0.35, 0.3), 0.04, L.rp(STEEL), 4)
	# ---- fuel tank on saddles
	for fx: float in [-1.2, 0.4]:
		L.bx(pt, T, fx - 0.12, fx + 0.12, -0.55, 0.55, 0.85, 1.05, L.rp(STEEL_D))
	L.cylf(pt, T, -1.6, 0.85, 0.58, 1.42, L.rp(PALE_T), 14)
	L.cylf(pt, T, -1.7, -1.6, 0.5, 1.42, L.rp(Color8(176, 176, 166)), 14)   # rear dish
	L.cylf(pt, T, 0.85, 0.92, 0.5, 1.42, L.rp(Color8(176, 176, 166)), 14)   # front dish
	for k: float in [-0.8, 0.0]:   # straps
		for i in 16:
			var an := TAU * i / 16.0
			if sin(an) > -0.3:
				M.dpx(pt, T, Vector3(k, cos(an) * 0.6, 1.42 + sin(an) * 0.6), DARK, Vector3(0, cos(an), sin(an)))
	for i in 16:   # weld band
		var an := TAU * i / 16.0
		M.dpx(pt, T, Vector3(-0.4, cos(an) * 0.59, 1.42 + sin(an) * 0.59), Color8(160, 160, 150), Vector3(0, cos(an), sin(an)))
	for s: float in [-1.0, 1.0]:   # hazard placard (diamond) and the team mark on the tank sides
		var c := Vector3(-1.15, s * 0.6, 1.45)
		M.dpoly(pt, T, [c + Vector3(0, 0, 0.18), c + Vector3(0.18, 0, 0), c + Vector3(0, 0, -0.18), c + Vector3(-0.18, 0, 0)], ORANGE, Vector3(0, s, 0))
		M.dpoly(pt, T, [Vector3(0.15, s * 0.59, 1.35), Vector3(0.65, s * 0.59, 1.35), Vector3(0.65, s * 0.57, 1.62), Vector3(0.15, s * 0.57, 1.62)], TEAMG,
			Vector3(0, s, 0.3), true)
	L.cylz(pt, T, -0.5, 0.0, 1.98, 2.14, 0.13, L.rp(HAZ), 8)   # filler cap
	L.rod(pt, T, Vector3(-1.1, 0.25, 1.98), Vector3(-1.1, 0.25, 2.25), 0.03, L.rp(STEEL_D), 3)   # vent
	M.dpx(pt, T, Vector3(-1.72, 0.0, 1.5), WHITE, Vector3(-1, 0, 0))   # level gauge on the rear dish
	M.dline(pt, T, Vector3(-1.73, 0.0, 1.5), Vector3(-1.73, 0.06, 1.56), RED, Vector3(-1, 0, 0))
	# ---- main sensor head on its pan-tilt neck
	L.cylz(pt, T, 1.3, 0.0, 0.86, 1.02, 0.22, L.rp(STEEL_D), 10)   # neck / pan ring
	L.bx(pt, T, 1.0, 1.76, -0.46, 0.46, 0.98, 1.52, L.rp(CGH), Vector3(0.22, 0.08, 0.08))   # chamfered sensor pod
	M.dline(pt, T, Vector3(1.0, -0.45, 1.22), Vector3(1.6, -0.45, 1.22), SEAM, Vector3(0, -1, 0))
	M.dline(pt, T, Vector3(1.0, 0.45, 1.22), Vector3(1.6, 0.45, 1.22), SEAM, Vector3(0, 1, 0))
	L.bx(pt, T, 1.6, 1.88, -0.36, 0.36, 1.46, 1.53, L.rp(CGD))   # visor hood
	var lc := Vector3(1.775, 0.0, 1.23)   # lens centre, on the pod face
	var bez: Array = []
	var iris: Array = []
	for i in 10:
		var an := TAU * i / 10.0
		bez.append(lc + Vector3(0.0, cos(an) * 0.23, sin(an) * 0.2))
		iris.append(lc + Vector3(0.01, cos(an) * 0.14, sin(an) * 0.12))
	M.dpoly(pt, T, bez, Color8(24, 24, 26), Vector3(1, 0, 0))   # bezel
	M.dpoly(pt, T, iris, ORANGE, Vector3(1, 0, 0))   # orange iris
	M.dpx(pt, T, lc + Vector3(0.02, 0.0, 0.0), Color8(255, 214, 150), Vector3(1, 0, 0))   # centre glint
	M.dpx(pt, T, lc + Vector3(0.02, -0.04, 0.04), WHITE, Vector3(1, 0, 0))
	for i in 6:   # IR emitters round the bezel
		var an := TAU * (i + 0.5) / 6.0
		M.dpx(pt, T, lc + Vector3(0.0, cos(an) * 0.32, sin(an) * 0.24), Color8(110, 40, 30), Vector3(1, 0, 0))
	M.dline(pt, T, lc + Vector3(0.0, -0.14, -0.22), lc + Vector3(0.0, 0.14, -0.22), Color8(24, 24, 26), Vector3(1, 0, 0))   # depth-camera slit
	L.cylz(pt, T, 1.3, 0.0, 1.52, 1.66, 0.14, L.rp(DARK), 10)   # lidar puck
	M.dline(pt, T, Vector3(1.16, 0.0, 1.59), Vector3(1.44, 0.0, 1.59), Color8(80, 84, 90))
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(1.1, s * 0.45, 1.36), Vector3(1.5, s * 0.45, 1.36), Color8(200, 110, 40), Vector3(0, s, 0))   # status strip
	# ---- mast, beacon, whip aerial
	L.rod(pt, T, Vector3(0.75, 0.42, 1.0), Vector3(0.75, 0.42, 2.0), 0.03, L.rp(DARK), 3)
	L.cylz(pt, T, 0.75, 0.42, 2.0, 2.12, 0.06, L.rp(AMBER), 6)
	L.rod(pt, T, Vector3(0.75, -0.42, 1.0), Vector3(0.6, -0.42, 2.5), 0.012, L.rp(DARK), 3)
	# ---- rear: hose reel, charge socket, tail lamps
	L.cylr(pt, T, -1.95, 0.75, -0.45, 0.45, 0.28, L.rp(CGD), 12)   # hose reel drum
	for k in 4:
		var fy := -0.36 + k * 0.24
		M.dline(pt, T, Vector3(-2.2, fy, 0.75), Vector3(-1.95, fy, 1.02), Color8(30, 30, 30), Vector3(-1, 0, 0))   # coiled hose
	L.bx(pt, T, -1.9, -1.76, -0.2, 0.2, 0.36, 0.56, L.rp(DARK))   # charge socket
	M.dpx(pt, T, Vector3(-1.91, 0.0, 0.5), Color8(90, 220, 110) if a.has("charging") else Color8(60, 66, 60), Vector3(-1, 0, 0))
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(-1.77, s * 0.55, 0.7), RED, Vector3(-1, 0, 0))
	# ---- hose arm
	var base := Vector3(-1.2, 0.0, 2.0)
	L.cylz(pt, T, base.x, base.y, 1.95, 2.15, 0.3, L.rp(STEEL_D), 10)   # turntable
	var tgt: Vector3 = a.get("hose", Vector3(0.6, 0.0, 2.3))
	var elbow: Vector3
	if not a.has("hose"):   # folded flat along the tank
		elbow = Vector3(0.4, 0.0, 2.35)
		tgt = Vector3(-0.6, 0.0, 2.3)
	else:   # two links reaching the port: elbow raised over the midpoint
		var mid := (base + tgt) * 0.5
		var half := base.distance_to(tgt) * 0.5
		elbow = mid + Vector3(0, 0, sqrt(maxf(0.2, 3.2 * 3.2 - half * half)) * 0.5)
	L.beam(pt, T, base + Vector3(0, 0, 0.1), elbow, 0.24, 0.24, L.rp(CGH))
	L.beam(pt, T, elbow, tgt, 0.18, 0.18, L.rp(CGH))
	L.rod(pt, T, base + Vector3(0, 0.18, 0.15), base.lerp(elbow, 0.7) + Vector3(0, 0.18, 0.05), 0.06, L.rp(CHROME), 4)   # hydraulic ram
	L.cylr(pt, T, base.x, base.z + 0.12, -0.17, 0.17, 0.14, L.rp(DARK), 8)   # joint caps
	L.cylr(pt, T, elbow.x, elbow.z, elbow.y - 0.16, elbow.y + 0.16, 0.18, L.rp(DARK), 8)
	L.rod(pt, T, tgt, tgt + (tgt - elbow).normalized() * 0.35, 0.09, L.rp(HAZ), 6)   # coupling
	M.dline(pt, T, base + Vector3(0, -0.15, 0.2), elbow + Vector3(0, -0.15, -0.1), Color8(30, 30, 30))   # hose clipped along the arm
	M.dline(pt, T, elbow + Vector3(0, -0.12, -0.1), tgt + Vector3(0, -0.1, -0.05), Color8(30, 30, 30))
	for k in 3:
		M.dpx(pt, T, base.lerp(elbow, 0.25 + k * 0.25) + Vector3(0, -0.15, 0.1), STEEL, Vector3(0, -1, 0))   # hose clips


# ------------------------------------------------------------------ joined twin fuel station (one corner, both robots)
## 17.2 x 14.7 m, local axes as the plot (the robots drive in and out on the -r side, the lane).
##   carport     one open-sided two-bay carport, 11.6 x 4.4 m, roof = one continuous solar panel on a steel frame with a
##               gutter; a charge post with cable reel and status screen at the back of each bay; robots back onto them
##   dispenser   a twin-hose island under the middle of the roof, one hose reel per bay, fed from the bulk tank
##   bulk tank   one shared horizontal fuel tank (11 m) on three saddles in a raised spill kerb, walkway with handrail,
##               ladder, two vents, two manways, level gauge
##   power room  two battery cabinets and an inverter on their own plinth, conduit to the carport and the array
##   array       five ground-frame solar panels across the back
##   safety      bollards at both bay mouths, two floodlight masts, two extinguisher cabinets, warning sign, drain grate
static func _station(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	var up := Vector3(0, 0, 1)
	L.bx(gr, T, -8.6, 8.6, -7.3, 7.4, 0.0, 0.08, L.rp(Color8(118, 120, 114)))   # station slab
	for i in 19:   # drain grate across both bay mouths
		M.dline(gr, T, Vector3(-5.6 + i * 0.6, -6.9, 0.09), Vector3(-5.4 + i * 0.6, -6.9, 0.09), DARK, up)
	for b: float in [-3.0, 3.0]:   # robot parking guides, one pair per bay
		M.dline(gr, T, Vector3(b - 1.4, -7.0, 0.09), Vector3(b - 1.4, -2.6, 0.09), HAZ, up)
		M.dline(gr, T, Vector3(b + 1.4, -7.0, 0.09), Vector3(b + 1.4, -2.6, 0.09), HAZ, up)
	var pt := M.part(S, 1)
	var dk: Array = L.rp(CGD)
	var stl: Array = L.rp(STEEL_D)
	# ---- two-bay solar carport (r -6.4..-2.4)
	for fx: float in [-5.7, 0.0, 5.7]:
		for e: Array in [[fx, -6.3, 3.2], [fx, -2.5, 2.6]]:
			L.bx(pt, T, fx - 0.1, fx + 0.1, e[1] - 0.1, e[1] + 0.1, 0.08, e[2], stl)
			L.bx(pt, T, fx - 0.18, fx + 0.18, e[1] - 0.18, e[1] + 0.18, 0.08, 0.3, L.rp(CONC))   # footing
		L.beam(pt, T, Vector3(fx, -6.5, 3.2), Vector3(fx, -2.3, 2.6), 0.1, 0.12, stl)   # rafter
	for fx: float in [-2.85, 2.85]:
		L.beam(pt, T, Vector3(fx, -6.5, 3.2), Vector3(fx, -2.3, 2.6), 0.08, 0.1, stl)   # intermediate rafters
	L.beam(pt, T, Vector3(-5.8, -6.3, 3.15), Vector3(5.8, -6.3, 3.15), 0.18, 0.18, stl)
	L.beam(pt, T, Vector3(-5.8, -2.5, 2.55), Vector3(5.8, -2.5, 2.55), 0.18, 0.18, stl)
	M.prism(pt, T, [Vector3(-5.95, -6.7, 3.32), Vector3(5.95, -6.7, 3.32), Vector3(5.95, -2.2, 2.68), Vector3(-5.95, -2.2, 2.68)], Vector3(0, 0, -0.06), stl)
	M.dpoly(pt, T, [Vector3(-5.85, -6.6, 3.33), Vector3(5.85, -6.6, 3.33), Vector3(5.85, -2.3, 2.7), Vector3(-5.85, -2.3, 2.7)], SOLAR, Vector3(0, -0.15, 1))
	for i in 13:   # cell grid
		var fx := -5.85 + i * 0.975
		M.dline(pt, T, Vector3(fx, -6.6, 3.34), Vector3(fx, -2.3, 2.71), SOLAR_L, Vector3(0, -0.15, 1))
	for j in 5:
		var t := j / 4.0
		M.dline(pt, T, Vector3(-5.85, -6.6 + 4.3 * t, 3.34 - 0.63 * t), Vector3(5.85, -6.6 + 4.3 * t, 3.34 - 0.63 * t), SOLAR_L, Vector3(0, -0.15, 1))
	L.bx(pt, T, -5.95, 5.95, -2.25, -2.12, 2.5, 2.66, dk)   # gutter
	for fx: float in [-5.9, 5.9]:
		L.rod(pt, T, Vector3(fx, -2.18, 2.5), Vector3(fx, -2.18, 0.1), 0.05, dk, 4)   # downpipes
	for b: float in [-3.0, 3.0]:   # charge post, status screen, cable reel per bay
		L.bx(pt, T, b - 0.4, b + 0.4, -2.75, -2.35, 0.08, 1.45, stl, Vector3(0.0, 0.0, 0.05))
		M.dpoly(pt, T, [Vector3(b - 0.25, -2.76, 0.95), Vector3(b + 0.25, -2.76, 0.95), Vector3(b + 0.25, -2.76, 1.3), Vector3(b - 0.25, -2.76, 1.3)],
			Color8(40, 90, 70), Vector3(0, -1, 0))
		M.dpx(pt, T, Vector3(b - 0.12, -2.77, 1.18), Color8(90, 220, 110), Vector3(0, -1, 0))
		M.dpx(pt, T, Vector3(b + 0.1, -2.77, 1.05), Color8(90, 220, 110), Vector3(0, -1, 0))
		L.cylr(pt, T, b + 0.85, 0.75, -2.7, -2.35, 0.32, L.rp(HAZ), 10)
		L.cylr(pt, T, b + 0.85, 0.75, -2.75, -2.3, 0.12, dk, 8)
		M.dline(pt, T, Vector3(b, -2.78, 0.7), Vector3(b, -3.3, 0.6), Color8(30, 30, 30))   # charge lead to the robot
	for fx: float in [-5.4, -0.6, 0.6, 5.4]:   # bollards at both bay mouths
		L.cylz(pt, T, fx, -6.9, 0.08, 1.0, 0.13, L.rp(HAZ), 8)
		M.dline(pt, T, Vector3(fx, -7.03, 0.75), Vector3(fx, -7.03, 0.85), DARK, Vector3(0, -1, 0))
	# ---- twin-hose dispenser island between the bays
	L.bx(pt, T, -0.9, 0.9, -5.0, -3.4, 0.08, 0.25, L.rp(CONC))   # island kerb
	L.bx(pt, T, -0.35, 0.35, -4.6, -3.8, 0.25, 1.7, L.rp(PALE_T), Vector3(0.0, 0.0, 0.05))
	for sd: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(sd * 0.36, -4.5, 1.1), Vector3(sd * 0.36, -3.9, 1.1), Vector3(sd * 0.36, -3.9, 1.45), Vector3(sd * 0.36, -4.5, 1.45)], DARK,
			Vector3(sd, 0, 0))
		M.dpx(pt, T, Vector3(sd * 0.37, -4.2, 1.28), ORANGE, Vector3(sd, 0, 0))
		L.cylr(pt, T, sd * 0.5, 0.95, -4.35, -4.05, 0.2, dk, 8)   # hose reel
		M.dline(pt, T, Vector3(sd * 0.55, -4.2, 0.8), Vector3(sd * 1.6, -4.4, 0.12), Color8(30, 30, 30))
	L.rod(pt, T, Vector3(0.0, -3.4, 0.09), Vector3(0.0, -1.3, 0.09), 0.06, dk, 4)   # fuel line from the tank (at grade)
	# ---- shared bulk fuel tank in its spill kerb (r -1.4..4.2)
	L.bx(pt, T, -6.3, 6.3, -1.3, 4.2, 0.08, 0.55, L.rp(CONC))   # kerb
	L.bx(pt, T, -6.0, 6.0, -1.0, 3.9, 0.08, 0.4, L.rp(Color8(100, 102, 98)))   # sump floor
	for fx: float in [-4.2, 0.0, 4.2]:   # saddles
		L.bx(pt, T, fx - 0.3, fx + 0.3, 0.1, 2.7, 0.4, 0.95, L.rp(CONC))
	L.cylf(pt, T, -5.5, 5.5, 1.35, 2.2, L.rp(PALE_T), 16, {}, -1.0, 1.4)   # tank
	for fx: float in [-5.56, 5.5]:   # dished ends
		L.cylf(pt, T, fx, fx + 0.06, 1.28, 2.2, L.rp(Color8(176, 176, 166)), 16, {}, -1.0, 1.4)
	for k: float in [-3.6, -1.2, 1.2, 3.6]:   # weld bands
		for i in 20:
			var an := TAU * i / 20.0
			M.dpx(pt, T, Vector3(k, 1.4 + cos(an) * 1.36, 2.2 + sin(an) * 1.36), Color8(160, 160, 150), Vector3(0, cos(an), sin(an)))
	for i in 14:   # hazard band, product label, team mark
		M.dpx(pt, T, Vector3(-0.5 + i * 0.07, 0.04, 2.2), HAZ if i % 2 == 0 else DARK, Vector3(0, -1, 0))
	M.dpoly(pt, T, [Vector3(-3.4, 0.05, 2.3), Vector3(-2.0, 0.05, 2.3), Vector3(-2.0, 0.05, 2.75), Vector3(-3.4, 0.05, 2.75)], STENCIL, Vector3(0, -1, 0))
	M.dpoly(pt, T, [Vector3(2.0, 0.06, 2.3), Vector3(3.2, 0.06, 2.3), Vector3(3.2, 0.06, 2.75), Vector3(2.0, 0.06, 2.75)], TEAMG, Vector3(0, -1, 0), true)
	L.bx(pt, T, -4.6, 4.6, 1.1, 1.7, 3.53, 3.6, stl)   # walkway on top
	for fx: float in [-4.6, -1.5, 1.5, 4.6]:
		L.rod(pt, T, Vector3(fx, 1.1, 3.6), Vector3(fx, 1.1, 4.5), 0.03, L.rp(HAZ), 3)   # handrail posts
	M.dline(pt, T, Vector3(-4.6, 1.1, 4.5), Vector3(4.6, 1.1, 4.5), HAZ)
	for i in 9:   # ladder up the end
		M.dline(pt, T, Vector3(-6.0, 0.6, 0.6 + i * 0.36), Vector3(-6.0, 1.0, 0.6 + i * 0.36), STEEL)
	L.rod(pt, T, Vector3(-6.0, 0.6, 0.5), Vector3(-6.0, 0.6, 3.6), 0.03, L.rp(STEEL), 3)
	L.rod(pt, T, Vector3(-6.0, 1.0, 0.5), Vector3(-6.0, 1.0, 3.6), 0.03, L.rp(STEEL), 3)
	for fx: float in [-3.0, 3.0]:
		L.rod(pt, T, Vector3(fx, 2.0, 3.5), Vector3(fx, 2.0, 4.3), 0.06, stl, 4)   # vents
		L.cylz(pt, T, fx, 2.0, 4.3, 4.45, 0.12, dk, 6)
		L.cylz(pt, T, fx + 1.4, 1.4, 3.5, 3.75, 0.22, stl, 8)   # manways
	L.cylz(pt, T, 0.0, 0.03, 1.8, 2.4, 0.13, L.rp(WHITE), 8)   # level gauge
	M.dline(pt, T, Vector3(0.0, -0.1, 2.05), Vector3(0.08, -0.1, 2.2), RED, Vector3(0, -1, 0))
	# ---- shared power room on its plinth (f 6.6..8.4)
	L.bx(pt, T, 6.5, 8.5, -1.3, 4.2, 0.08, 0.25, L.rp(CONC))
	for k in 2:   # two battery cabinets
		var r0 := -0.9 + k * 1.6
		L.bx(pt, T, 6.8, 8.2, r0, r0 + 1.2, 0.25, 2.0, L.rp(Color8(92, 96, 70)), Vector3(0.0, 0.0, 0.05))
		for i in 5:
			M.dline(pt, T, Vector3(8.21, r0 + 0.15, 0.6 + i * 0.12), Vector3(8.21, r0 + 1.05, 0.6 + i * 0.12), DARK, Vector3(1, 0, 0))   # vent grille
		M.dpx(pt, T, Vector3(8.22, r0 + 0.25, 1.7), Color8(90, 220, 110), Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(8.22, r0 + 0.45, 1.7), Color8(90, 220, 110), Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(8.22, r0 + 0.65, 1.7), AMBER, Vector3(1, 0, 0))
	L.bx(pt, T, 7.0, 8.0, 2.5, 3.4, 0.25, 1.5, L.rp(STEEL_D))   # inverter
	for i in 4:
		M.dline(pt, T, Vector3(8.01, 2.6, 0.5 + i * 0.2), Vector3(8.01, 3.3, 0.5 + i * 0.2), DARK, Vector3(1, 0, 0))   # heat-sink fins
	L.beam(pt, T, Vector3(7.5, 4.2, 0.12), Vector3(7.5, 5.8, 0.12), 0.18, 0.12, dk)   # conduit to the array
	L.beam(pt, T, Vector3(7.5, -1.3, 0.12), Vector3(5.9, -2.3, 0.12), 0.18, 0.12, dk)   # conduit to the carport
	# ---- ground solar array (five panels, high edge toward the carport)
	for fx: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		for e: Array in [[fx - 1.2, 5.9, 1.55], [fx + 1.2, 5.9, 1.55], [fx - 1.2, 7.1, 0.8], [fx + 1.2, 7.1, 0.8]]:
			L.rod(pt, T, Vector3(e[0], e[1], 0.08), Vector3(e[0], e[1], e[2]), 0.05, L.rp(STEEL), 3)
		M.dpoly(pt, T, [Vector3(fx - 1.4, 5.7, 1.6), Vector3(fx + 1.4, 5.7, 1.6), Vector3(fx + 1.4, 7.3, 0.78), Vector3(fx - 1.4, 7.3, 0.78)], SOLAR,
			Vector3(0, 0.45, 1))
		for i in 4:
			var gx := fx - 1.4 + i * 0.933
			M.dline(pt, T, Vector3(gx, 5.7, 1.61), Vector3(gx, 7.3, 0.79), SOLAR_L, Vector3(0, 0.45, 1))
		M.dline(pt, T, Vector3(fx - 1.4, 6.5, 1.2), Vector3(fx + 1.4, 6.5, 1.2), SOLAR_L, Vector3(0, 0.45, 1))
	# ---- safety
	for fx: float in [-6.8, 6.8]:   # extinguisher cabinets at both ends of the carport
		L.bx(pt, T, fx - 0.25, fx + 0.25, -1.9, -1.5, 0.08, 1.2, L.rp(RED))
		M.dpoly(pt, T, [Vector3(fx + 0.26, -1.85, 0.6), Vector3(fx + 0.26, -1.55, 0.6), Vector3(fx + 0.26, -1.55, 1.0), Vector3(fx + 0.26, -1.85, 1.0)], WHITE,
			Vector3(1, 0, 0))
	for fx: float in [-8.2, 8.2]:   # floodlight masts
		L.rod(pt, T, Vector3(fx, -6.9, 0.08), Vector3(fx, -6.9, 5.5), 0.07, L.rp(STEEL), 4)
		L.bx(pt, T, fx - 0.3, fx + 0.3, -7.15, -6.85, 5.3, 5.6, L.rp(DARK))
		M.dpx(pt, T, Vector3(fx, -7.17, 5.4), HOT, Vector3(0, -1, -0.3))
	L.rod(pt, T, Vector3(-8.2, -1.6, 0.08), Vector3(-8.2, -1.6, 1.5), 0.04, L.rp(STEEL), 3)   # warning sign
	M.dpoly(pt, T, [Vector3(-8.2, -1.95, 1.2), Vector3(-8.2, -1.25, 1.2), Vector3(-8.2, -1.25, 1.75), Vector3(-8.2, -1.95, 1.75)], HAZ, Vector3(-1, 0, 0))
	M.dpoly(pt, T, [Vector3(-8.21, -1.6, 1.68), Vector3(-8.21, -1.4, 1.3), Vector3(-8.21, -1.8, 1.3)], DARK, Vector3(-1, 0, 0))


# ================================================================== drop facility additions (owner 2026-12-09)
## Blast wall between the two launch pads: a 4.5 m reinforced wall with buttresses and a hazard band, so a hit or a
## thruster accident on one pad does not reach the other Anvil.
static func _blast_wall(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.45, 0.45, -24.0, -0.8, 0.2, 4.7, L.rp(CONC), Vector3(0.0, 0.0, 0.15))
	for i in 8:   # buttresses both faces
		var rr := -23.2 + i * 3.1
		for sd: float in [-1.0, 1.0]:
			M.prism(pt, T, [Vector3(sd * 0.45, rr - 0.3, 0.2), Vector3(sd * 1.5, rr - 0.3, 0.2), Vector3(sd * 0.45, rr - 0.3, 3.6)], Vector3(0, 0.6, 0), L.rp(Color8(118, 116, 108)))
	for sd: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(sd * 0.47, -23.9, 1.2), Vector3(sd * 0.47, -0.9, 1.2), HAZ, Vector3(sd, 0, 0))
		for i in 11:   # form-tie holes
			M.dpx(pt, T, Vector3(sd * 0.47, -23.0 + i * 2.1, 3.0), Color8(96, 94, 88), Vector3(sd, 0, 0))
	for rr: float in [-23.8, -1.0]:
		M.dpx(pt, T, Vector3(0.0, rr, 4.75), RED, Vector3(0, 0, 1))   # obstruction lights


## Anvil Service Gantry (owner 2026-12-09: redesigned, more advanced, functional, realistic), after aircraft
## maintenance docks and rail-mounted gantry cranes. One per pad, on rails just outside the pad edges; parks in the
## pad's maintenance bay and rolls out over the Anvil to work on it. Local axes: spans r -half..+half, f = rail axis.
##   structure   twin box girders 2.2 m apart at 8.8 m, a grated walkway with handrails on top, braced twin-column legs,
##               powered bogies (four wheels, drive motors, rubber buffers), a cable-reel drum feeding power along the rail
##   heavy hoist trolley across both girders: hoist drum, four ropes, hook block; in work it brings a replacement
##               thruster nozzle in from outside the pad on slings
##   robot arms  two six-axis arms on their own carriages under the girders: a welding arm (sparks, arc glow) and an
##               inspection arm (sensor head with an orange lens and a scanning fan), folded up when parked
##   service pods two telescoping masts, each ending in a robotic service pod (twin manipulators, tool rack, sensor):
##               one lowered onto the spine, one beside a thruster; raised under the bridge when parked
##   drone       an inspection quadcopter that launches from its cradle on the bridge and scans the damage
##   services    festoon cable loops along the girder; a power / coolant / hydraulic umbilical dropped to the Anvil's
##               service port; inspection light bars and scanner heads under both girders; a cable tray on top
##   control     a sealed automation module (no windows) with a sensor dome, antenna, vents and status lights,
##               anemometer, beacons, a load-rating plate, hazard banding on the legs
## FULLY AUTOMATED (owner 2026-12-09): no crew, no cab glazing, no stairs or handrails; robots do all repair work.
## Pose: half = half-span; work = 1 over a parked Anvil (gantry f 0 = the Anvil's rear thrusters, which sit at r
## +-4.15, the spine top at 5.0 m, the service port at f +1.4, r +1.5, z 4.2); hook = hoist lowered 0..1.
const CRANE := Color8(206, 170, 64)
const CRANE_D := Color8(160, 130, 46)
const ROBOT := Color8(214, 120, 40)


static func gantry(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1.3)
	var hs := f(a, "half", 9.9)
	var wk := f(a, "work") > 0.0
	var cy: Array = L.rp(CRANE)
	var dk: Array = L.rp(STEEL_D)
	var gz0 := 8.8   # girder underside
	var gz1 := 9.8   # girder top
	# ---- legs and bogies
	for side: float in [-1.0, 1.0]:
		var rr := side * hs
		L.bx(pt, T, -2.6, 2.6, rr - 0.4, rr + 0.4, 0.25, 0.85, dk)   # bogie beam
		for fx: float in [-2.0, -0.9, 0.9, 2.0]:
			L.cylr(pt, T, fx, 0.3, rr - 0.42, rr + 0.42, 0.28, L.rp(DARK), 10)   # rail wheels
		for fx: float in [-1.45, 1.45]:
			L.bx(pt, T, fx - 0.3, fx + 0.3, rr + side * 0.4, rr + side * 0.9, 0.35, 0.85, L.rp(CGD))   # drive motors
		for fx: float in [-2.75, 2.75]:
			L.bx(pt, T, fx - 0.15, fx + 0.15, rr - 0.25, rr + 0.25, 0.3, 0.7, L.rp(Color8(30, 30, 30)))   # rubber buffers
		for fx: float in [-1.6, 1.6]:   # twin box columns, tapering in toward the bridge
			L.beam(pt, T, Vector3(fx, rr, 0.85), Vector3(fx * 0.7, rr, gz0), 0.5, 0.5, cy)
		for k in 3:   # X bracing between the columns
			var z0 := 1.4 + k * 2.4
			var z1 := z0 + 2.4
			L.beam(pt, T, Vector3(-1.6 + 0.07 * (z0 - 0.85), rr, z0), Vector3(1.6 - 0.07 * (z1 - 0.85), rr, z1), 0.14, 0.14, L.rp(CRANE_D))
			L.beam(pt, T, Vector3(1.6 - 0.07 * (z0 - 0.85), rr, z0), Vector3(-1.6 + 0.07 * (z1 - 0.85), rr, z1), 0.14, 0.14, L.rp(CRANE_D))
		for i in 4:   # hazard banding at the column feet
			for fx: float in [-1.6, 1.6]:
				M.dline(pt, T, Vector3(fx - 0.25, rr + side * 0.26, 1.0 + i * 0.22), Vector3(fx + 0.25, rr + side * 0.26, 1.12 + i * 0.22), DARK, Vector3(0, side, 0))
	L.cylr(pt, T, 0.0, 0.85, hs + 0.9, hs + 1.4, 0.75, L.rp(CGD), 14)   # cable-reel drum on the outer bogie
	L.cylr(pt, T, 0.0, 0.85, hs + 0.88, hs + 1.42, 0.3, L.rp(DARK), 8)
	M.dline(pt, T, Vector3(0.0, hs + 1.15, 0.1), Vector3(0.0, hs + 1.15, 0.85), Color8(30, 30, 30))   # cable to the floor pit
	# ---- bridge: twin box girders, end ties, walkway, handrails
	for fg: float in [-1.1, 1.1]:
		L.bx(pt, T, fg - 0.32, fg + 0.32, -hs - 0.6, hs + 0.6, gz0, gz1, cy, Vector3(0.0, 0.0, 0.03))
		for i in int(hs * 1.6):   # web stiffeners
			var rr := -hs + 0.3 + i * 1.25
			M.dline(pt, T, Vector3(fg + 0.33 * signf(fg), rr, gz0 + 0.05), Vector3(fg + 0.33 * signf(fg), rr, gz1 - 0.05), CRANE_D, Vector3(signf(fg), 0, 0))
	for rr: float in [-hs, hs]:
		L.bx(pt, T, -1.45, 1.45, rr - 0.5, rr + 0.5, gz0 - 0.2, gz1, cy)   # end ties over the legs
	L.bx(pt, T, -0.5, 0.5, -hs - 0.4, hs + 0.4, gz1, gz1 + 0.22, dk)   # cable tray on top (no walkway: unmanned)
	for k: float in [-0.25, 0.0, 0.25]:
		M.dline(pt, T, Vector3(k, -hs - 0.3, gz1 + 0.23), Vector3(k, hs + 0.3, gz1 + 0.23), Color8(30, 30, 30), Vector3(0, 0, 1))
	for i in int(hs) + 1:
		M.dline(pt, T, Vector3(-0.5, -hs + i * 2.0, gz1 + 0.23), Vector3(0.5, -hs + i * 2.0, gz1 + 0.23), STEEL, Vector3(0, 0, 1))   # tray rungs
	for i in 4:   # load-rating plate on the girder face
		M.dline(pt, T, Vector3(1.43, -1.0 + i * 0.22, 9.25), Vector3(1.43, -0.86 + i * 0.22, 9.25), WHITE, Vector3(1, 0, 0))
	L.rod(pt, T, Vector3(0.0, -hs - 0.3, gz1), Vector3(0.0, -hs - 0.3, gz1 + 1.6), 0.03, L.rp(STEEL), 3)   # anemometer mast
	for i in 3:
		var an := TAU * i / 3.0
		L.rod(pt, T, Vector3(0.0, -hs - 0.3, gz1 + 1.6), Vector3(cos(an) * 0.3, -hs - 0.3 + sin(an) * 0.3, gz1 + 1.6), 0.02, L.rp(DARK), 3)
	for rr: float in [-hs - 0.6, hs + 0.6]:
		M.dpx(pt, T, Vector3(0.0, rr, gz1 + 0.15), AMBER, Vector3(0, signf(rr), 0))   # beacons
	# ---- festoon cable loops along the inner girder underside
	for i in 7:
		var r0 := -hs + 1.0 + i * 1.6
		var r1 := r0 + 1.6
		var mid := Vector3(-1.1, (r0 + r1) * 0.5, gz0 - (0.6 if not wk else 0.25))
		M.dline(pt, T, Vector3(-1.1, r0, gz0 - 0.05), mid, Color8(30, 30, 30))
		M.dline(pt, T, mid, Vector3(-1.1, r1, gz0 - 0.05), Color8(30, 30, 30))
	# ---- inspection light bars and scanner heads under both girders
	for fg: float in [-1.1, 1.1]:
		for i in int(hs * 2.0 / 1.5):
			M.dpx(pt, T, Vector3(fg, -hs + 0.8 + i * 1.5, gz0 - 0.02), HOT if wk else Color8(150, 150, 140), Vector3(0, 0, -1))
		for rr: float in [-6.0, 0.0, 6.0]:
			L.cylz(pt, T, fg, rr, gz0 - 0.22, gz0, 0.12, L.rp(DARK), 8)
			M.dpx(pt, T, Vector3(fg, rr, gz0 - 0.23), ORANGE, Vector3(0, 0, -1))
	# ---- heavy hoist trolley
	var tr := 8.0 if wk else 3.0
	L.bx(pt, T, -1.5, 1.5, tr - 1.0, tr + 1.0, gz1, gz1 + 0.8, L.rp(CGD), Vector3(0.1, 0.1, 0.05))
	L.cylr(pt, T, 0.0, gz1 + 0.5, tr - 0.7, tr + 0.7, 0.35, L.rp(STEEL_D), 12)   # hoist drum
	for fx: float in [-1.45, 1.45]:
		M.dpx(pt, T, Vector3(fx, tr + 0.95, gz1 + 0.55), AMBER, Vector3(signf(fx), 0, 0))
	var hz := lerpf(7.6, 3.6, f(a, "hook")) if wk else 7.8
	for k: Array in [[-0.3, -0.3], [-0.3, 0.3], [0.3, -0.3], [0.3, 0.3]]:
		M.dline(pt, T, Vector3(k[0], tr + k[1], gz0), Vector3(k[0] * 0.5, tr + k[1] * 0.5, hz + 0.5), Color8(40, 40, 40))   # hoist ropes
	L.bx(pt, T, -0.4, 0.4, tr - 0.35, tr + 0.35, hz, hz + 0.55, L.rp(HAZ))   # hook block
	L.rod(pt, T, Vector3(0, tr, hz), Vector3(0, tr, hz - 0.35), 0.06, L.rp(DARK), 4)
	if wk:   # replacement thruster nozzle on slings, brought in from outside the pad
		var nz := hz - 1.7
		for k: Array in [[-0.6, 0.0], [0.6, 0.0], [0.0, -0.6], [0.0, 0.6]]:
			M.dline(pt, T, Vector3(0, tr, hz - 0.35), Vector3(k[0], tr + k[1], nz + 0.85), Color8(196, 120, 40))
		L.cylz(pt, T, 0.0, tr, nz, nz + 0.85, 0.98, L.rp(DARK), 12, {}, 0.68)   # nozzle bell
		L.cylz(pt, T, 0.0, tr, nz + 0.85, nz + 1.0, 0.7, L.rp(STEEL_D), 12)
		for i in 8:
			M.dpx(pt, T, Vector3(cos(TAU * i / 8.0) * 0.95, tr + sin(TAU * i / 8.0) * 0.95, nz + 0.1), HAZ)   # protective cap tape
	# ---- robot arms on their carriages
	_garm(S, T, Vector3(1.1, 3.4, gz0), Vector3(0.3, 3.15, 5.15) if wk else Vector3.ZERO, "weld")
	_garm(S, T, Vector3(-1.1, -3.4, gz0), Vector3(-0.2, -4.15, 6.1) if wk else Vector3.ZERO, "scan")
	# ---- telescoping work platforms
	_spod(S, T, Vector3(1.4, -0.2, gz0), 5.3 if wk else 8.0, wk)   # onto the spine, over the roof bay
	_spod(S, T, Vector3(-1.9, 6.6, gz0), 3.9 if wk else 8.0, wk)   # beside the rear-right thruster, clear of the hoist
	# ---- inspection drone: in its cradle on the bridge end, or out scanning the torn panel
	L.bx(pt, T, -0.6, 0.6, hs + 0.6, hs + 1.6, gz1 - 0.3, gz1 - 0.1, dk)   # drone cradle
	_qdrone(S, T, Vector3(5.9, 3.4, 5.4) if wk else Vector3(0.0, hs + 1.1, gz1), wk)
	# ---- service umbilical to the Anvil's service port
	if wk:
		var top := Vector3(1.1, 2.2, gz0)
		var port := Vector3(1.4, 1.62, 4.2)
		for k: Array in [[0.0, Color8(30, 30, 30)], [0.08, Color8(214, 120, 40)], [-0.08, Color8(70, 110, 170)]]:
			var o := Vector3(float(k[0]), 0, 0)
			var mid := top.lerp(port, 0.5) + Vector3(0, 0.5, -0.4) + o
			M.dline(pt, T, top + o, mid, k[1])
			M.dline(pt, T, mid, port + o, k[1])
		L.bx(pt, T, 1.2, 1.6, 1.62, 1.75, 4.05, 4.35, L.rp(HAZ))   # connector head
	# ---- sealed automation module on the far leg (no windows: nobody rides the gantry)
	L.bx(pt, T, 0.6, 2.4, hs - 1.6, hs - 0.1, 6.1, 7.8, L.rp(CGD), Vector3(0.1, 0.1, 0.05))
	for i in 5:   # vents
		M.dline(pt, T, Vector3(2.41, hs - 1.4, 6.4 + i * 0.12), Vector3(2.41, hs - 0.4, 6.4 + i * 0.12), DARK, Vector3(1, 0, 0))
	for i in 4:   # status-light strip
		M.dpx(pt, T, Vector3(2.42, hs - 1.4 + i * 0.3, 7.5), Color8(90, 220, 110) if i < 3 else AMBER, Vector3(1, 0, 0))
	L.cylz(pt, T, 1.5, hs - 0.85, 7.8, 8.1, 0.3, L.rp(PALE_T), 10, {}, 0.18)   # sensor dome
	L.rod(pt, T, Vector3(0.9, hs - 0.4, 7.8), Vector3(0.9, hs - 0.4, 8.9), 0.02, L.rp(DARK), 3)   # antenna
	M.dpoly(pt, T, [Vector3(2.41, hs - 1.5, 6.9), Vector3(2.41, hs - 0.9, 6.9), Vector3(2.41, hs - 0.9, 7.3), Vector3(2.41, hs - 1.5, 7.3)], TEAMG, Vector3(1, 0, 0), true)


## One six-axis robot arm hanging from its carriage under girder point b. tip = tool target (ZERO = folded up).
static func _garm(S: Array, T: Dictionary, b: Vector3, tip: Vector3, tool: String) -> void:
	var pt := M.part(S, 1.35)
	var rb: Array = L.rp(ROBOT)
	L.bx(pt, T, b.x - 0.4, b.x + 0.4, b.y - 0.6, b.y + 0.6, b.z - 0.35, b.z, L.rp(CGD))   # carriage
	var sh := b + Vector3(0, 0, -0.75)
	L.cylz(pt, T, sh.x, sh.y, sh.z, b.z - 0.35, 0.28, rb, 10)   # base turret
	var folded := tip == Vector3.ZERO
	var wr: Vector3
	var el: Vector3
	if folded:
		el = sh + Vector3(0.0, 1.3 * signf(b.y), -0.3)
		wr = el + Vector3(0.0, -0.9 * signf(b.y), 0.2)
		tip = wr + Vector3(0.0, 0.0, -0.4)
	else:
		wr = tip + Vector3(0, 0, 0.55)
		var d := wr - sh
		var mid := sh.lerp(wr, 0.5)
		var half := d.length() * 0.5
		var h := sqrt(maxf(0.05, 2.0 * 2.0 - half * half))
		var out := Vector3(0, signf(b.y), 0.6).normalized()
		el = mid + (out - d.normalized() * out.dot(d.normalized())).normalized() * h
	L.beam(pt, T, sh, el, 0.3, 0.3, rb)   # upper arm
	L.cylr(pt, T, el.x, el.z, el.y - 0.22, el.y + 0.22, 0.22, L.rp(CGD), 10)   # elbow motor
	L.beam(pt, T, el, wr, 0.22, 0.22, rb)   # forearm
	L.cylz(pt, T, wr.x, wr.y, wr.z - 0.15, wr.z + 0.12, 0.17, L.rp(CGD), 8)   # wrist
	M.dline(pt, T, sh + Vector3(0.18, 0, 0), el + Vector3(0.18, 0, 0), Color8(30, 30, 30))   # dress pack cable
	M.dline(pt, T, el + Vector3(0.14, 0, 0), wr + Vector3(0.14, 0, 0), Color8(30, 30, 30))
	if tool == "weld":
		L.rod(pt, T, wr, tip, 0.06, L.rp(DARK), 5)   # welding torch
		if not folded:
			var pm := M.part(S, 1.7)
			M.dpx(pm, T, tip, WHITE)
			for i in 9:
				var an := TAU * i / 9.0
				M.dline(pm, T, tip, tip + Vector3(cos(an) * 0.35, sin(an) * 0.35, -0.15 - 0.12 * (i % 3)), HOT if i % 2 == 0 else AMBER)
			var glow: Array = []
			for i in 8:
				glow.append(tip + Vector3(cos(TAU * i / 8.0) * 0.2, sin(TAU * i / 8.0) * 0.2, 0))
			M.dpoly(pm, T, glow, Color(0.7, 0.85, 1.0, 0.55))
	else:
		L.bx(pt, T, wr.x - 0.2, wr.x + 0.2, wr.y - 0.2, wr.y + 0.2, tip.z, wr.z - 0.1, L.rp(CGH))   # sensor head
		M.dpx(pt, T, Vector3(wr.x, wr.y, tip.z - 0.01), ORANGE, Vector3(0, 0, -1))
		if not folded:   # scanning fan sweeping the thruster housing
			var pm := M.part(S, 1.6)
			var c := Vector3(tip.x, tip.y, 5.05)
			M.dpoly(pm, T, [Vector3(tip.x, tip.y, tip.z), c + Vector3(-1.3, -1.2, 0), c + Vector3(1.3, -1.2, 0)], Color(1.0, 0.6, 0.2, 0.22))
			M.dline(pm, T, c + Vector3(-1.3, -1.2, 0), c + Vector3(1.3, -1.2, 0), ORANGE)


## A robotic service pod on a telescoping mast under the bridge at b, lowered to height zb: an armoured pod with a
## tool rack, a sensor lens and twin small manipulators (one with a grinder / riveter, one with a gripper).
static func _spod(S: Array, T: Dictionary, b: Vector3, zb: float, wk: bool) -> void:
	var pt := M.part(S, 1.35)
	L.bx(pt, T, b.x - 0.5, b.x + 0.5, b.y - 0.5, b.y + 0.5, b.z - 0.3, b.z, L.rp(CGD))   # slew bearing
	var top := b.z - 0.3
	for k in 3:   # nested mast sections
		var z0 := lerpf(top, zb + 0.9, float(k + 1) / 3.0)
		var z1 := lerpf(top, zb + 0.9, float(k) / 3.0)
		var hw := 0.26 - k * 0.05
		L.bx(pt, T, b.x - hw, b.x + hw, b.y - hw, b.y + hw, z0, z1, L.rp(CRANE if k % 2 == 0 else CRANE_D))
	L.bx(pt, T, b.x - 0.7, b.x + 0.7, b.y - 0.55, b.y + 0.55, zb, zb + 0.9, L.rp(CGH), Vector3(0.15, 0.15, 0.1))   # pod body
	for i in 3:   # tool rack on the side
		L.rod(pt, T, Vector3(b.x - 0.4 + i * 0.4, b.y + 0.56, zb + 0.75), Vector3(b.x - 0.4 + i * 0.4, b.y + 0.56, zb + 0.35), 0.05, L.rp(STEEL), 4)
	M.dpx(pt, T, Vector3(b.x + 0.71, b.y, zb + 0.6), ORANGE, Vector3(1, 0, 0))   # sensor lens
	M.dpx(pt, T, Vector3(b.x + 0.71, b.y + 0.02, zb + 0.62), Color8(255, 214, 150), Vector3(1, 0, 0))
	for i in 3:
		M.dpx(pt, T, Vector3(b.x - 0.71, b.y - 0.3 + i * 0.3, zb + 0.75), Color8(90, 220, 110), Vector3(-1, 0, 0))   # status lights
	for sd: float in [-1.0, 1.0]:   # twin manipulators under the pod
		var sh := Vector3(b.x + 0.3, b.y + sd * 0.35, zb)
		var el := sh + (Vector3(0.45, sd * 0.25, -0.35) if wk else Vector3(0.1, sd * 0.1, -0.15))
		var tp := el + (Vector3(0.3, 0.0, -0.4) if wk else Vector3(-0.2, 0.0, 0.05))
		L.beam(pt, T, sh, el, 0.1, 0.1, L.rp(ROBOT))
		L.beam(pt, T, el, tp, 0.08, 0.08, L.rp(ROBOT))
		L.cylr(pt, T, el.x, el.z, el.y - 0.07, el.y + 0.07, 0.07, L.rp(DARK), 6)
		if sd > 0.0:
			L.rod(pt, T, tp, tp + Vector3(0.0, 0.0, -0.15), 0.05, L.rp(DARK), 4)   # grinder
			if wk:
				var pm := M.part(S, 1.7)
				for i in 6:
					var an := TAU * i / 6.0
					M.dline(pm, T, tp + Vector3(0, 0, -0.15), tp + Vector3(0.3 + cos(an) * 0.15, sin(an) * 0.25, -0.25), HOT if i % 2 == 0 else AMBER)
		else:
			L.rod(pt, T, tp, tp + Vector3(0.12, 0.08, -0.08), 0.03, L.rp(STEEL), 3)   # gripper fingers
			L.rod(pt, T, tp, tp + Vector3(0.12, -0.08, -0.08), 0.03, L.rp(STEEL), 3)


## Inspection quadcopter (unmanned): X frame, four ducted rotors, a sensor ball with an orange lens; out = hovering
## with a scan cone onto the damage, else sitting in its cradle on the bridge.
static func _qdrone(S: Array, T: Dictionary, c: Vector3, out: bool) -> void:
	var pt := M.part(S, 1.5)
	L.bx(pt, T, c.x - 0.25, c.x + 0.25, c.y - 0.25, c.y + 0.25, c.z, c.z + 0.18, L.rp(CGD))   # body
	for i in 4:
		var an := PI * 0.25 + PI * 0.5 * i
		var arm := c + Vector3(cos(an) * 0.45, sin(an) * 0.45, 0.12)
		L.rod(pt, T, c + Vector3(0, 0, 0.12), arm, 0.03, L.rp(DARK), 3)
		L.cylz(pt, T, arm.x, arm.y, arm.z - 0.03, arm.z + 0.05, 0.2, L.rp(DARK), 10)   # duct
		if out:
			var disc: Array = []
			for k in 10:
				disc.append(arm + Vector3(cos(TAU * k / 10.0) * 0.18, sin(TAU * k / 10.0) * 0.18, 0.06))
			M.dpoly(pt, T, disc, Color(0.78, 0.84, 0.78, 0.3), Vector3(0, 0, 1))
	L.cylz(pt, T, c.x, c.y, c.z - 0.14, c.z, 0.09, L.rp(DARK), 8)   # sensor ball
	M.dpx(pt, T, Vector3(c.x + 0.08, c.y, c.z - 0.08), ORANGE, Vector3(1, 0, 0))
	if out:   # scan cone onto the torn panel on the Anvil's right side
		var pm := M.part(S, 1.6)
		var tgt := Vector3(5.85, 1.75, 4.1)
		M.dpoly(pm, T, [Vector3(c.x, c.y, c.z - 0.12), tgt + Vector3(-0.6, 0.0, 0.4), tgt + Vector3(0.6, 0.0, 0.4), tgt + Vector3(0.6, 0.0, -0.4), tgt + Vector3(-0.6, 0.0, -0.4)],
			Color(1.0, 0.6, 0.2, 0.2))


## Repair drone ("Repair Mite"): a small tracked robot, two per pad. Low body with a tool chest, a single amber
## sensor, an aerial, hazard stripes and the team mark; a two-link manipulator ending in a welding head. Pose: work =
## local target point for the tool (welding: sparks and arc glow); without it the arm is folded.
static func repair_mite(S: Array, T: Dictionary, a := {}) -> void:
	L.tracks(S, T, -0.6, 0.6, 0.38, 0.22, 0.34)
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.62, 0.62, -0.32, 0.32, 0.26, 0.66, L.rp(CGD), Vector3(0.12, 0.08, 0.05))   # body
	L.bx(pt, T, -0.5, 0.1, -0.28, 0.28, 0.66, 0.9, L.rp(Color8(196, 120, 40)))   # tool chest
	for i in 3:
		M.dline(pt, T, Vector3(-0.5, -0.29, 0.73 + i * 0.06), Vector3(0.1, -0.29, 0.73 + i * 0.06), DARK, Vector3(0, -1, 0))   # drawer lines
	for i in 6:   # hazard stripe round the nose
		M.dpx(pt, T, Vector3(0.63, -0.25 + i * 0.1, 0.35), HAZ if i % 2 == 0 else DARK, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(0.64, 0.0, 0.52), ORANGE, Vector3(1, 0, 0))   # single amber sensor
	M.dpx(pt, T, Vector3(0.65, 0.02, 0.54), Color8(255, 214, 150), Vector3(1, 0, 0))
	M.dpoly(pt, T, [Vector3(-0.2, 0.33, 0.35), Vector3(0.3, 0.33, 0.35), Vector3(0.3, 0.33, 0.58), Vector3(-0.2, 0.33, 0.58)], TEAMG, Vector3(0, 1, 0), true)
	L.rod(pt, T, Vector3(-0.45, 0.2, 0.9), Vector3(-0.5, 0.2, 1.6), 0.012, L.rp(DARK), 3)   # aerial
	var base := Vector3(0.3, 0.0, 0.7)
	L.cylz(pt, T, base.x, base.y, 0.66, 0.78, 0.14, L.rp(STEEL_D), 8)
	var tgt: Vector3 = a.get("work", Vector3(0.7, 0.0, 0.85))
	var working := a.has("work")
	var el: Vector3 = Vector3(0.0, 0.0, 1.05) if not working else (base + tgt) * 0.5 + Vector3(-0.2, 0.0, 0.45)
	if not working:
		tgt = Vector3(0.62, 0.0, 0.82)
	L.beam(pt, T, base, el, 0.1, 0.1, L.rp(CGH))
	L.beam(pt, T, el, tgt, 0.08, 0.08, L.rp(CGH))
	L.cylr(pt, T, el.x, el.z, el.y - 0.07, el.y + 0.07, 0.07, L.rp(DARK), 6)
	L.rod(pt, T, tgt, tgt + (tgt - el).normalized() * 0.2, 0.04, L.rp(DARK), 4)   # welding head
	if working:
		var tip := tgt + (tgt - el).normalized() * 0.22
		M.dpx(pt, T, tip, WHITE)
		var pm := M.part(S, 1.6)
		for i in 8:   # sparks
			var an := TAU * i / 8.0
			M.dline(pm, T, tip, tip + Vector3(cos(an) * 0.25, sin(an) * 0.25, -0.2 - 0.1 * (i % 3)), HOT if i % 2 == 0 else AMBER)
		var glow: Array = []
		for i in 8:
			glow.append(tip + Vector3(cos(TAU * i / 8.0) * 0.15, sin(TAU * i / 8.0) * 0.15, 0))
		M.dpoly(pm, T, glow, Color(0.7, 0.85, 1.0, 0.55))


## The Repair Mite's charge plate: a flush steel plate with a hazard border and a painted bolt symbol.
static func _mite_plate(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	var z := 0.03
	L.bx(gr, T, -0.85, 0.85, -0.85, 0.85, 0.0, 0.03, L.rp(STEEL_D))
	for e: Array in [[-0.85, -0.85, 0.85, -0.85], [0.85, -0.85, 0.85, 0.85], [0.85, 0.85, -0.85, 0.85], [-0.85, 0.85, -0.85, -0.85]]:
		M.dline(gr, T, Vector3(e[0], e[1], z + 0.01), Vector3(e[2], e[3], z + 0.01), HAZ, Vector3(0, 0, 1))
	M.dpoly(gr, T, [Vector3(0.45, 0.1, z + 0.01), Vector3(0.05, -0.05, z + 0.01), Vector3(0.1, 0.12, z + 0.01), Vector3(-0.45, -0.1, z + 0.01),
		Vector3(-0.05, 0.05, z + 0.01), Vector3(-0.1, -0.12, z + 0.01)], HAZ, Vector3(0, 0, 1))   # bolt


# ================================================================== game building modules (sprite stage, 2026-12-09)
## The game's building pipeline draws square footprints (size x size tiles, 4 m each) in 4 rotations, so the Anvil
## Drop Facility is built in the game from three square modules the player places together:
##   a_anvil_launch_pad      8 x 8   one 24 m pad, its maintenance bay with the parked Service Gantry and two Repair Mite
##                                   charge plates, gantry rails, blast wall along the far side, booth, windsock
##   a_anvil_fuel_station    5 x 5   the joined twin fuel station (serves two pads); the fuel robots are units
##   a_anvil_vehicle_apron   7 x 7   the seven-bay apron (5 vehicles max, mechs take a marked pair) with its drive-in area
## Units on them (Anvil, fuel robots, Repair Mites) are separate sprites. Each builder is centred on its footprint.
static func launch_pad_module(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -15.85, 15.85, -15.85, 15.85, 0.0, 0.2, L.rp(ASPH))   # hardstand
	var pc := Vector3(-3.0, 0.0, 0.0)   # pad centre; the maintenance bay is the strip f 9.4..15.6
	_landing_pad(S, M.sub(T, pc))
	for e: Array in [[9.4, -12.6, 15.4, -12.6], [15.4, -12.6, 15.4, 12.6], [15.4, 12.6, 9.4, 12.6], [9.4, 12.6, 9.4, -12.6]]:
		M.dline(gr, T, Vector3(e[0], e[1], 0.22), Vector3(e[2], e[3], 0.22), HAZ, Vector3(0, 0, 1))
	for i in 12:   # bay hatching
		var rr := -11.8 + i * 2.1
		M.dline(gr, T, Vector3(9.4, rr, 0.22), Vector3(10.6, rr + 1.2, 0.22), HAZ, Vector3(0, 0, 1))
	for rr: float in [-GHALF, GHALF]:   # gantry rails into the bay
		L.bx(gr, T, -15.4, 15.4, rr - 0.08, rr + 0.08, 0.2, 0.32, L.rp(STEEL))
		for fx: float in [-15.4, 15.4]:
			L.bx(gr, T, fx - 0.2, fx + 0.2, rr - 0.25, rr + 0.25, 0.2, 0.7, L.rp(HAZ))
	gantry(S, M.sub(T, Vector3(12.4, 0.0, 0.2)), {"half": GHALF})
	for j in 2:   # Repair Mite charge plates in the bay
		_mite_plate(S, M.sub(T, Vector3(13.2, -3.0 + j * 6.0, 0.22)))
	var pt := M.part(S, 1)   # blast wall along the far side (-r), so neighbouring pads are shielded
	L.bx(pt, T, -15.4, 9.0, -15.6, -14.8, 0.2, 4.7, L.rp(CONC), Vector3(0.0, 0.15, 0.0))
	for i in 8:
		var fx := -14.4 + i * 3.1
		M.prism(pt, T, [Vector3(fx - 0.3, -14.8, 0.2), Vector3(fx - 0.3, -13.8, 0.2), Vector3(fx - 0.3, -14.8, 3.6)], Vector3(0.6, 0, 0), L.rp(Color8(118, 116, 108)))
	M.dline(pt, T, Vector3(-15.3, -14.78, 1.2), Vector3(8.9, -14.78, 1.2), HAZ, Vector3(0, 1, 0))


static func fuel_station_module(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -9.85, 9.85, -9.85, 9.85, 0.0, 0.12, L.rp(ASPH))
	_station(S, M.sub(T, Vector3(0.0, 0.6, 0.0)))


static func apron_module(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -13.85, 13.85, -13.85, 13.85, 0.0, 0.18, L.rp(ASPH))
	_apron(S, M.sub(T, Vector3(9.0, -1.6, 0.0)))   # bays f -14..14, r 3..14
	for fx: float in [-8.0, 0.0, 8.0]:   # drive-in area: flow arrows toward the bays
		_arrow(gr, T, Vector3(fx, -11.0, 0.2), Vector2(0, 1), 4.0, 1.4, WHITE)
	for i in 7:
		M.dline(gr, T, Vector3(-13.0 + i * 4.0, -4.0, 0.2), Vector3(-11.0 + i * 4.0, -4.0, 0.2), HAZ, Vector3(0, 0, 1))
