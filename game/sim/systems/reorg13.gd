extends RefCounted
## G13 slice 7 TPL-03: split, merge, transfer and refit of companies (CONTRACTS_S7 section 7.7), and who is alive below ground (in_bunker).
## Split, merge and transfer happen in one tick and move what there is: units with their experience and orders, elements, platoons (Ops groups), replacements
## on order with what was paid for them. No unit is created or lost and no money changes hands. Companies.form_from_units is never called here: it makes officers.
##   company.line13  [{tick, what "split"|"merge"|"transfer", other, name, n}]: the last REORG.line changes; n elements came (above 0) or went (below 0).
##   company.lost13  {gid: losses of that platoon}: what a split takes along of company.losses. Written with the first loss while design13 is on.
##   company.staff13 [uid]: officers without a post (the second captain after a merge). They serve as members of a platoon and are in no element.
##   group.stand13   uid of the soldier who leads the platoon only because a split made its lieutenant a captain; he steps back when a captain is free again.
## sys_state.reorg13 {ver 1, next, jobs {jid {id, owner, company, bunker, did, base, name, packs, back, members {uid phase}, info {uid {..}}, n, done, lost, why}}}:
##   made with the first company refit. packs and name are copies: changing or deleting the design changes nothing. closing: true after a cancel, while those
##   inside still come up. phase "up" (leaves another bunker) > "go" (drives there, waits outside) > "in" (goes down) > "shop" (Retrofit13 has it) > "out" (comes
##   up again) > "done" | "lost" | "skip". info: home (cell where it stood), tries, outside (it came from outside), ordered, ok, why.
##   Every LOOK ticks, jobs and vehicles in ascending order; integer rules only.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Transport = preload("res://sim/systems/transport.gd")
const Construction = preload("res://sim/systems/construction.gd")
const CS7 = preload("res://sim/systems/content13_s7.gd")

const KEY := "reorg13"
const LOOK := 10         # ticks between two looks at a company refit. PROVISIONAL
const TRIES := 3         # orders to drive to the bunker, or into its lift, before a vehicle is left out. PROVISIONAL
const NEAR := 9.0        # tiles from the entrance from which the lift takes a vehicle (Understrike11._nearby_vehicles)
const RINGS := [4, 8]    # rings around the entrance where the waiting ones stand, clear of the lift's own ring. PROVISIONAL
const LIVE := ["up", "go", "in", "shop", "out"]

const NOT_YOURS := "That is not one of your companies."
const KEEP_ONE := "The company must keep at least one platoon."
const CHOOSE := "Choose at least one platoon of this company."
const NAME_WORDS := "Give the company a name of 1 to 24 letters."
const NO_LEADER := "No lieutenant or soldier of these platoons can take command."
const NO_SOLDIERS := "These platoons have no soldiers left to form a company."
const ON_MISSION := "Platoon %d is on a mission: cancel it first."
const CONFUSED := "The company is confused. Wait until its new captain has taken over."
const TWO := "Choose two different companies."
const TOO_MANY := "Together they would have %d elements; %d are allowed."
const TOO_MANY_ORDERED := "Together they would have %d elements with the replacements on order; %d are allowed."
const ARMY_ONE := "The army would have only one company left: disband it first."
const THERE := "The platoon already belongs there."
const NO_PLATOON := "The company would have no platoon left: merge the companies instead."
const PLATOON := "Choose a platoon of one of your companies."
const PLAN := "%s follows plan %d: cancel the plan first."
const AI_LED := "%s is led by the AI commander in slot %d: take it back first."
const REFITTING := "%s is being refitted: cancel that refit first."
const NO_SHOP := "Choose a bunker with a Workshop."
const NO_BASE := "No vehicle of this company is a %s."
const ALREADY := "This company is already being refitted."
const ALL_HAVE := "Every %s of this company already has these packages."
const GONE_JOB := "That refit is finished or gone."

const TAKEN := "You gave it another order."
const NO_WAY := "It finds no way to the bunker."
const NO_LIFT := "The %s cannot use the bunker lift."
const ABOARD := "The %s is aboard a transport: unload it first."
const AWAY := "The %s is on a trip."
const LEFT := "It left the bunker."
const CANCELLED := "Its refit was cancelled."
const BUNKER_LOST := "The bunker is no longer yours."
const DRIVING := "On its way to the bunker."
const FIGHTING := "It is fighting."
const OUTSIDE := "Waiting outside until the Workshop has a place."
const FULL_FLOORS := "Waiting outside: the lift needs a floor without vehicles."
const RIDING := "On the lift."
const LIFT_BUSY := "Waiting for the lift."


# ================================================================ who is alive below ground
## {unit id: unit} of all that a bunker, a lift, a link, a train or a hangar holds, with what rides in them; for the drones in a UGV Bay and the Juggernaut in
## its Hangar {}. Empty without design13. Counted anew at every call: units go in and out within a tick, a set kept over it would call them dead.
static func inside(w: SimWorld) -> Dictionary:
	var out := {}
	if not SimWorld.Design13.on(w):
		return out
	var net: Dictionary = w.sys_state.network13
	for id in net.bunkers:
		var entrance: Dictionary = w.entities.get(id, {})
		for floor in entrance.get("understrike_floors", []):
			_hold(floor.get("vehicles", []), out)
		_hold(entrance.get("understrike_lift", {}).get("units", []), out)
		_hold(U.bunked_infantry(entrance), out)
	for tid in net.trips:
		_hold([net.trips[tid].get("unit", {})], out)
	_hold(SimWorld.Network13.Rail13.rider_units(w), out)
	_hold(SimWorld.Network13.AirWing13.units_below(w), out)
	for uid in SimWorld.Strike13.indoors(w):
		if not out.has(uid):
			out[uid] = {}
	return out


static func _hold(units: Array, out: Dictionary) -> void:
	for unit in units:
		if (unit as Dictionary).is_empty():
			continue
		out[int(unit.id)] = unit
		var cargo = unit.get("cargo", [])
		if cargo is Dictionary:   # a freight carrier: {goods, vehicle}
			cargo = [cargo.get("vehicle", {})]
		_hold(cargo.filter(func(u): return u is Dictionary), out)


## True while this unit is in a bunker, on a lift or in a link of its side: alive, though not on the map (Companies._alive, Ops.prune; only with design13 on).
## seen: one dictionary for all questions of one pass, so that the bunkers are looked through once.
static func in_bunker(w: SimWorld, uid: int, seen := {}) -> bool:
	return SimWorld.Design13.on(w) and _seen(w, seen).has(uid)


static func _seen(w: SimWorld, seen: Dictionary) -> Dictionary:
	if not seen.has("ids"):
		seen.ids = inside(w)
	return seen.ids


## A living unit wherever it is: on the map, aboard a transport or below ground; {} when it is gone.
static func unit_of(w: SimWorld, uid: int, seen := {}) -> Dictionary:
	if w.entities.has(uid):
		return w.entities[uid] if String(w.entities[uid].kind) == "unit" else {}
	var at := Transport.carrier_of(w, uid)
	if at >= 0:
		for u in unit_of(w, at, seen).get("cargo", []):
			if u is Dictionary and int(u.id) == uid:
				return u
	return _seen(w, seen).get(uid, {})


# ================================================================ companies: reading
static func _sorted(d: Dictionary) -> Array:
	var ids: Array = d.keys()
	ids.sort()
	return ids


static func _companies(w: SimWorld) -> Dictionary:
	return w.sys_state.get("companies", {}).get("companies", {})


static func _groups(w: SimWorld) -> Dictionary:
	return w.sys_state.get("ops", {}).get("groups", {})


static func _own(w: SimWorld, fid: int, cid: int) -> Dictionary:
	var c: Dictionary = _companies(w).get(cid, {})
	return c if int(c.get("owner", -1)) == fid else {}


## The platoon an element serves in: the one with most of its people (the player may have put them under another lieutenant), else the one it was dealt to.
static func platoon_of(w: SimWorld, c: Dictionary, el: Dictionary) -> int:
	var best := -1
	var most := 0
	var all := _plats(w, c)
	for gid in all:
		var g: Dictionary = _groups(w)[gid]
		var n := 0
		for uid in el.units:
			if (int(g.officer) == int(uid) or (g.members as Array).has(int(uid))):
				n += 1
		if n > most or (n > 0 and n == most and gid == int(el.platoon)):
			best = gid
			most = n
	if best >= 0:
		return best
	if all.has(int(el.platoon)):
		return int(el.platoon)
	return all[0] if not all.is_empty() else -1


## Replacements on order for these platoons of a company (all of the company when gids is null).
static func _refills(w: SimWorld, cid: int, gids = null) -> Array:
	return (w.sys_state.get("companies", {}).get("refill", []) as Array).filter(func(r): return int(r.company) == cid and (gids == null or gids.has(int(r.platoon))))


## Its platoons that are there: Companies drops the others a little later.
static func _plats(w: SimWorld, c: Dictionary) -> Array:
	return (c.platoons as Array).map(func(gid): return int(gid)).filter(func(gid): return _groups(w).has(gid))


static func _elements(w: SimWorld, c: Dictionary, gids: Array) -> Array:
	return (c.elements as Array).filter(func(el): return gids.has(platoon_of(w, c, el)))


# ================================================================ orders
## Network13.validate_command for the reorg13_* orders: side and field types are checked, and for reorg13_refit that building_id is an own bunker.
static func validate(w: SimWorld, cmd: Dictionary) -> String:
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"reorg13_split":
			return split_error(w, fid, cmd.company_id, cmd.platoons, cmd.name)
		"reorg13_merge":
			return merge_error(w, fid, cmd.company_id, cmd.to_company)
		"reorg13_transfer":
			return transfer_error(w, fid, cmd.platoon_id, cmd.to_company)
		"reorg13_refit":
			return refit_error(w, fid, cmd.company_id, cmd.building_id, cmd.design_id)
		"reorg13_cancel":
			var job: Dictionary = _jobs(w).get(cmd.job_id, {})
			return "" if int(job.get("owner", -1)) == fid and not job.has("closing") else GONE_JOB
	return "Unknown company order."


static func apply(w: SimWorld, cmd: Dictionary) -> void:
	match String(cmd.type):
		"reorg13_split":
			_split(w, _companies(w)[cmd.company_id], cmd.platoons, String(cmd.name).strip_edges())
		"reorg13_merge":
			_merge(w, _companies(w)[cmd.company_id], _companies(w)[cmd.to_company])
		"reorg13_transfer":
			_transfer(w, cmd.platoon_id, _companies(w)[cmd.to_company])
		"reorg13_refit":
			_refit(w, cmd)
		"reorg13_cancel":
			_cancel(w, _jobs(w)[cmd.job_id])


## "" or why these platoons cannot become a company of their own. An empty name is allowed: the company is then named after the old one.
static func split_error(w: SimWorld, fid: int, cid: int, platoons: Array, name := "") -> String:
	var c := _own(w, fid, cid)
	if c.is_empty():
		return NOT_YOURS
	var all := _plats(w, c)
	if all.all(func(gid): return platoons.has(gid)):
		return KEEP_ONE
	if platoons.is_empty() or not platoons.all(func(gid): return all.has(gid)):
		return CHOOSE
	if name.strip_edges() != "" and not SimWorld.Design13.plain_name(name):
		return NAME_WORDS
	var gids := all.filter(func(gid): return platoons.has(gid))
	var lead := _next_captain(w, c, gids, {})
	if int(lead.uid) < 0:
		return NO_LEADER
	if gids.all(func(gid): return gid == int(lead.gid) and _groups(w)[gid].members.is_empty()):
		return NO_SOLDIERS
	var err := _platoons_error(w, c, gids)
	return err if err != "" else _tied(w, c, gids, _joins_army(w, c) < 0)


static func merge_error(w: SimWorld, fid: int, cid: int, to_id: int) -> String:
	var c := _own(w, fid, cid)
	var to := _own(w, fid, to_id)
	if c.is_empty() or to.is_empty():
		return NOT_YOURS
	if cid == to_id:
		return TWO
	var err := _size_error(w, to, (c.elements as Array).size(), _refills(w, cid).size())
	if err == "":
		err = _platoons_error(w, c, _plats(w, c))
	if err == "" and _confused(w, to):
		err = CONFUSED
	if err == "" and _left_in_army(w, c) < int(SimWorld.Companies.rules().get("army_min", 2)):
		err = ARMY_ONE
	return err if err != "" else _tied(w, c, _plats(w, c), int(c.army) != int(to.army))


static func transfer_error(w: SimWorld, fid: int, gid: int, to_id: int) -> String:
	var c := _own(w, fid, int(_groups(w).get(gid, {}).get("parent_company", -1)))
	if c.is_empty() or not _plats(w, c).has(gid):
		return PLATOON
	var to := _own(w, fid, to_id)
	if to.is_empty():
		return NOT_YOURS
	if int(c.id) == to_id:
		return THERE
	if _plats(w, c).size() < 2:
		return NO_PLATOON
	var err := _size_error(w, to, _elements(w, c, [gid]).size(), _refills(w, int(c.id), [gid]).size())
	if err == "":
		err = _platoons_error(w, c, [gid])
	if err == "" and _confused(w, to):
		err = CONFUSED
	return err if err != "" else _tied(w, c, [gid], int(c.army) != int(to.army))


static func _confused(w: SimWorld, c: Dictionary) -> bool:
	return int(c.get("confused_until", 0)) > w.tick


static func _platoons_error(w: SimWorld, c: Dictionary, gids: Array) -> String:
	for gid in gids:
		if not (_groups(w)[gid].mission as Dictionary).is_empty():
			return ON_MISSION % gid
	return CONFUSED if _confused(w, c) else ""


## Replacements on order count: they arrive as elements of the company they are ordered for.
static func _size_error(w: SimWorld, to: Dictionary, elements: int, refills: int) -> String:
	var cap := int(SimWorld.Companies.rules().get("element_cap", 45))
	var ordered := refills + _refills(w, int(to.id)).size()
	var n := elements + (to.elements as Array).size() + ordered
	return "" if n <= cap else (TOO_MANY if ordered == 0 else TOO_MANY_ORDERED) % [n, cap]


## Companies its army keeps when this one goes; a number that is always enough when it is in none.
static func _left_in_army(w: SimWorld, c: Dictionary) -> int:
	var army: Dictionary = w.sys_state.companies.armies.get(int(c.army), {})
	return 1000 if army.is_empty() else (army.companies as Array).size() - 1


## The army that a company split off from this one joins, -1 for none.
static func _joins_army(w: SimWorld, c: Dictionary) -> int:
	var army: Dictionary = w.sys_state.companies.armies.get(int(c.army), {})
	return int(army.id) if not army.is_empty() and (army.companies as Array).size() < int(SimWorld.Companies.rules().get("army_max", 4)) else -1


## "" or what else holds these platoons in their company: a plan drawn for it, an AI commander, a refit. leaves_army: they would leave their army's plan too.
static func _tied(w: SimWorld, c: Dictionary, gids: Array, leaves_army: bool) -> String:
	var fid := int(c.owner)
	for p in SimWorld.Plans.plans_of(w, fid, true):
		var id := int(p.formation.get("id", -1))
		match String(p.formation.get("kind", "")):
			"company":
				if id == int(c.id):
					return PLAN % [c.name, int(p.id)]
			"platoon":
				if gids.has(id):
					return PLAN % ["Platoon %d" % id, int(p.id)]
			"army":
				if leaves_army and id == int(c.army):
					return PLAN % [c.name, int(p.id)]
	var slots: Dictionary = w.sys_state.get("ai_cmd", {}).get("slots", {}).get(fid, {})
	for k in _sorted(slots):
		if (slots[k].get("spec", {}).get("companies", []) as Array).has(int(c.id)):
			return AI_LED % [c.name, int(k) + 1]
	return REFITTING % c.name if not job_of(w, int(c.id)).is_empty() else ""


# ================================================================ split, merge, transfer
## Who leads the platoons when they go: {uid, gid}: the first living lieutenant (gid his platoon), else the first living soldier (gid -1), uid -1 = nobody.
static func _next_captain(w: SimWorld, c: Dictionary, gids: Array, seen: Dictionary) -> Dictionary:
	for gid in gids:
		var uid := int(_groups(w)[gid].officer)
		if uid != int(c.captain) and not unit_of(w, uid, seen).is_empty():
			return {"uid": uid, "gid": gid}
	for el in _elements(w, c, gids):
		for uid in el.units:
			if int(uid) != int(c.captain) and not unit_of(w, int(uid), seen).is_empty():
				return {"uid": int(uid), "gid": -1}
	return {"uid": -1, "gid": -1}


static func _split(w: SimWorld, c: Dictionary, platoons: Array, name: String) -> void:
	var st: Dictionary = w.sys_state.companies
	var gids := _plats(w, c).filter(func(gid): return platoons.has(gid))   # in the company's own order, each once
	var seen := {}
	var lead := _next_captain(w, c, gids, seen)
	var cid := int(st.next_cid)
	st.next_cid = cid + 1
	var tname := String(SimWorld.Companies.template(w, int(c.owner), String(c.template)).get("name", "Company"))
	var to := {"id": cid, "owner": int(c.owner), "template": String(c.template), "name": name if name != "" else "%s %d" % [tname, cid],
		"size": String(c.size), "captain": int(lead.uid), "platoons": [], "refill": bool(c.refill), "army": -1, "losses": 0,
		"elements": [], "next_eid": int(c.next_eid), "confused_until": 0, "hq": int(c.hq)}
	st.companies[cid] = to
	var n := _move(w, c, to, gids, false, seen)
	for gid in gids:   # the losses of these platoons go with them
		var lost := int(c.get("lost13", {}).get(gid, 0))
		if lost > 0:
			to.losses = int(to.losses) + lost
			c.losses = int(c.losses) - lost
			_count_lost(to, gid, lost)
			c.lost13.erase(gid)
	if c.has("lost13") and (c.lost13 as Dictionary).is_empty():
		c.erase("lost13")
	_command(w, to, int(lead.uid), int(lead.gid), seen)
	var aid := _joins_army(w, c)
	if aid >= 0:
		to.army = aid
		st.armies[aid].companies.append(cid)
	var auto: Dictionary = w.sys_state.get(SimWorld.Flow71.KEY, {}).get("co", {})   # its automatic supply goes on as it was
	if auto.has(SimWorld.Flow71._k(int(c.id))):
		auto[SimWorld.Flow71._k(cid)] = auto[SimWorld.Flow71._k(int(c.id))]
	_done(w, "split", c, to, n)


static func _merge(w: SimWorld, c: Dictionary, to: Dictionary) -> void:
	var st: Dictionary = w.sys_state.companies
	var seen := {}
	var cap := int(c.captain)
	var gids := _plats(w, c)
	var n := _move(w, c, to, gids, true, seen)
	to.losses = int(to.losses) + int(c.losses)
	for gid in _sorted(c.get("lost13", {})):
		_count_lost(to, int(gid), int(c.lost13[gid]))
	var e := unit_of(w, cap, seen)
	if not e.is_empty():
		_second_captain(w, to, e, gids, seen)
	if st.armies.has(int(c.army)):
		(st.armies[int(c.army)].companies as Array).erase(int(c.id))
	st.companies.erase(int(c.id))
	_done(w, "merge", c, to, n)


static func _transfer(w: SimWorld, gid: int, to: Dictionary) -> void:
	var c: Dictionary = _companies(w)[int(_groups(w)[gid].parent_company)]
	_done(w, "transfer", c, to, _move(w, c, to, [gid], false, {}))


static func _count_lost(c: Dictionary, gid: int, n: int) -> void:
	if not c.has("lost13"):
		c.lost13 = {}
	c.lost13[gid] = int(c.lost13.get(gid, 0)) + n


## Moves platoons with all that belongs to them; everything (merge) also those without a platoon and the captain. Returns the number of elements moved.
## The captain and the lieutenants of the platoons that stay never go with a squad they once came from: they leave it. A squad whose people serve under two
## lieutenants goes with most of them.
static func _move(w: SimWorld, c: Dictionary, to: Dictionary, gids: Array, everything: bool, seen: Dictionary) -> int:
	var groups := _groups(w)
	var home := {}   # element id -> platoon, as it was before anything moved
	for el in c.elements:
		home[int(el.id)] = platoon_of(w, c, el)
	c.platoons = _plats(w, c)
	var all: Array = c.platoons.duplicate()
	var stay := all.filter(func(gid): return not gids.has(gid))
	var fresh := (to.elements as Array).is_empty() and int(to.next_eid) == int(c.next_eid)   # a new company keeps the numbers of the elements
	var leads := {}   # leaders and the side they are on: true = they go
	for gid in all:
		leads[int(groups[gid].officer)] = gids.has(gid)
	leads[int(c.captain)] = everything
	var keep: Array = []
	var moved := 0
	for el in c.elements:
		var gid := int(home[int(el.id)])
		var goes := everything or gids.has(gid)
		var rest: Array = (el.units as Array).filter(func(uid): return bool(leads.get(int(uid), goes)) == goes)
		if rest.is_empty() and goes:   # nobody but the captain himself: the element is his and stays
			goes = false
			gid = stay[0]
			rest = el.units
			el.platoon = gid
		if rest.size() != (el.units as Array).size():
			for uid in el.units:
				if not rest.has(uid):
					unit_of(w, int(uid), seen).erase("element")
			el.units = rest
		if not goes:
			keep.append(el)
			_under(w, el, gid, stay, all, seen)
			continue
		if not fresh:
			el.id = int(to.next_eid)
			to.next_eid = int(to.next_eid) + 1
		el.platoon = gid
		for uid in el.units:
			var e := unit_of(w, int(uid), seen)
			if not e.is_empty():
				e.company = int(to.id)
				e.element = int(el.id)
				if e.has("platoon"):
					e.platoon = gid
		_under(w, el, gid, gids, all, seen)
		to.elements.append(el)
		moved += 1
	c.elements = keep
	var staff: Array = c.get("staff13", [])
	for uid in staff.duplicate():
		if everything or gids.any(func(gid): return (groups[gid].members as Array).has(int(uid)) or int(groups[gid].officer) == int(uid)):
			staff.erase(uid)
			_add_staff(to, int(uid))
	if staff.is_empty():
		c.erase("staff13")
	for gid in gids:
		var g: Dictionary = groups[gid]
		g.parent_company = int(to.id)
		(c.platoons as Array).erase(gid)
		to.platoons.append(gid)
		for uid in [g.officer] + (g.members as Array):
			var e := unit_of(w, int(uid), seen)
			if not e.is_empty():
				e.company = int(to.id)
				e.platoon = gid
	for r in w.sys_state.companies.refill:
		if int(r.company) == int(c.id) and (everything or gids.has(int(r.platoon))):
			r.company = int(to.id)
	return moved


## The people of an element serve under its platoon `gid`, or at least under one on the same side of the cut (`side`): never under a lieutenant of the other company.
static func _under(w: SimWorld, el: Dictionary, gid: int, side: Array, all: Array, seen: Dictionary) -> void:
	var groups := _groups(w)
	for uid in el.units:
		var there := -1
		for k in all:
			if (groups[k].members as Array).has(int(uid)):
				there = k
		if there >= 0 and not side.has(there):
			(groups[there].members as Array).erase(int(uid))
			(groups[gid].members as Array).append(int(uid))
			var e := unit_of(w, int(uid), seen)
			if not e.is_empty():
				e.platoon = gid


## `uid` becomes captain as in Companies._promote, without its confusion and blow to morale. gid: the platoon he led, which its next member takes over.
static func _command(w: SimWorld, c: Dictionary, uid: int, gid: int, seen: Dictionary) -> void:
	var groups := _groups(w)
	var e := unit_of(w, uid, seen)
	c.captain = uid
	e.rank_role = "captain"
	e.company = int(c.id)
	e.erase("platoon")
	_drop_staff(c, uid)
	for k in c.platoons:
		(groups[int(k)].members as Array).erase(uid)
	if gid < 0:
		return
	var g: Dictionary = groups[gid]
	g.erase("stand13")
	var next := -1
	for on_map in [true, false]:   # one who can take orders first
		for m in g.members:
			if next < 0 and (w.entities.has(int(m)) if on_map else not unit_of(w, int(m), seen).is_empty()):
				next = int(m)
	if next < 0:
		groups.erase(gid)
		(c.platoons as Array).erase(gid)
		return
	_lead(g, unit_of(w, next, seen))
	if not (c.get("staff13", []) as Array).has(next):
		g.stand13 = next


## `e` leads platoon g from now on.
static func _lead(g: Dictionary, e: Dictionary) -> void:
	g.officer = int(e.id)
	(g.members as Array).erase(int(e.id))
	e.rank_role = "lieutenant"
	e.platoon = int(g.id)


## The captain of a company that was merged into another: he leads a platoon whose lieutenant is missing or only stands in, else he serves in the first platoon.
static func _second_captain(w: SimWorld, c: Dictionary, e: Dictionary, came: Array, seen: Dictionary) -> void:
	var groups := _groups(w)
	var uid := int(e.id)
	e.company = int(c.id)
	e.erase("rank_role")
	for gid in came + (c.platoons as Array).filter(func(k): return not came.has(int(k))):
		var g: Dictionary = groups[int(gid)]
		var old := unit_of(w, int(g.officer), seen)
		if not old.is_empty() and int(g.get("stand13", -1)) != int(g.officer):
			continue
		if not old.is_empty():
			old.erase("rank_role")
			(g.members as Array).push_front(int(old.id))
			_post(c, int(old.id))
		g.erase("stand13")
		_lead(g, e)
		return
	if not (c.platoons as Array).is_empty():
		var first := int((came + (c.platoons as Array))[0])
		e.platoon = first
		if not (groups[first].members as Array).has(uid):
			(groups[first].members as Array).append(uid)
	_post(c, uid)


## One who leads nothing and is in no element stays on the company's list as staff.
static func _post(c: Dictionary, uid: int) -> void:
	if not (c.elements as Array).any(func(el): return (el.units as Array).has(uid)):
		_add_staff(c, uid)


static func _add_staff(c: Dictionary, uid: int) -> void:
	if not c.has("staff13"):
		c.staff13 = []
	if not (c.staff13 as Array).has(uid):
		c.staff13.append(uid)


static func _drop_staff(c: Dictionary, uid: int) -> void:
	if c.has("staff13"):
		(c.staff13 as Array).erase(uid)
		if (c.staff13 as Array).is_empty():
			c.erase("staff13")


static func _done(w: SimWorld, what: String, from: Dictionary, to: Dictionary, n: int) -> void:
	SimWorld.Companies.moved(w)
	_write(w, from, what, to, -n)
	_write(w, to, what, from, n)
	w.emit("Reorg13Done", {"owners": [int(to.owner)], "what": what, "from": int(from.id), "to": int(to.id), "n": n, "name": String(to.name)})


static func _write(w: SimWorld, c: Dictionary, what: String, other: Dictionary, n: int) -> void:
	var line: Array = c.get("line13", [])
	line.append({"tick": w.tick, "what": what, "other": int(other.id), "name": String(other.name), "n": n})
	c.line13 = line.slice(maxi(0, line.size() - int(CS7.REORG.line)))


# ================================================================ refit of a company
static func _jobs(w: SimWorld) -> Dictionary:
	return w.sys_state.get(KEY, {}).get("jobs", {})


## The refit of this company that is under way, or {}.
static func job_of(w: SimWorld, cid: int) -> Dictionary:
	var jobs := _jobs(w)
	for jid in _sorted(jobs):
		if int(jobs[jid].company) == cid and not jobs[jid].has("closing"):
			return jobs[jid]
	return {}


## True while a company refit has this vehicle: on its way there, in line, at work or on its way out again.
static func in_refit(w: SimWorld, uid: int) -> bool:
	return _jobs(w).values().any(func(job): return LIVE.has(String(job.members.get(uid, ""))))


static func _name(unit: Dictionary) -> String:
	return String(Content.unit(String(unit.def)).get("name", unit.def))


## Everybody of a company who is alive, wherever he is: {uid: unit}.
static func people(w: SimWorld, c: Dictionary, seen := {}) -> Dictionary:
	var ids: Array = [c.captain] + (c.get("staff13", []) as Array)
	for gid in _plats(w, c):
		ids.append(_groups(w)[gid].officer)
	for el in c.elements:
		ids.append_array(el.units)
	var out := {}
	for uid in ids:
		var e := unit_of(w, int(uid), seen)
		if not e.is_empty():
			out[int(uid)] = e
	return out


static func _workshops(entrance: Dictionary) -> Array:
	return (entrance.get("understrike_floors", []) as Array).filter(func(f): return SimWorld.Retrofit13._is_shop(f))


## Where a living vehicle is: {at "map" | "floor" | "lift" | "trip" | "aboard" | "away" | "gone", bunker (entrance or {}), floor, unit}.
static func _place(w: SimWorld, uid: int, seen: Dictionary) -> Dictionary:
	var out := {"at": "map", "bunker": {}, "floor": {}, "unit": unit_of(w, uid, seen)}
	if w.entities.has(uid):
		return out
	if out.unit.is_empty():
		out.at = "gone"
		return out
	for id in _sorted(w.sys_state.network13.bunkers):
		var entrance: Dictionary = w.entities.get(id, {})
		for floor in entrance.get("understrike_floors", []):
			if SimWorld.Retrofit13._here(floor, uid):
				return {"at": "floor", "bunker": entrance, "floor": floor, "unit": out.unit}
		if (entrance.get("understrike_lift", {}).get("units", []) as Array).any(func(u): return int(u.id) == uid):
			return {"at": "lift", "bunker": entrance, "floor": {}, "unit": out.unit}
	out.at = "aboard" if Transport.in_cargo(w, uid) else "trip" if not SimWorld.Network13.trip_of(w, uid).is_empty() else "away"
	return out


## "" or why this vehicle cannot go to the bunker for the packages now.
static func member_error(w: SimWorld, entrance: Dictionary, uid: int, packs: Dictionary, seen := {}) -> String:
	var p := _place(w, uid, seen)
	var unit: Dictionary = p.unit
	if unit.is_empty():
		return "It is gone."
	if SimWorld.Design13.tidy(packs) == SimWorld.Design13.packs_of(unit):
		return "The %s already has these packages." % _name(unit)
	if not p.bunker.is_empty() and int(p.bunker.owner) != int(entrance.owner):
		return "The %s is in a bunker that is no longer yours." % _name(unit)
	match String(p.at):
		"floor":
			if int(p.bunker.id) == int(entrance.id):
				return SimWorld.Retrofit13.order_error(w, entrance, unit, packs)
			var taken: String = SimWorld.Retrofit13._taken(w, unit)
			if taken != "":
				return taken
			if SimWorld.Retrofit13._jobs(w).has(uid):
				return "The %s is already being refitted." % _name(unit)
			if unit.has(SimWorld.Network13.Command13.FLAG):
				return SimWorld.Retrofit13.IN_FORCE % _name(unit)
		"aboard":
			return ABOARD % _name(unit)
		"trip", "away":
			return AWAY % _name(unit)
	return "" if _rides(unit) else NO_LIFT % _name(unit)


static func _rides(unit: Dictionary) -> bool:
	var d := Content.unit(String(unit.def))
	return String(d.get("move_class", "")) == "vehicle" and not bool(d.get("understrike_no_lift", false))


static func refit_error(w: SimWorld, fid: int, cid: int, bunker: int, did: int) -> String:
	return String(offer(w, fid, cid, bunker, did).error)


## Before the order: {error, base (its name), design, members [{id, name, at, why ("" = it goes), cost, seconds}], go (how many), cost and seconds of those that go}.
static func offer(w: SimWorld, fid: int, cid: int, bunker: int, did: int) -> Dictionary:
	var out := {"error": "", "base": "", "design": "", "members": [], "go": 0, "cost": {}, "seconds": 0}
	var c := _own(w, fid, cid)
	var entrance: Dictionary = w.entities.get(bunker, {})
	var shops := _workshops(entrance)
	if c.is_empty() or not SimWorld.Design13.plays(w, fid):
		out.error = NOT_YOURS
		return out
	if shops.is_empty() or int(entrance.owner) != fid:
		out.error = NO_SHOP
		return out
	var d: Dictionary = SimWorld.Design13.design(w, fid, did)
	if d.is_empty():
		out.error = SimWorld.Design13.GONE
		return out
	out.base = String(Content.unit(String(d.base)).get("name", d.base))
	out.design = String(d.name)
	var seen := {}
	var all := people(w, c, seen)
	for uid in _sorted(all):
		var unit: Dictionary = all[uid]
		if String(unit.def) != String(d.base):
			continue
		var ticks: int = SimWorld.Retrofit13.ticks_of(unit, d.packs)
		var row := {"id": uid, "name": _name(unit), "at": String(_place(w, uid, seen).at), "why": member_error(w, entrance, uid, d.packs, seen),
			"cost": SimWorld.Retrofit13.cost_of(unit, d.packs), "seconds": SimWorld.Retrofit13._seconds(ticks, shops[0])}
		out.members.append(row)
		if row.why == "":
			out.go += 1
			out.seconds += row.seconds
			for k in row.cost:
				out.cost[k] = int(out.cost.get(k, 0)) + int(row.cost[k])
	if out.members.is_empty():
		out.error = NO_BASE % out.base
	elif not job_of(w, cid).is_empty():
		out.error = ALREADY
	else:
		out.error = SimWorld.Design13.legal(w, fid, String(d.base), d.packs)
	if out.error == "" and out.go == 0:
		var same: bool = out.members.all(func(m): return SimWorld.Design13.packs_of(all[m.id]) == SimWorld.Design13.tidy(d.packs))
		out.error = ALL_HAVE % out.base if same else String(out.members.filter(func(m): return not String(m.why).ends_with("already has these packages."))[0].why)
	return out


static func _refit(w: SimWorld, cmd: Dictionary) -> void:
	var c: Dictionary = _companies(w)[cmd.company_id]
	var d: Dictionary = SimWorld.Design13.design(w, int(cmd.issuer), cmd.design_id)
	var plan := offer(w, int(cmd.issuer), cmd.company_id, cmd.building_id, cmd.design_id)
	if not w.sys_state.has(KEY):
		w.sys_state[KEY] = {"ver": 1, "next": 1, "jobs": {}}
	var st: Dictionary = w.sys_state[KEY]
	var jid := int(st.next)
	st.next = jid + 1
	var job := {"id": jid, "owner": int(c.owner), "company": int(c.id), "bunker": int(cmd.building_id), "did": int(cmd.design_id), "base": String(d.base),
		"name": String(d.name), "packs": SimWorld.Design13.tidy(d.packs), "back": bool(cmd.back), "members": {}, "info": {}, "n": int(plan.go), "done": 0, "lost": 0, "why": ""}
	var seen := {}
	for m in plan.members:
		var uid := int(m.id)
		var info := {"tries": 0, "why": String(m.why)}
		job.info[uid] = info
		if info.why != "":
			job.members[uid] = "skip"
			continue
		ordered(w, [uid])   # an earlier refit that was cancelled may still be bringing it up
		var p := _place(w, uid, seen)
		if p.at == "map":
			info.home = w.cell_of(p.unit.pos)
		else:   # every order of the player to a vehicle in a bunker ends its wait there (B-303)
			SimWorld.Network13.Trips13.player_command(w, {"type": "reorg13_refit", "building_id": int(p.bunker.id), "vehicle_id": uid})
		var here: bool = p.at == "floor" and int(p.bunker.id) == int(cmd.building_id)
		if not here:
			info.outside = true
		job.members[uid] = "shop" if here else ("go" if p.at == "map" else "up")
	st.jobs[jid] = job
	_step(w, job)


## The player's word: every refit of the group ends as retrofit13_cancel ends one, with the same money back. Those on their way stop; those that came from
## outside come up again when the order said so.
static func _cancel(w: SimWorld, job: Dictionary) -> void:
	job.closing = true
	for uid in _sorted(job.members):
		var phase := String(job.members[uid])
		if not LIVE.has(phase):
			continue
		if _group(w, uid) == int(job.id):
			SimWorld.Retrofit13.cancel(w, uid)
		if phase == "go":
			if String(w.entities.get(uid, {}).get("order", {}).get("type", "")) == "move":
				Movement.apply_command(w, {"type": "stop", "issuer": int(job.owner), "unit_ids": [uid]})
			_end(job, uid, "skip", CANCELLED)
		elif phase != "out":
			_off_lift(w, job, uid)
			_leave(job, uid, CANCELLED)
	_step(w, job)


## The company refit whose job this vehicle has in the Workshop, -1 for none.
static func _group(w: SimWorld, uid: int) -> int:
	return int(SimWorld.Retrofit13._jobs(w).get(uid, {}).get("group", -1))


static func _end(job: Dictionary, uid: int, phase: String, why := "") -> void:
	job.members[uid] = phase
	job.info[uid].why = why
	if phase == "lost":
		job.lost = int(job.lost) + 1


## Its time in the Workshop is over; why: what kept it from its refit, "" when it has it. One that came from outside comes up again if the order said so.
static func _leave(job: Dictionary, uid: int, why: String) -> void:
	job.info[uid].ok = why == ""
	job.info[uid].note = why
	if bool(job.back) and job.info[uid].has("outside"):
		job.members[uid] = "out"
		job.info[uid].why = ""
	else:
		_end(job, uid, "done" if why == "" else "skip", why)


## Ops.on_direct_order (vehicles on the map) and Trips13.player_command (in bunkers): the player took these himself, so the company refit lets them go.
static func ordered(w: SimWorld, ids: Array) -> void:
	for jid in _sorted(_jobs(w)):
		var job: Dictionary = _jobs(w)[jid]
		for raw in ids:
			var uid := int(raw)
			if LIVE.has(String(job.members.get(uid, ""))):
				var ok: bool = job.members[uid] == "out" and bool(job.info[uid].get("ok", false))
				_off_lift(w, job, uid)
				if _group(w, uid) == int(jid):
					SimWorld.Retrofit13._jobs(w)[uid].group = -1   # its refit goes on as the player's own
				_end(job, uid, "done" if ok else "skip", "" if ok else TAKEN)


## The lift does not take a vehicle that still stands on the map and was told otherwise.
static func _off_lift(w: SimWorld, job: Dictionary, uid: int) -> void:
	var lift: Dictionary = w.entities.get(int(job.bunker), {}).get("understrike_lift", {})
	if job.members[uid] == "in" and w.entities.has(uid) and (lift.get("ids", []) as Array).has(uid):
		lift.ids[(lift.ids as Array).find(uid)] = -1
		w.entities[uid].erase("understrike_boarding")


## Network13.tick, last of the slice, only with design13 on.
static func tick(w: SimWorld) -> void:
	if not w.sys_state.has(KEY) or w.tick % LOOK != 0:
		return
	for jid in _sorted(_jobs(w)):
		_step(w, _jobs(w)[jid])


static func _step(w: SimWorld, job: Dictionary) -> void:
	var entrance: Dictionary = w.entities.get(int(job.bunker), {})
	var seen := {}
	var places := {}   # uid -> _place, as it is before anybody is given an order
	for uid in _sorted(job.members):
		if LIVE.has(String(job.members[uid])):
			places[uid] = _place(w, uid, seen)
			if places[uid].at == "gone":
				_end(job, uid, "lost")
	if entrance.is_empty() or int(entrance.owner) != int(job.owner) or not bool(w.factions[int(job.owner)].alive):
		for uid in places:
			if LIVE.has(String(job.members[uid])):
				_end(job, uid, "skip", BUNKER_LOST)
	else:
		for phase in ["out", "up", "shop", "in", "go"]:   # those that leave go first: they make room
			for uid in places:
				if job.members[uid] == phase:
					job.info[uid].why = _member(w, job, entrance, uid, places[uid], phase)
		_send_down(w, job, entrance, places)
	job.why = ""
	for phase in ["shop", "in", "go", "up", "out"]:
		for uid in places:
			if job.why == "" and job.members[uid] == phase:
				job.why = String(job.info[uid].why)
	if not job.members.values().any(func(p): return LIVE.has(p)):
		_jobs(w).erase(int(job.id))
		w.emit("Reorg13RefitDone", {"owners": [int(job.owner)], "building_id": int(job.bunker), "job_id": int(job.id), "company_id": int(job.company),
			"refitted": int(job.done), "lost": int(job.lost), "skipped": job.members.values().count("skip")})


## One look at one vehicle. Returns why it waits; it may change its phase, which then has set the reason itself.
static func _member(w: SimWorld, job: Dictionary, entrance: Dictionary, uid: int, p: Dictionary, phase: String) -> String:
	var unit: Dictionary = p.unit
	var info: Dictionary = job.info[uid]
	match phase:
		"up", "out":
			if p.at == "map":
				if phase == "up":
					job.members[uid] = "go"
					return DRIVING
				_rejoin(w, job, unit)
				_end(job, uid, "done" if bool(info.ok) else "skip", String(info.note))
				return String(info.note)
			if p.at == "floor" and phase == "up" and int(p.bunker.id) == int(entrance.id):   # it was on the lift down when the order came
				job.members[uid] = "shop"
				return ""
			if p.at == "floor":
				return _raise(w, p.bunker, p.floor, unit)
			if p.at != "lift":
				_end(job, uid, "done" if bool(info.get("ok", false)) else "skip", "" if bool(info.get("ok", false)) else AWAY % _name(unit))
				return String(info.why)
			return RIDING
		"in":
			if p.at == "floor" and int(p.bunker.id) == int(entrance.id):
				job.members[uid] = "shop"
				return ""
			if p.at == "map":
				var lift: Dictionary = entrance.get("understrike_lift", {})
				if (lift.get("ids", []) as Array).has(uid) and (lift.phase == "opening" or unit.has("understrike_boarding")):
					_mine(w, unit)
					return RIDING
				return _again(job, uid)
			if p.at != "lift":
				_end(job, uid, "skip", LEFT)
				return LEFT
			return RIDING
		"shop":
			return _in_shop(w, job, entrance, uid, p)
	if p.at != "map":   # "go"
		_end(job, uid, "skip", AWAY % _name(unit))
		return String(info.why)
	return _drive(w, job, entrance, unit)


static func _again(job: Dictionary, uid: int) -> String:
	job.info[uid].tries = int(job.info[uid].tries) + 1
	if int(job.info[uid].tries) >= TRIES:
		_end(job, uid, "skip", NO_WAY)
		return NO_WAY
	job.members[uid] = "go"
	return DRIVING


static func _in_shop(w: SimWorld, job: Dictionary, entrance: Dictionary, uid: int, p: Dictionary) -> String:
	var R = SimWorld.Retrofit13
	var info: Dictionary = job.info[uid]
	if p.at != "floor" or int(p.bunker.id) != int(entrance.id):
		_end(job, uid, "skip", LEFT)
		return LEFT
	if _group(w, uid) == int(job.id):
		return String(R._jobs(w)[uid].why)
	var stop := ""
	if SimWorld.Design13.packs_of(p.unit) == job.packs:
		job.done = int(job.done) + 1
	elif info.has("ordered"):
		stop = CANCELLED
	else:
		stop = R.order_error(w, entrance, p.unit, job.packs)
		if stop == "":
			R.order(w, entrance, p.unit, job.packs, String(job.name), int(job.did), int(job.id))
			info.ordered = true
			return ""
		if R._taken(w, p.unit) != "":
			return stop   # that ends
	_leave(job, uid, stop)
	return String(info.why)


## Sends a vehicle up by the bunker's lift, as the player does. Returns why it still waits.
static func _raise(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> String:
	if not SimWorld.Retrofit13._still(entrance, unit):
		return SimWorld.Retrofit13.MOVING
	var cmd := {"type": "understrike_lift", "issuer": int(unit.owner), "building_id": int(entrance.id), "floor_id": int(floor.id), "up": true, "vehicle_id": int(unit.id), KEY: true}
	var err := U.validate_command(w, cmd)
	if err == "":
		U.apply_command(w, cmd)
	return RIDING if err == "" else err


## A mission of its platoon leaves it alone until the next look.
static func _mine(w: SimWorld, unit: Dictionary) -> void:
	unit.ops_override_until = maxi(int(unit.get("ops_override_until", 0)), w.tick + LOOK * 2)


## A vehicle on the map: drives to its waiting place at the bunker and stands there.
static func _drive(w: SimWorld, job: Dictionary, entrance: Dictionary, unit: Dictionary) -> String:
	_mine(w, unit)
	var info: Dictionary = job.info[int(unit.id)]
	var doing := String(unit.get("order", {}).get("type", "idle"))
	var still: bool = doing == "idle" and not bool(unit.get("moving", false))
	if info.has("drove") and not still:
		return DRIVING if doing in ["move", "idle"] else FIGHTING
	if not info.has("drove"):   # the first order ends what it was doing, as an order of the player does
		unit.erase("patrol")
		unit.erase("guard")
	if Vector2(unit.pos).distance_to(entrance.pos) <= NEAR:
		if not still:
			Movement.apply_command(w, {"type": "stop", "issuer": int(job.owner), "unit_ids": [int(unit.id)]})
		info.drove = true
		return OUTSIDE
	var goal := _spot(w, job, entrance, unit)
	if goal == Vector2.INF:
		return _again(job, int(unit.id))
	if info.has("drove"):
		var stop := _again(job, int(unit.id))
		if stop == NO_WAY:
			return stop
	info.drove = true
	Movement.apply_command(w, {"type": "move", "issuer": int(job.owner), "unit_ids": [int(unit.id)], "target": goal})
	return DRIVING


## The free cell nearest to the vehicle on the rings where the waiting ones stand; one that another member of the job drives to is not free.
static func _spot(w: SimWorld, job: Dictionary, entrance: Dictionary, unit: Dictionary) -> Vector2:
	var taken := {}
	for e in SimWorld.SimIndex.of(w, "unit"):
		if int(e.id) != int(unit.id):
			taken[w.cell_of(e.pos)] = true
	for uid in job.members:
		if job.members[uid] == "go" and int(uid) != int(unit.id) and w.entities.has(uid) and w.entities[uid].order.has("target") and w.entities[uid].order.target is Vector2:
			taken[w.cell_of(w.entities[uid].order.target)] = true
	var best := Vector2.INF
	for ring in range(RINGS[0], RINGS[1]):
		for cell in Construction.ring_cells(entrance.cell, int(entrance.size), ring):
			var at := Vector2(cell) + Movement.CENTER
			if taken.has(cell) or at.distance_to(entrance.pos) > NEAR - 1.0 or not w.in_bounds(cell) or not Movement.is_passable_e(w, unit, cell) or Construction.building_at_cell(w, cell):
				continue
			if best == Vector2.INF or at.distance_squared_to(unit.pos) < best.distance_squared_to(unit.pos):
				best = at
	return best


## Those that wait at the entrance go down when the Workshop has a place and the lift and an empty floor are free: one, or two light ones where two places are free.
static func _send_down(w: SimWorld, job: Dictionary, entrance: Dictionary, places: Dictionary) -> void:
	var waiting: Array = places.keys().filter(func(uid): return job.members[uid] == "go" and job.info[uid].why == OUTSIDE)
	if waiting.is_empty():
		return
	var free := 0
	for floor in _workshops(entrance):
		free += SimWorld.FullFloor13.bays(floor) if SimWorld.Retrofit13._is_full(floor) else SimWorld.Retrofit13.SMALL_PLACES
	var by_bays := _workshops(entrance).any(func(f): return SimWorld.Retrofit13._is_full(f))
	for uid in places:
		if job.members[uid] in ["in", "shop"]:
			free -= SimWorld.Retrofit13._bays(places[uid].unit) if by_bays else 1
	var go: Array = []
	for uid in waiting:
		var unit: Dictionary = places[uid].unit
		var need: int = SimWorld.Retrofit13._bays(unit) if by_bays else 1
		if need > free or go.size() == 2 or (go.size() == 1 and (U.lift_class(String(unit.def)) != "light" or U.lift_class(String(w.entities[go[0]].def)) != "light")):
			break
		go.append(uid)
		free -= need
	if go.is_empty():
		if _workshops(entrance).is_empty():
			for uid in waiting:
				_end(job, uid, "skip", "This bunker has no Workshop.")
		return
	var floor := _landing_floor(entrance, go.map(func(uid): return places[uid].unit))
	var why := ""
	if entrance.has("understrike_lift") or entrance.has("understrike_transfer") or not (entrance.get("understrike_transfer_queue", []) as Array).is_empty():
		why = LIFT_BUSY
	elif not U.bunker_has_power(w, entrance):
		why = "Restore surface power to operate the lift."
	elif floor.is_empty():
		why = FULL_FLOORS
	elif U._lift_positions(w, entrance).size() < go.size():
		why = "Clear the lift exit."
	for uid in go:
		job.info[uid].why = RIDING if why == "" else why
		if why == "":
			job.members[uid] = "in"
	if why == "":
		U._start_lift(w, entrance, {"floor_id": int(floor.id), "up": false})
		entrance.understrike_lift.ids = go   # these and no others that stand nearby


## The floor the lift can take them to: secure, without a vehicle and without one coming (Understrike11._lift_error); a Workshop before the others. {} = none.
static func _landing_floor(entrance: Dictionary, units: Array) -> Dictionary:
	var bays := 0
	for unit in units:
		bays += SimWorld.Retrofit13._bays(unit)
	var floors: Array = _workshops(entrance)
	floors.append_array((entrance.understrike_floors as Array).filter(func(f): return not floors.has(f)))
	for floor in floors:
		if U.sector_operational(floor) and not floor.has("raid") and (floor.get("vehicles", []) as Array).is_empty() and Floor11.reserved_bays(floor) == 0 \
				and SimWorld.FullFloor13.fits(floor, bays, entrance):
			return floor
	return {}


## Back to its lieutenant or captain, or to where it stood when neither is on the map.
static func _rejoin(w: SimWorld, job: Dictionary, unit: Dictionary) -> void:
	var c: Dictionary = _companies(w).get(int(unit.get("company", -1)), {})
	var goal := Vector2.INF
	for uid in [int(_groups(w).get(int(unit.get("platoon", -1)), {}).get("officer", -1)), int(c.get("captain", -1))]:
		if goal == Vector2.INF and uid != int(unit.id) and w.entities.has(uid):
			goal = w.entities[uid].pos
	if goal == Vector2.INF and job.info[int(unit.id)].has("home"):
		goal = Vector2(job.info[int(unit.id)].home) + Movement.CENTER
	if goal != Vector2.INF:
		Movement.apply_command(w, {"type": "move", "issuer": int(job.owner), "unit_ids": [int(unit.id)], "target": goal})


# ================================================================ reads for the screens (pure)
## The refit of a company for its card: a copy of the job with text ("Refit 3 of 8: waiting for 60 ore."), {} when none is under way.
static func refit_of(w: SimWorld, cid: int) -> Dictionary:
	var job := job_of(w, cid)
	if job.is_empty():
		return {}
	var out := job.duplicate(true)
	out.text = "Refit %d of %d%s" % [int(job.done), int(job.n), "." if String(job.why) == "" else ": " + String(job.why)]
	return out


## The reorganization page of one company, {} for a side that may not see it (fid: the side that looks; left out = the owner's own screen):
## {id, name, captain, elements, ordered, cap, losses, platoons [{id, name, officer, elements, units, ordered, mission, split, transfer {cid: reason}}],
## others [{id, name, elements, merge}], line, refit}. split, transfer, merge: "" or why that is refused.
static func page(w: SimWorld, company_id: int, fid := -1) -> Dictionary:
	var c: Dictionary = _companies(w).get(company_id, {})
	if c.is_empty() or (fid >= 0 and int(c.owner) != fid) or not SimWorld.Design13.plays(w, int(c.owner)):
		return {}
	var owner := int(c.owner)
	var out := {"id": company_id, "name": String(c.name), "captain": int(c.captain), "elements": (c.elements as Array).size(), "ordered": _refills(w, company_id).size(),
		"cap": int(SimWorld.Companies.rules().get("element_cap", 45)), "losses": int(c.losses), "platoons": [], "others": [],
		"line": (c.get("line13", []) as Array).duplicate(true), "refit": refit_of(w, company_id)}
	var cs := _companies(w)
	var others: Array = _sorted(cs).filter(func(cid): return int(cid) != company_id and int(cs[cid].owner) == owner)
	for gid in _plats(w, c):
		var g: Dictionary = _groups(w)[gid]
		var row := {"id": gid, "name": "Platoon %d" % gid, "officer": int(g.officer), "elements": _elements(w, c, [gid]).size(), "units": (g.members as Array).size() + 1,
			"ordered": _refills(w, company_id, [gid]).size(), "mission": String(g.mission.get("type", "")), "split": split_error(w, owner, company_id, [gid]), "transfer": {}}
		for cid in others:
			row.transfer[int(cid)] = transfer_error(w, owner, gid, int(cid))
		out.platoons.append(row)
	for cid in others:
		out.others.append({"id": int(cid), "name": String(cs[cid].name), "elements": (cs[cid].elements as Array).size(), "merge": merge_error(w, owner, company_id, int(cid))})
	return out


# ================================================================ checker
## Network13.count_check: broken rules in plain words. Every member in one company, one platoon and one element; every refit job whole.
static func audit(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	if not SimWorld.Design13.on(w):
		return errors
	var cs := _companies(w)
	var groups := _groups(w)
	var in_company := {}   # uid -> company id
	var in_platoon := {}   # gid -> company id
	var seen := {}
	for cid in _sorted(cs):
		var c: Dictionary = cs[cid]
		var eids := {}
		var posts := {}
		if not SimWorld.Design13.plays(w, int(c.owner)):
			continue
		for el in c.elements:
			if eids.has(int(el.id)) or int(el.id) >= int(c.next_eid):
				errors.append("Company %d has a wrong or double element number %d." % [int(cid), int(el.id)])
			eids[int(el.id)] = true
			for uid in el.units:
				if posts.has(int(uid)):
					errors.append("Unit %d is in two elements of company %d." % [int(uid), int(cid)])
				posts[int(uid)] = "element"
		for uid in c.get("staff13", []):
			if posts.has(int(uid)):
				errors.append("Unit %d is staff of company %d and in an element." % [int(uid), int(cid)])
			posts[int(uid)] = "staff"
		for gid in _plats(w, c):
			if in_platoon.has(gid) or int(groups[gid].get("parent_company", -1)) != int(cid):
				errors.append("Platoon %d belongs to company %d and to another." % [gid, int(cid)])
			in_platoon[gid] = int(cid)
			for uid in [groups[gid].officer] + (groups[gid].members as Array):
				if not posts.has(int(uid)):
					if int(uid) != int(groups[gid].officer):
						errors.append("Unit %d serves in platoon %d and is not on the list of company %d." % [int(uid), gid, int(cid)])
					posts[int(uid)] = "lieutenant"
		if int(c.captain) >= 0:
			posts[int(c.captain)] = "captain"
		for uid in posts:
			if in_company.has(uid):
				errors.append("Unit %d is in companies %d and %d." % [uid, in_company[uid], int(cid)])
			in_company[uid] = int(cid)
			var e := unit_of(w, uid, seen)
			if not e.is_empty() and int(e.get("company", -1)) != int(cid):
				errors.append("Unit %d is on the list of company %d and names %d." % [uid, int(cid), int(e.get("company", -1))])
		var lost := 0
		for gid in c.get("lost13", {}):
			lost += int(c.lost13[gid])
		if lost > int(c.losses) or int(c.losses) < 0:
			errors.append("Company %d counts %d losses and its platoons %d." % [int(cid), int(c.losses), lost])
	var busy := {}
	for jid in _sorted(_jobs(w)):
		var job: Dictionary = _jobs(w)[jid]
		if int(job.id) != int(jid) or int(jid) >= int(w.sys_state[KEY].next):
			errors.append("Company refit %d has a wrong number." % int(jid))
		for uid in job.members:
			if LIVE.has(job.members[uid]):
				if busy.has(uid):
					errors.append("Unit %d is in company refits %d and %d." % [uid, busy[uid], int(jid)])
				busy[uid] = int(jid)
	for uid in _sorted(SimWorld.Retrofit13._jobs(w)):
		if _group(w, uid) >= 0 and int(busy.get(uid, -1)) != _group(w, uid):
			errors.append("Unit %d is refitted for company refit %d, which does not know it." % [uid, _group(w, uid)])
	return errors
