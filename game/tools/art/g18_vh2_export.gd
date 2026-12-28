extends RefCounted
## G18 Vhessar v2: dump a built scene (M.part list, world metres) as text for the smooth concept renderer
## (tools/art/vh2r/vh2r.c). One line per face / decal:
##   F part mat team r g b nx ny nz x y z x y z ...   (mat: 0 plain, 1 skin, 2 metal, 3 cloth, 4 glow, 5 belly, 6 bone)
##   L r g b nx ny nz x y z x y z                      (decal line; n = 0 0 0: no facing cull)
##   P r g b nx ny nz x y z ...                        (decal polygon)
##   X r g b nx ny nz x y z                            (decal pixel)
## The sprite pipeline (render_z, flat 5-tone) is untouched: concept sheets and sprites share the same geometry.
const K = preload("res://tools/art/g18_vh2_kit.gd")


static func _mat(c: Color, glass: bool) -> int:
	if glass:
		return 4
	for s: Color in [K.BELLY, K.BELLY.darkened(0.12), K.BELLY_P]:
		if _near(c, s):
			return 5
	for s: Color in [K.GREEN, K.GREEN_D, K.GREEN_L, K.BAND, K.SKIN_K, K.SKIN_D2]:
		if _near(c, s):
			return 1
	for s: Color in [K.BRONZE, K.BRONZE_L, K.ALLOY, K.ALLOY_L, K.VERD, K.ALLOY_K]:
		if _near(c, s):
			return 2
	for s: Color in [K.ROBE, K.ROBE_L, K.LEATHER, K.CLOTH]:
		if _near(c, s):
			return 3
	for s: Color in [K.BONE, K.BONE_D, K.FANG, K.BONE_Y, K.BONE_S]:
		if _near(c, s):
			return 6
	for s: Color in [K.ACID, K.ACID_D, K.CRYSTAL]:
		if _near(c, s):
			return 4
	return 0


static func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.012 and absf(a.g - b.g) < 0.012 and absf(a.b - b.b) < 0.012


static func _c(c: Color) -> String:
	return "%d %d %d" % [int(round(c.r * 255.0)), int(round(c.g * 255.0)), int(round(c.b * 255.0))]


static func _v(w: Vector3) -> String:
	return "%.4f %.4f %.4f" % [w.x, w.y, w.z]


static func dump(S: Array, path: String) -> int:
	var f := FileAccess.open(path, FileAccess.WRITE)
	var nf := 0
	for pi in S.size():
		var pt: Dictionary = S[pi]
		if pt.has("draw") or float(pt.layer) < 0.0:
			continue
		for fc in pt.f:
			var base: Color = (fc.rp as Array)[2]
			var line := "F %d %d %d %s %s" % [pi, _mat(base, bool(fc.glass)), 1 if fc.team else 0, _c(base), _v(fc.n)]
			for q in fc.w:
				line += " " + _v(q)
			f.store_line(line)
			nf += 1
		for d in pt.dec:
			match String(d.k):
				"line":
					f.store_line("L %s %s %s %s" % [_c(d.col), _v(d.n), _v(d.a), _v(d.b)])
				"px":
					f.store_line("X %s %s %s" % [_c(d.col), _v(d.n), _v(d.a)])
				"poly":
					var l2 := "P %s %s" % [_c(d.col), _v(d.n)]
					for q in d.w:
						l2 += " " + _v(q)
					f.store_line(l2)
	f.close()
	return nf
