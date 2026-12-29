extends RefCounted
## G13 slice 7: hands the finished drawing and checking code of the package kits (g13_packages.gd, g13_packages_check.gd) to the borer branches.
## Both files name their hull table and their kits in a constant, so the code is read, those names are put in, and it is compiled again:
## one code for both jobs, no second copy to keep in step. A line that is no longer found stops the run.
const HULL := "res://tools/art/g13_branches_hull.gd"
const KITS := "res://tools/art/g13_branches_kits.gd"
const DRAW := "user://g13_branches_draw.gd"
const CHECK := "user://g13_branches_check_core.gd"


static func _put(src: String, a: String, b: String) -> String:
	if src.count(a) != 1:
		push_error("BRANCHES_LIB_FAIL line found %d times: %s" % [src.count(a), a])
		OS.crash("BRANCHES_LIB_FAIL")
	return src.replace(a, b)


static func _save(path: String, src: String) -> GDScript:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(src)
	f.close()
	return ResourceLoader.load(path, "GDScript", ResourceLoader.CACHE_MODE_REPLACE)


static func draw() -> GDScript:
	var s := FileAccess.get_file_as_string("res://tools/art/g13_packages.gd")
	s = _put(s, "res://tools/art/g13_packages_hull.gd", HULL)
	s = _put(s, "res://tools/art/g13_packages_kits.gd", KITS)
	# pixels of the spinning cutter belong to nobody: no part and no shade on them
	s = _put(s, "return [cv, M._ids.duplicate(), at, size]", "return [cv, h.disc(M._ids.duplicate(), a, r, hk, at, size), at, size]")
	s = _put(s, "elif shade > 0.0 and (", "elif shade > 0.0 and ids[i] != H.DISC and (")
	s = _put(s, "if str(cols[ci][1]) != str(st):", "if str(cols[ci][1]) != str(st) or h.apart(cols[ci][0], a):")
	return _save(DRAW, s)


static func check() -> GDScript:
	draw()
	var s := FileAccess.get_file_as_string("res://tools/art/g13_packages_check.gd")
	s = _put(s, "res://tools/art/g13_packages.gd\")", DRAW + "\")")
	return _save(CHECK, s)
