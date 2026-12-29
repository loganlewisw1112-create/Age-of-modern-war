extends RefCounted
## G13 slice 8, JUG-01 to JUG-03: the Juggernaut (a hexapod siege walker, in the place of the Heavy Battle Mech) and its R&D Hangar.
## Data: content13/strike/juggernaut13.json (all numbers PROVISIONAL). Rule: sys_state.jugg13, made by Strike13.setup only when the match
## has strike13; without it nothing here runs. Modern Human only (Strike13.may_own, Strike13.ours).
## State
##   sys_state.jugg13 = {ver, ids: [every Juggernaut on the map, ascending, looked up every LOOK ticks], hangars: {building id: row}}
##   row = {fid, at: [x, y] top-left tile, gate: team the apron is open for or -1, dt: doors open until tick,
##     b?: {left, total, paid} the Juggernaut in assembly, in?: the whole unit under repair (it left w.entities; Economy counts it here), msg?}
##   e.jugg13 = {po: pose "" (stands) | brace | crouch | hatch | stomp, k: ticks into it, w: pose it goes to, m: pod missiles, ml: launcher
##     rounds, sm: smoke charges, era: reactive tiles} and, only while they hold: nx (an order given in a pose, done once it stands),
##     cr (crouches for this Anvil), hc (hatch shuts at tick), un (passengers to let out), rp (hangar it walks to), hp (hit point factor of
##     the tiers), st (next stomp), lg / lt / lr (launchers: gap, last shot, refresh left), lo / off (launchers / pods held), g {gun: cooldown},
##     tg (braced: the target it was told to shoot), fi (it fires at tg after Combat this tick), bay {ph, t, n, tg}, rl (pods, as the Anvil's roof bay), cw (next intercept), sr / sk (smoke: reload, until), ev [picture, from, until]
## What it does by itself: walks over enemy infantry (crush_damage, G4bMech), leg guns, close-in gun against drones and low aircraft and
##   against missiles aimed at it, launchers and flank pods with their refresh times, reactive tiles, smoke below 40 % health.
## By order: siege brace, crouch, hatch, stomp, smoke, hold or free launchers and pods, repair; and every ordinary order. In a pose it does
##   not walk: an order to go somewhere makes it stand up first.
## Orders: unit_ids: jugg_brace / jugg_crouch / jugg_hatch / jugg_launchers / jugg_pods {on}, jugg_stomp, jugg_smoke, jugg_repair {building_id?};
##   building_id: jugg_build, jugg_cancel, jugg_out. The three tiers are ordinary research projects that run in the hangar (Tech13.lab).
## Events: JuggPose {id, pose}, JuggStomp {id, pos, hits}, JuggSmoke, JuggIntercept, JuggTile, JuggStored, JuggRepaired, JuggHangarLost.
## No class_name: preload by const.

const Strike13 = preload("res://sim/systems/strike13.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")
const HotState = preload("res://sim/hot_state.gd")
const Senses7 = preload("res://sim/systems/senses7.gd")

const KEY := "jugg13"
const UNIT := "a_juggernaut"
const HANGAR := "a_juggernaut_hangar"
const T := 20               # SimWorld.TICK_RATE
const LOOK := 10
const RETRY := 40
const NEAR_IN := 2.4        # tiles from the door lane at which the hangar's crane takes it in (the pad is 2 away)
const NONE := {}
const TIERS := ["jugg_t1", "jugg_t2", "jugg_t3"]
const POSES := {"jugg_brace": "brace", "jugg_crouch": "crouch", "jugg_hatch": "hatch"}
const YARD_ORDERS := ["jugg_build", "jugg_cancel", "jugg_out"]

const R_UNIT := "Select a Juggernaut."
const R_YARD := "Select a Juggernaut R&D Hangar."
const R_LIVE := "Not available in Live mode."
const R_ONE := "You already have a Juggernaut R&D Hangar: a side can hold only one."
const R_LP := "The Juggernaut is built only in Last Protocol matches."
const W_LANE := "Waiting: the door lane is blocked."
const W_SECOND := "Stands idle: only one R&D Hangar works for a side."


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func setup(w: SimWorld) -> void:
	w.sys_state[KEY] = {"ver": 1, "ids": [], "hangars": {}}


static func rule() -> Dictionary:
	return Strike13.table("rules").juggernaut


static func yard() -> Dictionary:
	return rule().hangar


## Any Juggernaut on the map? (G6Hooks: the RANGE and SHOT bits)
static func any(w: SimWorld) -> bool:
	return w.sys_state.has(KEY) and not w.sys_state[KEY].ids.is_empty()


# ================================================================ the two limits it keeps from the Heavy Battle Mech (owner decision 24)
static func limit_reason(w: SimWorld) -> String:
	if bool(w.cfg.get("practice13_s8", false)):
		return ""
	if not SimWorld.Research71.active(w):
		return R_LP
	var need := String(Content.production(UNIT).needs_research)
	return "" if SimWorld.Research71.unlocked(w, need) else "Requires research: %s." % SimWorld.Research71.TREE[need].name


## "" or why side fid may not place a hangar.
static func place_reason(w: SimWorld, fid: int) -> String:
	return R_ONE if not w.buildings_of(fid, HANGAR).is_empty() else limit_reason(w)


# ================================================================ upgrade tiers
static func tier(w: SimWorld, fid: int) -> int:
	return TIERS.filter(func(id): return (w.factions[fid].research.done as Array).has(id)).size() if w.factions.has(fid) else 0


## Merged effects of the side's finished tiers.
static func fx(w: SimWorld, fid: int) -> Dictionary:
	if not w.factions.has(fid):
		return NONE
	var done: Array = w.factions[fid].research.done
	var all: Dictionary = w.cache.get_or_add("jugg_fx", {})
	var c = all.get(fid)
	if c == null or int(c[0]) != done.size():
		c = [done.size(), {}]
		for id in TIERS:
			if done.has(id):
				(c[1] as Dictionary).merge(Strike13.def("research", id).effect, true)
		all[fid] = c
	return c[1]


static func tiles_max(w: SimWorld, fid: int) -> int:
	return int(rule().tiles.count) + int(fx(w, fid).get("tiles", 0))


static func _fit(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	var k := float(fx(w, int(e.owner)).get("hp", 1.0))
	var was := float(a.get("hp", 1.0))
	if k != was:
		e.max_hp = snappedf(float(Content.unit(UNIT).hp) * k, 1.0 / 1024.0)
		e.hp = minf(snappedf(float(e.hp) * k / was, 1.0 / 1024.0), float(e.max_hp))
		a.hp = k
		HotState.touch(w, int(e.id))


# ================================================================ answers for the other systems (G6Hooks, Pace71, Transport, Economy)
## The pose it is all the way in, "" while it stands or changes.
static func settled(e: Dictionary) -> String:
	var a: Dictionary = e.get(KEY, NONE)
	return String(a.po) if not a.is_empty() and a.po != "" and a.po != "stomp" and int(a.k) >= int(rule().pose_ticks[a.po]) else ""


static func damage_mult(w: SimWorld, src: Dictionary, s: Dictionary, t: Dictionary) -> float:
	var m := 1.0
	if src.has(KEY) and String(s.get("weapon", "")) == "jugg_cannon":
		m *= float(fx(w, int(src.owner)).get("cannon", 1.0))
	if t.has(KEY):
		m *= float(rule().get(settled(t), NONE).get("taken", 1.0))
	return m


static func acc_mult(_w: SimWorld, e: Dictionary) -> float:
	return float(rule().brace.accuracy) if e.has(KEY) and settled(e) == "brace" else 1.0


## Only the twin cannon reaches further.
static func range_mult(_w: SimWorld, e: Dictionary, s: Dictionary) -> float:
	return float(rule().brace.range) if e.has(KEY) and String(s.get("weapon", "")) == "jugg_cannon" and settled(e) == "brace" else 1.0


static func speed_mult(w: SimWorld, e: Dictionary) -> float:
	return float(fx(w, int(e.owner)).get("speed", 1.0))


## A shot at a Juggernaut: the close-in gun stops one missile, bomb or shell from above every few seconds; a reactive tile takes most of a
## direct anti-tank hit (`at` is the target's own place only when the shot hits).
static func shot_blocked(w: SimWorld, src: Dictionary, s: Dictionary, t: Dictionary, at: Vector2) -> bool:
	var a = t.get(KEY)
	if a == null or not Strike13.ours(w, int(t.owner)) or not w.is_enemy(int(src.get("owner", -1)), int(t.owner)):
		return false
	var cls := String(s.get("cls", ""))
	if (bool(s.get("guided", false)) or bool(s.get("indirect", false)) or cls == "top_attack") and int(a.get("cw", 0)) <= w.tick:
		a.cw = w.tick + int(fx(w, int(t.owner)).get("intercept_ticks", rule().intercept_ticks))
		_show(w, a, "ciws", 12)
		w.emit("JuggIntercept", {"id": int(t.id), "owner": int(t.owner), "pos": t.pos, "from": src.get("pos", t.pos)})
		return true
	if int(a.era) <= 0 or bool(s.get("indirect", false)) or not cls in ["at", "top_attack"] or at != Vector2(t.pos):
		return false
	a.era = int(a.era) - 1
	_show(w, a, "era", 8)
	w.emit("JuggTile", {"id": int(t.id), "owner": int(t.owner), "pos": t.pos, "left": int(a.era)})
	var x := s.duplicate()
	x.damage = float(s.damage) * float(rule().tiles.left)
	SimWorld.Combat.Damage.apply_hit(w, src, t, x, true)
	return true


static func add_population(w: SimWorld, pop: Dictionary) -> void:
	var rows: Dictionary = w.sys_state.get(KEY, NONE).get("hangars", NONE)
	for bid in rows:
		if rows[bid].has("in") and pop.has(int(rows[bid]["in"].owner)):
			pop[int(rows[bid]["in"].owner)] += int(Content.unit(UNIT).pop)


## Transport: may a soldier climb in now? Asks for the hatch when it is shut; it closes by itself when nobody comes any more.
static func hatch_open(w: SimWorld, e: Dictionary) -> bool:
	var a: Dictionary = _rec(w, e)
	if bool(e.moving) or a.has("cr") or a.has("rp"):
		return false
	if a.w != "hatch":
		_want(w, e, a, "hatch")
		a.hc = 0
	if a.has("hc"):
		a.hc = w.tick + int(rule().hatch_close_ticks)
	return settled(e) == "hatch"


## Transport: an order to unload waits for the stair.
static func let_out(w: SimWorld, e: Dictionary, ids: Array) -> bool:
	if hatch_open(w, e):
		return true
	var a: Dictionary = _rec(w, e)
	if a.w != "hatch":
		_want(w, e, a, "hatch")
		a.hc = w.tick + int(rule().hatch_close_ticks)
	a.un = ids.duplicate()
	return false


## An Anvil comes down over it: down into the clamps. True when it is crouched.
static func crouch_for(w: SimWorld, e: Dictionary, ship: int) -> bool:
	var a: Dictionary = _rec(w, e)
	if a.w != "crouch":
		_want(w, e, a, "crouch")
		a.cr = ship
	return settled(e) == "crouch"


# ================================================================ before the systems
static func _rec(w: SimWorld, e: Dictionary) -> Dictionary:
	if not e.has(KEY):
		var r := rule()
		e[KEY] = {"po": "", "k": 0, "w": "", "m": int(r.pods.missiles), "ml": int(r.launchers.rounds), "sm": int(r.smoke.charges), "era": tiles_max(w, int(e.owner))}
		_fit(w, e, e[KEY])
	return e[KEY]


static func begin(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	if w.tick % LOOK == 1:
		st.ids = []
		for e in SimIndex.of(w, "unit"):
			if e.def == UNIT and SimIndex.alive(w, e):
				st.ids.append(int(e.id))
				_fit(w, e, _rec(w, e))
	if not bool(w.cfg.get("live_mode", false)):
		_hangars(w, st)
	for id in st.ids:
		var e = w.entities.get(id)
		if e != null and Strike13.ours(w, int(e.owner)):
			_step(w, st, e, _rec(w, e))


static func _hold() -> Dictionary:
	return {"type": "hold", "jugg": 1}


static func _stand_still(w: SimWorld, e: Dictionary) -> void:
	SimWorld.Movement.stop_path(e)
	e.order = _hold()
	HotState.touch(w, int(e.id))


static func _want(w: SimWorld, e: Dictionary, a: Dictionary, pose: String) -> void:
	for k in ["nx", "cr", "hc", "un", "tg", "fi"]:
		a.erase(k)
	a.w = pose
	if pose != "":
		_stand_still(w, e)
	w.emit("JuggPose", {"id": int(e.id), "owner": int(e.owner), "pose": pose})


static func _step(w: SimWorld, st: Dictionary, e: Dictionary, a: Dictionary) -> void:
	if a.has("cr"):
		var ship = w.entities.get(int(a.cr))
		if ship == null or int(ship.get("anvil13", NONE).get("job", NONE).get("u", -1)) != int(e.id):
			_want(w, e, a, "")   # the ship let go of it, or went elsewhere
	if a.has("rp"):
		_walk_in(w, st, e, a)
		if not w.entities.has(int(e.id)):
			return
	if a.po != "" or a.w != "":
		if not e.order.has("jugg"):
			if e.order.type == "attack" and _reach(w, e, int(e.order.get("target_id", -1))) != null:   # it hits that from where it stands
				a.tg = int(e.order.target_id)
				_stand_still(w, e)
			elif bool(e.moving) or e.order.type in ["move", "attack_move"]:
				var o: Dictionary = e.order.duplicate(true)
				_want(w, e, a, "")
				a.nx = o
				_stand_still(w, e)
			elif e.order.type != "attack":
				a.erase("nx")
				a.erase("tg")
				_stand_still(w, e)
		_pose(w, e, a)
		if a.has("tg"):
			if _reach(w, e, int(a.tg)) == null:
				a.erase("tg")
			elif int(e.get("cd_ticks", 0)) <= 1:
				a.fi = 1
				e.cd_ticks = 3   # Combat keeps off this shot
		if a.po != "" and settled(e) != "brace":
			e.cd_ticks = maxi(int(e.get("cd_ticks", 0)), 2)   # the twin cannon needs firm legs
	if a.po == "" and a.w == "" and e.order.has("jugg"):
		e.order = {"type": "idle"}
		if a.has("nx"):
			e.order = a.nx
			a.erase("nx")
			if e.order.get("target") is Vector2 and not SimWorld.Movement.order_path(w, e, e.order.target):
				e.order = {"type": "idle"}
		HotState.touch(w, int(e.id))


## Entity `id` when the braced twin cannon reaches it now, else null.
static func _reach(w: SimWorld, e: Dictionary, id: int):
	if settled(e) != "brace":
		return null
	var s: Dictionary = SimWorld.Combat.stats(e)
	var t = SimWorld.Combat._valid_target(w, int(e.owner), id, s)
	return t if t != null and SimWorld.Combat.dist_to(e.pos, t) <= float(s.range) * range_mult(w, e, s) else null


## Combat's own search (native code) knows only the weapon's plain range: the longer reach of a braced walker is fired from here, and so
## is the target it was ordered to shoot.
static func _far_shot(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	var t = null
	if a.has("fi"):
		a.erase("fi")
		e.cd_ticks = 0
		t = _reach(w, e, int(a.get("tg", -1)))
	elif not a.has("tg") and int(e.target) < 0 and int(e.get("cd_ticks", 0)) <= 0 and settled(e) == "brace":
		t = SimWorld.Anvil13._find_target(w, e, SimWorld.Combat.stats(e))
	if t != null:
		SimWorld.Combat._fire(w, e, SimWorld.Combat.stats(e), t)


static func _pose(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	if a.po == "":
		a.po = a.w
		a.k = 0
	if a.po == "stomp":
		a.k = int(a.k) + 1
		if int(a.k) == int(rule().stomp.hit_tick):
			_stomp(w, e, a)
		if int(a.k) >= int(rule().pose_ticks.stomp):
			a.po = ""
			a.k = 0
			a.w = "" if a.w == "stomp" else a.w
		return
	if a.po == a.w:
		a.k = mini(int(a.k) + 1, int(rule().pose_ticks[a.po]))
	else:
		a.k = int(a.k) - 1
		if int(a.k) <= 0:
			a.po = ""
			a.k = 0
	if settled(e) == "hatch":
		if a.has("un"):
			var ids: Array = a.un
			a.erase("un")
			SimWorld.Transport.unload(w, e, ids, e.pos, "unload")
		if int(a.get("hc", w.tick + 1)) <= w.tick:
			_want(w, e, a, "")


## Everything hostile that stands under or right beside its legs.
static func under(w: SimWorld, e: Dictionary) -> Array:
	return SimWorld.G4bMech.near_units(w, e.pos, float(Content.unit(UNIT).radius) + float(rule().stomp.reach)).filter(func(c):
		return w.entities.has(int(c.id)) and w.is_enemy(int(e.owner), int(c.owner)) and not SimWorld.G4bMech._is_air(c))


static func _stomp(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	var s: Dictionary = SimWorld.Combat.stats(e).duplicate()
	s.merge({"weapon": "jugg_stomp", "cls": "demolition", "damage": float(rule().stomp.damage), "splash": 0.0, "guided": false, "indirect": false}, true)
	var hits := under(w, e)
	for c in hits:
		SimWorld.Combat.Damage.apply_hit(w, e, c, s, true)
	a.st = w.tick + int(rule().stomp.recharge_ticks)
	w.emit("JuggStomp", {"id": int(e.id), "owner": int(e.owner), "pos": e.pos, "hits": hits.size()})


# ================================================================ after Combat: guns, launchers, pods, smoke
static func tick(w: SimWorld) -> void:
	if not on(w):
		return
	for id in w.sys_state[KEY].ids:
		var e = w.entities.get(id)
		if e == null or not e.has(KEY) or not Strike13.ours(w, int(e.owner)):
			continue
		var a: Dictionary = e[KEY]
		_smoke_step(w, e, a)
		var shot := SimWorld.Anvil13.step_guns(w, e, a, rule().guns)
		if shot != "" and (not a.has("ev") or int(a.ev[2]) <= w.tick):
			_show(w, a, "ciws" if shot == "ciws" else "mg", 4)
		_far_shot(w, e, a)
		var firm: bool = a.po == "" or a.po == "brace"
		_launchers(w, e, a, firm and not a.has("lo"))
		SimWorld.Anvil13.bay_step(w, e, a, rule().pods, "jugg_pod", firm and not a.has("off"))


static func _show(w: SimWorld, a: Dictionary, pic: String, n: int) -> void:
	a.ev = [pic, w.tick, w.tick + n]


static func refresh_ticks(w: SimWorld, fid: int) -> int:
	return int(float(rule().launchers.refresh_ticks) * float(fx(w, fid).get("refresh", 1.0)))


## Two launchers of four rounds. Empty, or left alone for a while with some gone, they refresh as a whole.
static func _launchers(w: SimWorld, e: Dictionary, a: Dictionary, may: bool) -> void:
	var r: Dictionary = rule().launchers
	if a.has("lr"):
		a.lr = int(a.lr) - 1
		if int(a.lr) <= 0:
			a.erase("lr")
			a.ml = int(r.rounds)
		return
	if int(a.ml) <= 0 or (int(a.ml) < int(r.rounds) and w.tick - int(a.get("lt", 0)) >= int(r.idle_ticks)):
		a.lr = refresh_ticks(w, int(e.owner))
		return
	if int(a.get("lg", 0)) > 0:
		a.lg = int(a.lg) - 1
		return
	if not may:
		return
	var s := SimWorld.Anvil13.gun_stats(w, e, "jugg_missile")
	var t = SimWorld.Anvil13._find_target(w, e, s)
	if t != null:
		var cd := SimWorld.Anvil13._shoot(w, e, s, t)
		if cd > 0:
			a.ml = int(a.ml) - 1
			a.lg = cd
			a.lt = w.tick
			_show(w, a, "ml", 8)


static func fire_smoke(w: SimWorld, e: Dictionary) -> void:
	var a: Dictionary = e[KEY]
	var r: Dictionary = rule().smoke
	a.sm = int(a.sm) - 1
	a.sk = w.tick + int(r.secs) * T
	if not a.has("sr"):
		a.sr = int(r.reload_ticks)
	Senses7.add_smoke(w, e.pos, float(r.radius), float(r.secs))
	w.emit("JuggSmoke", {"id": int(e.id), "owner": int(e.owner), "pos": e.pos})


static func _smoke_step(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	if a.has("sk") and w.tick >= int(a.sk):
		a.erase("sk")
	if a.has("sr"):
		a.sr = int(a.sr) - 1
		if int(a.sr) <= 0:
			a.erase("sr")
			a.sm = int(a.sm) + 1
			if int(a.sm) < int(rule().smoke.charges):
				a.sr = int(rule().smoke.reload_ticks)
	if int(a.sm) > 0 and not a.has("sk") and float(e.hp) < float(rule().smoke.auto_hp) * float(e.max_hp) and w.tick - int(e.get("last_hit_tick", -1000)) <= 1:
		fire_smoke(w, e)


# ================================================================ the hangar
static func _at(row: Dictionary, p: Array) -> Vector2:
	return Vector2(float(row.at[0]) + float(p[0]), float(row.at[1]) + float(p[1]))


static func lane(row: Dictionary) -> Vector2:
	return _at(row, yard().lane)


static func pad(row: Dictionary) -> Vector2:
	return _at(row, yard().pad)


static func row_of(w: SimWorld, b):
	return null if b == null else w.sys_state.get(KEY, NONE).get("hangars", NONE).get(int(b.id))


## The one that works: the oldest finished hangar of the side.
static func main_id(w: SimWorld, fid: int) -> int:
	for b in w.buildings_of(fid, HANGAR):
		if b.built:
			return int(b.id)
	return -1


static func _gate(w: SimWorld, row: Dictionary, team: int) -> void:
	if int(row.gate) == team:
		return
	var r: Array = yard().apron
	var cells := []
	for y in int(r[3]):
		for x in int(r[2]):
			cells.append(Vector2i(int(row.at[0]) + int(r[0]) + x, int(row.at[1]) + int(r[1]) + y))
	SimWorld.Movement.set_gate(w, cells, -1, false)
	if team >= 0:
		SimWorld.Movement.set_gate(w, cells, team, false, true)
	row.gate = team


static func _hangars(w: SimWorld, st: Dictionary) -> void:
	for fid in w.factions:
		for b in w.buildings_of(int(fid), HANGAR):
			if b.built and not st.hangars.has(int(b.id)) and Strike13.ours(w, int(fid)):
				st.hangars[int(b.id)] = {"fid": int(fid), "at": [int(b.cell.x), int(b.cell.y)], "gate": -1, "dt": 0}
				b.rally = pad(st.hangars[int(b.id)])
	for bid in st.hangars.keys():
		var row: Dictionary = st.hangars[bid]
		var b = w.entities.get(bid)
		if b == null or int(b.owner) != int(row.fid):   # destroyed, or taken: what was in it is outside again, the assembly is lost
			_gate(w, row, -1)
			st.hangars.erase(bid)
			if row.has("in"):
				_lost(w, b, row)
			continue
		_gate(w, row, SimWorld.Movement.team_of(w, b))
		row.erase("msg")
		if main_id(w, int(row.fid)) != int(bid):
			row.msg = W_SECOND
		elif row.has("in"):
			_serve(w, b, row)
		elif row.has("b"):
			_assemble(w, b, row)
		b.status = String(row.get("msg", ""))


static func _lost(w: SimWorld, b, row: Dictionary) -> void:
	var e: Dictionary = row["in"]
	var at := lane(row)
	if b != null:
		at = Vector2(SimWorld.Production._spawn_cells(w, b, "vehicle", 1, pad(row))[0]) + Vector2(0.5, 0.5)
	e.hp = minf(float(e.hp), snappedf(float(e.max_hp) * float(yard().lost_hp), 1.0 / 1024.0))
	_back(w, e, at)
	w.emit("JuggHangarLost", {"id": int(e.id), "owner": int(e.owner)})


## Entry points (slice 9, LOG-05f). A Juggernaut that stands leaves the map for the maglev's heavy strip as one whole unit, with the soldiers in it; {} when it cannot.
static func take_below(w: SimWorld, id: int) -> Dictionary:
	var e = w.entities.get(id)
	if e == null or e.def != UNIT or bool(e.get("moving", false)):
		return {}
	var a := _rec(w, e)
	if a.po != "" or a.w != "" or a.has("cr"):
		return {}
	SimWorld.Movement.stop_path(e)
	e.order = {"type": "idle"}
	e.target = -1
	for k in ["patrol", "guard", "unload_order"]:
		e.erase(k)
	for k in ["nx", "rp", "hc", "un", "tg", "fi", "g", "bay", "ev", "lg"]:
		a.erase(k)
	w.entities.erase(id)
	w.sys_state[KEY].ids.erase(id)
	SimWorld.Transport._cache(w).carriers.erase(id)   # it is not shot down: its soldiers stay in it
	SimWorld.Transport._invalidate(w)
	w.cache.erase("transport")
	return e


## The unit take_below gave is on the map again at `at`. False when there is no room.
static func come_up(w: SimWorld, unit: Dictionary, at: Vector2) -> bool:
	if SimWorld.Anvil13.drop_reason(w, {"id": -1}, unit, at, true) != "":
		return false
	_back(w, unit, at)
	w.cache.erase("transport")
	return true


## Called to the heavy strip: it gets up when it is in a pose, then waits under `order`. Any other order ends that.
static func wait_for(w: SimWorld, e: Dictionary, order: Dictionary) -> void:
	var a := _rec(w, e)
	if a.po != "" or a.w != "":
		_want(w, e, a, "")
		a.nx = order
		return
	SimWorld.Movement.stop_path(e)
	e.order = order
	e.target = -1
	HotState.touch(w, int(e.id))


## The unit is on the map again under its old id.
static func _back(w: SimWorld, e: Dictionary, at: Vector2) -> void:
	e.pos = at
	e.facing = 0.0
	SimWorld.Transport._reinsert(w, [e])
	HotState.touch(w, int(e.id))
	var ids: Array = w.sys_state[KEY].ids
	if not ids.has(int(e.id)):
		ids.append(int(e.id))
		ids.sort()


static func _free_lane(w: SimWorld, row: Dictionary) -> bool:
	return not SimWorld.Anvil13._crowded(w, lane(row), float(Content.unit(UNIT).radius) * 0.9, [])


static func _assemble(w: SimWorld, b: Dictionary, row: Dictionary) -> void:
	var why := SimWorld.Anvil13._stopped(w, b)
	if why != "":
		row.msg = why
		return
	row.b.left = maxi(0, int(row.b.left) - 1)
	if int(row.b.left) > 0:
		return
	var f: Dictionary = w.factions[int(b.owner)]
	var n := int(Content.unit(UNIT).pop)
	if int(f.pop) + n > int(f.pop_cap):
		row.msg = SimWorld.Anvil13.W_POP
		return
	if not _free_lane(w, row):
		row.msg = W_LANE
		return
	row.erase("b")
	row.dt = w.tick + int(yard().door_ticks)
	var id := w.spawn_unit(UNIT, int(b.owner), lane(row))
	var e: Dictionary = w.entities[id]
	e.facing = 0.0
	_rec(w, e)
	w.sys_state[KEY].ids.append(id)
	f.pop = int(f.pop) + n
	f.stats.trained += 1
	SimWorld.Movement.order_move(w, e, b.rally)
	w.emit("ProductionCompleted", {"building_id": int(b.id), "item": UNIT, "unit_ids": [id], "owner": int(b.owner)})


static func needs(w: SimWorld, e: Dictionary) -> bool:
	var d := Content.unit(UNIT)
	var a: Dictionary = e.get(KEY, NONE)
	return float(e.hp) < float(e.max_hp) or e.comp.values().any(func(v): return float(v) < 100.0) or int(e.ammo) < int(d.ammo_max) \
		or float(e.fuel) < float(d.fuel_max) * 0.95 or (not a.is_empty() and (int(a.m) < int(rule().pods.missiles) or int(a.era) < tiles_max(w, int(e.owner))))


## On its way to the hangar: another order ends that; at the doors it goes in.
static func _walk_in(w: SimWorld, st: Dictionary, e: Dictionary, a: Dictionary) -> void:
	var row = st.hangars.get(int(a.rp))
	if row == null or int(row.fid) != int(e.owner) or not (e.order.has("jugg") or e.order.has("jugg_rp") or e.order.type == "idle") \
			or not (e.get("cargo", []) as Array).is_empty():
		a.erase("rp")
		return
	if a.po != "" or a.w != "" or row.has("in"):
		return
	if Vector2(e.pos).distance_to(lane(row)) <= NEAR_IN:
		_store(w, int(a.rp), row, e, a)
	elif e.order.type == "idle" and (w.tick + int(e.id)) % RETRY == 0:
		_go_in(w, e, row)


static func _go_in(w: SimWorld, e: Dictionary, row: Dictionary) -> void:
	var at := lane(row)
	e.order = {"type": "move", "target": at, "jugg_rp": 1}
	if not SimWorld.Movement.order_path(w, e, at):
		e.order = {"type": "idle"}


static func _store(w: SimWorld, bid: int, row: Dictionary, e: Dictionary, a: Dictionary) -> void:
	SimWorld.Movement.stop_path(e)
	e.order = {"type": "idle"}
	e.target = -1
	for k in ["patrol", "guard"]:
		e.erase(k)
	for k in ["rp", "g", "bay", "ev", "lg"]:
		a.erase(k)
	e.pos = lane(row)
	w.entities.erase(int(e.id))
	SimWorld.Transport._invalidate(w)
	row["in"] = e
	row.dt = w.tick + int(yard().door_ticks)
	w.emit("JuggStored", {"id": int(e.id), "building_id": bid, "owner": int(e.owner)})


## A second of repair and rearming, out of the side's stock. It leaves when all that the stock allows is done.
static func _serve(w: SimWorld, b: Dictionary, row: Dictionary) -> void:
	var e: Dictionary = row["in"]
	var a: Dictionary = e[KEY]
	if not row.has("ok"):
		var why := SimWorld.Anvil13._stopped(w, b)
		if why != "":
			row.msg = why
			return
		if w.tick % T == int(b.id) % T and not _serve_second(w, e, a, row):
			row.ok = 1
		else:
			row.msg = String(row.get("need", ""))
			return
	if not _free_lane(w, row):
		row.msg = W_LANE
		return
	for k in ["in", "ok", "need"]:
		row.erase(k)
	row.dt = w.tick + int(yard().door_ticks)
	_back(w, e, lane(row))
	SimWorld.Movement.order_move(w, e, pad(row))
	w.emit("JuggRepaired", {"id": int(e.id), "building_id": int(b.id), "owner": int(e.owner)})


static func _serve_second(w: SimWorld, e: Dictionary, a: Dictionary, row: Dictionary) -> bool:
	var y := yard()
	var fid := int(e.owner)
	var d := Content.unit(UNIT)
	var busy := false
	row.erase("need")
	_fit(w, e, a)
	var part := minf(float(y.repair_hp_s), float(e.max_hp) - float(e.hp))
	if part > 0.0:
		var cost := {"salvage": ceili(part * float(Content.rules().repair.salvage_per_100hp) / 100.0)}
		busy = true
		if w.spend(fid, cost, "repair"):
			e.hp = snappedf(float(e.hp) + part, 1.0 / 1024.0)
		else:
			row.need = "Waiting: " + w.can_afford(fid, cost)
	if float(e.hp) >= float(e.max_hp):
		for k in e.comp:
			e.comp[k] = 100
	var fuel := SimWorld.Air._draw(w, fid, "fuel", mini(int(y.fuel_s), int(ceilf(float(d.fuel_max) - float(e.fuel)))))
	e.fuel = minf(float(d.fuel_max), float(e.fuel) + fuel)
	var ammo := SimWorld.Air._draw(w, fid, "ammo", mini(int(y.ammo_s), int(d.ammo_max) - int(e.ammo)))
	e.ammo = int(e.ammo) + ammo
	busy = busy or fuel > 0 or ammo > 0
	if int(a.m) < int(rule().pods.missiles) and w.spend(fid, {"ammo": int(y.missile_ammo)}, "air_service"):
		a.m = int(a.m) + 1
		busy = true
	if int(a.era) < tiles_max(w, fid):
		a.era = int(a.era) + 1
		busy = true
	a.ml = int(rule().launchers.rounds)
	a.sm = int(rule().smoke.charges)
	for k in ["lr", "sr"]:
		a.erase(k)
	return busy


# ================================================================ orders
static func _units(w: SimWorld, cmd: Dictionary) -> Array:
	var out := []
	for id in cmd.get("unit_ids", []):
		var e = w.entities.get(int(id))
		if e != null and e.def == UNIT and int(e.owner) == int(cmd.issuer):
			out.append(e)
	return out


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return Strike13.NOT_ON
	if not Strike13.ours(w, int(cmd.issuer)):
		return Strike13.NOT_OURS
	if YARD_ORDERS.has(String(cmd.type)):
		return _yard_reason(w, cmd)
	var list := _units(w, cmd)
	if list.is_empty():
		return R_UNIT
	var a: Dictionary = list[0].get(KEY, NONE)
	match String(cmd.type):
		"jugg_brace", "jugg_crouch", "jugg_hatch", "jugg_launchers", "jugg_pods":
			return ""
		"jugg_stomp":
			if list.any(func(e): return _can_stomp(w, e)):
				return ""
			if a.get("po", "") != "" or a.get("w", "") != "":
				return "Its legs are planted: let it stand up first."
			var left := int(a.get("st", 0)) - w.tick
			return "The legs recover: %d s." % ceili(float(left) / T) if left > 0 else "Its legs are too badly damaged to stomp."
		"jugg_smoke":
			return "" if list.any(func(e): return _can_smoke(e)) else "The smoke dischargers are empty or already firing."
		"jugg_repair":
			var b = _hangar_for(w, cmd)
			if b == null:
				return "Build a Juggernaut R&D Hangar first: only it repairs and rearms a Juggernaut."
			var why := "The Juggernaut is in good order."
			for e in list:
				if not (e.get("cargo", []) as Array).is_empty():
					why = "Let the soldiers out first."
				elif float(e.comp.mobility) <= 0.0 and Vector2(e.pos).distance_to(lane(row_of(w, b))) > NEAR_IN:
					why = "It cannot walk: have an Anvil Dropship set it down on the hangar's pad."
				elif needs(w, e):
					return ""
			return why
	return "Unknown Juggernaut order."


static func _can_stomp(w: SimWorld, e: Dictionary) -> bool:
	var a: Dictionary = e.get(KEY, NONE)
	return a.get("po", "") == "" and a.get("w", "") == "" and int(a.get("st", 0)) <= w.tick and float(e.comp.mobility) > 0.0


static func _can_smoke(e: Dictionary) -> bool:
	return e.has(KEY) and int(e[KEY].sm) > 0 and not e[KEY].has("sk")


static func _hangar_for(w: SimWorld, cmd: Dictionary):
	var b = w.entities.get(main_id(w, int(cmd.issuer)))
	return b if b != null and row_of(w, b) != null and int(cmd.get("building_id", b.id)) == int(b.id) else null


static func _yard_reason(w: SimWorld, cmd: Dictionary) -> String:
	var b = w.entities.get(int(cmd.get("building_id", -1)))
	if b == null or b.kind != "building" or b.def != HANGAR:
		return R_YARD
	var row = row_of(w, b)
	if not b.built or row == null:
		return "The building is still under construction."
	match String(cmd.type):
		"jugg_cancel":
			return "" if row.has("b") else "No Juggernaut is in assembly."
		"jugg_out":
			return "" if row.has("in") else "No Juggernaut is inside."
	return R_LIVE if bool(w.cfg.get("live_mode", false)) else build_reason(w, b, row)


## "" or why this hangar cannot start a Juggernaut.
static func build_reason(w: SimWorld, b: Dictionary, row: Dictionary) -> String:
	var fid := int(b.owner)
	if main_id(w, fid) != int(b.id):
		return W_SECOND
	if row.has("b"):
		return "A Juggernaut is already in assembly."
	var why := limit_reason(w)
	if why == "":
		why = SimWorld.Production.PData.production_reason(w, fid, UNIT)
	return why if why != "" else w.can_afford(fid, Content.production(UNIT).cost)


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if YARD_ORDERS.has(String(cmd.type)):
		_apply_yard(w, cmd)
		return
	var yes := bool(cmd.get("on", true))
	for e in _units(w, cmd):
		var a: Dictionary = _rec(w, e)
		match String(cmd.type):
			"jugg_brace", "jugg_crouch", "jugg_hatch":
				var pose: String = POSES[String(cmd.type)]
				a.erase("rp")
				if yes and a.w != pose or yes and a.has("cr") or yes and a.has("hc"):
					_want(w, e, a, pose)
				elif not yes and a.w == pose:
					_want(w, e, a, "")
			"jugg_stomp":
				if _can_stomp(w, e):
					var o: Dictionary = e.order.duplicate(true)
					var going: bool = bool(e.moving) or o.type == "attack"
					_want(w, e, a, "stomp")
					if going:
						a.nx = o   # goes on with what it was doing
			"jugg_smoke":
				if _can_smoke(e):
					fire_smoke(w, e)
			"jugg_launchers", "jugg_pods":
				var k := "lo" if cmd.type == "jugg_launchers" else "off"
				a.erase(k)
				if not yes:
					a[k] = 1
			"jugg_repair":
				var b: Dictionary = _hangar_for(w, cmd)
				var row: Dictionary = row_of(w, b)
				if needs(w, e) and (e.get("cargo", []) as Array).is_empty():
					a.rp = int(b.id)
					if Vector2(e.pos).distance_to(lane(row)) > NEAR_IN:
						_go_in(w, e, row)
					elif a.w != "":
						_want(w, e, a, "")
					else:
						_stand_still(w, e)


static func _apply_yard(w: SimWorld, cmd: Dictionary) -> void:
	var b: Dictionary = w.entities[int(cmd.building_id)]
	var row: Dictionary = row_of(w, b)
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"jugg_out":
			row.ok = 1
		"jugg_cancel":
			w.credit(fid, row.b.paid, "cancel_unit")
			row.erase("b")
			w.emit("ProductionCancelled", {"building_id": int(b.id), "item": UNIT, "owner": fid})
		"jugg_build":
			var p := Content.production(UNIT)
			if w.spend(fid, p.cost, "queue:" + UNIT):
				var n := int(p.train_time) * T
				var paid := {}
				for r in p.cost:
					paid[r] = int(p.cost[r])
				row.b = {"left": n, "total": n, "paid": paid}
				w.emit("ProductionQueued", {"building_id": int(b.id), "item": UNIT, "owner": fid})


# ---------------------------------------------------------------- the pad and the Anvil
## Is b the side's own finished hangar? (Anvil13: a place to set a Juggernaut down)
static func is_pad(w: SimWorld, b) -> bool:
	return b != null and b.def == HANGAR and row_of(w, b) != null


static func pad_reason(w: SimWorld, b: Dictionary, e: Dictionary, u: Dictionary) -> String:
	if u.def != UNIT:
		return "Only a Juggernaut goes on the hangar's pad."
	return SimWorld.Anvil13.drop_reason(w, e, u, pad(row_of(w, b)), true)


# ================================================================ for the screen (reads only)
const TEXT := {"brace": ["Bracing", "Braced"], "crouch": ["Crouching", "Crouched"], "hatch": ["Lowering the stair", "Hatch open"], "stomp": ["Stomping", "Stomping"]}


static func unit_text(e: Dictionary) -> String:
	var a: Dictionary = e.get(KEY, NONE)
	if a.is_empty():
		return ""
	if a.po != "":
		return "Standing up" if a.po != a.w and a.po != "stomp" else TEXT[a.po][1 if settled(e) != "" else 0]
	if a.has("rp"):
		return "Walking to the R&D Hangar"
	return "Walking" if bool(e.moving) else "Standing"


## Everything the unit card needs; tiles / launchers / pods / smoke as [now, most], refresh and stomp in seconds.
static func unit_info(w: SimWorld, e: Dictionary) -> Dictionary:
	var a: Dictionary = e.get(KEY, NONE)
	if a.is_empty():
		return {}
	var r := rule()
	return {"text": unit_text(e), "tier": tier(w, int(e.owner)), "brace": a.w == "brace", "crouch": a.w == "crouch", "hatch": a.w == "hatch",
		"tiles": [int(a.era), tiles_max(w, int(e.owner))], "launchers": [int(a.ml), int(r.launchers.rounds)], "refresh": ceili(float(a.get("lr", 0)) / T),
		"launchers_on": not a.has("lo"), "pods": [int(a.m), int(r.pods.missiles)], "pods_on": not a.has("off"), "smoke": [int(a.sm), int(r.smoke.charges)],
		"stomp": maxi(0, ceili(float(int(a.get("st", 0)) - w.tick) / T)), "seats": [(e.get("cargo", []) as Array).size(), int(Content.unit(UNIT).cargo_slots)]}


## Everything the hangar card needs: {state, text, tier, progress 0..1 of the assembly or -1, inside id or -1, inside_hp, build "" or why not, cost}.
static func hangar_info(w: SimWorld, b: Dictionary) -> Dictionary:
	var row = row_of(w, b)
	if row == null:
		return {}
	var st := _state(w, b, row)
	var u = row.get("in")
	return {"state": st, "text": String(row.get("msg", "")), "tier": tier(w, int(b.owner)), "progress": 1.0 - float(row.b.left) / float(row.b.total) if row.has("b") else -1.0,
		"inside": -1 if u == null else int(u.id), "inside_hp": 0.0 if u == null else float(u.hp) / float(u.max_hp),
		"build": build_reason(w, b, row), "cost": Content.production(UNIT).cost}


## What the building shows: idle, research, asm1 to asm3, doors, repair.
static func _state(w: SimWorld, b: Dictionary, row: Dictionary) -> String:
	if int(row.dt) > w.tick:
		return "doors"
	if row.has("in"):
		return "repair"
	if row.has("b"):
		return "asm%d" % clampi(1 + int(3.0 * (1.0 - float(row.b.left) / float(row.b.total))), 1, 3)
	var r: Dictionary = w.factions[int(b.owner)].research
	return "research" if TIERS.has(String(r.active)) and int(r.facility) == int(b.id) else "idle"


## Drawing state for strike13_snap: b[id] = {st, tier, info}, u[id] = {jugg, po, p, ...} (strike13_view.jugg_frame).
static func art_rows(w: SimWorld, bo: Dictionary, uo: Dictionary) -> void:
	var st = w.sys_state.get(KEY)
	if st == null:
		return
	for bid in st.hangars:
		var b = w.entities.get(bid)
		if b != null:
			bo[bid] = {"st": _state(w, b, st.hangars[bid]), "tier": clampi(tier(w, int(b.owner)), 1, 3), "info": hangar_info(w, b)}
	var night := SimWorld.Anvil13._night(w)
	for id in st.ids:
		var e = w.entities.get(id)
		if e == null or not e.has(KEY):
			continue
		var a: Dictionary = e[KEY]
		var x := {"jugg": tier(w, int(e.owner)), "po": String(a.po), "p": 0.0, "smoke": a.has("sk"), "night": night, "info": unit_info(w, e)}
		if a.po != "":
			x.p = float(a.k) / float(rule().pose_ticks[a.po])
		if a.has("ev") and int(a.ev[2]) > w.tick:
			x.ev = [String(a.ev[0]), float(w.tick - int(a.ev[1])) / float(int(a.ev[2]) - int(a.ev[1]))]
		elif a.has("lr") and int(a.lr) < T:
			x.ev = ["mlr", 1.0 - float(a.lr) / T]
		if a.has("bay"):
			x.bay = [String(a.bay.ph), 1.0 - float(a.bay.t) / maxf(1.0, float(rule().pods.move_ticks))]
		uo[id] = x
