extends RefCounted
## G13 slice 8: the one provider of snap.g71["strike13"] = {"b": {building id: row}, "u": {unit id: row}, "fx": relay nodes and munitions on their way, if any} (keys: presentation/art/
## composite13.gd and each system's art_rows). match_view registers provide() in a match with the rule. Runs on the simulation's thread,
## only reads w, returns fresh dictionaries. A system joins by a line in _parts and a static func art_rows(w, b, u).
## No class_name: preload by const.


static func _parts() -> Array:
	return [SimWorld.Ugv13, SimWorld.Anvil13, SimWorld.Jugg13]


const PX_PER_M := 8.487      # height in the pictures: 9.8 px a metre seen from 30 degrees above
const SPINE_M := 5.7         # spine height painted into the flying frames of the Anvil


## The Anvils also get a row in snap.air, like every aircraft: lift, shadow, bars and marks follow it.
static func provide(w, snap = null) -> Dictionary:
	var b := {}
	var u := {}
	for sys in _parts():
		if sys.has_method("art_rows"):
			sys.art_rows(w, b, u)
	if snap != null and snap.get("air") is Dictionary:
		for id in u:
			if u[id].has("anvil"):
				snap.air[id] = {"ph": "air", "alt": maxf(0.0, (float(u[id].h) - SPINE_M) * PX_PER_M / 20.0), "field": -1, "strip": -1, "hot": false}
	var out := {"b": b, "u": u}
	var fx := SimWorld.Ugv13.fx_rows(w)
	if not fx.is_empty():
		out.fx = fx
	return out
