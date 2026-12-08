extends SceneTree
## G12 close-out (view12): windowed drawing cost of a large army, plus the screenshots the lane checks by eye.
##   godot --path . --resolution 1600x900 -s tools/perf/view12_army_probe.gd -- --units=400 [--hd=0|1] [--zoom=1.0]
##         [--ticks=120] [--defs=a,b,c] [--shot=<abs.png>] [--shot-when=recoil|frame] [--shot-frame=F]
##         [--settings-shot=<abs.png>] [--no-fight] [--mix=hd|plain] [--mortal] [--lod=0|1] [--ab=TICKS]
## view12e: also prints VIEW12_STEPS: frames over 100 ms (timed / loading), the art steps inside the worst timed and the
## worst loading frame (sheets built in line, landed from worker threads, normal and hi-def page uploads, with their ms)
## and run totals (stand-ins handed out and drawn, longest stand-in wait). Loading ends when BatchArt.busy() is false.
## An uncapped skirmish; --units soldiers and vehicles in two blocks (half per side) in front of the camera, ordered to
## attack-move into each other, so they walk, fire and die on screen. Vsync off, no frame cap. The blocks spawn 24 tiles
## apart and stand still until every sheet is built (hi-def ones build on worker threads; load_ms / load_worst_ms report
## that wait), then get their orders; one second of game time later it times --ticks sim ticks (default 120 = 6 s of
## game time, the same for every frame rate) and prints
##   VIEW12_ARMY units=N hd=0|1 zoom=Z drawn=D mean_ms=.. p95_ms=.. worst_ms=.. fps=.. lod=..
## --mix=hd (default): infantry crowds and vehicles that have hi-def sheets, plus plain riflemen; --mix=plain: the old
## rifleman / mbt / ifv mix (no hi-def art). Units get 1000x hit points so the crowd stays on screen and keeps firing for
## the whole timing (--mortal: normal hit points). --hd sets ART_HD for the run. --shot-when=recoil saves the first frame where an APC gun is drawn recoiled.
## --lod sets ARMY_LOD (army level of detail off / on; default: on in a window). --ab=T measures the army level of detail
## off and on in the same run: the timed window alternates off / on every T sim ticks (same game, same machine load), and
## prints VIEW12_AB units=N hd=.. off_mean_ms=.. off_p95_ms=.. on_mean_ms=.. on_p95_ms=.. (+ VIEW12_ABPROF per side with --vprof).
## --settings-shot opens the settings menu on its Graphics tab, saves it and quits. Presentation only.

const ViewUtil = preload("res://presentation/view/view_util.gd")
const DEF_MIX := ["rifleman", "rifleman", "rifleman", "grenadier", "mg_team", "rifleman", "mbt", "ifv", "rifleman", "apc"]
const HD_MIX := ["x_pmc_rifle", "x_cell_rifle", "b_grenadiers", "rifleman", "a_hmg_team", "x_pmc_assault", "a_vanguard",
	"x_cell_rifle", "x_pmc_rifle", "g7_b_cn_strike_apc", "rifleman", "b_grenadiers", "x_pmc_sniper", "a_paladin", "x_cell_at",
	"rifleman", "a_hmg_team", "x_pmc_rifle", "m_jackal", "x_cell_rifle"]
var _main
var _f := 0
var _units := 400
var _zoom := 1.0
var _defs: Array = []
var _shot := ""
var _shot_when := "frame"
var _shot_frame := 300
var _settings_shot := ""
var _fight := true
var _mix := "hd"
var _tough := true
var _drawn := PackedInt32Array()
var _ids := [[], []]
var _tick0 := -1          # sim tick when the orders went out (after loading)
var _warm_ticks := 20     # 1 s of game time after the orders before timing
var _ticks := 120         # timed window: 6 s of game time (same game time whatever the frame rate)
var _t_ready0 := 0
var _ready_ms := 0.0
var _load_worst := 0.0
var _times := PackedFloat64Array()
var _last := 0
var _t_spawn := 0
var _centre := Vector2.ZERO
var _done := false
var _ab := 0              # --ab: ticks per off / on window (0 = no alternation)
var _burst := 0           # --burst: consecutive frames saved from --shot-frame on
var _wf := {}             # worst timed frame and the art counters before / after it
var _ctr_prev: Array = []
var _burst_img: Array = []
var _burst_tag: Array = []
var _ab_side := -1
var _ab_skip := 0
var _ab_t := [[], []]       # frame ms per side (plain Arrays: a packed array taken out of an Array is a copy)
var _ab_d := [0, 0]
var _ab_lv := [0, 0]
var _ab_prof := [{}, {}]
var _ab_n := [0, 0]       # frames per side, skipped ones included (the profile divisor)
var _lwf := {}            # view12e: worst loading frame and the art counters before / after it
var _over := 0            # view12e: timed frames over 100 ms
var _load_over := 0       # view12e: loading frames over 100 ms


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--units="):
			_units = int(s.substr(8))
		elif s.begins_with("--hd="):
			OS.set_environment("ART_HD", s.substr(5))
		elif s.begins_with("--zoom="):
			_zoom = float(s.substr(7))
		elif s.begins_with("--ticks="):
			_ticks = int(s.substr(8))
		elif s.begins_with("--defs="):
			_defs = Array(s.substr(7).split(",", false))
		elif s.begins_with("--shot="):
			_shot = s.substr(7)
		elif s.begins_with("--shot-when="):
			_shot_when = s.substr(12)
		elif s.begins_with("--shot-frame="):
			_shot_frame = int(s.substr(13))
		elif s.begins_with("--settings-shot="):
			_settings_shot = s.substr(16)
		elif s == "--no-fight":
			_fight = false
		elif s.begins_with("--mix="):
			_mix = s.substr(6)
		elif s.begins_with("--lod="):
			OS.set_environment("ARMY_LOD", s.substr(6))
		elif s.begins_with("--burst="):
			_burst = int(s.substr(8))
		elif s.begins_with("--ab="):
			_ab = int(s.substr(5))
		elif s == "--mortal":
			_tough = false
		elif s == "--vprof":   # per-node ms per frame (ViewUtil.prof keys) over the timed window
			ViewUtil.prof_on = true
	DisplayServer.window_set_size(Vector2i(1600, 900))
	if _settings_shot != "":
		var st = load("res://presentation/menu/settings.gd").new()
		root.add_child(st)
		return
	_main = load("res://presentation/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_f += 1
	if _f == 3:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	if _settings_shot != "":
		if _f == 40:
			_save(_settings_shot)
			quit(0)
		return false
	if _f == 5:
		var cfg := SimWorld.default_config()
		cfg.supply = "uncapped"
		print("VIEW12 start=", _main.start_match(cfg))
	var mv = _main.match_view
	if mv == null or mv.get("_world") == null:
		return false
	if _t_spawn == 0 and _f >= 30:
		_t_spawn = _f
		_ac0 = [ArtCatalog.main_decodes, ArtCatalog.main_tints, ArtCatalog.main_us]   # draw12z: main-thread art work from here on
		_spawn(mv)
	if _t_spawn > 0 and _f == _t_spawn + 10:
		mv.camera.set_zoom_level(_zoom)
		mv.center_camera_on(_centre)
	var w = mv.get("_world")
	var now := Time.get_ticks_usec()
	if _t_spawn > 0 and _f > _t_spawn + 12 and _tick0 < 0:
		# loading: the units stand still on screen while their sheets (hi-def ones on worker threads) are built
		var lms := float(now - _last) / 1000.0
		if lms > _load_worst:
			_load_worst = lms
			_lwf = {"ms": lms, "f": _f, "before": _ctr_prev, "after": _ctrs(mv)}
		_load_over += 1 if lms > 100.0 else 0
		_ctr_prev = _ctrs(mv)
	var art_busy: bool = mv.entity_layer.art.busy() if mv.entity_layer.art.has_method("busy") else not (mv.entity_layer.art.get("_hd_jobs") as Dictionary).is_empty()
	if _t_spawn > 0 and _tick0 < 0 and _f >= _t_spawn + 60 and (not art_busy or _f >= _t_spawn + 3000):
		_tick0 = int(w.tick)
		_ready_ms = float(now - _t_ready0) / 1000.0
		_order(mv.world)   # view12f: orders go in with no sim step in flight (the wait lands in an untimed warm-up frame)
	if _t_spawn > 0 and _f == _t_spawn + 12:
		_t_ready0 = now
	if _tick0 < 0 or int(w.tick) < _tick0 + _warm_ticks:
		_last = now
		if _tick0 >= 0:
			_ctr_prev = _ctrs(mv)   # view12e: the first timed frame is bracketed too
		_maybe_shot(mv)
		return false
	if _times.is_empty() and _ab == 0:
		ViewUtil.prof.clear()
	if _ab > 0 and _ab_step(mv, int(w.tick), float(now - _last) / 1000.0):
		_last = now
		return false
	_times.append(float(now - _last) / 1000.0)
	_over += 1 if float(_times[-1]) > 100.0 else 0
	var ctr := _ctrs(mv)   # what changed in the frame just timed (worst frame: VIEW12_WORST)
	if float(_times[-1]) > float(_wf.get("ms", 0.0)) and not _ctr_prev.is_empty():
		_wf = {"ms": _times[-1], "f": _f, "before": _ctr_prev, "after": ctr}
	_ctr_prev = ctr
	_last = now
	_drawn.append(int(mv.entity_layer.get("_units_drawn")))
	_maybe_shot(mv)
	if int(w.tick) >= _tick0 + _warm_ticks + _ticks and not _done:
		_done = true
		var s := _times.duplicate()
		s.sort()
		var tot := 0.0
		for x in s:
			tot += x
		var mean := tot / s.size()
		var el = mv.entity_layer
		var dmin := 1 << 30
		var dsum := 0
		for d in _drawn:
			dmin = mini(dmin, d)
			dsum += d
		var alive := 0
		for e in mv.get("_world").entities.values():
			if String(e.get("kind", "")) == "unit":
				alive += 1
		print("VIEW12_ARMY units=%d mix=%s hd=%s zoom=%.2f alive=%d drawn_min=%d drawn_mean=%d frames=%d mean_ms=%.2f p95_ms=%.2f worst_ms=%.1f fps=%.1f lod=%s hd_built=%d load_ms=%.0f load_worst_ms=%.1f" % [_units,
			_mix, OS.get_environment("ART_HD"), mv.camera.zoom.x, alive, dmin, dsum / maxi(1, _drawn.size()), s.size(), mean, s[int(s.size() * 0.95)], s[s.size() - 1],
			1000.0 / mean, str(el.get("army_lod")), int(el.art.hd_built), _ready_ms, _load_worst])
		print("VIEW12_WORST ms=%.1f frame=%d [hd_built, hd_uploads, uploads, cached, spin_cached, decoded, tick] before=%s after=%s" % [
			float(_wf.get("ms", 0.0)), int(_wf.get("f", 0)), str((_wf.get("before", []) as Array).slice(0, 7)), str((_wf.get("after", []) as Array).slice(0, 7))])
		# view12e: what the art code did in the worst timed frame and the worst loading frame, and over the whole run
		var st: Dictionary = el.art.get("steps") if el.art.get("steps") is Dictionary else {}
		# view12f: the loading worst frame's number (a --shot-frame picture is saved after frame F is timed, so its cost shows in F+1)
		print("VIEW12_STEPS over100=%d load_over100=%d worst: %s load_worst(%.1f ms f=%d shot_f=%d): %s run: inline=%d (%.0f ms) landed=%d (%.0f ms) uploads=%d (%.0f ms) hd_uploads=%d (%.0f ms) norm_built=%d standins=%d standin_draws=%d wait_ms_max=%.0f" % [
			_over, _load_over, _step_delta(_wf), float(_lwf.get("ms", 0.0)), int(_lwf.get("f", 0)), _shot_frame, _step_delta(_lwf), int(st.get("inline", 0)), int(st.get("inline_us", 0)) / 1000.0,
			int(st.get("land", 0)), int(st.get("land_us", 0)) / 1000.0, int(st.get("up", 0)), int(st.get("up_us", 0)) / 1000.0,
			int(st.get("hd_up", 0)), int(st.get("hd_up_us", 0)) / 1000.0, int(el.art.get("norm_built") if el.art.get("norm_built") != null else 0),
			int(el.art.get("standins") if el.art.get("standins") != null else 0), int(el.get("standins_drawn") if el.get("standins_drawn") != null else 0),
			float(el.art.get("wait_ms_max") if el.art.get("wait_ms_max") != null else 0.0)])
		# draw12z: the small sheets (turret, building, wreck, rubble, resource, wall, effect, spin, shadow) over the run:
		# built in line on the main thread, built on worker threads and landed, how long something on screen waited
		var ar = el.art
		print("VIEW12_SMALL static_async=%s sh_inline=%d (%.0f ms) sh_built=%d sh_land=%d (%.1f ms) sh_waits=%d static_waits=%d static_standins=%d sh_wait_ms_max=%.0f sh_wait_frames_max=%d unit_inline=%d" % [
			str(ar.get("static_async")), int(st.get("sh_inline", 0)), int(st.get("sh_inline_us", 0)) / 1000.0, int(ar.get("sh_built") if ar.get("sh_built") != null else 0),
			int(st.get("sh_land", 0)), int(st.get("sh_land_us", 0)) / 1000.0, int(ar.get("sh_waits") if ar.get("sh_waits") != null else 0),
			int(ar.get("static_waits") if ar.get("static_waits") != null else 0), int(ar.get("static_standins") if ar.get("static_standins") != null else 0),
			float(ar.get("sh_wait_ms_max") if ar.get("sh_wait_ms_max") != null else 0.0), int(ar.get("sh_wait_frames_max") if ar.get("sh_wait_frames_max") != null else 0),
			int(st.get("inline", 0))])
		print("VIEW12_MAIN since_spawn: decodes=%d tints=%d ms=%.0f" % [ArtCatalog.main_decodes - int(_ac0[0]), ArtCatalog.main_tints - int(_ac0[1]),
			(ArtCatalog.main_us - int(_ac0[2])) / 1000.0])
		var nf: int = mini(ArtCatalog.main_files.size(), ArtCatalog.main_decodes - int(_ac0[0]))
		print("VIEW12_MAIN_FILES ", ArtCatalog.main_files.slice(ArtCatalog.main_files.size() - nf))
		print("VIEW12_QUIT unix=%.1f" % Time.get_unix_time_from_system())   # draw12z: time from quit to process exit
		if ViewUtil.prof_on:
			var parts: Array = []
			var keys: Array = ViewUtil.prof.keys()
			keys.sort()
			for k in keys:
				parts.append("%s=%.2f" % [k, float(ViewUtil.prof[k]) / 1000.0 / s.size()])
			print("VIEW12_PROF units=%d hd=%s %s" % [_units, OS.get_environment("ART_HD"), " ".join(parts)])
		quit(0)
	return false


## --ab: which side (0 off, 1 on) this frame belongs to; switches the entity layer's army level of detail at each window
## edge. Records the frame on its side; true when --ab owns this frame (the run ends through the normal path).
func _ab_step(mv, tick: int, ms: float) -> bool:
	var el = mv.entity_layer
	var side := ((tick - _tick0 - _warm_ticks) / _ab) % 2
	if side != _ab_side:
		if _ab_side >= 0:
			_ab_fold(_ab_side)
		ViewUtil.prof.clear()
		_ab_side = side
		el.army_lod_on = side == 1
		_ab_skip = 2   # the switch frame and the next: the new level takes hold at the next refresh
	if tick >= _tick0 + _warm_ticks + _ticks:
		_ab_fold(_ab_side)
		_ab_report(mv)
		return true
	_ab_n[side] += 1
	if _ab_skip > 0:
		_ab_skip -= 1
		return true
	(_ab_t[side] as Array).append(ms)
	_ab_d[side] += int(el.get("_units_drawn"))
	_ab_lv[side] = maxi(int(_ab_lv[side]), int(el.army_lod))
	return true


func _ab_fold(side: int) -> void:
	for k in ViewUtil.prof:
		_ab_prof[side][k] = float(_ab_prof[side].get(k, 0.0)) + float(ViewUtil.prof[k])
	ViewUtil.prof.clear()


func _ab_report(mv) -> void:
	if _done:
		return
	_done = true
	var out := []
	for side in 2:
		var s: Array = (_ab_t[side] as Array).duplicate()
		s.sort()
		var tot := 0.0
		for x in s:
			tot += x
		var n := maxi(1, s.size())
		out.append("%s_mean_ms=%.2f %s_p95_ms=%.2f %s_frames=%d %s_drawn=%d %s_level=%d" % [["off", "on"][side], tot / n, ["off", "on"][side],
			s[int(s.size() * 0.95)] if s.size() > 0 else 0.0, ["off", "on"][side], s.size(), ["off", "on"][side], int(_ab_d[side]) / n,
			["off", "on"][side], int(_ab_lv[side])])
	print("VIEW12_AB units=%d hd=%s zoom=%.2f %s on_reused=%d" % [_units, OS.get_environment("ART_HD"), mv.camera.zoom.x, " ".join(out),
		int(mv.entity_layer.army_reused)])
	if ViewUtil.prof_on:
		for side in 2:
			var parts: Array = []
			var keys: Array = (_ab_prof[side] as Dictionary).keys()
			keys.sort()
			var n := maxi(1, int(_ab_n[side]))
			for k in keys:
				if float(_ab_prof[side][k]) / 1000.0 / n >= 0.05:
					parts.append("%s=%.2f" % [k, float(_ab_prof[side][k]) / 1000.0 / n])
			print("VIEW12_ABPROF units=%d hd=%s side=%s %s" % [_units, OS.get_environment("ART_HD"), ["off", "on"][side], " ".join(parts)])
	quit(0)


func _maybe_shot(mv) -> void:
	if _shot == "" or _f < (_t_spawn + 20 if _t_spawn > 0 else 1 << 30):
		return
	if _shot_when == "recoil":
		var ag = mv.entity_layer.apc_gun7
		if ag.counts.recoil > 0 and ag.counts.fire > 0:
			print("VIEW12 recoil shot frame=%d last_recoil=%s" % [_f, str(ag.last_recoil)])
			_save(_shot)
			_shot = ""
	elif _burst > 0 and _f >= _shot_frame:
		# --burst=N: N frames in a row from --shot-frame, kept in memory and written at the end (<shot>_<k>.png), each
		# with the frame number, the army level and whether the entity layer kept its last unit list
		var el = mv.entity_layer
		_burst_img.append(root.get_viewport().get_texture().get_image())
		_burst_tag.append("frame=%d level=%d reused_total=%d tick=%d" % [Engine.get_process_frames(), int(el.army_lod), int(el.army_reused), int(mv.get("_world").tick)])
		if _burst_img.size() >= _burst:
			for k in _burst_img.size():
				var p := _shot.get_basename() + "_%d.png" % k
				(_burst_img[k] as Image).save_png(p)
				print("VIEW12 burst ", k, " ", _burst_tag[k], " ", p)
			_shot = ""
			_burst_img.clear()
	elif _f == _shot_frame:
		_save(_shot)
		_shot = ""


var _side := Vector2.ZERO
var _ac0: Array = [0, 0, 0]
var _dirv := Vector2.ZERO


func _order(w) -> void:
	if _fight:
		w.submit({"type": "attack_move", "issuer": 0, "unit_ids": _ids[0], "target": _centre + _dirv * 14.0})
		w.submit({"type": "attack_move", "issuer": 1, "unit_ids": _ids[1], "target": _centre - _dirv * 14.0})
	elif not _ids[0].is_empty():
		w.submit({"type": "move", "issuer": 0, "unit_ids": _ids[0], "target": _centre + _side * 6.0})


func _save(p: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(p)
	print("VIEW12 shot ", p)


func _spawn(mv) -> void:
	# view12f: mv.world joins a sim step in flight before the units are added (adding them while the sim thread ran
	# crashed one run: vehicle_wear9.gd:48 index out of bounds)
	var w = mv.world
	var defs: Array = []
	for d in (_defs if not _defs.is_empty() else (DEF_MIX if _mix == "plain" else HD_MIX)):
		if not Content.unit(String(d)).is_empty():
			defs.append(String(d))
	var a: Vector2 = Vector2(w.factions[0].spawn)
	var b: Vector2 = Vector2(w.factions[1].spawn)
	_centre = a + (b - a).normalized() * 16.0
	var dirv := (b - a).normalized()
	var side := Vector2(-dirv.y, dirv.x)
	var ids := [[], []]
	var n_side := [_units / 2 + _units % 2, _units / 2] if _fight else [_units, 0]
	for fid in 2:
		var c0: Vector2 = _centre - dirv * 12.0 if fid == 0 else _centre + dirv * 12.0
		var k := 0
		var ring := 0
		while ids[fid].size() < int(n_side[fid]) and ring < 80:
			for dx in range(-ring, ring + 1):
				for dy in range(-ring, ring + 1):
					if maxi(absi(dx), absi(dy)) != ring or ids[fid].size() >= int(n_side[fid]):
						continue
					var p: Vector2 = c0 + side * float(dx) * 0.5 + dirv * float(dy) * 0.5   # half-tile spacing: a dense crowd
					var cell := Vector2i(floori(p.x), floori(p.y))
					var def: String = defs[k % defs.size()]
					if w.in_bounds(cell) and SimWorld.Movement.is_passable(w, cell, String(Content.unit(def).move_class)):
						ids[fid].append(w.spawn_unit(def, fid, p))
						k += 1
			ring += 1
	_ids = ids
	_side = side
	_dirv = dirv
	print("VIEW12 spawned side0=%d side1=%d defs=%s centre=%s" % [ids[0].size(), ids[1].size(), str(defs), str(_centre)])


## Art counters for VIEW12_WORST: finished hi-def builds, hi-def page uploads, normal page uploads, cached unit entries,
## cached spin sheets, decoded images, sim tick; view12e (VIEW12_STEPS): in-line sheet builds and their us, landings and
## their us, normal page upload us, hi-def page upload us (0 on code without these counters).
func _ctrs(mv) -> Array:
	var a = mv.entity_layer.art
	var st: Dictionary = a.get("steps") if a.get("steps") is Dictionary else {}
	return [int(a.hd_built), int(a.hd_atlas.uploads), int(a.atlas.uploads), (a._ec as Dictionary).size(), (a._spc as Dictionary).size(),
		ArtCatalog._imgs.size(), int(mv.get("_world").tick), int(st.get("inline", 0)), int(st.get("inline_us", 0)), int(st.get("land", 0)),
		int(st.get("land_us", 0)), int(st.get("up_us", 0)), int(st.get("hd_up_us", 0))]


## view12e: the art steps inside one recorded frame {ms, f, before, after} as "inline=N/ms land=N/ms up=Nx/ms hd_up=Nx/ms cached=+N".
func _step_delta(w: Dictionary) -> String:
	var b: Array = w.get("before", [])
	var a: Array = w.get("after", [])
	if b.size() < 13 or a.size() < 13:
		return "-"
	return "inline=%d/%.1fms land=%d/%.1fms up=%dx/%.1fms hd_up=%dx/%.1fms cached=+%d decoded=+%d" % [int(a[7]) - int(b[7]),
		(int(a[8]) - int(b[8])) / 1000.0, int(a[9]) - int(b[9]), (int(a[10]) - int(b[10])) / 1000.0, int(a[2]) - int(b[2]),
		(int(a[11]) - int(b[11])) / 1000.0, int(a[1]) - int(b[1]), (int(a[12]) - int(b[12])) / 1000.0, int(a[3]) - int(b[3]), int(a[5]) - int(b[5])]
