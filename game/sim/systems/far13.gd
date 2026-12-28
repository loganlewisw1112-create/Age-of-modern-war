extends RefCounted
## G13 slice 9 NET-05, distant bunkers sleep (job N1). sys_state.far13 exists only when cfg.far13 is set: bunkers {id: {far, since}}, books {}. It may change only speed, never
## a result, and it depends on sim state alone. The shared files already call every function here.

const KEY := "far13"


static func setup(w: SimWorld) -> void:
	if bool(w.cfg.get("far13", false)) and w.sys_state.has("network13"):
		w.sys_state[KEY] = {"ver": 1, "bunkers": {}, "books": {}}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


## Network13.tick, last.
static func tick(_w: SimWorld) -> void:
	pass


## SimWorld.step, after an order was carried out: a bunker it names is near again.
static func note(_w: SimWorld, _cmd: Dictionary) -> void:
	pass


## People13.tick: which of these bunkers step now (the others are summed up later, to the same result).
static func due(_w: SimWorld, ids: Array) -> Array:
	return ids


static func check(_w: SimWorld) -> Array[String]:
	return []
