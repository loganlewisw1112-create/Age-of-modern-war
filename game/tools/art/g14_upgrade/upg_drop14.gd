extends RefCounted
## G13 slice 7: the troop drop of the QRF Insert VTOL and the rescue hoist of the Medevac Hook on their redrawn models.
## Both are their own animation (sheet columns deploy12_0 .. 14 and hoist12_0 .. 13; owner 2026-12-08 / 09: never in a base picture): the
## map shows them only while the simulation runs a drop or a lift (presentation/view/veh_anim61.gd). The steps of both are the approved
## ones of tools/art/g12_roster_models_veh.gd (vtol_deploy12, hook_hoist12); only the hatch, the beam and the hoist fit the new hulls.
## A pose carries beside those steps: hz lift of the hover (model metres), gz the ground under it (model z), dk the model's scale,
## ox how many px the pipeline moves the picture sideways: rope feet and litter stand on the simulation's points in every heading.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const RV = preload("res://tools/art/g12_roster_models_veh.gd")
const U = preload("upg_models.gd")
const CABIN := Color8(26, 28, 28)
const LEAF := Color8(92, 100, 90)
const BEAM_D := Vector3(1.75, 1.12, 1.22)   # VTOL: foot of the rope beam at the head of the door
const BEAM_E := Vector2(0.05, 2.35)         # ... its end, swung out aft over the sponson, clear of it
const ARM_D := Vector3(1.5, -1.1, 1.18)     # Hook: the hoist arm swings out of the cabin at the head of the door
## The VTOL holds its nose a little high in the rope hover (rad): the long nose and its probe then stay clear of the near rope foot
## in the heading that comes towards the viewer.
const HOVER_UP := {"a_cg_qrf_vtol": 0.06}
const LIFTS := {"a_cg_qrf_vtol": "deploy12", "a_cg_medevac_hook": "hoist12"}


## The poses of a unit's own lift frames: {column: pose}. off = the px the pipeline moves its picture (g12_rb.gd _fit).
static func frames(id: String, u: Dictionary, off: Vector2) -> Dictionary:
	var o := {}
	if not LIFTS.has(id):
		return o
	var k := float(u.get("scale", 1.0))
	var ps: Array = RV.vtol_deploy12() if id == "a_cg_qrf_vtol" else RV.hook_hoist12()
	for i in ps.size():
		var p: Dictionary = (ps[i] as Dictionary).duplicate(true)
		p["hz"] = float(p.hz) / k
		p["dk"] = k
		p["hup"] = float(HOVER_UP.get(id, 0.0))
		p["ox"] = off.x
		p["gz"] = (RV.GZ12 + off.y / M.ZP) / k - float(u.get("up", 0.0)) - float(p.hz)
		p["rot"] = 0.13 * i
		o["%s_%d" % [LIFTS[id], i]] = p
	return o


## The hull of a lift frame hovers higher than in a base picture.
static func lift(T: Dictionary, a: Dictionary) -> Dictionary:
	return M.sub(T, Vector3(0, 0, float(a.hz)), 0.0, float(a.get("hup", 0.0))) if a.has("hz") else T


## Model (x, y) of the simulation's point sim (metres from the middle of the craft at its heading) under pose T.
static func foot(T: Dictionary, a: Dictionary, sim: Vector2) -> Vector2:
	var d: Vector3 = M.wm(T, Vector3(1, 0, 0)) - M.wm(T, Vector3.ZERO)
	var yaw := atan2(d.y, d.x)
	var tw := yaw - roundf(yaw / (PI / 4.0)) * (PI / 4.0)   # headings 1 and 5 are drawn turned a little further
	var k := float(a.get("dk", 1.0))
	var ox := float(a.get("ox", 0.0)) / (16.0 * k)
	return sim.rotated(-tw) / k + Vector2(-ox, ox).rotated(-yaw)


## A point given under the level hover, in the coordinates of the hull that holds its nose high.
static func level(a: Dictionary, p: Vector3) -> Vector3:
	var e := float(a.get("hup", 0.0))
	return Vector3(p.x * cos(e) + p.z * sin(e), p.y, p.z * cos(e) - p.x * sin(e))


## An open sliding door on side s: the dark cabin, and the leaf pushed aft along its rail by dr of its width.
static func door(pt: Dictionary, T: Dictionary, s: float, x0: float, x1: float, z0: float, z1: float, y: float, dr: float) -> void:
	var nl := Vector3(0, s, 0)
	var w := (x1 - x0) * dr
	M.dpoly(pt, T, [Vector3(x1 - w, s * y, z1), Vector3(x1, s * y, z1), Vector3(x1, s * y, z0), Vector3(x1 - w, s * y, z0)], CABIN, nl)
	var yl := s * (y + 0.07)
	var a := x0 - w
	var b := x1 - w
	M.dpoly(pt, T, [Vector3(a, yl, z1), Vector3(b, yl, z1), Vector3(b, yl, z0), Vector3(a, yl, z0)], LEAF, nl)
	U._rect(pt, T, [Vector3(b, yl, z1), Vector3(a, yl, z1), Vector3(a, yl, z0), Vector3(b, yl, z0)], U.DARK, nl)
	var m := (a + b) * 0.5
	U._pane(pt, T, [Vector3(m + 0.5, yl, z1 - 0.15), Vector3(m - 0.5, yl, z1 - 0.15), Vector3(m - 0.5, yl, z1 - 0.75), Vector3(m + 0.5, yl, z1 - 0.75)], Vector3(m, 0, z1 - 0.6), false)
	M.dline(pt, T, Vector3(x1 + 0.1, s * (y + 0.02), z1 + 0.12), Vector3(x0 - (x1 - x0), s * (y + 0.02), z1 + 0.12), U.STEEL_D, nl)


# ------------------------------------------------------------------ QRF Insert VTOL: one rope from each side door
static func ropes(S: Array, T: Dictionary, a: Dictionary) -> void:
	for s: float in [1.0, -1.0]:
		var pt := M.part(S, 1.05)
		door(pt, T, s, 1.6, 3.6, -0.85, 1.1, 1.13, clampf(float(a.get("dr", 0.0)), 0.0, 1.0))
		if float(a.get("bar", 0.0)) > 0.0:
			_rope(M.part(S, 2.0), T, a, s)


static func _rope(pt: Dictionary, T: Dictionary, a: Dictionary, s: float) -> void:
	var f2 := foot(T, a, Vector2(RV.BAR12_X, RV.BAR12_Y * s))
	var fl := level(a, Vector3(f2.x, f2.y, float(a.gz)))
	var base := Vector3(BEAM_D.x, BEAM_D.y * s, BEAM_D.z)
	var be := Vector3(BEAM_E.x, BEAM_E.y * s, BEAM_D.z + 0.1)
	L.rod(pt, T, base, be, 0.07, L.rp(U.STEEL_D), 4)                                        # rope beam, its brace and the ring at its end
	L.rod(pt, T, base + Vector3(-0.9, 0, 0.05), base.lerp(be, 0.6), 0.04, L.rp(U.STEEL_D), 3)
	M.dpx(pt, T, be + Vector3(0, 0, 0.08), U.HAZ, Vector3(0, 0, 1))
	var rope := clampf(float(a.get("rope", 0.0)), 0.0, 1.0)
	if rope <= 0.0:
		return
	var rel := clampf(float(a.get("rel", 0.0)), 0.0, 1.0)
	var rsw := float(a.get("rsw", 0.0))
	var rbw := float(a.get("rbw", 0.0))
	var swr := float(a.get("rswr", -0.8 * rsw))
	var bwr := float(a.get("rbwr", -0.7 * rbw))
	var sw := rsw if s > 0.0 else swr
	var bo := rbw if s > 0.0 else bwr
	var far := RV.rope12_far(T, s)                                                          # side-on: swung the other way from the near rope, fainter
	var nsg := 1.0
	if far:
		nsg = -1.0 if (0.3 * rsw + 0.45 * rbw if s < 0.0 else 0.3 * swr + 0.45 * bwr) < 0.0 else 1.0
	var span := be.z - fl.z
	var gnd := rope >= 1.0 and rel <= 0.0                                                   # the foot is on the ground: it stays there
	var n := 10
	var pts: Array = []
	for i in n + 1:
		var u := float(i) / n
		var h := rel + rope * (1.0 - rel) * u                                               # how far below the beam
		var p := be.lerp(fl, h)
		var w := 2.2 * u * (1.0 - u) if gnd else u * sqrt(u)
		var ke := 1.0 - u if gnd else 1.0
		var bw := bo * sin(PI * u)
		var dx := 0.55 * sw * w + 0.1 * sin(u * 5.0 + sw * 2.0) * u * ke + 0.45 * bw
		if far:
			dx = 0.1 * sin(u * 5.0 + sw * 2.0) * u * ke - nsg * RV.FAR12_BOW * (sin(PI * u) if gnd else u * sqrt(u))
		p += Vector3(dx, s * (0.3 * sw * w + 0.06 * sin(u * 4.0 - sw) * u * ke - 0.3 * bw), 0.0)
		if rope < 1.0 and u > 0.75:                                                         # thrown: its end still coiled
			var c := (u - 0.75) * 4.0
			p += Vector3(0.35 * sin(c * 4.0), s * 0.3 * (1.0 - cos(c * 4.0)), 0.25 * c)
		p.z = maxf(p.z, fl.z)
		pts.append(p)
	if gnd or rel > 0.0:                                                                    # the tail lies on the ground
		var e: Vector3 = pts[n]
		pts.append(Vector3(e.x + 0.5 + 0.4 * rel, e.y + s * (0.45 + 0.6 * rel), fl.z))
		pts.append(Vector3(e.x + 0.75 + 0.4 * rel, e.y + s * (1.0 + 0.6 * rel), fl.z))
		if rel > 0.0:
			pts.append(Vector3(e.x - 0.3, e.y + s * (1.0 + 0.8 * rel), fl.z))
	var rc := Color(RV.ROPE12, RV.FAR12_A) if far else RV.ROPE12
	for i in pts.size() - 1:
		M.dline(pt, T, pts[i], pts[i + 1], rc)
	for v in (a.get("men" if s > 0.0 else "menr", []) as Array):                            # at most one man on a rope
		var ue := clampf(1.0 - RV.MAN12_ROPE / maxf(span, 0.1), 0.05, 1.0)                  # his hands here: feet on the ground
		var u := ue if float(v) >= RV.man12_step(3) else clampf(0.02 + float(v) * 0.86, 0.0, ue)   # the last step: feet on the ground
		var i := clampi(int(floor(u * n)), 0, n - 1)
		var hp: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], u * n - float(i))
		if gnd and u >= ue:                                                                 # last step: he stands there the next tick
			hp = Vector3(fl.x, fl.y, hp.z)
		RV._rope_man12(pt, T, hp, s)


# ------------------------------------------------------------------ Medevac Hook: hoist arm, cable, litter
## The simulation lets the litter down on the side away from the hoist stowed outside, so the cabin's own arm on that side does the lift.
static func hoist(S: Array, T: Dictionary, a: Dictionary) -> void:
	door(M.part(S, 1.05), T, -1.0, 1.2, 3.6, -0.8, 1.2, 1.2, clampf(float(a.get("dr", 0.0)), 0.0, 1.0))
	if float(a.get("arm", 0.0)) <= 0.0:
		return
	var pa := M.part(S, 1.9)     # arm and drum: below the rotor disc, seen through it like the hull
	var pt := M.part(S, 2.0)
	pt["obj"] = M.OVER_DISC      # the thin wire and the litter are not washed out by the rotor disc turning above them
	var inn := clampf(float(a.get("inn", 0.0)), 0.0, 1.0)
	var f2 := foot(T, a, RV.HOOK12_FOOT)
	var fl := Vector3(f2.x, f2.y, float(a.gz) + 0.12)
	var be := Vector3(fl.x, fl.y, 1.42).lerp(Vector3(1.9, -1.5, 1.3), 0.7 * inn)
	L.rod(pa, T, ARM_D, be, 0.09, L.rp(U.STEEL_D), 5)
	L.rod(pa, T, ARM_D + Vector3(0.7, 0, 0), ARM_D.lerp(be, 0.55), 0.05, L.rp(U.STEEL), 3)
	L.cylr(pa, T, be.x, be.z, be.y - 0.2, be.y + 0.2, 0.18, L.rp(RV.OCHRE), 8)              # hoist drum at the end of the arm
	var head := be + Vector3(0, 0, -0.2)
	var spn := float(a.get("spn", 0.0))
	var cas := float(a.get("cas", 0.0)) > 0.0
	if inn > 0.0:                                                                           # swung in to the sill, feet first
		var li := Vector3(2.2, -1.5, -0.45)
		M.dline(pt, T, head, li + Vector3(0, 0, 0.55), RV.HOOK12_CORE)
		RV._litter(pt, T, li, PI * 0.5, cas, li + Vector3(0, 0, 0.55))
		return
	var lit := clampf(float(a.get("lit", 0.0)), 0.0, 1.0)
	var sw := float(a.get("csw", 0.0))
	var lc := Vector3(head.x, head.y, head.z - 0.75).lerp(fl, lit)
	if lit < 1.0:                                                                           # the wash swings it outward, most at mid-cable
		lc += Vector3(0.25 * sw, -0.35 * absf(sw), 0.0) * (4.0 * lit * (1.0 - lit) + 0.25 * lit)
	var ring := lc + Vector3(0, 0, 0.55)
	var n := clampi(int(head.distance_to(ring) * 1.6), 1, 10)
	var pts: Array = []
	for i in n + 1:
		var u := float(i) / n
		var bw := (0.3 if lit >= 1.0 else 0.5) * sw * sin(PI * u) + 0.12 * sw * sin(TAU * u)
		pts.append(head.lerp(ring, u) + Vector3(bw, -0.5 * absf(bw), 0.0))
	for i in n:                                                                             # one px of light steel; dark only at the hook
		M.dline(pt, T, pts[i], pts[i + 1], Color8(34, 34, 32) if i == n - 1 and n > 2 else RV.HOOK12_CORE)
	# beside the hull the litter hangs fore and aft, clear of the sponson; below it the wash turns it
	RV._litter(pt, T, lc, PI * 0.5 - 1.1 * clampf((lit - 0.35) / 0.5, 0.0, 1.0) + 0.12 * spn, cas, ring)
