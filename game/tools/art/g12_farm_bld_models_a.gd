extends RefCounted
## G12 farms (farm12ga, 2026-12-07): game models for the Human A Field Farm (a_field_farm) and Greenhouse
## (a_greenhouse), built from the approved design models (tools/art/g12_farm_models_a.gd, sheet
## docs/g12/contact/farm/farm_human_a_1.png). Generator: tools/art/g12_farm_bld_a.gd. View:
## presentation/view/farm12_view_a.gd. Metres, f forward, r right, z up, centred on the plot.
## Field Farm: the fixed scene is the yard (reefer cold store, implement shed, hose reel, weather station) and the bare
## field; the crop is drawn as six bands (three tractor passes, each split at r = 0) per crop stage. The tractor drives
## three passes with the transplanter (planting) or the harvest trailer (harvest); a full bin goes to the cold store
## on the front loader forks; the rain gun cart is wound in along the lane (watering).
## Greenhouse: the working scene is the glasshouse with its roof glass and near glass walls left off (the sheet's
## see-through view), one scene per crop stage (the tomato rows stand in it); two pipe-rail trolleys run the paths,
## the runner pushes the crate cart out to the pallet, the packer stacks it.
##   build(id, S, T, {"part": ...}): full (the closed building), static (the working scene; greenhouse "st" stage) and
##   the moving parts. Checks: clear(id) (nothing moving passes through the scene or the other moving parts of that
##   job), motion(id) (frame steps).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const W = preload("res://tools/art/g12_wood_models.gd")
const D = preload("res://tools/art/g12_farm_models_a.gd")

const LIST := [["a_field_farm", 5, "a", "field"], ["a_greenhouse", 3, "a", "glass"]]
const OBJ := 9
const JF := 12                # frames of one worker job loop
const NQ := 40                # tractor frames along the three passes (planting and harvest)
const NL := 32                # bin trip out (sim mv): drive from the trailer to the stack 0..NL-3, set down NL-2..NL-1
const NB := 30                # bin trip back (first part of the next bin's harvest time): reverse to the trailer hitch
const NR := 6                 # riders' work loop frames (planter riders, packer, trolley riders), from their slot phase
const LANE_E := 0.6           # bin trip: axle f where the approach curve meets the straight lane to the stack
const NG := 16                # rain gun cart frames along the lane (wound in)
const NFILL := 5              # bin / crate fill pictures: 0 empty .. 4 full
const FSMAX := 6              # full bins on the cold store stack (defs smax 6: three places, two high)
const GSMAX := 8              # crates on the greenhouse pallet (defs smax 8: two layers of 4)
const NT := 20                # trolley frames along its path
const NC := 16                # crate cart trip: out 0..7, back 8..15
const BANDS := 6              # field crop bands: pass b = band / 2, half h = band % 2 (0: r < 0)
const CROP_N := 5             # crop pictures: 0 seedling, 1 young, 2 growing, 3 ripe, 4 cut stubble
const FIELD_JOBS := [["plant", "hoe", "cut"], ["hoe", "cut"], ["carry", "hoe"], ["hoe", "cut"], ["store"],
	["carry", "hoe", "cut"], ["carry", "hoe", "cut"], ["carry", "hoe", "cut"]]   # on-foot jobs per slot
const GH_JOBS := [["plant"], ["plant"], ["carry", "run"], ["stack"]]           # on-foot jobs per slot (trolleys ride)
# tractor passes: rows run along r; the tractor drives along r between rows at f = PC[i]
const PC := [-1.2, 2.4, 6.6]
const PR0 := -4.3             # pass 0 starts here (the trailer behind it stays on the plot)
const PR := 5.5               # passes turn beyond |r| = PR
const SPOT_R := [-7.6, -6.3, -5.0]   # cold store stack places (f STACK_F), along the reefer's field face
const STACK_F := -6.4
const HAND_BIN := Vector3(-4.35, -2.0, 0.08)    # bin filled by hand (no tractor crew)
const SHED_T := Vector3(-5.1, 3.95, 0.08)       # tractor parked in the shed, nose to -f
const SHED_P := Vector3(-4.95, 6.1, 0.08)       # transplanter parked
const SHED_X := Vector3(-4.85, 8.25, 0.08)      # harvest trailer parked
const GUN_F0 := 8.8
const GUN_F1 := -3.0
const GUN_R := -0.9            # rain gun lane (just off the centre line, so the parked cart shows past the shed)
const REEL_F := -7.4           # hose reel (moved 1.8 m to -f so the parked gun cart shows past it)
const HL0 := Vector3(0.02, -0.26, 0.97)
const HR0 := Vector3(0.02, 0.26, 0.97)


static func near_r(f: int) -> float:
	return 1.0 if f == 0 or f == 3 else -1.0


static func near_f(f: int) -> float:
	return 1.0 if f <= 1 else -1.0


static func build(id: String, S: Array, T: Dictionary, a := {}) -> void:
	var i0 := S.size()
	if id == "a_field_farm":
		_field(S, T, String(a.get("part", "full")), a)
	else:
		_glass(S, T, String(a.get("part", "full")), a)
	var obj := int(a.get("obj", 0))
	if obj != 0:
		for q in range(i0, S.size()):
			S[q]["obj"] = obj


static func _ss(t: float) -> float:
	var u := clampf(t, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


# ================================================================== the Work Crew, posed by a dictionary
## A 1.8 m Human A Work Crew (olive coverall, hi-vis vest, orange helmet). p = feet (seat point when "sit"), yaw =
## facing. j: turn, bend, crouch, stride, hl / hr (hands, local to the feet: x forward, y side, z up), sit, hold
## ("head", "hoe", "seedling", "tray", "crate", "crate0", "tom", "knife").
static func man(S: Array, T: Dictionary, p: Vector3, yaw: float, j := {}) -> void:
	var pt := M.part(S, 2)
	var cloth := Color8(96, 104, 80)
	var y := yaw + float(j.get("turn", 0.0))
	var f := Vector3(cos(y), sin(y), 0)
	var sd := Vector3(-sin(y), cos(y), 0)
	var up := Vector3(0, 0, 1)
	var sit := bool(j.get("sit", false))
	var bend := float(j.get("bend", 0.0))
	var crouch := float(j.get("crouch", 0.0))
	var stride := float(j.get("stride", 0.0))
	var hip := p if sit else p + up * (0.92 - 0.34 * crouch) - f * (0.08 * bend + 0.1 * crouch)
	var sp := up * cos(bend * 1.1) + f * sin(bend * 1.1)
	var chest := hip + sp * 0.5
	for s: float in [-1.0, 1.0]:
		var h := hip + sd * 0.1 * s
		var ft: Vector3
		var kn: Vector3
		if sit:
			kn = p + f * 0.42 + sd * 0.12 * s + up * 0.04
			ft = p + f * 0.5 + sd * 0.13 * s - up * 0.42
		else:
			ft = p + sd * 0.12 * s + f * stride * 0.22 * s
			kn = (h + ft) * 0.5 + f * (0.05 + 0.3 * crouch)
		L.rod(pt, T, h, kn, 0.08, L.rp(cloth.darkened(0.12)), 5)
		L.rod(pt, T, kn, ft, 0.07, L.rp(cloth.darkened(0.12)), 5)
		M.dpx(pt, T, ft + f * 0.06, Color8(34, 30, 26))
	L.rod(pt, T, hip, chest + sp * 0.03, 0.17, L.rp(cloth), 6)
	L.rod(pt, T, hip + sp * 0.16, chest - sp * 0.02, 0.19, L.rp(D.HIVIS), 6)
	var hc := chest + sp * 0.22
	L.cylz(pt, T, hc.x, hc.y, hc.z - 0.11, hc.z + 0.09, 0.095, L.rp(D.SKIN), 7)
	L.cylz(pt, T, hc.x, hc.y, hc.z + 0.01, hc.z + 0.15, 0.13, L.rp(D.ORANGE), 8, {}, 0.08)
	var hands := hand_pts(p, y, j)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var sh := chest - sp * 0.03 + sd * 0.2 * s
		var hd: Vector3 = hands[i]
		var el := (sh + hd) * 0.5 - up * 0.08 + sd * 0.07 * s
		L.rod(pt, T, sh, el, 0.055, L.rp(cloth), 4)
		L.rod(pt, T, el, hd, 0.05, L.rp(cloth), 4)
		M.dpx(pt, T, hd, D.SKIN)
	var mid: Vector3 = (hands[0] + hands[1]) * 0.5
	match String(j.get("hold", "")):
		"head":
			L.cylz(pt, T, mid.x, mid.y, mid.z - 0.1, mid.z + 0.08, 0.12, L.rp(D.CAB), 7, {"edge": false}, 0.07)
		"hoe":
			var bl := p + f * (maxf(float((j.get("hr", HR0) as Vector3).x), 0.2) + 0.6) + up * 0.02
			var h0: Vector3 = hands[0]
			L.rod(pt, T, h0 + (h0 - bl).normalized() * 0.12, bl, 0.025, L.rp(Color8(150, 120, 80)), 4)
			L.bx(pt, M.sub(T, bl, y), -0.04, 0.04, -0.1, 0.1, 0.0, 0.05, L.rp(D.STEEL_D))
		"seedling":
			var h1: Vector3 = hands[1]
			L.rod(pt, T, h1, h1 + up * 0.14, 0.03, L.rp(D.SEED), 4)
			M.dpx(pt, T, h1 + up * 0.16, D.SEED)
		"tray":
			L.bx(pt, M.sub(T, mid + f * 0.08, y), -0.2, 0.2, -0.3, 0.3, -0.03, 0.03, L.rp(D.DARK))
			for k in 6:
				M.dpx(pt, M.sub(T, mid + f * 0.08, y), Vector3(-0.12 + 0.12 * (k % 3), -0.18 + 0.36 * (k / 3), 0.07), D.SEED, Vector3(0, 0, 1))
		"crate", "crate0":
			D.crate(S, M.sub(T, mid - up * 0.12 + f * 0.1, y + PI * 0.5), 1.0 if String(j.hold) == "crate" else 0.0)
		"tom":
			M.dpx(pt, T, hands[1], D.TOM_R)
		"knife":
			var hr: Vector3 = hands[1]
			L.beam(pt, T, hr, hr + f * 0.16 - up * 0.04, 0.03, 0.01, L.rp(D.STEEL))


## The two hands of a pose (arm reach capped at 0.68 m from the shoulder).
static func hand_pts(p: Vector3, y: float, j: Dictionary) -> Array:
	var f := Vector3(cos(y), sin(y), 0)
	var sd := Vector3(-sin(y), cos(y), 0)
	var up := Vector3(0, 0, 1)
	var sit := bool(j.get("sit", false))
	var bend := float(j.get("bend", 0.0))
	var crouch := float(j.get("crouch", 0.0))
	var hip := p if sit else p + up * (0.92 - 0.34 * crouch) - f * (0.08 * bend + 0.1 * crouch)
	var sp := up * cos(bend * 1.1) + f * sin(bend * 1.1)
	var chest := hip + sp * 0.5
	var out: Array = []
	for i in 2:
		var a: Vector3 = j.get("hl", HL0) if i == 0 else j.get("hr", HR0)
		var hd := p + f * a.x + sd * a.y + up * a.z
		var sh := chest - sp * 0.03 + sd * 0.2 * (-1.0 if i == 0 else 1.0)
		if sh.distance_to(hd) > 0.68:
			hd = sh + (hd - sh).normalized() * 0.68
		out.append(hd)
	return out


static func _lerp_pose(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var o := {}
	for k: String in ["bend", "crouch", "stride"]:
		o[k] = lerpf(float(a.get(k, 0.0)), float(b.get(k, 0.0)), t)
	o["turn"] = lerp_angle(float(a.get("turn", 0.0)), float(b.get("turn", 0.0)), t)
	o["yo"] = lerp_angle(float(a.get("yo", 0.0)), float(b.get("yo", 0.0)), t)
	o["d"] = (a.get("d", Vector3.ZERO) as Vector3).lerp(b.get("d", Vector3.ZERO) as Vector3, t)
	o["hl"] = (a.get("hl", HL0) as Vector3).lerp(b.get("hl", HL0) as Vector3, t)
	o["hr"] = (a.get("hr", HR0) as Vector3).lerp(b.get("hr", HR0) as Vector3, t)
	o["sit"] = bool(a.get("sit", false))
	var ha := String(a.get("hold", ""))
	var hb := String(b.get("hold", ""))
	var hold := ha if t < 0.5 else hb
	if ha == hb or (t < 0.5 and ha != "") or (t >= 0.5 and hb != ""):
		if hold != "":
			o["hold"] = hold
	return o


## Frame j of a looping job made of key poses (keys spread evenly over n frames).
static func loop_pose(keys: Array, j: int, n := JF) -> Dictionary:
	var k := keys.size()
	if k == 1:
		return _lerp_pose(keys[0], keys[0], 0.0)
	var x := float(posmod(j, n)) * float(k) / float(n)
	var ki := int(floor(x)) % k
	return _lerp_pose(keys[ki], keys[(ki + 1) % k], x - floor(x))


## A worker at spot [feet, yaw] in pose o: [feet, yaw, pose] (the pose's "d" moves the feet in the spot's frame).
static func at_spot(spot: Array, o: Dictionary) -> Array:
	var p0: Vector3 = spot[0]
	var y0 := float(spot[1])
	var d: Vector3 = o.get("d", Vector3.ZERO)
	var p := p0 + Vector3(cos(y0) * d.x - sin(y0) * d.y, sin(y0) * d.x + cos(y0) * d.y, d.z)
	return [p, y0 + float(o.get("yo", 0.0)), o]


# ================================================================== the tractor's three passes
static var _pts := PackedVector2Array()


static func path_pts() -> PackedVector2Array:
	if not _pts.is_empty():
		return _pts
	var pts := PackedVector2Array([Vector2(PC[0], PR0), Vector2(PC[0], PR)])
	for t in 2:
		var a: float = PC[t]
		var b: float = PC[t + 1]
		var cx := (a + b) * 0.5
		var R := (b - a) * 0.5
		var cy := PR if t == 0 else -PR
		for i in range(1, 13):
			var th := PI - PI * float(i) / 12.0 if t == 0 else PI + PI * float(i) / 12.0
			pts.append(Vector2(cx + R * cos(th), cy + R * sin(th)))
		pts.append(Vector2(b, -PR if t == 0 else PR))
	_pts = pts
	return pts


static func path_len() -> float:
	var pts := path_pts()
	var tot := 0.0
	for i in range(1, pts.size()):
		tot += pts[i].distance_to(pts[i - 1])
	return tot


## Point at arc length s (straight on beyond either end).
static func path_at(s: float) -> Vector2:
	var pts := path_pts()
	if s <= 0.0:
		return pts[0] + (pts[0] - pts[1]).normalized() * -s
	var acc := 0.0
	for i in range(1, pts.size()):
		var d := pts[i].distance_to(pts[i - 1])
		if acc + d >= s:
			return pts[i - 1].lerp(pts[i], (s - acc) / maxf(d, 0.0001))
		acc += d
	var n := pts.size()
	return pts[n - 1] + (pts[n - 1] - pts[n - 2]).normalized() * (s - acc)


## [position, heading] at arc length s (heading from a central difference, so turns are smooth).
static func path_pose(s: float) -> Array:
	var a := path_at(s - 0.35)
	var b := path_at(s + 0.35)
	var dv := b - a
	return [path_at(s), atan2(dv.y, dv.x)]


static func q_s(q: int) -> float:
	return path_len() * float(clampi(q, 0, NQ - 1)) / float(NQ - 1)


# ================================================================== FIELD FARM
static func _field(S: Array, T: Dictionary, part: String, a: Dictionary) -> void:
	var q := int(a.get("q", 0))
	match part:
		"full":
			D.field_farm(S, T, {"step": "idle", "crew": 0})
		"static":
			_field_static(S, T)
			for wa: Dictionary in a.get("with", []):   # machines a rider is cut against
				_field(S, T, String(wa.get("part", "")), wa)
		"crop":
			_crop(S, T, int(a.get("b", 0)), int(a.get("c", 0)))
		"tractor":
			var tp := tractor_pose(q)
			D.tractor(S, M.sub(T, tp[0], float(tp[1])), {"lift": 0.3, "driver": true, "spin": q_s(q) / 0.62})
		"planter":
			var hp := hitch_pose(q, 0.8)
			_planter(S, M.sub(T, hp[0], float(hp[1])))
		"rider":
			var rd := planter_rider(q, int(a.get("seat", 0)), int(a.get("j", 0)))
			man(S, T, rd[0], float(rd[1]), rd[2])
		"trailer":
			_trailer(S, T, q)
		"packer":
			var pk := packer(q, int(a.get("j", 0)))
			man(S, T, pk[0], float(pk[1]), pk[2])
		"parked":
			var what := String(a.get("imp", "all"))
			if what == "all" or what == "kw":
				D.tractor(S, M.sub(T, SHED_T, PI), {"lift": 0.0, "driver": what == "kw"})
			if what != "trail":
				_planter(S, M.sub(T, SHED_P, 0.0))
			if what != "plant":
				_trailer_at(S, M.sub(T, SHED_X, 0.0), -1.0, -1, false)
		"gun":
			_gun(S, T, q)
		"lift":
			var ls := back_state(int(a.get("n", 0)), int(a.get("m", 0))) if bool(a.get("back", false)) else lift_state(int(a.get("n", 0)), int(a.get("m", 0)))
			var ta := {"lift": float(ls.lift), "driver": true}
			if bool(ls.bin):
				ta["bin"] = 1.0
			D.tractor(S, M.sub(T, ls.p, float(ls.yaw)), ta)
		"bin":
			D.bin(S, M.sub(T, HAND_BIN, PI * 0.5), float(a.get("m", 0)) / float(NFILL - 1))
		"stack":
			for i in mini(int(a.get("n", 0)), FSMAX):
				D.bin(S, M.sub(T, stack_at(i)), 1.0)
		"worker":
			var w := field_worker(int(a.get("k", 0)), String(a.get("job", "idle")), int(a.get("j", 0)))
			man(S, T, w[0], float(w[1]), w[2])
			if String(a.get("job", "")) == "cut":
				var sp: Array = field_spot(int(a.get("k", 0)), "cut")
				var y0 := float(sp[1])
				var c: Vector3 = (sp[0] as Vector3) + Vector3(-sin(y0), cos(y0), 0) * 0.75 + Vector3(0, 0, 0.0)
				D.crate(S, M.sub(T, c, y0), 0.6)
		_:
			_field_static(S, T)


## The transplanter with its two raised seat pads.
static func _planter(S: Array, T: Dictionary) -> void:
	D.transplanter(S, T, {})
	var pd := M.part(S, 1)
	for r: float in [-0.3, 0.3]:
		L.bx(pd, T, SEAT_F - 0.17, SEAT_F + 0.17, r - 0.18, r + 0.18, 0.55, SEAT_Z - 0.02, L.rp(D.DARK))


static func stack_at(i: int) -> Vector3:
	return Vector3(STACK_F, SPOT_R[i % 3], 0.08 + 0.85 * float(i / 3))


## The yard and the bare field: soil and furrows, the reefer cold store, the hose reel, the implement shed (open to
## +f, empty: the tractor and implements are parts), the weather station.
static func _field_static(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -9.85, -3.75, -9.85, 9.85, 0.0, 0.08, L.rp(D.GRAVEL), Vector3.ZERO, {"edge": false})
	for i in 5:
		M.dline(gr, T, Vector3(-3.78, -9.8 + i * 4.9, 0.09), Vector3(-3.78, -7.6 + i * 4.9, 0.09), D.CONC_D, Vector3(0, 0, 1))
	L.bx(gr, T, -3.75, 9.85, -9.85, 9.85, 0.0, 0.03, L.rp(D.SOIL), Vector3.ZERO, {"edge": false})
	for i in 22:
		var f := -3.3 + 0.6 * i
		for s: float in [-1.0, 1.0]:
			M.dline(gr, T, Vector3(f, s * 1.0, 0.035), Vector3(f, s * 9.4, 0.035), D.SOIL_D, Vector3(0, 0, 1))
	M.dline(gr, T, Vector3(-3.7, 0.0, 0.035), Vector3(9.8, 0.0, 0.035), D.SOIL_W, Vector3(0, 0, 1))
	# cold store: 20 ft reefer along r, doors at +r, fridge unit at -r
	var co := M.part(S, 1)
	L.bx(co, T, -9.6, -7.16, -9.5, -3.44, 0.08, 2.67, L.rp(D.PALE.darkened(0.05)))
	for i in 15:
		var r := -9.3 + i * 0.4
		M.dline(co, T, Vector3(-7.15, r, 0.2), Vector3(-7.15, r, 2.55), D.PALE.darkened(0.25), Vector3(1, 0, 0))
	M.dpoly(co, T, [Vector3(-9.5, -3.43, 0.2), Vector3(-7.26, -3.43, 0.2), Vector3(-7.26, -3.43, 2.55), Vector3(-9.5, -3.43, 2.55)], D.PALE.darkened(0.15), Vector3(0, 1, 0))
	M.dline(co, T, Vector3(-8.38, -3.42, 0.2), Vector3(-8.38, -3.42, 2.55), D.DARK, Vector3(0, 1, 0))
	for f: float in [-9.1, -8.7, -8.05, -7.65]:
		M.dline(co, T, Vector3(f, -3.42, 0.25), Vector3(f, -3.42, 2.5), D.STEEL_D, Vector3(0, 1, 0))
	L.bx(co, T, -9.45, -7.3, -9.85, -9.5, 0.4, 2.4, L.rp(D.WHITE))
	for i in 3:
		L.cylr(co, T, -8.95 + i * 0.75, 1.7, -9.87, -9.84, 0.28, L.rp(D.DARK), 10)
	W._team(co, T, -9.3, -7.5, -8.4, -6.2, 2.68)
	M.dpx(co, T, Vector3(-7.15, -3.6, 2.4), D.LENS, Vector3(1, 0, 0))
	for i in 3:
		M.dline(gr, T, Vector3(-7.05, SPOT_R[i] - 0.55, 0.09), Vector3(-5.75, SPOT_R[i] - 0.55, 0.09), D.HAZ, Vector3(0, 0, 1))
	D.hose_reel(S, M.sub(T, Vector3(REEL_F, 0.0, 0.08)), {"wound": 0.8})
	# implement shed
	var sh := M.part(S, 1)
	var hu: Array = L.rp(D.A_HULL)
	var hd: Array = L.rp(D.A_DARK)
	for f: float in [-9.55, -4.75]:
		for r: float in [2.3, 5.9, 9.55]:
			L.bx(sh, T, f - 0.08, f + 0.08, r - 0.08, r + 0.08, 0.08, lerpf(3.6, 3.0, (f + 9.55) / 4.8), L.rp(D.STEEL_D))
	L.bx(sh, T, -9.7, -9.55, 2.2, 9.7, 0.08, 3.5, hd)
	for i in 10:
		M.dline(sh, T, Vector3(-9.54, 2.5 + i * 0.75, 0.15), Vector3(-9.54, 2.5 + i * 0.75, 3.4), D.A_DARK.darkened(0.2), Vector3(1, 0, 0))
	L.bx(sh, T, -9.7, -4.65, 9.55, 9.7, 0.08, 3.0, hd)
	var rf := M.part(S, 2)
	var sec := PackedVector2Array([Vector2(2.1, 3.6), Vector2(9.8, 3.6), Vector2(9.8, 3.7), Vector2(2.1, 3.7)])
	var sec2 := PackedVector2Array([Vector2(2.1, 3.0), Vector2(9.8, 3.0), Vector2(9.8, 3.1), Vector2(2.1, 3.1)])
	M.loft(rf, T, [[-9.75, sec], [-4.55, sec2]], hu)
	for i in 11:
		var r := 2.3 + i * 0.7
		M.dline(rf, T, Vector3(-9.7, r, 3.71), Vector3(-4.6, r, 3.11), D.A_HULL.darkened(0.15), Vector3(0.12, 0, 1))
	W._team(rf, T, -8.2, -6.2, 5.0, 7.5, 3.5)
	# weather and soil-moisture station with the pennant
	var ws := M.part(S, 2)
	L.rod(ws, T, Vector3(-4.3, -9.2, 0.08), Vector3(-4.3, -9.2, 4.2), 0.04, L.rp(D.STEEL), 4)
	L.bx(ws, T, -4.6, -4.0, -9.45, -8.95, 2.0, 2.06, L.rp(Color8(40, 52, 72)))
	L.cylz(ws, T, -4.3, -9.2, 4.2, 4.35, 0.12, L.rp(D.WHITE), 6)
	M.dpoly(ws, T, [Vector3(-4.3, -9.2, 4.0), Vector3(-4.3, -8.0, 3.85), Vector3(-4.3, -8.0, 3.35), Vector3(-4.3, -9.2, 3.5)], D.TEAMG, Vector3.ZERO, true)


## Crop band b (pass b / 2, half b % 2: 0 = r < 0) at picture c: 0 seedling, 1 young, 2 growing, 3 ripe, 4 cut.
static func _crop(S: Array, T: Dictionary, b: int, c: int) -> void:
	var pp := M.part(S, 1)
	var rows := [[0, 7], [7, 14], [14, 22]][b / 2] as Array
	var s := -1.0 if b % 2 == 0 else 1.0
	var st: float = [0.1, 0.42, 0.75, 1.0, 1.0][clampi(c, 0, 4)]
	for i in range(int(rows[0]), int(rows[1])):
		var f := -3.3 + 0.6 * i
		for j in 14:
			var r := s * (1.2 + 0.6 * j)
			var k := i * 31 + j * 2 + (1 if s > 0 else 0)
			if c == 4:
				M.dpx(pp, T, Vector3(f, r, 0.04), Color8(140, 150, 96), Vector3(0, 0, 1))
				M.dpx(pp, T, Vector3(f + 0.08, r + 0.1, 0.04), D.LEAF_D.darkened(0.2), Vector3(0, 0, 1))
			else:
				D.cabbage(pp, T, f, r, st + (D._h(k) - 0.5) * 0.08, k)


## Tractor rear axle and heading at pass frame q.
static func tractor_pose(q: int) -> Array:
	var pp := path_pose(q_s(q))
	var p: Vector2 = pp[0]
	return [Vector3(p.x, p.y, 0.03), float(pp[1])]


## Implement hitched 0.85 m behind the axle, its heading taken back along the path by `back` metres.
static func hitch_pose(q: int, back: float) -> Array:
	var s := q_s(q) - 0.85
	var p := path_at(s)
	var pp := path_pose(s - back)
	return [Vector3(p.x, p.y, 0.03), float(pp[1])]


## Planter riders sit upright on raised seat pads at the back of the seats (seen over the tray rack from every side).
const SEAT_F := -1.55
const SEAT_Z := 0.78


static func rider_keys() -> Array:
	return [{"sit": true, "bend": 0.0, "hl": Vector3(0.35, -0.16, 0.5), "hr": Vector3(0.4, 0.12, 0.55), "hold": "seedling"},
		{"sit": true, "bend": 0.7, "hl": Vector3(0.45, -0.1, 0.05), "hr": Vector3(0.45, 0.08, 0.0), "hold": "seedling"}]


## The transplanter rider in seat 0 (slot 1) or seat 1 (slot 3) with the planter at pass frame q, at frame j of the
## rider's own work loop (NR frames, from the slot's work phase): [seat point, yaw, pose] in the plot frame.
static func planter_rider(q: int, seat: int, j: int) -> Array:
	var hp := hitch_pose(q, 0.8)
	var y := float(hp[1])
	var o: Vector3 = hp[0]
	var lp := Vector3(SEAT_F, -0.3 if seat == 0 else 0.3, SEAT_Z)
	return [o + Vector3(cos(y) * lp.x - sin(y) * lp.y, sin(y) * lp.x + cos(y) * lp.y, lp.z), y, loop_pose(rider_keys(), j, NR)]


## Units cut so far in the harvest stage at pass frame q (6 bins of 12 heads over the stage).
## Harvest: bin i fills while the tractor drives pass frames QSTOP[i]..QSTOP[i+1]; at each stop it leaves the trailer
## and takes the full bin to the cold store (stops placed where the trip to the yard is short and clear).
const QSTOP := [0, 17, 19, 21, 23, 32, 39]


static func fill_at(q: int) -> int:
	for i in 6:
		var a: int = QSTOP[i]
		var b: int = QSTOP[i + 1]
		if q >= a and q < b:
			return mini(11, int(floor((float(q - a) + 0.5) / float(b - a) * 12.0)))
	return 0


static func _trailer(S: Array, T: Dictionary, q: int) -> void:
	var hp := hitch_pose(q, 2.6)
	_trailer_at(S, M.sub(T, hp[0], float(hp[1])), float(fill_at(q)) / 12.0, q, true)


## Harvest trailer (origin at the hitch, trails to -f): flatbed with two pallet bins (front one filling), and the
## side conveyor boom to local -r (shortened to 2.6 m for the plot), heads riding up it.
static func _trailer_at(S: Array, T: Dictionary, fill: float, q: int, boom: bool) -> void:
	var pt := M.part(S, 1)
	var hd: Array = L.rp(D.A_DARK)
	L.rod(pt, T, Vector3(0.0, 0.0, 0.5), Vector3(-0.9, 0.0, 0.62), 0.05, hd, 4)
	L.bx(pt, T, -4.4, -0.9, -0.95, 0.95, 0.55, 0.72, hd)
	for s: float in [-1.0, 1.0]:
		W.wheel(S, T, -3.0, s * 1.08, 0.36, 0.22, D.A_DARK, float(q) * 0.7)
		L.bx(pt, T, -4.4, -0.9, s * 0.95 - 0.03, s * 0.95 + 0.03, 0.72, 0.95, L.rp(D.STEEL_D))
	D.bin(S, M.sub(T, Vector3(-1.6, 0.25, 0.72)), maxf(fill, 0.0))
	D.bin(S, M.sub(T, Vector3(-3.7, 0.25, 0.72)), 0.0)
	if not boom:
		return
	var bm := M.part(S, 2)
	var root := Vector3(-2.65, -0.05, 1.75)
	var tip := Vector3(-2.65, -2.6, 0.85)
	L.beam(bm, T, root, tip, 0.55, 0.16, L.rp(D.A_HULL))
	for i in 6:
		var c := root.lerp(tip, (i + 0.5) / 6.0) + Vector3(0, 0, 0.09)
		M.dline(bm, T, c + Vector3(-0.24, 0, 0), c + Vector3(0.24, 0, 0), Color8(40, 44, 40), Vector3(0, 0, 1))
	for i in 3:
		var t := 0.1 + fposmod(0.15 + 0.3 * i - float(q) * 0.11, 0.85)
		var c := tip.lerp(root, t) + Vector3(0, 0, 0.2)
		L.cylz(bm, T, c.x, c.y, c.z - 0.1, c.z + 0.08, 0.12, L.rp(D.CAB), 6, {"edge": false}, 0.07)
	L.rod(bm, T, Vector3(-2.65, -0.9, 0.72), root.lerp(tip, 0.5) - Vector3(0, 0, 0.1), 0.05, L.rp(D.STEEL_D), 4)
	L.rod(bm, T, tip, Vector3(-2.65, -2.6, 0.2), 0.05, L.rp(D.STEEL_D), 4)
	L.cylr(bm, T, -2.65, 0.18, -2.72, -2.48, 0.18, L.rp(D.RUBBER), 8)


## The packer on the trailer deck at pass frame q, frame j of the packer's own work loop (NR frames, from the slot's
## work phase): [feet, yaw, pose] (take a head off the boom, turn, lay it in the front bin, turn back).
static func packer(q: int, j: int) -> Array:
	var hp := hitch_pose(q, 2.6)
	var y := float(hp[1])
	var o: Vector3 = hp[0]
	var p := o + Vector3(cos(y) * -2.65 - sin(y) * 0.55, sin(y) * -2.65 + cos(y) * 0.55, 0.72)
	return [p, y, loop_pose(packer_keys(), j, NR)]


static func packer_keys() -> Array:
	return [{"turn": -PI * 0.5, "hl": Vector3(0.38, -0.12, 1.25), "hr": Vector3(0.38, 0.12, 1.25), "hold": "head"},
		{"turn": -PI * 0.25, "bend": 0.4, "hl": Vector3(0.48, -0.14, 0.95), "hr": Vector3(0.48, 0.14, 0.95), "hold": "head"},
		{"bend": 0.8, "hl": Vector3(0.58, -0.15, 0.55), "hr": Vector3(0.58, 0.15, 0.55), "hold": "head"},
		{"turn": -PI * 0.25, "bend": 0.3, "hl": Vector3(0.4, -0.18, 0.95), "hr": Vector3(0.4, 0.18, 0.95)}]


static func gun_f(q: int) -> float:
	return GUN_F1 if q < 0 else lerpf(GUN_F0, GUN_F1, float(q) / float(NG - 1))


## Rain gun cart (parked at the reel when q < 0, else wound in along the lane, spraying) and its hose.
static func _gun(S: Array, T: Dictionary, q: int) -> void:
	var gf := gun_f(q)
	D.gun_cart(S, M.sub(T, Vector3(gf, GUN_R, 0.03), PI), {"spray": q >= 0})
	if q < 0:
		return
	var hs := M.part(S, 1)
	L.rod(hs, T, Vector3(REEL_F + 1.3, 0.0, 0.6), Vector3(-3.7, GUN_R, 0.07), 0.05, L.rp(D.HOSE), 5)
	if gf - 0.5 > -3.7:
		L.rod(hs, T, Vector3(-3.7, GUN_R, 0.07), Vector3(gf - 0.5, GUN_R, 0.07), 0.05, L.rp(D.HOSE), 5)


## Pass frame where the tractor leaves the trailer with the n-th full bin (bin n fills at harvest progress (n+1)/6).
static func qf_of(n: int) -> int:
	return int(QSTOP[n % 6 + 1])


## Waypoints of each bin trip between the stop and the lane (stops on pass 2 loop round to -f first, clear of the
## trailer and its boom, then come down the harvested pass 1).
const LIFT_WP := {
	0: [Vector2(2.5, -1.6), Vector2(2.75, -5.6), Vector2(2.3, -7.1)],
	1: [Vector2(2.45, -2.6), Vector2(2.45, -4.6), Vector2(2.2, -5.8)],
	2: [Vector2(2.4, -3.9), Vector2(2.15, -4.6)],
	3: [Vector2(2.35, -6.3), Vector2(2.1, -7.25)],
	4: [Vector2(6.6, -0.5), Vector2(6.0, 0.8), Vector2(4.6, 0.9), Vector2(3.75, -0.5), Vector2(3.75, -4.4), Vector2(3.1, -5.9)],
	5: [Vector2(6.6, 6.9), Vector2(6.0, 8.2), Vector2(4.7, 8.3), Vector2(3.9, 7.0), Vector2(3.9, -3.2), Vector2(3.0, -4.75)],
}


static var _lp := {}


## The n-th bin trip's drive path (rear axle points): from the tractor's stop at pass frame qf_of(n), heading on,
## on a curve to the lane entry (LANE_E, nose to -f), then straight along the lane to the set-down point.
static func lift_path(n: int) -> PackedVector2Array:
	var key := n % 6
	if _lp.has(key):
		return _lp[key]
	var tp := tractor_pose(qf_of(key))
	var p0 := Vector2((tp[0] as Vector3).x, (tp[0] as Vector3).y)
	var d0 := Vector2(cos(float(tp[1])), sin(float(tp[1])))
	var r: float = SPOT_R[key % 3]
	var e := Vector2(LANE_E, r)
	# Catmull-Rom through stop, waypoints, approach and lane entry (the stop's tangent is the tractor's heading)
	var k: Array = [p0 - d0 * 1.2, p0]
	if ((LIFT_WP[key][0] as Vector2) - p0).length() > 2.4:
		k.append(p0 + d0 * 1.4)   # pull straight away from the trailer first
	k.append_array(LIFT_WP[key])
	k.append_array([e + Vector2(1.0, 0.0), e, e - Vector2(1.0, 0.0)])
	var pts := PackedVector2Array()
	for i in range(1, k.size() - 2):
		var a0: Vector2 = k[i - 1]
		var a1: Vector2 = k[i]
		var a2: Vector2 = k[i + 1]
		var a3: Vector2 = k[i + 2]
		for st in 10:
			var t := float(st) / 10.0
			pts.append(0.5 * (2.0 * a1 + (a2 - a0) * t + (2.0 * a0 - 5.0 * a1 + 4.0 * a2 - a3) * t * t + (3.0 * a1 - a0 - 3.0 * a2 + a3) * t * t * t))
	pts.append(e)
	pts.append(Vector2(STACK_F + 3.565, r))
	_lp[key] = pts
	return pts


static func _poly_len(pts: PackedVector2Array) -> float:
	var tot := 0.0
	for i in range(1, pts.size()):
		tot += pts[i].distance_to(pts[i - 1])
	return tot


static func _poly_at(pts: PackedVector2Array, s: float) -> Vector2:
	if s <= 0.0:
		return pts[0] + (pts[0] - pts[1]).normalized() * -s
	var acc := 0.0
	for i in range(1, pts.size()):
		var d := pts[i].distance_to(pts[i - 1])
		if acc + d >= s:
			return pts[i - 1].lerp(pts[i], (s - acc) / maxf(d, 0.0001))
		acc += d
	var n := pts.size()
	return pts[n - 1] + (pts[n - 1] - pts[n - 2]).normalized() * (s - acc)


## Speed profile 0..1 -> 0..1: speeds up over the first quarter, steady, slows over the last quarter.
static func _trap(u: float) -> float:
	var a := 0.25
	var x := clampf(u, 0.0, 1.0)
	if x < a:
		return x * x / (2.0 * a * (1.0 - a))
	if x <= 1.0 - a:
		return (x - a * 0.5) / (1.0 - a)
	return 1.0 - (1.0 - x) * (1.0 - x) / (2.0 * a * (1.0 - a))


## Tractor on the n-th bin trip at arc length s: [axle, heading (nose forward along the path)].
static func _lift_pose(n: int, s: float) -> Array:
	var pts := lift_path(n)
	var a := _poly_at(pts, s - 0.35)
	var b := _poly_at(pts, s + 0.35)
	var p := _poly_at(pts, s)
	if s <= 0.36:
		var tp := tractor_pose(qf_of(n))
		return [Vector3(p.x, p.y, 0.03), lerp_angle(float(tp[1]), atan2(b.y - a.y, b.x - a.x), clampf(s / 0.36, 0.0, 1.0))]
	return [Vector3(p.x, p.y, 0.03), atan2(b.y - a.y, b.x - a.x)]


## Bin trip out with the n-th full bin (n = bins already stacked), frame m 0..NL-1: drive from the trailer stop to the
## stack with the bin raised, then set it down. {p (rear axle), yaw, lift, bin}.
static func lift_state(n: int, m: int) -> Dictionary:
	var level := (n % 6) / 3
	var low := maxf(0.0, (0.08 + 0.85 * float(level) - 0.44) / 1.9) + 0.03
	var nd := NL - 2
	var tot := _poly_len(lift_path(n))
	var s := tot * _trap(float(mini(m, nd - 1)) / float(nd - 1))
	var lp := _lift_pose(n, s)
	var lift := lerpf(0.3, 0.75, _ss(float(m) / 3.0)) if m < nd else lerpf(0.75, low, float(m - nd + 1) / 2.0)
	return {"p": lp[0], "yaw": float(lp[1]), "lift": lift, "bin": true}


## Bin trip back, frame m 0..NB-1: the tractor reverses from the stack along the same path to the trailer hitch, the
## forks coming back up to carry height. {p, yaw, lift, bin false}.
static func back_state(n: int, m: int) -> Dictionary:
	var level := (n % 6) / 3
	var low := maxf(0.0, (0.08 + 0.85 * float(level) - 0.44) / 1.9) + 0.03
	var tot := _poly_len(lift_path(n))
	var s := tot * (1.0 - _trap(float(m) / float(NB - 1)))
	var lp := _lift_pose(n, s)
	return {"p": lp[0], "yaw": float(lp[1]), "lift": lerpf(low, 0.3, _ss(float(m) / float(NB - 1))), "bin": false}


## Each slot's work spot for a job: [feet, yaw]. Hand work for a worker alone (slot 0) is at the field head; hoers
## spread over the field; cutters work the row ends the rig does not reach; carriers bring seedling trays along the
## yard; the store hand works the bins at the reefer.
static func field_spot(k: int, job: String) -> Array:
	if k == 0:
		return [Vector3(-0.6, -2.4, 0.03), PI * 0.5]
	if k == 4:
		return [Vector3(-3.3, -2.6, 0.06), -PI * 0.5]
	match job:
		"carry":
			var c := {2: [-3.15, -1.0], 5: [-1.95, -1.0], 6: [-4.35, -1.0], 7: [-5.55, -1.0]}
			var e: Array = c.get(k, [-3.15, -1.0])
			return [Vector3(-2.65, float(e[0]), 0.04), PI * 0.5 * float(e[1])]
		"hoe":
			var h := {1: [1.8, -6.6, 1.0], 2: [4.2, 3.6, -1.0], 3: [6.6, -3.0, 1.0], 5: [0.0, 6.6, -1.0], 6: [7.8, 6.6, -1.0], 7: [0.6, -4.0, 1.0]}
			var e: Array = h.get(k, [1.8, -6.6, 1.0])
			return [Vector3(float(e[0]), float(e[1]), 0.03), PI * 0.5 * float(e[2])]
		"cut":
			var u := {1: [-2.6, -9.45, 1.0], 3: [8.4, 8.9, -1.0], 5: [9.0, 4.7, -1.0], 6: [9.0, 7.3, -1.0], 7: [9.0, 3.3, -1.0]}
			var e: Array = u.get(k, [-3.0, 8.9, -1.0])
			return [Vector3(float(e[0]), float(e[1]), 0.03), PI * 0.5 * float(e[2])]
	return field_spot(k, String(FIELD_JOBS[clampi(k, 0, 7)][0]))


static func field_keys(job: String) -> Array:
	match job:
		"hoe":
			return [{"bend": 0.3, "stride": 0.4, "hl": Vector3(0.3, -0.04, 1.0), "hr": Vector3(0.45, 0.08, 0.78), "hold": "hoe"},
				{"bend": 0.35, "stride": 0.2, "hl": Vector3(0.16, -0.04, 1.05), "hr": Vector3(0.28, 0.08, 0.82), "hold": "hoe", "d": Vector3(0.12, 0, 0)},
				{"bend": 0.3, "stride": -0.4, "hl": Vector3(0.3, -0.04, 1.0), "hr": Vector3(0.45, 0.08, 0.78), "hold": "hoe", "d": Vector3(0.24, 0, 0)},
				{"bend": 0.35, "stride": -0.2, "hl": Vector3(0.16, -0.04, 1.05), "hr": Vector3(0.28, 0.08, 0.82), "hold": "hoe", "d": Vector3(0.12, 0, 0)}]
		"cut":
			return [{"stride": 0.3, "bend": 0.2, "hl": Vector3(0.35, -0.2, 0.9), "hr": Vector3(0.35, 0.2, 0.9), "hold": "knife"},
				{"crouch": 0.6, "bend": 0.9, "hl": Vector3(0.55, -0.12, 0.3), "hr": Vector3(0.58, 0.1, 0.25), "hold": "knife"},
				{"crouch": 0.5, "bend": 0.8, "hl": Vector3(0.55, -0.14, 0.32), "hr": Vector3(0.55, 0.14, 0.32), "hold": "head"},
				{"bend": 0.2, "hl": Vector3(0.4, -0.14, 0.95), "hr": Vector3(0.4, 0.14, 0.95), "hold": "head"},
				{"bend": 0.55, "yo": PI * 0.5, "hl": Vector3(0.5, -0.14, 0.6), "hr": Vector3(0.5, 0.14, 0.6), "hold": "head"},
				{"bend": 0.1, "yo": PI * 0.25, "hl": Vector3(0.3, -0.2, 0.9), "hr": Vector3(0.3, 0.2, 0.9)}]
		"plant":
			return [{"crouch": 0.8, "bend": 0.6, "hl": Vector3(0.3, -0.3, 0.4), "hr": Vector3(0.35, 0.25, 0.45), "hold": "seedling"},
				{"crouch": 0.8, "bend": 0.9, "hl": Vector3(0.5, -0.1, 0.15), "hr": Vector3(0.52, 0.1, 0.12), "hold": "seedling"},
				{"crouch": 0.7, "bend": 0.8, "hl": Vector3(0.48, -0.12, 0.12), "hr": Vector3(0.48, 0.12, 0.12)},
				{"crouch": 0.5, "bend": 0.5, "stride": 0.3, "hl": Vector3(0.3, -0.25, 0.55), "hr": Vector3(0.3, 0.25, 0.55), "d": Vector3(0.2, 0, 0)}]
		"carry", "store":
			# fetch and carry: pick up, walk 0.8 m, set down, turn round with the hands in, walk back (6 keys)
			var lo := {"crouch": 0.4, "bend": 0.5, "hl": Vector3(0.38, -0.2, 0.55), "hr": Vector3(0.38, 0.2, 0.55)}
			var up := {"stride": 0.5, "hl": Vector3(0.34, -0.2, 0.98), "hr": Vector3(0.34, 0.2, 0.98)}
			var ks: Array = [lo.duplicate(), up.duplicate(), lo.duplicate(),
				{"yo": PI * 0.5, "hl": Vector3(0.05, -0.2, 0.95), "hr": Vector3(0.05, 0.2, 0.95)},
				{"yo": PI, "stride": 0.5, "hl": Vector3(0.05, -0.2, 0.95), "hr": Vector3(0.05, 0.2, 0.95)},
				{"yo": PI * 1.5, "hl": Vector3(0.12, -0.2, 0.85), "hr": Vector3(0.12, 0.2, 0.85)}]
			ks[1]["d"] = Vector3(0.4, 0, 0)
			ks[2]["d"] = Vector3(0.8, 0, 0)
			ks[3]["d"] = Vector3(0.8, 0, 0)
			ks[4]["d"] = Vector3(0.4, 0, 0)
			if job == "carry":
				for i in 3:
					ks[i]["hold"] = "tray"
			return ks
	return [{}]


## A field worker in slot k at job (or "idle"), frame j: [feet, yaw, pose].
static func field_worker(k: int, job: String, j: int) -> Array:
	if job == "idle":
		var sp := field_spot(k, String(FIELD_JOBS[clampi(k, 0, 7)][0]))
		return [sp[0], sp[1], {}]
	return at_spot(field_spot(k, job), loop_pose(field_keys(job), j))


# ================================================================== GREENHOUSE
const GST := [0.0, 0.5, 0.8, 1.0]            # tomato row growth per crop stage
const ROW_CUT := 1.3                          # working scene: tomato rows cut away at this height (section)
const HOUSE_CUT := 1.2                        # working scene: head house and buffer tank cut to their lower walls
const PATHS := [-4.875, -2.925, -0.975, 0.975, 2.925, 4.875]
const TR_R := [-2.925, 0.975]                # trolley paths (slot 0 picker, slot 1 crop worker)
const TR_F0 := -4.7                          # trolleys wait at the far end of their paths
const TR_F1 := 0.4
const CART0 := Vector3(1.65, 3.0, 0.11)      # crate cart waits on the main path, facing -r
const GPAL := Vector3(4.1, 1.2, 0.08)        # pallet the packer stacks, outside the door


static func _glass(S: Array, T: Dictionary, part: String, a: Dictionary) -> void:
	var f := int(a.get("f", 0))
	var q := int(a.get("q", 0))
	match part:
		"full":
			D.greenhouse(S, T, {"step": "idle", "crew": 0})
		"static":
			_gh_static(S, T, f, int(a.get("st", 2)))
			for wa: Dictionary in a.get("with", []):   # machines a rider is cut against
				_glass(S, T, String(wa.get("part", "")), wa)
		"trolley":
			var k := int(a.get("k", 0))
			var ts := trolley_state(k, String(a.get("job", "wait")), q)
			_trolley(S, M.sub(T, ts.p), ts)
		"rider":
			var rd := rider_at(int(a.get("k", 0)), String(a.get("job", "tend")), q, int(a.get("j", 0)))
			man(S, T, rd[0], float(rd[1]), rd[2])
		"cart":
			var cs := cart_state(q)
			D.crate_cart(S, M.sub(T, cs.p, float(cs.yaw)), 0)
			if bool(cs.full):
				D.crate(S, M.sub(T, (cs.p as Vector3) + Vector3(cos(float(cs.yaw)), sin(float(cs.yaw)), 0) * 0.3 + Vector3(0, 0, 0.13), float(cs.yaw)), 1.0)
			if bool(a.get("pusher", true)) and q >= 0:
				man(S, T, cs.wp, float(cs.wyaw), cs.pose)
		"stack":
			D.pallet(S, M.sub(T, GPAL), mini(int(a.get("n", 0)), GSMAX))
		"worker":
			var w := gh_worker(int(a.get("k", 0)), String(a.get("job", "idle")), int(a.get("j", 0)))
			man(S, T, w[0], float(w[1]), w[2])
		_:
			_gh_static(S, T, f, 2)


## The working scene at crop stage st: floor, heating pipes, the five double rows, the frame (columns, chords,
## gutters), kerbs, the glass of the two far walls only (roof glass and near walls left off), head house, tank, door.
static func _gh_static(S: Array, T: Dictionary, f: int, st: int) -> void:
	var nr := near_r(f)
	var nf := near_f(f)
	var gr := M.part(S, 0)
	L.bx(gr, T, -5.85, 5.85, -5.85, 5.85, 0.0, 0.08, L.rp(D.CONC_D), Vector3.ZERO, {"edge": false})
	L.bx(gr, T, -5.8, 1.1, -5.8, 5.8, 0.08, 0.1, L.rp(Color8(206, 206, 196)), Vector3.ZERO, {"edge": false})
	L.bx(gr, T, 1.1, 2.15, -5.8, 5.8, 0.08, 0.11, L.rp(D.CONC), Vector3.ZERO, {"edge": false})
	var hp := M.part(S, 0)
	for pc: float in PATHS:
		for s: float in [-1.0, 1.0]:
			L.cylf(hp, T, -5.55, 1.05, 0.026, 0.14, L.rp(D.WHITE), 5, {"edge": false}, -1.0, pc + s * 0.28)
			L.cylz(hp, T, -5.5, pc + s * 0.28, 0.1, 0.14, 0.05, L.rp(D.DARK), 5)
	var k := 0
	var i0 := S.size()
	for rc: float in [-3.9, -1.95, 0.0, 1.95, 3.9]:
		k += 1
		D.tomato_row(S, T, rc, -5.5, 1.0, float(GST[clampi(st, 0, 3)]), k)
	# section cut-away (working scene only): the rows stop at ROW_CUT so the crew on the paths shows from every side;
	# the cut canopies get a dark leaf lid
	_zclip(S, i0, M.wm(T, Vector3(0, 0, ROW_CUT)).z)
	if float(GST[clampi(st, 0, 3)]) >= 0.15:
		var lid := M.part(S, 1)
		for rc: float in [-3.9, -1.95, 0.0, 1.95, 3.9]:
			for s: float in [-1.0, 1.0]:
				var r := rc + s * 0.25
				L.bx(lid, T, -5.4, 0.9, r - 0.15, r + 0.15, ROW_CUT - 0.03, ROW_CUT, L.rp(D.VINE_D), Vector3.ZERO, {"edge": false})
	# frame: the two far walls keep their columns, chord and gutter at full height; the roof members over the house
	# (inner gutters, chords, ridges) are left off with the roof glass, and the inner and near columns stop at the
	# section cut (dollhouse view, so no beam crosses a worker on the paths)
	var ffar := -5.85 if nf > 0.0 else 2.2
	var rfar := -nr * 5.85
	var sp := M.part(S, 2)
	for fq: float in [-5.85, -1.8, 2.2]:
		for r: float in [-5.85, -1.95, 1.95, 5.85]:
			var far := is_equal_approx(fq, ffar) or is_equal_approx(r, rfar)
			L.bx(sp, T, fq - 0.05, fq + 0.05, r - 0.05, r + 0.05, 0.1, 4.0 if far else ROW_CUT, L.rp(D.ALU))
	L.bx(sp, T, ffar - 0.04, ffar + 0.04, -5.85, 5.85, 3.72, 3.8, L.rp(D.ALU))
	L.bx(sp, T, -5.9, 2.25, rfar - 0.12, rfar + 0.12, 3.92, 4.02, L.rp(D.ALU))
	L.bx(sp, T, -5.9, 2.25, -5.9, -5.8, 0.08, 0.55, L.rp(D.CONC))
	L.bx(sp, T, -5.9, 2.25, 5.8, 5.9, 0.08, 0.55, L.rp(D.CONC))
	L.bx(sp, T, -5.9, -5.8, -5.9, 5.9, 0.08, 0.55, L.rp(D.CONC))
	var gl := M.part(S, 3)
	gl["glass"] = true
	var gp: Array = L.rp(D.GLASSC)
	var go := {"glass": true, "edge": false}
	var rw := -nr * 5.85
	M.face(gl, T, [Vector3(-5.85, rw, 0.55), Vector3(2.2, rw, 0.55), Vector3(2.2, rw, 4.0), Vector3(-5.85, rw, 4.0)], Vector3(-1.8, 0, 2), gp, go)
	for i in 9:
		M.dline(gl, T, Vector3(-5.85 + i * 1.006, rw * 1.002, 0.55), Vector3(-5.85 + i * 1.006, rw * 1.002, 4.0), D.ALU, Vector3(0, -nr, 0))
	var fw := -5.85 if nf > 0.0 else 2.2
	for e: Array in ([[-5.85, 5.85]] if nf > 0.0 else [[-5.85, 0.45], [1.95, 5.85]]):
		M.face(gl, T, [Vector3(fw, float(e[0]), 0.55 if nf > 0.0 else 0.1), Vector3(fw, float(e[1]), 0.55 if nf > 0.0 else 0.1), Vector3(fw, float(e[1]), 4.0), Vector3(fw, float(e[0]), 4.0)], Vector3(-1.8, 0, 2), gp, go)
	for rc: float in [-3.9, 0.0, 3.9]:
		M.face(gl, T, [Vector3(fw, rc - 1.95, 4.0), Vector3(fw, rc + 1.95, 4.0), Vector3(fw, rc, 4.75)], Vector3(-1.8, rc, 4.2), gp, go)
	for i in 12:
		M.dline(gl, T, Vector3(fw - 0.01 * nf, -5.85 + i * 0.975, 0.55), Vector3(fw - 0.01 * nf, -5.85 + i * 0.975, 4.0), D.ALU, Vector3(-nf, 0, 0))
	# head house, flue, air handler, weather mast (cut down to its lower walls unless it stands in the far corner)
	var cut_h := not (nf < 0.0 and nr > 0.0)
	var cut_t := not (nf < 0.0 and nr < 0.0)
	var ih := S.size()
	var hh := M.part(S, 1)
	L.bx(hh, T, 2.3, 5.85, -5.85, -1.0, 0.08, 3.3, L.rp(D.A_HULL))
	L.bx(hh, T, 2.25, 5.9, -5.9, -0.95, 3.3, 3.42, L.rp(D.A_DARK))
	for i in 9:
		M.dline(hh, T, Vector3(5.86, -5.6 + i * 0.55, 0.2), Vector3(5.86, -5.6 + i * 0.55, 3.25), D.A_HULL.darkened(0.15), Vector3(1, 0, 0))
	M.dpoly(hh, T, [Vector3(2.8, -0.99, 0.1), Vector3(4.9, -0.99, 0.1), Vector3(4.9, -0.99, 2.7), Vector3(2.8, -0.99, 2.7)], Color8(120, 124, 118), Vector3(0, 1, 0))
	for i in 9:
		M.dline(hh, T, Vector3(2.8, -0.98, 0.3 + i * 0.28), Vector3(4.9, -0.98, 0.3 + i * 0.28), Color8(96, 100, 96), Vector3(0, 1, 0))
	M.dpoly(hh, T, [Vector3(5.86, -2.4, 0.1), Vector3(5.86, -1.5, 0.1), Vector3(5.86, -1.5, 2.1), Vector3(5.86, -2.4, 2.1)], D.DARK, Vector3(1, 0, 0))
	if cut_h:
		_zclip(S, ih, M.wm(T, Vector3(0, 0, HOUSE_CUT)).z)
		var hl := M.part(S, 1)
		L.bx(hl, T, 2.3, 5.85, -5.85, -1.0, HOUSE_CUT - 0.06, HOUSE_CUT, L.rp(D.A_DARK), Vector3.ZERO, {"edge": false})
		W._team_side(hh, T, 3.0, 5.4, -0.98, 1.0, HOUSE_CUT - 0.4, HOUSE_CUT - 0.1)
	else:
		W._team_side(hh, T, 3.0, 5.4, -0.98, 1.0, 2.8, 3.15)
	var it := S.size()
	_gh_tank(S, T)
	if cut_t:
		_zclip(S, it, M.wm(T, Vector3(0, 0, HOUSE_CUT)).z)
		L.cylz(M.part(S, 1), T, 4.6, 4.6, HOUSE_CUT - 0.04, HOUSE_CUT, 0.95, L.rp(D.PALE.darkened(0.3)), 14)
	_gh_door(S, T, gr)
	if cut_h:
		return
	var fl := M.part(S, 2)
	L.cylz(fl, T, 3.0, -5.2, 3.42, 7.2, 0.2, L.rp(D.STEEL), 8)
	L.cylz(fl, T, 3.0, -5.2, 7.2, 7.35, 0.26, L.rp(D.STEEL_D), 8)
	L.bx(fl, T, 4.6, 5.4, -3.2, -2.2, 3.42, 3.9, L.rp(D.PALE))
	L.rod(fl, T, Vector3(5.5, -5.5, 3.42), Vector3(5.5, -5.5, 5.6), 0.06, L.rp(D.STEEL_D), 5)
	L.bx(fl, T, 5.35, 5.65, -5.7, -5.3, 5.6, 5.66, L.rp(D.WHITE))
	M.dpx(fl, T, Vector3(5.5, -5.5, 5.75), D.LENS)


static func _gh_tank(S: Array, T: Dictionary) -> void:
	var tk := M.part(S, 1)
	L.cylz(tk, T, 4.6, 4.6, 0.08, 3.4, 0.95, L.rp(D.PALE.darkened(0.08)), 14)
	L.cylz(tk, T, 4.6, 4.6, 3.4, 3.6, 0.95, L.rp(D.PALE.darkened(0.2)), 14, {}, 0.6)
	L.rod(tk, T, Vector3(4.0, 3.9, 0.5), Vector3(2.3, 3.9, 0.5), 0.06, L.rp(D.WHITE), 5)


static func _gh_door(S: Array, T: Dictionary, gr: Dictionary) -> void:
	M.dpoly(gr, T, [Vector3(2.3, -0.9, 0.09), Vector3(5.8, -0.9, 0.09), Vector3(5.8, 2.4, 0.09), Vector3(2.3, 2.4, 0.09)], D.CONC, Vector3(0, 0, 1))
	M.dline(gr, T, Vector3(2.3, 2.4, 0.1), Vector3(5.8, 2.4, 0.1), D.HAZ, Vector3(0, 0, 1))
	var dr := M.part(S, 2)
	L.bx(dr, T, 2.18, 2.24, 0.45, 0.55, 0.08, 2.3, L.rp(D.ALU))
	L.bx(dr, T, 2.18, 2.24, 1.85, 1.95, 0.08, 2.3, L.rp(D.ALU))
	L.bx(dr, T, 2.18, 2.24, 0.45, 1.95, 2.24, 2.3, L.rp(D.ALU))


## Section cut: clips every face, line and poly of the parts S[i0..] to world z <= zc (pixels above are dropped).
static func _zclip(S: Array, i0: int, zc: float) -> void:
	for i in range(i0, S.size()):
		var pt: Dictionary = S[i]
		var fs: Array = []
		var sum := Vector3.ZERO
		for fc: Dictionary in pt.f:
			var w := _clip_poly(fc.w, zc)
			if w.size() < 3:
				continue
			var c := Vector3.ZERO
			for q in w:
				c += q
			c /= float(w.size())
			var f2 := fc.duplicate()
			f2["w"] = w
			f2["c"] = c
			fs.append(f2)
			sum += c
		var had := (pt.f as Array).size() > 0
		pt["f"] = fs
		if had:
			pt["sum"] = sum
			pt["n"] = fs.size()
		var ds: Array = []
		for d: Dictionary in pt.dec:
			match String(d.k):
				"px":
					if (d.a as Vector3).z <= zc:
						ds.append(d)
				"line":
					var a: Vector3 = d.a
					var b: Vector3 = d.b
					if a.z > zc and b.z > zc:
						continue
					var d2 := d.duplicate()
					if a.z > zc:
						d2["a"] = a.lerp(b, (a.z - zc) / (a.z - b.z))
					elif b.z > zc:
						d2["b"] = b.lerp(a, (b.z - zc) / (b.z - a.z))
					ds.append(d2)
				"poly":
					var w := _clip_poly(d.w, zc)
					if w.size() >= 3:
						var d2 := d.duplicate()
						d2["w"] = w
						ds.append(d2)
				_:
					ds.append(d)
		pt["dec"] = ds


static func _clip_poly(w: PackedVector3Array, zc: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := w.size()
	for i in n:
		var a := w[i]
		var b := w[(i + 1) % n]
		var ina := a.z <= zc
		var inb := b.z <= zc
		if ina:
			out.append(a)
		if ina != inb:
			out.append(a.lerp(b, (a.z - zc) / (a.z - b.z)))
	return out


static func tend_keys() -> Array:
	return [{"hl": Vector3(0.32, -0.1, 1.55), "hr": Vector3(0.34, 0.1, 1.4)}, {"hl": Vector3(0.32, -0.1, 1.35), "hr": Vector3(0.34, 0.1, 1.6)},
		{"bend": 0.2, "hl": Vector3(0.42, -0.15, 1.1), "hr": Vector3(0.42, 0.15, 1.25)}]


static func pick_keys() -> Array:
	return [{"bend": 0.25, "hl": Vector3(0.42, -0.15, 1.0), "hr": Vector3(0.45, 0.12, 1.15)},
		{"bend": 0.3, "hl": Vector3(0.45, -0.12, 0.95), "hr": Vector3(0.45, 0.1, 0.95), "hold": "tom"},
		{"bend": 0.45, "turn": PI * 0.35, "hl": Vector3(0.48, -0.12, 0.6), "hr": Vector3(0.48, 0.12, 0.6), "hold": "tom"}]


## Trolley k for job "wait" (parked on the main path), "tend" (lift up, along the path) or "pick" (lift down, the
## crate on the deck filling) at frame q: {p, lift, crate (fill, -1 none), pose (rider, empty = none), face}.
static func trolley_state(k: int, job: String, q: int, j := 0) -> Dictionary:
	var r: float = TR_R[clampi(k, 0, 1)]
	if job == "wait":
		return {"p": Vector3(TR_F0, r, 0.1), "lift": 0.0, "crate": -1.0, "pose": {}, "face": -PI * 0.5}
	if job == "tend":
		var lift := 0.75 * _ss(float(q) / 2.0)
		var f := TR_F0 if q <= 2 else lerpf(TR_F0, TR_F1, float(q - 2) / float(NT - 3))
		return {"p": Vector3(f, r, 0.1), "lift": lift, "crate": -1.0, "pose": loop_pose(tend_keys(), j, NR), "face": -PI * 0.5}
	var gp := (float(q) + 0.5) / float(NT)
	var fill := float(int(floor(gp * 240.0)) % 10) / 10.0
	return {"p": Vector3(lerpf(TR_F0, TR_F1, float(q) / float(NT - 1)), r, 0.1), "lift": 0.0, "crate": fill,
		"pose": loop_pose(pick_keys(), j, NR), "face": -PI * 0.5}


## Scissor-lift pipe-rail trolley (local frame on the floor between its pipes) with its crate and rider.
static func _trolley(S: Array, T: Dictionary, ts: Dictionary) -> void:
	var pt := M.part(S, 1)
	var lift := float(ts.lift)
	L.bx(pt, T, -0.75, 0.75, -0.3, 0.3, 0.12, 0.22, L.rp(D.ORANGE))
	for fq: float in [-0.6, 0.6]:
		for s: float in [-1.0, 1.0]:
			L.cylr(pt, T, fq, 0.1, s * 0.28 - 0.04, s * 0.28 + 0.04, 0.09, L.rp(D.DARK), 8)
	var top := 0.22 + 1.4 * lift
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.55, s * 0.24, 0.24), Vector3(0.55, s * 0.24, top - 0.02), 0.03, L.rp(D.DARK), 4)
		L.rod(pt, T, Vector3(0.55, s * 0.24, 0.24), Vector3(-0.55, s * 0.24, top - 0.02), 0.03, L.rp(D.DARK), 4)
	L.bx(pt, T, -0.7, 0.7, -0.3, 0.3, top, top + 0.06, L.rp(D.STEEL_D))
	for fq: float in [-0.68, 0.68]:
		for s: float in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(fq, s * 0.28, top), Vector3(fq, s * 0.28, top + 1.0), 0.02, L.rp(D.HAZ), 4)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.68, s * 0.28, top + 1.0), Vector3(0.68, s * 0.28, top + 1.0), 0.02, L.rp(D.HAZ), 4)
	if float(ts.crate) >= 0.0:
		D.crate(S, M.sub(T, Vector3(0.38, 0.0, top + 0.06), PI * 0.5), float(ts.crate))


## Rider feet in world, frame j of the rider's own work loop (NR frames, from the slot's work phase).
static func rider_at(k: int, job: String, q: int, j := 0) -> Array:
	var ts := trolley_state(k, job, q, j)
	return [(ts.p as Vector3) + Vector3(-0.28, 0.0, 0.22 + 1.4 * float(ts.lift) + 0.06), float(ts.face), ts.pose]


## Crate cart trip frame q (-1 waiting): out with a full crate along the main path, round through the door to the
## pallet (0..7), back empty (8..15). {p, yaw (cart front), full, wp (pusher feet), pose}.
static func cart_state(q: int) -> Dictionary:
	if q < 0:
		return {"p": CART0, "yaw": -PI * 0.5, "full": false, "wp": CART0, "wyaw": -PI * 0.5, "pose": {}}
	var pts := PackedVector2Array([Vector2(1.65, 3.0), Vector2(1.65, 1.9)])
	for i in range(1, 7):
		var th := PI - PI * 0.5 * float(i) / 6.0
		pts.append(Vector2(2.35 + 0.7 * cos(th), 1.9 - 0.7 * sin(th)))
	pts.append(Vector2(2.8, 1.2))
	var out := q < NC / 2
	var u := float(q) / float(NC / 2 - 1) if out else 1.0 - float(q - NC / 2) / float(NC / 2 - 1)
	var tot := _poly_len(pts)
	var s := u * tot   # nearly even pace: the pusher's hands stay on the handle
	var p := _poly_at(pts, s)
	var pa := _poly_at(pts, s - 0.3)
	var pb := _poly_at(pts, s + 0.3)
	var yaw := atan2(pb.y - pa.y, pb.x - pa.x)
	# the pusher walks the same path 0.9 m behind the cart, facing it (beyond the path start: straight back along it)
	var wp := _poly_at(pts, s - 0.9)
	var wy := atan2(p.y - wp.y, p.x - wp.x)
	var st := 0.3 * sin(float(q) * PI * 0.5)
	var pose := {"bend": 0.38, "stride": st, "hl": Vector3(0.4, -0.24, 0.98), "hr": Vector3(0.4, 0.24, 0.98)}
	return {"p": Vector3(p.x, p.y, 0.11), "yaw": yaw, "full": out and q < NC / 2 - 1, "wp": Vector3(wp.x, wp.y, 0.11), "wyaw": wy, "pose": pose}


static func gh_spot(k: int, job: String) -> Array:
	match k:
		0:
			return [Vector3(-1.0, -0.975, 0.1), PI * 0.5]
		1:
			return [Vector3(-3.2, 2.925, 0.1), -PI * 0.5]
		2:
			if job == "run":
				return [Vector3(1.65, -1.7, 0.11), PI * 0.5]
			return [Vector3(1.65, -2.2, 0.11), PI * 0.5]
	return [Vector3(4.1, 2.35, 0.09), -PI * 0.5]


static func gh_keys(job: String) -> Array:
	match job:
		"plant":
			return [{"bend": 0.6, "hl": Vector3(0.5, -0.15, 0.78), "hr": Vector3(0.5, 0.15, 0.78), "hold": "seedling"},
				{"bend": 0.7, "crouch": 0.2, "hl": Vector3(0.6, -0.1, 0.8), "hr": Vector3(0.6, 0.1, 0.78), "hold": "seedling"},
				{"bend": 0.3, "hl": Vector3(0.3, -0.2, 0.9), "hr": Vector3(0.3, 0.2, 0.9)},
				{"bend": 0.2, "stride": 0.3, "d": Vector3(0.0, 0.3, 0.0), "hl": Vector3(0.3, -0.2, 0.9), "hr": Vector3(0.3, 0.2, 0.9)}]
		"carry", "run":
			var ks: Array = field_keys("store")
			for i in 3:
				ks[i]["hold"] = "tray" if job == "carry" else "crate0"
			return ks
		"stack":
			return [{"yo": PI, "crouch": 0.4, "bend": 0.6, "hl": Vector3(0.45, -0.2, 0.45), "hr": Vector3(0.45, 0.2, 0.45), "hold": "crate"},
				{"yo": PI * 0.5, "hl": Vector3(0.34, -0.2, 0.98), "hr": Vector3(0.34, 0.2, 0.98), "hold": "crate"},
				{"bend": 0.4, "hl": Vector3(0.5, -0.2, 0.8), "hr": Vector3(0.5, 0.2, 0.8), "hold": "crate"},
				{"hl": Vector3(0.3, -0.2, 0.95), "hr": Vector3(0.3, 0.2, 0.95)},
				{"yo": PI * 0.5}, {"yo": PI}]
	return [{}]


static func gh_worker(k: int, job: String, j: int) -> Array:
	if job == "idle":
		var sp := gh_spot(k, String(GH_JOBS[clampi(k, 0, 3)][0]))
		return [sp[0], sp[1], {}]
	return at_spot(gh_spot(k, job), loop_pose(gh_keys(job), j))


# ================================================================== clearance and motion checks
static func _ob(o: Array, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float, n: String) -> void:
	o.append([minf(f0, f1), maxf(f0, f1), minf(r0, r1), maxf(r0, r1), minf(z0, z1), maxf(z0, z1), n])


## Box surface sample points of a box centred c (ground z0..z1), turned by yaw.
static func _box_pts(out: Array, c: Vector3, yaw: float, hx: float, hy: float, z0: float, z1: float, n: String, step := 0.2) -> void:
	var ca := cos(yaw)
	var sa := sin(yaw)
	var nx := maxi(1, int(ceil(hx * 2.0 / step)))
	var ny := maxi(1, int(ceil(hy * 2.0 / step)))
	var nz := maxi(1, int(ceil((z1 - z0) / step)))
	for ix in nx + 1:
		for iy in ny + 1:
			for iz in nz + 1:
				if not (ix == 0 or ix == nx or iy == 0 or iy == ny or iz == 0 or iz == nz):
					continue
				var x := -hx + 2.0 * hx * ix / nx
				var y := -hy + 2.0 * hy * iy / ny
				out.append([Vector3(c.x + x * ca - y * sa, c.y + x * sa + y * ca, z0 + (z1 - z0) * iz / nz), 0.0, n])


## Box in a local frame (origin o, yaw y): local f0..f1, r0..r1, z0..z1.
static func _lbox(out: Array, o: Vector3, y: float, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float, n: String) -> void:
	var c := Vector3((f0 + f1) * 0.5, (r0 + r1) * 0.5, 0.0)
	var w := Vector3(o.x + c.x * cos(y) - c.y * sin(y), o.y + c.x * sin(y) + c.y * cos(y), 0.0)
	_box_pts(out, w, y, (f1 - f0) * 0.5, (r1 - r0) * 0.5, o.z + z0, o.z + z1, n)


static func _crew_pts(out: Array, w: Array, n: String) -> void:
	var p: Vector3 = w[0]
	var j: Dictionary = w[2]
	var y := float(w[1]) + float(j.get("turn", 0.0))
	var fw := Vector3(cos(y), sin(y), 0)
	var up := Vector3(0, 0, 1)
	var sit := bool(j.get("sit", false))
	var bend := float(j.get("bend", 0.0))
	var crouch := float(j.get("crouch", 0.0))
	var hip := p if sit else p + up * (0.92 - 0.34 * crouch) - fw * (0.08 * bend + 0.1 * crouch)
	var sp := up * cos(bend * 1.1) + fw * sin(bend * 1.1)
	var chest := hip + sp * 0.5
	for i in 5:
		out.append([hip.lerp(chest + sp * 0.3, i / 4.0), 0.17, n + " body"])
	if not sit:
		var sd := Vector3(-sin(y), cos(y), 0)
		for s: float in [-1.0, 1.0]:
			out.append([p + sd * 0.12 * s + up * 0.14, 0.08, n + " foot"])
	for hd: Vector3 in hand_pts(p, y, j):
		out.append([hd, 0.04, n + " hand"])


static func _gap(pt: Vector3, rad: float, o: Array) -> float:
	var dx := maxf(maxf(float(o[0]) - pt.x, pt.x - float(o[1])), 0.0)
	var dy := maxf(maxf(float(o[2]) - pt.y, pt.y - float(o[3])), 0.0)
	var dz := maxf(maxf(float(o[4]) - pt.z, pt.z - float(o[5])), 0.0)
	var d := sqrt(dx * dx + dy * dy + dz * dz)
	if d > 0.0:
		return d - rad
	var pen := minf(minf(minf(pt.x - float(o[0]), float(o[1]) - pt.x), minf(pt.y - float(o[2]), float(o[3]) - pt.y)), minf(pt.z - float(o[4]), float(o[5]) - pt.z))
	return -pen - rad


## Oriented box [origin, yaw, f0, f1, r0, r1, z0, z1, name] as an axis box in its own frame, with the point moved in.
static func _ogap(pt: Vector3, rad: float, b: Array) -> float:
	var o: Vector3 = b[0]
	var y := float(b[1])
	var d := pt - o
	var lp := Vector3(d.x * cos(y) + d.y * sin(y), -d.x * sin(y) + d.y * cos(y), d.z)
	return _gap(lp, rad, [b[2], b[3], b[4], b[5], b[6], b[7], b[8]])


## Points against axis boxes (obs) and oriented boxes (obx). Hands may touch what the worker works on (skip names).
static func _test(res: Dictionary, pts: Array, obs: Array, obx: Array, where: String, skip := []) -> void:
	for p: Array in pts:
		var nm := String(p[2])
		var handy := nm.ends_with(" hand")
		for o: Array in obs + obx:
			if handy and skip.has(String(o[o.size() - 1])):
				continue
			res.n = int(res.n) + 1
			var g := _ogap(p[0], float(p[1]), o) if o[0] is Vector3 else _gap(p[0], float(p[1]), o)
			if g < float(res.worst):
				res.worst = g
				res.at = "%s v %s, %s" % [nm, o[o.size() - 1], where]
			if g < -0.01:
				res.fail = int(res.fail) + 1
				var key := "%s|%s|%s" % [nm, o[o.size() - 1], where.get_slice(" frame", 0)]
				if res.has(key):
					continue
				res[key] = true
				if (res.lines as Array).size() < 30:
					(res.lines as Array).append("FARM12A_CONTACT %s v %s gap %.3f %s" % [nm, o[o.size() - 1], g, where])


static func _bx_pts(b: Array) -> Array:
	var out: Array = []
	_lbox(out, b[0], float(b[1]), float(b[2]), float(b[3]), float(b[4]), float(b[5]), float(b[6]), float(b[7]), String(b[8]))
	return out


# ------------------------------------------------------------------ field
static func _field_obs(stack: int, parked: String) -> Array:
	var o: Array = []
	_ob(o, -9.6, -7.16, -9.5, -3.44, 0.0, 2.67, "cold store")
	_ob(o, -9.45, -7.3, -9.85, -9.5, 0.0, 2.4, "fridge unit")
	_ob(o, REEL_F - 1.15, REEL_F + 1.3, -1.25, 1.25, 0.0, 2.3, "hose reel")
	for f: float in [-9.55, -4.75]:
		for r: float in [2.3, 5.9, 9.55]:
			_ob(o, f - 0.08, f + 0.08, r - 0.08, r + 0.08, 0.0, 3.6, "shed post")
	_ob(o, -9.7, -9.55, 2.2, 9.7, 0.0, 3.5, "shed wall")
	_ob(o, -9.7, -4.65, 9.55, 9.7, 0.0, 3.0, "shed wall")
	_ob(o, -9.75, -4.55, 2.1, 9.8, 3.0, 3.7, "shed roof")
	_ob(o, -4.34, -4.26, -9.24, -9.16, 0.0, 4.35, "station mast")
	_ob(o, -4.6, -4.0, -9.45, -8.95, 1.95, 2.06, "solar panel")
	for i in mini(stack, FSMAX):
		var c := stack_at(i)
		_ob(o, c.x - 0.6, c.x + 0.6, c.y - 0.5, c.y + 0.5, c.z, c.z + 0.84, "stacked bin")
	if parked.contains("trail"):
		_ob(o, SHED_X.x - 4.45, SHED_X.x, SHED_X.y - 1.15, SHED_X.y + 1.15, 0.0, 1.6, "parked trailer")
	if parked.contains("plant"):
		_ob(o, SHED_P.x - 1.65, SHED_P.x, SHED_P.y - 0.95, SHED_P.y + 0.95, 0.0, 1.25, "parked planter")
	if parked.contains("tractor"):
		_ob(o, SHED_T.x - 2.6, SHED_T.x + 0.95, SHED_T.y - 0.95, SHED_T.y + 0.95, 0.0, 2.6, "parked tractor")
	return o


static func _tractor_boxes(o: Vector3, y: float, lift: float, with_bin: bool) -> Array:
	var qz := 0.38 + 1.9 * lift
	var qx := 3.0 - 0.35 * lift
	var out: Array = [[o, y, -0.95, 2.6, -0.95, 0.95, 0.05, 2.6, "tractor"], [o, y, 2.6, qx + 1.1, -0.62, 0.62, qz, qz + 0.85, "loader forks"]]
	if with_bin:
		out.append([o, y, qx, qx + 1.2, -0.5, 0.5, qz + 0.06, qz + 0.9, "bin on forks"])
	return out


## The machine's oriented boxes at stage kind "plant" / "harvest" pass frame q.
static func pass_boxes(kind: String, q: int) -> Array:
	var tp := tractor_pose(q)
	var out := _tractor_boxes(tp[0], float(tp[1]), 0.3, false)
	if kind == "plant":
		var hp := hitch_pose(q, 0.8)
		out.append([hp[0], hp[1], -1.65, 0.0, -0.95, 0.95, 0.02, 1.25, "planter"])
	else:
		var hp := hitch_pose(q, 2.6)
		out.append_array(trailer_boxes(hp[0], float(hp[1])))
	return out


static func trailer_boxes(o: Vector3, y: float) -> Array:
	return [[o, y, -4.45, -0.85, -1.15, 1.15, 0.05, 1.6, "trailer"], [o, y, -2.95, -2.35, -2.75, -0.3, 0.0, 1.85, "boom"],
		[o, y, -3.0, -2.3, 0.2, 0.9, 0.72, 2.6, "packer"]]


static func clear(id: String) -> Dictionary:
	var res := {"worst": 1e9, "at": "", "fail": 0, "lines": [], "n": 0}
	if id == "a_field_farm":
		_clear_field(res)
	else:
		_clear_glass(res)
	return res


static func _clear_field(res: Dictionary) -> void:
	# planting: tractor and planter along the passes; carriers and the store hand on foot
	var swept: Array = []
	for q in NQ:
		var bx := pass_boxes("plant", q)
		swept.append_array(bx)
		var pts: Array = []
		for b: Array in bx:
			pts.append_array(_bx_pts(b))
		_test(res, pts, _field_obs(FSMAX, "trail"), [], "plant frame %d" % q)
	for k: int in [2, 5, 6, 7, 4]:
		var job := "store" if k == 4 else "carry"
		for j in JF:
			var pts: Array = []
			_crew_pts(pts, field_worker(k, job, j), "slot %d %s" % [k, job])
			_test(res, pts, _field_obs(FSMAX, "trail"), swept, "frame %d" % j)
	# watering: the gun cart along the lane; hoers
	var gsw: Array = []
	for q in range(-1, NG):
		var b: Array = [Vector3(gun_f(q), GUN_R, 0.03), PI, -0.55, 0.75, -0.6, 0.6, 0.0, 1.6, "gun cart"]
		gsw.append(b)
		_test(res, _bx_pts(b), _field_obs(FSMAX, "trail plant tractor").filter(func(o): return String(o[6]) != "hose reel"), [], "gun frame %d" % q)
	for k: int in [1, 2, 3, 5, 6, 7, 4]:
		var job := "store" if k == 4 else "hoe"
		for j in JF:
			var pts: Array = []
			_crew_pts(pts, field_worker(k, job, j), "slot %d %s" % [k, job])
			_test(res, pts, _field_obs(FSMAX, "trail plant tractor"), gsw, "frame %d" % j)
	# harvest: tractor and trailer along the passes, the loader trips to the stack; cutters, store hand
	swept = []
	for q in NQ:
		var bx := pass_boxes("harvest", q)
		swept.append_array(bx)
		var pts: Array = []
		for b: Array in bx:
			pts.append_array(_bx_pts(b))
		_test(res, pts, _field_obs(FSMAX, "plant"), [], "harvest frame %d" % q)
	for n in FSMAX:
		var hp := hitch_pose(qf_of(n), 2.6)
		var tb := trailer_boxes(hp[0], float(hp[1]))
		for m in NL + NB:
			var ls := lift_state(n, m) if m < NL else back_state(n, m - NL)
			var bx := _tractor_boxes(ls.p, float(ls.yaw), float(ls.lift), bool(ls.bin))
			swept.append_array(bx)
			var pts: Array = []
			for b: Array in bx:
				pts.append_array(_bx_pts(b))
			_test(res, pts, _field_obs(n if m < NL + 10 else n + 1, "plant"), tb if (m >= 2 and m < NL + NB - 2) else [], "lift %d %s frame %d" % [n, "out" if m < NL else "back", m % NL if m < NL else m - NL])
	for k: int in [1, 3, 5, 6, 7, 4]:
		var job := "store" if k == 4 else "cut"
		for j in JF:
			var pts: Array = []
			_crew_pts(pts, field_worker(k, job, j), "slot %d %s" % [k, job])
			_test(res, pts, _field_obs(FSMAX, "plant"), swept, "frame %d" % j)
	# a worker alone, by hand
	for job: String in FIELD_JOBS[0]:
		for j in JF:
			var pts: Array = []
			_crew_pts(pts, field_worker(0, job, j), "alone %s" % job)
			_test(res, pts, _field_obs(FSMAX, "trail plant tractor"), [], "frame %d" % j)
	_test(res, _bx_pts([HAND_BIN, PI * 0.5, -0.6, 0.6, -0.5, 0.5, 0.0, 0.85, "hand bin"]), _field_obs(FSMAX, "trail plant tractor"), [], "hand bin")


# ------------------------------------------------------------------ greenhouse
static func row_top(st: int) -> float:
	var g: float = GST[clampi(st, 0, 3)]
	if g < 0.15:
		return 1.12
	return lerpf(1.6, 3.5, clampf((g - 0.3) / 0.6, 0.0, 1.0)) + 0.15


static func _gh_obs(st: int, feet: bool) -> Array:
	var o: Array = []
	for rc: float in [-3.9, -1.95, 0.0, 1.95, 3.9]:
		_ob(o, -5.5, 1.0, rc - 0.42, rc + 0.42, 0.1, row_top(st), "row")
	if feet:
		for pc: float in PATHS:
			for s: float in [-1.0, 1.0]:
				_ob(o, -5.55, 1.05, pc + s * 0.28 - 0.03, pc + s * 0.28 + 0.03, 0.11, 0.17, "pipe")
	for fq: float in [-5.85, -1.8, 2.2]:
		for r: float in [-5.85, -1.95, 1.95, 5.85]:
			_ob(o, fq - 0.05, fq + 0.05, r - 0.05, r + 0.05, 0.1, 4.0, "column")
		_ob(o, fq - 0.04, fq + 0.04, -5.85, 5.85, 3.72, 3.8, "truss chord")
	_ob(o, -5.9, 2.25, -5.9, -5.8, 0.0, 4.0, "side wall")
	_ob(o, -5.9, 2.25, 5.8, 5.9, 0.0, 4.0, "side wall")
	_ob(o, -5.9, -5.8, -5.9, 5.9, 0.0, 4.0, "end wall")
	_ob(o, 2.15, 2.25, -5.85, 0.45, 0.0, 4.0, "door wall")
	_ob(o, 2.15, 2.25, 1.95, 5.85, 0.0, 4.0, "door wall")
	_ob(o, 2.15, 2.25, 0.45, 1.95, 2.24, 4.0, "door lintel")
	_ob(o, 2.3, 5.85, -5.85, -1.0, 0.0, 3.42, "head house")
	_ob(o, 3.65, 5.55, 3.65, 5.55, 0.0, 3.6, "buffer tank")
	_ob(o, 2.3, 4.0, 3.84, 3.96, 0.44, 0.56, "tank pipe")
	_ob(o, GPAL.x - 0.6, GPAL.x + 0.6, GPAL.y - 0.5, GPAL.y + 0.5, 0.0, 0.62, "pallet stack")
	return o


static func trolley_box(k: int, job: String, q: int) -> Array:
	var ts := trolley_state(k, job, q)
	return [ts.p, 0.0, -0.75, 0.75, -0.3, 0.3, 0.0, 0.22 + 1.4 * float(ts.lift) + 1.06, "trolley"]


static func cart_box(q: int) -> Array:
	var cs := cart_state(q)
	return [cs.p, cs.yaw, -0.68, 0.65, -0.35, 0.35, -0.11, 1.05, "crate cart"]


static func _clear_glass(res: Dictionary) -> void:
	var parked: Array = [trolley_box(0, "wait", 0), trolley_box(1, "wait", 0), cart_box(-1)]
	for k in 4:
		for job: String in GH_JOBS[k]:
			if job == "run":
				continue
			for j in JF:
				var pts: Array = []
				_crew_pts(pts, gh_worker(k, job, j), "slot %d %s" % [k, job])
				_test(res, pts, _gh_obs(0, true), parked, "stage 0 frame %d" % j, ["row", "pallet stack"])
	var cart_sw: Array = []
	for q in NC:
		var cb := cart_box(q)
		cart_sw.append(cb)
		var pts := _bx_pts(cb)
		var cs := cart_state(q)
		_crew_pts(pts, [cs.wp, cs.wyaw, cs.pose], "cart pusher")
		_test(res, pts, _gh_obs(2, false).filter(func(o): return String(o[6]) != "pallet stack" or q != NC / 2 - 1), [], "cart frame %d" % q)
	for st: int in [2, 3]:
		var sw: Array = cart_sw.duplicate()
		for k in 2:
			var job := "pick" if st == 3 and k == 0 else "tend"
			for q in NT:
				var tb := trolley_box(k, job, q)
				sw.append(tb)
				var pts := _bx_pts(tb)
				_test(res, pts, _gh_obs(st, false), [], "trolley %d %s frame %d" % [k, job, q])
				var rp: Array = []
				_crew_pts(rp, rider_at(k, job, q), "rider %d %s" % [k, job])
				_test(res, rp, _gh_obs(st, false), [], "frame %d" % q, ["row"])
		for k: int in [2, 3]:
			var job := "run" if k == 2 else "stack"
			for j in JF:
				var pts: Array = []
				_crew_pts(pts, gh_worker(k, job, j), "slot %d %s" % [k, job])
				_test(res, pts, _gh_obs(st, true), sw, "stage %d frame %d" % [st, j], ["pallet stack"])


# ------------------------------------------------------------------ frame steps
static func _step(a: Array, b: Array) -> Array:
	var pa := hand_pts(a[0], float(a[1]) + float((a[2] as Dictionary).get("turn", 0.0)), a[2])
	var pb := hand_pts(b[0], float(b[1]) + float((b[2] as Dictionary).get("turn", 0.0)), b[2])
	var h := maxf((pa[0] as Vector3).distance_to(pb[0]), (pa[1] as Vector3).distance_to(pb[1]))
	var ya := float(a[1]) + float((a[2] as Dictionary).get("turn", 0.0))
	var yb := float(b[1]) + float((b[2] as Dictionary).get("turn", 0.0))
	return [h, absf(rad_to_deg(angle_difference(ya, yb)))]


static func _rel(keys: Array, q: int, n: int) -> Array:
	return [Vector3.ZERO, 0.0, loop_pose(keys, q, n)]


## Largest step between consecutive frames: machines (m), worker hands (m, riders relative to their machine), worker
## turn (deg). Limits 1.25 m, 0.45 m, 50 deg.
static func motion(id: String) -> Dictionary:
	var mach := 0.0
	var hand := 0.0
	var turn := 0.0
	var hand_at := ""
	var loops: Array = []   # [name, Callable(j) -> worker, frames]
	if id == "a_field_farm":
		for q in NQ - 1:
			mach = maxf(mach, (tractor_pose(q)[0] as Vector3).distance_to(tractor_pose(q + 1)[0]))
			for back: float in [0.8, 2.6]:
				mach = maxf(mach, (hitch_pose(q, back)[0] as Vector3).distance_to(hitch_pose(q + 1, back)[0]))
		for q in NG - 1:
			mach = maxf(mach, absf(gun_f(q) - gun_f(q + 1)))
		for n in FSMAX:   # bin trip: hitch stop -> out -> set down -> back -> hitch stop, no jump anywhere
			var chain: Array = [tractor_pose(qf_of(n))[0]]
			for m in NL:
				chain.append(lift_state(n, m).p)
			for m in NB:
				chain.append(back_state(n, m).p)
			chain.append(tractor_pose(qf_of(n))[0])
			for i in chain.size() - 1:
				mach = maxf(mach, (chain[i] as Vector3).distance_to(chain[i + 1]))
		for k in 8:
			for job: String in FIELD_JOBS[k]:
				var kk := k
				var jb := job
				loops.append(["slot %d %s" % [k, job], func(j): return field_worker(kk, jb, j), JF])
		loops.append(["planter rider", func(j): return _rel(rider_keys(), j, NR), NR])
		loops.append(["packer", func(j): return [Vector3.ZERO, 0.0, packer(0, j)[2]], NR])
	else:
		for k in 2:
			for job: String in (["tend", "pick"] if k == 0 else ["tend"]):
				for q in NT - 1:
					var a := trolley_state(k, job, q)
					var b := trolley_state(k, job, q + 1)
					mach = maxf(mach, (a.p as Vector3).distance_to(b.p) + 1.4 * absf(float(a.lift) - float(b.lift)))
				var kj := job
				loops.append(["rider %s" % job, func(j): return [Vector3.ZERO, -PI * 0.5, trolley_state(0, kj, 5, j).pose], NR])
		for q in NC:
			mach = maxf(mach, (cart_state(q).p as Vector3).distance_to(cart_state((q + 1) % NC).p))
		loops.append(["cart pusher", func(j): return _cart_w(j), NC])
		for k in 4:
			for job: String in GH_JOBS[k]:
				var kk := k
				var jb := job
				loops.append(["slot %d %s" % [k, job], func(j): return gh_worker(kk, jb, j), JF])
	for lp: Array in loops:
		var fn: Callable = lp[1]
		for j in int(lp[2]):
			var r := _step(fn.call(j), fn.call(j + 1))
			if float(r[0]) > hand:
				hand = float(r[0])
				hand_at = "%s frame %d" % [lp[0], j]
			turn = maxf(turn, float(r[1]))
	var fail := (1 if mach > 1.25 else 0) + (1 if hand > 0.45 else 0) + (1 if turn > 50.0 else 0)
	return {"mach": mach, "hand": hand, "hand_at": hand_at, "turn": turn, "fail": fail}


static func _cart_w(j: int) -> Array:
	var cs := cart_state(posmod(j, NC))
	return [cs.wp, cs.wyaw, cs.pose]
