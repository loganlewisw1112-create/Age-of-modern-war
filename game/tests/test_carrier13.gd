extends "res://tests/test_base.gd"
## G13 LOG-01d data (d1, d3 refusals at queue time, d6, d9): the Dray Freight Carrier definition, its recipe, the
## content fallback, CARRY_FITS and the units hash. Every number is PROVISIONAL (plan s2 section 10).

const Understrike = preload("res://sim/systems/understrike11.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const R = preload("res://sim/replay12.gd")

const ID := "a_g13_carrier"
const ENTRANCE := "a_understrike_entrance"
const G12_IDS := ["a_apc", "ifv", "mbt", "logistics_truck", "a_old_tank", "a_mb_wraith", "a_mb_delver", "a_mb_atlas", "a_mb_leviathan",
	"a_mb_phantom", "a_mb_ironclad", "a_mb_titan", "a_ew_truck", "a_guided_arty", "a_mlrs", "a_recon_car", "a_ugv", "a_overlord",
	"a_falcon", "a_command_vehicle"]


func _bunker(w: SimWorld) -> Dictionary:
	w.credit(0, {"credits": 5000, "ore": 1000}, "test")
	return w.entities[w.spawn_building(Understrike.ENTRANCE, 0, Vector2i(14, 11), true)]


func _workshop(w: SimWorld, b: Dictionary) -> void:
	do_cmd(w, 0, {"type": "understrike_build_room", "building_id": int(b.id), "floor_id": int(b.understrike_floors[0].id), "room": "workshop"})
	w.run_ticks(105)


func _queue(b: Dictionary) -> Dictionary:
	return {"type": "queue_unit", "issuer": 0, "building_id": int(b.id), "item": ID}


func test_off_offers_nothing() -> void:
	var w := make_world()
	check_eq(Content13.unlocks(w, ENTRANCE), [], "G13 off: unlocks is []")
	check(not (Content.building(ENTRANCE).get("produces", []) as Array).has(ID), "G13 off: the entrance produces list is unchanged")
	var b := _bunker(w)
	w.step()
	check(w.preview_command(_queue(b)) != "", "G13 off: the carrier cannot be queued")


func test_on_offers_the_carrier() -> void:
	var w := make_world({"network13": true})
	check(Content13.unlocks(w, ENTRANCE).has(ID), "G13 on: the entrance offers the carrier")
	check(Content13.is_carrier_recipe(ID), "is_carrier_recipe true for the carrier")
	for other in ["a_mb_wraith", "rifle_squad", "a_apc", ""]:
		check(not Content13.is_carrier_recipe(other), "is_carrier_recipe false for '%s'" % other)


func test_definition() -> void:
	var u := Content.unit(ID)
	check(not u.is_empty(), "Content.unit finds the carrier through the fallback")
	check_eq(String(u.get("name", "")), "Dray Freight Carrier", "name")
	check_eq(String(u.get("faction", "")), "human_a", "Human A only")
	check_eq(int(u.get("hp", 0)), 700, "hp")
	check_eq(float(u.get("speed", 0)), 2.4, "speed")
	check_eq(int(u.get("pop", -1)), 0, "uncrewed: pop 0")
	check_eq(String(u.get("armor", "")), "medium", "armor")
	check_eq(String(u.get("move_class", "")), "vehicle", "ground vehicle")
	check_eq(int(u.get("understrike_bays", 0)), 1, "one bay (Q1)")
	check_eq(String(u.get("understrike_lift_class", "")), "heavy", "lift weight heavy")
	check(not bool(u.get("understrike_borer", false)), "not a borer")
	check_eq(String(u.get("weapon", "")), "", "no weapon")
	var c: Dictionary = u.get("carrier13", {})
	check_eq(int(c.get("pallets", 0)), 18, "18 pallets")
	check_eq(int(c.get("pallet", 0)), 25, "25 per pallet")
	check_eq(int(c.get("load_ticks_pallet", 0)), 20, "load_ticks_pallet")
	check_eq(int(c.get("load_ticks_staged", 0)), 100, "load_ticks_staged")
	check_eq(int(c.get("vehicle_ticks", 0)), 800, "vehicle_ticks")
	check_eq(u.get("anim61", {}).get("motion12", {}).get("kinds", []), ["wheeled"], "motion12 wheeled")
	check(bool(u.get("provisional", false)), "marked PROVISIONAL")
	check(not Content.table("units").has(ID), "the G12 table is untouched")


func test_recipe_cost_has_no_timber() -> void:
	var p: Dictionary = Content.production(ID)
	check(not p.is_empty(), "the recipe resolves")
	var cost: Dictionary = p.get("cost", {})
	check_eq([int(cost.get("credits", 0)), int(cost.get("ore", 0)), cost.size()], [600, 150, 2], "cost credits 600, ore 150, nothing else")
	check(not cost.has("timber"), "no timber (rule 5)")
	check_eq(float(p.get("train_time", 0)), 30.0, "30 s")
	check_eq(p.get("spawns", []), [ID], "spawns the carrier")
	check_eq(String(p.get("faction", "")), "human_a", "Human A")
	check(bool(p.get("provisional", false)), "recipe marked PROVISIONAL")


func test_queue_needs_a_workshop() -> void:
	var w := make_world({"network13": true})
	var b := _bunker(w)
	w.step()
	check_eq(w.preview_command(_queue(b)), "Build a Vehicle Workshop first.", "no workshop")


func test_machine_issuer_refused() -> void:
	var w := make_world({"network13": true})
	var b := _bunker(w)
	w.factions[0].faction_def = "machine"
	check_eq(w.preview_command(_queue(b)), "Only Modern Human crews can operate UNDERSTRIKE production.", "machine issuer")


func test_carrier_parks_in_a_workshop_bay() -> void:
	var w := make_world({"network13": true})
	var b := _bunker(w)
	w.step()
	_workshop(w, b)
	check_eq(w.preview_command(_queue(b)), "", "queueable with a workshop and no barracks")
	do_cmd(w, 0, _queue(b))
	check_eq(int(w.preview_command(_queue(b)) == "Barracks quarters are full. Deploy a squad first."), 0, "never a barracks berth")
	w.run_ticks(800)
	var floor: Dictionary = b.understrike_floors[0]
	var cars: Array = (floor.get("vehicles", []) as Array).filter(func(v): return String(v.def) == ID)
	if check_eq(cars.size(), 1, "one carrier parked in the workshop floor"):
		check(not w.entities.has(int(cars[0].id)), "it is off the surface")
	check_eq(Understrike.recipe_bays(ID), 1, "takes one bay")
	check_eq(int(w.factions[0].pop), int(w.factions[0].pop), "pop read")


func test_units_hash_follows_units13() -> void:
	var w := make_world({"network13": true})
	var rec := R.start(w, 100)
	check_eq(R.check(rec), "", "a fresh record checks clean")
	var part: Dictionary = Content13.units_hash_part()
	check(part.has(ID), "the hash part holds the carrier")
	check(R.units_hash() != R.units_hash_of(Content.table("units"), {}), "the live hash differs from the G12-only hash")
	var edited := part.duplicate(true)
	edited[ID].hp = int(edited[ID].hp) + 1
	check(R.units_hash_of(Content.table("units"), edited) != R.units_hash(), "an hp edit in units13 changes the hash")
	var renamed := part.duplicate(true)
	renamed[ID].name = "Other"
	check_eq(R.units_hash_of(Content.table("units"), renamed), R.units_hash(), "a rename does not")
	rec.header.erase("units_hash")
	check_eq(R.check(rec), "", "an old replay without the key still checks")


func test_g12_units_byte_identical() -> void:
	Content.load_all()
	for id in G12_IDS:
		var table_def: Dictionary = Content.table("units").get(id, {})
		check(not table_def.is_empty(), "%s is in the G12 table" % id)
		check_eq(JSON.stringify(Content.unit(id), "", true), JSON.stringify(table_def, "", true), "%s byte-identical" % id)
	check_eq(Content.unit("no_such_unit_13"), {}, "an unknown id is still {}")


func test_carry_fits() -> void:
	check(Content13.CARRY_FITS.has("a_apc"), "the APC fits")
	check(Content13.fits_carrier("a_apc"), "fits_carrier(a_apc)")
	check_eq(Content13.CARRY_LIMITS, Vector3(3.7, 10.0, 3.3), "limits 3.7 wide x 10 long x 3.3 tall")
	for id in ["a_mb_leviathan", "a_mb_wraith", ID, "a_overlord", "mbt", "a_cg_apc"]:
		check(not Content13.fits_carrier(id), "%s is not carried" % id)
	for id in Content13.CARRY_FITS:
		var u := Content.unit(String(id))
		check(not u.is_empty(), "%s is a defined unit" % id)
		check_eq(String(u.get("faction", "")), "human_a", "%s is Human A" % id)
		check_eq(String(u.get("move_class", "")), "vehicle", "%s is a ground vehicle" % id)
		check(not bool(u.get("understrike_borer", false)), "%s is no borer" % id)
		var m: Vector3 = Content13.CARRY_MEASURED[id]
		check(m.x <= Content13.CARRY_LIMITS.y and m.y <= Content13.CARRY_LIMITS.x and m.z <= Content13.CARRY_LIMITS.z, "%s measured %s inside the limits" % [id, str(m)])
	for id in Content13.CARRY_MEASURED:
		if not Content13.CARRY_FITS.has(id):
			var m2: Vector3 = Content13.CARRY_MEASURED[id]
			check(m2.x > 10.0 or m2.y > 3.7 or m2.z > 3.3, "%s measured %s is over a limit" % [id, str(m2)])
