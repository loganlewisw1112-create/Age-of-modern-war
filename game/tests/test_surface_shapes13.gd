extends "res://tests/test_base.gd"
## G13: the drawn links on the map hold no piece that the engine cannot fill (it says "Invalid polygon data" for each, every time it draws).

const Surface = preload("res://presentation/view/network_surface13.gd")


## The same picture on ground that twists it from tile `from` on: a piece whose two ends are turned against each other crosses itself.
class Folded extends "res://presentation/view/network_surface13.gd":
	var from := 0.0
	func _hm() -> Dictionary:
		return {}
	func _zoom() -> float:
		return 1.0
	func _pt(_hm: Dictionary, at: Vector2) -> Vector2:
		return Vector2(at.x * 32.0, at.y * (-32.0 if at.x >= from and posmod(floori(at.x * 2.0), 2) == 1 else 32.0))


func _segs() -> Array:
	var out: Array = []
	for state in ["boring", "open", "blocked", "collapsed", "severed"]:
		out.append({"cells": range(12).map(func(i): return Vector2i(i, 0)), "dug": 9 if state == "boring" else 12, "state": state, "lined": state == "open", "head": 8 if state == "boring" else -1,
			"from_b": false, "cut": 5 if state in ["blocked", "collapsed"] else -1, "riders": [{"at": 400, "toward_b": true, "held": false, "loaded": true}]})
	return out


func test_no_piece_without_an_area() -> void:
	var v := Folded.new()
	v.from = 1000.0
	var flat: int = v.build(_segs()).size()
	check(flat > 200, "level ground: everything is drawn (%d)" % flat)
	for from in [0.0, 6.0]:
		v.from = from
		var got: Array = v.build(_segs())
		check(got.size() < flat, "twisted from %d: %d pieces" % [from, got.size()])
		check(got.all(func(pc): return not Geometry2D.triangulate_polygon(pc[0]).is_empty()), "each can be filled")
	v.free()
	check(not Surface.drawable(PackedVector2Array([Vector2(0, -3), Vector2(9, 3), Vector2(9, -3), Vector2(0, 3)])), "a box turned against itself has no area")
	check(Surface.drawable(PackedVector2Array([Vector2(0, 0), Vector2(5, 0), Vector2(5, 3), Vector2(0, 3)])), "a box has one")
