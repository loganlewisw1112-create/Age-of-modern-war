extends "res://tools/art/g13_life_residential_parts.gd"
## LIFE POP-04 clinic, a dug wing of 4 x 3 tiles (16 x 12 m) behind a hall wall. Local frame: x 0..4 to the east, y 0..3
## toward the front. SIDE "n": behind the hall's north wall, the hall wall is y = 3 and its door stands in the third tile (x 2.2..2.8).
## SIDE "w": behind the west wall, the hall wall is x = 4 with the door in the second tile (y 1.2..1.8). These are the tiles the
## digging rules open (understrike_works11 _access). The room itself is the same: beds, cabinet and boards stand on the two back
## walls, which face the eye on both sides. Two medics: one dresses a wound at the couch, one gives medicine in the ward and runs
## the sterilizer. The picture is composed here (wing()), because the wing is not a hall. Game layers: g13_life_clinic_export.gd.

const N := -PI * 0.5
const SOUTH := PI * 0.5
const SCRUB := Color8(38, 150, 146)
const CLAD := Color8(214, 224, 218)
const BAND := Color8(92, 158, 128)
const BED_XS := [0.5, 1.1, 1.7]
const PURPLE := Color8(150, 70, 140)
const WORDS := {"work": "WORKING", "idle": "NIGHT"}
static var _bg: Dictionary = {}
static var SIDE := "n"        # n | w; the game export also draws "" = without a door
static var FX := true          # fire and smoke; the game export draws them as a layer of their own
static var QUIET := false     # working, but nobody is ill: beds made, medics wait (game)


## Medic i stands at the post and treats: what that medic handles follows the loop, else it rests.
static func doing(i: int) -> bool:
	return not QUIET and posted(i)


## Patients in bed and on the couch. In the game a damaged clinic has been cleared.
static func treated() -> bool:
	return not QUIET and LSTATE != "off" and not (GAME and LSTATE == "damaged")
const MED1 := {"top": SCRUB, "legs": Color8(36, 74, 92), "skin": Color8(196, 144, 106), "hair": Color8(30, 98, 118), "style": "short", "sc": 1.0, "mask": true, "glove": Color8(236, 240, 244), "shoe": Color8(236, 238, 236)}
const MED2 := {"top": Color8(246, 248, 246), "legs": NAVY, "skin": Color8(236, 190, 152), "hair": Color8(110, 58, 30), "style": "short", "sc": 1.0, "coat": true, "badge": GREENX, "shoe": Color8(40, 40, 46)}


static func spec() -> Dictionary:
	return {
		"name": "CLINIC WING - TWO MEDICS, THREE BEDS", "file": "life_clinic", "key": 0.3, "hall": _wing, "worker_s": 30.0,
		"lamps": [], "bunker_fixtures": false,
		"machines": [{"title": "", "at": [2.2, 1.4, 0.0], "size": [10, 10]}],   # the one light pool over the wing
		"close": [
			{"title": "WARD - BED + DRIP + MONITOR + CURTAIN + GAS OUTLETS", "at": [1.05, 0.45, 1.0], "size": [100, 74]},
			{"title": "MEDICINE CABINET (12 VIALS) - COUNTER - STERILIZER - FRIDGE - SINK", "at": [3.05, 0.3, 1.1], "size": [100, 74]},
			{"title": "TREATMENT COUCH - EXAM LAMP - DRESSING TROLLEY", "at": [2.35, 1.72, 1.2], "size": [100, 74]},
			{"title": "TRIAGE DESK - SCALE - WAITING BENCH - SUPPLIES - OXYGEN", "at": [0.55, 1.85, 0.9], "size": [100, 74]},
		],
		"cycles": [
			{"id": "medic_dressing", "s": 30.0, "title": "MEDIC 1 - UNWINDS THE OLD BANDAGE, CLEANS THE WOUND, TAKES A DRESSING, PRESSES IT ON, WINDS THE NEW BANDAGE, NOTES IT", "at": [2.35, 1.6, 0.9], "size": [96, 80]},
			{"id": "medic_ward", "s": 30.0, "title": "MEDIC 2 - TAKES A VIAL, FILLS THE SYRINGE, INJECTS INTO THE DRIP, CHARTS, SWAPS A USED TRAY FOR A STERILE ONE", "at": [2.3, 0.7, 0.9], "size": [150, 100]},
		],
		"steps": [
			"THE SICK COME IN FROM THE HALL (GREEN CROSS AT THE DOOR), ARE WEIGHED AND NOTED AT THE DESK AND WAIT ON THE BENCH",
			"MEDIC 1 (TEAL, MASK, GLOVES) TREATS AT THE COUCH; MEDIC 2 (WHITE COAT) GIVES MEDICINE IN THE WARD",
			"EVERY DOSE IS DRAWN FROM A VIAL OF THE CABINET: IT HOLDS 12, THE ROWS SHOW HOW MANY ARE LEFT",
			"DRIPS FEED THE PATIENTS IN BED, MONITORS SHOW THE PULSE, OXYGEN COMES BY THE WALL PIPE FROM THE CYLINDERS",
			"USED INSTRUMENTS GO THROUGH THE STEAM STERILIZER AND BACK TO THE COUNTER",
		],
	}


# ------------------------------------------------------------------ picture
static func canvas() -> void:
	CW = 760
	CH = 500
	ORG = Vector2(360, 190)
	CROP = Rect2i(0, 0, CW, CH)


## Rock cut to floor level around the wing, a strip of the hall in front, the wing's floor and its two back walls.
static func ground(stage: int) -> Image:
	var key := "%s%d" % [SIDE, stage]
	if _bg.has(key):
		return (_bg[key] as Image).duplicate()
	var img := Image.create(CW, CH, false, Image.FORMAT_RGBA8)
	img.fill(BG)
	for y in range(-6, 8):
		for x in range(-8, 12):
			var ins := x >= 0 and x < 4 and y >= 0 and y < 3
			var dx := maxi(0, maxi(-x, x - 3))
			var dy := maxi(0, maxi(-y, y - 3))
			var a := clampf(1.15 - 0.17 * maxf(dx, dy) - 0.04 * minf(dx, dy), 0.0, 1.0)
			if ins and stage >= 2 or (x >= 4 if SIDE == "w" else y >= 3):
				_blit(img, _tile("conc", x, y), iso(x, y) - Vector2(32, 0), Color(1, 1, 1, 1.0 if ins else a))
			elif ins:
				_blit(img, _tile("rock", x, y), iso(x, y) - Vector2(32, 0), Color(1.25, 1.2, 1.12))
			elif a > 0.0:
				_blit(img, _tile("rock", x, y), iso(x, y) - Vector2(32, 0), Color(0.47, 0.48, 0.5, a))
	var laid: Array = []
	if stage >= 3:
		laid.append_array(slab(0.1, 0.1, 4.0, 3.0, Color8(150, 170, 160), 0.08))
		laid.append_array(slab(2.2, 1.15, 3.7, 2.35, Color8(188, 196, 180), 0.08))
		laid.append_array(slab(0.14, 0.14, 2.05, 0.86, Color8(166, 184, 186), 0.08))
	_paint(img, laid + way(SIDE, stage))
	_sprite(img, "wall_corner", Vector2.ZERO)
	for x in 4:
		_sprite(img, "wall_x_plain", Vector2(x, 0))
	for y in 3:
		_sprite(img, "wall_y_plain", Vector2(0, y))
	_bg[key] = img
	return img.duplicate()


## The green way on the floor from the hall door to desk, couch and ward.
static func way(side: String, stage: int) -> Array:
	var out: Array = []
	if stage < 3 or side == "":
		return out
	var e := 0.12 if GAME else 1.4                  # in the game it ends at the threshold
	for i in 3:
		var d := 0.012 * i
		if side == "w":
			out.append_array(rect_segs(1.3, 1.04 + d, 3.46, 1.05 + d, BAND))
			out.append_array(rect_segs(3.45 + d, 1.05, 3.46 + d, 1.5, BAND))
			out.append_array(rect_segs(3.45, 1.5 + d, 4.0 + e, 1.51 + d, BAND))
		else:
			out.append_array(rect_segs(1.3 + d, 1.04, 1.31 + d, 2.1, BAND))
			out.append_array(rect_segs(1.3, 2.1 + d, 2.33, 2.11 + d, BAND))
			out.append_array(rect_segs(2.32 + d, 2.1, 2.33 + d, 3.0 + e, BAND))
	return out


static func wing(sp: Dictionary, state: String, stage: int, ph: float, wph: float) -> Image:
	LSTATE = state
	BSTAGE = stage
	PH = ph
	WPH = wph
	SIGNS = []
	BRIGHT = []
	_labels = []
	_T = M.pose(ORG, 0.0)
	var img := ground(stage)
	var S: Array = []
	_wing(S)
	_blit(img, _render(S, true, 3), Vector2.ZERO)
	shine(img, sp, state, stage)
	if not SIGNS.is_empty():
		var S2: Array = []
		for c in SIGNS:
			(c as Callable).call(S2)
		_blit(img, _render(S2, false, 3), Vector2.ZERO)
	return img


## The state's light: the kit's, a dark room before the lamps are on, and red battery lamps on the walls without power.
static func shine(img: Image, sp: Dictionary, state: String, stage: int) -> void:
	light(img, sp, state, stage)
	if stage == 3:
		_dim(img, Color(0.02, 0.03, 0.06, 0.42))
	elif state == "off":
		_dim(img, Color(0.02, 0.03, 0.06, 0.55))
	elif state == "power" and stage >= 4:
		for l in WALL_LAMPS:
			_wall_lamp(img, iso(l[0], l[1], l[2] * 9.8))
		for b in BRIGHT:
			_torch_light(img, iso(b[0], b[1], b[2] * 9.8), b[3])


const WALL_LAMPS := [[1.98, 0.14, 2.42], [0.14, 1.75, 2.42]]


## What a torch shows in the dark room: its own colours again, less and less toward the edge.
static func _torch_light(img: Image, c: Vector2, r: float) -> void:
	for y in range(int(-r * 0.7), int(r * 0.7) + 1):
		for x in range(int(-r), int(r) + 1):
			var p := Vector2i(int(c.x) + x, int(c.y) + y)
			var k := clampf(1.0 - Vector2(x, y / 0.7).length() / r, 0.0, 1.0)
			if k > 0.0 and Rect2i(Vector2i.ZERO, img.get_size()).has_point(p):
				var o := img.get_pixelv(p)
				k = smoothstep(0.0, 0.8, k)
				img.set_pixelv(p, Color(minf(1.0, o.r * (1.0 + 1.75 * k)), minf(1.0, o.g * (1.0 + 1.45 * k)), minf(1.0, o.b * (1.0 + 0.8 * k)), o.a))


static func _wall_lamp(img: Image, c: Vector2) -> void:
	for y in range(-22, 27):
		for x in range(-26, 27):
			var d := Vector2(x / 26.0, (y - 4) / 22.0).length()
			var p := Vector2i(int(c.x) + x, int(c.y) + y)
			if d < 1.0 and Rect2i(Vector2i.ZERO, img.get_size()).has_point(p):
				var o := img.get_pixelv(p)
				var k := (1.0 - d) * (1.0 - d) * 0.5
				img.set_pixelv(p, Color(o.r + k * 0.8, o.g + k * 0.12, o.b + k * 0.08, o.a))
	img.fill_rect(Rect2i(int(c.x) - 1, int(c.y) - 1, 3, 2), Color8(255, 92, 70))


static func on() -> bool:
	return lit()


static func stock() -> int:                         # vials in the cabinet
	if BSTAGE < 4 or LSTATE == "input":
		return 0
	return 9 if STORE < 0.0 else int(round(STORE * 12.0))


static func _wing(S: Array) -> void:
	WSEC = 30.0
	REC_SRC = "clinic shell"
	_shell(S)
	if BSTAGE == 1:
		_dig(S)
	if BSTAGE == 2:
		_frames_up(S)
	if BSTAGE < 3:
		return
	REC_SRC = "clinic ward"
	for i in 3:
		_bed(S, i)
	REC_SRC = "clinic pharmacy"
	_pharmacy(S)
	REC_SRC = "clinic treatment"
	_treatment(S)
	REC_SRC = "clinic front"
	_front(S)
	if BSTAGE < 4:
		return
	REC_SRC = "clinic people"
	if GAME:
		_game_medics(S)
	else:
		_crew(S)
	_state(S)
	_marks()


# ------------------------------------------------------------------ shell and stages
static func _shell(S: Array) -> void:
	var pt := M.part(S, 1, -0.4)
	if BSTAGE >= 3:
		bx(pt, 0.1, 4.0, 0.08, 0.1, 0.0, 2.7, CLAD)
		bx(pt, 0.08, 0.1, 0.1, 3.0, 0.0, 2.7, CLAD)
		for x in range(1, 10):
			ln(pt, Vector3(0.1 + 0.4 * x, 0.102, 0.12), Vector3(0.1 + 0.4 * x, 0.102, 2.7), CLAD.darkened(0.14), Vector3(0, 1, 0))
		for y in range(1, 8):
			ln(pt, Vector3(0.102, 0.1 + 0.4 * y, 0.12), Vector3(0.102, 0.1 + 0.4 * y, 2.7), CLAD.darkened(0.14), Vector3(1, 0, 0))
		bx(pt, 0.1, 4.0, 0.1, 0.105, 0.95, 1.12, BAND)
		bx(pt, 0.1, 0.105, 0.1, 3.0, 0.95, 1.12, BAND)
		bx(pt, 0.1, 4.0, 0.1, 0.11, 0.0, 0.14, Color8(92, 104, 102))
		bx(pt, 0.1, 0.11, 0.1, 3.0, 0.0, 0.14, Color8(92, 104, 102))
		# light strips on the cladding's top edge
		for x in [0.3, 1.6, 2.9]:
			bx(pt, x, x + 0.8, 0.1, 0.16, 2.72, 2.84, Color8(255, 250, 226) if on() else STEEL_D)
		for y in [0.5, 1.9]:
			bx(pt, 0.1, 0.16, y, y + 0.8, 2.72, 2.84, Color8(255, 250, 226) if on() else STEEL_D)
	if LSTATE == "power" and BSTAGE >= 4:
		for l in WALL_LAMPS:
			bx(pt, l[0] - 0.04, l[0] + 0.04, l[1] - 0.04, l[1] + 0.02, l[2] - 0.16, l[2] + 0.1, HAZ_K)
	if SIDE != "":
		_hall_side(S, SIDE)


## The hall wall cut to a stub, with the doorway and the lit green cross beside it. a runs along the wall, d out into the hall.
static func _hall_side(S: Array, side: String) -> void:
	var g := M.part(S, 1)
	var c := Color8(126, 130, 124)
	var west := side == "w"
	var a0 := 1.2 if west else 2.2                      # the opening, in the tile the digging rules open
	var a1 := a0 + 0.6
	var box := func(p0: float, p1: float, d0: float, d1: float, z0: float, z1: float, col: Color) -> void:
		if west:
			bx(g, 4.0 + d0, 4.0 + d1, p0, p1, z0, z1, col)
		else:
			bx(g, p0, p1, 3.0 + d0, 3.0 + d1, z0, z1, col)
	var at := func(p: float, d: float, z: float) -> Vector3: return Vector3(4.0 + d, p, z) if west else Vector3(p, 3.0 + d, z)
	var nrm := Vector3(1, 0, 0) if west else Vector3(0, 1, 0)
	var h := 0.95
	var ends := [a0 - 0.2, a1 + 0.2] if GAME else ([-3.0, 6.0] if west else [-2.0, 6.0])   # in the game the view draws the wall beside the door's tile
	for r in [[ends[0], a0], [a1, ends[1]]]:
		box.call(r[0], r[1], 0.0, 0.1, 0.0, h, c)
		var x := ceilf(r[0])
		while x < r[1] and not GAME:
			ln(g, at.call(x, 0.102, 0.0), at.call(x, 0.102, h), c.darkened(0.35), nrm)
			x += 1.0
	if BSTAGE < 3:
		return
	for x in [a0 - 0.04, a1]:
		box.call(x, x + 0.05, -0.03, 0.13, 0.0, 2.35, Color8(84, 96, 96))
		for i in 4:
			ln(g, at.call(x, 0.132, 0.2 + 0.22 * i), at.call(x + 0.05, 0.132, 0.32 + 0.22 * i), YEL, nrm)
	box.call(a0 - 0.04, a1 + 0.05, 0.02, 0.08, 2.3, 2.42, Color8(84, 96, 96))
	# glass leaf, slid open along the wall; lit green cross on its post
	var l0: Vector3 = at.call(a1 + 0.06, 0.14, 0.0)
	var l1: Vector3 = at.call(a1 + 0.6, 0.14, 0.0)
	pane(g, Vector2(l0.x, l0.y), Vector2(l1.x, l1.y), 0.05, 2.1, Color(0.62, 0.86, 0.86, 0.34))
	for z in [0.05, 2.1]:
		ln(g, at.call(a1 + 0.06, 0.142, z), at.call(a1 + 0.6, 0.142, z), SS, nrm)
	box.call(a0 - 0.32, a0 - 0.08, 0.04, 0.1, 1.5, 2.4, Color8(242, 246, 242) if on() else Color8(110, 116, 114))
	box.call(a0 - 0.22, a0 - 0.18, 0.05, 0.09, 0.0 if GAME else 0.95, 1.5, STEEL_D)
	cross(g, at.call(a0 - 0.2, 0.104, 1.95), "x" if west else "y", 0.28, GREENX if on() else GREENX.darkened(0.5))


static func _dig(S: Array) -> void:
	var pt := M.part(S, 1)
	for q in [[0.9, 0.8, 0.28], [3.2, 1.0, 0.34], [2.7, 2.3, 0.24]]:    # spoil
		cz(pt, q[0], q[1], 0.0, 0.55, q[2] * 4.0, Color8(104, 86, 66), 9, q[2] * 1.2)
		for i in 5:
			var a: float = i * 1.4 + q[0]
			bx(pt, q[0] + cos(a) * q[2], q[0] + cos(a) * q[2] + 0.06, q[1] + sin(a) * q[2], q[1] + sin(a) * q[2] + 0.06, 0.0, 0.18, Color8(122, 112, 98))
	# steel ribs against the raw rock, a barrow, a drill on its tripod, survey tapes
	for x in [0.15, 1.4, 2.65, 3.9]:
		bx(pt, x, x + 0.05, 0.1, 0.16, 0.0, 3.4, STEEL)
	for y in [1.2, 2.4]:
		bx(pt, 0.1, 0.16, y, y + 0.05, 0.0, 3.4, STEEL)
	var b := Vector2(1.75, 1.7)
	pg(pt, [Vector3(b.x, b.y, 0.45), Vector3(b.x + 0.26, b.y, 0.45), Vector3(b.x + 0.2, b.y + 0.14, 0.3), Vector3(b.x + 0.04, b.y + 0.14, 0.3)], YEL.darkened(0.2), Vector3(0, 1, 0))
	bx(pt, b.x, b.x + 0.26, b.y, b.y + 0.14, 0.32, 0.5, YEL)
	cz(pt, b.x + 0.13, b.y + 0.07, 0.5, 0.66, 0.36, Color8(104, 86, 66), 8, 0.1)
	cyh(pt, Vector3(b.x + 0.3, b.y + 0.05, 0.16), Vector3(b.x + 0.3, b.y + 0.09, 0.16), 0.16, HAZ_K, 8)
	for d in [0.02, 0.12]:
		rod(pt, Vector3(b.x, b.y + d, 0.42), Vector3(b.x - 0.22, b.y + d, 0.62), 0.04, STEEL_D)
	for a in [0.0, 2.1, 4.2]:
		rod(pt, Vector3(3.5, 0.5, 1.2), Vector3(3.5 + 0.18 * cos(a), 0.5 + 0.18 * sin(a), 0.0), 0.05, STEEL_L)
	rod(pt, Vector3(3.5, 0.62, 1.2), Vector3(3.5, 0.14, 1.35), 0.12, ORANGE)
	for e in _zones():
		for s in [[e[0], e[2], e[1], e[2]], [e[0], e[3], e[1], e[3]], [e[0], e[2], e[0], e[3]], [e[1], e[2], e[1], e[3]]]:
			ln(pt, Vector3(s[0], s[1], 0.03), Vector3(s[2], s[3], 0.03), YEL, Vector3(0, 0, 1))


static func _zones() -> Array:
	var out: Array = [[2.4, 2.96, 1.65, 1.87], [2.2, 3.95, 0.12, 0.32], [0.46, 0.92, 1.7, 1.92]]
	for x in BED_XS:
		out.append([x - 0.12, x + 0.12, 0.16, 0.7])
	return out


static func _frames_up(S: Array) -> void:
	var pt := M.part(S, 1)
	for i in 14:                                    # studs and rails for the cladding
		bx(pt, 0.12 + 0.295 * i, 0.14 + 0.295 * i, 0.1, 0.13, 0.0, 2.7, STEEL_L)
	for i in 10:
		bx(pt, 0.1, 0.13, 0.15 + 0.31 * i, 0.17 + 0.31 * i, 0.0, 2.7, STEEL_L)
	for z in [0.05, 1.35, 2.65]:
		bx(pt, 0.1, 4.0, 0.1, 0.12, z, z + 0.06, STEEL)
		bx(pt, 0.1, 0.12, 0.1, 3.0, z, z + 0.06, STEEL)
	for e in _zones():
		for s in [[e[0], e[2], e[1], e[2]], [e[0], e[3], e[1], e[3]], [e[0], e[2], e[0], e[3]], [e[1], e[2], e[1], e[3]]]:
			ln(pt, Vector3(s[0], s[1], 0.03), Vector3(s[2], s[3], 0.03), YEL, Vector3(0, 0, 1))
	for y in [1.05, 1.1]:                           # floor pipes for water and drain, not yet covered
		rod(pt, Vector3(0.15, y, 0.06), Vector3(3.9, y, 0.06), 0.05, PERM if y < 1.08 else STEEL_D)
	rod(pt, Vector3(3.85, 1.05, 0.06), Vector3(3.85, 0.15, 0.06), 0.05, PERM)
	for i in 5:                                     # stacked cladding sheets, a trestle with a saw
		bx(pt, 0.5, 1.2, 1.5 + 0.0 * i, 1.9, 0.05 + 0.07 * i, 0.1 + 0.07 * i, CLAD.darkened(0.05 * (i % 2)))
	table(pt, 2.3, 2.9, 1.5, 1.75, PLY)
	bx(pt, 2.35, 2.85, 1.54, 1.7, 0.74, 0.79, CLAD)
	cyh(pt, Vector3(2.6, 1.6, 0.85), Vector3(2.6, 1.63, 0.85), 0.18, SS, 10)
	bx(pt, 2.55, 2.65, 1.63, 1.68, 0.85, 1.0, ORANGE)
	for i in 3:
		cz(pt, 3.4 + 0.16 * i, 2.3, 0.0, 0.45, 0.24, [Color8(150, 170, 160), CLAD, BAND][i], 10)


# ------------------------------------------------------------------ ward
static func _bed(S: Array, i: int) -> void:
	var x: float = BED_XS[i]
	var pt := M.part(S, 1)
	var y0 := 0.18
	var y1 := 0.72
	for c in [[x - 0.11, y0 + 0.02], [x + 0.09, y0 + 0.02], [x - 0.11, y1 - 0.04], [x + 0.09, y1 - 0.04]]:
		cz(pt, c[0] + 0.01, c[1], 0.0, 0.12, 0.06, HAZ_K, 6)
		rod(pt, Vector3(c[0] + 0.01, c[1], 0.1), Vector3(c[0] + 0.01, c[1], 0.45), 0.04, SS)
	bx(pt, x - 0.12, x + 0.12, y0, y1, 0.42, 0.52, SS_D)
	bx(pt, x - 0.12, x + 0.12, y0 - 0.02, y0, 0.4, 1.1, Color8(176, 206, 204))
	bx(pt, x - 0.12, x + 0.12, y1, y1 + 0.015, 0.4, 0.8, Color8(176, 206, 204))
	var q := M.part(S, 1, 0.04)
	bx(q, x - 0.112, x + 0.112, y0, y1 - 0.01, 0.52, 0.64, Color8(236, 240, 238) if BSTAGE >= 4 else Color8(70, 104, 126))
	# monitor, gas and lamp panel on the wall; drip stand
	bx(pt, x - 0.16, x + 0.16, 0.1, 0.13, 1.28, 1.42, SS)
	dot(pt, x - 0.1, 0.132, 1.35, GREENX)
	dot(pt, x - 0.04, 0.132, 1.35, CWHITE)
	dot(pt, x + 0.04, 0.132, 1.35, PERM)
	bx(pt, x + 0.02, x + 0.16, 0.1, 0.17, 1.55, 1.98, Color8(60, 68, 72))
	var live: bool = on() and BSTAGE >= 4 and i != 2 and treated()
	pg(pt, [Vector3(x + 0.03, 0.172, 1.6), Vector3(x + 0.15, 0.172, 1.6), Vector3(x + 0.15, 0.172, 1.93), Vector3(x + 0.03, 0.172, 1.93)], Color8(10, 40, 40) if live else Color8(24, 28, 30), Vector3(0, 1, 0))
	if live:
		var last := Vector3(x + 0.032, 0.174, 1.76)
		for k in 7:
			var u := k / 6.0
			var bt := fposmod(u * 2.0 - mq() * WSEC * 1.2 + i * 0.37, 1.0)
			var z := 1.74 + (0.14 if bt < 0.14 else (-0.07 if bt < 0.28 else 0.0))
			var p := Vector3(x + 0.032 + 0.116 * u, 0.174, z)
			ln(pt, last, p, Color8(110, 255, 150), Vector3(0, 1, 0))
			last = p
	# curtain rail over the foot end, curtain gathered at the wall
	var cx := x + 0.3
	if i < 2:
		bx(q, cx - 0.012, cx + 0.012, 0.12, 0.27, 0.25, 2.15, Color8(116, 176, 176))
		for k in 3:
			ln(q, Vector3(cx + 0.014, 0.15 + 0.045 * k, 0.28), Vector3(cx + 0.014, 0.15 + 0.045 * k, 2.12), Color8(84, 140, 144), Vector3(1, 0, 0))
	ln(q, Vector3(cx, 0.12, 2.2), Vector3(cx, 0.86, 2.2), SS)
	ln(q, Vector3(x - 0.3, 0.86, 2.2), Vector3(cx, 0.86, 2.2), SS)
	if BSTAGE < 4:
		return
	bx(q, x - 0.08, x + 0.08, y0 + 0.01, y0 + 0.1, 0.64, 0.74, CWHITE)
	var bc: Color = [Color8(96, 148, 170), Color8(214, 178, 96), Color8(96, 148, 170)][i]
	var br := sin(TAU * mq() * WSEC / 5.0 + i * 1.7)
	if i == 0 and treated():
		sleeper(q, x, 0.3, 0.64, N, who(5, false, true), bc, br)
	elif i == 1 and treated():
		sleeper(q, x, 0.32, 0.64, N, who(9), bc, br, 0.8)
	else:                                           # free bed, made
		bx(q, x - 0.114, x + 0.114, y0 + 0.16, y1 - 0.008, 0.56, 0.68, bc)
		bx(q, x - 0.115, x + 0.115, y0 + 0.16, y0 + 0.21, 0.56, 0.7, CWHITE)
	if i < 2:
		var sx := x + 0.18
		var sy := 0.34
		cz(pt, sx, sy, 0.0, 0.06, 0.2, STEEL_D, 6)
		rod(pt, Vector3(sx, sy, 0.05), Vector3(sx, sy, 2.02), 0.035, SS)
		ln(pt, Vector3(sx - 0.03, sy + 0.02, 2.0), Vector3(sx + 0.05, sy + 0.02, 2.0), SS)
		bx(q, sx - 0.028, sx + 0.028, sy + 0.01, sy + 0.03, 1.6, 1.96, Color8(206, 234, 240))
		var dose := 0.0
		if doing(1) and i == 1:                     # the medicine colours the drip for a while after the injection
			var st := s_ward()
			dose = ss(0.4, 1.0, prog(st, "inject")) * (1.0 - prog(st, "to_k"))
		bx(q, sx - 0.026, sx + 0.026, sy + 0.03, sy + 0.034, 1.62, 1.78, Color8(150, 206, 226).lerp(AMB, dose))
		bx(q, sx - 0.008, sx + 0.012, sy + 0.012, sy + 0.028, 1.38, 1.52, CWHITE)
		if moving() and treated():
			dot(q, sx, sy + 0.03, 1.48 - 0.1 * fposmod(mq() * WSEC * 1.0, 1.0), PERM)
		var a := Vector3(sx, sy + 0.02, 1.38)
		var e := Vector3(x + 0.07, 0.42, 0.86) if treated() else Vector3(sx + 0.02, sy + 0.03, 0.9)   # to the arm, or hung up
		for k in 5:
			var u0 := k / 5.0
			var u1 := (k + 1) / 5.0
			ln(q, a.lerp(e, u0) - Vector3(0, 0, 0.3 * sin(PI * u0)), a.lerp(e, u1) - Vector3(0, 0, 0.3 * sin(PI * u1)), Color8(236, 244, 246))


# ------------------------------------------------------------------ pharmacy, counter, sterilizer
static func _pharmacy(S: Array) -> void:
	var pt := M.part(S, 1)
	var full := BSTAGE >= 4
	# medicine cabinet: glass front, 3 shelves of 4 vials
	var st := s_ward()
	var open := 0.0
	if doing(1):
		open = ss(0.0, 0.35, prog(st, "vial")) * (1.0 - ss(0.6, 1.0, prog(st, "ret")))
	bx(pt, 2.18, 2.66, 0.12, 0.14, 0.0, 2.2, Color8(204, 214, 212))
	for x in [2.18, 2.64]:
		bx(pt, x, x + 0.02, 0.12, 0.27, 0.0, 2.2, Color8(222, 230, 226))
	bx(pt, 2.18, 2.66, 0.12, 0.27, 2.16, 2.24, Color8(222, 230, 226))
	cab(pt, 2.18, 2.66, 0.12, 0.27, 0.0, 0.62, Color8(206, 218, 214), 2)
	pg(pt, [Vector3(2.2, 0.142, 0.62), Vector3(2.64, 0.142, 0.62), Vector3(2.64, 0.142, 2.16), Vector3(2.2, 0.142, 2.16)], Color8(255, 236, 190) if on() and full else Color8(76, 84, 84), Vector3(0, 1, 0))
	var n := stock()
	if doing(1) and prog(st, "vial") > 0.55 and prog(st, "ret") < 0.5:
		n -= 1                                      # the vial in use goes back on the shelf after the draw
	for r in 3:
		var z := 0.68 + 0.5 * r
		bx(pt, 2.2, 2.64, 0.14, 0.26, z - 0.04, z, SS)
		for k in 4:
			var vx := 2.255 + 0.11 * k
			if r * 4 + k < n:
				cz(pt, vx, 0.2, z, z + 0.26, 0.13, AMB, 7)
				cz(pt, vx, 0.2, z + 0.26, z + 0.34, 0.08, [RED, PERM, GREENX][r], 6)
				ln(pt, Vector3(vx - 0.02, 0.236, z + 0.12), Vector3(vx + 0.02, 0.236, z + 0.12), CWHITE, Vector3(0, 1, 0))
			else:
				ln(pt, Vector3(vx - 0.02, 0.262, z - 0.02), Vector3(vx + 0.02, 0.262, z - 0.02), Color8(90, 96, 96), Vector3(0, 1, 0))
	var g := M.part(S, 1, 0.03)
	if not GAME:                                    # in the game the vials are a layer of their own: glass over them would show the empty shelf
		pane(g, Vector2(2.42, 0.275), Vector2(2.64, 0.275), 0.66, 2.14, Color(0.7, 0.9, 0.94, 0.2))
		pane(g, Vector2(2.2 - 0.0, 0.275), Vector2(2.42 - 0.2 * open, 0.275 + 0.16 * open), 0.66, 2.14, Color(0.7, 0.9, 0.94, 0.2))
	elif open > 0.05:
		var tip := Vector2(2.42 - 0.2 * open, 0.275 + 0.16 * open)
		for z in [0.66, 2.14]:
			ln(g, Vector3(2.2, 0.275, z), Vector3(tip.x, tip.y, z), SS)
		ln(g, Vector3(tip.x, tip.y, 0.66), Vector3(tip.x, tip.y, 2.14), SS)
	cross(pt, Vector3(2.42, 0.272, 0.36), "y", 0.13, GREENX)
	# counter with trays, sharps box, scales; the tray in the loop stands at its east end
	cab(pt, 2.74, 3.12, 0.12, 0.3, 0.0, 0.88, Color8(206, 218, 214), 3)
	bx(pt, 2.73, 3.13, 0.11, 0.31, 0.88, 0.93, Color8(110, 124, 126))
	bx(pt, 2.76, 3.1, 0.1, 0.18, 1.5, 1.95, Color8(222, 230, 226))
	for i in 3:
		ln(pt, Vector3(2.87 + 0.115 * i, 0.182, 1.52), Vector3(2.87 + 0.115 * i, 0.182, 1.93), Color8(150, 164, 162), Vector3(0, 1, 0))
	if full:
		bx(pt, 2.76, 2.82, 0.16, 0.22, 0.93, 1.2, HIVIS)
		bx(pt, 2.77, 2.81, 0.17, 0.21, 1.2, 1.23, RED)
		for i in 3:
			cz(pt, 2.86 + 0.04 * i, 0.17, 0.93, 1.1, 0.06, [CWHITE, AQUA, PURPLE][i], 6)
		if not doing(1) or prog(st, "take_t") < 0.6 or prog(st, "put_t") > 0.5:
			tray(pt, 2.98, 0.24, 0.93)
	# steam sterilizer: round door that swings, gauge, vent pipe into the wall
	var dr := 0.0
	if doing(1):
		dr = ss(0.0, 0.2, prog(st, "swap")) * (1.0 - ss(0.8, 1.0, prog(st, "swap")))
	bx(pt, 3.18, 3.46, 0.12, 0.34, 0.0, 1.75, SS)
	bx(pt, 3.18, 3.46, 0.34, 0.345, 0.0, 0.5, SS_D)
	cyh(pt, Vector3(3.32, 0.34, 1.02), Vector3(3.32, 0.352, 1.02), 0.52, SS_D.darkened(0.25), 18)
	if dr > 0.15:
		cyh(pt, Vector3(3.32, 0.353, 1.02), Vector3(3.32, 0.356, 1.02), 0.36, Color8(44, 40, 40), 14)
		for z in [0.9, 1.12]:
			ln(pt, Vector3(3.25, 0.358, z), Vector3(3.39, 0.358, z), SS, Vector3(0, 1, 0))
		var hx := 3.43
		var e := Vector2(hx - 0.2 * cos(dr * 1.7), 0.36 + 0.2 * sin(dr * 1.7))
		pg(g, [Vector3(hx, 0.36, 0.62), Vector3(e.x, e.y, 0.62), Vector3(e.x, e.y, 1.42), Vector3(hx, 0.36, 1.42)], SS.lightened(0.15), Vector3.ZERO)
		if moving():
			var q := M.part(S, 2)
			for i in 6:
				var u := fposmod(mq() * WSEC * 0.7 + i / 6.0, 1.0)
				glow(q, Vector3(3.32 + 0.03 * sin(i * 2.0), 0.4 + 0.08 * u, 1.35 + 1.4 * u), 0.3 + 0.7 * u, Color(0.95, 0.97, 0.98, 0.4 * (1.0 - u) * dr))
	else:
		var door_c := Color8(150, 158, 160)             # round grey door with a dark steel ring wheel; no spokes, so it never reads as a cross
		cyh(pt, Vector3(3.32, 0.353, 1.02), Vector3(3.32, 0.375, 1.02), 0.46, door_c, 18)
		cyh(pt, Vector3(3.32, 0.376, 1.02), Vector3(3.32, 0.384, 1.02), 0.29, STEEL_D.darkened(0.2), 14)
		cyh(pt, Vector3(3.32, 0.385, 1.02), Vector3(3.32, 0.388, 1.02), 0.19, door_c.lightened(0.1), 12)
		cyh(pt, Vector3(3.32, 0.389, 1.02), Vector3(3.32, 0.396, 1.02), 0.08, STEEL_D.darkened(0.2), 8)
	gauge(pt, 3.24, 0.346, 1.6, 0.1)
	dot(pt, 3.38, 0.346, 1.6, lc(Color8(255, 170, 60)))
	rod(pt, Vector3(3.42, 0.2, 1.75), Vector3(3.42, 0.2, 2.45), 0.06, SS_D)
	rod(pt, Vector3(3.42, 0.2, 2.45), Vector3(3.42, 0.1, 2.45), 0.06, SS_D)
	# fridge with a glass door, then the sink with its mirror
	bx(pt, 3.52, 3.7, 0.12, 0.29, 0.0, 1.7, Color8(232, 238, 238))
	pg(pt, [Vector3(3.54, 0.292, 0.25), Vector3(3.68, 0.292, 0.25), Vector3(3.68, 0.292, 1.5), Vector3(3.54, 0.292, 1.5)], Color8(150, 214, 240) if on() and full else Color8(54, 66, 74), Vector3(0, 1, 0))
	for r in 4:
		var z := 0.3 + 0.3 * r
		ln(pt, Vector3(3.54, 0.294, z), Vector3(3.68, 0.294, z), SS_D, Vector3(0, 1, 0))
		if full:
			for k in 3:
				bx(pt, 3.555 + 0.042 * k, 3.58 + 0.042 * k, 0.293, 0.296, z + 0.02, z + 0.17, [[RED, PURPLE, RED], [CWHITE, AQUA, CWHITE], [HIVIS, HIVIS, GREENX], [CWHITE, RED, AQUA]][r][k])
	cab(pt, 3.75, 3.97, 0.12, 0.28, 0.0, 0.84, Color8(206, 218, 214), 2)
	bx(pt, 3.74, 3.98, 0.11, 0.29, 0.84, 0.9, CWHITE)
	bx(pt, 3.79, 3.93, 0.16, 0.26, 0.9, 0.905, SS_D)
	rod(pt, Vector3(3.86, 0.13, 0.9), Vector3(3.86, 0.13, 1.18), 0.04, SS)
	rod(pt, Vector3(3.86, 0.13, 1.18), Vector3(3.86, 0.2, 1.14), 0.04, SS)
	pg(pt, [Vector3(3.78, 0.108, 1.35), Vector3(3.95, 0.108, 1.35), Vector3(3.95, 0.108, 2.0), Vector3(3.78, 0.108, 2.0)], Color8(150, 200, 214) if on() else Color8(66, 84, 92), Vector3(0, 1, 0))


static func tray(pt: Dictionary, x: float, y: float, z: float) -> void:
	bx(pt, x - 0.05, x + 0.05, y - 0.03, y + 0.03, z, z + 0.08, SS)
	for i in 4:
		ln(pt, Vector3(x - 0.035 + 0.023 * i, y - 0.02, z + 0.09), Vector3(x - 0.035 + 0.023 * i, y + 0.02, z + 0.09), CWHITE if i % 2 == 0 else STEEL_D, Vector3(0, 0, 1))


# ------------------------------------------------------------------ treatment couch
static func bandage() -> float:                     # 0..1 of the shin wrapped
	if not doing(0):
		return 1.0
	var st := s_dress()
	return 1.0 - prog(st, "unwind") + prog(st, "wind")


static func _treatment(S: Array) -> void:
	var pt := M.part(S, 1)
	var x0 := 2.4
	var x1 := 2.94
	# couch: cupboard base with drawers, padded top, raised head part, paper sheet
	bx(pt, x0 + 0.05, x1 - 0.05, 1.68, 1.84, 0.0, 0.62, Color8(206, 218, 214))
	for i in 3:
		bx(pt, x0 + 0.07 + 0.145 * i, x0 + 0.2 + 0.145 * i, 1.84, 1.845, 0.12, 0.54, Color8(228, 236, 232))
		dot(pt, x0 + 0.135 + 0.145 * i, 1.847, 0.44, STEEL_D)
	bx(pt, x0, x1 - 0.16, 1.66, 1.86, 0.62, 0.78, Color8(44, 108, 122))
	pg(pt, [Vector3(x1 - 0.16, 1.66, 0.78), Vector3(x1, 1.66, 1.08), Vector3(x1, 1.86, 1.08), Vector3(x1 - 0.16, 1.86, 0.78)], Color8(60, 130, 142), Vector3.ZERO)
	pg(pt, [Vector3(x1 - 0.16, 1.86, 0.62), Vector3(x1, 1.86, 0.92), Vector3(x1, 1.86, 1.08), Vector3(x1 - 0.16, 1.86, 0.78)], Color8(34, 86, 98), Vector3(0, 1, 0))
	if BSTAGE >= 4:
		bx(pt, x0 + 0.01, x1 - 0.17, 1.69, 1.83, 0.78, 0.79, Color8(244, 246, 242))
		bx(pt, x0 + 0.02, x0 + 0.03, 1.69, 1.83, 0.45, 0.79, Color8(244, 246, 242))
	# exam lamp: foot, column, jointed arm, head over the leg
	cz(pt, 3.08, 1.56, 0.0, 0.08, 0.28, STEEL_D, 10)
	rod(pt, Vector3(3.08, 1.56, 0.05), Vector3(3.08, 1.56, 2.0), 0.05, SS)
	rod(pt, Vector3(3.08, 1.56, 2.0), Vector3(3.06, 1.58, 2.7), 0.05, SS)
	rod(pt, Vector3(3.06, 1.58, 2.7), Vector3(2.88, 1.7, 2.6), 0.05, SS)
	cz(pt, 2.86, 1.7, 2.42, 2.58, 0.28, CWHITE, 12, 0.14)
	if on() and BSTAGE >= 4 and LSTATE != "idle" and treated():
		cz(pt, 2.86, 1.7, 2.39, 2.42, 0.24, Color8(255, 250, 210), 12)
		var gl := M.part(S, 2)
		pg(gl, [Vector3(2.82, 1.7, 2.4), Vector3(2.9, 1.7, 2.4), Vector3(2.7, 1.78, 0.85), Vector3(2.4, 1.78, 0.85)], Color(1.0, 0.98, 0.8, 0.13), Vector3.ZERO)
	# dressing trolley, bin with a lid, stool
	var tx := 1.7                                   # trolley: two flat shelves on four thin legs, clear floor to the couch
	var ty := 1.5
	for c in [[0.0, 0.0], [0.2, 0.0], [0.0, 0.14], [0.2, 0.14]]:
		rod(pt, Vector3(tx + c[0], ty + c[1], 0.0), Vector3(tx + c[0], ty + c[1], 0.86), 0.025, SS_D)
	for z in [0.24, 0.84]:
		bx(pt, tx - 0.01, tx + 0.21, ty - 0.01, ty + 0.15, z, z + 0.05, SS)
	if BSTAGE >= 4:
		bx(pt, tx - 0.014, tx + 0.214, ty - 0.014, ty + 0.154, 0.89, 0.92, Color8(248, 250, 248))      # cloth, one blue bowl, one roll
		cz(pt, tx + 0.055, ty + 0.075, 0.92, 1.06, 0.2, Color8(52, 128, 206), 10, 0.26)
		cyh(pt, Vector3(tx + 0.13, ty + 0.09, 1.0), Vector3(tx + 0.19, ty + 0.09, 1.0), 0.09, CWHITE, 8)
	cz(pt, 2.14, 1.98, 0.0, 0.55, 0.17, HIVIS, 10)
	cz(pt, 2.14, 1.98, 0.55, 0.6, 0.18, HAZ_K, 10)
	cz(pt, 2.72, 2.1, 0.0, 0.05, 0.22, STEEL_D, 8)
	rod(pt, Vector3(2.72, 2.1, 0.05), Vector3(2.72, 2.1, 0.5), 0.05, SS)
	cz(pt, 2.72, 2.1, 0.5, 0.58, 0.2, Color8(44, 108, 122), 10)
	if BSTAGE < 4 or LSTATE == "nocrew" or LSTATE == "idle" or not treated():
		return
	_leg_patient(S, x0, x1)


## The patient with the wounded shin: trousers rolled up, leaning on the raised head part.
static func _leg_patient(S: Array, x0: float, x1: float) -> void:
	var q := M.part(S, 1, 0.06)
	var skin: Color = SKINS[1]
	var tr := Color8(92, 84, 70)
	var y := 1.74
	bx(q, x1 - 0.24, x1 - 0.12, y - 0.055, y + 0.055, 0.8, 1.02, tr)                    # hips
	pg(q, [Vector3(x1 - 0.18, y - 0.055, 0.95), Vector3(x1 - 0.05, y - 0.055, 1.3), Vector3(x1 - 0.05, y + 0.055, 1.3), Vector3(x1 - 0.18, y + 0.055, 0.95)], Color8(206, 116, 64), Vector3.ZERO)
	pg(q, [Vector3(x1 - 0.18, y + 0.055, 0.82), Vector3(x1 - 0.04, y + 0.055, 1.08), Vector3(x1 - 0.05, y + 0.055, 1.3), Vector3(x1 - 0.18, y + 0.055, 1.0)], Color8(180, 96, 52), Vector3(0, 1, 0))
	cz(q, x1 - 0.025, y, 1.22, 1.46, 0.115, skin, 8)
	cz(q, x1 - 0.015, y, 1.36, 1.5, 0.125, HAIRS[2], 8)
	var wince := 0.03 * sin(TAU * mq() * WSEC * 0.8) if doing(0) and prog(s_dress(), "clean") > 0.0 and prog(s_dress(), "clean") < 1.0 else 0.0
	rod(q, Vector3(x1 - 0.09, y + 0.07, 1.15), Vector3(x1 - 0.17, y + 0.085, 0.9 + wince), 0.06, Color8(206, 116, 64))
	bx(q, x1 - 0.36, x1 - 0.24, y - 0.05, y - 0.005, 0.8, 0.98, tr)
	bx(q, x1 - 0.5, x1 - 0.36, y - 0.045, y - 0.01, 0.8, 0.94, tr)                       # far leg
	bx(q, x1 - 0.28, x1 - 0.22, y + 0.01, y + 0.058, 0.8, 0.99, tr)
	bx(q, x1 - 0.3, x1 - 0.27, y + 0.006, y + 0.062, 0.8, 1.0, tr.lightened(0.2))         # rolled hem
	bx(q, x1 - 0.5, x1 - 0.3, y + 0.014, y + 0.054, 0.8, 0.94, skin)                    # shin
	bx(q, x1 - 0.53, x1 - 0.5, y + 0.014, y + 0.054, 0.8, 1.04, skin)
	bx(q, x1 - 0.53, x1 - 0.5, y - 0.045, y - 0.01, 0.8, 1.04, HAZ_K)
	var clean := 1.0
	var pad := 1.0
	if doing(0):
		clean = prog(s_dress(), "clean")
		pad = 1.0 if prog(s_dress(), "press") > 0.3 or prog(s_dress(), "unwind") < 1.0 else 0.0
	bx(q, x1 - 0.475, x1 - 0.345, y + 0.0545, y + 0.059, 0.81, 0.955, Color8(160, 12, 16).lerp(Color8(222, 52, 40), clean))   # the wound, on the near side
	bx(q, x1 - 0.475, x1 - 0.345, y + 0.012, y + 0.058, 0.94, 0.965, Color8(160, 12, 16).lerp(Color8(222, 52, 40), clean))    # and on top of the shin
	if pad > 0.5:
		bx(q, x1 - 0.474, x1 - 0.346, y + 0.012, y + 0.059, 0.82, 0.955, Color8(236, 226, 196))
	var b := bandage()
	if b > 0.02:
		bx(q, x1 - 0.49, x1 - 0.49 + 0.19 * b, y + 0.006, y + 0.066, 0.78, 0.985, Color8(255, 255, 252))
		for i in int(3.0 * b):
			ln(q, Vector3(x1 - 0.45 + 0.06 * i, y + 0.068, 0.8), Vector3(x1 - 0.435 + 0.06 * i, y + 0.068, 0.97), Color8(214, 220, 222), Vector3(0, 1, 0))


# ------------------------------------------------------------------ front: desk, scale, bench, oxygen, supplies
static func _front(S: Array) -> void:
	var pt := M.part(S, 1)
	var full := BSTAGE >= 4
	# oxygen cylinders in a rack, pipe along the wall to the bed panels
	for i in 3:
		cz(pt, 0.2, 1.0 + 0.11 * i, 0.05, 1.3, 0.17, CWHITE, 9)
		cz(pt, 0.2, 1.0 + 0.11 * i, 1.3, 1.45, 0.17, Color8(30, 34, 36), 9, 0.07)
		dot(pt, 0.21, 1.0 + 0.11 * i, 1.5, SS)
	bx(pt, 0.12, 0.27, 0.94, 1.28, 0.7, 0.75, STEEL_D)
	rod(pt, Vector3(0.14, 1.28, 1.58), Vector3(0.14, 0.13, 1.58), 0.05, GREENX)
	rod(pt, Vector3(0.14, 0.13, 1.58), Vector3(0.14, 0.13, 1.46), 0.05, GREENX)
	rod(pt, Vector3(0.14, 0.13, 1.46), Vector3(1.86, 0.13, 1.46), 0.05, GREENX)
	# supply shelves
	for y in [1.4, 2.0]:
		bx(pt, 0.12, 0.28, y, y + 0.02, 0.0, 1.8, Color8(222, 230, 226))
	for z in [0.1, 0.55, 1.0, 1.45]:
		bx(pt, 0.12, 0.28, 1.4, 2.02, z - 0.04, z, SS)
		if full:
			for i in 6:
				var c: Color = [CWHITE, AQUA, Color8(150, 190, 210), HIVIS, CWHITE, BAND][(i + int(z * 7.0)) % 6]
				bx(pt, 0.14, 0.26, 1.44 + 0.093 * i, 1.51 + 0.093 * i, z, z + 0.16 + 0.05 * ((i * 3 + int(z * 5.0)) % 4), c)
	# waiting bench
	bx(pt, 0.13, 0.3, 2.15, 2.9, 0.38, 0.46, PLY)
	bx(pt, 0.13, 0.15, 2.15, 2.9, 0.46, 0.9, PLY)
	for y in [2.2, 2.82]:
		bx(pt, 0.15, 0.28, y, y + 0.03, 0.0, 0.38, STEEL_D)
	# desk: screen, papers, lamp, chair; weighing scale with its column
	table(pt, 0.46, 0.92, 1.72, 1.93, Color8(196, 178, 146))
	bx(pt, 0.72, 0.90, 1.74, 1.92, 0.05, 0.7, Color8(206, 218, 214))
	bx(pt, 0.60, 0.64, 1.8, 1.84, 0.74, 0.86, HAZ_K)
	bx(pt, 0.52, 0.72, 1.8, 1.82, 0.86, 1.22, HAZ_K)
	pg(pt, [Vector3(0.53, 1.822, 0.88), Vector3(0.71, 1.822, 0.88), Vector3(0.71, 1.822, 1.2), Vector3(0.53, 1.822, 1.2)], Color8(150, 226, 214) if on() and full else Color8(30, 36, 38), Vector3(0, 1, 0))
	if full:
		bx(pt, 0.76, 0.84, 1.8, 1.88, 0.74, 0.76, CWHITE)
		bx(pt, 0.76, 0.84, 1.8, 1.88, 0.76, 0.78, Color8(212, 190, 120))
		bx(pt, 0.54, 0.68, 1.86, 1.9, 0.74, 0.76, STEEL_D)
	rod(pt, Vector3(0.88, 1.76, 0.74), Vector3(0.88, 1.76, 1.2), 0.03, STEEL_D)
	cz(pt, 0.86, 1.78, 1.12, 1.24, 0.16, WARM if on() else STEEL_D, 8, 0.07)
	chair(pt, 0.64, 2.08, N, Color8(44, 108, 122))
	bx(pt, 1.2, 1.32, 2.35, 2.47, 0.0, 0.1, SS_D)
	rod(pt, Vector3(1.26, 2.36, 0.1), Vector3(1.26, 2.36, 1.4), 0.05, SS)
	bx(pt, 1.21, 1.31, 2.35, 2.38, 1.4, 1.52, CWHITE)
	# wheelchair and stretcher folded at the wall by the door
	bx(pt, 3.3, 3.9, 2.72, 2.9, 0.62, 0.7, ORANGE)
	for x in [3.36, 3.84]:
		for y in [2.74, 2.88]:
			rod(pt, Vector3(x, y, 0.08), Vector3(x + (0.1 if x < 3.5 else -0.1), y, 0.62), 0.04, SS)
			cz(pt, x, y, 0.0, 0.1, 0.06, HAZ_K, 6)
	bx(pt, 3.36, 3.5, 2.74, 2.88, 0.7, 0.8, CWHITE)
	pot(pt, 3.12, 2.84, 1.1)


# ------------------------------------------------------------------ the two medics
const C_AT := Vector2(2.36, 0.48)
const B_AT := Vector2(1.42, 0.62)
const K_AT := Vector2(2.94, 0.5)
const V_AT := Vector2(3.3, 0.56)


static func s_ward() -> Array:
	var tr := {"prop": "tray", "lh": Vector3(2.4, -1.6, 2.0), "rh": Vector3(2.4, 1.6, 2.0)}
	var hold := func(u: float) -> Dictionary: return tr
	var w1 := {"id": "to_b", "walk": [C_AT, Vector2(2.1, 0.92), Vector2(1.42, 0.92), B_AT], "prop": "syringe", "lh": Vector3(0.6, -3.0, 0.6), "rh": Vector3(2.0, 1.8, 2.6)}
	var w2 := {"id": "to_k", "walk": [B_AT, Vector2(1.42, 0.92), Vector2(2.5, 0.92), K_AT]}
	var w3 := {"id": "to_v", "walk": [K_AT, V_AT]}
	w3.merge(tr)
	var w4 := {"id": "to_k2", "walk": [V_AT, K_AT]}
	w4.merge(tr)
	return [
		{"id": "vial", "w": 2.0, "at": C_AT, "yaw": N, "p": func(u):
			var r := ss(0.35, 0.55, u) - ss(0.6, 0.8, u)
			return p_stand(Vector3(1.8 + 0.8 * ss(0.0, 0.3, u) * (1.0 - ss(0.75, 1.0, u)), -2.4, 3.6), Vector3(1.4 + 2.2 * r, 1.4, 2.6 + 2.4 * r), {"prop": "vial" if u > 0.55 else ""})},
		{"id": "draw", "w": 2.4, "at": C_AT, "yaw": PI * 0.25, "p": func(u): return p_stand(Vector3(2.0, -0.6, 6.2), Vector3(2.0, 0.6, 3.6 - 0.9 * ss(0.2, 0.8, u)), {"prop": "syringe", "t": 1.2 * ss(0.2, 0.8, u)})},
		{"id": "ret", "w": 1.0, "at": C_AT, "yaw": N, "p": func(u): return p_stand(Vector3(1.4 + 2.2 * sin(PI * u), -1.4, 2.6 + 2.4 * sin(PI * u)), Vector3(2.0, 1.8, 2.6), {"prop": "syringe"})},
		w1,
		{"id": "inject", "w": 2.4, "at": B_AT, "yaw": PI * 1.25, "p": func(u): return p_stand(Vector3(2.6, -0.8, 6.2), Vector3(2.8 - 0.5 * (1.0 - ss(0.1, 0.3, u)), 1.0, 5.0 - 0.8 * ss(0.35, 0.85, u)), {"prop": "syringe"})},
		{"id": "pulse", "w": 1.8, "at": B_AT, "yaw": PI, "p": func(u): return p_stand(Vector3(3.0, -1.2, 2.2 + 0.2 * sin(TAU * u * 3.0)), Vector3(3.0, 0.8, 2.2), {"lean": 0.6})},
		{"id": "chart", "w": 2.6, "at": B_AT, "yaw": PI * 0.25, "p": func(u):
			var k := ss(0.0, 0.2, u) * (1.0 - ss(0.8, 1.0, u))   # out of the coat pocket and back into it
			return p_stand(Vector3(0.6 + 1.8 * k, -3.0 + 1.6 * k, 0.6 + 2.8 * k), Vector3(0.6 + k * (2.0 + 0.4 * sin(TAU * u * 5.0)), 3.0 - k * (2.7 - 0.7 * cos(TAU * u * 3.0)), 0.6 + 3.3 * k), {"prop": "tablet" if k > 0.6 else ""})},
		w2,
		{"id": "take_t", "w": 0.8, "at": K_AT, "yaw": N, "p": func(u): return p_stand(Vector3(2.4 + 0.8 * sin(PI * u), -1.6, 2.0), Vector3(2.4 + 0.8 * sin(PI * u), 1.6, 2.0), {"prop": "tray" if u > 0.6 else "", "lean": 0.5 * sin(PI * u)})},
		w3,
		{"id": "swap", "w": 3.4, "at": V_AT, "yaw": N, "p": func(u):
			var i := sin(PI * clampf((u - 0.25) / 0.5, 0.0, 1.0))
			return p_stand(Vector3(2.4 + 1.2 * i, -1.6, 2.0), Vector3(2.4 + 1.2 * i, 1.6, 2.0), {"prop": "tray" if u < 0.45 or u > 0.55 else "", "lean": 0.7 * i})},
		w4,
		{"id": "put_t", "w": 0.8, "at": K_AT, "yaw": N, "p": func(u): return p_stand(Vector3(2.4 + 0.8 * sin(PI * u), -1.6, 2.0), Vector3(2.4 + 0.8 * sin(PI * u), 1.6, 2.0), {"prop": "tray" if u < 0.5 else "", "lean": 0.5 * sin(PI * u)})},
		{"id": "to_c", "walk": [K_AT, C_AT]},
	]


const A_AT := Vector2(2.54, 1.52)                   # north of the couch, face to the hall and to the wound
const T_AT := Vector2(2.08, 1.52)                   # beside the trolley


static func s_dress() -> Array:
	var over := func(a: Vector2, b: Vector2, more := {}) -> Dictionary: return p_stand(Vector3(2.9, a.x, 1.7 + a.y), Vector3(2.9, b.x, 1.7 + b.y), {"lean": 0.9}.merged(more, true))
	var wrap := func(u: float, d: float) -> Dictionary:
		var t := TAU * u * 5.0 * d
		return over.call(Vector2(-0.8 + 0.7 * cos(t), 0.9 * sin(t)), Vector2(0.8 + 0.7 * cos(t + PI), 0.9 * sin(t + PI)), {"prop": "roll"})
	return [
		{"id": "unwind", "w": 3.4, "at": A_AT, "yaw": SOUTH, "p": func(u): return wrap.call(u, -1.0)},
		{"id": "to_t1", "walk": [A_AT, T_AT], "prop": "roll", "lh": Vector3(2.0, -0.8, 1.6), "rh": Vector3(2.0, 0.8, 1.6)},
		{"id": "swab", "w": 1.2, "at": T_AT, "yaw": PI, "p": func(u): return p_stand(Vector3(2.4, -1.4, 1.8), Vector3(2.4 + 0.8 * sin(PI * u), 1.0, 1.8), {"prop": "roll" if u < 0.35 else ("swab" if u > 0.6 else ""), "col": CWHITE})},
		{"id": "to_a1", "walk": [T_AT, A_AT], "prop": "swab", "col": CWHITE, "lh": Vector3(0.6, -3.0, 0.6), "rh": Vector3(2.2, 1.4, 2.2)},
		{"id": "clean", "w": 4.0, "at": A_AT, "yaw": SOUTH, "p": func(u): return over.call(Vector2(-1.8, 0.0), Vector2(0.2 + 0.7 * cos(TAU * u * 6.0), 1.0 + 0.4 * sin(TAU * u * 6.0)), {"prop": "swab", "col": CWHITE.lerp(Color8(190, 60, 50), u)})},
		{"id": "to_t2", "walk": [A_AT, T_AT], "prop": "swab", "col": Color8(190, 60, 50), "lh": Vector3(0.6, -3.0, 0.6), "rh": Vector3(2.2, 1.4, 2.2)},
		{"id": "take", "w": 1.4, "at": T_AT, "yaw": PI, "p": func(u): return p_stand(Vector3(2.4 + 0.7 * sin(PI * u), -1.2, 1.8), Vector3(2.4 + 0.7 * sin(PI * u), 1.2, 1.8), {"prop": "swab" if u < 0.3 else ("cloth" if u > 0.6 else ""), "t": 1.4, "col": Color8(190, 60, 50) if u < 0.3 else Color8(236, 226, 196)})},
		{"id": "to_a2", "walk": [T_AT, A_AT], "prop": "cloth", "t": 1.4, "col": Color8(236, 226, 196), "lh": Vector3(2.2, -1.0, 2.2), "rh": Vector3(2.2, 1.0, 2.2)},
		{"id": "press", "w": 1.8, "at": A_AT, "yaw": SOUTH, "p": func(u): return over.call(Vector2(-0.9, 0.6 * (1.0 - ss(0.0, 0.3, u))), Vector2(0.9, 0.6 * (1.0 - ss(0.0, 0.3, u))), {"prop": "cloth" if u < 0.3 else "", "t": 1.0, "col": Color8(236, 226, 196)})},
		{"id": "wind", "w": 5.0, "at": A_AT, "yaw": SOUTH, "p": func(u): return wrap.call(u, 1.0)},
		{"id": "to_t3", "walk": [A_AT, T_AT]},
		{"id": "note", "w": 3.4, "at": T_AT, "yaw": PI * 0.75, "p": func(u):
			var k := ss(0.05, 0.2, u) * (1.0 - ss(0.8, 0.95, u))
			return p_stand(Vector3(2.4, -1.4, 1.8 + 1.6 * k), Vector3(2.6 + 0.4 * k * sin(TAU * u * 5.0), 0.3 + 0.7 * cos(TAU * u * 4.0) * k, 1.8 + 2.1 * k), {"prop": "tablet" if u > 0.12 and u < 0.88 else ""})},
		{"id": "to_a3", "walk": [T_AT, A_AT]},
	]


## In the game: a medic per filled post, treating while somebody is ill, else waiting. No waiting patients: the simulation draws
## residents itself (POP-02).
static func _game_medics(S: Array) -> void:
	for i in 2:
		if not (CREW.is_empty() or bool(CREW[i])):
			continue
		if doing(i):
			actor(S, [MED1, MED2][i], s_dress() if i == 0 else s_ward())
		elif LSTATE in ["work", "input"]:
			if i == 0:
				folk(S, T_AT.x, T_AT.y + 0.1, SOUTH, MED1, p_stand(Vector3(2.0, -0.8, 1.0), Vector3(2.0, 0.8, 1.0)))
			else:
				folk(S, C_AT.x + 0.1, C_AT.y + 0.04, PI * 0.25, MED2, p_stand(Vector3(1.6, -3.0, 2.4), Vector3(1.6, 3.0, 2.4)))


static func _crew(S: Array) -> void:
	var g := sin(TAU * mq() * 5.0)
	var sling := who(14)
	match LSTATE:
		"work":
			actor(S, MED1, s_dress())
			actor(S, MED2, s_ward())
			folk(S, 0.24, 2.35, 0.0, sling, p_sit(Vector3(1.4, -0.4, 3.0), Vector3(2.2, 1.6, 1.4 + 0.3 * g)))
			folk(S, 0.24, 2.68, 0.0, who(23, false, true), p_sit(Vector3(2.2, -1.0, 2.0), Vector3(2.2, 1.0, 2.0), {"prop": "tablet"}))
		"idle":
			folk(S, 0.64, 2.08, N, MED2, p_sit(Vector3(2.8, -1.2, 2.6), Vector3(2.8, 1.0, 2.8)))
		"input":                                    # nothing to give: one at the empty cabinet, one with the waiting
			folk(S, C_AT.x + 0.1, C_AT.y + 0.04, PI * 0.25, MED2, p_stand(Vector3(1.6, -3.0, 2.4), Vector3(1.6, 3.0, 2.4)))
			folk(S, A_AT.x, A_AT.y, SOUTH, MED1, p_stand(Vector3(2.4, -1.0, 2.0), Vector3(2.4, 1.0, 2.0), {"lean": 0.5}))
			for i in 2:
				folk(S, 0.24, 2.35 + 0.33 * i, 0.0, who([14, 23][i], false, i == 1), p_sit(Vector3(1.8, -0.6, 5.4), Vector3(1.8, 0.6, 5.4), {"lean": 0.8}))
			folk(S, 1.62, 2.5, N, who(31), p_stand(Vector3(1.0, -1.4, 2.0), Vector3(1.0, 1.4, 2.0), {"lean": 0.5}))
		"nocrew":
			for i in 2:
				folk(S, 0.24, 2.35 + 0.33 * i, 0.0, who([14, 23][i], false, i == 1), p_sit())
			folk(S, 1.72, 2.5, N, who(31), p_stand())
		"power":
			folk(S, A_AT.x, A_AT.y, SOUTH, MED1, p_stand(Vector3(2.6, -1.2, 1.8), Vector3(2.6, 1.0, 4.2), {"prop": "torch", "lean": 0.6}))
			folk(S, B_AT.x, B_AT.y, PI, MED2, p_stand(Vector3(2.6, -1.2, 2.0), Vector3(2.6, 1.0, 3.6), {"prop": "torch"}))
			for c in [[2.56, 1.75, 0.8], [1.1, 0.45, 0.75]]:
				BRIGHT.append([c[0], c[1], c[2], 30.0])      # what the torch shows, fading out to its edge
		"damaged":
			folk(S, 1.42, 0.86, PI * 0.75, MED2, p_stand(Vector3(2.6, -1.4, 1.0), Vector3(2.6, 1.4, 1.0), {"lean": 0.9}))
			folk(S, 2.42, 2.45, SOUTH, MED1, {"walk": 0.3, "lh": Vector3(1.0, -3.4, 2.0), "rh": Vector3(1.0, 3.0, 1.0)})
			folk(S, 2.58, 2.45, SOUTH, who(23, false, true), {"walk": 0.7, "lean": 0.8})


# ------------------------------------------------------------------ states and labels
static func _state(S: Array) -> void:
	# board on the cladding over the counter: green cross while open, else the state's own sign, lit from inside
	SIGNS.append(func(Sx: Array) -> void:
		var pt := M.part(Sx, 1)
		if LSTATE in ["power", "damaged", "input", "nocrew"]:
			for x in [3.22, 3.66]:                    # two posts, for a wing whose rock wall is cut away in the view
				bx(pt, x, x + 0.04, 0.08, 0.11, 2.6, 3.3, STEEL_D)
			bx(pt, 3.11, 3.81, 0.08, 0.13, 3.3, 6.1, Color8(60, 66, 68))
			pg(pt, [Vector3(3.15, 0.132, 3.45), Vector3(3.77, 0.132, 3.45), Vector3(3.77, 0.132, 5.95), Vector3(3.15, 0.132, 5.95)], Color8(12, 14, 16), Vector3(0, 1, 0))
			for poly in (glyph(LSTATE) if LSTATE != "input" else _no_vial()):
				var pts: Array = []
				for uv in poly:
					pts.append(Vector3(3.46 + uv.x * 0.27, 0.134, 4.7 + uv.y * 1.08))
				pg(pt, pts, state_col(), Vector3.ZERO)
			if LSTATE == "input":
				for bar in [[0.3, Color8(12, 14, 16)], [0.16, Color8(255, 50, 36)]]:
					var pts2: Array = []
					for uv in [Vector2(-0.95, 0.85 - bar[0]), Vector2(-0.95, 0.85 + bar[0]), Vector2(0.95, -0.85 + bar[0]), Vector2(0.95, -0.85 - bar[0])]:
						pts2.append(Vector3(3.46 + uv.x * 0.29, 0.136 if bar[0] > 0.2 else 0.138, 4.7 + uv.y * 1.08))
					pg(pt, pts2, bar[1], Vector3.ZERO))
	match LSTATE:
		"idle":
			BRIGHT.append([0.69, 1.95, 0.9, 34.0])
			BRIGHT.append([2.42, 0.3, 1.4, 22.0])
			BRIGHT.append([2.0, 3.1, 1.9, 16.0] if SIDE != "w" else [4.1, 1.0, 1.9, 16.0])
			for x in [0.5, 1.1]:
				BRIGHT.append([x + 0.1, 0.17, 1.75, 9.0])
		"damaged":
			var pt := M.part(S, 1)
			for i in 16:                            # rock through the back corner, in front of the fridge and the sink
				var ang := i * 2.4
				var rad := 0.04 + 0.026 * i
				var sz := 0.13 - 0.004 * i
				var c := Vector2(3.68 + rad * cos(ang), 0.5 + 0.7 * rad * sin(ang))
				cz(pt, c.x, c.y, 0.0, maxf(0.14, 0.85 - 0.05 * i), sz * 4.6, Color8(134, 124, 110).darkened(0.09 * (i % 4)), 5 + i % 3, sz * 2.2)
			if FX:
				_fire(S, 3.36, 0.42, 1.0, 0.7)
			if FX:
				smoke(S, 3.4, 0.4, 1.9)
			puddle(S, 3.0, 1.0, 0.45, 0.2)
			for i in 5:
				ln(pt, Vector3(3.2 + 0.1 * i, 0.112, 2.7 - 0.35 * (i % 2)), Vector3(3.3 + 0.1 * i, 0.112, 2.7 - 0.35 * ((i + 1) % 2) - 0.1 * i), Color8(40, 36, 32), Vector3(0, 1, 0))
			for i in 6:                             # vials and boxes thrown on the floor
				dot(pt, 2.3 + 0.09 * i, 0.7 + 0.05 * (i % 3), 0.05, [AMB, CWHITE, AMB, RED, CWHITE, AMB][i])


## The kit's flames with a soft light of their own: rings that fade out and end at the floor's edge and at the top of the walls.
static func _fire(S: Array, x: float, y: float, z: float, k: float) -> void:
	var gm := M.part(S, -1)
	var wl := M.part(S, 1, 0.01)
	for r in 9:
		var rad := 0.16 + 0.13 * r
		var on_floor: Array = []
		var on_wall: Array = []
		for i in 20:
			var a := TAU * i / 20.0
			on_floor.append(Vector3(clampf(x + cos(a) * rad, 0.11, 4.0), clampf(y + sin(a) * rad, 0.11, 3.0), 0.03))
			on_wall.append(Vector3(clampf(x + cos(a) * rad * 0.8, 0.11, 4.0), 0.112, clampf(1.5 + sin(a) * rad * 2.6, 0.14, 2.7)))
		pg(gm, on_floor, Color(1.0, 0.52, 0.16, 0.075), Vector3.ZERO)
		pg(wl, on_wall, Color(1.0, 0.52, 0.16, 0.05), Vector3.ZERO)
	var pt := M.part(S, 2)
	for i in 7:
		var dx := 0.09 * (i - 3)
		var h := (0.4 + 0.45 * (1.0 + sin(TAU * (i * 0.37 + PH * 3.0))) + 0.3 * (1.0 + sin(TAU * (i * 0.61 - PH * 5.0)))) * (1.15 - 0.16 * absf(i - 3.0)) * k
		pg(pt, [Vector3(x + dx - 0.09, y - dx * 0.4, z), Vector3(x + dx + 0.09, y - dx * 0.4, z), Vector3(x + dx, y - dx * 0.4, z + h * 1.5)], Color8(232, 92, 30), Vector3.ZERO)
		pg(pt, [Vector3(x + dx - 0.045, y - dx * 0.4 + 0.02, z), Vector3(x + dx + 0.045, y - dx * 0.4 + 0.02, z), Vector3(x + dx, y - dx * 0.4 + 0.02, z + h * 0.8)], Color8(255, 210, 70), Vector3.ZERO)


static func _no_vial() -> Array:                    # a vial: body, neck, cap; the red bar is laid over it
	return [[Vector2(-0.6, -0.98), Vector2(0.6, -0.98), Vector2(0.6, 0.28), Vector2(-0.6, 0.28)], [Vector2(-0.3, 0.28), Vector2(0.3, 0.28), Vector2(0.3, 0.5), Vector2(-0.3, 0.5)],
		[Vector2(-0.46, 0.6), Vector2(0.46, 0.6), Vector2(0.46, 0.98), Vector2(-0.46, 0.98)]]


static func _marks() -> void:
	mark(1, 0.5, 0.75, 1.0, "WARD: 3 BEDS, DRIP, MONITOR, CURTAINS")
	mark(2, 2.42, 0.2, 2.5, "MEDICINE CABINET: 12 VIALS")
	mark(3, 2.93, 0.2, 2.3, "COUNTER: TRAYS, SHARPS BOX")
	mark(4, 3.32, 0.3, 2.2, "STEAM STERILIZER, ROUND DOOR")
	mark(5, 3.72, 0.2, 2.2, "FRIDGE, SINK AND MIRROR")
	mark(6, 2.96, 1.95, 0.5, "TREATMENT COUCH, EXAM LAMP")
	mark(7, 1.8, 1.7, 0.4, "DRESSING TROLLEY, BIN")
	mark(8, 0.74, 2.0, 0.2, "TRIAGE DESK AND SCALE")
	mark(9, 0.4, 2.6, 0.2, "WAITING BENCH")
	mark(10, 0.2, 1.7, 2.2, "SUPPLIES")
	mark(11, 0.2, 1.05, 2.0, "OXYGEN, PIPED TO THE BEDS")
	mark(12, 3.6, 2.8, 1.1, "STRETCHER")
