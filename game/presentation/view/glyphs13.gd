extends RefCounted
## G13 slice 6 XG-02: draws the signs on a find (sim/systems/script13.gd). Reads only the answer of Script13.signs / Script13.text
## ({look, dir, words}), never a kind or an origin. Two sizes from the same strokes:
##   SMALL  5 x 7 px, half a metre wide and 0.7 m high at the floor's scale: cut stone, ribs, plates, rock and the face of a dig
##   LARGE  15 x 21 px: the card
## Four hands: scratch (thin, uneven), chisel (straight, dark on one side and lit on the other), groove (one smooth curve), hairline.
## A worn sign lacks a chipped piece; a worn curve lacks one end; worn hairlines are broken into even dashes. A lost sign is a pitted patch.
## picture() gives a flat image with a clear ground; wall() leans it onto one of the two walls the bunker view shows.

const Script13 = preload("res://sim/systems/script13.gd")

const SMALL := 1
const LARGE := 3
const SIZE := {SMALL: Vector2i(5, 7), LARGE: Vector2i(15, 21)}
## [shadow, cut, lit edge] on pale ground (cut stone, ribs, flowstone) and on dark ground (rock, black plates, the card).
const ON_PALE := {
	"scratch": [Color8(96, 82, 66), Color8(70, 58, 46), Color8(58, 48, 40)],
	"chisel": [Color8(66, 50, 32), Color8(96, 76, 50), Color8(232, 212, 168)],
	"groove": [Color8(38, 74, 72), Color8(58, 104, 100), Color8(222, 230, 218)],
	"hairline": [Color8(64, 76, 98), Color8(64, 76, 98), Color8(64, 76, 98)],
}
const ON_DARK := {
	"scratch": [Color8(168, 158, 136), Color8(222, 214, 190), Color8(240, 234, 214)],
	"chisel": [Color8(118, 92, 58), Color8(206, 176, 118), Color8(244, 224, 178)],
	"groove": [Color8(62, 104, 100), Color8(140, 196, 184), Color8(206, 236, 224)],
	"hairline": [Color8(178, 198, 224), Color8(178, 198, 224), Color8(224, 236, 250)],
}

static var _signs := {}      # "id:size:look:ground:mirror" -> Image
static var _textures := {}   # "text key" -> ImageTexture


# ================================================================ one sign
## The pixels of a sign at the small size, worn forms with their piece missing. Every pixel is a point of the 4 x 6 stroke field.
static func dots(id: int) -> Array:
	var out: Array = []
	for line in Script13.strokes(id):
		for i in range(0, line.size() - 2, 2):
			var a := Vector2(line[i], line[i + 1])
			var b := Vector2(line[i + 2], line[i + 3])
			var n := maxi(1, int(maxf(absf(b.x - a.x), absf(b.y - a.y))))
			for t in n + 1:
				var p := Vector2i(a.lerp(b, float(t) / n) + Vector2(0.5, 0.5))
				if not out.has(p):
					out.append(p)
	var form := id / Script13.WORN
	if form == 0:
		return out
	var bite := _bite(id, form, out)
	return out.filter(func(p): return not _gone(bite, Vector2(p)))


## What a worn form lacks: [middle, radius] of the missing piece, or [row] when every second row is missing.
static func _bite(id: int, form: int, whole: Array) -> Array:
	match _look(id):
		"hairline":
			return [form % 2]
		"groove":
			var line: Array = Script13.strokes(id)[0]
			return [Vector2(line[-2], line[-1]) if form == 1 else Vector2(line[0], line[1]), 2.3]
	for t in 40:      # a round chip that takes a quarter to six tenths of the sign
		var h := (Script13.base_id(id) * 73856093 ^ form * 19349663 ^ t * 83492791) & 0x7FFFFFFF
		var at := Vector2(whole[h % whole.size()])
		var r := 1.2 + 0.3 * float((h >> 8) % 5)
		var n := 0
		for q in whole:
			n += 1 if Vector2(q).distance_to(at) < r else 0
		if n * 4 >= whole.size() and n * 10 <= whole.size() * 6:
			return [at, r]
	return [Vector2(whole[0]), 0.5]


## Is this point of the stroke field worn away? The same answer at both sizes.
static func _gone(bite: Array, p: Vector2) -> bool:
	return int(p.y + 0.5) % 2 != int(bite[0]) if bite.size() == 1 else p.distance_to(bite[0]) < float(bite[1])


static func _look(id: int) -> String:
	for s in Script13.data().scripts:
		for g in Script13.data().scripts[s].signs:
			if int(g.id) == Script13.base_id(id):
				return String(Script13.data().scripts[s].look)
	return ""


## The picture of one sign. dark: the ground it stands on is dark. mirror: the same sign seen the other way round (lines that turn, the second half of a mirrored line).
static func sign_image(id: int, size: int, look: String, dark := false, mirror := false) -> Image:
	var key := "%d:%d:%s:%s:%s" % [id, size, look, dark, mirror]
	if not _signs.has(key):
		var img := Image.create(SIZE[size].x, SIZE[size].y, false, Image.FORMAT_RGBA8)
		var col: Array = (ON_DARK if dark else ON_PALE)[look]
		if id == Script13.LOST:
			_pits(img, size, col)
		elif size == SMALL:
			for p in dots(id):
				img.set_pixelv(p, col[1])
		else:
			_large(img, id, look, col)
		if mirror:
			img.flip_x()
		_signs[key] = img
	return _signs[key]


static func _pits(img: Image, size: int, col: Array) -> void:
	for i in 5 * size:
		var h := (i * 2654435761) & 0x7FFFFFFF
		img.set_pixel((h >> 4) % img.get_width(), (h >> 13) % img.get_height(), Color(col[0], 0.55))


static func _large(img: Image, id: int, look: String, col: Array) -> void:
	var form := id / Script13.WORN
	var bite := _bite(id, form, dots(Script13.base_id(id))) if form > 0 else []
	var body := {}      # pixel -> true (scratch: its shade)
	for line in Script13.strokes(id):
		var pts: Array = []
		for i in range(0, line.size(), 2):
			pts.append(Vector2(line[i], line[i + 1]) * 3.0 + Vector2(1, 1))
		if look == "groove" and pts.size() > 2:
			pts = _smooth(_smooth(pts))
		for i in pts.size() - 1:
			var steps := maxi(1, int(ceilf(pts[i].distance_to(pts[i + 1]) * 2.0)))
			for t in steps + 1:
				var u := float(t) / steps
				_dab(body, pts[i].lerp(pts[i + 1], u), look, -1.0 if pts[0] == pts[-1] and pts.size() == 2 else (i + u) / (pts.size() - 1), id + i)
	for p in body.keys():
		if form > 0 and _gone(bite, (Vector2(p) - Vector2(1, 1)) / 3.0):
			body.erase(p)
	for p in body:
		if not Rect2i(Vector2i.ZERO, img.get_size()).has_point(p):
			continue
		var shade := 1
		if look == "scratch":
			shade = int(body[p])      # pale where the point went in, fainter where it left
		elif look != "hairline":
			if not body.has(p + Vector2i(-1, 0)) or not body.has(p + Vector2i(0, -1)):
				shade = 0      # light falls from the upper left: the near lip of a cut is dark, the far lip is lit
			elif not body.has(p + Vector2i(1, 0)) or not body.has(p + Vector2i(0, 1)):
				shade = 2
		img.set_pixelv(p, col[shade])


## One touch of the tool. at = how far along the stroke, 0..1; -1 = the stroke is a single point.
static func _dab(body: Dictionary, p: Vector2, look: String, at: float, salt: int) -> void:
	var c := Vector2i(p.round())
	if at < 0.0:      # a point: one square peck
		for y in 3:
			for x in 3:
				body[c + Vector2i(x - 1, y - 1)] = 1
		return
	match look:
		"hairline":
			body[c] = true
		"scratch":      # thins out to the end and shakes a little
			var shake := Vector2i((salt + int(at * 3.0)) % 2, 0)
			for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
				if at < 0.75 or o == Vector2i.ZERO:
					body[c + shake + o] = maxi(int(body.get(c + shake + o, 0)), 1 if at < 0.75 else 0)
		"chisel":
			for y in 3:
				for x in 3:
					body[c + Vector2i(x - 1, y - 1)] = true
		"groove":
			for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				body[c + o] = true


static func _smooth(pts: Array) -> Array:
	var out: Array = [pts[0]]
	for i in pts.size() - 1:
		out.append(pts[i].lerp(pts[i + 1], 0.25))
		out.append(pts[i].lerp(pts[i + 1], 0.75))
	out.append(pts[-1])
	return out


# ================================================================ a whole inscription
## Where every sign stands: {size, signs [{id, at, mirror}]}. width = the room there is, in pixels.
##   up       every word a column read from its foot, columns left to right
##   turning  lines run right, then left with the signs turned round, then right again
##   ring     every word a ring, read clockwise from the top
##   both     one line; its second half is the first seen from behind. Folded in the middle when the room is too narrow
static func layout(text: Dictionary, size: int, width: int) -> Dictionary:
	var out: Array = []
	var cell: Vector2i = SIZE[size]
	var gap := size
	var step := cell + Vector2i(gap, gap)
	var words: Array = text.get("words", [])
	var ids: Array = text.get("ids", [])
	match String(text.get("dir", "")):
		"up":
			var tall := 0
			for word in words:
				tall = maxi(tall, word.size())
			var x := 0
			for word in words:
				for i in word.size():
					out.append({"id": word[i], "at": Vector2i(x, (tall - 1 - i) * step.y), "mirror": false})
				x += step.x + gap * 2
		"turning":
			var per := maxi(1, (width + gap) / step.x)
			for i in ids.size():
				var row := i / per
				var back := row % 2 == 1
				var place := per - 1 - i % per if back else i % per
				out.append({"id": ids[i], "at": Vector2i(place * step.x, row * step.y), "mirror": back})
		"ring":
			var r := Vector2(cell.x * 1.9, cell.y * 1.55)
			var box := Vector2i(r * 2.0) + cell
			var per := maxi(1, (width + gap * 2) / (box.x + gap * 2))
			for w in words.size():
				var org := Vector2i(w % per, w / per) * (box + Vector2i(gap, gap) * 2)
				var ring: Array = words[w]
				for i in ring.size():
					var a := TAU * i / float(ring.size()) - PI / 2.0
					out.append({"id": ring[i], "at": org + Vector2i((r + r * Vector2(cos(a), sin(a))).round()), "mirror": false})
		"both":
			var n := ids.size()
			var fold := n * step.x - gap > width
			for i in n:
				var second := i * 2 >= n
				var place := n - 1 - i if fold and second else i
				out.append({"id": ids[i], "at": Vector2i(place * step.x, step.y if fold and second else 0), "mirror": second and not fold})
	var end := Vector2i.ZERO
	for s in out:
		end = Vector2i(maxi(end.x, s.at.x + cell.x), maxi(end.y, s.at.y + cell.y))
	return {"size": end, "signs": out}


static func picture(text: Dictionary, size: int, width: int, dark := false) -> Image:
	var l := layout(text, size, width)
	if (l.signs as Array).is_empty():
		return null
	var img := Image.create(l.size.x, l.size.y, false, Image.FORMAT_RGBA8)
	for s in l.signs:
		var g := sign_image(int(s.id), size, String(text.look), dark, bool(s.mirror))
		img.blit_rect(g, Rect2i(Vector2i.ZERO, g.get_size()), s.at)
	return img


## The picture leaning onto a wall of the bunker view: two pixels along, one pixel down (north wall) or up (west wall).
static func wall(img: Image, north := true) -> Image:
	var w := img.get_width()
	var drop := (w - 1) / 2
	var out := Image.create(w, img.get_height() + drop, false, Image.FORMAT_RGBA8)
	for x in w:
		out.blit_rect(img, Rect2i(x, 0, 1, img.get_height()), Vector2i(x, x / 2 if north else drop - x / 2))
	return out


## The card's picture as a texture, kept until the text changes: ids and width are the key.
static func card_texture(text: Dictionary, width: int) -> ImageTexture:
	if text.is_empty():
		return null
	var key := "%s:%d" % [str(text.ids), width]
	if not _textures.has(key):
		if _textures.size() > 32:
			_textures.clear()
		_textures[key] = ImageTexture.create_from_image(picture(text, LARGE, width, true))
	return _textures[key]
