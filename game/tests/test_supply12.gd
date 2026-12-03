extends "res://tests/test_base.gd"
## G12 no pop-cap skirmish: the match config key `supply` (rules.g12_supply). Standard matches are untouched;
## "high" lifts every side to 400 without depots; "uncapped" removes the player's limit and holds AI sides at 400.

const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_supply12.sav"


func _match(mode: String) -> SimWorld:
	var c := SimWorld.default_config()
	if mode != "":
		c.supply = mode
	return SimWorld.new_match(c)


func test_standard_match_is_unchanged() -> void:
	var plain := _match("")
	var named := _match("standard")
	for i in 60:
		plain.step()
		named.step()
	named.cfg.erase("supply")   # the stored config is part of the hash; everything else must match
	check_eq(named.state_hash(), plain.state_hash(), "naming the standard mode changes nothing in the match")
	var cap_max := int(Content.rules().get("g6_companies", {}).get("hq_pop_cap_max", Content.rules().get("pop_cap_max", 120)))
	for fid in plain.factions:
		check(not plain.factions[fid].has("pop_cap_floor"), "a standard match has no supply floor")
		check(int(plain.factions[fid].pop_cap) <= cap_max, "and keeps the normal cap (%d)" % int(plain.factions[fid].pop_cap))


func test_uncapped_lifts_the_player_and_holds_the_ai() -> void:
	var w := _match("uncapped")
	for i in 5:
		w.step()
	check(int(w.factions[0].pop_cap) >= 1000000, "the player has no supply cap (%d)" % int(w.factions[0].pop_cap))
	check_eq(int(w.factions[1].pop_cap), 400, "an AI side stops at the AI limit")
	var before := int(w.factions[0].pop)
	for i in 150:   # far past the standard cap: every one is accepted
		w.spawn_unit("rifleman", 0, Vector2(w.buildings_of(0, "hq")[0].pos) + Vector2(3 + i % 10, 3 + i / 10))
	for i in 3:
		w.step()
	check(int(w.factions[0].pop) >= before + 150, "the army counts as supply (%d)" % int(w.factions[0].pop))
	check_eq(w.preview_command({"type": "queue_unit", "issuer": 0, "building_id": int(w.buildings_of(0, "hq")[0].id),
		"item": String((Content.building("hq").get("produces", []) as Array)[0])}), "", "and the player can still train")


func test_high_gives_every_side_400() -> void:
	var w := _match("high")
	for i in 5:
		w.step()
	for fid in w.factions:
		check_eq(int(w.factions[fid].pop_cap), 400, "side %d supply cap" % int(fid))


func test_unknown_mode_is_refused() -> void:
	var c := SimWorld.default_config()
	c.supply = "infinite"
	check(SimWorld.validate_config(c).contains("supply mode"), "an unknown supply mode is a config error")


func test_save_and_load_keep_the_mode() -> void:
	var w := _match("uncapped")
	for i in 10:
		w.step()
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	if not check(w2 != null, "loaded"):
		return
	check_eq(w2.state_hash(), w.state_hash(), "the loaded match is the same")
	for i in 5:
		w.step()
		w2.step()
	check(int(w2.factions[0].pop_cap) >= 1000000 and int(w2.factions[1].pop_cap) == 400, "the caps hold after loading")
	check_eq(w2.state_hash(), w.state_hash(), "and it plays on identically")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
