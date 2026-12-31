extends RefCounted
## Production (owner: agent A / sim-econ). Queues, rally points, squad spawning.
## Commands: queue_unit, cancel_unit, set_rally. Contract: docs/CONTRACTS.md section 4.
## Cost is spent in full at queue time and stored in the queue entry as `paid`; cancel refunds it exactly.

const Vanta7 = preload("res://sim/systems/vanta7.gd")  # G7 AIRV7 CR 4527
const Movement = preload("res://sim/systems/movement.gd")
const Airfield = preload("res://sim/systems/airfield.gd")  # G5 scaffold
const Exo = preload("res://sim/systems/exo.gd")            # G6 scaffold (CONTRACTS_G6 section 4)
const Companies = preload("res://sim/systems/companies.gd")  # G6 scaffold (CONTRACTS_G6 section 4)
const Construction = preload("res://sim/systems/construction.gd")
const PData = preload("res://sim/systems/progression_data.gd")  # G3b stage/research gating (STG4)
const SimIndex = preload("res://sim/systems/sim_index.gd")  # G3b scale (PERF5): per-kind lists
const Inert7 = preload("res://sim/systems/inert7.gd")   # G7 LPPERF7: def-filtered building lists
const CoalitionTech10 = preload("res://sim/systems/coalition_tech10.gd")  # G10 NEED 164

const Content13 = preload("res://sim/systems/content13.gd")   # G13 carrier recipe (workshop bay)

const QUEUE_MAX := 5


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	var fid := int(cmd.issuer)
	var b: Dictionary = w.entities[int(cmd.building_id)]
	match String(cmd.type):
		"queue_unit":
			if not b.built:
				return "The building is still under construction."
			if b.def == SimWorld.Understrike11.ENTRANCE:
				if String(w.factions[fid].faction_def) != "human_a":
					return "Only Modern Human crews can operate UNDERSTRIKE production."
				var recipe := String(cmd.get("item", ""))
				var borer := _workshop_recipe(recipe)
				if Content13.is_bay_recipe(recipe) and not Content13.unlocks(w, b.def).has(recipe):
					return "Unknown production item '%s'." % recipe   # G13 (or slice 6) off: not on offer
				var cut13 := SimWorld.Power13.why(b, "workshop" if borer else "barracks") if w.sys_state.has("power13") else ""
				if cut13 != "" and SimWorld.Power13.is_cut(b, "workshop" if borer else "barracks"):
					return cut13
				if borer and not SimWorld.Understrike11.room_online(b, "workshop"):
					return "Build a Vehicle Workshop first."
				if not borer and SimWorld.Gov13.civilian(w, b):
					return SimWorld.Gov13.C3.CIVILIAN_REFUSAL   # G13 POP-03
				if not borer and not SimWorld.Understrike11.room_online(b, "barracks"):
					return "Build a Barracks module in this bunker first."
			var item := String(cmd.get("item", ""))
			if SimWorld.Strike13.replaced(w, item) != "":
				return SimWorld.Strike13.replaced(w, item)   # G13 slice 8: the Heavy Battle Mech
			var p := Content.production(item)
			if p.is_empty():
				return "Unknown production item '%s'." % item
			if p.has("faction") and String(p.faction) != "shared" and w.factions.has(fid) and String(p.faction) != String(w.factions[fid].faction_def):
				return "%s belongs to another faction." % String(p.get("name", item))  # G3a defence in depth
			# G10 NEED 164: Coalition deny tags (no building_id → avoids gate_queue→validate recurse).
			var tech_q := CoalitionTech10.gate_queue(w, fid, item)
			if tech_q != "":
				return tech_q
			var bd := Content.building(b.def)
			if not bd.get("produces", []).has(item) and not Content13.unlocks(w, String(b.def)).has(item):
				return "%s cannot produce %s." % [String(bd.get("name", b.def)), String(p.get("name", item))]
			if b.def == SimWorld.Understrike11.ENTRANCE and not _workshop_recipe(item):
				var berths := SimWorld.Understrike11.bunked_infantry(b).size()
				for order in b.queue:
					if not _workshop_recipe(String(order.item)):
						berths += Content.production(order.item).spawns.size()
				if berths + p.spawns.size() > SimWorld.Understrike11.BARRACKS_BERTHS:
					return "Barracks quarters are full. Deploy a squad first."
			var gate := PData.production_reason(w, fid, item)  # G3b: "Requires Stage 8" / "Requires research: X"
			if gate != "":
				return "%s: %s." % [String(p.get("name", item)), gate]
			# G7.1 J11: Blackglass-gated arsenal (Research71 tech id on the production row).
			var need_r := String(p.get("needs_research", ""))
			if need_r != "":
				var Research71 = preload("res://sim/systems/research71.gd")
				if not Research71.unlocked(w, need_r):
					return "%s: Requires research: %s." % [String(p.get("name", item)), need_r]
			if b.queue.size() >= QUEUE_MAX:
				return "The production queue is full (%d)." % QUEUE_MAX
			var air_gate := Airfield.can_produce(w, fid, item)  # G5 (CONTRACTS_G5 section 4): hangar / pad gating
			if air_gate != "":
				return "%s: %s." % [String(p.get("name", item)), air_gate]
			var g6_gate := Exo.can_produce(w, fid, item)  # G6 (CONTRACTS_G6 section 4): exo suits
			if g6_gate == "":
				g6_gate = Companies.can_produce(w, fid, item)  # G6: company-only defs (leaders)
			if g6_gate == "":
				g6_gate = Vanta7.can_produce(w, fid, item)  # G7 AIRV7 CR 4527: one Vanta per barracks roof pad
			if g6_gate == "":
				g6_gate = SimWorld.Timber12.can_produce(w, b, item)   # G12 timber: a wood building rebuilds only its own lost vehicle
			if g6_gate == "" and w.sys_state.has("food12"):
				g6_gate = SimWorld.Food12.can_produce(w, fid, item)   # G12 food (food12): a hungry side trains no infantry
			if g6_gate == "" and w.sys_state.has("blackline14"):
				g6_gate = SimWorld.Blackline14.can_produce(w, b, item)   # G14: vehicle limits of each Blackline building
			if g6_gate != "":
				return "%s: %s." % [String(p.get("name", item)), g6_gate]
			if cmd.has("design_id"):
				return SimWorld.Retrofit13.build_error(w, fid, item, int(cmd.design_id))   # G13 slice 7: the design, then recipe and packages together
			return w.can_afford(fid, p.cost)
		"cancel_unit":
			var i := int(cmd.get("index", -1))
			if i < 0 or i >= b.queue.size():
				return "There is no queued item at that position."
			return ""
		"set_rally":
			var t = cmd.get("target")
			if typeof(t) != TYPE_VECTOR2 and typeof(t) != TYPE_VECTOR2I:
				return "Invalid rally point."
			if not w.in_bounds(w.cell_of(Vector2(t))):
				return "The rally point is outside the map."
			return ""
	return "Unknown production command."


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var fid := int(cmd.issuer)
	var b: Dictionary = w.entities[int(cmd.building_id)]
	match String(cmd.type):
		"queue_unit":
			var item := String(cmd.item)
			var cost: Dictionary = Content.production(item).cost
			var design: Dictionary = SimWorld.Retrofit13.build_design(w, fid, int(cmd.design_id)) if cmd.has("design_id") else {}   # G13 slice 7
			if not design.is_empty():
				cost = SimWorld.Retrofit13.build_cost(cost, String(design.base), design.packs)
			if not w.spend(fid, cost, "queue:" + item):
				return
			var paid := {"credits": int(cost.get("credits", 0)), "salvage": int(cost.get("salvage", 0)), "ore": int(cost.get("ore", 0))}
			b.queue.append({"item": item, "progress": 0.0, "paid": paid})
			if not design.is_empty():
				b.queue[-1].design = design
			w.emit("ProductionQueued", {"building_id": int(b.id), "item": item, "owner": fid})
		"cancel_unit":
			var i := int(cmd.index)
			var entry: Dictionary = b.queue[i]
			b.queue.remove_at(i)
			w.credit(fid, entry.paid, "cancel_unit")
			w.emit("ProductionCancelled", {"building_id": int(b.id), "item": entry.item, "owner": fid})
		"set_rally":
			b.rally = Vector2(cmd.target)


# ================================================================ tick
## Buildings only, ascending id (PERF5: the index instead of a full w.entities scan). Units spawned
## by _complete() are never buildings, so the list (fixed before the loop) misses nothing.
static func tick(w: SimWorld) -> void:
	for b in Inert7.blds(w, Inert7.PRODUCE).duplicate():   # G7 LPPERF7: only defs with "produces"
		if not SimIndex.alive(w, b):
			continue
		var bd := Content.building(b.def)
		if not bd.has("produces"):
			continue
		var new_status := ""
		if b.has("sab12") and SimWorld.Ops12.sabotaged(w, b):   # G12 special operations: machinery wrecked for a while
			new_status = "Sabotaged: repairs under way"
		elif b.built and not b.queue.is_empty():
			new_status = _step_head(w, b, bd)
		if String(b.status) != new_status:
			b.status = new_status
			if new_status != "":
				w.emit("ProductionBlocked", {"building_id": int(b.id), "reason": new_status, "owner": int(b.owner)})


## A bunker recipe built in a workshop bay instead of the barracks: a borer, or (G13) the freight carrier and the slice 6 machines.
static func _workshop_recipe(item: String) -> bool:
	return SimWorld.Understrike11.is_borer_recipe(item) or Content13.is_bay_recipe(item)


## Advances the head item. Returns the blocked reason ("" if it is progressing / completed).
static func _step_head(w: SimWorld, b: Dictionary, bd: Dictionary) -> String:
	var fid := int(b.owner)
	var f: Dictionary = w.factions[fid]
	var head: Dictionary = b.queue[0]
	var p := Content.production(head.item)
	if w.sys_state.has("power13") and b.def == SimWorld.Understrike11.ENTRANCE and SimWorld.Power13.is_cut(b, "workshop" if _workshop_recipe(String(head.item)) else "barracks"):
		return "GRID_CUT"   # G13 civil13
	if b.def == SimWorld.Understrike11.ENTRANCE:
		var borer := _workshop_recipe(String(head.item))
		if borer and SimWorld.Understrike11.borer_workshop(b, SimWorld.Understrike11.recipe_bays(String(head.item))).is_empty():
			return "NO_WORKSHOP_BAY"
		if not borer and SimWorld.Gov13.civilian(w, b):
			return "CIVILIAN"   # G13 POP-03
		if not borer and not SimWorld.Understrike11.room_online(b, "barracks"):
			return "BARRACKS_OFFLINE"
	if SimWorld.CoalitionDark10.blackout_power_cut(w, int(b.id)):
		return "BLACKOUT"
	if b.def == SimWorld.Understrike11.ENTRANCE and not SimWorld.Understrike11.bunker_has_power(w, b):
		return "LOW_POWER"
	if bool(bd.get("requires_power", false)) and int(f.power_use) > int(f.power_prod):
		return "LOW_POWER"
	if b.has("bl"):
		var bw: String = SimWorld.Blackline14.line_blocked(w, b, String(head.item))   # G14: the waiting area is full of unarmed robots
		if bw != "":
			return bw
	var item_pop := 0
	for u in p.spawns:
		item_pop += int(Content.unit(String(u)).get("pop", 1))
	if int(f.pop) + item_pop > int(f.pop_cap):
		return "SUPPLY_CAP"
	var rate := SimWorld.DT / maxf(float(p.train_time) + (SimWorld.Retrofit13.build_seconds(head.design) if head.has("design") else 0.0), 0.001)
	# G7.1 I6: creep / harvest speed Machine production.
	if String(f.get("faction_def", "")) == "machine":
		var Hive71 = preload("res://sim/systems/hive71.gd")
		if Hive71.active(w):
			rate *= Hive71.prod_mult(w)
	head.progress = float(head.progress) + rate
	if b.has("bl") and b.queue.size() > 1:   # G14: the Blackline building has two assembly lines
		b.queue[1].progress = minf(float(b.queue[1].progress) + SimWorld.DT / maxf(float(Content.production(b.queue[1].item).train_time), 0.001), 0.99)
	if float(head.progress) >= 1.0 - 0.000001:
		b.queue.remove_at(0)
		_complete(w, b, String(head.item), p, item_pop, head.get("design", {}))
	return ""


static func _complete(w: SimWorld, b: Dictionary, item: String, p: Dictionary, item_pop: int, design := {}) -> void:
	var fid := int(b.owner)
	var f: Dictionary = w.factions[fid]
	if b.has("bl"):
		SimWorld.Blackline14.complete(w, b, item, p)   # G14: arming, racks, doors and the roof lift
		return
	var st: Dictionary = w.sys_state.get("production", {"next_squad": 1})
	var squad := int(st.next_squad)
	st.next_squad = squad + 1
	w.sys_state["production"] = st
	var rally: Vector2 = b.rally
	var spawns: Array = p.spawns
	var bunker: bool = b.def == SimWorld.Understrike11.ENTRANCE
	var cells := _spawn_cells(w, b, String(Content.unit(String(spawns[0])).get("move_class", "foot")), spawns.size(), rally)
	var ids := []
	for i in spawns.size():
		var c: Vector2i = cells[i % cells.size()]
		var pos := Vector2(c) + Vector2(0.5, 0.5)
		var uid := w.spawn_unit(String(spawns[i]), fid, pos)
		var u: Dictionary = w.entities[uid]
		u.squad = squad
		if not design.is_empty():
			SimWorld.Retrofit13.fit_new(w, u, design)   # G13 slice 7
		u.facing = (rally - pos).angle() if rally.distance_to(pos) > 0.01 else 0.0
		var slot := rally + Vector2(float(i % 2) - 0.5, float(i / 2) - 0.5) * 1.1
		if not bunker:
			u.order = {"type": "move", "target": slot}
			Movement.order_path(w, u, slot)
		if Companies.is_commander_def(String(spawns[i])):
			u.rank_role = "commander"  # G6 (ARMY6): a Commander queued as a normal HQ item
			SimWorld.Morale.note_rank()  # G6.1 perf: leader cache
		ids.append(uid)
		f.stats.trained += 1
	if bunker:
		if _workshop_recipe(item):
			SimWorld.Understrike11.park_borer(w, b, int(ids[0]))
		else:
			SimWorld.Understrike11.quarter_squad(w, b, ids)
	f.pop = int(f.pop) + item_pop     # Economy recomputes next tick; keeps same-tick completions honest
	# G3b gate counters (CONTRACTS_G3b 3.2): officers, and line units = the faction's infantry/antitank role
	if item == PData.role(w, fid, "officer"):
		f.stats.officers_trained = int(f.stats.get("officers_trained", 0)) + ids.size()
	elif item == PData.role(w, fid, "infantry") or item == PData.role(w, fid, "antitank"):
		f.stats.line_trained = int(f.stats.get("line_trained", 0)) + ids.size()
	w.emit("ProductionCompleted", {"building_id": int(b.id), "item": item, "unit_ids": ids, "owner": fid})


## Free passable cells around the building edge, nearest the rally point first.
static func _spawn_cells(w: SimWorld, b: Dictionary, move_class: String, need: int, rally: Vector2) -> Array:
	var cands := []
	for margin in [1, 2, 3]:
		for c in Construction.Foot13.ring(b, margin):
			if not w.in_bounds(c) or Construction.building_at_cell(w, c):
				continue
			if not Movement.is_passable(w, c, move_class):
				continue
			var d: float = (Vector2(c) + Vector2(0.5, 0.5)).distance_squared_to(rally)
			cands.append({"c": c, "d": d + float(margin) * 0.0})
		if cands.size() >= need:
			break
	cands.sort_custom(func(a, bb):
		if a.d != bb.d:
			return a.d < bb.d
		if a.c.y != bb.c.y:
			return a.c.y < bb.c.y
		return a.c.x < bb.c.x)
	var out := []
	for k in cands:
		out.append(k.c)
	if out.is_empty():
		out.append(w.cell_of(b.pos))
	return out
