extends "res://tools/art/g13_life_sheets.gd"
## Sheets of the residential floor: as g13_life_sheets.gd (--module=residential), with the states a home has.
## --still=<state>:<stage>,.. writes 1x pictures only; with --empty without the example residents, as the game exports the floor.

const Parts = preload("res://tools/art/g13_life_residential_parts.gd")

const Home = preload("res://tools/art/g13_life_residential.gd")
const Clinic = preload("res://tools/art/g13_life_clinic.gd")


## Without power the torches light soft spots: laid on after the dark, once a picture.
func _render(state: String, stage: int, ph: float, wph := -1.0) -> Image:
	Home.TORCHES.clear()
	var img := super(state, stage, ph, wph)
	var spots := {}                                 # the scene is built more than once for a picture
	for t in Home.TORCHES:
		spots[t] = true
	for t in spots:
		Clinic._torch_light(img, K.iso(t.x, t.y), t.z)
	Home.TORCHES.clear()
	return img


func _states(dir: String) -> void:
	var crop: Rect2i = K.CROP
	var list := [["work", 4, "DAY - EVERY SHIFT AT HOME DOES SOMETHING, SLEEPERS BEHIND CURTAINS"], ["idle", 4, "NIGHT - PANELS SHOW THE MOON, READING LAMPS, AMBER WAY LIGHTS TO THE LIFT"],
		["power", 4, "NO POWER - DARK, FANS STILL, RED LAMPS, RESIDENTS OUT WITH TORCHES, BOLT ON THE BOARD"], ["damaged", 4, "DAMAGED - CABIN FIRE, BURST WASHHOUSE MAIN, DUCT DOWN, EVACUATION, RED AISLE LIGHTS"],
		["build", 1, "BUILDING 1 - EVERY CABIN AND RACK SET OUT"], ["build", 2, "BUILDING 2 - WALL FRAMES, RACK FEET, PLINTHS"],
		["build", 3, "BUILDING 3 - WALLS, BUNKS AND MACHINES IN, NO BEDDING, NO AIR, NO WATER"]]
	var wd := crop.size.x / 2
	var h := crop.size.y / 2
	var out := _page(wd * 2 + 32, 58 + 4 * (h + 24) + 8)
	_title(out, "G13 LIFE - " + String(spec.name), "STATES AND CONSTRUCTION STAGES - HALF SIZE")
	for i in list.size():
		var st: Array = list[i]
		var im := _render(st[0], st[1], 0.3).get_region(crop)
		im.resize(wd, h, Image.INTERPOLATE_LANCZOS)
		var px := 12 + (i % 2) * (wd + 8)
		var py := 58 + (i / 2) * (h + 24)
		L.text(out, String(st[2]), px, py, AMBER, 2)
		_paste(out, im, px, py + 16)
	out.save_png(dir.path_join("states.png"))
	print("LIFE sheet states %s" % str(out.get_size()))


func _floor(dir: String) -> void:
	var still := ""
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--still="):
			still = String(a).substr(8)
	if still == "":
		super(dir)
		return
	Parts.RESIDENTS = not OS.get_cmdline_user_args().has("--empty")
	for one in still.split(","):
		var p := one.split(":")
		var im := _render(p[0], int(p[1]), 0.3).get_region(K.CROP)
		im.save_png(dir.path_join("still_%s_%s%s.png" % [p[0], p[1], "" if Parts.RESIDENTS else "_empty"]))
