extends "res://tests/test_base.gd"
## G12 slice 10 (Phase III): tactical AI layer for computer sides (sim/ai/tactical12.gd, config `tactical_ai`).

const Tac = preload("res://sim/ai/tactical12.gd")
const L = preload("res://sim/systems/land12.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_tactical12.sav"
const T := 20


func _match(extra := {}) -> SimWorld:
	var c := SimWorld.default_config()
	c.tactical_ai = true
	for k in extra:
		c[k] = extra[k]
	return SimWorld.new_match(c)


func _events(w: SimWorld, type: String) -> Array:
	var out: Array = []
	for ev in w.event_log:
		if String(ev.type) == type:
			out.append(ev)
	return out


func test_off_keeps_nothing() -> void:
	var w := SimWorld.new_match(SimWorld.default_config())
	for i in 40:
		w.step()
	check(not w.sys_state.has("tac12"), "no state without tactical_ai: true")
	check(Tac.stats(w, 1).is_empty(), "no stats")
	var c := SimWorld.default_config()
	c.tactical_ai = 1
	check(SimWorld.validate_config(c).contains("tactical_ai"), "a value that is not true or false is a config error")


func test_only_computer_sides_are_touched() -> void:
	var w := _match()
	var mine := w.spawn_unit("rifleman", 0, Vector2(w.factions[0].spawn) + Vector2(20, 20))
	w.entities[mine].hp = float(w.entities[mine].max_hp) * 0.1
	for i in 3 * T:
		w.step()
	check_eq(int(Tac.stats(w, 0).get("pulled_back", 0)), 0, "the player's hurt soldier is left alone")
	check_eq(String(w.entities[mine].order.type), "idle", "and keeps its order")


func test_badly_hurt_units_pull_back() -> void:
	var w := _match()
	var home := Vector2(w.factions[1].spawn)
	var mid := (home + Vector2(w.factions[0].spawn)) * 0.5
	var u := w.spawn_unit("rifleman", 1, mid)
	var fit := w.spawn_unit("rifleman", 1, mid + Vector2(1, 0))
	w.entities[u].hp = float(w.entities[u].max_hp) * 0.2
	var d0 := (w.entities[u].pos as Vector2).distance_to(home)
	for i in 2 * T:
		w.step()
	var ids: Array = []
	for ev in _events(w, "TacPullBack"):
		ids.append(int(ev.id))
	check(ids.has(u), "the hurt soldier is sent home")
	check(not ids.has(fit), "the fit one is not")
	check(int(Tac.stats(w, 1).pulled_back) >= 1, "counted")
	for i in 8 * T:
		w.step()
	if w.entities.has(u):
		check((w.entities[u].pos as Vector2).distance_to(home) < d0 - 2.0, "and it is walking back")
	check_eq(_events(w, "TacPullBack").filter(func(ev): return int(ev.id) == u).size(), 1, "the order is given once, not every second")


func test_focus_fire_on_a_hurt_enemy() -> void:
	var w := _match()
	var mid := (Vector2(w.factions[1].spawn) + Vector2(w.factions[0].spawn)) * 0.5
	var a := w.spawn_unit("rifleman", 1, mid)
	var b := w.spawn_unit("rifleman", 1, mid + Vector2(1, 0))
	var fresh := w.spawn_unit("rifleman", 0, mid + Vector2(2, 2))
	var hurt := w.spawn_unit("rifleman", 0, mid + Vector2(3, -2))
	for id in [fresh, hurt]:
		w.entities[id].max_hp = 1.0e6
	w.entities[fresh].hp = 1.0e6
	w.entities[hurt].hp = 4.0e5
	var hit := false
	for i in 4 * T:
		w.step()
		if w.tick % T == 6:
			for id in [a, b]:
				var o: Dictionary = w.entities[id].order
				if String(o.type) == "attack" and int(o.get("target_id", -1)) == hurt:
					hit = true
	check(hit, "both pick the hurt enemy, not the fresh one beside it")
	check(int(Tac.stats(w, 1).focus) >= 1, "counted")


func test_ai_sends_a_sabotage_party_when_operations_are_on() -> void:
	var w := _match({"ops": true})
	w.factions[1].credits = 5000
	var home := Vector2(w.factions[1].spawn)
	var hq0: Dictionary = w.buildings_of(0)[0]
	var plant := w.spawn_building("barracks", 0, Vector2i(hq0.cell) + Vector2i(int(hq0.size) + 3, 0), true)
	var scout := w.spawn_unit("recon", 1, (w.entities[plant].pos as Vector2) + Vector2(4, 0))
	w.entities[scout].max_hp = 1.0e6
	w.entities[scout].hp = 1.0e6
	for i in 3:
		w.spawn_unit("rifleman", 1, home + Vector2(5 + i, 6))
	for i in 6 * T:
		w.step()
		if int(Tac.stats(w, 1).get("missions", 0)) > 0:
			break
	w.step()   # the order is applied on the next tick, like a player's
	check_eq(int(Tac.stats(w, 1).get("missions", 0)), 1, "one mission is started")
	var ms: Array = SimWorld.Ops12.missions(w, 1)
	check(ms.size() == 1 and String(ms[0].kind) == "sabotage", "a sabotage job: %s" % str(ms.size()))
	var cr := int(w.factions[1].credits)
	check(cr < 5000, "and the side paid for it")
	for i in 5 * T:
		w.step()
	check_eq(int(Tac.stats(w, 1).missions), 1, "no second mission while the first runs")


func test_ai_starts_a_farm_when_land_use_is_on() -> void:
	var w := _match({"land": true})
	w.factions[1].credits = 5000
	var hq: Dictionary = w.buildings_of(1)[0]
	var depot := w.spawn_building("depot", 1, Vector2i(hq.cell) + Vector2i(0, int(hq.size) + 3), true)
	w.sys_state.land12.fert[L.region_of(w, w.entities[depot].pos)] = 0.8
	for i in 2 * T:
		w.step()
	check_eq(int(Tac.stats(w, 1).get("farms", 0)), 1, "the depot becomes a farmstead")
	check(L.is_farm(w, w.entities[depot]), "and it is that depot")
	for i in 3 * T:
		w.step()
	check_eq(int(Tac.stats(w, 1).farms), 1, "only one")


func test_save_and_determinism() -> void:
	var w := _match({"ops": true, "land": true})
	var mid := (Vector2(w.factions[1].spawn) + Vector2(w.factions[0].spawn)) * 0.5
	var u := w.spawn_unit("rifleman", 1, mid)
	w.entities[u].hp = float(w.entities[u].max_hp) * 0.2
	for i in 3 * T:
		w.step()
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	check(w2 != null and w2.sys_state.has("tac12"), "the layer's state is in the save")
	if w2 != null:
		for i in 15 * T:
			w.step()
			w2.step()
		check_eq(w2.state_hash(), w.state_hash(), "the loaded match runs the same")
