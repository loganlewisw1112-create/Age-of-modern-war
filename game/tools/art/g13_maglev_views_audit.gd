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
				bad.append("%s s%d: %s over %s" % [view, k, m[0], s[0]])
		for j in range(i + 1, movers.size()):
			var o: Array = movers[j]
			pairs += 1
			if A.overlap(m[1], o[1]) and not (m[2] as Array).has(String(o[0])) and not (o[2] as Array).has(String(m[0])):
				bad.append("%s f%d: %s over %s" % [view, k, m[0], o[0]])


func _init() -> void:
	for k in 192:   # four samples per frame: the robots' paths between frames are checked too
		F.PH = float(k) / 192.0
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
	# hangar parts store: racks, dock, port bed; the mobile stacker robot
	for q2 in [[92.0, 98.0, -63.5, -61.0], [102.0, 148.0, -63.5, -61.0], [96.0, 146.0, -57.2, -54.8], [90.2, 91.7, -34.0, -32.0], [98.6, 101.4, -64.6, -63.8]]:
		fixed.append(["parts store %s" % str(q2), rp(q2[0], q2[1], q2[2], q2[3])])
	var hr = RM.hr_robot()
	movers.append(["hangar stacker robot", ob(Vector2(hr[0], hr[1]), 1.0, 0.7, float(hr[2])), []])
	# weapons room: shaft columns, shelving, pick station, console, dock; the robot cart and the service stacker
	var wfix = [[20.1, 20.7, -9.7, -9.1], [27.3, 27.9, -9.7, -9.1], [20.1, 20.7, -0.9, -0.3], [27.3, 27.9, -0.9, -0.3],
		[16.2, 18.4, -17.0, -9.0], [18.4, 28.6, -17.8, -15.6], [35.6, 37.8, -14.0, -2.0], [29.4, 35.2, -17.4, -15.0], [28.6, 29.4, -2.0, -1.4], [15.3, 16.1, -7.9, -5.1]]
	for q3 in wfix:
		fixed.append(["weapons room %s" % str(q3), rp(q3[0], q3[1], q3[2], q3[3])])
	var cw = F.wpn_cart()
	movers.append(["weapons robot cart", ob(Vector2(cw[0], cw[1]), 0.9, 0.6, float(cw[2])), []])
	var ms = F.wpn_robot()
	movers.append(["service stacker", ob(Vector2(ms[0], ms[1]), 0.8, 0.5, float(ms[2])), []])
	# vehicle stacker: rack uprights, returns lift pit edge, console; the vehicle on the I/O conveyor
	for e in [44.0, 48.0, 52.0, 56.0, 60.0, 64.0]:
		for rr2 in [-34.0, -25.0, -19.0, -10.0]:
			if not (e < 47.0 and rr2 < -30.0):
				fixed.append(["stacker upright", rp(e - 0.15, e + 0.15, rr2 - 0.15, rr2 + 0.15)])
	fixed.append(["stacker console", rp(46.2, 47.6, -8.6, -7.6)])
	var hs = F.stk_half()
	if float(hs[1]) >= 0.34:
		var vr = lerpf(F.STK_S, F.BAY_R0, F.ss2(0.4, 0.6, float(hs[1])))
		movers.append(["vehicle on the I/O conveyor", ob(Vector2(54.0, vr), 3.85, 1.5, PI * 0.5), ["stacker upright"] if vr < -9.0 else []])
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
	for q in [[100.0, 110.0, 148.0, 154.0], [98.2, 99.8, 148.7, 154.3], [59.65, 60.35, 149.15, 149.85], [139.65, 140.35, 149.15, 149.85],
			[60.8, 61.8, 150.7, 151.3], [140.8, 141.8, 150.7, 151.3], [33.4, 62.6, 147.0, 155.4], [101.0, 103.0, 116.3, 117.9],
			[28.4, 28.9, 132.35, 132.85], [28.4, 28.9, 143.15, 143.65], [29.0, 29.4, 131.5, 132.0]]:
		fixed.append(["heavy detail %s" % str(q), rp(q[0], q[1], q[2], q[3])])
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
	# the details stand clear of every trough envelope (and of the switch beams at full throw and their drives)
	var pts: Array = []
	for cp in TH.DET_CAB:
		for dx in [-1.6, 0.0, 1.6]:
			for dy in [-0.6, 0.6]:
				pts.append(["switch cabinet", Vector2(cp.x + dx, cp.y + dy)])
	for ip in TH.DET_IND:
		for dy2 in [-1.2, 0.0, 1.2]:
			pts.append(["route indicator", Vector2(ip.x, ip.y + dy2)])
	for wb in [["A1", TH.S2[1]], ["BY", TH.S1[1]]]:
		var g = float(wb[1])
		while g < 0.0:
			for dw in [-0.65, 0.65]:
				pts.append(["walkway " + String(wb[0]), Vector2(g, TH.walk_r(String(wb[0]), g) + dw)])
			g += 1.0
	for pq in pts:
		var fp: float = (pq[1] as Vector2).x
		var rpv: float = (pq[1] as Vector2).y
		var tracks: Array = []
		if fp < TH.S1[0]:
			tracks = [TH.L0]
		elif fp < TH.S1[1]:
			tracks = [TH.L0, TH.r_branch("BY", fp)]   # beam swept between them
		else:
			tracks = [TH.r_branch("BY", fp)]
			if fp < TH.S2[0]:
				tracks.append(TH.L0)
			else:
				tracks += [TH.r_branch("A1", fp), TH.r_branch("A2", fp)]
		var lo = 1e9
		var hi = -1e9
		for tr in tracks:
			pairs += 1
			if absf(rpv - float(tr)) < G.TW + 0.3:
				bad.append("throat: %s at f %.1f r %.1f fouls a trough" % [pq[0], fp, rpv])
		if fp >= TH.S1[0] and fp < TH.S1[1] and rpv > TH.L0 and rpv < TH.r_branch("BY", fp):
			bad.append("throat: %s inside the S1 beam's sweep" % pq[0])
		if fp >= TH.S2[0] and fp < TH.S2[1] and rpv < TH.r_branch("A2", fp) and rpv > TH.r_branch("A1", fp):
			bad.append("throat: %s inside the S2 beam's sweep" % pq[0])
	# the fixed troughs themselves never touch after the switch ends
	for fq2 in range(int(TH.S2[1]), 1, 5):
		var f2 = float(fq2)
		var rs = [TH.r_branch("A1", f2), TH.r_branch("A2", f2), TH.r_branch("BY", f2)]
		for i in 3:
			for j in range(i + 1, 3):
				pairs += 1
				if absf(float(rs[i]) - float(rs[j])) < 2.0 * G.TW + 0.2:
					bad.append("throat: fixed troughs %d/%d touch at f %d" % [i, j, int(f2)])
