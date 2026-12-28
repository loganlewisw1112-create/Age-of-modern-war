extends SceneTree
## Writes a big scene for fast3.  --clip=<name> --out=<file>  and  --bake=<state> (everything that stands still)  or  --step --from --to --shift (what moves)
## The clip:  info() {len, title, views: [...]},  bake(S, T, state),  frame(D, t),  look(t) -> [state a, state b, 0..1],  cam(t, view name) -> world point in the middle of the picture
var buf := PackedFloat32Array()
var pal := {}
var pals: Array = []
const M = preload("res://tools/art/g7_cn_mesh.gd")
func _init() -> void:
	var o := {}
	for s in OS.get_cmdline_user_args():
		var p := String(s).trim_prefix("--").split("=", true, 1)
		if p.size() == 2:
			o[p[0]] = p[1]
	var dir := (get_script() as Script).resource_path.get_base_dir()
	var D = load(dir + "/scene3.gd")
	var B = load(dir + "/blackline_model.gd")
	var A = load(dir + "/clips/" + String(o.clip) + ".gd")
	if A == null or D == null:
		print("ERROR: clip does not load")
		quit(1)
		return
	B.fine = true
	var inf: Dictionary = A.info()
	var f := FileAccess.open(String(o.out), FileAccess.WRITE)
	var cams: Array = []
	var n := 0
	if o.has("bake"):
		var S: Array = []
		B.rng.seed = 7
		A.bake(S, D.T, String(o.bake))
		f.store_32(1)
		_scene(S)
		_scene([])
		buf.append(0)
		_flush(f, 0)
		n = 1
	else:
		var step := float(o.get("step", "0.04"))
		var a := int(o.get("from", "0"))
		var b := mini(int(round(float(inf.len) / step)) + 1, int(o.get("to", "99999")))
		n = maxi(0, b - a)
		f.store_32(n)
		for i in range(a, b):
			var t := i * step + float(o.get("shift", "0"))
			var d = D.new()
			B.rng.seed = 11 + i
			A.frame(d, t)
			_scene(d.S)
			_scene(d.E)
			buf.append(d.I.size())
			for q: Array in d.I:
				var X: Transform3D = q[2]
				buf.append_array([q[0], q[1].size()])
				for z in q[1]:
					buf.append(z)
				buf.append_array([X.basis.x.x, X.basis.x.y, X.basis.x.z, X.basis.y.x, X.basis.y.y, X.basis.y.z, X.basis.z.x, X.basis.z.y, X.basis.z.z, X.origin.x, X.origin.y, X.origin.z])
			_flush(f, i)
			var c := {"i": i, "t": t, "look": A.look(t)}
			for v: Dictionary in inf.views:
				var w: Vector3 = A.cam(t, v.name)
				c[v.name] = [w.x, w.y, w.z]
			if inf.get("glow", false):      # lights that move: [x, y, metres, strength, [r, g, b]]
				c["glow"] = A.glows(t)
			cams.append(c)
	var m: Array = []
	for P in D.lib:
		buf = PackedFloat32Array()
		_scene(P)
		m.append(buf)
	f.store_32(pals.size())
	var pb := PackedFloat32Array()
	for r in pals:
		for i in 6:
			var c: Color = r[mini(i, r.size() - 1)]
			pb.append_array([c.r, c.g, c.b])
	f.store_buffer(pb.to_byte_array())
	f.store_32(m.size())
	for x: PackedFloat32Array in m:
		f.store_32(x.size())
		f.store_buffer(x.to_byte_array())
	f.close()
	inf["cams"] = cams
	var j := FileAccess.open(String(o.out) + ".json", FileAccess.WRITE)
	j.store_string(JSON.stringify(inf))
	j.close()
	print("OK3 %s frames=%d meshes=%d" % [o.clip, n, m.size()])
	quit(0)

func _flush(f: FileAccess, i: int) -> void:
	f.store_32(i)
	f.store_32(buf.size())
	f.store_buffer(buf.to_byte_array())
	buf = PackedFloat32Array()

func _scene(S: Array) -> void:
	buf.append(S.size())
	for p in S:
		buf.append_array([p.layer, p.bias, p.sum.x, p.sum.y, p.sum.z, p.n, p.f.size(), p.dec.size()])
		for fc in p.f:
			var id = pal.get(fc.rp)
			if id == null:
				id = pals.size()
				pal[fc.rp] = id
				pals.append(fc.rp)
			buf.append_array([(1 if fc.team else 0) + (2 if fc.edge else 0) + (4 if fc.glass else 0), id, fc.t, fc.dt, fc.n.x, fc.n.y, fc.n.z, fc.c.x, fc.c.y, fc.c.z, fc.w.size()])
			for q in fc.w:
				buf.append(q.x)
				buf.append(q.y)
				buf.append(q.z)
		for d in p.dec:
			var k: int = {"line": 0, "px": 1, "poly": 2, "puff": 3}[d.k]
			buf.append_array([k, 1 if d.get("team", false) else 0, d.col.r, d.col.g, d.col.b, d.col.a, d.n.x, d.n.y, d.n.z])
			match k:
				0: buf.append_array([2, d.a.x, d.a.y, d.a.z, d.b.x, d.b.y, d.b.z])
				1: buf.append_array([1, d.a.x, d.a.y, d.a.z])
				2:
					buf.append(d.w.size())
					for q in d.w:
						buf.append(q.x)
						buf.append(q.y)
						buf.append(q.z)
				3: buf.append_array([2, d.a.x, d.a.y, d.a.z, d.r, 0, 0])

