extends SceneTree
## G13 slice 9 (s9-art2): the train cars one by one, and the shared link (approved clip "gallery") taken apart. Nothing is redrawn: the approved builders of
## tools/art/g13_maglev_models.gd and g13_maglev_anim.gd draw everything, with the light, the scale and the outline of the approved pictures.
## tools/art/g13_maglev_pack.py packs what is written here; the nine other clips are taken straight from docs/g13/maglev/art/clips.
##   godot --headless --path . -s tools/art/g13_maglev_clips.gd -- --view=cars_hall|cars_throat|cars_link|link --out=<abs dir> [--frames=a-b]
## CARS: every car kind alone on its track, in every state and load the game can show (LOOKS). cars_hall: in the sunk trough of the terminal, frame 0 nose to the east
## (+f), frame 1 to the west. cars_throat: on the raised trough of the throat, one frame for each direction of ANGLES (first nose to the east, then to the west).
## cars_link: in the link, frame 0 and 1. The approved art shows only some of these, so the cars are PROVISIONAL; tests hold them against the approved trains.
## LINK: the empty link, and as actors the light that runs through its coils, the train, the vehicle on the road, and rest_front, the tunnel mouths that hide what is in them.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const ST = preload("res://tools/art/g13_maglev_station.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const H = preload("res://tools/art/g6_lib.gd")
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const K = preload("res://tools/art/g13_floor_kit.gd")
const ANIM = preload("res://tools/art/g13_maglev_anim.gd")
const LAYERS = preload("res://tools/art/g13_maglev_layers.gd")
const FM = preload("res://tools/art/g13_floor_maglev.gd")

const RUN := {"lift": 1.0, "run": 1.0}
const SET := {"lift": 0.0}
const OBJ := 20                      # the object number ST.train_between gives the first car
const STEP := 3                      # degrees between two directions in the throat: the end of a car lies at most 2 px off its curve
const ANGLES := [-30, 21]            # degrees: from the steepest place of the branch to A1 to that of the bypass
const BOX := Rect2i(-232, -136, 464, 256)      # round the middle of the car, px; wide enough for the light, which reaches 18 m from the middle of the nose car
## [name, model, what differs from RUN or SET, which states]. States: run hovering on its way, set down on its skids, north / south opened to that side of the hall, open to both.
const LOOKS := [
	["nose", "nose", {}, ["run", "set"]],
	["supply", "supply", {}, ["run", "set"]],
	["supply_full", "supply", {"shutters": 1.0, "side": "shutter_side"}, ["north", "south"]],
	["supply_half", "supply", {"shutters": 1.0, "side": "shutter_side", "gone": [0, 1, 2, 3, 4, 5, 6]}, ["north", "south"]],
	["supply_empty", "supply", {"shutters": 1.0, "side": "shutter_side", "gone": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]}, ["north", "south"]],
	["fuel", "tank", {}, ["run", "set"]],
	["fuel", "tank", {"dome": 1.0}, ["open"]],
	["fuel_water", "tank", {"water": true}, ["run", "set"]],
	["fuel_water", "tank", {"water": true, "dome": 1.0}, ["open"]],
	["vehicle_0", "vehc", {"trays": [[false, 0.0], [false, 0.0]]}, ["run", "set"]],
	["vehicle_1", "vehc", {"trays": [[false, 0.0], [true, 0.0]]}, ["run", "set"]],
	["vehicle_2", "vehc", {}, ["run", "set"]],
	["vehicle", "vehc", {"plates": 1.0, "both": true, "no_trays": true}, ["open"]],
	["troop", "troop", {}, ["run", "set"]],
	["troop", "troop", {"doors": 1.0, "side": "door_side"}, ["north", "south"]],
	["bulk", "bulk", {}, ["run", "set"]],
	["bulk_ore", "bulk", {"gates": 1.0, "hatches": 1.0}, ["open"]],
	["bulk_salvage", "bulk", {"gates": 1.0, "hatches": 1.0, "cargo": "salvage"}, ["open"]],
	["bulk_rare", "bulk", {"gates": 1.0, "hatches": 1.0, "cargo": "rare"}, ["open"]],
	["bulk_empty", "bulk", {"gates": 1.0, "hatches": 1.0, "fill": 0.0}, ["open"]],
	["wyvern", "air_w", {}, ["run", "set"]],
	["wyvern_empty", "air_w", {"craft": false}, ["run", "set"]],
	["basilisk", "air_b", {}, ["run", "set"]],
	["basilisk_empty", "air_b", {"craft": false}, ["run", "set"]],
	["furies", "drone", {}, ["run", "set"]],
	["furies_empty", "drone", {"cassettes": 0}, ["run", "set"]],
	["air_ammo", "mag", {}, ["run", "set"]],
	["air_ammo", "mag", {"doors": 1.0, "side": "door_side"}, ["north", "south"]],
	["air_ammo_empty", "mag", {"doors": 1.0, "side": "door_side", "cells": [["", ""], ["", ""], ["", ""], ["", ""]]}, ["north", "south"]]]
const LINK := {"w": 1300, "h": 640, "piv": Vector2(640, 320), "yaw": -0.42, "f": 26.0, "track": -1.95}      # as g13_maglev_anim.gd _gallery

var _file: FileAccess


func _init() -> void:
	var opt := {"frames": "0-999"}
	for arg in OS.get_cmdline_user_args():
		var s := String(arg).trim_prefix("--")
		opt[s.get_slice("=", 0)] = s.substr(s.find("=") + 1)
	var view := String(opt.get("view", ""))
	if not view in ["cars_hall", "cars_throat", "cars_link", "link"] or not opt.has("out"):
		push_error("usage: -- --view=cars_hall|cars_throat|cars_link|link --out=<abs dir> [--frames=a-b]")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(String(opt.out))
	var a := int(String(opt.frames).get_slice("-", 0))
	var b := int(String(opt.frames).get_slice("-", 1))
	_file = FileAccess.open(String(opt.out).path_join("%s_%d.lay" % [view, a]), FileAccess.WRITE)
	if view == "link":
		_link(a, mini(b, 47))
	else:
		_cars(view, a, b)
	_file.close()
	print("MAG_CLIPS_DONE %s %d-%d" % [view, a, b])
	quit()


# ================================================================== cars
## The directions of a view, in radians: 0 is east along the hall or the link.
static func headings(view: String) -> Array:
	if view != "cars_throat":
		return [0.0, PI]
	var out: Array = []
	for back in [0.0, PI]:
		for d in range(ANGLES[0], ANGLES[1] + 1, STEP):
			out.append(deg_to_rad(d) + back)
	return out


static func pose_of(look: Array, state: String, back: bool) -> Dictionary:
	var a: Dictionary = (RUN if state == "run" else SET).duplicate()
	a.merge(look[2], true)
	if a.has("side"):
		a[a.side] = (-1.0 if state == "north" else 1.0) * (-1.0 if back else 1.0)
		a.erase("side")
	return a


func _cars(view: String, a: int, b: int) -> void:
	var way := headings(view)
	var mid := Vector2i(252, 170) if view != "cars_link" else Vector2i(M.scr(M.pose(LINK.piv, LINK.yaw), Vector3(0, LINK.track, 0)).round())      # the middle of the track, as in the hall
	if view == "cars_hall":
		K.set_canvas({"canvas_w": 504, "canvas_h": 320, "org": [252 - 64, 170 - 192], "hall_tiles": [14, 10]})
	elif view == "cars_throat":
		K.set_canvas({"canvas_w": 504, "canvas_h": 320, "org": [252, 170], "hall_tiles": [14, 10]})
	LAYERS.put(_file, {"kind": "view", "view": view, "file": "", "frames": way.size(), "key": 0, "size": [BOX.size.x, BOX.size.y], "origin": [-BOX.position.x, -BOX.position.y],
		"angles": way.map(func(w): return snappedf(rad_to_deg(w), 0.1))}, PackedByteArray())
	for k in range(a, mini(b, way.size() - 1) + 1):
		_shots(view, "", k, _stages(view, float(way[k]), "", {}), mid)
		for l in LOOKS:
			for state in l[3]:
				if view == "cars_hall" or state == "run":
					_shots(view, l[0] + "_" + state, k, _stages(view, float(way[k]), l[1], pose_of(l, state, k >= way.size() / 2)), mid)
		print("MAG_CARS %s %d" % [view, k])


## The scenes with a car in the middle, or without: [[parts, shadow, seed, the pit's opening]...], back to front.
func _stages(view: String, yaw: float, model: String, a: Dictionary) -> Array:
	var car := func(S: Array, T: Dictionary):
		if model != "":
			var S2: Array = []
			G.build(model, S2, M.sub(T, Vector3.ZERO, yaw), a)
			M.merge(S, S2, 1.0, 0.0, OBJ)
	var hall: Array = []
	if view == "cars_link":
		var T := M.pose(LINK.piv, LINK.yaw)
		_bore(hall, T, 0.0, -1.0)
		car.call(hall, M.sub(T, Vector3(0, LINK.track, 0)))
		return [[hall, true, 5, PackedVector2Array()]]
	K._T = M.pose(K.ORG, 0.0)
	if view == "cars_throat":
		G.guideway(hall, M.sub(K._T, Vector3.ZERO, yaw), -22.0, 22.0, {"glow": 0.0})
		car.call(hall, K._T)
		return [[hall, true, 3, PackedVector2Array()]]
	var t := {"kind": "pit", "rect": [-0.5, 14.0, (20.0 - G.TW) / 4.0, (20.0 + G.TW) / 4.0], "depth": FM.DZ, "wall": Color8(112, 116, 112)}      # as a platform track of g13_floor_maglev.gd
	var Td := M.sub(K._T, Vector3(28, 20, -FM.DZ))
	var pit: Array = []
	K._pit(pit, t)
	G.guideway(pit, Td, -30.0, 30.0, {"beam": true, "glow": 0.75})
	car.call(pit, Td)
	car.call(hall, Td)
	return [[pit, false, 12, K._opening(t)], [K.clip_scene(hall, 2), true, 3, PackedVector2Array()]]


## Writes the pictures of the scenes, whose pixels are the car's, and the opening of the pit.
func _shots(view: String, look: String, k: int, stages: Array, mid: Vector2i) -> void:
	var r := Rect2i(BOX.position + mid, BOX.size)
	var raw := PackedByteArray()
	for s in stages:
		var im := _shot(s[0], LINK.w, LINK.h, LINK.piv, 5) if view == "cars_link" else K._render(s[0], s[1], s[2]) as Image
		var ids: PackedInt32Array = M._ids
		raw.append_array(im.get_region(r).get_data())
		for y in range(r.position.y, r.end.y):
			raw.append_array(ids.slice(y * im.get_width() + r.position.x, y * im.get_width() + r.end.x).to_byte_array())
		if s[3].size() > 0:
			var cv = P.Canvas.new(K.CW, K.CH)
			cv.poly(s[3], Color.WHITE)
			raw.append_array((cv.img as Image).get_region(r).get_data())
	LAYERS.put(_file, {"kind": "car", "look": look, "frame": k, "box": [r.position.x, r.position.y, r.size.x, r.size.y], "pit": stages.size() > 1, "void": K.VOID.to_abgr32(), "obj": OBJ}, raw)


# ================================================================== the link
## g13_maglev_anim.gd _save, without the file.
static func _shot(S: Array, w: int, h: int, piv: Vector2, seed: int) -> Image:
	var cv = P.Canvas.new(w, h)
	M.shadow(cv, S, piv)
	M.render_z(cv, S, piv, seed)
	C.selout(cv)
	return H.tint(cv.img, cv.mask, L.TEAM)


## The bore and its trough: ph moves the light in the power line, pulse that in the coils (-1: dark).
static func _bore(S: Array, T: Dictionary, ph: float, pulse: float) -> void:
	ANIM.gallery(S, T, -LINK.f, LINK.f, ph)
	var S1: Array = []
	G.guideway(S1, M.sub(T, Vector3(0, LINK.track, 0)), -LINK.f, LINK.f, {"pulse": pulse})
	M.merge(S, S1, -1.0)


static func _mouths(S: Array, T: Dictionary, obj := -1) -> void:
	var S1: Array = []
	ST.tunnel_shell(S1, T, -LINK.f, -1.0, 0.0, 22.0, 4.4, 6.6)
	ST.tunnel_shell(S1, T, LINK.f, 1.0, 0.0, 22.0, 4.4, 6.6)
	for p in S1:
		if obj >= 0:
			p["obj"] = obj
		S.append(p)


func _scene(light: int, train: int, apc: int) -> Array:
	var T := M.pose(LINK.piv, LINK.yaw)
	var S: Array = []
	var ph := fposmod(float(maxi(0, light)) / 12.0, 1.0)
	_bore(S, T, ph, ph if light >= 0 else -1.0)
	if train >= 0:
		ST.train_between(S, M.sub(T, Vector3(0, LINK.track, 0)), ["supply", "bulk"], -42.0 + train * 3.4, RUN, -LINK.f, LINK.f)
	_mouths(S, T)
	if apc >= 0:
		var S3: Array = []
		V.apc(S3, M.sub(T, Vector3(6.0 - apc * 0.22, 2.0, 0), PI), {})
		M.merge(S, S3, 1.5)
	return S


func _link(a: int, b: int) -> void:
	var shot := func(S: Array) -> Image: return _shot(S, LINK.w, LINK.h, LINK.piv, 5)
	var none := Image.create(LINK.w, LINK.h, false, Image.FORMAT_RGBA8)
	var bare: Image = shot.call(_scene(-1, -1, -1))
	LAYERS.put(_file, {"kind": "view", "view": "link", "file": "gallery", "frames": 48, "key": 24, "size": [LINK.w, LINK.h], "origin": [LINK.piv.x, LINK.piv.y]}, PackedByteArray())
	LAYERS.put(_file, {"kind": "ground"}, none.get_data())
	LAYERS.put(_file, {"kind": "bare"}, bare.get_data())
	# the mouths where they hide what drives into them: a solid as wide as both lanes stands in for all of it
	var T := M.pose(LINK.piv, LINK.yaw)
	var solid := func(S: Array):
		L.bx(M.part(S, 1.0), T, -47.0, 47.0, -3.8, 3.8, 0.02, 6.4, L.rp(Color.WHITE))
		S.back()["obj"] = 99
	var S1: Array = []
	solid.call(S1)
	shot.call(S1)
	var lane: PackedInt32Array = M._ids
	var S2: Array = []
	solid.call(S2)
	_mouths(S2, T, 77)
	shot.call(S2)
	var both: PackedInt32Array = M._ids
	var front := bare.duplicate() as Image
	var hides := func(i: int) -> bool: return i >= 0 and i < lane.size() and lane[i] == 99 and both[i] == 77
	for i in lane.size():
		var seam: bool = lane[i] == 99 and hides.call(i - LINK.w) and (hides.call(i + LINK.w) or hides.call(i + 2 * LINK.w))      # a line between two faces of the roof
		if not hides.call(i) and not seam:
			front.set_pixel(i % LINK.w, i / LINK.w, Color(0, 0, 0, 0))
	_actor("rest_front", 0, front, 1000.0, true)
	for k in range(a, b + 1):
		var full: Image = shot.call(_scene(k, k, k))
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		h.update(full.get_data())
		var sum := h.finish().hex_encode()
		LAYERS.put(_file, {"kind": "whole", "frame": k, "sha256": sum}, PackedByteArray())
		_actor("light", k, shot.call(_scene(k, -1, -1)), -1000.0)
		_actor("train", k, shot.call(_scene(-1, k, -1)), -1.0)
		_actor("vehicle", k, shot.call(_scene(-1, -1, k)), 2.0)
		print("MAG_WHOLE link %d %s" % [k, sum])


## z: what lies on what. raw_only: the picture is the actor itself, not the link with it.
func _actor(who: String, k: int, im: Image, z: float, raw_only := false) -> void:
	var raw := im.get_data()
	var la := im.duplicate() as Image
	la.convert(Image.FORMAT_LA8)
	raw.append_array(la.get_data())
	LAYERS.put(_file, {"kind": "actor", "actor": who, "frame": k, "z": z, "mid": [0, 0, 0], "box": [0, 0, im.get_width(), im.get_height()], "alone": raw_only}, raw)
