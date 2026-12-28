extends SceneTree
## G13 slice 6: command-card icons of the lab, the geology lab, the refinery, a find, refined quartz and an opened cask. Same pixel kit and method as
## tools/art/g13_civil_icons.gd. ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING.
## Run: godot --headless --path . -s tools/art/g13_s6_icons.gd [-- --sheet=ABS.png]

const P = preload("res://tools/art/pix.gd")
const B = preload("res://tools/art/g11_bunker.gd")
const OUT := "res://assets/art/g13_s6_icons/"
const IDS := ["us_lab", "us_geolab", "us_refinery", "us_find", "s6_quartz", "s6_exotics"]

const WHITE := Color8(212, 214, 206)
const QUARTZ := Color8(196, 214, 224)
const QUARTZ_L := Color8(236, 244, 248)
const LIQUID := Color8(88, 170, 190)
const AMBER := Color8(232, 170, 60)


## A pointed crystal standing on (x, y, z).
static func _crystal(d: Dictionary, x: float, y: float, z: float, r: float, h: float, col: Color) -> void:
	B._cyl(d.cv, d.o, x, y, z, r, h * 0.6, col)
	var n := maxi(5, int(h * 0.45))
	for i in n:
		B._cyl(d.cv, d.o, x, y, z + h * 0.6 + i * 2.0, r * (1.0 - (i + 1) / (n + 1.0)), 2.0, col.lerp(QUARTZ_L, float(i) / n))


static func _prop(id: String) -> Dictionary:
	var s := 607 + IDS.find(id) * 7
	var d: Dictionary = B._canvas(1.6, 1.2, 52.0)
	var o: Vector2 = d.o
	match id:
		"us_lab":   # a bench with a round-bottomed flask, a tall glass and a screen
			B._bx(d.cv, o, 0.0, 0.2, 0.0, 1.6, 0.8, 14.0, WHITE, P.mul(WHITE, 1.08), 0.03, s)
			B._cyl(d.cv, o, 0.4, 0.55, 14.0, 0.3, 14.0, LIQUID)
			B._cyl(d.cv, o, 0.4, 0.55, 28.0, 0.12, 16.0, WHITE)
			B._bx(d.cv, o, 0.95, 0.3, 14.0, 0.62, 0.1, 28.0, B.STEEL_D, B.STEEL, 0.0, s)
			B._bx(d.cv, o, 1.0, 0.4, 19.0, 0.52, 0.02, 19.0, B.SCREEN, B.SCREEN, 0.0, s)
		"us_geolab":   # the bench with a rock sample under a scope
			B._bx(d.cv, o, 0.0, 0.2, 0.0, 1.6, 0.8, 14.0, WHITE, P.mul(WHITE, 1.08), 0.03, s)
			B._bx(d.cv, o, 0.2, 0.35, 14.0, 0.55, 0.45, 14.0, B.ROCK, B.ROCK_L, 0.12, s)
			_crystal(d, 0.5, 0.55, 27.0, 0.1, 6.0, QUARTZ)
			B._bx(d.cv, o, 1.05, 0.5, 14.0, 0.4, 0.3, 5.0, B.STEEL_D, B.STEEL, 0.0, s)
			B._bx(d.cv, o, 1.32, 0.55, 19.0, 0.12, 0.2, 26.0, B.STEEL, B.STEEL_L, 0.0, s)
			B._bx(d.cv, o, 0.95, 0.55, 38.0, 0.45, 0.2, 7.0, B.STEEL, B.STEEL_L, 0.0, s)
			B._cyl(d.cv, o, 1.0, 0.65, 27.0, 0.09, 11.0, B.STEEL_D)
		"us_refinery":   # a furnace drum with a glowing door and a stack
			B._cyl(d.cv, o, 0.55, 0.55, 0.0, 0.5, 34.0, B.STEEL)
			B._cyl(d.cv, o, 0.55, 0.55, 34.0, 0.18, 18.0, B.STEEL_D)
			B._bx(d.cv, o, 0.35, 1.04, 6.0, 0.42, 0.04, 14.0, AMBER, AMBER, 0.0, s)
			B._bx(d.cv, o, 1.12, 0.4, 0.0, 0.45, 0.5, 18.0, B.RUST, P.mul(B.RUST, 1.25), 0.05, s)
			_crystal(d, 1.34, 0.65, 17.0, 0.1, 5.0, QUARTZ)
		"us_find":   # a rock face split open, light in the crack
			B._bx(d.cv, o, 0.0, 0.15, 0.0, 0.66, 0.85, 40.0, B.ROCK, B.ROCK_L, 0.14, s)
			B._bx(d.cv, o, 0.9, 0.15, 0.0, 0.66, 0.85, 32.0, B.ROCK, B.ROCK_L, 0.14, s + 3)
			B._bx(d.cv, o, 0.66, 0.5, 0.0, 0.24, 0.1, 30.0, AMBER, AMBER, 0.0, s)
			_crystal(d, 0.78, 0.85, 0.0, 0.12, 16.0, QUARTZ)
		"s6_quartz":
			_crystal(d, 0.5, 0.45, 0.0, 0.2, 24.0, P.mul(QUARTZ, 0.85))
			_crystal(d, 1.05, 0.5, 0.0, 0.16, 14.0, P.mul(QUARTZ, 0.9))
			_crystal(d, 0.78, 0.8, 0.0, 0.22, 20.0, QUARTZ)
		"s6_exotics":   # a heavy sealed cask with two bands
			B._cyl(d.cv, o, 0.8, 0.6, 0.0, 0.42, 44.0, B.STEEL)
			B._cyl(d.cv, o, 0.8, 0.6, 9.0, 0.44, 3.0, AMBER)
			B._cyl(d.cv, o, 0.8, 0.6, 31.0, 0.44, 3.0, AMBER)
			B._cyl(d.cv, o, 0.8, 0.6, 44.0, 0.24, 6.0, B.STEEL_L)
	return B._done(d)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var man := {"version": 1, "group": "g13_s6_icons", "icons": {}}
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
	print("G13_S6_ICONS files=%d" % IDS.size())
	quit()


## Each icon as the game shows it: real size on the card's dark ground, and six times that.
func _sheet(path: String) -> void:
	var cat = load("res://presentation/art/art_catalog.gd")
	cat.merge_group("g13_s6_icons")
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
