extends SceneTree
## Sheets of the finds and the cave life. godot --headless --path . -s tools/art/g13_finds_sheet.gd -- --out=<dir> --mode=chambers|others|life|still [--kind=ore]
const F := preload("res://tools/art/g13_finds.gd")
const CL := preload("res://tools/art/g13_cave_life.gd")
const P := preload("res://tools/art/pix.gd")


func _init() -> void:
	var o := {"out": "", "mode": "chambers", "kind": "ore", "from": "0", "to": "35"}
	for a in OS.get_cmdline_user_args():
		var kv := String(a).trim_prefix("--").split("=")
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(o.out)
	F._load_art()
	call("_" + String(o.mode), o)
	quit()


func _still(o: Dictionary) -> void:
	for k in String(o.kind).split(","):
		(F.shoot(F.chamber(k), "work", 4, 0.3).img as Image).save_png("%s/ch_%s.png" % [o.out, k])


func _chambers(o: Dictionary) -> void:
	var out := F.page(1830, 1400, "WHAT LIES IN THE ROCK - NINE FINDS AS OPENED CHAMBERS", "GAME SIZE - 4 M TILE - PERSON 18 PX - THE GAME SHOWS THE LOOK AND NEVER THE ORIGIN")
	for i in F.KINDS.size():
		var k: String = F.KINDS[i]
		var im: Image = F.shoot(F.chamber(k), "work", 4, 0.3).img
		var x := 14 + (i % 3) * 606
		var y := 66 + (i / 3) * 424
		if k == "cavern":
			im = im.get_region(Rect2i(70, 60, 600, 400))
		F.SH.text(out, "%d  %s" % [i + 1, F.TITLE[k]], x, y, F.AMBER, 2)
		F.put(out, im, x, y + 16)
		print("FIND ", k)
	out.get_region(Rect2i(0, 0, 1830, 1345)).save_png("%s/finds_chambers.png" % o.out)


func _others(o: Dictionary) -> void:
	var out := F.page(1830, 2300, "HOW A FIND SHOWS BEFORE IT IS OPENED", "ON THE FLOOR MAP + IN THE FACE OF A DIG + ON THE SURFACE - GAME SIZE")
	var r: Dictionary = F.shoot(F.map_scene())
	F.SH.text(out, "FLOOR MAP - SURVEY MARKS ON THE ROCK ROUND THE HALL", 14, 62, F.AMBER, 2)
	F.put(out, (r.img as Image).get_region(Rect2i(0, 60, 1800, 720)), 14, 78)
	var y := 806
	F.SH.text(out, "THE THREE STAGES OF ONE MARK - DOUBLE SIZE: UNKNOWN - TENTATIVE - SUPPORTED. THEN EVERY MARK AT THE LAST STAGE.", 14, y, F.AMBER, 2)
	y += 18
	for i in 11:
		var im := _mark("ore" if i < 3 else F.KINDS[i - 2], i if i < 3 else 2)
		F.put(out, im, 14 + (i % 8) * 226, y + (i / 8) * 128)
	y += 268
	for j in 2:
		F.SH.text(out, ["IN THE FACE OF A DIG", "ON THE SURFACE"][j], 14, y, F.AMBER, 2)
		y += 18
		for i in 9:
			var k: String = F.KINDS[i]
			var im: Image
			if j == 0:
				im = F.shoot(F.face_scene(k), "work", 4, 0.3).img
				F.put(out, im, 14 + (i % 6) * 302, y + (i / 6) * 270)
				F.SH.text(out, F.TITLE[k], 20 + (i % 6) * 302, y + (i / 6) * 270 + 2, F.SH.TEXT, 1)
			else:
				im = F.shoot(F.surface_scene(k), "work", 4, 0.3).img
				F.put(out, im.get_region(Rect2i(4, 0, 392, 256)).get_region(Rect2i(16, 0, 356, 256)), 14 + (i % 5) * 360, y + (i / 5) * 262)
				F.SH.text(out, F.TITLE[k], 20 + (i % 5) * 360, y + (i / 5) * 262 + 2, F.SH.TEXT, 1)
			print("FIND ", j, " ", k)
		y += 556
	out.get_region(Rect2i(0, 0, 1830, y)).save_png("%s/finds_signs.png" % o.out)


func _mark(kind: String, stage: int) -> Image:
	F.CW = 110
	F.CH = 60
	F.ORG = Vector2(55, 14)
	F._T = F.M.pose(F.ORG, 0.0)
	var img := Image.create(110, 60, false, Image.FORMAT_RGBA8)
	img.fill(F.BG)
	for y in range(-2, 3):
		for x in range(-2, 3):
			F.rock_tile(img, x, y, 0.0, 0.78)
	var S: Array = []
	F.survey_mark(F.M.part(S, 1), 0.5, 0.5, kind, stage, 0.05, 1.15)
	F._blit(img, F._render(S, false, 3), Vector2.ZERO)
	return F.zoomed(img, 2)


func _lifeloop(o: Dictionary) -> void:
	CL.OPEN = true
	for k in range(int(o.from), int(o.to) + 1):
		(F.shoot(F.chamber("cavern"), "work", 4, k / 36.0, Rect2i(70, 50, 620, 400)).img as Image).save_png("%s/life_%03d.png" % [o.out, k])


func _life(o: Dictionary) -> void:
	var out := F.page(1500, 1500, "CAVE LIFE - PALE CAVE SALAMANDER AND HORSESHOE BAT", "TOP: THE HABITAT AT GAME SIZE. BELOW: THE CARD DRAWINGS OF THE SAME ANIMALS")
	CL.OPEN = true
	var whole: Image = F.shoot(F.chamber("cavern"), "work", 4, 0.3, Rect2i(50, 30, 680, 440)).img
	F.put(out, whole, 14, 80)
	F.SH.text(out, "WHOLE: NINE SALAMANDERS IN THE POOL + A BAT ROOST UNDER AN OPEN ROOF", 14, 64, F.AMBER, 2)
	for h in 2:
		CL.HARM = h + 1
		F.put(out, F.shoot(F.chamber("cavern"), "work", 4, 0.3, Rect2i(50, 60, 680, 400)).img.get_region(Rect2i(40, 0, 640, 400)), 740, 80 + h * 0 if h == 0 else 80) if h == 0 else null
		if h == 1:
			F.put(out, F.shoot(F.chamber("cavern"), "work", 4, 0.3, Rect2i(90, 60, 640, 400)).img, 740, 508)
	CL.HARM = 0
	F.SH.text(out, "THE POOL AT DOUBLE SIZE", 14, 742, F.AMBER, 2)
	F.put(out, F.zoomed(whole.get_region(Rect2i(176, 220, 350, 80)), 2), 14, 758)
	F.SH.text(out, "HARMED: SPOIL IN THE WATER - FEW LEFT", 740, 64, F.AMBER, 2)
	F.SH.text(out, "DEAD: POOL FILLED", 740, 492, F.AMBER, 2)
	F.SH.text(out, "PALE CAVE SALAMANDER 25 CM - FOUR MOMENTS OF ONE SWIMMING STROKE", 14, 530, F.AMBER, 2)
	for i in 4:
		var cv = P.Canvas.new(350, 90)
		CL.salamander(cv, Vector2(300, 45), 0.0, 1000.0, i / 4.0, 1.0, 1.0)
		CL.C.selout(cv)
		var pn := Image.create(350, 90, false, Image.FORMAT_RGBA8)
		pn.fill(Color8(30, 62, 74))
		F.put(pn, cv.img, 0, 0)
		F.put(out, pn, 14 + (i % 2) * 356, 548 + (i / 2) * 96)
	F.SH.text(out, "HORSESHOE BAT - WINGSPAN 38 CM - ONE WING BEAT THEN ASLEEP", 14, 930, F.AMBER, 2)
	for i in 7:
		var cv = P.Canvas.new(204, 200)
		if i < 6:
			CL.bat(cv, Vector2(102, 105), 480.0, i / 6.0)
		else:
			CL.bat_roost(cv, Vector2(102, 30), 1100.0)
		CL.C.selout(cv)
		var pn := Image.create(204, 200, false, Image.FORMAT_RGBA8)
		pn.fill(Color8(40, 38, 44))
		F.put(pn, cv.img, 0, 0)
		F.put(out, pn, 14 + i * 210, 948)
	out.get_region(Rect2i(0, 0, 1500, 1160)).save_png("%s/cave_life.png" % o.out)


## Twelve frames of the two animals on the card: one swimming stroke, two wing beats.
func _cards(o: Dictionary) -> void:
	for k in 12:
		var im := Image.create(620, 220, false, Image.FORMAT_RGBA8)
		im.fill(Color8(30, 62, 74))
		im.fill_rect(Rect2i(380, 0, 240, 220), Color8(40, 38, 44))
		for a in 2:
			var cv = P.Canvas.new(380 if a == 0 else 240, 220)
			if a == 0:
				CL.salamander(cv, Vector2(330, 110), 0.0, 1100.0, k / 12.0, 1.0, 1.0)
			else:
				CL.bat(cv, Vector2(120, 115), 540.0, k / 6.0)
			CL.C.selout(cv)
			F.put(im, cv.img, 0 if a == 0 else 380, 0)
		im.save_png("%s/card_%03d.png" % [o.out, k])
