extends RefCounted
## Launch control of the war frigate, at the foot of the Gate, looking down the launch strip. Ship metres: x fore and aft (bow +), v out to port (y = -v), z up.
## Two levels in one tall room: the launch floor (tall windows through the strip's back wall, 14 hangar desks, 10 system desks, strip table) and the boss's deck above it (slanted glass over the spine).
## Scenes: "control" (cut open, seen from behind), "cboss" (behind the boss, during a launch), "croom" (from the strip table), "ctable", "cdesk", "cout" (from the strip), "cshut" (the same, shutters up); "cchk" for the collision check.
const BL = preload("belly.gd")
const G = BL.G
const BA = BL.BA
const H = BL.H
const M = BL.M
const F = BL.F
const I = BL.I
const K = BL.K
const B = BL.B
const A = BL.A
const VI = H.VI
const D = F.D
const UP := Vector3(0, 0, 1)
const N := Vector3(0, 1, 0)
const X := Vector3(1, 0, 0)
const L1 := 27.0      # launch floor and its two steps up
const L2 := 27.9
const L3 := 28.8
const BD := 38.9      # boss's deck
const W := 19.4       # half width of the room
const XB := -176.0    # back wall
const GRN := Color(0.32, 0.92, 0.52, 0.985)
const AMB := Color(1.0, 0.70, 0.22, 0.985)
const REDL := Color(1.0, 0.22, 0.14, 0.985)
const CYA := Color(0.45, 0.80, 1.0, 0.985)
const DIM := Color(0.16, 0.34, 0.48, 1.0)
const WHT := Color(0.86, 0.92, 0.98, 0.985)
const SCR := Color8(9, 16, 24)
static var T: Dictionary
static var MARK: Array = []
static var np := 0
static var CAR := B.ramp([[24, 31, 42], [38, 49, 65], [54, 69, 90], [71, 89, 113], [89, 109, 135], [124, 146, 172]])      # floor covering
static var CAS := B.ramp([[21, 27, 37], [34, 44, 58], [49, 62, 81], [65, 81, 104], [82, 101, 125], [116, 137, 162]])
static var DSK := B.ramp([[34, 37, 42], [58, 63, 70], [86, 93, 102], [114, 122, 132], [142, 151, 161], [188, 197, 206]])
static var DSD := B.ramp([[18, 20, 24], [32, 35, 41], [48, 53, 61], [66, 72, 82], [86, 94, 105], [122, 131, 143]])
static var SEAT := B.ramp([[15, 17, 20], [26, 29, 34], [39, 43, 50], [54, 59, 68], [72, 78, 88], [104, 112, 124]])

static func mark(n: String, S) -> void: MARK.append([n, S.size()])
static func q(x: float, v: float, z: float) -> Vector3: return Vector3(x, -v, z)
static func b(pt, x0: float, x1: float, v0: float, v1: float, z0: float, z1: float, rp: Array, c := 0.02) -> void: H.b(pt, x0, x1, v0, v1, z0, z1, rp, c)
static func rod(pt, a: Vector3, c: Vector3, r: float, rp: Array, n := 8) -> void: B.rod(pt, T, a, c, r, rp, n)
static func strip(pt, a: Vector3, c: Vector3, w: float, n: Vector3, col: Color) -> void: H.strip(pt, a, c, w, n, col)
static func poly(pt, p: Array, n: Vector3, col: Color, up := 0.012) -> void: M.dpoly(pt, T, p.map(func(a): return a + n * up), col, n)
static func shirt(c: Array) -> Array: return B.ramp([0.30, 0.52, 0.76, 1.0, 1.2, 1.5].map(func(k): return [int(minf(c[0] * k, 255)), int(minf(c[1] * k, 255)), int(minf(c[2] * k, 255))]))

# ------------------------------------------------------------ letters, drawn with short strokes
const LET := {"A": [[0, 0, 0, .7], [0, .7, .5, 1], [.5, 1, 1, .7], [1, .7, 1, 0], [0, .45, 1, .45]], "B": [[0, 0, 0, 1], [0, 1, .85, 1], [.85, 1, .85, .55], [0, .52, 1, .52], [1, .52, 1, 0], [0, 0, 1, 0]],
	"C": [[1, 1, 0, 1], [0, 1, 0, 0], [0, 0, 1, 0]], "D": [[0, 0, 0, 1], [0, 1, .7, 1], [.7, 1, 1, .7], [1, .7, 1, .3], [1, .3, .7, 0], [.7, 0, 0, 0]], "E": [[1, 1, 0, 1], [0, 1, 0, 0], [0, 0, 1, 0], [0, .5, .8, .5]],
	"F": [[1, 1, 0, 1], [0, 1, 0, 0], [0, .5, .8, .5]], "G": [[1, 1, 0, 1], [0, 1, 0, 0], [0, 0, 1, 0], [1, 0, 1, .5], [1, .5, .5, .5]], "H": [[0, 0, 0, 1], [1, 0, 1, 1], [0, .5, 1, .5]], "I": [[.5, 0, .5, 1]],
	"K": [[0, 0, 0, 1], [0, .45, 1, 1], [.25, .6, 1, 0]], "L": [[0, 1, 0, 0], [0, 0, 1, 0]], "M": [[0, 0, 0, 1], [0, 1, .5, .5], [.5, .5, 1, 1], [1, 1, 1, 0]], "N": [[0, 0, 0, 1], [0, 1, 1, 0], [1, 0, 1, 1]],
	"O": [[0, 0, 0, 1], [0, 1, 1, 1], [1, 1, 1, 0], [1, 0, 0, 0]], "P": [[0, 0, 0, 1], [0, 1, 1, 1], [1, 1, 1, .5], [1, .5, 0, .5]], "R": [[0, 0, 0, 1], [0, 1, 1, 1], [1, 1, 1, .5], [1, .5, 0, .5], [.4, .5, 1, 0]],
	"S": [[1, 1, 0, 1], [0, 1, 0, .5], [0, .5, 1, .5], [1, .5, 1, 0], [1, 0, 0, 0]], "T": [[0, 1, 1, 1], [.5, 1, .5, 0]], "U": [[0, 1, 0, 0], [0, 0, 1, 0], [1, 0, 1, 1]], "V": [[0, 1, .5, 0], [.5, 0, 1, 1]],
	"W": [[0, 1, .2, 0], [.2, 0, .5, .6], [.5, .6, .8, 0], [.8, 0, 1, 1]], "Y": [[0, 1, .5, .5], [1, 1, .5, .5], [.5, .5, .5, 0]], "0": [[0, 0, 0, 1], [0, 1, 1, 1], [1, 1, 1, 0], [1, 0, 0, 0]], "1": [[.5, 0, .5, 1], [.2, .8, .5, 1]], "2": [[0, 1, 1, 1], [1, 1, 1, .5], [1, .5, 0, .5], [0, .5, 0, 0], [0, 0, 1, 0]],
	"3": [[0, 1, 1, 1], [1, 1, 1, 0], [1, 0, 0, 0], [.2, .5, 1, .5]], "4": [[0, 1, 0, .5], [0, .5, 1, .5], [1, 1, 1, 0]], "5": [[1, 1, 0, 1], [0, 1, 0, .5], [0, .5, 1, .5], [1, .5, 1, 0], [1, 0, 0, 0]],
	"6": [[1, 1, 0, 1], [0, 1, 0, 0], [0, 0, 1, 0], [1, 0, 1, .5], [1, .5, 0, .5]], "7": [[0, 1, 1, 1], [1, 1, .4, 0]], "8": [[0, 0, 0, 1], [0, 1, 1, 1], [1, 1, 1, 0], [1, 0, 0, 0], [0, .5, 1, .5]], "9": [[0, .5, 1, .5], [0, .5, 0, 1], [0, 1, 1, 1], [1, 1, 1, 0], [1, 0, 0, 0]],
	"-": [[.1, .5, .9, .5]], ":": [[.5, .25, .5, .38], [.5, .65, .5, .78]]}
static func text(pt, tx: String, c: Vector3, u: Vector3, up: Vector3, h: float, col: Color, th := 0.15) -> void:      # c = middle of the line
	var n := up.cross(u).normalized()
	var wd := (tx.length() * 0.86 - 0.26) * h
	for i in tx.length():
		for k: Array in LET.get(tx[i], []):
			var o := c - u * wd * 0.5 + u * h * 0.86 * i - up * h * 0.5
			var a: Vector3 = o + u * h * 0.6 * k[0] + up * h * k[1]
			var e: Vector3 = o + u * h * 0.6 * k[2] + up * h * k[3]
			var d := (e - a).normalized() * h * th * 0.45
			strip(pt, a - d + n * 0.01, e + d + n * 0.01, h * th, n, col)

# ------------------------------------------------------------ screens. o = lower left corner, u = right, up = up, w x h metres
static func scr(pt, o: Vector3, u: Vector3, up: Vector3, w: float, h: float, kind: String, sd := 0) -> void:
	var n := up.cross(u).normalized()
	var P := func(a: float, c: float) -> Vector3: return o + u * w * a + up * h * c
	var ln := func(a: float, c: float, e: float, f: float, t: float, col: Color) -> void: strip(pt, P.call(a, c) + n * 0.008, P.call(e, f) + n * 0.008, t * h, n, col)
	poly(pt, [P.call(0, 0), P.call(1, 0), P.call(1, 1), P.call(0, 1)], n, SCR, 0.010)
	var g := RandomNumberGenerator.new()
	g.seed = 40 + sd * 13
	match kind:
		"pad":      # one hangar from above: dropship on its sliding floor, two lifts, checks down the right side
			for k: Array in [[.05, .10, .62, .10], [.62, .10, .62, .90], [.62, .90, .05, .90], [.05, .90, .05, .10]]: ln.call(k[0], k[1], k[2], k[3], .020, CYA)
			for k: Array in [[.12, .16, .55, .16], [.55, .16, .55, .64], [.55, .64, .12, .64], [.12, .64, .12, .16]]: ln.call(k[0], k[1], k[2], k[3], .014, DIM)
			poly(pt, [P.call(.16, .37), P.call(.24, .30), P.call(.44, .33), P.call(.52, .40), P.call(.44, .47), P.call(.24, .50), P.call(.16, .43)], n, WHT, 0.020)
			for e: float in [.24, .56]: for a: float in [.21, .39]: poly(pt, [P.call(a, e - .05), P.call(a + .08, e - .05), P.call(a + .08, e + .05), P.call(a, e + .05)], n, CYA, 0.020)
			for a: float in [.20, .38]: ln.call(a, .77, a + .12, .77, .13, GRN if sd % 5 else AMB)
			for k in 7:
				ln.call(.68, .86 - k * .12, .72, .86 - k * .12, .06, AMB if (k == 4 and sd % 4 == 1) else GRN)
				ln.call(.76, .86 - k * .12, .76 + g.randf_range(.10, .19), .86 - k * .12, .035, CYA)
		"list":
			ln.call(.05, .90, .55, .90, .06, WHT)
			for k in 7:
				ln.call(.05, .77 - k * .11, .05 + g.randf_range(.25, .50), .77 - k * .11, .04, CYA)
				ln.call(.66, .77 - k * .11, .66 + g.randf_range(.06, .16), .77 - k * .11, .04, CYA)
				ln.call(.90, .77 - k * .11, .95, .77 - k * .11, .06, AMB if g.randf() < .10 else GRN)
		"graph":
			for k in 4: ln.call(.06, .16 + k * .22, .94, .16 + k * .22, .008, DIM)
			for c in 2:
				var y := g.randf_range(.3, .6)
				for k in 9:
					var y1 := clampf(y + g.randf_range(-.12, .16), .12, .88)
					ln.call(.06 + k * .098, y, .06 + (k + 1) * .098, y1, .025, [GRN, CYA][c])
					y = y1
		"cam":      # camera picture: dropship seen from behind in its lit hangar
			poly(pt, [P.call(.02, .03), P.call(.98, .03), P.call(.78, .34), P.call(.22, .34)], n, Color8(58, 66, 76), 0.016)
			poly(pt, [P.call(.22, .34), P.call(.78, .34), P.call(.78, .84), P.call(.22, .84)], n, Color8(34, 40, 49), 0.016)
			ln.call(.26, .78, .74, .78, .04, WHT)
			poly(pt, [P.call(.30, .30), P.call(.70, .30), P.call(.74, .42), P.call(.60, .58), P.call(.40, .58), P.call(.26, .42)], n, Color8(12, 13, 16), 0.022)
			for a: float in [.33, .63]: ln.call(a, .40, a + .05, .40, .03, REDL)
			ln.call(.42, .27, .58, .27, .10, Color8(150, 34, 26))
		"radar":
			for r: float in [.16, .30, .44]:
				for k in 20:
					var a := TAU * k / 20.0
					var e := TAU * (k + 1) / 20.0
					var s := h / w
					ln.call(.5 + cos(a) * r * s, .5 + sin(a) * r, .5 + cos(e) * r * s, .5 + sin(e) * r, .010, DIM if r < .4 else CYA)
			ln.call(.5, .06, .5, .94, .008, DIM)
			ln.call(.5 - .44 * h / w, .5, .5 + .44 * h / w, .5, .008, DIM)
			ln.call(.5, .43, .5, .57, .05, WHT)
			for k in 7:
				var a := g.randf_range(0, TAU)
				var r := g.randf_range(.12, .42)
				var c := Vector2(.5 + cos(a) * r * h / w, .5 + sin(a) * r)
				ln.call(c.x - .012, c.y, c.x + .012, c.y, .04, GRN if k else AMB)
				ln.call(c.x, c.y, c.x + cos(a) * .04, c.y + sin(a) * .07, .010, GRN)
		"bot":      # one Blackline, front view, with its five checks
			var J := [[.25, .92, .25, .80], [.25, .74, .25, .44], [.16, .72, .34, .72], [.16, .72, .13, .42], [.34, .72, .37, .42], [.21, .42, .18, .08], [.29, .42, .32, .08]]
			for k in J.size(): ln.call(J[k][0], J[k][1], J[k][2], J[k][3], [.10, .12, .05, .045, .045, .055, .055][k], WHT if k != 4 or sd % 3 else AMB)
			for k in 5:
				ln.call(.52, .84 - k * .16, .56, .84 - k * .16, .07, GRN if k != sd % 7 else AMB)
				ln.call(.62, .84 - k * .16, .62 + g.randf_range(.10, .28), .84 - k * .16, .04, CYA)
		"helm":      # the way ahead: planet's edge, flight path ring, speed and height bars
			for k in 12:
				var a := -.5 + k / 11.0
				if k < 11: ln.call(.5 + a * .8, .34 - a * a * .5, .5 + (a + .091) * .8, .34 - (a + .091) * (a + .091) * .5, .030, CYA)
			for k in 16: ln.call(.52 + cos(TAU * k / 16.0) * .12 * h / w, .62 + sin(TAU * k / 16.0) * .12, .52 + cos(TAU * (k + 1) / 16.0) * .12 * h / w, .62 + sin(TAU * (k + 1) / 16.0) * .12, .022, GRN)
			ln.call(.40, .62, .46, .62, .022, GRN)
			ln.call(.58, .62, .64, .62, .022, GRN)
			for k in 9:
				ln.call(.05, .14 + k * .09, .10 if k % 2 else .13, .14 + k * .09, .016, WHT)
				ln.call(.95, .14 + k * .09, .90 if k % 2 else .87, .14 + k * .09, .016, WHT)
			ln.call(.13, .50, .19, .50, .07, AMB)
			ln.call(.81, .41, .87, .41, .07, AMB)
		"ship":      # the ship from above, in sections: green sound, yellow being repaired
			var Q := [[.05, .30], [.12, .38], [.62, .38], [.74, .26], [.95, .22]]
			for s: float in [1.0, -1.0]:
				for k in 4: ln.call(Q[k][0], .52 + s * Q[k][1], Q[k + 1][0], .52 + s * Q[k + 1][1] , .022, WHT)
				for k in 6: poly(pt, [P.call(.14 + k * .10, .52 + s * .11), P.call(.225 + k * .10, .52 + s * .11), P.call(.225 + k * .10, .52 + s * .31), P.call(.14 + k * .10, .52 + s * .31)], n, (AMB if (k + sd + int(s)) % 9 == 0 else Color(0.20, 0.62, 0.36, 0.99)), 0.016)
			ln.call(.05, .22, .05, .82, .022, WHT)
			ln.call(.14, .52, .78, .52, .09, CYA)
		"tac":      # the fight: planet below, our ship in the middle, enemy in red
			for k in 14: ln.call(k / 14.0, .20 - pow(k / 14.0 - .5, 2.0) * .5, (k + 1) / 14.0, .20 - pow((k + 1) / 14.0 - .5, 2.0) * .5, .018, CYA)
			for r: float in [.20, .36]:
				for k in 18: if k % 2: ln.call(.40 + cos(TAU * k / 18.0) * r * h / w, .54 + sin(TAU * k / 18.0) * r, .40 + cos(TAU * (k + 1) / 18.0) * r * h / w, .54 + sin(TAU * (k + 1) / 18.0) * r, .010, DIM)
			poly(pt, [P.call(.40 - .07 * h / w, .50), P.call(.40 + .09 * h / w, .54), P.call(.40 - .07 * h / w, .58)], n, WHT, 0.02)
			for k in 5:
				var c := Vector2(.66 + g.randf_range(0, .26), .36 + k * .12)
				poly(pt, [P.call(c.x + .05 * h / w, c.y - .035), P.call(c.x - .05 * h / w, c.y), P.call(c.x + .05 * h / w, c.y + .035)], n, REDL, 0.02)
				if k % 2 == 0: ln.call(.40 + .10 * h / w, .54, c.x - .06 * h / w, c.y, .008, AMB)
			for k in 4: ln.call(.06, .88 - k * .08, .06 + g.randf_range(.08, .16), .88 - k * .08, .03, GRN if k else WHT)
		"land":      # landing ground: height lines, the landing spot and the way out
			for r in 4:
				for k in 16:
					var a := TAU * k / 16.0
					var e := TAU * (k + 1) / 16.0
					var R := func(t: float) -> float: return (.10 + r * .085) * (1.0 + .28 * sin(t * 2.0 + sd) + .14 * sin(t * 3.0 + r * .4))
					ln.call(.36 + cos(a) * R.call(a) * 1.3 * h / w, .55 + sin(a) * R.call(a), .36 + cos(e) * R.call(e) * 1.3 * h / w, .55 + sin(e) * R.call(e), .012, Color(0.30, 0.70, 0.52, 1.0))
			for k in 4: ln.call([.70, .84, .84, .70][k], [.22, .22, .42, .42][k], [.84, .84, .70, .70][k], [.22, .42, .42, .22][k], .022, GRN)
			for k in 3: ln.call(.70 - k * .09, .36 + k * .05, .635 - k * .09, .395 + k * .05, .035, AMB)
			for k in 3: ln.call(.24 + k * .06, .60, .27 + k * .06, .60, .07, REDL)
		"strip": plan(pt, o + u * w * .04 + up * h * .10, u, up, w * .92, h * .80, [0, 0, 0, 1, 1, 2, 2], false)
static func plan(pt, o: Vector3, u: Vector3, up: Vector3, w: float, h: float, st: Array, big := true) -> void:      # the strip from above, stern at the left: 7 hangars a side and the heavy pad. st: 0 gone, 1 ready, 2 loading
	var n := up.cross(u).normalized()
	var P := func(a: float, c: float) -> Vector3: return o + u * w * a + up * h * c
	var hw := 0.012 * h if big else 0.02 * h
	for k in 7:
		var i := 6 - k      # hangar pair 0 is at the bow
		var a := 0.135 + k * 0.124
		for s in 2:
			var c0 := 0.62 if s == 0 else 0.02      # port on top
			var col: Color = [CYA, GRN, AMB][st[i]]
			var R := [P.call(a, c0), P.call(a + .108, c0), P.call(a + .108, c0 + .36), P.call(a, c0 + .36)]
			for j in 4: strip(pt, R[j] + n * 0.01, R[(j + 1) % 4] + n * 0.01, hw * 2.0, n, col)
			if big: text(pt, "%02d" % ((i + 1) * 2 - (1 if s == 0 else 0)), P.call(a + .030, c0 + .27), u, up, h * 0.13, WHT)
			var y := c0 + (.12 if big else .18)
			if st[i] == 0: strip(pt, P.call(a + .02, y) + n * 0.01, P.call(a + .088, y) + n * 0.01, h * 0.02, n, DIM)
			else: poly(pt, [P.call(a + .012, y), P.call(a + .035, y - .07), P.call(a + .080, y - .05), P.call(a + .096, y), P.call(a + .080, y + .05), P.call(a + .035, y + .07)], n, col, 0.022)
	strip(pt, P.call(.135, .5) + n * 0.01, P.call(.99, .5) + n * 0.01, h * 0.05, n, DIM)
	var Q := [P.call(.01, .26), P.call(.115, .26), P.call(.115, .74), P.call(.01, .74)]
	for j in 4: strip(pt, Q[j] + n * 0.01, Q[(j + 1) % 4] + n * 0.01, hw * 2.0, n, AMB)

# ------------------------------------------------------------ people: soft cap or bare head, headset with microphone
static func pose(k: String) -> Dictionary:
	match k:
		"type": return {"pel": Vector3(0, 0, 0.545), "cpitch": -0.06, "hpitch": -0.06, "fl": Vector3(0.44, -0.13, 0), "fr": Vector3(0.38, 0.13, 0), "rh": BA.hd(0.45, 0.14, 0.83), "lh": BA.hd(0.45, -0.14, 0.83)}
		"look": return {"pel": Vector3(0, 0, 0.545), "hpitch": 0.12, "hyaw": 0.12, "fl": Vector3(0.44, -0.13, 0), "fr": Vector3(0.38, 0.13, 0), "rh": BA.hd(0.45, 0.20, 0.83), "lh": BA.hd(0.10, -0.24, 0.72)}
		"mic": return {"pel": Vector3(0, 0, 0.545), "hyaw": -0.2, "fl": Vector3(0.44, -0.13, 0), "fr": Vector3(0.36, 0.13, 0), "rh": BA.hd(0.45, 0.16, 0.83), "lh": BA.hd(0.13, -0.15, 1.17, Vector3(0, 0.5, 1), Vector3(-1, 0, 0))}
		"lever": return {"pel": Vector3(0, 0, 0.545), "cpitch": -0.12, "fl": Vector3(0.44, -0.13, 0), "fr": Vector3(0.38, 0.13, 0), "rh": BA.hd(0.50, 0.36, 0.95, Vector3(1, 0, 0), Vector3(0, 0, 1), 1.0), "lh": BA.hd(0.45, -0.14, 0.83)}
		"boss": return {"pel": Vector3(0, 0, 0.545), "hpitch": -0.10, "fl": Vector3(0.44, -0.15, 0.12), "fr": Vector3(0.44, 0.15, 0.12), "rh": BA.hd(0.20, 0.32, 0.78), "lh": BA.hd(0.14, -0.14, 1.18, Vector3(0, 0.4, 1), Vector3(-1, 0, 0))}
		"arms": return {"pel": Vector3(0, 0, 0.545), "hpitch": -0.12, "hyaw": -0.10, "fl": Vector3(0.44, -0.15, 0.12), "fr": Vector3(0.44, 0.15, 0.12), "rh": BA.hd(0.20, 0.33, 0.79), "lh": BA.hd(0.20, -0.33, 0.79)}
		"table": return {"cpitch": -0.42, "hpitch": -0.20, "pel": Vector3(-0.06, 0, 0.87), "rh": BA.hd(0.58, 0.10, 1.09, Vector3(1, 0, -0.4)), "lh": BA.hd(0.36, -0.24, 0.98)}
		"lean": return {"cpitch": -0.25, "hpitch": -0.20, "pel": Vector3(-0.03, 0, 0.88), "rh": BA.hd(0.40, 0.24, 0.99), "lh": BA.hd(0.40, -0.24, 0.99)}
		"point": return {"rh": BA.hd(0.52, 0.22, 1.44, Vector3(1, 0, 0.05), Vector3(0, 0, 1), 0.2), "lh": BA.dn(-1.0)}
	return BA.pose(k)
static func op(S, x: float, v: float, z: float, yaw: float, k: String, col: Array, cap := false) -> void:
	np += 1
	mark("person %d %s" % [np, k], S)
	var o := pose(k)
	var root := VI.place(yaw, q(x, v, z))
	BA.off(S, root, o, col, shirt([40, 48, 62]) if cap else [], shirt([44, 52, 66]))
	var p := o.duplicate()
	p["rifle"] = false
	p["root"] = root
	var h: Dictionary = VI._frames(VI.bake(p), T).head
	var pt := M.part(S, 5)
	for s: float in [-1.0, 1.0]:
		B.bx(pt, h, -0.030, 0.034, s * 0.092 - 0.014, s * 0.092 + 0.014, 0.062, 0.136, SEAT, 0.008)
		for i in 5:
			var a := PI * 0.5 * i / 5.0
			var e := PI * 0.5 * (i + 1) / 5.0
			B.rod(pt, T, B.bp(h, Vector3(-0.005, s * 0.094 * cos(a), 0.125 + 0.140 * sin(a))), B.bp(h, Vector3(-0.005, s * 0.094 * cos(e), 0.125 + 0.140 * sin(e))), 0.009, SEAT, 5)
	B.rod(pt, T, B.bp(h, Vector3(0.02, -0.100, 0.075)), B.bp(h, Vector3(0.115, -0.035, 0.040)), 0.006, SEAT, 5)
	mark("things", S)

# ------------------------------------------------------------ furniture, built at the origin facing +x and then put in place
static func put(S, n0: int, x: float, v: float, z: float, yaw := 0.0) -> void: K.move(S, n0, Transform3D(Basis(UP, yaw), q(x, v, z)))
static func chair(S, x: float, v: float, z: float, yaw := 0.0) -> void:
	mark("chairs", S)
	var n0: int = S.size()
	var pt := M.part(S)
	for k in 5:
		var a := TAU * (k + 0.5) / 5.0
		rod(pt, Vector3(0, 0, 0.09), Vector3(cos(a) * 0.29, sin(a) * 0.29, 0.05), 0.022, I.STL, 6)
	rod(pt, Vector3(0, 0, 0.06), Vector3(0, 0, 0.40), 0.035, I.STL, 8)
	b(pt, -0.24, 0.24, -0.24, 0.24, 0.385, 0.445, SEAT, 0.03)
	b(pt, -0.33, -0.25, -0.22, 0.22, 0.56, 1.10, SEAT, 0.03)
	b(pt, -0.30, -0.25, -0.04, 0.04, 0.40, 0.60, I.STL, 0.01)
	put(S, n0, x, v, z, yaw)
static func throne(S, x: float, v: float, z: float, name: String) -> void:      # high chair on a post, name across the back, as in a carrier's tower
	mark("chairs", S)
	var n0: int = S.size()
	var pt := M.part(S)
	b(pt, -0.45, 0.45, -0.45, 0.45, 0.0, 0.08, I.DK, 0.03)
	rod(pt, Vector3(0, 0, 0.06), Vector3(0, 0, 0.72), 0.09, I.STL, 12)
	b(pt, -0.32, 0.32, -0.34, 0.34, 0.76, 0.895, SEAT, 0.04)
	b(pt, -0.42, -0.29, -0.34, 0.34, 0.92, 1.80, SEAT, 0.04)
	b(pt, -0.40, -0.31, -0.18, 0.18, 1.84, 2.06, SEAT, 0.03)
	for s: float in [-1.0, 1.0]:
		b(pt, -0.36, 0.22, s * 0.40 - 0.05, s * 0.40 + 0.05, 1.10, 1.17, SEAT, 0.02)
		b(pt, -0.30, -0.24, s * 0.40 - 0.03, s * 0.40 + 0.03, 0.80, 1.10, I.STL, 0.01)
	b(pt, 0.42, 0.62, -0.30, 0.30, 0.42, 0.46, I.STL, 0.01)      # foot rest
	rod(pt, Vector3(0.05, 0, 0.44), Vector3(0.45, 0, 0.44), 0.03, I.STL, 6)
	text(pt, name, Vector3(-0.42, 0, 1.50), Vector3(0, 1, 0), UP, 0.60 / (name.length() * 0.86), Color8(226, 196, 74), 0.17)
	put(S, n0, x, v, z)
static func console(S, x: float, v: float, z: float, yaw: float, no: String, kinds: Array, sd: int, lamp: Color, wide := 2.1, low := false) -> void:
	var n0: int = S.size()
	var pt := M.part(S)
	var h := wide * 0.5
	for s: float in [-1.0, 1.0]: b(pt, 0.50, 1.30, s * (h - 0.04) - 0.04, s * (h - 0.04) + 0.04, 0.0, 0.74, DSD, 0.02)
	b(pt, 1.05, 1.30, -h, h, 0.0, 0.74, DSD, 0.02)
	b(pt, 0.40, 1.30, -h, h, 0.74, 0.79, DSK, 0.015)
	b(pt, 0.37, 0.41, -h + 0.02, h - 0.02, 0.735, 0.795, SEAT, 0.01)
	var z1 := 1.18 if low else 1.34
	var nn := Vector3(-0.90, 0, 0.44).normalized()
	var A0 := Vector3(1.00, 0, 0.79)
	var A1 := Vector3(1.00 + (z1 - 0.79) * 0.49, 0, z1)
	K.fc(pt, T, [A0 + N * -h, A0 + N * h, A1 + N * h, A1 + N * -h], Vector3(3, 0, 0.5), DSD)      # hood: sloped front, flat top, upright back
	b(pt, A1.x, 1.36, -h, h, z1 - 0.04, z1, DSK, 0.01)
	K.fc(pt, T, [Vector3(1.36, -h, 0.74), Vector3(1.36, h, 0.74), Vector3(1.36, h, z1 - 0.02), Vector3(1.36, -h, z1 - 0.02)], Vector3(0, 0, 1), DSD)
	for s: float in [-1.0, 1.0]: K.fc(pt, T, [Vector3(A0.x, s * h, A0.z), Vector3(1.36, s * h, 0.74), Vector3(1.36, s * h, z1 - 0.01), Vector3(A1.x, s * h, z1 - 0.01)], Vector3(1.1, 0, 1.0), DSD)
	var u := Vector3(0, 1, 0)
	var up := (A1 - A0).normalized()
	var L := A0.distance_to(A1)
	var w := (wide - 0.12) / kinds.size()
	for k in kinds.size(): scr(pt, A0 + up * L * 0.07 + u * (-h + 0.06 + k * w + 0.02), u, up, w - 0.04, L * 0.86, kinds[k], sd * 3 + k)
	b(pt, 1.02, 1.16, -h + 0.05, h - 0.05, 0.79, 0.815, SEAT, 0.0)
	for k in int((wide - 0.3) / 0.075):      # buttons and lit keys
		var y := -h + 0.16 + k * 0.075
		var c: Color = [GRN, CYA, Color8(120, 128, 138), Color8(120, 128, 138), AMB][(k * 7 + sd) % 5]
		strip(pt, Vector3(0.885, y, 0.79), Vector3(0.885, y + 0.045, 0.79), 0.03, UP, c if k % 3 == 0 else Color8(118, 126, 136))
		if absf(y) > 0.36: strip(pt, Vector3(0.82, y, 0.79), Vector3(0.82, y + 0.045, 0.79), 0.03, UP, Color8(118, 126, 136))
	b(pt, 0.50, 0.68, -0.24, 0.24, 0.79, 0.805, SEAT, 0.005)      # keyboard
	for r in 3: strip(pt, Vector3(0.54 + r * 0.05, -0.21, 0.805), Vector3(0.54 + r * 0.05, 0.21, 0.805), 0.026, UP, Color8(92, 100, 112))
	if no != "":      # lit number on the hood and its state lamp; launch handle in its yellow guard at the right hand
		b(pt, 1.24, 1.30, -0.27, 0.27, z1, z1 + 0.27, SEAT, 0.01)
		text(pt, no, Vector3(1.24, 0, z1 + 0.135), u, UP, 0.18, WHT)
		text(pt, no, Vector3(1.30, 0, z1 + 0.135), -u, UP, 0.18, WHT)
		b(pt, 1.24, 1.30, -h + 0.08, -0.32, z1, z1 + 0.06, SEAT, 0.01)
		b(pt, 1.24, 1.30, 0.32, h - 0.08, z1, z1 + 0.06, SEAT, 0.01)
		for s: float in [-1.0, 1.0]: strip(pt, Vector3(1.238, s * 0.34, z1 + 0.03), Vector3(1.238, s * (h - 0.10), z1 + 0.03), 0.045, -X, lamp)
		handle(pt, Vector3(0.60, 0.42, 0.79))
	if sd % 3 == 0:      # mug
		rod(pt, Vector3(0.62, -h + 0.24, 0.79), Vector3(0.62, -h + 0.24, 0.89), 0.04, BA.CREAM, 10)
	if sd % 3 == 1: poly(pt, [Vector3(0.50, -h + 0.14, 0.79), Vector3(0.50, -h + 0.36, 0.79), Vector3(0.80, -h + 0.38, 0.79), Vector3(0.80, -h + 0.16, 0.79)], UP, Color8(214, 218, 220))
	put(S, n0, x, v, z, yaw)
static func handle(pt, c: Vector3, col := []) -> void:      # launch handle: slotted yellow box, red grip
	b(pt, c.x - 0.09, c.x + 0.15, -c.y - 0.055, -c.y + 0.055, c.z, c.z + 0.05, I.YEL, 0.01)
	strip(pt, c + Vector3(-0.06, 0, 0.05), c + Vector3(0.12, 0, 0.05), 0.022, UP, Color8(16, 17, 20))
	rod(pt, c + Vector3(0.0, 0, 0.04), c + Vector3(-0.02, 0, 0.13), 0.012, I.STL, 6)
	rod(pt, c + Vector3(-0.02, -0.045, 0.14), c + Vector3(-0.02, 0.045, 0.14), 0.020, BA.RED, 8)

# ------------------------------------------------------------ the room itself
static func floors(S) -> void:
	mark("floor", S)
	var pt := M.part(S)
	for s: Array in [[-160.0, -153.6, L1], [-165.6, -160.0, L2], [XB, -165.6, L3]]:
		BA.slab(pt, s[0], s[1], -W, W, 26.2, s[2] - 0.012, H.WD)
		BA.tiles(pt, s[0], s[1], -W, W, s[2], 1.6, CAR, CAS, 2)
	for s: Array in [[-160.0, L1, L2], [-165.6, L2, L3]]:      # edges of the two steps, and stairs in the aisles
		for v: float in [-18.4, 0.0, 18.4]:
			for k in 4: b(pt, s[0], s[0] + 1.12 - k * 0.28, v - 0.85, v + 0.85, s[1], s[1] + 0.225 * (k + 1) - 0.001, H.DKP, 0.01)
			for k in 4: strip(pt, q(s[0] + 1.07 - k * 0.28, v - 0.8, s[1] + 0.225 * (k + 1)), q(s[0] + 1.07 - k * 0.28, v + 0.8, s[1] + 0.225 * (k + 1)), 0.05, UP, F.HAZ)
		for e: Array in [[-17.5, -0.95], [0.95, 17.5]]:
			b(pt, s[0], s[0] + 0.05, e[0], e[1], s[1], s[2], H.WL, 0.01)
			strip(pt, q(s[0] + 0.05, e[0] + 0.1, s[2] - 0.12), q(s[0] + 0.05, e[1] - 0.1, s[2] - 0.12), 0.06, X, CYA)
			H.rail(pt, q(s[0] + 0.02, e[0], s[2]), q(s[0] + 0.02, e[1], s[2]), 0.95)
static func glass(pt, p: Array, n: Vector3) -> void:      # faint tint and two reflections
	poly(pt, p, n, Color(0.55, 0.78, 0.95, 0.07), 0.0)
	for k: Array in [[0.16, 0.24], [0.30, 0.33]]:
		poly(pt, [p[0].lerp(p[1], k[0]), p[0].lerp(p[1], k[1]), p[3].lerp(p[2], k[1] + 0.22), p[3].lerp(p[2], k[0] + 0.22)], n, Color(0.80, 0.92, 1.0, 0.07), 0.0)
const GV := 17.6      # half width of the lower windows
const GZ0 := 28.5
const GZ1 := 35.0
static func front(S, shut := 0.0) -> void:      # wall between the launch floor and the strip, eight tall panes leaning out at the top
	mark("front", S)
	var pt := M.part(S)
	b(pt, -153.5, -152.1, -W, W, 26.2, GZ0, H.WL, 0.0)
	b(pt, -153.5, -152.1, -W, W, GZ1, 36.0, H.WL, 0.0)
	for s: float in [-1.0, 1.0]: b(pt, -153.5, -152.1, minf(s * GV, s * W), maxf(s * GV, s * W), GZ0, GZ1, H.WL, 0.0)
	b(pt, -153.9, -153.5, -GV, GV, GZ0 - 0.16, GZ0, H.SHUT, 0.02)
	for k in 9:
		var v := -GV + k * GV * 0.25
		post(pt, q(-153.35, v, GZ0), q(-152.45, v, GZ1), 0.16, 0.13)
	post(pt, q(-153.35, -GV, GZ0 + 0.06), q(-153.35, GV, GZ0 + 0.06), 0.12, 0.10)
	post(pt, q(-152.45, -GV, GZ1 - 0.06), q(-152.45, GV, GZ1 - 0.06), 0.12, 0.10)
	var gp := M.part(S)
	var n := Vector3(-6.5, 0, 0.9).normalized()
	for k in 8:
		var v0 := -GV + k * GV * 0.25 + 0.14
		var v1 := v0 + GV * 0.25 - 0.28
		for s: float in [1.0, -1.0]: glass(gp, [q(-153.3, v0, GZ0 + 0.1), q(-153.3, v1, GZ0 + 0.1), q(-152.5, v1, GZ1 - 0.1), q(-152.5, v0, GZ1 - 0.1)], n * s)
	mark("shutters", S)
	shutters(S, shut)
static func post(pt, a: Vector3, c: Vector3, hx: float, hy: float) -> void:      # square bar from a to c
	var d := (c - a).normalized()
	var side := N if absf(d.y) < 0.5 else X
	F.blk(pt, T, a, side * hy, d.cross(side).normalized() * hx, c - a, H.WD, 1.0)
static func shutters(S, u: float) -> void:      # eight armoured plates in front of the glass; they wait below the windows and rise on rails
	var pt := M.part(S)
	for k in 9: b(pt, -151.95, -151.45, -GV + k * GV * 0.25 - 0.14, -GV + k * GV * 0.25 + 0.14, 20.8, 35.6, H.WD, 0.02)
	for k in 8:
		var v0 := -GV + k * GV * 0.25 + 0.16
		var v1 := v0 + GV * 0.25 - 0.32
		var z := lerpf(21.0, GZ0 - 0.2, clampf(u * 1.7 - absf(k - 3.5) * 0.2, 0.0, 1.0))
		b(pt, -151.92, -151.55, v0, v1, z, z + 6.95, F.N1, 0.06)
		for j in 3: b(pt, -151.56, -151.38, v0 + 0.3, v1 - 0.3, z + 0.9 + j * 2.2, z + 1.5 + j * 2.2, F.N2, 0.06)
		H.hazard(pt, q(-151.55, v0 + 0.1, z + 6.7), q(-151.55, v1 - 0.1, z + 6.7), 0.32, X)
const SX := [[-153.5, 39.5], [-153.5, 41.0], [-158.0, 45.0]]      # profile of the upper glass
const PW := 36.8 / 9.0
static func upper(S) -> void:      # slanted glass over the boss's deck and its frames
	mark("front", S)
	var pt := M.part(S)
	b(pt, -154.1, -153.3, -21.2, 21.2, 36.0, 39.5, H.WL, 0.0)
	b(pt, -154.5, -153.6, -W, W, 39.36, 39.5, H.SHUT, 0.02)
	for k in 10: H.panel(pt, q(-153.3, 21.1 - k * 4.22, 36.1), q(0, -4.14, 0), 3.25, X, 1 if k % 3 else 6)
	text(pt, "LAUNCH CONTROL", Vector3(-153.22, 0, 37.75), Vector3(0, -1, 0), UP, 1.7, Color8(206, 212, 218), 0.16)
	for k in 10:
		var v := -18.4 + k * PW
		post(pt, q(-153.6, v, 39.5), q(-153.6, v, 41.0), 0.17, 0.13)
		post(pt, q(-153.6, v, 41.0), q(-158.0, v, 44.9), 0.17, 0.13)
	for p: Array in [[-153.6, 41.0], [-155.8, 42.95], [-158.0, 44.9]]: post(pt, q(p[0], -18.4, p[1]), q(p[0], 18.4, p[1]), 0.13, 0.13)
	var gp := M.part(S)
	for k in 9:
		var v0 := -18.4 + k * PW + 0.12
		var v1 := v0 + PW - 0.24
		for s: float in [1.0, -1.0]:
			glass(gp, [q(-153.55, v0, 39.55), q(-153.55, v1, 39.55), q(-153.55, v1, 40.9), q(-153.55, v0, 40.9)], -X * s)
			glass(gp, [q(-153.7, v0, 41.1), q(-153.7, v1, 41.1), q(-157.9, v1, 44.8), q(-157.9, v0, 44.8)], Vector3(-0.66, 0, -0.75) * s)
static func roofshut(S, u: float, fine := true) -> void:      # nine pairs of plates over the slanted glass: they lie on the roof behind it and slide forward and down
	var pt := M.part(S)
	var n1 := Vector3(0.6644, 0, 0.7474)
	for k in 9:
		var v0 := -18.4 + k * PW + 0.10
		var v1 := v0 + PW - 0.20
		var at := func(d: float) -> Vector2:      # way along the track, metres from the foot of the upright glass
			if d < 1.5: return Vector2(-153.5, 39.5 + d)
			if d < 7.52: return Vector2(-153.5, 41.0).lerp(Vector2(-158.0, 45.0), (d - 1.5) / 6.02)
			return Vector2(-158.0 - (d - 7.52), 45.0)
		var sh := (1.0 - u) * 7.60
		for e: Array in [[0.02, 1.46], [1.56, 7.46]]:
			var a: Vector2 = at.call(e[0] + sh)
			var c: Vector2 = at.call(e[1] + sh)
			var n := Vector3(c.y - a.y, 0, -(c.x - a.x)).normalized()
			if n.x < 0.0 or n.z < 0.0: n = -n
			K.pl(pt, T, [q(a.x, v0, a.y) + n * 0.14, q(a.x, v1, a.y) + n * 0.14, q(c.x, v1, c.y) + n * 0.14, q(c.x, v0, c.y) + n * 0.14], n, 0.20, 0.05, F.N1, 0.0, false)
			if fine and e[1] > 3.0:
				var m := (c - a) / 6.0
				for j: float in [1.4, 3.4]: H.hazard(pt, q(a.x + m.x * j, v0 + 0.4, a.y + m.y * j) + n * 0.345, q(a.x + m.x * j, v1 - 0.4, a.y + m.y * j) + n * 0.345, 0.3, n) if j < 2.0 else strip(pt, q(a.x + m.x * j, v0 + 0.4, a.y + m.y * j) + n * 0.345, q(a.x + m.x * j, v1 - 0.4, a.y + m.y * j) + n * 0.345, 0.12, n, Color8(40, 44, 52))
	for k in 10: b(pt, -165.7, -158.0, -18.4 + k * PW - 0.09, -18.4 + k * PW + 0.09, 45.0, 45.42, H.WD, 0.02)
static func sidewall(S, s: float) -> void:      # panelled wall at the end of the room, with the stairs to the boss's deck
	mark("side wall", S)
	var pt := M.part(S)
	b(pt, XB, -153.5, minf(s * W, s * (W + 0.5)), maxf(s * W, s * (W + 0.5)), 26.2, 44.4, H.WD, 0.0)
	for i in 5:
		for j in 6: H.panel(pt, q(XB + 0.2 + i * 4.42, s * W, [27.1, 30.0, 32.9, 35.8, 39.0, 41.7][j]), Vector3(4.3, 0, 0), 2.6, Vector3(0, s, 0), 1 if (i * 3 + j) % 4 else 2)
static func stair(S, s: float) -> void:
	mark("stairs", S)
	var pt := M.part(S)
	var n := 50
	for k in n:
		var x := -174.6 + 12.6 * k / n
		var z := lerpf(L3, BD, float(k + 1) / n)
		b(pt, x, x + 0.27, minf(s * 17.65, s * 19.2), maxf(s * 17.65, s * 19.2), z - 0.05, z, H.DKP, 0.0)
		strip(pt, q(x + 0.03, s * 17.7, z), q(x + 0.03, s * 19.15, z), 0.05, UP, F.HAZ)
	for v: float in [17.6, 19.25]:
		F.blk(pt, T, q(-168.3, s * v, (L3 + BD) * 0.5 - 0.26), Vector3(0, 0.05, 0), Vector3(6.3, 0, (BD - L3) * 0.5), UP * 0.30, I.YEL, 1.0)
		for k in 8: rod(pt, q(-174.6 + k * 1.8, s * v, lerpf(L3, BD, k / 7.0)), q(-174.6 + k * 1.8, s * v, lerpf(L3, BD, k / 7.0) + 1.0), 0.024, I.YEL, 6)
		for h: float in [0.52, 1.0]: rod(pt, q(-174.6, s * v, L3 + h), q(-162.0, s * v, BD + h), 0.026, I.YEL, 6)
static func bossdeck(S) -> void:
	mark("boss deck", S)
	var pt := M.part(S)
	BA.slab(pt, -162.0, -154.1, -W, W, 38.45, BD - 0.012, H.WD)
	BA.tiles(pt, -162.0, -154.1, -W, W, BD, 1.6, CAR, CAS, 2)
	b(pt, -162.12, -162.0, -W, W, 38.3, BD + 0.10, I.YEL, 0.02)
	H.rail(pt, q(-161.95, -17.4, BD), q(-161.95, 17.4, BD))
	for v: float in [-16.0, -11.0, -5.5, 0.0, 5.5, 11.0, 16.0]:      # beams and lamps under the deck
		b(pt, -161.8, -154.3, v - 0.12, v + 0.12, 38.1, 38.45, H.WL, 0.02)
	for v: float in [-13.5, -8.2, -2.7, 2.7, 8.2, 13.5]:
		b(pt, -160.8, -157.0, v - 0.16, v + 0.16, 38.33, 38.45, H.SHUT, 0.02)
		strip(pt, q(-160.7, v, 38.33), q(-157.1, v, 38.33), 0.24, -UP, H.WARM)
static func board(S) -> void:      # status board over the tall windows, tipped toward the desks
	mark("board", S)
	var pt := M.part(S)
	var o0 := Vector3(-154.05, 0, 35.35)
	var o1 := Vector3(-154.75, 0, 38.05)
	var up := (o1 - o0).normalized()
	var u := Vector3(0, 1, 0)
	var n := up.cross(u).normalized()
	var hw := 14.6
	K.pl(pt, T, [o0 - u * hw, o0 + u * hw, o1 + u * hw, o1 - u * hw], n, 0.10, 0.04, SEAT, 0.0, false)
	for v: float in [-12.0, -4.0, 4.0, 12.0]: rod(pt, q(-154.7, v, 37.9), q(-154.3, v, 38.45), 0.05, I.STL, 6)
	var c := o0 + n * 0.10
	var h := o0.distance_to(o1)
	poly(pt, [c - u * (hw - .1) + up * .1, c + u * (hw - .1) + up * .1, c + u * (hw - .1) + up * (h - .1), c - u * (hw - .1) + up * (h - .1)], n, SCR, 0.005)
	plan(pt, c - u * 14.2 + up * 0.22, u, up, 19.4, h - 0.44, [0, 0, 0, 0, 1, 2, 2])
	var k := c + u * 8.1
	text(pt, "WAVE 5", k + up * (h - 0.62) , u, up, 0.52, CYA)
	text(pt, "01:42", k + up * 1.02, u, up, 1.10, AMB)
	text(pt, "GO 2", k + u * 3.9 + up * (h - 0.62), u, up, 0.52, GRN)
	for j in 6:
		strip(pt, k + u * 2.75 + up * (0.35 + j * 0.24), k + u * (3.4 + (j * 5 % 3) * 0.3) + up * (0.35 + j * 0.24), 0.10, n, CYA)
		strip(pt, k + u * 4.6 + up * (0.35 + j * 0.24), k + u * 4.85 + up * (0.35 + j * 0.24), 0.14, n, AMB if j == 2 else GRN)
static func backwall(S) -> void:      # seen from the desks: two armoured doors, computer racks behind glass, survival suits
	mark("back wall", S)
	var pt := M.part(S)
	b(pt, XB - 0.5, XB, -W, W, 26.2, 44.4, H.WD, 0.0)
	for v: float in [-14.0, 14.0]:
		b(pt, XB, XB + 0.12, v - 1.5, v + 1.5, L3, L3 + 2.9, F.N1, 0.05)
		strip(pt, q(XB + 0.12, v, L3 + 0.1), q(XB + 0.12, v, L3 + 2.8), 0.06, X, Color8(14, 16, 20))
		H.hazard(pt, q(XB + 0.12, v - 1.4, L3 + 0.35), q(XB + 0.12, v + 1.4, L3 + 0.35), 0.3, X)
		b(pt, XB, XB + 0.2, v - 1.8, v + 1.8, L3 + 2.95, L3 + 3.25, H.SHUT, 0.02)
		strip(pt, q(XB + 0.2, v - 1.6, L3 + 3.1), q(XB + 0.2, v + 1.6, L3 + 3.1), 0.16, X, GRN)
	for k in 14:      # computer racks
		var v := -9.1 + k * 1.4
		b(pt, XB, XB + 0.75, v - 0.65, v + 0.65, L3, L3 + 2.5, DSD, 0.03)
		for j in 9: strip(pt, q(XB + 0.75, v - 0.5, L3 + 0.35 + j * 0.24), q(XB + 0.75, v + 0.5, L3 + 0.35 + j * 0.24), 0.15, X, Color8(22, 26, 32))
		for j in 9: for i in 5: if (i * 7 + j * 5 + k * 3) % 4: strip(pt, q(XB + 0.765, v - 0.42 + i * 0.09, L3 + 0.35 + j * 0.24), q(XB + 0.765, v - 0.38 + i * 0.09, L3 + 0.35 + j * 0.24), 0.04, X, [GRN, CYA, AMB][(i + j * 2 + k) % 3] if (i + j) % 5 else REDL)
	for i in 9:
		for j in 4: H.panel(pt, q(XB, -W + 0.1 + i * 4.28, 32.4 + j * 3.0), q(0, 4.2, 0) , 2.8, X, [1, 1, 2, 1, 5][(i + j * 2) % 5])
static func roof(S) -> void:
	mark("roof", S)
	var pt := M.part(S)
	b(pt, XB, -158.0, -W - 0.5, W + 0.5, 44.0, 44.4, H.WD, 0.0)
	for k in 6: b(pt, XB, -158.2, -15.5 + k * 6.2 - 0.18, -15.5 + k * 6.2 + 0.18, 43.45, 44.0, H.WL, 0.02)
	for k in 5: BA.lamps(pt, XB + 1.0, -159.5, -12.4 + k * 6.2, 43.7)
static func table(S, x: float, v: float, z: float, model := true) -> void:      # the strip in small, 1 : 45, true to the ship: it is the ship's own model shrunk
	mark("table", S)
	var pt := M.part(S)
	b(pt, x - 3.3, x + 3.3, v - 1.45, v + 1.45, z + 0.80, z + 0.92, DSK, 0.03)
	b(pt, x - 2.6, x + 2.6, v - 0.85, v + 0.85, z, z + 0.80, DSD, 0.04)
	for s: float in [-1.0, 1.0]: strip(pt, q(x - 2.5, v + s * 0.86, z + 0.10), q(x + 2.5, v + s * 0.86, z + 0.10), 0.06, Vector3(0, -s, 0), CYA)
	b(pt, x - 3.3, x + 3.3, v - 1.45, v - 1.38, z + 0.92, z + 0.97, SEAT, 0.01)
	b(pt, x - 3.3, x + 3.3, v + 1.38, v + 1.45, z + 0.92, z + 0.97, SEAT, 0.01)
	for e: float in [-1.0, 1.0]: b(pt, x + e * 3.265 - 0.035, x + e * 3.265 + 0.035, v - 1.45, v + 1.45, z + 0.92, z + 0.97, SEAT, 0.01)
	for i in 9:      # loose pieces: a peg for every tank and squad still to load
		var c := q(x - 2.9 + i * 0.13, v + 1.27, z + 0.92)
		rod(pt, c, c + UP * 0.05, 0.028, [I.YEL, BA.RED, BA.CURT][i % 3], 8)
	for e: Array in [[-3.10, -3.045], [3.02, 3.075]]: b(pt, x + e[0], x + e[1], v - 1.07, v + 1.07, z + 0.92, z + 1.39, DSD, 0.01)
	for s: float in [-1.0, 1.0]: b(pt, x - 3.10, x + 3.075, v + s * 1.045 - 0.025, v + s * 1.045 + 0.025, z + 0.92, z + 1.27, DSD, 0.01)
	if not model: return
	mark("table model", S)
	var n0: int = S.size()
	F.rng.seed = 7
	F._strip(S, T, {"door": 1.0, "slides": [0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 0.0]})
	for i in 7:
		if i < 4: continue
		for s: float in [-1.0, 1.0]: D.build(S, T, {"gear": 1.0, "plume": 0.0, "tilt": 0.0, "fine": 0.0, "X": Transform3D(Basis.IDENTITY, Vector3(F.bx(i) + 0.6, F.ty(s, [0, 0, 0, 0, 1, 1, 0][i]), F.DECK + 2.15))})
	var n1: int = S.size()
	A.anvil(S, T, {"cargo": "", "legs": 1.0, "zs": 5.95, "tz": 0.0})
	K.move(S, n1, Transform3D(Basis.IDENTITY, Vector3(F.bx(7), 0, F.DECK + 2.5)))
	shrink(S, n0, 1.0 / 45.0, q(x, v, z + 0.92), Vector3(-15.8, 0, F.DECK - 1.0))
static func shrink(S, n0: int, k: float, at: Vector3, from: Vector3) -> void:      # smaller copy; normals stay as they are
	for i in range(n0, S.size()):
		for f in S[i].f:
			for j in f.w.size(): f.w[j] = at + (f.w[j] - from) * k
			if f.has("c"): f.c = at + (f.c - from) * k
			f.dt = float(f.dt) * k
		for d in S[i].dec:
			if d.has("w"): for j in d.w.size(): d.w[j] = at + (d.w[j] - from) * k
			for e in ["a", "b"]: if d.has(e): d[e] = at + (d[e] - from) * k
			if d.has("r"): d.r *= k
		S[i].sum = at * maxf(S[i].n, 1.0)

# ------------------------------------------------------------ who sits where
const BLU := [58, 92, 142]
const GRE := [70, 116, 74]
const YEL := [176, 138, 40]
const WHI := [178, 182, 186]
const REDC := [150, 48, 40]
static func pads(S) -> void:      # one desk for each hangar: odd numbers to port, even to starboard, 1 nearest the bow
	for i in 7:
		for s: float in [1.0, -1.0]:
			var no := (i + 1) * 2 - (1 if s > 0.0 else 0)
			var v := s * (1.95 + (6 - i) * 2.32)
			var gone_ := i < 4
			mark("hangar desks", S)
			var lamp: Color = CYA if gone_ else GRN if i == 4 else AMB
			console(S, -157.9, v, L1, 0.0, "%02d" % no, ["cam", "pad", "list"], no, lamp)
			chair(S, -157.95, v, L1)
			op(S, -157.9, v, L1, 0.0, ["type", "look", "type", "mic", "lever", "type", "look"][(i * 3 + (1 if s > 0 else 0)) % 7] if i != 4 else "lever", shirt(YEL if no % 5 else BLU), no % 4 == 0)
static func systems(S) -> void:
	var kd := [["list", "graph"], ["graph", "graph"], ["strip", "list"], ["cam", "list"], ["list", "radar"]]
	for k in 5:
		for s: float in [1.0, -1.0]:
			var v := s * (2.55 + k * 3.15)
			mark("system desks", S)
			console(S, -163.4, v, L2, 0.0, "", kd[k] + ["cam" if s > 0 else "graph"], 20 + k * 2 + int(s), GRN, 2.7, true)
			chair(S, -163.45, v, L2)
			op(S, -163.4, v, L2, 0.0, ["type", "look", "mic", "type", "type"][(k + (2 if s > 0 else 0)) % 5], shirt([GRE, REDC, BLU, WHI, GRE][k]), k % 3 == 1)
static func tablecrew(S) -> void:
	op(S, -169.4, 1.82, L3, PI * 0.5, "table", shirt(YEL))
	op(S, -172.2, 1.78, L3, PI * 0.5, "lean", shirt(BLU), true)
	op(S, -171.0, -1.78, L3, -PI * 0.5, "lean", shirt(GRE))
	op(S, -168.6, -2.05, L3, -PI * 0.5 + 0.2, "point", shirt(WHI), true)
	op(S, -174.78, 0.4, L3, 0.0, "stand", shirt(REDC))
static func high(S, ws: Array) -> void:      # the boss's deck: boss and deputy in the middle, outbound and inbound traffic on either side
	mark("boss desks", S)
	for s: float in [1.0, -1.0]:
		var v := s * 1.45
		console(S, -156.9, v, BD + 0.30, 0.0, "", ["strip", "radar", "list"], 41 + int(s), GRN, 2.5, true)
		b(M.part(S), -156.6, -155.5, v - 1.25, v + 1.25, BD, BD + 0.30, DSD, 0.02)
		throne(S, -157.35, v, BD, "BOSS" if s < 0.0 else "DEPUTY")
	var pt := M.part(S)      # the red handle that stops every launch
	b(pt, -156.75, -156.05, -0.17, 0.17, BD, BD + 1.18, I.YEL, 0.03)
	strip(pt, q(-156.75, 0, BD + 0.74), q(-156.75, 0, BD + 0.96), 0.31, -X, Color8(24, 24, 27))
	text(pt, "HOLD", q(-156.765, 0, BD + 0.85), N, UP, 0.085, WHT, 0.17)
	rod(pt, q(-156.45, 0, BD + 1.16), q(-156.62, 0, BD + 1.42), 0.026, I.STL, 8)
	rod(pt, q(-156.63, -0.12, BD + 1.44), q(-156.63, 0.12, BD + 1.44), 0.045, BA.RED, 10)
	op(S, -157.35, -1.45, BD + 0.45, 0.0, "boss", shirt(YEL))
	op(S, -157.35, 1.45, BD + 0.45, 0.0, "arms", shirt(REDC))
	for k in 3:
		for s: float in [1.0, -1.0]:
			var v := s * (5.3 + k * 3.1)
			mark("boss desks", S)
			console(S, -156.9, v, BD, 0.0, "", [["radar", "list"], ["radar", "cam"], ["graph", "radar"]][k], 50 + k * 2 + int(s), GRN, 2.5, true)
			chair(S, -156.95, v, BD)
			op(S, -156.9, v, BD, 0.0, ["type", "mic", "look"][(k + (1 if s > 0 else 0)) % 3], shirt(BLU if s > 0 else WHI), k == 1)
	mark("things", S)
	pt = M.part(S)
	for s: float in [1.0, -1.0]:      # screens hung from the roof frame, tipped down to the chairs
		for k in 2:
			var c := q(-157.4, s * (3.6 + k * 6.2), 42.75)
			var up := Vector3(-0.30, 0, 0.954)
			rod(pt, c + Vector3(0.1, 0, 0.35), c + Vector3(0.1, 0, 1.75), 0.03, I.STL, 6)
			K.pl(pt, T, [c - N * 0.62 - up * 0.36, c + N * 0.62 - up * 0.36, c + N * 0.62 + up * 0.36, c - N * 0.62 + up * 0.36].map(func(a): return a + up.cross(N) * -0.08), up.cross(N), 0.08, 0.02, SEAT, 0.0, false)
			scr(pt, c - N * 0.58 - up * 0.32, N, up, 1.16, 0.64, ["cam", "strip"][k], 60 + k)
	op(S, -160.3, 7.0, BD, 0.1, "stand", shirt(GRE), true)
	for s: float in ws:      # doors through to the Gate and the bridge
		pt = M.part(S)
		b(pt, -160.9, -159.1, minf(s * (W - 0.12), s * W), maxf(s * (W - 0.12), s * W), BD, BD + 2.5, F.N1, 0.04)
		strip(pt, q(-160.8, s * (W - 0.12), BD + 2.62), q(-159.2, s * (W - 0.12), BD + 2.62), 0.12, Vector3(0, s, 0), GRN)
static func guards(S) -> void:
	for v: float in [-16.5, 16.5]:
		np += 1
		mark("robot %d" % np, S)
		H.bot(S, q(XB + 1.5, v, L3), 0.0)
		mark("things", S)

static func ring(S, s: float) -> void:      # horseshoe of five desks: inbound craft to port, the robots to starboard
	var c := Vector2(-171.6, s * 10.6)
	for k in 5:
		var a := deg_to_rad(-84.0 + 42.0 * k)      # yaw; the open side faces the back wall
		var x := c.x + cos(a) * 2.15
		var v := c.y - sin(a) * 2.15
		mark("ring desks", S)
		console(S, x, v, L3, a, "", [["radar", "cam"], ["cam", "list"], ["radar", "strip"], ["list", "graph"], ["cam", "list"]][k] if s > 0.0 else [["list", "graph"], ["bot", "list"], ["bot", "strip"], ["bot", "list"], ["graph", "list"]][k], 70 + k + int(s) * 9, GRN, 1.62, true)
		chair(S, x - cos(a) * 0.05, v + sin(a) * 0.05, L3, a)
		op(S, x, v, L3, a, ["type", "mic", "look", "type", "type"][(k + (2 if s > 0 else 0)) % 5], shirt(BLU if s > 0.0 else WHI), k % 2 == 1)
	if s > 0.0: op(S, c.x - 0.2, c.y, L3, 0.35, "point", shirt(YEL), true)
	else:
		np += 1
		mark("robot %d" % np, S)
		H.bot(S, q(c.x - 0.2, c.y, L3), 0.0)
		mark("things", S)
static func carve(S, n1: int, lo_: Vector3, hi_: Vector3) -> void:      # take a box out of the ship so the room has space
	for i in n1:
		for key: String in ["f", "dec"]:
			var keep: Array = []
			for f in S[i][key]:
				if not f.has("w"):
					var a: Vector3 = f.a
					if a.x < lo_.x or a.x > hi_.x or a.y < lo_.y or a.y > hi_.y or a.z < lo_.z or a.z > hi_.z: keep.append(f)
					continue
				var lo := Vector3.INF
				var hi := -Vector3.INF
				for p: Vector3 in f.w:
					lo = lo.min(p)
					hi = hi.max(p)
				if hi.x <= lo_.x or lo.x >= hi_.x or hi.y <= lo_.y or lo.y >= hi_.y or hi.z <= lo_.z or lo.z >= hi_.z:
					keep.append(f)
					continue
				var rest: PackedVector3Array = f.w
				for h: Array in [[-X, -lo_.x], [X, hi_.x], [-N, -lo_.y], [N, hi_.y], [-UP, -lo_.z], [UP, hi_.z]]:
					var o := BL.side(rest, h[0], h[1], true)
					if o.size() > 2:
						var g: Dictionary = f.duplicate()
						g.w = o
						keep.append(g)
					rest = BL.side(rest, h[0], h[1], false)
					if rest.size() < 3: break
			S[i][key] = keep

static func inside(S, o := {}) -> void:
	floors(S)
	front(S, o.get("shut", 0.0))
	upper(S)
	if o.get("rs", false): roofshut(S, o.get("shut", 0.0))
	for s: float in o.get("walls", [1.0, -1.0]): sidewall(S, s)
	for s: float in [1.0, -1.0]: stair(S, s)
	bossdeck(S)
	board(S)
	if o.get("back", true): backwall(S)
	if o.get("roof", true): roof(S)
	pads(S)
	systems(S)
	table(S, -171.0, 0.0, L3)
	tablecrew(S)
	for s: float in [1.0, -1.0]: ring(S, s)
	high(S, o.get("walls", [1.0, -1.0]))
	guards(S)

static func start(T0: Dictionary) -> void:
	BL.start(T0)
	T = T0
	np = 0
	BA.who = 0
	MARK = [["shell", 0]]
static func ship(S, st: Dictionary, o: Dictionary) -> void:
	var d := {"door": 1.0, "slide": 1.0, "heavy": 9.0, "wave": [92, 60, 34, 15, 4, 0, 0], "thrust": 0.25, "ctrl": 1.0, "tower": st.get("tower", ""), "fine": 0.0}
	d.merge(o, true)
	F.build(S, T, d)
	carve(S, S.size(), Vector3(XB - 0.6, -W - 0.5, 25.8), Vector3(-153.52, W + 0.5, 44.5))
static func outside(S: Array, T0: Dictionary, st: Dictionary) -> void:      # the whole ship from outside in any state, with the real room behind the glass (still.py cut=real)
	start(T0)
	st["ctrl"] = 1.0
	F.build(S, T, st)
	carve(S, S.size(), Vector3(XB - 0.6, -W - 0.5, 25.8), Vector3(-153.52, W + 0.5, 44.5))
	var n0: int = S.size()
	inside(S, {"rs": true})
	for i in range(n0, S.size()):
		for f in S[i].f: if f.w[0].z > 41.6: f["nocast"] = true
		for d in S[i].dec: if d.has("w") and absf(d.col.a - 0.07) < 0.001: d.col = Color(0.70, 0.88, 1.0, 0.16)      # lit from inside, seen from far off
static func trim(S, n0: int, planes: Array) -> void:      # keep only what lies on the inner side of every plane [normal, distance]
	for i in range(n0, S.size()):
		for key: String in ["f", "dec"]:
			var keep: Array = []
			for f in S[i][key]:
				if not f.has("w"):
					if planes.all(func(h): return h[0].dot(f.a) <= h[1]): keep.append(f)
					continue
				var w: PackedVector3Array = f.w
				for h: Array in planes:
					w = BL.side(w, h[0], h[1], false)
					if w.size() < 3: break
				if w.size() > 2:
					f.w = w
					keep.append(f)
			S[i][key] = keep

static func build(S: Array, T0: Dictionary, st: Dictionary) -> void:
	start(T0)
	match String(st.scene):
		"control":      # no roof, no back wall, no starboard wall; a piece of the strip in front
			var n0: int = S.size()
			F._strip(S, T, {"door": 1.0, "slide": 1.0, "ctrl": 1.0})
			trim(S, n0, [[X, -119.0], [N, 23.6], [-N, 24.3], [UP, 36.0]])
			for i in range(n0, S.size()): S[i].f = S[i].f.filter(func(f): return Array(f.w).any(func(p): return p.y < 21.5) and not (f.w[0].z > 19.2 and f.w[0].y > 16.8 and f.w[0].x > -151.9))
			n0 = S.size()
			A.anvil(S, T, {"cargo": "", "legs": 1.0, "zs": 5.95, "tz": 0.0})
			K.move(S, n0, Transform3D(Basis.IDENTITY, Vector3(F.bx(7), 0, F.DECK + 2.5)))
			inside(S, {"walls": [1.0], "back": false, "roof": false})
		"cboss":      # the ship round the room and its glass roof let the light through; the strip keeps its shadows
			ship(S, st, {})
			var n0: int = S.size()
			for p in S: for f in p.f: if f.w[0].x < -150.0: f["nocast"] = true
			inside(S)
			for i in range(n0, S.size()):
				for f in S[i].f: if f.w[0].z > 41.6: f["nocast"] = true
		"croom", "cdesk":      # the ship, the roof and the boss's deck let the light through, so the desks are not in the dark
			ship(S, st, {})
			for p in S: for f in p.f: f["nocast"] = true
			inside(S)
			for i in range(MARK.filter(func(m): return m[0] == "front")[0][1], S.size()):
				for f in S[i].f: if Array(f.w).any(func(p): return p.z > 33.0) or f.w[0].x > -154.0: f["nocast"] = true
		"ctable":
			inside(S)
			for p in S: for f in p.f: if f.w[0].z > 34.0: f["nocast"] = true
		"cout", "cshut":
			ship(S, st, {"wave": [0, 0, 0, 0, 0, 0, 0], "heavy": 0.0})
			inside(S, {"rs": true, "shut": 1.0 if String(st.scene) == "cshut" else 0.0})
		"cchk_a":
			floors(S)
			front(S)
			board(S)
			for s: float in [1.0, -1.0]: sidewall(S, s)
			pads(S)
		"cchk_b":
			floors(S)
			systems(S)
			table(S, -171.0, 0.0, L3, false)
			tablecrew(S)
		"cchk_c":
			floors(S)
			backwall(S)
			for s: float in [1.0, -1.0]:
				sidewall(S, s)
				stair(S, s)
				ring(S, s)
			guards(S)
		"cchk_e":      # the Anvil on the heavy pad against the shutters and their rails
			front(S, 0.0)
			mark("Anvil", S)
			var n0: int = S.size()
			A.anvil(S, T, {"cargo": "", "legs": 1.0, "zs": 5.95, "tz": 0.0})
			K.move(S, n0, Transform3D(Basis.IDENTITY, Vector3(F.bx(7), 0, F.DECK + 2.5)))
		"cchk_f", "cchk_g":      # shutters half way and shut, against the glass and its frames
			var u := 1.0 if String(st.scene) == "cchk_f" else 0.5
			front(S, u)
			upper(S)
			mark("roof shutters", S)
			roofshut(S, u)
		"cchk_d":
			upper(S)
			bossdeck(S)
			roof(S)
			roofshut(S, 0.0)
			for s: float in [1.0, -1.0]: stair(S, s)
			high(S, [1.0, -1.0])
	if not String(st.scene) in ["cboss", "croom", "cdesk", "cout", "cshut"]: G.done(S)
