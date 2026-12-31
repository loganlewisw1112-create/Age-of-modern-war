extends RefCounted
## G14 "Hours In": which statics of a snapshot a display pass needs (a match with 2,000 walls and buildings has a dozen passes that each want a few
## of them). RenderSnap gives the set of statics a number (st_ver) that changes when one comes or goes; without it every id is returned.
## The test may only look at kind and def, which never change under an id.

const ViewUtil = preload("res://presentation/view/view_util.gd")
const CHUNK := 16.0        # tiles

static var _ver := -1
static var _by := {}
static var _chunks := []   # [facing, [[canvas rect of the ground, [place, id, place, id..]]..], [place, id..] looked at everywhere]
static var _last := []     # [which chunks, the list]


static func _sync(sn: Dictionary) -> bool:
	var v = sn.get("st_ver")
	if v == null:
		return false
	if int(v) != _ver:
		_ver = int(v)
		_by = {}
		_chunks = []
		_last = []
	return true


## Ids of the statics whose (kind, def) the test accepts, in the snapshot's order. `name` names the test.
static func ids(sn: Dictionary, name: String, test: Callable) -> Array:
	var st: Dictionary = sn.get("statics", {})
	if not _sync(sn):
		return st.keys()
	var hit = _by.get(name)
	if hit == null:
		hit = []
		var ok := {}
		for id in st:
			var e: Dictionary = st[id]
			var k := String(e.kind) + "|" + String(e.get("def", ""))
			if not ok.has(k):
				ok[k] = bool(test.call(String(e.kind), String(e.get("def", ""))))
			if ok[k]:
				hit.append(id)
		_by[name] = hit
	return hit


## Statics that can stand in canvas rect vr, as [place in the snapshot's order, id, place, id ..], rising; [] with `all` false = look at every one.
## `wide` (kind, def, size) -> bool names those that are looked at wherever they stand.
static func near(sn: Dictionary, vr: Rect2, wide: Callable) -> Dictionary:
	if not _sync(sn):
		return {"all": true}
	if _chunks.is_empty() or int(_chunks[0]) != ViewUtil.view_facing:
		var st: Dictionary = sn.statics
		var by := {}
		var always := []
		var j := -1
		for id in st:
			j += 1
			var e: Dictionary = st[id]
			if wide.call(e):
				always.append(Vector2i(j, id))
				continue
			var p: Vector2 = e.pos
			var c := Vector2i(floori(p.x / CHUNK), floori(p.y / CHUNK))
			if not by.has(c):
				by[c] = []
			by[c].append(Vector2i(j, id))
		var rows := []
		for c in by:
			var a := Vector2(c) * CHUNK
			var r := Rect2(ViewUtil.iso(a), Vector2.ZERO)
			for q in [Vector2(CHUNK, 0), Vector2(0, CHUNK), Vector2(CHUNK, CHUNK)]:
				r = r.expand(ViewUtil.iso(a + q))
			rows.append([r.grow(1.0), by[c]])
		_chunks = [ViewUtil.view_facing, rows, always]
		_last = []
	var on := PackedInt32Array()
	for i in _chunks[1].size():
		if (_chunks[1][i][0] as Rect2).intersects(vr, true):
			on.append(i)
	if _last.is_empty() or _last[0] != on:
		var out: Array = (_chunks[2] as Array).duplicate()
		for i in on:
			out.append_array(_chunks[1][i][1])
		out.sort()   # Vector2i sorts by x: the place in the snapshot's order
		_last = [on, out]
	return {"all": false, "list": _last[1]}
