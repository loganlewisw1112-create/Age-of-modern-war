extends RefCounted
## End of G13: raiders hold B1 and not one soldier is left in the bunker. If its only Barracks lies on that floor it trains nobody, and nobody on the
## surface could get in: the bunker was lost for good. Now Secure Sector on B1 calls in armed infantry who stand at the entrance on the surface.
## No state of its own. G13 off: nothing changes.

const MOST := 8          # soldiers who go in on one order (PROVISIONAL; the practice garrison of B1)
const NEAR := 4.0        # tiles from the entrance's edge
const CALL := "Raiders hold B1 and no soldier is left in this bunker. Walk armed infantry up to its entrance on the surface, then order Secure Sector here."


static func _lost(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> bool:
	return w.sys_state.has("network13") and floor.has("occupied_by") and int(floor.id) == int(entrance.understrike_floors[0].id) \
		and SimWorld.Understrike11.bunked_infantry(entrance).is_empty()


## Ids of the soldiers who would go in, in id order.
static func squad(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> Array:
	if not _lost(w, entrance, floor):
		return []
	var reach := float(entrance.size) * 0.5 + NEAR
	return SimWorld.Understrike11._nearby_guards(w, entrance).filter(func(id):
		var unit: Dictionary = w.entities[id]
		var def := Content.unit(String(unit.def))
		return String(def.get("weapon", "")) != "" and not bool(def.get("can_build", false)) and Vector2(unit.pos).distance_to(Vector2(entrance.pos)) <= reach).slice(0, MOST)


## What to do when no other Barracks of this bunker can send anybody, else "".
static func advice(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> String:
	if not _lost(w, entrance, floor):
		return ""
	for other in entrance.understrike_floors:
		if other != floor and String(other.get("room", {}).get("type", "")) == "barracks" and not other.has("occupied_by"):
			return ""
	return CALL


static func enter(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	var ids := squad(w, entrance, floor)
	if ids.is_empty():
		return
	for id in ids:
		var unit: Dictionary = w.entities[id]
		unit.erase("patrol")
		unit.erase("guard")
		unit.target = -1
		unit.understrike_floor_id = int(floor.id)
	SimWorld.Understrike11.quarter_squad(w, entrance, ids)
