## G13 slice 5, answer 13: the hospital floor in depth, on top of air_hospital13.gd. Quarantine (two beds behind an airlock), prosthetics (one fitting chair), the
## blood bank, the surgical robot, the black tag and the morgue. A patient whose way differs from his tag's carries it in P.path.
## Contagious: nanites in the body (cn_exp, cn_infect_t). Lost limb: two hits in one arm or leg, or g71_limb_lost. Black: moments from death.
extends RefCounted

const C5 = preload("res://sim/systems/content13_s5.gd")
const ROOMS := ["quarantine", "fitting"]   # not beds: nobody is taken aboard for them
const ALL := ["theatre", "icu", "ward", "quarantine", "fitting"]


static func rule(id: String) -> int:
	return int(C5.hospital("depth")[id])


static func fit(H: Dictionary) -> void:
	if not H.has("blood"):
		H.merge({"blood": 0, "blood_want": rule("blood_want"), "isolate": true, "dead": 0, "early": 0})


static func contagious(u: Dictionary) -> bool:
	return float(u.get("cn_exp", 0.0)) >= 0.5 or u.has("cn_infect_t")


static func limb(u: Dictionary) -> bool:
	if bool(u.get("g71_limb_lost", false)) and not bool(u.get("g71pros", false)):
		return true
	var hits: Dictionary = u.get("wz", {})
	return ["arm_l", "arm_r", "leg_l", "leg_r"].any(func(z): return int(hits.get(z, 0)) >= rule("limb_hits"))


## Hospital13.admit, before left13 is forgotten.
static func admit(H: Dictionary, P: Dictionary, path: Array) -> void:
	var u: Dictionary = P.unit
	var way: Array = path.duplicate()
	if contagious(u):
		if bool(H.get("isolate", true)):
			way.push_front("quarantine")
		else:
			P.sick = true
	if limb(u):
		way.append("fitting")
	if way != path:
		P.path = way
	if P.tag == "red" and int(u.get("left13", 0)) < rule("black_left"):
		P.black = true


## What stops him from going to `next` besides beds and medicine, or "".
static func stop(H: Dictionary, P: Dictionary, next: String) -> String:
	if next == "theatre" and P.has("black") and (H.pats as Dictionary).values().any(func(q): return q.ward == "theatre" and q.has("black")):
		return "The surgical robot is at work on another."
	return ""


## He goes in: blood for the table. Without it the surgeons stretch what they have, and it takes longer. Returns his ticks.
static func enter(H: Dictionary, P: Dictionary, next: String, ticks: int) -> int:
	if next != "theatre":
		return ticks
	if int(H.get("blood", 0)) >= rule("blood"):
		H.blood = int(H.blood) - rule("blood")
		return ticks
	P.dry = true
	return ticks * rule("dry_percent") / 100


## A stage is over: out of quarantine he is clean; out of an open ward a contagious one has passed it on to the next bed, whose stay gets longer.
static func leave(H: Dictionary, P: Dictionary) -> void:
	P.erase("dry")
	if P.ward == "quarantine":
		_clean(P.unit)
	elif P.has("sick") and P.ward != "hall":
		P.erase("sick")
		_clean(P.unit)
		var ids := (H.pats as Dictionary).keys()
		ids.sort()
		for id in ids:
			var q: Dictionary = H.pats[id]
			if id != int(P.unit.id) and int(q.t) > 0 and q.ward != "quarantine" and not q.has("sick"):
				q.t = int(q.t) + rule("caught")
				q.caught = true
				return
	elif P.ward == "fitting":
		if P.unit.has("g71_limb_lost"):
			P.unit.g71pros = true


static func _clean(u: Dictionary) -> void:
	for key in ["cn_exp", "cn_infect_t"]:
		u.erase(key)


## Once a second: the blood bank buys what is missing; in mass-casualty mode the black tags wait last and do not wait for ever. Returns who dies now.
static func round_start(w: SimWorld, H: Dictionary, entrance: Dictionary) -> Array:
	fit(H)
	if int(H.blood) < int(H.blood_want) and SimWorld.Stock13.spend_at(w, entrance, C5.hospital("depth").blood_cost, "air_hospital"):
		H.blood = int(H.blood) + 1
	if not bool(H.mass):
		return []
	var out: Array = (H.pats as Dictionary).keys().filter(func(id): return H.pats[id].has("black") and H.pats[id].ward == "hall" and w.tick - int(H.pats[id].since) > rule("black_waits"))
	out.sort()
	return out


## He dies in the hall: a drawer in the morgue, his kit back to the bunker.
static func die(w: SimWorld, H: Dictionary, id: int) -> void:
	var u: Dictionary = H.pats[id].unit
	H.pats.erase(id)
	H.dead = int(H.dead) + 1
	u.pos = w.entities[int(H.bunker)].pos
	w.entities[id] = u
	w.destroy(id, "wounds", SimWorld.NEUTRAL)
	w.credit(int(H.owner), C5.hospital("depth").kit, "air_hospital")


## Mass-casualty mode: a lightly wounded one is patched up in the hall and walks back at once, not at full strength.
static func early(H: Dictionary, P: Dictionary) -> bool:
	return bool(H.mass) and P.tag == "green" and P.ward == "hall" and not P.has("path") and not P.has("sick")


# ---------------------------------------------------------------- orders: {type, issuer, building_id}: air_blood (amount), air_quarantine (on)
static func order_error(H: Dictionary, cmd: Dictionary) -> String:
	if cmd.type == "air_blood":
		var n := int(cmd.get("amount", -1))
		if n < 0 or n > rule("blood_most"):
			return "The blood bank holds %d bags." % rule("blood_most")
		return "This order already stands." if n == int(H.get("blood_want", rule("blood_want"))) else ""
	if typeof(cmd.get("on")) != TYPE_BOOL:
		return "This order is not valid."
	return "This order already stands." if bool(cmd.on) == bool(H.get("isolate", true)) else ""


static func apply(H: Dictionary, cmd: Dictionary) -> void:
	if cmd.type == "air_blood":
		H.blood_want = int(cmd.amount)
	else:
		H.isolate = bool(cmd.on)


static func page(H: Dictionary) -> Dictionary:
	return {"blood": int(H.get("blood", 0)), "blood_want": int(H.get("blood_want", rule("blood_want"))), "isolate": bool(H.get("isolate", true)), "dead": int(H.get("dead", 0)), "early": int(H.get("early", 0))}
