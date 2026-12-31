extends RefCounted
## Fair autonomous AI opponent (owner: agent G). Contract: docs/CONTRACTS.md section 6.
## Bounded state machine + simple utility scores, deterministic, all state in w.ai_state[fid]
## (serializable). It acts only through w.submit() and reads only its own side, the public map,
## Content, w.visible_enemies(fid), w.memory[fid] and w.fog[fid] (convention: ai_util.gd).
## Modules: ai_econ.gd (build order, placement, gathering), ai_mil.gd (intel, production,
## scouting), ai_army.gd (attack / regroup / defend). G2: ai_logistics.gd (truck, resupply,
## repair), ai_tactics.gd (officer-led waves, flanking, bridge); their state lives in st.g2.
## G3a (agent AI3): faction-agnostic (every def from Content.role / unit and building flags),
## multi-enemy targeting + victory objectives (ai_g3.gd), drone raids and artillery
## (ai_g3_units.gd); their state lives in st.g3.
## G3b (agent AI4): stage-aware defs (U.role), research + advancement, Stage 9 roles, recon and
## big-map crossing routes (ai_stage.gd); state in st.g4. Per-def classification is cached.

const U = preload("res://sim/ai/ai_util.gd")
const Econ = preload("res://sim/ai/ai_econ.gd")
const Mil = preload("res://sim/ai/ai_mil.gd")
const Army = preload("res://sim/ai/ai_army.gd")
const Logi = preload("res://sim/ai/ai_logistics.gd")
const Tac = preload("res://sim/ai/ai_tactics.gd")
const G3 = preload("res://sim/ai/ai_g3.gd")
const G3U = preload("res://sim/ai/ai_g3_units.gd")
const Stage = preload("res://sim/ai/ai_stage.gd")
const G4B = preload("res://sim/ai/ai_g4b.gd")
const AiAir = preload("res://sim/ai/ai_air.gd")  # G5 scaffold
const AiNaval = preload("res://sim/ai/ai_naval.gd")  # G5 scaffold
const G5 = preload("res://sim/ai/ai_g5.gd")  # G5 (AI6): drone teams, tactical, auto truck / evac
const G6 = preload("res://sim/ai/ai_g6.gd")  # G6 scaffold (owner AI7-USE): every G6 unit and system
const Doctrine = preload("res://sim/ai/doctrine/doctrine.gd")  # G6 scaffold (owner AI7-DOC)
const Triggers = preload("res://sim/systems/triggers.gd")
const Waves = preload("res://sim/systems/waves.gd")  # G6: survival attacker (MODES6)
const CnRole7 = preload("res://sim/systems/cn_role7.gd")  # G7 CNROLE7 (13.9c-29): strike teams / spec ops are never in any AI roster
const Coalition10 = preload("res://sim/systems/coalition10.gd")  # G10 AI doctrine adapter
const CoalitionAi10 = preload("res://sim/ai/coalition_ai10.gd")
const TimberAI = preload("res://sim/ai/timber_ai12.gd")  # G12 close-out (wood12u): timber with land use on (human sides only)
const Tac12 = preload("res://sim/ai/tactical12.gd")  # G12 close-out (ai12): units the tactical layer drives itself are held
const Air12 = preload("res://sim/ai/air12_ai.gd")  # G12 aiair12: tactical_ai only: QRF VTOL lifts, medevac bookings


static func new_state(w: SimWorld, fid: int) -> Dictionary:
	var d := U.diff(w, fid)
	# per-side personality (deterministic from seed + fid, no RNG draw): attack threshold x0.9..1.25
	var thr := int(round(float(d.attack_army_pop) * (0.9 + 0.35 * U.personal(w, fid, 1))))
	var scout := -1
	for e in w.units_of(fid):
		if is_scout_def(w, fid, String(e.def)):
			scout = int(e.id)
			break
	var st := {
		# inspector fields (HUD debug panel)
		"objective": "build_up", "strategy_scores": {}, "last_command": "", "last_result": "",
		"next_think_tick": 0, "known_contacts": {}, "log": [],
		# bookkeeping
		"pending": {}, "backoff": {}, "bad_origins": [], "cmds_issued": 0, "rejects": 0, "losses": 0,
		"think_count": 0, "next_build": "", "saving_for": "", "gather_plan": {}, "all_in": false,
		"hit_tick": -100000, "hit_pos": Vector2.ZERO, "threat_tick": -100000, "threat_pos": Vector2.ZERO,
		# army
		"attack_pop": thr, "attack_group": [], "launch_size": 0, "attack_target": Vector2.ZERO,
		"launches": 0, "army_mode": "", "focus_id": -1, "search_i": 0, "amoves_enemy_half": 0,
		"rally": Vector2.ZERO, "rallied": {}, "enemy_vehicles_seen": 0,
		"momentum": 0.0, "prev_killed": 0, "prev_lost": 0, "failed_waves": 0, "tower_seen": false,
		# route personality: 0 bridge, 1 ford A, 2 ford B; (seed + fid) % 3 gives the two sides different routes
		"route": (absi(int(w.seed_value)) + fid) % 3, "attack_via": Vector2(-1, -1),
		# scouting
		"scout_id": scout, "scout_phase": "enemy_base", "scout_wp": 0, "recon_requeues": 0,
		"want_scout": false, "patrol": [],
	}
	st.patrol = Mil.patrol_points(w, fid)
	st.g2 = _new_g2(w, fid)
	st.g3 = G3.new_g3(w, fid)
	st.g4 = Stage.new_g4(w, fid)
	st.g5 = G4B.new_g5()
	st.fid = fid
	if Stage.multi_crossing(w):
		st.patrol = Stage.patrol_points(w, fid)
	if int(st.g3.terms.bridge) > 0:
		st.route = 0  # hold_bridge: the officer secures the span itself (ai_tactics crossing)
	st.rally = _rally_point(w, fid)
	U.log_line(st, w, "AI online (%s, %s): attack at army pop %d" % [String(w.cfg.get("ai_difficulty", "normal")), U.fac(w, fid), thr])
	return st


## The scout: the faction's recon unit; a faction without one (Human B) scouts with its start
## infantry (the first start unit that is not a worker, officer or supply vehicle).
static func is_scout_def(w: SimWorld, fid: int, def_id: String) -> bool:
	var rec := U.role_unit(w, fid, "recon")
	if rec != "":
		return def_id == rec
	var f := U.fac(w, fid)
	for u in Content.faction(f).get("start_units", []):
		var ud := String(u)
		if not (U.uflag(ud, "can_build") or U.uflag(ud, "can_gather") or U.uflag(ud, "is_officer") or U.uflag(ud, "is_supply")):
			return def_id == ud
	return false


## G2 state. pub_res: ids of the deposits published in the initial map on our half, recorded at
## match start (public knowledge then), so later turns never probe unexplored deposits.
static func _new_g2(w: SimWorld, fid: int) -> Dictionary:
	var g2 := Logi.new_g2()
	g2.pub_all = U.all_public_deposits(w)  # G3a: re-zoned when a side is eliminated (U.scan_events)
	g2.pub_res = U.zone_deposits(w, fid, g2.pub_all, [])
	return g2


static func _rally_point(w: SimWorld, fid: int) -> Vector2:
	return U.base_pos(w, fid) + U.front_dir(w, fid) * 7.0


## Called every tick by SimWorld.step(). Scans this tick's own-command results every tick and
## thinks every think_interval_ticks of the configured difficulty.
static func think(w: SimWorld, fid: int) -> void:
	if bool(w.cfg.get("practice13_s6", false)) and preload("res://sim/systems/practice13_s6.gd").quiet(w):
		return   # G13 slice 6 practice: the Machine holds its base until its first party has come and gone
	if bool(w.cfg.get("practice13_s7", false)) and preload("res://sim/systems/practice13_s7.gd").quiet(w):
		return   # G13 slice 7 practice: the same
	if bool(w.cfg.get("practice13_s3", false)) or bool(w.cfg.get("practice13_s5", false)):   # slice 5: its flights are flown by air_practice13.gd
		return   # G13 slice 3 practice: the Machine holds its base (its units still fire back); its raids razed the bunkers within days
	think_with(w, fid, null)


## Own units at which a think splits its work over two thinks (G3b think-cost budget): even
## thinks run the economy modules (repair, construction, gathering, engineers, scout, officers,
## stage plan, production), odd thinks the military ones (resupply, army, artillery, air, EW,
## truck). Intel, targeting and the context run every think. Small armies think in full.
const STAGGER_UNITS := 600


## Think-interval multiplier for huge armies (G3b budget: under 2 ms per tick per side on
## average at 2,000-5,000 own units): x1 below 2,000 own units, then +1 per 1,500 (x2 at 2,000,
## x3 at 3,500, at most x4). Orders to thousands of units are macro decisions; defence reacts
## at most a few seconds later.
static func think_mult(n_units: int) -> int:
	if n_units < 2000:
		return 1
	return mini(4, 2 + (n_units - 2000) / 1500)


## think() body. `prof` (tools/ai_bench only, else null) gets prof.mark(fid, phase) after each phase.
static func think_with(w: SimWorld, fid: int, prof) -> void:
	var st: Dictionary = w.ai_state[fid]
	if not st.has("g2"):
		st.g2 = _new_g2(w, fid)  # pre-G2 save
	if not st.has("g3"):
		st.g3 = G3.new_g3(w, fid)  # pre-G3a save
	if not st.has("g4"):
		st.g4 = Stage.new_g4(w, fid)  # pre-G3b save
	G4B.g5(st)  # pre-G4b save
	U.scan_events(w, fid, st)
	if prof != null:
		prof.mark(fid, "scan_events")
	if w.tick < int(st.next_think_tick):
		return
	if Waves.is_attacker(w, fid):
		# G6 (MODES6 CR 755): the survival attacker has no base, workers or income; only WaveAI drives
		# it, once per tick from AiCommand.tick (not called here too: tools/soak.gd detaches
		# w.ai_state during step(), so AiCommand would host it in sys_state and a second call here
		# with this st would drive every wave twice)
		st.next_think_tick = w.tick + int(U.diff(w, fid).think_interval_ticks)
		return
	st.think_count = int(st.think_count) + 1
	var ctx := _context(w, fid, st)
	# AI4-3: never spend the last gatherer's price on anything else (a Machine that lost every hauler
	# with 13 salvage left could never gather again; heartland soak1, t=43200 on)
	st.worker_hold = {}
	if (ctx.gatherers as Array).size() < U.WORKER_FLOOR:
		var gi := U.role(w, fid, "gatherer")
		if gi != "":
			st.worker_hold = (Content.production(gi).get("cost", {}) as Dictionary).duplicate()
	else:
		# AI6-2 (heartland v7 s2): crews that cost salvage (b_crew 10, m_hauler 20) need a salvage floor
		# before the last one dies: Human B spent its salvage to 2-6 on units, lost every crew and sat on
		# 5600 idle credits for 40k ticks unable to buy one. Units never dip below 3 crews' salvage.
		var gi2 := U.role(w, fid, "gatherer")
		var gs := int((Content.production(gi2).get("cost", {}) as Dictionary).get("salvage", 0)) if gi2 != "" else 0
		if gs > 0:
			st.worker_hold = {"salvage": gs * U.WORKER_FLOOR, "soft": 1}
	# load = own units or enemies seen last think, whichever is larger (both scale the think cost)
	var n_units := maxi((ctx.units as Array).size(), int(st.get("vis_n", 0)))
	# AI4-3: the world-wide unit count also paces thinking (count only, never a decision input):
	# visible_enemies scans every entity on the map, ~44 ms a think at 5,300 units even for a
	# 306-unit side that sees few of them (ai_bench --units=5000, f1 intel phase)
	var pace_n := maxi(n_units, w.entities.size())  # AI-FAIR: count only (think pacing, save/load stable)
	st.next_think_tick = w.tick + int(U.diff(w, fid).think_interval_ticks) * think_mult(pace_n)
	if ctx.hq != null:
		st.rally = _rally_point(w, fid)
	if prof != null:
		prof.mark(fid, "context")
	var big := n_units >= STAGGER_UNITS
	var econ_turn := not big or int(st.think_count) % 2 == 0
	var mil_turn := not big or int(st.think_count) % 2 == 1
	var held := w.sys_state.has("hours_in14") and SimWorld.HoursIn14.held(w)   # G14 "Hours In": until its first assault this side builds and guards, its probes are the match's own
	if held:
		econ_turn = true
		mil_turn = false
	Mil.update_intel(w, fid, st, ctx)
	var scripted = Triggers.ai_target(w, fid)  # G4 (AI5): scenario ai_target trigger (public to this side)
	st.g5.ai_target = "" if scripted == null else str(Vector2(scripted).round())
	if prof != null:
		prof.mark(fid, "intel")
	Stage.note_bridges(w, fid, st)
	G3.choose_target(w, fid, st)
	Tac.manage_bridge(w, fid, st, ctx)
	if prof != null:
		prof.mark(fid, "target_bridge")
	var army_pop: int = ctx.army_pop
	_support_trim(w, fid, st, ctx)
	if econ_turn:
		Logi.manage_repair(w, fid, st, ctx)
		Econ.manage_construction(w, fid, st, ctx)
		G4B.manage_fort(w, fid, st, ctx)
		Econ.manage_gather(w, fid, st, ctx)
		Econ.manage_engineers(w, fid, st, ctx)
		TimberAI.manage(w, fid, st, ctx)   # G12 timber: wood building staffed, lost vehicle rebuilt (no-op unless land use is on)
		if not held:
			Mil.manage_scout(w, fid, st, ctx)
		if prof != null:
			prof.mark(fid, "econ")
		Tac.manage_officer_training(w, fid, st, ctx, army_pop)
		Stage.manage(w, fid, st, ctx, army_pop)
		Stage.manage_recon(w, fid, st, ctx)
		if prof != null:
			prof.mark(fid, "officer_stage")
		Logi.manage_truck_production(w, fid, st, ctx, army_pop)
		G4B.manage_production(w, fid, st, ctx)
		G5.manage_production(w, fid, st, ctx)
		G5.manage_hospital(w, fid, st, ctx)
		Mil.manage_production(w, fid, st, ctx)
		Air12.build(w, fid, st, ctx)       # G12 aiair12 (no-op without tactical_ai)
		if prof != null:
			prof.mark(fid, "production")
	if mil_turn:
		Logi.manage_resupply(w, fid, st, ctx)
		if prof != null:
			prof.mark(fid, "resupply")
		G4B.manage_ferry(w, fid, st, ctx)
		G4B.manage_units(w, fid, st, ctx)
		G4B.manage_breach(w, fid, st, ctx)
		G4B.manage_gates(w, fid, st, ctx)
		Air12.manage(w, fid, st, ctx)      # G12 aiair12 (no-op without tactical_ai): VTOL and Hook leave ctx.air first
		AiAir.manage(w, fid, st, ctx)    # G5 scaffold (owner AI6-AN)
		AiNaval.manage(w, fid, st, ctx)  # G5 scaffold (owner AI6-AN)
		G5.manage_drones(w, fid, st, ctx)
		G5.manage_medical(w, fid, st, ctx)
		G5.manage_support(w, fid, st, ctx)
		G6.manage(w, fid, st, ctx)        # G6 scaffold (owner AI7-USE)
		Doctrine.think(w, fid, st, ctx)   # G6 scaffold (owner AI7-DOC)
		# G10: Coalition doctrine ops (decision quality only; no-op unless Coalition side).
		if Coalition10.active(w, fid):
			CoalitionAi10.choose_operation(w, fid)
		if prof != null:
			prof.mark(fid, "g4b")
		Army.manage_army(w, fid, st, ctx)
		if prof != null:
			prof.mark(fid, "army")
		G3U.manage_artillery(w, fid, st, ctx)
		G3U.manage_air(w, fid, st, ctx)
		Stage.manage_ew(w, fid, st, ctx)
		Logi.manage_truck(w, fid, st, ctx)
		if prof != null:
			prof.mark(fid, "arty_air_ew_truck")
	_scores(w, fid, st, ctx)
	var g2: Dictionary = st.g2
	g2.probe = "stage=%s waves=%d wd=%d pull=%d refill=%d rep=%d flank=%d bridge=%s/%d" % [String(g2.stage),
		int(g2.officer_waves), int(g2.withdrawals), int(g2.pullbacks), int(g2.refills), int(g2.repairs),
		int(g2.flanks), "ruined" if bool(g2.bridge_ruined) else "ok", int(g2.bridge_repairs)]
	st.g5.probe = G4B.probe(st)
	G5.probe(w, st, ctx)
	var g3: Dictionary = st.g3
	g3.probe = "tgt=%d out=%s retg=%d obj=%s caps=%d hold=%ds raids=%d arty=%d" % [int(g3.target_side),
		str(g3.eliminated), int(g3.retargets), String(g3.obj_kind), int(g3.captures),
		int(g3.hold_ticks) / SimWorld.TICK_RATE, int(g3.raids), int(g3.arty_moves)]
	if prof != null:
		prof.mark(fid, "scores")


## One snapshot of OWN units/buildings per think.
## AI7-USE-3: supply-capped late game with the army under half the supply: no new unarmed support
## units (U._bank_ok refuses their queue_unit; crews only up to the base cap + TRIM_CREWS). Valley d3
## s2 end: Human B 88 supply, army 29; Machine with no army survived both humans to the cap.
## st.trim is written only once it first turns on (G5 configs keep their hashes until then).
const TRIM_TICK := 36000
const TRIM_SLACK := 6
const TRIM_CREWS := 4


static func _support_trim(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	var f: Dictionary = w.factions[fid]
	var capped := int(f.pop) + int(ctx.queued_pop) >= int(f.pop_cap) - TRIM_SLACK
	var on := w.tick >= TRIM_TICK and capped and int(ctx.army_pop) * 2 < int(f.pop)
	if not on and not st.has("trim"):
		return
	if on != bool(st.get("trim", false)):
		U.log_line(st, w, "support trim %s (army %d of %d supply)" % ["on" if on else "off", int(ctx.army_pop), int(f.pop)])
	st.trim = on
	st.trim_crews_ok = (ctx.engineers as Array).size() < int(U.diff(w, fid).max_engineers) + TRIM_CREWS


static func _context(w: SimWorld, fid: int, st: Dictionary) -> Dictionary:
	# one pass over the entity table instead of units_of + buildings_of (same order as both)
	var units := []
	var buildings := []
	for id in w.entities:  # AI-FAIR: own entities only (owner == fid checked on the next line)
		var en: Dictionary = w.entities[id]  # AI-FAIR: own entities only (owner checked below)
		if int(en.owner) != fid:
			continue
		if en.kind == "unit":
			if CnRole7.is_cn(en):
				continue  # G7 CNROLE7 (owner 13.9c-29 / B16): counter-nanite strike teams and spec ops never join an AI army, defence, garrison or escort job; only missions and the player move them
			units.append(en)
		elif en.kind == "building":
			buildings.append(en)
	if U.own(w, fid, int(st.scout_id)) == null:
		st.scout_id = -1
		var rec := U.role_unit(w, fid, "recon")
		for e in units:
			if rec != "" and String(e.def) == rec:
				st.scout_id = int(e.id)
				st.scout_phase = "patrol" if int(st.recon_requeues) > 0 else "enemy_base"
				break
	var engineers := []  # every worker (builds and/or gathers)
	var builders := []   # can_build (Human crews / engineers, Machine repair bots)
	var gatherers := []  # can_gather (Human crews / engineers, Machine haulers)
	var army := []
	var officers := []
	var trucks := []
	var air := []        # is_air units: drone raids (ai_g3_units.gd), not in the main army
	var arty := []       # indirect-fire units: kept behind the line (ai_g3_units.gd)
	var held := []  # own army units not commandable this think (broken, resupplying)
	var recon := []      # G3b: recon-role units other than the scout (8->9 people gate pickets)
	var ew := []         # G3b: EW units (ew_radius, unarmed): held behind the front
	var carriers := []   # G4b: transports (cargo_slots): ferried by ai_g4b, not in the army
	var cengs := []      # G4b: combat engineers (mines / charges): ai_g4b, not economy crews
	var rec_def := U.role_unit(w, fid, "recon")
	if rec_def == U.role_unit(w, fid, "infantry"):
		rec_def = ""  # Machine: the scout crawler is its line infantry too
	var scout_id := int(st.scout_id)
	var army_pop := 0
	var pops := {}  # def -> pop (this think)
	var wood12 := []
	var t12: Dictionary = TimberAI.busy_ids(w, fid)  # G12 timber: own wood workers and gatherer vehicles (empty with land use off)
	for e in units:
		if not t12.is_empty() and t12.has(int(e.id)):
			wood12.append(e)
			continue  # they run themselves (Timber12): never builders, gatherers or army
		if not SimWorld.Timber12.Farm12.worker_of(w, int(e.id)).is_empty():
			wood12.append(e)
			continue  # G12 farms: Work Crews working on a farm run themselves
		if e.has("eng7") or e.has("s7"):
			continue  # G7 ENG7/SENT7 CR 3964 (owner 13.9c-12): facility staff run themselves (Engineer7 / Sentinels7)
		var def_id := String(e.def)
		var kc = _cls_cache.get(def_id)
		var k: int = kc if kc != null else _cls(def_id)
		if k & K_DRONE:
			continue  # G5 (AI6): launched drones fly their own short G5Mech flight; never ordered
		if e.has("ai_cmd"):
			held.append(e)  # G6 (AI7-CMD CR 744): driven by an ally commitment / the wave AI
			continue
		if bool(e.get("wounded", false)):
			held.append(e)  # G5 (AI6): wounded (immobile, no fire) until evacuated or bled out; valley
			continue        # v3: wounded wave members pinned the wave centroid / officer group for 50k ticks
		if k & K_CENG:
			cengs.append(e)
		elif k & (K_BUILD | K_GATHER):
			engineers.append(e)
			if k & K_BUILD:
				builders.append(e)
			if k & K_GATHER:
				gatherers.append(e)
		elif k & K_OFFICER:
			officers.append(e)
		elif k & K_SUPPLY:
			trucks.append(e)
		elif int(e.id) == scout_id:
			continue
		elif k & K_AIR:
			air.append(e)
		elif k & K_ARTY:
			arty.append(e)
		elif k & K_EW:
			ew.append(e)
		elif k & K_CARRIER:
			carriers.append(e)
		elif String(e.order.type) == "board":
			held.append(e)  # G4b: walking to a carrier (ai_g4b ferry)
		elif def_id == rec_def:
			recon.append(e)
		elif int(e.get("garrisoned_in", -1)) >= 0:
			held.append(e)  # G6 (AI7-USE): garrisoned squads hold their building (ai_g6_def)
		elif bool(e.get("broken", false)):
			held.append(e)  # morale.gd retreats it; never order it back into the fight
		elif Tac12.holds(w, e):
			held.append(e)  # G12 (ai12): on a special operations mission or a soldier depth course; the tactical layer drives it
		else:
			army.append(e)
			var pp = pops.get(def_id)
			if pp == null:
				pp = U.pop_of(def_id)
				pops[def_id] = pp
			army_pop += int(pp)
	var have := {}
	var built := {}
	var unfinished := {}
	var unfinished_total := 0
	var power := 0
	var cap_planned := 0
	var queued_pop := 0
	var hq = null
	for b in buildings:
		var def_id := String(b.def)
		have[def_id] = int(have.get(def_id, 0)) + 1
		power += int(Content.building(def_id).get("power", 0))
		cap_planned += int(Content.building(def_id).get("pop_cap", 0))
		if b.built:
			built[def_id] = int(built.get(def_id, 0)) + 1
		else:
			unfinished[def_id] = int(unfinished.get(def_id, 0)) + 1
			unfinished_total += 1
		if U.is_hq_def(def_id) and hq == null:
			hq = b
		for q in b.queue:
			for u in Content.production(String(q.item)).get("spawns", []):
				queued_pop += U.pop_of(String(u))
	# G6 (AI7-USE): a company in training at a Company HQ spawns whole once its supply fits; its pop
	# counts as queued so unit production leaves room for it and Econ builds supply (ARMY6 SUPPLY_CAP)
	for t in w.sys_state.get("companies", {}).get("training", []):
		if int(t.get("owner", -1)) == fid:
			queued_pop += int((t.get("plan", {}) as Dictionary).get("pop", 0))
	return {"units": units, "buildings": buildings, "engineers": engineers, "army": army,
		"have": have, "built": built, "unfinished": unfinished, "unfinished_total": unfinished_total,
		"power_planned": power, "cap_planned": cap_planned, "queued_pop": queued_pop, "hq": hq, "busy": {}, "visible": [],
		"officers": officers, "trucks": trucks, "held": held,
		"builders": builders, "gatherers": gatherers, "air": air, "arty": arty, "recon": recon, "ew": ew,
		"army_pop": army_pop, "army_n": army.size(), "carriers": carriers, "cengs": cengs, "wood12": wood12}


const K_BUILD := 1
const K_GATHER := 2
const K_OFFICER := 4
const K_SUPPLY := 8
const K_AIR := 16
const K_ARTY := 32
const K_EW := 64
const K_CARRIER := 128
const K_CENG := 256
const K_DRONE := 512  # G5 (AI6): launched drone (content launched_drone)
## def -> K_* bits. Pure function of the static content tables, so caching never changes outcomes;
## it keeps _context cheap with thousands of own units (G3b think-cost budget).
static var _cls_cache := {}


static func _cls(def_id: String) -> int:
	if _cls_cache.has(def_id):
		return int(_cls_cache[def_id])
	var k := 0
	if U.uflag(def_id, "can_build"):
		k |= K_BUILD
	if U.uflag(def_id, "can_gather"):
		k |= K_GATHER
	if U.uflag(def_id, "is_officer"):
		k |= K_OFFICER
	if U.uflag(def_id, "is_supply"):
		k |= K_SUPPLY
	if U.is_air(def_id):
		k |= K_AIR
	if U.is_artillery(def_id):
		k |= K_ARTY
	if float(Content.unit(def_id).get("ew_radius", 0)) > 0.0 and String(Content.unit(def_id).get("weapon", "")) == "":
		k |= K_EW
	if G4B.is_carrier_def(def_id):
		k |= K_CARRIER
	if G4B.is_ceng_def(def_id):
		k |= K_CENG
	if bool(Content.unit(def_id).get("launched_drone", false)):
		k |= K_DRONE
	_cls_cache[def_id] = k
	return k


## Utility scores shown in the inspector (0..1, higher = more pressing).
static func _scores(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	var army_pop: int = ctx.army_pop
	if (ctx.army as Array).size() != int(ctx.army_n):  # resupply moved some to held this think
		army_pop = 0
		for e in ctx.army:
			army_pop += U.pop_of(String(e.def))
	var thr := maxf(1.0, float(int(st.attack_pop)))
	var max_eng := maxf(1.0, float(int(U.diff(w, fid).max_engineers)))
	var threat := 1.0 if w.tick - int(st.threat_tick) < 200 else 0.0
	st.strategy_scores = {
		"economy": snappedf(clampf(1.0 - float(ctx.engineers.size()) / max_eng, 0.0, 1.0) * 0.5 + (0.5 if String(st.next_build) != "" else 0.0), 0.01),
		"army": snappedf(clampf(1.0 - float(army_pop) / thr, 0.0, 1.0), 0.01),
		"attack": snappedf(clampf(float(army_pop) / thr, 0.0, 1.0), 0.01),
		"defend": threat,
	}
