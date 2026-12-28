extends "bridge.gd"
## The whole ship opened up, with the real rooms at their real places. Scenes: "wlong" (cut down the middle, seen from starboard), "wcross" (cut across), "wlifts" (hull taken off outside the lifts).
const VT = preload("vault.gd")
const RS = preload("reserve.gd")
const RE = preload("reactor.gd")
static var VW := Vector3(0, 1, 0)      # toward the camera
static var FINE := 0.045      # details smaller than this do not reach one sub-pixel
static var CNT: Array = []

static func eye(az: float, el: float) -> Vector3: return Vector3(cos(deg_to_rad(el)) * cos(deg_to_rad(az)), cos(deg_to_rad(el)) * sin(deg_to_rad(az)), sin(deg_to_rad(el)))
static func on(st: Dictionary, k: String) -> bool: return String(st.get("part", "")) == "" or String(st.part).contains(k)
static func go(S, n0: int, x: float, turn := false) -> void: K.move(S, n0, Transform3D(Basis(UP, PI) if turn else Basis.IDENTITY, Vector3(x, 0, 0)))
static var FIT = null      # the fit check sets a list here: rooms are then kept whole and only their first part is noted
static func lean(S, n0: int, name := "") -> void:      # leave out what this picture cannot show: specks, and small faces that look away
	if FIT != null:
		FIT.append([name, n0])
		return
	var a := 0
	var c := 0
	for i in range(n0, S.size()):
		var nf: Array = []
		for f in S[i].f:
			a += 1
			var lo: Vector3 = f.w[0]
			var hi := lo
			for p: Vector3 in f.w:
				lo = lo.min(p)
				hi = hi.max(p)
			var d := (hi - lo).length()
			if d < FINE or (d < 0.8 and f.n.dot(VW) < -0.02): continue
			f.glass = true
			nf.append(f)
		c += nf.size()
		S[i].f = nf
		S[i].dec = S[i].dec.filter(func(d): return not d.has("n") or d.n == Vector3.ZERO or d.n.dot(VW) > -0.02)
	for i in range(S.size() - 1, n0 - 1, -1): if S[i].f.is_empty() and S[i].dec.is_empty(): S.remove_at(i)
	CNT.append("%s %d>%d" % [name, a, c])
static func drop_(S, n0: int, fn: Callable) -> void:      # leave out faces and marks whose middle passes fn
	for i in range(n0, S.size()):
		for key: String in ["f", "dec"]: S[i][key] = S[i][key].filter(func(f): return not fn.call(mid(f)))
static func mid(f) -> Vector3:
	if not f.has("w"): return (f.a + f.b) * 0.5 if f.has("b") else f.a
	var c := Vector3.ZERO
	for p: Vector3 in f.w: c += p / f.w.size()
	return c
static func half_(S, n0: int, n: Vector3, d: float) -> void:      # keep the side n.p <= d; big things are cut, people and vehicles stay whole or go
	for i in range(n0, S.size()):
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for f in S[i].f: for p: Vector3 in f.w:
			lo = lo.min(p)
			hi = hi.max(p)
		if S[i].f.is_empty(): 
			trim(S.slice(i, i + 1), 0, [[n, d]])
			continue
		if (hi - lo).length() < 9.0:
			if n.dot((lo + hi) * 0.5) > d:
				S[i].f = []
				S[i].dec = []
			continue
		trim(S.slice(i, i + 1), 0, [[n, d]])
static func cap(S, x0: float, x1: float, v: float, z0: float, z1: float) -> void: H.face(M.part(S), [q(x0, v - 0.01, z0), q(x1, v - 0.01, z0), q(x1, v - 0.01, z1), q(x0, v - 0.01, z1)], N, I.SEC)

# ------------------------------------------------------------ one bay of each room, port side, middle of the bay at x = 0
static func hangar(S, k: String, near: float, no := 3, open := false) -> void:
	H.NO = no
	H.MARK = [["room", 0]]
	F.rng.seed = 7
	H.rng.seed = 7
	I.CUT = []
	H.room(S, 14.3, near, not open, 1)
	var vc := 34.8
	match k:
		"slide": vc = 23.5
		"out", "up": vc = 12.2
	H.tray(S, vc)
	H.backwall(S, [5.9, 5.9] if k == "anvil" else [5.9, 0.0])
	if not open: H.sidewall(S, 4)
	H.lift(S, [18.1, 18.1] if k == "anvil" else [18.1, -5.0], 14.3)
	H.hall(S)
	if vc < 30.0:
		H.chain(S, vc)
		H.arms(S, vc)
	match k:
		"ready":
			H.loading(S)
			H.crane(S, -4.0, 34.8, 27.95)
			for i in 5: H.bot(S, q(-14.6 if i > 2 else -14.4, 25.1 + i * 0.98, H.FL), -PI * 0.5, 1.0 if i % 2 else -1.0)
		"anvil":
			var f0: int = S.size()
			A.anvil(S, T, {"cargo": "tank", "legs": 1.0, "zs": 5.95, "tz": 0.0})
			K.move(S, f0, Transform3D(Basis.IDENTITY, q(0.6, 34.8, H.FL)))
			G.veh(S, "hunter_tank", 5.7, 50.6, 18.1, G.IN)
			for w: Array in [[5.7, 42.6, -PI * 0.5, "yellow", "wave"], [-3.2, 32.2, -0.9, "green", "kneel"], [-0.2, 29.0, -PI * 0.5, "yellow", "point"], [9.6, 29.3, 2.9, "white", "stand"]]: H.crew(S, q(w[0], w[1], H.FL), w[2], w[3], w[4])
			H.cart(S, 11.2, 26.2, F.N2)
		"in":
			H.ship(S, vc, {"door": 0.0, "ramp": 1.0})
			H.crew(S, q(13.4, 27.0, H.FL), 2.6, "yellow", "wave")
		"slide", "out": H.ship(S, vc, {"door": 0.0, "ramp": 0.0})
		"up":
			var n0: int = S.size()
			H.ship(S, vc, {"door": 0.0, "ramp": 0.0, "gear": 0.0})
			K.move(S, n0, Transform3D(Basis.IDENTITY, Vector3(3, 0, 25)))
static func vaultbay(S, near: bool, i: int, v0 := 3.0) -> void:
	var gone := [0, 0, 0, 0, 0, 0]
	VT.hall(S, v0, -18.05, 15.95)
	var pt := M.part(S)
	for k in 3: VT.boxes(pt, -13.6 + k * 6.6, 10.6, "%d" % (2 * i + 1))
	strip(pt, q(15.9, 14.9, VT.Z0), q(-17.0, 14.9, VT.Z0), 0.16, UP, F.REDL)
	VT.racks(S, near, [1 + i % 3, -2.575], {"0,0": gone} if i % 2 else {"0,0": gone, "1,1": gone})
	VT.shops(S)
	VT.alcove(S, "%02d" % (2 * i + 1), false)
	VT.carrier(S, -2.575, VT.tier(1 + i % 3), i % 2 == 0 and near)
	VT.squad(S, -7.0, 10.6, PI)
	if i % 2 == 0: VT.squad(S, -0.4, 10.6, PI)
	if i == 2: VT.desk(S, 10.4, 11.0)
static func barrack(S) -> void:
	var n0: int = S.size()
	BA.build(S, T, {"scene": "barracks"})
	drop_(S, n0, func(c: Vector3): return c.z > 14.42)      # its roof is the hangar floor
static func garagebay(S, kind: String, i: int, open: bool) -> void:
	var n0: int = S.size()
	S.append_array(G.half(kind))
	G.column(S, 16.0, "%d" % (i + 1))
	if open: drop_(S, n0, func(c: Vector3): return c.z > -7.0 and -c.y < 45.9)      # no ceiling: the eye looks down into it

# ------------------------------------------------------------ hull
static func open_(S: Array, from: int, bs: Array, star := true) -> void:      # take the boxes out of the finished outside: skins are trimmed, small fittings go or stay whole
	for k in range(from, S.size()):
		var p: Dictionary = S[k]
		if p.f.is_empty():
			p.dec = I.trim(p.dec)
			continue
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for f in p.f: for w: Vector3 in f.w:
			lo = lo.min(w)
			hi = hi.max(w)
		var c := (lo + hi) * 0.5
		if star and ((c.x < -186.0 and c.x > -207.0 and c.y > 2.0) or (lo.z < -36.9 and c.y > -12.0 and c.x < 280.0 and c.x > -150.0)):      # tanks, belly gun and docking ring on the part taken off
			p.f = []
			p.dec = []
			continue
		if star and c.x > 124.0 and c.y > -9.0 and (hi - lo).length() < 56.0 and hi.y - lo.y < 26.0 and absf(c.y) < 3.0 and (hi.z < -20.0 or lo.z > 14.0):      # the two bow guns stand on the middle line
			p.f = []
			p.dec = []
			continue
		if (hi - lo).length() < 17.0:
			if I.gone(c):
				p.f = []
				p.dec = []
			else: p.dec = I.trim(p.dec)
			continue
		if bs.all(func(b): return I.apart(lo, hi, b)):
			p.dec = I.trim(p.dec)
			continue
		var nf: Array = []
		for f in p.f:
			if star and f.c.x < -186.5 and f.c.x > -206.0 and f.c.y > 2.0 and Vector2(f.c.y, f.c.z).length() > 16.0: continue
			if star and f.c.y > 0.3 and f.c.z > 45.0: continue
			for w: Array in I.flat(Array(f.w), bs):
				if w.size() == f.w.size() and w == Array(f.w):
					nf.append(f)
					continue
				var g: Dictionary = f.duplicate()
				g.w = PackedVector3Array(w)
				g.c = mid(g)
				nf.append(g)
		p.f = nf
		var nd: Array = []
		for d in p.dec:
			if not d.has("w"):
				if not I.gone(d.a) and not (d.has("b") and I.gone(d.b)): nd.append(d)
				continue
			for w: Array in I.flat(Array(d.w), bs):
				var g: Dictionary = d.duplicate()
				g.w = PackedVector3Array(w)
				nd.append(g)
		p.dec = nd
static func plating(S, x1: float) -> void:      # hull plates, 1.5 m thick, pale where they are cut
	for i in range(0, F.HULL.size() - 1):
		var a: Array = F.HULL[i]
		var c: Array = F.HULL[i + 1]
		if a[0] > x1 + 0.1: continue
		var a0 := F.oct(a[0], I.inner(a[1], 0.3))
		var b0 := F.oct(c[0], I.inner(c[1], 0.3))
		var a1 := F.oct(a[0], I.inner(a[1], 1.75))
		var b1 := F.oct(c[0], I.inner(c[1], 1.75))
		var top_: bool = a[0] <= 120.0 and a[0] > -152.0
		for j in 8:
			var k := (j + 1) % 8
			if j == 7 and top_: continue
			var m: Vector3 = (a0[j] + a0[k]) * 0.5
			if m.z < -30.0 and absf(m.y) < 3.0 and a[0] <= 124.0 and a[0] > -110.0: continue      # there the belly deck is the bottom
			I.solid(S, T, I.hexa([a0[j], b0[j], b0[k], a0[k]], [a1[j], b1[j], b1[k], a1[k]], I.STL), I.STL)
static func bulk(S, x0: float, x1: float, z0 := -99.0, z1 := 99.0) -> void:      # wall across the ship, shaped to the hull
	var a := F.oct(x0, I.inner(F.sec(x0), 1.8))
	var c := F.oct(x1, I.inner(F.sec(x1), 1.8))
	for r: Array in [a, c]: for i in 8: r[i].z = clampf(r[i].z, z0, z1)
	var P: Array = [[a, I.WALL], [c, I.WALL]]
	for j in 8: P.append([[a[j], a[(j + 1) % 8], c[(j + 1) % 8], c[j]], I.WALL])
	I.solid(S, T, P, I.WALL)

# ------------------------------------------------------------ rooms at the stern, in the Gate, in the bow, in the belly
static func heavylift(S) -> void:
	var n0: int = S.size()
	G.heavy(S)
	half_(S, n0, N, 0.9)
	drop_(S, n0, func(c: Vector3): return c.x > 16.55 or (c.x < -16.4 and c.z > 14.0))
	cap(S, -16.5, 16.5, -0.9, G.FZ - 0.7, G.FZ)
	cap(S, -16.5, -15.6, -0.9, G.FZ, 15.96)
	go(S, n0, -135.0)
static func command(S) -> void:
	var n0: int = S.size()
	inside(S, {"walls": [1.0]})
	drop_(S, n0, func(c: Vector3): return absf(c.x + 171.0) < 3.3 and absf(c.y) < 1.4 and c.z > 29.72 and c.z < 30.5 and false)
	half_(S, n0, N, 0.0)
	for r: Array in [[-160.0, -153.6, L1], [-165.6, -160.0, L2], [XB, -165.6, L3]]: cap(S, r[0], r[1], 0.0, 26.2, r[2])
	cap(S, -162.0, -154.1, 0.0, 38.45, BD)
	cap(S, XB, -158.0, 0.0, 44.0, 44.4)
	n0 = S.size()
	CUT = 7.4
	EDGE = true
	battle(S, {"sides": [3, 4, 5], "roof": false})
	CUT = 3.4
	mainroom(S, {"sides": [3, 4], "win": [5, 0, 9]})
	CUT = 1.6
	admiral(S, {"sides": [3, 4], "fsides": [], "nose": false})
	leg(S, 1.0, Z2)
	passage(S, 1.0)
static func reactorhall(S) -> void:      # port half; its reactor is opened toward the camera
	var n0: int = S.size()
	var az := deg_to_rad(68.0)
	RE.hallfloor(S, 0.0, RE.VW2)
	RE.feedwall(S, 0.0, RE.VW2)
	RE.hydrogen(S, 0.0, RE.VW2)
	RE.aftgallery(S, 0.0, RE.VW2)
	RE.sidewall2(S, 1.0)
	RE.galleries(S, 1.0)
	RE.heater(S, 1.0)
	RE.port_(S, 1.0)
	RE.coldbox(S, 1.0)
	RE.hotpipes(S, 1.0)
	RE.reactor(S, RE.RV, "1", {"open": az, "hw": 0.86})
	for z: float in [RE.G1, RE.G2]: RE.platform2(S, RE.RV, z, [az + 0.86, az + TAU - 0.86])
	RE.cask(S, 1.0)
	RE.hallcrew(S, 1.0)
	RE.roof2(S, 0.0, RE.VW2)
	RE.crane2(S, RE.RV, 14.0)
	RE.gallery2(S)
	RE.bowwall(S, {"v0": 0.0})
	RE.hatch(S)
	RE.hotcell(S)
	trim(S, n0, [[N, 0.0]])
	for k: Array in [[RE.XA, RE.XF, RE.Z0 - 0.7, RE.Z0 - 0.02], [RE.XA, RE.XF, RE.ZT, RE.ZT + 0.8], [RE.XA - 0.8, RE.XA, RE.Z0 - 0.7, RE.ZT], [RE.XF, RE.XF + 1.7, -12.0, RE.ZT], [RE.XF - 0.72, RE.XF - 0.06, RE.Z0 + 0.12, -11.7], [-160.4, RE.XF, RE.CZ - 0.5, RE.CZ], [-160.4, RE.XF, 8.9, 9.3], [-176.8, RE.XF, RE.HZ - 0.6, RE.HZ]]: cap(S, k[0], k[1], 0.0, k[2], k[3])
static func bow(S) -> void:
	var n0: int = S.size()
	RS.build(S, T, {"scene": "reserve"})
	trim(S, n0, [[-X, 1.02]])
	go(S, n0, 121.0)
static func belly(S) -> void:
	var n0: int = S.size()
	BL.TAN = true
	BL.TPL = {}
	BL.deck(S, BL.AFT, BL.D0, 0.0, 34.0)
	BL.deck(S, BL.D0, BL.D1, BL.DW, 34.0)
	BL.front(S, BL.CE)
	for i in 3: BL.doors(S, i, 0.0)
	BL.lidless(S, BL.CE)
	for x: float in [BL.D0, BL.D1]: BL.gate(S, x, 8.0, BL.CE, 0.94, 1.0 if x > 0.0 else -1.0)
	BL.aftwall(S, BL.CE)
	BL.rails(S)
	BL.leaf(S, 0.0, 0.0)
	BL.rams(S, 0.0)
	BL.crates(S)
	half_(S, n0, N, 0.0)
	BL.wallx(S, BL.AFT, BL.FWD, 34.5, BL.CE)
	BL.rack(S, 1.0, 13, 3)
	for k in 5: BL.park(S, "mastodon", -45.0 - k * 12.6, 10.6, BL.FD, 0.0)
	BL.stacker(S, 1.0, 3, -30.6)
	for w: Array in [[38.6, "hunter_tank"], [12.0, ""], [-14.7, "ifv"]]: BL.anvil(S, w[0], 11.4, BL.FD, {"cargo": "tank", "hide_cargo": 1.0, "legs": 1.0, "zs": 5.95, "tz": 0.0}, w[1])
	for x: float in [2.0, 24.0]: BL.veh(S, "nightline", x, 29.2, BL.FD)
	BL.veh(S, "mastodon", 61.0, 9.0, BL.FD)
	for w: Array in [[-104.6, 1.0], [-88.0, 2.0]]: for k in 6: BL.bot(S, w[0] - (k % 2) * 1.5, w[1] + int(k / 2.0) * 1.5, BL.FD, 0.0)
	for w: Array in [[56.0, 5.0, 0.0, "yellow", "wave"], [26.0, 3.0, 0.4, "yellow", "wave"], [30.0, 5.6, 1.2, "red", "work"], [76.0, 23.0, -1.0, "field", "stand"]]: BL.who(S, w[0], w[1], BL.FD, w[2], w[3], w[4])

static func build(S: Array, T0: Dictionary, st: Dictionary) -> void:
	start(T0)
	for m in [H, VT, RS, BA, BA.V, G, BL]: m.T = T0
	CNT = []
	match String(st.scene):
		"wlong": long(S, st)
		"wcross": cross(S, st)
		"wlifts": lifts(S, st)
	print("PARTS ", ", ".join(CNT))

static func long(S, st: Dictionary) -> void:
	VW = eye(68.0, 12.0)
	var n0 := 0
	I.CUT = []
	if on(st, "h"): for i in 7:
		var kind: String = ["ready", "anvil", "in", "slide", "out", "out", "up"][i]
		n0 = S.size()
		hangar(S, kind, 23.0 if i < 2 else 0.0, 2 * i + 1)
		go(S, n0, F.bx(i))
		lean(S, n0, "hangar%d" % i)
	if on(st, "v"): for i in range(2, 7):
		n0 = S.size()
		vaultbay(S, i == 2, i)
		go(S, n0, F.bx(i))
		lean(S, n0, "vault%d" % i)
	if on(st, "b"):
		n0 = S.size()
		barrack(S)
		lean(S, n0, "barracks")
		var B2: Array = S.slice(n0).map(func(p): return p.duplicate(true))
		go(S, n0, F.bx(0))
		n0 = S.size()
		S.append_array(B2)
		go(S, n0, F.bx(1))
	if on(st, "g"): for i in 7:
		n0 = S.size()
		garagebay(S, ["guns", "trucks", "tanks", "ramp", "top", "guns", "tanks"][i], i, i < 2)
		go(S, n0, F.bx(i))
		lean(S, n0, "garage%d" % i)
	n0 = S.size()
	if on(st, "g"): G.ramp(S, 5.0)
	if on(st, "g"): heavylift(S)
	lean(S, n0, "heavy")
	n0 = S.size()
	if on(st, "d"): belly(S)
	lean(S, n0, "belly")
	n0 = S.size()
	if on(st, "c"): command(S)
	lean(S, n0, "command")
	n0 = S.size()
	if on(st, "e"): reactorhall(S)
	lean(S, n0, "reactor hall")
	n0 = S.size()
	if String(st.get("part", "")) == "m": RE.machine(S, 1.0)      # hidden behind the hall in the picture, only for the fit check
	lean(S, n0, "machine room")
	n0 = S.size()
	if on(st, "r"): bow(S)
	lean(S, n0, "bow")
	if not on(st, "s"): return
	n0 = S.size()
	var off: Array = [[-190.1, 280.0, 0.0, 99.0, -99.0, 140.0]]
	var bs: Array = off + [[-118.3, 120.2, -46.45, 0.0, 14.3, 33.25], [-151.9, -118.2, -17.95, 0.0, 14.0, 21.0]]
	var ex := {"door": 1.0, "slide": 1.0, "wave": [0, 0, 0, 0, 0, 0, 0], "thrust": 0.25, "ctrl": 1.0, "brg": 1.0, "fine": 0.0, "tower": st.get("tower", ""), "cut": bs}
	var E: Array = []
	F.build(E, T, ex)
	carve(E, E.size(), Vector3(XB - 0.6, -W - 0.5, 25.8), Vector3(-153.52, W + 0.5, 44.5))
	S.append_array(E)
	I.CUT = bs
	open_(S, n0, bs)
	CNT.append("hull %d" % S.slice(n0).reduce(func(a, p): return a + p.f.size(), 0))
	n0 = S.size()
	I.CUT = off + [[XB - 0.6, -152.0, -W - 0.6, 0.0, 25.8, 60.0]]
	I.HOLES = []
	plating(S, 186.0)
	var sb: float = -1.0
	I.box(S, T, -118.2, 119.0, sb * 24.3, sb * 52.4, 32.15, 33.6, I.WALL)
	for i in 7:
		var m := 3.2 if i % 2 == 0 else -3.2
		I.box(S, T, F.bx(i) - 16.6, F.bx(i) + 16.6, sb * 24.95, sb * (24.8 + 25.6 - sb * m - 0.4), 36.65, 38.3, I.STL)
	bulk(S, 120.0, 120.9, -20.7, 14.4)
	I.box(S, T, 120.9, 123.6, -36.0, 0.0, -20.7, -20.1, I.WALL)
	bulk(S, -118.4, -117.9, -36.0, -20.7)
	bulk(S, -152.9, -152.1, -99.0, 26.0)
	bulk(S, 156.6, 157.0)
	I.box(S, T, 121.0, 156.6, -50.0, 0.0, 14.9, 15.5, I.WALL)
	I.box(S, T, 121.0, 156.6, -50.0, 0.0, -5.6, -5.0, I.WALL)
	lean(S, n0, "frame")

# ------------------------------------------------------------ cut across the ship between the second and the third pair of hangars
const CX0 := 52.0
static func capx(S, v0: float, v1: float, z0: float, z1: float) -> void:
	for e: float in [-1.0, 1.0]: H.face(M.part(S), [q(CX0 + 0.05, e * v0, z0), q(CX0 + 0.05, e * v1, z0), q(CX0 + 0.05, e * v1, z1), q(CX0 + 0.05, e * v0, z1)], X, I.SEC)
static func block(S, star: bool) -> void:      # a whole barracks block, both halves; the end that faces the cut has no wall
	var n0: int = S.size()
	BA.build(S, T, {"scene": "barracks"})
	drop_(S, n0, func(c: Vector3): return c.z > 7.76)
	lean(S, n0, "half block")
	var C: Array = S.slice(n0).map(func(p): return p.duplicate(true))
	if star: drop_(S, n0, func(c: Vector3): return c.x < -16.3)
	n0 = S.size()
	S.append_array(C)
	if not star: drop_(S, n0, func(c: Vector3): return c.x < -16.3)
	K.move(S, n0, Transform3D(Basis(UP, PI), Vector3(0, -69.3, 0)))
	var pt := M.part(S)
	for d in [1, 2, 3]:      # wide corridor between the halves, room for a platoon to fall in
		H.b(pt, -16.4, 16.9, 32.9, 36.4, BA.D[d] - 0.45, BA.D[d] - 0.02, H.WD, 0.0)
		BA.tiles(pt, -16.4, 16.9, 32.9, 36.4, BA.D[d], 1.15, BA.TILE, H.DKP, 3)
	n0 = S.size()
	BA.MARK = [["shell", 0]]
	BA.shell(S, 23.3, BA.XA, BA.XB, [0])
	BA.lobby(S, 0, 23.3)
	BA.mess(S, 23.3, [25.4, 28.2, 31.0, 33.8, 36.6, 39.4], 7)
	drop_(S, n0, func(c: Vector3): return c.z > 14.42 or (star and c.x < -16.3))
	lean(S, n0, "mess")
static func liftside(S, zs: Array, loads: Array) -> void:      # double lift, winch room, bunks on one side of the shaft and the soldiers' stairs on the other
	var n0: int = S.size()
	H.shaft(S, zs)
	drop_(S, n0, func(c: Vector3): return c.z < -12.4 or (c.z < -4.9 and -c.y < 45.5) or (c.x < -11.52 and c.z > -5.1 and c.z < 16.1))
	H.lift(S, zs, -99.0)
	n0 = S.size()
	BA.tower(S)
	BA.column(S)
	drop_(S, n0, func(c: Vector3): return -c.y > 52.56)
	for k in 2:
		var x := -5.7 if k == 0 else 5.7
		match loads[k]:
			"two": for e: float in [-2.0, 2.0]: G.veh(S, "hunter_tank", x + e, 51.0, zs[k], G.IN)
			"jug": G.jug(S, x, 51.2, zs[k], G.IN, {"crouch": 1.0, "no_prop": 1.0})
			"": pass
			_: G.veh(S, loads[k], x, 51.0, zs[k], G.IN)
static func garagelift(S, kind: String, i: int) -> void:      # garage bay whose lift is on its way: its own parked one is left out
	var n0: int = S.size()
	garagebay(S, kind, i, false)
	drop_(S, n0, func(c: Vector3): return -c.y > 45.55 and -c.y < 55.95 and absf(c.x) < 11.7 and c.z > -13.6 and c.z < -4.6)
static func cross(S, st: Dictionary) -> void:
	VW = eye(28.0, 13.0)
	var n0 := 0
	I.CUT = []
	for i in range(2, 7):
		for star: bool in [false, true]:
			if on(st, "h"):
				n0 = S.size()
				hangar(S, (["anvil", "slide", "out", "out", "in"] if star else ["in", "out", "out", "out", "up"])[i - 2], 0.0, 2 * i + (2 if star else 1), star and i == 2)
				go(S, n0, F.bx(i), star)
				lean(S, n0, "hangar%d" % i)
			if on(st, "v") and i < (4 if star else 5):
				n0 = S.size()
				vaultbay(S, not star and i < 4, i, 0.0)
				if star and i == 2: drop_(S, n0, func(c: Vector3): return c.x < -16.05 and -c.y > 18.0)
				go(S, n0, F.bx(i) - (1.05 if star else 0.0), star)
				lean(S, n0, "vault%d" % i)
			if on(st, "g"):
				n0 = S.size()
				var kd: String = (["guns", "tanks", "down", "tanks", "guns"] if star else ["tanks", "ramp", "top", "guns", "tanks"])[i - 2]
				if i == 2: garagelift(S, kd, i)
				else: garagebay(S, kd, i, false)
				go(S, n0, F.bx(i), star)
				lean(S, n0, "garage%d" % i)
	for star: bool in [false, true]:
		if on(st, "b"):
			n0 = S.size()
			block(S, star)
			go(S, n0, F.bx(2), star)
		if on(st, "l"):
			n0 = S.size()
			liftside(S, [18.1, 4.0] if star else [6.5, 18.1], ["", "two"] if star else ["two", "ifv"])
			if star: drop_(S, n0, func(c: Vector3): return c.x < -16.7)
			go(S, n0, F.bx(2), star)
			lean(S, n0, "lifts")
	n0 = S.size()
	if on(st, "g"): G.ramp(S, 5.0)
	if on(st, "d"):
		BL.TAN = true
		BL.TPL = {}
		BL.drop(S)
		drop_(S, n0, func(c: Vector3): return c.x > 51.3 and c.z > -34.0)
		for s: float in [-1.0, 1.0]:
			BL.deck(S, BL.D0, CX0, minf(s * BL.DW, s * 34.0), maxf(s * BL.DW, s * 34.0))
			BL.wallx(S, BL.D0, CX0, s * 34.5, BL.CE)
		BL.down(S, -33.6, -25.2)
		for w: Array in [[-6.0, "hunter_tank"], [12.0, "mbt"], [30.0, "mbt"]]: BL.veh(S, w[1], w[0], -29.4, BL.zg(w[0]), 0.0, -atan2(BL.GF - BL.FD, BL.RX1 - BL.RX0))
		for x: float in [40.0, 24.0]: BL.veh(S, "nightline", x, 29.2, BL.FD)
	lean(S, n0, "belly")
	if not on(st, "s"): return
	n0 = S.size()
	var off: Array = [[CX0, 400.0, -99.0, 99.0, -99.0, 140.0]]
	var bs: Array = off + [[-118.3, CX0 + 0.1, -46.45, 46.45, 14.3, 33.25]]
	var E: Array = []
	F.build(E, T, {"door": 1.0, "slide": 1.0, "wave": [0, 0, 0, 0, 0, 0, 0], "heavy": 0.0, "thrust": 0.25, "fine": 0.0, "tower": st.get("tower", ""), "cut": bs})
	BL.hole(E, E.size(), BL.D0 - 0.2, BL.D1 + 0.2, BL.DW + 0.2, -33.0)
	S.append_array(E)
	I.CUT = bs
	open_(S, n0, bs, false)
	n0 = S.size()
	I.CUT = off
	I.HOLES = []
	plating(S, 120.0)
	for sb: float in [-1.0, 1.0]:
		I.box(S, T, -118.2, 119.0, sb * 24.3, sb * 52.4, 32.15, 33.6, I.WALL)
		for i in range(2, 7):
			var m := 3.2 if i % 2 == 0 else -3.2
			I.box(S, T, F.bx(i) - 16.6, F.bx(i) + 16.6, sb * 24.95, sb * (24.8 + 25.6 - sb * m - 0.4), 36.65, 38.3, I.STL)
	bulk(S, -118.4, -117.9, -36.0, 14.4)
	capx(S, 0.0, 46.3, 14.4, 15.96)
	capx(S, 0.0, 57.0, -5.0, -4.44)
	capx(S, 0.0, 48.4, -20.7, -20.02)
	capx(S, 36.0, 56.2, -13.3, -12.52)
	capx(S, BL.DW, 34.9, -36.2, -34.02)
	capx(S, 22.2, 23.2, -4.4, 14.4)
	capx(S, 45.5, 46.3, -4.4, 32.1)
	lean(S, n0, "frame")

# ------------------------------------------------------------ hull taken off outside the port lifts: hangars 3, 5 and 7
static func lifts(S, st: Dictionary) -> void:
	VW = eye(-66.0, 10.0)
	var n0 := 0
	I.CUT = []
	for k in 4:
		var i := k + 1
		if on(st, "h"):
			n0 = S.size()
			hangar(S, ["anvil", "in", "in", "in"][k], 14.0, 2 * i + 1)
			drop_(S, n0, func(c: Vector3): return -c.y > 46.25 and c.z < 27.5)      # the lift is drawn below, on its way
			go(S, n0, F.bx(i))
			lean(S, n0, "hangar%d" % i)
		if on(st, "l"):
			n0 = S.size()
			liftside(S, [[18.1, 2.6], [G.GA, 18.1], [9.0, G.GA], [G.GA, 18.1]][k], [["hunter_tank", "two"], ["jug", "ifv"], ["two", "laser_tank"], ["two", ""]][k])
			go(S, n0, F.bx(i))
			lean(S, n0, "lifts%d" % i)
		if on(st, "g"):
			n0 = S.size()
			garagelift(S, ["trucks", "tanks", "guns", "tanks"][k], i)
			drop_(S, n0, func(c: Vector3): return -c.y > 55.95 or (-c.y > 46.95 and c.z < -13.35))
			go(S, n0, F.bx(i))
			lean(S, n0, "garage%d" % i)
			n0 = S.size()      # the starboard half of the hall behind it
			garagebay(S, ["guns", "tanks", "trucks", "tanks"][k], i, false)
			drop_(S, n0, func(c: Vector3): return c.z > -12.0 and -c.y > 36.5)
			go(S, n0, F.bx(i), true)
			lean(S, n0, "far%d" % i)
	if not on(st, "s"): return
	n0 = S.size()
	var off: Array = [[-16.1, 86.1, -99.0, -46.4, -5.0, 34.5], [-16.1, 86.1, -99.0, -56.3, -20.8, -4.9], [-16.1, 86.1, -99.0, -48.6, -20.8, -13.2]]
	var bs: Array = off + [[-118.3, 120.2, -46.45, 46.45, 14.3, 33.25]]
	var E: Array = []
	F.build(E, T, {"door": 1.0, "slide": 1.0, "wave": [0, 0, 0, 0, 0, 0, 0], "heavy": 0.0, "thrust": 0.25, "fine": 0.0, "tower": st.get("tower", ""), "cut": bs})
	S.append_array(E)
	I.CUT = bs
	open_(S, n0, bs, false)
	n0 = S.size()
	I.CUT = off
	I.HOLES = []
	plating(S, 120.0)
	I.box(S, T, -118.2, 119.0, -24.3, -52.4, 32.15, 33.6, I.WALL)
	lean(S, n0, "frame")
