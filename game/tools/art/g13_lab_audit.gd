extends SceneTree
## G13 lab floor overlap audit: both views (floor_lab, floor_lab_rooms), 192 samples per loop.
## Records what the scripts actually draw (kit REC_ON: every solid box, cylinder, upright rod and figure) and reports any
## two solids that intersect in 3D by more than EPS on every axis. Floor plates (under 5 cm) are not solids.
## A pair is reported once (its first sample). Pairs that are one object by design are listed in ALLOW with the reason.
##   godot --headless --path . -s tools/art/g13_lab_audit.gd [-- --selftest]
const K = preload("res://tools/art/g13_floor_kit.gd")
const L0 = preload("res://tools/art/g13_floor_lab.gd")
const LR = preload("res://tools/art/g13_floor_lab_rooms.gd")

const EPS := 0.02          # tiles (8 cm) in plan
const EPSZ := 0.04         # metres
const N := 192

var found = {}            # pair key -> text
var checked = 0


func solids(rec: Array) -> Array:
	var out: Array = []
	for b in rec:
		if float(b[5]) - float(b[4]) < 0.05 or float(b[5]) <= 0.05:
			continue
		if float(b[1]) - float(b[0]) < 0.001 or float(b[3]) - float(b[2]) < 0.001:
			continue
		out.append(b)
	return out


func key(b: Array) -> String:
	return "%s[%.2f,%.2f,%.2f,%.2f,%.2f,%.2f]" % [b[6], b[0], b[1], b[2], b[3], b[4], b[5]]


func hits(a: Array, b: Array) -> bool:
	return minf(a[1], b[1]) - maxf(a[0], b[0]) > EPS and minf(a[3], b[3]) - maxf(a[2], b[2]) > EPS \
		and minf(a[5], b[5]) - maxf(a[4], b[4]) > EPSZ


func pen(a: Array, b: Array) -> Vector3:
	return Vector3(minf(a[1], b[1]) - maxf(a[0], b[0]), minf(a[3], b[3]) - maxf(a[2], b[2]), minf(a[5], b[5]) - maxf(a[4], b[4]))


func src(b: Array) -> String:
	return String(b[6]).split(":")[0]


## Class of a hit, or "" when it is not a problem:
##   MOVING - something that moves (or a person) intersects anything;
##   CROSS  - two fixed things drawn by different parts of the floor intersect;
##   DEEP   - two fixed things of one part interpenetrate by more than DEEP in plan both ways and in height
##            (joints of one object - wall corners, shelves through uprights, legs under tops - stay below that).
const DEEP := 0.1
func classify(a: Array, b: Array, ka: String, kb: String) -> String:
	if not hits(a, b):
		return ""
	if not statics.has(ka) or not statics.has(kb) or String(a[6]).ends_with(":person") or String(b[6]).ends_with(":person"):
		return "MOVING"
	if src(a) != src(b):
		return "CROSS"
	var q = pen(a, b)
	if q.x > DEEP and q.y > DEEP and q.z > 0.1:
		return "DEEP"
	return ""


var statics = {}


func scan(view: String, k: int, items: Array) -> void:
	var keys: Array = []
	var stat: Array = []
	for it in items:   # keys once per item, not once per pair
		var kk = key(it)
		keys.append(kk)
		stat.append(statics.has(kk) and not String(it[6]).ends_with(":person"))
	for i in items.size():
		var a: Array = items[i]
		var ka = keys[i]
		var a_static = stat[i]
		for j in range(i + 1, items.size()):
			if k > 0 and a_static and stat[j]:
				continue
			var b: Array = items[j]
			var kb = keys[j]
			if false:
				continue   # two fixed things: checked at the first sample
			checked += 1
			var c = classify(a, b, ka, kb)
			if c == "" or allowed(a, b):
				continue
			var pk = ka + " x " + kb if ka < kb else kb + " x " + ka
			if found.has(pk):
				continue
			found[pk] = "%s %s s%d: %s  x  %s" % [c, view, k, ka, kb]


## Pairs that are one object by design (each with its reason).
const ALLOW_REGIONS := [
	# [rect x0, x1, y0, y1 (tiles) the overlap lies in, both sources contain one of these, reason]
	[[13.0, 14.5, 0.0, 0.5], ["autoclave", "rooms_hall"], "the sterilised rack slides out of the open chamber"],
]


func inside(a: Array, b: Array) -> bool:   # a wholly inside b
	return a[0] >= b[0] - 0.005 and a[1] <= b[1] + 0.005 and a[2] >= b[2] - 0.005 and a[3] <= b[3] + 0.005 \
		and a[4] >= b[4] - 0.005 and a[5] <= b[5] + 0.005


func allowed(a: Array, b: Array) -> bool:
	var sa = String(a[6])
	var sb = String(b[6])
	var pa = sa.ends_with(":person")
	var pb = sb.ends_with(":person")
	# a person stepping through the main lift's door (they ride it)
	if (pa and sb.begins_with("fixture:main lift")) or (pb and sa.begins_with("fixture:main lift")):
		return true
	# a thing held inside another (canisters inside a glovebox, the tote inside the pass box): no surface crosses
	if not pa and not pb and (inside(a, b) or inside(b, a)):
		return true
	var cx = (maxf(a[0], b[0]) + minf(a[1], b[1])) * 0.5
	var cy = (maxf(a[2], b[2]) + minf(a[3], b[3])) * 0.5
	for r in ALLOW_REGIONS:
		var q: Array = r[0]
		if cx >= q[0] and cx <= q[1] and cy >= q[2] and cy <= q[3]:
			for nm in r[1]:
				if sa.begins_with(nm) and sb.begins_with(nm):
					return true
	return false


func amr_box() -> Array:
	var a = L0.amr_pose()
	var p: Vector2 = a.p
	var c = absf(cos(float(a.yaw)))
	var s = absf(sin(float(a.yaw)))
	var hx = 0.225 * c + 0.15 * s
	var hy = 0.225 * s + 0.15 * c
	return [p.x - hx, p.x + hx, p.y - hy, p.y + hy, 0.0, 1.14 if bool(a.load) else 0.5, "dispatch:amr"]


func hall(k: int) -> Array:
	K.REC = []
	var S: Array = []
	for part in [["entry", L0.entry], ["clean_room", L0.clean_room], ["dispatch", L0.dispatch], ["autoclave", L0.autoclave],
			["cold_store", L0.cold_store], ["compute", L0.compute], ["office", L0.office], ["utilities", L0.utilities],
			["pass_box", L0.pass_box_run], ["safety", L0.safety], ["shift_change", L0.shift_change], ["staff", L0.staff],
			["emergency", L0.emergency_hall], ["shutdown", L0.shutdown_hall]]:
		K.REC_SRC = part[0]
		(part[1] as Callable).call(S)
	K.REC_SRC = "walls"
	L0.wall_services(S, [[8, 10]], [[7, 10]], false)
	var items = solids(K.REC)
	items.append(amr_box())
	# fixed: the main lift cab (people step in and out of its east door, nothing else may enter) and the stairs well
	items.append([1.0, 5.0, 1.0, 5.0, 0.0, 3.0, "fixture:main lift"])
	items.append([1.0, 3.0, 9.0, 12.0, 0.0, 1.2, "fixture:main stairs"])
	return items


func rooms(k: int) -> Array:
	K.REC = []
	var S: Array = []
	K.REC_SRC = "rooms_hall"
	LR._rhall(S)
	var st = L0.STATE
	var t: Array = LR.spec().tubes   # spec() resets the state to run: put it back
	L0.STATE = st
	K.REC_SRC = "north"
	LR._north_build(S, t[0])
	K.REC_SRC = "west"
	LR._west_build(S, t[1])
	var items = solids(K.REC)
	items.append(amr_box())
	items.append([1.0, 5.0, 1.0, 5.0, 0.0, 3.0, "fixture:main lift"])
	# the laid-open cuts' rock: nothing drawn may poke into it (north cut y -10..-1 / x 8..21, west cut x -8..-1 / y 6..15)
	for r in [[7.5, 8.0, -10.0, -3.0], [8.0, 21.0, -10.5, -10.0], [-8.5, -8.0, 6.0, 15.0], [-8.0, -1.0, 5.5, 6.0]]:
		items.append([r[0], r[1], r[2], r[3], 0.0, 7.0, "fixture:rock face"])
	return items


func strip_people_in_lift(items: Array) -> Array:
	# a person inside the lift cab is riding it (the shift change arrives and leaves by lift)
	var out: Array = []
	for b in items:
		if String(b[6]).ends_with(":person") and b[0] >= 1.0 and b[1] <= 5.0 and b[2] >= 1.0 and b[3] <= 5.0:
			continue
		out.append(b)
	return out


func _init() -> void:
	var selftest = OS.get_cmdline_user_args().has("--selftest")
	K.REC_ON = true
	K.REC_ONLY = true
	for vs in [["hall", "run"], ["rooms", "run"], ["hall", "emergency"], ["rooms", "emergency"], ["hall", "shutdown"], ["rooms", "shutdown"]]:
		var view: String = vs[0] + "/" + vs[1]
		L0.STATE = vs[1]
		var samples: Array = []
		var count = {}
		for k in N:
			var ph = float(k) / float(N)
			L0.PH = ph
			K.PH = ph
			K._T = K.M.pose(K.ORG, 0.0)
			var it = strip_people_in_lift(hall(k) if view == "hall" else rooms(k))
			if selftest and view == "hall/run" and k == 0:   # deliberate faults that must be caught
				it.append([16.0, 16.6, 8.8, 9.4, 0.0, 1.0, "selftest:crate on the dispatch rack"])
			if selftest and view == "rooms/run" and k == 40:
				it.append([12.0, 12.1, -8.3, -8.1, 0.0, 1.8, "selftest:person"])
			samples.append(it)
			var seen = {}
			for bb in it:
				seen[key(bb)] = true
			for kk in seen:
				count[kk] = int(count.get(kk, 0)) + 1
		statics = {}
		for kk in count:
			if int(count[kk]) == N:
				statics[kk] = true
		for k in N:
			scan(view, k, samples[k])
	K.REC_ON = false
	K.REC_ONLY = false
	L0.STATE = "run"
	var tally = {"MOVING": 0, "CROSS": 0, "DEEP": 0}
	for pk in found:
		tally[String(found[pk]).split(" ")[0]] += 1
	print("LAB AUDIT samples %d per view, pairs checked %d, problems %d (moving %d, cross %d, deep %d)" % [N, checked, found.size(), tally.MOVING, tally.CROSS, tally.DEEP])
	var vals = found.values()
	vals.sort()
	for v in vals.slice(0, 400):
		print("  " + String(v))
	quit()
