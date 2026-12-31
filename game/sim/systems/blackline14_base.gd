extends RefCounted
## G14 Blackline building (a_blacksite), its rack tower, the weapons works and its ore, and the Lifeline's recovery work.
## Called from blackline14.gd. Building state is b.bl (plain data):
##   ore, wp (spare weapons), wt; racks / wait / dout [{d def, hp, sq}] stored, waiting unarmed, walking out; lost [defs];
##   bodies; gw / gids guards; keep; door (tick it shuts); rf roof picture -1..4, roof {ph, t}; ship (the dropship inside);
##   tower id; alert; gcd roof gun cooldowns

const Movement = preload("res://sim/systems/movement.gd")
const Construction = preload("res://sim/systems/construction.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")

const TPS := 20
const ROBOT_ITEMS := ["a_bl_squad", "a_bl_pair", "a_bl_rebuild"]
const LIMITS := {"a_bl_truck": 2, "a_bl_lifeline": 1, "a_bl_dropship": 1}
const HALL := 4                      # room for vehicles: a Mastodon takes 2, a Nightline 1
const ROOM := {"a_mastodon": 2, "a_nightline": 1}
const CAR_ITEMS := ["a_nightline", "a_mastodon", "a_bl_lifeline", "a_bl_truck", "a_bl_oretruck", "a_bl_oretrailer"]
const TOWER_AT := [[5, -5], [7, -5], [2, -5], [0, -5], [5, 12], [2, 12], [7, 12]]
const ROOF_STEP := 9                 # ticks a roof door picture stays
const GUN_AT := [Vector2(5.6, 5.4), Vector2(5.6, -5.4), Vector2(-5.0, 5.4), Vector2(-5.0, -5.4)]
const WEAPONS := {"a_blackline": 1, "a_deadline": 4, "a_sightline": 1}


static func M():
	return SimWorld.Blackline14


static func R() -> Dictionary:
	return Content.rules().get("bl14", {})


static func init(_w: SimWorld, b: Dictionary) -> void:
	b.bl = {"ore": 0, "wp": int(R().get("spare_start", 18)), "wt": 0, "racks": [], "wait": [], "dout": [], "lost": [], "bodies": 0,
		"gw": 0, "gids": [], "keep": false, "door": 0, "rf": -1, "roof": {}, "ship": null, "tower": -1, "alert": false, "gcd": [0, 0, 0, 0]}
	b.rally = Vector2(b.cell) + Vector2(float(b.size) + 4.0, float(b.size) * 0.5)


static func roof_pos(b: Dictionary) -> Vector2:
	return Vector2(b.pos) + Vector2(1.5, 0.0)


static func door_pos(b: Dictionary) -> Vector2:
	return Vector2(b.cell) + Vector2(float(b.size) + 0.5, float(b.size) * 0.5 + 0.4)


static func car_door(b: Dictionary) -> Vector2:
	return Vector2(b.cell) + Vector2(float(b.size) + 1.0, float(b.size) * 0.5 + 4.2)


## The weapons works block as a small building of its own (what ore carriers drive up to).
static func works(b: Dictionary) -> Dictionary:
	var q: Array = Content.rects(String(b.def), b.cell, int(b.size))[3]
	return {"id": int(b.id), "cell": q[0], "size": int(q[1]), "pos": Vector2(q[0]) + Vector2(q[1], q[1]) * 0.5, "kind": "building", "def": b.def}


static func tower_of(w: SimWorld, b: Dictionary):
	var t = w.entities.get(int(b.bl.tower))
	return t if t != null and t.kind == "building" else null


static func rack_room(w: SimWorld, b: Dictionary) -> int:
	var t = tower_of(w, b)
	return int(R().get("rack_max", 48)) + (int(R().get("tower_racks", 192)) if t != null and bool(t.built) else 0)


static func powered(w: SimWorld, b: Dictionary) -> bool:
	var f: Dictionary = w.factions[int(b.owner)]
	return int(f.power_use) <= int(f.power_prod)


# ================================================================ limits and the assembly line
static func _count(w: SimWorld, b: Dictionary, item: String) -> int:
	var n: int = M().alive_of(w, int(b.id), item)
	for q in b.queue:
		if String(q.item) == item:
			n += 1
	if item == "a_bl_dropship" and (b.bl.ship != null or not (b.bl.roof as Dictionary).is_empty() and b.bl.roof.has("new")):
		n += 1
	return n


static func can_produce(w: SimWorld, b: Dictionary, item: String) -> String:
	if not b.has("bl"):
		return ""
	if item == "a_bl_rebuild":
		return "Use Rebuild lost robots"
	if LIMITS.has(item) and _count(w, b, item) >= int(LIMITS[item]):
		return "this building already has its %d (another only when one is destroyed)" % int(LIMITS[item])
	if ROOM.has(item):
		var used := 0
		for k in ROOM:
			used += _count(w, b, String(k)) * int(ROOM[k])
		if used + int(ROOM[item]) > HALL:
			return "the vehicle hall is full (2 Mastodons, or 4 Nightlines, or a mix)"
	return ""


static func line_blocked(_w: SimWorld, b: Dictionary, item: String) -> String:
	if not ROBOT_ITEMS.has(item):
		return ""
	if (b.bl.wait as Array).size() + 6 > int(R().get("wait_max", 36)):
		return "Waiting area full: the weapons works needs ore"
	return ""


static func complete(w: SimWorld, b: Dictionary, item: String, p: Dictionary) -> void:
	var fid := int(b.owner)
	var f: Dictionary = w.factions[fid]
	var bl: Dictionary = b.bl
	var ids := []
	if item == "a_bl_dropship":
		bl.roof = {"ph": "open", "t": w.tick, "new": true}
		f.stats.trained += 1
	elif CAR_ITEMS.has(item):
		var u := _spawn_car(w, b, item)
		ids.append(int(u.id))
		f.stats.trained += 1
	else:
		var sq: int = M().new_squad(w)
		var defs: Array = p.spawns
		if item == "a_bl_rebuild":
			defs = []
			var n: int = mini(6, maxi(1, int(bl.get("rbn", [1]).pop_front() if not (bl.get("rbn", []) as Array).is_empty() else 1)))
			for i in n:
				defs.append("a_blackline")
		for d in defs:
			bl.wait.append({"d": String(d), "sq": sq, "hp": 1.0})   # built without a weapon: it takes one at the end of the line
		f.stats.trained += defs.size()
	w.emit("ProductionCompleted", {"building_id": int(b.id), "item": item, "unit_ids": ids, "owner": fid})


static func _spawn_car(w: SimWorld, b: Dictionary, def: String) -> Dictionary:
	var p := car_door(b)
	var c := Movement.nearest_free_cell(w, w.cell_of(p), "vehicle")
	var uid := w.spawn_unit(def, int(b.owner), Vector2(c) + Vector2(0.5, 0.5))
	var u: Dictionary = w.entities[uid]
	u.bl.home = int(b.id)
	u.facing = 0.0
	b.bl.door = w.tick + 4 * TPS
	M().go(w, u, Vector2(b.rally) + Vector2(0.0, 2.0))
	return u


static func _make(w: SimWorld, b: Dictionary, q: Dictionary, p: Vector2) -> Dictionary:
	var uid := w.spawn_unit(String(q.d), int(b.owner), p)
	var u: Dictionary = w.entities[uid]
	u.bl.home = int(b.id)
	u.squad = int(q.sq)
	u.hp = snappedf(float(u.max_hp) * clampf(float(q.hp), 0.05, 1.0), 1.0 / 1024.0)
	u.facing = 0.0
	return u


# ================================================================ the building's own tick
static func tick(w: SimWorld, st: Dictionary, b: Dictionary) -> void:
	var bl: Dictionary = b.bl
	var id := int(b.id)
	var on := powered(w, b)
	# --- weapons works: ore in, weapons out
	if on and int(bl.wp) < int(R().get("spare_max", 48)) and (int(bl.ore) >= int(R().get("weapon_ore", 10)) or w.factions[int(b.owner)].has("unlimited")):   # an Unlimited player's works never stops for ore
		bl.wt = int(bl.wt) + 1
		if int(bl.wt) >= roundi(float(R().get("weapon_s", 2.5)) * TPS):
			bl.wt = 0
			bl.ore = maxi(0, int(bl.ore) - int(R().get("weapon_ore", 10)))
			bl.wp = int(bl.wp) + 1
	# --- arms hand weapons to waiting robots, one every half second
	if w.tick % 10 == 0 and not (bl.wait as Array).is_empty():
		var q: Dictionary = bl.wait[0]
		var need := int(WEAPONS.get(String(q.d), 1))
		if int(bl.wp) >= need:
			bl.wp = int(bl.wp) - need
			bl.wait.pop_front()
			if bool(bl.keep) and (bl.racks as Array).size() < rack_room(w, b):
				bl.racks.append(q)
			else:
				bl.dout.append(q)
	# --- out through the blast door (the pair comes up on its own floor lift beside it)
	if not (bl.dout as Array).is_empty():
		if int(bl.door) <= w.tick:
			bl.dt = w.tick + 16
		bl.door = w.tick + 2 * TPS
		if w.tick >= int(bl.get("dt", 0)) and w.tick % 6 == 0:
			_walk_out(w, b, bl.dout.pop_front())
	# --- racks repair and charge what they hold
	if w.tick % 20 == 0:
		for q in bl.racks:
			q.hp = minf(1.0, float(q.hp) + (0.05 if on else 0.01))
	if (w.tick + id) % 20 == 0:
		_service(w, st, b, on)
		_guards(w, b)
	_tower_build(w, b)
	_guns(w, st, b, on)
	_roof(w, st, b)


static func _walk_out(w: SimWorld, b: Dictionary, q: Dictionary) -> void:
	var pair := String(q.d) != "a_blackline"
	var p := door_pos(b) + (Vector2(0.4, 1.6) if pair else Vector2(0, 0))
	var c := Movement.nearest_free_cell(w, w.cell_of(p), "foot")
	var u := _make(w, b, q, p if w.cell_of(p) == c else Vector2(c) + Vector2(0.5, 0.5))
	if q.has("post"):
		u.bl.post = q.post
		b.bl.gids.append(int(u.id))
		M().go(w, u, q.post)
		return
	if q.has("into"):
		var s = w.entities.get(int(q.into))
		if s != null and SimWorld.Transport.can_carry(s, u) == "":
			SimWorld.Transport.order_board(w, u, s)
			return
	if pair:
		for oid in M().state(w).ids:
			var o = w.entities.get(int(oid))
			if o != null and int(o.id) != int(u.id) and int(o.squad) == int(u.squad) and o.bl.has("mate") and int(o.bl.mate) < 0 and String(o.def) != String(u.def) and int(o.owner) == int(u.owner):
				o.bl.mate = int(u.id)
				u.bl.mate = int(o.id)
	var k := int(b.bl.get("wk", 0))
	b.bl.wk = (k + 1) % 6
	var slot := Vector2(b.rally) + Vector2(float(k % 2) * 1.1 - 0.5, float(k / 2) * 1.1 - 1.1)
	if u.bl.has("slot"):
		u.bl.slot = k
		u.bl.ch = M()._mix(u.bl)
	M().go(w, u, slot)


## Repairs, new rounds, power, charges, fuel, missiles, pods for everything Blackline beside the building or its tower.
static func _service(w: SimWorld, st: Dictionary, b: Dictionary, on: bool) -> void:
	if not on:
		return
	var fid := int(b.owner)
	var tw = tower_of(w, b)
	for id in st.ids:
		var e = w.entities.get(int(id))
		if e == null or int(e.owner) != fid or (bool(e.moving) and M().is_robot(e)):
			continue
		var near: bool = M().wall_dist(e.pos, b) <= 3.5 or (tw != null and bool(tw.built) and M().wall_dist(e.pos, tw) <= 3.5)
		if not near or (M().is_ship(e) and not bool(e.get("air_landed", false))):
			continue
		M().mend(w, e, 14.0 if M().is_robot(e) else 32.0)
		if M().is_robot(e):
			if M().refill(e):
				_upkeep(w, fid, 1)
				M().fx(w, "refill", e.pos)
		else:
			resupply(w, e)


static func _upkeep(w: SimWorld, fid: int, n: int) -> void:
	var c := {"credits": 3 * n, "ammo": 2 * n}
	if w.can_afford(fid, c) == "":
		w.spend(fid, c, "blackline_upkeep")


static func resupply(_w: SimWorld, e: Dictionary) -> void:
	var d := Content.unit(String(e.def))
	if e.has("ammo"):
		e.ammo = int(d.get("ammo_max", 0))
	if e.has("fuel"):
		e.fuel = float(d.get("fuel_max", 0))
	var full := {"a_nightline": {"smk": 3, "stk": 24}, "a_mastodon": {"mis": 8, "smk": 2, "stk": 36}, "a_bl_truck": {"smk": 3, "stk": 60},
		"a_bl_lifeline": {"mis": 6}, "a_bl_dropship": {"mis": 8, "flr": 3, "pods": 6}}
	for k in full.get(String(e.def), {}):
		e.bl[k] = full[String(e.def)][k]


# ---------------------------------------------------------------- guards
static func post_of(b: Dictionary, i: int) -> Vector2:
	var c := Vector2(b.cell)
	var s := float(b.size)
	var at := [Vector2(s + 2.5, 2.0), Vector2(s + 2.5, s - 1.0), Vector2(s * 0.5, s + 2.0), Vector2(s * 0.5, -1.5), Vector2(s + 2.5, s * 0.5 + 2.4),
		Vector2(1.0, s + 2.0), Vector2(1.0, -1.5), Vector2(-7.0, -1.5), Vector2(-5.0, s + 2.0), Vector2(s + 1.5, -1.5)]
	return c + at[i % at.size()]


static func _guards(w: SimWorld, b: Dictionary) -> void:
	var bl: Dictionary = b.bl
	bl.gids = bl.gids.filter(func(i): return w.entities.has(int(i)) and w.entities[int(i)].bl.has("post"))
	var coming := 0
	for q in bl.dout:
		if q.has("post"):
			coming += 1
	var n: int = (bl.gids as Array).size() + coming
	if n < int(bl.gw):
		var used := []
		for i in bl.gids:
			used.append(w.entities[int(i)].bl.post)
		for q in bl.dout:
			if q.has("post"):
				used.append(q.post)
		for i in bl.racks.size():
			var r: Dictionary = bl.racks[i]
			if String(r.d) == "a_blackline" and float(r.hp) >= 0.6:
				for k in 10:
					if not used.has(post_of(b, k)):
						r.post = post_of(b, k)
						break
				bl.racks.remove_at(i)
				bl.dout.append(r)
				break
	elif (bl.gids as Array).size() > int(bl.gw):
		var u: Dictionary = w.entities[int(bl.gids.back())]
		u.bl.erase("post")
		u.bl.sto = int(b.id)


## A robot on its way back into the racks.
static func store_step(w: SimWorld, _st: Dictionary, e: Dictionary, bl: Dictionary) -> void:
	var b = w.entities.get(int(bl.sto))
	if b == null or not b.has("bl"):
		bl.erase("sto")
		return
	var p := door_pos(b)
	if Vector2(e.pos).distance_to(p) <= 1.6:
		if (b.bl.racks as Array).size() >= rack_room(w, b):
			bl.erase("sto")
			return
		b.bl.door = w.tick + TPS
		b.bl.racks.append({"d": String(e.def), "sq": int(e.squad), "hp": float(e.hp) / float(e.max_hp)})
		M().state(w).ids.erase(int(e.id))
		M().stow(w, e)
		return
	if not bool(e.moving) and (w.tick + int(e.id)) % 10 == 0:
		if not M().go(w, e, p):
			bl.erase("sto")


# ---------------------------------------------------------------- the rack tower
static func tower_spot(w: SimWorld, b: Dictionary) -> Vector2i:
	var d := Content.building("a_bl_racktower")
	for o in TOWER_AT:
		var c: Vector2i = b.cell + Vector2i(int(o[0]), int(o[1]))
		if Construction._ground_error(w, int(b.owner), "a_bl_racktower", d, c, Vector2i(int(d.size), int(d.size))) == "":
			return c
	return Vector2i(-1, -1)


static func _tower_build(w: SimWorld, b: Dictionary) -> void:
	var t = tower_of(w, b)
	if t == null or bool(t.built):
		return
	var dt := SimWorld.DT / float(Content.building("a_bl_racktower").build_time)
	t.progress = 1.0 if Construction.instant(w) else minf(1.0, float(t.progress) + dt)
	t.hp = minf(float(t.max_hp), float(t.hp) + dt * float(t.max_hp) * 0.9)
	if float(t.progress) >= 1.0:
		Construction._finish(w, t)


# ---------------------------------------------------------------- roof guns, missile and drone defence
static func _guns(w: SimWorld, st: Dictionary, b: Dictionary, on: bool) -> void:
	var bl: Dictionary = b.bl
	if (w.tick + int(b.id)) % 10 == 0:
		bl.alert = on and M().foe_near(w, int(b.owner), b.pos, 17.0, true) != null
	if not bool(bl.alert):
		return
	for i in 4:
		if w.tick < int(bl.gcd[i]):
			continue
		bl.gcd[i] = w.tick + 6
		M().side_gun(w, b, 10.0, 20.0, true, Vector2(b.pos) + GUN_AT[i])
	if w.tick % 60 == 0:
		var t = M().foe_near(w, int(b.owner), b.pos, 16.0, true)
		if t != null and bool(Content.unit(String(t.def)).get("is_air", false)):
			st.proj.append({"k": "mis", "p": Vector2(t.pos), "from": Vector2(b.pos), "t0": w.tick, "t1": w.tick + 16, "tid": int(t.id), "dmg": 120.0, "by": int(b.id), "ow": int(b.owner)})


# ---------------------------------------------------------------- the roof doors, the lift and the dropship
static func _roof(w: SimWorld, st: Dictionary, b: Dictionary) -> void:
	var bl: Dictionary = b.bl
	var r: Dictionary = bl.roof
	if r.is_empty():
		return
	var k := (w.tick - int(r.t)) / ROOF_STEP
	match String(r.ph):
		"open":
			bl.rf = mini(k, 4)
			if k < 5:
				return
			if r.has("new"):
				var uid := w.spawn_unit("a_bl_dropship", int(b.owner), roof_pos(b))
				var s: Dictionary = w.entities[uid]
				s.bl.home = int(b.id)
				_on_roof(w, s)
				r.erase("new")
				r.lift = uid
			elif r.has("out") and bl.ship != null:
				var s2: Dictionary = bl.ship
				bl.ship = null
				st.ids[int(s2.id)] = 1
				s2.pos = roof_pos(b)
				SimWorld.Transport._reinsert(w, [s2])
				w.cache.erase("transport")
				M().HotState.touch(w, int(s2.id))
				_on_roof(w, s2)
				r.erase("out")
				r.lift = int(s2.id)
			r.ph = "wait"
			r.t = w.tick
		"wait":
			bl.rf = 4
			var s = w.entities.get(int(r.get("lift", -1)))
			if s != null and w.tick - int(r.t) == 30:
				s.bl.st = "fly"
				s.bl.op = {}
			if s != null and w.tick - int(r.t) == 62:
				M().go(w, s, Vector2(b.rally) + Vector2(3.0, 0.0))
			if w.tick - int(r.t) > 90 and not bool(r.get("land", false)):
				r.ph = "shut"
				r.t = w.tick
			elif w.tick - int(r.t) > 600:
				r.ph = "shut"   # the ship never came
				r.t = w.tick
		"shut":
			bl.rf = 4 - mini(k, 5)
			if k >= 5:
				bl.rf = -1
				bl.roof = {}


static func _on_roof(w: SimWorld, s: Dictionary) -> void:
	s.bl.alt = 0.0
	s.bl.st = "land"
	s.bl.op = {}
	s.bl.rz = 1.0
	s.air_landed = true
	s.facing = 0.0
	Movement.stop_path(s)
	s.order = {"type": "idle"}


## The dropship is over the roof: the doors open, it comes down and goes inside.
static func ship_home(w: SimWorld, st: Dictionary, e: Dictionary, b: Dictionary, home) -> void:
	if home == null:
		b.op = {}
		return
	var bl: Dictionary = home.bl
	if (bl.roof as Dictionary).is_empty():
		bl.roof = {"ph": "open", "t": w.tick, "land": true}
		return
	if int(bl.rf) >= 4 and String(b.st) != "land":
		b.st = "land"
		e.facing = 0.0
		b.op.t = w.tick
		return
	if String(b.st) == "land" and float(b.alt) <= 0.02 and w.tick - int(b.op.t) > 40 and bl.ship == null:
		for u in e.get("cargo", []):   # its robots walk into the racks
			if (bl.racks as Array).size() < rack_room(w, home):
				bl.racks.append({"d": String(u.def), "sq": int(u.squad), "hp": float(u.hp) / float(u.max_hp)})
				st.ids.erase(int(u.id))
		e.cargo = []
		w.cache.erase("transport")
		b.op = {}
		e.hp = e.max_hp
		resupply(w, e)
		st.ids.erase(int(e.id))
		M().stow(w, e)
		bl.ship = e
		bl.roof = {"ph": "shut", "t": w.tick}


# ================================================================ building commands
static func validate(w: SimWorld, cmd: Dictionary) -> String:
	if not cmd.has("building_id"):
		return "Select a Blackline building."
	var b: Dictionary = w.entities[int(cmd.building_id)]
	if not b.has("bl"):
		return "Select a Blackline building."
	if not bool(b.built):
		return "The building is still under construction."
	var bl: Dictionary = b.bl
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"bl_keep":
			return ""
		"bl_guards":
			var n := int(cmd.get("n", 1))
			if n > 0 and int(bl.gw) >= int(R().get("guards_max", 10)):
				return "Ten guards is the most."
			if n > 0 and (bl.racks as Array).is_empty() and (bl.gids as Array).size() <= int(bl.gw):
				return "Guards come from the racks. Store some robots first."
			return "" if n > 0 or int(bl.gw) > 0 else "There are no guards out."
		"bl_deploy":
			for q in bl.racks:
				if float(q.hp) >= 0.6:
					return ""
			return "No ready robots in the racks."
		"bl_rebuild":
			if (bl.lost as Array).is_empty() and int(bl.bodies) <= 0:
				return "No robots of this building have been lost."
			if b.queue.size() >= 5:
				return "The production queue is full (5)."
			return w.can_afford(fid, rebuild_cost(b))
		"bl_tower":
			if tower_of(w, b) != null:
				return "This building already has its rack tower."
			if tower_spot(w, b).x < 0:
				return "There is no free ground for the tower beside the building."
			return w.can_afford(fid, Content.building("a_bl_racktower").cost)
		"bl_ship":
			if bl.ship == null:
				return "No dropship inside. Build one, or send yours home."
			if String(cmd.get("act", "")) == "load":
				if (bl.ship.get("cargo", []) as Array).size() >= 24:
					return "The dropship is full (24)."
				for q in bl.racks:
					if String(q.d) == "a_blackline" and float(q.hp) >= 0.6:
						return ""
				return "No ready robots in the racks."
			if not (bl.roof as Dictionary).is_empty():
				return "The roof is moving."
			return "" if powered(w, b) else "The roof lift has no power."
	return "Unknown Blackline order."


static func rebuild_n(b: Dictionary) -> int:
	return mini(6, (b.bl.lost as Array).size())


static func rebuild_cost(b: Dictionary) -> Dictionary:
	var n := maxi(1, rebuild_n(b))
	var cheap := mini(n, int(b.bl.bodies))
	var full: Dictionary = R().get("rebuild_cost", {})
	var part: Dictionary = R().get("field_cost", {})
	var out := {}
	for k in full:
		out[k] = int(full[k]) * (n - cheap) + int(part.get(k, 0)) * cheap
	return out


static func apply(w: SimWorld, _st: Dictionary, cmd: Dictionary) -> void:
	var b: Dictionary = w.entities[int(cmd.building_id)]
	var bl: Dictionary = b.bl
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"bl_keep":
			bl.keep = not bool(bl.keep)
		"bl_guards":
			bl.gw = clampi(int(bl.gw) + int(cmd.get("n", 1)), 0, int(R().get("guards_max", 10)))
		"bl_deploy":
			var n := int(cmd.get("n", 6))
			var sq: int = M().new_squad(w)
			var keep := []
			for q in bl.racks:
				if n > 0 and float(q.hp) >= 0.6:
					q.sq = sq
					bl.dout.append(q)
					n -= 1
				else:
					keep.append(q)
			bl.racks = keep
		"bl_rebuild":
			var c := rebuild_cost(b)
			var n := maxi(1, rebuild_n(b))
			if not w.spend(fid, c, "bl_rebuild"):
				return
			bl.bodies = maxi(0, int(bl.bodies) - n)
			for i in mini(n, (bl.lost as Array).size()):
				bl.lost.pop_back()
			if not bl.has("rbn"):
				bl.rbn = []
			bl.rbn.append(n)
			b.queue.append({"item": "a_bl_rebuild", "progress": 0.0, "paid": {"credits": int(c.get("credits", 0)), "salvage": int(c.get("salvage", 0)), "ore": int(c.get("ore", 0))}})
		"bl_tower":
			var spot := tower_spot(w, b)
			if spot.x < 0 or not w.spend(fid, Content.building("a_bl_racktower").cost, "bl_tower"):
				return
			bl.tower = w.spawn_building("a_bl_racktower", fid, spot, false)
			w.entities[int(bl.tower)].bl_main = int(b.id)
			w.emit("ConstructionStarted", {"building_id": int(bl.tower), "def": "a_bl_racktower", "owner": fid})
		"bl_ship":
			if String(cmd.get("act", "")) == "load":
				var s: Dictionary = bl.ship
				if not s.has("cargo"):
					s.cargo = []
				var room := mini(6, 24 - (s.cargo as Array).size())
				var keep := []
				for q in bl.racks:
					if room > 0 and String(q.d) == "a_blackline" and float(q.hp) >= 0.6:
						var u := _make(w, b, q, roof_pos(b))
						u.squad = int(q.sq)
						M().stow(w, u)
						s.cargo.append(u)
						room -= 1
					else:
						keep.append(q)
				bl.racks = keep
			else:
				bl.roof = {"ph": "open", "t": w.tick, "out": true}


static func nearest_site(w: SimWorld, fid: int, p: Vector2):
	var best = null
	var bd := INF
	for id in M().state(w).sites:
		var b = w.entities.get(int(id))
		if b != null and int(b.owner) == fid and bool(b.built):
			var d: float = p.distance_to(b.pos)
			if d < bd:
				bd = d
				best = b
	return best


static func store_reason(w: SimWorld, cmd: Dictionary) -> String:
	var v: Array = M()._sel(w, cmd, M().ROBOTS)
	if v.is_empty():
		return "Select Blackline robots."
	var b = nearest_site(w, int(cmd.issuer), v[0].pos)
	if b == null:
		return "You have no Blackline building."
	return "" if (b.bl.racks as Array).size() < rack_room(w, b) else "The racks are full. The rack tower holds 192 more."


static func store_order(w: SimWorld, cmd: Dictionary) -> void:
	for e in M()._sel(w, cmd, M().ROBOTS):
		var b = nearest_site(w, int(cmd.issuer), e.pos)
		if b != null:
			e.bl.erase("post")
			e.bl.sto = int(b.id)
			M().go(w, e, door_pos(b))


# ================================================================ ore for the weapons works
static func _nearest_ore(w: SimWorld, p: Vector2):
	var best = null
	var bd := INF
	for r in SimIndex.of(w, "resource"):
		if String(r.res) == "ore" and int(r.amount) > 0 and SimIndex.alive(w, r):
			var d := p.distance_to(r.pos)
			if d < bd:
				bd = d
				best = r
	return best


static func ore_reason(w: SimWorld, cmd: Dictionary) -> String:
	var fid := int(cmd.issuer)
	var g := []
	var c := []
	for id in cmd.unit_ids:
		var e = w.entities.get(int(id))
		var d := Content.unit(String(e.def))
		if bool(d.get("can_gather", false)):
			g.append(e)
		if int(d.get("carry_capacity", 0)) > 0:
			c.append(e)
	var any: Array = g if String(cmd.type) != "bl_haul" else c
	if any.is_empty():
		return "Select a unit that carries ore."
	if String(cmd.type) == "bl_fill":
		if _trailer(w, fid, any[0].pos) == null:
			return "You have no Atlas ore trailer to fill."
	elif nearest_site(w, fid, any[0].pos) == null:
		return "You have no Blackline building."
	if String(cmd.type) == "bl_haul":
		if _source(w, fid, any[0].pos) == null:
			return "You need a Headquarters, a Logistics Depot or an ore bin to load from."
		return ""
	if _nearest_ore(w, any[0].pos) == null:
		return "There is no ore left in the ground."
	return ""


static func _trailer(w: SimWorld, fid: int, p: Vector2):
	var best = null
	var bd := INF
	for id in M().state(w).ids:
		var e = w.entities.get(int(id))
		if e != null and String(e.def) == "a_bl_oretrailer" and int(e.owner) == fid and p.distance_to(e.pos) < bd:
			bd = p.distance_to(e.pos)
			best = e
	return best


## Where stored ore is loaded: the ore bin (fast) before a Headquarters or depot.
static func _source(w: SimWorld, fid: int, p: Vector2):
	var best = null
	var bd := INF
	for b in SimIndex.of(w, "building"):
		if int(b.owner) == fid and bool(b.built) and SimIndex.alive(w, b) and bool(Content.building(String(b.def)).get("deposit", false)):
			var d := p.distance_to(b.pos) - (40.0 if String(b.def) == "a_bl_orebin" else 0.0)
			if d < bd:
				bd = d
				best = b
	return best


static func ore_order(w: SimWorld, st: Dictionary, cmd: Dictionary) -> void:
	var fid := int(cmd.issuer)
	for id in cmd.unit_ids:
		var e: Dictionary = w.entities[int(id)]
		var d := Content.unit(String(e.def))
		st.haul.erase(int(id))
		if String(cmd.type) == "bl_haul":
			if int(d.get("carry_capacity", 0)) > 0:
				var b = nearest_site(w, fid, e.pos)
				st.haul[int(id)] = {"b": int(b.id), "ph": "dst" if int(e.carry.amt) > 0 and String(e.carry.res) == "ore" else "src", "t": 0}
				Movement.stop_path(e)
				e.order = {"type": "bl_haul"}
				if e.has("bl"):
					e.bl.fill = false
			continue
		if not bool(d.get("can_gather", false)):
			continue
		var r = _nearest_ore(w, e.pos)
		if r == null:
			continue
		SimWorld.Gather.apply_command(w, {"type": "gather", "issuer": fid, "unit_ids": [int(id)], "target_id": int(r.id)})
		if String(cmd.type) == "bl_station":
			e.bl_works = int(nearest_site(w, fid, e.pos).id)
		else:
			var t: Dictionary = _trailer(w, fid, e.pos)
			e.bl_trl = int(t.id)
			t.bl.fill = true
			st.haul.erase(int(t.id))
			if Vector2(t.pos).distance_to(r.pos) > 6.0:   # the trailer parks beside the ore
				M().go(w, t, Vector2(r.pos) + (Vector2(t.pos) - Vector2(r.pos)).normalized() * 3.4)


## Gather hook: a full load goes to the weapons works or the ore trailer instead of the Headquarters.
static func begin_drop(w: SimWorld, e: Dictionary) -> bool:
	if String(e.carry.res) != "ore":
		return false
	if e.has("bl_trl"):
		var t = w.entities.get(int(e.bl_trl))
		if t != null and t.has("bl") and bool(t.bl.fill):
			_to(e, "trl", int(t.id))
			return true
		if t == null:
			e.erase("bl_trl")
	if e.has("bl_works"):
		var b = w.entities.get(int(e.bl_works))
		if b == null or not b.has("bl"):
			e.erase("bl_works")
		elif int(b.bl.ore) < int(R().get("ore_max", 600)):
			_to(e, "works", int(b.id))
			return true
	return false


static func _to(e: Dictionary, k: String, id: int) -> void:
	e.order.phase = "to_drop"
	e.order.drop_id = id
	e.order.bl = k
	e.order.erase("bt")
	e.nav_for = -1
	e.nav_wait = 0
	Construction.stop_moving(e)


static func do_drop(w: SimWorld, e: Dictionary) -> void:
	var o: Dictionary = e.order
	var t = w.entities.get(int(o.drop_id))
	if t == null or not t.has("bl") or (String(o.bl) == "trl" and (not bool(t.bl.fill) or int(t.carry.amt) >= 120)):
		if t != null and String(o.bl) == "trl":
			return   # the trailer is away: wait here with the load
		o.erase("bl")
		SimWorld.Gather._begin_drop(w, e)
		return
	var works_b: bool = String(o.bl) == "works"
	var near: bool
	if works_b:
		var wb := works(t)
		near = Construction.footprint_dist(e.pos, wb.cell, int(wb.size)) <= 1.5
		if not near:
			Construction.approach(w, e, wb)
	else:
		near = Vector2(e.pos).distance_to(t.pos) <= 3.0
		if not near:
			Construction.approach_point(w, e, int(t.id), t.pos)
	if not near:
		return
	Construction.stop_moving(e)
	if not o.has("bt"):
		o.bt = w.tick + (24 if e.has("bl") else 6)
		if e.has("bl"):
			M().act(w, e, "tip" if works_b else "belt", 24)
			e.facing = snappedf((Vector2(works(t).pos if works_b else t.pos) - Vector2(e.pos)).angle(), 1.0 / 1024.0)
		return
	if w.tick < int(o.bt):
		return
	var amt := int(e.carry.amt)
	if works_b:
		_give(w, t, amt, e)
	else:
		t.carry = {"res": "ore", "amt": mini(120, int(t.carry.amt) + amt)}
		w.emit("Delivered", {"unit_id": int(e.id), "res": "ore", "amt": amt})
		if int(t.carry.amt) >= 120:
			t.bl.fill = false
			var b = nearest_site(w, int(t.owner), t.pos)
			if b != null:
				M().state(w).haul[int(t.id)] = {"b": int(b.id), "ph": "dst", "t": 0, "back": Vector2(t.pos)}
				t.order = {"type": "bl_haul"}
	e.carry = {"res": "", "amt": 0}
	o.erase("bl")
	o.erase("bt")
	o.phase = "to_res"
	e.nav_for = -1


static func _give(w: SimWorld, b: Dictionary, amt: int, e: Dictionary) -> void:
	b.bl.ore = mini(int(R().get("ore_max", 600)), int(b.bl.ore) + amt)
	w.emit("Delivered", {"unit_id": int(e.id), "res": "ore", "amt": amt})
	M().fx(w, "ore", works(b).pos, {"amt": amt, "owner": int(b.owner)})


## Hauling stored ore from the Headquarters, a depot or the ore bin to the weapons works, over and over.
static func haul(w: SimWorld, st: Dictionary, id: int) -> void:
	var h: Dictionary = st.haul[id]
	var e = w.entities.get(id)
	if e == null or String(e.order.get("type", "")) != "bl_haul":
		st.haul.erase(id)
		return
	if String(h.ph) == "hitch":
		var tl = w.entities.get(int(h.b))
		if tl == null or bool(tl.bl.hit):
			st.haul.erase(id)
			e.order = {"type": "idle"}
			return
		if Vector2(e.pos).distance_to(tl.pos) <= 3.4:
			tl.bl.hit = true
			st.haul.erase(id)
			st.ids.erase(id)
			w.entities.erase(id)
			SimWorld.Transport._invalidate(w)
			return
		Construction.approach_point(w, e, int(tl.id), tl.pos)
		return
	if String(h.ph) == "back":
		if Vector2(e.pos).distance_to(h.back) <= 1.5:
			st.haul.erase(id)
			Construction.make_idle(e)
			e.bl.fill = true
			return
		Construction.approach_point(w, e, -7, h.back)
		return
	var b = w.entities.get(int(h.b))
	if b == null or not b.has("bl"):
		st.haul.erase(id)
		Construction.make_idle(e)
		return
	var cap := int(Content.unit(String(e.def)).get("carry_capacity", 10))
	if String(h.ph) == "src":
		var s = _source(w, int(e.owner), e.pos)
		if s == null:
			return
		if Construction.footprint_dist(e.pos, s.cell, int(s.size)) > 1.6:
			h.t = 0
			Construction.approach(w, e, s)
			return
		Construction.stop_moving(e)
		h.t = int(h.t) + 1
		if int(h.t) < (40 if String(s.def) == "a_bl_orebin" else 20 + cap):
			return
		var have := int(w.factions[int(e.owner)].stock.get("ore", 0))
		var amt := mini(cap, mini(have, int(R().get("ore_max", 600)) - int(b.bl.ore)))
		if amt < mini(cap, 10):
			h.t = 0   # nothing to haul yet: it waits at the source
			return
		if w.spend(int(e.owner), {"ore": amt}, "bl_haul"):
			e.carry = {"res": "ore", "amt": amt}
			h.ph = "dst"
			h.t = 0
			e.nav_for = -1
		return
	var wb := works(b)
	if Construction.footprint_dist(e.pos, wb.cell, int(wb.size)) > 1.6:
		h.t = 0
		Construction.approach(w, e, wb)
		return
	Construction.stop_moving(e)
	h.t = int(h.t) + 1
	if int(h.t) == 1 and e.has("bl"):
		M().act(w, e, "tip", 40)
	if int(h.t) < (40 if e.has("bl") else 8):
		return
	_give(w, b, int(e.carry.amt), e)
	e.carry = {"res": "", "amt": 0}
	h.t = 0
	h.ph = "back" if h.has("back") else "src"
	e.nav_for = -1


# ================================================================ the Lifeline
static func _car(w: SimWorld, cmd: Dictionary) -> Array:
	return M()._sel(w, cmd, ["a_bl_lifeline"])


static func lifeline_reason(w: SimWorld, cmd: Dictionary) -> String:
	var v := _car(w, cmd)
	if v.is_empty():
		return "Select a Lifeline."
	match String(cmd.type):
		"bl_recover":
			if not cmd.has("target"):
				return "" if _fallen(w, v[0], v[0].pos, 40.0) != null else "There is no fallen or crippled robot within reach."
			return "" if _fallen(w, v[0], M()._pt(cmd), 2.0) != null else "Point at a fallen or crippled Blackline robot."
		"bl_return":
			return "" if nearest_site(w, int(cmd.issuer), v[0].pos) != null else "You have no Blackline building."
	return ""


static func lifeline_order(w: SimWorld, cmd: Dictionary) -> void:
	for e in _car(w, cmd):
		var p: Vector2 = M()._pt(cmd) if cmd.has("target") else Vector2(e.pos)
		e.bl.jt = 0
		match String(cmd.type):
			"bl_recover":
				var t = _fallen(w, e, p, 2.0 if cmd.has("target") else 40.0)
				e.bl.job = {"m": "one", "tid": int(t.id) if t != null else -1, "p": p}
			"bl_sweep":
				e.bl.job = {"m": "sweep", "p": p, "tid": -1}
			"bl_follow":
				var best = null
				var bd := 3.0 if cmd.has("target") else INF
				for id in M().state(w).ids:
					var u = w.entities.get(int(id))
					if u != null and int(u.owner) == int(e.owner) and int(u.id) != int(e.id) and Vector2(u.pos).distance_to(p) < bd and not M()._air(u):
						bd = Vector2(u.pos).distance_to(p)
						best = u
				if best != null:
					e.bl.job = {"m": "follow", "f": int(best.id), "tid": -1}
			"bl_return":
				e.bl.job = {"m": "ret", "tid": -1}


static func _fallen(w: SimWorld, e: Dictionary, p: Vector2, r: float):
	var best = null
	var bd := r
	var full: bool = (e.bl.rk as Array).size() >= 4
	for id in M().state(w).ids:
		var u = w.entities.get(int(id))
		if u != null and int(u.owner) == int(e.owner) and u.bl.has("crip") and bool(u.bl.crip) and p.distance_to(u.pos) <= bd:
			bd = p.distance_to(u.pos)
			best = u
	if not full:
		for x in SimIndex.of(w, "wreck"):
			if w.entities.has(int(x.id)) and M().ROBOTS.has(String(x.def)) and int(x.from_owner) == int(e.owner) and p.distance_to(x.pos) <= bd:
				bd = p.distance_to(x.pos)
				best = x
	return best


static func lifeline(w: SimWorld, st: Dictionary, e: Dictionary, b: Dictionary) -> void:
	var id := int(e.id)
	M()._fires_moving(w, e)
	M()._missiles(w, st, e, b, 10.0, 150.0, 100)
	if (w.tick + id) % 5 == 0:
		M().hide(w, e, 1.6 if M().in_smoke(w, e.pos) and M().quiet(w, e, TPS) else 0.0)
	if String(b.act) == "work" and (w.tick + id) % 7 == 0:
		M().side_gun(w, e, 6.0, 10.0)   # its two sentries cover the work
	var job: Dictionary = b.job
	# robots that can walk to it are repaired beside it
	if (w.tick + id) % 20 == 0 and not bool(e.moving):
		for rid in st.ids:
			var u = w.entities.get(int(rid))
			if u != null and M().is_robot(u) and int(u.owner) == int(e.owner) and Vector2(u.pos).distance_to(e.pos) <= 2.6 and float(u.hp) < float(u.max_hp):
				M().mend(w, u, 12.0)
				if String(b.act) == "":
					M().act(w, e, "work", 20)
	_field_build(w, e, b)
	if job.is_empty():
		return
	if String(job.m) == "ret":
		var h = nearest_site(w, int(e.owner), e.pos)
		if h == null:
			b.job = {}
			return
		if M().wall_dist(e.pos, h) <= 3.0:
			M().halt(e)
			h.bl.bodies = int(h.bl.bodies) + (b.rk as Array).size() + int(b.pcs) / 2
			for d in b.rk:
				if not (h.bl.lost as Array).has(d):
					h.bl.lost.append(d)
			b.rk = []
			b.pcs = 0
			b.job = {}
			M().act(w, e, "work", 30)
			return
		if not bool(e.moving) and (w.tick + id) % 10 == 0:
			M().go(w, e, car_door(h))
		return
	var t = w.entities.get(int(job.tid)) if int(job.tid) >= 0 else null
	if t != null and t.kind == "unit" and not bool(t.bl.get("crip", false)):
		t = null
	if t == null:
		job.tid = -1
		b.jt = 0
		if String(job.m) == "one":
			b.job = {}
			return
		if (w.tick + id) % 10 == 0:
			var c: Vector2 = e.pos
			var r := 7.0
			if String(job.m) == "sweep":
				c = job.p
				r = 9.0
			var x = _fallen(w, e, c, r)
			if x != null:
				job.tid = int(x.id)
			elif String(job.m) == "sweep":
				if Vector2(e.pos).distance_to(job.p) > 3.0:
					if not bool(e.moving):
						M().go(w, e, job.p)
				else:
					b.job = {}
			else:
				var f = w.entities.get(int(job.f))
				if f == null:
					b.job = {}
				elif Vector2(e.pos).distance_to(f.pos) > 4.0:
					M().go(w, e, f.pos)
				elif bool(e.moving) and Vector2(e.pos).distance_to(f.pos) < 2.5:
					M().halt(e)
		return
	if Vector2(e.pos).distance_to(t.pos) > 2.0:
		if not bool(e.moving) or (w.tick + id) % 40 == 0:
			if not M().go(w, e, t.pos):
				job.tid = -1
				if String(job.m) == "one":
					b.job = {}
		return
	if bool(e.moving):
		M().halt(e)
	b.jt = int(b.jt) + 1
	if String(b.act) != "work":
		M().act(w, e, "work", 64)
	if int(b.jt) < 60:
		return
	b.jt = 0
	job.tid = -1
	if t.kind == "unit":
		t.hp = snappedf(float(t.max_hp) * 0.65, 1.0 / 1024.0)
		M().HotState.touch(w, int(t.id))
		M().refill(t)
		M().fx(w, "refill", t.pos)
	else:
		if st.pcs.has(int(t.id)):
			st.pcs.erase(int(t.id))
			b.pcs = int(b.pcs) + 1
			if int(b.pcs) >= 2 and (b.rk as Array).size() < 4:
				b.pcs = int(b.pcs) - 2
				b.rk.append("a_blackline")   # two lots of pieces make one new robot
		else:
			b.rk.append(String(t.def))
		w.entities.erase(int(t.id))   # each wreck counts once
		SimWorld.Transport._invalidate(w)
		M().fx(w, "body", t.pos, {"id": int(t.id)})
	if String(job.m) == "one":
		b.job = {}


## Rebuilds the bodies on its racks in the field, for part of the price, while no enemy is near.
static func _field_build(w: SimWorld, e: Dictionary, b: Dictionary) -> void:
	if (b.rk as Array).is_empty() or bool(e.moving) or String(b.job.get("m", "")) == "ret" or int(b.job.get("tid", -1)) >= 0:
		return
	if int(b.rb) == 0:
		b.rb = w.tick + 9 * TPS
		return
	if (w.tick + int(e.id)) % 20 == 0:
		M().act(w, e, "work", 22)
	if w.tick < int(b.rb):
		return
	b.rb = 0
	if M().foe_near(w, int(e.owner), e.pos, 7.0) != null:
		return
	if not w.spend(int(e.owner), R().get("field_cost", {}), "bl_field_rebuild"):
		return
	var d: String = b.rk.pop_front()
	var p := Vector2(e.pos) - Vector2.from_angle(float(e.facing)) * 1.8
	var c := Vector2(Movement.nearest_free_cell(w, w.cell_of(p), "foot")) + Vector2(0.5, 0.5)
	var uid := w.spawn_unit(d, int(e.owner), c)
	var u: Dictionary = w.entities[uid]
	u.bl.home = int(b.home)
	u.hp = snappedf(float(u.max_hp) * 0.7, 1.0 / 1024.0)
	u.facing = float(e.facing)
	var h = w.entities.get(int(b.home))
	if h != null and h.has("bl"):
		(h.bl.lost as Array).erase(d)
	M().fx(w, "rebuilt", c, {"id": uid, "owner": int(e.owner)})
