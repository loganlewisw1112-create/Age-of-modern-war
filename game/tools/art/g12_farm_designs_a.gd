extends SceneTree
## G12 farms, Human A (lane farm12da): the design sheet for the owner's review of two new Human A farm buildings,
## the Field Farm and the Greenhouse (models in tools/art/g12_farm_models_a.gd, write-up
## .plan/s12/tmp/farm12da/farm_a.md). Sheets only: nothing is written under assets/, no game data or sim code.
##   godot --headless --path . -s tools/art/g12_farm_designs_a.gd [-- --out=<dir>]
## Writes farm_human_a_1.png to docs/g12/contact/farm/. For each building: the building at 2x detail and at game
## size from four sides; how it works step by step; the work growing with each worker assigned; each worker's job as
## two key frames of its animation; the building on its tiles with the full crew, the notes and the proposed rules.
## The Greenhouse glass is drawn see-through: each view is drawn with and without the glass and the two are mixed
## where the glass is in front.
## Prints "G12_FARM_A footprint <id> half=<m> reach=<m>" per building and "G12_FARM_A wrote <file>". Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const F = preload("res://tools/art/g12_farm_models_a.gd")

const PAD := 6
const LAB := 36
const GAP := 6
const YAWS := [0.0, PI * 0.5, PI, PI * 1.5]
const FACING := ["FROM THE FRONT", "TURNED A QUARTER", "FROM THE BACK", "TURNED THREE QUARTERS"]
const HEAD := Color8(240, 226, 170)
const RULE := Color8(200, 220, 160)
const T_ := Color8(230, 230, 220)
const EXTRA := {",": 0x0014, "'": 0x2400, ">": 0x4454, "<": 0x1511, "?": 0x7282, "=": 0x0E38, "%": 0x52A5}
const GLASS_MIX := 0.42

## canvas per building: [w, h, pivot] at game size
const CANVAS := {"a_field_farm": [360, 250, Vector2(180, 150)], "a_greenhouse": [240, 210, Vector2(120, 135)]}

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
	_footprint("a_field_farm", 10.0)
	_footprint("a_greenhouse", 6.0)
	var rows: Array = []
	rows += _field()
	rows += _greenhouse()
	_page("G12 FARMS - HUMAN A: FIELD FARM AND GREENHOUSE (DESIGN SHEET FOR THE OWNER. NOTHING BUILT YET)", rows,
		_dir.path_join("farm_human_a_1.png"))
	quit()


# ------------------------------------------------------------------ checks
## Farthest reach of any solid face from the footprint centre in f or r (metres), for every step and full crew.
func _footprint(id: String, half: float) -> void:
	var worst := 0.0
	for st in ["plant", "water", "harvest", "store", "tend", "pick", "pack", "idle"]:
		var S: Array = []
		F.build(id, S, M.pose(Vector2.ZERO, 0.0), {"step": st, "crew": 8})
		for p in S:
			for fc in p.f:
				for w: Vector3 in fc.w:
					worst = maxf(worst, maxf(absf(w.x), absf(w.y)))
	print("G12_FARM_A footprint %s half=%.2f reach=%.2f %s" % [id, half, worst, "OK" if worst <= half else "OVER"])


# ------------------------------------------------------------------ rendering
func _render(fn: Callable, yaw: float, k := 1.0, w := 320, h := 300, piv := Vector2(160, 200), seed := 3) -> Dictionary:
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


## A building view. The greenhouse is drawn twice (with and without its glass) and mixed where they differ, so the
## crop, trolleys and workers show through the glass.
func _view(id: String, a: Dictionary, yaw: float, k := 1.0, seed := 5) -> Dictionary:
	var cv: Array = CANVAS[id]
	var w := int(int(cv[0]) * k)
	var h := int(int(cv[1]) * k)
	var piv: Vector2 = Vector2(cv[2]) * k
	var r1 := _render(func(S, T): F.build(id, S, T, a), yaw, k, w, h, piv, seed)
	if id != "a_greenhouse":
		return r1
	var a0 := a.duplicate()
	a0["glass"] = false
	var r0 := _render(func(S, T): F.build(id, S, T, a0), yaw, k, w, h, piv, seed)
	var i1: Image = r1.img
	var i0: Image = r0.img
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var c1 := i1.get_pixel(x, y)
			var c0 := i0.get_pixel(x, y)
			if c1.is_equal_approx(c0):
				out.set_pixel(x, y, c1)
			elif c0.a < 0.5:
				out.set_pixel(x, y, Color(c1.r, c1.g, c1.b, maxf(c1.a * 0.55, c0.a)))
			else:
				var m := c0.lerp(c1, GLASS_MIX)
				m.a = maxf(c0.a, c1.a)
				out.set_pixel(x, y, m)
	return {"img": out, "pivot": piv}


# ------------------------------------------------------------------ layout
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


func _col(imgs: Array) -> Image:
	var w := 0
	var h := 0
	for im: Image in imgs:
		w = maxi(w, im.get_width())
		h += im.get_height() + GAP
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(L.PANEL)
	var y := 0
	for im: Image in imgs:
		out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(0, y))
		y += im.get_height() + GAP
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
	print("G12_FARM_A wrote %s (%dx%d)" % [path, w, h])


## Section one: the building at 2x and its four facings, stacked two by two.
func _building_row(id: String, a: Dictionary, name: String, size: int, seed: int) -> Image:
	var big := _view(id, a, 0.0, 2.0, seed)
	var c0 := _cell({"img": big.img, "label": name + " - DESIGN AT 2X DETAIL", "sub": "%d X %d TILES = %d M. SOLDIER 1.8 M" % [size, size, size * 4], "zoom": 1})
	var fs: Array = []
	for i in 4:
		var r := _view(id, a, YAWS[i], 1.0, seed + i)
		fs.append(_cell({"img": r.img, "pivot": r.pivot, "label": FACING[i], "sub": "GAME SIZE (SHOWN 2X)", "zoom": 2, "figure": true}))
	return _row([c0, _col([_row([fs[0], fs[1]]), _row([fs[2], fs[3]])])])


# ------------------------------------------------------------------ field farm
func _field() -> Array:
	var id := "a_field_farm"
	var r1 := _building_row(id, {"step": "harvest", "crew": 8}, "FIELD FARM", 5, 60)
	# how it works
	var steps := [["plant", "1 PLANT", "TRACTOR + 2-ROW PLANTER. 2 SEATED PLANTERS"], ["water", "2 WATER AND HOE", "REEL WINDS THE RAIN GUN IN. HOERS IN ROWS"],
		["harvest", "4 HARVEST INTO BINS", "CUTTERS > CONVEYOR > PACKER > BINS"], ["store", "5 BINS TO THE COLD STORE", "FORKS LIFT EACH FULL BIN. OTHERS HOE FOR REPLANTING"]]
	var r2: Array = []
	for i in steps.size():
		var e: Array = steps[i]
		var r := _view(id, {"step": e[0], "crew": 8, "ph": i % 2}, 0.0, 1.0, 61 + i)
		r2.append(_cell({"img": r.img, "pivot": r.pivot, "label": String(e[1]), "sub": String(e[2]), "zoom": 2, "figure": true}))
		if i == 1:
			var g := _render(_field_growth, 0.0, 3.0, 560, 260, Vector2(280, 150), 66)
			r2.append(_cell({"img": g.img, "label": "3 GROW (3X DETAIL)", "sub": "SEEDLING > LEAVES > HEAD FORMING > READY", "zoom": 2}))
	# workers 1, 2, 4, 6, 8 at harvest
	var r3: Array = []
	var rate := {1: 20, 2: 36, 3: 50, 4: 62, 5: 73, 6: 83, 7: 92, 8: 100}
	for n in [1, 2, 4, 6, 8]:
		var r := _view(id, {"step": "harvest", "crew": n}, 0.0, 1.0, 70 + n)
		r3.append(_cell({"img": r.img, "pivot": r.pivot, "label": "%d WORKER%s - %d%% SPEED" % [n, "" if n == 1 else "S", rate[n]],
			"sub": _field_who(n), "zoom": 2, "figure": true}))
	# each job, two key frames
	var r4: Array = []
	for j: Array in [["drive", "DRIVER (SLOT 1)", "STEERS. SITS IN THE OPEN CANOPY"], ["plant", "PLANTER (SLOTS 2, 4)", "TAKES A SEEDLING > DROPS IT IN THE CUP"],
			["cut", "CUTTER (2, 4, 6-8)", "BENDS, CUTS A HEAD > LIFTS IT TO THE BELT"], ["pack", "PACKER (SLOT 3)", "TAKES A HEAD > LAYS IT IN THE BIN"],
			["stack", "STORE HAND (SLOT 5)", "LIFTS A CRATE > STACKS IT"], ["hoe", "HOER (SLOTS 6-8)", "PUSHES THE HOE > PULLS IT BACK"]]:
		var job := String(j[0])
		var g := _render(func(S, T): _job_scene(job, S, T), 0.0, 3.0, 300, 230, Vector2(150, 160), 80)
		r4.append(_cell({"img": g.img, "label": String(j[1]), "sub": String(j[2]), "zoom": 2}))
	# on its tiles with the full crew, notes, rules
	var yb := _view(id, {"step": "harvest", "crew": 8}, 0.0, 1.0, 90)
	var yc := _cell({"img": yb.img, "pivot": yb.pivot, "grid": Vector2(0, 16), "label": "FIELD FARM ON ITS 5 X 5 TILES", "sub": "GAME SIZE (SHOWN 3X). ALL 8 WORKERS AT HARVEST", "zoom": 3, "figure": true})
	return [["FIELD FARM - THE BUILDING", r1], ["FIELD FARM - HOW IT WORKS (GAME SIZE, ALL 8 WORKERS)", _row(r2)],
		["FIELD FARM - THE WORK GROWS WITH EACH WORKER ASSIGNED (HARVEST)", _row(r3)],
		["FIELD FARM - EACH WORKER'S JOB: TWO KEY FRAMES OF ITS ANIMATION, START THEN END (3X DETAIL)", _row(r4)],
		["FIELD FARM - ON ITS TILES, NOTES AND PROPOSED RULES", _row([yc, _notes(_field_notes())])]]


func _field_who(n: int) -> String:
	match n:
		1: return "DRIVER STOPS AND CUTS BY HAND"
		2: return "DRIVER + 1 CUTTER (ALSO PACKS)"
		4: return "+ PACKER ON THE TRAILER + CUTTER"
		6: return "+ STORE HAND + CUTTER"
	return "FULL CREW: 5 CUTTERS"


## Four short strips of two rows at the four growing stages, side by side along r.
func _field_growth(S: Array, T: Dictionary) -> void:
	var stages := [0.12, 0.45, 0.75, 1.0]
	for i in 4:
		var r0 := 4.8 - i * 2.4
		var gr := M.part(S, 0)
		L.bx(gr, T, -0.9, 0.9, r0 - 1.0, r0 + 1.0, 0.0, 0.03, L.rp(F.SOIL), Vector3.ZERO, {"edge": false})
		var pp := M.part(S, 1)
		var k := 0
		for f: float in [-0.3, 0.3]:
			M.dline(gr, T, Vector3(f, r0 - 0.95, 0.035), Vector3(f, r0 + 0.95, 0.035), F.SOIL_D, Vector3(0, 0, 1))
			for j in 3:
				k += 1
				F.cabbage(pp, T, f, r0 - 0.6 + 0.6 * j, float(stages[i]), k + i * 7)


## A worker doing one job twice side by side (key frame 0 at -r, key frame 1 at +r) with the props of that job.
func _job_scene(job: String, S: Array, T: Dictionary) -> void:
	for ph in 2:
		var sep := 1.4 if job in ["pick", "tend"] else 1.1                              # tall rows: more room so frame 0 never hides frame 1
		var o := Vector3(0.0, sep - 2.0 * sep * ph, 0.0)
		var gr := M.part(S, 0)
		L.bx(gr, T, -1.0, 1.0, o.y - 0.95, o.y + 0.95, 0.0, 0.03, L.rp(F.SOIL if job in ["cut", "hoe", "plant"] else F.GRAVEL), Vector3.ZERO, {"edge": false})
		var Tp := M.sub(T, o)
		match job:
			"drive":
				F.crew(S, Tp, Vector3(0.0, 0.0, 0.55), 0.0, "drive", ph)
				var pt := M.part(S, 1)
				L.bx(pt, Tp, -0.2, 0.15, -0.22, 0.22, 0.3, 0.55, L.rp(F.DARK))
				L.rod(pt, Tp, Vector3(0.75, 0.0, 0.6), Vector3(0.58, 0.0, 0.95), 0.03, L.rp(F.DARK), 4)
				L.cylz(pt, Tp, 0.56, 0.0, 0.94, 0.98, 0.18, L.rp(F.DARK), 8, {"edge": false})
			"plant":
				F.crew(S, Tp, Vector3(0.0, 0.0, 0.55), 0.0, "plant", ph)
				var pt := M.part(S, 1)
				L.bx(pt, Tp, -0.18, 0.18, -0.2, 0.2, 0.48, 0.55, L.rp(F.DARK))
				L.cylz(pt, Tp, 0.5, 0.05, 0.4, 0.5, 0.2, L.rp(F.ORANGE), 8)
				L.bx(pt, Tp, 0.35, 0.55, -0.32, 0.32, 0.95, 1.0, L.rp(F.A_DARK))
			"cut":
				F.crew(S, Tp, Vector3(-0.3, 0.0, 0.03), 0.0, "cut", ph)
				var pp := M.part(S, 1)
				for k in 3:
					F.cabbage(pp, Tp, 0.45, -0.6 + 0.6 * k, 1.0, k)
			"pack":
				F.bin(S, M.sub(Tp, Vector3(0.75, 0.0, 0.03)), 0.6)
				F.crew(S, Tp, Vector3(-0.2, 0.0, 0.03), 0.0, "pack", ph)
			"stack":
				F.crate(S, M.sub(Tp, Vector3(0.55, 0.45, 0.03)), 1.0)
				F.crate(S, M.sub(Tp, Vector3(0.55, 0.45, 0.27)), 1.0)
				F.crew(S, Tp, Vector3(-0.2, 0.0, 0.03), 0.0, "stack", ph)
			"hoe":
				F.crew(S, Tp, Vector3(-0.5, 0.0, 0.03), 0.0, "hoe", ph)
				var pp := M.part(S, 1)
				for k in 3:
					F.cabbage(pp, Tp, 0.6, -0.6 + 0.6 * k, 0.45, k)
			"pick", "tend":
				var pp := M.part(S, 0)
				for s: float in [-1.0, 1.0]:                                                   # the heating pipes it runs on
					L.cylf(pp, Tp, -0.95, 0.95, 0.026, 0.14, L.rp(F.WHITE), 5, {"edge": false}, -1.0, s * 0.28)
				F.rail_trolley(S, M.sub(Tp, Vector3(-0.1, 0.0, 0.03)), {"lift": 0.0 if job == "pick" else 0.6, "crates": 0.5 if job == "pick" else -1.0, "job": job, "face": PI * 1.5, "ph": ph})
				F.tomato_row(S, M.sub(Tp, Vector3(0.0, 0.0, 0.03)), -0.95, -0.25, 0.9, 1.0 if job == "pick" else 0.55, 3)
			"push":
				F.crate_cart(S, M.sub(Tp, Vector3(0.7, 0.0, 0.03), 0.0), 6)
				F.crew(S, Tp, Vector3(-0.3, 0.0, 0.03), 0.0, "push", ph)
			"gstack":
				F.pallet(S, M.sub(Tp, Vector3(0.75, 0.0, 0.03)), 6)
				F.crew(S, Tp, Vector3(-0.25, 0.0, 0.03), 0.0, "stack", ph)
			"gplant":
				F.tomato_row(S, M.sub(Tp, Vector3(0.0, 0.0, 0.03)), -0.75, -0.9, 0.9, 0.0, 3)
				F.crew(S, Tp, Vector3(0.0, 0.2, 0.03), PI * 1.5, "cut", ph)


func _field_notes() -> Array:
	return [
		["FIELD FARM - HUMAN A FARM, 5 X 5 TILES (20 M)", HEAD],
		["REAL BASIS: A SMALL MODERN VEGETABLE FARM. COMPACT UTILITY TRACTOR (JOHN DEERE 4066R CLASS,", T_],
		["  3.3 M LONG, 1.8 M WIDE) WITH A FRONT LOADER AND PALLET FORKS, A 2-ROW TRANSPLANTER WITH", T_],
		["  TWO SEATS, A HOSE-REEL IRRIGATOR WITH ITS RAIN-GUN CART, A CABBAGE HARVEST RIG (TRAILER WITH", T_],
		["  A SIDE CONVEYOR BOOM THE CUTTERS WALK BEHIND), PALLET BINS 1.2 X 1.0 X 0.8 M.", T_],
		["HOLDS: 22 ROWS OF CABBAGES (13 X 19 M, 572 PLANTS) WITH A 2.4 M IRRIGATION LANE, A 20 FT REEFER", T_],
		["  CONTAINER AS THE COLD STORE, FULL BINS STACKED AT ITS DOORS, THE HOSE REEL, AN OPEN SHED", T_],
		["  FOR THE TRACTOR, PLANTER AND TRAILER, A WEATHER AND SOIL-MOISTURE STATION, THE PENNANT.", T_],
		["CYCLE: PLANT > WATER AND HOE > GROW > HARVEST INTO BINS > BINS TO THE COLD STORE > PLANT AGAIN.", T_],
		["", T_],
		["PROPOSED RULES (EVERY NUMBER IS A PROPOSAL)", HEAD],
		["- COST 250 CREDITS (+ 63 TIMBER BY THE QUARTER RULE). BUILD 30 S. 600 HIT POINTS.", RULE],
		["- STANDS ON FERTILE GROUND ONLY: AT LEAST HALF OF IT GRASS OR DIRT. NO POWER NEEDED.", RULE],
		["- PAYS 60 CREDITS FOR EACH FULL BIN THAT REACHES THE COLD STORE. A FULL CREW FILLS ONE", RULE],
		["  ABOUT EVERY 20 S: ABOUT 30 CREDITS PER 10 S ON GRASS IN SUMMER.", RULE],
		["- FERTILITY SCALES IT (GRASS 1.0, DIRT 0.5). SEASON: SUMMER 1.0, MUD 0.8, STORM 0.9,", RULE],
		["  WINTER 0: NOTHING GROWS, THE FIELD LIES BARE.", RULE],
		["- PAYS NOTHING WHILE ENEMIES ARE CLOSE, LIKE THE FARMSTEAD.", RULE],
		["", T_],
		["WORKERS (OWNER 2026-12-07: UP TO 8)", HEAD],
		["- ONLY WORK CREWS, ONLY ONCE ASSIGNED, ONE BY ONE. SOLDIERS NEVER FARM.", RULE],
		["- SLOTS IN ORDER: 1 DRIVER, 2 PLANTER/CUTTER, 3 PACKER, 4 PLANTER/CUTTER, 5 STORE HAND,", RULE],
		["  6 TO 8 HOER/CUTTER. EACH HAS ITS OWN WORK ANIMATION (SEE THE KEY FRAMES).", RULE],
		["- SPEED BY CREW: 1 = 20%, 2 = 36%, 3 = 50%, 4 = 62%, 5 = 73%, 6 = 83%, 7 = 92%, 8 = 100%.", RULE],
		["- ALONE, THE DRIVER STOPS THE TRACTOR AND PLANTS AND CUTS BY HAND.", RULE],
		["- UNASSIGNED, THE TRACTOR STAYS PARKED IN THE SHED.", RULE],
		["", T_],
		["WHY BUILD IT: THE MOST FOOD FOR THE CREDITS ON GOOD GROUND IN SUMMER. BUT IT IS BIG,", HEAD],
		["  NEEDS GOOD GROUND AND 8 WORKERS, AND GIVES NOTHING IN WINTER.", HEAD]]


# ------------------------------------------------------------------ greenhouse
func _greenhouse() -> Array:
	var id := "a_greenhouse"
	var r1 := _building_row(id, {"step": "pick", "crew": 4}, "GREENHOUSE", 3, 100)
	var steps := [["plant", "1 PLANT", "YOUNG PLANTS ON THE SLABS"], ["tend", "2 GROW AND TEND", "TROLLEYS UP: TWIST, CLIP, LOWER"],
		["pick", "4 PICK INTO CRATES", "TROLLEY ON THE HEATING PIPES"], ["pack", "5 CART OUT, STACK, COLLECT", "PAID PER CRATE STACKED"]]
	var r2: Array = []
	for i in steps.size():
		var e: Array = steps[i]
		var r := _view(id, {"step": e[0], "crew": 4, "ph": i % 2, "pallets": 10 if e[0] == "pick" else 22}, 0.0, 1.0, 101 + i)
		r2.append(_cell({"img": r.img, "pivot": r.pivot, "label": String(e[1]), "sub": String(e[2]), "zoom": 3, "figure": true}))
		if i == 1:
			var g := _render(_gh_growth, 0.0, 2.0, 520, 300, Vector2(260, 200), 106)
			r2.append(_cell({"img": g.img, "label": "3 GROW (2X DETAIL)", "sub": "YOUNG > GREEN FRUIT > RIPE AT 1-1.6 M", "zoom": 2}))
	var r3: Array = []
	var rate := {1: 35, 2: 62, 3: 83, 4: 100}
	var who := {1: "PICKER ALSO CARTS AND STACKS", 2: "+ CROP WORKER ON A TROLLEY", 3: "+ RUNNER WITH THE CRATE CART", 4: "+ PACKER: FULL CREW"}
	for n in [1, 2, 3, 4]:
		var r := _view(id, {"step": "pack", "crew": n}, 0.0, 1.0, 110 + n)
		r3.append(_cell({"img": r.img, "pivot": r.pivot, "label": "%d WORKER%s - %d%% SPEED" % [n, "" if n == 1 else "S", rate[n]], "sub": who[n], "zoom": 3, "figure": true}))
	var r4: Array = []
	for j: Array in [["gplant", "PLANTING (SLOTS 1, 2)", "BENDS > SETS A PLANT ON THE SLAB"], ["pick", "PICKER (SLOT 1)", "PICKS A TRUSS > INTO THE CRATE"],
			["tend", "CROP WORKER (SLOT 2)", "TWISTS THE STEM ROUND ITS STRING"], ["push", "RUNNER (SLOT 3)", "PUSHES THE CRATE CART"],
			["gstack", "PACKER (SLOT 4)", "LIFTS A CRATE > STACKS THE PALLET"]]:
		var job := String(j[0])
		var g := _render(func(S, T): _job_scene(job, S, T), 0.0, 3.0, 300, 330, Vector2(150, 250), 120)
		r4.append(_cell({"img": g.img, "label": String(j[1]), "sub": String(j[2]), "zoom": 2}))
	var yb := _view(id, {"step": "pick", "crew": 4}, 0.0, 1.0, 130)
	var yc := _cell({"img": yb.img, "pivot": yb.pivot, "grid": Vector2(0, 16), "label": "GREENHOUSE ON ITS 3 X 3 TILES", "sub": "GAME SIZE (SHOWN 3X). ALL 4 WORKERS", "zoom": 3, "figure": true})
	return [["GREENHOUSE - THE BUILDING (GLASS DRAWN SEE-THROUGH)", r1], ["GREENHOUSE - HOW IT WORKS (GAME SIZE, ALL 4 WORKERS)", _row(r2)],
		["GREENHOUSE - THE WORK GROWS WITH EACH WORKER ASSIGNED", _row(r3)],
		["GREENHOUSE - EACH WORKER'S JOB: TWO KEY FRAMES OF ITS ANIMATION, START THEN END (3X DETAIL)", _row(r4)],
		["GREENHOUSE - ON ITS TILES, NOTES AND PROPOSED RULES", _row([yc, _notes(_gh_notes())])]]


## One short double row at each growing stage, side by side.
func _gh_growth(S: Array, T: Dictionary) -> void:
	var stages := [0.0, 0.55, 0.85, 1.0]
	for i in 4:
		var rc := 3.6 - i * 2.4
		var gr := M.part(S, 0)
		L.bx(gr, T, -1.0, 1.0, rc - 1.1, rc + 1.1, 0.0, 0.08, L.rp(Color8(206, 206, 196)), Vector3.ZERO, {"edge": false})
		F.tomato_row(S, T, rc, -0.9, 0.9, float(stages[i]), i + 2)


func _gh_notes() -> Array:
	return [
		["GREENHOUSE - HUMAN A FARM, 3 X 3 TILES (12 M)", HEAD],
		["REAL BASIS: A DUTCH VENLO GLASSHOUSE - 4 M ROOFS, GUTTERS 4.0 M HIGH, COLUMNS EVERY 4 M,", T_],
		["  ALTERNATING HINGED ROOF VENTS. TOMATOES ON THE HIGH WIRE. HEATING PIPES ON THE FLOOR THAT", T_],
		["  ARE ALSO THE RAILS FOR SCISSOR-LIFT PIPE-RAIL TROLLEYS. A CRATE CART ON THE CONCRETE PATH.", T_],
		["HOLDS: GLASSHOUSE 8 X 11.7 M (3 ROOFS, RIDGE 4.75 M), 5 DOUBLE ROWS OF TOMATOES ON GROWING", T_],
		["  GUTTERS, CROP WIRE AT 3.8 M, 6 PIPE-RAIL PATHS, 2 TROLLEYS, A HEAD HOUSE (PACKING, BOILER,", T_],
		["  7.3 M FLUE, AIR HANDLER), A HEAT BUFFER TANK, LOADING PALLETS, A WEATHER MAST, TEAM PANEL.", T_],
		["CYCLE: PLANT > TEND (TWIST, CLIP, LOWER) > PICK INTO CRATES > CART TO THE DOOR > STACK ON", T_],
		["  PALLETS. ONCE GROWN, THE PLANTS ARE PICKED ALL YEAR.", T_],
		["", T_],
		["PROPOSED RULES (EVERY NUMBER IS A PROPOSAL)", HEAD],
		["- COST 450 CREDITS (+ 113 TIMBER BY THE QUARTER RULE). BUILD 45 S. 400 HIT POINTS (GLASS).", RULE],
		["- ANY BUILDABLE GROUND: THE PLANTS GROW IN SLABS, SO FERTILITY DOES NOT MATTER.", RULE],
		["- USES 5 POWER (VENT MOTORS, PUMPS, FANS). WITHOUT POWER IT WORKS AT HALF SPEED.", RULE],
		["- FIRST CRATES ABOUT 60 S AFTER PLANTING, THEN STEADY: 4 CREDITS FOR EACH FULL CRATE", RULE],
		["  STACKED. A FULL CREW STACKS ABOUT 5 CRATES PER 10 S: ABOUT 20 CREDITS PER 10 S.", RULE],
		["- HEATED, SO IT WORKS IN EVERY SEASON: WINTER 0.8, STORM 0.9, SUMMER AND MUD 1.0.", RULE],
		["- PAYS NOTHING WHILE ENEMIES ARE CLOSE.", RULE],
		["", T_],
		["WORKERS (OWNER 2026-12-07: UP TO 4)", HEAD],
		["- ONLY WORK CREWS, ONLY ONCE ASSIGNED, ONE BY ONE.", RULE],
		["- SLOTS IN ORDER: 1 PICKER, 2 CROP WORKER, 3 RUNNER, 4 PACKER, EACH WITH ITS OWN ANIMATION.", RULE],
		["- SPEED BY CREW: 1 = 35%, 2 = 62%, 3 = 83%, 4 = 100%. ALONE, THE PICKER ALSO CARTS AND STACKS.", RULE],
		["- UNASSIGNED, THE TROLLEYS WAIT ON THE MAIN PATH.", RULE],
		["", T_],
		["WHY BUILD IT: STEADY FOOD ALL YEAR ON ANY GROUND, WITH HALF THE WORKERS. BUT IT COSTS", HEAD],
		["  MORE, NEEDS POWER AND THE GLASS BREAKS EASILY.", HEAD]]
