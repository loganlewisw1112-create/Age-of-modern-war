extends "res://tests/test_base.gd"
## G13 slice 2 FLR-03 s1-s5 (U3-37): the full Storage floor's effects (s2-contracts D4, D9; plan section 10 Q6, Q7, Q11,
## Q12, Q15) and its hall's blocked cells (ART2 manifest, art2.blockers).

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const FT = preload("res://sim/systems/floor_types13.gd")


# ---------------------------------------------------------------- helpers
func _entrance(w: SimWorld, fid := 0) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
				Understrike.setup_practice(w, e)
				return e
	return {}


## A finished Storage on B3; full = the upgrade is done (room.full13).
func _storage(w: SimWorld, e: Dictionary, full: bool) -> Dictionary:
	var floor: Dictionary = e.understrike_floors[2]
	floor.room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	if full:
		floor.room.full13 = "storage"
	return floor


func _on_world() -> SimWorld:
	return make_world({"network13": true})


func _led(w: SimWorld, fid: int, key: String) -> int:
	return int(w.factions[fid].stock.get(key, 0))


func _stock(w: SimWorld, e: Dictionary, key: String) -> int:
	return Stock13.stock_of(w, e, key)


## A full (or small) Storage with ore and rare metals in it, raided by side 1 as `raider`.
func _raid_world(raider: String, full := true) -> Array:
	var w := _on_world()
	var e := _entrance(w)
	if e.is_empty():
		return []
	var floor := _storage(w, e, full)
	w.factions[1].faction_def = raider
	for k in ["salvage", "ore", "rare_metals"]:
		w.factions[0].stock[k] = 100
		w.factions[1].stock[k] = 0
	Stock13.put(w, e, "ore", 60)
	Stock13.put(w, e, "rare_metals", 50)
	floor.occupied_by = 1
	return [w, e, floor]


## Advances the clock to `t` without running the rest of the sim and runs FullFloor13's tick there.
func _tick_at(w: SimWorld, t: int) -> void:
	w.tick = t
	FullFloor13.tick(w)


# ---------------------------------------------------------------- s1 capacity (D4, Q6)
func test_full_storage_holds_four_times() -> void:
	var w := _on_world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var floor := _storage(w, e, false)
	var small := Stock13.capacity(w, e, "ore")
	check_eq(small, 400, "small Storage 400 a key (Q6)")
	floor.room.full13 = "storage"
	check_eq(Stock13.capacity(w, e, "ore"), 4 * small, "full Storage four times (s1)")
	check_eq(Stock13.capacity(w, e, "ore"), 1600, "1600 a key (Q6)")
	w.factions[0].stock.ore = 2000
	check_eq(Stock13.put(w, e, "ore", 2000), 1600, "puts up to the full capacity")
	floor.room.off13 = true
	check_eq(Stock13.capacity(w, e, "ore"), 0, "a switched-off full Storage takes nothing new")


# ---------------------------------------------------------------- s2 staged load (D9, Q7)
func test_staged_load_is_100_ticks_against_picking() -> void:
	var w := _on_world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var floor := _storage(w, e, false)
	var full_load := 18 * 25
	check_eq(Stock13.load_ticks(w, e, full_load), 18 * 20, "small Storage: picking, 20 ticks a pallet")
	check_eq(Stock13.load_ticks(w, e, 30), 2 * 20, "two pallets picked")
	check(not Stock13.staged(w, e), "a small Storage does not stage")
	floor.room.full13 = "storage"
	check(Stock13.staged(w, e), "a finished full Storage stages the next load (s2)")
	check_eq(Stock13.load_ticks(w, e, full_load), 100, "staged: 100 ticks for a whole load")
	check_eq(Stock13.load_ticks(w, e, 30), 100, "staged: 100 ticks whatever the size")
	check_eq(Stock13.load_ticks(w, e, 0), 0, "nothing to load: no wait")
	floor.room.off13 = true
	check_eq(Stock13.load_ticks(w, e, full_load), 18 * 20, "switched off: picking again")
	floor.room.erase("off13")
	floor.occupied_by = 1
	check_eq(Stock13.load_ticks(w, e, full_load), 18 * 20, "a held floor stages nothing")


# ---------------------------------------------------------------- s3 salvage from digging (D9, Q11)
func test_digging_recovers_24_per_depth_and_rare_metals_with_a_full_storage() -> void:
	for full in [false, true]:
		var w := _on_world()
		var e := _entrance(w)
		if not check(not e.is_empty(), "a bunker site"):
			return
		_storage(w, e, full)
		for depth in [2, 6]:
			var salvage := _led(w, 0, "salvage")
			var rare := _led(w, 0, "rare_metals")
			var here := _stock(w, e, "salvage")
			var here_rare := _stock(w, e, "rare_metals")
			FullFloor13.on_floor_dug(w, e, depth)
			var want: int = (24 if full else 12) * depth
			var want_rare: int = maxi(1, depth / 3) if full else 0
			check_eq(_led(w, 0, "salvage") - salvage, want, "salvage %d x depth %d (full=%s)" % [want / depth, depth, full])
			check_eq(_led(w, 0, "rare_metals") - rare, want_rare, "rare metals max(1, depth / 3) (full=%s, depth %d)" % [full, depth])
			check_eq(_stock(w, e, "salvage") - here, want, "the salvage goes into this bunker's Storage")
			check_eq(_stock(w, e, "rare_metals") - here_rare, want_rare, "the rare metals too")
		check_eq(Stock13.check(w), [] as Array[String], "invariant L")


func test_digging_without_storage_recovers_nothing() -> void:
	var w := _on_world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var before := (w.factions[0].stock as Dictionary).duplicate()
	FullFloor13.on_floor_dug(w, e, 4)
	check_eq(w.factions[0].stock, before, "no Storage online: no recovery (G12)")


# ---------------------------------------------------------------- s5 no spoil key (decision 5)
func test_no_spoil_or_aggregate_key() -> void:
	check_eq(Stock13.KEYS, ["salvage", "ore", "fuel", "ammo", "rare_metals", "timber", "food"], "KEYS unchanged (s5)")
	var w := _on_world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	_storage(w, e, true)
	FullFloor13.on_floor_dug(w, e, 9)
	w.run_ticks(5)
	var rec: Dictionary = w.sys_state.network13.bunkers[int(e.id)]
	for k in ["spoil", "aggregate"]:
		check(not w.factions[0].stock.has(k), "no %s in the ledger" % k)
		check(not rec.get("stock", {}).has(k), "no %s in located stock" % k)


# ---------------------------------------------------------------- s4 raids: open store, cage, lock, Machine (D9, Q12, Q15)
func test_raiders_loot_the_open_store_first_and_the_cage_after_the_hold() -> void:
	var r := _raid_world("human_b")
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	var floor: Dictionary = r[2]
	var t0 := w.tick
	Stock13.loot(w, e, floor)
	check_eq(_led(w, 1, "ore"), Stock13.LOOT_CAP, "the open store: ore up to the cap")
	check_eq(_led(w, 1, "rare_metals"), 0, "the cage is not opened at once")
	check_eq([_led(w, 0, "rare_metals"), _stock(w, e, "rare_metals")], [100, 50], "rare metals still the owner's")
	check(floor.has("cage13"), "the cage hold starts")
	_tick_at(w, t0 + Stock13.CAGE_HOLD_TICKS - 1)
	check_eq(_led(w, 1, "rare_metals"), 0, "599 ticks held: the cage holds")
	_tick_at(w, t0 + Stock13.CAGE_HOLD_TICKS)
	check_eq(_led(w, 1, "rare_metals"), Stock13.LOOT_CAP, "600 ticks held: the cage is looted (Q12)")
	check_eq([_led(w, 0, "rare_metals"), _stock(w, e, "rare_metals")], [100 - Stock13.LOOT_CAP, 50 - Stock13.LOOT_CAP], "ledger and located stock lowered together")
	check(not floor.has("cage13"), "the cage is looted once")
	_tick_at(w, t0 + 3 * Stock13.CAGE_HOLD_TICKS)
	check_eq(_led(w, 1, "rare_metals"), Stock13.LOOT_CAP, "never twice")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L")


func test_cage_kept_when_the_floor_is_retaken_in_time() -> void:
	var r := _raid_world("human_b")
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	var t0 := w.tick
	Stock13.loot(w, r[1], r[2])
	_tick_at(w, t0 + 300)
	r[2].erase("occupied_by")
	_tick_at(w, t0 + 301)
	check(not r[2].has("cage13"), "retaken: the hold ends")
	_tick_at(w, t0 + Stock13.CAGE_HOLD_TICKS + 10)
	check_eq([_led(w, 1, "rare_metals"), _led(w, 0, "rare_metals")], [0, 100], "the cage was never opened")


func test_locked_full_storage_is_not_looted() -> void:
	var r := _raid_world("human_b")
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	r[2].lockdown = true
	var t0 := w.tick
	Stock13.loot(w, r[1], r[2])
	_tick_at(w, t0 + Stock13.CAGE_HOLD_TICKS + 1)
	check_eq([_led(w, 1, "ore"), _led(w, 1, "rare_metals")], [0, 0], "a sealed store gives nothing")
	check_eq([_stock(w, r[1], "ore"), _stock(w, r[1], "rare_metals")], [60, 50], "located stock untouched")
	check(not r[2].has("cage13"), "no cage hold on a sealed floor")


func test_the_machine_destroys_the_store_and_the_cage() -> void:
	var r := _raid_world("machine")
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	var t0 := w.tick
	Stock13.loot(w, r[1], r[2])
	_tick_at(w, t0 + Stock13.CAGE_HOLD_TICKS)
	check_eq([_led(w, 1, "ore"), _led(w, 1, "rare_metals")], [0, 0], "the Machine never loots (Q15)")
	check_eq([_led(w, 0, "ore"), _led(w, 0, "rare_metals")], [100 - Stock13.LOOT_CAP, 100 - Stock13.LOOT_CAP], "it destroys")
	var lost := w.events.filter(func(ev): return String(ev.type) == "Network13StockLost" and String(ev.get("cause", "")) == "destroyed")
	check_eq(lost.map(func(ev): return String(ev.key)), ["salvage", "ore", "rare_metals"], "one StockLost a key: the store (salvage, ore), then the cage")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L")


func test_small_storage_has_no_cage() -> void:
	var r := _raid_world("human_b", false)
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	Stock13.loot(w, r[1], r[2])
	check(not r[2].has("cage13"), "no cage on a small Storage")
	check_eq(_led(w, 1, "rare_metals"), Stock13.LOOT_CAP, "a small Storage loses rare metals with the rest (WP6 rule kept)")


# ---------------------------------------------------------------- blocked cells of the full Storage hall (art2.blockers)
func _manifest_cells(type: String) -> Array:
	var js = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_floor_%s/manifest.json" % type))
	var out: Array = []
	for c in js.blocked:
		out.append(Vector2i(int(c[0]), int(c[1])))
	return out


## The cells from the approved layout JSON, by the manifest's rule (blocked_rule).
func _layout_cells(type: String) -> Array:
	var js = JSON.parse_string(FileAccess.get_file_as_string("res://docs/g13/%s/layout_%s_v1.json" % [type, type]))
	var cells := {}
	for it in js.items:
		if String(it.level) != "hall" or not ["line", "store", "shop", "cell", "plant", "room"].has(String(it.kind)):
			continue
		for y in range(int(floor(float(it.y[0]) / 4.0)), int(ceil(float(it.y[1]) / 4.0))):
			for x in range(int(floor(float(it.x[0]) / 4.0)), int(ceil(float(it.x[1]) / 4.0))):
				cells[Vector2i(x, y)] = true
	var out: Array = cells.keys()
	out.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	return out


func test_storage_blocked_cells_equal_the_manifest_and_the_layout() -> void:
	check_eq(FT.blocked_cells("storage"), _manifest_cells("storage"), "FloorTypes13 storage cells = ART2 manifest blocked")
	check_eq(FT.blocked_cells("storage"), _layout_cells("storage"), "= layout_storage_v1.json hall items")
	check_eq(FT.blocked_cells("storage").size(), 152, "152 cells")


func test_full_storage_floor_uses_its_own_blocked_cells() -> void:
	var w := _on_world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var floor := _storage(w, e, false)
	var blocked: Dictionary = Floor11._blocked_cells(floor)
	check(blocked.has(Vector2i(8, 8)) and not blocked.has(Vector2i(10, 2)), "small Storage: the G12 BLOCKERS")
	floor.room.full13 = "storage"
	blocked = Floor11._blocked_cells(floor)
	var aisle: Array = FT.stair_aisle("storage")   # A48c: the stair aisle is subtracted in _blocked_cells (one source of blocking)
	for c in FT.blocked_cells("storage"):
		if blocked.has(c) == aisle.has(c):
			check(false, "full Storage cell %s: blocked = manifest minus the stair aisle" % str(c))
			return
	for c in [Vector2i(12, 8), Vector2i(12, 9), Vector2i(10, 5), Vector2i(15, 5)]:   # shipment staging (dock) and the main aisle stay open
		check(Floor11.walkable(floor, c), "open: %s" % str(c))
	check(not blocked.has(Vector2i(13, 8)) and not blocked.has(Vector2i(10, 8)), "no G12 prop left behind (art2: sim-only cells)")
