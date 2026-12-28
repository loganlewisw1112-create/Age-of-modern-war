extends SceneTree
## G13 slice 9 (LOG-05i-R): the pictures of the shared power grid. The grid's gear stands inside the approved power substation of the maglev terminal
## (tools/art/g13_floor_maglev.gd details(), f 172-190, r 12-18.5): transformers, switchgear, fence and cable riser are drawn with the same numbers and are
## not moved; what is new is the end of the superconducting line: two three-pole isolators with moving blades on the switchgear roof, the copper busbars
## between them, cooler fans, the nitrogen vessel with its vent stack, the cable's sealing end and the flow board on the riser.
## Real equipment looked at first: docs/g13/grid/GRID_RESEARCH.md.
##   godot --headless --path . -s tools/art/g13_grid_sheet.gd -- [--only=sub,line,icons,sheet] [--states=idle,out] [--out=<abs dir>] [--frames=<abs dir>]
## Writes assets/art/g13_grid (or --out): sub/, line/, icons/ and manifest.json; --frames also writes whole frames on the floor for the review loops.
##
## HOW A PICTURE IS STORED. A state has up to three layers: "still" (what differs from the approved terminal picture with its substation, opaque), "move" (frames: what differs from the
## still, opaque) and "fx" (frames: vapour, light, sparks, see-through). Laid on the approved floor in this order they give the drawn frame exactly.
## Art state: ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING.
const F = preload("res://tools/art/g13_floor_maglev.gd")
const K = preload("res://tools/art/g13_floor_kit.gd")
const L = preload("res://tools/art/g12_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")

const HZ := 12
const SEED := 3
const SPOT := Vector2(181.0, 15.25)                 # metres: the place of the terminal floor every substation picture hangs on
const SUB_SIZE := Vector2i(380, 330)
const SUB_AT := Vector2i(190, 210)                  # the spot's pixel on the working canvas
const LINE_SIZE := Vector2i(260, 220)
const LINE_AT := Vector2i(60, 90)
const MOD := 32                                     # one line module: 4 m of link = 32 px to the right and 16 down

const PORC := Color8(124, 74, 54)                   # brown porcelain
const COPPER := Color8(176, 116, 80)
const COPPER_L := Color8(224, 178, 134)
const STEEL := Color8(110, 116, 120)
const STEEL_D := Color8(62, 68, 70)
const CRYO := Color8(170, 180, 178)                 # stainless vacuum jacket
const FAN_D := Color8(38, 42, 42)
const DARK := Color8(30, 33, 34)
const CHAR := Color8(44, 42, 40)
const SOOT := Color8(28, 26, 25)
const AMBER := Color8(246, 172, 56)
const CYAN := Color8(86, 204, 240)
const RED := Color8(240, 60, 44)
const GREEN := Color8(70, 200, 120)
const BLUE := Color8(96, 160, 250)
const YEL := Color8(222, 178, 52)
const VAP := Color8(212, 226, 232)

const LOOPS := {"idle": 1, "out": 12, "in": 12, "off": 1, "tripped": 24, "cooling": 24}
const CLIPS := {"trip": 36, "reset": 30, "isolate": 24}

var _out := "res://assets/art/g13_grid/"
var _frames := ""
var _only: Array = ["sub", "line", "icons"]
var _states: Array = []
var _floor: Image             # the bare floor
var _base: Image              # with the approved substation: what the terminal picture shows
var _man := {}
var T: Dictionary


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--only="):
			_only = Array(s.substr(7).split(","))
		elif s.begins_with("--states="):
			_states = Array(s.substr(9).split(","))
		elif s.begins_with("--out="):
			_out = s.substr(6).path_join("")
			if not _out.ends_with("/"):
				_out += "/"
		elif s.begins_with("--frames="):
			_frames = s.substr(9)
	for d in ["sub", "line", "icons"]:
		DirAccess.make_dir_recursive_absolute(_abs(_out + d))
	var had = JSON.parse_string(FileAccess.get_file_as_string(_out + "manifest.json")) if FileAccess.file_exists(_out + "manifest.json") else null
	_man = had if had is Dictionary else {}
	_man.merge({"format": "g13 grid 1", "group": "g13_grid", "state": "ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING", "hz": HZ, "tool": "tools/art/g13_grid_sheet.gd"}, true)
	K._load_art()
	if _only.has("sub"):
		_sub()
	if _only.has("line"):
		_line()
	if _only.has("line_floor") and _frames != "":
		_line_floor()
	if _only.has("icons"):
		_icons()
	var f := FileAccess.open(_out + "manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_man, "\t", true) + "\n")
	f.close()
	quit()


func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p) if p.begins_with("res://") else p


# ================================================================== canvas and layers
func _canvas(size: Vector2i, org: Vector2) -> void:
	K.CW = size.x
	K.CH = size.y
	K.ORG = org
	K._T = M.pose(org, 0.0)
	K.PH = 0.0
	T = K._T


## The approved floor round the substation: tiles, back wall and painted lines, no machine and nobody.
func _sub_floor() -> Image:
	var spec: Dictionary = F.spec()
	K.set_canvas(spec)
	var c := Vector2((SPOT.x - SPOT.y) / 4.0 * 32.0, (SPOT.x + SPOT.y) / 4.0 * 16.0).floor()
	_canvas(SUB_SIZE, Vector2(SUB_AT) - c)
	return K.build({"tubes": [], "paint": spec.paint, "hall": func(_S): pass}, 0.0, SEED).img


func _shot(draw: Callable, under: Image) -> Image:
	var S: Array = []
	draw.call(S)
	var im: Image = under.duplicate()
	var top := K._render(S, true, SEED)
	im.blend_rect(top, Rect2i(Vector2i.ZERO, top.get_size()), Vector2i.ZERO)
	return im


func _px(f: float, r: float, z := 0.0) -> Vector2:
	return K.iso(f / 4.0, r / 4.0, z * M.ZP)


## The pixels of `a` that are not the same in `b`.
func _diff(a: Image, b: Image) -> Image:
	var da := a.get_data().to_int32_array()
	var db := b.get_data().to_int32_array()
	for i in da.size():
		if da[i] == db[i]:
			da[i] = 0
	return Image.create_from_data(a.get_width(), a.get_height(), false, Image.FORMAT_RGBA8, da.to_byte_array())


## Frames cut to what is drawn in any of them, equal ones once, in a grid. `spot`: the pixel of the canvas the picture hangs on.
func _pack(imgs: Array, file: String, spot: Vector2i, cut := Rect2i()) -> Dictionary:
	var r := cut
	if cut.size.x == 0:
		for im in imgs:
			var u: Rect2i = (im as Image).get_used_rect()
			if u.size.x > 0:
				r = u if r.size.x == 0 else r.merge(u)
	if r.size.x == 0:
		return {}
	var uniq: Array = []
	var seen := {}
	var seq: Array = []
	for im in imgs:
		var part: Image = (im as Image).get_region(r)
		var h := hash(part.get_data())
		if not seen.has(h):
			seen[h] = uniq.size()
			uniq.append(part)
		seq.append(seen[h])
	var cols := clampi(2040 / r.size.x, 1, mini(8, uniq.size()))
	var sheet := Image.create(r.size.x * cols, r.size.y * int(ceil(uniq.size() / float(cols))), false, Image.FORMAT_RGBA8)
	for i in uniq.size():
		sheet.blit_rect(uniq[i], Rect2i(Vector2i.ZERO, r.size), Vector2i((i % cols) * r.size.x, (i / cols) * r.size.y))
	sheet.save_png(_abs(_out + file))
	var e := {"file": file, "size": [r.size.x, r.size.y], "at": [spot.x - r.position.x, spot.y - r.position.y]}
	if imgs.size() > 1:
		e.merge({"frames": imgs.size(), "cols": cols, "seq": seq})
	return e


func _store(group: String, key: String, bodies: Array, fxs: Array, extra := {}) -> void:
	var e := extra.duplicate()
	var still := _pack([_diff(bodies[0], _base)], "%s/%s.png" % [group, key], SUB_AT)
	if not still.is_empty():
		e["still"] = still
	if bodies.size() > 1:
		var mv := _pack(bodies.map(func(b): return _diff(b, bodies[0])), "%s/%s_move.png" % [group, key], SUB_AT)
		if not mv.is_empty():
			e["move"] = mv
	if not fxs.is_empty():
		var fx := _pack(fxs, "%s/%s_fx.png" % [group, key], SUB_AT)
		if not fx.is_empty():
			e["fx"] = fx
	_man[group][key] = e
	if _frames != "":
		DirAccess.make_dir_recursive_absolute(_frames.path_join(key))
		var n := maxi(bodies.size(), fxs.size())
		for k in n:
			var im: Image = (bodies[k % bodies.size()] as Image).duplicate()
			if not fxs.is_empty():
				im.blend_rect(fxs[k % fxs.size()], Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)
			im.save_png(_frames.path_join(key).path_join("f%02d.png" % k))
	print("GRID %s/%s body=%d fx=%d" % [group, key, bodies.size(), fxs.size()])


# ================================================================== the substation
func _want(key: String) -> bool:
	return _states.is_empty() or _states.has(key)


func _sub() -> void:
	_floor = _sub_floor()
	_base = _shot(func(S): _approved(S, _pose("idle", 0, false)), _floor)
	if _frames != "":
		DirAccess.make_dir_recursive_absolute(_frames)
		_floor.save_png(_frames.path_join("floor.png"))
		_base.save_png(_frames.path_join("base.png"))
	if not _man.has("sub"):
		_man["sub"] = {}
	_man["sub_spot"] = [SPOT.x, SPOT.y]
	for hurt in [false, true]:
		for st in LOOPS:
			var key: String = st + ("_hurt" if hurt else "")
			if not _want(key):
				continue
			var n: int = LOOPS[st]
			var bodies: Array = []
			var fxs: Array = []
			var seen := {}
			for k in n:
				var a := _pose(st, k, hurt)
				if not seen.has(str(a)):
					seen[str(a)] = _shot(func(S): _station(S, a), _floor)
				bodies.append(seen[str(a)])
			var live: bool = st in ["idle", "out", "in"]
			if hurt or st in ["tripped", "cooling"]:
				for k in 24:
					fxs.append(_loop_fx(st, k, hurt, live))
			_store("sub", key, bodies, fxs, {"loop": true})
	for c in CLIPS:
		if not _want(c):
			continue
		var bodies: Array = []
		var fxs: Array = []
		var n: int = CLIPS[c]
		for k in n:
			var a := _clip_pose(c, k)
			bodies.append(_shot(func(S): _station(S, a), _floor))
			fxs.append(_clip_fx(c, k, a))
		var ends := {"trip": ["out", "tripped"], "reset": ["cooling", "idle"], "isolate": ["idle", "off"]}
		_store("sub", c, bodies, fxs, {"loop": false, "from": ends[c][0], "to": ends[c][1]})
	if _man.sub.has("isolate"):
		_man.sub["energize"] = {"loop": false, "from": "off", "to": "idle", "reverse_of": "isolate"}
	if _want("wrecked"):
		var im := _shot(func(S): _wreck(S, -1), _floor)
		var fx: Array = []
		for k in 24:
			fx.append(_smoke(k))
		_store("sub", "wrecked", [im], fx, {"loop": true})
	if _want("repair_wreck"):
		var bodies: Array = []
		var fx: Array = []
		var seen := {}
		for k in 24:
			var w := int(k / 4) % 2
			if not seen.has(w):
				seen[w] = _shot(func(S): _wreck(S, w), _floor)
			bodies.append(seen[w])
			fx.append(_weld(k, 176.9, 18.0, 2.05))
		_store("sub", "repair_wreck", bodies, fx, {"loop": true})
	for s in 3:
		if _want("repair_%d" % s):
			var bodies: Array = []
			var fx: Array = []
			var seen := {}
			for k in 24:
				var w := int(k / 3) % 2
				if not seen.has(w):
					seen[w] = _shot(func(S): _station(S, _repair_pose(s, 0.0, w)), _floor)
				bodies.append(seen[w])
				fx.append(_weld(k, 181.0, 18.3, 1.35))
			_store("sub", "repair_%d" % s, bodies, fx, {"loop": true})
		if _want("repair_%d_lower" % s):
			var bodies: Array = []
			for k in 24:
				var h := 2.3 * (1.0 - smoothstep(2.0, 21.0, float(k)))
				bodies.append(_shot(func(S): _station(S, _repair_pose(s, snappedf(h, 0.05), 0)), _floor))
			_store("sub", "repair_%d_lower" % s, bodies, [], {"loop": false, "from": "repair_%d" % (s - 1) if s > 0 else "off_hurt", "to": "repair_%d" % s})


func _pose(st: String, k: int, hurt: bool) -> Dictionary:
	var a := {"open": 0.0, "earth": 0.0, "fan": 0, "lamps": "ok", "board": "", "chase": 0, "beacon": -1, "cold": true, "hurt": hurt, "work": -1, "done": 3, "hook": 0.0}
	match st:
		"out", "in":
			a.fan = k % 4
			a.board = st
			a.chase = k / 3
		"off":
			a.merge({"open": 1.0, "earth": 1.0, "lamps": "dark", "cold": false}, true)
		"tripped":
			a.merge({"open": 1.0, "lamps": "trip", "beacon": 1 if k % 12 < 6 else 0}, true)
		"cooling":
			a.merge({"open": 1.0, "lamps": "cool", "board": "cool", "chase": k / 6}, true)
	return a


func _repair_pose(s: int, h: float, w: int) -> Dictionary:
	var a := _pose("off", 0, true)
	a.merge({"work": w, "done": s, "hook": h, "lamps": "work"}, true)
	return a


static func _bounce(t: float) -> float:      # 0 .. 1 with one small swing back at the stop
	if t <= 0.0:
		return 0.0
	if t >= 1.0:
		return 1.0
	return 1.0 - pow(1.0 - t, 2.0) + 0.07 * sin(t * TAU) * (1.0 - t)


func _clip_pose(c: String, k: int) -> Dictionary:
	var a := _pose("idle", 0, false)
	match c:
		"trip":       # springs throw the blades open in four frames; lamps and beacon follow, the fans run down
			a.open = snappedf(_bounce((k - 3) / 6.0), 0.01)
			a.board = "out" if k < 4 else ""
			a.chase = k / 3
			a.fan = k % 4 if k < 6 else ((k / 2) % 4 if k < 16 else ((k / 4) % 4 if k < 28 else 0))
			a.lamps = "ok" if k < 5 else "trip"
			a.beacon = -1 if k < 6 else (1 if posmod(k - 12, 12) < 6 else 0)
		"reset":      # the motor drive lowers the blades into the jaws; the panels come back one after another
			a.open = snappedf(1.0 - smoothstep(3.0, 15.0, float(k)), 0.01)
			a.board = "cool" if k < 16 else ""
			a.chase = k / 6
			a.lamps = "cool" if k < 16 else "run%d" % mini(8, k - 16)
			if k >= 24:
				a.lamps = "ok"
		"isolate":    # blades up by motor drive, then the earthing blades come up and touch
			a.open = snappedf(smoothstep(2.0, 14.0, float(k)), 0.01)
			a.earth = snappedf(smoothstep(14.0, 21.0, float(k)), 0.01)
			a.lamps = "ok" if k < 2 else "dim%d" % mini(8, k - 1)
			a.cold = k < 12
			if k >= 10:
				a.lamps = "dark"
	return a


func bx(pt: Dictionary, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float, col: Color) -> void:
	L.bx(pt, T, f0, f1, r0, r1, z0, z1, L.rp(col))


func cz(pt: Dictionary, f: float, r: float, z0: float, z1: float, rad: float, col: Color, n := 8, r1 := -1.0) -> void:
	L.cylz(pt, T, f, r, z0, z1, rad, L.rp(col), n, {}, r1)


func rod(pt: Dictionary, a: Vector3, b: Vector3, rad: float, col: Color, n := 4) -> void:
	L.rod(pt, T, a, b, rad, L.rp(col), n)


func _new(S: Array, layer := 1.0, obj := 0) -> Dictionary:
	var pt := M.part(S, layer)
	if obj > 0:
		pt["obj"] = obj
	return pt


## The approved fence, line for line; `gone`: posts and rails that are down.
func _fence(pt: Dictionary, r: Array, gate_f: float, hurt: bool, gate_open := false) -> void:
	var f: float = r[0]
	while f <= r[1] + 0.01:
		for rr in [r[2], r[3]]:
			if hurt and rr == r[3] and f > 187.0:
				continue
			L.bx(pt, T, f - 0.05, f + 0.05, rr - 0.05, rr + 0.05, 0.0, 2.2, L.rp(Color8(150, 152, 150)))
		f += 2.0
	for rr2 in [r[2], r[3]]:
		var f1: float = 186.0 if hurt and rr2 == r[3] else r[1]
		L.bx(pt, T, r[0], f1, rr2 - 0.03, rr2 + 0.03, 2.1, 2.2, L.rp(Color8(150, 152, 150)))
		M.dpoly(pt, T, [Vector3(r[0], rr2, 0.1), Vector3(f1, rr2, 0.1), Vector3(f1, rr2, 2.1), Vector3(r[0], rr2, 2.1)], Color(0.6, 0.62, 0.6, 0.25), Vector3(0, 1 if rr2 > r[2] else -1, 0))
	for ff in [r[0], r[1]]:
		L.bx(pt, T, ff - 0.05, ff + 0.05, r[2], r[3] if not (hurt and ff == r[1]) else r[3] - 2.4, 2.1, 2.2, L.rp(Color8(150, 152, 150)))
	if hurt:      # the south-east corner is pushed in: posts and rail lie bent
		for q in [[188.0, 18.5, 188.7, 18.9, 1.1], [190.0, 18.5, 190.5, 18.0, 0.8]]:
			rod(pt, Vector3(q[0], q[1], 0.0), Vector3(q[2], q[3], q[4]), 0.06, Color8(150, 152, 150))
		rod(pt, Vector3(186.0, 18.5, 2.15), Vector3(188.7, 18.9, 1.1), 0.05, Color8(150, 152, 150))
		rod(pt, Vector3(188.7, 18.9, 1.1), Vector3(190.5, 18.0, 0.8), 0.05, Color8(150, 152, 150))
	if gate_open:
		L.bx(pt, T, gate_f - 1.05, gate_f - 0.95, r[3], r[3] + 1.0, 0.0, 2.2, L.rp(YEL))
	else:
		L.bx(pt, T, gate_f - 1.0, gate_f + 1.0, r[3] - 0.08, r[3] + 0.08, 0.0, 2.2, L.rp(YEL))


func _lamp(mode: String, g: int) -> Color:
	var ok: Color = GREEN if g % 3 else Color8(230, 170, 60)
	match mode:
		"ok":
			return ok
		"trip":
			return RED
		"cool":
			return BLUE
		"dark":
			return DARK
		"work":
			return Color8(255, 236, 190) if g in [3, 4] else DARK
	var n := int(mode.right(1))
	if mode.begins_with("run"):
		return ok if g < n else BLUE
	return DARK if g < n else ok


## The whole station. a: see _pose. The first part is the approved substation of g13_floor_maglev.gd details(), same numbers, same order.
func _station(S: Array, a: Dictionary) -> void:
	_approved(S, a)
	_coolers(S, a)
	_cryo(S, a)
	_board(S, a)
	_isolators(S, a)
	if a.hurt:
		_scars(S)
	if int(a.work) >= 0:
		_crew(S, a)


func _approved(S: Array, a: Dictionary) -> void:
	var hurt: bool = a.hurt
	var work: bool = int(a.work) >= 0
	var pt := _new(S)
	var ps: Array = F.item("power substation")
	_fence(pt, ps, 181.0, hurt, work)
	for k in 3:
		var f0: float = 173.5 + k * 5.5
		var body := Color8(96, 104, 92)
		L.bx(pt, T, f0, f0 + 3.6, 13.0, 16.6, 0.0, 2.6, L.rp(body))
		for g in 5:
			L.bx(pt, T, f0 + 0.3 + g * 0.65, f0 + 0.5 + g * 0.65, 16.6, 16.9, 0.3, 2.3, L.rp(Color8(70, 76, 70)))
		for b in 3:
			if k == 2 and hurt and b >= (int(a.done) if work else 2):
				if not (work and b == int(a.done)):
					L.cylz(pt, T, f0 + 0.8 + b * 1.0, 14.8, 2.6, 2.8, 0.16, L.rp(SOOT), 8)      # snapped off
				continue
			L.cylz(pt, T, f0 + 0.8 + b * 1.0, 14.8, 2.6, 3.4, 0.14, L.rp(Color8(200, 190, 170)), 8)
		G._haz(pt, T, Vector3(f0, 16.61, 1.3), Vector3(f0 + 3.6, 16.61, 1.3), 8, Vector3(0, 1, 0))
	L.bx(pt, T, 173.0, 189.0, 17.2, 18.2, 0.0, 2.0, L.rp(Color8(110, 116, 120)))
	for g2 in 8:
		L.bx(pt, T, 173.6 + g2 * 1.95, 174.6 + g2 * 1.95, 18.21, 18.25, 1.2, 1.6, L.rp(_lamp(String(a.lamps), g2) if not (hurt and g2 >= 6) else DARK))
	L.bx(pt, T, 180.0, 181.0, 12.2, 12.8, 0.0, 6.5, L.rp(Color8(80, 84, 86)))


## Two fans in the lid of each transformer blow up through the radiator (Cooling_fans_in_transformer.jpg), and the oil expansion tank on its two legs.
func _coolers(S: Array, a: Dictionary) -> void:
	var pt := _new(S, 1.01, 2)
	for k in 3:
		var f0: float = 173.5 + k * 5.5
		for x in [0.95, 2.65]:
			var broken: bool = a.hurt and k == 2 and x > 2.0
			cz(pt, f0 + x, 15.85, 2.6, 2.85, 0.66, Color8(120, 126, 118), 12)
			var c := Vector3(f0 + x, 15.85, 2.86)
			_disc(pt, c, 0.54, FAN_D)
			if broken:
				M.dline(pt, T, c + Vector3(-0.4, 0.2, 0.01), c + Vector3(0.3, -0.3, 0.01), Color8(110, 104, 96), Vector3(0, 0, 1))
				continue
			for b in 3:
				var an: float = TAU * (b / 3.0 + int(a.fan) / 12.0 + x * 0.1)
				M.dline(pt, T, c, c + Vector3(cos(an) * 0.5, sin(an) * 0.5, 0.01), Color8(176, 184, 176), Vector3(0, 0, 1))
			M.dpx(pt, T, c + Vector3(0, 0, 0.02), Color8(214, 218, 208), Vector3(0, 0, 1))
		for x in [0.9, 2.7]:
			bx(pt, f0 + x - 0.06, f0 + x + 0.06, 13.3, 13.5, 2.6, 3.0, STEEL_D)
		L.cylf(pt, T, f0 + 0.5, f0 + 3.1, 0.34, 3.2, L.rp(Color8(122, 130, 118)), 10, {}, -1.0, 13.4)


func _disc(pt: Dictionary, c: Vector3, r: float, col: Color) -> void:
	var pts: Array = []
	for i in 12:
		pts.append(c + Vector3(cos(TAU * i / 12.0) * r, sin(TAU * i / 12.0) * r, 0.0))
	M.dpoly(pt, T, pts, col, Vector3(0, 0, 1))


## The cold end of the line: a nitrogen vessel with its vent stack, and the sealing end where the cable leaves its vacuum jacket and goes up the riser.
func _cryo(S: Array, a: Dictionary) -> void:
	var pt := _new(S, 1.02, 3)
	for q in [Vector2(177.6, 13.5), Vector2(178.5, 13.5), Vector2(178.05, 14.4)]:
		bx(pt, q.x - 0.07, q.x + 0.07, q.y - 0.07, q.y + 0.07, 0.0, 0.5, STEEL_D)
	cz(pt, 178.05, 13.9, 0.5, 4.1, 0.72, CRYO, 14)
	cz(pt, 178.05, 13.9, 4.1, 4.5, 0.72, CRYO, 14, 0.25)
	for z in [1.5, 3.0]:
		cz(pt, 178.05, 13.9, z, z + 0.12, 0.76, STEEL_D, 14)
	if a.cold:      # frost under the neck
		cz(pt, 178.05, 13.9, 3.5, 3.95, 0.74, Color8(226, 236, 240), 14)
	bx(pt, 177.9, 178.2, 14.62, 14.7, 2.1, 2.6, Color8(236, 238, 228))      # gauge
	rod(pt, Vector3(178.05, 13.9, 4.5), Vector3(178.05, 13.9, 6.3), 0.11, STEEL)
	rod(pt, Vector3(177.7, 13.9, 6.3), Vector3(178.4, 13.9, 6.3), 0.14, STEEL)
	# transfer line from the vessel to the sealing end, then the cable in its jacket up to the riser
	var pipe: Color = Color8(214, 226, 230) if a.cold else Color8(150, 158, 156)
	rod(pt, Vector3(178.5, 13.6, 4.2), Vector3(180.0, 12.9, 5.9), 0.1, pipe)
	cz(pt, 183.55, 13.9, 0.0, 2.7, 0.5, CRYO, 12)
	cz(pt, 183.55, 13.9, 2.7, 2.85, 0.58, STEEL_D, 12)
	for i in 4:
		cz(pt, 183.55, 13.9, 2.85 + i * 0.36, 3.05 + i * 0.36, 0.34, PORC, 10, 0.2)
		cz(pt, 183.55, 13.9, 3.05 + i * 0.36, 3.21 + i * 0.36, 0.2, PORC, 8)
	cz(pt, 183.55, 13.9, 4.29, 4.5, 0.16, COPPER_L, 8)
	rod(pt, Vector3(183.1, 13.8, 2.3), Vector3(181.0, 12.9, 3.0), 0.17, pipe, 6)


## The flow board on the riser's front: amber arrows climb while power leaves, blue ones come down while it arrives, a blue ladder fills while the line cools.
func _board(S: Array, a: Dictionary) -> void:
	var pt := _new(S, 1.03, 4)
	bx(pt, 179.35, 181.65, 12.85, 13.0, 3.3, 6.5, Color8(46, 50, 52))
	bx(pt, 179.3, 181.7, 12.84, 13.02, 6.5, 6.62, STEEL)
	var mode := String(a.board)
	for i in 4:
		var z := 3.55 + i * 0.72
		var col := Color8(66, 72, 74)
		if mode == "out" and not (a.hurt and i == 0):
			col = AMBER if i == int(a.chase) % 4 else (Color8(200, 136, 46) if i == posmod(int(a.chase) - 1, 4) else Color8(140, 96, 42))
		elif mode == "in" and not (a.hurt and i == 0):
			col = CYAN if 3 - i == int(a.chase) % 4 else (Color8(62, 154, 186) if 3 - i == posmod(int(a.chase) - 1, 4) else Color8(50, 104, 124))
		elif mode == "cool" and i <= int(a.chase) % 4:
			col = BLUE
		var up := 1.0 if mode != "in" else -1.0
		var m := Vector3(180.5, 13.01, z + 0.3)
		if mode == "cool" or mode == "":
			M.dpoly(pt, T, [m + Vector3(-0.8, 0, -0.14), m + Vector3(0.8, 0, -0.14), m + Vector3(0.8, 0, 0.14), m + Vector3(-0.8, 0, 0.14)], col, Vector3(0, 1, 0))
			continue
		for s in [-1.0, 1.0]:
			M.dpoly(pt, T, [m + Vector3(0, 0, 0.3 * up), m + Vector3(s * 0.85, 0, -0.12 * up), m + Vector3(s * 0.85, 0, -0.34 * up), m + Vector3(0, 0, 0.02 * up)], col, Vector3(0, 1, 0))
	cz(pt, 180.5, 12.5, 6.5, 6.7, 0.22, STEEL_D, 8)
	var on := int(a.beacon)
	cz(pt, 180.5, 12.5, 6.7, 7.15, 0.26, RED if on == 1 else (Color8(150, 40, 34) if on == 0 else Color8(92, 48, 44)), 8)


## Two three-pole isolators on the switchgear roof: brown post insulators, a blade a pole that swings up out of its jaw, a drive shaft across the poles, and an
## earthing blade that comes up from the frame when the gear is made safe. Between them the copper busbars on their posts.
const POLES := [17.3, 17.7, 18.1]
func _isolators(S: Array, a: Dictionary) -> void:
	var pt := _new(S, 1.05, 5)
	var an := deg_to_rad(78.0) * float(a.open)
	for e in [[174.0, 1.0], [188.0, -1.0]]:
		var h: float = e[0]
		var d: float = e[1]
		var j := h + d * 2.5
		bx(pt, minf(h, j) - 0.25, maxf(h, j) + 0.25, 17.22, 18.18, 2.0, 2.12, STEEL_D)
		rod(pt, Vector3(h, 17.15, 2.62), Vector3(h, 18.25, 2.62), 0.07, STEEL)      # drive shaft
		var dead: bool = a.hurt and d < 0.0
		for i in 3:
			var r: float = POLES[i]
			for x in [h, j]:
				cz(pt, x, r, 2.12, 2.72, 0.13, PORC, 6)
				cz(pt, x, r, 2.72, 2.86, 0.1, COPPER, 6)
			bx(pt, j - 0.12, j + 0.12, r - 0.1, r + 0.1, 2.86, 3.06, COPPER_L)      # jaw
			var o := an
			if dead and i == 2:
				o = maxf(an, 0.5)      # one pole hangs and does not close
			var tip := Vector3(h + d * cos(o) * 2.5, r, 2.95 + sin(o) * 2.5)
			L.beam(pt, T, Vector3(h, r, 2.95), tip, 0.14, 0.16, L.rp(COPPER))
			L.beam(pt, T, tip.lerp(Vector3(h, r, 2.95), 0.12), tip, 0.16, 0.2, L.rp(COPPER_L))
			var ea := deg_to_rad(90.0) * float(a.earth)
			var foot := Vector3(j - d * 0.55, r, 2.2)
			rod(pt, foot, foot + Vector3(-d * cos(ea) * 0.8 + d * sin(ea) * 0.4, 0, sin(ea) * 0.75), 0.08, Color8(196, 206, 60) if i != 1 else Color8(70, 160, 80))
	for r in POLES:
		L.beam(pt, T, Vector3(176.5, r, 2.95), Vector3(185.5, r, 2.95), 0.1, 0.14, L.rp(COPPER))
		for f in [178.6, 181.0, 183.4]:
			cz(pt, f, r, 2.0, 2.86, 0.11, PORC, 6)


## What a hit leaves while the station still works: a burnt panel, oil under the third transformer, scorched paint.
func _scars(S: Array) -> void:
	var g := M.part(S, -0.5)
	M.dpoly(g, T, _blob(188.9, 16.6, 1.5, 7), Color8(26, 26, 28), Vector3(0, 0, 1))
	M.dpoly(g, T, _blob(188.7, 16.4, 0.8, 3), Color8(48, 50, 56), Vector3(0, 0, 1))
	var pt := _new(S, 1.06)
	M.dpoly(pt, T, [Vector3(185.2, 18.26, 0.2), Vector3(188.6, 18.26, 0.1), Vector3(188.9, 18.26, 1.7), Vector3(187.0, 18.26, 2.0), Vector3(185.0, 18.26, 1.5)], SOOT, Vector3(0, 1, 0))
	M.dpoly(pt, T, [Vector3(186.0, 18.27, 0.6), Vector3(187.6, 18.27, 0.5), Vector3(187.8, 18.27, 1.4), Vector3(186.2, 18.27, 1.3)], Color8(74, 62, 52), Vector3(0, 1, 0))
	M.dpoly(pt, T, [Vector3(188.11, 14.0, 2.5), Vector3(188.11, 16.4, 2.6), Vector3(188.11, 16.2, 0.4), Vector3(188.11, 15.0, 0.9)], SOOT, Vector3(1, 0, 0))
	M.dpoly(pt, T, [Vector3(186.6, 14.0, 2.61), Vector3(188.0, 13.7, 2.61), Vector3(188.0, 15.3, 2.61), Vector3(186.9, 15.4, 2.61)], Color8(56, 54, 48), Vector3(0, 0, 1))
	for i in 3:
		M.dline(pt, T, Vector3(188.12, 15.5 + i * 0.3, 1.9 - i * 0.2), Vector3(188.12, 15.5 + i * 0.3, 0.1), Color8(20, 20, 22), Vector3(1, 0, 0))


func _blob(f: float, r: float, s: float, sd: int) -> Array:
	var pts: Array = []
	for i in 12:
		var q := s * (0.75 + 0.45 * P.hn(i, sd, 5))
		pts.append(Vector3(f + cos(TAU * i / 12.0) * q, r + sin(TAU * i / 12.0) * q, 0.02))
	return pts


## Repair: a yellow portable gantry over the third transformer sets the new bushings one by one, one of the crew guides it on the lid, one works at the open panel.
func _crew(S: Array, a: Dictionary) -> void:
	var pt := _new(S, 1.2, 7)
	var f := 184.5 + 0.8 + mini(2, int(a.done)) * 1.0
	for r in [12.6, 17.0]:
		for x in [184.0, 188.7]:
			rod(pt, Vector3(x, r, 0.0), Vector3(x, r, 6.4), 0.11, YEL)
	for r in [12.6, 17.0]:
		L.beam(pt, T, Vector3(183.9, r, 6.4), Vector3(188.8, r, 6.4), 0.16, 0.2, L.rp(YEL))
	L.beam(pt, T, Vector3(f, 12.5, 6.62), Vector3(f, 17.1, 6.62), 0.24, 0.28, L.rp(YEL))
	bx(pt, f - 0.25, f + 0.25, 14.5, 15.1, 6.1, 6.5, STEEL_D)
	var z := 2.6 + float(a.hook)
	M.dline(pt, T, Vector3(f, 14.8, 6.1), Vector3(f, 14.8, z + 1.05), DARK)
	cz(pt, f, 14.8, z + 0.95, z + 1.1, 0.16, YEL, 6)
	cz(pt, f, 14.8, z, z + 0.95, 0.17, PORC, 8, 0.11)
	var w := int(a.work)
	K.fig(S, K.WORKER, 187.9 / 4.0, 15.6 / 4.0, 4, "act_%d" % w if float(a.hook) < 0.05 else "idle", 2.6)
	K.fig(S, K.WORKER, 181.2 / 4.0, 19.1 / 4.0, 5, "act_%d" % (1 - w), 0.0)
	bx(pt, 182.3, 183.3, 18.8, 19.4, 0.0, 0.7, Color8(176, 52, 40))      # tool chest
	bx(pt, 182.3, 183.3, 18.8, 19.4, 0.7, 0.78, STEEL)
	M.dpoly(pt, T, [Vector3(180.3, 18.22, 0.2), Vector3(181.8, 18.22, 0.2), Vector3(181.8, 18.22, 1.85), Vector3(180.3, 18.22, 1.85)], DARK, Vector3(0, 1, 0))
	for i in 3:
		M.dline(pt, T, Vector3(180.6 + i * 0.4, 18.23, 0.4), Vector3(180.6 + i * 0.4, 18.23, 1.6), COPPER, Vector3(0, 1, 0))


## Wrecked: the middle transformer has burst and leans, the bars and one isolator are down, the vessel lies across the fence, everything burnt and dark.
## crew: -1 nobody, 0 or 1 a pose of the two who cut the wreck up.
func _wreck(S: Array, crew: int) -> void:
	var g := M.part(S, -0.6)
	for q in [[181.0, 15.4, 5.0, 2], [176.0, 16.0, 4.2, 5], [187.0, 15.6, 4.0, 9], [184.0, 17.6, 2.8, 4]]:
		M.dpoly(g, T, _blob(q[0], q[1], q[2] * 0.8, q[3]), Color(0.07, 0.065, 0.06, 0.62), Vector3(0, 0, 1))
	M.dpoly(g, T, _blob(183.6, 18.9, 1.25, 11), Color8(20, 20, 22), Vector3(0, 0, 1))
	M.dpoly(g, T, _blob(183.4, 18.8, 0.6, 12), Color8(46, 48, 56), Vector3(0, 0, 1))
	var pt := _new(S)
	var fc := Color8(112, 108, 102)
	for x in [172.0, 174.0, 176.0, 178.0, 188.0, 190.0]:
		for r in [12.0, 18.5]:
			var lean := 0.5 * P.hn(int(x), int(r), 3)
			rod(pt, Vector3(x, r, 0.0), Vector3(x + lean, r + lean * 0.7, 2.1 - lean), 0.06, fc)
	rod(pt, Vector3(172.0, 18.5, 2.1), Vector3(176.4, 18.7, 1.9), 0.05, fc)
	rod(pt, Vector3(176.4, 18.7, 1.9), Vector3(179.6, 19.3, 0.05), 0.05, fc)
	rod(pt, Vector3(172.0, 12.0, 2.1), Vector3(178.3, 12.1, 1.8), 0.05, fc)
	rod(pt, Vector3(188.2, 12.1, 1.9), Vector3(190.2, 18.7, 1.7), 0.05, fc)
	L.bx(pt, M.sub(T, Vector3(180.4, 19.5, 0.0), 0.15), -1.0, 1.0, -0.6, 0.6, 0.0, 0.1, L.rp(Color8(150, 122, 44)))      # the gate, flat on the floor
	# transformers: burnt shell, burst and leaning, burnt shell without its lid
	for k in [0, 2]:
		var f0: float = 173.5 + k * 5.5
		var up := 2.6 if k == 0 else 2.2
		bx(pt, f0, f0 + 3.6, 13.0, 16.6, 0.0, up, CHAR)
		if k == 0:
			M.dpoly(pt, T, [Vector3(f0 + 3.61, 13.6, 0.3), Vector3(f0 + 3.61, 16.0, 0.2), Vector3(f0 + 3.61, 15.6, up - 0.5), Vector3(f0 + 3.61, 14.2, up - 0.2)], Color8(92, 60, 42), Vector3(1, 0, 0))
		if k == 2:      # open: core and windings stand in the tank
			M.dpoly(pt, T, [Vector3(f0 + 0.25, 13.25, up + 0.01), Vector3(f0 + 3.35, 13.25, up + 0.01), Vector3(f0 + 3.35, 16.35, up + 0.01), Vector3(f0 + 0.25, 16.35, up + 0.01)], Color8(16, 15, 15), Vector3(0, 0, 1))
			for i in 3:
				cz(pt, f0 + 0.8 + i * 1.0, 14.8, up, up + 0.75 - i * 0.2, 0.42, Color8(122, 72, 46), 10)
			var lid := [Vector3(190.6, 13.4, 0.04), Vector3(190.4, 16.7, 0.04), Vector3(188.3, 16.5, 2.5), Vector3(188.5, 13.2, 2.5)]      # its lid, blown off, leans on the tank's end
			M.dpoly(pt, T, lid, Color8(94, 90, 82), Vector3(0.76, 0, 0.65))
			for i in 4:
				M.dline(pt, T, lid[i], lid[(i + 1) % 4], Color8(134, 128, 116), Vector3(0.76, 0, 0.65))
		else:
			for i in 3:
				cz(pt, f0 + 0.8 + i * 1.0, 14.8, up, up + 0.2 + 0.25 * (i % 2), 0.15, Color8(96, 90, 82), 6)
	var Tb := M.sub(T, Vector3(180.8, 15.0, -0.25), 0.12, 0.16, 0.2)
	L.bx(pt, Tb, -1.8, 1.8, -1.8, 1.8, 0.0, 2.5, L.rp(Color8(52, 50, 46)))
	M.dpoly(pt, Tb, [Vector3(-1.2, -0.9, 2.51), Vector3(0.2, -1.3, 2.51), Vector3(1.4, -0.4, 2.51), Vector3(0.9, 1.2, 2.51), Vector3(-0.7, 1.0, 2.51)], Color8(12, 11, 11), Vector3(0, 0, 1))
	for i in 6:      # the torn edge of the tank stands up
		var an := TAU * i / 6.0
		L.rod(pt, Tb, Vector3(cos(an) * 1.1, sin(an) * 1.0, 2.5), Vector3(cos(an) * 1.6, sin(an) * 1.45, 3.1 + 0.3 * (i % 2)), 0.12, L.rp(Color8(96, 80, 66)), 4)
	# switchgear: the middle panels blown out, the ends burnt
	for q in [[173.0, 177.0, 2.0], [177.0, 179.0, 1.5], [183.0, 185.0, 1.1], [185.0, 189.0, 1.9]]:
		bx(pt, q[0], q[1], 17.2, 18.2, 0.0, q[2], Color8(72, 74, 74))
	bx(pt, 179.0, 183.0, 17.3, 18.1, 0.0, 0.35, CHAR)
	for q in [[174.4, 176.6, 1.8], [177.2, 178.8, 1.3], [185.6, 187.6, 1.6]]:
		M.dpoly(pt, T, [Vector3(q[0], 18.21, 0.2), Vector3(q[1], 18.21, 0.15), Vector3(q[1] - 0.2, 18.21, q[2]), Vector3(q[0] + 0.3, 18.21, q[2] - 0.2)], SOOT, Vector3(0, 1, 0))
	for i in 3:      # bars fallen from the roof on to the floor
		L.beam(pt, T, Vector3(176.4 + i * 0.5, POLES[i], 2.1), Vector3(180.2 + i * 1.5, 19.6 - i * 0.35, 0.08), 0.12, 0.14, L.rp(Color8(150, 92, 58)))
	for i in 3:
		cz(pt, 174.0, POLES[i], 2.0, 2.65, 0.13, Color8(84, 54, 42), 6)
		L.beam(pt, T, Vector3(174.0, POLES[i], 2.7), Vector3(175.5 + 0.2 * i, POLES[i] + 0.5, 4.3 - 0.8 * i), 0.13, 0.15, L.rp(Color8(140, 88, 56)))
	bx(pt, 180.0, 181.0, 12.2, 12.8, 0.0, 6.5, Color8(56, 58, 58))      # riser, its board hanging by a corner
	var Tg := M.sub(T, Vector3(180.9, 13.1, 5.0), 0.0, -0.5)
	L.bx(pt, Tg, -1.1, 1.1, 0.0, 0.14, -1.3, 1.3, L.rp(Color8(34, 36, 38)))
	# the vessel has fallen over the back rail, its end torn open; the sealing end is a stump
	var Tv := M.sub(T, Vector3(177.2, 12.6, 0.75), -0.35)
	L.cylf(pt, Tv, -2.2, 1.7, 0.72, 0.0, L.rp(Color8(118, 122, 120)), 14)
	L.cylf(pt, Tv, 1.7, 1.72, 0.6, 0.0, L.rp(SOOT), 14)
	cz(pt, 183.9, 13.6, 0.0, 1.5, 0.5, Color8(92, 94, 92), 12)
	cz(pt, 183.9, 13.6, 1.5, 1.8, 0.36, SOOT, 8, 0.2)
	for i in 26:      # pieces
		var f := 171.5 + 19.5 * P.hn(i, 1, 21)
		var r := 18.8 + 1.4 * P.hn(i, 2, 21) if i % 3 else 11.0 + 1.2 * P.hn(i, 3, 21)
		var s := 0.1 + 0.18 * P.hn(i, 4, 21)
		bx(pt, f - s, f + s, r - s, r + s, 0.0, s * 1.2, [CHAR, Color8(96, 104, 92), PORC, Color8(120, 122, 118)][i % 4])
	if crew >= 0:
		K.fig(S, K.WORKER, 176.4 / 4.0, 19.3 / 4.0, 5, "act_%d" % crew, 0.0)
		K.fig(S, K.WORKER, 186.9 / 4.0, 19.7 / 4.0, 6, "act_%d" % (1 - crew), 0.0)
		var c := _new(S, 1.2, 7)
		bx(c, 174.2, 175.4, 19.6, 20.2, 0.0, 0.5, Color8(176, 52, 40))
		for x in [174.5, 175.0]:
			cz(c, x, 19.9, 0.5, 1.7, 0.16, Color8(70, 120, 90) if x < 174.8 else Color8(180, 150, 60), 8)      # cutting gas


# ================================================================== vapour, light, sparks (2D, see-through)
func _blank() -> Image:
	return Image.create(K.CW, K.CH, false, Image.FORMAT_RGBA8)


## A hard-edged round puff in two tones; the stronger pixel wins, so a cloud stays even.
func _puff(im: Image, c: Vector2, r: float, col: Color, a: float) -> void:
	for y in range(maxi(0, int(c.y - r)), mini(im.get_height(), int(c.y + r) + 2)):
		for x in range(maxi(0, int(c.x - r)), mini(im.get_width(), int(c.x + r) + 2)):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d > r:
				continue
			var lit := Vector2(x + 0.5, y + 0.5).distance_to(c + Vector2(-r * 0.3, -r * 0.35)) < r * 0.72
			var aa := snappedf(a * (1.0 if d < r * 0.75 else 0.6), 0.1)
			if aa > im.get_pixel(x, y).a:
				im.set_pixel(x, y, Color(col.r, col.g, col.b, aa) if lit else Color(col.r * 0.8, col.g * 0.84, col.b * 0.88, aa))


func _dot(im: Image, p: Vector2, col: Color) -> void:
	var q := Vector2i(p.floor())
	if q.x >= 0 and q.y >= 0 and q.x < im.get_width() and q.y < im.get_height():
		im.set_pixelv(q, col)


## A cloud out of one mouth: n puffs, each lives `life` frames; only those born at or after `since` are there. k may run past the loop.
func _cloud(im: Image, from: Vector2, k: int, life: int, n: int, rise: float, drift: float, r0: float, r1: float, a: float, col := VAP, since := -100000) -> void:
	for i in n:
		var age := posmod(k - int(round(i * life / float(n))), life)
		if k - age < since:
			continue
		var t := age / float(life)
		var c := from + Vector2(drift * t + 3.0 * sin(i * 2.4) * t, -rise * pow(t, 0.8))
		_puff(im, c, lerpf(r0, r1, sqrt(t)), col, a * pow(1.0 - t, 0.8))


func _glow(im: Image, p: Vector2, r: float, col: Color, a: float) -> void:
	for y in range(int(p.y - r), int(p.y + r) + 1):
		for x in range(int(p.x - r * 1.4), int(p.x + r * 1.4) + 1):
			var d := Vector2((x + 0.5 - p.x) / 1.4, y + 0.5 - p.y).length() / r
			if d < 1.0 and x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height() and im.get_pixel(x, y).a < 0.05:
				im.set_pixel(x, y, Color(col.r, col.g, col.b, snappedf(a * (1.0 - d), 0.06)))


func _sparks(im: Image, p: Vector2, k: int, n: int, reach: float, sd: int) -> void:
	for i in n:
		var an := -PI * (0.1 + 0.8 * P.hn(i, k, sd))
		var q := reach * (0.3 + 0.7 * P.hn(i, k + 7, sd))
		var e := p + Vector2(cos(an), sin(an)) * q
		_dot(im, e, Color8(255, 236, 170))
		_dot(im, e.lerp(p, 0.3), Color8(255, 178, 74))
	_dot(im, p, Color8(255, 255, 240))
	_dot(im, p + Vector2(1, 0), Color8(255, 255, 240))


func _weld(k: int, f: float, r: float, z: float) -> Image:
	var im := _blank()
	if k % 24 < 15 and k % 5 != 4:
		var p := _px(f, r, z)
		_sparks(im, p, k, 5, 9.0, 31)
		_glow(im, p, 9.0, Color8(190, 220, 255), 0.5)
	return im


const STACK := Vector3(178.05, 13.9, 6.4)
func _loop_fx(st: String, k: int, hurt: bool, live: bool) -> Image:
	var im := _blank()
	if st == "tripped":
		_trip_fx(im, k, -100000)
	elif st == "cooling":
		_cloud(im, _px(STACK.x, STACK.y, STACK.z), k, 24, 6, 20.0, 9.0, 1.5, 4.5, 0.5)
		_cloud(im, _px(183.3, 14.2, 2.8), k + 5, 24, 4, 7.0, -5.0, 1.5, 3.2, 0.4)
	if hurt and live:
		if k in [3, 4, 5, 15, 16]:
			_sparks(im, _px(186.9, 18.3, 1.1), k, 5, 8.0, 17)
			_glow(im, _px(186.9, 18.3, 1.1), 7.0, Color8(255, 200, 120), 0.4)
	if hurt and st != "off":
		_cloud(im, _px(187.3, 14.8, 2.7), k, 24, 5, 26.0, 7.0, 1.5, 4.5, 0.7, Color8(34, 32, 32))
	return im


## Tripped: the relief valve on the stack stands open and cold vapour rolls out, some of it sinks over the lids; the red lamp turns.
func _trip_fx(im: Image, k: int, since: int) -> void:
	_cloud(im, _px(STACK.x, STACK.y, STACK.z), k, 24, 16, 44.0, 30.0, 2.5, 10.0, 0.85, VAP, since)
	_cloud(im, _px(183.3, 14.2, 2.8), k + 3, 24, 7, -9.0, -16.0, 2.0, 5.0, 0.6, VAP, since + 3)
	if posmod(k, 12) < 6 and k >= since - 4:
		_glow(im, _px(180.5, 12.5, 6.95), 13.0, Color8(255, 70, 50), 0.55)


func _smoke(k: int) -> Image:
	var im := _blank()
	_cloud(im, _px(180.6, 14.8, 2.6), k, 24, 12, 58.0, 16.0, 3.0, 9.0, 0.85, Color8(30, 28, 28))
	return im


func _clip_fx(c: String, k: int, a: Dictionary) -> Image:
	var im := _blank()
	match c:
		"trip":
			if k >= 3 and k <= 7:      # the arc is drawn out between jaw and blade tip and breaks
				for e in [[174.0, 1.0], [188.0, -1.0]]:
					var an := deg_to_rad(78.0) * float(a.open)
					for i in 3:
						var from := _px(e[0] + e[1] * 2.5, POLES[i], 3.05)
						var to := _px(e[0] + e[1] * cos(an) * 2.5, POLES[i], 2.95 + sin(an) * 2.5)
						if k == 7 and i != 1:
							continue
						_arc(im, from, to, k * 3 + i)
					_glow(im, _px(e[0] + e[1] * 2.3, 17.7, 3.4), 17.0 - absf(k - 5) * 3.0, Color8(190, 220, 255), 0.7)
			if k >= 8:
				_trip_fx(im, k - 12, -4)
			if k >= 6 and k < 14:
				for e in [176.5, 185.5]:
					_cloud(im, _px(e, 17.7, 3.2), k, 8, 3, 9.0, 3.0, 1.5, 3.5, 0.4 * (1.0 - (k - 6) / 8.0), Color8(120, 118, 116))
		"reset":
			if k < 24:
				_cloud(im, _px(STACK.x, STACK.y, STACK.z), k, 24, 6, 20.0, 9.0, 1.5, 4.5, 0.5 * (1.0 - k / 24.0))
				_cloud(im, _px(183.3, 14.2, 2.8), k + 5, 24, 4, 7.0, -5.0, 1.5, 3.2, 0.4 * (1.0 - k / 24.0))
			if k in [14, 15]:
				for e in [176.5, 185.5]:
					_glow(im, _px(e, 17.7, 3.0), 7.0, Color8(255, 226, 170), 0.6)
					_dot(im, _px(e, 17.7, 3.05), Color8(255, 255, 240))
	return im


func _arc(im: Image, a: Vector2, b: Vector2, sd: int) -> void:
	var n := maxi(3, int(a.distance_to(b) / 3.0))
	var p := a
	for i in range(1, n + 1):
		var q := a.lerp(b, i / float(n))
		if i < n:
			q += Vector2(P.hn(i, sd, 3) - 0.5, P.hn(i, sd, 4) - 0.5) * 6.0
		var m := int(ceil(p.distance_to(q)))
		for j in m + 1:
			var c := p.lerp(q, j / float(maxi(1, m)))
			_dot(im, c, Color8(244, 250, 255))
			_dot(im, c + Vector2(1, 0), Color(0.55, 0.74, 1.0, 0.8))
		p = q


# ================================================================== the power line of a link
## The covered cable trough of the approved throat (g13_floor_maglev_throat.gd, item 4), beside the guideway trough. A module is 4 m of link: a slice 32 px wide; the
## next one stands 32 px to the right and 16 down, and no seam shows. "box" is a module with a junction box (one every 24 m). A cut and a repair replace four modules.
## Pictures hang on the module's west end, on the middle of the cable trough; the trough's middle is LINE_R from the middle of the guideway, on its north side.
const LINE_R := -3.0
const COVER := Color8(118, 120, 116)
func _line() -> void:
	_man["line"] = {}
	_man["line_r"] = LINE_R
	_man["line_step"] = [MOD, MOD / 2]
	_man["line_box_every"] = 6
	_canvas(LINE_SIZE, Vector2(LINE_AT))
	var sets := {"whole": 1, "dead": 1, "carry": 12, "cooling": 24}
	for st in sets:
		for box in [false, true]:
			var bodies: Array = []
			for k in int(sets[st]):
				var im := _blank()
				im = _shot(func(S): _line_run(S, st, k, box), im)
				if st == "cooling" and box:
					_cloud(im, _px(1.6, 0.0, 1.4), k, 24, 4, 9.0, 3.0, 1.2, 3.0, 0.5)
				bodies.append(im)
			_line_store(st + ("_box" if box else ""), bodies, 1)
	for st in ["cut", "repair"]:
		var bodies: Array = []
		for k in 24:
			var kk: int = 0 if st == "cut" else int(k / 4) % 2
			var im := _blank()
			im = _shot(func(S): (_line_cut(S) if st == "cut" else _line_repair(S, kk)), im)
			if st == "cut":
				_cloud(im, _px(5.6, 0.0, 0.5), k, 24, 6, 15.0, -5.0, 1.5, 4.5, 0.6)
				_cloud(im, _px(10.3, 0.1, 0.5), k + 9, 24, 6, 13.0, 7.0, 1.5, 4.0, 0.6)
			elif k % 24 in [2, 3, 4, 6, 7, 8, 9, 13, 14, 15]:
				_sparks(im, _px(8.6, 0.2, 0.75), k, 4, 7.0, 43)
			bodies.append(im)
		_line_store(st, bodies, 4)


## For the review sheets only: bare hall floor with the guideway trough the line runs beside, so that size and place can be judged.
func _line_floor() -> void:
	var spec: Dictionary = F.spec()
	K.set_canvas(spec)
	_canvas(Vector2i(500, 330), Vector2(20, 80) - Vector2((60.0 - 14.0) * 8.0, (60.0 + 14.0) * 4.0))
	var hall := func(S): G.guideway(S, M.sub(T, Vector3(0.0, 14.0 - LINE_R, 0.0)), 40.0, 130.0, {})
	K.build({"tubes": [], "paint": [], "hall": hall}, 0.0, SEED).img.save_png(_frames.path_join("line_floor.png"))


func _line_store(key: String, bodies: Array, mods: int) -> void:
	var cut := Rect2i(LINE_AT.x, 0, MOD * mods, LINE_SIZE.y)
	var top := LINE_SIZE.y
	var low := 0
	for im in bodies:
		var u: Rect2i = (im as Image).get_region(cut).get_used_rect()
		top = mini(top, u.position.y)
		low = maxi(low, u.end.y)
	var e := _pack(bodies, "line/%s.png" % key, LINE_AT, Rect2i(cut.position.x, top, cut.size.x, low - top))
	e["modules"] = mods
	e["loop"] = bodies.size() > 1
	_man.line[key] = e
	print("GRID line/%s %s frames=%d" % [key, e.size, bodies.size()])


func _trough(pt: Dictionary, f0: float, f1: float) -> void:
	bx(pt, f0, f1, -0.5, 0.5, 0.0, 0.35, COVER)
	var f := f0
	while f < f1 - 0.01:      # one cover a metre
		M.dline(pt, T, Vector3(f, -0.5, 0.36), Vector3(f, 0.5, 0.36), Color8(84, 88, 84), Vector3(0, 0, 1))
		f += 1.0


func _marks(pt: Dictionary, f0: float, f1: float, st: String, k: int) -> void:
	var f := f0 + 0.5
	while f < f1:
		var i := posmod(int(floor(f)), 4)
		var col := Color8(56, 60, 58)
		if st == "carry":
			col = AMBER if i == (k / 3) % 4 else (Color8(206, 138, 50) if i == posmod(k / 3 - 1, 4) else Color8(124, 88, 44))
		elif st == "cooling":
			col = Color8(80, 130, 200)
		M.dline(pt, T, Vector3(f - 0.3, 0.51, 0.24), Vector3(f + 0.3, 0.51, 0.24), col, Vector3(0, 1, 0))
		if st == "carry" and i == (k / 3) % 4:
			for q in [0.42, 0.3]:
				M.dline(pt, T, Vector3(f - 0.3, q, 0.36), Vector3(f + 0.3, q, 0.36), Color8(255, 206, 120), Vector3(0, 0, 1))
		f += 1.0


func _box(pt: Dictionary, f: float, st: String) -> void:
	bx(pt, f - 0.5, f + 0.5, -0.6, 0.6, 0.35, 1.3, Color8(90, 96, 100))
	var col: Color = {"whole": GREEN, "carry": AMBER, "cooling": BLUE}.get(st, DARK)
	M.dpoly(pt, T, [Vector3(f - 0.28, 0.61, 0.8), Vector3(f + 0.28, 0.61, 0.8), Vector3(f + 0.28, 0.61, 1.12), Vector3(f - 0.28, 0.61, 1.12)], col, Vector3(0, 1, 0))


func _line_run(S: Array, st: String, k: int, box: bool) -> void:
	var pt := _new(S)
	_trough(pt, -8.0, 16.0)
	_marks(pt, -8.0, 16.0, st, k)
	if st == "cooling":      # hoar frost on the covers
		for i in 60:
			var f := -8.0 + 24.0 * P.hn(i, 1, 9)
			M.dpx(pt, T, Vector3(f, -0.45 + 0.9 * P.hn(i, 2, 9), 0.36), Color8(204, 220, 226), Vector3(0, 0, 1))
	if box:
		_box(pt, 1.7, st)


## The cable in its open trough from f0 to f1: corrugated vacuum jacket on steel saddles.
func _cable(pt: Dictionary, f0: float, f1: float) -> void:
	L.cylf(pt, T, f0, f1, 0.2, 0.3, L.rp(CRYO), 8)
	var f := f0 + 0.15
	while f < f1:
		M.dline(pt, T, Vector3(f, -0.12, 0.47), Vector3(f, 0.17, 0.4), Color8(112, 122, 122), Vector3.ZERO)
		f += 0.35


## A torn end at f, the layers stepped back like a cut sample (Nexans AmpaCity): jacket, copper, paper, superconductor, inner nitrogen tube.
func _torn(pt: Dictionary, f: float, d: float, sag: float) -> void:
	var p := Vector3(f, 0.0, 0.32)
	for q in [[0.17, 0.35, COPPER], [0.13, 0.7, Color8(214, 186, 132)], [0.1, 1.0, Color8(84, 88, 92)], [0.06, 1.3, Color8(226, 232, 230)]]:
		rod(pt, p, p + Vector3(d * float(q[1]), 0.1 * float(q[1]), sag * float(q[1])), q[0], q[2], 6)


func _open_trough(pt: Dictionary, f0: float, f1: float) -> void:
	bx(pt, f0, f1, -0.5, 0.5, 0.0, 0.05, Color8(58, 60, 58))
	for r in [-0.5, 0.38]:
		bx(pt, f0, f1, r, r + 0.12, 0.05, 0.35, COVER)


func _lid(pt: Dictionary, f: float, r: float, z: float, yaw: float, roll := 0.0) -> void:
	L.bx(pt, M.sub(T, Vector3(f, r, z), yaw, 0.0, roll), -0.48, 0.48, -0.5, 0.5, 0.0, 0.09, L.rp(COVER))


func _line_cut(S: Array) -> void:
	var g := M.part(S, -0.6)
	for q in [[7.0, -0.7, 1.35, 3], [9.0, -0.8, 1.35, 6]]:      # scorch; the guideway beside it (from r 1.1 on) stays free
		M.dpoly(g, T, _blob(q[0], q[1], q[2], q[3]), Color(0.07, 0.065, 0.06, 0.6), Vector3(0, 0, 1))
	var pt := _new(S)
	_trough(pt, -8.0, 4.4)
	_trough(pt, 11.6, 24.0)
	_marks(pt, -8.0, 4.4, "dead", 0)
	_marks(pt, 11.6, 24.0, "dead", 0)
	_open_trough(pt, 4.4, 6.9)
	_open_trough(pt, 9.4, 11.6)
	_cable(pt, 4.4, 5.6)
	_cable(pt, 10.3, 11.6)
	_torn(pt, 5.6, 1.0, 0.35)
	_torn(pt, 10.3, -1.0, 0.1)
	_lid(pt, 5.4, -1.6, 0.0, 0.5)
	_lid(pt, 7.4, -1.9, 0.0, -0.4)
	_lid(pt, 8.3, 0.35, 0.1, 1.1, 0.3)
	_lid(pt, 10.4, -1.35, 0.1, 0.2, -0.4)
	for i in 16:
		var s := 0.06 + 0.14 * P.hn(i, 4, 8)
		var f := 6.0 + 4.0 * P.hn(i, 1, 8)
		var r := -2.0 + 2.8 * P.hn(i, 2, 8)
		bx(pt, f - s, f + s, r - s, r + s, 0.0, s * 1.4, [COVER, CHAR, Color8(98, 96, 90)][i % 3])


func _line_repair(S: Array, w: int) -> void:
	var pt := _new(S)
	_trough(pt, -8.0, 4.4)
	_trough(pt, 11.6, 24.0)
	_marks(pt, -8.0, 4.4, "dead", 0)
	_marks(pt, 11.6, 24.0, "dead", 0)
	_open_trough(pt, 4.4, 11.6)
	_cable(pt, 4.4, 11.6)
	# the new joint: a dark sleeve with tapered ends over the splice, a steel clamp at each side (HV_Joint.jpg)
	L.cylf(pt, T, 7.2, 7.6, 0.22, 0.36, L.rp(Color8(50, 54, 56)), 10, {}, 0.34)
	L.cylf(pt, T, 7.6, 9.3, 0.34, 0.36, L.rp(Color8(50, 54, 56)), 10)
	L.cylf(pt, T, 9.3, 9.7, 0.34, 0.36, L.rp(Color8(50, 54, 56)), 10, {}, 0.22)
	for f in [7.6, 9.2]:
		L.cylf(pt, T, f, f + 0.14, 0.38, 0.36, L.rp(YEL), 10)
	for i in 4:      # the covers wait in a stack
		_lid(pt, 4.6, -1.75, i * 0.11, 0.05 * (i % 2))
	for i in 3:
		_lid(pt, 5.8, -1.75, i * 0.11, -0.04 * (i % 2))
	var c := _new(S, 1.1, 7)
	for r in [-2.3, -1.4]:      # cable drum
		L.cylr(c, T, 11.0, 0.75, r - 0.06, r + 0.06, 0.75, L.rp(Color8(150, 116, 74)), 14)
	L.cylr(c, T, 11.0, 0.75, -2.24, -1.46, 0.5, L.rp(CRYO), 12)
	cz(c, 13.0, -1.5, 0.15, 1.35, 0.38, CRYO, 12)      # nitrogen flask on its trolley, hose to the cable
	cz(c, 13.0, -1.5, 1.35, 1.55, 0.16, STEEL_D, 8)
	M.dline(c, T, Vector3(12.8, -1.3, 1.5), Vector3(11.2, -0.3, 0.55), Color8(210, 222, 226))
	K.fig(S, K.WORKER, 7.6 / 4.0, -1.15 / 4.0, 1, "act_%d" % w, 0.0)
	K.fig(S, K.WORKER, 9.4 / 4.0, -1.05 / 4.0, 2, "act_%d" % (1 - w), 0.0)


# ================================================================== icons
## 24 x 24 for the Network page and the bunker card, 16 x 8 strips and 15 x 15 marks for the map. Shape says it first, colour second.
const INK := Color8(18, 21, 21)
func _icons() -> void:
	_man["icons"] = {}
	for k in ["line_whole", "line_carry", "line_cut", "line_tripped", "line_cooling", "line_repair", "bunker_shares", "bunker_takes", "bunker_short", "bunker_off"]:
		var n := 4 if k in ["line_carry"] else 1
		_icon_store(k, range(n).map(func(f): return _icon(k, f)))
	for k in ["map_whole", "map_carry", "map_cut", "map_cooling"]:
		_icon_store(k, range(4 if k == "map_carry" else 1).map(func(f): return _strip(k, f)))
	for k in ["mark_shares", "mark_takes", "mark_short", "mark_cut", "mark_tripped"]:
		_icon_store(k, [_mark(k)])


func _icon_store(key: String, ims: Array) -> void:
	var sz: Vector2i = (ims[0] as Image).get_size()
	_man.icons[key] = _pack(ims, "icons/%s.png" % key, sz / 2, Rect2i(Vector2i.ZERO, sz))


func _outline(im: Image) -> Image:
	var o := im.duplicate() as Image
	for y in im.get_height():
		for x in im.get_width():
			if im.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if Rect2i(Vector2i.ZERO, im.get_size()).has_point(q) and im.get_pixelv(q).a > 0.0:
					o.set_pixel(x, y, INK)
					break
	return o


func _rows(im: Image, at: Vector2i, rows: Array, key: Dictionary) -> void:
	for y in rows.size():
		for x in String(rows[y]).length():
			var ch := String(rows[y])[x]
			if key.has(ch):
				im.set_pixel(at.x + x, at.y + y, key[ch])


func _bar(im: Image, x0: int, x1: int, y: int, h: int, cols: Array) -> void:
	for i in h:
		im.fill_rect(Rect2i(x0, y + i, x1 - x0, 1), cols[clampi(i * cols.size() / h, 0, cols.size() - 1)])


const JACKET := [Color8(206, 216, 214), Color8(160, 172, 170), Color8(108, 118, 118)]
const DIMJ := [Color8(130, 136, 134), Color8(102, 108, 106), Color8(74, 80, 80)]
const CU := [Color8(244, 190, 134), Color8(204, 130, 80), Color8(144, 86, 54)]
func _icon(k: String, f: int) -> Image:
	var im := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	var key := {"a": AMBER, "c": CYAN, "r": RED, "b": BLUE, "g": GREEN, "w": Color8(236, 240, 234), "s": Color8(150, 160, 156), "d": Color8(92, 100, 98), "k": INK, "y": YEL, "o": COPPER, "l": COPPER_L}
	if k.begins_with("line"):
		if k == "line_cut":
			_bar(im, 1, 7, 9, 6, DIMJ)
			_bar(im, 17, 23, 9, 6, DIMJ)
			_bar(im, 7, 9, 10, 4, CU)
			_bar(im, 15, 17, 10, 4, CU)
			_rows(im, Vector2i(9, 4), ["....r", "...rr", "..rr.", ".rrr.", "rrrrr", "..rr.", ".rr..", "rr...", "r...."], key)
			_rows(im, Vector2i(8, 11), ["l", "o"], key)
			_rows(im, Vector2i(15, 11), ["l", "o"], key)
			im.set_pixel(12, 16, RED)
			im.set_pixel(11, 18, RED)
		elif k == "line_tripped":      # the isolator, open
			_bar(im, 1, 6, 15, 4, CU)
			_bar(im, 18, 23, 15, 4, CU)
			im.fill_rect(Rect2i(5, 13, 3, 6), RED)
			im.fill_rect(Rect2i(16, 13, 3, 6), RED)
			for i in 10:
				im.fill_rect(Rect2i(7 + i, 12 - i, 2, 3), COPPER_L if i > 6 else COPPER)
		else:
			var j: Array = JACKET if k != "line_repair" else DIMJ
			_bar(im, 1, 23, 9, 6, j)
			for x in range(3, 22, 4):
				im.fill_rect(Rect2i(x, 9, 1, 6), Color(j[2]))
			for x in [1, 21]:
				im.fill_rect(Rect2i(x, 7, 2, 10), Color8(96, 106, 104))
			if k == "line_carry":
				for q in 2:
					var x: int = 3 + (q * 10 + f * 2 + f / 2) % 18
					for i in 5:
						var dx := 2 - absi(2 - i)
						im.fill_rect(Rect2i(mini(20, x + dx), 10 + i - 1, 2, 1), AMBER)
			elif k == "line_cooling":
				_rows(im, Vector2i(7, 1), ["....b....", ".b..b..b.", "..b.b.b..", "...bbb...", "bbbbwbbbb", "...bbb...", "..b.b.b..", ".b..b..b.", "....b...."], key)
			elif k == "line_repair":
				_bar(im, 8, 16, 8, 8, [Color8(74, 80, 82), Color8(50, 54, 56), Color8(36, 40, 42)])
				im.fill_rect(Rect2i(8, 7, 2, 10), YEL)
				im.fill_rect(Rect2i(14, 7, 2, 10), YEL)
		return _outline(im)
	# a bunker: the low armoured entrance in its hill
	var hill := ["......ssssssss......", "....ssssssssssss....", "...sddddddddddddd...", "..sdddkkkkkkkkddds..", ".sddddkkkkkkkkdddds.", ".sddddkkkkkkkkdddds.", "sdddddkkkkkkkkddddds"]
	_rows(im, Vector2i(2, 15), hill, key)
	match k:
		"bunker_shares":
			_rows(im, Vector2i(7, 1), ["....aa....", "...aaaa...", "..aaaaaa..", ".aaaaaaaa.", "aaaaaaaaaa", "...aaaa...", "...aaaa...", "...aaaa...", "...aaaa...", "...aaaa..."], key)
		"bunker_takes":
			_rows(im, Vector2i(7, 1), ["...cccc...", "...cccc...", "...cccc...", "...cccc...", "...cccc...", "cccccccccc", ".cccccccc.", "..cccccc..", "...cccc...", "....cc...."], key)
		"bunker_short":      # an almost empty battery
			_rows(im, Vector2i(5, 3), ["wwwwwwwwwwwww.", "w...........w.", "w.rr........ww", "w.rr........ww", "w.rr........ww", "w.rr........ww", "w...........w.", "wwwwwwwwwwwww."], key)
		"bunker_off":        # an open switch
			for i in 7:
				im.fill_rect(Rect2i(8 + i, 9 - i, 2, 2), Color8(170, 178, 174))
			im.fill_rect(Rect2i(5, 9, 4, 3), Color8(170, 178, 174))
			im.fill_rect(Rect2i(16, 9, 4, 3), Color8(170, 178, 174))
	return _outline(im)


## 16 px of line for the map, laid end to end along a link and turned to its direction; 8 px high with its dark edge.
func _strip(k: String, f: int) -> Image:
	var im := Image.create(16, 8, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(0, 1, 16, 6), INK)
	var j: Array = JACKET if k != "map_cut" else DIMJ
	_bar(im, 0, 16, 2, 4, j)
	match k:
		"map_carry":
			for i in 4:
				var x: int = (f * 4 + [0, 1, 1, 0][i]) % 16
				for q in 5:
					im.set_pixel((x + q) % 16, 2 + i, AMBER if q > 1 else Color8(176, 118, 44))
		"map_cooling":
			for x in [1, 2, 3, 9, 10, 11]:
				im.fill_rect(Rect2i(x, 2, 1, 4), BLUE)
		"map_cut":
			im.fill_rect(Rect2i(5, 0, 6, 8), Color(0, 0, 0, 0))
			for q in [[4, 2], [5, 3], [4, 4], [5, 5], [11, 2], [10, 3], [11, 4], [10, 5]]:
				im.set_pixel(q[0], q[1], RED)
	return im


func _mark(k: String) -> Image:
	var im := Image.create(15, 15, false, Image.FORMAT_RGBA8)
	var key := {"a": AMBER, "c": CYAN, "r": RED, "w": Color8(236, 240, 234), "l": COPPER_L}
	for y in 15:
		for x in 15:
			var d := Vector2(x - 7, y - 7).length()
			if d <= 7.3:
				im.set_pixel(x, y, INK if d > 6.3 else Color8(44, 50, 50))
	match k:
		"mark_shares":
			_rows(im, Vector2i(4, 3), ["...a...", "..aaa..", ".aaaaa.", "aaaaaaa", "..aaa..", "..aaa..", "..aaa..", "..aaa.."], key)
		"mark_takes":
			_rows(im, Vector2i(4, 4), ["..ccc..", "..ccc..", "..ccc..", "..ccc..", "ccccccc", ".ccccc.", "..ccc..", "...c..."], key)
		"mark_short":
			_rows(im, Vector2i(3, 5), ["wwwwwwww.", "wr.....w.", "wr.....ww", "wr.....w.", "wwwwwwww."], key)
		"mark_cut":
			_rows(im, Vector2i(3, 3), ["r.......r", "rr.....rr", ".rr...rr.", "..rr.rr..", "...rrr...", "..rr.rr..", ".rr...rr.", "rr.....rr", "r.......r"], key)
		"mark_tripped":
			_rows(im, Vector2i(3, 3), ["......l..", ".....l...", "....l....", "...l.....", "..l......", "rr.....rr", "rr.....rr"], key)
	return im
