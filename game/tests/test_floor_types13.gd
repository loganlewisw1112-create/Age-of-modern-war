extends "res://tests/test_base.gd"
## G13 FLR-01 / U3-36: the floor-type table and the floor / shaft placement check, in both orders.
## Rows are FULL_FLOORS.md section 4 ("Where each floor can go").

const FT = preload("res://sim/systems/floor_types13.gd")

## [floor type, shaft id, the rooms the table says it hits (empty = none)]
const ROWS := [
	["security", "central_tube", []],
	["security", "basilisk_ramp", []],
	["storage", "central_tube", ["belt + spares store", "spares corridor", "line control + welfare", "control corridor"]],
	["storage", "basilisk_ramp", ["dust filter plant", "dust plant corridor"]],
	["workshop", "central_tube", ["compressor room", "compressor corridor", "paint + blast booth", "paint tunnel",
			"electronics + calibration shop", "electronics corridor"]],
	["workshop", "basilisk_ramp", ["wash water plant", "POL store", "POL corridor"]],
	["lab", "central_tube", ["exposure test cell", "cell corridor", "test control room"]],
	["lab", "basilisk_ramp", ["outer change", "personal shower", "inner change", "hot lab", "change corridor"]],
]
## Shafts the table says none of the four floors hits.
const CLEAR_SHAFTS := ["shared_weapons_lift", "wyvern_weapons_shaft", "seraph_tube", "terminal_lift", "small_launch_tube",
	"big_launch_tube", "heavy_lift"]
const FULL := ["security", "storage", "workshop", "lab"]
## The floor that owns each shaft in these tests (a floor deeper than the one under test).
const OWNER := {"central_tube": "gryphon", "basilisk_ramp": "basilisk", "shared_weapons_lift": "gryphon",
	"wyvern_weapons_shaft": "wyvern", "seraph_tube": "seraph", "terminal_lift": "maglev_terminal",
	"small_launch_tube": "maglev_terminal", "big_launch_tube": "maglev_terminal", "heavy_lift": "maglev_terminal"}


func _names(type_id: String, shaft_id: String) -> Array:
	var names: Array = FT.rooms_cut(FT.TYPES, type_id, FT.SHAFTS[shaft_id].rect)
	return names


func _floor_first(type_id: String, shaft_id: String) -> String:
	# floor 0 exists, then the shaft is ordered through it from a deeper floor 1
	var rec := {"floor_types": {0: type_id, 1: OWNER[shaft_id]}, "shafts": []}
	return FT.shaft_clash(FT.TYPES, rec, FT.new_shaft(shaft_id, 0, 1, [1]))


func _shaft_first(type_id: String, shaft_id: String) -> String:
	# the shaft exists through floor 0, then the type is ordered on floor 0
	var rec := {"floor_types": {1: OWNER[shaft_id]}, "shafts": [FT.new_shaft(shaft_id, 0, 1, [1])]}
	return FT.clash(FT.TYPES, rec, 0, type_id)


func test_table_rows_both_orders() -> void:
	for row in ROWS:
		var type_id: String = row[0]
		var shaft_id: String = row[1]
		var expect: Array = row[2]
		var label := "%s x %s" % [type_id, shaft_id]
		var got := _names(type_id, shaft_id)
		got.sort()
		var want := expect.duplicate()
		want.sort()
		check_eq(got, want, "%s: the rooms cut" % label)
		var a := _floor_first(type_id, shaft_id)
		var b := _shaft_first(type_id, shaft_id)
		check_eq(a != "", not expect.is_empty(), "%s: floor first, then shaft, refused only when the table says so" % label)
		check_eq(b != "", not expect.is_empty(), "%s: shaft first, then floor, refused only when the table says so" % label)
		if expect.is_empty():
			continue
		var shaft_name: String = FT.SHAFTS[shaft_id].name
		var first: String = expect[0]
		check_eq(a, "The %s would cut %s's %s." % [shaft_name, FT.TYPES[type_id].name, first], "%s: shaft text" % label)
		check_eq(b, "This floor's %s would cut the %s." % [first, shaft_name], "%s: floor text" % label)


func test_clear_shafts_miss_all_four_floors() -> void:
	for type_id in FULL:
		for shaft_id in CLEAR_SHAFTS:
			check_eq(_names(type_id, shaft_id), [], "%s x %s: nothing cut" % [type_id, shaft_id])
			check_eq(_floor_first(type_id, shaft_id), "", "%s x %s: floor first fits" % [type_id, shaft_id])
			check_eq(_shaft_first(type_id, shaft_id), "", "%s x %s: shaft first fits" % [type_id, shaft_id])


func test_lab_east_strip_misses_every_shaft() -> void:
	for shaft_id in FT.SHAFTS:
		if shaft_id == "main_lift" or shaft_id == "main_stairs":
			continue
		check(not FT.rooms_cut(FT.TYPES, "lab", FT.SHAFTS[shaft_id].rect).has("east add-on lab strip"), "the strip misses %s" % shaft_id)


func test_a_tube_ordered_after_the_floor_is_refused_through_the_type_itself() -> void:
	# order three: the floor is there, then a floor that raises a shaft (Basilisk ramp) is ordered deeper
	for type_id in ["storage", "workshop", "lab"]:
		var rec := {"floor_types": {0: type_id}, "shafts": []}
		check(FT.clash(FT.TYPES, rec, 1, "basilisk") != "", "%s then Basilisk below: the ramp would cut it" % type_id)
	var sec := {"floor_types": {0: "security"}, "shafts": []}
	check_eq(FT.clash(FT.TYPES, sec, 1, "basilisk"), "", "security then Basilisk below: fits")


func test_depth_rule() -> void:
	check_eq(FT.table_errors(FT.TYPES), [], "the real table passes its own checks")
	for id in FULL:
		check(not (FT.TYPES[id] as Dictionary).has("depth_limit"), "%s keeps the 10-tile limit" % id)
	var bad: Dictionary = FT.TYPES.duplicate(true)
	bad.storage.back_rooms.append({"name": "too deep", "zone": "north", "rect": [9.0, -11.5, 2.0, 2.0]})
	var errs := FT.table_errors(bad)
	check_eq(errs.size(), 1, "one deeper-than-10 room is one error")
	check(errs.size() > 0 and String(errs[0]).contains("too deep"), "the error names the room")
	var west: Dictionary = FT.TYPES.duplicate(true)
	west.lab.back_rooms.append({"name": "far west", "zone": "west", "rect": [-10.5, 2.0, 2.0, 2.0]})
	check_eq(FT.table_errors(west).size(), 1, "a west room 10.5 tiles deep is refused")
	var ok: Dictionary = FT.TYPES.duplicate(true)
	ok.storage.back_rooms.append({"name": "exactly ten", "zone": "north", "rect": [9.0, -10.0, 2.0, 2.0]})
	check_eq(FT.table_errors(ok), [], "ten tiles is allowed")


func test_table_shape_and_numbers() -> void:
	var keys := ["name", "slice", "hall", "pans", "pan_extent", "back_rooms", "landing", "bays", "only_floor", "deepest_only",
		"per_bunker", "cost", "ticks", "power", "art", "unlock_stage"]
	for id in FT.TYPES:
		var t: Dictionary = FT.TYPES[id]
		for k in keys:
			check(t.has(k), "%s has %s" % [id, k])
		check(int(t.slice) >= 2, "%s cannot be built in slice 1" % id)
		check(t.hall == Vector2i(20, 14) or id == "maglev_terminal", "%s hall size" % id)
	check_eq(FT.TYPES.maglev_terminal.hall, Vector2i(48, 29), "maglev terminal hall (decision 37)")
	check(FT.TYPES.lab.pans and FT.TYPES.maglev_terminal.pans and FT.TYPES.seraph.pans, "lab, Seraph and maglev floors pan")
	check(not FT.TYPES.storage.pans and not FT.TYPES.security.pans, "storage and security do not pan")
	check_eq(FT.TYPES.storage.cost, {"credits": 700, "ore": 150, "timber": 175}, "storage upgrade price (FULL_FLOORS 9)")
	check_eq(FT.TYPES.workshop.cost, {"credits": 1100, "ore": 260, "timber": 275}, "workshop upgrade price")
	check_eq(FT.TYPES.security.cost, {"credits": 1000, "ore": 240, "timber": 250}, "security upgrade price")
	check_eq(FT.TYPES.lab.cost, {"credits": 1600, "ore": 300, "timber": 400}, "main lab price")
	check_eq([FT.TYPES.storage.ticks, FT.TYPES.workshop.ticks, FT.TYPES.security.ticks, FT.TYPES.lab.ticks], [1200, 1600, 1600, 2000], "times at 20 ticks a second")
	check_eq([FT.TYPES.storage.power, FT.TYPES.workshop.power, FT.TYPES.security.power, FT.TYPES.lab.power], [30, 50, 40, 60], "power use")


func test_placement_rules() -> void:
	var rec := {"floor_types": {0: "storage"}, "shafts": []}
	check_eq(FT.clash(FT.TYPES, rec, 0, "security"), "", "security on floor 1 fits")
	check_eq(FT.clash(FT.TYPES, rec, 1, "security"), "Security + command only fits on floor 1.", "security below floor 1 is refused")
	var two := {"floor_types": {0: "security"}, "shafts": []}
	check_eq(FT.clash(FT.TYPES, two, 2, "lab"), "", "the first lab fits")
	var labbed := {"floor_types": {0: "security", 2: "lab"}, "shafts": []}
	check_eq(FT.clash(FT.TYPES, labbed, 3, "lab"), "A bunker has only 1 main lab floor.", "one main lab per bunker")
	check_eq(FT.clash(FT.TYPES, labbed, 3, "storage"), "", "storage has no count limit")
	var maglev := {"floor_types": {0: "storage", 3: "maglev_terminal"}, "shafts": []}
	check_eq(FT.clash(FT.TYPES, maglev, 4, "storage"), "Maglev terminal must stay the deepest floor.", "nothing goes below the maglev terminal")
	check_eq(FT.clash(FT.TYPES, {"floor_types": {0: "storage"}, "shafts": []}, 5, "maglev_terminal"), "", "maglev terminal below everything fits")
	check_eq(FT.clash(FT.TYPES, {"floor_types": {3: "storage"}, "shafts": []}, 1, "maglev_terminal"), "Maglev terminal must be the deepest floor.", "maglev terminal above a floor is refused")
	check_eq(FT.clash(FT.TYPES, rec, 0, "nope"), "That floor type does not exist.", "unknown type")


func test_built_in_lift_and_hall_count_as_shafts() -> void:
	var bad: Dictionary = FT.TYPES.duplicate(true)
	bad.storage.back_rooms.append({"name": "lift cutter", "zone": "north", "rect": [2.0, 3.0, 2.0, 2.0]})
	var rec := {"floor_types": {}, "shafts": []}
	check_eq(FT.clash(bad, rec, 0, "storage"), "This floor's lift cutter would cut the main lift.", "a room across the lift is refused")
	check_eq(FT.clash(FT.TYPES, rec, 0, "storage"), "", "the real storage clears the lift")
	var tube_in_hall := FT.new_shaft("central_tube", 0, 1, [1])
	tube_in_hall.rect = [10.0, 5.0, 2.0, 2.0]
	var r2 := {"floor_types": {0: "storage", 1: "gryphon"}, "shafts": []}
	check_eq(FT.shaft_clash(FT.TYPES, r2, tube_in_hall), "The central launch tube would cut Storage's hall.", "a shaft through a hall cuts it")
	var lift_like := FT.new_shaft("main_lift", 0, 1)
	check_eq(FT.shaft_clash(FT.TYPES, r2, lift_like), "", "the lift passes every hall by design")


func test_json_style_keys_work() -> void:
	var rec := {"floor_types": {"0": "storage", "1": "gryphon"}, "shafts": []}
	var shaft := FT.new_shaft("central_tube", 0, 1, [1])
	check(FT.shaft_clash(FT.TYPES, rec, shaft) != "", "string floor keys (from a save) work")


## G13 slice 2 (D11, ORCH ruling Q2): bay points from the approved layouts; Security and Lab keep G12 placeholders.
func test_slice2_bays_and_landing() -> void:
	check_eq(FT.TYPES.storage.bays, [], "a full Storage has no vehicle bays")
	check_eq(FT.TYPES.workshop.bays, [Vector2(10.4, 3.0), Vector2(13.1, 3.0), Vector2(15.9, 3.0), Vector2(18.6, 3.0)], "four repair bays")
	for id in ["security", "lab"]:
		check_eq(FT.TYPES[id].landing, Vector2(5.6, 3.0), "%s lands at the G12 lift landing" % id)
	for id in ["storage", "workshop"]:   # B-352: G12's landing stands in the wash bay wall and in the skip hopper
		check_eq(FT.TYPES[id].landing, Vector2(2.4, 5.5), "%s: the lift is left into the drive aisle" % id)
		check(not FT.closed_cells(id).has(Vector2i(FT.TYPES[id].landing)), "%s: its landing is open floor" % id)
	check_eq(FT.closed_cells("storage"), FT.blocked_cells("storage"), "storage: nothing closed beside the manifest's")
	var wash: Array = FT.TYPES.workshop.hall_items.filter(func(i): return i.name == "wash bay")[0].rect
	for y in range(1, 5):
		for x in [6, 7, 8]:
			check(FT.overlaps(wash, [x, y, 1, 1]) and FT.closed_cells("workshop").has(Vector2i(x, y)), "wash bay tile %d, %d closed" % [x, y])
	check_eq(FT.TYPES.lab.bays, [Vector2(8.5, 2.6), Vector2(12.5, 2.6)], "lab keeps the G12 placeholder bays")
	check_eq(FT.TYPES.security.bays, [Vector2(12.5, 1.75), Vector2(14.5, 1.75)], "slice 4 built Security: its two QRF vehicle bays")
	for id in ["storage", "workshop"]:
		for item in FT.TYPES[id].hall_items:
			check(FT.overlaps(item.rect, [0.0, 0.0, 20.0, 14.0]), "%s hall item %s inside the hall" % [id, item.name])


## G13 slice 2 (D8): what a dug work or the rear stairway (understrike_floor11.gd REAR 17, 2, 2 x 3) stands in.
func test_slice2_back_room_and_hall_item_lookups() -> void:
	check_eq(FT.back_room_at("storage", Vector2i(-4, 2)), "belt + spares store", "a west cell in the spares store")
	check_eq(FT.back_room_at("storage", Vector2i(-1, 5)), "", "a west cell between Storage's rooms")
	check_eq(FT.back_room_at("workshop", Vector2i(10, -2)), "POL corridor", "a north cell in the POL corridor")
	check_eq(FT.back_room_at("nope", Vector2i(-4, 2)), "", "unknown type")
	var rear := [17.0, 2.0, 2.0, 3.0]
	check_eq(FT.hall_item_at("storage", rear), "metal recovery + picking line", "storage: the rear stairway stands in the picking line")
	check_eq(FT.hall_item_at("workshop", rear), "repair bay 3", "workshop: in repair bays 3 and 4")
	check_eq(FT.hall_item_at("security", rear), "ready room", "security (slice 4): in the ready room and the armory")
