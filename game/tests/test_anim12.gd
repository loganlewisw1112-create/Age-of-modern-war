extends "res://tests/test_base.gd"
## G12 slice 6: every unit carries the movement frames of its class (docs/G12_LATER_SLICES.md, slice 6).
## The lists are the G6.1 animation sets (tools/art/g61_anim.gd, g61_anim_veh.gd); slice 6 gave them to the vehicles
## that were left out (tools/art/g12_anim.gd).

const AC = preload("res://presentation/art/art_catalog.gd")
const A = preload("res://tools/art/g61_anim.gd")
const V = preload("res://tools/art/g61_anim_veh.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")

## Frame lists by class.
const GROUND := ["recoil", "damaged"]
const TRACKS := ["track_1", "track_2"]
const AIR := ["bank_l", "bank_r", "damaged"]
const NAVAL := ["bank_l", "bank_r", "recoil", "damaged"]
const FOOT := ["walk_0", "walk_1", "walk_2", "walk_3", "walk_4", "walk_5", "run_0", "run_3", "crouch", "prone",
	"reload_0", "reload_1", "die_0", "die_1", "die_2"]
## The Shadow Coalition figure board (G10, owner-approved): its own run, hit and death frames.
const BOARD := ["walk_a", "walk_b", "run_0", "run_3", "hit", "die_0", "die_1", "die_2"]
## Sheets drawn by their own layer, with the reason.
const OWN_LAYER := {"cn_stealth_dropship": "flight and bay sequence"}
const SLICE6 := ["x_technical_mg", "x_captured_tank", "x_patrol_boat", "x_silent_rotor", "a_g71_maint_drone"]


func _spec(def: String) -> Dictionary:
	var man: Dictionary = AC.manifest()
	return man.get("infantry", {}).get(def, man.get("vehicles", {}).get(def, {}))


func _missing(fr: Array, want: Array) -> Array:
	var out: Array = []
	for n in want:
		if not fr.has(n):
			out.append(n)
	return out


func test_every_unit_has_the_frames_of_its_class() -> void:
	AC.load_all()
	var man: Dictionary = AC.manifest()
	var counts := {}
	for def in Content.ids("units"):
		var sp := _spec(def)
		if sp.is_empty() or OWN_LAYER.has(def):
			continue
		var fr: Array = sp.get("frames", [])
		var cls := ""
		var miss: Array = []
		if bool(sp.get("g10", {}).get("anim_board", false)) and fr.has("walk_a"):
			cls = "board"
			miss = _missing(fr, BOARD)
		elif man.get("infantry", {}).has(def):
			cls = "foot"
			miss = _missing(fr, FOOT) if sp.has("anim61") else ["anim61"]
		else:
			var a = sp.get("anim61")
			if not (a is Dictionary):
				cls = "vehicle"
				miss = ["anim61"]
			elif a.has("base"):
				cls = "foot"            # a walker or suit drawn on the infantry rig
				miss = _missing(fr, FOOT)
			elif a.has("bank_l") and not a.has("recoil"):
				cls = "air"
				miss = _missing(fr, AIR)
			elif a.has("bank_l"):
				cls = "naval"
				miss = _missing(fr, NAVAL)
			elif a.has("move"):
				cls = "walker"
				miss = _missing(fr, (a.move as Array) + ["damaged"])   # the cycle the sheet names: six gait frames, or a borer's own
			else:
				cls = "ground"
				miss = _missing(fr, GROUND)
				if fr.has("move") and not a.has("track") and bool(sp.get("g12_anim", {}).get("added", []).has("track_1")):
					miss.append("track selector")
		counts[cls] = int(counts.get(cls, 0)) + 1
		check(miss.is_empty(), "%s (%s) has its class frames, missing %s" % [def, cls, str(miss)])
	for c in ["foot", "board", "ground", "air", "naval", "walker"]:
		check(int(counts.get(c, 0)) > 0, "class %s is represented (%d)" % [c, int(counts.get(c, 0))])


func test_slice6_sheets_are_sound() -> void:
	AC.load_all()
	for def in SLICE6:
		var sp := _spec(def)
		check(sp.has("g12_anim"), def + " comes from the slice 6 group")
		var fr: Array = sp.get("frames", [])
		var rows := int(sp.get("facings", 8))
		# REBUILD12 (owner decision 2026-12-04, "Yes, eight facings"): a unit rebuilt as a model has eight rows
		check_eq(rows, 8 if def == "a_g71_maint_drone" or sp.get("rebuilt12") is Dictionary else 4, def + " keeps its own number of facing rows")
		var img: Image = AC._raw_image(String(sp.file))
		check(img != null, def + " sheet loads")
		if img == null:
			continue
		check_eq(img.get_width(), int(sp.fw) * fr.size(), def + " sheet width matches its frame list")
		check_eq(img.get_height(), int(sp.fh) * rows, def + " sheet height matches its facing rows")
		for n in sp.g12_anim.added:
			var cell := img.get_region(Rect2i(fr.find(n) * int(sp.fw), 0, int(sp.fw), int(sp.fh)))
			check(not cell.is_invisible(), "%s frame %s is drawn" % [def, n])
		var a: Dictionary = sp.anim61
		check_eq((a.get("muzzle", []) as Array).size(), 8, def + " has a muzzle point per facing")
		var cols: Dictionary = BatchArt.veh_cols(sp, fr)
		check(not cols.is_empty(), def + " resolves to view columns")
		# the view packs the new columns; every one of the eight headings must find a stored cell
		var us := {"fw": int(sp.fw), "fh": int(sp.fh), "n": fr.size(), "pivot": Vector2(float(sp.pivot[0]), float(sp.pivot[1])),
			"spec": sp, "v61": cols}
		us["blk"] = BatchArt._v61_block(us, fr)
		check(not (us.blk as Dictionary).is_empty(), def + " has a packed block")
		var lay: Dictionary = BatchArt.pack_layout(img, us)
		var first := int(us.blk.b)
		for row in 8:
			var cell: Vector2 = (lay.tb as PackedVector2Array)[first * 8 + row]
			check(cell.x >= 0.0 and cell.y + float((lay.sz as PackedVector2Array)[first * 8 + row].y) <= float(img.get_height()),
				"%s heading %d of column %s lies inside the packed sheet" % [def, row, String(fr[first])])


func test_tracked_frames_differ_and_keep_the_hull() -> void:
	AC.load_all()
	var sp := _spec("x_technical_mg")
	var fr: Array = sp.frames
	var img: Image = AC._raw_image(String(sp.file))
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var mv := img.get_region(Rect2i(fr.find("move") * fw, 0, fw, fh))
	var t1 := img.get_region(Rect2i(fr.find("track_1") * fw, 0, fw, fh))
	var t2 := img.get_region(Rect2i(fr.find("track_2") * fw, 0, fw, fh))
	check(t1.get_data() != mv.get_data() and t2.get_data() != t1.get_data(), "the three running-gear phases differ")
	var changed_top := 0
	var changed := 0
	var u := mv.get_used_rect()
	for y in fh:
		for x in fw:
			if mv.get_pixel(x, y) != t1.get_pixel(x, y):
				changed += 1
				if y < u.position.y + u.size.y / 2:
					changed_top += 1
	if sp.get("rebuilt12") is Dictionary:
		# REBUILD12: the model rides on its suspension, so the body moves a little with the wheels; the hull must
		# still stand in the same place in every running-gear phase (its outline within 2 px)
		var keeps := changed > 0
		for t: Image in [t1, t2]:
			var v := t.get_used_rect()
			keeps = keeps and absi(v.position.x - u.position.x) <= 2 and absi(v.position.y - u.position.y) <= 2 				and absi(v.end.x - u.end.x) <= 2 and absi(v.end.y - u.end.y) <= 2
		check(keeps, "the running gear turns and the hull keeps its place (%d pixels change)" % changed)
	else:
		check(changed > 0 and changed_top == 0, "only the running gear changes (%d pixels, %d in the upper half)" % [changed, changed_top])
