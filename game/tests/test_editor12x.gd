extends "res://tests/test_base.gd"
## G12 close-out ed12x (docs/g12/close12/ed12x.md): the map editor's small "tester" extras.
## Players tab: timber in the start stock, credits up to 1,000,000, an "Unlimited" box per player (side cfg
## unlimited: SimWorld.can_afford / spend never run short). Test Play boxes: "Instant build" (cfg instant_build,
## Construction) and "Reveal map" (cfg reveal_map, a whole-map trigger reveal). Units tab: "Free placement"
## (entity "free": true, MapIO.validate skips its ground and overlap rules). With every box off nothing changes.

const M = preload("res://presentation/editor/ed2_model.gd")
const S = preload("res://presentation/editor/ed2_scenario.gd")
const MapIO = preload("res://sim/map_io.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Terrain = preload("res://sim/terrain.gd")
const DIR := "user://test_ed12x"


func _editor():
	var ed = load("res://presentation/editor/editor_scene.gd").new()
	ed._ready()
	return ed


func _match(unlimited: bool, land: bool, instant: bool) -> SimWorld:
	var c := SimWorld.default_config()
	c.seed = 3
	c.sides[0].faction = "human_a"
	c.sides[0].ai = false
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	if unlimited:
		c.sides[0].unlimited = true
	if land:
		c.land = true
	if instant:
		c.instant_build = true
	return SimWorld.new_match(c)


func _defs(fac: String) -> Array:
	var out: Array = []
	for id in Content.ids("buildings"):
		var d := Content.building(String(id))
		if String(d.get("faction", "")) == fac and Content.available(d, 8):
			out.append(String(id))
	out.sort()
	return out


func _engineers(w: SimWorld, fid: int) -> Array:
	var ids: Array = []
	for u in w.units_of(fid):
		if bool(Content.unit(String(u.def)).get("can_build", false)):
			ids.append(int(u.id))
	return ids


## First legal origin for def near the side's spawn (ring order), or (-1, -1).
func _site(w: SimWorld, fid: int, def: String) -> Vector2i:
	var sp: Vector2i = w.factions[fid].spawn
	for r in range(5, 26):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var o := sp + Vector2i(dx, dy)
				if Construction.placement_error(w, fid, def, o) == "":
					return o
	return Vector2i(-1, -1)


func _balances_ok(w: SimWorld, fid: int, floor_v: int) -> bool:
	for k in SimWorld.LEDGER_KEYS:
		var have := int(w.factions[fid].credits) if k == "credits" else int(w.factions[fid].stock.get(k, 0))
		if have < floor_v:
			return false
	return true


func test_unlimited_never_short_in_a_long_build_spree() -> void:
	var w := _match(true, true, false)
	check(w != null, "match with an unlimited side and land use on")
	if w == null:
		return
	var F := SimWorld.UNLIMITED_FLOOR
	check(bool(w.factions[0].get("unlimited", false)), "side 0 carries the unlimited key")
	check(not w.factions[1].has("unlimited"), "side 1 does not")
	check(_balances_ok(w, 0, F), "side 0 starts with at least %d of every ledger key" % F)
	# 1) the ledger: every building cost (timber included, land use is on) 400 times over
	var defs := _defs("human_a")
	check(defs.size() >= 8, "human_a has buildings to buy (%d)" % defs.size())
	var timber_seen := 0
	var fails := 0
	var low := 1 << 40
	for n in 400:
		var def: String = defs[n % defs.size()]
		var cost: Dictionary = w.cost_of(0, def)
		if int(cost.get("timber", 0)) > 0:
			timber_seen += 1
		if w.can_afford(0, cost) != "" or not w.spend(0, cost, "test:" + def):
			fails += 1
		for k in SimWorld.LEDGER_KEYS:
			low = mini(low, int(w.factions[0].credits) if k == "credits" else int(w.factions[0].stock.get(k, 0)))
	check_eq(fails, 0, "400 purchases: never refused")
	check(timber_seen > 0, "the costs included timber (%d of 400)" % timber_seen)
	check(low >= F, "no ledger key ever fell below %d (lowest %d)" % [F, low])
	var huge := {"credits": 9000000, "salvage": 9000000, "ore": 9000000, "fuel": 9000000, "ammo": 9000000, "rare_metals": 9000000, "timber": 9000000}
	check_eq(w.can_afford(0, huge), "", "even a cost above the floor is affordable")
	check(w.spend(0, huge, "test:huge") and _balances_ok(w, 0, F), "and paying it leaves every key full")
	# 2) the real thing: build orders through the command path, all paid for
	var eng := _engineers(w, 0)
	check(not eng.is_empty(), "side 0 has work crews")
	var started := 0
	var short := 0
	for round_i in 30:
		var def: String = defs[round_i % defs.size()]
		var o := _site(w, 0, def)
		if o.x < 0:
			continue
		w.submit({"type": "build", "issuer": 0, "def": def, "origin": o, "unit_ids": eng})
		w.run_ticks(3)
	for ev in w.event_log:
		if String(ev.type) == "ConstructionStarted" and int(ev.get("owner", -1)) == 0:
			started += 1
		if String(ev.type) == "CommandRejected" and int(ev.get("issuer", -1)) == 0 and String(ev.get("reason", "")).begins_with("Need"):
			short += 1
	check(started >= 10, "build spree: %d foundations laid" % started)
	check_eq(short, 0, "build spree: no order refused for money or materials")
	check(_balances_ok(w, 0, F), "after the spree every key is still full")
	check(int(w.factions[0].stock.get("timber", 0)) >= F, "timber too")


func test_instant_build() -> void:
	for instant in [true, false]:
		var w := _match(false, false, instant)
		check(w != null, "match (instant %s)" % str(instant))
		if w == null:
			return
		var eng := _engineers(w, 0)
		var def := ""
		var o := Vector2i(-1, -1)
		for d in _defs("human_a"):
			o = _site(w, 0, String(d))
			if o.x >= 0 and int(Content.building(String(d)).get("build_time", 1)) >= 5:
				def = String(d)
				break
		check(def != "", "a buildable def with a real build time")
		var r := w.submit({"type": "build", "issuer": 0, "def": def, "origin": o, "unit_ids": eng})
		check(bool(r.ok), "build order accepted")
		w.run_ticks(2)
		var b = null
		for e in w.entities.values():
			if e.kind == "building" and String(e.def) == def and Vector2i(e.cell) == o and int(e.owner) == 0:
				b = e
		check(b != null, "foundation laid (%s)" % def)
		if b == null:
			continue
		if instant:
			check(bool(b.built) and float(b.progress) == 1.0, "Instant build: %s is complete at once" % def)
			check_eq(float(b.hp), float(b.max_hp), "Instant build: full health")
			var done := false
			for ev in w.event_log:
				if String(ev.type) == "ConstructionCompleted" and int(ev.building_id) == int(b.id):
					done = true
			check(done, "Instant build: ConstructionCompleted emitted")
		else:
			check(not bool(b.built) and float(b.progress) < 1.0, "options off: %s still under construction (%.3f)" % [def, float(b.progress)])
	# a foundation placed unbuilt (editor "Built" off) finishes on the first touch
	var w2 := _match(false, false, true)
	var eng2 := _engineers(w2, 0)
	var d2 := ""
	var o2 := Vector2i(-1, -1)
	for d in _defs("human_a"):
		o2 = _site(w2, 0, String(d))
		if o2.x >= 0:
			d2 = String(d)
			break
	var bid := w2.spawn_building(d2, 0, o2, false)
	w2.submit({"type": "assist_build", "issuer": 0, "target_id": bid, "unit_ids": eng2})
	w2.run_ticks(600)
	check(bool(w2.entities[bid].built), "Instant build: an unbuilt foundation finishes when a crew reaches it")


func _pick_foot(fac: String) -> String:
	for id in M.palette(fac).units:
		if M.cargo_class(String(id)) == "foot":
			return String(id)
	return ""


func test_free_placement_saved_and_reloaded() -> void:
	var ed = _editor()
	var mw := int(ed.doc.map.w)
	var mh := int(ed.doc.map.h)
	# a small pond in the middle of the map
	var t: PackedByteArray = ed.doc.map.terrain
	var pond := Vector2i(mw / 2, mh / 2)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			t[(pond.y + dy) * mw + pond.x + dx] = Terrain.WATER
	ed.doc.map.terrain = t
	ed.select_tab("units")
	var ut = ed.tab_panel("units")
	ut.set_player(0)
	ut.fac_filter = 0
	ut.fill_palette()
	var fac := String(ed.doc.scenario.players[0].faction)
	var foot := _pick_foot(fac)
	var bdef := ""
	for id in M.palette(fac).buildings:
		if not ut.is_field("building", String(id)) and int(Content.building(String(id)).get("size", 1)) <= 3:
			bdef = String(id)
			break
	check(foot != "" and bdef != "", "a foot unit and a small building to place (%s, %s)" % [foot, bdef])
	ut.set_mode("place")
	ut.pick(foot)
	var n0: int = ut.ents().size()
	check_eq(ut.place_at(pond), 0, "Free placement off: a soldier cannot stand in water")
	check_eq(ut.free_place, false, "the box starts off")
	ut.free_place = true
	ut._edit("Place", func(): ut.place_at(pond))
	ut.pick(bdef)
	ut._edit("Place", func(): ut.place_at(pond - Vector2i(1, 1)))   # on the water, over the soldier
	var ents: Array = ut.ents()
	check_eq(ents.size(), n0 + 2, "Free placement on: soldier and building placed on water, overlapping")
	var placed := ents.slice(n0)
	for e in placed:
		check(bool(e.get("free", false)), "%s carries free: true" % String(e.def))
	# validate, save, read back
	var issues: Array = MapIO.validate(ed.doc.map_for_save(), ed.doc.scenario_for_save())
	issues.append_array(S.extra_issues(ed.doc.map_for_save(), ed.doc.scenario_for_save()))
	check_eq(issues, [], "the map with free placements validates with 0 issues")
	var bare: Dictionary = ed.doc.scenario_for_save()
	for e in bare.entities:
		e.erase("free")
	var bare_issues: Array = MapIO.validate(ed.doc.map_for_save(), bare)
	check(bare_issues.any(func(i): return String(i.code) == "illegal_placement"), "without the free key the same spots are refused")
	DirAccess.make_dir_recursive_absolute(DIR)
	var path := DIR.path_join("ed12x_free.rtsmap")
	check_eq(ed.save_to(path), "", "saved")
	ed.free()
	var r: Dictionary = MapIO.read(path)
	check(not r.has("error"), "read back")
	var back: Array = r.scenario.entities
	var found := 0
	for e in back:
		if bool(e.get("free", false)):
			found += 1
			check_eq(M.ent_cell(e), pond if String(e.def) == foot else pond - Vector2i(1, 1), "%s kept its cell" % String(e.def))
	check_eq(found, 2, "both free entities round-trip")
	check_eq(MapIO.validate(r.map, r.scenario), [], "the reloaded map validates")
	# play it: the soldier stands in the pond, the building sits on the water
	var cfg := S.test_play_cfg(path, 1)
	check(not cfg.has("error"), "Test Play cfg from the file: %s" % str(cfg.get("error", "")))
	if cfg.has("error"):
		return
	var w := SimWorld.new_match(cfg)
	check(w != null, "the match starts")
	if w == null:
		return
	w.run_ticks(30)
	var u_ok := false
	var b_ok := false
	for e in w.entities.values():
		if int(e.get("owner", -1)) != 0:
			continue
		if e.kind == "unit" and String(e.def) == foot and w.cell_of(e.pos) == pond:
			u_ok = true
		if e.kind == "building" and String(e.def) == bdef and Vector2i(e.cell) == pond - Vector2i(1, 1):
			b_ok = true
	check(u_ok, "the soldier is in the match where it was put (in the water)")
	check(b_ok, "the building is in the match where it was put (on the water)")


func test_players_tab_and_test_play_boxes() -> void:
	var ed = _editor()
	ed.select_tab("players")
	var pt = ed.tab_panel("players")
	check(pt.STOCK_KEYS.has("timber"), "timber is a start stock key")
	var r0: Dictionary = pt.rows[0]
	check_eq(int((r0.credits as SpinBox).max_value), 1000000, "credits go up to 1,000,000")
	check(r0.has("unl") and (r0.unl as CheckBox).text == "Unlimited" and (r0.unl as CheckBox).tooltip_text != "", "Unlimited box with a tooltip")
	check(not ed.doc.scenario.players[0].has("unlimited"), "off: no unlimited key")
	(r0.credits as SpinBox).value = 1000000
	(r0.stock["timber"] as SpinBox).value = 300
	(r0.unl as CheckBox).button_pressed = true
	var p0: Dictionary = ed.doc.scenario.players[0]
	check_eq(int(p0.credits), 1000000, "credits 1,000,000 stored")
	check_eq(int(p0.stock.get("timber", 0)), 300, "timber start stock stored")
	check(bool(p0.get("unlimited", false)), "Unlimited stored on the player")
	(r0.unl as CheckBox).button_pressed = false
	check(not ed.doc.scenario.players[0].has("unlimited"), "Unlimited off removes the key")
	(r0.unl as CheckBox).button_pressed = true
	# the Test Play boxes sit by the Test Play button and feed the cfg
	var ib = ed.find_child("EdTestInstantBuild", true, false)
	var rm = ed.find_child("EdTestRevealMap", true, false)
	check(ib is CheckBox and rm is CheckBox, "Instant build and Reveal map boxes in the top bar")
	var got: Array = []
	ed.test_play_requested.connect(func(c: Dictionary): got.append(c))
	check_eq(S.run_test_play(ed, 5), "", "Test Play with every box off")
	if ib is CheckBox:
		(ib as CheckBox).button_pressed = true
		(rm as CheckBox).button_pressed = true
	check_eq(S.run_test_play(ed, 5), "", "Test Play with both boxes on")
	check_eq(got.size(), 2, "two Test Play requests")
	if got.size() < 2:
		ed.free()
		return
	var off: Dictionary = got[0]
	var on: Dictionary = got[1]
	check(not off.has("instant_build") and not off.has("reveal_map"), "boxes off: no option keys in the cfg")
	check(bool(on.get("instant_build", false)) and bool(on.get("reveal_map", false)), "boxes on: instant_build and reveal_map in the cfg")
	check(bool(on.sides[0].get("unlimited", false)) and not on.sides[1].has("unlimited"), "the Unlimited player reaches the side cfg")
	check_eq(int(on.sides[0].stock.get("timber", 0)), 300, "timber start stock reaches the side cfg")
	ed.free()
	var w := SimWorld.new_match(on)
	check(w != null, "the match starts")
	if w == null:
		return
	check(bool(w.factions[0].get("unlimited", false)) and int(w.factions[0].stock.get("timber", 0)) >= SimWorld.UNLIMITED_FLOOR, "unlimited side starts full (timber too)")
	w.run_ticks(8)
	var vis: PackedByteArray = w.fog[0].visible
	check(vis.count(0) == 0, "Reveal map: the human side sees every cell")
	var w_off := SimWorld.new_match(off)
	w_off.run_ticks(8)
	check((w_off.fog[0].visible as PackedByteArray).count(0) > 0, "boxes off: fog as before")
	check((w_off.sys_state.triggers.reveals as Array).is_empty(), "boxes off: no reveal")


func test_options_off_nothing_changes() -> void:
	# a plain match: no option keys anywhere, spending deducts as before
	var w := _match(false, false, false)
	for fid in w.factions:
		check(not w.factions[fid].has("unlimited"), "side %d: no unlimited key" % fid)
	var cr := int(w.factions[0].credits)
	check(w.spend(0, {"credits": 100}, "test"), "spend")
	check_eq(int(w.factions[0].credits), cr - 100, "spend deducts as before")
	check(w.can_afford(0, {"credits": cr * 10}) != "", "can_afford refuses as before")
	check(not w.cfg.has("instant_build") and not w.cfg.has("reveal_map"), "no option keys in a plain cfg")
	# a plain editor map saves without free / unlimited keys
	var ed = _editor()
	var enc: Dictionary = MapIO.encode(ed.doc.map_for_save(), ed.doc.scenario_for_save())
	var txt := JSON.stringify(enc)
	check(not txt.contains("\"free\"") and not txt.contains("\"unlimited\""), "a plain map file has no free / unlimited keys")
	ed.free()
