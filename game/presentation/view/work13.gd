extends RefCounted
## G13 slice 7: working pictures of the upgraded aircraft that are held for a moment because something left the aircraft in the simulation:
## the airlifter with its tail open while it drops a supply pallet, a drone the instant its weapon comes off. Never drawn without that event.
## The "trail" pictures of the drones are in no use: one still picture would stop the eight of their flight (move12) for a hardly visible stream.
## PRESENTATION ONLY.
const HELD := {"PalletDropped": ["carrier", "drop", 1.6], "DroneMunitionAway": ["id", "release", 0.35]}   # event -> [who, picture, seconds]
var _on := {}               # unit id -> [picture, until]


func on_events(evs: Array, t: float) -> void:
	for ev in evs:
		var h = HELD.get(String(ev.get("type", "")))
		if h != null and int(ev.get(h[0], -1)) >= 0:
			_on[int(ev[h[0]])] = [h[1], t + float(h[2])]


## The column to draw for unit id of art def dname: the held picture while its time runs and the art has one, else fi.
func col(dname: String, fi: int, id: int, t: float) -> int:
	if _on.is_empty() or not _on.has(id):
		return fi
	var h: Array = _on[id]
	if t >= float(h[1]) or t < float(h[1]) - 5.0:
		_on.erase(id)
		return fi
	var e = ArtCatalog.manifest().get("vehicles", {}).get(dname)
	var c: int = (e.frames as Array).find(h[0]) if e is Dictionary else -1
	return c if c >= 0 else fi


## Does the art of carrier `id` have a picture of the drop, with the pallet and its parachute in it? The loose parachute effect stays away then.
static func shows_drop(sn: Dictionary, id: int) -> bool:
	var i := (sn.get("ids", PackedInt32Array()) as PackedInt32Array).find(id)
	if i < 0 or not sn.has("defs"):
		return false
	var e = ArtCatalog.manifest().get("vehicles", {}).get(String(sn.defs[sn.def[i]]))
	return e is Dictionary and (e.get("frames", []) as Array).has(HELD.PalletDropped[1])
