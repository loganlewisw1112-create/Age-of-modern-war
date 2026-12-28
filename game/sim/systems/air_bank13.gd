## G13 slice 5, answers 5, 6, 7 and 8: the energy bank (flywheels and batteries) and the fuel tanks of the deep stores floor. Both live in the bunker's
## stores record (air_stores13.gd): B.bank {e, wait, hold, carry}, B.fuel, B.fuel_want. A bunker without that floor has neither and works as before.
## The bank pays for every launch surge. Empty, a launch waits while the grid charges it slowly: later, never not at all. In a power shortage the air wing counts
## as Defense: the bank carries its floors at full pace until only the reserve for launches is left, unless the player keeps all of it for launches.
extends RefCounted

const U = preload("res://sim/systems/understrike11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const LOW := "The energy bank is empty: the grid charges this launch slowly."


static func _stores() -> Variant:
	return load("res://sim/systems/air_stores13.gd")


static func rule(id: String) -> int:
	return int(C5.stores("bank")[id])


## Stores13._fit: with the floor they come (the bank charged, the tanks empty), with the floor they go.
static func fit(B: Dictionary) -> void:
	if int(B.deep) < 0:
		for key in ["bank", "fuel", "fuel_want"]:
			B.erase(key)
	elif not B.has("bank"):
		B.merge({"bank": {"e": rule("full"), "wait": -1, "hold": false, "carry": false}, "fuel": 0, "fuel_want": rule("fuel_want")})


static func _works(w: SimWorld, B: Dictionary) -> bool:
	return _stores()._floor_error(w, B, int(B.deep)) == ""


## Once a second (Stores13.tick), its floor held by its builder.
static func tick(w: SimWorld, B: Dictionary, entrance: Dictionary) -> void:
	if not B.has("bank"):
		return
	var K: Dictionary = B.bank
	if not _works(w, B):
		K.carry = false
		return
	var grid := grid_power(w, entrance)
	K.carry = not grid and not bool(K.hold) and int(K.e) >= (rule("reserve") if bool(K.carry) else rule("carry_from"))
	K.e = clampi(int(K.e) + (rule("charge") if grid else -rule("carry") if bool(K.carry) else rule("trickle")), 0, rule("full"))
	var n := mini(rule("fuel_step"), int(B.fuel_want) - int(B.fuel))
	if n > 0 and Stock13.spend_at(w, entrance, {"fuel": n}, "air_stores"):
		B.fuel = int(B.fuel) + n


## The bunker has power, and its own grid (power13.gd) has cut off none of the air floors.
static func grid_power(w: SimWorld, entrance: Dictionary) -> bool:
	if not U.bunker_has_power(w, entrance):
		return false
	for f in entrance.get("understrike_floors", []):
		if f.has("room") and f.room.has("cut13") and C5.FLOORS.has(String(f.room.get("type", ""))):
			return false
	return true


## The bank runs this bunker's air floors now (AirWing13.power).
static func carries(w: SimWorld, bunker: int) -> bool:
	return bool(_stores().of(w, bunker).get("bank", {}).get("carry", false))


## "" when a surge of this size may go now, else why it waits. Who may go pays right after its way is booked.
static func surge_error(w: SimWorld, bunker: int, cost: int) -> String:
	var B: Dictionary = _stores().of(w, bunker)
	if not B.has("bank"):
		return ""
	var K: Dictionary = B.bank
	if int(K.e) >= cost and _works(w, B):
		return ""
	if int(K.wait) < 0 or w.tick > int(K.wait) + rule("slow"):
		K.wait = w.tick + rule("slow")   # an old wait of a launch that was taken back counts for nobody
	return "" if w.tick >= int(K.wait) else LOW


static func pay(w: SimWorld, bunker: int, cost: int) -> void:
	var K: Dictionary = _stores().of(w, bunker).get("bank", {})
	if not K.is_empty():
		K.e = maxi(0, int(K.e) - cost)
		K.wait = -1


## Up to n fuel out of the tanks for an aircraft on its rig; the rest comes from the bunker's stock as before.
static func draw_fuel(w: SimWorld, bunker: int, n: int) -> int:
	var B: Dictionary = _stores().of(w, bunker)
	if int(B.get("fuel", 0)) <= 0 or not _works(w, B):
		return 0
	var got := mini(n, int(B.fuel))
	B.fuel = int(B.fuel) - got
	return got


# ---------------------------------------------------------------- orders: {type, issuer, building_id}: air_fuel (amount: what the tanks are kept at),
# air_bank (on: all of the bank for launches; off: it also carries the floors in a power shortage)
static func order_error(B: Dictionary, cmd: Dictionary) -> String:
	if not B.has("bank"):
		return "This bunker has no deep stores floor."
	if cmd.type == "air_fuel":
		var n := int(cmd.get("amount", -1))
		if n < 0 or n > rule("fuel_most"):
			return "The tanks hold %d fuel." % rule("fuel_most")
		return "This order already stands." if n == int(B.fuel_want) else ""
	if typeof(cmd.get("on")) != TYPE_BOOL:
		return "This order is not valid."
	return "This order already stands." if bool(cmd.on) == bool(B.bank.hold) else ""


static func apply(B: Dictionary, cmd: Dictionary) -> void:
	if cmd.type == "air_fuel":
		B.fuel_want = int(cmd.amount)
	else:
		B.bank.hold = bool(cmd.on)


static func page(B: Dictionary) -> Dictionary:
	if not B.has("bank"):
		return {}
	return {"energy": int(B.bank.e), "full": rule("full"), "hold": bool(B.bank.hold), "carry": bool(B.bank.carry), "launches": int(B.bank.e) / rule("launch"), "fuel": int(B.fuel), "fuel_want": int(B.fuel_want), "fuel_most": rule("fuel_most")}


static func check(B: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if B.has("bank") and (int(B.bank.e) < 0 or int(B.bank.e) > rule("full") or int(B.fuel) < 0 or int(B.fuel) > rule("fuel_most")):
		errors.append("stores of bunker %d: bank at %d, tanks at %d" % [B.bunker, B.bank.e, B.fuel])
	return errors
