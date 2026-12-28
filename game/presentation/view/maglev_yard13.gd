extends RefCounted
## G13 slice 9, what moves in the terminal hall: trains, cars, tables, vehicles, squads, carts (job V2). maglev_floor13 (job V1) calls read and items.


static func read(_w, _e: Dictionary) -> void:
	pass


## Sorted items of the view: [depth in tiles, Callable].
static func items(_ci: CanvasItem, _t: float, _mod: Color) -> Array:
	return []
