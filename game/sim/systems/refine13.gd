extends RefCounted
## G13 slice 6 found materials: books of quartz and exotics, raw piles, the refinery wing (DISC-R1, DISC-03, IND-01). CONTRACTS_S6 sections 2, 4, 7, 8.
## STUB of s6-sim1 (job 1): names, routing and state keys stand; s6-sim3 (job 5) owns this file and fills it.

const C6 = preload("res://sim/systems/content13_s6.gd")

const KEY := "refine13"
const BOOKS := "refine13_books"
const KEYS := ["quartz", "exotics"]
const COMMANDS := ["refine13_set"]
const NOT_BUILT := "Not built yet."


static func setup(w: SimWorld) -> void:
	if w.sys_state.has("finds13"):
		w.sys_state[KEY] = {}
		w.sys_state[BOOKS] = {}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func validate(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> String:
	return NOT_BUILT


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if validate(w, cmd, entrance) != "":
		return


## Network13.tick, after Lab13 (only with finds13 on).
static func tick(_w: SimWorld) -> void:
	pass


## world.gd spend, after Life13.spent: lost quartz and exotics leave their books.
static func spent(_w: SimWorld, _fid: int, _cost: Dictionary) -> void:
	pass


## "" or why this bunker cannot pay the quartz and exotics of a price: from its own stock only (Lab13's projects; the other parts: Stock13.can_spend_at).
static func can_pay(w: SimWorld, entrance: Dictionary, cost: Dictionary) -> String:
	for key in KEYS:
		var here: int = SimWorld.Stock13.stock_of(w, entrance, key)
		if int(cost.get(key, 0)) > here:
			return "Not enough %s in %s (%d here, %d needed)." % [C6.MATERIAL_WORDS[key], SimWorld.Network13.bunker_name(w, int(entrance.id)), here, int(cost[key])]
	return ""


static func pay(w: SimWorld, entrance: Dictionary, cost: Dictionary) -> void:
	for key in KEYS:
		SimWorld.Stock13.take(w, entrance, key, int(cost.get(key, 0)))


## A project given up: its quartz and exotics come back.
static func refund(w: SimWorld, entrance: Dictionary, paid: Dictionary) -> void:
	for key in KEYS:
		SimWorld.Stock13._add(SimWorld.Stock13._rec(w, entrance), "stock", key, int(paid.get(key, 0)))   # back where it came from, also into a full Storage


static func on_entrance_destroyed(_w: SimWorld, _entrance: Dictionary) -> void:
	pass


static func page(_w: SimWorld, _fid: int, _bunker_id: int) -> Dictionary:
	return {}
