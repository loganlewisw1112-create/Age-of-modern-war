extends "res://tests/test_base.gd"
## G12 close-out (ai12): the computer player plans and runs special operations (sim/ai/ops_ai12.gd).
## Side 1 is the computer, side 0 the player.

const Tac = preload("res://sim/ai/tactical12.gd")
const Ops12 = preload("res://sim/systems/ops12.gd")
const T := 20


func _match() -> SimWorld:
	var c := SimWorld.default_config()
	c.ops = true
	return SimWorld.new_match(c)


## A side-1 scout that has seen the player's base (HQ, a barracks and a guard tower), and 12 soldiers at home.
func _setup(w: SimWorld) -> Dictionary:
	w.factions[1].credits = 8000
	var hq0: Dictionary = w.buildings_of(0)[0]
	var plant := w.spawn_building("barracks", 0, Vector2i(hq0.cell) + Vector2i(int(hq0.size) + 3, 0), true)
	var tower := w.spawn_building("guard_tower", 0, Vector2i(hq0.cell) + Vector2i(0, int(hq0.size) + 3), true)
	var scout := w.spawn_unit("recon", 1, (w.entities[plant].pos as Vector2) + Vector2(5, 3))
	w.entities[scout].max_hp = 1.0e6
	w.entities[scout].hp = 1.0e6
	var rally := Vector2(w.ai_state[1].rally)
	for i in 12:
		w.spawn_unit("rifleman", 1, rally + Vector2(float(i % 4) * 1.1, float(i / 4) * 1.1))
	return {"plant": plant, "tower": tower}


func test_state_only_with_a_computer_side() -> void:
	var c := SimWorld.default_config()
	c.ops = true
	c.sides[1].ai = false
	check(not SimWorld.new_match(c).sys_state.has("tac12"), "special operations with no computer side: no state")
	check(_match().sys_state.has("tac12"), "with a computer side: state")


func test_all_three_kinds_are_planned_and_run() -> void:
	var w := _match()
	var ids := _setup(w)
	var kinds := {}
	var ended := {}
	var held_ok := true
	var targets := {}
	for i in 240 * T:
		if kinds.size() == 3 and w.tick % T == 7:
			break
		w.step()
		for ev in w.events:
			if String(ev.type) == "OpsStarted" and int(ev.owner) == 1:
				kinds[String(ev.kind)] = int(kinds.get(String(ev.kind), 0)) + 1
			elif String(ev.type) == "OpsEnded" and int(ev.owner) == 1:
				ended[String(ev.phase)] = int(ended.get(String(ev.phase), 0)) + 1
		if w.tick % T == 6:
			for m in Ops12.missions(w, 1):
				if int(m.target_id) >= 0:
					targets[String(m.kind)] = int(m.target_id)
				for uid in m.units:
					var e = w.entities.get(int(uid))
					if e != null and not Tac.holds(w, e):
						held_ok = false
	check(kinds.has("sabotage") and kinds.has("raid") and kinds.has("recon"), "sabotage, raid and reconnaissance all run: %s" % str(kinds))
	check_eq(int(targets.get("sabotage", -1)), int(ids.plant), "sabotage goes for the production building it saw")
	check_eq(int(targets.get("raid", -1)), int(ids.tower), "the raid goes for the gun covering its attack ground")
	check(held_ok, "every party member is held by the layer while its mission runs")
	check_eq(int(ended.get("cancelled", 0)), 0, "no mission is called off by the army module's own orders: %s" % str(ended))
	var st := Tac.stats(w, 1)
	check(int(st.get("missions", 0)) >= 3, "counted: %s" % str(st))
	check(int(w.factions[1].credits) <= 8000 - 290, "and paid for (%d left)" % int(w.factions[1].credits))
	check(Ops12.missions(w, 1).size() <= 2, "at most two missions at a time")


func test_no_party_while_defending() -> void:
	var w := _match()
	_setup(w)
	w.ai_state[1].objective = "defend"
	w.ai_state[1].threat_tick = 1000000
	for i in 4 * T:
		w.step()
	check_eq(int(Tac.stats(w, 1).get("missions", 0)), 0, "no soldiers sent away while the base is being defended")
