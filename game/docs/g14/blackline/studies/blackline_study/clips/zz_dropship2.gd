extends RefCounted
## Study clip for the second dropship (dropship2.gd): sweeps every moving part. VSTAGE=<name> freezes one state for the presentation pictures.
const R = preload("../rig.gd")
const K = preload("../veh_kit.gd")
const D = preload("../dropship2.gd")
const LEN := 12.0
const ANVIL := "C:/Users/logan/Downloads/NEW handoffs/anvil_dropship_handoff/anvil_dropship_handoff/game/tools/art/g13_anvil_dropship_model.gd"   # read only, comparison picture

static func info() -> Dictionary:
	return {"title": "Dropship 2 study", "len": LEN, "loop": false, "cw": 420, "ch": 400, "py": 0.72}

static func stage() -> String:
	return K.env("VSTAGE")

static func fly(z: float, pitch := 0.0) -> Transform3D:      # pitch + = nose up
	return Transform3D(Basis(Vector3(0, 1, 0), -pitch), Vector3(0, 0, z))

static func tip(yaw: float, deg: float, z: float) -> Transform3D:      # tips the whole ship towards a camera at that yaw, to look at it from lower down than the game does
	var a := deg_to_rad(45.0 - yaw)
	return Transform3D(Basis(Vector3(cos(a), sin(a), 0).cross(Vector3(0, 0, 1)), deg_to_rad(deg)), Vector3(0, 0, z))

static func state(t: float) -> Dictionary:
	match stage():
		"flight": return {"gear": 0.0, "plume": 1.0, "X": fly(3.9)}
		"cruise": return {"gear": 0.0, "plume": 1.0, "tilt": 1.0, "X": fly(3.9)}
		"door": return {"gear": 0.0, "plume": 1.0, "door": 1.0, "X": fly(3.9)}
		"launch": return {"gear": 0.0, "plume": 1.0, "pod": [0.0, 0.0, 0.0, 0.0, 0.0, 0.66], "X": fly(5.4)}
		"salvo": return {"gear": 0.0, "plume": 1.0, "pod": [0.78, 0.56, 0.0, 0.90, 0.68, 0.42], "X": fly(6.6)}
		"arms": return {"gear": 0.0, "plume": 1.0, "missiles": 1.0, "aa": 1.0, "aa_yaw": 0.6, "X": fly(3.9)}
		"landed": return {"door": 1.0, "ramp": 1.0}
		"closed": return {}
		"mid": return {"gear": 0.5, "door": 0.5, "missiles": 0.5, "aa": 0.5, "tilt": 0.5, "plume": 0.6, "X": fly(3.9)}
		"small": return {"fine": 0.0}
		"under": return {"gear": 0.0, "plume": 1.0, "X": tip(0.0, 52.0, 5.0)}
		"inside": return {"door": 1.0, "ramp": 1.0, "X": tip(205.0, 24.0, 3.0)}
		"cut": return {"door": 1.0, "ramp": 1.0, "cut": 1.0}
		"anvil": return {}
	# on the ground shut, opens up, shuts, lifts, gear up, launchers and roof bay out, six pods away, door level, tilts away
	var z := 7.0 * R.ss(3.8, 5.4, t)
	var pod: Array = []
	for i in 6:
		var t0: float = 6.6 + 0.30 * [0, 2, 4, 1, 3, 5][i]
		pod.append(2.0 if t > t0 + 1.0 else clampf((t - t0) / 1.0, 0.0, 1.0))
	return {"door": R.ss(0.3, 1.2, t) * (1.0 - R.ss(2.9, 3.7, t)) + R.ss(9.2, 10.0, t) * (1.0 - R.ss(10.8, 11.4, t)), "ramp": R.ss(1.0, 1.9, t) * (1.0 - R.ss(2.3, 3.1, t)),
		"gear": 1.0 - R.ss(4.6, 5.8, t), "plume": R.ss(3.3, 3.9, t) * (0.94 + 0.06 * sin(t * 47.0)), "missiles": R.ss(5.8, 6.5, t) * (1.0 - R.ss(8.6, 9.2, t)),
		"aa": R.ss(5.6, 6.5, t) * (1.0 - R.ss(8.4, 9.2, t)), "aa_yaw": 1.2 * R.ss(6.3, 7.2, t) * (1.0 - R.ss(7.8, 8.4, t)), "gun": 0.5 * sin(t * 0.9), "pod": pod,
		"tilt": R.ss(11.0, 11.8, t), "X": fly(z)}

static func squad(t: float) -> Array:
	if stage() == "anvil":
		return []
	var st := state(t)
	var X: Transform3D = st.get("X", Transform3D.IDENTITY)
	var out: Array = []
	if not stage() in ["flight", "cruise", "launch", "salvo", "arms", "closed", "small", "under", "mid"]:      # shut hull: nobody visible inside, skip the drawing cost
		for i in 12:
			if stage() == "landed" and i in [5, 11, 10]:
				continue
			var p := K.rack_pose(0.01 * sin(t * 2.0 + i))
			p["root"] = X * D.rack(i)
			out.append(p)
	for q: Array in _guests():
		var p: Dictionary = R.ready()
		p["root"] = q[0]
		out.append(p)
	return out

static func _guests() -> Array:
	match stage():
		"door": return [[fly(3.9) * D.exit_point()]]
		"landed":
			var o: Array = []
			for q: Array in [[0.62, -0.5], [1.45, 0.45]]:
				o.append([K.at(D.door_point(q[0], q[1]), PI)])
			return o + [[K.at(Vector3(-17.7, -1.2, 0), PI - 0.3)], [K.at(Vector3(-17.2, 2.0, 0), PI + 0.4)]]
		"closed", "small": return [[K.at(Vector3(2.0, 9.6, 0), 0.5)], [K.at(Vector3(-2.0, 9.6, 0), -0.2)], [K.at(Vector3(-15.4, 4.0, 0), 0.0)]]
		"flight", "arms", "cruise", "launch", "salvo", "under", "inside", "cut", "mid": return []
	return [[K.at(Vector3(4.0, 11.0, 0), 0.5)]]

static func props(S: Array, T: Dictionary, t: float) -> void:      # shadow only
	_all(S, T, t)
	K.shadow_only(S, 0)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	_all(S, T, t)

static func _all(S: Array, T: Dictionary, t: float) -> void:
	if stage() == "anvil":
		load(ANVIL).anvil(S, T, {"cargo": "", "zs": 7.2})
		return
	D.build(S, T, state(t))
