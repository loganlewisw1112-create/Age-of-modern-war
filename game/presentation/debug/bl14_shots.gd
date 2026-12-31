extends RefCounted
## G14 debug: --debug-select=bl14 puts the camera on the Blackline ground of the practice match.
## --debug-select=bl14:<scene>[+<scene>] --bl14-dir=ABS_DIR sets scenes up, saves pictures and quits.

var main
var mv
var w: SimWorld
var dir := ""
var site := Vector2.ZERO


func run(m, view, what: String) -> void:
	main = m
	mv = view
	w = view.world
	if not w.sys_state.has("practice14"):
		return
	site = Vector2(w.sys_state.practice14.site) + Vector2(6, 6)
	mv.center_camera_on(site)
	if not what.contains(":"):
		return
	dir = String(main._args.get("bl14-dir", ""))
	for s in what.get_slice(":", 1).split("+"):
		await call("_" + s)
	main.get_tree().quit()


func _wait(s: float) -> void:
	await main.get_tree().create_timer(s).timeout


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	main.get_viewport().get_texture().get_image().save_png(dir + "/" + n + ".png")


func _put(def: String, p: Vector2, owner := 0) -> Dictionary:
	var c: Vector2i = SimWorld.Blackline14.Movement.nearest_free_cell(w, w.cell_of(p), "foot")
	var e: Dictionary = w.entities[w.spawn_unit(def, owner, Vector2(c) + Vector2(0.5, 0.5))]
	if e.has("bl"):
		e.bl.home = _bid
	return e


var _bid := -1
func _building() -> Dictionary:
	if _bid < 0:
		mv.world   # joins the sim worker
		_bid = w.spawn_building("a_blacksite", 0, Vector2i(site) - Vector2i(6, 6), true)
	return w.entities[_bid]


func _stage() -> void:
	mv.world
	var id := w.spawn_building("a_blacksite", 0, Vector2i(site) - Vector2i(6, 6), false)
	mv.center_camera_on(site)
	for k in 3:
		mv.world
		w.entities[id].progress = 0.1 + 0.33 * k
		await _wait(0.6)
		await _shot("stage_%d" % k)
	mv.world
	w.destroy(id, "test", 1)
	await _wait(1.5)
	await _shot("wreck")


func _faces() -> void:
	var b := _building()
	for f in 4:
		mv.world
		preload("res://presentation/view/view_util.gd").view_facing = f
		if mv.has_method("set_view_facing"):
			mv.set_view_facing(f)
		mv.center_camera_on(b.pos)
		for i in 8:
			_put("a_blackline", Vector2(b.pos) + Vector2.from_angle(TAU * i / 8.0) * 10.5) if f == 0 else null
		await _wait(1.0)
		await _shot("face_%d" % f)
	if mv.has_method("set_view_facing"):
		mv.set_view_facing(0)


func _units() -> void:
	var b := _building()
	mv.world
	var defs := ["a_blackline", "a_deadline", "a_sightline", "a_nightline", "a_mastodon", "a_bl_lifeline", "a_bl_oretruck", "a_bl_oretrailer", "a_bl_tractor", "a_bl_truck"]
	var got := []
	for i in defs.size():
		got.append(_put(defs[i], Vector2(b.pos) + Vector2(10 + (i % 2) * 6, -10 + i * 3)))
	mv.center_camera_on(Vector2(b.pos) + Vector2(13, 3))
	await _wait(1.0)
	await _shot("units")
	for e in got:
		mv.select_ids([int(e.id)])
		await _wait(0.4)
		await _shot("card_" + String(e.def))


func _card() -> void:
	var b := _building()
	mv.center_camera_on(b.pos)
	mv.select_ids([_bid])
	await _wait(0.8)
	await _shot("card_building")


func _ship() -> void:
	var b := _building()
	mv.world
	b.queue.append({"item": "a_bl_dropship", "progress": 0.99, "paid": {}})
	mv.center_camera_on(b.pos)
	for i in 9:
		await _wait(0.8)
		await _shot("ship_%d" % i)
	mv.world
	var s: Dictionary = {}
	for e in w.entities.values():
		if String(e.def) == "a_bl_dropship":
			s = e
	if s.is_empty():
		return
	mv.select_ids([int(s.id)])
	s.cargo = []
	for i in 18:
		var u := _put("a_blackline", s.pos)
		SimWorld.Blackline14.stow(w, u)
		s.cargo.append(u)
	var p: Vector2 = Vector2(b.pos) + Vector2(16, 3)
	for how in ["pods", "land"]:
		mv.issue({"type": "bl_drop", "issuer": 0, "unit_ids": [int(s.id)], "how": how, "target": p})
		mv.center_camera_on(p)
		for i in 12:
			await _wait(0.7)
			await _shot("%s_%02d" % [how, i])
	mv.world
	for i in 8:
		var u := _put("a_blackline", s.pos)
		SimWorld.Blackline14.stow(w, u)
		s.cargo.append(u)
	mv.issue({"type": "bl_drop", "issuer": 0, "unit_ids": [int(s.id)], "how": "jet", "target": p + Vector2(0, 5)})
	mv.center_camera_on(p + Vector2(0, 5))
	for i in 9:
		await _wait(0.6)
		await _shot("jet_%02d" % i)


func _fight() -> void:
	var b := _building()
	mv.world
	var c := Vector2(b.pos) + Vector2(12, 0)
	var sq := []
	for i in 6:
		sq.append(_put("a_blackline", c + Vector2(i % 2, i * 0.8 - 2)))
	var foes := []
	for i in 3:
		var t := _put(["m_walker", "m_tracked", "m_scout_crawler"][i], c + Vector2(7, i * 3 - 3), 1)
		t.order = {"type": "hold"}
		foes.append(t)
	mv.select_ids(sq.map(func(e): return int(e.id)))
	mv.center_camera_on(c + Vector2(3, 0))
	await _wait(0.5)
	var i := 0
	for k in ["smoke", "frag", "emp", "seeker", "thermite", "breach"]:
		for e in sq:
			e.bl.ch[k] = 1
		var t: Dictionary = foes[i % 3]
		mv.issue({"type": "bl_throw", "issuer": 0, "unit_ids": sq.map(func(e): return int(e.id)), "kind": k, "target": Vector2(t.pos) if k != "smoke" else c + Vector2(2, 0)})
		for j in 3:
			await _wait(0.6)
			await _shot("fight_%s_%d" % [k, j])
		i += 1


func _ruin() -> void:
	var b := _building()
	mv.world
	_put("a_nightline", Vector2(b.pos) + Vector2(9, 0))
	_put("a_blackline", Vector2(b.pos) + Vector2(0, 9))
	mv.center_camera_on(b.pos)
	for k in [["alert", 1.0], ["hurt", 0.5], ["damaged", 0.2]]:
		mv.world
		b.hp = float(b.max_hp) * float(k[1])
		await _wait(0.7)
		await _shot("b_" + String(k[0]))
	mv.world
	w.destroy(_bid, "test", 1)
	await _wait(2.5)
	await _shot("b_wreck")
	_bid = -1


func _page() -> void:
	load("res://presentation/hud/blackline14_hud.gd").page = 0
	var b := _building()
	mv.world
	var t := _put("a_bl_truck", Vector2(b.pos) + Vector2(12, 2))
	mv.center_camera_on(t.pos)
	mv.select_ids([_bid])
	await _wait(0.8)
	await _shot("page_0")
	load("res://presentation/hud/blackline14_hud.gd").page = 1
	mv.select_ids([int(t.id)])
	await _wait(0.4)
	await _shot("truck_0")
	mv.issue({"type": "bl_park", "issuer": 0, "unit_ids": [int(t.id)]})
	mv.select_ids([_bid])
	await _wait(1.0)
	await _shot("page_1")
	await _wait(3.0)
	mv.issue({"type": "bl_unhitch", "issuer": 0, "unit_ids": [int(t.id)]})
	mv.select_ids([int(t.id)])
	await _wait(0.8)
	await _shot("truck_1")


var _t0 := 0
func _say(s: String) -> void:
	print("BL14 %5.1fs game %5.1fs fps %d | %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, w.tick / 20.0, Engine.get_frames_per_second(), s])


func _list() -> Dictionary:
	mv.world
	var out := {}
	for e in w.entities.values():
		if int(e.owner) == 0 and (e.has("bl") or String(e.def).begins_with("a_bl")):
			out[String(e.def)] = int(out.get(String(e.def), 0)) + 1
	return out


## The whole slice with the same orders the buttons give, at 3x speed.
func _play() -> void:
	_t0 = Time.get_ticks_msec()
	mv.speed = 3.0
	mv.world
	var crew := []
	for e in w.units_of(0):
		if String(e.def) == "engineer":
			crew.append(int(e.id))
	mv.select_ids(crew)
	await _wait(0.6)
	await _shot("play_crew")
	var cmd := {"type": "build", "issuer": 0, "unit_ids": crew, "def": "a_blacksite", "origin": Vector2i(site) - Vector2i(6, 6)}
	_say("build refusal: '%s'" % w.preview_command(cmd))
	mv.issue(cmd)
	var b = null
	for i in 60:
		await _wait(1.0)
		mv.world
		b = null
		for e in w.entities.values():
			if String(e.def) == "a_blacksite":
				b = e
		if i == 12:
			await _shot("play_building")
		if b != null and bool(b.built):
			break
	_say("building built=%s" % (b != null and bool(b.built)))
	if b == null or not bool(b.built):
		return
	_bid = int(b.id)
	mv.select_ids([_bid])
	mv.center_camera_on(b.pos)
	for it in ["a_bl_squad", "a_bl_pair", "a_bl_squad", "a_nightline", "a_bl_oretruck", "a_bl_squad"]:
		var c := {"type": "queue_unit", "issuer": 0, "building_id": _bid, "item": it}
		_say("%s refusal '%s'" % [it, w.preview_command(c)])
		mv.issue(c)
	for i in 5:
		await _wait(8.0)
		_say("%s queue %d weapons %d ore %d" % [_list(), b.queue.size(), int(b.bl.wp), int(b.bl.ore)])
		await _shot("play_%d" % i)


func _tab() -> void:
	mv.world
	var crew := []
	for e in w.units_of(0):
		if String(e.def) == "engineer":
			crew.append(int(e.id))
	mv.select_ids(crew)
	await _wait(0.5)
	for b in main.get_tree().root.find_children("*", "Button", true, false):
		if String(b.text).begins_with("Blackline") and String(b.text).length() < 14 and b.is_visible_in_tree():
			b.pressed.emit()
			break
	await _wait(0.5)
	await _shot("tab")
	mv.begin_build_placement("a_blacksite")
	main.get_viewport().warp_mouse(Vector2(800, 330))
	await _wait(0.6)
	await _shot("tab_ghost")


func _ore() -> void:
	_t0 = Time.get_ticks_msec()
	var b := _building()
	mv.world
	mv.speed = 3.0
	b.bl.wp = 0
	var tr := _put("a_bl_oretruck", Vector2(b.pos) + Vector2(12, 0))
	var at := _put("a_bl_oretrailer", Vector2(b.pos) + Vector2(12, 4))
	var tr2 := _put("a_bl_oretruck", Vector2(b.pos) + Vector2(12, -4))
	var crew := -1
	for e in w.units_of(0):
		if String(e.def) == "engineer":
			crew = int(e.id)
	for c in [{"type": "bl_station", "unit_ids": [int(tr.id)]}, {"type": "bl_haul", "unit_ids": [int(at.id)]}, {"type": "bl_station", "unit_ids": [crew]}, {"type": "bl_station", "unit_ids": [int(tr2.id)]}]:
		c["issuer"] = 0
		_say("%s refusal '%s'" % [c.type, w.preview_command(c)])
		mv.issue(c)
	mv.issue({"type": "queue_unit", "issuer": 0, "building_id": _bid, "item": "a_bl_squad"})
	mv.issue({"type": "bl_tower", "issuer": 0, "building_id": _bid})
	for i in 9:
		await _wait(4.5)
		var f: Dictionary = [tr, at, tr2][i % 3]
		mv.center_camera_on(f.pos)
		await _wait(0.4)
		_say("ore %d weapons %d waiting %d | truck %d trailer %d" % [int(b.bl.ore), int(b.bl.wp), b.bl.wait.size(), int(tr.carry.amt), int(at.carry.amt)])
		await _shot("ore_%d" % i)
	mv.center_camera_on(b.pos)
	await _wait(0.4)
	await _shot("ore_end")


func _life() -> void:
	_t0 = Time.get_ticks_msec()
	var b := _building()
	mv.world
	mv.speed = 2.0
	var c := Vector2(b.pos) + Vector2(13, 0)
	var l := _put("a_bl_lifeline", c)
	var hurt := []
	for i in 4:
		hurt.append(_put("a_blackline", c + Vector2(6, i * 2 - 3)))
	for i in 4:
		if i < 2:
			hurt[i].hp = float(hurt[i].max_hp) * 0.15
		else:
			w.destroy(int(hurt[i].id), "test", 1)
	mv.center_camera_on(c + Vector2(4, 0))
	mv.select_ids([int(l.id)])
	mv.issue({"type": "bl_sweep", "issuer": 0, "unit_ids": [int(l.id)], "target": c + Vector2(6, 0)})
	for i in 9:
		await _wait(3.5)
		mv.world
		_say("lifeline racks %d parts %d job %s" % [l.bl.rk.size(), int(l.bl.pcs), str(l.bl.job).left(60)])
		await _shot("life_%d" % i)


func _camp() -> void:
	_t0 = Time.get_ticks_msec()
	_building()
	mv.world
	mv.speed = 2.0
	var at: Vector2 = w.sys_state.practice14.camp
	_say("camp at %s site %s distance %.1f" % [at, site, at.distance_to(site)])
	var from := at + (site - at).normalized() * 16.0
	var ids := []
	for i in 12:
		ids.append(int(_put("a_blackline", from + Vector2(i % 4, i / 4)).id))
	var d := _put("a_deadline", from + Vector2(-1, 0))
	var s := _put("a_sightline", from + Vector2(-1, 1))
	d.bl.mate = int(s.id)
	s.bl.mate = int(d.id)
	ids.append(int(_put("a_mastodon", from + Vector2(-3, 2)).id))
	mv.issue({"type": "bl_mode", "issuer": 0, "unit_ids": ids, "mode": "advance"})
	mv.issue({"type": "attack_move", "issuer": 0, "unit_ids": ids + [int(d.id), int(s.id)], "target": at})
	mv.select_ids([int(d.id)])
	for i in 9:
		mv.center_camera_on(from.lerp(at, 0.6))
		await _wait(3.0)
		var foes := 0
		mv.world
		for e in w.entities.values():
			if int(e.owner) == 1 and Vector2(e.pos).distance_to(at) < 9.0:
				foes += 1
		_say("foes at camp %d, mine %d, selected %d" % [foes, ids.filter(func(q): return w.entities.has(q)).size(), mv.selection.size()])
		await _shot("camp_%d" % i)


## A quiet minute and a half at 3x: who attacks the base, and when?
func _calm() -> void:
	_t0 = Time.get_ticks_msec()
	_building()
	mv.speed = 3.0
	_say("camp at %s, %.1f from the site" % [w.sys_state.practice14.camp, Vector2(w.sys_state.practice14.camp).distance_to(site)])
	await _shot("calm")
	for i in 5:
		await _wait(11.0)
		mv.world
		var near := 0
		for e in w.entities.values():
			if int(e.owner) == 1 and Vector2(e.pos).distance_to(site) < 22.0:
				near += 1
		_say("enemies near the building %d, its health %d" % [near, int(w.entities[_bid].hp)])


## G14 see-inside pictures (see14_shots.gd).
func _see() -> void:
	await preload("res://presentation/debug/see14_shots.gd").new().run(self)
