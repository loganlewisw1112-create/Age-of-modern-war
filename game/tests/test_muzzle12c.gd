extends "res://tests/test_base.gd"
## muzzle12c (G12 "Still not done", board need 3919): the muzzle flash of five flying units was drawn under the aircraft.
## Each model is lifted by its flying height (ALT) inside its model function, but tools/art/g12_rb.gd projects the
## muzzle point and draws the fire-frame flash (_fx) on the unlifted pose. The muzzle z of each unit now carries the
## lift (as x_patron_cas does since muzzle12b), so the point and the flash sit on the drawn gun in every row.

const M7 = preload("res://tools/art/muzzle7.gd")
const RB = preload("res://tools/art/g12_rb.gd")
const XA = preload("res://tools/art/g12_rb_xair_models.gd")
## unit: [ALT key, gun height in the unlifted model (m)]
const UNITS := {
	"x_stealth_transport": ["tr", 1.25],
	"x_silent_rotor": ["sr", 0.92],
	"x_stealth_drone": ["sd", 0.28],
	"x_shock_drone": ["sh", 0.3],
	"x_recon_drone": ["rc", 0.17],
}
const FLASH := [Color8(255, 250, 214), Color8(255, 172, 62)]


func _spec(id: String) -> Dictionary:
	return ArtCatalog.manifest().get("vehicles", {}).get(id, {})


func _table(id: String) -> Dictionary:
	var t = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/muzzle7.json"))
	return (t.u as Dictionary).get(id, {}) if t is Dictionary else {}


func _is_flash(c: Color) -> bool:
	for f: Color in FLASH:
		if absf(c.r - f.r) < 0.01 and absf(c.g - f.g) < 0.01 and absf(c.b - f.b) < 0.01:
			return true
	return false


## For `frame` in facing row r: [px from p to the nearest drawn non-flash pixel, px from p to the flash centre (1e9 if
## the frame draws no flash)]. p is in px from the pivot.
func _gaps(spec: Dictionary, frame: String, r: int, p: Vector2) -> Array:
	var img: Image = M7._rgba(ArtCatalog._image(String(spec.file)))
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var c := (spec.frames as Array).find(frame)
	if img == null or c < 0:
		return [1e9, 1e9]
	var q := p + Vector2(float(spec.pivot[0]), float(spec.pivot[1]))
	var y0 := ArtCatalog.unit_sheet_row(r, int(spec.get("facings", 8))) * fh
	var body := 1e9
	var fs := Vector2.ZERO
	var fn := 0
	for y in fh:
		for x in fw:
			var px := img.get_pixel(c * fw + x, y0 + y)
			if px.a * 255.0 <= M7.OPAQUE:
				continue
			if _is_flash(px):
				fs += Vector2(x, y)
				fn += 1
			else:
				body = minf(body, Vector2(x, y).distance_to(q))
	return [body, (fs / fn).distance_to(q) if fn > 0 else 1e9]


func test_model_muzzle_carries_the_flying_height() -> void:
	for id in UNITS:
		var u: Dictionary = XA.UNITS.get(id, {})
		if not check(u.get("muzzle") is Vector3, "%s has a model muzzle" % id):
			continue
		var alt := float(XA.ALT[UNITS[id][0]])
		var z: float = (u.muzzle as Vector3).z
		check(absf(z - alt - float(UNITS[id][1])) < 0.01,
			"%s muzzle z %.2f = gun height %.2f + flying height %.2f" % [id, z, float(UNITS[id][1]), alt])


func test_shipped_point_and_flash_on_the_drawn_gun() -> void:
	for id in UNITS:
		var spec := _spec(id)
		var lb: Dictionary = RB.libs().get(id, {})
		if not check(not spec.is_empty() and spec.has("rebuilt12") and not lb.is_empty(), "%s sheet and model entry present" % id):
			continue
		var ctx: Dictionary = RB._ctx(id, RB.base(id), lb)
		var rows: Array = spec.anim61.muzzle
		var bodies: Array = []
		var flashes: Array = []
		var same := true
		for r in 8:
			var sc: Array = RB._scene(ctx, r, {}, 1.0, Vector2.ZERO)
			var o := Vector2(float(rows[r][0]), float(rows[r][1]))
			var q: Vector2 = RB._pt(sc[1], float(sc[2]), Vector2.ZERO, ctx.u.muzzle)
			# Absolute position from the pivot (not the offset from row 0), so a shift shared by all 8 rows, such as a
			# missing flying height, is caught (muzzle12cr, review rv9muzzle12c). Measured 0.5 px or less on the five.
			same = same and (q - o).length() <= 1.0
			var b := 0.0
			var f := 0.0
			for fr in spec.frames:
				if String(fr) != "fire" and not String(fr).begins_with("fire12_"):
					continue
				var g := _gaps(spec, String(fr), r, o)
				b = maxf(b, float(g[0]))
				if float(g[1]) < 1e8 or String(fr) == "fire":   # the last fire12 frames draw no flash; "fire" always does
					f = maxf(f, float(g[1]))
			bodies.append(snappedf(b, 0.1))
			flashes.append(snappedf(f, 0.1))
		print("MUZZLE12C %s point to drawn gun (px) %s, point to flash centre (px) %s" % [id, str(bodies), str(flashes)])
		check(same, "%s: shipped anim61.muzzle rows follow the model muzzle" % id)
		check(bodies.max() <= 1.5, "%s: point on the drawn aircraft in every fire frame of all 8 rows: %s" % [id, str(bodies)])
		check(flashes.max() <= 2.0, "%s: flash drawn at the point in every fire frame of all 8 rows: %s" % [id, str(flashes)])


func test_table_rows_on_the_gun() -> void:
	for id in UNITS:
		var t := _table(id)
		var spec := _spec(id)
		if not check(t.has("p") and not spec.is_empty(), "%s table row present" % id):
			continue
		var stand: Array = t.p.stand
		var gaps: Array = []
		for r in 8:
			var g := 1e9
			for bb in stand[r]:
				var gg := _gaps(spec, "fire", r, Vector2(float(bb[0]), float(bb[1])))
				g = minf(g, maxf(float(gg[0]), float(gg[1])))
			gaps.append(snappedf(g, 0.1))
		print("MUZZLE12C %s table point to gun and flash (px) %s codes=%s" % [id, str(gaps), String(t.s.stand)])
		check(gaps.max() <= 2.5, "%s: every table row on the drawn gun and its flash: %s" % [id, str(gaps)])
