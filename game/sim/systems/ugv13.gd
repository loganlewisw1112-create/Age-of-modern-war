extends RefCounted
## G13 slice 8 UGV-01 to UGV-03: the UGV Works with its fleet queue, the nine tracked drones, their control link and swarm.
## Spec: docs/g13/ugv/UGV_FLEET_SPEC.md; numbers: content13/strike/ugv13.json (PROVISIONAL). Off unless the match has strike13.
##
## Works (a_ugv_works, 8 x 5, levels 1 to 3): own lines, not Production's queue (the def has no `produces`). A free line takes the
## hand queue first (paid when queued), then a rebuild: the drone furthest below its target count, paid when its line starts.
## Short of credits, population or power it waits and says why (building.status, event ProductionBlocked). A finished drone rolls
## out of the door on the +x end (line 1 the upper door, line 2 the lower) and drives to the rally point.
## Drones: ordinary vehicles with the record e.ugv13 (below). Second weapons (def ugv.weapon_aux) fire here, on their own cooldown.
## Breakers brace with the G4b set-up (def setup_ticks): the missile fires only braced, the 30 mm gun always.
## Link: every LINK_EVERY ticks each drone looks for a source of its side in range (rules link.sources, relay nodes), 40 % shorter
## when a building or forest stands in the line. Jammed (G3b ew_radius or a G6 jammer field) a drone rolls once per window for a dropout; the
## roll is a hash of match seed, drone id and window number, never the world random stream, so replays and saves agree.
## Out of link: it finishes a move, starts no fight (order type "ugv_auto": Combat only returns fire), aims at x0.6 and after ten
## seconds drives home, unless told to hold. Linked drones of one role within 5 tiles gain accuracy and sight.
##
## Commands: Works (building_id): ugv_queue {item}, ugv_cancel {index | line}, ugv_target {item, count}, ugv_level {}, ugv_cancel_level {},
##   ugv_pause {on}; rally with set_rally. Bay (building_id): ugv_sortie {role?}, ugv_deploy {exit_id, role?}, ugv_bay_auto {on}, ugv_bay_intake {on},
##   ugv_level, ugv_cancel_level. Drones (unit_ids): ugv_home {}, ugv_hold {on}, ugv_brace {on}, ugv_store {building_id?}, ugv_silent {}, ugv_fiber {on},
##   ugv_loiter {target_id | target}; and every ordinary order.
## State (saved): w.sys_state.ugv13 = {ver, ids: drones ascending, sw: drones with a swarm bonus,
##   works: {bid: {fid, lvl, q: [{item, paid}], ln: [{} or {item, left, total, paid, auto}], tgt: {item: n}, off?, up?: {to, left, total, paid}, wait?}},
##   nodes: [{fid, pos, until}]}
## e.ugv13 = {home: Works id or -1, ln: in range of a source, du?: dropout until tick, lt?: tick the link was lost, hs?: it held when
##   it was lost, hold?: told to stand fast without a link, hr?: next try to drive home, ac?: second weapon cooldown ticks,
##   sw?: swarm mates counted, sh?: a mate has the same target, ac2?: third weapon cooldown, af?: tick of the last extra shot, bay?: the Bay it
##   drives into (bt: next try, ar: sent there by itself), rb?: ramp burst until; the research keys are listed in ugv_tech13.gd}
## Events: UgvRolledOut {id, building_id, line, owner}, UgvLinkLost {id, owner, why: "range" | "jam"}, UgvLinkBack {id, owner},
##   UgvHoming {id, owner}, UgvWorksLevel {building_id, level, owner}, ProductionQueued / Completed / Cancelled / Blocked.
## The UGV Bay (UGV-04) is ugv_bay13.gd (rows in this state: bays, tun), the research (UGV-05) ugv_tech13.gd (loiter); both are called from here.
## art_rows gives composite13.gd its picture state, snapshot the HUD's.
## Calls the other systems through SimWorld (G6Hooks preloads this file: a preload back would be a cycle).

const Strike13 = preload("res://sim/systems/strike13.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")
const HotState = preload("res://sim/hot_state.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")
const Bay13 = preload("res://sim/systems/ugv_bay13.gd")
const Tech13 = preload("res://sim/systems/ugv_tech13.gd")

const KEY := "ugv13"
const WORKS := "a_ugv_works"
const ROLES := ["picket", "skyward", "breaker"]
const LINK_EVERY := 10       # ticks between two looks at link and swarm
const LINK_PHASE := 3
const AUTO := "ugv_auto"     # order type of a drone standing without a link
const RETRY := 100           # ticks before a drone that found no way home tries again
const AT_HOME := 5.0         # tiles from its home point that count as home
const AUX_SCAN := 4          # second weapon: ticks between two looks for a target
const RETURN_FIRE := 60      # Combat.RETURN_FIRE_TICKS
const LAUNCH_LOOK := 12      # ticks the ramp launch picture runs
const AUX_LOOK := 6          # ticks a shot of the second weapon shows

const W_POP := "Paused: population cap reached."
const W_POWER := "Paused: low power."
const W_BLACKOUT := "Paused: blackout."
const W_OFF := "Paused by order."
const W_SAB := "Sabotaged: repairs under way"

static var _aux := {}        # drone def -> stats of its second weapon ({} = none); content is read-only
static var _low := {}        # building def -> true: too low to cut a link (walls, wire, sandbags)


# ================================================================ data
static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func setup(w: SimWorld) -> void:
	w.sys_state[KEY] = {"ver": 1, "ids": [], "sw": 0, "works": {}, "nodes": []}


static func link_rule() -> Dictionary:
	return Strike13.rule("link")


static func swarm_rule() -> Dictionary:
	return Strike13.rule("swarm")


static func is_drone(def_id) -> bool:
	return Strike13.table("units").has(def_id) and Strike13.table("units")[def_id].has("ugv")


static func ugv(def_id: String) -> Dictionary:
	return Strike13.def("units", def_id).get("ugv", {})


static func works_def() -> Dictionary:
	return Strike13.def("buildings", WORKS)


## The nine drones the Works can build, in menu order.
static func items() -> Array:
	return works_def().ugv_items


static func lines_at(lvl: int) -> int:
	return int(works_def().lines[lvl - 1])


static func build_ticks(item: String, lvl: int) -> int:
	return maxi(1, ceili(float(Content.production(item).train_time) * SimWorld.TICK_RATE / float(works_def().line_speed[lvl - 1]) - 0.0001))


## Level of a Works or Bay (1 before its row exists).
static func level_of(w: SimWorld, b: Dictionary) -> int:
	var st: Dictionary = w.sys_state.get(KEY, {})
	return int(st.get("works", {}).get(int(b.id), st.get("bays", {}).get(int(b.id), {})).get("lvl", 1))


## Accuracy factor without a link (the autonomy kit raises it).
static func auto_acc(w: SimWorld, e: Dictionary) -> float:
	return Tech13.auto_accuracy(w, e, float(link_rule().auto.accuracy_mult))


## Most swarm mates that count (Swarm AI raises it).
static func swarm_cap(w: SimWorld, fid: int) -> int:
	return int(Tech13.global_fx(w, fid).get("cap", swarm_rule().cap))


## Ticks a Breaker needs to brace (Quick brace halves it).
static func brace_ticks(w: SimWorld, e: Dictionary) -> int:
	var n := int(Content.unit(String(e.def)).get("setup_ticks", 0))
	return ceili(n * float(Tech13.fx(w, e).get("brace", 1.0))) if n > 0 else 0


## Cost of level `to` of the Works (or the Bay) for side fid; the timber part only while the side uses timber.
static func level_cost(w: SimWorld, fid: int, to: int, def := WORKS) -> Dictionary:
	var c: Dictionary = (Strike13.def("buildings", def).levels[str(to)].cost as Dictionary).duplicate()
	if not SimWorld.Timber12.uses_timber(w, fid):
		c.erase("timber")
	return c


# ================================================================ hooks read by other systems (G6Hooks, Fog)
## Shooter accuracy: the stabilized mount, and without a link x0.6, else the swarm bonus. 1.0 for every unit that is not a drone.
static func acc_mult(w: SimWorld, e: Dictionary) -> float:
	var u = e.get(KEY)
	if u == null:
		return 1.0
	var m := float(Tech13.fx(w, e).get("accuracy", 1.0))
	if u.has("lt"):
		return m * auto_acc(w, e)
	return m * (1.0 + float(swarm_rule().accuracy) * int(u.get("sw", 0)) + (float(Tech13.global_fx(w, int(e.owner)).get("shared_accuracy", 0.0)) if u.has("sh") else 0.0))


## Extra sight tiles from the swarm.
static func sight_bonus(_w: SimWorld, e: Dictionary) -> float:
	var u = e.get(KEY)
	return 0.0 if u == null or u.has("lt") else float(swarm_rule().sight) * int(u.get("sw", 0))


## Any drone with a swarm bonus now (the G6 SIGHT bit and Fog's full sight hook).
static func swarms(w: SimWorld) -> bool:
	return w.sys_state.has(KEY) and int(w.sys_state[KEY].sw) > 0


## What the view and the HUD need each frame, copied (RenderSnap): {link: {drone id: 0 linked, 1 no link, 2 no link and driving home},
## works: {bid: {lvl, up: 0..1 or -1, ln: [[item, 0..1]], why}}, bays: {bid: {lvl, up, ground: slots used, deck: drones, n: drones}},
## nodes: [[pos, fid]], loiter: [[from, to, 0..1]]}.
static func snapshot(w: SimWorld) -> Dictionary:
	var st: Dictionary = w.sys_state[KEY]
	var link := {}
	for id in st.ids:
		var e = w.entities.get(id)
		if e != null and e.has(KEY):
			link[id] = 0 if not e[KEY].has("lt") else (2 if e.order.has("ugv_home") else 1)
	var works := {}
	for bid in st.works:
		var row: Dictionary = st.works[bid]
		var ln := []
		for l in row.ln:
			ln.append([] if l.is_empty() else [String(l.item), 1.0 - float(l.left) / float(l.total)])
		var b = w.entities.get(bid)
		works[bid] = {"lvl": int(row.lvl), "ln": ln, "why": String(b.status) if b != null else "",
			"up": 1.0 - float(row.up.left) / float(row.up.total) if row.has("up") else -1.0}
	var bays := {}
	for bid in st.get("bays", {}):
		var row: Dictionary = st.bays[bid]
		bays[bid] = {"lvl": int(row.lvl), "ground": Bay13.used(row.g), "deck": row.d.size(), "n": Bay13.inside(row).size(),
			"up": 1.0 - float(row.up.left) / float(row.up.total) if row.has("up") else -1.0}
	return {"link": link, "works": works, "bays": bays, "nodes": st.nodes.map(func(n): return [n.pos, int(n.fid)]),
		"loiter": st.get("loiter", []).map(func(m): return [m.from, m.at, 1.0 - float(m.left) / float(m.total)])}


## Picture state for composite13.gd (Strike13Snap): b[id] = {lvl, up, lines | st, k}, u[id] = {st, k, w3, a3}.
static func art_rows(w: SimWorld, b: Dictionary, u: Dictionary) -> void:
	var st: Dictionary = w.sys_state.get(KEY, {})
	for bid in st.get("works", {}):
		var row: Dictionary = st.works[bid]
		var x := {"lvl": int(row.lvl)}
		if row.has("up"):
			x.up = 1.0 - float(row.up.left) / float(row.up.total)
		var lines := []
		for i in row.ln.size():
			if not row.ln[i].is_empty():
				lines.append([i + 1, String(ugv(String(row.ln[i].item)).role), 1.0 - float(row.ln[i].left) / float(row.ln[i].total)])
		if not lines.is_empty():
			x.lines = lines
		b[bid] = x
	for bid in st.get("bays", {}):
		b[bid] = Bay13.art_row(w, st.bays[bid])
	for id in st.get("ids", []):
		var e = w.entities.get(id)
		if e != null and e.has(KEY):
			var x := _art_unit(w, e)
			if not x.is_empty():
				u[id] = x


## For presentation/view/ugv13_fx.gd: relay nodes [[position, faction]] and munitions on their way [[from, to, 0..1, seconds under way]].
static func fx_rows(w: SimWorld) -> Dictionary:
	var st: Dictionary = w.sys_state.get(KEY, {})
	var out := {}
	if not st.get("nodes", []).is_empty():
		out.nodes = st.nodes.map(func(n): return [n.pos, int(n.fid)])
	if not st.get("loiter", []).is_empty():
		out.loiter = st.loiter.map(func(m): return [m.from, m.at, 1.0 - float(m.left) / float(m.total), float(int(m.total) - int(m.left)) / SimWorld.TICK_RATE])
	return out


static func _art_unit(w: SimWorld, e: Dictionary) -> Dictionary:
	var g: Dictionary = e[KEY]
	var f := Tech13.fx(w, e)
	var x := {}
	if f.has("aux") or f.has("loiter"):
		x.w3 = true
	if f.has("aps_s"):
		x.a3 = true
	var burst := int(g.get("rb", 0)) - w.tick
	var run := int(Bay13.bdef().abilities.ramp_launch.duration_s) * SimWorld.TICK_RATE
	if burst > run - LAUNCH_LOOK:
		x.st = "launch"
		x.k = clampf(float(run - burst) / LAUNCH_LOOK, 0.0, 0.999)
	elif int(e.get("setup_left", 0)) > 0:
		x.st = "brace"
		x.k = clampf(1.0 - float(e.setup_left) / float(maxi(1, brace_ticks(w, e))), 0.0, 0.999)
	elif w.tick - int(g.get("af", -1000)) < AUX_LOOK:
		x.st = "fire_aux"
	elif g.has("lt") and int(e.get("firing", 0)) <= 0:
		x.st = "jam"
	return x


# ================================================================ tick
## Start of the tick, after this tick's orders and before every system: links, what drones without one may do, the Works.
static func begin(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	if w.tick % LINK_EVERY == LINK_PHASE:
		_look(w, st)
	for id in st.ids:
		var e = w.entities.get(id)
		if e != null:
			_link_step(w, e)
	Tech13.loiter_step(w, st)
	if bool(w.cfg.get("live_mode", false)):
		return   # editor Live mode: combat only, as Production
	Bay13.step(w, st)
	for bid in _sorted(st.works):
		var b = w.entities.get(bid)
		if b == null:
			mark_ruin(w, WORKS, st.works[bid].get("at", Vector2.ZERO), int(st.works[bid].lvl))
			st.works.erase(bid)
		else:
			_works_step(w, st, b, st.works[bid])


## Right after Combat (its unit grid is fresh): the second weapons.
static func tick(w: SimWorld) -> void:
	var st = w.sys_state.get(KEY)
	if st == null:
		return
	for id in st.ids:
		var e = w.entities.get(id)
		if e != null and e.has(KEY):
			_aux_step(w, e)


## The ruin of a building of level `lvl` shows that level (composite13.gd reads wreck.level).
static func mark_ruin(w: SimWorld, def: String, at: Vector2, lvl: int) -> void:
	for x in SimIndex.of(w, "wreck"):
		if x.def == def and lvl > 1 and Vector2(x.pos) == at:
			x.level = lvl


static func _sorted(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k


# ================================================================ link, swarm
static func _look(w: SimWorld, st: Dictionary) -> void:
	var src := {}      # side -> [[position, radius, its own tiles]]
	var tall := {}     # cell -> true: a building that cuts a link
	var works := []
	var radii: Dictionary = link_rule().sources
	st.nodes = st.nodes.filter(func(n): return int(n.until) > w.tick)
	for b in SimIndex.of(w, "building"):
		if not SimIndex.alive(w, b):
			continue
		var fid := int(b.owner)
		if b.def == WORKS and b.built and Strike13.ours(w, fid):
			works.append(b)
			_row(w, b)
		if b.def == Bay13.BAY and b.built and Strike13.ours(w, fid):
			Bay13.adopt(w, st, b)
		if radii.has(b.def) and b.built and Strike13.ours(w, fid):
			_add_source(src, fid, b.pos, _source_radius(st, b, radii[b.def]), Foot13.rect(b))
	var ids := []
	for e in SimIndex.of(w, "unit"):
		if not SimIndex.alive(w, e):
			continue
		if is_drone(e.def):
			ids.append(int(e.id))
		elif radii.has(e.def) and Strike13.ours(w, int(e.owner)):
			_add_source(src, int(e.owner), e.pos, float(radii[e.def][0]), Rect2i(w.cell_of(e.pos), Vector2i.ONE))
	st.ids = ids
	st.sw = 0
	_rehome_held(w, works)
	if ids.is_empty():
		return
	for n in st.nodes:
		_add_source(src, int(n.fid), n.pos, float(link_rule().relay_node), Rect2i(w.cell_of(n.pos), Vector2i.ONE))
	for b in SimIndex.of(w, "building"):
		if SimIndex.alive(w, b) and not _is_low(b.def):
			for c in Foot13.tiles(b):
				tall[c] = true
	var jamable := ids + SimWorld.Airdef.sub_list(w, "drone")
	for id in ids:
		var e: Dictionary = w.entities[id]
		var u := _rec(w, e)
		if int(u.home) >= 0 and not _home_ok(w, e, int(u.home)) or int(u.home) < 0:
			u.home = _nearest(works, e)
		u.ln = Strike13.ours(w, int(e.owner)) and (Tech13.cable(w, e, u) if u.has("fb") else in_link(w, e.pos, src.get(int(e.owner), []), tall))
		Tech13.look(w, e)
		if ugv(e.def).has("ew_pod"):
			_ew_pod(w, e, jamable, float(ugv(e.def).ew_pod))
	Tech13.mesh(w, ids, tall)
	_swarm(w, st, ids)


## Drones away from the map whose Works is gone belong to the nearest other one, as those on the map do: its fleet targets count them.
static func _rehome_held(w: SimWorld, works: Array) -> void:
	var sides := {}
	for b in works:
		sides[int(b.owner)] = true
	for fid in _sorted(sides):
		for e in held(w, fid):
			if not _home_ok(w, e, int(_rec(w, e).home)):
				e[KEY].home = _nearest(works, e)


static func _add_source(src: Dictionary, fid: int, pos: Vector2, r: float, own: Rect2i) -> void:
	if not src.has(fid):
		src[fid] = []
	src[fid].append([pos, r, own])


## Radius of a source building at its level (state works, bays).
static func _source_radius(st: Dictionary, b: Dictionary, by_level: Array) -> float:
	var row: Dictionary = st.works.get(int(b.id), st.get("bays", {}).get(int(b.id), {}))
	return float(by_level[clampi(int(row.get("lvl", 1)), 1, by_level.size()) - 1])


## True when `p` is in range of one of the sources; a building or forest in the line shortens the range (rules blocked_mult).
static func in_link(w: SimWorld, p: Vector2, sources: Array, tall: Dictionary) -> bool:
	var cut := float(link_rule().blocked_mult)
	for s in sources:
		var d := p.distance_to(s[0])
		if d <= float(s[1]) * cut or (d <= float(s[1]) and not _blocked(w, p, s, tall)):
			return true
	return false


static func _blocked(w: SimWorld, a: Vector2, s: Array, tall: Dictionary) -> bool:
	var to: Vector2 = s[0]
	var own: Rect2i = s[2]
	var n := maxi(1, ceili(a.distance_to(to) * 2.0))
	var last := Vector2i(-1, -1)
	for i in n:
		var c := w.cell_of(a.lerp(to, float(i) / n))
		if c == last:
			continue
		last = c
		if own.has_point(c):
			return false   # reached the source's own building
		if w.terrain_at(c) == Terrain.FOREST or (i > 0 and tall.has(c)):
			return true
	return false


static func _is_low(def_id: String) -> bool:
	if not _low.has(def_id):
		var d := Content.building(def_id)
		_low[def_id] = d.has("wall") or d.has("gate") or d.has("line") or d.has("passable_for") or d.has("field_buildable")
	return _low[def_id]


## A relay node (the breadcrumb the Bay's tunnel deploy drops, UGV-04): a link source of radius rules.relay_node until `ticks` from now.
static func add_node(w: SimWorld, fid: int, pos: Vector2, ticks: int) -> void:
	w.sys_state[KEY].nodes.append({"fid": fid, "pos": pos, "until": w.tick + ticks})


## The light Skyward's EW pod: enemy drones within `r` tiles are jammed, as by an EW truck.
static func _ew_pod(w: SimWorld, e: Dictionary, jamable: Array, r: float) -> void:
	for id in jamable:
		var t = w.entities.get(int(id))
		if t != null and w.is_enemy(int(e.owner), int(t.owner)) and Vector2(t.pos).distance_to(e.pos) <= r:
			t.jammed_until = maxi(int(t.get("jammed_until", -1)), w.tick + SimWorld.Progression.Status.JAM_TICKS)


## Linked drones of one role and side within rules.swarm.radius: the bonus count. Targets need no code: Combat already lets every
## unit fire at whatever its side sees within its own weapon range, and the swarm's extra sight makes that more.
static func _swarm(w: SimWorld, st: Dictionary, ids: Array) -> void:
	var r := float(swarm_rule().radius)
	var cells := {}
	var keys := {}
	for id in ids:
		var e: Dictionary = w.entities[id]
		var u: Dictionary = e[KEY]
		u.erase("sw")
		u.erase("sh")
		if not linked(w, u):
			continue
		var k := Vector3i(floori(e.pos.x / r), floori(e.pos.y / r), int(e.owner) * ROLES.size() + ROLES.find(ugv(e.def).role))
		keys[id] = k
		if not cells.has(k):
			cells[k] = []
		cells[k].append(e)
	for id in keys:
		var e: Dictionary = w.entities[id]
		var k: Vector3i = keys[id]
		var n := 0
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				for m in cells.get(k + Vector3i(dx, dy, 0), []):
					if int(m.id) != id and Vector2(m.pos).distance_to(e.pos) <= r:
						n += 1
						if int(e.target) >= 0 and int(m.target) == int(e.target):
							e[KEY].sh = 1   # Swarm AI: one target for two or more
		if n > 0:
			e[KEY].sw = mini(n, swarm_cap(w, int(e.owner)))
			st.sw = int(st.sw) + 1


static func linked(w: SimWorld, u: Dictionary) -> bool:
	return bool(u.ln) and int(u.get("du", 0)) <= w.tick


## Deterministic dropout roll: 0..n-1 from match seed, drone, window and a salt. Integer mixing (no world random stream).
static func roll(w: SimWorld, id: int, window: int, salt: int, n: int) -> int:
	var h := (w.seed_value * 73856093) ^ (id * 19349663) ^ (window * 83492791) ^ (salt * 2654435)
	h = ((h ^ ((h >> 16) & 0xffff)) * 0x45d9f3b) & 0x7fffffff
	h = ((h ^ (h >> 15)) * 0x45d9f3b) & 0x7fffffff
	return ((h ^ (h >> 16)) & 0x7fffffff) % n


static func jammed(w: SimWorld, e: Dictionary) -> bool:
	return SimWorld.Progression.Status.is_jammed(w, e) or SimWorld.Counterdrone.jammer_at(w, e.pos, int(e.owner)) != null


static func _jam_window(w: SimWorld, e: Dictionary, u: Dictionary) -> void:
	var j: Dictionary = link_rule().jam
	if u.has("fb"):
		return   # on the cable
	var t := w.tick + int(e.id) * 7   # each drone has its own window start, so a group does not drop out as one
	if t % int(j.window_ticks) != 0 or not jammed(w, e):
		return
	var win := t / int(j.window_ticks)
	if roll(w, int(e.id), win, 1, 100) < int(j.chance_pct):
		var spread := int(j.drop_max_ticks) - int(j.drop_min_ticks) + 1
		u.du = maxi(int(u.get("du", 0)), w.tick + int(j.drop_min_ticks) + roll(w, int(e.id), win, 2, spread))


static func _rec(w: SimWorld, e: Dictionary) -> Dictionary:
	if not e.has(KEY):
		e[KEY] = {"home": -1, "ln": true}
	return e[KEY]


static func _link_step(w: SimWorld, e: Dictionary) -> void:
	if not e.has(KEY):
		return   # spawned this moment: the next look adopts it
	var u: Dictionary = e[KEY]
	Bay13.drone_step(w, w.sys_state[KEY], e)
	if not w.entities.has(int(e.id)):
		return   # drove into the Bay
	if int(e.get("setup_left", 0)) > 0 and int(e.setup_left) > brace_ticks(w, e):
		e.setup_left = brace_ticks(w, e)   # braced by itself (G4bMech counts from the hull's own number)
	_jam_window(w, e, u)
	if u.has("du") and int(u.du) <= w.tick:
		u.erase("du")
	if not linked(w, u):
		if not u.has("lt"):
			u.lt = w.tick
			w.emit("UgvLinkLost", {"id": int(e.id), "owner": int(e.owner), "why": "jam" if bool(u.ln) else "range"})
		_autonomous(w, e, u)
	elif u.has("lt"):
		if e.order.type == AUTO:
			e.order = {"type": "hold" if u.has("hs") else "idle"}
		for k in ["lt", "hs", "hr"]:
			u.erase(k)
		w.emit("UgvLinkBack", {"id": int(e.id), "owner": int(e.owner)})


# ================================================================ without a link
static func _autonomous(w: SimWorld, e: Dictionary, u: Dictionary) -> void:
	match String(e.order.type):
		"move", AUTO:
			pass
		"attack_move":
			SimWorld.Movement.order_move(w, e, e.order.target)   # finishes the way, starts no fight on it
			HotState.set_target(w, int(e.id), -1)
		"load":
			pass   # driving into a carrier is a move
		_:
			if e.order.type == "hold":
				u.hs = 1
			SimWorld.Movement.stop_path(e)
			e.order = {"type": AUTO}
			HotState.set_target(w, int(e.id), -1)
	if e.order.type != AUTO:
		return
	if _recently_hit(w, e) and brace_ticks(w, e) > 0 and not bool(e.get("deployed", false)) and int(e.get("setup_left", 0)) <= 0:
		_brace(w, e)   # returns fire: the missile needs a braced hull
	if u.has("hs") or u.has("hold") or u.has("bay") or follows(w, e) or w.tick - int(u.lt) < int(link_rule().auto.home_after_ticks) or w.tick < int(u.get("hr", 0)):
		return
	var goal = home_point(w, e)
	if goal != null and Vector2(e.pos).distance_to(goal) > AT_HOME and drive_home(w, e, goal):
		w.emit("UgvHoming", {"id": int(e.id), "owner": int(e.owner)})
	else:
		u.hr = w.tick + RETRY


## Autonomy kit: a drone on Guard goes on following without a link (Orders._guard_step).
static func follows(w: SimWorld, e: Dictionary) -> bool:
	return e.has("guard") and Tech13.fx(w, e).has("follow")


static func _recently_hit(w: SimWorld, e: Dictionary) -> bool:
	return w.tick - int(e.get("last_hit_tick", -100000)) <= RETURN_FIRE


static func drive_home(w: SimWorld, e: Dictionary, goal: Vector2) -> bool:
	HotState.set_target(w, int(e.id), -1)
	SimWorld.Movement.order_move(w, e, goal)
	if e.order.type != "move":
		return false
	e.order.ugv_home = 1
	return true


static func _home_ok(w: SimWorld, e: Dictionary, bid: int) -> bool:
	var b = w.entities.get(bid)
	return b != null and b.def == WORKS and bool(b.built) and int(b.owner) == int(e.owner)


static func _nearest(list: Array, e: Dictionary) -> int:
	var best := -1
	var best_d := INF
	for b in list:
		var d := Vector2(b.pos).distance_squared_to(e.pos)
		if int(b.owner) == int(e.owner) and d < best_d:
			best_d = d
			best = int(b.id)
	return best


## Where a drone goes home to: the yard before its Works' doors, else the nearest other link building or headquarters; null: nowhere.
static func home_point(w: SimWorld, e: Dictionary):
	var u: Dictionary = _rec(w, e)
	if not _home_ok(w, e, int(u.home)):
		u.home = _nearest(w.buildings_of(int(e.owner), WORKS).filter(func(b): return b.built), e)
	var spread := Vector2(int(e.id) % 4, (int(e.id) / 4) % 5 - 2)
	if _home_ok(w, e, int(u.home)):
		return door_at(w, w.entities[int(u.home)], 0) + Vector2(2.0, 1.0) + spread
	var other := []
	for b in w.buildings_of(int(e.owner)):
		if b.built and (link_rule().sources.has(b.def) or bool(Content.building(b.def).get("is_hq", false))):
			other.append(b)
	var bid := _nearest(other, e)
	if bid < 0:
		return null
	var h: Dictionary = w.entities[bid]
	return Vector2(h.cell) + Vector2(0.5, float(Foot13.of(h).y) + 1.5) + spread


# ================================================================ weapons
## The extra weapons of a drone: the hull's second gun and what its side's tier 3 weapon project adds, in that order.
static func aux_list(w: SimWorld, e: Dictionary) -> Array:
	var t := Tech13.tech(w, int(e.owner))
	var known = t.guns.get(e.def) if t.has("guns") else null
	if known != null:
		return known
	var out := []
	for wid in [String(ugv(e.def).get("weapon_aux", "")), String(Tech13.fx(w, e).get("aux", ""))]:
		if wid != "" and not out.has(wid):
			out.append(wid)
	if t.has("guns"):
		t.guns[e.def] = out
	return out


## Stats of extra weapon `wid` (default: the hull's own) for Combat._fire ({} = none): the hull's stats with the other gun, never braced, one
## shot a time.
static func aux_stats(e: Dictionary, wid := "") -> Dictionary:
	if wid == "":
		wid = String(ugv(e.def).get("weapon_aux", ""))
	var key := String(e.def) + "/" + wid
	if _aux.has(key):
		return _aux[key]
	var s := {}
	if wid != "":
		var wd := Content.weapon(wid)
		s = SimWorld.Combat.stats(e).duplicate()
		for k in ["range", "cooldown", "accuracy", "damage"]:
			s[k] = float(wd[k])
		s.merge({"weapon": wid, "cls": String(wd["class"]), "setup": 0, "salvo": 1, "splash": float(wd.get("splash", 0)), "guided": false, "indirect": false,
			"min_range": 0.0, "air_only": bool(wd.get("air_only", false)), "aa": bool(wd.get("anti_air_low", false)), "aa_low": bool(wd.get("anti_air_low", false)),
			"aa_high": false, "anti_drone": bool(wd.get("anti_drone", false)), "inf13": float(wd.get("infantry_mult", 1.0)), "free13": bool(wd.get("no_ammo", false))}, true)
	_aux[key] = s
	return s


static func _aux_step(w: SimWorld, e: Dictionary) -> void:
	var list := aux_list(w, e)
	for i in list.size():
		if w.entities.has(int(e.id)):
			_aux_gun(w, e, aux_stats(e, list[i]), "ac" if i == 0 else "ac2")


## One extra gun; k = its cooldown key in e.ugv13.
static func _aux_gun(w: SimWorld, e: Dictionary, s: Dictionary, k: String) -> void:
	var u: Dictionary = e[KEY]
	var cd := int(u.get(k, 0)) - 1
	if cd > 0:
		u[k] = cd
		return
	u.erase(k)
	var t = _aux_target(w, e, u, s)
	if t == null:
		return
	if float(s.inf13) != 1.0 and SimWorld.Combat.stats(t).armor == "infantry":
		s = s.duplicate()
		s.damage = float(s.damage) * float(s.inf13)
	var main := [e.get("cd_ticks"), e.get("cooldown", 0.0)]   # Combat._fire works on one cooldown: lend it ours, then give it back
	var n := w.events.size()
	var rounds := [e.get("ammo", 0), e.get("ammo_acc")]
	e.cd_ticks = 0
	if bool(s.free13):
		e.ammo = maxi(1, int(e.get("ammo", 0)))   # the laser needs no rounds
	SimWorld.Combat._fire(w, e, s, t)
	if bool(s.free13):
		e.ammo = rounds[0]
		if rounds[1] == null:
			e.erase("ammo_acc")
		else:
			e.ammo_acc = rounds[1]
	if int(e.cd_ticks) > 0:
		u[k] = int(e.cd_ticks)
		u.af = w.tick
	e.cooldown = main[1]
	if main[0] == null:
		e.erase("cd_ticks")
	else:
		e.cd_ticks = main[0]
	if float(s.splash) > 0.0:
		for i in range(n, w.events.size()):
			var ev: Dictionary = w.events[i]
			if ev.type == "ShotFired" and int(ev.shooter) == int(e.id):
				_airburst(w, e, t, ev.to, s)
				return


## The enemy the second gun shoots at: the main gun's target if it reaches it, else the nearest one; on a plain move and without a
## link only the one that hit us.
static func _aux_target(w: SimWorld, e: Dictionary, u: Dictionary, s: Dictionary):
	var C := SimWorld.Combat
	var fid := int(e.owner)
	var moving: bool = u.has("lt") or (String(e.order.type) == "move" and not e.order.has("sq"))   # "sq": it steps back by itself and keeps firing
	var scan: bool = (w.tick + int(e.id)) % AUX_SCAN == 0 and int(e.get("tier", 0)) == 0
	if not moving and int(e.target) < 0 and not scan:
		return null   # nothing to look at this tick: the common case, kept cheap
	if moving and not _recently_hit(w, e):
		return null
	var r: float = float(s.range) * C._rm(w, e, s)
	if moving:
		var a = C._valid_target(w, fid, int(e.get("last_attacker", -1)), s)
		return a if a != null and C.dist_to(e.pos, a) <= r else null
	if int(e.target) >= 0:
		var m = C._valid_target(w, fid, int(e.target), s)
		if m != null and C.dist_to(e.pos, m) <= r:
			return m
	if not scan:
		return null
	var best = null
	var best_d := INF
	for c in _enemies_near(w, fid, e.pos, r):
		var d := Vector2(c.pos).distance_squared_to(e.pos)
		if d <= r * r and (d < best_d or (d == best_d and int(c.id) < int(best.id))) and C._valid_target(w, fid, int(c.id), s) != null:
			best = c
			best_d = d
	return best


## Enemy units that may be within r of p (a superset): one list a tick for each 8 x 8 tile square, so a dense group of drones does not walk
## through its own ranks sixty times.
static func _enemies_near(w: SimWorld, fid: int, p: Vector2, r: float) -> Array:
	var m = w.cache.get("ugv_near")
	if m == null or int(m.tick) != w.tick:
		m = {"tick": w.tick}
		w.cache["ugv_near"] = m
	var c := Vector2i((p / 8.0).floor())
	var key := [fid, c, r]
	var out = m.get(key)
	if out == null:
		out = SimWorld.G4bMech.near_units(w, (Vector2(c) + Vector2(0.5, 0.5)) * 8.0, r + 5.7).filter(func(x): return w.is_enemy(fid, int(x.owner)))
		m[key] = out
	return out


## 40 mm airburst: enemy ground units around the burst, besides the one aimed at; half damage at the edge.
static func _airburst(w: SimWorld, e: Dictionary, t: Dictionary, at: Vector2, s := aux_stats(e)) -> void:
	var r := float(s.splash)
	var near: Array = SimWorld.G4bMech.near_units(w, at, r)
	near.sort_custom(func(a, b): return int(a.id) < int(b.id))
	for c in near:
		if int(c.id) == int(t.id) or not w.is_enemy(int(e.owner), int(c.owner)) or not w.entities.has(int(c.id)) or bool(SimWorld.Combat.stats(c).is_air):
			continue
		var x := s.duplicate()
		x.damage = float(s.damage) * (1.0 - 0.5 * Vector2(c.pos).distance_to(at) / r) * (float(s.inf13) if SimWorld.Combat.stats(c).armor == "infantry" else 1.0)
		x.damage = float(x.damage) * SimWorld.G6Hooks.damage_mult(w, e, x, c)
		SimWorld.Combat.Damage.apply_hit(w, e, c, x, true)


static func _brace(w: SimWorld, e: Dictionary) -> void:
	SimWorld.G4bMech._start_setup(e)
	e.setup_left = maxi(brace_ticks(w, e), 1)


# ================================================================ the Works
## The Works' row, made on first use; a row whose building changed side starts new (nothing the other side paid for carries over).
static func _row(w: SimWorld, b: Dictionary) -> Dictionary:
	var works: Dictionary = w.sys_state[KEY].works
	var row = works.get(int(b.id))
	if row == null or int(row.fid) != int(b.owner):
		if row == null and b.rally == Vector2(b.cell) + Vector2(Foot13.of(b).x * 0.5, Foot13.of(b).y + 1.0):
			b.rally = door(b, 0) + Vector2(3.0, 1.0)   # untouched default: before the doors
		row = {"fid": int(b.owner), "lvl": 1 if row == null else int(row.lvl), "q": [], "ln": [], "tgt": {}}
		for i in lines_at(int(row.lvl)):
			row.ln.append({})
		row.at = Vector2(b.pos)
		works[int(b.id)] = row
	return row


## Ground point just outside rollout door `line` (0 upper, 1 lower) on the +x end.
static func door(b: Dictionary, line: int) -> Vector2:
	return Vector2(b.cell) + Vector2(Foot13.of(b).x + 0.5, 1.5 + 2.0 * line)


## Where a drone really comes out: with a Bay (or its building site) on the rollout end, before the Bay's doors.
static func door_at(w: SimWorld, b: Dictionary, line: int) -> Vector2:
	var bay = Bay13.bay_of(w, b)
	return door(b, line) if bay == null else Bay13.door(bay, line)


static func _works_step(w: SimWorld, st: Dictionary, b: Dictionary, row: Dictionary) -> void:
	if not b.built:
		return
	var why := ""
	if not Strike13.ours(w, int(b.owner)):
		why = Strike13.NOT_OURS   # captured: it never runs for them
	elif int(row.fid) != int(b.owner):
		_row(w, b)
		return
	elif row.has("up"):
		row.up.left = int(row.up.left) - 1
		if int(row.up.left) > 0:
			why = "Lines stopped: upgrade to level %d under way." % int(row.up.to)
		else:
			_level_done(w, b, row)
	else:
		why = _stop_reason(w, b, row)
		if why == "":
			why = _lines_step(w, st, b, row)
	if String(b.status) != why:
		var news := why.left(12) != String(b.status).left(12)   # "need 140 more" to "need 134 more" is no news
		b.status = why
		if why != "" and news:
			w.emit("ProductionBlocked", {"building_id": int(b.id), "reason": why, "owner": int(b.owner)})


static func _level_done(w: SimWorld, b: Dictionary, row: Dictionary) -> void:
	row.lvl = int(row.up.to)
	row.erase("up")
	while row.ln.size() < lines_at(row.lvl):
		row.ln.append({})
	w.emit("UgvWorksLevel", {"building_id": int(b.id), "level": int(row.lvl), "owner": int(b.owner)})


static func _stop_reason(w: SimWorld, b: Dictionary, row: Dictionary) -> String:
	if row.has("off"):
		return W_OFF
	if b.has("sab12") and SimWorld.Ops12.sabotaged(w, b):
		return W_SAB
	if SimWorld.CoalitionDark10.blackout_power_cut(w, int(b.id)):
		return W_BLACKOUT
	var f: Dictionary = w.factions[int(b.owner)]
	return W_POWER if int(f.power_use) > int(f.power_prod) else ""


## One tick of every line. Returns why the Works waits ("" when nothing does).
static func _lines_step(w: SimWorld, st: Dictionary, b: Dictionary, row: Dictionary) -> String:
	var why := ""
	for i in row.ln.size():
		if row.ln[i].is_empty():
			var r = _next(w, st, b, row)
			if r is String:
				why = r if why == "" else why
				continue
			row.ln[i] = r
		var l: Dictionary = row.ln[i]
		l.left = maxi(0, int(l.left) - 1)
		if int(l.left) > 0:
			continue
		var f: Dictionary = w.factions[int(b.owner)]
		if int(f.pop) + _pop(l.item) > int(f.pop_cap):
			why = W_POP   # stands finished on the line
			continue
		row.ln[i] = {}
		_roll_out(w, st, b, i, String(l.item))
	return why


## The next build for a free line, or why there is none ("" = nothing wanted). The hand queue goes first.
static func _next(w: SimWorld, st: Dictionary, b: Dictionary, row: Dictionary):
	var fid := int(b.owner)
	if not row.q.is_empty():
		row.erase("wait")
		var item := String(row.q[0].item)
		if not _pop_free(w, st, fid, item):
			return W_POP
		return _line(row, item, row.q.pop_front().paid, false)
	if (w.tick + int(b.id)) % LINK_EVERY != 0:
		return String(row.get("wait", ""))
	var pick := _short_of(w, st, b, row)
	if pick == "":
		row.erase("wait")
		return ""
	var cost: Dictionary = Content.production(pick).cost
	var why := ""
	if not _pop_free(w, st, fid, pick):
		why = W_POP
	else:
		var need := w.can_afford(fid, cost)
		if need != "":
			why = "Paused: %s for a %s." % [need.to_lower(), String(Content.production(pick).name)]
	if why != "":
		row.wait = why
		return why
	row.erase("wait")
	w.spend(fid, cost, "ugv:rebuild:" + pick)
	return _line(row, pick, _paid(cost), true)


static func _line(row: Dictionary, item: String, paid: Dictionary, auto: bool) -> Dictionary:
	var n := build_ticks(item, int(row.lvl))
	return {"item": item, "left": n, "total": n, "paid": paid, "auto": auto}


static func _paid(cost: Dictionary) -> Dictionary:
	var out := {}
	for k in SimWorld.LEDGER_KEYS:
		if int(cost.get(k, 0)) > 0:
			out[k] = int(cost[k])
	return out


static func _pop(item) -> int:
	return int(Content.unit(String(item)).get("pop", 1))


## Room for one more `item`, counting what this side's lines already build.
static func _pop_free(w: SimWorld, st: Dictionary, fid: int, item: String) -> bool:
	var n := _pop(item)
	for bid in st.works:
		if int(st.works[bid].fid) == fid:
			for l in st.works[bid].ln:
				if not l.is_empty():
					n += _pop(l.item)
	var f: Dictionary = w.factions[fid]
	return int(f.pop) + n <= int(f.pop_cap)


## The drone furthest below its target (lowest share of it; ties in menu order), "" when the fleet is complete.
static func _short_of(w: SimWorld, _st: Dictionary, b: Dictionary, row: Dictionary) -> String:
	var best := ""
	var best_have := 0
	var all = null
	for item in items():
		var want := int(row.tgt.get(item, 0))
		if want <= 0:
			continue
		if all == null:
			all = fleet(w, b, row)   # one look at the side's units for all kinds
		var have := int(all.get(item, 0))
		if have < want and (best == "" or have * int(row.tgt[best]) < best_have * want):
			best = item
			best_have = have
	return best


## The drones of this Works, kind -> number: on the map, away from it (held), on a line or in the hand queue. The map is asked, not
## st.ids: a drone that came back a moment ago is in st.ids only from the next look on.
static func fleet(w: SimWorld, b: Dictionary, row: Dictionary) -> Dictionary:
	var out := {}
	for list in [w.units_of(int(b.owner)), held(w, int(b.owner))]:
		for e in list:
			if e.has(KEY) and int(e[KEY].home) == int(b.id):
				out[e.def] = int(out.get(e.def, 0)) + 1
	for l in row.ln + row.q:
		if l.has("item"):
			out[l.item] = int(out.get(l.item, 0)) + 1
	return out


static func fleet_count(w: SimWorld, _st: Dictionary, b: Dictionary, row: Dictionary, item: String) -> int:
	return int(fleet(w, b, row).get(item, 0))


## Every drone of side fid that is alive but not on the map: in the UGV Bay and its tunnel, in a carrier or on the Anvil's hook, on a
## bunker's floors, on its lift, on a trip through a link, and in a vehicle at one of these places.
static func held(w: SimWorld, fid: int) -> Array:
	var out: Array = Bay13.all_stored(w).filter(func(e): return int(e.owner) == fid)
	for e in w.units_of(fid):
		_aboard(e, out)
	var parked := []
	for h in w.buildings_of(fid, SimWorld.Understrike11.ENTRANCE):
		for fl in h.get("understrike_floors", []):
			parked.append_array(fl.get("vehicles", []))
		parked.append_array(h.get("understrike_lift", {}).get("units", []))
	var trips: Dictionary = w.sys_state.get("network13", {}).get("trips", {})
	for tid in _sorted(trips):
		if not trips[tid].get("unit", {}).is_empty() and int(trips[tid].unit.owner) == fid:
			parked.append(trips[tid].unit)
	for e in parked:
		if is_drone(e.def):
			out.append(e)
		_aboard(e, out)
	return out


## The drones in vehicle e, also those in a vehicle in it. A bunker carrier's cargo is {vehicle: ...}, every other cargo is a list.
static func _aboard(e: Dictionary, out: Array) -> void:
	var c = e.get("cargo", [])
	if c is Dictionary:
		c = [] if c.get("vehicle", {}).is_empty() else [c.vehicle]
	for x in c:
		if is_drone(x.def):
			out.append(x)
		_aboard(x, out)


static func _roll_out(w: SimWorld, st: Dictionary, b: Dictionary, line: int, item: String) -> void:
	var fid := int(b.owner)
	var at := door_at(w, b, line)
	var c: Vector2i = SimWorld.Movement.nearest_free_cell(w, w.cell_of(at), "vehicle")
	var id := w.spawn_unit(item, fid, at if c == w.cell_of(at) else Vector2(c) + Vector2(0.5, 0.5))
	var e: Dictionary = w.entities[id]
	e.facing = 0.0
	e[KEY] = {"home": int(b.id), "ln": true}
	st.ids.append(id)
	var f: Dictionary = w.factions[fid]
	f.pop = int(f.pop) + _pop(item)
	f.stats.trained += 1
	_rolled_out(w, b, e)
	w.emit("UgvRolledOut", {"id": id, "building_id": int(b.id), "line": line, "owner": fid})
	w.emit("ProductionCompleted", {"building_id": int(b.id), "item": item, "unit_ids": [id], "owner": fid})


## A new drone at the door: into the Bay when the Works has one with room, else to the rally point.
static func _rolled_out(w: SimWorld, b: Dictionary, e: Dictionary) -> void:
	if Bay13.take_new(w, b, e):
		return
	var slot := Vector2(int(e.id) % 3 - 1, (int(e.id) / 3) % 3 - 1) * 0.9
	SimWorld.Movement.order_move(w, e, Vector2(b.rally) + slot)


# ================================================================ commands
const WORKS_ORDERS := ["ugv_queue", "ugv_cancel", "ugv_target", "ugv_level", "ugv_cancel_level", "ugv_pause"]


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return Strike13.NOT_ON
	if not Strike13.ours(w, int(cmd.issuer)):
		return Strike13.NOT_OURS
	if Bay13.ORDERS.has(String(cmd.type)):
		return Bay13.bay_reason(w, cmd)
	return _works_reason(w, cmd) if WORKS_ORDERS.has(String(cmd.type)) else _drone_reason(w, cmd)


static func _works_reason(w: SimWorld, cmd: Dictionary) -> String:
	var fid := int(cmd.issuer)
	var b = w.entities.get(int(cmd.get("building_id", -1)))
	var is_bay: bool = b != null and b.def == Bay13.BAY and ["ugv_level", "ugv_cancel_level"].has(String(cmd.type))
	if b == null or (b.def != WORKS and not is_bay) or int(b.owner) != fid:
		return "Select a UGV Works."
	if bool(w.cfg.get("live_mode", false)):
		return "Not available in Live mode."
	if not b.built:
		return "The building is still under construction."
	var row: Dictionary = w.sys_state[KEY].works.get(int(b.id), {"lvl": 1, "q": [], "ln": [], "tgt": {}}) if not is_bay else Bay13.rows(w).get(int(b.id), {"lvl": 1})
	match String(cmd.type):
		"ugv_queue":
			var why := item_reason(w, fid, row, String(cmd.get("item", "")))
			if why != "":
				return why
			if row.q.size() >= int(works_def().queue_max):
				return "The production queue is full (%d)." % int(works_def().queue_max)
			return w.can_afford(fid, Content.production(String(cmd.item)).cost)
		"ugv_target":
			var n = cmd.get("count")
			if not (n is int or n is float) or int(n) < 0 or int(n) > int(works_def().max_target):
				return "A fleet target is 0 to %d." % int(works_def().max_target)
			return item_reason(w, fid, row, String(cmd.get("item", "")))
		"ugv_cancel":
			if cmd.has("line"):
				var i := int(cmd.line)
				if i < 0 or i >= row.ln.size() or row.ln[i].is_empty():
					return "Nothing is being built on that line."
				return "This one replaces a loss: lower its fleet target first." if bool(row.ln[i].auto) and _still_wanted(w, b, row, row.ln[i].item) else ""
			var q := int(cmd.get("index", -1))
			return "" if q >= 0 and q < row.q.size() else "There is no queued item at that position."
		"ugv_level":
			if row.has("up"):
				return "An upgrade is already under way."
			var to := int(row.lvl) + 1
			if not Content.building(b.def).levels.has(str(to)):
				return "The %s is at its highest level." % String(Content.building(b.def).name)
			return w.can_afford(fid, level_cost(w, fid, to, b.def))
		"ugv_cancel_level":
			return "" if row.has("up") else "No upgrade is under way."
		"ugv_pause":
			return ""
	return "Unknown UGV order."


## "" or why this Works cannot build `item` (unknown, level, stage): also the reason on a locked menu button.
static func item_reason(w: SimWorld, fid: int, row: Dictionary, item: String) -> String:
	if not items().has(item):
		return "Unknown production item '%s'." % item
	var p := Content.production(item)
	if int(p.works_level) > int(row.lvl):
		return "%s: Requires UGV Works level %d." % [String(p.name), int(p.works_level)]
	var gate: String = SimWorld.Production.PData.production_reason(w, fid, item)
	return "" if gate == "" else "%s: %s." % [String(p.name), gate]


## A line's rebuild that would start again at once when cancelled.
static func _still_wanted(w: SimWorld, b: Dictionary, row: Dictionary, item: String) -> bool:
	return fleet_count(w, w.sys_state[KEY], b, row, item) <= int(row.tgt.get(item, 0))


static func _drones(w: SimWorld, cmd: Dictionary, breakers := false) -> Array:
	var out := []
	for id in cmd.get("unit_ids", []):
		var e = w.entities.get(int(id))
		if e != null and is_drone(e.def) and int(e.owner) == int(cmd.issuer) and (not breakers or ugv(e.def).role == "breaker"):
			out.append(e)
	return out


static func _drone_reason(w: SimWorld, cmd: Dictionary) -> String:
	var list := _drones(w, cmd)
	if list.is_empty():
		return "Select at least one UGV drone."
	match String(cmd.type):
		"ugv_home":
			return "" if home_point_any(w, list) else "There is no UGV Works or base to drive home to."
		"ugv_hold":
			return ""
		"ugv_brace":
			list = _drones(w, cmd, true)
			if list.is_empty():
				return "Only Breakers brace."
			if bool(cmd.get("on", true)) and list.all(func(e): return bool(e.moving)):
				return "Stop first: a moving Breaker cannot brace."
			return ""
		"ugv_store":
			return Bay13.store_reason(w, cmd, list)
	return Tech13.reason(w, cmd, list)


static func home_point_any(w: SimWorld, list: Array) -> bool:
	for e in list:
		var u: Dictionary = e.get(KEY, {"home": -1})
		if _home_ok(w, e, int(u.home)):
			return true
	for b in w.buildings_of(int(list[0].owner)):
		if b.built and (link_rule().sources.has(b.def) or bool(Content.building(b.def).get("is_hq", false))):
			return true
	return false


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var fid := int(cmd.issuer)
	if Bay13.ORDERS.has(String(cmd.type)):
		Bay13.apply_bay(w, cmd)
		return
	if not WORKS_ORDERS.has(String(cmd.type)):
		_apply_drones(w, cmd)
		return
	var b: Dictionary = w.entities[int(cmd.building_id)]
	if b.def == Bay13.BAY:
		Bay13.adopt(w, w.sys_state[KEY], b)
	var row: Dictionary = _row(w, b) if b.def == WORKS else Bay13.rows(w)[int(b.id)]
	match String(cmd.type):
		"ugv_queue":
			var item := String(cmd.item)
			var cost: Dictionary = Content.production(item).cost
			if w.spend(fid, cost, "queue:" + item):
				row.q.append({"item": item, "paid": _paid(cost)})
				w.emit("ProductionQueued", {"building_id": int(b.id), "item": item, "owner": fid})
		"ugv_target":
			row.tgt.erase(String(cmd.item))
			if int(cmd.count) > 0:
				row.tgt[String(cmd.item)] = int(cmd.count)
			row.erase("wait")
		"ugv_cancel":
			var gone: Dictionary
			if cmd.has("line"):
				gone = row.ln[int(cmd.line)]
				row.ln[int(cmd.line)] = {}
			else:
				gone = row.q.pop_at(int(cmd.index))
			w.credit(fid, gone.paid, "cancel_unit")
			w.emit("ProductionCancelled", {"building_id": int(b.id), "item": String(gone.item), "owner": fid})
		"ugv_level":
			var to := int(row.lvl) + 1
			var cost := level_cost(w, fid, to, b.def)
			if w.spend(fid, cost, "upgrade:" + b.def):
				var n := int(Content.building(b.def).levels[str(to)].time) * SimWorld.TICK_RATE
				row.up = {"to": to, "left": n, "total": n, "paid": _paid(cost)}
		"ugv_cancel_level":
			w.credit(fid, row.up.paid, "cancel_upgrade")
			row.erase("up")
		"ugv_pause":
			row.erase("off")
			if bool(cmd.get("on", true)):
				row.off = 1


static func _apply_drones(w: SimWorld, cmd: Dictionary) -> void:
	if Tech13.ORDERS.has(String(cmd.type)):
		Tech13.apply(w, cmd, _drones(w, cmd))
		return
	if cmd.type == "ugv_store":
		Bay13.apply_store(w, cmd, _drones(w, cmd))
		return
	var want := bool(cmd.get("on", true))
	for e in _drones(w, cmd, cmd.type == "ugv_brace"):
		var u := _rec(w, e)
		match String(cmd.type):
			"ugv_home":
				u.erase("hold")
				u.erase("hs")
				var goal = home_point(w, e)
				if goal != null:
					drive_home(w, e, goal)
			"ugv_hold":
				u.erase("hold")
				if want:
					u.hold = 1
					if e.order.has("ugv_home"):
						SimWorld.Movement.stop_path(e)
						e.order = {"type": "idle"}
			"ugv_brace":
				if not want:
					e.deployed = false
					e.setup_left = 0
				elif not bool(e.moving) and not bool(e.get("deployed", false)) and int(e.get("setup_left", 0)) <= 0:
					_brace(w, e)
