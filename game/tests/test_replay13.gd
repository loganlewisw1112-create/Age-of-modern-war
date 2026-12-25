extends "res://tests/test_base.gd"
## G13 SAFE-01 (units_hash part): the replay header's optional unit-definition hash (C10).

const R = preload("res://sim/replay12.gd")
const C13 = preload("res://sim/systems/content13.gd")


func _units_copy() -> Dictionary:
	Content.load_all()
	return Content.table("units").duplicate(true)


func _first_id(units: Dictionary) -> String:
	var ids := units.keys()
	ids.sort()
	for id in ids:
		if units[id] is Dictionary and (units[id] as Dictionary).has("hp"):
			return String(id)
	return ""


func test_new_record_has_units_hash() -> void:
	var w := SimWorld.new_match(SimWorld.default_config())
	var rec := R.start(w, 100)
	check(rec.header.has("units_hash"), "a new record has units_hash")
	check_eq(String(rec.header.units_hash), R.units_hash(), "it is the current units hash")
	check_eq(String(rec.header.units_hash).length(), 64, "a sha256 hex string")
	check_eq(R.check(rec), "", "a fresh record checks clean")


func test_old_replay_without_the_key_still_checks() -> void:
	var w := SimWorld.new_match(SimWorld.default_config())
	var rec := R.start(w, 100)
	rec.header.erase("units_hash")
	check_eq(R.check(rec), "", "no units_hash: check() is empty")


func test_a_wrong_units_hash_is_refused() -> void:
	var w := SimWorld.new_match(SimWorld.default_config())
	var rec := R.start(w, 100)
	rec.header.units_hash = "0".repeat(64)
	check_eq(R.check(rec), "This replay was made with different unit data and cannot be rerun.", "different unit data is refused")


func test_hp_change_changes_the_hash_name_change_does_not() -> void:
	var base := _units_copy()
	var id := _first_id(base)
	var h0 := R.units_hash_of(base)
	check_eq(R.units_hash_of(base.duplicate(true)), h0, "a copy hashes the same")
	var hp: Dictionary = base.duplicate(true)
	var key := "hp" if hp[id].has("hp") else ("max_hp" if hp[id].has("max_hp") else "")
	check(key != "", "the first unit has an hp field")
	if key != "":
		hp[id][key] = int(hp[id][key]) + 1
		check(R.units_hash_of(hp) != h0, "one hp changed: a different hash")
	var renamed: Dictionary = base.duplicate(true)
	renamed[id]["name"] = "Renamed " + String(renamed[id].get("name", ""))
	check_eq(R.units_hash_of(renamed), h0, "only name changed: the same hash")
	# A38 (ORCH, slice 2): slice 2 ships content13/units13.json (C10), so the live hash is the G12 table plus the G13 part.
	var part: Dictionary = C13.units_hash_part()
	check(part.has("a_g13_carrier"), "the G13 part holds the slice 2 carrier")
	check_eq(R.units_hash(), R.units_hash_of(Content.table("units"), part), "the live hash is the table's plus the G13 part")
	check(R.units_hash() != R.units_hash_of(Content.table("units"), {}), "the G13 part changes the live hash")


func test_g13_part_changes_the_hash() -> void:
	var base := _units_copy()
	var a := R.units_hash_of(base, {})
	var b := R.units_hash_of(base, {"x": {"hp": 5}})
	check(a != b, "a G13 unit changes the hash")
	check_eq(R.units_hash_of(base, {"x": {"hp": 5, "name": "A"}}), R.units_hash_of(base, {"x": {"hp": 5, "name": "B"}}), "G13 names are ignored too")
