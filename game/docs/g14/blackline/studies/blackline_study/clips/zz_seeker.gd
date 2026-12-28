extends RefCounted
## Study: one seeker from the throw to the countdown. Bowled in on its edge, two bounces, rolls, brakes, tips over as the legs catch it, skitters,
## crouches, leaps, latches on a post and blinks faster. Copy state() for clips that need one. Use: python -I sheet.py zz_seeker n=16 k=14 views=side
const G = preload("../gear.gd")
const M = G.M
const R = preload("../rig.gd")
const LEN := 3.7
const T_LAND := 0.30
const T_TIP := 1.00     # stops turning, legs start to open
const T_UP := 1.34      # standing on six legs
const T_GO := 1.46
const T_STOP := 2.02
const T_LEAP := 2.26
const T_HIT := 2.54
const T_BEEP := 2.70
const V0 := 2.4
const X0 := -1.45
const POST := Vector3(1.28, 0.0, 0.0)
const POST_R := 0.075
const BITE := Vector3(-0.66, 0.75, 0)   # side of the post it goes for
const HIT := 0.78       # height of the bite

static func info() -> Dictionary: return {"title": "Seeker", "len": LEN, "loop": false, "cw": 35, "ch": 17, "px": 0.5, "py": 0.80}
static func squad(_t: float) -> Array: return []

static func dist(t: float) -> float:   # metres travelled on its edge: full speed to the first bounce, then the grip ring brakes it
	var a := minf(t, 0.45)
	var d := V0 * a
	if t > 0.45:
		var u := minf(t, T_TIP + 0.10) - 0.45
		var L := T_TIP + 0.10 - 0.45
		d += V0 * (u - u * u / (2.0 * L)) * 0.98
	return d

static func hop(t: float) -> float:   # height of its lowest point
	if t < T_LAND:
		return 0.62 + 0.40 * t - (0.62 + 0.40 * T_LAND) * pow(t / T_LAND, 2.0)
	if t < 0.46:
		return 0.085 * 4.0 * (t - T_LAND) / 0.16 * (1.0 - (t - T_LAND) / 0.16)
	if t < 0.54:
		return 0.018 * 4.0 * (t - 0.46) / 0.08 * (1.0 - (t - 0.46) / 0.08)
	return 0.0

static func edge(t: float) -> Vector3:
	return Vector3(X0 + dist(t), 0, hop(t))

static func spin(t: float) -> float:   # rolls without slipping, and stops with its legs level
	var q := dist(t) / G.TYRE
	var e := dist(T_TIP) / G.TYRE
	return minf(q, e) + (G.six(e) - e)

static func ride(t: float) -> Dictionary:   # the run: a quick S toward the post
	var a := Vector3(X0 + dist(9.0) , 0, 0)
	var b := Vector3(0.78, 0.0, 0)
	var w := clampf((t - T_GO) / (T_STOP - T_GO), 0.0, 1.0)
	var u := lerpf(w, smoothstep(0.0, 1.0, w), 0.55)
	var p := a.lerp(b, u) + Vector3(0, 0.055 * sin(TAU * u) * (1.0 - u * 0.4), 0)
	var yaw := 0.50 * cos(TAU * u) * smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.86, 1.0, u))
	return G.stand(p, Vector3(0, 0, 1), Vector3(cos(yaw), sin(yaw), 0), 0.050 + 0.0025 * sin(t * 120.0) * smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.9, 1.0, u)))

static func bite(u: float) -> Array:
	return G.latch(POST + BITE * POST_R + Vector3(0, 0, HIT), BITE, Vector3(0, 0, 1), u, G.post(POST, Vector3(0, 0, 1), POST_R))

static func coil(t: float) -> Dictionary:   # sinks back on its legs, nose up at the target
	var u := smoothstep(T_STOP + 0.04, T_STOP + 0.20, t)
	var it := ride(T_STOP + 0.2)
	it.p = (it.p as Vector3) + Vector3(-0.016, 0, -0.020) * u
	var a := 0.42 * u
	it.x = Vector3(cos(a), 0, sin(a))
	it.z = Vector3(-sin(a), 0, cos(a))
	return it

## Everything seeker() needs at time t: [item, options]
static func state(t: float) -> Array:
	if t < T_TIP:
		var lean := 0.10 * sin(t * 9.0) * smoothstep(0.2, 0.6, t)
		return [G.roll_item(edge(t), Vector3(1, 0, 0), 1.0, lean), {"spin": spin(t), "drive": 1.0, "eye": 0.0}]
	if t < T_GO:
		var u := clampf((t - T_TIP) / (T_UP - T_TIP), 0.0, 1.0)
		var fall := pow(clampf(u / 0.62, 0.0, 1.0), 1.8) * PI / 2            # tips over sideways, faster and faster
		var st := ride(0.0)
		var dip := 0.016 * sin(PI * clampf((u - 0.55) / 0.45, 0.0, 1.0))    # legs take the weight
		var h := lerpf(G.TYRE, 0.050, smoothstep(0.0, 0.62, u)) + 0.022 * sin(PI * clampf(u / 0.62, 0.0, 1.0)) - dip
		var lean := 0.10 * sin(T_TIP * 9.0) * (1.0 - smoothstep(0.0, 0.4, u))
		var up := Vector3(0, cos(fall), sin(fall)).rotated(Vector3(1, 0, 0), lean)
		var it := {"p": Vector3(X0 + dist(t), 0, h), "x": Vector3(1, 0, 0), "z": up}
		return [it, {"spin": spin(T_TIP), "open": smoothstep(0.04, 0.80, u), "feet": G.stance(st), "eye": smoothstep(0.55, 1.0, u), "drive": 1.0}]
	if t < T_STOP + 0.02:
		return [ride(t), {"open": 1.0, "feet": G.skitter(ride, t, 0.08), "look": 0.25 * sin((t - T_GO) * 14.0) * smoothstep(T_STOP, T_STOP - 0.15, t)}]
	var ground := G.stance(ride(T_STOP + 0.2))
	if t < T_LEAP:
		return [coil(t), {"open": 1.0, "feet": ground}]
	if t < T_HIT:
		var hit := bite(0.0)
		var l := G.leap(coil(T_LEAP), hit[0], (t - T_LEAP) / (T_HIT - T_LEAP), 0.16, ground, hit[1])
		return [l[0], {"open": 1.0, "feet": l[1]}]
	var k := bite((t - T_HIT) / 0.09)
	return [k[0], {"open": 1.0, "feet": k[1], "lit": G.beep(t - T_BEEP, LEN - T_BEEP)}]

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var s := state(t)
	var o: Dictionary = s[1]
	o["spin"] = float(o.get("spin", spin(T_TIP)))
	if o.has("feet"):   # the ring stopped on a multiple of 60 degrees, so leg i stands where toe i belongs
		o["spin"] = 0.0
	G.seeker(S, T, s[0], o)
	var c: Vector3 = s[0].p
	if t < T_LEAP + 0.12:
		G.shade(S, c, 0.075 if t < T_TIP else 0.105, 0.34 * clampf(1.0 - (c.z - 0.06) * 1.6, 0.2, 1.0))

static func props(S: Array, T: Dictionary, _t: float) -> void:
	M.cyl(M.part(S, 0), T, POST + Vector3(0, 0, 0.62), Vector3(0, 0, 1), POST_R, 0.62, 20, R.STEEL, {"edge": false})
	M.cyl(M.part(S, 0), T, POST + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.12, 0.03, 20, R.CONCRETE, {"edge": false})
