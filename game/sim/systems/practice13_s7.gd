extends RefCounted
## G13 slice 7 PLAY-07: the practice match PLAY_G13_S7 (cfg.practice13_s7 on top of practice13 and design13; PLAN.md section 4). STUB of job 1: practice13.gd
## calls both functions; job 12 (s7-safe1) fills them. State: network13.practice.s7, made by setup.

const KEY := "s7"


static func on(w: SimWorld) -> bool:
	return bool(w.cfg.get("practice13_s7", false)) and SimWorld.Design13.on(w)


## practice13.setup, after its two bunkers stand: a and b are their entrances (b is never {} here).
static func setup(_w: SimWorld, _fid: int, _a: Dictionary, _b: Dictionary) -> void:
	pass


## practice13.tick, while network13.practice.s7 exists.
static func tick(_w: SimWorld, _state: Dictionary) -> void:
	pass
