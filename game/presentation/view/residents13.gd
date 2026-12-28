extends RefCounted
## G13 slice 3 POP-02: the residents on the open bunker floor, up to 60 of them. Who is here and what they do is Day13.floor_view, read between two sim
## steps; nothing here is written to the simulation, asked of it or saved. This file only gives each of them a body: where they walk, sit, sleep and work.
##   A person      = a look (assets/art/g13_life/residents/, one sheet) and a list of steps: walk a polyline, play a clip once, stay in a loop.
##   A place (spot)= a berth, seat or post from the floor's manifest, or a camp bed / a free tile on floors without quarters. One person each.
##   Nobody pops   : a meal lasts 10 s and a floor is 80 m long, so people come up the stairs before they are due and walk out after they are done. Those
##                   carry `extra` (listed on this floor a little later or earlier); everyone Day13 lists is drawn. Never more than 60 together: when it
##                   is full of people walking out, the next ones come up the stairs as those have gone.
##   Life floors   : a filled post has its painted worker already; that worker stands for the resident (a click rectangle, no second figure).
##   In front of / behind furniture: on a life floor the pixels of a person behind a nearer surface are left out (depth/<type>.png, SHADER); on other
##                   floors the view's own sorting does it.

const Day13 = preload("res://sim/systems/day13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Life = preload("res://presentation/view/life_view13.gd")
const Clinic13 = preload("res://presentation/view/clinic_view13.gd")

const DIR := "res://assets/art/g13_life/residents/"
const LIMIT := C3.DAY_OPEN
const TPS := 20.0                 # ticks a second at normal speed
const PX_M := 9.8                 # screen px of a metre of height
const TILE_M := 4.0
const SPEED := {"adult": 1.4, "elder": 1.0, "child": 1.2}      # m/s; hurrying (to work, in an evacuation) 1.3 times that
const HURRY := 1.3
const RUN_MS := 2.6               # children at play
const ASK_TICKS := 5              # Day13 is asked again this often (and at every change of the day plan)
const BRIDGE := 400               # ticks: someone listed here again within this time stays instead of walking out and back in
const LEAD_MAX := 1200            # ticks before they are due that people may come up the stairs
const STAIR_DOOR := Vector2(0.6, 9.45)      # the main stairwell: rails north and east, people step in from the west
const STAIR_TOP := Vector2(1.5, 9.4)
const STAIR_FOOT := Vector2(1.6, 11.2)      # going down to the south, here out of sight under the edge of the floor
const STAIR_DROP := 2.5           # metres
const FACES := [6, 2, 0, 4]       # the manifests' looks: north, south, east, west -> sheet rows
const JOB_LOOK := {"filter_operator": "water", "membrane_technician": "water", "water_chemist": "water", "pump_fitter": "water", "control_operator": "water",
	"compounder": "medicine", "fermentation_tech": "medicine", "granulator_operator": "medicine", "press_operator": "medicine", "medicine_packer": "medicine",
	"qc_analyst": "medicine", "grower": "growing", "seeder": "growing", "harvester": "growing", "nutrient_technician": "growing", "crop_packer": "growing",
	"engineer": "engineer", "technician": "engineer", "mechanic": "mechanic", "porter": "porter", "steward": "kitchen", "medic": "medic"}
## The play mats and the places on them: [x, y, row]; way = a tile people can walk to.
const MATS := {"commons": {"way": Vector2(18.5, 4.5), "at": [[18.5, 4.24, 6], [18.02, 3.99, 0], [17.8, 3.7, 1], [18.45, 3.75, 2]]},
	"residential": {"way": Vector2(5.5, 13.4), "at": [[5.1, 12.75, 0], [5.6, 12.45, 2], [4.75, 13.1, 1], [5.95, 12.95, 4], [5.35, 13.35, 6]]}}
const TINT := {"power": Color(0.50, 0.53, 0.62), "idle": Color(0.62, 0.66, 0.78), "damaged": Color(0.92, 0.74, 0.70), "input": Color(0.92, 0.84, 0.72), "nocrew": Color(0.60, 0.64, 0.78)}
const SHADER := "shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : filter_nearest, repeat_disable;
uniform vec2 origin;
varying flat float key;
varying vec2 at;
void vertex() {
	key = -1.0;
	if (COLOR.a > 3.0) { key = COLOR.a - 4.0; COLOR.a = 1.0; }
	at = VERTEX;
}
void fragment() {
	if (key >= 0.0 && texture(scene, (at + origin) / vec2(textureSize(scene, 0))).r * 255.0 / 7.0 > key) { COLOR.a = 0.0; }
}"

static var threaded := true       # tests: false loads at once
static var _man := {}
static var _sheets := {}          # look -> {job, tex, rects [row][frame] = [Rect2, offset]}
static var _done := {}
static var _lock := Mutex.new()
static var _depth := {}           # life floor type -> texture
static var _shader: Shader

var people := {}                  # resident id -> actor (see _new)
var drawn: Array = []             # residents_drawn(): [{id, rect}] back to front
var listed: Array = []            # the rows of the last Day13.floor_view, what is drawn is measured against
var painted := {}                 # resident id -> post number of the painted worker standing for them
var clock := -1.0                 # sim ticks, smooth between two steps
var _view = null
var _key := ""
var _segs := {}                   # start tick of a stretch of the day -> {id: row} listed on this floor then
var _next_seg := 0
var _turns := 0                   # people given a new goal in this reading
var _asked := -1
var _seg_now := -1
var _grid := {}                   # cell -> [neighbour cells]
var _grid_sig := ""
var _fields := {}                 # goal cell -> {cell: next cell}
var _fine := AStarGrid2D.new()    # the same ways in eighths of a tile, round the furniture (plan/<type>.png)
var _spots := {}                  # kind -> [spot]
var _needs := {}                  # "id/goal" -> ticks from the stairs to the place
var _taken := {}                  # spot key -> resident id
var _mat: ShaderMaterial
var _t := 0.0


# ---------------------------------------------------------------- art
static func manifest() -> Dictionary:
	if _man.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DIR + "manifest.json"))
		_man = parsed if parsed is Dictionary else {"vehicles": {}, "clips": {}}
	return _man


## The sheet of a look, cut to its figures and packed ({} until it is there). Decoding runs on a worker thread, one texture a call goes to the card.
static func sheet(look: String) -> Dictionary:
	if not _sheets.has(look):
		_sheets[look] = {"job": WorkerThreadPool.add_task(_cut.bind(look, manifest().vehicles[look]), false, "resident") if threaded else -1}
		if not threaded:
			_cut(look, manifest().vehicles[look])
	var s: Dictionary = _sheets[look]
	if s.has("tex"):
		return s
	if int(s.job) >= 0:
		if not WorkerThreadPool.is_task_completed(int(s.job)):
			return {}
		WorkerThreadPool.wait_for_task_completion(int(s.job))
		s.job = -1
	_lock.lock()
	var d: Dictionary = _done.get(look, {})
	_done.erase(look)
	_lock.unlock()
	s["tex"] = ImageTexture.create_from_image(d.image)
	s["rects"] = d.rects
	return s


static func _cut(look: String, e: Dictionary) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(DIR + String(e.file)))
	var fw := int(e.fw)
	var fh := int(e.fh)
	var piv := Vector2(e.pivot[0], e.pivot[1])
	var n: int = (e.frames as Array).size()
	var cells: Array = []
	var w := 512
	var x := 0
	var y := 0
	var high := 0
	for k in 8:
		var row: Array = []
		for f in n:
			var u := img.get_region(Rect2i(f * fw, k * fh, fw, fh)).get_used_rect()
			if x + u.size.x > w:
				x = 0
				y += high
				high = 0
			row.append([Rect2(x, y, u.size.x, u.size.y), Vector2(u.position) - piv])
			x += u.size.x
			high = maxi(high, u.size.y)
		cells.append(row)
	var out := Image.create(w, y + high, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	for k in 8:
		for f in n:
			var r: Array = cells[k][f]
			out.blit_rect(img, Rect2i(Vector2i((r[1] as Vector2) + piv) + Vector2i(f * fw, k * fh), Vector2i(r[0].size)), Vector2i(r[0].position))
	_lock.lock()
	_done[look] = {"image": out, "rects": cells}
	_lock.unlock()


## Which sheet a resident wears: the clothes of the job, else of the age; the same person always the same one.
static func look_of(row: Dictionary) -> String:
	var id := int(row.id)
	var job := String(row.job)
	if JOB_LOOK.has(job):
		return "teacher_0" if job == "steward" and id % 4 == 3 else "%s_%d" % [JOB_LOOK[job], id % 2]
	match String(row.band):
		"child": return "child_%d" % (id % 5)
		"elder": return "elder_%d" % (id % 4)
	return "adult_%d" % (id % 8)


## The bunker view closed: lets the pictures go.
func leave() -> void:
	_reset("")
	for l in _sheets:
		if int(_sheets[l].get("job", -1)) >= 0:
			WorkerThreadPool.wait_for_task_completion(int(_sheets[l].job))
	_sheets.clear()
	_done.clear()
	_depth.clear()
	if _view != null and is_instance_valid(_view) and _view.material == _mat:
		_view.material = null
	_view = null


func _reset(key: String) -> void:
	_key = key
	people.clear()
	drawn.clear()
	listed.clear()
	painted.clear()
	_segs.clear()
	_needs.clear()
	_taken.clear()
	_grid_sig = ""
	_asked = -1
	_seg_now = -1
	clock = -1.0


# ---------------------------------------------------------------- reading Day13
## Starts of the stretches of a day in which the same people are on a floor (the way to work changes floor half way).
static func cuts() -> Array:
	var out: Array = []
	for i in C3.DAY_PLAN.size():
		out.append(int(C3.DAY_PLAN[i][0]))
		if String(C3.DAY_PLAN[i][1]) == "way":
			out.append((int(C3.DAY_PLAN[i][0]) + int(C3.DAY_PLAN[i + 1][0])) / 2)
	return out


static func seg_at(tick: int) -> int:
	var t := tick % C3.DAY_TICKS
	var c := cuts()
	for i in range(c.size() - 1, -1, -1):
		if t >= int(c[i]):
			return i
	return 0


## Once a frame, before anything is drawn. free = no sim step runs on its thread.
func pulse(view, delta: float, free: bool) -> void:
	_view = view
	_t += delta
	var w = view.world()
	var e: Dictionary = view.entrance()
	var floor: Dictionary = view.current_floor()
	if w == null or e.is_empty() or floor.is_empty() or not Life13.on(w) or view.shown_mode() == "rooms":
		if not people.is_empty() or _key != "":
			_reset("")
		_material("")
		return
	var key := "%d/%d" % [int(e.id), int(floor.id)]
	var fresh := key != _key
	if fresh:
		if not free:
			return
		_reset(key)
	var speed: float = float(view.mv.speed) if view.mv is Object and "speed" in view.mv else 1.0
	if view.mv is Object and "paused" in view.mv and view.mv.paused:
		speed = 0.0
	var was := clock
	clock += delta * TPS * speed
	var tick := float(w.tick)
	if fresh or absf(tick - clock) > 60.0:
		if not fresh and absf(tick - clock) > 600.0 and free:   # a load or a jump: everyone is put where the day has them
			_reset(key)
			fresh = true
		clock = tick
	else:
		clock = clampf(clock, tick - 4.0, tick + 6.0)
	if free:
		_read(w, e, floor, fresh)
	var dt := clampf((clock - was) / TPS, 0.0, 1.0) if not fresh else 0.0
	while dt > 0.0:
		for id in people.keys():
			_step(people[id], minf(dt, 0.1))
		dt -= 0.1
	_material(Life.type_of(floor) if Life.uses(floor) else "")


func _read(w, e: Dictionary, floor: Dictionary, fresh: bool) -> void:
	var tick := int(w.tick)
	var seg := seg_at(tick)
	if not fresh and tick == _asked:
		return
	var going: bool = not listed.is_empty() and listed.any(func(r): return r.activity == "evacuate")
	if not fresh and seg == _seg_now and tick - _asked < ASK_TICKS and not going and tick >= _asked:
		return
	_asked = tick
	_turns = 0
	var fid := int(_view.fid)
	var c := cuts()
	for i in (c.size() if fresh else 1):
		_segs[_next_seg] = _rows(Day13.floor_view(w, fid, int(e.id), int(floor.id), tick - tick % C3.DAY_TICKS + int(c[_next_seg])))
		_next_seg = (_next_seg + 1) % c.size()
	_ways(floor)
	var v := Day13.floor_view(w, fid, int(e.id), int(floor.id))
	listed = v.get("residents", [])
	_painted(w, e, floor)
	_cast(tick, seg, fresh or _seg_now < 0)
	_seg_now = seg


static func _rows(v: Dictionary) -> Dictionary:
	var out := {}
	for r in v.get("residents", []):
		if r.activity != "evacuate":
			out[int(r.id)] = r
	return out


## Posts whose worker the floor's own picture shows: {resident id: post number}.
func _painted(w, e: Dictionary, floor: Dictionary) -> void:
	painted.clear()
	var here: Array = listed.filter(func(r): return int(r.work) == int(floor.id) and r.activity in ["work", "way"])
	if Life.uses(floor):
		var f := Life.facts(e, floor)
		var posts: Array = f.get("posts", [])
		var jobs: Array = []
		for m in Life13.modules(w, e, People13.record(w, int(e.id))):
			if int(m.floor_id) == int(floor.id):
				for p in m.posts:
					for i in int(p.crew):
						jobs.append(String(p.job))
		for r in here:
			for i in mini(posts.size(), jobs.size()):
				if posts[i] and jobs[i] == String(r.job) and not painted.values().has(i):
					painted[int(r.id)] = i
					break
	var wings := 0
	for work in floor.get("works", []):
		if Clinic13.uses(work) and String(work.state) == "done":
			wings += int(C3.WING_JOBS.clinic[1])
	for r in here:
		if String(r.job) == "medic" and wings > 0:
			painted[int(r.id)] = -1
			wings -= 1


## Gives every listed resident a body and a goal, lets those walk out who are done here and those come in who are due soon.
func _cast(tick: int, seg: int, settle: bool) -> void:
	var c := cuts()
	var day := tick % C3.DAY_TICKS
	var now := {}
	for r in listed:
		if not painted.has(int(r.id)):
			now[int(r.id)] = r
	# due here next: [ticks until then, row]
	var due := {}
	for k in range(1, c.size() + 1):
		var j := (seg + k) % c.size()
		var wait := posmod(int(c[j]) - day, C3.DAY_TICKS)
		if wait > LEAD_MAX:
			break
		var rows: Dictionary = _segs.get(j, {})
		for id in rows:
			if not now.has(id) and not due.has(id) and not _is_painted_work(rows[id]):
				due[id] = [wait, rows[id]]
	for id in people.keys():
		var a: Dictionary = people[id]
		if painted.has(id):           # the painted worker has the post: this figure leaves, and is the resident until it is gone
			a.extra = true
			_aim(a, "out")
		elif now.has(id):
			a.row = now[id]
			a.extra = false
			_aim(a, _goal(a.row))
		elif due.has(id) and int(due[id][0]) <= BRIDGE and a.goal != "out":
			a.extra = true
			_aim(a, "wash" if String(due[id][1].activity) in ["way", "free"] else _goal(due[id][1]))
		elif not (a.goal == "come" or (due.has(id) and a.extra and a.goal != "out")):
			a.extra = true
			_aim(a, "mouth" if a.goal == "queue" or a.goal == "mouth" else "out")
	var fresh_ids: Array = now.keys().filter(func(id): return not people.has(id))
	fresh_ids.sort()
	for n in fresh_ids.size():
		var id: int = fresh_ids[n]
		if n >= 4 and not settle:
			_asked = tick - ASK_TICKS   # the others in the next frames
			break
		if people.size() + painted.size() >= LIMIT and people.values().any(func(a): return a.extra):
			break                     # full: they wait on the stairs until somebody has left
		var a := _new(now[id])
		if settle or not _has_ways():
			_settle(a, _goal(a.row))
		else:
			_enter(a, _goal(a.row))
		people[id] = a
	if settle:
		_settle_walkers(day, seg, now)
	var asked := 0
	for id in due:
		if people.size() + painted.size() >= LIMIT or not _has_ways():
			break
		if people.has(id) or painted.has(id):
			continue
		var a := _new(due[id][1])
		var goal := _goal(a.row)
		var known: String = "%d/%s" % [int(id), goal]
		if not _needs.has(known):
			if asked >= 2 and not settle:         # each asks for a way: a few at a time
				_free(a)
				continue
			asked += 1
			_needs[known] = _come_ticks(a, goal)
		var need: int = _needs[known]
		if int(due[id][0]) > need:
			_free(a)
			continue
		a.extra = true
		_enter(a, goal)
		people[id] = a
		if settle:                    # the floor was opened while they were on their way
			_skip(a, float(need - int(due[id][0])) / TPS)


## A floor opened just after people left it still has them on their way to the stairs.
func _settle_walkers(day: int, seg: int, now: Dictionary) -> void:
	var c := cuts()
	var j := posmod(seg - 1, c.size())
	var gone := float(posmod(day - int(c[seg]), C3.DAY_TICKS)) / TPS
	var rows: Dictionary = _segs.get(j, {})
	for id in rows:
		if people.size() + painted.size() >= LIMIT or not _has_ways():
			return
		if now.has(id) or people.has(id) or painted.has(id) or _is_painted_work(rows[id]):
			continue
		var a := _new(rows[id])
		_settle(a, _goal(a.row))
		a.extra = true
		_aim(a, "out")
		_skip(a, gone)
		if a.steps.is_empty():
			_free(a)
		else:
			people[id] = a


## Lets a person live through `sec` seconds at once.
func _skip(a: Dictionary, sec: float) -> void:
	while sec > 0.0 and not a.steps.is_empty():
		_step(a, minf(0.25, sec), true)
		sec -= 0.25


func _is_painted_work(r: Dictionary) -> bool:
	var floor: Dictionary = _view.current_floor()
	return int(r.work) == int(floor.id) and String(r.activity) in ["work", "way"] and (Life.uses(floor) or (String(r.job) == "medic" and _has_clinic(floor)))


static func _has_clinic(floor: Dictionary) -> bool:
	return (floor.get("works", []) as Array).any(func(work): return Clinic13.uses(work) and String(work.state) == "done")


func _goal(r: Dictionary) -> String:
	match String(r.activity):
		"way":
			return "out" if int(r.floor) == int(r.home) and int(r.home) != int(r.work) else "work"
		"evacuate":
			return {"waiting": "queue", "portal": "mouth"}.get(String(r.get("phase", "")), "arrive")
	return String(r.activity)


# ---------------------------------------------------------------- the floor: ways and places
func _has_ways() -> bool:
	return _grid.has(Vector2i(0, 8)) or _grid.has(Vector2i(3, 8))


## Which tiles lead to which, as Floor11 has them for people on foot, without the tiles parked vehicles stand on; and the places of the floor.
func _ways(floor: Dictionary) -> void:
	var parked: Array = []
	for u in floor.get("vehicles", []):
		if u.has("ufp") and not u.has("uorder"):
			parked.append([(u.ufp as Vector2).snapped(Vector2(0.5, 0.5)), Trips13.half_len(u)])
	var works := 0
	for work in floor.get("works", []):
		works += int(work.done) + (1000 if String(work.state) == "done" else 0)
	var room: Dictionary = floor.get("room", {})
	var sig := "%s/%s/%d/%s/%s/%s/%s" % [room.get("type", ""), int(room.get("remaining_ticks", 0)) > 0, works, str(parked), floor.has("rear_up"), floor.has("rear_stair"), Floor11.locked(floor)]
	if sig == _grid_sig:
		return
	_grid_sig = sig
	_grid.clear()
	_fields.clear()
	var g := Floor11._grid(floor)
	var lk := Floor11.locked(floor)
	var shut := {}
	for p in parked:
		for y in range(-3, 4):
			for x in range(-3, 4):
				var cell := Vector2i(Vector2(p[0]).floor()) + Vector2i(x, y)
				if (Vector2(cell) + Vector2(0.5, 0.5)).distance_to(p[0]) < float(p[1]) * 0.8 + 0.35:
					shut[cell] = true
	var cells: Array = []
	for y in Floor11.D:
		for x in Floor11.W:
			cells.append(Vector2i(x, y))
	cells.append_array(g.open.keys())
	var ok := {}
	for cell in cells:
		if not shut.has(cell) and Floor11._enter(g, cell, false):
			ok[cell] = true
	for cell in ok:
		var next: Array = []
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if ok.has(cell + d) and Floor11._cross(g, cell, cell + d, lk):
				next.append(cell + d)
		for d in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var a: Vector2i = cell + Vector2i(d.x, 0)
			var b: Vector2i = cell + Vector2i(0, d.y)
			if next.has(a) and next.has(b) and ok.has(cell + d) and Floor11._cross(g, a, cell + d, lk) and Floor11._cross(g, b, cell + d, lk):
				next.append(cell + d)
		_grid[cell] = next
	_fine_ways(floor, ok)
	_places(floor)
	_needs.clear()
	for a in people.values():
		if a.stuck:
			_replan(a)


## The way to a tile from everywhere: {cell: the next cell toward it}.
func _field(goal: Vector2i) -> Dictionary:
	if not _fields.has(goal):
		var next := {}
		if _grid.has(goal):
			next[goal] = goal
			var queue: Array = [goal]
			var head := 0
			while head < queue.size():
				var c: Vector2i = queue[head]
				head += 1
				for n in _grid[c]:
					if not next.has(n):
						next[n] = c
						queue.append(n)
		_fields[goal] = next
	return _fields[goal]


func _near(c: Vector2i) -> Vector2i:
	if _grid.has(c):
		return c
	var best := c
	var least := INF
	for g in _grid:
		var d := Vector2(g - c).length()
		if d < least:
			least = d
			best = g
	return best


const FINE := 8

func _fine_ways(floor: Dictionary, ok: Dictionary) -> void:
	var box := Rect2i(0, 0, Floor11.W, Floor11.D)
	for cell in ok:
		box = box.expand(cell).expand(cell + Vector2i.ONE)
	_fine = AStarGrid2D.new()
	_fine.region = Rect2i(box.position * FINE, box.size * FINE)
	_fine.cell_size = Vector2.ONE / FINE
	_fine.offset = Vector2.ONE * 0.5 / FINE
	_fine.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_fine.jumping_enabled = true
	_fine.update()
	_fine.fill_solid_region(_fine.region, true)
	for cell in ok:
		_fine.fill_solid_region(Rect2i(cell * FINE, Vector2i.ONE * FINE), false)
	for cell in ok:               # a wall between two open tiles
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if ok.has(cell + d) and not _grid[cell].has(cell + d):
				_fine.fill_solid_region(Rect2i(cell * FINE + Vector2i(maxi(0, d.x), maxi(0, d.y)) * (FINE - 1), Vector2i(1 if d.x else FINE, 1 if d.y else FINE)), true)
	var type := Life.type_of(floor)
	if type != "" and Life.uses(floor) and int(floor.room.get("remaining_ticks", 0)) == 0:
		var img := Image.load_from_file(ProjectSettings.globalize_path(DIR + "plan/%s.png" % type))
		if img != null:
			var px := img.get_data()
			for i in px.size():
				if px[i] > 0:
					_fine.set_point_solid(Vector2i(i % 160, i / 160), true)
	elif "LAYOUTS" in _view:
		var room: Dictionary = floor.get("room", {})
		var key := "_unfitted" if room.is_empty() else "_building" if int(room.get("remaining_ticks", 0)) > 0 else String(room.type)
		for rec in _view.LAYOUTS.get(key, []):
			var p := Rect2(Vector2(rec[1], rec[2]), _view.FP.get(String(rec[0]), Vector2.ONE)).grow(0.05)
			_fine.fill_solid_region(Rect2i(Vector2i((p.position * FINE).floor()), Vector2i((p.size * FINE).ceil())).intersection(_fine.region), true)


func _clear(p: Vector2) -> bool:
	var c := Vector2i((p * FINE).floor())
	return _fine.is_in_boundsv(c) and not _fine.is_point_solid(c)


func _sees(a: Vector2, b: Vector2) -> bool:
	var n := int(ceilf(a.distance_to(b) * FINE * 4.0))
	for i in n + 1:
		if not _clear(a.lerp(b, float(i) / maxi(1, n))):
			return false
	return true


func _near_fine(p: Vector2) -> Vector2i:
	var c := Vector2i((p * FINE).floor())
	for r in 10:
		var best := Vector2i.MAX
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var d := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and _fine.is_in_boundsv(d) and not _fine.is_point_solid(d) and (best == Vector2i.MAX or (d - c).length_squared() < (best - c).length_squared()):
					best = d
		if best != Vector2i.MAX:
			return best
	return Vector2i.MAX


## Waypoints from a point to a point round walls and furniture; everyone keeps to a line of their own where there is room. [] = no way.
func path(from: Vector2, to: Vector2, id: int) -> Array:
	if _sees(from, to):
		return [from, to]
	var a := _near_fine(from)
	var b := _near_fine(to)
	if a == Vector2i.MAX or b == Vector2i.MAX:
		return []
	var raw := _fine.get_point_path(a, b)
	if raw.is_empty():
		return []
	var out: Array = [from]
	var i := 0
	while i < raw.size() - 1:          # cuts the corners the grid makes
		var j := raw.size() - 1
		while j > i + 1 and not _sees(raw[i], raw[j]):
			j -= 1 if j - i < 12 else (j - i) / 4
		out.append(raw[j])
		i = j
	if out.size() == 1 or (out[-1] as Vector2) != to:
		out.append(to)
	var lane := Vector2(float(id * 7 % 9 - 4), float(id * 5 % 9 - 4)) * 0.06
	for k in range(1, out.size() - 1):
		for f in [1.0, 0.5]:
			var p: Vector2 = out[k] + lane * f
			if _clear(p) and _sees(p, out[k - 1]) and _sees(p, out[k + 1]):
				out[k] = p
				break
	return out


## The floor's places by kind. A place: {key, at, z (m), row, way (point on an open tile), leg (points from the way to the place), clip kind}.
func _places(floor: Dictionary) -> void:
	_spots = {"bed": [], "table": [], "class": [], "sit": [], "wash": [], "mat": [], "post": [], "talk": [], "queue": []}
	var type := Life.type_of(floor)
	var man: Dictionary = Life.manifest(type) if type != "" and Life.uses(floor) and int(floor.room.get("remaining_ticks", 0)) == 0 else {}
	var n := 0
	for s in man.get("seats", []):
		var kind := {"canteen": "table", "classroom": "class"}.get(String(s[5]), "sit") as String
		_spots[kind].append(_seat("s%d" % n, s))
		n += 1
	for s in man.get("places", []):
		var room := String(s[5])
		_spots["wash" if room in ["washhouse", "laundry"] else "sit"].append(_seat("p%d" % n, s))
		n += 1
	var berths: Array = man.get("berths", [])
	for top in [true, false]:           # the upper berths of the cabins first: those are the ones that can be seen into
		for i in berths.size():
			var b: Array = berths[i]
			var cabin := String(b[8]).begins_with("cabin")
			if cabin != top or (top and float(b[2]) < 1.0):
				continue
			var way := Vector2(b[6], b[7])
			var stand := Vector2(b[4], b[5])
			var leg: Array = [Vector2(way.x, way.y - 0.34), Vector2(stand.x, way.y - 0.34), stand] if cabin else [stand]
			_spots.bed.append({"key": "b%d" % i, "at": Vector2(b[0], b[1]), "z": float(b[2]), "row": 2 if int(b[3]) == 0 else 0, "way": way, "leg": leg, "stand": stand})
	if MATS.has(type) and not man.is_empty():
		for m in MATS[type].at:
			_spots.mat.append({"key": "m%d" % _spots.mat.size(), "at": Vector2(m[0], m[1]), "z": 0.03, "row": int(m[2]), "way": MATS[type].way, "leg": [Vector2(m[0], m[1])]})
	_free_tiles(floor, man.is_empty())
	for i in _view._portals:
		if String(i.look) in ["service", "launch", "blocked"]:
			var out := Vector2(0, 1) if String(i.zone) == "n" else Vector2(1, 0)
			for k in 20:
				var at: Vector2 = (i.eye as Vector2) + out * (1.0 + 0.55 * (k / 5)) + out.orthogonal() * (0.5 * (k % 5 - 2))
				if _grid.has(Vector2i(at.floor())):
					_spots.queue.append({"key": "q%d" % k, "at": at, "z": 0.0, "row": 6 if String(i.zone) == "n" else 4, "way": at, "leg": [], "eye": i.eye, "in": -out})
			break


static func _seat(key: String, s: Array) -> Dictionary:
	var at := Vector2(s[0], s[1])
	var way := Vector2(s[3], s[4])
	var leg: Array = [Vector2(at.x, way.y)]
	if at.y != way.y:
		leg.append(at)
	return {"key": key, "at": at, "z": 0.0, "row": FACES[int(s[2])], "way": way, "leg": leg}


## Places on open tiles: posts at the machines, pairs who talk, camp beds along the walls of a floor without quarters.
func _free_tiles(floor: Dictionary, bare: bool) -> void:
	var bays: Array = _view.bay_points() if _view.has_method("bay_points") else []
	var seen := _field(_near(Vector2i(3, 8)))
	var tiles: Array = _grid.keys().filter(func(c):
		return seen.has(c) and Works.is_hall(c) and not (c.x < 7 and c.y < 9) and c.y != 5 and c.y != 6 \
			and not bays.any(func(b): return absf(c.x + 0.5 - b.x) < 1.8 and absf(c.y + 0.5 - b.y) < 1.6))
	tiles.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for c in tiles:
		var mid := Vector2(c) + Vector2(0.5, 0.5)
		for d in [[Vector2i(0, -1), 6], [Vector2i(-1, 0), 4]]:
			var o: Vector2i = c + d[0]
			if Works.is_hall(o) and not _grid.has(o):
				var at: Vector2 = mid + Vector2(d[0]) * 0.3
				if not _clear(at):
					continue
				_spots.post.append({"key": "w%d_%d" % [c.x, c.y], "at": at, "z": 0.0, "row": d[1], "way": at, "leg": []})
				break
	if bare:
		for y in [12, 13, 10, 8, 3, 2]:       # rows of beds with an aisle between, heads to the west
			for x in range(19, 6, -1):
				if (x + y) % 2 == 0 and tiles.has(Vector2i(x, y)) and _spots.bed.size() < LIMIT and _sees(Vector2(x + 0.25, y + 0.3), Vector2(x + 0.75, y + 0.3)):
					var at := Vector2(x + 0.5, y + 0.3)
					_spots.bed.append({"key": "c%d_%d" % [x, y], "at": at, "z": 0.45, "row": 0, "way": at + Vector2(0, 0.34), "leg": [], "stand": at + Vector2(0, 0.3), "cot": true})
	var step := 3 if tiles.size() > 60 else 2
	for i in range(0, tiles.size(), step):
		var mid := Vector2(tiles[i]) + Vector2(0.5, 0.5)
		for s in [-1.0, 1.0]:
			var at := mid + Vector2(0.14 * s, 0.05)
			if not _clear(at):
				continue
			_spots.talk.append({"key": "t%d_%d" % [i, int(s)], "at": at, "z": 0.0, "row": 0 if s < 0.0 else 4, "way": at, "leg": []})


## A free place of one of these kinds for this person, the same one again when it can be ({} = none left).
func _take(a: Dictionary, kinds: Array) -> Dictionary:
	for kind in kinds:
		var list: Array = _spots.get(kind, [])
		var n := list.size()
		var first: int = 0 if n > 0 and list[0].get("cot", false) else (int(a.row.id) * (1 if kind == "bed" else 7) + int(a.round) * 5) % n if n > 0 else 0
		for i in n:
			var s: Dictionary = list[(first + i) % n]
			if not _taken.has(s.key) and (kind == "queue" or _field(_near(Vector2i(3, 8))).has(_near(Vector2i((s.way as Vector2).floor())))):
				_taken[s.key] = int(a.row.id)
				return s.merged({"kind": kind})
	return {}


func _free(a: Dictionary) -> void:
	var s: Dictionary = a.spot
	if not s.is_empty() and _taken.get(s.key, -1) == int(a.row.id):
		_taken.erase(s.key)
	a.spot = {}


# ---------------------------------------------------------------- a person
## at (tiles), z (m), row (sheet row shown), clip / frame, steps still to do, spot, goal, out = steps that lead from the place back to its way point.
func _new(row: Dictionary) -> Dictionary:
	var look := look_of(row)
	var e: Dictionary = manifest().vehicles.get(look, {})
	return {"row": row, "look": look, "art": e, "at": STAIR_DOOR, "z": 0.0, "row_to": 0, "face": 0, "turn": 0.0, "clip": "idle12", "frame": 0, "steps": [], "spot": {}, "goal": "",
		"out": [], "extra": false, "stuck": false, "hold": 0.0, "round": 0, "stay": 0.0, "ph": float(int(row.id) * 37 % 100) / 100.0, "d": 0.0, "wait": 0.0, "fade": 1.0, "well": false}


func _pace(a: Dictionary) -> float:
	var v := float(SPEED[String(a.row.band)])
	if a.goal in ["out", "work", "queue", "mouth", "arrive", "come"]:
		v *= HURRY
	return v / TILE_M


## What this goal asks for: [kinds of place in order of liking, loops there].
func _wish(a: Dictionary, goal: String) -> Array:
	var child := String(a.row.band) == "child"
	var h := int(a.row.id) * 13 + int(a.round) * 7
	match goal:
		"sleep":
			return [["bed", "sit", "talk"], ["sleep"]]
		"meal":
			return [["table", "sit", "talk"], ["eat", "eat", "sittalk"]]
		"work":
			return [["post", "talk"], ["work_a", "work_b", "work_a", "work_c"]]
		"wash":
			return [["wash", "talk"], ["wash"]]
		"queue":
			return [["queue", "talk"], ["idle12", "talk"]]
	if child:
		var school: bool = String(Day13.plan(int(clock)).activity) in ["work", "way"]
		if school and not (_spots["class"] as Array).is_empty():
			return [["class", "mat", "talk"], ["write", "write", "hand", "sittalk"]]
		return [["mat", "talk", "sit"] if h % 3 else ["talk", "mat"], ["play"]]
	match h % 5:
		0: return [["talk", "sit", "table"], ["talk", "idle12"]]
		1: return [["sit", "table", "talk"], ["read", "sit"]]
		2: return [["table", "sit", "talk"], ["sittalk", "sit"]]
		3: return [["wash", "sit", "table", "talk"], ["wash"]]
	return [["sit", "table", "talk"], ["sittalk", "read"]]


func _aim(a: Dictionary, goal: String) -> void:
	if a.goal == goal or (a.goal == "mouth" and goal == "queue"):
		return
	a.goal = goal
	a.hold = 0.0
	if not a.steps.is_empty() and String(a.steps[0].t) == "stay":
		a.hold = 0.03 * _turns + (9.0 * float(a.ph) if goal == "out" else 0.0)      # they do not all get up in the same moment, nor look for a way in one frame
		_turns += 1
	if a.hold <= 0.0:
		_replan(a)


## Drops what can be dropped (a walk over open tiles), finishes what cannot, and goes for the goal.
func _replan(a: Dictionary) -> void:
	var keep: Array = []
	if a.steps.is_empty() or String(a.steps[0].t) == "stay":
		keep = a.out.duplicate()
	else:
		for s in a.steps:            # half way in or out of a place: that is carried through
			if String(s.t) == "walk" and bool(s.get("open", false)):
				break
			if String(s.t) == "stay":
				keep.append_array(a.out)
				break
			keep.append(s)
	var from: Vector2 = a.at
	for s in keep:
		if s.has("pts"):
			from = (s.pts as Array)[-1]
	a.steps = keep
	a.out = []
	_free(a)
	_plan(a, from)


## Appends the steps from an open point to the goal's place and the stay there.
func _plan(a: Dictionary, from: Vector2) -> void:
	var id := int(a.row.id)
	match String(a.goal):
		"out", "arrive":
			var p := path(from, STAIR_DOOR, id)
			if a.goal == "arrive" or p.is_empty():
				_plan_place(a, from, ["talk", "sit"], ["talk", "idle12"])
				return
			a.steps.append({"t": "walk", "pts": p, "open": true})
			a.steps.append({"t": "walk", "pts": [p[-1], STAIR_TOP, STAIR_FOOT], "well": true})
			return
		"mouth":
			var q: Array = _spots.queue
			if not q.is_empty():
				var eye: Vector2 = q[0].eye
				var into: Vector2 = q[0]["in"]
				var side := into.orthogonal() * (float(id % 5) - 2.0) * 0.16
				var p := path(from, eye - into * 0.6 + side, id)
				if not p.is_empty():
					a.steps.append({"t": "walk", "pts": p, "open": true})
					a.steps.append({"t": "walk", "pts": [p[-1], eye + into * 2.2 + side], "fade": true})
					return
	var w := _wish(a, String(a.goal))
	_plan_place(a, from, w[0], w[1])


func _plan_place(a: Dictionary, from: Vector2, kinds: Array, loops: Array) -> void:
	var s := _take(a, kinds)
	if s.is_empty():
		a.steps.append({"t": "stay", "loops": ["idle12"]})
		return
	a.spot = s
	var p := path(from, s.way, int(a.row.id))
	a.stuck = p.is_empty()
	if p.is_empty():                 # shut in (a door closed, a vehicle parked): waits, beside the others, until the way is free
		_free(a)
		var q := _take(a, ["queue"])
		p = path(from, q.way, int(a.row.id)) if not q.is_empty() else []
		if not p.is_empty():
			a.spot = q
			a.steps.append({"t": "walk", "pts": p, "open": true})
			a.steps.append({"t": "stay", "loops": ["idle12", "talk"], "row": q.row})
			return
		if not q.is_empty():
			a.spot = q
			_free(a)
		a.steps.append({"t": "stay", "loops": ["idle12"]})
		return
	a.steps.append({"t": "walk", "pts": p, "open": true})
	var inn := _way_in(a, s, loops)
	a.steps.append_array(inn[0])
	a.steps.append({"t": "stay", "loops": inn[2], "row": inn[3]})
	a.out = inn[1]


## [steps from the way point into the place, steps back out, loops there, row]
func _way_in(a: Dictionary, s: Dictionary, loops: Array) -> Array:
	var inn: Array = []
	var out: Array = []
	var leg: Array = [s.way] + (s.leg as Array)
	var back := leg.duplicate()
	back.reverse()
	var at: Vector2 = s.at
	var row := int(s.row)
	if String(s.kind) == "bed" and loops == ["sleep"]:
		var stand: Vector2 = s.stand
		var high := float(s.z) > 0.8
		var side := "lie_l" if row == 2 else "lie_r"
		var edge := at.lerp(stand, 0.45)
		if leg.size() > 1:
			inn.append({"t": "walk", "pts": leg})
		if high:
			inn.append({"t": "clip", "c": "climb", "sec": 2.6, "row": 4 if row == 2 else 6, "from": stand, "to": edge, "z0": 0.0, "z1": float(s.z)})
		inn.append({"t": "clip", "c": side, "sec": 2.2, "row": row, "from": edge if high else stand, "to": at, "z0": float(s.z), "z1": float(s.z)})
		out.append({"t": "clip", "c": side, "sec": 1.8, "row": row, "rev": true, "from": at, "to": edge if high else stand, "z0": float(s.z), "z1": float(s.z)})
		if high:
			out.append({"t": "clip", "c": "climb", "sec": 2.2, "row": 4 if row == 2 else 6, "rev": true, "from": edge, "to": stand, "z0": float(s.z), "z1": 0.0})
		out.append({"t": "walk", "pts": back if leg.size() > 1 else [stand, s.way]})
		return [inn, out, ["sleep"], row]
	if leg.size() > 1:
		inn.append({"t": "walk", "pts": leg, "row": row})
	var seated: bool = String(s.kind) in ["table", "class", "sit"]
	var mat: bool = String(s.kind) == "mat"
	if seated:
		inn.append({"t": "clip", "c": "sitdn", "sec": 0.9, "row": row, "from": at, "to": at})
		out.append({"t": "clip", "c": "sitdn", "sec": 0.9, "row": row, "rev": true, "from": at, "to": at})
	if leg.size() > 1:
		out.append({"t": "walk", "pts": back})
	var use := loops
	if mat:
		use = ["play"]
	else:
		use = loops.map(_fits.bind(seated, String(s.kind), String(a.row.band) == "child"))
	use = use.map(_has_clip.bind(a.art.start))
	return [inn, out, use, row]


## A loop that can be done sitting (or standing) at such a place.
static func _fits(c: String, seated: bool, kind: String, child: bool) -> String:
	if seated:
		if c in ["eat", "read", "sit", "sittalk", "write", "hand"]:
			return c
		return "read" if c == "sleep" else "sittalk"
	if c in ["talk", "idle12", "work_a", "work_b", "work_c"] or (c == "wash" and kind == "wash"):
		return c
	return "idle12" if child else "talk"


static func _has_clip(c: String, start: Dictionary) -> String:
	if start.has(c):
		return c
	return "talk" if c.begins_with("work") else "sittalk"


## In place at once (the floor was just opened).
func _settle(a: Dictionary, goal: String) -> void:
	a.goal = goal
	if goal in ["out", "mouth", "arrive"]:
		var w := _wish(a, "wash")
		var s := _take(a, w[0] if goal == "out" else ["queue", "talk"])
		if not s.is_empty():
			a.at = s.way
			_free(a)
		_plan(a, a.at)
		if goal == "out" and not a.steps.is_empty() and a.steps[0].has("pts"):
			_skip(a, minf(4.0, _length(a.steps[0].pts) / _pace(a) * a.ph))
		return
	var w := _wish(a, goal)
	var s := _take(a, w[0])
	if s.is_empty():
		var c := _near(Vector2i(6 + int(a.row.id) % 12, 6))
		a.at = Vector2(c) + Vector2(0.5, 0.5)
		a.steps = [{"t": "stay", "loops": ["idle12"]}]
		return
	a.spot = s
	var inn := _way_in(a, s, w[1])
	a.out = inn[1]
	a.at = s.at
	a.z = float(s.z)
	a.face = inn[3]
	a.steps = [{"t": "stay", "loops": inn[2], "row": inn[3]}]
	a.stay = a.ph * 20.0


## Comes up the stairs, or out of the portal's mouth.
func _enter(a: Dictionary, goal: String) -> void:
	a.goal = goal
	var q: Array = _spots.queue
	if goal == "arrive" and not q.is_empty():
		var into: Vector2 = q[0]["in"]
		var side := into.orthogonal() * (float(int(a.row.id) % 5) - 2.0) * 0.16
		var eye: Vector2 = q[0].eye
		a.at = eye + into * (1.2 + 0.25 * (int(a.row.id) % 5)) + side
		var way := eye - into * 0.6 + side
		a.steps = [{"t": "walk", "pts": [a.at, way], "rise": true}]
		_plan(a, way)
		return
	a.at = STAIR_FOOT
	a.z = -STAIR_DROP
	a.steps = [{"t": "walk", "pts": [STAIR_FOOT, STAIR_TOP, STAIR_DOOR], "well": true}]
	_plan(a, STAIR_DOOR)


## Ticks from the stairs to sitting (lying, standing) at the goal's place. The place is taken by asking.
func _come_ticks(a: Dictionary, goal: String) -> int:
	var w := _wish(a, goal)
	var s := _take(a, w[0]) if goal not in ["out", "mouth", "arrive"] else {}
	if s.is_empty():
		return 0
	var sec := 4.0 + _length([STAIR_FOOT, STAIR_TOP] + path(STAIR_DOOR, s.way, int(a.row.id)) + (s.leg as Array)) / (float(SPEED[String(a.row.band)]) / TILE_M)
	_taken.erase(s.key)
	return int(sec * TPS) + 60 + int(a.ph * 60.0)


static func _length(pts: Array) -> float:
	var d := 0.0
	for i in pts.size() - 1:
		d += (pts[i] as Vector2).distance_to(pts[i + 1])
	return d


## One step of time for one person. quick = nobody is looking (no waiting, no turning).
func _step(a: Dictionary, dt: float, quick := false) -> void:
	a.fade = 1.0
	a.well = false
	if a.steps.is_empty():
		if a.goal in ["out", "mouth"] and a.extra:
			people.erase(int(a.row.id))
			_free(a)
		else:
			_replan(a)
		return
	var s: Dictionary = a.steps[0]
	match String(s.t):
		"walk":
			_walk(a, s, dt, quick)
		"clip":
			s["u"] = minf(1.0, float(s.get("u", 0.0)) + dt / float(s.sec))
			var u: float = s.u
			var clip := String(s.c)
			var n := int(manifest().clips[clip].n)
			if clip == "climb":
				a.frame = int(u * 2.0 * n) % n if not s.get("rev", false) else n - 1 - int(u * 2.0 * n) % n
			else:
				a.frame = clampi(int((1.0 - u if s.get("rev", false) else u) * n), 0, n - 1)
			a.clip = clip
			a.at = (s.from as Vector2).lerp(s.to, u)
			a.z = lerpf(float(s.get("z0", 0.0)), float(s.get("z1", 0.0)), u)
			if not s.has("ready"):    # turns to the place first
				s["ready"] = quick or clip in ["lie_l", "lie_r"] or (clip == "climb" and s.get("rev", false)) or _turn(a, int(s.row), dt)
				if not s.ready:
					s.u = 0.0
					a.at = s.from
					a.z = float(s.get("z0", 0.0))
					a.clip = "idle12" if clip != "sitdn" or not s.get("rev", false) else clip
					a.frame = 0 if clip != "sitdn" or not s.get("rev", false) else n - 1
					s.erase("ready")
					return
			a.face = int(s.row)
			if u >= 1.0:
				a.steps.pop_front()
		"stay":
			a.stay += dt
			if s.has("row"):
				_turn(a, int(s.row), dt)
			var loops: Array = s.loops
			var clip := String(loops[int(a.stay / 9.0 + a.ph * 3.0) % loops.size()])
			var info: Dictionary = manifest().clips[clip]
			if a.clip != clip:
				a.clip = clip
				a.d = a.ph * float(info.n) if a.stay <= dt else 0.0
			a.d += dt * float(info.fps) * (0.9 + 0.2 * a.ph)
			a.frame = int(a.d) % int(info.n)
			if a.hold > 0.0:
				a.hold -= dt
				if a.hold <= 0.0:
					a.stay = 0.0
					_replan(a)
			elif a.goal in ["free", "arrive"] and a.stay > 26.0 + 24.0 * a.ph:      # does something else, somewhere else
				a.round = int(a.round) + 1
				a.stay = 0.0
				_replan(a)


## Turns the shown row toward the wanted one, an eighth at a time; true when it faces there.
func _turn(a: Dictionary, row: int, dt: float) -> bool:
	if int(a.face) == row:
		return true
	a.turn += dt
	if a.turn >= 0.07:
		a.turn = 0.0
		var d := posmod(row - int(a.face), 8)
		a.face = posmod(int(a.face) + (1 if d <= 4 else -1), 8)
	return int(a.face) == row


func _walk(a: Dictionary, s: Dictionary, dt: float, quick: bool) -> void:
	var pts: Array = s.pts
	if not s.has("len"):
		s["len"] = _length(pts)
		s["gone"] = 0.0
	var evac: bool = String(a.row.activity) == "evacuate"
	var clip := "bag" if evac else "move12"
	var running: bool = String(a.row.band) == "child" and a.goal == "free" and int(a.row.id) % 2 == 0 and not evac and float(s.len) > 1.5
	if running:
		clip = "run"
	var v: float = RUN_MS / TILE_M if running else _pace(a)
	if s.get("well", false):
		v = minf(v, 1.1 / TILE_M)
	if not quick and _in_the_way(a, s):
		a.clip = "idle12"
		a.wait += dt
		a.d = a.wait * 3.0
		a.frame = int(a.d) % 8
		return
	a.wait = 0.0
	var here := _along(pts, float(s.gone))
	var want := posmod(roundi((here[1] as Vector2).angle() / (PI / 4.0)), 8) if (here[1] as Vector2).length() > 0.0 else int(a.face)
	var off := absi(posmod(want - int(a.face) + 4, 8) - 4)
	if quick:
		a.face = want
	elif not _turn(a, want, dt) and off > 1:      # on the spot, foot by foot
		var left := posmod(want - int(a.face), 8) > 4
		a.clip = "turnstep12_l" if left else "turnstep12_r"
		a.frame = int(_t * 10.0) % 4
		return
	s.gone = minf(float(s.len), float(s.gone) + v * dt)
	here = _along(pts, float(s.gone))
	a.at = here[0]
	a.d = float(a.d) + v * dt * TILE_M
	var stride: float = float(a.art.run_stride_m) if running else float(a.art.anim61.motion12.gait.stride_m)
	a.clip = clip
	a.frame = int(float(a.d) / stride * (8.0 if running else 12.0)) % (8 if running else 12)
	var u := float(s.gone) / maxf(0.001, float(s.len))
	if s.get("well", false):                      # down or up the flight, dark under the edge of the floor
		a.z = -STAIR_DROP * clampf((a.at.y - STAIR_TOP.y) / (STAIR_FOOT.y - STAIR_TOP.y), 0.0, 1.0) if a.at.x > 1.2 else 0.0
		a.well = a.at.x > 1.0
		a.fade = clampf(1.0 - (-float(a.z) - 1.5) / (STAIR_DROP - 1.5), 0.0, 1.0)
	else:
		a.z = 0.0
	if s.get("fade", false):
		a.fade = clampf((1.0 - u) * 2.4, 0.0, 1.0)
	elif s.get("rise", false):
		a.fade = clampf(u * 2.4, 0.0, 1.0)
	if float(s.gone) >= float(s.len) - 0.0001:
		a.steps.pop_front()


## [point, direction] at a distance along a polyline.
static func _along(pts: Array, d: float) -> Array:
	var dir := Vector2.ZERO
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := a.distance_to(b)
		if n < 0.0001:
			continue
		dir = (b - a) / n
		if d < n or i == pts.size() - 2:
			return [a + dir * minf(d, n), dir]
		d -= n
	return [pts[-1], dir]


## A vehicle that drives (or stands) where the next step would go: the person waits for it to pass.
func _in_the_way(a: Dictionary, s: Dictionary) -> bool:
	if not s.get("open", false) or a.wait > 8.0:
		return false
	var next: Vector2 = _along(s.pts, float(s.gone) + 0.35)[0]
	for u in _view.current_floor().get("vehicles", []):
		if not u.has("ufp") or not u.has("uorder"):
			continue
		var r := Trips13.half_len(u) * 0.75 + 0.2
		var c: Vector2 = u.ufp
		if next.distance_to(c) < r and next.distance_to(c) < (a.at as Vector2).distance_to(c):
			return true
	return false


# ---------------------------------------------------------------- drawing
func _material(type: String) -> void:
	if _view == null or not _view is CanvasItem:
		return
	if type == "" or people.is_empty():
		if _view.material != null and _view.material == _mat:
			_view.material = null
		return
	if not _depth.has(type):
		var img := Image.load_from_file(ProjectSettings.globalize_path(DIR + "depth/%s.png" % type))
		_depth[type] = ImageTexture.create_from_image(img) if img != null else null
	if _depth[type] == null:
		return
	if _mat == null:
		_mat = ShaderMaterial.new()
		if _shader == null:
			_shader = Shader.new()
			_shader.code = SHADER
		_mat.shader = _shader
		_mat.set_shader_parameter("origin", Vector2(900, 330))
	_mat.set_shader_parameter("scene", _depth[type])
	_view.material = _mat


## The sorted pass of the floor view: one item a person (and the camp beds), and the click rectangles.
func items(view, floor: Dictionary, out: Array) -> void:
	drawn.clear()
	if _key == "" or view != _view:
		return
	var deep: bool = view.material != null and view.material == _mat
	var look := String(Life.facts(view.entrance(), floor).get("look", "")) if Life.uses(floor) else ""
	var mod: Color = view._dim(floor) if look == "" else (TINT.get(look, Color.WHITE) as Color) * Life._tint(floor)
	var rows: Array = []
	for s in _spots.get("bed", []):
		if s.get("cot", false) and _taken.has(s.key):
			rows.append([s.at.x + s.at.y - 0.25, _cot.bind(view, s.at, mod)])
	for id in people:
		var a: Dictionary = people[id]
		var sh := sheet(String(a.look))
		if sh.is_empty():
			continue
		var r: Array = sh.rects[int(a.face)][int(a.art.start[a.clip]) + int(a.frame)]
		var at: Vector2 = a.at
		var key := at.x + at.y
		var lying: bool = String(a.clip) in ["lie_l", "lie_r", "sleep"]
		var p: Vector2 = view._on_grid(view.iso(at.x, at.y, float(a.z) * PX_M)) + (r[1] as Vector2)
		var col := Color(mod.r, mod.g, mod.b)
		if float(a.fade) < 1.0:
			col = col.darkened(0.6 * (1.0 - float(a.fade)))
			col.a = float(a.fade)
		if a.well:
			key = 8.95                  # behind the stair rail
		elif deep:                      # hidden by what is nearer: reaches over a table in front, not over the chair's back behind
			if col.a >= 1.0:
				col.a = 4.0 + key + (0.4 if lying else [0.1, 0.17, 0.1, 0.06, 0.0, 0.0, 0.0, 0.06][int(a.face)])
			key = floorf(key) + 0.99
		elif lying:
			key += 0.1
		rows.append([key + float(id % 97) * 0.00001, _figure.bind(view, sh.tex, Rect2(p, r[0].size), r[0], col), id, p, r[0].size])
	rows.sort_custom(func(x, y): return x[0] < y[0])
	for r in rows:
		out.append([r[0], r[1]])
		if r.size() > 2:
			drawn.append({"id": int(r[2]), "rect": Rect2(view.position + (r[3] as Vector2) * view._scale, (r[4] as Vector2) * view._scale)})
	_painted_rects(view, floor)


static func _figure(view, tex: Texture2D, at: Rect2, src: Rect2, col: Color) -> void:
	view.draw_texture_rect_region(tex, at, src, col)


static func _cot(view, at: Vector2, mod: Color) -> void:
	if not _sheets.has("cot"):
		_sheets["cot"] = {"tex": ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(DIR + "cot.png")))}
	var piv: Array = manifest().cot.pivot
	view.draw_texture(_sheets.cot.tex, view._on_grid(view.iso(at.x, at.y)) - Vector2(piv[0], piv[1]), mod)


## Click rectangles of the painted workers, from the quads the life floor draws of them.
func _painted_rects(view, floor: Dictionary) -> void:
	if painted.is_empty() or not Life.uses(floor):
		return
	var pic := Life._picture(view.entrance(), floor)
	if pic.is_empty():
		return
	for id in painted:
		if people.has(id):
			continue
		var l: Dictionary = pic.layers.get("crew%d" % int(painted[id]), {})
		if l.is_empty():
			continue
		var k := int(view._t * float(l.hz)) % int(l.frames)
		var box := Rect2()
		for b in l.bands:
			for q in l.bands[b][k]:
				for p in q[1]:
					box = Rect2(p, Vector2.ZERO) if box == Rect2() else box.expand(p)
		if box.size.x > 0.0:
			drawn.append({"id": int(id), "rect": Rect2(view.position + box.position * view._scale, box.size * view._scale)})
