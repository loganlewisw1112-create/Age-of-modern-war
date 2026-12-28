extends RefCounted
## Study: the six charges, large. Top row dormant, bottom row arming (0.2 - 0.5 s) and armed. Use: python -I sheet.py zz_gear_types n=1 from=0.9 to=1.0 k=140 views=front
const G = preload("../gear.gd")
const R = preload("../rig.gd")
const LEN := 1.0
const STEP := 0.170
static func info() -> Dictionary: return {"title": "Charges", "len": LEN, "loop": false, "cw": 12.2, "ch": 3.8, "px": 0.5, "py": 0.5}
static func squad(_t: float) -> Array: return []
static func spot(i: int, row: int) -> Dictionary:
	var right := Vector3(1, -1, 0).normalized()
	return {"p": right * STEP * (i - 2.5) + Vector3(0, 0, 0.095 - 0.19 * row), "x": Vector3(-0.45, -0.45, 0.60), "z": Vector3(0.40, 0.62, 0.86)}
static func effects(S: Array, T: Dictionary, t: float) -> void:
	for i in 6:
		G.charge(S, T, spot(i, 0), G.TYPES[i], {})
		G.charge(S, T, spot(i, 1), G.TYPES[i], {"armed": R.ss(0.2, 0.5, t), "t": t})
