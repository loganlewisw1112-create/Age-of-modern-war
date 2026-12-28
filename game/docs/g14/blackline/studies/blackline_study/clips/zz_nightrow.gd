extends RefCounted
## Nightlines unloading together. VSTAGE = row (four side by side), column (three nose to tail). Approved poses only.
const R = preload("../rig.gd")
const K = preload("../veh_kit.gd")
const U = preload("../support.gd")
const N = preload("../nightline.gd")
const Z = preload("zz_nightline.gd")
const P = preload("zz_support.gd")      # approved heavy and spotter stances
const KN = preload("crouch_fire.gd")    # approved kneeling fire stance
const M = R.M
const LEN := 1.0

static func info() -> Dictionary:
	return {"title": "Nightline row", "len": LEN, "loop": false, "cw": 40, "ch": 30, "py": 0.75}
static func squad(_t: float) -> Array:
	return []

## kinds: r = coming down the ramp or bay, w = walking with the rifle up, a = standing aim, k = kneeling aim. yaw 0 = straight back from the van.
static func man(S: Array, T: Dictionary, q: Array) -> void:
	var kind: String = q[0]
	var y: float = q[3]
	if kind == "r":
		R.build(S, T, Z.walker(q[1], q[2], 1.0 if q[4] > 0 else -1.0, y))
		return
	var p := {}
	if kind == "k":
		p = R.full(KN.pose([1.0, 1.32, 1.80][int(q[4])]))
		p.erase("pins")
	elif kind == "a":
		p = R.full(R.combat(q[4]))
	else:
		p = R.combat(0.0)
		if q[4] > 0:
			p["fl"] = Vector3(0.30, -0.12, 0.0)
			p["fr"] = Vector3(-0.34, 0.14, 0.05)
			p["frpitch"] = -0.35
		else:
			p["fl"] = Vector3(-0.32, -0.13, 0.05)
			p["flpitch"] = -0.35
			p["fr"] = Vector3(0.28, 0.13, 0)
			p["fryaw"] = 0.10
		p = R.sight(R.full(p), Vector3(1, 0, 0))
	p["root"] = K.at(Vector3(q[1], q[2], 0), PI + y)
	R.build(S, T, p)

static func heavy(S: Array, T: Dictionary, at: Vector3, yaw: float, big: bool) -> void:
	var p := P.carry() if big else P.cqb_walk()
	p["root"] = K.at(at, yaw)
	U.heavy(S, T, p, {})
static func spotter(S: Array, T: Dictionary, at: Vector3, yaw: float, kneel: bool) -> void:
	var p := {}
	if kneel:
		p = P.spot_kneel()
	else:
		p = R.sight(R.full(R.combat(0.0)), Vector3(1, 0, 0))
	p["root"] = K.at(at, yaw)
	U.spotter(S, T, p, {"plate": not kneel, "lens": 1.0 if kneel else 0.0, "radar": 1.0 if kneel else 0.0, "ryaw": -0.35})

## One van with its team, then the whole lot moved to its place in the row.
static func van(S: Array, T: Dictionary, at: Vector3, d: Dictionary) -> void:
	var n := S.size()
	N.nightline(S, T, {"door": 1.0, "ramp": 1.0, "gun": 1.0, "gyaw": d.get("gyaw", 2.8), "light": "off"})
	Z.seated(S, T, d.seated)
	if d.docked:
		Z.pair(S, T)
	Z.stores(S, T)
	for q: Array in d.men:
		man(S, T, q)
	if d.has("heavy"):
		heavy(S, T, d.heavy[0], d.heavy[1], d.heavy[2])
	if d.has("spotter"):
		spotter(S, T, d.spotter[0], d.spotter[1], d.spotter[2])
	R._move(S, n, S.size(), K.at(at, 0.0))
	var g := 9.0
	var who := ""
	var pl: Array = d.men.map(func(q): return Vector2(q[1], q[2]))
	for k in ["heavy", "spotter"]:
		if d.has(k):
			pl.append(Vector2(d[k][0].x, d[k][0].y))
	for i in pl.size():
		for j in i:
			if (pl[i] as Vector2).distance_to(pl[j]) < g:
				g = (pl[i] as Vector2).distance_to(pl[j])
				who = "%s %s" % [pl[i], pl[j]]
	print("INFO van at %s: %d seated, %d out, closest two %.2f m (%s)" % [at, d.seated.size(), d.men.size(), g, who])

const BACK := [
	{"docked": true, "seated": [0, 1, 4, 5, 6], "gyaw": 2.5, "men": [["r", -5.95, -0.36, 0.0, -1], ["r", -4.85, 0.32, 0.0, 1], ["r", -3.45, -0.10, 0.0, -1]]},
	{"docked": true, "seated": [0, 4], "gyaw": 3.3, "men": [["k", -9.9, -1.9, 0.0, 1], ["w", -9.3, 1.3, -0.25, 1], ["w", -8.0, -0.7, 0.10, -1], ["r", -6.75, 0.42, 0.0, 1], ["r", -5.55, -0.36, 0.0, -1], ["r", -4.3, 0.28, 0.0, 1]]},
	{"docked": false, "seated": [], "men": [["k", -11.7, -1.8, 0.05, 0], ["k", -12.0, 1.3, -0.05, 2], ["w", -10.4, -0.2, 0.0, 1], ["w", -9.7, 2.2, -0.2, -1], ["a", -9.0, -2.4, 0.15, 0.2], ["w", -8.1, 0.8, 0.0, 1], ["w", -7.1, -0.7, 0.1, -1], ["r", -5.4, 0.25, 0.0, 1]],
		"heavy": [Vector3(-0.55, -2.75, 0), PI, false], "spotter": [Vector3(-1.4, 2.75, 0), PI, false]},
	{"docked": false, "seated": [], "gyaw": 2.95, "men": [["k", -12.8, -2.1, 0.15, 1], ["k", -13.3, -0.75, 0.0, 0], ["k", -12.6, 2.6, -0.15, 2], ["a", -10.9, -2.8, 0.30, 0.25], ["a", -10.8, 2.8, -0.30, -0.25], ["w", -8.9, -1.7, 0.1, 1], ["w", -8.3, 1.4, -0.1, -1], ["r", -6.9, -0.2, 0.0, 1]],
		"heavy": [Vector3(-10.5, 0.75, 0), PI, true], "spotter": [Vector3(-10.3, -0.85, 0), PI, true]},
]
# in a column the squad peels off to both sides; yaw PI/2 = facing left (-y), -PI/2 = right
const H := PI / 2
const SIDE := [
	{"docked": true, "seated": [0, 4], "gyaw": 1.9, "men": [["r", -4.6, 0.28, 0.0, 1], ["r", -5.8, -0.34, 0.0, -1], ["w", -7.3, 0.5, -0.5, 1], ["w", -8.2, -1.0, 0.9, -1], ["k", -9.3, -3.0, H, 0], ["k", -8.6, 3.0, -H, 1]]},
	{"docked": false, "seated": [], "gyaw": -1.6, "men": [["r", -5.2, -0.2, 0.0, 1], ["w", -7.2, -0.9, 0.8, 1], ["w", -8.4, 1.4, -1.0, -1], ["a", -10.2, -2.2, H, 0.2], ["k", -9.0, -3.6, H, 2], ["k", -6.6, -3.5, H + 0.1, 0], ["k", -9.6, 3.3, -H, 0], ["a", -7.0, 3.1, -H, 0.0]],
		"heavy": [Vector3(0.3, -3.0, 0), -2.7, false], "spotter": [Vector3(-1.3, -3.3, 0), -2.4, false]},
	{"docked": false, "seated": [], "gyaw": -1.9, "men": [["k", -9.6, -3.7, H, 1], ["k", -7.4, -3.9, H, 0], ["k", -5.2, -3.8, H, 2], ["w", -7.0, -1.2, H, 1], ["k", 3.6, -3.8, H, 0], ["k", -8.4, 3.4, -H, 0], ["k", -5.4, 3.4, -H, 1], ["a", 3.0, 3.4, -H, 0.0]],
		"heavy": [Vector3(-0.6, -3.5, 0), -H, true], "spotter": [Vector3(1.3, -3.6, 0), -H, true]},
]

static func props(S: Array, T: Dictionary, _t: float) -> void:
	if K.env("VSTAGE") == "column":
		for i in 3:
			van(S, T, Vector3(18.0 * (1 - i), 0, 0), SIDE[[2, 1, 0][i]])
	else:
		for i in 4:
			van(S, T, Vector3(0, -9.75 + 6.5 * i, 0), BACK[[2, 0, 3, 1][i]])
