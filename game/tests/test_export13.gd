extends "res://tests/test_base.gd"
## End of G13: the game reads its files in a way that also works in an exported game, where a picture has no PNG on the disk.

const AF = preload("res://presentation/art/art_file13.gd")
const ArtCat = preload("res://presentation/art/art_catalog.gd")
# The only lines that may read a picture or a folder from the disk: tools of the developers, never part of a match.
const FREE := ["presentation/art/art_catalog.gd|return Image.load_from_file(p)", "presentation/editor/editor_demo.gd", "sim/ai/doctrine/doc_demo.gd"]
const IMPORTED := ["png", "webp", "jpg", "wav", "ttf", "import", "uid", "gd", "tscn", "gdshader"]   # packed by the engine itself


func _files(dir: String, out: Array) -> Array:
	for f in DirAccess.get_files_at(dir):
		out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_files(dir + "/" + d, out)
	return out


## The text of a line without its comment.
static func _code(line: String) -> String:
	return line if line.find("#") < 0 else line.substr(0, line.find("#"))


func test_no_picture_is_read_from_the_disk() -> void:
	var seen := 0
	for f in _files("res://presentation", []) + _files("res://sim", []):
		if not f.ends_with(".gd"):
			continue
		seen += 1
		for line in FileAccess.get_file_as_string(f).split("\n"):
			var c := _code(line)
			var bad := c.contains("load_from_file(") or (c.contains("globalize_path(") and (c.contains("\"res://") or c.contains("DIR %") or c.contains("ART +") or c.contains("DIR + \"")))
			if bad and not FREE.any(func(x): return f.ends_with(x.get_slice("|", 0)) and (not x.contains("|") or c.contains(x.get_slice("|", 1)))):
				check(false, "%s reads from the disk, an exported game finds nothing there: %s" % [f, line.strip_edges()])
	check(seen > 400, "the source was searched (%d files)" % seen)


func test_every_kind_of_file_is_packed() -> void:
	var cfg := ConfigFile.new()
	check_eq(cfg.load("res://export_presets.cfg"), OK, "the export settings can be read")
	var inc: Array = Array(String(cfg.get_value("preset.0", "include_filter", "")).split(",")).map(func(s): return s.strip_edges())
	var exc: Array = Array(String(cfg.get_value("preset.0", "exclude_filter", "")).split(",")).map(func(s): return s.strip_edges())
	var kinds := {}
	for root in ["res://assets", "res://content", "res://content13"]:
		for f in _files(root, []):
			kinds[f.get_extension().to_lower()] = f
		check(not exc.has(root.trim_prefix("res://") + "/*"), root + " is not left out")
	kinds.erase("len")   # notes of the art tools; the game reads the length from the manifests
	kinds.erase("md")
	for k in kinds:
		check(IMPORTED.has(k) or inc.has("*." + k), "files like %s are not in the exported game" % kinds[k])
	check(kinds.has("bin") and kinds.has("json") and kinds.has("airpack") and kinds.has("cut"), "the kinds that are read raw were found")


## The Hive counts its catalogue by the pictures that exist: in an exported game only the import file beside each is there.
func test_the_hive_finds_its_pictures_when_packed() -> void:
	var src := FileAccess.get_file_as_string("res://sim/systems/hive9.gd")
	var body := src.substr(src.find("static func catalog_count("), 1500)
	check(body.contains("file_exists(art + \".import\")"), "the packed form counts too")
	check(preload("res://sim/systems/hive9.gd").catalog_count() > 0, "pictures from source are counted")


## A picture as the export packs it: the head of an imported texture, then the lossless picture.
func _pack(path: String, img: Image, png: bool) -> void:
	var body := img.save_png_to_buffer() if png else img.save_webp_to_buffer(false)
	var b := PackedByteArray()
	b.resize(AF.CTEX_HEAD)
	for i in 4:
		b[i] = "GST2".unicode_at(i)
	b.encode_u32(4, 1)
	b.encode_u32(36, 1 if png else 2)
	b.encode_u16(40, img.get_width())
	b.encode_u16(42, img.get_height())
	b.encode_u32(48, img.get_format())
	b.encode_u32(52, body.size())
	var f := FileAccess.open(path + ".ctex", FileAccess.WRITE)
	f.store_buffer(b + body)
	f.close()
	f = FileAccess.open(path + ".import", FileAccess.WRITE)
	f.store_string("[remap]\n\nimporter=\"texture\"\npath=\"%s.ctex\"\n" % path)
	f.close()


func test_a_packed_picture_is_read_like_the_png() -> void:
	var dir := OS.get_temp_dir().path_join("aomw_export13_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var n := 0
	for fmt in [Image.FORMAT_RGBA8, Image.FORMAT_RGB8, Image.FORMAT_L8]:
		for png in [false, true]:
			var img := Image.create_empty(37, 21, false, Image.FORMAT_RGBA8)
			for y in 21:
				for x in 37:
					img.set_pixel(x, y, Color8(x * 6, y * 11, (x * y) % 251, 255 if fmt != Image.FORMAT_RGBA8 else 90 + x))
			img.convert(fmt)
			var p := dir.path_join("p%d_%s.png" % [fmt, png])
			_pack(p, img, png)
			check(not FileAccess.file_exists(p) and AF.exists(p), "there is no PNG, only the packed picture")
			check_eq(AF.size(p), Vector2i(37, 21), "its size")
			for back in [AF.image(p), ArtCat._raw_image(p)]:
				check(back != null and back.get_format() == fmt and back.get_data() == img.get_data(), "the same pixels and format (%d, %s)" % [fmt, png])
			n += 1
	check_eq(n, 6, "six packed pictures")
	check_eq(AF.image(dir + "/none.png"), null, "a missing picture is null")
	check(not AF.exists(dir + "/none.png") and AF.size(dir + "/none.png") == Vector2i.ZERO, "a missing picture has no size")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


func test_from_source_the_png_is_read() -> void:
	for f in ["g13_portal/icons/", "g13_life/residents/plan/", "g13_life/residents/depth/", "g13_carrier/"]:
		for n in DirAccess.get_files_at("res://assets/art/" + f):
			if n.ends_with(".png"):
				var p: String = "res://assets/art/" + f + n
				var want := Image.load_from_file(ProjectSettings.globalize_path(p))
				var got := AF.image(p)
				check(got != null and got.get_format() == want.get_format() and got.get_data() == want.get_data(), p + " is read as before")
				check_eq(AF.size(p), want.get_size(), p + " size")
				break


## A worker that takes pixels from a texture waits for the main thread; the reader must never load one.
func test_the_reader_never_loads_a_texture() -> void:
	for line in FileAccess.get_file_as_string("res://presentation/art/art_file13.gd").split("\n"):
		var c := _code(line)
		check(not c.contains("ResourceLoader") and not c.contains(" load(") and not c.contains("get_image("), "no texture: " + line)
	var cat := FileAccess.get_file_as_string("res://presentation/art/art_catalog.gd")
	var body := cat.substr(cat.find("static func decode("), 500)
	check(body.find("ArtFile13.exists(p)") > 0 and body.find("ArtFile13.exists(p)") < body.find("ResourceLoader"), "the catalogue asks the reader first")
