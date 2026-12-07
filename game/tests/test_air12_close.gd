extends "res://tests/test_base.gd"
## G12 close-out, lane air12 (docs/g12/BUILDING_SIZES.md "Air close-out (2026-12-06)"):
## - craft that share a pad never overlap: side by side they stand at least the larger one's size apart (never under the
##   old 0.9 tile), and a pad takes a second craft only when both fit across it; otherwise the second lands beside it.
## - the CN Vanta (16 m) lands only where it fits: never a 3 x 3 Human B helipad or a 2 x 2 airfield base; the 4 x 4 FARP
##   still takes it. The Human B VTOL Dropship (6.7 m) still lands on Human B pads.

const Airfield = preload("res://sim/systems/airfield.gd")
const Air = preload("res://sim/systems/air.gd")


func _w() -> SimWorld:
	var w := make_world({"seed": 7, "victory": "endless", "sides": [
		{"faction": "human_a", "stage": 10, "credits": 50000, "ai": false, "name": "A", "team": 0},
		{"faction": "human_b", "stage": 10, "credits": 50000, "ai": false, "name": "B", "team": 1}]})
	w.ai_state = {}
	var t: PackedByteArray = w.map.terrain
	t.fill(Terrain.GRASS)
	w.map.terrain = t
	return w


## Free square origin for a size-n building near the middle of the map (one free tile round it, 6 free tiles east).
func _spot(w: SimWorld, n: int, near: Vector2i) -> Vector2i:
	for r in range(0, 40):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := near + Vector2i(dx, dy)
				var ok := true
				for y in range(-1, n + 1):
					for x in range(-1, n + 7):
						if ok and not Airfield._square_free(w, c + Vector2i(x, y), 1):
							ok = false
				if ok:
					return c
	return near


func _pad(w: SimWorld, def: String, fid: int, near: Vector2i) -> int:
	var id := w.spawn_building(def, fid, _spot(w, int(Content.building(def).size), near), true)
	w.step()
	return id


func _landed_on(w: SimWorld, bid: int) -> Array:
	var out := []
	for p in Airfield.field(w, bid).get("pads", []):
		if int(p.landed) >= 0:
			out.append(int(p.landed))
	return out


func _size_t(w: SimWorld, id: int) -> float:
	return Airfield.size_m_of(String(w.entities[id].def)) / 4.0


## Two craft: their discs (diameter = size as drawn) do not overlap, and if both stand on the pad they are at least the
## larger size apart and inside the pad's footprint.
func _no_overlap(w: SimWorld, a: int, b: int, bid: int, tag: String) -> void:
	var ea: Dictionary = w.entities[a]
	var eb: Dictionary = w.entities[b]
	var d := Vector2(ea.pos).distance_to(Vector2(eb.pos))
	var sa := _size_t(w, a)
	var sb := _size_t(w, b)
	check(d + 0.0001 >= (sa + sb) * 0.5, "%s: %s and %s do not overlap (%.2f tiles apart, need %.2f)" % [tag, ea.def, eb.def, d, (sa + sb) * 0.5])
	var on := _landed_on(w, bid)
	if on.has(a) and on.has(b):
		check(d + 0.0001 >= maxf(sa, sb), "%s: two on one pad stand the larger size apart (%.2f >= %.2f)" % [tag, d, maxf(sa, sb)])
		var pb: Dictionary = w.entities[bid]
		var half := float(pb.size) * 0.5 + 0.0001
		for id in [a, b]:
			var off := Vector2(w.entities[id].pos) - Vector2(pb.pos)
			check(absf(off.x) + _size_t(w, id) * 0.5 <= half and absf(off.y) + _size_t(w, id) * 0.5 <= half,
				"%s: %s stays inside the %d x %d pad" % [tag, w.entities[id].def, int(pb.size), int(pb.size)])


func _spawn_air(w: SimWorld, def: String, fid: int, pos: Vector2) -> int:
	var id := w.spawn_unit(def, fid, pos)
	w.step()
	return id


## Two Armored Gunships (7.7 m) at one Human B Helipad (12 m): the pad is home to one (HELI12, owner pick: one helicopter
## per small pad). The second, made anyway by script, gets no home, is not parked on the pad and stays in the air.
## Expectation changed on owner authority, 2026-12-06: "yes use your picks" (pick 3: one helicopter per small pad).
func test_air12_two_gunships_one_helipad() -> void:
	var w := _w()
	var hp := _pad(w, "b_helipad", 1, Vector2i(40, 40))
	var p: Vector2 = w.entities[hp].pos
	var g1 := _spawn_air(w, "b_gunship", 1, p)
	var g2 := _spawn_air(w, "b_gunship", 1, p)
	w.run_ticks(30)
	check(bool(w.entities[g1].get("air_landed", false)), "the first gunship is on the ground")
	check_eq(_landed_on(w, hp).size(), 1, "the 12 m helipad takes one 7.7 m gunship")
	check(Vector2(w.entities[g1].pos).distance_to(p) <= 0.05, "the first gunship stands centred on the pad")
	check_eq(int(w.entities[g1].get("air_home", -1)), hp, "the first gunship's home is the pad")
	check_eq(int(w.entities[g2].get("air_home", -1)), -1, "the second gets no home on a full 12 m pad")
	check_eq(int(w.entities[g2].get("air_at", 0)), -1, "the second is not parked on the pad")
	check(not bool(w.entities[g2].get("air_landed", false)), "the second stays in the air (a craft with no home starts flying)")
	check(not Air.pad_room(w, hp, w.entities[g2]), "pad_room: no room for a second 7.7 m craft on 12 m")


## Small craft keep the old side-by-side parking (0.9 tile apart, centred): two 2.1 m Loyal Wingman drones on a 2 x 2
## Human A Helipad.
func test_air12_small_craft_keep_old_spacing() -> void:
	var w := _w()
	var hp := _pad(w, "a_helipad", 0, Vector2i(30, 30))
	var p: Vector2 = w.entities[hp].pos
	var d1 := _spawn_air(w, "a_g71_wingman", 0, p)
	var d2 := _spawn_air(w, "a_g71_wingman", 0, p)
	w.run_ticks(30)
	check_eq(_landed_on(w, hp).size(), 2, "the 8 m helipad takes two 2.1 m drones")
	var a: Vector2 = w.entities[d1].pos
	var b: Vector2 = w.entities[d2].pos
	check(absf(a.distance_to(b) - 0.9) <= 0.0001, "they stand 0.9 tile apart as before (%.4f)" % a.distance_to(b))
	check(a.lerp(b, 0.5).distance_to(p) <= 0.0001, "centred as a pair on the pad")
	_no_overlap(w, d1, d2, hp, "drones")


## The 16 m FARP takes two 7.0 m Attack Helicopters, 7.0 m apart (1.75 tiles), both inside it.
func test_air12_farp_two_helis_spaced() -> void:
	var w := _w()
	var fp := _pad(w, "a_g71_farp", 0, Vector2i(30, 50))
	var p: Vector2 = w.entities[fp].pos
	var h1 := _spawn_air(w, "a_attack_heli", 0, p + Vector2(-8, 0))
	var h2 := _spawn_air(w, "a_attack_heli", 0, p + Vector2(8, 0))
	do_cmd(w, 0, {"type": "land_at", "unit_ids": [h1], "cell": w.cell_of(p)})
	w.run_ticks(200)
	do_cmd(w, 0, {"type": "land_at", "unit_ids": [h2], "cell": w.cell_of(p)})
	w.run_ticks(200)
	check_eq(_landed_on(w, fp).size(), 2, "the FARP takes two attack helicopters")
	var d := Vector2(w.entities[h1].pos).distance_to(Vector2(w.entities[h2].pos))
	check(absf(d - 1.75) <= 0.0001, "7.0 m craft stand 7.0 m (1.75 tiles) apart, not 0.9 tile (%.4f)" % d)
	_no_overlap(w, h1, h2, fp, "farp")


## A wide craft never squeezes in beside another: a Heavy-Lift (9.6 m) ordered onto a Human B Helipad that already
## holds a Gunship lands on open ground beside it.
func test_air12_land_order_onto_full_pad() -> void:
	var w := _w()
	var hp := _pad(w, "b_helipad", 1, Vector2i(50, 30))
	var p: Vector2 = w.entities[hp].pos
	var g := _spawn_air(w, "b_gunship", 1, p)
	var hl := _spawn_air(w, "b_heavy_lift", 1, p + Vector2(10, 0))
	do_cmd(w, 1, {"type": "land_at", "unit_ids": [hl], "cell": w.cell_of(p)})
	var landed := false
	for i in 600:
		w.step()
		if bool(w.entities[hl].get("air_landed", false)):
			landed = true
			break
	w.run_ticks(10)
	check(landed, "the heavy-lift lands")
	check_eq(_landed_on(w, hp), [g], "the pad still holds only the gunship")
	_no_overlap(w, g, hl, hp, "heavy-lift beside gunship")


## The row rule itself, for every pair in the size table on pads of 2..5 tiles: when pad_room's test lets two share a
## pad, they stand the larger size apart (never under 0.9 tile) and stay inside the pad.
func test_air12_row_rule_all_pairs() -> void:
	var t: Dictionary = Airfield.R().get("size_m", {})
	check(t.size() >= 20, "size table present (%d craft)" % t.size())
	var bad := 0
	var pairs := 0
	for ka in t:
		for kb in t:
			var row := [float(t[ka]) / 4.0, float(t[kb]) / 4.0]
			var x0 := Air._row_x(row, 0)
			var x1 := Air._row_x(row, 1)
			if x1 - x0 + 0.0001 < maxf(Air.PARK_MIN, maxf(row[0], row[1])):
				bad += 1
			for n in [2, 3, 4, 5]:
				var fits: bool = absf(x0) + float(row[0]) * 0.5 <= float(n) * 0.5 + 0.0001 and absf(x1) + float(row[1]) * 0.5 <= float(n) * 0.5 + 0.0001
				if fits:
					pairs += 1
					if x1 - x0 + 0.0001 < (row[0] + row[1]) * 0.5:
						bad += 1
	check_eq(bad, 0, "no pair closer than the larger size or overlapping (%d pairs that share a pad)" % pairs)
	check(absf(Air._row_x([0.5, 0.5], 1) - 0.45) <= 0.0 and Air._row_x([0.5], 0) == 0.0, "small rows keep the old 0.9-tile positions exactly")


## Task 2: the Vanta (16 m, lz 4) fits only pads at least 16 m across; Task 3: the Human B VTOL Dropship (6.7 m) fits
## Human B pads.
func test_air12_vanta_lands_only_where_it_fits() -> void:
	var w := _w()
	var vb := Content.unit("cn_vanta_b")
	var va := Content.unit("cn_vanta_a")
	check_eq(int(vb.get("lz_size", 0)), 4, "Vanta B landing square 4 (16 m)")
	check_eq(int(va.get("lz_size", 0)), 4, "Vanta A landing square 4 (16 m)")
	# HELI12 (2026-12-06, owner pick): both Vantas redrawn at 0.93 to fit the 15 m roof deck (were 16.0 and 15.5 m).
	check(is_equal_approx(Airfield.size_m(vb), 14.9) and is_equal_approx(Airfield.size_m(va), 14.3), "Vanta sizes as drawn (0.93)")
	var bh := _pad(w, "b_helipad", 1, Vector2i(40, 40))
	var bf := _pad(w, "b_forward_helipad", 1, Vector2i(52, 40))
	var fa := _pad(w, "a_g71_farp", 0, Vector2i(20, 20))
	var ah := _pad(w, "a_helipad", 0, Vector2i(30, 20))
	check(not Airfield.pad_fits(w, bh, vb), "Vanta B does not fit the 12 m Human B Helipad")
	check(not Airfield.pad_fits(w, bf, vb), "Vanta B does not fit the 12 m Human B Forward Helipad")
	check(Airfield.pad_fits(w, fa, va), "Vanta A fits the 16 m FARP")
	check(not Airfield.pad_fits(w, ah, va), "Vanta A does not fit the 8 m Human A Helipad")
	var bd := Content.unit("b_vtol_dropship")
	check_eq(String(bd.get("faction", "")), "human_b", "the VTOL Dropship that reaches Human B pads is Human B's own")
	check(Airfield.pad_fits(w, bh, bd) and Airfield.pad_fits(w, bf, bd), "the 6.7 m Human B dropship fits both 12 m Human B pads")
	check(not Airfield.pad_fits(w, ah, Content.unit("a_vtol_dropship")), "Human A dropship still never takes a 2 x 2 helipad")
	check(Airfield.pad_fits(w, bh, Content.unit("b_heavy_lift")), "helicopters are untouched by pad_fits")
	# a Vanta B set down right beside a Human B Helipad (inside its service radius) stays on the ground, not on the pad
	var v := _spawn_air(w, "cn_vanta_b", 1, Vector2(w.entities[bh].pos) + Vector2(3.0, 0.0))
	var e: Dictionary = w.entities[v]
	e.pos = Vector2(w.cell_of(Vector2(w.entities[bh].pos) + Vector2(3.0, 0.0))) + Vector2(0.5, 0.5)
	Air._land_here(w, e, Air._ensure(w, e))
	check(bool(e.get("air_landed", false)), "Vanta landed")
	check(int(e.get("air_at", -1)) != bh and _landed_on(w, bh).is_empty(), "the Vanta is not parked on the 12 m helipad")
	check(Air._free_pad_room(w, e).is_empty() and Airfield.free_pad_near(w, 1, Vector2(e.pos), vb).is_empty(),
		"no Human B helipad is offered to the Vanta as a pad")
	# the Human B dropship at the same spot does take the pad
	var dsp := _spawn_air(w, "b_vtol_dropship", 1, Vector2(w.entities[bf].pos) + Vector2(3.0, 0.0))
	var de: Dictionary = w.entities[dsp]
	de.pos = Vector2(w.cell_of(Vector2(w.entities[bf].pos) + Vector2(3.0, 0.0))) + Vector2(0.5, 0.5)
	Air._land_here(w, de, Air._ensure(w, de))
	check_eq(int(de.get("air_at", -1)), bf, "the Human B dropship parks on the Forward Helipad")
	check(Vector2(de.pos).distance_to(Vector2(w.entities[bf].pos)) <= 0.05, "centred on it")


## air12b: every helicopter and VTOL that has a home is made at its producer by the real production path and stands at
## its home, then the player's return order from 14 tiles out brings it back there. Home: a helicopter's own pad (centred
## on it); a hangar craft's hangar or the field that owns it (the Overlord, 19.6 m, at its 8 m airfield as before AIR12;
## the dropships and Machine bay craft the same way); a Vanta's barracks roof deck (15 x 7 m) on the CN facility.
## Craft with no home system (Counter-Ghost, Shadow Coalition, the CN stealth dropship: test_airfix71) are listed apart.
func test_air12_every_craft_lands_at_its_own_home() -> void:
	const Pf = preload("res://tools/airfix71_probe.gd")
	Pf._g7()
	var units: Dictionary = Content.table("units")
	var blds: Dictionary = Content.table("buildings")
	var ids: Array = units.keys()
	ids.sort()
	var done := []
	for uid in ids:
		var d: Dictionary = units[uid]
		if not ["heli", "vtol"].has(String(d.get("aircraft", ""))):
			continue
		if String(d.get("hangar", "")) == "" and not bool(d.get("cn_vanta", false)):
			continue
		var prod := ""
		var bids: Array = blds.keys()
		bids.sort()
		for bid in bids:
			if (blds[bid].get("produces", []) as Array).has(uid):
				prod = String(bid)
				break
		if prod == "":
			continue
		_home_case(String(uid), d, prod)
		done.append(uid)
	for must in ["a_attack_heli", "b_gunship", "b_heavy_lift", "a_overlord", "a_vtol_dropship", "b_vtol_dropship", "cn_vanta_a", "cn_vanta_b", "m_harrier"]:
		check(done.has(must), "%s is among the craft checked" % must)


## Cleared grass square (the airfix71 probe's), side 0 of faction fac.
func _home_world(fac: String) -> Array:
	var other := "human_b" if fac != "human_b" else "human_a"
	var w := make_world({"seed": 7, "victory": "endless", "sides": [
		{"faction": fac, "stage": 10, "credits": 200000, "ai": false, "name": "A", "team": 0},
		{"faction": other, "stage": 10, "credits": 50000, "ai": false, "name": "B", "team": 1}]})
	w.ai_state = {}
	var mw := int(w.map.w)
	var n := mini(84, mini(mw, int(w.map.h)) - 2)
	var o := Vector2i(mw / 2 - n / 2, int(w.map.h) / 2 - n / 2)
	var r := Rect2i(o, Vector2i(n, n))
	var t: PackedByteArray = w.map.terrain
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			t[y * mw + x] = Terrain.GRASS
	w.map.terrain = t
	for id in w.entities.keys():
		if r.has_point(w.cell_of(w.entities[id].pos)) and w.entities[id].kind != "building":
			w.entities.erase(id)
	w.cache.clear()
	SimWorld.Movement.rebuild_nav(w)
	for k in ["salvage", "ore", "fuel", "ammo"]:
		w.factions[0].stock[k] = 200000
	return [w, o]


## e stands at its home: on its Pads71 home (the Vanta's roof deck rect), or landed at its home building / the field
## whose hangar is its home (a pad craft centred on its pad).
func _at_home(w: SimWorld, e: Dictionary) -> bool:
	if not bool(e.get("air_landed", false)):
		return false
	var V7 = preload("res://sim/systems/vanta7.gd")
	if bool(Air.adef(e).get("cn_vanta", false)):
		var rp: Dictionary = V7.pad_of(w, int(V7.rec(w, int(e.id)).get("fac", 0)))
		return not rp.is_empty() and (rp.rect as Rect2).has_point(Vector2(e.pos))
	var at := int(e.get("air_at", -1))
	if at < 0 or not Air._own_field(w, e, at):
		return false
	if at == int(e.get("air_home", -1)) and String(Airfield.field(w, at).get("kind", "")) in ["helipad", "farp"]:
		return Vector2(e.pos).distance_to(Vector2(w.entities[at].pos)) <= 0.05
	return true


func _home_case(uid: String, d: Dictionary, prod: String) -> void:
	var CnF = preload("res://sim/systems/cn_facility.gd")
	var s := _home_world(String(d.get("faction", "human_a")))
	var w: SimWorld = s[0]
	var o: Vector2i = s[1]
	var pid := -1
	if bool(d.get("cn_vanta", false)):
		var off: Array = CnF.conf().core_offset
		var fdef := "a_cn_facility" if String(d.faction) == "human_a" else "b_cn_facility"
		w.spawn_building(fdef, 0, o + Vector2i(2, 2) + Vector2i(int(off[0]), int(off[1])), true)
		w.run_ticks(CnF.DISCOVER_EVERY + 1)
		var fs: Array = CnF.facilities(w, 0)
		if not check(not fs.is_empty(), "%s: CN facility raised" % uid):
			return
		pid = int(CnF.fac(w, int(fs[0])).get("bar", -1))
	else:
		pid = w.spawn_building(prod, 0, o + Vector2i(30, 30), true)
		w.run_ticks(2)
		var hc := String(d.get("hangar", ""))
		var fr := Airfield.field(w, pid)
		if hc != "pad" and Airfield.HANGAR_FIELDS.has(String(fr.get("kind", ""))):
			var pb: Dictionary = w.entities[pid]
			w.spawn_building(Airfield._hangar_def(pb, "light" if hc == "bay" else hc), 0, Airfield._hangar_cell(w, pb, 2), true)
			w.run_ticks(2)
	var b: Dictionary = w.entities[pid]
	w.factions[0].pop_cap = 999
	b.queue.append({"item": uid, "progress": 0.999999, "paid": {}})   # finishes on the next tick: the real completion path
	var id := -1
	for i in 30:
		w.step()
		for ev in w.events:
			if String(ev.type) == "ProductionCompleted" and int(ev.building_id) == pid:
				id = int((ev.unit_ids as Array)[0])
		if id >= 0:
			break
	if not check(id >= 0, "%s: made at %s" % [uid, prod]):
		return
	w.run_ticks(3)
	var e: Dictionary = w.entities[id]
	check(_at_home(w, e), "%s: built at %s, it stands at its home (air_at %d, home %d)" % [uid, prod, int(e.get("air_at", -1)), int(e.get("air_home", -1))])
	# the player's return order, as tools/airfix71_probe.gd "manual"
	var f: Dictionary = Air._ensure(w, e)
	Air._lift(w, e, f)
	e.pos = Vector2(clampf(e.pos.x + 14.0, 2.0, float(w.map.w) - 3.0), clampf(e.pos.y - 10.0, 2.0, float(w.map.h) - 3.0))
	SimWorld.Movement.stop_path(e)
	e.order = {"type": "idle"}
	if bool(d.get("cn_vanta", false)):
		w.submit({"type": "vanta_rtb", "unit_ids": [id], "issuer": 0})
	elif String(d.aircraft) == "heli" and w.entities.has(int(e.get("air_home", -1))):
		w.submit({"type": "rebase", "unit_ids": [id], "building_id": int(e.air_home), "issuer": 0})
	else:
		Air._go_home(w, e, f)
	var home := false
	for i in 900:
		w.step()
		if not w.entities.has(id):
			break
		if bool(e.get("air_landed", false)):
			w.run_ticks(5)
			home = _at_home(w, e)
			break
	check(home, "%s (%.1f m): back at its own home after the return order (landed %s, air_at %d, home %d)" % [uid,
		Airfield.size_m_of(uid), str(bool(e.get("air_landed", false))), int(e.get("air_at", -1)), int(e.get("air_home", -1))])
