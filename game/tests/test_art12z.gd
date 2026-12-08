extends "res://tests/test_base.gd"
## art12z (G12 last fixes, 2026-12-08): unit art leftovers.
## - Weapon crews carry everything while they move (owner: "someone needs to carry the ammo can not just a random
##   ammo can moving around the battlefield"): no item lies loose in any moving frame, facing or crew size, and no
##   crew brings fixed fieldwork (sandbags, crate stacks, stakes, standards) with it.
## - Ace numbers stand on a banner plate above the head: every digit shows whole in every frame and facing, 1x and
##   hi-def, on the live sheets.
## - Tracked running gear: the upper run sags on the move frames and stays straight on idle.

const CR = preload("res://tools/art/g12_rb_crew.gd")
const INF = preload("res://tools/art/g12_roster_models_inf.gd")
const RB = preload("res://tools/art/g12_rb.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const AR = preload("res://tools/art/g12_rb_armor_models.gd")
const RV = preload("res://tools/art/g12_roster_models_veh.gd")
const CREWS := ["a_g71_mg_crew", "a_hmg_team", "b_at_rocket_team", "b_commander", "b_grenadiers"]
const DIG := {1: [".#.", "##.", ".#.", ".#.", "###"], 2: ["##.", "..#", ".#.", "#..", "###"],
	3: ["##.", "..#", ".#.", "..#", "##."], 4: ["#.#", "#.#", "###", "..#", "..#"], 5: ["###", "#..", "##.", "..#", "##."],
	6: [".##", "#..", "###", "#.#", "###"], 7: ["###", "..#", ".#.", ".#.", ".#."], 8: ["###", "#.#", "###", "#.#", "###"],
	9: ["###", "#.#", "###", "..#", "##."]}


func test_no_fieldwork_travels_with_a_crew() -> void:
	check(not CR.FIELDWORK, "crews bring no fixed fieldwork")
	for id in CREWS:
		check(CR._fit_items(id).is_empty(), "%s: no sandbags, crates, stakes or standards" % id)


func test_the_check_finds_a_loose_item() -> void:
	var loose := {"men": [], "items": [{"k": "can"}]}
	check_eq(CR.loose_items(loose, "walk_2"), ["can"], "a can on the ground in a walk frame is loose")
	check_eq(CR.loose_items(loose, "crawl_1"), ["can"], "a can on the ground in a crawl frame is loose")
	check(CR.loose_items(loose, "deployed").is_empty(), "set down while the team is stopped: allowed")
	check(CR.moving_frame("run_4") and CR.moving_frame("drag_0") and not CR.moving_frame("fire_s"), "moving frames")


func test_every_item_is_carried_while_the_team_moves() -> void:
	var n := 0
	var bad: Array = []
	for id in CREWS:
		var bs: Dictionary = RB.base(id).sp
		var names: Array = (bs.frames as Array).duplicate()
		if not names.has("walk_5"):
			names.append_array(RB.NEW12)
		for alive in range(int(bs.get("squad_size", 1)), 0, -1):
			for fr in names:
				if not CR.moving_frame(String(fr)):
					continue
				for k in 8:
					INF.HDK = 1.0
					var sc := CR.scene(id, String(fr), alive, V7.row_yaw(k), k)
					n += 1
					var l := CR.loose_items(sc, String(fr))
					if not l.is_empty():
						bad.append("%s %s a%d r%d %s" % [id, fr, alive, k, str(l)])
	INF.HDK = 1.0
	print("ART12Z carry moving_frame_rows=%d loose=%d" % [n, bad.size()])
	check(n > 3000, "checked the moving frames (%d)" % n)
	check(bad.is_empty(), "nothing moves by itself: %s" % str(bad.slice(0, 10)))


func _gold(c: Color) -> bool:
	return c.a > 0.5 and absf(c.r8 - 232) + absf(c.g8 - 186) + absf(c.b8 - 72) < 40


func test_ace_digit_whole_in_every_frame() -> void:
	var man: Dictionary = ArtCatalog.manifest().get("infantry", {})
	var cells := 0
	var short: Array = []
	for i in range(1, 10):
		var id := "x_ghost_ace_%02d" % i
		var sp: Dictionary = man.get(id, {})
		if not check(not sp.is_empty(), "%s in the manifest" % id):
			continue
		var want := 0
		for r in DIG[i]:
			want += String(r).count("#")
		for kk in [1, 2]:
			var f := String(sp.file) if kk == 1 else String((sp.get("hd", {}) as Dictionary).get("file", ""))
			var img: Image = ArtCatalog._image(f)
			if not check(img != null, "%s sheet %dx" % [id, kk]):
				continue
			img = img.duplicate()
			img.convert(Image.FORMAT_RGBA8)
			var fw := int(float(sp.fw) * kk)
			var fh := int(float(sp.fh) * kk)
			for c in (sp.frames as Array).size():
				for r in 8:
					var g := 0
					for y in fh:
						for x in fw:
							if _gold(img.get_pixel(c * fw + x, r * fh + y)):
								g += 1
					cells += 1
					if g < want * kk * kk:
						short.append("%s %dx %s r%d %d/%d" % [id, kk, sp.frames[c], r, g, want * kk * kk])
	print("ART12Z ace cells=%d short=%d" % [cells, short.size()])
	check(short.is_empty(), "every ace digit whole: %s" % str(short.slice(0, 10)))


func test_track_upper_run_sags_only_when_moving() -> void:
	var g := {"th": 0.12, "wheels": [-2.4, -1.6, -0.8, 0.0, 0.8, 1.6, 2.4], "rear": Vector3(-3.1, 0.66, 0.33),
		"front": Vector3(3.05, 0.62, 0.3), "ret": [-1.9, 0.0, 1.9]}
	var flat := AR._tpath(g)
	var sag := AR._tpath(g, true)
	check_eq(AR._tpath(g, false), flat, "idle path unchanged")
	var dip := 0.0
	for p: Vector2 in sag:
		if p.x > -3.0 and p.x < 3.0 and p.y > 0.5:   # top run: below the straight line from rear to front wheel top
			dip = maxf(dip, lerpf(1.05, 0.98, (p.x + 3.1) / 6.15) - p.y)
	check(sag.size() > flat.size() and dip > 0.035, "the top run dips between its rollers (%.3f m)" % dip)
	check(RV._sag12(0.0, -3.0, 3.0, 0.9) < 0.9 and RV._sag12(-2.5, -3.0, 3.0, 0.9) == 0.9, "belt sag mid-span, none at the ends")


## art12z item 2: the feller-skidder's top run sags on the move frames too (same rule as the rb crawlers).
func test_feller_skidder_top_run_sags_when_moving() -> void:
	var WU = load("res://tools/art/g12_wood_units_models.gd")
	var g := {"hg": 1.38, "w": 0.62, "th": 0.12, "wheels": [-1.6, -0.95, -0.3, 0.35, 1.0, 1.65], "rw": 0.25,
		"rear": Vector3(-2.05, 0.52, 0.4), "front": Vector3(2.08, 0.5, 0.36), "ret": [-0.75, 0.85], "rr": 0.09}
	var flat: PackedVector2Array = WU._tpath(g)
	var sag: PackedVector2Array = WU._tpath(g, true)
	check_eq(WU._tpath(g, false), flat, "idle path unchanged")
	var dip := 0.0
	for p: Vector2 in sag:   # below the straight line from the sprocket top (z 0.98) to the idler top (z 0.92)
		if p.x > -2.0 and p.x < 2.0 and p.y > 0.5:
			dip = maxf(dip, lerpf(0.98, 0.92, (p.x + 2.05) / 4.13) - p.y)
	check(sag.size() > flat.size() and dip > 0.035, "the skidder's top run dips between its rollers (%.3f m)" % dip)


## art12z item 3: muzzle points from the model's barrel tip.
func test_muzzle_recorder_draws_nothing_and_records_the_tip() -> void:
	var MZ = load("res://tools/art/muzzle12.gd")
	var Mm = load("res://tools/art/g7_cn_mesh.gd")
	var T: Dictionary = Mm.pose(Vector2.ZERO, 0.0)
	MZ.REC = null
	MZ.tip(T, Vector3(1, 0, 0))   # no probe running: nothing recorded, nothing drawn
	MZ.REC = []
	MZ.tip(T, Vector3(1, 0, 0))
	var got: Array = MZ.REC
	MZ.REC = null
	check(got.size() == 1 and got[0] == Mm.scr(T, Vector3(1, 0, 0)), "the tip is the projected barrel end %s" % str(got))


func test_muzzle_table_uses_the_model_barrel_tip() -> void:
	var f := "res://assets/art/muzzle12_model.json"
	if not check(FileAccess.file_exists(f), "model muzzle file written"):
		return
	var mu: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(f)) as Dictionary).get("u", {})
	var t7: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/muzzle7.json")) as Dictionary).get("u", {})
	var rows := 0
	var used := 0
	var far: Array = []
	for id in mu:
		if not t7.has(id) or (t7[id] as Dictionary).get("p", {}).has("t"):
			continue
		var st: Array = t7[id].p.stand
		var code := String(t7[id].s.stand)
		for r in 8:
			if (mu[id][r] as Array).is_empty():
				continue
			rows += 1
			if code[r] == "m" or code[r] == "n":
				var b: Array = st[r][0]
				var best := 99.0
				for q in mu[id][r]:
					best = minf(best, Vector2(float(q[0]) - float(b[0]), float(q[1]) - float(b[1])).length())
				# "n" is also the image rule's own camera-axis code: an "n" row far from the tip kept the image rule
				# (no drawn pixel within SNAP of the tip), so it counts as not used, not as a wrong model point
				if best <= 3.0:
					used += 1
				elif code[r] == "m":
					far.append("%s r%d %.1f" % [id, r, best])
	print("ART12Z muzzle model_units=%d rows=%d used=%d far=%d" % [mu.size(), rows, used, far.size()])
	check(mu.size() >= 20, "model tips recorded for the G12 model units (%d)" % mu.size())
	check(used * 10 >= rows * 9, "the table takes the model tip in at least 90 %% of those rows (%d of %d)" % [used, rows])
	check(far.is_empty(), "each table point within 3 px of the model's barrel tip: %s" % str(far.slice(0, 10)))


## Owner 2026-12-08 (board seq 2991, 3009): only the three crews whose fieldwork was removed skip the place rule.
func test_place_rule_skips_exactly_the_three_owner_crews() -> void:
	var CK = load("res://tools/art/anim12_check.gd")
	check_eq(CK.OWNER_PROP_REMOVED, ["a_g71_mg_crew", "a_hmg_team", "b_at_rocket_team"], "OWNER_PROP_REMOVED holds exactly these three")


# ------------------------------------------------------------------ artfix12 (2026-12-08): what the art review proved

## artfix12 item 3: the kit check finds an item lost or made between frames.
func test_kit_check_finds_a_lost_or_made_item() -> void:
	var want := CR.kit_walk("a_hmg_team", 3)
	check(int(want.get("gun", 0)) == 1 and int(want.get("tripod", 0)) == 1 and int(want.get("barrel", 0)) == 1 and int(want.get("can", 0)) == 1,
		"the HMG team marches with receiver, tripod, spare barrel and a can %s" % str(want))
	var sc := CR._scene0("a_hmg_team", "walk_0", 3)
	check_eq(CR.kit_diff("a_hmg_team", "walk_0", 3, sc), "", "the walk frame holds the walk kit")
	(sc.men[2].items as Array).clear()
	check(CR.kit_diff("a_hmg_team", "walk_0", 3, sc).contains("barrel 0 of 1"), "a frame without the barrel fails")
	var sc2 := CR._scene0("a_g71_mg_crew", "walk_0", 3)
	(sc2.items as Array).append({"k": "bag"})
	check(CR.kit_diff("a_g71_mg_crew", "walk_0", 3, sc2).contains("bag 1 of 0"), "a frame with kit nobody carried fails")


## artfix12 items 1-3 (owner: nothing moves by itself): for every crew and crew size, every frame and facing holds the
## same kit as the walk frame (nothing lost, nothing made: gun, tripod, barrel, cans, tube, rocket pack, launchers,
## rifles, binoculars, map case), and in the moving frames all of it is on the men. Fails if the drag / carry frames
## drop the loads again, if a dropped barrel-and-can load loses the barrel, or if a crawling man gets two tripods.
func test_every_frame_keeps_the_crews_kit() -> void:
	var n := 0
	var bad: Array = []
	for id in CREWS:
		var bs: Dictionary = RB.base(id).sp
		var names: Array = (bs.frames as Array).duplicate()
		if not names.has("walk_5"):
			names.append_array(RB.NEW12)
		var seen := {}
		for alive in range(int(bs.get("squad_size", 1)), 0, -1):
			for fr in names:
				var key := "%s|%d" % [fr, alive]
				if seen.has(key):
					continue
				seen[key] = true
				for k in 8:
					INF.HDK = 1.0
					var sc := CR.scene(id, String(fr), alive, V7.row_yaw(k), k)
					n += 1
					var d := CR.kit_diff(id, String(fr), alive, sc)
					var l := CR.loose_items(sc, String(fr))
					if d != "" or not l.is_empty():
						bad.append("%s %s a%d r%d %s %s" % [id, fr, alive, k, d, str(l)])
	INF.HDK = 1.0
	print("ART12Z kit frame_rows=%d fail=%d" % [n, bad.size()])
	check(n > 6000, "checked every frame row (%d)" % n)
	check(bad.is_empty(), "every frame keeps the crew's kit: %s" % str(bad.slice(0, 10)))


## artfix12 item 1: the drag and carry frames keep the gun, tripod, tube and launchers on the men.
func test_drag_and_carry_keep_the_loads() -> void:
	for fr in ["drag_0", "carry_1"]:
		var hm := CR._scene0("a_hmg_team", fr, 3)
		var ks: Array = []
		for m in hm.men:
			for it in m.items:
				ks.append(String(it.k))
		check(ks.has("hmg") and ks.has("tri_pack") and ks.has("barrel"), "HMG %s: receiver, tripod and barrel on the men %s" % [fr, str(ks)])
		var at := CR._scene0("b_at_rocket_team", fr, 3)
		var ka: Array = []
		for m in at.men:
			for it in m.items:
				ka.append(String(it.k))
		check(ka.has("cg") and ka.has("rpack"), "AT %s: tube and rocket pack on the men %s" % [fr, str(ka)])


## artfix12 item 4a: the place-rule exemption. A rebuilt crew drawn 20 px to the side of its old picture passes the
## place rule when its id is on OWNER_PROP_REMOVED and fails it when it is not.
func test_place_rule_exemption_on_a_shifted_picture() -> void:
	var CK = load("res://tools/art/anim12_check.gd")
	var fw := 64
	var fh := 40
	var img := Image.create(fw, fh * 8, false, Image.FORMAT_RGBA8)
	var bimg := Image.create(fw, fh * 8, false, Image.FORMAT_RGBA8)
	for r in 8:
		img.fill_rect(Rect2i(36, r * fh + 10, 14, 24), Color8(90, 90, 60))
		bimg.fill_rect(Rect2i(16, r * fh + 10, 14, 24), Color8(80, 80, 50))
	var sp := {"rebuilt12": {"model": "x.gd::m", "refs": ["r"]}, "hd": {"file": "x"}, "pivot": [32, 34]}
	var bs := {"fw": fw, "fh": fh, "pivot": [32, 34], "frames": ["idle"]}
	CK.TEST = true
	var ck = CK.new()
	CK.TEST = false
	var listed: Array = ck._rebuilt(sp, bs, img, bimg, 0, fw, fh, 8, false, "a_hmg_team")
	var other: Array = ck._rebuilt(sp, bs, img, bimg, 0, fw, fh, 8, false, "b_grenadiers")
	ck.free()
	check(listed.is_empty(), "a listed crew drawn 20 px aside passes the place rule: %s" % str(listed))
	check(other.size() == 1 and String(other[0]).contains("does not stand where the old one stood"), "an unlisted crew drawn 20 px aside fails it: %s" % str(other))


## artfix12 item 4b: the borer (_trk) and machine (_track) belts sag between their supports in a moving frame and
## stay straight when idle. The belt's faces at mid-span: some vertex lies 0.02 m or more below the run height.
func _mid_dip(S: Array, f0: float, f1: float, h: float) -> Array:
	var mid := (f0 + f1) * 0.5
	var n := 0
	var dip := 0.0
	for p in S:
		for fc in p.f:
			for v: Vector3 in fc.w:
				if absf(v.x - mid) < 0.4 and v.z > h * 0.5 and v.z < h + 0.2:
					n += 1
					dip = maxf(dip, h - v.z)
	return [n, dip]


func test_borer_and_machine_belts_sag_when_moving() -> void:
	var Mm = load("res://tools/art/g7_cn_mesh.gd")
	var BM = load("res://tools/art/g12_borer_models.gd")
	var GM = load("res://tools/art/g12_machine_models.gd")
	var T: Dictionary = Mm.pose(Vector2.ZERO, 0.0)
	var got := {}
	for mv in [false, true]:
		BM.POSE = {"trk_l": 0.0, "trk_r": 0.0} if mv else {}
		var S: Array = []
		BM._trk(S, T, -2.4, 2.0, 1.12, 0.62, 0.72)
		got["b%s" % mv] = _mid_dip(S, -2.4, 2.0, 0.72)
		GM.PZ = {"set": "move"} if mv else {}
		var S2: Array = []
		GM._track(S2, T, -2.0, 2.0, 1.0, 0.6, 0.7)
		got["m%s" % mv] = _mid_dip(S2, -2.0, 2.0, 0.7)
	BM.POSE = {}
	GM.PZ = {}
	print("ART12Z belt %s" % str(got))
	check(float(got["btrue"][1]) >= 0.02, "borer belt sags mid-span when moving (%.3f m)" % float(got["btrue"][1]))
	check(float(got["mtrue"][1]) >= 0.02, "machine belt sags mid-span when moving (%.3f m)" % float(got["mtrue"][1]))
	check(int(got["bfalse"][0]) == 0 and int(got["mfalse"][0]) == 0, "idle belts run straight (no mid-span vertex)")


## artfix12 item 4c: no crew man drawn through a piece of equipment, every frame, row and crew size of the MG and HMG
## crews (where crew12 left 145), and the full penalty starts at the first body point inside (EQ_MIN 1).
func test_crew_men_never_through_equipment() -> void:
	const P = preload("res://tools/art/pix.gd")
	const C7 = preload("res://tools/art/g7_cn_lib.gd")
	check_eq(CR.EQ_MIN, 1, "EQ_MIN: a body point inside a piece of equipment costs from the first one")
	var thru := 0
	var where: Array = []
	for id in ["a_g71_mg_crew", "a_hmg_team"]:
		var bs: Dictionary = RB.base(id).sp
		var names: Array = (bs.frames as Array).duplicate()
		if not names.has("walk_5"):
			names.append_array(RB.NEW12)
		var fit := CR._fit_items(id)
		for alive in range(int(bs.get("squad_size", 1)), 0, -1):
			for fr in names:
				for k in 8:
					var yaw := V7.row_yaw(k)
					INF.HDK = 1.0
					var Rc := {"a": yaw, "o": Vector2(110, 130), "tilt": 0.0, "bob": 0.0, "sc": 1.0, "lean": 0.0, "hip": 7.4}
					var sc := CR.scene(id, String(fr), alive, yaw, k)
					INF.HDK = 1.0
					for m in sc.men:
						var pts := CR._body_pts(m)
						var mi: Image = null
						for it in CR._eq_items(m, sc.items, fit):
							if CR._eq_hits(pts, it) == 0:
								continue
							if mi == null:
								var cv = P.Canvas.new(220, 200)
								CR._draw_man(cv, Rc, m)
								mi = cv.img
							var cv2 = P.Canvas.new(220, 200)
							CR._item(cv2, Rc, it)
							var rr := mi.get_used_rect().intersection(cv2.img.get_used_rect())
							if rr.size.x > 0 and rr.size.y > 0 and CR.shared_px(mi, cv2.img, rr) > 2:
								thru += 1
								where.append("%s %s a%d r%d %s" % [id, fr, alive, k, it.k])
	INF.HDK = 1.0
	print("ART12Z thru=%d" % thru)
	check(thru == 0, "no man drawn through equipment (THRU_TOTAL 0): %s" % str(where.slice(0, 10)))


## artfix12 item 4d: each ace's digit stands whole on its dark plate in every frame and facing (1x and hi-def): the
## 3 x 5 glyph (scaled on hi-def) is found with gold on every lit cell and the plate colour on every unlit cell.
func _plate(c: Color) -> bool:   # the dark plate, its hi-def face (26) and the shade under the glyph (20)
	return c.a > 0.5 and maxi(maxi(c.r8, c.g8), c.b8) < 40 and absf(c.r8 - c.g8) < 10 and absf(c.g8 - c.b8) < 10


func _glyph_at(img: Image, g: Array, s: int, ox: int, oy: int) -> bool:
	if ox < 0 or oy < 0 or ox + 3 * s > img.get_width() or oy + 5 * s > img.get_height():
		return false
	for r in 5:
		for q in 3:
			var lit := String(g[r])[q] == "#"
			for yy in s:
				for xx in s:
					var c := img.get_pixel(ox + q * s + xx, oy + r * s + yy)
					if (lit and not _gold(c)) or (not lit and not _plate(c)):
						return false
	return true


func test_ace_digit_whole_on_its_plate() -> void:
	var man: Dictionary = ArtCatalog.manifest().get("infantry", {})
	var cells := 0
	var miss: Array = []
	for i in range(1, 10):
		var id := "x_ghost_ace_%02d" % i
		var sp: Dictionary = man.get(id, {})
		if not check(not sp.is_empty(), "%s in the manifest" % id):
			continue
		var g: Array = DIG[i]
		var q0 := String(g[0]).find("#")
		for kk in [1, 2]:
			var f := String(sp.file) if kk == 1 else String((sp.get("hd", {}) as Dictionary).get("file", ""))
			var img: Image = ArtCatalog._image(f)
			if not check(img != null, "%s sheet %dx" % [id, kk]):
				continue
			img = img.duplicate()
			img.convert(Image.FORMAT_RGBA8)
			var fw := int(float(sp.fw) * kk)
			var fh := int(float(sp.fh) * kk)
			for c in (sp.frames as Array).size():
				for r in 8:
					cells += 1
					var found := false
					for y in fh:
						for x in fw:
							var px := c * fw + x
							var py := r * fh + y
							if _gold(img.get_pixel(px, py)) and _glyph_at(img, g, kk, px - q0 * kk, py):
								found = true
								break
						if found:
							break
					if not found:
						miss.append("%s %dx %s r%d" % [id, kk, sp.frames[c], r])
	print("ART12Z ace_plate cells=%d miss=%d" % [cells, miss.size()])
	check(cells > 0 and miss.is_empty(), "every ace digit whole on its plate: %s" % str(miss.slice(0, 10)))


## vtolfix12 (2026-12-08): the QRF VTOL's muzzle point. Its body frames drew no door gun (only fire12 and reload12
## did), so the table (snapped on the "fire" frame) kept points 12.6 and 24 px off the gun in rows 1 and 5 and 2 px off
## in rows 2 and 4. The owner approved drawing the gun in every frame (RV.DOOR_GUN12, "Yes, draw it").
const VTOL := "a_cg_qrf_vtol"


## Worst distance (px) per facing from point p (px from the pivot) to the gun's end as each fire12 column of the live
## sheet draws it: the opaque, non-flash pixel nearest the model muzzle tip. Those columns (then reload12) are what the
## game shows when the VTOL shoots (veh_anim61.pick12).
func _vtol_fire12_gaps(st: Array) -> Array:
	var M7 = load("res://tools/art/muzzle7.gd")
	var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(VTOL, {})
	var mu: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/muzzle12_model.json")) as Dictionary).get("u", {})
	var img: Image = M7._rgba(ArtCatalog._image(String(spec.file)))
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var pv := Vector2i(int(spec.pivot[0]), int(spec.pivot[1]))
	var frames: Array = spec.frames
	var gaps: Array = []
	for r in 8:
		var tip: Array = mu[VTOL][r][0]
		var c := Vector2i(int(tip[0]), int(tip[1])) + pv
		var pt: Array = st[r][0]
		var p := Vector2(float(pt[0]), float(pt[1])) + Vector2(pv)
		var y0 := ArtCatalog.unit_sheet_row(r, 8) * fh
		var worst := 0.0
		var cols := 0
		for i in frames.size():
			if not String(frames[i]).begins_with("fire12"):
				continue
			cols += 1
			var best := 1e9
			var g := Vector2(-999, -999)
			for dy in range(-14, 15):
				for dx in range(-14, 15):
					var q := c + Vector2i(dx, dy)
					if q.x < 0 or q.y < 0 or q.x >= fw or q.y >= fh:
						continue
					var px := img.get_pixel(i * fw + q.x, y0 + q.y)
					if px.a8 > M7.OPAQUE and not M7.is_flash_px(px.r8, px.g8, px.b8) and dx * dx + dy * dy < best:
						best = dx * dx + dy * dy
						g = Vector2(q)
			worst = maxf(worst, p.distance_to(g))
		gaps.append(snappedf(worst, 0.1) if cols > 0 else 999.0)
	return gaps


## The shipped table (assets/art/muzzle7.json) against the shipped sheet: in all 8 facings, rows 2 and 4 included,
## the VTOL's shot starts within 1 px of the gun's end as every fire12 column draws it.
func test_vtol_shipped_point_within_1px_of_the_drawn_gun() -> void:
	var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(VTOL, {})
	var t7: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/muzzle7.json")) as Dictionary).get("u", {})
	if not check(not spec.is_empty() and t7.has(VTOL) and (spec.frames as Array).has("fire12_0"), "VTOL sheet with fire12 columns and table row present"):
		return
	var gaps := _vtol_fire12_gaps(t7[VTOL].p.stand)
	print("ART12Z vtol shipped point to fire12 gun end (px) %s" % str(gaps))
	check(gaps.max() <= 1.0, "VTOL shipped muzzle point within 1 px of the drawn gun in all 8 facings: %s" % str(gaps))


## The measuring code itself (muzzle7.gd measure_unit + model_tips) on the shipped sheet: it must give the shipped
## rows, and those rows must sit within 1 px of the drawn gun. A change to muzzle7.gd that moves the VTOL's point fails
## here even when muzzle7.json is not regenerated.
func test_vtol_measuring_code_gives_the_shipped_point() -> void:
	var M7 = load("res://tools/art/muzzle7.gd")
	var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(VTOL, {})
	var t7: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/muzzle7.json")) as Dictionary).get("u", {})
	if not check(not spec.is_empty() and t7.has(VTOL), "VTOL sheet and table row present"):
		return
	var m: Dictionary = M7.measure_unit(spec)
	M7.model_tips(VTOL, spec, m)
	var st: Array = m.p.get("stand", [])
	if not check(st.size() == 8, "measure_unit gives 8 standing rows for the VTOL"):
		return
	var gaps := _vtol_fire12_gaps(st)
	print("ART12Z vtol measured point to fire12 gun end (px) %s codes=%s" % [str(gaps), str(m.s.get("stand", ""))])
	var same := true
	for r in 8:
		var a: Array = st[r]
		var b: Array = t7[VTOL].p.stand[r]
		same = same and a.size() == b.size()
		for j in mini(a.size(), b.size()):
			same = same and int(a[j][0]) == int(b[j][0]) and int(a[j][1]) == int(b[j][1])
	check(same, "measured VTOL rows equal the shipped table: %s vs %s" % [str(st), str(t7[VTOL].p.stand)])
	check(String(m.s.stand).count("m") + String(m.s.stand).count("n") == 8, "every VTOL row comes from the model tip: %s" % String(m.s.stand))
	check(gaps.max() <= 1.0, "measured VTOL point within 1 px of the drawn gun in all 8 facings: %s" % str(gaps))
