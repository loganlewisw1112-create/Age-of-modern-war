extends "res://tests/test_base.gd"
## G13 slice 6, the drawn part: marks, chambers, signs, the refinery, the three machines and the cavern's life in the bunker view (finds_view13.gd).

const S = preload("res://tests/test_finds13.gd")
const X = preload("res://tests/test_extract13.gd")
const Rf = preload("res://tests/test_refine13.gd")
const T = preload("res://tests/test_lab13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const PortalView13 = preload("res://presentation/view/portal_view13.gd")
const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")
const View = preload("res://presentation/view/finds_view13.gd")

const KINDS := ["ore_body", "crystal_body", "quartz_vein", "void", "hot_ground", "cavern", "cut_stone", "ribs", "plates"]


func _view(w: SimWorld, b: Dictionary, floor: Dictionary) -> Node2D:
	View.open_art()      # match_view does it at the start of a match
	View.leave()
	View.threaded = false
	var v: Node2D = UnderFloorView.new()
	v.mv = {"_world": w}
	v.entrance_id = int(b.id)
	v.floor_index = (b.understrike_floors as Array).find(floor)
	v.content_rect = Rect2(0, 60, 1500, 640)
	v._update_dig()
	_pulse(v, w)
	return v


func _pulse(v: Node2D, w: SimWorld) -> void:
	View._asked.clear()
	View.pulse(w, 0, v.entrance(), v.current_floor(), true)
	v._update_dig()


func _done(v: Node2D) -> void:
	v.free()
	View.leave()
	View.threaded = true


func _chamber(floor: Dictionary) -> Dictionary:
	for work in floor.works:
		if String(work.template) in View.CHAMBERS:
			return work
	return {}


func _look(v: Node2D, floor: Dictionary) -> String:
	return View.look_of(v.entrance(), floor, _chamber(floor))


func test_nothing_is_read_or_loaded_in_a_match_without_finds() -> void:
	var s := {"w": make_world({"network13": true, "civil13": true})}
	s.b = S.bunker(s.w, 0, 2)
	var v := _view(s.w, s.b, s.b.understrike_floors[0])
	check(View._facts.is_empty() and View._looks.is_empty() and View._sheets.is_empty() and View._small.is_empty(), "no fact, no picture")
	check_eq(View.pick(v, v.iso(6.0, -3.0)), {}, "and nothing to click")
	var spr := {"texture": PlaceholderTexture2D.new()}
	check(is_same(View.work_sprite(spr, {"id": 1, "def": "ifv", "facing": 0.0, "moving": false}, s.b, v.current_floor(), Color.RED, 0.0), spr), "a vehicle keeps its own picture")
	_done(v)


func test_the_mark_says_no_more_than_the_side_knows() -> void:
	var s := S.scene()
	var floor := S.sound_floor(s.w, s.b)
	var find := S.put(s.w, s.b, floor, "ribs")
	var v := _view(s.w, s.b, floor)
	check(View.facts(s.b, floor).mark.is_empty(), "a find nobody knows has no mark")
	Finds13._know(s.w, 0, find)
	var want := {0: "unknown", 1: C6.art_file(C6.KINDS.ribs.art, "tentative"), 2: C6.art_file(C6.KINDS.ribs.art, "supported")}
	for level in want:
		find.identity[0] = level
		_pulse(v, s.w)
		var mark: Dictionary = View.facts(s.b, floor).mark
		check_eq(View.mark_name(mark), want[level], "level %d" % level)
		check(not View.small("g13_finds", "marks", want[level]).is_empty(), "%s is there" % want[level])
		var hit := View.pick(v, View.mark_at(v, mark))
		check_eq(int(hit.get("find_id", -1)), int(find.id), "a click on the ring takes the find")
	check_eq(View.mark_name({"identity": 0, "art": C6.KINDS.ribs.art}), "unknown", "the picture keeps silent on its own too, should the rules ever name the kind too early")
	check(View.look_of(s.b, floor, {"kind": "wing", "template": "find_chamber", "state": "digging"}) == "", "and there is no chamber yet")
	check(View.pick(v, v.iso(6.0, 6.0)).is_empty(), "a click in the hall takes none")
	_done(v)


## Every kind of find has a whole picture of its own for every state it can come into, and the picture lies on the tiles that were dug.
func test_every_chamber_has_every_state() -> void:
	View.threaded = false
	for room in KINDS:
		var rec: Dictionary = View.room_of("g13_finds", room)
		var kind := ""
		for k in C6.KINDS:
			if C6.art_file(String(C6.KINDS[k].art), "x") == "x_" + room:
				kind = k
		check(kind != "", "%s is a kind of the rules" % room)
		var wing: Dictionary = C6.WINGS[C6.KINDS[kind].template]
		var dig: Array = rec.get("dig", [0, 0, 7, 5])
		check_eq(Vector2i(int(dig[2]), int(dig[3])), wing.size, "%s: as large as its wing" % room)
		for state in ["open", "worked_out", "lost"]:
			for fresh in [true, false]:
				var ch := {"art": C6.KINDS[kind].art, "state": state, "untouched": fresh, "cave": {}}
				var id := View.chamber_look(ch)
				if state == "worked_out" and String(C6.KINDS[kind].material) == "":
					continue   # nothing to work out
				check(id.begins_with("g13_finds/%s/" % room), "%s %s: %s" % [room, state, id])
				View.keep("finds", [id])
				check(View.ready(id), "%s loads" % id)
		check_eq(View.chamber_look({"art": "", "state": "digging"}), "", "a chamber being dug shows the dig")
		check_eq(View.chamber_look({"art": C6.KINDS[kind].art, "state": "filled"}), "", "a filled one nothing")
	View.leave()
	View.threaded = true


func test_a_find_from_the_first_blow_to_the_empty_vein() -> void:
	var s := X.site("quartz")
	var v := _view(s.w, s.b, s.floor)
	check_eq(_look(v, s.floor), "g13_finds/quartz_vein/fresh", "opened and untouched")
	s.find.sample[0] = "stored"
	_pulse(v, s.w)
	check_eq(_look(v, s.floor), "g13_finds/quartz_vein/open", "somebody has been at it")
	var work := _chamber(s.floor)
	check(View.uses(s.b, s.floor, work), "its picture stands")
	var items: Array = []
	v._dig_objects(s.floor, items, Color.WHITE)
	var rect: Rect2i = Works.rect_of(work)
	var plain := items.filter(func(i): return i[1].get_method() == "_sprite" and String(i[1].get_bound_arguments()[0]) in ["wall_x_plain", "wall_y_plain"] and rect.has_point(Vector2i(i[1].get_bound_arguments()[1])))
	check_eq(plain.size(), 0, "no plain rock wall in front of it")
	check(items.any(func(i): return i[1].get_method() == "_part_at"), "but its own parts")
	s.find.left = 0
	s.find.state = "worked_out"
	_pulse(v, s.w)
	check_eq(_look(v, s.floor), "g13_finds/quartz_vein/worked", "nothing left")
	check_eq(View.words(s.b, s.floor, work), "worked out", "and the name says so")
	s.find.state = "lost"
	_pulse(v, s.w)
	check_eq(_look(v, s.floor), "g13_finds/quartz_vein/lost", "fallen in")
	_done(v)


## What the drawing says in words never names an origin: the kind's name and finding belong to the HUD, from level 2 on.
func test_the_drawing_names_no_origin() -> void:
	var src := FileAccess.get_file_as_string("res://presentation/view/finds_view13.gd").to_lower()
	for word in ["ancient", "alien", "vhessar", "origin unknown", ".finding", "kind_name", "site_name"]:
		check(not src.contains(word), "no \"%s\" in the drawing" % word)
	for kind in C6.KINDS:
		var ch := {"find_id": 1, "art": C6.KINDS[kind].art, "state": "open"}
		View._facts["1/1"] = {"mark": {}, "chamber": ch, "plants": {}, "piles": {}, "trips": {}}
		check_eq(View.words({"id": 1}, {"id": 1}, {"id": 3, "kind": "wing", "template": "find_chamber", "state": "done"}), "", "%s: no word on the floor" % kind)
	View.leave()


func test_the_signs_stand_on_the_wall_and_are_worn_until_they_are_studied() -> void:
	var s := S.scene()
	var floor := S.sound_floor(s.w, s.b)
	var find := X.opened(s.w, s.b, floor, X.kind_of("exotics"))
	var v := _view(s.w, s.b, floor)
	var work := _chamber(floor)
	var signs := func(): return View.items(v, v, floor, s.b, work, 0.0).filter(func(i): return i[1].get_method() == "draw_texture")
	check_eq(signs.call().size(), 1, "one text on the wall")
	var clear: Dictionary = View.facts(s.b, floor).chamber.signs
	find.identity[0] = 1
	_pulse(v, s.w)
	check(View.facts(s.b, floor).chamber.signs.ids != clear.ids, "worn signs are other pictures")
	var at: Vector2 = signs.call()[0][1].get_bound_arguments()[1]
	check(Rect2(v.iso(work.origin.x, work.origin.y) - Vector2(176, 128), Vector2(416, 336)).has_point(at), "inside the chamber's picture")
	find.state = "lost"
	_pulse(v, s.w)
	check_eq(signs.call().size(), 0, "rubble hides them")
	View.facts(s.b, floor).chamber.signs = clear
	check_eq(signs.call().size(), 0, "and the picture of the rubble takes none, whatever it is told")
	_done(v)


# ---------------------------------------------------------------- the machines
func _facing(def: String, id := 7) -> Dictionary:
	return {"id": id, "def": def, "facing": -PI * 0.5, "moving": false, "firing": 0, "boring": "", "kind": "unit"}


func test_every_machine_has_its_own_picture_when_it_does_not_work() -> void:
	View.open_art()
	for def in View.MACHINES:
		var spec: Dictionary = View.spec_of(def)
		check_eq(ArtCatalog._man.get("vehicles", {}).get(def, {}).get("pivot"), spec.pivot, "%s is in the catalogue" % def)
		check(ArtCatalog.icon(def) != null, "%s has its icon" % def)
		for k in 8:
			var e := _facing(def)
			e.facing = k * PI * 0.25
			var spr := ArtCatalog.entity_sprite(e, Color.RED, 0.0)
			check_eq(Vector2(spr.texture.get_size()), Vector2(spec.fw, spec.fh), "%s heading %d is the machine, not the plain marker" % [def, k])
	var src := FileAccess.get_file_as_string("res://presentation/match_view.gd")
	check(src.contains("\tif Finds13.on(world):\n\t\tFindsView13.open_art()"), "a match with the finds rule loads them")


func test_a_machine_works_only_while_the_rules_say_so() -> void:
	var s := X.site("quartz")
	s.w.submit(X.work(s))
	var v := _view(s.w, s.b, s.floor)
	var proxy := _facing("a_g13_splitter", int(s.unit.id))
	var plain := ArtCatalog.entity_sprite(proxy, Color.RED, 0.0)
	var drawn := func(): return View.work_sprite(plain, proxy, s.b, s.floor, Color.RED, 0.0)
	S.run(s.w, 2)
	_pulse(v, s.w)
	var way: Dictionary = View.facts(s.b, s.floor).chamber.job
	check(int(way.get("unit", -1)) == int(s.unit.id) and not bool(way.at), "it is on its way: %s" % str(way))
	check(is_same(drawn.call(), plain), "on its way it is drawn as ever")
	X.until(s.w, func(): return X.at_work(s) and int(s.find.job.left) < int(s.find.job.total) - 30, 1500)
	_pulse(v, s.w)
	var job: Dictionary = View.facts(s.b, s.floor).chamber.job
	check(bool(job.runs) and int(job.done) > 0, "it works: %s" % str(job))
	var spr: Dictionary = drawn.call()
	check(not is_same(spr, plain), "and is drawn at work")
	check_eq(Vector2(spr.texture.get_size()), Vector2(103, 69), "at its true size")
	check_eq(spr.offset, Vector2(-43, -46), "standing on its own spot")
	proxy.facing = 0.0
	check(is_same(drawn.call(), plain), "never in another heading: the work clip has one")
	var done := int(job.done)
	proxy.facing = -PI * 0.5
	s.find.job.pause = "No power."
	for i in C6.WORK_STEP + 2:
		s.w.tick += 1
		_pulse(v, s.w)
	check(not bool(View.facts(s.b, s.floor).chamber.job.runs) and int(View.facts(s.b, s.floor).chamber.job.done) <= done + C6.WORK_STEP, "a pause holds the picture still")
	_done(v)


func test_the_cycles_of_the_clips() -> void:
	var total := int(C6.CYCLES.quartz[1])
	var seen := {}
	for t in total:
		var f := View.splitter_frame("quartz_vein", t, total)
		seen[String(f.frame).rstrip("0123456789")] = true
		for l in f.layers:
			check(View._cell_rect(View.spec_of("a_g13_splitter"), l[0], l[1], 6).rect.position.x >= 0, "%s is in its sheet" % l[1])
		if String(f.sheet) == "work":
			check_eq(String(f.layers[0][1]).trim_prefix("flow_quartz_vein_"), String(f.frame).trim_prefix("work_"), "the flow is the same frame")
	check_eq(seen.keys(), ["work_", "unload_"], "it works, then gives its hopper off")
	total = int(C6.CYCLES.exotics[1])
	for room in ["cut_stone", "ribs", "plates"]:
		var order: Array = []
		for t in total:
			var f := View.cask_frame(room, t, total)
			var clip := String(f.frame).rstrip("0123456789").trim_suffix("_")
			if order.is_empty() or order[-1] != clip:
				order.append(clip)
			check((View.spec_of("a_g13_cask").sheets.work.frames as Array).has(f.frame), "%s exists" % f.frame)
			check_eq((f.layers as Array).size(), 1 if clip in ["set", "out", "saw"] and t < total / 2 or clip == "saw" else 0, "%d %s: the block is in the rock until it is pulled out" % [t, clip])
		check_eq(order, ["set", "out", "saw", "back_" + room, "lift_" + room, "shut", "set"], "%s: the whole cycle in order" % room)
		check_eq(View.cask_frame(room, total - 1, total).frame, "set_0", "the saw robot is aboard at the end")


func test_the_spoil_truck_fills_drives_and_empties() -> void:
	var f := func(trip, moving): return View.truck_frame(trip, moving, 0.0).get("frame", "")
	check_eq(f.call({}, false), "", "an empty truck is itself")
	check_eq([0, 300, 600, 900].map(func(p): return f.call({"phase": "load", "part": p, "load": 0, "full": 20}, false)), ["", "fill_1", "fill_2", "fill_3"], "loading")
	check_eq(f.call({"phase": "drive", "load": 20, "full": 20}, true), "move12_full_0", "full and driving")
	check_eq(f.call({"phase": "drive", "load": 20, "full": 20}, false), "full", "full and waiting")
	var dump := range(0, 1000, 10).map(func(p): return f.call({"phase": "dump", "part": p, "load": 20, "full": 20}, false))
	check(dump[0] == "full" and dump.has("gate_2") and dump.has("dump_9") and dump[-1] == "back_4", "gate, plate, plate back")
	for frame in dump:
		check((View.spec_of("a_g13_ejector").sheets.states.frames as Array).has(frame), "%s exists" % frame)


## The measured bodies: the sheets' own solid pixels reach no farther than portal_view13.gd BODY says, and not much less.
func test_the_measured_bodies_are_the_sprites() -> void:
	for def in View.MACHINES:
		var spec := View.spec_of(def)
		var img := Image.load_from_file(ProjectSettings.globalize_path(View.ART + View.MACHINES[def] + "/" + String(spec.hd.file)))
		var size := Vector2i(int(spec.fw) * 2, int(spec.fh) * 2)
		var half: float = float(spec.size_m[0]) / 8.0
		var reach := 0.0
		var high := 0.0
		for row in [2, 6]:
			for y in size.y:
				for x in size.x:
					if img.get_pixel(x, row * size.y + y).a > 0.8:
						var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * 0.5 - Vector2(float(spec.pivot[0]), float(spec.pivot[1]))
						reach = maxf(reach, absf(p.x) / 32.0 - half)
						high = maxf(high, clampf(-p.x / 32.0, -half, half) * 16.0 - p.y)
		var body := PortalView13.body(def)
		check(reach <= float(body.hw) and reach > float(body.hw) - 0.03, "%s: %.3f tiles wide each way, BODY %.3f" % [def, reach, body.hw])
		check(high <= float(body.h) and high > float(body.h) - 5.0, "%s: %.1f px high, BODY %.1f" % [def, high, body.h])
		check(absf(Trips13.half_len({"def": def}) - half) <= float(body.hw) + 0.5, "%s: the length the links use belongs to this machine" % def)


## A machine at its work point stands clear of everything the picture puts on the floor (plates, ribs, blocks).
func test_the_work_point_is_clear_of_what_is_drawn() -> void:
	for kind in C6.KINDS:
		var def := C6.machine_of(kind)
		if def == "":
			continue
		var room := C6.art_file(String(C6.KINDS[kind].art), "x").trim_prefix("x_")
		var rec: Dictionary = View.room_of("g13_finds", room)
		var at := C6.work_point(kind)
		check_eq(Vector2(float(rec.work_point[0]), float(rec.work_point[1])), at, "%s: the picture and the rules have one work point" % room)
		var hw := float(PortalView13.body(def).hw)
		var len: float = float(View.spec_of(def).size_m[0]) / 8.0
		var hull := Rect2(at - Vector2(hw, len), Vector2(hw, len) * 2.0)
		check(Rect2(Vector2.ZERO, Vector2(C6.size_of(kind))).encloses(hull), "%s: with its tail inside the chamber" % room)
		for t in rec.get("blocked", []):
			var there: Array = rec.solid.filter(func(b): return floori(float(b[0])) == int(t[0]) and floori(float(b[1])) == int(t[1]))
			if check_eq(there.size(), 1, "%s: what stands on tile %s is measured" % [room, str(t)]):
				var b: Array = there[0]
				check(not hull.grow(0.1).intersects(Rect2(float(b[0]), float(b[1]), float(b[2]) - float(b[0]), float(b[3]) - float(b[1]))),
					"%s: the machine stands clear of what is on tile %s" % [room, str(t)])


# ---------------------------------------------------------------- the refinery
func test_the_refinery_while_it_is_built() -> void:
	var total := int(C6.WINGS.refinery.fit_ticks)
	var work := {"id": 1, "kind": "wing", "template": "refinery", "state": "fitting", "fit_ticks": total}
	var looks: Array = []
	for left in [total, total / 2, 1]:
		work.fit_ticks = left
		looks.append(View.plant_look({"id": 1}, work, {}))
	check_eq(looks, ["g13_refinery//dug", "g13_refinery//fit1", "g13_refinery//fit2"], "dug, plinths, machines")


func test_the_refinery_at_work_dark_and_raided() -> void:
	var s := Rf.plant_scene()
	Rf.support(s.w, X.kind_of("quartz"))
	Rf.Refine13.add_raw(s.w, s.b, "quartz", 60)
	var v := _view(s.w, s.b, s.floor)
	check_eq(View.look_of(s.b, s.floor, s.work), "g13_refinery//running", "the finished hall")
	Rf.until(s, func(): return int(Rf.plant(s).batch) > 0 and String(Rf.plant(s).pause) == "", 400)
	View._paged.clear()
	_pulse(v, s.w)
	var p := View.picture(s.b, s.floor, s.work)
	var shown := View.layers_shown(v, s.work, p, View.facts(s.b, s.floor))
	check(bool(shown.motion) and bool(shown.crew2) and not bool(shown.crew3), "machines run, three people at three posts")
	check(View.words(s.b, s.floor, s.work).contains("%"), "the name says how far: %s" % View.words(s.b, s.floor, s.work))
	var facts := View.facts(s.b, s.floor)
	facts.plants[int(s.work.id)].filled = 1
	shown = View.layers_shown(v, s.work, p, facts)
	check(bool(shown.crew0) and not bool(shown.crew1), "one person at one post")
	facts.plants[int(s.work.id)].pause = "No quartz."
	shown = View.layers_shown(v, s.work, p, facts)
	check(not bool(shown.motion) and not bool(shown.crew0), "nothing moves while it waits")
	facts.power = false
	check_eq(View.look_of(s.b, s.floor, s.work), "g13_refinery//shutdown", "no power: dark")
	facts.power = true
	s.work["enabled"] = false
	check_eq(View.look_of(s.b, s.floor, s.work), "g13_refinery//shutdown", "switched off: dark")
	s.work.erase("enabled")
	s.floor["occupied_by"] = 1
	check_eq(View.look_of(s.b, s.floor, s.work), "g13_refinery//damaged", "raiders on the floor")
	s.floor.erase("occupied_by")
	check_eq(View.pick(v, v.iso(s.work.origin.x + 3.0, s.work.origin.y + 2.0)), {"work_id": int(s.work.id)}, "a click takes the refinery")
	_done(v)


func test_the_piles_are_what_lies_there() -> void:
	var at := func(q, x): return View.piles({"piles": {"raw": {"quartz": q, "exotics": x}}})
	check_eq(at.call(0, 0), {"tubs": [], "casks": 0}, "nothing")
	check_eq(at.call(8, 1), {"tubs": [1], "casks": 1}, "one hopper, one cask")
	check_eq(at.call(40, 4), {"tubs": [4], "casks": 4}, "a full tub")
	check_eq(at.call(60, 9), {"tubs": [4, 2], "casks": 4}, "a second one, and no more casks than the pallet holds")
	for i in range(1, 5):
		check(not View.small("g13_finds", "props", "tub_quartz_vein_%d" % i).is_empty() and not View.small("g13_finds", "props", "pallet_exotics_%d" % i).is_empty(), "step %d is there" % i)
	View.leave()


# ---------------------------------------------------------------- the cavern's life (the rules come with job 7: a stand-in here)
func test_the_cavern_shows_its_life() -> void:
	var s := S.scene()
	var floor := S.sound_floor(s.w, s.b)
	var kind := ""
	for k in C6.KINDS:
		if C6.art_file(String(C6.KINDS[k].art), "x") == "x_cavern":
			kind = k
	var find := X.opened(s.w, s.b, floor, kind)
	var v := _view(s.w, s.b, floor)
	var work := _chamber(floor)
	var facts: Dictionary = View.facts(s.b, floor)
	var show := func(): return View.layers_shown(v, work, View.picture(s.b, floor, work), facts)
	facts.chamber.cave = {}
	check(not bool(show.call().fish) and not bool(show.call().bats), "nothing is known to live there: nothing moves")
	facts.chamber.cave = {"look": 0, "animals": {"cave_salamander": 6, "horseshoe_bat": 0}}
	check(bool(show.call().fish) and not bool(show.call().bats), "salamanders, no bats")
	facts.chamber.cave.animals.horseshoe_bat = 20
	check(bool(show.call().bats), "bats")
	var looks: Array = []
	for i in 3:
		facts.chamber.cave.look = i
		looks.append(View.chamber_look(facts.chamber).get_slice("/", 2))
	check_eq(looks, ["open", "harmed", "dead"], "whole, harmed, dead")
	check_eq(View.corner(work, View.picture(s.b, floor, work)), (work.origin as Vector2i) - Vector2i(0, 1), "its seventh row lies north of the dig")
	check_eq(int(View.pick(v, v.iso(work.origin.x + 5.0, work.origin.y + 3.0)).get("find_id", -1)), int(find.id), "a click takes the cavern")
	_done(v)


## A find this side knows gets its sign on the map, one nobody told it of gets none, nor does the other side see it; no finds, no signs.
func test_a_known_find_gets_its_sign_an_unknown_one_none() -> void:
	const Holo = preload("res://presentation/view/tunnel_holo13.gd")
	var s := S.scene()
	var known := S.put(s.w, s.b, s.b.understrike_floors[0], X.kind_of("quartz"))
	var hidden := S.put(s.w, s.b, s.b.understrike_floors[1], X.kind_of("quartz"))
	Finds13._know(s.w, 0, known)
	var map := Node2D.new()
	map.set_script(preload("res://tests/finds_view13_map.gd"))
	map.world = s.w
	var node: Node2D = Holo.new()
	node.mv = map
	node._process(1.0)
	check_eq(node._rows.finds, [], "nothing while the tunnel map is off")
	node.toggle()
	node._process(1.0)
	check_eq(node._rows.finds.map(func(r): return int(r.find_id)), [int(known.id)], "only the known one")
	var drawn := View.sign_pic(String(node._rows.finds[0].art), 0.0)
	check(not drawn.is_empty(), "with its own board")
	Finds13._know(s.w, 0, hidden)
	map.free_now = false
	node._process(1.0)
	check_eq(node._rows.finds.size(), 1, "nothing is read while a step runs")
	map.free_now = true
	node._process(1.0)
	check_eq(node._rows.finds.size(), 2, "the second one, once it is known")
	map.player_fid = 1
	node._process(1.0)
	check_eq(node._rows.finds, [], "the other side sees none")
	map.player_fid = 0
	map.world = make_world({"network13": true, "civil13": true})
	S.bunker(map.world, 0, 1)
	node._process(1.0)
	check_eq(node._rows.finds, [], "none in a match without finds")
	node.free()
	map.free()
	View.leave()


func test_the_surface_signs() -> void:
	for room in KINDS:
		var p := View.sign_pic({"ore_body": "c1", "quartz_vein": "c2", "crystal_body": "c3", "void": "c4", "cavern": "c5", "hot_ground": "c6", "cut_stone": "c7", "ribs": "c8", "plates": "c9"}[room], 1.0)
		check(not p.is_empty() and Rect2(Vector2.ZERO, p.texture.get_size()).encloses(p.src), "%s has a sign" % room)
	View.leave()


# ---------------------------------------------------------------- reading only, memory
func test_the_view_writes_nothing_and_gives_its_memory_back() -> void:
	var s := X.site("quartz")
	s.w.submit(X.work(s))
	S.run(s.w, 40)
	var before: String = str(s.w.state_hash())
	var v := _view(s.w, s.b, s.floor)
	v._object_items(s.floor)
	View.items(v, v, s.floor, s.b, _chamber(s.floor), 1.0)
	check_eq(str(s.w.state_hash()), before, "the same world after drawing")
	check(View.memory() > 0 and View.memory() <= 24 * 1024 * 1024, "a chamber takes %.1f MB" % (View.memory() / 1048576.0))
	View.keep("finds", [])
	View.pump()
	check(View._looks.is_empty() and View._sheets.is_empty(), "a picture nobody shows goes")
	_done(v)
	check_eq(View.memory(), 0, "a closed view holds nothing")


## Drawing works from the copies: a step on the sim's thread that changes the find changes nothing until the world is free again.
func test_drawing_reads_no_live_state() -> void:
	var s := X.site("quartz")
	var v := _view(s.w, s.b, s.floor)
	var was := _look(v, s.floor)
	s.find.state = "lost"
	View.pulse(s.w, 0, s.b, s.floor, false)
	check_eq(_look(v, s.floor), was, "the step runs: the old picture")
	s.w.tick += 1
	View.pulse(s.w, 0, s.b, s.floor, true)
	check(_look(v, s.floor) != was, "it is over: the new one")
	_done(v)
