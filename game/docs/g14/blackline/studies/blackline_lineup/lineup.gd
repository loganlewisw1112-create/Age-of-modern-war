extends SceneTree
## The Blackline line-up in the game's own look: the squad of six, the pair and the five vehicles side by side, smallest to biggest. Reads the approved models only, changes none.
## Godot --headless --path <game> -s lineup.gd -- --out=<folder> [--yaw=15] [--align=0]   -> line.bin, wall.bin (for bl.exe), line.json (where each one stands)
## yaw 45 = straight at the viewer.  align 0 = tails on one line along the wall, 1 = noses on one line.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("../blackline_study/blackline_model.gd")
const R = preload("../blackline_study/rig.gd")
const K = preload("../blackline_study/veh_kit.gd")
const PO = preload("../blackline_study/pod2.gd")
const D = preload("../blackline_study/dropship2.gd")
const TR = preload("../blackline_study/transport.gd")
const Q2 := sqrt(0.5)
const ROW := [["r0", 0.0], ["r1", 0.42], ["r2", 0.42], ["r3", 0.42], ["r4", 0.42], ["r5", 0.42], ["sightline", 1.0], ["deadline", 0.55],
	["lifeline", 1.5], ["nightline", 1.5], ["mastodon", 2.3], ["truck", 1.6], ["dropship", 0.8]]      # owner 2026-12-24: the squad of six, the pair and the five approved vehicles only. name, clear gap to the one before
const HEAD := [[-0.10, -0.10], [0.16, -0.06], [-0.24, -0.08], [0.05, -0.12], [0.22, -0.04], [-0.12, -0.10]]      # each robot looks a little elsewhere
var buf := PackedFloat32Array()
var pal := {}
var pals: Array = []
var u0

func make(nm: String, S: Array, T: Dictionary) -> void:
	if nm.length() == 2:
		var p := R.ready()
		p["hyaw"] = HEAD[int(nm[1])][0]
		p["hpitch"] = HEAD[int(nm[1])][1]
		R.build(S, T, p)
	elif nm == "dropship": D.build(S, T, {})
	elif nm == "transport": TR.build(S, T, {"grip": 1.0, "turret_up": 1.0})
	elif nm == "pod":
		R.block(S, T, Vector3(0, 0, 0.05), Vector3(0.62, 0.62, 0.05), R.STEEL, 0.02)      # low steel stand: the nose is a point
		for s in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0)]:
			R.block(S, T, s * 0.44 + Vector3(0, 0, 0.24), Vector3(0.05 + 0.10 * absf(s.y), 0.05 + 0.10 * absf(s.x), 0.15), R.STEEL, 0.015)
		PO.build(S, T, PO.CARRIED.merged({"X": K.at(Vector3(0, 0, 0.56))}))
	else: u0.make(nm, S, T)

func _init() -> void:
	var o := {"yaw": "15", "align": "0", "out": ""}
	for s in OS.get_cmdline_user_args():
		var p := String(s).trim_prefix("--").split("=", true, 1)
		if p.size() == 2: o[p[0]] = p[1]
	u0 = load((get_script() as Script).resource_path.get_base_dir() + "/make.gd").new()
	B.fine = true
	var T := M.pose(Vector2.ZERO, 0.0)
	var yaw := deg_to_rad(float(o.yaw))
	var al := float(o.align)
	var f := Vector2(cos(yaw), sin(yaw))
	var r := Vector2(-sin(yaw), cos(yaw))      # its right hand: toward screen left
	var view := Vector2(Q2, Q2)
	var S: Array = []
	var u := 0.0
	var info := {}
	for q: Array in ROW:
		var nm: String = q[0]
		B.rng.seed = 41
		B.lit = 1.0
		var n0 := S.size()
		make(nm, S, T)
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for i in range(n0, S.size()):
			for fc in S[i].f:
				for w in fc.w:
					lo = lo.min(w)
					hi = hi.max(w)
		u += float(q[1]) + hi.y
		# tail (or nose) corner nearest the wall (or the viewer) sits on the line
		var side := -r * u
		var back := (side + f * lo.x + r * lo.y).dot(view)
		var front := (side + f * hi.x + r * hi.y).dot(view)
		var t := -lerpf(back, front, al) / f.dot(view)
		var at := side + f * t
		var z := {"wisp": 1.25, "mechanic": 0.95}.get(nm, 0.0) as float
		K.move(S, n0, K.at(Vector3(at.x, at.y, z), yaw))
		u -= lo.y
		info[nm] = {"at": [at.x, at.y, z], "lo": [lo.x, lo.y, lo.z], "hi": [hi.x, hi.y, hi.z]}
		print("PUT %-10s at %.2f %.2f  size %.2f x %.2f x %.2f" % [nm, at.x, at.y, hi.x - lo.x, hi.y - lo.y, hi.z - lo.z])
	write(String(o.out) + "/line.bin", S)
	# grey hall: floor slabs and wall panels, square to the viewer
	var W: Array = []
	var gx := Vector2(Q2, -Q2)      # along the wall, toward screen right
	var wl := float(o.get("wall", "-2.5"))
	var G := K.at(Vector3.ZERO, PI / 4.0)      # x toward the viewer, y toward screen left
	var gap := 0.025
	for i in range(-22, 70):
		for j in range(0, 24):
			R.block(W, T, Vector3(wl + 2.0 + 4.0 * j, -4.0 * i, -0.1), Vector3(2.0 - gap, 2.0 - gap, 0.1), grey(0.416 + 0.0025 * float(posmod(i * 7 + j * 5, 4))), 0.0)
		for j in range(0, 8):
			R.block(W, T, Vector3(wl - 0.25, -4.0 * i, 1.5 + 3.0 * j), Vector3(0.25, 2.0 - gap, 1.5 - gap), grey(0.338 + 0.0025 * float(posmod(i * 5 + j * 3, 4))), 0.0)
	R.block(W, T, Vector3(wl + 40.0, -92.0, -0.30), Vector3(46.0, 200.0, 0.05), grey(0.33), 0.0)      # what shows through the joints
	R.block(W, T, Vector3(wl - 0.55, -92.0, 12.0), Vector3(0.05, 200.0, 13.0), grey(0.27), 0.0)
	R.block(W, T, Vector3(wl + 0.04, -92.0, 0.11), Vector3(0.04, 200.0, 0.11), grey(0.25), 0.0)      # skirting
	for w in W:
		for fc in w.f: fc.edge = false
	K.move(W, 0, G)
	pal = {}
	pals = []
	write(String(o.out) + "/wall.bin", W)
	var j := FileAccess.open(String(o.out) + "/line.json", FileAccess.WRITE)
	j.store_string(JSON.stringify({"yaw": float(o.yaw), "wall": wl, "units": info}))
	j.close()
	quit(0)

static func grey(v: float) -> Array:
	var c := Color(v * 0.992, v, v * 1.012)
	return [c, c, c, c, c, c]

func write(path: String, S: Array) -> void:
	buf = PackedFloat32Array()
	_scene(S)
	_scene([])
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_32(1)
	f.store_32(0)
	f.store_32(buf.size())
	f.store_buffer(buf.to_byte_array())
	f.store_32(pals.size())
	var pb := PackedFloat32Array()
	for r in pals:
		for i in 6:
			var c: Color = r[mini(i, r.size() - 1)]
			pb.append_array([c.r, c.g, c.b])
	f.store_buffer(pb.to_byte_array())
	f.close()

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

