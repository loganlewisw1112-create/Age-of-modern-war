extends RefCounted
## Inside view, everybody back in: two files run up the ramp, each robot stops at its dock, turns and steps back into it; the clamps close, the charge lamps come on one after another, and each changes to a fresh pair of magazines from the clip on the wall.
const V := preload("../../atlas_blackline_trailer/boxmove.gd")
const W := preload("../../atlas_blackline_trailer/boxwalk.gd")
const X := V.X
const R := W.R
const M = R.M
const LEN := 16.4
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: back in, docked, recharged, rearmed", "len": LEN, "loop": false, "cw": 226, "ch": 104, "px": 0.5, "py": 0.72, "K": 8, "views": [315, 340]}
static func ground(_t: float) -> Vector2:
	return Vector2(-2.7, 0.0)
static func tab() -> Array:
	return V.drive("still", 1.0, func(_q): return 0.0, func(_q): return 0.0)
static var acts: Array = []
static func setup() -> void:
	if not acts.is_empty():
		return
	for i in 24:
		var n := i % 12
		var s := -1.0 if i < 12 else 1.0
		var x0 := -11.4 - 1.40 * n - (0.0 if s < 0.0 else 0.66)
		var c := W.board({"i": i, "a": -0.6, "pts": [Vector2(minf(x0, -13.4), s * 0.85)] if x0 < -13.4 else [Vector2(-13.4, s * 0.72)], "v": 3.0})
		if x0 >= -13.4:      # the first ones are on the ramp already
			c = W.board({"i": i, "a": -0.6 + (x0 + 13.4) / -3.0, "pts": [Vector2(-13.4, s * 0.72)], "v": 3.0})
		c["arm"] = float(c.shut) + 1.15 + 0.55 * W.V.FX.hs(i, 4.0)
		if i == 0:      # no clip within its reach
			c["arm"] = -1.0
		acts.append(c)
static func squad(t: float) -> Array:
	setup()
	var o: Array = []
	for c: Dictionary in acts:
		if t < float(c.shut) + 1.0 or (float(c.arm) > 0.0 and t > float(c.arm) and t < float(c.arm) + 2.6):
			var p := W.home(c, t, c.arm)
			p["root"] = Transform3D(Basis.IDENTITY, Vector3(-ground(t).x, 0, 0)) * (p.root as Transform3D)
			o.append(p)
	return o
static func props(S: Array, _T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	var cl: Array = []
	var ch: Array = []
	var tk: Array = []
	for c: Dictionary in acts:
		cl.append(snappedf(R.ss(float(c.shut), float(c.shut) + 0.22, t), 0.05))
		ch.append(clampi(int(floor((t - float(c.shut) - 0.35) / 0.85)) + 1, 0, 4))
		if float(c.arm) > 0.0 and t > float(c.arm) + W.TAKE + 0.08:
			tk.append(W.clip_of(c.i))
	var F: Array = V.rig(S, tab(), 0.0, g, [0.0, 0.0, 0.0, 0.0, 0.0], {"cut": {"near": 1.0}, "ramp": snappedf(1.0 - V.ss(LEN - 3.6, LEN - 1.2, t), 0.01), "light": "off", "clamp": cl, "charge": ch, "taken": tk})
	V.stuff(S, F[0], 1.0)
	for c: Dictionary in acts:
		if t >= float(c.shut) + 1.0 and not (float(c.arm) > 0.0 and t > float(c.arm) and t < float(c.arm) + 2.6):
			W.dock(S, c.i, F[0])
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	if q[0] == "0":
		print("NOTE last docked %.2f, last rearmed %.2f" % [float(acts[11].shut), acts.map(func(c): return float(c.arm) + 2.6).max()])
	if q[0] == "0":
		var l := ""
		for n in 27:
			var p := W.rearm(7, n * 0.1)
			var f := R.frames(p)
			l += "%.1f:%.2f " % [n * 0.1, (f["shoulder_l"] as Vector3).distance_to((R.grip(p, p.lh, "l") as Dictionary).p) / 0.61]
		print("NOTE reach ", l)
	W.report(acts, 0.0, LEN, 0.02, [int(q[0]), int(q[1])])
