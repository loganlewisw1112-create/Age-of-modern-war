extends RefCounted
## AI military support (owner: agent G): intel bookkeeping, unit production mix, rally points
## and scouting. The army state machine lives in ai_army.gd.
## Fairness: see the convention in ai_util.gd.

const U = preload("res://sim/ai/ai_util.gd")
const G3 = preload("res://sim/ai/ai_g3.gd")
const Stage = preload("res://sim/ai/ai_stage.gd")

## G3a: building roles whose saving blocks army spending (G2: generator, barracks, depot, motor pool).
const URGENT_ROLES := ["power", "barracks", "depot", "factory", "comms"]  # G3b: + comms (8->9 gate); the lab never delays the first waves
## Production categories (G2 "rifle"/"at" are the infantry/antitank roles; "vehicle" = light|heavy).
## G3b: Stage 9 roles precision / ew / anti_air (ai_stage.stage_shares).
const CATS := ["antitank", "infantry", "vehicle", "artillery", "air", "precision", "ew", "anti_air"]
## AI5: ammo-aware production. A big army whose faction ammo stock is below AMMO_FLOOR stops
## buying small-arms units (damage per round < AMMO_DPR): every round comes from refined ore, and a
## cannon/howitzer round does ~13x the damage of a rifle round (old_cannon 95 vs old_rifle 7).
## a1 soaks: Human B dry (ammo 0) at 52-120 pop on river s1, heartland s2 and valley s1, its
## militia/LMG squads emptying the smelter's output faster than ore arrived.
const AMMO_FLOOR := 400
const AMMO_ARMY := 30
const AMMO_DPR := 30.0
static var _dpr_cache: Dictionary = {}  # item -> min damage per round of its armed spawns (content fact)
## AI5: EW units carry no weapon; more than this many only dilute the army (and spend ore).
const EW_MAX := 2


## Updates known_contacts from legal sources only (visible_enemies + own memory).
static func update_intel(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	var vis := w.visible_enemies(fid)
	var by_def := {}
	var vehicles := 0
	var air_n := 0
	var near_base := 0
	var base := U.base_pos(w, fid)
	var skip := 0
	for e in vis:
		if e.kind != "unit":
			continue
		var d := String(e.def)
		if _not_a_target(e, d):
			skip += 1
		by_def[d] = int(by_def.get(d, 0)) + 1
		var u := U.ud(d)  # G3b think cost: one cached per-def lookup per contact
		if bool(u.armored):
			vehicles += 1
		elif bool(u.air):
			air_n += 1
		if Vector2(e.pos).distance_to(base) <= 14.0:
			near_base += 1
	st.enemy_vehicles_seen = maxi(int(st.enemy_vehicles_seen), vehicles)
	st.vis_n = vis.size()  # G3b: think-cost load (ai_controller.think_mult)
	if st.has("g4"):
		st.g4.enemy_air_seen = maxi(int(st.g4.get("enemy_air_seen", 0)), air_n)
	var mem: Dictionary = w.memory[fid]
	var hq_known := false
	var tgt := int(st.g3.target_side)
	for eid in mem:
		var md := String(mem[eid].def)
		if U.is_hq_def(md):
			if tgt < 0 or int(mem[eid].get("owner", -1)) == tgt:
				hq_known = true
		elif String(Content.building(md).get("weapon", "")) != "":
			st.tower_seen = true  # adapt: heavy armour cracks towers (HMG barely scratches an MBT)
	st.known_contacts = {"visible_units": by_def, "visible_total": vis.size(), "near_base": near_base,
		"remembered_buildings": mem.size(), "enemy_hq_known": hq_known,
		"max_vehicles_seen": int(st.enemy_vehicles_seen)}
	# AI6 (G5): wounded infantry (untargetable, immobile) and launched drones (seconds-long air_low)
	# are not targets for a wave: valley v3 waves sat in "engage" for 50k ticks attack-moving onto
	# them. They still count above (intel: air seen, contacts).
	if skip > 0:
		var keep := []
		for e in vis:
			if e.kind != "unit" or not _not_a_target(e, String(e.def)):
				keep.append(e)
		vis = keep
	ctx.visible = vis


static var _drone_def := {}  # def -> launched_drone flag (static content fact)


static func _not_a_target(e: Dictionary, d: String) -> bool:
	if bool(e.get("wounded", false)):
		return true
	var c = _drone_def.get(d)
	if c == null:
		c = bool(Content.unit(d).get("launched_drone", false))
		_drone_def[d] = c
	return bool(c)


## G3a: the target side's last known HQ, else another of its remembered buildings, else its start.
static func attack_target(w: SimWorld, fid: int) -> Vector2:
	return G3.hq_target(w, fid, w.ai_state[fid])


static func patrol_points(w: SimWorld, fid: int) -> Array:
	if Stage.multi_crossing(w):
		return Stage.patrol_points(w, fid)  # G3b maps: bridges list + ford clusters
	var a := Vector2.ZERO
	var na := 0
	var b := Vector2.ZERO
	var nb := 0
	# G6 (AI7-USE-5): survival maps (ridge_bastion_m, river_dam_m) carry no ford_cells / bridge_cells
	var fords: Array = w.map.get("ford_cells", [])
	var bcells: Array = w.map.get("bridge_cells", [])
	for c in fords:
		var cc: Vector2i = c
		if cc.x - cc.y < 0:
			a += Vector2(cc) + Vector2(0.5, 0.5)
			na += 1
		else:
			b += Vector2(cc) + Vector2(0.5, 0.5)
			nb += 1
	var br := Vector2.ZERO
	for c in bcells:
		br += Vector2(Vector2i(c)) + Vector2(0.5, 0.5)
	var pts := []
	if na > 0:
		pts.append(a / na)
	if not bcells.is_empty():
		pts.append(br / bcells.size())
	if nb > 0:
		pts.append(b / nb)
	if not bcells.is_empty():
		pts.append(br / bcells.size())
	return pts


static func manage_scout(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	var s = U.own(w, fid, int(st.scout_id))
	if s == null:
		return
	var key := "scout"
	if String(st.scout_phase) == "enemy_base":
		var tgt := U.enemy_spawn(w, fid)
		if bool(st.known_contacts.get("enemy_hq_known", false)) or Vector2(s.pos).distance_to(tgt) < 7.0:
			st.scout_phase = "patrol"
			st.scout_wp = 0
			U.log_line(st, w, "scout reached the enemy start; patrolling crossings")
		elif String(s.order.type) != "move":
			U.submit(w, fid, st, {"type": "move", "unit_ids": [int(s.id)], "target": tgt}, key)
		return
	var pts: Array = st.patrol
	if pts.is_empty():
		return
	var wp: Vector2 = pts[int(st.scout_wp) % pts.size()]
	if Vector2(s.pos).distance_to(wp) < 3.0 or (String(s.order.type) == "idle" and not s.moving):
		st.scout_wp = (int(st.scout_wp) + 1) % pts.size()
		wp = pts[int(st.scout_wp)]
		U.submit(w, fid, st, {"type": "move", "unit_ids": [int(s.id)], "target": wp}, key)




## Desired army shares by production category, per faction. With a factory the mix leans on
## armour: salvage is the finite resource and heavy armour is the most salvage-efficient way to
## crack defences and the HQ, while ore (vehicles) is plentiful. AT/heavy share rises once armour is
## seen. Human A keeps the G2 numbers. Human B adds artillery behind a carrier/tank line; the
## Machine adds drone pairs (raids) before and after its crawler works.
static func _shares(w: SimWorld, fid: int, st: Dictionary, has_factory: bool) -> Dictionary:
	var armored_seen := int(st.enemy_vehicles_seen) >= 1  # G2: prefer AT/MBT once any enemy vehicle is seen
	var heavy := armored_seen or bool(st.get("tower_seen", false))
	match U.fac(w, fid):
		"human_b":
			if not has_factory:
				return {"infantry": 0.4, "antitank": 0.6} if heavy else {"infantry": 0.6, "antitank": 0.4}
			if armored_seen:
				return {"infantry": 0.15, "antitank": 0.2, "vehicle": 0.5, "artillery": 0.15}
			return {"infantry": 0.2, "antitank": 0.15, "vehicle": 0.45, "artillery": 0.2}
		"machine":
			if not has_factory:
				return {"infantry": 0.45, "air": 0.55}
			if armored_seen:
				return {"infantry": 0.1, "air": 0.2, "vehicle": 0.6, "artillery": 0.1}
			return {"infantry": 0.15, "air": 0.25, "vehicle": 0.45, "artillery": 0.15}
	if not has_factory:
		return {"infantry": 0.45, "antitank": 0.55} if heavy else {"infantry": 0.6, "antitank": 0.4}
	if armored_seen:
		return {"infantry": 0.15, "antitank": 0.35, "vehicle": 0.5}
	return {"infantry": 0.25, "antitank": 0.2, "vehicle": 0.55}


## Unit def -> category for this side (vehicle roles first: the Machine walker is both antitank
## and heavy, and comes from the factory).
static func _cat_map(w: SimWorld, fid: int) -> Dictionary:
	var out := {}
	for r in ["light", "heavy"]:
		var item := U.role(w, fid, r)
		if item != "":
			for u in Content.production(item).get("spawns", []):
				out[String(u)] = "vehicle"
	for r in ["infantry", "antitank", "artillery", "air", "precision", "ew", "anti_air"]:
		var item := U.role(w, fid, r)
		if item != "":
			for u in Content.production(item).get("spawns", []):
				if not out.has(String(u)):
					out[String(u)] = r
	return out


## Production item for a category ("" when the faction has none).
static func _item_for(w: SimWorld, fid: int, st: Dictionary, cat: String) -> String:
	if cat != "vehicle":
		return U.role(w, fid, cat)
	var hv := U.role(w, fid, "heavy")
	var lt := U.role(w, fid, "light")
	if hv == "" or lt == "":
		return hv if hv != "" else lt
	# heavy by default (defences/HQ); the light vehicle only when ore is short for a heavy one
	var hv_ore := int(Content.production(hv).cost.get("ore", 0))
	var ore := int(w.factions[fid].stock.ore)
	return hv if ore >= hv_ore or int(st.enemy_vehicles_seen) >= 1 else lt


## Lowest damage per round among the item's spawns that use ammo (INF when none does).
static func item_dpr(item: String) -> float:
	if _dpr_cache.has(item):
		return float(_dpr_cache[item])
	var best := INF
	for u in Content.production(item).get("spawns", []):
		var ud: Dictionary = Content.unit(String(u))
		if int(ud.get("ammo_max", 0)) <= 0 or String(ud.get("weapon", "")) == "":
			continue
		var wd: Dictionary = Content.weapon(String(ud.weapon))
		best = minf(best, float(wd.get("damage", 0.0)))
	_dpr_cache[item] = best
	return best


static func _pop_of_item(item: String) -> int:
	var p := 0
	for u in Content.production(item).get("spawns", []):
		p += U.pop_of(String(u))
	return p


static func manage_production(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	var f: Dictionary = w.factions[fid]
	var barracks_def := U.role(w, fid, "barracks")
	var factory_def := U.role(w, fid, "factory")
	var free := {}  # producing building def -> least-loaded built building with queue room
	for b in ctx.buildings:
		var bd := String(b.def)
		if not b.built or not Content.building(bd).has("produces") or U.is_hq_def(bd):
			continue
		if not st.rallied.has(int(b.id)):
			if U.submit(w, fid, st, {"type": "set_rally", "building_id": int(b.id), "target": Vector2(st.rally)}, "rally:%d" % int(b.id)):
				st.rallied[int(b.id)] = true
		var room := 2 if bd == barracks_def else 1
		if b.queue.size() < room and (not free.has(bd) or b.queue.size() < free[bd].queue.size()):
			free[bd] = b
	if free.is_empty():
		return
	# scout replacement (cheap, at most twice)
	var rec := U.role(w, fid, "recon")
	if rec != "" and U.own(w, fid, int(st.scout_id)) == null and int(st.recon_requeues) < 2 and w.tick > 2400:
		var rf = free.get(String(Content.production(rec).facility))
		if rf != null and w.can_afford(fid, Content.production(rec).cost) == "":
			if U.submit(w, fid, st, {"type": "queue_unit", "building_id": int(rf.id), "item": rec}, "queue:recon"):
				st.recon_requeues = int(st.recon_requeues) + 1
				st.want_scout = true
			return
	# current + queued army pop per category
	var cmap := _cat_map(w, fid)
	var have := {}
	for c in CATS:
		have[c] = 0
	for e in ctx.army + ctx.arty + ctx.air + ctx.get("ew", []):
		var cat := String(cmap.get(String(e.def), ""))
		if cat != "":
			have[cat] += U.pop_of(String(e.def))
	var queued_any := false
	for b in ctx.buildings:
		for q in b.queue:
			for u in Content.production(String(q.item)).get("spawns", []):
				var cat := String(cmap.get(String(u), ""))
				if cat != "":
					queued_any = true
					have[cat] += U.pop_of(String(u))
	var total := 0.0
	for c in CATS:
		total += float(have[c])
	var has_fac := int(ctx.built.get(factory_def, 0)) > 0
	var shares := Stage.stage_shares(w, fid, st, _shares(w, fid, st, has_fac), has_fac)
	var order := []
	for cat in CATS:
		if float(shares.get(cat, 0.0)) <= 0.0:
			continue
		var item := _item_for(w, fid, st, cat)
		if item == "" or not free.has(String(Content.production(item).facility)):
			continue
		order.append([-(float(shares[cat]) * (total + 4.0) - float(have[cat])), cat, item])
	if order.is_empty():
		return
	order.sort()
	var reserve := 0
	for r in URGENT_ROLES:
		if String(st.saving_for) != "" and String(st.saving_for) == U.role(w, fid, r):
			reserve = int(w.cost_of(fid, String(st.saving_for)).get("credits", 0))  # G12 timber: the side's cost
	var defending := String(st.objective) == "defend"
	var ammo_tight := int(f.stock.get("ammo", 0)) < AMMO_FLOOR and int(ctx.get("army_n", 0)) >= AMMO_ARMY
	var ew_n: int = (ctx.get("ew", []) as Array).size()
	for b in ctx.buildings:
		for q in b.queue:
			for u in Content.production(String(q.item)).get("spawns", []):
				if String(cmap.get(String(u), "")) == "ew":
					ew_n += 1
	# G3b: research / advancement savings (ai_stage sets them only while a defensive core stands)
	var hold: Dictionary = {} if defending else Stage.reserve(st)
	for i in order.size():
		var item := String(order[i][2])
		var p := Content.production(item)
		if String(order[i][1]) == "ew" and ew_n >= EW_MAX:
			continue
		if ammo_tight and not defending and item_dpr(item) < AMMO_DPR:
			continue  # AI5: no more small-arms ammo sinks while the stock is dry
		var fac = free[String(p.facility)]
		if int(f.pop) + int(ctx.queued_pop) + _pop_of_item(item) > int(f.pop_cap):
			return  # supply capped: the depot rule in ai_econ handles it
		# AI4-4: the stage bank binds only the resources this item spends (same rule as
		# U._bank_ok). The old all-resource check blocked every unit while the bank was short of
		# ore: valley soak3 s2 Human B sat on 11900 cr at 31/65 pop waiting for 800 ore.
		var affordable := w.can_afford(fid, p.cost) == "" and int(f.credits) - int(p.cost.credits) >= reserve + int(hold.get("credits", 0)) 			and (int(p.cost.get("salvage", 0)) <= 0 or int(f.stock.salvage) - int(p.cost.get("salvage", 0)) >= int(hold.get("salvage", 0))) 			and (int(p.cost.get("ore", 0)) <= 0 or int(f.stock.ore) - int(p.cost.get("ore", 0)) >= int(hold.get("ore", 0)))
		if affordable:
			U.submit(w, fid, st, {"type": "queue_unit", "building_id": int(fac.id), "item": item}, "queue:%d" % int(fac.id))
			return
		# save for the top choice unless we are defending (then buy whatever is affordable).
		# G3a: never save for an item blocked on ORE (ore only arrives from crews; infantry needs
		# none) - Human B banked 2400 credits for 15k ticks waiting on a tank with ore=8 (ffa seed 2).
		var ore_short := int(p.cost.get("ore", 0)) > int(f.stock.ore)
		# AI6-2 (river s1 v7): the same for SALVAGE once it is the binding resource (none left that we
		# know of, or credits piling far past the item): both humans sat on 5-6k cr with sal 5-61 and
		# salvage_left 0 for the last 20k ticks, saving for a heavy vehicle, and nobody ever won.
		var sal_need := int(p.cost.get("salvage", 0))
		if sal_need > int(f.stock.salvage):
			var sal_left := int(st.get("gather_plan", {}).get("salvage_left", 1))
			if sal_left <= 0 or int(f.credits) >= 3 * maxi(300, int(p.cost.credits)):
				ore_short = true
		if not defending and not ore_short and (queued_any or i == 0):
			return
