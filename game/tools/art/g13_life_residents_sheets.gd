extends SceneTree
## The residents' game sheets (POP-02), drawn by g13_life_residents.gd: assets/art/g13_life/residents/units/<look>.png, one column a frame, 8 rows
## (facing 0 = +x, clockwise on the floor), and manifest.json. One look a worker thread.
##   godot --headless --path . -s tools/art/g13_life_residents_sheets.gd [-- --only=adult_0,child_1] [--out=<abs dir>]

const R = preload("res://tools/art/g13_life_residents.gd")

var _dir := ""
var _faceless: Array = []       # looks whose face does not show: the run fails


func _init() -> void:
	_dir = ProjectSettings.globalize_path("res://assets/art/g13_life/residents/")
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--only="):
			only = Array(String(a).substr(7).split(","))
		elif String(a).begins_with("--out="):
			_dir = String(a).substr(6).trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(_dir + "units")
	var looks := R.looks()
	var ids: Array = looks.keys().filter(func(i): return only.is_empty() or only.has(i))
	var t0 := Time.get_ticks_msec()
	if OS.get_cmdline_user_args().has("--time"):   # how long each clip takes, one thread
		for id in ids:
			for c in R.clips_of(looks[id]):
				var t1 := Time.get_ticks_usec()
				print(id, " ", c)
				for i in int(R.CLIPS[c][0]):
					R.paint(R.Canvas.new(R.FW, R.FH), R.PIV, 1, looks[id], String(c), i)
				print("   %d us a figure" % ((Time.get_ticks_usec() - t1) / int(R.CLIPS[c][0])))
		quit()
		return
	var g := WorkerThreadPool.add_group_task(func(i: int) -> void: _sheet(String(ids[i]), looks[ids[i]]), ids.size(), 4, true)
	WorkerThreadPool.wait_for_group_task_completion(g)
	var bed = R.Canvas.new(36, 34)
	R.cot(bed, Vector2(18, 22))
	bed.image().save_png(_dir + "cot.png")
	var veh := {}
	for id in looks:
		veh[id] = entry(String(id), looks[id])
	var clips := {}
	for c in R.CLIPS:
		clips[c] = {"n": R.CLIPS[c][0], "fps": R.CLIPS[c][1]}
	var f := FileAccess.open(_dir + "manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"group": "g13_life/residents", "clips": clips, "source": "tools/art/g13_life_residents_sheets.gd from g13_life_residents.gd", "cot": {"file": "cot.png", "pivot": [18, 22]}, "vehicles": veh}, " ", true))
	f.close()
	print("RESIDENTS %d looks, %d frames of the biggest, %d ms" % [ids.size(), _frames(looks.water_0).size(), Time.get_ticks_msec() - t0])
	print("FACES %d of %d show toward the viewer and not from behind" % [ids.size() - _faceless.size(), ids.size()])
	quit(0 if _faceless.is_empty() else 1)


static func _frames(st: Dictionary) -> Array:
	var out: Array = []
	for c in R.clips_of(st):
		for i in int(R.CLIPS[c][0]):
			out.append("%s_%d" % [c, i])
	return out


func _sheet(id: String, st: Dictionary) -> void:
	var names := _frames(st)
	var out := Image.create(names.size() * R.FW, 8 * R.FH, false, Image.FORMAT_RGBA8)
	var x := 0
	for c in R.clips_of(st):
		for i in int(R.CLIPS[c][0]):
			for k in 8:
				var cv = R.Canvas.new(R.FW, R.FH)
				R.paint(cv, R.PIV, k, st, String(c), i)
				out.blit_rect(cv.image(), Rect2i(0, 0, R.FW, R.FH), Vector2i(x * R.FW, k * R.FH))
			x += 1
	out.save_png(_dir + "units/" + id + ".png")
	var idle := R.FW * (int(R.CLIPS.move12[0]) + int(R.CLIPS.turnstep12_l[0]) + int(R.CLIPS.turnstep12_r[0]))
	var toward := R.skin_seen(out, st, idle, 1)
	var away := R.skin_seen(out, st, idle, 5)
	if toward < 4 or toward < 2 * away:
		push_error("FACE %s: %d skin pixels toward the viewer, %d from behind" % [id, toward, away])
		_faceless.append(id)


## The sheet's entry, with the walk's own numbers for the MOTION12 check (metres, from the function that poses the legs).
static func entry(id: String, st: Dictionary) -> Dictionary:
	var a := {"v": 12, "kick12": 0.0}
	var start := {}
	var x := 0
	for c in R.clips_of(st):
		var n := int(R.CLIPS[c][0])
		a[c] = range(n).map(func(i): return "%s_%d" % [c, i])
		start[c] = x
		x += n
	var sc := float(st.get("sc", 1.0))
	var fx: Array = []
	var fz: Array = []
	for i in 12:
		var l := R.foot(st, i / 12.0 + 0.5)
		var r := R.foot(st, i / 12.0)
		fx.append([snappedf(l.x * R.UNIT_M * sc, 0.001), snappedf(r.x * R.UNIT_M * sc, 0.001)])
		fz.append([snappedf(l.y * R.UNIT_M * sc, 0.001), snappedf(r.y * R.UNIT_M * sc, 0.001)])
	a["move12_tile"] = snappedf(4.0 / R.stride(st), 0.001)
	a["motion12"] = {"kinds": ["walker"], "gait": {"legs": 2, "duty": R.DUTY, "stride_m": R.stride(st), "phase": [0.5, 0.0], "feet_x": fx, "feet_z": fz}}
	return {"file": "units/%s.png" % id, "fw": R.FW, "fh": R.FH, "pivot": [int(R.PIV.x), int(R.PIV.y)], "facings": 8, "frames": _frames(st), "start": start, "anim61": a,
		"group": st.g, "height_m": snappedf(1.8 * sc, 0.01), "run_stride_m": R.run_stride(st), "armed": false}
