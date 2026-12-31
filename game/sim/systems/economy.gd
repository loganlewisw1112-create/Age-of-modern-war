extends RefCounted
## Economy (owner: agent A / sim-econ). Power flow, supply (pop) cap, HQ credit stipend.
## Contract: docs/CONTRACTS.md section 4. Power is a flow recomputed every tick from BUILT buildings.

const STIPEND_INTERVAL_TICKS := 20
const MAGNET_EVERY := 20         # G3a scrap magnet period (ticks): 1 salvage per pile per second
const Tiers = preload("res://sim/systems/tiers.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")
const Inert7 = preload("res://sim/systems/inert7.gd")   # G7 LPPERF7: def-filtered building lists

static var _pop: Dictionary = {}   # unit def -> pop (content is read-only)


static func _pop_of(def_id: String) -> int:
	var v = _pop.get(def_id)
	if v == null:
		v = int(Content.unit(def_id).get("pop", 1))
		_pop[def_id] = v
	return int(v)


## G3b PERF4: Economy runs first in SYSTEM_ORDER, so it starts the tick for the scale layer:
## Tiers.begin_tick rebuilds the shared SimIndex (and every unit's fidelity tier on recompute
## ticks). Power/pop then read the index (buildings / units lists) instead of a full pass.
static func tick(w: SimWorld) -> void:
	var t0 := Time.get_ticks_usec() if SimIndex.profiling else 0
	Tiers.begin_tick(w)
	if SimIndex.profiling:
		t0 = SimIndex.pt("eco.begin_tick", t0)
	var pp := {}
	var pu := {}
	var pc := {}
	var pop := {}
	var hqs := {}
	var chq := {}   # G6: built Company HQs per side (cap_max_for)
	for fid in w.factions:
		chq[fid] = 0
		pp[fid] = 0
		pu[fid] = 0
		pc[fid] = 0
		pop[fid] = 0
		hqs[fid] = 0
	var dark_active := w.sys_state.has("coalition_dark10")
	# G7 LPPERF7: only defs with power / pop_cap / is_hq / company_hq add anything here (walls add 0 to all)
	var known := {}   # def -> [power, pop_cap, is_hq, company_hq]
	for e in Inert7.blds(w, Inert7.ECO):
		var fid: int = int(e.owner)
		if not pp.has(fid) or not e.built or not w.entities.has(int(e.id)):
			continue
		var d = known.get(e.def)
		if d == null:
			var bd := Content.building(e.def)
			d = [int(bd.get("power", 0)), int(bd.get("pop_cap", 0)), bool(bd.get("is_hq", false)), bool(bd.get("company_hq", false))]
			known[e.def] = d
		var p: int = d[0]
		if p > 0:
			if not dark_active or not SimWorld.CoalitionDark10.blackout_power_cut(w, int(e.id)):
				pp[fid] += p
		elif p < 0:
			pu[fid] += -p
		pc[fid] += int(d[1])
		if d[2]:
			hqs[fid] += 1
		if d[3]:
			chq[fid] += 1
	if SimIndex.profiling:
		t0 = SimIndex.pt("eco.blds", t0)
	_pop_counts(w, pop)
	SimWorld.Understrike11.add_parked_population(w, pop)
	SimWorld.Ugv13.Bay13.add_population(w, pop)   # G13 slice 8: drones in a UGV Bay
	SimWorld.Jugg13.add_population(w, pop)   # G13 slice 8: a Juggernaut under repair
	if w.sys_state.has("network13"):
		SimWorld.Network13.add_transit_population(w, pop)   # G13: vehicles inside a link
	if SimIndex.profiling:
		t0 = SimIndex.pt("eco.pop", t0)
	var cap_max := _cap_max(false)
	var cap_hq := _cap_max(true)
	var rate := int(Content.rules().get("hq_stipend_credits_per_second", 0))
	var pay: bool = w.tick > 0 and w.tick % STIPEND_INTERVAL_TICKS == 0
	for fid in w.factions:
		var f: Dictionary = w.factions[fid]
		# Pre-G10 COUNT9 power-starvation sabotage is saved state, consumed here by the real power flow.
		var c9 = w.sys_state.get("count9")
		var starve := 0
		if c9 is Dictionary:
			var rec: Dictionary = (c9.get("power_starve", {}) as Dictionary).get(str(fid), {})
			if w.tick < int(rec.get("until", -1)):
				starve = int(rec.get("amount", 0))
		f.power_prod = maxi(0, int(pp[fid]) - starve)
		f.power_use = int(pu[fid])
		f.pop = int(pop[fid])
		f.pop_cap = maxi(mini(int(pc[fid]), cap_hq if int(chq[fid]) > 0 else cap_max), int(f.get("pop_cap_floor", 0)))  # G7 LPMODE7 CR seq 940: only Last Protocol sets a floor
		# G3b gate counter (STG4): consecutive ticks with power_prod >= power_use; any shortfall resets
		f.stats.power_ok_ticks = int(f.stats.get("power_ok_ticks", 0)) + 1 if int(f.power_prod) >= int(f.power_use) else 0
		if pay and f.alive and int(hqs[fid]) > 0 and rate > 0:
			w.credit(fid, {"credits": rate * int(hqs[fid])}, "hq_stipend")
	_refineries(w)
	if w.tick > 0 and w.tick % MAGNET_EVERY == 0:
		_scrap_magnets(w)



## G6 (CR econ.cap_max_for, ORCH): supply-cap ceiling of side fid: rules.g6_companies.hq_pop_cap_max
## (200) while fid owns a BUILT building whose def has company_hq: true, else rules.pop_cap_max (120).
## Reads the shared SimIndex building list (rebuilt by Economy at the start of each tick).
static func cap_max_for(w: SimWorld, fid: int) -> int:
	for e in Inert7.blds(w, Inert7.ECO):   # G7 LPPERF7: company_hq defs are in the ECO list
		if int(e.owner) == fid and bool(e.get("built", false)) and w.entities.has(int(e.id)) 				and bool(Content.building(String(e.def)).get("company_hq", false)):
			return _cap_max(true)
	return _cap_max(false)


static func _cap_max(company_hq: bool) -> int:
	var base := int(Content.rules().get("pop_cap_max", 120))
	if not company_hq:
		return base
	return int((Content.rules().get("g6_companies", {}) as Dictionary).get("hq_pop_cap_max", base))

## G3b PERF4-2: per-side pop without a per-tick pass over every unit. The last count is kept in
## w.cache.eco_pop (never saved) with the entity count, next_id and this tick's event array. Next
## tick it is carried forward exactly: minus the pop of every unit destroyed since (its
## EntityDestroyed event: the rest of last tick's events plus this tick's so far), plus the pop
## of every unit spawned since (ids >= the kept next_id, still alive). A consistency check (the
## carried entity count must equal w.entities.size()) catches anything else (an entity removed
## without an event, a load, a skipped tick) and falls back to a full recount, as before.
## G4 TRANS: the full recount adds each carrier's cargo. Boarding/unloading changes w.entities
## without an EntityDestroyed/new id, so the size check forces that recount on those ticks.
static func _pop_counts(w: SimWorld, pop: Dictionary) -> void:
	var ents: Dictionary = w.entities
	var nid := int(w.next_id)
	var c = w.cache.get("eco_pop")
	var ok := false
	if c != null and int(c.tick) == w.tick - 1 and int(c.nid) <= nid:
		var cp: Dictionary = c.pop
		var size := int(c.size)
		var nid0 := int(c.nid)
		for fid in pop:
			pop[fid] = int(cp.get(fid, 0))
		var evs: Array = c.ev
		for i in range(int(c.ev_from), evs.size()):
			var ev: Dictionary = evs[i]
			if ev.type == "EntityDestroyed" and int(ev.id) < nid0:
				size -= 1
				if ev.kind == "unit" and pop.has(int(ev.owner)):
					pop[int(ev.owner)] -= _pop_of(String(ev.def))
		if not is_same(evs, w.events):
			for ev in w.events:
				if ev.type == "EntityDestroyed" and int(ev.id) < nid0:
					size -= 1
					if ev.kind == "unit" and pop.has(int(ev.owner)):
						pop[int(ev.owner)] -= _pop_of(String(ev.def))
		for id in range(nid0, nid):
			var e = ents.get(id)
			if e == null:
				continue
			size += 1
			if e.kind == "unit" and pop.has(int(e.owner)):
				pop[int(e.owner)] += _pop_of(String(e.def))
		ok = size == ents.size()
	if not ok:
		for fid in pop:
			pop[fid] = 0
		for e in SimIndex.of(w, "unit"):
			var fid: int = int(e.owner)
			if not ents.has(int(e.id)):
				continue
			if pop.has(fid):
				pop[fid] += _pop_of(String(e.def))
			if e.has("cargo"):  # G4 TRANS: units riding in a carrier still count (they left w.entities)
				for u in e.cargo:
					if pop.has(int(u.owner)):
						pop[int(u.owner)] += _pop_of(String(u.def))
	w.cache["eco_pop"] = {"tick": w.tick, "nid": nid, "size": ents.size(), "pop": pop.duplicate(),
		"ev": w.events, "ev_from": w.events.size()}


## G2 refinery (owner: agent B2, CONTRACTS_G2 section 3). While built and powered, every
## rules.refinery.period_s it converts ore_in ore into fuel_out fuel + ammo_out ammo through the
## ledger (spend then credit, cause "refinery"). Status: "" working, "LOW_POWER", "NO_ORE".
## The cycle only advances while ore is on hand; e.refine_acc counts progress ticks.
## Stock cap (orch fix 2026-10-24): a cycle runs only while the side's fuel OR ammo stock is below
## rules.refinery.stock_cap; with both at or above it the refinery idles ("STOCK_FULL"), consumes
## no ore and its cycle does not advance, so ore can accumulate (Stage 8->9 costs ore).
## ore_refined counts only ore actually consumed.
## Per-product cap (PERF4-3, orch/AI4-3 refinery.fuel_burn 2026-10-24): a cycle produces only the
## products whose stock is below the cap and consumes ore in proportion: the fuel share is
## ore_in / 2 and the ammo share the rest, so with only fuel short a cycle costs half the ore and
## credits fuel_out only (no more ammo piling up past the cap while fuel is short).
static func _refineries(w: SimWorld) -> void:
	var cfg: Dictionary = Content.rules().get("refinery", {})
	if cfg.is_empty():
		return
	var period := maxi(1, int(round(float(cfg.get("period_s", 6)) / SimWorld.DT)))
	var ore_in := int(cfg.get("ore_in", 0))
	var cap := int(cfg.get("stock_cap", 0))   # 0 or absent: no cap (old behaviour)
	for e in Inert7.blds(w, Inert7.REFINE):   # G7 LPPERF7: only `refines` defs (the loop skipped the rest)
		if not w.entities.has(int(e.id)) or not bool(Content.building(e.def).get("refines", false)):  # G3a: flag, any faction
			continue
		var fid := int(e.owner)
		if not bool(e.built) or not w.factions.has(fid):
			continue
		var f: Dictionary = w.factions[fid]
		var status := ""
		if int(f.power_use) > int(f.power_prod):
			status = "LOW_POWER"
		else:
			var fuel_low := cap <= 0 or int(f.stock.get("fuel", 0)) < cap
			var ammo_low := cap <= 0 or int(f.stock.get("ammo", 0)) < cap
			var fuel_share := ore_in / 2
			var need := (fuel_share if fuel_low else 0) + ((ore_in - fuel_share) if ammo_low else 0)
			if not fuel_low and not ammo_low:
				status = "STOCK_FULL"
			elif int(f.stock.get("ore", 0)) < need:
				status = "NO_ORE"
			else:
				var acc := int(e.get("refine_acc", 0)) + 1
				if acc >= period:
					acc = 0
					if need > 0 and w.spend(fid, {"ore": need}, "refinery"):
						f.stats.ore_refined = int(f.stats.get("ore_refined", 0)) + need  # G3b gate counter (STG4)
						var out := {}
						if fuel_low:
							out["fuel"] = int(cfg.get("fuel_out", 0))
						if ammo_low:
							out["ammo"] = int(cfg.get("ammo_out", 0))
						w.credit(fid, out, "refinery")
				e.refine_acc = acc
		if String(e.status) != status:
			e.status = status


## G3a Salvage Yard (S3-sim, CONTRACTS_G3a section 3.4): every MAGNET_EVERY ticks each built
## building with `scrap_magnet = R` pulls 1 salvage from every salvage pile whose position lies
## within R tiles of its footprint. Conserving: the pile loses exactly what is credited
## (w.credit cause "scrap_magnet"). Emptied piles are removed like a harvested-out deposit.
static func _scrap_magnets(w: SimWorld) -> void:
	var yards := []
	for b in Inert7.blds(w, Inert7.MAGNET):   # G7 LPPERF7: only scrap_magnet > 0 defs
		if w.entities.has(int(b.id)) and bool(b.built) and w.factions.has(int(b.owner)):
			var r := float(Content.building(b.def).get("scrap_magnet", 0))
			if r > 0.0:
				yards.append([b, r])
	if yards.is_empty():
		return
	var piles := []
	for r in SimIndex.of(w, "resource"):
		if w.entities.has(int(r.id)) and String(r.res) == "salvage" and int(r.amount) > 0:
			piles.append(r)
	var gone := []
	for y in yards:
		var b: Dictionary = y[0]
		var rad: float = y[1]
		var fid := int(b.owner)
		var got := 0
		for r in piles:
			if int(r.amount) <= 0:
				continue
			if _foot_dist(Vector2(r.pos), b.cell, int(b.size)) > rad:
				continue
			r.amount = int(r.amount) - 1
			got += 1
			if int(r.amount) <= 0:
				gone.append(r)
		if got > 0:
			w.credit(fid, {"salvage": got}, "scrap_magnet")
	for r in gone:
		var rid := int(r.id)
		var rpos: Vector2 = r.pos
		w.destroy(rid, "depleted")
		w.emit("ResourceDepleted", {"id": rid, "res": "salvage", "pos": rpos})


static func _foot_dist(pos: Vector2, cell: Vector2i, size: int) -> float:
	var dx := maxf(maxf(float(cell.x) - pos.x, pos.x - float(cell.x + size)), 0.0)
	var dy := maxf(maxf(float(cell.y) - pos.y, pos.y - float(cell.y + size)), 0.0)
	return Vector2(dx, dy).length()
