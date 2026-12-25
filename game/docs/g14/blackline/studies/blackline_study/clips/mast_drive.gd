extends RefCounted
## Driving: over broken concrete with each big wheel climbing on its own spring, then sideways with all four wheels turned, then round on the spot.
const R = preload("../rig.gd")
const C = preload("../mastodon.gd")
const V = preload("../mastmove.gd")
const LD = preload("life_drive.gd")      # lumps of concrete
const M = R.M
const LEN := 11.4
# lumps: x, y, half length, half width, height, turn. Left wheels run at y -2.5, right at +2.5
const ROCK := [[7.2, 2.50, 0.75, 0.62, 0.52, 0.06], [9.0, -2.45, 0.80, 0.70, 0.30, -0.05], [11.6, -2.55, 0.80, 0.60, 0.56, 0.05], [12.9, 2.45, 0.70, 0.70, 0.28, 0.08], [15.2, 2.55, 0.85, 0.60, 0.40, -0.06]]
const JUNK := [[8.3, 0.5, 0.20], [10.2, 1.2, 0.16], [10.9, -0.8, 0.24], [13.8, 0.7, 0.19], [6.2, -4.4, 0.28], [10.4, 4.6, 0.32], [14.1, -4.7, 0.26], [17.8, -1.0, 0.18], [16.6, 4.9, 0.24], [19.5, 1.5, 0.16]]
const SIDE := [4.55, 5.35, 7.05, 7.75]      # wheels turn for the slide, and back
const TURN := [7.95, 8.55, 10.75, 11.25]

static func info() -> Dictionary:
	return {"title": "Mastodon: rubble, sideways, turn on the spot", "len": LEN, "loop": false, "cw": 218, "ch": 154, "px": 0.5, "py": 0.60, "K": 8, "views": [315, 25]}
static func speed(t: float) -> float:
	return 4.3 * (1.0 - R.ss(6.75, 7.85, t)) - 0.6 * R.ss(4.3, 5.2, t) * (1.0 - R.ss(6.75, 7.85, t)) + 3.35 * R.ss(8.60, 9.15, t) * (1.0 - R.ss(10.05, 10.72, t))
static func way(t: float) -> Array:
	var a := 0.80 * R.ss(SIDE[0], SIDE[1], t) * (1.0 - R.ss(SIDE[2], SIDE[3], t))
	return [Vector3(cos(a), sin(a), 0), Vector3(0, 0, -0.285), R.ss(TURN[0], TURN[1], t) * (1.0 - R.ss(TURN[2], TURN[3], t))]
static func tab() -> Dictionary:
	return V.drive("drive", LEN, speed, way)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), t)
static func lift(x: float, y: float) -> float:      # a round wheel rolling up and over what lies under it
	var g := V.rough(x, y)
	for r: Array in ROCK:
		var dy := absf(y - float(r[1])) - float(r[3])
		var dx := maxf(0.0, absf(x - float(r[0])) - float(r[2]) * 0.92)
		if dy < 0.45 and dx < C.WR:
			g = maxf(g, (float(r[4]) + sqrt(C.WR * C.WR - dx * dx) - C.WR) * (1.0 - R.ss(0.0, 0.45, dy)))
	return g
static func load_(t: float) -> Array:
	return V.want(tab(), t, V.wheels(tab(), t, lift))
static func car(t: float) -> Dictionary:
	var a := V.base(tab(), "mdrive", load_, t, 6.6, 0.42, lift)
	var look: float = V.path([[0.0, 0.0], [0.8, 0.0], [2.2, 0.38], [4.0, -0.30], [5.4, 0.75], [7.6, 0.70], [8.7, 0.0], [10.6, -0.55], [LEN, 0.0]], t)
	a["tyaw"] = look
	a["elev"] = 0.05
	return a
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t)
	for i in ROCK.size():
		var r: Array = ROCK[i]
		var c := Vector3(float(r[0]) - g.x, float(r[1]) - g.y, 0)
		if c.length() > 14.0:
			continue
		var F := M.sub(T, c, r[5])
		LD.lump(S, F, r[2], r[3], r[4], i)
		for k in 6:
			var h := V.FX.hs(i, k + 20.0)
			var an := k * 1.05 + h
			LD.lump(S, M.sub(F, Vector3(cos(an) * (float(r[2]) + 0.24), sin(an) * (float(r[3]) + 0.20), 0), h * 6.0), 0.07 + 0.10 * h, 0.06 + 0.07 * h, 0.05 + 0.09 * h, i * 7 + k + 30)
		for k in 3:
			var a := Vector3(float(r[2]) - 0.02, -0.26 + 0.25 * k, float(r[4]) * 0.55)
			V.L.rod(M.part(S, 1), F, a, a + Vector3(0.24 + 0.05 * k, 0.07 * (k - 1), -0.06), 0.015, C.rp(Color8(96, 70, 54)), 5)
	for r: Array in JUNK:
		var c := Vector3(float(r[0]) - g.x, float(r[1]) - g.y, 0)
		if c.length() < 14.0:
			LD.lump(S, M.sub(T, c, float(r[0]) * 1.7), r[2], float(r[2]) * 0.7, float(r[2]) * 0.6, int(float(r[0]) * 10.0))
	C.mastodon(S, V.stand(T, tab(), t, g), car(t))
static func effects(S: Array, _T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t)
	for i in ROCK.size():      # grit where a wheel rides up
		for w: float in [C.FX, C.RX]:
			var r: Array = ROCK[i]
			var tt := 0.0
			while tt < 6.0 and V.place(tab(), tt).x + w < float(r[0]) - float(r[2]) - 0.7:
				tt += 0.02
			var g := ground(t)
			R.dust(S, Vector3(float(r[0]) - float(r[2]) - g.x, float(r[1]) - g.y, 0.2), t - tt - 0.05, 0.42, Vector3.ZERO, 0.9)
