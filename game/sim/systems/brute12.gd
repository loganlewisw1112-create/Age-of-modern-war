extends RefCounted
## G12 slice 5a (owner, 2026-12-03): the Gorilla Brute fights with its fists, not a gun.
##   Against a wall or building: it stands up on its hind legs and brings both fists down on it (the ordinary hit).
##   Against units: the same blow lands on the ground. Every enemy body light enough to be thrown (single soldiers,
##   light drones and crawlers: Blast8.mass > 0) within `radius` tiles of the impact is thrown away from it, up to
##   `throw_m` metres at the centre and less toward the edge, and lands with the usual fall damage and knock-down.
## A unit definition opts in with `slam12: {radius, throw_m, throw_edge}`. Runs from Morale.tick on this tick's
## Damage events, one slam per Brute per tick. No state of its own: the flights are Blast8's (saved, hashed).
## Emits "BruteSlam" {id, owner, pos, kind: "wall" | "ground", thrown, radius (ground only)}; the view draws a dust
## ring for a ground slam and a puff for a wall slam (presentation/view/fx_layer.gd).

const Blast8 = preload("res://sim/systems/blast8.gd")


static func rules_of(def_id: String) -> Dictionary:
	return Content.unit(def_id).get("slam12", {})


static func on_tick(w: SimWorld) -> void:
	if w.events.is_empty():
		return
	var slams: Array = []   # [brute, target or null]
	var seen := {}
	for ev in w.events:
		if String(ev.type) != "Damage":
			continue
		var sid := int(ev.get("shooter", -1))
		if seen.has(sid):
			continue
		var s = w.entities.get(sid)
		if s == null or String(s.get("kind", "")) != "unit" or rules_of(String(s.def)).is_empty():
			continue
		seen[sid] = true
		slams.append([s, w.entities.get(int(ev.get("target", -1)))])
	for rec in slams:
		_slam(w, rec[0], rec[1])


static func _slam(w: SimWorld, s: Dictionary, t) -> void:
	var r := rules_of(String(s.def))
	var sp: Vector2 = s.pos
	if t != null and String(t.get("kind", "")) != "unit":
		w.emit("BruteSlam", {"id": int(s.id), "owner": int(s.owner), "pos": sp, "kind": "wall", "thrown": 0})
		return
	# the fists land on the target, or just ahead of the Brute when the blow killed it
	var at: Vector2 = t.pos if t != null else sp + Vector2.RIGHT.rotated(float(s.get("facing", 0.0))) * 1.5
	var rad := maxf(float(r.get("radius", 2.5)), 0.1)
	var far := float(r.get("throw_m", 9.0))
	var near := float(r.get("throw_edge", 3.0))
	var ids: Array = []
	for id in w.entities:
		var e: Dictionary = w.entities[id]
		if String(e.get("kind", "")) == "unit" and int(e.id) != int(s.id) and w.is_enemy(int(s.owner), int(e.owner)) \
				and (e.pos as Vector2).distance_to(at) <= rad:
			ids.append(int(id))
	ids.sort()
	var n := 0
	if Blast8.registered():
		for id in ids:
			var e: Dictionary = w.entities[id]
			if Blast8.mass(e) <= 0.0 or Blast8.flying(w, id) or bool(Content.unit(String(e.def)).get("is_air", false)):
				continue
			var d := (e.pos as Vector2).distance_to(at)
			# thrown away from the Brute, not from the exact impact point, so the blow clears its front
			Blast8._throw(w, e, sp.lerp(at, 0.5), lerpf(far, near, clampf(d / rad, 0.0, 1.0)), 0, int(s.id))
			n += 1
	w.emit("BruteSlam", {"id": int(s.id), "owner": int(s.owner), "pos": at, "kind": "ground", "thrown": n, "radius": rad})
