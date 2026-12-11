extends SceneTree
## G13 LOG-05 pass 3: overlap audit of the three extra views (rooms, heavy strip, link throat), 48 frames each.
## Plan footprints in metres (SAT on oriented rectangles); a moving thing must not overlap a fixed thing or another
## moving thing unless the pair is listed as allowed (a load on its own carrier).
##   godot --headless --path . -s tools/art/g13_maglev_views_audit.gd
const A = preload("res://tools/art/g13_maglev_audit.gd")
const F = preload("res://tools/art/g13_floor_maglev.gd")
const RM = preload("res://tools/art/g13_floor_maglev_rooms.gd")
const HV = preload("res://tools/art/g13_floor_maglev_heavy.gd")
const TH = preload("res://tools/art/g13_floor_maglev_throat.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")

var bad: Array = []
var pairs := 0


func ob(c: Vector2, hl: float, hw: float, yaw := 0.0) -> PackedVector2Array:
	return A.corners(Rect2(-hl, -hw, 2.0 * hl, 2.0 * hw), c, yaw, 0.05)


func rp(f0: float, f1: float, r0: float, r1: float) -> PackedVector2Array:
	return A.rect_poly([f0, f1, r0, r1])


func test(view: String, k: int, movers: Array, fixed: Array) -> void:
	for i in movers.size():
		var m: Array = movers[i]
		for s in fixed:
			pairs += 1
			if A.overlap(m[1], s[1]) and not (m[2] as Array).has(String(s[0])):
				bad.append("%s f%d: %s over %s" % [view, k, m[0], s[0]])
		for j in range(i + 1, movers.size()):
			var o: Array = movers[j]
			pairs += 1
			if A.overlap(m[1], o[1]) and not (m[2] as Array).has(String(o[0])) and not (o[2] as Array).has(String(m[0])):
				bad.append("%s f%d: %s over %s" % [view, k, m[0], o[0]])


func _init() -> void:
	for k in 48:
		F.PH = float(k) / 48.0
		rooms(k)
		heavy(k)
		throat(k)
	print("VIEWS AUDIT pairs checked %d, problems %d" % [pairs, bad.size()])
	for b in bad.slice(0, 40):
		print("  " + String(b))
	quit()


# ---------------------------------------------------------------- rooms: hangar, stacker
func rooms(k: int) -> void:
	var fixed: Array = []
	for q in [[121.6, 122.4, -25.0, 0.0], [122.0, 129.65, -25.4, -24.6], [142.35, 152.0, -25.4, -24.6], [129.65, 130.35, -25.4, -24.6],
			[141.65, 142.35, -25.4, -24.6], [150.0, 152.0, -24.6, 0.0], [95.2, 96.0, -44.8, -25.2], [96.0, 114.8, -44.8, -44.0],
			[96.0, 114.8, -26.0, -25.2], [114.0, 114.8, -44.0, -42.0], [114.0, 114.8, -28.0, -26.0], [152.0, 160.0, -48.0, 0.0]]:
		fixed.append(["hangar wall %s" % str(q), rp(q[0], q[1], q[2], q[3])])
	for e in [124.0, 148.0]:
		for rr in [-46.0, -27.0]:
			fixed.append(["re-wing crane column", rp(e - 0.4, e + 0.4, rr - 0.4, rr + 0.4)])
	for c in [Vector2(97.0, -43.0), Vector2(113.0, -43.0), Vector2(97.0, -27.0), Vector2(113.0, -27.0)]:
		fixed.append(["tube guide column", rp(c.x - 0.35, c.x + 0.35, c.y - 0.35, c.y + 0.35)])
	for sf in [98.0, 112.0]:
		fixed.append(["stall Wyvern", ob(Vector2(sf, -11.5), 8.15, 2.6, PI * 0.5)])
	fixed.append(["wing jig", rp(146.6, 151.4, -43.0, -37.0)])
	for e in [44.4, 47.8, 50.4, 57.6, 58.5, 61.8, 65.0]:
		for rr in [-31.9, -22.1]:
			fixed.append(["stacker column", rp(e - 0.15, e + 0.15, rr - 0.15, rr + 0.15)])
	var movers: Array = []
	var c = F.cart()
	var turning = absf(fmod(float(c.yaw), PI * 0.5)) > 0.01
	if float(c.r) < 0.0 and not turning:   # behind the north wall (the turntable turn itself is inside the 20 m ring)
		movers.append(["hall cart + airframe", ob(Vector2(c.f, c.r), 8.15 if bool(c.loaded) else 3.0, 2.6 if bool(c.loaded) else 0.8, float(c.yaw)), []])
	var cd = RM._cradle()
	if float(cd.z) < 0.5:
		movers.append(["tube cradle", ob(Vector2(cd.f, RM.TUBE_C.y), 7.5, 2.2), ["re-wing airframe"]])
		if bool(cd.loaded):
			movers.append(["cradle airframe", ob(Vector2(cd.f, RM.TUBE_C.y), 8.15, 2.6, PI), ["tube cradle"]])
	if F.PH >= 0.62 and F.PH < 0.9:
		var rw = RM._rewing()
		var hl = 8.15
		movers.append(["re-wing airframe", ob(RM.RW, hl, 2.6, float(rw.yaw)), ["hall cart + airframe", "tube cradle"]])
	var h = fmod(F.PH, 0.5) / 0.5
	var sr = lerpf(RM.BAY_R, -27.0, F.ss2(0.06, 0.16, h))
	sr = lerpf(sr, RM.BAY_R, F.ss2(0.3, 0.44, h))
	movers.append(["stacker shuttle", rp(51.4, 56.6, sr - 4.6, sr + 4.6), []])
	test("rooms", k, movers, fixed)


# ---------------------------------------------------------------- heavy strip
func heavy(k: int) -> void:
	var fixed: Array = []
	for rr in [HV.G_R0, HV.G_R1]:
		for e in [-4.5, 4.5]:
			fixed.append(["gantry leg", rp(HV.GF + e - 1.4, HV.GF + e + 1.4, rr - 0.45, rr + 0.45)])
	for q in [[156.0, 188.0, 133.2, 134.0], [155.2, 156.0, 133.2, 135.0], [155.2, 156.0, 151.0, 152.8], [156.0, 188.8, 152.0, 152.8], [188.0, 188.8, 133.2, 152.0]]:
		fixed.append(["tube wall", rp(q[0], q[1], q[2], q[3])])
	for c2 in [Vector2(157.0, 135.0), Vector2(187.0, 135.0), Vector2(157.0, 151.0), Vector2(187.0, 151.0)]:
		fixed.append(["tube column", rp(c2.x - 0.4, c2.x + 0.4, c2.y - 0.4, c2.y + 0.4)])
	fixed.append(["heavy lift + Juggernaut", rp(4.0, 28.0, 132.0, 152.0)])
	fixed.append(["trough", rp(-8.0, 200.0, HV.TR0, HV.TR1)])
	var movers: Array = []
	var sp = HV.spmt()
	movers.append(["SPMT", ob(Vector2(sp.f, sp.r), 11.0, 4.0), ["Anvil on SPMT", "cradle Anvil"]])
	if bool(sp.loaded):
		movers.append(["Anvil on SPMT", ob(Vector2(sp.f, sp.r), 10.9, 6.11), ["SPMT"]])
	if F.PH >= 0.76 and F.PH < 0.98 and HV.cradle_z() < 2.0:
		movers.append(["cradle Anvil", ob(HV.TUBE, 10.9, 6.11), ["SPMT"]])
	var hf = HV.train_head()
	movers.append(["heavy train", rp(hf - 93.2, hf, HV.TR0 + 0.5, HV.TR1 - 0.5), ["trough"]])
	test("heavy", k, movers, fixed)


# ---------------------------------------------------------------- throat: trains on their routes vs the other troughs
func throat(k: int) -> void:
	# a running train must stay inside its own trough: sample its car centres and check the distance to its route
	# r(f) and to every other track's r(f) at the same f (another track closer than a trough width = a fouled track)
	var routes = {"A2": [0.0, 0.3], "A1": [0.36, 0.68], "BY": [0.76, 0.98]}
	for rt in routes:
		var w: Array = routes[rt]
		if F.PH < w[0] or F.PH >= w[1]:
			continue
		for fq in range(-200, 1, 5):
			var f = float(fq)
			var mine = TH.r_route(rt, f)
			for other in ["A1", "A2", "BY"]:
				if other == rt:
					continue
				var ro = TH.r_branch(other, f) if (other == "BY" and f > TH.S1[1]) or (other != "BY" and f > TH.S2[1]) else 1e9
				pairs += 1
				if absf(ro - mine) < 2.0 * G.TW + 0.2:
					bad.append("throat f%d: route %s fouls fixed %s at f %d" % [k, rt, other, int(f)])
	# the fixed troughs themselves never touch after the switch ends
	for fq2 in range(int(TH.S2[1]), 1, 5):
		var f2 = float(fq2)
		var rs = [TH.r_branch("A1", f2), TH.r_branch("A2", f2), TH.r_branch("BY", f2)]
		for i in 3:
			for j in range(i + 1, 3):
				pairs += 1
				if absf(float(rs[i]) - float(rs[j])) < 2.0 * G.TW + 0.2:
					bad.append("throat: fixed troughs %d/%d touch at f %d" % [i, j, int(f2)])
