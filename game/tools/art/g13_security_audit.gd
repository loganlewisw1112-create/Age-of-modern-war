extends SceneTree
## G13 security + command floor overlap audit: floor_security and floor_security_rooms in all three states (run,
## emergency = raid lockdown, shutdown), 192 samples per loop (method: tools/art/g13_lab_audit.gd). Also checks the
## state rules: in lockdown and shutdown neither sally-port gate nor either lock door ever opens and no vehicle moves.
## Every solid box, cylinder, upright rod and figure the floor draws, checked pairwise in 3D; the two people through the
## blast lock, the QRF runner, the duty officer and both blast doors move.
##   godot --headless --path . -s tools/art/g13_security_audit.gd [-- --selftest]
const K = preload("res://tools/art/g13_floor_kit.gd")
const SC = preload("res://tools/art/g13_floor_security.gd")
const SR = preload("res://tools/art/g13_floor_security_rooms.gd")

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


## Pairs that are one object by design (none on this floor so far).
const ALLOW_REGIONS := []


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
	# a vehicle riding the main lift (the lift carries vehicles; its slot is inside the lift)
	if (sa.begins_with("veh:") and sb.begins_with("fixture:main lift")) or (sb.begins_with("veh:") and sa.begins_with("fixture:main lift")):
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
	for part in [["court", SC.court], ["p1", func(S2): SC.sangar(S2, SC.P1, "n", Vector2(5.05, 3.0))],
			["p2", func(S2): SC.sangar(S2, SC.P2, "n", Vector2(3.5, 10.5), Vector2(6.2, 4.2), false)], ["p3", SC.overwatch], ["gatehouse", SC.gatehouse],
			["sally", SC.sally_port], ["screening", SC.screening], ["tunnel", SC.tunnel], ["lock", SC.lock],
			["traffic", SC.traffic], ["bays", SC.bays], ["ready", SC.ready_room], ["armory", SC.armory], ["qrf", SC.qrf_run],
			["vestibule", SC.vestibule], ["holding", SC.holding], ["decon", SC.decon], ["mount", SC.guard_mount],
			["csc", SC.security_control], ["rest", SC.guard_rest], ["aid", SC.aid_post], ["comms", SC.comms],
			["cp", SC.command_post], ["corridors", SC.corridors]]:
		K.REC_SRC = part[0]
		(part[1] as Callable).call(S)
	K.REC_SRC = "walls"
	SC.wall_services(S, [[13, 14], [16, 17]], [], false)
	var items = solids(K.REC)
	var vi = SC.vin_pose()
	var vo = SC.vout_pose()
	items.append(veh_box("apc in", vi.p, float(vi.yaw), -3.8, 3.5, 1.72, 3.0))
	if SC.running():
		items.append(veh_box("apc out", vo.p, float(vo.yaw), -3.8, 3.5, 1.72, 3.0))
	items.append(veh_box("apc parked A2", SC.VBAY_A2, 0.0, -3.8, 3.5, 1.72, 3.0))
	items.append([1.0, 5.0, 1.0, 5.0, 0.0, 3.0, "fixture:main lift"])
	items.append([1.0, 3.0, 9.0, 12.0, 0.0, 1.2, "fixture:main stairs"])
	return items


func rooms(k: int) -> Array:
	var items = hall(k)
	K.REC = []
	var S: Array = []
	var st = SC.STATE
	var t: Array = SR.spec().tubes   # spec() resets the state to run: put it back
	SC.STATE = st
	K.REC_SRC = "north"
	SR._north(S, t[1])
	items.append_array(solids(K.REC))
	for r in [[10.5, 11.0, -7.0, -1.0], [11.0, 20.5, -7.5, -7.0], [20.5, 21.0, -7.0, -1.0]]:
		items.append([r[0], r[1], r[2], r[3], 0.0, 7.0, "fixture:rock face"])
	return items


func _init() -> void:
	var selftest = OS.get_cmdline_user_args().has("--selftest")
	K.REC_ON = true
	K.REC_ONLY = true
	var rule_breaks: Array = []
	for vs in [["security", "run"], ["security_rooms", "run"], ["security", "emergency"], ["security_rooms", "emergency"], ["security", "shutdown"], ["security_rooms", "shutdown"]]:
		var view: String = vs[0] + "/" + vs[1]
		SC.STATE = vs[1]
		var samples: Array = []
		var count = {}
		var v0 = null
		for k in N:
			var ph = float(k) / float(N)
			K.PH = ph
			K._T = K.M.pose(K.ORG, 0.0)
			var it = hall(k) if vs[0] == "security" else rooms(k)
			if vs[1] != "run":   # state rules
				var op = SC.gate_open("outer") + SC.gate_open("inner") + SC.door_open("outer") + SC.door_open("inner")
				if op > 0.0:
					rule_breaks.append("%s s%d: a gate or lock door opens (%.3f)" % [view, k, op])
				var vp = SC.vin_pose()
				if v0 == null:
					v0 = vp
				elif vp.p != v0.p or float(vp.yaw) != float(v0.yaw):
					rule_breaks.append("%s s%d: a vehicle moves" % [view, k])
			if selftest and view == "security/run":   # deliberate faults: a crate in the sally port's in lane (the APC drives into it), a person inside a server rack (one sample)
				it.append([8.0, 8.3, 2.5, 2.8, 0.0, 0.8, "selftest:crate in the vehicle lane"])
				if k == 40:
					it.append([12.0, 12.1, 11.95, 12.05, 0.0, 1.8, "selftest_in_rack:person"])
			if selftest and view == "security_rooms/run" and k == 60:   # a person inside a filter unit
				it.append([13.65, 13.75, -5.67, -5.57, 0.5, 2.3, "selftest_in_filter:person"])
			if selftest and view == "security/emergency":   # a crate on the ammunition runner's lane
				it.append([15.0, 15.3, 3.65, 3.95, 0.0, 0.8, "selftest:crate in the runner lane"])
			if selftest and view == "security/shutdown":   # a crate on the night sergeant's round
				it.append([15.0, 15.3, 10.35, 10.65, 0.0, 0.8, "selftest:crate on the round"])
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
	SC.STATE = "run"
	K.REC_ON = false
	K.REC_ONLY = false
	var tally = {"MOVING": 0, "CROSS": 0, "DEEP": 0}
	for pk in found:
		tally[String(found[pk]).split(" ")[0]] += 1
	print("SECURITY AUDIT 6 views, samples %d, pairs checked %d, problems %d (moving %d, cross %d, deep %d)" % [N, checked, found.size(), tally.MOVING, tally.CROSS, tally.DEEP])
	print("STATE RULES (lockdown + shutdown: gates and lock doors shut, no vehicle moves): %d breaks" % rule_breaks.size())
	for rb in rule_breaks.slice(0, 20):
		print("  " + String(rb))
	var vals = found.values()
	vals.sort()
	for v in vals.slice(0, 300):
		print("  " + String(v))
	quit()
