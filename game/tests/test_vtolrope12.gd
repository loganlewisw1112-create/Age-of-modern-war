extends "res://tests/test_base.gd"
## vtolrope12 (owner 2026-12-08, the QRF Insert VTOL): "what is that black string or something hanging down? ... make
## sure thats not baked into the base art for it - animation is key to make this feel realistic for real deployments".
## - No base frame (idle, move, fire, landed, parked, bank, damaged, idle12, move12, fire12, reload12) shows the
##   fast-rope or troops standing in the doorway; the door is shut in transit.
## - The deployment is its own frame set (deploy12): doors, bars, two ropes to the ground (vtoljoin12: one from each
##   side door), men sliding, ropes let go, and two landed frames of men stepping out of the door.
## - The view shows the deploy12 frames only while the craft unloads (VehAnim61.deploy12_col); in the air it follows the
##   sim's drop (snap.g7u[id].rope12) tick for tick (vtoljoin12).
## - The door gun's muzzle point stays within 1 px of the drawn gun.

const VA = preload("res://presentation/view/veh_anim61.gd")
const RV = preload("res://tools/art/g12_roster_models_veh.gd")
const VTOL := "a_cg_qrf_vtol"
const ROPE := Color8(40, 40, 36)
const EntityLayer = preload("res://presentation/view/entity_layer.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const Cut13 = preload("res://presentation/art/cut13.gd")
const RenderSnap = preload("res://sim/render_snap.gd")


func _sheet() -> Array:
	var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(VTOL, {})
	if spec.is_empty():
		return []
	var img: Image = ArtCatalog._image(String(spec.file))
	if img == null:
		return []
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	return [spec, img]


## Per facing row: [rope-coloured pixels, troop-uniform pixels, lowest opaque px below the pivot] of column j.
func _cell_stats(spec: Dictionary, img: Image, j: int) -> Array:
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var py := int(spec.pivot[1])
	# G13 slice 7: on the true-size craft the edge of the green lamp on the wing tip has the uniform's colour; doors, ropes and men are within 40 px
	var px := int(spec.pivot[0]) if bool(spec.get("cut", false)) else -1
	var out: Array = []
	for k in 8:
		var y0 := ArtCatalog.unit_sheet_row(k, 8) * fh
		var rope := 0
		var troop := 0
		var low := -999
		for y in fh:
			for x in fw:
				var c := img.get_pixel(j * fw + x, y0 + y)
				if c.a8 < 128:
					continue
				low = maxi(low, y - py)
				if c.r8 == ROPE.r8 and c.g8 == ROPE.g8 and c.b8 == ROPE.b8:
					rope += 1
				# troop uniform (104, 112, 84) under any light: green above red, blue 70-80 % of green
				if (px < 0 or absi(x - px) <= 40) and c.g > c.r and c.b > 0.7 * c.g and c.b < 0.8 * c.g and c.g > 0.16:
					troop += 1
		out.append([rope, troop, low])
	return out


func test_no_rope_and_no_doorway_troops_in_any_base_frame() -> void:
	var sh := _sheet()
	if not check(sh.size() == 2, "VTOL sheet loads"):
		return
	var spec: Dictionary = sh[0]
	var frames: Array = spec.frames
	var bad: Array = []
	var n := 0
	for j in frames.size():
		var f := String(frames[j])
		if f.begins_with("deploy12"):
			continue
		n += 1
		var st := _cell_stats(spec, sh[1], j)
		for k in 8:
			# reload12 frames carry the olive ammo can up to the gun, which the troop test would count: rope only there
			if int(st[k][0]) > 0 or (int(st[k][1]) > 0 and not f.begins_with("reload12")):
				bad.append("%s row %d rope=%d troop=%d" % [f, k, int(st[k][0]), int(st[k][1])])
	# the whole cell is counted, so both side doors (vtoljoin12: left and right) are covered
	print("VTOLROPE12 base frames checked=%d bad=%s" % [n, str(bad)])
	check(n >= 20, "the sheet has its base and ANIM12 body frames (%d)" % n)
	check(bad.is_empty(), "no fast-rope and no troops in the door in any base frame: %s" % str(bad))


func test_deploy_frames_exist_and_the_rope_reaches_the_ground() -> void:
	var sh := _sheet()
	if not check(sh.size() == 2, "VTOL sheet loads"):
		return
	var spec: Dictionary = sh[0]
	var frames: Array = spec.frames
	var names: Array = (spec.get("anim61", {}) as Dictionary).get("deploy12", [])
	check_eq(names.size(), VA.DEPLOY12_N, "anim61.deploy12 names %d frames" % VA.DEPLOY12_N)
	for i in names.size():
		check(frames.has(String(names[i])), "%s is a sheet column" % String(names[i]))
	if names.size() < VA.DEPLOY12_N:
		return
	var idle := _cell_stats(spec, sh[1], frames.find("idle"))
	var rows_rope := 0
	var lows: Array = []
	for h in [2, 3]:   # hold frames: the ropes hang from the bars to the ground and swing
		var st := _cell_stats(spec, sh[1], frames.find(String(names[h])))
		for k in 8:
			if int(st[k][0]) > 0:
				rows_rope += 1
			lows.append(int(st[k][2]) - int(idle[k][2]))
	print("VTOLJOIN12 hold rows with rope=%d / 16, rope foot below the hull (px) %s" % [rows_rope, str(lows)])
	check_eq(rows_rope, 16, "a rope shows in the hold frames in every facing (two ropes: one is always in view)")
	# vtoljoin12c: rows 1 and 5 have both feet beside the craft, 16 px below the pivot (the idle hull ends 9 px below)
	if Cut13.has(VTOL):   # G13 slice 7: at its true size the nose reaches further down the screen than a rope 2 m behind it: each rope on its own
		var off: Array = []
		var seen: Array = []
		var j0 := frames.find("deploy12_0")
		for h in [2, 3]:
			for k in 8:
				for sd in 2:
					var st := _rope_at(spec, sh[1], j0, frames.find(String(names[h])), k, _ground_px(Vector2(spec.pivot[0], spec.pivot[1]), TR.rope_foot(Vector2.ZERO, k * PI / 4.0, sd)))
					if int(st[0]) > 2:
						off.append("hold %d row %d %s: %d px off" % [h, k, ["left", "right"][sd], int(st[0])])
					seen.append(int(st[1]))
		print("VTOLROPE13 rope px round each rope's line, hold 2 and 3, row by row [left, right] %s" % str(seen))
		check(off.is_empty(), "both ropes reach the ground at the simulation's rope feet, in the open, in every facing: %s" % str(off))
		check(seen.min() >= 15, "each of the two ropes is in view in every facing: %s" % str(seen))
	else:
		check(lows.min() >= 6, "the rope reaches the ground below the hull in every facing: %s" % str(lows))
	# vtoljoin12: in every facing at least one rope carries a visible man (the both-ropes frames 10-13)
	var per_row: Array = [0, 0, 0, 0, 0, 0, 0, 0]
	for s in range(10, 14):
		var st := _cell_stats(spec, sh[1], frames.find(String(names[s])))
		for k in 8:
			per_row[k] += int(st[k][1])
	print("VTOLJOIN12 men px per facing, frames 10-13: %s" % str(per_row))
	check(per_row.min() >= 30, "men on a rope in view in all 8 facings: %s" % str(per_row))
	# two ropes: the man alone on the left rope (frame 7) and alone on the right (frame 9) sit on opposite sides
	var apart := 0
	for k in 8:
		var a := _troop_x(spec, sh[1], frames.find(String(names[7])), k)
		var b := _troop_x(spec, sh[1], frames.find(String(names[9])), k)
		if not is_nan(a) and not is_nan(b) and absf(a - b) >= 12.0:
			apart += 1
	check(apart >= 2, "left-rope man and right-rope man are on opposite sides of the craft (%d facings)" % apart)
	var rel := _cell_stats(spec, sh[1], frames.find(String(names[14])))
	var rt := 0
	for k in 8:
		rt += int(rel[k][1])
	check_eq(rt, 0, "ropes let go: nobody left on them")
	# vtoljoin12c: no landed step-out frames (the sim puts landed men down in one tick; they are real units at once)
	check(not frames.has("deploy12_15") and not frames.has("deploy12_16"), "no frames of men in the door")
	for nm in ["deploy12_0", "deploy12_1"]:   # doors opening / shutting, bars out: no man drawn in the door
		var st0 := _cell_stats(spec, sh[1], frames.find(nm))
		for k in 8:
			check_eq(int(st0[k][1]), 0, "%s row %d: nobody in the door" % [nm, k])


## What frame j adds to the hover frame j0 (ropes out, nobody on them) round the rope whose foot is at p: [distance of the nearest added pixel
## to the foot, up to 6, added pixels within 14 px of the rope's upright]. The far rope of a side-on heading is drawn fainter, so any added
## pixel that is not see-through counts.
func _rope_at(spec: Dictionary, img: Image, j0: int, j: int, k: int, p: Vector2) -> Array:
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var near := 6
	var n := 0
	for y in range(maxi(0, int(p.y) - 70), mini(fh, int(p.y) + 7)):
		for x in range(maxi(0, int(p.x) - 14), mini(fw, int(p.x) + 15)):
			var c := img.get_pixel(j * fw + x, k * fh + y)
			if c.a8 < 90 or c.v > 0.2 or img.get_pixel(j0 * fw + x, k * fh + y).is_equal_approx(c):
				continue
			n += 1
			near = mini(near, maxi(absi(x - roundi(p.x)), absi(y - roundi(p.y))))
	return [near, n]


## Mean x of the troop-uniform pixels in column j, sheet row k; NAN when none.
func _troop_x(spec: Dictionary, img: Image, j: int, k: int) -> float:
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var y0 := ArtCatalog.unit_sheet_row(k, 8) * fh
	var sx := 0.0
	var n := 0
	for y in fh:
		for x in fw:
			var c := img.get_pixel(j * fw + x, y0 + y)
			if c.a8 >= 128 and c.g > c.r and c.b > 0.7 * c.g and c.b < 0.8 * c.g and c.g > 0.16:
				sx += x
				n += 1
	return sx / n if n > 3 else NAN


func _cols() -> Array:
	var c: Array = []
	for i in VA.DEPLOY12_N:
		c.append(100 + i)
	return c


## A snapshot rope12 entry as sim/render_snap.gd _rope12_entry writes it (gap 12, slide 24 ticks, sides alternate).
func _r12(ph: String, t0: int, t1: int, n: int, q: int) -> Dictionary:
	var sides: Array = []
	for j in q:
		sides.append((n + j) % 2)
	return {"ph": ph, "t0": t0, "t1": t1, "n": n, "q": q, "aboard": q, "gap": 12, "slide": 24, "sides": sides}


## The sim's drop of q men starting at tick s: rope12 at each tick (null once it is over), as Transport._tick_rope runs.
func _sim_drop(s: int, q: int, tick: int):
	var rig_end := s + 40
	if tick < rig_end:
		return _r12("rig", s, rig_end, 0, q)
	var last := rig_end + (q - 1) * 12
	if tick < last:
		var n := (tick - rig_end) / 12 + 1
		return _r12("drop", rig_end if n == 1 else rig_end + (n - 1) * 12, rig_end + n * 12, n, q - n)
	if tick < last + 20:
		return _r12("stow", last, last + 20, q, 0)
	return null


## vtoljoin12: the air frames come from the sim's ticks: rig (door, bar, rope, hold), each man's slide ending on his
## drop tick, left / right alternating, stow (ropes let go, doors shut), then the normal frames.
func test_view_follows_the_sim_drop_tick_for_tick() -> void:
	VA.forget(901)
	check(_run(901, 0.0, 3.0, false, 6, false, false).all(func(v): return v == -1), "carrying, not unloading: no deploy frame")
	check_eq(VA.deploy12_col([], true, 6, false, false, 901, 0.0, _r12("rig", 0, 40, 0, 6), 5), -1, "a sheet without deploy12 frames: never")
	var seq: Array = []
	for tick in range(100, 240):
		var r = _sim_drop(100, 6, tick)
		var c := VA.deploy12_col(_cols(), r != null or tick < 245, 6, false, false, 901, tick * 0.05, r, tick)
		seq.append(c - 100 if c >= 0 else -1)
	print("VTOLJOIN12 frames tick 100.. %s" % str(seq))
	check(seq.slice(0, 6).all(func(v): return v == 0) and seq.slice(6, 14).all(func(v): return v == 1), "rig: doors 6 ticks, bars + ropes thrown 8 ticks")
	check(seq.slice(14, 16).all(func(v): return v == 2 or v == 3), "then the ropes hang (hold) until the first man swings on")
	# the first man (left rope) slides from tick 116 to 139 and is put down on 140; the second (right) 128..151
	check_eq(seq.slice(16, 28), [4, 4, 4, 4, 4, 4, 5, 5, 5, 5, 5, 5], "first man alone on the left rope, steps 0, 1")
	check_eq(seq.slice(28, 40), [12, 12, 12, 12, 12, 12, 13, 13, 13, 13, 13, 13], "left man low, right man starting")
	check_eq(seq.slice(40, 52), [10, 10, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11], "man 3 on the left starts as man 1 lands")
	# the 6th (right) is put down on 200; from 188 he is alone on the rope (steps 2, 3)
	check_eq(seq.slice(88, 100), [8, 8, 8, 8, 8, 8, 9, 9, 9, 9, 9, 9], "the last man alone on the right rope")
	check_eq(seq.slice(100, 112), [14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14], "stow: ropes let go")
	check(seq.slice(112, 120).all(func(v): return v == 0) and seq.slice(120).all(func(v): return v == -1), "doors shut, then the normal frames: %s" % str(seq.slice(110)))
	VA.forget(901)


## Review nit (findings_rope2.json row 2): a one-tick moving blip in the hover neither cancels the rig nor shows a base
## frame; and the frame drawn never depends on the moving flag while the sim's drop runs.
func test_moving_blip_does_not_cancel_the_rig() -> void:
	VA.forget(905)
	var a: Array = []
	var b: Array = []
	for tick in range(100, 220):
		var r = _sim_drop(100, 6, tick)
		var blip := tick % 10 == 3
		var c1 := VA.deploy12_col(_cols(), true, 6, false, blip, 905, tick * 0.05, r, tick)
		var c2 := VA.deploy12_col(_cols(), true, 6, false, false, 906, tick * 0.05, r, tick)
		a.append(c1)
		b.append(c2)
	check_eq(a, b, "moving blips change nothing while the sim holds the drop")
	check(not a.slice(0, 115).has(-1), "no base frame during the drop")
	VA.forget(905)
	VA.forget(906)


## The frames' men (DEPLOY12_MEN) are what the model draws (RV.vtol_deploy12 men / menr at man12_step).
func test_frame_men_table_matches_the_model_poses() -> void:
	var ps: Array = RV.vtol_deploy12()
	check_eq(ps.size(), VA.DEPLOY12_N, "the model's pose list and the view agree on the count")
	for i in mini(ps.size(), VA.DEPLOY12_N):
		var p: Dictionary = ps[i]
		var want: Array = VA.DEPLOY12_MEN[i]
		var got := [-1, -1]
		for k in 2:
			var key := "men" if k == 0 else "menr"
			var l: Array = p.get(key, [])
			check(l.size() <= 1, "frame %d: at most one man a rope" % i)
			if l.size() == 1:
				for st in VA.DEPLOY12_STEPS:
					if is_equal_approx(float(l[0]), RV.man12_step(st)):
						got[k] = st
		check_eq(got, want, "frame %d draws [left, right] = %s" % [i, str(want)])


## Cut short by a move order (the sim ends rope12 the tick the craft moves off): the shut-door base frame at once
## (review findings_join1 row 5: no half-open doors in flight), drawn a little high and sinking back to its normal
## height within DEPLOY12_CLOSE_S; never a rope.
func test_drop_cut_short_shows_the_shut_base_frame() -> void:
	VA.forget(903)
	for tick in range(100, 150):
		VA.deploy12_col(_cols(), true, 6, false, false, 903, tick * 0.05, _sim_drop(100, 6, tick), tick)
	check_eq(VA.dy12, 0.0, "mid-drop: at the full deploy hover (no offset)")
	var off: Array = []
	var dys: Array = []
	for tick in range(150, 170):
		var c := VA.deploy12_col(_cols(), true, 5, false, true, 903, tick * 0.05, null, tick)
		off.append(c - 100 if c >= 0 else -1)
		dys.append(VA.dy12)
	check(off.all(func(v): return v == -1), "moving off: the base frame (doors shut) from the first tick (%s)" % str(off))
	check(float(dys[0]) < -VA.DEPLOY12_HZ_PX * 0.5 and float(dys[dys.size() - 1]) == 0.0, "it sinks back to its normal height (%s)" % str(dys))
	for k in range(1, dys.size()):
		check(float(dys[k]) >= float(dys[k - 1]), "sinking, never climbing back")
	VA.forget(903)


## Landed (no rope12: the sim puts the men on the ground in one tick, review findings_join1 row 2): when the cargo count
## falls while landed the doors open and shut once (frame 0, no man in the door), drawn at the landed height; a landed
## craft that unloads nothing, or one flying in, keeps its base frames; never a rope.
func test_landed_unload_opens_and_shuts_the_doors() -> void:
	VA.forget(904)
	var before := _run(904, 0.0, 1.0, true, 4, true, false)
	check(before.all(func(v): return v == -1), "landed with men aboard, not yet out: base frames (%s)" % str(before))
	var lo: Array = []
	var dys: Array = []
	var t := 1.0
	while t < 2.5:
		var c := VA.deploy12_col(_cols(), false, 0, true, false, 904, t)
		lo.append(c - 100 if c >= 0 else -1)
		dys.append(VA.dy12)
		t += 0.05
	var n0 := lo.count(0)
	check(lo[0] == 0 and n0 >= 10 and n0 <= 13 and lo.slice(n0).all(func(v): return v == -1), "doors open and shut for %.1f s, then base (%s)" % [VA.DEPLOY12_LAND_S, str(lo)])
	check(not _has_rope(lo), "never a rope")
	check(is_equal_approx(float(dys[0]), VA.DEPLOY12_HZ_PX), "frame 0 is lowered to the landed height (%s)" % str(dys[0]))
	VA.forget(921)   # flies in with the unload flag, lands, men out at once: no rope at any time
	var seq: Array = _run(921, 0.0, 1.5, true, 6, false, true)
	check(seq.all(func(v): return v == -1), "flying in: door shut, no rope (%s)" % str(seq))
	seq.append_array(_run(921, 1.5, 2.0, true, 6, true, false))
	seq.append_array(_run(921, 2.0, 4.0, true, 0, true, false))
	check(not _has_rope(seq) and seq.has(0), "flies in and lands: doors only, no rope in any frame")
	VA.forget(922)   # parked, nothing aboard: nothing happens
	check(_run(922, 0.0, 2.0, false, 0, true, false).all(func(v): return v == -1), "parked empty: base frames")
	VA.forget(904)
	VA.forget(921)
	VA.forget(922)


## vtoljoin12c: the deploy frames draw the craft HZ12 higher; the view climbs into that hover during the rig (doors,
## bars) and sinks back while the doors shut at the end of the stow, so the craft never jumps.
func test_climb_into_the_deploy_hover_and_back() -> void:
	check(is_equal_approx(VA.DEPLOY12_HZ_PX, RV.HZ12 * 9.8), "view offset = model lift x 9.8 px a metre")
	VA.forget(907)
	var dys: Array = []
	var fr: Array = []
	for tick in range(100, 245):
		var r = _sim_drop(100, 6, tick)
		var c := VA.deploy12_col(_cols(), true, 6, false, false, 907, tick * 0.05, r, tick)
		fr.append(c - 100 if c >= 0 else -1)
		dys.append(VA.dy12)
	check(is_equal_approx(float(dys[0]), VA.DEPLOY12_HZ_PX), "rig start: drawn at the normal height (%s)" % str(dys[0]))
	var steps := 0
	for k in range(1, 14):
		check(float(dys[k]) <= float(dys[k - 1]) and float(dys[k - 1]) - float(dys[k]) <= 1.2, "climbing a px at most a tick (%d)" % k)
	for k in range(14, 112):
		if float(dys[k]) != 0.0:
			steps += 1
	check_eq(steps, 0, "ropes out (rig tick 14 to the end of the let-go frames): at the full deploy hover")
	for k in range(112, 120):
		check(fr[k] == 0 and float(dys[k]) >= float(dys[k - 1]) and (k == 112 or float(dys[k]) > 0.0), "doors shut while it sinks (%d: %s)" % [k, str(dys[k])])
	check(fr.slice(120).all(func(v): return v == -1) and dys.slice(120).all(func(v): return v == 0.0), "then the base frames at the normal height")
	var r1 := VA.DEPLOY12_HZ_PX - float(dys[119])
	check(r1 <= 2.0, "the last doors frame is within 2 px of the normal height (%.1f)" % r1)
	VA.forget(907)


## Sheet px of a sim point at offset off (tiles) from the craft, on the ground, in a cell with pivot pv.
func _ground_px(pv: Vector2, off: Vector2) -> Vector2:
	return pv + Vector2((off.x - off.y) * 32.0, (off.x + off.y) * 16.0 + 20.0)


## Distance (px, up to 12; 99 = none) from sheet px p of cell column j, row k, to the nearest opaque pixel.
func _hull_gap(spec: Dictionary, img: Image, j: int, k: int, p: Vector2) -> int:
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var q0 := Vector2i(roundi(p.x), roundi(p.y))
	for r in 13:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var q := q0 + Vector2i(dx, dy)
				if q.x >= 0 and q.y >= 0 and q.x < fw and q.y < fh and img.get_pixel(j * fw + q.x, k * fh + q.y).a8 >= 128:
					return r
	return 99


## Review findings_join1 row 1: in every facing each sim rope foot (Transport.rope_foot) lies clear of the hull drawn in
## the hover frame (deploy12_0: the craft at the deploy hover, no rope, no men), and each rope shows on its own.
func test_both_rope_feet_clear_of_the_hull_in_every_facing() -> void:
	var sh := _sheet()
	if not check(sh.size() == 2, "VTOL sheet loads"):
		return
	var spec: Dictionary = sh[0]
	var pv := Vector2(spec.pivot[0], spec.pivot[1])
	var j := (spec.frames as Array).find("deploy12_0")
	var gaps: Array = []
	for k in 8:
		var g := []
		for sd in 2:
			g.append(_hull_gap(spec, sh[1], j, k, _ground_px(pv, TR.rope_foot(Vector2.ZERO, k * PI / 4.0, sd))))
		gaps.append(g)
	print("VTOLJOIN12C rope foot to hull (px) per row [left, right] %s" % str(gaps))
	for k in 8:
		for sd in 2:
			check(int(gaps[k][sd]) >= 3, "row %d %s rope foot clear of the hull (%d px)" % [k, ["left", "right"][sd], int(gaps[k][sd])])
	# each rope on its own (the model drawn with one rope): rope pixels in view per row
	var cnt: Array = []
	for k in 8:
		var c := []
		for sd in [1.0, -1.0]:
			c.append(_rope_px_alone(spec, k, sd))
		cnt.append(c)
	print("VTOLJOIN12C rope px in view per row [left, right] (hold frame, one rope drawn) %s" % str(cnt))
	for k in 8:
		for i in 2:
			check(int(cnt[k][i]) >= 15, "row %d %s rope in view (%d px)" % [k, ["left", "right"][i], int(cnt[k][i])])


const GR = preload("res://tools/art/g12_roster.gd")
const PIX = preload("res://tools/art/pix.gd")
const TR = preload("res://sim/systems/transport.gd")


## Rope-coloured pixels of hold frame 2 drawn with only the rope on side sd (+1 left, -1 right), sheet row k.
func _rope_px_alone(spec: Dictionary, k: int, sd: float) -> int:
	var ps: Dictionary = (RV.vtol_deploy12()[2] as Dictionary).duplicate()
	ps["only12"] = sd
	var cv = PIX.Canvas.new(int(spec.fw), int(spec.fh))
	GR._model(cv, func(S, T): RV.vtol(S, T, ps), k, Vector2(spec.pivot[0], spec.pivot[1]), {"shadow": false})
	var img: Image = cv.img
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a8 >= 128 and c.r8 == ROPE.r8 and c.g8 == ROPE.g8 and c.b8 == ROPE.b8:
				n += 1
	return n


## Review findings_join1 row 3: the man at the bottom of each rope (last slide step, frames 7 and 9) has his feet on the
## sim's rope foot, 2 px or less, in every facing; the next tick the sim stands him there, so he does not jump.
func test_last_slide_feet_on_the_sim_foot() -> void:
	var sh := _sheet()
	if not check(sh.size() == 2, "VTOL sheet loads"):
		return
	var spec: Dictionary = sh[0]
	var img: Image = sh[1]
	var pv := Vector2(spec.pivot[0], spec.pivot[1])
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var out: Array = []
	for k in 8:
		var row := []
		for sd in 2:
			var j := (spec.frames as Array).find("deploy12_%d" % (7 if sd == 0 else 9))
			var p := _ground_px(pv, TR.rope_foot(Vector2.ZERO, k * PI / 4.0, sd))
			var low := -1
			var xs := 0.0
			var nx := 0
			for y in range(maxi(0, int(p.y) - 14), mini(fh, int(p.y) + 6)):
				for x in range(maxi(0, int(p.x) - 6), mini(fw, int(p.x) + 7)):
					var c := img.get_pixel(j * fw + x, k * fh + y)
					if c.a8 >= 128 and c.g > c.r and c.b > 0.7 * c.g and c.b < 0.8 * c.g and c.g > 0.16:
						if y > low:
							low = y
							xs = 0.0
							nx = 0
						if y == low:
							xs += x
							nx += 1
			row.append([roundi(xs / maxf(nx, 1) - p.x), low - roundi(p.y)] if low >= 0 else [99, 99])
		out.append(row)
	print("VTOLJOIN12C last slide feet - sim foot (px) per row [left [dx, dy], right [dx, dy]] %s" % str(out))
	for k in 8:
		for sd in 2:
			var d: Array = out[k][sd]
			check(absi(int(d[0])) <= 2 and absi(int(d[1])) <= 2, "row %d %s: feet on the rope foot (%s)" % [k, ["left", "right"][sd], str(d)])


## Runs the picker from t0 to t1 in steps of dt with fixed flags and no rope12; returns frame indexes (-1 none).
func _run(id: int, t0: float, t1: float, unload: bool, cnt: int, landed: bool, moving: bool, dt := 0.05) -> Array:
	var o: Array = []
	var t := t0
	while t < t1 - 1e-6:
		var c := VA.deploy12_col(_cols(), unload, cnt, landed, moving, id, t)
		o.append(c - 100 if c >= 0 else -1)
		t += dt
	return o


func _has_rope(seq: Array) -> bool:
	return seq.any(func(v): return v >= 1 and v <= 14)


## The art side of the picker: the shipped sheet's deploy12 columns resolve by name, as BatchArt.frame_col does.
class FakeArt:
	var frames: Array = []
	func frame_col(_def: String, name: String) -> int:
		return frames.find(name)


func test_view_finds_the_deploy_columns_by_name() -> void:
	var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(VTOL, {})
	var fa := FakeArt.new()
	fa.frames = spec.get("frames", [])
	VA._dcols.erase("vtolrope12_probe")
	var cols: Array = VA.deploy12_cols(fa, "vtolrope12_probe")
	check_eq(cols.size(), VA.DEPLOY12_N, "%d deploy columns found in the shipped sheet" % VA.DEPLOY12_N)
	if cols.size() == VA.DEPLOY12_N:
		check_eq(int(cols[0]), (spec.frames as Array).find("deploy12_0"), "first deploy column")
	var none := FakeArt.new()
	none.frames = ["idle", "move"]
	VA._dcols.erase("vtolrope12_none")
	check(VA.deploy12_cols(none, "vtolrope12_none").is_empty(), "a sheet without the set gives no columns")
	VA._dcols.erase("vtolrope12_probe")
	VA._dcols.erase("vtolrope12_none")


## The door gun's shot still starts within 1 px of the drawn gun in all 8 facings (the shipped muzzle table against the
## fire12 columns of the shipped sheet; the measuring helper is the one tests/test_art12z.gd uses).
func test_muzzle_point_still_within_1px() -> void:
	var t7: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/muzzle7.json")) as Dictionary).get("u", {})
	var A12 = load("res://tests/test_art12z.gd")
	if not check(t7.has(VTOL) and A12 != null, "muzzle table row and the art12z helper present"):
		return
	var h = A12.new()
	var gaps: Array = h._vtol_fire12_gaps(t7[VTOL].p.stand)
	print("VTOLROPE12 muzzle point to fire12 gun end (px) %s" % str(gaps))
	check(gaps.max() <= 1.0, "VTOL muzzle within 1 px of the gun in all 8 facings: %s" % str(gaps))
	if h is Node:
		h.free()


# ================================================================ entity_layer hook (vtolrope12b, vtoljoin12)
## A stand-in match view: only what EntityLayer._refresh reads.
class StubMV:
	extends RefCounted
	var snap: Dictionary = {}
	var _world = null
	var player_fid := 0
	var camera = null
	var _alpha := 1.0
	var fog_layer = null
	var terrain_layer = null
	var _ally_fids: Array = []
	var t := 0.0
	func world_readable() -> bool:
		return false
	func anim_time() -> float:
		return t
	func team_color(_f: int) -> Color:
		return Color(0.3, 0.5, 0.9)
	func fog_of(_f: int) -> Dictionary:
		return {}
	func cell_visible(_c) -> bool:
		return true
	func cell_explored(_c) -> bool:
		return true
	func entity_visible(_e) -> bool:
		return true


## The layer outside a scene tree (the test runner has none): the whole map counts as in view.
class ViewEL:
	extends EntityLayer
	func _view_rect() -> Rect2:
		return Rect2(-1e6, -1e6, 2e6, 2e6)


## The deploy / base cells the layer pushed for unit id (by atlas source rect of the split block).
func _pushed(el, id: int, cols: Array) -> Array:
	var c = el.art._ec.get(id)
	if not (c is Array):
		return ["nocache"]
	if int(c[33]) >= Cut13.PAGE:   # G13 slice 7: a cut unit has a page for every picture, and the places in them repeat
		var pages := {}
		for col in cols:
			for r in 8:
				pages[int((c[43] as PackedInt32Array)[int(col) * 8 + r])] = int(col)
		var got: Array = []
		for ii in int(el._n):
			if pages.has(int(el._page[ii])):
				got.append(pages[int(el._page[ii])])
		return got
	var tb: PackedVector2Array = c[38]
	var dep := {}
	for col in cols:
		for r in 8:
			var k := int(col) * 8 + r
			if k < tb.size() and tb[k].x >= 0.0:
				dep[tb[k]] = int(col)
	var hit: Array = []
	for ii in int(el._n):
		var src: Vector2 = el._src[ii]
		if dep.has(src):
			hit.append(dep[src])
	return hit


## Review finding 2: the entity_layer hook. A VTOL snapshot with cargo and the unload flag, held still in the air,
## draws a deploy12 column; flags off, in transit, or landed with no unload draw base columns. Fails when the
## hook in EntityLayer._refresh is deleted.
func test_entity_layer_hook_draws_deploy_columns_only_while_unloading() -> void:
	var w := make_world()
	var id := w.spawn_unit(VTOL, 0, Vector2(20, 20))
	if not check(w.entities.has(id), "VTOL spawned"):
		return
	for k in 3:
		w.step()
	RenderSnap.build(w)
	var base: Dictionary = RenderSnap.latest(w).duplicate()
	var ids: PackedInt32Array = base.ids
	var i := Array(ids).find(id)
	if not check(i >= 0 and (base.get("air", {}) as Dictionary).has(id), "the VTOL is in the snapshot with an air record"):
		return
	var el = ViewEL.new()
	el.art.norm_async = false
	el.art.hd_async = false
	el.icons.art = el.art
	var mv := StubMV.new()
	el.mv = mv
	var cols: Array = VA.deploy12_cols(el.art, VTOL)
	check_eq(cols.size(), VA.DEPLOY12_N, "the layer's art finds the deploy columns")
	var fl0: int = (base.flags as PackedInt32Array)[i] & ~(RenderSnap.FLAG_UNLOAD | RenderSnap.FLAG_LANDED | RenderSnap.FLAG_MOVING | (0xFF << 8))
	var run := func(fl: int, t0: float, t1: float) -> Array:
		var sn := base.duplicate()
		var fa: PackedInt32Array = (base.flags as PackedInt32Array).duplicate()
		fa[i] = fl
		sn.flags = fa
		mv.snap = sn
		var got: Array = []
		var t := t0
		while t < t1:
			mv.t = t
			el._refresh(false, false)
			got.append_array(_pushed(el, id, cols))
			t += 0.1
		return got
	VA.forget(id)
	var tk := int(base.get("tick", 0))   # vtoljoin12: the sim's drop in the snapshot (rig, man 1 on the left rope)
	var g7: Dictionary = (base.get("g7u", {}) as Dictionary).duplicate(true)
	g7[id] = {"rope12": {"ph": "rig", "t0": tk - 20, "t1": tk + 20, "n": 0, "q": 6, "aboard": 6, "gap": 12, "slide": 24, "sides": [0, 1, 0, 1, 0, 1]}}
	base["g7u"] = g7
	var hover: Array = run.call(fl0 | RenderSnap.FLAG_UNLOAD | (6 << 8), 10.0, 11.5)
	check(not hover.is_empty() and hover.all(func(v): return v == int(cols[4])), "the sim's drop in the snapshot: man 1 at the top of the left rope is drawn (%s)" % str(hover))
	g7.erase(id)
	VA.forget(id)
	var still: Array = run.call(fl0 | RenderSnap.FLAG_UNLOAD | (6 << 8), 15.0, 16.0)
	check(still.is_empty(), "unload flag, held still, but no drop in the snapshot: the view never rigs on its own (%s)" % str(still))
	VA.forget(id)
	var plain: Array = run.call(fl0 | (6 << 8), 20.0, 21.0)
	check(plain.is_empty(), "cargo aboard, no unload flag: base columns only (%s)" % str(plain))
	VA.forget(id)
	var transit: Array = run.call(fl0 | RenderSnap.FLAG_UNLOAD | RenderSnap.FLAG_MOVING | (6 << 8), 30.0, 31.0)
	check(transit.is_empty(), "flying in with the unload flag: base columns only (%s)" % str(transit))
	VA.forget(id)
	var parked: Array = run.call(fl0 | RenderSnap.FLAG_LANDED, 40.0, 41.0)
	check(parked.is_empty(), "landed, nothing to unload: base columns only (%s)" % str(parked))
	VA.forget(id)
	el.free()


## hookpic12 (picture review findings_rv6p P1): one rotor disc on each proprotor in every deploy frame and facing.
## The deploy frames draw the craft HZ12 higher in the cell; before the fix the spin layer stayed at the base frame's
## hubs, about 15 px under them, so two discs showed on each rotor. Fails when the spin offset in EntityLayer._refresh
## is removed. (Same probe as tests/test_hookhoist12.gd test_one_rotor_disc_on_the_hoist_frames.)
func test_one_rotor_disc_on_the_deploy_frames() -> void:
	var HT = load("res://tests/test_hookhoist12.gd")
	var h = HT.new()
	var out: Array = []
	for k in 8:
		var L: Array = h.one_unit_layer(VTOL, k)
		if not check(not L.is_empty(), "facing %d: VTOL layer" % k):
			return
		var base: Dictionary = L[2]
		var tk: int = L[5]
		var g0: Dictionary = (base.get("g7u", {}) as Dictionary).duplicate(true)
		var b: Array = HT.rotor_tops(L[0], L[1], base, L[3], L[4], g0, tk, 10.0)
		var g7 := g0.duplicate(true)
		g7[int(L[6])] = {"rope12": _r12("drop", tk - 30, tk + 6, 2, 4)}   # mid drop: full deploy hover
		var d: Array = HT.rotor_tops(L[0], L[1], base, L[3], L[4] | RenderSnap.FLAG_UNLOAD, g7, tk, 10.0)
		(L[0] as Node).free()
		if not check(b.size() == 2 and d.size() == 2, "facing %d: body and spin layer drawn (%s %s)" % [k, str(b), str(d)]):
			continue
		var d0 := float(b[1]) - float(b[0])
		var d1 := float(d[1]) - float(d[0])
		out.append([k, snappedf(d0, 0.1), snappedf(d1, 0.1)])
		check(absf(d1 - d0) <= 2.0, "facing %d: the spin layer sits on the deploy frame's hubs as on the base frame (spin - body top: base %.1f, deploy %.1f)" % [k, d0, d1])
	print("HOOKPIC12 VTOL spin-body top offset per facing [k, base, deploy]: %s" % str(out))
