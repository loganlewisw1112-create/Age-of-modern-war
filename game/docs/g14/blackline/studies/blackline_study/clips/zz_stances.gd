extends RefCounted
const R = preload("../rig.gd")
static func info() -> Dictionary: return {"title": "stances", "len": 1.0, "loop": false}
static func pose(t: float) -> Dictionary: return R.combat() if t < 0.5 else R.ready()
