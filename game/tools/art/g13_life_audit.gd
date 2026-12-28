extends SceneTree
## Walking audit and IMPORT.md positions of the life floors, read from the drawing scripts (nothing is rendered):
##   godot --headless --path . -s tools/art/g13_life_audit.gd [-- --write]
## Prints per worker: loop length, metres walked, top speed, foot slide of the planted foot, moves without steps, and the
## jump over the loop point. --write replaces the generated block of docs/g13/life/IMPORT.md.
const K = preload("res://tools/art/g13_life_kit.gd")
const DT := 0.125
const BEGIN := "<!-- BEGIN GENERATED g13_life_audit.gd -->"
const END := "<!-- END GENERATED -->"


func _init() -> void:
	var md: Array = [BEGIN, "## Positions from the drawing scripts (generated, do not edit)",
		"Tiles (x, y), heights in metres. Extents are the solid boxes and cylinders each group draws; pipes are not counted."]
	for module in ["water", "medicine", "hydro"]:
		var spec: Dictionary = load("res://tools/art/g13_life_%s.gd" % module).spec()
		K.set_canvas(spec)
		K._load_art()
		var worker_s := float(spec.get("worker_s", 6.0))
		var frames := int(round(worker_s / DT))
		var log: Array = []
		var rec: Array = []
		for f in frames:
			K.PLOG = []
			K.REC = []
			K.PLOG_ON = true
			K.REC_ON = true
			K.REC_ONLY = true
			K.LSTATE = "work"
			K.BSTAGE = 4
			K.SIGNS = []
			K.BRIGHT = []
			K.PH = fposmod(f * DT / 6.0, 1.0)
			K.WPH = float(f) / frames
			K._labels = []
			K._T = K.M.pose(K.ORG, 0.0)
			var S: Array = []
			(spec.hall as Callable).call(S)
			log.append(K.PLOG.duplicate())
			if f == 0:
				rec = K.REC.duplicate()
		K.PLOG_ON = false
		K.REC_ON = false
		K.REC_ONLY = false
		md.append("\n### %s" % module)
		if module == "medicine":   # one source: the medicine floor has its own generated file
			md.append("\nEverything about the medicine floor is in `medicine/IMPORT.md`, written by `g13_life_med_import.gd`.")
			_walkers(module, spec, log, worker_s, [])
			continue
		_fixed(spec, _consts(module), md)
		_walkers(module, spec, log, worker_s, md)
		_extents(rec, md)
	md.append(END)
	if OS.get_cmdline_user_args().has("--write"):
		var path := ProjectSettings.globalize_path("res://docs/g13/life/IMPORT.md")
		var txt := FileAccess.get_file_as_string(path)
		var a := txt.find(BEGIN)
		var block := "\n".join(PackedStringArray(md))
		if a >= 0:
			txt = txt.substr(0, a) + block + txt.substr(txt.find(END) + END.length())
		else:
			txt = txt.strip_edges() + "\n\n" + block + "\n"
		FileAccess.open(path, FileAccess.WRITE).store_string(txt)
		print("AUDIT wrote IMPORT.md")
	quit()


## The constants of a floor script and of the scripts it extends.
func _consts(module: String) -> Dictionary:
	var out := {}
	var s: Script = load("res://tools/art/g13_life_%s.gd" % module)
	while s != null:
		out.merge(s.get_script_constant_map())
		s = s.get_base_script()
	return out


## Doors and pits (spec tubes), stack lamps, posts, the no-input sign spot and the sheet crops.
func _fixed(spec: Dictionary, consts: Dictionary, md: Array) -> void:
	md.append("\n| Door / pit | Axis | x | y |\n|---|---|---|---|")
	for t in spec.get("tubes", []):
		var r: Array = t.rect
		md.append("| %s | %s | %s to %s | %s to %s |" % [String(t.get("kind", "tube")), String(t.get("axis", "-")), r[0], r[1], r[2], r[3]])
	for key in ["BEACONS", "POSTS"]:
		var pts: Array = []
		for p in consts.get(key, []):
			pts.append("%s,%s" % [str(snappedf(p.x, 0.01)), str(snappedf(p.y, 0.01))])
		md.append("\n%s: %s." % ["Stack lamps" if key == "BEACONS" else "Worker posts (empty-post figure with no crew)", "; ".join(PackedStringArray(pts))])
	if consts.has("INLET"):
		md.append("No-input warning sign: %s,%s." % [str(snappedf(consts.INLET.x, 0.01)), str(snappedf(consts.INLET.y, 0.01))])
	md.append("State sign: a cased board on a mast at %s,%s, only when the floor is stopped; nothing on the lift deck." % [K.SIGN_MAST.x, K.SIGN_MAST.y])
	md.append("\n| Loop file | Loop s | Crop centre x, y, z | px |\n|---|---|---|---|")
	for c in spec.cycles:
		md.append("| `cycle_%s.gif` | %d | %s, %s, %s | %dx%d |" % [String(c.id), int(c.get("s", spec.get("worker_s", 6.0))), c.at[0], c.at[1], c.at[2], c.size[0], c.size[1]])
	md.append("")


func _foot(e: Array, off: float) -> Vector2:
	var head := Vector2.from_angle(K.face_k(float(e[3])) * PI / 4.0)   # the drawn facing (8 directions)
	return Vector2(float(e[1]), float(e[2])) * 4.0 + head * K.foot(float(e[4]) + off).x * K.UNIT_M


func _walkers(module: String, spec: Dictionary, log: Array, worker_s: float, md: Array) -> void:
	var n: int = (log[0] as Array).size()
	md.append("| Worker | Loop s | x range | y range | Walked m per loop | Top speed m/s |\n|---|---|---|---|---|---|")
	for i in n:
		var row: Dictionary = spec.cycles[i] if i < (spec.cycles as Array).size() else {"id": "w%d" % i}
		var secs := float(row.get("s", worker_s))
		var frames := int(round(secs / DT))
		var walked := 0.0
		var top := 0.0
		var slide := 0.0
		var slide_max := 0.0
		var samples := 0
		var glide := 0
		var turns := 0
		var lo := Vector2(99, 99)
		var hi := Vector2(-99, -99)
		for f in frames:
			if (log[f] as Array).size() != n:
				continue
			var a: Array = log[f][i]
			var b: Array = log[(f + 1) % frames][i]
			var pa := Vector2(float(a[1]), float(a[2]))
			var pb := Vector2(float(b[1]), float(b[2]))
			lo = lo.min(pa)
			hi = hi.max(pa)
			var d := pa.distance_to(pb) * 4.0
			walked += d
			top = maxf(top, d / DT)
			var turning: bool = K.face_k(float(a[3])) != K.face_k(float(b[3]))
			if float(a[4]) >= 0.0 and float(b[4]) >= 0.0 and d > 0.05:
				if turning:
					turns += 1
				else:
					var dp := fposmod(float(b[4]) - float(a[4]) + 0.5, 1.0) - 0.5   # < 0: walking backwards
					for off in [0.0, 0.5]:
						var u := fposmod(float(a[4]) + off, 1.0)
						if u < 0.5 and u + dp < 0.5 and u + dp >= 0.0:
							var sl := _foot(a, off).distance_to(_foot(b, off))
							slide += sl
							slide_max = maxf(slide_max, sl)
							samples += 1
			elif d > 0.06 and float(a[4]) < 0.0 and float(b[4]) < 0.0:
				glide += 1
		var la: Array = log[frames - 1][i]
		var lb: Array = log[0][i]
		var jump := Vector2(float(la[1]), float(la[2])).distance_to(Vector2(float(lb[1]), float(lb[2]))) * 4.0
		print("AUDIT %s %s loop=%.0fs walked=%.1fm top=%.2fm/s slide_mean=%.3fm slide_max=%.3fm n=%d turn_frames=%d glide_frames=%d loop_step=%.2fm" % [
			module, row.id, secs, walked, top, slide / maxi(1, samples), slide_max, samples, turns, glide, jump])
		md.append("| %s | %.0f | %.2f-%.2f | %.2f-%.2f | %.1f | %.2f |" % [row.id, secs, lo.x, hi.x, lo.y, hi.y, walked, top])


func _extents(rec: Array, md: Array) -> void:
	var groups := {}
	var order: Array = []
	for r in rec:
		var src := String(r[6])
		var key := src.substr(0, src.rfind(":"))
		if key == "" or key == "Workers" or src.ends_with(":person"):
			continue
		if not groups.has(key):
			groups[key] = [r[0], r[1], r[2], r[3], r[5]]
			order.append(key)
		var g: Array = groups[key]
		g[0] = minf(g[0], r[0])
		g[1] = maxf(g[1], r[1])
		g[2] = minf(g[2], r[2])
		g[3] = maxf(g[3], r[3])
		g[4] = maxf(g[4], r[5])
	if order.is_empty():
		return
	md.append("\n| Group | x | y | Height m |\n|---|---|---|---|")
	for key in order:
		var g: Array = groups[key]
		md.append("| %s | %.2f-%.2f | %.2f-%.2f | %.1f |" % [key, g[0], g[1], g[2], g[3], g[4]])
