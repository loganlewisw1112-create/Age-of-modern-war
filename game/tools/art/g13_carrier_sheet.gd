extends SceneTree
## G13 LOG-01d-R: renders the freight carrier's cells (facings, big views, loading sequences, line-up, damage, night, GIF
## frames) to PNGs plus cells.json. tools/art/g13_carrier_compose.py joins them into docs/g13/carrier/carrier_sheet.png.
##   godot --headless --path . -s tools/art/g13_carrier_sheet.gd -- --tmp=<dir> [--part=facing,large,seq,goods,line,dmg,night,gif]
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const K = preload("res://tools/art/g13_carrier_model.gd")

const W := 600
const H := 330
const PIV := Vector2(300, 215)
const NAMES := ["steer", "facing", "large", "seq", "goods", "line", "dmg", "night", "bogie", "gif"]

var meta := {}
var gshift := 0.0
var tmp := ""


func _init() -> void:
	var args := {}
	for s in OS.get_cmdline_user_args():
		var t := String(s).trim_prefix("--")
		var i := t.find("=")
		args[t if i < 0 else t.substr(0, i)] = "" if i < 0 else t.substr(i + 1)
	tmp = String(args.get("tmp", ""))
	if tmp == "":
		print("G13_CARRIER need --tmp=<dir>")
		quit(1)
		return
	K.apc_dir = String(args.get("apc-src", ""))
	if not K.apc_ready():
		print("G13_CARRIER no APC model: pass --apc-src=<absolute dir holding upg_models4.gd> (read-only, not in the repo). Cells that carry or show the APC are skipped.")
	DirAccess.make_dir_recursive_absolute(tmp)
	var parts: PackedStringArray = String(args.get("part", ",".join(NAMES))).split(",")
	var t0 := Time.get_ticks_msec()
	for p in parts:
		call("_p_" + p)
	var ff := FileAccess.open(tmp.path_join("facts.json"), FileAccess.WRITE)
	ff.store_string(JSON.stringify(K.facts()))
	ff.close()
	var f := FileAccess.open(tmp.path_join("cells_%s.json" % ",".join(parts).replace(",", "-")), FileAccess.WRITE)
	f.store_string(JSON.stringify(meta))
	f.close()
	print("G13_CARRIER_CELLS parts=%s cells=%d ms=%d" % [",".join(parts), meta.size(), Time.get_ticks_msec() - t0])
	quit()


## One cell: carrier (a) at yaw with an optional extra scene callable and world offset.
func _cell(name: String, a: Dictionary, yaw: float, extra := Callable(), pos := Vector3.ZERO, ground := false) -> void:
	if String(a.get("load", "none")) == "apc" and not K.apc_ready():
		return
	var build := func(S: Array, T: Dictionary) -> void:
		if ground:
			_ground(S, T, pos.x)
		K.build(S, M.sub(T, pos), a)
		if extra.is_valid():
			extra.call(S, T)
	var res := L.render(build, yaw, W, H, PIV, 7)
	var T0 := M.pose(PIV, yaw)
	K.smoke_layer(res.img, M.sub(T0, pos), a)      # smoke is a pixel layer over the render (heavy damage only)
	(res.img as Image).save_png(tmp.path_join(name + ".png"))
	var lamps: Array = []
	for lp: Array in K.lamp_points(a):
		var sp := M.scr(M.sub(T0, pos), lp[0])
		var c: Color = lp[1]
		lamps.append([sp.x, sp.y, c.r, c.g, c.b, lp[2]])
	meta[name] = {"pivot": [PIV.x, PIV.y], "lamps": lamps, "yaw": yaw}
	if int(a.get("dmg", 0)) >= 1:      # where the near deck edge would be if the deck were level (the sheet draws it dashed)
		var zl := float(a.get("zd", K.ZD_TRAVEL)) + 0.1
		var e0 := M.scr(M.sub(T0, pos), Vector3(K.DECK_HL, -K.HW, zl))
		var e1 := M.scr(M.sub(T0, pos), Vector3(-K.DECK_HL, -K.HW, zl))
		meta[name]["level"] = [e0.x, e0.y, e1.x, e1.y]


## Tunnel floor for the GIF: lane edge lines and dashes fixed in the world so the carrier visibly drives along it.
func _ground(S: Array, T: Dictionary, shift: float) -> void:
	var pt := M.part(S, -1.0)
	for k in range(-6, 12):
		var f := k * 4.0 + fposmod(gshift, 4.0)
		M.dline(pt, T, Vector3(f, 0.0, 0.01), Vector3(f + 1.8, 0.0, 0.01), Color8(214, 204, 168), Vector3(0, 0, 1))
	for s: float in [-2.1, 2.1]:
		M.dline(pt, T, Vector3(-24.0, s, 0.01), Vector3(48.0, s, 0.01), Color8(214, 168, 58), Vector3(0, 0, 1))


func _a(o := {}) -> Dictionary:
	var d := {"zd": K.ZD_TRAVEL, "tw": 1.0, "clamp": 0.0, "load": "none", "lf": K.APC_LF, "dir": 1.0, "lamps": false, "rampA": 0.0, "rampB": 0.0}
	d.merge(o, true)
	return d


# ------------------------------------------------------------------ parts
func _p_steer() -> void:
	_cell("steer0", _a({"mode": 0}), PI / 2.0)
	_cell("steer1", _a({"mode": 1, "steer": 0.7}), PI / 2.0)
	_cell("steer2", _a({"mode": 1, "steer": -0.7}), PI / 2.0)
	_cell("steer3", _a({"mode": 2, "steer": 1.0}), PI / 2.0)


func _p_facing() -> void:
	for r in 8:
		_cell("facing_empty_r%d" % r, _a(), r * PI / 4.0)


func _p_large() -> void:
	var y := PI / 2.0
	_cell("large_empty", _a(), y)
	_cell("large_goods", _a({"load": "goods", "npal": 18, "clamp": 1.0}), y)
	_cell("large_apc", _a({"load": "apc", "clamp": 1.0}), y)
	_cell("large_apc_b", _a({"load": "apc", "clamp": 1.0, "dir": -1.0}), y + PI)


func _p_seq() -> void:
	var s := [
		["seq0", _a({"zd": 0.90, "tw": 1.0})],
		["seq1", _a({"zd": 0.80, "tw": 0.0, "rampA": 1.0, "load": "apc", "lf": 12.0})],
		["seq2", _a({"zd": 0.80, "tw": 0.0, "rampA": 1.0, "load": "apc", "lf": 8.6})],
		["seq3", _a({"zd": 0.80, "tw": 0.0, "rampA": 1.0, "load": "apc"})],
		["seq4", _a({"zd": 0.80, "tw": 1.0, "rampA": 0.0, "load": "apc", "clamp": 0.55})],
		["seq5", _a({"zd": 0.90, "tw": 1.0, "load": "apc", "clamp": 1.0, "lamps": true, "dir": -1.0})],
		["seq6", _a({"zd": 0.80, "tw": 0.0, "rampB": 1.0, "load": "apc", "lf": -2.0, "dir": -1.0})]]
	for c: Array in s:
		_cell(c[0], c[1], PI / 2.0 if c[0] != "seq6" else PI * 1.5)      # step 7 seen from end B, so ramp B is near the camera


func _p_goods() -> void:
	var s := [
		["goods0", _a({"zd": 0.80, "tw": 0.0, "rampA": 1.0, "stakes": true})],
		["goods1", _a({"zd": 0.80, "tw": 0.0, "rampA": 1.0, "load": "goods", "npal": 6})],
		["goods2", _a({"zd": 0.80, "tw": 0.0, "rampA": 1.0, "load": "goods", "npal": 12})],
		["goods3", _a({"zd": 0.80, "tw": 0.0, "rampA": 1.0, "load": "goods", "npal": 18})],
		["goods4", _a({"zd": 0.80, "tw": 1.0, "load": "goods", "npal": 18, "clamp": 1.0})],
		["goods5", _a({"zd": 0.90, "tw": 1.0, "load": "goods", "npal": 18, "clamp": 1.0, "lamps": true, "dir": -1.0})]]
	for c: Array in s:
		_cell(c[0], c[1], PI / 2.0)


## Line-up: the carrier empty, the Bulwark APC beside it, a soldier at the corner tower, the same scene at 8 m.
func _p_line() -> void:
	if not K.apc_ready():
		return
	var extra := func(S: Array, T: Dictionary) -> void:
		M.merge(S, K.apc_parts(M.sub(T, Vector3(0.0, 7.4, 0.0), PI)), 2.0, 0.0, 9)
	_cell("line", _a(), PI / 2.0, extra)
	var T0 := M.pose(PIV, PI / 2.0)
	var sp := M.scr(T0, Vector3(-3.6, -4.1, 0.0))
	meta["line"]["soldier"] = [sp.x, sp.y]
	var fig := L.scale_figure()
	(fig.img as Image).save_png(tmp.path_join("soldier.png"))
	meta["soldier_pivot"] = [fig.pivot.x, fig.pivot.y]


## Running-gear detail: one bogie at 10x the game scale, whole and cut-away (outer tyre and side member opened), straight and steered.
## Shown at full jack (1.05 m) so the turntable column between beam and deck is visible.
func _p_bogie() -> void:
	var k := 10.0
	var cells := [["bogie_full", 0.0, false], ["bogie_cut0", 0.0, true], ["bogie_cut1", 0.6, true]]
	var pv := Vector2(300.0, 270.0)
	for c: Array in cells:
		var build := func(S: Array, T: Dictionary) -> void:
			K.detail_bogie(S, T, float(c[1]), bool(c[2]), K.ZD_HIGH, k, 0.5)
		var res := L.render(build, PI / 2.0, W, H, pv, 7)
		(res.img as Image).save_png(tmp.path_join(String(c[0]) + ".png"))
		var mk := K.detail_marks(M.pose(pv, PI / 2.0), float(c[1]), K.ZD_HIGH, k)
		var marks := {}
		for n: String in mk:
			marks[n] = [(mk[n] as Vector2).x, (mk[n] as Vector2).y]
		meta[c[0]] = {"pivot": [pv.x, pv.y], "lamps": [], "yaw": PI / 2.0, "marks": marks}
	var wm := {}
	var wb := func(S: Array, T: Dictionary) -> void:
		var mk := K.detail_winch(S, T, 6.0)
		for n: String in mk:
			wm[n] = [(mk[n] as Vector2).x, (mk[n] as Vector2).y]
	var wr := L.render(wb, PI / 2.0, W, H, Vector2(275.0, 185.0), 7)
	(wr.img as Image).save_png(tmp.path_join("winch.png"))
	meta["winch"] = {"pivot": [275.0, 185.0], "lamps": [], "yaw": PI / 2.0, "marks": wm}


func _p_dmg() -> void:
	_cell("dmg1", _a({"dmg": 1}), PI / 2.0)
	_cell("dmg1g", _a({"dmg": 1, "load": "goods", "npal": 18, "clamp": 1.0}), PI / 2.0)
	_cell("dmg2", _a({"dmg": 2, "load": "goods", "npal": 6, "rampA": 1.0, "tw": 1.0}), PI / 2.0)
	_cell("dmg2b", _a({"dmg": 2, "load": "goods", "npal": 6, "rampA": 1.0, "tw": 1.0}), PI * 1.5)


func _p_night() -> void:
	_cell("night_empty", _a({"lamps": true, "dir": 1.0, "beacon": true}), PI / 2.0)
	_cell("night_apc", _a({"lamps": true, "dir": -1.0, "load": "apc", "clamp": 1.0, "beacon": true}), PI * 1.5)
	_cell("night_goods", _a({"lamps": true, "dir": 1.0, "load": "goods", "npal": 18, "clamp": 1.0, "beacon": true}), PI / 4.0 * 7.0 + 0.25)


## GIF: the carrier stays in the frame and the floor scrolls. Rest, kneel, ramp A lowers, the APC drives on, ramp up, towers and arms,
## rise, travel (floor scrolls, wheels turn), kneel, ramp B lowers, the APC drives off the far end, ramp up, rise. The last frame equals
## the first (empty, travel height, towers up), so the loop closes and nothing is cut at the end.
func _p_gif() -> void:
	var n := 72
	for i in n:
		var t := float(i) / float(n)
		var a := _gif_state(t)
		gshift = float(a.get("gshift", 0.0))
		a.erase("gshift")
		_cell("gif_%02d" % i, a, PI / 2.0, Callable(), Vector3.ZERO, true)


static func _seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


static func _sm(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


func _gif_state(t: float) -> Dictionary:
	var down1 := _sm(_seg(t, 0.06, 0.12))
	var down2 := _sm(_seg(t, 0.74, 0.79))
	var up1 := _sm(_seg(t, 0.58, 0.64))
	var up2 := _sm(_seg(t, 0.945, 0.975))
	var zd := 0.90 - 0.10 * down1 + 0.10 * up1 - 0.10 * down2 + 0.10 * up2
	var tw := maxf(1.0 - down1, _sm(_seg(t, 0.48, 0.54))) if t < 0.72 else maxf(1.0 - down2, _sm(_seg(t, 0.945, 0.975)))
	var clamp_v := _sm(_seg(t, 0.52, 0.60)) * (1.0 - _sm(_seg(t, 0.79, 0.84)))
	var rampA := _sm(_seg(t, 0.12, 0.18)) * (1.0 - _sm(_seg(t, 0.42, 0.48)))
	var rampB := _sm(_seg(t, 0.79, 0.83)) * (1.0 - _sm(_seg(t, 0.92, 0.95)))
	var lf := lerpf(38.0, K.APC_LF, _sm(_seg(t, 0.18, 0.40)))
	var rolled := 38.0 - lf
	if t >= 0.83:
		lf = lerpf(K.APC_LF, -30.0, _sm(_seg(t, 0.83, 0.92)))
		rolled = 38.0 - lf
	var g := 36.0 * _sm(_seg(t, 0.64, 0.74))
	return _a({"zd": zd, "tw": tw, "rampA": rampA, "rampB": rampB, "clamp": clamp_v, "dir": -1.0, "lamps": true, "gshift": g,
		"spin": g / 36.0 * TAU * 16.0, "load": "apc", "lf": lf, "aph": rolled})
