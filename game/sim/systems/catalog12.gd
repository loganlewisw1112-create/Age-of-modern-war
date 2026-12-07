extends RefCounted
## G12 catalog units: the rules no earlier system covers.
##   front_wall {mult, arc_deg, radius, cover, vs}   Paladin: a shield robot that stands in front of soldiers. The
##     `cover` nearest friendly foot units within `radius` take damage x `mult` from weapons of a class in `vs`,
##     when the shot comes from inside the wall's front arc (`arc_deg`, centred on the way the wall faces).
##   machine_light_mult (weapon field)   Panthera pounce: against a Machine unit with light armour the hit does its
##     damage x this, in place of the armour table (the melee row gives 0 to light armour). Other targets keep the table.
## No saved state. The wall list is a cache keyed by next_id; who each wall covers is a cache keyed by tick.

const G4bMech = preload("res://sim/systems/g4b_mech.gd")
const ML_CLS := "melee_ml12"   # class of a machine_light_mult hit: no row in the armour, cover or suppression tables


## Ids of every live unit whose definition has a front wall. Grows as new ids appear; never rescans old ids.
static func _walls(w: SimWorld) -> Array:
	var c = w.cache.get("c12_walls")
	var nid := int(w.next_id)
	if c == null:
		c = {"next_id": nid, "ids": []}
		for id in w.entities:
			if _is_wall(w.entities[id]):
				c.ids.append(int(id))
		c.ids.sort()
		w.cache["c12_walls"] = c
	elif int(c.next_id) != nid:
		for id in range(int(c.next_id), nid):
			var e = w.entities.get(id)
			if e != null and _is_wall(e):
				c.ids.append(id)
		c.next_id = nid
	return c.ids


static func _is_wall(e: Dictionary) -> bool:
	return String(e.get("kind", "")) == "unit" and Content.unit(String(e.def)).has("front_wall")


## {covered unit id: [[wall pos, wall facing, cos half arc, mult, vs], ...]} for this tick.
static func _covered(w: SimWorld) -> Dictionary:
	var c = w.cache.get("c12_cover")
	if c != null and int(c[0]) == w.tick and int(c[2]) == int(w.next_id):
		return c[1]
	var out := {}
	for id in _walls(w):
		var e = w.entities.get(id)
		if e == null or float(e.get("hp", 0.0)) <= 0.0:
			continue
		var fw: Dictionary = Content.unit(String(e.def)).front_wall
		var near: Array = []
		for u in G4bMech.near_units(w, Vector2(e.pos), float(fw.get("radius", 1.2))):
			if int(u.id) == id or not (int(u.owner) == int(e.owner) or w.is_ally(int(u.owner), int(e.owner))):
				continue
			var ud: Dictionary = Content.unit(String(u.def))
			if String(ud.get("move_class", "")) != "foot" or ud.has("front_wall"):
				continue
			near.append([Vector2(e.pos).distance_squared_to(Vector2(u.pos)), int(u.id)])
		near.sort()
		var rec := [Vector2(e.pos), Vector2.from_angle(float(e.get("facing", 0.0))),
			cos(deg_to_rad(float(fw.get("arc_deg", 90.0)) * 0.5)), float(fw.get("mult", 0.4)), fw.get("vs", ["small_arms"])]
		for i in mini(int(fw.get("cover", 1)), near.size()):
			var uid := int(near[i][1])
			if not out.has(uid):
				out[uid] = []
			out[uid].append(rec)
	w.cache["c12_cover"] = [w.tick, out, int(w.next_id)]
	return out


## Damage factor on t for a hit from src with weapon stats s. 1.0 unless a front wall covers t against this shot.
static func front_wall_mult(w: SimWorld, src: Dictionary, s: Dictionary, t: Dictionary) -> float:
	if _walls(w).is_empty() or String(t.get("kind", "")) != "unit" or not src.has("pos"):
		return 1.0
	var recs = _covered(w).get(int(t.id))
	if recs == null:
		return 1.0
	var cls := String(s.get("cls", s.get("class", "")))
	var best := 1.0
	for rec in recs:
		if not (rec[4] as Array).has(cls):
			continue
		var dv: Vector2 = Vector2(src.pos) - Vector2(rec[0])
		if dv.length_squared() < 0.0001 or dv.normalized().dot(Vector2(rec[1])) < float(rec[2]):
			continue
		best = minf(best, float(rec[3]))
	return best


## Stats for one hit of s on t. Combat stats carry "ml12" only for a weapon with machine_light_mult. Against a Machine
## unit with light armour: a copy with damage x ml12 and a class with no armour-table row (the table then multiplies
## by 1; no cover or suppression row either, as for melee). Any other target: s itself.
static func vs_machine_light(s: Dictionary, t: Dictionary) -> Dictionary:
	if not s.has("ml12") or String(t.get("kind", "")) != "unit":
		return s
	var d: Dictionary = Content.unit(String(t.def))
	if String(d.get("faction", "")) != "machine" or String(d.get("armor", "infantry")) != "light":
		return s
	var s2 := s.duplicate()
	s2.damage = float(s.damage) * float(s.ml12)
	s2.cls = ML_CLS
	return s2
