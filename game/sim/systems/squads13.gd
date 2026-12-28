extends RefCounted
## G13 slice 9 LOG-05g, squads and residents that ride the maglev (job S6). They live in a car record: squad [units], people (a Xeno place record). The shared files already call
## every function here; each is asked only while the maglev is on.


## Freight13._ship_error: `other` is what road and rail said ("" = they take it). cmd.by "maglev": only the maglev's own answer counts.
static func ship_error(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary, other: String) -> String:
	return other


const GO_ON := "-"   # plan(): the maglev does not take it: rail and road are asked


## Freight13._apply_ship, before rail and road are asked: true when the maglev dealt with it (a train took it; or cmd.by is "maglev" and it said why none does).
static func ship(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary, _n: int) -> bool:
	return false


## Freight13._plan_text, the standing order's next load of `n`: "" when a maglev train took it, GO_ON, or (order.by "maglev") the plan in words.
static func plan(_w: SimWorld, _order: Dictionary, _n: int) -> String:
	return GO_ON


## Freight13.tick: the standing orders of this tick in the order they are planned (life goods first); it gets them by id.
static func order_ids(_w: SimWorld, ids: Array) -> Array:
	return ids


## Evac13.tick, both bunkers held and a way open: true when a train carries this group (the job is brought up to date here), false: they walk.
static func evac_step(_w: SimWorld, _job: Dictionary) -> bool:
	return false


## Evac13._end: the evacuation is over or stopped: who already sits in a train still arrives.
static func evac_over(_w: SimWorld, _job: Dictionary) -> void:
	pass


## People13 and Evac13.page: residents on trains bound for this bunker (they take a place there).
static func coming(_w: SimWorld, _bunker: int) -> int:
	return 0
