extends RefCounted
## G13 slice 5 (AIR-06): the litter teams of a Seraph on the ground and its two guards, and the one team of a Gryphon that takes wounded along. The simulation says
## who is fetched and how far each team is (air_seraph13.gd: litters, on the ground at a hospital only the ticks left); here they walk that way, out of the side door
## or the tail, down the ramp, to the man, and back with him, so that the group on the ground gets smaller one by one. The figures are those of the approved "load"
## clip (tools/art/g13_air_litter.gd). Reads only.

const ViewUtil = preload("res://presentation/view/view_util.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const FILE := "litter/litter%s.png"
## Where their door is. turn: the way out of it, from the nose; the rest in tiles from the middle, y out of the door and x along its wall (of a Seraph: to its tail).
## cabin: inside, where a team is first seen; ramp: the ramp's foot; hull: the ground it takes (under a Gryphon's high tail one can walk); side, near, far: the corners
## a team goes round when the hull is in its way, on the door's side and on the other. sill: the ramp in the approved model: metres from the middle to its top and to its foot, and how high the top is.
const DOORS := {
	"seraph": {"turn": -PI / 2.0, "cabin": Vector2(-0.65, 0.5), "ramp": Vector2(-0.65, 1.0), "hull": Rect2(-3.0, -0.95, 6.0, 1.9), "side": 3.6, "near": 1.3, "far": 1.3, "sill": [2.42, 3.57, 0.8]},
	"gryphon": {"turn": PI, "cabin": Vector2(0.0, 1.0), "ramp": Vector2(0.0, 1.95), "hull": Rect2(-1.2, -2.5, 2.4, 4.4), "side": 1.6, "near": 2.2, "far": 2.95, "sill": [4.5, 7.62, 0.7]}}
const SHORT := 0.45                    # tiles the team stops before the man
const GUARDS := [[Vector2(3.125, -1.5), -0.4], [Vector2(-3.625, -1.25), PI + 0.4]]   # as in the approved clip
const AT_HOSPITAL := 3.2               # tiles from the ramp to where the hospital's people take a stretcher over
const STEPS := 5.0                     # walk frames a tile

var air                          # air_surface13.gd
var man: Dictionary = {}


func _init(surface = null) -> void:
	air = surface


## A Seraph, or a Gryphon on its way to wounded or with them.
static func needed(c: Dictionary) -> bool:
	return String(c.type) == "seraph" or String(c.type) == "gryphon" and String((c.mission as Dictionary).get("kind", "")) in ["extract", "deliver"]


## The teams of an aircraft that stands on the ground, as this tick has them: [{leg, to, left, total}]. At a hospital they carry out what it brought.
static func teams(w, c: Dictionary) -> Array:
	match String(c.get("leg", "")) if String(c.act) == "mission" else "":
		"board":
			return (c.get("litters", []) as Array).map(func(L): return {"leg": String(L.leg), "to": Vector2(L.to), "left": int(L.t), "total": int(L.total)})
		"out" when String(c.mission.kind) in ["medevac", "deliver"]:   # else a Gryphon's troops get off
			var med: Dictionary = w.entities.get(int(c.get("med", -1)), {})
			var T: Dictionary = C5.craft(String(c.type))
			var all := maxi(2, int(T.unload))
			var out: Array = []
			for i in int(T.teams):   # out with him in the first half of the time, back with the empty stretcher in the second; the other team half a turn later
				var at := posmod(int(c.t) + i * all / 4, all)
				out.append({"leg": "bring" if at >= all / 2 else "back", "to": Vector2(med.pos) if not med.is_empty() else Vector2.INF, "left": at % (all / 2), "total": all / 2})
			return out
	return []


static func right(yaw: float) -> Vector2:
	return Vector2.from_angle(yaw + PI / 2.0)


## A place of DOORS on the map: x along the door's wall, y out of the door.
static func spot(d: Dictionary, pos: Vector2, yaw: float, q: Vector2) -> Vector2:
	return pos + q.rotated(yaw + float(d.turn) - PI / 2.0)


## Whether the hull is in the way between two places of its own ground (as in DOORS).
static func blocked(d: Dictionary, a: Vector2, b: Vector2) -> bool:
	var h: Rect2 = d.hull
	return AABB(Vector3(h.position.x, h.position.y, -1.0), Vector3(h.size.x, h.size.y, 2.0)).intersects_segment(Vector3(a.x, a.y, 0.0), Vector3(b.x, b.y, 0.0)) != null


## The way from the door to `to` for an aircraft at `pos`: straight when nothing is in the way, else round the corner of the hull, or two.
static func way(d: Dictionary, pos: Vector2, yaw: float, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array([spot(d, pos, yaw, d.cabin), spot(d, pos, yaw, d.ramp)])
	var q := (to - pos).rotated(PI / 2.0 - yaw - float(d.turn))
	if blocked(d, d.ramp, q):
		var end := float(d.side) if q.x >= 0.0 else -float(d.side)
		out.append(spot(d, pos, yaw, Vector2(end, float(d.near))))
		if blocked(d, Vector2(end, float(d.near)), q):
			out.append(spot(d, pos, yaw, Vector2(end, -float(d.far))))
	var last := out[-1]
	out.append(to - (to - last).limit_length(SHORT))
	return out


## The point `k` of the way along, and the direction there.
static func along(path: PackedVector2Array, k: float) -> Array:
	var all := 0.0
	for i in path.size() - 1:
		all += path[i].distance_to(path[i + 1])
	var left := clampf(k, 0.0, 1.0) * all
	for i in path.size() - 1:
		var d := path[i].distance_to(path[i + 1])
		if left <= d and d > 0.0 or i == path.size() - 2:
			return [path[i].lerp(path[i + 1], left / d if d > 0.0 else 1.0), (path[i + 1] - path[i]).angle(), clampf(k, 0.0, 1.0) * all]
		left -= d
	return [path[0], 0.0, 0.0]


## What to draw of one team, `u` of the way through this tick: {pos, yaw, frame, up (metres on the ramp), a (opacity)}.
static func team(L: Dictionary, pos: Vector2, yaw: float, u: float, type := "seraph") -> Dictionary:
	var d: Dictionary = DOORS[type]
	var done := clampf(1.0 - (float(L.left) + 1.0 - u) / float(maxi(1, int(L.total))), 0.0, 1.0)
	var to: Vector2 = L.to
	if String(L.leg) in ["bring", "back"]:
		var ramp := spot(d, pos, yaw, d.ramp)
		to = ramp + Vector2.from_angle(yaw + float(d.turn)) * AT_HOSPITAL if to == Vector2.INF else ramp + (to - ramp).limit_length(AT_HOSPITAL)
	var back: bool = String(L.leg) in ["in", "back"]
	var at := along(way(d, pos, yaw, to), 1.0 if L.leg == "lift" else (1.0 - done if back else done))
	var sill: Array = d.sill
	var out := (float((d.cabin as Vector2).y) + float(at[2])) * 4.0 if float(at[2]) < (d.cabin as Vector2).distance_to(d.ramp) else INF   # metres from the middle, on the ramp
	var frame := "lay_0" if L.leg == "lift" else "%s_%d" % ["full" if String(L.leg) in ["in", "bring"] else "empty", int(float(at[2]) * STEPS) % 6]
	if L.leg != "lift" and back:
		frame = "%s_%d" % [frame.get_slice("_", 0), 5 - int(frame.get_slice("_", 1))]
	return {"pos": at[0], "yaw": float(at[1]) + (PI if back else 0.0), "frame": frame, "up": float(sill[2]) * clampf((float(sill[1]) - out) / (float(sill[1]) - float(sill[0])), 0.0, 1.0) if out < float(sill[1]) else 0.0,
		"a": smoothstep(float(sill[0]) - 0.42, float(sill[0]) + 0.38, out)}


## Into the entity layer's list, beside the aircraft: whoever is on the far side of the hull is behind it.
func push(el, c: Dictionary, sp: Vector2, z: float, mod: Color, u: float) -> void:
	if man.is_empty():
		man = air._json("litter/litter.json")
	var yaw := float(c.yaw)
	for L in c.teams:
		var q := team(L, c.pos, yaw, u, String(c.type))
		_one(el, c, sp, z, mod, q)
	for g in GUARDS if String(c.type) == "seraph" else []:
		var x := Vector2.from_angle(yaw)
		_one(el, c, sp, z, mod, {"pos": c.pos + x * (g[0] as Vector2).x + right(yaw) * (g[0] as Vector2).y, "yaw": yaw + float(g[1]), "frame": "guard", "up": 0.0, "a": 1.0})


func _one(el, c: Dictionary, sp: Vector2, z: float, mod: Color, q: Dictionary) -> void:
	var g: Vector2 = sp + ViewUtil.iso(q.pos) - ViewUtil.iso(c.pos)
	var over := g.y >= sp.y
	var row := posmod(roundi(float(q.yaw) / TAU * 16.0) - posmod(ViewUtil.view_facing, 4) * 4, 16)
	air._item(el, 0, maxf(g.y, sp.y + 2.0) if over else minf(g.y, sp.y - 1.0), _draw.bind((man.frames as Array).find(q.frame), row, 2 if z > 1.0 else 1, g - Vector2(0, float(q.up) * 10.0), Color(mod, mod.a * float(q.a))))


func _draw(ci: CanvasItem, col: int, row: int, k: int, at_px: Vector2, mod: Color) -> void:
	var tex: Texture2D = air._picture(FILE % ("@2x" if k == 2 else ""))
	if tex != null and mod.a > 0.0:
		var size := Vector2(man.fw, man.fh)
		ci.draw_texture_rect_region(tex, Rect2((at_px - Vector2(man.pivot[0], man.pivot[1])).round(), size), Rect2(Vector2(col, row) * size * k, size * k), mod)
