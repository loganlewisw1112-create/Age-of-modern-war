extends "res://tests/test_base.gd"
## G13 slice 8, STK-00 / STK-01: footprints that are not square and the pictures of the strike group.

const Foot13 = preload("res://sim/systems/foot13.gd")
const Comp13 = preload("res://presentation/art/composite13.gd")
const Strike13 = preload("res://sim/systems/strike13.gd")
const Movement = preload("res://sim/systems/movement.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")


static func _rect_def(w: int, h: int) -> Dictionary:
	return {"footprint": [w, h], "size": mini(w, h)}


## A building entity as spawn_building makes it, without a world.
static func _ent(o: Vector2i, w: int, h: int) -> Dictionary:
	var s := mini(w, h)
	var e := {"kind": "building", "cell": o, "size": s, "pos": Vector2(o) + Vector2(s, s) * 0.5}
	Foot13.on_spawn(e, _rect_def(w, h))
	return e


## Every building definition of the game: the shared footprint gives exactly the old size x size square.
func test_square_defs_unchanged() -> void:
	var n := 0
	for id in Content.table("buildings"):
		var d: Dictionary = Content.building(id)
		if d.has("footprint"):
			continue
		n += 1
		var s := int(d.get("size", 1))
		check_eq(Foot13.of_def(d), Vector2i(s, s), "footprint of %s" % id)
		var o := Vector2i(7, 9)
		var e := {"kind": "building", "cell": o, "size": s, "pos": Vector2(o) + Vector2(s, s) * 0.5}
		var before := e.duplicate(true)
		Foot13.on_spawn(e, d)
		check_eq(e, before, "a square entity gets no new key: %s" % id)
		check_eq(Foot13.squares(e), [[o, s]], "one square for %s" % id)
		var old := []
		for y in s:
			for x in s:
				old.append(o + Vector2i(x, y))
		check_eq(Foot13.tiles(e), old, "tiles of %s in the old order" % id)
		for p in [Vector2(3.2, 4.9), Vector2(8.1, 30.0), Vector2(o) + Vector2(0.3, 0.2)]:
			var q := Vector2(clampf(p.x, o.x, o.x + s), clampf(p.y, o.y, o.y + s))
			check(is_equal_approx(Foot13.dist(p, e), p.distance_to(q)), "distance to %s" % id)
		check_eq(Foot13.origin_at(d, Vector2(20.4, 11.7)), Vector2i(floori(20.4 - s * 0.5 + 0.5), floori(11.7 - s * 0.5 + 0.5)), "ghost origin of %s" % id)
	check(n > 100, "definitions looked at: %d" % n)


func test_rect_footprint() -> void:
	for wh in [Vector2i(16, 11), Vector2i(12, 9), Vector2i(9, 12), Vector2i(8, 5), Vector2i(4, 5)]:
		var e := _ent(Vector2i(10, 20), wh.x, wh.y)
		check_eq(Foot13.of(e), wh, "footprint")
		check_eq(int(e.size), mini(wh.x, wh.y), "size is the short side")
		check_eq(e.pos, Vector2(10, 20) + Vector2(wh) * 0.5, "pos is the true centre")
		var seen := {}
		for q in Foot13.squares(e):
			for y in int(q[1]):
				for x in int(q[1]):
					var c: Vector2i = q[0] + Vector2i(x, y)
					check(not seen.has(c), "squares do not overlap at %s" % c)
					seen[c] = true
		check_eq(seen.size(), wh.x * wh.y, "the squares cover the footprint %s" % wh)
		for c in Foot13.tiles(e):
			check(seen.has(c) and Foot13.has_tile(e, c), "tile %s" % c)
		check(not Foot13.has_tile(e, Vector2i(10 + wh.x, 20)), "the tile past the end is free")
		check(is_equal_approx(Foot13.dist(Vector2(10 + wh.x + 2.0, 21), e), 2.0), "distance from the far end")


## The strike group's own definitions, placed in a real match: tiles, way finding, fog, picking and removal.
func test_place_block_and_remove() -> void:
	var w := make_world({"strike13": true})
	check(Strike13.on(w), "the rule is on")
	var ids := []
	for id in Strike13.table("buildings"):
		ids.append(String(id))
	check(ids.size() > 0, "the strike group has buildings")
	for id in ids:
		var d := Content.building(id)
		var wh := Foot13.of_def(d)
		check_eq(int(d.size), mini(wh.x, wh.y), "%s: size is the short side" % id)
		var o := _free(w, wh)
		if not check(o.x >= 0, "room for %s" % id):
			continue
		var bid := w.spawn_building(id, 0, o, true)
		var e: Dictionary = w.entities[bid]
		check_eq(e.pos, Vector2(o) + Vector2(wh) * 0.5, "%s: centre" % id)
		var far := o + wh - Vector2i.ONE
		check(not Movement.is_passable(w, o, "vehicle") and not Movement.is_passable(w, far, "vehicle"), "%s blocks both ends" % id)
		check(Movement.is_passable(w, far + Vector2i.ONE, "vehicle"), "%s: the tile past the corner stays free" % id)
		check(ViewUtil.building_dist(ViewUtil.iso(Vector2(far) + Vector2(0.5, 0.5)), o, int(e.size), 1.0, Foot13.of(e)) >= 0.0, "%s can be picked at its far end" % id)
		w.destroy(bid, "test")
		w.step()
		check(Movement.is_passable(w, o, "vehicle") and Movement.is_passable(w, far, "vehicle"), "%s gone: tiles free again" % id)


func _free(w: SimWorld, wh: Vector2i) -> Vector2i:
	for y in range(4, int(w.map.h) - wh.y - 4):
		for x in range(4, int(w.map.w) - wh.x - 4):
			var ok := true
			for c in Foot13.tiles_at(Vector2i(x - 1, y - 1), wh + Vector2i(2, 2)):
				if not Movement.is_passable(w, c, "vehicle"):
					ok = false
					break
			if ok:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## Every state named in the four manifests has its sheet on the disk, in the size the manifest says, and its mask.
func test_every_sheet_fits_its_manifest() -> void:
	Comp13.open()
	check_eq(Comp13.blds.size(), 4, "four facilities")
	check_eq(Comp13.units.size(), 9, "nine drones")
	check_eq(Comp13.fx.size(), 7, "seven effects")
	check_eq(Comp13.blds.a_anvil_drop_facility.foot, Vector2i(16, 11), "drop facility footprint")
	check_eq(Comp13.blds.a_juggernaut_hangar.foot, Vector2i(12, 9), "hangar footprint")
	check_eq(Comp13.blds.a_ugv_works.foot, Vector2i(8, 5), "works footprint")
	check_eq(Comp13.blds.a_ugv_bay.foot, Vector2i(4, 5), "bay footprint")
	var n := 0
	for group in [Comp13.blds, Comp13.units, {"fx": {"cells": Comp13.fx}}]:
		for def in group:
			for st in group[def].cells:
				var c: Dictionary = group[def].cells[st]
				var files := [[c.file, c.size]]
				for o in c.over:
					files.append([c.over[o], c.size])
				if c.has("size2"):
					files.append([String(c.file).get_basename() + "@2x.png", c.size2])
				for f in files:
					n += 1
					var want := Vector2i((f[1] as Vector2) * Vector2(c.frames, (c.rows as Array).size()))
					check_eq(_png_size(f[0]), want, "%s %s" % [def, String(f[0]).get_file()])
					if group != Comp13.units and def == "fx":
						continue
					check_eq(_png_size(String(f[0]).get_basename() + "_mask.png"), want, "mask of %s" % String(f[0]).get_file())
	check(n > 500, "sheets looked at: %d" % n)
	for id in ["a_anvil_dropship", "a_anvil_dropship_2", "a_anvil_fuel_robot", "a_anvil_repair_mite", "a_juggernaut"]:
		check((ArtCatalog.manifest().vehicles as Dictionary).has(id), "%s is in the unit art" % id)


static func _png_size(path: String) -> Vector2i:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return Vector2i.ZERO
	f.big_endian = true
	f.seek(16)
	return Vector2i(f.get_32(), f.get_32())


## Every state the simulation can ask for names a picture that exists.
func test_state_names() -> void:
	Comp13.open()
	var seen := {}
	for def in Comp13.blds:
		var b: Dictionary = Comp13.blds[def]
		for side in 4:
			for night in [false, true]:
				for hp in [1.0, 0.4, 0.1]:
					for built in [true, false]:
						for lv in [1, 2, 3]:
							for x in _asks(b, lv):
								var e := {"def": def, "built": built, "hp": hp, "progress": 0.1 + 0.35 * (lv - 1), "level": lv}
								for p in Comp13.building_picks(def, e, x, side, night, 3.3):
									if not check(b.cells.has(p[0]), "%s has no picture %s" % [def, p[0]]):
										return
									check(int(p[1]) < int(b.cells[p[0]].frames), "%s %s frame" % [def, p[0]])
									seen["%s|%s" % [def, p[0]]] = true
	for def in Comp13.blds:
		for c in Comp13.blds[def].cells:
			if not String(c).begins_with("ruin"):
				check(seen.has("%s|%s" % [def, c]), "%s %s can be reached" % [def, c])
	for def in Comp13.units:
		for fl in [0, 1, 2, 3, 32]:
			for st in ["", "brace", "jam", "launch", "repair", "fire_aux"]:
				check(Comp13.units[def].cells.has(Comp13.unit_state(def, fl, {"st": st})), "%s flags %d %s" % [def, fl, st])


static func _asks(b: Dictionary, lv: int) -> Array:
	if b.has("pad_variants"):
		return [{}, {"pads": 0}, {"pads": 1}, {"pads": 2}]
	if b.has("state_names"):
		var o := []
		for s in b.state_names:
			o.append({"st": s, "tier": lv})
		return o
	return [{}, {"up": 0.5}, {"st": "doors", "k": 0.5}, {"st": "ramp"}, {"st": "lift"}, {"st": "hatch"}, {"st": "service"},
		{"lines": [[1, "picket", 0.2], [2, "breaker", 0.9]]}, {"lines": [[1, "skyward", 0.2], [2, "skyward", 0.9]]}, {"lines": [[1, "breaker", 0.2], [2, "picket", 0.9]]}]


func test_strip_depth_and_rows() -> void:
	for dx in [-90.0, -10.0, 0.0, 33.0, 200.0]:
		check_eq(Comp13.strip_depth(Vector2i(8, 8), dx), 0.0, "a square keeps one depth")
	# 16 x 11: a man just past the front long side at its left corner stands in front, one just behind the back side does not
	var wh := Vector2i(16, 11)
	for u in [-7.5, -3.0, 2.0, 7.5]:
		for s in [1.0, -1.0]:
			var v: float = s * (5.5 + 0.5)
			var at := Vector2((u - v) * 32.0, (u + v) * 16.0)
			var dep := Comp13.strip_depth(wh, at.x)
			check((at.y > dep) == (s > 0.0), "depth beside the long wall at %s" % at)
	check_eq(Comp13.row_index([0, 4], 1), 0, "repair row for view row 1")
	check_eq(Comp13.row_index([0, 4], 5), 1, "repair row for view row 5")
	check_eq(Comp13.row_index([0, 4], 7), 0, "repair row for view row 7")


## Sheets are tinted, kept within the budget and dropped oldest first.
func test_sheet_cache() -> void:
	Comp13.open()
	var c = Comp13.new()
	var cell: Dictionary = Comp13.units.a_ugv_l_picket.cells.idle
	var p: Dictionary = c.pick(cell, 1, 2, Color.RED, false, "", true)
	check(not p.is_empty(), "a sheet loads")
	check_eq(p.src, Rect2(Vector2(28, 52), Vector2(28, 26)), "frame 1, row 2")
	check_eq(p.off, Vector2(-14, -18), "pivot")
	var b: Dictionary = c.pick(cell, 1, 2, Color.BLUE, false, "", true)
	check(p.rec != b.rec, "each side has its own colour")
	c.pick(cell, 0, 0, Color.RED, true, "", true)
	c.pick(cell, 0, 0, Color.RED, false, "ow", true)
	check_eq(c.recs.size(), 4, "normal in two colours, @2x and overlay")
	c.frame += Comp13.KEEP_FRAMES + 5
	c.bytes += Comp13.CACHE_BYTES
	c.begin_frame()
	check_eq(c.recs.size(), 0, "old sheets go when the budget is passed")
	var again: Dictionary = c.pick(cell, 0, 0, Color.RED, false, "", true)
	check_eq(int(again.rec.page), 0, "a freed page is used again")


## Without the rule no manifest is read and no entry is added.
func test_nothing_loaded_without_rule() -> void:
	for g in ["g13_anvil", "g13_juggernaut", "g13_juggernaut_hangar", "g13_ugv"]:
		check(not ArtCatalog.G5_GROUPS.has(g), "%s is not in the list every match loads" % g)
	var src := FileAccess.get_file_as_string("res://presentation/match_view.gd")
	check(src.contains("if Strike13.on(world):") and src.count("Comp13.open()") == 1, "open() only behind the rule")
	check(not Strike13.on(make_world()), "a normal match does not have the rule")


## Command card icons: every facility and drone has one, none is the magenta stand-in.
func test_icons() -> void:
	Comp13.open()
	for def in Comp13.blds.keys() + Comp13.units.keys() + ["a_juggernaut", "a_anvil_dropship"]:
		var t := ArtCatalog.icon(def)
		check(t != null and t != ArtCatalog._ph(), "icon of %s" % def)
	check(Comp13.icon_image("mbt") == null, "other definitions keep their own icon")


## The yard lamp of every building stands at the corner nearest to the camera, in all four camera turns, also on an oblong footprint.
func test_yard_lamps_in_every_camera_turn() -> void:
	var a = preload("res://presentation/view/fac_atmo7.gd").new()
	var st := {1: {"kind": "building", "def": "a_ugv_works", "cell": Vector2i(20, 30), "size": 9, "fp13": Vector2i(12, 9)},
		2: {"kind": "building", "def": "barracks", "cell": Vector2i(60, 60), "size": 3}}
	var was: int = ViewUtil.view_facing
	for f in 4:
		ViewUtil.view_facing = f
		a._base_lights(st)
		check_eq(a._bfix.size(), 2, "one lamp each in turn %d" % f)
		for F in a._bfix:
			var r := Rect2(20, 30, 12, 9) if float(F.at.x) < 50.0 else Rect2(60, 60, 3, 3)
			var y: float = ViewUtil.iso(F.at).y
			for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
				check(y > ViewUtil.iso(c).y, "turn %d: the lamp is in front of corner %s" % [f, c])
			check(r.grow(0.4).has_point(F.at) and not r.has_point(F.at), "turn %d: at the building, not in it" % f)
			check(ViewUtil.iso(F.aim).y < 0.0, "turn %d: its arm reaches back to the wall" % f)
	ViewUtil.view_facing = was
	a.free()


class FxMV extends RefCounted:
	var now := 0.0
	var snap := {}
	var player_fid := 0
	var entity_layer = null
	func anim_time() -> float:
		return now
	func cell_visible(_c) -> bool:
		return true


class FxLayer extends RefCounted:
	var lod := 0
	var smoked := []
	func _w2s(p: Vector2) -> Vector2:
		return ViewUtil.iso(p)
	func _snap_lift(_i: int) -> Array:
		return [30.0, true]
	func muzzle_point(_e, from: Vector2, _t, _c) -> Array:
		return [ViewUtil.iso(from), Vector2.ZERO, true]
	func _fx61_smoke(ev: Dictionary) -> void:
		smoked.append(ev.unit_ids)


## Each effect sheet of the drones has its shot or event (ugv13_fx.gd).
func test_drone_effects() -> void:
	var fx = preload("res://presentation/view/ugv13_fx.gd").new()
	var mv := FxMV.new()
	var fl := FxLayer.new()
	Comp13.open()
	var c := Comp13.new()
	fx.setup(mv, c)
	for n in ["interceptor_launch", "interceptor_burst", "laser_beam", "loiter_launch", "aps_intercept", "airburst_40mm", "relay_blink"]:
		check(c.fx.has(n), "sheet %s" % n)
	var a := Vector2(10, 10)
	var b := Vector2(16, 12)
	check(fx.take(fl, {"weapon": "ugv_interceptor", "target": 5, "hit": true}, a, b), "an interceptor is drawn here alone")
	check_eq(fx.list.map(func(f): return f.fx), ["interceptor_launch", "missile", "interceptor_burst"], "launch, flight, burst")
	check(fx.list[0].t0 < fx.list[1].t0 and fx.list[1].t0 < fx.list[2].t0 and fx.list[2].at == ViewUtil.iso(b) - Vector2(0, 34), "one after the other, up at the aircraft")
	mv.now = 5.0
	check(fx.list.all(func(f): return fx.over(f, mv.now)), "all over")
	fx.list.clear()
	fx.take(fl, {"weapon": "ugv_lr_sam", "target": 5, "hit": false}, a, b)
	check_eq(fx.list.size(), 2, "a miss has no burst")
	fx.list.clear()
	for i in 3:
		check(fx.take(fl, {"weapon": "ugv_laser", "shooter": 7, "target": 5}, a, b), "laser")
		mv.now += 0.2
	check(fx.list.size() == 1 and not fx.over(fx.list[0], mv.now), "one beam, held from pulse to pulse")
	check(fx.over(fx.list[0], mv.now + 0.1), "then it ends")
	fx.list.clear()
	for d in Comp13.LASER_TIP:
		for r in 8:
			mv.entity_layer = {"drawn7": {7: [0, r, Vector2(300, 200), 0.0, d]}}
			fx.take(fl, {"weapon": "ugv_laser", "shooter": 7, "target": 5}, a, b)
			var tip: Vector2 = fx.list[0].at - Vector2(300, 200)
			check(tip.y < -10.0 and tip.y > -22.0 and absf(tip.x) < 10.0 and fx.list.size() == 1, "%s row %d: the beam leaves the emitter on the roof: %s" % [d, r, tip])
			check_eq(fx.list[0].to, ViewUtil.iso(b) - Vector2(0, 34), "and ends at the aircraft, not under it")
	mv.entity_layer.drawn7[5] = [0, 0, ViewUtil.iso(b) - Vector2(3, 55), 0.0, "m_scout"]
	fx.take(fl, {"weapon": "ugv_laser", "shooter": 7, "target": 5}, a, b)
	check_eq(fx.list[0].to, ViewUtil.iso(b) - Vector2(3, 59), "where the aircraft is drawn")
	mv.entity_layer = null
	for d in Comp13.units:
		check(fx.tips(d, 3).size() == 1 and fx.tips(d, 3)[0].x < 0.0 and fx.tips(d, 7)[0].x > 0.0, "%s: barrel tips" % d)
	fx.list.clear()
	check(not fx.take(fl, {"weapon": "ugv_agl40", "target": 5}, a, b), "the airburst keeps its tracer")
	check_eq(fx.list.map(func(f): return f.fx), ["airburst_40mm"], "and bursts")
	check(not fx.take(fl, {"weapon": "ugv_mg762"}, a, b) and not fx.take(fl, {"weapon": "mbt_gun"}, a, b), "others stay with fx_layer")
	fx.list.clear()
	fx.event(fl, {"type": "UgvApsIntercept", "id": 4, "owner": 0, "by": "aps", "pos": a, "from": b})
	check(is_equal_approx(fx.list[0].rot, (ViewUtil.iso(b) - ViewUtil.iso(a)).angle()), "the charge flies towards the shot")
	fx.event(fl, {"type": "UgvApsIntercept", "id": 4, "owner": 0, "by": "decoy", "pos": a, "from": b})
	check_eq([fx.list.size(), fl.smoked], [1, [[4]]], "decoys are smoke")
	fx.list.clear()
	fx.event(fl, {"type": "UgvLoiter", "id": 4, "owner": 0, "from": b, "to": a})
	check_eq(fx.list.map(func(f): return [f.fx, f.flip]), [["loiter_launch", true], ["loiter_launch", true]], "two canisters, towards the target")
	var w := SimWorld.new()
	w.sys_state["ugv13"] = {"nodes": [{"fid": 0, "pos": a, "until": 50}], "loiter": [{"from": a, "at": b, "left": 20, "total": 40}]}
	check_eq(SimWorld.Ugv13.fx_rows(w), {"nodes": [[a, 0]], "loiter": [[a, b, 0.5, 20.0 / SimWorld.TICK_RATE]]}, "nodes and munitions of the snapshot")
	w.sys_state["ugv13"] = {"nodes": []}
	check_eq(SimWorld.Ugv13.fx_rows(w), {}, "nothing, no rows")
	fx.free()
