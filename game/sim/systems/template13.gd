extends RefCounted
## G13 slice 7 TPL-02 on the surface: templates as one line of Fortify (CONTRACTS_S7 section 7.6). STUB of job 1: every function that a shared file calls stands
## here with its final name and arguments; orders are refused in words and nothing is written. Job 7 (s7-sim5) fills the bodies and the table CS7.TEMPLATES.
## No state of its own and no tick: a placed template is a line of Fortify's state with `tpl13`.

const NOT_BUILT := "Building templates are not built yet."


## Network13.validate_command for the template13_* orders: side and field types are checked, unit_ids holds only own live units (world._common_validate).
static func validate(_w: SimWorld, _cmd: Dictionary) -> String:
	return NOT_BUILT


static func apply(_w: SimWorld, _cmd: Dictionary) -> void:
	pass


## The templates side fid can place, [] for a side that may not.
static func list(_w: SimWorld, _fid: int) -> Array:
	return []


## The best three places around a cell: [{origin, rot, score, blocked}]. Pure, no random source.
static func sites(_w: SimWorld, _fid: int, _template: String, _around: Vector2i) -> Array:
	return []


## {parts [{n, def, cell, state, why, cost}], lanes_ok, cost, power, why}. Pure.
static func check(_w: SimWorld, _fid: int, _template: String, _origin: Vector2i, _rot: int, _skip: Array) -> Dictionary:
	return {"parts": [], "lanes_ok": false, "cost": {}, "power": 0, "why": NOT_BUILT}
