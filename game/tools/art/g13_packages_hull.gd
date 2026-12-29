extends RefCounted
## G13 slice 7: the vehicles that carry the visible package kits (g13_packages.gd). One object per vehicle: it knows the live sheet the game
## loads, builds the same model in the pose of any of its frames, and says where hull and turret stand in that frame. Nothing here is drawn anew:
## 24 vehicles come from the art upgrade lane (g14_upgrade/up14_models.gd), three from g12_roster_models_veh.gd, the harwarder from g12_wood_units.gd.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const RB = preload("res://tools/art/g12_rb.gd")
const G7V = preload("res://tools/art/g61_anim_veh.gd")
const RV = preload("res://tools/art/g12_roster_models_veh.gd")
const LANE := "res://tools/art/g14_upgrade/up14_models.gd"
const W14 = preload("res://tools/art/g14_upgrade/upg_work14.gd")
const ROSTER := ["a_cg_apc", "a_cg_suit_cage_truck", "a_cg_ward_coach"]
const WOOD := "a_timber_harwarder"
## The point the roster models lean and turn about (their own _hull call).
const LEAN := {"a_cg_apc": 1.3, "a_cg_suit_cage_truck": 1.0, "a_cg_ward_coach": 1.6}
const ARMOURED := ["mbt", "ifv", "a_old_tank", "a_laser_tank", "a_spaag", "a_guided_arty", "a_sp_howitzer", "a_g71_breacher", "a_g71_flame_tank",
	"g71_hunter_tank", "a_apc", "a_cg_apc", "g7_cn_strike_apc", "g7_op_tactical_apc"]
const TRUCKS := ["a_aerostat", "a_ambulance", "a_bridge_layer", "a_cg_suit_cage_truck", "a_cg_ward_coach", "a_command_vehicle", "a_ew_truck", "a_g71_mlrs",
	"a_loiter_truck", "a_mine_clearer", "a_mlrs", "a_recon_car", "a_timber_harwarder", "logistics_truck"]
## Centre of the ring a turning turret stands on, where the model turns it in its standing frames (pose key scan).
const RING := {"mbt": Vector3(0.15, 0, 0), "ifv": Vector3(-0.1, 0.15, 0), "a_old_tank": Vector3(0.45, 0, 0), "a_sp_howitzer": Vector3(-1.2, 0, 0),
	"a_spaag": Vector3(0.1, 0, 0), "a_apc": Vector3(0.6, 0.45, 0)}
## The two tanks whose turret is a picture of its own (presentation/view/turret13.gd).
const SPLIT := ["mbt", "ifv"]

var id := ""
var src := "lane"          # lane | roster | wood
var e := {}                # the live manifest entry
var dir := ""
var ctx := {}
var ros: GDScript
var wood: GDScript
var poses := {}            # frame name -> pose
var off := Vector2.ZERO    # drawing origin from the live pivot (px at 1x)
var seed := 1


func _init(i: String) -> void:
	id = i
	var g := "g14_upgrade"
	if ROSTER.has(id):
		g = "g12_roster"
		src = "roster"
	elif id == WOOD:
		g = "g12_wood_units"
		src = "wood"
	dir = "res://assets/art/%s/" % g
	e = JSON.parse_string(FileAccess.get_file_as_string(dir + "manifest.json")).vehicles[id]
	if src == "lane":
		var scr: GDScript = load(LANE)
		var u: Dictionary = (scr.get_script_constant_map().UNITS[id] as Dictionary).duplicate(true)
		var fr: Dictionary = u.get("frames", {})
		fr.merge(W14.frames(id), true)
		u["frames"] = fr
		var mz = W14.muzzle(id)
		if mz is Vector3:
			u["muzzle"] = mz
		ctx = RB._ctx(id, {"sp": e}, {"lib": scr, "u": u, "file": LANE})
		ctx["off"] = Vector2.ZERO
		seed = int(ctx.seed)
		var nb := _count()
		var cyc := float(RB.motion(ctx, int(nb[1]))[0])
		if String(ctx.kind) == "track":
			ctx["rock"] = RB.rock_amp(ctx)
		var pl: Dictionary = RB.plan(ctx, nb, cyc, true)
		for k in pl:
			for x in pl[k]:
				poses[x[0]] = x[1]
		for nm in e.frames:
			if not poses.has(nm) and not String(nm).begins_with("bare_") and not String(nm).begins_with("hull"):
				poses[nm] = RB.old_pose(ctx, String(nm), cyc)
	elif src == "roster":
		ros = load("res://tools/art/g12_roster.gd")
		seed = 300 + absi(id.hash()) % 97
		var pl: Dictionary = ros._plan(ros.get_script_constant_map().RIG[id], _count(), id)
		for k in pl:
			for x in pl[k]:
				poses[x[0]] = x[1]
		poses.merge({"idle": {"base": 1.0}, "move": {"base": 1.0, "lift": 0.02}, "track_1": {"base": 1.0, "pitch": 0.012}, "track_2": {"base": 1.0, "lift": 0.03},
			"fire": {"base": 1.0, "pitch": -0.03}, "damaged": {"base": 1.0}, "recoil": {"base": 1.0, "px": 1.0}}, true)
	else:
		wood = load("res://tools/art/g12_wood_units.gd")
		seed = 500 + absi("hw".hash()) % 97
		for nm in e.frames:
			poses[nm] = wood.pose("hw", String(nm))
		poses["recoil"]["px"] = 1.0
	for nm in e.frames:
		var s := String(nm)
		var base := "idle" if s == "hull" else ("move" if s == "hull_move" else s.trim_prefix("bare_"))
		if not poses.has(s):
			poses[s] = (poses.get(base, {}) as Dictionary).duplicate()
			if s != base:
				poses[s]["bare"] = 1.0


func pose(nm: String) -> Dictionary:
	return poses.get(nm, {})


## How many frames of each set the sheet in use has, in the order of RB.budget: a sheet redrawn in a larger cell kept its old number.
func _count() -> Array:
	var n := [1, 0, 3, 0]
	for nm in e.frames:
		for k in [[0, "idle12_"], [1, "move12_"], [3, "reload12_"]]:
			if String(nm).begins_with(k[1]):
				n[k[0]] += 1
	n[3] = maxi(2, n[3])
	return n


## Pixels at 1x a frame was moved after drawing (the recoil column of the older sheets is the standing picture, moved).
func shift(a: Dictionary, r: int) -> Vector2:
	if not a.has("px"):
		return Vector2.ZERO
	var d: Vector2 = G7V.screen_dir(r)
	return Vector2(-d.x * 2.0, -d.y * 2.0 + 1.0).round()


## The vehicle's own transform in pose a at row r, drawing origin o.
func hull_t(a: Dictionary, r: int, o := Vector2.ZERO) -> Dictionary:
	if src == "wood":       # the front frame with the cab (all its plates are there): it swings about the joint when steering
		var WU: GDScript = wood.WU
		return WU._hull(WU._piv(M.pose(o, V7.row_yaw(r)), Vector3(1.2, 0, 0), float(a.get("steer", 0.0)) * 0.32), a, Vector3(0, 0, 1.2))
	if src == "roster" and not a.has("base"):
		return RV._hull(M.pose(o, V7.row_yaw(r)), a, Vector3(0, 0, LEAN[id]))
	return M.pose(o, V7.row_yaw(r) + float(a.get("yaw", 0.0)), Vector3(0, 0, float(a.get("lift", 0.0))), float(a.get("pitch", 0.0)), float(a.get("roll", 0.0)))


## The turret's transform (metres from the hull's origin, turned about its ring); the hull's where nothing turns.
func turret_t(a: Dictionary, r: int, o := Vector2.ZERO) -> Dictionary:
	var T := hull_t(a, r, o)
	var sc := float(a.get("scan", 0.0))
	if not RING.has(id) or sc == 0.0:
		return T
	var c: Vector3 = RING[id]
	return M.sub(M.sub(T, c, sc), -c)


## The vehicle built in pose a at row r, density hk.
func body(a: Dictionary, r: int, hk: float, o := Vector2.ZERO) -> Array:
	if src == "lane":
		return RB._scene(ctx, r, a, hk, o)[0]
	var S: Array = []
	if src == "roster":
		if a.has("base"):       # the plain frames: the finished model is leaned as a whole
			RV.build(id, S, hull_t(a, r, o))
		else:                   # the moving ones: the model leans by itself, over its wheels or tracks
			RV.build(id, S, M.pose(o, V7.row_yaw(r)), a)
		if hk != 1.0:
			RB._scale(S, hk)
		return S
	wood.HDK = int(hk)
	wood._build("hw", S, M.pose(o, V7.row_yaw(r)), a)
	wood.HDK = 1
	return S


## One picture of the live sheet (density 1 or 2).
var _im := {}
func live(nm: String, r: int, hk: int) -> Image:
	if not _im.has(hk):
		var f := dir + String(e.file if hk == 1 else e.hd.file)
		_im[hk] = Image.load_from_file(ProjectSettings.globalize_path(f)) if FileAccess.file_exists(f) else load("res://presentation/art/cut13.gd").sheet(f)
	var cs := Vector2i(int(e.fw), int(e.fh)) * hk
	return (_im[hk] as Image).get_region(Rect2i(Vector2i((e.frames as Array).find(nm), r) * cs, cs))


## Share of the live picture's solid pixels that the model in this frame's pose hits (align() first): a wrong pose shows here.
func match_live(nm: String, r: int) -> float:
	var lv := live(nm, r, 1)
	var cv = P.Canvas.new(lv.get_width(), lv.get_height())
	var o := Vector2(float(e.pivot[0]), float(e.pivot[1])) + off + shift(pose(nm), r)
	var S := body(pose(nm), r, 1.0, o)
	M.render_z(cv, S, o, seed)
	C.selout(cv)
	var same := 0
	var all := 0
	for y in lv.get_height():
		for x in lv.get_width():
			var c := lv.get_pixel(x, y)
			if c.a > 0.9:
				all += 1
				var q: Color = (cv.img as Image).get_pixel(x, y)
				if absf(q.r - c.r) + absf(q.g - c.g) + absf(q.b - c.b) < 0.03 and q.a > 0.9:
					same += 1
	return float(same) / maxf(1.0, float(all))


## Finds `off`: the shift that lays the built standing picture exactly on the live one. Returns the share of equal pixels (0 to 1).
func align() -> float:
	var g := 80
	var w := int(e.fw) + 2 * g
	var h := int(e.fh) + 2 * g
	var piv := Vector2(float(e.pivot[0]), float(e.pivot[1]))
	var ds: Array = []
	var pics: Array = []
	for r in 8:
		var cv = P.Canvas.new(w, h)
		var S := body(pose("idle"), r, 1.0, piv + Vector2(g, g))
		if src != "lane" or not bool(ctx.fly):
			M.shadow(cv, S, piv + Vector2(g, g))
		M.render_z(cv, S, piv + Vector2(g, g), seed)
		C.selout(cv)
		var a := (cv.img as Image).get_used_rect()
		var b := live("idle", r, 1).get_used_rect()
		ds.append(Vector2i(b.end.x - a.end.x + g, b.end.y - a.end.y + g))
		pics.append(cv.img)
	ds.sort_custom(func(x, y): return x.x * 1000 + x.y < y.x * 1000 + y.y)
	off = Vector2(ds[4])
	var same := 0
	var all := 0
	for r in 8:
		var lv := live("idle", r, 1)
		for y in lv.get_height():
			for x in lv.get_width():
				var c := lv.get_pixel(x, y)
				var p := Vector2i(x + g - int(off.x), y + g - int(off.y))
				if c.a > 0.9 and p.x >= 0 and p.y >= 0 and p.x < w and p.y < h:
					all += 1
					var q: Color = (pics[r] as Image).get_pixelv(p)
					if absf(q.r - c.r) + absf(q.g - c.g) + absf(q.b - c.b) < 0.03 and q.a > 0.9:
						same += 1
	_reload_as_shown()
	return float(same) / maxf(1.0, float(all))


## The model opens a magazine hatch while reloading; some sheets in use were drawn without it. The pose the live picture shows is kept, or the
## hatch and its ammunition box would cut a hole into the kit over it.
func _reload_as_shown() -> void:
	for nm in e.frames:
		var a: Dictionary = pose(String(nm))
		if float(a.get("reload", 0.0)) <= 0.0:
			continue
		var q := match_live(String(nm), 1) + match_live(String(nm), 6)
		var b := a.duplicate()
		b.erase("reload")
		poses[nm] = b
		if match_live(String(nm), 1) + match_live(String(nm), 6) <= q:
			poses[nm] = a
