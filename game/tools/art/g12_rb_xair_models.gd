extends RefCounted
## REBUILD12 lane rb_xair (docs/g12/REBUILD12_CONTRACT.md): the six Shadow Coalition aircraft of g12_anim rebuilt as
## metre-scale models. x forward, y right, z up, ground at z = 0. Pose keys: the contract / rb.api (rot, move, t, exh,
## sway, scan, rec, flash, smoke, fire, ld, reload, turn, landed, bay, damaged, spin / spin_only / spin_off, hk) plus this
## lane's own: rope (fast rope out of the open ramp), gunship (weapons-bay doors out as stub wings with the pods).
## Lift, pitch, roll and yaw are applied by the pipeline; the models never apply them.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const RV = preload("res://tools/art/g12_roster_models_veh.gd")

# Shadow Coalition low-observable palette, sampled from the old sheets (charcoal 34..56, slate wing 92..104).
const TEAMG := Color8(152, 152, 152)
const SKIN := Color8(50, 53, 58)
const SKIN_L := Color8(66, 70, 76)
const DARK := Color8(30, 32, 36)
const RAM := Color8(22, 23, 26)
const SLATE := Color8(92, 96, 104)
const GLASS := Color8(54, 52, 38)          # gold-tinted (metallised) low-observable canopy
const GLASS_D := Color8(30, 34, 36)
const STEEL := Color8(110, 112, 110)
const STEEL_D := Color8(70, 72, 72)
const WHITE := Color8(200, 202, 198)
const RED := Color8(196, 52, 48)
const GREEN := Color8(80, 210, 110)
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const LENS := Color8(96, 170, 200)
const OCHRE := Color8(150, 128, 70)
const SOOT := Color(0.06, 0.05, 0.05, 0.85)
const HOLE := Color8(10, 10, 10)
const BLADE_C := Color(0.10, 0.11, 0.12)
const STAIN := Color(0.08, 0.07, 0.07, 0.45)
const RIVET := Color8(96, 100, 106)
const SEAM := Color8(28, 30, 33)

const UNITS := {
	# muzzle12b: the muzzle is the firing missile's nose on its inner left pylon (z 1.3) plus ALT.cas (3.5 m): _fly lifts
	# the model by ALT inside the model function, but g12_rb projects the muzzle on the pose without that lift, so the
	# shot point sat 19 px below the jet (rows 1 to 3 in empty air, rows 0 and 4 3.6 px off the wing).
	"x_patron_cas": {"shadow_sheet": true, "off": [0, 0], "cell": "auto", "fn": "patron_cas", "kind": "jet", "weapon": "rocket", "muzzle": Vector3(1.2, -3.0, 1.3 + 3.5), "own_fx": true, "kick12": 0.04,
		"scale": 0.56,
		"refs": [
			"Sukhoi Su-25 Frogfoot class of close air support jet (low-mounted swept wing with many pylons, single fin, armoured cockpit) - role and layout of the old picture's swept-delta CAS jet",
			"Lockheed Martin F-35A low-observable shaping: chined faceted nose, chin EOTS faceted sensor window, caret intakes, internal weapons bay doors, internal GAU-22/A gun behind a flush door - https://www.af.mil/About-Us/Fact-Sheets/Display/Article/478441/ , https://lockheedmartin.com/eots , https://www.twz.com/air/f-35as-25mm-gun-still-needs-tests-to-verify-it-works",
			"Game definition (content/g10/defs_g10_core.json): Patron CAS, fixed-wing, weapon uav_missile; old identity: swept-delta attack CAS, chin EO + wing guns, no rotors"],
		"scale_note": "Drawn at 0.56 of true size (a 15 m CAS jet with a 12.4 m span), the size the other factions' helicopters are drawn at. Owner decision 2026-12-05 (\"Yes, larger cells\"): the old 80x64 cell cut the old picture and held the rebuild to 0.36; the cell is now sized to the aircraft.",
		"frames": {}},
	# muzzle12c: the five flying units below carry their flying height in the muzzle z too (gun height + ALT.tr 6.5,
	# sr 3.0, sd 0.85, sh 1.4, rc 0.3), as the Patron does: _fly lifts the model by ALT inside the model function, but
	# g12_rb projects the muzzle point AND draws the fire-frame flash (_fx) on the unlifted pose, so both sat under the gun
	# (transport 25 px). Keep each muzzle z = gun height + ALT[key] if either changes.
	"x_stealth_transport": {"shadow_sheet": true, "off": [0, 0], "cell": "auto", "fn": "stealth_transport", "kind": "tilt", "weapon": "mg", "muzzle": Vector3(7.7, 0.0, 1.25 + 6.5), "rec_m": 0.12, "kick12": 0.03,
		"scale": 0.4,
		"spin": {"part": "rotor", "blades": 3, "n": 8, "hz": {"idle": 16.0, "move": 18.0, "work": 16.0}, "ramp_s": 2.5, "skip": ["landed", "parked"]},
		"refs": [
			"Bell V-280 Valor tiltrotor: 15.4 m long, two 10.7 m three-blade proprotors at the wing tips, fixed engines with only the proprotor pylon tilting, about 25 m tip to tip - https://aerocorner.com/aircraft/bell-v-280-valor/ , https://vertipedia.vtol.org/aircraft/getAircraft/aircraftID/799 , https://www.Wikipedia.com/wiki/V-280_Valor",
			"Game definition (content/g10/defs_g10_core.json): Stealth Transport, 8 foot soldiers, hmg; old identity: faceted stealth tilt-rotor insert craft, box cargo fuselage, twin tip nacelles, H-tail, rear ramp"],
		"scale_note": "Drawn at 0.4 of true size (a 15.4 m tiltrotor, 25 m across its turning rotors), the largest that keeps the cell within 128 px. Owner decision 2026-12-05 (\"Yes, larger cells\"): the old 80x64 cell cut the old picture and held the rebuild to 0.24; the cell is now sized to the aircraft.",
		"frames": {"unload": {"bay": 1.0, "rope": 1.0, "rot": 0.5}}},
	"x_silent_rotor": {"shadow_sheet": true, "off": [0, 0], "cell": "auto", "fn": "silent_rotor", "kind": "heli", "weapon": "mg", "muzzle": Vector3(6.15, 0.0, 0.92 + 3.0), "rec_m": 0.12, "kick12": 0.03,
		"scale": 0.56,
		"spin": {"part": "rotor", "blades": 5, "n": 8, "hz": {"idle": 18.0, "move": 20.0, "work": 18.0}, "ramp_s": 2.5, "skip": ["landed", "parked"]},
		"refs": [
			"Boeing-Sikorsky RAH-66 Comanche: faceted low-observable fuselage, five-blade main rotor for low noise, canted shrouded fantail (fenestron) tail rotor, T-tail, chin three-barrel 20 mm turret, internal weapons bays whose doors swing out as stub wings with the missiles on them, retractable tail-wheel gear - https://en.wikipedia.com/wiki/RAH-66 , https://man.fas.org/dod-101/sys/ac/rah-66.htm , https://www.army-technology.com/projects/comanche/",
			"Game definition (content/g10/defs_g10_core.json): Silent Rotor, quiet_insert, hmg; old identity: slender quiet-insert helo, main rotor disc + fenestron, stub gun pods (shown in the gunship frame)"],
		"scale_note": "Drawn at 0.56 of true size (a 14 m helicopter with an 11.9 m rotor), the size the other factions' helicopters are drawn at. Owner decision 2026-12-05 (\"Yes, larger cells\"): the old 80x64 cell held the rebuild to 0.37; the cell is now sized to the aircraft.",
		"frames": {"gunship": {"bay": 1.0, "gunship": 1.0, "rot": 0.5}}},
	"x_stealth_drone": {"shadow_sheet": true, "off": [0, 0], "fn": "stealth_drone", "kind": "jet", "weapon": "mg", "muzzle": Vector3(1.2, 0.0, 0.28 + 0.85), "rec_m": 0.04, "kick12": 0.02,
		"refs": [
			"Northrop Grumman X-47B: tailless blended kite-planform flying wing, single buried turbofan with a dorsal intake and flat shielded exhaust, internal bays, tricycle gear - https://en.wikipedia.com/wiki/X-47B , https://www.naval-technology.com/projects/x-47b-unmanned-combat-air-system-carrier-ucas/ , https://www.globalsecurity.org/military/systems/aircraft/x-47b.htm",
			"Game definition (content/g10/defs_g10_core.json): Stealth Drone, radius 0.35, micro_drone_gun; old identity: flat diamond flying-wing UCAV, serrated edges, no rotors. Modelled as a 2.8 m tactical-size flying wing with the X-47B shaping."],
		"scale_note": "Drawn at the size it is modelled at (no scaling). The old picture carried its ground shadow inside the cell, so it measures taller than the aircraft alone; the shadow is now a ground shadow sheet the game draws under the aircraft.",
		"frames": {}},
	"x_shock_drone": {"shadow_sheet": true, "off": [0, 0], "fn": "shock_drone", "kind": "quad", "weapon": "mg", "muzzle": Vector3(1.12, 0.0, 0.3 + 1.4), "rec_m": 0.06, "kick12": 0.03,
		"spin": {"part": "rotor", "blades": 2, "n": 8, "hz": {"idle": 22.0, "move": 24.0, "work": 22.0}, "ramp_s": 0.5, "skip": []},
		"refs": [
			"Duke Robotics TIKAD: armed multirotor (eight rotors) carrying a rifle or grenade launcher on a stabilised robotic gimbal that absorbs the recoil, remotely aimed - https://newatlas.com/tikad-gun-toting-drone-military/50946/?amp=true , https://techcrunch.com/2017/08/17/a-defense-company-put-a-machine-gun-on-a-drone/ , https://www.suasnews.com/2020/07/tikad-drone-machine-gun",
			"Game definition (content/g10/defs_g10_core.json): Shock Drone, micro_drone_gun; old identity: compact X-frame multi-rotor striker, chin gun blister + rotor arms. Modelled as an X8: four arms with coaxial counter-rotating rotor pairs."],
		"scale_note": "Drawn at the size it is modelled at (no scaling). The old picture carried its ground shadow inside the cell, so it measures taller than the aircraft alone; the shadow is now a ground shadow sheet the game draws under the aircraft.",
		"frames": {}},
	"x_recon_drone": {"shadow_sheet": true, "off": [0, 0], "fn": "recon_drone", "kind": "prop", "weapon": "mg", "muzzle": Vector3(0.62, 0.0, 0.17 + 0.3), "rec_m": 0.03, "kick12": 0.02,
		"spin": {"part": "prop", "blades": 2, "n": 8, "hz": {"idle": 20.0, "move": 26.0, "work": 20.0}, "ramp_s": 0.4, "skip": ["landed", "parked"]},
		"refs": [
			"AeroVironment RQ-20 Puma AE: 2.8 m span, 1.4 m long, high wing, single nose tractor propeller, gimballed EO/IR payload under the fuselage, hand launched, deep-stall belly landing - https://en.wikipedia.org/wiki/AeroVironment_RQ-20_Puma , https://www.avinc.com/images/uploads/product_docs/PumaAE_Datasheet_Web_v1.2.pdf",
			"Game definition (content/g10/defs_g10_core.json): Recon Drone, sight 14, drone_gun; old identity: tiny high-wing spyglass, slender boom EO pod"],
		"scale_note": "Drawn at the size it is modelled at (no scaling). The old picture carried its ground shadow inside the cell, so it measures taller than the aircraft alone; the shadow is now a ground shadow sheet the game draws under the aircraft.",
		"frames": {}},
}


# ------------------------------------------------------------------ shared helpers
static func _f(a: Dictionary, k: String) -> float:
	return float(a.get(k, 0.0))


## Rotor phase 0..1 of one blade period: the spin layer's `spin`, else the body picture's `rot`.
static func _ph(a: Dictionary) -> float:
	return _f(a, "spin") if a.has("spin") else _f(a, "rot")


static func _so(a: Dictionary) -> bool:
	return bool(a.get("spin_only", false))


static func _no_spin(a: Dictionary) -> bool:
	return a.has("spin_off") and not a.has("spin")


static func _hd(a: Dictionary) -> bool:
	return _f(a, "hk") >= 2.0


static func _ell(rw: float, zc: float, rh: float, n := 10) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n:
		var t := TAU * (i + 0.5) / n
		o.append(Vector2(cos(t) * rw, zc + sin(t) * rh))
	return o


## Faceted (six-sided) low-observable section: chines at 0.15 h, flat top and flat belly.
static func _hex(w: float, zc: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(w, zc + 0.15 * h), Vector2(0.55 * w, zc + h), Vector2(-0.55 * w, zc + h), Vector2(-w, zc + 0.15 * h),
		Vector2(-0.62 * w, zc - h), Vector2(0.62 * w, zc - h)])


static func _disc(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color, n := 12, nl := Vector3(0, 0, 1), u := Vector3(1, 0, 0),
		v := Vector3(0, 1, 0)) -> void:
	var pts: Array = []
	for i in n:
		pts.append(c + (u * cos(TAU * i / n) + v * sin(TAU * i / n)) * r)
	M.dpoly(pt, T, pts, col, nl)


static func _ring(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color, u: Vector3, v: Vector3, n := 16) -> void:
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		M.dline(pt, T, c + (u * cos(a0) + v * sin(a0)) * r, c + (u * cos(a1) + v * sin(a1)) * r, col, u * cos(a0) + v * sin(a0))


## Flat plate (wing, stabiliser) from a right-side planform of Vector2(x, y) at height z, thickness th, mirrored to the
## left when mir. Returns nothing; the planform is drawn as a prism.
static func _plate(pt: Dictionary, T: Dictionary, pl: Array, z: float, th: float, rp: Array, mir := true, dz_tip := 0.0) -> void:
	for s: float in ([1.0, -1.0] if mir else [1.0]):
		var pts: Array = []
		for q: Vector2 in pl:
			pts.append(Vector3(q.x, s * q.y, z + dz_tip * absf(q.y) / 6.0))
		if s < 0.0:
			pts.reverse()
		M.prism(pt, T, pts, Vector3(0, 0, -th), rp)


static func _dots(pt: Dictionary, T: Dictionary, p0: Vector3, p1: Vector3, n: int, col: Color, nl: Vector3) -> void:
	for i in n:
		M.dpx(pt, T, p0.lerp(p1, (float(i) + 0.5) / float(n)), col, nl)


static func _panel(pt: Dictionary, T: Dictionary, p: Vector3, u: Vector3, v: Vector3, col: Color, nl: Vector3) -> void:
	M.dline(pt, T, p, p + u, col, nl)
	M.dline(pt, T, p + u, p + u + v, col, nl)
	M.dline(pt, T, p + u + v, p + v, col, nl)
	M.dline(pt, T, p + v, p, col, nl)


## Sawtooth (serrated) edge line from p0 to p1, teeth of depth d along dn: the low-observable door and panel edges.
static func _saw(pt: Dictionary, T: Dictionary, p0: Vector3, p1: Vector3, n: int, d: Vector3, col: Color, nl: Vector3) -> void:
	for i in n:
		var a := p0.lerp(p1, float(i) / n)
		var b := p0.lerp(p1, (float(i) + 0.5) / n) + d
		var c := p0.lerp(p1, float(i + 1) / n)
		M.dline(pt, T, a, b, col, nl)
		M.dline(pt, T, b, c, col, nl)


## A barrel that recoils by rec * travel (no flash: the pipeline draws the flash at the unit's muzzle).
static func _barrel(pt: Dictionary, T: Dictionary, b0: Vector3, b1: Vector3, r: float, a: Dictionary, travel: float, col := DARK) -> void:
	var d := (b1 - b0).normalized()
	var k := _f(a, "rec") * travel
	L.rod(pt, T, b0 - d * k * 0.3, b1 - d * k, r, L.rp(col), 5)


## Rotor about an axis: the turning disc with blurred blades, or (landed, body picture) still blades.
static func _rotor(pt: Dictionary, T: Dictionary, c: Vector3, axis: Vector3, r: float, nb: int, ang: float, a: Dictionary, droop := 0.0,
		nrm := Vector3.ZERO) -> void:
	axis = axis.normalized()
	var nl := axis if nrm == Vector3.ZERO else nrm
	var u := Vector3(0, 1, 0).cross(axis)
	if u.length() < 0.1:
		u = Vector3(1, 0, 0)
	u = u.normalized()
	var v := axis.cross(u).normalized()
	if _f(a, "landed") > 0.5 and not a.has("spin"):
		for i in nb:
			var t := ang + TAU * i / nb
			var d := u * cos(t) + v * sin(t)
			var w := (u * -sin(t) + v * cos(t)) * 0.09 * maxf(1.0, r / 2.0)
			var tip := c + d * r - axis * droop
			M.dpoly(pt, T, [c + d * 0.15 * r + w, tip + w, tip - w, c + d * 0.15 * r - w], Color(BLADE_C.r, BLADE_C.g, BLADE_C.b, 1.0), nl)
		return
	RV._spin12(pt, T, c, u, v, r, ang, nb, nl, BLADE_C)


## Battle damage: soot scorches and shot holes at (point, normal) spots, smoke trailing from an engine.
static func _damage(pt: Dictionary, T: Dictionary, a: Dictionary, spots: Array, smoke_at: Vector3, sc := 1.0) -> void:
	var d := _f(a, "damaged")
	if d <= 0.0:
		return
	for i in spots.size():
		var e: Array = spots[i]
		var p: Vector3 = e[0]
		var n: Vector3 = (e[1] as Vector3).normalized()
		var u := n.cross(Vector3(0, 0, 1))
		if u.length() < 0.1:
			u = Vector3(1, 0, 0)
		u = u.normalized()
		var v := n.cross(u).normalized()
		var r := 0.35 * sc * d
		M.dpoly(pt, T, [p + u * r + n * 0.02, p + v * r * 0.7 + n * 0.02, p - u * r * 0.8 + n * 0.02, p - v * r * 0.6 + n * 0.02], SOOT, n)
		M.dpx(pt, T, p + n * 0.03 + u * 0.08 * sc, HOLE, n)
		M.dpx(pt, T, p + n * 0.03 - v * 0.1 * sc, HOLE, n)
		if d < 0.99:                                                                                       # hit: the strike's spark
			M.dpx(pt, T, p + n * 0.12, HOT, n)
			M.dpx(pt, T, p + n * 0.2 + u * 0.1 * sc, AMBER, n)
	for j in 3:
		RV._puff(pt, T, smoke_at + Vector3(-0.35 * j * sc, 0, 0.25 * j * sc), clampf(0.25 + 0.3 * j, 0.0, 1.0) * d, sc * (1.6 if sc >= 0.5 else 0.8))


## Engine glow: hot exhaust core that flickers with exh / t and brightens with move.
static func _glow(pt: Dictionary, T: Dictionary, c: Vector3, r: float, a: Dictionary, nl := Vector3(-1, 0, 0), u := Vector3(0, 1, 0),
		v := Vector3(0, 0, 1)) -> void:
	if _f(a, "landed") > 0.5:
		_disc(pt, T, c, r, Color8(40, 30, 26), 10, nl, u, v)
		return
	var g := clampf(0.55 + 0.2 * sin(TAU * (_f(a, "exh") + _f(a, "t"))) + 0.25 * _f(a, "move"), 0.0, 1.0)
	_disc(pt, T, c, r, Color(0.95, 0.42, 0.16, 0.55 + 0.35 * g), 10, nl, u, v)
	_disc(pt, T, c + nl * 0.02, r * 0.55, Color(1.0, 0.85, 0.5, 0.5 + 0.45 * g), 8, nl, u, v)
	if _f(a, "move") > 0.0:                                                                                 # heat shimmer plume
		M.dline(pt, T, c + nl * 0.1, c + nl * (0.5 + 0.4 * g) * r * 4.0, Color(1.0, 0.7, 0.4, 0.35), nl)


static func _team(pt: Dictionary, T: Dictionary, pts: Array, nl := Vector3(0, 0, 1)) -> void:
	M.dpoly(pt, T, pts, TEAMG, nl, true)


# ------------------------------------------------------------------ Patron CAS (low-observable close air support jet)
static func _cas(S: Array, T: Dictionary, a: Dictionary) -> void:
	if _so(a):
		return
	var pt := M.part(S, 1)
	var sk: Array = L.rp(SKIN)
	var dk: Array = L.rp(DARK)
	var sl: Array = L.rp(SLATE)
	var ld := _f(a, "landed")
	var turn := _f(a, "turn")
	# faceted fuselage with chined nose
	M.loft(pt, T, [[7.6, _hex(0.08, 1.95, 0.06)], [6.5, _hex(0.48, 1.95, 0.38)], [4.8, _hex(0.8, 2.02, 0.6)], [2.5, _hex(1.15, 2.0, 0.7)],
		[-2.0, _hex(1.2, 2.0, 0.66)], [-5.0, _hex(0.82, 2.02, 0.5)], [-6.6, _hex(0.52, 2.05, 0.42)]], sk)
	# canopy (gold-tinted, one piece) with its frame
	var cn := M.part(S, 2)
	M.loft(cn, T, [[5.9, _ell(0.08, 2.4, 0.05)], [5.2, _ell(0.38, 2.5, 0.25)], [4.2, _ell(0.45, 2.6, 0.32)], [3.3, _ell(0.3, 2.6, 0.2)], [2.8, _ell(0.1, 2.55, 0.05)]],
		L.rp(GLASS), {"glass": true})
	M.dline(cn, T, Vector3(4.5, -0.44, 2.6), Vector3(4.5, 0.44, 2.6), RAM, Vector3(0, 0, 1))
	# low-mounted swept delta wing with leading-edge root extension, elevons that move with the turn
	var wing := [Vector2(3.4, 1.0), Vector2(1.6, 1.6), Vector2(-2.9, 6.2), Vector2(-4.1, 6.2), Vector2(-4.7, 1.1)]
	_plate(pt, T, wing, 1.72, 0.14, sl, true, -0.25)
	for s: float in [-1.0, 1.0]:
		var dfl := 0.35 * turn * s                                                                          # elevon: one up, one down
		var h0 := Vector3(-4.65, s * 1.4, 1.62)
		var h1 := Vector3(-4.15, s * 5.6, 1.48)
		var e := Vector3(-0.55, 0, -sin(dfl) * 0.55)
		M.dpoly(pt, T, [h0, h1, h1 + e, h0 + e], SKIN_L, Vector3(0, 0, 1))
		M.dline(pt, T, Vector3(-2.75, s * 6.15, 1.5), Vector3(3.3, s * 1.05, 1.74), RAM, Vector3(0, s * 0.2, 1))   # RAM leading edge
		# caret intakes with diverterless bump
		M.prism(pt, T, [Vector3(3.4, s * 1.05, 2.25), Vector3(1.4, s * 1.25, 2.3), Vector3(1.4, s * 1.25, 1.65), Vector3(3.0, s * 1.02, 1.75)], Vector3(0, -s * 0.12, 0), dk)
		M.dpoly(pt, T, [Vector3(3.42, s * 1.12, 2.22), Vector3(3.02, s * 1.1, 1.78), Vector3(3.0, s * 1.3, 1.85), Vector3(3.35, s * 1.32, 2.2)], RAM, Vector3(1, s * 0.5, 0))
		M.dline(pt, T, Vector3(-1.3, s * 1.18, 1.9), Vector3(-0.4, s * 1.18, 1.92), RAM, Vector3(0, s, 0))     # wing-root gun port
		# underwing pylons and missiles (outer pair fixed, inner pair the ones that fire)
		for y: float in [3.0, 4.3]:
			L.bx(pt, T, -1.6 + 0.4 * (y - 3.0), 0.0 + 0.4 * (y - 3.0), s * y - 0.05, s * y + 0.05, 1.45, 1.62, dk)
	_plate(pt, T, [Vector2(-5.0, 0.55), Vector2(-5.9, 3.0), Vector2(-6.8, 3.0), Vector2(-6.9, 0.55)], 1.95, 0.1, sl)   # all-moving stabilisers
	# single canted fin with a rudder that follows the turn
	M.prism(pt, T, [Vector3(-3.4, 0.07, 2.55), Vector3(-6.5, 0.07, 2.45), Vector3(-7.0, 0.07, 4.7), Vector3(-6.0, 0.07, 4.7)], Vector3(0, -0.14, 0), sk)
	var rd := -0.4 * turn
	var r0 := Vector3(-6.55, 0.0, 2.6)
	var r1 := Vector3(-6.95, 0.0, 4.5)
	var re := Vector3(-0.5 * cos(rd), 0.5 * sin(rd), 0)
	M.dpoly(pt, T, [r0, r1, r1 + re, r0 + re], SKIN_L, Vector3(0, 1, 0))
	_team(pt, T, [Vector3(-5.6, 0.08, 3.7), Vector3(-6.3, 0.08, 3.7), Vector3(-6.45, 0.08, 4.25), Vector3(-5.85, 0.08, 4.25)], Vector3(0, 1, 0))
	_team(pt, T, [Vector3(-5.6, -0.08, 3.7), Vector3(-6.3, -0.08, 3.7), Vector3(-6.45, -0.08, 4.25), Vector3(-5.85, -0.08, 4.25)], Vector3(0, -1, 0))
	_team(pt, T, [Vector3(1.4, -0.3, 2.71), Vector3(1.4, 0.3, 2.71), Vector3(0.6, 0.3, 2.71), Vector3(0.6, -0.3, 2.71)])   # spine panel (old team spot)
	# engine nozzle with serrated lip and glow
	L.cylf(pt, T, -7.3, -6.55, 0.5, 2.05, dk, 12, {}, 0.42)
	_glow(pt, T, Vector3(-7.32, 0.0, 2.05), 0.36, a)
	# chin EOTS faceted window
	L.bx(pt, T, 5.0, 5.7, -0.22, 0.22, 1.42, 1.62, dk, Vector3(0.1, 0.0, 0.05))
	M.dpoly(pt, T, [Vector3(5.72, -0.16, 1.45), Vector3(5.72, 0.16, 1.45), Vector3(5.6, 0.16, 1.6), Vector3(5.6, -0.16, 1.6)], LENS, Vector3(1, 0, -0.3))
	# missiles: the inner left one launches in fire (motor flame and smoke trail), a new one is lifted from the bay in reload
	var fire_on := _f(a, "flash") > 0.0 or _f(a, "fire") > 0.0 or _f(a, "rec") > 0.0
	var rl := _f(a, "reload")
	var ldv := _f(a, "ld")
	var mc: Array = L.rp(Color8(78, 82, 86))
	for s: float in [-1.0, 1.0]:
		for y: float in [3.0, 4.3]:
			var dx := 0.0
			var pos := Vector3(-0.4 + 0.4 * (y - 3.0), s * y, 1.3)
			if s < 0.0 and y == 3.0:
				if rl > 0.0:
					pos = Vector3(-0.4, -0.5, 1.15).lerp(pos, ldv)
				elif fire_on:
					dx = 0.8 + 5.0 * _f(a, "fire") + 0.6 * _f(a, "rec")
			_missile(pt, T, pos + Vector3(dx, 0, -0.1 * dx / 5.0), mc, dx > 0.0, a)
			if dx > 0.0:
				M.dline(pt, T, pos + Vector3(dx - 1.3, 0, 0), pos + Vector3(-0.8, 0, 0.05), Color(0.8, 0.8, 0.78, 0.45))   # smoke trail
	# wingtip launch rails: in reload a fresh missile slides forward onto each rail (seen from every side)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -4.2, -2.6, s * 6.15, s * 6.3, 1.38, 1.46, dk)
		var off := -(1.0 - ldv) * 2.0 if rl > 0.0 else 0.0
		_missile(pt, T, Vector3(-3.1 + off, s * 6.22, 1.3), mc, false, a)
	# dorsal gun-ammunition door over the left intake (as the F-35A gun bay): opens and the belt runs in during reload
	var dh0 := Vector3(1.6, -0.55, 2.62)
	var dh1 := Vector3(-0.6, -0.55, 2.62)
	var dang := (0.3 + 1.2 * ldv) * rl
	var de := Vector3(0, 0.5 * cos(dang), 0.5 * sin(dang))
	if rl > 0.0:
		M.dpoly(pt, T, [dh0, dh1, dh1 + Vector3(0, 0.5, 0), dh0 + Vector3(0, 0.5, 0)], HOLE, Vector3(0, 0, 1))
		for j in 4:
			var bx := lerpf(1.4, -0.4, float(j) / 3.0)
			if float(j) / 3.0 <= ldv + 0.05:
				L.bx(pt, T, bx - 0.18, bx + 0.18, -0.5, -0.1, 2.5, 2.66, L.rp(OCHRE))
	M.dpoly(pt, T, [dh0, dh1, dh1 + de, dh0 + de], SKIN_L, Vector3(0, -sin(dang), cos(dang)))
	# internal weapons bay doors under the belly (open while a missile is lifted to the rail)
	var bay := maxf(_f(a, "bay"), sin(PI * ldv) * rl)
	for s: float in [-1.0, 1.0]:
		var h0 := Vector3(1.5, s * 0.72, 1.36)
		var h1 := Vector3(-2.4, s * 0.72, 1.36)
		var e := Vector3(0, -s * 0.62 * cos(bay * 1.4), -0.62 * sin(bay * 1.4))
		if bay > 0.05:
			M.dpoly(pt, T, [Vector3(1.5, s * 0.7, 1.35), Vector3(-2.4, s * 0.7, 1.35), Vector3(-2.4, 0, 1.35), Vector3(1.5, 0, 1.35)], HOLE, Vector3(0, 0, -1))
		M.dpoly(pt, T, [h0, h1, h1 + e, h0 + e], SKIN, Vector3(0, s * 0.3, -1))
	# landing gear: down only when landed
	if ld > 0.5:
		var gw: Array = L.rp(Color8(26, 27, 28))
		L.rod(pt, T, Vector3(5.0, 0.0, 1.45), Vector3(5.1, 0.0, 0.3), 0.07, L.rp(STEEL_D), 4)
		L.cylr(pt, T, 5.1, 0.3, -0.1, 0.1, 0.3, gw, 10)
		for s: float in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(-1.2, s * 1.4, 1.5), Vector3(-1.3, s * 1.7, 0.36), 0.08, L.rp(STEEL_D), 4)
			L.cylr(pt, T, -1.3, 0.36, s * 1.6, s * 1.86, 0.36, gw, 10)
	if _hd(a):
		_cas_hd(S, T, a)
	_damage(pt, T, a, [[Vector3(1.0, 1.2, 2.0), Vector3(0, 1, 0.3)], [Vector3(-2.5, -3.5, 1.7), Vector3(0, -0.2, 1)], [Vector3(-3.0, 0.4, 2.6), Vector3(0, 0.3, 1)]],
		Vector3(-6.8, 0.6, 2.4), 1.2)


static func _missile(pt: Dictionary, T: Dictionary, p: Vector3, mc: Array, burning: bool, a: Dictionary) -> void:
	L.cylf(pt, T, p.x - 1.0, p.x + 0.7, 0.11, p.z, mc, 8, {}, -1.0, p.y)
	L.cylf(pt, T, p.x + 0.7, p.x + 1.0, 0.11, p.z, mc, 8, {}, 0.01, p.y)
	M.dpx(pt, T, Vector3(p.x + 1.0, p.y, p.z), LENS, Vector3(1, 0, 0))
	for q: Vector3 in [Vector3(0, 0.22, 0), Vector3(0, -0.22, 0), Vector3(0, 0, 0.22), Vector3(0, 0, -0.22)]:
		M.dline(pt, T, Vector3(p.x - 0.95, p.y, p.z) + q * 0.5, Vector3(p.x - 0.8, p.y, p.z) + q, STEEL_D, q)
	if burning:
		var fl := 0.6 + 0.5 * _f(a, "flash")
		RV._flash(pt, T, Vector3(p.x - 1.02, p.y, p.z), Vector3(-1, 0, 0), fl)


static func _cas_hd(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.3)
		_saw(pt, T, Vector3(2.6, s * 1.12, 2.35), Vector3(-2.0, s * 1.15, 2.33), 7, Vector3(0, 0, -0.12), SEAM, nl)   # sawtooth panel edges
		_dots(pt, T, Vector3(4.6, s * 0.75, 1.75), Vector3(-5.5, s * 0.8, 1.85), 18, RIVET, nl)
		_panel(pt, T, Vector3(0.6, s * 1.16, 1.6), Vector3(-1.0, 0, 0), Vector3(0, 0, 0.45), SEAM, nl)            # avionics access
		M.dline(pt, T, Vector3(4.2, s * 0.62, 2.55), Vector3(3.0, s * 0.42, 2.62), SEAM, nl)                    # canopy sill
		M.dpoly(pt, T, [Vector3(-5.2, s * 0.6, 2.3), Vector3(-6.6, s * 0.48, 2.3), Vector3(-6.6, s * 0.44, 2.15), Vector3(-5.2, s * 0.6, 2.15)], STAIN, nl)
		_saw(pt, T, Vector3(-0.2, s * 2.0, 1.75), Vector3(-1.9, s * 4.2, 1.6), 5, Vector3(-0.1, 0, 0), SEAM, Vector3(0, 0, 1))   # wing panel
		for i in 3:                                                                                           # low-vis grey number
			M.dline(pt, T, Vector3(-3.4 - 0.25 * i, s * 1.0, 1.9), Vector3(-3.4 - 0.25 * i, s * 1.0, 2.15), Color8(84, 88, 94), nl)
	for i in 10:                                                                                              # serrated nozzle lip
		var t := TAU * i / 10.0
		M.dline(pt, T, Vector3(-7.3, cos(t) * 0.42, 2.05 + sin(t) * 0.42), Vector3(-7.42, cos(t + 0.3) * 0.36, 2.05 + sin(t + 0.3) * 0.36), STEEL_D,
			Vector3(-1, cos(t), sin(t)))
	M.dpx(pt, T, Vector3(5.74, 0.05, 1.55), Color8(220, 240, 250), Vector3(1, 0, 0))                       # EOTS glint


# ------------------------------------------------------------------ Stealth Transport (faceted tiltrotor, H-tail, rear ramp)
const TR_TIP := 5.25
static func _tr_tilt(a: Dictionary) -> float:
	if _f(a, "landed") > 0.5 or _f(a, "bay") > 0.0:
		return 0.0
	return 0.4 * _f(a, "move")                                                                               # pylons forward in flight


static func _tr(S: Array, T: Dictionary, a: Dictionary) -> void:
	if not _so(a):
		_tr_body(S, T, a)
	if _no_spin(a):
		return
	var rt := M.part(S, 3)
	var tl := _tr_tilt(a)
	for s: float in [-1.0, 1.0]:
		var piv := Vector3(0.6, s * TR_TIP, 3.35)
		var ax := Vector3(sin(tl), 0, cos(tl))
		_rotor(rt, T, piv + ax * 1.55, ax, 5.35, 3, s * (0.4 + _ph(a) * TAU / 3.0), a, 0.3)


static func _tr_body(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(SKIN)
	var dk: Array = L.rp(DARK)
	var sl: Array = L.rp(SLATE)
	var ld := _f(a, "landed")
	var bay := _f(a, "bay")
	M.loft(pt, T, [[7.6, _hex(0.1, 1.9, 0.08)], [6.5, _hex(0.62, 1.95, 0.55)], [4.8, _hex(1.1, 2.05, 0.95)], [0.0, _hex(1.25, 2.15, 1.05)],
		[-3.5, _hex(1.2, 2.2, 1.02)], [-5.5, _hex(0.72, 2.75, 0.55)], [-7.4, _hex(0.32, 3.05, 0.25)]], sk)
	# cockpit glazing, faceted
	var cn := M.part(S, 2)
	M.loft(cn, T, [[6.85, _ell(0.2, 2.15, 0.1)], [6.2, _ell(0.62, 2.45, 0.35)], [5.3, _ell(0.82, 2.75, 0.32)], [4.9, _ell(0.6, 2.9, 0.12)]], L.rp(GLASS), {"glass": true})
	M.dline(cn, T, Vector3(5.8, -0.75, 2.75), Vector3(5.8, 0.75, 2.75), RAM, Vector3(0, 0, 1))
	# sponsons with the main gear
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -2.6, 1.2, s * 1.05, s * 1.55, 1.15, 1.75, sk, Vector3(0.25, 0.1, 0.0))
		for i in 4:                                                                                           # cabin windows
			M.dpoly(pt, T, [Vector3(2.8 - 1.2 * i, s * 1.24, 2.3), Vector3(2.4 - 1.2 * i, s * 1.24, 2.3), Vector3(2.4 - 1.2 * i, s * 1.24, 2.55),
				Vector3(2.8 - 1.2 * i, s * 1.24, 2.55)], GLASS_D, Vector3(0, s, 0))
	# nose turret (12.7 mm), turns with scan
	var Tg := T
	if not a.is_empty():
		Tg = RV._piv(T, Vector3(6.4, 0.0, 1.35), _f(a, "scan") * 2.0)
	L.cylz(pt, T, 6.4, 0.0, 1.2, 1.5, 0.26, dk, 8)
	M.dpx(pt, T, Vector3(6.66, 0.14, 1.42), LENS, Vector3(1, 0, 0))
	_barrel(pt, Tg, Vector3(6.5, 0.0, 1.3), Vector3(7.7, 0.0, 1.25), 0.05, a, 0.12)
	# high wing with the team panel on top, tip engines and the tilting proprotor pylons
	_plate(pt, T, [Vector2(1.4, 0.0), Vector2(1.3, TR_TIP - 0.3), Vector2(-0.6, TR_TIP - 0.3), Vector2(-0.7, 0.0)], 3.35, 0.22, sl)
	L.bx(pt, T, -0.6, 1.4, -0.6, 0.6, 3.1, 3.45, sk, Vector3(0.3, 0.1, 0.1))                                  # wing-body fairing
	# team colour: a panel on top of the fairing (the old spot; it used to sit under the fairing and never showed)
	# and a band across each wing, inboard of the proprotor disc
	_team(pt, T, [Vector3(0.9, -0.4, 3.46), Vector3(0.9, 0.4, 3.46), Vector3(-0.2, 0.4, 3.46), Vector3(-0.2, -0.4, 3.46)])
	for s: float in [-1.0, 1.0]:
		_team(pt, T, [Vector3(0.95, s * 1.1, 3.36), Vector3(0.95, s * 3.0, 3.36), Vector3(-0.3, s * 3.0, 3.36), Vector3(-0.3, s * 1.1, 3.36)])
	var tl := _tr_tilt(a)
	for s: float in [-1.0, 1.0]:
		var y := s * TR_TIP
		L.cylf(pt, T, -1.7, 0.6, 0.45, 3.3, sk, 10, {}, 0.36, y)                                             # fixed engine nacelle
		L.cylf(pt, T, -2.0, -1.7, 0.36, 3.3, dk, 10, {}, 0.3, y)
		_glow(pt, T, Vector3(-2.02, y, 3.3), 0.22, a)
		var piv := Vector3(0.6, y, 3.35)
		var ax := Vector3(sin(tl), 0, cos(tl))
		L.rod(pt, T, piv - ax * 0.1, piv + ax * 1.3, 0.38, sk, 10)                                            # tilting proprotor gearbox
		L.rod(pt, T, piv + ax * 1.3, piv + ax * 1.7, 0.22, dk, 8)                                             # spinner / hub
		M.dline(pt, T, piv + Vector3(0, s * 0.39, 0), piv + Vector3(0, s * 0.39, 0) + ax * 1.2, RAM, Vector3(0, s, 0))
	# H-tail: stabiliser with twin fins at its tips
	_plate(pt, T, [Vector2(-6.4, 0.0), Vector2(-6.7, 2.1), Vector2(-7.5, 2.1), Vector2(-7.5, 0.0)], 3.25, 0.12, sl)
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(-6.5, s * 2.05, 2.6), Vector3(-7.6, s * 2.05, 2.6), Vector3(-7.8, s * 2.2, 4.7), Vector3(-7.1, s * 2.2, 4.7)],
			Vector3(0, -s * 0.12, 0), sk)
		# team colour clear of the proprotor discs: the stabiliser top and the outer face of each fin
		_team(pt, T, [Vector3(-6.62, s * 0.25, 3.26), Vector3(-6.78, s * 1.9, 3.26), Vector3(-7.42, s * 1.9, 3.26), Vector3(-7.42, s * 0.25, 3.26)])
		_team(pt, T, [Vector3(-6.85, s * 2.13, 3.4), Vector3(-7.6, s * 2.13, 3.4), Vector3(-7.72, s * 2.21, 4.5), Vector3(-7.15, s * 2.21, 4.5)], Vector3(0, s, 0))
	_team(pt, T, [Vector3(-1.9, -0.45, 3.26), Vector3(-1.9, 0.45, 3.26), Vector3(-4.6, 0.3, 3.3), Vector3(-4.6, -0.3, 3.3)])   # spine panel aft of the wing
	# roof band behind the cockpit: in forward flight the tilted proprotor discs lie over the tail on the head-on rows
	_team(pt, T, [Vector3(4.6, -0.5, 3.03), Vector3(4.6, 0.5, 3.03), Vector3(3.0, 0.55, 3.1), Vector3(3.0, -0.55, 3.1)])
	# rear ramp (lower leaf down, upper door up into the tail) by bay
	var hz := 1.15
	var rl := 2.25
	var ang := lerpf(-0.46, 0.32, bay)                                                                         # closed: follows the upswept belly
	var e := Vector3(-cos(ang) * rl, 0, -sin(ang) * rl)
	if bay > 0.02:
		M.dpoly(pt, T, [Vector3(-3.5, -0.95, hz + 0.02), Vector3(-3.5, 0.95, hz + 0.02), Vector3(-5.5, 0.55, 2.3), Vector3(-5.5, -0.55, 2.3)], HOLE,
			Vector3(0, 0, -1))
		M.dpoly(pt, T, [Vector3(-3.55, -0.9, 1.25), Vector3(-3.55, 0.9, 1.25), Vector3(-3.55, 0.9, 2.9), Vector3(-3.55, -0.9, 2.9)], Color8(40, 44, 40),
			Vector3(-1, 0, 0))                                                                             # cabin interior bulkhead
	M.dpoly(pt, T, [Vector3(-3.5, -0.95, hz), Vector3(-3.5, 0.95, hz), Vector3(-3.5, 0.75, hz) + e, Vector3(-3.5, -0.75, hz) + e], SKIN_L,
		Vector3(0, 0, -1).rotated(Vector3(0, 1, 0), -ang))
	var up_e := Vector3(-1.2 * cos(bay * 0.9), 0, 0.55 + 0.6 * sin(bay * 0.9))
	if bay > 0.02:
		M.dpoly(pt, T, [Vector3(-5.5, -0.55, 2.3), Vector3(-5.5, 0.55, 2.3), Vector3(-5.5, 0.4, 2.3) + up_e, Vector3(-5.5, -0.4, 2.3) + up_e], SKIN,
			Vector3(0, 0, -1))
	if _f(a, "rope") > 0.0:                                                                                 # fast rope and a trooper on it
		var re := Vector3(-3.5, 0.0, hz) + e
		M.dline(pt, T, re, re + Vector3(-0.2, 0, -3.0), Color8(60, 54, 40))
		var tp := re + Vector3(-0.15, 0, -1.6)
		L.bx(pt, T, tp.x - 0.15, tp.x + 0.15, -0.14, 0.14, tp.z - 0.9, tp.z, L.rp(Color8(46, 50, 46)))
		L.bx(pt, T, tp.x - 0.12, tp.x + 0.12, -0.11, 0.11, tp.z, tp.z + 0.25, L.rp(Color8(30, 32, 30)))
		if bay > 0.5:                                                                                       # next trooper waiting on the ramp
			var q := Vector3(-3.5, 0.3, hz) + e * 0.4
			L.bx(pt, T, q.x - 0.15, q.x + 0.15, q.y - 0.14, q.y + 0.14, q.z, q.z + 1.1, L.rp(Color8(46, 50, 46)))
	# gear: tucked in flight, down on the ground
	var gw: Array = L.rp(Color8(26, 27, 28))
	if ld > 0.5:
		L.rod(pt, T, Vector3(5.6, 0.0, 1.2), Vector3(5.65, 0.0, 0.3), 0.08, L.rp(STEEL_D), 4)
		L.cylr(pt, T, 5.65, 0.3, -0.12, 0.12, 0.3, gw, 10)
		for s: float in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(-0.6, s * 1.3, 1.2), Vector3(-0.6, s * 1.35, 0.38), 0.09, L.rp(STEEL_D), 4)
			L.cylr(pt, T, -0.6, 0.38, s * 1.22, s * 1.5, 0.38, gw, 10)
	if _hd(a):
		_tr_hd(S, T, a)
	_damage(pt, T, a, [[Vector3(1.5, 1.25, 2.4), Vector3(0, 1, 0.2)], [Vector3(-2.0, -1.22, 2.0), Vector3(0, -1, 0.2)], [Vector3(-0.2, 3.5, 3.4), Vector3(0, 0, 1)]],
		Vector3(-2.1, 5.25, 3.5), 1.3)


static func _tr_hd(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.15)
		_dots(pt, T, Vector3(4.5, s * 1.22, 1.6), Vector3(-3.3, s * 1.24, 1.65), 18, RIVET, nl)
		_dots(pt, T, Vector3(4.5, s * 1.22, 2.85), Vector3(-3.3, s * 1.22, 2.9), 16, RIVET, nl)
		_saw(pt, T, Vector3(3.6, s * 1.25, 1.95), Vector3(3.6, s * 1.25, 2.75), 3, Vector3(0.12, 0, 0), SEAM, nl)   # side door, serrated
		_saw(pt, T, Vector3(2.6, s * 1.25, 1.95), Vector3(2.6, s * 1.25, 2.75), 3, Vector3(0.12, 0, 0), SEAM, nl)
		M.dline(pt, T, Vector3(3.6, s * 1.25, 2.75), Vector3(2.6, s * 1.25, 2.75), SEAM, nl)
		_panel(pt, T, Vector3(-0.4, s * 5.25 + s * 0.3, 3.5), Vector3(-0.9, 0, 0), Vector3(0, 0, 0.18), SEAM, Vector3(0, s, 0.5))   # engine cowl
		M.dpoly(pt, T, [Vector3(-2.0, s * 5.25, 3.55), Vector3(-3.0, s * 5.25, 3.5), Vector3(-3.0, s * 5.25, 3.4), Vector3(-2.0, s * 5.25, 3.42)], STAIN,
			Vector3(0, 0, 1))
		for i in 3:
			M.dline(pt, T, Vector3(-4.2 - 0.22 * i, s * 1.15, 2.4), Vector3(-4.2 - 0.22 * i, s * 1.15, 2.65), Color8(84, 88, 94), nl)
	_saw(pt, T, Vector3(1.3, -4.8, 3.36), Vector3(1.4, 4.8, 3.36), 14, Vector3(-0.1, 0, 0), SEAM, Vector3(0, 0, 1))   # wing panel line
	M.dpx(pt, T, Vector3(6.7, 0.0, 1.45), Color8(220, 240, 250), Vector3(1, 0, 0))


# ------------------------------------------------------------------ Silent Rotor (RAH-66 Comanche type quiet helicopter)
static func _sr(S: Array, T: Dictionary, a: Dictionary) -> void:
	if not _so(a):
		_sr_body(S, T, a)
	if _no_spin(a):
		return
	var rt := M.part(S, 3)
	var fp := M.part(S, 2)                                                                                  # fenestron fan in its duct (8 blades, 3x faster)
	var fc := Vector3(-6.45, 0.0, 2.45)
	if _f(a, "landed") <= 0.5 and not a.has("spin"):
		# airborne body picture (rbfix12): the game draws the spin layer over every airborne frame, so the body keeps
		# only a faint disc for the main rotor and the fan; still blades here showed under the turning ones
		var dc := Color(0.8, 0.85, 0.8, 0.16)
		var mc := Vector3(0.5, 0.0, 3.25)
		var mp: Array = []
		for i in 20:
			mp.append(mc + Vector3(cos(TAU * i / 20.0), sin(TAU * i / 20.0), 0.0) * 5.95)
		M.dpoly(rt, T, mp, dc, Vector3(0, 0, 1))
		for sd: float in [1.0, -1.0]:
			var fpts: Array = []
			for i in 12:
				fpts.append(fc + Vector3(cos(TAU * i / 12.0), 0.0, sin(TAU * i / 12.0)) * 0.52)
			M.dpoly(fp, T, fpts, dc, Vector3(0, sd, 0))
		return
	_rotor(rt, T, Vector3(0.5, 0.0, 3.25), Vector3(0, 0, 1), 5.95, 5, 0.3 + _ph(a) * TAU / 5.0, a, 0.25)
	if _f(a, "landed") > 0.5 and not a.has("spin"):
		for i in 8:
			var t := TAU * i / 8.0
			for sd: float in [1.0, -1.0]:
				M.dline(fp, T, fc, fc + Vector3(cos(t), 0, sin(t)) * 0.5, Color(BLADE_C.r, BLADE_C.g, BLADE_C.b, 1.0), Vector3(0, sd, 0))
	else:
		for sd: float in [1.0, -1.0]:                                                                       # seen through either side of the duct
			RV._spin12(fp, T, fc, Vector3(1, 0, 0), Vector3(0, 0, 1), 0.52, _ph(a) * 3.0 * TAU / 8.0, 8, Vector3(0, sd, 0), BLADE_C)


static func _sr_body(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(SKIN)
	var dk: Array = L.rp(DARK)
	var ld := _f(a, "landed")
	var bay := _f(a, "bay")
	M.loft(pt, T, [[6.3, _hex(0.1, 1.5, 0.08)], [5.2, _hex(0.5, 1.6, 0.45)], [3.0, _hex(0.75, 1.75, 0.65)], [0.0, _hex(0.8, 1.85, 0.7)],
		[-2.0, _hex(0.6, 1.95, 0.55)], [-3.6, _hex(0.32, 2.05, 0.3)]], sk)
	L.beam(pt, T, Vector3(-3.4, 0.0, 2.05), Vector3(-5.6, 0.0, 2.2), 0.42, 0.42, sk)                         # tail boom
	# shrouded fan fin with the duct, canted
	M.prism(pt, T, [Vector3(-5.4, 0.17, 1.75), Vector3(-7.25, 0.17, 1.75), Vector3(-7.6, 0.17, 3.55), Vector3(-6.6, 0.17, 3.55), Vector3(-5.6, 0.17, 2.35)],
		Vector3(0, -0.34, 0), sk)
	for s: float in [-1.0, 1.0]:
		_disc(pt, T, Vector3(-6.45, s * 0.175, 2.45), 0.58, Color8(24, 26, 28), 14, Vector3(0, s, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))
		_ring(pt, T, Vector3(-6.45, s * 0.18, 2.45), 0.62, SKIN_L, Vector3(1, 0, 0), Vector3(0, 0, 1), 16)
	# T-tail stabiliser with the team panels
	_plate(pt, T, [Vector2(-6.6, 0.0), Vector2(-6.75, 1.25), Vector2(-7.35, 1.25), Vector2(-7.55, 0.0)], 3.6, 0.1, L.rp(SLATE))
	_team(pt, T, [Vector3(-6.75, -1.1, 3.61), Vector3(-6.75, 1.1, 3.61), Vector3(-7.3, 1.1, 3.61), Vector3(-7.3, -1.1, 3.61)])
	_team(pt, T, [Vector3(-1.0, -0.25, 2.79), Vector3(-1.0, 0.25, 2.79), Vector3(-1.8, 0.25, 2.79), Vector3(-1.8, -0.25, 2.79)])   # dorsal spot
	# tandem canopy
	var cn := M.part(S, 2)
	M.loft(cn, T, [[5.2, _ell(0.12, 2.0, 0.06)], [4.4, _ell(0.42, 2.15, 0.3)], [3.2, _ell(0.48, 2.35, 0.38)], [2.0, _ell(0.42, 2.45, 0.3)], [1.5, _ell(0.15, 2.45, 0.08)]],
		L.rp(GLASS), {"glass": true})
	M.dline(cn, T, Vector3(3.2, -0.48, 2.4), Vector3(3.2, 0.48, 2.4), RAM, Vector3(0, 0, 1))
	M.dline(cn, T, Vector3(5.1, 0.0, 2.05), Vector3(1.6, 0.0, 2.72), RAM, Vector3(0, 0, 1))
	# engine fairing, faired bearingless hub on its mast
	L.bx(pt, T, -2.6, 1.2, -0.48, 0.48, 2.4, 2.78, sk, Vector3(0.5, 0.6, 0.12))
	L.rod(pt, T, Vector3(0.5, 0.0, 2.7), Vector3(0.5, 0.0, 3.2), 0.13, dk, 6)
	L.cylz(pt, T, 0.5, 0.0, 3.08, 3.36, 0.36, L.rp(Color8(44, 46, 50)), 10, {}, 0.2)
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(1.0, s * 0.5, 2.55), Vector3(0.6, s * 0.52, 2.6), Vector3(0.6, s * 0.52, 2.42), Vector3(1.0, s * 0.5, 2.42)], RAM, Vector3(0.5, s, 0))   # intakes
		M.dpoly(pt, T, [Vector3(-3.0, s * 0.22, 1.85), Vector3(-4.6, s * 0.22, 1.9), Vector3(-4.6, s * 0.18, 1.83), Vector3(-3.0, s * 0.18, 1.78)], Color8(16, 16, 18),
			Vector3(0, s, -0.6))                                                                          # downward IR-suppressed exhaust slots
	# nose sensor and the chin three-barrel gun that recoils and spins
	L.cylz(pt, T, 5.75, 0.0, 1.55, 1.85, 0.22, dk, 8)
	M.dpx(pt, T, Vector3(5.98, 0.0, 1.7), LENS, Vector3(1, 0, 0))
	var Tg := T
	# reload (rbfix12): the weapons-bay doors crack open and close, an ammunition cassette is lowered out of each bay
	# and the chin gun swings aft, step by step; before, only the still rotor blades changed between the reload frames
	var rload := _f(a, "reload") > 0.0
	var rld := clampf(_f(a, "ld"), 0.0, 1.0) if rload else 0.0
	if not a.is_empty():
		Tg = RV._piv(T, Vector3(4.4, 0.0, 1.0), _f(a, "scan") * 2.0 + (0.95 * PI * rld if rload else 0.0))
	L.cylz(pt, T, 4.4, 0.0, 0.88, 1.12, 0.22, dk, 8)
	var bs := _f(a, "rec") * 0.9 + _f(a, "fire") * 2.0
	for j in 3:
		var q := Vector3(0, cos(bs + TAU * j / 3.0), sin(bs + TAU * j / 3.0)) * 0.06
		_barrel(pt, Tg, Vector3(4.5, 0.0, 0.95) + q, Vector3(6.15, 0.0, 0.92) + q, 0.03, a, 0.12, Color8(40, 42, 46))
	if _f(a, "rec") > 0.0:                                                                                    # spent cases
		for j in 3:
			M.dpx(pt, T, Vector3(4.3 - 0.1 * j, 0.12 * (j - 1), 0.75 - 0.25 * j * (0.4 + _f(a, "fire"))), OCHRE)
	if rload:   # reload: an ammunition cassette lowered out of each bay on its trapeze, a step lower each frame
		var drop := 1.4 * rld
		var cc: Array = L.rp(Color8(80, 84, 88))
		for s: float in [-1.0, 1.0]:
			var top := Vector3(0.45, s * 0.55, 1.05)
			var cm := top - Vector3(0, 0, drop)
			for q: float in [-0.5, 0.5]:
				L.rod(pt, T, top + Vector3(q, 0, 0), cm + Vector3(q, 0, 0.1), 0.03, dk, 4)
			L.cylf(pt, T, cm.x - 0.75, cm.x + 0.75, 0.13, cm.z, cc, 6, {}, -1.0, cm.y)
	# side weapons-bay doors: closed flush, open (gunship) swung out as stub wings with a gun pod and missiles
	for s: float in [-1.0, 1.0]:
		var h0 := Vector3(1.7, s * 0.82, 1.6)
		var h1 := Vector3(-0.8, s * 0.82, 1.6)
		var dopen := maxf(bay, 0.5 * sin(PI * rld) if rload else 0.0)
		var ang := lerpf(-PI * 0.5, 0.05, dopen)
		var e := Vector3(0, s * cos(ang), sin(ang)) * 0.85
		if dopen > 0.02:
			M.dpoly(pt, T, [h0, h1, h1 + Vector3(0, 0, -0.6), h0 + Vector3(0, 0, -0.6)], HOLE, Vector3(0, s, 0))
		M.dpoly(pt, T, [h0, h1, h1 + e, h0 + e], SKIN_L, Vector3(0, s * 0.3, 1).rotated(Vector3(1, 0, 0), 0.0))
		if bay > 0.02:
			var w := h0.lerp(h1, 0.5) + e * 0.75
			var mc: Array = L.rp(Color8(80, 84, 88))
			L.rod(pt, T, w, w + Vector3(0, 0, -0.18), 0.04, dk, 4)
			L.cylf(pt, T, w.x - 0.8, w.x + 0.7, 0.14, w.z - 0.3, dk, 8, {}, 0.1, w.y)                       # gun pod
			M.dpx(pt, T, Vector3(w.x + 0.72, w.y, w.z - 0.3), Color8(14, 14, 14), Vector3(1, 0, 0))
			for q: float in [-0.3, 0.3]:                                                                       # missiles on the door
				L.cylf(pt, T, h0.x - 0.4 + q, h0.x + 0.4 + q, 0.08, (h0 + e * (0.35 + q)).z - 0.12, mc, 6, {}, -1.0, (h0 + e * (0.35 + q)).y)
	# retractable gear: two mains and a tail wheel down only when landed
	var gw: Array = L.rp(Color8(26, 27, 28))
	if ld > 0.5:
		for s: float in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(2.6, s * 0.55, 1.2), Vector3(2.7, s * 0.95, 0.3), 0.07, L.rp(STEEL_D), 4)
			L.cylr(pt, T, 2.7, 0.3, s * 0.88, s * 1.08, 0.3, gw, 10)
		L.rod(pt, T, Vector3(-5.4, 0.0, 1.85), Vector3(-5.5, 0.0, 0.22), 0.05, L.rp(STEEL_D), 4)
		L.cylr(pt, T, -5.5, 0.22, -0.06, 0.06, 0.22, gw, 8)
	if _hd(a):
		_sr_hd(S, T, a)
	_damage(pt, T, a, [[Vector3(1.2, 0.8, 1.9), Vector3(0, 1, 0.2)], [Vector3(-1.2, -0.62, 2.0), Vector3(0, -1, 0.2)], [Vector3(-4.4, 0.2, 2.35), Vector3(0, 0.4, 1)]],
		Vector3(-2.5, 0.5, 2.8), 1.0)


static func _sr_hd(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.15)
		_dots(pt, T, Vector3(4.5, s * 0.72, 1.35), Vector3(-2.0, s * 0.62, 1.55), 14, RIVET, nl)
		_dots(pt, T, Vector3(-3.6, s * 0.22, 2.1), Vector3(-5.6, s * 0.22, 2.25), 7, RIVET, Vector3(0, s, 0))
		if _f(a, "bay") <= 0.02:
			_saw(pt, T, Vector3(1.7, s * 0.82, 1.58), Vector3(-0.8, s * 0.82, 1.58), 6, Vector3(0, 0, -0.1), SEAM, nl)   # bay door edge
			_saw(pt, T, Vector3(1.7, s * 0.8, 0.85), Vector3(-0.8, s * 0.8, 0.85), 6, Vector3(0, 0, 0.1), SEAM, nl)
		_panel(pt, T, Vector3(-0.4, s * 0.5, 2.45), Vector3(-1.4, 0, 0), Vector3(0, 0, 0.25), SEAM, Vector3(0, s, 0.5))   # engine access
		_panel(pt, T, Vector3(4.0, s * 0.62, 1.25), Vector3(-0.8, 0, 0), Vector3(0, 0, 0.35), SEAM, nl)               # avionics bay
		M.dpoly(pt, T, [Vector3(-3.2, s * 0.24, 1.75), Vector3(-4.8, s * 0.24, 1.82), Vector3(-4.8, s * 0.22, 1.65), Vector3(-3.2, s * 0.24, 1.6)], STAIN, nl)
		for i in 3:
			M.dline(pt, T, Vector3(-2.6 - 0.2 * i, s * 0.5, 1.9), Vector3(-2.6 - 0.2 * i, s * 0.5, 2.12), Color8(84, 88, 94), nl)
	_ring(pt, T, Vector3(0.5, 0.0, 3.37), 0.3, SEAM, Vector3(1, 0, 0), Vector3(0, 1, 0), 12)


# ------------------------------------------------------------------ Stealth Drone (small X-47B-type flying wing)
const SD_Z := 0.45
static func _sd(S: Array, T: Dictionary, a: Dictionary) -> void:
	if _so(a):
		return
	var pt := M.part(S, 1)
	var sk: Array = L.rp(Color8(42, 44, 49))
	var dk: Array = L.rp(DARK)
	var turn := _f(a, "turn")
	# kite planform with the W trailing edge (right half, nose to centre tail)
	var pl := [Vector3(1.3, 0.0, SD_Z), Vector3(-0.35, 1.4, SD_Z - 0.02), Vector3(-0.62, 1.4, SD_Z - 0.02), Vector3(-0.2, 0.72, SD_Z),
		Vector3(-0.78, 0.0, SD_Z)]
	for s: float in [1.0, -1.0]:
		var pts: Array = []
		for q: Vector3 in pl:
			pts.append(Vector3(q.x, s * q.y, q.z))
		if s < 0.0:
			pts.reverse()
		M.prism(pt, T, pts, Vector3(0, 0, -0.07), sk)
	# blended centre body hump
	M.loft(pt, T, [[1.15, _hex(0.06, SD_Z + 0.02, 0.03)], [0.7, _hex(0.3, SD_Z + 0.05, 0.11)], [0.0, _hex(0.42, SD_Z + 0.06, 0.14)],
		[-0.6, _hex(0.25, SD_Z + 0.02, 0.07)]], sk)
	# dorsal intake and flat shielded exhaust
	M.dpoly(pt, T, [Vector3(0.55, -0.16, SD_Z + 0.17), Vector3(0.55, 0.16, SD_Z + 0.17), Vector3(0.35, 0.12, SD_Z + 0.2), Vector3(0.35, -0.12, SD_Z + 0.2)], RAM,
		Vector3(0.5, 0, 1))
	L.bx(pt, T, -0.75, -0.5, -0.16, 0.16, SD_Z - 0.02, SD_Z + 0.06, dk)
	_glow(pt, T, Vector3(-0.76, 0.0, SD_Z + 0.02), 0.06, a)
	_team(pt, T, [Vector3(0.15, -0.1, SD_Z + 0.205), Vector3(0.15, 0.1, SD_Z + 0.205), Vector3(-0.15, 0.1, SD_Z + 0.2), Vector3(-0.15, -0.1, SD_Z + 0.2)])
	# split drag-rudder elevons at the tips: open on the side the drone turns to
	for s: float in [-1.0, 1.0]:
		var opn := clampf(turn * s, 0.0, 1.0) * 0.6
		var h0 := Vector3(-0.58, s * 1.35, SD_Z - 0.03)
		var h1 := Vector3(-0.3, s * 0.85, SD_Z - 0.03)
		var d := Vector3(-0.15, 0, 0)
		M.dpoly(pt, T, [h0, h1, h1 + d + Vector3(0, 0, 0.12 * opn), h0 + d + Vector3(0, 0, 0.12 * opn)], Color8(58, 60, 66), Vector3(0, 0, 1))
		if opn > 0.0:
			M.dpoly(pt, T, [h0, h1, h1 + d - Vector3(0, 0, 0.12 * opn), h0 + d - Vector3(0, 0, 0.12 * opn)], Color8(36, 38, 42), Vector3(0, 0, -1))
		M.dline(pt, T, Vector3(1.28, s * 0.03, SD_Z), Vector3(-0.33, s * 1.38, SD_Z - 0.02), RAM, Vector3(0, s * 0.3, 1))   # RAM leading edge
	# chin gun in a faceted blister, ventral bay doors (open in bay / reload)
	L.bx(pt, T, 0.6, 0.95, -0.09, 0.09, SD_Z - 0.16, SD_Z - 0.04, dk, Vector3(0.05, 0.02, 0))
	_barrel(pt, T, Vector3(0.85, 0.0, SD_Z - 0.13), Vector3(1.2, 0.0, SD_Z - 0.17), 0.018, a, 0.04, Color8(26, 26, 28))
	var bay := maxf(_f(a, "bay"), _f(a, "reload"))
	for s: float in [-1.0, 1.0]:
		var h0 := Vector3(0.4, s * 0.22, SD_Z - 0.08)
		var h1 := Vector3(-0.35, s * 0.22, SD_Z - 0.08)
		var e := Vector3(0, -s * 0.2 * cos(bay * 1.4), -0.2 * sin(bay * 1.4))
		if bay > 0.05:
			M.dpoly(pt, T, [h0, h1, Vector3(-0.35, 0, SD_Z - 0.08), Vector3(0.4, 0, SD_Z - 0.08)], HOLE, Vector3(0, 0, -1))
			if s > 0.0 and _f(a, "reload") > 0.0:                                                         # ammo cassette lowered on its trapeze and swapped
				var ldv := _f(a, "ld")
				var cz := SD_Z - 0.12 - 0.45 * sin(PI * minf(1.0, ldv * 1.3))
				var cx := 0.2 - 0.5 * ldv
				M.dline(pt, T, Vector3(cx, -0.1, SD_Z - 0.08), Vector3(cx, -0.1, cz + 0.08), STEEL)
				M.dline(pt, T, Vector3(cx, 0.1, SD_Z - 0.08), Vector3(cx, 0.1, cz + 0.08), STEEL)
				L.bx(pt, T, cx - 0.2, cx + 0.2, -0.14, 0.14, cz - 0.08, cz + 0.08, L.rp(OCHRE))
				M.dline(pt, T, Vector3(cx + 0.2, 0.0, cz + 0.06), Vector3(0.75, 0.0, SD_Z - 0.12), Color8(120, 100, 50))   # feed belt
		M.dpoly(pt, T, [h0, h1, h1 + e, h0 + e], Color8(40, 42, 46), Vector3(0, 0, -1))
	if _f(a, "reload") > 0.0:                                                                               # dorsal magazine hatch: lid up, cassette lowered in
		var ldv := _f(a, "ld")
		var hh0 := Vector3(0.05, -0.2, SD_Z + 0.2)
		var hh1 := Vector3(-0.4, -0.2, SD_Z + 0.16)
		var lang := 0.5 + 1.4 * ldv
		var le := Vector3(0, -0.32 * cos(lang), 0.32 * sin(lang))
		M.dpoly(pt, T, [hh0, hh1, hh1 + Vector3(0, 0.38, 0), hh0 + Vector3(0, 0.38, 0)], HOLE, Vector3(0, 0, 1))
		M.dpoly(pt, T, [hh0, hh1, hh1 + le, hh0 + le], Color8(64, 66, 72), Vector3(0, -1, 0.4))
		var cp := Vector3(-0.95, 0.0, SD_Z + 0.85).lerp(Vector3(-0.17, 0.0, SD_Z + 0.25), ldv)
		L.bx(pt, T, cp.x - 0.2, cp.x + 0.2, -0.14, 0.14, cp.z - 0.07, cp.z + 0.07, L.rp(OCHRE))
		M.dpx(pt, T, cp + Vector3(0.21, 0, 0.0), RED, Vector3(1, 0, 0))
	if _f(a, "landed") > 0.5:
		for p: Vector3 in [Vector3(0.75, 0, 0), Vector3(-0.2, 0.3, 0), Vector3(-0.2, -0.3, 0)]:
			L.rod(pt, T, Vector3(p.x, p.y, SD_Z - 0.06), Vector3(p.x, p.y, 0.07), 0.018, L.rp(STEEL_D), 3)
			L.cylr(pt, T, p.x, 0.07, p.y - 0.025, p.y + 0.025, 0.07, L.rp(DARK), 6)
	if _hd(a):
		var hp := M.part(S, 2)
		for s: float in [-1.0, 1.0]:
			_saw(hp, T, Vector3(0.5, s * 0.3, SD_Z + 0.13), Vector3(-0.3, s * 0.36, SD_Z + 0.13), 4, Vector3(0, -s * 0.05, 0), SEAM, Vector3(0, 0, 1))
			_dots(hp, T, Vector3(0.3, s * 0.5, SD_Z + 0.01), Vector3(-0.3, s * 1.15, SD_Z - 0.01), 5, RIVET, Vector3(0, 0, 1))
			M.dline(hp, T, Vector3(-0.2, s * 0.72, SD_Z + 0.005), Vector3(-0.45, s * 1.3, SD_Z - 0.015), SEAM, Vector3(0, 0, 1))
		M.dpoly(hp, T, [Vector3(-0.5, -0.14, SD_Z + 0.065), Vector3(-0.5, 0.14, SD_Z + 0.065), Vector3(-0.72, 0.1, SD_Z + 0.06), Vector3(-0.72, -0.1, SD_Z + 0.06)],
			STAIN, Vector3(0, 0, 1))
	_damage(pt, T, a, [[Vector3(0.0, 0.6, SD_Z + 0.02), Vector3(0, 0.2, 1)]], Vector3(-0.7, 0.0, SD_Z + 0.1), 0.3)


# ------------------------------------------------------------------ Shock Drone (X8 armed multirotor with a gimballed gun)
const SH_ARM := 1.2
const SH_Z := 0.55
static func _sh(S: Array, T: Dictionary, a: Dictionary) -> void:
	if not _so(a):
		_sh_body(S, T, a)
	if _no_spin(a):
		return
	var rp := M.part(S, 3)
	var ph := _ph(a)
	for i in 4:
		var t := PI * 0.25 + PI * 0.5 * i
		var m := Vector3(cos(t) * SH_ARM, sin(t) * SH_ARM, SH_Z + 0.2)
		var dirn := 1.0 if i % 2 == 0 else -1.0
		RV._spin12(rp, T, m + Vector3(0, 0, 0.12), Vector3(1, 0, 0), Vector3(0, dirn, 0), 0.48, ph * PI + 0.6 * i, 2, Vector3(0, 0, 1), BLADE_C)   # upper
		RV._spin12(rp, T, m - Vector3(0, 0, 0.12), Vector3(1, 0, 0), Vector3(0, -dirn, 0), 0.48, ph * PI + 1.3 * i, 2, Vector3(0, 0, -1), BLADE_C)  # lower, counter


static func _sh_body(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(Color8(46, 49, 54))
	var dk: Array = L.rp(DARK)
	var cb: Array = L.rp(Color8(28, 30, 32))
	# faceted central pod with battery packs
	M.loft(pt, T, [[0.55, _hex(0.1, SH_Z + 0.05, 0.06)], [0.35, _hex(0.26, SH_Z + 0.06, 0.13)], [-0.3, _hex(0.28, SH_Z + 0.06, 0.14)], [-0.5, _hex(0.12, SH_Z + 0.06, 0.07)]], sk)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -0.3, 0.2, s * 0.2, s * 0.32, SH_Z - 0.06, SH_Z + 0.05, L.rp(Color8(60, 64, 58)))
	_team(pt, T, [Vector3(0.15, -0.09, SH_Z + 0.205), Vector3(0.15, 0.09, SH_Z + 0.205), Vector3(-0.15, 0.09, SH_Z + 0.205), Vector3(-0.15, -0.09, SH_Z + 0.205)])
	L.rod(pt, T, Vector3(-0.2, 0.0, SH_Z + 0.2), Vector3(-0.25, 0.0, SH_Z + 0.42), 0.012, cb, 3)              # GPS / datalink mast
	L.cylz(pt, T, -0.25, 0.0, SH_Z + 0.42, SH_Z + 0.46, 0.05, dk, 6)
	# four carbon arms with the coaxial motor pairs, nav lights, landing legs
	for i in 4:
		var t := PI * 0.25 + PI * 0.5 * i
		var m := Vector3(cos(t) * SH_ARM, sin(t) * SH_ARM, SH_Z + 0.2)
		L.rod(pt, T, Vector3(cos(t) * 0.25, sin(t) * 0.22, SH_Z + 0.08), m, 0.035, cb, 4)
		L.cylz(pt, T, m.x, m.y, m.z - 0.1, m.z + 0.1, 0.06, L.rp(Color8(58, 60, 64)), 8)
		M.dpx(pt, T, m + Vector3(0, 0, -0.12), RED if m.y < 0.0 else GREEN)
		L.rod(pt, T, Vector3(cos(t) * 0.45, sin(t) * 0.45, SH_Z + 0.12), Vector3(cos(t) * 0.6, sin(t) * 0.6, 0.02), 0.018, cb, 3)
	# two-axis gimbal under the nose carrying a short rifle with its magazine; recoil is soaked by the gimbal
	var Tg := T
	if not a.is_empty():
		Tg = RV._piv(T, Vector3(0.45, 0.0, SH_Z - 0.12), _f(a, "scan") * 2.0, -0.06 * _f(a, "rec"))
	L.rod(pt, T, Vector3(0.4, 0.0, SH_Z - 0.06), Vector3(0.45, 0.0, SH_Z - 0.14), 0.04, dk, 6)
	L.cylr(pt, Tg, 0.45, SH_Z - 0.2, -0.12, 0.12, 0.07, dk, 8)                                                # gimbal yoke
	L.bx(pt, Tg, 0.25, 0.75, -0.05, 0.05, SH_Z - 0.3, SH_Z - 0.18, L.rp(Color8(40, 42, 40)))                  # receiver
	L.bx(pt, Tg, 0.4, 0.5, -0.03, 0.03, SH_Z - 0.42, SH_Z - 0.3, L.rp(OCHRE.darkened(0.3)))                  # magazine
	_barrel(pt, Tg, Vector3(0.75, 0.0, SH_Z - 0.25), Vector3(1.12, 0.0, SH_Z - 0.25), 0.02, a, 0.06, Color8(24, 24, 26))
	L.bx(pt, Tg, 0.55, 0.7, -0.03, 0.03, SH_Z - 0.18, SH_Z - 0.13, dk)                                       # optic
	M.dpx(pt, Tg, Vector3(0.71, 0.0, SH_Z - 0.155), LENS, Vector3(1, 0, 0))
	if _f(a, "rec") > 0.0:
		for j in 2:
			M.dpx(pt, T, Vector3(0.45, 0.1 + 0.05 * j, SH_Z - 0.3 - 0.15 * j * (0.5 + _f(a, "fire"))), OCHRE)
	if _f(a, "reload") > 0.0:                                                                                # magazine swap: old one drops, new one rises
		var ldv := _f(a, "ld")
		L.bx(pt, Tg, 0.4, 0.5, -0.03, 0.03, SH_Z - 0.62 - 0.4 * ldv, SH_Z - 0.5 - 0.4 * ldv, L.rp(OCHRE))
	if _hd(a):
		var hp := M.part(S, 2)
		for i in 4:
			var t := PI * 0.25 + PI * 0.5 * i
			M.dline(hp, T, Vector3(cos(t) * 0.25, sin(t) * 0.22, SH_Z + 0.115), Vector3(cos(t) * SH_ARM, sin(t) * SH_ARM, SH_Z + 0.235), Color8(62, 66, 64),
				Vector3(0, 0, 1))
			_ring(hp, T, Vector3(cos(t) * SH_ARM, sin(t) * SH_ARM, SH_Z + 0.31), 0.065, SEAM, Vector3(1, 0, 0), Vector3(0, 1, 0), 8)
		for s: float in [-1.0, 1.0]:
			_dots(hp, T, Vector3(0.35, s * 0.26, SH_Z + 0.1), Vector3(-0.3, s * 0.28, SH_Z + 0.1), 5, RIVET, Vector3(0, s, 0.3))
			M.dline(hp, T, Vector3(-0.28, s * 0.32, SH_Z + 0.0), Vector3(0.18, s * 0.32, SH_Z + 0.0), AMBER.darkened(0.3), Vector3(0, s, 0))
	_damage(pt, T, a, [[Vector3(0.1, 0.25, SH_Z + 0.12), Vector3(0, 1, 0.4)]], Vector3(-0.2, 0.0, SH_Z + 0.25), 0.35)


# ------------------------------------------------------------------ Recon Drone (Puma AE type high-wing hand-launched UAV)
const RC_Z := 0.4
static func _rc(S: Array, T: Dictionary, a: Dictionary) -> void:
	if not _so(a):
		_rc_body(S, T, a)
	if _no_spin(a):
		return
	var pp := M.part(S, 3)
	var c := Vector3(0.74, 0.0, RC_Z + 0.02)
	var ang := 0.4 + _ph(a) * PI
	for sd: float in [1.0, -1.0]:                                                                           # both faces of the disc
		_rotor(pp, T, c, Vector3(1, 0, 0), 0.36, 2, ang, a, 0.0, Vector3(sd, 0, 0))
	if not (_f(a, "landed") > 0.5 and not a.has("spin")):
		for i in 2:                                                                                         # the blades themselves, opaque
			var t := ang + PI * i
			var d := Vector3(0, cos(t), sin(t))
			var w := Vector3(0, -sin(t), cos(t)) * 0.03
			for sd: float in [1.0, -1.0]:
				M.dpoly(pp, T, [c + d * 0.04 + w, c + d * 0.34 + w, c + d * 0.34 - w, c + d * 0.04 - w], Color(0.12, 0.13, 0.14, 1.0), Vector3(sd, 0, 0))


static func _rc_body(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(Color8(70, 74, 80))
	var dk: Array = L.rp(DARK)
	var sl: Array = L.rp(Color8(96, 100, 106))
	var turn := _f(a, "turn")
	# slender pod fuselage tapering into the tail boom
	M.loft(pt, T, [[0.64, _ell(0.05, RC_Z + 0.02, 0.05)], [0.45, _ell(0.085, RC_Z + 0.02, 0.09)], [0.0, _ell(0.09, RC_Z + 0.03, 0.1)], [-0.3, _ell(0.05, RC_Z + 0.06, 0.05)],
		[-0.75, _ell(0.022, RC_Z + 0.08, 0.022)]], sk)
	L.cylf(pt, T, 0.6, 0.72, 0.035, RC_Z + 0.02, dk, 8, {}, 0.015)                                              # motor / spinner
	# high wing on its pylon, dihedral tips, ailerons with the turn
	L.bx(pt, T, -0.12, 0.18, -0.03, 0.03, RC_Z + 0.1, RC_Z + 0.2, sk)
	_plate(pt, T, [Vector2(0.2, 0.0), Vector2(0.18, 1.05), Vector2(-0.02, 1.05), Vector2(-0.04, 0.0)], RC_Z + 0.22, 0.03, sl)
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(0.18, s * 1.05, RC_Z + 0.22), Vector3(0.14, s * 1.4, RC_Z + 0.32), Vector3(0.0, s * 1.4, RC_Z + 0.32), Vector3(-0.02, s * 1.05, RC_Z + 0.22)],
			Vector3(0, 0, -0.025), sl)
		var dfl := 0.5 * turn * s
		var h0 := Vector3(-0.03, s * 0.6, RC_Z + 0.205)
		var h1 := Vector3(-0.02, s * 1.04, RC_Z + 0.205)
		var e := Vector3(-0.08, 0, -sin(dfl) * 0.08)
		M.dpoly(pt, T, [h0, h1, h1 + e, h0 + e], Color8(82, 86, 92), Vector3(0, 0, 1))
	_team(pt, T, [Vector3(0.15, -0.12, RC_Z + 0.225), Vector3(0.15, 0.12, RC_Z + 0.225), Vector3(0.0, 0.12, RC_Z + 0.225), Vector3(0.0, -0.12, RC_Z + 0.225)])
	# conventional tail: stabiliser and fin with rudder
	_plate(pt, T, [Vector2(-0.62, 0.0), Vector2(-0.66, 0.34), Vector2(-0.76, 0.34), Vector2(-0.78, 0.0)], RC_Z + 0.09, 0.015, sl)
	M.prism(pt, T, [Vector3(-0.6, 0.01, RC_Z + 0.1), Vector3(-0.78, 0.01, RC_Z + 0.1), Vector3(-0.8, 0.01, RC_Z + 0.3), Vector3(-0.7, 0.01, RC_Z + 0.3)], Vector3(0, -0.02, 0), sl)
	# EO/IR gimbal ball under the belly, turning with scan, and the small gun under the nose
	var gy := _f(a, "scan") * 3.0 + _f(a, "t") * 1.5
	L.cylz(pt, T, 0.15, 0.0, RC_Z - 0.16, RC_Z - 0.06, 0.06, dk, 8)
	M.dpx(pt, T, Vector3(0.15 + 0.06 * cos(gy), 0.06 * sin(gy), RC_Z - 0.12), LENS, Vector3(cos(gy), sin(gy), 0))
	L.bx(pt, T, 0.3, 0.45, -0.025, 0.025, RC_Z - 0.12, RC_Z - 0.06, dk)
	_barrel(pt, T, Vector3(0.42, 0.0, RC_Z - 0.09), Vector3(0.62, 0.0, RC_Z - 0.23 + 0.1), 0.012, a, 0.03, Color8(24, 24, 26))
	if _f(a, "landed") > 0.5:                                                                                  # deep-stall belly landing: skid plate
		L.bx(pt, T, -0.2, 0.3, -0.04, 0.04, 0.02, RC_Z - 0.08, L.rp(Color8(40, 42, 44)))
	if _f(a, "reload") > 0.0:                                                                                # top payload hatch: lid up, ammo box lowered in
		var ldv := _f(a, "ld")
		var hh0 := Vector3(0.3, -0.07, RC_Z + 0.1)
		var hh1 := Vector3(0.3, 0.07, RC_Z + 0.1)
		var lang := 0.4 + 1.5 * ldv
		var le := Vector3(-0.3 * cos(lang), 0, 0.3 * sin(lang))
		M.dpoly(pt, T, [hh0, hh1, hh1 + Vector3(-0.3, 0, 0), hh0 + Vector3(-0.3, 0, 0)], HOLE, Vector3(0, 0, 1))
		M.dpoly(pt, T, [hh0, hh1, hh1 + le, hh0 + le], Color8(84, 88, 94), Vector3(0, 0, 1))
		var cp := Vector3(-0.9, 0.0, RC_Z + 0.95).lerp(Vector3(0.12, 0.0, RC_Z + 0.16), ldv)
		L.bx(pt, T, cp.x - 0.18, cp.x + 0.18, -0.12, 0.12, cp.z - 0.07, cp.z + 0.07, L.rp(OCHRE))
		M.dpx(pt, T, cp + Vector3(0.19, 0, 0), RED, Vector3(1, 0, 0))
		M.dpoly(pt, T, [Vector3(0.3, 0.03, RC_Z - 0.06), Vector3(0.45, 0.03, RC_Z - 0.06), Vector3(0.45, 0.1, RC_Z + 0.02), Vector3(0.3, 0.1, RC_Z + 0.02)], AMBER,
			Vector3(0, 1, 0))
		M.dline(pt, T, Vector3(0.35, -0.2 + 0.2 * _f(a, "ld"), RC_Z - 0.09), Vector3(0.42, 0.0, RC_Z - 0.09), OCHRE)
	if _hd(a):
		var hp := M.part(S, 2)
		for s: float in [-1.0, 1.0]:
			M.dline(hp, T, Vector3(0.35, s * 0.09, RC_Z + 0.0), Vector3(-0.2, s * 0.08, RC_Z + 0.02), SEAM, Vector3(0, s, 0.2))
			_dots(hp, T, Vector3(0.15, s * 0.2, RC_Z + 0.225), Vector3(0.15, s * 1.0, RC_Z + 0.225), 5, RIVET, Vector3(0, 0, 1))
			M.dpx(hp, T, Vector3(0.05, s * 1.4, RC_Z + 0.32), RED if s < 0.0 else GREEN, Vector3(0, s, 0))
		M.dpx(hp, T, Vector3(0.21, 0.0, RC_Z - 0.11), Color8(220, 240, 250), Vector3(1, 0, 0))
	_damage(pt, T, a, [[Vector3(0.1, 0.0, RC_Z + 0.12), Vector3(0, 0.3, 1)]], Vector3(-0.1, 0.0, RC_Z + 0.2), 0.25)


# ------------------------------------------------------------------ flying height and in-cell ground shadow
## The old g12_anim aircraft pictures carry their ground shadow inside the cell (alpha 86, under the pivot) and the
## pipeline draws no shadow for flying kinds without a shadow sheet (board need rb.air_shadow). Until it does, each model
## lays its own shadow on the ground plane (its planform, rotor discs faint) and flies ALT metres above it, which
## matches the old picture's height over its shadow. Set SHADOW_IN_MODEL false if the pipeline takes the shadow over.
const SHADOW_IN_MODEL := false
const SHADE := Color(0.04, 0.06, 0.05, 0.34)
const SHADE_DISC := Color(0.04, 0.06, 0.05, 0.12)
const ALT := {"cas": 3.5, "tr": 6.5, "sr": 3.0, "sd": 0.85, "sh": 1.4, "rc": 0.3}


static func _mir(pl: Array) -> Array:
	var o: Array = []
	for q: Vector2 in pl:
		o.append(Vector3(q.x, q.y, 0.01))
	for i in range(pl.size() - 1, -1, -1):
		var q: Vector2 = pl[i]
		if absf(q.y) > 0.001:
			o.append(Vector3(q.x, -q.y, 0.01))
	return o


static func _shade(S: Array, T: Dictionary, key: String, a: Dictionary) -> void:
	if not SHADOW_IN_MODEL or _so(a):
		return
	var pt := M.part(S, 0)
	var up := Vector3(0, 0, 1)
	var spin := _f(a, "landed") < 0.5 and not _no_spin(a)
	match key:
		"cas":
			M.dpoly(pt, T, _mir([Vector2(7.6, 0.0), Vector2(3.4, 1.0), Vector2(1.6, 1.6), Vector2(-2.9, 6.2), Vector2(-4.1, 6.2), Vector2(-4.7, 1.1),
				Vector2(-5.9, 3.0), Vector2(-6.8, 3.0), Vector2(-7.3, 0.0)]), SHADE, up)
		"tr":
			M.dpoly(pt, T, _mir([Vector2(7.6, 0.0), Vector2(6.0, 0.9), Vector2(4.8, 1.25), Vector2(1.4, 1.25), Vector2(1.4, 5.7), Vector2(-0.7, 5.7),
				Vector2(-0.7, 1.25), Vector2(-5.5, 1.0), Vector2(-6.4, 0.8), Vector2(-6.7, 2.2), Vector2(-7.6, 2.2), Vector2(-7.6, 0.0)]), SHADE, up)
			if spin:
				for s: float in [-1.0, 1.0]:
					_disc(pt, T, Vector3(0.6 + 1.55 * sin(_tr_tilt(a)), s * TR_TIP, 0.02), 5.35, SHADE_DISC, 20, up)
		"sr":
			M.dpoly(pt, T, _mir([Vector2(6.3, 0.0), Vector2(4.8, 0.55), Vector2(2.0, 0.8), Vector2(-2.0, 0.6), Vector2(-3.6, 0.3), Vector2(-6.6, 0.25),
				Vector2(-6.75, 1.25), Vector2(-7.35, 1.25), Vector2(-7.6, 0.0)]), SHADE, up)
			if spin:
				_disc(pt, T, Vector3(0.5, 0.0, 0.02), 5.95, SHADE_DISC, 20, up)
		"sd":
			M.dpoly(pt, T, _mir([Vector2(1.3, 0.0), Vector2(-0.35, 1.4), Vector2(-0.62, 1.4), Vector2(-0.2, 0.72), Vector2(-0.78, 0.0)]), SHADE, up)
		"sh":
			M.dpoly(pt, T, _mir([Vector2(0.55, 0.0), Vector2(0.35, 0.28), Vector2(-0.3, 0.3), Vector2(-0.5, 0.0)]), SHADE, up)
			for i in 4:
				var t := PI * 0.25 + PI * 0.5 * i
				var m := Vector3(cos(t) * SH_ARM, sin(t) * SH_ARM, 0.01)
				M.dline(pt, T, Vector3(cos(t) * 0.3, sin(t) * 0.3, 0.01), m, SHADE, up)
				_disc(pt, T, m + Vector3(0, 0, 0.01), 0.48, SHADE_DISC if spin else Color(0, 0, 0, 0), 12, up)
		"rc":
			M.dpoly(pt, T, _mir([Vector2(0.2, 0.0), Vector2(0.18, 1.4), Vector2(0.0, 1.4), Vector2(-0.04, 0.1), Vector2(-0.62, 0.05), Vector2(-0.66, 0.34),
				Vector2(-0.76, 0.34), Vector2(-0.8, 0.0)]), SHADE, up)
			M.dpoly(pt, T, _mir([Vector2(0.75, 0.0), Vector2(0.45, 0.09), Vector2(0.2, 0.09)]), SHADE, up)


static func _fly(S: Array, T: Dictionary, a: Dictionary, key: String, fn: Callable) -> void:
	_shade(S, T, key, a)
	var Tb := M.sub(T, Vector3(0, 0, float(ALT[key]) * (1.0 - clampf(_f(a, "landed"), 0.0, 1.0))))
	fn.call(S, Tb, a)


# ------------------------------------------------------------------ entry points (UNITS fn)
static func patron_cas(S: Array, T: Dictionary, a := {}) -> void:
	_fly(S, T, a, "cas", _cas)


static func stealth_transport(S: Array, T: Dictionary, a := {}) -> void:
	_fly(S, T, a, "tr", _tr)


static func silent_rotor(S: Array, T: Dictionary, a := {}) -> void:
	_fly(S, T, a, "sr", _sr)


static func stealth_drone(S: Array, T: Dictionary, a := {}) -> void:
	_fly(S, T, a, "sd", _sd)


static func shock_drone(S: Array, T: Dictionary, a := {}) -> void:
	_fly(S, T, a, "sh", _sh)


static func recon_drone(S: Array, T: Dictionary, a := {}) -> void:
	_fly(S, T, a, "rc", _rc)
