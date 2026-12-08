extends RefCounted
## G12 ART-02: design models for the 28 faction variants of the owner's approved design catalog (18 Machine AI,
## 10 Modern Human). The catalog gives each entry a role and a type; every shape here is our own, worked up from
## real hardware, and none copies a catalog picture. Metre-scale models on the project kit (tools/art/g12_lib.gd);
## +f is the nose. Design proposals for the owner's review: nothing here is wired into the game.
const MZ12 = preload("res://tools/art/muzzle12.gd")
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")

const MH := Color8(64, 68, 80)        # Machine hull: blue-black gunmetal
const MD := Color8(38, 40, 48)
const MP := Color8(104, 108, 120)     # Machine light plate
const EYE := Color8(255, 96, 60)      # Machine sensor glow
const HH := Color8(100, 108, 98)      # Human hull: grey-green
const HD := Color8(72, 78, 76)
const HP := Color8(156, 158, 144)
const DARK := Color8(40, 42, 44)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const OCHRE := Color8(168, 138, 70)
const WOOD := Color8(132, 104, 70)
const PALE := Color8(176, 176, 160)
const WHITE := Color8(226, 226, 216)
const RED := Color8(196, 52, 48)
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const LENS := Color8(120, 214, 176)
const CYAN := Color8(120, 220, 255)
const GLASS := Color8(70, 120, 140)
const TEAMG := Color8(152, 152, 152)
const ALT := 3.2
const SMOKE := Color(0.66, 0.65, 0.6, 0.72)
const PLUME := Color(1.0, 0.72, 0.3, 0.62)

# ------------------------------------------------------------------ ANIM12 poses (G12 slice 12)
## The pose the next model is drawn in. tools/art/g12_catalog.gd sets it around each ANIM12 frame and clears it.
## Empty = the approved rest pose: every model then draws exactly what it drew before (the idle frame).
##   set: idle / move / fire / reload / turn_l / turn_r   t: 0..1 through the set   n: frames in the set
##   amp: scale on every movement (the generator lowers it if a frame would leave its cell)
static var A := {}


static func _rest() -> bool:
	return A.is_empty()


static func _on(s: String) -> bool:
	return String(A.get("set", "")) == s


static func _tt() -> float:
	return float(A.get("t", 0.0))


static func _amp() -> float:
	return float(A.get("amp", 1.0))


## Size of flashes, smoke and plumes (the generator shrinks these first if a frame would leave its cell).
static func _fx() -> float:
	return float(A.get("fx", 1.0))


## Sine through the set (ph = phase in cycles, cyc = cycles per set), scaled by amp; 0 at rest.
static func _wv(ph := 0.0, cyc := 1.0) -> float:
	return 0.0 if A.is_empty() else sin(TAU * (_tt() * cyc + ph)) * _amp()


## sin wave only in set s.
static func _wvs(s: String, ph := 0.0, cyc := 1.0) -> float:
	return _wv(ph, cyc) if _on(s) else 0.0


## Gun recoil through the fire set: full travel at the shot, then the run-out back to battery. 0 elsewhere.
static func _kick() -> float:
	# MOTION12: the barrel is at full travel at the shot, still well back while the mount takes the load, run out
	# nearly to battery on the return and home when settled (a recoil buffer does not overshoot).
	return _keys([[0.0, 1.0], [0.25, 0.7], [0.5, 0.15], [0.75, 0.0], [1.0, 0.0]], _tt()) * _amp() if _on("fire") else 0.0


## Hull rock through the fire set: thrown back by the shot, past level on the rebound, settling.
static func _rock() -> float:
	if not _on("fire"):
		return 0.0
	# MOTION12: the shot, the mount at its furthest, the return past level, settled.
	return _keys([[0.0, 0.6], [0.25, 1.0], [0.5, -0.35], [0.75, 0.04], [1.0, 0.0]], _tt()) * _amp()


static func _stage() -> int:
	return clampi(int(round(_tt() * float(A.get("n", 2)))), 0, int(A.get("n", 2)) - 1)


## Reload: how far a lid, hatch or door stands open (0 shut .. 1 open), and how far the new round, magazine or
## missile has travelled (0 .. 1). Two frames: open with the round coming, then home with the lid closing.
## Three: open, round half way, home and closing.
static func _lid() -> float:
	if not _on("reload"):
		return 0.0
	return ([1.0, 0.4] if int(A.get("n", 2)) == 2 else [1.0, 0.65, 0.25])[_stage()] * _amp()


static func _load() -> float:
	if not _on("reload"):
		return 1.0
	return ([0.2, 1.0] if int(A.get("n", 2)) == 2 else [0.0, 0.55, 1.0])[_stage()]


## Spin of a rotor, fan or wheel through the set: one blade (or lug) spacing `sp` (rad) per two frames, so
## neighbouring frames are as far apart as the blades allow and the loop closes. 0 at rest.
static func _spin(sp: float, rate := 1.0) -> float:
	if A.is_empty() or _on("fire"):   # MOTION12: the spin layer turns the rotors; the shot settles back onto idle
		return 0.0
	return _tt() * float(A.get("n", 2)) * 0.5 * sp * rate


## Child pose of T turned about `pivot` and moved by d (local metres). T itself when nothing moves, so the rest
## pose draws bit-for-bit as before.
static func _pv(T: Dictionary, pivot: Vector3, d := Vector3.ZERO, yaw := 0.0, pitch := 0.0, roll := 0.0) -> Dictionary:
	if d == Vector3.ZERO and yaw == 0.0 and pitch == 0.0 and roll == 0.0:
		return T
	var R := {"yaw": yaw, "pitch": pitch, "roll": roll, "pos": Vector3.ZERO}
	return M.sub(T, pivot + d - M._rot(R, pivot), yaw, pitch, roll)


## Where a point of a moved child pose Tc (made by _pv from T) lands, in T's own frame.
static func _at(Tc: Dictionary, T: Dictionary, p: Vector3) -> Vector3:
	return p if is_same(Tc, T) else M._rot(Tc, p)


## Pose that carries the rest segment a0-b0 onto a1-b1 (same length; turned in the side plane): for the plates,
## boxes and drives fixed to a limb.
static func _seg(T: Dictionary, a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3) -> Dictionary:
	var u := b0 - a0
	var v := b1 - a1
	return _pv(T, a0, a1 - a0, 0.0, wrapf(atan2(v.z, v.x) - atan2(u.z, u.x), -PI, PI))


## Two-bone leg: the knee for a hip at h1 and a foot at f1, with the bone lengths and bend side of the rest leg
## (h0, k0, f0). Returns [knee, foot]; the foot is pulled in if the leg cannot reach.
static func _leg(h0: Vector3, k0: Vector3, f0: Vector3, h1: Vector3, f1: Vector3) -> Array:
	if h1 == h0 and f1 == f0:
		return [k0, f0]
	var l1 := h0.distance_to(k0)
	var l2 := k0.distance_to(f0)
	var u0 := (f0 - h0).normalized()
	var bend := (k0 - h0) - u0 * (k0 - h0).dot(u0)
	var d := f1 - h1
	var ln := clampf(d.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.005)
	var u := d.normalized()
	var f := h1 + u * ln
	var a := (l1 * l1 - l2 * l2 + ln * ln) / (2.0 * ln)
	var hh := sqrt(maxf(0.0, l1 * l1 - a * a))
	var b := (bend - u * bend.dot(u)).normalized()
	return [h1 + u * a + b * hh, f]


## Foot travel of one leg at gait phase ph (0..1): planted for `duty` of the cycle, sliding back under the body
## from +stride/2 to -stride/2 (so it stays put on the ground as the body passes over), then lifted and swung forward.
static func _step(ph: float, duty: float, stride: float, lift: float) -> Vector3:
	var p := fposmod(ph, 1.0)
	if p < duty:
		return Vector3(stride * (0.5 - p / duty), 0, 0)
	var q := (p - duty) / (1.0 - duty)
	return Vector3(stride * (-0.5 + q), 0, lift * sin(PI * q))


## Foot offset of a leg with gait phase ph in the move set (zero elsewhere: feet stay where they stand).
static func _gait(ph: float, duty: float, stride: float, lift: float) -> Vector3:
	return _step(_tt() + ph, duty, stride * _amp(), lift * _amp()) if _on("move") else Vector3.ZERO


# ------------------------------------------------------------------ MOTION12 (docs/g12/MOTION12_CONTRACT.md)
## Gait log: every _gait12 call in a move frame appends [ph, duty, stride, lift, foot offset] (model metres), so the
## generator writes anim61.motion12.gait from the same function that posed the legs.
static var GLOG: Array = []
## Yaw (rad) one turnstep12 cycle carries the body round on the spot.
const TURN12 := 0.4


## Foot offset (model metres) of the leg whose rest foot is `foot`, at gait phase ph. Move: _step along the line of
## travel; a planted foot runs back in the body frame at exactly body speed (stride / duty a cycle), so it stays put
## on the ground. turnstep_l / turnstep_r: the same step as an angle about the body centre, so the planted feet stay
## put while the body turns over them and the lifted foot is carried round. The gait ignores amp (a stride that
## shrank in one frame would slide).
static func _gait12(ph: float, duty: float, stride: float, lift: float, foot: Vector3) -> Vector3:
	if _on("move"):
		var o := _step(_tt() + ph, duty, stride, lift)
		GLOG.append([ph, duty, stride, lift, o])
		return o
	if _on("turnstep_l") or _on("turnstep_r"):
		var q := _step(_tt() + ph, duty, TURN12, lift)
		var a := q.x * (1.0 if _on("turnstep_l") else -1.0)
		var r := Vector3(foot.x * cos(a) - foot.y * sin(a), foot.x * sin(a) + foot.y * cos(a), foot.z)
		return r - foot + Vector3(0, 0, q.z)
	return Vector3.ZERO


## Spacings (lugs, marks or track links) a wheel or track advances over one move cycle of n frames: 2 on 6 frames,
## 3 on 8, so each frame is 1/3 or 3/8 of a spacing (read turning forward, under the half spacing where a pattern
## starts to look as if it ran backward) and the cycle ends where it began.
static func roll_c(n: int) -> int:
	return 3 if n == 8 else maxi(1, n / 3)


## Wheel or track travel through the move set, in the units of sp (rad of wheel turn, or metres of link run).
static func _roll12(sp: float) -> float:
	if not _on("move"):
		return 0.0
	return _tt() * sp * float(roll_c(int(A.get("n", 6))))


## Spin-layer pass (MOTION12 section 3). Outside it this returns false and the caller draws its approved still rotor.
## In it, A.spin < 0 leaves every spinning part out (the body alone); A.spin = 0..1 draws only the part, at that phase
## of one loop (360 / blades degrees), as motion-blurred blades: a faint disc, each blade a dark blade with a lit
## leading edge and a pale wedge of blur trailing it (it reads over a dark duct and over open ground). dir = sense of rotation, plane "z" = a rotor or fan turning flat, "x" = a
## propeller facing forward.
static func _sl(pt: Dictionary, T: Dictionary, c: Vector3, r: float, blades: int, dir: float, plane := "z") -> bool:
	if not A.has("spin"):
		return false
	var ph := float(A.spin)
	if ph < 0.0:
		return true
	var u := Vector3(1, 0, 0) if plane == "z" else Vector3(0, 1, 0)
	var v := Vector3(0, 1, 0) if plane == "z" else Vector3(0, 0, 1)
	var nl := Vector3(0, 0, 1) if plane == "z" else Vector3(1, 0, 0)
	var disc: Array = []
	for i in 18:
		disc.append(c + (u * cos(TAU * i / 18.0) + v * sin(TAU * i / 18.0)) * r)
	M.dpoly(pt, T, disc, Color(0.78, 0.84, 0.78, 0.12), nl)
	var sg := 1.0 if dir >= 0.0 else -1.0
	var base := sg * ph * TAU / float(blades) + 0.4
	var blur := minf(0.9, TAU / float(blades) * 0.45)
	for b in blades:
		var a0 := base + TAU * b / float(blades)
		var w: Array = [c + (u * cos(a0) + v * sin(a0)) * r * 0.12]
		for k in 5:
			var a := a0 - sg * blur * k / 4.0
			w.append(c + (u * cos(a) + v * sin(a)) * r)
		w.append(c + (u * cos(a0 - sg * blur) + v * sin(a0 - sg * blur)) * r * 0.12)
		M.dpoly(pt, T, w, Color(0.74, 0.76, 0.72, 0.2), nl)                                             # blur wedge
		var w2: Array = [c + (u * cos(a0) + v * sin(a0)) * r * 0.12]
		for k in 3:
			var a := a0 - sg * blur * 0.3 * k / 2.0
			w2.append(c + (u * cos(a) + v * sin(a)) * r)
		M.dpoly(pt, T, w2, Color(0.1, 0.11, 0.1, 0.55), nl)                                          # blade
		M.dline(pt, T, c + (u * cos(a0) + v * sin(a0)) * r * 0.12, c + (u * cos(a0) + v * sin(a0)) * r, Color(0.86, 0.88, 0.84, 0.7), nl)
	return true


## Keyframed value through a set (t 0..1), linear between [t, value] keys.
static func _keys(k: Array, t: float) -> float:
	for i in k.size() - 1:
		if t <= float(k[i + 1][0]):
			return lerpf(float(k[i][1]), float(k[i + 1][1]), (t - float(k[i][0])) / maxf(0.0001, float(k[i + 1][0]) - float(k[i][0])))
	return float(k[k.size() - 1][1])


## Muzzle flash at m along dir, size r (m), drawn in the fire set: frame one the flash (white-hot core, orange
## petals), after it the smoke ring growing and drifting off the muzzle while the glow dies.
static func _flash(pt: Dictionary, T: Dictionary, m: Vector3, dir: Vector3, r: float) -> void:
	MZ12.tip(T, m)   # art12z: the muzzle point is this barrel tip (tools/art/muzzle12.gd)
	if not _on("fire"):
		return
	r *= _fx()
	var t := _tt()
	var d := dir.normalized()
	var sd := d.cross(Vector3(0, 0, 1))
	sd = Vector3(0, 1, 0) if sd.length() < 0.1 else sd.normalized()
	var uz := sd.cross(d).normalized()
	if t < 0.2:
		for q in [sd, uz]:
			M.dpoly(pt, T, [m + q * r * 0.4, m + d * r * 1.7, m - q * r * 0.4, m - d * r * 0.1], HOT)
		for q in [sd + uz, sd - uz]:
			M.dpoly(pt, T, [m + d * r * 0.2, m + (d * 0.5 + q) * r * 0.9, m + d * r * 0.7], AMBER)
		return
	if t > 0.7:   # MOTION12: settled, the smoke gone
		return
	var c := m + d * r * (0.5 + t * 1.4) + Vector3(0, 0, r * t * 0.8)
	var rr := r * (0.45 + t * 0.9)
	var pts: Array = []
	for i in 10:
		var a := TAU * i / 10.0
		pts.append(c + (sd * cos(a) + uz * sin(a)) * rr * (1.0 if i % 2 == 0 else 0.8))
	M.dpoly(pt, T, pts, Color(SMOKE.r, SMOKE.g, SMOKE.b, SMOKE.a * (1.2 - t * 0.5)))
	if t < 0.55:
		M.dpoly(pt, T, [m + sd * r * 0.2, m + d * r * 0.5, m - sd * r * 0.2], AMBER)


## Exhaust plume of a jet or lift engine behind nozzle m (pointing along dir, radius r), length ln: a hot core in an
## orange sheath, length breathing frame to frame.
static func _plume(pt: Dictionary, T: Dictionary, m: Vector3, dir: Vector3, r: float, ln: float) -> void:
	ln *= _fx()
	var d := dir.normalized()
	var sd := d.cross(Vector3(0, 0, 1))
	sd = Vector3(0, 1, 0) if sd.length() < 0.1 else sd.normalized()
	var uz := sd.cross(d).normalized()
	for q in [sd, uz]:
		M.dpoly(pt, T, [m + q * r, m + d * ln, m - q * r], PLUME)
		M.dpoly(pt, T, [m + q * r * 0.45, m + d * ln * 0.55, m - q * r * 0.45], HOT)


## Tread marks round a plain tyre (L.wheel) turned by angle a: what shows a smooth tyre rolling. Not at rest.
## CLOSE12 (owner 2026-12-06): only on the move and turn frames (the idle loop keeps the plain approved wheel, so it
## does not blink). The six tread blocks were near black on a black tyre; they are now worn rubber, lighter than the
## tyre and a lug wide. The turn is carried by nb bold hub marks (V.hub12); the cycle turns a whole number of their
## spacings (jackal: half a turn, 2 marks; packhorse: a third, 3 marks).
const TREAD12 := Color8(122, 116, 98)
static func _wmarks(S: Array, T: Dictionary, f: float, r: float, wr: float, ww: float, a: float, nb := 2) -> void:
	if not (_on("move") or _on("turn_l") or _on("turn_r")):
		return
	var pt := M.part(S, 0)
	var s := signf(r)
	for i in 6:
		var q := a + TAU * i / 6.0
		var c := Vector3(f + cos(q) * wr * 1.01, r, wr + sin(q) * wr * 1.01)
		var tg := Vector3(-sin(q), 0.0, cos(q)) * wr * 0.14
		var hw := Vector3(0, ww * 0.5, 0)
		M.dpoly(pt, T, [c - tg - hw, c + tg - hw, c + tg + hw, c - tg + hw], TREAD12, Vector3(cos(q), 0, sin(q)))
	V.hub12(pt, T, Vector3(f, r + s * (ww * 0.5 + 0.045), wr), wr, s, a, nb)


## Ground-vehicle hull on its suspension: pitch and heave over the ground in the move set, thrown back by the
## gun and rebounding in the fire set, leaning out of a turn. pv = the pivot (centre of the hull at axle height).
static func _hull(T: Dictionary, pv: Vector3, k := 1.0) -> Dictionary:
	if A.is_empty():
		return T
	var a := _amp() * k
	match String(A.get("set", "")):
		"move":
			return _pv(T, pv, Vector3(0, 0, 0.04 * a * sin(TAU * _tt() + 1.9)), 0.0, 0.03 * a * sin(TAU * _tt() + 0.4))
		"fire":
			return _pv(T, pv, Vector3(-0.05 * _kick() * k, 0, 0), 0.0, 0.05 * k * _rock())
		"reload":
			return _pv(T, pv, Vector3(0, 0, -0.03 * a), 0.0, -0.012 * a)
		"turn_l":
			return _pv(T, pv, Vector3.ZERO, 0.0, -0.01 * a, 0.075 * a)
		"turn_r":
			return _pv(T, pv, Vector3.ZERO, 0.0, -0.01 * a, -0.075 * a)
	return T


## Steer angle of a front (f > 0) or rear wheel in a turn: front wheels into the turn, rear ones a little the
## other way (four-wheel steer, as the robotic combat vehicles do it).
## Jet engines and an air-to-air round, shared by the fighters. nz = [[nozzle point, radius], ...] (exhaust aft);
## mp = the round's nose on its launch rail or trapeze, ml = its length, side = which way the bay door opens
## (0 = straight down for a belly bay). Idle: the engines at hover / loiter power, the plume breathing. Move:
## full power, long plumes. Fire: the round pushed clear of the airframe and its motor lit, then gone with a
## smoke trail (the eject-then-ignite launch of bay-carried missiles). Reload: bay door open, the next round
## run out on its trapeze into the launch position.
static func _jet(pt: Dictionary, T: Dictionary, nz: Array, mp: Vector3, ml: float, side := 0.0) -> void:
	MZ12.tip(T, mp)   # art12z: the shot leaves from the round's nose on its launch rail (tools/art/muzzle12.gd)
	if A.is_empty():
		return
	var i := 0
	for e: Array in nz:
		var ln := 0.0
		if _on("idle"):
			ln = 0.9 + 0.45 * _wv(i * 0.37, 2.0)
		elif _on("move"):
			ln = 2.2 + 0.8 * _wv(i * 0.37)
		elif _on("fire"):
			ln = 1.4 + 0.3 * _tt()
		if ln > 0.0:
			_plume(pt, T, e[0], Vector3(-1, 0, 0), float(e[1]), ln)
		i += 1
	if _on("fire"):
		if _tt() < 0.2:
			var m := mp + Vector3(0.9, side * 0.5, -0.6) * _amp()
			L.cylf(pt, T, m.x - ml, m.x, 0.11, m.z, L.rp(PALE), 6, {}, 0.03, m.y)
			_plume(pt, T, m - Vector3(ml, 0, 0), Vector3(-1, 0, 0), 0.16, 1.4)
		else:
			var a0 := mp + Vector3(0.0, side * 0.5, -0.5)
			var tr := (3.0 + 2.5 * _tt()) * _fx()
			var w := (0.2 + 0.3 * _tt()) * maxf(0.5, _fx())
			M.dpoly(pt, T, [a0 + Vector3(0, w, 0), a0 + Vector3(tr, w * 0.4, -0.1), a0 + Vector3(tr, -w * 0.4, -0.1), a0 + Vector3(0, -w, 0)],
				Color(SMOKE.r, SMOKE.g, SMOKE.b, SMOKE.a * (1.3 - _tt())))
	elif _on("reload"):
		var drop := 0.6 * _lid()
		var m := mp + Vector3(-1.2 * (1.0 - _load()), side * drop, -drop)
		L.cylf(pt, T, m.x - ml, m.x, 0.11, m.z, L.rp(PALE), 6, {}, 0.03, m.y)
		L.rod(pt, T, mp - Vector3(ml * 0.6, 0, 0), m - Vector3(ml * 0.6, 0, 0), 0.04, L.rp(STEEL_D), 3)       # trapeze
		var hz := mp + Vector3(-ml * 0.5, 0, 0.12)
		var dv := Vector3(0, side, -1).normalized() * (0.5 * _lid() + 0.15)
		M.dpoly(pt, T, [hz + Vector3(ml * 0.5, 0, 0), hz - Vector3(ml * 0.5, 0, 0), hz - Vector3(ml * 0.5, 0, 0) + dv, hz + Vector3(ml * 0.5, 0, 0) + dv],
			Color8(30, 32, 36), Vector3(0, side, -0.3) if side != 0.0 else Vector3(0, 1, -0.3))                 # bay door


static func _steer(f: float) -> float:
	var s := 1.0 if _on("turn_l") else (-1.0 if _on("turn_r") else 0.0)
	return s * _amp() * (0.42 if f > 0.0 else -0.18)

## [key, label, catalog id and role]. "2X" = drawn at twice real size so a small unit can be judged.
const MACHINE_AIR := [
	["new_m01_wasp", "M-01 STINGER (3X + TRUE SIZE)", "01B TACTICAL QUADROTOR, 1.6 M"], ["new_m02_hornet", "M-02 HORNET", "01C TWIN-ENGINE ATTACK DRONE"],
	["new_m03_reaper", "M-03 HARRIER", "02A AUTONOMOUS GUNSHIP"], ["new_m04_dreadwing", "M-04 DREADWING", "02D HUNTER-KILLER"],
	["new_m05_wraith", "M-05 PHANTOM (10X + TRUE SIZE)", "03D COVERT INFILTRATION DRONE, 1 M"], ["new_m06_raptor", "M-06 RAPTOR", "04D DELTA-WING INTERCEPTOR"],
	["new_m07_watcher", "M-07 WATCHER (13X + TRUE SIZE)", "05A COMPACT OPTICAL SCOUT, 0.4 M"],
	["new_m17_eclipse", "M-17 ECLIPSE (4X + TRUE SIZE)", "19B ADVANCED SPHERICAL DRONE, 1.2 M"]]
const MACHINE_GROUND := [
	["new_m09_mauler", "M-09 MAULER (2.6X + TRUE SIZE)", "08D HEAVY PREDATORY MACHINE, BEAR SIZE"], ["new_m10_jackal", "M-10 JACKAL (2.6X + TRUE SIZE)", "09B WHEELED COMBAT DRONE, 2.6 M"],
	["new_m11_leviathan", "M-11 JUGGERNAUT", "09C HEAVY AUTONOMOUS TANK"], ["new_m12_crawler", "M-12 ROVER", "09D ALL-TERRAIN COMBAT ROVER"],
	["new_m13_arachnid", "M-13 ARACHNID", "10A ARMORED SPIDER TANK"], ["new_m14_enforcer", "M-14 ENFORCER (3.2X + TRUE SIZE)", "11C HUMANOID COMBAT UNIT, 2.1 M"],
	["new_m15_colossus", "M-15 GOLIATH", "11D HEAVY BIPEDAL WALKER"], ["new_m16_harvester", "M-16 SALVOR", "13B SALVAGE COLLECTOR"]]
const HUMAN := [
	["new_ah01_sentinel", "AH-01 OUTRIDER (2X + TRUE SIZE)", "01B TACTICAL QUADROTOR, 2.4 M"], ["new_ah02_overlord", "AH-02 OVERLORD", "02B HEAVY VTOL GUNSHIP"],
	["new_ah03_falcon", "AH-03 FALCON", "04A SUPERSONIC INTERCEPTOR"], ["new_ah04_tempest", "AH-04 STORMWING", "04D DELTA-WING INTERCEPTOR"],
	["new_ah05_panthera", "AH-05 PANTHERA (2.5X + TRUE SIZE)", "08C MECHANICAL PANTHER, 2.4 M"], ["new_ah06_bastion", "AH-06 RAMPART (2.5X + TRUE SIZE)", "09B WHEELED COMBAT DRONE, 1.9 M"],
	["new_ah07_aegis", "AH-07 VANGUARD (3.2X)", "HUMANOID ASSAULT ROBOT, 1.93 M, ROUND 8"], ["new_ah08_mule", "AH-08 PACKHORSE (2X)", "13B GROUND LOGISTICS ROVER"],
	["new_ah09_lifeline", "AH-09 LIFELINE", "14A FLYING MEDICAL ASSISTANT"], ["new_ah10_guardian", "AH-10 PALADIN (6X + IN USE AT TRUE SIZE)", "15B SHIELD PROJECTOR, 0.3 M, FRONT WALL COVERS A SOLDIER"]]


static func build(id: String, S: Array, T: Dictionary) -> void:
	var Ta := M.sub(T, Vector3(0, 0, ALT))
	match id:
		"new_m01_wasp": _dual(wasp, S, T, 0.9, 3.0, 6.5, 1.3, 2.4)
		"new_m02_hornet": hornet(S, Ta)
		"new_m03_reaper": reaper(S, Ta)
		"new_m04_dreadwing": dreadwing(S, M.sub(T, Vector3(0, 0, ALT + 1.0)))
		"new_m05_wraith": _dual(wraith, S, T, 0.2, 10.0, 6.5, 1.4, 6.0)
		"new_m06_raptor": raptor(S, Ta)
		"new_m07_watcher": _dual(watcher, S, T, 0.3, 13.0, 5.5, 1.6, 3.0)
		"new_m17_eclipse": _dual(eclipse, S, T, 0.5, 4.0, 6.0, 1.3, 2.6)
		"new_m09_mauler": _dual(mauler, S, T, 0.38, 2.6, 8.0)
		"new_m10_jackal": _dual(jackal, S, T, 0.75, 2.6, 9.0)
		"new_m11_leviathan": leviathan(S, T)
		"new_m12_crawler": crawler(S, T)
		"new_m13_arachnid": arachnid(S, T)
		"new_m14_enforcer": _dual(enforcer, S, T, 1.0, 3.2, 6.0)
		"new_m15_colossus": colossus(S, T)
		"new_m16_harvester": harvester(S, T)
		"new_ah01_sentinel": _dual(sentinel, S, T, 4.0, 2.0, 8.0, 1.8, 2.4)
		"new_ah02_overlord": overlord(S, M.sub(T, Vector3(0, 0, ALT + 0.8)))
		"new_ah03_falcon": falcon(S, Ta)
		"new_ah04_tempest": _place(tempest, S, Ta, 0.7, Vector3.ZERO)
		"new_ah05_panthera": _dual(panthera, S, T, 1.0, 2.5, 7.0)
		"new_ah06_bastion": _dual(bastion, S, T, 1.0, 2.5, 6.0)
		"new_ah07_aegis":
			_place(aegis, S, T, 3.2, Vector3.ZERO)
			_place(aegis_small, S, T, 1.0, Vector3(6.5, -6.5, 0))
		"new_ah08_mule": _x2(mule_rover, S, T, 2.0)
		"new_ah09_lifeline": lifeline(S, Ta)
		"new_ah10_guardian":
			_place(guardian, S, T, 6.0, Vector3(-2.5, 2.5, 0))
			_place(guardian_field, S, T, 1.0, Vector3(3.5, -3.5, 0))


## Builds a small unit and enlarges it k times about the ground point under it, so it can be read on the sheet.
static func _x2(fn: Callable, S: Array, T: Dictionary, k := 2.0) -> void:
	var S2: Array = []
	fn.call(S2, T)
	for p in S2:
		p.sum = p.sum * k
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = w[i] * k
			fc.w = w
			fc.c = fc.c * k
		for d in p.dec:
			if d.has("a"):
				d.a = d.a * k
			if d.has("b"):
				d.b = d.b * k
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = dw[i] * k
				d.w = dw
		S.append(p)


static func _eye(pt: Dictionary, T: Dictionary, p: Vector3, nl := Vector3(1, 0, 0), n := 2) -> void:
	for i in n:
		M.dpx(pt, T, p + Vector3(0, (i - (n - 1) * 0.5) * 0.12, 0), EYE, nl)


## Flat plate from a plan outline (points at the top surface), th thick.
static func _plate(pt: Dictionary, T: Dictionary, pts: Array, th: float, rp: Array, opt := {}) -> void:
	M.prism(pt, T, pts, Vector3(0, 0, -th), rp, opt)


## Propeller disc facing forward at c.
static func _prop(pt: Dictionary, T: Dictionary, c: Vector3, r: float, a := 0.0) -> void:
	var pts: Array = []
	for i in 14:
		pts.append(c + Vector3(0, cos(TAU * i / 14.0), sin(TAU * i / 14.0)) * r)
	M.dpoly(pt, T, pts, V.DISC)
	if a == 0.0:
		M.dline(pt, T, c + Vector3(0, r * 0.7, r * 0.7), c - Vector3(0, r * 0.7, r * 0.7), V.BLADE)
		M.dline(pt, T, c + Vector3(0, -r * 0.7, r * 0.7), c - Vector3(0, -r * 0.7, r * 0.7), V.BLADE)
		return
	for q: float in [PI * 0.25, PI * 0.75]:                                                     # ANIM12: blades at angle a
		var v := Vector3(0, cos(q + a), sin(q + a)) * r
		M.dline(pt, T, c + v, c - v, V.BLADE)


# ------------------------------------------------------------------ Machine AI, air
## M-01 Wasp: armed quadrotor after the gun-carrying quadcopters now in service (Songar class). Four shrouded rotors
## tilted outward on a faceted armoured body, so it can bump walls and keep flying; a stabilised rotary gun on a belly
## gimbal with its ammunition drum behind it; a sensor strip across the nose and a lit spine.
static func wasp(S: Array, T: Dictionary) -> void:
	# ANIM12: four shrouded rotors spinning (a quarter turn of the two-blade rotor every two frames); in forward
	# flight the airframe noses down (generator). The belly gun gimbal sweeps while hovering; fire: the rotary gun
	# recoils on its gimbal and flashes; reload: gun dipped, the empty drum dropped away and a full one swung in.
	var pt := M.part(S, 1)
	M.loft(pt, T, [[-0.5, V._ell(0.12, 0.05, 0.08, 6)], [-0.15, V._ell(0.24, 0.04, 0.15, 6)], [0.3, V._ell(0.22, 0.02, 0.14, 6)], [0.62, V._ell(0.06, -0.03, 0.04, 6)]], L.rp(MH))
	for sf: float in [-1.0, 1.0]:
		for sr: float in [-1.0, 1.0]:
			var c := Vector3(sf * 0.5, sr * 0.6, 0.08)
			L.beam(pt, T, Vector3(sf * 0.16, sr * 0.16, 0.05), Vector3(sf * 0.38, sr * 0.42, 0.08), 0.07, 0.05, L.rp(MP))
			L.cylz(pt, T, c.x, c.y, -0.04, 0.16, 0.3, L.rp(MD), 10, {}, 0.33)
			V._circle(pt, T, c + Vector3(0, 0, 0.165), 0.27, Color8(16, 16, 20), 10)
			if not _sl(pt, T, c + Vector3(0, 0, 0.17), 0.25, 4, sf * sr):
				V._rotor(pt, T, c + Vector3(0, 0, 0.17), 0.25, 0.4 + sf * sr * _spin(PI * 0.5, 0.7))
	var Tg := _pv(T, Vector3(0.1, 0.0, -0.2), Vector3(-0.08 * _kick(), 0, 0), 0.4 * _wvs("idle"), -0.45 * _lid() + 0.1 * _kick())
	L.cylz(pt, T, 0.1, 0.0, -0.3, -0.1, 0.11, L.rp(MD), 6)
	L.cylf(pt, Tg, -0.05, 0.3, 0.07, -0.3, L.rp(MP), 6)
	L.cylf(pt, Tg, 0.3, 0.95, 0.04, -0.3, L.rp(DARK), 5)
	_flash(pt, Tg, Vector3(0.98, 0.0, -0.3), Vector3(1, 0, 0), 0.3)
	L.cylf(pt, _pv(Tg, Vector3.ZERO, Vector3(-0.1, 0.0, -0.45) * (1.0 - _load())), -0.3, -0.05, 0.1, -0.26, L.rp(MD), 6)
	M.dline(pt, T, Vector3(0.5, -0.1, 0.03), Vector3(0.5, 0.1, 0.03), EYE, Vector3(1, 0, 0.5))
	M.dline(pt, T, Vector3(-0.4, 0.0, 0.15), Vector3(0.25, 0.0, 0.17), CYAN, Vector3(0, 0, 1))
	for sr: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.2, sr * 0.2, -0.08), Vector3(-0.3, sr * 0.34, -0.44), 0.02, L.rp(MD), 3)


## M-02 Hornet: twin-engine tilt-jet attack drone. The layout of the unmanned tiltrotor (Bell V-247: built to carry
## missiles and keep up with troop tiltrotors) with the proprotors swapped for two swivelling jet lift engines, so it
## hovers, then turns the pods level and flies as a jet. A faceted wedge body, short swept wings with an engine pod on
## each tip, a swept V tail, a rotary gun under the chin and four missiles.
static func hornet(S: Array, T: Dictionary) -> void:
	# ANIM12: the swivelling lift-jet pods are the moving parts. Idle (hover): pods trimming out of step to hold
	# the hover, exhaust breathing. Move: pods swung toward level for jet flight, long plumes, ruddervators working.
	# Fire: the outer missile drops clear and its motor lights; then gone, a smoke trail. Reload: dorsal loader hatch
	# open, the next round run out along the rail, pods dipped to the service angle.
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	M.loft(pt, T, [[-3.6, V._ell(0.2, 0.25, 0.16, 6)], [-1.4, V._ell(0.7, 0.15, 0.42, 6)], [1.0, V._ell(0.75, 0.1, 0.45, 6)], [2.8, V._ell(0.4, -0.05, 0.28, 6)], [3.9, V._ell(0.05, -0.15, 0.05, 6)]], h)
	var am := _amp()
	for s: float in [-1.0, 1.0]:
		_plate(pt, T, [Vector3(1.0, s * 0.5, 0.42), Vector3(-0.2, s * 2.5, 0.42), Vector3(-1.2, s * 2.5, 0.42), Vector3(-1.0, s * 0.5, 0.42)], 0.16, L.rp(MP))
		var tilt := 0.1 * _wvs("idle", 0.25 if s > 0.0 else 0.0)
		if _on("move"):
			tilt = -0.24 * am + 0.04 * _wv(0.25 if s > 0.0 else 0.0)
		elif _on("reload"):
			tilt = 0.32 * am * (1.0 if _stage() == 0 else 0.6)
		var Tn := M.sub(T, Vector3(-0.6, s * 3.15, 0.4), 0.0, 0.3 + tilt)                       # engine pod, part tilted
		L.cylf(pt, Tn, -1.2, 1.1, 0.66, 0.0, L.rp(MD), 10)
		L.cylf(pt, Tn, -1.6, -1.2, 0.66, 0.0, L.rp(MH), 10, {}, 0.48)
		_fdisc(pt, Tn, Vector3(1.11, 0, 0), 0.54, Color8(18, 18, 22))
		_fdisc(pt, Tn, Vector3(-1.61, 0, 0), 0.4, AMBER, 10, true)
		L.ring(pt, Tn, 0.2, 0.0, 0.66, MP, 14)
		if not _rest() and not _on("reload"):
			var ln := 0.9 + 0.4 * _wv(0.3 if s > 0.0 else 0.8, 2.0) if not _on("move") else 1.7 + 0.6 * _wv(0.3 if s > 0.0 else 0.8)
			_plume(pt, Tn, Vector3(-1.62, 0, 0), Vector3(-1, 0, 0), 0.38, ln)
		L.cylr(pt, T, -0.6, 0.4, s * 2.4, s * 2.6, 0.24, L.rp(MP), 8)                            # tilt collar
		# swept V tail: the ruddervators work in forward flight
		var Tv := _pv(T, Vector3(-3.4, s * 0.15, 0.3), Vector3.ZERO, 0.0, 0.0, -s * 0.14 * _wvs("move", 0.0 if s > 0.0 else 0.5))
		M.prism(pt, Tv, [Vector3(-2.4, s * 0.15, 0.3), Vector3(-3.4, s * 0.15, 0.3), Vector3(-4.3, s * 1.5, 1.25), Vector3(-3.6, s * 1.5, 1.25)], Vector3(0, 0, -0.08), h)
		for k: float in [1.1, 1.8]:
			var fired := s > 0.0 and k > 1.5
			if fired:   # art12z: the shot leaves from the outer missile's nose on its rail (tools/art/muzzle12.gd)
				MZ12.tip(T, Vector3(0.9, s * k, 0.18))
			if fired and _on("fire"):
				if _tt() < 0.2:   # dropped clear and lit
					var Tm := _pv(T, Vector3.ZERO, Vector3(1.4, 0.0, -0.3) * am)
					L.cylf(pt, Tm, -0.5, 0.9, 0.08, 0.18, L.rp(PALE), 5, {}, 0.02, s * k)
					_plume(pt, Tm, Vector3(-0.52, s * k, 0.18), Vector3(-1, 0, 0), 0.14, 1.3)
				else:             # gone: the smoke trail it left, thinning
					var a0 := Vector3(-0.4, s * k, 0.0)
					var tr := (3.0 + 2.0 * _tt()) * _fx()
					var w := 0.22 + 0.25 * _tt()
					M.dpoly(pt, T, [a0 + Vector3(0, w, 0), a0 + Vector3(tr, w * 0.4, -0.1), a0 + Vector3(tr, -w * 0.4, -0.1), a0 + Vector3(0, -w, 0)],
						Color(SMOKE.r, SMOKE.g, SMOKE.b, SMOKE.a * (1.25 - _tt())))
				continue
			if fired and _on("reload"):
				var Tm := _pv(T, Vector3.ZERO, Vector3(-1.4 * (1.0 - _load()), 0.0, 0.0))
				L.cylf(pt, Tm, -0.5, 0.9, 0.08, 0.18, L.rp(PALE), 5, {}, 0.02, s * k)
				continue
			L.cylf(pt, T, -0.5, 0.9, 0.08, 0.18, L.rp(PALE), 5, {}, 0.02, s * k)
		M.dline(pt, T, Vector3(1.6, s * 0.52, 0.2), Vector3(-1.2, s * 0.72, 0.3), CYAN)
	if _on("reload"):   # dorsal loader hatch hinged on its left edge
		var Th := _pv(T, Vector3(0.0, 0.35, 0.56), Vector3.ZERO, 0.0, 0.0, -1.2 * _lid())
		L.bx(pt, Th, -0.6, 0.6, -0.35, 0.35, 0.52, 0.6, L.rp(MP))
		L.bx(pt, T, -0.55, 0.55, -0.3, 0.3, 0.44, 0.5, L.rp(Color8(20, 20, 24)))
	L.cylz(pt, T, 2.3, 0.0, -0.5, -0.28, 0.2, L.rp(MD), 6)
	L.cylf(pt, T, 2.3, 3.5, 0.08, -0.42, L.rp(DARK), 6)
	_eye(pt, T, Vector3(3.4, 0.0, 0.0), Vector3(1, 0, 0.4), 3)
	V._team(pt, T, -1.2, -0.3, 0.4, 0.58)


## M-03 Reaper: unmanned compound gunship after the Sikorsky S-97 Raider: two stiff rotors turning opposite ways on one
## mast and a pusher propeller in the tail, which is what lets that type fly twice as fast as a normal helicopter. No
## cockpit: a sensor band where the canopy would be. Chin cannon, stub wings with rocket pods and missiles.
static func reaper(S: Array, T: Dictionary) -> void:
	# ANIM12: the coaxial rotors turning opposite ways (a third of a turn of the three-blade disc every two frames)
	# and the pusher propeller spinning; the gun turret under the chin tracking while hovering. Fire: a ripple from
	# the rocket pods - flash and smoke at the tubes, the airframe kicked nose-up (generator). Reload: the pods tip
	# nose-down on their pylons for the loader and the missile slides back onto its rail.
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	M.loft(pt, T, [[-5.0, V._ell(0.2, 0.5, 0.25)], [-2.0, V._ell(0.55, 0.3, 0.6)], [0.5, V._ell(0.85, 0.2, 0.95)], [2.6, V._ell(0.75, 0.0, 0.75)], [4.0, V._ell(0.3, -0.25, 0.3)], [4.5, V._ell(0.05, -0.3, 0.05)]], h)
	L.bx(pt, T, -1.0, 1.2, -0.6, 0.6, 1.0, 1.5, L.rp(MD), Vector3(0.4, 0.3, 0.1))
	L.cylz(pt, T, 0.1, 0.0, 1.5, 2.6, 0.14, L.rp(STEEL_D), 6)
	for s: float in [-1.0, 1.0]:                                                            # cyan light lines
		M.dline(pt, T, Vector3(-0.8, s * 0.62, 1.25), Vector3(1.0, s * 0.62, 1.25), CYAN, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(0.4, s * 0.85, 0.36), Vector3(0.4, s * 2.2, 0.27), CYAN, Vector3(0, 0, 1))
	var sp := _spin(TAU / 3.0, 0.8)
	if not _sl(pt, T, Vector3(0.1, 0.0, 2.05), 4.6, 3, 1.0):
		V._rotor3(pt, T, Vector3(0.1, 0.0, 2.05), 4.6, 0.3 + sp)
	if not _sl(pt, T, Vector3(0.1, 0.0, 2.6), 4.6, 3, -1.0):
		V._rotor3(pt, T, Vector3(0.1, 0.0, 2.6), 4.6, 0.9 - sp)
	if not _sl(pt, T, Vector3(-5.2, 0.0, 0.5), 1.1, 4, 1.0, "x"):
		_prop(pt, T, Vector3(-5.2, 0.0, 0.5), 1.1, 0.0 if _rest() else 0.001 + _spin(PI * 0.5, 0.9))
	_plate(pt, T, [Vector3(-4.0, -1.5, 0.6), Vector3(-4.0, 1.5, 0.6), Vector3(-4.7, 1.5, 0.6), Vector3(-4.7, -1.5, 0.6)], 0.1, h)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -4.8, -3.9, s * 1.5 - 0.05, s * 1.5 + 0.05, 0.1, 1.3, h)
		_plate(pt, T, [Vector3(0.9, s * 0.7, 0.2), Vector3(0.9, s * 2.3, 0.1), Vector3(0.0, s * 2.3, 0.1), Vector3(-0.2, s * 0.7, 0.2)], 0.14, L.rp(MP))
		var Tp := _pv(T, Vector3(0.45, s * 1.5, -0.05), Vector3.ZERO, 0.0, -0.4 * _lid())
		L.cylf(pt, Tp, -0.3, 1.2, 0.26, -0.25, L.rp(MD), 8, {}, -1.0, s * 1.5)
		_flash(pt, Tp, Vector3(1.25, s * 1.5, -0.25), Vector3(1, 0, -0.05), 0.55)
		var Tm := _pv(T, Vector3.ZERO, Vector3(-1.2 * (1.0 - _load()), 0, 0))
		L.cylf(pt, Tm, -0.2, 1.0, 0.09, -0.12, L.rp(PALE), 5, {}, 0.02, s * 2.2)
		M.dpx(pt, Tp, Vector3(1.22, s * 1.5, -0.25), DARK, Vector3(1, 0, 0))
	var Tc := _pv(T, Vector3(3.2, 0.0, -0.9), Vector3.ZERO, 0.45 * _wvs("idle"))
	L.cylz(pt, Tc, 3.2, 0.0, -1.05, -0.7, 0.24, L.rp(MD), 6)
	L.cylf(pt, Tc, 3.2, 4.9, 0.06, -0.92, L.rp(DARK), 5)
	M.dpoly(pt, T, [Vector3(3.3, -0.5, 0.45), Vector3(3.3, 0.5, 0.45), Vector3(2.4, 0.6, 0.85), Vector3(2.4, -0.6, 0.85)], Color8(24, 24, 28), Vector3(1, 0, 1))
	_eye(pt, T, Vector3(3.0, 0.0, 0.6), Vector3(1, 0, 1), 4)
	V._team(pt, T, -2.6, -1.4, 0.3, 0.92)


## M-04 Dreadwing: heavy hunter-killer. An arrowhead lifting body, the shape studied for the next armed drones after
## the propeller-driven ones (the catalog had no picture for this unit): two engines buried in the body with flat
## exhaust slots, wing tips turned down for stability without a tail, two small canted fins, a gun turret under the
## nose and six weapons carried half sunk into the underside.
static func dreadwing(S: Array, T: Dictionary) -> void:
	# ANIM12: the two buried engines breathing through their flat slots (hot plumes, long in forward flight); the
	# drooped wing tips (elevons) working in forward flight. Fire (its payload is a bomb): the inner store drops
	# free of its recess and falls away nose-down; reload: the next store winched up into the recess.
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	for s: float in [-1.0, 1.0]:
		_plate(pt, T, [Vector3(6.4, 0.0, 0.3), Vector3(1.2, s * 2.3, 0.3), Vector3(-3.6, s * 6.8, 0.3), Vector3(-4.8, s * 6.6, 0.3), Vector3(-3.6, s * 2.4, 0.3), Vector3(-4.6, 0.0, 0.3)], 0.4,
			L.rp(MP))
		var Te := _pv(T, Vector3(-4.1, s * 6.7, 0.3), Vector3.ZERO, 0.0, 0.0, s * 0.18 * (_wvs("move", 0.0 if s > 0.0 else 0.5) + _wvs("idle", 0.25)))
		M.prism(pt, Te, [Vector3(-3.5, s * 6.75, 0.3), Vector3(-4.8, s * 6.6, 0.3), Vector3(-5.2, s * 7.3, -0.9), Vector3(-4.4, s * 7.4, -0.9)], Vector3(0, s * 0.1, 0), h)   # tip turned down
		M.prism(pt, T, [Vector3(-2.6, s * 1.4, 0.6), Vector3(-4.0, s * 1.4, 0.6), Vector3(-4.6, s * 2.1, 1.9), Vector3(-3.9, s * 2.1, 1.9)], Vector3(0, s * 0.08, 0), h)
		M.dpoly(pt, T, [Vector3(-3.7, s * 0.4, 0.34), Vector3(-3.5, s * 1.5, 0.34), Vector3(-3.8, s * 1.5, 0.34), Vector3(-4.2, s * 0.4, 0.34)], AMBER, Vector3(0, 0, 1))   # exhaust slot
		if not _rest():
			var ln := (1.0 + 0.5 * _wv(0.3 if s > 0.0 else 0.7, 2.0)) if not _on("move") else 2.4 + 0.8 * _wv(0.3 if s > 0.0 else 0.7)
			var a0 := Vector3(-3.95, s * 0.95, 0.36)
			M.dpoly(pt, T, [a0 + Vector3(0.1, s * 0.55, 0), a0 + Vector3(-ln, s * 0.3, 0.05), a0 + Vector3(-ln, -s * 0.3, 0.05), a0 + Vector3(-0.1, -s * 0.55, 0)], PLUME)
			M.dpoly(pt, T, [a0 + Vector3(0.0, s * 0.3, 0.02), a0 + Vector3(-ln * 0.55, 0, 0.05), a0 + Vector3(0.0, -s * 0.3, 0.02)], HOT)
		M.dpoly(pt, T, [Vector3(2.0, s * 0.7, 0.62), Vector3(1.6, s * 1.5, 0.45), Vector3(1.1, s * 1.5, 0.47), Vector3(1.3, s * 0.7, 0.68)], Color8(18, 18, 22), Vector3(0.5, 0, 1))
		for k: float in [2.6, 3.6, 4.6]:
			var Tw := T
			if k < 3.0 and s > 0.0:
				if _on("fire"):
					var fall := (0.9 + 3.2 * _tt()) * _amp()
					Tw = _pv(T, Vector3(-1.6, s * k, -0.12), Vector3(-0.8 * _tt() * _amp(), 0, -fall), 0.0, -0.25 - 0.4 * _tt())
				elif _on("reload"):
					Tw = _pv(T, Vector3.ZERO, Vector3(0, 0, -1.3 * (1.0 - _load())))
					L.rod(pt, T, Vector3(-1.6, s * k, 0.0), Vector3(-1.6, s * k, -1.3 * (1.0 - _load()) - 0.05), 0.03, L.rp(STEEL), 3)   # hoist cable
			L.cylf(pt, Tw, -2.4 + (4.6 - k) * 0.9, -0.8 + (4.6 - k) * 0.9, 0.11, -0.12, L.rp(PALE), 5, {}, 0.03, s * k)
		M.dline(pt, T, Vector3(5.6, s * 0.36, 0.32), Vector3(-3.2, s * 6.3, 0.32), CYAN, Vector3(0, 0, 1))
		V._team(pt, T, -3.0, -2.2, 0.5, 0.32, s * 4.4)
	M.loft(pt, T, [[-4.0, V._ell(1.0, 0.35, 0.3, 6)], [-0.5, V._ell(1.5, 0.4, 0.55, 6)], [3.0, V._ell(0.9, 0.3, 0.4, 6)], [5.6, V._ell(0.2, 0.2, 0.12, 6)]], h)
	var Tc := _pv(T, Vector3(3.4, 0.0, -0.35), Vector3.ZERO, 0.5 * _wvs("idle"))
	L.cylz(pt, Tc, 3.4, 0.0, -0.6, -0.1, 0.36, L.rp(MD), 8, {}, 0.26)
	L.cylf(pt, Tc, 3.5, 5.0, 0.07, -0.45, L.rp(DARK), 5)
	_eye(pt, T, Vector3(5.4, 0.0, 0.3), Vector3(1, 0, 1), 4)


## M-05 Wraith: silent hovering infiltrator. A small faceted core with one cold sensor eye, a shrouded lift fan on each
## shoulder, and three long blades: two hang from the shoulders and one from the tail. In flight they are its control
## surfaces; folded in they let it slip through a doorway; spread they are the legs it perches on. Matt black, unarmed.
static func wraith(S: Array, T: Dictionary) -> void:
	# ANIM12 (unarmed infiltrator): the two shoulder fans spinning; the three long blades are its control surfaces:
	# in forward flight they sweep back and work against each other to steer, hovering they hang and drift; the cold
	# eye pulses.
	var pt := M.part(S, 1)
	var h: Array = L.rp(Color8(40, 42, 52))
	var d: Array = L.rp(Color8(28, 30, 38))
	M.loft(pt, T, [[-1.1, V._ell(0.3, 0.1, 0.25, 6)], [-0.2, V._ell(0.62, 0.05, 0.5, 6)], [0.7, V._ell(0.55, 0.0, 0.45, 6)], [1.3, V._ell(0.25, -0.1, 0.2, 6)]], h)
	_fdisc(pt, T, Vector3(1.26, 0.0, -0.08), 0.2, Color8(16, 18, 26), 8)
	_fdisc(pt, T, Vector3(1.28, 0.0, -0.08), 0.11 + 0.05 * absf(_wvs("idle", 0.0, 1.5)), CYAN, 8)
	var sweep := 0.0
	if _on("move"):
		sweep = 0.35 * _amp()
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(0.1, s * 0.5, 0.2), Vector3(0.1, s * 1.05, 0.3), 0.1, d, 5)
		L.cylz(pt, T, 0.1, s * 1.35, 0.14, 0.44, 0.52, d, 12)
		V._circle(pt, T, Vector3(0.1, s * 1.35, 0.45), 0.42, Color8(16, 16, 20), 12)
		if not _sl(pt, T, Vector3(0.1, s * 1.35, 0.46), 0.4, 4, s):
			V._rotor(pt, T, Vector3(0.1, s * 1.35, 0.46), 0.4, 0.4 + s * _spin(PI * 0.5, 0.7))
		var Tl := _pv(T, Vector3(0.1, s * 1.75, 0.2), Vector3.ZERO, 0.0, sweep + 0.25 * _wvs("move", 0.0 if s > 0.0 else 0.5) + 0.12 * _wvs("idle", 0.0 if s > 0.0 else 0.33), s * 0.1 * _wvs("idle", 0.6))
		M.prism(pt, Tl, [Vector3(0.5, s * 1.75, 0.2), Vector3(-0.3, s * 1.75, 0.2), Vector3(-0.9, s * 2.5, -2.3), Vector3(-0.5, s * 2.5, -2.3), Vector3(0.3, s * 2.05, -0.9)], Vector3(0, s * 0.1, 0), h)
		M.dline(pt, Tl, Vector3(0.3, s * 1.87, 0.0), Vector3(-0.6, s * 2.56, -2.1), CYAN)
	var Tt := _pv(T, Vector3(-1.15, 0.0, 0.3), Vector3.ZERO, 0.0, sweep + 0.2 * _wvs("idle", 0.66), 0.0)
	M.prism(pt, Tt, [Vector3(-0.9, 0.0, 0.3), Vector3(-1.4, 0.0, 0.3), Vector3(-2.3, 0.0, -2.1), Vector3(-2.0, 0.0, -2.1), Vector3(-1.2, 0.0, -0.6)], Vector3(0, 0.1, 0), h)
	V._team(pt, T, -0.5, 0.2, 0.22, 0.56)


## M-06 Raptor: unmanned fighter after the Kizilelma class: a tailless delta with small foreplanes for tight turning,
## two canted fins, one engine and a chin intake. No canopy; a sensor strip instead.
static func raptor(S: Array, T: Dictionary) -> void:
	# ANIM12: engine plume (short and breathing at loiter, long in forward flight), the foreplanes trimming and the
	# canted fins' rudders working; air-to-air round ejected from the belly bay and lit, then a smoke trail; reload:
	# bay door open and the next round run out on its trapeze.
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	M.loft(pt, T, [[-4.6, V._ell(0.5, 0.15, 0.45)], [-1.5, V._ell(0.75, 0.1, 0.6)], [1.5, V._ell(0.6, 0.05, 0.55)], [4.2, V._ell(0.3, 0.0, 0.3)], [5.6, V._ell(0.04, -0.05, 0.04)]], h)
	for s: float in [-1.0, 1.0]:
		_plate(pt, T, [Vector3(1.6, s * 0.5, 0.15), Vector3(-3.2, s * 3.9, 0.15), Vector3(-4.2, s * 3.9, 0.15), Vector3(-4.0, s * 0.5, 0.15)], 0.18, L.rp(MP))
		var Tf := _pv(T, Vector3(2.5, s * 1.0, 0.3), Vector3.ZERO, 0.0, 0.22 * (_wvs("idle", 0.25) + _wvs("move", 0.0 if s > 0.0 else 0.5)))
		_plate(pt, Tf, [Vector3(3.2, s * 0.4, 0.3), Vector3(2.3, s * 1.7, 0.3), Vector3(1.9, s * 1.7, 0.3), Vector3(2.2, s * 0.4, 0.3)], 0.1, h)
		var Tr := _pv(T, Vector3(-4.2, s * 0.9, 1.2), Vector3.ZERO, 0.25 * _wvs("move", 0.25))
		M.prism(pt, Tr, [Vector3(-2.6, s * 0.5, 0.55), Vector3(-4.2, s * 0.5, 0.55), Vector3(-4.7, s * 1.3, 1.9), Vector3(-4.0, s * 1.3, 1.9)], Vector3(0, s * 0.08, 0), h)
		V._team(pt, T, -3.4, -2.6, 0.35, 0.17, s * 2.6)
		M.dline(pt, T, Vector3(1.3, s * 0.75, 0.36), Vector3(-3.0, s * 3.75, 0.36), CYAN, Vector3(0, 0, 1))   # cyan light line along the leading edge
	M.dpoly(pt, T, [Vector3(2.9, -0.4, -0.35), Vector3(2.9, 0.4, -0.35), Vector3(2.9, 0.3, -0.05), Vector3(2.9, -0.3, -0.05)], Color8(18, 18, 22), Vector3(1, 0, 0))
	L.cylf(pt, T, -5.1, -4.6, 0.42, 0.15, L.rp(DARK), 8)
	M.dpx(pt, T, Vector3(-5.12, 0.0, 0.15), AMBER, Vector3(-1, 0, 0))
	_jet(pt, T, [[Vector3(-5.12, 0.0, 0.15), 0.36]], Vector3(1.2, 0.0, -0.45), 2.6, 0.0)
	_eye(pt, T, Vector3(4.3, 0.0, 0.3), Vector3(1, 0, 1), 3)


## M-07 Watcher: small optical scout. Most of it is one big stabilised lens behind a glass nose, the way a targeting
## pod is built; two little shrouded fans hold it up, a spray of thin fins at the back keeps it steady in wind, and a
## folding probe arm underneath lets it lift a latch or plant a sensor.
static func watcher(S: Array, T: Dictionary) -> void:
	# ANIM12 (unarmed optical scout): both little fans spinning; the stabilised lens turning to look round and its
	# glow pulsing; the tail fins flexing in the airflow when it moves; the probe arm folding in for flight and
	# reaching out while it hovers.
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	var Tl := _pv(T, Vector3(0.2, 0.0, 0.0), Vector3.ZERO, 0.3 * _wvs("idle"), 0.15 * _wvs("idle", 0.25))
	M.loft(pt, T, [[-0.5, V._ell(0.1, 0.02, 0.1, 6)], [-0.15, V._ell(0.22, 0.0, 0.22, 6)], [0.3, V._ell(0.24, 0.0, 0.24, 8)], [0.42, V._ell(0.2, 0.0, 0.2, 8)]], h)
	_fdisc(pt, Tl, Vector3(0.43, 0.0, 0.0), 0.2, Color8(60, 30, 22), 10)
	_fdisc(pt, Tl, Vector3(0.44, 0.0, 0.0), 0.12, EYE, 8)
	_fdisc(pt, Tl, Vector3(0.45, 0.0, 0.0), 0.05 + 0.04 * absf(_wvs("idle", 0.0, 1.5)), HOT, 6)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(0.0, s * 0.2, 0.08), Vector3(0.0, s * 0.36, 0.12), 0.03, L.rp(MD), 4)
		L.cylz(pt, T, 0.0, s * 0.48, 0.04, 0.2, 0.19, L.rp(MD), 10)
		if not _sl(pt, T, Vector3(0.0, s * 0.48, 0.21), 0.16, 4, s):
			V._rotor(pt, T, Vector3(0.0, s * 0.48, 0.21), 0.16, 0.4 + s * _spin(PI * 0.5, 0.7))
		for k in 10:                                                                         # cyan lit rim
			var ra := TAU * k / 10.0
			var rb := TAU * (k + 1) / 10.0
			M.dline(pt, T, Vector3(cos(ra) * 0.19, s * 0.48 + sin(ra) * 0.19, 0.215), Vector3(cos(rb) * 0.19, s * 0.48 + sin(rb) * 0.19, 0.215), CYAN, Vector3(0, 0, 1))
		var Tf := _pv(T, Vector3(-0.4, s * 0.1, 0.1), Vector3.ZERO, s * 0.3 * _wvs("move", 0.0, 2.0), 0.0, s * 0.3 * _wvs("idle", 0.4))
		M.prism(pt, Tf, [Vector3(-0.3, s * 0.1, 0.1), Vector3(-0.5, s * 0.08, 0.08), Vector3(-0.95, s * 0.5, 0.42), Vector3(-0.8, s * 0.5, 0.42)], Vector3(0, 0, -0.03), L.rp(MP))
		M.prism(pt, Tf, [Vector3(-0.3, s * 0.1, -0.08), Vector3(-0.5, s * 0.08, -0.06), Vector3(-0.9, s * 0.38, -0.3), Vector3(-0.76, s * 0.38, -0.3)], Vector3(0, 0, -0.03), L.rp(MP))
	M.prism(pt, T, [Vector3(-0.25, 0.0, 0.2), Vector3(-0.5, 0.0, 0.12), Vector3(-0.9, 0.0, 0.62), Vector3(-0.72, 0.0, 0.62)], Vector3(0, 0.03, 0), L.rp(MP))
	L.cylz(pt, T, 0.12, 0.0, -0.36, -0.22, 0.09, L.rp(DARK), 6)
	var fold := 0.0
	if _on("move"):
		fold = 0.9 * _amp()
	elif _on("idle"):
		fold = -0.35 * absf(_wv())
	var Ta := _pv(T, Vector3(-0.1, 0.0, -0.22), Vector3.ZERO, 0.0, fold)
	var Tb2 := _pv(Ta, Vector3(0.15, 0.0, -0.55), Vector3.ZERO, 0.0, -fold * 1.2)
	L.rod(pt, Ta, Vector3(-0.1, 0.0, -0.22), Vector3(0.15, 0.0, -0.55), 0.025, L.rp(MD), 4)
	L.rod(pt, Tb2, Vector3(0.15, 0.0, -0.55), Vector3(0.55, 0.0, -0.42), 0.022, L.rp(MD), 4)
	for z: float in [-0.06, 0.06]:
		L.rod(pt, Tb2, Vector3(0.55, 0.0, -0.42), Vector3(0.7, 0.0, -0.4 + z), 0.014, L.rp(STEEL), 3)
	V._team(pt, T, -0.12, 0.12, 0.09, 0.25)


## M-17 Eclipse: hovering gun platform. An armoured ball of sensors and magazines set through a flat ring; the ring
## is the lift fan shroud (one big fan round the core, like a ducted-fan drone turned inside out) and carries a gun
## pod on each side. A slit of sensors round the core.
static func eclipse(S: Array, T: Dictionary) -> void:
	# ANIM12: the ring fan spinning round the core; the upper half of the ball (sensors and both gun pods) turning on
	# its own to search while hovering and to keep its aim as it moves. Fire: the pods' laser bolts - a bright line out
	# of each muzzle and the pods jolting back. Reload: the capacitor vents at the back of the pods glowing white and
	# venting coolant.
	var pt := M.part(S, 1)
	L.cylz(pt, T, 0.0, 0.0, -0.55, -0.3, 0.25, L.rp(MH), 12, {}, 0.5)
	L.cylz(pt, T, 0.0, 0.0, -0.3, 0.0, 0.5, L.rp(MH), 12)
	L.cylz(pt, T, 0.0, 0.0, -0.08, 0.08, 0.95, L.rp(MD), 16)
	V._circle(pt, T, Vector3(0, 0, 0.085), 0.86, Color8(26, 28, 34), 16)
	if not _sl(pt, T, Vector3(0, 0, 0.09), 0.84, 4, 1.0):
		V._rotor(pt, T, Vector3(0, 0, 0.09), 0.84, 0.4 + _spin(PI * 0.5, 0.7))
	for k in 16:                                                                            # cyan lit rim
		var ra := TAU * k / 16.0
		var rb := TAU * (k + 1) / 16.0
		M.dline(pt, T, Vector3(cos(ra) * 0.91, sin(ra) * 0.91, 0.09), Vector3(cos(rb) * 0.91, sin(rb) * 0.91, 0.09), CYAN, Vector3(0, 0, 1))
	var top := M.part(S, 2)
	var Tt := _pv(T, Vector3.ZERO, Vector3.ZERO, 0.6 * _wvs("idle") + 0.2 * _wvs("move", 0.25))
	L.cylz(top, Tt, 0.0, 0.0, 0.0, 0.3, 0.5, L.rp(MH), 12)
	L.cylz(top, Tt, 0.0, 0.0, 0.3, 0.55, 0.5, L.rp(MP), 12, {}, 0.22)
	for k in 7:
		var a := -0.9 + k * 0.3
		M.dpx(top, Tt, Vector3(cos(a) * 0.51, sin(a) * 0.51, 0.18), EYE, Vector3(cos(a), sin(a), 0))
	for s: float in [-1.0, 1.0]:
		var Tp := _pv(Tt, Vector3.ZERO, Vector3(-0.15 * _kick(), 0, 0))
		L.bx(top, Tp, -0.3, 0.35, s * 0.95, s * 1.25, -0.2, 0.12, L.rp(MP), Vector3(0.06, 0.06, 0.04))
		L.cylf(top, Tp, 0.35, 1.15, 0.05, 0.0, L.rp(DARK), 5, {}, -1.0, s * 1.03)
		L.cylf(top, Tp, 0.35, 1.15, 0.05, -0.1, L.rp(DARK), 5, {}, -1.0, s * 1.17)
		M.dpx(top, Tp, Vector3(-0.32, s * 1.1, -0.05), (HOT if _lid() > 0.5 else AMBER) if _on("reload") else AMBER, Vector3(-1, 0, 0))
		if _on("fire") and _tt() < 0.5:
			var ln := (2.6 if _tt() < 0.2 else 1.2) * _fx()
			M.dline(top, Tt, Vector3(1.2, s * 1.1, -0.05), Vector3(1.2 + ln, s * 1.1, -0.05), RED)
			M.dline(top, Tt, Vector3(1.2, s * 1.1, -0.02), Vector3(1.2 + ln * 0.8, s * 1.1, -0.02), HOT)
		_flash(top, Tt, Vector3(1.18, s * 1.1, -0.05), Vector3(1, 0, 0), 0.22)
		if _on("reload"):
			var c := Vector3(-0.45 - 0.4 * _load(), s * 1.1, 0.1 + 0.3 * _load())
			var r := 0.18 + 0.12 * _load()
			M.dpoly(top, Tt, [c + Vector3(0, -r, 0), c + Vector3(0, 0, r), c + Vector3(0, r, 0), c + Vector3(0, 0, -r * 0.6)], Color(0.86, 0.9, 0.92, 0.7))
	V._team(top, Tt, -0.2, 0.2, 0.16, 0.56)


# ------------------------------------------------------------------ Machine AI, ground
## M-09 Mauler: heavy four-legged assault machine. Legged robots already carry rifles (Vision 60 with the SPUR gun);
## this is that idea at the weight of a rhino. An arched armoured back that is highest over the shoulders, a low
## wedge head with a ram jaw and a sensor strip, armour plates over shoulders and hips, a counterweight tail, and a
## twin-gun turret with a missile pack riding on the shoulders.
static func mauler(S: Array, T: Dictionary) -> void:
	# ANIM12: walk in the four-beat lateral sequence of a heavy quadruped (left hind, left fore, right hind, right
	# fore, a quarter cycle apart), each foot planted 70 % of the cycle; the back heaves twice a cycle and rolls over
	# the planted side. Strike (its weapon is the claw/ram): the body lunges, head down, jaw driven forward, a spark at
	# the jaw. Recovery: the spine plates lift to vent heat. Idle: breathing heave, turret sweep, tail swing.
	var am := _amp()
	var t := _tt()
	var d := Vector3.ZERO
	var bp := 0.0
	var br := 0.0
	var byw := 0.0
	match String(A.get("set", "")):
		"idle":
			d.z = 0.07 * _wv()
		"move":   # MOTION12: dips and noses down as each fore foot takes the weight, shifts off the swinging side
			var kk := 0.5 + 0.5 * cos(TAU * 2.0 * (t - 0.25))
			d.z = -0.1 * am * kk
			bp = -0.03 * am * kk
			d.y = -0.1 * am * cos(TAU * t)
			br = 0.03 * am * cos(TAU * t)
		"fire":
			d.x = 0.7 * _kick()
			d.z = -0.15 * _kick()
			bp = -0.07 * _kick()
		"reload":
			d.z = -0.08 * am
		"turn_l":
			byw = 0.16 * am
			br = -0.05 * am
		"turn_r":
			byw = -0.16 * am
			br = 0.05 * am
	var Tb := _pv(T, Vector3(0, 0, 2.0), d, byw, bp, br)
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			var hz := 2.2 if sf > 0 else 1.9
			var hip := Vector3(sf * 1.5, s * 0.95, hz)
			var knee := Vector3(sf * 1.5 + (0.45 if sf > 0 else -0.7), s * 1.15, 1.1)
			var foot := Vector3(sf * 1.6 + (0.2 if sf > 0 else 0.1), s * 1.15, 0.0)
			var ph := (0.0 if sf < 0 else -0.25) + (0.0 if s > 0 else 0.5)                       # LH, LF, RH, RF
			var ft := foot + _gait12(ph, 0.75, 1.4, 0.45, foot)
			if _on("fire") and sf > 0:
				ft += Vector3(0.5 * _kick(), 0, 0)            # fore feet reach into the lunge
			var h1 := _at(Tb, T, hip)
			var kf := _leg(hip, knee, foot, h1, ft)
			knee = kf[0]
			foot = kf[1]
			L.beam(lg, T, h1, knee, 0.6, 0.6, L.rp(MH))
			L.beam(lg, T, knee, foot + Vector3(0, 0, 0.2), 0.36, 0.36, L.rp(MD))
			L.cylr(lg, T, knee.x, knee.z, knee.y - 0.24, knee.y + 0.24, 0.26, L.rp(MP), 8)
			L.bx(lg, T, foot.x - 0.3, foot.x + 0.55, foot.y - 0.3, foot.y + 0.3, foot.z, foot.z + 0.24, L.rp(MD), Vector3(0.2, 0.05, 0.03))
			M.prism(lg, Tb, [Vector3(hip.x - 0.7, s * 1.3, hz - 0.6), Vector3(hip.x + 0.7, s * 1.3, hz - 0.6), Vector3(hip.x + 0.5, s * 1.2, hz + 0.6), Vector3(hip.x - 0.5, s * 1.2, hz + 0.6)],
				Vector3(0, -s * 0.16, 0), L.rp(MP))
	var pt := M.part(S, 2)
	var h: Array = L.rp(MH)
	M.loft(pt, Tb, [[-2.6, V._ell(0.45, 1.9, 0.4, 6)], [-1.5, V._ell(0.85, 2.0, 0.6, 6)], [0.3, V._ell(0.9, 2.15, 0.65, 6)], [1.5, V._ell(1.0, 2.4, 0.75, 6)], [2.3, V._ell(0.7, 2.1, 0.55, 6)]], h)
	var Th := _pv(Tb, Vector3(2.2, 0, 2.1), Vector3.ZERO, 0.12 * _wvs("idle", 0.5), -0.22 * _kick() - (0.08 * am if _on("move") else 0.0) * sin(TAU * 2.0 * t))
	M.loft(pt, Th, [[2.2, V._ell(0.6, 2.0, 0.5, 6)], [3.0, V._ell(0.55, 1.6, 0.42, 6)], [3.9, V._ell(0.3, 1.3, 0.2, 6)]], L.rp(MP))                 # neck and head
	var Tj := _pv(Th, Vector3.ZERO, Vector3(0.45 * _kick(), 0, -0.1 * _kick()))
	L.bx(pt, Tj, 3.3, 4.05, -0.5, 0.5, 0.95, 1.2, L.rp(STEEL_D), Vector3(0.2, 0.1, 0.0))                                                          # ram jaw
	if _on("fire") and t < 0.2:
		M.dpoly(pt, Tj, [Vector3(4.1, -0.6, 1.1), Vector3(4.9, 0.0, 1.5), Vector3(4.1, 0.6, 1.1), Vector3(4.6, 0.0, 0.6)], HOT)
	for s: float in [-1.0, 1.0]:
		M.dline(pt, Th, Vector3(3.2, s * 0.5, 1.6), Vector3(3.75, s * 0.3, 1.4), EYE, Vector3(0.4, s, 0.4))
		M.dline(pt, Tb, Vector3(-1.6, s * 0.86, 2.2), Vector3(1.4, s * 1.0, 2.6), CYAN, Vector3(0, s, 0.3))
	for i in 4:
		var Tq := _pv(Tb, Vector3(-1.6 + i * 0.75, 0, 2.55), Vector3(0, 0, 0.7 * _lid()), 0.0, 0.6 * _lid())
		L.bx(pt, Tq, -1.6 + i * 0.75, -1.1 + i * 0.75, -0.3, 0.3, 2.55 + i * 0.05, 2.8 + i * 0.06, L.rp(MP))                                     # spine plates
		if _on("reload"):
			var c := Vector3(-1.35 + i * 0.75, 0.0, 3.3 + 1.2 * _load())
			var q := 0.5 + 0.6 * _load()
			M.dpoly(pt, Tb, [c + Vector3(-0.3, -0.3, 0) * q, c + Vector3(0.0, -0.4, 0.35) * q, c + Vector3(0.3, 0.3, 0.1) * q, c + Vector3(-0.1, 0.35, -0.1) * q],
				Color(0.85, 0.86, 0.84, 0.66))
	var Tt := _pv(Tb, Vector3(-2.5, 0, 2.0), Vector3.ZERO, 0.22 * (_wvs("idle", 0.2) + _wvs("move", 0.0)))
	M.loft(pt, Tt, [[-4.0, V._ell(0.12, 1.5, 0.12, 5)], [-3.2, V._ell(0.22, 1.75, 0.2, 5)], [-2.5, V._ell(0.4, 1.9, 0.32, 5)]], L.rp(MD))        # tail
	var tu := M.part(S, 3)
	var Tu := _pv(Tb, Vector3(0.9, 0, 3.1), Vector3.ZERO, 0.35 * _wvs("idle"))
	L.cylz(tu, Tb, 0.9, 0.0, 3.0, 3.2, 0.6, L.rp(MD), 8)
	L.bx(tu, Tu, 0.2, 1.5, -0.6, 0.6, 3.2, 3.75, L.rp(MP), Vector3(0.3, 0.15, 0.1))
	for s: float in [-1.0, 1.0]:
		L.cylf(tu, Tu, 1.4, 3.6, 0.09, 3.45, L.rp(DARK), 6, {}, -1.0, s * 0.3)
	L.bx(tu, Tu, -0.6, 0.2, -0.75, 0.75, 3.2, 3.9, L.rp(MD))
	for i in 4:
		for j in 2:
			M.dpx(tu, Tu, Vector3(0.21, -0.5 + i * 0.33, 3.4 + j * 0.3), Color8(20, 20, 24), Vector3(1, 0, 0))
	_eye(tu, Tu, Vector3(1.52, 0.0, 3.62), Vector3(1, 0, 0), 2)
	V._team(tu, Tu, -0.5, 0.1, 0.5, 3.92)


## M-10 Jackal: four-wheel gun buggy. A narrow spine with a wheel on a swing arm at each corner and a hub motor in
## every wheel, the layout of the small robotic combat vehicles; no deck and no cab. A sensor head in the middle and
## a weapon pod on each side that aims on its own: twin cannon on the right, missiles on the left.
static func jackal(S: Array, T: Dictionary) -> void:
	# ANIM12: each wheel rides its own swing arm over the ground (move), steers four-wheel in a turn, and turns
	# (tread marks and hub bolts); the spine pitches and heaves on the arms; the gun pod scans and recoils.
	for f: float in [-1.25, 1.25]:
		for s: float in [-1.0, 1.0]:
			var Tw := _pv(T, Vector3(f, s * 1.15, 0.58), Vector3(0, 0, 0.07 * _wvs("move", f * 0.15 + (0.25 if s > 0.0 else 0.0))), _steer(f))
			L.wheel(S, Tw, f, s * 1.15, 0.58, 0.45)
			_wmarks(S, Tw, f, s * 1.15, 0.58, 0.45, -_roll12(TAU / 6.0))
	var Tb := _hull(T, Vector3(0, 0, 0.8), 1.3)
	var pt := M.part(S, 1)
	L.bx(pt, Tb, -1.7, 1.8, -0.45, 0.45, 0.5, 1.1, L.rp(MH), Vector3(0.6, 0.3, 0.1))
	for f: float in [-1.25, 1.25]:
		for s: float in [-1.0, 1.0]:
			L.beam(pt, Tb, Vector3(f * 0.6, s * 0.45, 0.8), Vector3(f, s * 0.9, 0.6), 0.2, 0.22, L.rp(MD))
	var Ts := _pv(Tb, Vector3(0.3, 0.0, 1.3), Vector3.ZERO, 0.35 * _wvs("idle") + 0.25 * (_amp() if _on("turn_l") else (-_amp() if _on("turn_r") else 0.0)))
	L.cylz(pt, Tb, 0.3, 0.0, 1.1, 1.3, 0.3, L.rp(MD), 8)
	L.bx(pt, Ts, 0.0, 0.7, -0.3, 0.3, 1.3, 1.75, L.rp(MP), Vector3(0.15, 0.05, 0.08))
	_fdisc(pt, Ts, Vector3(0.71, 0.0, 1.52), 0.16, Color8(40, 20, 18), 8)
	_fdisc(pt, Ts, Vector3(0.72, 0.0, 1.52), 0.09, EYE, 6)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, Tb, Vector3(-0.4, s * 0.4, 1.0), Vector3(-0.4, s * 0.95, 1.45), 0.08, L.rp(MD), 5)
		# each pod aims on its own: they sweep out of step while standing
		var Tp := _pv(Tb, Vector3(-0.35, s * 1.0, 1.45), Vector3.ZERO, 0.2 * _wvs("idle", 0.3 if s > 0.0 else 0.0))
		L.bx(pt, Tp, -0.95, 0.25, s * 1.0 - 0.28, s * 1.0 + 0.28, 1.3, 1.8, L.rp(MP), Vector3(0.1, 0.1, 0.06))
		if s > 0.0:
			var Tc := _pv(Tp, Vector3.ZERO, Vector3(-0.28 * _kick(), 0, 0))                        # twin cannon recoil
			for z: float in [1.45, 1.65]:
				L.cylf(pt, Tc, 0.25, 1.7, 0.05, z, L.rp(DARK), 5, {}, -1.0, s * 1.0)
			_flash(pt, Tc, Vector3(1.74, s * 1.0, 1.55), Vector3(1, 0, 0), 0.34)
			if _on("reload"):   # feed cover up, a fresh belt drawn in
				var Th := _pv(Tp, Vector3(-0.9, s * 1.0, 1.82), Vector3.ZERO, 0.0, 1.1 * _lid())
				L.bx(pt, Th, -0.9, 0.1, s * 1.0 - 0.24, s * 1.0 + 0.24, 1.8, 1.86, L.rp(MD))
				for i in 6:
					var x := -0.85 + 0.17 * i + 0.17 * _load()
					M.dpx(pt, Tp, Vector3(x, s * 1.0, 1.83), HOT, Vector3(0, 0, 1))
		else:
			for i in 2:
				for j in 2:
					_fdisc(pt, Tp, Vector3(0.26, s * 1.0 - 0.13 + i * 0.26, 1.43 + j * 0.24), 0.09, Color8(18, 18, 22), 6)
	L.rod(pt, Tb, Vector3(-1.5, 0.0, 1.1), Vector3(-1.7 - 0.25 * (_wvs("move", 0.1) + _wvs("idle", 0.6)), 0.0, 2.3), 0.015, L.rp(STEEL), 3)
	M.dline(pt, Ts, Vector3(0.1, -0.25, 1.77), Vector3(0.1, 0.25, 1.77), CYAN, Vector3(0, 0, 1))        # cyan light lines
	for s: float in [-1.0, 1.0]:
		var Tp := _pv(Tb, Vector3(-0.35, s * 1.0, 1.45), Vector3.ZERO, 0.2 * _wvs("idle", 0.3 if s > 0.0 else 0.0))
		M.dline(pt, Tp, Vector3(-0.85, s * 1.29, 1.55), Vector3(0.15, s * 1.29, 1.55), CYAN, Vector3(0, s, 0))
		M.dline(pt, Tp, Vector3(-0.85, s * 1.0, 1.82), Vector3(0.15, s * 1.0, 1.82), CYAN, Vector3(0, 0, 1))
	V._team(pt, Tb, -1.5, -0.8, 0.3, 1.11)


## M-11 Leviathan: heavy unmanned tank on four separate track units (if one is shot off it drives on three), each
## under its own armour shell. A low hull with no crew space, a flat turret with a long gun, a rotary cannon on an
## arm either side of the turret that aims on its own, a missile rack on the back deck, hard-kill launchers, a mast
## sight and a lit strip along each shell.
static func leviathan(S: Array, T: Dictionary) -> void:
	# ANIM12: four separate track units. Move: the track links run (top run forward, half a link a frame), each unit
	# rides its own bogie over the ground, the hull pitches and heaves. Turn: the front units swing into the turn and
	# the rear ones out, as articulated track pods steer; the hull leans out. Fire: the long gun runs back its full
	# recoil stroke in the cradle, the hull is thrown back on its suspension, flash and smoke ring. Reload: the
	# loader hatch on the turret roof lifts and the next round rises to the breech. Idle: turret search, the side
	# cannon arms elevating out of step, the mast sight panning.
	var tk := M.part(S, 0)
	var sh := M.part(S, 1)
	var am := _amp()
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var f0 := sf * 2.3 - 1.75
			var f1 := sf * 2.3 + 1.75
			var Tk := _pv(T, Vector3(sf * 2.3, s * 1.55, 0.5), Vector3(0, 0, 0.05 * _wvs("move", sf * 0.2 + s * 0.1)), _steer(sf) * 0.5)
			L.bx(tk, Tk, f0, f1, s * 1.55 - 0.5, s * 1.55 + 0.5, 0.0, 1.0, L.rp(Color8(40, 40, 38)), Vector3(0.6, 0.0, 0.0), {"edge": false})
			if _rest():
				for i in 8:
					var ff := lerpf(f0 + 0.3, f1 - 0.3, i / 7.0)
					M.dline(tk, T, Vector3(ff, s * 1.55 - 0.48, 1.01), Vector3(ff, s * 1.55 + 0.48, 1.01), Color8(70, 70, 66), Vector3(0, 0, 1))
			else:
				var sp := (f1 - f0 - 0.6) / 7.0
				var off := _roll12(sp)
				for i in 8:
					var ff := f0 + 0.3 + fposmod(i * sp + off, 8.0 * sp)
					if ff <= f1 - 0.25:
						M.dline(tk, Tk, Vector3(ff, s * 1.55 - 0.48, 1.01), Vector3(ff, s * 1.55 + 0.48, 1.01), Color8(70, 70, 66), Vector3(0, 0, 1))
					var fb := f1 - 0.3 - fposmod(i * sp + off, 8.0 * sp)                                # links on the outer face run back
					if fb >= f0 + 0.25:
						M.dline(tk, Tk, Vector3(fb, s * 2.06, 0.1), Vector3(fb, s * 2.06, 0.4), Color8(70, 70, 66), Vector3(0, s, 0))
			L.bx(sh, Tk, f0 + 0.25, f1 - 0.25, s * 2.02, s * 2.14, 0.4, 1.35, L.rp(MP), Vector3(0.35, 0.0, 0.12))    # armour shell
			L.bx(sh, Tk, f0 + 0.4, f1 - 0.4, s * 1.1, s * 2.14, 1.0, 1.35, L.rp(MP), Vector3(0.3, 0.05, 0.1))
			M.dline(sh, Tk, Vector3(f0 + 0.6, s * 2.15, 0.75), Vector3(f1 - 0.6, s * 2.15, 0.75), CYAN, Vector3(0, s, 0))
			M.dpoly(sh, Tk, [Vector3(f0 + 0.9, s * 2.15, 0.9), Vector3(f0 + 1.6, s * 2.15, 0.9), Vector3(f0 + 1.45, s * 2.15, 1.2), Vector3(f0 + 0.9, s * 2.15, 1.2)],
				MD, Vector3(0, s, 0))
	var Tb := _hull(T, Vector3(0, 0, 1.0), 1.0)
	var pt := M.part(S, 2)
	L.bx(pt, Tb, -3.9, 4.0, -1.1, 1.1, 0.55, 1.5, L.rp(MH), Vector3(1.0, 0.15, 0.25))
	_eye(pt, Tb, Vector3(3.5, 0.0, 1.3), Vector3(1, 0, 0.8), 4)
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, Tb, [Vector3(-3.7, s * 0.3, 1.52), Vector3(-2.9, s * 0.3, 1.52), Vector3(-2.9, s * 0.9, 1.52), Vector3(-3.7, s * 0.9, 1.52)],
			Color8(22, 22, 26), Vector3(0, 0, 1))                                                           # exhaust grilles
		L.bx(pt, Tb, 2.4, 3.0, s * 0.6, s * 1.0, 1.5, 1.72, L.rp(MD))                                        # hard-kill launchers
		if _on("move"):   # diesel-electric exhaust haze over the grilles
			var c := Vector3(-3.3 - 0.4 * _tt(), s * 0.6, 1.9 + 0.5 * _tt())
			M.dpoly(pt, Tb, [c + Vector3(-0.3, -0.25, 0), c + Vector3(0.2, -0.2, 0.2), c + Vector3(0.3, 0.25, 0), c + Vector3(-0.2, 0.2, -0.2)],
				Color(0.3, 0.3, 0.3, 0.6))
	var tu := M.part(S, 3)
	var Tu := _pv(Tb, Vector3.ZERO, Vector3.ZERO, 0.22 * _wvs("idle"))
	var Tg := _pv(Tu, Vector3.ZERO, Vector3(-0.8 * _kick(), 0, 0))
	L.cylz(tu, Tb, 0.0, 0.0, 1.5, 1.62, 1.05, L.rp(MD), 10)
	L.bx(tu, Tu, -1.7, 1.5, -1.0, 1.0, 1.62, 2.25, L.rp(MP), Vector3(0.7, 0.3, 0.2))
	L.bx(tu, Tu, 1.3, 1.9, -0.35, 0.35, 1.7, 2.15, L.rp(MD))
	L.cylf(tu, Tg, 1.9, 3.6, 0.22, 1.93, L.rp(MP), 8)
	L.cylf(tu, Tg, 3.6, 5.9, 0.14, 1.93, L.rp(DARK), 8)
	L.cylf(tu, Tg, 5.9, 6.4, 0.22, 1.93, L.rp(MD), 8)
	L.ring(tu, Tg, 2.8, 1.93, 0.22, MD, 10)
	_flash(tu, Tu, Vector3(6.45, 0.0, 1.93), Vector3(1, 0, 0), 0.9)
	if _on("reload"):   # loader hatch on the roof, the next round rising to the breech
		var Th := _pv(Tu, Vector3(-0.2, -0.55, 2.27), Vector3.ZERO, 0.0, 0.0, 1.3 * _lid())
		L.bx(tu, Th, -1.0, -0.2, -0.55, 0.05, 2.25, 2.32, L.rp(MD))
		L.cylf(tu, Tu, -1.3 + 0.8 * _load(), -0.3 + 0.8 * _load(), 0.13, 2.45 - 0.4 * _load(), L.rp(OCHRE), 6)
	for s: float in [-1.0, 1.0]:
		var Ta := _pv(Tu, Vector3(-0.5, s * 1.3, 2.72), Vector3.ZERO, 0.0, 0.18 * _wvs("idle", 0.25 if s > 0.0 else 0.6))
		L.cylz(tu, Tu, -0.5, s * 1.25, 2.0, 2.55, 0.2, L.rp(MD), 6)                                          # gun arm post
		L.bx(tu, Ta, -1.0, 0.1, s * 1.3 - 0.25, s * 1.3 + 0.25, 2.5, 2.95, L.rp(MH), Vector3(0.1, 0.05, 0.05))
		L.cylf(tu, Ta, 0.1, 1.9, 0.16, 2.72, L.rp(DARK), 8, {}, -1.0, s * 1.3)                               # rotary cannon
		L.ring(tu, Ta, 0.7, 2.72, 0.16, STEEL, 8, s * 1.3)
		L.ring(tu, Ta, 1.5, 2.72, 0.16, STEEL, 8, s * 1.3)
		L.rod(tu, Ta, Vector3(-0.9, s * 1.3, 2.5), Vector3(-1.3, s * 0.8, 2.25), 0.07, L.rp(STEEL_D), 5)      # ammunition chute
		M.dpx(tu, Ta, Vector3(0.11, s * 1.3, 2.9), EYE, Vector3(1, 0, 0))
	L.bx(tu, Tu, -2.6, -1.5, -0.8, 0.8, 1.7, 2.5, L.rp(MD), Vector3(0.0, 0.0, 0.0))                           # missile rack
	for i in 4:
		for j in 2:
			M.dpoly(tu, Tu, [Vector3(-2.45 + j * 0.5, -0.62 + i * 0.36, 2.51), Vector3(-2.15 + j * 0.5, -0.62 + i * 0.36, 2.51),
				Vector3(-2.15 + j * 0.5, -0.36 + i * 0.36, 2.51), Vector3(-2.45 + j * 0.5, -0.36 + i * 0.36, 2.51)], Color8(18, 18, 22), Vector3(0, 0, 1))
	var Tm := _pv(Tu, Vector3(-0.9, 0.4, 3.0), Vector3.ZERO, -0.6 * _wvs("idle", 0.5))
	L.rod(tu, Tu, Vector3(-0.9, 0.4, 2.25), Vector3(-0.9, 0.4, 3.4), 0.06, L.rp(MD), 4)                       # mast sight
	L.bx(tu, Tm, -1.08, -0.72, 0.22, 0.58, 3.4, 3.75, L.rp(MD))
	_eye(tu, Tm, Vector3(-0.71, 0.4, 3.58), Vector3(1, 0, 0), 2)
	L.rod(tu, Tu, Vector3(-1.5, -0.8, 2.25), Vector3(-1.6 - 0.35 * (_wvs("move", 0.2) + _wvs("idle", 0.7)), -0.8, 4.0), 0.02, L.rp(STEEL), 3)
	V._team(tu, Tu, -0.6, 0.6, 0.45, 2.27)


## M-12 Crawler: six-wheel all-terrain gun rover. Six big airless wheels with deep tread, each on its own long-travel
## arm with its own motor (the running gear of planetary rovers, scaled up and armoured), under a faceted hull with
## lit sensor panels in place of windows. A low unmanned turret with a heavy gun, a missile box on each turret
## cheek and a gun blister on each side of the hull.
static func crawler(S: Array, T: Dictionary) -> void:
	# ANIM12: six rover wheels each on a long-travel arm: in the move set every wheel rolls (its tread lugs turn half a
	# lug a frame) and rises and falls over the ground on its own arm, as rocker suspensions do; front and rear pairs
	# steer in a turn (all-wheel steer). Fire: the heavy gun recoils in its sleeve, the hull rocks back on the arms.
	# Reload: the missile box lids open and the next round feeds. Idle: turret sweep, mast sight panning.
	var am := _amp()
	for f: float in [-2.0, 0.0, 2.0]:
		for s: float in [-1.0, 1.0]:
			var Tw := _pv(T, Vector3(f, s * 1.4, 0.72), Vector3(0, 0, 0.09 * _wvs("move", f * 0.12 + (0.33 if s > 0.0 else 0.0))), _steer(f) if f != 0.0 else 0.0)
			_twheel(S, Tw, f, s * 1.4, 0.72, 0.55, 14, -_roll12(TAU / 14.0))
	var Tb := _hull(T, Vector3(0, 0, 1.1), 1.0)
	var pt := M.part(S, 1)
	L.bx(pt, Tb, -2.9, 3.0, -1.0, 1.0, 0.7, 1.7, L.rp(MH), Vector3(1.0, 0.5, 0.25))
	for s: float in [-1.0, 1.0]:
		for f: float in [-2.0, 0.0, 2.0]:
			L.beam(pt, Tb, Vector3(f * 0.8, s * 0.95, 1.1), Vector3(f, s * 1.15, 0.72), 0.22, 0.24, L.rp(MD))
		M.dpoly(pt, Tb, [Vector3(-1.6, s * 1.02, 1.05), Vector3(-0.2, s * 1.02, 1.05), Vector3(-0.4, s * 0.98, 1.4), Vector3(-1.4, s * 0.98, 1.4)], CYAN, Vector3(0, s, 0.2))
		M.dpoly(pt, Tb, [Vector3(0.3, s * 1.02, 1.05), Vector3(1.5, s * 1.02, 1.05), Vector3(1.2, s * 0.98, 1.4), Vector3(0.5, s * 0.98, 1.4)], CYAN, Vector3(0, s, 0.2))
		var Tbl := _pv(Tb, Vector3(1.9, s * 0.85, 1.6), Vector3.ZERO, 0.3 * _wvs("idle", 0.3 if s > 0.0 else 0.8))
		L.cylz(pt, Tbl, 1.9, s * 0.85, 1.45, 1.75, 0.28, L.rp(MD), 8)                                       # hull gun blister
		L.cylf(pt, Tbl, 1.9, 3.3, 0.06, 1.62, L.rp(DARK), 5, {}, -1.0, s * 0.85)
	var tu := M.part(S, 2)
	var Tu := _pv(Tb, Vector3(-0.3, 0.0, 1.8), Vector3.ZERO, 0.25 * _wvs("idle"))
	var Tg := _pv(Tu, Vector3.ZERO, Vector3(-0.6 * _kick(), 0, 0))
	L.cylz(tu, Tb, -0.3, 0.0, 1.7, 1.85, 0.8, L.rp(MD), 8)
	L.bx(tu, Tu, -1.5, 0.8, -0.8, 0.8, 1.85, 2.5, L.rp(MP), Vector3(0.5, 0.3, 0.2))
	L.bx(tu, Tu, 0.6, 1.2, -0.3, 0.3, 1.95, 2.4, L.rp(MD))
	L.cylf(tu, Tg, 1.2, 2.6, 0.2, 2.17, L.rp(MP), 8)                                                         # sleeve
	L.cylf(tu, Tg, 2.6, 4.6, 0.13, 2.17, L.rp(DARK), 8)
	L.cylf(tu, Tg, 4.6, 5.1, 0.2, 2.17, L.rp(MD), 8)                                                         # muzzle brake
	L.ring(tu, Tg, 2.0, 2.17, 0.2, MD, 10)
	_flash(tu, Tu, Vector3(5.15, 0.0, 2.17), Vector3(1, 0, 0), 0.75)
	L.cylf(tu, Tu, 1.2, 2.4, 0.05, 2.3, L.rp(DARK), 5, {}, -1.0, 0.42)
	for s: float in [-1.0, 1.0]:
		L.bx(tu, Tu, -1.2, 0.2, s * 0.8, s * 1.3, 1.95, 2.55, L.rp(MD), Vector3(0.0, 0.0, 0.05))               # missile boxes
		if _on("reload"):   # box lid up on its rear hinge, a missile sliding in
			var Tl := _pv(Tu, Vector3(-1.2, s * 1.05, 2.55), Vector3.ZERO, 0.0, 1.0 * _lid())
			L.bx(tu, Tl, -1.2, 0.2, s * 0.8, s * 1.3, 2.55, 2.62, L.rp(MP))
			L.cylf(tu, Tu, -2.2 + 1.2 * _load(), -0.9 + 1.2 * _load(), 0.1, 2.4, L.rp(PALE), 6, {}, -1.0, s * 1.05)
		for i in 2:
			for j in 2:
				_fdisc(tu, Tu, Vector3(0.21, s * 1.05 - 0.12 + i * 0.24, 2.12 + j * 0.26), 0.09, Color8(16, 16, 20), 6)
	var Tm := _pv(Tu, Vector3(-1.0, -0.4, 3.2), Vector3.ZERO, -0.7 * _wvs("idle", 0.5))
	L.rod(tu, Tu, Vector3(-1.0, -0.4, 2.5), Vector3(-1.0, -0.4, 3.1), 0.05, L.rp(MD), 4)
	L.bx(tu, Tm, -1.12, -0.88, -0.52, -0.28, 3.1, 3.32, L.rp(MD))
	_eye(tu, Tm, Vector3(-0.86, -0.4, 3.22), Vector3(1, 0, 0), 1)
	_eye(pt, Tb, Vector3(2.5, 0.0, 1.35), Vector3(1, 0, 0.6), 4)
	V._team(tu, Tu, -1.2, -0.5, 0.4, 2.52)


## M-13 Arachnid: six-legged gun platform. A wide faceted hull carried low between six legs; each leg is a short
## upper arm on a hip turntable and a long armoured blade that tapers to the foot, so the hull can squat behind
## cover, straddle a trench or stand up to fire over a wall. A full tank turret on top with a heavy gun, a sensor
## block and two gun pods under the nose, lit side panels.
static func arachnid(S: Array, T: Dictionary) -> void:
	# ANIM12: alternating-tripod gait of a six-legged walker (front and rear legs of one side with the middle leg
	# of the other, the two tripods half a cycle apart), feet planted 55 % of the cycle, the hull heaving twice a
	# cycle. Fire: the heavy gun runs back in its cradle, the hull rocks back on its legs, flash and smoke. Reload:
	# the bustle autoloader hatch lifts and the next round rides up into the breech. Idle: turret sweep, hull sway.
	var am := _amp()
	var t := _tt()
	var d := Vector3.ZERO
	var bp := 0.0
	var br := 0.0
	var byw := 0.0
	match String(A.get("set", "")):
		"idle":
			d.z = 0.06 * _wv()
			br = 0.02 * _wv(0.25)
		"move":   # MOTION12: lowest as each tripod lands, rolled toward the side with two feet down
			d.z = -0.1 * am * cos(TAU * 2.0 * (t - 0.05))
			br = -0.025 * am * sin(TAU * (t - 0.025))
		"fire":
			d.x = -0.2 * _kick()
			bp = 0.05 * _rock()
		"reload":
			d.z = -0.06 * am
		"turn_l":
			byw = 0.12 * am
			br = -0.05 * am
		"turn_r":
			byw = -0.12 * am
			br = 0.05 * am
	var Tb := _pv(T, Vector3(0, 0, 1.8), d, byw, bp, br)
	var lg := M.part(S, 1)
	var li := 0
	for a: float in [0.6, 1.57, 2.55, -0.6, -1.57, -2.55]:
		var rad := Vector3(cos(a), sin(a), 0)
		var tan := Vector3(-sin(a), cos(a), 0)
		var hip := rad * 2.0 + Vector3(0, 0, 1.75)
		var knee := rad * 3.7 + Vector3(0, 0, 2.75)
		var foot := rad * 4.9
		var ph := 0.0 if li in [0, 2, 4] else 0.5                                                          # tripods
		li += 1
		var kf := _leg(hip, knee, foot, _at(Tb, T, hip), foot + _gait12(ph, 0.55, 1.4, 0.6, foot))
		var h1 := _at(Tb, T, hip)
		knee = kf[0]
		foot = kf[1]
		L.cylz(lg, Tb, hip.x, hip.y, 1.45, 2.05, 0.42, L.rp(MD), 8)                                         # hip turntable
		L.beam(lg, T, h1, knee, 0.5, 0.55, L.rp(MH))
		L.rod(lg, T, h1 + Vector3(0, 0, 0.5), knee - rad * 0.5 + Vector3(0, 0, 0.35), 0.07, L.rp(STEEL), 5)  # actuator
		var k0 := knee - tan * 0.22
		M.prism(lg, T, [k0 + Vector3(0, 0, 0.45) - rad * 0.3, k0 + rad * 0.55 + Vector3(0, 0, 0.1), k0 + rad * 0.75 - Vector3(0, 0, 1.2),
			foot - tan * 0.22 + Vector3(0, 0, 0.0), k0 - rad * 0.25 - Vector3(0, 0, 0.7)], tan * 0.44, L.rp(MP))  # leg blade
		M.dline(lg, T, knee + rad * 0.6 + tan * 0.23, foot + tan * 0.23 + Vector3(0, 0, 0.3), MD, tan)
		L.cylz(lg, T, knee.x, knee.y, 2.45 + (knee.z - 2.75), 3.05 + (knee.z - 2.75), 0.32, L.rp(MD), 8)
		L.bx(lg, T, foot.x - 0.3, foot.x + 0.3, foot.y - 0.3, foot.y + 0.3, foot.z, foot.z + 0.14, L.rp(MD))
	var pt := M.part(S, 2)
	L.cylz(pt, Tb, 0.0, 0.0, 1.1, 1.5, 1.5, L.rp(MD), 8, {}, 2.3)                                            # belly
	L.cylz(pt, Tb, 0.0, 0.0, 1.5, 2.1, 2.3, L.rp(MH), 8, {}, 2.4)                                            # skirt
	L.cylz(pt, Tb, 0.0, 0.0, 2.1, 2.75, 2.4, L.rp(MP), 8, {}, 1.5)                                           # shoulder slope
	L.bx(pt, Tb, 2.0, 3.1, -0.75, 0.75, 1.35, 2.15, L.rp(MH), Vector3(0.35, 0.15, 0.2))                       # sensor block
	_fdisc(pt, Tb, Vector3(3.11, 0.0, 1.75), 0.24, Color8(20, 22, 28), 8)
	_fdisc(pt, Tb, Vector3(3.12, 0.0, 1.75), 0.13, EYE, 6)
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, Tb, Vector3(3.11, s * 0.5, 1.75), EYE, Vector3(1, 0, 0))
		L.bx(pt, Tb, 1.9, 2.7, s * 1.25 - 0.22, s * 1.25 + 0.22, 1.15, 1.6, L.rp(MD))                        # gun pods
		L.cylf(pt, Tb, 2.7, 3.9, 0.07, 1.38, L.rp(DARK), 5, {}, -1.0, s * 1.25)
		var a0 := s * 1.0
		var a1 := s * 1.5
		M.dpoly(pt, Tb, [Vector3(cos(a0) * 2.42, sin(a0) * 2.42, 1.65), Vector3(cos(a1) * 2.42, sin(a1) * 2.42, 1.65),
			Vector3(cos(a1) * 2.42, sin(a1) * 2.42, 1.95), Vector3(cos(a0) * 2.42, sin(a0) * 2.42, 1.95)], CYAN, Vector3(cos(a0), sin(a0), 0))
		for k in 3:
			L.cylz(pt, Tb, -1.2 - k * 0.3, s * 1.5, 2.6, 2.95, 0.09, L.rp(DARK), 5)                          # smoke tubes
	var tu := M.part(S, 3)
	var Tu := _pv(Tb, Vector3(-0.1, 0, 2.9), Vector3.ZERO, 0.3 * _wvs("idle") - byw)                         # turret holds its aim in a turn
	var Tg := _pv(Tu, Vector3.ZERO, Vector3(-0.7 * _kick(), 0, 0))                                         # gun recoil
	L.cylz(tu, Tb, -0.1, 0.0, 2.75, 2.9, 1.25, L.rp(MD), 10)
	L.bx(tu, Tu, -1.7, 1.2, -1.1, 1.1, 2.9, 3.6, L.rp(MH), Vector3(0.6, 0.35, 0.22))
	L.bx(tu, Tu, -2.3, -1.6, -0.9, 0.9, 2.95, 3.5, L.rp(MD))                                                 # bustle
	if _on("reload"):   # autoloader hatch up, the round riding up out of the bustle
		var Tl := _pv(Tu, Vector3(-2.3, 0, 3.5), Vector3.ZERO, 0.0, 1.1 * _lid())
		L.bx(tu, Tl, -2.3, -1.6, -0.8, 0.8, 3.5, 3.58, L.rp(MP))
		L.cylf(tu, Tu, -2.2 + 0.9 * _load(), -1.4 + 0.9 * _load(), 0.14, 3.62 - 0.3 * _load(), L.rp(OCHRE), 6)
	L.bx(tu, Tu, 1.0, 1.7, -0.4, 0.4, 2.95, 3.5, L.rp(MD), Vector3(0.1, 0.05, 0.05))                          # mantlet
	L.cylf(tu, Tg, 1.7, 3.6, 0.26, 3.22, L.rp(MP), 8)                                                        # sleeve
	L.cylf(tu, Tg, 3.6, 5.6, 0.17, 3.22, L.rp(DARK), 8)
	L.cylf(tu, Tg, 5.6, 6.1, 0.26, 3.22, L.rp(MD), 8)                                                        # muzzle brake
	L.ring(tu, Tg, 2.6, 3.22, 0.26, MD, 10)
	_flash(tu, Tu, Vector3(6.15, 0.0, 3.22), Vector3(1, 0, 0), 0.9)
	L.cylf(tu, Tu, 1.7, 2.9, 0.06, 3.3, L.rp(DARK), 5, {}, -1.0, 0.62)                                       # coax
	L.bx(tu, Tu, -0.5, 0.3, 0.5, 1.0, 3.6, 3.95, L.rp(MD))                                                   # sight
	_eye(tu, Tu, Vector3(0.31, 0.75, 3.8), Vector3(1, 0, 0), 2)
	var Tr := _pv(Tu, Vector3(-0.9, -0.5, 3.7), Vector3.ZERO, -0.5 * _wvs("idle", 0.4))                      # roof gun sweeps on its own
	L.cylz(tu, Tr, -0.9, -0.5, 3.6, 3.8, 0.3, L.rp(MD), 8)                                                   # roof gun
	L.cylf(tu, Tr, -0.9, 0.5, 0.05, 3.88, L.rp(DARK), 5, {}, -1.0, -0.5)
	L.rod(tu, Tu, Vector3(-2.0, 0.7, 3.5), Vector3(-2.2 - 0.3 * (_wvs("move", 0.0, 2.0) + _wvs("idle", 0.5)), 0.7, 5.2), 0.025, L.rp(STEEL), 3)
	M.dline(tu, Tu, Vector3(-1.6, 1.11, 3.2), Vector3(1.0, 1.11, 3.2), CYAN, Vector3(0, 1, 0))
	V._team(tu, Tu, -1.4, -0.4, 0.5, 3.62)


## M-14 Enforcer: the Machine's line soldier. See _humanoid. Black frame, gunmetal plate, one red eye, a two-tube
## launcher on the left shoulder and a data aerial.
static func enforcer(S: Array, T: Dictionary) -> void:
	_humanoid(S, T, [Color8(72, 76, 90), Color8(42, 44, 54), Color8(124, 128, 142), Color8(84, 88, 104), Color8(110, 114, 128), Color8(60, 62, 72), EYE], true)


## M-15 Colossus: two-legged heavy weapons walker. The body is a gun house on a hip ring, so it can turn all the way
## round while the legs keep walking. Each leg is a hip drive, an armoured thigh, a knee that bends backward (it
## folds to squat the hull behind cover) and a wide two-toed foot, with a hydraulic ram behind each joint. Twin
## cannon on the right, a missile pod on the left, a point-defence gun and radiator on top.
static func colossus(S: Array, T: Dictionary) -> void:
	# ANIM12: a heavy biped walk with backward-bending knees (the gait of a large bird: the foot planted 62 % of the
	# cycle, the knee folding further as the leg swings through, the hull heaving twice a cycle and rolling over the
	# planted foot). Fire: the twin cannon run back in their housing, the hull rocks back on its knees. Reload: the
	# ammunition hatch on the cannon housing lifts and the next clip goes in. Idle: weight shift, gun house sweeping
	# on its hip ring, the point-defence gun hunting.
	var am := _amp()
	var t := _tt()
	var d := Vector3.ZERO
	var bp := 0.0
	var br := 0.0
	var gyaw := 0.18 * _wvs("idle")
	match String(A.get("set", "")):
		"idle":
			br = 0.025 * _wv(0.25)
			d.z = -0.06 * absf(_wv(0.25))
		"move":   # MOTION12: lowest at double support, highest over the stance leg, rolling and shifting onto it
			d.z = -0.14 * am * cos(TAU * 2.0 * (t - 0.06))
			br = 0.04 * am * sin(TAU * (t - 0.06))
			d.y = -0.12 * am * sin(TAU * (t - 0.06))
			bp = -0.03 * am
		"fire":
			d.x = -0.15 * _kick()
			bp = 0.045 * _rock()
			d.z = -0.1 * _kick()
		"reload":
			d.z = -0.12 * am
		"turn_l":
			br = -0.05 * am
			gyaw = 0.28 * am
		"turn_r":
			br = 0.05 * am
			gyaw = -0.28 * am
	var Tb := _pv(T, Vector3(0, 0, 3.3), d, 0.0, bp, br)
	for s: float in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		var hip := Vector3(0.2, s * 1.55, 3.3)
		var knee := Vector3(-0.9, s * 1.6, 2.0)
		var ank := Vector3(0.1, s * 1.6, 0.6)
		var h1 := _at(Tb, T, hip)
		var kf := _leg(hip, knee, ank, h1, ank + _gait12(0.5 if s > 0.0 else 0.0, 0.62, 1.8, 0.6, ank))
		var Tth := _seg(T, hip, knee, h1, kf[0])
		var Tsh := _seg(T, knee, ank, kf[0], kf[1])
		var Tft := _pv(T, Vector3.ZERO, (kf[1] as Vector3) - ank)
		L.bx(lg, Tft, -0.9, 1.3, s * 1.6 - 0.7, s * 1.6 + 0.7, 0.0, 0.5, L.rp(MD), Vector3(0.3, 0.1, 0.1))     # foot
		for q: float in [-0.36, 0.36]:
			L.bx(lg, Tft, 1.2, 1.9, s * 1.6 + q - 0.28, s * 1.6 + q + 0.28, 0.0, 0.38, L.rp(MH), Vector3(0.25, 0.0, 0.1))   # toes
		L.bx(lg, Tft, -1.3, -0.8, s * 1.6 - 0.3, s * 1.6 + 0.3, 0.0, 0.3, L.rp(MH))                           # heel spur
		L.cylr(lg, Tft, ank.x, ank.z, s * 1.6 - 0.5, s * 1.6 + 0.5, 0.36, L.rp(MH), 8)                        # ankle
		L.beam(lg, Tsh, ank, knee, 0.7, 0.75, L.rp(MD))                                                       # shin
		L.beam(lg, Tsh, ank + Vector3(0.42, 0, 0.15), knee + Vector3(0.5, 0, -0.1), 0.86, 0.2, L.rp(MP))      # shin plate
		L.rod(lg, Tsh, ank + Vector3(-0.55, 0, 0.1), knee + Vector3(-0.2, 0, -0.5), 0.09, L.rp(STEEL), 5)     # ram
		L.cylr(lg, Tsh, knee.x, knee.z, s * 1.6 - 0.56, s * 1.6 + 0.56, 0.48, L.rp(MH), 10)                   # knee
		L.beam(lg, Tth, knee, hip, 0.9, 0.95, L.rp(MD))                                                       # thigh
		L.bx(lg, Tth, -0.9, 0.5, s * 2.12, s * 2.26, 2.1, 3.5, L.rp(MP), Vector3(0.2, 0.0, 0.2))               # thigh plate
		M.dline(lg, Tth, Vector3(-0.6, s * 2.27, 2.5), Vector3(0.2, s * 2.27, 3.2), CYAN, Vector3(0, s, 0))
		L.rod(lg, Tth, knee + Vector3(0.6, 0, 0.2), hip + Vector3(0.7, 0, -0.1), 0.1, L.rp(STEEL), 5)
		L.cylr(lg, Tth, hip.x, hip.z, s * 1.0, s * 2.2, 0.62, L.rp(MH), 10)                                   # hip drive
		M.dpx(lg, Tth, Vector3(hip.x, s * 2.22, hip.z), EYE, Vector3(0, s, 0))
	var pt := M.part(S, 2)
	L.bx(pt, Tb, -1.0, 1.1, -1.0, 1.0, 2.9, 3.7, L.rp(MD), Vector3(0.2, 0.1, 0.1))                            # pelvis
	L.cylz(pt, Tb, 0.0, 0.0, 3.7, 3.95, 0.95, L.rp(STEEL_D), 12)                                             # hip ring
	var bd := M.part(S, 3)
	var Tg := _pv(Tb, Vector3.ZERO, Vector3.ZERO, gyaw)                                                       # gun house on its hip ring
	L.bx(bd, Tg, -2.3, 1.7, -1.6, 1.6, 3.95, 5.5, L.rp(MH), Vector3(0.5, 0.25, 0.3))                          # gun house
	L.bx(bd, Tg, 1.5, 2.5, -1.1, 1.1, 4.1, 5.0, L.rp(MP), Vector3(0.5, 0.2, 0.25))                            # nose
	M.dpoly(bd, Tg, [Vector3(2.51, -0.7, 4.5), Vector3(2.51, 0.7, 4.5), Vector3(2.4, 0.7, 4.75), Vector3(2.4, -0.7, 4.75)], Color8(18, 20, 26), Vector3(1, 0, 0.3))
	_eye(bd, Tg, Vector3(2.5, 0.0, 4.62), Vector3(1, 0, 0.3), 5)
	L.bx(bd, Tg, -2.9, -2.2, -1.2, 1.2, 4.2, 5.3, L.rp(MD))                                                  # engine pack
	for i in 5:
		M.dline(bd, Tg, Vector3(-2.91, -1.0, 4.35 + i * 0.2), Vector3(-2.91, 1.0, 4.35 + i * 0.2), Color8(90, 94, 104), Vector3(-1, 0, 0))
	M.dpoly(bd, Tg, [Vector3(-1.9, -0.9, 5.51), Vector3(-0.6, -0.9, 5.51), Vector3(-0.6, 0.9, 5.51), Vector3(-1.9, 0.9, 5.51)], Color8(22, 24, 30), Vector3(0, 0, 1))   # radiator
	for i in 4:
		M.dline(bd, Tg, Vector3(-1.75 + i * 0.35, -0.85, 5.52), Vector3(-1.75 + i * 0.35, 0.85, 5.52), MP, Vector3(0, 0, 1))
	# right side: twin cannon, firing one after the other
	L.bx(bd, Tg, -1.2, 1.2, -2.35, -1.6, 4.25, 5.15, L.rp(MP), Vector3(0.2, 0.05, 0.1))
	if _on("reload"):   # ammunition hatch on the housing up, the clip going in
		var Tl := _pv(Tg, Vector3(0.0, -1.6, 5.15), Vector3.ZERO, 0.0, 0.0, 1.2 * _lid())
		L.bx(bd, Tl, -1.0, 1.0, -2.3, -1.6, 5.15, 5.25, L.rp(MD))
		L.bx(bd, Tg, -0.7, 0.5, -2.15, -1.8, 5.25 + 0.8 * (1.0 - _load()), 5.6 + 0.8 * (1.0 - _load()), L.rp(OCHRE))
	for z: float in [4.5, 4.9]:
		var Tc := _pv(Tg, Vector3.ZERO, Vector3(-0.8 * (_kick() if z < 4.7 else 0.5 * _kick()), 0, 0))
		L.cylf(bd, Tc, 1.2, 2.6, 0.2, z, L.rp(MP), 8, {}, -1.0, -1.98)
		L.cylf(bd, Tc, 2.6, 4.9, 0.12, z, L.rp(DARK), 6, {}, -1.0, -1.98)
		L.cylf(bd, Tc, 4.9, 5.3, 0.18, z, L.rp(MD), 6, {}, -1.0, -1.98)
	_flash(bd, Tg, Vector3(5.35, -1.98, 4.5), Vector3(1, 0, 0), 0.8)
	# left side: missile pod
	L.bx(bd, Tg, -1.0, 1.0, 1.6, 2.45, 4.3, 5.3, L.rp(MD), Vector3(0.0, 0.05, 0.05))
	for i in 3:
		for j in 3:
			_fdisc(bd, Tg, Vector3(1.01, 1.76 + i * 0.27, 4.48 + j * 0.3), 0.1, Color8(16, 16, 20), 6)
	M.dline(bd, Tg, Vector3(-0.9, 2.46, 4.8), Vector3(0.9, 2.46, 4.8), CYAN, Vector3(0, 1, 0))
	# roof: point-defence gun, sensor mast, smoke
	var Tp := _pv(Tg, Vector3(0.6, 0.0, 5.6), Vector3.ZERO, 0.6 * _wvs("idle", 0.3) + 0.3 * _wvs("move", 0.1))
	L.cylz(bd, Tg, 0.6, 0.0, 5.5, 5.75, 0.45, L.rp(MD), 8)
	L.bx(bd, Tp, 0.3, 0.9, -0.3, 0.3, 5.75, 6.1, L.rp(MP))
	L.cylf(bd, Tp, 0.9, 2.0, 0.07, 5.92, L.rp(DARK), 5)
	L.rod(bd, Tg, Vector3(-0.3, 1.0, 5.5), Vector3(-0.3, 1.0, 6.6), 0.05, L.rp(MD), 4)
	L.bx(bd, Tg, -0.45, -0.15, 0.85, 1.15, 6.6, 6.9, L.rp(MD))
	_eye(bd, Tg, Vector3(-0.14, 1.0, 6.75), Vector3(1, 0, 0), 2)
	for k in 3:
		L.cylz(bd, Tg, 1.3, -1.2 + k * 0.25, 5.3, 5.65, 0.09, L.rp(DARK), 5)
	V._team(bd, Tg, -0.5, 0.1, 0.45, 5.52)


## M-16 Harvester: salvage collector. It drives onto a battlefield after the fight, cuts wrecks apart and hauls the
## metal home. Front half: a wedge drive unit with no cab, a sensor band, and a toothed push blade that doubles as a
## shear. Middle: a knuckle-boom crane with a grapple claw (the arm of a scrap-yard loader) on a turntable. Rear half:
## an open armoured hopper that tips, shown part full of cut scrap. Six deep-tread hub-motor wheels, two axles under
## the load.
static func harvester(S: Array, T: Dictionary) -> void:
	# ANIM12 (unarmed salvage collector): move: six deep-tread wheels rolling on their own travel, hull pitching,
	# the load in the open hopper jostling, the crane stowed but swaying on its slew bearing. Turn: front axle steers,
	# rear axles track, hull leans out. Idle: the knuckle-boom crane working - slewing, the stick folding, the
	# grapple swinging - with the sensor lamp glowing.
	var am := _amp()
	for f: float in [-2.9, -1.1, 2.6]:
		for s: float in [-1.0, 1.0]:
			var Tw := _pv(T, Vector3(f, s * 1.3, 0.75), Vector3(0, 0, 0.08 * _wvs("move", f * 0.1 + (0.3 if s > 0.0 else 0.0))), _steer(f) if f > 0.0 else 0.0)
			_twheel(S, Tw, f, s * 1.3, 0.75, 0.55, 12, -_roll12(TAU / 12.0))
	var Tb := _hull(T, Vector3(0, 0, 1.2), 1.0)
	var pt := M.part(S, 1)
	L.bx(pt, Tb, -4.0, 3.9, -1.05, 1.05, 0.7, 1.6, L.rp(MD), Vector3(0.3, 0.1, 0.0))                           # chassis
	# hopper
	L.bx(pt, Tb, -4.2, 0.5, -1.5, 1.5, 1.5, 1.7, L.rp(MD))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -4.2, 0.5, s * 1.5 - 0.1, s * 1.5 + 0.1, 1.7, 2.9, L.rp(MH), Vector3(0.0, 0.0, 0.0))
		for i in 5:
			L.bx(pt, Tb, -4.0 + i * 1.05, -3.85 + i * 1.05, s * 1.62 - 0.05, s * 1.62 + 0.05, 1.6, 2.95, L.rp(MP))  # ribs
		for i in 7:
			M.dline(pt, Tb, Vector3(-4.1 + i * 0.65, s * 1.68, 1.62), Vector3(-3.8 + i * 0.65, s * 1.68, 1.62), OCHRE, Vector3(0, s, 0))
	L.bx(pt, Tb, -4.3, -4.1, -1.5, 1.5, 1.7, 2.75, L.rp(MP))                                                 # tailgate
	L.bx(pt, Tb, 0.4, 0.6, -1.5, 1.5, 1.7, 3.1, L.rp(MH))                                                    # bulkhead
	L.rod(pt, Tb, Vector3(0.3, 0.0, 1.5), Vector3(-1.2, 0.0, 1.0), 0.1, L.rp(STEEL), 5)                      # tip ram
	# scrap load: each piece jolts on its own as the hull rides over the ground
	var sc := M.part(S, 2)
	var cols := [Color8(120, 84, 60), Color8(96, 98, 96), Color8(140, 110, 70), Color8(70, 74, 80), Color8(150, 150, 142)]
	var k := 0
	for f: float in [-3.6, -2.7, -1.8, -0.9, -0.1]:
		for r: float in [-0.9, 0.0, 0.9]:
			var h := 0.25 + 0.2 * float((k * 7) % 4)
			var Tj := _pv(Tb, Vector3(f, r, 2.0), Vector3(0, 0, 0.12 * absf(_wvs("move", k * 0.37))), 0.0, 0.0, 0.12 * _wvs("move", k * 0.21))
			L.bx(sc, Tj, f - 0.4, f + 0.35, r - 0.4, r + 0.38, 1.7, 2.2 + h, L.rp(cols[k % 5]), Vector3(0.05 * (k % 3), 0.04 * (k % 2), 0.05))
			k += 1
	L.beam(sc, Tb, Vector3(-3.4, -0.6, 2.7), Vector3(-1.2, 0.5, 3.1), 0.12, 0.12, L.rp(Color8(96, 98, 96)))   # bent girder
	L.cylf(sc, Tb, -2.6, -1.4, 0.2, 3.0, L.rp(Color8(70, 74, 80)), 6, {}, -1.0, -0.5)                         # gun tube
	L.beam(sc, Tb, Vector3(-0.8, 0.9, 2.6), Vector3(-2.6, 0.2, 2.95), 0.5, 0.06, L.rp(Color8(120, 84, 60)))  # plate
	# drive unit
	var cb := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		M.prism(cb, Tb, [Vector3(0.6, s * 1.5, 1.5), Vector3(3.7, s * 1.5, 1.5), Vector3(4.3, s * 1.2, 1.9), Vector3(3.5, s * 1.2, 2.8),
			Vector3(0.6, s * 1.3, 3.0)], Vector3(0, -s * 1.3, 0), L.rp(MH))
		M.dpoly(cb, Tb, [Vector3(1.0, s * 1.5, 1.75), Vector3(2.6, s * 1.5, 1.75), Vector3(3.1, s * 1.32, 2.55), Vector3(1.1, s * 1.36, 2.7)], Color8(48, 52, 62), Vector3(0, s, 0.2))
		M.dline(cb, Tb, Vector3(1.1, s * 1.5, 1.9), Vector3(2.7, s * 1.5, 1.9), CYAN, Vector3(0, s, 0))
	M.dpoly(cb, Tb, [Vector3(4.2, -0.9, 2.0), Vector3(4.2, 0.9, 2.0), Vector3(3.7, 0.9, 2.6), Vector3(3.7, -0.9, 2.6)], Color8(18, 20, 26), Vector3(1, 0, 0.6))
	_eye(cb, Tb, Vector3(3.97, 0.0, 2.3), Vector3(1, 0, 0.6), 6)
	# push blade and shear
	L.rod(cb, Tb, Vector3(3.6, -0.9, 1.0), Vector3(4.7, -0.9, 0.8), 0.1, L.rp(STEEL_D), 5)
	L.rod(cb, Tb, Vector3(3.6, 0.9, 1.0), Vector3(4.7, 0.9, 0.8), 0.1, L.rp(STEEL_D), 5)
	L.bx(cb, Tb, 4.6, 4.9, -1.7, 1.7, 0.25, 1.45, L.rp(STEEL_D), Vector3(0.1, 0.0, 0.1))
	for i in 8:
		L.bx(cb, Tb, 4.9, 5.15, -1.6 + i * 0.44, -1.4 + i * 0.44, 0.25, 0.5, L.rp(STEEL))                    # teeth
	for i in 6:
		M.dline(cb, Tb, Vector3(4.91, -1.6 + i * 0.6, 1.3), Vector3(4.91, -1.3 + i * 0.6, 1.3), OCHRE, Vector3(1, 0, 0))
	# crane: slew on the turntable, boom about its foot, stick about the boom tip, grapple hanging plumb
	var slew := 0.3 * _wvs("idle") + 0.08 * _wvs("move", 0.2) + (0.15 * am if _on("turn_l") else 0.0) - (0.15 * am if _on("turn_r") else 0.0)
	var arm := M.part(S, 3)
	var Ts := _pv(Tb, Vector3(1.6, 0.0, 3.3), Vector3.ZERO, slew)
	var Tbm := _pv(Ts, Vector3(1.6, 0.0, 3.7), Vector3.ZERO, 0.0, 0.12 * _wvs("idle", 0.25))
	var Tst := _pv(Tbm, Vector3(-0.4, -0.6, 5.6), Vector3.ZERO, 0.0, -0.3 * _wvs("idle", 0.25))
	var Tgr := _pv(Tst, Vector3(-2.2, -1.2, 4.6), Vector3.ZERO, 0.0, 0.25 * _wvs("idle", 0.5) + 0.2 * _wvs("move", 0.5), 0.25 * _wvs("move", 0.0))
	L.cylz(arm, Tb, 1.6, 0.0, 2.95, 3.3, 0.55, L.rp(MD), 10)
	L.bx(arm, Ts, 1.2, 2.0, -0.35, 0.35, 3.3, 3.8, L.rp(MP))
	L.beam(arm, Tbm, Vector3(1.6, 0.0, 3.7), Vector3(-0.4, -0.6, 5.6), 0.34, 0.4, L.rp(OCHRE))                 # main boom
	L.rod(arm, Ts, Vector3(1.9, 0.0, 3.6), _at(Tbm, Ts, Vector3(0.5, -0.4, 4.9)), 0.08, L.rp(STEEL), 5)
	L.cylr(arm, Tbm, -0.4, 5.6, -0.85, -0.35, 0.24, L.rp(MD), 8)
	L.beam(arm, Tst, Vector3(-0.4, -0.6, 5.6), Vector3(-2.2, -1.2, 4.6), 0.26, 0.3, L.rp(OCHRE))               # stick
	L.rod(arm, Tgr, Vector3(-2.2, -1.2, 4.6), Vector3(-2.2, -1.2, 4.1), 0.06, L.rp(STEEL), 4)
	L.cylz(arm, Tgr, -2.2, -1.2, 3.95, 4.15, 0.2, L.rp(MD), 6)
	for a: float in [0.0, 1.57, 3.14, 4.71]:
		L.rod(arm, Tgr, Vector3(-2.2, -1.2, 4.0), Vector3(-2.2 + cos(a) * 0.5, -1.2 + sin(a) * 0.5, 3.75), 0.04, L.rp(STEEL_D), 4)
		L.rod(arm, Tgr, Vector3(-2.2 + cos(a) * 0.5, -1.2 + sin(a) * 0.5, 3.75), Vector3(-2.2 + cos(a) * 0.25, -1.2 + sin(a) * 0.25, 3.35), 0.04, L.rp(STEEL_D), 4)
	L.bx(arm, Tgr, -2.5, -1.9, -1.45, -0.95, 3.4, 3.7, L.rp(Color8(120, 84, 60)))                             # chunk in the grapple
	M.dpx(arm, Ts, Vector3(2.01, 0.0, 3.6), EYE, Vector3(1, 0, 0))
	L.rod(arm, Tb, Vector3(0.9, 1.2, 3.0), Vector3(0.8 - 0.3 * (_wvs("move", 0.3) + _wvs("idle", 0.6)), 1.2, 4.8), 0.02, L.rp(STEEL), 3)


# ------------------------------------------------------------------ Modern Human
## AH-01 Sentinel: squad gun drone, 2.4 m across the rotors (drawn here at a quarter of that and scaled up). A flat wedge body,
## four folding arms with open two-blade propellers and a pointed motor cap, a light gun and its drum slung under
## the body, a camera in the nose and drop legs on the front arms.
static func sentinel(S: Array, T: Dictionary) -> void:
	# ANIM12: four open two-blade props spinning (diagonal pairs turning opposite ways); the nose camera looking
	# round; fire: the slung light gun recoils and flashes; reload: the gun tilts down and the drum is swapped.
	var pt := M.part(S, 1)
	M.loft(pt, T, [[-0.2, V._ell(0.05, 0.02, 0.03, 6)], [-0.05, V._ell(0.08, 0.02, 0.045, 6)], [0.12, V._ell(0.07, 0.01, 0.04, 6)], [0.2, V._ell(0.03, 0.0, 0.02, 6)]], L.rp(HD))
	M.dpx(pt, _pv(T, Vector3(0.15, 0, 0), Vector3.ZERO, 0.5 * _wvs("idle")), Vector3(0.2, 0.0, 0.0), Color8(255, 80, 70), Vector3(1, 0, 0))
	for sf: float in [-1.0, 1.0]:
		for sr: float in [-1.0, 1.0]:
			var c := Vector3(sf * 0.17, sr * 0.24, 0.04)
			L.beam(pt, T, Vector3(sf * 0.06, sr * 0.06, 0.02), c, 0.035, 0.025, L.rp(HH))
			L.cylz(pt, T, c.x, c.y, 0.03, 0.09, 0.03, L.rp(DARK), 6, {}, 0.012)
			if not _sl(pt, T, c + Vector3(0, 0, 0.07), 0.13, 4, sf * sr):
				V._rotor(pt, T, c + Vector3(0, 0, 0.07), 0.13, 0.4 + sf * sr * _spin(PI * 0.5, 0.7))
			if sf > 0.0:
				L.rod(pt, T, c + Vector3(0, sr * 0.04, 0.0), c + Vector3(0, sr * 0.05, -0.14), 0.01, L.rp(DARK), 3)
	var Tg := _pv(T, Vector3(0.0, 0.0, -0.07), Vector3(-0.025 * _kick(), 0, 0), 0.3 * _wvs("idle", 0.3), -0.5 * _lid() + 0.12 * _kick())
	L.bx(pt, Tg, -0.06, 0.06, -0.035, 0.035, -0.1, -0.03, L.rp(DARK))                                         # gun cradle
	L.cylf(pt, Tg, 0.06, 0.26, 0.016, -0.065, L.rp(DARK), 5)
	L.cylf(pt, Tg, 0.06, 0.2, 0.01, -0.095, L.rp(DARK), 4)
	_flash(pt, Tg, Vector3(0.27, 0.0, -0.065), Vector3(1, 0, 0), 0.08)
	L.cylz(pt, _pv(Tg, Vector3.ZERO, Vector3(-0.03, 0.0, -0.12) * (1.0 - _load())), -0.04, 0.05, -0.12, -0.04, 0.04, L.rp(Color8(50, 52, 54)), 6)   # drum
	V._team(pt, T, -0.1, 0.02, 0.04, 0.066)


## AH-02 Overlord: heavy gunship built the way a real one would be: a tiltrotor. A deep armoured fuselage with a
## glazed flight deck, a high wing with a big tilting proprotor on each tip (up to hover and land anywhere, forward
## to cruise), a twin-fin tail over a loading ramp, and wheeled gear in the sponsons. Weapons: a rotary cannon in a
## chin turret, a howitzer and two autocannon firing out of the left side as it circles (the AC-130's method), and
## missiles on stub pylons. A sensor ball under the nose and a refuelling probe.
static func overlord(S: Array, T: Dictionary) -> void:
	# ANIM12: a tiltrotor. The proprotors turn (a third of a turn of the three-blade disc every two frames, the two
	# turning opposite ways); hovering, the nacelles stand up and trim; in forward flight they tilt forward toward
	# the airplane mode, as on the V-22. Fire: the side-firing howitzer recoils inboard along its own axis, flash
	# and smoke off the left side (the gunship's pylon-turn method). Reload: the howitzer is run in through its port
	# and the next round comes up from the rack. Idle: the chin turret and sensor ball searching.
	var pt := M.part(S, 1)
	var h: Array = L.rp(HH)
	var am := _amp()
	M.loft(pt, T, [[-7.4, V._ell(0.3, 1.5, 0.3, 6)], [-4.6, V._ell(1.05, 0.9, 0.95, 6)], [-1.0, V._ell(1.45, 0.5, 1.3, 6)], [3.2, V._ell(1.45, 0.45, 1.25, 6)],
		[5.4, V._ell(1.1, 0.25, 0.9, 6)], [6.8, V._ell(0.35, -0.05, 0.3, 6)]], h)
	var tilt := 0.07 * _wvs("idle", 0.25)
	if _on("move"):
		tilt = -0.6 * am
	for s: float in [-1.0, 1.0]:
		L.glass(pt, T, Vector3(4.2, s * 0.08, 1.6), Vector3(5.5, s * 0.08, 1.12), Vector3(5.7, s * 0.75, 0.85), Vector3(4.3, s * 0.95, 1.3), Vector3(0.4, s * 0.3, 1))
		L.glass(pt, T, Vector3(4.3, s * 1.0, 1.25), Vector3(5.7, s * 0.8, 0.8), Vector3(5.8, s * 1.02, 0.35), Vector3(4.4, s * 1.3, 0.7), Vector3(0.2, s, 0.4))
		# sponson with gear and a stub pylon
		L.bx(pt, T, -2.4, 1.6, s * 1.3, s * 2.1, -0.85, 0.05, L.rp(HD), Vector3(0.4, 0.1, 0.1))
		_plate(pt, T, [Vector3(1.0, s * 2.0, -0.2), Vector3(-0.6, s * 2.0, -0.2), Vector3(-0.4, s * 3.6, -0.2), Vector3(0.6, s * 3.6, -0.2)], 0.14, L.rp(HP))
		for q: float in [2.5, 3.0, 3.5]:
			L.cylf(pt, T, -0.7, 1.0, 0.09, -0.48, L.rp(PALE), 5, {}, 0.03, s * q)                           # missiles
		# high wing, nacelle and proprotor
		_plate(pt, T, [Vector3(1.5, s * 0.6, 1.95), Vector3(-0.7, s * 0.6, 1.95), Vector3(-0.2, s * 6.6, 1.95), Vector3(1.1, s * 6.6, 1.95)], 0.26, L.rp(HP))
		var Tn := _pv(T, Vector3(0.45, s * 6.9, 1.85), Vector3.ZERO, 0.0, tilt)
		L.cylz(pt, Tn, 0.45, s * 6.9, 1.2, 3.1, 0.6, L.rp(HD), 10, {}, 0.45)                                # nacelle, tilted up
		L.cylz(pt, Tn, 0.45, s * 6.9, 3.1, 3.5, 0.3, L.rp(DARK), 8, {}, 0.12)                               # spinner
		L.cylr(pt, T, 0.45, 1.85, s * 6.3, s * 6.6, 0.4, L.rp(HP), 8)                                       # tilt collar
		M.dpoly(pt, Tn, [Vector3(1.06, s * 6.7, 1.5), Vector3(1.06, s * 7.1, 1.5), Vector3(1.06, s * 7.1, 2.0), Vector3(1.06, s * 6.7, 2.0)], Color8(18, 18, 22), Vector3(1, 0, 0))
		M.dpx(pt, Tn, Vector3(0.45, s * 6.9, 1.18), AMBER, Vector3(0, 0, -1))
		if not _sl(pt, Tn, Vector3(0.45, s * 6.9, 3.4), 3.6, 3, s):
			V._rotor3(pt, Tn, Vector3(0.45, s * 6.9, 3.4), 3.6, s * (0.4 + _spin(TAU / 3.0, 0.8)))
		# tail: tailplane and fin
		_plate(pt, T, [Vector3(-6.0, s * 0.2, 1.75), Vector3(-7.3, s * 0.2, 1.75), Vector3(-7.5, s * 2.5, 1.75), Vector3(-6.6, s * 2.5, 1.75)], 0.14, L.rp(HP))
		M.prism(pt, T, [Vector3(-6.5, s * 2.45, 1.2), Vector3(-7.6, s * 2.45, 1.2), Vector3(-8.1, s * 2.45, 3.1), Vector3(-7.4, s * 2.45, 3.1)], Vector3(0, s * 0.12, 0), h)
		for i in 5:
			M.dpx(pt, T, Vector3(2.6 - i * 0.9, s * 1.47, 0.9), Color8(40, 62, 74), Vector3(0, s, 0.2))     # cabin windows
	# left-side guns
	M.dpoly(pt, T, [Vector3(-2.6, 1.47, 0.0), Vector3(-0.9, 1.47, 0.0), Vector3(-0.9, 1.47, 1.0), Vector3(-2.6, 1.47, 1.0)], Color8(20, 22, 24), Vector3(0, 1, 0))
	var Th := _pv(T, Vector3.ZERO, Vector3(0, -0.9 * _kick() - 1.6 * _lid(), 0))
	L.cylr(pt, Th, -1.75, 0.5, 1.4, 2.4, 0.26, L.rp(HD), 8)
	L.cylr(pt, Th, -1.75, 0.5, 2.4, 4.2, 0.15, L.rp(DARK), 8)                                               # howitzer
	L.cylr(pt, Th, -1.75, 0.5, 4.2, 4.5, 0.22, L.rp(HD), 8)
	_flash(pt, T, Vector3(-1.75, 4.6, 0.5), Vector3(0, 1, 0), 0.9)
	if _on("reload"):
		L.cylr(pt, T, -2.3 + 0.4 * _load(), 0.5, 0.5, 1.5 + 0.4 * _load(), 0.16, L.rp(OCHRE), 6)
	for f: float in [1.9, 3.0]:
		M.dpoly(pt, T, [Vector3(f - 0.3, 1.47, 0.2), Vector3(f + 0.3, 1.47, 0.2), Vector3(f + 0.3, 1.47, 0.7), Vector3(f - 0.3, 1.47, 0.7)], Color8(20, 22, 24), Vector3(0, 1, 0))
		L.cylr(pt, _pv(T, Vector3.ZERO, Vector3(0, -0.3 * _kick(), 0)), f, 0.45, 1.4, 3.0, 0.08, L.rp(DARK), 6)   # autocannon
	# chin turret, sensor ball, probe
	var Tc := _pv(T, Vector3(4.4, 0.0, -0.9), Vector3.ZERO, 0.5 * _wvs("idle"))
	L.cylz(pt, Tc, 4.4, 0.0, -1.15, -0.6, 0.45, L.rp(HD), 8)
	L.cylf(pt, Tc, 4.4, 6.6, 0.11, -0.95, L.rp(DARK), 6)
	L.ring(pt, Tc, 5.6, -0.95, 0.11, STEEL, 8)
	var Tsb := _pv(T, Vector3(6.0, 0.0, -0.55), Vector3.ZERO, -0.6 * _wvs("idle", 0.4))
	L.cylz(pt, Tsb, 6.0, 0.0, -0.75, -0.35, 0.26, L.rp(DARK), 8)
	M.dpx(pt, Tsb, Vector3(6.27, 0.0, -0.55), LENS, Vector3(1, 0, 0))
	L.rod(pt, T, Vector3(5.6, -0.9, 0.3), Vector3(8.2, -0.9, 0.2), 0.05, L.rp(STEEL_D), 4)
	# engines' exhaust on the wing root, aerials, ramp seam
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -0.6, 1.2, s * 0.5, s * 1.1, 1.95, 2.3, L.rp(HD), Vector3(0.3, 0.1, 0.1))
		M.dpx(pt, T, Vector3(-0.62, s * 0.8, 2.1), AMBER, Vector3(-1, 0, 0))
		if not _rest():   # turboshaft exhaust haze off the wing root
			var c := Vector3(-1.2 - 0.5 * _tt(), s * 0.8, 2.3 + 0.3 * _tt())
			M.dpoly(pt, T, [c + Vector3(-0.4, -0.2, 0), c + Vector3(0.1, -0.25, 0.2), c + Vector3(0.4, 0.2, 0), c + Vector3(-0.1, 0.25, -0.15)], Color(0.4, 0.4, 0.4, 0.55))
	L.rod(pt, T, Vector3(2.4, 0.0, 1.75), Vector3(2.2, 0.0, 2.5), 0.03, L.rp(STEEL), 3)
	M.dline(pt, T, Vector3(-4.6, -0.9, 0.3), Vector3(-4.6, 0.9, 0.3), HD, Vector3(-0.3, 0, -1))
	V._team(pt, T, -3.6, -2.4, 0.6, 1.72)
	for s: float in [-1.0, 1.0]:
		V._team(pt, T, 0.0, 0.9, 0.5, 1.96, s * 4.2)


## AH-03 Falcon: crewed air-superiority fighter in the F-22 line: trapezoid wings and tailplanes with matching edge
## angles, two outward-leaning fins, side intakes, two engines with flat nozzles, one pilot under a bubble canopy.
static func falcon(S: Array, T: Dictionary) -> void:
	# ANIM12: twin engine plumes (afterburner length in forward flight), all-moving tailplanes working, the round
	# ejected from the side bay and lit / the side bay open with the next round on its trapeze.
	var pt := M.part(S, 1)
	var h: Array = L.rp(HP)
	M.loft(pt, T, [[-6.2, V._ell(0.9, 0.2, 0.45)], [-2.0, V._ell(1.3, 0.2, 0.6)], [2.0, V._ell(1.0, 0.15, 0.6)], [5.2, V._ell(0.45, 0.05, 0.4)], [7.2, V._ell(0.04, 0.0, 0.04)]], h)
	for s: float in [-1.0, 1.0]:
		_plate(pt, T, [Vector3(2.4, s * 1.0, 0.3), Vector3(-1.6, s * 4.9, 0.3), Vector3(-3.2, s * 4.9, 0.3), Vector3(-3.6, s * 1.0, 0.3)], 0.2, L.rp(HH))
		var Ts := _pv(T, Vector3(-5.6, s * 1.5, 0.3), Vector3.ZERO, 0.0, 0.2 * (_wvs("move", 0.0 if s > 0.0 else 0.5) + _wvs("idle", 0.25)))
		_plate(pt, Ts, [Vector3(-4.2, s * 1.0, 0.3), Vector3(-6.0, s * 3.2, 0.3), Vector3(-7.0, s * 3.2, 0.3), Vector3(-6.4, s * 1.0, 0.3)], 0.14, L.rp(HH))
		M.prism(pt, T, [Vector3(-3.4, s * 1.0, 0.6), Vector3(-5.6, s * 1.0, 0.6), Vector3(-6.4, s * 1.9, 2.5), Vector3(-5.4, s * 1.9, 2.5)], Vector3(0, s * 0.1, 0), h)
		M.dpoly(pt, T, [Vector3(2.6, s * 0.75, -0.2), Vector3(2.6, s * 1.25, -0.2), Vector3(2.6, s * 1.2, 0.35), Vector3(2.6, s * 0.8, 0.35)], Color8(22, 22, 24), Vector3(1, 0, 0))
		L.bx(pt, T, -6.8, -6.1, s * 0.5 - 0.35, s * 0.5 + 0.35, -0.05, 0.4, L.rp(DARK))
		M.dpx(pt, T, Vector3(-6.82, s * 0.5, 0.18), AMBER, Vector3(-1, 0, 0))
		V._team(pt, T, -2.4, -1.4, 0.4, 0.32, s * 3.4)
	_jet(pt, T, [[Vector3(-6.85, 0.5, 0.18), 0.3], [Vector3(-6.85, -0.5, 0.18), 0.3]], Vector3(1.6, 1.1, -0.1), 2.4, 1.0)
	M.loft(pt, T, [[2.6, V._ell(0.3, 0.6, 0.2)], [3.8, V._ell(0.42, 0.72, 0.36)], [5.0, V._ell(0.2, 0.5, 0.15)]], L.rp(GLASS), {"edge": false})


## AH-04 Tempest: crewed delta interceptor after the tailless deltas (Mirage line) and the big-delta shape shown for
## the GCAP fighter: one large cropped delta wing for speed and fuel, no tailplane, two wide-set V fins, two engines,
## a pilot. Bigger and smoother than the Machine's Raptor, and no foreplanes.
static func tempest(S: Array, T: Dictionary) -> void:
	# ANIM12: twin plumes, the delta's trailing-edge elevons working (pitch and roll together), the round ejected
	# from the belly bay and lit / bay open with the next round on its trapeze.
	var pt := M.part(S, 1)
	var h: Array = L.rp(HP)
	M.loft(pt, T, [[-6.6, V._ell(1.2, 0.2, 0.5)], [-2.0, V._ell(1.4, 0.2, 0.65)], [2.5, V._ell(0.9, 0.15, 0.6)], [5.6, V._ell(0.4, 0.05, 0.36)], [7.4, V._ell(0.04, 0.0, 0.04)]], h)
	for s: float in [-1.0, 1.0]:
		_plate(pt, T, [Vector3(4.0, s * 0.7, 0.3), Vector3(-4.6, s * 5.8, 0.3), Vector3(-6.2, s * 5.8, 0.3), Vector3(-6.4, s * 0.7, 0.3)], 0.22, L.rp(HH))
		M.dline(pt, T, Vector3(-5.3, s * 1.4, 0.32), Vector3(-5.2, s * 5.4, 0.32), HD, Vector3(0, 0, 1))
		if not _rest():   # elevon: the strip aft of the hinge line, deflected
			var Te := _pv(T, Vector3(-5.3, s * 3.4, 0.31), Vector3.ZERO, 0.0, 0.3 * (_wvs("move", 0.0 if s > 0.0 else 0.5) + _wvs("idle", 0.25)) + 0.05)
			_plate(pt, Te, [Vector3(-5.3, s * 1.4, 0.33), Vector3(-5.2, s * 5.4, 0.33), Vector3(-6.2, s * 5.4, 0.33), Vector3(-6.3, s * 1.4, 0.33)], 0.05, L.rp(HD))
		M.prism(pt, T, [Vector3(-4.2, s * 1.5, 0.4), Vector3(-6.2, s * 1.5, 0.4), Vector3(-7.0, s * 3.0, 2.2), Vector3(-6.1, s * 3.0, 2.2)], Vector3(0, s * 0.1, 0), h)
		L.cylf(pt, T, -7.1, -6.5, 0.4, 0.2, L.rp(DARK), 8, {}, -1.0, s * 0.55)
		M.dpx(pt, T, Vector3(-7.12, s * 0.55, 0.2), AMBER, Vector3(-1, 0, 0))
		V._team(pt, T, -3.2, -2.0, 0.5, 0.32, s * 3.2)
	_jet(pt, T, [[Vector3(-7.15, 0.55, 0.2), 0.35], [Vector3(-7.15, -0.55, 0.2), 0.35]], Vector3(1.5, 0.0, -0.35), 2.6, 0.0)
	M.dpoly(pt, T, [Vector3(3.0, -0.5, -0.4), Vector3(3.0, 0.5, -0.4), Vector3(3.0, 0.4, -0.1), Vector3(3.0, -0.4, -0.1)], Color8(22, 22, 24), Vector3(1, 0, 0))
	M.loft(pt, T, [[3.0, V._ell(0.28, 0.6, 0.18)], [4.2, V._ell(0.4, 0.7, 0.34)], [5.4, V._ell(0.18, 0.48, 0.14)]], L.rp(GLASS), {"edge": false})


## AH-05 Panthera: hunting robot built as a big cat, after the owner's 08C picture: a crouched, long-bodied machine
## with a deep chest and narrow waist, a round drive unit at each shoulder and hip with an amber sensor in its hub,
## legs folded under it ready to spring, a broad flat head with ears and amber eyes, and a long segmented tail that
## arches up over its back for balance, with a sensor on the tip. Black body, bright steel plates.
static func panthera(S: Array, T: Dictionary) -> void:
	# ANIM12: a big cat's walk, the four-beat lateral sequence (left hind, left fore, right hind, right fore), each
	# paw planted 65 % of the cycle, shoulders and hips rising and falling out of step, head held level, tail swinging
	# against the stride. Strike (its weapon is the pounce): crouch-and-spring, the body thrown forward and up, fore
	# paws reaching. Recovery: landing low, tail lashing. Idle: breathing, head turning to look, tail tip flicking.
	var BK := Color8(34, 36, 42)
	var SV := Color8(150, 156, 164)
	var am := _amp()
	var t := _tt()
	var d := Vector3.ZERO
	var bp := 0.0
	var br := 0.0
	var byw := 0.0
	match String(A.get("set", "")):
		"idle":
			d.z = 0.025 * _wv()
		"move":   # MOTION12: dips and noses down as each fore paw takes the weight, shifts off the swinging side
			var kk := 0.5 + 0.5 * cos(TAU * 2.0 * (t - 0.25))
			d.z = -0.035 * am * kk
			bp = -0.03 * am * kk
			d.y = -0.03 * am * cos(TAU * t)
			br = 0.03 * am * cos(TAU * t)
		"fire":
			d = Vector3(0.45, 0.0, 0.22) * _kick()
			bp = 0.16 * _kick() - 0.06 * am * (1.0 - _kick())
		"reload":
			d.z = -0.12 * _lid() - 0.03 * am
			bp = -0.05 * _lid()
		"turn_l":
			byw = 0.2 * am
			br = -0.06 * am
		"turn_r":
			byw = -0.2 * am
			br = 0.06 * am
	var Tb := _pv(T, Vector3(0, 0, 0.7), d, byw, bp, br)
	var pt := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		var lead := 0.0 if s > 0.0 else 0.5
		# hind leg: hip, stifle forward, hock back, paw
		var hip := Vector3(-0.62, s * 0.24, 0.74)
		var stf := Vector3(-0.3, s * 0.3, 0.4)
		var hock := Vector3(-0.78, s * 0.3, 0.22)
		var paw := Vector3(-0.62, s * 0.3, 0.05)
		var h1 := _at(Tb, T, hip)
		var pz := [0.0, 0.08]
		if not _rest():
			var pw := paw + _gait12(lead, 0.75, 0.6, 0.16, paw)
			var kf := _leg(hip, stf, hock, h1, hock + (pw - paw))
			stf = kf[0]
			hock = kf[1]
			paw = hock + (paw - Vector3(-0.78, s * 0.3, 0.22))
			pz = [paw.z - 0.05, paw.z + 0.03]
		L.beam(pt, T, h1, stf, 0.15, 0.2, L.rp(BK))
		L.beam(pt, T, stf, hock, 0.1, 0.11, L.rp(SV))
		L.beam(pt, T, hock, paw, 0.08, 0.09, L.rp(BK))
		L.bx(pt, T, paw.x - 0.08, paw.x + 0.2, paw.y - 0.07, paw.y + 0.07, pz[0], pz[1], L.rp(SV), Vector3(0.05, 0.0, 0.02))
		L.cylr(pt, T, stf.x, stf.z, stf.y - 0.07, stf.y + 0.07, 0.07, L.rp(SV), 6)
		# fore leg: shoulder, elbow back, wrist forward, paw reaching
		var shd := Vector3(0.5, s * 0.25, 0.64)
		var elb := Vector3(0.28, s * 0.3, 0.34)
		var wri := Vector3(0.66, s * 0.3, 0.14)
		var fp := Vector3(0.82, s * 0.3, 0.05)
		var s1 := _at(Tb, T, shd)
		var fz := [0.0, 0.08]
		if not _rest():
			var fq := fp + _gait12(lead - 0.25, 0.75, 0.6, 0.18, fp) + Vector3(0.5, 0.0, 0.3) * _kick()
			var ke := _leg(shd, elb, wri, s1, wri + (fq - fp))
			elb = ke[0]
			wri = ke[1]
			fp = wri + (fp - Vector3(0.66, s * 0.3, 0.14))
			fz = [fp.z - 0.05, fp.z + 0.03]
		L.beam(pt, T, s1, elb, 0.14, 0.18, L.rp(BK))
		L.beam(pt, T, elb, wri, 0.09, 0.1, L.rp(SV))
		L.beam(pt, T, wri, fp, 0.08, 0.08, L.rp(BK))
		L.bx(pt, T, fp.x - 0.06, fp.x + 0.22, fp.y - 0.07, fp.y + 0.07, fz[0], fz[1], L.rp(SV), Vector3(0.05, 0.0, 0.02))
		L.cylr(pt, T, elb.x, elb.z, elb.y - 0.07, elb.y + 0.07, 0.07, L.rp(SV), 6)
	var bd := M.part(S, 2)
	M.loft(bd, Tb, [[-0.95, V._ell(0.12, 0.76, 0.12, 6)], [-0.6, V._ell(0.23, 0.76, 0.24, 6)], [-0.1, V._ell(0.16, 0.7, 0.17, 6)], [0.45, V._ell(0.25, 0.66, 0.27, 6)],
		[0.8, V._ell(0.17, 0.62, 0.17, 6)]], L.rp(BK))
	for i in 5:
		L.bx(bd, Tb, -0.5 + i * 0.2, -0.36 + i * 0.2, -0.07, 0.07, 0.9 - i * 0.012, 0.95 - i * 0.012, L.rp(SV))  # spine plates
	for s: float in [-1.0, 1.0]:
		for e: Array in [[-0.62, 0.74, 0.2], [0.5, 0.64, 0.21]]:
			var ff: float = e[0]
			var zz: float = e[1]
			var rr: float = e[2]
			L.cylr(bd, Tb, ff, zz, s * 0.2, s * 0.34, rr, L.rp(SV), 10)                                      # drive unit
			var pts: Array = []
			for k in 8:
				pts.append(Vector3(ff + cos(TAU * k / 8.0) * rr * 0.55, s * 0.345, zz + sin(TAU * k / 8.0) * rr * 0.55))
			M.dpoly(bd, Tb, pts, BK, Vector3(0, s, 0))
			M.dpx(bd, Tb, Vector3(ff, s * 0.35, zz), AMBER, Vector3(0, s, 0))
		M.dline(bd, Tb, Vector3(-0.4, s * 0.2, 0.74), Vector3(0.3, s * 0.24, 0.7), SV, Vector3(0, s, 0.3))
	# neck and head, carried low and forward; the head looks about while standing and into a turn
	M.loft(bd, Tb, [[0.75, V._ell(0.14, 0.62, 0.14, 6)], [1.0, V._ell(0.13, 0.55, 0.12, 6)]], L.rp(BK))
	var Th := _pv(Tb, Vector3(1.0, 0, 0.55), Vector3(0, 0, -0.03 * _wvs("move", 0.1, 2.0)), 0.45 * _wvs("idle") + byw, -0.15 * _lid() + 0.1 * _kick())
	var hd := M.part(S, 3)
	M.loft(hd, Th, [[0.95, V._ell(0.17, 0.54, 0.15, 6)], [1.2, V._ell(0.17, 0.5, 0.13, 6)], [1.4, V._ell(0.1, 0.45, 0.08, 6)], [1.48, V._ell(0.06, 0.43, 0.05, 6)]], L.rp(SV))
	var Tjaw := _pv(Th, Vector3(1.2, 0, 0.4), Vector3.ZERO, 0.0, -0.4 * _kick())                            # jaw opens on the spring
	L.bx(hd, Tjaw, 1.2, 1.46, -0.07, 0.07, 0.34, 0.4, L.rp(BK))                                                # jaw
	for s: float in [-1.0, 1.0]:
		M.prism(hd, Th, [Vector3(1.0, s * 0.1, 0.66), Vector3(1.1, s * 0.1, 0.66), Vector3(1.02, s * 0.17, 0.8)], Vector3(0, s * 0.03, 0), L.rp(BK))   # ear
		M.dline(hd, Th, Vector3(1.27, s * 0.13, 0.54), Vector3(1.35, s * 0.1, 0.52), AMBER, Vector3(0.5, s, 0.6))
		M.dpx(hd, Th, Vector3(1.32, s * 0.11, 0.53), HOT, Vector3(0.5, s, 0.6))
	# tail: segmented, arching up and back over the hips; it swings against the stride and lashes after a spring
	var tl := M.part(S, 2)
	var tp: Array = [Vector3(-0.95, 0, 0.8), Vector3(-1.3, 0, 0.98), Vector3(-1.62, 0, 1.25), Vector3(-1.82, 0, 1.58), Vector3(-1.86, 0, 1.92), Vector3(-1.7, 0, 2.18), Vector3(-1.45, 0, 2.26)]
	var sw := 0.3 * (_wvs("idle", 0.3) + _wvs("move", 0.5) + _lid() * (1.0 if _stage() % 2 == 0 else -1.0))
	if not _rest():
		for i in tp.size():
			var q := float(i) / float(tp.size() - 1)
			tp[i] = (tp[i] as Vector3) + Vector3(0, sw * q * q * 1.4, 0)
	for i in tp.size() - 1:
		L.rod(tl, Tb, tp[i], tp[i + 1], 0.05 - i * 0.005, L.rp(SV if i % 2 == 0 else BK), 5)
	var tip: Vector3 = tp[tp.size() - 1] - Vector3(-1.45, 0, 2.26)
	L.bx(tl, _pv(Tb, Vector3.ZERO, tip), -1.5, -1.36, -0.03, 0.03, 2.2, 2.3, L.rp(BK))
	M.dpx(tl, _pv(Tb, Vector3.ZERO, tip), Vector3(-1.35, 0.0, 2.25), AMBER, Vector3(1, 0, 0))


## AH-06 Bastion: squad gun robot, the low four-wheel machine of the owner's 09B picture. A flat armoured tub between
## four wide knobbly wheels on swing arms, angled guards over each wheel, a sensor ball in the middle, and two gun
## rails over the body: a machine gun on one and a grenade launcher on the other, fed from boxes at the back.
static func bastion(S: Array, T: Dictionary) -> void:
	# ANIM12: four knobbly wheels on swing arms rolling (lugs turning) and riding the ground; skid-steer in a turn
	# (the robot pivots on its wheels, so the hull leans and the wheels stay straight; the guns lead the turn).
	# Fire: the machine gun recoils on its rail, the light hull bucks. Reload: the ammunition box lid lifts and a
	# fresh belt feeds. Idle: the sensor ball and both gun rails scanning.
	var am := _amp()
	for f: float in [-0.62, 0.62]:
		for s: float in [-1.0, 1.0]:
			var Tw := _pv(T, Vector3(f, s * 0.58, 0.3), Vector3(0, 0, 0.05 * _wvs("move", f * 0.4 + (0.3 if s > 0.0 else 0.0))))
			_twheel(S, Tw, f, s * 0.58, 0.3, 0.3, 10, -_roll12(TAU / 6.0), 2)   # CLOSE12: hub marks, half a turn per cycle
	var Tb := _hull(T, Vector3(0, 0, 0.4), 1.4)
	var pt := M.part(S, 1)
	L.bx(pt, Tb, -0.85, 0.9, -0.36, 0.36, 0.2, 0.52, L.rp(HD), Vector3(0.2, 0.06, 0.05))                       # tub
	L.bx(pt, Tb, 0.6, 1.0, -0.3, 0.3, 0.22, 0.42, L.rp(Color8(50, 54, 54)), Vector3(0.15, 0.0, 0.06))          # nose plate
	for f: float in [-0.62, 0.62]:
		for s: float in [-1.0, 1.0]:
			L.beam(pt, Tb, Vector3(f * 0.6, s * 0.34, 0.36), Vector3(f, s * 0.44, 0.3), 0.1, 0.1, L.rp(DARK))
			var sg := signf(f)
			M.prism(pt, Tb, [Vector3(f - 0.3, s * 0.42, 0.62), Vector3(f + 0.3, s * 0.42, 0.62), Vector3(f + sg * 0.46, s * 0.42, 0.4), Vector3(f + sg * 0.1, s * 0.42, 0.7)],
				Vector3(0, s * 0.3, 0), L.rp(HH))                                                           # wheel guard
	var Tsb := _pv(Tb, Vector3(0.05, 0.0, 0.7), Vector3.ZERO, 0.5 * _wvs("idle"))
	L.cylz(pt, Tb, 0.05, 0.0, 0.52, 0.6, 0.2, L.rp(DARK), 8)
	L.cylz(pt, Tsb, 0.05, 0.0, 0.6, 0.82, 0.15, L.rp(Color8(44, 46, 48)), 10, {}, 0.09)                        # sensor ball
	_fdisc(pt, Tsb, Vector3(0.2, 0.0, 0.7), 0.07, Color8(200, 60, 50), 6)
	var gn := M.part(S, 2)
	var lead := (0.25 * am if _on("turn_l") else 0.0) - (0.25 * am if _on("turn_r") else 0.0)
	for s: float in [-1.0, 1.0]:
		var Tr := _pv(Tb, Vector3(-0.4, s * 0.27, 0.85), Vector3.ZERO, 0.25 * _wvs("idle", 0.3 if s > 0.0 else 0.75) + lead, 0.4 * _lid() if s > 0.0 else 0.0)
		var Tk := _pv(Tr, Vector3.ZERO, Vector3(-0.12 * _kick(), 0, 0)) if s > 0.0 else Tr
		L.rod(gn, Tb, Vector3(-0.45, s * 0.22, 0.52), Vector3(-0.4, s * 0.26, 0.82), 0.03, L.rp(DARK), 4)
		L.bx(gn, Tr, -0.7, 0.35, s * 0.27 - 0.07, s * 0.27 + 0.07, 0.8, 0.96, L.rp(HH), Vector3(0.05, 0.0, 0.03))  # gun rail
		if s > 0.0:
			L.cylf(gn, Tk, 0.35, 1.25, 0.03, 0.88, L.rp(DARK), 5, {}, -1.0, s * 0.27)                         # machine gun
			L.cylf(gn, Tk, 0.35, 0.8, 0.05, 0.88, L.rp(Color8(50, 52, 52)), 6, {}, -1.0, s * 0.27)
			_flash(gn, Tr, Vector3(1.28, s * 0.27, 0.88), Vector3(1, 0, 0), 0.2)
		else:
			L.cylf(gn, Tr, 0.35, 0.85, 0.07, 0.88, L.rp(DARK), 6, {}, -1.0, s * 0.27)                         # grenade launcher
		L.bx(gn, Tr, -0.85, -0.5, s * 0.27 - 0.12, s * 0.27 + 0.12, 0.56, 0.86, L.rp(Color8(86, 92, 76)))      # ammunition box
		if _on("reload") and s > 0.0:   # lid up on its rear hinge, belt drawn up into the feed
			var Tl := _pv(Tr, Vector3(-0.85, s * 0.27, 0.87), Vector3.ZERO, 0.0, 1.3 * _lid())
			L.bx(gn, Tl, -0.85, -0.5, s * 0.27 - 0.13, s * 0.27 + 0.13, 0.86, 0.9, L.rp(Color8(110, 118, 96)))
			for i in 4:
				M.dpx(gn, Tr, Vector3(-0.66 + 0.09 * i + 0.09 * _load(), s * 0.27, 0.92 + 0.05 * _load()), AMBER, Vector3(0, 0, 1))
	L.rod(gn, Tb, Vector3(-0.8, 0.0, 0.52), Vector3(-0.86 - 0.15 * (_wvs("move", 0.2) + _wvs("idle", 0.6)), 0.0, 1.5), 0.01, L.rp(STEEL), 3)
	V._team(gn, Tb, -0.3, 0.0, 0.1, 0.53)


## AH-07 Aegis: the human assault robot, modelled on the owner's second picture (2026-12-03, round 7) in the same
## stance: tall, feet wide apart, near leg a little forward, torso square, head turned along the rifle. Charcoal frame,
## grey armour slabs with light edges, orange lights. Parts, top to bottom: a small flat head (brow slab, camera
## block on its right, one orange eye on its left) on a thin cabled neck; a blocky chest with a three-slat lit vent
## and a mesh grille; big layered shoulder guards with a mesh top and a lit side panel over ringed shoulder drives;
## bulky plated forearms; a narrow waist of ribbed drives and orange cable; kit pouches and a case on the right hip;
## armoured thighs; ringed knee drives with a knee guard; shins that lean back under a tapering plate with a light
## strip; twin calf actuators; ankle drives; three-toed clawed feet with a heel spur. An aerial stands behind the
## right shoulder. The rifle is heavy and long: skeleton stock, deep receiver, box magazine, slotted hand guard, top
## rail, a red-lens optic and a slotted muzzle brake. fire = false carries it across the body at the low ready as in
## the picture; fire = true brings it up into the right shoulder to shoot the way a rifleman does.
static func aegis(S: Array, T: Dictionary, fire := false) -> void:
	var UN := Color8(28, 29, 33)          # charcoal frame
	var G0 := Color8(54, 56, 61)          # dark plate
	var G1 := Color8(98, 100, 105)        # armour slab
	var G2 := Color8(150, 152, 155)       # light edge plate
	var OR := Color8(255, 118, 36)        # lights
	var OD := Color8(196, 78, 24)         # cable
	var un: Array = L.rp(UN)
	var g0: Array = L.rp(G0)
	var g1: Array = L.rp(G1)
	var g2: Array = L.rp(G2)
	var pt := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(0.0, s * 0.17, 1.18)
		var knee := Vector3(0.1 + s * 0.09, s * 0.27, 0.7)
		var ank := Vector3(-0.03 + s * 0.12, s * 0.36, 0.2)
		_drive(pt, T, hip, s, 0.105, 0.085, UN, G0, OR)
		L.beam(pt, T, hip, knee, 0.12, 0.14, un)                                                             # thigh frame
		L.beam(pt, T, hip + Vector3(0.075, s * 0.02, -0.06), hip.lerp(knee, 0.6) + Vector3(0.085, s * 0.02, 0.0), 0.17, 0.05, g1)   # thigh slab, upper
		L.beam(pt, T, hip.lerp(knee, 0.58) + Vector3(0.085, s * 0.02, 0.0), knee + Vector3(0.075, s * 0.01, 0.12), 0.13, 0.05, g2)  # thigh slab, lower
		L.beam(pt, T, hip + Vector3(-0.01, s * 0.085, -0.1), knee + Vector3(0.0, s * 0.075, 0.14), 0.045, 0.13, g0)                 # thigh side plate
		_lit(pt, T, hip.lerp(knee, 0.45) + Vector3(0.0, s * 0.105, 0.0), Vector3(0.025, 0, 0), Vector3(0, 0, 0.012), OR, Vector3(0, s, 0))
		M.dline(pt, T, hip + Vector3(-0.07, -s * 0.04, -0.06), knee + Vector3(-0.07, -s * 0.03, 0.1), OD)   # cable down the back of the thigh
		_drive(pt, T, knee, s, 0.09, 0.095, UN, G0, OR)
		M.prism(pt, T, [knee + Vector3(0.1, -0.085, 0.07), knee + Vector3(0.1, 0.085, 0.07), knee + Vector3(0.13, 0.07, -0.06),
			knee + Vector3(0.11, 0.0, -0.16), knee + Vector3(0.13, -0.07, -0.06)], Vector3(-0.04, 0, 0), g1)   # knee guard
		L.beam(pt, T, knee, ank, 0.085, 0.1, un)                                                             # shin frame
		L.beam(pt, T, knee + Vector3(0.075, 0, -0.14), knee.lerp(ank, 0.6) + Vector3(0.085, 0, 0.0), 0.15, 0.05, g1)               # shin plate, upper
		L.beam(pt, T, knee.lerp(ank, 0.58) + Vector3(0.085, 0, 0.0), ank + Vector3(0.08, 0, 0.07), 0.1, 0.05, g2)                  # shin plate, lower
		var sa := knee.lerp(ank, 0.42) + Vector3(0.115, 0, 0)
		var sb := knee.lerp(ank, 0.8) + Vector3(0.112, 0, 0)
		M.dpoly(pt, T, [sa + Vector3(0, -0.012, 0), sa + Vector3(0, 0.012, 0), sb + Vector3(0, 0.012, 0), sb + Vector3(0, -0.012, 0)], OR, Vector3(1, 0, 0))   # light strip
		for q: float in [0.3, 0.62]:
			L.cylr(pt, T, knee.lerp(ank, q).x - 0.08, knee.lerp(ank, q).z, knee.y - 0.04, knee.y + 0.04, 0.045, g0, 8)            # calf actuators
		L.rod(pt, T, knee + Vector3(-0.09, 0, -0.03), ank + Vector3(-0.07, 0, 0.05), 0.018, g0, 4)
		M.dline(pt, T, knee + Vector3(-0.05, s * 0.05, -0.1), ank + Vector3(-0.04, s * 0.05, 0.08), OD)
		_drive(pt, T, ank, s, 0.07, 0.085, UN, G0, OR)
		L.bx(pt, T, ank.x - 0.06, ank.x + 0.12, ank.y - 0.09, ank.y + 0.09, 0.07, 0.17, g1, Vector3(0.03, 0.02, 0.03))   # foot block
		for q: float in [-0.07, 0.0, 0.07]:
			var t0 := Vector3(ank.x + 0.1, ank.y + q, 0.11)
			var t1 := Vector3(ank.x + 0.2, ank.y + q * 1.25, 0.06)
			var t2 := Vector3(ank.x + 0.28, ank.y + q * 1.35, 0.025)
			L.beam(pt, T, t0, t1, 0.05, 0.07, g1)                                                           # toe, first joint
			L.beam(pt, T, t1, t2, 0.045, 0.045, g2)                                                             # toe, claw
			L.cylr(pt, T, t1.x, t1.z, t1.y - 0.03, t1.y + 0.03, 0.028, un, 6)
		L.beam(pt, T, Vector3(ank.x - 0.05, ank.y, 0.11), Vector3(ank.x - 0.2, ank.y, 0.03), 0.07, 0.06, g0)  # heel spur
	L.bx(pt, T, -0.1, 0.1, -0.13, 0.13, 1.1, 1.26, un)                                                       # pelvis
	L.bx(pt, T, 0.08, 0.15, -0.075, 0.075, 1.02, 1.22, g1, Vector3(0.02, 0.015, 0.04))                        # groin plate
	L.bx(pt, T, -0.16, -0.08, -0.1, 0.1, 1.08, 1.24, g0)                                                      # rear plate
	for q: float in [-0.11, 0.11]:
		M.dline(pt, T, Vector3(0.09, q, 1.08), Vector3(0.05, q * 1.6, 0.96), OD)
	L.bx(pt, T, -0.1, 0.03, 0.27, 0.35, 0.94, 1.12, g0, Vector3(0.01, 0.01, 0.01))                            # hip pouch
	L.bx(pt, T, 0.04, 0.16, 0.27, 0.34, 0.96, 1.1, g0, Vector3(0.01, 0.01, 0.01))                             # hip pouch
	M.dline(pt, T, Vector3(-0.035, 0.352, 0.94), Vector3(-0.035, 0.352, 1.12), UN, Vector3(0, 1, 0))
	M.dline(pt, T, Vector3(0.1, 0.342, 0.96), Vector3(0.1, 0.342, 1.1), UN, Vector3(0, 1, 0))
	L.bx(pt, T, -0.06, 0.07, 0.35, 0.41, 0.72, 0.95, un, Vector3(0.01, 0.0, 0.01))                            # long case on the thigh
	_lit(pt, T, Vector3(0.005, 0.412, 0.9), Vector3(0.03, 0, 0), Vector3(0, 0, 0.012), OR, Vector3(0, 1, 0))
	var up := M.part(S, 2)
	for k in 4:
		L.cylz(up, T, 0.0, 0.0, 1.24 + k * 0.04, 1.28 + k * 0.04, 0.12 if k % 2 == 0 else 0.1, un if k % 2 == 0 else g0, 10)   # ribbed waist
	for q: float in [-0.09, 0.09]:
		M.dline(up, T, Vector3(0.1, q, 1.26), Vector3(0.12, q * 0.6, 1.4), OD, Vector3(1, 0, 0))
	L.bx(up, T, -0.15, 0.15, -0.24, 0.24, 1.4, 1.8, g0, Vector3(0.03, 0.03, 0.05))                            # chest block
	L.bx(up, T, 0.13, 0.215, -0.2, 0.2, 1.46, 1.76, g1, Vector3(0.03, 0.03, 0.04))                            # chest plate
	L.bx(up, T, 0.1, 0.19, -0.12, 0.12, 1.38, 1.47, g2, Vector3(0.02, 0.03, 0.0))                             # belly plate
	L.bx(up, T, 0.2, 0.235, 0.03, 0.17, 1.55, 1.71, un)                                                      # vent frame
	for k in 3:
		_lit(up, T, Vector3(0.237, 0.1, 1.675 - k * 0.045), Vector3(0, 0.055, 0), Vector3(0, 0, 0.012), OR, Vector3(1, 0, 0))   # lit slats
	_lit(up, T, Vector3(0.217, -0.085, 1.61), Vector3(0, 0.07, 0), Vector3(0, 0, 0.1), UN, Vector3(1, 0, 0))   # mesh grille
	for k in 5:
		for j in 3:
			M.dpx(up, T, Vector3(0.218, -0.135 + j * 0.05, 1.53 + k * 0.04), G0, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.bx(up, T, -0.1, 0.12, s * 0.24 - 0.02, s * 0.24 + 0.02, 1.46, 1.74, g1)                             # rib plate
		_lit(up, T, Vector3(0.02, s * 0.262, 1.58), Vector3(0.05, 0, 0), Vector3(0, 0, 0.03), OR, Vector3(0, s, 0))
	L.bx(up, T, -0.27, -0.14, -0.19, 0.19, 1.44, 1.82, g0, Vector3(0.03, 0.02, 0.04))                         # power pack
	L.bx(up, T, -0.3, -0.27, -0.12, 0.12, 1.5, 1.74, un)
	for k in 4:
		M.dline(up, T, Vector3(-0.302, -0.1, 1.54 + k * 0.05), Vector3(-0.302, 0.1, 1.54 + k * 0.05), G1, Vector3(-1, 0, 0))
	L.bx(up, T, -0.24, -0.18, 0.1, 0.17, 1.82, 1.9, un)                                                      # aerial base
	L.rod(up, T, Vector3(-0.21, 0.135, 1.9), Vector3(-0.22, 0.135, 2.36), 0.012, un, 4)
	L.cylz(up, T, -0.22, 0.135, 2.36, 2.46, 0.022, g0, 5)
	L.bx(up, T, -0.09, 0.11, -0.13, 0.13, 1.8, 1.86, g1, Vector3(0.02, 0.02, 0.0))                            # collar
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(0.0, s * 0.35, 1.7)
		L.cylr(up, T, sh.x, sh.z, s * 0.24, s * 0.36, 0.1, un, 12)                                           # shoulder drive
		L.cylf(up, T, 0.08, 0.13, 0.085, 1.66, g0, 12, {}, -1.0, s * 0.33)                                   # ringed drive face
		L.cylf(up, T, 0.13, 0.15, 0.045, 1.66, un, 10, {}, -1.0, s * 0.33)
		M.prism(up, T, [Vector3(-0.13, s * 0.27, 1.9), Vector3(0.11, s * 0.27, 1.9), Vector3(0.15, s * 0.46, 1.86), Vector3(0.13, s * 0.52, 1.8),
			Vector3(-0.15, s * 0.52, 1.8), Vector3(-0.17, s * 0.46, 1.86)], Vector3(0, 0, -0.05), g1)           # guard, top slab
		_lit(up, T, Vector3(-0.02, s * 0.37, 1.885), Vector3(0.07, 0, 0), Vector3(0, s * 0.05, -0.012), UN, Vector3(0, 0, 1))   # mesh in the top slab
		M.prism(up, T, [Vector3(-0.15, s * 0.52, 1.8), Vector3(0.13, s * 0.52, 1.8), Vector3(0.15, s * 0.535, 1.66), Vector3(0.08, s * 0.52, 1.56),
			Vector3(-0.1, s * 0.52, 1.56), Vector3(-0.17, s * 0.535, 1.66)], Vector3(0, -s * 0.045, 0), g2)      # guard, side slab
		_lit(up, T, Vector3(-0.01, s * 0.54, 1.69), Vector3(0.05, 0, 0), Vector3(0, 0, 0.04), OR, Vector3(0, s, 0))   # lit panel
		M.dline(up, T, Vector3(-0.07, s * 0.538, 1.62), Vector3(0.05, s * 0.538, 1.62), OD, Vector3(0, s, 0))
		L.bx(up, T, 0.11, 0.15, s * 0.3, s * 0.48, 1.78, 1.87, g2, Vector3(0.03, 0.0, 0.03))                    # guard, front lip
	# rifle axis: stock end ga to muzzle gb
	var ga := Vector3(0.02, 0.27, 1.62) if fire else Vector3(0.1, 0.27, 1.44)
	var gb := Vector3(1.24, 0.21, 1.6) if fire else Vector3(0.78, -0.72, 1.22)
	var gd := gb - ga
	var gz := Vector3(0, 0, 1)
	var gs := gd.cross(gz).normalized()                                                                       # across the rifle
	var grip := ga + gd * 0.3 - gz * 0.1
	var fore := ga + gd * 0.64 - gz * 0.07
	var el_r := Vector3(0.02, 0.5, 1.4) if fire else Vector3(-0.06, 0.52, 1.38)
	var el_l := Vector3(0.36, -0.36, 1.42) if fire else Vector3(0.26, -0.5, 1.4)
	for e: Array in [[1.0, el_r, grip], [-1.0, el_l, fore]]:
		var s: float = e[0]
		var el: Vector3 = e[1]
		var hn: Vector3 = e[2]
		var sh := Vector3(0.0, s * 0.37, 1.68)
		L.beam(up, T, sh, el, 0.1, 0.11, un)                                                                  # upper arm
		L.beam(up, T, sh.lerp(el, 0.25) + Vector3(0, s * 0.05, 0), sh.lerp(el, 0.85) + Vector3(0, s * 0.05, 0), 0.05, 0.12, g1)   # upper arm plate
		_drive(up, T, el, s, 0.075, 0.07, UN, G0, OR)
		L.beam(up, T, el, el.lerp(hn, 0.82), 0.13, 0.14, g1)                                                  # forearm
		L.beam(up, T, el.lerp(hn, 0.15) + gz * 0.075, el.lerp(hn, 0.7) + gz * 0.075, 0.1, 0.03, g2)           # forearm top plate
		M.dline(up, T, el.lerp(hn, 0.3) + Vector3(0, s * 0.067, 0), el.lerp(hn, 0.7) + Vector3(0, s * 0.067, 0), UN, Vector3(0, s, 0))
		_lit(up, T, el.lerp(hn, 0.5) + Vector3(0, s * 0.068, 0.03), Vector3(0.02, 0, 0), Vector3(0, 0, 0.012), OR, Vector3(0, s, 0))
		L.beam(up, T, el.lerp(hn, 0.82), hn, 0.085, 0.09, un)                                                 # wrist
		L.bx(up, T, hn.x - 0.055, hn.x + 0.055, hn.y - 0.05, hn.y + 0.05, hn.z - 0.045, hn.z + 0.06, g0)       # hand
		for k in 3:
			M.dline(up, T, hn + Vector3(-0.03 + k * 0.03, s * 0.052, -0.04), hn + Vector3(-0.03 + k * 0.03, s * 0.052, 0.05), UN, Vector3(0, s, 0))   # fingers
	var gun := M.part(S, 3)
	L.beam(gun, T, ga + gz * 0.03, ga + gd * 0.19 + gz * 0.03, 0.05, 0.04, g1)                                # stock, top bar
	L.beam(gun, T, ga - gz * 0.07, ga + gd * 0.19 - gz * 0.04, 0.045, 0.035, g1)                              # stock, lower bar
	L.beam(gun, T, ga - gz * 0.02 - gd * 0.01, ga + gd * 0.02 - gz * 0.02, 0.06, 0.15, g0)                    # butt plate
	L.beam(gun, T, ga + gd * 0.19, ga + gd * 0.56, 0.08, 0.16, g0)                                            # receiver
	L.beam(gun, T, ga + gd * 0.22 + gz * 0.02, ga + gd * 0.52 + gz * 0.02, 0.086, 0.07, g1)                   # receiver side plate
	_lit(gun, T, ga + gd * 0.36 + gs * 0.045, gd * 0.05, gz * 0.012, OR, gs)
	_lit(gun, T, ga + gd * 0.36 - gs * 0.045, gd * 0.05, gz * 0.012, OR, -gs)
	L.beam(gun, T, ga + gd * 0.29 - gz * 0.07, ga + gd * 0.27 - gz * 0.2, 0.05, 0.06, un)                     # pistol grip
	L.beam(gun, T, ga + gd * 0.43 - gz * 0.07, ga + gd * 0.46 - gz * 0.32, 0.06, 0.11, g1)                    # magazine
	for k in 3:
		M.dline(gun, T, ga + gd * (0.415 + k * 0.012) - gz * (0.14 + k * 0.05) + gs * 0.032, ga + gd * (0.47 + k * 0.012) - gz * (0.14 + k * 0.05) + gs * 0.032, UN, gs)
	_lit(gun, T, ga + gd * 0.455 - gz * 0.3 + gs * 0.032, gd * 0.035, gz * 0.01, OR, gs)
	L.beam(gun, T, ga + gd * 0.56, ga + gd * 0.86, 0.07, 0.11, g2)                                            # hand guard
	for k in 5:
		_lit(gun, T, ga + gd * (0.6 + k * 0.055) + gs * 0.037, gd * 0.017, gz * 0.018, UN, gs)               # hand guard slots
		_lit(gun, T, ga + gd * (0.6 + k * 0.055) - gs * 0.037, gd * 0.017, gz * 0.018, UN, -gs)
	L.beam(gun, T, ga + gd * 0.2 + gz * 0.09, ga + gd * 0.86 + gz * 0.065, 0.035, 0.02, un)                   # top rail
	for k in 14:
		M.dpx(gun, T, ga + gd * (0.22 + k * 0.045) + gz * 0.095, G1)
	L.beam(gun, T, ga + gd * 0.3 + gz * 0.14, ga + gd * 0.5 + gz * 0.14, 0.07, 0.08, g0)                      # optic body
	L.rod(gun, T, ga + gd * 0.27 + gz * 0.14, ga + gd * 0.53 + gz * 0.14, 0.03, un, 8)
	_lit(gun, T, ga + gd * 0.532 + gz * 0.14, gs * 0.022, gz * 0.022, EYE, gd.normalized())                  # red lens
	L.rod(gun, T, ga + gd * 0.86, ga + gd * 0.97, 0.024, un, 6)                                               # barrel
	L.rod(gun, T, ga + gd * 0.62 - gz * 0.05, ga + gd * 0.9 - gz * 0.04, 0.014, g0, 4)                        # gas tube
	L.beam(gun, T, ga + gd * 0.955, ga + gd * 1.04, 0.065, 0.065, g0)                                         # muzzle brake
	for k in 3:
		_lit(gun, T, ga + gd * (0.975 + k * 0.022) + gs * 0.034, gd * 0.006, gz * 0.02, UN, gs)
	if fire:
		M.dpoly(gun, T, [ga + gd * 1.04 + gz * 0.03, ga + gd * 1.22, ga + gd * 1.04 - gz * 0.03], HOT, Vector3.ZERO)
		M.dpoly(gun, T, [ga + gd * 1.04 + gs * 0.09 + gz * 0.02, ga + gd * 1.12, ga + gd * 1.04 - gs * 0.09 + gz * 0.02], OR, Vector3.ZERO)
	var hd := M.part(S, 4)
	var Th := M.sub(T, Vector3(0.02, 0.0, 0.0), 0.0 if fire else -0.55)                                       # head turned along the rifle
	L.cylz(hd, Th, 0.0, 0.0, 1.84, 1.97, 0.045, un, 8)                                                        # neck
	for q: float in [-0.05, 0.05]:
		M.dline(hd, Th, Vector3(0.03, q, 1.86), Vector3(0.05, q * 1.4, 1.97), OD)
	L.bx(hd, Th, -0.11, 0.13, -0.15, 0.15, 1.96, 2.1, g0, Vector3(0.03, 0.02, 0.02))                          # head block
	L.bx(hd, Th, -0.13, 0.17, -0.165, 0.165, 2.1, 2.145, g1, Vector3(0.06, 0.03, 0.02))                       # brow slab
	L.bx(hd, Th, -0.14, -0.1, -0.1, 0.1, 1.99, 2.09, un)                                                     # rear vent
	L.bx(hd, Th, 0.1, 0.21, 0.035, 0.155, 1.985, 2.085, un, Vector3(0.01, 0.01, 0.01))                        # camera block
	_lit(hd, Th, Vector3(0.212, 0.095, 2.035), Vector3(0, 0.035, 0), Vector3(0, 0, 0.025), Color8(132, 140, 146), Vector3(1, 0, 0))
	_lit(hd, Th, Vector3(0.213, 0.095, 2.035), Vector3(0, 0.012, 0), Vector3(0, 0, 0.012), UN, Vector3(1, 0, 0))
	L.cylf(hd, Th, 0.1, 0.19, 0.055, 2.03, g0, 10, {}, -1.0, -0.085)                                         # eye barrel
	L.cylf(hd, Th, 0.19, 0.2, 0.038, 2.03, L.rp(OR), 8, {}, -1.0, -0.085)                                     # orange eye
	_lit(hd, Th, Vector3(0.202, -0.085, 2.03), Vector3(0, 0.014, 0), Vector3(0, 0, 0.014), HOT, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.bx(hd, Th, -0.06, 0.06, s * 0.15, s * 0.175, 1.99, 2.08, g1)                                        # ear plate
		_lit(hd, Th, Vector3(0.0, s * 0.177, 2.035), Vector3(0.025, 0, 0), Vector3(0, 0, 0.01), OR, Vector3(0, s, 0))


## AH-08 Mule: squad cargo robot after the Army's S-MET (an eight-wheel robot that follows a rifle squad carrying
## 1,000 lb of its kit). A flat deck with tie-down rails, strapped cases and water cans, a stretcher rack down one
## side, a follow-me lamp and a whip aerial.
static func mule_rover(S: Array, T: Dictionary) -> void:
	# ANIM12 (unarmed squad cargo robot, after S-MET): eight wheels rolling (tread marks turning) and following the
	# ground on their own travel; skid steer in a turn with the deck leaning out; the strapped load bouncing a
	# little; the whip aerial swinging; the follow-me lamp blinking while it stands.
	var am := _amp()
	for f: float in [-1.05, -0.35, 0.35, 1.05]:
		for s: float in [-1.0, 1.0]:
			var Tw := _pv(T, Vector3(f, s * 0.68, 0.3), Vector3(0, 0, 0.045 * _wvs("move", f * 0.3 + (0.25 if s > 0.0 else 0.0))))
			L.wheel(S, Tw, f, s * 0.68, 0.3, 0.28)
			_wmarks(S, Tw, f, s * 0.68, 0.3, 0.28, -_roll12(TAU / 6.0), 3)
	var Tb := _hull(T, Vector3(0, 0, 0.5), 1.6)
	var Tc := _pv(Tb, Vector3(0, 0, 0.8), Vector3(0, 0, 0.035 * absf(_wvs("move", 0.3))), 0.0, 0.0, 0.03 * _wvs("move", 0.1))
	var pt := M.part(S, 1)
	L.bx(pt, Tb, -1.45, 1.5, -0.5, 0.5, 0.28, 0.7, L.rp(HH), Vector3(0.2, 0.1, 0.03))
	L.bx(pt, Tb, -1.5, 1.5, -0.82, 0.82, 0.7, 0.78, L.rp(HD))
	for s: float in [-1.0, 1.0]:
		for f: float in [-1.45, 0.0, 1.45]:
			L.rod(pt, Tb, Vector3(f, s * 0.8, 0.78), Vector3(f, s * 0.8, 1.15), 0.025, L.rp(STEEL_D), 3)
		L.rod(pt, Tb, Vector3(-1.45, s * 0.8, 1.15), Vector3(1.45, s * 0.8, 1.15), 0.025, L.rp(STEEL_D), 3)
	L.bx(pt, Tc, -1.3, -0.3, -0.6, 0.3, 0.78, 1.3, L.rp(HD))
	L.bx(pt, Tc, -0.2, 0.6, -0.6, 0.1, 0.78, 1.15, L.rp(WOOD))
	L.bx(pt, Tc, -1.1, -0.4, -0.5, 0.2, 1.3, 1.6, L.rp(OCHRE))
	M.dline(pt, Tc, Vector3(-0.8, -0.6, 0.78), Vector3(-0.8, -0.6, 1.3), DARK)
	for i in 3:
		L.bx(pt, Tc, 0.7 + i * 0.24, 0.9 + i * 0.24, -0.6, -0.25, 0.78, 1.2, L.rp(Color8(96, 104, 84)))
	L.cylf(pt, Tb, -1.3, 0.9, 0.11, 0.92, L.rp(Color8(110, 116, 96)), 6, {}, -1.0, 0.55)      # rolled stretcher
	M.dpoly(pt, Tb, [Vector3(-0.4, 0.83, 0.36), Vector3(0.4, 0.83, 0.36), Vector3(0.4, 0.83, 0.62), Vector3(-0.4, 0.83, 0.62)], TEAMG, Vector3(0, 1, 0), true)
	L.rod(pt, Tb, Vector3(1.4, 0.0, 0.78), Vector3(1.4, 0.0, 1.35), 0.03, L.rp(HD), 3)
	M.dpx(pt, Tb, Vector3(1.4, 0.0, 1.42), (HOT if _stage() % 2 == 0 else DARK) if _on("idle") else AMBER)
	M.dpx(pt, Tb, Vector3(1.52, 0.0, 0.55), LENS, Vector3(1, 0, 0))
	L.rod(pt, Tb, Vector3(-1.4, -0.7, 0.78), Vector3(-1.45 - 0.35 * (_wvs("move", 0.25) + _wvs("idle", 0.5)), -0.7 + 0.15 * _wvs("idle"), 2.2), 0.012, L.rp(STEEL), 3)


## AH-09 Lifeline: casualty-evacuation aircraft, the layout of the owner's 14A picture. A long white fuselage with
## red flanks and tail, a glazed roof over the treatment bay, and four big shrouded lift fans: two on swept arms
## beside the nose and two on a wing at the tail. The shrouds keep the blades away from the stretcher party; the
## rear door drops as a ramp. Red cross on each side and the roof.
static func lifeline(S: Array, T: Dictionary) -> void:
	# ANIM12 (unarmed casevac craft): the four shrouded lift fans spinning (paired fans counter-rotating); the rear
	# ramp, down while it hovers, raised and locked for forward flight; the anti-collision beacons on the roof
	# flashing red and white alternately.
	var pt := M.part(S, 1)
	var wh: Array = L.rp(WHITE)
	M.loft(pt, T, [[-5.2, V._ell(0.35, 0.55, 0.3, 6)], [-3.0, V._ell(0.95, 0.4, 0.62, 6)], [1.0, V._ell(1.1, 0.35, 0.7, 6)], [3.6, V._ell(0.9, 0.2, 0.55, 6)],
		[5.2, V._ell(0.35, 0.0, 0.22, 6)]], wh)
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-4.6, s * 0.62, 0.2), Vector3(0.6, s * 1.06, 0.0), Vector3(1.6, s * 1.08, 0.3), Vector3(-0.6, s * 1.08, 0.55), Vector3(-4.2, s * 0.7, 0.6)],
			RED, Vector3(0, s, -0.2))                                                                       # red flank
		M.dpoly(pt, T, [Vector3(1.9, s * 1.06, 0.3), Vector3(2.3, s * 1.03, 0.3), Vector3(2.3, s * 1.03, 0.7), Vector3(1.9, s * 1.06, 0.7)], WHITE, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(1.95, s * 1.07, 0.5), Vector3(2.25, s * 1.04, 0.5), RED, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(2.1, s * 1.06, 0.36), Vector3(2.1, s * 1.06, 0.64), RED, Vector3(0, s, 0))
		M.dpoly(pt, T, [Vector3(-2.6, s * 0.15, 1.02), Vector3(2.6, s * 0.15, 1.0), Vector3(2.8, s * 0.7, 0.86), Vector3(-2.4, s * 0.7, 0.9)], Color8(96, 190, 200), Vector3(0, s * 0.3, 1))   # glazed roof
		M.dline(pt, T, Vector3(-2.6, s * 0.15, 1.03), Vector3(2.6, s * 0.15, 1.01), CYAN, Vector3(0, 0, 1))
		# front fan on a swept arm
		_plate(pt, T, [Vector3(3.4, s * 0.8, 0.5), Vector3(2.2, s * 0.9, 0.5), Vector3(2.6, s * 2.4, 0.5), Vector3(4.0, s * 2.2, 0.5)], 0.22, L.rp(Color8(190, 192, 186)))
		# rear fan on the tail wing
		_plate(pt, T, [Vector3(-2.6, s * 0.8, 0.7), Vector3(-4.4, s * 0.6, 0.7), Vector3(-5.0, s * 2.3, 0.7), Vector3(-3.4, s * 2.6, 0.7)], 0.22, L.rp(Color8(190, 192, 186)))
		for e: Array in [[3.3, 3.3, 0.5, 1.3], [-4.3, 3.5, 0.7, 1.45]]:
			var ff: float = e[0]
			var ry: float = float(e[1]) * s
			var zz: float = e[2]
			var rr: float = e[3]
			L.cylz(pt, T, ff, ry, zz - 0.3, zz + 0.12, rr, L.rp(Color8(60, 62, 66)), 14)                    # fan shroud
			L.cylz(pt, T, ff, ry, zz + 0.12, zz + 0.2, rr, wh, 14, {}, rr * 0.9)
			V._circle(pt, T, Vector3(ff, ry, zz + 0.205), rr * 0.86, Color8(20, 22, 26), 14)
			if not _sl(pt, T, Vector3(ff, ry, zz + 0.21), rr * 0.84, 4, s * signf(ff)):
				V._rotor(pt, T, Vector3(ff, ry, zz + 0.21), rr * 0.84, ff + s * signf(ff) * _spin(PI * 0.5, 0.7))
			L.cylz(pt, T, ff, ry, zz + 0.2, zz + 0.3, rr * 0.22, L.rp(Color8(60, 62, 66)), 8)
			M.dline(pt, T, Vector3(ff + rr * 0.7, ry + s * rr * 0.72, zz + 0.0), Vector3(ff - rr * 0.7, ry + s * rr * 0.72, zz + 0.0), CYAN, Vector3(0, s, 0))
	M.prism(pt, T, [Vector3(-3.0, 0.0, 0.95), Vector3(-4.6, 0.0, 0.8), Vector3(-5.4, 0.0, 2.3), Vector3(-4.7, 0.0, 2.3)], Vector3(0, 0.12, 0), L.rp(RED))   # tail fin
	M.prism(pt, T, [Vector3(-3.0, -0.12, 0.95), Vector3(-4.6, -0.12, 0.8), Vector3(-5.4, -0.12, 2.3), Vector3(-4.7, -0.12, 2.3)], Vector3(0, 0.12, 0), L.rp(RED))
	M.dpoly(pt, T, [Vector3(-0.6, -0.12, 1.04), Vector3(0.6, -0.12, 1.04), Vector3(0.6, 0.12, 1.04), Vector3(-0.6, 0.12, 1.04)], RED, Vector3(0, 0, 1))      # roof cross
	M.dpoly(pt, T, [Vector3(-0.12, -0.5, 1.04), Vector3(0.12, -0.5, 1.04), Vector3(0.12, 0.5, 1.04), Vector3(-0.12, 0.5, 1.04)], RED, Vector3(0, 0, 1))
	if not _rest():   # beacons, alternating
		var on := _stage() % 2 == 0
		for q: Array in [[Vector3(1.6, 0.0, 1.05), on], [Vector3(-2.2, 0.0, 1.0), not on]]:
			L.cylz(pt, T, (q[0] as Vector3).x, 0.0, 0.95, 1.2, 0.14, L.rp(RED if bool(q[1]) else Color8(90, 30, 30)), 6)
			if bool(q[1]):
				M.dpx(pt, T, (q[0] as Vector3) + Vector3(0, 0, 0.2), WHITE)
	L.glass(pt, T, Vector3(3.7, -0.5, 0.74), Vector3(3.7, 0.5, 0.74), Vector3(4.8, 0.3, 0.3), Vector3(4.8, -0.3, 0.3), Vector3(1, 0, 1))
	L.cylz(pt, T, 4.2, 0.0, -0.45, -0.2, 0.2, L.rp(DARK), 8)                                                # sensor ball
	var up := 0.0
	if _on("move"):
		up = 1.0
	elif _on("idle"):
		up = 0.25 * absf(_wv())
	var ramp := Vector3(-6.2, 0.0, -0.5).lerp(Vector3(-6.05, 0.0, 0.55), up)
	L.beam(pt, T, Vector3(-5.0, 0.0, 0.3), ramp, 1.3, 0.1, L.rp(Color8(190, 192, 186)))                        # ramp
	V._team(pt, T, 1.2, 2.2, 0.3, 1.02)


## AH-10 Guardian: hand-carried shield projector, the faceted ball of the owner's 15B picture. No rotors: a soldier
## carries it in two hands, sets it down or throws it, and it rights itself on three stub feet. Twelve armoured
## panels with emitter plates behind them and an amber sensor that finds the threat side.
static func guardian(S: Array, T: Dictionary) -> void:
	# ANIM12 (unarmed shield projector): no wheels; it travels in short hops on its three stub feet, the ball
	# tucking its feet and turning a panel's width each hop so the amber threat sensor walks round it. Idle: the
	# sensor sweeping round the panels, the red emitter lines pulsing. Turn: leaning into the hop.
	var am := _amp()
	var hop := 0.0
	var rot := 0.0
	var lean := 0.0
	var tuck := 0.0
	if _on("move"):   # MOTION12: a three-legged walk, one stub foot swinging at a time, the ball dipping onto each
		hop = -0.035 * am * cos(TAU * 3.0 * _tt())
		rot = 0.15 * am * sin(TAU * _tt())   # the ball yaws a little toward each foot as it swings
	elif _on("turnstep_l") or _on("turnstep_r"):   # MOTION12: stepping round on the spot, dipping onto each foot
		hop = -0.035 * am * cos(TAU * 3.0 * _tt())
	elif _on("idle"):
		rot = TAU / 10.0 * round(_tt() * float(A.get("n", 4)))
	elif _on("turn_l"):
		lean = -0.25 * am
		hop = 0.05 * am
		rot = 0.3
	elif _on("turn_r"):
		lean = 0.25 * am
		hop = 0.05 * am
		rot = -0.3
	var Tb := _pv(T, Vector3(0, 0, 0.15), Vector3(0, 0, hop), rot, 0.0, lean)
	var pt := M.part(S, 1)
	var wh: Array = L.rp(WHITE)
	L.cylz(pt, Tb, 0.0, 0.0, 0.03, 0.1, 0.07, wh, 5, {}, 0.145)
	L.cylz(pt, Tb, 0.0, 0.0, 0.1, 0.22, 0.15, wh, 10)
	L.cylz(pt, Tb, 0.0, 0.0, 0.22, 0.3, 0.145, wh, 5, {}, 0.07)
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		var b := TAU * 0.035
		var col: Color = AMBER if k == 9 else Color8(44, 48, 54)
		M.dpoly(pt, Tb, [Vector3(cos(a - b) * 0.152, sin(a - b) * 0.152, 0.115), Vector3(cos(a + b) * 0.152, sin(a + b) * 0.152, 0.115),
			Vector3(cos(a + b) * 0.152, sin(a + b) * 0.152, 0.205), Vector3(cos(a - b) * 0.152, sin(a - b) * 0.152, 0.205)], col, Vector3(cos(a), sin(a), 0))
	var top: Array = []
	for k in 5:
		top.append(Vector3(cos(TAU * k / 5.0) * 0.06, sin(TAU * k / 5.0) * 0.06, 0.302))
	M.dpoly(pt, Tb, top, Color8(44, 48, 54), Vector3(0, 0, 1))
	var pulse := _on("idle") and _stage() % 2 == 1
	for k in 5:
		var a := TAU * (k + 0.5) / 5.0
		M.dline(pt, Tb, Vector3(cos(a) * 0.14, sin(a) * 0.14, 0.225), Vector3(cos(a) * 0.075, sin(a) * 0.075, 0.298), HOT if pulse else RED, Vector3(cos(a), sin(a), 1))
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		if _on("move") or _on("turnstep_l") or _on("turnstep_r"):
			var fo := Vector3(cos(a) * 0.12, sin(a) * 0.12, 0.0)
			L.rod(pt, T, _at(Tb, T, Vector3(cos(a) * 0.06, sin(a) * 0.06, 0.05)), fo + _gait12(k / 3.0, 0.67, 0.12, 0.04, fo), 0.012, L.rp(DARK), 3)
		else:
			L.rod(pt, Tb, Vector3(cos(a) * 0.06, sin(a) * 0.06, 0.05), Vector3(cos(a) * 0.12, sin(a) * 0.12, 0.0 + tuck * 2.0), 0.012, L.rp(DARK), 3)


## Filled circle facing forward at c (intakes, lenses, nozzles).
static func _fdisc(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color, n := 10, back := false) -> void:
	var pts: Array = []
	for i in n:
		pts.append(c + Vector3(0, cos(TAU * i / n), sin(TAU * i / n)) * r)
	M.dpoly(pt, T, pts, col, Vector3(-1.0 if back else 1.0, 0, 0))


## Builds fn, scales it k times about the ground point and moves it by off (world metres: forward, right, up).
static func _place(fn: Callable, S: Array, T: Dictionary, k: float, off: Vector3) -> void:
	var S2: Array = []
	fn.call(S2, T)
	for p in S2:
		p.sum = p.sum * k + off * float(p.n)
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = w[i] * k + off
			fc.w = w
			fc.c = fc.c * k + off
		for d in p.dec:
			if d.has("a"):
				d.a = d.a * k + off
			if d.has("b"):
				d.b = d.b * k + off
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = dw[i] * k + off
				d.w = dw
		S.append(p)


## A small unit drawn twice: enlarged kd times in the middle of the cell so the design can be read, and at true
## size (ts = scale of the model to real metres) on the right, where the sheet stands the soldier beside it.
static func _dual(fn: Callable, S: Array, T: Dictionary, ts: float, kd: float, d: float, alt := 0.0, alt_d := 0.0) -> void:
	_place(fn, S, T, ts * kd, Vector3(0, 0, alt_d))
	_place(fn, S, T, ts, Vector3(d, -d, alt))


## Off-road wheel: tyre and hub with raised tread lugs round the rim.
## hub > 0 (CLOSE12, small wheels): on the move and turn frames the lugs, 1 px at game size, are blurred into a still
## ring and `hub` bold marks on the wheel face (V.hub12) turn by a0 instead. Other frames: as before.
static func _twheel(S: Array, T: Dictionary, f: float, r: float, wr: float, ww: float, lugs := 12, a0 := 0.0, hub := 0) -> void:
	L.wheel(S, T, f, r, wr, ww)
	var pt := M.part(S, 0)
	var lg: Array = L.rp(Color8(66, 66, 62))
	var mv := hub > 0 and (_on("move") or _on("turn_l") or _on("turn_r"))
	if mv:
		V.hub12(pt, T, Vector3(f, r + signf(r) * (ww * 0.5 + 0.045), wr), wr, signf(r), a0, hub)
		lugs *= 2
		a0 = 0.0
	for i in lugs:
		var a := TAU * i / lugs + a0                                                           # a0: ANIM12 roll angle
		var c := Vector3(f + cos(a) * wr, r, wr + sin(a) * wr)
		var e := wr * 0.11
		L.bx(pt, T, c.x - e, c.x + e, r - ww * 0.5 - 0.02, r + ww * 0.5 + 0.02, c.z - e, c.z + e, lg, Vector3.ZERO, {"edge": false})


## Heavy industrial combat humanoid, the build of the owner's 11C picture: a small sensor head tucked under a flat
## armoured hood, big drum joints at the shoulders, a deep chest, a narrow exposed waist, open-frame legs with
## plate over thigh and shin, and a long rifle carried across the body in both hands. pal: [frame, dark, plate,
## hood, drum, rifle, eye].
static func _humanoid(S: Array, T: Dictionary, pal: Array, machine: bool) -> void:
	var fr: Array = L.rp(pal[0])
	var dk: Array = L.rp(pal[1])
	var pl: Array = L.rp(pal[2])
	# ANIM12: body over the hips. Walk: two steps a cycle, the pelvis lowest as the feet pass, rolling over the
	# stance leg, leaning into the stride. Idle: weight shifting foot to foot. Fire: thrown back by the rifle.
	var t := _tt()
	var am := _amp()
	var bob := 0.0
	var bp := 0.0
	var br := 0.0
	var byw := 0.0
	match String(A.get("set", "")):
		"idle":
			br = 0.035 * _wv()
			bob = -0.025 * absf(_wv())
		"move":
			bob = -0.045 * am * cos(TAU * 2.0 * (t - 0.05))   # MOTION12: lowest at double support
			br = 0.045 * am * sin(TAU * (t - 0.05))
			bp = -0.07 * am
		"fire":
			bp = 0.07 * _rock()
		"reload":
			bp = -0.05 * am
			bob = -0.03 * am
		"turn_l":
			br = -0.08 * am
			byw = 0.22 * am
		"turn_r":
			br = 0.08 * am
			byw = -0.22 * am
	var Tb := _pv(T, Vector3(0, 0, 1.02), Vector3(0, 0, bob), byw, bp, br)
	var pt := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(0.0, s * 0.2, 1.02)
		var knee := Vector3(0.1, s * 0.22, 0.56)
		var ank := Vector3(-0.04, s * 0.22, 0.12)
		# leg: the foot planted for 60 % of the cycle and swung forward for the rest, the knee found from it
		var h1 := _at(Tb, T, hip)
		var kf := _leg(hip, knee, ank, h1, ank + _gait12(0.5 if s > 0.0 else 0.0, 0.6, 0.55, 0.16, ank))
		var Tth := _seg(T, hip, knee, h1, kf[0])
		var Tsh := _seg(T, knee, ank, kf[0], kf[1])
		var Tft := _pv(T, Vector3.ZERO, (kf[1] as Vector3) - ank)
		L.bx(pt, Tft, -0.16, 0.26, s * 0.22 - 0.1, s * 0.22 + 0.1, 0.0, 0.12, dk, Vector3(0.06, 0.0, 0.03))    # foot
		L.bx(pt, Tft, 0.2, 0.32, s * 0.22 - 0.08, s * 0.22 + 0.08, 0.0, 0.07, dk)                           # toe
		L.beam(pt, Tsh, ank, knee, 0.12, 0.14, dk)                                                          # shin frame
		L.rod(pt, Tsh, ank + Vector3(-0.1, 0, 0.02), knee + Vector3(-0.12, 0, -0.04), 0.03, L.rp(STEEL_D), 4) # calf strut
		L.bx(pt, Tsh, 0.06, 0.16, s * 0.22 - 0.1, s * 0.22 + 0.1, 0.16, 0.5, pl, Vector3(0.0, 0.02, 0.04))   # shin plate
		L.cylr(pt, Tsh, knee.x, knee.z, s * 0.22 - 0.12, s * 0.22 + 0.12, 0.09, fr, 8)                      # knee joint
		L.beam(pt, Tth, knee, hip, 0.16, 0.18, dk)                                                          # thigh frame
		L.bx(pt, Tth, -0.1, 0.14, s * 0.34 - 0.03, s * 0.34 + 0.03, 0.62, 1.0, pl, Vector3(0.02, 0.0, 0.03))  # thigh plate
		L.bx(pt, Tth, 0.07, 0.15, s * 0.2 - 0.09, s * 0.2 + 0.09, 0.66, 0.94, fr)
		L.cylr(pt, Tth, 0.0, 1.02, s * 0.2 - 0.13, s * 0.2 + 0.13, 0.11, fr, 8)                             # hip joint
	L.bx(pt, T, -0.14, 0.16, -0.08, 0.08, 0.3, 0.36, dk)
	L.bx(pt, Tb, -0.2, -0.06, 0.3, 0.42, 0.7, 0.98, dk)                                                     # thigh pouch
	L.bx(pt, Tb, -0.15, 0.17, -0.24, 0.24, 0.98, 1.16, dk, Vector3(0.02, 0.03, 0.0))                         # pelvis
	L.bx(pt, Tb, 0.17, 0.2, -0.1, 0.1, 0.96, 1.14, pl)                                                      # groin plate
	L.cylz(pt, Tb, 0.0, 0.0, 1.16, 1.3, 0.13, L.rp(STEEL_D), 8)                                             # waist
	for s: float in [-1.0, 1.0]:
		L.rod(pt, Tb, Vector3(-0.05, s * 0.17, 1.16), Vector3(-0.02, s * 0.2, 1.32), 0.025, L.rp(STEEL), 4)  # waist struts
	var up := M.part(S, 2)
	L.bx(up, Tb, -0.2, 0.24, -0.3, 0.3, 1.3, 1.78, fr, Vector3(0.04, 0.03, 0.03))                            # chest
	L.bx(up, Tb, 0.24, 0.28, -0.22, 0.22, 1.4, 1.72, pl, Vector3(0.0, 0.03, 0.03))                           # chest plate
	M.dline(up, Tb, Vector3(0.29, -0.18, 1.5), Vector3(0.29, 0.18, 1.5), pal[1], Vector3(1, 0, 0))
	M.dline(up, Tb, Vector3(0.29, 0.0, 1.42), Vector3(0.29, 0.0, 1.7), pal[1], Vector3(1, 0, 0))
	L.bx(up, Tb, -0.42, -0.2, -0.24, 0.24, 1.26, 1.8, dk, Vector3(0.03, 0.02, 0.03))                         # power pack
	for i in 3:
		M.dline(up, Tb, Vector3(-0.43, -0.16, 1.4 + i * 0.12), Vector3(-0.43, 0.16, 1.4 + i * 0.12), pal[2], Vector3(-1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.cylr(up, Tb, 0.0, 1.66, s * 0.3, s * 0.58, 0.17, L.rp(pal[4]), 10)                                # shoulder drum
		M.dpoly(up, Tb, [Vector3(-0.05, s * 0.36, 1.84), Vector3(0.07, s * 0.36, 1.84), Vector3(0.07, s * 0.52, 1.84), Vector3(-0.05, s * 0.52, 1.84)],
			OCHRE if s > 0.0 else pal[1], Vector3(0, 0, 1))
		M.dline(up, Tb, Vector3(0.18, s * 0.34, 1.66), Vector3(0.18, s * 0.56, 1.66), pal[1], Vector3(1, 0, 0))
	# rifle and the arms that hold it, as one: recoil straight back into the shoulder with the muzzle climbing
	# (fire); lowered and canted toward the body for the magazine change (reload); breathing sway (idle)
	var gp := 0.15 * _kick() + 0.03 * _wvs("idle", 0.25)
	var gr := 0.0
	var gd := Vector3(-0.1 * _kick(), 0, 0)
	if _on("reload"):   # rifle comes down and cants for the change, then back up as the magazine seats
		gp = -0.32 * _lid() - 0.04 * am
		gr = 0.55 * _lid()
		gd = Vector3(-0.05, 0.14, -0.1) * _lid()
	var Tg := _pv(Tb, Vector3(0.0, -0.24, 1.27), gd, 0.0, gp, gr)
	# left arm reaches across to hold the fore-end
	L.beam(up, Tg, Vector3(0.0, 0.5, 1.56), Vector3(0.2, 0.46, 1.22), 0.13, 0.15, dk)
	L.cylr(up, Tg, 0.2, 1.22, 0.38, 0.54, 0.08, fr, 8)
	L.beam(up, Tg, Vector3(0.2, 0.46, 1.22), Vector3(0.82, -0.12, 1.2), 0.12, 0.13, fr)
	L.bx(up, Tg, 0.3, 0.6, 0.2, 0.3, 1.26, 1.34, pl)
	# right arm on the rifle grip, left hand under the fore-end is implied by the carry angle
	L.beam(up, Tg, Vector3(0.0, -0.5, 1.56), Vector3(0.14, -0.46, 1.2), 0.13, 0.15, dk)
	L.cylr(up, Tg, 0.14, 1.2, -0.56, -0.38, 0.08, fr, 8)
	L.beam(up, Tg, Vector3(0.14, -0.46, 1.2), Vector3(0.42, -0.32, 1.2), 0.12, 0.13, fr)
	var gun := M.part(S, 3)
	var gr2: Array = L.rp(pal[5])
	L.bx(gun, Tg, 0.16, 0.8, -0.3, -0.18, 1.14, 1.36, gr2, Vector3(0.04, 0.0, 0.03))                         # receiver
	L.bx(gun, Tg, 0.8, 1.05, -0.28, -0.2, 1.2, 1.32, gr2)                                                    # fore-end
	L.cylf(gun, Tg, 1.05, 1.45, 0.03, 1.27, L.rp(DARK), 5, {}, -1.0, -0.24)                                  # barrel
	L.bx(gun, Tg, -0.12, 0.16, -0.29, -0.19, 1.2, 1.38, L.rp(DARK))                                          # stock
	var Tm := _pv(Tg, Vector3.ZERO, Vector3(0.0, 0.0, -0.42 * (1.0 - _load())))                              # magazine out and in
	L.bx(gun, Tm, 0.42, 0.56, -0.28, -0.2, 0.92, 1.14, L.rp(DARK))                                           # magazine
	L.bx(gun, Tg, 0.3, 0.6, -0.27, -0.21, 1.36, 1.44, L.rp(DARK))                                            # sight
	M.dline(gun, Tg, Vector3(0.2, -0.305, 1.25), Vector3(0.78, -0.305, 1.25), pal[1], Vector3(0, -1, 0))
	_flash(gun, Tg, Vector3(1.47, -0.24, 1.27), Vector3(1, 0, 0), 0.32)
	if _on("reload") and _stage() == 0:   # spent magazine falling clear
		L.bx(gun, Tb, 0.5, 0.64, -0.36, -0.28, 0.25, 0.47, L.rp(DARK))
	# head: sensor pod under a flat hood; it sweeps while standing and looks into a turn
	var hyw := 0.4 * _wvs("idle") + (0.3 * am if _on("turn_l") else 0.0) - (0.3 * am if _on("turn_r") else 0.0)
	var Th := _pv(Tb, Vector3(0.0, 0.0, 1.9), Vector3.ZERO, hyw, -0.12 * am if _on("reload") else 0.0)
	var hd := M.part(S, 4)
	L.bx(hd, Th, -0.2, -0.02, -0.16, 0.16, 1.78, 2.0, dk)                                                    # neck block
	L.cylz(hd, Th, 0.08, 0.0, 1.8, 1.96, 0.1, dk, 8)
	_fdisc(hd, Th, Vector3(0.185, 0.0, 1.88), 0.07, Color8(22, 24, 28), 8)
	_fdisc(hd, Th, Vector3(0.19, 0.0, 1.88), 0.04, pal[6], 6)
	L.bx(hd, Th, -0.24, 0.3, -0.25, 0.25, 1.98, 2.07, L.rp(pal[3]), Vector3(0.1, 0.05, 0.04))                 # hood
	M.dline(hd, Th, Vector3(-0.1, -0.2, 2.08), Vector3(-0.1, 0.2, 2.08), pal[1], Vector3(0, 0, 1))
	L.bx(hd, Tb, -0.16, 0.0, 0.26, 0.4, 1.86, 2.04, dk)                                                      # shoulder sensor box
	M.dpx(hd, Tb, Vector3(0.01, 0.33, 1.95), pal[6], Vector3(1, 0, 0))
	if machine:
		L.rod(hd, Tb, Vector3(-0.2, -0.2, 2.0), Vector3(-0.26 - 0.1 * (_wvs("idle", 0.5) + _wvs("move", 0.0, 2.0)), -0.2, 2.5), 0.012, L.rp(STEEL), 3)
		M.dline(up, Tb, Vector3(0.29, -0.2, 1.36), Vector3(0.29, 0.2, 1.36), CYAN, Vector3(1, 0, 0))
		L.bx(up, Tb, -0.3, 0.1, 0.34, 0.5, 1.84, 2.0, L.rp(DARK))                                            # shoulder launcher
		for q in 2:
			_fdisc(up, Tb, Vector3(0.11, 0.38 + q * 0.08, 1.92), 0.03, Color8(14, 14, 18), 5)
	else:
		M.dpx(hd, Th, Vector3(0.3, -0.18, 2.0), HOT, Vector3(1, 0, 0))
		V._team(hd, Th, -0.14, 0.14, 0.14, 2.075)


## The Guardian in use, at true size: the ball on the ground in front of a standing soldier (a plain stand-in
## figure, 1.8 m), and the field it throws: one curved wall in front of the soldier, 2.2 m high and about 2 m
## across, wrapping a little round each side. It covers the front only; flanks and back are open.
static func guardian_field(S: Array, T: Dictionary) -> void:
	guardian(S, T)
	var mn := M.part(S, 1)
	var sd: Array = L.rp(Color8(104, 112, 84))
	for s: float in [-1.0, 1.0]:
		L.bx(mn, T, -0.67, -0.53, 0.5 + s * 0.1 - 0.07, 0.5 + s * 0.1 + 0.07, 0.0, 0.9, L.rp(Color8(78, 84, 66)))
		L.bx(mn, T, -0.66, -0.54, 0.5 + s * 0.26 - 0.05, 0.5 + s * 0.26 + 0.05, 0.85, 1.45, sd)
	L.bx(mn, T, -0.7, -0.5, 0.32, 0.68, 0.9, 1.5, sd)
	L.cylz(mn, T, -0.6, 0.5, 1.52, 1.8, 0.12, L.rp(Color8(92, 98, 76)), 8)
	var fd := M.part(S, 5)
	var n := 10
	var m := 4
	var R := 1.15
	for i in m:
		var z0 := 2.2 * i / m
		var z1 := 2.2 * (i + 1) / m
		for k in n:
			var a := -1.05 + 2.1 * k / n
			var b := -1.05 + 2.1 * (k + 1) / n
			var p0 := Vector3(cos(a) * R - 0.55, sin(a) * R + 0.5, z0)
			var p1 := Vector3(cos(b) * R - 0.55, sin(b) * R + 0.5, z0)
			var p2 := Vector3(cos(b) * R - 0.55, sin(b) * R + 0.5, z1)
			var p3 := Vector3(cos(a) * R - 0.55, sin(a) * R + 0.5, z1)
			M.dpoly(fd, T, [p0, p1, p2, p3], Color(0.47, 0.86, 1.0, 0.2))
			if i == 0:
				M.dline(fd, T, p0, p1, Color(0.6, 0.9, 1.0, 0.5))
			if i == m - 1:
				M.dline(fd, T, p3, p2, Color(0.6, 0.9, 1.0, 0.7))
			if k == 0:
				M.dline(fd, T, p0, p3, Color(0.6, 0.9, 1.0, 0.6))
			if k == n - 1:
				M.dline(fd, T, p1, p2, Color(0.6, 0.9, 1.0, 0.6))


## Lit or painted rectangle: centre c, half-extent vectors hu and hv, facing nl.
static func _lit(pt: Dictionary, T: Dictionary, c: Vector3, hu: Vector3, hv: Vector3, col: Color, nl: Vector3) -> void:
	M.dpoly(pt, T, [c - hu - hv, c + hu - hv, c + hu + hv, c - hu + hv], col, nl)


## Round joint drive lying across the body (axis along r): dark drum, lighter hub cap on the outer side s, lit centre.
static func _drive(pt: Dictionary, T: Dictionary, c: Vector3, s: float, rad: float, hw: float, drum: Color, hub: Color, lamp: Color) -> void:
	L.cylr(pt, T, c.x, c.z, c.y - hw, c.y + hw, rad, L.rp(drum), 12)
	L.cylr(pt, T, c.x, c.z, c.y + s * hw, c.y + s * (hw + 0.025), rad * 0.62, L.rp(hub), 10)
	_lit(pt, T, c + Vector3(0, s * (hw + 0.027), 0), Vector3(rad * 0.2, 0, 0), Vector3(0, 0, rad * 0.2), lamp, Vector3(0, s, 0))


## AH-07 Aegis with the rifle in the shoulder, firing.
static func aegis_fire(S: Array, T: Dictionary) -> void:
	aegis(S, T, true)


## AH-07 at game size, 1.93 m (half a head taller than a soldier). The detailed model turns to noise at 19 pixels,
## so this is the same robot built from a few big parts with strong contrast, the way the game's soldiers are
## drawn: dark frame, light grey head, shoulder guards, shin plates and feet, one orange eye, an orange chest vent,
## an orange strip down each shin and a light rifle with a dark muzzle. Same stance and the same two rifle poses.
static func aegis_small(S: Array, T: Dictionary, fire := false) -> void:
	var un: Array = L.rp(Color8(34, 35, 40))
	var g0: Array = L.rp(Color8(70, 72, 78))
	var g1: Array = L.rp(Color8(118, 120, 126))
	var g2: Array = L.rp(Color8(172, 174, 178))
	var OR := Color8(255, 122, 36)
	var E := {"edge": false}
	# ANIM12: rifleman's walk (each foot planted 60 % of the cycle, pelvis lowest as the feet pass, rolling over the
	# stance leg); fire: the rifle in the shoulder kicks straight back and the muzzle climbs, shoulders rock back;
	# reload: rifle down and canted, the magazine out and a new one in; idle: weight shift, head scanning.
	var am := _amp()
	var t := _tt()
	var bob := 0.0
	var bp := 0.0
	var br := 0.0
	var byw := 0.0
	match String(A.get("set", "")):
		"idle":
			br = 0.035 * _wv()
			bob = -0.025 * absf(_wv())
		"move":
			bob = -0.045 * am * cos(TAU * 2.0 * (t - 0.05))   # MOTION12: lowest at double support
			br = 0.045 * am * sin(TAU * (t - 0.05))
			bp = -0.06 * am
		"fire":
			bp = 0.07 * _rock()
		"reload":
			bp = -0.06 * _lid()
		"turn_l":
			br = -0.08 * am
			byw = 0.22 * am
		"turn_r":
			br = 0.08 * am
			byw = -0.22 * am
	var Tb := _pv(T, Vector3(0, 0, 1.06), Vector3(0, 0, bob), byw, bp, br)
	var pt := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(0.0, s * 0.15, 1.06)
		var knee := Vector3(0.08 + s * 0.08, s * 0.22, 0.62)
		var ank := Vector3(-0.02 + s * 0.1, s * 0.28, 0.14)
		var h1 := _at(Tb, T, hip)
		var kf := _leg(hip, knee, ank, h1, ank + _gait12(0.5 if s > 0.0 else 0.0, 0.6, 0.6, 0.16, ank))
		var Tth := _seg(T, hip, knee, h1, kf[0])
		var Tsh := _seg(T, knee, ank, kf[0], kf[1])
		var Tft := _pv(T, Vector3.ZERO, (kf[1] as Vector3) - ank)
		L.beam(pt, Tth, hip, knee, 0.15, 0.16, g0, E)                                                 # thigh
		L.beam(pt, Tth, hip + Vector3(0.08, 0, -0.08), knee + Vector3(0.08, 0, 0.1), 0.15, 0.05, g1, E)   # thigh plate
		L.beam(pt, Tsh, knee, ank, 0.12, 0.13, g0, E)                                                 # shin frame
		L.beam(pt, Tsh, knee + Vector3(0.07, 0, -0.04), ank + Vector3(0.08, 0, 0.08), 0.15, 0.06, g2, E)   # shin plate
		M.dline(pt, Tsh, knee + Vector3(0.105, 0, -0.14), ank + Vector3(0.115, 0, 0.12), OR, Vector3(1, 0, 0))
		L.bx(pt, Tft, ank.x - 0.12, ank.x + 0.26, ank.y - 0.1, ank.y + 0.1, 0.0, 0.13, g1, Vector3(0.04, 0.0, 0.03), E)   # foot
	L.bx(pt, Tb, -0.11, 0.11, -0.16, 0.16, 0.98, 1.18, un, Vector3.ZERO, E)                          # pelvis
	var up := M.part(S, 2)
	L.bx(up, Tb, -0.1, 0.1, -0.13, 0.13, 1.16, 1.3, un, Vector3.ZERO, E)                             # waist
	L.bx(up, Tb, -0.19, 0.17, -0.22, 0.22, 1.28, 1.62, un, Vector3(0.02, 0.02, 0.03), E)             # chest
	L.bx(up, Tb, -0.26, -0.19, -0.15, 0.15, 1.32, 1.62, g0, Vector3.ZERO, E)                          # pack
	_lit(up, Tb, Vector3(-0.262, 0.0, 1.47), Vector3(0, 0.09, 0), Vector3(0, 0, 0.03), OR, Vector3(-1, 0, 0))
	L.bx(up, Tb, 0.15, 0.2, -0.17, 0.17, 1.36, 1.6, g0, Vector3.ZERO, E)                             # chest plate
	_lit(up, Tb, Vector3(0.203, 0.07, 1.5), Vector3(0, 0.06, 0), Vector3(0, 0, 0.07), OR, Vector3(1, 0, 0))   # vent
	L.rod(up, Tb, Vector3(-0.17, 0.12, 1.64), Vector3(-0.18 - 0.08 * (_wvs("idle", 0.5) + _wvs("move", 0.0, 2.0)), 0.12, 2.16), 0.012, un, 3)   # aerial
	for s: float in [-1.0, 1.0]:
		L.bx(up, Tb, -0.15, 0.15, s * 0.27, s * 0.45, 1.46, 1.7, g1, Vector3(0.03, 0.02, 0.04), E)  # shoulder guard
		_lit(up, Tb, Vector3(0.0, s * 0.452, 1.6), Vector3(0.05, 0, 0), Vector3(0, 0, 0.05), OR, Vector3(0, s, 0))
	var ga := Vector3(0.02, 0.24, 1.5) if fire else Vector3(0.1, 0.24, 1.3)
	var gb := Vector3(1.12, 0.18, 1.48) if fire else Vector3(0.72, -0.66, 1.12)
	var gd := gb - ga
	var gp := 0.18 * _kick() + 0.03 * _wvs("idle", 0.25)
	var gr := 0.0
	var gdd := gd.normalized() * (-0.12 * _kick())
	if _on("reload"):
		gp = -0.3 * _lid() - 0.04 * am
		gr = 0.5 * _lid()
		gdd = Vector3(-0.06, 0.1, -0.1) * _lid()
	var Tg := _pv(Tb, ga, gdd, 0.0, gp, gr)
	var el_r := Vector3(0.02, 0.44, 1.28) if fire else Vector3(-0.05, 0.46, 1.24)
	var el_l := Vector3(0.32, -0.34, 1.3) if fire else Vector3(0.22, -0.44, 1.26)
	for e: Array in [[1.0, el_r, ga + gd * 0.3], [-1.0, el_l, ga + gd * 0.62]]:
		var s: float = e[0]
		var el: Vector3 = e[1]
		var hn: Vector3 = e[2]
		L.beam(up, Tg, Vector3(0.0, s * 0.34, 1.52), el, 0.11, 0.12, un, E)                          # upper arm
		L.beam(up, Tg, el, hn, 0.12, 0.13, g1, E)                                                    # forearm
	var gun := M.part(S, 3)
	L.beam(gun, Tg, ga, ga + gd * 0.84, 0.07, 0.12, g2, E)                                           # rifle
	L.beam(gun, Tg, ga + gd * 0.84, gb, 0.045, 0.05, un, E)                                          # barrel and muzzle
	var Tm := _pv(Tg, Vector3.ZERO, Vector3(0, 0, -0.4 * (1.0 - _load())))
	L.beam(gun, Tm, ga + gd * 0.42 - Vector3(0, 0, 0.06), ga + gd * 0.45 - Vector3(0, 0, 0.24), 0.06, 0.09, g0, E)   # magazine
	if fire and _rest():
		M.dpoly(gun, T, [gb + Vector3(0, 0, 0.05), gb + gd.normalized() * 0.22, gb - Vector3(0, 0, 0.05)], HOT, Vector3.ZERO)
	_flash(gun, Tg, gb, gd, 0.22)
	var hd := M.part(S, 4)
	var hyw := 0.45 * _wvs("idle") + (0.25 * am if _on("turn_l") else 0.0) - (0.25 * am if _on("turn_r") else 0.0)
	var Th := _pv(Tb, Vector3(0.02, 0, 1.7), Vector3.ZERO, hyw, -0.15 * _lid())
	Th = M.sub(Th, Vector3(0.02, 0.0, 0.0), 0.0 if fire else -0.55)
	L.cylz(hd, Th, 0.0, 0.0, 1.6, 1.72, 0.06, un, 6, E)                                            # neck
	L.bx(hd, Th, -0.12, 0.14, -0.15, 0.15, 1.72, 1.86, g0, Vector3.ZERO, E)                         # head
	L.bx(hd, Th, -0.14, 0.17, -0.17, 0.17, 1.86, 1.93, g2, Vector3(0.04, 0.02, 0.02), E)             # brow slab
	_lit(hd, Th, Vector3(0.142, 0.02, 1.79), Vector3(0, 0.12, 0), Vector3(0, 0, 0.05), Color8(34, 35, 40), Vector3(1, 0, 0))   # face band
	_lit(hd, Th, Vector3(0.144, -0.08, 1.79), Vector3(0, 0.05, 0), Vector3(0, 0, 0.05), OR, Vector3(1, 0, 0))                 # eye


static func aegis_small_fire(S: Array, T: Dictionary) -> void:
	aegis_small(S, T, true)


# ------------------------------------------------------------------ HD12 surface detail (G12 slice 12, docs/g12/HD12_CONTRACT.md)
## Detail that only the hi-def sheet (twice the pixel density) can show. tools/art/g12_catalog.gd calls hd_detail on
## the built model (world metres, true size) only while it draws the @2x sheet, so the normal sheets, and every other
## lane that preloads this file, draw exactly what they drew before. Everything here is a decal on an existing face:
##   panel seams (Machine plates get a lit lip beside each seam), rivet rows round Human plates, access hatches on
##   large decks, intake / vent grilles on side plates, scratches and grime, a glint on every glass pane.
##   Lights (Machine cyan lines, red-orange eyes, amber and lens points) are thickened to 2 x 2 hi-def pixels, so
##   they keep the size they have on the normal sheet instead of shrinking to half.
const HD_PX := 0.03125      # world metres along (+f, -r) that move a point one hi-def pixel to the right
const HD_PZ := 0.051        # world metres of height that move a point one hi-def pixel up
const HD_GLINT := Color8(206, 236, 240)


## thick: small rotor drones, whose blades and struts are single-pixel lines; each opaque line is drawn two hi-def
## pixels wide so the frame keeps the outline it has on the normal sheet.
static func hd_detail(S: Array, machine: bool, seed: int, k := 2.0, thick := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for p in S:
		if p.has("draw"):
			continue
		var pre: Array = []
		var post: Array = []
		var best: Dictionary = {}
		var best_a := 0.0
		for fc in p.f:
			_hd_tone_fix(fc, k)
			var a := _hd_area(fc.w)
			if a >= 0.3 and not bool(fc.team) and not bool(fc.glass):
				_hd_face(pre, fc, a, machine, rng)
				if (fc.n as Vector3).z > 0.8 and a > best_a:
					best_a = a
					best = fc
		if best_a > 1.6:
			_hd_hatch(pre, best, machine)
		for d in p.dec:
			_hd_light(post, d, thick)
		p.dec = pre + (p.dec as Array) + post
		# The renderer lets a decal through when it is up to M.ZDEC metres behind the surface in front of it. At k times
		# the size the same embedding is k times deeper, so lights and lines that sit in a curved hull would vanish.
		# Every decal moves toward the camera (along the view, so not one pixel moves on screen) by the difference.
		var dz: Vector3 = M.VIEW * (M.ZDEC * (1.0 - 1.0 / k))
		for d in p.dec:
			if d.has("a"):
				d.a = (d.a as Vector3) + dz
			if d.has("b"):
				d.b = (d.b as Vector3) + dz
			if d.has("w"):
				var dw: PackedVector3Array = (d.w as PackedVector3Array).duplicate()
				for i in dw.size():
					dw[i] += dz
				d.w = dw


## The renderer darkens faces low on the hull (0.05..0.95 m up). Placed at twice the size the band would move, so
## the face's tone step is corrected to stay what it is on the normal sheet.
static func _hd_tone_fix(fc: Dictionary, k: float) -> void:
	if int(fc.t) >= 0:
		return
	var z := (fc.c as Vector3).z
	var g1 := int(z < 0.95 and z > 0.05)
	var g2 := int(z * k < 0.95 and z * k > 0.05)
	fc.dt = int(fc.dt) + g2 - g1


static func _hd_area(w: PackedVector3Array) -> float:
	var a := Vector3.ZERO
	for i in w.size():
		a += w[i].cross(w[(i + 1) % w.size()])
	return a.length() * 0.5


static func _hd_cols(fc: Dictionary) -> Array:
	var rp: Array = fc.rp
	var t: int = fc.t if int(fc.t) >= 0 else M.tone(fc.n)
	if int(fc.t) < 0 and (fc.c as Vector3).z < 0.95 and (fc.c as Vector3).z > 0.05:
		t -= 1
	t = clampi(t + int(fc.dt), 0, rp.size() - 1)
	var base: Color = rp[t]
	var dk: Color = (rp[maxi(t - 1, 0)] as Color).darkened(0.22 if t > 0 else 0.35)
	var lt: Color = (rp[mini(t + 1, rp.size() - 1)] as Color).lightened(0.06 if t < rp.size() - 1 else 0.14)
	return [base, dk, lt]


static func _dl(out: Array, a: Vector3, b: Vector3, col: Color, n: Vector3) -> void:
	out.append({"k": "line", "a": a + n * 0.012, "b": b + n * 0.012, "col": col, "n": n})


static func _dp(out: Array, a: Vector3, col: Color, n: Vector3) -> void:
	out.append({"k": "px", "a": a + n * 0.012, "col": col, "team": false, "n": n})


## Seams, rivets, grilles and wear on one face (world metres; the face is flat and nearly convex).
static func _hd_face(out: Array, fc: Dictionary, area: float, machine: bool, rng: RandomNumberGenerator) -> void:
	var w: PackedVector3Array = fc.w
	var n: Vector3 = fc.n
	var c: Vector3 = fc.c
	var cols := _hd_cols(fc)
	var dk: Color = cols[1]
	var lt: Color = cols[2]
	var u := Vector3.ZERO
	for i in w.size():
		var e := w[(i + 1) % w.size()] - w[i]
		if e.length() > u.length():
			u = e
	if u.length() < 0.05:
		return
	u = u.normalized()
	var v := n.cross(u).normalized()
	var q := PackedVector3Array()   # outline inset 0.09 m
	for p in w:
		var r := (p - c).length()
		q.append(c + (p - c) * maxf(0.0, 1.0 - 0.09 / maxf(r, 0.001)))
	var ux := Vector2(1e9, -1e9)
	var vx := Vector2(1e9, -1e9)
	for p in q:
		ux = Vector2(minf(ux.x, (p - c).dot(u)), maxf(ux.y, (p - c).dot(u)))
		vx = Vector2(minf(vx.x, (p - c).dot(v)), maxf(vx.y, (p - c).dot(v)))
	# seams across the long axis every pitch metres, one along it on a wide face
	var pitch := 0.95 if machine else 1.25
	if area >= 0.8 and ux.y - ux.x > pitch * 1.4:
		var m := int(floor((ux.y - ux.x) / pitch))
		for j in range(1, m + 1):
			var x0 := ux.x + (ux.y - ux.x) * float(j) / float(m + 1)
			var seg := _hd_clip(q, c, u, v, x0, true)
			if seg.size() == 2:
				_dl(out, seg[0], seg[1], dk, n)
				if machine:
					_dl(out, seg[0] + u * 0.035, seg[1] + u * 0.035, lt, n)
	if area >= 1.2 and vx.y - vx.x > 1.3:
		var seg2 := _hd_clip(q, c, u, v, 0.0, false)
		if seg2.size() == 2:
			_dl(out, seg2[0], seg2[1], dk, n)
			if machine:
				_dl(out, seg2[0] + v * 0.035, seg2[1] + v * 0.035, lt, n)
	# Human plates: rivet rows round the inset outline. Machine plates: a lit lip along the outline instead
	if not machine:
		for i in q.size():
			var a := q[i]
			var b := q[(i + 1) % q.size()]
			var ln := a.distance_to(b)
			var cnt := int(ln / 0.24)
			for j in range(1, cnt):
				_dp(out, a.lerp(b, float(j) / float(cnt)), dk, n)
	elif area >= 0.6:
		for i in q.size():
			var a := q[i]
			var b := q[(i + 1) % q.size()]
			if a.distance_to(b) > 0.5 and ((a + b) * 0.5 - c).dot(Vector3(0.55, -0.35, 0.75)) > 0.0:
				_dl(out, a, b, lt, n)
	# grilles on side plates
	if absf(n.z) < 0.55 and area >= 0.45 and area < 4.0 and rng.randf() < 0.45:
		var gl := minf(0.42, (ux.y - ux.x) * 0.35)
		var gx := ux.x + (ux.y - ux.x) * (0.25 + 0.5 * rng.randf())
		for j in 4:
			var o := c + u * (gx + (j - 1.5) * 0.07)
			_dl(out, o - v * gl * 0.5, o + v * gl * 0.5, dk, n)
	# wear: scratches on the upper faces, grime low down
	var nw := mini(14, int(area * (3.0 if n.z > 0.5 else 1.5)))
	for j in nw:
		var p := c + u * lerpf(ux.x, ux.y, rng.randf()) + v * lerpf(vx.x, vx.y, rng.randf())
		if n.z > 0.5:
			_dp(out, p, lt.lightened(0.12), n)
			if rng.randf() < 0.5:
				_dp(out, p + u * 0.04, lt, n)
		elif c.z < 1.2:
			_dp(out, p, (cols[0] as Color).darkened(0.25).lerp(Color8(70, 58, 40), 0.3), n)


## The part of the line (across: u = x0, else v = 0) that lies inside the convex outline q.
static func _hd_clip(q: PackedVector3Array, c: Vector3, u: Vector3, v: Vector3, x0: float, across: bool) -> Array:
	var ts: Array = []
	for i in q.size():
		var a := q[i] - c
		var b := q[(i + 1) % q.size()] - c
		var sa := (a.dot(u) - x0) if across else a.dot(v)
		var sb := (b.dot(u) - x0) if across else b.dot(v)
		if (sa <= 0.0 and sb > 0.0) or (sb <= 0.0 and sa > 0.0):
			var p := a.lerp(b, sa / (sa - sb))
			ts.append(p.dot(v) if across else p.dot(u))
	if ts.size() < 2:
		return []
	ts.sort()
	var t0: float = ts[0]
	var t1: float = ts[ts.size() - 1]
	if t1 - t0 < 0.3:
		return []
	if across:
		return [c + u * x0 + v * t0, c + u * x0 + v * t1]
	return [c + u * t0, c + u * t1]


## An access hatch on the largest deck of a part: a frame with a shadowed lower edge, a lit upper edge, a handle.
static func _hd_hatch(out: Array, fc: Dictionary, machine: bool) -> void:
	var n: Vector3 = fc.n
	var c: Vector3 = fc.c
	var cols := _hd_cols(fc)
	var u := Vector3(1, 0, 0) - n * n.x
	if u.length() < 0.1:
		u = Vector3(0, 1, 0) - n * n.y
	u = u.normalized()
	var v := n.cross(u).normalized()
	var o := c - u * 0.35 + v * 0.18
	var hu := u * (0.22 if machine else 0.28)
	var hv := v * 0.2
	var k := [o - hu - hv, o + hu - hv, o + hu + hv, o - hu + hv]
	for i in 4:
		var a: Vector3 = k[i]
		var b: Vector3 = k[(i + 1) % 4]
		var lit := ((a + b) * 0.5 - o).dot(Vector3(-0.55, 0.35, 0.0)) > 0.0
		_dl(out, a, b, cols[2] if lit else cols[1], n)
	_dp(out, o + hu * 0.6, cols[1], n)
	if machine:
		_dp(out, o - hu * 0.6, cols[1], n)


static func _hd_is_light(col: Color) -> bool:
	return col.a > 0.98 and col.v > 0.8 and col.s > 0.4


## Lights to 2 x 2 hi-def pixels (eyes, lamps) and two pixels wide (light lines); a glint on glass.
static func _hd_light(out: Array, d: Dictionary, thick := false) -> void:
	var col: Color = d.col
	match String(d.k):
		"px":
			if _hd_is_light(col):
				for off: Vector3 in [Vector3(HD_PX, -HD_PX, 0), Vector3(0, 0, -HD_PZ), Vector3(HD_PX, -HD_PX, -HD_PZ)]:
					var d2 := d.duplicate()
					d2.a = (d.a as Vector3) + off
					out.append(d2)
		"line":
			if _hd_is_light(col) or (thick and col.a > 0.98):
				for off: Vector3 in ([Vector3(0, 0, -HD_PZ), Vector3(HD_PX, -HD_PX, 0)] if thick else [Vector3(0, 0, -HD_PZ)]):
					var d2 := d.duplicate()
					d2.a = (d.a as Vector3) + off
					d2.b = (d.b as Vector3) + off
					out.append(d2)
		"poly":
			if col == GLASS and (d.w as PackedVector3Array).size() >= 3:
				var w: PackedVector3Array = d.w
				var cc := Vector3.ZERO
				for p in w:
					cc += p
				cc /= float(w.size())
				var a := w[0].lerp(cc, 0.3)
				var b := w[1].lerp(cc, 0.3)
				out.append({"k": "line", "a": a.lerp(b, 0.2), "b": a.lerp(b, 0.55), "col": HD_GLINT, "n": d.n})
				out.append({"k": "px", "a": w[2].lerp(cc, 0.35), "col": HD_GLINT, "team": false, "n": d.n})
