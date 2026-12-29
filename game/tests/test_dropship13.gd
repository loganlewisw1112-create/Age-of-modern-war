extends "res://tests/test_base.gd"
## G13 slice 7: the redrawn VTOL dropship is one craft in every state the map can show: in the air, landed, with the ramp down, loading a
## carrier or a squad, unloading, damaged and as a wreck. These checks ask which picture the map draws, not only what the catalog lists.

const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const Cut13 = preload("res://presentation/art/cut13.gd")
const EntityLayer = preload("res://presentation/view/entity_layer.gd")
const Transport = preload("res://sim/systems/transport.gd")
const ID := "a_vtol_dropship"
const TEAM := Color(0.2, 0.45, 0.9)
const NEW := "res://assets/art/g14_upgrade/"
const PHASES := ["closed", "ramp_down", "ramp_up", "open", "apc_in", "apc_out", "squad_in", "squad_out"]


func _layer():
	ArtCatalog.load_all()
	var el = EntityLayer.new()
	el.art = BatchArt.new()      # without worker threads: a picture is there when it is asked for
	el._team[1] = TEAM
	el._ck[1] = "t1"
	return el


## The unit whose sheet a drawn page belongs to.
func _sheet_of(el, page: int) -> String:
	return String(el.art.cut.sets[(page - Cut13.PAGE) / Cut13.COLS].def) if page >= Cut13.PAGE else ""


func test_map_draws_the_new_craft_in_every_loading_state() -> void:
	var el = _layer()
	var seen := {}
	for with_carrier in [0, 1]:
		for ph in PHASES:
			for k in 8:
				for at in [0.0, 0.3, 0.6, 0.95]:
					el._n = 0
					var gb := {"bay": ph, "b0": 0.0, "b1": 100.0, "bv": with_carrier}
					var ok: bool = el._push_bay(5, ID, 1, k * PI / 4.0, gb, Vector2(300, 300), 0.0, at * 100.0, at * 2.0, Color.WHITE, Color.WHITE)
					if not check(ok and el._n == 1, "%s, heading %d, at %.2f: one picture" % [ph, k, at]):
						continue
					var sheet := _sheet_of(el, el._page[0])
					seen[sheet] = true
					check(sheet.begins_with(ID + "_bay"), "%s, heading %d, at %.2f draws %s" % [ph, k, at, sheet])
					check(el._dsz[0].x > 20.0 and el._dsz[0].y > 20.0, "%s, heading %d, at %.2f: the picture is not empty" % [ph, k, at])
	check_eq(seen.size(), 4, "standing, carrier, squad in, squad out: %s" % str(seen.keys()))
	el.free()


func test_the_loading_pictures_are_the_same_craft() -> void:
	ArtCatalog.load_all()
	var man := ArtCatalog.manifest()
	var own: Dictionary = man.vehicles[ID]
	for f in [own.file, own.hd.file, man.vehicle_wrecks[ID].file, man.icons[ID]]:
		check(String(f).begins_with(NEW), "new picture: %s" % f)
	for need in ["idle", "move", "hover", "landing", "landed", "damaged"]:
		check((own.frames as Array).has(need), "the craft has a picture for %s" % need)
	for tail in ["", "_apcload", "_squadload", "_squadunload"]:
		var s: Dictionary = man.vehicles.get(ID + "_bay" + tail, {})
		if check(not s.is_empty(), "sheet %s_bay%s" % [ID, tail]):
			check(String(s.file).begins_with(NEW) and Cut13.has(ID + "_bay" + tail), "%s is new and read frame by frame" % s.file)
	# the parked craft and the same craft with its ramp up are drawn alike: nothing jumps when the loading starts
	var bay: Dictionary = man.vehicles.get(ID + "_bay", {})
	if bay.is_empty():
		return
	var lut := ArtCatalog.tint_lut(TEAM)
	for row in 8:
		var a := Cut13.cell_image(own, lut, (own.frames as Array).find("landed"), row, 1)
		var b := Cut13.cell_image(bay, lut, 3, row, 1)
		var pa := Vector2i(int(own.pivot[0]), int(own.pivot[1]))
		var pb := Vector2i(int(bay.pivot[0]), int(bay.pivot[1]))
		var both := 0
		var one := 0
		for y in range(-pa.y, a.get_height() - pa.y):
			for x in range(-pa.x, a.get_width() - pa.x):
				var q := Vector2i(x, y) + pb
				var ina: bool = a.get_pixelv(Vector2i(x, y) + pa).a > 0.6
				var inb: bool = Rect2i(Vector2i.ZERO, b.get_size()).has_point(q) and b.get_pixelv(q).a > 0.6
				both += 1 if ina and inb else 0
				one += 1 if ina != inb else 0
		check(both > 1000 and one * 20 <= both, "heading %d: parked and loading outline agree (%d px shared, %d not)" % [row, both, one])


## A soldier sorted behind the landed craft with hull pixels on him is not drawn (the rule of test_cnfac7, on the pictures drawn now).
func test_nobody_shows_from_behind_the_new_craft() -> void:
	ArtCatalog.load_all()
	var cp := Vector2(50.5, 50.5)
	var csp := Vector2((cp.x - cp.y) * 32.0, (cp.x + cp.y) * 16.0)
	var spec: Dictionary = ArtCatalog.manifest().vehicles.get(ID + "_bay", {})
	if not check(not spec.is_empty(), "the loading sheet"):
		return
	var fsz := Vector2(float(spec.fw), float(spec.fh))
	var dst := csp - Vector2(float(spec.pivot[0]), float(spec.pivot[1]))
	var hidden := 0
	var behind := 0
	var out := 0
	for k in 8:
		var f := PI / 4.0 * float(k)
		var img := Cut13.cell_image(spec, PackedByteArray(), 3, k, 1)
		var crafts := [[cp, f, int((cp.x + cp.y) * 16.0), 1]]
		for u in range(-45, 46, 3):
			for v in range(-45, 46, 3):
				var g := Transport.ramp_pt(cp, f, float(u) * 0.1, float(v) * 0.1)
				var sp := Vector2((g.x - g.y) * 32.0, (g.x + g.y) * 16.0)
				if EntityLayer.bay_sort_y(g, int(sp.y), crafts) >= int(crafts[0][2]):
					continue
				behind += 1
				var cov := EntityLayer.bay_feet_covered(img, Vector2.ZERO, dst, fsz, sp)
				hidden += 1 if cov else 0
				for dy in range(-20, 8):
					var lp := sp + Vector2(0, dy) - dst
					if not cov and lp.x >= 0.0 and lp.y >= 0.0 and lp.x < fsz.x and lp.y < fsz.y and img.get_pixelv(Vector2i(lp)).a > EntityLayer.BAY_HIDE_A:
						out += 1
						break
	check(hidden > 40, "men whose feet the hull covers are hidden (%d places)" % hidden)
	check(out * 100 <= behind, "men behind the hull with hull pixels on them: %d of %d places still show" % [out, behind])
