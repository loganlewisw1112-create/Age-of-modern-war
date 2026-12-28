extends "res://tests/test_base.gd"
## G13 slice 6, the art of the finds (contract section 6, art keys): every picture the contract names is there, whole and the size its manifest says; the manifests
## say the same rectangles as the rules; the three machines have eight headings, a team mask and their double size; no left-over magenta; the memory of each room
## is printed and stays under the largest slice 3 floor's. Pictures are read from the files, not through the importer.
const C6 = preload("res://sim/systems/content13_s6.gd")
const ART := "res://assets/art/"
const ROOM_LOOKS := ["dug", "fit1", "fit2", "running", "shutdown", "damaged", "destroyed"]
const MAGENTA := -65281      # 255, 0, 255 opaque, read as one little-endian number
const LAYERS := ["wallx", "wally", "still", "store", "motion", "crew0", "crew1", "crew2", "crew3", "crew4", "crew5", "fish", "bats"]
const UNITS := {"splitter": "a_g13_splitter", "cask": "a_g13_cask", "ejector": "a_g13_ejector"}


func _json(dir: String) -> Dictionary:
	var p := ART + dir + "/manifest.json"
	if not check(FileAccess.file_exists(p), "%s has a manifest" % dir):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	check(d is Dictionary, "%s manifest parses" % dir)
	return d if d is Dictionary else {}


func _pic(path: String) -> Image:
	if not check(FileAccess.file_exists(path), "%s exists" % path):
		return null
	var im := Image.load_from_file(ProjectSettings.globalize_path(path))
	if not check(im != null and not im.is_empty(), "%s opens" % path):
		return null
	im.convert(Image.FORMAT_RGBA8)
	check(not im.get_data().to_int32_array().has(MAGENTA), "%s holds no magenta" % path)
	return im


## One look in the life format. Returns its bytes in memory (ground + atlas + quads).
func _look(dir: String, row: Dictionary, size: Array, tag: String) -> int:
	var ground := _pic(ART + dir + "/" + String(row.ground))
	var atlas := _pic(ART + dir + "/" + String(row.atlas))
	var qp := ART + dir + "/" + String(row.quads)
	if ground == null or atlas == null or not check(FileAccess.file_exists(qp), "%s quads exist" % tag):
		return 0
	check_eq([ground.get_width(), ground.get_height()], [int(size[0]), int(size[1])], "%s ground is the size the manifest says" % tag)
	check_eq([atlas.get_width(), atlas.get_height() % 16], [2048, 0], "%s atlas is laid in 16 px tiles, 2048 wide" % tag)
	var layers = bytes_to_var(FileAccess.get_file_as_bytes(qp).decompress(int(row.bytes), FileAccess.COMPRESSION_ZSTD))
	if not check(layers is Dictionary, "%s quads unpack" % tag):
		return 0
	var tiles := atlas.get_width() / 16 * atlas.get_height() / 16
	var out_of := 0
	for name in layers:
		check(LAYERS.has(name), "%s: the view knows layer %s" % [tag, name])
		if name != "store":
			check_eq(int(row.frames) % int(layers[name].frames), 0, "%s: layer %s closes with the loop" % [tag, name])
		for b in layers[name].bands:
			for q in layers[name].bands[b]:
				for i in range(0, q.size(), 3):
					if q[i] < 0 or q[i] >= tiles or q[i + 1] < 0 or q[i + 2] < 0 or q[i + 1] * 16 >= ground.get_width() or q[i + 2] * 16 >= ground.get_height():
						out_of += 1
	check_eq(out_of, 0, "%s: every piece comes from the atlas and lands in the picture" % tag)
	return ground.get_data().size() + atlas.get_data().size() + int(row.bytes)


## The largest look of a slice 3 floor in memory: ground, atlas, quads, as these rooms are counted.
func _slice3_limit() -> int:
	var top := 0
	for t in DirAccess.get_directories_at(ART + "g13_life"):
		var dir := ART + "g13_life/" + t + "/"
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with("_a.png"):
				continue
			var n := 0
			for p in [dir + f, dir + f.replace("_a.png", ".png")]:
				if FileAccess.file_exists(p):
					var im := Image.load_from_file(ProjectSettings.globalize_path(p))
					n += im.get_width() * im.get_height() * 4
			var len_file: String = dir + f.replace("_a.png", "_a.len")
			if FileAccess.file_exists(len_file):
				n += int(FileAccess.get_file_as_string(len_file))
			top = maxi(top, n)
	return top


func test_chambers_stand_as_the_contract_and_the_rules_say() -> void:
	var man := _json("g13_finds")
	var limit := _slice3_limit()
	check(limit > 1000000, "a slice 3 floor was measured (%d bytes)" % limit)
	for kind in C6.KINDS:
		if not check(man.get("chambers", {}).has(kind), "%s has a chamber" % kind):
			continue
		var row: Dictionary = man.chambers[kind]
		var size = C6.WINGS[C6.KINDS[kind].template].size
		check_eq([int(row.dig[2]), int(row.dig[3])], [int(size[0]), int(size[1])], "%s: the painted dig is the rule's wing" % kind)
		check(int(row.dig[0]) + int(row.dig[2]) <= int(row.tiles[0]) and int(row.dig[1]) + int(row.dig[3]) <= int(row.tiles[1]), "%s: the dig lies in the picture" % kind)
		for state in ["fresh", "open", "worked", "lost"]:
			check(row.looks.has(row.use.get(state, "")), "%s: %s has a picture" % [kind, state])
		var wp: Array = row.work_point
		check(wp[0] > row.dig[0] and wp[0] < row.dig[0] + row.dig[2] and wp[1] > row.dig[1] and wp[1] < row.dig[1] + row.dig[3], "%s: the machine works inside the dig" % kind)
		var worst := 0
		for look in row.looks:
			worst = maxi(worst, _look("g13_finds", row.looks[look], row.size, "%s %s" % [kind, look]))
		print("S6ART memory chamber %s: %.2f MB for one look (slice 3's largest floor %.2f MB)" % [kind, worst / 1048576.0, limit / 1048576.0])
		check(worst > 0 and worst <= limit, "%s stays under slice 3's largest floor" % kind)


func test_the_rooms_have_all_their_states() -> void:
	var limit := _slice3_limit()
	for r in ["refinery"]:
		var man := _json("g13_" + r)
		var worst := 0
		for look in ROOM_LOOKS:
			if check(man.get("looks", {}).has(look), "%s has its %s picture" % [r, look]):
				worst = maxi(worst, _look("g13_" + r, man.looks[look], man.size, "%s %s" % [r, look]))
		print("S6ART memory %s: %.2f MB for one look" % [r, worst / 1048576.0])
		check(worst <= limit, "%s stays under slice 3's largest floor" % r)
		check(int(man.looks.running.frames) > 1, "%s: the running look moves" % r)
		check(int(man.posts) > 0, "%s has posts to draw" % r)
	var ref := _json("g13_refinery")
	if C6.WINGS.has("refinery"):
		var size = C6.WINGS.refinery.size
		check_eq([int(ref.tiles[0]), int(ref.tiles[1])], [int(size[0]), int(size[1])], "the refinery is the rule's wing")
	for c in ref.blocked:
		check(not (int(c[0]) == int(ref.doors.n[0]) and int(c[1]) == int(ref.doors.n[1])) and not (int(c[0]) == int(ref.doors.w[0]) and int(c[1]) == int(ref.doors.w[1])), "no machine stands in a door of the refinery")


## The lab strip: the rock, the corridor as far as the last bay in use, and four bays, each with every state at its own place; a bay not built is rock.
func test_the_geology_lab_shows_one_to_four_bays() -> void:
	var limit := _slice3_limit()
	var man := _json("g13_geolab")
	if not check(man.has("slots") and man.has("corridor") and man.has("strip"), "the strip, its corridor and its bays have pictures"):
		return
	check_eq([int(man.hall_tile[0]), int(man.hall_tile[1])], [20, 0], "the strip starts at the hall's tile (20, 0)")
	var strip := _pic(ART + "g13_geolab/" + String(man.strip.ground))
	check_eq([strip.get_width(), strip.get_height()], [int(man.strip.size[0]), int(man.strip.size[1])], "the strip is the size the manifest says")
	var total := strip.get_data().size()
	var worst := 0
	for look in ["stub", "short_open", "short_shut", "short_dark", "long_open", "long_shut", "long_dark"]:
		if check(man.corridor.looks.has(look), "the corridor has its %s picture" % look):
			worst = maxi(worst, _look("g13_geolab", man.corridor.looks[look], man.corridor.size, "corridor %s" % look))
	total += worst
	check_eq((man.slots as Array).size(), 4, "four bays")
	var atlases := {}
	for k in (man.slots as Array).size():
		var s: Dictionary = man.slots[k]
		check_eq([int(s.at[0]) + int(man.hall_tile[0]), int(s.at[1]) + int(man.hall_tile[1]), int(s.tiles[0]), int(s.tiles[1])], [int(man.bays[k][0]), int(man.bays[k][1]), int(man.bays[k][2]), int(man.bays[k][3])], "bay %d stands on its own tiles" % k)
		check_eq(String(s.corridor), "long" if k % 2 == 1 else "short", "bay %d needs the corridor as far as its door" % k)
		for look in ROOM_LOOKS + ["rock"]:
			if not check(s.looks.has(look), "bay %d has its %s picture" % [k, look]):
				continue
			var row: Dictionary = s.looks[look]
			var n := _look("g13_geolab", row, s.size, "bay %d %s" % [k, look])
			if look == "running":
				check(int(row.frames) > 1, "bay %d: the running look moves" % k)
				if atlases.has(row.atlas):      # shared by the bays: held once
					n -= int(atlases[row.atlas])
				else:
					var at := Image.load_from_file(ProjectSettings.globalize_path(ART + "g13_geolab/" + String(row.atlas)))
					atlases[row.atlas] = at.get_width() * at.get_height() * 4
				total += n
		for c in s.blocked:
			check(int(c[0]) >= 0 and int(c[0]) < int(s.tiles[0]) and int(c[1]) >= 0 and int(c[1]) < int(s.tiles[1]), "bay %d: a blocked tile lies in the bay" % k)
	check(int(man.posts) > 0, "a bay has posts to draw")
	total += _lab_carts(man)
	print("S6ART memory geolab, four bays at work: %.2f MB (slice 3's largest floor %.2f MB)" % [total / 1048576.0, limit / 1048576.0])
	check(total <= limit, "the lab strip with four bays at work stays under slice 3's largest floor")


## The lab's robot carts, pictures of their own: every bay has some in every picture of its loop, none comes from nowhere (but out of the dark hall), and with four
## bays at work no two stand in each other. Returns their bytes in memory.
func _lab_carts(man: Dictionary) -> int:
	if not check(man.has("carts"), "the lab's carts have pictures"):
		return 0
	var c: Dictionary = man.carts
	var sheet := _pic(ART + "g13_geolab/" + String(c.file))
	var path := ART + "g13_geolab/" + String(c.list)
	if sheet == null or not check(FileAccess.file_exists(path), "the carts have their list"):
		return 0
	var text := FileAccess.get_file_as_string(path)
	var d: Dictionary = JSON.parse_string(text)
	var n := int(d.frames)
	check_eq([sheet.get_width(), sheet.get_height()], [int(c.cell[0]) * int(c.cols), int(c.cell[1]) * ceili(float(d.cells) / float(c.cols))], "the carts' sheet is whole cells")
	check_eq([d.bays.size(), d.of.size()], [4, int(d.cells)], "four bays have carts, every cell says which cart it is")
	var bays: Array = []      # bay -> picture -> [[x, y in tiles, heading, box]]
	for k in 4:
		var rows: Array = []
		check_eq([(d.bays[k] as Array).size(), int(man.slots[k].looks.running.frames)], [n, n], "bay %d: the carts' loop is the running loop" % k)
		for row in d.bays[k]:
			var out: Array = []
			for i in range(0, row.size(), 4):
				check(int(row[i]) >= 0 and int(row[i]) < int(d.cells) and int(row[i + 3]) >= 0 and int(row[i + 3]) <= 40, "bay %d: a cart has a picture and a band" % k)
				var kind := int(d.of[int(row[i])])
				out.append([(row[i + 1] / 32.0 + row[i + 2] / 16.0) * 0.5, (row[i + 2] / 16.0 - row[i + 1] / 32.0) * 0.5, kind / 2, int(kind % 2 == 1 or kind == 8), kind == 8])
			rows.append(out)
		bays.append(rows)
	var born := 0
	var hit := 0
	for f in n:
		for k in 4:
			for a in bays[k][(f + 1) % n]:
				if a[0] > -3.7 and not bays[k][f].any(func(b): return b[3] >= a[3] and absf(b[0] - a[0]) + absf(b[1] - a[1]) < 0.25):      # -4 = the hall's floor has faded away
					born += 1
		var all: Array = []
		for k in 4:
			all.append_array(bays[k][(f + int(man.slots[k].phase)) % n])
		for i in all.size():
			for j in i:
				var a: Array = all[i]
				var b: Array = all[j]
				if a[4] or b[4]:      # the box on its way from its cart into the hatch
					continue
				var lx: float = (0.225 if int(a[2]) % 2 == 0 else 0.15) + (0.225 if int(b[2]) % 2 == 0 else 0.15) - 0.03      # 1.8 x 1.2 m, less a pixel's rounding
				var ly: float = (0.15 if int(a[2]) % 2 == 0 else 0.225) + (0.15 if int(b[2]) % 2 == 0 else 0.225) - 0.03
				if absf(a[0] - b[0]) < lx and absf(a[1] - b[1]) < ly:
					hit += 1
	check_eq(born, 0, "no cart and no box comes from nowhere")
	check_eq(hit, 0, "no two carts stand in each other with four bays at work")
	return sheet.get_data().size() + text.length()


func test_marks_signs_cards_pallets_and_icons() -> void:
	var man := _json("g13_finds")
	var want := ["mark_unknown", "mark_tentative", "mark_supported", "cave_salamander", "horseshoe_bat"]
	for kind in C6.KINDS:
		want.append_array(["sign_" + kind, "mark_tentative_" + kind, "mark_supported_" + kind])
	for n in want:
		_pic(ART + "g13_finds/%s.png" % n)
	for group in ["marks", "signs", "cards", "props"]:
		for id in man.get(group, {}):
			var e: Dictionary = man[group][id]
			var im := _pic(ART + "g13_finds/%s%s" % ["props/" if group == "props" else "", e.file])
			if im == null:
				continue
			var cols := int(e.get("cols", 1))
			var rows := int(ceil(int(e.get("frames", 1)) / float(cols)))
			check_eq([im.get_width(), im.get_height()], [int(e.size[0]) * cols, int(e.size[1]) * rows], "%s %s is its frames, no more" % [group, id])
			if group != "cards":
				check(int(e.at[0]) >= 0 and int(e.at[0]) <= int(e.size[0]) and int(e.at[1]) >= 0 and int(e.at[1]) <= int(e.size[1]), "%s %s stands on a point of its own picture" % [group, id])
	for g in ["quartz", "exotics"]:
		check(man.get("icons", {}).has(g), "%s has an icon" % g)
		for n in 5:
			check(man.get("props", {}).has("pallet_%s_%d" % [g, n]), "%s has a pallet with %d on it" % [g, n])
	for id in man.get("icons", {}):
		_pic(ART + "g13_finds/icons/" + String(man.icons[id]))
	var ej := _json("g13_ejector")
	for n in 5:
		if check(ej.get("props", {}).has("heap_%d" % n), "the ejector leaves heap %d" % n):
			_pic(ART + "g13_ejector/props/" + String(ej.props["heap_%d" % n].file))


func test_the_three_machines() -> void:
	for u in UNITS:
		var id: String = UNITS[u]
		var man := _json("g13_" + u)
		if not check(man.get("vehicles", {}).has(id), "%s is a vehicle of its manifest" % id):
			continue
		var row: Dictionary = man.vehicles[id]
		check_eq(int(row.facings), 8, "%s has eight headings" % id)
		var dir: String = ART + "g13_%s/units/" % u
		var bytes := 0
		var big := 0
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".png"):
				continue
			var im := _pic(dir + f)
			if im == null:
				continue
			if f.contains("@2x"):
				big += im.get_data().size()
				continue
			bytes += im.get_data().size()
			if f.ends_with("_mask.png"):
				var whole := Image.load_from_file(ProjectSettings.globalize_path(dir + f.replace("_mask", "")))
				check(whole != null and whole.get_size() == im.get_size(), "%s covers its sheet" % f)
				check(im.get_used_rect().size.x > 0, "%s marks some team colour" % f)
				check(FileAccess.file_exists(dir + f.replace("_mask", "@2x_mask")), "%s has its double size" % f)
			else:
				var hd := dir + f.replace(".png", "@2x.png")
				if check(FileAccess.file_exists(hd), "%s has its double size" % f):
					var h := Image.load_from_file(ProjectSettings.globalize_path(hd))
					check(h != null and h.get_size() == im.get_size() * 2, "%s is twice its sheet" % f)
				if not (f.contains("_fill") or f.contains("_flow") or f.contains("_block")):
					check(FileAccess.file_exists(dir + f.replace(".png", "_mask.png")), "%s has a team mask" % f)
		var main := _pic(ART + "g13_%s/%s" % [u, row.file])
		if main != null:
			check_eq([main.get_width() % int(row.fw), main.get_height() % int(row.fh)], [0, 0], "%s: the sheet is whole cells" % id)
			for r in 8:
				check(main.get_region(Rect2i(0, r * int(row.fh), int(row.fw), int(row.fh))).get_used_rect().size.x > 20, "%s stands in heading %d" % [id, r])
		_pic(ART + "g13_%s/%s" % [u, man.icons[id]])
		print("S6ART memory %s: %.2f MB at one size, %.2f MB at double size" % [id, bytes / 1048576.0, big / 1048576.0])


func test_the_lab_floor_and_its_stages() -> void:
	var man := _json("g13_floor_lab")
	check_eq([int(man.hall_tiles[0]), int(man.hall_tiles[1])], [20, 14], "the lab is a hall of 20 x 14")
	for v in ["hall", "rooms"]:
		for s in ["running", "emergency", "shutdown"]:
			var dir := ART + "g13_floor_lab/%s_%s" % [v, s]
			if check(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)), "the lab's %s has its %s layers" % [v, s]):
				var pics := 0
				for f in DirAccess.get_files_at(dir):
					if f.ends_with(".png"):
						_pic(dir + "/" + f)
						pics += 1
				check(pics > 0, "%s %s holds pictures" % [v, s])
	for c in man.blocked:
		check(int(c[0]) >= 0 and int(c[0]) < 20 and int(c[1]) >= 0 and int(c[1]) < 14, "a blocked tile lies in the hall")
		check(not (int(c[1]) == 0 and int(c[0]) in [8, 9]) and not (int(c[0]) == 0 and int(c[1]) in [7, 8, 9]), "no blocked tile stands in a door of the lab")
	var st := _json("g13_floor_stages")
	for t in ["storage", "workshop", "lab"]:
		check_eq(st.get("ad_pass", {}).get(t, {}), {"dig": true, "fit": true}, "%s: both building stages are drawn" % t)
		for v in ["hall", "rooms"]:
			var d: Dictionary = st.get("draws", {}).get(t, {}).get(v, {})
			for s in ["dig1", "dig2", "fit1", "fit2"]:
				check(d.has(s), "%s %s has stage %s" % [t, v, s])
