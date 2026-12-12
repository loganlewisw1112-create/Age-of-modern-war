extends SceneTree
## G13 storage floor overlap audit: floor_storage and floor_storage_rooms in all three states (run, emergency,
## shutdown), 192 samples per loop each (method: tools/art/g13_lab_audit.gd). When the line is not running the
## machines stand at ST.PH_STOP, exactly as the views draw them; the state overlays move with the loop.
## The skip handler and the forklift are drawn outside the recorder, so their footprints are added here from
## their dimensions (forward f, metres, oriented by their yaw).
##   godot --headless --path . -s tools/art/g13_storage_audit.gd [-- --selftest]
const K = preload("res://tools/art/g13_floor_kit.gd")
const ST = preload("res://tools/art/g13_floor_storage.gd")
const SR = preload("res://tools/art/g13_floor_storage_rooms.gd")

const EPS := 0.02
const EPSZ := 0.04
const N := 192

var found = {}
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
	[[9.05, 9.75, 7.0, 7.7], ["store", "veh:forklift"], "the forks reach under the pallet at the out-feed conveyor"],
	[[12.1, 12.7, 7.8, 8.5], ["staging", "veh:forklift"], "the forks set the pallet on the wrapper turntable"],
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
				if (sa.begins_with(r[1][0]) and sb.begins_with(r[1][1])) or (sa.begins_with(r[1][1]) and sb.begins_with(r[1][0])):
					return true
	return false


func veh_box(name: String, c: Vector2, yaw: float, f0: float, f1: float, half_w: float, h: float) -> Array:
	var a = Vector2(cos(yaw), sin(yaw))
	var p0 = c + a * (f0 / 4.0)
	var p1 = c + a * (f1 / 4.0)
	var hw = half_w / 4.0
	var nx = absf(a.y) * hw
	var ny = absf(a.x) * hw
	return [minf(p0.x, p1.x) - nx, maxf(p0.x, p1.x) + nx, minf(p0.y, p1.y) - ny, maxf(p0.y, p1.y) + ny, 0.0, h, "veh:" + name]


func hall(k: int) -> Array:
	K.REC = []
	var S: Array = []
	var ph = K.PH
	if not ST.running():
		K.PH = ST.PH_STOP
	for part in [["hopper", ST.hopper], ["crushing", ST.crushing], ["metal", ST.metal], ["overhead", ST.overhead],
			["bunkers", ST.bunkers], ["baler", ST.baler], ["cage", ST.cage], ["store", ST.store], ["staging", ST.staging],
			["weigh", ST.weigh], ["skip", ST.skip_handler], ["fork", ST.forklift], ["breaker", ST.rock_breaker],
			["linekit", ST.line_kit], ["sampler", ST.sampler_run], ["valuables", ST.valuables_run], ["loader", ST.loader],
			["safety", ST.floor_safety], ["dispatch", ST.dispatch_extras]]:
		K.REC_SRC = part[0]
		(part[1] as Callable).call(S)
	var sp = ST.skip_pose()
	var fp = ST.fork_pose()
	var lp = ST.loader_pose()
	K.PH = ph
	K.REC_SRC = "emergency"
	ST.emergency_st(S)
	K.REC_SRC = "shutdown"
	ST.shutdown_st(S)
	K.REC_SRC = "walls"
	ST.wall_services(S, [[10, 11], [14, 15]], [[2, 3], [8, 9]], false)
	var items = solids(K.REC)
	items.append(veh_box("skip handler", sp.p, float(sp.yaw), -1.4, 1.9, 0.8, 2.3 + 1.8 * float(sp.lift)))
	items.append(veh_box("forklift", fp.p, float(fp.yaw), -1.3, 1.7 if bool(fp.load) else 0.55, 0.55, 2.4))
	items.append(veh_box("skid-steer", lp.p, float(lp.yaw), -1.3, 1.8, 0.8, 2.1))
	items.append([1.0, 5.0, 1.0, 5.0, 0.0, 3.0, "fixture:main lift"])
	items.append([1.0, 3.0, 9.0, 12.0, 0.0, 1.2, "fixture:main stairs"])
	return items


func rooms(k: int) -> Array:
	var items = hall(k)
	K.REC = []
	var S: Array = []
	var st = ST.STATE
	var t: Array = SR.spec().tubes   # spec() resets the state to run: put it back
	ST.STATE = st
	K.REC_SRC = "north"
	SR._north(S, t[2])
	K.REC_SRC = "west"
	SR._west(S, t[3])
	items.append_array(solids(K.REC))
	for r in [[8.0, 8.5, -7.0, -1.0], [8.5, 18.5, -7.5, -7.0], [-9.0, -8.5, 0.0, 12.5], [-8.5, -1.0, -0.5, 0.0]]:
		items.append([r[0], r[1], r[2], r[3], 0.0, 7.0, "fixture:rock face"])
	return items


func _init() -> void:
	var selftest = OS.get_cmdline_user_args().has("--selftest")
	K.REC_ON = true
	K.REC_ONLY = true
	for vs in [["storage", "run"], ["storage_rooms", "run"], ["storage", "emergency"], ["storage_rooms", "emergency"], ["storage", "shutdown"], ["storage_rooms", "shutdown"]]:
		var view: String = vs[0] + "/" + vs[1]
		ST.STATE = vs[1]
		var samples: Array = []
		var count = {}
		for k in N:
			var ph = float(k) / float(N)
			K.PH = ph
			K._T = K.M.pose(K.ORG, 0.0)
			var it = hall(k) if vs[0] == "storage" else rooms(k)
			if selftest and view == "storage/run":   # deliberate faults: a pallet left in the main aisle (all loop), a person in the jaw crusher (one sample)
				it.append([6.0, 6.4, 5.3, 5.7, 0.0, 1.2, "selftest:pallet in the aisle"])
				if k == 30:
					it.append([10.5, 10.6, 2.2, 2.3, 0.0, 1.8, "selftest_in_crusher:person"])
			if selftest and view == "storage_rooms/run" and k == 60:   # a person inside the baghouse
				it.append([9.85, 9.95, -5.15, -5.05, 1.5, 3.3, "selftest_in_baghouse:person"])
			if selftest and view == "storage/shutdown":   # a crate left in the scrubber's lane
				it.append([8.0, 8.3, 6.35, 6.65, 0.0, 0.8, "selftest:crate in the scrubber lane"])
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
	ST.STATE = "run"
	K.REC_ON = false
	K.REC_ONLY = false
	var tally = {"MOVING": 0, "CROSS": 0, "DEEP": 0}
	for pk in found:
		tally[String(found[pk]).split(" ")[0]] += 1
	print("STORAGE AUDIT samples %d, pairs checked %d, problems %d (moving %d, cross %d, deep %d)" % [N, checked, found.size(), tally.MOVING, tally.CROSS, tally.DEEP])
	var vals = found.values()
	vals.sort()
	for v in vals.slice(0, 300):
		print("  " + String(v))
	quit()
