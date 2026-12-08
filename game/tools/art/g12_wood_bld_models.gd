extends RefCounted
## G12 timber buildings in the game: the three approved wood buildings (tools/art/g12_wood_models.gd yard_a, sawmill_b,
## camp_x; sheets docs/g12/contact/wood/, approved 2026-12-06) split into the scene that never moves and the parts the
## view draws on top from the sim's timber state (wood12b 2026-12-06; yard work and layering wood12pb 2026-12-06).
## Owner notes 2026-12-06: "the unmanned pedestal crane lifts each log from truck and/or stacking pile at lumber yard TO
## the saw/cutting table(s)", "make sure ALL lumber crane animations are smoooth ... no running into lumber buildings or
## roofs", "i want 5-7 timber per log".
## Parts (each drawn alone over the static scene; the generator keeps only the pixels each part shows):
##   static            ground, sheds, roofs, saw bed, pedestal, office ... (what never moves)
##   pile n            n logs on the pile, slot by slot (pile_slots); the vehicle's own crane drops each log on its slot
##   saw bd j k        the log on the saw table giving bd boards (5, 6, 7: thicker logs give more), j boards already
##                     off, k = 0..KS-1 frame of the pass (0-5 the saw runs along the log, 6-7 the board goes onto the
##                     bundle while the saw runs back); bd 0 = no log, the saw parked
##   w1 k / w2 k       the sawyer working the saw / the second worker (the driver helping) taking the board off
##   bundle m u        sawn boards in sticker-separated bundles: m boards in the bundle being filled, u = 1 a full
##                     bundle strapped under it (a second full one is taken away with the first)
##   dev frame         the yard's unmanned transfer device (Human A pedestal knuckle-boom crane, Human B pedestal log
##                     loader, Shadow rolling gantry with a chain hoist) in one of NF frames of its cycle
## Metres; f = forward, r = right, z = up; +f = lower right of the screen, +r = lower left (tools/art/g12_lib.gd: 4 m per
## 64x32 tile). Obstacles: while _rec is on, the static scene records boxes and capsules in OBS for the clearance check.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const WM = preload("res://tools/art/g12_wood_models.gd")
const WU = preload("res://tools/art/g12_wood_units_models.gd")

## [def id, footprint tiles, side letter, model key]
const LIST := [["a_timber_yard", 4, "a", "yard"], ["b_sawmill", 4, "b", "mill"], ["x_cutters_camp", 3, "x", "camp"]]
## Vehicle parking spot in the lane (metres from the footprint centre, building frame, vehicle heading +f), as on the
## approved sheets; the sim parks its vehicle there (Timber12.dock). The vehicle sprite stands on the ground (z 0).
const PARK := {"a_timber_yard": Vector3(1.6, 4.05, 0.0), "b_sawmill": Vector3(2.6, 5.2, 0.0), "x_cutters_camp": Vector3(0.6, 3.35, 0.0)}

const KS := 8             # frames of one board pass
const CUTK := 6           # of them, the saw cutting
const NF := 47            # device frames per cycle, picked from the sim's phase: the cycle is 48 ticks at Human A and B (xfer 2.4 s at 20 ticks a second), 52 at Shadow (2.6 s)
## Device frames per segment of the sim's cycle: [0, pick) 16, [pick, hold) 14, [hold, drop) 5, [drop, 1) 12.
const SEG := [16, 14, 5, 12]
const SLOT0 := 10         # frames 10..17 depend on the log's slot (reaching down, gripping, lifting it out)
const SLOT1 := 17
const OBJ := 9            # object id of the part being drawn (render_z id buffer)
const BD := [5, 6, 7]
## One log size per building (wood12pb4): the log on the saw table and the carried log from the swing on are the
## mean of the yard's own logs (pile and parked load), so a log keeps its size from pile or truck to the table; the
## boards per log (5-7) only change how thick each board is cut. See log_rl().
static var _LRL := {}

## Piles: [centre on the skids, along, length, width, logs in the bottom row, radius, seed, size] (WM.log_pile's rule).
## Need 2036 (orch): each pile is centred under the parked vehicle's fixed log release spot (building frame A
## (-1.0, 0.75, 0.9), X (-1.368, 0.89, 0.697): the log truck is drawn at 0.82, seq 2095; the X pile sits 0.23 m nearer the camp so its outer log and the open tongs keep clear of the parked truck), the log along f, and fills each row centre-out (_rule), so the next log
## goes to the free slot nearest under the release spot.
## fall12 (2026-12-07): every pile log is the vehicle's drawn log (A 4.4 m x r 0.20; X the log truck's 3.28 m x r 0.156
## as drawn at 0.82), so a log keeps one size from the vehicle's grapple to its slot; both piles sit centred under
## the release point (fact wood12.release seq 2554), the X pile narrower to suit its thinner logs.
const PILE := {"a_timber_yard": [Vector3(-1.0, 0.75, 0.32), Vector3(1, 0, 0), 4.4, 2.5, 6, 0.2, 37, 20],
	"x_cutters_camp": [Vector3(-1.417, 0.915, 0.35), Vector3(1, 0, 0), 3.28, 1.65, 5, 0.156, 21, 15]}
## Sawn bundles: centre (f, r), board length (along f), boards a layer, board width, thickness, layers, bearer top z.
## Boards are no longer than the yard's log (fall12: A 4.4 m, X 3.28 m).
const BUNDLE := {"a_timber_yard": [Vector2(-3.75, -3.98), 4.4, 3, 0.2, 0.07, 5, 0.22],
	"b_sawmill": [Vector2(2.8, -3.5), 1.8, 3, 0.15, 0.06, 4, 0.2],
	"x_cutters_camp": [Vector2(-3.25, -4.0), 3.2, 3, 0.2, 0.055, 4, 0.2]}
## Saw table: [log centre (no log on it: radius 0), along f, bed length]; the log rests on the table at z0 + its radius
## and is drawn with the building's one log size (log_rl).
const TABLE := {"a_timber_yard": [Vector2(-3.75, -5.5), 0.62, 4.6], "b_sawmill": [Vector2(-4.5, -4.41), 0.75, 5.4],
	"x_cutters_camp": [Vector2(-3.2, -1.6), 0.85, 4.0]}

static var OBS: Array = []      # clearance obstacles recorded by the static scene: {k: "box"/"cap", a, b, r, n}
static var _rec := false


static func _i(a: Dictionary, k: String, d := 0) -> int:
	return int(a.get(k, d))


## Deterministic 0..1 noise.
static func _h(i: int) -> float:
	var x := sin(float(i) * 12.9898 + 4.1) * 43758.5453
	return x - floor(x)


static func _ob_box(f0: float, f1: float, r0: float, r1: float, z0: float, z1: float, n: String) -> void:
	if _rec:
		OBS.append({"k": "box", "a": Vector3(minf(f0, f1), minf(r0, r1), minf(z0, z1)), "b": Vector3(maxf(f0, f1), maxf(r0, r1), maxf(z0, z1)), "n": n})


static func _ob_cap(a: Vector3, b: Vector3, r: float, n: String) -> void:
	if _rec:
		OBS.append({"k": "cap", "a": a, "b": b, "r": r, "n": n})


## Draws one part of building id. a.part: "static", "pile", "saw", "w1", "w2", "bundle", "dev", "full" (static with the
## pile half full, the saw parked and a part bundle: the built picture when there is no timber state). obj: object id
## given to every part drawn (the generator tags the drawn part to find its pixels).
static func build(id: String, S: Array, T: Dictionary, a := {}) -> void:
	var i0 := S.size()
	var part := String(a.get("part", "full"))
	match part:
		"static":
			_static(id, S, T)
		"pile":
			pile(S, T, id, _i(a, "n"))
		"fall":
			fall(S, T, id, _i(a, "k"), _i(a, "f"))
		"saw":
			saw(S, T, id, _i(a, "bd"), _i(a, "j"), _i(a, "k"))
		"w1", "w2":
			workers(S, T, id, 1 if part == "w1" else 2, _i(a, "k"))
		"bundle":
			bundle(S, T, id, _i(a, "m"), _i(a, "u"))
		"dev":
			dev(S, T, id, a)
		_:
			_static(id, S, T)
			pile(S, T, id, size_of(id) / 2)
			saw(S, T, id, 0, 0, 0)
			bundle(S, T, id, 7, 0)
			dev(S, T, id, {"rest": true})
	var obj := _i(a, "obj", 0)
	if obj != 0:
		for q in range(i0, S.size()):
			S[q]["obj"] = obj


static func size_of(id: String) -> int:
	match id:
		"a_timber_yard": return 20
		"b_sawmill": return 10
	return 15


static func side_of(id: String) -> String:
	return {"a_timber_yard": "a", "b_sawmill": "b", "x_cutters_camp": "x"}[id]


# ------------------------------------------------------------------ pile slots
static func _rule(p: Array, count: int) -> Array:
	var c: Vector3 = p[0]
	var along: Vector3 = p[1]
	var length: float = p[2]
	var n0: int = p[4]
	var r: float = p[5]
	var seed: int = p[6]
	var across := Vector3(-along.y, along.x, 0.0)
	var sp := float(p[3]) / float(n0)
	# fall12: every log one size (the vehicle's drawn log), each row resting 4 mm clear of the two logs under it
	var dz := sqrt(maxf(0.0, pow(2.0 * r + 0.004, 2.0) - pow(sp * 0.5, 2.0)))
	var out: Array = []
	var k := 0
	var row := 0
	while k < count and row < n0:
		var nk := n0 - row
		for q in nk:
			if k >= count:
				break
			# centre-out within the row (need 2036): q 0, 1, 2, 3 ... -> the middle slot, then alternately either side
			var i := (nk - 1) / 2 + ((q + 1) / 2 if q % 2 == 1 else -(q / 2))
			if nk % 2 == 0:
				i = nk / 2 + (q / 2 if q % 2 == 0 else -(q / 2) - 1)
			var x := (-(nk - 1) * 0.5 + i) * sp
			var rr := r
			var st := (WM._h(seed * 17 + k) - 0.5) * 0.2
			var m := c + across * x + Vector3(0, 0, r + 0.004 + row * dz)
			out.append([m - along * (length * 0.5 + st), m + along * (length * 0.5 - st), rr])
			k += 1
		row += 1
	return out


## The pile's log slots in loading order, [[a, b, radius]] in the building frame: slot k is the k-th log put on it
## (a pile of n logs is slots 0..n-1; the yard device takes the top one, slot n-1). Human B: the hitch the
## feller-skidder drops in the drop lane (its fs_stems "ground" at the park spot).
static func pile_slots(id: String) -> Array:
	if id == "b_sawmill":
		var out: Array = []
		for s in WU.fs_stems("ground"):
			out.append([(s[0] as Vector3) + PARK[id], (s[1] as Vector3) + PARK[id], float(s[2])])
		return out
	if not _PS.has(id):
		_PS[id] = _untangle(id, _rule(PILE[id], size_of(id)))
	return _PS[id]


static var _PS := {}


## No overlapping logs on the pile (owner, rev12c; wood12b7): the pile rule's random radii (0.86-1.12 of the mean)
## let a thick log reach up to 3 cm into its neighbour or the skid under it. Each slot, in loading order, keeps its
## centre and gives up just enough radius to stand 3 mm clear of the logs put on before it and of the skids.
static func _untangle(id: String, sl: Array) -> Array:
	var sk: Array = []
	for o: Dictionary in static_obs(id):
		if String(o["n"]).contains("skid"):
			sk.append(o)
	var out: Array = []
	for k in sl.size():
		var s: Array = (sl[k] as Array).duplicate()
		for pass_i in 3:
			var worst := 1e9
			for o: Dictionary in _logs_obs(out, k, "pile") + sk:
				var d := ((s[1] as Vector3) - (s[0] as Vector3)).normalized()
				var r := float(s[2])
				worst = minf(worst, _gap([(s[0] as Vector3) + d * r, (s[1] as Vector3) - d * r, r], o))
			if worst >= 0.003:
				break
			s[2] = float(s[2]) - (0.003 - worst) - 0.0005
		out.append(s)
	return out


## The parked vehicle's load slots in the building frame (Human A bunk, Human B the hitch in the rear grapple).
static func truck_slots(id: String) -> Array:
	var out: Array = []
	var src: Array = WU.slots("hw") if id == "a_timber_yard" else (WU.fs_stems("hitch") if id == "b_sawmill" else [])
	for s in src:
		out.append([(s[0] as Vector3) + PARK[id], (s[1] as Vector3) + PARK[id], float(s[2])])
	return out


## n logs on the pile.
static func pile(S: Array, T: Dictionary, id: String, n: int) -> void:
	var sl := pile_slots(id)
	var pt := M.part(S, 1)
	for k in mini(n, sl.size()):
		var s: Array = sl[k]
		WM.wood_log(pt, T, s[0], s[1], float(s[2]), float(s[2]) * 0.88)


# ------------------------------------------------------------------ the released log falling onto the pile
## Human A harwarder and Shadow log truck (wood12b7, rev12c): the vehicle's own crane lets go of each log at one
## release point above the pile (wood12pv7, fact wood12.release seq 2554: the drawn log's centre, length and
## radius at the release frame, building frame, log along f). fall12 (2026-12-07): the log drops straight down under
## real gravity (height falls by g t^2 / 2, no sideways motion in the air) onto whatever is under the release point
## (the pile top or the skids), bounces a little (wood on wood keeps FALL_E of its landing speed), then rolls over
## the pile into its slot: it leaves the landing with FALL_KICK of its landing speed sideways, gains speed going down (a rolling log:
## v^2 = v0^2 + 4/3 g drop) and loses some to friction. One frame every two sim ticks (FALL_DT 0.1 s), each at its
## real moment (frame j shows t = (j + 0.5) FALL_DT after the release); slot k takes fall_n(id, k) frames, then the pile
## shows it settled (pile k + 1). The longest fall (A 1.53 s, X 1.07 s) runs on into the vehicle's next unload cycle,
## which lets its next log go 1.65 s (A) or 1.55 s (X) after this one (presentation/view/wood12_bld_view.gd). The pile logs are the vehicle's log size, so the log is one size from grapple to slot.
## Human B's feller-skidder drops its hitch on the ground and has no fall.
const REL := {"a_timber_yard": [Vector3(-1.0, 0.75, 2.45), 4.4, 0.20], "x_cutters_camp": [Vector3(-1.417, 0.915, 2.554), 3.28, 0.156]}
const FALL_G := 9.81          # m/s^2
const FALL_DT := 0.1          # s per fall frame: two sim ticks (20 a second)
const FALL_E := 0.15          # share of its landing speed the log bounces back up with (wood on wood)
const FALL_KICK := 0.3        # share of its landing speed the log keeps sideways toward its slot (landing on round logs)
const FALL_MU := 0.08         # rolling loss (share of g along the path)
const FALL_VMIN := 0.5        # m/s: the log never creeps slower than this on its way into the slot
const FALL_PAD := 0.004       # m: room the landing and the roll path keep over the 1 cm clearance limit
static var _FP := {}          # "id/k" -> fall path (_fall_path)


## A log [a, b, r] (along f) as a clearance capsule.
static func _log_cap(a: Vector3, b: Vector3, r: float, n: String) -> Array:
	var d := (b - a).normalized()
	return [a + d * r, b - d * r, r, n, false]


static var _SKIDS := {}


## What a falling log can land on: the k logs already on the pile and the skids under it (static scene).
static func _fall_below(id: String, sl: Array, k: int) -> Array:
	if not _SKIDS.has(id):
		var sk: Array = []
		for o: Dictionary in static_obs(id):
			if String(o["n"]).contains("skid"):
				sk.append(o)
		_SKIDS[id] = sk
	return _logs_obs(sl, k, "pile") + (_SKIDS[id] as Array)


## True when a log centred at c (half axis h, radius r) keeps off everything below it: never closer than 1 cm, or
## than the settled slot lies when that is less, and never into it (some pile slots overlap a neighbour or a skid by
## a few cm by design; the falling log does not). pad: extra room asked for (the fall path keeps 4 mm more, so the
## straight steps between its points stay clear too).
static func _fall_ok(c: Vector3, h: Vector3, r: float, below: Array, base: Array, pad := 0.0) -> bool:
	var cp := _log_cap(c - h, c + h, r, "log")
	for i in below.size():
		if not _near(cp, below[i], 0.05):
			continue
		if _gap(cp, below[i]) < minf(0.01, maxf(0.0, float(base[i]))) - 0.0005 + pad:
			return false
	return true


## The lowest clear height at or above c (1 cm steps).
static func _settle_z(c: Vector3, h: Vector3, r: float, below: Array, base: Array) -> Vector3:
	var q := c
	for i in 200:
		if _fall_ok(q, h, r, below, base):
			return q
		q.z += 0.01
	return q


## The lowest clear height straight down from c (whatever is under it: pile logs, skids, the ground); c must be clear.
static func _drop_z(c: Vector3, h: Vector3, r: float, below: Array, base: Array, pad := 0.0) -> Vector3:
	var q := c
	for step: float in [0.05, 0.01, 0.002]:
		while q.z - step >= r and _fall_ok(q - Vector3(0, 0, step), h, r, below, base, pad):
			q.z -= step
	return q


## Slot k's fall: {R release centre, L landing centre, tf fall time, vb bounce speed, tb bounce time, P roll path
## [[t, centre]...] from the landing to the slot, T time until it rests in its slot}.
static func _fall_path(id: String, k: int) -> Dictionary:
	var key := "%s/%d" % [id, k]
	if _FP.has(key):
		return _FP[key]
	var sl := pile_slots(id)
	var s: Array = sl[clampi(k, 0, sl.size() - 1)]
	var r := float(s[2])
	var S := ((s[0] as Vector3) + (s[1] as Vector3)) * 0.5
	var h := ((s[1] as Vector3) - (s[0] as Vector3)) * 0.5
	var R: Vector3 = (REL[id] as Array)[0]
	var below := _fall_below(id, sl, k)
	var cs := _log_cap(s[0], s[1], r, "slot")
	var base: Array = []
	for o: Dictionary in below:
		base.append(_gap(cs, o))
	var Lc := _drop_z(R, h, r, below, base, FALL_PAD)
	var tf := sqrt(2.0 * maxf(0.0, R.z - Lc.z) / FALL_G)
	var vb := FALL_E * FALL_G * tf
	var v0 := FALL_KICK * FALL_G * tf
	var d := Vector2(S.x - Lc.x, S.y - Lc.y).length()
	var n := maxi(1, int(ceil(d / 0.02)))
	var P: Array = [[0.0, Lc]]
	var t := 0.0
	var s_len := 0.0
	var v_prev := maxf(FALL_VMIN, v0)
	var prev := Lc
	for i in range(1, n + 1):
		var u := float(i) / float(n)
		var q := S
		if i < n:
			q = Vector3(lerpf(Lc.x, S.x, u), lerpf(Lc.y, S.y, u), maxf(Lc.z, S.z) + 2.0 * r + 0.3)
			q = _drop_z(q, h, r, below, base, FALL_PAD)
		var ds := prev.distance_to(q)
		s_len += ds
		var v2 := v0 * v0 + 4.0 / 3.0 * FALL_G * (Lc.z - q.z) - 2.0 * FALL_MU * FALL_G * s_len
		var v := maxf(FALL_VMIN, sqrt(maxf(0.0, v2)))
		t += ds / (0.5 * (v + v_prev))
		P.append([t, q])
		v_prev = v
		prev = q
	if d < 0.001:
		P = [[0.0, S]]
		t = 0.0
	var out := {"R": R, "L": Lc, "tf": tf, "vb": vb, "tb": 2.0 * vb / FALL_G, "P": P, "T": tf + maxf(t, 2.0 * vb / FALL_G), "h": h, "r": r}
	_FP[key] = out
	return out


## Frames slot k's fall takes (frame j at t = (j + 0.5) FALL_DT; from frame fall_n on the log rests in its slot).
static func fall_n(id: String, k: int) -> int:
	return maxi(1, int(ceil(float(_fall_path(id, k)["T"]) / FALL_DT - 0.5)))


## Seconds from the release until slot k's log rests in its slot.
static func fall_time(id: String, k: int) -> float:
	return float(_fall_path(id, k)["T"])


## The falling log [a, b, r] at frame fr of its fall onto pile slot k (slots 0..k-1 already there).
static func fall_log(id: String, k: int, fr: int) -> Array:
	return fall_at(id, k, (float(maxi(fr, 0)) + 0.5) * FALL_DT)


## The falling log [a, b, r] t seconds after the release onto pile slot k.
static func fall_at(id: String, k: int, t: float) -> Array:
	var p := _fall_path(id, k)
	var tf := float(p["tf"])
	var h: Vector3 = p["h"]
	var c: Vector3
	if t < tf:
		c = (p["R"] as Vector3) - Vector3(0, 0, 0.5 * FALL_G * t * t)
		c.z = maxf(c.z, (p["L"] as Vector3).z)
	else:
		var tau := t - tf
		var P: Array = p["P"]
		c = (P[P.size() - 1] as Array)[1]
		for i in range(1, P.size()):
			if tau < float(P[i][0]):
				var t0 := float(P[i - 1][0])
				c = (P[i - 1][1] as Vector3).lerp(P[i][1], (tau - t0) / maxf(float(P[i][0]) - t0, 0.000001))
				break
		var vb := float(p["vb"])
		c.z += maxf(0.0, vb * tau - 0.5 * FALL_G * tau * tau)
	return [c - h, c + h, float(p["r"])]


## Pile slot k's log mid-fall at frame fr, over the k logs already on the pile (one part, so the falling log and the
## pile are never drawn in the wrong order between themselves).
static func fall(S: Array, T: Dictionary, id: String, k: int, fr: int) -> void:
	pile(S, T, id, k)
	var e := fall_log(id, k, fr)
	var pt := M.part(S, 1)
	WM.wood_log(pt, T, e[0], e[1], float(e[2]), float(e[2]) * 0.88)


## Clearance of every slot's fall, sampled every 0.025 s from the release until it rests (so the check sees between
## the drawn frames too): against the logs already on the pile and the skids (never closer than
## 1 cm, or than the settled slot lies when that is less, never into them) and against the building, the parked
## vehicle with its load and the yard device at rest (never under 2 cm, same rule). Also the pile's own worst settled
## gap (self, negative: slots that overlap by design). Returns {pile, pile_at, bld, bld_at, self, self_at, lines, fail}.
static func fall_clear(id: String) -> Dictionary:
	var out := {"pile": 1e9, "pile_at": "", "bld": 1e9, "bld_at": "", "self": 1e9, "self_at": "", "lines": [], "fail": 0}
	if not REL.has(id):
		return out
	var obs: Array = []
	for o: Dictionary in static_obs(id) + vehicle_obs(id) + _logs_obs(truck_slots(id), 99, "vehicle load"):
		if not String(o["n"]).contains("skid"):   # the skids are checked with the pile logs
			obs.append(o)
	for cp: Array in dev_caps(id, dev_pose(id, "", 0, -1)):
		obs.append(_cap(cp[0], cp[1], float(cp[2]), "device at rest " + String(cp[3])))
	var sl := pile_slots(id)
	for k in sl.size():
		var below := _fall_below(id, sl, k)
		var cs := _log_cap(sl[k][0], sl[k][1], float(sl[k][2]), "slot")
		for o: Dictionary in below:
			var g0 := _gap(cs, o)
			if g0 < float(out["self"]):
				out["self"] = g0
				out["self_at"] = "slot %d v %s %d" % [k, o["n"], below.find(o)]
		var nt := int(ceil(fall_time(id, k) / 0.025))
		for it in nt + 1:
			var e := fall_at(id, k, float(it) * 0.025)
			var cp := _log_cap(e[0], e[1], float(e[2]), "falling log")
			for grp: int in 2:
				var L2: Array = below if grp == 0 else obs
				for o: Dictionary in L2:
					if not _near(cp, o, 0.3):
						continue
					var gp := _gap(cp, o)
					var lim := minf(0.01 if grp == 0 else 0.02, maxf(0.0, _gap(cs, o)))
					var key := "pile" if grp == 0 else "bld"
					var at := "slot %d t %.3f s v %s" % [k, float(it) * 0.025, o["n"]] + (" %d" % below.find(o) if grp == 0 else "")
					if gp < float(out[key]):
						out[key] = gp
						out[key + "_at"] = at
					if gp < lim - 0.001:
						out["fail"] = int(out["fail"]) + 1
						if (out["lines"] as Array).size() < 20:
							(out["lines"] as Array).append("WOOD12B_FALL_CONTACT %s %s gap %.3f (settled %.3f)" % [id, at, gp, _gap(cs, o)])
	return out


# ------------------------------------------------------------------ sawn bundles
static func bundle_cap(id: String) -> int:
	var b: Array = BUNDLE[id]
	return int(b[2]) * int(b[5])


static func bundle_h(id: String) -> float:
	var b: Array = BUNDLE[id]
	return float(b[5]) * (float(b[4]) + 0.03) + 0.12


## Where board q of a bundle whose bearers stand at z lies: [centre, half size (along, across, up)].
static func board_at(id: String, q: int, z: float) -> Array:
	var b: Array = BUNDLE[id]
	var nw: int = b[2]
	var bw: float = b[3]
	var bt: float = b[4]
	var c: Vector2 = b[0]
	var lay := q / nw
	var i := q % nw
	var y := c.y + (-(nw - 1) * 0.5 + i) * (bw + 0.02)
	return [Vector3(c.x, y, z + lay * (bt + 0.03) + bt * 0.5), Vector3(float(b[1]) * 0.5, bw * 0.5, bt * 0.5)]


static func _board(pt: Dictionary, T: Dictionary, c: Vector3, h: Vector3, col: Color) -> void:
	L.bx(pt, T, c.x - h.x, c.x + h.x, c.y - h.y, c.y + h.y, c.z - h.z, c.z + h.z, L.rp(col))
	M.dline(pt, T, Vector3(c.x + h.x + 0.01, c.y - h.y, c.z), Vector3(c.x + h.x + 0.01, c.y + h.y, c.z), col.darkened(0.35), Vector3(1, 0, 0))


## One bundle of m boards whose bearers stand at z0: boards edge to edge in layers, three stickers between layers (dry
## stacking, OSHA / Clemson), two steel straps when strapped.
static func _one_bundle(pt: Dictionary, T: Dictionary, id: String, m: int, z0: float, strapped: bool) -> void:
	var b: Array = BUNDLE[id]
	var c: Vector2 = b[0]
	var ln: float = b[1]
	var nw: int = b[2]
	var bw: float = b[3]
	var bt: float = b[4]
	var wd := nw * (bw + 0.02) * 0.5 + 0.03
	for q in m:
		var bd: Array = board_at(id, q, z0)
		_board(pt, T, bd[0], bd[1], WM.SAWN.darkened(0.05 * float((q * 7) % 3)))
		if q % nw == nw - 1 and q < m - 1:   # a full layer with another started on it: stickers across
			var zt := (bd[0] as Vector3).z + bt * 0.5
			for u: float in [-0.42, 0.0, 0.42]:
				var f := c.x + u * ln
				L.bx(pt, T, f - 0.025, f + 0.025, c.y - wd, c.y + wd, zt, zt + 0.03, L.rp(WM.SAWN.darkened(0.3)))
	if strapped:
		var top := z0 + float(b[5]) * (bt + 0.03)
		for u: float in [-0.3, 0.3]:
			var f := c.x + u * ln
			L.bx(pt, T, f - 0.025, f + 0.025, c.y - wd, c.y + wd, top - 0.01, top + 0.01, L.rp(WM.STEEL))
			for s: float in [-1.0, 1.0]:
				L.bx(pt, T, f - 0.025, f + 0.025, c.y + s * wd - 0.01, c.y + s * wd + 0.01, z0, top, L.rp(WM.STEEL))


## The sawn stack: m boards in the bundle being filled, on top of a full strapped one when u = 1.
static func bundle(S: Array, T: Dictionary, id: String, m: int, u: int) -> void:
	var b: Array = BUNDLE[id]
	var c: Vector2 = b[0]
	var pt := M.part(S, 1)
	var z0: float = b[6]
	if u > 0:
		_one_bundle(pt, T, id, bundle_cap(id), z0, true)
		z0 += bundle_h(id) - 0.12
		var wd := float(b[2]) * (float(b[3]) + 0.02) * 0.5 + 0.06
		for f: float in [c.x - float(b[1]) * 0.33, c.x + float(b[1]) * 0.33]:   # bearers of the upper bundle
			L.bx(pt, T, f - 0.06, f + 0.06, c.y - wd, c.y + wd, z0, z0 + 0.12, L.rp(WM.SAWN.darkened(0.25)))
		z0 += 0.12
	_one_bundle(pt, T, id, mini(m, bundle_cap(id)), z0, false)


## Bearers on the ground under the bundle spot (static).
static func _bearers(pt: Dictionary, T: Dictionary, id: String) -> void:
	var b: Array = BUNDLE[id]
	var c: Vector2 = b[0]
	var wd := float(b[2]) * (float(b[3]) + 0.02) * 0.5 + 0.06
	var z1: float = b[6]
	for f: float in [c.x - float(b[1]) * 0.33, c.x + float(b[1]) * 0.33]:
		L.bx(pt, T, f - 0.07, f + 0.07, c.y - wd, c.y + wd, 0.05, z1, L.rp(WM.SAWN.darkened(0.25)))
	_ob_box(c.x - float(b[1]) * 0.5, c.x + float(b[1]) * 0.5, c.y - wd, c.y + wd, 0.0, z1 + bundle_h(id) * 2.0, "sawn bundles (both, full)")


# ------------------------------------------------------------------ static scenes
static func _static(id: String, S: Array, T: Dictionary) -> void:
	match id:
		"a_timber_yard": _a_static(S, T)
		"b_sawmill": _b_static(S, T)
		"x_cutters_camp": _x_static(S, T)


## Timber Yard (approved WM.yard_a): the middle yard-side shelter post is gone (an eave beam carries the roof over a
## 7.4 m bay) so the yard crane sets logs under the eave; the deck logs, the band head, the log and the sawn stacks
## are parts of their own; the pedestal of the new yard crane stands in the open yard.
static func _a_static(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -7.85, 7.85, -7.85, 7.85, 0.0, 0.1, L.rp(WM.CONC_D), Vector3.ZERO, {"edge": false})
	for i in 4:
		var q := -7.85 + i * 4.0
		M.dline(gr, T, Vector3(q, -7.85, 0.11), Vector3(q, 7.85, 0.11), Color8(100, 98, 92), Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(-7.85, q, 0.11), Vector3(7.85, q, 0.11), Color8(100, 98, 92), Vector3(0, 0, 1))
	for r: float in [2.1, 6.0]:
		M.dline(gr, T, Vector3(-4.7, r, 0.12), Vector3(7.8, r, 0.12), WM.HAZ, Vector3(0, 0, 1))
	for i in 6:
		var f := 6.2 + i * 0.28
		M.dline(gr, T, Vector3(f, 2.1, 0.12), Vector3(f + 0.22, 2.4, 0.12), WM.HAZ, Vector3(0, 0, 1))
	_ob_box(-7.85, 7.85, -7.85, 7.85, -1.0, 0.1, "ground")
	var pt := M.part(S, 1)
	for f: float in [-2.9, 0.9]:                                                             # log deck skids (need 2036)
		L.bx(pt, T, f - 0.13, f + 0.13, -0.6, 2.1, 0.1, 0.32, L.rp(WM.SAWN.darkened(0.25)))
		_ob_box(f - 0.13, f + 0.13, -0.6, 2.1, 0.1, 0.32, "deck skid")
	var sh := M.part(S, 1)
	var hd: Array = L.rp(WM.A_DARK)
	for f: float in [-7.0, -3.3, 0.4, 4.1]:
		for r: float in [-7.6, -3.4]:
			if f == -3.3 and r == -3.4:
				continue   # taken out for the crane bay (eave beam below)
			L.bx(sh, T, f - 0.1, f + 0.1, r - 0.1, r + 0.1, 0.1, 3.4, L.rp(WM.STEEL_D))
			_ob_box(f - 0.1, f + 0.1, r - 0.1, r + 0.1, 0.1, 3.4, "shelter post")
	L.bx(sh, T, -7.1, 4.2, -3.5, -3.3, 3.12, 3.4, L.rp(WM.STEEL_D))                         # eave beam over the bay
	_ob_box(-7.1, 4.2, -3.5, -3.3, 3.12, 3.4, "eave beam")
	L.bx(sh, T, -7.1, 4.2, -7.7, -7.5, 0.1, 3.4, hd)                                        # back wall
	_ob_box(-7.1, 4.2, -7.7, -7.5, 0.1, 3.4, "back wall")
	for i in 15:
		var f := -6.8 + i * 0.75
		M.dline(sh, T, Vector3(f, -7.49, 0.2), Vector3(f, -7.49, 3.3), Color8(60, 66, 64), Vector3(0, 1, 0))
	var rf := M.part(S, 2)
	var tri := PackedVector2Array([Vector2(-7.9, 3.4), Vector2(-3.1, 3.4), Vector2(-5.5, 4.5)])
	M.loft(rf, T, [[-7.3, tri], [4.4, tri]], L.rp(WM.A_HULL))
	_ob_box(-7.3, 4.4, -7.9, -3.1, 3.4, 4.5, "shelter roof")
	for i in 16:
		var f := -7.1 + i * 0.75
		M.dline(rf, T, Vector3(f, -3.12, 3.42), Vector3(f, -5.5, 4.5), Color8(82, 90, 82), Vector3(0, 0.45, 1))
	WM._team(rf, T, -1.0, 1.8, -4.6, -3.6, 3.9)
	var ml := M.part(S, 1)                                                                   # band mill bed
	L.bx(ml, T, -6.4, 1.6, -6.0, -5.0, 0.4, 0.62, L.rp(WM.A_DARK))
	_ob_box(-6.4, 1.6, -6.0, -5.0, 0.1, 0.62, "saw bed")
	for f: float in [-6.0, -3.5, -1.0, 1.3]:
		for r: float in [-5.9, -5.1]:
			L.rod(ml, T, Vector3(f, r, 0.1), Vector3(f, r, 0.42), 0.05, L.rp(WM.STEEL_D), 4)
	for f: float in [-6.2, -1.3]:                                                            # log stops on the bed
		L.bx(ml, T, f - 0.06, f + 0.06, -6.0, -5.86, 0.62, 0.95, L.rp(WM.STEEL))
	_bearers(ml, T, "a_timber_yard")
	_ob_box(-6.85, -6.25, -4.25, -3.65, 0.1, 1.9, "off-bearer's place")
	var co := M.part(S, 1)                                                                   # container office
	L.bx(co, T, 4.9, 7.6, -7.7, -1.65, 0.1, 2.69, L.rp(WM.A_HULL))
	_ob_box(4.9, 7.6, -7.7, -1.65, 0.1, 3.1, "container office")
	for i in 14:
		var r := -7.5 + i * 0.42
		M.dline(co, T, Vector3(7.62, r, 0.25), Vector3(7.62, r, 2.55), Color8(80, 88, 80), Vector3(1, 0, 0))
	M.dpoly(co, T, [Vector3(5.3, -1.63, 0.15), Vector3(6.2, -1.63, 0.15), Vector3(6.2, -1.63, 2.1), Vector3(5.3, -1.63, 2.1)], WM.DARK, Vector3(0, 1, 0))
	L.glass(co, T, Vector3(6.6, -1.63, 1.2), Vector3(7.3, -1.63, 1.2), Vector3(7.3, -1.63, 1.9), Vector3(6.6, -1.63, 1.9), Vector3(0, 1, 0))
	WM._team_side(co, T, 5.3, 7.3, -1.62, 1.0, 2.25, 2.55)
	L.bx(co, T, 5.6, 6.4, -7.2, -6.4, 2.69, 3.1, L.rp(WM.PALE))
	L.rod(co, T, Vector3(7.2, -7.2, 2.69), Vector3(7.2, -7.2, 6.2), 0.04, L.rp(WM.STEEL_D), 4)
	_ob_cap(Vector3(7.2, -7.2, 2.69), Vector3(7.2, -7.2, 6.3), 0.05, "antenna")
	M.dpx(co, T, Vector3(7.2, -7.2, 6.3), WM.RED)
	L.bx(co, T, 6.4, 7.6, 6.4, 7.6, 0.1, 1.3, L.rp(WM.A_DARK))                               # fuel cube and the flag
	L.bx(co, T, 6.3, 7.7, 6.3, 7.7, 0.1, 0.25, L.rp(WM.STEEL_D))
	WM._team(co, T, 6.5, 7.5, 6.5, 7.5, 1.31)
	_ob_box(6.3, 7.7, 6.3, 7.7, 0.1, 1.3, "fuel cube")
	L.rod(co, T, Vector3(7.5, 0.6, 0.1), Vector3(7.5, 0.6, 5.2), 0.04, L.rp(WM.STEEL), 3)
	_ob_cap(Vector3(7.5, 0.6, 0.1), Vector3(7.5, 0.6, 5.2), 0.05, "flag pole")
	M.dpoly(co, T, [Vector3(7.5, 0.6, 5.2), Vector3(7.5, 1.9, 5.05), Vector3(7.5, 1.9, 4.35), Vector3(7.5, 0.6, 4.5)], WM.TEAMG, Vector3.ZERO, true)
	var ms := M.part(S, 2)                                                                   # floodlight mast
	L.rod(ms, T, Vector3(-7.4, 7.3, 0.1), Vector3(-7.4, 7.3, 6.0), 0.07, L.rp(WM.STEEL_D), 5)
	L.bx(ms, T, -7.55, -7.25, 6.6, 8.0, 6.0, 6.3, L.rp(WM.DARK))
	_ob_cap(Vector3(-7.4, 7.3, 0.1), Vector3(-7.4, 7.3, 6.3), 0.1, "floodlight mast")
	for i in 3:
		M.dpx(ms, T, Vector3(-7.24, 6.9 + i * 0.4, 6.15), WM.LAMP, Vector3(1, 0, 0))
	_pedestal(S, T, "a_timber_yard")


## Sawmill (approved WM.sawmill_b): the middle yard-side shed post is gone (7.4 m bay under the eave) so the loader sets
## logs on the carriage; the headsaw sits at the log's face; the sloping deck is empty (the pile is the dropped hitch);
## the loader's slewing house, booms and grapple are the device part; carriage, log and boards are the saw part.
static func _b_static(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -7.85, 7.85, -7.85, 7.85, 0.0, 0.08, L.rp(WM.DIRT), Vector3.ZERO, {"edge": false})
	_ob_box(-7.85, 7.85, -7.85, 7.85, -1.0, 0.08, "ground")
	for e: Array in [[2.5, -1.5, 1.6], [-3.0, 4.5, 2.0], [5.8, -3.0, 1.2]]:
		var c := Vector3(float(e[0]), float(e[1]), 0.09)
		var rr: float = e[2]
		var pts: Array = []
		for i in 10:
			pts.append(c + Vector3(cos(TAU * i / 10.0), sin(TAU * i / 10.0), 0) * rr * (0.8 + 0.3 * _h(i + int(rr * 7.0))))
		M.dpoly(gr, T, pts, Color8(150, 128, 92), Vector3(0, 0, 1))
	for r: float in [3.0, 7.4]:
		M.dline(gr, T, Vector3(-7.4, r, 0.1), Vector3(7.6, r, 0.1), WM.DIRT_D, Vector3(0, 0, 1))
	var kh: Array = L.rp(WM.B_HULL)
	var kd: Array = L.rp(WM.B_DARK)
	var ru: Array = L.rp(WM.B_RUST)
	var sh := M.part(S, 1)
	for f: float in [-7.6, -3.9, -0.2, 3.5]:
		for r: float in [-7.7, -2.6]:
			if f == -3.9 and r == -2.6:
				continue   # taken out for the loader bay (eave beam below)
			L.bx(sh, T, f - 0.13, f + 0.13, r - 0.13, r + 0.13, 0.08, 3.8, L.rp(WM.BARK_D))
			_ob_box(f - 0.13, f + 0.13, r - 0.13, r + 0.13, 0.08, 3.8, "shed post")
	L.bx(sh, T, -7.7, 3.6, -2.72, -2.48, 3.55, 3.8, L.rp(WM.BARK_D))                       # eave beam
	_ob_box(-7.7, 3.6, -2.72, -2.48, 3.55, 3.8, "eave beam")
	L.bx(sh, T, -7.7, 3.6, -7.85, -7.6, 0.08, 3.8, kd)
	_ob_box(-7.7, 3.6, -7.85, -7.6, 0.08, 3.8, "back wall")
	for i in 15:
		var f := -7.4 + i * 0.75
		M.dline(sh, T, Vector3(f, -7.59, 0.2), Vector3(f, -7.59, 3.7), WM.B_DARK.darkened(0.25), Vector3(0, 1, 0))
	var rf := M.part(S, 2)
	var tri := PackedVector2Array([Vector2(-8.0, 3.8), Vector2(-2.3, 3.8), Vector2(-5.15, 5.2)])
	M.loft(rf, T, [[-7.95, tri], [3.85, tri]], ru)
	_ob_box(-7.95, 3.85, -8.0, -2.3, 3.8, 5.2, "shed roof")
	for i in 16:
		var f := -7.7 + i * 0.75
		M.dline(rf, T, Vector3(f, -2.32, 3.82), Vector3(f, -5.15, 5.2), Color8(118, 62, 34), Vector3(0, 0.45, 1))
	WM._team(rf, T, -2.0, 1.2, -4.2, -3.0, 4.4)
	var ml := M.part(S, 1)
	for r: float in [-4.6, -3.7]:                                                            # carriage rails
		L.bx(ml, T, -7.2, 2.0, r - 0.06, r + 0.06, 0.08, 0.3, L.rp(WM.STEEL_D))
	_ob_box(-7.2, 2.0, -4.66, -3.64, 0.08, 0.3, "carriage rails")
	L.bx(ml, T, 0.35, 1.1, -6.6, -5.4, 0.08, 2.0, kd)                                        # saw frame
	_ob_box(0.35, 1.1, -6.6, -5.4, 0.08, 2.0, "saw frame")
	L.rod(ml, T, Vector3(0.6, -5.4, 1.25), Vector3(0.6, -4.62, 1.25), 0.07, L.rp(WM.STEEL_D), 6)   # arbor to the blade
	var sw := M.part(S, 1)
	L.cylr(sw, T, 0.6, 1.25, -4.62, -4.56, 0.78, L.rp(WM.STEEL), 18, {"edge": false})        # headsaw blade at the log face
	for i in 18:
		var t := TAU * i / 18.0
		M.dpx(sw, T, Vector3(0.6 + cos(t) * 0.8, -4.55, 1.25 + sin(t) * 0.8), Color8(214, 214, 206), Vector3(0, 1, 0))
	L.cylr(sw, T, 0.6, 1.25, -4.56, -4.52, 0.14, L.rp(WM.DARK), 8)
	_ob_box(-0.2, 1.4, -4.64, -4.5, 0.47, 2.05, "headsaw")
	L.bx(ml, T, 1.3, 3.3, -6.0, -4.9, 0.08, 0.85, L.rp(WM.STEEL_D))                          # board out-feed rolls
	_ob_box(1.3, 3.3, -6.0, -4.9, 0.08, 0.92, "out-feed rolls")
	for f: float in [1.5, 1.9, 2.3, 2.7, 3.1]:
		L.cylr(ml, T, f, 0.9, -5.95, -4.95, 0.07, L.rp(WM.STEEL), 6)
	_bearers(ml, T, "b_sawmill")
	var pp := M.part(S, 2)                                                                   # sawdust blower pipe and heap
	L.rod(pp, T, Vector3(0.9, -6.3, 2.0), Vector3(0.9, -6.3, 5.8), 0.16, L.rp(WM.STEEL_D), 6)
	L.rod(pp, T, Vector3(0.9, -6.3, 5.8), Vector3(5.6, -2.6, 4.2), 0.16, L.rp(WM.STEEL_D), 6)
	L.rod(pp, T, Vector3(5.6, -2.6, 4.2), Vector3(5.6, -2.6, 3.4), 0.16, L.rp(WM.STEEL_D), 6)
	_ob_cap(Vector3(0.9, -6.3, 2.0), Vector3(0.9, -6.3, 5.8), 0.16, "blower pipe")
	_ob_cap(Vector3(0.9, -6.3, 5.8), Vector3(5.6, -2.6, 4.2), 0.16, "blower pipe")
	_ob_cap(Vector3(5.6, -2.6, 4.2), Vector3(5.6, -2.6, 3.4), 0.16, "blower pipe")
	L.cylz(gr, T, 5.6, -2.6, 0.08, 1.6, 1.7, L.rp(WM.DUST), 12, {"edge": false}, 0.12)
	_ob_box(4.4, 6.8, -3.8, -1.4, 0.08, 1.1, "sawdust heap")
	var eh := M.part(S, 1)                                                                   # engine house and stack
	L.bx(eh, T, 4.0, 7.6, -7.7, -5.0, 0.08, 2.6, kh, Vector3(0.0, 0.0, 0.0))
	M.loft(eh, T, [[3.9, PackedVector2Array([Vector2(-7.8, 2.6), Vector2(-4.9, 2.6), Vector2(-6.35, 3.3)])],
		[7.7, PackedVector2Array([Vector2(-7.8, 2.6), Vector2(-4.9, 2.6), Vector2(-6.35, 3.3)])]], ru)
	_ob_box(3.9, 7.7, -7.8, -4.9, 0.08, 3.3, "engine house")
	M.dpoly(eh, T, [Vector3(4.6, -4.98, 0.1), Vector3(5.8, -4.98, 0.1), Vector3(5.8, -4.98, 2.1), Vector3(4.6, -4.98, 2.1)], Color8(30, 28, 26), Vector3(0, 1, 0))
	for i in 5:
		M.dline(eh, T, Vector3(7.62, -7.4 + i * 0.5, 1.2), Vector3(7.62, -7.4 + i * 0.5, 2.2), WM.B_DARK, Vector3(1, 0, 0))
	L.cylz(eh, T, 6.6, -6.4, 3.0, 8.2, 0.17, L.rp(WM.DARK), 8)
	L.cylz(eh, T, 6.6, -6.4, 8.2, 8.3, 0.28, L.rp(WM.STEEL), 8)
	_ob_cap(Vector3(6.6, -6.4, 3.0), Vector3(6.6, -6.4, 8.3), 0.28, "stack")
	var dk := M.part(S, 1)                                                                   # the sloping log deck (empty)
	for f: float in [-6.4, -3.6, -0.9]:
		L.beam(dk, T, Vector3(f, 0.6, 0.15), Vector3(f, -3.3, 0.85), 0.2, 0.2, L.rp(WM.BARK_D))
		L.rod(dk, T, Vector3(f, 0.6, 0.08), Vector3(f, 0.6, 0.2), 0.12, L.rp(WM.BARK_D), 5)
		_ob_cap(Vector3(f, 0.6, 0.15), Vector3(f, -3.3, 0.85), 0.15, "log deck skid")
	var ls := M.part(S, 1)                                                                   # older stock and drums
	for e: Array in [[4.4, 7.4, -0.2, 1.2], [4.4, 7.4, 1.5, 2.7]]:
		var f0: float = e[0]
		var f1: float = e[1]
		var r0: float = e[2]
		var r1: float = e[3]
		L.bx(ls, T, f0, f1, r0, r1, 0.08, 1.4, L.rp(WM.SAWN))
		_ob_box(f0, f1, r0, r1, 0.08, 1.48, "lumber stack")
		for z: float in [0.42, 0.76, 1.1]:
			M.dline(ls, T, Vector3(f0, r1 + 0.02, z), Vector3(f1, r1 + 0.02, z), WM.SAWN.darkened(0.4), Vector3(0, 1, 0))
			M.dline(ls, T, Vector3(f1 + 0.02, r0, z), Vector3(f1 + 0.02, r1, z), WM.SAWN.darkened(0.4), Vector3(1, 0, 0))
		L.bx(ls, T, f0 + 0.3, f0 + 0.45, r0 - 0.05, r1 + 0.05, 1.4, 1.48, L.rp(WM.STEEL_D))
	for i in 3:
		L.cylz(ls, T, 7.2, -4.4 + i * 0.62, 0.08, 0.95, 0.29, ru if i != 1 else L.rp(WM.HIVIS), 8)
	_pedestal(S, T, "b_sawmill")


## Cutters Camp (approved WM.camp_x): the chainsaw mill's trestles stand under the gantry line (r -1.6) and the gantry
## rolls on two ground rails along r from over the mill to over the pile; the sawn planks are bundled under the tarp.
static func _x_static(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -5.85, 5.85, -5.85, 5.85, 0.0, 0.07, L.rp(WM.DIRT), Vector3.ZERO, {"edge": false})
	_ob_box(-5.85, 5.85, -5.85, 5.85, -1.0, 0.07, "ground")
	for r: float in [2.2, 4.4]:
		M.dline(gr, T, Vector3(-4.6, r, 0.08), Vector3(5.8, r + 0.15, 0.08), WM.DIRT_D, Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(-4.6, r + 0.15, 0.08), Vector3(5.8, r + 0.3, 0.08), WM.DIRT_D, Vector3(0, 0, 1))
	for i in 14:
		M.dpx(gr, T, Vector3(-5.0 + 7.0 * _h(i), -4.5 + 4.0 * _h(i + 40), 0.08), WM.DUST if i % 2 == 0 else WM.BARK, Vector3(0, 0, 1))
	var pt := M.part(S, 1)
	var pole: Array = L.rp(WM.BARK_D)
	for e: Array in [[-5.5, -5.6, 3.1], [-0.9, -5.6, 3.1], [-5.5, -2.5, 2.4], [-0.9, -2.5, 2.4]]:
		L.rod(pt, T, Vector3(float(e[0]), float(e[1]), 0.0), Vector3(float(e[0]), float(e[1]), float(e[2])), 0.08, pole, 5)
		_ob_cap(Vector3(float(e[0]), float(e[1]), 0.0), Vector3(float(e[0]), float(e[1]), float(e[2])), 0.08, "tarp pole")
	var tp := M.part(S, 2)
	var tarp := [Vector3(-5.8, -5.8, 3.12), Vector3(-0.6, -5.8, 3.12), Vector3(-0.6, -2.2, 2.38), Vector3(-5.8, -2.2, 2.38)]
	M.prism(tp, T, tarp, Vector3(0, 0, -0.04), L.rp(WM.TARP))
	for i in 6:   # the tarp as boxes stepping down to its low front edge
		var r0 := -5.8 + i * 0.6
		_ob_box(-5.8, -0.6, r0, r0 + 0.6, lerpf(3.12, 2.38, (r0 + 0.6 + 5.8) / 3.6) - 0.06, 3.3, "tarp")
	M.dpoly(tp, T, [Vector3(-4.2, -4.6, 2.9), Vector3(-2.8, -4.6, 2.9), Vector3(-2.8, -3.4, 2.65), Vector3(-4.2, -3.4, 2.65)], WM.TARP_B, Vector3(0, 0.2, 1))
	M.dpoly(tp, T, [Vector3(-1.7, -3.2, 2.62), Vector3(-0.8, -3.2, 2.62), Vector3(-0.8, -2.4, 2.45), Vector3(-1.7, -2.4, 2.45)], Color8(120, 96, 62), Vector3(0, 0.2, 1))
	for i in 9:
		var f := -5.7 + i * 0.62
		M.dline(tp, T, Vector3(f, -5.8, 3.2), Vector3(f + 0.3, -2.2, 2.46), Color8(50, 58, 40), Vector3(0, 0.2, 1))
	for i in 7:
		var r := -5.6 + i * 0.55
		var z := lerpf(3.2, 2.46, (r + 5.8) / 3.6)
		M.dline(tp, T, Vector3(-5.8, r, z), Vector3(-0.6, r, z), Color8(50, 58, 40), Vector3(0, 0.2, 1))
	for i in 18:
		M.dpx(tp, T, Vector3(-5.6 + 4.8 * _h(i + 70), -5.6 + 3.2 * _h(i + 90), 3.25 - 0.2 * _h(i + 70) * 3.0), Color8(84, 96, 58) if i % 2 == 0 else Color8(110, 98, 66))
	var tr: Vector2 = TABLE["x_cutters_camp"][0]
	for f: float in [-4.6, -1.8]:                                                            # trestles under the gantry line
		for s: float in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(f + s * 0.25, tr.y - 0.35, 0.0), Vector3(f, tr.y, 0.8), 0.05, pole, 4)
			L.rod(pt, T, Vector3(f + s * 0.25, tr.y + 0.35, 0.0), Vector3(f, tr.y, 0.8), 0.05, pole, 4)
		L.bx(pt, T, f - 0.06, f + 0.06, tr.y - 0.4, tr.y + 0.4, 0.75, 0.85, pole)
		_ob_box(f - 0.3, f + 0.3, tr.y - 0.4, tr.y + 0.4, 0.0, 0.85, "trestle")
	for f: float in [-2.47, -0.27]:                                                          # skid logs under the pile
		WM.wood_log(pt, T, Vector3(f, -0.6, 0.18), Vector3(f, 1.95, 0.18), 0.17)
		_ob_cap(Vector3(f, -0.6, 0.18), Vector3(f, 1.95, 0.18), 0.17, "pile skid")
	for f: float in [GF0, GF1]:                                                              # gantry rails
		L.bx(pt, T, f - 0.08, f + 0.08, -2.7, 2.05, 0.03, 0.12, L.rp(WM.X_RUST))
	_bearers(pt, T, "x_cutters_camp")
	var sd := M.part(S, 1)                                                                   # scrap-sheet shed
	var cp: Array = L.rp(WM.CORR)
	L.bx(sd, T, 1.0, 5.6, -5.7, -5.5, 0.07, 2.4, cp)
	L.bx(sd, T, 5.4, 5.6, -5.7, -3.0, 0.07, 2.0, L.rp(WM.X_RUST))
	L.bx(sd, T, 1.0, 1.2, -5.7, -3.0, 0.07, 2.0, L.rp(Color8(100, 104, 96)))
	M.prism(sd, T, [Vector3(0.8, -5.8, 2.45), Vector3(5.8, -5.8, 2.45), Vector3(5.8, -2.8, 2.0), Vector3(0.8, -2.8, 2.0)], Vector3(0, 0, -0.05), L.rp(Color8(112, 110, 100)))
	_ob_box(0.8, 5.8, -5.8, -2.8, 0.07, 2.5, "scrap shed")
	for i in 8:
		var f := 1.0 + i * 0.62
		M.dline(sd, T, Vector3(f, -5.8, 2.5), Vector3(f, -2.8, 2.05), Color8(90, 84, 76), Vector3(0, 0.15, 1))
	M.dpoly(sd, T, [Vector3(3.0, -2.82, 2.02), Vector3(4.6, -2.82, 2.02), Vector3(4.6, -2.82, 2.05), Vector3(3.0, -2.82, 2.05)], WM.X_RUST, Vector3(0, 1, 0))
	for i in 3:
		L.cylz(sd, T, 2.0 + i * 0.65, -4.9, 0.07, 0.95, 0.29, L.rp(Color8(60, 84, 70) if i != 1 else WM.X_RUST), 8)
	L.bx(sd, T, 4.2, 5.2, -5.2, -4.2, 0.07, 0.4, L.rp(WM.ORANGE))
	for q in 4:                                                                              # squared tunnel props
		for i in 4:
			L.bx(pt, T, 2.6, 5.2, -2.3 + i * 0.36, -2.0 + i * 0.36, 0.07 + q * 0.3, 0.35 + q * 0.3, L.rp(WM.SAWN.darkened(0.08 * float(q % 2))))
	_ob_box(2.6, 5.2, -2.3, -0.62, 0.07, 1.25, "prop stack")
	L.cylz(pt, T, 0.4, -1.4, 0.07, 0.95, 0.3, L.rp(WM.X_RUST), 8)                             # fire barrel
	_ob_box(0.1, 0.7, -1.7, -1.1, 0.07, 2.4, "fire barrel")
	for i in 4:
		M.dpx(pt, T, Vector3(0.4, -1.4, 1.1 + i * 0.3), Color8(255, 170, 70) if i == 0 else Color8(96, 92, 86))
	L.rod(pt, T, Vector3(5.5, 0.4, 0.0), Vector3(5.5, 0.4, 3.6), 0.04, pole, 3)
	M.dpoly(pt, T, [Vector3(5.5, 0.4, 3.6), Vector3(5.5, 1.4, 3.4), Vector3(5.5, 1.3, 2.9), Vector3(5.5, 0.4, 3.0)], WM.TEAMG, Vector3.ZERO, true)
	_ob_cap(Vector3(5.5, 0.4, 0.0), Vector3(5.5, 0.4, 3.6), 0.05, "rag flag")
	_ob_box(-5.5, -0.8, -3.2, -2.7, 0.0, 1.95, "sawyer's walk")
	_ob_box(-0.95, 0.15, -3.8, -3.2, 0.0, 1.95, "second worker's place")


# ------------------------------------------------------------------ the saw, board by board
## The building's one log size: radius (x) and length (y), the mean of its pile and truck sources' logs (the same
## logs the vehicle and the pile draw).
static func log_rl(id: String) -> Vector2:
	if _LRL.has(id):
		return _LRL[id]
	var srcs: Array = [pile_slots(id)]
	if not truck_slots(id).is_empty():
		srcs.append(truck_slots(id))
	var v := Vector2.ZERO
	for sl: Array in srcs:
		v += _nominal(sl)
	v /= float(srcs.size())
	_LRL[id] = v
	return v


## Board thickness of building id's log giving bd boards.
static func board_t(id: String, bd: int) -> float:
	return 2.0 * log_rl(id).x / float(maxi(1, bd))


## Saw position along the log at frame k of a pass: 0..1 through the cut (k < CUTK), then back (k = 6 half way, 7 home).
static func pass_u(k: int) -> float:
	if k < CUTK:
		return float(k) / float(CUTK - 1)
	return 0.5 if k == CUTK else 0.0


## Where the cut board is while it goes from the log onto the bundle (k = 6, 7): [centre, half size].
static func _board_off(id: String, bd: int, j: int, k: int) -> Array:
	var r := log_rl(id).x
	var t := board_t(id, bd)
	var b: Array = BUNDLE[id]
	var bc: Vector2 = b[0]
	var top := float(b[6]) + bundle_h(id) * 2.0 + 0.15
	var tb: Array = TABLE[id]
	var tc: Vector2 = tb[0]
	var z0: float = tb[1]
	match id:
		"a_timber_yard":
			var zc := z0 + 2.0 * r - float(j) * t - t * 0.5
			if k == CUTK:
				return [Vector3(tc.x, tc.y, zc + 0.06), Vector3(2.3, 0.85 * r, t * 0.5)]
			return [Vector3(tc.x, -4.3, maxf(top, zc + 0.3)), Vector3(2.3, 0.85 * r, t * 0.5)]
		"b_sawmill":
			if k == CUTK:   # dropped flat on the out-feed rolls
				return [Vector3(2.3, -5.45, 0.98 + t * 0.5), Vector3(0.95, 0.85 * r, t * 0.5)]
			return [Vector3(2.35, -4.35, maxf(top, 1.3)), Vector3(0.95, 0.85 * r, t * 0.5)]
	var zx := z0 + 2.0 * r - float(j) * t - t * 0.5
	if k == CUTK:
		return [Vector3(tc.x, tc.y, zx + 0.1), Vector3(1.7, 0.85 * r, t * 0.5)]
	return [Vector3(bc.x, -2.9, maxf(top, 1.6)), Vector3(1.7, 0.85 * r, t * 0.5)]


## The log on the saw table giving bd boards with j already off, frame k of the pass; bd 0: no log, the saw parked.
static func saw(S: Array, T: Dictionary, id: String, bd: int, j: int, k: int) -> void:
	bd = bd if BD.has(bd) else 0
	j = clampi(j, 0, maxi(0, bd - 1))
	k = posmod(k, KS)
	match id:
		"a_timber_yard": _a_saw(S, T, bd, j, k)
		"b_sawmill": _b_saw(S, T, bd, j, k)
		"x_cutters_camp": _x_saw(S, T, bd, j, k)
	if bd > 0 and k >= CUTK:
		var bo := _board_off(id, bd, j, k)
		_board(M.part(S, 2), T, bo[0], bo[1], WM.SAWN)


## A log or cant from f0 to f1, r0 to r1 (sawn faces flat, bark on the uncut sides), bottom z0, height h; round
## while nothing is off it.
static func _cant(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z0: float, h: float, round_log: bool) -> void:
	if round_log:
		var rr := (r1 - r0) * 0.5
		WM.wood_log(pt, T, Vector3(f0, (r0 + r1) * 0.5, z0 + rr), Vector3(f1, (r0 + r1) * 0.5, z0 + rr), rr, rr * 0.92)
		return
	if h < 0.02:
		return
	L.bx(pt, T, f0, f1, r0, r1, z0, z0 + h, L.rp(WM.SAWN))
	for e: float in [f0 - 0.005, f1 + 0.005]:
		M.dline(pt, T, Vector3(e, r0, z0 + h * 0.5), Vector3(e, r1, z0 + h * 0.5), WM.SAWN.darkened(0.25), Vector3(signf(e - (f0 + f1) * 0.5), 0, 0))


# --- Human A: Wood-Mizer LT40 style band mill: the log lies still on the bed, the head runs along it and takes a board
# off the top each pass, then runs back raised; the sawyer walks with the head on the back side at its control box.
static func _a_gx(bd: int, k: int) -> float:
	if bd == 0:
		return -6.45
	return lerpf(-6.45, -1.05, pass_u(k))


static func _a_saw(S: Array, T: Dictionary, bd: int, j: int, k: int) -> void:
	var ml := M.part(S, 1)
	var tb: Array = TABLE["a_timber_yard"]
	var tc: Vector2 = tb[0]
	var z0: float = tb[1]
	var ln := log_rl("a_timber_yard").y
	var f0 := tc.x - ln * 0.5
	var f1 := tc.x + ln * 0.5
	var gx := _a_gx(bd, k)
	var lift := 0.3
	var cut := bd > 0 and k < CUTK
	if bd > 0:
		var r := log_rl("a_timber_yard").x
		var t := board_t("a_timber_yard", bd)
		var off := j + (1 if k >= CUTK else 0)
		var h := 2.0 * r - float(off) * t
		_cant(ml, T, f0, f1, tc.y - (r if off == 0 else 0.85 * r), tc.y + (r if off == 0 else 0.85 * r), z0, h, off == 0)
		var zc := z0 + 2.0 * r - float(j + 1) * t                                            # the blade's cut this pass
		lift = zc - 1.245 + (0.0 if cut else 0.16)
		if cut and gx > f0:
			var ce := minf(gx, f1)
			for s: float in [-1.0, 1.0]:                                                     # kerf behind the head
				M.dline(ml, T, Vector3(f0, tc.y + s * 0.86 * r, zc), Vector3(ce, tc.y + s * 0.86 * r, zc), WM.DARK, Vector3(0, s, 0))
			dust(S, T, Vector3(gx + 0.1, tc.y + 0.75, zc), Vector3(0.15, 1.0, 0.0), 10, k, 101)
	for r: float in [-6.15, -4.85]:                                                          # head on its carriage legs
		L.bx(ml, T, gx - 0.15, gx + 0.15, r - 0.1, r + 0.1, z0, 1.9 + lift, L.rp(WM.STEEL_D))
	L.bx(ml, T, gx - 0.25, gx + 0.25, -6.5, -4.5, 1.6 + lift, 2.1 + lift, L.rp(WM.OCHRE))
	for r: float in [-6.2, -4.8]:
		L.cylf(ml, T, gx + 0.25, gx + 0.32, 0.36, 1.85 + lift, L.rp(WM.OCHRE), 10, {}, -1.0, r)
	L.bx(ml, T, gx - 0.3, gx + 0.2, -5.8, -5.2, 2.1 + lift, 2.55 + lift, L.rp(WM.A_DARK))
	L.bx(ml, T, gx + 0.22, gx + 0.42, -6.72, -6.52, 1.05, 1.4, L.rp(WM.DARK))                 # control box, back side
	M.dpx(ml, T, Vector3(gx + 0.43, -6.6, 1.32), WM.AMBER if cut else WM.LENS, Vector3(1, 0, 0))
	if bd > 0:
		smoke(S, T, Vector3(gx - 0.05, -5.5, 2.55 + lift), 3 if cut else 1, k)
		haze(S, T, Vector3(gx + 0.2, -3.0, 3.6), 4, k, Vector3(0.0, -0.6, 1.0), Color8(150, 146, 134) if cut else Color8(124, 124, 120))


# --- Human B: the carriage runs the log past the circular headsaw (the blade at the log's face); each pass slabs one
# board off the face, which drops on the out-feed rolls; the setworks move the log over one board for the next pass.
static func _b_dx(bd: int, k: int) -> float:
	if bd == 0:
		return -1.4
	return lerpf(-1.4, 2.9, pass_u(k))


static func _b_saw(S: Array, T: Dictionary, bd: int, j: int, k: int) -> void:
	var ml := M.part(S, 1)
	var dx := _b_dx(bd, k)
	var c := -3.1 + dx
	var cut := bd > 0 and k < CUTK
	var rhi := -3.95
	if bd > 0:
		var r := log_rl("b_sawmill").x
		var hl := log_rl("b_sawmill").y * 0.5
		var t := board_t("b_sawmill", bd)
		var off := j + (1 if k >= CUTK else 0)
		var rlo := -4.55 - t
		rhi = rlo + 2.0 * r - float(off) * t
		_cant(ml, T, c - hl, c + hl, rlo, rhi, 0.75, 2.0 * r, off == 0)
		var front := c + hl
		if cut and front > 0.6:
			M.dline(ml, T, Vector3(0.6, -4.55, 0.75 + 2.0 * r + 0.01), Vector3(front, -4.55, 0.75 + 2.0 * r + 0.01), WM.DARK, Vector3(0, 0, 1))
			dust(S, T, Vector3(0.6, -4.7, 0.9), Vector3(0.2, -1.0, 0.0), 12, k, 211)
			if front > 0.9:   # the board coming off, sliding out on the far side of the blade
				L.bx(ml, T, 0.75, front, -4.55 - t, -4.56, 0.78, 0.75 + 2.0 * r * 0.85, L.rp(WM.SAWN))
	L.bx(ml, T, c - 1.2, c + 1.2, -4.8, -3.5, 0.3, 0.75, L.rp(WM.B_DARK))                   # carriage
	for f: float in [c - 1.0, c + 1.0]:                                                      # knees behind the log
		L.bx(ml, T, f - 0.12, f + 0.12, rhi + 0.02, rhi + 0.24, 0.75, 1.5, L.rp(WM.STEEL_D))
	if cut:
		var sw := M.part(S, 1)
		for i in 6:   # teeth streaking round the turning blade
			var a := TAU * float(i) / 6.0 + float(k) * 0.7
			M.dpx(sw, T, Vector3(0.6 + cos(a) * 0.72, -4.54, 1.25 + sin(a) * 0.72), Color8(176, 176, 168), Vector3(0, 1, 0))
		haze(S, T, Vector3(6.6, -6.4, 8.55), 4, k, Vector3(0.35, 0.15, 1.0), Color8(74, 70, 66), 0.15, 0.5)


# --- Shadow: chainsaw (Alaskan) mill: the mill rides on the log's top, the sawyer pushes it along by the powerhead and
# carries it back; each pass takes a plank off the top.
static func _x_cf(bd: int, k: int) -> float:
	if bd == 0:
		return -3.2
	return lerpf(-5.45, -1.2, pass_u(k))


static func _x_saw(S: Array, T: Dictionary, bd: int, j: int, k: int) -> void:
	var pt := M.part(S, 1)
	var tb: Array = TABLE["x_cutters_camp"]
	var tc: Vector2 = tb[0]
	var z0: float = tb[1]
	var ln := log_rl("x_cutters_camp").y
	if bd == 0:   # the mill set down on its stand beside the trestles
		L.bx(pt, T, -3.7, -2.7, -2.5, -2.3, 0.0, 0.45, L.rp(WM.BARK_D))
		L.bx(pt, T, -3.35, -3.15, -2.95, -1.0, 0.45, 0.55, L.rp(WM.STEEL_D))
		L.bx(pt, T, -3.45, -3.05, -3.0, -2.75, 0.45, 0.75, L.rp(WM.ORANGE))
		return
	var r := log_rl("x_cutters_camp").x
	var t := board_t("x_cutters_camp", bd)
	var cut := k < CUTK
	var off := j + (1 if k >= CUTK else 0)
	var h := 2.0 * r - float(off) * t
	_cant(pt, T, tc.x - ln * 0.5, tc.x + ln * 0.5, tc.y - (r if off == 0 else 0.85 * r), tc.y + (r if off == 0 else 0.85 * r), z0, h, off == 0)
	var ztop := z0 + 2.0 * r - float(j) * t
	var zc := ztop - t
	var cf := _x_cf(bd, k)
	var lift := 0.0 if cut else 0.16
	for s: float in [-1.0, 1.0]:                                                             # guide rails on the log top
		L.bx(pt, T, tc.x - ln * 0.5 + 0.2, tc.x + ln * 0.5 - 0.2, tc.y + s * 0.42 - 0.03, tc.y + s * 0.42 + 0.03, ztop + 0.01, ztop + 0.06, L.rp(WM.STEEL))
	L.bx(pt, T, cf - 0.1, cf + 0.1, tc.y - r - 0.2, tc.y + r + 0.2, zc + lift, ztop + 0.12 + lift, L.rp(WM.STEEL_D))   # bar frame
	L.bx(pt, T, cf - 0.2, cf + 0.15, tc.y - r - 0.95, tc.y - r - 0.6, zc - 0.05 + lift, zc + 0.25 + lift, L.rp(WM.ORANGE))   # powerhead
	if cut:
		M.dline(pt, T, Vector3(tc.x - ln * 0.5, tc.y - 0.86 * r, zc), Vector3(cf, tc.y - 0.86 * r, zc), WM.DARK, Vector3(0, -1, 0))
		dust(S, T, Vector3(cf, tc.y + r + 0.2, zc), Vector3(0.1, 1.0, 0.0), 11, k, 307)
		smoke(S, T, Vector3(cf - 0.05, tc.y - r - 0.8, zc + 0.3), 2, k)


# ------------------------------------------------------------------ the workers
## n = 1 the sawyer working the saw, n = 2 the second worker (the driver helping) taking the board off; frame k of the
## pass (the saw's frame).
static func workers(S: Array, T: Dictionary, id: String, n: int, k: int) -> void:
	k = posmod(k, KS)
	var cut := k < CUTK
	var stride := 0.45 if k % 2 == 0 else -0.45
	match id:
		"a_timber_yard":
			if n == 1:
				var gx := _a_gx(1, k)
				var c := Vector3(gx + 0.32, -6.62, 1.25)
				figure(S, T, Vector3(gx + 0.45, -7.05, 0.1), PI * 0.5 - 0.3, "a", [c - Vector3(0.12, 0, 0), c + Vector3(0.12, 0, -0.04)], stride if cut else 0.0, 0.06)
			else:
				var p := Vector3(-6.55, -3.95, 0.1)
				if k == CUTK:
					figure(S, T, p, -0.35, "a", [Vector3(-6.05, -4.75, 1.25), Vector3(-6.05, -4.45, 1.2)], -0.4, 0.22)
				elif k == CUTK + 1:
					figure(S, T, p, -0.2, "a", [Vector3(-6.0, -4.45, 1.55), Vector3(-6.0, -4.15, 1.55)], 0.2, 0.08)
				else:
					figure(S, T, p, -0.3, "a", [], 0.0, 0.02)
		"b_sawmill":
			if n == 1:
				var lv := 0.35 if cut else -0.42
				var pv := Vector3(1.05, -3.75, 0.9)
				var hn := pv + Vector3(-sin(lv) * 0.55, 0.0, cos(lv) * 0.55)
				var ml := M.part(S, 1)
				L.bx(ml, T, 0.95, 1.15, -3.85, -3.65, 0.08, 0.9, L.rp(WM.B_DARK))
				L.rod(ml, T, pv, hn, 0.035, L.rp(WM.STEEL), 4)
				M.dpx(ml, T, hn, WM.RED)
				figure(S, T, Vector3(1.55, -3.05, 0.08), PI * 1.25, "b", [hn + Vector3(0.05, 0.06, 0), hn + Vector3(-0.02, -0.06, -0.03)], 0.35, 0.04 + 0.08 * lv)
			else:
				var wp := Vector3(2.4, -4.3, 0.08)
				if k == CUTK:
					figure(S, T, wp, -PI * 0.5, "b", [Vector3(1.9, -5.15, 1.05), Vector3(2.8, -5.15, 1.05)], -0.4, 0.16)
				elif k == CUTK + 1:
					figure(S, T, wp, PI * 0.5, "b", [Vector3(1.95, -4.35, 1.4), Vector3(2.75, -4.35, 1.4)], 0.3, 0.06)
				else:
					figure(S, T, wp, -PI * 0.5, "b", [], 0.0, 0.02)
		"x_cutters_camp":
			if n == 1:
				var cf := _x_cf(1, k)
				var tc: Vector2 = TABLE["x_cutters_camp"][0]
				var zc := 0.85 + 0.55
				figure(S, T, Vector3(cf + 0.15, -2.95, 0.07), PI * 0.5 - 0.25, "x",
					[Vector3(cf - 0.12, tc.y - 1.0, zc + 0.18), Vector3(cf + 0.2, tc.y - 1.0, zc + 0.1)], stride if cut else 0.0, 0.12 if cut else 0.02)
			else:
				var p := Vector3(-0.45, -3.5, 0.07)
				if k == CUTK:
					figure(S, T, p, PI - 0.6, "x", [Vector3(-1.25, -1.9, 1.45), Vector3(-1.25, -1.5, 1.45)], -0.4, 0.2)
				elif k == CUTK + 1:
					figure(S, T, p, PI - 0.3, "x", [Vector3(-1.4, -2.95, 1.65), Vector3(-1.4, -2.65, 1.65)], 0.2, 0.08)
				else:
					figure(S, T, p, PI - 0.4, "x", [], 0.0, 0.02)


## A 1.8 m worker of side "a" (Work Crew: olive coverall, orange forestry helmet, hi-vis vest), "b" (Works Crew:
## rust overalls, steel helmet) or "x" (Cell Sapper: civilian clothes, head scarf), as WM.worker, posed: feet at p,
## facing yaw, hands at the two given points (building frame; empty = hands at the hips), stride -1..1, lean (m).
static func figure(S: Array, T: Dictionary, p: Vector3, yaw: float, side: String, hands := [], stride := 0.0, lean := 0.0) -> void:
	var pt := M.part(S, 2)
	var cloth := Color8(96, 104, 80)
	var vest := WM.HIVIS
	var helm := WM.ORANGE
	match side:
		"b":
			cloth = Color8(150, 104, 56)
			vest = Color8(112, 110, 102)
			helm = Color8(84, 86, 72)
		"x":
			cloth = Color8(78, 74, 60)
			vest = Color8(52, 54, 46)
			helm = Color8(118, 106, 84)
	var f := Vector3(cos(yaw), sin(yaw), 0)
	var sd := Vector3(-sin(yaw), cos(yaw), 0)
	var up := Vector3(0, 0, 1)
	var hip := p + up * (0.92 - 0.04 * absf(stride))
	var chest := hip + up * 0.5 + f * lean
	for s: float in [-1.0, 1.0]:
		var h := hip + sd * 0.1 * s
		var ft := p + sd * 0.12 * s + f * (0.05 * s + 0.3 * stride * s)
		var kn := (h + ft) * 0.5 + f * 0.07 + up * 0.03 * absf(stride)
		L.rod(pt, T, h, kn, 0.08, L.rp(cloth.darkened(0.12)), 5)
		L.rod(pt, T, kn, ft, 0.07, L.rp(cloth.darkened(0.12)), 5)
		M.dpx(pt, T, ft + f * 0.06, Color8(34, 30, 26))
	L.rod(pt, T, hip, chest + up * 0.03, 0.17, L.rp(cloth), 6)
	L.rod(pt, T, hip + up * 0.16 + f * lean * 0.3, chest - up * 0.02, 0.19, L.rp(vest), 6)
	var hc := chest + up * 0.22 + f * lean * 0.25
	L.cylz(pt, T, hc.x, hc.y, hc.z - 0.11, hc.z + 0.09, 0.095, L.rp(WM.SKIN), 7)
	if side == "x":
		L.cylz(pt, T, hc.x, hc.y, hc.z - 0.03, hc.z + 0.13, 0.115, L.rp(helm), 8, {}, 0.09)
		L.rod(pt, T, hc - f * 0.08, hc - f * 0.2 - up * 0.14, 0.04, L.rp(helm), 4)
	else:
		L.cylz(pt, T, hc.x, hc.y, hc.z + 0.01, hc.z + 0.15, 0.13, L.rp(helm), 8, {}, 0.08)
		if side == "a":
			M.dline(pt, T, hc + f * 0.12 - sd * 0.08, hc + f * 0.12 + sd * 0.08, Color8(40, 40, 38))
	var hs: Array = hands if hands.size() == 2 else [hip - sd * 0.26 + up * 0.05, hip + sd * 0.26 + up * 0.05]
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var sh := chest - up * 0.03 + sd * 0.2 * s
		var hd: Vector3 = hs[i]
		var el := (sh + hd) * 0.5 - up * 0.08 + sd * 0.06 * s
		L.rod(pt, T, sh, el, 0.055, L.rp(cloth), 4)
		L.rod(pt, T, el, hd, 0.05, L.rp(cloth), 4)
		M.dpx(pt, T, hd, WM.SKIN)


## Sawdust thrown from a cut: n pale specks spread from c along dir, falling, varied by frame k.
static func dust(S: Array, T: Dictionary, c: Vector3, dir: Vector3, n: int, k: int, seed: int) -> void:
	var dp := M.part(S, 2)
	for i in n:
		var t := _h(seed + i * 7 + k * 31)
		var sp := (_h(seed + i * 13 + k * 17) - 0.5) * 0.5
		var q := c + dir * (0.15 + t * 1.1) + Vector3(sp, -sp, 0.0) * 0.6
		q.z = maxf(0.12, c.z + 0.2 * t - 1.1 * t * t)
		M.dpx(dp, T, q, WM.DUST if i % 3 != 0 else WM.SAWN)


## Exhaust: grey puffs rising from p, drifting with frame k.
static func smoke(S: Array, T: Dictionary, p: Vector3, n: int, k: int, col := Color8(96, 94, 90)) -> void:
	var dp := M.part(S, 2)
	for i in n:
		var z := 0.18 + i * 0.24 + 0.08 * float(k % 3)
		M.dpx(dp, T, p + Vector3(0.05 * i + 0.04 * float(k % 2), -0.04 * i, z), col.lightened(0.06 * i))


## Exhaust and sawdust haze rising from p in n puffs over the pass, drifting along drift.
static func haze(S: Array, T: Dictionary, p: Vector3, n: int, k: int, drift: Vector3, col: Color, size := 0.13, gap := 0.55) -> void:
	var pt := M.part(S, 2)
	for i in n:
		var t := float(i) + float(k % CUTK) / float(CUTK)
		var q := p + drift * (t * gap)
		var rr := size * (1.0 + 0.22 * t)
		L.cylz(pt, T, q.x, q.y, q.z - rr * 0.6, q.z + rr * 0.6, rr, L.rp(col.lightened(0.05 * t)), 6, {"edge": false})


# ------------------------------------------------------------------ the transfer device
## Cranes: column centre C, slewing bearing top zb, main boom pivot po out from the column axis at pz, main boom L1,
## telescopic jib j0..j1, link lk from the jib tip down to the rotator, rotator ro above the grip point (the centre of
## the log), boom and jib radii br/jr, main boom elevation limits b0..b1 (degrees), house radius hr, boom colour col.
## Human A: a small fixed unmanned pedestal knuckle-boom crane (reach about 7.5 m); Human B: the approved pedestal
## log loader (its raised cab slews with the house).
const CR := {
	"a_timber_yard": {"C": Vector2(0.0, -1.4), "zb": 2.55, "po": 0.3, "pz": 2.85, "L1": 2.4, "j0": 1.1, "j1": 5.4,
		"lk": 0.22, "ro": 0.7, "br": 0.15, "jr": 0.12, "b0": -12.0, "b1": 80.0, "hr": 0.42, "go": 0.3},
	"b_sawmill": {"C": Vector2(1.6, 1.4), "zb": 3.15, "po": 0.3, "pz": 4.05, "L1": 3.6, "j0": 1.5, "j1": 5.6,
		"lk": 0.25, "ro": 0.9, "br": 0.19, "jr": 0.15, "b0": -16.0, "b1": 80.0, "hr": 0.7},
}
## Shadow rolling gantry: A-frames at f GF0 and GF1 rolling along r on two ground rails (r GR0..GR1), legs splayed GLEG
## either way along the rail, beam along f at GZ; trolley and chain hoist with a spreader bar and two log tongs.
const GF0 := -5.9
const GF1 := 1.4          # was -0.5: moved past the pile now centred under the truck's release spot (need 2036, seq 2095)
const GR0 := -3.0
const GR1 := 2.05
const GLEG := 0.75
const GZ := 4.2
## Fixed poses: [grip point (log centre), log yaw (rad), main boom elevation (deg)]; "down": waypoints from the hold
## onto the saw table; "back": waypoints from the table to rest (out under the eave). Hover poses over each source
## are worked out from its slots (_hover).
const KEY := {
	"a_timber_yard": {"rest": [Vector3(-3.3, -0.9, 3.0), 0.0, 40.0], "hold": [Vector3(-3.75, -2.6, 2.0), 0.0, 4.0],
		"down": [[Vector3(-3.75, -3.7, 1.9), 0.0], [Vector3(-3.75, -4.85, 1.9), 0.0]],
		"back": [[Vector3(-3.75, -4.9, 1.95), 0.0], [Vector3(-3.75, -3.7, 1.9), 0.0], [Vector3(-4.0, -2.4, 2.1), 4.0]],
		"hb": 45.0},
	"b_sawmill": {"rest": [Vector3(-2.4, 1.4, 3.6), 0.0, 60.0], "hold": [Vector3(-4.5, -1.5, 2.2), 0.0, -4.0],
		"down": [[Vector3(-4.5, -2.7, 1.9), -14.0], [Vector3(-4.5, -3.6, 1.8), -16.0]],
		"back": [[Vector3(-4.5, -3.7, 1.9), -16.0], [Vector3(-4.5, -2.5, 2.3), -10.0]],
		"hb": 30.0},
	"x_cutters_camp": {"rest": [Vector3(-3.2, -1.6, 2.9), 0.0, 0.0], "hold": [Vector3(-3.2, -1.6, 2.42), 0.0, 0.0],
		"down": [], "back": [], "hb": 0.0},
}
const EMPTY_R := 0.25     # grapple opening used when the device holds no log


static func _src_slots(id: String, src: String) -> Array:
	return truck_slots(id) if src == "truck" else pile_slots(id)


## A slot [a, b, r] as a grip pose: centre, yaw, pitch, length, radius.
static func _slot_pose(s: Array) -> Dictionary:
	var a: Vector3 = s[0]
	var b: Vector3 = s[1]
	var d := b - a
	return {"g": (a + b) * 0.5, "yaw": atan2(d.y, d.x), "pitch": atan2(d.z, Vector2(d.x, d.y).length()), "len": d.length(), "r": float(s[2])}


## Over the middle of a source, high enough to carry a log clear of the full pile or load (Human A bunk stakes: tops at
## 3.05 m in the units tool's shapes; the stand-in used before stood at 2.6 m, rev12c finding 3).
static func _hover(id: String, src: String) -> Vector3:
	var sl := _src_slots(id, src)
	var c := Vector3.ZERO
	var top := 0.0
	for s: Array in sl:
		c += ((s[0] as Vector3) + (s[1] as Vector3)) * 0.5
		top = maxf(top, maxf((s[0] as Vector3).z, (s[1] as Vector3).z) + float(s[2]))
	c /= float(maxi(1, sl.size()))
	if src == "truck" and id == "a_timber_yard":
		top = maxf(top, 3.05)
	return Vector3(c.x, c.y, maxf(top + 0.7, 2.3))


## Trapezoid speed profile (a quarter of the move speeding up, a quarter slowing down): smooth starts and stops.
static func _ease(t: float) -> float:
	var a := 0.25
	t = clampf(t, 0.0, 1.0)
	if t < a:
		return t * t / (2.0 * a * (1.0 - a))
	if t > 1.0 - a:
		return 1.0 - (1.0 - t) * (1.0 - t) / (2.0 * a * (1.0 - a))
	return (t - a * 0.5) / (1.0 - a)


static func _wrap_near(x: float, ref: float, period: float) -> float:
	while x - ref > period * 0.5:
		x -= period
	while x - ref < -period * 0.5:
		x += period
	return x


## Pose along a path of waypoint poses at eased fraction t: cranes move in cylinder coordinates about their column
## (slew, reach, height), the gantry in straight lines; speed even along the path, by length.
static func _path(id: String, W: Array, t: float) -> Dictionary:
	var cyl := CR.has(id)
	var C: Vector2 = CR[id]["C"] if cyl else Vector2.ZERO
	var Q: Array = []
	var th0 := 0.0
	var yw0 := float(W[0]["yaw"])
	for i in W.size():
		var p: Dictionary = W[i]
		var g: Vector3 = p["g"]
		var q := g
		if cyl:
			var th := atan2(g.y - C.y, g.x - C.x)
			if i > 0:
				th = _wrap_near(th, th0, TAU)
			th0 = th
			q = Vector3(th, Vector2(g.x - C.x, g.y - C.y).length(), g.z)
		var yw := _wrap_near(float(p["yaw"]), yw0, PI)
		yw0 = yw
		Q.append([q, yw])
	var lens: Array = [0.0]
	for i in range(1, Q.size()):
		var a: Vector3 = Q[i - 1][0]
		var b: Vector3 = Q[i][0]
		var d := b - a
		if cyl:
			d.x *= (a.y + b.y) * 0.5
		lens.append(float(lens[i - 1]) + maxf(d.length(), 0.001))
	var s := _ease(t) * float(lens[lens.size() - 1])
	var i := 1
	while i < Q.size() - 1 and float(lens[i]) < s:
		i += 1
	var u := 0.0 if Q.size() < 2 else clampf((s - float(lens[i - 1])) / maxf(float(lens[i]) - float(lens[i - 1]), 0.0001), 0.0, 1.0)
	var j := mini(i, Q.size() - 1)
	var pa: Dictionary = W[i - 1] if Q.size() > 1 else W[0]
	var pb: Dictionary = W[j]
	var qa: Vector3 = Q[i - 1][0] if Q.size() > 1 else Q[0][0]
	var qb: Vector3 = Q[j][0]
	var q := qa.lerp(qb, u)
	var g := q
	if cyl:
		g = Vector3(C.x + cos(q.x) * q.y, C.y + sin(q.x) * q.y, q.z)
	var out := pb.duplicate()
	out["g"] = g
	out["yaw"] = lerpf(float(Q[i - 1][1] if Q.size() > 1 else Q[0][1]), float(Q[j][1]), u)
	for k: String in ["beta", "open", "pitch"]:
		out[k] = lerpf(float(pa.get(k, 0.0)), float(pb.get(k, 0.0)), u)
	return out


## Mean radius (x) and length (y) of a source's logs (log_rl averages the yard's sources).
static func _nominal(sl: Array) -> Vector2:
	var r := 0.0
	var ln := 0.0
	for s: Array in sl:
		r += float(s[2])
		ln += (s[0] as Vector3).distance_to(s[1])
	var n := float(maxi(1, sl.size()))
	return Vector2(r / n, ln / n)


static func _kp(k: Array, open: float) -> Dictionary:
	return {"g": k[0], "yaw": float(k[1]), "beta": float(k[2]), "open": open, "pitch": 0.0, "log": false}


## The device pose in frame fr (0..NF-1) of a cycle taking slot k of its source src ("truck" or "pile"), the log
## radius lr on the saw table; fr < 0: at rest (idle). Frames: 0-9 rest to over the source, 10-13 down to the slot,
## 14-15 the grapple closes, 16-17 the log lifted out to over the source (the sim's pick is frame 16), 18-29 swing to
## the hold beside the table, 30-34 lowering onto the table (30 = the hold, 34 = 3 cm above), 35 the grapple opens on
## the table (the log is the saw's from the drop), 36-46 back to rest.
static func dev_pose(id: String, src: String, k: int, fr: int) -> Dictionary:
	var K: Dictionary = KEY[id]
	var rest := _kp(K["rest"], 0.35)
	rest["r"] = EMPTY_R
	rest["len"] = 4.0
	if fr < 0 or src == "":
		return rest
	var sl := _src_slots(id, src)
	var sp := _slot_pose(sl[clampi(k, 0, sl.size() - 1)])
	var hy := float(_slot_pose(sl[0])["yaw"])
	var hb := float(K["hb"])
	var hov := {"g": _hover(id, src), "yaw": hy, "beta": hb, "open": 1.0, "pitch": 0.0, "log": false}
	var slot := {"g": sp["g"], "yaw": sp["yaw"], "beta": hb - 15.0, "open": 0.3, "pitch": float(sp["pitch"]), "log": false}
	var above := slot.duplicate()
	above["g"] = (sp["g"] as Vector3) + Vector3(0, 0, 0.7)
	var hold := _kp(K["hold"], 0.0)
	hold["log"] = true
	var tb: Array = TABLE[id]
	var nom := log_rl(id)
	# the carried log takes the building's one log size while it is lifted out (16-18): no jump on the table
	var ub := clampf((fr - 15) / 3.0, 0.0, 1.0) if fr >= 16 else 0.0
	var lr := lerpf(float(sp["r"]), nom.x, ub)
	var ll := lerpf(float(sp["len"]), nom.y, ub)
	var table := hold.duplicate()
	table["g"] = Vector3((tb[0] as Vector2).x, (tb[0] as Vector2).y, float(tb[1]) + lr + 0.03)
	if (K["down"] as Array).size() > 0:
		table["beta"] = float(K["down"][-1][1])
	var p: Dictionary
	if fr <= 9:
		p = _path(id, [rest, hov], fr / 9.0)
	elif fr <= 13:
		p = _path(id, [hov, above, slot], (fr - 9) / 4.0)
	elif fr <= 15:
		p = slot.duplicate()
		p["open"] = 0.15 if fr == 14 else 0.0
	elif fr <= 17:
		var s0 := slot.duplicate()
		s0["open"] = 0.0
		var up := s0.duplicate()
		up["g"] = (sp["g"] as Vector3) + Vector3(0, 0, 0.5)
		var hl := hov.duplicate()
		hl["open"] = 0.0
		hl["yaw"] = hy
		p = _path(id, [s0, up, hl], (fr - 15) / 3.0)
		p["log"] = true
	elif fr <= 29:
		var hl2 := hov.duplicate()
		hl2["open"] = 0.0
		p = _path(id, [hl2, hold], (fr - 18) / 12.0)
		p["log"] = true
	elif fr <= 34:
		var W: Array = [hold]
		for w: Array in K["down"]:
			var q := hold.duplicate()
			q["g"] = w[0]
			q["beta"] = float(w[1])
			W.append(q)
		W.append(table)
		p = _path(id, W, (fr - 30) / 4.0)
		p["log"] = true
	elif fr == 35:
		p = table.duplicate()
		p["open"] = 0.6
		p["log"] = false
	else:
		var tb2 := table.duplicate()
		tb2["open"] = 1.0
		tb2["log"] = false
		var W2: Array = [tb2]
		for w: Array in K["back"]:
			var q := tb2.duplicate()
			q["g"] = w[0]
			q["beta"] = float(w[1])
			W2.append(q)
		W2.append(rest)
		p = _path(id, W2, (fr - 35) / 12.0)
		p["log"] = false
	p["r"] = lr if bool(p.get("log", false)) or (fr >= 10 and fr <= 15) else EMPTY_R
	p["len"] = ll
	if bool(p.get("log", false)) and fr >= 18:
		p["pitch"] = 0.0
	return p


## Crane joints for a pose: slew th (house direction u), boom pivot P, knuckle K, jib tip, rotator R. The main boom
## takes the pose's elevation when the telescopic jib can then reach (j0..j1), else the nearest one that can.
static func _solve(id: String, p: Dictionary) -> Dictionary:
	var c: Dictionary = CR[id]
	var C: Vector2 = c["C"]
	var yg := float(p.get("yaw", 0.0))
	var g: Vector3 = (p["g"] as Vector3) + Vector3(cos(yg), sin(yg), 0.0) * float(c.get("go", 0.0))   # grip point
	var R := g + Vector3(0, 0, float(c["ro"]))
	var tip := R + Vector3(0, 0, float(c["lk"]))
	var th := atan2(tip.y - C.y, tip.x - C.x)
	var u := Vector3(cos(th), sin(th), 0.0)
	var P := Vector3(C.x, C.y, float(c["pz"])) + u * float(c["po"])
	var bp := clampf(float(p.get("beta", 30.0)), float(c["b0"]), float(c["b1"]))
	var bs := bp
	var ok := false
	for i in 240:
		for sg: float in [1.0, -1.0]:
			var b := bp + sg * float(i) * 0.5
			if b < float(c["b0"]) or b > float(c["b1"]):
				continue
			var Kb := P + (u * cos(deg_to_rad(b)) + Vector3(0, 0, sin(deg_to_rad(b)))) * float(c["L1"])
			var jl := Kb.distance_to(tip)
			if jl >= float(c["j0"]) and jl <= float(c["j1"]):
				bs = b
				ok = true
				break
		if ok:
			break
	var K := P + (u * cos(deg_to_rad(bs)) + Vector3(0, 0, sin(deg_to_rad(bs)))) * float(c["L1"])
	return {"th": th, "u": u, "n": Vector3(-u.y, u.x, 0.0), "P": P, "K": K, "tip": tip, "R": R, "g": g, "jl": K.distance_to(tip), "beta": bs, "ok": ok,
		"Cz": Vector3(C.x, C.y, float(c["zb"]))}


## Grapple tines [root, elbow, tip] (two pairs along the log, one tine each side), opening o (0: shut round the log).
static func _tines(R: Vector3, g: Vector3, yaw: float, rl: float, o: float) -> Array:
	var a := Vector3(cos(yaw), sin(yaw), 0.0)
	var n := Vector3(-sin(yaw), cos(yaw), 0.0)
	var Rg := R - Vector3(0, 0, 0.18)
	var out: Array = []
	for e: float in [-0.16, 0.16]:
		for s: float in [-1.0, 1.0]:
			var root := Rg + a * e + n * s * 0.1
			var ec := g + a * e + n * s * (rl + 0.06) + Vector3(0, 0, rl * 0.45)
			var tc := g + a * e + n * s * (rl * 0.9) + Vector3(0, 0, -rl * 0.1)
			var eo := Rg + a * e + n * s * (rl + 0.45) + Vector3(0, 0, -0.2)
			var to := Rg + a * e + n * s * (rl + 0.35) + Vector3(0, 0, -0.2 - rl * 1.1)
			out.append([root, ec.lerp(eo, o), tc.lerp(to, o)])
	return out


static func _log_ends(p: Dictionary) -> Array:
	var yaw := float(p["yaw"])
	var pc := float(p.get("pitch", 0.0))
	var d := Vector3(cos(yaw) * cos(pc), sin(yaw) * cos(pc), sin(pc))
	var g: Vector3 = p["g"]
	return [g - d * float(p["len"]) * 0.5, g + d * float(p["len"]) * 0.5]


## Gantry joints for a pose: frame position along the rails gy, trolley f, hook height.
static func _gantry(p: Dictionary) -> Dictionary:
	var g: Vector3 = p["g"]
	var gy := clampf(g.y, GR0 + GLEG + 0.1, GR1 - GLEG - 0.1)
	return {"gy": gy, "f": g.x, "hz": g.z + float(p["r"]) + 0.12, "g": g}


## Draws the device: a = {src, k, f} (frame f of a cycle on slot k of source src) or {rest: true}.
static func dev(S: Array, T: Dictionary, id: String, a: Dictionary) -> void:
	var fr := -1 if bool(a.get("rest", false)) else _i(a, "f", -1)
	var p := dev_pose(id, String(a.get("src", "")), _i(a, "k"), fr)
	var pt := M.part(S, 1)
	var rl := float(p["r"])
	if CR.has(id):
		var c: Dictionary = CR[id]
		var J := _solve(id, p)
		var u: Vector3 = J["u"]
		var n: Vector3 = J["n"]
		var Cz: Vector3 = J["Cz"]
		var P: Vector3 = J["P"]
		var K: Vector3 = J["K"]
		var tip: Vector3 = J["tip"]
		var R: Vector3 = J["R"]
		var hr := float(c["hr"])
		var col: Array = L.rp(WM.OCHRE)
		var dk: Array = L.rp(WM.STEEL_D)
		var up := Vector3(0, 0, 1)
		L.cylz(pt, T, Cz.x, Cz.y, Cz.z, Cz.z + 0.16, hr, L.rp(WM.DARK), 12)                       # slewing ring
		L.beam(pt, T, Cz - u * hr * 0.95 + up * 0.38, Cz + u * hr * 0.7 + up * 0.38, hr * 1.25, 0.44, col)   # house, valves
		if id == "b_sawmill":                                                                     # raised cab on the house
			L.beam(pt, T, Cz - u * 0.55 + n * 0.62 + up * 1.0, Cz + u * 0.45 + n * 0.62 + up * 1.0, 0.78, 1.1, L.rp(WM.B_HULL))
			L.beam(pt, T, Cz + u * 0.47 + n * 0.62 + up * 1.1, Cz + u * 0.5 + n * 0.62 + up * 1.1, 0.6, 0.6, L.rp(WM.GLASS))
			L.rod(pt, T, Cz + n * 0.62 + up * 0.2, Cz + n * 0.62 + up * 0.45, 0.12, dk, 6)
		L.beam(pt, T, P - u * 0.16, P + u * 0.16, 0.34, 0.3, dk)                                  # boom pivot
		L.rod(pt, T, Cz + u * hr * 0.55 + up * 0.22, P + (K - P) * 0.5 - (K - P).cross(n).normalized() * 0.12, 0.06, L.rp(WM.STEEL), 5)  # lift ram
		L.beam(pt, T, P, K, float(c["br"]) * 1.6, float(c["br"]) * 1.9, col)                     # main boom
		var jl := float(J["jl"])
		var d := (tip - K) / maxf(jl, 0.001)
		var j0 := float(c["j0"])
		L.beam(pt, T, K - d * 0.22, K + d * minf(jl, j0), float(c["jr"]) * 1.8, float(c["jr"]) * 2.0, col)   # jib, outer
		if jl > j0 - 0.2:
			L.beam(pt, T, K + d * (j0 - 0.3), tip, float(c["jr"]) * 1.25, float(c["jr"]) * 1.4, L.rp(WM.OCHRE.lightened(0.15)))   # telescope
		L.rod(pt, T, P + (K - P) * 0.62 + up * 0.16, K + d * 0.75 + up * 0.13, 0.05, L.rp(WM.STEEL), 4)   # jib ram
		L.rod(pt, T, tip, R + up * 0.08, 0.045, dk, 4)                                            # link
		L.cylz(pt, T, R.x, R.y, R.z - 0.12, R.z + 0.08, 0.12, L.rp(WM.DARK), 8)                  # rotator
		var yaw := float(p["yaw"])
		var ax := Vector3(cos(yaw), sin(yaw), 0.0)
		var Rg := R - up * 0.18
		L.beam(pt, T, Rg - ax * 0.28, Rg + ax * 0.28, 0.24, 0.2, L.rp(WM.DARK))                 # grapple head
		for tn: Array in _tines(R, J["g"], yaw, rl, float(p["open"])):
			L.rod(pt, T, tn[0], tn[1], 0.045, L.rp(WM.DARK), 4)
			L.rod(pt, T, tn[1], tn[2], 0.04, L.rp(WM.DARK), 4)
	else:
		_gantry_draw(pt, T, p)
	if bool(p.get("log", false)):
		var e := _log_ends(p)
		WM.wood_log(pt, T, e[0], e[1], rl, rl * 0.88)


static func _gantry_draw(pt: Dictionary, T: Dictionary, p: Dictionary) -> void:
	var G := _gantry(p)
	var gy := float(G["gy"])
	var tf := float(G["f"])
	var hz := float(G["hz"])
	var g: Vector3 = p["g"]
	var rl := float(p["r"])
	var fr: Array = L.rp(WM.X_RUST)
	for f: float in [GF0, GF1]:
		var ap := Vector3(f, gy, GZ)
		for s: float in [-1.0, 1.0]:
			L.beam(pt, T, ap, Vector3(f, gy + s * GLEG, 0.32), 0.15, 0.15, fr)                     # A-frame leg
			L.bx(pt, T, f - 0.14, f + 0.14, gy + s * GLEG - 0.12, gy + s * GLEG + 0.12, 0.1, 0.32, L.rp(WM.X_BLK))   # wheel truck
		L.beam(pt, T, Vector3(f, gy - GLEG * 0.62, 1.3), Vector3(f, gy + GLEG * 0.62, 1.3), 0.1, 0.1, fr)    # tie
	L.beam(pt, T, Vector3(GF0 - 0.2, gy, GZ + 0.12), Vector3(GF1 + 0.2, gy, GZ + 0.12), 0.22, 0.3, L.rp(WM.X_PRIMER))   # beam
	L.bx(pt, T, tf - 0.25, tf + 0.25, gy - 0.2, gy + 0.2, GZ - 0.25, GZ - 0.03, L.rp(WM.X_BLK))          # trolley
	L.bx(pt, T, tf - 0.15, tf + 0.15, gy - 0.15, gy + 0.15, GZ - 0.72, GZ - 0.25, L.rp(WM.ORANGE))       # chain hoist
	L.rod(pt, T, Vector3(tf, gy, GZ - 0.72), Vector3(tf, gy, hz + 0.08), 0.025, L.rp(WM.STEEL_D), 3)   # chain
	L.rod(pt, T, Vector3(tf - 0.9, gy, hz), Vector3(tf + 0.9, gy, hz), 0.05, L.rp(WM.X_TAN_D), 4)     # spreader bar
	for tn: Array in _tongs(p):
		L.rod(pt, T, tn[0], tn[1], 0.035, L.rp(WM.X_BLK), 3)
		L.rod(pt, T, tn[1], tn[2], 0.035, L.rp(WM.X_BLK), 3)


## Log tongs under the spreader bar: [root, elbow, tip] at f +-0.8 either side of the log.
static func _tongs(p: Dictionary) -> Array:
	var G := _gantry(p)
	var g: Vector3 = p["g"]
	var rl := float(p["r"])
	var o := float(p["open"])
	var out: Array = []
	for e: float in [-0.8, 0.8]:
		for s: float in [-1.0, 1.0]:
			var root := Vector3(g.x + e, float(G["gy"]), float(G["hz"]))
			var ec := Vector3(g.x + e, g.y + s * (rl + 0.07), g.z + rl * 0.3)
			var tc := Vector3(g.x + e, g.y + s * rl * 0.9, g.z - rl * 0.1)
			var eo := Vector3(g.x + e, g.y + s * (rl + 0.3), g.z + rl * 0.5)
			var to := Vector3(g.x + e, g.y + s * (rl + 0.25), g.z - rl * 0.2)
			out.append([root, ec.lerp(eo, o), tc.lerp(to, o)])
	return out


## The device's clearance capsules for a pose: [[a, b, radius, name, grips]] (grips: the part that may touch the
## logs of its own source while at the slot: grapple, tines, tongs).
static func dev_caps(id: String, p: Dictionary) -> Array:
	var out: Array = []
	var rl := float(p["r"])
	var up := Vector3(0, 0, 1)
	if CR.has(id):
		var c: Dictionary = CR[id]
		var J := _solve(id, p)
		var u: Vector3 = J["u"]
		var n: Vector3 = J["n"]
		var Cz: Vector3 = J["Cz"]
		var hr := float(c["hr"])
		out.append([Cz - u * hr * 0.7 + up * 0.38, Cz + u * hr * 0.45 + up * 0.38, hr * 0.62, "house", false])
		if id == "b_sawmill":
			out.append([Cz - u * 0.3 + n * 0.62 + up * 1.0, Cz + u * 0.2 + n * 0.62 + up * 1.0, 0.55, "cab", false])
		out.append([J["P"], J["K"], float(c["br"]) * 1.25, "main boom", false])
		out.append([J["K"], J["tip"], float(c["jr"]) * 1.3, "jib", false])
		out.append([J["tip"], J["R"], 0.06, "link", false])
		var ax := Vector3(cos(float(p["yaw"])), sin(float(p["yaw"])), 0.0)
		var Rg: Vector3 = (J["R"] as Vector3) - up * 0.18
		out.append([J["R"], Rg, 0.14, "rotator", true])
		out.append([Rg - ax * 0.28, Rg + ax * 0.28, 0.13, "grapple head", true])
		for tn: Array in _tines(J["R"], J["g"], float(p["yaw"]), rl, float(p["open"])):
			out.append([tn[0], tn[1], 0.05, "tine", true])
			out.append([tn[1], tn[2], 0.05, "tine", true])
	else:
		var G := _gantry(p)
		var gy := float(G["gy"])
		var tf := float(G["f"])
		var hz := float(G["hz"])
		for f: float in [GF0, GF1]:
			for s: float in [-1.0, 1.0]:
				out.append([Vector3(f, gy, GZ), Vector3(f, gy + s * GLEG, 0.32), 0.1, "gantry leg", false])
		out.append([Vector3(GF0 - 0.2, gy, GZ + 0.12), Vector3(GF1 + 0.2, gy, GZ + 0.12), 0.19, "gantry beam", false])
		out.append([Vector3(tf, gy, GZ - 0.72), Vector3(tf, gy, GZ - 0.1), 0.24, "hoist", false])
		out.append([Vector3(tf, gy, GZ - 0.72), Vector3(tf, gy, hz + 0.08), 0.03, "chain", false])
		out.append([Vector3(tf - 0.9, gy, hz), Vector3(tf + 0.9, gy, hz), 0.06, "spreader", true])
		for tn: Array in _tongs(p):
			out.append([tn[0], tn[1], 0.04, "tongs", true])
			out.append([tn[1], tn[2], 0.04, "tongs", true])
	if bool(p.get("log", false)):
		var e := _log_ends(p)
		var d := ((e[1] as Vector3) - (e[0] as Vector3)).normalized()
		out.append([(e[0] as Vector3) + d * rl, (e[1] as Vector3) - d * rl, rl, "log", false])
	return out


# ------------------------------------------------------------------ clearance and motion checks
## Fallback harwarder crane rest pose at the yard (proposal to the vehicle lane, board seq 1960) when the units model
## has no YARD_REST constant yet.
const YARD_REST_FALLBACK := {"sl": PI * 0.5, "K": Vector3(1.2, 0, 1.9), "Wt": Vector3(2.4, 0, 0.6)}


static func _box(a: Vector3, b: Vector3, n: String) -> Dictionary:
	return {"k": "box", "a": Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)), "b": Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z)), "n": n}


static func _cap(a: Vector3, b: Vector3, r: float, n: String) -> Dictionary:
	return {"k": "cap", "a": a, "b": b, "r": r, "n": n}


## The static scene's obstacles (recorded while drawing it) plus the parked saw.
static func static_obs(id: String) -> Array:
	OBS.clear()
	_rec = true
	var S: Array = []
	_static(id, S, M.pose(Vector2.ZERO, 0.0))
	_rec = false
	var out: Array = OBS.duplicate()
	OBS.clear()
	match id:
		"a_timber_yard":
			out.append(_box(Vector3(-6.75, -6.5, 0.62), Vector3(-6.15, -4.5, 2.55), "band head (parked)"))
		"b_sawmill":
			out.append(_box(Vector3(-7.1, -4.8, 0.3), Vector3(-4.7, -3.5, 0.75), "carriage (parked)"))
		"x_cutters_camp":
			out.append(_box(Vector3(-3.7, -3.0, 0.0), Vector3(-2.7, -1.0, 0.75), "chainsaw mill on its stand"))
	return out


## While the device holds beside a busy table: the log being sawn and the saw's whole run.
static func busy_obs(id: String) -> Array:
	match id:
		"a_timber_yard":
			return [_cap(Vector3(-5.7, -5.5, 0.98), Vector3(-1.8, -5.5, 0.98), 0.36, "log being sawn"),
				_box(Vector3(-6.75, -6.5, 0.62), Vector3(-0.75, -4.5, 2.55), "band head run")]
		"b_sawmill":
			return [_box(Vector3(-7.1, -4.8, 0.3), Vector3(-0.4, -3.5, 1.5), "carriage run with a log")]
	return [_box(Vector3(-5.75, -3.0, 0.85), Vector3(-0.9, -1.0, 1.95), "chainsaw mill run")]


## Vehicle key in the units tool (tools/art/g12_wood_units.gd), its name in check lines and the scale it is drawn at.
const VKEY := {"a_timber_yard": ["hw", "harwarder", 1.0], "b_sawmill": ["fs", "feller-skidder", 1.0], "x_cutters_camp": ["lt", "log truck", 0.82]}
static var _GU = null


## The units tool (loaded on first use, not preloaded: it is the vehicle lane's file and loads the whole roster).
static func _units():
	if _GU == null:
		_GU = load("res://tools/art/g12_wood_units.gd")
	return _GU


## The parked vehicle in the building frame, built from the vehicle's own collision shapes (the units tool's
## _obstacles: cab, hood, hull, wheels or tracks, pillar, gate or headboard, bunks, stakes, arch) at its park spot
## and drawn scale (rev12c finding 3: the old stand-in stakes stood 0.3 m too far out and 0.45 m too low), plus its
## crane folded at the yard and (log truck) its load. Human A and B loads come from truck_slots.
static func vehicle_obs(id: String) -> Array:
	var pk: Vector3 = PARK[id]
	var vk: Array = VKEY[id]
	var key := String(vk[0])
	var s := float(vk[2])
	var G = _units()
	var out: Array = []
	for o: Dictionary in G._obstacles(key):
		var nm := "%s %s" % [vk[1], o["n"]]
		if o.has("lo"):
			out.append(_box((o["lo"] as Vector3) * s + pk, (o["hi"] as Vector3) * s + pk, nm))
		else:
			out.append(_cap((o["a"] as Vector3) * s + pk, (o["b"] as Vector3) * s + pk, float(o["r"]) * s, nm))
	if id != "a_timber_yard":
		var pa: Dictionary = G.park(key)
		for m: Array in G._movers(key, pa):
			if String(m[0]) != "log" and String(m[0]) != "tree":
				out.append(_cap((m[1] as Vector3) * s + pk, (m[2] as Vector3) * s + pk, float(m[3]) * s, "%s crane %s" % [vk[1], m[0]]))
		if id == "x_cutters_camp":
			for o: Dictionary in G._load_caps(key, pa, int(G.MAXL[key])):
				out.append(_cap((o["a"] as Vector3) * s + pk, (o["b"] as Vector3) * s + pk, float(o["r"]) * s, "log truck load"))
	match id:
		"a_timber_yard":
			var yr: Dictionary = YARD_REST_FALLBACK
			var cm: Dictionary = (WU as Script).get_script_constant_map()
			if cm.has("YARD_REST"):
				yr = cm["YARD_REST"]
			var P0: Vector3 = WU.HW_P0
			var sl := float(yr["sl"])
			var Kp := WU.crane_pt(P0, sl, yr["K"]) + pk
			var Wp := WU.crane_pt(P0, sl, yr["Wt"]) + pk
			out.append(_cap(P0 + pk - Vector3(0, 0, 1.4), P0 + pk, 0.3, "harwarder crane column"))
			out.append(_cap(P0 + pk, Kp, 0.16, "harwarder crane boom"))
			out.append(_cap(Kp, Wp, 0.14, "harwarder crane jib"))
			out.append(_cap(Wp, Wp - Vector3(0, 0, 0.9), 0.35, "harwarder grapple"))
		"b_sawmill":   # the units tool lists no cab for the feller-skidder (its crane never swings over it): the old box
			out.append(_box(pk + Vector3(0.4, -1.1, 1.0), pk + Vector3(2.4, 1.1, 3.2), "feller-skidder cab"))
	return out


static func _logs_obs(sl: Array, n: int, tag: String) -> Array:
	var out: Array = []
	for i in mini(n, sl.size()):
		var a: Vector3 = sl[i][0]
		var b: Vector3 = sl[i][1]
		var r := float(sl[i][2])
		var d := (b - a).normalized()
		out.append({"k": "cap", "a": a + d * r, "b": b - d * r, "r": r, "n": tag, "src": tag})
	return out


static func _d_box(q: Vector3, o: Dictionary) -> float:
	var a: Vector3 = o["a"]
	var b: Vector3 = o["b"]
	var c := Vector3(clampf(q.x, a.x, b.x), clampf(q.y, a.y, b.y), clampf(q.z, a.z, b.z))
	return q.distance_to(c)


static func _d_seg(q: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
	return q.distance_to(a + ab * t)


## Smallest gap between a capsule [a, b, r] and an obstacle (negative: overlap), sampling the axis every 0.08 m.
static func _gap(cp: Array, o: Dictionary) -> float:
	var a: Vector3 = cp[0]
	var b: Vector3 = cp[1]
	var r := float(cp[2])
	var n := maxi(1, int(ceil(a.distance_to(b) / 0.08)))
	var best := 1e9
	for i in n + 1:
		var q := a.lerp(b, float(i) / float(n))
		var d := _d_box(q, o) if o["k"] == "box" else _d_seg(q, o["a"], o["b"]) - float(o["r"])
		best = minf(best, d - r)
	return best


static func _near(cp: Array, o: Dictionary, m: float) -> bool:
	var a: Vector3 = cp[0]
	var b: Vector3 = cp[1]
	var e := float(cp[2]) + m + (float(o["r"]) if o["k"] == "cap" else 0.0)
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)) - Vector3(e, e, e)
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z)) + Vector3(e, e, e)
	var oa: Vector3 = o["a"]
	var ob: Vector3 = o["b"]
	var olo := Vector3(minf(oa.x, ob.x), minf(oa.y, ob.y), minf(oa.z, ob.z))
	var ohi := Vector3(maxf(oa.x, ob.x), maxf(oa.y, ob.y), maxf(oa.z, ob.z))
	return lo.x <= ohi.x and hi.x >= olo.x and lo.y <= ohi.y and hi.y >= olo.y and lo.z <= ohi.z and hi.z >= olo.z


## Clearance of every distinct device frame against the scene: the static scene, the parked saw (a busy saw at the
## hold frame), the parked vehicle proxy with its full load, the full pile; at the slot frames the source holds only
## the logs under the one taken and the grapple/tongs may touch those (gripping). Returns {worst, at, lines, fail}.
static func dev_clear(id: String) -> Dictionary:
	var base := static_obs(id) + vehicle_obs(id)
	var srcs: Array = ["pile"]
	if id != "x_cutters_camp":
		srcs.append("truck")
	var worst := 1e9
	var at := ""
	var fails := 0
	var lines: Array = []
	var seen := {}
	for src: String in srcs:
		var sl := _src_slots(id, src)
		var other: Array = []
		if id == "b_sawmill":
			pass   # the hitch lies in the drop lane only while the skidder is away or waits at the lane mouth
		elif src == "pile" and id != "x_cutters_camp":
			other = _logs_obs(truck_slots(id), 99, "load")
		elif src == "truck":
			other = _logs_obs(pile_slots(id), 99, "pile")
		for k in sl.size():
			for fr in NF:
				var key := "%s_%d" % [src, k] if fr >= SLOT0 and fr <= SLOT1 else ("c%d" % fr if fr >= 30 else "%s_f%d" % [src, fr])
				if fr < SLOT0 or fr > SLOT1:
					if k != 0 or seen.has(key):
						continue
				seen[key] = true
				var own: Array
				if fr >= SLOT0 and fr <= SLOT1:
					own = _logs_obs(sl, k + (1 if fr <= 15 else 0), src)
				else:
					own = _logs_obs(sl, sl.size() - (1 if fr >= 16 else 0), src)
				var obs: Array = base + own + other
				if fr >= 30:   # common frames: both sources full
					obs = base + _logs_obs(pile_slots(id), 99, "pile") + (_logs_obs(truck_slots(id), 99, "load") if id != "x_cutters_camp" else [])
				if fr == 30:
					obs += busy_obs(id)
				var p := dev_pose(id, src, k, fr)
				if CR.has(id) and not bool(_solve(id, p)["ok"]):
					fails += 1
					lines.append("WOOD12B_REACH %s frame %d %s slot %d: jib out of its range" % [id, fr, src, k])
				for cp: Array in dev_caps(id, p):
					for o: Dictionary in obs:
						if bool(cp[4]) and fr >= SLOT0 and fr <= SLOT1 and String(o.get("src", "")) == src:
							continue
						if not _near(cp, o, 0.3):
							continue
						var gp := _gap(cp, o)
						if gp < worst:
							worst = gp
							at = "%s v %s frame %d (%s slot %d)" % [cp[3], o["n"], fr, src, k]
						if gp < 0.02:
							fails += 1
							if lines.size() < 40:
								lines.append("WOOD12B_CONTACT %s %s v %s gap %.3f frame %d %s slot %d" % [id, cp[3], o["n"], gp, fr, src, k])
	return {"worst": worst, "at": at, "lines": lines, "fail": fails}


## Largest change between consecutive frames of every cycle (wrapping to rest): grip point (m), slew (deg), main boom
## elevation (deg), log yaw (deg). Limits: grip 1.25 m, slew 15 deg, main boom 15 deg.
static func dev_motion(id: String) -> Dictionary:
	var srcs: Array = ["pile"] if id == "x_cutters_camp" else ["pile", "truck"]
	var mx := {"grip": 0.0, "slew": 0.0, "beta": 0.0, "yaw": 0.0}
	var where := {}
	for src: String in srcs:
		var sl := _src_slots(id, src)
		for k in sl.size():
			var prev := {}
			for i in NF + 1:
				var fr := i % NF
				var p := dev_pose(id, src, k, fr)
				var J := _solve(id, p) if CR.has(id) else {"th": 0.0, "beta": 0.0}
				if not prev.is_empty():
					var v := {"grip": (p["g"] as Vector3).distance_to(prev["g"]),
						"slew": absf(rad_to_deg(_wrap_near(float(J["th"]), float(prev["th"]), TAU) - float(prev["th"]))),
						"beta": absf(float(J["beta"]) - float(prev["beta"])),
						"yaw": absf(rad_to_deg(_wrap_near(float(p["yaw"]), float(prev["yaw"]), PI) - float(prev["yaw"])))}
					for key: String in v:
						if float(v[key]) > float(mx[key]):
							mx[key] = v[key]
							where[key] = "%s slot %d frame %d" % [src, k, fr]
				prev = {"g": p["g"], "th": J["th"], "beta": J["beta"], "yaw": p["yaw"]}
	mx["where"] = where
	mx["fail"] = (1 if float(mx["grip"]) > 1.25 else 0) + (1 if float(mx["slew"]) > 15.0 else 0) + (1 if float(mx["beta"]) > 15.0 else 0)
	return mx


## The device's fixed base (static): Human A concrete pad and column of the yard crane at CR C (0.0, -1.4); Human B the
## approved four-leg loader pedestal at (1.6, 1.4); Shadow none (its gantry rails are drawn with the camp).
static func _pedestal(S: Array, T: Dictionary, id: String) -> void:
	var pt := M.part(S, 1)
	match id:
		"a_timber_yard":
			var c: Vector2 = CR["a_timber_yard"]["C"]
			L.bx(pt, T, c.x - 0.8, c.x + 0.8, c.y - 0.8, c.y + 0.8, 0.1, 0.28, L.rp(WM.CONC))
			L.cylz(pt, T, c.x, c.y, 0.28, 2.45, 0.32, L.rp(WM.A_DARK), 12)
			L.cylz(pt, T, c.x, c.y, 2.45, 2.55, 0.5, L.rp(WM.STEEL_D), 12)
			_ob_box(c.x - 0.8, c.x + 0.8, c.y - 0.8, c.y + 0.8, 0.1, 0.28, "crane pad")
		"b_sawmill":
			var kd: Array = L.rp(WM.B_DARK)
			var c := Vector3(1.6, 1.4, 0.0)
			for sf: float in [-1.0, 1.0]:
				for sr: float in [-1.0, 1.0]:
					L.beam(pt, T, c + Vector3(sf * 1.3, sr * 1.3, 0.08), c + Vector3(sf * 0.45, sr * 0.45, 2.7), 0.22, 0.22, kd)
					L.bx(pt, T, c.x + sf * 1.3 - 0.3, c.x + sf * 1.3 + 0.3, c.y + sr * 1.3 - 0.3, c.y + sr * 1.3 + 0.3, 0.08, 0.2, L.rp(WM.CONC))
					_ob_cap(c + Vector3(sf * 1.3, sr * 1.3, 0.08), c + Vector3(sf * 0.45, sr * 0.45, 2.7), 0.16, "loader leg")
			L.bx(pt, T, c.x - 0.6, c.x + 0.6, c.y - 0.6, c.y + 0.6, 2.6, 2.9, kd)
			L.cylz(pt, T, c.x, c.y, 2.9, 3.15, 0.75, L.rp(WM.DARK), 12)
