extends "res://tools/art/g13_floor_maglev.gd"
## G13 LOG-05 MAGLEV TERMINAL - THE WEST LINK THROAT, art pass 3 (owner 2026-12-11).
## The single link track comes in through the cavern's west portal (r 72) and fans out to the three hall tracks - A1
## (r 33.1), A2 (r 78.9) and the bypass BY (r 110.4) - over a 200 m throat cavern west of the hall (f -200..0 m).
## Two bending-beam switches (Transrapid-style: a 50 m steel trough section flexes sideways on hydraulic drives):
##   S1 at f -195..-145 sends a train to BY or on along the main; S2 at f -140..-105 sends it to A1 or A2. Each
##   throws about 5 m at its free end (Transrapid's low-speed switch: 78 m, 3.65 m), then fixed curves fan out.
## The trough is laid on the cavern floor here (its walls stand 1.1 m); the hall's west wall (f 0, near edge) is cut
## low with its three track portals.
##
## One loop (48 frames): an inbound train runs through S1 (main) and S2 (A2) into A2 .00-.30; S2 throws to A1
## .30-.36; a train leaves A1 westbound through S2 and S1 and out of the portal .36-.68; S1 throws to BY and S2 back
## to A2 .70-.76; a through train runs the bypass eastbound .76-.98; S1 goes back to main .98-1.0.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=maglev_throat --frames=0-47 --out=<abs dir>

const FV := -200.0    # world f at view tile x 0 (the cavern's west portal wall)
const RV := 24.0      # world r at view tile y 0
const L0 := 72.0      # the single link's r
const S1 := [-195.0, -145.0]
const S2 := [-140.0, -105.0]   # throws about 5 m at its end, as S1: just enough to clear the next trough
const CE := -10.0     # every branch is on its hall track by here


static func vx(f: float) -> float:
	return (f - FV) / 4.0


static func vy(r: float) -> float:
	return (r - RV) / 4.0


static func mk(n: int, f: float, r: float, z: float, text: String) -> void:
	mark(n, vx(f), vy(r), z, text)


static func spec() -> Dictionary:
	return {
		"name": "LOG-05 MAGLEV TERMINAL - WEST LINK THROAT", "file": "floor_maglev_throat", "frames": 48, "key": 33,
		"bunker_fixtures": false, "hall_tiles": [50, 24], "canvas_w": 2700, "canvas_h": 1500, "org": [900, 330],
		"sub": "F -200..0 M (WEST OF THE HALL), R 24-120 M - ONE LINK FANS TO A1 / A2 / BY - TWO BENDING-BEAM SWITCHES - PASS 3",
		"paint": [], "hall": _throat_hall,
		"tubes": [{"kind": "room", "axis": "w", "rect": [-6.0, 0.0, vy(66.0), vy(78.0)], "gate": [11, 14], "hd": 8.0, "build": _portal}],
		"closeups": [
			{"at": [vx(-170.0), vy(76.0), 1.0], "size": [720, 430], "frame": 36, "title": "S1 - BENDING-BEAM SWITCH (BYPASS / MAIN): THE 50 M STEEL TROUGH FLEXES ON SIX DRIVES"},
			{"at": [vx(-115.0), vy(66.0), 1.0], "size": [720, 430], "frame": 17, "title": "S2 - BENDING-BEAM SWITCH (A1 / A2) - THROWN TO A1"},
			{"at": [vx(-70.0), vy(70.0), 2.0], "size": [720, 430], "frame": 8, "title": "INBOUND TRAIN TAKES S2 STRAIGHT TO A2"},
			{"at": [vx(-60.0), vy(95.0), 2.0], "size": [720, 430], "frame": 42, "title": "THROUGH TRAIN ON THE BYPASS - S1 THROWN TO BY"},
		],
		"strip_size": [760, 380],
		"strip": [
			{"frame": 3, "text": "AN INBOUND TRAIN COMES THROUGH THE WEST PORTAL", "at": [vx(-185.0), vy(72.0), 2.0]},
			{"frame": 8, "text": "S1 ON MAIN, S2 ON A2 - IT RUNS INTO A2", "at": [vx(-110.0), vy(74.0), 2.0]},
			{"frame": 16, "text": "S2 BENDS ACROSS TO A1", "at": [vx(-115.0), vy(66.0), 1.0]},
			{"frame": 22, "text": "A TRAIN LEAVES A1 WESTBOUND", "at": [vx(-40.0), vy(40.0), 2.0]},
			{"frame": 28, "text": "THROUGH S2 AND S1 AND OUT OF THE PORTAL", "at": [vx(-150.0), vy(68.0), 2.0]},
			{"frame": 35, "text": "S1 BENDS TO THE BYPASS, S2 BACK TO A2", "at": [vx(-170.0), vy(74.0), 1.0]},
			{"frame": 40, "text": "A THROUGH TRAIN RUNS THE BYPASS NON-STOP", "at": [vx(-80.0), vy(96.0), 2.0]},
			{"frame": 47, "text": "S1 BACK TO MAIN FOR THE NEXT INBOUND TRAIN", "at": [vx(-170.0), vy(72.0), 1.0]},
		],
	}


# ------------------------------------------------------------------ geometry (world metres)
static func sm(x: float) -> float:   # smootherstep 0..1
	x = clampf(x, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


static func r_branch(name: String, f: float) -> float:
	match name:
		"BY": return L0 + (BY - L0) * sm((f - S1[0]) / (CE - S1[0]))
		"A1": return L0 + (A1 - L0) * sm((f - S2[0]) / (CE - S2[0])) if f > S2[0] else L0
		"A2": return L0 + (A2 - L0) * sm((f - S2[0]) / (CE - S2[0])) if f > S2[0] else L0
	return L0


## Switch positions 0 (main / A2) .. 1 (BY / A1).
static func p1() -> float:
	return float(trk([[0.0, 0.0], [0.7, 0.0], [0.76, 1.0], [0.98, 1.0], [1.0, 0.0]], false, PH))


static func p2() -> float:
	return float(trk([[0.0, 0.0], [0.3, 0.0], [0.36, 1.0], [0.7, 1.0], [0.76, 0.0], [1.0, 0.0]], false, PH))


## r of a route at f: "A2", "A1" or "BY" (through the switches in their route positions).
static func r_route(route: String, f: float) -> float:
	if route == "BY":
		return r_branch("BY", f) if f > S1[0] else L0
	return r_branch(route, f)


static func route_pts(route: String) -> Array:   # [f, r, s] every 1 m from f -420 to +360
	var pts: Array = []
	var s = 0.0
	var prev = Vector2(-420.0, L0)
	var f = -420.0
	while f <= 360.0:
		var q = Vector2(f, r_route(route, f))
		s += q.distance_to(prev)
		pts.append(Vector3(q.x, q.y, s))
		prev = q
		f += 1.0
	return pts


static func at_s(pts: Array, s: float) -> Dictionary:   # pose at arc length s
	var lo = 0
	var hi = pts.size() - 1
	if s <= float((pts[0] as Vector3).z):
		return {"f": (pts[0] as Vector3).x, "r": (pts[0] as Vector3).y, "yaw": 0.0}
	if s >= float((pts[hi] as Vector3).z):
		return {"f": (pts[hi] as Vector3).x, "r": (pts[hi] as Vector3).y, "yaw": 0.0}
	while hi - lo > 1:
		var m = (lo + hi) / 2
		if float((pts[m] as Vector3).z) < s:
			lo = m
		else:
			hi = m
	var a: Vector3 = pts[lo]
	var b: Vector3 = pts[hi]
	var t = (s - a.z) / maxf(0.0001, b.z - a.z)
	return {"f": lerpf(a.x, b.x, t), "r": lerpf(a.y, b.y, t), "yaw": atan2(b.y - a.y, b.x - a.x)}


static func s_at_f(pts: Array, f: float) -> float:
	var i = clampi(int(f + 420.0), 0, pts.size() - 1)
	return float((pts[i] as Vector3).z)


## A guideway trough along r(f) between f0 and f1 (chain of short straight sections).
static func trough_along(S: Array, T: Dictionary, f0: float, f1: float, rf: Callable, opt := {}) -> void:
	var f = f0
	while f < f1 - 0.01:
		var fb = minf(f + 2.0, f1)
		var a = Vector2(f, float(rf.call(f)))
		var b = Vector2(fb, float(rf.call(fb)))
		var m = (a + b) * 0.5
		var l = a.distance_to(b)
		G.guideway(S, M.sub(T, Vector3(m.x, m.y, 0.0), atan2(b.y - a.y, b.x - a.x)), -l * 0.5 - 0.05, l * 0.5 + 0.05, opt)
		f = fb


# ------------------------------------------------------------------ the view
static func _sh() -> Dictionary:
	return M.sub(_T, Vector3(-FV, -RV, 0.0))


static func _portal(S: Array, _t: Dictionary) -> void:   # the single link tunnel west of the portal
	var T0 = _T
	_T = _sh()
	G.guideway(S, M.sub(_T, Vector3(0, L0, 0)), FV - 24.0, FV, {"glow": 0.5})
	var pt = M.part(S, 0.0)
	for k in 5:
		LIB.bx(pt, _T, FV - 22.0 + k * 4.5, FV - 21.4 + k * 4.5, 66.2, 66.6, 6.4, 6.8, LIB.rp(Color8(255, 226, 160)))
	_trains(S, FV - 24.0, FV + 0.5)
	_T = T0


static func _throat_hall(S: Array) -> void:
	var T0 = _T
	_T = _sh()
	var T = _T
	var pt = M.part(S, 0.0)
	var q1 = p1()
	var q2 = p2()
	# fixed troughs
	trough_along(S, T, FV, S1[0], func(f): return L0, {"glow": 0.0})
	trough_along(S, T, S1[1], 0.0, func(f): return r_branch("BY", f), {"glow": 0.0})
	trough_along(S, T, S1[1], S2[0], func(f): return L0, {"glow": 0.0})
	trough_along(S, T, S2[1], 0.0, func(f): return r_branch("A1", f), {"glow": 0.0})
	trough_along(S, T, S2[1], 0.0, func(f): return r_branch("A2", f), {"glow": 0.0})
	# the two bending beams (steel trough sections) and their drives
	trough_along(S, T, S1[0], S1[1], func(f): return lerpf(L0, r_branch("BY", f), q1), {"steel": true, "glow": 0.0})
	trough_along(S, T, S2[0], S2[1], func(f): return lerpf(r_branch("A2", f), r_branch("A1", f), q2), {"steel": true, "glow": 0.0})
	for sw in [[S1, q1, "BY", L0, true], [S2, q2, "A1", -1.0, false]]:
		var rng: Array = sw[0]
		var q: float = sw[1]
		for k in 6:   # hydraulic drives on the beam's outer side, base fixed, ram to the beam
			var fk = lerpf(rng[0] + 4.0, rng[1] - 3.0, k / 5.0)
			var rm0 = L0 if bool(sw[4]) else r_branch("A2", fk)
			var rb = lerpf(rm0, r_branch(String(sw[2]), fk), q)
			# drive bases on the beam's north (-r) side, clear of the beam at full throw; ram to its north wall
			var base = L0 - 4.5 if bool(sw[4]) else rm0 - 10.0
			LIB.bx(pt, T, fk - 0.6, fk + 0.6, base - 0.6, base + 0.6, 0.0, 0.9, LIB.rp(Color8(60, 64, 66)))
			LIB.rod(pt, T, Vector3(fk, base + 0.6, 0.6), Vector3(fk, rb - G.TW, 0.6), 0.16, LIB.rp(Color8(200, 204, 206)), 6)
			LIB.bx(pt, T, fk - 0.3, fk + 0.3, base - 0.3, base + 0.3, 0.9, 1.1, LIB.rp(YEL))
		# beam-end locks: a yellow lock block at each landing, the one in use lit green
		var fe: float = rng[1]
		var lands = [L0 if bool(sw[4]) else r_branch("A2", fe), r_branch(String(sw[2]), fe)]
		for i in 2:
			var on = (q < 0.02 and i == 0) or (q > 0.98 and i == 1)
			LIB.bx(pt, T, fe + 0.2, fe + 1.4, lands[i] - G.TW - 0.6, lands[i] - G.TW, 0.0, 1.4, LIB.rp(YEL))
			LIB.cylz(pt, T, fe + 0.8, lands[i] - G.TW - 0.3, 1.4, 1.65, 0.16, LIB.rp(Color8(70, 230, 110) if on else Color8(60, 30, 30)), 8)
	# switch control hut and route signals
	LIB.bx(pt, T, -150.0, -140.0, 44.0, 50.0, 0.0, 3.2, LIB.rp(Color8(80, 88, 96)))
	M.dpoly(pt, T, [Vector3(-140.0 + 0.01, 45.0, 1.6), Vector3(-140.0 + 0.01, 49.0, 1.6), Vector3(-140.0 + 0.01, 49.0, 2.6), Vector3(-140.0 + 0.01, 45.0, 2.6)], G.GLASS, Vector3(1, 0, 0))
	for sg in [[-204.0 + 8.0, L0 - 4.2, "in"], [-6.0, A1 + 4.2, "A1"], [-6.0, A2 - 4.2, "A2"], [-6.0, BY - 4.2, "BY"]]:
		var sf: float = sg[0]
		var sr: float = sg[1]
		LIB.bx(pt, T, sf - 0.12, sf + 0.12, sr - 0.12, sr + 0.12, 0.0, 4.0, LIB.rp(Color8(50, 52, 54)))
		LIB.bx(pt, T, sf - 0.3, sf + 0.3, sr - 0.3, sr + 0.3, 4.0, 5.0, LIB.rp(Color8(30, 30, 32)))
		var go = false
		match String(sg[2]):
			"in": go = PH < 0.1 or (PH > 0.76 and PH < 0.86)
			"A1": go = PH > 0.36 and PH < 0.5
			_: go = false
		LIB.cylz(pt, T, sf + 0.31, sr, 4.55, 4.8, 0.14, LIB.rp(Color8(70, 230, 110) if go else Color8(240, 60, 50)), 8)
	# walkways with railings beside the single link, cavern lighting masts, the hall's west wall (cut) and its portals
	LIB.bx(pt, T, FV, S1[0], L0 - 5.6, L0 - 3.0, 0.0, 0.4, LIB.rp(Color8(96, 98, 96)))
	var f = FV + 1.0
	while f < S1[0]:
		LIB.bx(pt, T, f - 0.06, f + 0.06, L0 - 5.6, L0 - 5.48, 0.4, 1.5, LIB.rp(YEL))
		f += 2.5
	for m in [Vector2(-180.0, 40.0), Vector2(-120.0, 100.0), Vector2(-60.0, 56.0), Vector2(-160.0, 104.0), Vector2(-40.0, 96.0)]:
		LIB.bx(pt, T, m.x - 0.25, m.x + 0.25, m.y - 0.25, m.y + 0.25, 0.0, 9.0, LIB.rp(Color8(50, 52, 54)))
		LIB.bx(pt, T, m.x - 0.9, m.x + 0.9, m.y - 0.3, m.y + 0.3, 9.0, 9.4, LIB.rp(Color8(255, 236, 190)))
	var gaps = [[A1 - 6.0, A1 + 6.0], [A2 - 4.0, A2 + 4.0], [BY - 4.0, BY + 4.0]]
	var cuts = [RV]
	for g in gaps:
		cuts.append(float(g[0]))
		cuts.append(float(g[1]))
	cuts.append(RV + 96.0)
	for i in range(0, cuts.size(), 2):
		LIB.bx(pt, T, -0.6, 0.0, float(cuts[i]), float(cuts[i + 1]), 0.0, 2.4, LIB.rp(LINING))
		LIB.bx(pt, T, -0.58, -0.02, float(cuts[i]) + 0.02, float(cuts[i + 1]) - 0.02, 2.4, 2.42, LIB.rp(Color8(46, 42, 38)))
	_throat_details(S)
	_T = T
	_trains(S, FV, 0.0)
	fig(S, WORKER, vx(-146.0), vy(52.0), 2, "idle")
	fig(S, WORKER, vx(-188.0), vy(L0 - 4.4), 1, "idle")
	mk(1, -185.0, L0, 1.5, "THE SINGLE LINK - FROM THE NEXT BUNKER / THE SURFACE")
	mk(2, -170.0, L0 + 6.0, 1.5, "S1 BENDING-BEAM SWITCH - MAIN OR BYPASS (50 M STEEL TROUGH, SIX DRIVES, LOCKS AT EACH LANDING)")
	mk(3, -115.0, L0 - 8.0, 1.5, "S2 BENDING-BEAM SWITCH - A1 OR A2")
	mk(4, -20.0, A1, 1.5, "TO A1 (HALL)")
	mk(5, -20.0, A2, 1.5, "TO A2 (HALL)")
	mk(6, -20.0, BY, 1.5, "TO THE BYPASS (HALL)")
	mk(7, -145.0, 47.0, 3.5, "SWITCH CONTROL HUT")
	_T = T0


## The three movements of the loop, drawn where f0 <= car f <= f1 (the cavern or the portal tunnel).
static func _trains(S: Array, f0: float, f1: float) -> void:
	var T = _T
	var a = {"lift": 1.0, "run": 1.0}
	var len_ = G.NOSE_L + 0.32 + 9.0 + 6.0 * G.PITCH
	if PH < 0.3:   # inbound to A2: head from f -260 to +180
		var pts = route_pts("A2")
		var s = lerpf(s_at_f(pts, -260.0), s_at_f(pts, 180.0), ss2(0.0, 0.3, PH) * 0.3 + PH / 0.3 * 0.7)
		_rt(S, T, "A2", ["vehc", "supply", "tank", "troop", "vehc", "vehc"], s, 1.0, a, f0, f1)
	if PH >= 0.36 and PH < 0.68:   # outbound from A1, westbound
		var pts2 = route_pts("A1")
		var u = (PH - 0.36) / 0.32
		var s2 = lerpf(s_at_f(pts2, 180.0), s_at_f(pts2, -360.0), ss2(0.36, 0.68, PH) * 0.3 + u * 0.7)
		_rt(S, T, "A1", ["supply", "troop", "tank", "vehc"], s2, -1.0, a, f0, f1)
	if PH >= 0.76 and PH < 0.98:   # through train on the bypass, eastbound
		var pts3 = route_pts("BY")
		var u3 = (PH - 0.76) / 0.22
		var s3 = lerpf(s_at_f(pts3, -360.0), s_at_f(pts3, 180.0), u3)
		_rt(S, T, "BY", ["supply", "mag", "supply", "mag"], s3, 1.0, a, f0, f1)
	_T = T


static func _rt(S: Array, T: Dictionary, route: String, cars: Array, s_head: float, dirn: float, a: Dictionary, f0: float, f1: float) -> void:
	var pts = route_pts(route)
	var placed: Array = [["nose", G.NOSE_L * 0.5]]
	var off = G.NOSE_L + 0.32 + 9.0
	for c in cars:
		placed.append([c, off])
		off += G.PITCH
	var k = 0
	for pq in placed:
		var pose = at_s(pts, s_head - dirn * float(pq[1]))
		var pf: float = pose.f
		if pf > f0 - 12.0 and pf < f1 + 12.0:
			var yaw = float(pose.yaw) + (PI if dirn < 0.0 else 0.0)
			var S2: Array = []
			G.build(String(pq[0]), S2, M.sub(T, Vector3(pf, float(pose.r), 0.0), yaw), a)
			for p in S2:   # cut at the cavern's ends (the portal tunnel draws the part west of the wall)
				if p.has("draw"):
					continue
				var nf: Array = []
				for fc in p.f:
					var ok := true
					for qv: Vector3 in fc.w:
						if qv.x + FV < f0 or qv.x + FV > f1:
							ok = false
							break
					if ok:
						nf.append(fc)
				p.f = nf
			M.merge(S, S2, 1.0 + k * 0.001, 0.0, 20 + k)
		k += 1



# ------------------------------------------------------------------ working details (owner 2026-12-11)
## 1 ROUTE INDICATORS before each switch: a lamp board on a post (S1: MAIN / BY; S2: A2 / A1), lit for the route set.
## 2 SWITCH CABINETS: point-machine control and beam-heater cabinets beside S1 and S2 (status lamps; the heater lamp
##   glows while the beam is moving).
## 3 JET FANS: four tunnel ventilation fans on brackets on the north wall, blades turning.
## 4 CABLE TROUGH: a covered trough along the north side with junction boxes every 25 m, feeders to the cabinets.
## 5 REFUGES: two emergency refuge niches in the west wall with lit signs and a phone.
## 6 MAINTENANCE WALKWAYS with handrails along the outer side of the A1 and BY branches to the hall.
const DET_CAB := [Vector2(-172.0, 62.5), Vector2(-124.0, 57.0)]
const DET_IND := [Vector2(-204.0 + 6.0, 64.6), Vector2(-146.0, 64.0)]


static func walk_r(name: String, f: float) -> float:   # the walkway's centre line
	return r_branch(name, f) - 3.6 if name == "A1" else r_branch(name, f) + 3.6


static func _throat_details(S: Array) -> void:
	var T = _T
	var pt = M.part(S, 0.0)
	var q1 = p1()
	var q2 = p2()
	# 1 route indicators
	for i in 2:
		var ip: Vector2 = DET_IND[i]
		var q = q1 if i == 0 else q2
		LIB.bx(pt, T, ip.x - 0.12, ip.x + 0.12, ip.y - 0.12, ip.y + 0.12, 0.0, 4.6, LIB.rp(Color8(50, 52, 54)))
		LIB.bx(pt, T, ip.x - 0.2, ip.x + 0.2, ip.y - 1.2, ip.y + 1.2, 4.6, 5.6, LIB.rp(Color8(30, 30, 32)))
		for j in 2:
			var lit = (q < 0.02 and j == 0) or (q > 0.98 and j == 1)
			var moving = q > 0.02 and q < 0.98
			var col = Color8(255, 236, 190) if lit else (Color8(240, 160, 50) if moving and int(PH * 96.0) % 2 == 0 else Color8(60, 58, 50))
			LIB.bx(pt, T, ip.x + 0.21, ip.x + 0.23, ip.y - 1.0 + j * 1.1, ip.y - 0.1 + j * 1.1, 4.75, 5.45, LIB.rp(col))
	# 2 switch cabinets
	for i2 in 2:
		var cp: Vector2 = DET_CAB[i2]
		var q2v = q1 if i2 == 0 else q2
		LIB.bx(pt, T, cp.x - 1.5, cp.x + 1.5, cp.y - 0.5, cp.y + 0.5, 0.0, 2.0, LIB.rp(Color8(110, 116, 120)))
		LIB.bx(pt, T, cp.x - 1.6, cp.x + 1.6, cp.y - 0.6, cp.y + 0.6, 2.0, 2.15, LIB.rp(Color8(80, 84, 86)))
		var heating = q2v > 0.02 and q2v < 0.98
		for l in 4:
			var lc = Color8(70, 200, 110)
			if l == 3:
				lc = Color8(255, 140, 40) if heating else Color8(70, 50, 30)
			LIB.bx(pt, T, cp.x - 1.2 + l * 0.7, cp.x - 0.8 + l * 0.7, cp.y + 0.51, cp.y + 0.53, 1.4, 1.65, LIB.rp(lc))
		G._haz(pt, T, Vector3(cp.x - 1.5, cp.y + 0.51, 0.3), Vector3(cp.x + 1.5, cp.y + 0.51, 0.3), 8, Vector3(0, 1, 0))
	# 3 jet fans on the north wall
	for jf in [-180.0, -130.0, -80.0, -30.0]:
		LIB.bx(pt, T, jf - 0.3, jf + 0.3, RV, RV + 1.6, 7.2, 7.5, LIB.rp(Color8(60, 64, 66)))
		LIB.cylf(pt, T, jf - 2.2, jf + 2.2, 0.75, 6.4, LIB.rp(Color8(130, 134, 132)), 14, {}, -1.0, RV + 1.4)
		var bl = int(PH * 192.0) % 3
		for k in 3:
			var a = TAU * (k / 3.0 + bl / 9.0)
			M.dline(pt, T, Vector3(jf + 2.21, RV + 1.4, 6.4), Vector3(jf + 2.21, RV + 1.4 + cos(a) * 0.6, 6.4 + sin(a) * 0.6), Color8(40, 40, 40), Vector3(1, 0, 0))
	# 4 cable trough and junction boxes
	LIB.bx(pt, T, FV, 0.0, RV + 3.0, RV + 4.0, 0.0, 0.35, LIB.rp(Color8(118, 120, 116)))
	var f = FV + 12.0
	while f < 0.0:
		LIB.bx(pt, T, f - 0.5, f + 0.5, RV + 2.9, RV + 4.1, 0.35, 1.3, LIB.rp(Color8(90, 96, 100)))
		f += 25.0
	for cp2 in DET_CAB:
		LIB.bx(pt, T, cp2.x - 0.3, cp2.x + 0.3, RV + 4.0, cp2.y - 0.5, 0.0, 0.25, LIB.rp(Color8(118, 120, 116)))
	# 5 refuge niches in the west wall
	for rr in [40.0, 104.0]:
		LIB.bx(pt, T, FV, FV + 0.6, rr - 1.6, rr + 1.6, 0.0, 2.6, LIB.rp(Color8(40, 44, 48)))
		LIB.bx(pt, T, FV + 0.61, FV + 0.63, rr - 1.0, rr + 1.0, 2.7, 3.2, LIB.rp(Color8(60, 220, 120)))
		LIB.bx(pt, T, FV + 0.61, FV + 0.65, rr + 1.0, rr + 1.4, 1.2, 1.7, LIB.rp(Color8(240, 200, 40)))
	# 6 maintenance walkways along A1 (north side) and BY (south side)
	for wb in [["A1", S2[1]], ["BY", S1[1]]]:
		var name: String = wb[0]
		var w0: float = wb[1]
		var g = w0
		while g < -0.5:
			var gb = minf(g + 2.0, 0.0)
			var a2 = Vector2(g, walk_r(name, g))
			var b2 = Vector2(gb, walk_r(name, gb))
			var m = (a2 + b2) * 0.5
			var Tw = M.sub(T, Vector3(m.x, m.y, 0.0), atan2(b2.y - a2.y, b2.x - a2.x))
			var l2 = a2.distance_to(b2) * 0.5 + 0.03
			LIB.bx(pt, Tw, -l2, l2, -0.6, 0.6, 0.0, 0.3, LIB.rp(Color8(110, 114, 116)))
			var side = -0.6 if name == "A1" else 0.6
			LIB.bx(pt, Tw, -0.04, 0.04, side - 0.04, side + 0.04, 0.3, 1.3, LIB.rp(YEL))
			LIB.bx(pt, Tw, -l2, l2, side - 0.03, side + 0.03, 1.25, 1.32, LIB.rp(YEL))
			g = gb
	mk(8, -172.0, 62.5, 2.5, "S1 SWITCH CABINET - POINT MACHINE + BEAM HEATER")
	mk(9, -124.0, 57.0, 2.5, "S2 SWITCH CABINET")
	mk(10, -130.0, RV + 1.4, 7.5, "TUNNEL JET FANS")
	mk(11, FV, 40.0, 3.4, "EMERGENCY REFUGE")
	_T = T
