extends SceneTree
## G12 timber: design sheets for the owner's review (docs/g12/WOOD_DESIGNS.md). One wood building and one timber
## gatherer vehicle each for Human A, Human B and the Shadow Coalition (tools/art/g12_wood_models.gd). Machine has no
## wood. The owner approved all six designs on 2026-12-06. Sheets only: nothing is written under assets/, no
## definition, art group or sim code changes.
##   godot --headless --path . -s tools/art/g12_wood_designs.gd [-- --out=<dir>]
## Writes to docs/g12/contact/wood/:
##   wood_human_a.png, wood_human_b.png, wood_shadow.png  one sheet per faction: the vehicle large, four facings,
##     the working steps (cut, load, haul, unload), its cutting head close up, the building with the vehicle and its
##     two workers (the yard worker and the parked driver helping), and the plain-words notes with the owner's rules;
##   wood_overview.png  the three buildings with their vehicles side by side at game size;
##   wood_outlines.png  the six outlines at one scale.
## Prints "G12_WOOD_DESIGNS n=6 max_overlap vehicles=<pair> <iou> buildings=<pair> <iou>". Deterministic.
##
## This is the template for every later resource (owner, 2026-12-06: "we'll do this entire process for every NEW
## resource"): copy the SIDES table and the models file, keep the page layout.
const L = preload("res://tools/art/g12_lib.gd")
const W = preload("res://tools/art/g12_wood_models.gd")

const PAD := 6
const LAB := 36
const GAP := 6
const YAWS := [0.0, PI * 0.5, PI, PI * 1.5]
const FACING := ["FACING DOWN-RIGHT", "FACING DOWN-LEFT", "FACING UP-LEFT", "FACING UP-RIGHT"]
const HEAD := Color8(240, 226, 170)
const RULE := Color8(200, 220, 160)
## Glyphs the shared 3x5 font lacks.
const EXTRA := {",": 0x0014, "'": 0x2400, ">": 0x4454, "<": 0x1511, "?": 0x7282, "=": 0x0E38, "%": 0x52A5}

## Per faction: vehicle and building keys, working steps [pose, label, yaw], the head close-up and the notes.
const SIDES := [
	{"file": "wood_human_a.png", "title": "HUMAN A - TIMBER YARD AND TIMBER HARWARDER", "veh": "a_harwarder", "bld": "a_yard",
		"size": 4, "worker": "a", "steps": [["cut", "1 FELL AND CUT", -PI * 0.5], ["load", "2 LOAD THE BUNK", 0.0],
		["haul", "3 HAUL HOME", 0.0], ["empty", "4 UNLOADED", PI * 0.5]],
		"head": "HEAD: ROLLERS - KNIVES - SAW BAR",
		"notes": [
			["TIMBER HARWARDER - HUMAN A GATHERER", HEAD],
			["REAL BASIS: PONSSE BUFFALO DUAL - A FORWARDER THAT ALSO CUTS (11.25 X 2.97 M, 14 T LOAD).", L.TEXT],
			["SIZE: 11.3 M LONG, 3.1 M WIDE, 4.5 M TALL TO THE SCANNER MAST. CRANE REACH 9 M (REAL K70).", L.TEXT],
			["PARTS: 8 WHEELS ON 4 BOGIES, GUARDED CAB, SCANNER MAST, CRANE, CUTTING HEAD,", L.TEXT],
			["  LOAD GATE, 3 PAIRS OF BUNK STAKES. ONE HEAD BOTH CUTS AND LOADS (NEAR-FUTURE).", L.TEXT],
			["DOES: DRIVES TO THE TREES, FELLS AND CUTS THEM TO LENGTH, LOADS THE LOGS ON ITS", L.TEXT],
			["  BUNK, DRIVES BACK AND STACKS THEM ON THE YARD'S LOG DECK.", L.TEXT],
			["", L.TEXT],
			["TIMBER YARD - HUMAN A WOOD BUILDING, 4 X 4 TILES (16 M)", HEAD],
			["REAL BASIS: ARMY ENGINEER TIMBER YARD WITH A WOOD-MIZER LT40 BAND SAWMILL.", L.TEXT],
			["HOLDS: THE HARWARDER'S 12.6 M LANE, TWO LOG DECKS, THE SAWMILL UNDER A SHELTER,", L.TEXT],
			["  SAWN TIMBER, A CONTAINER OFFICE, FUEL AND A LIGHT MAST.", L.TEXT]]},
	{"file": "wood_human_b.png", "title": "HUMAN B - SAWMILL AND FELLER-SKIDDER", "veh": "b_feller", "bld": "b_mill",
		"size": 4, "worker": "b", "steps": [["cut", "1 FELL (DISC SAW)", 0.0], ["bunch", "2 BUNCH INTO REAR GRAPPLE", PI * 0.5],
		["haul", "3 DRAG HOME", 0.0], ["drop", "4 DROP AT THE MILL", PI * 0.5]],
		"head": "HEAD: ARMS - 1.6 M SAW DISC",
		"notes": [
			["FELLER-SKIDDER - HUMAN B GATHERER", HEAD],
			["REAL BASIS: TIGERCAT 822E TRACKED FELLER BUNCHER + 5702-26 DISC-SAW HEAD,", L.TEXT],
			["  WITH THE DOZER BLADE AND REAR GRAPPLE ARCH OF A CAT 517 TRACK SKIDDER.", L.TEXT],
			["SIZE: 8.7 M LONG (14.7 M WITH ITS HITCH), 3.5 M WIDE, 4.8 M TALL. SAW DISC 1.6 M.", L.TEXT],
			["PARTS: TRACKS, DOZER BLADE, SWINGING HOUSE, GUARDED CAB, EXHAUST STACK, BOOM,", L.TEXT],
			["  FELLING HEAD (ARMS + SAW DISC), GRAPPLE ARCH WITH TONGS.", L.TEXT],
			["DOES: CUTS TREES AT THE FOOT AND HOLDS SEVERAL IN ITS ARMS, SWINGS ROUND TO LAY", L.TEXT],
			["  THEM IN ITS OWN REAR GRAPPLE, DRAGS THE HITCH HOME AND DROPS IT AT THE MILL.", L.TEXT],
			["", L.TEXT],
			["SAWMILL - HUMAN B WOOD BUILDING, 4 X 4 TILES (16 M)", HEAD],
			["REAL BASIS: THE OPEN SAWMILLS ARMY ENGINEERS RAN IN FRANCE IN 1918, AND A", L.TEXT],
			["  STATIONARY KNUCKLE-BOOM LOG LOADER ON A PEDESTAL.", L.TEXT],
			["HOLDS: THE DROP LANE FOR THE HITCH (15 X 4.4 M), LOG DECK, HEADSAW SHED, ENGINE HOUSE AND STACK,", L.TEXT],
			["  SAWDUST PIPE AND HEAP, LOG LOADER, SAWN LUMBER.", L.TEXT]]},
	{"file": "wood_shadow.png", "title": "SHADOW COALITION - CUTTERS CAMP AND LOG TRUCK", "veh": "x_truck", "bld": "x_camp",
		"size": 3, "worker": "x", "steps": [["cut", "1 GRIP AND CUT", -PI * 0.5], ["load", "2 LIFT ONTO THE BUNKS", 0.0],
		["haul", "3 HAUL HOME", 0.0], ["empty", "4 UNLOADED", PI * 0.5]],
		"head": "HEAD: GRAPPLE SAW",
		"notes": [
			["LOG TRUCK - SHADOW COALITION GATHERER", HEAD],
			["REAL BASIS: URAL-4320 6X6 TIMBER TRUCK WITH A LOADER CRANE BEHIND THE CAB, AND A", L.TEXT],
			["  TREE-CARE GRAPPLE SAW (GMT / PALFINGER) ON THE CRANE.", L.TEXT],
			["SIZE: 7.6 M LONG (8.5 M WITH THE LOGS), 2.5 M WIDE (2.9 M OVER THE MIRRORS), 4.2 M TALL.", L.TEXT],
			["  IN GAME IT IS DRAWN AT 0.82 OF THAT, LIKE THE OTHER SHADOW TRUCKS (OWNER, 2026-12-06).", L.TEXT],
			["PARTS: WORN TRUCK, CAB GUARD, CRANE WITH THE SEAT ON TOP, LEGS, 4 PAIRS OF STAKES,", L.TEXT],
			["  GRAPPLE SAW, FUEL DRUM, JERRY CANS, CHAINSAW, PRIMER DOOR.", L.TEXT],
			["DOES: GRIPS A TRUNK, SAWS IT, LIFTS THE PIECE ONTO ITS BUNKS, DRIVES BACK AND", L.TEXT],
			["  UNLOADS ONTO THE CAMP'S LOG PILE WITH THE SAME CRANE.", L.TEXT],
			["", L.TEXT],
			["CUTTERS CAMP - SHADOW WOOD BUILDING, 3 X 3 TILES (12 M)", HEAD],
			["REAL BASIS: A BUSH SAWMILL - CHAINSAW MILL UNDER A TARP, A-FRAME CHAIN-HOIST GANTRY.", L.TEXT],
			["HOLDS: THE TRUCK'S 8.5 M LANE, LOG PILE, CHAINSAW MILL UNDER A TARP AND CAMO NET,", L.TEXT],
			["  GANTRY, SCRAP SHED, TUNNEL PROPS, DRUMS AND A FIRE BARREL.", L.TEXT]]}]

const WORKER_ID := {"a": "WORK CREW (ENGINEER)", "b": "WORKS CREW (B_CREW)", "x": "CELL SAPPER (X_CELL_SAPPER)"}
const BLD_NAME := {"a": "TIMBER YARD", "b": "SAWMILL", "x": "CUTTERS CAMP"}
const VEH_NAME := {"a": "HARWARDER", "b": "FELLER-SKIDDER", "x": "LOG TRUCK"}
## Game draw scale per vehicle, as UNITS "scale" (Shadow trucks 0.82, tools/art/g12_rb_xwheel_models.gd). Every
## game-size view uses it; the 2x detail view and the head close-up stay at true proportions.
const DRAW_SCALE := {"x_truck": 0.82}

var _dir := "res://docs/g12/contact/wood"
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
	for sd: Dictionary in SIDES:
		_side_sheet(sd)
	_overview()
	_outlines()
	quit()


# ------------------------------------------------------------------ rendering
## Renders build(S, T) at yaw, the model scaled k times about its origin (k > 1 = the large detail view).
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


## One cell: the sprite cropped on the ground colour, the tile lattice and the soldier for scale when asked, zoomed
## (nearest), with its label and sub-label underneath.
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


## Lines of text on the panel colour: [[text, colour], ...].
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


## Images side by side, tops aligned.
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


## Title, then rows stacked with a heading over each.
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
	print("G12_WOOD_DESIGNS wrote %s (%dx%d)" % [path, w, h])


# ------------------------------------------------------------------ sheets
func _side_sheet(sd: Dictionary) -> void:
	var veh := String(sd.veh)
	var bld := String(sd.bld)
	var wk := String(sd.worker)
	var seed := 50 + SIDES.find(sd) * 10
	var vk: float = DRAW_SCALE.get(veh, 1.0)
	var gs := "GAME SIZE" if vk == 1.0 else "GAME SIZE (DRAWN AT %s)" % String.num(vk)
	# row 1: the vehicle large (twice the pixel density, a worker beside the cab), then four facings at game size
	var big := _render(func(S, T):
		W.build(veh, S, T, {"pose": "haul"})
		W.worker(S, T, Vector3(1.0, 2.6, 0.0), PI * 0.25, wk), 0.0, 2.0, 560, 460, Vector2(280, 320), seed)
	var r1: Array = [_cell({"img": big.img, "label": VEH_NAME[wk] + " - DESIGN AT 2X DETAIL", "sub": "LOADED, HEADING HOME. WORKER 1.8 M", "zoom": 2})]
	for i in 4:
		var r := _render(func(S, T): W.build(veh, S, T, {"pose": "haul"}), YAWS[i], vk, 240, 220, Vector2(120, 140), seed + i)
		r1.append(_cell({"img": r.img, "pivot": r.pivot, "label": FACING[i], "sub": gs, "zoom": 3, "figure": true}))
	# row 2: the working steps and the head close up
	var r2: Array = []
	for st: Array in sd.steps:
		var pose := String(st[0])
		var r := _render(func(S, T): W.build(veh, S, T, {"pose": pose}), float(st[2]), vk, 300, 280, Vector2(150, 180), seed + 5)
		r2.append(_cell({"img": r.img, "pivot": r.pivot, "label": String(st[1]), "sub": gs, "zoom": 3, "figure": true}))
	var hk: float = {"a_harwarder": 5.0, "b_feller": 3.5, "x_truck": 5.0}[veh]
	var hd := _render(func(S, T): _head(veh, S, T), PI * 0.25, hk, 340, 320, Vector2(170, 250), seed + 6)
	r2.append(_cell({"img": hd.img, "label": String(sd.head), "sub": "%sX DETAIL" % String.num(hk), "zoom": 2}))
	# row 3: the building with its vehicle and worker, the outlines, the notes and the rules
	var n := int(sd.size)
	var grid := Vector2.ZERO if n % 2 == 0 else Vector2(0, 16)
	var yb := _render(func(S, T): W.build(bld, S, T, {"veh": true, "crew": true, "veh_k": vk}), 0.0, 1.0, 420, 380, Vector2(210, 250), seed + 7)
	var yc := _cell({"img": yb.img, "pivot": yb.pivot, "grid": grid, "label": BLD_NAME[wk] + " WITH ITS " + VEH_NAME[wk],
		"sub": "%d X %d TILES = %d M. GAME SIZE. DRIVER HELPING THE YARD WORKER" % [n, n, n * 4], "zoom": 3, "figure": true})
	var lines: Array = (sd.notes as Array).duplicate()
	lines.append(["", L.TEXT])
	lines += _rules(wk)
	var r3: Array = [yc, _notes(lines)]
	_page("G12 TIMBER - " + String(sd.title) + " (APPROVED BY THE OWNER 2026-12-06)", [
		["THE VEHICLE", _row(r1)], ["HOW IT WORKS", _row(r2)], ["THE BUILDING, AND THE RULES", _row(r3)]], _dir.path_join(String(sd.file)))


## The cutting head alone, for the close-up.
func _head(veh: String, S: Array, T: Dictionary) -> void:
	var pt := W.M.part(S, 1)
	match veh:
		"a_harwarder":
			W.harv_head(pt, W.M.sub(T, Vector3(0, 0, 1.7)), W.A_HULL, W.A_DARK, 0.0, 1.0)
		"b_feller":
			W.fell_head(pt, W.M.sub(T, Vector3(-0.85, 0, 2.95)), 0.6, 0.0, 0)
		"x_truck":
			W.grapple_saw(pt, W.M.sub(T, Vector3(0, 0, 1.5)), false, 1.0)


func _rules(wk: String) -> Array:
	var b := String(BLD_NAME[wk])
	var v := String(VEH_NAME[wk])
	return [
		["WHO GATHERS (OWNER'S RULES, APPROVED 2026-12-06)", HEAD],
		["- ONLY THE " + String(WORKER_ID[wk]) + " GATHERS WOOD, AND ONLY ONCE ASSIGNED TO THE " + b + ".", RULE],
		["- AT MOST 2 WORKERS ON THE " + b + ": ONE DRIVER AND ONE YARD WORKER.", RULE],
		["- THE DRIVER DRIVES THE " + v + ": OUT TO THE TREES > CUT > HAUL BACK > UNLOAD > REPEAT.", RULE],
		["- THE YARD WORKER STAYS AT THE " + b + " AND SAWS THE LOGS SO THE WOOD IS READY SOONER.", RULE],
		["- WHEN THE DRIVER PARKS THE " + v + " AT THE " + b + ", THE DRIVER HELPS THE YARD WORKER.", RULE],
		["  BOTH TOGETHER WORK FASTEST.", RULE],
		["- WITH NO YARD WORKER, THE DRIVER SAWS THE LOGS WHILE PARKED, MORE SLOWLY.", RULE],
		["- UNASSIGNED, THE DRIVER STEPS OUT AND THE " + v + " STAYS PARKED AT THE " + b + ".", RULE],
		["- SOLDIERS NEVER GATHER. MACHINE HAS NO WOOD.", RULE]]


## The three buildings with their vehicles and workers side by side at game size.
func _overview() -> void:
	var cells: Array = []
	var i := 0
	for sd: Dictionary in SIDES:
		var bld := String(sd.bld)
		var n := int(sd.size)
		var r := _render(func(S, T): W.build(bld, S, T, {"veh": true, "crew": true, "veh_k": DRAW_SCALE.get(String(sd.veh), 1.0)}), 0.0, 1.0, 420, 380, Vector2(210, 250), 90 + i)
		var wk := String(sd.worker)
		cells.append(_cell({"img": r.img, "pivot": r.pivot, "grid": Vector2.ZERO if n % 2 == 0 else Vector2(0, 16),
			"label": BLD_NAME[wk] + " + " + VEH_NAME[wk], "sub": "%s. %d X %d TILES" % [String(sd.title).get_slice(" - ", 0), n, n], "zoom": 2, "figure": true}))
		i += 1
	var vs: Array = []
	for sd: Dictionary in SIDES:
		var veh := String(sd.veh)
		var wk := String(sd.worker)
		var r := _render(func(S, T): W.build(veh, S, T, {"pose": "haul"}), 0.0, DRAW_SCALE.get(veh, 1.0), 240, 220, Vector2(120, 140), 95)
		vs.append(_cell({"img": r.img, "pivot": r.pivot, "label": VEH_NAME[wk], "sub": "GAME SIZE, LOADED" if DRAW_SCALE.get(veh, 1.0) == 1.0 else "GAME SIZE (DRAWN AT 0.82), LOADED", "zoom": 3, "figure": true}))
	_page("G12 TIMBER - THE SIX DESIGNS AT GAME SIZE (APPROVED 2026-12-06. MACHINE HAS NO WOOD)",
		[["WOOD BUILDINGS WITH THEIR GATHERERS AND WORKERS", _row(cells)], ["GATHERER VEHICLES, LOADED", _row(vs)]], _dir.path_join("wood_overview.png"))


## The six outlines at one scale, and the closest pair among the vehicles and among the buildings. A building's
## outline is what stands on its ground slab (every 4 x 4 building shares the same slab).
func _outlines() -> void:
	var cells: Array = []
	var sil: Array = []
	for e: Array in W.LIST:
		var id := String(e[0])
		var bld := int(e[2]) > 0
		var r := L.render(func(S, T):
			var S2: Array = []
			_scaled(func(S3, T3): W.build(id, S3, T3, {"pose": "haul"}), S2, T, DRAW_SCALE.get(id, 1.0))
			for p in S2:
				if not (bld and float(p.layer) == 0.0):
					S.append(p), 0.0, 420, 380, Vector2(210, 250), 7, false)
		var s := L.silhouette(r.img)
		sil.append(s)
		cells.append(_cell({"img": s, "label": String(e[1]), "sub": String(e[3]), "zoom": 2}))
	_page("G12 TIMBER - OUTLINES AT GAME SIZE (BUILDINGS: WHAT STANDS ON THE GROUND SLAB)",
		[["EVERY DESIGN HAS ITS OWN OUTLINE", _row(cells)]], _dir.path_join("wood_outlines.png"))
	var out := []
	for want_bld in [false, true]:
		var worst := 0.0
		var pair := ""
		for i in sil.size():
			for j in range(i + 1, sil.size()):
				if (int(W.LIST[i][2]) > 0) != want_bld or (int(W.LIST[j][2]) > 0) != want_bld:
					continue
				var v := L.iou(sil[i], sil[j])
				if v > worst:
					worst = v
					pair = "%s/%s" % [W.LIST[i][1], W.LIST[j][1]]
		out.append("%s %.2f" % [pair.replace(" ", "_"), worst])
	print("G12_WOOD_DESIGNS n=%d max_overlap vehicles=%s buildings=%s" % [sil.size(), out[0], out[1]])
