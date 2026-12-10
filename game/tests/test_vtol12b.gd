extends "res://tests/test_base.gd"
## vtol12b (G12 "Still not done", bullet 5, owner 2026-12-09: "fix everything left in the still not done list").
## QRF Insert VTOL (a_cg_qrf_vtol):
## 1. Side-on (sheet rows 3 and 7) the far rope no longer hangs straight behind the near one: it swings the other way
##    in the rotor wash and is drawn a little fainter (at game scale it still shows only as a faint fork near the hull).
## 2. The health bar follows the craft's drawn height in the higher drop hover (and the Medevac Hook's hoist hover):
##    EntityLayer.air_dy12, read by overlay_layer.gd _bar_pos12. The selection ring stays on the ground point.
## 3. The door gun was hidden under the wing in rows 3 and 7, so shots there started from the wing. Now a door gun in
##    each side door, low at the forward edge of the door, ahead of the wing; the camera-side gun fires. Its muzzle is
##    drawn in every row and the shipped muzzle point is that gun's tip.

const RV = preload("res://tools/art/g12_roster_models_veh.gd")
const VA = preload("res://presentation/view/veh_anim61.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const PIX = preload("res://tools/art/pix.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const VTOL := "a_cg_qrf_vtol"
const HOOK := "a_cg_medevac_hook"
const ROPE := Color8(40, 40, 36)


func _cell(k: int, a: Dictionary) -> Image:
	var cv = PIX.Canvas.new(200, 160)
	var o := Vector2(100, 108)
	var S: Array = []
	RV.vtol(S, M.pose(o, V7.row_yaw(k)), a)
	M.render_z(cv, S, o, 12)
	return cv.img


## y -> [x] of rope-coloured pixels (any opacity from 128 up) of a cell.
func _rope_xs(img: Image) -> Dictionary:
	var d := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a8 >= 128 and c.r8 == ROPE.r8 and c.g8 == ROPE.g8 and c.b8 == ROPE.b8:
				if not d.has(y):
					d[y] = []
				(d[y] as Array).append(x)
	return d


## 1. Side-on rows: the far rope parts from the near one (widest gap at the same screen height >= 4 px in every hold
## and slide frame; was 1 to 3 px in frames 6, 10 and 12) and is fainter. Fails when the far-rope swing is removed.
func test_far_rope_parts_from_the_near_rope_side_on() -> void:
	var ps: Array = RV.vtol_deploy12()
	var out: Array = []
	for k in [3, 7]:
		for f in [2, 3, 6, 10, 12]:
			var xs: Array = []
			for sd in [1.0, -1.0]:
				var a: Dictionary = (ps[f] as Dictionary).duplicate()
				a["only12"] = sd
				a.erase("men")
				a.erase("menr")
				xs.append(_rope_xs(_cell(k, a)))
			var lo0: int = (xs[0] as Dictionary).keys().max()
			var lo1: int = (xs[1] as Dictionary).keys().max()
			var far: Dictionary = xs[0] if lo0 < lo1 else xs[1]
			var near: Dictionary = xs[1] if lo0 < lo1 else xs[0]
			var gap := 0
			for y in far:
				if near.has(y):
					var g := 999
					for xf in far[y]:
						for xn in near[y]:
							g = mini(g, absi(int(xf) - int(xn)))
					gap = maxi(gap, g)
			out.append([k, f, gap])
			check(gap >= 4, "row %d frame %d: far rope parts from the near one (%d px)" % [k, f, gap])
	print("VTOL12B side-on rope gap [row, frame, px] %s" % str(out))
	# fainter: the far rope is drawn at FAR12_A, the near one solid
	var T3 := M.pose(Vector2(100, 108), V7.row_yaw(3))
	var far_sd := 1.0 if RV.rope12_far(T3, 1.0) else -1.0
	check(RV.FAR12_A < 0.9, "far rope opacity below solid (%.2f)" % RV.FAR12_A)
	var a2: Dictionary = (ps[2] as Dictionary).duplicate()
	a2["only12"] = far_sd
	var img := _cell(3, a2)
	var faint := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.r8 == ROPE.r8 and c.g8 == ROPE.g8 and c.b8 == ROPE.b8 and c.a8 >= 128 and c.a8 < 230:
				faint += 1
	check(faint >= 10, "row 3: the far rope's pixels are fainter (%d)" % faint)


## 1. Only side-on rows have a far rope (exactly one side in rows 3 and 7, none elsewhere): the other rows' ropes are
## drawn as before.
func test_far_rope_only_in_the_side_on_rows() -> void:
	var got: Array = []
	for k in 8:
		var T := M.pose(Vector2.ZERO, V7.row_yaw(k))
		var n := (1 if RV.rope12_far(T, 1.0) else 0) + (1 if RV.rope12_far(T, -1.0) else 0)
		got.append(n)
	check_eq(got, [0, 0, 0, 1, 0, 0, 0, 1], "far rope only in rows 3 and 7")


## 1 / 4. The shipped sheet carries the fainter far rope in rows 3 and 7 of the hold frames (regenerated).
func test_shipped_sheet_has_the_faint_far_rope() -> void:
	var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(VTOL, {})
	if not check(not spec.is_empty(), "VTOL sheet in the manifest"):
		return
	var img: Image = ArtCatalog._image(String(spec.file))
	if not check(img != null, "VTOL sheet loads"):
		return
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var names: Array = (spec.get("anim61", {}) as Dictionary).get("deploy12", [])
	if not check(names.size() == VA.DEPLOY12_N, "deploy12 frames listed"):
		return
	var j := (spec.frames as Array).find(String(names[2]))
	var out: Array = []
	for k in [3, 7]:
		var y0 := ArtCatalog.unit_sheet_row(k, 8) * fh
		var n := 0
		for y in fh:
			for x in fw:
				var c := img.get_pixel(j * fw + x, y0 + y)
				if c.r8 == ROPE.r8 and c.g8 == ROPE.g8 and c.b8 == ROPE.b8 and c.a8 >= 128 and c.a8 < 230:
					n += 1
		out.append(n)
		check(n >= 10, "sheet row %d hold frame: faint far rope drawn (%d px)" % [k, n])
	print("VTOL12B shipped faint far-rope px rows 3, 7: %s" % str(out))


## 3. In every sheet row the firing door gun (the camera-side one) is drawn at its muzzle: at least 3 gun pixels and
## one within 2 px of the muzzle. Fails with the gun back under the wing (x 0.35: rows 3 and 7 draw no gun pixel).
func test_firing_door_gun_drawn_in_every_row() -> void:
	var out: Array = []
	for k in 8:
		var T := M.pose(Vector2(100, 108), V7.row_yaw(k))
		var fr := RV.vgun12_fire_right(T)
		RV.VGUN12_ONLY = 2
		var b := _cell(k, {"spin_off": true})
		RV.VGUN12_ONLY = -1 if fr else 1
		var a := _cell(k, {"spin_off": true})
		RV.VGUN12_ONLY = 0
		var tp := M.scr(T, Vector3(RV.VGUN12_T.x, RV.VGUN12_T.y * (-1.0 if fr else 1.0), RV.VGUN12_T.z))
		var n := 0
		var d := 999.0
		for y in 160:
			for x in 200:
				if a.get_pixel(x, y) != b.get_pixel(x, y):
					n += 1
					d = minf(d, tp.distance_to(Vector2(x, y)))
		out.append([k, "R" if fr else "L", n, snappedf(d, 0.1)])
		check(n >= 3 and d <= 2.0, "row %d: the firing gun is drawn at its muzzle (%d px, %.1f px away)" % [k, n, d])
	print("VTOL12B firing gun per row [row, side, gun px, muzzle to gun px] %s" % str(out))


## 3. The camera-side gun fires: left in rows 0, 5, 6, 7, right in rows 1 to 4 (the measured visible one).
func test_camera_side_gun_fires() -> void:
	var got: Array = []
	for k in 8:
		got.append(1 if RV.vgun12_fire_right(M.pose(Vector2.ZERO, V7.row_yaw(k))) else 0)
	check_eq(got, [0, 1, 1, 1, 1, 0, 0, 0], "right gun fires in rows 1-4")


## 3 / 4. The shipped muzzle table is the firing gun's tip: muzzle7.json stand point within 1.5 px of the model tip in
## muzzle12_model.json in every row, and the model tip there is the camera-side gun's (one barrel a row).
func test_shipped_muzzle_point_is_the_firing_gun() -> void:
	var t7: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/muzzle7.json")) as Dictionary).get("u", {})
	var mu: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/muzzle12_model.json")) as Dictionary).get("u", {})
	if not check(t7.has(VTOL) and mu.has(VTOL), "VTOL in both muzzle tables"):
		return
	var st: Array = t7[VTOL].p.stand
	var out: Array = []
	for r in 8:
		check_eq((mu[VTOL][r] as Array).size(), 1, "row %d: one firing barrel in the model" % r)
		var m: Array = mu[VTOL][r][0]
		var p: Array = st[r][0]
		var dd := Vector2(float(m[0]), float(m[1])).distance_to(Vector2(float(p[0]), float(p[1])))
		out.append(snappedf(dd, 0.1))
		check(dd <= 1.5, "row %d: shipped point %s on the firing gun's tip %s" % [r, str(p), str(m)])
	print("VTOL12B shipped point to model tip (px) %s" % str(out))
	# rows 3 and 7: the tip is the right / left door gun's, not the wing (vtolfix12 left them on the wing: -4,-26 / 4,-3)
	check(Vector2(float(st[3][0][0]), float(st[3][0][1])).distance_to(Vector2(-4, -26)) > 4.0, "row 3 point moved off the wing")
	check(Vector2(float(st[7][0][0]), float(st[7][0][1])).distance_to(Vector2(4, -3)) > 4.0, "row 7 point moved off the wing")


## 2. The layer publishes how much higher than its normal flight height a craft is drawn: the VTOL mid-drop and the
## Hook mid-hoist about -14.7 px; nothing for a craft with no drop or hoist. Fails when the air_dy12 lines in
## EntityLayer._refresh are removed.
func test_layer_publishes_the_hover_offset() -> void:
	var HT = load("res://tests/test_hookhoist12.gd")
	var RT = load("res://tests/test_vtolrope12.gd")
	var h = HT.new()
	var rt = RT.new()
	var res: Array = []
	for k in [1, 3, 7]:
		var L: Array = h.one_unit_layer(VTOL, k)
		if not check(not L.is_empty(), "VTOL layer"):
			return
		var el = L[0]
		var id := int(L[6])
		var tk := int(L[5])
		var g0: Dictionary = ((L[2] as Dictionary).get("g7u", {}) as Dictionary).duplicate(true)
		HT.rotor_tops(el, L[1], L[2], L[3], L[4], g0, tk, 10.0)
		var none: bool = not (el.air_dy12 as Dictionary).has(id)
		var g7 := g0.duplicate(true)
		g7[id] = {"rope12": rt._r12("drop", tk - 30, tk + 6, 2, 4)}
		HT.rotor_tops(el, L[1], L[2], L[3], L[4] | RenderSnap.FLAG_UNLOAD, g7, tk, 10.0)
		var dy := float((el.air_dy12 as Dictionary).get(id, 0.0))
		res.append([k, none, snappedf(dy, 0.1)])
		check(none, "facing %d: no offset at the normal flight height" % k)
		check(absf(dy + VA.DEPLOY12_HZ_PX) <= 1.0, "facing %d: mid-drop the craft is drawn %.1f px higher (%.1f)" % [k, VA.DEPLOY12_HZ_PX, -dy])
		VA.forget(id)
		(el as Node).free()
	var L2: Array = h.one_unit_layer(HOOK, 3)
	if check(not L2.is_empty(), "Hook layer"):
		var g7h: Dictionary = ((L2[2] as Dictionary).get("g7u", {}) as Dictionary).duplicate(true)
		g7h[int(L2[6])] = {"hoist12": HT._entry(int(L2[5]) - 70)}
		HT.rotor_tops(L2[0], L2[1], L2[2], L2[3], L2[4], g7h, int(L2[5]), 10.0)
		var dh := float((L2[0].air_dy12 as Dictionary).get(int(L2[6]), 0.0))
		res.append(["hook", snappedf(dh, 0.1)])
		check(absf(dh + VA.HOIST12_HZ_PX) <= 1.0, "Hook mid-hoist: drawn %.1f px higher (%.1f)" % [VA.HOIST12_HZ_PX, -dh])
		(L2[0] as Node).free()
	print("VTOL12B hover offset [facing, none at normal height, px] %s" % str(res))
	if h is Node:
		h.free()
	if rt is Node:
		rt.free()


## 2 (vtol12br). The health bar of a craft in the higher drop / hoist hover moves up by the layer's offset, so it keeps
## its place over the craft; every other unit's bar is where it was. Drives overlay_layer.gd's _bar_pos12 (what
## _draw_bars draws at) with a stub layer. Fails when the offset is taken out of _bar_pos12 or its sign is wrong.
func test_overlay_bar_follows_the_hover() -> void:
	var OV = load("res://presentation/view/overlay_layer.gd")
	var st := GDScript.new()
	st.source_code = "extends RefCounted\nvar air_dy12 := {}\n"
	st.reload()
	var el = st.new()
	el.air_dy12[7] = -VA.DEPLOY12_HZ_PX
	var sp := Vector2(100, 200)
	var r := 1.1
	var flat: Vector2 = OV._bar_pos12(null, 7, sp, r)
	var other: Vector2 = OV._bar_pos12(el, 8, sp, r)
	var hov: Vector2 = OV._bar_pos12(el, 7, sp, r)
	print("VTOL12B bar y: no layer %.1f, other unit %.1f, craft mid-drop %.1f" % [flat.y, other.y, hov.y])
	check(absf(flat.y - (200.0 - 26.0 - r * 18.0)) < 0.01 and flat.x == 100.0, "bar at its usual place with no offset")
	check(other == flat, "a unit with no hover offset keeps its bar")
	check(absf(hov.y - (flat.y - VA.DEPLOY12_HZ_PX)) < 0.01 and hov.x == flat.x, "mid-drop the bar is %.1f px higher" % VA.DEPLOY12_HZ_PX)
	var src := FileAccess.get_file_as_string("res://presentation/view/overlay_layer.gd")
	var bars := src.substr(src.find("func _draw_bars"), src.find("func _bar_pos12") - src.find("func _draw_bars"))
	check(bars.contains("_bar(_bar_pos12(el, int(e.id), sp, r)"), "_draw_bars draws each unit bar at _bar_pos12")


## 2 (vtol12br). An aircraft's selection ring is a ground ring at its ground point, under the craft with its shadow; it
## never takes the 34 px flight lift, so it does not take the hover's extra height either (that lifted it 14.7 px off
## the ground, under neither the craft nor its shadow). Fails when _draw_rings reads air_dy12 again.
func test_overlay_ring_stays_on_the_ground() -> void:
	var src := FileAccess.get_file_as_string("res://presentation/view/overlay_layer.gd")
	var a := src.find("func _draw_rings")
	var rings := src.substr(a, src.find("\nfunc ", a + 10) - a)
	check(not rings.is_empty() and not rings.contains("air_dy12"), "the selection ring stays at the ground point")


## 3 / 4 (vtol12bc). The sheet's "fire" column shows the door gun's burst: muzzle7 takes the VTOL's muzzle point from
## that column and snaps it to a gun pixel beside the flash. With no flash drawn there (as before) it snapped to the
## outline, 1.4 px off the gun end in rows 2 and 5 (test_art12z). Fails when the "fire" branch in g12_roster.gd
## _aircraft is removed: the column then has no flash pixel near the muzzle in any row.
func test_fire_column_shows_the_door_gun_burst() -> void:
	var M7 = load("res://tools/art/muzzle7.gd")
	var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(VTOL, {})
	var mu: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/muzzle12_model.json")) as Dictionary).get("u", {})
	if not check(not spec.is_empty() and mu.has(VTOL) and (spec.frames as Array).has("fire"), "VTOL sheet with a fire column, model tips present"):
		return
	var img: Image = M7._rgba(ArtCatalog._image(String(spec.file)))
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var pv := Vector2i(int(spec.pivot[0]), int(spec.pivot[1]))
	var cf := (spec.frames as Array).find("fire")
	var per: Array = []
	for r in 8:
		var tip: Array = mu[VTOL][r][0]
		var c := Vector2i(int(tip[0]), int(tip[1])) + pv
		var y0 := ArtCatalog.unit_sheet_row(r, 8) * fh
		var n := 0
		for dy in range(-8, 9):
			for dx in range(-8, 9):
				var q := c + Vector2i(dx, dy)
				if q.x < 0 or q.y < 0 or q.x >= fw or q.y >= fh:
					continue
				var px := img.get_pixel(cf * fw + q.x, y0 + q.y)
				if px.a8 > M7.OPAQUE and M7.is_flash_px(px.r8, px.g8, px.b8):
					n += 1
		per.append(n)
	print("VTOL12B fire column flash px within 8 px of the muzzle per row %s" % str(per))
	check(per[2] > 0 and per[5] > 0, "rows 2 and 5: the fire column draws the burst at the muzzle: %s" % str(per))
	var rows := 0
	for n in per:
		rows += 1 if int(n) > 0 else 0
	check(rows >= 5, "the burst is drawn in at least 5 of the 8 rows (the side-on rows 3 and 7 point it at the camera): %s" % str(per))
