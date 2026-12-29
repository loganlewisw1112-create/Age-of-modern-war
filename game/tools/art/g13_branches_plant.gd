extends "res://tools/art/g13_branches_hull.gd"
## Planted faults for g13_branches_check.gd --plant: the Watchdog's shield that stays with the hull while the gun station under it turns, or
## (cradle) that is bolted to the gun cradle and tips up with it instead of standing on the ring.
var cradle := false


func turret_t(a: Dictionary, r: int, o := Vector2.ZERO) -> Dictionary:
	if not cradle:
		return hull_t(a, r, o)
	var p: Dictionary = a.get("pose", {}) if a.get("pose") is Dictionary else {}
	var at := Vector3(0.35, 0.0, 1.7)
	return M.sub(M.sub(super(a, r, o), at, 0.0, float(p.get("elev", 0.0))), -at)
