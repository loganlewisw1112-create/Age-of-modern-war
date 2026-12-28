extends RefCounted
## Study clip: the two-robot drop pod, fall to aimed. VSTAGE=<name> freezes one state for the presentation pictures (see state()).
const R = preload("../rig.gd")
const K = preload("../veh_kit.gd")
const P = preload("../pod2.gd")
const HIT := 0.8
const LEN := 3.4

static func info() -> Dictionary:
	return {"title": "Two-robot drop pod", "len": LEN, "loop": false, "cw": 84, "ch": 92, "py": 0.76}

static func stage() -> PackedStringArray:
	return K.env("VSTAGE").split("_", true, 1)

## VSTAGE = <name>[_value]: pair_u robots alone | in_u open pod | petals_open | shut (robot beside it) | carried | fall | "" = the whole drop
static func state(t: float) -> Dictionary:
	var s := stage()
	match s[0]:
		"in": return {"u": float(s[1]), "open": 1.0, "crater": 1.0}
		"petals": return {"open": float(s[1]), "crater": 1.0}
		"shut": return {"crater": 1.0}
		"carried": return P.CARRIED.merged({"X": K.at(Vector3(0, 0, 1.0))})
		"fall": return {"fall": 1.0, "burn": 1.0, "X": K.at(Vector3(0, 0, 1.0))}
		"pair": return {"u": float(s[1])}
	return P.drop(t - HIT)

static func squad(t: float) -> Array:
	var s := stage()
	var st := state(t)
	var out := []
	for i in 2:
		var p := P.fold_pose(i, float(st.get("u", 0.0)))
		p["root"] = (st.get("X", Transform3D.IDENTITY) as Transform3D) * (p.root as Transform3D)
		out.append(p)
	if s[0] == "shut":
		var g := R.ready()
		g["root"] = K.at(Vector3(-0.2, 1.45, 0), 0.35)
		out.append(g)
	return out

static func props(S: Array, T: Dictionary, t: float) -> void:      # shadow only
	if stage()[0] != "pair":
		P.build(S, T, state(t))
		K.shadow_only(S, 0)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	if stage()[0] != "pair":
		P.build(S, T, state(t))
