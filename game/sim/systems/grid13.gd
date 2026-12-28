extends RefCounted
## G13 slice 9 LOG-05i, one grid over the bunkers a maglev line joins (job S8; the sharing itself: grid_plan13). sys_state.grid13 exists only when cfg.grid13 is set:
##   bunkers {id: {share, reserve, out, in, from {}, why}}     lines {link_id: {on, cool_until, moved}}
## The shared files already call every function here: power13 asks step, sources and power_rows; with no joined bunker they change nothing.

const KEY := "grid13"
const NOT_BUILT := "Not built yet."
const NOT_ON := "The shared grid is not on in this match."
const SHAPES := {
	"grid13_set": [{"building_id": "num"}, {"share": "flag", "reserve": "num"}],
	"grid13_line": [{"link_id": "num", "on": "flag"}, {}],
	"grid13_repair": [{"building_id": "num"}, {}],
}


## new_match, after power13's setup.
static func setup(w: SimWorld) -> void:
	if bool(w.cfg.get("grid13", false)) and w.sys_state.has("network13") and w.sys_state.has("power13"):
		w.sys_state[KEY] = {"ver": 1, "bunkers": {}, "lines": {}}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return NOT_ON
	var err: String = SimWorld.Network13.Maglev13.shape_error(cmd, SHAPES)
	if err != "":
		return err
	err = SimWorld.Network13.common_error(w, {"issuer": int(cmd.get("issuer", -1)), "building_id": _bunker_of(w, cmd)})
	return err if err != "" else NOT_BUILT


static func apply_command(_w: SimWorld, _cmd: Dictionary) -> void:
	pass


static func _bunker_of(w: SimWorld, cmd: Dictionary) -> int:
	return SimWorld.Network13.Maglev13._bunker_of(w, cmd) if w.sys_state.has("rail13") else int(cmd.get("building_id", -1))


## Power13.tick, once a second before the bunkers' own steps: `ids` are the bunkers that step now, in ascending order; their records exist.
static func step(_w: SimWorld, _ids: Array) -> void:
	pass


## Power13.sources: what the grid gives this bunker, as [{"id": "grid", "backup": false, "output": n}], or [].
static func sources(_w: SimWorld, _entrance: Dictionary) -> Array:
	return []


## Power13.consumers: what this bunker sends, as [{"cls", "load", "type": "grid", "floor_id": -1, "floor": 0, "ref": {}}], or [].
static func power_rows(_w: SimWorld, _entrance: Dictionary) -> Array:
	return []


static func check(_w: SimWorld) -> Array[String]:
	return []


## What the grid page shows for side fid, {} for a side without it.
static func page(_w: SimWorld, _fid: int) -> Dictionary:
	return {}
