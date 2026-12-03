extends RefCounted
## G12 slice 5b: Human B's own Counter-Nanite line. Until now every Human B strike-team soldier, operator and APC
## was a manifest copy of Human A's picture. These are Human B (Industrial) designs on the shared figure rig:
##   Strike team ("hazard crew"): rust-ochre rubberised overalls, welded grey chest plate, wide-brim steel helmet,
##     gas mask with two cheek filters, leather webbing.
##   Operators ("foundry raiders"): charcoal coat, rust-primed plate, flat welding face shield with a lit slit,
##     raised collar.
## Each role then carries its own gear, built so the outline differs (cylinders, loop aerial, cable drum, horn ...).
## The gear follows the figure through every frame (walk, kneel, prone, death) because it is placed on the same
## pose the rig uses. Also here: the two suit pilots and the two facility engineers, which shared other pictures.
## Reference looked at (picture searches only): industrial hazmat suits and respirators, welding masks, slat
## (cage) armour and dozer blades on 8x8 carriers. No design copies one.
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const H = preload("res://tools/art/g6_lib.gd")
const FIG = preload("res://tools/art/g7_cn_fig.gd")
const CNS = preload("res://tools/art/g7_cn_soldiers.gd")
const VEH = preload("res://tools/art/g7_cn_vehicles.gd")

const W := 56
const HT := 46
const O := Vector2(26, 38)

# Human B strike team
const SUIT_H := Color8(150, 104, 56)
const PLATE_H := Color8(112, 110, 102)
const HELM_H := Color8(84, 86, 72)
const WEB_H := Color8(98, 70, 44)
# Human B operators
const SUIT_F := Color8(64, 60, 58)
const PLATE_F := Color8(126, 86, 52)
const HELM_F := Color8(50, 50, 50)
const WEB_F := Color8(80, 58, 40)
const BOOT := Color8(42, 34, 26)
const STEEL := Color8(104, 106, 104)
const DARK := Color8(44, 44, 42)
const RUST := Color8(176, 94, 44)
const LENS := Color8(170, 196, 170)
const ARC := Color8(130, 214, 240)
const BRASS := Color8(176, 146, 74)
const CANVAS := Color8(150, 140, 108)
const BURLAP := Color8(98, 90, 62)
const RED := Color8(176, 54, 42)
const WOOD := Color8(118, 84, 50)
const WHITE := Color8(214, 212, 200)
const HIVIS := Color8(214, 208, 60)
const TEAMG := Color8(152, 152, 152)

## [definition id, label, what it was a copy of, kit it is built on]
const LIST := [
	["g7_b_cn_team_leader", "B CN TEAM LEADER", "COPY OF A", "cn_team_leader"], ["g7_b_cn_radio", "B CN RADIO", "COPY OF A", "cn_radio"],
	["g7_b_cn_deploy", "B CN DEPLOY", "COPY OF A", "cn_deploy"], ["g7_b_cn_scanner", "B CN SCANNER", "COPY OF A", "cn_scanner"],
	["g7_b_cn_ew", "B CN EW", "COPY OF A", "cn_ew"], ["g7_b_cn_gunner", "B CN GUNNER", "COPY OF A", "cn_gunner"],
	["g7_b_cn_medic", "B CN MEDIC", "COPY OF A", "cn_medic"], ["g7_b_op_leader", "B OP LEADER", "COPY OF A", "op_leader"],
	["g7_b_op_marksman", "B OP MARKSMAN", "COPY OF A", "op_marksman"], ["g7_b_op_hunter", "B OP HUNTER", "COPY OF A", "op_hunter"],
	["g7_b_op_emp", "B OP EMP", "COPY OF A", "op_emp"], ["g7_b_op_antidrone", "B OP ANTI-DRONE", "COPY OF A", "op_antidrone"],
	["g7_b_op_purge", "B OP PURGE", "COPY OF A", "op_purge"], ["g7_b_op_medic", "B OP MEDIC", "COPY OF A", "op_medic"],
	["g7_cns_gunner", "A SUIT PILOT", "COPY OF CN GUNNER", "cn_gunner"], ["g7_b_cns_gunner", "B SUIT PILOT", "COPY OF CN GUNNER", "cn_gunner"],
	["g7_fac_engineer", "A FACILITY ENGINEER", "COPY OF ENGINEER", "cn_medic"], ["g7_b_fac_engineer", "B FACILITY ENGINEER", "COPY OF WORK CREW", "cn_medic"]]


static func entry(id: String) -> Array:
	for e in LIST:
		if String(e[0]) == id:
			return e
	return []


## The rig kit for `id`: the role (weapon, act) of the Human A kit it replaces, in Human B's cloth and plate.
static func kit(id: String) -> Dictionary:
	var e := entry(id)
	var k: Dictionary = CNS.kit(String(e[3]))
	var op := String(e[3]).begins_with("op_")
	k.merge({"suit": SUIT_F if op else SUIT_H, "plate": PLATE_F if op else PLATE_H, "helm": HELM_F if op else HELM_H,
		"visor": ARC if op else LENS, "boot": BOOT, "head": "b", "bulk": 2.7 if op else 2.9, "web": WEB_F if op else WEB_H,
		"pack": "none_b", "hs": "weld" if op else "brim"}, true)
	match id:
		"g7_b_cn_medic", "g7_b_op_medic": k["pack"] = "medic"
		"g7_cns_gunner":
			k.merge({"suit": Color8(70, 78, 88), "plate": Color8(52, 58, 66), "helm": Color8(196, 198, 190), "visor": Color8(110, 220, 236),
				"web": Color8(40, 44, 50), "head": "sealed", "bulk": 2.2, "weapon": "carbine", "wlen": 4.2, "chest": "pouches",
				"hs": "pilot_a", "act": "signal"}, true)
			k.erase("rc")
		"g7_b_cns_gunner":
			k.merge({"suit": Color8(96, 72, 50), "plate": Color8(70, 60, 50), "helm": Color8(74, 54, 36), "visor": LENS,
				"web": Color8(52, 40, 30), "bulk": 2.3, "weapon": "carbine", "wlen": 4.2, "chest": "pouches", "hs": "pilot_b",
				"act": "signal"}, true)
			k.erase("rc")
		"g7_fac_engineer":
			k.merge({"suit": Color8(96, 108, 118), "plate": HIVIS, "helm": WHITE, "visor": Color8(246, 178, 60),
				"web": Color8(60, 64, 70), "bulk": 2.5, "weapon": "none", "chest": "pouches", "hs": "hardhat", "act": "treat"}, true)
			k.erase("rc")
		"g7_b_fac_engineer":
			k.merge({"suit": Color8(88, 80, 60), "plate": Color8(112, 78, 48), "helm": Color8(60, 58, 54), "visor": ARC,
				"web": WEB_H, "bulk": 2.8, "weapon": "none", "chest": "pouches", "hs": "weld", "act": "treat"}, true)
			k.erase("rc")
	return k


## The pose rig of sheet frame `fname`, the same one FIG.draw builds.
static func rig(kt: Dictionary, k: int, fname: String, o: Vector2) -> Dictionary:
	var p := FIG.pose(fname)
	if int(p.act) >= 0:
		p.merge(kt.get("act_pose", {}), true)
	return {"a": k * PI / 4.0, "o": o, "tilt": p.tilt, "bob": float(p.bob) * C.FIG_S, "lean": p.lean,
		"hip": 7.4 - float(p.crouch) * 3.4, "sc": C.FIG_S, "breath": p.breath, "dk": float(p.dark)}


static func _c(R: Dictionary, col: Color) -> Color:
	return FIG._dk(col, float(R.dk))


## Body point: f / r from the spine at the hips (the back is at f = -2.4), z above the hips; follows the lean.
static func _b(R: Dictionary, v: Vector3) -> Vector2:
	return C.fpt(R, float(R.lean) * clampf(v.z / 6.0, 0.0, 1.0) + v.x, v.y, float(R.hip) + v.z)


static func _tb(cv, R: Dictionary, a: Vector3, b: Vector3, r: float, col: Color, team := false) -> void:
	C.tube(cv, _b(R, a), _b(R, b), r * float(R.sc), C.ramp(col if team else _c(R, col)), team)
	cv.team = false


static func _ln(cv, R: Dictionary, a: Vector3, b: Vector3, col: Color, team := false) -> void:
	cv.team = team
	cv.line_v(_b(R, a), _b(R, b), col if team else _c(R, col))
	cv.team = false


static func _px(cv, R: Dictionary, a: Vector3, col: Color) -> void:
	cv.team = false
	var q := _b(R, a)
	cv.px(int(round(q.x)), int(round(q.y)), _c(R, col))


## Ring of radius rad round centre c: plane "rz" faces forward, "fz" faces sideways.
static func _ring(cv, R: Dictionary, c: Vector3, rad: float, plane: String, col: Color, n := 12) -> void:
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p0 := c + (Vector3(0, cos(a0), sin(a0)) if plane == "rz" else Vector3(cos(a0), 0, sin(a0))) * rad
		var p1 := c + (Vector3(0, cos(a1), sin(a1)) if plane == "rz" else Vector3(cos(a1), 0, sin(a1))) * rad
		_ln(cv, R, p0, p1, col)


## One sheet cell. Gear on the back is drawn under the figure when it faces the camera and over it otherwise.
static func draw(cv, id: String, k: int, fname: String, o: Vector2) -> void:
	var kt := kit(id)
	var R := rig(kt, k, fname, o)
	var front := C.depth(float(R.a), 1.0, 0.0) >= -0.05
	if front:
		_back(cv, R, id)
	FIG.draw(cv, kt, k, fname, o)
	if not front:
		_back(cv, R, id)
	_head(cv, R, kt)
	_front(cv, R, id, front)


# ------------------------------------------------------------------ heads
static func _head(cv, R: Dictionary, kt: Dictionary) -> void:
	var Z := float(R.sc)
	var a := float(R.a)
	var fwd := C.sdir(a)
	var side := C.sdir(a + PI / 2.0)
	var hc := C.fpt(R, float(R.lean) + 0.3, 0, float(R.hip) + 7.6 + float(R.breath))
	var front := C.depth(a, 1.0, 0.0) > -0.35
	cv.team = false
	match String(kt.get("hs", "")):
		"brim":   # wide-brim steel helmet, gas mask with two cheek filters
			var hm: Array = C.ramp(_c(R, HELM_H))
			if front:
				C.blob(cv, hc + fwd * 1.1 * Z + Vector2(0, 0.9 * Z), 1.25 * Z, C.ramp(_c(R, Color8(54, 56, 50))))        # mask
				for s: float in [-1.0, 1.0]:
					C.blob(cv, hc + fwd * 1.3 * Z + side * s * 1.5 * Z + Vector2(0, 1.9 * Z), 0.75 * Z, C.ramp(_c(R, RUST if s > 0 else STEEL)))   # filters
					var e := hc + fwd * 1.7 * Z + side * s * 0.8 * Z + Vector2(0, 0.3 * Z)
					cv.px(int(round(e.x)), int(round(e.y)), _c(R, LENS))
			else:
				C.blob(cv, hc - fwd * 1.0 * Z + Vector2(0, 1.5 * Z), 1.2 * Z, C.ramp(_c(R, WEB_H)))                       # leather neck flap
			cv.ellipse(hc.x, hc.y - 1.0 * Z, 3.5 * Z, 1.5 * Z, hm[1])                                                     # brim
			C.blob(cv, hc + Vector2(0, -1.9 * Z), 1.7 * Z, hm)                                                            # crown
			cv.line_v(hc + Vector2(-1.4 * Z, -1.3 * Z), hc + Vector2(1.4 * Z, -1.3 * Z), _c(R, RUST))                       # hat band
		"weld":   # flat welding face shield with a lit slit, raised collar
			var sh: Array = C.ramp(_c(R, Color8(40, 40, 42)))
			C.tube(cv, hc - side * 1.9 * Z + Vector2(0, 2.3 * Z), hc + side * 1.9 * Z + Vector2(0, 2.3 * Z), 0.7 * Z, C.ramp(_c(R, PLATE_F)))   # collar
			if front:
				var fp := hc + fwd * 1.2 * Z + Vector2(0, 0.5 * Z)
				C.tube(cv, fp - side * 0.9 * Z + Vector2(0, -0.6 * Z), fp + side * 0.9 * Z + Vector2(0, -0.6 * Z), 1.15 * Z, sh)
				C.tube(cv, fp - side * 0.7 * Z + Vector2(0, 1.2 * Z), fp + side * 0.7 * Z + Vector2(0, 1.2 * Z), 0.9 * Z, sh)   # chin taper
				cv.line_v(fp - side * 1.0 * Z + Vector2(0, -0.6 * Z), fp + side * 1.0 * Z + Vector2(0, -0.6 * Z), _c(R, kt.visor))
			else:
				C.blob(cv, hc - fwd * 0.9 * Z + Vector2(0, 0.6 * Z), 1.5 * Z, C.ramp(_c(R, HELM_F)))
			for s: float in [-1.0, 1.0]:
				var hg := hc + side * s * 2.0 * Z + Vector2(0, -0.6 * Z)
				cv.px(int(round(hg.x)), int(round(hg.y)), _c(R, BRASS))                                                    # hinge bolts
		"pilot_a":   # white bone-dome with a cyan visor band
			C.blob(cv, hc + Vector2(0, -0.6 * Z), 2.3 * Z, C.ramp(_c(R, kt.helm)))
			if front:
				cv.line_v(hc + fwd * 1.5 * Z - side * 1.5 * Z, hc + fwd * 1.5 * Z + side * 1.5 * Z, _c(R, kt.visor))
				cv.line_v(hc + fwd * 1.5 * Z - side * 1.4 * Z + Vector2(0, 1), hc + fwd * 1.5 * Z + side * 1.4 * Z + Vector2(0, 1), _c(R, P.mul(kt.visor, 0.7)))
		"pilot_b":   # padded leather tanker helmet with ear rolls and goggles pushed up
			C.blob(cv, hc + Vector2(0, -0.3 * Z), 2.2 * Z, C.ramp(_c(R, kt.helm)))
			for i in 3:
				cv.line_v(hc + side * (i - 1) * 1.1 * Z + Vector2(0, -2.3 * Z), hc + side * (i - 1) * 1.3 * Z + Vector2(0, -0.6 * Z), _c(R, P.mul(kt.helm, 1.35)))
			for s: float in [-1.0, 1.0]:
				C.blob(cv, hc + side * s * 2.1 * Z + Vector2(0, 0.5 * Z), 0.8 * Z, C.ramp(_c(R, Color8(52, 40, 30))))
			if front:
				for s: float in [-1.0, 1.0]:
					var g := hc + fwd * 1.2 * Z + side * s * 0.8 * Z + Vector2(0, -1.5 * Z)
					cv.px(int(round(g.x)), int(round(g.y)), _c(R, LENS))
		"hardhat":   # white hard hat with a peak and a lamp
			var hh: Array = C.ramp(_c(R, WHITE))
			C.blob(cv, hc + Vector2(0, -1.3 * Z), 2.0 * Z, hh)
			cv.ellipse(hc.x + fwd.x * 0.8 * Z, hc.y - 0.6 * Z + fwd.y * 0.8 * Z, 2.7 * Z, 1.0 * Z, hh[1])
			C.blob(cv, hc + Vector2(0, -1.8 * Z), 1.6 * Z, hh)
			if front:
				var lp := hc + fwd * 1.5 * Z + Vector2(0, -1.6 * Z)
				cv.px(int(round(lp.x)), int(round(lp.y)), _c(R, Color8(255, 236, 170)))


# ------------------------------------------------------------------ gear on the back
static func _back(cv, R: Dictionary, id: String) -> void:
	var bx := -2.5
	match id:
		"g7_b_cn_team_leader":   # pennant pole, team pennant
			_tb(cv, R, Vector3(bx, 0, 1.6), Vector3(bx, 0, 4.6), 1.5, PLATE_H)
			_ln(cv, R, Vector3(bx, -1.0, 4.4), Vector3(bx - 0.3, -1.0, 15.5), DARK)
			for i in 4:
				_ln(cv, R, Vector3(bx - 0.4, -1.0, 15.2 - i * 0.7), Vector3(bx - 3.4 + i * 0.5, -1.0, 14.4 - i * 0.5), TEAMG, true)
		"g7_b_cn_radio":   # field telephone box, loop aerial, cable reel
			_tb(cv, R, Vector3(bx - 0.2, 0, 1.4), Vector3(bx - 0.2, 0, 5.4), 2.0, Color8(92, 86, 58))
			_ln(cv, R, Vector3(bx - 0.2, 0, 5.4), Vector3(bx - 0.2, 0, 7.6), DARK)
			_ring(cv, R, Vector3(bx - 0.2, 0, 10.0), 2.4, "rz", DARK)
			_ring(cv, R, Vector3(bx - 0.2, 0, 10.0), 2.4, "fz", DARK)
			_tb(cv, R, Vector3(bx + 0.4, 2.4, 1.6), Vector3(bx + 0.4, 2.4, 1.6), 1.2, RUST)
		"g7_b_cn_deploy":   # two upright gas cylinders with valves
			for s: float in [-1.0, 1.0]:
				_tb(cv, R, Vector3(bx - 0.3, s * 1.25, 0.6), Vector3(bx - 0.3, s * 1.25, 8.4), 1.15, RUST if s > 0 else STEEL)
				_ln(cv, R, Vector3(bx - 1.4, s * 1.25, 6.6), Vector3(bx + 0.8, s * 1.25, 6.6), Color8(232, 204, 70))
				_tb(cv, R, Vector3(bx - 0.3, s * 1.25, 9.4), Vector3(bx - 0.3, s * 1.25, 9.4), 0.55, BRASS)
			_ln(cv, R, Vector3(bx - 0.3, -1.25, 9.6), Vector3(bx - 0.3, 1.25, 9.6), DARK)
		"g7_b_cn_scanner":   # mast with a crossbar and two receiver heads
			_tb(cv, R, Vector3(bx, 0, 1.4), Vector3(bx, 0, 4.8), 1.6, PLATE_H)
			_ln(cv, R, Vector3(bx - 0.2, 0, 4.8), Vector3(bx - 0.2, 0, 12.6), DARK)
			_ln(cv, R, Vector3(bx - 0.2, -3.0, 12.6), Vector3(bx - 0.2, 3.0, 12.6), DARK)
			for s: float in [-1.0, 1.0]:
				_tb(cv, R, Vector3(bx - 0.2, s * 3.0, 12.6), Vector3(bx - 0.2, s * 3.0, 12.6), 1.0, STEEL)
				_px(cv, R, Vector3(bx + 0.4, s * 3.0, 12.6), ARC)
		"g7_b_cn_ew":   # jammer box, three whip aerials fanned out
			_tb(cv, R, Vector3(bx - 0.1, 0, 1.4), Vector3(bx - 0.1, 0, 5.2), 1.9, Color8(74, 72, 66))
			for v in [Vector3(bx - 1.6, -2.8, 13.0), Vector3(bx - 0.4, 0, 15.0), Vector3(bx - 1.6, 2.8, 13.0)]:
				_ln(cv, R, Vector3(bx - 0.2, v.y * 0.3, 5.2), v, DARK)
				_px(cv, R, v, RUST)
			_px(cv, R, Vector3(bx - 2.0, 0, 3.4), Color8(184, 120, 255))
		"g7_b_cn_gunner":   # ammunition drum, belt over the shoulder, big left shoulder plate
			_tb(cv, R, Vector3(bx - 0.5, 0, 3.2), Vector3(bx - 0.5, 0, 3.2), 2.5, Color8(70, 70, 66))
			_ring(cv, R, Vector3(bx - 1.2, 0, 3.2), 1.6, "rz", STEEL, 8)
			_ln(cv, R, Vector3(bx, -1.6, 5.2), Vector3(1.4, -2.2, 4.0), BRASS)
			_ln(cv, R, Vector3(bx, -1.7, 5.4), Vector3(1.4, -2.3, 4.2), BRASS)
		"g7_b_cn_medic":   # rolled stretcher across the top of the pack
			_tb(cv, R, Vector3(bx - 0.2, -3.6, 5.9), Vector3(bx - 0.2, 3.6, 5.9), 1.0, CANVAS)
			for s: float in [-1.0, 1.0]:
				_tb(cv, R, Vector3(bx - 0.2, s * 3.6, 5.9), Vector3(bx - 0.2, s * 4.4, 5.9), 0.45, WOOD)
		"g7_b_op_leader":   # coat tails, signal horn on the shoulder
			for s: float in [-1.0, 1.0]:
				_tb(cv, R, Vector3(-1.4, s * 1.1, 0.4), Vector3(-2.3, s * 1.4, -4.2), 1.05, Color8(54, 50, 48))
			_tb(cv, R, Vector3(bx, 0, 1.6), Vector3(bx, 0, 4.8), 1.5, PLATE_F)
			_tb(cv, R, Vector3(bx + 0.4, -1.7, 5.4), Vector3(bx - 1.2, -1.7, 7.2), 0.6, BRASS)
			_tb(cv, R, Vector3(bx - 2.0, -1.7, 8.1), Vector3(bx - 2.0, -1.7, 8.1), 1.5, BRASS)
		"g7_b_op_marksman":   # burlap cloak, periscope
			_tb(cv, R, Vector3(bx + 0.5, 0, 5.2), Vector3(bx - 0.5, 0, -2.4), 2.3, BURLAP)
			_tb(cv, R, Vector3(bx + 0.2, 0, 5.6), Vector3(bx + 0.2, 0, 5.6), 2.7, BURLAP)
			_ln(cv, R, Vector3(bx, 1.6, 5.0), Vector3(bx, 1.6, 11.4), DARK)
			_tb(cv, R, Vector3(bx, 1.6, 11.6), Vector3(bx + 0.9, 1.6, 11.6), 0.6, STEEL)
			_px(cv, R, Vector3(bx + 1.4, 1.6, 11.6), ARC)
		"g7_b_op_hunter":   # cable drum across the back, gaff
			_tb(cv, R, Vector3(bx - 0.5, -1.7, 3.2), Vector3(bx - 0.5, 1.7, 3.2), 2.1, Color8(60, 58, 54))
			for s: float in [-1.0, 1.0]:
				_tb(cv, R, Vector3(bx - 0.5, s * 2.1, 3.2), Vector3(bx - 0.5, s * 2.1, 3.2), 2.6, STEEL)
			for i in 3:
				_ln(cv, R, Vector3(bx - 2.6, -1.2 + i * 1.2, 2.2), Vector3(bx - 2.6, -1.2 + i * 1.2, 4.2), RUST)
			_ln(cv, R, Vector3(bx, 2.6, 0.6), Vector3(bx - 0.6, 2.6, 11.0), DARK)
			_ln(cv, R, Vector3(bx - 0.6, 2.6, 11.0), Vector3(bx + 0.8, 2.6, 10.0), STEEL)
		"g7_b_op_emp":   # capacitor pack with two ribbed insulator horns
			_tb(cv, R, Vector3(bx - 0.1, 0, 1.4), Vector3(bx - 0.1, 0, 5.0), 1.9, Color8(70, 66, 60))
			for s: float in [-1.0, 1.0]:
				for i in 4:
					_tb(cv, R, Vector3(bx - 0.3, s * (1.3 + i * 0.25), 5.6 + i * 1.15), Vector3(bx - 0.3, s * (1.3 + i * 0.25), 5.6 + i * 1.15),
						0.8 - i * 0.08, WHITE if i % 2 == 0 else Color8(150, 148, 140))
				_px(cv, R, Vector3(bx - 0.3, s * 2.3, 10.2), ARC)
			_ln(cv, R, Vector3(bx - 0.3, -2.3, 10.2), Vector3(bx - 0.3, 2.3, 10.2), P.mul(ARC, 0.7))
		"g7_b_op_antidrone":   # two net tubes over the right shoulder, dish on the left
			for dy: float in [0.0, 1.1]:
				_tb(cv, R, Vector3(bx - 1.2, -1.4 - dy, 3.6), Vector3(2.0, -1.4 - dy, 8.8), 0.75, Color8(84, 84, 76))
				_px(cv, R, Vector3(2.4, -1.4 - dy, 9.4), RUST)
			_ln(cv, R, Vector3(bx, 1.8, 4.6), Vector3(bx, 1.8, 10.6), DARK)
			_tb(cv, R, Vector3(bx, 1.8, 11.0), Vector3(bx, 1.8, 11.0), 1.5, Color8(170, 168, 156))
			_px(cv, R, Vector3(bx + 0.8, 1.8, 11.0), DARK)
		"g7_b_op_purge":   # two fuel tanks laid across the back, hose
			_tb(cv, R, Vector3(bx - 0.4, -2.5, 1.9), Vector3(bx - 0.4, 2.5, 1.9), 1.3, RED)
			_tb(cv, R, Vector3(bx - 0.4, -2.5, 4.7), Vector3(bx - 0.4, 2.5, 4.7), 1.3, P.mul(RED, 0.82))
			for s: float in [-1.0, 1.0]:
				_px(cv, R, Vector3(bx - 0.4, s * 3.6, 1.9), BRASS)
				_px(cv, R, Vector3(bx - 0.4, s * 3.6, 4.7), BRASS)
			_ln(cv, R, Vector3(bx, -2.6, 1.6), Vector3(1.6, -2.4, 2.6), DARK)
		"g7_b_op_medic":   # splint bundle on the back
			for dy: float in [-0.6, 0.0, 0.6]:
				_ln(cv, R, Vector3(bx - 1.6, dy, 1.0), Vector3(bx - 1.6, dy, 9.6), WOOD)
			_ln(cv, R, Vector3(bx - 1.6, -0.8, 6.0), Vector3(bx - 1.6, 0.8, 6.0), WHITE)
		"g7_cns_gunner":   # spine connector, umbilical
			_tb(cv, R, Vector3(bx + 0.4, 0, 1.6), Vector3(bx + 0.4, 0, 5.4), 0.8, Color8(52, 58, 66))
			for i in 3:
				_px(cv, R, Vector3(bx - 0.4, 0, 2.2 + i * 1.3), Color8(110, 220, 236))
			_ln(cv, R, Vector3(bx, 0, 1.6), Vector3(bx - 2.2, 1.2, -2.0), DARK)
			_ln(cv, R, Vector3(bx - 2.2, 1.2, -2.0), Vector3(bx - 1.6, 2.4, -6.4), DARK)
		"g7_b_cns_gunner":   # harness frame with two lifting eyes, hydraulic line
			for s: float in [-1.0, 1.0]:
				_ln(cv, R, Vector3(bx, s * 1.3, 0.8), Vector3(bx, s * 1.3, 7.4), STEEL)
				_ring(cv, R, Vector3(bx, s * 1.3, 8.2), 0.9, "fz", BRASS, 6)
			_ln(cv, R, Vector3(bx, -1.3, 3.0), Vector3(bx, 1.3, 3.0), STEEL)
			_ln(cv, R, Vector3(bx, -1.3, 5.6), Vector3(bx, 1.3, 5.6), STEEL)
			_ln(cv, R, Vector3(bx, 1.3, 1.0), Vector3(bx - 1.8, 2.4, -6.4), RUST)
		"g7_fac_engineer":   # ladder on the back
			for s: float in [-1.0, 1.0]:
				_ln(cv, R, Vector3(bx - 0.4, s * 1.2, -1.0), Vector3(bx - 0.4, s * 1.2, 11.0), Color8(176, 178, 176))
			for i in 6:
				_ln(cv, R, Vector3(bx - 0.4, -1.2, 0.2 + i * 2.0), Vector3(bx - 0.4, 1.2, 0.2 + i * 2.0), Color8(140, 142, 140))
		"g7_b_fac_engineer":   # one gas bottle, long wrench across the back
			_tb(cv, R, Vector3(bx - 0.3, 0.8, 0.8), Vector3(bx - 0.3, 0.8, 7.6), 1.2, RUST)
			_tb(cv, R, Vector3(bx - 0.3, 0.8, 8.5), Vector3(bx - 0.3, 0.8, 8.5), 0.5, BRASS)
			_ln(cv, R, Vector3(bx - 1.6, -3.4, 1.0), Vector3(bx - 1.6, 2.6, 8.6), STEEL)
			_ln(cv, R, Vector3(bx - 1.6, -3.4, 1.0), Vector3(bx - 1.6, -4.2, 1.4), STEEL)
			_ln(cv, R, Vector3(bx - 1.6, -3.4, 1.0), Vector3(bx - 1.6, -3.2, 0.0), STEEL)


# ------------------------------------------------------------------ gear on the front and sides
static func _front(cv, R: Dictionary, id: String, front: bool) -> void:
	if id.begins_with("g7_b_cn_") and front:   # rust neckerchief of the hazard crew
		_tb(cv, R, Vector3(1.3, 0, 5.5), Vector3(1.5, 0, 4.9), 0.75, RUST)
	match id:
		"g7_b_cn_gunner":
			_tb(cv, R, Vector3(0.1, 3.0, 5.3), Vector3(0.1, 3.0, 5.3), 1.7, PLATE_H)
			_ln(cv, R, Vector3(0.1, 2.0, 6.4), Vector3(0.1, 4.0, 6.0), RUST)
		"g7_b_cn_medic":
			_tb(cv, R, Vector3(0.2, -2.9, 5.0), Vector3(0.2, -2.9, 5.0), 0.9, WHITE)
			_px(cv, R, Vector3(0.6, -2.9, 5.0), RED)
		"g7_b_op_medic":   # satchel on the hip
			_tb(cv, R, Vector3(0.2, 2.7, 0.4), Vector3(0.2, 2.7, 0.4), 1.6, CANVAS)
			_px(cv, R, Vector3(0.9, 3.2, 0.6), RED)
			_ln(cv, R, Vector3(0.6, 2.0, 1.6), Vector3(0.4, -2.0, 5.0), WEB_F)
		"g7_b_op_leader":
			if front:
				_ln(cv, R, Vector3(1.9, -1.2, 4.4), Vector3(1.9, 1.2, 4.4), BRASS)   # chain of office
		"g7_b_op_hunter":
			if front:
				for i in 3:
					_px(cv, R, Vector3(2.2, -1.0 + i, 3.2), RUST)                    # spare harpoon heads
		"g7_fac_engineer":   # tool case in the hand, hi-vis bands
			_tb(cv, R, Vector3(1.2, -2.9, -1.4), Vector3(2.6, -2.9, -1.4), 0.9, Color8(60, 66, 150))
			_ln(cv, R, Vector3(1.9, -2.9, -0.4), Vector3(1.9, -2.9, 0.4), DARK)
			if front:
				_ln(cv, R, Vector3(1.9, -1.6, 2.6), Vector3(1.9, 1.6, 2.6), WHITE)
		"g7_b_fac_engineer":   # leather apron, torch
			if front:
				_tb(cv, R, Vector3(1.7, 0, 2.6), Vector3(1.9, 0, -2.6), 1.5, Color8(96, 66, 40))
			_ln(cv, R, Vector3(1.4, -2.9, 0.4), Vector3(3.4, -2.9, 0.0), BRASS)
			_px(cv, R, Vector3(3.8, -2.9, 0.0), ARC)


## One design-sheet cell: {img, raw, mask, pivot}.
static func render(id: String, k := 0, fname := "idle") -> Dictionary:
	var cv = P.Canvas.new(W, HT)
	draw(cv, id, k, fname, O)
	C.selout(cv)
	return {"img": H.tint(cv.img, cv.mask, L.TEAM), "raw": cv.img, "mask": cv.mask, "pivot": O}


# ------------------------------------------------------------------ APCs
## Human B's two carriers: the same running gear and weapons as Human A's (so the gun stations, rocket pod and
## crew doors keep working), in khaki-brown, with Human B's own fittings bolted on.
##   Strike APC: full-width dozer blade on two arms, slat (cage) armour down both sides, upright exhaust stack,
##     stowage rack of drums on the rear roof.
##   Tactical APC: bull bar with a winch drum, slat armour over the rear half, two spare wheels flat on the roof,
##     snorkel.
static func apc_kit(S: Array, T: Dictionary, big: bool, wreck: bool) -> void:
	var sp: Dictionary = VEH.SPEC[big]
	var hl := float(sp.L) * 0.5
	var hw := float(sp.W) * 0.5
	var roof := float(sp.roof)
	var st: Array = L.rp(Color8(58, 52, 46) if wreck else Color8(86, 84, 78))
	var dk: Array = L.rp(Color8(40, 36, 32) if wreck else Color8(52, 50, 46))
	var ru: Array = L.rp(Color8(70, 56, 46) if wreck else Color8(150, 84, 44))
	var pt := M.part(S, 2)
	# slat armour: three rails on stand-off stanchions
	var f0 := -hl * 0.86
	var f1 := hl * 0.52 if big else -hl * 0.02
	for s: float in [-1.0, 1.0]:
		var r := s * (hw + 0.34)
		for z: float in [1.0, 1.35, 1.7]:
			L.rod(pt, T, Vector3(f0, r, z), Vector3(f1, r, z), 0.035, st, 3)
		var n := 6 if big else 4
		for i in n:
			var f := lerpf(f0, f1, float(i) / float(n - 1))
			L.rod(pt, T, Vector3(f, r, 0.9), Vector3(f, r, 1.8), 0.035, dk, 3)
			L.rod(pt, T, Vector3(f, s * hw, 1.35), Vector3(f, r, 1.35), 0.03, dk, 3)
	if big:
		# dozer blade on two push arms
		L.bx(pt, T, hl + 0.35, hl + 0.6, -hw - 0.15, hw + 0.15, 0.25, 1.15, ru, Vector3(0.12, 0.0, 0.0))
		L.bx(pt, T, hl + 0.56, hl + 0.66, -hw - 0.15, hw + 0.15, 0.2, 0.34, st)
		for s: float in [-1.0, 1.0]:
			L.beam(pt, T, Vector3(hl - 0.7, s * (hw - 0.45), 0.75), Vector3(hl + 0.4, s * (hw - 0.45), 0.6), 0.16, 0.16, dk)
		# exhaust stack with a rain cap
		L.cylz(pt, T, -hl * 0.55, -hw + 0.3, roof, roof + 1.05, 0.11, dk, 6)
		L.cylz(pt, T, -hl * 0.55, -hw + 0.3, roof + 1.05, roof + 1.12, 0.17, st, 6)
		# drums on a rear roof rack
		for i in 3:
			L.cylz(pt, T, -hl * 0.82, -0.75 + i * 0.75, roof, roof + 0.62, 0.3, ru if i != 1 else st, 7)
		L.rod(pt, T, Vector3(-hl * 0.95, -1.2, roof + 0.4), Vector3(-hl * 0.95, 1.2, roof + 0.4), 0.03, dk, 3)
	else:
		# bull bar and winch drum
		for z: float in [0.7, 1.15]:
			L.rod(pt, T, Vector3(hl + 0.32, -hw + 0.1, z), Vector3(hl + 0.32, hw - 0.1, z), 0.06, st, 4)
		for s: float in [-1.0, 0.0, 1.0]:
			L.rod(pt, T, Vector3(hl + 0.32, s * (hw - 0.3), 0.5), Vector3(hl + 0.32, s * (hw - 0.3), 1.3), 0.05, st, 4)
			L.rod(pt, T, Vector3(hl - 0.2, s * (hw - 0.3), 0.8), Vector3(hl + 0.32, s * (hw - 0.3), 0.8), 0.05, dk, 3)
		L.cylr(pt, T, hl + 0.12, 0.92, -0.4, 0.4, 0.16, ru, 7)
		# two spare wheels flat on the rear roof
		for s: float in [-1.0, 1.0]:
			L.cylz(pt, T, -hl * 0.6, s * 0.62, roof, roof + 0.3, float(sp.wr) * 0.92, dk, 9)
			L.cylz(pt, T, -hl * 0.6, s * 0.62, roof + 0.3, roof + 0.33, float(sp.wr) * 0.45, st, 7)
		# snorkel
		L.rod(pt, T, Vector3(hl * 0.2, hw - 0.1, roof - 0.3), Vector3(hl * 0.2, hw - 0.1, roof + 0.95), 0.08, dk, 5)
		L.bx(pt, T, hl * 0.2 - 0.02, hl * 0.2 + 0.26, hw - 0.22, hw + 0.02, roof + 0.85, roof + 1.08, st)


## Human A's hull paint turned to Human B's khaki-brown (strike) or rust-brown (tactical). Lamps, glass and other
## strongly coloured pixels are left alone; the team mask is not touched.
static func repaint(cv, big: bool) -> void:
	var img: Image = cv.img
	var k := Vector3(1.16, 1.0, 0.74) if big else Vector3(1.2, 0.9, 0.66)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.6 or c.s > 0.42:
				continue
			img.set_pixel(x, y, Color(minf(c.r * k.x, 1.0), minf(c.g * k.y, 1.0), minf(c.b * k.z, 1.0), c.a))


static func apc(cv, k: int, fname: String, o: Vector2, big: bool, wreck := false, guns := false) -> void:
	var S: Array = []
	var T := M.pose(o, VEH.row_yaw(k))
	VEH.model(S, T, big, fname, wreck, false, guns)
	apc_kit(S, T, big, wreck)
	var Ss: Array = []
	VEH.model(Ss, T, big, fname, wreck, false, true)
	apc_kit(Ss, T, big, wreck)
	M.shadow(cv, Ss, o)
	M.render_z(cv, S, o, 31 + k)
	if not wreck:
		repaint(cv, big)
	if fname == "dome":
		VEH.dome(cv, o + Vector2(0, -4), 60.0 if big else 56.0, 28.0, 54.0)
