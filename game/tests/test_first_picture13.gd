extends "res://tests/test_base.gd"
## G13 slice 7: what a player sees in the first frames of every building and unit: its own picture, or nothing for the few frames in which
## a worker thread reads it, never the team-coloured block; and a paused match does not keep what stood in while the picture was read.

const AC = preload("res://presentation/art/art_catalog.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const EntityLayer = preload("res://presentation/view/entity_layer.gd")
const TEAM := Color(0.2, 0.45, 0.9)


static func _drop_images() -> void:
	AC._imgs.clear()
	AC._sheets.clear()


## A windowed game's cache: pictures are read on worker threads.
static func _art() -> Object:
	var ba = BatchArt.new()
	ba.hd = false
	ba.norm_async = true
	ba.static_async = true
	ba._st_pf[""] = true
	return ba


## Frames until e has its own picture (-1: never), looked at every frame as the entity layer does. A stand-in drawn meanwhile lands in ba._tex_keys.
static func _frames(ba, e: Dictionary) -> int:
	var t := Time.get_ticks_msec()
	var n := 0
	while Time.get_ticks_msec() - t < 20000:
		ba.resolve_static(e, TEAM, "t1")
		if ba.out_page >= 0:
			return n
		n += 1
		ba.flush_frame()
		OS.delay_msec(2)
	return -1


func test_every_building_shows_only_its_own_pictures() -> void:
	AC.load_all()
	var man: Dictionary = AC.manifest().buildings
	var n := 0
	for def in Content.table("buildings"):
		if not man.has(def):
			continue
		_drop_images()
		var ba = _art()
		var size := int(Content.building(def).get("size", 1))
		for stage in [0.1, 0.5, 0.9, 1.0]:   # as it goes up: its three building pictures, then the finished one
			var e := {"id": 5, "def": def, "owner": 1, "kind": "building", "built": stage == 1.0, "progress": stage, "hp": 1.0, "size": size, "facing_i": 0}
			check(_frames(ba, e) >= 0, "%s at %.1f: its picture comes" % [def, stage])
		check(ba._tex_keys.is_empty(), "%s: %d stand-in blocks drawn" % [def, ba._tex_keys.size()])
		while ba.busy():
			ba.flush_frame()
			OS.delay_msec(2)
		n += 1
	check(n >= 150, "%d buildings looked at" % n)
	_drop_images()


## Units have their icon while their sheet is read (view12e); here: every one gets its own picture, none stays a stand-in.
func test_every_unit_gets_its_own_picture() -> void:
	AC.load_all()
	var n := 0
	for def in Content.table("units"):
		if AC.manifest().vehicles.get(def, AC.manifest().infantry.get(def)) == null:
			continue
		_drop_images()
		var ba = _art()
		var e := {"id": 6, "def": def, "owner": 1, "kind": "unit", "facing": 0.0, "hp": 1.0, "squad_alive": 0}
		var t := Time.get_ticks_msec()
		var page := -1
		while page < 0 and Time.get_ticks_msec() - t < 20000:
			var c: Array = ba.cache_unit(e, TEAM, "t1")
			page = int(c[2])
			if page < 0 and int(c[16]) != BatchArt.PENDING:
				break   # no sheet at all: the silhouette of its class would stand there for good
			ba.flush_frame()
			OS.delay_msec(2)
		check(page >= 0, "%s: its picture comes" % def)
		while ba.busy():
			ba.flush_frame()
			OS.delay_msec(2)
		n += 1
	check(n >= 150, "%d units looked at" % n)
	_drop_images()


## The entity layer keeps what it drew of a building as long as the display data is the same (a paused match): not while a picture is being read.
func test_a_paused_match_keeps_no_stand_in() -> void:
	var el = EntityLayer.new()
	el.art = _art()
	el.mv = {"_ally_fids": []}
	for a in ["_rs_wk", "_rs_gs", "_rs_ky", "_rs_pg", "_rs_src", "_rs_sz", "_rs_dst", "_rs_mod", "_rs_gp"]:
		var v = el.get(a)
		v.resize(1)
		el.set(a, v)
	var e := {"id": 5, "def": "barracks", "owner": 1, "kind": "building", "pos": Vector2(3, 3)}
	el._push(0, 1.0, 0, Rect2(), Vector2.ZERO, Vector2.ONE, Color.WHITE)
	el._rs_asked = el.art.sh_waits
	el.art.sh_waits += 1
	check_eq(el._rs_put(0, 5, e, "building", 1, 1, Vector2.ZERO, {}, 0), 0, "its picture is being read: looked up again next frame")
	el._rs_asked = el.art.sh_waits
	check(el._rs_put(0, 5, e, "building", 1, 1, Vector2.ZERO, {}, 0) > 0, "its own picture is kept")
	el.free()
