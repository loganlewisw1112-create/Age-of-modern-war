extends "res://tools/art/g13_life_med_crew.gd"
## Soft light for the life support floor and the commons: pools that fade out and end at a wall, fire and torch light made of them.


## A round pool of light (or steam) that fades to its edge; r in metres. Overlapping pools stay under 0.6 alpha: from there the renderer draws an outline.
## clip (tiles) = the floor it may lie on, so it does not cross a wall.
static func soft(pt: Dictionary, c: Vector3, r: float, col: Color, clip := Rect2()) -> void:
	const RINGS := 9
	var a := 1.0 - pow(1.0 - col.a, 1.0 / RINGS)
	for k in RINGS:
		var ring := PackedVector2Array()
		for i in 24:
			var t := TAU * i / 24.0
			ring.append(Vector2(c.x + cos(t) * r * (k + 1) / RINGS / 4.0, c.y + sin(t) * r * (k + 1) / RINGS / 4.0))
		var parts: Array = [ring]
		if clip.has_area():
			parts = Geometry2D.intersect_polygons(ring, PackedVector2Array([clip.position, Vector2(clip.end.x, clip.position.y), clip.end, Vector2(clip.position.x, clip.end.y)]))
		for p in parts:
			pg(pt, Array(p).map(func(v: Vector2): return Vector3(v.x, v.y, c.z)), Color(col.r, col.g, col.b, a), Vector3.ZERO)


## The kit's flames over a pool of light that ends at `clip`.
static func fire(S: Array, x: float, y: float, z: float, k: float, clip: Rect2) -> void:
	soft(M.part(S, 2), Vector3(x, y, 0.05), 5.0 * k, Color(1.0, 0.5, 0.15, 0.25), clip)
	var pt := M.part(S, 2)
	for i in 7:
		var dx := 0.09 * (i - 3)
		var h := (0.7 + 0.8 * fposmod(i * 0.618 + PH * 3.0, 1.0)) * k
		pg(pt, [Vector3(x + dx - 0.09, y - dx * 0.4, z), Vector3(x + dx + 0.09, y - dx * 0.4, z), Vector3(x + dx, y - dx * 0.4, z + h * 1.5)], Color8(232, 92, 30), Vector3.ZERO)
		pg(pt, [Vector3(x + dx - 0.045, y - dx * 0.4 + 0.02, z), Vector3(x + dx + 0.045, y - dx * 0.4 + 0.02, z), Vector3(x + dx, y - dx * 0.4 + 0.02, z + h * 0.8)], Color8(255, 210, 70), Vector3.ZERO)


## Someone with a torch on a floor without power: the figure is lit, a beam runs from the lamp (hand, tiles and metres) to what it lights.
static func torch(S: Array, hand: Vector3, at: Vector3, r: float, who: Callable) -> void:
	var pt := M.part(S, 2)
	soft(pt, at, r, Color(1.0, 0.93, 0.7, 0.5))
	var d := Vector2(at.x - hand.x, at.y - hand.y).normalized().orthogonal() * r / 14.0
	pg(pt, [hand, Vector3(at.x + d.x, at.y + d.y, at.z), Vector3(at.x - d.x, at.y - d.y, at.z)], Color(1.0, 0.93, 0.7, 0.16), Vector3.ZERO)
	SIGNS.append(func(Sx: Array) -> void:
		who.call(Sx)
		cz(M.part(Sx, 3), hand.x, hand.y, hand.z - 0.05, hand.z + 0.07, 0.07, Color8(255, 250, 214), 6))
