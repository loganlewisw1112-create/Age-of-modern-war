extends RefCounted
## G12 close-out (wood12u): the computer player's timber (docs/g12/close12/wood12u.md). Only for a side that uses
## timber: land use on and a human side (Timber12.uses_timber). With land use off, and for the Machine, nothing here
## runs and no state is made, so those matches hash as before.
##   wood building  ai_econ.next_build asks want_building: the side's wood building comes right after its first
##                  power plant, or before everything while timber is short. Placed behind the base.
##   workers        once it stands, two of the side's builders go in with assign12 (driver first, then the yard
##                  worker). At least KEEP_BUILDERS builders stay out for construction; with too few it waits, and
##                  manage_engineers trains more (workers and gatherer vehicles are not in the AI's unit lists, see
##                  ai_controller._context).
##   vehicle        a lost gatherer vehicle is rebuilt at its building (queue_unit) when credits allow.
##   costs          every building is planned with w.cost_of (timber included). A building it can pay for except for
##                  timber holds no credits back (ai_econ.manage_construction), so units keep coming while the yard saws.
## State: st.t12 = {staffed: workers sent, rebuilt: vehicles ordered, yard_at: tick the first wood building was
##   ordered or -1}, made the first time a side that uses timber thinks.
## Fairness: own buildings and units only (Timber12.yards_of / yard / free_roles / can_produce on own ids, U.own).

const U = preload("res://sim/ai/ai_util.gd")
const Timber12 = preload("res://sim/systems/timber12.gd")

const KEEP_BUILDERS := 1   # builders left for construction while workers go to the wood building
const SHORT := 150         # timber under which the wood building goes before every other building


static func on(w: SimWorld, fid: int) -> bool:
	return Timber12.uses_timber(w, fid)


## The side's wood building when it has none (finished or going up), else "".
static func want_building(w: SimWorld, fid: int, ctx: Dictionary) -> String:
	if not on(w, fid):
		return ""
	var d := Timber12.wood_building_for(w, fid)
	if d == "" or int((ctx.have as Dictionary).get(d, 0)) > 0:
		return ""
	return d


static func short(w: SimWorld, fid: int) -> bool:
	return Timber12.timber(w, fid) < SHORT


## True when the side could pay cost if it had the timber: then it does not hold credits back for it.
static func timber_only(w: SimWorld, fid: int, cost: Dictionary) -> bool:
	if int(cost.get("timber", 0)) <= Timber12.timber(w, fid):
		return false
	var rest := cost.duplicate()
	rest.erase("timber")
	return w.can_afford(fid, rest) == ""


## Ids of the side's wood workers (inside or walking there) and gatherer vehicles: {id: true}. Empty with land use off.
static func busy_ids(w: SimWorld, fid: int) -> Dictionary:
	var out := {}
	if not on(w, fid):
		return out
	for bid in Timber12.yards_of(w, fid):
		var y: Dictionary = Timber12.yard(w, int(bid))
		for k in ["driver", "yard", "vehicle"]:
			if int(y.get(k, -1)) >= 0:
				out[int(y[k])] = true
		for uid in y.get("walking", []):
			out[int(uid)] = true
	return out


## Once a think (economy turn): staff each own wood building and rebuild a lost vehicle.
static func manage(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	if not on(w, fid):
		return
	if not st.has("t12"):
		st["t12"] = {"staffed": 0, "rebuilt": 0, "yard_at": -1}
	var t: Dictionary = st.t12
	if int(t.yard_at) < 0 and int((ctx.have as Dictionary).get(Timber12.wood_building_for(w, fid), 0)) > 0:
		t.yard_at = w.tick
	for bid in Timber12.yards_of(w, fid):
		var b = U.own(w, fid, int(bid))
		if b == null:
			continue
		_staff(w, fid, st, ctx, b)
		_rebuild(w, fid, st, b)


static func _staff(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary, b: Dictionary) -> void:
	var open: Array = Timber12.free_roles(w, int(b.id))
	if open.is_empty():
		return
	var cands := []
	for e in ctx.builders:
		if String(e.order.type) == "build" or ctx.busy.has(int(e.id)) or not Timber12.is_worker_def(String(e.def)):
			continue
		cands.append([Vector2(e.pos).distance_squared_to(Vector2(b.pos)), int(e.id)])
	var spare := (ctx.builders as Array).size() - KEEP_BUILDERS
	var n := mini(open.size(), mini(spare, cands.size()))
	if n <= 0:
		return
	cands.sort()
	var ids := []
	for i in n:
		ids.append(int(cands[i][1]))
	if U.submit(w, fid, st, {"type": "assign12", "unit_ids": ids, "building_id": int(b.id)}, "t12:staff:%d" % int(b.id)):
		st.t12.staffed = int(st.t12.staffed) + ids.size()
		U.log_line(st, w, "timber: %d worker(s) to %s %d" % [ids.size(), String(b.def), int(b.id)])
		for id in ids:
			ctx.busy[id] = true


static func _rebuild(w: SimWorld, fid: int, st: Dictionary, b: Dictionary) -> void:
	if int(Timber12.yard(w, int(b.id)).get("vehicle", -1)) >= 0:
		return
	var item := Timber12.vehicle_for(String(b.def))
	if item == "" or Timber12.can_produce(w, b, item) != "":
		return
	if w.can_afford(fid, Content.production(item).get("cost", {})) != "":
		return
	if U.submit(w, fid, st, {"type": "queue_unit", "building_id": int(b.id), "item": item}, "t12:veh:%d" % int(b.id)):
		st.t12.rebuilt = int(st.t12.rebuilt) + 1
		U.log_line(st, w, "timber: rebuild %s at %d" % [item, int(b.id)])
