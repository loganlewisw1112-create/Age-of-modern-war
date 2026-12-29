extends RefCounted
## G13 slice 7: where the salvage a destroyed vehicle leaves is drawn. The simulation puts the pile on the cell beside the middle of the
## wreck (world._spawn_scrap); a vehicle drawn at its true size reaches over that cell, so the pile lay on top of its own wreck. It is drawn at
## the nearest place where it touches no solid part of the wreck's picture, and clicked there (match_view.entity_at). PRESENTATION ONLY:
## who gathers walks to the simulation's place, at most REACH away.
const ViewUtil = preload("res://presentation/view/view_util.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const Terrain = preload("res://sim/terrain.gd")
const BOX := Rect2(-18, -18, 41, 31)   # the pile's picture (resources/salvage.png) round its ground point, px
const GRAIN := 4                       # px: how fine the wreck's picture is looked at
const SOLID := 0.7                     # opacity from which a pixel is wreck and not its soft shadow
const REACH := 2.5                     # tiles
var _at := {}                          # pile id -> where it is drawn; stays when the wreck is towed away
var _view := 0                         # the side the map is seen from, when they were worked out


## Ground point pile e is drawn at.
func at(e: Dictionary) -> Vector2:
	return _at.get(int(e.id), e.pos)


## The same, worked out when its wreck is on the map and its picture is there. world: null while a step runs (then as before).
func place(e: Dictionary, statics: Dictionary, world) -> Vector2:
	var id := int(e.id)
	if _view != int(ViewUtil.view_facing):
		_view = int(ViewUtil.view_facing)
		_at.clear()
	if _at.has(id):
		return _at[id]
	var w = statics.get(id - 1)      # a wreck and its pile are made one after the other
	if world == null or String(e.get("res", e.def)) != "salvage" or w == null or w.kind != "wreck" or (w.pos as Vector2).distance_to(e.pos) > 2.0:
		return e.pos
	var spec: Dictionary = ArtCatalog.manifest().get("vehicle_wrecks", {}).get(String(w.def), {})
	if spec.is_empty():
		return e.pos                 # a building's rubble is as it was
	var img = ArtCatalog._imgs.get(String(spec.file))
	if not (img is Image):
		return e.pos                 # not read yet: the wreck itself is not drawn either
	_at[id] = _clear_of(img, spec, w, e.pos, world.map)
	return _at[id]


static func _clear_of(img: Image, spec: Dictionary, w: Dictionary, pos: Vector2, map: Dictionary) -> Vector2:
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var row := posmod(roundi(float(w.get("facing", 0.0)) / ArtCatalog.FACING_STEP), 8) if int(spec.get("facings", 1)) == 8 else 0
	var small := img.get_region(Rect2i(0, mini(row, img.get_height() / fh - 1) * fh, fw, fh))
	small.resize(ceili(float(fw) / GRAIN), ceili(float(fh) / GRAIN), Image.INTERPOLATE_NEAREST)
	var o := ViewUtil.iso(w.pos) - Vector2(spec.pivot[0], spec.pivot[1])     # the picture's corner on the canvas
	for ring in int(REACH / 0.25) + 1:
		var n := 1 if ring == 0 else 16
		var best := Vector2.INF
		for i in n:
			var p := pos + Vector2.from_angle(TAU * i / n) * 0.25 * ring
			if (best == Vector2.INF or ViewUtil.iso(p).y > ViewUtil.iso(best).y) and _dry(map, p) and not _touches(small, Rect2(BOX.position + ViewUtil.iso(p) - o, BOX.size)):
				best = p             # of two places as near, the one in front
		if best != Vector2.INF:
			return best
	return pos


static func _dry(map: Dictionary, p: Vector2) -> bool:
	var c := Vector2i(p.floor())
	return c.x >= 0 and c.y >= 0 and c.x < int(map.w) and c.y < int(map.h) and Terrain.passable(int(map.terrain[c.y * int(map.w) + c.x]), "foot")


static func _touches(small: Image, box: Rect2) -> bool:
	var r := Rect2i(Vector2i((box.position / GRAIN).floor()), Vector2i((box.size / GRAIN).ceil())).intersection(Rect2i(Vector2i.ZERO, small.get_size()))
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if small.get_pixel(x, y).a >= SOLID:
				return true
	return false
