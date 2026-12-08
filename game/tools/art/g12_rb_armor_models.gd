extends RefCounted
## REBUILD12 lane rb_armor: seven ground vehicles rebuilt as metre-scale models (docs/g12/REBUILD12_CONTRACT.md).
## x forward, y right, z up, origin on the ground under the hull centre. Every model reads the pose dictionary `a`:
##   D (or ph) metres travelled: road wheels, sprockets and idlers turn by D / r, track links run round the belt by D;
##   pitch / lift / roll / yaw: the hull on its suspension; bump: road-wheel travel; steer / turn: skid or wheel steer;
##   rec / flash / smoke / fire: recoil travel, muzzle flash, gun smoke, firing phase; ld / reload: reload phase;
##   bay: hatches, ramps or doors open; damaged: battle damage; exh: exhaust puff phase; sway / scan: aerials, sensors.
## Research notes and sources per unit: docs/g12/anim12/rb_armor.md.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

# ------------------------------------------------------------------ palette (sampled from the old pictures)
const OLV := Color8(81, 84, 62)        # Human A olive (old laser / hunter tank #51543e)
const OLV_L := Color8(100, 104, 77)
const OLV_D := Color8(47, 49, 36)
const MLR := Color8(85, 89, 66)        # MLRS olive (#555942)
const TAN := Color8(112, 90, 68)       # Human B cargo carrier (#705a44)
const TAN_D := Color8(89, 70, 53)
const TARP := Color8(145, 125, 92)     # (#917d5c)
const STAKE := Color8(150, 70, 40)     # stake sides (old orange-red rails)
const MUL := Color8(39, 41, 30)        # robot mule dark olive (#27291e)
const MUL_L := Color8(60, 63, 46)
const WOOD := Color8(138, 112, 72)     # (#8a7048)
const SAND := Color8(128, 120, 96)     # captured tank hull (#807860)
const SAND_D := Color8(96, 90, 70)
const TGREY := Color8(88, 90, 84)      # captured tank's replacement turret (grey)
const IFV := Color8(76, 82, 82)        # refit IFV (#4c5252)
const IFV_D := Color8(43, 49, 50)      # (#2b3132)
const IFV_P := Color8(96, 102, 100)    # newer replacement plates
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const RUBBER := Color8(34, 34, 32)
const TRK := Color8(44, 44, 40)
const TRK_L := Color8(108, 106, 96)
const DARK := Color8(30, 32, 30)
const FIN := Color8(132, 136, 136)
const WHITE := Color8(226, 224, 214)
const RED := Color8(190, 46, 42)
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const LENS := Color8(120, 214, 176)
const CYAN := Color8(110, 220, 240)
const GLASS := Color8(70, 120, 140)
const HAZ := Color8(214, 168, 58)
const TEAMG := Color8(152, 152, 152)
const SOOT := Color(0.08, 0.07, 0.06, 0.75)

const UNITS := {
	"a_laser_tank": {"fn": "laser_tank", "kind": "track", "off": [3, 3], "weapon": "beam", "muzzle": Vector3(0.38, 0.0, 2.92), "own_fx": true, "rec_m": 0.0, "pitch_m": 0.246,
		"refs": [
			"US Army MEHEL / HEL MD vehicle laser: turreted beam director with a big aperture and a heat-rejection stack (https://www.army.mil/article/184353/army_demonstrates_integration_of_laser_weapon_on_combat_vehicle)",
			"HEL MD technology demonstrator fact sheet, beam director deployment (https://webarchive.library.unt.edu/web/20130214073115/http://www.smdc.army.mil/FactSheets/HELMD-TC.pdf)",
			"Main battle tank running gear, six large road wheels, rear sprocket, three return rollers (https://man.fas.org/dod-101/sys/land/row/t72tank.htm)"],
		"scale_note": "Drawn at 0.82 of a 6.75 m main-battle-tank hull so it stays inside the 96 x 60 cell (true scale is 95 px long and 63 px tall).", "frames": {}},
	"g71_hunter_tank": {"fn": "hunter_tank", "kind": "track", "off": [3, 3], "kick_pitch": 0.02, "weapon": "mg", "muzzle": Vector3(2.38, 0.15, 1.62), "own_fx": true, "rec_m": 0.205, "pitch_m": 0.246,
		"refs": [
			"Uran-9 unmanned combat vehicle: tracked, six road wheels, remote turret, missile launchers on the turret sides (https://www.army-technology.com/projects/uran-9-unmanned-ground-combat-vehicle/)",
			"Uran-9 data: 5.12 x 2.53 x 2.5 m, 2A72 30 mm, PKT coaxial, Ataka boxes (https://en.wikipedia.org/wiki/Uran-9)"],
		"scale_note": "The laser tank's hull at the same 0.82 (the old picture shared that base): a heavy hunter, larger than Uran-9 (5.1 m), as its 2200 hp heavy role and the old size ask.",
		"frames": {}},
	"a_mlrs": {"fn": "mlrs", "kind": "track", "off": [3, 2], "weapon": "rocket", "muzzle": Vector3(0.7, 0.5, 2.96), "own_fx": true, "rec_m": 0.0, "pitch_m": 0.28,
		"refs": [
			"M270 MLRS: 6.85 x 2.97 x 2.59 m, armoured cab forward, launcher-loader module with two six-round pods (https://en.wikipedia.org/wiki/M270_Multiple_Launch_Rocket_System)",
			"M270 dimensions and travelling / elevated height (https://www.army.mod.uk/learn-and-explore/equipment/artillery-and-air-defence/guided-multiple-launch-rocket-system-gmlrs)",
			"M270 technical data (https://armyrecognition.com/military-products/army/artillery-vehicles-and-weapons/multiple-launch-rocket-systems/m270-mlrs-227mm)"],
		"scale_note": "Drawn at 0.8 of the 6.85 m M270: at true scale the launcher box and cab filled the 84 x 64 cell (1.66 times the old picture) and the box cut the top edge when elevated.", "frames": {}},
	"g8_b_cargo_carrier": {"fn": "cargo_carrier", "kind": "track", "off": [-1, 2], "weapon": "none", "pitch_m": 0.22,
		"refs": [
			"M548 tracked cargo carrier: M113 running gear, five road wheels, cab forward, open cargo bed with canopy bows and tarp (https://afvdatabase.com/usa/m548.html)",
			"M548 family data (https://man.fas.org/dod-101/sys/land/m548.htm)"],
		"scale_note": "Kept at the old entry's 3.4 x 2.1 x 1.95 m (a compact carrier): a true M548 (5.9 m) would be 1.7 times the old picture.",
		"frames": {"fire": {"exh": 1.0}, "recoil": {"exh": 0.5}}},
	"g71_robot_mule": {"fn": "robot_mule", "kind": "wheel", "off": [3, 4], "weapon": "none", "wheel_r": 0.37, "wheel_sym": 3,
		"refs": [
			"HDT Hunter WOLF 6x6 robotic load carrier (S-MET): skid-steered six wheels, flat cargo deck, mast sensors (https://www.hdtglobal.com/product/hdt-hunter-wolf/)",
			"Hunter WOLF data sheet: 2.5 x 1.4 x 1.0 m, deck 2.0 x 1.3 m (https://www.hdtglobal.com/wp-content/uploads/2017/10/HDT_Hunter_WOLF_14.pdf)"],
		"scale_note": "Drawn 1.35 times a Hunter WOLF (3.3 m) to stand at the old picture's size; a true 2.5 m WOLF would be under 0.6 of it.",
		"frames": {"fire": {"scan": 0.6}, "recoil": {"scan": -0.6}}},
	"x_captured_tank": {"cell": "auto", "scale": 1.3, "fn": "captured_tank", "kind": "track", "off": [1, -7], "kick_pitch": 0.025, "weapon": "gun", "muzzle": Vector3(3.09, 1.148, 2.025), "own_fx": true, "rec_m": 0.34, "pitch_m": 0.224,
		"refs": [
			"T-72: six large rubber-tyred road wheels, rear drive sprocket, three return rollers, 125 mm gun, rear fuel drums (https://man.fas.org/dod-101/sys/land/row/t72tank.htm)",
			"T-72 layout and Kontakt ERA on the B model (https://www.Wikipedia.org/wiki/T-72)"],
		"scale_note": "Drawn at 0.82 of a T-72 (hull 6.9 m, gun overhang 2.4 m), the size the other factions' tanks are drawn at: the model is built at 0.63 and scaled 1.3. Owner decision 2026-12-05 (\"Yes, larger cells\"): the old 80x64 cell cut the old picture and held the rebuild to 0.63; the cell is now sized to the tank. The turret is trained 0.32 rad to the right with the gun at 0.3 rad elevation (as the old picture's raised gun); the model is drawn 0.25 m behind its origin and the fuel drums ride on the rear deck.",
		"frames": {}},
	"x_refit_ifv": {"cell": "auto", "scale": 1.09, "fn": "refit_ifv", "kind": "track", "off": [-1, -7], "kick_pitch": 0.025, "weapon": "ac", "muzzle": Vector3(2.849, 0.972, 1.699), "own_fx": true, "rec_m": 0.176, "pitch_m": 0.255,
		"refs": [
			"BMP-2: ribbed wedge bow, six road wheels, front sprocket, rear door-tanks, two-man turret with the 30 mm 2A42 (https://www.tanks-encyclopedia.com/coldwar/ussr/BMP-2.php)",
			"BMP-2 general data (https://EN.wikipedia.com/wiki/BMP-2)"],
		"scale_note": "Drawn at 0.82 of a BMP-2 (6.7 m), the size the other factions' tanks are drawn at: the model is built at 0.75 and scaled 1.09. Owner decision 2026-12-05 (\"Yes, larger cells\"): the old 80x64 cell cut the old picture and held the rebuild to 0.75; the cell is now sized to the vehicle. The turret is trained 0.35 rad to the right and the 30 mm is at 0.12 rad elevation.",
		"frames": {}},
}


# ------------------------------------------------------------------ pose helpers
static func _f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


## Metres travelled in this frame (contract key D; the roster plan carries it as ph with D the link spacing).
static func _dist(a: Dictionary) -> float:
	if a.has("ph"):
		return _f(a, "ph")
	return _f(a, "D")


static func _moving(a: Dictionary) -> bool:
	return a.has("ph") or a.has("D")


static func _firing(a: Dictionary) -> bool:
	return a.has("fire") or _f(a, "flash") > 0.0 or _f(a, "rec") > 0.0


## Child pose turned about local point c (yaw, pitch nose up, roll) and lifted; T itself when nothing moves.
static func _piv(T: Dictionary, c: Vector3, yaw := 0.0, pitch := 0.0, roll := 0.0, lift := 0.0) -> Dictionary:
	if yaw == 0.0 and pitch == 0.0 and roll == 0.0 and lift == 0.0:
		return T
	return M.sub(M.sub(T, c + Vector3(0, 0, lift), yaw, pitch, roll), -c)


## The hull pose. Body pitch / lift / roll / yaw are applied to the whole model by the pipeline (fact rb.api); on top
## of that the hull (and the turret on it) rocks on its suspension about c while the tracks stay on the ground: hp
## hull pitch (rad, nose up), hr hull roll (rad), hb bounce (m), set by the pipeline in move12 (g12_rb.gd rock_amp,
## rbfix12 2026-12-06). Road-wheel suspension travel (bump) is drawn by the running gear itself.
static func _hull(T: Dictionary, a: Dictionary, c: Vector3) -> Dictionary:
	var hp := _f(a, "hp")
	var hr := _f(a, "hr")
	var hb := _f(a, "hb")
	if hp == 0.0 and hr == 0.0 and hb == 0.0:
		return T
	return M.sub(M.sub(T, c + Vector3(0, 0, hb), 0.0, hp, hr), -c)


## Draws fn(S2, T, a) and scales the result by k about the vehicle origin (for machines that cannot fit at true scale).
static func _scaled(fn: Callable, S: Array, T: Dictionary, a: Dictionary, k: float) -> void:
	var S2: Array = []
	var a2 := a.duplicate()
	a2["_k"] = k   # models that clip an effect to the cell (the laser beam) need the drawing scale
	if a2.has("D"):   # the ground still passes D metres under the scaled model: its own metres are D / k
		a2["D"] = float(a2.D) / k
	fn.call(S2, T, a2)
	var c := M.wm(T, Vector3.ZERO)
	for p in S2:
		p.sum = (p.sum - c * float(p.n)) * k + c * float(p.n)
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = c + (w[i] - c) * k
			fc.w = w
			fc.c = c + (fc.c - c) * k
		for d in p.dec:
			if d.has("a"):
				d.a = c + (d.a - c) * k
			if d.has("b"):
				d.b = c + (d.b - c) * k
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = c + (dw[i] - c) * k
				d.w = dw
		S.append(p)


# ------------------------------------------------------------------ running gear
## Belt centre line round the running gear, in (x, z): bottom run (front to rear), up round the rear wheel, top run
## (rear to front) over the return rollers, down round the front wheel. Links travel along it in this order.
## art12z: sag = true (move and turn frames): the top run hangs between its supports (rear wheel, each return
## roller, front wheel) in a shallow curve, deepest mid-span, as on the roster crawlers (g12_roster_models_veh._sag12:
## 5 % of the span, 0.04 to 0.1 m). Idle and the other frames keep the straight run.
static func _tpath(g: Dictionary, sag := false) -> PackedVector2Array:
	var th: float = g.th
	var wx: Array = g.wheels
	var p := PackedVector2Array()
	var rr: Vector3 = g.rear     # (x, z, r)
	var fr: Vector3 = g.front
	p.append(Vector2(float(wx[wx.size() - 1]), th * 0.5))
	p.append(Vector2(float(wx[0]), th * 0.5))
	for i in 8:
		var t := deg_to_rad(lerpf(235.0, 90.0, float(i) / 7.0))
		p.append(Vector2(rr.x + cos(t) * (rr.z + th * 0.5), rr.y + sin(t) * (rr.z + th * 0.5)))
	if sag:
		var x0 := rr.x
		var x1 := fr.x
		var z0 := rr.y + rr.z + th * 0.5
		var z1 := fr.y + fr.z + th * 0.5
		var sup: Array = [x0]
		var ret: Array = (g.get("ret", []) as Array).duplicate()
		ret.sort()
		for x in ret:
			if float(x) > x0 + 0.2 and float(x) < x1 - 0.2:
				sup.append(float(x))
		sup.append(x1)
		for j in sup.size() - 1:
			var a: float = sup[j]
			var b: float = sup[j + 1]
			var dip := clampf(0.05 * (b - a), 0.04, 0.1)
			for q in 4:
				var u := float(q + 1) / 5.0
				var x := lerpf(a, b, u)
				var zt := lerpf(z0, z1, (x - x0) / maxf(0.001, x1 - x0))
				p.append(Vector2(x, zt - dip * 4.0 * u * (1.0 - u)))
			if j < sup.size() - 2:
				p.append(Vector2(b, lerpf(z0, z1, (b - x0) / maxf(0.001, x1 - x0))))
	for i in 8:
		var t := deg_to_rad(lerpf(90.0, -55.0, float(i) / 7.0))
		p.append(Vector2(fr.x + cos(t) * (fr.z + th * 0.5), fr.y + sin(t) * (fr.z + th * 0.5)))
	return p


## One side of a tracked running gear (side s = -1 left, +1 right). g: hg (centre line), w (belt width), th (belt
## thickness), wheels (road-wheel x, rear to front), rw (radius), rear / front (x, z, r) sprocket or idler, drive
## ("rear" / "front"), ret (return-roller x), rr, pitch (link spacing), col / wcol (belt, wheel colours), arms.
static func _track(S: Array, T: Dictionary, a: Dictionary, g: Dictionary, s: float) -> void:
	var y: float = s * float(g.hg)
	var w: float = g.w
	var th: float = g.th
	var D := _dist(a)
	var mv := _moving(a)
	var path := _tpath(g, mv)
	var n := path.size()
	var bt := M.part(S, 0)
	var tcol: Color = g.get("col", TRK)
	var cen := Vector2.ZERO
	for q in path:
		cen += q
	cen /= float(n)
	var cum: Array = [0.0]
	for i in n:
		var p0 := path[i]
		var p1 := path[(i + 1) % n]
		L.beam(bt, T, Vector3(p0.x, y, p0.y), Vector3(p1.x, y, p1.y), w, th, L.rp(tcol), {"edge": false})
		cum.append(float(cum[i]) + p0.distance_to(p1))
	var tot: float = cum[n]
	# links: a grouser bar across the outer face and a pin on the outer edge, both running round the belt by D
	var pitch: float = g.get("pitch", 0.3)
	var nl := int(floor(tot / pitch))
	var sp := pitch
	for k in nl:
		var sv := fposmod(float(k) * sp + D, tot)
		var i := 0
		while i < n - 1 and float(cum[i + 1]) < sv:
			i += 1
		var p0 := path[i]
		var p1 := path[(i + 1) % n]
		var u := (sv - float(cum[i])) / maxf(0.0001, float(cum[i + 1]) - float(cum[i]))
		var p := p0.lerp(p1, u)
		var tg := (p1 - p0).normalized()
		var nv := Vector2(-tg.y, tg.x)
		if nv.dot(p - cen) < 0.0:
			nv = -nv
		var o := p + nv * th * 0.55
		var nl3 := Vector3(nv.x, 0, nv.y)
		M.dline(bt, T, Vector3(o.x, y - w * 0.5, o.y), Vector3(o.x, y + w * 0.5, o.y), TRK_L, nl3)
		var o2 := o - tg * 0.06
		M.dline(bt, T, Vector3(o2.x, y - w * 0.45, o2.y), Vector3(o2.x, y + w * 0.45, o2.y), DARK, nl3)
		var e := p + nv * th * 0.5
		var ei := p - nv * th * 0.5
		M.dline(bt, T, Vector3(e.x, y + s * (w * 0.5 + 0.01), e.y), Vector3(ei.x, y + s * (w * 0.5 + 0.01), ei.y), TRK_L, Vector3(0, s, 0))
		if absf(nv.y) > 0.8 and nv.y > 0.0:   # guide horns on the top run, between the road-wheel pairs
			M.dpx(bt, T, Vector3(p.x, y, p.y + th * 0.5 + 0.05), STEEL_D, Vector3(0, 0, 1))
	# road wheels on their swing arms, each on its own suspension travel
	var rw: float = g.rw
	var wcol: Color = g.get("wcol", STEEL_D)
	var ws: Array = g.wheels
	for j in ws.size():
		var x: float = ws[j]
		var bz := 0.0
		if mv:
			bz = _f(a, "bump", 0.04) * 0.6 * sin(x * 2.7 + D * 3.1 + s)
		_roadwheel(S, T, x, y, th + rw + bz, rw, w * 0.86, s, -D / rw, wcol)
		if bool(g.get("arms", true)):
			var ap := M.part(S, 0)
			var piv := Vector3(x + rw * 0.9, y - s * w * 0.55, th + rw * 1.55)
			L.rod(ap, T, piv, Vector3(x, y - s * w * 0.45, th + rw + bz), 0.06, L.rp(STEEL_D), 4)
	# sprocket (toothed, driven) and idler
	var dr := String(g.get("drive", "rear"))
	for e: Array in [[g.rear, dr == "rear"], [g.front, dr == "front"]]:
		var c: Vector3 = e[0]
		if bool(e[1]):
			_sprocket(S, T, c.x, y, c.y, c.z, w * 0.8, s, -D / c.z, wcol)
		else:
			_roadwheel(S, T, c.x, y, c.y, c.z * 0.92, w * 0.7, s, -D / c.z, wcol)
	# return rollers under the top run
	var rr: float = g.get("rr", 0.1)
	for x: float in g.get("ret", []):
		var zt := _top_z(path, x) - th * 0.5 - rr
		var pt := M.part(S, 0)
		L.cylr(pt, T, x, zt, y - s * w * 0.3, y + s * w * 0.35, rr, L.rp(wcol), 8)
		var ang := -D / rr
		M.dline(pt, T, Vector3(x, y + s * w * 0.36, zt) + Vector3(cos(ang), 0, sin(ang)) * rr * 0.7,
			Vector3(x, y + s * w * 0.36, zt) - Vector3(cos(ang), 0, sin(ang)) * rr * 0.7, STEEL, Vector3(0, s, 0))


## Height of the top run of the belt at x (centre line).
static func _top_z(path: PackedVector2Array, x: float) -> float:
	var best := -100.0
	for i in path.size():
		var p0 := path[i]
		var p1 := path[(i + 1) % path.size()]
		if (p0.x - x) * (p1.x - x) <= 0.0 and absf(p1.x - p0.x) > 0.0001:
			best = maxf(best, lerpf(p0.y, p1.y, (x - p0.x) / (p1.x - p0.x)))
	return best


## Dual rubber-tyred road wheel at (x, y, zc): tyre, dished steel disc, hub cap, six hub bolts and three lightening
## holes turned by ang (rad, = -D / r: the top of the wheel runs forward).
static func _roadwheel(S: Array, T: Dictionary, x: float, y: float, zc: float, r: float, ww: float, s: float, ang: float, col: Color) -> void:
	var pt := M.part(S, 0)
	L.cylr(pt, T, x, zc, y - ww * 0.5, y + ww * 0.5, r, L.rp(RUBBER), 14, {"edge": false})
	L.cylr(pt, T, x, zc, y + s * ww * 0.5, y + s * (ww * 0.5 + 0.03), r * 0.8, L.rp(col), 14, {"edge": false})
	L.cylr(pt, T, x, zc, y + s * (ww * 0.5 + 0.03), y + s * (ww * 0.5 + 0.08), r * 0.28, L.rp(col.lightened(0.15)), 8, {"edge": false})
	var yy := y + s * (ww * 0.5 + 0.035)
	var nl := Vector3(0, s, 0)
	for i in 3:
		var t := ang + TAU * i / 3.0
		M.dpoly(pt, T, [Vector3(x + cos(t - 0.3) * r * 0.42, yy, zc + sin(t - 0.3) * r * 0.42), Vector3(x + cos(t - 0.22) * r * 0.68, yy, zc + sin(t - 0.22) * r * 0.68),
			Vector3(x + cos(t + 0.22) * r * 0.68, yy, zc + sin(t + 0.22) * r * 0.68), Vector3(x + cos(t + 0.3) * r * 0.42, yy, zc + sin(t + 0.3) * r * 0.42)], col.darkened(0.45), nl)
	var yb := y + s * (ww * 0.5 + 0.085)
	for i in 6:
		var t := ang + TAU * i / 6.0 + 0.5
		M.dpx(pt, T, Vector3(x + cos(t) * r * 0.2, yb, zc + sin(t) * r * 0.2), STEEL.lightened(0.2), nl)


## Drive sprocket: toothed ring (teeth turn with the wheel), hub and bolt circle.
static func _sprocket(S: Array, T: Dictionary, x: float, y: float, zc: float, r: float, ww: float, s: float, ang: float, col: Color) -> void:
	var pt := M.part(S, 0)
	L.cylr(pt, T, x, zc, y - ww * 0.5, y + ww * 0.5, r * 0.9, L.rp(col.darkened(0.2)), 12, {"edge": false})
	L.cylr(pt, T, x, zc, y + s * ww * 0.5, y + s * (ww * 0.5 + 0.1), r * 0.42, L.rp(col), 8, {"edge": false})
	var nl := Vector3(0, s, 0)
	var yy := y + s * (ww * 0.5 + 0.01)
	for i in 12:
		var t := ang + TAU * i / 12.0
		M.dline(pt, T, Vector3(x + cos(t) * r * 0.82, yy, zc + sin(t) * r * 0.82), Vector3(x + cos(t) * r * 1.02, yy, zc + sin(t) * r * 1.02), STEEL, nl)
	for i in 6:
		var t := ang + TAU * i / 6.0
		M.dpx(pt, T, Vector3(x + cos(t) * r * 0.3, y + s * (ww * 0.5 + 0.105), zc + sin(t) * r * 0.3), STEEL.lightened(0.25), nl)
	for i in 6:
		var t := ang + TAU * i / 6.0 + 0.26
		M.dpx(pt, T, Vector3(x + cos(t) * r * 0.62, yy, zc + sin(t) * r * 0.62), DARK, nl)


## Off-road tyre on a hub, at (x, y): tread lugs and hub bolts turn by -D / r; z travel bz; yaw st (steer).
static func _tyre(S: Array, T: Dictionary, a: Dictionary, x: float, y: float, r: float, ww: float, st: float, spin: float, bz: float) -> void:
	var s := signf(y)
	var Tw := M.sub(T, Vector3(x, y, bz), st)
	var pt := M.part(S, 0)
	L.cylr(pt, Tw, 0.0, r, -ww * 0.5, ww * 0.5, r, L.rp(RUBBER), 16, {"edge": false})
	L.cylr(pt, Tw, 0.0, r, s * ww * 0.5, s * (ww * 0.5 + 0.03), r * 0.58, L.rp(Color8(70, 74, 60)), 12, {"edge": false})
	L.cylr(pt, Tw, 0.0, r, s * (ww * 0.5 + 0.03), s * (ww * 0.5 + 0.09), r * 0.22, L.rp(STEEL_D), 8, {"edge": false})
	var nl := Vector3(0, s, 0)
	var yy := s * (ww * 0.5 + 0.035)
	for i in 6:
		var t := spin + TAU * i / 6.0
		M.dpx(pt, Tw, Vector3(cos(t) * r * 0.42, yy, r + sin(t) * r * 0.42), STEEL.lightened(0.2), nl)
	for i in 3:
		var t := spin + TAU * i / 3.0 + 0.3
		M.dline(pt, Tw, Vector3(cos(t) * r * 0.25, yy, r + sin(t) * r * 0.25), Vector3(cos(t) * r * 0.56, yy, r + sin(t) * r * 0.56), DARK, nl)
	for i in 15:   # chevron tread lugs over the crown, turning with the tyre
		var t := spin + TAU * i / 15.0
		var p := Vector3(cos(t) * r * 1.01, 0, r + sin(t) * r * 1.01)
		var q := Vector3(cos(t + 0.12) * r * 1.01, 0, r + sin(t + 0.12) * r * 1.01)
		var n3 := Vector3(cos(t), 0, sin(t))
		M.dline(pt, Tw, p + Vector3(0, -ww * 0.48, 0), q, Color8(70, 70, 64), n3)
		M.dline(pt, Tw, q, p + Vector3(0, ww * 0.48, 0), Color8(70, 70, 64), n3)
		M.dline(pt, Tw, Vector3(cos(t) * r * 0.97, s * ww * 0.5, r + sin(t) * r * 0.97), Vector3(cos(t) * r * 0.8, s * ww * 0.5, r + sin(t) * r * 0.8), Color8(58, 58, 54), nl)


# ------------------------------------------------------------------ weapons and effects
## Barrel along local +x from b0, length ln, radius r; recoils by rec * travel. Returns the muzzle point.
static func _barrel(pt: Dictionary, T: Dictionary, a: Dictionary, b0: Vector3, ln: float, r: float, travel: float, col: Color, brake := 0.0) -> Vector3:
	var k := _f(a, "rec") * travel
	var p0 := b0 - Vector3(k, 0, 0)
	var p1 := p0 + Vector3(ln, 0, 0)
	L.cylf(pt, T, p0.x, p1.x, r, p0.z, L.rp(col), 8, {"edge": false}, r * 0.85, p0.y)
	if brake > 0.0:
		L.cylf(pt, T, p1.x - brake, p1.x, r * 1.45, p0.z, L.rp(col.darkened(0.15)), 8, {"edge": false}, -1.0, p0.y)
		M.dline(pt, T, Vector3(p1.x - brake * 0.5, p0.y - r * 1.5, p0.z), Vector3(p1.x - brake * 0.5, p0.y + r * 1.5, p0.z), DARK, Vector3(0, 0, 1))
	M.dpx(pt, T, p1 + Vector3(0.02, 0, 0), DARK, Vector3(1, 0, 0))
	return p1


## Muzzle flash at m along d, size sz (m): white core, hot and amber petals.
static func _flash(pt: Dictionary, T: Dictionary, m: Vector3, d: Vector3, sz: float) -> void:
	if sz <= 0.0:
		return
	d = d.normalized()
	var sd := d.cross(Vector3(0, 0, 1))
	if sd.length() < 0.1:
		sd = Vector3(0, 1, 0)
	sd = sd.normalized()
	var up := sd.cross(d).normalized()
	for e: Array in [[1.0, AMBER], [0.62, HOT], [0.3, WHITE]]:
		var k: float = e[0]
		for w: Vector3 in [up, sd]:
			M.dpoly(pt, T, [m, m + d * sz * 0.45 * k + w * sz * 0.32 * k, m + d * sz * k, m + d * sz * 0.45 * k - w * sz * 0.32 * k], e[1])
	for w: Vector3 in [up, -up, sd, -sd]:   # side petals of the muzzle brake / blast
		M.dpoly(pt, T, [m - d * 0.05, m + w * sz * 0.45 + d * sz * 0.1, m + w * sz * 0.3 + d * sz * 0.25], AMBER)


## Gun smoke at m: puffs that grow, rise and drift back as k goes 0..1.
static func _smoke(pt: Dictionary, T: Dictionary, m: Vector3, k: float, sc := 1.0) -> void:
	if k <= 0.0:
		return
	var g := Color8(156, 152, 142).lerp(Color8(112, 112, 106), k)
	for j in 3:
		var c := m + Vector3(0.25 * k - 0.25 * j, 0.15 * (j - 1), 0.1 + 0.3 * k + 0.1 * j) * sc
		L.cylz(pt, T, c.x, c.y, c.z - 0.08 * sc, c.z + (0.08 + 0.12 * k) * sc, (0.12 + 0.18 * k) * sc * (1.0 - 0.2 * j), L.rp(g), 7, {"edge": false}, (0.16 + 0.22 * k) * sc * (1.0 - 0.2 * j))


## Exhaust puff over an outlet c (rises and spreads as k goes 0..1).
static func _puff(pt: Dictionary, T: Dictionary, c: Vector3, k: float, sc := 1.0) -> void:
	var g := Color8(66, 66, 62).lerp(Color8(118, 116, 110), k)
	var z := c.z + (0.02 + 0.3 * k) * sc
	L.cylz(pt, T, c.x - 0.15 * k * sc, c.y, z, z + 0.1 * sc, (0.05 + 0.08 * k) * sc, L.rp(g), 6, {"edge": false}, (0.09 + 0.14 * k) * sc)


## Battle damage: for each [point, normal, size] a wide scorch, a shot hole with a bright torn rim and splash
## marks; the first spot also has a torn plate bent out from the hull; dark oily smoke and fire from the engine deck
## at `eng`. Sized to read at 1x (rb_armor3). Nothing when a.damaged is 0.
static func _dmg(S: Array, T: Dictionary, a: Dictionary, spots: Array, eng: Vector3) -> void:
	var dm := _f(a, "damaged")
	if dm <= 0.0:
		return
	var pt := M.part(S, 3)
	for si in spots.size():
		var e: Array = spots[si]
		var c: Vector3 = e[0]
		var n: Vector3 = e[1].normalized()
		var r: float = float(e[2]) * (0.9 + 0.5 * dm)
		var u := n.cross(Vector3(0, 0, 1))
		if u.length() < 0.1:
			u = Vector3(1, 0, 0)
		u = u.normalized()
		var v := n.cross(u).normalized()
		var sc: Array = []
		var ho: Array = []
		for i in 11:
			var t := TAU * i / 11.0
			var j := 1.0 if i % 2 == 0 else 0.7
			sc.append(c + (u * cos(t) * 1.2 + v * sin(t) * 0.85) * r * j + n * 0.01)
			ho.append(c + (u * cos(t) + v * sin(t)) * r * 0.42 * (1.0 if i % 3 else 0.7) + n * 0.02)
		M.dpoly(pt, T, sc, Color(0.06, 0.05, 0.04, 0.85), n)
		M.dpoly(pt, T, ho, Color8(8, 8, 6), n)
		for i in 3:   # torn bright rim and splash scars round the hole
			var t := TAU * i / 3.0 + 0.4
			M.dline(pt, T, c + (u * cos(t) + v * sin(t)) * r * 0.42 + n * 0.025, c + (u * cos(t) + v * sin(t)) * r * 0.62 + n * 0.025, Color8(214, 164, 100), n)
			M.dpx(pt, T, c + (u * cos(t + 1.0) + v * sin(t + 1.0)) * r * 1.1 + n * 0.02, Color8(150, 146, 136), n)
		if si == 0:   # a plate torn loose and bent out, its bright edge up
			var h0 := c + u * r * 0.5 + v * r * 0.5 + n * 0.02
			var h1 := c + u * r * 1.3 + v * r * 0.5 + n * 0.02
			var bo := n * r * 0.7 - v * r * 0.5
			M.dpoly(pt, T, [h0, h1, h1 + bo + u * 0.05, h0 + bo], Color8(62, 60, 52), n)
			M.dline(pt, T, h0 + bo, h1 + bo + u * 0.05, Color8(220, 170, 104), n)
	for j in 4:   # dark oily smoke, rising and drifting back, kept inside the cell
		var k := float(j) / 3.0
		var cc := eng + Vector3(-0.4 * k, 0.12 * k, 0.12 + 0.3 * k)
		L.cylz(pt, T, cc.x, cc.y, cc.z, cc.z + 0.2, 0.2 + 0.16 * k, L.rp(Color8(26, 24, 22).lerp(Color8(70, 68, 64), k)), 7, {"edge": false}, 0.24 + 0.18 * k)
	if dm > 0.3:
		L.cylz(pt, T, eng.x + 0.1, eng.y, eng.z, eng.z + 0.22, 0.14, L.rp(Color8(240, 120, 40)), 6, {"edge": false}, 0.04)
		L.cylz(pt, T, eng.x + 0.12, eng.y + 0.05, eng.z, eng.z + 0.12, 0.08, L.rp(HOT), 6, {"edge": false}, 0.02)


# ------------------------------------------------------------------ detail helpers
## True on the @2x sheet (pose key hk 2): extra detail is drawn only there.
static func _hd(a: Dictionary) -> bool:
	return _f(a, "hk", 1.0) >= 2.0


## A tow cable: wire rope sagging between hooks p0 and p1 with its two thimble eyes.
static func _cable(pt: Dictionary, T: Dictionary, p0: Vector3, p1: Vector3, sag: float, nl: Vector3) -> void:
	var q := p0
	for i in range(1, 9):
		var u := float(i) / 8.0
		var p := p0.lerp(p1, u) - Vector3(0, 0, sag * sin(PI * u))
		M.dline(pt, T, q, p, Color8(60, 58, 52), nl)
		q = p
	for e: Vector3 in [p0, p1]:
		M.dpx(pt, T, e, STEEL, nl)


static func _team(pt: Dictionary, T: Dictionary, pts: Array, nl: Vector3) -> void:
	M.dpoly(pt, T, pts, TEAMG, nl, true)


static func _bolts(pt: Dictionary, T: Dictionary, p0: Vector3, p1: Vector3, n: int, col: Color, nl: Vector3) -> void:
	for i in n:
		M.dpx(pt, T, p0.lerp(p1, (float(i) + 0.5) / float(n)), col, nl)


static func _outline(pt: Dictionary, T: Dictionary, pts: Array, col: Color, nl: Vector3) -> void:
	for i in pts.size():
		M.dline(pt, T, pts[i], pts[(i + 1) % pts.size()], col, nl)


## Hatch on a roof at c (half size h), hinged at its rear edge, opened by `op` (0..1, 1 = standing up).
static func _hatch(pt: Dictionary, T: Dictionary, c: Vector3, h: float, op: float, col: Color) -> void:
	if op <= 0.0:
		_outline(pt, T, [c + Vector3(-h, -h, 0.01), c + Vector3(h, -h, 0.01), c + Vector3(h, h, 0.01), c + Vector3(-h, h, 0.01)], col.darkened(0.4), Vector3(0, 0, 1))
		M.dpx(pt, T, c + Vector3(h * 0.5, 0, 0.02), col.lightened(0.25), Vector3(0, 0, 1))
		return
	M.dpoly(pt, T, [c + Vector3(-h, -h, 0.01), c + Vector3(h, -h, 0.01), c + Vector3(h, h, 0.01), c + Vector3(-h, h, 0.01)], Color8(14, 14, 12), Vector3(0, 0, 1))
	var an := op * PI * 0.5
	var e := Vector3(-cos(an), 0, sin(an)) * h * 2.0
	var b0 := c + Vector3(-h, -h, 0.01)
	var b1 := c + Vector3(-h, h, 0.01)
	M.prism(pt, T, [b0, b1, b1 - e, b0 - e], Vector3(0, 0, 0.05), L.rp(col))


# ------------------------------------------------------------------ a_laser_tank
## Laser tank: a main-battle-tank hull and running gear carrying a high-energy laser turret: the emitter tube with
## its aperture forward, a beam-director dome on the turret roof, and the cooling fin stack (heat rejection) and
## coolant pumps on the rear deck. Fire: the aperture shutter open, the beam glow at the aperture, the fins hot.
static func laser_tank(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(_laser, S, T, a, 0.82)


static func _laser(S: Array, T: Dictionary, a: Dictionary) -> void:
	_mbt_hull(S, T, a, OLV, OLV_D, true)
	var Th := _hull(T, a, Vector3(0, 0, 1.0))
	var fire := _firing(a)
	var heat := clampf(_f(a, "fire") + _f(a, "flash"), 0.0, 1.0) if fire else 0.0
	# rear deck: cooling fin stack
	var dk := M.part(S, 1)
	L.bx(dk, Th, -3.15, -1.45, -1.25, 1.25, 1.55, 1.7, L.rp(OLV_D))
	L.bx(dk, Th, -3.05, -1.55, -1.15, 1.15, 1.7, 2.12, L.rp(FIN), Vector3(0.05, 0.05, 0.05))
	for i in 15:
		var y := -1.1 + 2.2 * float(i) / 14.0
		M.dline(dk, Th, Vector3(-3.0, y, 2.125), Vector3(-1.6, y, 2.125), (Color8(70, 74, 74) if i % 2 == 0 or heat < 0.3 else Color8(150, 70, 44)), Vector3(0, 0, 1))
	for i in 8:
		var x := -3.0 + 1.4 * float(i) / 7.0
		for s: float in [-1.0, 1.0]:
			M.dline(dk, Th, Vector3(x, s * 1.16, 1.72), Vector3(x, s * 1.16, 2.1), Color8(84, 88, 88), Vector3(0, s, 0))
	M.dline(dk, Th, Vector3(-3.06, -1.16, 1.72), Vector3(-3.06, 1.16, 1.72), DARK, Vector3(-1, 0, 0))
	for s: float in [-1.0, 1.0]:   # coolant pumps and pipes up to the turret ring
		L.cylf(dk, Th, -1.45, -1.1, 0.13, 1.72, L.rp(STEEL_D), 8, {}, -1.0, s * 0.75)
		L.rod(dk, Th, Vector3(-1.1, s * 0.75, 1.72), Vector3(-0.85, s * 0.55, 1.62), 0.05, L.rp(STEEL), 4)
	if _f(a, "ld") > 0.0 or heat > 0.0:   # vented coolant steam over the stack
		var k := maxf(_f(a, "ld"), heat * 0.6)
		for j in 2:
			L.cylz(dk, Th, -2.6 + 0.9 * j, 0.2 - 0.4 * j, 2.15 + 0.15 * k, 2.3 + 0.25 * k, 0.1 + 0.12 * k, L.rp(Color8(200, 204, 204)), 7, {"edge": false}, 0.14 + 0.12 * k)
	var ld := _f(a, "ld")
	if ld > 0.0:   # reload = coolant service: the fin-stack cover raised on its front hinge, a coolant can on the deck
		var an := sin(PI * clampf(ld, 0.0, 1.0)) * 0.6 + 0.15 + 0.15 * ld   # never quite the same on the way down
		var e := Vector3(-cos(an), 0, sin(an)) * 1.2
		var h0 := Vector3(-1.55, -1.15, 2.14)
		var h1 := Vector3(-1.55, 1.15, 2.14)
		M.prism(dk, Th, [h0, h1, h1 + e, h0 + e], Vector3(0, 0, -0.05), L.rp(OLV))
		L.rod(dk, Th, Vector3(-2.3, 0.0, 2.14), Vector3(-1.55, 0.0, 2.14) + e * 0.6, 0.03, L.rp(STEEL), 3)   # stay
		L.cylz(dk, Th, -1.25, -1.35, 1.55, 1.95, 0.16, L.rp(Color8(70, 110, 140)), 8)
	# power and cooling pack: two fans in the top of the stack, turning in their guards
	var fan := TAU * (_f(a, "t") * 2.0 + _f(a, "exh") * 0.5 + _f(a, "fire") * 3.0)
	for fx: float in [-2.65, -1.95]:
		var fc := Vector3(fx, 0.0, 2.13)
		var ring: Array = []
		for i in 12:
			var t := TAU * i / 12.0
			ring.append(fc + Vector3(cos(t) * 0.34, sin(t) * 0.34 * 1.6, 0.0))
		M.dpoly(dk, Th, ring, Color8(36, 38, 38), Vector3(0, 0, 1))
		for i in 5:
			var t := fan + TAU * i / 5.0
			M.dpoly(dk, Th, [fc + Vector3(0, 0, 0.01), fc + Vector3(cos(t) * 0.3, sin(t) * 0.48, 0.01), fc + Vector3(cos(t + 0.5) * 0.3, sin(t + 0.5) * 0.48, 0.01)], Color8(112, 116, 116), Vector3(0, 0, 1))
		M.dpx(dk, Th, fc + Vector3(0, 0, 0.02), STEEL.lightened(0.2), Vector3(0, 0, 1))
	# capacitor / battery bank status lights on the pack side: amber at rest, cyan when charged
	var charge := 1.0 if (fire and _f(a, "flash") <= 0.0 and _f(a, "fire") >= 0.7) else 0.0
	for s: float in [-1.0, 1.0]:
		for i in 3:
			M.dpx(dk, Th, Vector3(-1.75 - 0.3 * i, s * 1.17, 1.95), CYAN if (charge > 0.0 or _f(a, "flash") > 0.0) else AMBER.darkened(0.3 * i), Vector3(0, s, 0))
	# turret: a low laser weapon station, the elevating mast and the beam director (after the Skyranger 30 HEL and
	# the HEL MD director that rises above the roof to engage)
	var tu := M.part(S, 2)
	var tz := 1.55
	var Tt := _piv(Th, Vector3(-0.2, 0, tz), _f(a, "scan") * 0.4)
	M.loft(tu, Tt, [
		[-1.2, PackedVector2Array([Vector2(-1.0, tz), Vector2(1.0, tz), Vector2(0.85, tz + 0.5), Vector2(-0.85, tz + 0.5)])],
		[0.9, PackedVector2Array([Vector2(-1.2, tz), Vector2(1.2, tz), Vector2(1.0, tz + 0.55), Vector2(-1.0, tz + 0.55)])],
		[1.5, PackedVector2Array([Vector2(-0.7, tz), Vector2(0.7, tz), Vector2(0.5, tz + 0.42), Vector2(-0.5, tz + 0.42)])]], L.rp(OLV))
	for s: float in [-1.0, 1.0]:
		_bolts(tu, Tt, Vector3(-1.1, s * 1.03, tz + 0.46), Vector3(0.8, s * 1.08, tz + 0.46), 7, OLV_L, Vector3(0, s, 0.4))
		_team(tu, Tt, [Vector3(-0.9, s * 1.06, tz + 0.12), Vector3(0.6, s * 1.14, tz + 0.12), Vector3(0.6, s * 1.08, tz + 0.4), Vector3(-0.9, s * 1.0, tz + 0.4)], Vector3(0, s, 0.3))
		for i in 3:   # louvres of the turret electronics bay
			M.dline(tu, Tt, Vector3(-1.15, s * (0.3 + 0.18 * i), tz + 0.51), Vector3(-0.75, s * (0.3 + 0.18 * i), tz + 0.51), OLV_D, Vector3(0, 0, 1))
	# short dazzler / range-finder pod on the mantlet (the old picture's thin forward tube)
	L.cylf(tu, Tt, 1.4, 2.25, 0.09, tz + 0.3, L.rp(OLV_D), 8)
	M.dpx(tu, Tt, Vector3(2.27, 0.0, tz + 0.3), LENS if fire else GLASS, Vector3(1, 0, 0))
	# elevating mast: a collar, two telescoping sections, the cable run spiralled up its side
	var mx := -0.35
	var mtop := tz + 1.65
	L.cylz(tu, Tt, mx, 0.0, tz + 0.5, tz + 0.66, 0.4, L.rp(OLV_D), 12)
	L.cylz(tu, Tt, mx, 0.0, tz + 0.66, tz + 1.3, 0.17, L.rp(OLV), 10)
	L.cylz(tu, Tt, mx, 0.0, tz + 1.3, mtop, 0.12, L.rp(STEEL_D), 10)
	L.ring(tu, Tt, mx, tz + 1.3, 0.18, OLV_D, 10)
	for i in 5:   # the power and coolant cables up the mast, clamped every section
		var z0 := tz + 0.66 + 0.22 * i
		M.dline(tu, Tt, Vector3(mx + 0.15, 0.1, z0), Vector3(mx + 0.13, -0.1, z0 + 0.22), Color8(28, 28, 26), Vector3(1, 0, 0))
	# director head: yoke trains on the mast top, the head elevates in the yoke
	var train := _f(a, "scan") * 1.6 + (0.03 * sin(_f(a, "fire") * TAU * 2.0) if fire else 0.0)
	var dz := mtop + 0.36
	var Ty := _piv(Tt, Vector3(mx, 0, mtop), train)
	L.cylz(tu, Ty, mx, 0.0, mtop, mtop + 0.08, 0.3, L.rp(OLV_D), 12)
	for s: float in [-1.0, 1.0]:
		L.bx(tu, Ty, mx - 0.13, mx + 0.13, s * 0.36, s * 0.48, mtop + 0.06, dz + 0.12, L.rp(OLV))
	var el := (0.06 + 0.04 * sin(_f(a, "t") * TAU)) if not fire else 0.02
	var Td := _piv(Ty, Vector3(mx, 0, dz), 0.0, el)
	var hd := M.part(S, 2)
	L.cylr(hd, Td, mx, dz, -0.36, 0.36, 0.3, L.rp(OLV_L), 12)                                  # elevation drum
	L.cylf(hd, Td, mx - 0.55, mx + 0.62, 0.27, dz, L.rp(OLV), 12)                                # telescope barrel
	L.cylf(hd, Td, mx + 0.62, mx + 0.78, 0.3, dz, L.rp(OLV_D), 12)                               # sun shade
	L.bx(hd, Td, mx - 0.95, mx - 0.55, -0.22, 0.22, dz - 0.2, dz + 0.2, L.rp(OLV_D))            # electronics / counterweight
	L.bx(hd, Td, mx - 0.2, mx + 0.35, 0.36, 0.56, dz - 0.05, dz + 0.22, L.rp(OLV_D))            # tracking camera
	M.dpx(hd, Td, Vector3(mx + 0.36, 0.46, dz + 0.08), LENS, Vector3(1, 0, 0))
	var ax := mx + 0.79
	var ap: Array = []
	for i in 10:
		var t := TAU * i / 10.0
		ap.append(Vector3(ax, cos(t) * 0.22, dz + sin(t) * 0.22))
	var flash := _f(a, "flash")
	var glow := clampf(flash, 0.0, 1.0)
	M.dpoly(hd, Td, ap, GLASS.lerp(LENS, 0.5 * charge).lerp(WHITE, glow), Vector3(1, 0, 0))
	if charge > 0.0 or flash > 0.0:   # charge-up: the aperture ring lights and sparks gather in the window
		var rr: Array = []
		for i in 10:
			var t := TAU * i / 10.0
			rr.append(Vector3(ax + 0.01, cos(t) * 0.12, dz + sin(t) * 0.12))
		M.dpoly(hd, Td, rr, Color(0.6, 1.0, 0.95, 1.0), Vector3(1, 0, 0))
		if charge > 0.0:
			for i in 4:
				var t := TAU * i / 4.0 + 0.4
				M.dpx(hd, Td, Vector3(ax + 0.02, cos(t) * 0.33, dz + sin(t) * 0.33), CYAN, Vector3(1, 0, 0))
	# cable runs: pack to the turret ring, mast top to the head
	for s: float in [-1.0, 1.0]:
		L.rod(dk, Th, Vector3(-1.5, s * 0.55, 1.95), Vector3(-1.25, s * 0.45, tz + 0.2), 0.045, L.rp(Color8(28, 28, 26)), 4)
	M.dline(tu, Ty, Vector3(mx + 0.1, 0.12, mtop + 0.04), Vector3(mx - 0.4, 0.2, dz - 0.15), Color8(28, 28, 26), Vector3(0, 1, 0))
	# the beam: from the aperture along the director's line, clipped so it stays inside the cell on every row
	if flash > 0.0:
		var a0 := Vector3(ax + 0.02, 0.0, dz)
		var k := _f(a, "_k", 1.0)
		var dw := M.wm(Td, a0 + Vector3(1, 0, 0)) - M.wm(Td, a0)
		var sx := absf(8.0 * (dw.x - dw.y)) * k
		var sy := (4.0 * (dw.x + dw.y) - 9.8 * dw.z) * k
		var ln := 5.0
		if sx > 0.01:
			ln = minf(ln, 33.0 / sx)
		if sy > 0.01:
			ln = minf(ln, 20.0 / sy)
		elif sy < -0.01:
			ln = minf(ln, 3.0 / -sy)
		var wb := 0.1 + 0.08 * minf(flash, 1.0)
		var b0 := a0 if flash >= 0.6 else a0 + Vector3(ln * 0.35, 0, 0)   # a fading pulse has left the aperture
		var b1 := a0 + Vector3(ln, 0, 0)
		for e: Array in [[2.6, Color(0.35, 0.9, 1.0, 0.45)], [1.0, Color(0.75, 1.0, 1.0, 0.95)], [0.4, Color(1, 1, 1, 1)]]:
			var w: float = wb * float(e[0]) * (1.0 if flash >= 0.6 else 0.5)
			for q: Vector3 in [Vector3(0, w, 0), Vector3(0, 0, w)]:
				M.dpoly(hd, Td, [b0 - q, b1 - q * 0.6, b1 + q * 0.6, b0 + q], e[1])
		if flash >= 0.6:   # bloom at the aperture
			for e: Array in [[0.42, Color(0.5, 0.95, 0.9, 0.5)], [0.24, Color(0.85, 1.0, 0.95, 0.9)], [0.1, Color(1, 1, 1, 1)]]:
				var r: float = float(e[0])
				M.dpoly(hd, Td, [a0 + Vector3(0, -r, 0), a0 + Vector3(r * 0.5, 0, r), a0 + Vector3(0, r, 0), a0 + Vector3(r * 0.5, 0, -r)], e[1])
	# heat shimmer over the radiator while and after it fires
	var hs := maxf(heat, minf(_f(a, "smoke"), 1.0)) if fire else 0.0
	if hs > 0.0:
		for j in 2:
			var x0 := -2.6 + 0.6 * j
			var q := Vector3(x0, -0.3 + 0.3 * j, 2.2)
			for i in 5:
				var p := q + Vector3(0.08 * sin(i * 1.7 + j + _f(a, "fire") * 9.0), 0.0, 0.13)
				M.dline(dk, Th, q, p, Color(0.95, 0.9, 0.82, 0.18 + 0.17 * hs), Vector3(0, 0, 1))
				q = p
	L.rod(tu, Tt, Vector3(-1.0, -0.8, tz + 0.45), Vector3(-1.0, -0.8, tz + 1.3) + Vector3(-0.1, 0.05, 0) * _f(a, "sway"), 0.025, L.rp(DARK), 3)
	if _hd(a):   # 2x: turret weld seams, lifting eyes, fin-stack bolts, fan guard bars, head seams and yoke bolts
		for s: float in [-1.0, 1.0]:
			M.dline(tu, Tt, Vector3(-1.2, s * 1.0, tz + 0.02), Vector3(0.9, s * 1.2, tz + 0.02), OLV_D.darkened(0.2), Vector3(0, s, 0))
			L.rod(tu, Tt, Vector3(-0.6, s * 0.92, tz + 0.5), Vector3(-0.6, s * 0.92, tz + 0.61), 0.03, L.rp(STEEL_D), 4)
			_bolts(dk, Th, Vector3(-3.05, s * 1.16, 1.75), Vector3(-1.55, s * 1.16, 1.75), 9, Color8(150, 154, 150), Vector3(0, s, 0))
			_bolts(tu, Ty, Vector3(mx - 0.1, s * 0.49, mtop + 0.15), Vector3(mx + 0.1, s * 0.49, dz + 0.05), 3, OLV_L, Vector3(0, s, 0))
		for fx: float in [-2.65, -1.95]:
			M.dline(dk, Th, Vector3(fx - 0.34, 0.0, 2.15), Vector3(fx + 0.34, 0.0, 2.15), STEEL, Vector3(0, 0, 1))
			M.dline(dk, Th, Vector3(fx, -0.54, 2.15), Vector3(fx, 0.54, 2.15), STEEL, Vector3(0, 0, 1))
		M.dline(hd, Td, Vector3(mx + 0.1, -0.27, dz + 0.01), Vector3(mx + 0.1, 0.27, dz + 0.01), OLV_D, Vector3(0, -1, 0))
		L.ring(hd, Td, mx + 0.25, dz, 0.28, OLV_D, 12)
	_dmg(S, Th, a, [[Vector3(1.0, 1.2, 1.85), Vector3(0, 1, 0.2), 0.4], [Vector3(2.4, -1.62, 1.2), Vector3(0, -1, 0), 0.35], [Vector3(-2.3, 0.3, 2.13), Vector3(0, 0, 1), 0.45]], Vector3(-2.4, 0.0, 2.15))


## Shared main-battle-tank hull (laser tank and hunter tank): six road wheels, rear sprocket, front idler, three
## return rollers, side skirts over the upper half of the wheels, sloped glacis, engine deck, lights and tools.
static func _mbt_hull(S: Array, T: Dictionary, a: Dictionary, col: Color, dcol: Color, crew: bool) -> void:
	var g := {"hg": 1.28, "w": 0.6, "th": 0.08, "wheels": [-2.4, -1.45, -0.5, 0.45, 1.4, 2.35], "rw": 0.36,
		"rear": Vector3(-3.1, 0.66, 0.33), "front": Vector3(3.05, 0.62, 0.3), "drive": "rear", "ret": [-1.9, 0.0, 1.9], "rr": 0.09,
		"pitch": 0.3, "col": TRK, "wcol": STEEL_D}
	for s: float in [-1.0, 1.0]:
		_track(S, T, a, g, s)
	var Th := _hull(T, a, Vector3(0, 0, 1.0))
	var pt := M.part(S, 1)
	var rp: Array = L.rp(col)
	L.bx(pt, Th, -3.25, 3.0, -0.95, 0.95, 0.32, 1.0, L.rp(dcol))                              # lower hull between the tracks
	L.bx(pt, Th, -3.3, 3.45, -1.62, 1.62, 0.98, 1.55, rp, Vector3(0.85, 0.12, 0.06))          # upper hull, glacis
	L.bx(pt, Th, 2.85, 3.45, -0.95, 0.95, 0.45, 0.99, L.rp(dcol), Vector3(0.0, 0.0, 0.0))     # lower front plate
	for s: float in [-1.0, 1.0]:
		var sk := M.part(S, 1)
		L.bx(sk, Th, -2.9, 3.05, s * 1.62 - 0.04, s * 1.62 + 0.04, 0.72, 1.0, rp)              # side skirt (upper half of the wheels)
		for i in 6:
			M.dline(sk, Th, Vector3(-2.9 + i * 1.0, s * 1.67, 0.73), Vector3(-2.9 + i * 1.0, s * 1.67, 0.99), dcol, Vector3(0, s, 0))
		_bolts(sk, Th, Vector3(-2.9, s * 1.67, 0.95), Vector3(3.05, s * 1.67, 0.95), 12, col.lightened(0.18), Vector3(0, s, 0))
		M.dpx(pt, Th, Vector3(3.47, s * 1.2, 1.0), WHITE, Vector3(1, 0, 0))                    # headlight
		M.dpx(pt, Th, Vector3(3.47, s * 1.3, 1.0), AMBER, Vector3(1, 0, 0))
		M.dpx(pt, Th, Vector3(-3.32, s * 1.3, 1.3), RED, Vector3(-1, 0, 0))                     # tail light
		L.bx(pt, Th, -3.0, -2.0, s * 1.48, s * 1.48 + s * 0.12, 1.55, 1.68, L.rp(dcol))        # stowage bin
		L.rod(pt, Th, Vector3(3.3, s * 0.6, 0.55), Vector3(3.55, s * 0.6, 0.55), 0.07, L.rp(STEEL_D), 4)   # tow eye
	for i in 6:   # engine deck grilles
		M.dline(pt, Th, Vector3(-3.2, -0.9 + 0.36 * i, 1.56), Vector3(-1.8, -0.9 + 0.36 * i, 1.56), dcol, Vector3(0, 0, 1))
	_outline(pt, Th, [Vector3(-1.6, -1.5, 1.56), Vector3(2.55, -1.5, 1.56), Vector3(2.55, 1.5, 1.56), Vector3(-1.6, 1.5, 1.56)], dcol, Vector3(0, 0, 1))
	M.dline(pt, Th, Vector3(2.6, -1.55, 1.5), Vector3(3.4, -1.56, 1.0), dcol, Vector3(0.6, 0, 1))
	M.dline(pt, Th, Vector3(2.6, 1.55, 1.5), Vector3(3.4, 1.56, 1.0), dcol, Vector3(0.6, 0, 1))
	_bolts(pt, Th, Vector3(3.2, -1.3, 1.2), Vector3(3.2, 1.3, 1.2), 9, col.lightened(0.15), Vector3(0.7, 0, 1))
	if _hd(a):   # 2x: tow cables on the skirts, pioneer tools, the glacis weld seam, spare track links, mud flaps
		for s: float in [-1.0, 1.0]:
			_cable(pt, Th, Vector3(-2.7, s * 1.68, 0.98), Vector3(2.7, s * 1.68, 0.98), 0.08, Vector3(0, s, 0))
			L.bx(pt, Th, 3.05, 3.2, s * 1.42, s * 1.58, 0.45, 0.95, L.rp(RUBBER))
		M.dline(pt, Th, Vector3(2.9, -1.5, 1.3), Vector3(2.9, 1.5, 1.3), dcol.darkened(0.2), Vector3(0.6, 0, 1))
		L.rod(pt, Th, Vector3(-1.4, 1.2, 1.57), Vector3(0.6, 1.2, 1.57), 0.035, L.rp(WOOD), 4)       # shovel shaft
		L.bx(pt, Th, 0.6, 0.85, 1.12, 1.28, 1.56, 1.59, L.rp(STEEL_D))                              # shovel blade
		L.rod(pt, Th, Vector3(-1.4, -1.25, 1.57), Vector3(0.9, -1.25, 1.57), 0.03, L.rp(STEEL_D), 4)  # crowbar
		for i in 3:
			L.bx(pt, Th, 3.0 + 0.12 * i, 3.1 + 0.12 * i, -1.3, -0.5, 1.18 - 0.07 * i, 1.24 - 0.07 * i, L.rp(TRK_L.darkened(0.3)))
	if crew:
		_hatch(pt, Th, Vector3(2.15, -0.55, 1.56), 0.22, _f(a, "bay"), col)                    # driver's hatch
		for i in 3:
			M.dpx(pt, Th, Vector3(2.42, -0.75 + 0.2 * i, 1.53), GLASS, Vector3(0.8, 0, 1))      # periscopes
	if a.has("exh") or _moving(a):
		var k := fposmod(_f(a, "exh") + (_dist(a) * 0.5 if _moving(a) else 0.0), 1.0)
		_puff(pt, Th, Vector3(-3.35, 1.25, 1.35), k, 1.2)
		_puff(pt, Th, Vector3(-3.35, -1.25, 1.35), fposmod(k + 0.5, 1.0), 1.2)


# ------------------------------------------------------------------ g71_hunter_tank
## Hunter tank: unmanned heavy hunter-tank after the Uran-9 concept: no crew hatches, a low remote turret with a
## belt-fed machine gun (ammunition box and feed chute on the left), the missile box on the turret side, a
## panoramic sight on a mast at the turret rear and the red sensor eye of the old picture.
static func hunter_tank(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(_hunter, S, T, a, 0.82)


static func _hunter(S: Array, T: Dictionary, a: Dictionary) -> void:
	_mbt_hull(S, T, a, OLV, OLV_D, false)
	var Th := _hull(T, a, Vector3(0, 0, 1.0))
	var pt := M.part(S, 1)
	for i in 4:   # rear engine louvres and the generator pack
		L.bx(pt, Th, -3.1 + 0.35 * i, -2.85 + 0.35 * i, -1.2, 1.2, 1.55, 1.68, L.rp(OLV_D))
	L.bx(pt, Th, 1.6, 2.5, -1.3, -0.55, 1.55, 1.75, L.rp(OLV_D))                              # front sensor housing
	M.dpx(pt, Th, Vector3(2.52, -0.95, 1.67), RED, Vector3(1, 0, 0))
	M.dpx(pt, Th, Vector3(2.52, -0.75, 1.67), LENS, Vector3(1, 0, 0))
	var tu := M.part(S, 2)
	var tz := 1.55
	var Tt := _piv(Th, Vector3(0.0, 0, tz), _f(a, "scan") * 0.5)
	M.loft(tu, Tt, [
		[-1.3, PackedVector2Array([Vector2(-0.95, tz), Vector2(0.95, tz), Vector2(0.8, tz + 0.5), Vector2(-0.8, tz + 0.5)])],
		[0.8, PackedVector2Array([Vector2(-1.1, tz), Vector2(1.1, tz), Vector2(0.9, tz + 0.55), Vector2(-0.9, tz + 0.55)])],
		[1.45, PackedVector2Array([Vector2(-0.55, tz), Vector2(0.55, tz), Vector2(0.4, tz + 0.42), Vector2(-0.4, tz + 0.42)])]], L.rp(OLV))
	_bolts(tu, Tt, Vector3(-1.2, -0.75, tz + 0.51), Vector3(0.7, -0.85, tz + 0.56), 6, OLV_L, Vector3(0, 0, 1))
	M.dpx(tu, Tt, Vector3(1.4, -0.35, tz + 0.3), RED, Vector3(1, 0, 0))                     # sensor eye
	# team colour (the old picture carried it on the turret): a roof plate behind the gun and the left turret flank
	_team(tu, Tt, [Vector3(-1.15, -0.4, tz + 0.52), Vector3(-0.3, -0.4, tz + 0.54), Vector3(-0.3, 0.4, tz + 0.54), Vector3(-1.15, 0.4, tz + 0.52)], Vector3(0, 0, 1))
	_team(tu, Tt, [Vector3(-0.9, -1.0, tz + 0.12), Vector3(0.4, -1.09, tz + 0.12), Vector3(0.4, -1.0, tz + 0.4), Vector3(-0.9, -0.92, tz + 0.4)], Vector3(0, -1, 0.3))
	# missile box on the right side: four tubes, the caps in the front face
	L.bx(tu, Tt, -0.9, 0.9, 1.12, 1.62, tz + 0.05, tz + 0.6, L.rp(OLV_D))
	for i in 2:
		for j in 2:
			M.dpx(tu, Tt, Vector3(0.92, 1.25 + 0.24 * i, tz + 0.18 + 0.26 * j), Color8(150, 140, 110), Vector3(1, 0, 0))
	L.rod(tu, Tt, Vector3(0.0, 1.1, tz + 0.3), Vector3(0.0, 0.9, tz + 0.3), 0.08, L.rp(STEEL_D), 4)
	_team(tu, Tt, [Vector3(-0.7, 1.63, tz + 0.15), Vector3(0.7, 1.63, tz + 0.15), Vector3(0.7, 1.63, tz + 0.5), Vector3(-0.7, 1.63, tz + 0.5)], Vector3(0, 1, 0))   # team colour on the missile box's outer face
	# belt-fed machine gun: receiver, barrel with flash hider, ammunition box and the moving belt
	L.bx(tu, Tt, 0.9, 1.6, 0.05, 0.32, tz + 0.32, tz + 0.55, L.rp(DARK))
	var m := _barrel(tu, Tt, a, Vector3(1.6, 0.18, tz + 0.43), 1.3, 0.07, 0.25, DARK, 0.18)
	var ld := _f(a, "ld")
	var lu := clampf(ld, 0.0, 1.0)   # the fresh box rises steadily through the reload
	if ld > 0.0:   # reload: feed cover up, the empty box lifted off, the fresh one rising from the hull magazine
		_hatch(tu, Tt, Vector3(1.25, 0.18, tz + 0.56), 0.16, 1.0, DARK)
		L.bx(tu, Tt, -0.2, 0.35, -1.25, -0.85, tz + 0.75 + 0.5 * lu, tz + 1.07 + 0.5 * lu, L.rp(Color8(92, 98, 62)))
		M.dline(tu, Tt, Vector3(-0.2, -1.26, tz + 0.95 + 0.5 * lu), Vector3(0.35, -1.26, tz + 0.95 + 0.5 * lu), Color8(168, 138, 70), Vector3(0, -1, 0))
	L.bx(tu, Tt, 0.2, 0.75, -0.95, -0.55, tz + 0.5, tz + 0.82 + 0.0 * lu, L.rp(Color8(92, 98, 62)))     # ammunition box
	M.dline(tu, Tt, Vector3(0.2, -0.96, tz + 0.7), Vector3(0.75, -0.96, tz + 0.7), Color8(168, 138, 70), Vector3(0, -1, 0))
	var bt := fposmod(_f(a, "fire") * 4.0, 1.0)
	for i in 7:   # belt over the turret roof into the feed tray: links step on with every burst
		var u := (float(i) + bt) / 7.0
		var p := Vector3(0.5, -0.55, tz + 0.82).lerp(Vector3(1.0, 0.05, tz + 0.56), u)
		M.dline(tu, Tt, p + Vector3(-0.04, -0.06, 0), p + Vector3(0.04, 0.06, 0), Color8(196, 160, 80), Vector3(0, 0, 1))
	_flash(tu, Tt, m + Vector3(0.03, 0, 0), Vector3(1, 0, 0), _f(a, "flash") * 0.55)
	_smoke(tu, Tt, m + Vector3(0.2, 0, 0), _f(a, "smoke"), 0.5)
	if _f(a, "rec") > 0.0:   # spent cases out of the ejection port
		for i in 2:
			M.dpx(tu, Tt, Vector3(1.1 - 0.15 * i, 0.4 + 0.15 * i, tz + 0.65 + 0.1 * i), HOT, Vector3(0, 1, 0))
	# panoramic sight on its mast
	var sw := _f(a, "sway")
	L.rod(tu, Tt, Vector3(-0.9, 0.45, tz + 0.5), Vector3(-0.9, 0.45, tz + 1.25), 0.06, L.rp(OLV_D), 5)
	var Ts := _piv(Tt, Vector3(-0.9, 0.45, tz + 1.3), _f(a, "scan") * 1.4)
	L.bx(tu, Ts, -1.1, -0.7, 0.28, 0.62, tz + 1.2, tz + 1.5, L.rp(OLV))
	M.dpoly(tu, Ts, [Vector3(-0.69, 0.33, tz + 1.27), Vector3(-0.69, 0.57, tz + 1.27), Vector3(-0.69, 0.57, tz + 1.44), Vector3(-0.69, 0.33, tz + 1.44)], GLASS, Vector3(1, 0, 0))
	M.dpx(tu, Ts, Vector3(-0.68, 0.45, tz + 1.36), RED, Vector3(1, 0, 0))
	L.rod(tu, Tt, Vector3(-1.2, -0.5, tz + 0.5), Vector3(-1.2, -0.5, tz + 1.6) + Vector3(-0.12, 0.06, 0) * sw, 0.025, L.rp(DARK), 3)
	if _hd(a):   # 2x: turret seams and bolts, the missile box straps and caps, sight wiper, belt chute links
		for s: float in [-1.0, 1.0]:
			M.dline(tu, Tt, Vector3(-1.3, s * 0.95, tz + 0.02), Vector3(0.8, s * 1.1, tz + 0.02), OLV_D.darkened(0.2), Vector3(0, s, 0))
		for i in 3:
			M.dline(tu, Tt, Vector3(-0.6 + 0.6 * i, 1.63, tz + 0.05), Vector3(-0.6 + 0.6 * i, 1.63, tz + 0.6), STEEL_D, Vector3(0, 1, 0))
		_bolts(tu, Tt, Vector3(-0.9, 1.63, tz + 0.55), Vector3(0.9, 1.63, tz + 0.55), 8, OLV_L, Vector3(0, 1, 0))
		M.dline(tu, Ts, Vector3(-0.69, 0.33, tz + 1.45), Vector3(-0.69, 0.57, tz + 1.45), DARK, Vector3(1, 0, 0))
		L.bx(pt, Th, -0.6, 0.4, -1.5, -1.2, 1.55, 1.7, L.rp(OLV_D))                               # hull magazine lid
		_bolts(pt, Th, Vector3(-0.6, -1.35, 1.71), Vector3(0.4, -1.35, 1.71), 5, OLV_L, Vector3(0, 0, 1))
	_dmg(S, Th, a, [[Vector3(0.4, 1.65, 1.2), Vector3(0, 1, 0), 0.4], [Vector3(2.7, 0.4, 1.3), Vector3(0.7, 0, 1), 0.35], [Vector3(-2.5, -0.5, 1.7), Vector3(0, 0, 1), 0.4]], Vector3(-2.6, 0.2, 1.7))


# ------------------------------------------------------------------ a_mlrs
## MLRS after the M270: armoured three-seat cab forward over a Bradley-derived chassis (front sprocket, six road
## wheels, rear idler), the launcher-loader module on the rear: a turntable and the box with two six-round pods
## (team-coloured sides), the reload boom folded along its top and the cab beacon. Fire: the box elevated, a
## rocket leaving with its motor plume and the backblast cloud. Reload: the boom up, a fresh pod coming in.
static func mlrs(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(_mlrs, S, T, a, 0.8)


static func _mlrs(S: Array, T: Dictionary, a: Dictionary) -> void:
	var g := {"hg": 1.2, "w": 0.53, "th": 0.07, "wheels": [-2.45, -1.55, -0.65, 0.25, 1.15, 2.05], "rw": 0.32,
		"rear": Vector3(-3.15, 0.55, 0.27), "front": Vector3(2.95, 0.72, 0.29), "drive": "front", "ret": [-1.9, -0.2, 1.5], "rr": 0.08,
		"pitch": 0.28, "col": TRK, "wcol": STEEL_D}
	for s: float in [-1.0, 1.0]:
		_track(S, T, a, g, s)
	var Th := _hull(T, a, Vector3(0, 0, 1.0))
	var pt := M.part(S, 1)
	L.bx(pt, Th, -3.3, 3.2, -0.95, 0.95, 0.3, 1.05, L.rp(OLV_D))
	L.bx(pt, Th, -3.4, 3.35, -1.48, 1.48, 1.0, 1.25, L.rp(MLR), Vector3(0.25, 0.05, 0.03))   # fender deck
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Th, -3.2, 3.0, s * 1.47 - 0.03, s * 1.47 + 0.03, 0.7, 1.0, L.rp(MLR))       # short skirt
		M.dpx(pt, Th, Vector3(3.37, s * 1.2, 1.12), WHITE, Vector3(1, 0, 0))
		M.dpx(pt, Th, Vector3(-3.42, s * 1.25, 1.15), RED, Vector3(-1, 0, 0))
	# armoured cab: front and side windows with louvred armour shutters, roof hatches, beacon
	var cb := M.part(S, 1)
	L.bx(cb, Th, 1.55, 3.3, -1.42, 1.42, 1.25, 2.55, L.rp(MLR), Vector3(0.45, 0.0, 0.08))
	L.glass(cb, Th, Vector3(2.92, -1.2, 1.85), Vector3(2.92, 1.2, 1.85), Vector3(2.72, 1.12, 2.35), Vector3(2.72, -1.12, 2.35), Vector3(1, 0, 0.45))
	for i in 3:
		M.dline(cb, Th, Vector3(2.88, -1.2 + 0.8 * (i + 0.5), 1.9), Vector3(2.7, -1.2 + 0.8 * (i + 0.5), 2.34), Color8(48, 52, 40), Vector3(1, 0, 0.45))
	for s: float in [-1.0, 1.0]:
		L.glass(cb, Th, Vector3(1.8, s * 1.43, 1.85), Vector3(2.7, s * 1.43, 1.85), Vector3(2.6, s * 1.41, 2.3), Vector3(1.8, s * 1.41, 2.3), Vector3(0, s, 0))
		_outline(cb, Th, [Vector3(1.65, s * 1.43, 1.3), Vector3(2.75, s * 1.43, 1.3), Vector3(2.75, s * 1.43, 2.4), Vector3(1.65, s * 1.43, 2.4)], OLV_D, Vector3(0, s, 0))
		L.rod(cb, Th, Vector3(2.95, s * 1.5, 1.3), Vector3(2.95, s * 1.5, 1.75), 0.03, L.rp(STEEL), 3)   # grab rail
	_hatch(cb, Th, Vector3(2.15, -0.6, 2.56), 0.24, _f(a, "bay"), MLR)
	_hatch(cb, Th, Vector3(2.15, 0.6, 2.56), 0.24, 0.0, MLR)
	L.cylz(cb, Th, 1.85, 0.0, 2.55, 2.75, 0.1, L.rp(AMBER), 8)                                # beacon
	M.dpx(cb, Th, Vector3(1.85, 0.0, 2.78), HOT if int(_f(a, "t") * 4.0) % 2 == 0 else AMBER, Vector3(0, 0, 1))
	L.rod(cb, Th, Vector3(1.7, 1.25, 2.55), Vector3(1.7, 1.25, 3.25) + Vector3(-0.12, 0.05, 0) * _f(a, "sway"), 0.025, L.rp(DARK), 3)
	if a.has("exh") or _moving(a):
		_puff(cb, Th, Vector3(1.45, 1.35, 2.3), fposmod(_f(a, "exh") + _dist(a) * 0.5, 1.0), 1.1)
	# launcher-loader module
	var fire := _firing(a)
	var el := 0.0
	if fire:   # laid on the target before the ripple, lowered again to travel as the fire cycle ends
		el = 0.35 * clampf(1.0 - (_f(a, "fire") - 0.25) / 0.5, 0.0, 1.0)
	elif _f(a, "elev") > 0.0 and not a.has("ld"):
		el = _f(a, "elev")
	var lm := M.part(S, 2)
	L.cylz(lm, Th, -1.0, 0.0, 1.25, 1.42, 1.15, L.rp(OLV_D), 14)                              # turntable
	var pv := Vector3(-3.2, 0.0, 1.45)
	var Tr := _piv(Th, Vector3(-1.0, 0.0, 1.42), _f(a, "scan") * 0.6)   # the launcher traverses on its turntable
	var Tb := _piv(Tr, pv, 0.0, el)
	L.bx(lm, Tr, -3.3, -2.9, -0.9, 0.9, 1.4, 1.6, L.rp(OLV_D))                                 # elevation trunnion
	L.bx(lm, Tb, -3.3, 1.35, -1.35, 1.35, 1.45, 2.5, L.rp(MLR), Vector3(0.0, 0.0, 0.0))
	for s: float in [-1.0, 1.0]:
		_team(lm, Tb, [Vector3(-3.1, s * 1.36, 1.6), Vector3(1.15, s * 1.36, 1.6), Vector3(1.15, s * 1.36, 2.4), Vector3(-3.1, s * 1.36, 2.4)], Vector3(0, s, 0))
		for i in 4:
			M.dline(lm, Tb, Vector3(-3.0 + 1.0 * i, s * 1.37, 1.5), Vector3(-3.0 + 1.0 * i, s * 1.37, 2.45), OLV_D, Vector3(0, s, 0))
	M.dline(lm, Tb, Vector3(-3.3, 0.0, 2.51), Vector3(1.35, 0.0, 2.51), OLV_D, Vector3(0, 0, 1))   # the two pods
	for s: float in [-1.0, 1.0]:   # pod fronts: six tube caps each
		for i in 3:
			for j in 2:
				var c := Vector3(1.36, s * (0.25 + 0.38 * i), 1.75 + 0.42 * j)
				M.dpoly(lm, Tb, [c + Vector3(0, -0.13, 0), c + Vector3(0, 0, 0.13), c + Vector3(0, 0.13, 0), c + Vector3(0, 0, -0.13)],
					Color8(14, 14, 12) if fire and i == 0 and j == 1 and s > 0.0 else Color8(150, 146, 126), Vector3(1, 0, 0))
	# reload boom, folded along the box top; up with a fresh pod in reload
	var ld := _f(a, "ld")
	var ba := 0.0 if ld <= 0.0 else 0.1 + 0.36 * clampf(ld, 0.0, 1.0)   # the boom climbs steadily as the pod comes up
	var b0 := Vector3(-3.0, 0.0, 2.55)
	var b1 := b0 + Vector3(cos(ba), 0, sin(ba)) * 3.0
	L.beam(lm, Tb, b0, b1, 0.16, 0.16, L.rp(OLV_D))
	L.rod(lm, Tb, b0 + Vector3(0.6, 0.18, 0.0), b0 + Vector3(0.6, 0.18, 0.0).lerp(b1 + Vector3(0, 0.18, 0), 0.4), 0.05, L.rp(STEEL), 4)
	if ld > 0.0:
		var hk := b1 + Vector3(0, 0, -0.1)
		var pz := lerpf(0.1, 1.3, clampf(ld * 1.3, 0.0, 1.0))
		var pc := Vector3(b1.x, 0.0, pz)
		M.dline(lm, Tb, hk, pc + Vector3(0, 0, 0.5), DARK)
		L.bx(lm, Tb, pc.x - 2.0, pc.x + 2.0, -0.55, 0.55, pc.z, pc.z + 0.5, L.rp(OLV_L))
	if _f(a, "flash") > 0.0 or _f(a, "smoke") > 0.0:   # rocket away: motor plume and backblast round the box
		var fl := _f(a, "flash")
		var mt := Vector3(1.4, 0.63, 2.17)
		if fl > 0.0:
			var rp0 := mt + Vector3(0.2 + 0.5 * (1.0 - fl), 0, 0)
			L.cylf(lm, Tb, rp0.x, rp0.x + 0.9, 0.11, rp0.z, L.rp(WHITE), 8, {}, -1.0, rp0.y)
			_flash(lm, Tb, rp0, Vector3(-1, 0, 0), 0.7 * minf(fl, 1.4))
		_smoke(lm, Tb, Vector3(-3.0, 0.0, 1.5), maxf(_f(a, "smoke"), fl * 0.5), 1.0)
		_smoke(lm, Tb, Vector3(1.3, 0.6, 2.0), maxf(_f(a, "smoke"), fl * 0.3), 0.6)
	if _hd(a):   # 2x: pod rivet rows and lifting lugs, cab door hinges and mirrors, the boom's cable, tie-down rings
		for s: float in [-1.0, 1.0]:
			_bolts(lm, Tb, Vector3(-3.2, s * 1.37, 2.45), Vector3(1.25, s * 1.37, 2.45), 14, MLR.lightened(0.2), Vector3(0, s, 0))
			_bolts(lm, Tb, Vector3(-3.2, s * 1.37, 1.52), Vector3(1.25, s * 1.37, 1.52), 14, OLV_D, Vector3(0, s, 0))
			for x: float in [-2.9, 0.9]:
				L.rod(lm, Tb, Vector3(x, s * 1.2, 2.5), Vector3(x, s * 1.2, 2.62), 0.03, L.rp(STEEL_D), 4)
			for z: float in [1.45, 2.25]:
				L.bx(cb, Th, 2.72, 2.8, s * 1.43, s * 1.47, z, z + 0.1, L.rp(STEEL_D))               # door hinges
			L.rod(cb, Th, Vector3(3.0, s * 1.42, 2.2), Vector3(3.15, s * 1.62, 2.3), 0.02, L.rp(DARK), 3)
			L.bx(cb, Th, 3.1, 3.18, s * 1.58, s * 1.72, 2.2, 2.45, L.rp(DARK))                    # mirror
			for x: float in [-2.8, -0.6, 1.8]:
				M.dpx(pt, Th, Vector3(x, s * 1.49, 1.15), STEEL, Vector3(0, s, 0))                  # tie-down rings
		M.dline(lm, Tb, b0 + Vector3(0.2, 0.0, 0.17), b1 + Vector3(0, 0, 0.17), STEEL, Vector3(0, 0, 1))
	_dmg(S, Th, a, [[Vector3(2.4, 1.43, 1.9), Vector3(0, 1, 0), 0.35], [Vector3(-1.0, -1.36, 2.0), Vector3(0, -1, 0), 0.45], [Vector3(3.1, 0.0, 2.2), Vector3(1, 0, 0.5), 0.3]], Vector3(1.4, 1.0, 2.5))


# ------------------------------------------------------------------ g8_b_cargo_carrier
## Tracked cargo carrier after the M548: four road wheels a side with a front sprocket and rear idler, a low armoured
## cab forward with windscreen and door, the exhaust stack beside the cab, an open bed with orange-red stake sides,
## canopy bows and a tarped, roped-down load. Move: the exhaust working, the tarp corner flapping.
static func cargo_carrier(S: Array, T: Dictionary, a := {}) -> void:
	var g := {"hg": 0.8, "w": 0.4, "th": 0.06, "wheels": [-1.05, -0.37, 0.31, 0.99], "rw": 0.21,
		"rear": Vector3(-1.52, 0.33, 0.17), "front": Vector3(1.48, 0.42, 0.19), "drive": "front", "ret": [0.0], "rr": 0.06,
		"pitch": 0.22, "col": TRK, "wcol": Color8(84, 72, 58), "arms": false}
	for s: float in [-1.0, 1.0]:
		_track(S, T, a, g, s)
	var Th := _hull(T, a, Vector3(0, 0, 0.7))
	var pt := M.part(S, 1)
	L.bx(pt, Th, -1.6, 1.6, -0.6, 0.6, 0.2, 0.72, L.rp(TAN_D), Vector3(0.25, 0.05, 0.0))
	L.bx(pt, Th, -1.7, 1.72, -1.05, 1.05, 0.66, 0.8, L.rp(TAN), Vector3(0.12, 0.0, 0.02))      # fender deck
	for s: float in [-1.0, 1.0]:
		M.dline(pt, Th, Vector3(-1.7, s * 1.06, 0.68), Vector3(1.6, s * 1.06, 0.68), TAN_D, Vector3(0, s, 0))
		M.dpx(pt, Th, Vector3(1.73, s * 0.85, 0.74), WHITE, Vector3(1, 0, 0))
	# cab
	var cb := M.part(S, 1)
	L.bx(cb, Th, 0.65, 1.62, -1.0, 1.0, 0.8, 1.52, L.rp(TAN), Vector3(0.3, 0.0, 0.05))
	L.glass(cb, Th, Vector3(1.48, -0.85, 1.15), Vector3(1.48, 0.85, 1.15), Vector3(1.35, 0.82, 1.45), Vector3(1.35, -0.82, 1.45), Vector3(1, 0, 0.5))
	M.dline(cb, Th, Vector3(1.43, 0.0, 1.15), Vector3(1.33, 0.0, 1.45), TAN_D, Vector3(1, 0, 0.5))
	for s: float in [-1.0, 1.0]:
		_outline(cb, Th, [Vector3(0.75, s * 1.01, 0.84), Vector3(1.25, s * 1.01, 0.84), Vector3(1.25, s * 1.01, 1.45), Vector3(0.75, s * 1.01, 1.45)], TAN_D, Vector3(0, s, 0))
		L.glass(cb, Th, Vector3(0.8, s * 1.01, 1.2), Vector3(1.2, s * 1.01, 1.2), Vector3(1.2, s * 0.99, 1.42), Vector3(0.8, s * 0.99, 1.42), Vector3(0, s, 0))
		_team(cb, Th, [Vector3(0.85, s * 1.012, 0.92), Vector3(1.15, s * 1.012, 0.92), Vector3(1.15, s * 1.012, 1.1), Vector3(0.85, s * 1.012, 1.1)], Vector3(0, s, 0))
	_hatch(cb, Th, Vector3(1.0, 0.45, 1.53), 0.18, _f(a, "bay"), TAN)
	# exhaust stack with rain cap
	L.cylz(cb, Th, 0.55, 0.88, 0.8, 1.95, 0.06, L.rp(DARK), 6)
	L.bx(cb, Th, 0.5, 0.6, 0.83, 0.93, 1.95, 1.98, L.rp(STEEL_D))
	if a.has("exh") or _moving(a):
		_puff(cb, Th, Vector3(0.55, 0.88, 1.98), fposmod(_f(a, "exh") + _dist(a), 1.0), 0.9)
	# bed: floor, stake sides, canopy bows, tarped load
	var bd := M.part(S, 2)
	L.bx(bd, Th, -1.7, 0.62, -1.0, 1.0, 0.8, 0.88, L.rp(TAN_D))
	var sc: Array = L.rp(STAKE)
	for s: float in [-1.0, 1.0]:
		for i in 5:
			var x := -1.65 + 0.55 * i
			L.rod(bd, Th, Vector3(x, s * 0.98, 0.88), Vector3(x, s * 0.98, 1.45), 0.035, sc, 4)
		L.rod(bd, Th, Vector3(-1.65, s * 0.98, 1.45), Vector3(0.55, s * 0.98, 1.45), 0.03, sc, 4)
		L.rod(bd, Th, Vector3(-1.65, s * 0.98, 1.15), Vector3(0.55, s * 0.98, 1.15), 0.025, sc, 4)
	L.rod(bd, Th, Vector3(-1.66, -0.98, 1.45), Vector3(-1.66, 0.98, 1.45), 0.03, sc, 4)
	var tp: Array = L.rp(TARP)
	M.loft(bd, Th, [
		[-1.6, PackedVector2Array([Vector2(-0.9, 0.88), Vector2(0.9, 0.88), Vector2(0.75, 1.45), Vector2(0.0, 1.7), Vector2(-0.75, 1.45)])],
		[-0.4, PackedVector2Array([Vector2(-0.92, 0.88), Vector2(0.92, 0.88), Vector2(0.8, 1.5), Vector2(0.0, 1.82), Vector2(-0.8, 1.5)])],
		[0.5, PackedVector2Array([Vector2(-0.88, 0.88), Vector2(0.88, 0.88), Vector2(0.7, 1.35), Vector2(0.0, 1.6), Vector2(-0.7, 1.35)])]], tp)
	for i in 4:   # ropes over the tarp
		var x := -1.4 + 0.6 * i
		var zt := 1.7 + 0.1 * sin(PI * (x + 1.6) / 2.1)
		M.dline(bd, Th, Vector3(x, -0.82, 1.48), Vector3(x, 0.0, zt), Color8(70, 56, 40), Vector3(0, -0.5, 1))
		M.dline(bd, Th, Vector3(x, 0.0, zt), Vector3(x, 0.82, 1.48), Color8(70, 56, 40), Vector3(0, 0.5, 1))
	M.dline(bd, Th, Vector3(-1.55, 0.0, 1.71), Vector3(0.45, 0.0, 1.62), TARP.lightened(0.2), Vector3(0, 0, 1))
	if _moving(a) or a.has("sway"):   # loose tarp corner flapping (in the wind when standing)
		var fl := 0.12 * sin(_dist(a) * 6.0) if _moving(a) else 0.14 * _f(a, "sway")
		M.dpoly(bd, Th, [Vector3(-1.6, 0.9, 1.0), Vector3(-1.6, 0.9, 1.3), Vector3(-1.75 - fl, 0.95, 1.2 + fl)], TARP.darkened(0.2), Vector3(-1, 0.3, 0))
	# whip aerial on the cab's rear corner
	var sw := _f(a, "sway")
	var ab := Vector3(0.7, -0.92, 1.52)
	var am := ab + Vector3(0, 0, 0.4) + Vector3(-0.08, 0.03, 0) * sw
	L.rod(cb, Th, ab, am, 0.022, L.rp(DARK), 3)
	L.rod(cb, Th, am, ab + Vector3(0, 0, 0.8) + Vector3(-0.24, 0.08, 0) * sw, 0.016, L.rp(DARK), 3)
	if _hd(a):   # 2x: tarp folds and grommets, stake bolts, jerrycans on the cab back, wiper, cab seams
		for i in 5:
			var x := -1.5 + 0.45 * i
			M.dline(bd, Th, Vector3(x + 0.1, -0.86, 1.0), Vector3(x, -0.6, 1.55), TARP.darkened(0.18), Vector3(0, -1, 0.5))
			M.dline(bd, Th, Vector3(x + 0.1, 0.86, 1.0), Vector3(x, 0.6, 1.55), TARP.darkened(0.18), Vector3(0, 1, 0.5))
			for s: float in [-1.0, 1.0]:
				M.dpx(bd, Th, Vector3(x, s * 0.9, 0.95), Color8(200, 190, 150), Vector3(0, s, 0))
				M.dpx(bd, Th, Vector3(-1.65 + 0.55 * i, s * 1.0, 1.3), STEEL, Vector3(0, s, 0))
		for j in 2:
			L.bx(cb, Th, 0.52, 0.64, -0.75 + 0.3 * j, -0.5 + 0.3 * j, 0.9, 1.3, L.rp(Color8(86, 92, 58)))   # jerrycans
		M.dline(cb, Th, Vector3(1.47, -0.1, 1.17), Vector3(1.4, -0.5, 1.3), DARK, Vector3(1, 0, 0.5))
		M.dline(cb, Th, Vector3(0.65, -1.01, 1.5), Vector3(1.6, -1.01, 1.5), TAN_D, Vector3(0, -1, 0))
		M.dline(cb, Th, Vector3(0.65, 1.01, 1.5), Vector3(1.6, 1.01, 1.5), TAN_D, Vector3(0, 1, 0))
	_dmg(S, Th, a, [[Vector3(1.0, 1.02, 1.2), Vector3(0, 1, 0), 0.25], [Vector3(-0.6, 0.0, 1.8), Vector3(0, 0, 1), 0.35]], Vector3(0.4, -0.5, 1.5))


# ------------------------------------------------------------------ g71_robot_mule
## Robot mule after the HDT Hunter WOLF: a skid-steered 6x6 with independent trailing-arm suspension, a flat cargo
## deck under a tube frame with crates and the casualty litter (white, red cross: the old ambulance mark), hazard
## striped bumpers, the sensor head with lidar and cameras at the front and a whip aerial. Unload: the tail rail
## down and a crate slid out. Skid steer: in a turn the wheels of one side run faster than the other.
static func robot_mule(S: Array, T: Dictionary, a := {}) -> void:
	var D := _dist(a)
	var r := 0.37
	var tn := _f(a, "turn")
	for x: float in [-1.15, 0.0, 1.15]:
		for s: float in [-1.0, 1.0]:
			var bz := 0.0
			if _moving(a):
				bz = 0.05 * sin(x * 2.1 + D * 2.6 + s * 1.3)
			var spin := -(D * (1.0 - 0.35 * tn * s) + (0.5 * tn * s if not _moving(a) else 0.0)) / r
			_tyre(S, T, a, x, s * 0.98, r, 0.3, 0.0, spin, bz)
			var am := M.part(S, 0)   # trailing arm from the hull to the hub
			L.beam(am, T, Vector3(x + 0.35, s * 0.72, 0.62), Vector3(x, s * 0.8, r + bz), 0.1, 0.12, L.rp(STEEL_D))
	var Th := _hull(T, a, Vector3(0, 0, 0.8))
	var pt := M.part(S, 1)
	L.bx(pt, Th, -1.65, 1.65, -0.78, 0.78, 0.42, 0.98, L.rp(MUL), Vector3(0.25, 0.15, 0.04))
	L.bx(pt, Th, -1.6, 1.45, -0.72, 0.72, 0.98, 1.04, L.rp(MUL_L))                            # deck plate
	for s: float in [-1.0, 1.0]:
		_team(pt, Th, [Vector3(-1.1, s * 0.79, 0.72), Vector3(-0.2, s * 0.79, 0.72), Vector3(-0.2, s * 0.79, 0.85), Vector3(-1.1, s * 0.79, 0.85)], Vector3(0, s, 0))
		_bolts(pt, Th, Vector3(-1.5, s * 0.79, 0.93), Vector3(1.4, s * 0.79, 0.93), 10, MUL_L.lightened(0.2), Vector3(0, s, 0))
		M.dpx(pt, Th, Vector3(1.67, s * 0.55, 0.85), WHITE, Vector3(1, 0, 0))
		M.dpx(pt, Th, Vector3(-1.67, s * 0.55, 0.85), RED, Vector3(-1, 0, 0))
	for e: Array in [[1.66, 1.0], [-1.66, -1.0]]:   # hazard-striped bumpers
		var x: float = e[0]
		for i in 6:
			M.dpoly(pt, Th, [Vector3(x, -0.72 + 0.24 * i, 0.5), Vector3(x, -0.6 + 0.24 * i, 0.5), Vector3(x, -0.48 + 0.24 * i, 0.68), Vector3(x, -0.6 + 0.24 * i, 0.68)],
				HAZ, Vector3(e[1], 0, 0))
	for i in 5:
		M.dline(pt, Th, Vector3(-1.5 + 0.7 * i, -0.72, 1.045), Vector3(-1.5 + 0.7 * i, 0.72, 1.045), MUL, Vector3(0, 0, 1))
	# cargo frame and load
	var cg := M.part(S, 2)
	for c: Vector3 in [Vector3(-1.55, -0.7, 0), Vector3(-1.55, 0.7, 0), Vector3(0.75, -0.7, 0), Vector3(0.75, 0.7, 0)]:
		L.rod(cg, Th, Vector3(c.x, c.y, 1.04), Vector3(c.x, c.y, 1.6), 0.035, L.rp(STEEL_D), 4)
	for s: float in [-1.0, 1.0]:
		L.rod(cg, Th, Vector3(-1.55, s * 0.7, 1.6), Vector3(0.75, s * 0.7, 1.6), 0.03, L.rp(STEEL_D), 4)
	var bay := _f(a, "bay")
	L.rod(cg, Th, Vector3(0.75, -0.7, 1.6), Vector3(0.75, 0.7, 1.6), 0.03, L.rp(STEEL_D), 4)
	var ta := bay * PI * 0.5   # tail rail hinged at the deck edge
	L.rod(cg, Th, Vector3(-1.55, -0.7, 1.04) + Vector3(-sin(ta), 0, cos(ta)) * 0.56, Vector3(-1.55, 0.7, 1.04) + Vector3(-sin(ta), 0, cos(ta)) * 0.56, 0.03, L.rp(STEEL_D), 4)
	var cx := -0.7 - 0.9 * bay
	L.bx(cg, Th, cx - 0.5, cx + 0.4, -0.65, 0.05, 1.04, 1.5, L.rp(WOOD))                       # crate
	M.dline(cg, Th, Vector3(cx - 0.5, -0.66, 1.27), Vector3(cx + 0.4, -0.66, 1.27), WOOD.darkened(0.3), Vector3(0, -1, 0))
	M.dline(cg, Th, Vector3(cx - 0.05, -0.66, 1.04), Vector3(cx - 0.05, -0.66, 1.5), WOOD.darkened(0.3), Vector3(0, -1, 0))
	L.bx(cg, Th, -1.45, -0.55, 0.12, 0.65, 1.04, 1.36, L.rp(Color8(92, 98, 62)))             # ammunition cans
	M.dline(cg, Th, Vector3(-1.45, 0.66, 1.25), Vector3(-0.55, 0.66, 1.25), HAZ, Vector3(0, 1, 0))
	L.bx(cg, Th, -0.4, 0.7, 0.1, 0.66, 1.04, 1.3, L.rp(WHITE))                                  # casualty litter case
	for c: Array in [[Vector3(0.15, 0.38, 1.31), Vector3(0, 0, 1)], [Vector3(0.15, 0.67, 1.17), Vector3(0, 1, 0)]]:
		var p: Vector3 = c[0]
		var n: Vector3 = c[1]
		var u := Vector3(0.14, 0, 0)
		var v := Vector3(0, 0.14, 0) if n.z > 0.5 else Vector3(0, 0, 0.1)
		M.dpoly(cg, Th, [p - u * 0.35 - v, p + u * 0.35 - v, p + u * 0.35 + v, p - u * 0.35 + v], RED, n)
		M.dpoly(cg, Th, [p - u - v * 0.35, p + u - v * 0.35, p + u + v * 0.35, p - u + v * 0.35], RED, n)
	# sensor head: lidar puck, stereo cameras, look round with scan
	var sh := M.part(S, 2)
	L.bx(sh, Th, 1.1, 1.5, -0.3, 0.3, 1.04, 1.2, L.rp(MUL_L))
	var Ts := _piv(Th, Vector3(1.3, 0.0, 1.2), _f(a, "scan") * 1.2)
	L.bx(sh, Ts, 1.12, 1.48, -0.26, 0.26, 1.2, 1.42, L.rp(MUL))
	for s: float in [-1.0, 1.0]:
		M.dpx(sh, Ts, Vector3(1.49, s * 0.15, 1.32), LENS, Vector3(1, 0, 0))
	L.cylz(sh, Ts, 1.3, 0.0, 1.42, 1.56, 0.12, L.rp(DARK), 10)
	M.dline(sh, Ts, Vector3(1.42, -0.04, 1.5), Vector3(1.42, 0.04, 1.5), CYAN, Vector3(1, 0, 0))
	var sw := _f(a, "sway") + (0.6 * sin(D * 4.0) if _moving(a) else 0.0)
	var b := Vector3(-1.5, -0.62, 1.04)
	var top := Vector3(-1.5, -0.62, 2.7)
	var mid := b.lerp(top, 0.5) + Vector3(-0.12, 0.05, 0) * sw
	var tip := top + Vector3(-0.35, 0.12, -0.04 * absf(sw)) * sw
	L.rod(sh, Th, b, mid, 0.022, L.rp(DARK), 3)
	L.rod(sh, Th, mid, tip, 0.018, L.rp(DARK), 3)
	if _hd(a):   # 2x: ratchet straps over the load, crate stencil, lidar ring, hull access panels and grab handles
		for x: float in [-1.0, 0.2]:
			M.dline(cg, Th, Vector3(x, -0.72, 1.05), Vector3(x, -0.72, 1.52), HAZ.darkened(0.3), Vector3(0, -1, 0))
			M.dline(cg, Th, Vector3(x, -0.72, 1.52), Vector3(x, 0.72, 1.52), HAZ.darkened(0.3), Vector3(0, 0, 1))
		M.dline(cg, Th, Vector3(cx - 0.4, -0.66, 1.38), Vector3(cx - 0.1, -0.66, 1.38), Color8(40, 36, 28), Vector3(0, -1, 0))
		L.ring(sh, Ts, 1.3, 1.49, 0.125, STEEL_D, 10)
		for s: float in [-1.0, 1.0]:
			_outline(pt, Th, [Vector3(0.2, s * 0.79, 0.5), Vector3(1.2, s * 0.79, 0.5), Vector3(1.2, s * 0.79, 0.9), Vector3(0.2, s * 0.79, 0.9)], DARK, Vector3(0, s, 0))
			L.rod(pt, Th, Vector3(1.4, s * 0.8, 0.95), Vector3(1.4, s * 0.8, 1.1), 0.025, L.rp(STEEL), 3)
	_dmg(S, Th, a, [[Vector3(0.6, 0.79, 0.7), Vector3(0, 1, 0), 0.3], [Vector3(-1.0, -0.3, 1.5), Vector3(0, 0, 1), 0.35]], Vector3(-1.2, 0.3, 1.1))


# ------------------------------------------------------------------ x_captured_tank
## Captured tank: a T-72B taken by the Shadow Coalition (drawn at 0.6 scale, see scale_note): sand hull with the
## six large road wheels, rear sprocket and three return rollers, the cast dome turret repainted grey, Kontakt ERA
## bricks on the turret front and glacis, rear fuel drums, a log and track links strapped on, sandbags, a welded
## slat cage over the turret bustle. Fire: the 125 mm recoils 0.3 m, blast, dust. Unload: the hatches open.
## Scale, shift behind the origin, turret train and gun elevation at rest (scale_note; UNITS muzzle follows them).
const CAP_K := 0.63
const CAP_SH := -0.25
const CAP_PSI := 0.32
const CAP_EL := 0.3


static func captured_tank(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(_t72, S, M.sub(T, Vector3(CAP_SH, 0, 0)), a, CAP_K)   # hull and trained gun even in the cell (scale_note)


static func _t72(S: Array, T: Dictionary, a: Dictionary) -> void:
	var g := {"hg": 1.42, "w": 0.58, "th": 0.08, "wheels": [-2.6, -1.6, -0.6, 0.4, 1.4, 2.4], "rw": 0.39,
		"rear": Vector3(-3.35, 0.72, 0.33), "front": Vector3(3.15, 0.6, 0.31), "drive": "rear", "ret": [-1.6, 0.2, 1.9], "rr": 0.1,
		"pitch": 0.34, "col": Color8(48, 46, 40), "wcol": SAND_D, "arms": false}
	for s: float in [-1.0, 1.0]:
		_track(S, T, a, g, s)
	var Th := _hull(T, a, Vector3(0, 0, 1.0))
	var pt := M.part(S, 1)
	var sd: Array = L.rp(SAND)
	L.bx(pt, Th, -3.45, 3.0, -1.12, 1.12, 0.4, 1.12, L.rp(SAND_D))
	L.bx(pt, Th, -3.5, 3.5, -1.72, 1.72, 1.0, 1.18, sd, Vector3(0.1, 0.05, 0.02))              # fenders
	L.bx(pt, Th, 1.9, 3.5, -1.12, 1.12, 0.5, 1.45, sd, Vector3(1.4, 0.0, 0.02))                # glacis
	L.bx(pt, Th, -3.45, 1.9, -1.12, 1.12, 1.12, 1.45, sd)                                     # hull roof
	for i in 3:   # ERA on the glacis
		for j in 4:
			var x := 2.1 + 0.4 * i
			M.dpoly(pt, Th, [Vector3(x, -1.0 + 0.5 * j, 1.43 - 0.27 * i), Vector3(x, -0.6 + 0.5 * j, 1.43 - 0.27 * i), Vector3(x + 0.35, -0.6 + 0.5 * j, 1.37 - 0.27 * i - 0.2), Vector3(x + 0.35, -1.0 + 0.5 * j, 1.37 - 0.27 * i - 0.2)],
				SAND.lightened(0.1) if (i + j) % 2 == 0 else SAND_D, Vector3(0.6, 0, 1))
	M.dline(pt, Th, Vector3(3.45, -1.1, 0.55), Vector3(3.45, 1.1, 0.55), Color8(60, 56, 44), Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, Th, Vector3(3.2, s * 0.9, 1.3), WHITE, Vector3(1, 0, 0.6))
		for i in 3:   # fender stowage boxes, one replaced with an olive box
			L.bx(pt, Th, -2.6 + 1.3 * i, -1.7 + 1.3 * i, s * 1.25, s * 1.7, 1.18, 1.5, L.rp(SAND if (i + int(s > 0.0)) % 3 else OLV))
			M.dline(pt, Th, Vector3(-2.6 + 1.3 * i, s * 1.71, 1.38), Vector3(-1.7 + 1.3 * i, s * 1.71, 1.38), SAND_D, Vector3(0, s, 0))
		L.cylf(pt, Th, -3.45, -2.95, 0.28, 1.73, L.rp(Color8(80, 82, 60)), 10, {}, -1.0, s * 0.72)   # fuel drum on the rear deck
		L.ring(pt, Th, -3.2, 1.73, 0.29, Color8(56, 58, 42), 10, s * 0.72)
		M.dpx(pt, Th, Vector3(-3.46, s * 0.72, 1.85), Color8(150, 150, 130), Vector3(-1, 0, 0))   # drum bung
	_team(pt, Th, [Vector3(2.0, 1.73, 1.03), Vector3(2.6, 1.73, 1.03), Vector3(2.6, 1.73, 1.16), Vector3(2.0, 1.73, 1.16)], Vector3(0, 1, 0))
	_team(pt, Th, [Vector3(2.0, -1.73, 1.03), Vector3(2.6, -1.73, 1.03), Vector3(2.6, -1.73, 1.16), Vector3(2.0, -1.73, 1.16)], Vector3(0, -1, 0))
	L.cylr(pt, Th, -2.7, 1.6, -1.15, 1.15, 0.14, L.rp(WOOD), 7)                               # unditching log
	for i in 5:   # sandbags on the front fenders
		L.bx(pt, Th, 2.9, 3.35, -1.6 + 0.3 * i, -1.32 + 0.3 * i, 1.18, 1.36, L.rp(Color8(150, 136, 104)), Vector3(0.05, 0.05, 0.05))
	for i in 6:
		M.dline(pt, Th, Vector3(-3.3, -1.0 + 0.4 * i, 1.46), Vector3(-2.0, -1.0 + 0.4 * i, 1.46), SAND_D, Vector3(0, 0, 1))
	_hatch(pt, Th, Vector3(2.0, 0.0, 1.46), 0.22, _f(a, "bay"), SAND)
	if a.has("exh") or _moving(a):
		_puff(pt, Th, Vector3(-1.0, 1.75, 1.2), fposmod(_f(a, "exh") + _dist(a) * 0.5, 1.0), 1.3)
	# turret: cast dome on a ring, grey; ERA horseshoe; gun
	var tu := M.part(S, 2)
	var tz := 1.45
	var Tt := _piv(Th, Vector3(-0.2, 0, tz), CAP_PSI + _f(a, "scan"))   # trained off the bow; looks round in idle
	var ld := _f(a, "ld")
	# reload: the gun goes to the autoloader's loading elevation and comes back as the round is rammed
	var Tg := _piv(Tt, Vector3(1.25, 0, tz + 0.42), 0.0, CAP_EL - (_f(a, "elev") * 0.5 if ld > 0.0 else 0.0))
	var secs: Array = []
	for e: Array in [[-1.5, 0.65, 0.35], [-1.1, 1.05, 0.55], [-0.2, 1.3, 0.72], [0.8, 1.15, 0.6], [1.3, 0.75, 0.42]]:
		var pts := PackedVector2Array()
		for i in 10:
			var t := PI * float(i) / 9.0
			pts.append(Vector2(cos(t) * float(e[1]), tz + sin(t) * float(e[2])))
		secs.append([e[0], pts])
	M.loft(tu, Tt, secs, L.rp(TGREY))
	for s: float in [-1.0, 1.0]:   # Kontakt-1 bricks in a horseshoe round the turret front
		for i in 4:
			var t := 0.25 + 0.3 * i
			var c := Vector3(0.6 + 0.45 * cos(t + PI * 0.15), s * (0.55 + 0.5 * sin(t)), tz + 0.62)
			L.bx(tu, Tt, c.x - 0.18, c.x + 0.18, c.y - 0.15, c.y + 0.15, c.z - 0.02, c.z + 0.1, L.rp(Color8(110, 104, 84)))
	var rec := _f(a, "rec")
	var m := _barrel(tu, Tg, a, Vector3(1.25, 0.0, tz + 0.42), 4.55, 0.1, 0.5, Color8(78, 80, 74))
	L.cylf(tu, Tg, 2.2 - rec * 0.5, 2.9 - rec * 0.5, 0.16, tz + 0.42, L.rp(Color8(72, 74, 68)), 8)   # thermal sleeve / evacuator
	if rec > 0.0:   # the bright recoiling tube shows behind the mantlet as the gun runs back
		L.cylf(tu, Tg, 1.45 - rec * 0.5, 1.5, 0.11, tz + 0.42, L.rp(STEEL.lightened(0.2)), 8)
	L.cylf(tu, Tg, 1.05, 1.45, 0.3, tz + 0.42, L.rp(TGREY.darkened(0.15)), 10)                # mantlet
	_flash(tu, Tg, m + Vector3(0.05, 0, 0), Vector3(1, 0, 0), minf(_f(a, "flash"), 1.4) * 0.34)
	_smoke(tu, Tg, m + Vector3(-0.3, 0, 0), _f(a, "smoke"), 1.0)
	if _f(a, "flash") > 0.0 or _f(a, "smoke") > 0.0:   # muzzle blast lifts dust off the ground ahead
		var k := maxf(_f(a, "flash"), _f(a, "smoke"))
		L.cylz(tu, Th, 3.4, 0.0, 0.0, 0.1 + 0.1 * k, 0.25 + 0.15 * k, L.rp(Color8(150, 138, 108)), 8, {"edge": false}, 0.3 + 0.2 * k)
	_hatch(tu, Tt, Vector3(-0.3, 0.55, tz + 0.7), 0.24, _f(a, "bay"), TGREY)                   # commander
	_hatch(tu, Tt, Vector3(-0.3, -0.55, tz + 0.7), 0.22, maxf(_f(a, "bay") * 0.8, 1.0 if ld > 0.0 else 0.0), TGREY)   # gunner
	if ld > 0.0:   # reload: a 125 mm round (projectile and charge) passed down through the gunner's hatch
		var u := clampf(ld, 0.0, 1.0)
		var c := Vector3(-0.3, -0.55, tz + 0.7 + 1.6 * (1.0 - u))
		L.rod(tu, Tt, c + Vector3(-0.35, -0.1, 0.55), c + Vector3(0.1, 0.05, -0.2), 0.07, L.rp(Color8(150, 128, 70)), 6)
		L.rod(tu, Tt, c + Vector3(0.1, 0.05, -0.2), c + Vector3(0.25, 0.1, -0.45), 0.06, L.rp(Color8(60, 64, 56)), 6)
	L.cylz(tu, Tt, 0.1, 0.55, tz + 0.7, tz + 0.82, 0.12, L.rp(DARK), 6)                        # IR light / sight
	M.dpx(tu, Tt, Vector3(0.24, 0.55, tz + 0.77), GLASS, Vector3(1, 0, 0))
	L.rod(tu, Tt, Vector3(-0.3, 0.55, tz + 0.76), Vector3(0.1, 0.55, tz + 0.95), 0.04, L.rp(DARK), 3)   # NSV mount
	L.cylf(tu, Tt, 0.0, 0.9, 0.035, tz + 0.95, L.rp(DARK), 5, {}, -1.0, 0.55)
	var sg: Array = L.rp(Color8(64, 60, 48))   # welded slat cage over the bustle
	for i in 5:
		var y := -1.0 + 0.5 * i
		L.rod(tu, Tt, Vector3(-1.55, y, tz + 0.1), Vector3(-1.55, y, tz + 0.8), 0.025, sg, 3)
	L.rod(tu, Tt, Vector3(-1.55, -1.05, tz + 0.8), Vector3(-1.55, 1.05, tz + 0.8), 0.025, sg, 3)
	L.rod(tu, Tt, Vector3(-1.55, -1.05, tz + 0.45), Vector3(-1.55, 1.05, tz + 0.45), 0.025, sg, 3)
	L.rod(tu, Tt, Vector3(-1.0, -0.9, tz + 0.65), Vector3(-1.0, -0.9, tz + 1.8) + Vector3(-0.12, 0.05, 0) * _f(a, "sway"), 0.03, L.rp(DARK), 3)
	M.dpoly(tu, Tt, [Vector3(-1.0, -0.9, tz + 1.8), Vector3(-1.0, -0.9, tz + 1.6), Vector3(-1.3, -0.9, tz + 1.7)], Color8(40, 40, 40), Vector3(0, -1, 0))   # pennant
	if _hd(a):   # 2x: ERA brick bolts, rubber side-skirt flap seams, the snorkel tube on the turret rear, tow cables, spare links
		for s: float in [-1.0, 1.0]:
			for i in 4:
				var t := 0.25 + 0.3 * i
				M.dpx(tu, Tt, Vector3(0.6 + 0.45 * cos(t + PI * 0.15), s * (0.55 + 0.5 * sin(t)), tz + 0.73), Color8(60, 58, 46), Vector3(0, 0, 1))
			for i in 6:
				M.dline(pt, Th, Vector3(-3.0 + 1.05 * i, s * 1.73, 0.9), Vector3(-3.0 + 1.05 * i, s * 1.73, 1.17), SAND_D.darkened(0.3), Vector3(0, s, 0))
			_cable(pt, Th, Vector3(-2.9, s * 1.73, 1.12), Vector3(1.8, s * 1.73, 1.12), 0.07, Vector3(0, s, 0))
		L.cylf(tu, Tt, -1.45, 0.2, 0.09, tz + 0.55, L.rp(Color8(80, 82, 60)), 8, {}, -1.0, 0.95)   # snorkel tube
		for i in 3:
			L.bx(pt, Th, 2.0 + 0.4 * i, 2.35 + 0.4 * i, 0.7, 1.05, 1.42 - 0.27 * i, 1.47 - 0.27 * i, L.rp(Color8(48, 46, 40)))
	_dmg(S, Th, a, [[Vector3(-0.1, 1.15, tz + 0.4), Vector3(0, 1, 0.3), 0.45], [Vector3(1.2, -1.73, 1.1), Vector3(0, -1, 0), 0.4], [Vector3(-2.6, 0.2, 1.46), Vector3(0, 0, 1), 0.45]], Vector3(-2.6, 0.0, 1.5))


# ------------------------------------------------------------------ x_refit_ifv
## Refit IFV: a BMP-2 rebuilt by the Shadow Coalition (drawn at 0.74 scale): the ribbed wedge bow, low hull, six
## road wheels, front sprocket, rear idler and three return rollers, the two-man turret with the long thin 30 mm
## 2A42 and its smoke dischargers, the ATGM rail replaced by a sensor pod with cyan optics, newer grey replacement
## plates, roof hatches and the rear door-tanks. Unload: the rear doors and roof hatches open.
const IFV_K := 0.75
const IFV_SH := 0.0
const IFV_PSI := 0.35
const IFV_EL := 0.12


static func refit_ifv(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(_bmp, S, M.sub(T, Vector3(IFV_SH, 0, 0)), a, IFV_K)   # see scale_note


static func _bmp(S: Array, T: Dictionary, a: Dictionary) -> void:
	var g := {"hg": 1.3, "w": 0.5, "th": 0.07, "wheels": [-2.55, -1.7, -0.85, 0.0, 0.85, 1.7], "rw": 0.34,
		"rear": Vector3(-3.15, 0.55, 0.28), "front": Vector3(2.65, 0.72, 0.28), "drive": "front", "ret": [-1.3, 0.4, 1.9], "rr": 0.08,
		"pitch": 0.3, "col": Color8(38, 40, 40), "wcol": IFV_D, "arms": false}
	for s: float in [-1.0, 1.0]:
		_track(S, T, a, g, s)
	var Th := _hull(T, a, Vector3(0, 0, 0.9))
	var pt := M.part(S, 1)
	var hr: Array = L.rp(IFV)
	L.bx(pt, Th, -3.3, 2.3, -1.05, 1.05, 0.35, 1.0, L.rp(IFV_D))
	L.bx(pt, Th, -3.35, 2.0, -1.57, 1.57, 0.95, 1.6, hr, Vector3(0.0, 0.1, 0.15))             # hull and fender boxes
	L.bx(pt, Th, 2.0, 3.6, -1.4, 1.4, 0.45, 1.6, hr, Vector3(1.55, 0.0, 0.12))                 # wedge bow
	for i in 5:   # the trim vane ribs on the bow
		var x := 2.15 + 0.28 * i
		M.dline(pt, Th, Vector3(x, -1.3, 1.6 - 0.38 * (x - 2.0) * 1.6), Vector3(x, 1.3, 1.6 - 0.38 * (x - 2.0) * 1.6), IFV_D, Vector3(0.7, 0, 1))
	M.dpoly(pt, Th, [Vector3(-0.6, 0.4, 1.61), Vector3(1.0, 0.4, 1.61), Vector3(1.0, 1.45, 1.61), Vector3(-0.6, 1.45, 1.61)], IFV_P, Vector3(0, 0, 1))   # replacement plate
	_bolts(pt, Th, Vector3(-0.6, 0.42, 1.62), Vector3(1.0, 0.42, 1.62), 8, Color8(140, 146, 140), Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		for i in 4:   # firing ports along the troop compartment
			M.dpx(pt, Th, Vector3(-2.6 + 0.6 * i, s * 1.58, 1.35), DARK, Vector3(0, s, 0))
		M.dpx(pt, Th, Vector3(3.0, s * 1.05, 1.05), WHITE, Vector3(1, 0, 0.6))
		_team(pt, Th, [Vector3(1.3, s * 1.58, 1.0), Vector3(1.9, s * 1.58, 1.0), Vector3(1.9, s * 1.58, 1.18), Vector3(1.3, s * 1.58, 1.18)], Vector3(0, s, 0))
	var bay := _f(a, "bay")
	for s: float in [-1.0, 1.0]:   # roof hatches over the troop compartment
		_hatch(pt, Th, Vector3(-1.6, s * 0.55, 1.61), 0.22, bay, IFV)
	_hatch(pt, Th, Vector3(1.6, -0.75, 1.61), 0.2, 0.0, IFV)                                    # driver
	for s: float in [-1.0, 1.0]:   # rear door-tanks, hinged at the outer edge
		var y0 := s * 1.0
		var da := bay * PI * 0.95   # the door-tanks swing right round to the hull sides
		var e := Vector3(-sin(da), -s * cos(da), 0) * 0.85
		M.prism(pt, Th, [Vector3(-3.36, y0, 0.5), Vector3(-3.36, y0, 1.25), Vector3(-3.36, y0, 1.25) + e, Vector3(-3.36, y0, 0.5) + e], Vector3(-0.1, 0, 0), L.rp(IFV))
		if bay > 0.0:
			M.dpoly(pt, Th, [Vector3(-3.37, -0.9, 0.5), Vector3(-3.37, 0.9, 0.5), Vector3(-3.37, 0.9, 1.25), Vector3(-3.37, -0.9, 1.25)], Color8(12, 12, 12), Vector3(-1, 0, 0))
	if a.has("exh") or _moving(a):
		_puff(pt, Th, Vector3(1.0, 1.58, 1.4), fposmod(_f(a, "exh") + _dist(a) * 0.5, 1.0), 1.1)
	# turret
	var tu := M.part(S, 2)
	var tz := 1.6
	var Tt := _piv(Th, Vector3(0.25, 0, tz), IFV_PSI + _f(a, "scan"))   # trained off the bow; looks round in idle
	var ld := _f(a, "ld")
	var Tg := _piv(Tt, Vector3(1.0, 0, tz + 0.3), 0.0, IFV_EL + (_f(a, "elev") * 0.3 if ld > 0.0 else 0.0))   # gun up to clear the box
	L.cylz(tu, Tt, 0.25, 0.0, tz, tz + 0.55, 0.95, L.rp(IFV), 12, {}, 0.7)
	L.bx(tu, Tt, -0.75, -0.3, -0.45, 0.45, tz + 0.1, tz + 0.45, L.rp(IFV_D))                   # turret bustle
	for s: float in [-1.0, 1.0]:   # smoke dischargers
		for i in 3:
			L.cylf(tu, Tt, 0.4, 0.6, 0.05, tz + 0.25 + 0.1 * i, L.rp(DARK), 5, {}, -1.0, s * 0.85)
	_hatch(tu, Tt, Vector3(0.1, -0.35, tz + 0.56), 0.2, maxf(bay, 1.0 if ld > 0.0 else 0.0), IFV)
	if ld > 0.0:   # reload: a 30 mm belt box handed up and in through the commander's hatch
		var u := clampf(ld, 0.0, 1.0)   # handed up from outside, then lowered in: one steady motion
		var c := Vector3(-0.1 + 0.2 * u, -1.25 + 0.4 * u, tz + 1.05 - 0.4 * u)
		L.bx(tu, Tt, c.x - 0.3, c.x + 0.3, c.y - 0.2, c.y + 0.2, c.z, c.z + 0.3, L.rp(Color8(92, 98, 62)))
		M.dline(tu, Tt, Vector3(c.x - 0.3, c.y - 0.21, c.z + 0.2), Vector3(c.x + 0.3, c.y - 0.21, c.z + 0.2), Color8(168, 138, 70), Vector3(0, -1, 0))
		for i in 5:
			var q := Vector3(c.x + 0.2, c.y + 0.2, c.z + 0.25).lerp(Vector3(0.6, 0.0, tz + 0.5), float(i) / 4.0)
			M.dline(tu, Tt, q + Vector3(-0.04, -0.05, 0), q + Vector3(0.04, 0.05, 0), Color8(196, 160, 80), Vector3(0, 0, 1))
	_hatch(tu, Tt, Vector3(0.1, 0.38, tz + 0.56), 0.2, 0.0, IFV)
	L.bx(tu, Tg, 0.75, 1.2, -0.25, 0.25, tz + 0.12, tz + 0.48, L.rp(IFV_D))                    # gun mantlet
	var m := _barrel(tu, Tg, a, Vector3(1.2, 0.0, tz + 0.3), 2.85, 0.055, 0.22, DARK, 0.18)
	L.cylf(tu, Tg, 1.2 - _f(a, "rec") * 0.22, 1.9 - _f(a, "rec") * 0.22, 0.08, tz + 0.3, L.rp(IFV_D), 8)   # recoil jacket
	_flash(tu, Tg, m + Vector3(0.04, 0, 0), Vector3(1, 0, 0), _f(a, "flash") * 0.35)
	_smoke(tu, Tg, m + Vector3(0.05, 0, 0), _f(a, "smoke"), 0.6)
	if _f(a, "rec") > 0.0:   # spent cases out of the turret side
		for i in 2:
			M.dpx(tu, Tt, Vector3(0.5 - 0.2 * i, 0.95 + 0.15 * i, tz + 0.4 + 0.12 * i), HOT, Vector3(0, 1, 0))
	# sensor pod in place of the ATGM rail
	L.bx(tu, Tt, -0.15, 0.45, 0.55, 0.95, tz + 0.55, tz + 0.85, L.rp(IFV_P))
	M.dpoly(tu, Tt, [Vector3(0.46, 0.62, tz + 0.62), Vector3(0.46, 0.88, tz + 0.62), Vector3(0.46, 0.88, tz + 0.79), Vector3(0.46, 0.62, tz + 0.79)], GLASS, Vector3(1, 0, 0))
	M.dpx(tu, Tt, Vector3(0.47, 0.72, tz + 0.7), CYAN, Vector3(1, 0, 0))
	M.dpx(tu, Tt, Vector3(0.47, 0.82, tz + 0.7), CYAN, Vector3(1, 0, 0))
	L.rod(tu, Tt, Vector3(-0.5, -0.5, tz + 0.5), Vector3(-0.5, -0.5, tz + 1.5) + Vector3(-0.12, 0.05, 0) * _f(a, "sway"), 0.025, L.rp(DARK), 3)
	if _hd(a):   # 2x: driver's periscopes, hull weld seams, tow cable, spare track links on the bow, turret ring bolts
		for i in 3:
			M.dpx(pt, Th, Vector3(1.85, -1.05 + 0.15 * i, 1.62), GLASS, Vector3(0.6, 0, 1))
		for s: float in [-1.0, 1.0]:
			M.dline(pt, Th, Vector3(-3.3, s * 1.58, 1.58), Vector3(2.0, s * 1.58, 1.58), IFV_D, Vector3(0, s, 0))
			_cable(pt, Th, Vector3(-3.0, s * 1.59, 1.5), Vector3(1.0, s * 1.59, 1.5), 0.06, Vector3(0, s, 0))
		for i in 3:
			L.bx(pt, Th, 2.3 + 0.25 * i, 2.5 + 0.25 * i, 0.3, 1.1, 1.52 - 0.3 * i, 1.56 - 0.3 * i, L.rp(Color8(38, 40, 40)))
		_bolts(tu, Tt, Vector3(-0.7, -0.95, tz + 0.02), Vector3(1.2, -0.95, tz + 0.02), 9, IFV_P, Vector3(0, -1, 0))
	_dmg(S, Th, a, [[Vector3(-1.2, 1.58, 1.3), Vector3(0, 1, 0), 0.45], [Vector3(2.8, -0.5, 1.15), Vector3(0.7, 0, 1), 0.4], [Vector3(-2.5, 0.0, 1.61), Vector3(0, 0, 1), 0.4]], Vector3(1.0, 0.9, 1.6))
