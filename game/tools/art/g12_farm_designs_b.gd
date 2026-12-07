extends SceneTree
## G12 farms, lane farm12db: the Human A design sheet for the Container Grow Lab and the Vertical Grow Tower, for the
## owner's review (write-up: .plan/s12/tmp/farm12db/farm_b.md; models: tools/art/g12_farm_models_b.gd). Sheets only:
## nothing is written under assets/, no definition, art group or sim code changes. Page layout copied from
## tools/art/g12_wood_designs.gd.
##   godot --headless --path . -s tools/art/g12_farm_designs_b.gd [-- --out=<dir>]
## Writes docs/g12/contact/farm/farm_human_a_2.png: per building the design large and from four sides, how it works
## step by step, the workers added one by one; then each worker's own 3-frame work loop, both buildings on their tile
## grids with every worker in place, the notes, the proposed rules and the open questions. Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const F = preload("res://tools/art/g12_farm_models_b.gd")

const PAD := 6
const LAB := 36
const GAP := 6
const YAWS := [0.0, PI * 0.5, PI, PI * 1.5]
const FACING := ["FACING DOWN-RIGHT", "FACING DOWN-LEFT", "FACING UP-LEFT", "FACING UP-RIGHT"]
const HEAD := Color8(240, 226, 170)
const RULE := Color8(200, 220, 160)
const ASK := Color8(240, 190, 150)
const EXTRA := {",": 0x0014, "'": 0x2400, ">": 0x4454, "<": 0x1511, "?": 0x7282, "=": 0x0E38, "%": 0x52A5}

const LAB_STEPS := ["1 SOW SEED TRAYS AT THE BENCH", "2 PLANT SEEDLINGS INTO THE PANELS", "3 TEND: 3-4 WEEKS UNDER LEDS",
	"4 CUT RIPE HEADS INTO CRATES", "5 CRATES STACK UP AT THE DOOR", "6 PALLET OUT TO THE COLD STORE"]
const LAB_SUBS := ["SEEDS IN PLUGS, LIGHT ABOVE", "ROW SLID OPEN, YOUNG PLANTS IN", "ROWS AT EVERY STAGE, CHECKED ON A TABLET",
	"A STRETCH CUT BARE, CART FILLS", "PACKER STACKS THE FULL CRATES", "16 CRATES ON A HAND PALLET JACK"]
const TOWER_STEPS := ["1 SEED A TRAY ON THE LINE", "2 THE LIFT CARRIES IT UP", "3 IT GROWS ON A SHELF 3-5 WEEKS",
	"4 THE LIFT BRINGS A RIPE TRAY DOWN", "5 CUT AND PACK INTO CRATES", "6 PALLET OUT OF THE ROLLER DOOR"]
const TOWER_SUBS := ["HOPPER DROPS SEED INTO THE TRAY", "SEEDED TRAY ON THE YELLOW LIFT, 9.8 M UP", "130 TRAYS, EVERY AGE, LEDS ON",
	"FROM SHELF 6, A GAP LEFT BEHIND", "CUTTER TAKES THE CROP, CRATES FILL", "HARVESTER WHEELS IT OUT"]

var _dir := "res://docs/g12/contact/farm"
var _font := {}
var _fig := {}


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			_dir = String(a).substr(6)
	_font = L.FONT.duplicate()
	_font.merge(EXTRA)
	_fig = L.scale_figure()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	_sheet()
	quit()


# ------------------------------------------------------------------ rendering (as g12_wood_designs.gd)
func _render(fn: Callable, yaw: float, k := 1.0, w := 420, h := 380, piv := Vector2(210, 250), seed := 3) -> Dictionary:
	if k == 1.0:
		return L.render(fn, yaw, w, h, piv, seed)
	return L.render(func(S, T): _scaled(fn, S, T, k), yaw, w, h, piv, seed)


static func _scaled(fn: Callable, S: Array, T: Dictionary, k: float) -> void:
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


func _text(img: Image, s: String, x0: int, y0: int, col: Color, k := 2) -> void:
	var x := x0
	for ch in s.to_upper():
		var bits: int = int(_font.get(ch, 0))
		for row in 5:
			for c in 3:
				if (bits >> (14 - (row * 3 + c))) & 1:
					img.fill_rect(Rect2i(x + c * k, y0 + row * k, k, k), col)
		x += 4 * k


func _cell(c: Dictionary) -> Image:
	var im: Image = c.img
	var u := im.get_used_rect().grow(2).intersection(Rect2i(Vector2i.ZERO, im.get_size()))
	var fig := bool(c.get("figure", false))
	var w := u.size.x + 2 * PAD + (16 if fig else 0)
	var h := u.size.y + 2 * PAD
	var cell := Image.create(w, h, false, Image.FORMAT_RGBA8)
	cell.fill(L.GROUND)
	var dst := Vector2i(PAD, PAD)
	if c.has("grid"):
		L._grid(cell, Vector2(c.pivot) - Vector2(u.position) + Vector2(dst) + Vector2(c.grid))
	cell.blend_rect(im, u, dst)
	if fig:
		var fp := Vector2i(Vector2(c.pivot) - Vector2(u.position)) + dst
		var at := Vector2i(w - 13, clampi(fp.y + 8, 28, h - 3)) - Vector2i(_fig.pivot)
		cell.blend_rect(_fig.img, Rect2i(Vector2i.ZERO, (_fig.img as Image).get_size()), at)
	var z := int(c.get("zoom", 3))
	cell.resize(w * z, h * z, Image.INTERPOLATE_NEAREST)
	var lw := maxi(cell.get_width(), maxi(L.text_w(String(c.label)), L.text_w(String(c.get("sub", "")))) + 8)
	var out := Image.create(lw, cell.get_height() + LAB, false, Image.FORMAT_RGBA8)
	out.fill(L.PANEL)
	out.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i.ZERO)
	_text(out, String(c.label), 4, cell.get_height() + 4, L.TEXT)
	if c.has("sub"):
		_text(out, String(c.sub), 4, cell.get_height() + 19, L.TEXT_DIM)
	return out


func _notes(lines: Array, min_w := 0) -> Image:
	var w := min_w
	for e: Array in lines:
		w = maxi(w, L.text_w(String(e[0])) + 24)
	var out := Image.create(w, lines.size() * 16 + 16, false, Image.FORMAT_RGBA8)
	out.fill(Color8(38, 42, 38))
	for i in lines.size():
		var e: Array = lines[i]
		_text(out, String(e[0]), 12, 10 + i * 16, e[1])
	return out


func _row(imgs: Array) -> Image:
	var w := GAP
	var h := 0
	for im: Image in imgs:
		w += im.get_width() + GAP
		h = maxi(h, im.get_height())
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(L.PANEL)
	var x := GAP
	for im: Image in imgs:
		out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, 0))
		x += im.get_width() + GAP
	return out


func _page(title: String, rows: Array, path: String) -> void:
	var w := 0
	var h := 34
	for e: Array in rows:
		w = maxi(w, (e[1] as Image).get_width())
		h += 22 + (e[1] as Image).get_height() + GAP
	w = maxi(w, L.text_w(title) + 20)
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(L.PANEL)
	_text(out, title, 8, 10, L.TEXT)
	var y := 34
	for e: Array in rows:
		_text(out, String(e[0]), 8, y + 4, HEAD)
		y += 22
		var im: Image = e[1]
		out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(0, y))
		y += im.get_height() + GAP
	out.save_png(ProjectSettings.globalize_path(path))
	print("G12_FARM_DESIGNS_B wrote %s (%dx%d)" % [path, w, h])


# ------------------------------------------------------------------ the sheet
func _views(id: String, a: Dictionary, big_label: String, big_sub: String, seed: int) -> Image:
	var big := _render(func(S, T): F.build(id, S, T, a), 0.0, 2.0, 900, 900, Vector2(450, 600), seed)
	var cells: Array = [_cell({"img": big.img, "label": big_label, "sub": big_sub, "zoom": 2})]
	for i in 4:
		var r := _render(func(S, T): F.build(id, S, T, a), YAWS[i], 1.0, 420, 380, Vector2(210, 250), seed + i)
		cells.append(_cell({"img": r.img, "pivot": r.pivot, "label": FACING[i], "sub": "GAME SIZE", "zoom": 2, "figure": true}))
	return _row(cells)


func _lab_steps() -> Image:
	var cells: Array = []
	for i in 6:
		var r := _render(func(S, T): F.lab_step(S, T, i), 0.0, 1.0, 420, 380, Vector2(210, 250), 60 + i)
		cells.append(_cell({"img": r.img, "pivot": r.pivot, "label": LAB_STEPS[i], "sub": LAB_SUBS[i] + ". GAME SIZE", "zoom": 3, "figure": true}))
	return _row(cells)


func _tower_steps() -> Image:
	var st: Array = [
		{"line": {"seed": 0.0}, "poses": {"seed": F.job_pose("seed", 1), "harv": {}}},
		{"mf": -1.43, "lz": 9.75, "lst": 0.02, "poses": {"seed": F.job_pose("seed", 2), "harv": {}}},
		{"mf": -4.0, "lz": 11.6, "poses": {"seed": F.job_pose("seed", 0), "harv": {}}},
		{"mf": -1.43, "lz": 5.15, "lst": 1.0, "gap": Vector3(-1.43, -1, 5), "poses": {"seed": {}, "harv": F.job_pose("harv", 0)}},
		{"line": {"cut": 0.5}, "pal": 6, "poses": {"seed": F.job_pose("seed", 1), "harv": F.job_pose("harv", 1)}},
		{"pal": 0, "out": 16, "walker": true, "harv_away": true, "line": {"seed": 0.0}, "poses": {"seed": F.job_pose("seed", 1)}}]
	var cells: Array = []
	for i in 6:
		var a: Dictionary = st[i]
		a.merge({"crew": 2, "cut": true})
		var r := _render(func(S, T): F.grow_tower(S, T, a), 0.0, 1.0, 420, 380, Vector2(210, 250), 70 + i)
		cells.append(_cell({"img": r.img, "pivot": r.pivot, "label": TOWER_STEPS[i], "sub": TOWER_SUBS[i] + ". HALL ROOF OFF", "zoom": 2, "figure": true}))
	return _row(cells)


func _lab_crew() -> Image:
	var subs := ["CONTAINER 1 AT HALF SPEED", "CONTAINER 1 FULL SPEED", "+ CONTAINER 2 AT HALF", "CONTAINERS 1 AND 2 FULL",
		"+ CONTAINER 3 AT HALF", "ALL 3 FULL"]
	var cells: Array = []
	for n in range(1, 7):
		var r := _render(func(S, T): F.grow_lab(S, T, {"crew": n, "cut": true}), 0.0, 1.0, 420, 380, Vector2(210, 250), 80 + n)
		cells.append(_cell({"img": r.img, "pivot": r.pivot, "label": "%d WORK CREW%s - %d CREDITS / 10 S" % [n, "" if n == 1 else "S", n * 3],
			"sub": subs[n - 1] + ". ROOFS OFF", "zoom": 2}))
	return _row(cells)


func _tower_crew() -> Image:
	var cells: Array = []
	var lab := ["NO WORK CREW - IDLE", "1 WORK CREW - STILL IDLE", "2 WORK CREWS - RUNNING"]
	var subs := ["LIGHTS OFF, LIFT PARKED, 0 CREDITS", "NEEDS BOTH: STILL 0 CREDITS", "SEEDER + HARVESTER: 16 CREDITS / 10 S"]
	for n in 3:
		var a := {"crew": n, "cut": true}
		if n == 2:
			a["line"] = {"seed": 0.0, "cut": 1.0}
			a["mf"] = -3.0
			a["lz"] = 7.0
			a["lst"] = 0.6
		var r := _render(func(S, T): F.grow_tower(S, T, a), 0.0, 1.0, 420, 380, Vector2(210, 250), 90 + n)
		cells.append(_cell({"img": r.img, "pivot": r.pivot, "label": lab[n], "sub": subs[n] + ". HALL ROOF OFF", "zoom": 2}))
	return _row(cells)


func _jobs() -> Image:
	var names := {"grow": ["LAB GROWER (INSIDE)", ["PLANT A SEEDLING", "CUT A RIPE HEAD", "INTO THE CRATE ON THE CART"]],
		"pack": ["LAB PACKER (AT THE DOOR)", ["LIFT A FULL CRATE", "CARRY IT OUT", "STACK IT ON THE PALLET"]],
		"seed": ["TOWER SEEDER", ["FILL THE HOPPER (SEED SACK)", "WATCH THE TRAY SEEDED", "PUSH IT TO THE LIFT"]],
		"harv": ["TOWER HARVESTER", ["TAKE THE RIPE TRAY", "CUT THE CROP", "FILL A CRATE"]]}
	var cells: Array = []
	for jb: String in ["grow", "pack", "seed", "harv"]:
		var e: Array = names[jb]
		for fr in 3:
			var r := _render(func(S, T): F.job(S, T, jb, fr), PI * 0.8, 3.0, 420, 380, Vector2(210, 260), 100 + fr)
			cells.append(_cell({"img": r.img, "label": "%s %d/3" % [String(e[0]), fr + 1], "sub": String(e[1][fr]), "zoom": 2}))
	return _row(cells)


func _grid_and_notes() -> Image:
	var lb := _render(func(S, T): F.grow_lab(S, T, {"crew": 6, "cut": true}), 0.0, 1.0, 420, 380, Vector2(210, 250), 120)
	var tb := _render(func(S, T): F.grow_tower(S, T, {"crew": 2, "cut": true, "line": {"seed": 0.0, "cut": 1.0}, "lz": 7.0, "mf": -3.0, "lst": 0.6}), 0.0, 1.0, 420, 380, Vector2(210, 250), 121)
	var c1 := _cell({"img": lb.img, "pivot": lb.pivot, "grid": Vector2.ZERO, "label": "CONTAINER GROW LAB, ALL 6 WORK CREWS",
		"sub": "4 X 4 TILES = 16 M. GAME SIZE. ROOFS OFF", "zoom": 3, "figure": true})
	var c2 := _cell({"img": tb.img, "pivot": tb.pivot, "grid": Vector2.ZERO, "label": "VERTICAL GROW TOWER, BOTH WORK CREWS",
		"sub": "4 X 4 TILES = 16 M. GAME SIZE. HALL ROOF OFF", "zoom": 3, "figure": true})
	return _row([c1, c2, _notes(_lines())])


func _lines() -> Array:
	var T := L.TEXT
	return [
		["CONTAINER GROW LAB - HUMAN A FARM, 4 X 4 TILES (16 M)", HEAD],
		["REAL BASIS: FREIGHT FARMS GREENERY S, A FARM BUILT INTO A 40 FT HIGH-CUBE CONTAINER (12.2 X 2.4 X 2.9 M, 8 T).", T],
		["3 CONTAINERS SIDE BY SIDE ON ONE PLOT (OWNER, 2026-12-07). IN EACH: THE CLIMATE UNIT IN THE INSET REAR,", T],
		["  TANK AND CONTROLS, 4 ROWS OF HANGING PLANT PANELS ON SLIDING RAILS (5 CHANNELS EACH, SLID TOGETHER TO", T],
		["  OPEN ONE WALKWAY), LED ARRAYS BETWEEN THE ROWS, A STAINLESS SEEDLING BENCH BY THE DOOR.", T],
		["OUTSIDE: SOLAR ON EVERY ROOF, A 10 FT COLD STORE, A WATER TANK, A BATTERY CABINET, A LIGHT AND SENSOR MAST.", T],
		["WORKERS: 2 PER CONTAINER, 6 IN ALL. THE GROWER WORKS INSIDE (SOWS, PLANTS OUT, CUTS). THE PACKER WORKS AT", T],
		["  THE DOOR (CARRIES CRATES TO THE PALLET AND WHEELS FULL PALLETS TO THE COLD STORE).", T],
		["", T],
		["VERTICAL GROW TOWER - HUMAN A FARM, 4 X 4 TILES (16 M), 12.8 M TALL (14 M WITH ITS ROOF PLANT)", HEAD],
		["REAL BASIS: IGS GROWTH TOWERS (6, 9 OR 12 M TALL, STACKED TRAYS WITH THEIR OWN LEDS, A CENTRAL LIFT), JONES FOOD", T],
		["  COMPANY (17 TIERS TO 12 M), AEROFARMS (12 LEVELS, 9 M), PLENTY (SEEDING AND HANDLING ON ROBOT LINES).", T],
		["HOLDS: 2 RACKS X 13 SHELVES X 5 TRAYS (130 TRAYS OF 1.2 X 1.8 M), A YELLOW STACKER LIFT IN THE AISLE BETWEEN,", T],
		["  GLAZED SIDES, 2 AIR HANDLERS ON THE ROOF, WATER AND CO2 TANKS, DRY COOLERS, AND A PROCESSING HALL WITH", T],
		["  THE SEEDING LINE, THE HARVEST LINE AND A ROLLER DOOR.", T],
		["WORKERS: EXACTLY 2 - A SEEDER AND A HARVESTER (OWNER: IT NEEDS 2 TO WORK). WITH 0 OR 1 IT STANDS IDLE.", T],
		["", T],
		["PROPOSED RULES (EVERY NUMBER IS PROPOSED, FOR THE OWNER TO SET)", HEAD],
		["- ONLY WORK CREWS FARM, AND ONLY ONCE ASSIGNED, ONE BY ONE. SOLDIERS NEVER FARM.", RULE],
		["- LAB: 700 CREDITS, 45 S TO BUILD, NEEDS POWER. ANY GROUND: NO FERTILITY NEEDED. WINTER DOES NOT SLOW IT.", RULE],
		["  WORKERS FILL CONTAINER 1, THEN 2, THEN 3. A CONTAINER PAYS 6 CREDITS EVERY 10 S WITH 2 WORKERS,", RULE],
		["  3 WITH 1 (THE ONE WORKER DOES BOTH JOBS), 0 WITH NONE (DARK). FULL LAB: 18 CREDITS EVERY 10 S.", RULE],
		["- TOWER: 1200 CREDITS, 75 S TO BUILD, NEEDS POWER. ANY GROUND, ANY SEASON.", RULE],
		["  16 CREDITS EVERY 10 S WITH BOTH WORKERS. 0 WITH 0 OR 1 WORKER (LIGHTS OFF, LIFT PARKED).", RULE],
		["- BOTH: NO PAY WHILE ENEMIES ARE CLOSE, AS THE FARM PLOT TODAY. NO POWER, NO PAY.", RULE],
		["- WHY BUILD THE LAB: CHEAP START, PAY GROWS WITH EVERY WORKER, WORKS IN WINTER AND ON BARE GROUND.", RULE],
		["- WHY BUILD THE TOWER: MOST FOOD PER WORKER (8 CREDITS EACH, THE LAB 3), BUT IT COSTS MORE, IT IS ALL OR", RULE],
		["  NOTHING, AND ITS 13 M GLASS TOWER CAN BE SEEN FROM FAR AWAY.", RULE],
		["", T],
		["OPEN QUESTIONS FOR THE OWNER", HEAD],
		["- A CONTAINER WITH 1 WORKER: HALF SPEED AS DRAWN, OR STOPPED UNTIL ITS SECOND WORKER ARRIVES?", ASK],
		["- DOES THE DEPOT FARMSTEAD STAY ONCE THE FOUR FARM BUILDINGS EXIST?", ASK],
		["- DO FARMS PAY CREDITS (AS NOW) OR A NEW FOOD STOCK?", ASK],
		["- SHOULD BOTH NEED POWER, AND GO DARK IN A BLACKOUT?", ASK]]


func _sheet() -> void:
	var rows: Array = [
		["CONTAINER GROW LAB - THE BUILDING (6 WORK CREWS: THE 3 PACKERS STAND AT THE DOORS, THE 3 GROWERS ARE INSIDE)",
			_views("a_grow_lab", {"crew": 6}, "CONTAINER GROW LAB - DESIGN AT 2X DETAIL", "3 X 40 FT HIGH-CUBE GROW CONTAINERS. WORKER 1.8 M", 40)],
		["CONTAINER GROW LAB - HOW IT WORKS (ONE CONTAINER, ROOF AND NEAR WALLS LEFT OFF TO SHOW THE INSIDE)", _lab_steps()],
		["CONTAINER GROW LAB - WORK CREWS ADDED ONE BY ONE (2 PER CONTAINER, 6 AT MOST)", _lab_crew()],
		["VERTICAL GROW TOWER - THE BUILDING (THE SEEDER IS IN THE HALL, THE HARVESTER WHEELS A FULL PALLET OUT)",
			_views("a_grow_tower", {"crew": 2, "mf": -1.43, "lz": 9.75, "lst": 0.05, "out": 12, "walker": true, "harv_away": true},
				"VERTICAL GROW TOWER - DESIGN AT 2X DETAIL", "13 SHELVES A SIDE, LIFT CARRYING A SEEDED TRAY UP. WORKER 1.8 M", 50)],
		["VERTICAL GROW TOWER - HOW IT WORKS (GAME SIZE)", _tower_steps()],
		["VERTICAL GROW TOWER - IT NEEDS 2 WORK CREWS TO RUN", _tower_crew()],
		["EACH WORKER'S OWN JOB: 3 FRAMES OF ITS WORK LOOP (3X DETAIL)", _jobs()],
		["ON THE TILE GRID WITH EVERY WORKER IN PLACE, THE NOTES AND THE PROPOSED RULES", _grid_and_notes()]]
	_page("G12 FARMS - HUMAN A, SHEET 2 OF 2: CONTAINER GROW LAB AND VERTICAL GROW TOWER (DESIGN FOR THE OWNER'S REVIEW)",
		rows, _dir.path_join("farm_human_a_2.png"))
