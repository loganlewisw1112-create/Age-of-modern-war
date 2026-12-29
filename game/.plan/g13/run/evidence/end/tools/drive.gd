extends SceneTree
## Plays a practice match from the pack: every floor of every bunker of the player, every page of the bunker card, then the map. Pictures as contact sheets.
## godot --main-pack g13.pck -s drive.gd -- <the bat's flags> --shots=<abs dir>/<name>
var main
var out := ""
var t0 := 0
var cells: Array = []
var pink := 0
var worst := 0   # longest single frame since the last picture, ms
var n_sheet := 0
const PAGES := ["dig", "borers", "network", "stock", "civil", "finds", "lab", "rail", "air", "command", "borer", "maglev", "grid", "design", "refit", "blueprint"]
var most := 99   # bunkers to walk through

func _initialize() -> void:
	t0 = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--most="):
			most = int(a.substr(7))
		if a.begins_with("--shots="):
			out = a.substr(8)
	print("DRIVE exe=", OS.get_executable_path(), " res=", ProjectSettings.globalize_path("res://"), " cwd files=", DirAccess.get_files_at(OS.get_executable_path().get_base_dir()))
	# a run from the source folder would find all of these; the pack holds none of them
	for p in ["res://docs/G13_SCOPE.md", "res://project.godot", "res://assets/art/g13_portal/portal.png", "res://presentation/main.gd", "res://bin/rts_core.dll"]:
		print("DRIVE raw file ", p, " found=", FileAccess.file_exists(p))
	for p in ["res://presentation/main.gdc", "res://assets/art/g13_life/clinic/input_a.bin", "res://project.binary"]:
		print("DRIVE pack file ", p, " found=", FileAccess.file_exists(p))
	change_scene_to_file("res://presentation/main.tscn")
	_go.call_deferred()

func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000)
	while Time.get_ticks_msec() < end:
		var a := Time.get_ticks_msec()
		await process_frame
		worst = maxi(worst, Time.get_ticks_msec() - a)

func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	var px := im.get_data().to_int32_array()
	var bad := 0
	for i in range(0, px.size(), 3):
		if px[i] == -65281:   # 0xFFFF00FF: the magenta stand-in of a missing picture
			bad += 1
	if bad > 20:
		pink += 1
		im.save_png("%s_pink_%s.png" % [out, label.replace(" ", "_").replace("/", "_")])
	print("SHOT %s pink=%d longest_frame_ms=%d t=%d" % [label, bad, worst, Time.get_ticks_msec() - t0])
	worst = 0
	im.resize(800, 450, Image.INTERPOLATE_BILINEAR)
	cells.append(im)
	if cells.size() == 9:
		_sheet()

func _sheet() -> void:
	if cells.is_empty():
		return
	var s := Image.create(2400, 1350, false, Image.FORMAT_RGBA8)
	for i in cells.size():
		s.blit_rect(cells[i], Rect2i(0, 0, 800, 450), Vector2i((i % 3) * 800, (i / 3) * 450))
	s.save_jpg("%s_%d.jpg" % [out, n_sheet], 0.85)
	n_sheet += 1
	cells.clear()

func _go() -> void:
	for i in 3000:
		await process_frame
		main = current_scene
		if main != null and main.get("match_view") != null and main.match_view.get("_world") != null and main.get("hud") != null:
			break
	if main == null or main.get("match_view") == null or main.match_view.get("_world") == null:
		print("DRIVE FAIL no match")
		quit(1)
		return
	var mv = main.match_view
	var hud = main.hud
	await _wait(6.0)
	await _shot("map")
	var sw = mv.under_switch
	var w = mv._world
	var pf: int = mv.player_fid
	var list: Array = w.buildings_of(pf, "a_understrike_entrance").filter(func(e): return not e.get("understrike_floors", []).is_empty())
	print("DRIVE bunkers ", list.map(func(e): return [e.id, e.understrike_floors.map(func(f): return [f.get("room", {}).get("type", ""), f.get("room", {}).get("full13", "")])]))
	for e in list.slice(0, most):
		var first := true
		for i in e.understrike_floors.size():
			sw.enter(int(e.id), i)
			await _wait(3.5)
			await _shot("bunker %d B%d" % [e.id, i + 1])
			var fv = sw.floor_view
			if fv.has_method("shown_mode"):
				for m in ["rooms", "strip", "hall"]:
					if String(fv.get("view_mode")) != m:
						fv.view_mode = m
						await _wait(1.5)
						if String(fv.shown_mode()) == m:
							await _shot("bunker %d B%d %s" % [e.id, i + 1, m])
			if first or i == e.understrike_floors.size() - 1:
				for p in PAGES:
					hud.bunker.set_page(hud, p)
					await _wait(0.8)
					if String(hud.bunker.page) == p:
						await _shot("bunker %d page %s" % [e.id, p])
				hud.bunker.set_page(hud, "floor")
			first = false
	sw.leave()
	await _wait(1.0)
	for turn in 4:
		mv.rotate_view(1)
		await _wait(1.5)
		await _shot("map turned %d" % (turn + 1))
	for b in w.buildings_of(pf).slice(0, 40):
		if String(b.def) in ["a_ugv_bay", "a_ugv_works", "a_juggernaut_hangar", "a_anvil_drop_facility", "a_airfield"]:
			mv.center_camera_on(b.pos)
			main._select([int(b.id)])
			await _wait(1.5)
			await _shot(String(b.def))
	_sheet()
	var nc = load("res://sim/native_core.gd")
	print("DRIVE native available=", nc.available(), " version=", nc.get("_version"))
	print("DRIVE DONE tick=%d pink_pictures=%d ms=%d" % [w.tick, pink, Time.get_ticks_msec() - t0])
	quit(0)
