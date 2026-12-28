extends "res://tools/art/g13_life_kit.gd"
## LIFE-R1 hydroponics bay, a whole floor: stacked LED grow racks (vertical farm, EDEN ISS style), each double row at its
## own crop stage, a nutrient station fed with clean water, a germination cabinet, a harvest and pack table, a scissor
## lift for the top tiers. Its harvest adds to the G12 food stock.

const GROW := LOOK_GROW    # every grower: white top, orange cap and gloves, navy legs
const SEED := LOOK_GROW
const HARV := LOOK_GROW
const WS := 18.0            # seconds of the workers' loop
const CLEAN_TANK := Vector2(17.2, 8.4)
const AHU := Color8(112, 160, 130)
const LED := Color8(255, 120, 230)
const TRAY := Color8(166, 176, 174)
const TOM := Color8(214, 58, 40)
const BEACONS := [Vector3(16.0, 4.9, 0), Vector3(6.55, 7.0, 0), Vector3(16.0, 7.2, 0), Vector3(16.0, 13.5, 0)]
const INLET := Vector3(16.45, 9.25, 0.1)     # in front of the clean tank, where nothing hides the sign

## rows: [x0, x1, y centre, stage 0..3, fruiting]
const ROWS := [[6.6, 15.4, 1.05, 2, false], [6.6, 15.4, 2.65, 1, false], [6.6, 15.4, 4.25, 3, false],
	[6.9, 15.4, 7.8, 2, true], [6.9, 15.4, 10.1, 0, false], [9.4, 15.4, 12.4, 3, false]]


static func spec() -> Dictionary:
	return {
		"name": "HYDROPONICS BAY - STACKED LED GROW RACKS", "file": "life_hydro", "key": 0.3,
		"sub": "FIXED 20 X 14 HALL - 4 M TILE - A 1.8 M PERSON IS 18 PX - ALL NUMBERS PROVISIONAL - HARVEST GOES INTO THE G12 FOOD STOCK",
		"paint": lanes(rect_segs(6.6, 13.0, 15.6, 13.8, Color(0.45, 0.75, 0.55, 0.45)) + rect_segs(4.0, 8.7, 5.9, 13.6, Color(0.45, 0.75, 0.55, 0.45))),
		"hall": _hall_life, "bunker_fixtures": true,
		"tubes": [
			{"kind": "room", "axis": "n", "rect": [16.0, 18.0, -2.5, 0.0], "gate": [16, 18], "hd": 4.0, "build": _cool_room},
			{"kind": "room", "axis": "w", "rect": [-2.5, 0.0, 7.0, 9.0], "gate": [7, 9], "hd": 4.0, "build": _seed_room},
		],
		"lamps": [[5.0, 5.0], [10.0, 6.0], [16.0, 7.0], [8.0, 12.0], [18.0, 3.0]],
		"machines": [
			{"title": "GROW RACK - THREE DEEP TIERS, A LAMP BAR UNDER EVERY SHELF", "at": [9.0, 4.3, 2.2], "size": [190, 140]},
			{"title": "FRUITING ROW - TOMATOES ON STRINGS", "at": [13.0, 8.0, 2.0], "size": [190, 140]},
			{"title": "SCISSOR LIFT AT THE FRONT ROW, FOLDED", "at": [10.5, 12.9, 2.2], "size": [190, 140]},
			{"title": "NUTRIENT STATION - A / B / PH TANKS, DOSING PUMPS", "at": [17.6, 9.4, 1.8], "size": [220, 144]},
			{"title": "AIR HANDLER - FANS, CONDENSATE BACK TO THE TANK", "at": [17.6, 2.4, 2.4], "size": [220, 140]},
			{"title": "GERMINATION, SOWING, PACKING LINE TO THE STORE HATCH", "at": [4.2, 11.4, 1.2], "size": [200, 160]},
		],
		"posts": 5, "worker_s": WS,
		"cycles": [
			{"id": "grower", "s": 18.0, "title": "GROWER - RIDES THE SCISSOR LIFT TO THE TOP TIER, PICKS LEAVES, LOGS, COMES DOWN", "at": [10.4, 12.9, 2.4], "size": [100, 100]},
			{"id": "seeder", "s": 18.0, "title": "SEEDER - TAKES A TRAY FROM THE CABINET, SETS PLUGS AT THE TABLE, SLIDES IT INTO THE NEW ROW", "at": [6.05, 10.55, 1.0], "size": [150, 110]},
			{"id": "harvester", "s": 18.0, "title": "HARVESTER - CUTS SIX HEADS INTO THE CRATE, CARRIES IT TO THE FOOD HOIST, BRINGS AN EMPTY ONE", "at": [6.55, 4.75, 1.4], "size": [110, 100]},
			{"id": "nutrient_tech", "s": 18.0, "title": "NUTRIENT TECHNICIAN - FILLS A BOTTLE AT EACH DOSE TAP AND HOLDS IT TO THE LIGHT", "at": [18.1, 12.0, 1.0], "size": [130, 100]},
			{"id": "packer", "s": 18.0, "title": "PACKER - LIFTS HEADS OUT OF THE WATER, FILLS A CRATE, CLOSES IT, STACKS IT ON THE LINE", "at": [4.3, 12.5, 1.0], "size": [120, 100]},
		],
		"steps": [
			"SEEDS GO INTO PLUG TRAYS; THE GERMINATION CABINET SPROUTS THEM", "TRAYS MOVE TO A RACK - EACH DOUBLE ROW IS AT A DIFFERENT STAGE",
			"CLEAN WATER PLUS A, B AND PH DOSE IS PUMPED TO THE TOP CHANNEL AND DRAINS BACK", "LED BARS OVER EVERY TIER REPLACE THE SUN; FANS MOVE AIR; CONDENSATE RETURNS",
			"THE GROWER CHECKS TOP TIERS FROM THE SCISSOR LIFT", "THE HARVESTER CUTS A RIPE ROW, CRATES IT AND SENDS IT UP: FOOD +",
		],
	}


static func _cool_room(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	for k in 3:
		for i in 3:
			bx(pt, 16.2 + 0.56 * i, 16.65 + 0.56 * i, -2.3, -1.6, 0.2 + 0.8 * k, 0.75 + 0.8 * k, Color8(46, 110, 180))
			bx(pt, 16.24 + 0.56 * i, 16.6 + 0.56 * i, -2.25, -1.65, 0.75 + 0.8 * k, 0.85 + 0.8 * k, LEAF_L)


static func _seed_room(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	for k in 3:
		bx(pt, -2.3, -1.4, 7.2, 8.8, 0.5 + 0.8 * k, 0.6 + 0.8 * k, SS)
		for i in 5:
			bx(pt, -2.2, -1.5, 7.3 + 0.28 * i, 7.5 + 0.28 * i, 0.6 + 0.8 * k, 1.0 + 0.8 * k, Color8(196, 170, 120) if LSTATE != "input" else SS_D)


static func _hall_life(S: Array) -> void:
	wall_services(S, [[16, 18]], [[7, 9]], false)
	var marks: Array = []
	for r in ROWS:
		marks.append([r[0], r[1], r[2] - 0.25, r[2] + 0.25])
	marks.append_array([[16.4, 19.8, 7.6, 12.8], [16.2, 19.6, 1.2, 3.8], [3.9, 6.0, 9.2, 13.6]])
	site(S, marks)
	pads(S, POSTS)
	for i in ROWS.size():
		REC_SRC = "Grow rack row %d" % (i + 1)
		_rack(S, ROWS[i], i)
	for part in [["Nutrient station + clean tank + pumps", _nutrient], ["Air handler", _air], ["Germination cabinet, tables, crate stack, food hoist", _bench],
			["Pipework", _water_lines], ["Workers", _workers]]:
		REC_SRC = part[0]
		(part[1] as Callable).call(S)
	REC_SRC = ""
	beacons(S, BEACONS, INLET)
	_state(S)
	_labels_life()


const TIERS := [0.75, 2.1, 3.45]    # tray tops, metres; the lamp canopy hangs at 4.8
const PITCH := 1.35
const POST_H := 4.95
const HW := 0.2                          # half the rack depth, tiles
const HARV_ROW := 2                      # the ripe row the harvester works on, the bottom tier
const HARV_X := 6.86                     # first of the three heads across the harvest tray
const FILM := Color8(24, 30, 32)         # wet black film on the trays
const POSTC := Color8(158, 166, 170)


## One stacked rack, after the photographs in RESEARCH.md: perforated posts, deep dark shelves with a steel lip and the
## nutrient channel on it, a bright lamp bar under the shelf above, a gap between plants and lamp, two files of plants
## (three on the open top tier), braced ends.
static func _rack(S: Array, r: Array, idx: int) -> void:
	var x0: float = r[0]
	var x1: float = r[1]
	var y: float = r[2]
	var stage: int = r[3]
	var fruit: bool = r[4]
	if BSTAGE < 2:
		return
	var tiers: Array = [0.5, 2.65] if fruit else TIERS
	var pt := M.part(S, 1)
	var n := 6
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		for yy in [y - HW, y + HW]:
			bx(pt, x - 0.022, x + 0.022, yy - 0.02, yy + 0.02, 0.0, POST_H, POSTC)
			bx(pt, x - 0.05, x + 0.05, yy - 0.045, yy + 0.045, 0.0, 0.06, SS_D)
		for k in 10:
			ln(pt, Vector3(x, y + HW + 0.021, 0.3 + 0.44 * k), Vector3(x, y + HW + 0.021, 0.36 + 0.44 * k), STEEL_D, Vector3(0, 1, 0))
		beam(pt, Vector3(x, y - HW, POST_H), Vector3(x, y + HW, POST_H), 0.08, 0.08, SS_D)
	for x in [x0, x1]:   # braced ends
		for k in 2:
			rod(pt, Vector3(x + 0.03, y - HW, 0.3 + 2.25 * k), Vector3(x + 0.03, y + HW, 2.45 + 2.25 * k), 0.04, SS)
			rod(pt, Vector3(x + 0.03, y + HW, 0.3 + 2.25 * k), Vector3(x + 0.03, y - HW, 2.45 + 2.25 * k), 0.04, SS)
	if BSTAGE < 3:
		return
	var damaged := LSTATE == "damaged" and idx == 5
	var dry := LSTATE == "input"
	var lit: bool = LSTATE in ["work", "input", "damaged"] and not damaged and BSTAGE >= 4
	# under the rack: its shade on the floor and the drain line back to the station
	pg(M.part(S, -0.6), [Vector3(x0, y - HW, 0.01), Vector3(x1, y - HW, 0.01), Vector3(x1, y + HW, 0.01), Vector3(x0, y + HW, 0.01)], Color(0.03, 0.03, 0.05, 0.6))
	if BSTAGE >= 4:
		cyh(pt, Vector3(x0 + 0.05, y + 0.08, 0.24), Vector3(x1, y + 0.08, 0.24), 0.09, Color8(64, 92, 128), 8)
	for t in tiers.size():
		var z: float = tiers[t]
		var q := M.part(S, 1, 0.01 * t)
		var xa := x0 if not damaged or t < 1 else x0 + 3.6
		bx(q, xa, x1, y - HW, y + HW, z - 0.16, z, TRAY)
		pg(q, [Vector3(xa, y - HW, z + 0.004), Vector3(x1, y - HW, z + 0.004), Vector3(x1, y + HW - 0.02, z + 0.004), Vector3(xa, y + HW - 0.02, z + 0.004)], FILM)
		if fruit:   # the tall crop hangs against a dark net
			bx(q, xa, x1, y - HW - 0.02, y - HW, z, z + 1.9, Color8(26, 30, 38))
		ln(q, Vector3(xa, y + HW + 0.002, z - 0.1), Vector3(x1, y + HW + 0.002, z - 0.1), Color8(84, 128, 176) if not dry else Color8(110, 110, 100), Vector3(0, 1, 0))
		# the lamp bar of this tier: a casing with a lit underside, hung under the shelf above (over the top tier: from the frame)
		var gap := (PITCH if not fruit else 2.15) - 0.16
		var lz := z + gap - 0.17
		if BSTAGE >= 4:
			for yb in ([y + HW - 0.05] if t < tiers.size() - 1 else [y + 0.11, y - 0.12]):
				bx(q, xa + 0.04, x1 - 0.04, yb - 0.02, yb + 0.02, lz + 0.07, lz + 0.15, STEEL_D)
				bx(q, xa + 0.06, x1 - 0.06, yb - 0.017, yb + 0.022, lz - 0.02, lz + 0.07, Color8(255, 206, 246) if lit else Color8(96, 92, 100))
				if lit:
					ln(q, Vector3(xa + 0.06, yb + 0.023, lz - 0.05), Vector3(x1 - 0.06, yb + 0.023, lz - 0.05), Color8(150, 66, 140), Vector3(0, 1, 0))
			if t == tiers.size() - 1:
				for i in n + 1:
					var hx := lerpf(x0, x1, float(i) / n)
					if hx >= xa:
						for yb in [y + 0.11, y - 0.12]:
							ln(q, Vector3(hx, yb, lz + 0.15), Vector3(hx, yb, POST_H), STEEL_D)
		_crop_tier(q, xa, x1, y, z, t, idx, stage, fruit, dry, t == tiers.size() - 1)
	if lit and LSTATE != "damaged":
		var g := M.part(S, -0.5)   # after the mats, always
		pg(g, [Vector3(x0, y + HW, 0.02), Vector3(x1, y + HW, 0.02), Vector3(x1, y + HW + 0.35, 0.02), Vector3(x0, y + HW + 0.35, 0.02)], Color(1.0, 0.4, 0.85, 0.16))
	# riser at the east end: nutrient up, drain down
	pipe(S, [Vector3(x1 + 0.15, y, 0.1), Vector3(x1 + 0.15, y, 4.2), Vector3(x1 - 0.02, y, 4.2)], DOSE, 0.09, LSTATE != "input", 9)
	if idx == HARV_ROW and BSTAGE >= 4:
		_harvest_tray(S, y, dry)


static func _h(a: float) -> float:
	return fposmod(sin(a * 12.9898) * 43758.5453, 1.0)


## Leaf colours of the varieties; every bay between two posts and every tier has its own.
const KINDS := [[Color8(70, 146, 56), Color8(150, 208, 86)], [Color8(40, 104, 50), Color8(82, 158, 70)], [Color8(104, 40, 84), Color8(176, 84, 128)], [Color8(98, 164, 60), Color8(190, 226, 110)]]


static func _wilt(c: Color, dry: bool) -> Color:
	return c.lerp(Color8(150, 116, 50), 0.82) if dry else c


## One head of leaves: wide dark outer leaves, a lighter heart that leans.
static func _head(q: Dictionary, x: float, y: float, z: float, r: float, h: float, kind: int, lean: float, dry: bool, back := false) -> void:
	var c: Array = KINDS[kind]
	if back:   # the file at the back stands in the shade of the shelf above
		cz(q, x, y, z, z + h * 0.8, r, _wilt((c[0] as Color).darkened(0.3), dry), 6, r * 0.5)
		return
	cz(q, x, y, z, z + h * 0.55, r * 0.62, _wilt(c[0], dry), 7, r)
	cz(q, x + lean * 0.05, y, z + h * 0.5, z + h, r * 0.68, _wilt(c[1], dry), 6, r * 0.22)


static func _crop_tier(q: Dictionary, xa: float, x1: float, y: float, z: float, t: int, idx: int, stage: int, fruit: bool, dry: bool, top: bool) -> void:
	if BSTAGE < 4:
		return   # no water and no light yet: bare trays
	var bay := (15.4 - xa) / 6.0
	var files: Array = [0.1, -0.05] if not top else [0.12, 0.0, -0.13]
	for fl in files.size():
		var y1: float = y + files[fl]
		var x := xa + 0.1 + 0.05 * fl
		var i := 0
		while x < x1 - 0.06:
			var sd := idx * 31.0 + t * 7.0 + fl * 3.0 + i * 1.37
			var h1 := _h(sd)
			var h2 := _h(sd + 0.5)
			var step := 0.19
			var here := seen(x, y1, z) and not (idx == HARV_ROW and t == 0 and x > HARV_X - 0.12 and x < HARV_X + 0.32)
			if idx == SEED_ROW and t == 0 and absf(x - SEED_AT.x) < SEED_L * 0.5 + 0.05:
				here = false   # the seeder's bay: a gap in front, the last tray behind it (_seed_trays)
			var kind := posmod(int((x - xa) / bay) * 5 + t * 3 + idx, 7)
			kind = [0, 3, 0, 2, 1, 3, 0][kind]
			var back := fl > 0 and not top
			if fruit:
				step = 0.2 + 0.05 * h2
				if here and fl == 0:
					_vine(q, x, y, z, t, h1, h2, dry)
			elif stage == 0:
				step = 0.125
				if here:
					_plug(q, x, y1, z, (x - xa) / (x1 - xa), t, i, h1, h2, dry, back)
			elif stage == 1:   # young: a pale net pot, two or three pairs of leaves held up, no two alike
				step = 0.16 + 0.04 * h2
				if here:
					var k := 1.15 + 0.7 * h1
					var g: Array = KINDS[kind]
					var lt := _wilt((g[1] as Color).darkened(0.3 if back else 0.0), dry)
					var dk := _wilt((g[0] as Color).darkened(0.25 if back else 0.0), dry)
					var lean := (h2 - 0.5) * 0.06
					cz(q, x, y1, z, z + 0.08, 0.11, Color8(186, 182, 164) if not back else Color8(104, 104, 98), 6)
					rod(q, Vector3(x, y1, z + 0.06), Vector3(x + lean, y1, z + 0.3 * k), 0.035, dk)
					var top_z := z + (0.3 if not dry else 0.16) * k
					bx(q, x + lean - 0.055 * k, x + lean, y1 - 0.012, y1 + 0.03, top_z, top_z + 0.09, lt)
					bx(q, x + lean + 0.004, x + lean + 0.05 * k, y1 - 0.03, y1 + 0.012, top_z - 0.06, top_z + 0.03, dk)
					if h1 > 0.45:
						bx(q, x + lean - 0.018, x + lean + 0.022, y1 - 0.02, y1 + 0.02, top_z + 0.09, top_z + 0.2 * k, lt.lightened(0.12))
			else:
				var ripe := stage == 3
				step = (0.185 if ripe else 0.18) + 0.05 * h2
				if here and (ripe or h1 > 0.06):   # now and then a head is missing in the half-grown rows
					var rr := (0.37 if ripe else 0.27) * (0.66 + 0.62 * h1)
					var hh := (0.7 if ripe else 0.48) * (0.68 + 0.6 * h2) * (0.7 if dry else 1.0)
					if kind == 1:   # basil: taller, narrower
						rr *= 0.8
						hh *= 1.2
					_head(q, x, y1 + 0.02 * (h2 - 0.5), z, rr, minf(hh, 0.95), kind, h2 - 0.5, dry, back)
					if fl == 0 and h1 > 0.5:   # an outer leaf over the lip
						bx(q, x - 0.05 * h2 - 0.02, x + 0.045, y + HW - 0.02, y + HW + 0.035, z - 0.14 * h2 - 0.04, z + 0.07, _wilt((KINDS[kind][0] as Color).lightened(0.08), dry))
			x += step
			i += 1


## New plugs: brown cubes in trays of eight with a gap and a tag between them. The west end was set today and is bare,
## the east end has sprouted; some cubes failed.
static func _plug(q: Dictionary, x: float, y1: float, z: float, age: float, t: int, i: int, h1: float, h2: float, dry: bool, back: bool) -> void:
	var tray := i / 8
	if i % 8 == 7:
		if not back and _h(tray + t * 5.0) > 0.35:
			bx(q, x - 0.02, x + 0.02, y1 + 0.07, y1 + 0.085, z, z + 0.2, [CWHITE, HIVIS, Color8(90, 170, 220)][tray % 3])
		return
	if h1 < 0.09:
		return   # an empty hole
	var br := Color8(176, 122, 72).lerp(Color8(132, 88, 52), h2)
	if back:
		br = br.darkened(0.35)
	bx(q, x - 0.034, x + 0.034, y1 - 0.034, y1 + 0.034, z, z + 0.13 + 0.03 * h2, br)
	var grow := clampf(age * 1.35 + 0.25 * _h(tray * 3.0 + t) - 0.22 + 0.25 * (h1 - 0.5), 0.0, 1.0)
	if grow < 0.12:
		return
	var lf := _wilt(Color8(150, 214, 84) if h2 > 0.4 else Color8(96, 176, 70), dry)
	if back:
		lf = lf.darkened(0.3)
	var hh := z + 0.16 + 0.34 * grow * (0.7 + 0.6 * h2)
	var lean := (h1 - 0.5) * 0.08
	ln(q, Vector3(x, y1, z + 0.14), Vector3(x + lean, y1, hh), lf.darkened(0.15))
	if grow > 0.35:
		bx(q, x + lean - 0.035 - 0.02 * grow, x + lean + 0.008, y1 - 0.01, y1 + 0.02, hh, hh + 0.07, lf)
		if h2 > 0.3:
			bx(q, x + lean + 0.008, x + lean + 0.03 + 0.02 * grow, y1 - 0.02, y1 + 0.01, hh - 0.03, hh + 0.05, lf.darkened(0.12))


## A tomato vine on its string: leaf clumps left and right of the stem, trusses of fruit low down.
static func _vine(q: Dictionary, x: float, y: float, z: float, t: int, h1: float, h2: float, dry: bool) -> void:
	var col := _wilt([LEAF, LEAF.darkened(0.2), Color8(100, 170, 66)][int(h2 * 2.999)], dry)
	var tom := TOM if not dry else Color8(118, 80, 46)
	var th := (1.75 if t == 0 else 1.35) * (0.86 + 0.14 * h1) * (0.8 if dry else 1.0)
	cz(q, x, y + 0.04, z, z + 0.14, 0.2, Color8(58, 60, 58), 7)
	ln(q, Vector3(x, y + 0.04, z + th), Vector3(x, y + 0.04, z + 1.9), Color8(200, 200, 190))
	rod(q, Vector3(x, y + 0.04, z), Vector3(x, y + 0.04, z + th), 0.04, col.darkened(0.2))
	for k in 5:
		var a := _h(h1 * 9.0 + k)
		var side := 0.045 if k % 2 == 0 else -0.045
		var zz := z + 0.24 + (th - 0.3) * k / 4.6
		cz(q, x + side * (0.5 + a), y + 0.04, zz, zz + 0.26, 0.13 + 0.1 * a, col if a > 0.4 else col.lightened(0.14), 6, 0.08)
		if k < (4 if t == 0 else 2) and a > 0.25:
			for j in 2:
				bx(q, x - side - 0.022 + 0.03 * j, x - side + 0.012 + 0.03 * j, y + 0.09, y + 0.12, zz - 0.1 - 0.1 * j, zz + 0.02 - 0.1 * j, tom if a > 0.4 else Color8(232, 150, 50))


# ------------------------------------------------------------------ one crate size everywhere
const CR := 0.075         # half a crate: 0.6 m square, 0.34 m high, whatever it stands on or whoever carries it
const CBLUE := Color8(46, 110, 180)
const LID := Color8(240, 204, 92)


static func fcrate(pt: Dictionary, x: float, y: float, z: float, heads: int, lid := false) -> void:
	bx(pt, x - CR, x + CR, y - CR, y + CR, z, z + 0.34, CBLUE)
	ln(pt, Vector3(x - CR, y + CR + 0.001, z + 0.17), Vector3(x + CR, y + CR + 0.001, z + 0.17), CBLUE.darkened(0.35), Vector3(0, 1, 0))
	ln(pt, Vector3(x + CR + 0.001, y - CR, z + 0.17), Vector3(x + CR + 0.001, y + CR, z + 0.17), CBLUE.darkened(0.45), Vector3(1, 0, 0))
	if lid:
		bx(pt, x - CR - 0.008, x + CR + 0.008, y - CR - 0.008, y + CR + 0.008, z + 0.34, z + 0.4, LID)
		bx(pt, x - 0.03, x + 0.03, y - 0.03, y + 0.03, z + 0.4, z + 0.405, LEAF)
		return
	var c := CR - 0.02
	pg(pt, [Vector3(x - c, y - c, z + 0.342), Vector3(x + c, y - c, z + 0.342), Vector3(x + c, y + c, z + 0.342), Vector3(x - c, y + c, z + 0.342)], Color8(14, 34, 58))
	for i in heads:
		cz(pt, x + 0.047 * (i % 3 - 1), y - 0.03 + 0.06 * (i / 3), z + 0.24, z + 0.46, 0.14, KINDS[0][0] if i % 2 == 0 else KINDS[3][0], 6, 0.07)
		cz(pt, x + 0.047 * (i % 3 - 1), y - 0.03 + 0.06 * (i / 3), z + 0.44, z + 0.54, 0.1, Color8(190, 236, 120) if i % 2 == 0 else Color8(216, 244, 150), 5, 0.05)


## A cut head in a hand.
static func head_at(pt: Dictionary, p: Vector3) -> void:
	cz(pt, p.x, p.y, p.z - 0.05, p.z + 0.13, 0.12, KINDS[0][0], 6, 0.2)
	cz(pt, p.x, p.y, p.z + 0.1, p.z + 0.28, 0.19, Color8(210, 242, 140), 6, 0.08)
	bx(pt, p.x - 0.008, p.x + 0.008, p.y - 0.008, p.y + 0.008, p.z - 0.16, p.z - 0.05, Color8(236, 236, 214))


## Crate in both hands of a worker as drawn; the hands of p_carry() hold its sides.
static func carried(S: Array, x: float, y: float, yaw: float, heads: int, lid := false, drop := 0.0, z := 0.0) -> void:
	var p := rig_pt(x, y, yaw, Vector3(4.6, 0.0, 1.0 - drop), 0.0, z)
	fcrate(M.part(S, 1), p.x, p.y, p.z, heads, lid)


static func p_carry(drop := 0.0) -> Dictionary:
	return {"lh": Vector3(3.6, -2.6, 2.4 - drop), "rh": Vector3(3.6, 2.6, 2.4 - drop)}


## Walk step of a route with a crate in the hands.
static func walk_crate(S: Array, pts: Array, heads: int, lid := false) -> Dictionary:
	return {"walk": pts, "prop": "hold", "carry": func(x: float, y: float, yaw: float) -> void: carried(S, x, y, yaw, heads, lid)}


## Moves a crate between the hands of a worker (u 0) and a place (u 1); the hands stay on it.
static func hand_over(S: Array, x: float, y: float, yaw: float, st: Dictionary, spot: Vector3, u: float, heads: int, lid := false) -> void:
	var k := ss(0.0, 1.0, u)
	var c := rig_pt(x, y, yaw, Vector3(4.6, 0.0, 1.0)).lerp(spot, k)
	var a := face_k(fix_yaw(yaw)) * PI / 4.0
	var side := Vector3(-sin(a), cos(a), 0.0) * 0.07
	person(S, x, y, yaw, st, p_reach(x, y, yaw, c - side + Vector3(0, 0, 0.17), c + side + Vector3(0, 0, 0.17), 0.0, 1.2 * k))
	if not PROBE:
		fcrate(M.part(S, 1), c.x, c.y, c.z, heads, lid)


## Crate feeder: a hood full of empty crates over a slot; when the one in the slot is taken the next slides down.
## off = metres the next crate is still above the slot (0 = there).
static func feeder(S: Array, x: float, y: float, off: float) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	for d in [Vector2(-0.1, -0.1), Vector2(0.1, -0.1), Vector2(-0.1, 0.1), Vector2(0.1, 0.1)]:
		bx(pt, x + d.x - 0.012, x + d.x + 0.012, y + d.y - 0.012, y + d.y + 0.012, 0.0, 1.5, SS_D)
	bx(pt, x - 0.09, x + 0.09, y - 0.09, y + 0.09, 0.72, 0.8, SS)
	fcrate(pt, x, y, 0.8 + off, 0)
	bx(pt, x - 0.115, x + 0.115, y - 0.115, y + 0.115, 1.42, 2.15, HIVIS)
	bx(pt, x - 0.12, x + 0.12, y - 0.12, y + 0.12, 2.15, 2.22, STEEL_D)
	pg(pt, [Vector3(x - 0.06, y + 0.117, 1.55), Vector3(x + 0.06, y + 0.117, 1.55), Vector3(x + 0.06, y + 0.117, 2.05), Vector3(x - 0.06, y + 0.117, 2.05)], CBLUE.darkened(0.3), Vector3(0, 1, 0))


## The harvest tray in the ripe row: two files of three heads are cut, front file first; the files behind slide forward on
## the wet film. Whoever looks at the end of the loop sees the same tray as at the start.
static func _harvest_tray(S: Array, y: float, dry: bool) -> void:
	var q := M.part(S, 1, 0.3)
	var h := harvest_now()
	for k in 4:
		var yy := y + 0.13 - 0.1 * (k - float(h.slide))
		for i in 3:
			if yy > y + 0.14 or k * 3 + i < int(h.cut) or yy < y - 0.2:
				continue
			_head(q, HARV_X + 0.1 * i, yy, TIERS[0], 0.29 + 0.03 * ((i + k) % 2), 0.52 + 0.06 * (i % 2), 0 if (i + k) % 2 == 0 else 3, 0.3 * (i - 1), dry, yy < y - 0.02)


static func _nutrient(S: Array) -> void:
	var low := LSTATE == "input"
	tank(S, CLEAN_TANK.x, CLEAN_TANK.y, 2.6, 3.4, Color8(214, 216, 208), STORE_W if STORE_W >= 0.0 else (0.08 if low else 0.7), PERM)
	tank(S, 19.0, 8.3, 1.8, 3.0, Color8(214, 216, 208), 0.05 if low else 0.5, DOSE)
	if low and BSTAGE >= 4:
		full_mark(CLEAN_TANK.x, CLEAN_TANK.y, 2.6, 3.4, Color8(255, 180, 40) if int(PH * 8.0) % 2 == 0 else Color8(214, 140, 24), 0.0)
	for i in 3:
		var x := 16.9 + 1.1 * i
		var col: Color = [Color8(90, 160, 100), Color8(190, 130, 60), Color8(200, 70, 60)][i]
		tank(S, x, 10.4, 1.4, 2.0, col, 0.1 if low else 0.6, col.lightened(0.4))
		pump(S, x, 11.5, SS_D, 0.5)
		# tank -> pump suction, pump delivery -> dosing manifold
		pipe(S, [Vector3(x, 10.75, 0.58), Vector3(x + 0.3, 11.0, 0.58), Vector3(x + 0.3, 11.5, 0.58)], col, 0.13, not low)
		pipe(S, [Vector3(x + 0.155, 11.5, 0.8), Vector3(x + 0.155, 11.5, 1.05), Vector3(x + 0.155, 11.95, 1.05)], col, 0.12, not low)
	pipe(S, [Vector3(19.26, 11.95, 1.05), Vector3(16.2, 11.95, 1.05)], DOSE, 0.18, not low)
	if BSTAGE >= 4:   # sample taps on the front of the manifold
		var tp := M.part(S, 1, 0.6)
		for i in 3:
			var x := 17.055 + 1.1 * i
			rod(tp, Vector3(x, 11.97, 1.02), Vector3(x, 12.04, 1.02), 0.06, SS)
			rod(tp, Vector3(x, 12.04, 1.04), Vector3(x, 12.04, 0.9), 0.05, SS)
			bx(tp, x - 0.035, x + 0.035, 12.0, 12.02, 1.12, 1.17, [Color8(90, 160, 100), Color8(190, 130, 60), Color8(200, 70, 60)][i])
	pump(S, 17.6, 12.9, PUMPB, 0.8)
	# clean tank -> circulation pump -> past the manifold into the riser
	pipe(S, [Vector3(17.6, 8.85, 0.5), Vector3(19.7, 9.3, 0.5), Vector3(19.7, 12.9, 0.74), Vector3(18.08, 12.9, 0.74)], PERM, 0.18, not low)
	pipe(S, [Vector3(17.85, 12.9, 1.2), Vector3(17.85, 12.9, 1.7), Vector3(16.2, 12.9, 1.7), Vector3(16.2, 11.95, 1.05)], PERM, 0.18, not low)
	panel(S, 18.6, 19.6, 13.4, 1.8)


## Air handling unit, after the photographs in RESEARCH.md: framed panel sections on a base rail, louvred intake, two
## fan doors with round inspection windows (the wheel turns behind the glass), an open coil section with copper bends,
## chilled water pipes with valves, a drain trap, control box with conduit, roof ducts on flexible collars.
static func _air(S: Array) -> void:
	plinth(S, 16.2, 19.6, 1.3, 3.6, 0.2)
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var x0 := 16.4
	var x1 := 19.4
	var yf := 3.3
	bx(pt, x0 - 0.04, x1 + 0.04, 1.36, yf + 0.04, 0.2, 0.42, HAZ_K)
	bx(pt, x0, x1, 1.4, yf, 0.42, 3.0, AHU)
	var q := M.part(S, 1, 0.5)
	var fr := Color8(206, 214, 210)
	var front := func(xa: float, xb: float, za: float, zb: float, col: Color, off: float) -> void:
		pg(q, [Vector3(xa, yf + off, za), Vector3(xb, yf + off, za), Vector3(xb, yf + off, zb), Vector3(xa, yf + off, zb)], col, Vector3(0, 1, 0))
	for x in [x0, 17.1, 17.95, 18.6, x1]:
		bx(q, x - 0.03, x + 0.03, yf, yf + 0.03, 0.42, 3.0, fr)
	for z in [0.42, 2.94]:
		bx(q, x0, x1, yf, yf + 0.03, z, z + 0.07, fr)
	# intake louvres
	front.call(x0 + 0.08, 17.02, 0.7, 2.75, Color8(30, 40, 36), 0.004)
	for k in 6:
		bx(q, x0 + 0.08, 17.02, yf, yf + 0.04, 0.8 + 0.33 * k, 0.93 + 0.33 * k, fr.darkened(0.2))
	# fan doors: seam, handle, hinges, porthole with the wheel behind it
	var a := TAU * mph() * 2.0
	for d in [[17.18, 17.87], [18.68, 19.32]]:
		front.call(d[0], d[1], 0.62, 2.8, AHU.darkened(0.4), 0.004)
		front.call(d[0] + 0.035, d[1] - 0.035, 0.7, 2.72, AHU.lightened(0.08), 0.008)
		bx(q, d[1] - 0.12, d[1] - 0.07, yf, yf + 0.07, 1.2, 1.6, HAZ_K)
		for z in [0.95, 2.3]:
			bx(q, d[0] + 0.02, d[0] + 0.08, yf, yf + 0.06, z, z + 0.24, STEEL_D)
		var cx: float = (float(d[0]) + float(d[1])) * 0.5 - 0.02
		cyh(q, Vector3(cx, yf, 2.05), Vector3(cx, yf + 0.04, 2.05), 0.5, fr, 14)
		cyh(q, Vector3(cx, yf + 0.04, 2.05), Vector3(cx, yf + 0.05, 2.05), 0.4, Color8(20, 24, 28), 14)
		for j in 3:
			var t := a + j * TAU / 3.0
			beam(q, Vector3(cx, yf + 0.07, 2.05), Vector3(cx + cos(t) * 0.09, yf + 0.07, 2.05 + sin(t) * 0.36), 0.1, 0.05, SS)
	# open coil section: fins, copper return bends, drain trap
	front.call(18.02, 18.53, 0.7, 2.75, Color8(34, 36, 38), 0.004)
	for k in 8:
		var z := 0.82 + 0.24 * k
		ln(q, Vector3(18.03, yf + 0.02, z), Vector3(18.52, yf + 0.02, z), Color8(206, 122, 66), Vector3(0, 1, 0))
		ln(q, Vector3(18.03, yf + 0.02, z + 0.1), Vector3(18.52, yf + 0.02, z + 0.1), Color8(150, 162, 168), Vector3(0, 1, 0))
	pipe(S, [Vector3(18.3, yf + 0.1, 0.7), Vector3(18.3, yf + 0.16, 0.25), Vector3(19.7, yf + 0.16, 0.25), Vector3(19.7, yf + 0.16, 0.55)], PERM, 0.09, false)   # drain, into the condensate line
	# control box, lamps, conduit
	bx(q, 17.72, 18.12, yf + 0.04, yf + 0.16, 1.05, 1.75, CWHITE)
	for k in 3:
		bx(q, 17.77 + 0.11 * k, 17.83 + 0.11 * k, yf + 0.16, yf + 0.18, 1.55, 1.66, lc(Color8(100, 220, 110)) if k == 0 else Color8(60, 66, 66))
	rod(q, Vector3(17.92, yf + 0.1, 1.75), Vector3(17.92, yf + 0.1, 3.0), 0.05, STEEL_D)
	# east end: panel seams and the return filter grille
	for y in [1.95, 2.65]:
		ln(pt, Vector3(x1 + 0.002, y, 0.45), Vector3(x1 + 0.002, y, 2.95), fr, Vector3(1, 0, 0))
	for k in 7:
		ln(pt, Vector3(x1 + 0.003, 1.5, 0.75 + 0.2 * k), Vector3(x1 + 0.003, 1.9, 0.75 + 0.2 * k), STEEL_D, Vector3(1, 0, 0))
	# roof: standing seams, two fan cowls, a small hatch, a cable tray, lugs, and the ducts on flexible collars
	for x in [17.1, 17.95, 18.6]:
		bx(pt, x - 0.02, x + 0.02, 1.4, yf, 3.0, 3.07, fr)
	for y in [1.42, yf - 0.02]:
		bx(pt, x0, x1, y - 0.02, y + 0.02, 3.0, 3.07, fr)
	for x in [18.82, 19.2]:
		cz(pt, x, 1.85, 3.0, 3.3, 0.55, SS_D, 14)
		cz(pt, x, 1.85, 3.3, 3.34, 0.46, Color8(26, 30, 32), 14)
		for j in 3:
			var t2 := a + j * TAU / 3.0
			ln(pt, Vector3(x, 1.85, 3.36), Vector3(x + cos(t2) * 0.1, 1.85 + sin(t2) * 0.1, 3.36), SS)
	bx(pt, 18.72, 19.05, 2.45, 2.85, 3.0, 3.12, fr)
	ln(pt, Vector3(18.85, 2.86, 3.13), Vector3(18.95, 2.86, 3.13), HAZ_K)
	bx(pt, 16.55, 16.95, 1.7, 2.5, 3.0, 3.25, Color8(84, 126, 100))
	for k in 5:
		ln(pt, Vector3(16.58, 1.8 + 0.15 * k, 3.255), Vector3(16.92, 1.8 + 0.15 * k, 3.255), HAZ_K)
	bx(pt, 17.2, 19.3, 3.05, 3.13, 3.08, 3.16, STEEL_D)
	ln(pt, Vector3(17.2, 3.09, 3.17), Vector3(19.3, 3.09, 3.17), ORANGE)
	for x in [16.5, 19.3]:
		cz(pt, x, 3.15, 3.0, 3.2, 0.14, HIVIS, 8)
	if BSTAGE >= 4:
		cz(pt, 17.9, 2.3, 3.0, 3.4, 0.72, HAZ_K, 12)
		cyh(pt, Vector3(17.9, 2.3, 3.4), Vector3(17.9, 2.3, 5.2), 0.55, SS, 10)
		for z in [3.9, 4.6]:
			cz(pt, 17.9, 2.3, z, z + 0.1, 0.62, SS_D, 10)
		cyh(pt, Vector3(17.9, 2.3, 5.2), Vector3(17.9, 0.4, 5.6), 0.55, SS, 10)
		cyh(pt, Vector3(17.9, 0.4, 5.6), Vector3(6.6, 0.4, 5.6), 0.45, SS, 10)
		for k in 9:
			cyh(pt, Vector3(7.4 + 1.2 * k, 0.4, 5.6), Vector3(7.46 + 1.2 * k, 0.4, 5.6), 0.5, SS_D, 10)
	# chilled water flow and return into the coil section
	for d in [[18.1, Color8(62, 190, 226)], [18.45, Color8(30, 90, 170)]]:
		pipe(S, [Vector3(d[0], 0.04, 4.4), Vector3(d[0], 3.62, 4.4), Vector3(d[0], 3.62, 2.6), Vector3(d[0], yf, 2.6)], d[1], 0.13, LSTATE != "input", 5)
		if BSTAGE >= 4:
			wheel(M.part(S, 1, 0.6), d[0], 3.76, 3.2, 0.2, 0.4)
			var fl := M.part(S, 1, 0.6)   # wall flange: a wide disc, a ring of bolts
			cyh(fl, Vector3(d[0], 0.03, 4.4), Vector3(d[0], 0.07, 4.4), 0.34, SS, 12)
			for j in 6:
				var ta := TAU * j / 6.0
				bx(fl, d[0] + cos(ta) * 0.065 - 0.012, d[0] + cos(ta) * 0.065 + 0.012, 0.07, 0.085, 4.36 + sin(ta) * 0.26, 4.44 + sin(ta) * 0.26, SS_D)


static func _bench(S: Array) -> void:
	# germination cabinet: glazed, lit shelves of plug trays
	plinth(S, 4.0, 5.9, 9.0, 9.9, 0.05)
	if BSTAGE >= 3:
		var pt := M.part(S, 1)
		bx(pt, 4.1, 5.8, 9.05, 9.6, 0.0, 2.4, CWHITE)
		var lit := LSTATE != "power"
		pg(pt, [Vector3(4.18, 9.601, 0.3), Vector3(5.72, 9.601, 0.3), Vector3(5.72, 9.601, 2.2), Vector3(4.18, 9.601, 2.2)], Color8(120, 50, 108) if lit else Color8(40, 36, 44), Vector3(0, 1, 0))
		var q := M.part(S, 1, 0.5)
		for k in 3:
			ln(q, Vector3(4.2, 9.62, 0.55 + 0.6 * k), Vector3(5.7, 9.62, 0.55 + 0.6 * k), SS, Vector3(0, 1, 0))
			if LSTATE != "input" and BSTAGE >= 4:
				for i in 7:
					bx(q, 4.25 + 0.2 * i, 4.36 + 0.2 * i, 9.6, 9.63, 0.58 + 0.6 * k, 0.76 + 0.6 * k, LEAF_L)
	# sowing table and harvest table with wash sink and crates
	if BSTAGE >= 3:
		var b := M.part(S, 1)
		for spot in [[4.3, 5.7, 10.55, 11.15], [4.46, 5.75, 12.45, 13.05]]:
			bx(b, spot[0], spot[1], spot[2], spot[3], 0.82, 0.92, SS)
			for x in [spot[0] + 0.02, spot[1] - 0.07]:
				bx(b, x, x + 0.05, spot[2] + 0.05, spot[3] - 0.05, 0.0, 0.82, SS_D)
		for i in [0, 2]:   # the place between them is the seeder's
			bx(b, 4.4 + 0.42 * i, 4.75 + 0.42 * i, 10.65, 11.05, 0.92, 1.0, Color8(44, 48, 50))
			for j in (3 if BSTAGE >= 4 else 0):
				bx(b, 4.45 + 0.42 * i + 0.1 * j, 4.5 + 0.42 * i + 0.1 * j, 10.8, 10.9, 1.0, 1.1, LEAF_L if j <= i else Color8(196, 170, 120))
		_seed_trays(S)
		_washer(S)
		_pack_line(S)
		_stack(S)
		_hoist(S)


## Wash sink, crate place, roller line to the store hatch in the west wall, crate feeder. All moving things read pack_now().
static func _pack_line(S: Array) -> void:
	var p := pack_now()
	var b := M.part(S, 1)
	var wet := LSTATE != "input" and BSTAGE >= 4
	# sink: steel rim, water, heads drifting out from under the hood to the packer's end
	bx(b, 4.74, 5.42, 12.47, 12.83, 0.92, 1.12, SS)
	pg(b, [Vector3(4.765, 12.49, 1.122), Vector3(5.4, 12.49, 1.122), Vector3(5.4, 12.81, 1.122), Vector3(4.765, 12.81, 1.122)], PERM.darkened(0.12) if wet else Color8(70, 76, 80))
	for k in 5:
		var x := SINK.x + 0.15 * (k - 1 + float(p.drift))
		if k == 0 or x > 5.45 or LSTATE in ["input", "idle"] or not wet:
			continue
		for j in 2:
			var bob := 0.02 * sin(TAU * (WPH * 6.0 + 0.3 * k + 0.5 * j)) if moving() else 0.0
			cz(b, x, SINK.y + 0.13 * j, 1.1, 1.24 + bob, 0.19, KINDS[(k + j) % 2 * 3][0], 7, 0.13)
			cz(b, x, SINK.y + 0.13 * j, 1.22 + bob, 1.31 + bob, 0.11, KINDS[(k + j) % 2 * 3][1], 6, 0.04)
	bx(b, 5.42, 5.72, 12.45, 12.85, 0.92, 1.55, CWHITE)
	pg(b, [Vector3(5.47, 12.852, 1.05), Vector3(5.67, 12.852, 1.05), Vector3(5.67, 12.852, 1.4), Vector3(5.47, 12.852, 1.4)], PERM, Vector3(0, 1, 0))
	rod(b, Vector3(5.1, 12.86, 0.92), Vector3(5.1, 12.86, 1.5), 0.05, SS_D)
	rod(b, Vector3(5.1, 12.86, 1.5), Vector3(5.1, 12.72, 1.5), 0.05, SS_D)
	# lids in a pile at the front of the table
	for i in 3:
		bx(b, PCR.x - 0.08, PCR.x + 0.08, 12.86, 13.02, 0.92 + 0.07 * i, 0.98 + 0.07 * i, LID)
	if bool(p.crate):
		fcrate(b, PCR.x, PCR.y, 0.92, int(p.heads), bool(p.lid))
	# roller line
	bx(b, 0.45, 4.39, LINE.y - 0.1, LINE.y + 0.1, 0.62, 0.72, SS_D)
	var rx := 0.5
	while rx < 4.38:
		bx(b, rx, rx + 0.035, LINE.y - 0.085, LINE.y + 0.085, 0.72, 0.78, STEEL_L)
		rx += 0.09
	for i in 6:
		for y in [LINE.y - 0.09, LINE.y + 0.07]:
			bx(b, 0.6 + 0.72 * i, 0.63 + 0.72 * i, y, y + 0.02, 0.0, 0.62, SS_D)
	for y in [LINE.y - 0.11, LINE.y + 0.11]:
		ln(b, Vector3(0.45, y, 0.9), Vector3(4.39, y, 0.9), HIVIS)
	if LSTATE != "input" and BSTAGE >= 4:
		for k in range(1, 8):
			var x := LINE.x - LPITCH * (k + float(p.move))
			if x > 0.2:
				fcrate(b, x, LINE.y, LINE.z, 0, true)
				fcrate(b, x, LINE.y, LINE.z + 0.4, 0, true)
	for i in int(p.placed):
		fcrate(b, LINE.x - LPITCH * float(p.move), LINE.y, LINE.z + 0.4 * i, 0, true)
	# hatch to the stores: a cased tunnel in front of the wall with a dark mouth and a lamp
	bx(b, 0.08, 0.5, LINE.y - 0.2, LINE.y + 0.2, 0.0, 2.05, CWHITE)
	bx(b, 0.08, 0.53, LINE.y - 0.22, LINE.y + 0.22, 2.05, 2.15, STEEL_D)
	pg(b, [Vector3(0.502, LINE.y - 0.14, 0.7), Vector3(0.502, LINE.y + 0.14, 0.7), Vector3(0.502, LINE.y + 0.14, 1.85), Vector3(0.502, LINE.y - 0.14, 1.85)], Color8(18, 22, 24), Vector3(1, 0, 0))
	for k in 4:
		ln(b, Vector3(0.504, LINE.y - 0.12 + 0.08 * k, 1.45), Vector3(0.504, LINE.y - 0.12 + 0.08 * k, 1.85), Color8(196, 170, 60), Vector3(1, 0, 0))
	bx(b, 0.5, 0.53, LINE.y - 0.03, LINE.y + 0.03, 1.9, 2.02, lc(Color8(100, 220, 110)))
	feeder(S, FEED2.x, FEED2.y, float(p.feed))


## The food crate stack: the stock gauge of the floor, 4 x 4 crates on a pallet, up to six high.
static func _stack(S: Array) -> void:
	var b := M.part(S, 1)
	var full: int = {"work": 0, "nocrew": 0, "power": 0, "damaged": 0, "idle": 6}.get(LSTATE, -1)
	bx(b, 5.4, 6.16, 7.2, 7.96, 0.0, 0.14, Color8(150, 116, 72))
	for i in 4:
		for j in 4:
			var n: int = full if full > 0 else [4, 4, 3, 3, 4, 3, 3, 2, 3, 3, 2, 1, 3, 2, 1, 0][i * 4 + j]
			if full < 0:
				n = 1 if BSTAGE >= 4 and i + j == 0 else 0
			if BSTAGE < 4:
				n = 0
			if STORE >= 0.0 and BSTAGE >= 4:   # the store's level, column by column from the back
				n = clampi(int(round(STORE * 96.0)) - 6 * (i * 4 + j), 0, 6)
			for k in n:
				fcrate(b, 5.51 + 0.18 * i, 7.31 + 0.18 * j, 0.14 + 0.36 * k, 6 if k == n - 1 else 0)
	if LSTATE == "idle" and BSTAGE >= 4:
		full_mark_sq(5.78, 7.58, 0.41, 2.35)


## Food hoist: two guide posts, a platform and a duct head; a full crate rides up into the duct.
static func _hoist(S: Array) -> void:
	var h := harvest_now()
	var b := M.part(S, 1)
	for dy in [-0.13, 0.13]:
		bx(b, HOIST.x - 0.015, HOIST.x + 0.015, HOIST.y + dy - 0.015, HOIST.y + dy + 0.015, 0.0, 3.9, HIVIS)
	bx(b, HOIST.x - 0.1, HOIST.x + 0.1, HOIST.y - 0.1, HOIST.y + 0.1, 0.0, 0.1, STEEL_D)
	var z: float = HOIST.z + 3.0 * float(h.up)
	bx(b, HOIST.x - 0.09, HOIST.x + 0.09, HOIST.y - 0.09, HOIST.y + 0.09, z - 0.07, z, STEEL)
	if bool(h.on_hoist):
		fcrate(b, HOIST.x, HOIST.y, z, 6)
	bx(b, HOIST.x - 0.13, HOIST.x + 0.13, HOIST.y - 0.15, HOIST.y + 0.15, 3.65, 4.74, STEEL)   # the grey roof stands proud of its yellow edge
	pg(b, [Vector3(HOIST.x + 0.132, HOIST.y - 0.1, 3.75), Vector3(HOIST.x + 0.132, HOIST.y + 0.1, 3.75), Vector3(HOIST.x + 0.132, HOIST.y, 4.45)], LEAF_L, Vector3(1, 0, 0))
	for z2 in [3.64, 4.62]:
		bx(b, HOIST.x - 0.14, HOIST.x + 0.14, HOIST.y - 0.16, HOIST.y + 0.16, z2, z2 + 0.08, HIVIS)
	feeder(S, FEED1.x, FEED1.y, float(h.feed))
	# harvest trolley at the ripe row
	var c := M.part(S, 1)
	bx(c, TROL.x - 0.1, TROL.x + 0.1, TROL.y - 0.085, TROL.y + 0.085, 0.62, 0.7, SS)
	for d in [Vector2(-0.09, -0.07), Vector2(0.075, -0.07), Vector2(-0.09, 0.06), Vector2(0.075, 0.06)]:
		bx(c, TROL.x + d.x, TROL.x + d.x + 0.015, TROL.y + d.y, TROL.y + d.y + 0.015, 0.1, 0.62, SS_D)
		cz(c, TROL.x + d.x + 0.008, TROL.y + d.y + 0.008, 0.0, 0.1, 0.05, HAZ_K, 6)
	if bool(h.crate):
		fcrate(c, TROL.x, TROL.y, TROL.z, int(h.heads))


static func _water_lines(S: Array) -> void:
	var live := LSTATE != "input"
	# clean water comes from the riser at the west wall, overhead, and drops straight into the clean tank
	pipe(S, [Vector3(0.25, 8.9, 6.4), Vector3(0.25, 0.3, 6.4)], PERM, 0.2, live)
	pipe(S, [Vector3(0.25, 0.3, 6.4), Vector3(16.1, 0.3, 6.4), Vector3(16.1, 8.4, 6.4), Vector3(17.2, 8.4, 6.4), Vector3(17.2, 8.4, 3.9)], PERM, 0.2, live)
	# nutrient riser up beside the station, header high over the lane, a drop into every rack riser
	pipe(S, [Vector3(16.2, 11.95, 1.05), Vector3(16.2, 11.95, 6.0), Vector3(15.55, 11.95, 6.0)], DOSE, 0.17, live)
	pipe(S, [Vector3(15.55, 12.4, 6.0), Vector3(15.55, 1.05, 6.0)], DOSE, 0.17, live)
	for r in ROWS:
		pipe(S, [Vector3(15.55, r[2], 6.0), Vector3(15.55, r[2], 4.35)], DOSE, 0.1, live)
	# condensate from the air handler: up, over the lane, down into the clean tank
	pipe(S, [Vector3(19.4, 2.4, 0.55), Vector3(19.7, 2.4, 0.55), Vector3(19.7, 4.9, 0.55), Vector3(19.7, 4.9, 6.2), Vector3(19.7, 7.3, 6.2),
		Vector3(17.55, 8.15, 6.2), Vector3(17.55, 8.15, 3.7)], PERM, 0.12, true, 3)
	for p in [[19.75, 4.9, 6.2], [19.75, 7.0, 6.2], [16.1, 4.95, 6.4], [16.1, 7.15, 6.4]]:
		stand(S, p[0], p[1], p[2])


## Slab scissor lift: yellow base on wheels, two pairs of crossed arms of fixed length that open as it rises, deck and
## rails. z = deck height (0.95 folded, 2.3 at the top tier).
static func _lift(S: Array, x: float, y: float, z: float) -> void:
	var pt := M.part(S, 1)
	bx(pt, x - 0.31, x + 0.31, y - 0.14, y + 0.14, 0.14, 0.46, HIVIS)
	bx(pt, x - 0.29, x + 0.29, y - 0.12, y + 0.12, 0.46, 0.5, STEEL_D)
	haz(pt, Vector3(x - 0.31, y + 0.142, 0.22), Vector3(x + 0.31, y + 0.142, 0.22), 10, Vector3(0, 1, 0))
	for dx in [-0.22, 0.22]:
		cyh(pt, Vector3(x + dx, y - 0.17, 0.17), Vector3(x + dx, y + 0.17, 0.17), 0.17, HAZ_K, 10)
	var lo := 0.54
	var hi := z - 0.14
	var stage_h := (hi - lo) / 2.0
	var arm := 2.1                                   # metres, constant
	var wd := sqrt(maxf(0.01, arm * arm - stage_h * stage_h)) / 4.0
	var xl := x - 0.27                                # the west ends are pinned, the east ends run in a slot
	for yy in [y - 0.1, y + 0.115]:
		var front: bool = yy > y
		for i in 2:
			var za := lo + stage_h * i
			var zb := za + stage_h
			beam(pt, Vector3(xl, yy, za), Vector3(xl + wd, yy, zb), 0.07, 0.15, Color8(232, 126, 36) if front else Color8(150, 78, 28))
			beam(pt, Vector3(xl + wd, yy + 0.012, za), Vector3(xl, yy + 0.012, zb), 0.07, 0.15, Color8(250, 160, 60) if front else Color8(170, 92, 34))
			if front:
				for p in [Vector3(xl, yy + 0.03, za), Vector3(xl + wd, yy + 0.03, za), Vector3(xl + wd * 0.5, yy + 0.03, (za + zb) * 0.5), Vector3(xl, yy + 0.03, zb), Vector3(xl + wd, yy + 0.03, zb)]:
					cyh(pt, p - Vector3(0, 0.02, 0), p, 0.09, HAZ_K, 6)
	rod(pt, Vector3(xl + 0.05, y, lo), Vector3(xl + wd * 0.5, y, lo + stage_h * 1.1), 0.09, SS)      # hydraulic ram
	bx(pt, x - 0.32, x + 0.32, y - 0.15, y + 0.15, z - 0.12, z, HIVIS)
	pg(pt, [Vector3(x - 0.3, y - 0.13, z + 0.003), Vector3(x + 0.3, y - 0.13, z + 0.003), Vector3(x + 0.3, y + 0.13, z + 0.003), Vector3(x - 0.3, y + 0.13, z + 0.003)], STEEL_D)
	for d in [Vector2(-0.31, -0.14), Vector2(0.0, -0.14), Vector2(0.31, -0.14), Vector2(-0.31, 0.14), Vector2(0.0, 0.14), Vector2(0.31, 0.14)]:
		rod(pt, Vector3(x + d.x, y + d.y, z), Vector3(x + d.x, y + d.y, z + 1.0), 0.04, HIVIS)
	for h in [0.5, 1.0]:
		for e in [[-0.31, -0.14, 0.31, -0.14], [-0.31, 0.14, 0.31, 0.14], [-0.31, -0.14, -0.31, 0.14], [0.31, -0.14, 0.31, 0.14]]:
			ln(pt, Vector3(x + e[0], y + e[1], z + h), Vector3(x + e[2], y + e[3], z + h), HIVIS)


## The figure at each post while the bay waits (the game's idle and no-input states).
static func _waiting() -> Array:
	return [
		func(S: Array) -> void: person(S, 10.4, 13.22, PI * 0.25, GROW, p_hands(2.4, -0.8, 2.8, 2.6, 1.0, 2.8, 0.0, 0.2, "tablet")),
		func(S: Array) -> void: person(S, 5.0, 10.38, PI * 0.25, SEED, p_hands(0.8, -2.8, 0.6, 0.8, 2.8, 0.6)),
		func(S: Array) -> void: person(S, H_AT.x, 4.66, PI * 0.25, HARV, p_hands(0.8, -2.8, 0.6, 2.0, 1.4, 3.6)),
		func(S: Array) -> void: person(S, 18.05, 12.2, PI * 0.25, SEED, p_hands(2.4, -0.8, 2.8, 2.6, 1.0, 2.8, 0.0, 0.2, "tablet")),
		func(S: Array) -> void: person(S, P_AT.x, P_AT.y, PI * 0.5, HARV, p_hands(0.8, -2.8, 0.6, 0.8, 2.8, 0.6)),
	]


const POSTS := [Vector2(10.4, 13.2), Vector2(5.0, 10.38), Vector2(7.0, 4.62), Vector2(18.05, 12.2), Vector2(4.72, 12.3)]


## Nutrient technician: walks in front of the manifold from tap to tap (A, B, pH, B), fills a bottle, holds it to the
## light. 18 s.
static func _nutech(S: Array) -> void:
	var xs := [16.95, 18.05, 19.15, 18.05]
	var steps: Array = []
	for seg in 4:
		var here := Vector2(xs[seg], 12.17)
		var tap := Vector3(here.x + 0.105, 12.04, 0.84)
		var fill := func(u: float) -> void:
			person(S, here.x, here.y, -PI * 0.25, SEED, p_reach(here.x, here.y, -PI * 0.25, tap + Vector3(0.0, 0.02, 0.35), tap - Vector3(0.0, 0.0, 0.12), 0.25, 0.8, "bottle"))
			if u > 0.25 and u < 0.85:
				ln(M.part(S, 2), tap + Vector3(0, 0, 0.06), tap - Vector3(0, 0, 0.1), DOSE)
		var look := func(_u: float) -> void:
			person(S, here.x, here.y, PI * 0.25, SEED, p_hands(2.4, -1.4, 3.0, 3.0, 1.6, 7.2, 0.0, -0.2, "bottle"))
		steps.append({"w": 1.0, "f": fill})
		steps.append({"w": 1.0, "f": look})
		steps.append({"walk": [here, Vector2(xs[(seg + 1) % 4], 12.17)], "prop": "bottle"})
	route(S, SEED, steps, WPH * WS, WS)


# ------------------------------------------------------------------ packer
const SINK := Vector2(4.85, 12.56)            # the pair of heads next to the packer
const PCR := Vector2(4.6, 12.6)               # crate place on the table (0.92 m high)
const LINE := Vector3(4.28, 12.6, 0.78)       # head of the roller line
const LPITCH := 0.56
const FEED2 := Vector2(4.28, 12.16)
const P_AT := Vector2(4.72, 12.4)
const P_LINE := Vector2(4.28, 12.4)
const P_ROUND := 1.25                         # seconds to move two heads


## One packed crate takes 9 s; two make a stack, so the loop is 18 s. Start and length of the steps after the heads.
static func pack_times() -> Dictionary:
	var w1 := route_m([P_AT, P_LINE]) / WALK_MS
	var d := {"lid": 3.0 * P_ROUND}
	d["lift"] = float(d.lid) + 1.0
	d["go"] = float(d.lift) + 0.4
	d["put"] = float(d.go) + w1
	d["empty"] = float(d.put) + 0.65
	d["back"] = float(d.empty) + 0.65
	d["set"] = float(d.back) + w1
	return d


## Where everything on the packing line is now: heads in the crate, lid, crates placed on the line, drift of the heads in
## the sink, feeder slot, travel of the line.
static func pack_now() -> Dictionary:
	if not posted(4):
		return {"heads": 0 if LSTATE in ["input", "work"] or BSTAGE < 4 else 4, "lid": false, "crate": BSTAGE >= 4, "placed": 0, "drift": 1.0, "feed": 0.0, "move": 0.0}
	var t18 := fposmod(WPH, 1.0) * WS
	var t := fposmod(t18, 9.0)
	var tm := pack_times()
	var heads := 0
	for r in 3:
		if t >= P_ROUND * (r + 0.86):
			heads += 2
	var taken := 0
	var since := 9.0
	for r in 3:
		if t >= P_ROUND * (r + 0.32):
			taken += 1
			since = t - P_ROUND * (r + 0.32)
	var second := t18 >= 9.0
	var placed := (1 if second else 0) + (1 if t >= float(tm.put) + 0.65 else 0)
	return {"heads": heads, "lid": t > float(tm.lid) + 0.75, "crate": t < float(tm.lift) or t >= 8.98, "placed": placed,
		"drift": 1.0 + (1.0 - ss(0.0, 0.6, since) if taken > 0 else 0.0), "feed": 0.75 * (1.0 - ss(0.1, 0.8, t - float(tm.back))) if t > float(tm.empty) + 0.1 else 0.0,
		"move": ss(float(tm.back) + 9.2, 18.0, t18)}


## Packer on the far side of the table, face to the camera: two heads out of the water into the crate, three times; lid on;
## crate onto the line, the second one on top of the first; a new empty crate from the feeder.
static func _packer(S: Array) -> void:
	var tm := pack_times()
	var t18 := fposmod(WPH, 1.0) * WS
	var second := t18 >= 9.0
	var S0 := PI * 0.5
	var pack := func(u: float) -> void:
		var v := minf(u * 3.0, 2.999)
		var rnd := int(v)
		v -= rnd
		var water := [Vector3(SINK.x, SINK.y, 1.16), Vector3(SINK.x, SINK.y + 0.13, 1.16)]
		var inbox := [Vector3(PCR.x + 0.047 * (rnd - 1), PCR.y - 0.03, 1.3), Vector3(PCR.x + 0.047 * (rnd - 1), PCR.y + 0.03, 1.3)]
		var k := ss(0.44, 0.8, v) - ss(0.88, 1.0, v)          # 0 at the sink, 1 at the crate
		var up := 0.42 * (ss(0.32, 0.5, v) - ss(0.68, 0.86, v)) + 0.3 * (1.0 - ss(0.02, 0.24, v))
		var a: Vector3 = (water[0] as Vector3).lerp(inbox[0], k) + Vector3(0, 0, up)
		var b: Vector3 = (water[1] as Vector3).lerp(inbox[1], k) + Vector3(0, 0, up)
		var yaw := lerpf(PI * 0.25, PI * 0.75, k)
		person(S, P_AT.x, P_AT.y, yaw, HARV, p_reach(P_AT.x, P_AT.y, yaw, a if k < 0.5 else b, b if k < 0.5 else a, 0.0, 1.2))
		if v >= 0.3 and v < 0.86 and not PROBE:
			var pt := M.part(S, 2)
			head_at(pt, a)
			head_at(pt, b)
			if v < 0.62:   # water runs off
				for i in 4:
					var fz := fposmod(v * 6.0 + i * 0.27, 1.0)
					bx(pt, a.x + 0.02 * (i % 2), a.x + 0.02 * (i % 2) + 0.012, b.y, b.y + 0.012, lerpf(a.z - 0.1, 1.13, fz), lerpf(a.z - 0.1, 1.13, fz) + 0.08, Color8(170, 214, 250))
	var lid := func(u: float) -> void:   # a lid from the pile in front, pressed onto the crate
		var k := ss(0.25, 0.7, u)
		var c := Vector3(PCR.x, lerpf(12.94, PCR.y, k), lerpf(1.1, 1.29, k) + 0.25 * sin(PI * k))
		person(S, P_AT.x, P_AT.y, PI * 0.75, HARV, p_reach(P_AT.x, P_AT.y, PI * 0.75, c + Vector3(0.07, 0, 0.05), c + Vector3(-0.07, 0, 0.05), 0.0, 1.6))
		if u > 0.2 and u <= 0.75 and not PROBE:
			bx(M.part(S, 2), c.x - 0.083, c.x + 0.083, c.y - 0.083, c.y + 0.083, c.z, c.z + 0.06, LID)
	var spot := Vector3(PCR.x, PCR.y, 0.92)
	var goal := Vector3(LINE.x, LINE.y, LINE.z + (0.4 if second else 0.0))
	var slot := Vector3(FEED2.x, FEED2.y, 0.8)
	route(S, HARV, [{"sec": tm.lid, "f": pack}, {"sec": 1.0, "f": lid},
		{"sec": 0.4, "f": func(u: float) -> void: hand_over(S, P_AT.x, P_AT.y, PI * 0.75, HARV, spot, 1.0 - u, 6, true)},
		walk_crate(S, [P_AT, P_LINE], 6, true),
		{"sec": 0.65, "f": func(u: float) -> void: hand_over(S, P_LINE.x, P_LINE.y, S0, HARV, goal, u, 6, true)},
		{"sec": 0.65, "f": func(u: float) -> void: hand_over(S, P_LINE.x, P_LINE.y, -S0, HARV, slot, 1.0 - ss(0.35, 1.0, u), 0)},
		walk_crate(S, [P_LINE, P_AT], 0),
		{"w": 1.0, "f": func(u: float) -> void: hand_over(S, P_AT.x, P_AT.y, PI * 0.75, HARV, spot, u, 0)}], t18, 9.0)


static func _workers(S: Array) -> void:
	if BSTAGE < 3:
		return
	if not staffed():
		_lift(S, L_AT.x, L_AT.y, L_LOW)
		return
	if GAME:
		if not posted(0):
			_lift(S, L_AT.x if LSTATE != "damaged" else 14.0, L_AT.y, L_LOW)
		game_crew(S, [_grower, _seeder, _harvester, _nutech, _packer], _waiting())
		return
	match LSTATE:
		"work":
			_grower(S)
			_seeder(S)
			_harvester(S)
			_nutech(S)
			_packer(S)
		"nocrew":
			_lift(S, L_AT.x, L_AT.y, L_LOW)
		"idle":
			_lift(S, L_AT.x, L_AT.y, L_LOW)
			person(S, 16.3, 13.1, 0.0, GROW, p_hands(2.6, -1.0, 2.8, 2.6, 1.0, 2.8, 0.0, 0.3, "tablet"))
			person(S, 5.0, 11.6, -PI * 0.5, SEED, p_hands(2.6, -1.4, 2.4, 2.6, 1.4, 2.4, 0.2, 0.4))
		"input":
			_lift(S, L_AT.x, L_AT.y, L_LOW)
			BRIGHT.append([17.9, 9.9, 1.0, 46.0])
			person(S, 17.75, 9.75, -2.6, GROW, p_hands(2.6, -0.8, 3.4, 2.6, 0.8, 3.4, 0.2, 0.3, "tablet"))
			person(S, 19.2, 9.7, PI, HARV, p_hands(1.0, -2.8, 0.8, 3.4, 0.8, 6.4, 0.0, 0.2))
		"power":
			_lift(S, L_AT.x, L_AT.y, L_LOW)
			person(S, 16.6, 4.4, -PI * 0.5, GROW, p_hands(1.0, -3.0, 0.6, 3.4, 1.0, 4.4))
			person(S, 5.0, 8.4, 0.0, SEED, p_hands(1.0, -3.0, 0.6, 2.4, 2.0, 6.4))
		_:
			_lift(S, 14.0, L_AT.y, L_LOW)
			person(S, 8.2, 13.2, -PI * 0.5, GROW, p_hands(3.2, -1.2, 0.8 + 0.6 * osc(3), 3.2, 1.2, 0.8, 0.9, 1.0))
			person(S, 9.4, 13.25, -2.0, HARV, p_hands(3.6, -1.0, 3.2, 3.6, 1.0, 3.2, 0.2, 0.7, "wheel", PH))


const L_AT := Vector2(10.4, 12.86)     # scissor lift
const L_LOW := 0.95
const L_TOP := 2.3                     # the grower's hands are at the top tray (3.45 m)


static func _grower(S: Array) -> void:
	var u := WPH
	var z := lerpf(L_LOW, L_TOP, ss(0.03, 0.24, u) - ss(0.76, 0.97, u))
	_lift(S, L_AT.x, L_AT.y, z)
	var at := Vector2(L_AT.x - 0.06, L_AT.y - 0.06)
	turned(func(t: float) -> void: _grower_step(S, fposmod(t / WS, 1.0), at, z), WPH * WS)


static func _grower_step(S: Array, u: float, at: Vector2, z: float) -> void:
	var up := -PI * 0.25     # side on to the camera, towards the rack
	var top: float = TIERS[2]
	if u < 0.25 or u >= 0.75:   # riding: both hands on the front rail
		person(S, at.x, at.y, PI * 0.25, GROW, p_reach(at.x, at.y, PI * 0.25, Vector3(at.x + 0.13, L_AT.y + 0.05, z + 1.0), Vector3(at.x + 0.02, L_AT.y + 0.14, z + 1.0), 0.0, 0.3, "", 0.0, z), z)
	elif u < 0.64:   # four leaves: reach over the tray, snip, bring it back, into the pouch
		var k := fposmod((u - 0.25) / 0.0975, 1.0)
		var n := int((u - 0.25) / 0.0975)
		var leaf := Vector3(at.x + 0.05 + 0.04 * (n % 3), 12.58, top + 0.3)
		var pouch := rig_pt(at.x, at.y, up, Vector3(1.6, 2.2, 0.6), 0.0, z)
		var back := ss(0.5, 0.8, k) - ss(0.88, 1.0, k)
		var h := leaf.lerp(pouch, back)
		person(S, at.x, at.y, up, GROW, p_reach(at.x, at.y, up, leaf + Vector3(-0.03, 0.02, 0.05 * sin(k * TAU)), h, 0.0, 1.0 * (1.0 - back) + 0.2, "", 0.0, z), z)
		if k > 0.4 and k < 0.84 and not PROBE:
			var pt := M.part(S, 2)
			cz(pt, h.x, h.y, h.z, h.z + 0.16, 0.08, KINDS[0][0], 6, 0.17)
			cz(pt, h.x, h.y, h.z + 0.14, h.z + 0.24, 0.13, KINDS[3][1], 6, 0.05)
	else:   # note it, back to the rail
		person(S, at.x, at.y, PI * 0.25, GROW, p_hands(2.6, -0.8, 3.0, 2.8, 0.8, 3.0 + 0.4 * sin(u * TAU * 40.0), 0.0, 0.3, "tablet"), z)


## The seeder's tray: one size wherever it is, 1 x 0.5 m, in the hands, on the table and in the rack.
const SEED_ROW := 4
const SEED_L := 0.26
const SEED_AT := Vector3(7.13, 10.2, 0.76)      # the free place in the front file of row 5's bottom tier
const SEED_BACK := Vector3(7.13, 10.05, 0.76)   # where the last tray stands, under the shelf
const SEED_TAB := Vector3(5.0, 10.66, 0.93)
const S_CAB := Vector2(5.0, 10.0)
const S_TAB := Vector2(5.0, 10.45)
const S_ROW := Vector2(7.13, 10.45)
const S_AISLE := Vector2(5.95, 10.37)           # past the table's end


## A tray with n of its ten plugs, its long side across yaw.
static func seed_tray(pt: Dictionary, c: Vector3, yaw: float, n: int, shade := 0.0) -> void:
	var T2 := M.sub(_T, w(c), yaw)
	var hl := SEED_L * 2.0
	L.bx(pt, T2, -0.24, 0.24, -hl, hl, 0.0, 0.1, L.rp(Color8(66, 72, 76).darkened(shade)))
	L.bx(pt, T2, -0.18, 0.18, -hl + 0.06, hl - 0.06, 0.1, 0.105, L.rp(FILM))
	for i in n:
		var u := -hl + 0.16 + (i % 5) * (hl * 2.0 - 0.32) / 4.0
		var v := 0.1 if i >= 5 else -0.1
		L.bx(pt, T2, v - 0.06, v + 0.06, u - 0.065, u + 0.065, 0.1, 0.23, L.rp(Color8(176, 122, 72).darkened(shade)))
		L.bx(pt, T2, v - 0.04, v + 0.04, u - 0.06, u + 0.05, 0.27, 0.38, L.rp(LEAF_L.darkened(shade)))


## Lengths in seconds of the seeder's steps: take, walk, lay, plug, pick, walk, place, walk. The walks take most of the loop.
static func seed_times() -> Array:
	var a := route_m([S_CAB, S_TAB]) / WALK_MS
	var b := route_m([S_TAB, S_AISLE, S_ROW]) / WALK_MS
	var c := route_m([S_ROW, S_AISLE, S_CAB]) / WALK_MS
	return [1.0, a, 0.45, WS - 1.0 - a - 0.45 - 0.45 - b - 1.3 - c, 0.45, b, 1.3, c]


## The seeder's trays that nobody holds. table: plugs in the tray on the table, -1 = none there. rack: how far the new tray
## has slid from the front place to the back one (1 = there, where the last one stood: the loop's start), -1 = in the hands.
static func seed_now() -> Dictionary:
	if not posted(1):
		return {"table": -1, "rack": 1.0}
	var at: Array = [0.0]
	for d in seed_times():
		at.append(float(at.back()) + float(d))
	var t := fposmod(WPH, 1.0) * WS
	var out := {"table": -1, "rack": 1.0}
	if t >= at[2] + 0.4 and t < at[4] + 0.05:
		out.table = int(clampf((t - at[3]) / (at[4] - at[3]) * 1.12, 0.0, 1.0) * 10.0)
	if t >= at[6] + 1.0:   # on the shelf; it glides to the back once the seeder is on the way home
		out.rack = ss(at[7] + 1.6, at[7] + 3.2, t)
	elif t >= at[2]:
		out.rack = -1.0
	return out


static func _seed_trays(S: Array) -> void:
	if BSTAGE < 4:
		return
	var s := seed_now()
	if int(s.table) >= 0:
		seed_tray(M.part(S, 1), SEED_TAB, -PI * 0.5, int(s.table))
	if LSTATE == "damaged" or LSTATE == "input":
		return
	seed_tray(M.part(S, 1), SEED_BACK, PI * 0.5, 10, 0.3)
	if float(s.rack) >= 0.0 and float(s.rack) < 1.0:
		seed_tray(M.part(S, 1), SEED_AT.lerp(SEED_BACK, float(s.rack)), PI * 0.5, 10, 0.3 * float(s.rack))


## Seeder (18 s): draws a tray out of the germination cabinet, lays it on the sowing table, sets ten plugs, carries it to row 5,
## slides it into the gap of the bottom tier and walks home; the tray stays in the rack.
static func _seeder(S: Array) -> void:
	var d := seed_times()
	var hold := func(at: Vector2, yaw: float, c: Vector3, n: int, lean: float, crouch: float) -> void:
		var side := Vector3(-sin(yaw), cos(yaw), 0.0) * SEED_L * 0.36
		person(S, at.x, at.y, yaw, SEED, p_reach(at.x, at.y, yaw, c - side + Vector3(0, 0, 0.05), c + side + Vector3(0, 0, 0.05), crouch, lean))
		if not PROBE:
			seed_tray(M.part(S, 1), c, fix_yaw(yaw), n)
	var arms := func(at: Vector2, yaw: float) -> Vector3: return rig_pt(at.x, at.y, yaw, Vector3(4.4, 0.0, 2.0))
	var take := func(u: float) -> void:   # it comes out of the cabinet's dark shelf slot
		if not PROBE:
			var q := M.part(S, 1, 0.7)
			pg(q, [Vector3(4.82, 9.606, 1.0), Vector3(5.18, 9.606, 1.0), Vector3(5.18, 9.606, 1.42), Vector3(4.82, 9.606, 1.42)], Color8(30, 16, 30), Vector3(0, 1, 0))
		hold.call(S_CAB, -PI * 0.5, Vector3(5.0, 9.52, 1.06).lerp(arms.call(S_CAB, -PI * 0.5), ss(0.2, 0.95, u)), 0, 1.4 * (1.0 - u), 0.0)
	var walk_tray := func(pts: Array, n: int) -> Dictionary:
		return {"walk": pts, "prop": "hold", "carry": func(x: float, y: float, yaw: float) -> void:
			seed_tray(M.part(S, 1), rig_pt(x, y, yaw, Vector3(4.4, 0.0, 2.0)), yaw, n)}
	var lay := func(u: float) -> void:
		hold.call(S_TAB, PI * 0.5, (arms.call(S_TAB, PI * 0.5) as Vector3).lerp(SEED_TAB, ss(0.0, 1.0, u)), 0, 1.2 * u, 0.0)
	var plugs := func(u: float) -> void:   # a plug between two fingers, pressed into the next hole
		var k := minf(u * 1.12, 0.999) * 10.0
		var i := int(k)
		var hole := SEED_TAB + Vector3(-0.09 + 0.045 * (i % 5), 0.02 if i >= 5 else -0.02, 0.2 + 0.28 * sin(PI * fposmod(k, 1.0)))
		person(S, S_TAB.x, S_TAB.y, PI * 0.5, SEED, p_reach(S_TAB.x, S_TAB.y, PI * 0.5, SEED_TAB + Vector3(0.1, 0.0, 0.08), hole, 0.0, 1.2))
	var pick := func(u: float) -> void:
		hold.call(S_TAB, PI * 0.5, SEED_TAB.lerp(arms.call(S_TAB, PI * 0.5), ss(0.0, 1.0, u)), 10, 1.2 * (1.0 - u), 0.0)
	var place := func(u: float) -> void:
		var k := ss(0.0, 0.7, u)
		if u < 1.0 / 1.3:
			hold.call(S_ROW, -PI * 0.5, (arms.call(S_ROW, -PI * 0.5) as Vector3).lerp(SEED_AT, k), 10, 1.5 * k, 0.45 * k)
		else:   # it lies on the shelf; the hands let go
			var c := SEED_AT.lerp(arms.call(S_ROW, -PI * 0.5), 0.8 * ss(1.0 / 1.3, 1.0, u))
			person(S, S_ROW.x, S_ROW.y, -PI * 0.5, SEED, p_reach(S_ROW.x, S_ROW.y, -PI * 0.5, c + Vector3(-0.1, 0, 0.1), c + Vector3(0.1, 0, 0.1), 0.45 * (1.0 - u), 1.5 * (1.0 - u)))
	route(S, SEED, [{"sec": d[0], "f": take}, walk_tray.call([S_CAB, S_TAB], 0), {"sec": d[2], "f": lay}, {"sec": d[3], "f": plugs},
		{"sec": d[4], "f": pick}, walk_tray.call([S_TAB, S_AISLE, S_ROW], 10), {"sec": d[6], "f": place}, {"walk": [S_ROW, S_AISLE, S_CAB]}], WPH * WS, WS)


## Front left: the tray washer (roller infeed, steel tunnel with strip flaps, hood and vent) with a rack of clean trays
## drying on edge, and three trolleys of seedlings waiting for a free bay.
static func _washer(S: Array) -> void:
	var pt := M.part(S, 1)
	var y0 := 11.45
	var y1 := 11.95
	for x in [6.35, 6.72]:   # infeed
		for y in [y0 + 0.06, y1 - 0.1]:
			bx(pt, x, x + 0.03, y, y + 0.03, 0.0, 0.72, SS_D)
	bx(pt, 6.3, 6.82, y0 + 0.05, y1 - 0.05, 0.72, 0.8, SS_D)
	for i in 5:
		bx(pt, 6.33 + 0.1 * i, 6.37 + 0.1 * i, y0 + 0.07, y1 - 0.07, 0.8, 0.86, STEEL_L)
	bx(pt, 6.82, 7.86, y0, y1, 0.12, 1.75, SS)
	bx(pt, 6.8, 7.88, y0 - 0.02, y1 + 0.02, 1.75, 1.85, SS_D)
	for x in [6.86, 7.76]:
		bx(pt, x, x + 0.06, y0 + 0.04, y0 + 0.1, 0.0, 0.12, HAZ_K)
		bx(pt, x, x + 0.06, y1 - 0.1, y1 - 0.04, 0.0, 0.12, HAZ_K)
	var f := y1 + 0.002
	pg(pt, [Vector3(6.94, f, 0.55), Vector3(7.36, f, 0.55), Vector3(7.36, f, 1.55), Vector3(6.94, f, 1.55)], Color8(120, 150, 160), Vector3(0, 1, 0))
	bx(pt, 7.3, 7.34, y1, y1 + 0.03, 0.9, 1.2, HAZ_K)
	pg(pt, [Vector3(7.5, f, 1.05), Vector3(7.76, f, 1.05), Vector3(7.76, f, 1.55), Vector3(7.5, f, 1.55)], CWHITE, Vector3(0, 1, 0))
	for i in 3:
		bx(pt, 7.53 + 0.08 * i, 7.58 + 0.08 * i, y1, y1 + 0.02, 1.36, 1.48, lc(Color8(100, 220, 110)) if i == 0 else Color8(60, 66, 66))
	pg(pt, [Vector3(7.882, y0 + 0.08, 0.8), Vector3(7.882, y1 - 0.08, 0.8), Vector3(7.882, y1 - 0.08, 1.45), Vector3(7.882, y0 + 0.08, 1.45)], Color8(20, 26, 28), Vector3(1, 0, 0))
	for k in 4:
		ln(pt, Vector3(7.884, y0 + 0.12 + 0.09 * k, 1.05), Vector3(7.884, y0 + 0.12 + 0.09 * k, 1.45), Color8(150, 190, 200), Vector3(1, 0, 0))
	cz(pt, 7.1, 11.7, 1.85, 2.7, 0.28, SS_D, 10)
	cz(pt, 7.1, 11.7, 2.7, 2.78, 0.38, SS, 10)
	bx(pt, 6.35, 6.6, y0 + 0.12, y1 - 0.12, 0.86, 0.94, Color8(66, 72, 76))   # a used tray waiting on the rollers
	# drying rack: clean trays on edge
	for x in [7.98, 8.86]:
		for y in [11.52, 11.86]:
			bx(pt, x, x + 0.03, y, y + 0.03, 0.0, 1.5, SS)
	for z in [0.4, 1.0]:
		bx(pt, 7.98, 8.89, 11.52, 11.89, z, z + 0.05, SS_D)
		for i in 9:
			bx(pt, 8.04 + 0.092 * i, 8.075 + 0.092 * i, 11.55, 11.86, z + 0.05, z + 0.42, Color8(66, 72, 76) if i % 3 != 1 else Color8(92, 100, 104))
	for i in 3:
		_seed_trolley(S, 6.55 + 0.72 * i, 12.62, i)


static func _seed_trolley(S: Array, x: float, y: float, n: int) -> void:
	var pt := M.part(S, 1)
	for d in [Vector2(-0.24, -0.11), Vector2(0.215, -0.11), Vector2(-0.24, 0.085), Vector2(0.215, 0.085)]:
		bx(pt, x + d.x, x + d.x + 0.025, y + d.y, y + d.y + 0.025, 0.12, 1.7, SS)
		cz(pt, x + d.x + 0.012, y + d.y + 0.012, 0.0, 0.12, 0.07, HAZ_K, 6)
	for k in 3:
		var z := 0.3 + 0.55 * k
		bx(pt, x - 0.24, x + 0.24, y - 0.11, y + 0.11, z, z + 0.08, Color8(66, 72, 76))
		if BSTAGE < 4 or (n == 2 and k == 2):
			continue
		for i in 6:
			var c: Color = [LEAF_L, KINDS[3][1], KINDS[0][1]][(k + n) % 3]
			cz(pt, x - 0.19 + 0.076 * i, y + 0.045, z + 0.08, z + 0.26 + 0.05 * _h(i + 7.0 * k + 3.0 * n), 0.09, _wilt(c, LSTATE == "input"), 6, 0.13)
			cz(pt, x - 0.19 + 0.076 * i, y - 0.045, z + 0.08, z + 0.24, 0.09, _wilt(c.darkened(0.25), LSTATE == "input"), 6, 0.12)
	rod(pt, Vector3(x + 0.26, y - 0.1, 1.35), Vector3(x + 0.26, y + 0.1, 1.35), 0.04, HIVIS)


# ------------------------------------------------------------------ harvester
const H_AT := Vector2(6.88, 4.56)
const TROL := Vector3(6.73, 4.71, 0.7)         # crate on the trolley, clear of the rack so it stands against plain floor
const HOIST := Vector3(5.85, 4.86, 0.8)
const H_HOIST := Vector2(6.03, 4.86)
const FEED1 := Vector2(6.06, 4.62)
const H_ROUND := 1.5


static func harvest_steps() -> Array:   # lengths in seconds: cut, lift, walk, load, empty, walk, set
	return [H_ROUND * 6.0, 0.6, route_m(h_path()) / WALK_MS, 0.9, 0.9, route_m(h_path()) / WALK_MS]


static func h_path() -> Array:
	return [H_AT, Vector2(6.5, 4.6), H_HOIST]


## Crate, tray, hoist and feeder at this moment of the harvester's loop.
static func harvest_now() -> Dictionary:
	if not posted(2):
		return {"cut": 0, "slide": 0.0, "heads": 0, "crate": BSTAGE >= 4, "on_hoist": false, "up": 0.0, "feed": 0.0}
	var t := fposmod(WPH, 1.0) * WS
	var d := harvest_steps()
	var cut := 0
	var heads := 0
	for i in 6:
		cut += 1 if t >= H_ROUND * (i + 0.36) else 0
		heads += 1 if t >= H_ROUND * (i + 0.84) else 0
	var lift: float = d[0]
	var load: float = lift + d[1] + d[2]
	var empty: float = load + d[3]
	var back: float = empty + d[4]
	var set_: float = back + d[5]
	var ride := ss(empty + 0.2, empty + 2.4, t)
	return {"cut": cut, "slide": ss(H_ROUND * 2.5, H_ROUND * 3.1, t) + ss(H_ROUND * 5.6, H_ROUND * 6.6, t) if t < 17.99 else 0.0, "heads": heads,
		"crate": t < lift, "on_hoist": t >= empty and ride < 1.0, "up": ride - ss(empty + 2.6, 17.8, t),
		"feed": 0.75 * (1.0 - ss(0.1, 0.8, t - back)) if t > empty + 0.35 else 0.0, "set": set_}


## Harvester: cuts six heads, one after the other, into the crate on the trolley; carries it to the food hoist, which
## takes it up; brings an empty one back. 18 s.
static func _harvester(S: Array) -> void:
	var d := harvest_steps()
	var y0: float = ROWS[HARV_ROW][2] + 0.13
	var cutting := func(u: float) -> void:
		var v := minf(u * 6.0, 5.999)
		var i := int(v)
		v -= i
		var plant := Vector3(HARV_X + 0.1 * (i % 3), y0, TIERS[0] + 0.12)
		var box := Vector3(TROL.x + 0.047 * (i % 3 - 1), TROL.y - 0.03 + 0.06 * (i / 3), TROL.z + 0.4)
		var k := ss(0.46, 0.76, v) - ss(0.86, 1.0, v)
		var h := plant.lerp(box, k) + Vector3(0, 0, 0.28 * (ss(0.36, 0.52, v) - ss(0.66, 0.84, v)))
		var yaw := lerpf(-PI * 0.25, PI * 0.75, ss(0.3, 0.7, k))
		var cutp := plant + Vector3(0.0, 0.05, -0.05 + 0.03 * sin(v * TAU * 4.0))
		var r := cutp.lerp(rig_pt(H_AT.x, H_AT.y, yaw, Vector3(3.0, 1.8, 2.2)), ss(0.4, 0.6, v) - ss(0.86, 1.0, v))
		person(S, H_AT.x, H_AT.y, yaw, HARV, p_reach(H_AT.x, H_AT.y, yaw, h, r, 0.0, 1.0, "shears"))
		if v >= 0.36 and v < 0.84 and not PROBE:
			head_at(M.part(S, 2), h)
	var up_ := Vector3(TROL.x, TROL.y, TROL.z)
	var plate := Vector3(HOIST.x, HOIST.y, HOIST.z)
	var slot := Vector3(FEED1.x, FEED1.y, 0.8)
	route(S, HARV, [{"sec": d[0], "f": cutting},
		{"sec": d[1], "f": func(u: float) -> void: hand_over(S, H_AT.x, H_AT.y, PI * 0.75, HARV, up_, 1.0 - ss(0.2, 1.0, u), 6)},
		walk_crate(S, h_path(), 6),
		{"sec": d[3], "f": func(u: float) -> void: hand_over(S, H_HOIST.x, H_HOIST.y, PI, HARV, plate, ss(0.0, 0.8, u), 6)},
		{"sec": d[4], "f": func(u: float) -> void: hand_over(S, H_HOIST.x, H_HOIST.y, -PI * 0.5, HARV, slot, 1.0 - ss(0.4, 1.0, u), 0)},
		walk_crate(S, [H_HOIST, h_path()[1], H_AT], 0),
		{"w": 1.0, "f": func(u: float) -> void: hand_over(S, H_AT.x, H_AT.y, PI * 0.75, HARV, up_, u, 0)}], WPH * WS, WS)


static func _state(S: Array) -> void:
	if LSTATE == "nocrew":
		empty_posts(S, POSTS)
	if LSTATE == "damaged":
		scorch(S, 8.4, 12.9, 4.0)
		puddle(S, 9.0, 13.1, 1.8, 0.8, Color(0.55, 0.5, 0.15, 0.7))
		spray(S, 10.4, 12.4, 3.0, DOSE, -0.6, 0.9)
		smoke(S, 7.6, 12.4, 2.2)
		flames(S, 7.4, 12.7, 0.2, 1.3)
		flames(S, 17.6, 12.9, 1.0, 0.7)
		var pt := M.part(S, 1)
		for i in 3:
			beam(pt, Vector3(6.9 + 0.5 * i, 12.5, 2.1 - 0.5 * i), Vector3(8.8 + 0.5 * i, 13.3, 0.15), 1.2, 0.14, TRAY)
		for i in 16:
			bx(pt, 7.2 + 0.23 * i, 7.3 + 0.23 * i, 13.0 + 0.12 * (i % 4), 13.12 + 0.12 * (i % 4), 0.0, 0.2, LEAF if i % 2 == 0 else Color8(110, 100, 60))


static func _labels_life() -> void:
	if BSTAGE < 4:
		return
	mark(1, 8.0, 1.05, 5.2, "HALF-GROWN ROW")
	mark(2, 8.0, 2.65, 5.2, "YOUNG ROW")
	mark(3, 8.0, 4.25, 5.2, "HARVEST-READY ROW")
	mark(4, 13.5, 7.8, 5.2, "TOMATO ROW ON STRINGS")
	mark(5, 14.0, 10.1, 5.2, "NEW PLUG ROW")
	mark(6, 11.2, 13.1, 0.4, "SCISSOR LIFT AT THE FRONT ROW")
	mark(7, 18.0, 9.4, 4.6, "NUTRIENT STATION + CLEAN WATER TANK")
	mark(8, 18.0, 2.4, 4.0, "AIR HANDLER - COOLS, DRIES, RECOVERS WATER")
	mark(9, 5.0, 9.3, 3.0, "GERMINATION CABINET")
	mark(10, 5.6, 13.1, 0.3, "WASH SINK + PACKING TABLE, ROLLER LINE TO THE STORE HATCH")
	mark(11, 5.8, 7.55, 2.9, "FOOD CRATE STACK = THE FOOD STOCK GAUGE")
	mark(12, 5.85, 4.86, 5.4, "FOOD HOIST - FULL CRATES GO UP")
	mark(13, 7.6, 11.7, 3.2, "TRAY WASHER, DRYING RACK, TROLLEYS OF SEEDLINGS")
