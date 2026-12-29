extends "res://tests/wing13_base.gd"
## G13 slice 5: the air floors in the bunker view (presentation/view/air_floor13.gd): the approved picture for each floor, chosen by what its aircraft do; a floor
## that is not finished keeps the G12 building site; a floor without power stands still.

const Air = preload("res://presentation/view/air_floor13.gd")
const FFV = preload("res://presentation/view/full_floor_view13.gd")
const AirArt13 = preload("res://presentation/art/air_art13.gd")


func test_each_type_has_its_picture() -> void:
	var w := _air_world()
	var e: Dictionary = _bunkers(w, 1)[0]
	_dig(w, e, 8)
	check(AirTube13.build_now(w, e, 7, true), "tube")
	for i in C5.ORDER.size():
		AirTube13.build_floor_now(w, e, e.understrike_floors[1 + i], C5.ORDER[i])
	for i in C5.ORDER.size():
		var f: Dictionary = e.understrike_floors[1 + i]
		check(Air.uses(f) and FFV.uses(f, "hall") and FFV.uses(f, "rooms"), "%s is drawn from its picture" % C5.ORDER[i])
		check(AirArt13.shared().floor_views(C5.ORDER[i]).has(Air.view_of(f)), "one of its own: %s" % Air.view_of(f))
		check(Air.bounds(f).size.x >= 1760.0, "the whole picture is shown")
		check_eq([Air.bounds(f).position, Air.bounds(f).size.y], [Vector2(-880, -300), 920.0], "%s: the frame of the approved picture, also where rows were added above it" % f.room)
	check(not Air.uses(e.understrike_floors[0]) and not FFV.uses(e.understrike_floors[0], "hall"), "a plain floor is as before")
	var f2: Dictionary = e.understrike_floors[1]
	f2.room.remaining_ticks = 50
	check(not FFV.uses(f2, "hall"), "being fitted out: the building site")


func test_the_aircraft_choose_the_picture() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	var g := _craft(w, e, G)
	var fw: Dictionary = e.understrike_floors[W]
	var fg: Dictionary = e.understrike_floors[G]
	Air.read(w)
	check_eq([Air.view_of(fw), Air.view_of(fg)], ["wyvern_full", "gryphon_lift"], "at rest")
	for s in Air.TURNS:
		c.state = s
		g.state = s
		Air.read(w)
		check_eq([Air.view_of(fw), Air.view_of(fg)], ["wyvern_turn", "gryphon_turn"], "a craft is worked on (%s)" % s)
	g.state = "launch"
	Air.read(w)
	check_eq(Air.view_of(fg), "gryphon_lift", "a craft on its way: the lift")


func test_a_loop_ends_before_the_picture_changes_and_stands_without_power() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	var f: Dictionary = e.understrike_floors[W]
	var art = AirArt13.shared()
	Air.read(w)
	Air._now.clear()
	check_eq(Air.now(f, 0.0, true).view, "wyvern_full", "starts")
	c.state = "service"
	Air.read(w)
	var loop: float = float(art.floor_view("wyvern_full").frames) * 0.14
	check_eq(Air.now(f, loop * 0.5, true).view, "wyvern_full", "half way through it goes on")
	var next := func() -> bool: return (art._live.keys() + art._jobs.keys()).any(func(k): return String(k).begins_with("floor|wyvern_turn|"))
	check(not next.call(), "and the next picture takes no room yet")
	check_eq(Air.now(f, loop - 1.0, true).view, "wyvern_full", "a second before the end too")
	check(next.call(), "but now the next picture is asked for, to be there when the loop ends")
	art.finish()
	var n: Dictionary = Air.now(f, loop + 0.01, true)
	check_eq([n.view, int(n.frame)], ["wyvern_turn", 0], "then the other one from its first frame")
	var a := int(Air.now(f, loop + 3.0, true).frame)
	check(a > 0, "it runs")
	check_eq(int(Air.now(f, loop + 9.0, false).frame), a, "without power it stands")
	check_eq(int(Air.now(f, loop + 9.0, true).frame), a, "and goes on from there")


## An air floor is one picture, hall and rooms: the bunker view fits all of it, also with the Back Rooms switch off.
func test_the_bunker_view_fits_the_whole_picture() -> void:
	var w := _air_world()
	var e := _base(w)
	var v = load("res://presentation/view/under_floor_view.gd").new()
	v.mv = {"_world": w}
	v.entrance_id = int(e.id)
	v.content_rect = Rect2(20, 60, 1240, 520)
	v.view_mode = "hall"
	for i in [W, G]:
		v.floor_index = i
		var f: Dictionary = e.understrike_floors[i]
		v._fit_view()
		var b: Rect2 = Air.bounds(f)
		var shown := Rect2(v.position + b.position * v._scale, b.size * v._scale)
		check(v.content_rect.grow(1.0).encloses(shown), "%s: %s inside %s" % [f.room.full13, shown, v.content_rect])
		check(shown.size.x > v.content_rect.size.x * 0.5, "and not smaller than it need be")
	v.floor_index = 0
	v._fit_view()
	var plain: Vector2 = v.position
	v._fit()
	check_eq(v.position, plain, "a plain floor is fitted as before")
	v.free()


func test_drawing_reads_only() -> void:
	var w := _air_world()
	var e := _base(w)
	_craft(w, e, W)
	var before := w.state_hash()
	var ci := Node2D.new()
	Air.read(w)
	for i in 3:
		FFV.prop_items(ci, e.understrike_floors[W], "hall", w, e, i * 0.5, Color.WHITE)
		AirArt13.shared().finish()
	check_eq(FFV.prop_items(ci, e.understrike_floors[W], "hall", w, e, 1.0, Color.WHITE).size(), 5, "five bands to sort")
	check_eq(w.state_hash(), before, "the world is as it was")
	ci.free()
