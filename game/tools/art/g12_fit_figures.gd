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


# ================================================================ G12 slice 12 (ANIM12): the part rig
## New soldier frames are drawn from an approved picture with the body cut into parts: the two legs (below the
## hip, split at the feet centre), the torso, the head, and the arms with the weapon (the band beside the torso on
## the facing side). Every part gets its own affine move. A leg pivots at the hip and its foot goes where the gait
## puts it: during the stance phase the foot slides back at the walking speed, so on the ground it stays planted;
## during the swing it lifts and comes forward. The torso and head lean from the hip and bob with the pelvis; the
## arms and weapon swing, recoil, drop for a reload or are slung for a throw. The ground shadow (semi-transparent)
## stays put. The team mask goes through the same pixel mapping. Pure function of the pictures: deterministic.
const R_HIP := 0.42
const R_HEAD := 0.80
const R_OPA := 150
const P_LEGA := 1
const P_LEGB := 2
const P_TORSO := 3
const P_HEAD := 4
const P_FORE := 5
const BRASS := Color8(198, 162, 72)
const FLASH := Color8(255, 226, 140)
const FLASH_W := Color8(255, 250, 214)

## The ANIM12 frames a Shadow Coalition sheet gains (run_0 / run_3 are already drawn; they are phases 0 and 3).
const NEW12 := ["walk_0", "walk_1", "walk_2", "walk_3", "walk_4", "walk_5", "run_1", "run_2", "run_4", "run_5",
	"idle_0", "idle_1", "fire_s", "reload_0", "reload_1", "throw_0", "throw_1", "crawl_0", "crawl_1"]


## Screen direction of facing angle a (same projection as tools/art/g61_anim.gd).
static func dir12(a: float) -> Vector2:
	return Vector2(cos(a) - sin(a), (cos(a) + sin(a)) * 0.5) / sqrt(2.0)


## Cell analysis: opaque 8-connected figures (all one figure when `one`), and the part of every figure pixel.
## skip: pixels left out (a muzzle flash that a reload frame must not keep).
static func rig12(cell: Image, a: float, one: bool, skip: PackedByteArray = PackedByteArray()) -> Dictionary:
	var fw := cell.get_width()
	var fh := cell.get_height()
	var sd := cell.get_data()
	var lab := PackedInt32Array()
	lab.resize(fw * fh)
	lab.fill(-1)
	var info: Array = []
	for y in fh:
		for x in fw:
			var i := y * fw + x
			if lab[i] != -1 or sd[i * 4 + 3] < R_OPA or (not skip.is_empty() and skip[i] != 0):
				continue
			var id := info.size()
			lab[i] = id
			var st := [i]
			var n := 0
			var sx := 0.0
			var sy := 0.0
			while not st.is_empty():
				var q: int = st.pop_back()
				n += 1
				sx += q % fw
				sy += q / fw
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var nx := q % fw + dx
						var ny := q / fw + dy
						if nx < 0 or ny < 0 or nx >= fw or ny >= fh:
							continue
						var j := ny * fw + nx
						if lab[j] == -1 and sd[j * 4 + 3] >= R_OPA and (skip.is_empty() or skip[j] == 0):
							lab[j] = id
							st.append(j)
			info.append([n, sx / n, sy / n])
	# small pieces (a sling, an antenna tip) join the nearest figure; `one` joins everything
	var remap: Array = []
	var big := -1
	for i in info.size():
		if big < 0 or int(info[i][0]) > int(info[big][0]):
			big = i
	for i in info.size():
		remap.append(i)
		if one:
			remap[i] = big
		elif int(info[i][0]) < 8:
			var best := -1
			var bd := 1e9
			for j in info.size():
				if j != i and int(info[j][0]) >= 8:
					var d := Vector2(float(info[i][1]) - float(info[j][1]), float(info[i][2]) - float(info[j][2])).length()
					if d < bd:
						bd = d
						best = j
			if best >= 0:
				remap[i] = best
	var cid := {}
	var comps: Array = []
	for i in info.size():
		if int(remap[i]) == i:
			cid[i] = comps.size()
			comps.append({"top": fh, "bot": -1, "mnx": fw, "mxx": -1, "n": 0, "cx": 0.0, "cxn": 0, "sx": 0.0, "sy": 0.0})
	for k in lab.size():
		if lab[k] < 0:
			continue
		lab[k] = int(cid[remap[lab[k]]])
		var c: Dictionary = comps[lab[k]]
		var x := k % fw
		var y := k / fw
		c.top = mini(int(c.top), y)
		c.bot = maxi(int(c.bot), y)
		c.mnx = mini(int(c.mnx), x)
		c.mxx = maxi(int(c.mxx), x)
		c.n = int(c.n) + 1
		c.sx = float(c.sx) + x
		c.sy = float(c.sy) + y
	for k in lab.size():
		if lab[k] >= 0 and k / fw >= int(comps[lab[k]].bot) - 2:
			comps[lab[k]].cx = float(comps[lab[k]].cx) + (k % fw)
			comps[lab[k]].cxn = int(comps[lab[k]].cxn) + 1
	var F := dir12(a)
	var side := signf(F.x) if absf(F.x) > 0.15 else 0.0
	for c in comps:
		c.cx = float(c.cx) / maxf(1.0, float(c.cxn))
		c.h = float(int(c.bot) - int(c.top) + 1)
		c.hipy = float(c.bot) - R_HIP * float(c.h)
		c.c = Vector2(float(c.sx) / maxf(1.0, float(c.n)), float(c.sy) / maxf(1.0, float(c.n)))
		c.fs = Vector2.ZERO
		c.fn = 0
	var part := PackedByteArray()
	part.resize(fw * fh)
	for k in lab.size():
		if lab[k] < 0:
			continue
		var c: Dictionary = comps[lab[k]]
		var v := float(c.bot) - float(k / fw)
		var u := float(k % fw) - float(c.cx)
		var hh: float = c.h
		var wc := maxf(1.0, roundf(0.1 * hh))
		var p := P_TORSO
		if v < R_HIP * hh:
			p = P_LEGA if u < 0.0 else P_LEGB
		elif v >= R_HEAD * hh:
			p = P_HEAD
		elif (side != 0.0 and u * side > wc) or (side == 0.0 and absf(u) > wc):
			p = P_FORE
			c.fs = Vector2(c.fs) + Vector2(k % fw, k / fw)
			c.fn = int(c.fn) + 1
		part[k] = p
	for c in comps:
		if int(c.fn) > 0:
			c.fore = Vector2(c.fs) / float(c.fn)
		else:
			c.fore = Vector2(float(c.cx) + side * 0.15 * float(c.h), float(c.bot) - 0.6 * float(c.h))
	return {"lab": lab, "part": part, "comps": comps, "F": F, "a": a, "fw": fw, "fh": fh, "sd": sd, "skip": skip}


## Gait value of one leg at phase p (0..1): [stride position +1 front .. -1 back, lift 0..1]. In stance (p < duty)
## the foot moves back at a constant rate, which is what keeps it planted while the figure travels.
## Pixel scale of the moves for a figure H pixels tall. The Coalition figures (about 54 px) move 1:1; small squad
## figures move relatively more, or a one-pixel step would round away.
static func kof(H: float) -> float:
	return H / 54.0 if H >= 40.0 else maxf(H / 30.0, 0.4)


static func _stance(p: float, duty: float) -> Array:
	if p < duty:
		return [1.0 - 2.0 * p / duty, 0.0]
	var q := (p - duty) / (1.0 - duty)
	return [-cos(PI * q), sin(PI * q)]


static func _blank(fa: Vector2 = Vector2.ZERO) -> Dictionary:
	return {"h": Vector2.ZERO, "fa": fa, "fb": fa, "lean": 0.0, "ld": Vector2.ZERO, "head": Vector2.ZERO,
		"fore": Vector2.ZERO, "dip": 0.0, "lie": false, "slide": 0.0, "draw": []}


## Pose of one figure (height H, facing F, sideways P) for frame name nm. kind: "rifle" | "pistol".
static func pose12(nm: String, H: float, F: Vector2, P: Vector2, kind: String = "rifle") -> Dictionary:
	var k := kof(H) * (1.5 if kind == "pistol" else 1.0)   # the officer is a lone small figure: bigger moves
	var one := maxf(1.0, k)
	var G := F / 0.79   # stride direction on screen: a diagonal facing = 1, toward / away from the camera = 0.63
	var d := _blank()
	d.ld = G
	var base := nm.trim_suffix("_nvg_down")
	var ix := int(base.right(1)) if base.right(1).is_valid_int() else 0
	if base.begins_with("walk_") or base.begins_with("run_"):
		var run := base.begins_with("run_")
		var ph := ix / 6.0
		var duty := 0.38 if run else 0.5
		var S := (6.0 if run else 3.8) * k
		var lm := (5.5 if run else 2.6) * k
		var ga := _stance(ph, duty)
		var gb := _stance(fmod(ph + 0.5, 1.0), duty)
		d.fa = G * S * float(ga[0]) + Vector2(0, -lm * float(ga[1]))
		d.fb = G * S * float(gb[0]) + Vector2(0, -lm * float(gb[1]))
		if run:
			var air := float(ga[1]) > 0.0 and float(gb[1]) > 0.0
			d.h = Vector2(0, -2.0 * k if air else 1.0 * k) + G * 0.8 * k
			d.lean = 0.16
			d.fore = -G * 1.8 * k * float(ga[0]) + Vector2(0, -1.0 * k)
			d.head = G * 0.6 * k
		else:
			var sb := sin(TAU * ph)
			d.h = Vector2(0, -1.4 * k * sb * sb)
			d.lean = 0.04
			d.fore = -G * 1.0 * k * float(ga[0])
			d.dip = 0.04 * float(ga[0])
	elif base == "idle_0":
		d.h = Vector2(0, -one)   # breath in: chest and shoulders rise, legs straighten
		d.head = Vector2(0, -0.0)
	elif base == "idle_1":
		d.h = P * one   # weight onto one leg
		d.head = P * one   # head turns to scan
		d.fore = Vector2(0, one)
		d.dip = 0.06
	elif base == "fire_s":
		d.lean = -0.06   # the shoulder is pushed back by the recoil
		d.h = -G * 0.5 * k
		d.fore = -G * 1.6 * k + Vector2(0, -1.0 * k)
		d.dip = -0.06   # muzzle climb
		if kind == "pistol":
			# pistol held out one-handed, a little to the right of the line of sight
			d.draw = [["arm", G * 8.0 * k + P * 3.0 * k + Vector2(0, 1.0 * k)], ["flash", G * 11.0 * k + P * 4.0 * k + Vector2(0, 0.5 * k)]]
	elif base == "reload_0":
		d.lean = 0.08   # hunched over the weapon
		d.head = Vector2(0, one) + G * 0.5 * k
		d.fore = -G * 1.4 * k + Vector2(0, 5.0 * k)
		d.dip = 0.35   # muzzle down, magazine well up
		d.draw = [["mag", Vector2(-0.5, 4.0 * k), Vector2(maxf(2.0, 2.5 * k), maxf(3.0, 4.5 * k))]]
		if kind == "pistol":   # the officer bends over the pistol, knees giving a little
			d.lean = 0.16
			d.h = Vector2(0, one)
	elif base == "reload_1":
		d.lean = -0.03
		d.head = Vector2(0, one)
		d.fore = -G * 0.5 * k + Vector2(0, 1.5 * k)
		d.dip = 0.1
		d.draw = [["mag", Vector2(-0.5, 0.5 * k), Vector2(maxf(2.0, 2.5 * k), maxf(2.0, 3.0 * k))]]
	elif base == "throw_0":
		d.fa = G * 3.0 * k   # lead foot forward
		d.fb = -G * 3.0 * k
		d.h = -G * 1.0 * k
		d.lean = -0.22   # weight back, wound up
		d.head = -G * 0.5 * k
		d.fore = -G * 2.0 * k + Vector2(0, 4.0 * k)   # rifle let down on its sling
		d.dip = 0.4
		d.draw = [["arm", -G * 7.0 * k + Vector2(0, -10.0 * k)], ["nade", -G * 7.0 * k + Vector2(0, -11.0 * k)]]
	elif base == "throw_1":
		d.fa = G * 4.0 * k
		d.fb = -G * 4.0 * k + Vector2(0, -1.5 * k)   # rear heel comes up
		d.h = G * 1.5 * k
		d.lean = 0.26   # follow-through over the lead leg
		d.head = G * 0.5 * k
		d.fore = -G * 1.0 * k + Vector2(0, 4.0 * k)
		d.dip = 0.4
		d.draw = [["arm", G * 9.0 * k + Vector2(0, 5.0 * k)], ["nade", G * 18.0 * k + Vector2(0, -12.0 * k)]]
	elif base == "crawl_0" or base == "crawl_1":
		# high crawl seen from above: one knee drawn up and out, the other leg trailing, arms reaching ahead
		var l := base == "crawl_0"
		d.lie = true
		d.fa = Vector2(-0.14 * H, -0.28 * H) if l else Vector2(0, 0.04 * H)
		d.fb = Vector2(0, 0.04 * H) if l else Vector2(0.14 * H, -0.28 * H)
		d.fore = Vector2(0, -0.22 * H) if l else Vector2(0, -0.02 * H)
		d.head = Vector2(0, -0.04 * H) if l else Vector2.ZERO
		d.slide = 0.0 if l else 0.08 * H
		d.ld = Vector2(0, -1)
	return d


## A crouch for the men who are not throwing (0.25 or 0.38 of the height down, leaning in).
static func duck12(H: float, F: Vector2, deep: bool) -> Dictionary:
	var d := _blank()
	d.ld = F / 0.79
	d.h = Vector2(0, (0.38 if deep else 0.25) * H)
	d.fa = F / 0.79 * 0.1 * H
	d.lean = 0.45 if deep else 0.25
	d.head = Vector2(0, 0.05 * H) if deep else Vector2.ZERO
	d.fore = Vector2(0, 0.08 * H)
	return d


static func _tr(t: Vector2) -> Transform2D:
	return Transform2D(0.0, t)


## Per-part transforms of figure c for pose po (index = part id).
static func xf12(c: Dictionary, po: Dictionary, F: Vector2) -> Array:
	var cx: float = c.cx
	var bot := float(c.bot)
	var o := Vector2(cx, float(c.hipy))
	var L := maxf(1.0, bot - o.y)
	var h: Vector2 = po.h
	var side := signf(F.x) if absf(F.x) > 0.15 else 1.0
	var ld: Vector2 = po.ld
	var lean: float = po.lean
	var lm := Transform2D(Vector2(1, 0), Vector2(-lean * ld.x, 1.0 - lean * ld.y), Vector2.ZERO)
	var out: Array = [Transform2D.IDENTITY]
	for p in [P_LEGA, P_LEGB]:
		var f: Vector2 = po.fa if p == P_LEGA else po.fb
		var y := Vector2((f.x - h.x) / L, 1.0 + (f.y - h.y) / L)
		out.append(Transform2D(Vector2(1, 0), y, o + h - (Vector2(1, 0) * o.x + y * o.y)))
	out.append(_tr(o + h) * lm * _tr(-o))
	out.append(_tr(o + h + Vector2(po.head)) * lm * _tr(-o))
	var fo: Vector2 = c.fore
	var dip: float = po.dip
	var dm := Transform2D(Vector2(1, dip * side), Vector2(0, 1), Vector2(0, -dip * side * fo.x))
	out.append(_tr(o + h + Vector2(po.fore)) * lm * _tr(-o) * dm)
	if bool(po.lie):
		# a body lying along the facing: full length on a diagonal, 75% seen end-on; the shoulders across it
		# (80% scale so a 54 px soldier still lies inside his cell); the waist lies just above the feet point
		var ut := F.normalized() * maxf(F.length() / 0.79, 0.75) * 0.8
		var pv := dir12(float(c.get("ang", 0.0)) + PI / 2.0).normalized()
		var mid := Vector2(cx, bot - 0.5 * float(c.h))
		var an := Vector2(cx, bot - 0.12 * float(c.h)) + ut.normalized() * float(po.slide)
		var lie := Transform2D(pv, -ut, an - pv * mid.x + ut * mid.y)
		for i in range(1, out.size()):
			out[i] = lie * out[i]
	return out


## Draws figures (xfs[i] = part transforms of comps[i]) and extra pieces (ops) into a fresh cell.
## ops: [kind, a, b, colour, size] in cell coordinates; kind line | disc | rect | belt.
static func draw12(rg: Dictionary, cm: Image, xfs: Array, ops: Array) -> Array:
	var fw: int = rg.fw
	var fh: int = rg.fh
	var sd: PackedByteArray = rg.sd
	var lab: PackedInt32Array = rg.lab
	var part: PackedByteArray = rg.part
	var skip: PackedByteArray = rg.skip
	var md: PackedByteArray = cm.get_data() if cm != null else PackedByteArray()
	var dd := PackedByteArray()
	dd.resize(fw * fh * 4)
	var mdd := PackedByteArray()
	if cm != null:
		mdd.resize(fw * fh * 4)
	for i in fw * fh:
		if lab[i] == -1 and sd[i * 4 + 3] > 0 and (skip.is_empty() or skip[i] == 0):
			for ch in 4:
				dd[i * 4 + ch] = sd[i * 4 + ch]
				if cm != null:
					mdd[i * 4 + ch] = md[i * 4 + ch]
	var comps: Array = rg.comps
	var F: Vector2 = rg.F
	var order: Array = []
	for i in comps.size():
		order.append(int(comps[i].bot) * 1024 + i)
	order.sort()
	for o in order:
		var ci: int = o % 1024
		var c: Dictionary = comps[ci]
		var xf: Array = xfs[ci]
		var inv: Array = [Transform2D.IDENTITY]
		var bb := Rect2()
		var first := true
		for p in range(1, 6):
			inv.append((xf[p] as Transform2D).affine_inverse())
			for q in [Vector2(c.mnx, c.top), Vector2(c.mxx, c.top), Vector2(c.mnx, c.bot), Vector2(c.mxx, c.bot)]:
				var t: Vector2 = xf[p] * q
				if first:
					bb = Rect2(t, Vector2.ZERO)
					first = false
				else:
					bb = bb.expand(t)
		# nearer leg (lower foot on screen) is drawn over the other
		var fa: Vector2 = xf[P_LEGA] * Vector2(c.cx, c.bot)
		var fb: Vector2 = xf[P_LEGB] * Vector2(c.cx, c.bot)
		var legs := [P_LEGA, P_LEGB] if fa.y >= fb.y else [P_LEGB, P_LEGA]
		var pl: Array = ([P_FORE, P_HEAD, P_TORSO] if F.y >= 0.0 else [P_HEAD, P_TORSO, P_FORE]) + legs
		var x0 := clampi(floori(bb.position.x) - 2, 0, fw - 1)
		var x1 := clampi(ceili(bb.end.x) + 2, 0, fw - 1)
		var y0 := clampi(floori(bb.position.y) - 2, 0, fh - 1)
		var y1 := clampi(ceili(bb.end.y) + 2, 0, fh - 1)
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var dv := Vector2(x, y)
				for p in pl:
					var s: Vector2 = inv[p] * dv
					var sx := roundi(s.x)
					var sy := roundi(s.y)
					if sx < 0 or sy < 0 or sx >= fw or sy >= fh:
						continue
					var si := sy * fw + sx
					if lab[si] != ci or int(part[si]) != int(p):
						continue
					var di := (y * fw + x) * 4
					for ch in 4:
						dd[di + ch] = sd[si * 4 + ch]
						if cm != null:
							mdd[di + ch] = md[si * 4 + ch]
					break
	var img := Image.create_from_data(fw, fh, false, Image.FORMAT_RGBA8, dd)
	var msk: Image = Image.create_from_data(fw, fh, false, Image.FORMAT_RGBA8, mdd) if cm != null else null
	_ops(img, msk, ops)
	return [img, msk]


static func _ops(img: Image, msk: Image, ops: Array) -> void:
	if ops.is_empty():
		return
	var fw := img.get_width()
	var fh := img.get_height()
	var fresh := {}
	for op in ops:
		var kind: String = op[0]
		var a: Vector2 = op[1]
		var b: Vector2 = op[2]
		var col: Color = op[3]
		var sz: float = op[4]
		var pts: Array = []
		if kind == "disc":
			var r := int(maxf(1.0, sz))
			for y in range(-r, r + 1):
				for x in range(-r, r + 1):
					if x * x + y * y <= r * r + r / 2:
						pts.append([Vector2i(roundi(a.x) + x, roundi(a.y) + y), col.darkened(0.2) if x + y > 0 else col])
		elif kind == "rect":
			for y in int(maxf(1.0, b.y)):
				for x in int(maxf(1.0, b.x)):
					pts.append([Vector2i(roundi(a.x) + x, roundi(a.y) + y), col.lightened(0.2) if y == 0 else col])
		else:
			var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
			for i in n + 1:
				var p := a.lerp(b, float(i) / float(n))
				var cc := col
				if kind == "belt":
					cc = col if i % 2 == 0 else DARK
				for j in int(maxf(1.0, sz)):
					pts.append([Vector2i(roundi(p.x) + j, roundi(p.y)), cc if j == 0 else cc.darkened(0.2)])
		for pc in pts:
			var q: Vector2i = pc[0]
			if q.x < 0 or q.y < 0 or q.x >= fw or q.y >= fh:
				continue
			img.set_pixelv(q, pc[1])
			if msk != null:
				msk.set_pixelv(q, Color(0, 0, 0, 0))
			fresh[q] = true
	for q in fresh:
		for dq in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var t: Vector2i = q + dq
			if t.x >= 0 and t.y >= 0 and t.x < fw and t.y < fh and img.get_pixelv(t).a < 0.5:
				img.set_pixelv(t, OUTLINE)
				if msk != null:
					msk.set_pixelv(t, Color(0, 0, 0, 0))


## The sleeve colour of figure c: the most common opaque colour of its torso part.
static func _sleeve(rg: Dictionary, ci: int) -> Color:
	var cnt := {}
	var sd: PackedByteArray = rg.sd
	var best := DARK
	var bn := 0
	for k in (rg.lab as PackedInt32Array).size():
		if rg.lab[k] == ci and int(rg.part[k]) == P_TORSO:
			var key := sd[k * 4] * 65536 + sd[k * 4 + 1] * 256 + sd[k * 4 + 2]
			cnt[key] = int(cnt.get(key, 0)) + 1
			if int(cnt[key]) > bn:
				bn = int(cnt[key])
				best = Color8(sd[k * 4], sd[k * 4 + 1], sd[k * 4 + 2])
	return best


## Turns a pose's drawn pieces (relative to the shoulder or the hands) into cell operations.
static func _pose_ops(rg: Dictionary, ci: int, xf: Array, po: Dictionary) -> Array:
	var c: Dictionary = rg.comps[ci]
	var H: float = c.h
	var k := kof(H)
	var sh: Vector2 = xf[P_TORSO] * Vector2(float(c.cx), float(c.bot) - 0.74 * H)
	var hand: Vector2 = xf[P_FORE] * Vector2(c.fore)
	if c.has("kind") and String(c.kind) == "pistol":
		k *= 1.5
	var ops: Array = []
	for dr in po.draw:
		match String(dr[0]):
			"arm":
				ops.append(["line", sh, sh + Vector2(dr[1]), _sleeve(rg, ci), maxf(1.0, roundf(2.0 * k))])
			"nade":
				ops.append(["disc", sh + Vector2(dr[1]), Vector2.ZERO, OLIVE_D, maxf(1.0, roundf(1.6 * k))])
			"flash":
				ops.append(["disc", sh + Vector2(dr[1]), Vector2.ZERO, FLASH, maxf(1.0, roundf(1.4 * k))])
				ops.append(["disc", sh + Vector2(dr[1]), Vector2.ZERO, FLASH_W, 1.0])
			"mag":
				ops.append(["rect", hand + Vector2(dr[1]), Vector2(dr[2]), DARK.lightened(0.1), 0.0])
	return ops


## One ANIM12 frame of a single figure: cell = the base picture of one facing row (angle a).
static func soldier12(cell: Image, cm: Image, nm: String, a: float, kind: String = "rifle") -> Array:
	var rg := rig12(cell, a, true)
	if (rg.comps as Array).is_empty():
		return [cell.duplicate(), cm.duplicate() if cm != null else null]
	var c: Dictionary = rg.comps[0]
	c.ang = a
	c.kind = kind
	var po := pose12(nm, float(c.h), rg.F, dir12(a + PI / 2.0), kind)
	var xf := xf12(c, po, rg.F)
	return draw12(rg, cm, [xf], _pose_ops(rg, 0, xf, po))


static func _cell(img: Image, col: int, r: int, fw: int, fh: int) -> Image:
	if img == null:
		return null
	var c := img.get_region(Rect2i(col * fw, r * fh, fw, fh))
	if c.get_format() != Image.FORMAT_RGBA8:
		c.convert(Image.FORMAT_RGBA8)
	return c


## Shadow Coalition sheet: appends NEW12 and the same frames with the night-vision goggles down (`<name>_nvg_down`,
## drawn from the goggles-down pictures) after every existing column, on every facing row. Returns [img, mask, frames].
static func figure12(img: Image, mask: Image, fw: int, fh: int, frames: Array, rows: int, nvg: int) -> Array:
	var add: Array = []
	for n in NEW12:
		add.append(n)
	for n in NEW12:
		add.append(String(n) + "_nvg_down")
	var n0 := frames.size()
	var out := Image.create(fw * (n0 + add.size()), fh * rows, false, Image.FORMAT_RGBA8)
	out.blit_rect(img, Rect2i(0, 0, fw * n0, fh * rows), Vector2i.ZERO)
	var mo: Image = null
	if mask != null:
		mo = Image.create(fw * (n0 + add.size()), fh * rows, false, Image.FORMAT_RGBA8)
		mo.blit_rect(mask, Rect2i(0, 0, mini(fw * n0, mask.get_width()), mini(fh * rows, mask.get_height())), Vector2i.ZERO)
	for j in add.size():
		var nm := String(add[j])
		var down := nm.ends_with("_nvg_down")
		var base := nm.trim_suffix("_nvg_down")
		var src := "fire" if base == "fire_s" else "idle"
		var col := frames.find(src) + (nvg if down else 0)
		for r in rows:
			var res := soldier12(_cell(img, col, r, fw, fh), _cell(mask, col, r, fw, fh), nm, r * TAU / rows)
			out.blit_rect(res[0], Rect2i(0, 0, fw, fh), Vector2i((n0 + j) * fw, r * fh))
			if mo != null and res[1] != null:
				mo.blit_rect(res[1], Rect2i(0, 0, fw, fh), Vector2i((n0 + j) * fw, r * fh))
	return [out, mo, frames + add]


# ---------------------------------------------------------------- crews and officers (8 facing rows, squad sheets)
## id -> [weapon kind, frame sets redrawn]. Only the sets the slice-12 check failed are redrawn; idle is never touched.
const CREW12 := {"a_g71_mg_crew": ["belt", ["reload", "throw"]], "a_hmg_team": ["belt", ["reload", "throw", "crawl"]],
	"b_at_rocket_team": ["rocket", ["reload"]], "b_grenadiers": ["gl", ["reload"]],
	"b_commander": ["pistol", ["idle", "walk", "fire", "reload", "throw", "crawl"]]}
const SETS12 := {"idle": ["idle_0", "idle_1"], "walk": ["walk_0", "walk_1", "walk_2", "walk_3", "walk_4", "walk_5"],
	"fire": ["fire_s"], "reload": ["reload_0", "reload_1"], "throw": ["throw_0", "throw_1"], "crawl": ["crawl_0", "crawl_1"]}


## Returns [sheet, mask] of a crew / officer source sheet with its CREW12 sets redrawn (same columns, same rows).
static func crew12(id: String, im: Image, mk: Image, fw: int, fh: int, frames: Array) -> Array:
	var e = CREW12.get(id)
	if e == null:
		return [im, mk]
	var img := im.duplicate() as Image
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var msk: Image = null
	if mk != null:
		msk = mk.duplicate() as Image
		if msk.get_format() != Image.FORMAT_RGBA8:
			msk.convert(Image.FORMAT_RGBA8)
	var kind := String(e[0])
	var rows := img.get_height() / fh
	var ci := frames.find("idle")
	var cf := frames.find("fire_s") if frames.has("fire_s") else frames.find("fire")
	for st in e[1]:
		for nm in SETS12[st]:
			var col := frames.find(nm)
			if col < 0:
				continue
			for r in rows:
				var a := r * TAU / rows
				var res: Array
				if kind == "pistol":
					res = soldier12(_cell(im, ci, r, fw, fh), _cell(mk, ci, r, fw, fh), nm, a, "pistol")
				elif st == "reload":
					res = _crew_reload(kind, nm, _cell(im, cf, r, fw, fh), _cell(mk, cf, r, fw, fh), a)
				else:
					res = _crew_pose(nm, _cell(im, ci, r, fw, fh), _cell(mk, ci, r, fw, fh), a)
				img.blit_rect(res[0], Rect2i(0, 0, fw, fh), Vector2i(col * fw, r * fh))
				if msk != null and res[1] != null and msk.get_width() >= (col + 1) * fw:
					msk.blit_rect(res[1], Rect2i(0, 0, fw, fh), Vector2i(col * fw, r * fh))
	return [img, msk]


## Throw (one man throws, the others take cover, lower on the follow-through) and crawl (every man) for a crew.
static func _crew_pose(nm: String, cell: Image, cm: Image, a: float) -> Array:
	var rg := rig12(cell, a, false)
	var comps: Array = rg.comps
	if comps.is_empty():
		return [cell, cm]
	var F: Vector2 = rg.F
	var P := dir12(a + PI / 2.0)
	var thr := 0
	for i in comps.size():
		comps[i].ang = a
		if int(comps[i].n) > int(comps[thr].n):
			thr = i
	var xfs: Array = []
	var ops: Array = []
	for i in comps.size():
		var c: Dictionary = comps[i]
		var po: Dictionary
		if nm.begins_with("throw") and i != thr:
			po = duck12(float(c.h), F, nm == "throw_1")
		else:
			po = pose12(nm, float(c.h), F, P)
		var xf := xf12(c, po, F)
		xfs.append(xf)
		ops.append_array(_pose_ops(rg, i, xf, po))
	return draw12(rg, cm, xfs, ops)


static func _flash(c: Color) -> bool:
	return c.a > 0.3 and c.r8 >= 235 and c.g8 >= 150 and c.b8 <= 228 and c.r8 - c.b8 >= 26


## Reload of a crew-served weapon, from the firing picture with its flash taken out. belt: the gunner sits up and
## lifts the feed cover while the loader leans in with the belt (reload_0), then the gunner is back down on the gun,
## the loader crouched beside him and the new belt hanging from the feed (reload_1). rocket: the loader lifts a
## rocket (reload_0) and slides it into the rear of the launcher on the gunner's shoulder (reload_1). gl: every
## grenadier breaks his launcher open, muzzle down, a round at the breech (reload_0), then closes it (reload_1).
static func _crew_reload(kind: String, nm: String, cell: Image, cm: Image, a: float) -> Array:
	var fw := cell.get_width()
	var fh := cell.get_height()
	var skip := PackedByteArray()
	skip.resize(fw * fh)
	var fc := Vector2.ZERO
	var fn := 0
	for y in fh:
		for x in fw:
			if _flash(cell.get_pixel(x, y)):
				skip[y * fw + x] = 1
				fc += Vector2(x, y)
				fn += 1
	var rg := rig12(cell, a, false, skip)
	var comps: Array = rg.comps
	if comps.is_empty():
		return draw12(rg, cm, [], [])
	var F: Vector2 = rg.F
	var G := F / 0.79
	var P := dir12(a + PI / 2.0)
	var r0 := nm == "reload_0"
	var g := 0
	for i in comps.size():
		comps[i].ang = a
		var ci: Vector2 = comps[i].c
		var cg: Vector2 = comps[g].c
		if fn > 0:
			if ci.distance_to(fc / fn) < cg.distance_to(fc / fn):
				g = i
		elif ci.dot(F) > cg.dot(F):
			g = i
	var l := -1
	for i in comps.size():
		if i != g and (l < 0 or (comps[i].c as Vector2).distance_to(comps[g].c) < (comps[l].c as Vector2).distance_to(comps[g].c)):
			l = i
	var xfs: Array = []
	var pos: Array = []
	for i in comps.size():
		var c: Dictionary = comps[i]
		var H: float = c.h
		var po := _blank()
		po.ld = G
		if kind == "gl":
			po.fore = Vector2(0, 0.14 * H) if r0 else Vector2(0, -0.05 * H)
			po.dip = 0.35 if r0 else -0.06
			po.head = Vector2(0, 0.05 * H) if r0 else Vector2.ZERO
			po.lean = 0.12 if r0 else -0.06
			po.h = Vector2.ZERO if r0 else Vector2(0, -0.05 * H)
		elif i == g:
			po.h = Vector2(0, -0.08 * H) if r0 else Vector2(0, 0.05 * H)
			po.lean = -0.14 if r0 else 0.16
			po.head = Vector2(0, -0.04 * H) if r0 else Vector2(0, 0.03 * H)
		elif i == l:
			var D: Vector2 = ((comps[g].c as Vector2) - (c.c as Vector2)).normalized()
			po.ld = D
			po.h = D * 0.05 * H if r0 else Vector2(0, 0.22 * H) + D * 0.08 * H
			po.lean = 0.3 if r0 else 0.45
			po.fore = D * 0.12 * H + (Vector2(0, -0.1 * H) if r0 and kind == "rocket" else Vector2.ZERO)
		else:
			po.head = Vector2.ZERO if r0 else P * maxf(1.0, 0.06 * H)   # the third man watches the flank
			po.h = Vector2.ZERO if r0 else Vector2(0, 0.06 * H)
		pos.append(po)
		xfs.append(xf12(c, po, F))
	var ops: Array = []
	var cgd: Dictionary = comps[g]
	var Hg: float = cgd.h
	var hand: Vector2 = xfs[g][P_FORE] * Vector2(cgd.fore)
	var p := hand + ((fc / fn - hand) * 0.3 if fn > 0 else G * 0.1 * Hg)
	if kind == "gl":
		if r0:
			for i in comps.size():
				ops.append(["disc", xfs[i][P_FORE] * Vector2(comps[i].fore) + Vector2(0, -1), Vector2.ZERO, BRASS, 1.0])
	elif kind == "belt":
		if r0:
			ops.append(["line", p, p - G * 0.05 * Hg + Vector2(0, -0.25 * Hg), STEEL, 1.0])
			var lh: Vector2 = (xfs[l][P_FORE] * Vector2(comps[l].fore)) if l >= 0 else p - G * 0.3 * Hg + Vector2(0, 0.2 * Hg)
			ops.append(["belt", lh, p, BRASS, 1.0])
		else:
			ops.append(["belt", p, p + Vector2(-G.x * 0.1 * Hg, 0.32 * Hg), BRASS, 1.0])
	elif kind == "rocket":
		var head: Vector2 = xfs[g][P_HEAD] * Vector2(float(cgd.cx), float(cgd.top) + 2.0)
		var rear := head + Vector2(0, 0.14 * Hg) - G * 0.12 * Hg   # back end of the tube on the gunner's shoulder
		if r0:
			var cl: Dictionary = comps[l] if l >= 0 else cgd
			var s0: Vector2 = xfs[l if l >= 0 else g][P_TORSO] * Vector2(float(cl.cx), float(cl.bot) - 0.74 * float(cl.h))
			ops.append(["line", s0 - G * 0.18 * Hg, s0 + G * 0.22 * Hg, OLIVE, 2.0])
			ops.append(["disc", s0 + G * 0.22 * Hg, Vector2.ZERO, DARK, 1.0])
		else:
			ops.append(["line", rear - G * 0.3 * Hg, rear, OLIVE, 2.0])
			ops.append(["disc", rear - G * 0.3 * Hg, Vector2.ZERO, DARK, 1.0])
	return draw12(rg, cm, xfs, ops)
