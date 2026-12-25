extends RefCounted
const R = preload("../rig.gd")
const V = preload("../victims.gd")
const P = preload("../place_kit.gd")
static func info() -> Dictionary: return {"title": "t", "len": 1.0, "paint": [], "states": ["a"], "grade": "dusk", "views": [{"name": "side", "k": 6.0, "yaw": 0, "w": 1400, "h": 900, "bake": [1400, 900, 700, 560]}]}
static func bake(S, T, st) -> void: P.wall(S, T, Vector2(-6, -3), Vector2(6, -3), 1.0, 0.3, P.MUD)
static func look(_t) -> Array: return ["a", "a", 0.0]
static func cam(_t, _v) -> Vector3: return Vector3(0, 0, 0)
static func frame(D, t: float) -> void:
	D.robot(P.at(R.combat(), Vector3(0, 0, 0), 0.0))
	R.build(D.S, D.T, P.at(R.combat(), Vector3(2, 0, 0), 0.0))
	D.robot(P.at(R.ready(), Vector3(4, 0, 0), 1.0), [0.0], {"load": ["thermite", "breach", "frag"]})
	D.man(P.at(V.aim(), Vector3(0, 3, 0), 0.0))
	V.build(D.S, D.T, P.at(V.aim(), Vector3(2, 3, 0), 0.0))
	D.man(P.at(V.stand().merged({"rifle": false}, true), Vector3(4, 3, 0), 0.6), [0.0], "boss")
	D.ship({"X": Transform3D(Basis.IDENTITY, Vector3(-22, -4, 0.0)), "gear": 1.0, "door": 1.0, "ramp": 1.0, "plume": 0.6, "t": t})
