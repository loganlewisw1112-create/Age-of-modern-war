extends SceneTree
## G13 LOG-01a-R: the portal's contact sheets, stills and loop frames with the tunnel the game shows (B-050). The kit renders the wing with
## the eye as flat black; this driver then paints the bore with the SAME painter as the game sprites (g13_floor_portal_bore.gd), and in
## the service state lays the APCs' part behind the wall plane into the opening: standing on the bore floor, darkening with depth
## (g13_floor_portal.gd plane_cut, the view's own fall) and cut by the opening (only pixels that nothing else hides are touched).
##   godot --headless --path . -s tools/art/g13_floor_portal_render.gd -- --floor=portal|portal_service --out=<abs dir> [--frames=0-31] [--sheet]
## Frames go to <out>/frames/<file>_fNN.png, the sheet and still to <out>/<file>_sheet.png and <file>.png (as g13_air_floors.gd). The loops
## and the wing crops are cut from the frames by tools/art/g13_floor_gif.py / g13_floor_gif_crops.py (see docs/g13/portal/SPRITES.md).
const K = preload("res://tools/art/g13_floor_kit.gd")
const AF = preload("res://tools/art/g13_air_floors.gd")
const PO = preload("res://tools/art/g13_floor_portal.gd")
const BORE = preload("res://tools/art/g13_floor_portal_bore.gd")
const SEED_HALL := 3


func _init() -> void:
	var out := ""
	var name := "portal"
	var a := 0
	var b := -1
	var sheet := false
	for arg in OS.get_cmdline_user_args():
		var s := String(arg)
		if s.begins_with("--out="):
			out = s.substr(6)
		elif s.begins_with("--floor="):
			name = s.substr(8)
		elif s.begins_with("--frames="):
			var ab := s.substr(9).split("-")
			a = int(ab[0])
			b = int(ab[1])
		elif s == "--sheet":
			sheet = true
	if out == "":
		push_error("--out=<abs dir> is required")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out.path_join("frames"))
	var spec: Dictionary = load("res://tools/art/g13_floor_%s.gd" % name).spec()
	K.set_canvas(spec)
	K._load_art()
	var n := int(spec.get("frames", 24))
	var stem := String(spec.file)
	for k in range(a, mini(b, n - 1) + 1):
		var img := _frame(spec, float(k) / float(n), k, stem, out)
		img.save_png(out.path_join("frames/%s_f%02d.png" % [stem, k]))
		print("G13_FLOOR %s frame %d/%d" % [stem, k, n])
	if sheet:
		AF._sheet(spec, out)
	quit()


func _frame(spec: Dictionary, ph: float, k: int, stem: String, out: String) -> Image:
	var launch := PO.launch()
	var bare: Image = null
	var mask: Image = null
	var poly := BORE.eye_poly("n")
	var rect := BORE._bounds(poly)
	if not launch:   # the same frame without the vehicles: what the opening shows when nothing stands in it
		PO.NO_VEH = true
		bare = K.build(spec, ph).img
		PO.NO_VEH = false
		mask = BORE.eye_mask(bare, poly)
		BORE.paint(bare, "n", "service", poly)
	var r: Dictionary = K.build(spec, ph)
	var img: Image = r.img
	if k == int(spec.get("key", 0)):
		var f := FileAccess.open(out.path_join("frames/%s.json" % stem), FileAccess.WRITE)
		f.store_string(JSON.stringify({"labels": r.labels}))
	if launch:
		BORE.paint(img, "n", "launch", poly)
		return img
	var veh: Image = K._render(PO.vehicle_scene(), true, SEED_HALL)
	for py in range(rect.position.y, rect.end.y):
		for px in range(rect.position.x, rect.end.x):
			if mask.get_pixel(px, py).r < 0.5:
				continue
			var c := bare.get_pixel(px, py)
			var v := veh.get_pixel(px, py)
			img.set_pixel(px, py, c.blend(v) if v.a > 0.0 else c)
	_passage(img)
	return img


## B-075: the door is a 4 m deep passage through the hall wall (gate x 8..11, y -1..0). The kit shows what stands in it only through the gate
## quad and the wall's top band cuts it, so a vehicle in the passage vanished behind the jamb panels or was halved by the band. Here the
## in-front part of both APCs is drawn once more over the passage's whole screen shape (the gate's jambs are its sides), whole and in the hall's light.
func _passage(img: Image) -> void:
	var pts := PackedVector2Array()
	for x in [PO.GATE_X0, PO.GATE_X1]:
		for y in [0.0, -1.0]:
			for z in [0.0, K.WH]:
				pts.append(K.iso(x, y, z))
	var hull := Geometry2D.convex_hull(pts)
	var S: Array = []
	for q in [PO.depart_pose(), PO.arrive_pose()]:
		PO.apc_at(S, q.p, float(q.yaw), true)
	var veh: Image = K._render(S, true, SEED_HALL)
	var box := BORE._bounds(hull)
	for py in range(maxi(box.position.y, 0), mini(box.end.y, img.get_height())):
		for px in range(maxi(box.position.x, 0), mini(box.end.x, img.get_width())):
			var v := veh.get_pixel(px, py)
			if v.a > 0.0 and Geometry2D.is_point_in_polygon(Vector2(px + 0.5, py + 0.5), hull):
				img.set_pixel(px, py, img.get_pixel(px, py).blend(v))
