extends SceneTree
## G13 slice 6: the game sprites of the three machines of the finds, cut from the design models in tools/art/g13_finds_vehicles.gd with the pipeline of the
## Dray freight carrier (tools/art/g13_carrier_sprites.gd): a_g13_splitter -> assets/art/g13_splitter/, a_g13_cask -> g13_cask/, a_g13_ejector -> g13_ejector/.
##   godot --headless --path . -s tools/art/g13_s6_units.gd -- --unit=splitter|cask|ejector [--hd=0] [--only=<sheet>,..]
## Sheets "main", "states" and "fill" have 8 facing rows (yaw = row * 45 degrees) and one column per frame, all in the cell fw x fh with one pivot.
## Sheets with "grid" hold one heading only (row 6 = nose to the north, the way a machine stands in every chamber): cell i at (i % cols, i / cols), with
## their own fw, fh and pivot. "fill" and "flow" are layers: only the pixels a load adds, drawn over the machine's frame at the same pivot.
const V = preload("res://tools/art/g13_finds_vehicles.gd")
const KM = preload("res://tools/art/g13_carrier_model.gd")
const L = V.SH
const M = V.M
const H = preload("res://tools/art/g6_lib.gd")
const CN = preload("res://tools/art/g7_cn_lib.gd")
const W := 640
const HH := 420
const PIV := Vector2(300, 270)
const GRID := 12
const NORTH := 6
const WORK := 24               # frames of the splitter's loop
const PALE := Color8(170, 172, 164)
const SPOKE := Color8(30, 32, 30)
const STATUS := "ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING"
const LOADS := {"quartz_vein": [Color8(222, 230, 230), Color8(204, 212, 210), Color8(236, 238, 234)], "ore_body": [Color8(176, 78, 48), Color8(196, 164, 84), Color8(112, 100, 92)],
	"crystal_body": [Color8(214, 164, 146), Color8(236, 232, 224), Color8(120, 112, 104)]}
const BLOCKS := {"cut_stone": "STONE", "ribs": "RIB", "plates": "PLATE"}
const UNITS := {
	"splitter": {"size": [8.0, 2.2, 2.3], "kind": "tracked", "wheels": [], "band": [[-1.12, 0.92, 1.1, 1.1, 1.34]], "beacon": [0.3, -0.75, 2.29], "steer": 0.0,
		"soot": [[-1.0, 1.1, 1.15, 0.5], [0.6, 1.1, 1.1, 0.35], [-3.2, 1.02, 1.5, 0.5]], "top": [[-0.2, 0.75, 1.41, 0.45], [0.5, -0.75, 2.3, 0.3]], "fire": [-0.3, 0.75, 1.45]},
	"cask": {"size": [9.5, 2.6, 2.8], "kind": "wheeled", "wheels": [[3.7, 1.05, 0.55, 0.42], [-2.0, 1.05, 0.55, 0.42], [-3.4, 1.05, 0.55, 0.42]], "band": [[2.75, 4.6, 1.27, 1.12, 1.4]], "beacon": [3.1, 0.6, 2.69], "steer": 0.0,
		"soot": [[3.3, 1.28, 1.1, 0.5], [4.3, 1.28, 1.2, 0.3], [-2.0, 1.27, 1.1, 0.4]], "top": [[3.5, 0.0, 2.7, 0.6], [-1.3, 0.2, 2.75, 0.5]], "fire": [2.0, 0.6, 1.3]},
	"ejector": {"size": [10.2, 3.0, 2.6], "kind": "wheeled", "wheels": [[-2.9, 1.18, 0.86, 0.6], [2.05, 1.18, 0.86, 0.6]], "band": [[0.8, 3.45, 1.37, 1.2, 1.52]], "beacon": [1.5, -0.7, 2.6], "steer": 0.3,
		"soot": [[3.4, 1.37, 1.25, 0.45], [4.6, 1.37, 1.1, 0.35], [-1.6, 1.48, 1.8, 0.7]], "top": [[4.4, 0.3, 1.74, 0.45], [3.15, -0.7, 2.61, 0.35]], "fire": [4.2, 0.5, 1.72]}}

var _u := ""
var _dir := ""


func _init() -> void:
	var o := {"unit": "", "hd": "1", "only": ""}
	for a in OS.get_cmdline_user_args():
		var kv := String(a).trim_prefix("--").split("=")
		if kv.size() > 1:
			o[kv[0]] = kv[1]
	for u in String(o.unit).split(","):
		_u = u
		_dir = ProjectSettings.globalize_path("res://assets/art/g13_%s/" % u)
		DirAccess.make_dir_recursive_absolute(_dir + "units")
		DirAccess.make_dir_recursive_absolute(_dir + "icons")
		_gen(o.hd != "0", Array(String(o.only).split(",", false)))
	quit()


# ---------------------------------------------------------------- frames
## The frames of a sheet: [name, args]. Keys: ride (heave, pitch, roll), roll (step of the move loop), steer, beacon, fill (0..1), kind, dmg (0..3),
## push, gate (ejector), w (0..1 place in the splitter's loop), flow (draw its rock), cask: lid, hook, saw (where the saw robot is), block, run.
func _sheets() -> Dictionary:
	var main: Array = [["idle", {}], ["idle12_1", {"beacon": 1, "ride": Vector3(0.06, 0.0, 0.0)}], ["idle12_2", {"beacon": 0, "ride": Vector3(-0.05, 0.004, 0.0)}]]
	for i in 8:
		main.append(["move12_%d" % i, {"roll": i, "ride": _ride(i)}])
	var st: float = UNITS[_u].steer
	main.append(["turn_l12", {"steer": -st, "turn": -1, "roll": 1}])
	main.append(["turn_r12", {"steer": st, "turn": 1, "roll": 1}])
	var states: Array = [["damaged_light", {"dmg": 1}], ["damaged_heavy", {"dmg": 2}], ["wreck", {"dmg": 3}]]
	var out := {"main": {"frames": main}, "states": {"frames": states}}
	match _u:
		"splitter":
			var fill: Array = []
			var work: Array = []
			var flow: Array = []
			for k in LOADS:
				for n in [1, 2, 3]:
					fill.append(["fill_%s_%d" % [k, n], {"fill": n / 3.0, "kind": k, "base": {}}])
				for i in WORK:
					flow.append(["flow_%s_%d" % [k, i], {"w": i, "flow": true, "kind": k, "base": {"w": i}}])
			for i in WORK:
				work.append(["work_%d" % i, {"w": i}])
			for i in 8:
				states.append(["unload_%d" % i, {"unload": i}])
			out["fill"] = {"frames": fill, "layer": true}
			out["work"] = {"frames": work, "grid": true}
			out["flow"] = {"frames": flow, "grid": true, "layer": true, "cell": "work"}
		"ejector":
			for n in [1, 2, 3]:
				states.append(["fill_%d" % n, {"fill": n / 4.0}])
			states.append(["full", {"fill": 1.0}])
			states.append(["damaged_full", {"fill": 1.0, "dmg": 1}])
			for i in 8:
				states.append(["move12_full_%d" % i, {"fill": 1.0, "roll": i, "ride": _ride(i)}])
			for i in 3:
				states.append(["gate_%d" % i, {"fill": 1.0, "gate": (i + 1) / 3.0}])
			for i in 10:
				states.append(["dump_%d" % i, {"fill": 1.0, "gate": 1.0, "push": (i + 1) / 10.0, "spill": i}])
			for i in 5:
				states.append(["back_%d" % i, {"gate": 1.0 - 0.2 * (i + 1), "push": 0.98 - 0.196 * (i + 1)}])
		"cask":
			var wk: Array = []
			for i in 10:      # the crane lifts the saw off the bed, round the cab and down in front of it
				wk.append(["set_%d" % i, _crane_saw(i / 9.0)])
			for i in 10:      # it creeps to the rock, the hook goes back over the bed
				wk.append(["out_%d" % i, {"saw": lerpf(6.6, 11.7, (i + 1) / 10.0), "run": i * 0.1, "hook": _path(1.0 - (i + 1) / 10.0, HOOK_HOME, 1.9), "lid": 0.001}])
			for i in 8:
				wk.append(["saw_%d" % i, {"saw": 11.7, "run": i / 24.0, "wire": true, "hook": HOOK_HOME[0], "lid": 0.001, "beacon": 1 if i % 4 < 2 else 0}])
			for k in BLOCKS:
				for i in 10:
					wk.append(["back_%s_%d" % [k, i], {"saw": lerpf(11.7, 6.6, (i + 1) / 10.0), "run": -i * 0.1, "block": k, "on": "saw", "lid": clampf((i - 4) / 5.0, 0.001, 1.0), "hook": _path((i + 1) / 10.0, HOOK_HOME, 1.35) if i < 9 else Vector3(7.96, 0.0, 1.12)}])
				for i in 14:
					var h := Vector3(7.96, 0.0, lerpf(1.12, 3.5, i / 3.0)) if i < 4 else (_path(1.0 - (i - 3) / 7.0, HOOK_LOAD, 3.5) if i < 11 else Vector3(-1.3, 0.0, lerpf(3.5, 1.9, (i - 10) / 3.0)))
					wk.append(["lift_%s_%d" % [k, i], {"saw": 6.6, "block": k, "on": "hook", "hook": h, "lid": 1.0}])
			for i in 6:       # the hook comes up empty, the lid slides back over the cask and is clamped
				wk.append(["shut_%d" % i, {"saw": 6.6, "hook": Vector3(-1.3, 0.0, lerpf(1.9, 3.3, minf(1.0, i / 2.0))), "lid": clampf(1.0 - (i - 1) / 4.0, 0.001, 1.0)}])
			out["work"] = {"frames": wk, "grid": true}
			var bl: Array = []      # the block while it is still part of the rock: free to see (set, out), and with the saw at it (saw)
			for k in BLOCKS:
				bl.append(["marked_" + k, {"saw": 6.6, "hook": HOOK_HOME[0], "lid": 0.001, "rock": k, "base": {"saw": 6.6, "hook": HOOK_HOME[0], "lid": 0.001}}])
				bl.append(["held_" + k, {"saw": 11.7, "wire": true, "hook": HOOK_HOME[0], "lid": 0.001, "rock": k, "base": {"saw": 11.7, "wire": true, "hook": HOOK_HOME[0], "lid": 0.001}}])
			out["block"] = {"frames": bl, "grid": true, "layer": true}
	return out


const HOOK_HOME := [Vector3(-1.3, 0.0, 3.1), Vector3(-1.2, -2.6, 3.5), Vector3(1.6, -4.4, 3.6), Vector3(4.9, -3.6, 3.6), Vector3(6.6, 0.0, 3.3)]
const HOOK_LOAD := [Vector3(-1.3, 0.0, 3.5), Vector3(-1.4, -2.6, 3.6), Vector3(1.6, -4.8, 3.6), Vector3(5.4, -4.0, 3.6), Vector3(7.96, 0.0, 3.5)]
const HOOK_SAW := [Vector3(-3.95, 0.0, 3.4), Vector3(-3.2, -2.8, 3.7), Vector3(1.0, -4.6, 3.7), Vector3(4.9, -3.8, 3.7), Vector3(6.6, 0.0, 3.5)]


## A point on a line of places (0..1); down = the hook's height at the end, reached over the last tenth.
static func _path(u: float, pts: Array, down: float) -> Vector3:
	var x := clampf(u, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(x), pts.size() - 2)
	var p: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], x - i)
	if u > 0.9:
		p.z = lerpf(p.z, down, (u - 0.9) * 10.0)
	return p


static func _crane_saw(u: float) -> Dictionary:
	if u < 0.12:
		return {"saw": "bed", "hook": Vector3(-3.95, 0.0, 2.75), "lid": 0.001}
	var v := (u - 0.12) / 0.88
	var p := _path(v, HOOK_SAW, 1.95)
	return {"saw": "hook", "hook": p, "lid": 0.001, "sawyaw": lerpf(PI * 0.5, 0.0, clampf(v * 1.2, 0.0, 1.0))}


func _ride(i: int) -> Vector3:
	if UNITS[_u].kind == "tracked":
		return Vector3(0.025 * sin(PI * i), 0.003 * sin(TAU * i / 4.0), 0.0)
	var ph := TAU * float(i) / 8.0
	return Vector3(0.06 * sin(2.0 * ph + 0.6), 0.006 * sin(2.0 * ph + 2.0), 0.006 * sin(ph + 1.0))


## The body riding on its springs. A flat side that faces the screen's lower left lies on the very edge of a light step (0.3506 of 0.35, g7_cn_mesh.gd tone()), so the
## smallest nod would flash the whole panel: a nod that would do that goes the other way.
static func _tilt(T0: Dictionary, rd: Vector3) -> Dictionary:
	var pit := rd.y
	var rol := rd.z
	for n in [Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		if M.tone(M.wdir(M.sub(T0, Vector3.ZERO, 0.0, pit, 0.0), n)) != M.tone(M.wdir(T0, n)):
			pit = -pit
	for n in [Vector3(0, 1, 0), Vector3(0, -1, 0)]:
		if M.tone(M.wdir(M.sub(T0, Vector3.ZERO, 0.0, pit, rol), n)) != M.tone(M.wdir(T0, n)):
			rol = -rol
	return M.sub(T0, Vector3(0, 0, rd.x), 0.0, pit, rol)


func _move_tile() -> float:
	var r: float = 0.125 * 8.0 if UNITS[_u].kind == "tracked" else PI * float(UNITS[_u].wheels[0][2])
	return 4.0 / r


# ---------------------------------------------------------------- the machine
func _build(S: Array, T0: Dictionary, a: Dictionary) -> void:
	var u: Dictionary = UNITS[_u]
	var rd: Vector3 = a.get("ride", Vector3.ZERO)
	var dmg := int(a.get("dmg", 0))
	var T := T0
	if dmg == 2:
		T = M.sub(T0, Vector3(0, 0, -0.05), 0.0, -0.022, 0.05)
	elif dmg == 3:
		T = M.sub(T0, Vector3(0, 0, -0.22), 0.06, -0.035, 0.085)
	elif rd != Vector3.ZERO:
		T = _tilt(T0, rd)
	var steer := float(a.get("steer", 0.0))
	match _u:
		"splitter":
			_splitter(S, T, a)
		"cask":
			_cask(S, T, a)
		"ejector":
			var fill := float(a.get("fill", 0.0))
			var push := float(a.get("push", 0.0))
			V.ejector(S, T, push, float(a.get("gate", 0.0)), fill, steer)
			if a.has("spill"):
				_spill(S, T, int(a.spill))
	var Tf := M.sub(T, Vector3(1.35, 0, 0), steer) if _u == "ejector" else T
	for b in u.band:      # the side's own colour: a long band on both flanks
		var ps := M.part(S, 1.0, 0.3)
		ps.sum = M.wm(Tf, Vector3((b[0] + b[1]) * 0.5, 0, b[3]))
		ps.n = 1
		var dx := 0.0 if _u != "ejector" else 0.0
		for s: float in [-1.0, 1.0]:
			var y: float = s * (float(b[2]) + 0.02)
			M.dpoly(ps, Tf, [Vector3(b[0] + dx, y, b[3]), Vector3(b[1] + dx, y, b[3]), Vector3(b[1] + dx, y, b[4]), Vector3(b[0] + dx, y, b[4])], L.TEAM, Vector3(0, s, 0), true)
	if dmg < 3:
		var pb := M.part(S, 1.2)
		var lit := int(a.get("beacon", 1)) == 1 and dmg == 0
		var bc: Array = u.beacon
		L.cylz(pb, Tf, bc[0], bc[1], bc[2], bc[2] + 0.2, 0.12, L.rp(Color8(255, 196, 60) if lit else Color8(140, 92, 24)), 8)
		if lit:
			M.dpx(pb, Tf, Vector3(bc[0], bc[1], bc[2] + 0.22), Color8(255, 244, 190))
	if a.has("roll"):
		_marks(S, T, Tf, a)
	if dmg > 0:
		_hurt(S, T, u, dmg)


## Bars across the tyres (or the pads of the tracks) that turn with the way: 8 steps, then the same picture again.
func _marks(S: Array, T: Dictionary, Tf: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.55, 0.01)
	var i := int(a.roll)
	if UNITS[_u].kind == "tracked":
		for s: float in [-1.0, 1.0]:
			var way := i * 0.125 * (s * float(a.turn) if a.has("turn") else 1.0)
			for k in 10:
				var x := -2.9 + fposmod(0.5 * k - way, 5.0) * 0.96
				var xt := -2.4 + fposmod(0.5 * k + way, 4.4) * 0.92
				M.dline(pt, T, Vector3(x, s * 1.08, 0.02), Vector3(x, s * 1.08, 0.16), PALE, Vector3(0, s, 0))
				M.dline(pt, T, Vector3(xt, s * 0.66, 0.79), Vector3(xt, s * 1.07, 0.79), PALE, Vector3(0, 0, 1))
		return
	for wh in UNITS[_u].wheels:
		for s: float in [-1.0, 1.0]:
			var front: bool = _u == "ejector" and wh[0] > 0.0
			var Tw := M.sub(Tf if front else T, Vector3(wh[0], s * wh[1], 0.0), 0.0)
			var r: float = wh[2]
			var hw: float = wh[3] * 0.5
			var spin := -deg_to_rad(22.5) * i
			for j in 4:
				var ang := spin + TAU * j / 4.0
				var c := cos(ang)
				var sn := sin(ang)
				if not front and _u == "ejector" and sn > 0.2:      # that part of the rear tyre stands inside the body
					continue
				M.dline(pt, Tw, Vector3(c * r * 0.98, -hw + 0.03, r + sn * r * 0.98), Vector3(c * r * 0.98, hw - 0.03, r + sn * r * 0.98), PALE, Vector3(c, 0.0, sn))
			for j in 2:
				var ang := spin + PI * j / 2.0
				var d := Vector2(cos(ang), sin(ang)) * r * 0.46
				M.dline(pt, Tw, Vector3(-d.x, s * (hw + 0.05), r - d.y), Vector3(d.x, s * (hw + 0.05), r + d.y), SPOKE, Vector3(0.0, s, 0.0))


# ---- splitter: drill, wedge, gather. The rock comes off the face in front, falls before the apron, the arms sweep it in and the belt lifts it.
static func _w_drill(f: float) -> float:      # the drill goes in (0..6) and out (6..8)
	return clampf(f / 6.0, 0.0, 1.0) if f < 6.0 else clampf(1.0 - (f - 6.0) / 2.0, 0.0, 1.0)


static func _w_wedge(f: float) -> float:      # the wedge goes in (7..10), stands, comes back (12..14)
	return clampf((f - 7.0) / 3.0, 0.0, 1.0) if f < 11.0 else clampf(1.0 - (f - 12.0) / 2.0, 0.0, 1.0)


func _splitter(S: Array, T: Dictionary, a: Dictionary) -> void:
	var work := a.has("w")
	var f := float(a.get("w", 0))
	var arms := 0.0
	var belt := 0.0
	if work:
		arms = fposmod(2.0 * f / WORK, 1.0)      # two turns of the arms and six belt bars a loop
		belt = fposmod(6.0 * f / WORK, 1.0)
	var reach := 1.0 if work else 0.12           # the boom lies folded on the road
	V.splitter(S, T, _w_wedge(f) if work else 0.0, arms, 0.0, belt, reach)
	var pt := M.part(S, 1)
	if work:
		var hd := Vector3(1.6, 0.74, 1.3) + Vector3(2.4, 0.0, 0.75)
		var x := hd.x + 0.72 + 0.62 * _w_drill(f)
		if _w_drill(f) > 0.0 and f < 8.0:
			L.rod(pt, T, hd + Vector3(0.6, 0.2, 0.0), Vector3(x, hd.y + 0.2, hd.z), 0.06, L.rp(V.CHROME))
			var ang := PI * 0.5 * fposmod(f, 2.0)
			M.dline(pt, T, Vector3(hd.x + 0.6, hd.y + 0.2 + 0.06 * cos(ang), hd.z + 0.07 * sin(ang)), Vector3(x, hd.y + 0.2 - 0.06 * cos(ang), hd.z - 0.07 * sin(ang)), Color8(70, 74, 78))
			for i in 4:      # the dust the drill blows out, held low by the water spray
				var q := fposmod(f / 4.0 + i * 0.25, 1.0)
				M.dpx(pt, T, Vector3(x + 0.1 - 0.5 * q, hd.y + 0.2 + 0.25 * sin(i * 2.1) * q, hd.z - 0.8 * q), Color8(206, 208, 202))
	var cols: Array = LOADS[a.get("kind", "quartz_vein")]
	if float(a.get("fill", 0.0)) > 0.0:
		V.rubble(pt, T, -3.9, -1.5, 0.86, 1.12, 1.15 * float(a.fill), cols, int(5 + 9.0 * float(a.fill)), 6)
	if a.get("flow", false):
		var pf := M.part(S, 1)
		var px := func(p: Vector3, s: float, i: int) -> void:
			V.lb(pf, T, p - Vector3(s, s, 0.0), p + Vector3(s, s, s * 1.7), (cols[i % 3] as Color).lightened(0.05 * (i % 2)), Vector3(s * 0.4, s * 0.4, s * 0.4))
		var at := [Vector3(4.75, 0.35, 0), Vector3(4.55, -0.2, 0), Vector3(4.95, -0.05, 0), Vector3(4.35, 0.45, 0), Vector3(4.7, -0.5, 0), Vector3(4.2, 0.05, 0), Vector3(5.1, 0.45, 0), Vector3(4.45, -0.65, 0)]
		for i in at.size():
			var born := 10.0 + 0.25 * (i % 4)                       # it breaks off the face when the wedge is in ...
			var gone := 14.0 + 1.0 * i                             # ... lies in front, and the arms pull it in, the near ones first
			var s: float = [0.2, 0.26, 0.17][i % 3]
			var g: Vector3 = at[(i * 5) % at.size()]
			var tq := fposmod(f - born, float(WORK))
			var life := gone - born
			if tq < 1.5:
				var h := 1.0 - (tq / 1.5) * (tq / 1.5)
				px.call(Vector3(lerpf(g.x, 5.25, h), lerpf(g.y, 0.8 - 0.1 * i, h), 1.9 * h), s, i)
			elif tq < life:
				px.call(g + Vector3(-0.0, 0, 0), s, i)
			elif tq < life + 2.0:                                    # swept over the apron
				var k := (tq - life) / 2.0
				px.call(g.lerp(Vector3(2.6, 0.0, 0.42), k), s, i)
			elif tq < life + 9.0:                                    # up the belt, into the hopper
				var k := (tq - life - 2.0) / 7.0
				px.call(Vector3(2.5, 0.12 * (i % 3 - 1), 0.42).lerp(Vector3(-1.4, 0.12 * (i % 3 - 1), 2.05), k), s * 0.9, i)
			elif tq < life + 10.0:
				px.call(Vector3(-1.75, 0.1 * (i % 3 - 1), 1.7), s * 0.9, i)
	if a.has("unload"):      # the floor belt under the hopper runs its load off at the tail
		var n := int(a.unload)
		for i in 5:
			var x := -2.0 - fposmod(i * 0.5 + 0.0625 * n * 4.0, 2.2)
			M.dline(pt, T, Vector3(x, -0.8, 1.13), Vector3(x, 0.8, 1.13), Color8(140, 138, 126), Vector3(0, 0, 1))


# ---- ejector: what falls off the tail while the plate comes
func _spill(S: Array, T: Dictionary, n: int) -> void:
	if n > 8:
		return
	var pt := M.part(S, 1)
	for i in 14:
		var q := fposmod(i * 0.29 + n * 0.37, 1.0)
		var y := 1.1 * sin(i * 2.7)
		var s: float = [0.13, 0.2, 0.1][i % 3]
		var p := Vector3(-5.1 - 2.4 * q, y * 0.95, 1.22 - 0.9 * q) if q < 0.5 else Vector3(-6.3 - 0.4 * (q - 0.5), y * 0.95, 0.77 * (1.0 - pow((q - 0.5) * 2.0, 2.0)))      # over the lowered gate, then down
		V.lb(pt, T, p - Vector3(s, s, 0), p + Vector3(s, s, s * 1.6), (V.ST.ROCKS[i % V.ST.ROCKS.size()] as Color).lightened(0.06 * (i % 3)), Vector3(s * 0.4, s * 0.4, s * 0.4))


# ---- cask carrier: the crane, the wire saw on its own small tracks, the block and the lid
func _cask(S: Array, T: Dictionary, a: Dictionary) -> void:
	var hook: Vector3 = a.get("hook", HOOK_HOME[0])
	var where = a.get("saw", "bed")
	var block := String(a.get("block", ""))
	var col: Color = {"cut_stone": V.STONE, "ribs": V.RIB, "plates": V.PLATE}.get(block, V.PLATE)
	V.cask(S, T, float(a.get("lid", 0.0)), hook, block != "" and a.get("on", "") == "hook", false, 0.0, true, col)
	var pt := M.part(S, 1)
	var Ts := M.sub(T, Vector3(-3.95, 0.0, 1.16), PI * 0.5)
	if where is float:
		Ts = M.sub(T, Vector3(where, 0.0, 0.0))
	elif where == "hook":
		Ts = M.sub(T, Vector3(hook.x, hook.y, hook.z - 1.95), float(a.sawyaw))
		for q in [Vector3(-0.9, -0.3, 0.4), Vector3(-0.9, 0.3, 0.4), Vector3(0.8, -0.3, 0.4), Vector3(0.8, 0.3, 0.4)]:
			M.dline(pt, Ts, q, Vector3(0, 0, 1.9), V.YEL)
	L.tracks(S, Ts, -0.95, 0.85, 0.36, 0.18, 0.26)
	var Tw := M.sub(Ts, Vector3(0, 0, 0.2))
	V.wire_saw(pt, Tw, float(a.get("run", 0.0)), a.get("wire", false), 0.5, 1.95)
	if a.get("wire", false):
		_slurry(S, Tw, fposmod(float(a.get("run", 0.0)) * 3.0, 1.0))
	for s: float in [-1.0, 1.0]:      # two fork arms under the block
		if where is float:
			V.lb(pt, Ts, Vector3(0.85, s * 0.26 - 0.05, 0.1), Vector3(1.8, s * 0.26 + 0.05, 0.16), V.FRAME)
		else:      # folded up against the saw on the road
			V.lb(pt, Ts, Vector3(0.86, s * 0.26 - 0.05, 0.12), Vector3(0.94, s * 0.26 + 0.05, 1.05), V.FRAME)
	if where is float and a.has("run") and not a.get("wire", false):
		for s: float in [-1.0, 1.0]:
			for k in 4:
				var x := -0.8 + fposmod(0.4 * k - float(a.run) * 5.1, 1.6)
				M.dline(pt, Ts, Vector3(x, s * 0.46, 0.02), Vector3(x, s * 0.46, 0.12), PALE, Vector3(0, s, 0))
	if a.get("on", "") == "saw":
		_block(pt, Ts, col)
	if a.has("rock"):
		_block(pt, M.sub(T, Vector3(11.7, 0.0, 0.0)), {"cut_stone": V.STONE, "ribs": V.RIB, "plates": V.PLATE}[a.rock])


## The saw cuts wet: water jumps off the wire where it leaves the stone, and grey slurry runs away over the floor. u = place in the loop of 8 pictures.
static func _slurry(S: Array, T: Dictionary, u: float) -> void:
	var pt := M.part(S, 1.1)
	var wet := M.part(S, -0.4)
	for r in [[0.62, Color8(120, 122, 116)], [0.4, Color8(150, 152, 144)]]:
		var p: Array = []
		for i in 10:
			var an := TAU * i / 10.0
			p.append(Vector3(1.05 + r[0] * 1.25 * cos(an), 0.72 + r[0] * 0.7 * sin(an), 0.0))
		M.dpoly(wet, T, p, r[1], Vector3(0, 0, 1))
	for i in 5:      # ripples that run off over it
		var q := fposmod(u + i * 0.2, 1.0)
		M.dpx(wet, T, Vector3(1.3 - 0.9 * q, 0.5 + 0.55 * q + 0.1 * sin(i * 2.3), 0.01), Color8(214, 220, 214))
	for i in 12:
		var q := fposmod(u + i * 0.25 + 0.04 * (i % 3), 1.0)
		var side := sin(i * 2.4)
		var from := Vector3(1.0, 0.12, 1.42) if i % 3 > 0 else Vector3(1.0, 0.12, 0.6)
		var at := from + Vector3(-0.6 * q, 0.25 * q + 0.42 * side * q, (0.55 if i % 3 > 0 else 0.35) * q - 1.5 * q * q)
		if at.z > 0.0:
			M.dpx(pt, T, at, Color8(226, 238, 240) if i % 2 == 0 else Color8(178, 204, 212))


## The cut block, 0.72 m, sawn edges light so a black block still reads on black rock.
static func _block(pt: Dictionary, T: Dictionary, col: Color) -> void:
	V.lb(pt, T, Vector3(1.0, -0.36, 0.17), Vector3(1.72, 0.36, 0.87), col)
	var rim := col.lightened(0.45)
	for e in [[Vector3(1.0, -0.37, 0.88), Vector3(1.72, -0.37, 0.88)], [Vector3(1.0, 0.37, 0.88), Vector3(1.72, 0.37, 0.88)], [Vector3(1.0, -0.37, 0.88), Vector3(1.0, 0.37, 0.88)], [Vector3(1.72, -0.37, 0.88), Vector3(1.72, 0.37, 0.88)]]:
		M.dline(pt, T, e[0], e[1], rim)


# ---- damage: soot, holes and a torn plate; heavy also sags on one side with a fire; the wreck is burnt out (pixels, see _cell)
func _hurt(S: Array, T: Dictionary, u: Dictionary, dmg: int) -> void:
	var pt := M.part(S, 1.0, 0.35)
	var c := Color8(34, 28, 24)
	var n := 0
	for q in u.soot:
		for s: float in ([-1.0, 1.0] if dmg > 1 or n % 2 == 0 else [1.0 if n % 4 == 1 else -1.0]):
			for ring in [[1.0, Color8(74, 58, 46)], [0.62, c]]:
				var p: Array = []
				for i in 9:
					var an := TAU * i / 9.0
					var r: float = q[3] * ring[0] * (0.7 + 0.45 * float(V.ST.hs(i, n, 5) % 10) / 9.0) * (1.0 if dmg > 1 else 0.75)
					p.append(Vector3(q[0] + r * cos(an), s * (q[1] + 0.03), q[2] + r * 0.62 * sin(an)))
				M.dpoly(pt, T, p, ring[1], Vector3(0, s, 0))
		n += 1
	for q in u.top:
		var p: Array = []
		for i in 9:
			var an := TAU * i / 9.0
			var r: float = q[3] * (0.65 + 0.45 * float(V.ST.hs(i, n, 6) % 10) / 9.0)
			p.append(Vector3(q[0] + r * cos(an), q[1] + r * 0.8 * sin(an), q[2] + 0.02))
		M.dpoly(pt, T, p, c, Vector3(0, 0, 1))
		n += 1
	var fr: Array = u.fire
	var pl := M.part(S, 1.1)
	L.beam(pl, T, Vector3(fr[0] - 0.3, fr[1] - 0.2, fr[2] + 0.02), Vector3(fr[0] + 0.45, fr[1] + 0.1, fr[2] + 0.4), 0.6, 0.05, L.rp(Color8(120, 104, 90)))
	if dmg == 1:
		return
	for i in 5:      # bent frame ends stick out
		L.rod(pl, T, Vector3(fr[0] - 0.5 + 0.22 * i, fr[1] - 0.3 + 0.14 * (i % 3), fr[2]), Vector3(fr[0] - 0.6 + 0.3 * i, fr[1] - 0.4 + 0.2 * (i % 3), fr[2] + 0.35 + 0.2 * (i % 2)), 0.04, L.rp(Color8(92, 76, 64)))
	for wh in u.wheels:      # burst tyres on the right side: the rubber lies flat round the rim
		if wh[0] < 0.0 or dmg == 3:
			L.cylz(pl, T, wh[0], wh[1] + 0.06, 0.0, 0.09, wh[2] * 0.82, L.rp(Color8(46, 46, 42)), 12)
			L.cylz(pl, T, wh[0], wh[1] + 0.02, 0.09, 0.17, wh[2] * 0.6, L.rp(Color8(36, 36, 33)), 12)
	if u.kind == "tracked":      # a thrown track lies beside the machine
		for i in 6:
			V.lb(pl, T, Vector3(-2.6 + 0.62 * i, 1.35 + 0.14 * sin(i * 1.4), 0.02), Vector3(-2.08 + 0.62 * i, 1.75 + 0.14 * sin(i * 1.4), 0.12), Color8(58, 56, 50))
	if dmg == 2:
		for i in 5:
			var x: float = fr[0] - 0.36 + 0.18 * i
			for k in [[0.09, 0.55 + 0.25 * (i % 3), Color8(232, 92, 30)], [0.05, 0.3 + 0.16 * (i % 3), Color8(255, 210, 70)]]:
				M.dpoly(pl, T, [Vector3(x - k[0], fr[1] - 0.3, fr[2]), Vector3(x + k[0], fr[1] - 0.3, fr[2]), Vector3(x, fr[1] - 0.3, fr[2] + k[1])], k[2])
				M.dpoly(pl, T, [Vector3(x, fr[1] - 0.3 - k[0], fr[2]), Vector3(x, fr[1] - 0.3 + k[0], fr[2]), Vector3(x, fr[1] - 0.3, fr[2] + k[1])], k[2])


# ---------------------------------------------------------------- cells and sheets
func _cell(a: Dictionary, row: int, k: int) -> Dictionary:
	var build := func(S: Array, T: Dictionary) -> void:
		_build(S, T, a)
		if k > 1:
			KM.scale_scene(S, float(k))
	var res := L.render(build, row * PI / 4.0, W * k, HH * k, PIV * float(k), 7)
	var raw: Image = res.raw
	var mask: Image = res.mask
	var dmg := int(a.get("dmg", 0))
	if dmg == 3:
		_burn(raw, k)
		mask.fill(Color(0, 0, 0, 0))
	if dmg >= 2:
		var f: Array = UNITS[_u].fire
		_plume(raw, mask, M.scr(M.pose(PIV, row * PI / 4.0), Vector3(f[0], f[1], f[2] + 0.4)) * float(k), k, dmg)
	return {"raw": raw, "mask": mask}


static func _burn(img: Image, k: int) -> void:
	var d := img.get_data()
	var w := img.get_width()
	for i in d.size() / 4:
		if d[i * 4 + 3] < 200:
			continue
		var x := (i % w) / k
		var y := (i / w) / k
		var l := (d[i * 4] * 0.35 + d[i * 4 + 1] * 0.45 + d[i * 4 + 2] * 0.2) * 0.42
		var n := V.ST.nz(x * 0.16, y * 0.22, 91)
		var rust := clampf((n - 0.5) * 2.4, 0.0, 1.0)
		var g := 0.88 + 0.03 * float(V.ST.hs(x, y, 92) % 9)
		d[i * 4] = clampi(int(lerpf(l * 1.02 + 6.0, l * 1.55 + 18.0, rust) * g), 0, 255)
		d[i * 4 + 1] = clampi(int(lerpf(l * 0.96 + 5.0, l * 0.98 + 8.0, rust) * g), 0, 255)
		d[i * 4 + 2] = clampi(int(lerpf(l * 0.92 + 5.0, l * 0.68 + 5.0, rust) * g), 0, 255)
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)


## A still plume over the hurt place (the game's own smoke rises from it).
static func _plume(img: Image, mask: Image, at: Vector2, k: int, dmg: int) -> void:
	var lay := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for i in 9:
		var c := at + Vector2(1.1 * i + 2.0 * sin(i * 1.9), -4.0 * i) * k
		var r := (2.5 + 0.75 * i) * k
		var col := Color(0.16, 0.15, 0.14, (0.5 if dmg == 2 else 0.3) * (1.0 - i / 10.0))
		for y in range(int(c.y - r), int(c.y + r) + 1):
			for x in range(int(c.x - r), int(c.x + r) + 1):
				if Vector2(x - c.x, y - c.y).length() <= r and x >= 0 and y >= 0 and x < lay.get_width() and y < lay.get_height():
					var o := lay.get_pixel(x, y)
					lay.set_pixel(x, y, col if o.a < col.a else o)
	img.blend_rect(lay, Rect2i(Vector2i.ZERO, lay.get_size()), Vector2i.ZERO)
	for y in range(maxi(0, int(at.y) - 60 * k), mini(lay.get_height(), int(at.y) + 8 * k)):
		for x in range(maxi(0, int(at.x) - 24 * k), mini(lay.get_width(), int(at.x) + 34 * k)):
			if lay.get_pixel(x, y).a > 0.3:
				mask.set_pixel(x, y, Color(0, 0, 0, 0))


static func _only_new(full: Dictionary, base: Dictionary) -> void:
	var f: PackedInt32Array = (full.raw as Image).get_data().to_int32_array()
	var b: PackedInt32Array = (base.raw as Image).get_data().to_int32_array()
	for i in f.size():
		if f[i] == b[i]:
			f[i] = 0
	var im: Image = full.raw
	im.set_data(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8, f.to_byte_array())
	(full.mask as Image).fill(Color(0, 0, 0, 0))


func _render(sh: Dictionary, k: int, rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		for f in sh.frames:
			var c := _cell(f[1], r, k)
			if sh.get("layer", false):
				_only_new(c, _cell(f[1].get("base", {}), r, k))
			var rect: Rect2i = (c.raw as Image).get_used_rect()
			if rect.size == Vector2i.ZERO:      # a layer with nothing to draw in this frame
				out.append({"rect": rect})
				continue
			out.append({"raw": (c.raw as Image).get_region(rect), "mask": (c.mask as Image).get_region(rect), "at": rect.position, "rect": rect})
	return out


func _gen(hd: bool, only: Array) -> void:
	var t0 := Time.get_ticks_msec()
	var sheets := _sheets()
	var id := "a_g13_" + _u
	var files := {}
	var cells := {}
	var boxes := {}
	for name in sheets:
		if not only.is_empty() and not only.has(name):
			continue
		var sh: Dictionary = sheets[name]
		var grid: bool = sh.get("grid", false)
		var list := _render(sh, 1, [NORTH] if grid else range(8))
		cells[name] = list
		var group := "grid" if grid else "rows"
		for c in list:
			if c.rect.size != Vector2i.ZERO:
				boxes[group] = (boxes[group] as Rect2i).merge(c.rect) if boxes.has(group) else c.rect
		print("S6UNITS %s %s rendered %d cells %d ms" % [_u, name, list.size(), Time.get_ticks_msec() - t0])
	for g in boxes:
		boxes[g] = (boxes[g] as Rect2i).grow(1)
	var ico := {"images": {}, "manifest": {}}
	for name in cells:
		var sh: Dictionary = sheets[name]
		var grid: bool = sh.get("grid", false)
		var box: Rect2i = boxes["grid" if grid else "rows"]
		var fn := "units/%s.png" % id if name == "main" else "units/%s_%s.png" % [id, name]
		var pair := _pack(cells[name], sh.frames.size(), grid, box, 1)
		pair[0].save_png(_dir + fn)
		var e := {"file": fn, "frames": sh.frames.map(func(f): return f[0])}
		if not sh.get("layer", false):
			pair[1].save_png(_dir + fn.replace(".png", "_mask.png"))
			e["mask"] = fn.replace(".png", "_mask.png")
		else:
			e["layer"] = true
		if grid:
			e.merge({"grid": true, "cols": GRID, "facing": NORTH, "fw": box.size.x, "fh": box.size.y, "pivot": [int(PIV.x) - box.position.x, int(PIV.y) - box.position.y]})
		if hd:
			var hbox := Rect2i(box.position * 2, box.size * 2)
			var p2 := _pack(_render(sh, 2, [NORTH] if grid else range(8)), sh.frames.size(), grid, hbox, 2)
			p2[0].save_png(_dir + fn.replace(".png", "@2x.png"))
			e["hd"] = {"file": fn.replace(".png", "@2x.png"), "k": 2}
			if e.has("mask"):
				p2[1].save_png(_dir + String(e.mask).replace("_mask.png", "@2x_mask.png"))
				e.hd["mask"] = String(e.mask).replace("_mask.png", "@2x_mask.png")
			print("S6UNITS %s %s @2x %d ms" % [_u, name, Time.get_ticks_msec() - t0])
		files[name] = e
		if name == "main":
			var fw := box.size.x
			var fh := box.size.y
			CN.icon(ico, id, H.tint((pair[0] as Image).get_region(Rect2i(0, 0, fw, fh * 8)), (pair[1] as Image).get_region(Rect2i(0, 0, fw, fh * 8)), L.TEAM), fw, fh, 1)
			(ico.images["icons/%s.png" % id] as Image).save_png(_dir + "icons/%s.png" % id)
	if only.is_empty():
		_manifest(id, files, boxes.rows)


static func _pack(list: Array, n: int, grid: bool, box: Rect2i, _k: int) -> Array:
	var cols := GRID if grid else n
	var rows := (n + cols - 1) / cols if grid else 8
	var img := Image.create(box.size.x * cols, box.size.y * rows, false, Image.FORMAT_RGBA8)
	var msk := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for i in list.size():
		var c: Dictionary = list[i]
		if c.rect.size == Vector2i.ZERO:
			continue
		var full := Rect2i(Vector2i.ZERO, (c.raw as Image).get_size())
		var o := Vector2i(i % cols, i / cols) * box.size
		var at: Vector2i = c.at - box.position      # cut to the cell: a smooth @2x edge may stand one pixel over the box
		var cut := full.intersection(Rect2i(-at, box.size))
		img.blit_rect(c.raw, cut, o + at + cut.position)
		msk.blit_rect(c.mask, cut, o + at + cut.position)
	return [img, msk]


func _run(prefix: String, n: int) -> Array:
	return range(n).map(func(i): return "%s_%d" % [prefix, i])


func _manifest(id: String, files: Dictionary, box: Rect2i) -> void:
	var clip := func(sheet: String, frames: Array, hz: float, loop: bool, note := "") -> Dictionary:
		var d := {"sheet": sheet, "frames": frames, "hz": hz, "loop": loop}
		if note != "":
			d["note"] = note
		return d
	var c := {"idle": clip.call("main", ["idle"], 0.0, true), "idle12": clip.call("main", ["idle", "idle12_1", "idle12_2"], 4.0, true), "move12": clip.call("main", _run("move12", 8), 0.0, true),
		"turn_l12": clip.call("main", ["turn_l12"], 0.0, false), "turn_r12": clip.call("main", ["turn_r12"], 0.0, false),
		"damaged_light": clip.call("states", ["damaged_light"], 0.0, false), "damaged_heavy": clip.call("states", ["damaged_heavy"], 0.0, false), "wreck": clip.call("states", ["wreck"], 0.0, false)}
	var extra := {}
	match _u:
		"splitter":
			c["work"] = clip.call("work", _run("work", WORK), 8.0, true, "drill in, wedge in, the slab breaks off, the arms sweep it onto the belt. Draw flow_<kind>_<same frame> over it.")
			c["unload"] = clip.call("states", _run("unload", 8), 8.0, true)
			for k in LOADS:
				c["flow_" + k] = clip.call("flow", _run("flow_" + k, WORK), 8.0, true, "layer over work, same frame")
			extra["fill"] = {"sheet": "fill", "levels": 3, "frames": "fill_<kind>_<1..3>", "kinds": LOADS.keys(), "draw": "over idle, idle12, move12 and work at the same pivot; level 0 draws nothing"}
		"ejector":
			c["move12_full"] = clip.call("states", _run("move12_full", 8), 0.0, true)
			c["gate_open"] = clip.call("states", ["full"] + _run("gate", 3), 6.0, false)
			c["dump"] = clip.call("states", _run("dump", 10), 5.0, false, "the plate drives the load out; the heap on the ground is assets/art/g13_ejector/props, drawn by the view 6 m behind the pivot")
			c["gate_close"] = clip.call("states", _run("back", 5), 5.0, false, "plate back, gate up, then idle")
			extra["fill"] = {"sheet": "states", "frames": ["idle", "fill_1", "fill_2", "fill_3", "full"], "note": "whole pictures, 0 to 100 percent"}
		"cask":
			c["set"] = clip.call("work", _run("set", 10), 5.0, false, "the crane sets the saw robot down in front of the cab; backwards = it is taken aboard again (after shut)")
			c["out"] = clip.call("work", _run("out", 10), 5.0, false)
			c["saw"] = clip.call("work", _run("saw", 8), 8.0, true, "the long part of the job")
			for k in BLOCKS:
				c["back_" + k] = clip.call("work", _run("back_" + k, 10), 5.0, false)
				c["lift_" + k] = clip.call("work", _run("lift_" + k, 14), 5.0, false)
			c["shut"] = clip.call("work", _run("shut", 6), 5.0, false)
			extra["order"] = ["set", "out", "saw", "back_<kind>", "lift_<kind>", "shut", "set backwards"]
			extra["face_m"] = 13.6
			extra["block"] = {"sheet": "block", "draw": "the marked block in the rock, over the machine at the same pivot: marked_<kind> during set and out, held_<kind> during saw; from back_<kind> on it is in the pictures"}
	var u: Dictionary = UNITS[_u]
	var main: Dictionary = files.main
	var sheets := files.duplicate()
	sheets.erase("main")
	var roll := {"note": "pads of the tracks move with the way", "pad_m": 0.5} if u.kind == "tracked" else {"wheel_r_m": u.wheels[0][2], "deg_per_frame": 22.5, "sym": 4}
	var entry := {"anim12_unarmed": true, "facings": 8, "fw": box.size.x, "fh": box.size.y, "file": main.file, "mask": main.mask, "frames": main.frames,
		"pivot": [int(PIV.x) - box.position.x, int(PIV.y) - box.position.y],
		"g7": {"art": "G13 slice 6 (DISC-R1, IND-R1)", "class": "vehicle", "scale": "4 m/tile, 9.8 px/m", "mirror": -1, "model": "tools/art/g13_finds_vehicles.gd", "exporter": "tools/art/g13_s6_units.gd"},
		"anim61": {"v": 1, "damaged": "damaged_light", "idle12": ["idle", "idle12_1", "idle12_2"], "move12": _run("move12", 8), "move12_tile": snappedf(_move_tile(), 0.0001), "turn_l12": "turn_l12", "turn_r12": "turn_r12",
			"motion12": {"kinds": [u.kind], "ride": {"heave_m": 0.06 if u.kind == "wheeled" else 0.025, "bounces_per_cycle": 2}, "roll": roll}},
		"sheets": sheets, "clips": c, "size_m": u.size}
	if main.has("hd"):
		entry["hd"] = main.hd
	entry.merge(extra)
	var path := _dir + "manifest.json"
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	man.merge({"group": "g13_" + _u, "version": 1, "tile": [64, 32], "approved": false, "ad_pass": false, "status": STATUS, "vehicles": {id: entry}, "icons": {id: "icons/%s.png" % id}, "buildings": {}, "infantry": {}}, true)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(man, "  ", true))
	f.close()
	print("S6UNITS %s manifest fw=%d fh=%d" % [_u, box.size.x, box.size.y])
