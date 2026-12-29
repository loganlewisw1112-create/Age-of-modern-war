extends RefCounted
## G13 slice 8: how a shot ends that the target's own protection stopped. The sim reports the shot as any other and the stop beside it in the same
## step (UgvApsIntercept, JuggIntercept, JuggTile), so the shot was drawn into the hull with its ordinary burst. match_view.gd reads the step's events
## through seen(); fx_layer.gd asks burst() and landed(). Display only, the damage was always right.

const SHORT := {"UgvApsIntercept": 0.6, "JuggIntercept": 1.2}   # tiles from the middle of the target to where the charge or the gun meets the shot
const PAST := 0.9                                               # tiles beside it, where a shot goes that a decoy led away
const TILE := "JuggTile"
const LIFT := 10.0                                              # px over the hull: a stopped shell bursts in the air


## The step's events with each stopped shot ended where it was stopped; the same array when nothing was.
static func seen(evs: Array) -> Array:
	var out := evs
	for i in evs.size():
		var ty := String(evs[i].get("type", ""))
		if ty != TILE and not SHORT.has(ty):
			continue
		var k := _shot_of(out, i)
		if k < 0:
			continue
		if is_same(out, evs):
			out = evs.duplicate()
		out[k] = _ended(evs[k], evs[i], ty)
	return out


## The shot the stop at i belongs to: the last one before it (combat.gd reports the shot first), else the next one (air_attack13.gd reports it after).
static func _shot_of(evs: Array, i: int) -> int:
	for k in range(i - 1, -1, -1) + range(i + 1, evs.size()):
		var s: Dictionary = evs[k]
		if String(s.get("type", "")) == "ShotFired" and int(s.get("target", -1)) == int(evs[i].id) and not s.has("stopped13") \
				and (not evs[i].has("from") or Vector2(evs[i].from).is_equal_approx(Vector2(s.from))):
			return k
	return -1


static func _ended(shot: Dictionary, stop: Dictionary, ty: String) -> Dictionary:
	var s := shot.duplicate()
	var at := Vector2(stop.pos)
	var way: Vector2 = Vector2(s.from) - at
	var dir := way.normalized() if way != Vector2.ZERO else Vector2.RIGHT
	if ty == TILE:
		s["stopped13"] = "tile"
	elif String(stop.get("by", "")) == "decoy":   # an ordinary miss
		s["stopped13"] = "decoy"
		s["hit"] = false
		s["to"] = at + dir.orthogonal() * PAST
	else:
		s["stopped13"] = "air"
		s["hit"] = true
		s["to"] = at + dir * minf(float(SHORT[ty]), way.length() * 0.5)
	return s


## The end of a direct shot at b: true when this drew it.
static func burst(fl, ev: Dictionary, b: Vector2) -> bool:
	match String(ev.get("stopped13", "")):
		"air":
			fl._e().explosion(b, 5.0, "")
		"tile":   # the tile goes off, nothing burns
			fl._e().impact("armor", b, 1.6)
		_:
			return false
	return true


## A shell that was stopped bursts over the hull and leaves no crater: true when this drew it.
static func landed(fl, f: Dictionary) -> bool:
	if not bool(f.get("stopped13", false)):
		return false
	fl._e().explosion(f.b, 6.0, "")
	return true
