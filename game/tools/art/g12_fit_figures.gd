extends RefCounted
## G12 slice 5c: role gear for the Shadow Coalition soldiers that shared a body. The Coalition figures are large
## single figures on approved template sheets (4 facings x 20 frames), so the gear is drawn onto each standing
## frame, anchored on the head: x runs toward the figure's back, y runs down from the top of the head. Gear on the
## back is drawn under the figure when it faces the camera and over it when it faces away. Frames where the
## figure is down (death, hit) are left as they are.
const OUTLINE := Color8(20, 22, 24)
const OLIVE := Color8(84, 92, 64)
const OLIVE_D := Color8(58, 64, 46)
const WOOD := Color8(120, 88, 54)
const STEEL := Color8(128, 132, 134)
const DARK := Color8(40, 42, 46)
const CANVAS := Color8(142, 130, 98)
const TAN := Color8(150, 126, 88)
const TWEED := Color8(96, 88, 74)
const COAT := Color8(70, 66, 60)
const BROWN := Color8(104, 70, 42)
const LEAF := Color8(78, 98, 54)
const LEAF_D := Color8(96, 84, 52)
const PLATE := Color8(92, 96, 104)
const YELLOW := Color8(226, 190, 60)
const ROPE := Color8(170, 150, 104)
const SLATE := Color8(62, 68, 80)
const AMBER := Color8(246, 178, 60)
const RED := Color8(206, 66, 50)
const ORANGE := Color8(232, 124, 44)
const PALE := Color8(176, 180, 184)
const PALE_D := Color8(140, 146, 152)


class Painter:
	var hx := 0
	var top := 0
	var dirx := 1
	var back := false
	var under := {}
	var over := {}

	func _put(layer: String, x: int, y: int, c: Color) -> void:
		var o := (layer == "o") or (layer == "b" and back)
		(over if o else under)[Vector2i(x, y)] = c

	func _sx(lx: float) -> int:
		return hx - dirx * int(round(lx * (0.55 if back else 1.0)))

	func rect(layer: String, x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
		var a := _sx(x0)
		var b := _sx(x1)
		var lo := mini(a, b)
		var hi := maxi(a, b)
		for y in range(top + int(y0), top + int(y1) + 1):
			for x in range(lo, hi + 1):
				var c := col
				if y == top + int(y0) or x == lo:
					c = col.lightened(0.18)
				elif y == top + int(y1) or x == hi:
					c = col.darkened(0.22)
				_put(layer, x, y, c)

	func line(layer: String, x0: float, y0: float, x1: float, y1: float, w: int, col: Color) -> void:
		var a := Vector2(_sx(x0), top + y0)
		var b := Vector2(_sx(x1), top + y1)
		var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
		for i in n + 1:
			var p := a.lerp(b, float(i) / float(maxi(n, 1)))
			for j in w:
				_put(layer, int(round(p.x)) + j, int(round(p.y)), col if j == 0 else col.darkened(0.2))

	func disc(layer: String, cx: float, cy: float, r: int, col: Color) -> void:
		var c0 := Vector2i(_sx(cx), top + int(cy))
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if x * x + y * y > r * r + r / 2:
					continue
				var c := col
				if x + y < -r / 2 - 0:
					c = col.lightened(0.18)
				elif x + y > r / 2:
					c = col.darkened(0.22)
				_put(layer, c0.x + x, c0.y + y, c)


## Draws the gear of `id` on the figure in `cell` (facing row k: 0, 1 face the camera; 2, 3 face away).
static func stamp(img: Image, cell: Rect2i, id: String, k: int) -> void:
	var top := -1
	var bottom := -1
	for y in cell.size.y:
		for x in cell.size.x:
			if img.get_pixel(cell.position.x + x, cell.position.y + y).a >= 0.6:
				if top < 0:
					top = y
				bottom = y
				break
	if top < 0 or bottom - top < 36:
		return
	var sx := 0.0
	var n := 0
	for y in range(top, top + 5):
		for x in cell.size.x:
			if img.get_pixel(cell.position.x + x, cell.position.y + y).a >= 0.6:
				sx += x
				n += 1
	var p := Painter.new()
	p.hx = int(round(sx / maxf(n, 1.0)))
	p.top = top
	p.dirx = 1 if (k == 0 or k == 3) else -1
	p.back = k >= 2
	_gear(id, p)
	var fresh := {}
	for q in p.under:
		if _in(cell, q) and img.get_pixel(cell.position.x + q.x, cell.position.y + q.y).a < 0.5:
			img.set_pixel(cell.position.x + q.x, cell.position.y + q.y, p.under[q])
			fresh[q] = true
	for q in p.over:
		if _in(cell, q):
			img.set_pixel(cell.position.x + q.x, cell.position.y + q.y, p.over[q])
			fresh[q] = true
	for q in fresh:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var t: Vector2i = q + d
			if _in(cell, t) and img.get_pixel(cell.position.x + t.x, cell.position.y + t.y).a < 0.5:
				img.set_pixel(cell.position.x + t.x, cell.position.y + t.y, OUTLINE)


static func _in(cell: Rect2i, q: Vector2i) -> bool:
	return q.x >= 0 and q.y >= 0 and q.x < cell.size.x and q.y < cell.size.y


static func _gear(id: String, p: Painter) -> void:
	match id:
		"x_cell_at":
			p.line("b", 4, 25, 11, -6, 3, OLIVE)
			p.disc("b", 12, -8, 2, OLIVE_D)
			p.rect("b", 3, 24, 6, 27, DARK)
		"x_cell_sapper":
			p.line("b", 9, 27, 9, -2, 1, WOOD)
			p.rect("b", 7, -8, 11, -2, STEEL)
			p.rect("b", 6, 22, 13, 30, CANVAS)
		"x_ambush_cell":
			for i in 7:
				p.disc("o", -9 + 3 * i, 11 + (i % 2) * 2, 3, LEAF if i % 2 == 0 else LEAF_D)
			p.disc("o", -3, 0, 2, LEAF)
			p.disc("o", 3, -1, 2, LEAF_D)
			p.disc("o", 0, -2, 2, LEAF)
			p.disc("b", 9, 18, 3, LEAF_D)
			p.disc("b", 10, 24, 3, LEAF)
		"x_sleeper_cell":
			p.rect("o", -5, -1, 5, 1, TWEED)
			p.rect("o", -9, 1, -4, 2, TWEED.darkened(0.2))
			p.rect("b", 5, 26, 10, 43, COAT)
			p.rect("o", -9, 28, -6, 42, COAT.darkened(0.1))
		"x_broker":
			p.rect("o", -10, 1, 10, 2, DARK)
			p.rect("o", -5, -4, 5, 0, DARK.lightened(0.08))
			p.line("o", -5, 0, 5, 0, 1, YELLOW.darkened(0.2))
			p.rect("o", -15, 31, -7, 37, BROWN)
			p.line("o", -12, 29, -10, 29, 1, DARK)
		"x_pmc_rifle":
			p.rect("b", 5, 10, 13, 27, TAN)
			p.rect("b", 4, 6, 14, 9, OLIVE)
			p.line("b", 5, 18, 13, 18, 1, TAN.darkened(0.3))
		"x_pmc_assault":
			p.disc("o", -10, 12, 4, PLATE)
			p.disc("o", 10, 12, 4, PLATE)
			p.line("b", 9, 1, 9, 31, 3, DARK)
			p.rect("b", 7, 8, 12, 10, YELLOW)
			p.rect("b", 7, 22, 12, 24, YELLOW)
		"x_pmc_sniper":
			p.line("b", 4, 29, 10, -12, 2, DARK)
			p.disc("o", -4, 0, 2, OLIVE)
			p.disc("o", 2, -1, 2, LEAF_D)
			p.disc("o", 6, 2, 2, OLIVE)
			p.disc("o", -7, 3, 2, LEAF_D)
			p.disc("o", 8, 8, 3, OLIVE)
			p.disc("o", -9, 9, 3, LEAF_D)
		"x_ghost_infiltrator":
			p.disc("b", 9, 17, 6, ROPE)
			p.disc("b", 9, 17, 3, DARK)
			p.line("b", 8, 11, 10, -5, 1, STEEL)
			p.line("b", 10, -5, 6, -2, 1, STEEL)
			p.line("b", 10, -5, 14, -2, 1, STEEL)
		"x_death_assault":
			p.rect("b", 5, 2, 10, 37, SLATE)
			p.line("b", 6, 12, 9, 12, 1, AMBER)
			p.disc("o", -10, 12, 4, DARK.lightened(0.1))
			p.disc("o", 10, 12, 4, DARK.lightened(0.1))
		"x_shadow_pathfinder":
			p.line("b", 8, 24, 8, -18, 1, DARK.lightened(0.15))
			p.disc("b", 8, -20, 2, AMBER)
			p.line("b", 8, -9, 14, -12, 2, RED)
			p.line("b", 8, -4, 14, -6, 2, ORANGE)
			p.rect("b", 5, 12, 11, 22, DARK)
		"x_shadow_signal":
			p.rect("b", 5, 12, 12, 23, DARK)
			p.line("b", 9, 12, 9, -2, 1, DARK.lightened(0.15))
			p.disc("b", 10, -7, 6, PALE)
			p.disc("b", 10, -7, 1, DARK)
		"x_shadow_decoy":
			p.disc("b", 11, 9, 5, PALE)
			p.disc("b", 12, 21, 5, PALE_D)
			p.line("b", 6, 5, 12, -3, 2, DARK.lightened(0.1))
			p.disc("b", 13, -4, 2, DARK.lightened(0.2))
		"x_anchor_tech":
			p.rect("b", 5, 5, 12, 28, SLATE)
			p.line("b", 5, 12, 12, 12, 1, YELLOW)
			p.line("b", 9, 28, 17, 41, 1, STEEL)
			p.line("b", 9, 28, 5, 43, 1, STEEL)
			p.line("b", 9, 5, 9, -7, 2, STEEL)
			p.disc("b", 9, -8, 1, AMBER)
