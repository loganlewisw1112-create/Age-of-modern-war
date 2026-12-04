extends RefCounted
## G6.1 (ANIMA61) render motion layer. PRESENTATION ONLY: reads the render snapshot values the entity
## layer hands it (interpolated tile position, sim facing, snapshot flags) plus view events, keeps a
## per-entity visual state keyed by id (pruned on death / when unseen), and returns a drawn facing,
## a bounded drawn offset and small pixel reactions. It never writes to the sim; its only randomness
## is a pure hash of the id (cosmetic, no RNG object). No class_name: preload it.
##
## Frame-selection API (fact anim.frame_api, used by entity_layer / batch_art and ANIMB61 vehicles):
##   step(id, cls, pos_tile, sim_facing, flags, t)  -> sets out_face, out_off (tiles), out_px (px), out_flash, out_lean
##   row(id) -> 0..7 facing row of the drawn facing      speed(id) -> tiles/s (smoothed)
##   turn_rate(id) -> rad/s signed (banking)              track_phase(id) -> tiles travelled (track / wheel phase)
##   recoil(id) -> 0..1 (1 = just fired)                  flinch(id) -> 0..1 (1 = just hit)
##   lean(id) -> signed lateral lean px (G7.1 ANIM71 E4-2.1 infantry weight)
##   on_shot(shooter_id, target_id)                      kill(id, def, owner, t) / forget(id)
##   static inf_col(cols, posture, t, seed, fat) -> sheet column of the infantry set (see POSE_*)
##   static weight_for(def_name) -> WT_* companion cue (E4-2.4); pass as step(..., weight)
##
## G7.1 ANIM71 E4-2.1 (presentation only): human infantry weight (feet plant, lean into turns, deeper recoil
## plant) + procedural aim lead (drawn facing / aim_row lead moving targets via hashed id seed, no RNG).
## G7.1 ANIM71 E4-2.2: human vehicles deepen brake squat, continuous suspension rock, hull recoil rock
## (presentation only; no RNG). E4-2.4: optional companion weight cues (dog gallop, UGV track rock,
## sentinel plant) via step weight=WT_* / weight_for(def).
## G7.1 ANIM71 E4-2.5: Machine / walker locomotion (terrain-adaptive plant, damage limp, scramble/weight)
## via WT_WALKER / WT_MACHINE + step(hp_frac, terr_raise). E4-2.6: distinct machine wreck break-up cues
## (kill_machine / break_at) — presentation only; does not touch fx_layer / gore71_layer / sim hash.

const MAX_OFF := 0.3            # drawn position never further than this (tiles) from the interpolated sim pos
const TURN := [10.0, 3.2, 1.6, 3.6, 0.9]   # max turn rad/s per class: infantry, vehicle, heavy, air, ship
const LAG := [0.10, 0.22, 0.30, 0.40, 0.60] # velocity smoothing time constant (s): ease in / out feel
const BACK := 0.35              # offset relaxes back toward the sim position with this time constant (s)
const KICK_T := 0.09            # recoil kick duration (s)
const FLINCH_T := 0.16          # hit flinch duration (s)
const KICK_EVERY := 0.55        # s between cosmetic recoil kicks while the snapshot firing flag is up
const CORPSE_CAP := 240         # G7 (LOOK7): lingering corpses, hard cap (was 160)
const CORPSE_SOFT := 216        # over this the oldest start their fade-out first (oldest fade first)
const CORPSE_HARD := CORPSE_CAP
const CORPSE_LIFE := 45.0       # s a corpse lingers (G7: was 14; fades over the last FADE s)
const FADE := 4.0
const DIE_STEP := 0.2           # s per die_0..die_2 frame
const FACING_STEP := PI / 4.0
enum { CLS_INF, CLS_VEH, CLS_HEAVY, CLS_AIR, CLS_SHIP }
# posture bits (entity_layer builds them from snapshot flags + REAL61 morale, guarded)
const P_MOVING := 1
const P_FIRING := 2
const P_RUN := 4
const P_PINNED := 8
const P_SUPPRESSED := 16
const P_WOUNDED := 32
const P_BROKEN := 64
const P_THROW := 128
# per-id state slots
const S_FACE := 0
const S_T := 1
const S_VX := 2
const S_VY := 3
const S_OX := 4
const S_OY := 5
const S_PX := 6
const S_PY := 7
const S_KICK := 8
const S_FLINCH := 9
const S_SEED := 10
const S_CLS := 11
const S_SPD := 12
const S_FIRE := 13
const S_TURN := 14
const S_DIST := 15
const S_SX := 16
const S_SY := 17
const S_MV := 18     # G6.1 (ANIMC61): moving flag last frame (suspension start / stop)
const S_SUSP := 19   # signed suspension timer: < 0 squat on start, > 0 dip on brake/stop
const S_AIM := 20    # last shot target id (turret aim / infantry look), -1 none
const S_AIMT := 21   # time of that shot
const S_ROW := 22   # PATH7-2 CR 6994: drawn facing row + 1 (0 = unset)
const S_WT := 23    # G7.1 ANIM71 E4-2.4: companion weight kind (WT_*)
const S_HP := 24    # G7.1 ANIM71 E4-2.5: last hp_frac 0..1 (damage gait)
const S_TERR := 25  # G7.1 ANIM71 E4-2.5: terrain raise cue (px) for adaptive plant / scramble
const S_MVT := 26   # G12 MOTION12: time of the last start / stop (suspension bob clock)
const S_MVS := 27   # G12 MOTION12: +1 the last change was a stop, -1 a start, 0 none yet
const S_N := 28
## G12 slice 12, third wave (MOTION12 section 5). Both default off, so the older reactions stay for callers that do
## not ask (tests pin them); the entity layer turns them on:
## kick12: the linear recoil push (KICK_T) is not added to out_px; the layer draws VehAnim61.kick_px (damped spring)
## susp12: ground vehicles (not walkers / Machines) settle with one damped bob of at most BOB12_PX on start and stop,
##         in place of the brake / launch squat.
var kick12 := false
var susp12 := false
const BOB12_PX := 1.0     # bob amplitude (px): "a pixel or less"
const BOB12_HZ := 2.4     # bob frequency
const BOB12_TAU := 0.16   # bob decay time constant (s)
const BOB12_S := 0.8      # s the bob is drawn after a start / stop


## The suspension bob (px, +y = down) age s after a start (sgn -1) or stop (sgn +1): a stop dips the nose then
## rebounds, a start sits back on the rear; one damped swing, |y| <= BOB12_PX.
static func bob12(age: float, sgn: float) -> float:
	if sgn == 0.0 or age < 0.0 or age >= BOB12_S:
		return 0.0
	return clampf(BOB12_PX * 1.6 * sgn * exp(-age / BOB12_TAU) * sin(TAU * BOB12_HZ * age), -BOB12_PX, BOB12_PX)
const ROW_HYS := 0.12   # rad past the 22.5 deg boundary before the drawn row changes
const SUSP_T := 0.22 # G7.1 ANIM71 E4-2.2: s of suspension after start / brake (was 0.15)
const BRAKE_PX := 2.35 # G7.1 ANIM71 E4-2.2: max brake squat (stop dip) px
const LAUNCH_PX := 1.55 # G7.1 ANIM71 E4-2.2: accel nose-up squat px
const ROCK_PX := 0.85  # G7.1 ANIM71 E4-2.2: continuous suspension rock amplitude while moving
const AIM_HOLD := 3.0 # s a turret / soldier keeps aiming at its last target
const AIM_LEAD := 0.18 # G7.1 ANIM71 E4-2.1: seconds of target velocity lead for aim / look
const LEAN_TURN := 5.0 # rad/s that maps to full infantry lean
const LEAN_PX := 1.5   # max lateral lean at LEAN_TURN (px); run scales 1.25x
const BREAK_LIFE := 0.9 # G7.1 ANIM71 E4-2.6: s of machine wreck break-up cue
const BREAK_RAD := 48.0 # px: wreck draw uses a cue within this of its ground point
# G7.1 ANIM71 E4-2.4 companion + E4-2.5 Machine weight kinds (presentation only; 0 = human / default)
enum { WT_NONE = 0, WT_DOG = 1, WT_UGV = 2, WT_SENT = 3, WT_WALKER = 4, WT_MACHINE = 5 }
# G7.1 ANIM71 E4-2.6 machine death / wreck break-up kinds (presentation only)
enum { DK_NONE = 0, DK_WALKER = 1, DK_BRUTE = 2, DK_SMALL = 3, DK_CELL = 4 }

var vs: Dictionary = {}          # id -> PackedFloat32Array(S_N)
var corpses: Array = []          # [id, art cache Array (batch_art cache_unit), screen pos, row, t0]
var breaks: Array = []           # G7.1 ANIM71 E4-2.6: [screen pos, t0, kind DK_*, seed]
## G7.1 DAMAGE71 CR 1897 (board seq 1897): in Last Protocol with Gore71 state (snap.g71.gore71 != null; set by the
## entity layer each refresh) the settled body is drawn by gore71_layer.gd, so a corpse ends once its death animation
## has settled (GORE_SETTLE s after death, after the landing for a thrown body) instead of lingering CORPSE_LIFE.
var gore_hand := false
const GORE_SETTLE := 1.5        # PROVISIONAL: die_0..2 settle at 0.4 s, a thrown body lies still ~0.4 s after landing
var out_face := 0.0
var out_off := Vector2.ZERO
var out_px := Vector2.ZERO
var out_flash := 0.0
var out_lean := 0.0             # G7.1 ANIM71 E4-2.1: signed lateral lean px (infantry); 0 for other classes
var _now := 0.0


static func seed_of(id: int) -> float:
	var h := (id * 2654435761) & 0xFFFFFF
	return float(h) / 16777216.0


static func class_for(is_inf: bool, is_air: bool, is_ship: bool, def_name: String) -> int:
	if is_inf:
		return CLS_INF
	if is_air:
		return CLS_AIR
	if is_ship:
		return CLS_SHIP
	if def_name.contains("tank") or def_name.contains("artillery") or def_name.contains("howitzer") or def_name.contains("heavy"):
		return CLS_HEAVY
	return CLS_VEH


## G7.1 ANIM71 E4-2.4/2.5: companion + Machine/walker weight kind from def name. Cheap; no art.
static func weight_for(def_name: String) -> int:
	if def_name.contains("robot_dog") or def_name.ends_with("_dog"):
		return WT_DOG
	if def_name.contains("ugv") or def_name.contains("robot_mule"):
		return WT_UGV
	if def_name.contains("wall_sentinel") or def_name == "g71_wall_sentinel":
		return WT_SENT
	# E4-2.5: walkers (siege / mega / colossus / conductor mast) before generic Machines
	if def_name.contains("walker") or def_name.contains("colossus") or def_name.contains("hive_conductor") \
			or def_name.contains("lazarus"):
		return WT_WALKER
	if def_name.begins_with("g71_m_") or def_name.begins_with("m_") or def_name.contains("brute") \
			or def_name.contains("sapper") or def_name.contains("reclaimer") or def_name.contains("glass_stalker") \
			or def_name.contains("turret_eater") or def_name.contains("packhunter") or def_name.contains("burrower") \
			or def_name.contains("assimilator") or def_name.contains("mimic_drone"):
		return WT_MACHINE
	return WT_NONE


## G7.1 ANIM71 E4-2.6: distinct Machine death / wreck break-up kind from def name (presentation only).
static func death_kind_for(def_name: String) -> int:
	var w := weight_for(def_name)
	if w == WT_WALKER or def_name.contains("walker") or def_name.contains("lazarus") \
			or def_name.contains("hive_conductor"):
		return DK_WALKER
	if def_name.contains("brute"):
		return DK_BRUTE
	if w == WT_DOG or def_name.contains("turret_eater") or def_name.contains("sapper") \
			or def_name.contains("glass") or def_name.contains("packhunter") or def_name.contains("burrower") \
			or def_name.contains("mimic") or def_name.contains("swarm"):
		return DK_SMALL
	if w == WT_MACHINE or def_name.begins_with("g71_m_") or def_name.begins_with("m_"):
		return DK_CELL
	return DK_NONE


func _state(id: int, cls: int, pos: Vector2, facing: float, t: float) -> PackedFloat32Array:
	var s = vs.get(id)
	if s == null or t - float(s[S_T]) > 0.5 or (Vector2(s[S_PX], s[S_PY]) - pos).length_squared() > 4.0:
		var dist := 0.0 if s == null else float(s[S_DIST])
		var wt0 := 0.0 if s == null or s.size() <= S_WT else float(s[S_WT])
		s = PackedFloat32Array()
		s.resize(S_N)
		s[S_FACE] = facing
		s[S_T] = t
		s[S_PX] = pos.x
		s[S_PY] = pos.y
		s[S_SEED] = seed_of(id)
		s[S_DIST] = dist
		s[S_AIM] = -1.0
		s[S_WT] = wt0
	s[S_CLS] = cls
	return s


## Advances id's visual state to time t. pos = interpolated sim tile position, facing = sim facing (rad).
## G7 PERFFPS7: same arithmetic as before (bit-identical outputs), cheaper: the state lookup is inlined, the per-class
## exp() factors are cached for the frame's dt (every unit of a frame shares t, so dt repeats), and out_s / out_row hand
## the entity layer this unit's state and its hysteresis row candidate (see commit_row) without more dictionary reads.
var out_s := PackedFloat32Array()   # the state array step() just advanced (a reference into vs)
var out_row := 0                    # row_h(id, out_face) as of this step (commit with out_s[S_ROW] = out_row + 1)
var _cdt := -1.0                    # dt the cached factors below belong to
var _ck := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])   # 1 - exp(-dt / LAG[cls])
var _cb := 0.0                      # exp(-dt / BACK)
func step(id: int, cls: int, pos: Vector2, facing: float, flags: int, t: float, weight: int = WT_NONE,
		hp_frac: float = 1.0, terr_raise: float = 0.0) -> void:
	var sv = vs.get(id)
	var s: PackedFloat32Array
	if sv == null or t - float(sv[S_T]) > 0.5 or (Vector2(sv[S_PX], sv[S_PY]) - pos).length_squared() > 4.0:
		s = _state(id, cls, pos, facing, t)
		vs[id] = s
	else:
		s = sv
	s[S_CLS] = cls
	if weight != WT_NONE:
		s[S_WT] = float(weight)
	s[S_HP] = clampf(hp_frac, 0.0, 1.0)
	s[S_TERR] = maxf(0.0, terr_raise)
	var dt := clampf(t - s[S_T], 0.0, 0.1)
	_now = t
	# smooth facing: turn toward sim facing (infantry: blend toward lead aim when tracking a target)
	var face_tgt := facing
	if cls == CLS_INF:
		var aim_a := _aim_lead_angle(s, pos, t)
		if not is_nan(aim_a):
			var aw := 0.72 if flags & P_FIRING else (0.48 if not (flags & P_MOVING) else 0.22)
			face_tgt = wrapf(facing + wrapf(aim_a - facing, -PI, PI) * aw, -PI, PI)
	var cur := s[S_FACE]
	var d := wrapf(face_tgt - cur, -PI, PI)
	var mx: float = float(TURN[cls]) * dt
	var stp := clampf(d, -mx, mx)
	s[S_FACE] = wrapf(cur + stp, -PI, PI)
	# acceleration feel: the drawn velocity eases toward the sim velocity; the difference accumulates into
	# a drawn offset that relaxes back and is clamped to MAX_OFF
	if dt > 0.0:
		s[S_TURN] = lerpf(s[S_TURN], stp / maxf(dt, 0.001), 0.25)
		if dt != _cdt:
			_cdt = dt
			for c in 5:
				_ck[c] = 1.0 - exp(-dt / float(LAG[c]))
			_cb = exp(-dt / BACK)
		var vsim := (pos - Vector2(s[S_PX], s[S_PY])) / dt
		var k: float = _ck[cls]
		var vx := lerpf(s[S_VX], vsim.x, k)
		var vy := lerpf(s[S_VY], vsim.y, k)
		var off := Vector2(s[S_OX] + (vx - vsim.x) * dt, s[S_OY] + (vy - vsim.y) * dt) * _cb
		off = off.limit_length(MAX_OFF)
		s[S_VX] = vx
		s[S_VY] = vy
		s[S_OX] = off.x
		s[S_OY] = off.y
		s[S_SPD] = Vector2(vx, vy).length()
		s[S_DIST] = fmod(s[S_DIST] + vsim.length() * dt, 1024.0)
		var kick := maxf(0.0, s[S_KICK] - dt)
		s[S_FLINCH] = maxf(0.0, s[S_FLINCH] - dt)
		var f0 := s[S_FIRE]
		if flags & P_FIRING:
			s[S_FIRE] = f0 + dt
			# while the firing flag is up, a recoil kick every KICK_EVERY s (on_shot adds the exact shots once wired)
			var sd := s[S_SEED]
			if floori((f0 + sd) / KICK_EVERY) != floori((f0 + dt + sd) / KICK_EVERY):
				kick = KICK_T
		else:
			s[S_FIRE] = 0.0
		s[S_KICK] = kick
		# G6.1 (ANIMC61): suspension bob on start / stop (vehicles); G7.1 ANIM71 E4-2.1: infantry feet plant too
		var mvg := 1.0 if flags & P_MOVING else 0.0
		if mvg != s[S_MV]:
			s[S_SUSP] = -SUSP_T if mvg > 0.0 else SUSP_T
			s[S_MVT] = t   # MOTION12 bob clock
			s[S_MVS] = -1.0 if mvg > 0.0 else 1.0
		s[S_MV] = mvg
		var su := s[S_SUSP]
		if su != 0.0:
			s[S_SUSP] = maxf(0.0, su - dt) if su > 0.0 else minf(0.0, su + dt)
	s[S_PX] = pos.x
	s[S_PY] = pos.y
	s[S_T] = t
	out_s = s
	out_face = s[S_FACE]
	out_off = Vector2(s[S_OX], s[S_OY])
	out_lean = 0.0
	# PATH7-2 hysteresis row candidate (= row_h(id, out_face) before its commit)
	var rr := int(s[S_ROW]) - 1
	if rr < 0 or absf(wrapf(out_face - float(rr) * (PI / 4.0), -PI, PI)) >= PI / 8.0 + ROW_HYS:
		rr = posmod(int(round(out_face * (4.0 / PI))), 8)
	out_row = rr
	# pixel reactions: walking bob / running sway (infantry), lean/plant, recoil kick, hit flinch,
	# vehicle brake squat / suspension rock (E4-2.2), companion weight (E4-2.4), Machine gait (E4-2.5)
	var kk := s[S_KICK] / KICK_T
	var fk := s[S_FLINCH] / FLINCH_T
	out_flash = fk
	var wt := int(s[S_WT])
	var veh_w := cls == CLS_VEH or cls == CLS_HEAVY
	var su2 := s[S_SUSP] if veh_w or cls == CLS_INF else 0.0
	var mv_inf := cls == CLS_INF and flags & P_MOVING and not (flags & P_PINNED)
	var lean_inf := cls == CLS_INF and mv_inf and absf(s[S_TURN]) > 0.15
	var mv_veh := veh_w and (flags & P_MOVING) != 0
	var mach := wt == WT_WALKER or wt == WT_MACHINE
	var hp := float(s[S_HP]) if s.size() > S_HP else 1.0
	var dmg_list := mach and hp < 0.55
	if kick12:
		kk = 0.0   # MOTION12: the layer draws the damped recoil spring instead
	var bob12v := 0.0
	if susp12 and veh_w and not mach:
		su2 = 0.0   # MOTION12: one damped bob replaces the squat
		bob12v = bob12(t - float(s[S_MVT]), float(s[S_MVS]))
	if kk <= 0.0 and fk <= 0.0 and su2 == 0.0 and bob12v == 0.0 and not mv_inf and not lean_inf and not mv_veh and not dmg_list:
		out_px = Vector2.ZERO
		return
	var px := Vector2.ZERO
	var seed := s[S_SEED]
	var dir := Vector2(cos(out_face) - sin(out_face), (cos(out_face) + sin(out_face)) * 0.5).normalized()
	if mv_inf:
		var run := (flags & P_RUN) != 0
		# E4-2.4: sentinel = heavier plant; dogs rarely use CLS_INF (walkers are CLS_VEH)
		var bob := 1.0 if wt != WT_SENT else 1.35
		var plant := 1.0 if wt != WT_SENT else 1.45
		var ph := t * ((2.4 if run else 1.7) * (0.85 if wt == WT_SENT else 1.0)) + seed
		var stride := absf(sin(ph * PI))
		px.y -= stride * (1.5 if run else 1.0) * bob
		# G7.1 ANIM71 E4-2.1: feet plant at contact (settle into the ground when the stride is down)
		px.y += maxf(0.0, 1.0 - stride * 2.0) * (0.55 if run else 0.4) * plant
		if run:
			px.x += sin(ph * PI) * 0.6
		# lean into turns (centripetal; screen lateral)
		if lean_inf:
			var lean_amt := clampf(s[S_TURN] / LEAN_TURN, -1.2, 1.2) * (1.25 if run else 1.0)
			out_lean = lean_amt * LEAN_PX
			px += Vector2(-dir.y, dir.x) * out_lean
	if mv_veh and mach:
		# G7.1 ANIM71 E4-2.5: Machine / walker terrain-adaptive gait, damage limp, scramble weight
		var terr_k := clampf(float(s[S_TERR]) / 24.0, 0.0, 1.5)
		var dmg := clampf(1.0 - hp, 0.0, 1.0)
		var gait_hz := (1.35 if wt == WT_WALKER else 1.85) * (1.0 - 0.38 * dmg) * (1.0 - 0.18 * minf(terr_k, 1.0))
		var phm := s[S_DIST] * TAU * gait_hz + seed * TAU
		var stride_m := absf(sin(phm))
		var amp := (1.6 if wt == WT_WALKER else 1.1) * (1.0 + 0.5 * terr_k)
		px.y -= stride_m * amp
		# heavier plant on raised / wall terrain (legs adapt)
		px.y += maxf(0.0, 1.0 - stride_m * 2.0) * (0.75 if wt == WT_WALKER else 0.5) * (1.0 + 0.65 * terr_k)
		# damage gait: list to seed side + hitch on the down stride
		if dmg > 0.35:
			var side_d := 1.0 if seed > 0.5 else -1.0
			px += Vector2(-dir.y, dir.x) * side_d * dmg * 1.15
			if sin(phm) < 0.0:
				px.y += dmg * 0.9
				px -= dir * dmg * 0.4
		# scramble over walls / raised ground while turning hard
		if terr_k > 0.35 and absf(s[S_TURN]) > 0.75:
			var scr := clampf(absf(s[S_TURN]) / 3.0, 0.0, 1.0) * (0.95 + 0.55 * terr_k)
			px.y -= scr * 1.25
			px += Vector2(-dir.y, dir.x) * signf(s[S_TURN]) * scr * 1.45
			out_lean = signf(s[S_TURN]) * scr * 1.85
		# walker weight: forward stretch on the up phase (heavier than dog gallop)
		if wt == WT_WALKER:
			px += dir * maxf(0.0, sin(phm)) * 0.75
		elif wt == WT_MACHINE:
			# Machine chassis sway into turns (chrome mass)
			var bank_m := clampf(s[S_TURN] / 2.4, -1.0, 1.0)
			px += Vector2(-dir.y, dir.x) * bank_m * 0.55
	elif mv_veh:
		# G7.1 ANIM71 E4-2.2: continuous suspension rock from track phase + turn; UGV/dog amplify
		var rock_amp := ROCK_PX * (1.35 if wt == WT_UGV else (1.2 if wt == WT_DOG else 1.0))
		var phv := s[S_DIST] * TAU * (2.4 if wt == WT_DOG else 1.7) + seed * TAU
		px.y += sin(phv) * rock_amp
		# lateral hull sway into turns (bank feel even without bank frames)
		var bank := clampf(s[S_TURN] / 2.8, -1.0, 1.0)
		px += Vector2(-dir.y, dir.x) * bank * (0.7 if wt == WT_UGV else 0.45)
		if wt == WT_DOG:
			# quadruped gallop: forward stretch on the up phase
			px += dir * maxf(0.0, sin(phv)) * 0.55
	elif dmg_list:
		# E4-2.5: damaged Machine at a halt still lists (seed-side sag)
		var side_h := 1.0 if seed > 0.5 else -1.0
		px += Vector2(-dir.y, dir.x) * side_h * (1.0 - hp) * 0.85
		px.y += (1.0 - hp) * 0.55
	if kk > 0.0:
		px -= dir * kk * (1.2 if cls == CLS_INF else 2.6)
		if cls == CLS_INF:
			px.y += kk * 0.7   # G7.1 ANIM71 E4-2.1: plant under recoil
		elif veh_w:
			# G7.1 ANIM71 E4-2.2: deeper hull rock + slight nose dip on a shot
			px.y += 1.65 * kk
			px += dir * kk * 0.35
	if su2 != 0.0:
		var ease := absf(su2) / SUSP_T   # 1 at onset -> 0 as it settles (deterministic)
		if cls == CLS_INF:
			# feet plant on start (lean forward + settle) / stop (hard plant)
			var sent_m := 1.25 if wt == WT_SENT else 1.0
			if su2 < 0.0:
				px += dir * 0.85 * sent_m
				px.y += 0.45 * sent_m
			else:
				px.y += 1.15 * sent_m
		else:
			# G7.1 ANIM71 E4-2.2: deepened brake squat (stop) / launch squat (start)
			if su2 < 0.0:
				px.y -= LAUNCH_PX * ease
				px += dir * 0.4 * ease
			else:
				px.y += BRAKE_PX * ease
				px -= dir * 0.55 * ease   # nose dive into the brake
	if bob12v != 0.0:
		px.y += bob12v
		px.x += dir.x * 0.25 * bob12v   # stop: the hull pitches forward as it dips; start: it sits back (y stays <= 1 px)
	if fk > 0.0:
		var side := 1.0 if seed > 0.5 else -1.0
		px += Vector2(-dir.y, dir.x) * side * fk * 1.5 - dir * fk * 0.8
	out_px = px


## Records the drawn ground screen position (px) of id this frame (the corpse spot on death).
## PATH7-2 CR 6994 (13.9c-16a): the drawn 8-way facing row with hysteresis, so a facing hovering on a 22.5 deg boundary
## does not flip the sprite back and forth. Display only. Idempotent for the same face in the same frame.
func row_h(id: int, face: float) -> int:
	var s = vs.get(id)
	var r := posmod(int(round(face * (4.0 / PI))), 8)
	if s == null:
		return r
	var cur := int(s[S_ROW]) - 1
	if cur < 0 or absf(wrapf(face - float(cur) * (PI / 4.0), -PI, PI)) >= PI / 8.0 + ROW_HYS:
		cur = r
	s[S_ROW] = float(cur + 1)
	vs[id] = s
	return cur


func mark_screen(id: int, sp: Vector2) -> void:
	var s = vs.get(id)
	if s != null:
		s[S_SX] = sp.x
		s[S_SY] = sp.y


func row(id: int) -> int:
	var s = vs.get(id)
	return 0 if s == null else posmod(int(round(float(s[S_FACE]) / FACING_STEP)), 8)


func speed(id: int) -> float:
	var s = vs.get(id)
	return 0.0 if s == null else float(s[S_SPD])


func turn_rate(id: int) -> float:
	var s = vs.get(id)
	return 0.0 if s == null else float(s[S_TURN])


func track_phase(id: int) -> float:
	var s = vs.get(id)
	return 0.0 if s == null else float(s[S_DIST])


func recoil(id: int) -> float:
	var s = vs.get(id)
	return 0.0 if s == null else float(s[S_KICK]) / KICK_T


func flinch(id: int) -> float:
	var s = vs.get(id)
	return 0.0 if s == null else float(s[S_FLINCH]) / FLINCH_T


func lean(id: int) -> float:
	# G7.1 ANIM71 E4-2.1: signed lateral lean px from turn rate (0 when halted / non-infantry)
	var s = vs.get(id)
	if s == null or int(s[S_CLS]) != CLS_INF:
		return 0.0
	var tr := float(s[S_TURN])
	if absf(tr) <= 0.15 or float(s[S_MV]) < 0.5:
		return 0.0
	return clampf(tr / LEAN_TURN, -1.2, 1.2) * LEAN_PX


func firing_for(id: int) -> float:
	var s = vs.get(id)
	return 0.0 if s == null else float(s[S_FIRE])


## G7.1 ANIM71 E4-2.1: lead-adjusted aim angle (tile space) toward last shot target, or NAN if none.
func _aim_lead_angle(s: PackedFloat32Array, pos: Vector2, t: float) -> float:
	if float(s[S_AIM]) < 0.0 or t - float(s[S_AIMT]) > AIM_HOLD:
		return NAN
	var ts = vs.get(int(s[S_AIM]))
	if ts == null or t - float(ts[S_T]) > 0.5:
		return NAN
	var lead := Vector2(float(ts[S_PX]), float(ts[S_PY])) + Vector2(float(ts[S_VX]), float(ts[S_VY])) * AIM_LEAD
	var d := lead - pos
	if d.length_squared() < 0.01:
		return NAN
	return atan2(d.y, d.x)


## G6.1 (ANIMC61): turret facing row of id drawn at screen point sp: toward the screen position of its last shot
## target (within AIM_HOLD s, target drawn recently), else `fallback` (the hull row).
## G7.1 ANIM71 E4-2.1: leads the target by AIM_LEAD * its smoothed tile velocity (screen-projected).
func aim_row(id: int, sp: Vector2, fallback: int) -> int:
	var s = vs.get(id)
	if s == null or float(s[S_AIM]) < 0.0 or _now - float(s[S_AIMT]) > AIM_HOLD:
		return fallback
	var ts = vs.get(int(s[S_AIM]))
	if ts == null or _now - float(ts[S_T]) > 0.5:
		return fallback
	var d := Vector2(float(ts[S_SX]), float(ts[S_SY])) - sp
	# lead: tile velocity -> iso screen offset
	var lv := Vector2(float(ts[S_VX]), float(ts[S_VY])) * AIM_LEAD
	d += Vector2((lv.x - lv.y) * 32.0, (lv.x + lv.y) * 16.0)
	if d.length_squared() < 4.0:
		return fallback
	# screen (x, y) -> tile direction: x - y = sx / 32, x + y = sy / 16
	var tx := (d.x / 32.0 + d.y / 16.0) * 0.5
	var ty := (d.y / 16.0 - d.x / 32.0) * 0.5
	return posmod(int(round(atan2(ty, tx) / FACING_STEP)), 8)


## View event: shooter recoils, target flinches (only ids we have drawn recently).
func on_shot(shooter: int, target: int) -> void:
	var a = vs.get(shooter)
	if a != null:
		a[S_KICK] = KICK_T
		if target >= 0:
			a[S_AIM] = float(target)
			a[S_AIMT] = _now
	var b = vs.get(target)
	if b != null:
		b[S_FLINCH] = FLINCH_T


## Unit died: a corpse plays die_0..die_2 at its last drawn spot, lingers, then fades (capped, oldest first).
## art = its batch_art cache entry (page / origin / frame size / anim61 columns); null = no corpse.
func kill(id: int, art, t: float) -> void:
	var s = vs.get(id)
	if s != null and art is Array:
		corpses.append([id, art, Vector2(s[S_SX], s[S_SY]), posmod(int(round(float(s[S_FACE]) / FACING_STEP)), 8), t])
		# G7: over the cap the oldest bodies start their fade-out (no pop); past the hard cap they go at once
		var over := corpses.size() - CORPSE_SOFT
		for k in maxi(0, over):
			corpses[k][4] = minf(float(corpses[k][4]), t - (CORPSE_LIFE - FADE))
		while corpses.size() > CORPSE_HARD:
			corpses.pop_front()
	vs.erase(id)


## G7.1 ANIM71 E4-2.6: Machine death — record a short wreck break-up cue at the last drawn spot (presentation only).
## kind = DK_*; does not allocate art / does not touch sim or FX layers.
func kill_machine(id: int, t: float, kind: int = DK_CELL) -> void:
	if kind == DK_NONE:
		forget(id)
		return
	var s = vs.get(id)
	var sp := Vector2.ZERO
	var seed := seed_of(id)
	if s != null:
		sp = Vector2(float(s[S_SX]), float(s[S_SY]))
		seed = float(s[S_SEED])
	breaks.append([sp, t, kind, seed])
	while breaks.size() > 64:
		breaks.pop_front()
	vs.erase(id)


## G7.1 ANIM71 E4-2.6: screen offset for a wreck break-up of the given age / kind (deterministic from seed).
static func break_offset(age: float, kind: int, seed: float) -> Vector2:
	var u := clampf(age / BREAK_LIFE, 0.0, 1.0)
	var ease := u * u * (3.0 - 2.0 * u)
	match kind:
		DK_WALKER:
			# topple: lean sideways then slam down
			var side := 1.0 if seed > 0.5 else -1.0
			return Vector2(side * 10.0 * ease, 4.0 * ease * ease)
		DK_BRUTE:
			# heavy collapse: drop + short lateral settle
			return Vector2((seed - 0.5) * 4.0 * ease, 8.0 * ease)
		DK_SMALL:
			# scatter kick outward then settle
			var a := seed * TAU
			return Vector2(cos(a), sin(a) * 0.5) * 6.0 * sin(PI * u)
		DK_CELL:
			# power-cell kick outward then settle
			var a2 := seed * TAU
			var kick := sin(PI * minf(u * 1.4, 1.0))
			return Vector2(cos(a2), sin(a2) * 0.55) * 7.5 * kick + Vector2(0.0, 3.0 * ease)
	return Vector2.ZERO


## G7.1 ANIM71 E4-2.6: offset for a wreck drawn near a recent machine death cue (or ZERO).
func break_at(sp: Vector2, t: float) -> Vector2:
	var best := Vector2.ZERO
	var best_d := BREAK_RAD * BREAK_RAD
	var found := false
	for b in breaks:
		var age := t - float(b[1])
		if age < 0.0 or age > BREAK_LIFE:
			continue
		var d: Vector2 = (b[0] as Vector2) - sp
		var d2 := d.length_squared()
		if d2 <= best_d:
			best_d = d2
			best = break_offset(age, int(b[2]), float(b[3]))
			found = true
	return best if found else Vector2.ZERO


func forget(id: int) -> void:
	vs.erase(id)


## Drops corpses past their life. Returns nothing; call once per frame.
func prune(t: float) -> void:
	if gore_hand and not corpses.is_empty():   # G7.1 DAMAGE71 CR 1897
		var any := false
		for cp in corpses:
			if t - float(cp[4]) > GORE_SETTLE + (float((cp[5] as Array)[2]) if cp.size() > 5 else 0.0):
				any = true
				break
		if any:
			corpses = corpses.filter(func(cp): return t - float(cp[4]) <= GORE_SETTLE + (float((cp[5] as Array)[2]) if cp.size() > 5 else 0.0))
	while not corpses.is_empty() and t - float(corpses[0][4]) > CORPSE_LIFE:
		corpses.pop_front()
	if not corpses.is_empty() and t - float(corpses[corpses.size() - 1][4]) > CORPSE_LIFE:
		corpses = corpses.filter(func(cp): return t - float(cp[4]) <= CORPSE_LIFE)
	# G7.1 ANIM71 E4-2.6: drop stale machine break-up cues
	if not breaks.is_empty():
		if t - float(breaks[0][1]) > BREAK_LIFE:
			breaks = breaks.filter(func(b): return t - float(b[1]) <= BREAK_LIFE)
	# stale visual state (units scrolled off screen / hidden): drop entries not stepped for 5 s, every 5 s
	if t - _gc_t > 5.0 or t < _gc_t:
		_gc_t = t
		var old: Array = []
		for id in vs:
			if t - float(vs[id][S_T]) > 5.0:
				old.append(id)
		for id in old:
			vs.erase(id)


var _gc_t := 0.0


## Corpse frame index into die_0..2 (2 once it has fallen) and its alpha.
static func corpse_frame(age: float) -> int:
	return clampi(int(age / DIE_STEP), 0, 2)


static func corpse_alpha(age: float) -> float:
	return clampf((CORPSE_LIFE - age) / FADE, 0.0, 1.0)


## Infantry set column for a posture. cols = batch_art anim61 columns {walk[6], run[6], crouch, prone, crawl[2],
## fire_s, fire_c, fire_p, reload[2], throw[2], die[3], wounded, idle[2]}; -1 when the def has no set.
static func inf_col(cols: Dictionary, posture: int, t: float, seed: float, fire_t: float = 0.0, fat: float = 0.0) -> int:
	if cols.is_empty():
		return -1
	if posture & P_WOUNDED:
		return int(cols.wounded)
	var down := (posture & P_PINNED) != 0
	var low := (posture & P_SUPPRESSED) != 0
	if posture & P_FIRING:
		if posture & P_THROW:
			return int(cols.throw[int(t * 3.0 + seed * 2.0) % 2])
		# cosmetic reload: about 0.8 s in every 5 s of continuous fire (standing / crouched only)
		if not down and fposmod(fire_t + seed * 5.0, 5.0) > 4.2:
			return int(cols.reload[int(t * 3.0) % 2])
		return int(cols.fire_p) if down else (int(cols.fire_c) if low else int(cols.fire_s))
	if posture & P_MOVING:
		if down:
			return int(cols.crawl[int(t * 3.0 + seed * 2.0) % 2])
		if posture & (P_RUN | P_BROKEN):
			return int(cols.run[int(t * 14.0 + seed * 6.0) % 6])
		if cols.has("swalk"):   # EXO7-3 CR 6346: CN suits, 12 in-betweens, cycle matched to ground speed
			return int(cols.swalk[int(t * float(cols.get("swalk_hz", 2.5)) * 12.0 + seed * 12.0) % 12])
		return int(cols.walk[int(t * 10.0 + seed * 6.0) % 6])
	if down:
		return int(cols.prone)
	if low:
		return int(cols.crouch)
	# idle breathing: slower when rested, faster when fatigued (REAL61 Fatigue.level 0..1)
	return int(cols.idle[int(t * (0.9 + fat * 1.6) + seed * 2.0) % 2])



# ================================================================ G7 (LOOK7) poses
## G7 pose columns (batch_art inf_cols flat "g7_*" keys: cwalk[4], duck[4], back[2], stumble, limp[2], knock, kdown, unc,
## aid[2], drag[2], carry[2], peek_l, peek_r, cower, drop); {} on sheets without the set (machines, old art).
## gv = the unit's snap.g7u entry (render_snap G7 keys). Returns -1 when the G6.1 selection should stand.
const HIT_SHOW := 12     # ticks a hit reaction shows (0.6 s at 20 tps)
const KD_SHOW := 30      # ticks a blast knock-down lies before getting up
static func g7_col(a61: Dictionary, gv: Dictionary, posture: int, t: float, seed: float, tick: int) -> int:
	if not a61.has("g7_unc"):
		return _g7_fallback(a61, gv, posture, t, seed, tick)
	var moving := (posture & P_MOVING) != 0
	# G7 PERF7C: fast path for the common entry that carries only SQUAD7 keys (a soldier in formation: sector /
	# gait / back / stack / entry / hull / herring, no wound / care / panic / hit / throw / lean / window key).
	# Same frame as the full chain below for such an entry (every other branch reads an absent key there);
	# ~1000 formation soldiers per frame at 2k went through ~15 dictionary reads each.
	if int("sector" in gv) + int("gait" in gv) + int("back" in gv) + int("stack" in gv) + int("entry" in gv) \
			+ int("hull" in gv) + int("herring" in gv) == gv.size():
		if moving and "back" in gv and bool(gv.back):
			return int(a61.g7_back[int(t * 6.0 + seed * 2.0) % 2])
		if posture & P_FIRING:
			return int(a61.throw[0]) if posture & P_THROW else -1
		var gt := String(gv.gait) if "gait" in gv else ""
		if moving:
			if "entry" in gv and bool(gv.entry):
				return int(a61.g7_duck[int(t * 8.0 + seed * 4.0) % 4])
			match gt:
				"crouch":
					return int(a61.g7_cwalk[int(t * 7.0 + seed * 4.0) % 4])
				"duck":
					return int(a61.g7_duck[int(t * 11.0 + seed * 4.0) % 4])
				"sprint":
					return int(a61.run[int(t * 16.0 + seed * 6.0) % 6])
				"crawl":
					return int(a61.crawl[int(t * 3.0 + seed * 2.0) % 2])
				"walk":
					if a61.has("swalk"):   # EXO7-3 CR 6346
						return int(a61.swalk[int(t * float(a61.get("swalk_hz", 2.5)) * 12.0 + seed * 12.0) % 12])
					return int(a61.walk[int(t * 10.0 + seed * 6.0) % 6])
			return -1
		if "stack" in gv and bool(gv.stack):
			return int(a61.crouch)
		if gt == "crouch" or gt == "duck":
			return int(a61.crouch)
		if gt == "crawl":
			return int(a61.prone)
		return -1
	var ph := int(t * 8.0 + seed * 4.0)
	if bool(gv.get("unc", false)):
		return int(a61.g7_unc)
	var cared := String(gv.get("cared", ""))
	if cared == "drag" or cared == "carry":
		return int(a61.g7_unc)   # the casualty lies limp while dragged / carried (drawn at its sim position)
	if tick - int(gv.get("kd", -100000)) < KD_SHOW:
		return int(a61.g7_kdown)
	var care := String(gv.get("care", ""))
	match care:
		"aid", "medic":
			return int(a61.g7_aid[int(t * (2.0 if care == "aid" else 3.0) + seed * 2.0) % 2])
		"drag":
			return int(a61.g7_drag[ph % 2]) if moving else int(a61.g7_drag[0])
		"carry":
			return int(a61.g7_carry[ph % 2]) if moving else int(a61.g7_carry[0])
	var hz := int(gv.get("hz", 0))
	if hz != 0 and tick - int(gv.get("ht", -100000)) < HIT_SHOW:
		if hz & (16 | 32):
			return int(a61.g7_stumble)
		if hz & (1 | 2):
			return int(a61.g7_knock)
		return int(a61.g7_stumble)
	match String(gv.get("panic", "")):
		"cower":
			return int(a61.g7_cower)
		"drop":
			return int(a61.g7_drop)
		"freeze":
			return int(a61.idle[0])
		"flee":
			return int(a61.run[int(t * 14.0 + seed * 6.0) % 6]) if moving else int(a61.g7_cower)
	var wz := int(gv.get("wz", 0))
	if moving and (wz & (16 | 32)) == (16 | 32):
		return int(a61.crawl[int(t * 2.0 + seed * 2.0) % 2])   # both legs hit: crawling only
	if bool(gv.get("back", false)) and moving:
		return int(a61.g7_back[int(t * 6.0 + seed * 2.0) % 2])
	var s7 := int(gv.get("s7", 0))   # G7 SENTART7 CR 4400: Sentinel reload / sidearm (render_snap g7u s7 bits)
	if s7 & 1 and not moving:
		return int(a61.reload[int(t * 1.6 + seed) % 2])   # mag out / mag in (short; owner: "dont do too much")
	if s7 & 2 and posture & P_FIRING and a61.has("g7_sa_fire"):
		return int(a61.g7_sa_fire) if int(t * 8.0 + seed * 4.0) % 3 == 0 else int(a61.g7_sa_aim)
	if posture & P_FIRING:
		var ln := int(gv.get("lean", 0))
		if ln != 0:
			return int(a61.g7_peek_l) if ln < 0 else int(a61.g7_peek_r)
		if bool(gv.get("window", false)):
			return int(a61.fire_s)
		if posture & P_THROW or tick - int(gv.get("throw", -100000)) < 16:
			return int(a61.throw[0 if tick - int(gv.get("throw", tick)) < 8 else 1])
		if a61.has("g7_aim") and int(t * 6.0 + seed * 3.0) % 3 != 0:
			return int(a61.g7_aim)   # G7 SENTART7 CR 4400: aimed fire (13.9c-13), not a constant muzzle flash (Sentinel sheets only)
		return -1
	if tick - int(gv.get("throw", -100000)) < 16:
		return int(a61.throw[0 if tick - int(gv.get("throw", tick)) < 8 else 1])
	if moving:
		if wz & (16 | 32):
			return int(a61.g7_limp[int(t * 4.0 + seed * 2.0) % 2])
		if bool(gv.get("entry", false)):
			return int(a61.g7_duck[ph % 4])
		match String(gv.get("gait", "")):
			"crouch":
				return int(a61.g7_cwalk[int(t * 7.0 + seed * 4.0) % 4])
			"duck":
				return int(a61.g7_duck[int(t * 11.0 + seed * 4.0) % 4])
			"sprint":
				return int(a61.run[int(t * 16.0 + seed * 6.0) % 6])
			"crawl":
				return int(a61.crawl[int(t * 3.0 + seed * 2.0) % 2])
			"walk":
				if a61.has("swalk"):   # EXO7-3 CR 6346
					return int(a61.swalk[int(t * float(a61.get("swalk_hz", 2.5)) * 12.0 + seed * 12.0) % 12])
				return int(a61.walk[int(t * 10.0 + seed * 6.0) % 6])
		return -1
	if bool(gv.get("stack", false)):
		return int(a61.crouch)
	if String(gv.get("gait", "")) == "crouch" or String(gv.get("gait", "")) == "duck":
		return int(a61.crouch)
	if String(gv.get("gait", "")) == "crawl":
		return int(a61.prone)
	return -1


## G7 PERF7D (orch.ruling CR 2047): g7_col for a unit whose only G7 display state is its SQUAD7 fields, read from the
## snapshot arrays (snap.sq7f bits b = RenderSnap.SQ7_*) instead of a g7u dict: the same frame g7_col returns for the
## entry RenderSnap.sq7_merge(null, b, ..) builds (the PERF7C squad-only fast path; _g7_fallback reads only keys such an
## entry lacks, so it returns -1 there). No allocation per soldier.
const _SQ_SECTOR := 2   # = RenderSnap.SQ7_* (motion.gd does not preload the sim script)
const _SQ_BACK := 4
const _SQ_STACK := 8
const _SQ_ENTRY := 16
const _SQ_HULL := 32
static func g7_col_sq(a61: Dictionary, b: int, posture: int, t: float, seed: float) -> int:
	if not a61.has("g7_unc"):
		return -1
	var moving := (posture & P_MOVING) != 0
	if moving and b & _SQ_BACK:
		return int(a61.g7_back[int(t * 6.0 + seed * 2.0) % 2])
	if posture & P_FIRING:
		return int(a61.throw[0]) if posture & P_THROW else -1
	var gi := (b >> 6) & 3   # 1 crouch, 2 duck, 3 sprint (RenderSnap.GAITS), 0 no gait key
	if moving:
		if b & _SQ_ENTRY:
			return int(a61.g7_duck[int(t * 8.0 + seed * 4.0) % 4])
		match gi:
			1:
				return int(a61.g7_cwalk[int(t * 7.0 + seed * 4.0) % 4])
			2:
				return int(a61.g7_duck[int(t * 11.0 + seed * 4.0) % 4])
			3:
				return int(a61.run[int(t * 16.0 + seed * 6.0) % 6])
		return -1
	if b & _SQ_STACK:
		return int(a61.crouch)
	if gi == 1 or gi == 2:
		return int(a61.crouch)
	return -1


## G7 PERF7D: g7_facing for the same squad-only state (bits b, sector / hull in degrees from snap.sq7a / sq7h).
static func g7_facing_sq(b: int, sector_deg: float, hull_deg: float, sim_facing: float, moving: bool) -> float:
	if b & _SQ_HULL and not moving:
		return deg_to_rad(hull_deg)
	if b & _SQ_SECTOR and (not moving or b & _SQ_BACK):
		return deg_to_rad(sector_deg)
	return sim_facing


## Sheets with the G6.1 set but no G7 columns: map the G7 states onto the nearest G6.1 frames.
static func _g7_fallback(a61: Dictionary, gv: Dictionary, posture: int, t: float, seed: float, tick: int) -> int:
	if a61.is_empty():
		return -1
	var cared := String(gv.get("cared", ""))
	if bool(gv.get("unc", false)) or cared == "drag" or cared == "carry" or tick - int(gv.get("kd", -100000)) < KD_SHOW:
		return int(a61.die[2])
	if String(gv.get("care", "")) != "" or String(gv.get("panic", "")) == "cower":
		return int(a61.crouch)
	if (posture & P_MOVING) and (int(gv.get("wz", 0)) & 48) == 48:
		return int(a61.crawl[int(t * 2.0 + seed * 2.0) % 2])
	return -1


## Drawn facing for a G7 state: halted soldiers watch their sector, backing-off soldiers face the enemy (sector),
## halted vehicles angle into the herringbone (travel facing + herring).
static func g7_facing(gv: Dictionary, sim_facing: float, moving: bool) -> float:
	if gv.has("hull") and not moving:
		return float(gv.hull)   # SQUAD7 e.f7_hb: absolute hull heading at a halt (herringbone / coil)
	if gv.has("herring") and not moving:
		return sim_facing + float(gv.herring)
	if gv.has("sector") and (not moving or bool(gv.get("back", false))):
		return float(gv.sector)
	return sim_facing


# ---------------------------------------------------------------- G7 (WALL7, 13.9c-4 / WALL7-2, 13.9c-23): soldiers on the wall-walk
## Feet height (px above the piece's ground point) of the wall-walk deck per wall-walk def: the WALL7-2 g7_fac_wall /
## g7_fac_tower sheets put the deck of the wall AND the tower bastion at DECK_Z 3.66 m x 9.8 px/m = 36 px (one level
## all round the ring, manifest "deck_px"). Other wall-walk defs: WALL_TOP_DEF.
const WALL_TOP_PX := {"cn_blast_wall": 36.0, "cn_tower": 36.0}
const WALL_TOP_DEF := 36.0
const WALL_DEPTH_PAD := 33   # sort a wall-walker after its own piece and the next piece along the run (+32 px)
const WALL_FIRE_STEP := 0.1   # tiles: feet stand this far OUTSIDE the wall axis: 0.4 m, at the firing step right behind the
                             # outer parapet (its inner face is 1.05 m out), so they fire over it and duck behind it
const TOWER_SHAFT := Vector2(-0.125, -0.125)   # tower shaft centre (tiles from the cell centre; g7_fac7f sc -0.5 m)
const TOWER_CLEAR := 0.4     # tiles: feet keep this far (max-norm) from the shaft centre
const TOWER_DECK := 0.48     # tiles: feet stay this close to the tower centre (bastion deck 2.4 m - parapet)
const WALL_DUCK := 3.2       # s: one rise-fire / duck cycle of a soldier firing from the wall
const WALL_UP := 2.0         # s of the cycle up at the parapet (aim + fire); the rest crouched behind it


## True for a def the sim makes walkable (same content rule as WallWalk7.ring_cells).
static func wall_walk_def(def_id: String) -> bool:
	var d: Dictionary = Content.building(def_id)
	var ww = d.get("wall_walk")
	if ww == null:
		ww = d.get("cn_part", "") == "wall" or d.get("cn_part", "") == "tower"
	return bool(ww)


## Outer quadrant q of a ring piece centred at p (bit 0: the outside lies toward +x, bit 1: toward +y), from the
## nearest facility compound centre in `centres` (Vector2 tiles). No centre: 3 (outside to +x +y).
static func wall_quadrant(p: Vector2, centres: Array) -> int:
	if centres.is_empty():
		return 3
	var best: Vector2 = centres[0]
	for c in centres:
		if (c as Vector2).distance_squared_to(p) < best.distance_squared_to(p):
			best = c
	return (1 if p.x >= best.x else 0) | (2 if p.y >= best.y else 0)


## Wall-walk cells from the snapshot statics: Vector2i cell -> [centre x, centre y, lift px, run bits (1 E-W, 2 N-S),
## outer quadrant q, tower]. centres = facility compound centres (for q; [] = q 3).
static func wall_walk_cells(statics: Dictionary, centres: Array = []) -> Dictionary:
	var pieces := {}
	for id in statics:
		var e: Dictionary = statics[id]
		if String(e.get("kind", "building")) != "building" or not wall_walk_def(String(e.get("def", ""))):
			continue
		var p: Vector2 = e.pos
		var sz := int(Content.building(String(e.def)).get("size", 2))
		var o := Vector2i(floori(p.x - sz * 0.5 + 0.01), floori(p.y - sz * 0.5 + 0.01))
		pieces[o] = [p, float(WALL_TOP_PX.get(String(e.def), WALL_TOP_DEF)), sz, String(e.def) == "cn_blast_wall"]
	var out := {}
	for o in pieces:
		var pc: Array = pieces[o]
		var sz: int = pc[2]
		var run := 0
		if bool(pc[3]):   # a rampart: feet on its deck line (towers: anywhere on the bastion deck clear of the shaft)
			if pieces.has(o + Vector2i(sz, 0)) or pieces.has(o - Vector2i(sz, 0)):
				run |= 1
			if pieces.has(o + Vector2i(0, sz)) or pieces.has(o - Vector2i(0, sz)):
				run |= 2
		var c: Vector2 = pc[0]
		var v := [c.x, c.y, float(pc[1]), run, wall_quadrant(c, centres), not bool(pc[3])]
		for dy in sz:
			for dx in sz:
				out[o + Vector2i(dx, dy)] = v
	return out


## Screen offset (px) that puts a soldier at tile pos `p` on the wall-walk deck of piece `ww` (a wall_walk_cells
## value): on a rampart the feet snap onto the firing step WALL_FIRE_STEP outside the axis (right behind the outer parapet); on a
## tower they stay on the bastion deck clear of the shaft; then lifted by the deck height.
static func wall_top_offset(ww: Array, p: Vector2) -> Vector2:
	var q := p
	var cx: float = ww[0]
	var cy: float = ww[1]
	var run: int = ww[3]
	var qd := int(ww[4]) if ww.size() > 4 else 3
	var ix := WALL_FIRE_STEP * (1.0 if qd & 1 else -1.0)   # toward the outside (the parapet)
	var iy := WALL_FIRE_STEP * (1.0 if qd & 2 else -1.0)
	if run == 1:
		q.y = cy + iy
	elif run == 2:
		q.x = cx + ix
	elif run == 3:
		if absf(p.x - cx) < absf(p.y - cy):
			q.x = cx + ix
		else:
			q.y = cy + iy
	elif ww.size() > 5 and bool(ww[5]):
		var d := p - Vector2(cx, cy)
		d = Vector2(clampf(d.x, -TOWER_DECK, TOWER_DECK), clampf(d.y, -TOWER_DECK, TOWER_DECK))
		var s := d - TOWER_SHAFT
		if absf(s.x) < TOWER_CLEAR and absf(s.y) < TOWER_CLEAR:   # inside the shaft: step out onto the open deck (+x / +y)
			if s.x >= s.y:
				s.x = TOWER_CLEAR
			else:
				s.y = TOWER_CLEAR
			d = s + TOWER_SHAFT
		q = Vector2(cx, cy) + d
	var dd := q - p
	return Vector2((dd.x - dd.y) * 32.0, (dd.x + dd.y) * 16.0 - float(ww[2]))


## Motion-layer display offset (tiles) of a soldier on wall piece `ww`: only its component along the run survives (a
## soldier spreads out along the walk but never drifts off the firing step into the parapet or over the inner edge);
## junction blocks and tower decks take none.
static func wall_motion_off(ww: Array, mo: Vector2) -> Vector2:
	match int(ww[3]):
		1:
			return Vector2(mo.x, 0.0)
		2:
			return Vector2(0.0, mo.y)
	return Vector2.ZERO


## Sort depth (screen y, px) of a soldier on wall piece `ww`: after its own piece and the next one along the run.
static func wall_top_depth(ww: Array) -> int:
	return int((float(ww[0]) + float(ww[1])) * 16.0) + WALL_DEPTH_PAD


## Sort depth of the piece's camera-side parapet / rail strip (the "front" sheet): just after the soldiers on it.
static func wall_front_depth(ww: Array) -> int:
	return wall_top_depth(ww) + 1


## Pose column for a soldier standing on the wall-walk (13.9c-23: "crouch behind it to reload, when suppressed, and
## between shots, and rise to fire through / over it"), or -1 = keep the column already chosen. a61 = the sheet's
## anim61 columns, s7 = Sentinel display bits (1 reloading, 2 sidearm), posture = P_* bits, fi = the chosen column.
## Moving soldiers and the wounded keep their frame; reloading / pinned / suppressed (not firing) -> crouched behind
## the parapet (never prone: the head stays over the parapet line so the soldier stays visible and clickable); firing
## -> up at the parapet for WALL_UP s of every WALL_DUCK s cycle (phase per soldier), crouched the rest; pinned while
## firing -> crouched fire, not prone fire.
static func wall_col(a61: Dictionary, s7: int, posture: int, t: float, seed: float, fi: int) -> int:
	if a61.is_empty() or not a61.has("crouch"):
		return -1
	if posture & (P_MOVING | P_WOUNDED):
		return -1
	var crouch := int(a61.crouch)
	if s7 & 1:
		return crouch
	if posture & P_FIRING:
		if fposmod(t + seed * 7.3, WALL_DUCK) >= WALL_UP:
			return crouch
		if posture & P_PINNED and a61.has("fire_c"):
			return int(a61.fire_c)
		if a61.has("fire_p") and fi == int(a61.fire_p):
			return int(a61.fire_c) if a61.has("fire_c") else crouch
		return -1
	if posture & (P_PINNED | P_SUPPRESSED):
		return crouch
	if a61.has("prone") and fi == int(a61.prone):
		return crouch
	return -1
