extends RefCounted
## Standing in R.combat(): burst, snap to a second target, burst, snap back. Loop, starts and ends at R.combat().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")

const LEN := 2.4
const YAW2 := 0.62
const SHOTS := [0.20, 0.28, 0.36, 0.98, 1.06, 1.14, 1.22]
const TRACER := [0, 2, 3, 6]
const SNAPS := [[0.66, 0.0, YAW2], [1.58, YAW2, 0.0]]
const SNAP_T := 0.17

static func info() -> Dictionary:
	return {"title": "Firing, two targets", "len": LEN, "loop": true}

static func kick(t: float, tau: float) -> float:
	var k := 0.0
	for q: float in SHOTS:
		var d := fposmod(t - q, LEN)
		if d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02) * (1.0 - R.ss(0.4, 0.6, d))
	return k

static func aim_yaw(t: float) -> float:
	t = fposmod(t, LEN)
	var y := 0.0
	for q: Array in SNAPS:
		if t >= float(q[0]):
			var s := (t - float(q[0])) / SNAP_T
			var e := R.ss(0.0, 1.0, s) * 0.70 + (1.0 - pow(1.0 - minf(s, 1.0), 3.0)) * 0.30
			e += 0.040 * sin(PI * clampf((s - 0.75) / 0.95, 0.0, 1.0))
			y = lerpf(q[1], q[2], e)
	return y

static func pose(t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var ay := aim_yaw(t)
	var lead := aim_yaw(t + 0.045)                                       # hips go first
	var turn := clampf((aim_yaw(t + 0.03) - aim_yaw(t - 0.03)) / 0.06, -6.0, 6.0)
	var k := kick(t, 0.040)
	var slow := kick(t, 0.11)
	var br := sin(TAU * t / LEN)                                         # the small life in a hold
	var d := R.combat(ay)
	var side := lead / YAW2                                              # weight goes to the leg on the target's side
	d.pel += Vector3(-0.006 * slow - 0.018 * side, 0.030 * side, -0.012 * absf(turn) / 5.0 - 0.003 * slow + 0.002 * br)
	d.pyaw = 0.24 + 0.42 * lead
	d.proll = 0.012 * turn / 5.0 * 3.0
	d.cyaw += 0.012 * k
	d.cpitch += 0.014 * slow + 0.004 * br
	d.croll = 0.012 * turn
	d.hroll = 0.16 + 0.010 * slow
	# the front foot swivels on its ball toward the far target, the back heel rides up
	var yl := -0.04 + 0.30 * side
	var yr := 0.55 + 0.16 * side
	var lift := -0.10 * minf(1.0, absf(turn) / 3.0)
	var bl: Vector3 = Vector3(0.27, -0.12, 0) + R.fwd(-0.04, 0.0) * 0.135
	var brr: Vector3 = Vector3(-0.31, 0.15, 0) + R.fwd(0.55, 0.0) * 0.135
	d.fl = bl - R.fwd(yl, lift) * 0.135
	d.fr = brr - R.fwd(yr, lift - 0.10 * side) * 0.135
	d.flyaw = yl
	d.fryaw = yr
	d["flpitch"] = lift
	d["frpitch"] = lift - 0.10 * side
	d.cl = "ball"
	d.cr = "ball"
	var up := 0.006 * k + 0.009 * slow
	var gy := ay + 0.004 * slow
	return R.sight(d, Vector3(cos(gy) * cos(up), sin(gy) * cos(up), sin(up)), 0.016 * k)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	R.shots(S, T, t, LEN, SHOTS, TRACER, func(t0): return R.rifle_muzzle(pose(t0)))
