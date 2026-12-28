extends RefCounted
## G13 slice 3 POP-03: governance as a few policies with a real trade-off, at bunker or network scope (a bunker's own
## value wins over the network's), and what the civilian flag does. The words and numbers are in content13_s3.gd POLICIES
## (PROVISIONAL). sys_state.gov13 {"bunkers": {id: {policy: value}}, "net": {fid: {policy: value}}} exists only after the
## first order; a default value is never stored. No order here names a person.

const C3 = preload("res://sim/systems/content13_s3.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Power13 = preload("res://sim/systems/power13.gd")

const KEY := "gov13"


static func _sorted(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k


static func default_value(policy: String) -> String:
	return String((C3.POLICIES[policy].values as Array)[0].value)


## The value in force at this bunker: its own, else its side's network value, else the default.
static func value(w: SimWorld, entrance_id: int, policy: String) -> String:
	var rec: Dictionary = w.sys_state.get(KEY, {})
	if rec.is_empty():
		return default_value(policy)
	var own: Dictionary = rec.bunkers.get(entrance_id, {})
	if own.has(policy):
		return String(own[policy])
	var fid := int(w.entities.get(entrance_id, {}).get("owner", -1))
	return String(rec.net.get(fid, {}).get(policy, default_value(policy)))


## The numbers of the value in force: {value, name, gives, costs, ...}.
static func effect(w: SimWorld, entrance_id: int, policy: String) -> Dictionary:
	var v := value(w, entrance_id, policy)
	for row in C3.POLICIES[policy].values:
		if row.value == v:
			return row
	return C3.POLICIES[policy].values[0]


## A civilian bunker trains no soldiers (POP-03).
static func civilian(w: SimWorld, entrance: Dictionary) -> bool:
	return Life13.on(w) and bool(Life13.record(w, int(entrance.id)).get("civilian", false))


# ---------------------------------------------------------------- command
## gov13_set {scope "bunker"|"network", bunker_id, policy, value}; value "" gives the policy back (bunker: to the network
## value; network: to the default).
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	var err: String = Life13.bunker_error(w, cmd, "bunker_id")
	if err != "":
		return err
	if typeof(cmd.get("scope")) != TYPE_STRING or typeof(cmd.get("policy")) != TYPE_STRING \
			or typeof(cmd.get("value")) != TYPE_STRING or not String(cmd.scope) in ["bunker", "network"]:
		return "This order is not valid."
	if not C3.POLICIES.has(String(cmd.policy)):
		return "There is no such policy."
	var v := String(cmd.value)
	if v != "" and not (C3.POLICIES[String(cmd.policy)].values as Array).any(func(row): return row.value == v):
		return "That policy has no such setting."
	return ""


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if not w.sys_state.has(KEY):
		w.sys_state[KEY] = {"bunkers": {}, "net": {}}
	var entrance: Dictionary = w.entities[int(cmd.bunker_id)]
	var network: bool = String(cmd.scope) == "network"
	var table: Dictionary = w.sys_state[KEY]["net" if network else "bunkers"]
	var id: int = int(entrance.owner) if network else int(entrance.id)
	var policy := String(cmd.policy)
	var v := String(cmd.value)
	var own: Dictionary = table.get(id, {})
	if v == "" or (network and v == default_value(policy)):
		own.erase(policy)
	else:
		own[policy] = v
	if own.is_empty():
		table.erase(id)
	else:
		table[id] = own
	w.emit("Gov13Set", {"owner": int(entrance.owner), "building_id": int(entrance.id), "scope": String(cmd.scope), "policy": policy,
		"value": v})


# ---------------------------------------------------------------- page (read only)
## Every policy at this bunker: [{policy, name, value, from "bunker"|"network"|"default", options [{value, name, gives,
## costs}]}]; {} when not this side's civil bunker.
static func page(w: SimWorld, fid: int, entrance_id: int) -> Dictionary:
	if not Life13._mine(w, fid, entrance_id):
		return {}
	var rec: Dictionary = w.sys_state.get(KEY, {"bunkers": {}, "net": {}})
	var rows: Array = []
	for policy in C3.POLICIES:
		var from := "default"
		if (rec.bunkers.get(entrance_id, {}) as Dictionary).has(policy):
			from = "bunker"
		elif (rec.net.get(fid, {}) as Dictionary).has(policy):
			from = "network"
		rows.append({"policy": policy, "name": C3.POLICIES[policy].name, "value": value(w, entrance_id, policy), "from": from,
			"network_value": String(rec.net.get(fid, {}).get(policy, default_value(policy))),
			"options": (C3.POLICIES[policy].values as Array).map(func(r): return {"value": r.value, "name": r.name,
				"gives": r.gives, "costs": r.costs})})
	var entrance: Dictionary = w.entities[entrance_id]
	return {"bunker": entrance_id, "civilian": civilian(w, entrance), "policies": rows,
		"civilian_gives": C3.CIVILIAN_GIVES, "civilian_costs": C3.CIVILIAN_COSTS}
