extends RefCounted
## G6.1 (ANIMB61): vehicle frame selection helper for entity_layer.gd (owner ANIMA61). Pure functions of the
## batch_art cache selectors (c[32] = BatchArt.veh_cols) and the Motion getters, so the layer needs one call:
##   col = VehAnim61.pick(c[32], col, col == c_idle, col == c_move, motion, id, hp_frac, t)
## Motion is duck-typed (recoil / turn_rate / track_phase / speed) and guarded, so a missing getter falls back.
## No class_name: preload it.
##
## G7.1 ANIM71 E4-2.2 (presentation only): deeper track cycle, earlier bank, longer recoil frame window;
## walker (dog) gait slightly snappier. Deterministic; no RNG / no art edits.

const BANK := 0.45       # G7.1 ANIM71 E4-2.2: |turn_rate| rad/s for bank / roll (was 0.6)
const RECOIL := 0.22     # G7.1 ANIM71 E4-2.2: Motion.recoil above which the recoil frame shows (was 0.3)
const TRACK_PX := 7.5    # G7.1 ANIM71 E4-2.2: track phases per tile travelled (was 6; snappier tracks)
const WALK_PX := 4.8     # G7.1 ANIM71 E4-2.2/2.4: walker cycle frames per tile (was 4; dog gallop read)
const PULSE_HZ := 1.5


static func _m(motion, fn: String, id: int) -> float:
	if motion == null or not motion.has_method(fn):
		return 0.0
	return float(motion.call(fn, id))


const MotionT = preload("res://presentation/view/motion.gd")
## G7 PERFFPS7: Motion.recoil / turn_rate / track_phase read straight from the motion state (no has_method + call per
## read on the per-vehicle hot path); the same values. st = motion.vs[id] or null; k = Motion.S_KICK / S_TURN / S_DIST.
static func _ms(motion, st, fn: String, id: int) -> float:
	if motion == null:
		return 0.0
	if not (motion is MotionT):
		return _m(motion, fn, id)
	if st == null:
		return 0.0
	match fn:
		"recoil":
			return float(st[MotionT.S_KICK]) / MotionT.KICK_T
		"turn_rate":
			return float(st[MotionT.S_TURN])
	return float(st[MotionT.S_DIST])


## G12 slice 12 (ANIM12, docs/g12/ANIM12_CONTRACT.md): frame sets drawn from the model with its parts moved.
## BatchArt.veh_cols resolves idle12 / move12 / fire12 / reload12 (column lists), turn_l12 / turn_r12 (one column each)
## and the floats move12_tile / fire12_s / reload12_s. Play order: fire12 once per shot > reload12 once after it >
## turn (ground) or bank (air) > move12 by distance > idle12 loop (damaged part of the time when wounded).
const ANIM12_KEYS := ["idle12", "move12", "fire12", "reload12", "turn_l12", "turn_r12"]
const IDLE12_HZ := 4.0      # idle12 frames per second
const FIRE12_S := 0.32      # default fire12 duration (s)
const RELOAD12_S := 0.7     # default reload12 duration (s)
const TILE12 := 1.5         # default move12 cycles per tile travelled
const DMG12_PERIOD := 2.0   # a wounded idle unit shows `damaged` for the first DMG12_SHOW s of every DMG12_PERIOD s
const DMG12_SHOW := 1.0
static var _shot: Dictionary = {}   # id -> time of the last shot seen through the motion kick (fire12 / reload12 clock)


static func has12(v: Dictionary) -> bool:
	return v.has("idle12") or v.has("move12") or v.has("fire12")


static func forget(id: int) -> void:
	_shot.erase(id)
	_spin.erase(id)


# ================================================================ G12 slice 12, third wave (MOTION12, section 5)
## docs/g12/MOTION12_CONTRACT.md: spin layer phase, recoil spring, walker turn-step. Draw-only: every function here
## reads the view's motion state and the manifest, keeps per-unit display state in static dictionaries keyed by id and
## never touches the simulation. Same calls with the same times give the same results.

## --- spin layer (rotor / prop / fan / cutter) ------------------------------------------------------------------
## The phase integrator: id -> PackedFloat64Array [phase (in phases), current hz, last t]. The speed slews linearly
## toward the target hz, crossing the whole idle..work range in ramp_s seconds (at least 1 hz per ramp_s), so a cutter
## spools up when boring starts and runs down when it stops. A unit seen for the first time, or after a gap of more
## than SPIN_GAP s, starts at its target speed on a per-unit phase.
const SPIN_GAP := 1.0
static var _spin: Dictionary = {}


## Target speed (phases per second) for state "idle" / "move" / "work". sp12 = a BatchArt.spin12_of dict.
static func spin_hz(sp12: Dictionary, state: String) -> float:
	var hz: Array = sp12.get("hz", [0.0, 0.0, 0.0])
	match state:
		"work":
			return float(hz[2])
		"move":
			return float(hz[1])
	return float(hz[0])


## Advances id's spin phase to time t toward target speed hz and returns the phase (phases, unbounded).
static func spin_phase(sp12: Dictionary, id: int, hz: float, t: float) -> float:
	var s = _spin.get(id)
	if s == null or t < float(s[2]) or t - float(s[2]) > SPIN_GAP:
		s = PackedFloat64Array([MotionT.seed_of(id) * float(maxi(1, int(sp12.get("n", 4)))), hz, t])
		_spin[id] = s
		return s[0]
	var dt := t - float(s[2])
	if dt <= 0.0:
		return s[0]
	var hzs: Array = sp12.get("hz", [0.0, 0.0, 0.0])
	var span := maxf(1.0, absf(float(hzs[2]) - float(hzs[0])))
	var rate := span / maxf(0.01, float(sp12.get("ramp_s", 0.6)))   # hz per second
	var h0 := float(s[1])
	var h1 := h0 + clampf(hz - h0, -rate * dt, rate * dt)
	s[0] = fmod(float(s[0]) + (h0 + h1) * 0.5 * dt, 1.0e6)   # trapezoid: exact for a linear ramp
	s[1] = h1
	s[2] = t
	_spin[id] = s
	return s[0]


## Current spin speed of id (hz; 0 when never stepped). Tests / diagnostics.
static func spin_speed(id: int) -> float:
	var s = _spin.get(id)
	return 0.0 if s == null else float(s[1])


## Spin layer column for id at time t (-1 = no layer: no spin12, or the body frame `fi` is a skip frame).
static func spin_col(sp12: Dictionary, id: int, state: String, t: float, fi: int) -> int:
	if sp12.is_empty() or (sp12.get("skip_cols", []) as Array).has(fi):
		return -1
	var n := maxi(1, int(sp12.get("n", 4)))
	return posmod(int(floor(spin_phase(sp12, id, spin_hz(sp12, state), t))), n)


## --- recoil spring ------------------------------------------------------------------------------------------------
## One shot knocks the sprite back kick metres against the line of fire; an under-damped spring brings it back with a
## small overshoot. x(a) = -K e^(-z w a) cos(w_d a): full travel at the shot, about 20 % overshoot, settled in KICK12_S.
const PX_PER_M := 10.0       # unit art scale (docs: about 10 px per metre)
const KICK12_S := 0.7        # s after a shot the spring is drawn
const KICK12_Z := 0.45       # damping ratio
## Default kick by weapon class (metres), for units without anim61.kick12: [vehicle, soldier]
const KICK12_DEF := {"rifle": [0.03, 0.05], "mg": [0.04, 0.06], "autocannon": [0.1, 0.08], "cannon": [0.3, 0.1],
	"rocket": [0.05, 0.06], "artillery": [0.4, 0.1], "energy": [0.04, 0.04], "flame": [0.02, 0.03], "none": [0.0, 0.0]}
const CLIMB12_PX := 0.7      # soldier muzzle climb (px, upward) at the shot


## Kick metres for a unit: anim61.kick12 (clamped 0.01..0.6) or the weapon-class default.
static func kick_m(kick12, wcls: String, soldier: bool) -> float:
	if kick12 is float or kick12 is int:
		return clampf(float(kick12), 0.01, 0.6)
	var d: Array = KICK12_DEF.get(wcls, [0.05, 0.06])
	return float(d[1] if soldier else d[0])


## Spring frequency (hz) by kick size: a light gun shudders fast, a tank gun rocks slowly.
static func kick_hz(km: float) -> float:
	return lerpf(7.0, 2.6, clampf(km / 0.4, 0.0, 1.0))


## Spring displacement (fraction of the kick, -1 = full travel back) at age a s after the shot; 0 outside the window.
static func spring(a: float, hz: float) -> float:
	if a < 0.0 or a >= KICK12_S:
		return 0.0
	var w := TAU * hz
	var wd := w * sqrt(1.0 - KICK12_Z * KICK12_Z)
	return -exp(-KICK12_Z * w * a) * cos(wd * a)


## Screen pixel offset of the recoil kick: dir = unit screen vector along the line of fire (toward the target).
## Soldiers add a muzzle climb (the sprite rises a little and settles on the same spring, half as fast).
static func kick_px(km: float, age: float, dir: Vector2, soldier: bool) -> Vector2:
	if age < 0.0 or km <= 0.0:
		return Vector2.ZERO
	var hz := kick_hz(km)
	var x := spring(age, hz)   # -1 .. ~0.2
	var px := dir * x * km * PX_PER_M   # x = -1 at the shot: km * PX_PER_M px back against dir
	if soldier:
		px.y -= CLIMB12_PX * maxf(0.0, -spring(age, hz * 0.5))
	return px


## --- walker turn-step --------------------------------------------------------------------------------------------
const TURNSTEP_RATE := 0.25  # rad/s: turning faster than this without travelling plays turnstep12
const TURNSTEP_HZ := 5.0     # turnstep frames per second


## turnstep12 column (-1 = not turning on the spot or no set). tr = turn rate (rad/s), t = time.
static func turnstep_col(v: Dictionary, moving: bool, tr: float, id: int, t: float) -> int:
	if moving or absf(tr) <= TURNSTEP_RATE:
		return -1
	var k := "turnstep12_l" if tr < 0.0 else "turnstep12_r"
	var tl = v.get(k)
	if not (tl is Array) or (tl as Array).is_empty():
		return -1
	return int(tl[posmod(int(floor(t * TURNSTEP_HZ + MotionT.seed_of(id) * tl.size())), tl.size())])


## Seconds since id's last shot (-1 = none known). A hot kick fixes the shot time (t - elapsed kick), so the
## clock does not depend on the frame rate; a new kick restarts the sequence.
static func shot_age(motion, st, id: int, t: float) -> float:
	var r := _ms(motion, st, "recoil", id)
	if r > 0.0:
		_shot[id] = t - (1.0 - minf(r, 1.0)) * MotionT.KICK_T
	var s0 = _shot.get(id)
	if s0 == null:
		return -1.0
	return maxf(0.0, t - float(s0))


## Idle12 column for time t (4 per second, per-unit phase).
static func idle12_col(v: Dictionary, id: int, t: float) -> int:
	var il: Array = v.idle12
	return int(il[posmod(int(floor(t * IDLE12_HZ + MotionT.seed_of(id) * il.size())), il.size())])


## Move12 column for distance travelled dist (tiles).
static func move12_col(v: Dictionary, dist: float) -> int:
	var ml: Array = v.move12
	var k := float(v.get("move12_tile", TILE12))
	return int(ml[posmod(int(floor(dist * k * ml.size())), ml.size())])


## The ANIM12 pick. fire_age = seconds since the last shot (-1 = none), tr = turn rate (rad/s), dist = tiles
## travelled. base / idle / moving / firing as in pick (firing: base is the plain fire frame).
static func pick12(v: Dictionary, base: int, idle: bool, moving: bool, firing: bool, fire_age: float, tr: float,
		dist: float, id: int, hp_frac: float, t: float) -> int:
	if not (idle or moving or firing):
		return base   # specials (parked, landed, unload, dive, ramp, ...) stay
	if fire_age >= 0.0:
		var fs := float(v.get("fire12_s", FIRE12_S))
		var rs := float(v.get("reload12_s", RELOAD12_S))
		if v.get("fire12") is Array and fire_age < fs:
			var fl: Array = v.fire12
			return int(fl[clampi(int(floor(fire_age / fs * fl.size())), 0, fl.size() - 1)])
		var ra := fire_age - (fs if v.get("fire12") is Array else 0.0)
		if v.get("reload12") is Array and ra >= 0.0 and ra < rs:
			var rl: Array = v.reload12
			return int(rl[clampi(int(floor(ra / rs * rl.size())), 0, rl.size() - 1)])
	if not moving:   # MOTION12: a walker turning on the spot steps its feet round (turnstep12_l / _r)
		var tsc := turnstep_col(v, false, tr, id, t)
		if tsc >= 0:
			return tsc
	if moving and v.has("turn_l12") and v.has("turn_r12") and absf(tr) > BANK:
		return int(v.turn_l12) if tr < 0.0 else int(v.turn_r12)
	if v.has("bank_l") and v.has("bank_r") and not v.has("turn_l12") and absf(tr) > BANK:
		return int(v.bank_l) if tr < 0.0 else int(v.bank_r)
	if moving:
		if v.get("move12") is Array:
			return move12_col(v, dist)
		return base
	if v.has("damaged") and hp_frac < 0.5 and fposmod(t + MotionT.seed_of(id) * DMG12_PERIOD, DMG12_PERIOD) < DMG12_SHOW:
		return int(v.damaged)
	if v.get("idle12") is Array:
		return idle12_col(v, id, t)
	return base


## Final sheet column. base = the column the layer picked (idle / move / fire / special); idle / moving say
## whether base is the plain idle or move frame (specials such as parked, unload, dive are never replaced).
## firing (G12 slice 12): base is the plain fire frame (an ANIM12 unit plays fire12 / reload12 / idle12 over it).
static func pick(v: Dictionary, base: int, idle: bool, moving: bool, motion, id: int, hp_frac: float, t: float, firing: bool = false) -> int:
	if v.is_empty():
		return base
	var st = (motion as MotionT).vs.get(id) if motion is MotionT else null
	if has12(v):
		var dist := _ms(motion, st, "track_phase", id) if motion != null else t * 1.5
		return pick12(v, base, idle, moving, firing, shot_age(motion, st, id, t), _ms(motion, st, "turn_rate", id),
			dist, id, hp_frac, t)
	# G7.1 ANIM71 E4-2.2: recoil wins over bank while the kick is hot (polish the shot reaction)
	if v.has("recoil") and _ms(motion, st, "recoil", id) > RECOIL and (idle or moving or not v.has("bank_l")):
		return int(v.recoil)
	if v.has("bank_l") and v.has("bank_r") and (idle or moving):
		var tr := _ms(motion, st, "turn_rate", id)
		if absf(tr) > BANK:
			return int(v.bank_l) if tr < 0.0 else int(v.bank_r)
	if moving:
		var ph := _ms(motion, st, "track_phase", id)
		if v.get("move") is Array and not (v.move as Array).is_empty():
			var mv: Array = v.move
			return int(mv[posmod(int(floor(ph * WALK_PX)), mv.size())])
		if v.get("track") is Array and not (v.track as Array).is_empty():
			var tk: Array = v.track
			return int(tk[posmod(int(floor(ph * TRACK_PX)), tk.size())])
		if v.has("burner") and posmod(int(floor(t * 10.0)), 2) == 1:
			return int(v.burner)
		return base
	if idle:
		if v.has("damaged") and hp_frac < 0.5:
			return int(v.damaged)
		if v.has("pulse") and posmod(int(floor(t * PULSE_HZ * 2.0)), 2) == 1:
			return int(v.pulse)
	return base


## Separate turret (anim61.turret, mbt / ifv): returns {} when the def has none, else
## {hull: hull-only column for the base, file, mask, fw, fh, pivot, col: turret sheet column, row: turret facing row}.
## frame_col(name) -> column is BatchArt.frame_col bound to the def. aim_row: turret facing row (hull row until aiming).
static func turret(v: Dictionary, frame_col: Callable, moving: bool, firing: bool, motion, id: int, aim_row: int) -> Dictionary:
	var tt = v.get("turret")
	if not (tt is Dictionary):
		return {}
	var hull: Dictionary = tt.get("hull", {})
	var hc := int(frame_col.call(String(hull.get("move" if moving else "idle", ""))))
	if hc < 0:
		return {}
	var col := 0
	if _m(motion, "recoil", id) > RECOIL:
		col = 2
	elif firing:
		col = 1
	return {"hull": hc, "file": tt.file, "mask": tt.mask, "fw": int(tt.fw), "fh": int(tt.fh), "pivot": tt.pivot,
		"col": col, "row": posmod(aim_row, int(tt.get("facings", 8)))}
