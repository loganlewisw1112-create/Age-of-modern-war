extends "res://tests/rail13_base.gd"
## G13: the tunnel map (presentation/view/tunnel_holo13.gd). Off until the player asks for it, then only this side's bunkers and tunnels, broken places red, and what moves at its true place.
## It reads and never writes.

const Holo = preload("res://presentation/view/tunnel_holo13.gd")
const Ledger = preload("res://presentation/hud/tunnel_ledger13.gd")


class Map extends Node2D:
	var _world
	var player_fid := 0
	var readable := true
	func world_readable() -> bool:
		return readable


func _line(floor := 0) -> Dictionary:
	var w := _world()
	var es := _bunkers(w, 3)
	_link(w, es[0], es[1], 40)
	_link(w, es[1], es[2], 40)
	_station(w, es[0], floor)
	_station(w, es[2], 0)
	_hub(w, es[1])
	return {"w": w, "es": es, "train": _train(w, es[0], ["engine", "freight", "vehicle"])}


func _map(w) -> Array:
	var map := Map.new()
	map._world = w
	var h: Node2D = Holo.attach(map, null)
	return [map, h]


func test_off_until_asked_and_off_again() -> void:
	var s := _line()
	var got := _map(s.w)
	var h: Node2D = got[1]
	check(Holo.of(got[0]) == h, "found by the button")
	h._process(0.1)
	check(not h.on and not h.visible and h._mesh.mesh == null and h._rows.links.is_empty(), "off at the start: nothing read, nothing drawn")
	h.toggle()
	h._process(0.1)
	check(h.on and h.visible and h._mesh.mesh != null, "on")
	check_eq(h._rows.links.size(), 2, "both tunnels")
	check_eq(h._rows.bunkers.size(), s.es.size(), "every bunker of this side")
	h.toggle()
	for i in 4:
		h._process(0.1)
	check(not h.on and not h.visible, "gone after the fade")
	got[0].free()


func test_nothing_in_a_match_without_bunkers_or_for_the_other_side() -> void:
	check(Holo.attach(null, null) == null, "no match, nothing")
	var s := _line()
	check(Holo.has_any(s.w, 0) and not Holo.has_any(s.w, 1), "the button is for the side that has a bunker")
	var got: Dictionary = Holo.read(s.w, 1)
	check(got.links.is_empty() and got.bunkers.is_empty() and Holo.movers(s.w, 1).is_empty(), "the enemy sees none of it")


func test_kinds_and_broken_places() -> void:
	var s := _line()
	var w: SimWorld = s.w
	var lid := int(w.sys_state.rail13.tracks.keys()[0])
	var l: Dictionary = Holo.read(w, 0).links[0]
	check(l.kinds.all(func(k): return k == Holo.RAIL), "a railway tunnel")
	check_eq([l.breaks, l.head], [[], -1], "whole")
	check(l.from != null and l.to != null, "its ends know their bunkers")
	var at := Vector2i(l.from.mid)      # a way that starts and ends under the bunkers, as the simulation makes them
	l.cells = [at]
	while at != Vector2i(l.to.mid):
		var d := Vector2i(l.to.mid) - at
		at += Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
		l.cells.append(at)
	for end in [[0, l.from], [-1, l.to]]:
		var tip: Vector2 = (Holo.path(l, {})[0] as PackedVector2Array)[end[0]] - Holo.ViewUtil.world_to_screen_h({}, end[1].mid)
		check(absf(Holo.wall(tip, float(end[1].size)) - 1.0) < 0.05, "it ends at the wall")
	Rail13.cut_track(w, lid, [5], "test")
	l = Holo.read(w, 0).links[0]
	check_eq(l.breaks, [5], "cut there")
	check_eq(l.kinds[5], Holo.TUBE, "no rail on that tile")
	w.sys_state.network13.links[lid].state = "boring"
	w.sys_state.network13.links[lid].bore = {"from": int(w.sys_state.network13.links[lid].a), "done": 3}
	w.sys_state.rail13.tracks.erase(lid)
	l = Holo.read(w, 0).links[0]
	check_eq([l.kinds[3], l.kinds[4], l.head], [Holo.TUBE, Holo.PLAN, 3], "dug up to the machine, planned beyond it")
	check_eq(Holo.colour(Holo.TUBE, "boring"), Holo.C_WORK, "amber while it is dug")
	check_eq(Holo.colour(Holo.TUBE, "collapsed"), Holo.C_BROKEN, "red when it is lost")


func test_the_mesh_covers_the_way_without_a_hole() -> void:
	var rows := {"links": [{"id": 1, "cells": range(12).map(func(i): return Vector2i(i, 0)), "kinds": range(12).map(func(i): return Holo.TUBE if i < 8 else Holo.PLAN), "lined": range(4), "state": "boring", "breaks": [2],
		"head": 7, "from": null, "to": null}], "bunkers": [{"id": 5, "mid": Vector2(-2, 0), "size": 3, "name": "BUNKER 1", "floors": [{"name": "Storage", "look": ""}, {"name": "Power", "look": "alarm"}]}], "finds": []}
	var a: Array = Holo.build(rows, {}, 1.0).surface_get_arrays(0)
	check_eq((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), (11 + 1 + 2 + 3 + 2 * 3 + 1 + 2) * 6, "one piece between two points, one thread, two marks, three edges, three panes a floor, an alarm, the shaft and the ring")
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for i in 4:
		check(is_equal_approx(uv[i * 4 + 2].x, uv[i * 4 + 4].x), "the light runs on from piece %d to the next" % i)
	check(Holo.build({"links": [], "bunkers": [], "finds": []}, {}, 1.0) == null, "nothing to show")


func test_movers_lie_in_the_open_line() -> void:
	check_eq(Holo.spans({"cars": 3, "dir": 1}, 2.0, 20), [[2.0, 0.0]], "two cars are still in the station")
	check_eq(Holo.spans({"cars": 2, "dir": -1}, 5.0, 20).size(), 2, "both are out")
	check_eq(Holo.spans({"cars": 0, "dir": 1}, 19.0, 20), [[18.65, 19.0]], "a vehicle at the end")


func test_looking_changes_nothing_and_waits_for_the_step() -> void:
	var s := _line()
	var w: SimWorld = s.w
	_run(w, 5)
	var was: String = w.state_hash()
	var got := _map(w)
	got[0].readable = false
	got[1].toggle()
	got[1]._process(0.1)
	check(got[1]._rows.links.is_empty(), "not while a step runs")
	got[0].readable = true
	got[1]._process(0.3)
	check_eq(got[1]._rows.links.size(), 2, "then")
	(got[1]._rows.links[0].cells as Array).clear()
	check_eq(w.state_hash(), was, "copies: the world is as it was")
	got[0].free()


func test_floors_lift_and_depth_are_the_true_ones() -> void:
	var s := _line(1)
	var w: SimWorld = s.w
	var got: Dictionary = Holo.read(w, 0)
	for b in got.bunkers:
		var e: Dictionary = w.entities[b.id]
		check_eq((b.floors as Array).size(), (e.understrike_floors as Array).size(), "every floor")
	check_eq(Holo.floor_row({"room": {"type": "power"}}), {"name": "Power", "look": ""}, "a room")
	check_eq(Holo.floor_row({}).look, "idle", "nothing in it")
	check_eq(Holo.floor_row({"room": {"type": "power", "remaining_ticks": 5}}).look, "work", "being fitted")
	check_eq(Holo.floor_row({"room": {"type": "power"}, "raid": {}}).look, "alarm", "raided")
	check_eq([Holo.floor_row({"room": {"type": "station"}}).look, Holo.floor_row({"room": {"type": "maglev_terminal"}}).look], ["rail", "maglev"], "stations in the colour of their line")
	var l := {"cells": range(21).map(func(i): return Vector2i(i, 0)), "from": {"floor": 2}, "to": {"floor": 6}}
	check_eq([Holo.deep(l, 0), Holo.deep(l, 20)], [Holo.room_at(2), Holo.room_at(6)], "from floor to floor")
	l.to = null
	check_eq(Holo.deep(l, 20), Holo.room_at(2), "level when the other end is not ours")
	var e: Dictionary = s.es[0]
	check_eq(Holo.lifts(w, 0)[int(e.id)], 0.0, "the lift waits at the top")
	e.understrike_lift = {"floor_id": int(e.understrike_floors[0].id), "phase": "travelling", "ticks": 5, "travel": 10, "up": false}
	check_eq(Holo.lifts(w, 0)[int(e.id)], 0.5, "half way down to B1")


func test_the_ledger_says_what_the_mouse_is_on() -> void:
	var s := _line()
	var w: SimWorld = s.w
	var got := _map(w)
	var h: Node2D = got[1]
	h.toggle()
	h._process(0.1)
	var b: Dictionary = h._rows.bunkers[0]
	var o := Holo.ViewUtil.world_to_screen_h({}, b.mid)
	check_eq(h.under(o), {"what": "bunker", "id": b.id, "floor": 0}, "a bunker")
	var low := o + Vector2(0, Holo.HALF_TILE.y * b.size + Holo.GAP * 0.5)
	check_eq(h.under(low).floor, 1, "its first floor")
	check(h.under(Vector2(-90000, 0)).is_empty(), "nothing out there")
	var all: Array = Holo.lines(w, 0, h._rows, [], {})
	check_eq([all[0].t, all[1].r], ["Underground", str(s.es.size())], "the whole network")
	check(all.any(func(r): return r.t == "Rail tunnels" and r.r == "2"), "each kind counted")
	var of: Array = Holo.lines(w, 0, h._rows, [], {"what": "bunker", "id": b.id, "floor": 1})
	check_eq(of.filter(func(r): return String(r.t).begins_with("B")).size() - 1, (b.floors as Array).size(), "its title and one line a floor")
	check(of[1].lit and not of[0].lit, "the floor under the mouse is lit")
	check(of.back().t == "Tunnels to" and of.back().r != "", "and where it leads")
	var l: Dictionary = h._rows.links[0]
	of = Holo.lines(w, 0, h._rows, [{"link": l.id}], {"what": "link", "id": l.id})
	check_eq([of[0].t, of.back().r], ["Rail tunnel", "1"], "a tunnel and what is in it")
	l.breaks = [3]
	check(Holo.lines(w, 0, h._rows, [], {"what": "link", "id": l.id}).any(func(r): return r.r == "cut"), "cut")
	check_eq(Holo.lines(w, 0, h._rows, [], {"what": "link", "id": 99999})[0].t, "Underground", "what is gone is not spoken of")
	var m := {"key": "t1", "link": l.id, "dir": 1, "cars": 3, "loaded": 2, "held": true}
	of = Holo.lines(w, 0, h._rows, [m], {"what": "mover", "id": "t1"})
	check_eq([of[0].t, of[1].r, of[2].r, of[3].r], ["Train", l.to.name, "3, 2 loaded", "waiting"], "a train")
	got[0].free()


func test_a_click_keeps_it() -> void:
	var s := _line()
	var got := _map(s.w)
	var h: Node2D = got[1]
	h.toggle()
	h.over = {"what": "link", "id": 4}
	var click := func(down: Vector2, up: Vector2) -> void:
		for q in [[true, down], [false, up]]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = q[0]
			e.position = q[1]
			h._unhandled_input(e)
	click.call(Vector2.ZERO, Vector2(80, 0))
	check(h.pick.is_empty(), "a drag is no click")
	click.call(Vector2.ZERO, Vector2(1, 0))
	h.over = {}
	check_eq(h.target(), {"what": "link", "id": 4}, "still spoken of when the mouse is gone")
	click.call(Vector2.ZERO, Vector2.ZERO)
	check(h.target().is_empty(), "a click on nothing lets it go")
	got[0].free()


func test_the_ledger_stays_in_the_window() -> void:
	check_eq(Ledger.inside(Vector2(-50, 9000), Vector2(236, 200), Vector2(1280, 720)), Vector2(0, 520), "pulled back in")
	check_eq(Ledger.inside(Vector2(30, 40), Vector2(236, 900), Vector2(1280, 720)), Vector2(30, 0), "too tall for it: from the top")
	var l: Control = Ledger.new()
	l.tell([Holo._line("a", "", Color.WHITE, "title"), Holo._line("b")], {"what": "link", "id": 1}, false)
	check_eq(l.tall(), Ledger.HEAD + Ledger.ROW + Ledger.PAD, "as tall as its lines")
	l._t = 5.0
	l.tell([], {"what": "link", "id": 1}, false)
	check_eq(l._t, 5.0, "the same thing is not written anew")
	l.tell([], {}, false)
	check_eq(l._t, 0.0, "another is")
	l.free()


func test_the_ledger_is_dragged_and_remembers_its_place() -> void:
	var l: Control = Ledger.new()
	l.position = Vector2(12, 220)
	var send := func(e: InputEvent, at: Vector2) -> void:
		e.position = at
		l._gui_input(e)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	send.call(InputEventMouseMotion.new(), Vector2(90, 90))
	check_eq(l.position, Vector2(12, 220), "it does not follow a mouse that holds nothing")
	send.call(down, Vector2(20, 10))
	send.call(InputEventMouseMotion.new(), Vector2(320, 110))
	check_eq(l.position, Vector2(312, 320), "moved with the mouse")
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	send.call(up, Vector2(20, 10))
	var again: Control = Ledger.new()
	again._ready()
	check_eq(again.position, Vector2(312, 320), "the next one stands there")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ledger.FILE))
	l.free()
	again.free()


func test_odd_cases() -> void:
	var s := _line()
	var w: SimWorld = s.w
	var got := _map(w)
	var h: Node2D = got[1]
	h.toggle()
	h._process(0.1)
	# the engine may only drop the model when its deepest floor is out of the window too
	var deep := {"links": [], "finds": [], "bunkers": [{"id": 1, "mid": Vector2.ZERO, "size": 3, "name": "B", "floors": range(15).map(func(_i): return {"name": "x", "look": ""})}]}
	var m: ArrayMesh = Holo.build(deep, {}, 1.0)
	check(m.custom_aabb.end.y >= Holo.HALF_TILE.y * 3 + Holo.plate_at(15) * Holo.GAP, "its bounds hold all 15 floors")
	for a in m.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		if a.a > 250.0 / 255.0:
			check(false, "a corner deeper than the colour can say")
			break
	# a tunnel of two tiles, and one that lies wholly under its bunkers
	for n in [2, 3]:
		var l := {"id": 7, "cells": range(n).map(func(i): return Vector2i(i, 0)), "kinds": range(n).map(func(_i): return Holo.TUBE), "lined": [], "state": "open", "breaks": [0, n - 1], "head": n - 1,
			"from": {"id": 1, "mid": Vector2(0.5, 0.5), "size": 3, "floor": 1, "name": "a"}, "to": {"id": 2, "mid": Vector2(n - 0.5, 0.5), "size": 3, "floor": 15, "name": "b"}}
		var mesh: ArrayMesh = Holo.build({"links": [l], "bunkers": [], "finds": []}, {}, 1.0)
		check(mesh != null, "%d tiles" % n)
		for p in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if not (is_finite(p.x) and is_finite(p.y)):
				check(false, "a corner that is no number")
				break
		check_eq(Holo.lines(w, 0, {"links": [l], "bunkers": [], "finds": []}, [], {"what": "link", "id": 7})[2].r, "cut", "and words for it")
	# what was clicked and is lost is let go
	var lid := int(h._rows.links[0].id)
	h.pick = {"what": "link", "id": lid}
	h._process(0.3)
	check(not h.pick.is_empty(), "kept while it is there")
	w.sys_state.rail13.tracks.erase(lid)
	w.sys_state.network13.links.erase(lid)
	h._process(0.3)
	check(h.pick.is_empty(), "let go when it is gone")
	# the camera turned: the model at once
	var was: Mesh = h._mesh.mesh
	Holo.ViewUtil.view_facing = 1
	h._process(0.01)
	check(h._mesh.mesh != was, "turned with the camera")
	Holo.ViewUtil.view_facing = 0
	# a bunker lost while the map is on
	var id := int(s.es[0].id)
	h.pick = {"what": "bunker", "id": id, "floor": 1}
	s.es[0].owner = 1
	h._process(0.3)
	check(h.pick.is_empty() and not h._rows.bunkers.any(func(b): return b.id == id), "it is no longer ours to see")
	w.factions[1]["faction_def"] = "machine"
	check(not Holo.has_any(w, 1), "and no tunnel map for a side that does not play the network")
	got[0].free()
