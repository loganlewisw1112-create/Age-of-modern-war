extends "res://tools/art/g13_life_med_parts.gd"
## LIFE-R2 medicine floor, part 2: the six worker posts. Each post is one list of steps for an 18 s loop; walks take
## length / 1.4 m/s, the hand work shares what is left. The machines a worker touches read their position from the same
## list (prog), so bowl, bin, belt and hands always agree and the loop closes on itself.

const WS := 18.0
const SUIT := {"suit": Color8(244, 247, 242), "trousers": Color8(226, 232, 232), "head": "hair", "hat": Color8(226, 40, 36), "boot": Color8(22, 26, 34), "glove": Color8(40, 110, 226), "mask": true}
const LABC := {"suit": Color8(244, 247, 242), "trousers": NAVY, "coat": true, "head": "hair", "hat": Color8(226, 40, 36), "boot": Color8(22, 26, 34), "glove": Color8(40, 110, 226), "mask": true}
const PACKC := {"suit": Color8(28, 96, 214), "trousers": NAVY, "head": "hair", "hat": Color8(255, 214, 24), "boot": Color8(22, 26, 34), "glove": Color8(250, 250, 244)}
const N := -PI * 0.5   # facing the back wall (away from the camera)

const C_BENCH := Vector2(9.70, 2.12)
const C_BIN := Vector2(10.40, 2.12)
const C_CART := Vector2(10.505, 2.66)   # in front of the free half of the cart: the full bin goes there
const C_EMPTY := Vector2(10.295, 2.66)  # in front of the half that holds the empty one
const F_PORT := Vector2(11.95, 2.99)
const F_DESK := Vector2(11.52, 3.42)
const G_IN := 8.85
const G_OUT := 9.75
const P_BIN := Vector2(12.17, 9.56)
const P_TOP := Vector2(12.15, 8.72)
const P_TUB := Vector2(13.28, 9.48)
const K_TAKE := Vector2(19.42, 9.28)
const K_PUT := Vector2(19.42, 9.80)
const Q_MIC := Vector2(14.55, 13.03)
const Q_ANA := Vector2(15.38, 13.03)
const POSTS := [Vector2(9.70, 2.2), Vector2(11.95, 3.1), Vector2(10.15, 9.75), Vector2(12.17, 9.56), Vector2(19.42, 9.6), Vector2(15.0, 13.12)]


## Person with a blue face mask under the bouffant cap.
static func crew(S: Array, x: float, y: float, yaw: float, st: Dictionary, po: Dictionary, z := 0.0) -> void:
	person(S, x, y, yaw, st, po, z)
	yaw = fix_yaw(yaw)
	if PROBE or REC_ONLY or not st.get("mask", false):
		return
	var k := face_k(yaw)
	if C.depth(k * PI / 4.0, 1.0, 0.0) <= -0.3:
		return
	var p := w(Vector3(x, y, z))
	var o: Vector2 = _T.o
	M.sprite(S, p, func(cv):
		var hz := 7.4 - float(po.get("crouch", 0.0)) * 3.4
		var lean := float(po.get("lean", 0.0))
		var wk := float(po.get("walk", -1.0))
		var R := {"a": k * PI / 4.0, "o": M.scr_w(o, p).floor(), "tilt": 0.0, "bob": absf(sin(TAU * wk)) * 0.6 if wk >= 0.0 else 0.0, "lean": lean, "hip": hz, "sc": 1.0}
		C.blob(cv, C.fpt(R, lean + 1.9, 0, hz + 6.1), 0.9, C.ramp(Color8(92, 176, 226))), 1.0, 0.02)


## Start time and length (seconds) of every step.
static func times(steps: Array) -> Array:
	var fixed := 0.0
	var weights := 0.0
	for s in steps:
		if s.has("walk"):
			fixed += route_m(s.walk) / WALK_MS
		else:
			weights += float(s.w)
	if fixed > WS:
		push_error("crew: %.1f s of walking does not fit %.1f s" % [fixed, WS])
	var out: Array = []
	var at := 0.0
	for s in steps:
		var d: float = route_m(s.walk) / WALK_MS if s.has("walk") else (WS - fixed) * float(s.w) / weights
		out.append([at, d])
		at += d
	return out


## How far step `id` has run at the current moment: 0 before it, 1 after it.
static func prog(steps: Array, id: String) -> float:
	var tm := times(steps)
	for i in steps.size():
		if String(steps[i].get("id", "")) == id:
			return clampf((WPH * WS - float(tm[i][0])) / maxf(0.001, float(tm[i][1])), 0.0, 1.0)
	push_error("crew: no step " + id)
	return 0.0


static func play(S: Array, st: Dictionary, steps: Array) -> void:
	turned(func(t: float) -> void: _play(S, st, steps, fposmod(t, WS)), fposmod(WPH, 1.0) * WS)


static func _play(S: Array, st: Dictionary, steps: Array, t: float) -> void:
	var tm := times(steps)
	for i in steps.size():
		if t < float(tm[i][0]) + float(tm[i][1]) or i == steps.size() - 1:
			var u := clampf((t - float(tm[i][0])) / maxf(0.001, float(tm[i][1])), 0.0, 1.0)
			var s: Dictionary = steps[i]
			if not s.has("walk"):
				(s.f as Callable).call(S, st, u)
				return
			var q := along(s.walk, u)
			var p: Vector2 = q.p
			var back := bool(s.get("back", false))
			var ph := float(q.d) / STRIDE
			var po := p_walk(-ph if back else ph, String(s.get("prop", "")))
			for h in ["lh", "rh", "lean"]:
				if s.has(h):
					po[h] = s[h]
			var z := 0.0
			if s.has("zf"):
				z = (s.zf as Callable).call(p)
			crew(S, p.x, p.y, float(q.yaw) + (PI if back else 0.0), st, po, z)
			return


# ------------------------------------------------------------------ 1 compounder
static func s_compounder() -> Array:
	var b := C_BENCH
	var scoop := func(S, st, u):   # down into the drum at the left, lift a heaped scoop
		var dn := sin(PI * minf(1.0, u * 1.15))
		crew(S, b.x, b.y, PI, st, p_hands(2.4, -1.4, 2.4, 3.6, 0.6, 3.2 - 2.4 * dn, 0.25 * dn, 0.3 + 0.8 * dn, "scoop", 1.0 if u > 0.5 else 0.0))
	var pour := func(S, st, u):    # over the balance pan, tip it out
		crew(S, b.x, b.y, N, st, p_hands(2.4, -1.4, 2.6, 3.8, 0.4, 4.4 - 1.2 * ss(0.3, 0.7, u), 0.0, 0.6, "scoop", 1.0 if u < 0.6 else 0.0))
	return [
		{"id": "scoop1", "w": 1.0, "f": scoop}, {"id": "pour1", "w": 1.0, "f": pour}, {"id": "scoop2", "w": 1.0, "f": scoop}, {"id": "pour2", "w": 1.0, "f": pour},
		{"id": "fill", "w": 1.4, "f": func(S, st, u): crew(S, b.x, b.y, N, st, p_hands(3.4, -1.0, 3.0 + 0.8 * sin(PI * u), 3.4, 1.0, 3.0 + 0.8 * sin(PI * u), 0.0, 0.6))},
		{"id": "to_bin", "walk": [b, C_BIN]},
		{"id": "lift", "w": 0.8, "f": func(S, st, u): crew(S, C_BIN.x, C_BIN.y, N, st, p_hands(3.4 - 0.8 * u, -1.6, 2.6, 3.4 - 0.8 * u, 1.6, 2.6, 0.0, 0.6 * (1.0 - u), "bin" if u > 0.25 else ""))},
		{"id": "to_cart", "walk": [C_BIN, C_CART], "prop": "bin"},
		{"id": "set", "w": 0.9, "f": func(S, st, u): crew(S, C_CART.x, C_CART.y, PI * 0.5, st, p_hands(2.6 + 0.9 * u, -1.6, 2.6 - 2.6 * u, 2.6 + 0.9 * u, 1.6, 2.6 - 2.6 * u, 0.6 * u, 0.9 * u, "bin"))},
		{"id": "across", "walk": [C_CART, C_EMPTY]},
		{"id": "take", "w": 0.9, "f": func(S, st, u): crew(S, C_EMPTY.x, C_EMPTY.y, PI * 0.5, st, p_hands(3.5 - 0.9 * u, -1.6, 2.6 * u, 3.5 - 0.9 * u, 1.6, 2.6 * u, 0.6 * (1.0 - u), 0.9 * (1.0 - u), "bin"))},
		{"id": "back", "walk": [C_EMPTY, C_BIN], "prop": "bin"},
		{"id": "put", "w": 0.7, "f": func(S, st, u): crew(S, C_BIN.x, C_BIN.y, N, st, p_hands(2.6 + 0.8 * u, -1.6, 2.6, 2.6 + 0.8 * u, 1.6, 2.6, 0.0, 0.6 * u, "bin" if u < 0.75 else ""))},
		{"id": "home", "walk": [C_BIN, b]},
	]


## Two carts take turns: a full bin across the aisle to the pass box, an empty one back. One cart's round is two loops,
## so at the loop point they have swapped places. A cart has two halves (BIN_AT): the compounder sets the full bin on the free
## one, then lifts the empty one off, so it is never bare at the dock; at the pass box the bins slide through the hatch.
const BIN_AT := 0.42      # metres of a bin from the cart's middle: + the full one, - the empty one
const DOCK := Vector2(10.40, 2.95)
const PASS := Vector2(9.35, 6.88)


static func _cart(S: Array, p: Vector2, yaw: float, full: float, empty: float) -> void:   # places of the bins along the cart, INF = none
	var T2 := amr(S, p.x, p.y, yaw)
	var pt := M.part(S, 1)
	for at in [full, empty]:
		if at < 900.0:
			L.cylz(pt, T2, at, 0.0, 0.5, 1.05, 0.38, L.rp(SS), 12)
			L.cylz(pt, T2, at, 0.0, 1.05, 1.13, 0.41, L.rp(SS_D), 12)


static func carts(S: Array, st: Array) -> void:
	if BSTAGE < 4:
		return
	if not posted(0):   # parked, each with its empty bin
		_cart(S, DOCK, 0.0, INF, -BIN_AT)
		_cart(S, PASS, PI * 0.5, INF, -BIN_AT)
		return
	var tm := times(st)
	var set_t := 0.0
	var take_t := 0.0
	for i in st.size():
		if String(st[i].get("id", "")) == "set":
			set_t = float(tm[i][0]) + float(tm[i][1])
		if String(st[i].get("id", "")) == "take":
			take_t = float(tm[i][0])
	var out := [DOCK, Vector2(10.40, 5.7), Vector2(9.35, 6.45), PASS]
	var back := [PASS, Vector2(9.9, 6.6), Vector2(10.85, 5.9), Vector2(10.85, 3.45), DOCK]
	var v := 2.0   # m/s
	var leave := take_t + 1.4
	var t_out := route_m(out) / v
	var t_back := route_m(back) / v
	var due := 36.0 + set_t - 2.8 - t_back   # back at the dock 2.8 s before the bin is set down, 0.6 of it to turn
	for c in 2:
		var t := fposmod((WPH + c) * WS - leave, 36.0) + leave
		var here := t - leave - t_out        # seconds since it reached the pass box
		if here < 0.0:
			var q := along(out, (t - leave) / t_out)
			_cart(S, q.p, lerp_angle(0.0, float(q.yaw), ss(0.0, 0.6, t - leave)), BIN_AT, INF)
		elif t < due:   # the full bin slides through the hatch, an empty one comes out
			var hatch := 2.1
			var f := lerpf(BIN_AT, hatch, ss(0.5, 1.4, here))
			var e := lerpf(hatch, -BIN_AT, ss(1.2, 2.6, here))
			_cart(S, PASS, PI * 0.5, f if here < 1.4 else INF, e if here > 1.2 else INF)
		elif t < due + t_back:
			var q2 := along(back, (t - due) / t_back)
			_cart(S, q2.p, q2.yaw, INF, -BIN_AT)
		else:
			var yaw := lerp_angle(float(along(back, 1.0).yaw), 0.0, ss(0.0, 0.6, t - due - t_back))
			_cart(S, DOCK, yaw, BIN_AT if t >= 36.0 + set_t - 0.05 else INF, -BIN_AT if t < 36.0 + take_t + 0.1 else INF)


# ------------------------------------------------------------------ 2 fermentation technician
static func s_fermtech() -> Array:
	return [
		{"id": "draw", "w": 3.2, "f": func(S, st, u): crew(S, F_PORT.x, F_PORT.y, N, st, p_hands(3.0, -1.2, 3.4 + 0.5 * sin(TAU * 2.0 * u), 3.8, 0.8, 1.6, 0.25, 0.7, "bottle"))},
		{"id": "light", "w": 1.8, "f": func(S, st, u): crew(S, F_PORT.x, F_PORT.y, PI * 0.25, st, p_hands(1.0, -2.6, 0.8, 2.6, 1.0, 7.0 + 0.7 * sin(PI * u), 0.0, -0.2, "bottle"))},
		{"id": "go", "walk": [F_PORT, F_DESK], "prop": "bottle", "lh": Vector3(0.6, -3.0, 0.8), "rh": Vector3(2.4, 1.6, 3.0)},
		{"id": "load", "w": 1.4, "f": func(S, st, u): crew(S, F_DESK.x, F_DESK.y, N, st, p_hands(1.4, -2.4, 1.4, 3.0 + 0.8 * sin(PI * u), 0.8, 2.6, 0.0, 0.5, "bottle"))},
		{"id": "log", "w": 3.0, "f": func(S, st, u): crew(S, F_DESK.x, F_DESK.y, N, st, p_hands(3.2, -0.9, 2.9 + 0.5 * sin(TAU * 5.0 * u), 3.2, 0.9, 2.9 - 0.5 * sin(TAU * 5.0 * u), 0.0, 0.4))},
		{"id": "back", "walk": [F_DESK, F_PORT], "prop": "bottle", "lh": Vector3(0.6, -3.0, 0.8), "rh": Vector3(2.4, 1.6, 3.0)},
	]


# ------------------------------------------------------------------ 3 granulator operator
static func s_granulator() -> Array:
	var x := GRAN.x
	var grip := {"lh": Vector3(3.6, -1.8, 1.6), "rh": Vector3(3.6, 1.8, 1.6)}
	var charge := func(S, st, u):   # three scoops from the bin at the right, over the rim into the bowl
		var v := fposmod(u * 3.0, 1.0) if u < 1.0 else 0.999
		if v < 0.45:
			var dn := sin(PI * v / 0.45)
			crew(S, x, G_OUT, 0.0, st, p_hands(2.4, -1.4, 2.4, 3.8, 0.6, 2.8 - 1.6 * dn, 0.15 * dn, 0.3 + 0.6 * dn, "scoop", 1.0 if v > 0.22 else 0.0))
		else:
			crew(S, x, G_OUT, N, st, p_hands(2.4, -1.4, 2.4, 4.0, 0.2, 4.0 - 1.0 * ss(0.5, 0.8, v), 0.0, 0.7, "scoop", 1.0 if v < 0.75 else 0.0))
	return [
		{"id": "charge", "w": 5.4, "f": charge},
		{"id": "push", "walk": [Vector2(x, G_OUT), Vector2(x, G_IN)], "lh": grip.lh, "rh": grip.rh, "lean": 0.8},
		{"id": "lock", "w": 0.9, "f": func(S, st, u): crew(S, x, G_IN, N, st, p_hands(3.4, -2.2, 6.4 - 4.0 * ss(0.2, 0.9, u), 3.4, 2.2, 6.4 - 4.0 * ss(0.2, 0.9, u), 0.0, 0.5))},
		{"id": "run", "w": 3.6, "f": func(S, st, u): crew(S, x, G_IN, PI * 0.25 if u < 0.85 else N, st, p_hands(2.6, -1.0, 3.6 + 0.4 * sin(TAU * 4.0 * u), 2.6, 1.0, 3.6, 0.0, 0.1, "tablet"))},
		{"id": "unlock", "w": 0.9, "f": func(S, st, u): crew(S, x, G_IN, N, st, p_hands(3.4, -2.2, 2.4 + 4.0 * ss(0.1, 0.8, u), 3.4, 2.2, 2.4 + 4.0 * ss(0.1, 0.8, u), 0.0, 0.5))},
		{"id": "pull", "back": true, "walk": [Vector2(x, G_IN), Vector2(x, G_OUT)], "lh": grip.lh, "rh": grip.rh, "lean": -0.4},
	]


## Bowl y, powder level, lock and run for the machine.
static func bowl() -> Dictionary:
	if not posted(2):
		return {"y": GRAN.y, "lvl": 0.0, "lock": 1.0, "run": false}
	var st := s_granulator()
	var y := lerpf(G_OUT, G_IN, prog(st, "push") - prog(st, "pull")) - 0.5
	var r := prog(st, "run")
	return {"y": y, "lvl": ss(0.1, 1.0, prog(st, "charge")) * (1.0 - ss(0.1, 0.9, r)), "lock": ss(0.2, 0.9, prog(st, "lock")) - ss(0.1, 0.8, prog(st, "unlock")), "run": r > 0.0 and r < 1.0}


# ------------------------------------------------------------------ 4 press operator
static func s_press() -> Array:
	var stair := func(p: Vector2) -> float: return clampf((PRESS.y + 0.66 - p.y) / 0.4, 0.0, 1.0)
	return [
		{"id": "pick", "w": 0.9, "f": func(S, st, u): crew(S, P_BIN.x, P_BIN.y, PI, st, p_hands(3.6 - 1.0 * u, -1.6, 0.8 + 1.8 * u, 3.6 - 1.0 * u, 1.6, 0.8 + 1.8 * u, 0.2 * (1.0 - u), 0.8 * (1.0 - u)))},
		{"id": "climb", "walk": [P_BIN, P_TOP], "lh": Vector3(2.4, 0.6, 2.6), "rh": Vector3(2.4, 3.0, 2.6), "zf": stair},
		{"id": "tip", "w": 2.2, "f": func(S, st, u):
			var k := sin(PI * u)
			crew(S, P_TOP.x, P_TOP.y, 0.0, st, p_hands(2.6 + 1.2 * k, -1.5, 2.6 + 5.0 * k, 2.6 + 1.2 * k, 1.5, 2.6 + 5.0 * k, 0.0, 0.6 * k), 1.0)},
		{"id": "down", "walk": [P_TOP, P_BIN], "lh": Vector3(2.4, -3.0, 1.0), "rh": Vector3(2.4, -0.6, 1.0), "zf": stair},
		{"id": "put", "w": 0.9, "f": func(S, st, u): crew(S, P_BIN.x, P_BIN.y, PI, st, p_hands(2.6 + 1.0 * u, -1.6, 2.6 - 1.8 * u, 2.6 + 1.0 * u, 1.6, 2.6 - 1.8 * u, 0.2 * u, 0.8 * u))},
		{"id": "go", "walk": [P_BIN, P_TUB]},
		{"id": "sample", "w": 1.8, "f": func(S, st, u):
			var dn := sin(PI * minf(1.0, u * 1.2))
			crew(S, P_TUB.x, P_TUB.y, -PI * 0.25, st, p_hands(2.2, -1.6, 2.4, 3.8, 0.4, 3.6 - 1.8 * dn, 0.0, 0.3 + 0.6 * dn, "scoop", 1.0 if u > 0.45 else 0.0))},
		{"id": "log", "w": 1.6, "f": func(S, st, u): crew(S, P_TUB.x, P_TUB.y, PI * 0.25, st, p_hands(2.6, -1.0, 3.4 + 0.5 * sin(TAU * 3.0 * u), 2.6, 1.0, 3.4, 0.0, 0.2, "tablet"))},
		{"id": "home", "walk": [P_TUB, P_BIN]},
	]


## Press charging bin: blue band and rim, so it shows against the white suit.
static func pbin(pt: Dictionary, x: float, y: float, z: float) -> void:
	cz(pt, x, y, z, z + 0.58, 0.42, SS, 14)
	cz(pt, x, y, z + 0.18, z + 0.36, 0.44, PUMPB, 14)
	ringz(pt, x, y, z + 0.52, 0.46, PUMPB)


## The bin in the operator's hands: beside the body on the steps, tipped over the hopper with the powder running out.
static func press_carry(pt: Dictionary) -> void:
	var st := s_press()
	var a := prog(st, "pick")
	var b := prog(st, "climb")
	var c := prog(st, "tip")
	var d := prog(st, "down")
	var e := prog(st, "put")
	if e >= 1.0:
		return
	var stand := Vector3(P_BIN.x - 0.27, P_BIN.y, 0.8)
	var hold := Vector3(P_BIN.x + 0.10, P_BIN.y - 0.05, 0.8)
	var top := Vector3(P_TOP.x + 0.12, P_TOP.y, 1.95)
	if c > 0.0 and c < 1.0:
		var k := ss(0.0, 0.3, c) - ss(0.7, 1.0, c)
		var m := top + Vector3(0.03, 0.0, 0.75) * k
		var dir := Vector3(sin(k * 1.9) / 4.0, 0.0, cos(k * 1.9))
		cyh(pt, m, m + dir * 0.58, 0.42, SS, 14)
		cyh(pt, m + dir * 0.18, m + dir * 0.36, 0.44, PUMPB, 14)
		cyh(pt, m + dir * 0.5, m + dir * 0.58, 0.47, PUMPB, 14)
		if k > 0.7 and c < 0.68:
			var lip := m + dir * 0.6
			for i in 6:
				dot(pt, lip.x + 0.01 * (i % 3), lip.y + 0.02 * (i % 2), lip.z - 0.02 - 0.07 * fposmod(i + mq() * 90.0, 6.0) , POWDER)
		return
	var p := stand
	if d > 0.0:
		p = top.lerp(hold, d) if e <= 0.0 else hold.lerp(stand, e)
	elif b > 0.0:
		p = hold.lerp(top, b)
	else:
		p = stand.lerp(hold, ss(0.2, 1.0, a))
	if e > 0.0 or b <= 0.0:   # swung round the front of the body, not through it
		p.y += 0.12 * sin(PI * (ss(0.2, 1.0, a) if b <= 0.0 else e))
	pbin(pt, p.x, p.y, p.z)
	if c <= 0.0:   # still full, exactly as it stood under the spout
		cz(pt, p.x, p.y, p.z + 0.67, p.z + 0.755, 0.36, POWDER, 12, 0.12)


## The press operator's charging bin on its stand under the powder spout: fills while the operator is at the tub.
static func press_bin(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var x := P_BIN.x - 0.27
	var y := P_BIN.y
	for d in [Vector2(-0.14, -0.12), Vector2(0.11, -0.12), Vector2(-0.14, 0.09), Vector2(0.11, 0.09)]:
		bx(pt, x + d.x, x + d.x + 0.03, y + d.y, y + d.y + 0.03, 0.0, 0.72, SS_D)
	bx(pt, x - 0.16, x + 0.16, y - 0.14, y + 0.14, 0.72, 0.8, SS)
	bx(pt, x - 0.21, x - 0.17, y - 0.02, y + 0.02, 0.0, 2.5, SS_D)
	bx(pt, x - 0.21, x + 0.02, y - 0.02, y + 0.02, 2.4, 2.5, SS_D)
	cz(pt, x, y, 1.75, 2.0, 0.12, SS, 10, 0.4)
	cz(pt, x, y, 2.0, 2.45, 0.4, SS, 12)
	var there := true
	var lvl := 1.0
	var filling := false
	if posted(3):
		var st := s_press()
		there = prog(st, "put") >= 1.0
		lvl = prog(st, "home") * 0.35 + prog(st, "sample") * 0.35 + prog(st, "log") * 0.3
		filling = there and lvl < 0.99
	if LSTATE == "input":
		lvl = 0.0
	if there:
		pbin(pt, x, y, 0.8)
		if lvl > 0.02:
			cz(pt, x, y, 1.47, 1.475 + 0.08 * lvl, 0.36 * (0.4 + 0.6 * lvl), POWDER, 12, 0.12)
	if posted(3):
		press_carry(pt)
	if filling:
		for i in 5:
			dot(pt, x + 0.012 * (i % 2), y, 1.5 + 0.06 * i, POWDER)


# ------------------------------------------------------------------ 5 packer
static func s_packer() -> Array:
	var out: Array = []
	for i in 2:
		out += [
			{"id": "take%d" % i, "w": 1.3, "f": func(S, st, u): crew(S, K_TAKE.x, K_TAKE.y, N, st, p_hands(3.6 - 1.0 * ss(0.5, 1.0, u), -1.7, 2.6, 3.6 - 1.0 * ss(0.5, 1.0, u), 1.7, 2.6, 0.0, 0.7 * (1.0 - ss(0.5, 1.0, u)), "mcarton" if u > 0.5 else ""))},
			{"id": "carry%d" % i, "walk": [K_TAKE, K_PUT], "prop": "mcarton"},
			{"id": "set%d" % i, "w": 1.1, "f": func(S, st, u): crew(S, K_PUT.x, K_PUT.y, PI * 0.5, st, p_hands(2.6 + 1.0 * u, -1.7, 2.6 - 1.6 * u, 2.6 + 1.0 * u, 1.7, 2.6 - 1.6 * u, 0.2 * u, 0.7 * u, "mcarton"))},
			{"id": "seal%d" % i, "w": 1.5, "f": func(S, st, u): crew(S, K_PUT.x, K_PUT.y, PI * 0.5, st, p_hands(3.4, -1.8 + 3.0 * ss(0.1, 0.9, u), 2.2, 3.4, 1.8, 1.6, 0.1, 0.7))},
			{"id": "back%d" % i, "walk": [K_PUT, K_TAKE]},
		]
	return out


## White carton with the green cross in the packer's arms.
static func packer_play(S: Array) -> void:
	var steps := s_packer()
	play(S, PACKC, steps)
	for i in 2:   # the carton in the arms, drawn in the round so the cross shows
		var a := prog(steps, "take%d" % i)
		var b := prog(steps, "carry%d" % i)
		var c := prog(steps, "set%d" % i)
		if a > 0.5 and c < 1.0:
			var p := K_TAKE.lerp(K_PUT, b)
			var dy := -0.11 if b <= 0.0 else 0.11
			var z := 1.0 if b <= 0.0 else lerpf(1.0, 0.86, c)
			dy += (-0.06 * (1.0 - ss(0.5, 1.0, a)) if b <= 0.0 else 0.09 * c)
			carton(M.part(S, 1), p.x - 0.12, p.y + dy - 0.1, z, 0.24, 0.2, 0.55)


static func belt_state() -> Dictionary:
	if not posted(4):
		return {"adv": 0.0, "end": true}
	var st := s_packer()
	var tm := times(st)
	var t := fposmod(WPH, 1.0) * WS
	for i in 2:
		var j := i * 5
		var lift := float(tm[j][0]) + float(tm[j][1]) * 0.5
		if t >= float(tm[j][0]) and t < lift:
			return {"adv": 0.0, "end": true}
		var nxt := float(tm[j + 4][0]) + float(tm[j + 4][1])
		if t >= lift and t < nxt:
			var u := ss(lift + 0.6, lift + 3.2, t)
			return {"adv": u if u < 1.0 else 0.0, "end": u >= 1.0}
	return {"adv": 0.0, "end": true}


## Roller conveyor from the packer into the wrapper, with the sealed cartons rolling away.
static func rollers(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var x0 := 19.24
	var x1 := 19.60
	var y0 := 10.02
	var y1 := 11.65
	for x in [x0, x1 - 0.03]:
		bx(pt, x, x + 0.03, y0, y1, 0.7, 0.86, SS_D)
	for i in 17:
		var y := lerpf(y0 + 0.03, y1 - 0.03, i / 16.0)
		cyh(pt, Vector3(x0 + 0.03, y, 0.8), Vector3(x1 - 0.03, y, 0.8), 0.06, SS.lightened(0.15) if i % 2 == 0 else SS, 6)
	for y in [y0 + 0.05, (y0 + y1) * 0.5, y1 - 0.4]:
		for x in [x0, x1 - 0.03]:
			bx(pt, x, x + 0.03, y, y + 0.03, 0.0, 0.7, SS_D)
	# the wrapper: a tunnel with a dark mouth and strip flaps
	cab(pt, x0 - 0.12, x1 + 0.12, y1 - 0.3, y1 + 0.5, 0.0, 2.1, CWHITE, 2)
	bx(pt, x0 - 0.14, x1 + 0.14, y1 - 0.32, y1 + 0.52, 2.1, 2.22, GREENX)
	cross(pt, Vector3(x1 + 0.123, y1 + 0.1, 1.35), "x", 0.42)
	if not posted(4):
		return
	var st := s_packer()
	var tm := times(st)
	for i in 2:
		var j := i * 5
		var put := float(tm[j + 2][0]) + float(tm[j + 2][1])
		var go2 := float(tm[j + 3][0]) + float(tm[j + 3][1])
		var t := fposmod(fposmod(WPH, 1.0) * WS - put, WS)   # since it was put down: the second one is still rolling when the loop starts again
		if t < go2 - put + 4.0:
			var y := K_PUT.y + 0.2 + 1.25 * clampf((t - (go2 - put)) / 4.0, 0.0, 1.0)
			carton(pt, K_PUT.x - 0.12, y, 0.87, 0.24, 0.2, 0.55)


# ------------------------------------------------------------------ 6 quality control
static func s_analyst() -> Array:
	return [
		{"id": "focus", "w": 3.4, "f": func(S, st, u): crew(S, Q_MIC.x, Q_MIC.y, N, st, p_hands(3.2, -1.3, 2.8 + 0.25 * sin(TAU * 3.0 * u), 3.2, 1.3, 3.0, 0.2, 1.1))},
		{"id": "slide", "w": 1.0, "f": func(S, st, u): crew(S, Q_MIC.x, Q_MIC.y, N, st, p_hands(2.4, -1.4, 2.6, 3.6 - 1.2 * u, 0.6, 3.0, 0.0, 0.5 * (1.0 - u), "bottle"))},
		{"id": "go", "walk": [Q_MIC, Q_ANA], "prop": "bottle", "lh": Vector3(0.6, -3.0, 0.8), "rh": Vector3(2.4, 1.6, 3.0)},
		{"id": "load", "w": 1.6, "f": func(S, st, u): crew(S, Q_ANA.x, Q_ANA.y, N, st, p_hands(2.4, -1.6, 2.6, 2.6 + 1.6 * sin(PI * u), 0.6, 3.4, 0.0, 0.6, "bottle"))},
		{"id": "type", "w": 3.4, "f": func(S, st, u): crew(S, Q_ANA.x, Q_ANA.y, N, st, p_hands(3.2, -1.1, 2.8 + 0.5 * sin(TAU * 6.0 * u), 3.2, 1.1, 2.8 - 0.5 * sin(TAU * 6.0 * u), 0.0, 0.4))},
		{"id": "back", "walk": [Q_ANA, Q_MIC]},
	]


## Everyone on the floor in the current state.
static func crew_all(S: Array) -> void:
	if not staffed():
		return
	if GAME:
		var loops: Array = []
		for s in [[SUIT, s_compounder], [SUIT, s_fermtech], [SUIT, s_granulator], [SUIT, s_press]]:
			loops.append(func(S2: Array) -> void: play(S2, s[0], (s[1] as Callable).call()))
		loops.append(packer_play)
		loops.append(func(S2: Array) -> void: play(S2, LABC, s_analyst()))
		var wait: Array = []
		for p in [[9.7, 2.3, SUIT, 0], [11.95, 3.2, SUIT, 1], [10.15, 9.75, SUIT, 0], [12.2, 9.6, SUIT, 1], [19.42, 9.7, PACKC, 0], [15.0, 13.12, LABC, 1]]:
			var po := p_hands(1.0, -2.6, 0.8, 1.0, 2.6, 0.8) if p[3] == 0 else p_hands(2.6, -1.0, 2.8, 2.6, 1.0, 2.8, 0.0, 0.2, "tablet")
			wait.append(func(S2: Array) -> void: crew(S2, p[0], p[1], PI * 0.25, p[2], po))
		game_crew(S, loops, wait)
		return
	match LSTATE:
		"work":
			play(S, SUIT, s_compounder())
			play(S, SUIT, s_fermtech())
			play(S, SUIT, s_granulator())
			play(S, SUIT, s_press())
			packer_play(S)
			play(S, LABC, s_analyst())
		"idle":   # store full: everyone waits at the finished pallets or the bench
			crew(S, 16.2, 10.9, 0.0, SUIT, p_hands(2.6, -1.0, 2.8, 2.6, 1.0, 2.8, 0.0, 0.2, "tablet"))
			crew(S, 9.3, 9.9, PI * 0.25, SUIT, p_hands(1.0, -2.6, 0.8, 1.0, 2.6, 0.8))
			crew(S, 9.7, 9.7, PI * 0.75, SUIT, p_hands(1.0, -2.6, 0.8, 2.4, 1.0, 4.5))
			crew(S, 19.42, 9.7, PI * 0.25, PACKC, p_hands(1.0, -2.6, 0.6, 1.0, 2.6, 0.6))
			crew(S, 15.0, 13.12, PI * 0.25, LABC, p_hands(1.6, -1.6, 1.8, 1.6, 1.6, 1.8))
			crew(S, 13.28, 9.48, PI * 0.25, SUIT, p_hands(1.0, -2.6, 0.8, 1.0, 2.6, 0.8))
		"input":   # the compounder and a technician stand at the bare racking
			crew(S, 7.9, 1.75, N, SUIT, p_hands(2.0, -1.0, 3.0, 2.2, 1.2, 7.6))
			crew(S, 8.45, 1.85, -PI * 0.75, SUIT, p_hands(2.6, -1.0, 3.2, 2.6, 1.0, 3.2, 0.0, 0.2, "tablet"))
			crew(S, 10.15, 9.75, PI * 0.25, SUIT, p_hands(1.0, -2.6, 0.8, 1.0, 2.6, 0.8))
			crew(S, 13.28, 9.48, PI * 0.25, SUIT, p_hands(1.0, -2.6, 0.8, 1.0, 2.6, 0.8))
			crew(S, 19.42, 9.7, PI * 0.25, PACKC, p_hands(1.0, -2.6, 0.6, 1.0, 2.6, 0.6))
			crew(S, 15.0, 13.12, PI * 0.25, LABC, p_hands(1.6, -1.6, 1.8, 1.6, 1.6, 1.8))
		"power":
			for p in [[9.9, 9.9], [12.9, 9.8], [15.0, 13.15], [19.0, 9.7]]:
				crew(S, p[0], p[1], PI * 0.25, SUIT if p[0] < 14.0 else LABC, p_hands(1.0, -2.6, 0.6, 2.6, 1.6, 3.4))
			crew(S, 11.95, 3.3, PI * 0.25, SUIT, p_hands(1.0, -2.6, 0.6, 2.6, 1.6, 3.4))
			crew(S, 9.7, 2.3, PI * 0.25, SUIT, p_hands(1.0, -2.6, 0.6, 1.0, 2.6, 0.6))
		"nocrew":
			pass
		_:   # damaged: two mend the burst line, two carry off, the rest stand clear in the aisle
			crew(S, 13.2, 3.85, -PI * 0.75, SUIT, p_hands(3.4, -1.0, 2.6, 3.4, 1.0, 2.6 + 0.5 * osc(3), 0.5, 1.0, "wheel", PH))
			crew(S, 12.6, 3.95, -PI * 0.25, SUIT, p_hands(3.0, -1.2, 0.4 + 0.5 * osc(3), 3.0, 1.2, 0.4, 0.8, 1.0))
			crew(S, 17.2, 10.1, N, SUIT, p_hands(3.2, -1.2, 3.0, 3.2, 1.2, 3.4 + 0.5 * osc(2), 0.1, 0.6))
			crew(S, 14.7, 13.15, 0.0, LABC, p_hands(1.0, -2.6, 0.6, 1.0, 2.6, 6.0))
			crew(S, 18.9, 9.9, PI, PACKC, p_hands(1.0, -2.6, 0.6, 2.6, 1.6, 5.0))
			crew(S, 9.9, 9.9, 0.0, SUIT, p_hands(1.0, -2.6, 0.6, 1.0, 2.6, 0.6))
