extends RefCounted
## G13: reads a picture of the game from its res:// path, from source and in an exported game.
## From source the PNG lies on the disk. An exported game holds only the imported copy (.ctex) and a small text file (.import) that names it,
## so neither Image.load_from_file nor ProjectSettings.globalize_path finds anything there.
## The pixels are read from the file itself, never through load(): a worker thread that takes them from a texture waits for the main thread,
## and an exported game hung for ever when the main thread waited for that worker (2026-12-28). Safe on every thread, keeps nothing.

const CTEX_HEAD := 56       # "GST2", version, size, flags, limit, 3 spare, then kind, size, mipmaps, format, length of the picture


static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or _packed(path) != ""


## The picture with the format of its PNG, null when there is none.
static func image(path: String) -> Image:
	if FileAccess.file_exists(path):
		return _decode(FileAccess.get_file_as_bytes(path))
	var b := FileAccess.get_file_as_bytes(_packed(path)) if _packed(path) != "" else PackedByteArray()
	if not _whole(b):
		return null
	var img := _decode(b.slice(CTEX_HEAD, CTEX_HEAD + b.decode_u32(CTEX_HEAD - 4)))
	if img != null and img.get_format() != b.decode_u32(48):   # the import keeps a grey picture as grey
		img.convert(b.decode_u32(48))
	return img


## Its size without decoding it, (0, 0) when there is none.
static func size(path: String) -> Vector2i:
	var raw := FileAccess.file_exists(path)
	var f := FileAccess.open(path if raw else _packed(path), FileAccess.READ)
	if f == null:
		return Vector2i.ZERO
	var b := f.get_buffer(CTEX_HEAD)
	if not raw:
		return Vector2i(b.decode_u16(40), b.decode_u16(42)) if _whole(b) else Vector2i.ZERO
	return Vector2i(b[18] << 8 | b[19], b[22] << 8 | b[23]) if b.size() == CTEX_HEAD and b.slice(1, 4).get_string_from_ascii() == "PNG" else Vector2i.ZERO


## The imported copy of a picture, "" when it has none.
static func _packed(path: String) -> String:
	if not FileAccess.file_exists(path + ".import"):
		return ""
	for line in FileAccess.get_file_as_string(path + ".import").split("\n"):
		if line.begins_with("path=\""):
			return line.get_slice("\"", 1)
	return ""


## Is this an imported picture that holds a PNG (kind 1) or a lossless WebP (kind 2)?
static func _whole(b: PackedByteArray) -> bool:
	return b.size() >= CTEX_HEAD and b.slice(0, 4).get_string_from_ascii() == "GST2" and b.decode_u32(36) in [1, 2]


static func _decode(b: PackedByteArray) -> Image:
	var img := Image.new()
	var err := ERR_FILE_UNRECOGNIZED
	if b.size() > 12 and b[0] == 0x89:
		err = img.load_png_from_buffer(b)
	elif b.size() > 12 and b.slice(8, 12).get_string_from_ascii() == "WEBP":
		err = img.load_webp_from_buffer(b)
	elif b.size() > 12 and b[0] == 0xFF:
		err = img.load_jpg_from_buffer(b)
	return img if err == OK and not img.is_empty() else null
