extends SceneTree
## Renders the actor layer of a Courser action scene: one transparent PNG per frame (units, props, shadows).
##   godot --headless --path . -s tools/art/g13_courser_scene.gd -- --job=<abs json> [--from=i --to=j]
## Job: {"w","h","o":[x,y],"k","out":dir,"frames":[[actor...],...]}; actor {"lib","fn","pos":[x,y,z],"yaw","pitch","roll",
##   "scale","a":{},"pz":{},"char":0..1}. lib: courser | machine | armor | prop.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")
const P = preload("res://tools/art/pix.gd")
const CO = preload("res://tools/art/g13_courser_models.gd")
const MM = preload("res://tools/art/g12_machine_models.gd")
var AR = load("res://tools/art/g12_rb_armor_models.gd")
var PR = load("res://tools/art/g13_courser_props.gd")


func _init() -> void:
	var job := ""
	var f0 := 0
	var f1 := 1 << 30
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--job="):
			job = s.substr(6)
		elif s.begins_with("--from="):
			f0 = int(s.substr(7))
		elif s.begins_with("--to="):
			f1 = int(s.substr(5))
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(job))
	var k := float(J.k)
	var o := Vector2(float(J.o[0]), float(J.o[1]))
	var frames: Array = J.frames
	var n := 0
	MM.HD = k >= 2.0
	for fi in range(f0, mini(f1, frames.size())):
		var cv = P.Canvas.new(int(J.w), int(J.h))
		var S: Array = []
		var fr = frames[fi]
		var acts = fr
		if fr is Dictionary:
			o = Vector2(float(fr.o[0]), float(fr.o[1]))
			acts = fr.actors
		for ac in acts:
			_actor(S, ac, o, k)
		M.shadow(cv, S, o)
		M.render_z(cv, S, o, 12)
		(cv.img as Image).save_png("%s/f%04d.png" % [J.out, fi])
		n += 1
	MM.PZ = {}
	print("SCENE ok frames=%d" % n)
	quit(0)


func _vec(v) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2])) if v is Array else Vector3.ZERO


func _actor(S: Array, ac: Dictionary, o: Vector2, k: float) -> void:
	var sc := float(ac.get("scale", 1.0))
	var a: Dictionary = ac.get("a", {})
	var lib := String(ac.lib)
	var fn := String(ac.fn)
	var T := M.pose(o, float(ac.get("yaw", 0.0)), _vec(ac.get("pos")) / sc, float(ac.get("pitch", 0.0)), float(ac.get("roll", 0.0)))
	var f: Callable
	if lib == "courser":
		f = func(S2, T2): CO.courser(S2, T2, a)
	elif lib == "machine":
		var pz: Dictionary = ac.get("pz", {})
		f = func(S2, T2):
			MM.PZ = pz
			MM.fn_of(fn).call(S2, T2)
			MM.PZ = {}
	elif lib == "armor":
		f = func(S2, T2): AR.call(fn, S2, T2, a)
	else:
		f = func(S2, T2): PR.call(fn, S2, T2, a)
	var S2: Array = []
	CM._place(f, S2, T, k * sc, Vector3.ZERO)
	var ch := float(ac.get("char", 0.0))
	if ch > 0.0:
		for p in S2:
			for fc in p.f:
				var r2: Array = []
				for c in fc.rp:
					r2.append((c as Color).lerp(Color8(26, 24, 22), ch * 0.8))
				fc.rp = r2
			for d in p.dec:
				if d.has("col"):
					d.col = (d.col as Color).lerp(Color8(26, 24, 22), ch * 0.8)
	S.append_array(S2)
