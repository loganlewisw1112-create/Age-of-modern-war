extends SceneTree
## G13 slice 2 ART1: in-game sprites of the Dray freight carrier (a_g13_carrier), cut from the APPROVED model
## (tools/art/g13_carrier_model.gd, unchanged) with the same renderer, light, seeds and cell pipeline as the approved contact
## sheet (tools/art/g13_carrier_sheet.gd, docs/g13/carrier/). The passenger vehicle is never drawn here: the game draws it
## from its own sprite at deck_anchor. Two sheets of 8 facing rows: units/a_g13_carrier.png (idle, idle12, move12, turn)
## and units/a_g13_carrier_states.png (crab, spin, damage, kneel, towers, ramps, arms and chocks, lamps, pallets).
##   godot --headless --path . -s tools/art/g13_carrier_sprites.gd -- --gen [--out=res://assets/art/g13_carrier/]   then -- --hd [--out=...] (same folder)
##   godot --headless --path . -s tools/art/g13_carrier_sprites.gd -- --damage[=<log file>] [--out=...]   the damage layer only (B-330)
##   godot --headless --path . -s tools/art/g13_carrier_sprites.gd -- --diff=<log file>     (cells vs docs/g13/carrier/*.png)
##   godot --headless --path . -s tools/art/g13_carrier_sprites.gd -- --size=<log file>
##   godot --headless --path . -s tools/art/g13_carrier_sprites.gd -- --contact=<abs dir> [--apc-src=<dir>]
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const H = preload("res://tools/art/g6_lib.gd")
const CN = preload("res://tools/art/g7_cn_lib.gd")
const K = preload("res://tools/art/g13_carrier_model.gd")

const OUT := "res://assets/art/g13_carrier/"
const DOCS := "res://docs/g13/carrier/"
const UNIT := "a_g13_carrier"
const W := 600
const HH := 330
const PIV := Vector2(300, 215)
const GROUND := Color8(92, 104, 70)
const CRAB_DEG := 40.0              # one crab angle everywhere (the contact sheet's pages said 34 and 40)
const MOVE_DEG := 22.5              # tyre turn per move12 frame; 8 frames = 180 deg = two repeats of the 4-lug pattern
const HD_K := 2
const PALE := Color8(204, 208, 196)       # tread bars on the move frames: a full tone lighter than the tyre
const SPOKE := Color8(30, 32, 30)         # dark spokes across the pale rim
const MOVE_FRAMES := 8
const RIDE_H := 0.07               # move12 suspension ride (MOTION12_CONTRACT.md:47): heave in m, about 1 px at 1x ...
const RIDE_P := 0.009               # ... pitch in rad (an end of the deck moves 0.07 m) ...
const RIDE_R := 0.008               # ... and roll in rad (0.02 m at the deck edge)
const TYRE_R := 0.35
const FLAMES := [Color8(255, 120, 30), Color8(255, 226, 110), Color8(255, 120, 40), Color8(255, 90, 20)]   # the model's flame and ember colours
const DMG_JSON := "units/damage/damage.json"   # the manifest's "damage" entry: what --damage writes (frames, planes, fires)
const SMOKE_FILE := "units/damage/%s_smoke.webp" % UNIT
const SMOKE_N := 6                  # pictures of the smoke loop: one puff's rise to the place of the next
const DMG_COLS := 13                # cells a row in a damage file

var _out := OUT
var _smoke_cell := Rect2i()          # _gen_smoke: the smoke's own cell, in carrier cell px
var _imgs: Dictionary = {}          # "<frame>|<row>" -> {raw, mask, x, y}   (cropped to the used rect of the frame, full cell offsets)
var _tinted: Dictionary = {}        # cell name -> Image 600 x 330 (tinted, smoke over it), for the diff
var _lamp_pts: Dictionary = {}
var _ls := 1.0                      # size of the layer parts (chocks, rings, binders) against the first design, tuned by --layerfit


func _init() -> void:
	var mode := ""
	var arg := ""
	for s in OS.get_cmdline_user_args():
		var t := String(s)
		if t == "--gen":
			mode = "gen"
		elif t.begins_with("--out="):
			_out = t.substr(6)
		elif t.begins_with("--diff="):
			mode = "diff"
			arg = t.substr(7)
		elif t == "--damage" or t.begins_with("--damage="):
			mode = "damage"
			arg = t.substr(9)
		elif t == "--hd":
			mode = "hd"
		elif t == "--layerfit":
			mode = "layerfit"
		elif t.begins_with("--hdmatch="):
			mode = "hdmatch"
			arg = t.substr(10)
		elif t.begins_with("--size="):
			mode = "size"
			arg = t.substr(7)
		elif t.begins_with("--contact="):
			mode = "contact"
			arg = t.substr(10)
		elif t.begins_with("--apc-src="):
			K.apc_dir = t.substr(10)
	match mode:
		"gen":
			_gen()
		"diff":
			_diff(arg)
		"hd":
			_gen_hd()
		"damage":
			_gen_damage(arg)
		"hdmatch":
			_hd_match(arg)
		"layerfit":
			_layer_fit()
		"size":
			_size(arg)
		"contact":
			_contact(arg)
		_:
			print("usage: -- --gen | --hd | --damage[=<log>] | --hdmatch=<log> | --diff=<log> | --size=<log> | --contact=<abs dir>")
	quit()


# ------------------------------------------------------------------ frame lists
func _a(o := {}) -> Dictionary:
	var d := {"zd": K.ZD_TRAVEL, "tw": 1.0, "clamp": 0.0, "load": "none", "lf": K.APC_LF, "dir": 1.0, "lamps": false, "rampA": 0.0, "rampB": 0.0, "team13": true}
	d.merge(o, true)
	return d


## [sheet, frame name, params]. Params that equal an approved contact-sheet cell are written the same way as g13_carrier_sheet.gd.
func _specs() -> Array:
	var s: Array = []
	s.append(["main", "idle", _a()])
	# idle12: three different looks of a live machine: beacon lit with the engine shaking the hull up, then beacon dark with it shaken down and tilted
	s.append(["main", "idle12_1", _a({"beacon": true, "ride": Vector3(0.07, 0.0, 0.0)})])
	s.append(["main", "idle12_2", _a({"beacon": false, "ride": Vector3(-0.07, 0.010, -0.008)})])
	for i in MOVE_FRAMES:
		s.append(["main", "move12_%d" % i, _a({"spin": -deg_to_rad(MOVE_DEG) * i, "marks": true, "ride": _move_ride(i)})])
	s.append(["main", "turn_l12", _a({"mode": 1, "steer": deg_to_rad(-20.0), "marks": true})])
	s.append(["main", "turn_r12", _a({"mode": 1, "steer": deg_to_rad(20.0), "marks": true})])
	var st := "states"
	s.append([st, "crab_l", _a({"mode": 1, "steer": deg_to_rad(-CRAB_DEG)})])
	s.append([st, "crab_r", _a({"mode": 1, "steer": deg_to_rad(CRAB_DEG)})])
	s.append([st, "spin", _a({"mode": 2, "steer": 1.0})])
	for i in 4:      # kneel: the deck comes down 0.10 m, towers still up. rise plays it backwards
		s.append([st, "kneel_%d" % i, _a({"zd": 0.90 - 0.10 * i / 3.0})])
	for i in 4:      # towers sink flush (kneeled). towers_up plays it backwards
		s.append([st, "towers_%d" % i, _a({"zd": 0.80, "tw": 1.0 - i / 3.0})])
	for i in 4:      # ramp A / ramp B down on the floor, kneeled with the towers flush. ramp_up plays it backwards
		s.append([st, "ramp_a_%d" % i, _a({"zd": 0.80, "tw": 0.0, "rampA": i / 3.0})])
	for i in 4:
		s.append([st, "ramp_b_%d" % i, _a({"zd": 0.80, "tw": 0.0, "rampB": i / 3.0})])
	for i in 4:      # tie-down arms alone: the carrier's own part, drawn with or without a passenger
		s.append([st, "arms_%d" % i, _a({"zd": 0.80, "tw": 1.0, "arms": i / 3.0})])
	# passenger-load layers (sheet "layers"), drawn only while a passenger is aboard (A42). The game draws the passenger from its own sprite,
	# so nothing here is fitted to one: bed_n = generic chocks in the wheel paths (the exporter's own, at the arm stations, sliding in as the arms
	# close) plus the far flank's rings, lash_n = ONLY the deck rings and binders at the arm tips (the fixed tie points, manifest
	# passenger_layers.tie_points); the game draws the chains from each tie point to the passenger.
	var ly := "layers"
	for i in 4:
		var arms := {"zd": 0.80, "tw": 1.0, "arms": i / 3.0}
		s.append([ly, "bed_%d" % i, _a(arms.merged({"tie": "far", "chocks": i / 3.0, "only": true, "team13": false}))])
		s.append([ly, "lash_%d" % i, _a(arms.merged({"tie": "near", "only": true, "team13": false}))])
	s.append([st, "lamps_a", _a({"lamps": true, "dir": 1.0})])
	s.append([st, "lamps_b", _a({"lamps": true, "dir": -1.0})])
	for i in 6:      # pallets 3 a step, 18 in all, on the ramp A floor like the contact sheet's loading steps
		s.append([st, "pallets_%d" % (i + 1), _a({"zd": 0.80, "tw": 0.0, "rampA": 1.0, "load": "goods", "npal": 3 * (i + 1)})])
	s.append([st, "stakes", _a({"zd": 0.80, "tw": 0.0, "rampA": 1.0, "stakes": true})])
	s.append([st, "goods_strapped", _a({"zd": 0.80, "tw": 1.0, "load": "goods", "npal": 18, "clamp": 1.0})])
	s.append([st, "goods_travel", _a({"load": "goods", "npal": 18, "clamp": 1.0})])
	s.append([st, "damaged_light", _a({"dmg": 1, "stage": true})])
	s.append([st, "damaged_light_goods", _a({"dmg": 1, "load": "goods", "npal": 18, "clamp": 1.0, "stage": true})])
	s.append([st, "damaged_heavy", _a({"dmg": 2, "load": "goods", "npal": 6, "rampA": 1.0, "tw": 1.0, "stage": true})])
	s.append([st, "damaged_heavy_empty", _a({"dmg": 2, "rampA": 1.0, "tw": 1.0, "stage": true, "noshed": true})])      # nothing aboard, so no shed pallets
	# B-163: kneel with goods aboard, one 4-frame clip per pallet step p (1..6, 3 pallets a step like pallets_<p>). The deck drop is kneel_0..3's own
	# (zd 0.90 -> 0.80, towers up, ramps up); the pallets sit on the deck (model _load: zd + 0.02) so they go down and up with it, no slide, no float.
	# kneel_goods_6_0 has goods_travel's parameters and kneel_goods_6_3 goods_strapped's. Appended after every older frame: their cells do not move.
	for p in 6:
		for i in 4:
			s.append([st, "kneel_goods_%d_%d" % [p + 1, i], _a({"zd": 0.90 - 0.10 * i / 3.0, "load": "goods", "npal": 3 * (p + 1), "clamp": 1.0})])
	# B-203: the doors with goods aboard, per pallet step p (1..6). towers_goods_<p>_0..3 is towers_0..3's motion (kneeled, ramp A up) with kneel_goods_<p>_3's
	# load, so _0 is that frame; ramp_a_goods_<p>_0..3 is ramp_a_0..3's motion (towers flush) with pallets_<p>'s load, so _3 is pallets_<p>. The pallets
	# stay on the deck; render_z's per-pixel depth puts each tower and the ramp leaf in front of or behind them. "clamp" draws nothing on a goods deck.
	# Appended after every older frame: their cells do not move.
	for p in 6:
		for i in 4:
			s.append([st, "towers_goods_%d_%d" % [p + 1, i], _a({"zd": 0.80, "tw": 1.0 - i / 3.0, "load": "goods", "npal": 3 * (p + 1), "clamp": 1.0})])
		for i in 4:
			s.append([st, "ramp_a_goods_%d_%d" % [p + 1, i], _a({"zd": 0.80, "tw": 0.0, "rampA": i / 3.0, "load": "goods", "npal": 3 * (p + 1)})])
	return s


## Clips: name -> {sheet, frames, hz, loop}. A clip that plays backwards lists its frames in that order.
func _clips() -> Dictionary:
	var c := {}
	c["idle"] = {"sheet": "main", "frames": ["idle"], "hz": 0.0, "loop": true}
	c["idle12"] = {"sheet": "main", "frames": ["idle", "idle12_1", "idle12_2"], "hz": 4.0, "loop": true}
	var mv: Array = []
	for i in MOVE_FRAMES:
		mv.append("move12_%d" % i)
	c["move12"] = {"sheet": "main", "frames": mv, "hz": 0.0, "loop": true, "by": "distance", "move12_tile": _move_tile()}
	c["turn_l12"] = {"sheet": "main", "frames": ["turn_l12"], "hz": 0.0, "loop": false}
	c["turn_r12"] = {"sheet": "main", "frames": ["turn_r12"], "hz": 0.0, "loop": false}
	c["crab_l"] = {"sheet": "states", "frames": ["crab_l"], "hz": 0.0, "loop": false, "angle_deg": -CRAB_DEG}
	c["crab_r"] = {"sheet": "states", "frames": ["crab_r"], "hz": 0.0, "loop": false, "angle_deg": CRAB_DEG}
	c["spin"] = {"sheet": "states", "frames": ["spin"], "hz": 0.0, "loop": false}
	c["kneel"] = {"sheet": "states", "frames": ["kneel_0", "kneel_1", "kneel_2", "kneel_3"], "hz": 6.0, "loop": false}
	c["rise"] = {"sheet": "states", "frames": ["kneel_3", "kneel_2", "kneel_1", "kneel_0"], "hz": 6.0, "loop": false}
	c["towers_down"] = {"sheet": "states", "frames": ["towers_0", "towers_1", "towers_2", "towers_3"], "hz": 6.0, "loop": false}
	c["towers_up"] = {"sheet": "states", "frames": ["towers_3", "towers_2", "towers_1", "towers_0"], "hz": 6.0, "loop": false}
	c["ramp_a_down"] = {"sheet": "states", "frames": ["ramp_a_0", "ramp_a_1", "ramp_a_2", "ramp_a_3"], "hz": 6.0, "loop": false}
	c["ramp_a_up"] = {"sheet": "states", "frames": ["ramp_a_3", "ramp_a_2", "ramp_a_1", "ramp_a_0"], "hz": 6.0, "loop": false}
	c["ramp_b_down"] = {"sheet": "states", "frames": ["ramp_b_0", "ramp_b_1", "ramp_b_2", "ramp_b_3"], "hz": 6.0, "loop": false}
	c["ramp_b_up"] = {"sheet": "states", "frames": ["ramp_b_3", "ramp_b_2", "ramp_b_1", "ramp_b_0"], "hz": 6.0, "loop": false}
	c["arms_up"] = {"sheet": "states", "frames": ["arms_0", "arms_1", "arms_2", "arms_3"], "hz": 4.0, "loop": false}
	c["arms_down"] = {"sheet": "states", "frames": ["arms_3", "arms_2", "arms_1", "arms_0"], "hz": 4.0, "loop": false}
	c["bed_up"] = {"sheet": "layers", "frames": ["bed_0", "bed_1", "bed_2", "bed_3"], "hz": 4.0, "loop": false, "layer": "under_passenger", "with": "arms_up"}
	c["bed_down"] = {"sheet": "layers", "frames": ["bed_3", "bed_2", "bed_1", "bed_0"], "hz": 4.0, "loop": false, "layer": "under_passenger", "with": "arms_down"}
	c["lash_up"] = {"sheet": "layers", "frames": ["lash_0", "lash_1", "lash_2", "lash_3"], "hz": 4.0, "loop": false, "layer": "over_passenger", "with": "arms_up"}
	c["lash_down"] = {"sheet": "layers", "frames": ["lash_3", "lash_2", "lash_1", "lash_0"], "hz": 4.0, "loop": false, "layer": "over_passenger", "with": "arms_down"}
	c["lamps_a"] = {"sheet": "states", "frames": ["lamps_a"], "hz": 0.0, "loop": false, "leading_end": "A"}
	c["lamps_b"] = {"sheet": "states", "frames": ["lamps_b"], "hz": 0.0, "loop": false, "leading_end": "B"}
	var pal: Array = []
	for i in 6:
		pal.append("pallets_%d" % (i + 1))
	c["pallets"] = {"sheet": "states", "frames": pal, "hz": 0.0, "loop": false, "pallets_per_step": 3}
	c["stakes"] = {"sheet": "states", "frames": ["stakes"], "hz": 0.0, "loop": false}
	c["goods_strapped"] = {"sheet": "states", "frames": ["goods_strapped"], "hz": 0.0, "loop": false}
	c["goods_travel"] = {"sheet": "states", "frames": ["goods_travel"], "hz": 0.0, "loop": false}
	c["damaged_light"] = {"sheet": "states", "frames": ["damaged_light"], "hz": 0.0, "loop": false}
	c["damaged_light_goods"] = {"sheet": "states", "frames": ["damaged_light_goods"], "hz": 0.0, "loop": false}
	c["damaged_heavy"] = {"sheet": "states", "frames": ["damaged_heavy"], "hz": 0.0, "loop": false}
	c["damaged_heavy_empty"] = {"sheet": "states", "frames": ["damaged_heavy_empty"], "hz": 0.0, "loop": false}
	for p in 6:      # B-163: kneel / rise with pallets step p+1 aboard (the `pallets` clip's step), same timing as kneel / rise
		var kf: Array = []
		for i in 4:
			kf.append("kneel_goods_%d_%d" % [p + 1, i])
		c["kneel_goods_%d" % (p + 1)] = {"sheet": "states", "frames": kf, "hz": 6.0, "loop": false, "pallet_step": p + 1}
		var rf := kf.duplicate()
		rf.reverse()
		c["rise_goods_%d" % (p + 1)] = {"sheet": "states", "frames": rf, "hz": 6.0, "loop": false, "pallet_step": p + 1}
	for p in 6:      # B-203: towers / ramp A with pallets step p+1 aboard, same timing as towers_* / ramp_a_*
		for door: String in ["towers", "ramp_a"]:
			var df: Array = []
			for i in 4:
				df.append("%s_goods_%d_%d" % [door, p + 1, i])
			c["%s_down_goods_%d" % [door, p + 1]] = {"sheet": "states", "frames": df, "hz": 6.0, "loop": false, "pallet_step": p + 1}
			var uf := df.duplicate()
			uf.reverse()
			c["%s_up_goods_%d" % [door, p + 1]] = {"sheet": "states", "frames": uf, "hz": 6.0, "loop": false, "pallet_step": p + 1}
	return c


## The hull on its suspension at move12 step i: x heave (m), y pitch (rad), z roll (rad). Two bounces a cycle, pitch rocking with them, one roll sway.
static func _move_ride(i: int) -> Vector3:
	var ph := TAU * float(i) / float(MOVE_FRAMES)
	return Vector3(RIDE_H * sin(2.0 * ph + 0.6), RIDE_P * sin(2.0 * ph + 2.0), RIDE_R * sin(ph + 1.0))


static func _move_tile() -> float:
	var per_frame := deg_to_rad(MOVE_DEG) * TYRE_R           # metres rolled in one frame
	return 4.0 / (per_frame * MOVE_FRAMES)                   # cycles of the whole set per 4 m tile


# ------------------------------------------------------------------ one cell, exactly the contact sheet's pipeline
## The model plus the exporter's own additions (all gated by a spec key, so a frame without the key is the approved model alone):
## "arms" the tie-down arms without a passenger, "marks" the tread bars and hub spokes of the move frames, "stage" the art4 sprite-stage list.
func _build(S: Array, T: Dictionary, a: Dictionary) -> void:
	var dmg := int(a.get("dmg", 0))
	var zd := float(a.get("zd", K.ZD_TRAVEL))
	var rd: Vector3 = a.get("ride", Vector3.ZERO)
	if bool(a.get("only", false)):      # a layer frame: just its own parts on a clear canvas (no carrier under them, no shadow)
		if a.has("chocks"):
			_chocks(S, T, zd, float(a.chocks))
		if a.has("tie"):
			_tie(S, T, zd, float(a.get("arms", 0.0)), String(a.tie))
		return
	if rd == Vector3.ZERO and not bool(a.get("noshed", false)) and not bool(a.get("nohead", false)):
		K.build(S, T, a)
	else:
		_model(S, T, a, rd)
	var Tb := _body(T, dmg, rd)
	if a.has("arms"):      # not seated (lf moved off the deck centre): hinges, arms and hook blocks only, no chocks, no hook rings, no chains
		K._arms(S, Tb, zd, {"clamp": float(a.arms), "lf": K.APC_LF + 1.0})
	if a.has("chocks"):
		_chocks(S, Tb, zd, float(a.chocks))
	if a.has("tie"):
		_tie(S, Tb, zd, float(a.get("arms", a.get("clamp", 0.0))), String(a.tie))
	if bool(a.get("team13", false)):
		_team(S, Tb, zd, a, dmg)
	if bool(a.get("lamps", false)) and bool(a.get("team13", false)):
		_lamp_side(S, Tb, zd, a)
	if bool(a.get("marks", false)):
		_marks(S, T, a)
	if bool(a.get("stage", false)):
		_stage(S, T, a, dmg, zd)
	if bool(a.get("noflame", false)):
		_strip_flames(S)


## B-330: the model's painted flame tongues and embers taken out of a scene (the game draws moving fire there); everything burnt stays.
static func _strip_flames(S: Array) -> void:
	for p: Dictionary in S:
		p.dec = (p.dec as Array).filter(func(d: Dictionary) -> bool: return not FLAMES.has(d.get("col")))


## The body frame: the model's own (listed when damaged) under the suspension ride rd (heave, pitch, roll). The tyres stay on the ground.
static func _body(T: Dictionary, dmg: int, rd: Vector3) -> Dictionary:
	if rd == Vector3.ZERO:
		return K.body_pose(T, dmg)
	return K.body_pose(M.sub(T, Vector3(0.0, 0.0, rd.x), 0.0, rd.y, rd.z), dmg)


## K.build part for part (same order), with the hull on its ride and without the shed pallets when a frame says "noshed".
## The bogie columns stretch to the lifted deck, so nothing floats.
func _model(S: Array, T: Dictionary, a: Dictionary, rd: Vector3) -> void:
	var zd := float(a.get("zd", K.ZD_TRAVEL))
	var dmg := int(a.get("dmg", 0))
	var Tb := _body(T, dmg, rd)
	K._wheels(S, T, zd + rd.x, a, dmg)
	K._chassis(S, Tb, zd, a, dmg)
	K._deck(S, Tb, zd, a)
	K._ramp(S, Tb, zd, 1.0, float(a.get("rampA", 0.0)), a, dmg)
	K._ramp(S, Tb, zd, -1.0, float(a.get("rampB", 0.0)), a, dmg)
	for t: Vector2 in K.TOWERS:
		if rd == Vector3.ZERO:
			K._tower(S, Tb, zd, t, a, dmg)
		elif dmg > 0:      # B-330: the damaged tower (snapped, dead lamp) is the model's own; it keeps still over the riding hull like the whole one's head
			K._tower(S, _body(T, dmg, Vector3.ZERO), zd, t, a, dmg)
		else:
			_tower_ride(S, Tb, _body(T, dmg, Vector3.ZERO), zd, t, a)
	K._load(S, Tb, zd, a)
	K._decals(S, Tb, zd, a, dmg)
	if dmg >= 2:
		if not bool(a.get("noshed", false)):
			K._shed(S, T)
		if not bool(a.get("nohead", false)):
			K._fallen_head(S, M.sub(T, Vector3(K.TOWERS[1].x - 1.3, -K.HW - 0.8, 0.0), -PI / 2.0))


## An arm tip of the tie-down arms at stage clamp (0 .. 1): [hinge side s, hinge station ae] -> tip point (same maths as K._arms).
static func _arm_tip(zd: float, clamp_v: float, s: float, ae: float) -> Vector3:
	var phi := deg_to_rad(66.0) * clampf(clamp_v, 0.0, 1.0)
	var sg := -signf(ae)
	return Vector3(ae, s * K.ARM_R, zd + 0.19) + Vector3(sg * cos(phi), 0.0, sin(phi)) * K.ARM_L


## The tie point of a tip: the centre of the deck ring on the hook block (A42: the game draws the chain from here to the passenger).
static func _tie_pt(zd: float, clamp_v: float, s: float, ae: float) -> Vector3:
	var sg := -signf(ae)
	var tip := _arm_tip(zd, clamp_v, s, ae)
	return tip + Vector3(sg * 0.12, 0.0, 0.0)


## Generic wheel chocks (A42 bed): a pair at every arm station of both wheel paths (track centre 1.235 m, 0.43 m wide), 0.95 m apart when the arms
## are open and 0.55 m when closed. Dark blocks with a yellow top, 0.38 x 0.20 x 0.20 m, real wheel-chock size (A44; RUN/evidence/s2/art1e-sizes.md).
func _chocks(S: Array, T: Dictionary, zd: float, clamp_v: float) -> void:
	var pt := M.part(S, 1.44)
	var gap := 0.95 - 0.40 * clampf(clamp_v, 0.0, 1.0)
	for s: float in [-1.0, 1.0]:
		for ae: float in K.ARM_F:
			for e: float in [-1.0, 1.0]:
				var f := ae + e * gap
				var q := _ls
				L.bx(pt, T, f - 0.19 * q, f + 0.19 * q, s * 1.235 - 0.10 * q, s * 1.235 + 0.10 * q, zd, zd + 0.16 * q, L.rp(Color8(58, 62, 60)), Vector3(0.05, 0.0, 0.0), {})
				L.bx(pt, T, f - 0.17 * q, f + 0.17 * q, s * 1.235 - 0.09 * q, s * 1.235 + 0.09 * q, zd + 0.16 * q, zd + 0.20 * q, L.rp(K.HAZ_Y), Vector3.ZERO, {})


## The ring on every hook block and the orange lever binder beside it. No chain, nothing fitted to a passenger. A passenger on the deck hides
## the rings of the flank away from the camera, so those go in the bed layer (drawn under it, which = "far") and the near flank's in the lash
## layer (over it, "near"). Seen end on both flanks are equally near: lash. Nothing of lash can then lie on the far half of a roof.
func _tie(S: Array, T: Dictionary, zd: float, clamp_v: float, which: String) -> void:
	var pt := M.part(S, 1.46)
	var ya := M.scr(T, Vector3(0.0, K.ARM_R, 0.0)).y
	var yb := M.scr(T, Vector3(0.0, -K.ARM_R, 0.0)).y
	for s: float in [-1.0, 1.0]:
		var ys := ya if s > 0.0 else yb
		var yo := yb if s > 0.0 else ya
		var near := absf(ys - yo) < 1.0 or ys > yo
		if near != (which == "near"):
			continue
		for ae: float in K.ARM_F:
			var c := _tie_pt(zd, clamp_v, s, ae)
			var q := _ls
			L.bx(pt, T, c.x - 0.16 * q, c.x + 0.16 * q, c.y - 0.14 * q, c.y + 0.14 * q, c.z - 0.16 * q, c.z + 0.16 * q, L.rp(K.STEEL), Vector3.ZERO, {})
			L.bx(pt, T, c.x - 0.2 * q, c.x + 0.2 * q, c.y + s * 0.14 * q, c.y + s * 0.42 * q, c.z - 0.18 * q, c.z + 0.16 * q, L.rp(Color8(240, 110, 30)), Vector3.ZERO, {})


## K._tower for a frame on the suspension ride (undamaged, so no snapped stub): the shaft rides with the hull (Tb), but the head (cap, lidar
## dome, beacon, lamp face, glints) is drawn in the steady frame Th, so its few pixels are the same in every ride frame and the lamps do not
## flicker (art1f, LOG-01d-art2 finding 2). A short filler under the cap closes the gap when the shaft sinks below it.
static func _tower_ride(S: Array, Tb: Dictionary, Th: Dictionary, zd: float, t: Vector2, a: Dictionary) -> void:
	var tw := clampf(float(a.get("tw", 1.0)), 0.0, 1.0)
	var h := 0.22 + 1.78 * tw
	var fx := t.x
	var r := t.y
	var s := signf(r)
	var pt := M.part(S, 1.3)
	L.bx(pt, Tb, fx - 0.2, fx + 0.2, r - 0.14, r + 0.14, zd + 0.1, zd + 0.1 + h, L.rp(K.UH), Vector3(0.02, 0.02, 0.02))
	if tw > 0.35:
		M.dline(pt, Tb, Vector3(fx - 0.2, r + s * 0.145, zd + 0.1 + h * 0.3), Vector3(fx + 0.2, r + s * 0.145, zd + 0.1 + h * 0.3), K.HAZ_Y, Vector3(0, s, 0))
		M.dline(pt, Tb, Vector3(fx - 0.2, r + s * 0.145, zd + 0.1 + h * 0.5), Vector3(fx + 0.2, r + s * 0.145, zd + 0.1 + h * 0.5), K.HAZ_K, Vector3(0, s, 0))
	var zt := zd + 0.1 + h
	var ph := M.part(S, 1.3)
	L.bx(ph, Th, fx - 0.2, fx + 0.2, r - 0.14, r + 0.14, zt - 0.14, zt + 0.02, L.rp(K.UH), Vector3(0.02, 0.02, 0.02))
	L.bx(ph, Th, fx - 0.26, fx + 0.26, r - 0.19, r + 0.19, zt, zt + 0.3, L.rp(K.DARK), Vector3(0.05, 0.05, 0.05))
	L.cylz(ph, Th, fx, r, zt + 0.3, zt + 0.34, 0.17, L.rp(K.STEEL), 10, {"edge": false})
	L.cylz(ph, Th, fx, r, zt + 0.34, zt + 0.52, 0.14, L.rp(Color8(26, 52, 62)), 10, {"glass": true}, 0.1)
	for gq in 4:
		M.dpx(ph, Th, Vector3(fx + 0.14 * cos(gq * PI * 0.5 + 0.8), r + 0.14 * sin(gq * PI * 0.5 + 0.8), zt + 0.47), K.LENS, Vector3(cos(gq * PI * 0.5 + 0.8), sin(gq * PI * 0.5 + 0.8), 0))
	var sg := signf(fx)
	var lead := float(a.get("dir", 1.0)) * sg > 0.0
	var lc: Color = (K.WHITE if lead else K.RED).darkened(0.35)
	M.dpoly(ph, Th, [Vector3(fx + sg * 0.265, r - 0.14, zt + 0.06), Vector3(fx + sg * 0.265, r + 0.14, zt + 0.06), Vector3(fx + sg * 0.265, r + 0.14, zt + 0.22),
		Vector3(fx + sg * 0.265, r - 0.14, zt + 0.22)], lc, Vector3(sg, 0, 0))
	var bc: Color = K.AMB if bool(a.get("beacon", false)) else K.AMB.darkened(0.45)
	L.cylz(ph, Th, fx, r, zt + 0.52, zt + 0.62, 0.07, L.rp(bc), 6, {"edge": false})
	M.dpx(ph, Th, Vector3(fx, r + s * 0.195, zt + 0.15), K.LENS, Vector3(0, s, 0))


## A lamp strip on the side face of every tower cap (lamps_a / lamps_b only): the end that leads shows white, the other red, so a flank view
## (rows 3 and 7, where the end lamp faces are edge-on) tells the two lamp states apart (art1f, LOG-01d-art2 finding 3).
func _lamp_side(S: Array, T: Dictionary, zd: float, a: Dictionary) -> void:
	var zt := zd + 0.1 + 0.22 + 1.78 * clampf(float(a.get("tw", 1.0)), 0.0, 1.0)
	for t: Vector2 in K.TOWERS:
		var sg := signf(t.x)
		var s := signf(t.y)
		var lead := float(a.get("dir", 1.0)) * sg > 0.0
		var pc := M.part(S, 1.3, 0.3)
		pc.sum = M.wm(T, Vector3(t.x, t.y, zt + 0.15))
		pc.n = 1
		var y := t.y + s * 0.196
		var x0 := t.x + sg * 0.02
		var x1 := t.x + sg * 0.25
		M.dpoly(pc, T, [Vector3(x0, y, zt + 0.05), Vector3(x1, y, zt + 0.05), Vector3(x1, y, zt + 0.2), Vector3(x0, y, zt + 0.2)], K.WHITE if lead else K.RED, Vector3(0, s, 0))


## Team colour (LOG-01d-art1 finding 1), seen on every facing row: a band down both skirts (rows that see a flank), a band across the
## stowed gate of each end and a band on every tower cap (rows that see an end). Decals in their own parts, sorted right after the part
## they sit on so whatever is in front of them still covers them.
func _team(S: Array, T: Dictionary, zd: float, a: Dictionary, dmg: int) -> void:
	var ps := M.part(S, 1.0, 0.3)
	ps.sum = M.wm(T, Vector3(0.0, 0.0, zd))
	ps.n = 1
	for s: float in [-1.0, 1.0]:
		var y := s * (K.HW + 0.012)
		M.dpoly(ps, T, [Vector3(-4.9, y, zd - 0.09), Vector3(4.9, y, zd - 0.09), Vector3(4.9, y, zd + 0.09), Vector3(-4.9, y, zd + 0.09)], L.TEAM, Vector3(0, s, 0), true)
	for e: float in [-1.0, 1.0]:      # gate: the outer face of the stowed inner leaf (its underside), a band across it
		var u := clampf(float(a.get("rampA" if e > 0.0 else "rampB", 0.0)), 0.0, 1.0)
		var floor_ang := asin(clampf(zd / K.RAMP_L, 0.0, 0.95))
		var yaw := 0.0 if e > 0.0 else PI
		var a1 := lerpf(deg_to_rad(90.0), -floor_ang, u)
		if dmg >= 2 and e > 0.0:
			yaw += 0.10
			a1 = lerpf(deg_to_rad(90.0), -floor_ang - 0.30, u)
		var T1 := M.sub(T, Vector3(e * K.DECK_HL, 0.0, zd - 0.04), yaw, a1)
		var pg := M.part(S, 1.2, 0.3)
		pg.sum = M.wm(T1, Vector3(0.6, 0.0, 0.0))
		pg.n = 1
		var yw := 1.6
		if u <= 0.35:      # stowed: the band across the outer face of the gate (a lowered ramp keeps its approved underside)
			M.dpoly(pg, T1, [Vector3(0.4, -yw, -0.058), Vector3(0.82, -yw, -0.058), Vector3(0.82, yw, -0.058), Vector3(0.4, yw, -0.058)], L.TEAM, Vector3(0, 0, -1.0), true)
		# the other face of the same leaf (art1f, LOG-01d-art2 finding 1): the INNER face of a stowed gate, which is what a facing row
		# sees at the far end while the near ramp is down, and the TOP of a lowered ramp (a band across the inner leaf, at its deck end)
		var yh := minf(yw, K.RAMP_HW - 0.05) if u > 0.35 else yw
		if u <= 0.35:
			M.dpoly(pg, T1, [Vector3(0.15, -yh, 0.064), Vector3(0.62, -yh, 0.064), Vector3(0.62, yh, 0.064), Vector3(0.15, yh, 0.064)], L.TEAM, Vector3(0, 0, 1.0), true)
		if u > 0.35:      # a lowered ramp: the same band across the tip of the outer leaf, the nearest edge to a facing row (T2 as in K._ramp, kink included)
			var kinked := dmg >= 2 and e > 0.0
			var seg := K.RAMP_L * 0.5
			var T2 := M.sub(T1, Vector3(seg, 0.0, 0.0), 0.0, lerpf(-PI, 0.0, u) + (0.85 * u if kinked else 0.0), 0.45 * u if kinked else 0.0)
			var pq := M.part(S, 1.2, 0.3)
			pq.sum = M.wm(T2, Vector3(seg - 0.4, 0.0, 0.0))
			pq.n = 1
			M.dpoly(pq, T2, [Vector3(seg - 0.62, -yh, 0.064), Vector3(seg - 0.2, -yh, 0.064), Vector3(seg - 0.2, yh, 0.064), Vector3(seg - 0.62, yh, 0.064)], L.TEAM, Vector3(0, 0, 1.0), true)
	var tw := clampf(float(a.get("tw", 1.0)), 0.0, 1.0)
	var zt := zd + 0.1 + 0.22 + 1.78 * tw
	for t: Vector2 in K.TOWERS:
		if dmg >= 2 and t.x > 0.0 and t.y < 0.0:      # the snapped tower has no head
			continue
		var pc := M.part(S, 1.3, 0.3)
		pc.sum = M.wm(T, Vector3(t.x, t.y, zt + 0.15))
		pc.n = 1
		var hx := 0.27
		var hy := 0.2
		for sg: float in [-1.0, 1.0]:
			M.dpoly(pc, T, [Vector3(t.x + sg * hx, t.y - hy, zt + 0.23), Vector3(t.x + sg * hx, t.y + hy, zt + 0.23), Vector3(t.x + sg * hx, t.y + hy, zt + 0.29),
				Vector3(t.x + sg * hx, t.y - hy, zt + 0.29)], L.TEAM, Vector3(sg, 0, 0), true)
			M.dpoly(pc, T, [Vector3(t.x - hx, t.y + sg * hy, zt + 0.19), Vector3(t.x + hx, t.y + sg * hy, zt + 0.19), Vector3(t.x + hx, t.y + sg * hy, zt + 0.27),
				Vector3(t.x - hx, t.y + sg * hy, zt + 0.27)], L.TEAM, Vector3(0, sg, 0), true)


## Tyre of axle line n (K._wheels' order: axle by axle, side -1 then +1) at its radius: 0.16 flat, 0.26 squashed, else the full 0.35.
static func _tyre_r(n: int, s: float, dmg: int) -> float:
	var wr := K.TYRE_R
	if dmg >= 1 and n == 12:
		wr = 0.16
	if dmg >= 2 and s < 0.0:
		wr = 0.26
		if n == 12 or n == 10 or n == 8:
			wr = 0.16
	return wr


## Move and turn frames: a pale bar across the tread of every tyre (four to a tyre, turning with it, so a tyre seen end on still rolls)
## and two dark spokes across the pale rim on the outer face. Both turn with "spin" and sit on the bogie's own (steered) frame.
func _marks(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.55, 0.01)
	var spin := float(a.get("spin", 0.0))
	for fx: float in K.AXLES:
		for s: float in [-1.0, 1.0]:
			var Tw := M.sub(T, Vector3(fx, s * K.PAIR_R, 0.0), K._steer(a, fx, s * K.PAIR_R))
			for k: float in [-1.0, 1.0]:
				var r0 := k * 0.02
				var r1 := k * (0.02 + K.TYRE_W)
				for j in 4:
					var ang := spin + TAU * j / 4.0
					var c := cos(ang)
					var sn := sin(ang)
					var rr := K.TYRE_R * 0.975
					M.dline(pt, Tw, Vector3(c * rr, r0 + k * 0.03, K.TYRE_R + sn * rr), Vector3(c * rr, r1 - k * 0.03, K.TYRE_R + sn * rr), PALE, Vector3(c, 0.0, sn))
				if k == s:
					var fo := k * (0.02 + K.TYRE_W) + k * 0.05
					for j in 2:
						var ang := spin + PI * j / 2.0
						var d := Vector2(cos(ang), sin(ang)) * 0.16
						M.dline(pt, Tw, Vector3(-d.x, fo, K.TYRE_R - d.y), Vector3(d.x, fo, K.TYRE_R + d.y), SPOKE, Vector3(0.0, k, 0.0))


## art4 sprite-stage list (LOG-01d-R-art2/3/4): the flat tyres of the damaged frames read as flat at 1x, the snapped end A tower
## stub has a pale top and torn bright rods, and the fallen head shows its teal and amber as patches a full pixel across.
func _stage(S: Array, T: Dictionary, a: Dictionary, dmg: int, zd: float) -> void:
	var pt := M.part(S, 0.56, 0.01)
	var n := 0
	for fx: float in K.AXLES:
		for s: float in [-1.0, 1.0]:
			var wr := _tyre_r(n, s, dmg)
			n += 1
			if wr >= K.TYRE_R:
				continue
			var Tw := M.sub(T, Vector3(fx, s * K.PAIR_R, 0.0), K._steer(a, fx, s * K.PAIR_R))
			var flat := wr < 0.2
			var hz := 0.2 if flat else 0.27            # the bulge: a dark block wider than the tyre is tall, sagging on the ground, with a pale creased top edge
			var wx := 0.5 if flat else 0.42
			var o0 := minf(s * 0.0, s * (0.02 + K.TYRE_W + 0.03))
			var o1 := maxf(s * 0.0, s * (0.02 + K.TYRE_W + 0.03))
			L.bx(pt, Tw, -wx, wx, o0, o1, 0.0, hz, L.rp(Color8(20, 20, 18)), Vector3(0.05, 0.0, 0.05), {})
			var c0 := minf(s * (0.02 + K.TYRE_W - 0.02), s * (0.02 + K.TYRE_W + 0.035))
			var c1 := maxf(s * (0.02 + K.TYRE_W - 0.02), s * (0.02 + K.TYRE_W + 0.035))
			L.bx(pt, Tw, -wx * 0.8, wx * 0.8, c0, c1, hz, hz + 0.05, L.rp(PALE if flat else Color8(150, 154, 146)), Vector3.ZERO, {})
	if dmg >= 2:
		var Tb := K.body_pose(T, dmg)
		var tw := clampf(float(a.get("tw", 1.0)), 0.0, 1.0)
		var zs := zd + 0.1 + (0.22 + 1.78 * tw) * 0.5
		var t: Vector2 = K.TOWERS[1]
		var ps := M.part(S, 1.35, 0.01)
		L.bx(ps, Tb, t.x - 0.2, t.x + 0.2, t.y - 0.14, t.y + 0.14, zs + 0.06, zs + 0.11, L.rp(Color8(226, 218, 186)))
		for q in [[-0.13, 0.0, 0.07, 0.04, 0.62], [0.0, 0.03, -0.05, 0.08, 0.5], [0.13, -0.02, -0.1, -0.05, 0.4]]:
			L.rod(ps, Tb, Vector3(t.x + q[0], t.y + q[1], zs + 0.06), Vector3(t.x + q[0] + q[2], t.y + q[1] + q[3], zs + q[4]), 0.045, L.rp(Color8(230, 234, 222)), 4)
		if bool(a.get("nohead", false)):
			return
		var Th := M.sub(T, Vector3(K.TOWERS[1].x - 1.3, -K.HW - 0.8, 0.0), -PI / 2.0)
		var zc := 0.005 + 0.19
		M.dpoly(ps, Th, [Vector3(-0.11, 0.36, zc + 0.15), Vector3(0.11, 0.36, zc + 0.15), Vector3(0.11, 0.5, zc + 0.15), Vector3(-0.11, 0.5, zc + 0.15)], K.LENS, Vector3(0, 0, 1))
		M.dpoly(ps, Th, [Vector3(-0.06, 0.54, zc + 0.09), Vector3(0.06, 0.54, zc + 0.09), Vector3(0.06, 0.63, zc + 0.09), Vector3(-0.06, 0.63, zc + 0.09)], Color8(255, 196, 64), Vector3(0, 0, 1))


## k 2 draws the same model at twice the pixel density (HD12: the scene is scaled about the ground point, the pivot doubles).
## The smoke is a pixel layer: it is laid at 1x on a clear image and enlarged, so it is the same plume.
func _cell(a: Dictionary, yaw: float, k := 1) -> Dictionary:
	var pos := Vector3.ZERO
	var build := func(S: Array, T: Dictionary) -> void:
		_build(S, M.sub(T, pos), a)
		if k > 1:
			K.scale_scene(S, float(k))
	var res: Dictionary
	if bool(a.get("only", false)):
		# a layer frame is drawn the way L.render does but with no selective outline and no shadow: a 1 px outline is half as thick at @2x, which
		# alone would keep the thin layer parts of the twin sheets from overlapping (the outline is the carrier frame's, not the layer's)
		var cv = L.P.Canvas.new(W * k, HH * k)
		var S2: Array = []
		build.call(S2, M.pose(PIV * float(k), yaw))
		M.render_z(cv, S2, PIV * float(k), 7)
		res = {"img": H.tint(cv.img, cv.mask, L.TEAM), "raw": cv.img, "mask": cv.mask}
	else:
		res = L.render(build, yaw, W * k, HH * k, PIV * float(k), 7)
	var T0 := M.pose(PIV, yaw)
	var tinted: Image = res.img
	var raw: Image = (res.raw as Image).duplicate()
	var mask: Image = (res.mask as Image).duplicate()
	if int(a.get("dmg", 0)) >= 2 and not bool(a.get("nosmoke", false)):       # the smoke is a pixel layer: it goes over the tinted cell (the sheet) and over the raw sprite
		if k == 1:
			K.smoke_layer(tinted, M.sub(T0, pos), a)
			var before := raw.duplicate() as Image
			K.smoke_layer(raw, M.sub(T0, pos), a)
			for y in HH:        # smoke is not team colour: clear the team mask where it covered a team pixel
				for x in W:
					if mask.get_pixel(x, y).a > 0.0 and raw.get_pixel(x, y) != before.get_pixel(x, y):
						mask.set_pixel(x, y, Color(0, 0, 0, 0))
		else:
			var sm := Image.create(W, HH, false, Image.FORMAT_RGBA8)
			K.smoke_layer(sm, M.sub(T0, pos), a)
			sm.resize(W * k, HH * k, Image.INTERPOLATE_BILINEAR)
			var full := Rect2i(0, 0, W * k, HH * k)
			tinted.blend_rect(sm, full, Vector2i.ZERO)
			raw.blend_rect(sm, full, Vector2i.ZERO)
			for y in HH * k:
				for x in W * k:
					if mask.get_pixel(x, y).a > 0.0 and sm.get_pixel(x, y).a > 0.3:
						mask.set_pixel(x, y, Color(0, 0, 0, 0))
	return {"tinted": tinted, "raw": raw, "mask": mask, "T0": T0}


## The passenger-load layer of a frame: only the pixels where the full frame (arms + chocks, plates, chains, binders) differs from the
## arms-only frame, so the game can lay it over the passenger sprite and it never draws a chain to a wheel that is not there.
func _layer(full: Dictionary, base: Dictionary) -> Dictionary:
	var out := {"T0": full.T0}
	for key: String in ["tinted", "raw", "mask"]:
		var f: Image = full[key]
		var b: Image = base[key]
		var o := Image.create(f.get_width(), f.get_height(), false, Image.FORMAT_RGBA8)
		for y in f.get_height():
			for x in f.get_width():
				var p := f.get_pixel(x, y)
				if p != b.get_pixel(x, y):
					o.set_pixel(x, y, p)
		out[key] = o
	return out


func _render_all() -> void:
	var t0 := Time.get_ticks_msec()
	for sp: Array in _specs():
		var nm: String = sp[1]
		for r in 8:
			var c := _cell(sp[2], r * PI / 4.0)
			if (sp[2] as Dictionary).has("layer_base"):
				c = _layer(c, _cell(_a((sp[2] as Dictionary).layer_base), r * PI / 4.0))
			var rect: Rect2i = (c.raw as Image).get_used_rect()
			var mrect: Rect2i = (c.mask as Image).get_used_rect()
			rect = rect.merge(mrect) if mrect.size != Vector2i.ZERO else rect
			if rect.size == Vector2i.ZERO:      # a layer frame with nothing to draw on this facing (no chains at clamp 0)
				_imgs["%s|%d" % [nm, r]] = {"empty": true, "rect": rect}
			else:
				_imgs["%s|%d" % [nm, r]] = {"raw": (c.raw as Image).get_region(rect), "mask": (c.mask as Image).get_region(rect),
					"x": rect.position.x, "y": rect.position.y, "rect": rect}
			_tinted["%s|%d" % [nm, r]] = c.tinted
			if bool((sp[2] as Dictionary).get("lamps", false)):
				var lamps: Array = []
				for lp: Array in K.lamp_points(sp[2]):
					var spx := M.scr(c.T0, lp[0])
					var col: Color = lp[1]
					lamps.append([snappedf(spx.x, 0.01), snappedf(spx.y, 0.01), col.r8, col.g8, col.b8, int(lp[2])])
				_lamp_pts["%s|%d" % [nm, r]] = lamps
	print("G13_CARRIER_SPRITES rendered %d cells in %d ms" % [_imgs.size(), Time.get_ticks_msec() - t0])


# ------------------------------------------------------------------ gen
func _gen() -> void:
	_render_all()
	var u := Rect2i()
	var first := true
	for k in _imgs:
		if _imgs[k].has("empty"):
			continue
		var r: Rect2i = _imgs[k].rect
		u = r if first else u.merge(r)
		first = false
	u = u.grow(1)
	var fw := u.size.x
	var fh := u.size.y
	var specs := _specs()
	var sheets := {"main": [], "states": [], "layers": []}
	for sp: Array in specs:
		(sheets[sp[0]] as Array).append(sp[1])
	var dir := ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(dir + "units")
	var files := {}
	var sheets_raw := {}
	var sheets_mask := {}
	for sh: String in sheets:
		var names: Array = sheets[sh]
		var img := Image.create(fw * names.size(), fh * 8, false, Image.FORMAT_RGBA8)
		var msk := Image.create(fw * names.size(), fh * 8, false, Image.FORMAT_RGBA8)
		for i in names.size():
			for r in 8:
				var e: Dictionary = _imgs["%s|%d" % [names[i], r]]
				if e.has("empty"):
					continue
				var at := Vector2i(i * fw + e.x - u.position.x, r * fh + e.y - u.position.y)
				img.blit_rect(e.raw, Rect2i(Vector2i.ZERO, (e.raw as Image).get_size()), at)
				msk.blit_rect(e.mask, Rect2i(Vector2i.ZERO, (e.mask as Image).get_size()), at)
		var fn := "units/%s.png" % UNIT if sh == "main" else "units/%s_%s.png" % [UNIT, sh]
		var mn := fn.replace(".png", "_mask.png")
		sheets_raw[sh] = img
		sheets_mask[sh] = msk
		img.save_png(dir + fn)
		msk.save_png(dir + mn)
		files[sh] = {"file": fn, "mask": mn, "frames": names, "hd": {"file": fn.replace(".png", "@2x.png"), "mask": mn.replace("_mask.png", "@2x_mask.png"), "k": HD_K}}
	var pivot := [int(PIV.x) - u.position.x, int(PIV.y) - u.position.y]
	var clips := _clips()
	var anchors := {"travel": [], "kneel": []}
	for key: String in ["travel", "kneel"]:
		var zd := K.ZD_TRAVEL if key == "travel" else K.ZD_KNEEL
		for r in 8:
			var p := M.scr(M.pose(PIV, r * PI / 4.0), Vector3(K.APC_LF, 0.0, zd + 0.025)) - Vector2(u.position)
			(anchors[key] as Array).append([snappedf(p.x, 0.01), snappedf(p.y, 0.01)])
	# tie points (A42): per arms stage 0..3, per facing row 0..7: [[x, y], ...] in cell pixels of the ring centres, order = hinge side -1 then +1,
	# stations ARM_F = [-2.32, 1.98] within a side. Same cell offset as the layers; the game draws a chain from each to the passenger.
	var ties: Array = []
	for st in 4:
		var rows: Array = []
		for r in 8:
			var T0 := M.pose(PIV, r * PI / 4.0)
			var pts: Array = []
			for s: float in [-1.0, 1.0]:
				for ae: float in K.ARM_F:
					var p := M.scr(T0, _tie_pt(0.80, st / 3.0, s, ae)) - Vector2(u.position)
					pts.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01)])
			rows.append(pts)
		ties.append(rows)
	var lamps := {}
	for k in _lamp_pts:
		var nm := String(k).split("|")[0]
		if nm == "lamps_a" or nm == "lamps_b":
			if not lamps.has(nm):
				lamps[nm] = []
			var adj: Array = []
			for l: Array in _lamp_pts[k]:
				adj.append([snappedf(float(l[0]) - u.position.x, 0.01), snappedf(float(l[1]) - u.position.y, 0.01), l[2], l[3], l[4], l[5]])
			(lamps[nm] as Array).append(adj)
	var main: Dictionary = files.main
	var entry := {"anim12_unarmed": true, "facings": 8, "fh": fh, "fw": fw, "file": main.file, "mask": main.mask, "frames": main.frames,
		"pivot": pivot,
		"g7": {"art": "G13 ART1 (LOG-01d)", "class": "vehicle", "scale": "4 m/tile, 9.8 px/m (fact art.scale)", "mirror": -1,
			"model": "tools/art/g13_carrier_model.gd", "exporter": "tools/art/g13_carrier_sprites.gd"},
		"anim61": {"v": 1, "damaged": "damaged_light", "idle12": ["idle", "idle12_1", "idle12_2"], "move12": clips.move12.frames,
			"move12_tile": snappedf(_move_tile(), 0.0001), "turn_l12": "turn_l12", "turn_r12": "turn_r12",
			"motion12": {"kinds": ["wheeled"], "ride": {"heave_m": RIDE_H, "pitch_rad": RIDE_P, "roll_rad": RIDE_R, "bounces_per_cycle": 2, "note": "hull on its suspension, MOTION12_CONTRACT.md:47; the stop/start settle (:83) is the runtime's damped bob, there is no sprite clip for it"},
				"roll": {"wheel_r_m": TYRE_R, "deg_per_frame": MOVE_DEG, "sym": 4,
				"marks": "four pale tread bars across every tyre and four lighter lugs plus two dark spokes on the outer face, all turning with the wheel on the move and turn frames (no beacon or lamp changes between move12 frames); the hull rides its suspension on every move12 step (heave, pitch and roll below), the tyres stay on the ground; rolls toward end A (+f, the heading); 28 tyres, 7 axle lines a side, bogies swivel in crab_l, crab_r, spin and turn_*12"}}},
		"hd": main.hd,
		"sheets": {"states": files.states, "layers": files.layers},
		"clips": clips, "damage": DMG_JSON, "deck_anchor": anchors,
		"passenger_layers": {"sheet": "layers", "frames": {"bed": ["bed_0", "bed_1", "bed_2", "bed_3"], "lash": ["lash_0", "lash_1", "lash_2", "lash_3"]},
			"clips": {"bed": ["bed_up", "bed_down"], "lash": ["lash_up", "lash_down"]},
			"tie_points": {"format": "tie_points[stage 0..3][facing row 0..7] = [[x, y] x 4] in cell pixels (the same cell offset as every layer), the centre of the deck ring on each arm tip; order: hinge side -1 stations ARM_F[0], ARM_F[1], then side +1; the arms stage n is the clip frame index", "stations_m": K.ARM_F, "hinge_r_m": K.ARM_R, "stages": ties},
			"draw": "ONLY while a passenger vehicle is aboard (A42). Order: the carrier frame (arms_<n>, or any other state), then bed_<n>, then the passenger sprite at deck_anchor, then lash_<n>; <n> = the arms stage, same row and the same cell offset for every layer. bed holds the generic wheel chocks and hatch plates in the wheel paths; lash holds ONLY the deck rings and orange binders on the four arm tips (fixed tie points, nothing fitted to any passenger and no chain). The game draws the chains from each tie_points entry of the row and stage to the lower hull corners of the passenger cell it draws. arms_* holds the tie-down arms alone, no chain and no chock."},
		"lamps": {"format": "per facing row 0..7: [[x, y, r, g, b, radius_px], ...] in cell pixels; lamps_a leads with end A, lamps_b with end B", "frames": lamps},
		"size_m": [11.24, 3.80]}
	var man := {"group": "g13_carrier", "version": 1, "tile": [64, 32], "vehicles": {UNIT: entry}, "icons": {}, "buildings": {}, "infantry": {}}
	var ico := {"images": {}, "manifest": {}}       # the 32x32 command icon, the same cut as the other Human A vehicles (g7_cn_lib.icon)
	var tin := H.tint((sheets_raw.main as Image).get_region(Rect2i(0, 0, fw, fh * 8)), (sheets_mask.main as Image).get_region(Rect2i(0, 0, fw, fh * 8)), L.TEAM)
	CN.icon(ico, UNIT, tin, fw, fh, 1)
	DirAccess.make_dir_recursive_absolute(dir + "icons")
	(ico.images["icons/%s.png" % UNIT] as Image).save_png(dir + "icons/%s.png" % UNIT)
	man.icons = {UNIT: "icons/%s.png" % UNIT}
	var f := FileAccess.open(dir + "manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(man, "  ", true))
	f.close()
	print("G13_CARRIER_SPRITES gen fw=%d fh=%d pivot=%s main=%d frames states=%d frames" % [fw, fh, str(pivot), (sheets.main as Array).size(), (sheets.states as Array).size()])


# ------------------------------------------------------------------ HD12: the @2x sheets (run after --gen; same frames, same order, cell 2 fw x 2 fh)
func _gen_hd() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_out + "manifest.json"))
	var e: Dictionary = man.vehicles[UNIT]
	var fw := int(e.fw)
	var fh := int(e.fh)
	var o: Array = e.pivot
	var ux := int(PIV.x) - int(o[0])
	var uy := int(PIV.y) - int(o[1])
	var crop := Rect2i(ux * HD_K, uy * HD_K, fw * HD_K, fh * HD_K)
	var dir := ProjectSettings.globalize_path(_out)
	var sheets := {"main": [], "states": [], "layers": []}
	for sp: Array in _specs():
		(sheets[sp[0]] as Array).append(sp)
	var t0 := Time.get_ticks_msec()
	for sh: String in sheets:
		var list: Array = sheets[sh]
		var img := Image.create(fw * HD_K * list.size(), fh * HD_K * 8, false, Image.FORMAT_RGBA8)
		var msk := Image.create(fw * HD_K * list.size(), fh * HD_K * 8, false, Image.FORMAT_RGBA8)
		for i in list.size():
			var a: Dictionary = list[i][2]
			for r in 8:
				var c := _cell(a, r * PI / 4.0, HD_K)
				if a.has("layer_base"):
					c = _layer(c, _cell(_a(a.layer_base), r * PI / 4.0, HD_K))
				var at := Vector2i(i * fw * HD_K, r * fh * HD_K)
				img.blit_rect(c.raw, crop, at)
				msk.blit_rect(c.mask, crop, at)
		var fn := "units/%s@2x.png" % UNIT if sh == "main" else "units/%s_%s@2x.png" % [UNIT, sh]
		img.save_png(dir + fn)
		msk.save_png(dir + fn.replace("@2x.png", "@2x_mask.png"))
		print("G13_CARRIER_SPRITES hd %s %dx%d written %d ms" % [fn, img.get_width(), img.get_height(), Time.get_ticks_msec() - t0])


# ------------------------------------------------------------------ B-330: the damage layer
## The frames the game draws a carrier from: every main frame and every states frame the portal and a loaded deck use (FFV.deck_frame).
func _damage_frames() -> Array:
	var out: Array = []
	for sp: Array in _specs():
		var n := String(sp[1])
		if sp[0] == "main" or (sp[0] == "states" and (n == "goods_travel" or n.begins_with("kneel_") or n.begins_with("towers_")
				or n.begins_with("ramp_a_") or n.begins_with("pallets_"))):
			out.append(sp)
	return out


## A frame's own parameters with the approved model's damage switched on. Heavy leaves out what lies loose on the floor (shed pallets, the fallen tower
## head: they would slide along with a driving carrier) and the one still picture of flames and smoke (the game moves its own fire and smoke there).
static func _hurt(a: Dictionary, lvl: int, row: int) -> Dictionary:
	var d := a.merged({"dmg": lvl, "stage": true}, true)
	if lvl == 1:
		return d
	if a.has("rampA"):
		d["rampA"] = HURT_RAMP[row][clampi(roundi(float(a.rampA) * 3.0), 0, 3)]
	return d.merged({"noshed": true, "nohead": true, "noflame": true, "nosmoke": true}, true)


## How far the bent ramp A is down in the heavy level's frames 0..3 of each facing row. It is the approved ramp, bent exactly as on the approved sheet; the
## model bends it evenly with its angle, and shut and down are the approved ends. The two frames between are set so that its outline moves evenly on the
## screen: no edge steps further than a third of the ramp's full travel in that facing plus 1 px (_ramp_log; b330.review2).
const HURT_RAMP := [[0.0, 0.3, 0.65, 1.0], [0.0, 0.35, 0.65, 1.0], [0.0, 0.2, 0.45, 1.0], [0.0, 0.2, 0.4, 1.0],
	[0.0, 0.25, 0.7, 1.0], [0.0, 0.25, 0.65, 1.0], [0.0, 0.25, 0.6, 1.0], [0.0, 0.25, 0.45, 1.0]]


## The proof of HURT_RAMP: per facing the full travel of the approved ramp's outline (its longest edge path, sampled every 5 percent) against the frames' steps.
func _ramp_log() -> Array:
	var out: Array = []
	var base := _a({"zd": 0.80, "tw": 0.0})
	for r in 8:
		var boxes: Array = []
		for i in 21:
			var d := _hurt(base, 2, r)
			d["rampA"] = i / 20.0
			var b := (_cell(d, r * PI / 4.0).raw as Image).get_used_rect()
			boxes.append([b.position.x, b.position.y, b.end.x, b.end.y])
		var travel := 0
		var step := 0
		for e in 4:
			var way := 0
			for i in 20:
				way += absi(int(boxes[i + 1][e]) - int(boxes[i][e]))
			travel = maxi(travel, way)
			for i in 3:
				step = maxi(step, absi(int(boxes[roundi(HURT_RAMP[r][i + 1] * 20.0)][e]) - int(boxes[roundi(HURT_RAMP[r][i] * 20.0)][e])))
		out.append("RAMP row %d: full travel %d px, largest step %d, limit %.2f%s" % [r, travel, step, travel / 3.0 + 1.0, "" if step <= travel / 3.0 + 1.0 else " EXCEEDED"])
	return out


## Writes the damage layer beside the finished sheets (which it only reads): per level and facing one 1x file and one @2x file (the main frames), no
## carrier picture in them, only the pixels where the damaged frame differs from the whole frame of the sheet. Planes, top to bottom, DMG_COLS cells a
## row: the new pixels; the cut (alpha = this pixel is replaced, also by nothing); the team mask of the replaced pixels (main frames only).
## Checks (log): whole + layer = the damaged render for every cell, and = the approved damaged_light / damaged_light_goods cells of the states sheet.
func _gen_damage(log_path: String) -> void:
	var t0 := Time.get_ticks_msec()
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_out + "manifest.json"))
	var e: Dictionary = man.vehicles[UNIT]
	var fw := int(e.fw)
	var fh := int(e.fh)
	var off := Vector2i(int(PIV.x) - int(e.pivot[0]), int(PIV.y) - int(e.pivot[1]))
	var dir := ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(dir + "units/damage")
	var frames := _damage_frames()
	var names := frames.map(func(sp: Array) -> String: return sp[1])
	var nmain := (e.frames as Array).size()
	var st: Array = e.sheets.states.frames
	var src := {}
	for k in ["", "@2x"]:
		src["main" + k] = Image.load_from_file(dir + "units/%s%s.png" % [UNIT, k])
		src["mask" + k] = Image.load_from_file(dir + "units/%s%s_mask.png" % [UNIT, k])
	src["states"] = Image.load_from_file(dir + "units/%s_states.png" % UNIT)
	for k in src:
		(src[k] as Image).convert(Image.FORMAT_RGBA8)
	ProjectSettings.set_setting("rendering/textures/webp_compression/compression_method", 6)      # for this run only: the smallest lossless file
	ProjectSettings.set_setting("rendering/textures/webp_compression/lossless_compression_factor", 100.0)
	var bad := 0
	var spill := 0
	var lines: Array = []
	var appr := {"damaged_light": "idle", "damaged_light_goods": "goods_travel"}
	for lvl in [1, 2]:
		for r in 8:
			for hk in [1, HD_K]:
				var list: Array = frames if hk == 1 else frames.slice(0, nmain)
				var rows := int(ceil(float(list.size()) / DMG_COLS))
				var w := fw * int(hk)
				var h := fh * int(hk)
				var full := Rect2i(0, 0, w, h)
				var img := Image.create(w * DMG_COLS, h * (rows * 2 + 1), false, Image.FORMAT_RGBA8)
				for i in list.size():
					var nm := String(list[i][1])
					var c := _cell(_hurt(list[i][2], lvl, r), r * PI / 4.0, hk)
					var crop := Rect2i(off * int(hk), full.size)
					if not crop.encloses((c.raw as Image).get_used_rect()):
						spill += 1
						lines.append("SPILL %s row %d level %d k %d: %s outside %s, %s" % [nm, r, lvl, hk, str((c.raw as Image).get_used_rect()), str(crop), _outside(c.raw, crop)])
					var hurt := (c.raw as Image).get_region(crop)
					var hmask := (c.mask as Image).get_region(crop)
					var sheet: Image = src["main" if hk == 1 else "main@2x"] if i < nmain else src.states
					var col := i if i < nmain else st.find(nm)
					var whole := sheet.get_region(Rect2i(Vector2i(col * w, r * h), full.size))
					var wmask: Image = (src["mask" if hk == 1 else "mask@2x"] as Image).get_region(Rect2i(Vector2i(col * w, r * h), full.size)) if i < nmain else null
					var cut := Image.create(w, h, false, Image.FORMAT_RGBA8)
					var pix := Image.create(w, h, false, Image.FORMAT_RGBA8)
					var ph := hurt.get_data().to_int32_array()
					var pw := whole.get_data().to_int32_array()
					var mh := hmask.get_data()
					var mw := wmask.get_data() if wmask != null else mh
					for q in ph.size():
						if ph[q] != pw[q] or (mh[q * 4 + 3] > 0) != (mw[q * 4 + 3] > 0):
							cut.set_pixel(q % w, q / w, Color.WHITE)
							pix.set_pixel(q % w, q / w, hurt.get_pixel(q % w, q / w))
					var at := Vector2i(i % DMG_COLS * w, i / DMG_COLS * h)
					img.blit_rect(pix, full, at)
					img.blit_rect(cut, full, at + Vector2i(0, rows * h))
					if wmask != null:
						img.blit_rect_mask(hmask, cut, full, at + Vector2i(0, rows * 2 * h))
					whole.blit_rect_mask(pix, cut, full, Vector2i.ZERO)      # the game's own composite
					bad += _px_diff(whole, hurt)
					if lvl == 1 and hk == 1:
						for an: String in appr:
							if appr[an] == nm:
								var ap := (src.states as Image).get_region(Rect2i(Vector2i(st.find(an) * w, r * h), full.size))
								lines.append("APPROVED %s row %d: %s + layer, %d px differ" % [an, r, nm, _px_diff(whole, ap)])
				var back := _save_webp(img, dir + _dmg_file(lvl, r, hk))      # lossless; a quarter of the PNG's size
				if back == null or back.get_data() != img.get_data():
					bad += 1
					lines.append("FILE %s does not read back as written" % _dmg_file(lvl, r, hk))
			print("damage level %d row %d, %d ms" % [lvl, r, Time.get_ticks_msec() - t0])
		print("G13_CARRIER_SPRITES damage level %d written %d ms" % [lvl, Time.get_ticks_msec() - t0])
	# the approved heavy pictures: the same model, the same damage, in the pose and with the loose parts of the approved sheet
	for sp: Array in _specs():
		if String(sp[1]).begins_with("damaged_heavy"):
			for r in 8:
				var got := (_cell(sp[2], r * PI / 4.0).raw as Image).get_region(Rect2i(off, Vector2i(fw, fh)))
				lines.append("APPROVED %s row %d: this exporter's render, %d px differ" % [sp[1], r,
					_px_diff(got, (src.states as Image).get_region(Rect2i(st.find(sp[1]) * fw, r * fh, fw, fh)))])
	var fires: Array = []      # per facing: the two fires of the heavy level, cell px: [x, y, seen]: the blown battery bay's side, the deck
	for r in 8:
		var Tb := K.body_pose(M.pose(PIV, r * PI / 4.0), 2)
		var bay := M.scr(Tb, Vector3(K.BAYS[2], -K.HW - 0.03, K.ZD_TRAVEL - 0.05)) - Vector2(off)
		var deck := M.scr(Tb, Vector3(1.0, -0.1, K.ZD_TRAVEL + 0.1)) - Vector2(off)
		var seen := M.wdir(Tb, Vector3(0, -1, 0)).dot(M.VIEW) > 0.0
		fires.append([[snappedf(bay.x, 0.01), snappedf(bay.y, 0.01), seen], [snappedf(deck.x, 0.01), snappedf(deck.y, 0.01), true]])
	lines.append_array(_gen_smoke(fires))
	var out := {"cols": DMG_COLS, "frames": names, "main": nmain, "levels": ["light", "heavy"], "file": "units/damage/%s_<level>_r<row><k>.webp" % UNIT, "k": ["", "@2x"],
		"planes": "top to bottom: pixels, cut (alpha: this pixel is replaced), team mask (main frames)", "fires": fires,
		"smoke": {"file": SMOKE_FILE, "frames": SMOKE_N, "cell": [_smoke_cell.position.x, _smoke_cell.position.y, _smoke_cell.size.x, _smoke_cell.size.y], "f": [K.BAYS[2], 1.0], "cols": "the frames of the battery bay's smoke, then those of the deck fire's"}}
	var f := FileAccess.open(dir + DMG_JSON, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  ", true))
	f.close()
	lines.append_array(_ramp_log())
	lines.append("TOTAL frames=%d cells_differ_px=%d spill=%d ms=%d" % [frames.size(), bad, spill, Time.get_ticks_msec() - t0])
	print("\n".join(lines))
	if log_path != "":
		var lf := FileAccess.open(log_path, FileAccess.WRITE)
		lf.store_string("\n".join(lines) + "\n")


## The heavy level's smoke as a loop: the approved model's own puffs (K.smoke_layer), each rising to the place of the next over SMOKE_N pictures, so the
## last leads into the first. A new puff grows in at the fire and the top one thins out to nothing. Picture 0 of both fires is the approved smoke.
func _gen_smoke(fires: Array) -> Array:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_out + "manifest.json"))
	var e: Dictionary = man.vehicles[UNIT]
	var off := Vector2i(int(PIV.x) - int(e.pivot[0]), int(PIV.y) - int(e.pivot[1]))
	var lines: Array = []
	var big := Vector2i(W, HH)
	var pics: Array = []
	var cell := Rect2i()      # the smoke's own cell: what every picture of every facing needs, flames included
	for r in 8:
		var T := M.pose(PIV, r * PI / 4.0)
		for f in SMOKE_N:
			for s in 2:
				var img := Image.create(big.x, big.y, false, Image.FORMAT_RGBA8)
				_smoke(img, T, s, float(f) / SMOKE_N)
				pics.append(img)
				var foot := Vector2i(int(fires[r][s][0]), int(fires[r][s][1])) + off
				var need := img.get_used_rect().merge(Rect2i(foot - Vector2i(12, 14), Vector2i(24, 20)))
				cell = need if cell.size == Vector2i.ZERO else cell.merge(need)
		var mine := Image.create(big.x, big.y, false, Image.FORMAT_RGBA8)
		_smoke(mine, T, 0, 0.0)
		_smoke(mine, T, 1, 0.0)
		var theirs := Image.create(big.x, big.y, false, Image.FORMAT_RGBA8)
		K.smoke_layer(theirs, T, _a({"dmg": 2}))
		lines.append("SMOKE row %d: picture 0 against the approved smoke, %d px differ" % [r, _px_diff(mine, theirs)])
	var edge := 0
	var sheet := Image.create(cell.size.x * SMOKE_N * 2, cell.size.y * 8, false, Image.FORMAT_RGBA8)
	for i in pics.size():
		var used := (pics[i] as Image).get_used_rect()
		edge += int(used.position.x <= 0 or used.position.y <= 0 or used.end.x >= big.x or used.end.y >= big.y)
		var at := Vector2i((i % 2) * SMOKE_N + i / 2 % SMOKE_N, i / (SMOKE_N * 2))
		sheet.blit_rect(pics[i], cell, at * cell.size)
	_smoke_cell = Rect2i(cell.position - off, cell.size)
	lines.append("SMOKE cell %s (carrier cell px), the union of all %d pictures; %d of them touch the canvas edge" % [_smoke_cell, pics.size(), edge])
	var back := _save_webp(sheet, ProjectSettings.globalize_path(_out) + SMOKE_FILE)
	lines.append("SMOKE file reads back as written: %s" % (back != null and back.get_data() == sheet.get_data()))
	return lines


## Fire `s` (0 the battery bay, 1 the deck) of K.smoke_layer with every puff `f` (0 .. 1) of the way to the next one's place.
static func _smoke(img: Image, T: Dictionary, s: int, f: float) -> void:
	var Tb := K.body_pose(T, 2)
	var o := M.scr(T, Vector3.ZERO)
	var vs := absf((M.scr(T, Vector3(0, 0, 1)) - o).y)
	var src: Array = [[Vector3(K.BAYS[2], -K.HW - 0.03, K.ZD_TRAVEL + 0.25), Vector3(0, -1, 0), 11], [Vector3(1.0, -0.1, K.ZD_TRAVEL + 0.55), Vector3(0, 0, 1), 10]][s]
	var p0 := M.scr(Tb, src[0])
	var seen: bool = src[1].z > 0.5 or M.wdir(Tb, src[1]).dot(M.VIEW) > 0.0
	for i in range(int(src[2]) - 1, -2, -1):
		var u := float(i) + f
		var fade := clampf(float(src[2]) - u, 0.0, 1.0) * clampf(u + 1.0 if seen else u - 2.0, 0.0, 1.0)
		if fade <= 0.0:
			continue
		var c := p0 + (M.scr(T, Vector3(0.03 * u * u + 0.05 * u, 0.0, 0.2 + u * 0.5)) - o)
		var rp := (0.3 + 0.11 * u) * vs
		var g := maxf(0.06, 0.09 + 0.03 * u)
		var al := minf(0.92, 0.92 - 0.06 * u) * fade
		var odd := lerpf(float(posmod(i, 2)), float(posmod(i + 1, 2)), f)
		K._puff(img, c, rp, g, al)
		K._puff(img, c + Vector2(-0.6 * rp, 0.25 * rp + odd), rp * 0.62, g + 0.02, al * 0.85)
		K._puff(img, c + Vector2(0.55 * rp, 0.1 * rp - odd), rp * 0.55, g + 0.03, al * 0.8)


## What of a render lies outside its cell: the pixel count, and how many of them are the vehicle rather than its see-through ground shadow.
static func _outside(img: Image, crop: Rect2i) -> String:
	var n := 0
	var solid := 0
	for y in img.get_height():
		for x in img.get_width():
			var al := img.get_pixel(x, y).a
			if al > 0.0 and not crop.has_point(Vector2i(x, y)):
				n += 1
				solid += int(al > 0.5)
	return "%d px, %d of them vehicle" % [n, solid]


## Writes a lossless webp and reads it back. The packer needs much memory for a moment and leaves an empty file when there is none: then it is tried again.
static func _save_webp(img: Image, path: String) -> Image:
	for i in 40:
		img.save_webp(path)
		if FileAccess.get_file_as_bytes(path).size() > 0:
			var back := Image.load_from_file(path)
			if back != null:
				back.convert(Image.FORMAT_RGBA8)
				return back
		print("WEBP retry %d %s" % [i + 1, path.get_file()])
		OS.delay_msec(5000)
	return null


static func _dmg_file(lvl: int, row: int, k: int) -> String:
	return "units/damage/%s_%s_r%d%s.webp" % [UNIT, "light" if lvl == 1 else "heavy", row, "@2x" if k > 1 else ""]


static func _px_diff(a: Image, b: Image) -> int:
	if a.get_format() == b.get_format() and a.get_data() == b.get_data():
		return 0
	var n := 0
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x, y) != b.get_pixel(x, y):
				n += 1
	return n


## Quick look while tuning the layers (writes nothing): 1x against @2x alpha overlap of every layer cell, the same maths as _hd_match.
func _layer_fit() -> void:
	for ls: float in [1.6, 1.8, 2.0]:
		_ls = ls
		_layer_fit_once()


func _layer_fit_once() -> void:
	var worst := {"bed": 2.0, "lash": 2.0}
	for sp: Array in _specs():
		if sp[0] != "layers":
			continue
		var a: Dictionary = sp[2]
		var res: Array = []
		for r in 8:
			var yaw := r * PI / 4.0
			var c1 := _cell(a, yaw)
			var c2 := _cell(a, yaw, 2)
			var i1: Image = c1.raw
			var i2: Image = c2.raw
			var inter := 0
			var uni := 0
			for y in HH:
				for x in W:
					var p := i1.get_pixel(x, y).a >= 0.5
					var n2 := 0
					for q in 4:
						if i2.get_pixel(2 * x + (q & 1), 2 * y + (q >> 1)).a >= 0.5:
							n2 += 1
					var o := n2 >= 2
					if p and o:
						inter += 1
					if p or o:
						uni += 1
			res.append(snappedf(float(inter) / float(uni), 0.01) if uni > 0 else -1.0)
		var kind := String(sp[1]).split("_")[0]
		for v: float in res:
			if v >= 0.0:
				worst[kind] = minf(float(worst[kind]), v)
	print("LAYERFIT size x%.2f worst bed %.2f lash %.2f" % [_ls, worst.bed, worst.lash])


## HD12 twin check, every sheet of the manifest (run after --hd): each cell's @2x alpha is boxed down to 1x (a 1x pixel is set when 2 of its
## 4 @2x pixels are) and compared with the 1x cell, overlap = intersection / union of the opaque pixels. Cells empty in both are skipped.
## Prints one line per sheet (worst and median cell, count under 0.9) and "HDMATCH worst=<x> -> PASS" only when every cell is >= 0.9.
func _hd_match(logpath: String) -> void:
	var lines: Array = []
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUT + "manifest.json"))
	var e: Dictionary = man.vehicles[UNIT]
	var fw := int(e.fw)
	var fh := int(e.fh)
	var sheets := {"main": {"file": e.file, "frames": e.frames, "hd": e.hd.file}, "states": {"file": e.sheets.states.file, "frames": e.sheets.states.frames, "hd": e.sheets.states.hd.file},
		"layers": {"file": e.sheets.layers.file, "frames": e.sheets.layers.frames, "hd": e.sheets.layers.hd.file}}
	var worst_all := 2.0
	var bad_all := 0
	for sh: String in sheets:
		var d: Dictionary = sheets[sh]
		var im1 := Image.load_from_file(ProjectSettings.globalize_path(OUT + String(d.file)))
		var im2 := Image.load_from_file(ProjectSettings.globalize_path(OUT + String(d.hd)))
		var names: Array = d.frames
		var ious: Array = []
		var worst := 2.0
		var wname := ""
		var bad := 0
		if im2.get_width() != im1.get_width() * HD_K or im2.get_height() != im1.get_height() * HD_K:
			lines.append("HDMATCH %s size mismatch: 1x %dx%d, @2x %dx%d" % [sh, im1.get_width(), im1.get_height(), im2.get_width(), im2.get_height()])
			worst = 0.0
			bad = 1
		else:
			for i in names.size():
				for r in 8:
					var inter := 0
					var uni := 0
					for y in fh:
						for x in fw:
							var a1 := im1.get_pixel(i * fw + x, r * fh + y).a >= 0.5
							var n2 := 0
							for q in 4:
								if im2.get_pixel((i * fw + x) * HD_K + (q & 1), (r * fh + y) * HD_K + (q >> 1)).a >= 0.5:
									n2 += 1
							var a2 := n2 >= 2
							if a1 and a2:
								inter += 1
							if a1 or a2:
								uni += 1
					if uni == 0:
						continue
					var iou := float(inter) / float(uni)
					ious.append(iou)
					if iou < worst:
						worst = iou
						wname = "%s row %d" % [names[i], r]
					if iou < 0.9:
						bad += 1
		ious.sort()
		var med: float = ious[ious.size() / 2] if not ious.is_empty() else 0.0
		lines.append("HDMATCH %-6s cells=%d worst=%.3f (%s) median=%.3f under_0.9=%d" % [sh, ious.size(), worst, wname, med, bad])
		worst_all = minf(worst_all, worst)
		bad_all += bad
	lines.append("HDMATCH worst=%.3f cells_under_0.9=%d -> %s" % [worst_all, bad_all, "PASS" if worst_all >= 0.9 and bad_all == 0 else "FAIL"])
	var f := FileAccess.open(logpath, FileAccess.WRITE)
	for l in lines:
		f.store_line(String(l))
		print(l)
	f.close()


# ------------------------------------------------------------------ diff against the approved contact-sheet pages
static func _shift255(a: int) -> int:
	return (((a >> 8) + a) >> 8)


## Pillow's alpha_composite of a straight-alpha pixel over an opaque ground pixel.
static func _over(sr: int, sg: int, sb: int, sa: int, g: Color) -> Array:
	var dr := g.r8
	var dg := g.g8
	var db := g.b8
	if sa == 0:
		return [dr, dg, db]
	if sa == 255:
		return [sr, sg, sb]
	var outa255 := sa * 255 + 255 * (255 - sa)
	var c1 := sa * 255 * 255 * 128 / outa255
	var c2 := 255 * 128 - c1
	var o := []
	for pair: Array in [[sr, dr], [sg, dg], [sb, db]]:
		var tmp: int = int(pair[0]) * c1 + int(pair[1]) * c2
		o.append(_shift255(tmp + (0x80 << 7)) >> 7)
	return o


func _cell_src(name: String, yaw_row: int, a: Dictionary, from_sprite: String) -> Image:
	if from_sprite != "":      # rebuild the 600 x 330 cell from the exported sprite frame, then tint it like the sheet does
		return _sprite_cell(from_sprite, yaw_row)
	return _cell(a, yaw_row * PI / 4.0).tinted


var _man_cache: Dictionary = {}
var _sheet_cache: Dictionary = {}


## The team mask of a sprite frame on the same 600 x 330 cell (alpha > 0 = a team colour pixel).
func _sprite_mask_cell(frame: String, row: int) -> Image:
	return _sprite_cell(frame, row, true)


func _sprite_cell(frame: String, row: int, want_mask := false) -> Image:
	if _man_cache.is_empty():
		_man_cache = JSON.parse_string(FileAccess.get_file_as_string(OUT + "manifest.json"))
	var e: Dictionary = _man_cache.vehicles[UNIT]
	var fw := int(e.fw)
	var fh := int(e.fh)
	var sh: Dictionary = e
	var names: Array = e.frames
	if not names.has(frame):
		sh = e.sheets.states
		names = sh.frames
	var idx := names.find(frame)
	var fk: String = sh.file
	if want_mask:
		var mcell := Image.create(W, HH, false, Image.FORMAT_RGBA8)
		var mimg := Image.load_from_file(ProjectSettings.globalize_path(OUT + sh.mask))
		var mo: Array = e.pivot
		mcell.blit_rect(mimg.get_region(Rect2i(idx * fw, row * fh, fw, fh)), Rect2i(0, 0, fw, fh), Vector2i(int(PIV.x) - int(mo[0]), int(PIV.y) - int(mo[1])))
		return mcell
	if not _sheet_cache.has(fk):
		_sheet_cache[fk] = [Image.load_from_file(ProjectSettings.globalize_path(OUT + sh.file)), Image.load_from_file(ProjectSettings.globalize_path(OUT + sh.mask))]
	var raw: Image = (_sheet_cache[fk][0] as Image).get_region(Rect2i(idx * fw, row * fh, fw, fh))
	var msk: Image = (_sheet_cache[fk][1] as Image).get_region(Rect2i(idx * fw, row * fh, fw, fh))
	var tin := H.tint(raw, msk, L.TEAM)
	var cell := Image.create(W, HH, false, Image.FORMAT_RGBA8)
	var o: Array = e.pivot
	cell.blit_rect(tin, Rect2i(0, 0, fw, fh), Vector2i(int(PIV.x) - int(o[0]), int(PIV.y) - int(o[1])))
	return cell


## True when the pixel or one of its 8 neighbours is a team colour pixel of mask cell m (the renderer's outline takes its tone from the neighbour).
static func _near_team(m: Image, x: int, y: int) -> bool:
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var qx: int = x + dx
			var qy: int = y + dy
			if qx >= 0 and qy >= 0 and qx < W and qy < HH and m.get_pixel(qx, qy).a > 0.0:
				return true
	return false


## One page of the contact sheet: names in order, zoom, columns, centre mode, caption room. cells: name -> Image. Returns {name: [diff, tol1, total, team]}.
## masks: name -> the cell's team mask. A pixel that differs from the approved page only where the exported mask marks team colour is counted
## in "team" (the art1d team bands, an intended edit), never in diff; every other differing pixel counts in diff and fails the check.
func _page_diff(page: String, names: Array, zoom: int, cols: int, centre: bool, capr: int, cells: Dictionary, masks := {}) -> Dictionary:
	var pg := Image.load_from_file(ProjectSettings.globalize_path(DOCS + "carrier_%s.png" % page))
	pg.convert(Image.FORMAT_RGBA8)
	var gap := 10
	var colw := (1900 - gap) / cols
	var bbs := {}
	var ux0 := 1000000
	var uy0 := 1000000
	var ux1 := -1
	var uy1 := -1
	var bw := 0
	var bh := 0
	for n: String in names:
		var r: Rect2i = (cells[n] as Image).get_used_rect()
		bbs[n] = r
		ux0 = mini(ux0, r.position.x)
		uy0 = mini(uy0, r.position.y)
		ux1 = maxi(ux1, r.end.x)
		uy1 = maxi(uy1, r.end.y)
		bw = maxi(bw, r.size.x + 12)
		bh = maxi(bh, r.size.y + 12)
	var box := Rect2i(ux0 - 6, uy0 - 6, ux1 - ux0 + 12, uy1 - uy0 + 12)
	if centre:
		box = Rect2i(0, 0, bw, bh)
	var cw := box.size.x * zoom
	var ch := box.size.y * zoom
	var out := {}
	for i in names.size():
		var n: String = names[i]
		var bx := box
		if centre:
			var r: Rect2i = bbs[n]
			var cx := (r.position.x + r.end.x) / 2
			var cy := (r.position.y + r.end.y) / 2
			bx = Rect2i(cx - bw / 2, cy - bh / 2, bw, bh)
		var px := gap + (i % cols) * colw + (colw - gap - cw) / 2
		var py := 40 + (i / cols) * (ch + capr)
		var src: Image = cells[n]
		var diff := 0
		var tol1 := 0
		var team := 0
		var msk: Image = masks.get(n, null)
		for zy in ch:
			var sy := bx.position.y + zy / zoom
			for zx in cw:
				var sx := bx.position.x + zx / zoom
				var c := Color(0, 0, 0, 0)
				if sx >= 0 and sy >= 0 and sx < W and sy < HH:
					c = src.get_pixel(sx, sy)
				var o := _over(c.r8, c.g8, c.b8, c.a8, GROUND) if (sx >= 0 and sy >= 0 and sx < W and sy < HH) else [0, 0, 0]
				var q := pg.get_pixel(px + zx, py + zy)
				var d := absi(int(o[0]) - q.r8) + absi(int(o[1]) - q.g8) + absi(int(o[2]) - q.b8)
				if d != 0 and msk != null and _near_team(msk, sx, sy):
					team += 1      # a team colour pixel the approved cell has in another colour (the art1d team band), or the outline pixel beside one
					continue
				if d != 0:
					diff += 1
				if absi(int(o[0]) - q.r8) > 1 or absi(int(o[1]) - q.g8) > 1 or absi(int(o[2]) - q.b8) > 1:
					tol1 += 1
		out[n] = [diff, tol1, cw * ch, team / (zoom * zoom)]
	return out


func _diff(logpath: String) -> void:
	var lines: Array = []
	var total := 0
	var total_tol := 0
	var cells_n := 0
	var emit := func(tag: String, name: String, res: Array, note: String) -> void:
		var tn := "  [INFO team band pixels excluded: %d src px, all under the exported team mask]" % int(res[3]) if res.size() > 3 and int(res[3]) > 0 else ""
		lines.append("DIFF %s %-26s px_differ=%d (over 1 level: %d) of %d%s%s" % [tag, name, res[0], res[1], res[2], tn, note])
	# facings: the exported sprite (idle, rows 0..7) against carrier_facings.png
	var cs := {}
	var cm := {}
	var names: Array = []
	for r in 8:
		names.append("facing_empty_r%d" % r)
		cs[names[r]] = _sprite_cell("idle", r)
		cm[names[r]] = _sprite_mask_cell("idle", r)
	var res := _page_diff("facings", names, 2, 4, false, 66, cs, cm)
	for n: String in names:
		emit.call("sprite", n, res[n], "")
		total += int(res[n][0])
		total_tol += int(res[n][1])
		cells_n += 1
	# large views (centre, x6): large_empty = idle row 2, large_goods = goods_travel row 2 (the APC cells need the game APC: not compared)
	var lg := {"large_empty": _sprite_cell("idle", 2), "large_goods": _sprite_cell("goods_travel", 2)}
	var lm := {"large_empty": _sprite_mask_cell("idle", 2), "large_goods": _sprite_mask_cell("goods_travel", 2)}
	var lres := _page_diff("large", ["large_empty", "large_goods", "large_apc", "large_apc_b"], 6, 2, true, 66, _with_blank(lg, ["large_apc", "large_apc_b"]), lm)
	for n: String in ["large_empty", "large_goods"]:
		emit.call("sprite", n, lres[n], "")
		total += int(lres[n][0])
		total_tol += int(lres[n][1])
		cells_n += 1
	# goods steps (centre, x3, 3 columns)
	var gmap := {"goods0": "stakes", "goods1": "pallets_2", "goods2": "pallets_4", "goods3": "pallets_6", "goods4": "goods_strapped"}
	var gc := {}
	var gm := {}
	for n: String in gmap:
		gc[n] = _sprite_cell(gmap[n], 2)
		gm[n] = _sprite_mask_cell(gmap[n], 2)
	gc["goods5"] = _cell(_a({"zd": 0.90, "tw": 1.0, "load": "goods", "npal": 18, "clamp": 1.0, "lamps": true, "dir": -1.0, "team13": false}), PI / 2.0).tinted
	var gres := _page_diff("goods", ["goods0", "goods1", "goods2", "goods3", "goods4", "goods5"], 3, 3, true, 66, gc, gm)
	for n: String in gres:
		emit.call("sprite" if gmap.has(n) else "render", n, gres[n], "" if gmap.has(n) else "  (lamps frame re-rendered: the sprite has lamps_a/lamps_b at other poses)")
		total += int(gres[n][0])
		total_tol += int(gres[n][1])
		cells_n += 1
	# damage page (centre, x4, 2 columns): dmg2 carries the dashed guide on the page, so it is not compared
	var dc := {"large_empty": _sprite_cell("idle", 2), "dmg1": _cell(_a({"dmg": 1, "team13": false}), PI / 2.0).tinted, "dmg2": _sprite_cell("idle", 2),
		"dmg2b": _cell(_a({"dmg": 2, "load": "goods", "npal": 6, "rampA": 1.0, "tw": 1.0, "team13": false}), PI * 1.5).tinted}
	var dmk := {"large_empty": _sprite_mask_cell("idle", 2), "dmg2": _sprite_mask_cell("idle", 2)}
	var dres := _page_diff("damage", ["large_empty", "dmg1", "dmg2", "dmg2b"], 4, 2, true, 126, dc, dmk)
	emit.call("render", "dmg1 (approved pose)", dres.dmg1, "  (re-rendered through the sprite pipeline; the sprite itself carries the art4 stage edits, counted below)")
	total += int(dres.dmg1[0])
	total_tol += int(dres.dmg1[1])
	cells_n += 1
	emit.call("render", "dmg2b (approved pose)", dres.dmg2b, "  (re-rendered through the sprite pipeline)")
	total += int(dres.dmg2b[0])
	total_tol += int(dres.dmg2b[1])
	cells_n += 1
	# heavy sprite vs the approved heavy cell: the art4 sprite-stage edits differ on purpose; count them
	var hs := _sprite_cell("damaged_heavy", 6)
	var hr: Image = _cell(_a({"dmg": 2, "load": "goods", "npal": 6, "rampA": 1.0, "tw": 1.0, "team13": false}), PI * 1.5).tinted
	var stage := 0
	for y in HH:
		for x in W:
			if hs.get_pixel(x, y) != hr.get_pixel(x, y):
				stage += 1
	var ls := _sprite_cell("damaged_light", 2)
	var lr: Image = _cell(_a({"dmg": 1, "team13": false}), PI / 2.0).tinted
	var lstage := 0
	for y in HH:
		for x in W:
			if ls.get_pixel(x, y) != lr.get_pixel(x, y):
				lstage += 1
	lines.append("INFO damaged_light row 2 sprite vs approved cell: %d px differ (art4 sprite-stage edit: flat tyre squashed and creased; plus the art1d team bands)" % lstage)
	lines.append("INFO damaged_heavy row 6 sprite vs approved cell: %d px differ (art4 sprite-stage edits: squashed low-side tyres, stub, head pixels, smoke mask; plus the art1d team bands)" % stage)
	lines.append("DIFF dmg2 (guide drawn on the page) not compared")
	lines.append("DIFF large_apc, large_apc_b, seq*, line, night_apc not compared: they carry the game APC, which the sprites never draw")
	lines.append("DIFF TOTAL cells=%d px_differ=%d (over 1 level: %d)" % [cells_n, total, total_tol])
	var f := FileAccess.open(logpath, FileAccess.WRITE)
	for l in lines:
		f.store_line(String(l))
		print(l)
	f.close()


func _with_blank(d: Dictionary, extra: Array) -> Dictionary:
	var o := d.duplicate()
	for n: String in extra:
		o[n] = d["large_empty"]
	return o


# ------------------------------------------------------------------ size check
func _bbox_w(img: Image, row: int, col: int, fw: int, fh: int, thresh: float) -> Array:
	var x0 := 1000000
	var x1 := -1
	var y0 := 1000000
	var y1 := -1
	for y in fh:
		for x in fw:
			if img.get_pixel(col * fw + x, row * fh + y).a >= thresh:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				y0 = mini(y0, y)
				y1 = maxi(y1, y)
	return [x1 - x0 + 1, y1 - y0 + 1]


func _size(logpath: String) -> void:
	var lines: Array = []
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUT + "manifest.json"))
	var e: Dictionary = man.vehicles[UNIT]
	var fw := int(e.fw)
	var fh := int(e.fh)
	var img := Image.load_from_file(ProjectSettings.globalize_path(OUT + e.file))
	# 2:1 dimetric, 4 m a tile: a metre along a world axis is 8 px across and 4 px down; at yaw 45 the footprint's width runs 11.31 px a metre across the hull
	var k45 := 8.0 * sqrt(2.0)
	var rows_w: Array = []
	for r in 8:
		rows_w.append(_bbox_w(img, r, 0, fw, fh, 0.5))
	var w0: Array = rows_w[0]
	var wmin := 1000000
	for r in 8:
		wmin = mini(wmin, int(rows_w[r][0]))
	# the renderer's outline is 1 px on each side: it is not metal, so it comes off both extents
	var width_m := float(wmin - 2) / k45
	var len_m := float(int(w0[0]) - 2) / 8.0 - width_m
	var ws: Array = []
	for r in 8:
		ws.append(int(rows_w[r][0]))
	lines.append("SIZE sprite idle bbox widths per facing row 0..7 (opaque px): %s; row 0 bbox %dx%d" % [str(ws), w0[0], w0[1]])
	lines.append("SIZE width  measured %.2f m = (narrowest row %d px - 2 px outline) / %.2f px per m (hull axis along the screen's vertical, yaw 45 deg); model deck 3.80 m" % [width_m, wmin, k45])
	lines.append("SIZE length measured %.2f m = (row 0 bbox %d px - 2 px outline) / 8 px per m (yaw 0: 8 px a metre along each ground axis) minus the measured width; model: gates end to end 11.24 m, deck 11.00 m" % [len_m, w0[0]])
	var tol_w := absf(width_m - 3.80)
	var tol_l := absf(len_m - 11.24)
	lines.append("SIZE 11.24 x 3.80 m target: length off %.2f m, width off %.2f m (one pixel is %.2f m across the hull, %.2f m along it; tolerance 0.30 m) -> %s" % [tol_l, tol_w, 1.0 / k45, 1.0 / 8.0,
		"PASS" if tol_w <= 0.3 and tol_l <= 0.3 else "FAIL"])
	lines.append("SIZE lane: 3.80 m deck in the 4.26 m lane leaves %.2f m a side (RESEARCH.md section 4); widest measured hull %.2f m <= 4.26 m, arm hinge outer %.2f m <= 1.90 m half width -> %s" % [(4.26 - 3.80) / 2.0, width_m, K.ARM_R + 0.08, "PASS" if width_m <= 4.26 and K.ARM_R + 0.08 <= 1.90 else "FAIL"])
	# The Leviathan gallery reference is the LANE it leaves (bore r 4.5 m, road 4.26 m wide, RESEARCH.md section 4), not the borer's hull
	# (a 9 m bore machine). So the lane is the reference here: width in tiles of the same scale, drawn as a 4.26 m strip.
	var lane_px := 4.26 * k45
	lines.append("SIZE Leviathan gallery reference: the 4.26 m road lane is %.1f px across at yaw 45 on this scale; the carrier hull is %d px (%d px a side to spare, %.2f m)" % [lane_px, wmin - 2, int((lane_px - float(wmin - 2)) / 2.0), (4.26 - width_m) / 2.0])
	lines.append("SIZE lane clearance: %.2f m a side measured (%.2f m designed); LINK_CLEARANCE test owns the in-game numbers" % [(4.26 - width_m) / 2.0, 0.23])
	var f := FileAccess.open(logpath, FileAccess.WRITE)
	for l in lines:
		f.store_line(String(l))
		print(l)
	f.close()


# ------------------------------------------------------------------ contact pictures
func _contact(dir: String) -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUT + "manifest.json"))
	var e: Dictionary = man.vehicles[UNIT]
	var fw := int(e.fw)
	var fh := int(e.fh)
	var sheets := {"main": {"file": e.file, "mask": e.mask, "frames": e.frames}, "states": e.sheets.states, "layers": e.sheets.layers}
	var loaded := {}
	for sh: String in sheets:
		var raw := Image.load_from_file(ProjectSettings.globalize_path(OUT + String(sheets[sh].file)))
		var msk := Image.load_from_file(ProjectSettings.globalize_path(OUT + String(sheets[sh].mask)))
		loaded[sh] = H.tint(raw, msk, L.TEAM)
	DirAccess.make_dir_recursive_absolute(dir)
	var clips: Dictionary = e.clips
	var order: Array = clips.keys()
	for z in [1, 3]:
		for cn: String in order:
			var cl: Dictionary = clips[cn]
			var names: Array = cl.frames
			var shn: String = cl.sheet
			var snames: Array = sheets[shn].frames
			var pad: int = 4 * z
			var head: int = 12 * z
			var img := Image.create(names.size() * fw * z + pad * (names.size() + 1), 8 * fh * z + pad * 9 + head, false, Image.FORMAT_RGBA8)
			img.fill(GROUND)
			L.text(img, "%s  %d frames x 8 facings at %dx" % [cn, names.size(), z], 4, 3, L.TEXT, maxi(1, z))
			for i in names.size():
				var idx := snames.find(names[i])
				for r in 8:
					var fr: Image = (loaded[shn] as Image).get_region(Rect2i(idx * fw, r * fh, fw, fh))
					if z > 1:
						fr.resize(fw * z, fh * z, Image.INTERPOLATE_NEAREST)
					img.blend_rect(fr, Rect2i(0, 0, fw * z, fh * z), Vector2i(pad + i * (fw * z + pad), head + pad + r * (fh * z + pad)))
			img.save_png(dir.path_join("art1-clip-%s-%dx.png" % [cn, z]))
	# one overview at 1x of both whole sheets
	for sh: String in sheets:
		var im: Image = (loaded[sh] as Image).duplicate()
		var bg := Image.create(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8)
		bg.fill(GROUND)
		bg.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)
		bg.save_png(dir.path_join("art1-sheet-%s-1x.png" % sh))
	print("G13_CARRIER_SPRITES contact written to %s (%d clips, 1x and 3x)" % [dir, order.size()])
