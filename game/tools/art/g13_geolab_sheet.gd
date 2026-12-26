extends SceneTree
## Pictures of the Geology + materials lab (g13_floor_geolab.gd).
##   godot --headless --path . -s tools/art/g13_geolab_sheet.gd -- --out=<abs dir> --mode=still|sheet|states|loop [--ph=0.3] [--from=0 --to=107]
const G := preload("res://tools/art/g13_floor_geolab.gd")
const VIEW := Rect2i(270, 150, 640, 400)      # the lab with its corridor
const N := 108                                 # loop frames: 18 s at 6 frames a second


func _init() -> void:
	var o := {"out": "", "mode": "still", "ph": "0.3", "from": "0", "to": "107"}
	for a in OS.get_cmdline_user_args():
		var kv := String(a).trim_prefix("--").split("=")
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(o.out)
	G._load_art()
	call("_" + String(o.mode), o)
	quit()


func _still(o: Dictionary) -> void:
	for p in String(o.ph).split(","):
		(G.shoot(G.scene(), "work", 4, float(p)).img as Image).save_png("%s/geolab_%03d.png" % [o.out, int(float(p) * 100)])


func _loop(o: Dictionary) -> void:
	for k in range(int(o.from), int(o.to) + 1):
		(G.shoot(G.scene(), "work", 4, float(k) / N, VIEW).img as Image).save_png("%s/loop_%03d.png" % [o.out, k])


func _states(o: Dictionary) -> void:
	var rows := [["DUG - BARE ROCK - MUCK BEING LOADED", "build", 1, false], ["FITTING OUT 1 - WALLS + PADS + PLINTHS", "build", 2, false], ["FITTING OUT 2 - MACHINES SET BUT NOT CONNECTED", "build", 3, false],
		["WORKING", "work", 4, false], ["NO POWER - DARK + RED EMERGENCY LAMPS + DOORS SHUT", "power", 4, false], ["DAMAGED - FIRE + BURST WATER LINE + TUNNEL DOOR SHUT", "damaged", 4, false], ["DESTROYED - ROOF DOWN - NOTHING RUNS", "damaged", 4, true]]
	var wd := VIEW.size.x
	var out := G.page(wd * 2 + 42, 4 * (VIEW.size.y + 30) + 66, "GEOLOGY + MATERIALS LAB - STATES", "GAME SIZE - SAME SIGNS AND LIGHT AS THE OTHER FULL FLOORS")
	for i in rows.size():
		G.WRECK = rows[i][3]
		var im: Image = G.shoot(G.scene(), rows[i][1], rows[i][2], 0.27, VIEW).img
		G.WRECK = false
		var x := 14 + (i % 2) * (wd + 14)
		var y := 62 + (i / 2) * (VIEW.size.y + 30)
		G.SH.text(out, rows[i][0], x, y, G.AMBER, 2)
		G.put(out, im, x, y + 18)
		print("GEOLAB state ", rows[i][0])
	out.save_png("%s/geolab_states.png" % o.out)


func _crop(im: Image, x: float, y: float, z: float, wd := 420, h := 260) -> Image:
	var c := G.iso(G.X(x), G.Y(y), z * 9.8)
	return G.zoomed(im.get_region(Rect2i(clampi(int(c.x) - wd / 2, 0, im.get_width() - wd), clampi(int(c.y) - h / 2, 0, im.get_height() - h), wd, h)), 2)


func _sheet(o: Dictionary) -> void:
	var sc := G.scene()
	var fr := {}
	for p in [0.04, 0.16, 0.3, 0.36, 0.5, 0.6, 0.84]:
		fr[p] = G.shoot(sc, "work", 4, p)
		print("GEOLAB frame ", p)
	var main: Image = (fr[0.3].img as Image)
	main.save_png("%s/geolab.png" % o.out)
	var top := main.get_region(Rect2i(60, 60, 1500, 800))
	for lb in fr[0.3].labels:
		var s := G.iso(lb.at[0], lb.at[1], lb.at[2] * 9.8) - Vector2(60, 60)
		G.badge(top, lb.n, Vector2i(s))
	var W2 := 1724
	var out := G.page(W2, 4300, "GEOLOGY + MATERIALS LAB - THE FIRST ADD-ON LAB", "BAY 40 X 20 M EAST OF THE MAIN LAB HALL - 4 M TILE - PERSON 18 PX - DASHED: THREE FREE BAYS FOR LATER LABS")
	G.put(out, top, 112, 60)
	var y := 872
	for i in fr[0.3].labels.size():
		var lb: Dictionary = fr[0.3].labels[i]
		G.SH.text(out, "%d  %s" % [lb.n, lb.text], 20 + (i % 2) * 850, y + (i / 2) * 18, G.SH.TEXT, 2)
	y += 104
	G.SH.text(out, "CLOSE-UPS - DOUBLE SIZE", 14, y, G.AMBER, 2)
	y += 20
	var ups := [[0.16, 4.5, 6.5, 2.2, "THE STACKER FETCHES A CORE TRAY"], [0.5, 9.5, 10.5, 1.2, "THE TRAY UNDER THE SCAN ARCH"], [0.04, 12.0, 3.0, 1.6, "CORE SAW + LAPPING PLATE + POLISHING BENCH"], [0.36, 22.6, 3.4, 1.8, "THE ARM LIFTS A GLOWING CRUCIBLE TO THE COOLING TABLE"],
		[0.6, 25.8, 13.6, 2.4, "THE NEAR BLOCK HAS SPLIT UNDER THE PRESS"], [0.04, 35.6, 13.4, 1.4, "SEALED BOX AT THE SUITE DOCK - GLOVE BOXES - VAULT"], [0.3, 34.4, 3.0, 2.6, "BAG FILTER + SCRUBBER + DOUBLE FILTER + FAN"], [0.3, 5.8, 16.6, 1.0, "THIN SECTIONS IN POLARISED LIGHT"]]
	for i in ups.size():
		var u: Array = ups[i]
		var x := 14 + (i % 2) * 854
		G.SH.text(out, u[4], x, y, G.SH.TEXT, 2)
		G.put(out, _crop(fr[u[0]].img, u[1], u[2], u[3]), x, y + 16)
		if i % 2 == 1:
			y += 546
	out.get_region(Rect2i(0, 0, W2, y)).save_png("%s/geolab_sheet.png" % o.out)
