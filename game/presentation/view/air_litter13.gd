extends RefCounted
## G13 slice 5 (AIR-06): the litter teams of a Seraph on the ground and its two guards. The simulation says who is fetched and how far each team is
## (air_seraph13.gd: litters, on the ground at a hospital only the ticks left); here they walk that way, out of the side door, down its ramp, to the man, and back with
## him, so that the group on the ground gets smaller one by one. The figures are those of the approved "load" clip (tools/art/g13_air_litter.gd). Reads only.

const ViewUtil = preload("res://presentation/view/view_util.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const FILE := "litter/litter%s.png"
const CABIN := Vector2(0.65, -0.5)     # tiles ahead of its middle and to its right: inside the left door, where a team is first seen
const RAMP := Vector2(0.65, -1.0)      # the foot of the door's ramp
const HULL := Vector2(3.6, 1.3)        # half its length and width with a little room: a team walks round it, not through
const SILL := [2.42, 3.57, 0.8]        # the ramp in the approved model: metres from the centre line to its top and to its foot, and how high the top is
const SHORT := 0.45                    # tiles the team stops before the man
const GUARDS := [[Vector2(3.125, -1.5), -0.4], [Vector2(-3.625, -1.25), PI + 0.4]]   # as in the approved clip
const AT_HOSPITAL := 3.2               # tiles from the ramp to where the hospital's people take a stretcher over
const STEPS := 5.0                     # walk frames a tile

var air                          # air_surface13.gd
var man: Dictionary = {}


func _init(surface = null) -> void:
	air = surface


## The teams of a Seraph that stands on the ground, as this tick has them: [{leg, to, left, total}]. At a hospital two teams carry out what it brought.
static func teams(w, c: Dictionary) -> Array:
	match String(c.get("leg", "")) if String(c.act) == "mission" else "":
		"board":
			return (c.get("litters", []) as Array).map(func(L): return {"leg": String(L.leg), "to": Vector2(L.to), "left": int(L.t), "total": int(L.total)})
		"out":
			var med: Dictionary = w.entities.get(int(c.get("med", -1)), {})
			var all := maxi(2, int(C5.craft("seraph").unload))
			var out: Array = []
			for i in 2:   # out with him in the first half of the time, back with the empty stretcher in the second; the other team half a turn later
				var at := posmod(int(c.t) + i * all / 4, all)
				out.append({"leg": "bring" if at >= all / 2 else "back", "to": Vector2(med.pos) if not med.is_empty() else Vector2.INF, "left": at % (all / 2), "total": all / 2})
			return out
	return []


static func right(yaw: float) -> Vector2:
	return Vector2.from_angle(yaw + PI / 2.0)


## The way from the door to `to` for an aircraft at `pos`: straight when it lies on the door's side, else round its nose or tail.
static func way(pos: Vector2, yaw: float, to: Vector2) -> PackedVector2Array:
	var x := Vector2.from_angle(yaw)
	var y := right(yaw)
	var out := PackedVector2Array([pos + x * CABIN.x + y * CABIN.y, pos + x * RAMP.x + y * RAMP.y])
	var q := Vector2((to - pos).dot(x), (to - pos).dot(y))
	if q.y > -HULL.y and absf(q.x) < HULL.x or q.y > 0.0:
		var end := HULL.x if q.x >= 0.0 else -HULL.x
		out.append(pos + x * end - y * HULL.y)
		if q.y > 0.0:
			out.append(pos + x * end + y * HULL.y)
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
static func team(L: Dictionary, pos: Vector2, yaw: float, u: float) -> Dictionary:
	var done := clampf(1.0 - (float(L.left) + 1.0 - u) / float(maxi(1, int(L.total))), 0.0, 1.0)
	var to: Vector2 = L.to
	if String(L.leg) in ["bring", "back"]:
		var ramp := pos + Vector2.from_angle(yaw) * RAMP.x + right(yaw) * RAMP.y
		to = ramp - right(yaw) * AT_HOSPITAL if to == Vector2.INF else ramp + (to - ramp).limit_length(AT_HOSPITAL)
	var back: bool = String(L.leg) in ["in", "back"]
	var at := along(way(pos, yaw, to), 1.0 if L.leg == "lift" else (1.0 - done if back else done))
	var side := absf(((at[0] as Vector2) - pos).dot(right(yaw))) * 4.0
	var frame := "lay_0" if L.leg == "lift" else "%s_%d" % ["full" if String(L.leg) in ["in", "bring"] else "empty", int(float(at[2]) * STEPS) % 6]
	if L.leg != "lift" and back:
		frame = "%s_%d" % [frame.get_slice("_", 0), 5 - int(frame.get_slice("_", 1))]
	return {"pos": at[0], "yaw": float(at[1]) + (PI if back else 0.0), "frame": frame, "up": SILL[2] * clampf((SILL[1] - side) / (SILL[1] - SILL[0]), 0.0, 1.0) if side < SILL[1] else 0.0,
		"a": smoothstep(2.0, 2.8, side)}


## Into the entity layer's list, beside the aircraft: whoever is on the far side of the hull is behind it.
func push(el, c: Dictionary, sp: Vector2, z: float, mod: Color, u: float) -> void:
	if man.is_empty():
		man = air._json("litter/litter.json")
	var yaw := float(c.yaw)
	for L in c.teams:
		var q := team(L, c.pos, yaw, u)
		_one(el, c, sp, z, mod, q)
	for g in GUARDS:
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
