extends SceneTree
## Writes the .cut files of the very large unit sheets (presentation/art/cut13.gd says what they are and why).
##   godot --headless --path . -s res://tools/art/cut_units13.gd            every unit Cut13.takes
##   ... -- a_juggernaut                                                     one
##   ... -- --sheets=C:/some/folder a_juggernaut                             nothing is cut: its sheets as PNG files, put together from its .cut file
## Run it again after such a sheet or its mask was drawn again: test_unit_frames13 fails until then. The cells are the ones BatchArt cut out of
## the sheet before (its own layout), so the game shows the same pixels.
##
## Slice 7: the sheets of a unit marked "cut" (assets/art/g14_upgrade) do not stay beside the file: when every pixel comes back out of it
## (Cut13.sheet), the MD5 of the sheet's pixels goes into the manifest ("pixels", test_art_upgrade13) and the PNG files are deleted. They are
## made again by up14_run.gd from the models, or by --sheets from the .cut file.

const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const Cut13 = preload("res://presentation/art/cut13.gd")
const GROUP := "res://assets/art/g14_upgrade/"


func _initialize() -> void:
	ArtCatalog.load_all()
	if ResourceLoader.exists("res://presentation/art/composite13.gd"):   # slice 8: the strike group's art
		load("res://presentation/art/composite13.gd").open()
	# the smallest lossless WebP: a third less than with the engine's quick settings, and quicker to read (2026-12-28: 0.60 to 0.67 of the size)
	ProjectSettings.set_setting("rendering/textures/webp_compression/compression_method", 6)
	ProjectSettings.set_setting("rendering/textures/webp_compression/lossless_compression_factor", 100)
	var only: Array = []
	var to := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sheets="):
			to = a.trim_prefix("--sheets=")
		else:
			only.append(a)
	var bad := 0
	for def in ArtCatalog.manifest().vehicles:
		if not Cut13.takes(def) or not (only.is_empty() or only.has(def)):
			continue
		var files := sheets_of(def)
		if to != "":
			for f in files:
				bad += 0 if ArtCatalog.decode(f).save_png(to.path_join(String(f).get_file())) == OK else 1
		elif files.all(func(f): return FileAccess.file_exists(f)):
			cut(def)
			if String(files[0]).begins_with(GROUP):
				bad += drop(def, files)
		else:
			print("CUT %s: no new sheets" % def)
	print("CUT done bad=%d" % bad)
	quit(1 if bad > 0 else 0)


## The sheets of def that its .cut file stands for: both sizes, their masks, both of its turning layer.
func sheets_of(def: String) -> Array:
	var v: Dictionary = ArtCatalog.manifest().vehicles[def]
	var s12: Dictionary = BatchArt.new()._unit_spec(def).get("spin12", {})
	var out: Array = [v.file, v.mask, v.hd.file, v.hd.mask]
	if not s12.is_empty() and s12.hd_file != "":
		out.append_array([s12.file, s12.hd_file])
	return out.filter(func(f): return String(f) != "")


## Deletes the sheets of def when its file gives them back pixel for pixel. 1 when it does not: they stay.
func drop(def: String, files: Array) -> int:
	var md := {}
	for f in files:
		var img := ArtCatalog.decode(f)
		var back := Cut13.sheet(f)
		if back == null or back.get_size() != img.get_size() or back.get_data() != img.get_data():
			push_error("CUT %s: %s does not come back out of the .cut file" % [def, f])
			return 1
		md[String(f).trim_prefix(GROUP)] = pixels(img)
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GROUP + "manifest.json"))
	if not man.has("pixels"):
		man["pixels"] = {}
	for f in md:
		man.pixels[f] = md[f]
		(man.files as Dictionary).erase(f)
	var mf := FileAccess.open(GROUP + "manifest.json", FileAccess.WRITE)
	mf.store_string(JSON.stringify(man, "  ", true))
	mf.close()
	for f in files:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	return 0


static func pixels(img: Image) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(img.get_data())
	return "%dx%d %s" % [img.get_width(), img.get_height(), h.finish().hex_encode()]


func cut(def: String) -> void:
	var s: Dictionary = BatchArt.new()._unit_spec(def)
	var out := {"def": def, "edges": true, "src": {}, "k": {}, "fw": int(s.fw), "fh": int(s.fh), "pivot": [int(s.pivot.x), int(s.pivot.y)]}
	var blobs: Array = []              # [picture, its packed team list]; a cell names its number until the places are known
	for k in [1, 2]:
		var sp: Dictionary = s if k == 1 else BatchArt.hd_spec(s)
		if (sp.get("blk", {}) as Dictionary).is_empty():   # a sheet without movement columns (the dropship's loading pictures): all plain, none mirrored
			sp = sp.duplicate()
			sp["blk"] = {"b": int(sp.n), "keep": [], "mirror": 0, "swap": {}, "lut": PackedInt32Array(), "nb": 0}
		for f in [sp.file, sp.mask]:
			out.src[String(f).get_file()] = FileAccess.get_md5(f)
		var raw := ArtCatalog.decode(sp.file)
		var lay := BatchArt.pack_layout(raw, sp, BatchArt.IMG_W, BatchArt.HD_GAP if k == 2 else 0, 0 if k == 2 else -1)
		var pages := []
		for i in int(sp.n):
			pages.append(_page(raw, sp, lay, i, k))
		raw = null
		var mask := ArtCatalog.decode(sp.mask)   # after the sheet is let go: they are 322 MB each
		var cols := []
		var seen := {}
		for i in pages.size():
			var p: Array = pages[i]
			var img: Image = p[0]
			var h := HashingContext.new()
			h.start(HashingContext.HASH_MD5)
			h.update(img.get_data())
			var teams := {}                # place in the picture -> team list of that cell
			for q in p[1]:
				if not teams.has(q[1]):
					teams[q[1]] = _team(mask, q[0]) if k == 1 else _edges(q[2], mask, q[3])
					if not (teams[q[1]] as PackedByteArray).is_empty():
						h.update(teams[q[1]])
			h.update(var_to_bytes(p[2]))
			var key := h.finish().hex_encode()
			if seen.has(key):
				cols.append({"same": seen[key]})
				continue
			seen[key] = i
			var kept := {}                 # place in the picture -> its blob, shared by a mirrored heading
			for r in 8:
				var to: Vector2i = p[1][r][1]
				if not kept.has(to):
					var team: PackedByteArray = teams[to]
					var pic: Image = img.get_region(Rect2i(to, (p[1][r][0] as Rect2i).size)) if k == 1 else p[1][r][2]
					var tz := team.compress(FileAccess.COMPRESSION_ZSTD) if not team.is_empty() else PackedByteArray()
					var pad: Vector2i = p[1][r][0].position - p[1][r][3].position if k == 2 else Vector2i.ZERO
					kept[to] = [blobs.size(), 0, tz.size(), team.size(), pad.x, pad.y]
					blobs.append([pic, tz])
				(p[2][r] as Array).append_array(kept[to])
			cols.append({"w": img.get_width(), "h": img.get_height(), "cells": p[2]})
		out.k[str(k)] = {"cols": cols}
		var s12: Dictionary = s.get("spin12", {})
		if not s12.is_empty() and s12.hd_file != "":   # the turning layer: every cell on its own
			var sf := String(s12.file if k == 1 else s12.hd_file)
			out.src[sf.get_file()] = FileAccess.get_md5(sf)
			var img := ArtCatalog.decode(sf)
			var spin := []
			for i in int(s12.n):
				var cells := []
				for r in 8:
					var o := Vector2i(i * int(s12.fw) * k, r * int(s12.fh) * k)
					var ur := img.get_region(Rect2i(o, Vector2i(int(s12.fw), int(s12.fh)) * k)).get_used_rect()
					if ur.size.x <= 0:
						ur = Rect2i(0, 0, 1, 1)
					var big := ur.grow(4 if k == 2 else 0).intersection(Rect2i(Vector2i.ZERO, Vector2i(int(s12.fw), int(s12.fh)) * k))
					var one := img.get_region(Rect2i(o + big.position, big.size))
					if k == 2:
						one.fix_alpha_edges()
					cells.append([o.x + ur.position.x, o.y + ur.position.y, ur.size.x, ur.size.y,
						ur.position.x - s12.pivot.x * k, ur.position.y - s12.pivot.y * k, blobs.size(), 0, 0, 0,
						ur.position.x - big.position.x, ur.position.y - big.position.y])
					blobs.append([one, PackedByteArray()])
				spin.append({"cells": cells})
			out.k[str(k)]["spin"] = spin
		print("CUT %s x%d: %d frames, %d different" % [def, k, cols.size(), seen.size()])
	var packed: Array = []
	packed.resize(blobs.size())
	var job := WorkerThreadPool.add_group_task(func(i: int) -> void: packed[i] = _webp(blobs[i][0]), blobs.size(), 6, true)
	WorkerThreadPool.wait_for_group_task_completion(job)
	var place := PackedInt64Array([0])
	for i in blobs.size():
		place.append(place[i] + (packed[i] as PackedByteArray).size() + (blobs[i][1] as PackedByteArray).size())
	for k in out.k:
		for c in out.k[k].cols + out.k[k].get("spin", []):
			for a in c.get("cells", []):
				a[7] = (packed[a[6]] as PackedByteArray).size()
				a[6] = place[a[6]]
	var idx := var_to_bytes(out)
	var f := FileAccess.open(Cut13.path_of(String(s.file)), FileAccess.WRITE)
	f.store_buffer("CUT2".to_ascii_buffer())
	f.store_32(idx.size())
	f.store_buffer(idx)
	for i in blobs.size():
		f.store_buffer(packed[i])
		f.store_buffer(blobs[i][1])
	print("CUT %s: %d KB" % [def, f.get_position() / 1024])
	f.close()


## Frame i of the sheet: [picture, [[place in the sheet, place in the picture]], cells as in the index].
func _page(raw: Image, sp: Dictionary, lay: Dictionary, i: int, k: int) -> Array:
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var by := {}                       # image|x|y -> column * 8 + row it was cut from
	for key in lay.at:
		var a: Array = lay.at[key]
		by["%d|%d|%d" % [a[6], a[0], a[1]]] = int(key)
	var want := []                     # per heading [source rect in the sheet, old place, mirrored, dx, dy]
	for row in 8:
		var q := i * 8 + row
		var t: Vector2 = lay.tb[q]
		if t.x >= 0.0:
			var src := int(by["%d|%d|%d" % [lay.pg[q], int(t.x), int(t.y)]])
			var a: Array = lay.at[src]
			want.append([Rect2i((src / 8) * fw + int(a[2]), (src % 8) * fh + int(a[3]), int(a[4]), int(a[5])), Vector2i(t), lay.sz[q].x < 0.0, lay.off[q].x, lay.off[q].y])
		else:                            # a whole column of the normal sheet: its used part is enough
			if i >= int(lay.b):
				push_error("frame %d of %s is in no layout" % [i, sp.file])
			var ur := raw.get_region(Rect2i(i * fw, row * fh, fw, fh)).get_used_rect()
			if ur.size.x <= 0:
				ur = Rect2i(0, 0, 1, 1)
			want.append([Rect2i(Vector2i(i * fw, row * fh) + ur.position, ur.size), Vector2i(i * fw, row * fh) + ur.position, false,
				-sp.pivot.x + ur.position.x, -sp.pivot.y + ur.position.y])
	# shelves, highest first; every cell keeps its old place modulo 8, so the small mipmaps come out the same
	var order := range(8)
	order.sort_custom(func(x, y): return want[x][0].size.y > want[y][0].size.y or (want[x][0].size.y == want[y][0].size.y and x < y))
	var best := []
	var wide := 0
	for w in want:
		wide = maxi(wide, w[0].size.x)
	for limit in range(wide + 24, wide * 8 + 96, 24):   # the width that wastes least
		var got := _shelves(want, order, limit)
		if best.is_empty() or got[1].x * got[1].y < best[1].x * best[1].y:
			best = got
	var pos: Dictionary = best[0]
	var size: Vector2i = best[1]
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var cells := []
	var from := []
	for r in 8:
		var rc: Rect2i = want[r][0]
		img.blit_rect(raw, rc, pos[r])
		var big := rc.grow(4).intersection(Rect2i(rc.position / Vector2i(fw, fh) * Vector2i(fw, fh), Vector2i(fw, fh)))
		from.append([rc, pos[r], raw.get_region(big) if k == 2 else null, big])
		cells.append([pos[r].x, pos[r].y, -rc.size.x if want[r][2] else rc.size.x, rc.size.y, want[r][3], want[r][4]])
	return [img, from, cells]


## Places the cells on shelves not wider than limit: [{heading: place}, picture size].
func _shelves(want: Array, order: Array, limit: int) -> Array:
	var g := Cut13.GAP
	var pos := {}
	var x := g
	var y := g
	var sh := 0
	var size := Vector2i.ZERO
	for r in order:
		var rc: Rect2i = want[r][0]
		var same := order.filter(func(o): return pos.has(o) and want[o][0] == rc)   # a mirrored heading shares its cell
		if not same.is_empty():
			pos[r] = pos[same[0]]
			continue
		var old: Vector2i = want[r][1]
		var p := Vector2i(x + posmod(old.x - x, 8), y + posmod(old.y - y, 8))
		if x > g and p.x + rc.size.x + g > limit:
			y += sh + g
			sh = 0
			p = Vector2i(g + posmod(old.x - g, 8), y + posmod(old.y - y, 8))
		pos[r] = p
		x = p.x + rc.size.x + g
		sh = maxi(sh, p.y - y + rc.size.y)
		size = Vector2i(maxi(size.x, x), maxi(size.y, p.y + rc.size.y + g))
	return [pos, Vector2i((size.x + 7) & ~7, (size.y + 7) & ~7)]


## The marked pixels of cell rc of the mask as u32 indices into that cell, in order.
func _team(mask: Image, rc: Rect2i) -> PackedByteArray:
	if mask == null:
		return PackedByteArray()
	var d := mask.get_region(rc).get_data()
	var out := PackedInt32Array()
	for i in rc.size.x * rc.size.y:
		if d[i * 4 + 3] != 0:
			out.append(i)
	return out.to_byte_array()


## Fills the clear border of pic (a hi-def cell and 4 px round it; big = its place in the sheet) as the game did after tinting, and returns the
## team list for the filled picture: the marked pixels and the border pixels that took their colour from one.
func _edges(pic: Image, mask: Image, big: Rect2i) -> PackedByteArray:
	var marks := PackedInt32Array()
	var out := PackedInt32Array()
	if mask != null:
		var m := mask.get_region(big).get_data().to_int32_array()
		for i in m.size():
			if m[i] != 0:
				marks.append(i)
	var d := pic.get_data()
	pic.fix_alpha_edges()
	if marks.is_empty():
		return PackedByteArray()
	for i in marks:       # another colour on the marked pixels: what differs afterwards belongs to them
		d[i * 4] = d[i * 4] ^ 0x80
	var other := Image.create_from_data(pic.get_width(), pic.get_height(), false, Image.FORMAT_RGBA8, d)
	other.fix_alpha_edges()
	var a := pic.get_data().to_int32_array()
	var b := other.get_data().to_int32_array()
	for i in a.size():
		if a[i] != b[i]:
			out.append(i)
	return out.to_byte_array()


## Lossless, and the colours under clear pixels too.
func _webp(img: Image) -> PackedByteArray:
	var b := img.save_webp_to_buffer(false)
	var back := Image.new()
	back.load_webp_from_buffer(b)
	if back.get_format() != Image.FORMAT_RGBA8:
		back.convert(Image.FORMAT_RGBA8)
	if back.get_data() != img.get_data():
		push_error("a picture does not come back from WebP as it went in")
	return b
