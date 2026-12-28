extends RefCounted
## G13 slice 7: how wide the selection ring of an upgraded unit is. Those units are drawn at their true size, wider than the simulation's
## radius, so the ring goes round the picture instead. PRESENTATION ONLY: clicks, collisions and orders keep the simulation's radius.
const Cut13 = preload("res://presentation/art/cut13.gd")
const SIDE_ON := 3          # the heading in which a unit lies along the screen: its picture is as wide as the unit is long
const MARGIN := 3.0         # px between the picture and the ring
const PX := 32.0 * 0.92     # half width in px of a ring of size 1
static var _r := {}


## Ring radius in tiles, as overlay_layer.gd hands it on (ArtCatalog.selection_ring draws a ring of size s, twice this, s x PX wide each way).
static func radius(dname: String, least: float) -> float:
	if not _r.has(dname):
		_r[dname] = _drawn(dname)
	return maxf(least, _r[dname])


## Is dname drawn with the pictures of the art upgrade?
static func upgraded(dname: String) -> bool:
	var e = ArtCatalog.manifest().get("vehicles", {}).get(dname)
	return e is Dictionary and bool(e.get("own_rows", false))


## Half the drawn length of the standing picture; 0 for a unit without upgraded art.
static func _drawn(dname: String) -> float:
	var e = ArtCatalog.manifest().get("vehicles", {}).get(dname)
	if not upgraded(dname):
		return 0.0
	var w := 0
	if Cut13.has(dname):
		w = absi(int(Cut13.index(dname).k["1"].cols[0].cells[SIDE_ON][2]))
	else:
		var img: Image = ArtCatalog._image(String(e.file))
		if img != null:
			w = img.get_region(Rect2i(0, SIDE_ON * int(e.fh), int(e.fw), int(e.fh))).get_used_rect().size.x
	return (w * 0.5 + MARGIN) / (2.0 * PX) if w > 0 else 0.0
