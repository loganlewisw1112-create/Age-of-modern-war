extends SceneTree
## G12 timber (wood12v; rebuilt by wood12pv2 for the timber polish): game sprites of the three timber gatherer vehicles,
## drawn from the posed game models (tools/art/g12_wood_units_models.gd, on the owner-approved designs of 2026-12-06,
## docs/g12/WOOD_DESIGNS.md): a_timber_harwarder (Human A), b_feller_skidder (Human B), x_log_truck (Shadow, at 0.82).
##
## What the game shows (presentation/view/wood12_anim.gd picks it from the vehicle's w12 state):
##   cut     one work cycle per log, by the sim's cut progress cp (0..1): the harwarder head grips the tree, saws, the
##           tree falls, it is delimbed, the crane swings the log onto the bunk and sets it on the next free slot; the
##           log truck's grapple saw does the same; the feller-skidder fells, swings back and lays the stem in its
##           rear grapple. The load grows by one log each cycle.
##   unload  one log per cycle by the sim's unload progress up (0..1): the crane takes the top log off the load,
##           lifts it clear, swings it out and lays it on the pile beside the vehicle (pick 0.35, drop 0.75, as the
##           sim's wood12.contract); the feller-skidder lowers and drops its whole hitch once.
##   haul    wheels or tracks turning with the load on board; off / park: the same with the cab empty.
## Every load count is drawn. The sheet holds the body frames (no logs on board); a layer atlas holds:
##   log layers   the load of n logs (n = 1..max) as it shows over the vehicle without a crane in front of it;
##   front layers the crane pixels that are in front of a full load, per frame (only where the crane is clear of the
##                load's box, so they are in front of any smaller load too);
##   crane layers per frame and count where the crane works at the load itself (setting a log down, taking one off):
##                exactly the pixels that differ between the true picture and body + log layer.
## Checks (the run fails, writes nothing, when one fails): crane clearance (boom, knuckle, head or grapple, carried
## log and held tree against cab, gate, stakes, bunks, wheels, pillar, the load on board and the ground) printed as
## the worst value per vehicle; the step every crane point moves from frame to frame against STEP_LIMIT; and the
## layered picture against the true render for sampled counts in every facing (the overlap check).
##   godot --headless --path . -s tools/art/g12_wood_units.gd -- [--out=<abs dir>] [--base=<abs dir>]
##       [--contact=<abs dir>] [--only=hw,fs,lt] [--fast] [--info]
## --fast: normal sheets only, no hi-def, for trying poses (never for the game). --info: print the crane rest poses,
## bunk slots and drop points and quit. Prints "G12_WOOD_UNITS ..." lines and one RESULT line.
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const G7Anim = preload("res://tools/art/g7_anim.gd")
const GEN = preload("res://tools/gen_art.gd")
const H = preload("res://tools/art/g6_lib.gd")
const L = preload("res://tools/art/g12_lib.gd")
const R = preload("res://tools/art/g12_roster.gd")
const V = preload("res://tools/art/g61_anim_veh.gd")
const WU = preload("res://tools/art/g12_wood_units_models.gd")

const GROUP := "g12_wood_units"
const OUT := "res://assets/art/g12_wood_units/"
const KEYS := ["hw", "fs", "lt"]
const IDS := {"hw": "a_timber_harwarder", "fs": "b_feller_skidder", "lt": "x_log_truck"}
const NAMES := {"hw": "TIMBER HARWARDER", "fs": "FELLER-SKIDDER", "lt": "LOG TRUCK"}
## Draw scale: the log truck at 0.82 like the other Shadow Coalition trucks (tools/art/g12_rb_xwheel_models.gd).
const SCALE := {"hw": 1.0, "fs": 1.0, "lt": 0.82}
const MOVE_N := 6
## Logs on board when full (rules_g12_land.json timber max) and the length of each work cycle's keyframe table (table
## units; the frames themselves are spread over it by _times, wood12pv3).
const MAXL := {"hw": 12, "fs": 10, "lt": 8}
const NCUT := {"hw": 20, "fs": 24, "lt": 20}
const NUNL := {"hw": 24, "fs": 8, "lt": 20}
## The sim's phase points (wood12.contract): the log leaves the load at PICK, lands on the pile at DROP.
const PICK := 0.35
const DROP_PH := 0.75
## Most a crane point (knee, rotator, grip, either end of a carried log) may move between two frames, metres at draw
## scale (0.5 m is about 5 px on the normal sheet). wood12pv3: the owner wants every crane "smoooth"; the frames of a
## cycle are spread by motion (_times) so no step passes STEP_TARGET, and the check fails over STEP_LIMIT.
const STEP_LIMIT := 0.5
const STEP_TARGET := 0.46
## Frames per table unit given to moments with no crane motion (grip closing, saw cutting, a tree falling).
const CMIN := 0.5
## Overlap check: most pixels a layered picture may differ from the true render in one cell (outline pixels where
## the crane edge meets a log are darkened a little differently).
const MISMATCH_LIMIT := 24
## Crane for the IK: [pillar top (hull frame), main boom length, outer boom with extension min, max, boom width].
const CR := {"hw": [Vector3(0.38, 0.0, 2.55), 3.0, 2.4, 5.4, 0.3], "lt": [Vector3(-0.4, 0.0, 2.95), 2.2, 1.6, 3.8, 0.26]}
## Where each vehicle crane lays a log at the yard: the log's centre in the vehicle frame (metres, model scale, nose
## +x), lying along x. The building draws the pile there from the drop phase on.
## wood12pv7 (rev12c): the release is above the full yard pile (A top 2.11 m, X top 2.22 m in the building frame),
## the carried log's underside at least 0.1 m over it; the yard building draws the log dropping into its slot.
const DROP := {"hw": Vector3(-2.6, -3.3, 2.45), "lt": Vector3(-2.4, -3.0, 3.11)}
## Frames derived in image space by the kit from the idle cell, not drawn from the model.
const DERIVED := ["recoil", "damaged"]
## Density being drawn: 1 = normal sheet, 2 = hi-def sheet.
static var HDK := 1
## One pixel right / down in world metres (hi-def pixel decals become 2 x 2, as tools/art/g12_borers.gd).
const PX_R := Vector3(0.0625, -0.0625, 0.0)
const PX_D := Vector3(0.0, 0.0, -1.0 / 9.8)
static var FAST := false
static var FAILS: Array = []


func _init() -> void:
	var out_dir := OUT
	var base_dir := ""
	var contact := ""
	var info := false
	var only: Array = KEYS.duplicate()
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--out="):
			out_dir = s.substr(6).replace("\\", "/").trim_suffix("/") + "/"
		elif s.begins_with("--base="):
			base_dir = s.substr(7).replace("\\", "/").trim_suffix("/") + "/"
		elif s.begins_with("--contact="):
			contact = s.substr(10)
		elif s.begins_with("--only="):
			only = Array(s.substr(7).split(","))
		elif s == "--fast":
			FAST = true
		elif s == "--info":
			info = true
	if info:
		_info()
		quit(0)
		return
	var t0 := Time.get_ticks_msec()
	for key in KEYS:   # geometry checks first: no picture is drawn from a pose that fails
		if only.has(key):
			_geo_checks(String(key))
	if not FAILS.is_empty():
		_finish(1)
		return
	var out := {"images": {}, "manifest": {"version": 2, "tile": [64, 32], "group": GROUP,
		"_note": "G12 timber gatherer vehicles (wood12v, wood12pv2). Generated by tools/art/g12_wood_units.gd from the approved wood designs.",
		"g7_detail_level": C.DL.duplicate(true)}}
	for key in KEYS:
		if only.has(key):
			_vehicle(out, String(key))
	G7Anim.apply(out)
	if base_dir != "":
		_clear(base_dir)
		print("G12_WOOD_UNITS base=%s files=%d" % [base_dir, int(GEN.save(out, base_dir))])
	for key in KEYS:
		if only.has(key):
			_anim12(out, String(key))
	if not FAST:
		for key in KEYS:
			if only.has(key):
				_hd_sheet(out, String(key))
	for key in KEYS:
		if only.has(key):
			_layers(out, String(key))
			print("G12_WOOD_UNITS %s layers done t=%ds" % [IDS[key], (Time.get_ticks_msec() - t0) / 1000])
	if not FAILS.is_empty():
		_finish(1)
		return
	_clear(out_dir)
	var files := int(GEN.save(out, out_dir))
	print("G12_WOOD_UNITS group=%s dir=%s files=%d t=%ds" % [GROUP, out_dir, files, (Time.get_ticks_msec() - t0) / 1000])
	if contact != "":
		_contact(out, contact, only)
	_finish(0)


func _finish(code: int) -> void:
	for f in FAILS:
		print("G12_WOOD_UNITS FAIL %s" % String(f))
	print("G12_WOOD_UNITS RESULT %s fails=%d" % ["pass" if FAILS.is_empty() else "fail", FAILS.size()])
	quit(code if FAILS.is_empty() else 1)


static func _clear(dir: String) -> void:
	var root := ProjectSettings.globalize_path(dir)
	DirAccess.make_dir_recursive_absolute(root)
	for sub in ["units", "wrecks", "icons"]:
		var d := DirAccess.open(root.path_join(sub))
		if d != null:
			for fn in d.get_files():
				if fn.ends_with(".png"):
					d.remove(fn)


# ------------------------------------------------------------------ small maths
## Local point q pitched (nose up) then yawed, as M._rot does (no roll, no offset).
static func _rt(q: Vector3, yaw: float, pitch: float) -> Vector3:
	var f := q.x * cos(pitch) - q.z * sin(pitch)
	var z := q.x * sin(pitch) + q.z * cos(pitch)
	return Vector3(f * cos(yaw) - q.y * sin(yaw), f * sin(yaw) + q.y * cos(yaw), z)


## Eased 0..1: even speed in the middle, a gentle start and stop over the first and last fifth (the fastest step is
## 1.25 x the average, against 1.57 x for a sine ease).
static func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	var r := 0.2
	var v := 1.0 / (1.0 - r)
	if u < r:
		return 0.5 * v * u * u / r
	if u > 1.0 - r:
		return 1.0 - 0.5 * v * (1.0 - u) * (1.0 - u) / r
	return v * (u - r * 0.5)


static func _lang(a: float, b: float, u: float) -> float:
	return a + wrapf(b - a, -PI, PI) * u


const IK_RATIO := 0.9
## Knee K and tip Wt in the crane frame for the rotator at radius rad, height z above the pillar top: a main boom of
## fixed length from the boom foot and an outer boom whose extension runs out with the reach, knee up.
static func ik(key: String, rad: float, z: float) -> Array:
	var cr: Array = CR[key]
	var l1: float = cr[1]
	var B := Vector3(0.0, 0.0, 0.22)
	var dv := Vector2(rad, z - B.z)
	var d := dv.length()
	var l2 := clampf(d * IK_RATIO, float(cr[2]), float(cr[3]))   # wood12pv3: 0.9 (was 0.62) keeps the knee high, main boom over the gate
	l2 = maxf(l2, maxf(d - l1 + 0.05, l1 - d + 0.05))
	if l2 > float(cr[3]) + 0.001 or d < 0.3:
		FAILS.append("%s crane cannot reach rad %.2f z %.2f" % [key, rad, z])
		l2 = float(cr[3])
	var ca := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * maxf(0.01, d)), -1.0, 1.0)
	var ph := atan2(dv.y, dv.x) + acos(ca)
	return [B + Vector3(cos(ph) * l1, 0.0, sin(ph) * l1), Vector3(rad, 0.0, z)]


## Cylindrical rotator pose [slew, radius, z (body), log/head yaw ld (body)] of a body-frame rotator point.
static func cyl_of(key: String, w: Vector3, ld: float) -> Array:
	var p0: Vector3 = CR[key][0]
	return [atan2(w.y - p0.y, w.x - p0.x), Vector2(w.x - p0.x, w.y - p0.y).length(), w.z, ld]


## Body-frame rotator point of a cylindrical pose.
static func at_of(key: String, c: Array) -> Vector3:
	var p0: Vector3 = CR[key][0]
	return Vector3(p0.x + cos(float(c[0])) * float(c[1]), p0.y + sin(float(c[0])) * float(c[1]), float(c[2]))


## Writes the crane keys of a model pose (sl, K, Wt, hyaw) for cylindrical pose c.
static func crane_keys(key: String, a: Dictionary, c: Array) -> void:
	var p0: Vector3 = CR[key][0]
	var kw := ik(key, float(c[1]), float(c[2]) - p0.z)
	a["sl"] = float(c[0])
	a["K"] = kw[0]
	a["Wt"] = kw[1]
	a["hyaw"] = wrapf(float(c[3]) - float(c[0]), -PI, PI)


# ------------------------------------------------------------------ work cycles
## Keyframes of each work cycle: [frame, changes]. Every keyframe carries the values of the one before it, plus its
## changes. Position: "c" = [slew, radius, z, ld] about the crane pillar (harwarder: the rotator; log truck: the grip
## point in the jaws; ld = the head or log heading in the hull frame), or "slot" = lift above the log slot the crane
## works on this count (per count), or "slotz" = that slot's spot at an absolute height. Between keyframes every
## number is eased (sl and ld the short way round); words (hlog, tree ...) come from the earlier keyframe.
## "pc": how the frames from here on are drawn: "none" body + log layer + front layer; "bare" the body without crane,
## log layer and a crane layer per count; "body" body with crane + log layer + front layer + a fix layer per count;
## "nol" body + a layer per count (the feller's hitch going down). "kofs": slot worked = load + kofs. "lofs": logs on
## board drawn = load + lofs (after the log is set down but before the sim counts it).
static var _KF := {}
## Feller-skidder head poses: at the tree, and carried (rest, driving).
const FS_TREE := {"sw": 0.0, "Km": Vector3(2.35, 0.5, 3.1), "Wr": Vector3(3.55, 0.42, 1.86), "hpitch": 0.0}
const FS_LIFT := {"Km": Vector3(2.4, 0.5, 3.5), "Wr": Vector3(3.5, 0.42, 2.5)}
## Harwarder: slew of the tree spot, rest (hover over the front of the load) and the hover with a log (clear of gate).
const HW_TREE_SL := PI * 0.72
const HW_REST := [PI, 2.6, 3.45, PI]
const HW_HLOG := [PI, 3.6, 3.9, PI]   # wood12pv3: 3.6 (was 3.25): the log's front end clears the gate
## The yard rest (models YARD_REST): slewed right, head upright beside the vehicle.
const HW_YARD := [PI * 0.5, 2.4, 3.15, PI * 0.5]
## Log truck: the grip point at rest and with a log over the bunk, the tree spot slew and radius, the cut height.
const LT_REST := [PI, 1.1, 2.8, PI]
const LT_HLOG := [PI, 1.0, 3.3, PI]
const LT_TREE_SL := PI * 0.75
const LT_TREE_R := 4.0
const LT_CUT_Z := 2.62


static func _dir(a: float) -> Vector3:
	return Vector3(cos(a), sin(a), 0.0)


## Tree spot (hull frame, ground) and the spot the crowns lie at.
static func tree_spot(key: String) -> Vector3:
	var p0: Vector3 = CR[key][0] if CR.has(key) else Vector3.ZERO
	match key:
		"hw":
			return Vector3(p0.x, p0.y, 0.0) + _dir(HW_TREE_SL) * (4.4 + 0.28)
		"lt":
			return Vector3(p0.x, p0.y, 0.0) + _dir(LT_TREE_SL) * LT_TREE_R
	return Vector3.ZERO


static func slash_spot(key: String) -> Vector3:
	var p0: Vector3 = CR[key][0]
	if key == "hw":
		return Vector3(p0.x, p0.y, 0.0) + _dir(HW_TREE_SL) * (4.4 + 2.2)
	return tree_spot(key) + _dir(LT_TREE_SL) * 3.7


static func cycle(key: String, kind: String) -> Array:
	var ck := key + kind
	if _KF.has(ck):
		return _KF[ck]
	var raw: Array = []
	match key + "_" + kind:
		"hw_cut":
			var tc := [HW_TREE_SL, 4.4, 1.65, HW_TREE_SL]
			raw = [
				[0, {"c": HW_REST, "tilt": -PI * 0.5, "grip": 0.0, "saw": 0.0, "dust": 0.0, "feed": 0.0, "hlog": "", "tree": 6.5,
					"stub": 0.0, "slash": 1.0, "pc": "none", "kofs": 0, "lofs": 0, "ks": 0}],
				[1.5, {"c": [PI * 0.8, 4.0, 3.9, PI * 0.8], "tilt": -PI * 0.5}],   # up and out over the side first (clear of the load)
				[3, {"c": [HW_TREE_SL, 3.5, 1.75, HW_TREE_SL], "tilt": 0.0}],
				[4, {"c": tc, "grip": 0.3}],
				[5, {"grip": 1.0, "saw": 1.0, "dust": 1.0}],
				[6, {"c": [HW_TREE_SL, 4.4, 1.75, HW_TREE_SL], "tilt": -PI / 6.0, "hlog": "fall", "tree": 0.0, "stub": 1.0, "saw": 0.0, "dust": 0.4}],
				[7, {"c": [HW_TREE_SL, 4.4, 1.85, HW_TREE_SL], "tilt": -PI / 3.0}],
				[8, {"c": [HW_TREE_SL, 4.4, 2.0, HW_TREE_SL], "tilt": -PI * 0.5, "dust": 0.0}],
				[9, {"feed": 0.35, "dust": 0.6}],
				[10, {"feed": 0.75}],
				[11, {"hlog": "log", "feed": 0.0, "dust": 0.3}],
				[12, {"c": [HW_TREE_SL, 4.4, 3.9, HW_TREE_SL], "dust": 0.0, "tree": 6.5, "stub": 0.0}],
				[15, {"c": HW_HLOG}],
				[16, {"slot": 0.7, "pc": "bare", "hlog": "", "ks": 1, "lk": -1.0}],
				[17, {"slot": 0.0}],
				[18, {"grip": 0.0, "lk": 0.0}],
				[19, {"slot": 0.55}]]
		"hw_unload":   # starts and ends at the yard rest pose (YARD_REST), so the yard crane may work the bunk at up 0
			var dw: Vector3 = DROP.hw + Vector3(-0.1, 0.0, 0.28)
			var dc := cyl_of("hw", dw, PI)
			raw = [
				[0, {"c": HW_YARD, "tilt": 0.0, "grip": 0.0, "hlog": "", "pc": "none", "lofs": 0, "ks": 1, "lk": 0.0}],
				[1.5, {"c": [PI * 0.58, 3.0, 3.9, PI * 0.58], "tilt": -PI * 0.5}],   # up and level beside the load first
				[3, {"c": HW_HLOG}],
				[4, {"slot": 1.1}],
				[6, {"slot": 0.3}],
				[7, {"slot": 0.0}],
				[8, {"grip": 1.0}],
				[9, {"slot": 0.25, "lk": -1.0}],
				[10, {"slot": 0.8}],
				[11, {"slotz": 3.9}],
				[12, {"c": HW_HLOG, "hlog": "log", "ks": 0}],
				[14, {"c": [PI * 1.15, 4.0, 3.9, PI]}],
				[17, {"c": dc}],
				[18, {"grip": 0.0, "hlog": ""}],
				[19, {"c": [float(dc[0]) + 0.05, 4.4, dw.z + 0.6, PI]}],   # wood12pv7: up off the released log
				[20, {"c": [PI * 1.18, 4.0, 3.75, PI]}],
				[21, {"c": [PI * 1.02, 3.4, 3.9, PI]}],
				[22, {"c": [PI * 0.72, 3.6, 3.9, PI * 0.72], "tilt": -PI * 0.5}],   # level until clear of the stakes
				[23, {"c": [PI * 0.58, 3.0, 3.5, PI * 0.58], "tilt": -PI * 0.15}]]
		"lt_cut":
			var g0 := [LT_TREE_SL, LT_TREE_R, LT_CUT_Z, LT_TREE_SL]
			raw = [
				[0, {"c": LT_REST, "gtilt": 0.0, "tip": 0.0, "grip": 0.0, "saw": 0.0, "dust": 0.0, "hlog": "", "trunk": "",
					"newtree": 1.0, "slash": 1.0, "pc": "none", "kofs": 0, "lofs": 0, "ks": 0}],
				[1, {"c": [PI * 0.88, 1.9, 3.75, PI * 0.88]}],   # wood12pv3: lift clear of the stakes before swinging out
				[2, {"c": [LT_TREE_SL, LT_TREE_R - 1.0, LT_CUT_Z + 0.5, LT_TREE_SL], "gtilt": PI * 0.5}],
				[4, {"c": g0}],
				[5, {"grip": 1.0, "newtree": 0.0, "trunk": "full", "hlog": "up"}],
				[6, {"saw": 1.0, "dust": 1.0}],
				[7, {"c": [LT_TREE_SL, LT_TREE_R, LT_CUT_Z + 0.13, LT_TREE_SL], "trunk": "stub", "saw": 0.0, "dust": 0.3}],
				[10, {"tip": PI * 0.5, "gtilt": 0.0, "dust": 0.0}],
				[11, {"hlog": "lg"}],
				[12, {"c": [LT_TREE_SL, LT_TREE_R, 3.3, LT_TREE_SL], "trunk": "", "newtree": 1.0}],
				[15, {"c": LT_HLOG}],
				[16, {"slot": 0.6, "pc": "bare", "hlog": "", "ks": 1, "lk": -1.0}],
				[17, {"slot": 0.0}],
				[18, {"grip": 0.0, "lk": 0.0}],
				[19, {"slot": 0.5}]]
		"lt_unload":
			var dg: Vector3 = DROP.lt + Vector3(1.6, 0.0, 0.0)
			var dc := cyl_of("lt", dg, PI)
			raw = [
				[0, {"c": LT_REST, "gtilt": 0.0, "tip": PI * 0.5, "grip": 0.0, "hlog": "", "pc": "none", "lofs": 0, "ks": 1, "lk": 0.0}],
				[1, {"c": LT_HLOG}],
				[2, {"slot": 1.0}],
				[3, {"slot": 0.45}],
				[5, {"slot": 0.0}],
				[6, {"grip": 1.0}],
				[7, {"slot": 0.15, "lk": -1.0}],
				[8, {"slot": 0.6}],
				[9, {"slotz": 3.3}],
				[10, {"c": LT_HLOG, "hlog": "lg", "ks": 0, "pc": "none"}],
				[12, {"c": [PI * 1.2, 2.2, 3.3, PI]}],
				[14, {"c": dc}],
				[15, {"grip": 0.0, "hlog": ""}],
				[16, {"c": [float(dc[0]), 2.9, dg.z + 0.5, PI]}],   # wood12pv7: up off the released log
				[17, {"c": [PI * 1.3, 2.3, 3.4, PI]}],
				[18, {"c": [PI * 1.1, 1.4, 3.0, PI]}]]
		"fs_cut":
			var t0 := FS_TREE.duplicate()
			t0.merge({"clamp": 0.35, "saw": 0.0, "dust": 0.0, "tree": 5.5, "stems": 0, "pc": "none", "kofs": 0, "lofs": 0,
				"ks": 0, "ktip": 0.0, "kdz": 0.0}, true)
			var lift := FS_LIFT.duplicate()
			lift.merge({"tree": 0.0, "stems": 1, "saw": 0.25, "dust": 0.2, "clamp": 1.0}, true)
			# wood12pv5: "body" from here until the head is back at the tree: the head works over the stem bunch, so a front
			# layer from the full bunch is wrong for smaller ones; every count gets its own fix layer instead.
			var back := {"sw": PI, "saw": 0.0, "dust": 0.0, "Km": Vector3(2.4, 0.5, 3.9), "Wr": Vector3(3.4, 0.42, 3.1), "pc": "body"}   # high over the bunch
			var t23 := FS_TREE.duplicate()
			t23.merge({"clamp": 0.35, "tree": 5.5, "pc": "none"}, true)
			raw = [[0, t0], [1, {"clamp": 1.0, "saw": 0.5, "dust": 1.0}], [2, lift], [11, back],
				[12, {"stems": 0, "ks": 1, "ktip": 1.2, "kdz": 0.35, "clamp": 0.3}],
				[13, {"ktip": 0.5, "kdz": 0.15}],
				[14, {"ktip": 0.0, "kdz": 0.0}],
				[15, {"lofs": 1, "ks": 0, "clamp": 0.5}],
				[23, t23]]
		"fs_unload":
			raw = [[0, {"fsb": 0.0, "hdown": 0.0, "tong": 0.0, "pc": "nol", "kofs": -1, "lofs": 0, "ks": 0}],
				[2, {"fsb": 0.5, "hdown": 0.5}],
				[4, {"fsb": 1.0, "hdown": 1.0}],
				[5, {"tong": 1.0}],
				[6, {"pc": "none", "kofs": 0}],
				[7, {"hdown": 0.5, "tong": 0.5}]]
	# carry every value forward
	var kf: Array = []
	var cur := {}
	for e in raw:
		var ch: Dictionary = e[1]
		if ch.has("c"):
			cur.erase("slot")
			cur.erase("slotz")
		if ch.has("slot") or ch.has("slotz"):
			cur.erase("c")
			cur.erase("slot")
			cur.erase("slotz")
		cur.merge(ch, true)
		kf.append([float(e[0]), cur.duplicate()])
	_KF[ck] = kf
	return kf


static func tlen(key: String, kind: String) -> float:
	return float(NCUT[key]) if kind == "cut" else float(NUNL[key])


static func nframes(key: String, kind: String) -> int:
	return _times(key, kind).size()


## Table time of frame j.
static func ftime(key: String, kind: String, j: int) -> float:
	var ts := _times(key, kind)
	return float(ts[posmod(j, ts.size())])


## wood12pv3: the frame times of a cycle (table units). The cycle is cut at the sim's phase points (start, pick and
## drop when unloading, end); each piece gets frames in proportion to its share of the phase, so the log leaves the
## load at PICK and lands at DROP exactly as the sim counts it. Inside a piece the frames are spread by motion: every
## tracked point's move counts 1 / STEP_TARGET per metre (draw scale; a falling tree top TREE_W of that), plus CMIN per
## table unit, and a frame is one unit of that cost, so no step passes STEP_TARGET.
static var _FT := {}
const TREE_W := 0.35


static func _times(key: String, kind: String) -> PackedFloat32Array:
	var ck := key + "|" + kind
	if _FT.has(ck):
		return _FT[ck]
	var T0 := tlen(key, kind)
	var anchors: Array = [0.0, 1.0]
	var mult := 1
	if kind == "unload":
		anchors = [0.0, DROP_PH, 1.0] if key == "fs" else [0.0, PICK, DROP_PH, 1.0]
		mult = 4 if key == "fs" else 20
	var sc := float(SCALE[key])
	var mx := int(MAXL[key])
	var ns := int(T0) * 40
	var cum := PackedFloat32Array()
	cum.resize(ns + 1)
	var prev: Array = []
	for i in ns + 1:
		var t := T0 * float(i) / float(ns)
		var cur: Array = []
		for k in [0, mx - 1]:
			cur.append(track_pts(key, wpose_t(key, kind, t, k, k)))
		var c := 0.0
		if i > 0:
			var d := 0.0
			for q in cur.size():
				d = maxf(d, pts_step(prev[q], cur[q], true))
			c = cum[i - 1] + d * sc / STEP_TARGET + (T0 / float(ns)) * CMIN
		cum[i] = c
		prev = cur
	var n := 1
	for p in anchors.size() - 1:
		var ia := int(round(float(anchors[p]) * ns))
		var ib := int(round(float(anchors[p + 1]) * ns))
		n = maxi(n, int(ceil((cum[ib] - cum[ia]) / (float(anchors[p + 1]) - float(anchors[p])) - 0.001)))
	n = int(ceil(float(n) / mult)) * mult
	var ts := PackedFloat32Array()
	for p in anchors.size() - 1:
		var ia := int(round(float(anchors[p]) * ns))
		var ib := int(round(float(anchors[p + 1]) * ns))
		var nf := int(round(n * (float(anchors[p + 1]) - float(anchors[p]))))
		var i := ia
		for f in nf:
			var goal := cum[ia] + (cum[ib] - cum[ia]) * float(f) / float(nf)
			while i < ib and cum[i + 1] <= goal:
				i += 1
			var w := 0.0 if i >= ib or cum[i + 1] <= cum[i] else (goal - cum[i]) / (cum[i + 1] - cum[i])
			ts.append(T0 * (float(i) + w) / float(ns))
	_FT[ck] = ts
	return ts


## The keyframe values in force at table time t (the segment start), and the segment end ([time, values]).
static func _segt(key: String, kind: String, t: float) -> Array:
	var kf := cycle(key, kind)
	var i := kf.size() - 1
	while i > 0 and float(kf[i][0]) > t + 0.0001:
		i -= 1
	var b: Array = kf[i + 1] if i + 1 < kf.size() else [tlen(key, kind), kf[0][1]]
	return [kf[i], b]


## How frame j is drawn: {"pc", "lofs"}.
static func fspec(key: String, kind: String, j: int) -> Dictionary:
	return fspec_t(key, kind, ftime(key, kind, j))


static func fspec_t(key: String, kind: String, t: float) -> Dictionary:
	var sg := _segt(key, kind, t)
	var a: Dictionary = sg[0][1]
	var b: Dictionary = sg[1][1]
	var pc := String(a.get("pc", "none"))
	var per := a.has("slot") or a.has("slotz") or ((b.has("slot") or b.has("slotz")) and t > float(sg[0][0]) + 0.0001)
	if pc == "none" and per:
		pc = "bare"
	return {"pc": pc, "lofs": int(a.get("lofs", 0))}


## Tracked points of a pose (hull frame, model metres): {name: Vector3}; "l0"/"l1" the ends of a carried log (either
## held in the head or drawn at its slot as kslot), "tree" the top of a falling tree.
static func track_pts(key: String, a: Dictionary) -> Dictionary:
	var o := {}
	if key == "fs":
		var hc := Vector3(0.0, 0.0, 1.22)
		var sw := float(a.get("sw", 0.0))
		o["K"] = hc + _rt(a.get("Km", FS_TREE.Km), sw, 0.0)
		o["W"] = hc + _rt(a.get("Wr", FS_TREE.Wr), sw, 0.0)
		var ks := int(a.get("kslot", 0))
		if ks >= 1:
			var e := _fs_kstem(a, ks)
			o["l0"] = e[0]
			o["l1"] = e[1]
		elif String(a.get("fs", "")) == "drop" and int(a.get("load", 0)) > 0:
			var st := WU.fs_stems("drop", float(a.get("fsb", 0.0)))
			var s: Array = st[mini(int(a.load), st.size()) - 1]
			o["l0"] = s[0]
			o["l1"] = s[1]
		return o
	var p0: Vector3 = CR[key][0]
	var sl := float(a.get("sl", PI))
	var Wt: Vector3 = a.get("Wt", Vector3.ZERO)
	var hy := float(a.get("hyaw", 0.0))
	o["K"] = WU.crane_pt(p0, sl, a.get("K", Vector3.ZERO))
	o["W"] = WU.crane_pt(p0, sl, Wt)
	var hl := String(a.get("hlog", ""))
	if key == "hw":
		var tl := float(a.get("tilt", 0.0))
		o["G"] = WU.crane_pt(p0, sl, Wt + _rt(WU.HW_GRIP, hy, tl))
		if hl == "log":
			o["l0"] = WU.crane_pt(p0, sl, Wt + _rt(Vector3(0.28, 0.0, -2.3), hy, tl))
			o["l1"] = WU.crane_pt(p0, sl, Wt + _rt(Vector3(0.28, 0.0, 2.1), hy, tl))
		elif hl == "fall":
			o["tree"] = WU.crane_pt(p0, sl, Wt + _rt(Vector3(0.28, 0.0, -1.55 - float(a.get("feed", 0.0)) + 6.5), hy, tl))
	else:
		var gt := float(a.get("gtilt", 0.0))
		o["G"] = WU.crane_pt(p0, sl, Wt + _rt(WU.LT_GRIP, hy, gt))
		if hl == "up" or hl == "lg":
			var tp := -float(a.get("tip", 0.0)) - gt
			o["l0"] = WU.crane_pt(p0, sl, Wt + _rt(WU.LT_GRIP + _rt(Vector3(0, 0, -0.4), 0.0, tp), hy, gt))
			o["l1"] = WU.crane_pt(p0, sl, Wt + _rt(WU.LT_GRIP + _rt(Vector3(0, 0, 3.6), 0.0, tp), hy, gt))
	var ks := int(a.get("kslot", 0))
	if ks >= 1:
		var s: Array = WU.slots(key)[ks - 1]
		var dz := Vector3(float(a.get("kdx", 0.0)), float(a.get("kdy", 0.0)), float(a.get("kdz", 0.0)))
		o["l0"] = (s[0] as Vector3) + dz
		o["l1"] = (s[1] as Vector3) + dz
	return o


## The feller stem kslot as the models file draws it (kdz lift, ktip tipping): [butt, top].
static func _fs_kstem(a: Dictionary, ks: int) -> Array:
	var st := WU.fs_stems(String(a.get("fs", "gstem")), float(a.get("fsb", 0.0)))
	var s: Array = st[clampi(ks - 1, 0, st.size() - 1)]
	var dz := Vector3(0, 0, float(a.get("kdz", 0.0)))
	var b0: Vector3 = (s[0] as Vector3) + dz
	var t0: Vector3 = (s[1] as Vector3) + dz * 0.4
	var kt := float(a.get("ktip", 0.0))
	if kt != 0.0:
		var v := t0 - b0
		var hl := Vector2(v.x, v.y)
		var an := atan2(v.z, hl.length()) + kt
		var hn := hl.normalized() * v.length() * cos(an)
		t0 = b0 + Vector3(hn.x, hn.y, v.length() * sin(an))
	return [b0, t0]


## Largest move of a tracked point between two poses (log ends matched either way round; tree tops weighted TREE_W
## when weigh, else left out).
static func pts_step(p: Dictionary, q: Dictionary, weigh: bool) -> float:
	var d := 0.0
	for nm in ["K", "W", "G"]:
		if p.has(nm) and q.has(nm):
			d = maxf(d, (p[nm] as Vector3).distance_to(q[nm]))
	if p.has("l0") and q.has("l0"):
		var a0: Vector3 = p.l0
		var a1: Vector3 = p.l1
		var b0: Vector3 = q.l0
		var b1: Vector3 = q.l1
		d = maxf(d, minf(maxf(a0.distance_to(b0), a1.distance_to(b1)), maxf(a0.distance_to(b1), a1.distance_to(b0))))
	if weigh and p.has("tree") and q.has("tree"):
		d = maxf(d, (p.tree as Vector3).distance_to(q.tree) * TREE_W)
	return d


## Rotator (harwarder) or grip point (log truck) for slot k at lift dz, or at absolute height zabs (>= 0).
static func slot_pt(key: String, k: int, dz: float, zabs := -1.0) -> Vector3:
	var sl: Array = WU.slots(key)
	var s: Array = sl[clampi(k, 0, sl.size() - 1)]
	var p: Vector3
	if key == "hw":   # log centre = rotator - 0.1 along ld - 0.28 up (head level, ld = PI)
		p = ((s[0] as Vector3) + (s[1] as Vector3)) * 0.5 + Vector3(-0.1, 0.0, 0.28)
	else:   # jaws 0.4 m from the front end, log reaching back (ld = PI)
		p = (s[1] as Vector3) + Vector3(-0.4, 0.0, 0.0)
	if zabs >= 0.0:
		p.z = zabs
	else:
		p.z += dz
	return p


static func slot_base_z(key: String, k: int) -> float:
	return slot_pt(key, k, 0.0).z


static func _cpos(key: String, kv: Dictionary, k: int) -> Array:
	if kv.has("c"):
		return kv.c
	var ld := float(kv.get("ld", PI))
	return cyl_of(key, slot_pt(key, k, float(kv.get("slot", 0.0)), float(kv.get("slotz", -1.0))), ld)


const CONT := ["grip", "saw", "tilt", "gtilt", "tip", "feed", "dust", "sw", "hpitch", "clamp", "hdown", "tong", "fsb", "ktip",
	"kdz", "lk"]
const VEC := ["Km", "Wr"]
const SKIP := ["c", "slot", "slotz", "pc", "kofs", "lofs", "ks", "lk", "kdz"]
## Which slot a per-count frame works: cut the next free one (load); unload the top one (load - 1 before the pick,
## load after it: the same log); the feller drop all stems (load - 1 = index of the last).


## Base model pose of a vehicle at rest with its driver, crane at rest.
static func rest(key: String) -> Dictionary:
	var a := {"drv": 1.0, "puff": 0.0, "beacon": 1.0, "load": 0}
	match key:
		"hw":
			a["tilt"] = -PI * 0.5
			crane_keys("hw", a, HW_REST)
		"lt":
			_lt_crane(a, LT_REST)
			a["tip"] = PI * 0.5
		"fs":
			a["shut"] = 1.0
			a["fs"] = "hitch"
	return a


## Log truck: crane keys for grip point g (cylindrical), the grapple tilted by a.gtilt.
static func _lt_crane(a: Dictionary, g: Array) -> void:
	var gp := at_of("lt", g)
	var gt := float(a.get("gtilt", 0.0))
	var ld := float(g[3])
	var w := gp - _dir(ld) * 0.95 * sin(gt) + Vector3(0.0, 0.0, 0.95 * cos(gt))
	crane_keys("lt", a, cyl_of("lt", w, ld))


## Model pose of frame j of a work cycle with the crane working slot k (per count) and nload logs on board.
static func wpose(key: String, kind: String, j: int, k: int, nload: int) -> Dictionary:
	var n := nframes(key, kind)
	var a := wpose_t(key, kind, ftime(key, kind, j), k, nload)
	a["puff"] = fposmod(float(j) / float(n) * 3.0, 1.0)
	a["beacon"] = float(j % 2)
	return a


## The pose at table time t (frames come from _times).
static func wpose_t(key: String, kind: String, t: float, k: int, nload: int) -> Dictionary:
	var sg := _segt(key, kind, t)
	var A: Dictionary = sg[0][1]
	var B: Dictionary = sg[1][1]
	var ja := float(sg[0][0])
	var jb := float(sg[1][0])
	var u := 0.0 if jb <= ja else _ease((t - ja) / (jb - ja))
	var a := rest(key)
	for kk in A:
		if SKIP.has(kk):
			continue
		if CONT.has(kk) and B.has(kk):
			a[kk] = lerpf(float(A[kk]), float(B[kk]), u)
		elif VEC.has(kk) and B.has(kk):
			a[kk] = (A[kk] as Vector3).lerp(B[kk], u)
		else:
			a[kk] = A[kk]
	match key:
		"lt":
			a.merge({"drv": 0.0, "op": 1.0, "legs": 1.0, "spot": tree_spot("lt"), "slash_at": slash_spot("lt"),
				"slash_dir": _dir(LT_TREE_SL)}, true)
		"hw":
			a.merge({"spot": tree_spot("hw"), "slash_at": slash_spot("hw")}, true)
		"fs":
			a["fs"] = "gstem" if kind == "cut" else "drop"
			a["shut"] = 0.0
	var kc := clampi(k, 0, int(MAXL[key]) - 1)
	if key != "fs":
		var pa := _cpos(key, A, kc)
		var pb := _cpos(key, B, kc)
		var c := [_lang(float(pa[0]), float(pb[0]), u), lerpf(float(pa[1]), float(pb[1]), u), lerpf(float(pa[2]), float(pb[2]), u),
			_lang(float(pa[3]), float(pb[3]), u)]
		if key == "lt":
			_lt_crane(a, c)
		else:
			crane_keys("hw", a, c)
		if int(A.get("ks", 0)) > 0:   # the log in the grapple drawn at its own slot (lifted), or set down (lk)
			a["kslot"] = kc + 1
			var at := at_of(key, c)
			var sp := slot_pt(key, kc, 0.0)
			var dz := at.z - sp.z
			if float(A.get("lk", -1.0)) >= 0.0:
				dz = lerpf(float(A.lk), maxf(0.0, float(B.get("lk", A.lk))), u)
			else:   # wood12pv3: the log follows the head across too (it hangs in the grapple)
				a["kdx"] = at.x - sp.x
				a["kdy"] = at.y - sp.y
			a["kdz"] = maxf(0.0, dz)
	else:
		if int(A.get("ks", 0)) > 0:
			a["kslot"] = kc + 1
			a["kdz"] = lerpf(float(A.get("kdz", 0.0)), float(B.get("kdz", A.get("kdz", 0.0))), u)
	a["load"] = nload
	return a


# ------------------------------------------------------------------ sheet frames and poses
static func _wname(kind: String, j: int) -> String:
	return ("w12_cut_%02d" if kind == "cut" else "w12_unl_%02d") % j


static func base_frames(key: String) -> Array:
	var fr: Array = ["idle", "move", "track_1", "track_2", "w12_off", "w12_park", "w12_bare"]   # move / track_n: the plain drive set
	for j in MOVE_N:
		fr.append("w12_haul_%d" % j)
	for kind in ["cut", "unload"]:
		for j in nframes(key, kind):
			if String(fspec(key, kind, j).pc) != "bare":
				fr.append(_wname(kind, j))
	return fr


static func anim12_frames() -> Array:
	var fr: Array = ["idle12_1", "idle12_2"]
	for j in MOVE_N:
		fr.append("move12_%d" % j)
	fr.append_array(["turn_l12", "turn_r12"])
	return fr


## Model metres one move12 / haul cycle covers: wheels turn 90 deg (two periods of the 8-nut, 16-lug wheel);
## the track runs two links (road wheels turn 80 deg = two of their nine bolts, the sprocket two teeth).
static func cycle_m(key: String) -> float:
	match key:
		"hw":
			return PI * 0.5 * WU.HW_WHEEL_R
		"lt":
			return PI * 0.5 * WU.LT_WHEEL_R
	return 2.0 * WU.FS_PITCH


## Ride on the suspension through a drive cycle at phase u: [bounce m, pitch rad, roll rad].
static func _ride(key: String, u: float, k: float) -> Dictionary:
	var amp := {"hw": [0.05, 0.012, 0.01], "fs": [0.045, 0.012, 0.009], "lt": [0.06, 0.014, 0.012]}
	var am: Array = amp[key]
	return {"hb": float(am[0]) * k * 0.5 * (1.0 + cos(2.0 * TAU * u)), "hp": float(am[1]) * k * sin(TAU * u),
		"hr": float(am[2]) * k * sin(TAU * u + 1.3), "bog": 0.06 * k}


## Parked (driver in, or off): the harwarder's crane at the yard rest pose, the others at rest.
static func park(key: String) -> Dictionary:
	var a := rest(key)
	if key == "hw":
		a["tilt"] = 0.0
		crane_keys("hw", a, HW_YARD)
	return a


## The model pose of every sheet frame name. "pc|kind|j|k|n" = frame j of a cycle working slot k with n logs on
## board; "full|name" = that frame with a full load (both only for fitting the cell and for the layers).
static func pose(key: String, f: String) -> Dictionary:
	if f.begins_with("full|"):
		var b := pose(key, f.substr(5))
		b["load"] = int(MAXL[key])
		return b
	if f.begins_with("pc|"):
		var p := f.split("|")
		return wpose(key, p[1], int(p[2]), int(p[3]), int(p[4]))
	var a := rest(key)
	var cyc := cycle_m(key)
	if f == "idle" or f == "recoil" or f == "damaged":
		return a
	if f == "move" or f.begins_with("track_"):
		return pose(key, "move12_%d" % (0 if f == "move" else 2 * int(f.substr(6))))
	if f == "w12_off" or f == "wreck" or f == "w12_park":
		a = park(key)
		if f != "w12_park":
			a.merge({"drv": 0.0, "puff": -1.0, "beacon": 0.0}, true)
		return a
	if f == "w12_bare":   # the body under the per-count crane layers: no crane, no exhaust, beacon steady
		a = wpose(key, "cut", 0, 0, 0)
		a.merge({"bare": true, "puff": -1.0, "beacon": 1.0}, true)
		return a
	if f.begins_with("idle12_"):
		var j := int(f.substr(7))
		a["puff"] = j / 3.0
		a["beacon"] = 0.0 if j == 1 else 1.0
		a["hb"] = 0.012 if j == 1 else -0.006
		return a
	if f.begins_with("move12_") or f.begins_with("w12_haul_"):
		var j := int(f.get_slice("_", f.get_slice_count("_") - 1))
		var u := float(j) / MOVE_N
		var haul := f.begins_with("w12_haul_")
		if not haul:   # hauling: the body rides level, so the load layers fit every haul frame
			a.merge(_ride(key, u, 1.0), true)
		a["D"] = u * cyc
		a["puff"] = u
		a["beacon"] = float(j % 2)
		if key == "fs" and not haul:   # the head carried, swaying a little behind the bounce
			a["Wr"] = Vector3(3.4, 0.42, 2.05 + 0.05 * sin(TAU * u - 0.6))
		return a
	if f.begins_with("turn_"):
		var s := -1.0 if f == "turn_l12" else 1.0
		a["steer"] = s
		a["hr"] = 0.03 * s
		a["D"] = cyc * 0.5
		a["puff"] = 0.5
		if key == "fs":
			a["Dl"] = cyc * (0.15 if s < 0.0 else 0.85)
			a["Dr"] = cyc * (0.85 if s < 0.0 else 0.15)
		return a
	if f.begins_with("w12_cut_"):
		a = wpose(key, "cut", int(f.substr(8)), 0, 0)
		if key == "fs":   # wood12pv5: the stem being laid sits at its own slot per count, so it goes in the count's layer
			a.erase("kslot")
		return a
	if f.begins_with("w12_unl_"):
		return wpose(key, "unload", int(f.substr(8)), 0, 0)
	push_error("G12_WOOD_UNITS no pose for %s %s" % [key, f])
	return a


static func _model(key: String, S: Array, T: Dictionary, a: Dictionary) -> void:
	match key:
		"hw":
			WU.harwarder(S, T, a)
		"fs":
			WU.feller(S, T, a)
		"lt":
			WU.truck(S, T, a)


## The model at its draw scale (the truck at 0.82) and density (HDK 2: every point x2 about the ground origin and
## single-pixel decals 2 x 2).
static func _build(key: String, S: Array, T: Dictionary, a: Dictionary) -> void:
	var S2: Array = []
	var a2 := a.duplicate()
	if HDK > 1:
		a2["hd"] = true
	_model(key, S2, T, a2)
	var k := float(SCALE[key]) * float(HDK)
	for p in S2:
		if k != 1.0:
			p.sum = p.sum * k
			for fc in p.f:
				var w: PackedVector3Array = fc.w
				for i in w.size():
					w[i] = w[i] * k
				fc.w = w
				fc.c = fc.c * k
		var dec: Array = []
		for d in p.dec:
			if k != 1.0:
				if d.has("a"):
					d.a = d.a * k
				if d.has("b"):
					d.b = d.b * k
				if d.has("w"):
					var dw: PackedVector3Array = d.w
					for i in dw.size():
						dw[i] = dw[i] * k
					d.w = dw
			dec.append(d)
			if HDK > 1 and String(d.k) == "px" and not bool(d.get("fine", false)):
				for off: Vector3 in [PX_R, PX_D, PX_R + PX_D]:
					var e: Dictionary = d.duplicate()
					e.a = (d.a as Vector3) + off
					dec.append(e)
		p.dec = dec
		S.append(p)


static func _draw(cv, key: String, k: int, f: String, o: Vector2) -> void:
	_drawa(cv, key, k, pose(key, f), o)


static func _drawa(cv, key: String, k: int, a: Dictionary, o: Vector2) -> void:
	var S: Array = []
	_build(key, S, M.pose(o, V7.row_yaw(k)), a)
	M.shadow(cv, S, o)
	M.render_z(cv, S, o, 500 + absi(key.hash()) % 97)


## One finished cell (as the sheet stores it) of pose a at facing r, density d: [image bytes, per-pixel object ids,
## mask bytes] (RGBA8, fw*d x fh*d).
static func _cell(key: String, r: int, a: Dictionary, d: int, fw: int, fh: int, piv: Vector2) -> Array:
	HDK = d
	var cv = P.Canvas.new(fw * d, fh * d)
	_drawa(cv, key, r, a, piv * float(d))
	var ids: PackedInt32Array = M._ids.duplicate()
	C.selout(cv)
	HDK = 1
	var im: Image = cv.img
	var mk: Image = cv.mask
	if im.get_format() != Image.FORMAT_RGBA8:
		im.convert(Image.FORMAT_RGBA8)
	if mk.get_format() != Image.FORMAT_RGBA8:
		mk.convert(Image.FORMAT_RGBA8)
	return [im.get_data(), ids, mk.get_data()]


static func _wreck(cv, key: String, k: int, o: Vector2) -> void:
	var S: Array = []
	_build(key, S, M.pose(o, V7.row_yaw(k), Vector3(0, 0, -0.06), 0.05, 0.1), pose(key, "wreck"))
	M.shadow(cv, S, o)
	M.render_z(cv, S, o, 77)
	R._burn(cv, 960 + k)


# ------------------------------------------------------------------ sheets
static func _vehicle(out: Dictionary, key: String) -> void:
	var id := String(IDS[key])
	var frames := base_frames(key)
	var draw := func(cv, k, f, o): _draw(cv, key, k, String(f), o)
	var wreck := func(cv, k, o): _wreck(cv, key, k, o)
	var mx := int(MAXL[key])
	var all: Array = frames + anim12_frames()   # the cell holds every frame drawn later too, and every load and crane layer
	for f in ["w12_park", "w12_haul_0", "w12_bare"]:
		all.append("full|" + f)
	for kind in ["cut", "unload"]:
		for j in nframes(key, kind):
			var pc := String(fspec(key, kind, j).pc)
			if pc != "none":
				for k in [0, mx - 1]:
					all.append("pc|%s|%d|%d|%d" % [kind, j, k, k + 1 if pc == "nol" else k])
			else:
				all.append("full|" + _wname(kind, j))
	var fit := R._fit(all, draw)
	var extra := {"art": "G12 timber (wood12v, wood12pv2)", "scale": "4 m/tile, 9.8 px/m; drawn at %.2f of true size" % float(SCALE[key]),
		"key_frames": frames.duplicate()}
	C.unit_sheet(out, id, "vehicles", "vehicle", int(fit[0]), int(fit[1]), fit[2], frames, draw, extra, wreck)
	print("G12_WOOD_UNITS %s cell=%dx%d frames=%d" % [id, int(fit[0]), int(fit[1]), frames.size()])


## The ANIM12 / MOTION12 columns after every existing column (same cell and pivot), the anim61 keys, the motion record.
static func _anim12(out: Dictionary, key: String) -> void:
	var id := String(IDS[key])
	var sp: Dictionary = out.manifest.vehicles[id]
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var o := Vector2(float(sp.pivot[0]), float(sp.pivot[1]))
	var plan := anim12_frames()
	var old: Image = out.images[String(sp.file)]
	var oldm: Image = out.images[String(sp.mask)]
	var n0: int = (sp.frames as Array).size()
	var img := Image.create(fw * (n0 + plan.size()), fh * 8, false, Image.FORMAT_RGBA8)
	var msk := Image.create(fw * (n0 + plan.size()), fh * 8, false, Image.FORMAT_RGBA8)
	img.blit_rect(old, Rect2i(0, 0, fw * n0, fh * 8), Vector2i.ZERO)
	msk.blit_rect(oldm, Rect2i(0, 0, fw * n0, fh * 8), Vector2i.ZERO)
	for i in plan.size():
		for k in 8:
			var cv = P.Canvas.new(fw, fh)
			_draw(cv, key, k, String(plan[i]), o)
			C.selout(cv)
			img.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i((n0 + i) * fw, k * fh))
			msk.blit_rect(cv.mask, Rect2i(0, 0, fw, fh), Vector2i((n0 + i) * fw, k * fh))
		(sp.frames as Array).append(String(plan[i]))
	var a61: Dictionary = sp.anim61
	a61["idle12"] = ["idle", "idle12_1", "idle12_2"]
	var mv: Array = []
	for j in MOVE_N:
		mv.append("move12_%d" % j)
	a61["move12"] = mv
	a61["turn_l12"] = "turn_l12"
	a61["turn_r12"] = "turn_r12"
	var sc := float(SCALE[key])
	var tile := snappedf(4.0 / (cycle_m(key) * sc), 0.0001)
	a61["move12_tile"] = tile
	sp["anim12_unarmed"] = true
	if key == "fs":
		a61["motion12"] = {"kinds": ["tracked"], "track": {"pitch_m": WU.FS_PITCH * sc}, "drawn_scale": sc}
	else:
		var wr := (WU.HW_WHEEL_R if key == "hw" else WU.LT_WHEEL_R) * sc
		a61["motion12"] = {"kinds": ["wheeled"], "roll": {"wheel_r_m": snappedf(wr, 0.0001), "deg_per_frame": 90.0 / MOVE_N, "sym": 8},
			"drawn_scale": sc}
	out.images[String(sp.file)] = img
	out.images[String(sp.mask)] = msk
	sp.g7["bytes"] = C.packed_bytes(img, fw, fh, -1)
	sp.g7["raw_bytes"] = img.get_width() * img.get_height() * 4
	print("G12_WOOD_UNITS %s anim12 +%d frames, move12_tile=%s" % [id, plan.size(), str(tile)])


## The hi-def sheet: every frame of the normal sheet in the same order and rows, cell 2fw x 2fh, pivot doubled. Model
## frames are drawn again at twice the density; recoil and damaged are derived from the hi-def idle cell by the kit's
## rule with every pixel length doubled (as tools/art/g12_borers.gd).
static func _hd_sheet(out: Dictionary, key: String) -> void:
	var id := String(IDS[key])
	var sp: Dictionary = out.manifest.vehicles[id]
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var fw2 := fw * 2
	var fh2 := fh * 2
	var o2 := Vector2(float(sp.pivot[0]) * 2.0, float(sp.pivot[1]) * 2.0)
	var frames: Array = sp.frames
	var img := Image.create(fw2 * frames.size(), fh2 * 8, false, Image.FORMAT_RGBA8)
	var msk := Image.create(fw2 * frames.size(), fh2 * 8, false, Image.FORMAT_RGBA8)
	HDK = 2
	for i in frames.size():
		var f := String(frames[i])
		if DERIVED.has(f):
			continue
		for k in 8:
			var cv = P.Canvas.new(fw2, fh2)
			_draw(cv, key, k, f, o2)
			C.selout(cv)
			img.blit_rect(cv.img, Rect2i(0, 0, fw2, fh2), Vector2i(i * fw2, k * fh2))
			msk.blit_rect(cv.mask, Rect2i(0, 0, fw2, fh2), Vector2i(i * fw2, k * fh2))
	HDK = 1
	var ci := frames.find("idle")
	var nimg: Image = (out.images[String(sp.file)] as Image).duplicate()
	nimg.convert(Image.FORMAT_RGBA8)
	var nd := nimg.get_data()
	for i in frames.size():
		var f := String(frames[i])
		for r in 8:
			if f == "recoil":
				var dir := V.screen_dir(r)
				var sh := Vector2i(int(round(-dir.x * 2.0)) * 2, int(round(-dir.y * 2.0 + 1.0)) * 2)
				var cell := Rect2i(ci * fw2, r * fh2, fw2, fh2)
				var src := Rect2i(maxi(0, -sh.x), maxi(0, -sh.y), fw2 - absi(sh.x), fh2 - absi(sh.y))
				var at := Vector2i(i * fw2 + maxi(0, sh.x), r * fh2 + maxi(0, sh.y))
				img.blit_rect(img.get_region(cell), src, at)
				msk.blit_rect(msk.get_region(cell), src, at)
			elif f == "damaged":
				var bb: Rect2i = V._bbox(nd, nimg.get_width(), ci * fw, r * fh, fw, fh)
				_hd_scorch(img, msk, ci, i, r, fw2, fh2, Vector2(bb.position.x + bb.size.x * 0.5, bb.position.y + 2))
	var hf := "units/%s@2x.png" % id
	var hm := "units/%s@2x_mask.png" % id
	out.images[hf] = img
	out.images[hm] = msk
	sp["hd"] = {"k": 2, "file": hf, "mask": hm}
	print("G12_WOOD_UNITS %s hd cell=%dx%d frames=%d" % [id, fw2, fh2, frames.size()])


## g61 "scorch" on the hi-def idle cell (as tools/art/g12_borers.gd _hd_scorch).
static func _hd_scorch(img: Image, msk: Image, sc: int, dc: int, r: int, fw2: int, fh2: int, hp: Vector2) -> void:
	for y in fh2:
		for x in fw2:
			var c := img.get_pixel(sc * fw2 + x, r * fh2 + y)
			var m := msk.get_pixel(sc * fw2 + x, r * fh2 + y)
			if c.a8 > V.OPAQUE:
				var h := ((x >> 1) * 73856093) ^ ((y >> 1) * 19349663) ^ (r * 83492791)
				h = (h ^ (h >> 13)) & 255
				if absf((x >> 1) - hp.x) <= 2.0 and absf((y >> 1) - hp.y) <= 1.0:
					c = Color8(30, 26, 24, c.a8)
					m = Color(0, 0, 0, 0)
				elif h < 60:
					c = Color8(c.r8 * 2 / 5 + 14, c.g8 * 2 / 5 + 9, c.b8 * 2 / 5 + 5, c.a8)
					m = Color(0, 0, 0, 0)
			img.set_pixel(dc * fw2 + x, r * fh2 + y, c)
			msk.set_pixel(dc * fw2 + x, r * fh2 + y, m)


# ------------------------------------------------------------------ checks: crane clearance and steps (wood12pv3)
## Point-box distance (negative inside: minus the depth to the nearest face).
static func _pbox(p: Vector3, lo: Vector3, hi: Vector3) -> float:
	var q := Vector3(maxf(lo.x - p.x, p.x - hi.x), maxf(lo.y - p.y, p.y - hi.y), maxf(lo.z - p.z, p.z - hi.z))
	var o := Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length()
	return o + minf(maxf(q.x, maxf(q.y, q.z)), 0.0)


static func _pseg(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := 0.0 if ab.length_squared() < 1e-9 else clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Clearance of moving capsule m [name, a, b, r] from obstacle o (box {lo, hi} or capsule {a, b, r}), sampled along m.
static func _clr(m: Array, o: Dictionary) -> float:
	var best := INF
	for i in 25:
		var p: Vector3 = (m[1] as Vector3).lerp(m[2], i / 24.0)
		var d: float
		if o.has("lo"):
			d = _pbox(p, o.lo, o.hi)
		else:
			d = _pseg(p, o.a, o.b) - float(o.r)
		best = minf(best, d - float(m[3]))
	return best


static func _bx(nm: String, lo: Vector3, hi: Vector3) -> Dictionary:
	return {"n": nm, "lo": lo, "hi": hi}


static func _cp(nm: String, a: Vector3, b: Vector3, r: float) -> Dictionary:
	return {"n": nm, "a": a, "b": b, "r": r}


## Fixed parts of each vehicle the crane must never touch (hull frame, model metres; from the models file).
static func _obstacles(key: String) -> Array:
	var o: Array = []
	match key:
		"hw":
			o.append(_bx("cab", Vector3(1.85, -1.16, 1.3), Vector3(4.05, 1.16, 3.8)))
			o.append(_bx("cab", Vector3(2.18, -0.92, 3.64), Vector3(2.42, -0.68, 4.5)))
			o.append(_bx("hood", Vector3(3.95, -1.02, 1.3), Vector3(5.62, 1.02, 2.5)))
			o.append(_bx("hood", Vector3(4.2, -0.8, 2.4), Vector3(4.44, 0.86, 3.1)))
			o.append(_bx("hull", Vector3(-0.25, -1.18, 0.8), Vector3(0.85, 1.18, 1.78)))
			o.append(_bx("hull", Vector3(-5.65, -0.9, 0.75), Vector3(0.9, 0.9, 1.42)))
			o.append(_bx("wheels", Vector3(2.0, -1.46, 0.0), Vector3(4.94, 1.46, 1.44)))
			o.append(_bx("wheels", Vector3(-5.17, -1.46, 0.0), Vector3(-2.23, 1.46, 1.44)))
			o.append(_bx("pillar", Vector3(0.02, -0.36, 1.78), Vector3(0.74, 0.36, 2.55)))
			o.append(_bx("gate", Vector3(-0.6, -1.3, 1.42), Vector3(-0.42, 1.3, 3.32)))
			for fb: float in [-1.75, -3.4, -5.05]:
				o.append(_bx("bunk", Vector3(fb - 0.1, -1.3, 1.42), Vector3(fb + 0.1, 1.3, 1.58)))
				for s: float in [-1.0, 1.0]:
					o.append(_cp("stake", Vector3(fb, s * 1.2, 1.5), Vector3(fb, s * 1.32, 3.05), 0.065))
		"lt":
			o.append(_bx("cab", Vector3(0.3, -1.15, 1.2), Vector3(1.6, 1.15, 2.87)))
			o.append(_bx("cab", Vector3(1.5, -1.43, 2.28), Vector3(1.66, 1.43, 2.6)))
			o.append(_bx("cab", Vector3(0.82, -0.68, 2.87), Vector3(0.98, -0.52, 3.06)))
			o.append(_bx("hood", Vector3(1.6, -1.22, 1.2), Vector3(3.62, 1.22, 2.1)))
			o.append(_bx("cab", Vector3(0.16, 0.89, 1.4), Vector3(0.28, 1.01, 2.95)))
			o.append(_bx("headboard", Vector3(0.02, -1.2, 1.2), Vector3(0.16, 1.2, 3.15)))
			o.append(_bx("headboard", Vector3(-0.05, -1.1, 3.15), Vector3(0.25, 1.1, 3.45)))
			o.append(_bx("hull", Vector3(-3.8, -0.55, 0.95), Vector3(3.4, 0.55, 1.2)))
			o.append(_bx("hull", Vector3(-0.78, -1.2, 1.2), Vector3(-0.05, 1.2, 1.5)))
			o.append(_bx("wheels", Vector3(1.7, -1.25, 0.0), Vector3(2.9, 1.25, 1.2)))
			o.append(_bx("wheels", Vector3(-3.23, -1.25, 0.0), Vector3(-0.62, 1.25, 1.2)))
			o.append(_bx("pillar", Vector3(-0.62, -0.22, 1.5), Vector3(-0.18, 0.22, 2.95)))
			for fb: float in [-0.9, -1.9, -2.9, -3.62]:
				o.append(_bx("bunk", Vector3(fb - 0.08, -1.25, 1.2), Vector3(fb + 0.08, 1.25, 1.42)))
				for s: float in [-1.0, 1.0]:
					o.append(_cp("stake", Vector3(fb, s * 1.16, 1.35), Vector3(fb, s * 1.26, 3.0), 0.055))
		"fs":
			o.append(_bx("hull", Vector3(-2.15, -1.07, 0.5), Vector3(2.15, 1.07, 1.22)))
			o.append(_bx("tracks", Vector3(-2.3, -1.72, 0.0), Vector3(2.3, -1.04, 1.05)))
			o.append(_bx("tracks", Vector3(-2.3, 1.04, 0.0), Vector3(2.3, 1.72, 1.05)))
			o.append(_bx("blade", Vector3(2.55, -1.74, 0.06), Vector3(2.88, 1.74, 1.12)))
			for s: float in [-1.0, 1.0]:
				o.append(_cp("arch", Vector3(-1.85, s * 0.95, 1.2), Vector3(-2.95, s * 0.62, 3.0), 0.11))
			o.append(_cp("arch", Vector3(-2.95, -0.8, 3.0), Vector3(-2.95, 0.8, 3.0), 0.13))
	return o


## The moving crane as capsules [name, a, b, r] (hull frame): booms, the head or grapple, a carried log, a falling tree.
static func _movers(key: String, a: Dictionary) -> Array:
	var o: Array = []
	var tp := track_pts(key, a)
	if key == "fs":
		var hc := Vector3(0.0, 0.0, 1.22)
		var sw := float(a.get("sw", 0.0))
		var wr: Vector3 = a.get("Wr", FS_TREE.Wr)
		o.append(["boom1", hc + _rt(Vector3(1.0, 0.55, 0.9), sw, 0.0), tp.K, 0.25])
		o.append(["boom2", tp.K, tp.W, 0.21])
		o.append(["head", tp.W, hc + _rt(wr + _rt(Vector3(0.6, 0.0, -1.5), 0.0, float(a.get("hpitch", 0.0))), sw, 0.0), 0.42])
	else:
		var cr: Array = CR[key]
		var p0: Vector3 = cr[0]
		var sl := float(a.get("sl", PI))
		var w := float(cr[4])
		var Wt: Vector3 = a.get("Wt", Vector3.ZERO)
		o.append(["boom1", WU.crane_pt(p0, sl, Vector3(0, 0, 0.22)), tp.K, w * 0.62])
		o.append(["boom2", tp.K, tp.W, w * 0.55])
		if key == "hw":   # the head body: from the rotator along the head (upright: down to the saw; level: along the log)
			o.append(["head", tp.W, WU.crane_pt(p0, sl, Wt + _rt(Vector3(0.0, 0.0, -1.4), float(a.get("hyaw", 0.0)), float(a.get("tilt", 0.0)))), 0.18])
		else:   # the grapple saw: rotator link to the top of the jaws
			o.append(["head", tp.W, (tp.G as Vector3) + Vector3(0, 0, 0.22), 0.14])
		if tp.has("tree"):
			o.append(["tree", WU.crane_pt(p0, sl, Wt + _rt(Vector3(0.28, 0.0, -1.55 - float(a.get("feed", 0.0))), float(a.get("hyaw", 0.0)), float(a.get("tilt", 0.0)))), tp.tree, 0.22])
	if tp.has("l0"):
		o.append(["log", tp.l0, tp.l1, 0.21])
	return o


## Logs on board as capsules (what the load layer draws for n logs).
static func _load_caps(key: String, a: Dictionary, n: int) -> Array:
	var o: Array = []
	var src: Array = WU.fs_stems(String(a.get("fs", "gstem")), float(a.get("fsb", 0.0))) if key == "fs" else WU.slots(key)
	for i in mini(n, src.size()):
		o.append(_cp("load", src[i][0], src[i][1], float(src[i][2])))
	return o


## Worst clearance of pose a with n logs on board: [metres, "part vs obstacle"].
static func _pose_clear(key: String, a: Dictionary, n: int) -> Array:
	var best := [INF, ""]
	var obs := _obstacles(key) + _load_caps(key, a, n)
	var in_col := absf(float(a.get("kdx", 0.0))) < 0.05 and absf(float(a.get("kdy", 0.0))) < 0.05
	for m in _movers(key, a):
		var nm := String(m[0])
		for o: Dictionary in obs:
			var on := String(o.n)
			if nm == "boom1" and on == "pillar":
				continue
			if nm == "tree" and (on == "load" or on == "stake" or on == "bunk" or on == "wheels"):
				continue
			if nm == "log" and key == "fs" and (on == "load" or on == "arch"):   # the stem lies on the bunch and on the arch's rest
				continue
			if nm == "log" and key != "fs" and in_col and (on == "load" or on == "stake" or on == "bunk"):   # in its own slot column
				continue
			var c := _clr(m, o)
			if c < float(best[0]):
				best = [c, "%s vs %s" % [nm, on]]
		if nm != "tree" and not (nm == "log" and key == "fs"):
			var gz := minf((m[1] as Vector3).z, (m[2] as Vector3).z) - float(m[3])
			if gz < float(best[0]):
				best = [gz, "%s vs ground" % nm]
	return best


## Every pose a frame can show (count samples 0, middle, max - 1): [label, pose, logs on board].
static func _check_poses(key: String) -> Array:
	var mx := int(MAXL[key])
	var out: Array = []
	for kind in ["cut", "unload"]:
		for j in nframes(key, kind):
			var fsp := fspec(key, kind, j)
			for k in [0, mx / 2, mx - 1]:
				var n: int = k + 1 if String(fsp.pc) == "nol" else clampi(k + int(fsp.lofs), 0, mx)
				out.append(["%s %d k%d" % [kind, j, k], wpose(key, kind, j, k, n), n])
	for f in ["w12_park", "w12_off", "w12_haul_0", "idle"]:
		out.append([f, pose(key, f), mx])
	return out


static func _geo_checks(key: String) -> void:
	var id := String(IDS[key])
	var sc := float(SCALE[key])
	if key == "hw":   # the yard rest pose the yard lane reads must be this generator's IK result
		var kw := ik("hw", 2.4, 0.6)
		var yk: Vector3 = WU.YARD_REST.K
		if (kw[0] as Vector3).distance_to(yk) > 0.01:
			FAILS.append("%s YARD_REST.K %s is not the IK knee %s" % [id, str(yk), str(kw[0])])
	var worst := [INF, ""]
	var bad := {}   # "part vs obstacle" -> [worst, first frame label, frames]
	for e in _check_poses(key):
		var c := _pose_clear(key, e[1], int(e[2]))
		if float(c[0]) < float(worst[0]):
			worst = [float(c[0]), "%s: %s" % [String(e[0]), String(c[1])]]
		if float(c[0]) < 0.0:
			var b: Array = bad.get(String(c[1]), [0.0, String(e[0]), 0])
			bad[String(c[1])] = [minf(float(b[0]), float(c[0])), String(b[1]) if int(b[2]) > 0 else String(e[0]), int(b[2]) + 1]
	for nm in bad:
		FAILS.append("%s crane contact %s: worst %.2f m, %d poses, first at %s" % [id, String(nm), float(bad[nm][0]) * sc, int(bad[nm][2]), String(bad[nm][1])])
	print("G12_WOOD_UNITS %s CLEARANCE worst=%.3f m (%s) %s" % [id, float(worst[0]) * sc, String(worst[1]), "ok" if float(worst[0]) >= 0.0 else "FAIL"])
	var mx := int(MAXL[key])
	var smax := 0.0
	var tmax := 0.0
	var where := ""
	for kind in ["cut", "unload"]:
		var n := nframes(key, kind)
		for k in [0, mx - 1]:
			for j in n:
				var a := track_pts(key, wpose(key, kind, j, k, k))
				var b := track_pts(key, wpose(key, kind, (j + 1) % n, k, k))
				var s := pts_step(a, b, false) * sc
				if s > smax:
					smax = s
					where = "%s %d>%d k%d" % [kind, j, (j + 1) % n, k]
				if a.has("tree") and b.has("tree"):
					tmax = maxf(tmax, (a.tree as Vector3).distance_to(b.tree) * sc)
	if smax > STEP_LIMIT:
		FAILS.append("%s crane step %.2f m > %.2f at %s" % [id, smax, STEP_LIMIT, where])
	print("G12_WOOD_UNITS %s STEP max=%.3f m limit=%.2f at %s, falling tree top %.2f m/frame; frames cut=%d unload=%d %s" % [id, smax,
		STEP_LIMIT, where, tmax, nframes(key, "cut"), nframes(key, "unload"), "ok" if smax <= STEP_LIMIT else "FAIL"])


static func _info() -> void:
	for key in KEYS:
		var line := "%s cut=%d unload=%d" % [key, nframes(key, "cut"), nframes(key, "unload")]
		for kind in ["cut", "unload"]:
			var cnt := {}
			for j in nframes(key, kind):
				var pc := String(fspec(key, kind, j).pc)
				cnt[pc] = int(cnt.get(pc, 0)) + 1
			line += " %s%s" % [kind, str(cnt)]
		print("G12_WOOD_UNITS INFO %s" % line)
		_geo_checks(key)
	print("G12_WOOD_UNITS INFO YARD_REST %s DROP %s" % [str(WU.YARD_REST), str(DROP)])
	for f in FAILS:
		print("G12_WOOD_UNITS FAIL %s" % String(f))


# ------------------------------------------------------------------ layers (wood12pv3)
## Layer atlas pages: PAGE x PAGE normal pixels, GAP clear pixels round each cell (hi-def pages: the same layout x 2).
const PAGE := 1020
const GAP := 2
## Per vehicle while drawing: lid*8+row -> [Rect2i in the cell (normal px), img, mask, hd img, hd mask] (cropped).
static var LAY := {}
## Per vehicle: the finished w12 table (for the contact sheet).
static var TBL := {}
static var MISM := {}
static var EDGE_PX := 0   # front-layer edge pixels added by _edge_fill (wood12pv4)


static func _bbox(b: PackedByteArray, w: int, h: int) -> Rect2i:
	var x0 := w
	var y0 := h
	var x1 := -1
	var y1 := -1
	var i := 3
	for y in h:
		for x in w:
			if b[i] > 0:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				y0 = mini(y0, y)
				y1 = maxi(y1, y)
			i += 4
	return Rect2i() if x1 < 0 else Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)


## Pixels of t (and its mask tm) that differ from base: [layer bytes, layer mask bytes, pixels t lacks that base has].
static func _diff(t: PackedByteArray, tm: PackedByteArray, base: PackedByteArray) -> Array:
	var o := PackedByteArray()
	o.resize(t.size())
	var om := PackedByteArray()
	om.resize(t.size())
	var lost := 0
	for i in range(0, t.size(), 4):
		if t[i] != base[i] or t[i + 1] != base[i + 1] or t[i + 2] != base[i + 2] or t[i + 3] != base[i + 3]:
			if t[i + 3] > 0:
				for c in 4:
					o[i + c] = t[i + c]
					om[i + c] = tm[i + c]
			else:
				lost += 1
	return [o, om, lost]


## Pixels of t whose object id is id (the crane in front): [bytes, mask bytes].
static func _by_id(t: PackedByteArray, tm: PackedByteArray, ids: PackedInt32Array, id: int) -> Array:
	var o := PackedByteArray()
	o.resize(t.size())
	var om := PackedByteArray()
	om.resize(t.size())
	for p in ids.size():
		if ids[p] == id and t[p * 4 + 3] > 0:
			for c in 4:
				o[p * 4 + c] = t[p * 4 + c]
				om[p * 4 + c] = tm[p * 4 + c]
	return [o, om]


## dst with every opaque pixel of src over it (in place).
static func _over(dst: PackedByteArray, src: PackedByteArray) -> void:
	for i in range(0, src.size(), 4):
		if src[i + 3] > 0:
			dst[i] = src[i]
			dst[i + 1] = src[i + 1]
			dst[i + 2] = src[i + 2]
			dst[i + 3] = src[i + 3]


## Pixels where a composite differs from the true render (opaque true pixel off by > 40 summed, or extra opaque).
static func _mismatch(t: PackedByteArray, c: PackedByteArray) -> int:
	var n := 0
	for i in range(0, t.size(), 4):
		if t[i + 3] > 0:
			if c[i + 3] == 0 or absi(t[i] - c[i]) + absi(t[i + 1] - c[i + 1]) + absi(t[i + 2] - c[i + 2]) > 40:
				n += 1
		elif c[i + 3] > 0:
			n += 1
	return n


## Front layer edge fill (wood12pv4): the render darkens the pixels of whatever lies right beside a crane part (its
## contact edge), so a log pixel next to the boom has a colour that only exists with the crane there. Adds to the front
## layer f (in place) every opaque truth pixel t within rad px of a crane pixel (ids == mov) that the body + full-load
## composite c gets wrong (> 40 summed, as _mismatch). Returns the pixels added.
static func _edge_fill(t: PackedByteArray, tm: PackedByteArray, ids: PackedInt32Array, mov: int, c: PackedByteArray,
		f: PackedByteArray, fm: PackedByteArray, w: int, h: int, rad: int) -> int:
	var added := 0
	for y in h:
		for x in w:
			var p := y * w + x
			var i := p * 4
			if t[i + 3] == 0 or ids[p] == mov or f[i + 3] > 0:
				continue
			if c[i + 3] > 0 and absi(t[i] - c[i]) + absi(t[i + 1] - c[i + 1]) + absi(t[i + 2] - c[i + 2]) <= 40:
				continue
			var near := false
			for dy in range(-rad, rad + 1):
				var yy := y + dy
				if yy < 0 or yy >= h or near:
					continue
				for dx in range(-rad, rad + 1):
					var xx := x + dx
					if xx >= 0 and xx < w and ids[yy * w + xx] == mov:
						near = true
						break
			if near:
				for k in 4:
					f[i + k] = t[i + k]
					fm[i + k] = tm[i + k]
				added += 1
	return added


## Debug (W12_DUMP=dir): truth | composite | front layer | mismatch pixels (red), side by side, 4x.
static func _dump(dir: String, nm: String, t: PackedByteArray, c: PackedByteArray, f: PackedByteArray, fw: int, fh: int) -> void:
	var m := PackedByteArray()
	m.resize(t.size())
	for i in range(0, t.size(), 4):
		var bad := false
		if t[i + 3] > 0:
			bad = c[i + 3] == 0 or absi(t[i] - c[i]) + absi(t[i + 1] - c[i + 1]) + absi(t[i + 2] - c[i + 2]) > 40
		elif c[i + 3] > 0:
			bad = true
		m[i] = 255 if bad else t[i] / 3
		m[i + 1] = 0 if bad else t[i + 1] / 3
		m[i + 2] = 0 if bad else t[i + 2] / 3
		m[i + 3] = 255
	var out := Image.create(fw * 4, fh, false, Image.FORMAT_RGBA8)
	var q := 0
	for b in [t, c, f, m]:
		out.blit_rect(Image.create_from_data(fw, fh, false, Image.FORMAT_RGBA8, b), Rect2i(0, 0, fw, fh), Vector2i(q * fw, 0))
		q += 1
	out.resize(fw * 16, fh * 4, Image.INTERPOLATE_NEAREST)
	DirAccess.make_dir_recursive_absolute(dir)
	out.save_png(dir.path_join(nm + ".png"))


## Body cell (col, row) of a sheet image at density d as bytes.
static func _body(out: Dictionary, sp: Dictionary, col: int, r: int, d: int) -> PackedByteArray:
	var fw := int(sp.fw) * d
	var fh := int(sp.fh) * d
	var img: Image = out.images[String(sp.file) if d == 1 else String(sp.hd.file)]
	var c := img.get_region(Rect2i(col * fw, r * fh, fw, fh))
	if c.get_format() != Image.FORMAT_RGBA8:
		c.convert(Image.FORMAT_RGBA8)
	return c.get_data()


## Stores layer lid row r from its full-cell bytes per density (dd[d] = [bytes, mask]), cropped to the union of the
## normal and hi-def opaque areas.
static func _put(lid: int, r: int, dd: Dictionary, fw: int, fh: int) -> void:
	var u := _bbox(dd[1][0], fw, fh)
	if dd.has(2):
		var b2 := _bbox(dd[2][0], fw * 2, fh * 2)
		if b2.size.x > 0:
			var h := Rect2i(b2.position.x / 2, b2.position.y / 2, (b2.end.x + 1) / 2 - b2.position.x / 2, (b2.end.y + 1) / 2 - b2.position.y / 2)
			u = h if u.size.x == 0 else u.merge(h)
	if u.size.x == 0:
		LAY[lid * 8 + r] = [Rect2i(), null, null, null, null]
		return
	var e: Array = [u]
	for d in [1, 2]:
		if dd.has(d):
			var k: int = d
			for q in 2:
				var im := Image.create_from_data(fw * k, fh * k, false, Image.FORMAT_RGBA8, dd[d][q])
				e.append(im.get_region(Rect2i(u.position * k, u.size * k)))
		else:
			e.append_array([null, null])
	LAY[lid * 8 + r] = e


## Full-cell bytes of a stored layer at density d (transparent where it has nothing).
static func _full(lid: int, r: int, d: int, fw: int, fh: int) -> PackedByteArray:
	var img := Image.create(fw * d, fh * d, false, Image.FORMAT_RGBA8)
	var e: Array = LAY.get(lid * 8 + r, [Rect2i()])
	var u: Rect2i = e[0]
	if u.size.x > 0 and e[1 if d == 1 else 3] != null:
		img.blit_rect(e[1 if d == 1 else 3], Rect2i(Vector2i.ZERO, u.size * d), u.position * d)
	return img.get_data()


## The pose a frame shows with n logs on board (rest and cycle frames by name).
static func _npose(key: String, f: String, n: int) -> Dictionary:
	var a := pose(key, f)
	a["load"] = n
	return a


## The bare body pose under the log layers of a context (hw / lt "bunk"; feller "gstem" cutting, "hitch" otherwise).
static func _ctx_pose(key: String, ctx: String) -> Dictionary:
	if key != "fs":
		return pose(key, "w12_bare")
	var a: Dictionary
	if ctx == "gstem":
		a = wpose(key, "cut", 0, 0, 0)
	else:
		a = rest(key)
	a.merge({"bare": true, "btong": true, "puff": -1.0, "beacon": 1.0}, true)
	return a


## Track one composite-vs-true result (worst per vehicle; FAIL over MISMATCH_LIMIT).
static func _mm(key: String, n: int, what: String) -> void:
	var w: Array = MISM.get(key, [0, ""])
	if n > int(w[0]):
		MISM[key] = [n, what]
	if n > MISMATCH_LIMIT:
		FAILS.append("%s layered picture differs from the true render by %d px at %s" % [String(IDS[key]), n, what])


## The layer atlas and the w12 table v2 of one vehicle (see the header): log layers per count, front layers per frame,
## per-count crane layers, packed into pages; every front-layer frame is checked layered against the true render at
## 1 and max logs in all 8 facings, every per-count cell by construction (pixels it cannot cover count).
static func _layers(out: Dictionary, key: String) -> void:
	var id := String(IDS[key])
	var sp: Dictionary = out.manifest.vehicles[id]
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var piv := Vector2(float(sp.pivot[0]), float(sp.pivot[1]))
	var frames: Array = sp.frames
	var mx := int(MAXL[key])
	var dens: Array = [1] if FAST or not sp.has("hd") else [1, 2]
	var t0 := Time.get_ticks_msec()
	LAY.clear()
	var nlay := 0
	var ctxs: Array = ["gstem", "hitch"] if key == "fs" else ["bunk"]
	var lbase := {}
	for ctx in ctxs:   # log layers: bare body with n logs against it with none
		lbase[ctx] = nlay
		var a0 := _ctx_pose(key, String(ctx))
		for r in 8:
			var z := {}
			for d in dens:
				z[d] = _cell(key, r, a0, d, fw, fh, piv)
			for n in range(1, mx + 1):
				var dd := {}
				for d in dens:
					var a := a0.duplicate()
					a["load"] = n
					var t := _cell(key, r, a, d, fw, fh, piv)
					var df := _diff(t[0], t[2], z[d][0])
					dd[d] = [df[0], df[1]]
				_put(nlay + n - 1, r, dd, fw, fh)
		nlay += mx
	print("G12_WOOD_UNITS %s log layers %d t=%ds" % [id, nlay, (Time.get_ticks_msec() - t0) / 1000])
	var rest_ctx := "hitch" if key == "fs" else "bunk"
	var haul: Array = []
	for j in MOVE_N:
		haul.append("w12_haul_%d" % j)
	var fl: Array = []   # front layers: [frame, log layer base]
	for kind in ["cut", "unload"]:
		if key == "fs" and kind == "unload":
			continue   # the hitch goes down in per-count frames; after the drop nothing is on board
		for j in nframes(key, kind):
			var pc := String(fspec(key, kind, j).pc)
			if pc == "none" or pc == "body":
				fl.append([_wname(kind, j), int(lbase["gstem" if key == "fs" else "bunk"]), pc == "body"])
	for f in ["w12_park", "w12_off"] + haul:
		fl.append([f, int(lbase[rest_ctx])])
	var fid := {}
	for e in fl:
		var f := String(e[0])
		var lb := int(e[1])
		# wood12pv5: a "body" frame has a fix layer per count (checked there), so no edge fill from the full load (its
		# log pixels are wrong for smaller loads) and no 1 / max check here
		var perc: bool = e.size() > 2 and bool(e[2])
		var col := frames.find(f)
		fid[f] = nlay
		for r in 8:
			var dd := {}
			for d in dens:
				var full := _npose(key, f, mx)
				var tg := full.duplicate()
				tg["tag"] = true
				var ti := _cell(key, r, tg, d, fw, fh, piv)
				var tt := _cell(key, r, full, d, fw, fh, piv)
				dd[d] = _by_id(tt[0], tt[2], ti[1], WU.OBJ_MOV)
				var cmx := _body(out, sp, col, r, d)
				if LAY.has((lb + mx - 1) * 8 + r):
					_over(cmx, _full(lb + mx - 1, r, d, fw, fh))
				_over(cmx, dd[d][0])
				if not perc:
					EDGE_PX += _edge_fill(tt[0], tt[2], ti[1], WU.OBJ_MOV, cmx, dd[d][0], dd[d][1], fw * d, fh * d, d)
				if d == 1 and not perc:
					for n in [1, mx]:
						var truth: PackedByteArray = tt[0] if n == mx else _cell(key, r, _npose(key, f, n), 1, fw, fh, piv)[0]
						var comp := _body(out, sp, col, r, 1)
						_over(comp, _full(lb + n - 1, r, 1, fw, fh) if LAY.has((lb + n - 1) * 8 + r) else PackedByteArray())
						_over(comp, dd[1][0])
						var nm := _mismatch(truth, comp)
						_mm(key, nm, "%s row %d, %d logs" % [f, r, n])
						if nm > MISMATCH_LIMIT and OS.get_environment("W12_DUMP") != "":
							_dump(OS.get_environment("W12_DUMP"), "%s_%s_r%d_n%d" % [key, f, r, n], truth, comp, dd[1][0], fw, fh)
			_put(nlay, r, dd, fw, fh)
		nlay += 1
	print("G12_WOOD_UNITS %s front layers %d edge_px=%d t=%ds" % [id, fl.size(), EDGE_PX, (Time.get_ticks_msec() - t0) / 1000])
	var rows := {"cut": [], "unload": []}
	var ncl := 0
	for kind in ["cut", "unload"]:   # per-count crane layers: the true render against body + logs (+ front)
		for j in nframes(key, kind):
			var fsp := fspec(key, kind, j)
			var pc := String(fsp.pc)
			var name := "w12_bare" if pc == "bare" else _wname(kind, j)
			var lb: int = -1 if pc == "nol" or (key == "fs" and kind == "unload") else int(lbase["gstem" if key == "fs" else "bunk"])
			var f: int = -1 if pc == "bare" or pc == "nol" else int(fid.get(name, -1))
			var cb := -1
			if pc != "none":
				cb = nlay
				var col := frames.find(name)
				for k in mx:
					var n: int = k + 1 if pc == "nol" else k + int(fsp.lofs)   # wood12pv5: logs drawn = load + lofs
					for r in 8:
						var dd := {}
						for d in dens:
							var a := wpose(key, kind, j, k, n)
							if pc == "bare":
								a.merge({"puff": -1.0, "beacon": 1.0}, true)
							var t := _cell(key, r, a, d, fw, fh, piv)
							var comp := _body(out, sp, col, r, d)
							if lb >= 0 and n >= 1:
								_over(comp, _full(lb + n - 1, r, d, fw, fh))
							if f >= 0:
								_over(comp, _full(f, r, d, fw, fh))
							var df := _diff(t[0], t[2], comp)
							_mm(key, int(df[2]), "%s %d k%d row %d d%d (pixels a layer cannot clear)" % [kind, j, k, r, d])
							dd[d] = [df[0], df[1]]
						_put(nlay + k, r, dd, fw, fh)
				nlay += mx
				ncl += mx
			(rows[kind] as Array).append([name, lb, int(fsp.lofs), f, cb])
	print("G12_WOOD_UNITS %s crane layers %d t=%ds" % [id, ncl, (Time.get_ticks_msec() - t0) / 1000])
	# pack: tallest first, shelves across PAGE x PAGE pages
	var items: Array = []
	var mpx := 0
	for q in nlay * 8:
		var e: Array = LAY.get(q, [Rect2i()])
		if (e[0] as Rect2i).size.x > 0:
			items.append(q)
			var mb: PackedByteArray = (e[2] as Image).get_data()
			for i in range(3, mb.size(), 4):
				if mb[i] > 0:
					mpx += 1
	items.sort_custom(func(p, q): return (LAY[p][0] as Rect2i).size.y > (LAY[q][0] as Rect2i).size.y)
	var cells := PackedInt32Array()
	cells.resize(nlay * 8 * 7)
	for q in nlay * 8:
		cells[q * 7] = -1
	var pages: Array = []
	var px := GAP
	var py := GAP
	var rh := 0
	for q in items:
		var e: Array = LAY[q]
		var u: Rect2i = e[0]
		if px + u.size.x + GAP > PAGE:
			px = GAP
			py += rh + GAP
			rh = 0
		if pages.is_empty() or py + u.size.y + GAP > PAGE:
			var pg: Array = [Image.create(PAGE, PAGE, false, Image.FORMAT_RGBA8), Image.create(PAGE, PAGE, false, Image.FORMAT_RGBA8)]
			if dens.size() > 1:
				pg.append_array([Image.create(PAGE * 2, PAGE * 2, false, Image.FORMAT_RGBA8), Image.create(PAGE * 2, PAGE * 2, false, Image.FORMAT_RGBA8)])
			pages.append(pg)
			px = GAP
			py = GAP
			rh = 0
		var pi := pages.size() - 1
		var pgs: Array = pages[pi]
		for w in pgs.size():
			var k := 1 if w < 2 else 2
			(pgs[w] as Image).blit_rect(e[1 + w], Rect2i(Vector2i.ZERO, u.size * k), Vector2i(px, py) * k)
		var vals := [pi, px, py, u.size.x, u.size.y, u.position.x - int(piv.x), u.position.y - int(piv.y)]
		for c in 7:
			cells[q * 7 + c] = int(vals[c])
		px += u.size.x + GAP
		rh = maxi(rh, u.size.y)
	var pn: Array = []
	var pm: Array = []
	var hn: Array = []
	var hm: Array = []
	for i in pages.size():
		var pgs: Array = pages[i]
		pn.append("units/%s_w12_%d.png" % [id, i])
		pm.append("units/%s_w12_%d_mask.png" % [id, i])
		out.images[pn[i]] = pgs[0]
		out.images[pm[i]] = pgs[1]
		if pgs.size() > 2:
			hn.append("units/%s_w12_%d@2x.png" % [id, i])
			hm.append("units/%s_w12_%d@2x_mask.png" % [id, i])
			(pgs[2] as Image).fix_alpha_edges()
			out.images[hn[i]] = pgs[2]
			out.images[hm[i]] = pgs[3]
	var sc := float(SCALE[key])
	var top: Array = []
	var src: Array = WU.fs_stems("hitch") if key == "fs" else WU.slots(key)
	for n in mx:
		var m: Vector3 = ((src[n][0] as Vector3) + (src[n][1] as Vector3)) * 0.5 * sc
		top.append([snappedf(m.x, 0.001), snappedf(m.y, 0.001), snappedf(m.z, 0.001)])
	var rest_rows: Array = []
	for f in ["w12_park", "w12_off"] + haul:
		rest_rows.append([f, int(lbase[rest_ctx]), int(fid[f])])
	var dv: Vector3 = (DROP[key] as Vector3) * sc if DROP.has(key) else Vector3.ZERO
	var tbl := {"v": 2, "max": mx, "pick": PICK, "drop": DROP_PH, "off": "w12_off", "park": "w12_park", "bare": "w12_bare",
		"idle": ["idle", "idle12_1", "idle12_2"], "haul": haul, "haul_tile": snappedf(4.0 / (cycle_m(key) * sc), 0.0001),
		"cut": rows.cut, "unload": rows.unload, "rest": rest_rows,
		"layers": {"n": nlay, "pages": pn, "masks": pm, "hd_pages": hn, "hd_masks": hm, "page": PAGE, "gap": GAP, "cells": Array(cells)},
		"top": top, "drop_at": [snappedf(dv.x, 0.001), snappedf(dv.y, 0.001), snappedf(dv.z, 0.001)] if DROP.has(key) else [],
		"unload_one": key != "fs"}
	sp["w12"] = tbl
	TBL[key] = tbl
	LAY.clear()
	var w: Array = MISM.get(key, [0, "none"])
	print("G12_WOOD_UNITS %s LAYERS n=%d pages=%d cells=%d mask_px=%d MISMATCH worst=%d px (%s) limit=%d %s t=%ds" % [id, nlay,
		pages.size(), items.size(), mpx, int(w[0]), String(w[1]), MISMATCH_LIMIT, "ok" if int(w[0]) <= MISMATCH_LIMIT else "FAIL",
		(Time.get_ticks_msec() - t0) / 1000])


# ------------------------------------------------------------------ contact sheet (current art only)
## The picture the game shows: body cell (col, row r) with the layers lids over it, team tinted.
static func _compose(out: Dictionary, sp: Dictionary, col: int, r: int, lids: Array) -> Image:
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var b := _body(out, sp, col, r, 1)
	var mi: Image = out.images[String(sp.mask)].get_region(Rect2i(col * fw, r * fh, fw, fh))
	mi.convert(Image.FORMAT_RGBA8)
	var m := mi.get_data()
	var ly: Dictionary = (sp.w12 as Dictionary).layers
	var cl: Array = ly.cells
	for lid in lids:
		var q := (int(lid) * 8 + r) * 7
		if q < 0 or q >= cl.size() or int(cl[q]) < 0:
			continue
		var pg := int(cl[q])
		var w := int(cl[q + 3])
		var h := int(cl[q + 4])
		var at := Vector2i(int(cl[q + 5]) + int(sp.pivot[0]), int(cl[q + 6]) + int(sp.pivot[1]))
		var src := Rect2i(int(cl[q + 1]), int(cl[q + 2]), w, h)
		var li: PackedByteArray = (out.images[String(ly.pages[pg])] as Image).get_region(src).get_data()
		var lm: PackedByteArray = (out.images[String(ly.masks[pg])] as Image).get_region(src).get_data()
		for y in h:
			for x in w:
				var s := (y * w + x) * 4
				if li[s + 3] > 0:
					var t := ((at.y + y) * fw + at.x + x) * 4
					for c in 4:
						b[t + c] = li[s + c]
						m[t + c] = lm[s + c]
	return H.tint(Image.create_from_data(fw, fh, false, Image.FORMAT_RGBA8, b), Image.create_from_data(fw, fh, false, Image.FORMAT_RGBA8, m), L.TEAM)


## Layers of cycle entry e ([name, lb, lofs, f, cb]) with load logs on board working slot k.
static func _elids(e: Array, load: int, k: int) -> Array:
	var o: Array = []
	var n := load + int(e[2])
	if int(e[1]) >= 0 and n >= 1:
		o.append(int(e[1]) + n - 1)
	if int(e[3]) >= 0:
		o.append(int(e[3]))
	if int(e[4]) >= 0 and k >= 0:
		o.append(int(e[4]) + k)
	return o


static func _contact(out: Dictionary, dir: String, only: Array) -> void:
	var cells: Array = []
	for key in KEYS:
		if not only.has(key) or not TBL.has(key):
			continue
		var id := String(IDS[key])
		var sp: Dictionary = out.manifest.vehicles[id]
		var frames: Array = sp.frames
		var tb: Dictionary = TBL[key]
		var piv := Vector2(float(sp.pivot[0]), float(sp.pivot[1]))
		var mx := int(MAXL[key])
		var rl: Array = tb.rest
		var add := func(col: String, r: int, lids: Array, lab: String, sub: String) -> void:
			cells.append({"img": _compose(out, sp, frames.find(col), r, lids), "pivot": piv, "label": lab, "sub": sub, "figure": true})
		for r in 8:
			add.call("w12_park", r, [int(rl[0][1]) + mx - 1, int(rl[0][2])], String(NAMES[key]) if r == 0 else "", "FACING %d PARKED FULL" % r)
		var cut: Array = tb.cut
		var js := 0   # the cut frame that sets the log down: the last per-count frame before the lift away
		for j in cut.size():
			if int(cut[j][4]) >= 0:
				js = j
		js = maxi(0, js - maxi(1, cut.size() / 25))
		for ld in mx:
			add.call(String(cut[js][0]), 1, _elids(cut[js], ld, ld), "", "CUT: LOG %d ONTO %d" % [ld + 1, ld])
		var mid := mx / 2
		var stp := maxi(1, cut.size() / 12)
		for j in range(0, cut.size(), stp):
			add.call(String(cut[j][0]), 1, _elids(cut[j], mid, mid), "", "CUT %d/%d" % [j, cut.size()])
		for h in [0, 3]:
			add.call("w12_haul_%d" % h, 1, [int(rl[2 + h][1]) + mx - 1, int(rl[2 + h][2])], "", "HAUL FULL %d" % h)
		var unl: Array = tb.unload
		stp = maxi(1, unl.size() / 12)
		for j in range(0, unl.size(), stp):
			var ph := float(j) / unl.size()
			var lo := mid if ph < PICK or key == "fs" else mid - 1
			var k := lo - 1 if key == "fs" else (mid - 1 if ph < PICK else mid - 1)
			if key == "fs" and ph >= DROP_PH:
				lo = 0
				k = -1
			add.call(String(unl[j][0]), 1, _elids(unl[j], lo, k), "", "UNLOAD %d/%d" % [j, unl.size()])
		if key != "fs":   # the load going down: the frame just after the pick, load counting down
			var jp := int(ceil(PICK * unl.size()))
			for ld in range(mx - 1, -1, -2):
				add.call(String(unl[jp][0]), 1, _elids(unl[jp], ld, ld), "", "UNLOAD: %d LEFT" % ld)
		add.call("w12_off", 1, [int(rl[1][1]) + mx - 1, int(rl[1][2])], "", "OFF, DRIVER AT THE SAW")
		var wi: Image = out.images["wrecks/%s_wreck.png" % id]
		cells.append({"img": wi.get_region(Rect2i(0, int(sp.fh), int(sp.fw), int(sp.fh))), "pivot": piv, "label": "", "sub": "WRECK", "figure": true})
		while cells.size() % 8 != 0:
			cells.append({"img": Image.create(8, 8, false, Image.FORMAT_RGBA8), "label": "", "sub": ""})
	L.sheet(cells, 8, 2, "G12 TIMBER GATHERERS - GAME SPRITES AS SHOWN: BODY + LOG LAYERS + CRANE LAYERS; FILLING LOG BY LOG, CUT, HAUL, UNLOAD",
		dir.path_join("vehicles.png"), {"grid": true})
	print("G12_WOOD_UNITS contact=%s cells=%d" % [dir.path_join("vehicles.png"), cells.size()])
