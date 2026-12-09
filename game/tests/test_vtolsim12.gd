extends "res://tests/test_base.gd"
## vtolsim12 (owner 2026-12-08: "Yes, do both"): the QRF Insert VTOL (a_cg_qrf_vtol) is a real 6-seat carrier and
## always fast-ropes its men down from a hover (Transport.rope12). Doc: docs/g12/close12/vtolsim12.md.
## vtoljoin12: two ropes, one from each side door; the men alternate (1st left, 2nd right, ...); each rope foot is 2.5 m
## (0.625 tile) out from the centre line. Changed expectations: test 3 (foot 0.4375 -> 0.625 tile, sides alternate) and
## test 9 (sides, slide, feet). New: test 10, the end-to-end picture-follows-the-drop test.

const Air = preload("res://sim/systems/air.gd")
const Transport = preload("res://sim/systems/transport.gd")
const Movement = preload("res://sim/systems/movement.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const VA = preload("res://presentation/view/veh_anim61.gd")
const Helper = preload("res://tests/test_air.gd")
const VTOL := "a_cg_qrf_vtol"
const TMP_DIR := "user://test_vtolsim12"
const RIG := 40    # 2.0 s at 20 ticks a second
const GAP := 12    # 0.6 s
const STOW := 20   # 1.0 s

var ha = Helper.new()


func _w() -> SimWorld:
	var w: SimWorld = ha._w()
	w.factions[0].stage = 10
	return w


func _spawn_near(w: SimWorld, def: String, cell: Vector2i, n: int) -> Array:
	var ids := []
	for i in n:
		var c := Movement.nearest_free_cell(w, cell + Vector2i(2 + i % 4, 1 + i / 4), "foot")
		ids.append(w.spawn_unit(def, 0, Vector2(c) + Vector2(0.5, 0.5)))
	w.step()
	return ids


## An airborne VTOL over an open cell with n riflemen already aboard (loaded through Transport.load_now).
func _hover(w: SimWorld, n: int, off: Vector2i = Vector2i(26, 10), facing: float = 0.0) -> Dictionary:
	var cell: Vector2i = ha._open_cell(w, off)
	var id := w.spawn_unit(VTOL, 0, Vector2(cell) + Vector2(0.5, 0.5))
	w.step()
	var men := _spawn_near(w, "rifleman", cell, n)
	var c: Dictionary = w.entities[id]
	for m in men:
		Transport.load_now(w, c, w.entities[m])
	c.facing = facing
	return {"id": id, "cell": cell, "men": men}


## Steps until cond or n ticks; returns every UnitUnloaded event seen (with "tick") and the ticks the craft was landed.
func _watch(w: SimWorld, id: int, n: int, stop: Callable = func() -> bool: return false) -> Dictionary:
	var out := []
	var landed := 0
	for i in n:
		w.step()
		for ev in w.events:
			if String(ev.type) == "UnitUnloaded" and int(ev.carrier) == id:
				var e2: Dictionary = ev.duplicate()
				e2["tick"] = int(w.tick)
				out.append(e2)
		if w.entities.has(id) and Air.is_landed(w.entities[id]):
			landed += 1
		if stop.call():
			break
	return {"out": out, "landed": landed}


func _aboard(w: SimWorld, id: int) -> int:
	return (w.entities[id].get("cargo", []) as Array).size()


# ---------------------------------------------------------------- 1. a real 6-seat carrier
func test_vtol_loads_six_and_refuses_a_seventh() -> void:
	var w := _w()
	check(Transport.is_carrier({"kind": "unit", "def": VTOL}), "the VTOL is a carrier (cargo_slots)")
	var cell: Vector2i = ha._open_cell(w, Vector2i(26, 10))
	var id := w.spawn_unit(VTOL, 0, Vector2(cell) + Vector2(0.5, 0.5))
	w.step()
	w.submit({"type": "land_at", "issuer": 0, "unit_ids": [id], "cell": cell})
	ha._run(w, 300, func() -> bool: return Air.is_landed(w.entities[id]))
	check(Air.is_landed(w.entities[id]), "landed to load")
	var men := _spawn_near(w, "rifleman", cell, 7)
	check(w.submit({"type": "load", "issuer": 0, "carrier": id, "unit_ids": men.slice(0, 6)}).ok, "load order for 6 accepted")
	ha._run(w, 600, func() -> bool: return _aboard(w, id) >= 6)
	check_eq(_aboard(w, id), 6, "6 men aboard")
	var r := w.preview_command({"type": "load", "issuer": 0, "carrier": id, "unit_ids": [men[6]]})
	check(r.contains("full"), "the 7th is refused (%s)" % r)
	var tank := _spawn_near(w, "mbt", cell, 1)
	check(w.preview_command({"type": "load", "issuer": 0, "carrier": id, "unit_ids": tank}).contains("cannot carry"), "no vehicles")


# ---------------------------------------------------------------- 2. holds in the air, rig, one at a time
func test_unload_order_holds_in_the_air_and_ropes_down_one_at_a_time() -> void:
	var w := _w()
	var s := _hover(w, 6)
	var id: int = s.id
	var dest: Vector2i = ha._open_cell(w, Vector2i(26, 22))
	var dp := Vector2(dest) + Vector2(0.5, 0.5)
	check(w.submit({"type": "unload", "issuer": 0, "carrier": id, "target": dp}).ok, "unload order accepted")
	var start := -1
	var landed := 0
	for i in 800:
		w.step()
		if Air.is_landed(w.entities[id]):
			landed += 1
		if w.entities[id].has("rope12"):
			start = int(w.tick)
			break
	check(start > 0, "the rope drop starts at the drop point")
	var c: Dictionary = w.entities[id]
	check(Vector2(c.pos).distance_to(dp) <= 0.6, "it hovers over the drop point (%.2f)" % Vector2(c.pos).distance_to(dp))
	var at: Vector2 = c.pos
	var wt := _watch(w, id, 400, func() -> bool: return not w.entities[id].has("rope12"))
	landed += int(wt.landed)
	check_eq(landed, 0, "never landed on the way or during the drop")
	check(not Air.is_landed(w.entities[id]), "still in the air afterwards")
	var out: Array = wt.out
	check_eq(out.size(), 6, "all six went down the rope")
	if out.size() != 6:
		return
	check_eq(int(out[0].tick) - start, RIG, "first man on the ground after the rig time (2 s)")
	var gaps := []
	for k in range(1, 6):
		gaps.append(int(out[k].tick) - int(out[k - 1].tick))
	check_eq(gaps, [GAP, GAP, GAP, GAP, GAP], "one at a time, 0.6 s apart")
	var ids := []
	for ev in out:
		ids.append(int(ev.id))
		check_eq(String(ev.cause), "fast_rope", "cause fast_rope")
	check_eq(ids, s.men, "in ascending id order")
	check_eq(Vector2(w.entities[id].pos), at, "held still the whole drop")
	check_eq(int(w.tick) - int(out[5].tick), STOW, "a short stow after the last man, then free")
	# the men walked clear of the rope foot
	w.run_ticks(80)
	var foot := Transport.rope_foot(at, float(w.entities[id].facing))
	for m in s.men:
		check(Vector2(w.entities[m].pos).distance_to(foot) >= 1.2, "man %d walked clear of the rope foot" % m)


# ---------------------------------------------------------------- 3. the rope foot, door side, 3+ facings
func test_each_man_lands_at_the_rope_foot_on_the_door_side() -> void:
	for f in [0.0, PI / 2.0, PI, -PI / 4.0]:
		var w := _w()
		var s := _hover(w, 2, Vector2i(26, 10), f)
		var id: int = s.id
		var at: Vector2 = w.entities[id].pos
		check(w.submit({"type": "unload_all", "issuer": 0, "carrier": id}).ok, "unload here accepted")
		var wt := _watch(w, id, 200, func() -> bool: return _aboard(w, id) == 0)
		var out: Array = wt.out
		check_eq(out.size(), 2, "both down (facing %.2f)" % f)
		# model point (-0.7 m, +/-2.5 m), 4 m a tile: u along the nose, v = model +y (Air / art yaw convention);
		# the 1st man down the left rope (+y), the 2nd down the right (-y)
		for k in out.size():
			var sd := 1.0 if k % 2 == 0 else -1.0
			var want := at + Vector2(cos(f), sin(f)) * -0.175 + Vector2(-sin(f), cos(f)) * 0.625 * sd
			var p: Vector2 = out[k].pos
			check(p.distance_to(want) < 0.01, "facing %.2f: man %d at his rope foot %s (want %s)" % [f, k, str(p), str(want)])
			check((p - at).dot(Vector2(-sin(f), cos(f))) * sd > 0.6, "facing %.2f: man %d beside the craft on his door side, not under the hull" % [f, k])
			check_eq(int(out[k].rope), k % 2, "facing %.2f: man %d on rope %d" % [f, k, k % 2])
		check_eq(wt.landed, 0, "facing %.2f: never landed" % f)


# ---------------------------------------------------------------- 4. a move order mid-drop
func test_move_order_mid_drop_keeps_the_rest_aboard() -> void:
	var w := _w()
	var s := _hover(w, 6)
	var id: int = s.id
	w.submit({"type": "unload_all", "issuer": 0, "carrier": id})
	var wt := _watch(w, id, 200, func() -> bool: return _aboard(w, id) <= 4)
	check_eq(_aboard(w, id), 4, "two men down")
	var away: Vector2 = Vector2(w.entities[id].pos) + Vector2(-10, 0)
	check(w.submit({"type": "move", "issuer": 0, "unit_ids": [id], "target": away}).ok, "move order accepted")
	var wt2 := _watch(w, id, 300)
	check_eq((wt2.out as Array).size(), 0, "no one else went down")
	check_eq(_aboard(w, id), 4, "the other four stay aboard")
	check(not w.entities[id].has("rope12"), "the drop is over")
	check(Vector2(w.entities[id].pos).distance_to(away) < 1.5, "it flew off as ordered")


# ---------------------------------------------------------------- 5. unwalkable drop point
func test_unwalkable_drop_point_is_refused() -> void:
	var w := _w()
	var s := _hover(w, 3)
	var id: int = s.id
	var water: Vector2i = ha._open_cell(w, Vector2i(26, 24))
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			ha._set_terrain(w, water + Vector2i(dx, dy), Terrain.WATER)
	Movement.rebuild_nav(w)
	var r := w.preview_command({"type": "unload", "issuer": 0, "carrier": id, "target": Vector2(water) + Vector2(0.5, 0.5)})
	check(r.contains("cannot fast-rope"), "unload over water refused (%s)" % r)
	# hovering over water and told to unload where it is
	w.entities[id].pos = Vector2(water) + Vector2(0.5, 0.5)
	r = w.preview_command({"type": "unload_all", "issuer": 0, "carrier": id})
	check(r.contains("cannot fast-rope"), "unload here over water refused (%s)" % r)
	var dry: Vector2i = ha._open_cell(w, Vector2i(26, 10))
	check_eq(w.preview_command({"type": "unload", "issuer": 0, "carrier": id, "target": Vector2(dry) + Vector2(0.5, 0.5)}), "", "open ground is fine")


# ---------------------------------------------------------------- 6. landed: out at once
func test_landed_unload_is_immediate() -> void:
	var w := _w()
	var cell: Vector2i = ha._open_cell(w, Vector2i(26, 10))
	var id := w.spawn_unit(VTOL, 0, Vector2(cell) + Vector2(0.5, 0.5))
	w.step()
	w.submit({"type": "land_at", "issuer": 0, "unit_ids": [id], "cell": cell})
	ha._run(w, 300, func() -> bool: return Air.is_landed(w.entities[id]))
	var men := _spawn_near(w, "rifleman", cell, 3)
	for m in men:
		Transport.load_now(w, w.entities[id], w.entities[m])
	check_eq(_aboard(w, id), 3, "three aboard")
	check(w.submit({"type": "unload_all", "issuer": 0, "carrier": id}).ok, "unload accepted")
	w.step()
	check_eq(_aboard(w, id), 0, "all three out on the first tick")
	check(not w.entities[id].has("rope12"), "no rope on the ground")
	check(Air.is_landed(w.entities[id]), "still landed")


# ---------------------------------------------------------------- 7. other air carriers as before
## The gunship (no fast_rope flag) lands to unload exactly as on HEAD 181af109. The numbers below were measured with
## HEAD's sim/systems/transport.gd (probe .plan/s12/tmp/vtolsim12a/head_gunship.gd) and with this lane's copy: same.
func test_air_carrier_without_the_flag_unchanged() -> void:
	var r := gunship_run()
	print("VTOLSIM12 gunship %s" % str(r))
	check_eq(r, GUNSHIP_HEAD, "gunship unload: same ticks, same positions as HEAD")


const GUNSHIP_HEAD := {"done": 46, "landed": true, "pos": [Vector2(39.5, 35.5), Vector2(39.5, 34.5), Vector2(38.5, 35.5),
	Vector2(40.5, 35.5)], "craft": Vector2(39.5, 35.5)}   # measured on HEAD 181af109 (probe above)


static func gunship_run() -> Dictionary:
	var hh = load("res://tests/test_air.gd").new()
	var w: SimWorld = hh._w()
	var cell: Vector2i = hh._open_cell(w, Vector2i(26, 10))
	var g := w.spawn_unit("a_transport_gunship", 0, Vector2(cell) + Vector2(0.5, 0.5))
	w.step()
	var men := []
	for i in 4:
		var c: Vector2i = Movement.nearest_free_cell(w, cell + Vector2i(2 + i, 1), "foot")
		men.append(w.spawn_unit("rifleman", 0, Vector2(c) + Vector2(0.5, 0.5)))
	w.step()
	for m in men:
		Transport.load_now(w, w.entities[g], w.entities[m])
	var dest: Vector2i = hh._open_cell(w, Vector2i(26, 22))
	w.submit({"type": "unload", "issuer": 0, "carrier": g, "target": Vector2(dest) + Vector2(0.5, 0.5)})
	var done := -1
	for i in 800:
		w.step()
		if (w.entities[g].get("cargo", []) as Array).is_empty():
			done = i + 1
			break
	var pos := []
	for m in men:
		pos.append(Vector2(w.entities[m].pos) if w.entities.has(m) else Vector2(-1, -1))
	return {"done": done, "landed": Air.is_landed(w.entities[g]), "pos": pos, "craft": Vector2(w.entities[g].pos)}


# ---------------------------------------------------------------- 8. save and load mid-drop
func test_save_and_load_mid_drop() -> void:
	var w := _w()
	var s := _hover(w, 6)
	var id: int = s.id
	w.submit({"type": "unload_all", "issuer": 0, "carrier": id})
	_watch(w, id, 200, func() -> bool: return _aboard(w, id) <= 4)
	check(w.entities[id].has("rope12"), "mid-drop")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP_DIR))
	var path := TMP_DIR + "/rope.sav"
	check_eq(SaveSystem.save(w, path), "", "save ok")
	var l: SimWorld = SaveSystem.load(path)
	check(l != null, "load ok")
	if l == null:
		return
	check_eq(l.state_hash(), w.state_hash(), "hash equal after load")
	var a := []
	var b := []
	for i in 200:
		w.step()
		l.step()
		for ev in w.events:
			if String(ev.type) == "UnitUnloaded":
				a.append([int(w.tick), int(ev.id), ev.pos])
		for ev in l.events:
			if String(ev.type) == "UnitUnloaded":
				b.append([int(l.tick), int(ev.id), ev.pos])
	check_eq(b, a, "the loaded game drops the same men at the same ticks and points")
	check_eq(a.size(), 4, "the other four went down")
	check_eq(l.state_hash(), w.state_hash(), "same future after load")


# ---------------------------------------------------------------- 9. the render snapshot carries the drop
func test_render_snapshot_carries_the_rope_state() -> void:
	var w := _w()
	var s := _hover(w, 6)
	var id: int = s.id
	w.submit({"type": "unload_all", "issuer": 0, "carrier": id})
	w.step()
	RenderSnap.build(w)
	var sn := RenderSnap.latest(w)
	var e = (sn.get("g7u", {}) as Dictionary).get(id, {}).get("rope12")
	check(e is Dictionary, "g7u[id].rope12 present while rigging")
	if not e is Dictionary:
		return
	check_eq(String(e.ph), "rig", "phase rig")
	check_eq(int(e.t1) - int(e.t0), RIG, "rig length in ticks")
	check_eq(int(e.aboard), 6, "six aboard")
	var k := (sn.ids as PackedInt32Array).find(id)
	check(int(sn.flags[k]) & RenderSnap.FLAG_UNLOAD != 0, "FLAG_UNLOAD set")
	_watch(w, id, 200, func() -> bool: return _aboard(w, id) <= 5)
	RenderSnap.build(w)
	e = RenderSnap.latest(w).g7u[id].rope12
	check_eq(String(e.ph), "drop", "phase drop")
	check_eq([int(e.n), int(e.aboard), int(e.q)], [1, 5, 5], "one down, five to go")
	check((e.foot as Vector2).distance_to(Transport.rope_foot(e.at, float(e.f))) < 0.001, "rope foot point")
	check_eq(e.sides, [1, 0, 1, 0, 1], "the five still to go alternate ropes: right, left, ...")
	check_eq(int(e.slide), 24, "slide ticks")
	check(((e.feet as Array)[1] as Vector2).distance_to(Transport.rope_foot(e.at, float(e.f), 1)) < 0.001, "right rope foot point")
	_watch(w, id, 400, func() -> bool: return not w.entities[id].has("rope12"))
	RenderSnap.build(w)
	check(not (RenderSnap.latest(w).get("g7u", {}) as Dictionary).get(id, {}).has("rope12"), "gone when the drop ends")


# ---------------------------------------------------------------- 10. end to end: the picture follows the drop (vtoljoin12)
## Six men aboard, unload ordered; at every tick the render snapshot is built and the view's pick is checked against the
## sim: the frame fits the phase; a man drawn on a rope is still aboard and a man on the ground is never drawn on a
## rope; each man's slide ends on the tick before he is put down (24 ticks long); the men alternate ropes and stand at
## their rope foot on their drop tick; the drawn frame carries exactly the men the schedule says.
func test_end_to_end_picture_follows_the_drop() -> void:
	for f in [0.0, PI * 0.75]:
		_e2e(f)


func _e2e(f: float) -> void:
	var w := _w()
	var s := _hover(w, 6, Vector2i(26, 10), f)
	var id: int = s.id
	var men: Array = s.men
	var cols: Array = []
	for i in VA.DEPLOY12_N:
		cols.append(100 + i)
	VA.forget(id)
	check(w.submit({"type": "unload_all", "issuer": 0, "carrier": id}).ok, "unload accepted")
	var first := {}
	var last := {}
	var down := {}
	var bad: Array = []
	var landed := 0
	var at := Vector2.ZERO
	var fa := 0.0
	var ended := -1
	for i in 200:
		w.step()
		RenderSnap.build(w)
		var sn := RenderSnap.latest(w)
		var tick := int(sn.tick)
		var k := (sn.ids as PackedInt32Array).find(id)
		var fl := int((sn.flags as PackedInt32Array)[k])
		var r12 = ((sn.get("g7u", {}) as Dictionary).get(id, {}) as Dictionary).get("rope12")
		var fr := VA.deploy12_col(cols, fl & RenderSnap.FLAG_UNLOAD != 0, (fl >> 8) & 0xFF, fl & RenderSnap.FLAG_LANDED != 0,
			fl & RenderSnap.FLAG_MOVING != 0, id, tick * 0.05, r12, tick)
		var v := fr - 100 if fr >= 0 else -1
		if Air.is_landed(w.entities[id]):
			landed += 1
		for ev in w.events:
			if String(ev.type) == "UnitUnloaded" and int(ev.carrier) == id:
				var kk := men.find(int(ev.id))
				down[kk] = tick
				var foot := Transport.rope_foot(at, fa, kk % 2)
				if int(ev.rope) != kk % 2:
					bad.append("man %d on rope %d" % [kk, int(ev.rope)])
				if Vector2(w.entities[int(ev.id)].pos).distance_to(foot) > 0.01:
					bad.append("man %d not at his rope foot on tick %d" % [kk, tick])
		if r12 is Dictionary:
			at = r12.at
			fa = float(r12.f)
			var ph := String(r12.ph)
			var ok_set: Array = {"rig": [0, 1, 2, 3, 4, 5, 12, 13], "drop": [4, 5, 6, 7, 8, 9, 10, 11, 12, 13], "stow": [14, 0]}.get(ph, [])
			if not ok_set.has(v):
				bad.append("tick %d phase %s frame %d" % [tick, ph, v])
			var on := [-1, -1]
			for m in VA.deploy12_men(r12, tick):
				var mk := int(m[0])
				on[int(m[1])] = int(m[2])
				if not first.has(mk):
					first[mk] = tick
				last[mk] = tick
				if int(m[1]) != mk % 2:
					bad.append("tick %d man %d drawn on rope %d" % [tick, mk, int(m[1])])
				if not Transport.cargo_ids(w.entities[id]).has(int(men[mk])):
					bad.append("tick %d man %d drawn on the rope and on the ground" % [tick, mk])
			if v >= 4 and v <= 13 and VA.DEPLOY12_MEN[v] != on:
				bad.append("tick %d frame %d draws %s, schedule %s" % [tick, v, str(VA.DEPLOY12_MEN[v]), str(on)])
		else:
			if ended < 0 and not down.is_empty():
				ended = tick
			if v != -1 and not down.is_empty():
				bad.append("tick %d after the drop: frame %d" % [tick, v])
		if ended >= 0 and tick > ended + 5:
			break
	check_eq(landed, 0, "facing %.2f: never landed" % f)
	check_eq(down.size(), 6, "facing %.2f: all six down" % f)
	for mk in down:
		if int(last.get(mk, -9)) != int(down[mk]) - 1 or int(first.get(mk, -9)) != int(down[mk]) - 24:
			bad.append("man %d on the rope %d..%d, down on %d" % [mk, int(first.get(mk, -9)), int(last.get(mk, -9)), int(down[mk])])
	check(bad.is_empty(), "facing %.2f: the picture follows the drop: %s" % [f, str(bad.slice(0, 8))])
	VA.forget(id)


# ---------------------------------------------------------------- 11. save and load during the stow (vtoljoin12c)
## Review (findings_join2 row 1): after the last man is down the cargo is empty, and only the `rope12` clause of
## Transport._cache keeps the craft in the carriers table after a load. Saved and loaded during the stow, the drop must
## end on the same tick and the future must match. Fails without that clause (the loaded craft keeps rope12 forever).
func test_save_and_load_during_the_stow() -> void:
	var w := _w()
	var s := _hover(w, 6)
	var id: int = s.id
	w.submit({"type": "unload_all", "issuer": 0, "carrier": id})
	_watch(w, id, 300, func() -> bool: return _aboard(w, id) == 0)
	w.run_ticks(5)
	check(w.entities[id].has("rope12") and String(w.entities[id].rope12.ph) == "stow", "saved during the stow")
	check_eq(_aboard(w, id), 0, "everyone is down")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP_DIR))
	var path := TMP_DIR + "/stow.sav"
	check_eq(SaveSystem.save(w, path), "", "save ok")
	var l: SimWorld = SaveSystem.load(path)
	if not check(l != null, "load ok"):
		return
	var ea := -1
	var eb := -1
	for i in 120:
		w.step()
		l.step()
		if ea < 0 and not w.entities[id].has("rope12"):
			ea = int(w.tick)
		if eb < 0 and not l.entities[id].has("rope12"):
			eb = int(l.tick)
	print("VTOLSIM12 stow save: rope12 ends on %d (played) and %d (loaded)" % [ea, eb])
	check(ea > 0, "the stow ends in the played game")
	check_eq(eb, ea, "rope12 ends on the same tick after the load")
	check_eq(l.state_hash(), w.state_hash(), "same final hash")


# ---------------------------------------------------------------- 12. unload ordered during the stow (vtoljoin12c)
## Review (findings_join2 row 2): an unload ordered while the ropes are being stowed puts the phase back to drop with
## the next man one gap later; no second 40-tick rig; nobody lost or duplicated. The view starts his slide on the
## re-open tick (rope12.ro), so he is never drawn on the rope before the order.
func test_unload_during_the_stow_reopens_the_drop() -> void:
	var w := _w()
	var s := _hover(w, 6)
	var id: int = s.id
	var men: Array = s.men
	check(w.submit({"type": "unload", "issuer": 0, "carrier": id, "cargo_ids": [men[0]]}).ok, "one man ordered down")
	var wt := _watch(w, id, 300, func() -> bool: return _aboard(w, id) == 5)
	check_eq((wt.out as Array).size(), 1, "one man down")
	w.run_ticks(3)
	check(w.entities[id].has("rope12") and String(w.entities[id].rope12.ph) == "stow", "stowing the ropes")
	check(w.submit({"type": "unload_all", "issuer": 0, "carrier": id}).ok, "unload all during the stow")
	var r0 := int(w.tick) + 1   # the order is applied on the next step
	var out: Array = []
	var phases := {}
	var bad: Array = []
	for i in 200:
		w.step()
		RenderSnap.build(w)
		var r12 = ((RenderSnap.latest(w).get("g7u", {}) as Dictionary).get(id, {}) as Dictionary).get("rope12")
		if r12 is Dictionary:
			phases[String(r12.ph)] = true
			for m in VA.deploy12_men(r12, int(w.tick)):
				if int(w.tick) < r0:
					bad.append("tick %d man drawn before the order" % int(w.tick))
		for ev in w.events:
			if String(ev.type) == "UnitUnloaded" and int(ev.carrier) == id:
				out.append([int(w.tick) - r0, int(ev.id), int(ev.rope)])
		if not w.entities[id].has("rope12"):
			break
	print("VTOLSIM12 unload during stow (ticks after the order): %s" % str(out))
	var ticks: Array = out.map(func(x): return int(x[0]))
	check_eq(ticks, [GAP, GAP * 2, GAP * 3, GAP * 4, GAP * 5], "the next man one gap after the order, then one a gap (no second rig)")
	check(not phases.has("rig"), "no second rig: %s" % str(phases.keys()))
	var ids := {}
	for x in out:
		ids[int(x[1])] = true
	check_eq(ids.size(), 5, "the other five went down, each once")
	check_eq(out.map(func(x): return int(x[2])), [1, 0, 1, 0, 1], "the ropes keep alternating (man 1 was left)")
	check_eq(_aboard(w, id), 0, "nobody left aboard")
	for m in men:
		check(w.entities.has(m) and not Transport.cargo_ids(w.entities[id]).has(m), "man %d on the ground" % m)
	check(bad.is_empty(), str(bad))
	# the view: the re-opened drop's first man slides from the order tick to his drop tick, never earlier
	var r := {"ph": "drop", "t0": r0, "t1": r0 + GAP, "ro": r0, "n": 1, "gap": GAP, "slide": 24, "sides": [1, 0, 1, 0, 1]}
	check_eq(VA.deploy12_men(r, r0 - 1), [], "nobody on a rope before the order")
	check_eq(VA.deploy12_men(r, r0), [[1, 1, 0], [2, 0, 0]], "men 2 and 3 start at the top of their ropes on the order tick (man 3 as he would anyway)")
	check_eq(VA.deploy12_men(r, r0 + GAP - 1), [[1, 1, 3], [2, 0, 1]], "and is low on it the tick before he is down")
