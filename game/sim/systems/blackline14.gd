extends RefCounted
## G14 Blackline: the robots, their vehicles and dropship (this file) and their building (blackline14_base.gd).
## State: sys_state.blackline14 exists only once a Blackline unit or building exists, so other matches hash as before.
##   st = {ids {unit id: 1}, sites {building id: 1}, proj [], smoke [], seek [], burn [], fall [], husk [], emp {id: until},
##         haul {unit id: {b, ph, t}}, cl {unit id: 1 hidden by smoke}, pcs {wreck id: 1}}
## Unit state: e.bl (plain data). e.blnf = holds fire (Status.can_fire). e.blh + e.hid + e.spot = hidden (Fog.concealed).
## Speed: e.c8mv (Morale folds it into e.mvm) + e.mvm at once.
## Every number is provisional (content/g14/blackline.json and the constants below).

const Movement = preload("res://sim/systems/movement.gd")
const Construction = preload("res://sim/systems/construction.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")
const HotState = preload("res://sim/hot_state.gd")
const Damage = preload("res://sim/systems/damage.gd")
const Fog = preload("res://sim/systems/fog.gd")
const Practice14 = preload("res://sim/systems/practice14.gd")
const Base14 = preload("res://sim/systems/blackline14_base.gd")

const KEY := "blackline14"
const TPS := 20
const LOAD_R := 2.6            # robots climb in from this far (the vehicles are long)
const ROBOTS := ["a_blackline", "a_deadline", "a_sightline"]
const CARRIERS := ["a_nightline", "a_mastodon", "a_bl_truck"]
const GUN_CARS := ["a_nightline", "a_mastodon", "a_bl_truck", "a_bl_lifeline", "a_bl_dropship"]
const KINDS := ["frag", "breach", "emp", "smoke", "seeker", "thermite"]
const CHARGE_NAME := {"frag": "Frag grenade", "breach": "Breaching charge", "emp": "EMP charge", "smoke": "Smoke", "seeker": "Seeker", "thermite": "Thermite"}
## Three charges a robot, in any mix. A squad's robots take these in turn.
const LOADOUTS := {
	"mixed": [{"frag": 3}, {"breach": 2, "thermite": 1}, {"emp": 2, "smoke": 1}, {"seeker": 2, "frag": 1}, {"smoke": 2, "emp": 1}, {"thermite": 2, "breach": 1}],
	"assault": [{"frag": 3}, {"frag": 2, "smoke": 1}, {"seeker": 3}, {"frag": 2, "emp": 1}, {"smoke": 2, "frag": 1}, {"seeker": 2, "frag": 1}],
	"demolition": [{"breach": 3}, {"thermite": 3}, {"breach": 2, "thermite": 1}, {"breach": 2, "smoke": 1}, {"thermite": 2, "frag": 1}, {"breach": 3}],
	"hunter": [{"emp": 3}, {"seeker": 3}, {"emp": 2, "seeker": 1}, {"thermite": 3}, {"seeker": 2, "smoke": 1}, {"emp": 2, "smoke": 1}],
}
const LOADOUT_ORDER := ["mixed", "assault", "demolition", "hunter"]
const REACH := {"frag": 7.0, "emp": 7.0, "smoke": 7.0, "seeker": 12.0, "breach": 1.7, "thermite": 1.7}
const SMOKE_R := 3.0
const SMOKE_T := 20 * TPS
const EMP_R := 3.0
const EMP_T := 8 * TPS
const FLY_UP := 26             # ticks from the ground to flying height
const POD_R := 11.0            # the dropship fires its pods from this far
const AIM_PARTS := ["", "mobility", "weapon", "sensors"]

static var _foe_key := []
static var _foes := {}
static var _foe_at := {}
const FOE_SQ := 8.0
const FOE_SLACK := 4.0


# ================================================================ state
static func R() -> Dictionary:
	return Content.rules().get("bl14", {})


static func state(w: SimWorld) -> Dictionary:
	if not w.sys_state.has(KEY):
		w.sys_state[KEY] = {"ids": {}, "sites": {}, "proj": [], "smoke": [], "seek": [], "burn": [], "fall": [], "husk": [], "emp": {}, "haul": {}, "cl": {}, "pcs": {}}
	return w.sys_state[KEY]


static func is_robot(e) -> bool:
	return e != null and ROBOTS.has(String(e.def))


static func is_ship(e) -> bool:
	return e != null and String(e.def) == "a_bl_dropship"


static func on_unit(w: SimWorld, e: Dictionary) -> void:
	var st := state(w)
	st.ids[int(e.id)] = 1
	var b := {"home": -1, "act": "", "t0": 0, "t1": 0}
	match String(e.def):
		"a_blackline":
			b.merge({"pw": 100.0, "mag": 30, "mags": 1, "mode": "run", "lo": "mixed", "slot": int(e.id) % 6, "ch": {}, "crip": false, "arm": true, "pc": 0})
			b.ch = _mix(b)
		"a_deadline":
			b.merge({"pw": 100.0, "mode": "run", "crip": false, "arm": true, "mate": -1, "aim": 0, "pc": 0})
		"a_sightline":
			b.merge({"pw": 100.0, "mode": "run", "crip": false, "arm": true, "mate": -1, "role": "mark", "shells": 10, "mk": -1, "pc": 0})
		"a_nightline":
			b.merge({"smk": 3, "sil": false, "stk": 24, "cn": 0})
		"a_mastodon":
			b.merge({"mis": 8, "mcd": 0, "smk": 2, "stk": 36, "cn": 0})
		"a_bl_truck":
			b.merge({"open": false, "seen": 0, "park": 0, "hit": true, "smk": 3, "stk": 60, "cn": 0})
		"a_bl_lifeline":
			b.merge({"rk": [], "pcs": 0, "job": {}, "jt": 0, "mis": 6, "mcd": 0, "rb": 0})
		"a_bl_dropship":
			b.merge({"alt": 1.0, "st": "fly", "pods": 6, "mis": 8, "mcd": 0, "flr": 3, "flu": 0, "op": {}, "rz": 0.0})
			e.air_landed = false
		"a_bl_oretrailer":
			b.merge({"fill": false})
	e.bl = b


static func on_building(w: SimWorld, b: Dictionary) -> void:
	var st := state(w)
	if String(b.def) == "a_blacksite":
		st.sites[int(b.id)] = 1
		Base14.init(w, b)


static func on_finished(w: SimWorld, b: Dictionary) -> void:
	if b.has("bl"):
		w.emit("Bl14Fx", {"k": "ready", "pos": b.pos, "owner": int(b.owner)})


static func on_destroyed(w: SimWorld, e: Dictionary, _cause: String, _killer: int) -> void:
	var st := state(w)
	if e.kind == "building":
		if e.has("bl"):
			st.sites.erase(int(e.id))
		return
	if not e.has("bl"):
		st.emp.erase(int(e.id))
		return
	st.ids.erase(int(e.id))
	st.haul.erase(int(e.id))
	if is_robot(e):
		var home = w.entities.get(int(e.bl.home))
		if home != null and home.has("bl"):
			(home.bl.lost as Array).append(String(e.def))
			if (home.bl.lost as Array).size() > 60:
				(home.bl.lost as Array).pop_front()
		if w.rng.chance(0.35):
			st.pcs[int(w.next_id)] = 1   # the wreck made next is only pieces
		if String(e.def) == "a_deadline":
			var m = w.entities.get(int(e.bl.mate))
			if m != null and m.has("bl"):
				m.bl.take = {"p": Vector2(e.pos), "ammo": int(e.get("ammo", 0)), "wreck": int(w.next_id)}   # its spotter goes for the gun


static func alive_of(w: SimWorld, bid: int, def: String) -> int:
	var n := 0
	for id in state(w).ids:
		var e = w.entities.get(int(id))
		if e != null and String(e.def) == def and int(e.bl.home) == bid:
			n += 1
	return n


# ================================================================ helpers
## Enemy units of fid this tick (all of them; callers check visibility).
static func foes(w: SimWorld, fid: int) -> Array:
	var key := [w.get_instance_id(), w.tick]
	if _foe_key != key:
		_foe_key = key
		_foes = {}
		_foe_at = {}
	if not _foes.has(fid):
		var out := []
		var en := {}    # owner -> enemy of fid?
		var at := {}    # squares of FOE_SQ tiles with one of them in it, for foe_near
		for u in SimIndex.of(w, "unit"):
			var o := int(u.owner)
			if not en.has(o):
				en[o] = w.is_enemy(fid, o)
			if en[o] and w.entities.has(int(u.id)):
				out.append(u)
				var p: Vector2 = u.pos
				at[Vector2i(floori(p.x / FOE_SQ), floori(p.y / FOE_SQ))] = true
		_foes[fid] = out
		_foe_at[fid] = at
	return _foes[fid]


static func _air(e: Dictionary) -> bool:
	return e.kind == "unit" and bool(Content.unit(String(e.def)).get("is_air", false)) and not bool(e.get("air_landed", false))


static func foe_near(w: SimWorld, fid: int, p: Vector2, r: float, air_ok := false, need_seen := true):
	var best = null
	var bd := r * r
	var all := foes(w, fid)
	# squares filled when the tick's list was made: a unit moves less than FOE_SLACK tiles within a tick
	var at: Dictionary = _foe_at[fid]
	var some := false
	for y in range(floori((p.y - r - FOE_SLACK) / FOE_SQ), floori((p.y + r + FOE_SLACK) / FOE_SQ) + 1):
		for x in range(floori((p.x - r - FOE_SLACK) / FOE_SQ), floori((p.x + r + FOE_SLACK) / FOE_SQ) + 1):
			some = some or at.has(Vector2i(x, y))
	if not some:
		return null
	for u in all:
		var d := p.distance_squared_to(u.pos)
		if d > bd or not w.entities.has(int(u.id)) or bool(u.get("wounded", false)) or (not air_ok and _air(u)):
			continue
		if need_seen and not Fog.enemy_visible(w, fid, u):
			continue
		bd = d
		best = u
	return best


static func foe_building(w: SimWorld, fid: int, p: Vector2, r: float):
	var best = null
	var bd := r
	for b in SimIndex.near_blds(w, SimIndex.of(w, "building"), p, r):
		if not w.is_enemy(fid, int(b.owner)) or not w.entities.has(int(b.id)):
			continue
		var d := Construction.footprint_dist(p, b.cell, int(b.size))
		if d <= bd and Fog.enemy_visible(w, fid, b):
			bd = d
			best = b
	return best


static func dist(p: Vector2, t: Dictionary) -> float:
	return Construction.footprint_dist(p, t.cell, int(t.size)) if t.kind == "building" else p.distance_to(t.pos)


## Distance from p to the nearest wall of building b (all its blocks).
static func wall_dist(p: Vector2, b: Dictionary) -> float:
	var d := INF
	for q in Content.rects(String(b.def), b.cell, int(b.size)):
		d = minf(d, Construction.footprint_dist(p, q[0], int(q[1])))
	return d


static func hurt(w: SimWorld, src: Dictionary, t: Dictionary, dmg: float, cls: String, wid := "") -> void:
	if w.entities.has(int(t.id)) and dmg > 0.0:
		Damage.apply_hit(w, src, t, {"cls": cls, "damage": dmg, "weapon": wid}, true)


static func src_of(w: SimWorld, by: int, owner: int, p: Vector2) -> Dictionary:
	var e = w.entities.get(by)
	return e if e != null else {"id": -1, "owner": owner, "pos": p, "kind": "unit", "def": "a_blackline"}


## Explosion at p: every enemy unit and building within r.
static func blast(w: SimWorld, by: int, owner: int, p: Vector2, r: float, dmg: float, cls: String) -> void:
	var src := src_of(w, by, owner, p)
	for u in foes(w, owner).duplicate():
		if w.entities.has(int(u.id)) and not _air(u):
			var d := p.distance_to(u.pos)
			if d <= r:
				hurt(w, src, u, dmg * (1.0 - 0.5 * d / r), cls)
	for b in SimIndex.of(w, "building").duplicate():
		if w.entities.has(int(b.id)) and w.is_enemy(owner, int(b.owner)):
			var d := dist(p, b)
			if d <= r:
				hurt(w, src, b, dmg * (1.0 - 0.5 * d / r), cls)


static func fx(w: SimWorld, k: String, p: Vector2, extra := {}) -> void:
	var d := {"k": k, "pos": p}
	d.merge(extra)
	w.emit("Bl14Fx", d)


static func act(w: SimWorld, e: Dictionary, name: String, ticks: int) -> void:
	e.bl.act = name
	e.bl.t0 = w.tick
	e.bl.t1 = w.tick + ticks


static func speed(e: Dictionary, f: float) -> void:
	if is_equal_approx(float(e.get("c8mv", 1.0)), f):
		return
	if is_equal_approx(f, 1.0):
		e.erase("c8mv")
		e.erase("mvm")
	else:
		e.c8mv = f
		e.mvm = f


static func hold_fire(e: Dictionary, on: bool) -> void:
	if on:
		e.blnf = true
	else:
		e.erase("blnf")


static func go(w: SimWorld, e: Dictionary, p: Vector2, bk := false) -> bool:
	e.order = {"type": "move", "target": p}
	if bk:
		e.order.bk = true
		SimWorld.Combat.note_bk(w, int(e.id))
	if not Movement.order_path(w, e, p):
		e.order = {"type": "idle"}
		return false
	return true


static func halt(e: Dictionary) -> void:
	Movement.stop_path(e)
	e.order = {"type": "idle"}


static func hide(w: SimWorld, e: Dictionary, r: float) -> void:
	if r <= 0.0:
		if e.has("blh"):
			e.erase("blh")
			e.erase("hid")
			e.erase("spot")
		return
	var out := []
	for u in foes(w, int(e.owner)):
		if Vector2(u.pos).distance_to(e.pos) <= r:
			var tm := int(w.factions[int(u.owner)].team) if w.factions.has(int(u.owner)) else int(u.owner)
			if not out.has(tm):
				out.append(tm)
	for b in SimIndex.near_blds(w, SimIndex.of(w, "building"), e.pos, r):
		if w.is_enemy(int(e.owner), int(b.owner)) and dist(e.pos, b) <= r:
			var tb := int(w.factions[int(b.owner)].team) if w.factions.has(int(b.owner)) else int(b.owner)
			if not out.has(tb):
				out.append(tb)
	out.sort()
	e.blh = true
	e.hid = true
	e.spot = out


static func quiet(w: SimWorld, e: Dictionary, ticks: int) -> bool:
	return w.tick - int(e.get("last_fired_tick", -100000)) >= ticks


static func in_smoke(w: SimWorld, p: Vector2) -> bool:
	for s in state(w).smoke:
		if p.distance_to(s.p) <= SMOKE_R:
			return true
	return false


static func new_squad(w: SimWorld) -> int:
	var st: Dictionary = w.sys_state.get("production", {"next_squad": 1})
	var n := int(st.next_squad)
	st.next_squad = n + 1
	w.sys_state["production"] = st
	return n


## Takes a unit out of the world (it is inside something) without destroying it.
static func stow(w: SimWorld, e: Dictionary) -> void:
	Movement.stop_path(e)
	e.order = {"type": "idle"}
	e.target = -1
	w.entities.erase(int(e.id))
	SimWorld.Transport._invalidate(w)


static func put(w: SimWorld, e: Dictionary, p: Vector2) -> void:
	var c := Movement.nearest_free_cell(w, w.cell_of(p), "foot")
	e.pos = p if w.cell_of(p) == c else Vector2(c) + Vector2(0.5, 0.5)
	Movement.stop_path(e)
	e.order = {"type": "idle"}
	e.target = -1
	SimWorld.Transport._reinsert(w, [e])
	HotState.touch(w, int(e.id))


## One robot out of carrier c's seats (not yet back in the world).
static func take_out(w: SimWorld, c: Dictionary) -> Dictionary:
	var cargo: Array = c.get("cargo", [])
	if cargo.is_empty():
		return {}
	var u: Dictionary = cargo.pop_front()
	SimWorld.Transport._cache(w).cargo_of.erase(int(u.id))
	return u


static func passable(w: SimWorld, p: Vector2) -> bool:
	return Movement.is_passable(w, w.cell_of(p), "foot")


## Open ground for the dropship: 5 x 5 cells around p.
static func lz_ok(w: SimWorld, p: Vector2) -> bool:
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if not passable(w, p + Vector2(dx, dy)):
				return false
	return true


static func _mix(b: Dictionary) -> Dictionary:
	var lo: Array = LOADOUTS.get(String(b.lo), LOADOUTS.mixed)
	return (lo[int(b.slot) % lo.size()] as Dictionary).duplicate()


## Fills one robot up (power, magazines, charges, shells). True when it needed anything.
static func refill(e: Dictionary) -> bool:
	var b: Dictionary = e.bl
	var need := float(b.pw) < 95.0 or int(e.ammo) < int(Content.unit(String(e.def)).ammo_max) * 9 / 10
	if b.has("ch"):
		var m := _mix(b)
		if m.hash() != (b.ch as Dictionary).hash():
			need = true
			b.ch = m
		b.mag = 30
		b.mags = 1
	if b.has("shells"):
		need = need or int(b.shells) < 10
		b.shells = 10
	b.pw = 100.0
	e.ammo = int(Content.unit(String(e.def)).ammo_max)
	return need


static func mend(w: SimWorld, e: Dictionary, hp: float) -> void:
	if float(e.hp) < float(e.max_hp):
		e.hp = snappedf(minf(float(e.max_hp), float(e.hp) + hp), 1.0 / 1024.0)
		HotState.touch(w, int(e.id))
	if e.has("comp"):
		for k in e.comp:
			e.comp[k] = minf(100.0, float(e.comp[k]) + hp * 0.5)


# ================================================================ combat hooks
## After each shot of a Blackline unit: 30 rounds, a second magazine at once, then a full reload.
static func on_shot(w: SimWorld, e: Dictionary, _t: Dictionary, cd: int) -> int:
	var b: Dictionary = e.bl
	if not b.has("mag"):
		return cd
	b.mag = int(b.mag) - 1
	if int(b.mag) > 0:
		return cd
	b.mag = int(R().get("mag", 30))
	if int(b.mags) > 0:
		b.mags = 0
		cd = roundi(float(R().get("swap_s", 0.6)) * TPS)
	else:
		b.mags = 1
		cd = roundi(float(R().get("reload_s", 2.2)) * TPS)
	act(w, e, "reload", cd)
	return cd


static func shot(w: SimWorld, e: Dictionary, s: Dictionary, t: Dictionary) -> Dictionary:
	if String(e.def) == "a_deadline":
		var m = w.entities.get(int(e.bl.mate))
		if m != null and m.has("bl") and int(m.bl.get("mk", -1)) == int(t.id):
			s = s.duplicate()
			s.damage = float(s.damage) * 1.4
	return s


static func on_hit(w: SimWorld, e: Dictionary, t: Dictionary) -> void:
	if String(e.def) != "a_deadline" or not t.has("comp") or String(t.def) == "":
		return
	var part: String = AIM_PARTS[int(e.bl.aim)]
	if part == "":
		return
	var v := maxf(0.0, float(t.comp.get(part, 100)) - 50.0)
	if v <= 0.0 and float(t.comp.get(part, 100)) > 0.0:
		w.emit("ComponentDisabled", {"id": int(t.id), "owner": int(t.owner), "component": part})
	t.comp[part] = v


## Hit chance through smoke, against flares.
static func cover_mult(w: SimWorld, e: Dictionary, s: Dictionary, t: Dictionary) -> float:
	var m := 1.0
	if not state(w).smoke.is_empty() and (in_smoke(w, t.pos) or in_smoke(w, e.pos)):
		m *= 0.35
	if t.has("bl") and is_ship(t) and int(t.bl.flu) > w.tick and (bool(s.get("guided", false)) or String(s.get("cls", "")) == "at"):
		m *= 0.1
	return m


# ================================================================ tick
static func tick(w: SimWorld) -> void:
	var st := state(w)
	_tick_proj(w, st)
	_tick_smoke(w, st)
	_tick_seek(w, st)
	_tick_burn(w, st)
	_tick_fall(w, st)
	_tick_emp(w, st)
	for bid in st.sites.keys():
		var b = w.entities.get(int(bid))
		if b != null and bool(b.built):
			Base14.tick(w, st, b)
	for id in st.ids.keys():
		var e = w.entities.get(int(id))
		if e == null:
			continue
		var b: Dictionary = e.bl
		if String(b.act) != "" and w.tick >= int(b.t1):
			b.act = ""
		match String(e.def):
			"a_blackline", "a_deadline", "a_sightline":
				_robot(w, st, e, b)
			"a_nightline", "a_mastodon", "a_bl_truck":
				_carrier(w, st, e, b)
			"a_bl_lifeline":
				Base14.lifeline(w, st, e, b)
			"a_bl_dropship":
				_ship(w, st, e, b)
	for id in st.haul.keys():
		Base14.haul(w, st, int(id))


static func _tick_emp(w: SimWorld, st: Dictionary) -> void:
	for id in st.emp.keys():
		var e = w.entities.get(int(id))
		if e == null:
			st.emp.erase(id)
			continue
		if w.tick >= int(st.emp[id]):
			st.emp.erase(id)
			e.erase("blnf")
			e.erase("mvm")
			continue
		if e.kind == "unit":
			e.mvm = 0.0
		if w.tick % 30 == 0:
			fx(w, "spark", e.pos, {"id": int(id)})


static func _robot(w: SimWorld, st: Dictionary, e: Dictionary, b: Dictionary) -> void:
	var id := int(e.id)
	var fid := int(e.owner)
	var slow := (w.tick + id) % 10 == 0
	if (w.tick + id) % 20 == 0:
		e.erase("fat")   # a robot does not tire
		var use := float(R().get("power_run", 0.16)) if bool(e.moving) else float(R().get("power_idle", 0.03))
		b.pw = snappedf(maxf(0.0, float(b.pw) - use * (0.6 if String(b.mode) != "run" else 1.0)), 0.001)
	# crippled below a quarter of its health, until something repairs it
	if not bool(b.crip) and float(e.hp) < float(e.max_hp) * 0.25:
		b.crip = true
		halt(e)
		fx(w, "spark", e.pos, {"id": id})
	elif bool(b.crip) and float(e.hp) >= float(e.max_hp) * 0.55:
		b.crip = false
	var dry := int(e.ammo) <= 0
	var flat := float(b.pw) <= 0.0
	var emp: bool = st.emp.has(id)
	var no_gun: bool = bool(b.crip) or flat or not bool(b.arm) or emp or (String(e.def) == "a_sightline" and String(b.role) == "mark") or b.has("thr")
	hold_fire(e, no_gun)
	if not emp:
		var f := 1.0
		if bool(b.crip):
			f = 0.28
		elif flat:
			f = 0.45
		elif String(b.mode) == "creep":
			f = 0.38
		elif String(b.mode) == "advance":
			f = 0.55
		speed(e, f)
	# the aimed walk keeps shooting while it moves
	if String(b.mode) == "advance" and String(e.order.get("type", "")) == "move" and not bool(e.order.get("bk", false)):
		e.order.bk = true
		SimWorld.Combat.note_bk(w, id)
	if (w.tick + id) % 5 == 0:
		if quiet(w, e, 3 * TPS) and String(b.mode) == "creep" and not bool(b.crip):
			hide(w, e, 3.0)
		elif in_smoke(w, e.pos) and quiet(w, e, TPS):
			hide(w, e, 1.6)
		else:
			hide(w, e, 0.0)
	# pistol and blade: out of rounds, reloading, crippled or flat, and the enemy is close
	if not emp and w.tick >= int(b.pc) and slow == slow:
		var busy := String(b.act) == "reload"
		if (w.tick + id) % 3 == 0:
			var near = foe_near(w, fid, e.pos, 4.2 if (dry or busy or bool(b.crip) or flat or not bool(b.arm)) else 1.3)
			if near != null and not (String(b.mode) == "creep" and quiet(w, e, 3 * TPS) and Vector2(near.pos).distance_to(e.pos) > 1.3):
				var d := Vector2(near.pos).distance_to(e.pos)
				e.facing = snappedf((Vector2(near.pos) - Vector2(e.pos)).angle(), 1.0 / 1024.0)
				if d <= 1.35 and not bool(b.crip):
					act(w, e, "knife", 14)
					b.pc = w.tick + 18
					hurt(w, e, near, 130.0 if Damage.is_infantry(near) else 55.0, "at" if not Damage.is_infantry(near) else "small_arms")
				else:
					act(w, e, "pistol", 8)
					b.pc = w.tick + 9
					var ok: bool = w.rng.chance(0.75)
					w.emit("ShotFired", {"shooter": id, "target": int(near.id), "weapon": "bl_carbine", "hit": ok, "from": e.pos, "to": near.pos, "indirect": false})
					e.last_fired_tick = w.tick
					if ok:
						hurt(w, e, near, 13.0, "small_arms")
	if b.has("thr"):
		_throw_step(w, st, e, b)
	if b.has("sto"):
		Base14.store_step(w, st, e, b)
	if b.has("post") and slow and String(e.order.type) == "idle" and int(e.target) < 0 and Vector2(e.pos).distance_to(b.post) > 1.2:
		go(w, e, b.post)
	match String(e.def):
		"a_sightline":
			_spotter(w, st, e, b)
		"a_deadline":
			_gunner(w, st, e, b)


# ---------------------------------------------------------------- the pair
static func _gunner(w: SimWorld, _st: Dictionary, e: Dictionary, b: Dictionary) -> void:
	var m = w.entities.get(int(b.mate))
	if m == null or not m.has("bl") or bool(e.moving) or e.has("blnf"):
		return
	var mk := int(m.bl.get("mk", -1))
	if mk < 0 or int(e.get("cd_ticks", 0)) > 1 or String(e.order.type) == "attack":
		return
	var t = w.entities.get(mk)
	if t != null and dist(e.pos, t) <= 14.0:
		e.target = mk
		SimWorld.Combat._fire(w, e, SimWorld.Combat.stats(e), t)   # it shoots what the spotter marks, beyond its own sight


static func _spotter(w: SimWorld, st: Dictionary, e: Dictionary, b: Dictionary) -> void:
	if b.has("take"):
		var tk: Dictionary = b.take
		if Vector2(e.pos).distance_to(tk.p) <= 1.4:
			_take_gun(w, st, e, b)
			return
		if not bool(e.moving) and (w.tick + int(e.id)) % 10 == 0 and not go(w, e, tk.p):
			_take_gun(w, st, e, b)
		return
	var g = w.entities.get(int(b.mate))
	if g == null:
		b.mk = -1
		return
	if (w.tick + int(e.id)) % 10 == 0:
		b.mk = -1
		if String(b.role) == "mark" and not bool(b.crip):
			var best = null
			var bs := -1.0
			for u in foes(w, int(e.owner)):
				var d := Vector2(u.pos).distance_to(e.pos)
				if d <= 14.0 and not _air(u) and Vector2(u.pos).distance_to(g.pos) <= 14.0 and w.entities.has(int(u.id)) and Fog.enemy_visible(w, int(e.owner), u):
					var s := float(u.max_hp) - d
					if s > bs:
						bs = s
						best = u
			if best == null:
				best = foe_building(w, int(e.owner), g.pos, 13.5)
			if best != null:
				b.mk = int(best.id)
				if String(b.act) == "":
					act(w, e, "mark", 30)
				if best.kind == "unit":
					best.marked_until = w.tick + 30
					best.marked_team = int(w.factions[int(e.owner)].team)
		# it keeps beside the gun, and hands over shells; on an attack it follows the gun instead of walking ahead unarmed
		if String(b.role) == "mark" and String(e.order.type) == "attack_move":
			Movement.stop_path(e)
			e.order = {"type": "idle"}
		var gap := Vector2(e.pos).distance_to(g.pos)
		if gap > 2.6 and not bool(e.moving) and String(e.order.type) == "idle" and not b.has("post"):
			go(w, e, Vector2(g.pos) + Vector2.from_angle(float(g.facing) + 2.2) * 1.2)
		if gap <= 3.2 and int(b.shells) > 0 and int(g.ammo) <= 12:
			b.shells = int(b.shells) - 1
			g.ammo = int(g.ammo) + 1
			act(w, e, "work", 20)


## The gunner is down: the spotter picks up the 60 mm gun and becomes the gunner.
static func _take_gun(w: SimWorld, st: Dictionary, e: Dictionary, b: Dictionary) -> void:
	var tk: Dictionary = b.take
	var frac := float(e.hp) / float(e.max_hp)
	var uid := w.spawn_unit("a_deadline", int(e.owner), e.pos)
	var g: Dictionary = w.entities[uid]
	g.hp = snappedf(float(g.max_hp) * frac, 1.0 / 1024.0)
	g.ammo = maxi(1, int(tk.ammo) + int(b.shells))
	g.squad = int(e.squad)
	g.facing = float(e.facing)
	g.bl.home = int(b.home)
	g.bl.pw = float(b.pw)
	st.ids.erase(int(e.id))
	w.entities.erase(int(e.id))
	SimWorld.Transport._invalidate(w)
	fx(w, "takeover", g.pos, {"id": uid, "was": int(e.id), "owner": int(g.owner)})


## One order moves both (and each keeps its own role).
static func on_order(w: SimWorld, cmd: Dictionary) -> void:
	var t := String(cmd.type)
	if t == "load":
		var c = w.entities.get(int(cmd.get("carrier", -1)))
		if c != null and is_ship(c) and c.has("bl"):
			c.bl.op = {}
			_set_down(w, c)
	if not cmd.has("unit_ids"):
		return
	var direct: bool = SimWorld.DIRECT_ORDERS.has(t) or t in ["load", "gather", "hold", "stop"]
	if direct and t != "gather":
		var add := []
		for id in cmd.unit_ids:
			var e = w.entities.get(int(id))
			if e == null or not e.has("bl"):
				continue
			var m := int(e.bl.get("mate", -1))
			if m >= 0 and w.entities.has(m) and not cmd.unit_ids.has(m) and not add.has(m):
				add.append(m)
		cmd.unit_ids.append_array(add)
	if direct:
		for id in cmd.unit_ids:
			state(w).haul.erase(int(id))
			var e = w.entities.get(int(id))
			if e == null or not e.has("bl"):
				continue
			for k in ["thr", "sto", "post", "take"]:
				e.bl.erase(k)
			if e.bl.has("job"):
				e.bl.job = {}
			if is_ship(e):
				e.bl.op = {}


# ---------------------------------------------------------------- charges
static func _throw_step(w: SimWorld, st: Dictionary, e: Dictionary, b: Dictionary) -> void:
	var h: Dictionary = b.thr
	var k := String(h.k)
	var p: Vector2 = h.p
	var t = w.entities.get(int(h.tid)) if int(h.tid) >= 0 else null
	if int(h.tid) >= 0 and t == null:
		b.erase("thr")
		return
	if t != null and t.kind == "unit":
		p = t.pos
		h.p = p
	if h.has("go"):   # the arm swings: the charge leaves the hand a moment later
		if w.tick >= int(h.go):
			b.erase("thr")
			b.ch[k] = int(b.ch.get(k, 1)) - 1
			if int(b.ch[k]) <= 0:
				b.ch.erase(k)
			_release(w, st, e, k, p, t)
		return
	var d := dist(e.pos, t) if t != null else Vector2(e.pos).distance_to(p)
	if d <= float(REACH[k]):
		halt(e)
		e.facing = snappedf((p - Vector2(e.pos)).angle(), 1.0 / 1024.0)
		h.go = w.tick + 10
		act(w, e, "throw", 18)
		return
	if not bool(e.moving) or (w.tick + int(e.id)) % 20 == 0:
		if not go(w, e, Construction.approach_goal(w, e, t) if t != null and t.kind == "building" else p):
			b.erase("thr")


static func _release(w: SimWorld, st: Dictionary, e: Dictionary, k: String, p: Vector2, t) -> void:
	var by := int(e.id)
	var ow := int(e.owner)
	if k == "seeker":
		st.seek.append({"p": Vector2(e.pos), "to": p, "tid": int(t.id) if t != null else -1, "by": by, "ow": ow, "until": w.tick + 12 * TPS, "id": w.tick * 8 + by % 8})
		return
	if k == "breach":
		st.proj.append({"k": "breach", "p": _touch(e.pos, t, p), "from": Vector2(e.pos), "t0": w.tick, "t1": w.tick + 50, "tid": int(t.id) if t != null else -1, "by": by, "ow": ow})
		return
	if k == "thermite":
		st.burn.append({"p": _touch(e.pos, t, p), "tid": int(t.id) if t != null else -1, "until": w.tick + 6 * TPS, "by": by, "ow": ow})
		return
	var fly := 8 + roundi(Vector2(e.pos).distance_to(p) * 2.0)
	st.proj.append({"k": k, "p": p, "from": Vector2(e.pos), "t0": w.tick, "t1": w.tick + fly, "tid": -1, "by": by, "ow": ow})


static func _touch(from: Vector2, t, p: Vector2) -> Vector2:
	if t == null or t.kind != "building":
		return p
	return Vector2(clampf(from.x, float(t.cell.x), float(t.cell.x + int(t.size))), clampf(from.y, float(t.cell.y), float(t.cell.y + int(t.size))))


static func _tick_proj(w: SimWorld, st: Dictionary) -> void:
	if st.proj.is_empty():
		return
	var keep := []
	for q in st.proj:
		if w.tick < int(q.t1):
			keep.append(q)
			continue
		var by := int(q.by)
		var ow := int(q.ow)
		var p: Vector2 = q.p
		match String(q.k):
			"frag":
				fx(w, "frag", p)
				blast(w, by, ow, p, 2.0, 95.0, "artillery")
			"breach":
				fx(w, "breach", p)
				var t = w.entities.get(int(q.tid))
				if t != null:
					hurt(w, src_of(w, by, ow, p), t, 750.0 if t.kind == "building" else 420.0, "artillery")
				blast(w, by, ow, p, 1.5, 70.0, "artillery")
			"emp":
				fx(w, "emp", p)
				emp_at(w, st, ow, p)
			"smoke":
				smoke_at(w, st, p, ow)
			"mis":
				var t = w.entities.get(int(q.tid))
				if t != null:
					fx(w, "hit", t.pos)
					hurt(w, src_of(w, by, ow, q.from), t, float(q.dmg), "at")
	st.proj = keep


static func emp_at(w: SimWorld, st: Dictionary, ow: int, p: Vector2) -> void:
	for u in foes(w, ow):
		var d := Content.unit(String(u.def))
		if not w.entities.has(int(u.id)) or Vector2(u.pos).distance_to(p) > EMP_R:
			continue
		if u.has("comp") or bool(d.get("robotic", false)) or bool(d.get("energy", false)) or String(d.get("faction", "")) == "machine":
			st.emp[int(u.id)] = w.tick + EMP_T
			u.blnf = true
			Movement.stop_path(u)
	for b in SimIndex.of(w, "building"):
		if w.is_enemy(ow, int(b.owner)) and dist(p, b) <= EMP_R:
			b.cd_ticks = EMP_T
			b.cooldown = float(EMP_T) / TPS


static func smoke_at(w: SimWorld, st: Dictionary, p: Vector2, ow: int) -> void:
	st.smoke.append({"p": p, "t0": w.tick, "until": w.tick + SMOKE_T, "ow": ow})
	fx(w, "smoke", p)


## Smoke hides every unit inside it from anyone more than two tiles away.
static func _tick_smoke(w: SimWorld, st: Dictionary) -> void:
	if st.smoke.is_empty() and st.cl.is_empty():
		return
	st.smoke = st.smoke.filter(func(s): return int(s.until) > w.tick)
	if w.tick % 5 != 0:
		return
	var now := {}
	if not st.smoke.is_empty():
		for u in SimIndex.of(w, "unit"):
			if u.has("bl") or not w.entities.has(int(u.id)) or _air(u) or bool(Content.unit(String(u.def)).get("conceal_still", false)):
				continue
			if in_smoke(w, u.pos) and quiet(w, u, TPS):
				hide(w, u, 2.0)
				now[int(u.id)] = 1
	for id in st.cl:
		if not now.has(id):
			var u = w.entities.get(int(id))
			if u != null:
				hide(w, u, 0.0)
	st.cl = now


## Seekers roll to the target on their own and burst against it.
static func _tick_seek(w: SimWorld, st: Dictionary) -> void:
	var keep := []
	for q in st.seek:
		var t = w.entities.get(int(q.tid))
		if t == null:
			t = foe_near(w, int(q.ow), q.p, 7.0)
			if t == null:
				t = foe_building(w, int(q.ow), q.p, 5.0)
			q.tid = int(t.id) if t != null else -1
		var to: Vector2 = t.pos if t != null else q.to
		var p: Vector2 = q.p
		var near := dist(p, t) if t != null else p.distance_to(to)
		if near <= 0.6 or w.tick >= int(q.until):
			fx(w, "seeker", p)
			var src := src_of(w, int(q.by), int(q.ow), p)
			if t != null and near <= 1.2:
				hurt(w, src, t, 240.0, "at")
			blast(w, int(q.by), int(q.ow), p, 1.4, 60.0, "artillery")
			continue
		var step := p + (to - p).normalized() * 0.24
		if not passable(w, step) and (t == null or dist(step, t) > 0.7):
			for a in [0.7, -0.7, 1.4, -1.4]:
				var s2 := p + (to - p).normalized().rotated(a) * 0.24
				if passable(w, s2):
					step = s2
					break
		q.p = step
		keep.append(q)
	st.seek = keep


static func _tick_burn(w: SimWorld, st: Dictionary) -> void:
	var keep := []
	for q in st.burn:
		if w.tick >= int(q.until):
			continue
		var t = w.entities.get(int(q.tid))
		if t != null and t.kind == "unit":
			q.p = t.pos
		if w.tick % 10 == 0 and t != null:
			hurt(w, src_of(w, int(q.by), int(q.ow), q.p), t, 60.0, "energy" if t.kind != "building" else "artillery")
			if w.entities.get(int(q.tid)) == null:
				continue
		keep.append(q)
	st.burn = keep


# ---------------------------------------------------------------- guns the crew fires by itself
static func side_gun(w: SimWorld, e: Dictionary, r: float, dmg: float, air := false, from = null) -> bool:
	var p: Vector2 = e.pos if from == null else from
	var t = foe_near(w, int(e.owner), p, r, air)
	if t == null:
		return false
	var hit: bool = w.rng.chance(0.7 * (0.35 if in_smoke(w, t.pos) else 1.0))
	w.emit("ShotFired", {"shooter": int(e.id), "target": int(t.id), "weapon": "bl_roofhmg", "hit": hit, "from": p, "to": t.pos, "indirect": false})
	if e.kind == "unit":
		e.last_fired_tick = w.tick
	if hit:
		hurt(w, e, t, dmg, "autocannon")
	return true


static func missile(w: SimWorld, st: Dictionary, e: Dictionary, r: float, dmg: float) -> bool:
	var best = null
	var bs := 0.0
	for u in foes(w, int(e.owner)):
		var d := Vector2(u.pos).distance_to(e.pos)
		if d <= r and w.entities.has(int(u.id)) and Damage.armor_of(u) != "infantry" and Fog.enemy_visible(w, int(e.owner), u) and float(u.hp) > bs:
			bs = float(u.hp)
			best = u
	if best == null:
		best = foe_building(w, int(e.owner), e.pos, r)
	if best == null:
		return false
	var fly := 6 + roundi(dist(e.pos, best) * 1.6)
	st.proj.append({"k": "mis", "p": Vector2(best.pos), "from": Vector2(e.pos), "t0": w.tick, "t1": w.tick + fly, "tid": int(best.id), "dmg": dmg, "by": int(e.id), "ow": int(e.owner)})
	e.last_fired_tick = w.tick
	return true


static func _missiles(w: SimWorld, st: Dictionary, e: Dictionary, b: Dictionary, r: float, dmg: float, wait: int) -> void:
	if int(b.mis) > 0 and w.tick >= int(b.mcd) and (w.tick + int(e.id)) % 5 == 0 and not st.emp.has(int(e.id)):
		if missile(w, st, e, r, dmg):
			b.mis = int(b.mis) - 1
			b.mcd = w.tick + wait
			act(w, e, "mis", 16)


static func _fires_moving(w: SimWorld, e: Dictionary) -> void:
	if String(e.order.get("type", "")) == "move" and not bool(e.order.get("bk", false)):
		e.order.bk = true
		SimWorld.Combat.note_bk(w, int(e.id))


# ---------------------------------------------------------------- Nightline, Mastodon, Atlas Blackline truck
static func _carrier(w: SimWorld, st: Dictionary, e: Dictionary, b: Dictionary) -> void:
	var id := int(e.id)
	var n: int = (e.get("cargo", []) as Array).size()
	if n < int(b.cn):
		act(w, e, "unload", 50)
		if b.has("seen"):
			b.seen = w.tick + 20 * TPS
	b.cn = n
	var f := 1.0
	var emp: bool = st.emp.has(id)
	match String(e.def):
		"a_nightline":
			_fires_moving(w, e)
			if bool(b.sil):
				f = 0.6
			if (w.tick + id) % 5 == 0:
				hide(w, e, 4.0 if bool(b.sil) and quiet(w, e, 3 * TPS) else (1.6 if in_smoke(w, e.pos) and quiet(w, e, TPS) else 0.0))
		"a_mastodon":
			_fires_moving(w, e)
			_missiles(w, st, e, b, 12.0, 190.0, 80)
			if not emp and (w.tick + id) % 6 == 0:
				var side := Vector2.from_angle(float(e.facing) + (PI / 2.0 if (w.tick / 6) % 2 == 0 else -PI / 2.0)) * 0.5
				side_gun(w, e, 6.5, 12.0, false, Vector2(e.pos) + side)   # the door guns pick their own targets
		"a_bl_truck":
			_truck(w, st, e, b)
			if int(b.park) > 0:
				f = 0.0
	if not emp:
		speed(e, f)
	if (w.tick + id) % 20 == 0 and int(b.stk) > 0 and not bool(e.moving):
		var r := 5.0 if String(e.def) == "a_bl_truck" and int(b.park) == 2 else 3.2
		for rid in st.ids:
			var u = w.entities.get(int(rid))
			if u == null or not is_robot(u) or int(u.owner) != int(e.owner) or Vector2(u.pos).distance_to(e.pos) > r or int(b.stk) <= 0:
				continue
			if refill(u):
				b.stk = int(b.stk) - 1
				fx(w, "refill", u.pos)
			if String(e.def) == "a_bl_truck" and int(b.park) == 2:
				mend(w, u, 32.0)   # the parked truck's docks also repair
		for u in e.get("cargo", []):
			if int(b.stk) > 0 and refill(u):
				b.stk = int(b.stk) - 1
			if String(e.def) == "a_bl_truck" and float(u.hp) < float(u.max_hp):
				u.hp = minf(float(u.max_hp), float(u.hp) + 32.0)


## The truck looks like any cargo truck until a door opens, it fires, or an enemy comes close.
static func _truck(w: SimWorld, st: Dictionary, e: Dictionary, b: Dictionary) -> void:
	var id := int(e.id)
	if (w.tick + id) % 5 == 0:
		if foe_near(w, int(e.owner), e.pos, 3.0, false, false) != null:
			b.seen = w.tick + 20 * TPS
		if not quiet(w, e, 10):
			b.seen = maxi(int(b.seen), w.tick + 20 * TPS)
		var plain: bool = int(b.seen) <= w.tick and int(b.park) == 0
		hide(w, e, 3.0 if plain else (1.6 if in_smoke(w, e.pos) and quiet(w, e, TPS) else 0.0))
		hold_fire(e, st.emp.has(id) or not (bool(b.open) or int(b.seen) > w.tick or int(b.park) == 2))
	if bool(b.open):
		_fires_moving(w, e)
	if int(b.park) == 1 and w.tick >= int(b.get("pt", 0)):
		b.park = 2
		fx(w, "docked", e.pos, {"owner": int(e.owner)})
	if int(b.park) > 0 and bool(e.moving):
		halt(e)


# ================================================================ the dropship
static func _set_down(w: SimWorld, e: Dictionary) -> bool:
	var p: Vector2 = e.pos
	if not lz_ok(w, p):
		for off in Movement._search_offsets():
			var q := (Vector2(w.cell_of(p) + off) + Vector2(0.5, 0.5))
			if w.in_bounds(w.cell_of(q)) and lz_ok(w, q):
				p = q
				break
	if Vector2(e.pos).distance_to(p) > 0.6:
		e.bl.op = {"how": "wait", "p": p, "ph": "go"}
		e.bl.st = "fly"
		go(w, e, p)
	else:
		halt(e)
		e.bl.st = "land"
	return true


static func _ship(w: SimWorld, st: Dictionary, e: Dictionary, b: Dictionary) -> void:
	var id := int(e.id)
	var home = w.entities.get(int(b.home))
	# height: 0 on the ground, 1 flying; rz lifts it over the building's roof
	var want := 1.0
	if String(b.st) == "land":
		want = 0.0
	elif String(b.st) == "hover":
		want = 0.55
	if String(b.st) != "fly" and bool(e.moving) and String(b.op.get("ph", "")) != "act":
		b.st = "fly"
		want = 1.0
	var alt := float(b.alt)
	alt = move_toward(alt, want, 1.0 / FLY_UP)
	b.alt = snappedf(alt, 0.0001)
	e.air_landed = alt <= 0.02
	speed(e, 0.0 if alt < 0.5 and want >= 1.0 else 1.0)
	b.rz = 0.0
	if home != null:
		var hd := Vector2(e.pos).distance_to(Base14.roof_pos(home))
		b.rz = snappedf(clampf(1.0 - (hd - 5.0) / 6.0, 0.0, 1.0), 0.001)
	if bool(e.air_landed):
		hide(w, e, 1.6 if in_smoke(w, e.pos) and quiet(w, e, TPS) else 0.0)
	_fires_moving(w, e)
	_missiles(w, st, e, b, 11.0, 170.0, 70)
	var op: Dictionary = b.op
	if op.is_empty():
		return
	var p: Vector2 = op.p
	var d := Vector2(e.pos).distance_to(p)
	if String(op.ph) == "go":
		var near := POD_R if String(op.how) == "pods" else 0.7
		if d <= near:
			halt(e)
			op.ph = "act"
			op.t = w.tick
			match String(op.how):
				"land", "wait":
					b.st = "land"
				"jet":
					b.st = "hover"
				"pods":
					e.facing = snappedf((p - Vector2(e.pos)).angle(), 1.0 / 1024.0)
		elif not bool(e.moving) and (w.tick + id) % 10 == 0:
			go(w, e, p)
		return
	var cargo: Array = e.get("cargo", [])
	match String(op.how):
		"wait":
			b.op = {}
		"home":
			Base14.ship_home(w, st, e, b, home)
		"land":
			if alt > 0.02:
				return
			if not cargo.is_empty():
				if (w.tick - int(op.t)) % 5 == 0:
					act(w, e, "unload", 20)
					var tail := Vector2(e.pos) - Vector2.from_angle(float(e.facing)) * 2.2
					var u := take_out(w, e)
					put(w, u, tail)
					w.emit("UnitUnloaded", {"id": int(u.id), "carrier": id, "owner": int(u.owner), "pos": u.pos, "cause": "unload"})
					var k := int(op.get("n", 0))
					op.n = k + 1
					_fan_out(w, u, e.pos, k)
					op.t2 = w.tick + 50
			elif w.tick >= int(op.get("t2", 0)):
				b.op = {}
				if not bool(op.get("stay", false)):
					b.st = "fly"   # everyone is out: it lifts off
		"jet":
			if alt > 0.6:
				return
			if not cargo.is_empty():
				if (w.tick - int(op.t)) % 6 == 0:
					act(w, e, "hover_open", 20)
					var u := take_out(w, e)
					var k := int(op.get("n", 0))
					op.n = k + 1
					var to := _spot(w, e.pos, k)
					st.fall.append({"k": "jet", "us": [u], "from": Vector2(e.pos), "to": to, "t0": w.tick, "t1": w.tick + 34, "ow": int(e.owner)})
					op.t2 = w.tick + 20
			elif w.tick >= int(op.get("t2", 0)):
				b.op = {}
				b.st = "fly"
		"pods":
			if cargo.is_empty() or int(b.pods) <= 0:
				b.op = {}
				return
			if (w.tick - int(op.t)) % 7 == 0:
				act(w, e, "pods", 18)
				b.pods = int(b.pods) - 1
				var us := [take_out(w, e)]
				if not cargo.is_empty():
					us.append(take_out(w, e))
				var k := int(op.get("n", 0))
				op.n = k + 1
				var at := p if k == 0 else p + Vector2.from_angle(TAU * k / 5.0) * 2.4
				st.fall.append({"k": "pod", "us": us, "from": Vector2(e.pos), "to": at, "t0": w.tick, "t1": w.tick + 24, "ow": int(e.owner)})


static func _spot(w: SimWorld, c: Vector2, k: int) -> Vector2:
	var a := 2.399963 * k
	var q := c + Vector2.from_angle(a) * (0.9 + 0.45 * sqrt(float(k)))
	return Vector2(Movement.nearest_free_cell(w, w.cell_of(q), "foot")) + Vector2(0.5, 0.5)


static func _fan_out(w: SimWorld, u: Dictionary, c: Vector2, k: int) -> void:
	var a := 2.399963 * k
	var q := c + Vector2.from_angle(a) * 3.8
	u.order = {"type": "attack_move", "target": q}
	if not Movement.order_path(w, u, q):
		u.order = {"type": "idle"}


## Robots on their jets and pods on their way down.
static func _tick_fall(w: SimWorld, st: Dictionary) -> void:
	st.husk = st.husk.filter(func(h): return int(h.until) > w.tick)
	if st.fall.is_empty():
		return
	var keep := []
	for q in st.fall:
		if w.tick < int(q.t1):
			keep.append(q)
			continue
		if String(q.k) == "pod" and not q.has("open"):
			q.open = true
			q.t1 = w.tick + 16   # the pod stands a moment, then the two robots unfold
			var c := Vector2(Movement.nearest_free_cell(w, w.cell_of(q.to), "foot")) + Vector2(0.5, 0.5)
			q.to = c
			fx(w, "podfall", c)
			blast(w, -1, int(q.ow), c, 1.3, 150.0, "artillery")
			st.husk.append({"p": c, "until": w.tick + 60 * TPS})
			keep.append(q)
			continue
		var i := 0
		for u in q.us:
			put(w, u, Vector2(q.to) + Vector2(0.45 * (1 - 2 * i), 0.3 * i))
			act(w, u, "land", 16)
			w.emit("UnitUnloaded", {"id": int(u.id), "carrier": -1, "owner": int(u.owner), "pos": u.pos, "cause": "drop"})
			i += 1
	st.fall = keep


static func unload_reason(w: SimWorld, c: Dictionary, cmd: Dictionary) -> String:
	if (c.get("cargo", []) as Array).is_empty():
		return "The dropship is empty."
	return _drop_reason(w, c, "land", Vector2(cmd.get("target", c.pos)))


static func unload_order(w: SimWorld, c: Dictionary, cmd: Dictionary) -> void:
	_start_drop(w, c, "land", Vector2(cmd.get("target", c.pos)))


static func _drop_reason(w: SimWorld, c: Dictionary, how: String, p: Vector2) -> String:
	if how == "home":
		var h = w.entities.get(int(c.bl.home))
		if h == null or not h.has("bl"):
			return "Its building is gone."
		return ""
	if not w.in_bounds(w.cell_of(p)):
		return "That is outside the map."
	if how == "wait":
		return ""
	if (c.get("cargo", []) as Array).is_empty():
		return "The dropship is empty. Load robots first."
	if how == "pods" and int(c.bl.pods) <= 0:
		return "Its six pods are used. Return to the building for new ones."
	if how == "land" and not lz_ok(w, p):
		return "The dropship needs open ground there."
	if how != "land" and not passable(w, p):
		return "Robots cannot come down there."
	return ""


static func _start_drop(w: SimWorld, c: Dictionary, how: String, p: Vector2) -> void:
	c.bl.op = {"how": how, "p": p, "ph": "go"}
	if Vector2(c.pos).distance_to(p) > 0.7:
		if String(c.bl.st) != "fly":
			c.bl.st = "fly"
		go(w, c, p)


# ================================================================ commands
static func _sel(w: SimWorld, cmd: Dictionary, defs: Array) -> Array:
	var out := []
	for id in cmd.get("unit_ids", []):
		var e = w.entities.get(int(id))
		if e != null and e.has("bl") and defs.has(String(e.def)):
			out.append(e)
	return out


static func _pt(cmd: Dictionary) -> Vector2:
	var t = cmd.get("target")
	if typeof(t) == TYPE_VECTOR2I:
		return Vector2(t) + Vector2(0.5, 0.5)
	return t if typeof(t) == TYPE_VECTOR2 else Vector2(-1, -1)


static func _throwers(w: SimWorld, cmd: Dictionary) -> Array:
	var k := String(cmd.get("kind", ""))
	return _sel(w, cmd, ["a_blackline"]).filter(func(e): return int(e.bl.ch.get(k, 0)) > 0 and not bool(e.bl.crip) and not e.bl.has("thr"))


static func throw_target(w: SimWorld, fid: int, p: Vector2):
	var u = foe_near(w, fid, p, 1.3, false)
	return u if u != null else foe_building(w, fid, p, 1.0)


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	var t := String(cmd.type)
	if t in ["bl_keep", "bl_guards", "bl_deploy", "bl_rebuild", "bl_tower", "bl_ship"]:
		return Base14.validate(w, cmd)
	if not cmd.has("unit_ids"):
		return "Select a unit first."
	match t:
		"bl_mode":
			if not ["run", "advance", "creep"].has(String(cmd.get("mode", ""))):
				return "Unknown movement."
			return "" if not _sel(w, cmd, ROBOTS).is_empty() else "Select Blackline robots."
		"bl_throw":
			if not KINDS.has(String(cmd.get("kind", ""))):
				return "Unknown charge."
			if _throwers(w, cmd).is_empty():
				return "None of these robots has that charge left. They get new ones at the building, a vehicle or a parked truck."
			if cmd.has("target"):
				var p := _pt(cmd)
				if not w.in_bounds(w.cell_of(p)):
					return "That is outside the map."
				if String(cmd.kind) in ["breach", "thermite"] and throw_target(w, int(cmd.issuer), p) == null:
					return "Point at an enemy building or vehicle."
			return ""
		"bl_loadout":
			if not LOADOUTS.has(String(cmd.get("mix", ""))):
				return "Unknown mix."
			return "" if not _sel(w, cmd, ["a_blackline"]).is_empty() else "Select Blackline robots."
		"bl_pair":
			if not ["mark", "guard"].has(String(cmd.get("role", ""))):
				return "Unknown job."
			return "" if not _sel(w, cmd, ["a_sightline"]).is_empty() else "Select a Sightline."
		"bl_aim":
			return "" if not _sel(w, cmd, ["a_deadline"]).is_empty() else "Select a Deadline."
		"bl_smoke":
			var v := _sel(w, cmd, CARRIERS)
			if v.is_empty():
				return "Select a Blackline vehicle."
			return "" if v.any(func(e): return int(e.bl.smk) > 0) else "No smoke left. It gets more at the building."
		"bl_silent":
			return "" if not _sel(w, cmd, ["a_nightline"]).is_empty() else "Select a Nightline."
		"bl_open", "bl_park":
			var v := _sel(w, cmd, ["a_bl_truck"])
			if v.is_empty():
				return "Select an Atlas Blackline truck."
			if t == "bl_park" and v.all(func(e): return int(e.bl.park) == 2 and not bool(e.bl.hit)):
				return "Hitch the tractor up first."
			return ""
		"bl_unhitch":
			for e in _sel(w, cmd, ["a_bl_truck"]):
				if int(e.bl.park) == 2 and bool(e.bl.hit):
					return ""
			return "Park the truck first."
		"bl_hitch":
			for e in _sel(w, cmd, ["a_bl_tractor"]):
				if _trailer_near(w, e, 60.0) != null:
					return ""
			return "There is no parked trailer to hitch."
		"bl_fire":
			var v := _sel(w, cmd, ["a_mastodon", "a_bl_lifeline", "a_bl_dropship"])
			if v.is_empty():
				return "Select a vehicle with missiles."
			return "" if v.any(func(e): return int(e.bl.mis) > 0) else "No missiles left. It gets more at the building."
		"bl_recover", "bl_sweep", "bl_follow", "bl_return":
			return Base14.lifeline_reason(w, cmd)
		"bl_drop":
			var v := _sel(w, cmd, ["a_bl_dropship"])
			if v.is_empty():
				return "Select a Blackline dropship."
			return _drop_reason(w, v[0], String(cmd.get("how", "land")), _pt(cmd) if cmd.has("target") else Vector2(v[0].pos)) if cmd.has("target") or String(cmd.get("how", "")) == "home" else (_empty_reason(v[0], String(cmd.get("how", "land"))))
		"bl_land":
			return "" if not _sel(w, cmd, ["a_bl_dropship"]).is_empty() else "Select a Blackline dropship."
		"bl_flares":
			var v := _sel(w, cmd, ["a_bl_dropship"])
			if v.is_empty():
				return "Select a Blackline dropship."
			return "" if int(v[0].bl.flr) > 0 else "No flares left. It gets more at the building."
		"bl_store":
			return Base14.store_reason(w, cmd)
		"bl_station", "bl_haul", "bl_fill":
			return Base14.ore_reason(w, cmd)
	return "Unknown Blackline order."


static func _empty_reason(e: Dictionary, how: String) -> String:
	if (e.get("cargo", []) as Array).is_empty():
		return "The dropship is empty. Load robots first."
	if how == "pods" and int(e.bl.pods) <= 0:
		return "Its six pods are used. Return to the building for new ones."
	return ""


static func _trailer_near(w: SimWorld, tr: Dictionary, r: float):
	var best = null
	var bd := r
	for id in state(w).ids:
		var e = w.entities.get(int(id))
		if e != null and String(e.def) == "a_bl_truck" and int(e.owner) == int(tr.owner) and not bool(e.bl.hit):
			var d := Vector2(e.pos).distance_to(tr.pos)
			if d <= bd:
				bd = d
				best = e
	return best


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var t := String(cmd.type)
	var st := state(w)
	if t in ["bl_keep", "bl_guards", "bl_deploy", "bl_rebuild", "bl_tower", "bl_ship"]:
		Base14.apply(w, st, cmd)
		return
	match t:
		"bl_mode":
			for e in _sel(w, cmd, ROBOTS):
				e.bl.mode = String(cmd.mode)
				if String(cmd.mode) != "advance" and bool(e.order.get("bk", false)):
					e.order.erase("bk")
		"bl_throw":
			if not cmd.has("target"):
				return
			var p := _pt(cmd)
			var k := String(cmd.kind)
			var tg = throw_target(w, int(cmd.issuer), p) if k in ["breach", "thermite", "seeker"] else null
			var best = null
			var bd := INF
			for e in _throwers(w, cmd):
				var d := Vector2(e.pos).distance_to(p)
				if d < bd:
					bd = d
					best = e
			if best != null:
				best.bl.thr = {"k": k, "p": p, "tid": int(tg.id) if tg != null else -1}
		"bl_loadout":
			var i := 0
			for e in _sel(w, cmd, ["a_blackline"]):
				e.bl.lo = String(cmd.mix)
				e.bl.slot = i
				i += 1
		"bl_pair":
			for e in _sel(w, cmd, ["a_sightline"]):
				e.bl.role = String(cmd.role)
				e.bl.mk = -1
		"bl_aim":
			for e in _sel(w, cmd, ["a_deadline"]):
				e.bl.aim = clampi(int(cmd.get("part", 0)), 0, 3)
		"bl_smoke":
			for e in _sel(w, cmd, CARRIERS):
				if int(e.bl.smk) > 0:
					e.bl.smk = int(e.bl.smk) - 1
					act(w, e, "smoke", 30)
					var f := float(e.facing)
					smoke_at(w, st, e.pos, int(e.owner))
					smoke_at(w, st, Vector2(e.pos) + Vector2.from_angle(f) * 3.2, int(e.owner))
		"bl_silent":
			for e in _sel(w, cmd, ["a_nightline"]):
				e.bl.sil = not bool(e.bl.sil)
		"bl_open":
			for e in _sel(w, cmd, ["a_bl_truck"]):
				e.bl.open = not bool(e.bl.open)
				if not bool(e.bl.open):
					e.bl.seen = mini(int(e.bl.seen), w.tick + 5 * TPS)
		"bl_park":
			for e in _sel(w, cmd, ["a_bl_truck"]):
				if int(e.bl.park) == 0:
					halt(e)
					e.bl.park = 1
					e.bl.pt = w.tick + 50
				elif bool(e.bl.hit):
					e.bl.park = 0
		"bl_unhitch":
			for e in _sel(w, cmd, ["a_bl_truck"]):
				if int(e.bl.park) == 2 and bool(e.bl.hit):
					e.bl.hit = false
					var q := Vector2(e.pos) + Vector2.from_angle(float(e.facing)) * 2.6
					var uid := w.spawn_unit("a_bl_tractor", int(e.owner), Vector2(Movement.nearest_free_cell(w, w.cell_of(q), "vehicle")) + Vector2(0.5, 0.5))
					var tr: Dictionary = w.entities[uid]
					tr.facing = float(e.facing)
					tr.bl.home = int(e.bl.home)
					tr.bl.tr = int(e.id)
		"bl_hitch":
			for e in _sel(w, cmd, ["a_bl_tractor"]):
				var tl = _trailer_near(w, e, 60.0)
				if tl != null:
					st.haul[int(e.id)] = {"b": int(tl.id), "ph": "hitch", "t": 0}
					e.order = {"type": "bl_haul"}
		"bl_fire":
			for e in _sel(w, cmd, ["a_mastodon", "a_bl_lifeline", "a_bl_dropship"]):
				var n := mini(4, int(e.bl.mis))
				for i in n:
					if missile(w, st, e, 13.0, 170.0):
						e.bl.mis = int(e.bl.mis) - 1
						act(w, e, "mis", 20)
		"bl_recover", "bl_sweep", "bl_follow", "bl_return":
			Base14.lifeline_order(w, cmd)
		"bl_drop":
			var c: Dictionary = _sel(w, cmd, ["a_bl_dropship"])[0]
			var how := String(cmd.get("how", "land"))
			if how == "home":
				var h: Dictionary = w.entities[int(c.bl.home)]
				_start_drop(w, c, "home", Base14.roof_pos(h))
			elif cmd.has("target"):
				_start_drop(w, c, how, _pt(cmd))
		"bl_land":
			for e in _sel(w, cmd, ["a_bl_dropship"]):
				if String(e.bl.st) == "land":
					e.bl.st = "fly"
					e.bl.op = {}
				else:
					e.bl.op = {}
					_set_down(w, e)
		"bl_flares":
			for e in _sel(w, cmd, ["a_bl_dropship"]):
				if int(e.bl.flr) > 0:
					e.bl.flr = int(e.bl.flr) - 1
					e.bl.flu = w.tick + 5 * TPS
					fx(w, "flares", e.pos, {"id": int(e.id)})
		"bl_store":
			Base14.store_order(w, cmd)
		"bl_station", "bl_haul", "bl_fill":
			Base14.ore_order(w, st, cmd)


# ================================================================ calls from other systems (building side)
static func can_produce(w: SimWorld, b: Dictionary, item: String) -> String:
	return Base14.can_produce(w, b, item)


static func line_blocked(w: SimWorld, b: Dictionary, item: String) -> String:
	return Base14.line_blocked(w, b, item)


static func complete(w: SimWorld, b: Dictionary, item: String, p: Dictionary) -> void:
	Base14.complete(w, b, item, p)


static func begin_drop(w: SimWorld, e: Dictionary) -> bool:
	return Base14.begin_drop(w, e)


static func do_drop(w: SimWorld, e: Dictionary) -> void:
	Base14.do_drop(w, e)
