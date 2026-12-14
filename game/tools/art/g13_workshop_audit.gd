extends SceneTree
## G13 vehicle workshop overlap audit: floor_workshop and floor_workshop_rooms, 192 samples per loop each. Same method as tools/art/g13_lab_audit.gd:
## records what the script draws (kit REC_ON) and reports solids that intersect in 3D (MOVING / CROSS / DEEP).
## The borer models and the AMR are drawn outside the recorder, so their footprints are added here from their
## model dimensions (tools/art/g12_borer_models.gd: f range x width x height, metres -> tiles).
##   godot --headless --path . -s tools/art/g13_workshop_audit.gd [-- --selftest]
const K = preload("res://tools/art/g13_floor_kit.gd")
const W = preload("res://tools/art/g13_floor_workshop.gd")
const WR = preload("res://tools/art/g13_floor_workshop_rooms.gd")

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
	[[12.85, 13.35, 3.3, 3.75], ["bay2", "veh:badger"], "the powerpack sits down inside the Badger's engine bay"],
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
	# f along the vehicle (yaw 0 = +x, -PI/2 = north), metres
	var a = Vector2(cos(yaw), sin(yaw))
	var p0 = c + a * (f0 / 4.0)
	var p1 = c + a * (f1 / 4.0)
	var hw = half_w / 4.0
	var nx = absf(a.y) * hw
	var ny = absf(a.x) * hw
	return [minf(p0.x, p1.x) - nx, maxf(p0.x, p1.x) + nx, minf(p0.y, p1.y) - ny, maxf(p0.y, p1.y) + ny, 0.0, h, "veh:" + name]


func amr_box() -> Array:
	var a = W.amr_pose() if W.running() else {"p": W.COUNTER, "yaw": PI * 0.5, "load": false}
	var p: Vector2 = a.p
	var c = absf(cos(float(a.yaw)))
	var s = absf(sin(float(a.yaw)))
	var hx = 0.225 * c + 0.15 * s
	var hy = 0.225 * s + 0.15 * c
	return [p.x - hx, p.x + hx, p.y - hy, p.y + hy, 0.0, 1.0 if bool(a.load) else 0.5, "amr:cart"]


func hall(k: int) -> Array:
	K.REC = []
	var S: Array = []
	for part in [["wash", W.wash_bay], ["bay1", W.bay1], ["bay2", W.bay2], ["bays34", W.bays34], ["crane", W.crane],
			["powerpack", W.powerpack_shop], ["cell", W.test_cell], ["parts", W.parts_store], ["track", W.track_shop],
			["office", W.office], ["amr", W.amr_run], ["emergency", W.emergency_ws], ["shutdown", W.shutdown_ws]]:
		K.REC_SRC = part[0]
		(part[1] as Callable).call(S)
	K.REC_SRC = "walls"
	W.wall_services(S, [[7, 8], [10, 11], [13, 14], [17, 18]], [[1, 3], [6, 8], [10, 12]], false)
	var items = solids(K.REC)
	items.append(amr_box())
	items.append(veh_box("viper", W.VIPER, -PI * 0.5, -3.1, 3.95, 0.74, 2.0))
	items.append(veh_box("ironclad", W.IRONCLAD, -PI * 0.5, -5.5, 5.4, 1.9, 3.1))
	items.append(veh_box("badger", W.BADGER, -PI * 0.5, -2.4, 2.55, 1.55, 3.2))
	items.append(veh_box("leviathan", W.LEVI, 0.0, -9.6, 6.3, 4.1, 8.7))
	items.append([1.0, 5.0, 1.0, 5.0, 0.0, 3.0, "fixture:main lift"])
	items.append([1.0, 3.0, 9.0, 12.0, 0.0, 1.2, "fixture:main stairs"])
	return items


func rooms(k: int) -> Array:
	var items = hall(k)
	K.REC = []
	var S: Array = []
	var st = W.STATE
	var t: Array = WR.spec().tubes   # spec() resets the state to run: put it back
	W.STATE = st
	K.REC_SRC = "north"
	WR._north(S, t[5])
	K.REC_SRC = "west"
	WR._west(S, t[6])
	items.append_array(solids(K.REC))
	items.append(veh_box("wraith", WR.WRAITH, PI, -4.15, 3.42, 1.05, 2.1))
	for r in [[5.0, 5.5, -8.0, -1.0], [5.5, 21.0, -8.5, -8.0], [-9.5, -9.0, 0.0, 14.5], [-9.0, -1.0, -0.5, 0.0]]:
		items.append([r[0], r[1], r[2], r[3], 0.0, 7.0, "fixture:rock face"])
	return items


func _init() -> void:
	var selftest = OS.get_cmdline_user_args().has("--selftest")
	K.REC_ON = true
	K.REC_ONLY = true
	for vs in [["workshop", "run"], ["workshop_rooms", "run"], ["workshop", "emergency"], ["workshop_rooms", "emergency"], ["workshop", "shutdown"], ["workshop_rooms", "shutdown"]]:
		var view: String = vs[0] + "/" + vs[1]
		W.STATE = vs[1]
		var samples: Array = []
		var count = {}
		for k in N:
			var ph = float(k) / float(N)
			K.PH = ph
			K._T = K.M.pose(K.ORG, 0.0)
			var it = hall(k) if vs[0] == "workshop" else rooms(k)
			if selftest and view == "workshop/run":   # deliberate faults: a crate left in the AMR's lane (all loop), a person inside the Badger (one sample)
				it.append([11.9, 12.1, 8.5, 8.7, 0.0, 0.8, "selftest:crate"])
				if k == 50:
					it.append([13.05, 13.15, 3.0, 3.1, 0.0, 1.8, "selftest:person"])
			if selftest and view == "workshop_rooms/run" and k == 60:   # a person inside the POL store's bulk tank
				it.append([9.95, 10.05, -6.05, -5.95, 0.0, 1.8, "selftest_in_tank:person"])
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
	W.STATE = "run"
	var tally = {"MOVING": 0, "CROSS": 0, "DEEP": 0}
	for pk in found:
		tally[String(found[pk]).split(" ")[0]] += 1
	print("WORKSHOP AUDIT samples %d, pairs checked %d, problems %d (moving %d, cross %d, deep %d)" % [N, checked, found.size(), tally.MOVING, tally.CROSS, tally.DEEP])
	var vals = found.values()
	vals.sort()
	for v in vals.slice(0, 200):
		print("  " + String(v))
	quit()
