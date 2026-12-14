extends SceneTree
## G13 slice 8 LOG-05-R: V6 flow clips (frames as PNG; tools/art/g13_maglev_gif.py makes the GIFs).
##   godot --headless --path . -s tools/art/g13_maglev_v6_anim.gd -- --tmp=<dir> [--clips=v6swap,v6dock,v6crane,v6weapons]
const L = preload("res://tools/art/g12_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const V6 = preload("res://tools/art/g13_maglev_v6.gd")


func _init() -> void:
	var tmp := "/tmp/v6frames"
	var clips := ["v6swap", "v6dock", "v6crane", "v6weapons"]
	for x in OS.get_cmdline_user_args():
		var s := String(x)
		if s.begins_with("--tmp="):
			tmp = s.substr(6)
		elif s.begins_with("--clips="):
			clips = Array(s.substr(8).split(","))
	for c in clips:
		var d := tmp.path_join(String(c))
		DirAccess.make_dir_recursive_absolute(d)
		var n := 0
		match String(c):
			"v6swap": n = _swap(d)
			"v6dock": n = _dock(d)
			"v6crane": n = _crane(d)
			"v6weapons": n = _weapons(d)
		print("G13_MAGLEV_V6_ANIM %s frames=%d" % [c, n])
	quit()


static func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _seg(i: int, a: int, b: int) -> float:
	return clampf(float(i - a) / float(b - a), 0.0, 1.0)


func _save(d: String, i: int, build: Callable, w: int, h: int, piv: Vector2, off: Vector3) -> void:
	var r := L.render(func(S, T): build.call(S, M.sub(T, off)), -0.42, w, h, piv, 700 + i)
	r.img.save_png(d.path_join("f%03d.png" % i))


static func base(t1: Dictionary, mods := []) -> Dictionary:
	return {"t1": t1, "mods": mods, "xing": 0.0}


static func t1(per: Dictionary) -> Dictionary:
	return {"cars": V6.SERVICE, "head": V6.HEAD, "a": {"lift": 0.0}, "per": per}


## B1 swap on A1: plates fold down both sides; in ONE move the two outbound trays slide out to the island while the two
## pre-staged trays slide in from the west strip; the outbound APCs drive off their trays down the island tray zone and
## into the terminal lift (two lanes); plates come up with the new vehicles aboard.
func _swap(d: String) -> int:
	var n := 80
	var slots := [V6.bay_c(0) + G.TRAY_F[0], V6.bay_c(0) + G.TRAY_F[1]]
	var lane_r := [36.0, 45.0]
	var start := [30, 38]
	var spd := 0.9
	for i in n:
		var pl := _ease(_seg(i, 2, 8)) * (1.0 - _ease(_seg(i, 72, 78)))
		var mv := _ease(_seg(i, 10, 26))
		var outs: Array = []
		var road: Array = []
		for k in 2:
			var off := maxf(0.0, float(i - int(start[k])) * spd)
			if off < 9.0:
				outs.append([4.4 * mv, true, off])
			else:
				outs.append([4.4, false, 0.0])
				var fv: float = float(slots[k]) - off
				fv = maxf(fv, 9.5)
				var m := clampf((24.0 - fv) / 10.0, 0.0, 1.0)
				var e := _ease(m)
				var rv := lerpf(V6.A1 + 4.4, float(lane_r[k]), e)
				road.append([fv, rv, PI + 0.32 * sin(PI * m) * (0.0 if fv <= 9.5 else 1.0)])
		var ins := [[-4.4 * (1.0 - mv), true], [-4.4 * (1.0 - mv), true]]
		var st := base(t1({"vehc": {"plates": pl, "both": true, "no_trays": true, "chains": 1.0 - _ease(_seg(i, 0, 3))}}))
		st["sw1"] = {"out": outs, "in": ins}
		st["road"] = road
		st["people"] = [[V6.bay_c(0) - 9.5, V6.A1 + 4.6 + 1.6, 1.0, 0.0, "idle"]]
		_save(d, i, func(S, T): V6.floor_v6(S, T, st), 1100, 700, Vector2(520, 330), Vector3(-26.0, -26.0, 0.0))
	return n


## Polyline position + heading at distance s.
static func along(pts: Array, s: float) -> Array:
	var acc := 0.0
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var sg := a.distance_to(b)
		if s <= acc + sg or k == pts.size() - 2:
			var t := clampf((s - acc) / maxf(0.001, sg), 0.0, 1.0)
			return [a.lerp(b, t), atan2(b.y - a.y, b.x - a.x)]
		acc += sg
	return [pts[0], 0.0]


static func plen(pts: Array) -> float:
	var t := 0.0
	for k in pts.size() - 1:
		t += (pts[k] as Vector2).distance_to(pts[k + 1])
	return t


## B2 cross-dock on A1: the supply car's rows are pushed out west onto the dock line, the dock carries them to the
## pickup point, and three AMR carts take turns: one to the weapons lift room door, one to the high-bay store, one to
## the main lift. Every pallet is picked up exactly as it arrives. Outbound pallets wait on the island dock.
func _dock(d: String) -> int:
	var n := 96
	var P := 48
	var pick := Vector2(V6.bay_f(1).x + 1.6, V6.A1 - G.TW - 1.2)
	var routes := [[pick, Vector2(pick.x, 14.0), Vector2(54.6, 14.0), Vector2(54.6, -3.0)],
		[pick, Vector2(pick.x, 10.0), Vector2(85.0, 10.0), Vector2(85.0, -3.0)],
		[pick, Vector2(pick.x, 12.0), Vector2(24.0, 12.0), Vector2(14.0, 12.0)]]
	var kinds := ["nose_s", "ammo", "belt"]
	var car_end := V6.bay_c(1) + 7.8
	for i in n:
		var amrs: Array = []
		for m in 3:
			var t := (i + m * 16) % P   # each AMR picks at t = 0 (pallet arrivals every 16 frames)
			var pts: Array = routes[m]
			var L0 := plen(pts)
			var p: Array
			var load := ""
			if t < 22:
				p = along(pts, L0 * _ease(float(t) / 22.0))
				load = String(kinds[m])
			elif t < 25:
				p = along(pts, L0)
			else:
				var rev := pts.duplicate()
				rev.reverse()
				p = along(rev, L0 * _ease(float(t - 25) / 21.0))
			amrs.append([(p[0] as Vector2).x, (p[0] as Vector2).y, float(p[1]), load])
		var dock: Array = []
		for q in 4:   # pallets on the dock: one reaches the pickup every 16 frames
			var ta := 16 * (int(i / 16) + q + 1)
			var f := pick.x + float(ta - i) * 0.55
			if f < car_end:
				dock.append([f, String(kinds[(int(ta / 16)) % 3])])
		var st := base(t1({"supply": {"shutters": 1.0, "shutter_side": 0.0, "push": -1.0, "gone": [0, 1, 2],
			"moving": [[12, -1.6 * fposmod(float(i) / 16.0, 1.0)]]}}), ["weapons", "store"])
		st["dock1o"] = dock
		st["dock1i"] = [[V6.bay_f(1).x + 4.0, "ammo"], [V6.bay_f(1).x + 7.0, "cm"], [V6.bay_f(1).x + 10.0, "ammo"]]
		st["dock_run"] = fposmod(float(i) / 12.0, 1.0)
		st["amrs"] = amrs
		st["wr_ph"] = 0.45
		st["store_ph"] = float(i) / float(n)
		_save(d, i, func(S, T): V6.floor_v6(S, T, st), 1300, 820, Vector2(560, 420), Vector3(-48.0, -10.0, 0.0))
	return n


## B5 crane on A1: the RTG trolley lowers its lifting frame onto the wings-off Wyvern, lifts it off the airframe car,
## travels west over the tray zone, sets it on the air floors' airframe cart waiting on the west road, and goes back;
## the cart turns on the spot and drives the jet through the open door into the Air Transfer Hangar.
func _crane(d: String) -> int:
	var n := 96
	var fc := V6.bay_c(4)
	for i in n:
		var down1 := _ease(_seg(i, 0, 10))
		var up1 := _ease(_seg(i, 14, 26))
		var trav := _ease(_seg(i, 26, 44))
		var down2 := _ease(_seg(i, 44, 56))
		var up2 := _ease(_seg(i, 60, 68))
		var back := _ease(_seg(i, 68, 80))
		var tr := lerpf(V6.A1, V6.ORW, trav) if i < 68 else lerpf(V6.ORW, V6.A1, back)
		var zh := 6.5
		var jet := false
		if i < 14:
			zh = lerpf(6.5, 3.42, down1)
			jet = i >= 10
		elif i < 44:
			zh = lerpf(3.42, 8.0, up1)
			jet = true
		elif i < 60:
			zh = lerpf(8.0, 3.84, down2)
			jet = i < 58
		else:
			zh = lerpf(3.84, 6.5, up2)
		var on_car := i < 14
		var st := base(t1({"air_w": {"craft": on_car, "chains": 0.0}}), ["hangar"])
		st["rtg1"] = [fc, tr, zh, jet and not on_car]
		# the cart backs out from under the crane along the west road (clear of the leg lines), turns on the spot and
		# drives through the hangar door (f 96.5-103)
		var cf := fc - 9.6 * _ease(_seg(i, 62, 72))
		var cyaw := PI if i < 72 else lerpf(PI, PI * 1.5, _ease(_seg(i, 72, 78)))
		var cr := V6.ORW - 24.0 * _ease(_seg(i, 78, 94))
		st["carts"] = [[cf, cr, cyaw, i >= 58]]
		st["hangar"] = {"door": 1.0}
		st["people"] = [[fc - 6.0, 4.0, 1.0, 0.0, "idle"]]
		_save(d, i, func(S, T): V6.floor_v6(S, T, st), 1200, 780, Vector2(560, 420), Vector3(-104.0, -6.0, 0.0))
	return n


## Weapons lift: the existing lift's 32-frame loop played backwards, which is this floor's inbound flow (packs from the
## handover cradle go down the shaft to the magazines; the platform also comes down from the floors above).
func _weapons(d: String) -> int:
	var n := 32
	for i in n:
		var ph := 1.0 - float(i) / float(n)
		_save(d, i, func(S, T): V6.weapons_room(S, T, ph), 620, 420, Vector2(260, 220), Vector3(-30.0, 28.0, 0.0))
	return n
