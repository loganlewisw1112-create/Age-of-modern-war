extends RefCounted
## G12 timber (wood12b; layered yard work wood12pb 2026-12-06): what a wood building shows from the sim's w12 state.
## The building draws its fixed scene (state rot_<f>_b) under the parked vehicle, the scene's front layer rot_<f>_fr
## after the vehicle, and its moving parts as cropped states (own pivot) at their own depth (state "dy", pixels
## below the building's pivot): pile p<n>, saw s0 / s<bd>_<j>_<k>, workers w1_<k> / w2_<k>, sawn bundle n<m>_<u>,
## transfer device dr / d<t|p>_<fr> / d<t|p><slot>_<fr> / dc_<fr> (names: tools/art/g12_wood_buildings.gd).
## Snapshot (sim thread, land on): per building [logs, max, saw, sp*1000, xf*1000, src (0 none, 1 pile, 2 truck), bd,
## log on the table 0/1, boards sawn in all, device frame (-1 rest), device slot; while the device rests: 1 + the fall
## frame of the log the parked vehicle has just let go onto the pile, 0 none; while it works: its slot + 1000 x (1 +
## that fall frame, 0 none)].
## The fall (wood12b7, Human A and Shadow; real time fall12 2026-12-07): the vehicle's own crane lets go of the log at
## rules drop (0.75 of its unload cycle, up), when the sim puts it on the pile. From that tick the pile shows logs - 1
## and the log falling into slot logs - 1 (state fl<slot>_<frame>): frame j from j * FALL_DT to (j + 1) * FALL_DT
## seconds after the release, FALL_N[def][slot] frames, then the full pile. The fall keeps this pace while the vehicle
## starts its next cycle, waits or drives off, and while the yard device works, except at the Human A Timber Yard
## when the device's grapple reaches the pile slots first: the rolling log settles at once (see snap).
const RenderSnap = preload("res://sim/render_snap.gd")
const T12 = preload("res://sim/systems/timber12.gd")

const KEY := "wood12b"
const DEFS := {"a_timber_yard": true, "b_sawmill": true, "x_cutters_camp": true}
const KS := 8                     # frames of one board pass (6 cutting, 2 the board going onto the bundle)
const NF := 47                    # device frames per cycle
const SEG := [16, 14, 5, 12]      # device frames in [0, pick), [pick, hold), [hold, drop), [drop, 1)
const SLOT0 := 10                 # frames SLOT0..SLOT1 depend on the log's slot
const SLOT1 := 17
const BCAP := {"a_timber_yard": 15, "b_sawmill": 12, "x_cutters_camp": 12}
const FALL := {"a_timber_yard": true, "x_cutters_camp": true}   # Human B drops its hitch on the ground: no fall
const FALL_DT := 0.1              # seconds per fall frame (two sim ticks)
## Fall frames per pile slot: the log drops under real gravity, bounces a little and rolls into its slot
## (tools/art/g12_wood_bld_models.gd fall_n; the generator's WOOD12B_FALL check fails if these differ).
const FALL_N := {"a_timber_yard": [8, 8, 11, 11, 15, 15, 7, 9, 9, 12, 12, 6, 7, 13, 13, 6, 8, 8, 5, 6],
	"x_cutters_camp": [8, 8, 9, 11, 11, 8, 7, 10, 10, 7, 8, 8, 6, 6, 6]}
static var _registered := false
static var _bsum := {}            # building id -> [logs sawn, boards they gave] (sim thread only)
static var _fl := {}              # building id -> [logs after the last release, its tick] (sim thread only)


static func register() -> void:
	if _registered:
		return
	_registered = true
	# a method callable on this script, not a lambda (a lambda in RenderSnap's static table crashed Godot at exit)
	RenderSnap.register_g71(KEY, Callable(load("res://presentation/view/wood12_bld_view.gd"), "snap"))


## Device frame state name (no rot_<f>_ prefix): fr < 0 rest; frames 30.. are the same for both sources.
static func dev_name(src: String, k: int, fr: int) -> String:
	if fr < 0:
		return "dr"
	if fr >= 30:
		return "dc_%d" % fr
	var s := "t" if src == "truck" else "p"
	if fr >= SLOT0 and fr <= SLOT1:
		return "d%s%d_%d" % [s, k, fr]
	return "d%s_%d" % [s, fr]


## Device frame from the cycle phase xf and the rules' phase points.
static func dev_frame(xf: float, pick: float, hold: float, drop: float) -> int:
	if xf < 0.0:
		return -1
	var b := [0.0, pick, hold, drop, 1.0]
	var f0 := 0
	for i in 4:
		if xf < float(b[i + 1]) or i == 3:
			var u := clampf((xf - float(b[i])) / maxf(float(b[i + 1]) - float(b[i]), 0.0001), 0.0, 0.9999)
			return mini(f0 + int(u * float(SEG[i])), NF - 1)
		f0 += int(SEG[i])
	return NF - 1


static func _boards_total(bid: int, sawn: int) -> int:
	var c: Array = _bsum.get(bid, [0, 0])
	if int(c[0]) > sawn:
		c = [0, 0]
	var n := int(c[1])
	for i in range(int(c[0]), sawn):
		n += T12.boards(bid, i)
	_bsum[bid] = [sawn, n]
	return n


static func snap(w, sn: Dictionary) -> Dictionary:
	var out := {}
	if not bool(w.cfg.get("land", false)):
		return out
	var R: Dictionary = T12.rules()
	var pick := float(R.get("pick", 0.35))
	var drop := float(R.get("drop", 0.75))
	var hold := float(R.get("hold", drop))
	var st: Dictionary = sn.get("statics", {})
	for id in st:
		if not DEFS.has(String((st[id] as Dictionary).get("def", ""))):
			continue
		var e = w.entities.get(id)
		if not (e is Dictionary):
			continue
		var t = (e as Dictionary).get("w12")
		if not (t is Dictionary):
			continue
		var logs := int(t.get("logs", 0))
		var sp := float(t.get("sp", 0.0))
		var xf := float(t.get("xf", -1.0))
		var bd := int(t.get("bd", 0))
		var srcs := String(t.get("src", ""))
		var src := 0 if xf < 0.0 else (2 if srcs == "truck" else (1 if srcs == "pile" else 0))
		var bed := 1 if sp > 0.0 or (bd > 0 and (xf < 0.0 or xf >= drop)) else 0
		var total := _boards_total(int(id), int(t.get("sawn", 0))) + (int(floor(sp * float(bd) + 0.0005)) if bed == 1 else 0)
		var fr := dev_frame(xf, pick, hold, drop)
		var def := String((st[id] as Dictionary).get("def", ""))
		var fall := _fall_frame(w, int(id), def, logs, drop) if logs > 0 and FALL.has(def) and not (w is Dictionary) else 0
		if fall > 0 and src == 1 and fr >= SLOT0 and def == "a_timber_yard":
			# the Human A yard device's grapple has reached the pile slots (the frames that depend on the slot) while the
			# top log, the one it will grip, is still rolling: the log settles into its slot now, so the grapple never
			# closes on a moving log. Shadow's device is never this early (its longest fall ends first).
			fall = 0
			_fl.erase(int(id))
		var slot := 0
		if src > 0 and fr >= SLOT0 and fr <= SLOT1:
			var count := logs
			if src == 2:
				var v = T12._vehicle(w, int(id))
				count = int((v.w12 as Dictionary).get("load", 0)) if v != null and v.get("w12") is Dictionary else 0
			slot = maxi(0, count - 1) if xf < pick else count
		slot = fall if fr < 0 else slot + 1000 * fall
		out[id] = PackedInt32Array([logs, int(t.get("max", 0)), clampi(int(t.get("saw", 0)), 0, 2), int(sp * 1000.0), int(xf * 1000.0),
			src, bd, bed, total, fr, slot])
	return out


## 1 + the fall frame of the log the parked vehicle let go into pile slot logs - 1, 0 when none is falling. The release
## tick is noted when the vehicle's unload phase is past drop (the tick the sim put the log on the pile, worked back
## from the phase); the frame then follows the sim's ticks, so the fall keeps its real pace after that cycle ends.
static func _fall_frame(w, bid: int, def: String, logs: int, drop: float) -> int:
	var tick := int(w.tick)
	var tr := float(SimWorld.TICK_RATE)
	var c: Array = _fl.get(bid, [])
	var v = T12._vehicle(w, bid)
	if v != null and v.get("w12") is Dictionary:
		var vw: Dictionary = v.w12
		var up := float(vw.get("up", 0.0))
		if String(vw.get("st", "")) == "unload" and up >= drop and up < 1.0:
			var sec := float(T12._vrule(String(v.def)).get("unload", 1.6))
			var rel := tick - int(floor((up - drop) * sec * tr + 0.000001))
			if c.size() != 2 or int(c[0]) != logs or absi(int(c[1]) - rel) > 2:
				c = [logs, rel]
				_fl[bid] = c
	if c.size() != 2 or int(c[0]) != logs or int(c[1]) > tick:
		_fl.erase(bid)
		return 0
	var j := int(floor(float(tick - int(c[1])) / (FALL_DT * tr) + 0.000001))
	var n: Array = FALL_N.get(def, [])
	if logs - 1 >= n.size() or j >= int(n[logs - 1]):
		_fl.erase(bid)
		return 0
	return 1 + j


static func _snap_of(id: int, e: Dictionary, sn: Dictionary):
	if not DEFS.has(String(e.get("def", ""))):
		return null
	register()
	if not bool(e.get("built", true)) or float(e.get("hp", 1.0)) < 0.5:
		return null
	var g = (sn.get("g71", {}) as Dictionary).get(KEY)
	if not (g is Dictionary):
		return null
	return (g as Dictionary).get(id)


## The base state's appearance: "b" (the fixed scene) when the building shows its timber state, else "" (the built
## picture with no timber state: land off, under construction, or damaged under half health).
static func appearance(id: int, e: Dictionary, sn: Dictionary) -> String:
	return "b" if _snap_of(id, e, sn) != null else ""


## The parts to draw over the base: [[appearance, front (drawn after the parked vehicle)], ...]; "fr" is the scene's
## front layer. Empty when the base is the plain built picture.
static func parts(id: int, e: Dictionary, sn: Dictionary) -> Array:
	var v = _snap_of(id, e, sn)
	if v == null:
		return []
	var def := String(e.get("def", ""))
	var out: Array = [["fr", true]]
	var logs := clampi(int(v[0]), 0, int(v[1]) if int(v[1]) > 0 else 99)
	var v10 := int(v[10])
	var fl := (v10 if int(v[9]) < 0 else v10 / 1000) - 1 if FALL.has(def) else -1
	var nfl: Array = FALL_N.get(def, [])
	if logs > 0 and fl >= 0 and logs - 1 < nfl.size():   # the log the vehicle let go is still falling into slot logs - 1
		out.append(["fl%d_%d" % [logs - 1, mini(fl, int(nfl[logs - 1]) - 1)], false])
	elif logs > 0:
		out.append(["p%d" % logs, false])
	var bd := int(v[6])
	var k := 0
	if int(v[7]) == 1 and bd >= 5 and bd <= 7:
		var q := float(v[3]) / 1000.0 * float(bd)
		var j := mini(int(floor(q)), bd - 1)
		k = clampi(int(floor((q - float(j)) * float(KS))), 0, KS - 1)
		out.append(["s%d_%d_%d" % [bd, j, k], false])
	else:
		out.append(["s0", false])
	var saw := int(v[2])
	if saw >= 1:
		out.append(["w1_%d" % k, false])
	if saw >= 2:
		out.append(["w2_%d" % k, false])
	var C := int(BCAP.get(def, 12))
	var B := int(v[8])
	out.append(["n%d_%d" % [B % C, (B / C) % 2], false])
	var src := int(v[5])
	var fr := int(v[9])
	out.append([dev_name("truck" if src == 2 else "pile", v10 % 1000, fr if src > 0 else -1), src == 2 and fr >= 0 and fr < 30])
	return out
