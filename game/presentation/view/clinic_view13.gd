extends RefCounted
## G13 slice 3 LIFE-03a: how a clinic wing (template "clinic", 4 x 3 tiles, dug behind the hall's north or west wall) is drawn in the bunker view.
## The art is cut by tools/art/g13_life_clinic_export.gd (assets/art/g13_life/clinic/) in the life floors' format; life_view13.gd loads, keeps and drops it:
## a wing is one more entry of its facts, keyed "entrance id/floor id#work id". The view only reads; `pulse` asks the sim between two steps.
##   look    Life13.modules: run -> work (quiet while nobody is ill, input without medicine), no_crew, no_power, damaged, off; fitting -> build1..3
##   crewN   a medic stands and works only while post N is filled        store   the cabinet, 5 steps of the bunker's medicine (life_view13 step)
##   doorn / doorw   the doorway on the side of the hall; drawn when the hall or a dug passage lies behind it
##   rockx / rocky   the rock above the cladding in the look's light; drawn where the view draws the full rock wall

const Life = preload("res://presentation/view/life_view13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")

const TYPE := "clinic"
const LOOK_OF := {"no_crew": "nocrew", "no_power": "power", "off": "off", "damaged": "damaged"}
const DOOR := {"n": [Vector2i(2, 2), Vector2i(0, 1)], "w": [Vector2i(3, 1), Vector2i(1, 0)]}   # side -> [the door's tile in the wing, the way out]

static var _asked := {}            # entrance id -> tick of the last question


## Is this dig work a clinic whose picture stands in the view (being fitted out, or finished)?
static func uses(work: Dictionary) -> bool:
	return String(work.get("kind", "")) == "wing" and String(work.get("template", "")) == TYPE and String(work.get("state", "")) in ["fitting", "done"] \
			and not Life.manifest(TYPE).is_empty()


## The hall wall the wing lies behind: "n" (the hall's y = 0) or "w" (its x = 0).
static func side(work: Dictionary) -> String:
	return "w" if (work.origin as Vector2i).x < 0 else "n"


# ---------------------------------------------------------------- reading the simulation
## Once a frame, before life_view13's own pulse (which moves the loading on): asks once a tick, wants the pictures of every clinic of this bunker.
static func pulse(w, e: Dictionary, free: bool) -> void:
	if w == null or e.is_empty() or not Life13.on(w):
		return
	var keys: Array = []
	for floor in e.get("understrike_floors", []):
		for work in floor.get("works", []):
			if uses(work):
				keys.append(_key(e, floor, work))
	if free and (int(_asked.get(int(e.id), -1)) != int(w.tick) and not keys.is_empty() or keys.any(func(k): return not Life._facts.has(k))):
		_asked[int(e.id)] = int(w.tick)
		read(w, e)
	for k in keys:
		if Life._facts.has(k):
			Life._want(Life._look_key(Life._facts[k]))


static func read(w, e: Dictionary) -> void:
	var mods: Array = Life13.modules(w, e, People13.record(w, int(e.id)))
	var held: int = Life13.level(w, e, "medicine")
	var store := Life.step(held, Stock13.capacity(w, e, "medicine"))
	var ill := int(Life13.record(w, int(e.id)).get("sick", 0)) > 0
	var now := {}
	for i in e.understrike_floors.size():
		var floor: Dictionary = e.understrike_floors[i]
		var rows: Array = mods.filter(func(m): return int(m.floor) == i + 1 and String(m.type) == TYPE)   # in the order of the floor's works
		for work in floor.get("works", []):
			if not uses(work):
				continue
			var f := {"type": TYPE, "look": "", "posts": [], "store": store, "storew": 0}
			if String(work.state) == "fitting":
				f.look = "build%d" % build_stage(work)
				f.store = 0
			else:
				var m: Dictionary = rows.pop_front()
				f.look = String(LOOK_OF.get(String(m.state), "input" if held <= 0 else ("work" if ill else "quiet")))
				for p in m.posts:
					for k in int(p.crew):
						f.posts.append(k < int(p.filled))
			now[_key(e, floor, work)] = f
	for k in Life._facts.keys():      # a wing given up while the view is open
		if String(k).begins_with("%d/" % int(e.id)) and String(k).contains("#") and not now.has(k):
			Life._facts.erase(k)
			Life._shown.erase(k)
	Life._facts.merge(now, true)


## 1..3: the build picture for the share of the fitting-out done.
static func build_stage(work: Dictionary) -> int:
	var total := maxi(1, int(Works.template_def(TYPE).fit_ticks))
	return clampi((total - int(work.get("fit_ticks", total))) * 3 / total + 1, 1, 3)


static func _key(e: Dictionary, floor: Dictionary, work: Dictionary) -> String:
	return "%d/%d#%d" % [int(e.get("id", -1)), int(floor.get("id", -1)), int(work.get("id", -1))]


static func facts(e: Dictionary, floor: Dictionary, work: Dictionary) -> Dictionary:
	return Life._facts.get(_key(e, floor, work), {})


# ---------------------------------------------------------------- drawing
## The picture to draw now: the look once it is whole, else the one shown before. {} = none yet.
static func picture(e: Dictionary, floor: Dictionary, work: Dictionary) -> Dictionary:
	var f := facts(e, floor, work)
	if f.is_empty():
		return {}
	var k := _key(e, floor, work)
	var key := Life._look_key(f)
	Life._want(key)
	if String(Life._looks[key].state) == "ready":
		Life._shown[k] = key
	elif not Life._shown.has(k) or String(Life._looks.get(Life._shown[k], {}).get("state", "")) != "ready":
		return {}
	return Life._looks[Life._shown[k]]


## Is the doorway open to the hall or to a dug passage?
static func has_door(work: Dictionary, open: Dictionary) -> bool:
	var d: Array = DOOR[side(work)]
	var out: Vector2i = (work.origin as Vector2i) + d[0] + d[1]
	return Works.is_hall(out) or open.has(out)


## [[band, layer, frame, order]] of a wing: life_view13's parts, the doorway, and the rock walls the view shows in full ("x", "y").
static func parts(pic: Dictionary, f: Dictionary, t: float, door: String, rock: Array) -> Array:
	var out: Array = Life.parts(pic.layers, f, t)
	var more: Array = rock.map(func(s): return ["rock" + String(s), -2.0 if String(s) == "x" else -1.0])      # the side wall stands before the corner
	if door != "":
		more.append(["door" + door, 0.5])
	for m in more:
		for b in pic.layers.get(m[0], {"bands": {}}).bands:
			out.append([int(b), m[0], 0, m[1]])
	out.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[3] < b[3]))
	return out


## The clinic wing under `at` (a point of the floor view, iso pixels), by its footprint: its work id, -1 for none.
static func pick(v, at: Vector2) -> int:
	var c: Vector2 = v.cell_of(at)
	for work in v.current_floor().get("works", []):
		if String(work.get("kind", "")) == "wing" and String(work.get("template", "")) == TYPE and Works.rect_of(work).has_point(Vector2i(floori(c.x), floori(c.y))):
			return int(work.id)
	return -1


## The edge of the picked clinic on the floor.
static func _outline(ci: CanvasItem, v, work: Dictionary) -> void:
	var r: Rect2i = Works.rect_of(work)
	var pts := PackedVector2Array()
	for c in [r.position, Vector2i(r.end.x, r.position.y), r.end, Vector2i(r.position.x, r.end.y), r.position]:
		pts.append(v.iso(c.x, c.y))
	ci.draw_polyline(pts, Color(0.45, 1.0, 0.55, 0.95), 2.0)


## The floor pass: the wings' floors, below every unit. v = the UnderFloorView, ci = its floor layer.
static func draw_ground(ci: CanvasItem, v, floor: Dictionary, e: Dictionary, t: float) -> void:
	for work in floor.get("works", []):
		var pic: Dictionary = picture(e, floor, work) if uses(work) else {}
		if pic.is_empty():
			continue
		var o: Array = Life.manifest(TYPE).origin
		ci.draw_set_transform(v.iso(work.origin.x, work.origin.y))
		ci.draw_texture(pic.pages[0], -Vector2(float(o[0]), float(o[1])), Life._tint(floor))
		for part in parts(pic, facts(e, floor, work), t, side(work) if has_door(work, v._dig.open) else "", []):
			if part[0] < 0:
				Life._draw_part(ci, pic, part, Life._tint(floor))
		ci.draw_set_transform(Vector2.ZERO)
	for work in floor.get("works", []):
		if int(work.get("id", -1)) == int(v.picked_work):
			_outline(ci, v, work)


## The sorted pass of one wing: one item a band, keyed by the middle of the band in the floor's own x + y.
static func items(ci: CanvasItem, v, floor: Dictionary, e: Dictionary, work: Dictionary, t: float) -> Array:
	var out: Array = []
	var pic := picture(e, floor, work)
	if pic.is_empty():
		return out
	var o: Vector2i = work.origin
	for part in parts(pic, facts(e, floor, work), t, side(work) if has_door(work, v._dig.open) else "", full_walls(v, work)):
		if part[0] >= 0:
			var at := -0.55 if String(part[1]).begins_with("rock") else 0.5      # just after the view's own rock wall of that tile
			out.append([float(o.x + o.y + int(part[0])) + at + 0.001 * float(part[3]), _part_at.bind(ci, v.iso(o.x, o.y), pic, part, Life._tint(floor))])
	for c in front(work):
		if not (c + (Vector2i(-1, 0) if side(work) == "w" else Vector2i(0, -1)) in work.doors):
			out.append([float(c.x + c.y) + 0.6, v._sprite.bind("part_y" if side(work) == "w" else "part_x", Vector2(c), 0.0, v._dim(floor))])
	return out


## The hall tiles along a wing that stands against the hall wall. The low wall there is drawn once more after the wing's furniture and people (a full
## floor's picture has no low wall at all), and before whoever stands in the hall.
static func front(work: Dictionary) -> Array:
	var o: Vector2i = work.origin
	var s: Vector2i = work.size
	if side(work) == "w":
		return range(s.y).map(func(i): return Vector2i(0, o.y + i)) if o.x + s.x == 0 else []
	return range(s.x).map(func(i): return Vector2i(o.x + i, 0)) if o.y + s.y == 0 else []


static func _part_at(ci: CanvasItem, at: Vector2, pic: Dictionary, part: Array, mod: Color) -> void:
	ci.draw_set_transform(at)
	Life._draw_part(ci, pic, part, mod)
	ci.draw_set_transform(Vector2.ZERO)


## Which back walls the view draws as full rock along the whole wing (the rule of its _dig_objects).
static func full_walls(v, work: Dictionary) -> Array:
	var o: Vector2i = work.origin
	var s: Vector2i = work.size
	var bare := func(c: Vector2i) -> bool: return not v._seen(c) and not v._dig.cut.has(c) and not Works.is_hall(c)
	var out: Array = []
	if range(s.x).all(func(x): return bare.call(o + Vector2i(x, -1))):
		out.append("x")
	if range(s.y).all(func(y): return bare.call(o + Vector2i(-1, y))):
		out.append("y")
	return out
