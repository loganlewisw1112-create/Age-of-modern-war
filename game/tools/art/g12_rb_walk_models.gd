extends RefCounted
## REBUILD12 lane rb_walk: the Colossus walker, the Exo Mule load carrier and the four Shadow Coalition small craft
## rebuilt as models (docs/g12/REBUILD12_CONTRACT.md, notes in docs/g12/anim12/rb_walk.md). Metres; x forward,
## y to the side (+y is the side the gait tables call "left", as in g12_roster_models_veh.gd), z up.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const RV = preload("res://tools/art/g12_roster_models_veh.gd")   # read-only: _ik, _hp, _piv, _hull, gait12, _gun, _smoke, _puff

# ------------------------------------------------------------------ palette
const C_HULL := Color8(58, 62, 70)       # Colossus: dark machine hull (sampled from the old picture)
const C_HULL_D := Color8(40, 43, 50)
const C_PLATE := Color8(134, 140, 148)   # the light deck plates
const C_SPIKE := Color8(44, 46, 54)
const CYAN := Color8(70, 228, 240)
const CYAN_D := Color8(36, 120, 132)
const RED := Color8(226, 62, 52)
const STEEL := Color8(118, 122, 126)
const CHROME := Color8(196, 202, 206)
const DARK := Color8(30, 32, 34)
const SCORCH := Color8(34, 30, 28)
const EMBER := Color8(255, 150, 60)
const TAN := Color8(160, 144, 106)       # Shadow Coalition sand (the old Exo Mule / smuggler hull)
const TAN_D := Color8(122, 108, 80)
const OLIVE := Color8(92, 94, 66)
const TEAL := Color8(52, 98, 106)        # Shadow Coalition cabin / canopy teal
const GLASS := Color8(40, 76, 88)
const NGREY := Color8(84, 90, 98)        # patrol boat haze grey
const NGREY_L := Color8(118, 124, 130)
const STEALTH := Color8(40, 43, 48)
const BALE := Color8(116, 118, 112)
const FOAM := Color(0.93, 0.97, 1.0, 0.62)
const WAKE := Color(0.82, 0.9, 0.95, 0.34)
const SLICK := Color(0.05, 0.05, 0.06, 0.45)
const TEAMG := Color8(152, 152, 152)

# ------------------------------------------------------------------ gait (MOTION12: lateral-sequence crawl)
## Legs LH, LF, RH, RF (as tools/art/g12_rb.gd GAITS). duty: share of the cycle a foot is planted (0.8 / 0.75: three
## feet always down); stride: metres the body travels per cycle; fx: resting foot position along travel (world m).
## Handed to the pipeline as UNITS.gait, which poses the feet (RB.foot) and writes motion12.gait from the same table.
const G_COL := {"phase": [0.0, 0.25, 0.5, 0.75], "duty": 0.8, "lift": 0.5, "stride": 1.44, "fx": [-2.07, 2.07, -2.07, 2.07],
	"side": [1, 1, -1, -1], "fore": [false, true, false, true], "turn": 0.16, "load": [0.06, 0.02, 0.012], "win": 0.3}
const G_MULE := {"phase": [0.0, 0.25, 0.5, 0.75], "duty": 0.75, "lift": 0.34, "stride": 1.46, "fx": [-1.456, 1.456, -1.456, 1.456],
	"side": [1, 1, -1, -1], "fore": [false, true, false, true], "turn": 0.3, "load": [0.04, 0.03, 0.02], "win": 0.3}
const GAIT := {"colossus": G_COL, "mule": G_MULE}

## Boats: model drawn at these factors along length / beam / height (_scaled): shorter so bow and stern stay in
## the 80x64 cell, taller and broader where the old picture was bigger.
const K_PATROL := Vector3(0.9, 1.0, 1.0)
const K_RIVER := Vector3(0.92, 1.08, 1.15)
const K_SMUGGLER := Vector3(0.86, 1.05, 1.15)
const K_MINI := Vector3(0.9, 1.15, 1.15)


const UNITS := {
	"m_colossus": {"cell": "auto", "fn": "colossus", "kind": "walker4", "weapon": "gun", "gait": G_COL, "stride_m": 1.44, "muzzle": Vector3(3.78, 0.0, 3.015),
		"rec_m": 0.36, "own_fx": true, "kick12": 0.12,
		"refs": [
			"General Electric Walking Truck (CAM), hydraulic quadruped, 1960s: https://en.wikipedia.org/wiki/Walking_Truck",
			"GE Walking Truck history (leg layout, hydraulic power unit): https://www.ge.com/news/reports/at-at-boy-ges-walking-truck-from-the-1960s-mixed-star-wars-with-jules-verne",
			"Boston Dynamics LS3: four hydraulic actuators per leg, crawl-to-trot gaits: https://en.wikipedia.org/wiki/Legged_Squad_Support_System",
			"Old m_colossus picture (dark hull, cyan lights, dorsal spike array, banded heavy gun): .plan/s12/base/g12_fit/units/m_colossus.png"],
		"scale_note": "Fictional superheavy walker drawn 0.9 times its model (COL_K) so the spike row and the gun stay inside the cell; still 1.1 to 1.3 times the old picture (about 5.5 m to the spike tips, feet 4.1 m apart). Cell grown (owner decision 2026-12-05, Yes, larger cells) only to hold the muzzle flash, now sized to the gun like the tanks flashes (rbfix12); the walker is the same size.",
		"frames": {"pulse": {"fire": 0.5, "flash": 1.0, "pulse": 1.0, "rec": 0.6, "smoke": 0.2}, "scale": {}}},
	"x_exo_mule": {"fn": "exo_mule", "kind": "walker4", "weapon": "mg", "gait": G_MULE, "stride_m": 1.46, "muzzle": Vector3(1.546, 0.0, 2.576),
		"rec_m": 0.1, "own_fx": true,
		"refs": [
			"LS3 photo, 2012 prototype (opened 2026-12-06): front knees point forward, hind knees point back, hydraulic lines down each leg, rubber hoof pads, sensor head at the front - https://commons.wikimedia.org/wiki/File:Legged_Squad_Support_System_robot_prototype.jpg",
			"LS3 article (opened 2026-12-06): horse-sized, 2.30 m long, 0.76 m wide, 1.52 m high, 362 kg, carries 180 kg of squad kit - https://en.wikipedia.org/wiki/Legged_Squad_Support_System",
			"DARPA LS3 program page: https://www.darpa.mil/program/legged-squad-support-system",
			"LS3 hydraulics (servo-valve cylinders, engine-driven pump): https://www.machinedesign.com/archive/pet-projects-go-robotic"],
		"scale_note": "LS3 is about 1.7 m long; the Exo Mule is drawn as an LS3 layout 1.12 times up (3.6 m body, 2.6 m to the gun; MULE_K) to keep the old unit's footprint.",
		"off": [-2, -5], "frames": {}},
	"x_patrol_boat": {"cell": "auto", "scale": 1.28, "fn": "patrol_boat", "kind": "boat", "weapon": "ac", "muzzle": Vector3(2.502, 0.0, 1.02), "rec_m": 0.15, "own_fx": true,
		"refs": [
			"US Navy Mark VI patrol boat (bow Mk 38 25 mm, pilothouse, stern platform, waterjets): https://en.wikipedia.org/wiki/Mark_VI_patrol_boat",
			"US Navy fact file, Mark VI: https://www.navy.mil/Resources/Fact-Files/Display-FactFiles/Article/2173363/mark-vi-patrol-boat",
			"Mk 38 25 mm machine gun system (remote mount, FLIR ball): https://www.navy.mil/Resources/Fact-Files/Display-FactFiles/Article/2167836/mk-38-25-mm-machine-gun-system/"],
		"scale_note": "Mark VI is 26 m; drawn at 8.0 m (scale 1.28 on the 5.6 m model): the length the other factions boats give a 26 m craft (their drawn length is about 4.0 x L^0.21 m: LCM-8 landing craft 22 m drawn 7.8 m, destroyer drawn 11.8 m). Measured on the whole picture, outline and stern gear included, as the other boats were; 1.43 measured 9% long (rbfix12c, 2026-12-06). Larger cell (owner decision 2026-12-05), rbfix12.",
		"off": [1, -9], "frames": {}},
	"x_river_ghost": {"cell": "auto", "scale": 1.17, "fn": "river_ghost", "kind": "boat", "weapon": "mg", "muzzle": Vector3(2.3, 0.0, 0.736), "rec_m": 0.08, "own_fx": true,
		"refs": [
			"Iranian fast attack craft: low flush hulls to cut radar cross-section (Tir II / IPS-18), faceted Peykaap III: https://www.naval-technology.com/features/featureiran-fast-attack-craft-fleet-behind-hyperbole/",
			"IRGC fast boats (hull forms, mounts): https://www.hisutton.com/Iran-IRGC-Air-Defense-Fast-Boat.html"],
		"scale_note": "Riverine stealth craft taken as a 15 m fast attack craft (an assumption, no source): drawn at 7.1 m (scale 1.17 on the 5.4 m model, measured on the whole picture; 1.32 measured 13% long, rbfix12c), 4.0 x L^0.21 m as for x_patrol_boat. Larger cell (owner decision 2026-12-05), rbfix12.",
		"off": [0, -9], "frames": {}},
	"x_smuggler_boat": {"cell": "auto", "scale": 1.09, "fn": "smuggler_boat", "kind": "boat", "weapon": "mg", "muzzle": Vector3(2.064, 0.0, 1.288), "rec_m": 0.08, "own_fx": true,
		"refs": [
			"Bladerunner 51 go-fast hull copied as the Seraj-1 (deep-V, open cockpit): https://en.wikipedia.com/wiki/Seraj",
			"Iranian speedboats from Bladerunner hulls: https://nationalinterest.org/node/91036",
			"Open fibreglass hull, triple outboards, wrapped bales, fuel drums: from the old picture and the two pages above; no go-fast page was opened (web budget spent, rbfix12)"],
		"scale_note": "Real go-fasts are 10 to 15 m (taken as 12.5 m); drawn at 6.9 m (scale 1.09 on the 5.8 m model, measured on the whole picture; 1.19 measured 7% long, rbfix12c), 4.0 x L^0.21 m as for x_patrol_boat. Larger cell (owner decision 2026-12-05), rbfix12.",
		"off": [-1, -10], "frames": {}},
	"x_mini_sub": {"cell": "auto", "scale": 1.42, "fn": "mini_sub", "kind": "sub", "weapon": "rocket", "muzzle": Vector3(1.458, 0.0, 0.575), "own_fx": true,
		"refs": [
			"Ghadir-class midget submarine (29 m, 2.75 m beam, small sail with periscope): https://en.wikipedia.org/wiki/Ghadir-class_submarine",
			"Iranian submarine forces (Ghadir, Nahang): https://www.hisutton.com/Iran_Submarine_forces.html",
			"Yono / Ghadir midget submarine: https://www.globalsecurity.org/military/world/iran/ghadir.htm"],
		"scale_note": "Ghadir is 29 m; drawn awash at 8.2 m (scale 1.42 on the 5.0 m model, measured on the whole picture; 1.64 measured 15% long, rbfix12c), 4.0 x L^0.21 m as for x_patrol_boat. Larger cell (owner decision 2026-12-05), rbfix12.",
		"off": [1, -8], "frames": {}},
}


static func _f(a: Dictionary, k: String) -> float:
	return float(a.get(k, 0.0))


## Posed ground point of leg l from its rest point f0 (world metres): the pipeline's RB.foot when it hands over its
## gait (a.gait_def, a.stride), else the same lateral-sequence crawl from GAIT (previews).
static func foot(a: Dictionary, gk: String, l: int, f0: Vector3) -> Vector3:
	if a.has("gait_def"):
		return load("res://tools/art/g12_rb.gd").foot(a, l, f0)
	var g: Dictionary = GAIT[gk]
	if a.has("tstep"):
		var o := RV.gait12(_f(a, "tstep"), float(g.phase[l]), float(g.duty), float(g.turn) / float(g.duty), float(g.lift) * 0.8)
		var w := _f(a, "turn_s") * o.x
		return Vector3(f0.x * cos(w) - f0.y * sin(w), f0.x * sin(w) + f0.y * cos(w), f0.z + o.z)
	if a.has("gait"):
		return f0 + RV.gait12(_f(a, "gait"), float(g.phase[l]), float(g.duty), float(a.get("stride", g.stride)), float(g.lift))
	return f0


## The body's answer to the legs, as deltas {lift, pitch, roll}: sinks as a landing foot takes the weight, rolls away
## from the lifted leg, dips on a fore-foot plant (only when gait is true: the pipeline adds that part itself);
## standing, the weight rocks from side to side over the planted feet (a.shift).
static func body(a: Dictionary, gk: String, gait := true) -> Dictionary:
	var b := {"lift": 0.0, "pitch": 0.0, "roll": 0.0}
	var key := "gait" if a.has("gait") else ("tstep" if a.has("tstep") else "")
	if key == "" or not gait:
		if a.has("shift"):
			b["roll"] = 0.02 * _f(a, "shift")
			b["lift"] = -0.012 * absf(_f(a, "shift"))
		return b
	var g: Dictionary = GAIT[gk]
	var t := _f(a, key)
	var duty := float(g.duty)
	var sw := 1.0 - duty
	var win := float(g.win)
	var sink := 0.0
	var roll := 0.0
	var pitch := 0.0
	for l in (g.phase as Array).size():
		var tau := fposmod(t - float(g.phase[l]), 1.0)
		if tau < sw:
			roll += float(g.side[l]) * sin(PI * tau / sw)
		else:
			var v := (tau - sw) / duty
			if v < win:
				var im := sin(PI * v / win)
				sink += im
				pitch += (-1.0 if bool(g.fore[l]) else 0.5) * im
	var ld: Array = g.load
	b["lift"] = -float(ld[0]) * sink
	b["roll"] = float(ld[1]) * roll
	b["pitch"] = float(ld[2]) * pitch
	return b


## Frames of a walker: [Tg ground frame (row yaw only: feet are planted here, whatever the body does), Tb body frame].
## The pipeline has already put lift / pitch / roll into T (the body); a preview adds the gait's body answer here.
static func _frames(T: Dictionary, a: Dictionary, gk: String) -> Array:
	var Tg: Dictionary = M.pose(T.o, T.yaw) if T.par == null else T
	var d := body(a, gk, not a.has("gait_def"))
	var Tb := RV._piv(T, Vector3.ZERO, 0.0, d.pitch, d.roll, d.lift)
	return [Tg, Tb]


## A point of the body frame Tb expressed in the ground frame Tg (both roots share o and yaw).
static func _toG(Tg: Dictionary, Tb: Dictionary, p: Vector3) -> Vector3:
	var w := M.wm(Tb, p) - M.wm(Tg, Vector3.ZERO)
	var y: float = -float(Tg.yaw) if Tg.par == null else 0.0
	return Vector3(w.x * cos(y) - w.y * sin(y), w.x * sin(y) + w.y * cos(y), w.z)


## Ground frame of any pose (boats: the water does not pitch with the hull).
static func _ground(T: Dictionary) -> Dictionary:
	return M.pose(T.o, T.yaw) if T.par == null else T


## How far a carried gun lags the body's pitch (rad).
static func lag(a: Dictionary, gk: String) -> float:
	var key := "gait" if a.has("gait") else ("tstep" if a.has("tstep") else "")
	if key == "":
		return 0.0
	var a2 := a.duplicate()
	a2[key] = _f(a, key) - 0.08
	return _f(body(a2, gk), "pitch") - _f(body(a, gk), "pitch")


# ------------------------------------------------------------------ shared parts
## Hydraulic cylinder from anchor a0 to rod eye a1: barrel, chrome rod, eye.
static func _act(pt: Dictionary, T: Dictionary, a0: Vector3, a1: Vector3, r: float, body_c: Color) -> void:
	var m := a0.lerp(a1, 0.56)
	L.rod(pt, T, a0, m, r, L.rp(body_c), 6)
	L.rod(pt, T, a0.lerp(a1, 0.5), a1, r * 0.5, L.rp(CHROME), 5)
	L.rod(pt, T, a1 - (a1 - a0).normalized() * r, a1 + (a1 - a0).normalized() * r * 0.6, r * 0.8, L.rp(DARK), 5)
	M.dline(pt, T, a0.lerp(a1, 0.08) + Vector3(0, 0, r * 1.02), a0.lerp(a1, 0.5) + Vector3(0, 0, r * 1.02), CHROME.darkened(0.3))   # hose


## Joint drum at p with axis ax (radius r, half width hw).
static func _pin(pt: Dictionary, T: Dictionary, p: Vector3, ax: Vector3, r: float, hw: float, col: Color) -> void:
	if ax.length() < 0.001:
		ax = Vector3(0, 1, 0)
	M.cyl(pt, T, p, ax.normalized(), r, hw, 8, L.rp(col))


## One jointed leg: hip (on the moving body), femur, knee, tibia with a sprung lower strut, ankle, flat foot pad.
## d: hip0 knee0 ank0 (rest, ground frame; ank0.z = ankle height above the pad), c (body centre), gk, l, sizes
## fw tw pad act, colours hc tc, "light" (Color or null), "inboard" (+1 / -1 to place the hip ram), "knee_hint".
static func _leg(S: Array, T: Dictionary, Tb: Dictionary, a: Dictionary, d: Dictionary) -> Dictionary:
	var pt := M.part(S, 1)
	var hip0: Vector3 = d.hip0
	var knee0: Vector3 = d.knee0
	var ank0: Vector3 = d.ank0
	var ah := ank0.z
	var kk := float(d.get("k", 1.0))   # model drawn kk times up: the gait is in world metres
	var f := foot(a, String(d.gk), int(d.l), Vector3(ank0.x, ank0.y, 0.0) * kk) / kk
	var hip := _toG(T, Tb, hip0)
	var ank := f + Vector3(0, 0, ah)
	var hint: Vector3 = d.get("knee_hint", knee0 - (hip0 + ank0) * 0.5)
	var knee := RV._ik(hip, ank, hip0.distance_to(knee0), knee0.distance_to(ank0), hint)
	var fw: float = d.fw
	var tw: float = d.tw
	var pr: float = d.pad
	var hc: Color = d.hc
	var tc: Color = d.tc
	var jax := (knee - hip).cross(ank - knee)
	if jax.length() < 0.001:
		jax = Vector3(-(ank0.y), ank0.x, 0.0)
	jax = jax.normalized()
	# femur, knee drum, tibia, sprung strut
	L.beam(pt, T, hip, knee, fw, fw * 1.2, L.rp(hc))
	M.dline(pt, T, hip.lerp(knee, 0.15) + Vector3(0, 0, fw * 0.61), hip.lerp(knee, 0.85) + Vector3(0, 0, fw * 0.61), hc.lightened(0.25))
	_pin(pt, T, hip, Vector3(ank0.x, 0, 0).normalized() if absf(ank0.x) > 0.01 else Vector3(1, 0, 0), fw * 0.8, fw * 0.55, DARK)
	_pin(pt, T, knee, jax, fw * 0.72, fw * 0.62, tc.darkened(0.2))
	var sp := knee.lerp(ank, 0.7)
	L.beam(pt, T, knee, sp, tw, tw, L.rp(tc))
	L.rod(pt, T, sp, ank, tw * 0.28, L.rp(CHROME), 6)                                       # sprung lower strut
	L.rod(pt, T, sp - (sp - knee).normalized() * 0.05, sp + (sp - knee).normalized() * 0.08, tw * 0.62, L.rp(DARK), 6)   # gland
	if d.get("light") != null:
		M.dpx(pt, T, knee.lerp(ank, 0.28) + (ank - knee).cross(jax).normalized() * tw * 0.52, d.light)
		M.dpx(pt, T, knee.lerp(ank, 0.36) + (ank - knee).cross(jax).normalized() * tw * 0.52, d.light)
	# hydraulic rams: hip ram (body to femur) and knee ram (femur to tibia)
	var ar: float = d.act
	var hra := _toG(T, Tb, hip0 + Vector3(0, 0, fw * 1.6) - Vector3(hip0.x, hip0.y, 0).normalized() * fw * 1.2)
	_act(pt, T, hra, hip.lerp(knee, 0.55) + Vector3(0, 0, fw * 0.6), ar, STEEL)
	var up := (knee - hip).cross(jax).normalized()
	if up.z < 0.0:
		up = -up
	_act(pt, T, hip.lerp(knee, 0.3) + up * fw * 0.7, knee.lerp(ank, 0.22) - up * tw * 0.4, ar * 0.85, STEEL)
	# ankle and foot pad: the pad stays level (planted flat; in the swing the toe hangs a little)
	_pin(pt, T, ank, jax, tw * 0.45, tw * 0.5, DARK)
	var tl := minf(1.0, f.z / maxf(0.01, ah)) * 0.25
	var Tf := RV._piv(T, ank, 0.0, -tl) if tl > 0.0 else T
	var ph := pr * 0.42
	L.cylz(pt, Tf, f.x, f.y, f.z, f.z + ph, pr, L.rp(DARK), 8, {}, pr * 0.78)
	L.cylz(pt, Tf, f.x, f.y, f.z + ph, f.z + ph * 1.5, pr * 0.55, L.rp(tc), 6)
	for s: float in [-1.0, 1.0]:                                                               # ankle links to the pad
		var e := Vector3(f.x + s * pr * 0.6, f.y, f.z + ph)
		L.rod(pt, Tf, ank, e, tw * 0.12, L.rp(STEEL), 4)
	return {"hip": hip, "knee": knee, "ank": ank, "foot": f}


## Energy weapon discharge: crossed cyan diamonds with a white core along d.
static func _eflash(pt: Dictionary, T: Dictionary, m: Vector3, d: Vector3, sz: float) -> void:
	if sz <= 0.0:
		return
	d = d.normalized()
	var sd := d.cross(Vector3(0, 0, 1)).normalized()
	var up := sd.cross(d).normalized()
	var ln := 1.1 * sz
	for e: Array in [[1.0, Color(0.3, 0.9, 1.0, 0.8)], [0.62, Color(0.7, 0.98, 1.0, 0.95)], [0.3, Color(1, 1, 1)]]:
		var k: float = e[0]
		for w: Vector3 in [up, sd]:
			M.dpoly(pt, T, [m, m + d * ln * 0.4 * k + w * ln * 0.3 * k, m + d * ln * k, m + d * ln * 0.4 * k - w * ln * 0.3 * k], e[1])


## A flat plate hinged on h0-h1, closed along d (length ln), opened by ang (rad) about the hinge.
static func _flap(pt: Dictionary, T: Dictionary, h0: Vector3, h1: Vector3, d: Vector3, ln: float, ang: float, col: Color, th := 0.05) -> void:
	var ax := (h1 - h0).normalized()
	var v := d.normalized().rotated(ax, ang) * ln
	var n := ax.cross(v).normalized() * th
	M.prism(pt, T, [h0, h1, h1 + v, h0 + v], -n, L.rp(col))


static func _scorch(pt: Dictionary, T: Dictionary, c: Vector3, r: float, nrm: Vector3, seed_: int) -> void:
	var u := nrm.cross(Vector3(0, 0, 1) if absf(nrm.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	var v := nrm.cross(u).normalized()
	var pts: Array = []
	for i in 7:
		var t := TAU * i / 7.0
		var rr := r * (0.65 + 0.35 * sin(float(seed_) * 1.7 + i * 2.3))
		pts.append(c + nrm * 0.015 + (u * cos(t) + v * sin(t)) * rr)
	M.dpoly(pt, T, pts, Color(0.12, 0.1, 0.09, 0.85), nrm)
	M.dpx(pt, T, c + nrm * 0.03, EMBER, nrm)
	M.dpx(pt, T, c + nrm * 0.03 + u * r * 0.3, DARK, nrm)


## Smoke and exhaust as flat decals in their own part: a puff casts no ground shadow (as faces it threw a shadow
## a metre or two away from itself, out of the cell). Same placement as RV._smoke / RV._puff.
static func _disc(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color) -> void:
	var lo: Array = []
	var hi: Array = []
	for i in 8:
		var u := TAU * i / 8.0
		lo.append(c + Vector3(cos(u) * r, sin(u) * r, 0.0))
		hi.append(c + Vector3(cos(u) * r * 0.66 - r * 0.1, sin(u) * r * 0.66 - r * 0.08, r * 0.3))
	M.dpoly(pt, T, lo, col)
	M.dpoly(pt, T, hi, col.lightened(0.14))


static func _smoke(S: Array, T: Dictionary, m: Vector3, k: float, sc := 1.0) -> void:
	if k <= 0.0:
		return
	var pt := M.part(S, 4)
	var g := Color8(150, 148, 140).lerp(Color8(112, 112, 106), k)
	for j in 2:
		var c := m + Vector3(-0.25 * k - 0.2 * j, 0.1 * j, 0.15 + 0.35 * k + 0.12 * j) * sc
		_disc(pt, T, c, (0.1 + 0.16 * k) * sc * (1.0 - 0.3 * j), g)


static func _puff(S: Array, T: Dictionary, c: Vector3, k: float, sc := 1.0) -> void:
	var g := Color8(70, 70, 66).lerp(Color8(116, 114, 108), k)
	var z := c.z + (0.1 + 0.45 * k) * sc
	_disc(M.part(S, 4), T, Vector3(c.x - 0.15 * k * sc, c.y, z), (0.07 + 0.12 * k) * sc, g)


## Hi-def detail helpers (drawn only at hk 2, where a decal line is half a normal pixel wide).
static func _hd(a: Dictionary) -> bool:
	return _f(a, "hk") >= 2.0


## Outline of a hatch / panel on a horizontal deck at height z.
static func _hatch(pt: Dictionary, T: Dictionary, x0: float, x1: float, y0: float, y1: float, z: float, col: Color) -> void:
	var c := [Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z)]
	for i in 4:
		M.dline(pt, T, c[i], c[(i + 1) % 4], col, Vector3(0, 0, 1))
	M.dpx(pt, T, Vector3(x1 - (x1 - x0) * 0.15, (y0 + y1) * 0.5, z), col.lightened(0.35), Vector3(0, 0, 1))   # handle


## n bolt heads evenly from p0 to p1 on a face with normal nl.
static func _bolts(pt: Dictionary, T: Dictionary, p0: Vector3, p1: Vector3, n: int, col: Color, nl: Vector3) -> void:
	for i in n:
		M.dpx(pt, T, p0.lerp(p1, (i + 0.5) / float(n)), col, nl)


## The pose handed to RV._gun: its smoke is drawn by _smoke instead (no shadow), the flash capped at fk.
static func _na(a: Dictionary, fk := 1.2) -> Dictionary:
	if a.is_empty():
		return a
	var b := a.duplicate()
	b["smoke"] = 0.0
	b["flash"] = minf(_f(a, "flash"), fk)
	return b


static func _team(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z: float) -> void:
	M.dpoly(pt, T, [Vector3(f0, r0, z), Vector3(f1, r0, z), Vector3(f1, r1, z), Vector3(f0, r1, z)], TEAMG, Vector3(0, 0, 1), true)


## Reload, shown: the feed cover (hinge h0-h1, closed along d) swings up and an ammo can travels from p0 (body frame
## Tc) to the gun's feed p1 (gun frame Tw).
static func _reload(pt: Dictionary, Tw: Dictionary, Tc: Dictionary, a: Dictionary, p0: Vector3, p1: Vector3, h0: Vector3, h1: Vector3,
		d: Vector3, col: Color) -> void:
	var ld := _f(a, "ld")
	if ld <= 0.0:
		return
	_flap(pt, Tw, h0, h1, d, 0.32, 1.5 * sin(PI * minf(1.0, ld * 1.3)), col)
	var u := clampf(ld * 1.5, 0.0, 1.0)
	var p := p0.lerp(p1, u)
	var T := Tc if u < 0.5 else Tw
	L.bx(pt, T, p.x - 0.2, p.x + 0.2, p.y - 0.13, p.y + 0.13, p.z, p.z + 0.26, L.rp(OLIVE))
	M.dline(pt, T, Vector3(p.x - 0.2, p.y, p.z + 0.27), Vector3(p.x + 0.2, p.y, p.z + 0.27), Color8(200, 190, 120), Vector3(0, 0, 1))


# ------------------------------------------------------------------ COLOSSUS
## Colossus Walker: the Machine faction's superheavy. A slab hull carried high on four spider-set legs whose femurs
## rise from the hull corners to high knees and drop long tibias to broad pads, like the GE Walking Truck's legs on
## a heavier frame; every hip and knee is driven by a visible hydraulic ram (LS3 style: one ram per joint), the lower
## tibia is a sprung strut. A dorsal spine of six emitter spikes, four shoulder pylons with red lamps, cyan light
## bands round the hull, and the banded core cannon slung under the nose, recoiling in its cradle.
const COL_K := 0.9   # the Colossus model is drawn 0.9 times (spikes and gun inside the 108x92 cell)


static func colossus(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(func(S2: Array, T2: Dictionary) -> void: _colossus_m(S2, T2, a), S, T, COL_K)


static func _colossus_m(S: Array, T: Dictionary, a := {}) -> void:
	var fr := _frames(T, a, "colossus")
	var Tg: Dictionary = fr[0]
	var Th: Dictionary = fr[1]
	var dmg := _f(a, "damaged")
	for sf: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var l := (0 if sy > 0.0 else 2) + (1 if sf > 0.0 else 0)
			_leg(S, Tg, Th, a, {"gk": "colossus", "l": l, "k": COL_K,
				"hip0": Vector3(sf * 1.5, sy * 1.22, 3.15), "knee0": Vector3(sf * 2.05, sy * 1.85, 4.0),
				"ank0": Vector3(sf * 2.3, sy * 2.15, 0.5), "fw": 0.4, "tw": 0.32, "pad": 0.5, "act": 0.11,
				"hc": C_HULL, "tc": C_HULL_D, "light": (CYAN if not (dmg > 0.0 and l == 3) else CYAN_D)})
	var pt := M.part(S, 2)
	L.bx(pt, Th, -1.55, 1.55, -1.2, 1.2, 2.65, 2.95, L.rp(C_HULL_D))                             # belly
	L.bx(pt, Th, -2.0, 2.0, -1.65, 1.65, 2.95, 3.65, L.rp(C_HULL))                               # hull
	L.bx(pt, Th, -1.85, 1.75, -1.5, 1.5, 3.65, 4.15, L.rp(C_HULL), Vector3(0.35, 0.25, 0.25))    # upper deck, sloped
	var lc := CYAN
	for s: float in [-1.0, 1.0]:                                                                # cyan light bands
		var lcs: Color = lc if not (dmg > 0.0 and s < 0.0) else CYAN_D
		M.dpoly(pt, Th, [Vector3(-1.9, s * 1.66, 3.05), Vector3(1.9, s * 1.66, 3.05), Vector3(1.9, s * 1.66, 3.14), Vector3(-1.9, s * 1.66, 3.14)], lcs, Vector3(0, s, 0))
		M.dpoly(pt, Th, [Vector3(s * 2.01, -1.55, 3.05), Vector3(s * 2.01, 1.55, 3.05), Vector3(s * 2.01, 1.55, 3.14), Vector3(s * 2.01, -1.55, 3.14)], lcs, Vector3(s, 0, 0))
		for i in 5:                                                                             # hull side plates and bolts
			var x := -1.6 + i * 0.8
			M.dline(pt, Th, Vector3(x, s * 1.66, 3.2), Vector3(x, s * 1.66, 3.6), C_HULL_D, Vector3(0, s, 0))
			M.dpx(pt, Th, Vector3(x + 0.4, s * 1.66, 3.55), C_PLATE, Vector3(0, s, 0))
		M.dline(pt, Th, Vector3(-1.95, s * 1.66, 3.5), Vector3(1.95, s * 1.66, 3.5), C_HULL.lightened(0.18), Vector3(0, s, 0))
	for e: Array in [[-1.3, -0.95, -1.05, -0.2], [-1.3, -0.95, 0.2, 1.05], [0.1, 1.15, -1.05, -0.45], [0.1, 1.15, 0.45, 1.05]]:   # light deck plates
		M.dpoly(pt, Th, [Vector3(e[0], e[2], 4.16), Vector3(e[1], e[2], 4.16), Vector3(e[1], e[3], 4.16), Vector3(e[0], e[3], 4.16)], C_PLATE, Vector3(0, 0, 1))
		M.dline(pt, Th, Vector3(e[0], e[2], 4.17), Vector3(e[1], e[2], 4.17), C_HULL_D, Vector3(0, 0, 1))
	_team(pt, Th, -0.75, -0.2, -1.05, -0.45, 4.16)
	_team(pt, Th, -0.75, -0.2, 0.45, 1.05, 4.16)
	for i in 8:                                                                                 # cyan deck edge lamps
		M.dpx(pt, Th, Vector3(-1.4 + i * 0.4, 1.28, 4.16), CYAN if (i % 2 == 0) else CYAN_D, Vector3(0, 0, 1))
		M.dpx(pt, Th, Vector3(-1.4 + i * 0.4, -1.28, 4.16), CYAN if (i % 2 == 1) else CYAN_D, Vector3(0, 0, 1))
	for i in 4:                                                                                 # rear heat vents
		M.dline(pt, Th, Vector3(-2.01, -0.9 + i * 0.6, 3.25), Vector3(-2.01, -0.6 + i * 0.6, 3.25), CYAN_D, Vector3(-1, 0, 0))
	for sf: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			L.bx(pt, Th, sf * 1.5 - 0.42, sf * 1.5 + 0.42, sy * 1.22 - 0.42, sy * 1.22 + 0.42, 2.75, 3.4, L.rp(C_HULL_D), Vector3(0.1, 0.1, 0.1))   # hip housing
			var bent := dmg > 0.0 and sf > 0.0 and sy < 0.0
			var top := Vector3(sf * 1.45, sy * 1.18, 5.05)
			if bent:
				top = Vector3(sf * 1.45 + 0.45, sy * 1.18 - 0.3, 4.6)
			L.rod(pt, Th, Vector3(sf * 1.45, sy * 1.18, 3.9), top, 0.13, L.rp(C_SPIKE), 6)       # shoulder pylon
			L.cylz(pt, Th, sf * 1.45, sy * 1.18, 3.85, 4.15, 0.22, L.rp(C_HULL_D), 6)
			if not bent:
				M.dpx(pt, Th, top + Vector3(0, 0, 0.06), RED)
				M.dpx(pt, Th, top + Vector3(0, 0, -0.08), RED.darkened(0.3))
	# dorsal spine array
	L.bx(pt, Th, -1.6, 1.2, -0.42, 0.42, 4.15, 4.42, L.rp(C_HULL_D), Vector3(0.12, 0.12, 0.1))
	var hs := [1.2, 1.5, 1.7, 1.62, 1.4, 1.1]
	for i in 6:
		var x := -1.35 + i * 0.5
		var h: float = hs[i]
		if dmg > 0.0 and i == 2:
			L.cylz(pt, Th, x, 0.0, 4.4, 5.3, 0.24, L.rp(C_SPIKE), 6, {}, 0.12)                 # snapped spike
			M.dpx(pt, Th, Vector3(x, 0.0, 5.32), EMBER)
			continue
		L.cylz(pt, Th, x, 0.0, 4.4, 4.4 + h, 0.24, L.rp(C_SPIKE), 6, {}, 0.025)
		L.cylz(pt, Th, x, 0.0, 4.38, 4.55, 0.3, L.rp(C_HULL), 6)                                 # collar
		M.dpx(pt, Th, Vector3(x + 0.13, 0.0, 4.6), CYAN, Vector3(1, 0, 0))
	# sensor head
	L.bx(pt, Th, 1.75, 2.15, -0.55, 0.55, 3.7, 4.05, L.rp(C_HULL_D), Vector3(0.12, 0.0, 0.05))
	for s: float in [-0.3, 0.0, 0.3]:
		M.dpx(pt, Th, Vector3(2.16, s, 3.88), CYAN, Vector3(1, 0, 0))
	# core cannon under the nose
	var tu := M.part(S, 3)
	var Tt := RV._piv(Th, Vector3(1.5, 0.0, 3.3), _f(a, "scan"))
	L.bx(tu, Tt, 1.25, 2.25, -0.6, 0.6, 3.05, 3.6, L.rp(C_HULL_D), Vector3(0.15, 0.1, 0.1))     # cradle
	var Tc := RV._piv(Tt, Vector3(2.0, 0.0, 3.35), 0.0, -_f(a, "elev") * 0.2 + lag(a, "colossus"))
	var k := _f(a, "rec") * 0.4                                                                 # the barrel runs back in its cradle
	var glow := maxf(maxf(_f(a, "pulse"), minf(1.0, _f(a, "flash"))), 0.8 * sin(PI * _f(a, "ld")))   # the core charges on reload
	var bc: Color = C_PLATE.lerp(CYAN, glow)
	L.cylf(tu, Tc, 1.9 - k, 3.35 - k, 0.3, 3.35, L.rp(C_HULL), 10)                               # jacket
	for j in 4:
		L.cylf(tu, Tc, 2.1 + j * 0.3 - k, 2.24 + j * 0.3 - k, 0.34, 3.35, L.rp(bc), 10)          # cooling bands
	L.cylf(tu, Tc, 3.35 - k, 4.0 - k, 0.19, 3.35, L.rp(DARK), 8)                                 # inner barrel
	L.cylf(tu, Tc, 3.95 - k, 4.2 - k, 0.28, 3.35, L.rp(C_HULL_D), 8)                            # emitter shroud
	M.dpx(tu, Tc, Vector3(4.21 - k, 0.0, 3.35), CYAN.lerp(Color(1, 1, 1), glow), Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:                                                                # recoil buffers
		L.rod(tu, Tc, Vector3(1.85, s * 0.34, 3.55), Vector3(2.6 - k, s * 0.34, 3.55), 0.06, L.rp(CHROME), 5)
		L.rod(tu, Tc, Vector3(1.85, s * 0.34, 3.55), Vector3(2.25, s * 0.34, 3.55), 0.1, L.rp(STEEL), 5)
	if not a.is_empty():
		_eflash(M.part(S, 3), Tc, Vector3(4.22 - k, 0.0, 3.35), Vector3(1, 0, 0), minf(_f(a, "flash"), 2.0) * 0.95)
		_smoke(S, Tc, Vector3(4.0, 0.0, 3.35), _f(a, "smoke"), 1.0)
		var ld := _f(a, "ld")
		if ld > 0.0:                                                                            # cell hatch up, the core vents
			_flap(tu, Th, Vector3(-1.9, -0.5, 4.16), Vector3(-1.9, 0.5, 4.16), Vector3(1, 0, 0), 0.55, -1.2 * sin(PI * minf(1.0, ld * 1.4)), C_HULL)
			_puff(S, Th, Vector3(-1.7, 0.0, 4.3), ld, 1.4)
	if _hd(a):                                                                                  # hi-def: seams, bolt rows, hatches, gun detail
		for s: float in [-1.0, 1.0]:
			var nl := Vector3(0, s, 0)
			_bolts(pt, Th, Vector3(-1.95, s * 1.66, 2.99), Vector3(1.95, s * 1.66, 2.99), 12, C_PLATE.darkened(0.25), nl)
			_bolts(pt, Th, Vector3(-1.95, s * 1.66, 3.62), Vector3(1.95, s * 1.66, 3.62), 12, C_PLATE.darkened(0.25), nl)
			M.dline(pt, Th, Vector3(-1.95, s * 1.66, 3.36), Vector3(1.95, s * 1.66, 3.36), C_HULL_D, nl)
			M.dline(pt, Th, Vector3(-1.5, s * 1.21, 2.7), Vector3(1.5, s * 1.21, 2.7), C_HULL.lightened(0.12), nl)
			for x: float in [-1.2, 0.0, 1.2]:                                                      # access panels on the flank
				M.dline(pt, Th, Vector3(x - 0.3, s * 1.66, 3.2), Vector3(x + 0.3, s * 1.66, 3.2), C_HULL.lightened(0.25), nl)
				M.dline(pt, Th, Vector3(x - 0.3, s * 1.66, 3.2), Vector3(x - 0.3, s * 1.66, 3.48), C_HULL_D, nl)
			_bolts(pt, Th, Vector3(2.01, -1.5, s * 0.2 + 3.4), Vector3(2.01, 1.5, s * 0.2 + 3.4), 8, C_PLATE.darkened(0.3), Vector3(1, 0, 0))
		_hatch(pt, Th, -1.8, -1.35, -0.32, 0.32, 4.165, C_HULL_D)
		_hatch(pt, Th, 1.2, 1.6, -0.95, -0.35, 4.165, C_HULL_D)
		_hatch(pt, Th, 1.2, 1.6, 0.35, 0.95, 4.165, C_HULL_D)
		for s: float in [-1.0, 1.0]:                                                                # grab rails along the deck edge
			L.rod(pt, Th, Vector3(-1.6, s * 1.42, 4.2), Vector3(1.0, s * 1.42, 4.2), 0.025, L.rp(STEEL), 4)
		for i in 5:                                                                                 # sensor head grille
			M.dline(pt, Th, Vector3(2.16, -0.5, 3.74 + i * 0.06), Vector3(2.16, 0.5, 3.74 + i * 0.06), DARK, Vector3(1, 0, 0))
		M.dline(tu, Tc, Vector3(1.95 - k, 0.0, 3.66), Vector3(3.3 - k, 0.0, 3.66), C_HULL.lightened(0.3), Vector3(0, 0, 1))   # jacket highlight
		_bolts(tu, Tc, Vector3(1.95 - k, 0.31, 3.35), Vector3(3.3 - k, 0.31, 3.35), 6, C_PLATE, Vector3(0, 1, 0))
		_bolts(tu, Tc, Vector3(1.95 - k, -0.31, 3.35), Vector3(3.3 - k, -0.31, 3.35), 6, C_PLATE, Vector3(0, -1, 0))
	if dmg > 0.0:
		_scorch(pt, Th, Vector3(0.6, -1.66, 3.35), 0.45, Vector3(0, -1, 0), 1)
		_scorch(pt, Th, Vector3(-0.9, 0.7, 4.16), 0.4, Vector3(0, 0, 1), 2)
		_scorch(pt, Th, Vector3(2.01, 0.8, 3.35), 0.3, Vector3(1, 0, 0), 3)
		_puff(S, Th, Vector3(-1.0, -0.6, 4.3), 0.4 + 0.5 * fposmod(_f(a, "t"), 1.0), 1.6)
		_puff(S, Th, Vector3(-1.2, -0.4, 4.6), 0.8, 2.0)


# ------------------------------------------------------------------ EXO MULE
## Exo Mule: a load-carrying walker after the LS3 (a hydraulic quadruped with a long cargo body, front knees bent
## forward and hind knees bent back as the 2012 LS3 photo shows (rbfix12; drawn the other way round before), rubber feet, a stereo sensor head) grown to carry a squad's kit: cargo pods
## slung on both flanks, a load rack, the engine and hydraulic pump under a finned cover at the rear and a light
## remote heavy machine gun on top.
const MULE_K := 1.12   # the LS3-type layout below is drawn 1.12 times up to the unit size


static func exo_mule(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(func(S2: Array, T2: Dictionary) -> void: _exo_mule_m(S2, T2, a), S, T, MULE_K)


## Builds fn and scales it about the ground point (world 0, as the pipeline's own scale): k a float (all axes) or
## a Vector3 of factors along the model's x (length), y (beam) and z (height).
static func _scaled(fn: Callable, S: Array, T: Dictionary, k) -> void:
	var kv: Vector3 = k if k is Vector3 else Vector3(float(k), float(k), float(k))
	var S2: Array = []
	fn.call(S2, T)
	var o: Vector3 = M.wm(T, Vector3.ZERO)
	var ax: Vector3 = (M.wm(T, Vector3(1, 0, 0)) - o).normalized()
	var ay: Vector3 = (M.wm(T, Vector3(0, 1, 0)) - o).normalized()
	var az: Vector3 = (M.wm(T, Vector3(0, 0, 1)) - o).normalized()
	var f := func(v: Vector3) -> Vector3:
		return ax * (v.dot(ax) * kv.x) + ay * (v.dot(ay) * kv.y) + az * (v.dot(az) * kv.z)
	for p in S2:
		p.sum = f.call(p.sum)
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = f.call(w[i])
			fc.w = w
			fc.c = f.call(fc.c)
		for d in p.dec:
			if d.has("a"):
				d.a = f.call(d.a)
			if d.has("b"):
				d.b = f.call(d.b)
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = f.call(dw[i])
				d.w = dw
		S.append(p)


static func _exo_mule_m(S: Array, T: Dictionary, a := {}) -> void:
	var fr := _frames(T, a, "mule")
	var Tg: Dictionary = fr[0]
	var Th: Dictionary = fr[1]
	var dmg := _f(a, "damaged")
	for sf: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var l := (0 if sy > 0.0 else 2) + (1 if sf > 0.0 else 0)
			_leg(S, Tg, Th, a, {"gk": "mule", "l": l, "k": MULE_K,
				"hip0": Vector3(sf * 1.25, sy * 0.66, 1.32), "knee0": Vector3(sf * 1.25 + sf * 0.34, sy * 0.74, 0.74),
				"ank0": Vector3(sf * 1.3, sy * 0.74, 0.15), "fw": 0.2, "tw": 0.13, "pad": 0.15, "act": 0.055,
				"hc": TAN_D, "tc": DARK.lightened(0.15), "light": null, "knee_hint": Vector3(sf, 0, 0)})
	var pt := M.part(S, 2)
	L.bx(pt, Th, -1.2, 1.25, -0.44, 0.44, 1.05, 1.18, L.rp(DARK))                               # skid plate
	L.bx(pt, Th, -1.6, 1.6, -0.56, 0.56, 1.18, 1.72, L.rp(TAN), Vector3(0.22, 0.18, 0.08))       # body
	for s: float in [-1.0, 1.0]:
		M.dline(pt, Th, Vector3(-1.5, s * 0.57, 1.62), Vector3(1.5, s * 0.57, 1.62), TAN.lightened(0.15), Vector3(0, s, 0))
		for x: float in [-0.9, 0.0, 0.9]:
			M.dpx(pt, Th, Vector3(x, s * 0.57, 1.3), TAN_D.darkened(0.3), Vector3(0, s, 0))
	# sensor head: stereo cameras and a lidar puck
	var Ts := RV._piv(Th, Vector3(1.6, 0.0, 1.45), _f(a, "scan") * 1.2)
	L.bx(pt, Ts, 1.55, 1.92, -0.32, 0.32, 1.24, 1.6, L.rp(DARK.lightened(0.1)), Vector3(0.1, 0.0, 0.04))
	for s: float in [-0.16, 0.16]:
		M.dpx(pt, Ts, Vector3(1.93, s, 1.45), CYAN, Vector3(1, 0, 0))
	L.cylz(pt, Th, 1.3, 0.0, 1.72, 1.86, 0.15, L.rp(DARK), 8)
	M.dpx(pt, Th, Vector3(1.45, 0.0, 1.8), CYAN, Vector3(1, 0, 0))
	# engine and pump cover with cooling fins, exhaust
	L.bx(pt, Th, -1.5, -0.45, -0.42, 0.42, 1.72, 1.94, L.rp(TAN_D), Vector3(0.08, 0.08, 0.06))
	for i in 6:
		M.dline(pt, Th, Vector3(-1.4 + i * 0.17, -0.34, 1.95), Vector3(-1.4 + i * 0.17, 0.34, 1.95), DARK, Vector3(0, 0, 1))
	_team(pt, Th, -0.35, 0.35, -0.3, 0.3, 1.73)
	L.rod(pt, Th, Vector3(-1.55, 0.3, 1.6), Vector3(-1.75, 0.3, 1.78), 0.05, L.rp(DARK), 5)
	if a.has("exh"):
		_puff(S, Th, Vector3(-1.8, 0.3, 1.8), _f(a, "exh"), 0.8)
	# cargo pods on both flanks; they open to unload
	var bay := _f(a, "bay")
	if bay == 0.0 and a.has("unload"):
		bay = 1.0
	for s: float in [-1.0, 1.0]:
		var y0 := s * 0.57
		var y1 := s * 0.9
		L.bx(pt, Th, -1.15, 0.85, minf(y0, y1), maxf(y0, y1), 1.18, 1.68 if bay == 0.0 else 1.6, L.rp(OLIVE), Vector3(0.04, 0.04, 0.0))
		for x: float in [-0.7, 0.4]:                                                            # straps
			M.dline(pt, Th, Vector3(x, y1 + s * 0.01, 1.2), Vector3(x, y1 + s * 0.01, 1.66), DARK, Vector3(0, s, 0))
		if bay > 0.0:                                                                           # lid up, a crate lifted out
			_flap(pt, Th, Vector3(-1.15, y0, 1.6), Vector3(0.85, y0, 1.6), Vector3(0, s, 0), 0.33, -s * 1.9 * bay, OLIVE)
			L.bx(pt, Th, -0.6, 0.1, minf(y0, y1) + 0.05, maxf(y0, y1) - 0.05, 1.5 + 0.35 * bay, 1.82 + 0.35 * bay, L.rp(Color8(132, 108, 72)))
		elif dmg > 0.0 and s < 0.0:
			_scorch(pt, Th, Vector3(0.0, y1 - 0.01, 1.42), 0.22, Vector3(0, -1, 0), 4)
	for s: float in [-1.0, 1.0]:                                                                # load rack
		L.rod(pt, Th, Vector3(-0.35, s * 0.45, 1.72), Vector3(0.95, s * 0.45, 1.72), 0.025, L.rp(STEEL), 4)
	L.bx(pt, Th, 0.45, 1.0, -0.38, 0.38, 1.72, 1.95, L.rp(Color8(70, 74, 60)))                  # bedroll / tarp bundle
	# remote heavy machine gun on top
	var rf := M.part(S, 3)
	var Tr := RV._piv(Th, Vector3(0.05, 0.0, 1.95), _f(a, "scan"))
	L.cylz(rf, Tr, 0.05, 0.0, 1.72, 1.98, 0.2, L.rp(DARK), 8)
	L.bx(rf, Tr, -0.2, 0.35, -0.16, 0.16, 1.98, 2.36, L.rp(TAN_D))
	L.bx(rf, Tr, -0.15, 0.2, 0.16, 0.36, 2.0, 2.24, L.rp(OLIVE))                                 # ammo can
	M.dpx(rf, Tr, Vector3(0.36, -0.12, 2.3), CYAN, Vector3(1, 0, 0))
	var Tw := RV._piv(Tr, Vector3(0.2, 0.0, 2.3), 0.0, -_f(a, "elev") * 0.3 + lag(a, "mule"))
	L.bx(rf, Tw, 0.1, 0.55, -0.07, 0.07, 2.22, 2.36, L.rp(DARK))
	RV._gun(rf, Tw, Vector3(0.5, 0.0, 2.3), Vector3(1.38, 0.0, 2.3), 0.04, L.rp(DARK), 5, _na(a), 0.09)
	_smoke(S, Tw, Vector3(1.6, 0.0, 2.3), _f(a, "smoke"), 0.6)
	_reload(rf, Tw, Th, a, Vector3(-0.3, 0.5, 1.75), Vector3(0.0, 0.3, 2.3), Vector3(0.1, 0.07, 2.36), Vector3(0.55, 0.07, 2.36), Vector3(0, 1, 0), TAN_D)
	if _hd(a):                                                                                  # hi-def: panel seams, bolts, hatches, rack ties
		for s: float in [-1.0, 1.0]:
			var nl := Vector3(0, s, 0)
			for x: float in [-1.25, 0.9, 1.35]:
				M.dline(pt, Th, Vector3(x, s * 0.57, 1.2), Vector3(x, s * 0.57, 1.7), TAN_D, nl)
			_bolts(pt, Th, Vector3(-1.55, s * 0.57, 1.66), Vector3(1.55, s * 0.57, 1.66), 10, TAN_D.darkened(0.3), nl)
			_bolts(pt, Th, Vector3(-1.1, s * 0.91, 1.62), Vector3(0.8, s * 0.91, 1.62), 6, DARK, nl)
			M.dline(pt, Th, Vector3(-1.1, s * 0.91, 1.42), Vector3(0.8, s * 0.91, 1.42), OLIVE.lightened(0.2), nl)   # pod lid seam
		_hatch(pt, Th, 1.0, 1.5, -0.4, 0.4, 1.73, TAN_D.darkened(0.2))
		for x: float in [-0.25, 0.35, 0.85]:                                                        # rack cross ties
			L.rod(pt, Th, Vector3(x, -0.45, 1.72), Vector3(x, 0.45, 1.72), 0.018, L.rp(STEEL), 4)
		_bolts(pt, Th, Vector3(1.61, -0.45, 1.3), Vector3(1.61, 0.45, 1.3), 5, DARK, Vector3(1, 0, 0))
	if dmg > 0.0:
		_scorch(pt, Th, Vector3(-0.9, 0.0, 1.95), 0.28, Vector3(0, 0, 1), 5)
		_puff(S, Th, Vector3(-1.0, 0.0, 2.05), 0.4 + 0.5 * fposmod(_f(a, "t"), 1.0), 1.0)


# ------------------------------------------------------------------ BOATS
## Sea state for a boat pose: under way (move / wake) the bow rises onto the plane and the hull rides a little
## higher; the roll and pitch on the swell, in turns and on a shot come from the pipeline (lift / pitch / roll).
static func _sea(a: Dictionary, plane := 0.05) -> Dictionary:
	var mv := 1.0 if (_f(a, "move") > 0.0 or a.has("wake")) else 0.0
	if mv > 0.0:
		return {"mv": 1.0, "pitch": plane + 0.01 * sin(TAU * _f(a, "t") * 2.0), "roll": 0.0, "lift": 0.04}
	return {"mv": 0.0, "pitch": 0.0, "roll": 0.0, "lift": 0.0}


## Water round a hull of length ln and beam bm (centre at x = 0): a foam line at the waterline, swell rings at
## idle, a bow wave and a V wake with prop wash that run back with the distance travelled when moving.
static func _water(S: Array, T: Dictionary, a: Dictionary, ln: float, bm: float, sea: Dictionary, wk := 1.0) -> void:
	var pt := M.part(S, 0, -2.0)
	var mv: float = sea.mv
	var xb := ln * 0.5
	var xs := -ln * 0.5
	var hw := bm * 0.5
	var t := fposmod(_f(a, "t"), 1.0)
	var n := 14
	for i in n:                                                                                 # waterline foam
		var u0 := TAU * i / n
		var u1 := TAU * (i + 1) / n
		var p0 := Vector3(cos(u0) * xb * 1.02, sin(u0) * hw * 1.1, 0.02)
		var p1 := Vector3(cos(u1) * xb * 1.02, sin(u1) * hw * 1.1, 0.02)
		M.dline(pt, T, p0, p1, FOAM if (i % 3 != 0) else WAKE)
	for s: float in [-1.0, 1.0]:                                                                # wash lapping along both sides
		var yy := s * (hw * 1.1 + 0.95)
		M.dline(pt, T, Vector3(-xb * 0.55, yy, 0.01), Vector3(-xb * 0.1, yy * 0.97, 0.01), WAKE)
		M.dline(pt, T, Vector3(xb * 0.05, yy * 0.97, 0.01), Vector3(xb * 0.45, yy * 0.9, 0.01), WAKE)
	if mv == 0.0:
		var r := 1.0 + 0.12 * t                                                                  # swell ring spreading out
		for i in n:
			if i % 2 == 1:
				continue
			var u0 := TAU * i / n
			var u1 := TAU * (i + 1) / n
			M.dline(pt, T, Vector3(cos(u0) * xb * r, sin(u0) * hw * (r + 0.12), 0.01), Vector3(cos(u1) * xb * r, sin(u1) * hw * (r + 0.12), 0.01),
				Color(0.82, 0.9, 0.95, 0.4 * (1.0 - t)))
		return
	var D := float(a.get("cyc", 2.5))
	var ph := _f(a, "t") * D
	var wl := clampf(0.3 + 0.1 * D, 0.35, 0.6) * wk * clampf(_f(a, "move"), 0.6, 1.0)
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(xb - 0.05, 0.0, 0.03), Vector3(xb - 0.9, s * (hw + 0.32 * wk), 0.03), Vector3(xb - 1.3, s * (hw + 0.12), 0.03),
			Vector3(xb - 0.5, s * hw * 0.6, 0.03)], FOAM)                                        # bow wave
		M.dpoly(pt, T, [Vector3(xs + 0.2, s * hw, 0.02), Vector3(xs - wl, s * (hw + 0.5 * wl), 0.02), Vector3(xs - wl, s * (hw + 0.5 * wl - 0.25), 0.02),
			Vector3(xs + 0.1, s * (hw - 0.15), 0.02)], WAKE)                                     # wake arms
	M.dpoly(pt, T, [Vector3(xs, -hw * 0.6, 0.025), Vector3(xs, hw * 0.6, 0.025), Vector3(xs - wl * 0.95, hw * 0.9, 0.025), Vector3(xs - wl * 0.95, -hw * 0.9, 0.025)], WAKE)
	for i in 6:                                                                                 # prop wash lumps travel aft with the distance run
		var x := xs - fposmod(ph * 0.9 + i * wl / 6.0, wl)
		var y := 0.25 * sin(i * 2.1 + ph * 3.0) * hw
		var r := 0.1 + 0.08 * ((xs - x) / wl)
		M.dpoly(pt, T, [Vector3(x + r, y, 0.03), Vector3(x, y + r, 0.03), Vector3(x - r, y, 0.03), Vector3(x, y - r, 0.03)], FOAM)


## Planing hull from stern to bow: deck half-widths w, deck heights z (sheer), chine share; keel at the waterline.
static func _hullv(pt: Dictionary, T: Dictionary, xs: Array, ws: Array, zs: Array, rp: Array, chine := 0.4, tumble := 1.0) -> void:
	var secs: Array = []
	for i in xs.size():
		var w: float = ws[i]
		var z: float = zs[i]
		secs.append([xs[i], PackedVector2Array([Vector2(w * tumble, z), Vector2(w, z * chine), Vector2(w * 0.45, z * 0.1), Vector2(0.0, 0.0),
			Vector2(-w * 0.45, z * 0.1), Vector2(-w, z * chine), Vector2(-w * tumble, z)])])
	M.loft(pt, T, secs, rp)


static func _rail(pt: Dictionary, T: Dictionary, xs: Array, ws: Array, zs: Array, col: Color, dz := 0.0) -> void:
	for i in xs.size() - 1:
		for s: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(xs[i], s * float(ws[i]) * 1.01, float(zs[i]) + dz), Vector3(xs[i + 1], s * float(ws[i + 1]) * 1.01, float(zs[i + 1]) + dz), col, Vector3(0, s, 0.3))


## Patrol Boat: a Mark VI-type riverine patrol boat at small scale. Grey planing hull with a black rub strake,
## pilothouse with raked windows, mast with a turning radar and whips, a remote 25 mm (Mk 38 type) with its FLIR
## ball on the foredeck, crew .50 mounts aft, waterjet nozzles in the transom and a stern gate.
static func patrol_boat(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(func(S2: Array, T2: Dictionary) -> void: _patrol_boat_m(S2, T2, a), S, T, K_PATROL)


static func _patrol_boat_m(S: Array, T: Dictionary, a := {}) -> void:
	var sea := _sea(a, 0.05)
	_water(S, _ground(T), a, 5.6, 1.9, sea)
	var Th := RV._piv(T, Vector3(0, 0, 0), 0.0, sea.pitch, sea.roll, sea.lift)
	var pt := M.part(S, 1)
	var xs := [-2.8, -1.0, 1.2, 2.3, 2.85]
	var ws := [0.92, 0.95, 0.85, 0.48, 0.05]
	var zs := [0.55, 0.56, 0.62, 0.72, 0.8]
	_hullv(pt, Th, xs, ws, zs, L.rp(NGREY))
	_rail(pt, Th, xs, ws, zs, DARK, -0.06)
	_rail(pt, Th, xs, ws, zs, DARK, -0.1)
	M.dpoly(pt, Th, [Vector3(-2.7, -0.8, 0.565), Vector3(1.4, -0.75, 0.625), Vector3(1.4, 0.75, 0.625), Vector3(-2.7, 0.8, 0.565)], Color8(64, 68, 74), Vector3(0, 0, 1))   # non-skid deck
	for s: float in [-1.0, 1.0]:
		L.cylf(pt, Th, -2.95, -2.75, 0.1, 0.2, L.rp(DARK), 6, {}, -1.0, s * 0.4)              # waterjet nozzles
	var dmg := _f(a, "damaged")
	# pilothouse
	L.bx(pt, Th, -1.05, 0.75, -0.72, 0.72, 0.56, 1.38, L.rp(NGREY_L), Vector3(0.38, 0.1, 0.12))
	M.dpoly(pt, Th, [Vector3(0.74, -0.6, 0.85), Vector3(0.74, 0.6, 0.85), Vector3(0.4, 0.5, 1.33), Vector3(0.4, -0.5, 1.33)], GLASS, Vector3(1, 0, 0.7))
	M.dline(pt, Th, Vector3(0.57, 0.0, 0.85), Vector3(0.4, 0.0, 1.33), DARK, Vector3(1, 0, 0.7))
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, Th, [Vector3(-0.7, s * 0.73, 1.0), Vector3(0.45, s * 0.73, 1.0), Vector3(0.3, s * 0.67, 1.3), Vector3(-0.7, s * 0.67, 1.3)], GLASS, Vector3(0, s, 0.1))
		M.dline(pt, Th, Vector3(-0.85, s * 0.73, 0.6), Vector3(-0.85, s * 0.73, 1.3), DARK, Vector3(0, s, 0))   # door seam
	_team(pt, Th, -0.95, -0.35, -0.55, 0.55, 1.39)
	# mast, turning radar, whips
	L.rod(pt, Th, Vector3(-0.5, 0.0, 1.38), Vector3(-0.5, 0.0, 1.95), 0.05, L.rp(NGREY_L), 4)
	var Tm := RV._piv(Th, Vector3(-0.5, 0.0, 1.98), TAU * fposmod(_f(a, "t") * 2.0 + _f(a, "exh") * 0.5, 1.0))
	L.bx(pt, Tm, -0.62, -0.38, -0.42, 0.42, 1.95, 2.03, L.rp(Color8(200, 204, 206)))
	for s: float in [-1.0, 1.0]:
		RV._whip(pt, Th, Vector3(-0.9, s * 0.55, 1.38), Vector3(-0.95, s * 0.55, 2.3), 0.02, L.rp(DARK), 3, a)
	# stern .50 mounts and stern gate
	for s: float in [-1.0, 1.0]:
		L.rod(pt, Th, Vector3(-2.2, s * 0.6, 0.56), Vector3(-2.2, s * 0.6, 0.95), 0.035, L.rp(STEEL), 4)
		L.rod(pt, Th, Vector3(-2.35, s * 0.6, 0.97), Vector3(-1.7, s * 0.66, 0.99), 0.03, L.rp(DARK), 4)
	var bay := _f(a, "bay")
	if bay == 0.0 and a.has("unload"):
		bay = 1.0
	_flap(pt, Th, Vector3(-2.8, -0.55, 0.55), Vector3(-2.8, 0.55, 0.55), Vector3(0, 0, 1), 0.28, -1.4 * bay, NGREY)
	# bow 25 mm remote mount with FLIR ball
	var tu := M.part(S, 2)
	var Tt := RV._piv(Th, Vector3(1.65, 0.0, 0.7), _f(a, "scan") + 0.45 * sin(PI * 0.5 * _f(a, "ld")))   # mount trains toward the ready-use locker to reload
	L.cylz(tu, Tt, 1.65, 0.0, 0.62, 0.8, 0.36, L.rp(NGREY_L), 8)
	L.bx(tu, Tt, 1.3, 1.98, -0.3, 0.3, 0.8, 1.2, L.rp(NGREY_L), Vector3(0.1, 0.06, 0.05))
	L.bx(tu, Tt, 1.35, 1.7, 0.3, 0.46, 0.86, 1.1, L.rp(DARK))                                   # ammo feed
	L.cylz(tu, Tt, 1.62, -0.36, 0.98, 1.16, 0.1, L.rp(DARK), 6)
	M.dpx(tu, Tt, Vector3(1.73, -0.36, 1.08), CYAN, Vector3(1, 0, 0))
	var Tg := RV._piv(Tt, Vector3(1.8, 0.0, 1.0), 0.0, -_f(a, "elev") * 0.3 + 0.22 * sin(PI * _f(a, "ld")))   # barrel dips to the loader on reload
	L.cylf(tu, Tg, 1.95 - 0.15 * _f(a, "rec"), 2.25 - 0.15 * _f(a, "rec"), 0.1, 1.0, L.rp(DARK), 6)   # barrel jacket
	RV._gun(tu, Tg, Vector3(1.85, 0.0, 1.0), Vector3(2.78, 0.0, 1.02), 0.065, L.rp(DARK), 6, _na(a, 1.0), 0.15)
	_smoke(S, Tg, Vector3(2.9, 0.0, 1.02), _f(a, "smoke") * 0.7, 0.6)
	_reload(tu, Tt, Th, a, Vector3(0.9, 0.5, 0.57), Vector3(1.5, 0.38, 0.95), Vector3(1.35, 0.3, 1.2), Vector3(1.9, 0.3, 1.2), Vector3(0, -1, 0), NGREY_L)
	if _hd(a):                                                                                  # hi-def: deck hatches, cleats, strake bolts, window frames
		_hatch(pt, Th, -2.5, -1.9, -0.4, 0.4, 0.57, DARK)
		_hatch(pt, Th, 1.0, 1.25, -0.3, 0.3, 0.64, DARK)
		for s: float in [-1.0, 1.0]:
			var nl := Vector3(0, s, 0.3)
			_bolts(pt, Th, Vector3(-2.7, s * 0.93, 0.47), Vector3(2.1, s * 0.62, 0.62), 10, NGREY_L, nl)
			for x: float in [-2.6, -1.2, 1.4]:                                                      # mooring cleats
				M.dpx(pt, Th, Vector3(x, s * 0.82, 0.6), CHROME, Vector3(0, 0, 1))
			M.dline(pt, Th, Vector3(-0.2, s * 0.73, 1.0), Vector3(-0.2, s * 0.73, 1.3), DARK, Vector3(0, s, 0))
			L.rod(pt, Th, Vector3(-1.0, s * 0.74, 1.4), Vector3(0.6, s * 0.74, 1.4), 0.02, L.rp(STEEL), 4)   # cabin grab rail
		_bolts(pt, Th, Vector3(0.75, -0.6, 0.8), Vector3(0.75, 0.6, 0.8), 5, DARK, Vector3(1, 0, 0.3))
	if dmg > 0.0:
		_scorch(pt, Th, Vector3(-0.2, 0.73, 0.75), 0.25, Vector3(0, 1, 0), 6)
		_scorch(pt, Th, Vector3(-1.8, -0.2, 0.57), 0.3, Vector3(0, 0, 1), 7)
		_puff(S, Th, Vector3(-1.6, -0.2, 0.7), 0.3 + 0.6 * fposmod(_f(a, "t"), 1.0), 1.0)
		M.dpoly(M.part(S, 0, -1.0), _ground(T), [Vector3(-1.9, -1.0, 0.01), Vector3(-0.9, -1.45, 0.01), Vector3(-2.3, -1.4, 0.01)], SLICK)


## River Ghost: a low-observable river craft. Flush faceted hull with a hard chine and tumblehome sides, a low
## wedge cabin with slit windows, no masts above the cabin except a short folding sensor post, and the heavy machine
## gun in a low faceted cupola on the foredeck. Wake kept small.
static func river_ghost(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(func(S2: Array, T2: Dictionary) -> void: _river_ghost_m(S2, T2, a), S, T, K_RIVER)


static func _river_ghost_m(S: Array, T: Dictionary, a := {}) -> void:
	var sea := _sea(a, 0.04)
	_water(S, _ground(T), a, 5.4, 1.8, sea, 0.75)
	var Th := RV._piv(T, Vector3(0, 0, 0), 0.0, sea.pitch, sea.roll, sea.lift)
	var pt := M.part(S, 1)
	var xs := [-2.7, -0.8, 1.2, 2.2, 2.72]
	var ws := [0.88, 0.9, 0.8, 0.42, 0.04]
	var zs := [0.42, 0.42, 0.44, 0.48, 0.5]
	_hullv(pt, Th, xs, ws, zs, L.rp(STEALTH), 0.45, 0.82)
	_rail(pt, Th, xs, ws, zs, Color8(58, 62, 70), -0.22)
	var dmg := _f(a, "damaged")
	# wedge cabin, faceted
	var cab := [[-1.3, PackedVector2Array([Vector2(0.62, 0.42), Vector2(0.42, 0.88), Vector2(-0.42, 0.88), Vector2(-0.62, 0.42)])],
		[0.2, PackedVector2Array([Vector2(0.62, 0.42), Vector2(0.42, 0.88), Vector2(-0.42, 0.88), Vector2(-0.62, 0.42)])],
		[0.95, PackedVector2Array([Vector2(0.5, 0.43), Vector2(0.2, 0.6), Vector2(-0.2, 0.6), Vector2(-0.5, 0.43)])]]
	M.loft(pt, Th, cab, L.rp(STEALTH.lightened(0.08)))
	M.dpoly(pt, Th, [Vector3(0.25, -0.4, 0.86), Vector3(0.25, 0.4, 0.86), Vector3(0.75, 0.24, 0.66), Vector3(0.75, -0.24, 0.66)], GLASS.darkened(0.25), Vector3(0.5, 0, 1))
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, Th, [Vector3(-0.9, s * 0.56, 0.68), Vector3(0.1, s * 0.56, 0.68), Vector3(0.1, s * 0.54, 0.74), Vector3(-0.9, s * 0.54, 0.74)], TEAL, Vector3(0, s, 0.4))
		M.dline(pt, Th, Vector3(-2.5, s * 0.8, 0.43), Vector3(1.6, s * 0.76, 0.45), Color8(56, 60, 66), Vector3(0, 0, 1))   # facet seams
	_team(pt, Th, -1.2, -0.6, -0.35, 0.35, 0.89)
	var post := 0.35 if sea.mv == 0.0 else 0.15                                                  # folding sensor post lies down at speed
	L.rod(pt, Th, Vector3(-0.9, 0.0, 0.88), Vector3(-0.9 - (0.35 - post), 0.0, 0.88 + post), 0.035, L.rp(DARK), 4)
	M.dpx(pt, Th, Vector3(-0.9 - (0.35 - post), 0.0, 0.92 + post), CYAN)
	L.bx(pt, Th, -2.6, -1.9, -0.5, 0.5, 0.42, 0.5, L.rp(STEALTH.lightened(0.05)))               # engine hatch (wet exhaust below)
	var bay := _f(a, "bay")
	if bay == 0.0 and a.has("unload"):
		bay = 1.0
	if bay > 0.0:
		_flap(pt, Th, Vector3(-1.85, -0.45, 0.43), Vector3(-1.85, 0.45, 0.43), Vector3(-1, 0, 0), 0.6, 1.3 * bay, STEALTH)
	# cupola gun
	var tu := M.part(S, 2)
	var Tt := RV._piv(Th, Vector3(1.6, 0.0, 0.5), _f(a, "scan"))
	var cup := [[1.35, PackedVector2Array([Vector2(0.3, 0.44), Vector2(0.2, 0.72), Vector2(-0.2, 0.72), Vector2(-0.3, 0.44)])],
		[1.85, PackedVector2Array([Vector2(0.24, 0.46), Vector2(0.14, 0.66), Vector2(-0.14, 0.66), Vector2(-0.24, 0.46)])]]
	M.loft(tu, Tt, cup, L.rp(STEALTH.lightened(0.12)))
	M.dpx(tu, Tt, Vector3(1.86, 0.12, 0.6), CYAN, Vector3(1, 0, 0))
	var Tg := RV._piv(Tt, Vector3(1.75, 0.0, 0.62), 0.0, -_f(a, "elev") * 0.3)
	RV._gun(tu, Tg, Vector3(1.75, 0.0, 0.62), Vector3(2.5, 0.0, 0.64), 0.035, L.rp(DARK), 5, _na(a, 1.0), 0.08)
	_smoke(S, Tg, Vector3(2.6, 0.0, 0.64), _f(a, "smoke") * 0.7, 0.6)
	_reload(tu, Tt, Th, a, Vector3(0.6, 0.45, 0.45), Vector3(1.55, 0.3, 0.6), Vector3(1.35, -0.2, 0.72), Vector3(1.85, -0.14, 0.66), Vector3(0, 1, 0), STEALTH.lightened(0.12))
	if _hd(a):                                                                                  # hi-def: facet seams, flush hatches, vent slots
		_hatch(pt, Th, -2.55, -1.95, -0.45, 0.45, 0.505, Color8(58, 62, 70))
		_hatch(pt, Th, 1.0, 1.3, -0.25, 0.25, 0.47, Color8(58, 62, 70))
		for s: float in [-1.0, 1.0]:
			M.dline(pt, Th, Vector3(-1.3, s * 0.52, 0.65), Vector3(0.2, s * 0.52, 0.65), Color8(64, 68, 76), Vector3(0, s, 0.4))
			for i in 4:                                                                             # engine vent slots
				M.dline(pt, Th, Vector3(-2.5 + i * 0.15, s * 0.3, 0.51), Vector3(-2.5 + i * 0.15, s * 0.1, 0.51), DARK, Vector3(0, 0, 1))
			_bolts(pt, Th, Vector3(-2.4, s * 0.86, 0.4), Vector3(1.8, s * 0.7, 0.42), 8, Color8(64, 68, 76), Vector3(0, s, 0.2))
	if dmg > 0.0:
		_scorch(pt, Th, Vector3(-0.5, 0.0, 0.89), 0.3, Vector3(0, 0, 1), 8)
		_scorch(pt, Th, Vector3(0.6, -0.86, 0.3), 0.18, Vector3(0, -1, 0), 9)
		_puff(S, Th, Vector3(-0.5, 0.0, 0.95), 0.3 + 0.6 * fposmod(_f(a, "t"), 1.0), 0.9)
		M.dpoly(M.part(S, 0, -1.0), _ground(T), [Vector3(-1.8, 0.95, 0.01), Vector3(-0.9, 1.4, 0.01), Vector3(-2.2, 1.35, 0.01)], SLICK)


## Smuggler Boat: a go-fast in the Bladerunner / narco "panga" mould. Long narrow deep-V sand hull with a stripe,
## centre console under a teal canopy, wrapped bales under a strapped tarp fore and aft, blue fuel drums, three
## outboards on the transom (they tilt down and kick up spray when running), a pintle heavy machine gun at the bow.
static func smuggler_boat(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(func(S2: Array, T2: Dictionary) -> void: _smuggler_boat_m(S2, T2, a), S, T, K_SMUGGLER)


static func _smuggler_boat_m(S: Array, T: Dictionary, a := {}) -> void:
	var sea := _sea(a, 0.07)
	_water(S, _ground(T), a, 5.8, 1.7, sea, 1.15)
	var Th := RV._piv(T, Vector3(0, 0, 0), 0.0, sea.pitch, sea.roll, sea.lift)
	var pt := M.part(S, 1)
	var xs := [-2.7, -0.9, 1.3, 2.35, 2.9]
	var ws := [0.8, 0.85, 0.72, 0.4, 0.04]
	var zs := [0.48, 0.5, 0.56, 0.66, 0.74]
	_hullv(pt, Th, xs, ws, zs, L.rp(TAN), 0.35)
	_rail(pt, Th, xs, ws, zs, Color8(70, 96, 108), -0.12)
	_rail(pt, Th, xs, ws, zs, DARK.lightened(0.1), -0.01)
	M.dpoly(pt, Th, [Vector3(-2.6, -0.72, 0.49), Vector3(1.6, -0.62, 0.57), Vector3(1.6, 0.62, 0.57), Vector3(-2.6, 0.72, 0.49)], TAN_D, Vector3(0, 0, 1))
	var dmg := _f(a, "damaged")
	var bay := _f(a, "bay")
	if bay == 0.0 and a.has("unload"):
		bay = 1.0
	# console and teal canopy
	L.bx(pt, Th, -0.6, -0.1, -0.3, 0.3, 0.5, 0.98, L.rp(Color8(210, 204, 190)), Vector3(0.1, 0.0, 0.04))
	M.dpoly(pt, Th, [Vector3(-0.1, -0.25, 0.85), Vector3(-0.1, 0.25, 0.85), Vector3(-0.2, 0.22, 0.97), Vector3(-0.2, -0.22, 0.97)], GLASS, Vector3(1, 0, 0.5))
	var can: Array = []
	for x: float in [-1.15, 0.15]:
		var sec := PackedVector2Array()
		for i in 7:
			var u := PI * i / 6.0
			sec.append(Vector2(cos(u) * 0.62, 1.05 + sin(u) * 0.38))
		can.append([x, sec])
	M.loft(pt, Th, can, L.rp(TEAL), {"caps": false})
	_team(pt, Th, -0.95, -0.05, -0.2, 0.2, 1.44)
	for s: float in [-1.0, 1.0]:
		for x: float in [-1.1, 0.1]:
			L.rod(pt, Th, Vector3(x, s * 0.6, 0.5), Vector3(x, s * 0.6, 1.06), 0.025, L.rp(STEEL), 4)   # canopy poles
	# bales under a strapped tarp, fore and aft; fuel drums
	var lift := 0.4 * bay
	for e: Array in [[0.3, 1.4, 0.0], [-2.4, -1.35, lift]]:
		L.bx(pt, Th, e[0], e[1], -0.55, 0.55, 0.52 + float(e[2]), 0.86 + float(e[2]), L.rp(BALE), Vector3(0.08, 0.08, 0.08))
		for x: float in [0.25, 0.5, 0.75]:
			var xx := lerpf(e[0], e[1], x)
			M.dline(pt, Th, Vector3(xx, -0.5, 0.87 + float(e[2])), Vector3(xx, 0.5, 0.87 + float(e[2])), DARK, Vector3(0, 0, 1))
	if bay > 0.0:                                                                              # tarp thrown back, bales out over the side
		L.bx(pt, Th, -1.25, -0.85, 0.75, 1.15, 0.3, 0.6, L.rp(BALE))
	for s: float in [-1.0, 1.0]:
		L.cylz(pt, Th, -0.95, s * 0.45, 0.5, 0.86, 0.16, L.rp(Color8(56, 84, 132)), 8)
	# three outboards on the transom
	var tilt := 0.15 if sea.mv > 0.0 else 0.0
	for y: float in [-0.45, 0.0, 0.45]:
		var To := RV._piv(Th, Vector3(-2.75, y, 0.45), 0.0, tilt)
		L.bx(pt, To, -3.15, -2.78, y - 0.16, y + 0.16, 0.42, 0.82, L.rp(DARK), Vector3(0.06, 0.08, 0.05))
		M.dpx(pt, To, Vector3(-2.97, y + 0.17, 0.7), Color8(220, 220, 214), Vector3(0, 1, 0))
		L.bx(pt, To, -3.04, -2.9, y - 0.05, y + 0.05, 0.02, 0.42, L.rp(DARK))
	if sea.mv > 0.0:                                                                           # spray off the props
		for y: float in [-0.45, 0.0, 0.45]:
			M.dpoly(M.part(S, 1, 0.5), Th, [Vector3(-2.95, y, 0.05), Vector3(-3.2, y + 0.2, 0.38), Vector3(-3.35, y, 0.22), Vector3(-3.2, y - 0.2, 0.38)], FOAM)
	# pintle gun at the bow
	var tu := M.part(S, 2)
	L.rod(tu, Th, Vector3(1.6, 0.0, 0.58), Vector3(1.6, 0.0, 1.05), 0.04, L.rp(STEEL), 4)
	var Tt := RV._piv(Th, Vector3(1.6, 0.0, 1.08), _f(a, "scan"), -_f(a, "elev") * 0.3)
	L.bx(tu, Tt, 1.4, 1.75, -0.07, 0.07, 1.02, 1.16, L.rp(DARK))
	L.bx(tu, Tt, 1.45, 1.62, 0.08, 0.22, 0.98, 1.1, L.rp(OLIVE))
	RV._gun(tu, Tt, Vector3(1.7, 0.0, 1.1), Vector3(2.4, 0.0, 1.12), 0.05, L.rp(DARK), 5, _na(a, 1.0), 0.08)
	_smoke(S, Tt, Vector3(2.5, 0.0, 1.12), _f(a, "smoke"), 0.75)
	_reload(tu, Tt, Th, a, Vector3(0.6, 0.4, 0.55), Vector3(1.5, 0.2, 1.0), Vector3(1.45, 0.07, 1.16), Vector3(1.75, 0.07, 1.16), Vector3(0, 1, 0), DARK)
	if _hd(a):                                                                                  # hi-def: bale wraps, rope, drum hoops, cleats
		for s: float in [-1.0, 1.0]:
			M.dline(pt, Th, Vector3(-2.4, s * 0.56, 0.7), Vector3(-1.35, s * 0.56, 0.7), BALE.darkened(0.3), Vector3(0, s, 0))
			M.dline(pt, Th, Vector3(0.3, s * 0.56, 0.7), Vector3(1.4, s * 0.56, 0.7), BALE.darkened(0.3), Vector3(0, s, 0))
			M.dline(pt, Th, Vector3(-1.11, s * 0.45, 0.62), Vector3(-0.79, s * 0.45, 0.62), Color8(150, 170, 200), Vector3(0, s, 0))   # drum hoop
			for x: float in [-2.5, 1.9]:
				M.dpx(pt, Th, Vector3(x, s * 0.7, 0.55), CHROME, Vector3(0, 0, 1))
			_bolts(pt, Th, Vector3(-2.6, s * 0.81, 0.47), Vector3(2.0, s * 0.62, 0.58), 9, DARK.lightened(0.2), Vector3(0, s, 0.3))
		_hatch(pt, Th, 1.55, 2.0, -0.25, 0.25, 0.6, TAN_D.darkened(0.3))
		for y: float in [-0.45, 0.0, 0.45]:                                                         # cowling seam on each outboard
			M.dline(pt, Th, Vector3(-3.1, y + 0.17, 0.66), Vector3(-2.82, y + 0.17, 0.66), Color8(90, 90, 92), Vector3(0, 1, 0))
	if dmg > 0.0:
		_scorch(pt, Th, Vector3(0.9, 0.0, 0.87), 0.3, Vector3(0, 0, 1), 10)
		_scorch(pt, Th, Vector3(-1.6, 0.82, 0.3), 0.2, Vector3(0, 1, 0), 11)
		_puff(S, Th, Vector3(-2.95, 0.0, 0.9), 0.3 + 0.6 * fposmod(_f(a, "t"), 1.0), 1.0)
		M.dpoly(M.part(S, 0, -1.0), _ground(T), [Vector3(-1.9, -0.9, 0.01), Vector3(-0.9, -1.35, 0.01), Vector3(-2.3, -1.3, 0.01)], SLICK)


## Mini Sub: a midget submarine in the Ghadir mould, running awash: only the rounded top of the pressure hull, the
## small teal sail with its periscope and snorkel mast, the upper X-rudders and the top of the prop duct show above
## the water. A two-tube anti-armour rocket pod on the foredeck elevates to fire; the diver lock hatch aft of the
## sail opens to unload.
static func mini_sub(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(func(S2: Array, T2: Dictionary) -> void: _mini_sub_m(S2, T2, a), S, T, K_MINI)


static func _mini_sub_m(S: Array, T: Dictionary, a := {}) -> void:
	var sea := _sea(a, 0.0)
	var mv: float = sea.mv
	var Th := RV._piv(T, Vector3(0, 0, 0), 0.0, sea.pitch * 0.5, sea.roll * 0.6, sea.lift * 0.5)
	var pt := M.part(S, 1)
	var secs: Array = []
	for e: Array in [[-2.5, 0.1], [-2.15, 0.34], [-1.5, 0.5], [1.3, 0.5], [2.05, 0.4], [2.45, 0.16], [2.55, 0.04]]:
		var r: float = e[1]
		var sec := PackedVector2Array()
		for i in 7:
			var u := PI * i / 6.0
			sec.append(Vector2(cos(u) * r, sin(u) * r * 0.62))
		secs.append([e[0], sec])
	M.loft(pt, Th, secs, L.rp(Color8(36, 38, 42)))
	for x: float in [-1.0, 0.0, 0.9, 1.7]:                                                      # hull frames and limber holes
		M.dline(pt, Th, Vector3(x, -0.42, 0.12), Vector3(x, 0.42, 0.12), Color8(54, 58, 62), Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		for i in 6:
			M.dpx(pt, Th, Vector3(-1.2 + i * 0.45, s * 0.44, 0.12), Color8(20, 20, 22), Vector3(0, s, 0.4))
	var dmg := _f(a, "damaged")
	# sail, periscope, snorkel
	L.bx(pt, Th, -0.35, 0.45, -0.17, 0.17, 0.28, 0.92, L.rp(TEAL), Vector3(0.14, 0.04, 0.03))
	L.bx(pt, Th, -0.2, 0.3, -0.38, 0.38, 0.62, 0.68, L.rp(TEAL.darkened(0.2)))                  # sail planes
	_team(pt, Th, -0.25, 0.25, -0.12, 0.12, 0.93)
	var per := 0.5 + 0.1 * sin(TAU * _f(a, "t"))
	L.rod(pt, Th, Vector3(0.2, 0.0, 0.92), Vector3(0.2, 0.0, 0.92 + per), 0.035, L.rp(STEEL), 5)
	L.bx(pt, Th, 0.17, 0.3, -0.04, 0.04, 0.88 + per, 0.98 + per, L.rp(DARK))
	M.dpx(pt, Th, Vector3(0.31, 0.0, 0.94 + per), CYAN, Vector3(1, 0, 0))
	L.rod(pt, Th, Vector3(-0.15, 0.0, 0.92), Vector3(-0.15, 0.0, 1.15), 0.05, L.rp(DARK), 5)
	# X-rudders (upper pair above the water) and the duct
	for s: float in [-1.0, 1.0]:
		M.prism(pt, Th, [Vector3(-2.15, s * 0.18, 0.2), Vector3(-2.5, s * 0.5, 0.5), Vector3(-2.65, s * 0.5, 0.5), Vector3(-2.45, s * 0.12, 0.2)],
			Vector3(0, 0, -0.04), L.rp(Color8(36, 38, 42)))
	var duct := PackedVector2Array()
	for i in 7:
		var u := PI * i / 6.0
		duct.append(Vector2(cos(u) * 0.3, sin(u) * 0.24))
	M.loft(pt, Th, [[-2.75, duct], [-2.55, duct]], L.rp(Color8(50, 52, 56)), {"caps": false})
	# diver lock hatch
	var bay := _f(a, "bay")
	if bay == 0.0 and a.has("unload"):
		bay = 1.0
	L.cylz(pt, Th, -0.9, 0.0, 0.28, 0.33, 0.22, L.rp(Color8(50, 54, 58)), 8)
	if bay > 0.0:
		_flap(pt, Th, Vector3(-1.12, -0.18, 0.33), Vector3(-1.12, 0.18, 0.33), Vector3(1, 0, 0), 0.4, -1.6 * bay, Color8(50, 54, 58), 0.03)
		L.cylz(pt, Th, -0.9, 0.0, 0.33, 0.34, 0.17, L.rp(DARK), 8)
	# rocket pod on the foredeck
	var tu := M.part(S, 2)
	var ldr := _f(a, "ld")
	var el := 0.35 * clampf(_f(a, "fire") * 3.0 + _f(a, "flash") + _f(a, "rec") + sin(PI * ldr) * 1.5, 0.0, 1.0)
	var Tp := RV._piv(Th, Vector3(0.75, 0.0, 0.32), _f(a, "scan"), el)
	L.bx(tu, Tp, 0.7, 1.55, -0.22, 0.22, 0.32, 0.6, L.rp(Color8(44, 48, 52)), Vector3(0.04, 0.04, 0.03))
	for s: float in [-0.1, 0.1]:
		L.cylf(tu, Tp, 1.5, 1.6, 0.08, 0.46, L.rp(DARK), 6, {}, -1.0, s)
		M.dpx(tu, Tp, Vector3(1.61, s, 0.46), Color8(14, 14, 14), Vector3(1, 0, 0))
	if _f(a, "flash") > 0.0:
		RV._flash(tu, Tp, Vector3(1.62, 0.1, 0.46), Vector3(1, 0, 0), _f(a, "flash") * 0.6)
		L.cylf(tu, Tp, 1.8 + 1.2 * _f(a, "fire"), 2.2 + 1.2 * _f(a, "fire"), 0.05, 0.46, L.rp(Color8(110, 116, 100)), 5)   # the rocket leaving
	_smoke(S, Tp, Vector3(0.6, 0.0, 0.46), _f(a, "smoke"), 0.8)                              # back blast
	if ldr > 0.0:                                                                              # breech cover up, a rocket run in from aft
		_flap(tu, Tp, Vector3(0.7, -0.22, 0.6), Vector3(0.7, 0.22, 0.6), Vector3(1, 0, 0), 0.45, -1.4 * sin(PI * minf(1.0, ldr * 1.3)), Color8(44, 48, 52))
		var rx := lerpf(-0.4, 0.7, clampf(ldr * 1.4, 0.0, 1.0))
		L.cylf(tu, Tp, rx - 0.8, rx, 0.07, 0.62, L.rp(Color8(110, 116, 100)), 6, {}, -1.0, 0.1)
		L.cylf(tu, Tp, rx, rx + 0.12, 0.07, 0.62, L.rp(Color8(150, 60, 40)), 6, {}, 0.01, 0.1)
	# water: the hull runs awash, foam rides over the forward hull when moving
	_water(S, _ground(T), a, 5.1, 1.0, sea, 0.85)
	var wp := M.part(S, 1, 0.3)
	if mv > 0.0:
		for s: float in [-1.0, 1.0]:
			M.dpoly(wp, Th, [Vector3(2.5, 0.0, 0.1), Vector3(1.6, s * 0.48, 0.2), Vector3(1.0, s * 0.5, 0.12), Vector3(1.9, s * 0.25, 0.26)], FOAM)
	else:
		for s: float in [-1.0, 1.0]:
			M.dline(wp, Th, Vector3(-1.6, s * 0.5, 0.04), Vector3(1.4, s * 0.5, 0.04), FOAM, Vector3(0, s, 0.5))
	if _hd(a):                                                                                  # hi-def: hull plating, sail rungs, hatch ring bolts
		for x: float in [-1.8, -0.5, 0.5, 1.4]:
			for s: float in [-1.0, 1.0]:
				M.dline(pt, Th, Vector3(x, s * 0.2, 0.3), Vector3(x, s * 0.42, 0.17), Color8(60, 64, 68), Vector3(0, s, 0.6))
		M.dline(pt, Th, Vector3(-2.0, 0.0, 0.315), Vector3(2.0, 0.0, 0.315), Color8(58, 62, 66), Vector3(0, 0, 1))   # keel-top seam
		for i in 5:
			M.dpx(pt, Th, Vector3(0.46, 0.0, 0.36 + i * 0.1), STEEL, Vector3(1, 0, 0))                 # sail rungs
		for i in 8:
			var u := TAU * i / 8.0
			M.dpx(pt, Th, Vector3(-0.9 + cos(u) * 0.2, sin(u) * 0.2, 0.335), STEEL, Vector3(0, 0, 1))
		_bolts(tu, Tp, Vector3(0.75, 0.23, 0.46), Vector3(1.5, 0.23, 0.46), 5, DARK, Vector3(0, 1, 0))
	if dmg > 0.0:
		_scorch(pt, Th, Vector3(0.0, 0.18, 0.6), 0.16, Vector3(0, 1, 0), 12)
		_scorch(pt, Th, Vector3(-1.4, -0.2, 0.3), 0.22, Vector3(0, 0, 1), 13)
		_puff(S, Th, Vector3(-0.1, 0.0, 1.0), 0.3 + 0.6 * fposmod(_f(a, "t"), 1.0), 0.8)
		M.dpoly(M.part(S, 0, -1.0), _ground(T), [Vector3(-1.8, 0.6, 0.01), Vector3(-0.9, 1.05, 0.01), Vector3(-2.2, 1.0, 0.01)], SLICK)
