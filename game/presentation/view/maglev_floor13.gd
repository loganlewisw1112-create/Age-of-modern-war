extends RefCounted
## G13 slice 9, the maglev terminal's floor on the bunker screen (job V1). Until its picture is wired in, uses() says no and the plain hall shows, as for any floor without
## art. The shared views already call every function here; the pictures come from art/mag_art13.gd, what moves in the hall from maglev_yard13.gd (job V2).

const TERMINAL := "maglev_terminal"


## full_floor_view13, under_floor_view: this floor is drawn here.
static func uses(_floor: Dictionary) -> bool:
	return false


## under_floor_view, with the world at rest: everything the picture needs is copied here, no reference into the world is kept.
static func read(_w, _e: Dictionary, _floor_index: int) -> void:
	pass


## under_floor_view._fit_view: sets the view's scale and place (`view.position`, `view._scale`); the hall is 48 x 29 tiles, so it pans.
static func fit(_view) -> void:
	pass


static func draw_ground(_ci: CanvasItem, _floor: Dictionary, _w, _e: Dictionary, _t: float, _mod: Color) -> void:
	pass


## The bands of what stands, as sorted items of the view: [depth in tiles, Callable].
static func prop_items(_ci: CanvasItem, _floor: Dictionary, _w, _e: Dictionary, _t: float, _mod: Color) -> Array:
	return []
