extends "res://tests/test_base.gd"
## muzzle12b (G12 "Still not done", bullet 4): muzzle points of four rebuilt units.
## - x_patron_cas: the jet's model is lifted by ALT.cas (3.5 m) inside its model function, but g12_rb projects the
##   muzzle on the pose without that lift, so the shot point sat 19 px below the jet. The model entry now gives the
##   muzzle with the lift; every row of the table comes from the model tip, on the drawn missile.
## - g71_robot_mule, g7_a_strike_drone, g8_b_cargo_carrier: unarmed rebuilt units whose anim61.muzzle is the OLD
##   picture's point (g12_rb copies it and never reprojects a unit whose model has no weapon); muzzle7.gd no longer
##   takes it as a model tip, so every row is a point on the drawn sprite.
## - x_recovery_truck has the same model fault (its 3D model has no weapon), but the game gives it a pistol, so it
##   does fire: its rows are hand-set on the cab window (muzzle7.gd HAND_ROWS, muzzle12br).
## - muzzle12br: older units whose image-rule point is off the gun (amphib crawler, artillery node, OP tactical APC,
##   spider killer rows 0 and 2) take hand-set rows on the drawn gun.

const M7 = preload("res://tools/art/muzzle7.gd")
const RB = preload("res://tools/art/g12_rb.gd")
const XA = preload("res://tools/art/g12_rb_xair_models.gd")
const PATRON := "x_patron_cas"
const UNARMED := ["g71_robot_mule", "g7_a_strike_drone", "g8_b_cargo_carrier"]
## Hand-set gun points (px from the pivot), read by eye from the fire frame on a pixel grid. A copy, not M7.HAND_ROWS,
## so the test fails when the table is rebuilt without them.
const HAND := {
	"m_amphib_crawler": {0: [-11, -23], 1: [-4, -27], 2: [5, -25], 5: [4, -14], 6: [-6, -14]},
	"m_artillery_node": {0: [1, -29], 1: [-1, -30], 2: [-2, -30], 3: [-1, -30], 4: [2, -29], 5: [0, -29], 6: [-1, -29], 7: [0, -30]},
	"g7_b_op_tactical_apc": {0: [-9, -32], 1: [8, -31], 2: [16, -29], 3: [23, -24], 4: [16, -17], 5: [-9, -13], 6: [-21, -17], 7: [-24, -23]},
	"x_recovery_truck": {0: [6, -21], 1: [-7, -21], 2: [-11, -22], 3: [-11, -22], 4: [-16, -26], 5: [11, -27], 6: [13, -26], 7: [9, -22]},
	"a_cg_spider_killer": {0: [10, -8], 2: [-8, -8]},
}


func _spec(id: String) -> Dictionary:
	return ArtCatalog.manifest().get("vehicles", {}).get(id, {})


func _table(id: String) -> Dictionary:
	var t = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/muzzle7.json"))
	return (t.u as Dictionary).get(id, {}) if t is Dictionary else {}


## Distance (px) from point p (px from the pivot) to the nearest opaque pixel of `frame` in facing row r.
func _gap(spec: Dictionary, frame: String, r: int, p: Vector2) -> float:
	var img: Image = M7._rgba(ArtCatalog._image(String(spec.file)))
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var c := (spec.frames as Array).find(frame)
	if img == null or c < 0:
		return 1e9
	var q := p + Vector2(float(spec.pivot[0]), float(spec.pivot[1]))
	var y0 := ArtCatalog.unit_sheet_row(r, int(spec.get("facings", 8))) * fh
	var bd := 1e9
	for y in fh:
		for x in fw:
			if img.get_pixel(c * fw + x, y0 + y).a * 255.0 > M7.OPAQUE:
				bd = minf(bd, Vector2(x, y).distance_to(q))
	return bd


func test_patron_generator_projects_the_muzzle_on_the_drawn_jet() -> void:
	var spec := _spec(PATRON)
	var lb: Dictionary = RB.libs().get(PATRON, {})
	if not check(not spec.is_empty() and not lb.is_empty(), "Patron sheet and model entry present"):
		return
	var ctx: Dictionary = RB._ctx(PATRON, RB.base(PATRON), lb)
	var rows: Array = spec.anim61.muzzle
	var gaps: Array = []
	var same := true
	for r in 8:
		var sc: Array = RB._scene(ctx, r, {}, 1.0, Vector2.ZERO)
		var o := Vector2(float(rows[r][0]), float(rows[r][1]))
		# the projection's shape does not depend on the drawing origin: compare row-to-row steps from row 0
		var q: Vector2 = RB._pt(sc[1], float(sc[2]), Vector2.ZERO, ctx.u.muzzle)
		var q0: Vector2 = RB._pt(RB._scene(ctx, 0, {}, 1.0, Vector2.ZERO)[1], float(sc[2]), Vector2.ZERO, ctx.u.muzzle)
		var d := (q - q0).round() - (o - Vector2(float(rows[0][0]), float(rows[0][1])))
		same = same and d.length() <= 1.5   # each side rounded on its own
		var g := 1e9
		for f in ["fire", "fire12_0", "fire12_1"]:
			g = minf(g, _gap(spec, f, r, o))
		gaps.append(snappedf(g, 0.1))
	# the model is drawn lifted by ALT.cas inside its model function; the muzzle must carry that lift on top of the
	# firing missile's height on its pylon (z 1.3), or the projected point falls 19 px below the jet
	var mz: Vector3 = ctx.u.muzzle
	check(absf(mz.z - float(XA.ALT["cas"]) - 1.3) < 0.05, "Patron muzzle z %.2f = missile height 1.3 + ALT.cas %.2f" % [mz.z, float(XA.ALT["cas"])])
	print("MUZZLE12B patron model point to drawn jet (px) %s" % str(gaps))
	check(same, "shipped anim61.muzzle rows follow the model entry's muzzle point")
	check(gaps.max() <= 1.0, "Patron model point on the drawn jet in all 8 facings: %s" % str(gaps))


func test_patron_table_rows_all_from_the_model_tip() -> void:
	var t := _table(PATRON)
	var spec := _spec(PATRON)
	if not check(t.has("p") and not spec.is_empty(), "Patron table row present"):
		return
	check_eq(String(t.s.stand), "mmmmmmmm", "every Patron row comes from the model tip")
	var gaps: Array = []
	for r in 8:
		var a: Array = t.p.stand[r][0]
		var m: Array = spec.anim61.muzzle[r]
		gaps.append(Vector2(float(a[0]), float(a[1])).distance_to(Vector2(float(m[0]), float(m[1]))))
		check(_gap(spec, "fire", r, Vector2(float(a[0]), float(a[1]))) <= 0.0, "Patron row %d on a drawn pixel" % r)
	print("MUZZLE12B patron table point to model tip (px) %s" % str(gaps))
	check(gaps.max() <= 2.9, "table points within the 2 px snap of the model tip: %s" % str(gaps))


func test_unarmed_rebuilt_units_take_no_old_picture_point() -> void:
	for id in UNARMED:
		var spec := _spec(id)
		if not check(not spec.is_empty() and spec.has("rebuilt12"), "%s is a rebuilt unit" % id):
			continue
		check_eq(String(spec.get("anim12", {}).get("weapon", "")), "none", "%s is unarmed in its model" % id)
		check(M7.model_rows(id, spec).is_empty(), "%s: the old picture's anim61.muzzle is not used as a model tip" % id)
		var t := _table(id)
		if not check(t.has("p"), "%s table row present" % id):
			continue
		var stand: Array = t.p.stand
		var gaps: Array = []
		for r in 8:
			var g := 1e9
			for b in stand[r]:
				g = minf(g, _gap(spec, "fire", r, Vector2(float(b[0]), float(b[1]))))
			gaps.append(snappedf(g, 0.1))
		print("MUZZLE12B %s table point to drawn sprite (px) %s codes=%s" % [id, str(gaps), String(t.s.stand)])
		check(gaps.max() <= 0.0, "%s: every row on the drawn sprite: %s" % [id, str(gaps)])
		check(String(t.s.stand).count("m") == 0, "%s: no row from a model tip" % id)


## muzzle12br: the image rule misses the gun in these rows (hull end, lamp, leg tip); the table now holds the hand-set
## point on the drawn gun in each of them, snapped to a drawn pixel. Fails when the table is rebuilt without them.
func test_hand_rows_on_the_drawn_gun() -> void:
	check_eq(String(Content.unit("x_recovery_truck").get("weapon", "")), "pistol", "the recovery truck fires a pistol")
	for id in HAND:
		var spec := _spec(id)
		var t := _table(id)
		if not check(not spec.is_empty() and t.has("p"), "%s sheet and table row present" % id):
			continue
		# the image rule alone (no hand rows) is more than 4 px from the gun in every listed row
		var m: Dictionary = M7.measure_unit(spec)
		M7.model_tips(id, spec, m)
		var code := String(t.s.stand)
		var gaps: Array = []
		var rule: Array = []
		for r in HAND[id]:
			var h := Vector2(float(HAND[id][r][0]), float(HAND[id][r][1]))
			var a: Array = t.p.stand[r][0]
			var g := Vector2(float(a[0]), float(a[1])).distance_to(h)
			gaps.append(snappedf(g, 0.1))
			var rd := 1e9
			for b in m.p.stand[r]:
				rd = minf(rd, Vector2(float(b[0]), float(b[1])).distance_to(h))
			rule.append(snappedf(rd, 0.1))
			check(g <= 2.9, "%s row %d: table point %s within the 2 px snap of the gun point %s" % [id, r, str(a), str(h)])
			check(code[r] == "h" or code[r] == "n", "%s row %d is a hand-set row (code %s)" % [id, r, code[r]])
			check(_gap(spec, "fire", r, Vector2(float(a[0]), float(a[1]))) <= 0.0, "%s row %d on a drawn pixel" % [id, r])
			check(rd > 4.0, "%s row %d: the image rule alone misses the gun (%.1f px)" % [id, r, rd])
		print("MUZZLE12B %s hand rows %s: table to gun point (px) %s, image rule to gun point (px) %s codes=%s" % [id, str(HAND[id].keys()), str(gaps), str(rule), code])
