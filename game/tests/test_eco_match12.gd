extends "res://tests/test_base.gd"
## G12 close-out: XENOGENESIS ecology in matches (sim/systems/eco_match12.gd, config `ecology`).
## Off: nothing is created and land use reads a plant health of exactly 1. On: the world comes from the map, steps
## on a fixed interval with the ledger audit passing, the war cuts plants and kills animals, land use slows where the
## plants are gone, the same hash twice, and the parts the player sees (card line, report, map colours).

const EM = preload("res://sim/systems/eco_match12.gd")
const MW = preload("res://sim/systems/match_world12.gd")
const Xeno = preload("res://sim/xeno12.gd")
const View = preload("res://presentation/hud/world12_view.gd")
const Aar = preload("res://sim/systems/aar12.gd")
const T := 20


func _match(extra := {}) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].ai = false
	c.ecology = true
	for k in extra:
		c[k] = extra[k]
	return SimWorld.new_match(c)


## The region with the most plants at the start.
func _green(w: SimWorld) -> int:
	var st: Dictionary = w.sys_state[EM.KEY]
	var best := 0
	for i in int(st.cols) * int(st.rows):
		if float(st.plants0.get(i, 0.0)) > float(st.plants0.get(best, 0.0)):
			best = i
	return best


func _centre(w: SimWorld, i: int) -> Vector2:
	var cols := int(w.sys_state[EM.KEY].cols)
	return Vector2((i % cols) * 8 + 4, (i / cols) * 8 + 4)


func test_off_creates_nothing() -> void:
	var c := SimWorld.default_config()
	c.land = true
	var w := SimWorld.new_match(c)
	for i in 200:
		w.step()
	check(not w.sys_state.has(EM.KEY), "no ecology state without ecology: true")
	check(EM.plant_health(w, 0) == 1.0 and EM.plant_health(w, 5) == 1.0, "land use reads a plant health of exactly 1")
	check(EM.info(w, w.units_of(0)[0]).is_empty() and EM.report_lines(w).is_empty(), "no card line, no report lines")
	for s in Aar.report(w, 0).sections:
		check(String(s.title) != "ECOLOGY", "no ECOLOGY section in the report")
	var bad := SimWorld.default_config()
	bad.ecology = 1
	check(SimWorld.validate_config(bad).contains("ecology"), "an ecology value that is not true or false is a config error")


func test_world_from_the_map() -> void:
	var w := _match({"land": true})
	check(w.sys_state.has(EM.KEY), "ecology: true creates the world when the match is made")
	var st: Dictionary = w.sys_state[EM.KEY]
	var world: Dictionary = st.world
	check_eq(int(st.cols), int(w.sys_state.land12.cols), "the same region grid as land use (columns)")
	check_eq((world.regions as Dictionary).size(), int(st.cols) * int(st.rows), "one region per 8 x 8 cells")
	var ids: Array = (world.species as Dictionary).keys()
	ids.sort()
	check_eq(ids, ["browser", "grass", "grazer", "shrub", "stalker"], "plants, grazers and a predator from the fixture")
	for sid in world.species:
		check(String(world.species[sid].kind) != "sapient", "no sapient people")
	var biomes := {}
	for r in world.regions:
		biomes[String(world.regions[r].biome)] = true
	check(biomes.size() >= 2, "more than one kind of ground: %s" % str(biomes.keys()))
	check(Xeno.validate({"species": world.species, "regions": world.regions, "start": {}}).is_empty(), "the world passes the xeno12 checks")
	check(float(st.start.grass) > 0.0 and float(st.start.grazer) > 0.0 and float(st.start.stalker) > 0.0, "every species starts somewhere")


func test_steps_on_an_interval_and_the_books_balance() -> void:
	var w := _match()
	var per := int(EM.rules().get("step_s", 30)) * T
	for i in per * 3:
		w.step()
	var st: Dictionary = w.sys_state[EM.KEY]
	check_eq(int(st.steps), 3, "one ecology step every %d s" % int(EM.rules().get("step_s", 30)))
	check_eq(int(st.audit_bad), 0, "the ledger audit passes on every step %s" % String(st.audit_msg))


func test_the_war_cuts_plants_and_kills_animals() -> void:
	var w := _match()
	var i := _green(w)
	var p := _centre(w, i)
	var r := EM.rid(i)
	var world: Dictionary = w.sys_state[EM.KEY].world
	var plants0 := EM.plants(world, r)
	var grazers0 := float(world.pop[r].grazer)
	for k in 10:
		var u := w.spawn_unit("rifleman", 1, p + Vector2(k % 3, k / 3) * 0.6)
		w.destroy(u, "killed", 0)
	MW.tick(w)   # the end-of-step hook reads the ten EntityDestroyed events: ten wrecks in one region
	check(float(w.sys_state[EM.KEY].harm.get(i, 0.0)) >= 40.0, "ten wrecks add their harm to the region")
	EM.step(w)
	var st: Dictionary = w.sys_state[EM.KEY]
	check(EM.plants(world, r) < plants0 * 0.7, "plants cut: %d -> %d" % [int(plants0), int(EM.plants(world, r))])
	check(grazers0 <= 0.0 or float(world.pop[r].grazer) < grazers0 * 0.5, "animals killed: %.1f -> %.1f" % [grazers0, float(world.pop[r].grazer)])
	check(EM.plant_health(w, i) < 0.7, "the region's plant health falls (%.2f)" % EM.plant_health(w, i))
	check_eq(int(st.audit_bad), 0, "war deaths are in the ledger, so the audit still passes")
	check(float(st.war.grass) > 0.0, "the report counts what the fighting killed")
	check((st.harm as Dictionary).is_empty(), "harm is cleared once it has been applied")
	var far := (i + int(st.cols) * 3) % (int(st.cols) * int(st.rows))
	check(EM.plant_health(w, far) > 0.9 or float(st.plants0.get(far, 0.0)) <= 0.0, "a region with no fighting is not hurt")


func test_land_use_slows_where_the_plants_are_gone() -> void:
	var a := _match({"land": true, "ecology": false})
	var b := _match({"land": true})
	var L: Dictionary = b.sys_state.land12
	var i := 0
	for k in (L.cap as Array).size():
		if float(L.cap[k]) > float(L.cap[i]):
			i = k
	for w in [a, b]:
		w.sys_state.land12.wood[i] = snappedf(float(L.cap[i]) * 0.5, 0.01)
	b.sys_state[EM.KEY].harm[i] = 400.0
	EM.step(b)
	check(EM.plant_health(b, i) < 0.3, "the woodland region is stripped (%.2f)" % EM.plant_health(b, i))
	var w0a := float(a.sys_state.land12.wood[i])
	var w0b := float(b.sys_state.land12.wood[i])
	for k in 10 * T + 5:
		a.step()
		b.step()
	var ga := float(a.sys_state.land12.wood[i]) - w0a
	var gb := float(b.sys_state.land12.wood[i]) - w0b
	check(ga > 0.0, "timber grows back without ecology (+%.2f)" % ga)
	check(gb < ga * 0.5, "and much slower where the plants were cut (+%.2f against +%.2f)" % [gb, ga])


func _ai_match() -> SimWorld:
	var c := SimWorld.default_config()
	c.seed = 3
	c.sides[0].ai = true
	c.sides[1].faction = "shadow_coalition"
	c.ecology = true
	c.land = true
	var w := SimWorld.new_match(c)
	w.run_ticks(3000)
	return w


func test_computer_match_twice_same_hash() -> void:
	var a := _ai_match()
	var b := _ai_match()
	check_eq(a.state_hash(), b.state_hash(), "two runs of the same match with ecology on give the same hash")
	check_eq(int(a.sys_state[EM.KEY].steps), 3000 / (int(EM.rules().get("step_s", 30)) * T), "it stepped on the interval")
	check_eq(int(a.sys_state[EM.KEY].audit_bad), 0, "the books balanced on every step")


func test_what_the_player_sees() -> void:
	var w := _match()
	var u: Dictionary = w.units_of(0)[0]
	var card := EM.info(w, u)
	check(not card.is_empty() and String(card[0]).begins_with("Ground: "), "a card line: %s" % (card[0] if not card.is_empty() else ""))
	var lines := EM.report_lines(w)
	var all := "\n".join(lines)
	check(all.contains("Grazer:") and all.contains("at the start") and all.contains("Regions stripped bare") and all.contains("Species gone from the map"), "report: populations, bare regions, species gone")
	var found := false
	for s in Aar.report(w, 0).sections:
		if String(s.title) == "ECOLOGY":
			found = true
	check(found, "the after-action report has an ECOLOGY section")
	var g := View.health_colour(1.0)
	var bare := View.health_colour(0.0)
	check(g.g > g.r and bare.r > bare.g and g.a > 0.0, "map colours: green for full, brown for bare")
