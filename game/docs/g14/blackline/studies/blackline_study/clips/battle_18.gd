extends RefCounted
## Three teams of six in one fight, one continuous shot. A (centre) pins the enemy, B (left, y < 0) goes round the flank in bounds, C (right, y > 0) closes along
## a wall, stacks and storms; A lifts its fire first. Ends with all 18 in a ring round the position, weapons outward. One-shot.
## Places are world metres (x forward, y right). ground() is the camera: it pans with the fight. Enemy and scenery live in props().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const M = R.M
const Q = preload("squad_patrol.gd")
const V = preload("../victims.gd")
const Kick = preload("kick.gd")
const Vault = preload("vault.gd")
const Flinch = preload("flinch.gd")
const Dive = preload("prone_dive.gd")
const PF = preload("prone_fire.gd")
const LEN := 20.0
const MV := 1.7                 # march speed
const TC := 2.90                # first enemy rounds
const Z := Vector3(0, 0, 1)
const KICK := 13.30             # C1's kick clip starts
const VLT := 13.50              # C3's vault clip starts
const VAT := Vector2(7.78, 6.65)
const HURT := 9.15              # B2 is hit
const HAUL := [9.78, 10.86]
const CAM := [[0.0, -11.6], [2.9, -5.0], [6.0, 1.0], [10.8, 2.2], [13.0, 2.4], [14.7, 3.4], [17.45, 11.0], [18.1, 11.4], [20.0, 11.4]]
const RING := Vector2(11.4, -0.2)

static func info() -> Dictionary:
	return {"title": "Battle: three teams, eighteen robots", "len": LEN, "loop": false, "cw": 300, "ch": 158, "px": 0.5, "py": 0.57}

static func ground(t: float) -> Vector2:
	return Vector2(Q.c1(CAM, t), 0)

# ================================================================ the enemy: place, bursts [t, rounds, aim point], ducks [from, to], end [t, push, kind]
const FOES := [
	{"at": Vector2(11.75, -3.0), "up": 2.3, "b": [[2.90, 4, Vector2(-7.2, 1.6)], [3.70, 3, Vector2(-7.0, -8.6)], [4.55, 4, Vector2(-9.0, -2.0)], [5.40, 3, Vector2(-7.5, -4.9)]], "duck": [], "end": 5.86, "push": Vector3(2.3, 0.5, 0.2)},
	{"at": Vector2(11.75, -1.2), "up": 2.5, "b": [[3.12, 3, Vector2(-9.6, 0.2)], [4.10, 4, Vector2(-7.4, -3.4)], [5.10, 3, Vector2(-7.0, 1.7)], [7.62, 4, Vector2(-7.9, -1.7)], [9.92, 3, Vector2(-7.2, 1.7)]], "duck": [[5.95, 7.35], [8.15, 9.65], [10.35, 11.30]], "end": 11.86, "push": Vector3(0.7, 2.0, 0.2)},
	{"at": Vector2(12.00, 1.4), "up": 2.4, "b": [[3.00, 4, Vector2(-8.9, 3.6)], [4.35, 3, Vector2(-8.4, 0.2)], [6.40, 4, Vector2(-8.6, 3.7)], [8.80, 3, Vector2(-7.6, 0.1)]], "duck": [[5.20, 6.10], [7.05, 8.50], [9.35, 13.45]], "end": 14.10, "push": Vector3(0.9, -1.5, 0.3)},
	{"at": Vector2(12.10, 2.80), "up": 2.6, "b": [[3.26, 3, Vector2(-6.0, 6.2)], [4.70, 3, Vector2(-9.0, 5.4)], [6.95, 3, Vector2(-7.0, 1.8)], [9.30, 3, Vector2(-9.0, 3.6)]], "duck": [[5.25, 6.70], [7.45, 9.05], [9.80, 12.85]], "end": KICK + 0.37, "push": Vector3(3.3, -1.0, 0.9)},
	{"at": Vector2(11.20, 5.4), "up": 2.4, "b": [[2.98, 3, Vector2(-5.6, 6.5)], [4.00, 4, Vector2(-9.8, 5.6)], [5.90, 3, Vector2(-4.6, 6.0)], [8.55, 3, Vector2(-7.4, 5.4)]], "duck": [[4.55, 5.60], [6.40, 8.25], [9.10, 12.02]], "end": 12.42, "push": Vector3(1.7, -0.3, 0.2)},
	{"at": Vector2(11.20, 7.5), "up": 2.5, "b": [[3.20, 4, Vector2(-6.6, 8.8)], [4.40, 3, Vector2(-3.1, 8.0)], [5.70, 4, Vector2(-1.5, 11.6)], [7.55, 3, Vector2(-2.9, 7.0)]], "duck": [[4.95, 5.45], [6.35, 7.30]], "end": 8.16, "push": Vector3(2.2, 0.4, 0.2)},
	{"at": Vector2(11.25, -7.0), "up": 2.6, "b": [[3.35, 4, Vector2(-6.0, -9.7)], [4.80, 3, Vector2(-7.6, -10.2)], [6.70, 3, Vector2(-1.7, -8.8)], [7.90, 3, Vector2(1.0, -6.0)], [9.09, 2, Vector2(1.65, -9.0)], [10.50, 3, Vector2(1.7, -8.0)]], "duck": [[5.45, 6.40], [7.20, 7.65], [9.70, 10.25]], "end": 11.36, "push": Vector3(1.9, 0.9, 0.2)},
	{"at": Vector2(15.55, -2.2), "up": 5.2, "b": [[6.20, 3, Vector2(-9.2, 1.6)], [8.30, 3, Vector2(-7.9, -5.6)], [10.80, 3, Vector2(4.7, -7.4)], [11.70, 4, Vector2(6.3, -8.8)]], "duck": [[6.80, 8.05], [8.90, 10.55]], "end": 12.72, "push": Vector3(1.4, 1.5, 0.2)},
	{"at": Vector2(15.55, 3.4), "up": 5.6, "b": [[6.60, 3, Vector2(-7.4, 3.4)], [9.70, 3, Vector2(1.6, 8.2)], [13.55, 3, Vector2(9.3, 7.3)]], "duck": [[7.20, 9.45], [10.30, 13.25]], "end": 15.86, "push": Vector3(0.4, -2.0, 0.2)}]

# ================================================================ the robots. mv = [from, to, points (first = where it is), knee, extra]; fire = [t, rounds, foe | point]
static func plan() -> Array:
	return [
		# ---- A: wedge -> firing line
		{"nm": "A1", "x": -12.9, "y": 0.3, "o": 0.00, "d": 0.10, "pr": [3.86, 11.75], "h0": 0.02, "look": [[0.0, 0.0], [0.9, 0.0], [1.15, 0.30], [2.0, 0.30], [2.25, -0.12]],
			"mv": [[2.94, 3.76, [Vector2(-6.95, 1.75)], 0.0, {"wr": 1, "n": 2}], [13.22, 16.35, [Vector2(1.0, 1.3), Vector2(4.35, 1.1)], 1.0, {"th": 170}]],
			"fire": [[3.36, 3, 1], [5.25, 3, 2], [6.02, 3, 1], [6.86, 2, 2], [7.70, 3, 1], [8.60, 3, 2], [9.46, 2, 1], [10.02, 3, 1], [10.95, 3, Vector2(11.15, -3.2)]]},
		{"nm": "A2", "x": -14.7, "y": -1.8, "o": 0.21, "d": 0.24, "h0": 0.0, "look": [[0.0, -0.45], [1.3, -0.50], [1.55, -0.1], [2.3, -0.15], [2.5, -0.5]],
			"mv": [[3.10, 4.12, [Vector2(-8.75, -2.50)], 1.0, {}], [14.10, 17.20, [Vector2(-1.0, -3.0), Vector2(5.2, -3.8)], 0.0, {"th": 210}]],
			"fire": [[4.28, 3, 0], [4.98, 3, 0], [5.72, 3, 0], [6.55, 2, 1], [7.36, 3, Vector2(11.15, -3.3)], [8.12, 3, 1], [9.02, 3, 1], [9.86, 2, 1], [10.52, 3, 1], [11.30, 3, Vector2(15, -4.6)], [12.05, 3, Vector2(15, -5.0)], [12.95, 2, Vector2(15, -4.2)], [13.55, 2, Vector2(15, -3.6)]]},
		{"nm": "A3", "x": -14.8, "y": 2.4, "o": 0.33, "d": 0.18, "h0": -0.02, "look": [[0.0, 0.40], [0.7, 0.45], [0.95, 0.05], [1.8, 0.0], [2.1, 0.5]],
			"mv": [[3.05, 3.92, [Vector2(-8.55, 2.75)], 0.0, {"wr": 1}], [12.98, 16.10, [Vector2(-1.0, 3.1), Vector2(5.2, 3.35)], 0.0, {"th": 150, "lo": 1}]],
			"fire": [[4.28, 2, 2], [4.74, 3, 3], [5.42, 3, 2], [6.30, 3, 3], [7.05, 3, 2], [7.92, 2, 3], [8.72, 3, 2], [9.58, 3, 3], [10.30, 3, 2], [11.12, 2, Vector2(15, 0.7)], [11.85, 3, Vector2(15, 0.4)]]},
		{"nm": "A4", "x": -16.6, "y": -3.7, "o": 0.09, "d": 0.33, "pr": [4.55, 12.62], "h0": 0.02, "look": [[0.0, -0.9], [0.8, -0.95], [1.1, -0.3], [1.9, -0.35], [2.2, -0.95]],
			"mv": [[3.20, 4.38, [Vector2(-7.20, -4.95)], 0.0, {}], [14.00, 17.40, [Vector2(-1.0, -5.0), Vector2(6.8, -5.7)], 1.0, {"th": 230}]],
			"fire": [[5.95, 3, Vector2(11.15, -3.7)], [6.70, 2, 0], [7.45, 3, Vector2(11.15, -3.6)], [8.30, 3, 1], [9.22, 3, Vector2(11.15, -3.4)], [10.10, 3, 1], [10.80, 2, Vector2(11.15, -3.8)], [11.62, 3, Vector2(11.15, -3.8)], [12.30, 2, Vector2(11.15, -3.9)]]},
		{"nm": "A5", "x": -16.7, "y": 4.2, "o": 0.44, "d": 0.28, "h0": 0.02, "look": [[0.0, 0.95], [1.0, 0.90], [1.25, 0.2], [2.2, 0.25], [2.5, 0.8]],
			"mv": [[3.18, 4.32, [Vector2(-9.0, 4.7)], 1.0, {}], [13.32, 16.85, [Vector2(-1.0, 4.9), Vector2(4.5, 4.4), Vector2(7.2, 4.6)], 1.0, {"th": 130}]],
			"fire": [[4.50, 3, 4], [5.18, 2, 3], [5.98, 3, 4], [6.78, 3, 3], [7.52, 3, 4], [8.38, 3, 4], [9.26, 2, 3], [9.98, 3, 4], [10.62, 3, 4], [11.42, 2, Vector2(15, -0.6)], [12.25, 2, Vector2(15, -0.8)]]},
		{"nm": "A6", "x": -17.4, "y": 0.2, "o": 0.26, "d": 0.38, "h0": 0.0, "look": [[0.0, 0.2], [0.6, 1.1], [1.4, 1.15], [1.7, -0.9], [2.6, -1.0]],
			"mv": [[3.26, 4.55, [Vector2(-9.40, 0.10)], 0.0, {}], [14.28, 17.30, [Vector2(-1.0, -1.2), Vector2(4.35, -1.45)], 0.0, {"th": 190, "lo": 1}]],
			"fire": [[4.72, 3, 1], [5.55, 3, 2], [6.18, 2, 1], [6.95, 3, 1], [7.80, 3, 2], [8.46, 3, 1], [9.36, 3, 2], [10.16, 2, 1], [10.88, 3, Vector2(15, -3.6)], [11.66, 3, 7], [12.55, 3, Vector2(15, -3.8)], [13.45, 2, Vector2(15, -3.4)]]},
		# ---- B: staggered file -> left flank in bounds of three
		{"nm": "B1", "x": -12.2, "y": -8.0, "o": 0.15, "d": 0.12, "h0": 0.18, "look": [[0.0, -0.2], [1.0, -0.2], [1.3, -0.7], [2.3, -0.7]],
			"mv": [[3.00, 4.00, [Vector2(-3.6, -7.6)], 1.0, {"wr": 1}], [6.30, 8.45, [Vector2(-2.0, -7.2), Vector2(0.80, -7.05)], 1.0, {}],
				[9.32, 9.76, [Vector2(1.00, -8.45)], 0.0, {"n": 2, "low": 1, "hd": 0.0}], [HAUL[0], HAUL[1], [Vector2(0.15, -8.2), Vector2(0.25, -6.85)], 1.0, {"n": 3, "low": 1, "hd": 0.2}],
				[14.95, 17.4, [Vector2(1.7, -5.9), Vector2(5.0, -6.3), Vector2(8.9, -7.0)], 1.0, {"th": 250}]],
			"fire": [[4.14, 3, 0], [4.70, 3, 0], [5.32, 2, 0], [5.98, 2, 6], [8.62, 3, 6], [11.28, 2, Vector2(15, -7.2)], [12.96, 3, Vector2(15, -2.8)], [13.60, 2, Vector2(15, -3.0)], [14.25, 2, Vector2(15, -2.6)]]},
		{"nm": "B2", "x": -13.9, "y": -9.8, "o": 0.37, "d": 0.20, "h0": 0.22, "look": [[0.0, -0.9], [1.6, -0.95], [1.9, -0.2], [2.6, -0.3]],
			"mv": [[3.08, 4.28, [Vector2(-4.6, -9.25)], 0.0, {}], [6.42, 8.62, [Vector2(-2.4, -9.1), Vector2(1.55, -9.05)], 0.0, {}],
				[HAUL[0], HAUL[1], [Vector2(0.75, -8.95), Vector2(0.45, -8.05)], 1.0, {"n": 3, "low": 1, "hd": 0.12}],
				[14.45, 17.55, [Vector2(1.7, -9.2), Vector2(6.0, -9.7), Vector2(12.0, -8.7)], 1.0, {"th": 270}]],
			"fire": [[4.40, 2, 0], [4.92, 3, 0], [5.38, 2, 0], [8.76, 3, 6], [11.42, 3, Vector2(11.15, -5.5)], [13.16, 3, Vector2(15, -2.2)], [13.80, 2, Vector2(15, -2.2)]]},
		{"nm": "B3", "x": -15.6, "y": -7.9, "o": 0.05, "d": 0.16, "h0": 0.16, "look": [[0.0, 0.3], [0.9, 0.35], [1.2, -0.4], [2.4, -0.45]],
			"mv": [[3.04, 4.85, [Vector2(-3.8, -6.25)], 0.0, {}], [6.20, 8.42, [Vector2(-2.0, -6.0), Vector2(3.30, -5.55)], 1.0, {}], [11.75, 13.45, [Vector2(8.2, -5.95)], 0.0, {}],
				[14.75, 16.95, [Vector2(10.6, -5.1), Vector2(13.0, -5.0), Vector2(16.0, -5.6)], 0.0, {"th": 310, "lo": 1}]],
			"fire": [[4.98, 3, 0], [5.48, 2, 1], [5.82, 2, 0], [8.46, 3, 6], [9.10, 3, 6], [9.78, 3, 6], [10.46, 2, 1], [11.02, 3, 6], [13.62, 2, Vector2(16, -5.2)]]},
		{"nm": "B4", "x": -17.3, "y": -9.6, "o": 0.28, "d": 0.26, "h0": 0.20, "look": [[0.0, -0.4], [0.8, -0.45], [1.1, -1.1], [2.2, -1.1]],
			"mv": [[3.42, 6.00, [Vector2(-9.0, -10.6), Vector2(-5.5, -10.8), Vector2(-2.6, -10.35)], 1.0, {}], [8.72, 10.92, [Vector2(1.5, -11.0), Vector2(5.8, -9.75)], 1.0, {}],
				[15.10, 17.3, [Vector2(10.0, -10.0), Vector2(14.0, -7.1)], 1.0, {"th": 290}]],
			"fire": [[6.20, 3, 6], [6.88, 3, 6], [7.40, 2, 6], [11.20, 3, 6], [12.00, 3, 7], [12.62, 3, 7], [13.40, 2, Vector2(16, -3.6)]]},
		{"nm": "B5", "x": -19.0, "y": -7.9, "o": 0.41, "d": 0.31, "h0": 0.24, "look": [[0.0, 0.5], [1.2, 0.45], [1.5, -0.6], [2.6, -0.6]],
			"mv": [[3.62, 6.45, [Vector2(-11.0, -9.6), Vector2(-7.6, -10.6), Vector2(-5.4, -10.1)], 1.0, {"hf": -2.0}], [8.80, 11.62, [Vector2(-1.8, -11.2), Vector2(2.2, -11.4), Vector2(6.1, -8.0)], 0.0, {}],
				[13.70, 17.00, [Vector2(9.3, -9.0), Vector2(14.2, -6.4), Vector2(17.7, -3.9)], 0.0, {"th": 330}]],
			"fire": [[11.80, 3, 7], [12.45, 3, 7], [13.10, 2, Vector2(16, -3.0)]]},
		{"nm": "B6", "x": -20.7, "y": -9.5, "o": 0.12, "d": 0.22, "h0": 0.22, "look": [[0.0, -1.2], [1.1, -1.25], [1.4, -0.4], [2.5, -0.5]],
			"mv": [[3.50, 6.30, [Vector2(-11.0, -11.4), Vector2(-7.0, -12.0), Vector2(-4.2, -11.9)], 0.0, {}], [8.60, 11.35, [Vector2(1.5, -12.0), Vector2(7.4, -10.9)], 0.0, {}],
				[13.42, 17.10, [Vector2(12.5, -10.4), Vector2(17.1, -7.0), Vector2(18.5, -1.6)], 1.0, {"th": 350}]],
			"fire": [[6.48, 2, 6], [7.10, 3, 6], [7.88, 3, 6], [8.32, 2, 6], [11.60, 4, 1], [12.38, 3, 7], [12.96, 2, Vector2(16, -3.4)]]},
		# ---- C: file -> cover -> stack -> storm
		{"nm": "C1", "x": -11.6, "y": 7.3, "o": 0.18, "d": 0.08, "h0": 0.02, "look": [[0.0, 0.1], [0.7, 0.1], [0.95, 0.7], [1.9, 0.7], [2.2, 0.0]],
			"mv": [[2.98, 4.02, [Vector2(-4.70, 8.35)], 1.0, {}], [7.40, 9.80, [Vector2(-1.0, 8.0), Vector2(2.4, 7.45), Vector2(5.7, 7.30)], 0.0, {"stack": 1}],
				[11.30, KICK, [Vector2(8.3, 6.6), Vector2(10.3, 4.35), Vector2(11.45, 4.25)], 0.0, {"wr": 1, "hf": -0.32}],
				[15.95, 17.5, [Vector2(13.7, 5.4), Vector2(16.1, 5.4)], 1.0, {"th": 50}]],
			"fire": [[4.30, 3, 5], [5.02, 2, 5], [5.62, 3, 5], [6.42, 3, 5], [7.00, 2, 5], [12.28, 1, 4], [12.36, 1, 4], [12.44, 1, 4], [14.86, 3, 8], [15.42, 2, 8]]},
		{"nm": "C2", "x": -13.5, "y": 8.0, "o": 0.02, "d": 0.21, "h0": 0.0, "look": [[0.0, 0.8], [1.4, 0.85], [1.7, 0.1], [2.5, 0.2]],
			"mv": [[3.09, 4.72, [Vector2(-6.0, 6.3), Vector2(-3.40, 6.10)], 1.0, {}], [7.62, 9.98, [Vector2(-2.5, 7.95), Vector2(0.6, 7.9), Vector2(4.45, 7.35)], 0.0, {"stack": 1}],
				[11.72, 13.42, [Vector2(6.6, 7.15), Vector2(7.8, 6.0), Vector2(9.1, 4.85)], 0.0, {"hf": -0.80}], [14.95, 16.1, [Vector2(9.0, 6.6)], 0.0, {"th": 110, "lo": 1}]],
			"fire": [[4.90, 2, 5], [5.40, 3, 5], [6.10, 3, 5], [6.84, 3, 5], [13.98, 4, 2]]},
		{"nm": "C3", "x": -15.4, "y": 7.3, "o": 0.30, "d": 0.14, "h0": 0.0, "look": [[0.0, 0.2], [0.5, 0.2], [0.8, 1.1], [2.1, 1.1], [2.4, 0.3]],
			"mv": [[3.06, 5.00, [Vector2(-8.0, 8.9), Vector2(-3.40, 9.65)], 1.0, {}], [7.92, 10.32, [Vector2(-2.6, 8.1), Vector2(0.4, 7.9), Vector2(3.20, 7.30)], 0.0, {"stack": 1}],
				[VLT - 1.39, VLT, [VAT], 0.0, {"rb": 0.0, "n": 5, "ft": "r", "dn": 1}], [VLT, VLT + 1.42, [VAT + Vector2(5.52, 0)], 0.0, {"v0": 4.0, "ra": 0.0, "rb": 0.0, "n": 4, "ft": "l", "dn": 1}],
				[VLT + 1.42, 15.62, [Vector2(15.35, 6.6)], 0.0, {"v0": 4.0, "n": 3, "ft": "l", "hf": -1.10}], [16.15, 17.85, [Vector2(16.7, 3.8), Vector2(17.6, 1.8), Vector2(18.6, 1.1)], 0.0, {"th": 10}]],
			"fire": [[5.16, 3, 5], [5.86, 2, 5], [6.54, 3, 5], [15.78, 3, 8]]},
		{"nm": "C4", "x": -17.3, "y": 7.9, "o": 0.39, "d": 0.27, "h0": 0.02, "look": [[0.0, 1.0], [1.0, 1.0], [1.3, 0.2], [2.2, 0.3]],
			"mv": [[3.20, 4.70, [Vector2(-9.4, 6.6)], 1.0, {"hf": 1.05}], [5.15, 7.85, [Vector2(-6.4, 9.2), Vector2(-3.4, 11.1), Vector2(0.75, 9.85)], 1.0, {}], [10.20, 11.20, [Vector2(2.0, 7.35)], 0.0, {"stack": 1}],
				[12.45, 16.6, [Vector2(6.4, 8.3), Vector2(10.0, 9.2), Vector2(14.8, 8.5), Vector2(17.8, 3.7)], 1.0, {"th": 30}]],
			"fire": [[8.00, 5, 5], [8.95, 2, Vector2(10.5, 7.8)], [9.62, 3, Vector2(10.5, 7.9)]]},
		{"nm": "C5", "x": -19.2, "y": 7.3, "o": 0.22, "d": 0.24, "h0": 0.9, "look": [[0.0, 0.4], [1.3, 0.45], [1.6, 1.2], [2.6, 1.2]],
			"mv": [[3.14, 4.90, [Vector2(-9.9, 8.6)], 1.0, {"hf": 0.95}], [5.38, 8.05, [Vector2(-6.8, 10.8), Vector2(-3.0, 11.6), Vector2(0.75, 11.15)], 0.0, {}],
				[12.60, 16.0, [Vector2(1.7, 11.7), Vector2(5.5, 10.3), Vector2(9.8, 9.6), Vector2(13.9, 6.9)], 1.0, {"th": 70}]],
			"fire": [[8.22, 3, 5], [8.72, 3, Vector2(10.5, 7.8)], [9.42, 2, Vector2(10.5, 7.7)], [10.05, 3, Vector2(10.5, 7.9)], [10.78, 3, Vector2(10.5, 7.8)], [11.45, 2, Vector2(10.5, 7.8)]]},
		{"nm": "C6", "x": -21.1, "y": 8.0, "o": 0.07, "d": 0.30, "h0": 1.6, "look": [[0.0, 1.3], [0.9, 1.35], [1.2, 0.5], [2.4, 0.6]],
			"mv": [[3.24, 5.20, [Vector2(-11.1, 9.9)], 0.0, {"hf": 1.7}], [5.66, 8.55, [Vector2(-8.0, 11.0), Vector2(-4.2, 11.4), Vector2(-1.30, 10.0)], 1.0, {"hf": 1.75}], [10.50, 11.45, [Vector2(0.70, 9.95)], 0.0, {}],
				[13.10, 16.3, [Vector2(1.6, 8.6), Vector2(4.0, 8.8), Vector2(9.0, 9.6), Vector2(11.7, 8.9)], 0.0, {"th": 90}]],
			"fire": [[12.42, 3, Vector2(10.5, 7.9)]]}]

# ================================================================ building it once
static var acts: Array = []
static var rounds: Array = []      # every aimed shot: {t, i, p, d, y, port, hit, L, tr}
static var falls: Array = []
static var guns: Array = []

static func aimpt(q) -> Vector3:
	if q is Vector2:
		return Vector3(q.x, q.y, 0.95)
	var a: Vector2 = FOES[int(q)].at
	return Vector3(a.x, a.y, 1.08)

static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Dictionary in plan():
		acts.append(make(q))
	for n in 3:      # bring every burst onto its mark: measure the bore, correct the aim
		for i in acts.size():
			lay(i)
	for i in acts.size():
		var c: Dictionary = acts[i]
		var tr: Array = c.tr
		for j in c.shots.size():
			var t0: float = c.shots[j]
			var m: Dictionary = R.rifle_muzzle(rob(i, t0))
			var L: float = reach_of(m.p, m.x, c.mark[j])
			rounds.append({"t": t0, "i": i, "p": m.p, "d": (m.x as Vector3).normalized(), "y": m.y, "port": m.port, "L": L, "tr": tr.has(j), "j": j})
	for i in FOES.size():
		var f: Dictionary = FOES[i]
		var p := foe_up(i, f.end)
		var v := {"all": (f.push as Vector3) * 0.30, "chest": f.push, "sh_l": (f.push as Vector3) * 0.9, "neck": (f.push as Vector3) * 0.8, "crown": (f.push as Vector3) * 0.5}
		if i == 3:
			v["all"] = (f.push as Vector3) * 0.62
		falls.append(V.ragdoll(p, v, 2.2, {"tone": 0.45, "fade": 0.22}))
		guns.append(V.toss(V.gun_x(p), (f.push as Vector3) * 0.35 + Vector3(0, 0, 0.8), Vector3(1.5, 3.0 - i % 3, 1.0), 2.0))

## How far a round flies: to its mark, a little past it when it goes over the top.
static func reach_of(p: Vector3, d: Vector3, m: Vector3) -> float:
	return (m - p).length()

static func lay(i: int) -> void:
	var c: Dictionary = acts[i]
	for b: Dictionary in c.bs:
		var p := rob(i, b.t)
		var m: Dictionary = R.rifle_muzzle(p)
		var w: Vector3 = b.at - (m.p as Vector3)
		var x: Vector3 = m.x
		var f := w.length() / (w.length() + 1.15)      # the bore turns about the shoulder, not the muzzle
		b["ay"] = float(b.ay) + f * wrapf(atan2(w.y, w.x) - atan2(x.y, x.x), -PI, PI)
		b["gp"] = float(b.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(x.z, -1.0, 1.0)))
	aimkeys(c)

static func aimkeys(c: Dictionary) -> void:
	var ay: Array = c.ay0.duplicate()
	var gp: Array = [[0.0, 0.0]]
	for b: Dictionary in c.bs:
		var a: float = b.t - 0.06
		var e: float = b.t + 0.08 * int(b.n) + 0.06
		if int(b.n) == 1 and float(ay[-1][0]) > b.t - 0.20:
			while float(ay[-1][0]) > b.t - 0.079:
				ay.pop_back()
				gp.pop_back()
			ay.append([b.t, b.ay])
			gp.append([b.t, b.gp])
			continue
		var sw: float = maxf(a - 0.26, float(ay[-1][0]) + 0.01)
		if sw < a - 0.02:
			ay.append([sw, ay[-1][1]])
			gp.append([sw, gp[-1][1]])
		ay.append_array([[a, b.ay], [e, b.ay]])
		gp.append_array([[a, b.gp], [e, b.gp]])
	for q: Array in c.rel:      # on the run the gun comes back to the middle
		var o: Array = []
		var done := false
		for k: Array in ay:
			if float(k[0]) > float(q[0]) and not done:
				o.append_array([[q[0], Q.c1(ay, q[0])], [q[1], 0.0]])
				done = true
			if float(k[0]) <= float(q[0]) or float(k[0]) > float(q[1]):
				o.append(k)
		if not done:
			o.append_array([[q[0], ay[-1][1]], [q[1], 0.0]])
		ay = o
	c["ay"] = ay
	c["gp"] = gp

static func make(q: Dictionary) -> Dictionary:
	var a := q.duplicate()
	var st := 0.46                                   # one step of the march
	var t0 := -float(q.o) - 2.0 * st * 2.0
	var mv: Array = q.mv
	var n := int(round((float(mv[0][0]) - t0) / st))
	var m := t0 + st * n
	var p0 := Vector2(float(q.x) + MV * m, q.y)
	var go: Array = [{"a": t0, "b": m, "n": n, "ft": "l", "ra": 0.0, "rb": 0.0, "pts": [Vector2(float(q.x) + MV * t0, q.y), p0]}]
	var h: Array = [[0.0, 0.0]]
	var w: Array = [[0.0, 0.0]]
	var k: Array = [[0.0, 0.0]]
	var lo: Array = [[0.0, 0.0 if int(float(q.o) * 100.0) % 3 == 0 else 1.0]]
	var hu: Array = [[0.0, 0.0], [TC + float(q.d) * 0.6, 0.0], [TC + float(q.d) + 0.30, 1.0]]
	var rel: Array = []
	var at := p0
	var kn := 0.0
	var bs: Array = []
	for f: Array in q.fire:
		bs.append({"t": float(f[0]), "n": int(f[1]), "at": aimpt(f[2]), "ay": 0.0, "gp": 0.0})
	for j in mv.size():
		var r: Array = mv[j]
		var o: Dictionary = r[4]
		var s: float = m if j == 0 else float(r[0])
		var e: float = r[1]
		var pts: Array = [at] + (r[2] as Array)
		var L := 0.0
		for i in pts.size() - 1:
			L += (pts[i] as Vector2).distance_to(pts[i + 1])
		var first: bool = j == 0
		var ft: String = o.get("ft", ("l" if n % 2 == 0 else "r") if first else "r")
		var steps: int = o.get("n", maxi(2, int(round((e - s) / lerpf(0.36, 0.285, clampf((L / (e - s) - 1.6) / 2.4, 0.0, 1.0))))))
		var g := {"a": s, "b": e, "n": steps, "ft": ft, "ra": o.get("ra", 0.30 if first else minf(0.48, (e - s) * 0.42)), "rb": o.get("rb", minf(0.42, (e - s) * 0.42)), "v0": o.get("v0", MV if first else 0.0), "pts": pts}
		if pts.size() == 2 and first:
			var D := (pts[1] as Vector2) - at
			g["bez"] = [at + Vector2(D.length() * 0.30, 0), (pts[1] as Vector2) - D * 0.30]
		go.append(g)
		# where it faces while it moves and when it stops
		var hf: float = float(o.hf) if o.has("hf") else (deg_to_rad(float(o.th)) if o.has("th") else NAN)
		if is_nan(hf):
			hf = 0.0
			var cnt := 0
			var nx: float = mv[j + 1][0] if j + 1 < mv.size() else 99.0
			for b: Dictionary in bs:
				if float(b.t) > e - 0.1 and float(b.t) < nx:
					hf += atan2(b.at.y - pts[-1].y, b.at.x - pts[-1].x)
					cnt += 1
			hf = hf / cnt if cnt > 0 else 0.0
		var tmp := {"go": [g.duplicate(true)]}
		Q.compile(tmp)
		var h0: float = h[-1][1]
		if o.has("hd"):
			h.append_array([[s, h0], [e, o.hd]])
			hf = o.hd
		elif L > 2.0:
			h.append([s - (0.04 if first else 0.10), h0])
			var t := s + 0.20
			while t < e - 0.44:
				var v := Q.pos(tmp, t + 0.10) - Q.pos(tmp, t - 0.04)
				h.append([t, float(h[-1][1]) + wrapf(v.angle() - float(h[-1][1]), -PI, PI)])
				t += 0.14
			h.append([e - 0.03 + (0.16 if absf(wrapf(hf - float(h[-1][1]), -PI, PI)) > 1.4 else 0.0), float(h[-1][1]) + wrapf(hf - float(h[-1][1]), -PI, PI)])
		else:
			h.append_array([[s, h0], [e - 0.03, h0 + wrapf(hf - h0, -PI, PI)]])
		# rifle: down to run, up again on the brakes
		var hot: bool = float(w[-1][1]) > 0.5
		if o.has("wr"):
			w.append_array([[s - 0.06, w[-1][1]], [s + 0.26, 1.0]])
		else:
			if hot:
				w.append_array([[s - 0.18, 1.0], [s + 0.12, 0.0]])
			if o.has("stack") or o.has("low") or o.has("lo") or o.has("dn"):
				w.append([e, 0.0])
				if o.has("low") and j + 1 < mv.size() and not mv[j + 1][4].has("low"):
					w.append_array([[e + 0.06, 0.0], [e + 0.42, 1.0]])
			else:
				w.append_array([[e - 0.40, 0.0], [e - 0.03, 1.0]])
		if j > 0 and not o.has("wr"):
			rel.append([s - 0.14, s + 0.16])
		if kn > 0.0:
			k.append_array([[s - 0.14, 1.0], [s + 0.26, 0.0]])
		kn = r[3]
		if kn > 0.0:
			k.append_array([[e - 0.32, 0.0], [e + 0.11, 1.03], [e + 0.22, 1.0]])
		if lo[-1][1] != 1.0 and first:
			lo.append_array([[s, lo[-1][1]], [s + 0.3, 1.0]])
		at = pts[-1]
	hu.append_array([[15.4, 1.0], [17.9, 0.35]])
	var lk: Array = q.look.duplicate()
	var d: float = TC + float(q.d) * 0.7
	lk = lk.filter(func(x): return float(x[0]) < d)
	lk.append_array([[d, lk[-1][1]], [d + 0.11, 0.0]])
	for j in range(1, mv.size()):      # a glance over the shoulder on every long run; the low-ready men keep looking about at the end
		if float(mv[j][1]) - float(mv[j][0]) > 1.6:
			var s: float = mv[j][0]
			var sg := 1.0 if (int(float(q.o) * 100.0) + j) % 2 == 0 else -1.0
			lk.append_array([[s + 0.35, 0.0], [s + 0.52, 0.45 * sg], [s + 0.92, 0.45 * sg], [s + 1.10, 0.0]])
	if mv[-1][4].has("lo"):
		var e: float = mv[-1][1]
		lk.append_array([[e + 0.25, 0.0], [e + 0.45, 0.40], [e + 1.15, 0.40], [e + 1.40, -0.35], [e + 2.4, -0.35]])
	a.erase("mv")
	a["go"] = go
	a["h"] = h
	a["w"] = w
	a["k"] = k
	a["lo"] = lo
	a["hk"] = hu
	a["look"] = lk
	a["lk"] = [[TC, -0.13], [TC + 0.3, -0.07]]
	a["seed"] = float(q.o) * 31.0 + float(q.y)
	a["ay0"] = [[0.0, 0.0]]
	a["rel"] = rel
	a["bs"] = bs
	var sh := Q.bursts(q.fire)
	var mk: Array = []
	for b: Dictionary in bs:
		for i in int(b.n):
			mk.append(b.at + Vector3(0, 0.10 * sin(i * 2.1 + b.t * 9.0), 0.06 * sin(i * 3.7 + b.t * 5.0)))
	a["shots"] = sh
	a["mark"] = mk
	a["tr"] = Q.trac(q.fire)
	if q.nm == "C1":
		w = w.filter(func(x): return float(x[0]) < KICK + 0.9 or float(x[0]) > 15.0)
		a["w"] = w.filter(func(x): return float(x[0]) < 15.0) + [[KICK + 0.90, 1.0], [KICK + 1.05, 0.25], [KICK + 1.25, 0.25], [KICK + 1.48, 1.0]] + w.filter(func(x): return float(x[0]) > 15.0)
		var y: float = h.filter(func(x): return float(x[0]) < KICK + 0.5)[-1][1]
		a["h"] = h.filter(func(x): return float(x[0]) < KICK + 0.5) + [[KICK + 0.92, y], [KICK + 1.42, y + 0.12]] + h.filter(func(x): return float(x[0]) > 15.0).map(func(x): return [x[0], (y + 0.12) if float(x[0]) < 15.9 else float(x[1])])
	aimkeys(a)
	var c := Q.compile(a)
	return c

# ================================================================ one robot in the world
static func rob(i: int, t: float) -> Dictionary:
	var c: Dictionary = acts[i]
	if c.has("pr") and t > float(c.pr[0]) and t < float(c.pr[1]) + 1.35:
		return prone(c, t)
	c["hu"] = Q.c1(c.hk, t)
	var p := Q.actor(c, t)
	if i == 12 and t > KICK and t < KICK + Kick.LEN:
		return over(p, Kick.pose(t - KICK), minf(R.ss(0.0, 0.07, t - KICK), 1.0 - R.ss(Kick.LEN - 0.08, Kick.LEN, t - KICK)))
	if i == 14 and t > VLT and t < VLT + Vault.LEN:
		var u := t - VLT
		var q := Vault.pose(u)
		q["root"] = Transform3D(Basis.IDENTITY, Vector3(VAT.x + Vault.ground(u).x, VAT.y, 0))
		return over(p, q, minf(R.ss(0.0, 0.10, u), 1.0 - R.ss(Vault.LEN - 0.12, Vault.LEN, u)))
	if i == 7 and t > HURT - 0.03 and t < 11.4:
		return wounded(p, t)
	return p

## Trunk angles written as turned parts, so a pose with angles and a pose with parts blend evenly.
static func parts(p: Dictionary) -> Dictionary:
	var o := R.full(p)
	var F := R.frames(o)
	for q: Array in [["pB", "pelvis"], ["cB", "chest"], ["hB", "head"]]:
		o[q[0]] = Basis(B.bd(F[q[1]], Vector3(1, 0, 0)), B.bd(F[q[1]], Vector3(0, 1, 0)), B.bd(F[q[1]], Vector3(0, 0, 1))).orthonormalized()
	return o

static func over(a: Dictionary, b: Dictionary, w: float) -> Dictionary:      # pose b on top of a, where a stands
	if not b.has("root"):
		b["root"] = a.root
	if w >= 1.0:
		return R.full(b)
	var o := R.mix(a, b, w)
	o.erase("pins")
	return o

static func prone(c: Dictionary, t: float) -> Dictionary:
	var at := Q.pos(c, t)
	var H := Q.key(c, "h", t)
	var td: float = c.pr[0]
	var tu: float = c.pr[1]
	var s := t - td
	var d: Dictionary
	var g := Dive.G_END
	if s < Dive.LEN:
		d = Dive.pose(s)
		g = Dive.ground(s).x
		var w := 1.0 - R.ss(0.0, 0.10, s)
		if w > 0.0:
			d = R.mix(parts(d), parts(Q.actor(c, t)), w)
	elif t < tu:
		d = lying(c, t)
	else:
		var u := Dive.LEN * (1.0 - R.ss(0.0, 1.30, t - tu))
		d = Dive.pose(u)
		g = Dive.ground(u).x
		var w := R.ss(1.02, 1.35, t - tu)
		if w > 0.0:
			var q := Q.actor(c, t)
			d["root"] = Transform3D(Basis(Z, H), Vector3(at.x + cos(H) * g, at.y + sin(H) * g, 0))
			var o := R.mix(parts(d), parts(q), w)
			o.erase("pins")
			return o
	d["root"] = Transform3D(Basis(Z, H), Vector3(at.x + cos(H) * g, at.y + sin(H) * g, 0))
	return R.full(d)

## The hold of prone_fire.gd with this robot's own aim and shots.
static func lying(c: Dictionary, t: float) -> Dictionary:
	var g := Vector3(PF.G_END, 0, 0)
	var on := R.ss(0.0, 0.25, t - float(c.pr[0]) - Dive.LEN) * (1.0 - R.ss(0.0, 0.25, t - float(c.pr[1]) + 0.25))
	var ay := Q.key(c, "ay", t) * on
	var early := Q.key(c, "ay", t + 0.03) * on
	var pu := Q.key(c, "gp", t) * on
	var k := Q.kicks(c.shots, t, 0.040)
	var slow := Q.kicks(c.shots, t, 0.12) * on
	var br := sin(t * 4.1 + float(c.seed)) * on
	var d := {"pel": PF.P_PEL - g + Vector3(-0.0015 * slow, -0.010 * early, 0), "pB": Basis(Z, 0.15 * early) * PF.trn(PF.P_PT[0], PF.P_PT[1], PF.P_PT[2]),
		"cB": Basis(Z, 0.35 * early + 0.35 * ay + 0.004 * slow) * PF.trn(PF.P_CT[0], PF.P_CT[1] + 0.010 * slow + 0.006 * br, PF.P_CT[2] - 0.10 * ay) * Basis(Z, PF.P_TW),
		"hB": Basis(Z, ay) * PF.trn(PF.P_HB[0], PF.P_HB[1] + 0.5 * pu + 0.006 * slow, PF.P_HB[2]), "hoff": PF.P_HOFF.rotated(Z, ay) + Vector3(-0.002 * slow, 0, 0)}
	PF.step(d, "l", PF.FL, 5.0, g)
	PF.step(d, "r", PF.FR, 5.0, g)
	d["kr"] = PF.KR
	d["kl"] = PF.KL
	d["lgrip"] = 0.60
	d["polel"] = PF.EL.rotated(Z, ay)
	d["poler"] = PF.ER.rotated(Z, ay)
	var up := pu + 0.005 * k + 0.007 * slow
	var gy := ay + 0.003 * slow
	return R.sight(d, Vector3(cos(gy) * cos(up), sin(gy) * cos(up), sin(up)), 0.016 * k)

## B2: hit in the chest, reels, is hauled back by the harness, goes to one knee and fights on.
static func wounded(p: Dictionary, t: float) -> Dictionary:
	var u := t - HURT + 0.03
	var o := p
	if u < 0.34:
		var f := Flinch.pose(u)
		o = over(p, f, minf(1.0, u / 0.03) * (1.0 - R.ss(0.16, 0.34, u)))
	# sags back into the grip: chest open, head down, gun hanging in the right hand
	var s: float = R.curve([[0.12, 0.0], [0.42, 1.0, "o"], [1.50, 0.9], [2.00, 0.0]], u)
	if s > 0.0:
		var q := o.duplicate()
		q.cpitch = float(o.cpitch) + 0.62 * s
		q.ppitch = float(o.ppitch) + 0.20 * s
		q.croll = float(o.croll) - 0.16 * s
		q.cyaw = float(o.cyaw) - 0.25 * s
		q.hpitch = float(o.hpitch) - 0.45 * s
		q.hroll = float(o.hroll) - 0.25 * s
		q.pel = (o.pel as Vector3) + Vector3(-0.12, 0, -0.17) * s
		var a := Q.locs(o)
		var C := Q.carries()
		Q.legs(q)
		var F: Dictionary = R.frames(q).chest
		q.rp = (o.rp as Vector3).lerp(B.bp(F, Vector3(0.17, 0.22, 0.12)), s)
		q.rd = R._dir(o.rd, B.bd(F, Vector3(0.62, -0.30, -0.72)), s)
		q.ru = R._dir(o.ru, B.bd(F, C.low[2]), s)
		Q.reach(q)
		var sl: Vector3 = R.frames(q).shoulder_l
		var arm := {"p": sl + Vector3(0.16 + 0.05 * sin(u * 9.0), -0.20, -0.46), "x": Vector3(0.35, -0.1, -0.9), "z": Vector3(0.2, -0.95, 0.1), "curl": 0.35}
		var lw := R.ss(0.14, 0.40, u) * (1.0 - R.ss(1.62, 2.02, u))
		q["lh"] = "rifle" if lw <= 0.0 else (arm if lw >= 1.0 else ["rifle", arm, lw])
		q["polel"] = (o.polel as Vector3).lerp(Vector3(-0.6, -0.8, 0.0), lw)
		o = q
	var fl := 1.0
	if u > 0.03 and u < 2.0:
		fl = 0.25 if int(u * 25.0) % 5 in [0, 3] else 0.9
	o["lit"] = fl
	return o

## Left hand of B1 in B2's harness; hand signals and the squeeze down the stack.
static func hands(o: Array, t: float) -> void:
	for q: Array in [[6, 7, 9.55, 9.80, 10.46, 10.80, Vector3(-0.150, 0.02, 0.395)], [15, 14, 11.02, 11.20, 11.30, 11.48, Vector3(-0.150, -0.170, 0.395)], [14, 13, 11.06, 11.24, 11.34, 11.52, Vector3(-0.150, -0.170, 0.395)], [13, 12, 11.08, 11.22, 11.26, 11.40, Vector3(-0.150, -0.170, 0.395)]]:
		var w: float = R.ss(q[2], q[3], t) * (1.0 - R.ss(q[4], q[5], t))
		if w <= 0.0:
			continue
		var p: Dictionary = o[q[0]]
		var f: Dictionary = o[q[1]]
		var X: Transform3D = (p.root as Transform3D).affine_inverse() * (f.root as Transform3D)
		var h: Vector3 = X * (B.bp(R.frames(f).chest, q[6]) as Vector3)
		var s: Vector3 = R.frames(p).shoulder_l
		h = s + (h - s).limit_length(0.585)
		var to := {"p": h, "x": (h - s).normalized(), "z": Vector3(0, -0.15, 1), "curl": 0.9 if q[0] == 6 else 0.4}
		var g: Dictionary = R.grip(p, "rifle", "l")
		var m := R.mix_item(g, to, w)
		m.p = s + ((m.p as Vector3) - s).limit_length(0.590)
		p["lh"] = m
	# A1 lies flat; A3, standing beside it, gives the word: fist up, chop to the left = shift fire
	sign_(o[2], t, 10.62, [[0.0, Vector3(0.10, -0.32, 0.42)], [0.36, Vector3(0.12, -0.32, 0.45)], [0.56, Vector3(0.36, -0.46, 0.06)], [0.90, Vector3(0.36, -0.46, 0.05)]])

static func sign_(p: Dictionary, t: float, t0: float, ks: Array) -> void:
	var u := t - t0
	var e: float = ks[-1][0]
	var w := R.ss(-0.24, 0.0, u) * (1.0 - R.ss(e, e + 0.24, u))
	if w <= 0.0:
		return
	var s: Vector3 = R.frames(p).shoulder_l
	var v: Vector3 = R.curve(ks, u)
	var to := {"p": s + v, "x": v.normalized(), "z": Vector3(-0.3, -0.9, 0.2), "curl": 1.0 - R.ss(0.36, 0.5, u)}
	var m := R.mix_item(R.grip(p, "rifle", "l"), to, w)
	m.p = s + ((m.p as Vector3) - s).limit_length(0.590)
	p["lh"] = m
	p["polel"] = (p.polel as Vector3).lerp(Vector3(-0.2, -1.0, -0.5), w)

static func squad(t: float) -> Array:
	setup()
	var o: Array = range(acts.size()).map(func(i): return rob(i, t))
	hands(o, t)
	var g := ground(t)
	for p: Dictionary in o:
		p["root"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (p.root as Transform3D)
	return o

# ================================================================ the enemy
static var _off := {}
## Kneeling behind cover: u = 0 ducked .. 1 up and aiming along yaw (world).
static func kneel(u: float, at: Vector2, yaw: float, k := 0.0, pit := 0.0) -> Dictionary:
	if _off.is_empty():      # where the butt sits from the head when he aims
		var a := V.aim()
		_off["v"] = (a.rp as Vector3) - (B.bp(V.frames(a).head, Vector3.ZERO) as Vector3)
	var e := R.ss(0.0, 1.0, u)
	var d := V.full({"pel": Vector3(-0.02, 0, lerpf(0.42, 0.52, e)), "pyaw": 0.30, "ppitch": lerpf(-0.35, -0.05, e), "cyaw": lerpf(0.15, 0.40, e) + 0.01 * k, "cpitch": lerpf(-1.05, -0.20, e) + 0.03 * k,
		"hyaw": 0.03, "hpitch": lerpf(-0.75, -0.08, e), "hroll": 0.16 * e, "hoff": Vector3(0.03, 0.03, -0.03) * e,
		"fl": Vector3(0.36, -0.13, 0), "fr": Vector3(-0.38, 0.12, 0.045), "flyaw": -0.06, "fryaw": 0.25, "frpitch": -1.05, "kl": Vector3(1, -0.15, 0.6), "kr": Vector3(0.6, 0.10, -0.8),
		"polel": Vector3(0.1, -0.4, -1), "poler": Vector3(-0.35, 0.7, -0.8)})
	d.rd = R._dir(Vector3(0.45, -0.55, 0.70), Vector3(cos(pit), 0, sin(pit)), e)
	d.ru = R._dir(Vector3(-0.75, 0.1, 0.6), Z, e)
	var f := V.frames(d)
	var A: Vector3 = (B.bp(f.head, Vector3.ZERO) as Vector3) + (_off.v as Vector3) - (d.rd as Vector3) * 0.02 * k
	d.rp = (B.bp(f.chest, Vector3(0.16, 0.08, 0.10)) as Vector3).lerp(A, e)
	d["root"] = V.place(yaw, Vector3(at.x, at.y, 0))
	return d

static func foe_up(i: int, t: float) -> Dictionary:
	var f: Dictionary = FOES[i]
	var u := R.ss(float(f.up), float(f.up) + 0.45, t)
	if i >= 7 and t < float(f.up):
		u = 0.0
	for q: Array in f.duck:
		u = minf(u, 1.0 - R.ss(float(q[0]), float(q[0]) + 0.20, t) * (1.0 - R.ss(float(q[1]) - 0.30, q[1], t)))
	var yaw := PI
	var prev := PI
	var pt := 0.0
	var k := 0.0
	for b: Array in f.b:
		var a := (b[2] as Vector2) - (f.at as Vector2)
		var y := PI + wrapf(a.angle() - PI, -PI, PI)
		yaw = lerpf(yaw, y, R.ss(float(b[0]) - 0.35, float(b[0]) - 0.05, t))
		for j in int(b[1]):
			var d := t - float(b[0]) - 0.10 * j
			if d >= 0.0 and d < 0.4:
				k += exp(-d / 0.05)
	if i == 3 and t > 12.70:      # hears them behind him: up, round and at the gap, too late
		var a := kneel(u, f.at, yaw)
		var s := V.aim()
		s.rd = Vector3(0.86, -0.38, -0.34)
		s.rp = Vector3(0.13, 0.12, 1.30)
		var to := V.place(PI - 0.32, Vector3(12.99, 3.74, 0))
		var e := R.ss(12.70, 13.50, t)
		var o := R.mix(a, s, R.ss(12.70, 13.35, t))
		var X := (a.root as Transform3D).interpolate_with(to, e)
		o.root = X
		for q: Array in [["l", 12.72, 13.12], ["r", 13.02, 13.46]]:      # two steps, each foot stays where it is till its turn
			var w := R.ss(q[1], q[2], t)
			var k0: Vector3 = (a.root as Transform3D) * (a["f" + q[0]] as Vector3)
			var k1: Vector3 = to * (s["f" + q[0]] as Vector3)
			o["f" + q[0]] = X.affine_inverse() * (k0.lerp(k1, w) + Vector3(0, 0, 0.13 * sin(PI * w)))
			o["f" + q[0] + "yaw"] = lerpf(a["f" + q[0] + "yaw"], s["f" + q[0] + "yaw"], w)
			o["f" + q[0] + "pitch"] = lerpf(a["f" + q[0] + "pitch"], s["f" + q[0] + "pitch"], w)
		for q in ["kl", "kr"]:
			o.erase(q)
			o[q] = (a[q] as Vector3).lerp(Vector3(1, 0.1 if q == "kr" else -0.05, 0), R.ss(12.70, 13.0, t))
		return o
	if i == 8 and t > 15.0:      # swings onto the vaulter
		yaw = lerpf(yaw, PI - 1.45, R.ss(15.05, 15.60, t))
	return kneel(u, f.at, yaw, k)

static func foe(i: int, t: float) -> Dictionary:
	var f: Dictionary = FOES[i]
	var d := t - float(f.end)
	if d < 0.0:
		return foe_up(i, t)
	var p := V.at(falls[i], d)
	V.put_gun(p, V.at_x(guns[i], d))
	return p

# ================================================================ scenery
const SAND := [Color8(70, 62, 44), Color8(98, 87, 62), Color8(124, 111, 80), Color8(146, 132, 97), Color8(164, 150, 113), Color8(184, 171, 134)]
const SAND2 := [Color8(64, 60, 44), Color8(90, 84, 62), Color8(114, 107, 80), Color8(135, 127, 96), Color8(152, 144, 111), Color8(173, 164, 130)]
const BAGS := [[10.65, -8.15, -5.95], [11.15, -4.0, -0.35], [11.40, 0.55, 3.55], [14.95, -3.15, -1.25], [14.95, 2.45, 4.35]]      # x, y from, y to
const WALLS := [[-2.65, 6.15, 0.20, 0.72, 0.80], [-2.65, 9.75, 0.20, 0.72, 0.84], [10.50, 6.45, 0.20, 1.55, 1.00], [1.62, -7.35, 0.20, 1.05, 0.82], [1.75, 10.25, 0.22, 1.05, 0.86],
	[2.35, 6.2, 0.55, 0.15, 1.05], [3.55, 6.2, 0.62, 0.15, 1.42], [4.80, 6.2, 0.60, 0.15, 1.56], [6.00, 6.2, 0.58, 0.15, 1.34]]          # x, y, half x, half y, height

static func bag(S: Array, T: Dictionary, c: Vector3, rp: Array, along := false) -> void:
	M.box(M.part(S, 0), T, c, Vector3(0.250, 0.150, 0.092) if along else Vector3(0.150, 0.250, 0.092), rp, Vector3(0.06, 0.06, 0.06))

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	for q: Array in WALLS:
		R.block(S, T, Vector3(q[0], q[1], float(q[4]) * 0.5), Vector3(q[2], q[3], float(q[4]) * 0.5))
	for q: Array in BAGS:
		var n := int(round((float(q[2]) - float(q[1])) / 0.51))
		for r in 5:
			var m := n - (r % 2) - (1 if r == 4 else 0)
			for j in m:
				var h := fposmod(sin(j * 12.9 + r * 78.2 + float(q[1]) * 3.1) * 43758.5, 1.0)
				bag(S, T, Vector3(float(q[0]) + 0.05 * (h - 0.5), float(q[1]) + 0.255 + 0.51 * (j + 0.5 * (r % 2) + (0.5 if r == 4 else 0.0)), 0.090 + 0.172 * r), SAND if h > 0.45 else SAND2)
			if r < 4:      # the wings bend back round the men
				for e: float in [0.0, 1.0]:
					for j in (2 if r < 2 else 1):
						bag(S, T, Vector3(float(q[0]) + 0.34 + 0.51 * j - 0.12 * (r % 2), lerpf(float(q[1]) - 0.02, float(q[2]) + 0.02, e), 0.090 + 0.172 * r), SAND2 if (j + r) % 2 == 0 else SAND, true)
	for i in FOES.size():
		V.build(S, T, foe(i, t))
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))

# ================================================================ fire
const VT := 95.0                 # tracer speed on screen, m/s
static func soft(pt: Dictionary, c: Vector3, d: float, size: float, dir: Vector3, life: float, al := 0.16) -> void:      # thin dust that never clumps
	if d < 0.0 or d > life:
		return
	var g := d / life
	for j in 4:
		var a := j * 2.399 + c.x * 9.0 + c.y * 5.0
		var o := Vector3(cos(a), sin(a), 0) * size * (0.3 + 0.7 * sqrt(g)) * (0.5 + 0.18 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.15 + 0.6 * g) * (0.4 + 0.25 * j))
		R.puff(pt, c + o, size * (0.26 + 0.42 * sqrt(g)), Color(0.64, 0.61, 0.52, al * (1.0 - g)))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	var pt := M.part(S, 8)
	for s: Dictionary in rounds:
		var d := t - float(s.t)
		if d < 0.0 or d > 1.2:
			continue
		var p: Vector3 = s.p
		var x: Vector3 = s.d
		var L: float = s.L
		if d < 0.03:
			R.puff(pt, p + x * 0.03, 0.045, Color(1.0, 0.36, 0.14, 0.50))
		if d < 0.34:
			var g := d / 0.34
			for j in 2:
				R.puff(pt, p + x * (0.06 + (0.12 + 0.12 * j) * sqrt(g)) + Vector3(0, 0, 0.02 + 0.12 * g), 0.032 + 0.055 * sqrt(g), Color(0.80, 0.82, 0.84, 0.13 * (1.0 - g)))
		if s.tr:
			var a := 0.12 + VT * d
			if a < L:
				R.streak(pt, T, p + x * a, p + x * minf(L, a + 1.9), 0.013)
		var h := d - L / VT
		soft(pt, p + x * L, h, 0.17, Vector3(-0.22, 0, 0.12), 0.42, 0.17)
		if d < 0.7 and int(s.j) % 2 == 0:
			var hh := float((int(s.j) * 37) % 11) / 11.0
			var c := R.bounce(s.port, (s.y as Vector3) * (1.35 + 0.5 * hh) + Vector3(0, 0, 1.25 + 0.45 * hh), d, 0.008, 0.42, 0.32, hh * 6.0)
			M.cyl(pt, T, c[0], c[1], 0.0085, 0.028, 4, R.flat(Color8(196, 150, 70)), {"edge": false})
	for i in FOES.size():
		var f: Dictionary = FOES[i]
		for b: Array in f.b:
			for j in int(b[1]):
				var t0 := float(b[0]) + 0.10 * j
				var d := t - t0
				if d < 0.0 or d > 0.8 or t0 > float(f.end):
					continue
				var X := V.gun_x(foe_up(i, t0))
				var p := X * Vector3(0.86, 0, 0)
				var e := Vector3((b[2] as Vector2).x + 0.25 * sin(j * 2.3 + i), (b[2] as Vector2).y + 0.35 * sin(j * 4.1 + i * 2.0), 0.05 + 0.25 * (j % 3))
				var hurt: bool = i == 6 and absf(float(b[0]) - 9.09) < 0.01
				if hurt:
					e = Vector3(1.68, -9.10, 1.35)
				var x := (e - p).normalized()
				var L := p.distance_to(e)
				if d < 0.045:
					R.puff(pt, p + x * 0.06, 0.13, Color(1.0, 0.80, 0.38, 0.55))
					R.puff(pt, p + x * 0.04, 0.06, Color(1.0, 0.97, 0.82, 0.9))
				var a := VT * d
				if a < L:
					var q0 := p + x * a
					var q1 := p + x * minf(L, a + 1.6)
					M.cyl(pt, T, (q0 + q1) * 0.5, x, 0.011, q0.distance_to(q1) * 0.5, 4, R.flat(Color8(250, 238, 150)), {"edge": false})
				if hurt:
					continue
				soft(pt, Vector3(e.x, e.y, e.z), d - L / VT, 0.20, Vector3(-0.15, 0, 0.25), 0.5, 0.18)
	# feet: a breath of dust where a runner pushes off
	for c: Dictionary in acts:
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				if float(q.u) < 1e5 and float(q.v1) > 2.6 and t > float(q.u) - 0.04 and t < float(q.u) + 0.32:
					soft(pt, (q.s as Vector3) + R.fwd(q.y, 0) * 0.12, t - float(q.u) + 0.04, 0.09, -R.fwd(q.y, 0) * 0.12, 0.34, 0.13)
	# B2's wound, the dives, the bodies
	var w := rob(7, minf(t, 13.9)) if t > HURT and t < 13.8 else {}
	if not w.is_empty():
		var c: Vector3 = (w.root as Transform3D) * (B.bp(R.frames(w).chest, Vector3(0.13, -0.12, 0.25)) as Vector3)
		var c0: Vector3 = Vector3(1.68, -9.15, 1.32)
		R.flash(S, c0, t - HURT, 0.20, 0.09)
		R.sparks(S, T, c0, t - HURT, 18, 3.4, Vector3(0.6, -0.5, 0.6), 0.45, 4)
		for q: Array in [[0.52, 5], [0.95, 6], [1.6, 7], [2.9, 9]]:
			R.sparks(S, T, c, t - HURT - float(q[0]), 7, 1.7, Vector3(0.5, -0.4, 0.8), 0.32, q[1])
		R.smoke(S, c, t, 0.055, 9.0, Color(0.34, 0.34, 0.36, 0.20 * (1.0 - R.ss(12.6, 13.7, t))), 0.65, HURT)
	for c: Dictionary in acts:
		if c.has("pr"):
			var at := Q.pos(c, c.pr[0])
			soft(pt, Vector3(at.x + 1.1, at.y - 0.25, 0), t - float(c.pr[0]) - 0.60, 0.26, Vector3(0.05, -0.2, 0), 0.6, 0.15)
			soft(pt, Vector3(at.x + 1.1, at.y + 0.25, 0), t - float(c.pr[0]) - 0.62, 0.26, Vector3(0.05, 0.2, 0), 0.6, 0.15)
	for i in FOES.size():
		var d := t - float(FOES[i].end)
		if d > 0.0 and d < 1.6:
			if i != 3:
				V.hurt(S, T, (falls[i][0].pel as Vector3) + Vector3(-0.1, 0, 0.45), (FOES[i].push as Vector3).normalized() * -0.4 + Vector3(0, 0, 0.3), d, 0.7, i + 2)
			V.thud(S, (V.at(falls[i], 0.7).pel as Vector3) * Vector3(1, 1, 0), d - 0.55, 0.30, 0.8)
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))
