extends SceneTree
## G13 slice 8 LOG-05-R: animation proposals for the UNDERSTRIKE maglev (owner 2026-12-10: "sheets and gif").
## Renders the frames of the looping clips as PNGs; tools/art/g13_maglev_gif.py turns them into GIFs.
##   godot --headless --path . -s tools/art/g13_maglev_anim.gd -- --tmp=<dir> [--clips=liftoff,switch,transfer,gallery]
## Clips (12 frames per second in the GIF):
##   liftoff   at the platform: power off on its skids -> screen doors close -> coils light, the train lifts and the
##             trough floods red (the signature) -> station clamps fold -> it accelerates away
##   switch    bending switch: pins lift, the steel beam bends into the next track, pins drop, signal turns green,
##             a nose car runs through the thrown route
##   transfer  transfer table: bolts draw, the deck rolls a vehicle carrier across to the dock track, bolts shoot,
##             the carrier lifts and leaves along its new track
##   moveup    a long train (nose + 6 cars; up to nose + 11 allowed) at the 80 m platform: the front three cars
##             unload while the rest wait back in the link, doors close, it moves up one car, doors open (x2)
##   gallery   the shared Leviathan link (cutaway): trough lane beside the road lane, a train overtakes a driving APC,
##             the coil pulse runs along the walls, the superconducting power line on the far wall
## Design proposals only. Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const H = preload("res://tools/art/g6_lib.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const ST = preload("res://tools/art/g13_maglev_station.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const TM = preload("res://tools/art/g13_maglev_terminal.gd")


func _init() -> void:
	var tmp := "/tmp/maglev_frames"
	var clips := ["liftoff", "switch", "transfer", "gallery", "moveup", "troopload", "supplyload", "bulkload", "fuelload", "vehicleload", "terminal",
		"liftcore", "weaponslift", "airload"]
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
			"liftoff": n = _liftoff(d)
			"switch": n = _switch(d)
			"transfer": n = _transfer(d)
			"gallery": n = _gallery(d)
			"moveup": n = _moveup(d)
			"troopload": n = _troopload(d)
			"supplyload": n = _supplyload(d)
			"bulkload": n = _bulkload(d)
			"fuelload": n = _fuelload(d)
			"vehicleload": n = _vehicleload(d)
			"terminal": n = _terminal(d)
			"liftcore": n = _liftcore(d)
			"weaponslift": n = _weaponslift(d)
			"airload": n = _airload(d)
		print("G13_MAGLEV_ANIM %s frames=%d" % [c, n])
	quit()


## World centre of a scene part: its faces' centroid, or its first decal's point for a decal-only part.
static func _pc(p: Dictionary) -> Vector3:
	if int(p.n) > 0:
		return p.sum / float(p.n)
	for d in p.dec:
		if d.has("a"):
			return d.a
		if d.has("w"):
			return (d.w as PackedVector3Array)[0]
	return Vector3.ZERO


static func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _seg(i: int, a: int, b: int) -> float:
	return clampf(float(i - a) / float(maxi(1, b - a)), 0.0, 1.0)


func _save(d: String, i: int, build: Callable, yaw: float, w: int, h: int, piv: Vector2) -> void:
	var cv = P.Canvas.new(w, h)
	var S: Array = []
	var T := M.pose(piv, yaw)
	build.call(S, T)
	M.shadow(cv, S, piv)
	M.render_z(cv, S, piv, 5)
	C.selout(cv)
	var img: Image = H.tint(cv.img, cv.mask, L.TEAM)
	img.save_png(d.path_join("f%03d.png" % i))


## Lift-off: the train lifts at the platform and accelerates into the tunnel at the platform's end; each car is
## hidden by the tunnel shell once wholly inside it (no popping, nothing past the track's end).
func _liftoff(d: String) -> int:
	var n := 60
	var mouth := 34.0
	for i in n:
		var doors := 1.0 - _ease(_seg(i, 6, 12))
		var lift := _ease(_seg(i, 13, 21))
		var glow := _ease(_seg(i, 12, 18))
		var run := _ease(_seg(i, 23, 27))
		var t := maxf(0.0, float(i - 28)) / 12.0
		var head := 19.0 + 0.5 * 9.0 * t * t * 12.0
		var ph := fposmod(float(i) * 0.06, 1.0)
		_save(d, i, func(S, T):
			# the troop car's doors sit at -14.52 and -5.92 when the nose tip is at 19
			ST.platform(S, T, -21.0, 21.0, -G.TW, -G.TW - 5.0, {"doors": doors, "door_f": [-14.52, -5.92], "sign": 6.0})
			var gopt := {"beam": true}
			if i >= 28:
				gopt["pulse"] = ph
			var tail := head - G.NOSE_L - 0.32 - 18.0
			var gl := lift if tail < mouth - 1.0 else 0.0
			G.guideway(S, T, -24.0, mouth, {"beam": true, "glow": gl, "glow_f": [maxf(-23.0, tail), minf(mouth - 1.0, head)], "pulse": ph if i >= 28 else -1.0})
			ST.train_between(S, T, ["troop"], head, {"lift": lift, "glow": glow, "run": run}, -999.0, mouth)
			ST.tunnel_shell(S, T, mouth, 1.0, 0.0, 22.0, 3.0, 6.6),
			-0.42, 1300, 640, Vector2(520, 330))
	return n


## Switch: a nose car runs through the thrown route. The car is placed by its two bogies, each on the curve, so the
## bogies stay inside the steel trough through the S (the body rides above the walls).
func _switch(d: String) -> int:
	var n := 60
	var ex := 26.0
	for i in n:
		var lock := 1.0 - _seg(i, 5, 7) if i < 24 else _seg(i, 24, 26)
		var bend := _ease(_seg(i, 8, 23))
		var fc := -14.0 + maxf(0.0, float(i - 27)) * 2.2
		_save(d, i, func(S, T):
			var T0 := M.sub(T, Vector3(-18, -2.8, 0))
			ST.bending_switch(S, T0, bend, {"exits": ex, "lock": lock})
			if i >= 27 and fc + 10.0 < ST.SW_L + 1.2 + ex:
				var fr := fc - 6.4
				var ff := fc + 5.0
				var yr := ST.sw_y(clampf(fr, 0.0, ST.SW_L), 1.0)
				var yf := ST.sw_y(clampf(ff, 0.0, ST.SW_L), 1.0)
				var yaw := atan2(yf - yr, ff - fr)
				var o := Vector3(fr, yr, 0) + Vector3(cos(yaw), sin(yaw), 0) * 6.4
				var S2: Array = []
				G.build("nose", S2, M.sub(T0, o, yaw), {"lift": 1.0, "run": 1.0})
				M.merge(S, S2, 1.0),
			-0.3, 1700, 820, Vector2(800, 380))
	return n


## Transfer table: the carrier rides the table across, lifts, and slides off along the dock track, stopping before
## the end of the drawn track.
func _transfer(d: String) -> int:
	var n := 58
	for i in n:
		var clamp := 1.0 - _seg(i, 5, 9) if i < 30 else _seg(i, 30, 33)
		var pos := _ease(_seg(i, 10, 29))
		var lift := _ease(_seg(i, 34, 40))
		var slide := maxf(0.0, float(i - 42))
		var fc := minf(0.5 * 0.35 * slide * slide, 28.0)
		_save(d, i, func(S, T):
			var T0 := M.sub(T, Vector3(0, -5.6, 0))
			if fc < 0.5:
				ST.transfer_table(S, T0, pos, 3, {"car": "vehc", "lift": lift, "clamp": clamp, "exits": 30.0})
			else:
				ST.transfer_table(S, T0, 1.0, 3, {"lift": 0.0, "clamp": 1.0, "exits": 30.0})
				var S2: Array = []
				G.build("vehc", S2, M.sub(T0, Vector3(fc, ST.TRACK, 0)), {"lift": 1.0, "run": 1.0})
				M.merge(S, S2, 0.5),
			-0.3, 1300, 700, Vector2(620, 330))
	return n


## Cutaway of the shared 8 m Leviathan link: far half of the lined bore, flat floor, the trough lane on the far
## side (owner decision 3) and the road lane on the near side.
static func gallery(S: Array, T: Dictionary, f0: float, f1: float, pulse: float) -> void:
	var pt := M.part(S, -2.0)
	var R := 4.5
	var zc := 2.0
	var conc: Array = L.rp(Color8(118, 116, 106))
	L.bx(pt, T, f0, f1, -4.0, 4.0, -0.5, 0.0, L.rp(Color8(84, 86, 80)))            # floor
	for k in 6:   # road markings
		var f := f0 + 2.0 + k * ((f1 - f0) / 6.0)
		M.dline(pt, T, Vector3(f, 2.0, 0.005), Vector3(f + 2.5, 2.0, 0.005), Color8(230, 220, 190), Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(f0, 3.6, 0.005), Vector3(f1, 3.6, 0.005), G.HAZ_Y, Vector3(0, 0, 1))
	var n := 9
	var segs: Array = []
	for j in n + 1:   # far half of the bore: from the far floor corner up over the crown
		var th := lerpf(PI + asin(zc / R), PI * 0.5, float(j) / n)
		segs.append(Vector2(R * cos(th), zc + R * sin(th)))
	var wp := M.part(S, -1.9)
	var ring_n := int((f1 - f0) / 1.5)
	for j in n:
		var a: Vector2 = segs[j]
		var b: Vector2 = segs[j + 1]
		M.face(wp, T, [Vector3(f0, a.x, a.y), Vector3(f1, a.x, a.y), Vector3(f1, b.x, b.y), Vector3(f0, b.x, b.y)], Vector3((f0 + f1) * 0.5, 0, zc), conc)
		for k in ring_n:   # lining segment joints (the Atlas lining)
			var f := f0 + (k + 1) * 1.5
			M.dline(wp, T, Vector3(f, a.x + 0.01, a.y), Vector3(f, b.x + 0.01, b.y), Color8(96, 94, 86), Vector3(0, -a.x, a.y - zc))
	# lamps along the crown and the superconducting power line (owner decision 8) on the far wall
	var c0: Vector2 = segs[n - 2]
	for k in int((f1 - f0) / 6.0):
		var f := f0 + 3.0 + k * 6.0
		M.dline(wp, T, Vector3(f, c0.x + 0.05, c0.y), Vector3(f + 1.6, c0.x + 0.05, c0.y), Color8(255, 236, 190), Vector3(0, 1, -0.3))
	var cw: Vector2 = segs[3]
	var tp := M.part(S, -1.7)
	L.bx(tp, T, f0, f1, cw.x + 0.05, cw.x + 0.45, cw.y - 0.15, cw.y + 0.05, L.rp(G.STEEL_D))
	for q in 3:
		var lit := 0.55 + 0.45 * sin(TAU * (pulse * 2.0 + q * 0.3))
		M.dline(tp, T, Vector3(f0, cw.x + 0.15 + q * 0.12, cw.y + 0.06), Vector3(f1, cw.x + 0.15 + q * 0.12, cw.y + 0.06),
			G.COIL_OFF.lerp(G.COIL_ON, lit), Vector3(0, 0, 1))


## The shared link: a train overtakes an APC; at both ends of the cutaway the bore continues as a closed shell, so
## cars enter and leave through the tunnel instead of popping.
func _gallery(d: String) -> int:
	var n := 48
	for i in n:
		var head := -42.0 + i * 3.4
		var apc_f := 6.0 - i * 0.22
		var ph := fposmod(float(i) / 12.0, 1.0)
		_save(d, i, func(S, T):
			gallery(S, T, -26.0, 26.0, ph)
			var Tt := M.sub(T, Vector3(0, -1.95, 0))
			var S1: Array = []
			G.guideway(S1, Tt, -26.0, 26.0, {"pulse": ph})
			M.merge(S, S1, -1.0)
			ST.train_between(S, Tt, ["supply", "bulk"], head, {"lift": 1.0, "run": 1.0}, -26.0, 26.0)
			ST.tunnel_shell(S, T, -26.0, -1.0, 0.0, 22.0, 4.4, 6.6)
			ST.tunnel_shell(S, T, 26.0, 1.0, 0.0, 22.0, 4.4, 6.6)
			var S3: Array = []
			V.apc(S3, M.sub(T, Vector3(apc_f, 2.0, 0), PI), {})
			M.merge(S, S3, 1.5),
			-0.42, 1300, 640, Vector2(640, 320))
	return n


## Owner 2026-12-10: trains up to the nose + 11 cars; the cars that do not fit the 80 m platform wait back in the link
## and the train moves up one car at a time. Link shell behind, run-on shell ahead: cars come and go through them.
func _moveup(d: String) -> int:
	var cars := ["troop", "supply", "bulk", "tank", "vehc", "troop"]
	var n := 84
	var doorf := [13.1, 31.7, 50.3]
	for i in n:
		var shift := G.PITCH * (_ease(_seg(i, 16, 34)) + _ease(_seg(i, 52, 70)))
		var doors := 1.0
		if (i >= 10 and i < 40) or (i >= 46 and i < 76):
			doors = 1.0 - _ease(_seg(i, 10, 15)) if i < 40 else 1.0 - _ease(_seg(i, 46, 51))
		if (i >= 34 and i < 46):
			doors = _ease(_seg(i, 35, 40))
		if i >= 70:
			doors = _ease(_seg(i, 71, 76))
		var moving := (i >= 16 and i < 34) or (i >= 52 and i < 70)
		var ph := fposmod(float(i) * 0.07, 1.0)
		_save(d, i, func(S, T):
			var head := 79.6 + shift
			var go := {"beam": true, "glow": 1.0, "glow_f": [0.5, 79.5]}
			if moving:
				go["pulse"] = ph
			G.guideway(S, T, 0.0, 80.0, go)
			ST.platform(S, T, 0.4, 79.6, -G.TW, -G.TW - 4.5, {"doors": doors, "door_f": doorf, "sign": 40.0})
			ST.train_between(S, T, cars, head, {"lift": 1.0, "run": 1.0 if moving else 0.0}, 0.0, 80.0)
			ST.tunnel_shell(S, T, 0.0, -1.0, 0.0)
			ST.tunnel_shell(S, T, 80.0, 1.0, 0.0),
			-0.42, 1500, 700, Vector2(520, 320))
	return n


# ------------------------------------------------------------------ loading in depth (owner 2026-12-10)
## Troops: doors open in step (car plug doors, screen doors, gap fillers), a squad files out of both doors, crosses
## the platform and turns for the gate line, doors close.
func _troopload(d: String) -> int:
	var n := 100
	for i in n:
		var doors := _ease(_seg(i, 6, 14)) * (1.0 - _ease(_seg(i, 60, 68)))
		var people: Array = []
		for k in 10:
			var fd := -4.2 if k % 2 == 0 else 4.4
			var t0 := 15 + (k / 2) * 5
			var dist := float(i - t0) * 0.34
			if dist < 0.0:
				continue
			var p := Vector3(fd, 1.3, 0)
			var dir := Vector3(0, 1, 0)
			var lane := 5.4 if fd < 0.0 else 4.6   # each door's file keeps its own line on the platform
			if dist < lane - 1.3:
				p.y = 1.3 + dist
			else:
				p.y = lane
				p.x = fd + (dist - (lane - 1.3))
				dir = Vector3(1, 0, 0)
			if p.x > 11.5:
				continue
			people.append([p.x, p.y, dir.x, dir.y, "walk_%d" % ((i + k) % 6)])
		_save(d, i, func(S, T): TM.troop_scene(S, T, {"doors": doors, "people": people}), -0.42, 900, 560, Vector2(440, 300))
	return n


## Supplies: the shutter rolls up, the roller floor pushes one pallet row at a time out onto the dock conveyor, the
## dock carries each row to a spur (one pallet behind the other), the spur lifts it inland to the rack face, and a
## pallet mover drives a pallet along the road's outbound lane.
func _supplyload(d: String) -> int:
	var n := 78
	var road := G.TW + 6.6 + 5.0   # two-way road: 5 m lanes
	for i in n:
		var sh := _ease(_seg(i, 2, 10))
		var gone: Array = []
		var moving: Array = []
		var dock: Array = []
		for row in 6:
			var t0 := 12 + row * 10
			var f_row := -7.8 + row * 1.3
			if i < t0:
				continue
			var k := float(i - t0)
			if k < 4.0:
				moving.append([row, k / 4.0 * 1.6])
			else:
				gone.append(row)
				var df := f_row + (k - 4.0) * 0.7
				if df < 1.3:
					dock.append([df, 0.75, (row * 2) % 4])
					if df - 1.15 > -9.0:
						dock.append([df - 1.15, 0.75, (row * 2 + 1) % 4])
				elif k < 26.0:
					var rr := 0.75 + (k - 4.0 - (1.3 - f_row) / 0.7) * 0.5
					if rr < 4.6:
						dock.append([1.3, rr, (row * 2) % 4])
		var mv: Array = [[9.0 - float(i) * 0.24, road - 2.5, PI, 1], [-10.0 + float(i) * 0.22, road + 2.5, 0.0, -1]]
		var st := {"shutters": sh, "gone": gone, "moving": moving, "dock_moving": dock, "dock_run": fposmod(float(i) / 12.0, 1.0) if i >= 12 else -1.0,
			"movers": mv}
		_save(d, i, func(S, T): TM.supply_scene(S, T, st), -0.42, 1000, 640, Vector2(440, 320))
	return n


## Bulk: gates open over the pit grates, the load pours through, the pit belt runs it to the bucket elevator, the
## gates close when the pockets are empty.
func _bulkload(d: String) -> int:
	var n := 60
	for i in n:
		var gates := _ease(_seg(i, 6, 12)) * (1.0 - _ease(_seg(i, 48, 54)))
		var flow := fposmod(float(i) / 9.0, 1.0) if i >= 10 and i < 50 else -1.0
		var st := {"gates": gates, "flow": flow, "pit_run": fposmod(float(i) / 14.0, 1.0) if i >= 8 else -1.0,
			"hatches": _ease(_seg(i, 0, 5)), "fill": 1.0 - _seg(i, 10, 50)}
		_save(d, i, func(S, T): TM.bulk_scene(S, T, st), -0.42, 1000, 640, Vector2(440, 330))
	return n


## Fuel: gangway down, earth clamp on, dome lid open, arm swings over, drop tube in, product flows, then it all backs out.
func _fuelload(d: String) -> int:
	var n := 72
	for i in n:
		var back := _ease(_seg(i, 58, 66))
		var st := {"gang": _ease(_seg(i, 4, 12)), "earth": i >= 14, "dome": _ease(_seg(i, 16, 21)) * (1.0 - _ease(_seg(i, 66, 70))),
			"swing": _ease(_seg(i, 22, 32)) * (1.0 - _ease(_seg(i, 62, 68))), "drop": _ease(_seg(i, 33, 38)) * (1.0 - back),
			"flow": fposmod(float(i) / 8.0, 1.0) if i >= 39 and i < 58 else -1.0}
		var cf := -2.0 if i < 12 else -0.5
		st["crew"] = [[cf, 3.9, 1.0 if i < 12 else 0.0, 0.0 if i < 12 else -1.0, "walk_%d" % (i % 6) if i < 12 else "idle", G.DECK + 3.4]]
		_save(d, i, func(S, T): TM.fuel_scene(S, T, st), -0.42, 900, 600, Vector2(440, 360))
	return n


## Vehicles: tie-downs off, plates down, both trays slide out. The front APC drives straight off down the staging
## lane, merges into the road's outbound lane and leaves through the road portal; its empty tray slides back aboard to
## clear the lane; then the second APC follows the same path; its tray goes back; plates up. The marshal stands
## clear of the lane, beside the pullers.
func _vehicleload(d: String) -> int:
	var n := 126
	var road_out := TM.ROAD_V - 2.5   # outbound lane centre of the two-way road
	var spd := 0.6
	for i in n:
		var plates := _ease(_seg(i, 4, 10)) * (1.0 - _ease(_seg(i, 118, 124)))
		var out := _ease(_seg(i, 11, 24))
		var t_start := [26, 58]
		var trays: Array = []
		var road_v: Array = []
		var slides: Array = []
		for k in 2:
			var fc := -4.45 + k * 8.9
			var o := maxf(0.0, float(i - int(t_start[k]))) * spd
			var f := fc - o
			var back_t0: int = int(t_start[k]) + int(9.2 / spd) + 1   # the tray goes back once its vehicle is clear of it
			slides.append(out * (1.0 - _ease(_seg(i, back_t0, back_t0 + 8))))
			if o < 9.2:
				trays.append([true, o])
			else:
				trays.append([false, 0.0])
				if f > -14.5:
					road_v.append([f, G.TRAY_D, PI])
				else:
					var m := clampf((-14.5 - f) / 10.0, 0.0, 1.0)   # 10 m merge across the inbound bypass lane
					var e := m * m * (3.0 - 2.0 * m)
					var yaw := PI + 0.32 * sin(PI * m)
					if f > -50.0:
						road_v.append([f, lerpf(G.TRAY_D, road_out, e), yaw])
		var st := {"f0": -28.0, "road_tunnel": true, "plates": plates, "slides": slides, "slide": out, "chains": 1.0 - _ease(_seg(i, 0, 4)),
			"trays": trays, "road_vehicles": road_v, "crew": [[-10.5, G.TW + 4.75, 1.0, 0.0, "idle"]]}
		_save(d, i, func(S, T): TM.vehicle_scene(S, T, st), -0.42, 1500, 820, Vector2(900, 360))
	return n


## The whole floor v5: train 1 in service on A1 at all four bays, train 2 comes out of the link shell onto A2 (troop,
## magazine and Wyvern cars), settles and opens its doors; the two-way road keeps its lanes (outbound -f near the
## lift core side, inbound +f); the ammo conveyors run to the weapons lift room; the main lift goes down and back.
func _terminal(d: String) -> int:
	var n := 40
	var L2 := 56.0
	for i in n:
		var t := _ease(_seg(i, 0, 24))
		var head2 := lerpf(26.0, TM.HEAD, t)
		var lift2 := 1.0 - _ease(_seg(i, 26, 31))
		var ph := fposmod(float(i) / 10.0, 1.0)
		var amm: Array = []
		for k in 5:
			amm.append(fposmod(float(k) * 11.0 + float(i) * 0.7, L2))
		var mlp := -5.5 * _ease(_seg(i, 6, 16)) * (1.0 - _ease(_seg(i, 26, 36)))
		var st := {"t1": {"cars": TM.SERVICE, "head": TM.HEAD, "a": {"lift": 0.0},
				"per": {"troop": {"doors": 1.0, "door_side": 1.0}, "supply": {"shutters": 1.0, "shutter_side": 1.0, "gone": [0, 1, 2, 3]},
					"tank": {"dome": 1.0}, "vehc": {"plates": 1.0, "pside": 1.0, "slides": [0.0, 1.0], "trays": [[false, 0.0], [true, minf(float(i) * 0.4, 9.0)]], "chains": 0.0}}},
			"t2": {"cars": ["troop", "mag", "air_w"], "head": head2, "a": {"lift": lift2, "run": 1.0 if i < 24 else 0.0},
				"per": {"troop": {"doors": _ease(_seg(i, 33, 38)), "door_side": -1.0}}},
			"troop_doors": 1.0, "troop_doors2": _ease(_seg(i, 33, 38)), "dock_run": ph,
			"dock_moving": [[TM.BAY_S - 7.0 + float(i) * 0.18, 0.75, 1], [TM.BAY_S + 1.3, 1.6 + float(i) * 0.06, 2]],
			"gang": 1.0, "swing": 1.0, "drop": 1.0, "earth": true, "flow": ph,
			"movers": [[TM.BAY_S + 6.0 - float(i) * 0.3, TM.RC - 2.5, PI, 1], [TM.BAY_S - 6.0 + float(i) * 0.3, TM.RC + 2.5, 0.0, -1]],
			"people": [[TM.BAY_T - 4.2, TM.A1 + 2.6 + float(i % 11) * 0.27, 0.0, 1.0, "walk_%d" % (i % 6)],
				[TM.BAY_T + 4.4, TM.A1 + 2.6 + float((i + 5) % 11) * 0.27, 0.0, 1.0, "walk_%d" % ((i + 3) % 6)]],
			"road_vehicles": [[64.0 - float(i) * 0.9, TM.RC - 2.5, PI], [30.0 + float(i) * 0.9, TM.RC + 2.5, 0.0]],
			"crew": [[96.0, TM.A1 + G.TW + 8.0, 0.0, 1.0, "idle"]],
			"ml_plat": mlp, "ml_doors": 1.0 - _ease(_seg(i, 2, 5)) * (1.0 - _ease(_seg(i, 36, 39))),
			"ammo_a2": amm, "ammo_a1": [fposmod(float(i) * 0.7, 30.0), fposmod(15.0 + float(i) * 0.7, 30.0)], "ammo_run": ph,
			"wr_door": 1.0, "cage_z": 0.0, "cage_load": 1}
		_save(d, i, func(S, T): TM.floor_v5(S, T, st), 0.0, 1800, 1150, Vector2(820, 250))
	return n


## Lift core: an APC comes down the road's outbound lane straight into the main UNDERSTRIKE lift while a squad of 8
## walks off the troop platform across the plaza into the lift beside it (one trip: a vehicle + 8 infantry); the doors
## close, the platform goes down the shaft and comes back empty, the doors open.
func _liftcore(d: String) -> int:
	var n := 104
	var sq := 8
	for i in n:
		var st := {"ml_doors": 1.0, "ml_plat": 0.0, "ml_load": [], "ml_people": [], "people": [], "road_vehicles": [], "fr_plat": 0.0,
			"troop_doors": 1.0, "pl_door": 0.0}
		# APC: f 36 -> 11.5 on r 16 (outbound lane, which lines up with the lift doors)
		var fa := lerpf(36.0, 11.5, _ease(_seg(i, 0, 34)))
		var aboard := i >= 34
		# squad: column off the platform (r 6.0), then each to its spot in two rows inside the lift
		var all_in := true
		for k in sq:
			var tf := 6.4 + float(k / 4) * 1.5       # target f
			var tr := 6.0 + float(k % 4) * 1.3       # target r
			var dist := maxf(0.0, float(i - 2) * 0.5 - float(k) * 1.1)
			var start := Vector2(29.0, 6.0)
			var leg1 := start.x - tf                 # walk -f along r 6
			var p: Vector2
			var dir := Vector2(-1, 0)
			if dist <= leg1:
				p = Vector2(start.x - dist, 6.0)
			else:
				var e := minf(dist - leg1, absf(tr - 6.0))
				p = Vector2(tf, 6.0 + signf(tr - 6.0) * e)
				dir = Vector2(0, 1) if e < absf(tr - 6.0) else Vector2(1, 0)
			var arrived := dist >= leg1 + absf(tr - 6.0)
			if not arrived:
				all_in = false
			var fr := "idle" if arrived else "walk_%d" % ((i + k) % 6)
			if p.x < LIFT_F1 - 0.4 and aboard_people(i):
				st.ml_people.append([p.x - 4.0, p.y - 4.0, fr])
			else:
				st.people.append([p.x, p.y, dir.x, dir.y, fr])
		var close := _ease(_seg(i, 44, 50))
		var down := _ease(_seg(i, 52, 66))
		var up := _ease(_seg(i, 74, 90))
		var reopen := _ease(_seg(i, 92, 98))
		st.ml_doors = 1.0 - close + reopen
		st.ml_plat = -6.5 * down * (1.0 - up)
		if i < 70:
			if aboard:
				st.ml_load = [[fa - 4.0, 12.0, PI]]
			else:
				st.road_vehicles = [[fa, 16.0, PI]]
		else:   # comes back empty
			st.ml_people = []
		if i >= 70:
			st.people = []
		_save(d, i, func(S, T): TM.floor_v5(S, M.sub(T, Vector3(-14.0, -16.0, 0)), st), -0.42, 1300, 820, Vector2(560, 360))
	return n


const LIFT_F1 := 20.0
static func aboard_people(i: int) -> bool:
	return i >= 30


## Weapons lift: the conveyor carries pre-packed loads from the supply bays over the island, down through the blast
## door and onto the cage; with the cage full the conveyor stops, the cage goes down its own shaft to the deep stores
## loading station and comes back up with spent racks.
func _weaponslift(d: String) -> int:
	var n := 96
	var L2 := TM.LF.line_length(TM.AMMO_A2)
	var kinds := ["ammo", "nose_s", "belt", "nose_j"]
	var spd := 0.45
	for i in n:
		var on: Array = []
		var cage: Array = []
		var stop_i := 60
		var ii := mini(i, stop_i)   # interlock: the conveyor stops while the cage is away
		for k in 4:
			var dd := 44.0 - float(k) * 5.0 + float(ii) * spd
			if dd >= L2 - 1.4:
				cage.append(kinds[k])
			else:
				on.append([dd, kinds[k]])
		var down := _ease(_seg(i, 62, 74))
		var up := _ease(_seg(i, 80, 92))
		var cz := -5.5 * down * (1.0 - up)
		var spent := 0
		if i >= 77:
			cage = []
			spent = 2
		var st := {"ammo_a2": on, "ammo_a1": [], "ammo_run": fposmod(float(ii) / 8.0, 1.0) if i < stop_i else -1.0, "wr_door": 1.0,
			"cage_z": cz, "cage_load": cage, "spent": spent}
		_save(d, i, func(S, T): TM.floor_v5(S, M.sub(T, Vector3(-104.0, -26.0, 0)), st), -0.42, 620, 420, Vector2(250, 190))
	return n


## Airframe unload at the vehicle bay: chains off, plates down, the cradle slides out; a tug backs up to the Wyvern's
## nose, hitches, and pulls it off nose first down the staging lane toward the road (and the main lift); the cradle
## slides back with the wing panel rack, plates up.
func _airload(d: String) -> int:
	var n := 96
	var lane_out := TM.ROAD_V - 2.5
	for i in n:
		var plates := _ease(_seg(i, 4, 10)) * (1.0 - _ease(_seg(i, 90, 95)))
		var sl := _ease(_seg(i, 11, 22)) * (1.0 - _ease(_seg(i, 82, 89)))
		var tugf := lerpf(-24.0, -9.6, _ease(_seg(i, 22, 34)))
		var tow := 18.0 * _ease(_seg(i, 38, 70))
		var hitched := i >= 36
		var st := {"f0": -42.0, "road_tunnel": true, "plates": plates, "slide": sl, "chains": 1.0 - _ease(_seg(i, 0, 4)), "tow": tow,
			"tug": [tugf - tow, hitched], "crew": [[-1.0, G.TW + 4.75, 1.0, 0.0, "idle"]]}
		if i > 70:   # off the cradle: pulled on down the lane, merging into the road's outbound lane and into the portal
			var s2 := float(i - 70) * 1.3
			if s2 > 31.0:   # wholly inside the road tunnel now: hidden by the shell
				st["gone"] = true
				st.erase("tug")
				_save(d, i, func(S, T): TM.air_scene(S, T, st), -0.42, 1500, 820, Vector2(900, 360))
				continue
			var m := clampf(s2 / 14.0, 0.0, 1.0)   # merge done before the lane ends at f -42
			var e := m * m * (3.0 - 2.0 * m)
			st["free"] = [-18.0 - s2, lerpf(4.4, lane_out, e), PI + 0.32 * sin(PI * m)]
			st.erase("tug")
		_save(d, i, func(S, T): TM.air_scene(S, T, st), -0.42, 1500, 820, Vector2(900, 360))
	return n
