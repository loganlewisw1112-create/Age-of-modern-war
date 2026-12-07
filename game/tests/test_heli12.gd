extends "res://tests/test_base.gd"
## G12 close-out, lane heli12 (owner picks 3 and 4, docs/g12/close12/heli12.md):
## - a pad is home only to craft that fit on it side by side (Airfield.home_fits / homes_free); the 8 m Human A Helipad is
##   home to one helicopter, and a second helicopter is refused with no_free_pad; two 2.1 m Loyal Wingman drones still
##   share one;
## - the Overlord (19.6 m) lives on the 5 x 5 tile (20 m) landing spot of its Airfield, beside the 8 m base: it is built
##   there, and after a sortie it lands back on the spot centre at its own hangar;
## - the spot never overlaps the base, the apron or a runway, at any facing or strip count.

const Airfield = preload("res://sim/systems/airfield.gd")
const Air = preload("res://sim/systems/air.gd")
const P = preload("res://tools/airfix71_probe.gd")


func _w() -> SimWorld:
	var w := make_world({"seed": 7, "victory": "endless", "sides": [
		{"faction": "human_a", "stage": 10, "credits": 200000, "ai": false, "name": "A", "team": 0},
		{"faction": "human_b", "stage": 10, "credits": 50000, "ai": false, "name": "B", "team": 1}]})
	w.ai_state = {}
	var t: PackedByteArray = w.map.terrain
	t.fill(Terrain.GRASS)
	w.map.terrain = t
	for k in ["salvage", "ore", "fuel", "ammo"]:
		w.factions[0].stock[k] = 200000
	w.factions[0].pop_cap = 999
	return w


## Free square origin for a size-n building near `near`, with `pad` free tiles round it (the Airfield's spot, apron and
## runway need room on every side; a field def must also pass Airfield.site_ok at facing 0).
func _free(w: SimWorld, n: int, near: Vector2i, pad: int, def := "") -> Vector2i:
	for r in range(0, 40):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := near + Vector2i(dx, dy)
				var ok := def == "" or Airfield.site_ok(w, def, c, 0) == ""
				for y in range(-pad, n + pad):
					for x in range(-pad, n + pad):
						if ok and not Airfield._square_free(w, c + Vector2i(x, y), 1):
							ok = false
				if ok:
					return c
	return near


func _bld(w: SimWorld, def: String, near: Vector2i, pad: int = 1) -> int:
	var id := w.spawn_building(def, 0, _free(w, int(Content.building(def).size), near, pad, def), true)
	w.step()
	return id


func _craft(w: SimWorld, def: String, at_bid: int) -> int:
	var id := w.spawn_unit(def, 0, Vector2(w.entities[at_bid].pos))
	w.step()
	return id


func test_heli12_small_helipad_is_home_to_one_helicopter() -> void:
	var w := _w()
	var pad := _bld(w, "a_helipad", Vector2i(30, 30))
	check_eq(Airfield.homes_free(w, pad, "a_attack_heli"), 1, "an empty 8 m helipad has room for one 7 m helicopter")
	check_eq(Airfield.homes_free(w, pad, "a_g71_wingman"), 2, "and for two 2.1 m drones")
	check_eq(Airfield.can_produce(w, 0, "a_attack_heli"), "", "an empty helipad allows a helicopter")
	var h1 := _craft(w, "a_attack_heli", pad)
	check_eq(int(w.entities[h1].get("air_home", -1)), pad, "the first helicopter's home is the pad")
	check_eq(Airfield.homes_free(w, pad, "a_attack_heli"), 0, "no room for a second helicopter")
	check_eq(Airfield.can_produce(w, 0, "a_attack_heli"), "no_free_pad", "one helicopter on a small helipad -> no_free_pad")
	var r := w.preview_command({"type": "queue_unit", "issuer": 0, "building_id": pad, "item": "a_attack_heli"})
	check(r.contains("no_free_pad"), "the production queue refuses a second helicopter (got '%s')" % r)
	var h2 := _craft(w, "a_transport_gunship", pad)
	check_eq(int(w.entities[h2].get("air_home", -1)), -1, "a second helicopter made anyway gets no home on it")
	check_eq(Airfield.homes_free(w, pad, "a_g71_wingman"), 0, "a drone does not fit beside the helicopter either")
	w.destroy(h1, "test")
	w.step()
	check_eq(Airfield.can_produce(w, 0, "a_attack_heli"), "", "a dead helicopter frees the pad")


func test_heli12_two_drones_share_a_helipad() -> void:
	var w := _w()
	var pad := _bld(w, "a_helipad", Vector2i(30, 30))
	var d1 := _craft(w, "a_g71_wingman", pad)
	var d2 := _craft(w, "a_g71_wingman", pad)
	check_eq(int(w.entities[d1].get("air_home", -1)), pad, "drone 1 home is the pad")
	check_eq(int(w.entities[d2].get("air_home", -1)), pad, "drone 2 home is the pad as well (two fit across 8 m)")
	check_eq(Airfield.homes_free(w, pad, "a_g71_wingman"), 0, "both slots taken")
	check_eq(Airfield.homes_free(w, pad, "a_attack_heli"), 0, "no room for a helicopter beside the drones")


func test_heli12_rebase_refused_without_room() -> void:
	var w := _w()
	var p1 := _bld(w, "a_helipad", Vector2i(30, 30))
	var p2 := _bld(w, "a_helipad", Vector2i(40, 30))
	var h1 := _craft(w, "a_attack_heli", p1)
	var h2 := _craft(w, "a_attack_heli", p2)
	check_eq(int(w.entities[h2].get("air_home", -1)), p2, "second helicopter homed on the second pad")
	var r := w.preview_command({"type": "rebase", "issuer": 0, "unit_ids": [h2], "building_id": p1})
	check(r != "", "rebasing a helicopter onto a small pad that already has one is refused (got '%s')" % r)
	check_eq(int(w.entities[h1].get("air_home", -1)), p1, "the first keeps its pad")


func test_heli12_spot_layout_clear_of_base_apron_and_runways() -> void:
	var d := Content.building("a_airfield")
	check_eq(int(d.get("vtol_spot", 0)), 5, "the Airfield has a 5 x 5 tile landing spot")
	var cell := Vector2i(40, 40)
	var bad := 0
	for f in 4:
		for extra in 4:
			var lo := Airfield.layout_for("a_airfield", cell, f, extra)
			var sp: Rect2 = lo.spot
			if not sp.size.is_equal_approx(Vector2(5, 5)):
				bad += 1
				continue
			if sp.intersects(Rect2(Vector2(cell), Vector2(2, 2))) or sp.intersects(lo.apron):
				bad += 1
			var perp := Vector2(-Airfield.AXES[f].y, Airfield.AXES[f].x)
			for rw in lo.runways:
				var rr := Rect2(rw[0] - perp * 1.5, Vector2.ZERO).expand(rw[0] + perp * 1.5).expand(rw[1] - perp * 1.5).expand(rw[1] + perp * 1.5)
				if sp.intersects(rr):
					bad += 1
			var near := sp.grow(0.01).intersects(Rect2(Vector2(cell), Vector2(2, 2)))
			if not near:
				bad += 1   # the spot touches the base
	check_eq(bad, 0, "spot 5 x 5, beside the base, clear of apron and runways for 4 facings x 0..3 extra strips")
	check(Airfield.layout_for("a_helipad", cell, 0).spot == Rect2(), "a helipad has no spot")
	check(Airfield.layout_for("b_aerodrome", cell, 0).spot == Rect2(), "the Human B aerodrome has no spot")


func test_heli12_overlord_lives_on_the_airfield_spot() -> void:
	var w := _w()
	var fb := _bld(w, "a_airfield", Vector2i(40, 40), 8)
	var b: Dictionary = w.entities[fb]
	check_eq(Airfield.site_ok(w, "a_airfield", b.cell, int(b.get("facing_i", 0))), "", "the test site has room for apron, runway and spot")
	var hid := w.spawn_building(Airfield._hangar_def(b, "heavy"), 0, Airfield._hangar_cell(w, b, 2), true)
	w.step()
	check(w.entities.has(hid), "heavy hangar built")
	check_eq(Airfield.can_produce(w, 0, "a_overlord"), "", "the Overlord can be built")
	var ev := do_cmd(w, 0, {"type": "queue_unit", "building_id": fb, "item": "a_overlord"})
	check_eq(rejected_reason(ev), "", "queue accepted")
	(w.entities[fb].queue as Array)[0].progress = 0.999999
	var id := -1
	for i in 30:
		w.step()
		for e2 in w.events:
			if String(e2.type) == "ProductionCompleted" and int(e2.building_id) == fb:
				id = int((e2.unit_ids as Array)[0])
		if id >= 0:
			break
	if not check(id >= 0, "an Overlord was built"):
		return
	w.run_ticks(3)
	var e: Dictionary = w.entities[id]
	var sc := Airfield.spot(w, fb).get_center()
	check_eq(int(e.get("air_home", -1)), hid, "its home is the heavy hangar")
	check(bool(e.get("air_landed", false)), "it stands on the ground after it is built")
	check(Vector2(e.pos).distance_to(sc) <= 0.01, "it stands on the spot centre (at %s, spot centre %s)" % [str(e.pos), str(sc)])
	check(Airfield.size_m_of("a_overlord") > 8.0 and Airfield.size_m_of("a_overlord") <= 20.0, "wider than the 8 m base, fits the 20 m spot")
	for tr in ["manual", "low_fuel"]:
		var c := P.clone(w)
		var r := P.run_case(c, id, tr, 2400)
		var en: Dictionary = r.end
		var ce: Dictionary = c.entities.get(id, {})
		check(bool(en.get("landed", false)) and Vector2(ce.get("pos", Vector2(-99, -99))).distance_to(sc) <= 0.01,
			"%s return: back on the spot centre (landed %s, at %s)" % [tr, str(en.get("landed", false)), str(ce.get("pos"))])
		check_eq(int(ce.get("air_at", -1)), hid, "%s return: parked at its own hangar" % tr)
