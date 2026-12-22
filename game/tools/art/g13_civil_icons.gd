extends SceneTree
## G13 slice 3: command-card icons of the civil floors, the clinic and the two new goods. Same pixel kit, helpers and method
## as the G11 bunker icons (tools/art/g11_bunker.gd): a small iso prop per icon; ArtCatalog fits it into the 32 px box.
## Run: godot --headless --path . -s tools/art/g13_civil_icons.gd [-- --sheet=ABS.png]

const P = preload("res://tools/art/pix.gd")
const B = preload("res://tools/art/g11_bunker.gd")
const OUT := "res://assets/art/g13_civil_icons/"
const IDS := ["civ_residential", "civ_life_support", "civ_water_plant", "civ_medicine_lab", "civ_hydroponics",
	"civ_commons", "civ_clinic", "civ_water", "civ_medicine"]

const WHITE := Color8(212, 214, 206)
const WATER := Color8(70, 140, 196)
const WATER_L := Color8(150, 204, 232)
const LEAF := Color8(96, 158, 66)
const LEAF_L := Color8(146, 196, 88)
const GROW := Color8(214, 110, 196)
const CROSS := Color8(196, 52, 44)
const HEAT := Color8(232, 128, 44)
const BLANKET := Color8(72, 112, 150)


## A flat cross on the face that looks down-right (the y = const face), centred at (x, y, z).
static func _cross(d: Dictionary, x: float, y: float, z: float, r: float, col: Color) -> void:
	for i in range(-2, 3):
		var k := float(i) * 0.04
		B._line3(d.cv, d.o, Vector3(x - r, y, z + float(i)), Vector3(x + r, y, z + float(i)), col)
		B._line3(d.cv, d.o, Vector3(x + k, y, z - r * 30.0), Vector3(x + k, y, z + r * 30.0), col)


static func _prop(id: String) -> Dictionary:
	var s := 401 + IDS.find(id) * 7
	var d: Dictionary = B._canvas(1.6, 1.2, 52.0)
	var o: Vector2 = d.o
	match id:
		"civ_residential":   # a cabin of the quarters: door and two lit windows
			B._bx(d.cv, o, 0.0, 0.1, 0.0, 1.5, 0.9, 30.0, B.KHAKI, P.mul(B.KHAKI, 1.15), 0.06, s)
			B._bx(d.cv, o, -0.05, 0.05, 30.0, 1.6, 1.0, 5.0, B.RUST, P.mul(B.RUST, 1.25), 0.04, s)
			B._bx(d.cv, o, 0.12, 1.0, 0.0, 0.34, 0.04, 22.0, B.STEEL_D, B.STEEL_D, 0.0, s)
			for x in [0.62, 1.08]:
				B._bx(d.cv, o, x, 1.0, 12.0, 0.3, 0.04, 12.0, B.LAMP, B.LAMP, 0.0, s)
		"civ_life_support":   # air handler: a round fan, a duct up and a glowing heater coil
			B._bx(d.cv, o, 0.0, 0.1, 0.0, 1.5, 0.9, 30.0, B.STEEL, B.STEEL_L, 0.05, s)
			B._cyl(d.cv, o, 0.3, 0.4, 30.0, 0.22, 20.0, B.STEEL_L)
			var c: Vector2 = B._pt(o, 0.55, 1.0, 16.0)
			for yy in range(-13, 14):
				for xx in range(-13, 14):
					var r := Vector2(xx, yy + xx * 0.5).length()
					if r <= 12.0:
						var blade := int(floor((atan2(yy + xx * 0.5, xx) + PI) / (PI / 4.0))) % 2 == 0
						d.cv.px(int(c.x) + xx, int(c.y) + yy, B.STEEL_D if r > 10.0 or r < 2.5 else (WHITE if blade else B.STEEL_D))
			for k in 3:
				B._bx(d.cv, o, 1.05, 1.0, 6.0 + k * 7.0, 0.36, 0.04, 3.0, HEAT, HEAT, 0.0, s)
		"civ_water_plant":   # two treatment tanks and the pipe between them
			B._cyl(d.cv, o, 0.35, 0.45, 0.0, 0.34, 40.0, WATER)
			B._cyl(d.cv, o, 1.2, 0.55, 0.0, 0.3, 28.0, B.STEEL_L)
			B._bx(d.cv, o, 0.5, 0.85, 12.0, 0.8, 0.14, 6.0, B.STEEL_D, B.STEEL, 0.02, s)
			B._bx(d.cv, o, 0.82, 0.83, 18.0, 0.14, 0.18, 5.0, B.RED, B.RED, 0.0, s)
		"civ_medicine_lab":   # lab bench with a fermenter, flasks and a screen
			B._bx(d.cv, o, 0.0, 0.2, 0.0, 1.6, 0.8, 18.0, WHITE, P.mul(WHITE, 1.08), 0.03, s)
			B._cyl(d.cv, o, 0.35, 0.5, 18.0, 0.2, 24.0, B.STEEL_L)
			B._cyl(d.cv, o, 0.85, 0.65, 18.0, 0.1, 11.0, B.SCREEN)
			B._cyl(d.cv, o, 1.12, 0.65, 18.0, 0.08, 9.0, HEAT)
			B._bx(d.cv, o, 1.0, 0.25, 18.0, 0.55, 0.08, 18.0, B.STEEL_D, B.STEEL, 0.0, s)
			B._bx(d.cv, o, 1.06, 0.33, 22.0, 0.43, 0.02, 11.0, B.SCREEN, B.SCREEN, 0.0, s)
		"civ_hydroponics":   # a growing rack: two trays of plants under pink grow lamps
			for x in [0.0, 1.46]:
				B._bx(d.cv, o, x, 0.75, 0.0, 0.1, 0.1, 48.0, B.STEEL_D, B.STEEL, 0.0, s)
			for level in 2:
				var z := 6.0 + level * 22.0
				B._bx(d.cv, o, 0.0, 0.15, z, 1.55, 0.7, 6.0, WHITE, B.STEEL_D, 0.02, s)
				for i in 5:
					B._cyl(d.cv, o, 0.18 + i * 0.3, 0.5, z + 6.0, 0.13, 7.0 + float((i + level) % 2) * 3.0, LEAF if i % 2 == 0 else LEAF_L)
				B._bx(d.cv, o, 0.05, 0.8, z + 17.0, 1.45, 0.08, 3.0, GROW, GROW, 0.0, s)
		"civ_commons":   # a round canteen table with two stools and mugs
			B._cyl(d.cv, o, 0.8, 0.6, 0.0, 0.1, 18.0, B.STEEL_D)
			B._cyl(d.cv, o, 0.8, 0.6, 18.0, 0.55, 6.0, B.WOOD)
			B._cyl(d.cv, o, 0.6, 0.55, 24.0, 0.09, 8.0, WHITE)
			B._cyl(d.cv, o, 1.02, 0.7, 24.0, 0.09, 8.0, B.RED)
			B._cyl(d.cv, o, 0.05, 0.75, 0.0, 0.2, 13.0, B.OLIVE)
			B._cyl(d.cv, o, 1.6, 0.45, 0.0, 0.2, 13.0, B.OLIVE)
		"civ_clinic":   # a clinic bed with a cross board at its head
			B._bx(d.cv, o, 0.0, 0.2, 0.0, 0.14, 0.8, 40.0, WHITE, WHITE, 0.02, s)
			B._bx(d.cv, o, 0.14, 0.25, 8.0, 1.5, 0.7, 6.0, B.STEEL, B.STEEL_L, 0.02, s)
			B._bx(d.cv, o, 0.2, 0.28, 14.0, 1.4, 0.64, 7.0, WHITE, P.mul(WHITE, 1.1), 0.02, s)
			B._bx(d.cv, o, 0.7, 0.28, 21.0, 0.9, 0.66, 2.0, BLANKET, P.mul(BLANKET, 1.2), 0.02, s)
			B._bx(d.cv, o, 0.24, 0.36, 21.0, 0.28, 0.48, 5.0, WHITE, WHITE, 0.0, s)
			for x in [0.2, 1.54]:
				B._bx(d.cv, o, x, 0.85, 0.0, 0.08, 0.08, 9.0, B.STEEL_D, B.STEEL_D, 0.0, s)
			B._bx(d.cv, o, 0.14, 0.35, 28.0, 0.03, 0.5, 12.0, CROSS, CROSS, 0.0, s)
		"civ_water":   # a drop of water
			var c: Vector2 = B._pt(o, 0.8, 0.6, 16.0)
			for yy in range(-28, 15):
				for xx in range(-14, 15):
					var half: float = sqrt(maxf(0.0, 196.0 - yy * yy)) if yy >= -6 else 12.6 * (yy + 28.0) / 22.0
					if absf(xx) <= half:
						var lit := Vector2(xx + 5, yy - 1).length() < 4.5
						d.cv.px(int(c.x) + xx, int(c.y) + yy, WATER_L if lit else (WATER if xx < 5 else P.mul(WATER, 0.76)))
		"civ_medicine":   # a white medicine case with a red cross
			B._bx(d.cv, o, 0.15, 0.25, 0.0, 1.3, 0.65, 28.0, WHITE, P.mul(WHITE, 1.1), 0.02, s)
			B._bx(d.cv, o, 0.6, 0.5, 28.0, 0.4, 0.12, 6.0, B.STEEL_D, B.STEEL, 0.0, s)
			_cross(d, 0.8, 0.91, 14.0, 0.28, CROSS)
	return B._done(d)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var man := {"version": 1, "group": "g13_civil_icons", "icons": {}}
	for id in IDS:
		var img: Image = _prop(id).img
		img = img.get_region(img.get_used_rect())
		img.save_png(ProjectSettings.globalize_path(OUT + id + ".png"))
		man.icons[id] = id + ".png"
	var f := FileAccess.open(OUT + "manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(man, "  "))
	f.close()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sheet="):
			_sheet(a.substr(8))
	print("G13_CIVIL_ICONS files=%d" % IDS.size())
	quit()


## Each icon as the game shows it: real size on the card's dark ground, and six times that.
func _sheet(path: String) -> void:
	var cat = load("res://presentation/art/art_catalog.gd")
	var sheet := Image.create(IDS.size() * 200, 240, false, Image.FORMAT_RGBA8)
	sheet.fill(Color8(26, 30, 32))
	for i in IDS.size():
		var icon: Image = cat.icon(IDS[i]).get_image()
		icon.convert(Image.FORMAT_RGBA8)
		sheet.blend_rect(icon, Rect2i(0, 0, 32, 32), Vector2i(i * 200 + 84, 8))
		var big: Image = icon.duplicate()
		big.resize(192, 192, Image.INTERPOLATE_NEAREST)
		sheet.blend_rect(big, Rect2i(0, 0, 192, 192), Vector2i(i * 200 + 4, 44))
	sheet.save_png(path)
