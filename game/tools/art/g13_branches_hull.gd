extends "res://tools/art/g13_packages_hull.gd"
## G13 slice 7: the twelve borers as carriers of their branch part (g13_branches.gd), on the same footing as the vehicles of the package kits.
## Needle, Viper, Wraith, Delver and Atlas come from the art upgrade lane (the parent class builds them), the other seven from the models of
## g12_borer_models.gd in the very poses tools/art/g12_borers.gd drew their sheets in. Nothing of a borer is drawn anew.
const GB = preload("res://tools/art/g12_borers.gd")
const BM = preload("res://tools/art/g12_borer_models.gd")
const LB = preload("res://tools/art/g12_lib.gd")
const K13 = preload("res://tools/art/g13_branches_kits.gd")
const BORERS := ["a_mb_wraith", "a_mb_needle", "a_mb_viper", "a_mb_delver", "a_mb_badger", "a_mb_striker", "a_mb_watchdog", "a_mb_ironclad",
	"a_mb_titan", "a_mb_leviathan", "a_mb_phantom", "a_mb_atlas"]
const LANE_IDS := ["a_mb_wraith", "a_mb_needle", "a_mb_viper", "a_mb_delver", "a_mb_atlas"]
const DISC := 99            # object id of a pixel that belongs to the spinning cutter: no part is drawn there

var key := ""               # model key of g12_borer_models.gd
var _spin := {}


func _init(i: String) -> void:
	if LANE_IDS.has(i):
		super(i)
		return
	id = i
	src = "borer"
	key = String(GB.IDS.find_key(id))
	dir = "res://assets/art/g12_borers/"
	e = JSON.parse_string(FileAccess.get_file_as_string(dir + "manifest.json")).vehicles[id]
	seed = 400 + absi(key.hash()) % 97
	var plan := {}
	for rec in GB._plan12(key, int(e.fw)):
		plan[String(rec[0])] = rec[2]
	for nm in e.frames:
		var f := String(nm)
		poses[f] = _of_plan(plan[f]) if plan.has(f) else _of_name(f)


## Pose of an ANIM12 frame (GB._draw12).
func _of_plan(sp: Dictionary) -> Dictionary:
	var a := {"spin": float(sp.get("spin", 0.0)), "head": float(sp.get("head", -1.0)), "pose": sp.get("pose", {})}
	a.merge(sp.get("opt", {}), true)
	return a


## Pose of one of the first frames (GB._draw); recoil is the standing picture moved, damaged the standing picture scorched.
func _of_name(f: String) -> Dictionary:
	var a := {"spin": 0.0, "head": -1.0, "pose": {}}
	if GB.HEADS.has(key):
		a["head"] = 0.0 if f.begins_with("level_") else (32.0 if GB.BORE.has(f) else 10.0)
	if f.begins_with("level_"):
		a["spin"] = int(f.substr(6)) / 3.0
		a["lift"] = 0.012 * (int(f.substr(6)) % 2)
	match f:
		"move": a["lift"] = 0.02
		"track_1": a["pitch"] = 0.012
		"track_2": a["lift"] = 0.03
		"fire": a["pitch"] = -0.02
		"recoil": a["px"] = 1.0
	if GB.BORE.has(f):
		a["spin"] = float(GB.BORE[f][0])
		a["lift"] = float(GB.BORE[f][1])
		a["pitch"] = float(GB.BORE[f][2])
	return a


func hull_t(a: Dictionary, r: int, o := Vector2.ZERO) -> Dictionary:
	if src != "borer":
		return super(a, r, o)
	var lift := Vector3(0, 0, float(a.get("lift", 0.0)))
	var T := M.pose(o, V7.row_yaw(r), lift, float(a.get("pitch", 0.0)), float(a.get("roll", 0.0)))
	var fwd := float(a.get("fwd", 0.0))
	if fwd != 0.0:       # boring: the whole machine pushed ahead
		T = M.pose(o, V7.row_yaw(r), lift + M.wdir(T, Vector3(1, 0, 0)) * fwd, float(a.get("pitch", 0.0)), float(a.get("roll", 0.0)))
	return T


## The moving part a branch stands on: Delver's front drum, Watchdog's gun station, Ironclad's front shield. In the standing pose this is the
## hull's own frame (the seat measure of the check needs that); the kits step to the drum's axis or the ring themselves (g13_branches_kits.gd ROOT).
func turret_t(a: Dictionary, r: int, o := Vector2.ZERO) -> Dictionary:
	var T := hull_t(a, r, o)
	var p: Dictionary = a.get("pose", {}) if a.get("pose") is Dictionary else {}
	match id:
		"a_mb_delver":
			var yw := [0.0, 0.0]
			var pw := [0.0, 0.0]
			for i in 2:
				if a.has("worm"):
					yw[i] = 0.2 * sin(TAU * (float(a.worm) - i * 0.3))
				if a.has("dive"):
					pw[i] = 0.13 * sin(TAU * (float(a.dive) - i * 0.3))
			var up := float((ctx.u as Dictionary).get("up", 0.0))
			var root := K13.ROOT["hard_bite"] as Vector3
			return M.sub(M.sub(M.sub(T, Vector3(0, 0, up), yw[1] * 0.5, pw[1] * 0.5), root, yw[0], -pw[0]), -root - Vector3(0, 0, up))
		"a_mb_watchdog":
			var ring := K13.ROOT["crossfire"] as Vector3
			return M.sub(M.sub(T, ring, float(p.get("yaw", 0.0))), -ring)
		"a_mb_ironclad":
			return M.sub(T, Vector3(float(p.get("thrust", 0.0)), 0.0, 0.0))
	return T


## The standing pose with nothing but the gun tipped up, for a part that stands on the gun ring beside the tipping cradle; {} for all others.
func elevated() -> Dictionary:
	if id != "a_mb_watchdog":
		return {}
	var a: Dictionary = pose("idle").duplicate(true)
	a["pose"] = (a.get("pose", {}) as Dictionary).merged({"elev": 0.35}, true)
	return a


func body(a: Dictionary, r: int, hk: float, o := Vector2.ZERO) -> Array:
	if src != "borer":
		return super(a, r, hk, o)
	var S: Array = []
	LB.SPIN = float(a.get("spin", 0.0))
	LB.WAVE = -1.0
	LB.WAVE_V = false
	LB.HEAD = float(a.get("head", -1.0))
	BM.POSE = a.get("pose", {})
	GB.HDK = int(hk)
	GB._build(key, S, hull_t(a, r, o))
	GB.HDK = 1
	BM.POSE = {}
	LB.SPIN = 0.0
	LB.HEAD = -1.0
	return S


## All pixels the spin layer ever fills in row r at density hk: bytes of one cell.
func spin_px(r: int, hk: int) -> PackedByteArray:
	var k := "%d %d" % [r, hk]
	if _spin.has(k):
		return _spin[k]
	var by := PackedByteArray()
	var sp = e.get("spin12")
	if sp is Dictionary:
		if not _im.has("s%d" % hk):
			var f := dir + String(sp.file if hk == 1 else sp.hd_file)
			_im["s%d" % hk] = Image.load_from_file(ProjectSettings.globalize_path(f)) if FileAccess.file_exists(f) else load("res://presentation/art/cut13.gd").sheet(f)
		var cs := Vector2i(int(e.fw), int(e.fh)) * hk
		by.resize(cs.x * cs.y)
		for n in int(sp.n):
			var px := (_im["s%d" % hk] as Image).get_region(Rect2i(Vector2i(n, r) * cs, cs)).get_data()
			for i in by.size():
				if px[i * 4 + 3] > 12:
					by[i] = 1
	_spin[k] = by
	return by


## Must pose b have a column of its own beside pose a? The cutter is laid where it was while the borer moves under it (recoil, boring):
## a part that ends right at the disc has to be cut anew where its front moves a whole normal pixel.
func apart(a: Dictionary, b: Dictionary) -> bool:
	if not id in ["a_mb_watchdog", "a_mb_ironclad"]:
		return false
	if float(a.get("px", 0.0)) != float(b.get("px", 0.0)):
		return true
	var front := Vector3(1.32, 0, 1.6) if id == "a_mb_watchdog" else Vector3(5.1, 0, 1.62)
	for r in 8:
		var d := (M.scr_w(Vector2.ZERO, M.wm(turret_t(a, r), front)) - M.scr_w(Vector2.ZERO, M.wm(turret_t(b, r), front))) * 2.0
		if maxf(absf(d.x), absf(d.y)) >= 1.5:
			return true
	return false


## Is the cutter in this pose somewhere else than in the standing picture (the game then lays no spin layer over the frame)?
func cutter_moved(a: Dictionary) -> bool:
	return a.has("worm") or a.has("dive") or GB.HEADS.has(key) and float(a.get("head", 10.0)) in [0.0, 32.0]


## Marks in the object ids of a canvas (corner `at` from the drawing point) every pixel of the spinning cutter: no part is drawn there.
func disc(ids: PackedInt32Array, a: Dictionary, r: int, hk: int, at: Vector2i, size: Vector2i) -> PackedInt32Array:
	var by := spin_px(r, hk)
	if by.is_empty() or cutter_moved(a):
		return ids
	var o := ids.duplicate()
	var cs := Vector2i(int(e.fw), int(e.fh)) * hk
	var c := Vector2i(int(e.pivot[0]), int(e.pivot[1])) * hk + at
	for y in size.y:
		for x in size.x:
			var q := c + Vector2i(x, y)
			if q.x >= 0 and q.y >= 0 and q.x < cs.x and q.y < cs.y and by[q.y * cs.x + q.x] == 1:
				o[y * size.x + x] = DISC
	return o
