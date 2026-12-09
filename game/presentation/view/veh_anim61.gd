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
	_rope.erase(id)
	_cnt12.erase(id)
	_hk12.erase(id)


# ================================================================ vtolrope12 / vtoljoin12 (owner 2026-12-08): troop deployment
## The QRF VTOL's deploy12 set (tools/art/g12_roster_models_veh.gd vtol_deploy12), DEPLOY12_N frames:
##   0 both side doors half open (also used while they shut), 1 bars out and both ropes thrown, 2-3 hold (the ropes
##   swing in the rotor wash), 4-7 a man on the left rope at slide step 0-3 (right rope empty), 8-9 a man on the right
##   rope at step 2-3 (left rope empty), 10-13 a man on the left rope at step i and one on the right at step (i + 2) % 4,
##   14 ropes let go. DEPLOY12_MEN lists who each frame draws.
## In the air the picture follows the sim's drop tick for tick (snap.g7u[id].rope12 = Transport.rope12, see
## sim/render_snap.gd _rope12_entry): rig, each man's slide and the stow come from its ticks, never from a view clock,
## so a one-tick moving blip cannot cancel anything. A man is drawn on the rope for `slide` ticks that END on the tick
## the sim puts him on the ground; from that tick he is the real unit standing at the rope foot, so no man is drawn
## twice. The men alternate ropes, left first (rope12.sides).
## vtoljoin12c: the deploy frames draw the craft HZ12 (1.5 m) higher than the base frames, so both rope feet show below
## the hull in every facing. The craft climbs into that hover while the doors open and the bars swing out (rig ticks
## 0-13) and sinks back while the doors shut (the end of the stow): deploy12_col leaves the vertical offset of the
## picked frame in `dy12` (px, + = draw lower), which the layer adds to the craft's lift.
## Landed (no rope12: the sim puts the men on the ground in one tick) the doors open and shut once when the cargo count
## falls; no man is drawn in the door, because every man is already a real unit on the ground. A drop cut short by a
## move order shows the base frame (doors shut) at once while the craft sinks back to its normal height and flies off.
const DEPLOY12_N := 15
## [left rope step, right rope step] drawn in each deploy12 frame (-1: nobody on that rope).
const DEPLOY12_MEN := [[-1, -1], [-1, -1], [-1, -1], [-1, -1], [0, -1], [1, -1], [2, -1], [3, -1], [-1, 2], [-1, 3],
	[0, 2], [1, 3], [2, 0], [3, 1], [-1, -1]]
const DEPLOY12_STEPS := 4       # a man's slide is drawn in 4 steps (6 ticks each at the sim's 24-tick slide)
const DEPLOY12_OPEN_T := 6      # rig ticks: doors sliding open (frame 0)
const DEPLOY12_BAR_T := 8       # rig ticks: bars swung out, ropes thrown (frame 1); then the hold frames
const DEPLOY12_HOLD_T := 4      # ticks per hold frame (2 / 3 alternate: the ropes swing)
const DEPLOY12_REL_T := 12      # stow ticks with the ropes let go (frame 14); the rest of the stow the doors shut (0)
const DEPLOY12_CLOSE_S := 0.3   # cut short: the craft sinks back to its normal height (base frame)
const DEPLOY12_LAND_S := 0.6    # landed: the doors open and shut once (frame 0) when the cargo count falls
const DEPLOY12_GAP := 2.0       # s without a call: the unit's deploy state starts again
const DEPLOY12_HZ_PX := 14.7    # = g12_roster_models_veh.gd HZ12 (1.5 m) x 9.8 px a metre: the deploy frames' extra height
static var _rope: Dictionary = {}    # id -> view state (cut short, landed doors)
static var _cnt12: Dictionary = {}   # id -> [cargo count, landed] at the last call (landed doors start when it falls)
static var _dcols: Dictionary = {}   # def -> deploy12 columns ([] = the sheet has none)
static var dy12 := 0.0               # vertical offset (px, + = lower) of the last deploy12_col pick; 0 when none


## deploy12 columns of def (art = BatchArt, duck-typed frame_col); [] unless every frame is in the sheet.
static func deploy12_cols(art, def: String) -> Array:
	if _dcols.has(def):
		return _dcols[def]
	var cols: Array = []
	if art != null and art.has_method("frame_col"):
		for i in DEPLOY12_N:
			var c := int(art.frame_col(def, "deploy12_%d" % i))
			if c < 0:
				cols = []
				break
			cols.append(c)
	_dcols[def] = cols
	return cols


## Men on the ropes at snapshot tick `tick` of the drop r (snap.g7u[id].rope12): [[k, side, step], ...], k the man's
## number in this drop (0 = first down), side 0 left / 1 right, step 0..DEPLOY12_STEPS-1 down the rope. The j-th man
## still to go is put down on tick t1 + j * gap; he is on the rope from `slide` ticks before that until the tick before
## (vtoljoin12c: never from before r.ro, the tick an unload ordered during the stow re-opened the drop).
static func deploy12_men(r: Dictionary, tick: int) -> Array:
	var o: Array = []
	var ph := String(r.get("ph", ""))
	if ph != "rig" and ph != "drop":
		return o
	var t1 := int(r.get("t1", 0))
	var gap := maxi(1, int(r.get("gap", 12)))
	var sl := maxi(1, int(r.get("slide", 24)))
	var ro := int(r.get("ro", -1))
	var n := int(r.get("n", 0))
	var sides: Array = r.get("sides", [])
	if ph == "rig" and tick - int(r.get("t0", 0)) < DEPLOY12_OPEN_T + DEPLOY12_BAR_T:
		return o   # the ropes are not down yet
	for j in sides.size():
		var land := t1 + j * gap
		var st := maxi(land - sl, ro) if ro >= 0 else land - sl
		if tick < st:
			break
		if tick >= land:
			continue
		o.append([n + j, int(sides[j]), clampi((tick - st) * DEPLOY12_STEPS / maxi(1, land - st), 0, DEPLOY12_STEPS - 1)])
	return o


## deploy12 frame index (0..DEPLOY12_N-1) for the drop r at snapshot tick `tick`; -1 when r is no air drop.
static func deploy12_frame(r: Dictionary, tick: int) -> int:
	var ph := String(r.get("ph", ""))
	var a := tick - int(r.get("t0", 0))
	match ph:
		"rig":
			if a < DEPLOY12_OPEN_T:
				return 0
			if a < DEPLOY12_OPEN_T + DEPLOY12_BAR_T:
				return 1
		"stow":
			return 14 if a < DEPLOY12_REL_T else 0
		"drop":
			pass
		_:
			return -1
	var ls := -1
	var rs := -1
	for m in deploy12_men(r, tick):   # earliest first: one man a rope (gap x 2 = slide)
		if int(m[1]) == 0 and ls < 0:
			ls = int(m[2])
		elif int(m[1]) == 1 and rs < 0:
			rs = int(m[2])
	if ls >= 0 or rs >= 0:
		var k := DEPLOY12_MEN.find([ls, rs])
		if k >= 0:
			return k
		if ls >= 0:
			return 4 + ls
	return 2 + posmod(tick / DEPLOY12_HOLD_T, 2)


## How far (0..1) the craft has climbed into the deploy hover at snapshot tick `tick` of the drop r: 0 at the rig's
## start, 1 once the bars are out (rig tick 14) through the drop and while the ropes are let go, back to 0 while the
## doors shut at the end of the stow.
static func deploy12_climb(r: Dictionary, tick: int) -> float:
	var a := float(tick - int(r.get("t0", 0)))
	match String(r.get("ph", "")):
		"rig":
			return clampf(a / float(DEPLOY12_OPEN_T + DEPLOY12_BAR_T), 0.0, 1.0)
		"stow":
			var sh := float(maxi(1, int(r.get("t1", 0)) - int(r.get("t0", 0)) - DEPLOY12_REL_T))
			return clampf(1.0 - (a - float(DEPLOY12_REL_T)) / sh, 0.0, 1.0)
	return 1.0


## Deploy column for unit id, or -1 (keep the normal pick); sets dy12 (the vertical offset of what is drawn, px).
## r12 = snap.g7u[id].rope12 (null when no air drop), tick = the snapshot tick; unload = FLAG_UNLOAD, cnt = cargo count
## bits, landed = FLAG_LANDED, moving = FLAG_MOVING, t = view time (s). While the sim's drop runs the moving flag is not
## read (the sim ends rope12 the tick the craft moves off).
static func deploy12_col(cols: Array, _unload: bool, cnt: int, landed: bool, _moving: bool, id: int, t: float, r12 = null, tick := -1) -> int:
	dy12 = 0.0
	if cols.size() < DEPLOY12_N:
		return -1
	var was = _cnt12.get(id)
	_cnt12[id] = [cnt, landed]
	var s = _rope.get(id)
	if s != null and (t < float(s.last) or t - float(s.last) > DEPLOY12_GAP):
		_rope.erase(id)
		s = null
	if r12 is Dictionary and not landed:   # the air drop: the sim's ticks decide every frame
		var fr := deploy12_frame(r12, tick)
		var c := deploy12_climb(r12, tick)
		_rope[id] = {"ph": "sim", "sph": String(r12.get("ph", "")), "end": int(r12.get("t1", 0)), "c": c, "last": t, "t0": t}
		if fr < 0:
			return -1
		dy12 = DEPLOY12_HZ_PX * (1.0 - c)
		return int(cols[fr])
	if s == null and landed and was is Array and bool(was[1]) and cnt < int(was[0]):
		s = {"ph": "land", "t0": t, "last": t}   # landed: the cargo left the craft (all at once): doors open and shut
		_rope[id] = s
	if s == null:
		return -1
	s.last = t
	if String(s.ph) == "sim":   # the sim's drop is over
		if String(s.sph) == "stow" and (tick < 0 or tick >= int(s.end)):
			_rope.erase(id)   # stowed: the doors are shut and the craft is back at its normal height
			return -1
		s.ph = "close"   # cut short (moved off or set down): ropes and doors gone at once, the craft sinks back
		s.t0 = t
		s["c0"] = float(s.get("c", 1.0))
	match String(s.ph):
		"close":
			var c := float(s.c0) * (1.0 - (t - float(s.t0)) / DEPLOY12_CLOSE_S)
			if c <= 0.0 or landed:
				_rope.erase(id)
				return -1
			dy12 = -DEPLOY12_HZ_PX * c   # the base frame (doors shut), drawn still a little high
			return -1
		"land":
			if not landed or t - float(s.t0) >= DEPLOY12_LAND_S:
				_rope.erase(id)
				return -1
			dy12 = DEPLOY12_HZ_PX   # frame 0 is drawn at the deploy hover: on the ground it goes down by all of it
			return int(cols[0])
	_rope.erase(id)
	_cnt12.erase(id)
	return -1


# ================================================================ hookhoist12 (owner 2026-12-09): the Medevac Hook's hoist
## The Hook's hoist12 set (tools/art/g12_roster_models_veh.gd hook_hoist12), HOIST12_N frames: 0 door sliding open,
## 1 boom out with the empty litter at the head, 2-5 litter going down, 6-7 on the ground with the casualty strapped in,
## 8-11 winched up turning, 12 pulled in at the door, 13 boom folded and door sliding shut.
## The picture reads snap.g7u[id].hoist12 (sim/render_snap.gd _hoist12_entry = Hospital71 hk12): every frame comes from
## the sim's phase ticks (ts.lower / strap / up / stow / end), never from a view clock, so it follows the sim tick for
## tick; the casualty is in the litter exactly from ts.strap, the tick the sim hides his unit (evac_by). No entry =
## no hoist (moving, landed, parked, cancelled): base frames. The moving flag is not read, so a one-tick blip cannot
## flicker. The frames draw the craft HOOK12_HZ (1.5 m) higher: hoist12_col leaves in hy12 the offset that climbs into
## it while the door opens and sinks back while it shuts, so the first and last hoist frames do not jump.
const HOIST12_N := 14
const HOIST12_OPEN_T := 6       # lower ticks: door sliding open (frame 0)
const HOIST12_ARM_T := 8        # lower ticks: boom out, litter at the head (frame 1); then frames 2-5 down to the ground
const HOIST12_STRAP_T := 10     # strap ticks per frame (6 / 7 alternate: the cable sways)
const HOIST12_IN_T := 10        # stow ticks with the litter pulled in (frame 12); the rest frame 13, door shutting
const HOIST12_HZ_PX := 14.7     # = g12_roster_models_veh.gd HOOK12_HZ (1.5 m) x 9.8 px a metre
static var _hcols: Dictionary = {}
static var hy12 := 0.0          # vertical offset (px, + = lower) of the last hoist12_col pick; 0 when none


## hoist12 columns of def (art = BatchArt, duck-typed frame_col); [] unless every frame is in the sheet.
static func hoist12_cols(art, def: String) -> Array:
	if _hcols.has(def):
		return _hcols[def]
	var cols: Array = []
	if art != null and art.has_method("frame_col"):
		for i in HOIST12_N:
			var c := int(art.frame_col(def, "hoist12_%d" % i))
			if c < 0:
				cols = []
				break
			cols.append(c)
	_hcols[def] = cols
	return cols


## hoist12 frame (0..HOIST12_N-1) at snapshot tick `tick` of hoist r (snap.g7u[id].hoist12); -1 outside the hoist.
static func hoist12_frame(r: Dictionary, tick: int) -> int:
	var ts: Dictionary = r.get("ts", {})
	if ts.is_empty() or tick < int(ts.get("lower", 0)) or tick >= int(ts.get("end", 0)):
		return -1
	if tick < int(ts.strap):
		var a := tick - int(ts.lower)
		if a < HOIST12_OPEN_T:
			return 0
		if a < HOIST12_OPEN_T + HOIST12_ARM_T:
			return 1
		var dn := maxi(1, int(ts.strap) - int(ts.lower) - HOIST12_OPEN_T - HOIST12_ARM_T)
		return 2 + clampi((a - HOIST12_OPEN_T - HOIST12_ARM_T) * 4 / dn, 0, 3)
	if tick < int(ts.up):
		return 6 + posmod((tick - int(ts.strap)) / HOIST12_STRAP_T, 2)
	if tick < int(ts.stow):
		return 8 + clampi((tick - int(ts.up)) * 4 / maxi(1, int(ts.stow) - int(ts.up)), 0, 3)
	return 12 if tick - int(ts.stow) < HOIST12_IN_T else 13


## True when frame f of the hoist set draws the casualty in the litter (6-12).
static func hoist12_cas(f: int) -> bool:
	return f >= 6 and f <= 12


## 0..1: how far the picture has climbed into the hoist frames' extra height at tick `tick` (1 = fully up).
static func hoist12_climb(r: Dictionary, tick: int) -> float:
	var ts: Dictionary = r.get("ts", {})
	if ts.is_empty() or tick < int(ts.get("lower", 0)) or tick >= int(ts.get("end", 0)):
		return 0.0
	if tick < int(ts.strap):
		return clampf(float(tick - int(ts.lower)) / float(HOIST12_OPEN_T + HOIST12_ARM_T), 0.0, 1.0)
	if tick < int(ts.stow) + HOIST12_IN_T:
		return 1.0
	return clampf(1.0 - float(tick - int(ts.stow) - HOIST12_IN_T) / float(maxi(1, int(ts.end) - int(ts.stow) - HOIST12_IN_T)), 0.0, 1.0)


## The column to draw for a Hook with hoist entry r (null = none) at snapshot tick `tick`; -1 = keep the base frame.
## Sets hy12. Landed never hoists (the sim's hoist is from the hover only).
## hookpic12 (P2): with the unit's id, a hoist that ends early (lift cancelled in lower, strap, up or stow; entry gone)
## does not jump: the base frame (door shut) is drawn still high and sinks back to the base height by one
## HOIST12_SINK_T-th of the hoist height a snapshot tick, as the normal end does. Without an id (tests of the bare
## picker) nothing is remembered.
const HOIST12_SINK_T := 8       # snapshot ticks to sink from the full hoist height back to the base height
static var _hk12: Dictionary = {}   # id -> [last hoist tick, climb (0..1) at that tick]
static func hoist12_col(cols: Array, r, tick: int, landed: bool, id := -1) -> int:
	hy12 = 0.0
	if cols.size() < HOIST12_N or tick < 0:
		return -1
	var f := hoist12_frame(r, tick) if r is Dictionary and not landed else -1
	if f >= 0:
		var c := hoist12_climb(r, tick)
		if id >= 0:
			_hk12[id] = [tick, c]
		hy12 = HOIST12_HZ_PX * (1.0 - c)
		return int(cols[f])
	if id >= 0 and _hk12.has(id):   # ended (early or not): sink from the last hoist height, tick by tick
		var s: Array = _hk12[id]
		var dt := tick - int(s[0])
		var c := float(s[1]) - float(dt) / float(HOIST12_SINK_T)
		if landed or dt < 0 or c <= 0.0:
			_hk12.erase(id)
		else:
			hy12 = -HOIST12_HZ_PX * c   # the base frame, drawn still this much high
	return -1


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
