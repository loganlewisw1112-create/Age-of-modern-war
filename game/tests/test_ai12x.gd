extends "res://tests/test_base.gd"
## G12 close-out (ai12x): the Shadow computer player builds its underground barracks and factory.
## Before: it asked for x_underground_barracks forever ("no legal site found"; the Tunnel Entrance it needs was
## never built) and its factory waited on a Weld Shop it only built after the factory. With land use on it also
## sat on 1700 salvage while short of credits for the factory. Fixes in sim/ai/ai_econ.gd (next_build,
## _first_missing, _sell_salvage).

const Econ = preload("res://sim/ai/ai_econ.gd")
const T := 20


func _shadow_match(land: bool, seed_value := 1) -> SimWorld:
	var c := SimWorld.default_config()
	c.seed = seed_value
	c.map = "river_crossing_s"
	c.sides[0].faction = "shadow_coalition"
	c.sides[0].ai = true
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	if land:
		c.land = true
	return SimWorld.new_match(c)


func _first_done(w: SimWorld, fid: int, def_id: String) -> bool:
	for b in w.buildings_of(fid):
		if String(b.def) == def_id and bool(b.built):
			return true
	return false


func _placed(w: SimWorld, fid: int, def_id: String) -> bool:
	for b in w.buildings_of(fid):
		if String(b.def) == def_id:
			return true
	return false


func _no_site_lines(w: SimWorld, fid: int) -> int:
	var n := 0
	for ln in w.ai_state[fid].get("log", []):
		if String(ln).find("no legal site") >= 0:
			n += 1
	return n


## A barracks or factory with a prerequisite gives the prerequisite first; one without gives itself.
func test_first_missing_picks_the_prerequisite() -> void:
	var w := _shadow_match(false)
	var req: Array = Content.building("x_underground_barracks").get("requires", [])
	check(not req.is_empty(), "x_underground_barracks has a prerequisite (test premise)")
	var pick := Econ._first_missing(w, 0, "x_underground_barracks", {}, {"x_safehouse": 1})
	check(pick != "x_underground_barracks" and pick != "", "missing prerequisite comes first (got '%s')" % pick)
	var built := {"x_safehouse": 1}
	for r in req:
		built[String(r)] = 1
	check_eq(Econ._first_missing(w, 0, "x_underground_barracks", {}, built), "x_underground_barracks",
		"with every prerequisite built the barracks itself is next")
	# one prerequisite still going up: nothing (wait for it, do not stack a second site)
	var have := {pick: 1}
	check_eq(Econ._first_missing(w, 0, "x_underground_barracks", have, {"x_safehouse": 1}), "",
		"prerequisite under construction: wait")


## Human and Machine barracks have no prerequisite: the order is what it was.
func test_other_factions_unchanged() -> void:
	var w := make_world()
	for fac in ["human_a", "human_b", "machine"]:
		var bar := Content.role(fac, "barracks")
		if bar == "":
			continue
		check_eq(Econ._first_missing(w, 0, bar, {}, {}), bar, "%s barracks has no prerequisite step" % fac)


## Land use off: the Shadow AI finds a site and has its barracks up by 120 s.
func test_shadow_builds_barracks() -> void:
	var w := _shadow_match(false)
	w.run_ticks(120 * T)
	check(_first_done(w, 0, "x_underground_barracks"), "underground barracks finished by 120 s")
	check_eq(_no_site_lines(w, 0), 0, "no 'no legal site' lines")


## A side without a G6 market module sells spare salvage while it saves for a building it cannot pay for.
func test_shadow_sells_spare_salvage() -> void:
	var w := _shadow_match(true)
	w.run_ticks(T)
	var f: Dictionary = w.factions[0]
	f.credits = 100
	f.stock.salvage = 1500
	var st: Dictionary = w.ai_state[0]
	var cost: Dictionary = w.cost_of(0, "x_underground_factory")
	Econ._sell_salvage(w, 0, st, "x_underground_factory", cost)
	w.run_ticks(2)
	check(int(f.credits) > 100, "credits went up (got %d)" % int(f.credits))
	check(int(f.stock.salvage) < 1500, "salvage went down (got %d)" % int(f.stock.salvage))
	# next call inside the gap does nothing
	var cr := int(f.credits)
	Econ._sell_salvage(w, 0, st, "x_underground_factory", cost)
	w.run_ticks(2)
	check_eq(int(f.credits), cr, "no second sale inside the 20 s gap")
	# salvage at or below what the building needs plus the kept amount: no sale
	var w2 := _shadow_match(true)
	w2.run_ticks(T)
	w2.factions[0].credits = 100
	w2.factions[0].stock.salvage = int(cost.get("salvage", 0)) + Econ.SAL_KEEP
	Econ._sell_salvage(w2, 0, w2.ai_state[0], "x_underground_factory", cost)
	w2.run_ticks(2)
	check_eq(int(w2.factions[0].credits), 100, "no sale when salvage is not spare")


## Sides with a G6 market module (humans, Machine) never use this sale.
func test_human_side_does_not_sell() -> void:
	var c := SimWorld.default_config()
	c.sides[0].ai = true
	c.sides[1].ai = true
	var w := SimWorld.new_match(c)
	w.run_ticks(T)
	var f: Dictionary = w.factions[0]
	f.credits = 100
	f.stock.salvage = 1500
	Econ._sell_salvage(w, 0, w.ai_state[0], "x", {"credits": 5000})
	w.run_ticks(2)
	check_eq(int(f.credits), 100, "human side: no salvage sale from ai_econ")
	check_eq(int(f.stock.salvage), 1500, "human side: salvage kept")


## Land use on, river_crossing_s seed 1: the factory goes up (before the fix it never did, even by 1200 s).
func test_shadow_land_on_factory() -> void:
	var w := _shadow_match(true)
	var placed := -1
	for s in range(10, 451, 10):
		w.run_ticks(10 * T)
		if _placed(w, 0, "x_underground_factory"):
			placed = s
			break
	check(placed > 0, "land on: underground factory placed by 450 s (got %d)" % placed)
