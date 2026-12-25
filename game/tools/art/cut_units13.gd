extends SceneTree
## Writes the .cut files of the very large unit sheets (presentation/art/cut13.gd says what they are and why).
##   godot --headless --path . -s res://tools/art/cut_units13.gd            all of Cut13.DEFS
##   ... -- a_juggernaut                                                     one
## Run it again after such a sheet or its mask was drawn again: test_unit_frames13 fails until then. The cells are the ones BatchArt cut out of
## the sheet before (its own layout), so the game shows the same pixels.

const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const Comp13 = preload("res://presentation/art/composite13.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const Cut13 = preload("res://presentation/art/cut13.gd")


func _initialize() -> void:
	ArtCatalog.load_all()
	Comp13.open()
	var only := OS.get_cmdline_user_args()
	for def in Cut13.DEFS:
		if only.is_empty() or only.has(def):
			cut(def)
	quit()


func cut(def: String) -> void:
	var s: Dictionary = BatchArt.new()._unit_spec(def)
	var out := {"def": def, "src": {}, "k": {}}
	var blobs: Array = []
	var at := 0
	for k in [1, 2]:
		var sp: Dictionary = s if k == 1 else BatchArt.hd_spec(s)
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
			var team := _team(mask, p[1], img.get_size())
			var pic := img.save_webp_to_buffer(false)
			var h := HashingContext.new()
			h.start(HashingContext.HASH_MD5)
			h.update(img.get_data())
			if not team.is_empty():
				h.update(team)
			h.update(var_to_bytes(p[2]))
			var key := h.finish().hex_encode()
			if seen.has(key):
				cols.append({"same": seen[key]})
				continue
			seen[key] = i
			var tz := team.compress(FileAccess.COMPRESSION_ZSTD) if not team.is_empty() else PackedByteArray()
			cols.append({"w": img.get_width(), "h": img.get_height(), "cells": p[2], "pic": [at, pic.size()], "team": [at + pic.size(), tz.size(), team.size()]})
			blobs.append(pic)
			blobs.append(tz)
			at += pic.size() + tz.size()
		out.k[str(k)] = {"cols": cols}
		print("CUT %s x%d: %d frames, %d different" % [def, k, cols.size(), seen.size()])
	var idx := JSON.stringify(out).to_utf8_buffer()
	var f := FileAccess.open(Cut13.path_of(String(s.file)), FileAccess.WRITE)
	f.store_buffer("CUT1".to_ascii_buffer())
	f.store_32(idx.size())
	f.store_buffer(idx)
	for b in blobs:
		f.store_buffer(b)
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
		from.append([rc, pos[r]])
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


## The marked pixels of a picture as u32 indices, in order.
func _team(mask: Image, from: Array, size: Vector2i) -> PackedByteArray:
	if mask == null:
		return PackedByteArray()
	var m := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for p in from:
		m.blit_rect(mask, p[0], p[1])
	var d := m.get_data()
	var out := PackedInt32Array()
	for i in size.x * size.y:
		if d[i * 4 + 3] != 0:
			out.append(i)
	return out.to_byte_array()
