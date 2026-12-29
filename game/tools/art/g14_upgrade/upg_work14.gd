extends RefCounted
## G13 slice 7: the working states of the upgraded Human A units (owner 2026-12-09: doors, ramps, ropes and gear show only as their own
## animation tied to a real action of the simulation, never in a base picture). frames(id) gives the pose of every state the map asks for;
## draw() adds the mechanism of that state to the approved model: ramps on sill hinges with two rams, doors on side hinges, a telescopic
## mast, launchers on elevation rams. The turning parts (turret, roof guns) are drawn alone or left off through the pose keys only / bare.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const U = preload("upg_models.gd")
const DR = preload("upg_drop14.gd")
const UP := Vector3(0, 0, 1)
const BACK := Vector3(-1, 0, 0)
const CABIN := Color8(26, 28, 28)
const LIT := Color8(236, 196, 120)
## Centre of the ring a separately turning part turns on (model metres): the part's drawing point.
const RING := {"mbt": Vector3(0.15, 0, 1.14), "ifv": Vector3(-0.1, 0.15, 1.92),
	"g7_cn_strike_apc": Vector3(0.5, 0, 2.55), "g7_op_tactical_apc": Vector3(0.3, 0.55, 2.45)}
## Reloading: where the magazine hatch is and how long it is (x, y, length), where the common rule misses the weapon.
const RELOAD_AT := {"mbt": [-1.75, 0.0, 1.05], "ifv": [-0.75, 0.15, 0.8], "a_mlrs": [-1.1, 0.0, 1.5], "a_g71_mlrs": [-1.2, 0.0, 1.5],
	"g71_hunter_tank": [-0.2, 0.0, 1.0], "a_laser_tank": [1.9, -0.5, 0.8], "a_g71_light_mech": [-0.2, 0.0, 0.8],
	"g7_cn_strike_apc": [0.0, 0.0, 0.62], "g7_op_tactical_apc": [0.1, 0.55, 0.5]}
## The two carriers: rear plate x, roof height, rocket hatch (middle x, half width), side panel (front x, rear x), emitter foot.
const APC := {"g7_cn_strike_apc": {"x": -4.212, "rz": 2.55, "rk": Vector2(-2.05, 0.34), "pan": Vector2(-1.7, -3.6), "em": Vector2(-3.3, 0.75)},
	"g7_op_tactical_apc": {"x": -3.612, "rz": 2.45, "rk": Vector2(-1.55, 0.29), "pan": Vector2(-1.2, -3.0), "em": Vector2(-3.0, 0.75)}}
const LEL := 0.62          # elevation of the rocket launchers when they fire
const LOIT := 1.0          # ... of the munition truck's container
## up14_run.gd --near: the two helicopters fire from the pod under the other wing, for the headings where the body hides the +y one
## (up14_flash.py puts the two drawings together).
static var other_side := false


## The mouth of a raised launcher (model metres): the muzzle point of its firing frames.
static func muzzle(id: String) -> Variant:
	match id:
		"a_mlrs":      # hinge (-2.1, 1.29) under the box, mouth at x 2.2
			return _up(Vector3(-1.1 - 2.1, 0, 1.29), Vector3(-1.1 + 2.2, 0.0, 1.97), LEL)
		"a_g71_mlrs":  # turntable at (-1.25, 1.3), hinge x -1.9, z 0.22, mouth at x 2.05
			return _up(Vector3(-1.25 - 1.9, 0, 1.52), Vector3(-1.25 + 2.05, 0.0, 2.12), LEL)
		"g7_op_tactical_apc":      # the end of the station's own barrel (the measured point was a mirror)
			return Vector3(1.75, 0.55, 2.89)
		"a_command_vehicle":
			return Vector3(1.3, 0.5, 2.97)
		"a_loiter_truck":          # the middle of the upper row of cells, container at its travel angle
			return _up(Vector3(-4.3, 0, 1.62), Vector3(0.3, 0.0, 2.71), 0.3)
		"a_recon_car":             # the roof machine gun (the measured point was a mirror)
			return Vector3(0.95, 0.0, 2.09)
		"a_laser_tank":            # the lens of the beam director (the measured point was a box on the hull)
			return Vector3(0.81, 0.0, 3.2)
		# aircraft: the mouth of the rocket pod or the nose of the outer missile on the +y side, flying height ("up") added; the measured points
		# were a wire cutter or the canopy, and the missile points counted a missile from its middle
		"a_attack_heli":
			return Vector3(2.12, -1.45 if other_side else 1.45, 1.31)
		"a_cg_watch_rotor":
			return Vector3(1.16, -1.5 if other_side else 1.5, 0.88)
		"a_strike_jet":
			return Vector3(-0.1, 5.4, 2.97)
		"a_interceptor":
			return Vector3(-1.95, 6.72, 2.34)
		"a_falcon":
			return Vector3(-0.3, 4.2, 1.48)
		"a_stormwing":
			return Vector3(-3.0, 5.5, 1.65)
	return null


static func _up(h: Vector3, p: Vector3, el: float) -> Vector3:
	var d := p - h
	return h + Vector3(d.x * cos(el) - d.z * sin(el), d.y, d.x * sin(el) + d.z * cos(el))


## Columns no older sheet had: added to the plan.
const NEW := ["hulk", "rise_0", "rise_1"]
## The extra poses of a unit: {frame name: pose}; they replace the plain picture those names had.
static func frames(id: String) -> Dictionary:
	match id:
		"a_apc", "a_ambulance", "a_g71_medevac_heli":
			return {"unload": {"open": 1.0}}
		"a_command_vehicle":
			return {"deployed": {"mast": 1.0}}
		"a_aerostat":
			return {"deployed": {"bzup": 2.6}, "hulk": {"nobal": 1.0}}
		"a_bridge_layer":
			return {"deployed": {"laid": 1.0}}
		"a_mlrs", "a_g71_mlrs":      # the launcher on its way up or down (presentation/view/turret13.gd rise)
			return {"rise_0": {"lel": LEL * 0.33}, "rise_1": {"lel": LEL * 0.72}}
		"a_loiter_truck":
			return {"deployed": {"elev": LOIT, "shots": 2.0}}
		"a_g71_breacher":
			return {"work": {"dig": 0.05, "D": 0.2, "move": 1.0}}
		"g71_purge_bot":
			return {"work": {"spray": 1.0}, "pulse": {"spray": 0.55}}
		"a_airlift":
			return {"drop": {"move": 1.0, "ramp": 1.0}}
		"a_g71_wingman", "g71_ucav", "g7_a_fpv", "g7_cn_interceptor_drone":
			return {"release": {"munition": 1.0, "move": 1.0}, "trail": {"move": 1.0, "wash": 1.0}}
		"a_drone_emp", "a_drone_frag", "a_drone_recon", "a_drone_strike", "g71_ew_drone":
			return {"trail": {"move": 1.0, "wash": 1.0}}
	if APC.has(id):
		var o := {"panels_open": {"pan": 1.0}, "launch": {"pan": 1.0, "fly": 1.0}, "doors_open": {"open": 1.0}, "dome": {"em": 1.0},
			"rockets_up": {"rk": 1.0}, "rockets_fire": {"rk": 1.0, "shots": 3.0, "rf": 1.0}}
		for k in o:
			o[k]["bare"] = 1.0
		return o
	return {}


## The carriers' rocket launcher sheet: comes up through the roof hatch, six rockets, reload with a fresh canister.
static func rocket_frames() -> Array:
	var o: Array = [["rk_raise_0", {"rk": 0.5}], ["rk_raise_1", {"rk": 1.0}]]
	for i in 6:
		o.append(["rk_fire_%d" % i, {"rk": 1.0, "shots": float(i + 1), "rf": 1.0}])
	for i in 4:
		o.append(["rk_reload_%d" % i, {"rk": 0.62, "shots": 6.0 if i < 2 else 0.0, "can": [0.0, -0.75, -0.75, 0.0][i]}])
	for e in o:
		e[1]["bare"] = 1.0
	return o


## The pose of the command icon, where the plain picture is not clear at 28 px (the balloon is flown lower, so its cable still shows).
static func icon_pose(id: String) -> Dictionary:
	return {"bzup": -2.2} if id == "a_aerostat" else {}


## A firing pose of the rocket launchers: the box is up, one more tube is empty in every picture.
static func tuned(id: String, a: Dictionary) -> Dictionary:
	if (id == "a_mlrs" or id == "a_g71_mlrs") and a.has("kick"):
		var b := a.duplicate()
		b["lel"] = LEL
		b["shots"] = float(1 + int(round(float(a.fire) * 5.0)))
		return b
	return a


static func draw(S: Array, T: Dictionary, a: Dictionary, id: String) -> void:
	if APC.has(id):
		var c: Dictionary = APC[id]
		if float(a.get("open", 0.0)) > 0.0:
			ramp(S, T, float(c.x), 0.98, 0.9, float(c.rz) - 0.2, 1.0)
		if float(a.get("pan", 0.0)) > 0.0:
			panels(S, T, c.pan, a.has("fly"))
		if float(a.get("em", 0.0)) > 0.0:
			emitter(S, T, c.em, float(c.rz))
		if float(a.get("rk", 0.0)) > 0.0:
			rockets(S, T, c.rk, float(c.rz), a)
		return
	if float(a.get("open", 0.0)) > 0.0:
		match id:
			"a_apc":
				ramp(S, T, -3.51, 1.0, 0.6, 2.15, 1.0)
			"a_ambulance":
				doors(S, T, -3.362, 1.0, 1.1, 2.75)
			"a_g71_medevac_heli":
				var dp := M.part(S, 1.4)
				for s: float in [-1.0, 1.0]:
					DR.door(dp, T, s, 1.0, 3.5, -0.75, 1.2, 1.22, 0.94)
	if float(a.get("mast", 0.0)) > 0.0:
		mast(S, T, Vector3(-3.0, 0.75, 2.55))
	if float(a.get("dig", 0.0)) > 0.0:
		spoil(S, T, 3.2, 1.6)
	if float(a.get("spray", 0.0)) > 0.0:
		spray(S, T, float(a.spray))
	if float(a.get("ramp", 0.0)) > 0.0:
		air_drop(S, T)
	if float(a.get("munition", 0.0)) > 0.0:
		release(S, T, id)
	if id == "a_mlrs" and a.has("lel") and a.has("shots"):
		tubes(S, T, int(a.shots))
	if float(a.get("wash", 0.0)) > 0.0:
		wash(S, T, id)


## A rear ramp hinged at its sill: dark lit hold behind the opening, the ramp plate lying on the ground, two rams from the door frame.
static func ramp(S: Array, T: Dictionary, x: float, hw: float, z0: float, z1: float, k: float) -> void:
	var pt := M.part(S, 1.2)
	var q := func(y0: float, y1: float, za: float, zb: float, dx: float) -> Array:
		return [Vector3(x - dx, y0, zb), Vector3(x - dx, y1, zb), Vector3(x - dx, y1, za), Vector3(x - dx, y0, za)]
	M.dpoly(pt, T, q.call(-hw, hw, z0, z1, 0.03), CABIN, BACK)
	M.dpoly(pt, T, q.call(-hw * 0.8, hw * 0.8, z1 - 0.22, z1 - 0.1, 0.035), LIT, BACK)
	for s: float in [-1.0, 1.0]:      # seat rows along both walls, seen from behind
		M.dpoly(pt, T, q.call(minf(s * hw * 0.95, s * hw * 0.55), maxf(s * hw * 0.95, s * hw * 0.55), z0 + 0.1, z0 + 0.55, 0.035), U.TAN.darkened(0.35), BACK)
		M.dline(pt, T, Vector3(x - 0.04, s * hw, z0), Vector3(x - 0.04, s * hw, z1), U.HAZ, BACK)
	var ln := z1 - z0
	var pitch := asin(clampf((z0 - 0.06) / ln, 0.0, 0.95)) * k
	var Tr := M.sub(T, Vector3(x - 0.02, 0, z0), PI, -pitch)
	var rp := M.part(S, 1.0)
	L.bx(rp, Tr, 0.0, ln, -hw, hw, -0.09, 0.0, L.rp(U.HULL))
	M.dpoly(rp, Tr, [Vector3(0.05, -hw * 0.88, 0.01), Vector3(0.05, hw * 0.88, 0.01), Vector3(ln - 0.08, hw * 0.88, 0.01), Vector3(ln - 0.08, -hw * 0.88, 0.01)], U.STEEL_D, UP)
	for i in 5:
		var rx := 0.2 + i * (ln - 0.3) / 5.0
		M.dline(rp, Tr, Vector3(rx, -hw * 0.8, 0.02), Vector3(rx, hw * 0.8, 0.02), U.STEEL, UP)
	M.dline(rp, Tr, Vector3(ln - 0.03, -hw * 0.95, 0.02), Vector3(ln - 0.03, hw * 0.95, 0.02), U.HAZ, UP)
	for s: float in [-1.0, 1.0]:
		var foot := Vector3(x - 0.02 - 0.75 * cos(pitch), s * hw * 0.96, z0 - 0.75 * sin(pitch) + 0.04)
		L.rod(rp, T, Vector3(x + 0.02, s * hw * 0.98, z0 + 0.85), foot, 0.04, L.rp(U.STEEL), 5)
		L.rod(rp, T, Vector3(x + 0.02, s * hw * 0.98, z0 + 0.85), Vector3(x + 0.02, s * hw * 0.98, z0 + 0.85).lerp(foot, 0.5), 0.065, L.rp(U.DARK), 5)
	L.cylr(rp, T, x - 0.02, z0 - 0.03, -hw, hw, 0.06, L.rp(U.STEEL_D), 6, {"edge": false})      # hinge tube


## Two rear doors on side hinges, folded out against stays; lit treatment room with the stretcher rail; step down.
static func doors(S: Array, T: Dictionary, x: float, hw: float, z0: float, z1: float) -> void:
	var pt := M.part(S, 1.2)
	var q := func(y0: float, y1: float, za: float, zb: float, dx: float) -> Array:
		return [Vector3(x - dx, y0, zb), Vector3(x - dx, y1, zb), Vector3(x - dx, y1, za), Vector3(x - dx, y0, za)]
	M.dpoly(pt, T, q.call(-hw, hw, z0, z1, 0.03), U.WHITE.darkened(0.45), BACK)
	M.dpoly(pt, T, q.call(-hw * 0.85, hw * 0.85, z1 - 0.25, z1 - 0.08, 0.035), LIT, BACK)
	M.dpoly(pt, T, q.call(-0.35, 0.35, z0, z0 + 0.95, 0.035), CABIN, BACK)
	M.dpoly(pt, T, q.call(-0.9, -0.45, z0 + 0.4, z0 + 0.6, 0.036), Color8(214, 106, 40), BACK)       # stretcher on its rail
	for s: float in [-1.0, 1.0]:
		var Tl := M.sub(T, Vector3(x - 0.02, s * hw, z0), atan2(s * 0.42, -1.0))
		var dr := M.part(S, 1.3)
		L.bx(dr, Tl, 0.0, hw - 0.04, -0.04, 0.04, 0.0, z1 - z0, L.rp(U.HULL))
		for n: float in [-1.0, 1.0]:
			M.dpoly(dr, Tl, [Vector3(0.25, n * 0.05, z1 - z0 - 0.2), Vector3(hw - 0.25, n * 0.05, z1 - z0 - 0.2), Vector3(hw - 0.25, n * 0.05, z1 - z0 - 0.65), Vector3(0.25, n * 0.05, z1 - z0 - 0.65)], U.GL_DEEP, Vector3(0, n, 0))
		for z: float in [0.15, z1 - z0 - 0.15]:
			L.cylz(dr, T, x - 0.02, s * hw, z0 + z - 0.08, z0 + z + 0.08, 0.05, L.rp(U.STEEL), 6, {"edge": false})
	L.bx(pt, T, x - 0.45, x - 0.02, -0.5, 0.5, 0.5, 0.56, L.rp(U.STEEL_D))      # step
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(x - 0.02, s * 0.45, z0 - 0.05), Vector3(x - 0.4, s * 0.45, 0.55), 0.03, L.rp(U.STEEL), 4)


## Telescopic antenna mast: four tubes out of each other, guys to the roof corners, a dish and a radio head on top.
static func mast(S: Array, T: Dictionary, b: Vector3) -> void:
	var pt := M.part(S, 2.4)
	L.bx(pt, T, b.x - 0.24, b.x + 0.24, b.y - 0.24, b.y + 0.24, b.z, b.z + 0.22, L.rp(U.STEEL_D))
	var z := b.z + 0.1
	for i in 4:
		L.cylz(pt, T, b.x, b.y, z, z + 1.35, 0.13 - i * 0.025, L.rp(U.STEEL if i % 2 == 0 else U.STEEL_D), 8, {"edge": false})
		z += 1.25
		L.cylz(pt, T, b.x, b.y, z - 0.04, z + 0.08, 0.16 - i * 0.025, L.rp(U.DARK), 8, {"edge": false})
	for e: Vector2 in [Vector2(1.15, -1.2), Vector2(0.95, 1.1), Vector2(-3.3, -1.2)]:
		M.dline(pt, T, Vector3(b.x, b.y, b.z + 3.7), Vector3(e.x, e.y, b.z + 0.03), C.ca(U.DARK, 0.75))
	# dish on its yoke, feed on three struts; radio head
	var Td := M.sub(T, Vector3(b.x, b.y, z - 0.35), 0.0, 0.35)
	L.bx(pt, Td, -0.15, 0.12, -0.14, 0.14, -0.14, 0.14, L.rp(U.DARK))
	L.cylf(pt, Td, 0.12, 0.36, 0.22, 0.0, L.rp(U.WHITE.darkened(0.18)), 14, {}, 0.72)
	for k in 3:
		var an := TAU * k / 3.0
		M.dline(pt, Td, Vector3(0.36, cos(an) * 0.6, sin(an) * 0.6), Vector3(0.85, 0, 0), U.DARK)
	M.dpx(pt, Td, Vector3(0.86, 0, 0), U.GLOW)
	L.bx(pt, T, b.x - 0.14, b.x + 0.14, b.y - 0.3, b.y + 0.3, z + 0.05, z + 0.4, L.rp(U.HULL_D))
	M.dline(pt, T, Vector3(b.x, b.y + 0.2, z + 0.4), Vector3(b.x, b.y + 0.2, z + 1.2), U.DARK)


## The bridge is on the water: only the launch arm is left, laid down over the bow on its foot plate, cylinder drawn out.
static func laid(S: Array, T: Dictionary) -> void:
	var la := M.part(S, 1.3)
	var dk: Array = L.rp(U.HULL_D)
	for s: float in [-1.0, 1.0]:
		L.beam(la, T, Vector3(3.2, s * 0.75, 1.0), Vector3(5.1, s * 0.75, 0.5), 0.22, 0.3, dk)
		L.rod(la, T, Vector3(2.3, s * 0.75, 1.55), Vector3(4.6, s * 0.75, 0.75), 0.07, L.rp(U.STEEL), 5)
		L.rod(la, T, Vector3(2.3, s * 0.75, 1.55), Vector3(3.3, s * 0.75, 1.2), 0.12, L.rp(U.DARK), 6)
		L.bx(la, T, -5.3, 1.9, s * 0.95 - 0.09, s * 0.95 + 0.09, 1.75, 1.95, L.rp(U.STEEL_D))      # carrying rails of the span
		for i in 5:
			L.cylr(la, T, -4.9 + i * 1.6, 2.02, minf(s * 0.86, s * 1.04), maxf(s * 0.86, s * 1.04), 0.11, L.rp(U.STEEL), 8, {"edge": false})
	L.bx(la, T, 4.95, 5.35, -1.5, 1.5, 0.0, 0.18, L.rp(U.STEEL_D))
	M.dline(la, T, Vector3(5.36, -1.4, 0.12), Vector3(5.36, 1.4, 0.12), U.HAZ, Vector3(1, 0, 0))
	L.rod(la, T, Vector3(5.1, -0.9, 0.55), Vector3(5.1, 0.9, 0.55), 0.09, L.rp(U.STEEL), 6)
	for x: float in [-4.4, -1.2, 1.4]:
		L.bx(la, T, x - 0.1, x + 0.1, -0.86, 0.86, 1.72, 1.86, dk)


## Earth in front of the blade, thrown up in lumps.
static func spoil(S: Array, T: Dictionary, x: float, hw: float) -> void:
	var pt := M.part(S, 1.1)
	var e := Color8(104, 82, 56)
	for i in 11:
		var y := -hw + 2.0 * hw * (i + 0.5) / 11.0
		var h := 0.28 + 0.24 * absf(sin(i * 2.3)) + 0.14 * (1.0 - absf(y) / hw)
		L.bx(pt, T, x, x + 0.42 + 0.3 * absf(sin(i * 1.7)), y - 0.2, y + 0.2, 0.0, h, L.rp(e.darkened(0.12 * (i % 3))), Vector3(0.2, 0.05, 0.0))
	for i in 7:
		var y := -hw + 2.0 * hw * (i + 0.5) / 7.0
		var c := Vector3(x + 0.75 + 0.2 * sin(i * 4.1), y, 0.0)
		L.bx(pt, T, c.x - 0.1, c.x + 0.1, c.y - 0.1, c.y + 0.1, 0.0, 0.16, L.rp(e.darkened(0.25)))


## Two spray fans from the lances to the ground in front.
static func spray(S: Array, T: Dictionary, k: float) -> void:
	var pt := M.part(S, 2.0)
	for s: float in [-1.0, 1.0]:
		var n := Vector3(1.07, s * 0.3, 0.42)
		for i in 7:
			var y := (float(i) - 3.0) * 0.16
			var g := Vector3(1.07 + 1.35 * k, s * 0.42 + y * k, -0.5)
			M.dline(pt, T, n, n.lerp(g, 0.55 + 0.45 * float(i % 2)), C.ca(Color8(170, 236, 232), 0.7 if i % 2 == 0 else 0.45))
		M.dpx(pt, T, n, U.WHITE)


## The transport's rear ramp hanging open and a pallet pulled out by its extraction parachute.
static func air_drop(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1.3)
	var h := Vector3(-8.2, 0, -1.55)
	var Tr := M.sub(T, h, PI, -0.18)
	L.bx(pt, Tr, 0.0, 4.6, -1.45, 1.45, -0.16, 0.0, L.rp(U.HULL_D))
	M.dpoly(pt, Tr, [Vector3(0.1, -1.3, 0.01), Vector3(0.1, 1.3, 0.01), Vector3(4.4, 1.3, 0.01), Vector3(4.4, -1.3, 0.01)], U.STEEL_D, UP)
	for y: float in [-0.7, 0.7]:
		M.dline(pt, Tr, Vector3(0.1, y, 0.02), Vector3(4.5, y, 0.02), U.STEEL, UP)
	M.dline(pt, Tr, Vector3(4.55, -1.4, 0.02), Vector3(4.55, 1.4, 0.02), U.HAZ, UP)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-9.6, s * 1.5, 0.9), Vector3(-10.6, s * 1.45, -1.95), 0.07, L.rp(U.STEEL), 5)
	var c := Vector3(-17.2, 0, -3.4)
	L.bx(pt, T, c.x - 1.3, c.x + 1.3, -1.1, 1.1, c.z - 0.2, c.z, L.rp(U.STEEL_D))
	L.bx(pt, T, c.x - 1.15, c.x + 1.15, -0.95, 0.95, c.z, c.z + 1.5, L.rp(U.TAN))
	for x: float in [-0.6, 0.6]:
		M.dline(pt, T, Vector3(c.x + x, -0.96, c.z + 0.1), Vector3(c.x + x, -0.96, c.z + 1.5), U.DARK)
		M.dline(pt, T, Vector3(c.x + x, -0.96, c.z + 1.52), Vector3(c.x + x, 0.96, c.z + 1.52), U.DARK)
	var ch := M.part(S, 1.4)
	var p := Vector3(-23.0, 0, -1.9)
	for r: Array in [[0.0, 1.5], [-0.5, 1.35], [-0.9, 0.95]]:
		L.cylf(ch, T, p.x + float(r[0]) - 0.45, p.x + float(r[0]), float(r[1]), p.z, L.rp(U.WHITE.darkened(0.1)), 12, {"edge": false}, float(r[1]) * 0.85)
	for k in 6:
		var an := TAU * k / 6.0
		M.dline(ch, T, Vector3(p.x, cos(an) * 1.45, p.z + sin(an) * 1.45), Vector3(c.x - 1.2, 0, c.z + 0.9), C.ca(U.DARK, 0.8))


const REL := {"a_g71_wingman": [Vector3(-0.3, 0, -0.85), 1.5, 0.09], "g71_ucav": [Vector3(-0.4, 0, -0.9), 1.6, 0.1],
	"g7_a_fpv": [Vector3(0, 0, -0.5), 0.26, 0.05], "g7_cn_interceptor_drone": [Vector3(0, 0, -0.5), 0.4, 0.05]}
## The munition just let go, falling clear below the craft on its fins.
static func release(S: Array, T: Dictionary, id: String) -> void:
	var e: Array = REL[id]
	var c: Vector3 = e[0]
	var ln: float = e[1]
	var r: float = e[2]
	var pt := M.part(S, 0.6)
	var Tb := M.sub(T, c, 0.0, -0.12)
	L.cylf(pt, Tb, -ln * 0.5, ln * 0.3, r, 0.0, L.rp(U.STEEL), 8, {"edge": false})
	L.cylf(pt, Tb, ln * 0.3, ln * 0.5, r, 0.0, L.rp(U.HAZ), 8, {"edge": false}, r * 0.2)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -ln * 0.5, -ln * 0.32, minf(s * r, s * r * 2.6), maxf(s * r, s * r * 2.6), -0.015, 0.015, L.rp(U.STEEL_D))


## The air behind a craft at full speed. Jets: one thin stream out of each nozzle that widens a little and fades to nothing; drones with
## electric propellers: only a hint of disturbed air behind the propeller. All alphas stay low, so that no outline is drawn round them.
static func wash(S: Array, T: Dictionary, id: String) -> void:
	var P := preload("upg_pose.gd")
	var inf: Dictionary = P._info[id]
	var bb: AABB = inf.bb
	var pt := M.part(S, 1.9)
	var noz: Array = inf.noz
	if not noz.is_empty():
		var r := clampf(bb.size.x * 0.012, 0.06, 0.16)
		for c: Vector3 in noz:
			_stream(pt, T, c, bb.size.x * 0.75, r * 1.2, r * 2.2, 0.17)
			_stream(pt, T, c, bb.size.x * 0.5, r * 0.6, r * 1.0, 0.17)
		return
	var w := bb.size.y * 0.08
	_stream(pt, T, Vector3(bb.position.x, 0.0, bb.position.z + bb.size.z * 0.5), bb.size.x * 0.5, w, w * 1.6, 0.13)


## One flat stream from c backwards: half width w0 to w1, alpha al to nothing in many small steps without a gap.
static func _stream(pt: Dictionary, T: Dictionary, c: Vector3, ln: float, w0: float, w1: float, al: float) -> void:
	var n := 24
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var a := lerpf(w0, w1, u0)
		var b := lerpf(w0, w1, u1)
		M.dpoly(pt, T, [Vector3(c.x - ln * u0, c.y - a, c.z), Vector3(c.x - ln * u0, c.y + a, c.z), Vector3(c.x - ln * u1, c.y + b, c.z), Vector3(c.x - ln * u1, c.y - b, c.z)],
			C.ca(Color8(226, 230, 232), al * pow(1.0 - u0, 1.4)))


## The fired tubes of the wheeled rocket launcher stand open (its covers are flush plates).
static func tubes(S: Array, T: Dictionary, n: int) -> void:
	var P := preload("upg_pose.gd")
	var Tl: Dictionary = P.tilt(M.sub(T, Vector3(-1.1, 0, 0)), Vector3(-2.1, 0, 1.29), LEL)
	var pt := M.part(S, 2.5)
	for i in mini(n, 12):
		var s := 1.0 if i % 6 >= 3 else -1.0
		var c := Vector3(2.24, s * (0.28 + (i % 3) * 0.42), 1.69 + (i / 6) * 0.56)
		L.cylf(pt, Tl, 2.2, 2.27, 0.18, c.z, L.rp(U.STEEL_D), 10, {"edge": false}, -1.0, c.y)
		L.cylf(pt, Tl, 2.27, 2.285, 0.145, c.z, L.rp(U.HOLE), 10, {"edge": false}, -1.0, c.y)


## Side panels hinged along their upper edge, held out by gas struts; behind them the drone rack.
static func panels(S: Array, T: Dictionary, px: Vector2, fly: bool) -> void:
	for s: float in [-1.0, 1.0]:
		var pt := M.part(S, 1.7)
		var y := s * 1.42
		var nl := Vector3(0, s, 0)
		M.dpoly(pt, T, [Vector3(px.x, y, 2.02), Vector3(px.y, y, 2.02), Vector3(px.y, y, 1.36), Vector3(px.x, y, 1.36)], CABIN, nl)
		M.dline(pt, T, Vector3(px.x - 0.05, y + s * 0.01, 1.97), Vector3(px.y + 0.05, y + s * 0.01, 1.97), LIT, nl)
		var n := 4
		for i in n:
			var x := lerpf(px.x, px.y, (i + 0.5) / n)
			if not (fly and i == 1):
				L.bx(pt, T, x - 0.13, x + 0.13, minf(y - s * 0.05, y + s * 0.07), maxf(y - s * 0.05, y + s * 0.07), 1.5, 1.72, L.rp(U.STEEL))
				M.dpx(pt, T, Vector3(x, y + s * 0.08, 1.61), U.GLOW, nl)
			L.bx(pt, T, x - 0.2, x + 0.2, minf(y, y + s * 0.09), maxf(y, y + s * 0.09), 1.42, 1.48, L.rp(U.STEEL_D))
		# the plate: hinge tube at z 2.03, swung out and a little up
		var e := Vector2(0.62 * cos(0.28), 0.62 * sin(0.28))
		var q := [Vector3(px.x, y, 2.05), Vector3(px.y, y, 2.05), Vector3(px.y, y + s * e.x, 2.05 + e.y), Vector3(px.x, y + s * e.x, 2.05 + e.y)]
		M.prism(pt, T, q, Vector3(0, 0, -0.06), L.rp(U.HULL.lightened(0.16)))
		M.dline(pt, T, (q[2] as Vector3) + Vector3(0, 0, 0.01), (q[3] as Vector3) + Vector3(0, 0, 0.01), U.HAZ, UP)
		L.rod(pt, T, q[0], q[1], 0.04, L.rp(U.STEEL_D), 5)
		for x: float in [px.x - 0.08, px.y + 0.08]:
			L.rod(pt, T, Vector3(x, y, 1.6), Vector3(x, y + s * e.x * 0.75, 2.02 + e.y * 0.75), 0.03, L.rp(U.STEEL), 4)
		if fly:
			var c := Vector3(lerpf(px.x, px.y, 0.375), y + s * 1.1, 2.1)
			L.bx(pt, T, c.x - 0.12, c.x + 0.12, c.y - 0.12, c.y + 0.12, c.z - 0.05, c.z + 0.07, L.rp(U.STEEL))
			for k in 4:
				var an := TAU * (k + 0.5) / 4.0
				L.rod(pt, T, c, c + Vector3(cos(an), sin(an), 0.0) * 0.3, 0.02, L.rp(U.DARK), 3)
				M.dpx(pt, T, c + Vector3(cos(an) * 0.3, sin(an) * 0.3, 0.05), U.WHITE)


## The field emitter: two tubes out of a roof foot, a ring of lit coils on top (the view draws the field itself).
static func emitter(S: Array, T: Dictionary, p: Vector2, rz: float) -> void:
	var pt := M.part(S, 2.2)
	L.cylz(pt, T, p.x, p.y, rz, rz + 0.12, 0.26, L.rp(U.STEEL_D), 10, {"edge": false})
	L.cylz(pt, T, p.x, p.y, rz + 0.1, rz + 0.6, 0.12, L.rp(U.STEEL), 8, {"edge": false})
	L.cylz(pt, T, p.x, p.y, rz + 0.55, rz + 1.0, 0.08, L.rp(U.STEEL_D), 8, {"edge": false})
	L.cylz(pt, T, p.x, p.y, rz + 0.98, rz + 1.1, 0.34, L.rp(U.DARK), 14, {"edge": false})
	L.cylz(pt, T, p.x, p.y, rz + 1.1, rz + 1.18, 0.3, L.rp(U.GLOW), 14, {"edge": false}, 0.18)
	for k in 6:
		var an := TAU * k / 6.0
		M.dpx(pt, T, Vector3(p.x + cos(an) * 0.35, p.y + sin(an) * 0.35, rz + 1.04), U.WHITE, Vector3(cos(an), sin(an), 0))


## Six-tube launcher: two roof leaves stand open, the box comes up on a pair of rams and tips up about its rear edge.
static func rockets(S: Array, T: Dictionary, p: Vector2, rz: float, a: Dictionary) -> void:
	var k := float(a.rk)
	var w := p.y
	var hl := 0.62
	var shots := int(a.get("shots", 0.0))
	var pt := M.part(S, 2.0)
	M.dpoly(pt, T, [Vector3(p.x + hl, -w, rz + 0.025), Vector3(p.x - hl, -w, rz + 0.025), Vector3(p.x - hl, w, rz + 0.025), Vector3(p.x + hl, w, rz + 0.025)], CABIN, UP)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, p.x - hl, p.x + hl, minf(s * w, s * (w + 0.05)), maxf(s * w, s * (w + 0.05)), rz, rz + w, L.rp(U.HULL_D))
		M.dline(pt, T, Vector3(p.x - hl, s * (w + 0.025), rz + w + 0.01), Vector3(p.x + hl, s * (w + 0.025), rz + w + 0.01), U.HAZ, UP)
	var z := rz + lerpf(-0.35, 0.34, k)
	var bw := w - 0.03
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(p.x + 0.1, s * bw * 0.6, rz - 0.05), Vector3(p.x + 0.1, s * bw * 0.6, z + 0.05), 0.05, L.rp(U.STEEL), 6)
	var Tb := M.sub(T, Vector3(p.x - 0.5, 0, z), 0.0, 0.3 * clampf(k * 2.0 - 1.0, 0.0, 1.0))
	var bx := M.part(S, 2.1)
	var cx := float(a.get("can", 0.0))
	L.bx(bx, Tb, 0.0, 1.05, -bw, bw, 0.0, 0.06, L.rp(U.STEEL_D))                                    # cradle
	L.bx(bx, Tb, 0.02 + cx, 1.07 + cx, -bw + 0.02, bw - 0.02, 0.06, 0.48, L.rp(U.HULL))              # canister
	M.dline(bx, Tb, Vector3(0.3 + cx, -bw + 0.02, 0.49), Vector3(0.3 + cx, bw - 0.02, 0.49), U.HAZ, UP)
	for i in 6:
		var c := Vector3(1.08 + cx, (float(i % 3) - 1.0) * bw * 0.6, 0.17 + 0.2 * float(1 - i / 3))
		var r := bw * 0.24
		M.dpoly(bx, Tb, [c + Vector3(0, -r, -0.075), c + Vector3(0, r, -0.075), c + Vector3(0, r, 0.075), c + Vector3(0, -r, 0.075)],
			U.HOLE if i < shots else U.WHITE.darkened(0.2), Vector3(1, 0, 0))
		if a.has("rf") and i == shots - 1:
			var fx := M.part(S, 2.6)
			L.cylf(fx, Tb, c.x + 0.05, c.x + 0.5, 0.17, c.z, L.rp(Color8(255, 176, 64)), 8, {"edge": false}, 0.05, c.y)
			L.cylf(fx, Tb, c.x + 0.06, c.x + 0.28, 0.1, c.z, L.rp(Color8(255, 240, 190)), 8, {"edge": false}, 0.05, c.y)
			L.cylf(fx, Tb, c.x + 0.62, c.x + 1.0, 0.045, c.z, L.rp(U.WHITE), 6, {"edge": false}, 0.01, c.y)      # the rocket
			for j in 3:
				L.cylf(fx, Tb, -0.35 - j * 0.28, -0.1 - j * 0.28, 0.1 + 0.05 * j, 0.25, L.rp(Color8(176, 176, 170).lerp(Color8(120, 120, 116), j * 0.4)), 7, {"edge": false}, -1.0, c.y)
