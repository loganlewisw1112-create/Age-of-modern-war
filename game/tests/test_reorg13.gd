extends "res://tests/rail13_base.gd"
## G13 slice 7 TPL-03 and U3-20: companies whose members are in bunkers keep them; companies split, merge and change platoons without losing or doubling a
## unit, an element, a loss, a replacement or money; and a whole company is refitted in a bunker, one vehicle after the other. _ledger is what must not change.

const SaveSystem = preload("res://sim/save_system.gd")
const D := preload("res://sim/systems/design13.gd")
const R := preload("res://sim/systems/retrofit13.gd")
const G := preload("res://sim/systems/reorg13.gd")
const Ops := preload("res://sim/systems/ops.gd")
const Companies := preload("res://sim/systems/companies.gd")
const Plans := preload("res://sim/systems/plans.gd")
const PLATES := {"armour": "plates"}   # mbt: 140 / 60 / 30, 300 ticks


# ================================================================ fixture
func _reorg_world(extra := {}) -> SimWorld:
	var w := _world({"design13": true}.merged(extra, true))
	w.factions[0].stock.salvage = 50000
	return w


## A bunker with a small or a full Workshop on B1, power on B2 and Storage on B3.
func _shop(w: SimWorld, full := false) -> Dictionary:
	var e: Dictionary = _bunkers(w, 1)[0]
	if full:
		e.understrike_floors[0].room.full13 = "workshop"
	return e


## A company of these production items [[item, count], ..] beside a cell; more than 15 elements make a second platoon.
func _company(w: SimWorld, slots: Array, at: Vector2i, fid := 0) -> Dictionary:
	var t := {"name": "Test", "slots": slots.map(func(s): return {"def": s[0], "count": s[1]})}
	var cid := Companies.spawn_company_at(w, fid, t, "company", at, Vector2(at) + Vector2(3, 3))
	check(cid > 0, "a company of %s" % str(slots))
	return w.sys_state.companies.companies.get(cid, {})


func _near(e: Dictionary, off := Vector2i(10, 0)) -> Vector2i:
	return e.cell + off


func _g(w: SimWorld, gid: int) -> Dictionary:
	return w.sys_state.ops.groups.get(gid, {})


func _do(w: SimWorld, cmd: Dictionary) -> String:
	return rejected_reason(do_cmd(w, int(cmd.get("issuer", 0)), cmd))


func _split_cmd(c: Dictionary, platoons: Array, name := "") -> Dictionary:
	return {"type": "reorg13_split", "issuer": 0, "company_id": int(c.id), "platoons": platoons, "name": name}


func _merge_cmd(c: Dictionary, to: Dictionary) -> Dictionary:
	return {"type": "reorg13_merge", "issuer": 0, "company_id": int(c.id), "to_company": int(to.id)}


func _move_cmd(gid: int, to: Dictionary) -> Dictionary:
	return {"type": "reorg13_transfer", "issuer": 0, "platoon_id": gid, "to_company": int(to.id)}


func _refit_cmd(c: Dictionary, e: Dictionary, did: int, back := true) -> Dictionary:
	return {"type": "reorg13_refit", "issuer": 0, "company_id": int(c.id), "building_id": int(e.id), "design_id": did, "back": back}


func _design(w: SimWorld, name: String, base: String, packs: Dictionary) -> int:
	check_eq(_do(w, {"type": "design13_save", "issuer": 0, "name": name, "base": base, "packs": packs}), "", "%s saved" % name)
	return int(w.sys_state.design13.next) - 1


## Members of a company of one def, ascending.
func _of(w: SimWorld, c: Dictionary, def: String) -> Array:
	var all := G.people(w, c)
	var ids: Array = all.keys().filter(func(id): return String(all[id].def) == def)
	ids.sort()
	return ids


## Puts a unit of the map on a bunker floor, as the lift does.
func _below(w: SimWorld, e: Dictionary, uid: int, floor := 0) -> Dictionary:
	var unit: Dictionary = w.entities[uid]
	Movement13.stop_path(unit)
	unit.order = {"type": "idle"}
	w.entities.erase(uid)
	e.understrike_floors[floor].vehicles.append(unit)
	Understrike.Transport._invalidate(w)
	w.cache.erase("transport")
	Understrike._track(w, e)
	return unit


const Movement13 := preload("res://sim/systems/movement.gd")


## Money, people, elements, losses, replacements of one side, whatever the companies are called: no reorganization changes any of it.
func _ledger(w: SimWorld, fid := 0) -> Dictionary:
	var out := {"money": [int(w.factions[fid].credits), w.factions[fid].stock.duplicate()], "units": [], "elements": 0, "losses": 0, "refills": [], "xp": 0.0, "traits": {},
		"officers": 0, "designs": w.sys_state.design13.sides.get(fid, {}).keys(), "orders": {}, "in_groups": []}
	var seen := {}
	var all := {}
	for c in Companies.companies_of(w, fid):
		all.merge(G.people(w, c, seen))
		out.elements += c.elements.size()
		out.losses += int(c.losses)
	out.units = all.keys()
	out.units.sort()
	for uid in out.units:
		var u: Dictionary = all[uid]
		out.xp += float(u.get("xp", 0.0))
		out.traits[uid] = [String(u.def), int(u.get("vet", 0)), float(u.get("morale", 0.0)), int(u.get("squad", 0)), float(u.hp)]
		out.orders[uid] = str(u.get("order", {}))
		out.officers += 1 if bool(Content.unit(String(u.def)).get("is_officer", false)) else 0
	for r in w.sys_state.get("companies", {}).get("refill", []):
		if int(r.owner) == fid:
			out.refills.append([int(r.id), String(r.item), r.paid.duplicate(), float(r.progress)])
	return out


## Applies a legal order at once, between two ticks, and compares the books; the audit must be silent. Returns the reason when it is refused, with nothing changed.
func _reorganize(w: SimWorld, cmd: Dictionary, what: String) -> String:
	var err := w.preview_command(cmd)
	var before := _ledger(w)
	var hash := w.state_hash()
	if err != "":
		check_eq(rejected_reason([]), "", what)
		check_eq(w.state_hash(), hash, "%s: refused, nothing changed" % what)
		return err
	G.apply(w, cmd)
	var after := _ledger(w)
	for k in before:
		check_eq(after[k], before[k], "%s: %s" % [what, k])
	check_eq(G.audit(w), [], "%s: audit" % what)
	return ""


## Every member of the side's companies serves where the books say: exactly one company, its lieutenants and captain known, no dead ones.
func _whole(w: SimWorld, c: Dictionary, what: String) -> void:
	check_eq(G.audit(w), [], what)
	var roles := []
	for gid in c.platoons:
		var off := G.unit_of(w, int(_g(w, gid).officer))
		roles.append(String(off.get("rank_role", "?")))
		check_eq(int(off.get("company", -1)), int(c.id), "%s: the lieutenant of platoon %d" % [what, gid])
		for uid in _g(w, gid).members:
			var u := G.unit_of(w, int(uid))
			check_eq([int(u.get("company", -1)), int(u.get("platoon", -1))], [int(c.id), int(gid)], "%s: unit %d" % [what, uid])
	check(roles.all(func(r): return r == "lieutenant"), "%s: every platoon has its lieutenant %s" % [what, str(roles)])
	check_eq(String(G.unit_of(w, int(c.captain)).get("rank_role", "?")), "captain", "%s: the captain" % what)


func _clean() -> void:
	_books_ok()


# ================================================================ trap 1: in a bunker is alive
func test_a_member_in_a_bunker_is_no_loss() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["ifv", 2], ["rifle_squad", 1]], _near(e))
	c.refill = true
	var ifvs := _of(w, c, "ifv")
	var men := _of(w, c, "rifleman")
	_below(w, e, ifvs[0])
	var gid := int(c.platoons[0])
	Understrike.quarter_squad(w, e, [men[1], men[2]])
	_run(w, 600)
	check_eq([int(c.losses), w.sys_state.companies.refill.size(), c.elements.size()], [0, 0, 3], "losses, replacements bought and elements after 600 ticks")
	check(_g(w, gid).members.has(ifvs[0]) and _g(w, gid).members.has(men[1]), "they stay in their platoon")
	check_eq(int(G.unit_of(w, ifvs[0]).company), int(c.id), "and in their company")
	check(not Companies.units_of(w, c).has(ifvs[0]), "orders on the map name only those on the map")
	_whole(w, c, "below")
	_clean()


func test_the_lift_down_and_up_again() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["ifv", 2]], _near(e, Vector2i(5, 0)))
	c.refill = true
	_run(w, 40)
	var floor: Dictionary = e.understrike_floors[1]
	var stands := func(): return not _of(w, c, "ifv").any(func(id): return w.entities.has(id) and (bool(w.entities[id].moving) or w.entities[id].order.type != "idle"))
	_run(w, 400, stands)
	_ok(w, _cmd("understrike_lift", e, {"floor_id": int(floor.id), "up": false}), "down")
	var least := [c.elements.size()]
	_run(w, 700, func():
		least[0] = mini(least[0], c.elements.size())
		return not e.has("understrike_lift"))
	check_eq(floor.vehicles.size(), 2, "both are below")
	_ok(w, _cmd("understrike_lift", e, {"floor_id": int(floor.id), "up": true}), "up")
	_run(w, 700, func():
		least[0] = mini(least[0], c.elements.size())
		return not e.has("understrike_lift"))
	check_eq([least[0], int(c.losses), w.sys_state.companies.refill.size()], [2, 0, 0], "no element was ever counted as lost")
	check(_of(w, c, "ifv").all(func(id): return w.entities.has(id)), "both are up again")
	_clean()


## Every place that holds units off the map: link, train, freight lift, cabin of the lift, under a carrier, aboard a vehicle that is itself below.
func test_every_place_below_counts_as_alive() -> void:
	var w := _reorg_world()
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1])
	var c := _company(w, [["ifv", 6], ["rifle_squad", 1]], _near(bs[0]))
	var v := _of(w, c, "ifv")
	var men := _of(w, c, "rifleman")
	var inner := _below(w, bs[0], men[0])
	bs[0].understrike_floors[0].vehicles.erase(inner)
	_below(w, bs[0], v[0]).cargo = [inner]                      # a rifleman aboard an IFV on a floor
	var units := {}
	for i in range(1, 6):
		units[i] = _below(w, bs[0], v[i])
		bs[0].understrike_floors[0].vehicles.erase(units[i])
	bs[0].understrike_lift = {"floor_id": int(bs[0].understrike_floors[0].id), "phase": "travelling", "ticks": 1000, "up": false, "owner": 0, "units": [units[1]], "ids": [v[1]], "points": []}
	w.sys_state.network13.trips[99999] = {"id": 99999, "unit": units[2], "unit_id": v[2], "phase": "driving", "link": lid}
	bs[0].understrike_floors[0].vehicles.append({"id": 88888, "def": "a_freight_carrier", "owner": 0, "cargo": {"goods": {}, "vehicle": units[3]}})
	_station(w, bs[0])
	var train := _train(w, bs[0], MOTORAIL)
	train.cars[1].vehicle = units[4]
	w.sys_state.rail13.lifts[int(bs[1].id)] = {"units": [units[5]]}
	var in_there := G.inside(w)
	for uid in [men[0]] + v:
		check(in_there.has(uid) and G.in_bunker(w, uid) and Companies._alive(w, uid, -1), "unit %d is alive below" % uid)
		check(is_same(G.unit_of(w, uid), in_there[uid]), "and is found")
	check(not Companies._alive(w, v[0], v[0]), "one that dies now does not count")
	Companies._prune(w, w.sys_state.companies, -1)
	Ops.prune(w)
	check_eq([int(c.losses), c.elements.size(), _g(w, int(c.platoons[0])).members.size()], [0, 7, 10], "no loss, all in their platoon")


func test_leaders_below_and_who_follows_them() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["ifv", 2], ["rifle_squad", 1]], _near(e))
	var gid := int(c.platoons[0])
	var cap := int(c.captain)
	var lt := int(_g(w, gid).officer)
	Understrike.quarter_squad(w, e, [cap, lt])
	_run(w, 50)
	check_eq([int(c.captain), int(_g(w, gid).officer)], [cap, lt], "leaders in the Barracks keep their posts")
	check_eq(int(c.confused_until), 0, "and nobody is confused")
	var ifvs := _of(w, c, "ifv")
	_below(w, e, ifvs[0])
	for uid in [ifvs[1]] + _of(w, c, "rifleman"):
		w.destroy(uid, "test", 1)
	w.step()
	check_eq([c.elements.size(), int(c.losses)], [1, 2], "the others are lost, the one below is not")
	e.understrike_infantry = e.understrike_infantry.filter(func(u): return int(u.id) != lt)   # the lieutenant dies below
	_run(w, 3)
	check_eq(int(_g(w, gid).get("officer", -1)), ifvs[0], "the last one, in the bunker, leads the platoon")
	e.understrike_infantry = []   # and the captain
	w.cache.erase("companies_prune_key")
	_run(w, 3)
	check_eq(int(c.captain), ifvs[0], "and then the company")
	check_eq(String(G.unit_of(w, ifvs[0]).rank_role), "captain", "he knows it")
	w.entities[ifvs[0]] = e.understrike_floors[0].vehicles.pop_back()
	w.destroy(ifvs[0], "test", 1)
	_run(w, 3)
	check(not w.sys_state.companies.companies.has(int(c.id)), "with him the company ends")


func test_a_bunker_that_falls_takes_its_members() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["ifv", 3]], _near(e))
	c.refill = true
	var v := _of(w, c, "ifv")
	_below(w, e, v[0])
	_below(w, e, v[1])
	_run(w, 5)
	w.destroy(int(e.id), "test", 1)
	_run(w, 3)
	check_eq([int(c.losses), c.elements.size(), w.sys_state.companies.refill.size()], [2, 1, 2], "two lost once each, a replacement for each")
	_whole(w, c, "after the bunker")


func test_missions_wait_for_those_below() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["ifv", 2]], _near(e))
	var gid := int(c.platoons[0])
	for uid in _of(w, c, "ifv"):
		_below(w, e, uid)
	w.step()
	var cmd := {"type": "set_mission", "issuer": 0, "officer_id": int(_g(w, gid).officer), "mission": "attack_area", "target": Vector2(30, 30)}
	check_eq(w.preview_command(cmd), "All units of this officer are in a bunker, the UGV Bay or the Hangar: send them out first.", "nobody could go")
	check(Ops.all_indoors(w, _g(w, gid)), "all indoors")


func test_off_counts_as_before() -> void:
	var w := _world()   # without design13: as in G12, whatever that means for the company
	var e := _shop(w)
	var c := _company(w, [["ifv", 2]], _near(e))
	_below(w, e, _of12(w, c)[0])
	_run(w, 5)
	check_eq([c.elements.size(), int(c.losses)], [1, 1], "G12's count")
	check(not c.has("lost13") and not c.has("staff13") and not c.has("line13") and not w.sys_state.has("reorg13"), "no new key")
	for cmd in [_split_cmd(c, [int(c.platoons[0])]), _merge_cmd(c, c), _move_cmd(int(c.platoons[0]), c), _refit_cmd(c, e, 1), {"type": "reorg13_cancel", "issuer": 0, "job_id": 1}]:
		check_eq(w.preview_command(cmd), "Designs, blueprints and templates are not on in this match.", String(cmd.type))
	check_eq([G.page(w, int(c.id)), G.refit_of(w, int(c.id)), G.inside(w), G.audit(w)], [{}, {}, {}, []], "nothing to read")


func _of12(w: SimWorld, c: Dictionary) -> Array:
	return Companies.units_of(w, c).filter(func(id): return String(w.entities[id].def) == "ifv")


# ================================================================ split, merge, transfer
func test_split_and_merge_back() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["ifv", 6], ["rifle_squad", 10]], _near(e))
	c.refill = true
	var p1 := int(c.platoons[0])
	var p2 := int(c.platoons[1])
	var lt := int(_g(w, p2).officer)
	var cap := int(c.captain)
	w.entities[lt].xp = 500.0
	w.destroy(int(_g(w, p2).members[0]), "test", 1)   # an IFV of platoon 2: a loss and a replacement
	w.step()
	check_eq([int(c.losses), c.lost13, w.sys_state.companies.refill.size()], [1, {p2: 1}, 1], "a loss of platoon 2")
	w.sys_state.companies.refill[0].paid = {"credits": 350, "salvage": 150, "ore": 100}
	w.sys_state.companies.refill[0].progress = 0.5
	var before := _ledger(w)
	var groups: Dictionary = w.sys_state.ops.groups.duplicate(true)
	var elements: Array = c.elements.map(func(el): return [int(el.id), el.units.duplicate(), int(el.platoon)])
	check_eq(_reorganize(w, _split_cmd(c, [p2], "Second Company"), "split"), "", "split")
	var n: Dictionary = w.sys_state.companies.companies[int(w.sys_state.companies.next_cid) - 1]
	check_eq([n.name, n.platoons, c.platoons, int(n.captain), int(c.captain)], ["Second Company", [p2], [p1], lt, cap], "the lieutenant leads the new company")
	check_eq([c.elements.size(), n.elements.size(), int(n.losses), int(c.losses), bool(n.refill)], [8, 7, 1, 0, true], "elements and losses by platoon")
	check_eq(int(w.sys_state.companies.refill[0].company), int(n.id), "the replacement, half built and paid, goes along")
	check_eq([int(n.confused_until), n.line13[0].what, n.line13[0].n, c.line13[0].n, c.line13[0].other], [0, "split", 7, -7, int(n.id)], "nobody is confused; both have it in their line")
	check(int(_g(w, p2).officer) != lt and int(_g(w, p2).stand13) == int(_g(w, p2).officer), "a soldier stands in as lieutenant")
	_whole(w, c, "the old one")
	_whole(w, n, "the new one")
	_run(w, 40)
	check_eq(w.sys_state.get("command_net", {}).get("confused", {}), {}, "the radio net saw no leader die")
	var cid := int(n.id)
	check_eq(_reorganize(w, _merge_cmd(n, c), "merge"), "", "merge back")
	check(not w.sys_state.companies.companies.has(cid) and int(w.sys_state.companies.next_cid) == cid + 1, "the number is not used again")
	check_eq([int(_g(w, p2).officer), int(c.captain), String(w.entities[lt].rank_role)], [lt, cap, "lieutenant"], "the lieutenant has his platoon back")
	check(not _g(w, p2).has("stand13") and _g(w, p2).members == groups[p2].members, "the soldier is back in his old place")
	check_eq(c.elements.map(func(el): return [el.units, int(el.platoon)]).size(), elements.size(), "all elements")
	for el in elements:
		check(c.elements.any(func(x): return x.units == el[1] and int(x.platoon) == el[2]), "element %s" % str(el))
	var after := _ledger(w)
	for k in ["units", "elements", "losses", "xp", "officers"]:
		check_eq(after[k], before[k], "there and back: %s" % k)
	check_eq([int(c.losses), c.lost13], [1, {p2: 1}], "the losses are back with their platoon")
	_whole(w, c, "merged")
	_clean()


func test_transfer_moves_one_platoon() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var a := _company(w, [["ifv", 16]], _near(e))
	var b := _company(w, [["ifv", 3]], _near(e, Vector2i(10, 8)))
	var gid := int(a.platoons[1])
	var lt := int(_g(w, gid).officer)
	w.sys_state.companies.refill.append({"id": 900, "owner": 0, "company": int(a.id), "item": "ifv", "platoon": gid, "paid": {"credits": 350}, "progress": 0.2})
	w.sys_state.companies.refill.append({"id": 901, "owner": 0, "company": int(a.id), "item": "ifv", "platoon": int(a.platoons[0]), "paid": {}, "progress": 0.0})
	var some := int(_g(w, gid).members[0])
	w.entities[some].order = {"type": "hold"}
	check_eq(_reorganize(w, _move_cmd(gid, b), "transfer"), "", "transfer")
	check_eq([a.platoons.size(), b.platoons, a.elements.size(), b.elements.size()], [1, [int(b.platoons[0]), gid], 8, 11], "one platoon")
	check_eq([int(_g(w, gid).officer), String(w.entities[lt].rank_role), int(w.entities[lt].company)], [lt, "lieutenant", int(b.id)], "with its lieutenant")
	check_eq(w.sys_state.companies.refill.map(func(r): return int(r.company)), [int(b.id), int(a.id)], "each replacement with its platoon")
	var ids: Array = b.elements.map(func(el): return int(el.id))
	check_eq(ids, range(1, 12), "the elements get new numbers in the new company")
	check(b.elements.all(func(el): return el.units.all(func(u): return int(w.entities[u].element) == int(el.id))), "the units know them")
	_whole(w, a, "from")
	_whole(w, b, "to")
	_run(w, 100)
	check_eq(String(w.entities[some].order.type), "hold", "orders stand")
	_clean()


func test_members_below_ground_go_along() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["ifv", 16]], _near(e))
	var gid := int(c.platoons[1])
	var lt := int(_g(w, gid).officer)
	var v := int(_g(w, gid).members[0])
	Understrike.quarter_squad(w, e, [lt])
	_below(w, e, v)
	w.step()
	check_eq(_reorganize(w, _split_cmd(c, [gid]), "split below"), "", "split with the lieutenant below")
	var n := Companies.companies_of(w, 0)[1] as Dictionary
	check_eq([int(n.captain), String(G.unit_of(w, lt).rank_role), int(G.unit_of(w, v).company)], [lt, "captain", int(n.id)], "both are of the new company")
	check_eq(String(n.name), "Company %d" % int(n.id), "without a name it gets one")
	check(int(_g(w, gid).officer) != v, "one who can take orders leads the platoon")
	_run(w, 200)
	check_eq([int(n.losses), int(c.losses), n.elements.size()], [0, 0, 8], "nobody is lost")
	check_eq(_reorganize(w, _merge_cmd(c, n), "merge below"), "", "the old one into the new one")
	check_eq(int(n.captain), lt, "its captain stays")
	_whole(w, n, "merged")
	_clean()


func test_the_second_captain_serves_on() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var a := _company(w, [["ifv", 3]], _near(e))
	var b := _company(w, [["rifle_squad", 2]], _near(e, Vector2i(10, 8)))
	var cap := int(a.captain)
	var gid := int(a.platoons[0])
	check_eq(_reorganize(w, _merge_cmd(a, b), "merge"), "", "merge")
	check_eq(b.staff13, [cap], "an officer without a post")
	check(_g(w, gid).members.has(cap) and not w.entities[cap].has("rank_role"), "he serves in the first platoon that came")
	check(Companies.units_of(w, b).has(cap), "and hears the orders of the company")
	w.destroy(int(_g(w, gid).officer), "test", 1)
	_run(w, 3)
	w.destroy(int(b.captain), "test", 1)
	w.step()
	check(String(w.entities[cap].get("rank_role", "")) != "" or b.staff13 == [cap], "he is still on the list")
	_whole(w, b, "after losses")
	w.destroy(cap, "test", 1)
	_run(w, 2)
	check(not b.has("staff13"), "dead he is off it")
	_clean()


## The captain rose from the ranks of a platoon that is split off, a squad serves under two lieutenants, and one man under nobody: the cut is clean.
func test_a_cut_through_squads() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["rifle_squad", 16]], _near(e))
	var p1 := int(c.platoons[0])
	var p2 := int(c.platoons[1])
	w.destroy(int(_g(w, p1).officer), "test", 1)
	w.destroy(int(_g(w, p2).officer), "test", 1)
	_run(w, 3)
	w.destroy(int(c.captain), "test", 1)
	_run(w, 220)
	var cap := int(c.captain)
	var home := int((c.elements.filter(func(el): return el.units.has(cap))[0] as Dictionary).platoon)
	var other := p1 if home == p2 else p2
	var squad: Dictionary = c.elements.filter(func(el): return int(el.platoon) == home and not el.units.has(cap))[0]
	var guest := int(squad.units[3])
	var nobody := int(squad.units[2])
	_g(w, home).members.erase(guest)
	_g(w, other).members.append(guest)
	_g(w, home).members.erase(nobody)
	check_eq(_reorganize(w, _split_cmd(c, [home]), "cut"), "", "the captain's own old platoon goes")
	var n := Companies.companies_of(w, 0)[1] as Dictionary
	check_eq([int(c.captain), int(w.entities[cap].company), w.entities[cap].has("element")], [cap, int(c.id), false], "he stays and leaves his squad")
	check_eq(int(w.entities[guest].company), int(n.id), "the guest goes with his squad")
	check(_g(w, home).members.has(guest) and not _g(w, other).members.has(guest), "and serves under its lieutenant")
	check_eq(int(w.entities[nobody].company), int(n.id), "so does the one under nobody")
	check_eq(c.elements.size() + n.elements.size(), 16, "sixteen squads")
	_whole(w, c, "old")
	_whole(w, n, "new")
	_clean()


func test_armies() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var cs := []
	for i in 3:
		cs.append(_company(w, [["ifv", 16 if i == 0 else 1]], _near(e, Vector2i(10, i * 5))))
	var com := w.spawn_unit("a_commander", 0, Vector2(_near(e)))
	w.entities[com].rank_role = "commander"
	check_eq(_do(w, {"type": "form_army", "issuer": 0, "commander_id": com, "company_ids": [int(cs[0].id), int(cs[1].id)]}), "", "an army of two")
	var army: Dictionary = w.sys_state.companies.armies.values()[0]
	check_eq(w.preview_command(_merge_cmd(cs[1], cs[0])), G.ARMY_ONE, "not down to one company")
	check_eq(_reorganize(w, _split_cmd(cs[0], [int(cs[0].platoons[1])]), "split in an army"), "", "split")
	check_eq([army.companies.size(), int(Companies.companies_of(w, 0)[3].army)], [3, int(army.id)], "the new company joins the army")
	check_eq(_reorganize(w, _merge_cmd(cs[1], cs[2]), "leave the army"), "", "merge out of the army")
	check_eq([army.companies.size(), army.companies.has(int(cs[1].id)), int(cs[2].army)], [2, false, -1], "it is off the army's list")
	_run(w, 5)
	check(w.sys_state.companies.armies.has(int(army.id)), "the army stands")
	_clean()


func test_what_is_refused() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["ifv", 16]], _near(e))
	var big := _company(w, [["ifv", 30]], _near(e, Vector2i(-14, 0)))
	var one := _company(w, [["ifv", 1]], _near(e, Vector2i(10, 8)))
	var theirs := _company(w, [["m_scout" if not Content.production("m_scout").is_empty() else "ifv", 16]], _near(e, Vector2i(0, 16)), 1)
	var p1 := int(c.platoons[0])
	var p2 := int(c.platoons[1])
	var no := func(cmd: Dictionary, why: String, what: String) -> void:
		var hash := w.state_hash()
		check_eq(w.preview_command(cmd), why, what)
		check_eq(w.state_hash(), hash, "%s: nothing changed" % what)
	no.call(_split_cmd(theirs, [int(theirs.platoons[0])]), G.NOT_YOURS, "their company")
	no.call(_split_cmd({"id": 777}, [1]), G.NOT_YOURS, "no company")
	no.call(_split_cmd(c, [p1, p2]), G.KEEP_ONE, "all platoons")
	no.call(_split_cmd(one, [int(one.platoons[0])]), G.KEEP_ONE, "the only one")
	no.call(_split_cmd(c, []), G.CHOOSE, "none")
	no.call(_split_cmd(c, [int(big.platoons[0])]), G.CHOOSE, "another company's")
	no.call(_split_cmd(c, [p1, 9999]), G.CHOOSE, "one that is not there")
	no.call(_split_cmd(c, [p1], "x".repeat(25)), G.NAME_WORDS, "a long name")
	no.call(_merge_cmd(c, c), G.TWO, "with itself")
	no.call(_merge_cmd(c, theirs), G.NOT_YOURS, "with theirs")
	no.call(_merge_cmd(theirs, c), G.NOT_YOURS, "theirs with ours")
	no.call(_merge_cmd(c, big), "Together they would have 46 elements; 45 are allowed.", "46")
	no.call(_move_cmd(p1, c), G.THERE, "to where it is")
	no.call(_move_cmd(int(one.platoons[0]), c), G.NO_PLATOON, "its last platoon")
	no.call(_move_cmd(int(theirs.platoons[0]), c), G.PLATOON, "their platoon")
	no.call(_move_cmd(p1, theirs), G.NOT_YOURS, "to them")
	for i in 8:
		w.sys_state.companies.refill.append({"id": 900 + i, "owner": 0, "company": int(big.id), "item": "ifv", "platoon": int(big.platoons[0]), "paid": {}, "progress": 0.0})
	no.call(_move_cmd(p1, big), "Together they would have 46 elements with the replacements on order; 45 are allowed.", "38 and 8")
	w.sys_state.companies.refill.pop_back()
	check_eq(w.preview_command(_move_cmd(p1, big)), "", "45 are allowed")
	for bad in [{"company_id": 1.0}, {"company_id": "1"}, {"platoons": 3}, {"platoons": [1.5]}, {"name": 7}]:
		no.call(_split_cmd(c, [p1]).merged(bad, true), "This order is not valid.", "%s is not converted" % str(bad))
	_g(w, p1).mission = {"type": "attack_area", "target": Vector2(9, 9)}
	no.call(_split_cmd(c, [p1]), "Platoon %d is on a mission: cancel it first." % p1, "split on a mission")
	no.call(_merge_cmd(c, one), "Platoon %d is on a mission: cancel it first." % p1, "merge on a mission")
	no.call(_move_cmd(p1, one), "Platoon %d is on a mission: cancel it first." % p1, "move on a mission")
	check_eq(w.preview_command(_split_cmd(c, [p2])), "", "the other platoon may go")
	check_eq(w.preview_command(_move_cmd(p2, one)), "", "or change")
	_g(w, p1).mission = {}
	c.confused_until = w.tick + 50
	for cmd in [_split_cmd(c, [p1]), _merge_cmd(c, one), _merge_cmd(one, c), _move_cmd(p1, one), _move_cmd(int(big.platoons[0]), c)]:
		if cmd.type != "reorg13_transfer" or int(cmd.to_company) == int(one.id):
			no.call(cmd, G.CONFUSED, "%s while confused" % cmd.type)
	c.confused_until = 0
	Plans.state(w).plans[5] = {"id": 5, "owner": 0, "formation": {"kind": "company", "id": int(c.id)}, "active": true}
	no.call(_split_cmd(c, [p1]), "%s follows plan 5: cancel the plan first." % c.name, "split under a plan")
	no.call(_merge_cmd(c, one), "%s follows plan 5: cancel the plan first." % c.name, "merge under a plan")
	Plans.state(w).plans[5].formation = {"kind": "platoon", "id": p1}
	no.call(_move_cmd(p1, one), "Platoon %d follows plan 5: cancel the plan first." % p1, "move under a plan")
	check_eq(w.preview_command(_move_cmd(p2, one)), "", "the other platoon is free")
	Plans.state(w).plans.clear()
	w.sys_state.ai_cmd = {"ver": 1, "slots": {0: {1: {"spec": {"companies": [int(c.id)]}}}}, "ally": {}, "wave": {}}
	no.call(_split_cmd(c, [p1]), "%s is led by the AI commander in slot 2: take it back first." % c.name, "under an AI commander")
	w.sys_state.erase("ai_cmd")
	for uid in _g(w, p1).members:   # only its lieutenant is left
		w.entities.erase(uid)
	_g(w, p1).members = []
	w.cache.clear()
	no.call(_split_cmd(c, [p1]), G.NO_SOLDIERS, "nobody to lead")
	w.entities.erase(int(_g(w, p1).officer))
	w.cache.clear()
	no.call(_split_cmd(c, [p1]), G.NO_LEADER, "nobody at all")


func test_other_factions_and_old_saves() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["mbt", 16]], _near(e))
	var did := _design(w, "Plated", "mbt", PLATES)
	var cmds := [_split_cmd(c, [int(c.platoons[0])]), _merge_cmd(c, c), _move_cmd(int(c.platoons[0]), c), _refit_cmd(c, e, did), {"type": "reorg13_cancel", "issuer": 0, "job_id": 1}]
	check_eq(w.preview_command(cmds[3]), "", "allowed for us")
	e.owner = 1
	check(w.preview_command(cmds[3]) != "", "not in a captured bunker")
	e.owner = 0
	for def in ["machine", "human_b"]:
		w.factions[0].faction_def = def
		var hash := w.state_hash()
		for cmd in cmds:
			check_eq(w.preview_command(cmd), "Only Modern Human sides can do this.", "%s %s" % [def, cmd.type])
		check_eq(w.state_hash(), hash, "%s: nothing changed" % def)
		check_eq([G.page(w, int(c.id)), G.audit(w)], [{}, []], "%s has no page" % def)
	w.factions[0].faction_def = "human_a"
	var d := w.to_dict().duplicate(true)   # a match saved before this slice: without the rule
	d.sys_state.erase("design13")
	var old := SimWorld.from_dict(d)
	for cmd in cmds:
		check_eq(old.preview_command(cmd), "Designs, blueprints and templates are not on in this match.", "old save: %s" % cmd.type)
	old.run_ticks(50)
	check(not old.sys_state.has("reorg13"), "and it stays without")


## The plan's row: twelve vehicles, one small Workshop. None waits without saying why, and all get their turn.
func test_twelve_to_one_small_workshop() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["mbt", 12]], _near(e, Vector2i(12, 0)))
	_stands(w, c)
	_ok(w, _refit_cmd(c, e, _design(w, "Plated", "mbt", PLATES)), "refit")
	var silent := {}
	var most := [0]
	var evs := _run(w, 24000, func():
		for job in w.sys_state.reorg13.jobs.values():
			for uid in job.members:
				silent[uid] = 0 if String(job.info[uid].why) != "" or not G.LIVE.has(job.members[uid]) else int(silent.get(uid, 0)) + 1
				most[0] = maxi(most[0], silent[uid])
		return w.sys_state.reorg13.jobs.is_empty())
	check_eq(_refit_done(w, evs).get("refitted"), 12, "all twelve")
	check(most[0] <= 900, "none stood %d ticks without a reason" % most[0])
	check_eq(int(c.losses), 0, "no loss")
	_clean()


func test_a_mission_leaves_those_in_refit_alone() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["mbt", 3]], _near(e, Vector2i(12, 0)))
	_stands(w, c)
	_ok(w, _refit_cmd(c, e, _design(w, "Plated", "mbt", PLATES)), "refit")
	_ok(w, {"type": "set_mission", "issuer": 0, "officer_id": int(_g(w, int(c.platoons[0])).officer), "mission": "attack_area", "target": Vector2(int(w.map.w) / 2, int(w.map.h) / 2)}, "a mission")
	check_eq(_until_done(w).get("refitted"), 3, "all three are refitted although their platoon has a mission")


func test_the_line_keeps_twelve() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var a := _company(w, [["ifv", 16]], _near(e))
	var b := _company(w, [["ifv", 1]], _near(e, Vector2i(10, 8)))
	var gid := int(a.platoons[1])
	for i in 14:
		check_eq(_reorganize(w, _move_cmd(gid, b if i % 2 == 0 else a), "move %d" % i), "", "move %d" % i)
	check_eq([a.line13.size(), b.line13.size(), a.line13[-1].n], [12, 12, 8], "the last twelve")
	_whole(w, a, "at last")
	var page := G.page(w, int(a.id))
	page.line.clear()
	page.platoons.clear()
	check_eq([a.line13.size(), G.page(w, int(a.id), 1)], [12, {}], "the page is a copy, and not for the other side")


# ================================================================ company refit
func _stands(w: SimWorld, c: Dictionary) -> void:
	_run(w, 200, func(): return Companies.units_of(w, c).all(func(id): return not bool(w.entities[id].moving)))


func _refit_done(w: SimWorld, evs: Array) -> Dictionary:
	for ev in evs:
		if ev.type == "Reorg13RefitDone":
			return ev
	return {}


## What the refits took so far, by the journal: credits, salvage, ore.
func _spent(w: SimWorld) -> Array:
	var out := [0, 0, 0]
	for entry in w.factions[0].journal:
		if String(entry.cause).begins_with("retrofit13"):
			out[0] -= int(entry.get("credits", 0))
			out[1] -= int(entry.get("salvage", 0))
			out[2] -= int(entry.get("ore", 0))
	return out


func _money(w: SimWorld) -> Array:
	return [int(w.factions[0].credits), int(w.factions[0].stock.salvage), int(w.factions[0].stock.ore)]


func _until_done(w: SimWorld, most := 9000) -> Dictionary:
	var evs := _run(w, most, func(): return w.sys_state.reorg13.jobs.is_empty())
	check(w.sys_state.reorg13.jobs.is_empty(), "the finished job is gone")
	return _refit_done(w, evs)


func test_a_company_is_refitted_and_comes_back() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["mbt", 3], ["ifv", 1]], _near(e, Vector2i(14, 0)))
	_stands(w, c)
	var did := _design(w, "Plated", "mbt", PLATES)
	var tanks := _of(w, c, "mbt")
	var offer := G.offer(w, 0, int(c.id), int(e.id), did)
	check_eq([offer.error, offer.go, offer.cost, offer.members.size()], ["", 3, {"credits": 420, "salvage": 180, "ore": 90}, 3], "the price before the order")
	var before := _money(w)
	_ok(w, _refit_cmd(c, e, did), "refit")
	check_eq(_money(w), before, "nothing is paid at the order")
	check_eq(w.preview_command(_refit_cmd(c, e, did)), G.ALREADY, "once")
	check_eq(w.preview_command(_merge_cmd(c, c)), G.TWO, "")
	var most := [0]
	var texts := {}
	var evs := _run(w, 9000, func():
		var in_there := 0
		for f in e.understrike_floors:
			in_there += f.vehicles.filter(func(v): return D.packs_of(v).is_empty()).size()
		most[0] = maxi(most[0], in_there)
		texts[String(G.refit_of(w, int(c.id)).get("text", ""))] = true
		return w.sys_state.reorg13.jobs.is_empty())
	var end := _refit_done(w, evs)
	check_eq([end.get("refitted"), end.get("lost"), end.get("skipped")], [3, 0, 0], "all three")
	check_eq(most[0], 1, "one at a time below: the others wait outside")
	check(tanks.all(func(id): return w.entities.has(id) and D.packs_of(w.entities[id]) == PLATES), "all up again with their plates")
	check_eq(_spent(w), [420, 180, 90], "the price of three")
	check_eq([before[1] - _money(w)[1], before[2] - _money(w)[2]], [180, 90], "from the stock")
	check(texts.keys().any(func(t): return t.begins_with("Refit 1 of 3: ")), "the card counts: %s" % str(texts.keys().slice(0, 12)))
	check_eq([int(c.losses), c.elements.size()], [0, 4], "no loss")
	_run(w, 400)
	check(tanks.all(func(id): return (w.entities[id].pos as Vector2).distance_to(w.entities[int(_g(w, int(c.platoons[0])).officer)].pos) < 8.0), "back with their lieutenant")
	check_eq(w.preview_command(_refit_cmd(c, e, did)), "Every Main Battle Tank of this company already has these packages.", "nothing left to do")
	_whole(w, c, "refitted")
	_clean()


func test_the_full_workshop_takes_more_and_they_may_stay() -> void:
	var w := _reorg_world()
	var e := _shop(w, true)
	var c := _company(w, [["ifv", 4]], _near(e, Vector2i(6, 0)))
	_stands(w, c)
	var did := _design(w, "Plated", "ifv", PLATES)
	_ok(w, _refit_cmd(c, e, did, false), "refit")
	var most := [0]
	var evs := _run(w, 9000, func():
		most[0] = maxi(most[0], w.sys_state.reorg13.jobs.values().map(func(j): return j.members.values().count("shop") + j.members.values().count("in")).max() if not w.sys_state.reorg13.jobs.is_empty() else 0)
		return w.sys_state.reorg13.jobs.is_empty() or w.sys_state.reorg13.jobs.values()[0].why == G.FULL_FLOORS)
	check(most[0] >= 2, "two at once below: %d" % most[0])
	var end := _refit_done(w, evs)
	check_eq(end.get("refitted"), 4, "all four: %s" % str(w.sys_state.reorg13))
	check(_of(w, c, "ifv").all(func(id): return G.in_bunker(w, id)), "they stay below")
	check_eq(int(c.losses), 0, "and are no loss")
	_clean()


func test_who_goes_and_who_does_not() -> void:
	var w := _reorg_world()
	var bs := _bunkers(w, 2)
	_link(w, bs[0], bs[1])
	var e: Dictionary = bs[0]
	var c := _company(w, [["mbt", 5]], _near(e, Vector2i(8, 0)))
	_stands(w, c)
	var v := _of(w, c, "mbt")
	var did := _design(w, "Plated", "mbt", PLATES)
	D.fit(w, w.entities[v[0]], PLATES, "Plated", did, {})                 # has them
	_below(w, e, v[1])                                                     # in this bunker
	_below(w, bs[1], v[2]).force13 = true                                  # in the reaction force of the other
	_below(w, bs[1], v[3], 1)                                              # in the other bunker, free
	_run(w, 5)
	for i in [1, 3]:
		G.unit_of(w, v[i])[Trips13.PARK_WHY] = "x"
	var rows := {}
	for m in G.offer(w, 0, int(c.id), int(e.id), did).members:
		rows[int(m.id)] = m.why
	check_eq(rows, {v[0]: "The Main Battle Tank already has these packages.", v[1]: "", v[2]: "The Main Battle Tank is in the reaction force: take it off first.", v[3]: "", v[4]: ""}, "who goes")
	var order := _refit_cmd(c, e, did)
	check_eq(w.preview_command(order), "", "refit")
	bs[1].understrike_lift = {"phase": "travelling", "units": [], "ids": []}   # its lift is busy: nothing but the order itself can end the wait of the one there
	G.apply(w, order)
	for i in [1, 3]:
		check(not G.unit_of(w, v[i]).has(Trips13.PARK_WHY), "the old wait of vehicle %d for a parking spot ends (B-303)" % i)
	bs[1].erase("understrike_lift")
	check_eq([w.sys_state.reorg13.jobs[1].members[v[1]], w.sys_state.reorg13.jobs[1].members[v[3]]], ["shop", "up"], "one is there, one comes up from the other bunker first")
	var end := _until_done(w)
	check_eq([end.get("refitted"), end.get("lost"), end.get("skipped")], [3, 0, 2], "three of five")
	check(w.entities.has(v[3]) and w.entities.has(v[4]) and G.in_bunker(w, v[1]), "those from outside are out again, the one that lived there stays")
	var did2 := _design(w, "Masted", "ifv", PLATES)
	check_eq(w.preview_command(_refit_cmd(c, e, did2)), "No vehicle of this company is a Infantry Fighting Vehicle." if Content.unit("ifv").name == "Infantry Fighting Vehicle" else G.NO_BASE % Content.unit("ifv").name, "no such base")
	bs[1].understrike_floors[0].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	check_eq(w.preview_command(_refit_cmd(c, bs[1], did)), G.NO_SHOP, "no Workshop")
	check_eq(w.preview_command(_refit_cmd(c, e, 99)), "That design is gone.", "no design")
	check_eq(w.preview_command({"type": "reorg13_cancel", "issuer": 0, "job_id": 1}), G.GONE_JOB, "finished")
	_clean()


func test_cancel_gives_back_what_the_single_cancel_gives() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["mbt", 3]], _near(e, Vector2i(6, 0)))
	_stands(w, c)
	var did := _design(w, "Plated", "mbt", PLATES)
	var before := _money(w)
	_ok(w, _refit_cmd(c, e, did), "refit")
	_run(w, 3000, func(): return not w.sys_state.get("retrofit13", {}).get("jobs", {}).is_empty() and int(w.sys_state.retrofit13.jobs.values()[0].left) == 150)
	var job: Dictionary = w.sys_state.retrofit13.jobs.values()[0]
	check_eq([job.phase, int(job.left), int(job.group)], ["work", 150, 1], "half way")
	var evs := do_cmd(w, 0, {"type": "reorg13_cancel", "issuer": 0, "job_id": 1})
	check_eq(rejected_reason(evs), "", "cancel")
	check_eq(_spent(w), [70, 30, 15], "half the price of the one at work comes back")
	check_eq([before[1] - _money(w)[1], before[2] - _money(w)[2]], [30, 15], "to the stock")
	check_eq(w.preview_command({"type": "reorg13_cancel", "issuer": 0, "job_id": 1}), G.GONE_JOB, "once")
	check_eq(w.preview_command(_refit_cmd(c, e, did)), "", "a new order may come at once")
	var end := _until_done(w, 2000)
	check_eq([end.get("refitted"), end.get("skipped")], [0, 3], "none has it")
	check(_of(w, c, "mbt").all(func(id): return w.entities.has(id)), "the one below came up again")
	_clean()


func test_the_players_own_orders_come_first() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["mbt", 3]], _near(e, Vector2i(14, 0)))
	_stands(w, c)
	var did := _design(w, "Plated", "mbt", PLATES)
	var v := _of(w, c, "mbt")
	_ok(w, _refit_cmd(c, e, did), "refit")
	_run(w, 12)
	_do(w, {"type": "move", "issuer": 0, "unit_ids": [v[2]], "target": Vector2(_near(e, Vector2i(16, 6)))})
	var job: Dictionary = w.sys_state.reorg13.jobs[1]
	check_eq([job.members[v[2]], job.info[v[2]].why], ["skip", G.TAKEN], "the player sent it elsewhere")
	_run(w, 3000, func(): return w.sys_state.has("retrofit13"))
	var uid := int(w.sys_state.retrofit13.jobs.keys()[0])
	_do(w, {"type": "retrofit13_cancel", "issuer": 0, "building_id": int(e.id), "vehicle_id": uid})
	check_eq([job.members[uid], job.info[uid].why], ["skip", G.TAKEN], "and took one out of the Workshop")
	var end := _until_done(w)
	check_eq([end.get("refitted"), end.get("skipped")], [1, 2], "the third is refitted")
	check(G.in_bunker(w, uid), "the one he took stays where he left it")
	_clean()


func test_losses_and_a_lost_bunker() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["mbt", 4]], _near(e, Vector2i(6, 0)))
	_stands(w, c)
	var did := _design(w, "Plated", "mbt", PLATES)
	_ok(w, _refit_cmd(c, e, did), "refit")
	_run(w, 3000, func(): return w.sys_state.has("retrofit13"))
	var below := int(w.sys_state.retrofit13.jobs.keys()[0])
	var outside: Array = _of(w, c, "mbt").filter(func(id): return id != below)
	w.destroy(outside[0], "test", 1)
	_run(w, 12)
	check_eq(int(w.sys_state.reorg13.jobs[1].lost), 1, "one lost outside")
	w.destroy(int(e.id), "test", 1)
	var end := _until_done(w, 50)
	check_eq([end.get("refitted"), end.get("lost"), end.get("skipped")], [0, 2, 2], "one lost below, two are left")
	check_eq([int(c.losses), c.elements.size()], [2, 2], "two elements lost")
	_whole(w, c, "after it")


func test_a_captured_bunker_ends_it() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["mbt", 2]], _near(e, Vector2i(6, 0)))
	_stands(w, c)
	var did := _design(w, "Plated", "mbt", PLATES)
	_ok(w, _refit_cmd(c, e, did), "refit")
	_run(w, 3000, func(): return w.sys_state.has("retrofit13"))
	e.owner = 1
	var end := _until_done(w, 50)
	check_eq([end.get("refitted"), end.get("lost"), end.get("skipped")], [0, 0, 2], "it is no longer ours")
	check_eq(c.elements.size(), 2, "the company keeps both")


func test_without_ore_it_waits_and_says_so() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["mbt", 1]], _near(e, Vector2i(6, 0)))
	_stands(w, c)
	var did := _design(w, "Plated", "mbt", PLATES)
	w.factions[0].stock.ore = 10
	_ok(w, _refit_cmd(c, e, did), "refit")
	_run(w, 900)
	var text := String(G.refit_of(w, int(c.id)).text)
	check(text.begins_with("Refit 0 of 1: ") and text.to_lower().contains("ore"), "what is missing: %s" % text)
	w.factions[0].stock.ore = 500
	check_eq(_until_done(w).get("refitted"), 1, "then it goes on")
	_clean()


# ================================================================ saves
func _roundtrip(w: SimWorld, label: String, ticks := 2000) -> void:
	var path := "user://reorg13-%s.sav" % label.replace(" ", "_")
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "%s: loads" % label):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % label)
	var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
	loaded.run_ticks(ticks)
	twin.run_ticks(ticks)
	check_eq(loaded.state_hash(), twin.state_hash(), "%s: equal hash %d ticks on" % [label, ticks])
	check_eq(Network13.count_check(loaded), [], "%s: the books balance" % label)


func test_saves_in_every_state() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["mbt", 3], ["ifv", 13]], _near(e, Vector2i(10, 0)))
	c.refill = true
	w.destroy(int(_g(w, int(c.platoons[1])).members[0]), "test", 1)
	_stands(w, c)
	_reorganize(w, _split_cmd(c, [int(c.platoons[1])]), "split")
	_roundtrip(w, "split", 300)
	var n := Companies.companies_of(w, 0)[1] as Dictionary
	var did := _design(w, "Plated", "mbt", PLATES)
	var whom: Dictionary = c if _of(w, c, "mbt").size() >= _of(w, n, "mbt").size() else n
	_ok(w, _refit_cmd(whom, e, did), "refit")
	var seen := {}
	for i in 6000:
		w.step()
		if w.sys_state.reorg13.jobs.is_empty():
			break
		for phase in w.sys_state.reorg13.jobs.values()[0].members.values():
			if not seen.has(phase):
				seen[phase] = true
				_roundtrip(w, "refit %s" % phase, 2000 if phase == "shop" else 400)
	check(seen.has("go") and seen.has("in") and seen.has("shop") and seen.has("out") and seen.has("done"), "every phase: %s" % str(seen.keys()))
	_reorganize(w, _merge_cmd(n, c), "merge")
	_roundtrip(w, "merged", 300)


func test_reading_changes_nothing() -> void:
	var w := _reorg_world()
	var e := _shop(w)
	var c := _company(w, [["mbt", 2], ["ifv", 14]], _near(e))
	_company(w, [["ifv", 2]], _near(e, Vector2i(10, 8)))
	var did := _design(w, "Plated", "mbt", PLATES)
	_ok(w, _refit_cmd(c, e, did), "refit")
	var before := w.state_hash()
	var page := G.page(w, int(c.id), 0)
	check_eq([page.platoons.size(), page.others.size(), page.refit.n], [2, 1, 2], "the page")
	check_eq(page.platoons[0].split, "%s is being refitted: cancel that refit first." % c.name, "with the reasons")
	page.refit.members.clear()
	G.offer(w, 0, int(c.id), int(e.id), did).cost.clear()
	check_eq(w.state_hash(), before, "a copy every time")


# ================================================================ random play
## Companies split, merged, moved, refitted, sent below and shot at in random order: at every tick each member is in one company, no money is lost or made by a
## reorganization, and every replacement and officer is accounted for.
func _random(seed: int) -> void:
	var w := _reorg_world({"seed": seed})
	var bs := _bunkers(w, 3)
	_link(w, bs[0], bs[1])
	bs[1].understrike_floors[0].room.full13 = "workshop"
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	for ring in range(5, 30):
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Companies.hq_of(w, 0).is_empty() and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell) == "":
				w.spawn_building("a_company_hq", 0, cell, true)
	w.factions[0].pop_cap_floor = 5000
	for i in 3:
		_company(w, [["mbt", 3], ["ifv", 9 + i * 4], ["rifle_squad", 2]], _near(bs[i], Vector2i(8, 2))).refill = true
	var dids := [_design(w, "Plated", "mbt", PLATES), _design(w, "Light", "ifv", PLATES)]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919
	var did := {"split": 0, "merge": 0, "transfer": 0, "refit": 0, "cancel": 0, "refused": 0, "done": 0, "lost": 0, "fallen": 0}
	var bought := {}   # refill id -> what was paid, as last seen
	var spent := 0
	for step in 200:
		var cs := Companies.companies_of(w, 0)
		if cs.is_empty():
			break
		var c: Dictionary = cs[rng.randi() % cs.size()]
		var all := G.people(w, c)
		var ids: Array = all.keys()
		ids.sort()
		var some := int(ids[rng.randi() % ids.size()]) if not ids.is_empty() else -1
		var e: Dictionary = w.entities.get(int(bs[rng.randi() % 3].id), {})
		match rng.randi() % 12:
			0, 1, 2, 3, 4:   # any order that is allowed now; one that is not, once in a while
				var cmds := {"split": [], "merge": [], "transfer": []}
				for a in cs:
					for gid in a.platoons:
						cmds.split.append(_split_cmd(a, [gid]))
					for b in cs:
						cmds.merge.append(_merge_cmd(a, b))
						for gid in a.platoons:
							cmds.transfer.append(_move_cmd(int(gid), b))
				var legal := {}
				for k in cmds:
					legal[k] = cmds[k].filter(func(cmd): return w.preview_command(cmd) == "")
				var can: Array = ["split", "merge", "transfer"].filter(func(k): return not legal[k].is_empty())
				var what: String = ["split", "merge", "transfer"][rng.randi() % 3] if can.is_empty() else can[rng.randi() % can.size()]
				var from: Array = cmds[what] if can.is_empty() or rng.randf() < 0.2 else legal[what]
				if not from.is_empty():
					did[what if _reorganize(w, from[rng.randi() % from.size()], "seed %d step %d %s" % [seed, step, what]) == "" else "refused"] += 1
			5:
				var cmd := _refit_cmd(c, e, dids[rng.randi() % 2], rng.randf() < 0.7) if not e.is_empty() else {}
				if not e.is_empty() and w.preview_command(cmd) == "":
					do_cmd(w, 0, cmd)
					did.refit += 1
			6, 7:
				var jobs: Dictionary = w.sys_state.get("reorg13", {}).get("jobs", {})
				if not jobs.is_empty() and rng.randf() < 0.4:
					var cmd := {"type": "reorg13_cancel", "issuer": 0, "job_id": int(jobs.keys()[0])}
					if w.preview_command(cmd) == "":
						do_cmd(w, 0, cmd)
						did.cancel += 1
			8:
				for k in 3:
					some = int(ids[rng.randi() % ids.size()]) if not ids.is_empty() else -1
					if w.entities.has(some):
						w.destroy(some, "test", 1)
			9:
				if w.entities.has(some):
					do_cmd(w, 0, {"type": "move", "issuer": 0, "unit_ids": [some], "target": w.entities[some].pos + Vector2(rng.randi() % 9 - 4, rng.randi() % 9 - 4)})
			10:
				if not e.is_empty():
					var f: Dictionary = e.understrike_floors[rng.randi() % 3]
					var cmd := _cmd("understrike_lift", e, {"floor_id": int(f.id), "up": rng.randf() < 0.4})
					if w.preview_command(cmd) == "":
						do_cmd(w, 0, cmd)
			11:
				if step > 130 and rng.randf() < 0.3 and not e.is_empty():
					did.fallen += 1
					if rng.randf() < 0.5:
						w.destroy(int(e.id), "test", 1)
					else:
						e.owner = 1
		if step in [60, 110, 160]:
			_roundtrip(w, "seed %d step %d" % [seed, step], 300)
		for i in 1 + rng.randi() % 60:
			var led := _side_people(w)
			w.step()
			did.done += _count(w.events, "Reorg13RefitDone")
			var errs := Network13.count_check(w)
			if not errs.is_empty():
				check(false, "seed %d tick %d: %s" % [seed, w.tick, str(errs.slice(0, 3))])
				return
			var now := _side_people(w)
			for uid in led:
				if not now.has(uid) and not G.unit_of(w, uid).is_empty():
					check(false, "seed %d tick %d: unit %d (%s) lives and is in no company" % [seed, w.tick, uid, led[uid]])
					return
			for r in w.sys_state.companies.refill:
				if not r.paid.is_empty() and not bought.has(int(r.id)):
					bought[int(r.id)] = true
					spent += int(r.paid.get("credits", 0))
	did.lost = w.sys_state.companies.companies.values().reduce(func(sum, c): return sum + int(c.losses), 0)
	var book := 0
	for entry in w.factions[0].journal:
		if String(entry.cause).begins_with("refill:"):
			book -= int(entry.get("credits", 0))
	check(book >= spent and book - spent <= 600, "seed %d: each replacement was paid once: %d in the journal, %d seen" % [seed, book, spent])
	print("seed ", seed, " ", did, " refills ", bought.size())
	check(did.split > 2 and did.merge > 2 and did.transfer > 2 and did.refit > 0, "seed %d: it did something %s" % [seed, str(did)])
	check(bought.size() >= 4, "seed %d: replacements were bought and came: %d" % [seed, bought.size()])


func _side_people(w: SimWorld) -> Dictionary:
	var out := {}
	var seen := {}
	for c in Companies.companies_of(w, 0):
		var all := G.people(w, c, seen)
		for uid in all:
			out[uid] = String(all[uid].def)
	return out


func test_random_play_1() -> void:
	_random(1)


func test_random_play_2() -> void:
	_random(2)


func test_random_play_3() -> void:
	_random(3)


func test_random_play_4() -> void:
	_random(4)


func test_random_play_5() -> void:
	_random(5)


func test_random_play_6() -> void:
	_random(6)
