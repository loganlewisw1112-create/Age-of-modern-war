extends "res://tests/test_base.gd"
## G13 B-212: a unit that stands still when the game is saved moves the same in the loaded world as in the live one once it is ordered to move.
## Save to a real file, load, give the same order on both worlds the same tick (Movement.apply_command, the route _apply_due_commands
## takes), then compare state_hash every tick for 600 ticks. The practice13_s2 raid party is the case that broke: practice13 sets a
## scout on its place by writing its pos, and the native held steering kept the old position in the live world only.

const SaveSystem = preload("res://sim/save_system.gd")
const Movement = preload("res://sim/systems/movement.gd")

const TICKS := 600


func _cfg(g13: bool) -> Dictionary:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	if g13:
		c.network13 = true
		c.practice13 = true
		c.practice13_s2 = true
	return c


func _load(w: SimWorld, label: String) -> SimWorld:
	var path := "user://still13-%s.sav" % label
	var err := SaveSystem.save(w, path)
	var l: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	check(err == "" and l != null, "%s: save/load failed: %s" % [label, err])
	return l


## Orders `ids` to move by `by` on both worlds, steps both TICKS ticks; true when every tick hashes the same.
func _same_after_move(w: SimWorld, l: SimWorld, ids: Array, kind: String, by: Vector2, label: String) -> bool:
	if not check_eq(l.state_hash(), w.state_hash(), "%s: hash differs at the load tick" % label):
		return false
	var start := Vector2(w.entities[int(ids[0])].pos)
	for id in ids:
		var e: Dictionary = w.entities[int(id)]
		var cmd := {"type": kind, "issuer": int(e.owner), "unit_ids": [int(id)], "target": Vector2(e.pos) + by}
		Movement.apply_command(w, cmd.duplicate(true))
		Movement.apply_command(l, cmd.duplicate(true))
	var went := 0.0   # farthest the first unit got from where it stood (the practice walks a party scout back to its place)
	for i in TICKS:
		w.step()
		l.step()
		if w.entities.has(int(ids[0])):
			went = maxf(went, Vector2(w.entities[int(ids[0])].pos).distance_to(start))
		if w.state_hash() != l.state_hash():
			var u := int(ids[0])
			check(false, "%s: live and loaded worlds differ at tick %d (unit %d live %s loaded %s)" % [label, w.tick, u,
				str(w.entities[u].pos) if w.entities.has(u) else "-", str(l.entities[u].pos) if l.entities.has(u) else "-"])
			return false
	return check(went > 0.1, "%s: unit %d never moved (%.2f tiles), so the test proves nothing" % [label, int(ids[0]), went])


func test_g12_idle_unit_moves_the_same_after_a_load() -> void:
	var w := SimWorld.new_match(_cfg(false))
	w.run_ticks(200)
	var uid := -1
	var keys: Array = w.entities.keys()
	keys.sort()
	for id in keys:
		var e: Dictionary = w.entities[id]
		if String(e.get("kind", "")) == "unit" and int(e.owner) == 0 and String(e.order.get("type", "")) == "idle" and not bool(e.get("moving", false)):
			uid = int(id)
			break
	if not check(uid >= 0, "no idle unit of side 0 at tick 200"):
		return
	var l := _load(w, "g12")
	if l != null:
		_same_after_move(w, l, [uid], "move", Vector2(6.0, 2.0), "g12 unit %d" % uid)


func test_practice_party_on_its_places_moves_the_same_after_a_load() -> void:
	var w := SimWorld.new_match(_cfg(true))
	var ids: Array = []
	var bunkers: Array = w.sys_state.network13.bunkers.keys()
	bunkers.sort()
	var keep := w.submit({"type": "network13_keep", "issuer": 0, "building_id": int(bunkers[1]), "key": "fuel", "amount": 200, "source": int(bunkers[0])})
	check(bool(keep.ok), "the keep order that sends the raid is refused: %s" % str(keep))
	var reopened := false
	while w.tick < 4000:
		var net: Dictionary = w.sys_state.network13
		if not reopened and w.tick > 40 and (net.get("shipments", {}) as Dictionary).is_empty():   # the practice's cave-in shuts the link
			var lid: int = net.links.keys()[0]
			if String(net.links[lid].state) != "open":
				w.submit({"type": "network13_reopen_link", "issuer": 0, "building_id": int(bunkers[0]), "link_id": lid})
			reopened = true
		w.step()
		var s2: Dictionary = w.sys_state.network13.practice.get("s2", {})
		ids = s2.get("ids", [])
		if String(s2.get("raid", "")) == "sent" and not ids.is_empty() \
				and ids.all(func(id): return w.entities.has(int(id)) and String(w.entities[int(id)].order.get("type", "")) == "hold_fire"):
			break
	if not check(w.tick < 4000, "the raid party never stood on its places (tick %d)" % w.tick):
		return
	var l := _load(w, "party")
	if l != null:
		_same_after_move(w, l, [ids[0]], "attack_move", Vector2(3.0, 0.0), "party %s saved at %d" % [str(ids), w.tick])
