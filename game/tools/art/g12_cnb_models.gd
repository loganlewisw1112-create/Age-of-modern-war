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
const GR = preload("res://tools/art/g7_cn_gear.gd")
const CNS = preload("res://tools/art/g7_cn_soldiers.gd")
const VEH = preload("res://tools/art/g7_cn_vehicles.gd")

const W := 56
const HT := 46
const O := Vector2(26, 38)
## HD12 (docs/g12/HD12_CONTRACT.md): pixel density of the soldier drawing. 1.0 draws the normal sheet exactly as
## before (every product with HDK is exact at 1.0); the hi-def pass sets 2.0, which places the rig at twice the
## size, doubles every pixel offset, and turns on the hi-def detail (_hd_* helpers, section HD12 at the end).
static var HDK := 1.0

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
	return {"a": k * PI / 4.0, "o": o, "tilt": p.tilt, "bob": float(p.bob) * C.FIG_S * HDK, "lean": p.lean,
		"hip": 7.4 - float(p.crouch) * 3.4, "sc": C.FIG_S * HDK, "breath": p.breath, "dk": float(p.dark)}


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
	_dot(cv, int(round(q.x)), int(round(q.y)), _c(R, col))


## One art pixel: a single pixel on the normal sheet, an HDK x HDK block on the hi-def one (lamps, lenses, LEDs,
## brass, sparks: things that must read as strongly at half size).
static func _dot(cv, x: int, y: int, col: Color) -> void:
	if HDK > 1.0:
		cv.rect(x, y, int(HDK), int(HDK), col)
	else:
		cv.px(x, y, col)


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
	if REDRAW12.has(String(C.POSE_ALIAS.get(fname, fname))):
		_draw12(cv, id, kt, k, String(C.POSE_ALIAS.get(fname, fname)), o)
		return
	var R := rig(kt, k, fname, o)
	var front := C.depth(float(R.a), 1.0, 0.0) >= -0.05
	if front:
		_back(cv, R, id)
	if HDK > 1.0:
		_fig_hd(cv, kt, k, fname, o)   # FIG.draw's own parts at HDK, with the hi-def detail
	else:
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
	var hd: Vector3 = R.get("hd", Vector3.ZERO)
	var hc := C.fpt(R, float(R.lean) + 0.3 + hd.x, hd.y, float(R.hip) + 7.6 + float(R.breath) + hd.z)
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
					_dot(cv, int(round(e.x)), int(round(e.y)), _c(R, LENS))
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
				_dot(cv, int(round(hg.x)), int(round(hg.y)), _c(R, BRASS))                                                    # hinge bolts
		"pilot_a":   # white bone-dome with a cyan visor band
			C.blob(cv, hc + Vector2(0, -0.6 * Z), 2.3 * Z, C.ramp(_c(R, kt.helm)))
			if front:
				cv.line_v(hc + fwd * 1.5 * Z - side * 1.5 * Z, hc + fwd * 1.5 * Z + side * 1.5 * Z, _c(R, kt.visor))
				cv.line_v(hc + fwd * 1.5 * Z - side * 1.4 * Z + Vector2(0, HDK), hc + fwd * 1.5 * Z + side * 1.4 * Z + Vector2(0, HDK), _c(R, P.mul(kt.visor, 0.7)))
		"pilot_b":   # padded leather tanker helmet with ear rolls and goggles pushed up
			C.blob(cv, hc + Vector2(0, -0.3 * Z), 2.2 * Z, C.ramp(_c(R, kt.helm)))
			for i in 3:
				cv.line_v(hc + side * (i - 1) * 1.1 * Z + Vector2(0, -2.3 * Z), hc + side * (i - 1) * 1.3 * Z + Vector2(0, -0.6 * Z), _c(R, P.mul(kt.helm, 1.35)))
			for s: float in [-1.0, 1.0]:
				C.blob(cv, hc + side * s * 2.1 * Z + Vector2(0, 0.5 * Z), 0.8 * Z, C.ramp(_c(R, Color8(52, 40, 30))))
			if front:
				for s: float in [-1.0, 1.0]:
					var g := hc + fwd * 1.2 * Z + side * s * 0.8 * Z + Vector2(0, -1.5 * Z)
					_dot(cv, int(round(g.x)), int(round(g.y)), _c(R, LENS))
		"hardhat":   # white hard hat with a peak and a lamp
			var hh: Array = C.ramp(_c(R, WHITE))
			C.blob(cv, hc + Vector2(0, -1.3 * Z), 2.0 * Z, hh)
			cv.ellipse(hc.x + fwd.x * 0.8 * Z, hc.y - 0.6 * Z + fwd.y * 0.8 * Z, 2.7 * Z, 1.0 * Z, hh[1])
			C.blob(cv, hc + Vector2(0, -1.8 * Z), 1.6 * Z, hh)
			if front:
				var lp := hc + fwd * 1.5 * Z + Vector2(0, -1.6 * Z)
				_dot(cv, int(round(lp.x)), int(round(lp.y)), _c(R, Color8(255, 236, 170)))
	if HDK > 1.0:
		_hd_head(cv, R, kt, hc, front)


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
		"g7_fac_engineer":   # tool case in the hand, hi-vis bands (ANIM12 frames: the case hangs from the left hand)
			var cs: Vector3 = R.get("case", Vector3(1.9, -2.9, -0.4))
			_tb(cv, R, cs + Vector3(-0.7, 0, -1.0), cs + Vector3(0.7, 0, -1.0), 0.9, Color8(60, 66, 150))
			_ln(cv, R, cs, cs + Vector3(0, 0, 0.8), DARK)
			if front:
				_ln(cv, R, Vector3(1.9, -1.6, 2.6), Vector3(1.9, 1.6, 2.6), WHITE)
		"g7_b_fac_engineer":   # leather apron, torch (ANIM12 frames: the torch is in the left hand)
			if front:
				_tb(cv, R, Vector3(1.7, 0, 2.6), Vector3(1.9, 0, -2.6), 1.5, Color8(96, 66, 40))
			var tc: Vector3 = R.get("case", Vector3(1.4, -2.9, 0.4))
			_ln(cv, R, tc, tc + Vector3(2.0, 0, -0.4), BRASS)
			_px(cv, R, tc + Vector3(2.4, 0, -0.4), ARC)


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
	if HDK > 1.0:   # HD12: plate bolts and seams, then the whole model at HDK about the pivot
		_hd_plates(S)
		_hd_scale(S, HDK)
		_hd_scale(Ss, HDK)
	M.shadow(cv, Ss, o)
	M.render_z(cv, S, o, 31 + k)
	if not wreck:
		repaint(cv, big)
	if fname == "dome":
		VEH.dome(cv, o + Vector2(0, -4) * HDK, (60.0 if big else 56.0) * HDK, 28.0 * HDK, 54.0 * HDK)


# ------------------------------------------------------------------ ANIM12 (G12 slice 12): real poses
## The soldiers' moving, shooting, reloading, throwing, crawling and breathing frames, drawn from a jointed figure
## (two-bone legs and arms solved to where the feet and hands are put) instead of FIG.pose's tilt-and-shift.
## `idle` / `idle_0` stay on the FIG path, so the approved look at rest is byte-identical. Units are the rig's
## (1 unit = 1 px at FIG_S 1.0; hip 7.4 above the sole, ~17 units to the helmet top).
## Modelled on: the four walk key poses contact / down / passing / up and the run cycle's flight phase (Richard
## Williams' walk and run breakdown, as summarised in the Wikipedia "Walk cycle" article and Adobe's run-cycle
## guide); the rifle reload taken out of the shoulder muzzle-up, empty magazine out, fresh one seated (American
## Rifleman, "Understanding the Tactical Reload"); pump-shotgun loading through the port then racking the fore-end.
const REDRAW12 := ["idle_1", "walk_0", "walk_1", "walk_2", "walk_3", "walk_4", "walk_5", "run_0", "run_1", "run_2",
	"run_3", "run_4", "run_5", "fire_s", "fire_c", "reload_0", "reload_1", "throw_0", "throw_1", "crawl_0", "crawl_1"]
const THIGH := 3.72
const SHIN := 3.12
const UPPER := 2.8
const FORE := 2.7
## Walk: step length (foot to foot) in rig units. The planted foot moves back WALK_D / 3 per frame against the hip,
## so it stays put on the ground when the unit advances WALK_D / 3 per frame (a full cycle covers 2 x WALK_D).
const WALK_D := 4.6
const RUN_D := 6.0
const BRASSC := Color8(226, 190, 90)
const SHELL := Color8(186, 44, 36)
const NADE := Color8(78, 88, 64)


static func _rot(v: Vector3, th: float) -> Vector3:
	return Vector3(v.x * cos(th) - v.y * sin(th), v.x * sin(th) + v.y * cos(th), v.z)


## Two-bone solve: joint between a and b, bones l1 / l2, bent toward `pole`.
static func _ik(a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var ab := b - a
	var d := ab.length()
	if d < 0.001:
		return a + pole.normalized() * l1
	var u := ab / d
	if d >= l1 + l2 - 0.01:
		return a + u * (d * l1 / (l1 + l2))
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var pp := pole - u * pole.dot(u)
	if pp.length() < 0.001:
		pp = Vector3(1, 0, 0)
	return a + u * x + pp.normalized() * h


static func _foot(f: float, r: float, lift: float, pitch: float) -> Dictionary:
	return {"p": Vector3(f, r, 0.6 + lift), "pitch": pitch}


## The pose of frame `fname` for kit `kt`: hip height, lean, body sway and yaw, feet, hands, weapon ends, extras.
static func pose12(kt: Dictionary, fname: String) -> Dictionary:
	var wl: float = kt.get("wlen", 7.0)
	var kind := String(kt.get("weapon", "rifle"))
	var hz := 7.4
	var J := {"hz": hz, "lean": 0.0, "tilt": 0.0, "breath": 0.0, "sway": 0.0, "yaw": 0.0, "hd": Vector3.ZERO,
		"fr": _foot(0, 1.65, 0, 0), "fl": _foot(0, -1.65, 0, 0), "kpole": [Vector3(1, 0, 0), Vector3(1, 0, 0)],
		"flash": false, "fx": "", "shrug": 0.0}
	var L := 0.0
	var carry := func(J2: Dictionary, L2: float, h2: float) -> void:
		J2["rh"] = Vector3(L2 + 1.8, 1.4, h2 + 2.6)
		J2["lh"] = Vector3(L2 + 3.4, -0.6, h2 + 2.4)
		J2["wb"] = Vector3(L2 + 0.8, 1.6, h2 + 3.4)
		J2["wt"] = Vector3(L2 + 0.8 + wl * 0.85, -1.2, h2 + 1.4)
	var unarmed := kind == "none"
	if fname == "idle_1":   # breath in, weight onto the right leg, left knee eased, muzzle sagging, head turning
		hz -= 0.2
		J.breath = 0.5
		J.shrug = 0.4
		J.sway = 0.55
		J.fr = _foot(0, 1.65, 0, 0)
		J.fl = _foot(0.5, -1.75, 0, 0)
		J.hd = Vector3(0.1, 0.5, 0)
		J.yaw = 0.08
		carry.call(J, L, hz)
		J.wt += Vector3(0, 0.3, -0.6)
		J.lh += Vector3(0, 0.1, -0.3)
		if unarmed:
			J.rh = Vector3(L + 0.6, 2.9, hz + 1.0)
			J.lh = Vector3(L + 1.2, -2.9, hz + 1.3)
	elif fname.begins_with("walk_") or fname.begins_with("run_"):
		var run := fname.begins_with("run_")
		var i := int(fname.substr(4 if run else 5))
		var D := RUN_D if run else WALK_D
		var F: Array
		var LIFT: Array
		var PIT: Array
		var HIP: Array
		if run:   # contact, down (mid-stance), push-off, heel recovery, knee drive, reach
			F = [1.4, -0.7, -2.8, -2.0, 0.8, 2.6]
			LIFT = [0.0, 0.0, 0.5, 3.4, 2.6, 1.1]
			PIT = [0.25, 0.0, -0.7, -1.3, -0.4, 0.2]
			HIP = [-0.45, -0.85, 0.25]
			L = 1.6
		else:     # contact, down, up (passing), toe-off, swing back, swing through
			F = [D / 2.0, D / 6.0, -D / 6.0, -D / 2.0, -D / 6.0, D / 6.0]
			LIFT = [0.0, 0.0, 0.0, 0.45, 1.5, 0.7]
			PIT = [0.45, 0.0, 0.0, -0.6, -0.35, 0.15]
			HIP = [-0.3, -0.6, 0.2]
			L = 0.35
		var jr := i
		var jl := (i + 3) % 6
		J.fr = _foot(F[jr], 1.65, LIFT[jr], PIT[jr])
		J.fl = _foot(F[jl], -1.65, LIFT[jl], PIT[jl])
		hz += float(HIP[i % 3])
		var stance := 1.0 if i < 3 else -1.0
		J.sway = stance * (0.4 if run else 0.35) * [0.4, 1.0, 0.7][i % 3]
		var c := cos(TAU * i / 6.0)
		J.yaw = (0.32 if run else 0.2) * c        # right shoulder back while the right foot is ahead
		J.lean = L
		var bounce := (0.45 if run else 0.3) * cos(TAU * i / 3.0 + 0.6)
		if unarmed:   # free arms swing against the legs (run: elbows bent, pumping)
			var amp := 2.4 if run else 2.0
			J.rh = Vector3(L + 0.6 - amp * c, 2.8, hz + (2.8 + 0.6 * c if run else 1.2 + 0.35 * absf(c)))
			J.lh = Vector3(L + 0.6 + amp * c, -2.8, hz + (2.8 - 0.6 * c if run else 1.2 + 0.35 * absf(c)))
		elif run:     # port arms: rifle across the chest, muzzle up and left
			J.rh = Vector3(L + 1.6, 1.6, hz + 3.4 + bounce)
			J.lh = Vector3(L + 3.0, -0.8, hz + 4.6 + bounce)
			J.wb = Vector3(L + 0.4, 1.8, hz + 2.9 + bounce)
			J.wt = Vector3(L + 0.4 + wl * 0.75, -1.2, hz + 2.9 + wl * 0.45 + bounce)
		else:
			carry.call(J, L, hz)
			for key in ["rh", "lh", "wb", "wt"]:
				J[key] += Vector3(0, 0, bounce)
			J.wt += Vector3(0, 0, -0.5 * c)        # muzzle dips and lifts against the step
		J.hd = Vector3(0, -0.25 * c, 0)
	elif fname == "fire_s" or fname == "fire_c":   # shouldered, cheek on the stock, recoil into the shoulder
		var kneel := fname == "fire_c"
		if kneel:
			hz -= 1.9
			J.fr = _foot(-3.0, 1.8, 0.2, -1.2)
			J.fl = _foot(2.4, -1.7, 0, 0)
		else:
			hz -= 0.5
			J.fr = _foot(-1.4, 2.0, 0.15, -0.3)
			J.fl = _foot(1.8, -1.7, 0, 0)
		L = 0.5                                       # pushed back by the recoil (0.9 when settled)
		J.lean = L
		J.yaw = 0.15
		J.hd = Vector3(0.5, 0.6, -0.5)
		J.wb = Vector3(L - 0.9, 1.5, hz + 5.5)
		J.wt = J.wb + Vector3(wl, -0.9, 0.7)          # muzzle climb
		J.rh = J.wb + Vector3(1.6, -0.1, -0.6)
		J.lh = J.wb.lerp(J.wt, 0.58) + Vector3(0, -0.2, -0.4)
		J.flash = true
		J.fx = "brass"
		match kind:
			"jammer":
				J.flash = false
				J.fx = "jam"
			"none":
				J.flash = false
				J.fx = "torch"
				J.rh = Vector3(L + 3.6, 0.8, hz + 3.6)
				J.lh = Vector3(L + 3.0, -0.8, hz + 3.4)
				J.hd = Vector3(0.4, 0, -0.6)
			"launcher", "harpoon":
				J.fx = "puff"
	elif fname == "reload_0" or fname == "reload_1":
		var two := fname == "reload_1"
		hz -= 0.3
		J.fr = _foot(-1.0, 1.9, 0, 0)
		J.fl = _foot(1.4, -1.7, 0, 0)
		L = 0.4
		J.lean = L
		J.hd = Vector3(0.6, 0, -0.7) if not two else Vector3(0.4, 0.2, -0.3)
		match kind:
			"shotgun":
				if not two:   # rolled, shell thumbed into the loading port under the receiver
					J.wb = Vector3(L + 0.6, 1.2, hz + 3.8)
					J.wt = J.wb + Vector3(wl * 0.9, -0.8, wl * 0.15)
					J.lh = J.wb.lerp(J.wt, 0.35) + Vector3(0, -0.2, -1.2)
					J.fx = "shell"
				else:         # back in the shoulder, fore-end racked back, spent hull out to the right
					J.wb = Vector3(L - 0.9, 1.5, hz + 5.4)
					J.wt = J.wb + Vector3(wl, -0.9, 0.2)
					J.lh = J.wb.lerp(J.wt, 0.38) + Vector3(0, -0.2, -0.5)
					J.fx = "hull"
			"launcher":
				if not two:   # frame broken open, muzzle tipped down, a round held at the cylinder
					J.wb = Vector3(L + 1.0, 1.2, hz + 4.0)
					J.wt = J.wb + Vector3(wl * 0.75, -0.6, -wl * 0.5)
					J.lh = J.wb.lerp(J.wt, 0.4) + Vector3(0, -0.9, 0.8)
					J.fx = "round"
				else:         # swung shut, back up level
					J.wb = Vector3(L + 0.4, 1.0, hz + 4.6)
					J.wt = J.wb + Vector3(wl * 0.95, -0.7, wl * 0.1)
					J.lh = J.wb.lerp(J.wt, 0.55) + Vector3(0, -0.2, -0.4)
			"harpoon":
				if not two:   # muzzle up, a new barbed bolt pushed into the muzzle
					J.wb = Vector3(L + 1.2, 1.0, hz + 2.2)
					J.wt = J.wb + Vector3(wl * 0.5, -0.4, wl * 0.8)
					J.lh = J.wt + Vector3(0.1, -0.2, 1.4)
					J.fx = "bolt"
				else:         # at the hip, cranking the cable drum
					J.wb = Vector3(L + 0.6, 1.2, hz + 3.4)
					J.wt = J.wb + Vector3(wl * 0.9, -0.8, wl * 0.05)
					J.lh = J.wb.lerp(J.wt, 0.45) + Vector3(0, -1.4, -1.0)
					J.fx = "crank"
			"none":           # tool in the right hand, new gas cartridge from the belt, then fitted
				if not two:
					J.rh = Vector3(L + 2.4, 1.0, hz + 3.8)
					J.lh = Vector3(L + 0.8, -2.4, hz + 0.9)
				else:
					J.rh = Vector3(L + 3.0, 0.6, hz + 4.2)
					J.lh = Vector3(L + 3.3, -0.3, hz + 4.9)
				J.fx = "cart"
			_:                # box magazine (carbine, rifle, DMR, jammer battery)
				if not two:   # out of the shoulder, muzzle up, empty magazine pulled out and down
					J.wb = Vector3(L + 1.0, 1.0, hz + 3.0)
					J.wt = J.wb + Vector3(wl * 0.8, -0.6, wl * 0.55)
					J.lh = Vector3(L + 2.2, -1.4, hz + 1.4)
					J.fx = "mag_out"
				else:         # fresh magazine seated with the palm, muzzle coming down to the aim line
					J.wb = Vector3(L + 0.4, 1.0, hz + 4.3)
					J.wt = J.wb + Vector3(wl * 0.95, -0.7, wl * 0.2)
					J.lh = J.wb.lerp(J.wt, 0.45) + Vector3(0, 0, -1.5)
					J.fx = "mag_in"
		if not J.has("rh"):
			J.rh = J.wb.lerp(J.wt, 0.22) + Vector3(0, 0, -0.7)
	elif fname == "throw_0" or fname == "throw_1":
		var rel := fname == "throw_1"
		if not rel:   # wind-up: weight back, throwing arm cocked behind the head, off arm pointing at the target
			hz -= 0.4
			J.fl = _foot(2.4, -1.7, 0, 0.2)
			J.fr = _foot(-1.8, 1.9, 0, -0.2)
			L = -0.6
			J.yaw = 0.55
			J.rh = Vector3(L - 2.8, 2.3, hz + 7.4)
			J.lh = Vector3(L + 4.4, -1.4, hz + 5.8)
			J.fx = "nade_hand"
		else:         # follow-through: weight on the front leg, arm whipped down across the body, back foot dragged
			hz -= 0.9
			J.fl = _foot(2.0, -1.5, 0, 0)
			J.fr = _foot(-1.2, 1.2, 0.8, -0.9)
			L = 1.8
			J.yaw = -0.45
			J.rh = Vector3(L + 3.2, -0.8, hz + 2.4)
			J.lh = Vector3(L - 0.6, -2.6, hz + 2.8)
			J.fx = "nade_fly"
		J.lean = L
		J.sway = -0.3 if rel else 0.35
		J.wb = Vector3(L - 2.0, 1.9, hz + 5.8)       # slung behind the right shoulder, muzzle down
		J.wt = Vector3(L - 2.3, 2.1, hz + 5.8 - wl * 0.85)
		J.hd = Vector3(0.2, -0.2, 0) if not rel else Vector3(0.3, 0, -0.3)
	elif fname == "crawl_0" or fname == "crawl_1":   # low crawl: elbow forward with the opposite knee drawn up
		var s := 1.0 if fname == "crawl_0" else -1.0
		J.tilt = 1.5
		J.hd = Vector3(-0.6, 0, 0)
		J["rh"] = Vector3(0.6, 2.4, hz + 9.8) if s > 0 else Vector3(0.8, 2.6, hz + 5.4)
		J["lh"] = Vector3(0.8, -2.6, hz + 5.4) if s > 0 else Vector3(0.6, -2.4, hz + 9.8)
		J["apole"] = [Vector3(0.6, 1.0, -0.2), Vector3(0.6, -1.0, -0.2)]
		var drawn := _foot(0.6, -s * 2.8, 2.2, 0)
		var straight := _foot(0.4, s * 1.5, 0, 0)
		J.fr = straight if s > 0 else drawn
		J.fl = drawn if s > 0 else straight
		J.kpole = [Vector3(0.2, 1.0, 0.5), Vector3(0.2, -1.0, 0.5)]
		J.sway = 0.35 * s
		var hand: Vector3 = J.rh
		J.wb = Vector3(0.9, 1.6, hand.z - 4.6)
		J.wt = J.wb + Vector3(0, -0.4, wl)
		if s < 0:
			J.wb = Vector3(0.9, 1.9, hz + 3.0)
			J.wt = J.wb + Vector3(0, -0.2, wl)
	J.hz = hz
	J.lean = J.get("lean", L)
	if not J.has("rh"):
		carry.call(J, float(J.lean), hz)
	return J


static func rig12(J: Dictionary, k: int, o: Vector2) -> Dictionary:
	var a := k * PI / 4.0
	var R := {"a": a, "o": o, "tilt": J.tilt, "bob": 0.0, "lean": J.lean, "hip": J.hz, "sc": C.FIG_S * HDK,
		"breath": J.breath, "dk": 1.0, "hd": J.hd}
	R.o = o + C.sdir(a + PI / 2.0) * float(J.sway) * C.FIG_S * HDK
	return R


static func _draw12(cv, id: String, kt: Dictionary, k: int, fname: String, o: Vector2) -> void:
	var J := pose12(kt, fname)
	var R := rig12(J, k, o)
	if id == "g7_fac_engineer" or id == "g7_b_fac_engineer":   # case / torch follows the left hand
		var lh: Vector3 = J.lh
		R["case"] = lh - Vector3(0, 0, float(J.hz)) + (Vector3(0, 0, -0.2) if id == "g7_fac_engineer" else Vector3(-0.4, 0, 0))
	var front := C.depth(float(R.a), 1.0, 0.0) >= -0.05
	if front:
		_back(cv, R, id)
	_fig12(cv, kt, J, R, o)
	if not front:
		_back(cv, R, id)
	_head(cv, R, kt)
	_front(cv, R, id, front)
	_fx12(cv, kt, J, R)


## FIG.draw's parts (same tubes, radii, colours and depth order) on the solved joints.
static func _fig12(cv, kit: Dictionary, J: Dictionary, R: Dictionary, o: Vector2) -> void:
	var Z: float = C.FIG_S * HDK
	var suit: Array = C.ramp(kit.suit)
	var suit_d: Array = C.ramp(P.mul(kit.suit, 0.9))
	var plate: Array = C.ramp(kit.plate)
	var boot: Array = C.ramp(kit.boot)
	var web: Array = C.ramp(kit.get("web", FIG.WEB))
	var glove: Array = C.ramp(kit.get("glove", kit.boot))
	var helm: Array = C.ramp(kit.get("helm", kit.plate))
	var team: Array = C.ramp(Color8(152, 152, 152))
	var hz: float = J.hz
	var lean: float = J.lean
	var yaw: float = J.yaw
	var br: float = J.breath
	var bulk: float = kit.get("bulk", 2.5)
	var lying := absf(float(J.tilt)) > 1.2
	C.ground_shadow(cv, o + Vector2(0, 0.5 * HDK), (7.8 if lying else 5.0) * Z, (2.6 if lying else 2.0) * Z)
	var sway: float = J.sway
	var parts: Array = []
	var kp: Array = J.kpole
	for s: float in [-1.0, 1.0]:
		var ft: Dictionary = J.fr if s > 0 else J.fl
		var fp: Vector3 = ft.p - Vector3(0, sway, 0)
		var hipj := Vector3(0, s * 1.15, hz)
		var knee := _ik(hipj, fp, THIGH, SHIN, kp[0] if s > 0 else kp[1])
		var pit: float = ft.pitch
		var toe := fp + Vector3(1.3 * cos(pit), 0, -0.2 + 1.3 * sin(pit))
		parts.append({"d": C.fdep(R, knee.x, s * 1.2), "k": "leg", "s": s, "a": hipj, "b": knee, "c": fp, "t": toe})
	parts.append({"d": C.fdep(R, 0, 0), "k": "torso"})
	parts.append({"d": C.fdep(R, lean * 0.7 + 1.2, 0), "k": "plate"})
	parts.append({"d": C.fdep(R, lean * 0.5 - 2.3, 0), "k": "pack"})
	parts.append({"d": C.fdep(R, lean + 0.3, 0) + 0.02, "k": "head"})
	var ap: Array = J.get("apole", [Vector3(-0.4, 0.7, -1.0), Vector3(-0.4, -0.7, -1.0)])
	for s: float in [-1.0, 1.0]:
		var hand: Vector3 = J.rh if s > 0 else J.lh
		parts.append({"d": C.fdep(R, (lean + hand.x) * 0.5, s * 2.3) + 0.01, "k": "arm", "s": s, "hand": hand,
			"pole": ap[0] if s > 0 else ap[1]})
	var wb: Vector3 = J.get("wb", Vector3.ZERO)
	var wt: Vector3 = J.get("wt", Vector3.ZERO)
	parts.append({"d": C.fdep(R, (wb.x + wt.x) * 0.5, wb.y) + 0.03, "k": "weapon"})
	parts.sort_custom(func(x, y): return x.d < y.d)
	for q in parts:
		match String(q.k):
			"leg":
				var s: float = q.s
				var a := C.fpt(R, q.a.x, q.a.y, q.a.z)
				var b := C.fpt(R, q.b.x, q.b.y, q.b.z)
				var c := C.fpt(R, q.c.x, q.c.y, q.c.z)
				var toe := C.fpt(R, q.t.x, q.t.y, q.t.z)
				C.tube(cv, a, b, 1.08 * Z, suit)
				var tp: Vector3 = (q.a as Vector3).lerp(q.b, 0.55) + Vector3(0, s * 0.9, 0)
				C.blob(cv, C.fpt(R, tp.x, tp.y, tp.z), 0.62 * Z, suit_d)   # thigh pocket
				C.tube(cv, b, c, 0.88 * Z, suit)
				C.blob(cv, C.fpt(R, q.b.x + 0.25, q.b.y, q.b.z), 0.75 * Z, plate)   # knee pad
				C.tube(cv, c, toe, 0.8 * Z, boot)
				C.blob(cv, c, 0.85 * Z, boot)
				if HDK > 1.0:
					_hd_leg(cv, a, b, c, toe, suit, boot, plate, Z)
			"torso":
				var sh := [_rot(Vector3(lean, -2.2, hz + 4.6 + br * 0.8), yaw), _rot(Vector3(lean, 2.2, hz + 4.6 + br * 0.8), yaw)]
				C.tube(cv, C.fpt(R, 0, 0, hz + 0.6), C.fpt(R, lean * 0.5, 0, hz + 2.2), 1.75 * Z, suit)
				C.tube(cv, C.fpt(R, lean * 0.6, 0, hz + 2.6), C.fpt(R, lean, 0, hz + 4.1 + br * 0.6), (bulk + br * 0.3) * 0.88 * Z, suit)
				C.tube(cv, C.fpt(R, sh[0].x, sh[0].y, sh[0].z), C.fpt(R, sh[1].x, sh[1].y, sh[1].z), 1.05 * Z, suit)
				C.tube(cv, C.fpt(R, lean * 0.1, -1.8, hz + 0.7), C.fpt(R, lean * 0.1, 1.8, hz + 0.7), 0.62 * Z, web)
				for s: float in [-1.0, 1.0]:
					var pd := _rot(Vector3(lean, s * 2.5, hz + 4.9 + float(J.shrug)), yaw)
					C.blob(cv, C.fpt(R, pd.x, pd.y, pd.z), 0.8 * Z, plate)
				if HDK > 1.0:
					_hd_torso(cv, R, kit, lean, hz, yaw, 1.0)
			"plate":
				C.tube(cv, C.fpt(R, lean * 0.7 + 1.0, 0, hz + 2.0), C.fpt(R, lean * 0.9 + 1.0, 0, hz + 4.3 + br * 0.6), (1.55 + br * 0.2) * Z, plate)
				for r: float in [-1.25, 0.0, 1.25]:
					C.blob(cv, C.fpt(R, lean * 0.7 + 2.35, r, hz + 2.0), 0.6 * Z, web)
				GR.chest(cv, R, kit)
				if HDK > 1.0:
					_hd_plate(cv, R, kit, lean, hz, br, 1.0)
			"pack":
				GR.pack(cv, R, kit)
				if HDK > 1.0:
					_hd_pack(cv, R, kit, lean, hz, 1.0)
				if kit.has("rc") and C.depth(float(R.a), 1.0, 0.0) < 0.2:
					var pp := C.fpt(R, lean * 0.5 - 2.6, 0, hz + 4.4)
					cv.rect(int(pp.x) - int(HDK), int(pp.y), 2 * int(HDK), 2 * int(HDK), kit.rc)
			"head":
				var hd: Vector3 = J.hd
				C.blob(cv, C.fpt(R, lean + 0.1 + hd.x * 0.4, hd.y * 0.4, hz + 5.7 + br * 0.6), 0.85 * Z, suit_d)
				var hc := C.fpt(R, lean + 0.3 + hd.x, hd.y, hz + 7.6 + br + hd.z)
				if String(kit.get("head", "sealed")) == "sealed":
					C.blob(cv, hc + Vector2(0, 0.3 * Z), 2.2 * Z, suit)
					C.tube(cv, hc + Vector2(-0.6 * Z, -1.2 * Z), hc + Vector2(0.6 * Z, -1.2 * Z), 0.9 * Z, helm)
				else:
					C.blob(cv, hc, 2.1 * Z, helm)
					C.tube(cv, C.fpt(R, lean + 0.3 + hd.x, hd.y - 2.0, hz + 6.6 + hd.z), C.fpt(R, lean + 0.3 + hd.x, hd.y + 2.0, hz + 6.6 + hd.z),
						0.5 * Z, C.ramp(P.mul(kit.get("helm", kit.plate), 0.72)))
				GR.head(cv, R, kit, hc, false)
			"arm":
				var s: float = q.s
				var sh := _rot(Vector3(lean, s * 2.8, hz + 4.5 + float(J.shrug)), yaw)
				var hd: Vector3 = q.hand
				var el := _ik(sh, hd, UPPER, FORE, q.pole)
				var a := C.fpt(R, sh.x, sh.y, sh.z)
				var e := C.fpt(R, el.x, el.y, el.z)
				var hp := C.fpt(R, hd.x, hd.y, hd.z)
				C.tube(cv, a, e, 0.92 * Z, suit)
				C.blob(cv, a.lerp(e, 0.4), 0.98 * Z, team, true)
				C.tube(cv, e, hp, 0.82 * Z, suit)
				C.blob(cv, e, 0.62 * Z, plate)
				C.blob(cv, hp, 0.8 * Z, glove)
				if HDK > 1.0:
					_hd_arm(cv, a, e, hp, suit, glove, plate, Z)
			"weapon":
				if J.has("wb"):
					GR.weapon(cv, kit, C.fpt(R, wb.x, wb.y, wb.z), C.fpt(R, wt.x, wt.y, wt.z), bool(J.flash), Z)
					if HDK > 1.0:
						_hd_gun(cv, kit, C.fpt(R, wb.x, wb.y, wb.z), C.fpt(R, wt.x, wt.y, wt.z), Z, 1.0)


## Loose things: the magazine in the hand, brass, shells, the grenade in flight, jammer pulse, torch arc.
static func _fx12(cv, kit: Dictionary, J: Dictionary, R: Dictionary) -> void:
	var Z: float = C.FIG_S * HDK
	var lh: Vector3 = J.lh
	var rh: Vector3 = J.rh
	var wb: Vector3 = J.get("wb", Vector3.ZERO)
	var wt: Vector3 = J.get("wt", Vector3.ZERO)
	var P3 := func(v: Vector3) -> Vector2: return C.fpt(R, v.x, v.y, v.z)
	var gm: Array = C.ramp(GR.GUNM)
	match String(J.fx):
		"brass":   # case flicked out to the right of the receiver
			var b: Vector2 = P3.call(wb.lerp(wt, 0.3) + Vector3(0.6, 2.4, 1.2))
			_dot(cv, int(b.x), int(b.y), BRASSC)
			_dot(cv, int(b.x) + int(HDK), int(b.y), P.mul(BRASSC, 0.8))
		"jam":     # jammer pulse: three arcs ahead of the emitter
			var fwd := C.sdir(float(R.a))
			var side := C.sdir(float(R.a) + PI / 2.0)
			var m: Vector2 = P3.call(wt)
			for j in 3:
				var rr := (2.0 + j * 1.8) * Z
				for t in 7:
					var u := (t - 3) / 3.0
					var pp: Vector2 = m + fwd * (rr * (1.0 - 0.25 * u * u)) + side * (rr * 0.8 * u)
					cv.px(int(pp.x), int(pp.y), Color(GR.JAM, 0.95 - j * 0.2))
			_dot(cv, int(m.x), int(m.y), GR.WHITE)
		"puff":    # launch gas
			var d: Vector2 = (P3.call(wt) - P3.call(wb)).normalized()
			C.blob(cv, P3.call(wt) + d * 2.4 * Z, 1.3 * Z, C.ramp(Color8(196, 192, 178)))
		"torch":   # welding / cutting arc at the tool tip, sparks
			var tip: Vector2 = P3.call(rh + Vector3(1.6, 0, 0.3))
			cv.line_v(P3.call(rh), tip, STEEL)
			C.blob(cv, tip, 1.1 * Z, [ARC, ARC, WHITE, WHITE, WHITE])
			for v in [Vector2(2, 1), Vector2(-2, 2), Vector2(3, -1), Vector2(1, 3), Vector2(-1, -2)]:
				_dot(cv, int(tip.x + v.x * HDK), int(tip.y + v.y * HDK), Color8(255, 226, 120))
		"mag_out":   # empty magazine in the left hand, mouth up
			C.tube(cv, P3.call(lh + Vector3(0.2, 0, 0.5)), P3.call(lh + Vector3(0.6, 0, -1.2)), 0.5 * Z, gm)
		"mag_in":    # fresh magazine pushed up into the well, brass round on top
			C.tube(cv, P3.call(lh), P3.call(lh + Vector3(0.1, 0, 1.2)), 0.5 * Z, gm)
			var t: Vector2 = P3.call(lh + Vector3(0.1, 0, 1.3))
			_dot(cv, int(t.x), int(t.y), BRASSC)
		"shell":
			C.tube(cv, P3.call(lh + Vector3(0, 0, 0.3)), P3.call(lh + Vector3(0.5, 0, 0.6)), 0.45 * Z, C.ramp(SHELL))
			var t: Vector2 = P3.call(lh + Vector3(-0.1, 0, 0.25))
			_dot(cv, int(t.x), int(t.y), BRASSC)
		"hull":      # spent hull in the air to the right
			var h: Vector2 = P3.call(wb.lerp(wt, 0.3) + Vector3(0.2, 3.0, 2.0))
			_dot(cv, int(h.x), int(h.y), SHELL)
			_dot(cv, int(h.x), int(h.y) + int(HDK), BRASSC)
		"round":     # 40 mm round held at the open cylinder
			C.blob(cv, P3.call(lh + Vector3(0.3, 0, 0.5)), 0.7 * Z, C.ramp(NADE))
			var t: Vector2 = P3.call(lh + Vector3(0.3, 0, 1.1))
			_dot(cv, int(t.x), int(t.y), BRASSC)
		"bolt":      # barbed bolt going into the muzzle
			cv.line_v(P3.call(lh + Vector3(0, 0, 0.8)), P3.call(wt), Color8(200, 204, 196))
			C.blob(cv, P3.call(lh + Vector3(0, 0, 1.0)), 0.55 * Z, C.ramp(GR.WHITE))
		"crank":     # winding handle on the cable drum
			var c: Vector2 = P3.call(wb.lerp(wt, 0.45) + Vector3(0, -0.6, -0.4))
			cv.line_v(c, P3.call(lh), STEEL)
			C.blob(cv, P3.call(lh), 0.5 * Z, C.ramp(RUST))
		"cart":      # gas cartridge in the left hand, tool in the right
			C.tube(cv, P3.call(lh + Vector3(0, 0, -0.3)), P3.call(lh + Vector3(0, 0, 0.9)), 0.6 * Z, C.ramp(RUST))
			cv.line_v(P3.call(rh), P3.call(rh + Vector3(1.6, 0, 0.6)), STEEL)
		"nade_hand":
			C.blob(cv, P3.call(rh + Vector3(-0.3, 0, 0.5)), 0.75 * Z, C.ramp(NADE))
		"nade_fly":  # released at the top of the arc, now ahead and climbing, with a faint streak
			var g: Vector3 = Vector3(float(J.lean) + 6.6, 0.2, float(J.hz) + 8.6)
			C.blob(cv, P3.call(g), 0.75 * Z, C.ramp(NADE))
			cv.line_v(P3.call(g - Vector3(2.2, 0, 1.0)), P3.call(g - Vector3(0.9, 0, 0.4)), Color(0.86, 0.86, 0.8, 0.55))


# ------------------------------------------------------------------ HD12: the hi-def sheet (HDK = 2)
## The old-rig frames (idle, crouch, prone, fire_p, wounded, die_*, act_*) at HDK: FIG.draw's own parts, poses,
## radii, colours and depth order (g7_cn_fig.gd, which is shared and not edited), placed by the same rig at
## C.FIG_S * HDK, plus the hi-def detail on each part. At HDK 1 the normal sheet still calls FIG.draw itself.
static func _fig_hd(cv, kit: Dictionary, k: int, fname: String, o: Vector2) -> void:
	var p := FIG.pose(fname)
	if p.act >= 0:
		p.merge(kit.get("act_pose", {}), true)
	var Z: float = C.FIG_S * HDK
	var dk: float = p.dark
	var suit: Array = C.ramp(FIG._dk(kit.suit, dk))
	var suit_d: Array = C.ramp(FIG._dk(P.mul(kit.suit, 0.9), dk))
	var plate: Array = C.ramp(FIG._dk(kit.plate, dk))
	var boot: Array = C.ramp(FIG._dk(kit.boot, dk))
	var web: Array = C.ramp(FIG._dk(kit.get("web", FIG.WEB), dk))
	var glove: Array = C.ramp(FIG._dk(kit.get("glove", kit.boot), dk))
	var helm: Array = C.ramp(FIG._dk(kit.get("helm", kit.plate), dk))
	var team: Array = C.ramp(Color8(152, 152, 152))
	var crouch: float = p.crouch
	var hz: float = 7.4 - crouch * 3.4
	var lean: float = p.lean
	var bulk: float = kit.get("bulk", 2.5)
	var R := {"a": k * PI / 4.0, "o": o, "tilt": p.tilt, "bob": float(p.bob) * Z, "lean": lean, "hip": hz, "sc": Z}
	var lying := absf(float(p.tilt)) > 1.2
	C.ground_shadow(cv, o + Vector2(0, 0.5 * HDK), (7.8 if lying else 5.0) * Z, (2.6 if lying else 2.0) * Z)
	var parts: Array = []
	for s in [-1.0, 1.0]:
		var off: float = p.sw * sin(p.ph + (0.0 if s > 0 else PI))
		var lift: float = maxf(0.0, cos(p.ph + (0.0 if s > 0 else PI))) * p.sw * 0.22
		var foot := Vector3(off, s * 1.65, 0.6 + lift)
		var knee := Vector3(off * 0.5 + crouch * 2.8 + 0.3, s * 1.6, hz * 0.5 + lift * 0.5)
		parts.append({"d": C.fdep(R, knee.x, s * 1.2), "k": "leg", "s": s, "a": Vector3(0, s * 1.15, hz), "b": knee, "c": foot})
	parts.append({"d": C.fdep(R, 0, 0), "k": "torso"})
	parts.append({"d": C.fdep(R, lean * 0.7 + 1.2, 0), "k": "plate"})
	parts.append({"d": C.fdep(R, lean * 0.5 - 2.3, 0), "k": "pack"})
	parts.append({"d": C.fdep(R, lean + 0.3, 0) + 0.02, "k": "head"})
	var wl: float = kit.get("wlen", 7.0)
	var h: Dictionary = FIG._hands(String(p.arms), lean, hz, wl, FIG.s_phase(p), false)
	if p.act >= 0:
		h.merge(GR.act_hands(kit, lean, hz, int(p.act), wl), true)
	for s in [-1.0, 1.0]:
		var hand: Vector3 = h.rh if s > 0 else h.lh
		parts.append({"d": C.fdep(R, (lean + hand.x) * 0.5, s * 2.3) + 0.01, "k": "arm", "s": s, "hand": hand})
	var wb: Vector3 = h.wb
	var wt: Vector3 = h.wt
	parts.append({"d": C.fdep(R, (wb.x + wt.x) * 0.5, wb.y) + 0.03, "k": "weapon", "wb": wb, "wt": wt,
		"ground": String(p.arms) == "limp"})
	parts.sort_custom(func(x, y): return x.d < y.d)
	for q in parts:
		match String(q.k):
			"leg":
				var s: float = q.s
				var a := C.fpt(R, q.a.x, q.a.y, q.a.z)
				var b := C.fpt(R, q.b.x, q.b.y, q.b.z)
				var c := C.fpt(R, q.c.x, q.c.y, q.c.z)
				var toe := C.fpt(R, q.c.x + 1.3, q.c.y, q.c.z - 0.2)
				C.tube(cv, a, b, 1.08 * Z, suit)
				C.blob(cv, C.fpt(R, q.b.x * 0.45, s * 2.15, hz * 0.72), 0.62 * Z, suit_d)
				C.tube(cv, b, c, 0.88 * Z, suit)
				C.blob(cv, C.fpt(R, q.b.x + 0.25, q.b.y, q.b.z), 0.75 * Z, plate)
				C.tube(cv, c, toe, 0.8 * Z, boot)
				C.blob(cv, c, 0.85 * Z, boot)
				_hd_leg(cv, a, b, c, toe, suit, boot, plate, Z)
			"torso":
				C.tube(cv, C.fpt(R, 0, 0, hz + 0.6), C.fpt(R, lean * 0.5, 0, hz + 2.2), 1.75 * Z, suit)
				C.tube(cv, C.fpt(R, lean * 0.6, 0, hz + 2.6), C.fpt(R, lean, 0, hz + 4.1), bulk * 0.88 * Z, suit)
				C.tube(cv, C.fpt(R, lean, -2.2, hz + 4.6), C.fpt(R, lean, 2.2, hz + 4.6), 1.05 * Z, suit)
				C.tube(cv, C.fpt(R, lean * 0.1, -1.8, hz + 0.7), C.fpt(R, lean * 0.1, 1.8, hz + 0.7), 0.62 * Z, web)
				for s in [-1.0, 1.0]:
					C.blob(cv, C.fpt(R, lean, s * 2.5, hz + 4.9), 0.8 * Z, plate)
				_hd_torso(cv, R, kit, lean, hz, 0.0, dk)
			"plate":
				C.tube(cv, C.fpt(R, lean * 0.7 + 1.0, 0, hz + 2.0), C.fpt(R, lean * 0.9 + 1.0, 0, hz + 4.3), 1.55 * Z, plate)
				for r in [-1.25, 0.0, 1.25]:
					C.blob(cv, C.fpt(R, lean * 0.7 + 2.35, r, hz + 2.0), 0.6 * Z, web)
				GR.chest(cv, R, kit)
				_hd_plate(cv, R, kit, lean, hz, 0.0, dk)
			"pack":
				GR.pack(cv, R, kit)
				_hd_pack(cv, R, kit, lean, hz, dk)
				if kit.has("rc") and C.depth(float(R.a), 1.0, 0.0) < 0.2:
					var pp := C.fpt(R, lean * 0.5 - 2.6, 0, hz + 4.4)
					cv.rect(int(pp.x) - int(HDK), int(pp.y), 2 * int(HDK), 2 * int(HDK), kit.rc)
			"head":
				C.blob(cv, C.fpt(R, lean + 0.1, 0, hz + 5.7), 0.85 * Z, suit_d)
				var hc := C.fpt(R, lean + 0.3, 0, hz + 7.6 + float(p.breath))
				if String(kit.get("head", "sealed")) == "sealed":
					C.blob(cv, hc + Vector2(0, 0.3 * Z), 2.2 * Z, suit)
					C.tube(cv, hc + Vector2(-0.6 * Z, -1.2 * Z), hc + Vector2(0.6 * Z, -1.2 * Z), 0.9 * Z, helm)
				else:
					C.blob(cv, hc, 2.1 * Z, helm)
					C.tube(cv, C.fpt(R, lean + 0.3, -2.0, hz + 6.6), C.fpt(R, lean + 0.3, 2.0, hz + 6.6), 0.5 * Z,
						C.ramp(FIG._dk(P.mul(kit.get("helm", kit.plate), 0.72), dk)))
				GR.head(cv, R, kit, hc, false)
			"arm":
				var s: float = q.s
				var sh := Vector3(lean, s * 2.8, hz + 4.5)
				var hd: Vector3 = q.hand
				var el := (sh + hd) * 0.5 + Vector3(-0.4, s * 0.7, -1.0)
				var a := C.fpt(R, sh.x, sh.y, sh.z)
				var e := C.fpt(R, el.x, el.y, el.z)
				var hp := C.fpt(R, hd.x, hd.y, hd.z)
				C.tube(cv, a, e, 0.92 * Z, suit)
				C.blob(cv, a.lerp(e, 0.4), 0.98 * Z, team, true)
				C.tube(cv, e, hp, 0.82 * Z, suit)
				C.blob(cv, e, 0.62 * Z, plate)
				C.blob(cv, hp, 0.8 * Z, glove)
				_hd_arm(cv, a, e, hp, suit, glove, plate, Z)
			"weapon":
				var R2 := R
				if bool(q.ground):
					R2 = R.duplicate()
					R2.tilt = 0.0
				var pb := C.fpt(R2, q.wb.x, q.wb.y, q.wb.z)
				var pt := C.fpt(R2, q.wt.x, q.wt.y, q.wt.z)
				GR.weapon(cv, kit, pb, pt, bool(p.flash), Z)
				_hd_gun(cv, kit, pb, pt, Z, dk)
	if p.act >= 0:
		FIG.act_fx(cv, R, kit, int(p.act), h)
	if int(p.nade) >= 0:
		var g: Vector3 = h.rh + (Vector3(1.6, 0.0, 0.6) if int(p.nade) == 1 else Vector3(-0.3, 0.0, 0.4))
		C.blob(cv, C.fpt(R, g.x, g.y, g.z), 0.75 * Z, C.ramp(Color8(78, 88, 64)))


## Shadow-side normal of a screen segment (light from the upper left, as C.lit_index).
static func _shn(a: Vector2, b: Vector2) -> Vector2:
	var d := b - a
	if d.length() < 0.01:
		return Vector2(0.78, 0.62).normalized()
	var n := Vector2(-d.y, d.x).normalized()
	return n if n.dot(Vector2(0.78, 0.62)) >= 0.0 else -n


## A line across a limb at p, square to its direction d.
static func _across(cv, p: Vector2, d: Vector2, half: float, col: Color) -> void:
	var u := d.normalized() if d.length() > 0.01 else Vector2(1, 0)
	var n := Vector2(-u.y, u.x)
	cv.line_v(p - n * half, p + n * half, col)


## Leg: a dark edge down the shadow side of thigh and shin (so the near leg reads over the far one), a lit seam
## down the front of the thigh, cloth bunched above the knee, the knee pad's lit face and strap, the crease behind
## the knee, boot cuff, laces, heel and a dark sole.
static func _hd_leg(cv, a: Vector2, b: Vector2, c: Vector2, toe: Vector2, suit: Array, boot: Array, plate: Array, Z: float) -> void:
	var n1 := _shn(a, b)
	var n2 := _shn(b, c)
	var u1 := (b - a).normalized() if a.distance_to(b) > 0.01 else Vector2(0, 1)
	cv.line_v(a.lerp(b, 0.2) + n1 * 0.9 * Z, b + n1 * 0.85 * Z, suit[1])
	cv.line_v(b.lerp(c, 0.2) + n2 * 0.7 * Z, c + n2 * 0.65 * Z, suit[1])
	cv.line_v(a.lerp(b, 0.12) - n1 * 0.45 * Z, a.lerp(b, 0.5) - n1 * 0.45 * Z, suit[3])
	var m := a.lerp(b, 0.72)
	cv.line_v(m + n1 * 0.1 * Z, m + n1 * 0.7 * Z + u1 * 0.35 * Z, suit[1])               # fold above the knee
	cv.px(int(b.x + n2.x * 0.6 * Z), int(b.y + n2.y * 0.6 * Z), suit[0])                  # knee crease
	_across(cv, c.lerp(b, 0.22), b - c, 0.8 * Z, boot[1])                                  # boot cuff
	var f := (toe - c)
	var fl := f.normalized() if f.length() > 0.01 else Vector2(1, 0)
	cv.px(int(c.x + f.x * 0.35), int(c.y + f.y * 0.35 - 0.55 * Z), boot[4])                 # laces
	cv.px(int(c.x + f.x * 0.65), int(c.y + f.y * 0.65 - 0.45 * Z), boot[3])
	cv.line_v(c - fl * 0.7 * Z + Vector2(0, 0.7 * Z), toe + fl * 0.3 * Z + Vector2(0, 0.6 * Z), Color8(22, 18, 14))   # sole


## Arm: shadow-side edges on both segments, dark hems on the team armband (the band stays the team colour),
## elbow crease, sleeve cuff at the wrist, glove knuckle highlight and the gap of the thumb.
static func _hd_arm(cv, a: Vector2, e: Vector2, hp: Vector2, suit: Array, glove: Array, plate: Array, Z: float) -> void:
	var n1 := _shn(a, e)
	var n2 := _shn(e, hp)
	cv.line_v(a.lerp(e, 0.2) + n1 * 0.8 * Z, e + n1 * 0.75 * Z, suit[1])
	cv.line_v(e + n2 * 0.7 * Z, hp.lerp(e, 0.25) + n2 * 0.65 * Z, suit[1])
	var u := (e - a).normalized() if a.distance_to(e) > 0.01 else Vector2(0, 1)
	var m := a.lerp(e, 0.4)
	_across(cv, m + u * 1.0 * Z, e - a, 0.85 * Z, suit[0])
	_across(cv, m - u * 1.0 * Z, e - a, 0.85 * Z, suit[0])
	cv.px(int(e.x + n1.x * 0.5 * Z), int(e.y + n1.y * 0.5 * Z), plate[0])                   # elbow crease
	_across(cv, hp.lerp(e, 0.3), hp - e, 0.7 * Z, suit[1])                                   # cuff
	var g := (hp - e).normalized() if e.distance_to(hp) > 0.01 else Vector2(1, 0)
	cv.px(int(hp.x + g.x * 0.45 * Z - 0.2 * Z), int(hp.y + g.y * 0.45 * Z - 0.3 * Z), glove[4])   # knuckles


## Torso: shoulder straps of the load harness, belt buckle, two belt pouches and the canteen at the back hip.
static func _hd_torso(cv, R: Dictionary, kit: Dictionary, lean: float, hz: float, yaw: float, dk: float) -> void:
	var Z: float = R.sc
	var web: Array = C.ramp(FIG._dk(kit.get("web", FIG.WEB), dk))
	for s: float in [-1.0, 1.0]:
		var top := _rot(Vector3(lean, s * 1.5, hz + 5.1), yaw)
		var fr := _rot(Vector3(lean * 0.8 + 1.5, s * 1.3, hz + 3.0), yaw)
		var bk := _rot(Vector3(lean * 0.6 - 1.7, s * 1.3, hz + 2.4), yaw)
		cv.line_v(C.fpt(R, top.x, top.y, top.z), C.fpt(R, fr.x, fr.y, fr.z), web[1])
		cv.line_v(C.fpt(R, top.x, top.y, top.z), C.fpt(R, bk.x, bk.y, bk.z), web[1])
		var pc := C.fpt(R, lean * 0.1 + 0.5, s * 1.95, hz + 0.5)
		C.blob(cv, pc, 0.55 * Z, web)
		cv.line_v(pc + Vector2(-0.5 * Z, -0.35 * Z), pc + Vector2(0.5 * Z, -0.35 * Z), web[0])   # pouch flap
	var cn := C.fpt(R, lean * 0.1 - 1.5, 1.5, hz + 0.3)
	C.blob(cv, cn, 0.6 * Z, C.ramp(FIG._dk(Color8(74, 78, 62), dk)))                          # canteen
	if C.depth(float(R.a), 1.0, 0.0) > -0.3:
		var bu := C.fpt(R, lean * 0.1 + 1.75, 0, hz + 0.7)
		_dot(cv, int(bu.x), int(bu.y), FIG._dk(BRASS, dk))                                    # belt buckle


## Chest plate: bolts at the top corners, a lit top edge, flaps over the three magazine pouches with the magazine
## floor plates showing, and a dark lower edge.
static func _hd_plate(cv, R: Dictionary, kit: Dictionary, lean: float, hz: float, br: float, dk: float) -> void:
	if C.depth(float(R.a), 1.0, 0.0) < -0.2:
		return
	var plate: Array = C.ramp(FIG._dk(kit.plate, dk))
	var web: Array = C.ramp(FIG._dk(kit.get("web", FIG.WEB), dk))
	cv.line_v(C.fpt(R, lean * 0.9 + 1.9, -0.9, hz + 4.9 + br * 0.6), C.fpt(R, lean * 0.9 + 1.9, 0.9, hz + 4.9 + br * 0.6), plate[4])
	for s: float in [-1.0, 1.0]:
		var bt := C.fpt(R, lean * 0.9 + 2.2, s * 1.0, hz + 4.3 + br * 0.6)
		cv.px(int(bt.x), int(bt.y), plate[0])
		cv.px(int(bt.x) - 1, int(bt.y) - 1, plate[4])
	for r: float in [-1.25, 0.0, 1.25]:
		var a := C.fpt(R, lean * 0.7 + 2.45, r - 0.45, hz + 2.55)
		var b := C.fpt(R, lean * 0.7 + 2.45, r + 0.45, hz + 2.55)
		cv.line_v(a, b, web[0])
		var m := C.fpt(R, lean * 0.7 + 2.45, r, hz + 2.85)
		cv.px(int(m.x), int(m.y), C.ramp(FIG._dk(GR.GUNM, dk))[3])
	cv.line_v(C.fpt(R, lean * 0.7 + 2.3, -1.2, hz + 1.25), C.fpt(R, lean * 0.7 + 2.3, 1.2, hz + 1.25), plate[0])


## Pack (seen from behind): top flap, two compression straps with buckles.
static func _hd_pack(cv, R: Dictionary, kit: Dictionary, lean: float, hz: float, dk: float) -> void:
	if C.depth(float(R.a), 1.0, 0.0) > 0.2:
		return
	var web: Array = C.ramp(FIG._dk(kit.get("web", FIG.WEB), dk))
	var bx := lean * 0.5 - 2.2
	cv.line_v(C.fpt(R, bx - 1.5, -1.3, hz + 4.3), C.fpt(R, bx - 1.5, 1.3, hz + 4.3), web[0])
	for s: float in [-1.0, 1.0]:
		cv.line_v(C.fpt(R, bx - 1.6, s * 0.8, hz + 4.3), C.fpt(R, bx - 1.6, s * 0.8, hz + 1.6), web[1])
		var b := C.fpt(R, bx - 1.6, s * 0.8, hz + 2.6)
		cv.px(int(b.x), int(b.y), FIG._dk(BRASS, dk))


## Head extras over each helmet style: helmet edge and crown highlights, lens glints, mask valve, filter ribs,
## a two-row welding slit, goggles, and a face (eyes, brow, nose) under the hard hat.
static func _hd_head(cv, R: Dictionary, kt: Dictionary, hc: Vector2, front: bool) -> void:
	var Z: float = R.sc
	var a: float = R.a
	var fwd := C.sdir(a)
	var side := C.sdir(a + PI / 2.0)
	var dk: float = R.get("dk", 1.0)
	var W8 := FIG._dk(Color8(236, 238, 230), dk)
	var DK8 := FIG._dk(Color8(24, 24, 22), dk)
	match String(kt.get("hs", "")):
		"brim":
			var hm: Array = C.ramp(_c(R, HELM_H))
			for i in 13:   # dark underside along the front of the brim
				var t := PI * i / 12.0
				var q := Vector2(hc.x + cos(t) * 3.4 * Z, hc.y - 1.0 * Z + sin(t) * 1.4 * Z)
				cv.px(int(q.x), int(q.y), hm[0])
			cv.line_v(hc + Vector2(-1.2 * Z, -2.9 * Z), hc + Vector2(0.4 * Z, -3.3 * Z), hm[4])   # crown light
			if front:
				for s: float in [-1.0, 1.0]:
					var e := hc + fwd * 1.7 * Z + side * s * 0.8 * Z + Vector2(0, 0.3 * Z)
					cv.px(int(round(e.x)), int(round(e.y)), W8)                                   # lens glint
					var fc := hc + fwd * 1.3 * Z + side * s * 1.5 * Z + Vector2(0, 1.9 * Z)
					_across(cv, fc, Vector2(0, 1), 0.6 * Z, DK8)                               # filter rib
				var v := hc + fwd * 1.9 * Z + Vector2(0, 1.4 * Z)
				C.blob(cv, v, 0.45 * Z, C.ramp(_c(R, Color8(40, 40, 38))))                     # exhale valve
				cv.px(int(v.x), int(v.y), _c(R, STEEL))
		"weld":
			if front:
				var fp := hc + fwd * 1.2 * Z + Vector2(0, 0.5 * Z)
				cv.line_v(fp - side * 1.0 * Z + Vector2(0, -0.6 * Z + 1), fp + side * 1.0 * Z + Vector2(0, -0.6 * Z + 1), _c(R, P.mul(kt.visor, 0.62)))
				cv.line_v(fp - side * 0.8 * Z + Vector2(0, -1.6 * Z), fp + side * 0.8 * Z + Vector2(0, -1.6 * Z), _c(R, Color8(70, 70, 72)))   # shield top edge
				cv.line_v(fp - side * 0.5 * Z + Vector2(0, 1.9 * Z), fp + side * 0.5 * Z + Vector2(0, 1.9 * Z), DK8)
			else:
				cv.line_v(hc - fwd * 0.6 * Z + Vector2(-1.0 * Z, -0.2 * Z), hc - fwd * 0.6 * Z + Vector2(1.0 * Z, -0.2 * Z), _c(R, WEB_F))   # head strap
		"pilot_a":
			cv.line_v(hc + Vector2(-1.3 * Z, -2.2 * Z), hc + Vector2(-0.2 * Z, -2.6 * Z), W8)
			if front:
				var g := hc + fwd * 1.5 * Z - side * 1.0 * Z
				cv.px(int(g.x), int(g.y), W8)
		"pilot_b":
			var st := C.ramp(_c(R, Color8(52, 40, 30)))
			cv.line_v(hc - side * 2.1 * Z + Vector2(0, -1.0 * Z), hc + side * 2.1 * Z + Vector2(0, -1.0 * Z), st[1])   # goggle strap
			if front:
				for s: float in [-1.0, 1.0]:
					var g := hc + fwd * 1.2 * Z + side * s * 0.8 * Z + Vector2(0, -1.5 * Z)
					cv.px(int(round(g.x)) + 1, int(round(g.y)), W8)
		"hardhat":
			var hh: Array = C.ramp(_c(R, WHITE))
			cv.line_v(hc + Vector2(-1.0 * Z, -3.2 * Z), hc + Vector2(1.0 * Z, -3.2 * Z), hh[4])  # ridge
			cv.line_v(hc + Vector2(-2.4 * Z, -0.6 * Z), hc + Vector2(2.4 * Z, -0.6 * Z), hh[1])   # peak edge
			if front:
				var fc := hc + fwd * 1.3 * Z + Vector2(0, 0.6 * Z)
				for s: float in [-1.0, 1.0]:
					var ey := fc + side * s * 0.6 * Z
					cv.px(int(ey.x), int(ey.y), DK8)                                            # eyes
				cv.line_v(fc - side * 0.9 * Z + Vector2(0, -0.45 * Z), fc + side * 0.9 * Z + Vector2(0, -0.45 * Z), _c(R, Color8(120, 88, 66)))   # brow
				cv.px(int(fc.x + fwd.x * 0.5 * Z), int(fc.y + 0.6 * Z), _c(R, Color8(200, 156, 124)))   # nose
				cv.line_v(fc - side * 0.4 * Z + Vector2(0, 1.3 * Z), fc + side * 0.4 * Z + Vector2(0, 1.3 * Z), _c(R, Color8(110, 76, 60)))   # mouth


## Weapon parts on top of GR.weapon's shapes: butt pad and stock comb, pistol grip and trigger guard, top rail,
## ejection port, magazine floor plate, handguard slots, front sight, muzzle device and a sling; per kind the
## shotgun's fore-end ridges and side-saddle shells, the DMR's scope glass and turret, the launcher's chambers,
## the harpoon's barbs and the jammer's lit LED.
static func _hd_gun(cv, kit: Dictionary, wb: Vector2, wt: Vector2, Z: float, dk: float) -> void:
	var kind := String(kit.get("weapon", "rifle"))
	if kind == "none" or wb.distance_to(wt) < 0.5:
		return
	var d := (wt - wb).normalized()
	var n := Vector2(-d.y, d.x)
	if n.y < 0.0:
		n = -n
	var gp: Array = C.ramp(FIG._dk(GR.GUNM, dk))
	var rp: Array = C.ramp(FIG._dk(GR.METAL, dk))
	var po: Array = C.ramp(FIG._dk(GR.POLY, dk))
	var at := func(t: float) -> Vector2: return wb.lerp(wt, t)
	var sling := FIG._dk(Color8(70, 56, 40), dk)
	match kind:
		"shotgun":
			_across(cv, wb, d, 0.6 * Z, gp[0])
			C.tube(cv, at.call(0.3) + n * 0.3 * Z, at.call(0.26) + n * 1.2 * Z, 0.28 * Z, gp)
			var wd: Array = C.ramp(FIG._dk(GR.WOOD, dk))
			for t: float in [0.58, 0.63, 0.68]:
				_across(cv, at.call(t) + n * 0.7 * Z, d, 0.45 * Z, wd[0])
			for i in 3:
				var sp: Vector2 = at.call(0.3 + i * 0.05) - n * 0.1 * Z
				cv.px(int(sp.x), int(sp.y), FIG._dk(SHELL, dk))
			cv.line_v(at.call(0.3) - n * 0.45 * Z, at.call(0.95) - n * 0.45 * Z, rp[4])   # rib
		"dmr":
			_across(cv, wb, d, 0.65 * Z, gp[0])
			cv.line_v(wb - n * 0.4 * Z, at.call(0.2) - n * 0.4 * Z, po[4])
			C.tube(cv, at.call(0.33) + n * 0.3 * Z, at.call(0.29) + n * 1.2 * Z, 0.28 * Z, gp)
			var ob: Vector2 = at.call(0.56) - n * 0.9 * Z
			_dot(cv, int(ob.x), int(ob.y), FIG._dk(Color8(160, 220, 255), dk))
			cv.px(int(ob.x), int(ob.y), FIG._dk(Color8(236, 248, 255), dk))
			var tu: Vector2 = at.call(0.42) - n * 1.45 * Z
			cv.px(int(tu.x), int(tu.y), gp[3])
			C.blob(cv, wt, 0.4 * Z, gp)
		"launcher":
			var dr: Vector2 = at.call(0.42) + n * 0.5 * Z
			for i in 4:
				var ang := TAU * i / 4.0 + 0.4
				cv.px(int(dr.x + cos(ang) * 0.7 * Z), int(dr.y + sin(ang) * 0.55 * Z), gp[0])
			C.tube(cv, at.call(0.62) + n * 0.4 * Z, at.call(0.6) + n * 1.3 * Z, 0.28 * Z, gp)   # fore grip
			cv.px(int(at.call(0.2).x), int((at.call(0.2) - n * 0.9 * Z).y), rp[4])
		"harpoon":
			var tip: Vector2 = wt + d * 2.0 * Z
			for s: float in [-1.0, 1.0]:
				cv.line_v(tip - d * 0.2 * Z, tip - d * 1.0 * Z + n * s * 0.6 * Z, FIG._dk(Color8(200, 204, 196), dk))
			cv.line_v(at.call(0.45) + n * 0.8 * Z, at.call(0.8), FIG._dk(GR.NET, dk))
		"jammer":
			var led: Vector2 = at.call(0.55)
			_dot(cv, int(led.x), int(led.y), FIG._dk(GR.JAM, dk))
			for t: float in [0.2, 0.3, 0.4]:
				_across(cv, at.call(t), d, 0.4 * Z, gp[0])
		_:   # carbine / rifle
			_across(cv, wb, d, 0.6 * Z, gp[0])                                          # butt pad
			cv.line_v(wb - n * 0.35 * Z, at.call(0.22) - n * 0.35 * Z, po[4])           # stock comb
			C.tube(cv, at.call(0.3) + n * 0.3 * Z, at.call(0.26) + n * 1.25 * Z, 0.28 * Z, gp)   # pistol grip
			var tg: Vector2 = at.call(0.37) + n * 0.85 * Z
			cv.px(int(tg.x), int(tg.y), gp[0])                                          # trigger guard
			cv.line_v(at.call(0.24) - n * 0.45 * Z, at.call(0.66) - n * 0.45 * Z, rp[4])   # top rail
			cv.line_v(at.call(0.33), at.call(0.39), gp[0])                              # ejection port
			var mb: Vector2 = at.call(0.42) + n * 1.55 * Z
			_across(cv, mb, n, 0.4 * Z, gp[0])                                          # magazine floor plate
			for t: float in [0.56, 0.62, 0.68]:
				var sl: Vector2 = at.call(t)
				cv.px(int(sl.x), int(sl.y), gp[0])                                      # handguard slots
			cv.line_v(at.call(0.7), at.call(0.7) - n * 0.75 * Z, gp[0])                 # front sight
			C.blob(cv, wt, 0.36 * Z, gp)                                                # muzzle device
	if kind != "launcher" and kind != "jammer":
		var mid: Vector2 = at.call(0.34) + n * 1.9 * Z
		cv.line_v(at.call(0.06) + n * 0.4 * Z, mid, sling)
		cv.line_v(mid, at.call(0.66) + n * 0.5 * Z, sling)


## HD12 APCs: every world point of the built model (faces, centres, decals) scaled by k about the pivot, so the
## model renders at k times the size on a cell k times the size (the same as building it k times larger).
static func _hd_scale(S: Array, k: float) -> void:
	for p in S:
		p.sum = p.sum * k
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = w[i] * k
			fc.w = w
			fc.c = fc.c * k
		for d in p.dec:
			if d.has("a"):
				d.a = d.a * k
			if d.has("b"):
				d.b = d.b * k
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = dw[i] * k
				d.w = dw


## HD12 APC surface detail (metres, before scaling): a bolt head (dark, with a lit neighbour toward the light) in
## from each corner of every armour plate over 0.4 m2, and a panel seam across the middle of every four-sided plate
## over 1.3 m2. Shown only while the plate faces the camera. Glass and team-colour faces stay clean.
static func _hd_plates(S: Array) -> void:
	var lit := Vector3(-0.05, 0.035, 0.0)
	for p in S:
		var add: Array = []
		for fc in p.f:
			if bool(fc.team) or bool(fc.glass):
				continue
			var w: PackedVector3Array = fc.w
			if w.size() < 3 or w.size() > 8:
				continue
			var ar := Vector3.ZERO
			for i in w.size():
				ar += w[i].cross(w[(i + 1) % w.size()])
			var area := ar.length() * 0.5
			if area < 0.4:
				continue
			var rp: Array = fc.rp
			var c: Vector3 = fc.c
			var n: Vector3 = fc.n
			for i in w.size():
				var q: Vector3 = w[i] + (c - w[i]).normalized() * 0.16 + n * 0.01
				add.append({"k": "px", "a": q, "col": rp[0], "team": false, "n": n})
				add.append({"k": "px", "a": q + lit, "col": rp[4], "team": false, "n": n})
			if w.size() == 4 and area > 1.3:
				var e0: Vector3 = (w[0] + w[1]) * 0.5 + n * 0.01
				var e1: Vector3 = (w[2] + w[3]) * 0.5 + n * 0.01
				if e0.distance_to(e1) < (w[1] - w[2]).length():
					e0 = (w[1] + w[2]) * 0.5 + n * 0.01
					e1 = (w[3] + w[0]) * 0.5 + n * 0.01
				add.append({"k": "line", "a": e0, "b": e1, "col": rp[0], "n": n})
		p.dec.append_array(add)
