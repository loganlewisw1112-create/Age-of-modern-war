extends SceneTree
## G13 slice 5 AIR-01: the surface works of the air wing, drawn with the project's own renderer (the kit of the approved floors) at true size, 4 m a tile.
##   godot --headless --path . -s tools/art/g13_air_portal.gd -- --set=big,ramp,cradle,guns,pad      (writes assets/art/g13_air/portal/ and pad/)
## A portal is drawn from parts the game moves itself, so nothing pops between frames:
##   well      the bore under the iris: lining, ribs, guide rails, lamps (frame 0 rest, 1 a launch is booked)
##   blade_i   the armoured iris blades; each slides sideways along its neighbour's edge, so the opening is always one closed polygon (BLADES below)
##   collar    the blast collar, back and front half; it rises out of the ground as the iris opens
##   skin      what lies over the apron: earth, stones, dry grass, gun lids
## *_cover is the camouflage of a part, near white: the game multiplies it with the colour of the ground the portal lies in, so a shut portal looks like that ground.
##   scar, ruin   damage over it, and what is left of it. site: the excavation while it is built.
## Every picture has the portal's middle at its pivot, on the ground. All shapes repeat every quarter turn, so one set serves the four camera views.
const K = preload("res://tools/art/g13_floor_kit.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")

const OUT := "res://assets/art/g13_air/"
const SETS := {   # size in tiles; r the opening, ro the collar's outer edge, tiles; n blades; h height of the collar, metres; cells: drone launch cells in the collar
	"big": {"size": 13, "r": 5.2, "ro": 6.15, "n": 8, "h": 1.8, "guns": [[-5.45, -5.45], [5.45, -5.45], [-5.45, 5.45], [5.45, 5.45]], "domes": [0.0, PI], "cells": 8},
	"cradle": {"size": 9, "r": 3.6, "ro": 4.25, "n": 8, "h": 1.5, "guns": [[-3.75, -3.75], [3.75, 3.75]], "domes": [PI], "cells": 0},
	"ramp": {"size": 6, "r": 2.2, "ro": 2.7, "n": 6, "h": 1.2, "guns": [[-2.45, -2.45], [2.45, 2.45]], "domes": [PI], "cells": 0}}
const THICK := 1.1               # of a blade, metres
const STEEL := Color8(78, 84, 88)
const STEEL_L := Color8(118, 125, 128)
const STEEL_D := Color8(46, 50, 54)
const BLACK := Color8(30, 33, 36)
const GUNM := Color8(54, 59, 63)
const CONC := Color8(112, 114, 108)
const CONC_D := Color8(78, 80, 77)
const YEL := Color8(206, 164, 52)
const UPV := Vector3(0, 0, 1)
const LID := 0.62                # radius of a gun's lid, tiles

var W := 0
var H := 0
var ORG := Vector2.ZERO
var recs := {}
var nz := FastNoiseLite.new()
var nz2 := FastNoiseLite.new()


func _init() -> void:
	var what: Array = ["big", "ramp", "cradle", "guns", "pad"]
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--set="):
			what = Array(s.substr(6).split(","))
	nz.seed = 13
	nz.frequency = 0.9
	nz.fractal_octaves = 3
	nz2.seed = 77
	nz2.frequency = 6.0
	for w: String in what:
		recs = {}
		if w == "pad":
			_pad()
		elif w == "guns":
			_guns()
		else:
			_portal(w, SETS[w])
	quit()


# ================================================================== plumbing
func _view(w: int, h: int, o: Vector2) -> void:
	W = w
	H = h
	ORG = o


func _iso(x: float, y: float, z := 0.0) -> Vector2:
	return ORG + Vector2((x - y) * 32.0, (x + y) * 16.0 - z * 9.8)


func _tile(px: int, py: int, z := 0.0) -> Vector2:
	var q := Vector2(px + 0.5, py + 0.5 + z * 9.8) - ORG
	return Vector2(q.x / 64.0 + q.y / 32.0, q.y / 32.0 - q.x / 64.0)


func _blank() -> Image:
	return Image.create(W, H, false, Image.FORMAT_RGBA8)


func _shot(build: Callable, line := true) -> Image:
	K.ORG = ORG
	K.CW = W
	K.CH = H
	K._T = M.pose(ORG, 0.0)
	var S: Array = []
	build.call(S)
	var cv = P.Canvas.new(W, H)
	M.render_z(cv, S, ORG, 5)
	if line:
		C.selout(cv)
	return cv.img


## A flat surface at height z, pixel by pixel: f(tile point) -> colour (clear outside the shape).
func _flat(f: Callable, z := 0.0) -> Image:
	var im := _blank()
	for y in H:
		for x in W:
			var c: Color = f.call(_tile(x, y, z))
			if c.a > 0.0:
				im.set_pixel(x, y, c)
	return im


func _over(dst: Image, src: Image) -> Image:
	dst.blend_rect(src, Rect2i(0, 0, W, H), Vector2i.ZERO)
	return dst


func _keep(im: Image, f: Callable, z := 0.0) -> Image:
	for y in H:
		for x in W:
			if im.get_pixel(x, y).a > 0.0 and not f.call(_tile(x, y, z)):
				im.set_pixel(x, y, Color(0, 0, 0, 0))
	return im


func _save(dir: String, name: String, frames: Array, more := {}) -> void:
	var u := Rect2i()
	for im: Image in frames:
		var r := im.get_used_rect()
		if r.size != Vector2i.ZERO:
			u = r if u.size == Vector2i.ZERO else u.merge(r)
	var img := Image.create(u.size.x * frames.size(), u.size.y, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		img.blit_rect(frames[i], u, Vector2i(i * u.size.x, 0))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + dir))
	img.save_png(ProjectSettings.globalize_path(OUT + dir + "/" + name + ".png"))
	var rec := {"file": dir + "/" + name + ".png", "w": u.size.x, "h": u.size.y, "frames": frames.size(), "pivot": [int(ORG.x) - u.position.x, int(ORG.y) - u.position.y]}
	rec.merge(more)
	recs[name] = rec
	print("G13_AIR_PORTAL %s/%s %dx%d x%d" % [dir, name, u.size.x, u.size.y, frames.size()])


func _write(dir: String, name: String, head: Dictionary) -> void:
	var f := FileAccess.open(ProjectSettings.globalize_path(OUT + dir + "/" + name + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(head.merged({"parts": recs}), " ", true))
	f.close()


# ================================================================== surfaces
## Camouflage: earth with tufts, stones and leaf litter as light and shade round white. The game gives it the ground's colour.
func _earth(p: Vector2) -> Color:
	var g := 0.86 + 0.16 * nz.get_noise_2d(p.x * 1.4, p.y * 1.4) + 0.2 * nz2.get_noise_2d(p.x * 1.6, p.y * 1.6)
	var tuft := nz2.get_noise_2d(p.x * 3.0 + 40.0, p.y * 3.0)
	if tuft > 0.42:
		g *= 0.72
	elif tuft < -0.5:
		g *= 1.14
	g = clampf(g, 0.45, 1.0)
	return Color(g, g, g * 0.985, 1.0)


## The camouflage's own brightness: the game divides by it, so that the cover comes out as bright as the ground beside it.
func _mean() -> float:
	var t := 0.0
	for i in 1600:
		t += _earth(Vector2(i % 40, i / 40) * 0.31).g
	return snappedf(t / 1600.0, 0.001)


func _concrete(p: Vector2, base := CONC) -> Color:
	var g := 1.0 + 0.1 * nz.get_noise_2d(p.x * 2.0, p.y * 2.0) + 0.1 * nz2.get_noise_2d(p.x * 2.0, p.y * 2.0)
	return Color(base.r * g, base.g * g, base.b * g)


# ================================================================== a portal
func _u(a: float) -> Vector2:
	return Vector2(cos(a), sin(a))


## Blade i of n covers the sector a .. a + step when shut and slides along `way`, square to the sector's middle. Neighbours keep touching along their edge.
static func blade_way(i: int, n: int) -> Vector2:
	var step := TAU / n
	return Vector2.from_angle((i + 0.5) * step + PI * 0.5)


## How far a blade slides until its edge has left the opening, tiles.
static func blade_go(r: float, n: int) -> float:
	return r / cos(PI / n) + 0.12


func _portal(name: String, D: Dictionary) -> void:
	var r: float = D.r
	var ro: float = D.ro
	var n: int = D.n
	var half := float(D.size) * 0.5
	var dir := "portal"
	_view(int(D.size) * 64 + 90, int(D.size) * 32 + 150, Vector2(int(D.size) * 32 + 45, int(D.size) * 16 + 90))
	var inside := func(p: Vector2) -> bool: return p.length() <= r + 0.02
	_save(dir, name + "_well", range(2).map(func(i): return _keep(_well(r, i), inside)))
	var go := blade_go(r, n)
	var vw := [W, H, ORG]
	_view(int(r * 200) + 80, int(r * 100) + 120, Vector2(int(r * 100) + 40, int(r * 50) + 40))
	for i in n:
		_blade(dir, name, i, n, r, go)
	_view(vw[0], vw[1], vw[2])
	_collar(dir, name, D)
	# the apron: earth that thins out to nothing at the edge, stones on it, the gun lids in it
	var lids: Array = (D.guns as Array).map(func(g): return Vector2(g[0], g[1]))
	var skin := func(p: Vector2) -> Color:
		if p.length() < ro:
			return Color(0, 0, 0, 0)
		var e := minf(half - absf(p.x), half - absf(p.y))
		if e <= 0.0:
			return Color(0, 0, 0, 0)
		var c := _earth(p)
		c.a = clampf(e * 1.4 + 0.9 * nz.get_noise_2d(p.x * 3.0, p.y * 3.0), 0.0, 1.0) * 0.6
		c.a = maxf(c.a, clampf(1.0 - (p.length() - ro) * 1.6, 0.0, 1.0))
		for l: Vector2 in lids:
			var q := p.distance_to(l)
			if q < LID:
				return Color(0, 0, 0, 0)
			if q < LID + 0.09:
				return Color(0.42, 0.42, 0.42, 0.75)
		return c
	_save(dir, name + "_skin_cover", [_flat(skin)])
	# shut: one unbroken cover over blades and collar, the seams no more than cracks in dry earth
	_save(dir, name + "_shut_cover", [_flat(func(p: Vector2) -> Color:
		var q := p.length()
		if q > ro + 0.02:
			return Color(0, 0, 0, 0)
		var c := _earth(p)
		var k := fposmod(p.angle() + 0.02 * nz2.get_noise_2d(p.x * 3.0, p.y * 3.0), TAU / n)
		var seam := q < r and minf(k, TAU / n - k) * q < 0.03 or absf(q - r) < 0.03
		return Color(c.r * 0.8, c.g * 0.8, c.b * 0.8) if seam and nz.get_noise_2d(p.x * 3.0, p.y * 3.0) > -0.25 else c)])
	_save(dir, name + "_props", [_props(D, half)])
	_save(dir, name + "_scar", [_scar(D, half, false)])
	_save(dir, name + "_ruin", [_ruin(D, half)])
	_save(dir, name + "_site", [_site(D, half)])
	_write(dir, name, {"size": D.size, "r": r, "ro": ro, "n": n, "h": D.h, "go": go, "thick": THICK, "lid": LID, "guns": D.guns, "domes": D.domes, "cells": D.cells, "mean": _mean(),
		"note": "pivot = the middle of the portal on the ground; *_cover is multiplied with the ground's colour"})


## The bore seen through the opening: only its far wall can be seen. f 1: amber launch lamps.
func _well(r: float, f: int) -> Image:
	var back := _flat(func(p: Vector2) -> Color: return Color8(6, 8, 10) if p.length() <= r + 0.05 else Color(0, 0, 0, 0))
	var deep := r * 11.6 + 1.0      # metres of the far wall the opening shows
	var walls := _shot(func(S):
		var pt := M.part(S, 0)
		var n := 32
		var rows := int(deep / 1.5)
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var mid := _u((a + b) * 0.5)
			if mid.x + mid.y > 0.35:
				continue
			for j in rows:
				var z := -1.5 * j
				var g := 0.95 * pow(0.93, j) * (0.78 + 0.22 * absf(mid.x - mid.y))
				var c := (CONC if j % 4 != 3 else STEEL)
				c = Color(c.r * g, c.g * g, c.b * g * 1.04)
				K.pg(pt, [_v(a, r, z), _v(b, r, z), _v(b, r, z - 1.5), _v(a, r, z - 1.5)], c, Vector3.ZERO)
				if j % 4 == 3:       # a rib with its lamps
					K.ln(pt, _v(a, r, z), _v(b, r, z), Color(c.r * 1.35, c.g * 1.35, c.b * 1.35), Vector3.ZERO)
					K.ln(pt, _v(a, r, z - 1.5), _v(b, r, z - 1.5), Color(c.r * 0.4, c.g * 0.4, c.b * 0.4), Vector3.ZERO)
					if i % 2 == 0:
						var col := Color(1.0, 0.7, 0.24) if f == 1 else Color(0.8, 0.9, 0.95)
						K.pg(pt, [_v(a + 0.05, r - 0.04, z - 0.5), _v(a + 0.13, r - 0.04, z - 0.5), _v(a + 0.13, r - 0.04, z - 1.0), _v(a + 0.05, r - 0.04, z - 1.0)], col.darkened(0.12 + j * 0.02), Vector3.ZERO)
				else:
					K.ln(pt, _v(a, r, z), _v(a, r, z - 1.5), Color(c.r * 0.8, c.g * 0.8, c.b * 0.8), Vector3.ZERO)
		for k in 4:                  # guide rails of the lift decks
			var a := PI + PI * 0.25 + (k - 1.5) * 0.42
			for s in [-0.03, 0.03]:
				K.pg(pt, [_v(a + s - 0.012, r - 0.04, 0.0), _v(a + s + 0.012, r - 0.04, 0.0), _v(a + s + 0.012, r - 0.04, -deep), _v(a + s - 0.012, r - 0.04, -deep)], STEEL_D.darkened(0.25), Vector3.ZERO), false)
	_over(back, walls)
	if f == 1:
		for y in H:
			for x in W:
				var c := back.get_pixel(x, y)
				if c.a > 0.0:
					back.set_pixel(x, y, Color(minf(1.0, c.r * 1.05), c.g * 0.99, c.b * 0.95, c.a))
	return back


func _v(a: float, r: float, z: float) -> Vector3:
	return Vector3(cos(a) * r, sin(a) * r, z)


func _blade(dir: String, name: String, i: int, n: int, r: float, go: float) -> void:
	var step := TAU / n
	var a := i * step
	var way := blade_way(i, n)
	var reach := func(p: Vector2) -> bool:                       # the part of it that ever shows in the opening
		return p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2.ZERO, -way * go)) <= r + 0.3
	var far := 2.3 * r
	var on := func(p: Vector2) -> bool:
		var k := fposmod(p.angle() - a, TAU)
		return k <= step and reach.call(p)
	var plate := func(p: Vector2) -> Color:                      # the armour under the camouflage: seen as a dark rim along both edges
		if not on.call(p):
			return Color(0, 0, 0, 0)
		var c := _concrete(p, STEEL)
		return c
	var im := _blank()
	_over(im, _shot(func(S):                                     # the two edges that face the opening, a hand's breadth of teeth on them
		var pt := M.part(S, 0)
		for e: float in [a, a + step]:
			var d := Vector2.from_angle(e)
			var nl := d.orthogonal() * (1.0 if e == a else -1.0)     # out of the blade
			nl = -nl if nl.dot(Vector2.from_angle(a + step * 0.5)) > 0.0 else nl
			if nl.x + nl.y <= 0.02:
				continue
			var g := 0.62 + 0.3 * absf(nl.x)
			var m := 22
			for j in m:
				var p0 := d * (far * j / m)
				var p1 := d * (far * (j + 1) / m)
				if not reach.call((p0 + p1) * 0.5):
					continue
				var c := Color(STEEL.r * g, STEEL.g * g, STEEL.b * g) if j % 2 == 0 else Color(STEEL_L.r * g, STEEL_L.g * g, STEEL_L.b * g)
				K.pg(pt, [Vector3(p0.x, p0.y, 0), Vector3(p1.x, p1.y, 0), Vector3(p1.x, p1.y, -THICK), Vector3(p0.x, p0.y, -THICK)], c, Vector3.ZERO)
				K.pg(pt, [Vector3(p0.x, p0.y, -THICK * 0.62), Vector3(p1.x, p1.y, -THICK * 0.62), Vector3(p1.x, p1.y, -THICK), Vector3(p0.x, p0.y, -THICK)], STEEL_D.darkened(0.3), Vector3.ZERO), false))
	_over(im, _flat(plate))
	_save(dir, "%s_blade_%d" % [name, i], [im], {"way": [way.x, way.y]})
	var cover := func(p: Vector2) -> Color:
		if not on.call(p):
			return Color(0, 0, 0, 0)
		var k := fposmod(p.angle() - a, TAU)
		var edge := p.length() * minf(sin(minf(k, PI * 0.5)), sin(minf(step - k, PI * 0.5)))
		var ragged := 0.045 + 0.05 * absf(nz2.get_noise_2d(p.x * 2.0, p.y * 2.0))
		if edge < ragged:
			return Color(0, 0, 0, 0)
		var c := _earth(p)
		if edge < ragged + 0.05:
			c = Color(c.r * 0.7, c.g * 0.7, c.b * 0.7)
		return c
	_save(dir, "%s_blade_%d_cover" % [name, i], [_flat(cover)])


## The collar with its top at ground level (the game lifts it by up to `h`): armour segments, drone cells, a warning band inside.
func _collar(dir: String, name: String, D: Dictionary) -> void:
	var r: float = D.r
	var ro: float = D.ro
	var h: float = D.h
	var segs := 32 if ro > 4.0 else 24
	var ring := func(S: Array) -> void:
		var pt := M.part(S, 0)
		for i in segs:
			var a := TAU * i / segs
			var b := TAU * (i + 1) / segs
			var mid := _u((a + b) * 0.5)
			var lit := 0.72 + 0.26 * (mid.x * 0.35 - mid.y * 0.2 + 0.4)
			if mid.x + mid.y < 0.12:                             # inner face, far side
				var c := Color(STEEL.r * lit, STEEL.g * lit, STEEL.b * lit)
				K.pg(pt, [_v(a, r, 0), _v(b, r, 0), _v(b, r, -h - 0.3), _v(a, r, -h - 0.3)], c.darkened(0.12 if i % 2 == 0 else 0.2), Vector3.ZERO)
				K.pg(pt, [_v(a, r, -0.12), _v(b, r, -0.12), _v(b, r, -0.5), _v(a, r, -0.5)], YEL.darkened(0.2) if i % 2 == 0 else BLACK, Vector3.ZERO)
			if mid.x + mid.y > -0.12:                            # outer face, near side, leaning like a wave breaker
				var c := Color(STEEL.r * lit, STEEL.g * lit, STEEL.b * lit)
				K.pg(pt, [_v(a, ro - 0.06, 0), _v(b, ro - 0.06, 0), _v(b, ro, -h - 0.1), _v(a, ro, -h - 0.1)], c if i % 2 == 0 else c.darkened(0.08), Vector3.ZERO)
				K.ln(pt, _v(a, ro - 0.06, 0), _v(a, ro, -h), STEEL_D, Vector3.ZERO)
				K.ln(pt, _v(a, ro - 0.05, -0.08), _v(b, ro - 0.05, -0.08), STEEL_L, Vector3.ZERO)
	var top := func(p: Vector2) -> Color:
		var q := p.length()
		if q < r or q > ro - 0.05:
			return Color(0, 0, 0, 0)
		var k := fposmod(p.angle(), TAU / segs) * q
		var c := _concrete(p, STEEL)
		if q < r + 0.07 or q > ro - 0.13:
			c = STEEL_L
		elif k < 0.035:
			c = STEEL_D
		elif q < r + 0.2:
			c = YEL if int(p.angle() / TAU * segs * 2.0 + 1000.0) % 2 == 0 else BLACK
		for i in int(D.cells):                                   # the drones' launch cells
			var at := _u((i + 0.5) * TAU / int(D.cells)) * (r + ro) * 0.5
			var e := p.distance_to(at)
			if e < 0.24:
				c = BLACK if e > 0.19 else (STEEL_D if absf((p - at).dot(_u(i * 1.7))) > 0.02 else STEEL_L)
		return c
	var all := _shot(ring, false)
	_over(all, _flat(top))
	var cover := _flat(func(p: Vector2) -> Color:
		var q := p.length()
		var rag := 0.05 * absf(nz2.get_noise_2d(p.x * 2.0, p.y * 2.0))
		return _earth(p) if q > r + 0.03 + rag and q < ro - 0.02 else Color(0, 0, 0, 0))
	for part in [["back", func(p: Vector2) -> bool: return p.x + p.y < 0.0], ["front", func(p: Vector2) -> bool: return p.x + p.y >= 0.0]]:
		_save(dir, name + "_collar_" + part[0], [_keep(all.duplicate(), part[1])])
		_save(dir, name + "_collar_%s_cover" % part[0], [_keep(cover.duplicate(), part[1])])


## Loose things on the apron that keep their own colour: rocks, dry bushes, a vent under a net. Nothing a man would call a door.
func _props(D: Dictionary, half: float) -> Image:
	var rg := RandomNumberGenerator.new()
	rg.seed = 5 + int(D.size)
	var spots: Array = []
	for t in int(D.size) * 9:
		var p := Vector2(rg.randf_range(-half + 0.3, half - 0.3), rg.randf_range(-half + 0.3, half - 0.3))
		if p.length() < float(D.ro) + 0.25 or not (D.guns as Array).all(func(g): return p.distance_to(Vector2(g[0], g[1])) > LID + 0.35):
			continue
		spots.append(p)
	return _shot(func(S):
		for p: Vector2 in spots:
			var pt := M.part(S, 1)
			if rg.randf() < 0.55:
				var s := rg.randf_range(0.2, 0.7)
				K.cz(pt, p.x, p.y, 0.0, s * 0.8, s, Color8(118, 114, 104).darkened(rg.randf() * 0.3), 6, s * 0.55)
			else:
				for i in 7:
					var a := rg.randf() * TAU
					K.ln(pt, Vector3(p.x, p.y, 0), Vector3(p.x + cos(a) * 0.12, p.y + sin(a) * 0.12, rg.randf_range(0.5, 1.2)), Color8(96, 92, 58).lightened(rg.randf() * 0.2)))


## Damage: soot, craters and cracks over everything.
func _scar(D: Dictionary, half: float, _all: bool) -> Image:
	var rg := RandomNumberGenerator.new()
	rg.seed = 21
	var hits: Array = []
	for i in 5 + int(D.size) / 2:
		var a := rg.randf() * TAU
		hits.append([_u(a) * rg.randf_range(float(D.r) * 0.75, half * 0.98), rg.randf_range(0.35, 1.0) * float(D.size) / 13.0 + 0.1])
	var im := _flat(func(p: Vector2) -> Color:
		var k := 0.0
		var core := false
		for q in hits:
			var e := p.distance_to(q[0]) / (float(q[1]) * (1.0 + 0.35 * nz.get_noise_2d(p.x * 3.0, p.y * 3.0)))
			k = maxf(k, 1.0 - e / 1.9)
			core = core or e < 0.45
		if absf(p.x) > half or absf(p.y) > half or k <= 0.0:
			return Color(0, 0, 0, 0)
		var c := Color8(20, 18, 17, int(210.0 * clampf(k * 1.5, 0.0, 1.0)))
		if core:
			c = Color8(46, 42, 38) if nz2.get_noise_2d(p.x * 3.0, p.y * 3.0) > 0.0 else Color8(14, 13, 13)
		c.a *= clampf(minf(half - absf(p.x), half - absf(p.y)) * 1.6, 0.0, 1.0)
		return c)
	return _over(im, _shot(func(S):
		for q in hits:
			for i in 5:
				var pt := M.part(S, 1)
				var p: Vector2 = q[0] + _u(rg.randf() * TAU) * float(q[1]) * rg.randf_range(0.5, 1.2)
				if absf(p.x) < half and absf(p.y) < half:
					var s := rg.randf_range(0.25, 0.7)
					K.bx(pt, p.x - s * 0.2, p.x + s * 0.2, p.y - s * 0.14, p.y + s * 0.14, 0.0, s, STEEL_D if i % 2 == 0 else CONC_D)))


## What is left when it is destroyed: the bore choked with broken armour, a torn ring round it.
func _ruin(D: Dictionary, half: float) -> Image:
	var r: float = D.r
	var ro: float = D.ro
	var rg := RandomNumberGenerator.new()
	rg.seed = 8
	var im := _flat(func(p: Vector2) -> Color:
		var q := p.length() + 0.5 * nz.get_noise_2d(p.x * 1.2, p.y * 1.2)
		if q < r:
			var g := 0.5 + 0.5 * q / r + 0.25 * nz2.get_noise_2d(p.x, p.y)
			return Color(0.12 * g, 0.115 * g, 0.11 * g)
		if q > half:
			return Color(0, 0, 0, 0)
		var c := _concrete(p, Color8(70, 66, 60))
		c.a = clampf((half - q) * 1.3, 0.0, 1.0)
		return c)
	return _over(im, _shot(func(S):
		for i in 24:
			if rg.randf() < 0.35:
				continue
			var a := TAU * i / 24.0
			var pt := M.part(S, 1)
			var up := rg.randf_range(0.3, float(D.h) + 0.6)
			K.pg(pt, [_v(a, r + 0.1, 0), _v(a + 0.24, r + 0.1, 0), _v(a + 0.22, ro, up), _v(a + 0.03, ro, up * 0.8)], STEEL_D.lightened(rg.randf() * 0.12), Vector3.ZERO)
			K.pg(pt, [_v(a + 0.03, ro, up * 0.8), _v(a + 0.22, ro, up), _v(a + 0.24, ro + 0.1, 0), _v(a, ro + 0.1, 0)], STEEL.darkened(0.25), Vector3.ZERO)
		for i in int(D.size) * 7:
			var pt := M.part(S, 2)
			var p := _u(rg.randf() * TAU) * rg.randf_range(0.0, half * 0.96)
			var s := rg.randf_range(0.4, 1.6)
			K.bx(pt, p.x - s * 0.2, p.x + s * 0.2, p.y - s * 0.12, p.y + s * 0.12, 0.0, s * 0.6, [STEEL_D, CONC_D, Color8(60, 48, 40), BLACK][i % 4])))


## The excavation: bare earth, a shored edge, marker posts.
func _site(D: Dictionary, half: float) -> Image:
	var ro: float = D.ro
	var im := _flat(func(p: Vector2) -> Color:
		if absf(p.x) > half or absf(p.y) > half:
			return Color(0, 0, 0, 0)
		var c := _concrete(p, Color8(106, 86, 62))
		var track := absf(fposmod(p.angle() * 9.0 + p.length() * 2.0, 1.0) - 0.5)
		if p.length() > ro + 0.2 and track < 0.06:
			c = c.darkened(0.18)
		if p.length() < ro:
			c = c.darkened(0.45)
		c.a = clampf(minf(half - absf(p.x), half - absf(p.y)) * 3.0, 0.0, 1.0)
		return c)
	return _over(im, _shot(func(S):
		var n := 28
		for i in n:
			var a := TAU * i / n
			var pt := M.part(S, 1)
			if cos(a) + sin(a) < 0.1:
				K.pg(pt, [_v(a, ro, 0), _v(a + TAU / n, ro, 0), _v(a + TAU / n, ro, -1.6), _v(a, ro, -1.6)], Color8(96, 82, 58).darkened(0.2 + 0.1 * (i % 2)), Vector3.ZERO)
			if i % 4 == 0:
				K.rod(pt, _v(a, ro + 0.18, 0), _v(a, ro + 0.18, 1.1), 0.09, YEL)))


# ================================================================== guns (shared by all sets)
## Pop-up turret: an armoured drum with twin heavy machine guns, its roof is the lid. Point-defence dome: a ball with a lens. 8 facings, row = yaw / 45 deg.
func _guns() -> void:
	_view(120, 110, Vector2(60, 66))
	for hurt in [false, true]:
		var rows: Array = []
		for f in 3:                  # at rest, left barrel back, right barrel back
			for k in 8:
				rows.append(_shot(func(S): _turret(S, k * PI / 4.0, f, hurt)))
		_grid("guns", "turret" + ("_hurt" if hurt else ""), rows, 8)
	_save("portal", "turret_cover", [_flat(func(p: Vector2) -> Color:
		return _earth(p + Vector2(5, 5)) if p.length() < LID - 0.06 else Color(0, 0, 0, 0))])
	_save("portal", "turret_stub", [_shot(func(S):
		var pt := M.part(S, 0)
		K.cz(pt, 0, 0, -0.4, 0.5, 2.0, BLACK, 14)
		for i in 5:
			K.beam(pt, Vector3(0, 0, 0.3), Vector3(cos(i * 1.4) * 0.45, sin(i * 1.4) * 0.45, 0.8 + 0.3 * (i % 2)), 0.25, 0.12, STEEL_D))])
	var domes: Array = []
	for k in 8:
		domes.append(_shot(func(S): _dome(S, k * PI / 4.0)))
	_grid("guns", "dome", domes, 8)
	_write("portal", "guns", {"turret_h": 2.6, "dome_h": 1.9, "muzzle": [4.4, 0.45, 1.6], "note": "sheets: a column a facing (yaw / 45 deg), a row a frame; feet at the pivot"})


func _grid(_d: String, name: String, cells: Array, cols: int) -> void:
	var img := Image.create(W * cols, H * (cells.size() / cols), false, Image.FORMAT_RGBA8)
	for i in cells.size():
		img.blit_rect(cells[i], Rect2i(0, 0, W, H), Vector2i((i % cols) * W, (i / cols) * H))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "portal"))
	img.save_png(ProjectSettings.globalize_path(OUT + "portal/" + name + ".png"))
	recs[name] = {"file": "portal/" + name + ".png", "w": W, "h": H, "cols": cols, "frames": cells.size() / cols, "pivot": [int(ORG.x), int(ORG.y)]}
	print("G13_AIR_PORTAL portal/%s %dx%d x%d" % [name, W, H, cells.size()])


func _turret(S: Array, yaw: float, f: int, hurt: bool) -> void:
	var pt := M.part(S, 0)
	var T := M.pose(ORG, yaw)
	var L = K.L
	var steel: Array = L.rp(STEEL_D if hurt else GUNM)
	var dark: Array = L.rp(BLACK)
	L.cylz(pt, T, 0, 0, -0.2, 1.0, 2.1, dark, 16, {}, 2.1)                       # the drum it rides in
	L.cylz(pt, T, 0, 0, 1.0, 1.15, 2.25, L.rp(STEEL_D), 16, {}, 2.25)
	L.bx(pt, T, -1.7, 1.2, -1.45, 1.45, 1.15, 2.3, steel)                           # the gun house
	L.bx(pt, T, 1.2, 1.75, -1.0, 1.0, 1.2, 2.05, steel)                             # mantlet
	for s in [-1.0, 1.0]:
		var back := 0.45 if (f == 1 and s < 0.0) or (f == 2 and s > 0.0) else 0.0
		var q := M.part(S, 0)
		L.rod(q, T, Vector3(1.5 - back, 0.45 * s, 1.6), Vector3(4.4 - back, 0.45 * s, 1.6 if not hurt or s < 0.0 else 1.1), 0.15, dark)
		L.bx(q, T, 3.9 - back, 4.45 - back, 0.45 * s - 0.17, 0.45 * s + 0.17, 1.45, 1.76, dark)
	L.bx(pt, T, 0.3, 0.8, -0.35, 0.35, 2.3, 2.62, dark)                             # sight
	M.dpoly(pt, T, [Vector3(0.81, -0.22, 2.36), Vector3(0.81, 0.22, 2.36), Vector3(0.81, 0.22, 2.56), Vector3(0.81, -0.22, 2.56)], Color8(150, 40, 34) if not hurt else BLACK, Vector3(cos(yaw), sin(yaw), 0))


func _dome(S: Array, yaw: float) -> void:
	var pt := M.part(S, 0)
	var T := M.pose(ORG, yaw)
	var L = K.L
	L.cylz(pt, T, 0, 0, -0.2, 0.45, 1.05, L.rp(BLACK), 14, {}, 1.05)
	for i in 4:                                                                     # the ball in four rings
		var a := i * PI / 8.0
		var b := (i + 1) * PI / 8.0
		L.cylz(pt, T, 0, 0, 0.5 + 0.95 * sin(a), 0.5 + 0.95 * sin(b), 0.95 * cos(a), L.rp(GUNM if i > 0 else STEEL_D), 14, {}, maxf(0.05, 0.95 * cos(b)))
	var q := M.part(S, 1)
	L.bx(q, T, 0.72, 1.1, -0.34, 0.34, 0.66, 1.3, L.rp(BLACK))
	M.dpoly(q, T, [Vector3(1.11, -0.2, 0.8), Vector3(1.11, 0.2, 0.8), Vector3(1.11, 0.2, 1.18), Vector3(1.11, -0.2, 1.18)], Color8(120, 190, 220), Vector3(cos(yaw), sin(yaw), 0))


# ================================================================== the aircraft pad, 8 x 8 tiles (32 m), its lift 26.4 m square
func _pad() -> void:
	var half := 4.0
	var hole := 3.3
	_view(8 * 64 + 60, 8 * 32 + 330, Vector2(8 * 32 + 30, 8 * 16 + 300))
	var slab := func(i: int) -> Image:
		var im := _flat(func(p: Vector2) -> Color:
			var e := maxf(absf(p.x), absf(p.y))
			if e > half or e < hole:
				return Color(0, 0, 0, 0)
			var c := _concrete(p, Color8(66, 69, 70))
			var j := minf(fposmod(p.x + 4.0, 2.0), fposmod(p.y + 4.0, 2.0))
			if j < 0.03:
				c = c.darkened(0.35)
			if e > half - 0.07:
				c = STEEL
			elif e < hole + 0.16:
				c = YEL if int((p.x + p.y + 20.0) * 2.5) % 2 == 0 else BLACK
			return c)
		return _over(im, _shot(func(S):
			for a in 4:
				for b in 5:
					var q := Vector2(-3.65 + b * 7.3 / 4.0, -3.65).rotated(a * PI * 0.5)
					if b == 4:
						continue
					var pt := M.part(S, 1)
					K.cz(pt, q.x, q.y, 0.0, 0.22, 0.34, BLACK, 8)
					var on := i == 1 or (i == 2 and (a * 4 + b) % 2 == 0)
					K.cz(pt, q.x, q.y, 0.22, 0.4, 0.2, Color8(120, 220, 255) if on else Color8(66, 84, 92), 6)
					if on:
						K.glow(pt, Vector3(q.x, q.y, 0.1), 1.1, Color(0.4, 0.8, 1.0, 0.25)), false))
	_save("pad", "slab", range(3).map(slab), {"frames_are": ["lamps off", "lamps on", "every second lamp"]})
	_save("pad", "pit", [_pit(hole)])
	_save("pad", "deck", [_deck(hole)])
	_save("pad", "scar", [_scar({"size": 8, "r": 1.0}, half, false)])
	_save("pad", "ruin", [_pad_ruin(half)])
	_save("pad", "site", [_site({"size": 8, "ro": 2.6}, half)])
	_write("pad", "pad", {"size": 8, "hole": hole, "note": "pivot = the middle of the pad on the ground; slab has the lift's hole, deck is drawn in it, lower by its depth"})


func _pit(h: float) -> Image:
	var im := _flat(func(p: Vector2) -> Color: return Color8(6, 8, 10) if maxf(absf(p.x), absf(p.y)) <= h else Color(0, 0, 0, 0))
	var walls := _shot(func(S):
		var pt := M.part(S, 0)
		for j in 15:
			var z := -1.5 * j
			var g := 0.9 * pow(0.9, j)
			var c := CONC if j % 4 != 3 else STEEL
			for i in 8:
				var u0 := lerpf(-h, h, i / 8.0)
				var u1 := lerpf(-h, h, (i + 1) / 8.0)
				var k := Color(c.r * g, c.g * g, c.b * g)
				if i % 2 == 1:
					k = k.darkened(0.06)
				K.pg(pt, [Vector3(u0, -h, z), Vector3(u1, -h, z), Vector3(u1, -h, z - 1.5), Vector3(u0, -h, z - 1.5)], k, Vector3.ZERO)
				K.pg(pt, [Vector3(-h, u0, z), Vector3(-h, u1, z), Vector3(-h, u1, z - 1.5), Vector3(-h, u0, z - 1.5)], k.darkened(0.2), Vector3.ZERO)
				if j % 4 == 3 and i % 2 == 0:
					K.pg(pt, [Vector3(u0 + 0.3, -h, z - 0.5), Vector3(u0 + 0.5, -h, z - 0.5), Vector3(u0 + 0.5, -h, z - 0.9), Vector3(u0 + 0.3, -h, z - 0.9)], Color(0.85, 0.92, 0.95).darkened(0.05 * j), Vector3.ZERO)
		for q: Vector2 in [Vector2(-1.8, -h), Vector2(1.8, -h), Vector2(-h, -1.8), Vector2(-h, 1.8)]:
			K.bx(pt, q.x - 0.08, q.x + 0.08, q.y - 0.08, q.y + 0.08, -22.0, -0.1, STEEL_D), false)
	_over(im, walls)
	return _keep(im, func(p: Vector2) -> bool: return maxf(absf(p.x), absf(p.y)) <= h)


## The lift's platform, top at ground level: a landing circle with a cross line, no letter.
func _deck(h: float) -> Image:
	var side := _shot(func(S):
		var pt := M.part(S, 0)
		K.bx(pt, -h, h, -h, h, -1.2, -0.02, STEEL)
		for i in 12:
			var u := lerpf(-h, h, i / 12.0)
			K.ln(pt, Vector3(u, h, -0.1), Vector3(u, h, -1.2), STEEL_D, Vector3.ZERO)
			K.ln(pt, Vector3(h, u, -0.1), Vector3(h, u, -1.2), STEEL_D, Vector3.ZERO), false)
	return _over(side, _flat(func(p: Vector2) -> Color:
		var e := maxf(absf(p.x), absf(p.y))
		if e > h:
			return Color(0, 0, 0, 0)
		var c := _concrete(p, Color8(54, 58, 60))
		if minf(fposmod(p.x + 3.3, 1.1), fposmod(p.y + 3.3, 1.1)) < 0.028:
			c = c.darkened(0.4)
		var q := p.length()
		var white := Color8(198, 202, 198)
		if q > 2.55 and q < 2.7:
			c = white
		elif q < 2.55 and q > 0.7 and (absf(p.x) < 0.05 or absf(p.y) < 0.05) and int(q * 5.0) % 2 == 0:
			c = white
		elif q > 0.55 and q < 0.63:
			c = YEL
		if e > h - 0.06:
			c = STEEL_L
		var soot := nz.get_noise_2d(p.x * 0.8, p.y * 0.8)
		return c.darkened(clampf(soot * 0.4, 0.0, 0.3))))


func _pad_ruin(half: float) -> Image:
	var rg := RandomNumberGenerator.new()
	rg.seed = 31
	var im := _flat(func(p: Vector2) -> Color:
		var e := maxf(absf(p.x), absf(p.y)) + 0.35 * nz.get_noise_2d(p.x * 2.0, p.y * 2.0)
		if e > half:
			return Color(0, 0, 0, 0)
		if p.length() + nz.get_noise_2d(p.x, p.y) < 2.4:
			return _concrete(p, Color8(26, 25, 24))
		return _concrete(p, Color8(62, 61, 58)))
	return _over(im, _shot(func(S):
		for i in 60:
			var pt := M.part(S, 1)
			var p := Vector2(rg.randf_range(-half, half), rg.randf_range(-half, half)) * 0.95
			var s := rg.randf_range(0.4, 1.8)
			K.bx(pt, p.x - s * 0.2, p.x + s * 0.2, p.y - s * 0.12, p.y + s * 0.12, 0.0, s * 0.5, [STEEL_D, CONC_D, BLACK][i % 3])))
