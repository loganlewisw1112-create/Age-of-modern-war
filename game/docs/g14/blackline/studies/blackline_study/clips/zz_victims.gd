extends RefCounted
## Test sheet for victims.gd: stand, aim, and a ragdoll fall next to Blackline. Not a deliverable clip.
const R = preload("../rig.gd")
const V = preload("../victims.gd")
static var fall: Array = []
static var gun: Array = []
static func info() -> Dictionary: return {"title": "victims", "len": 2.0, "loop": false, "cw": 62, "ch": 40, "px": 0.4, "py": 0.5}
static func pose(_t: float) -> Dictionary: return R.ready().merged({"root": Transform3D(Basis(), Vector3(-1.6,-1.6,0))}, true)
static func props(S: Array, T: Dictionary, t: float) -> void:
	var a := V.stand()
	a.root = V.place(0.0, Vector3(1.2, 0, 0))
	V.build(S, T, a)
	var b := V.aim()
	b.root = V.place(0.0, Vector3(-1.2, -0.9, 0))
	b.wet = [["chest", Vector3(0.150, 0.05, 0.22), Vector3(1, 0, 0), 0.05]]
	V.build(S, T, b)
	var c := V.stand()
	c.root = V.place(0.0, Vector3(0.6, 1.4, 0))
	if fall.is_empty():
		fall = V.ragdoll(c, {"all": Vector3(0.3, 0, 0), "chest": Vector3(1.2, 0, 0), "crown": Vector3(1.0, 0.5, 0)}, 2.0, {"tone": 0.5, "fade": 0.2})
		gun = V.toss(V.gun_x(c), Vector3(0.5, 0.2, 0.2), Vector3(1, 2, 0), 2.0)
	var d := V.at(fall, t)
	V.put_gun(d, V.at_x(gun, t))
	V.build(S, T, d)
	V.hurt(S, T, Vector3(0.6, 1.4, 1.3), Vector3(1, 0, 0.3), t - 0.1)
	V.stain(S, T, Vector3(0.9, 1.6, 0), 0.12 * R.ss(0.8, 1.8, t))
