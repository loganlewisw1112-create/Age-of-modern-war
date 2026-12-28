extends RefCounted
## G13 slice 9 LOG-05c, trains of kind "maglev" (job S2). The records live in rail13.trains; the shared files already call every function here, so S2 fills bodies
## and never edits them. C9: every number. MagPlan13: speed, berths, make-up. SimWorld.Network13.Maglev13: terminals, new_car(), forget_train(), throat().
## A train record is trains13's own (add) with kind "maglev", cars from Maglev13.new_car, and mag {berth, v, block, reserve, prio}.

const NOT_BUILT := "Not built yet."


## maglev13_train / _layout / _send / _order: shape, rule, side, stage and (train, send) the terminal are checked already. `bunker`: the one the order speaks for.
static func command_error(_w: SimWorld, _cmd: Dictionary, _bunker: int) -> String:
	return NOT_BUILT


static func command(_w: SimWorld, _cmd: Dictionary, _bunker: int) -> void:
	pass


## Trains13.tick, for each maglev train in id order.
static func step(_w: SimWorld, _train: Dictionary) -> void:
	pass


## Maglev13.tick, once a tick after the terminals: trains being made up, the queue for berths and links.
static func tick(_w: SimWorld) -> void:
	pass


## rail13_order on a maglev train (Trains13.order_error / order hand it over).
static func order_error(_w: SimWorld, _cmd: Dictionary) -> String:
	return NOT_BUILT


static func order(_w: SimWorld, _cmd: Dictionary) -> void:
	pass


## Trains13.vehicles_of: vehicles and soldiers aboard. Riders, population, count_check and a destroyed train all go through it.
static func units_of(train: Dictionary) -> Array:
	var out: Array = []
	for car in train.cars:
		out.append_array(SimWorld.Network13.Maglev13.car_units(car))
	return out


## Trains13.damage: percent of a hit that does not get through (rail: its armoured cars).
static func armour(_train: Dictionary) -> int:
	return 0


## Trains13.pose, for the drawing: rail's fields, then the berth and the speed (milli-tiles a tick).
static func pose(train: Dictionary) -> Dictionary:
	return {"kind": "maglev", "v": int(train.get("mag", {}).get("v", 0)), "mag_berth": String(train.get("mag", {}).get("berth", ""))}


## Trains13._forget, through Maglev13.forget_train: the berths are free already.
static func forgotten(_w: SimWorld, _train: Dictionary) -> void:
	pass


## Maglev13.on_entrance_destroyed, before the terminal and the trains in it go: bookings, reserves, homes.
static func on_bunker_lost(_w: SimWorld, _entrance: Dictionary, _killer: int) -> void:
	pass


## network13_send_vehicle: "" when a maglev train takes this vehicle. Asked for by "maglev" and for no `by` at all (the quickest way).
static func send_error(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> String:
	return NOT_BUILT


## True when a maglev train took it. `forced`: the order said by "maglev"; else only when it is sooner than rail and road.
static func send(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary, _forced: bool) -> bool:
	return false


## power13: the rows of the running trains (C9.TRAIN_POWER, MagPlan13.power_halves) in this bunker.
static func power_rows(_w: SimWorld, _bunker: int) -> Array:
	return []


## Maglev13.page "trains".
static func rows(_w: SimWorld, _fid: int) -> Array:
	return []


static func check(_w: SimWorld) -> Array[String]:
	return []
