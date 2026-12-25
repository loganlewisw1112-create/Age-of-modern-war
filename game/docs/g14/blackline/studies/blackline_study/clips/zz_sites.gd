extends RefCounted
## Stills of the four raid locations. VSTAGE=<site>:<state> picks one (sites/<site>.gd).
const K = preload("../veh_kit.gd")
static var _a = null
static func q() -> PackedStringArray: return K.env("VSTAGE", "compound:shut").split(":")
static func site():
	if _a == null:
		_a = load((new() as RefCounted).get_script().resource_path.get_base_dir() + "/../sites/" + q()[0] + ".gd")
	return _a
static func info() -> Dictionary:
	return {"title": "Sites", "len": 1.0, "loop": false, "cw": 400, "ch": 300, "paint": site().paint(q()[1]), "fx": site().has_method("fx"), "lamps": site().lamps(q()[1]) if site().has_method("lamps") else []}
static func squad(_t: float) -> Array: return site().robots(q()[1])
static func props(S: Array, T: Dictionary, _t: float) -> void:
	preload("../blackline_model.gd").rng.seed = 7
	site().build(S, T, q()[1])
static func effects(S: Array, T: Dictionary, t: float) -> void:
	if site().has_method("fx"):
		site().fx(S, T, q()[1])
