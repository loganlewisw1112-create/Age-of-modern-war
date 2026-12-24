extends SceneTree
## Every Blackline unit and vehicle in its approved look, each built at the origin (nose +x, ground z 0) and written once.
## Godot --headless --path <game> -s units.gd -- --out=<folder>     -> units.mesh, units.pal, units.json. layout.py places them, ray/ draws them.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("../blackline_study/blackline_model.gd")
const R = preload("../blackline_study/rig.gd")
const K = preload("../blackline_study/veh_kit.gd")
const G = preload("../blackline_study/gear.gd")
const U = preload("../blackline_study/support.gd")
const SU = preload("../blackline_study/clips/zz_support.gd")
const PO = preload("../blackline_study/pod2.gd")
const TR = preload("../blackline_study/transport.gd")
const N = preload("../blackline_study/nightline.gd")
const L = preload("../blackline_study/lifeline.gd")
const MA = preload("../blackline_study/mastodon.gd")
const D = preload("../blackline_study/dropship2.gd")
const ME = preload("../atlas_blackline_trailer/mechanic.gd")
const BT = preload("../blackline_study/clips/zz_boxtrailer.gd")
const X = preload("../atlas_blackline_trailer/trailer.gd")
var pal := {}
var pals: Array = []

func make(nm: String, S: Array, T: Dictionary) -> void:
	match nm:
		"wisp": U.wisp(S, B.fx(T, Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)), 1.0)
		"seeker":
			var it := G.stand(Vector3.ZERO, Vector3(0, 0, 1), Vector3(1, 0, 0), 0.050)
			G.seeker(S, T, it, {"open": 1.0, "feet": G.stance(it), "eye": 1.0, "drive": 1.0, "spin": 0.0})
		"picker": L.picker(S, T, {"reach": 0.35})
		"mechanic": ME.mechanic(S, T, 1.0)
		"blackline": R.build(S, T, R.ready())
		"sightline": U.spotter(S, T, R.ready(), {"lens": 0.0, "plate": true})
		"deadline": U.heavy(S, T, SU.carry(), {})
		"pod":
			PO.build(S, T, PO.CARRIED.merged({"X": K.at(Vector3(0, 0, 0.50))}))
		"transport": TR.build(S, T, {"grip": 1.0})
		"lifeline": L.lifeline(S, T, {"fill": 0.6})
		"nightline": N.nightline(S, T, {"light": "red"})
		"mastodon": MA.mastodon(S, T, {"tyaw": 0.0, "dgel": -0.12, "light": "red"})
		"truck":
			BT.hitched(S, T)
			X.trailer(S, T, {})
		"dropship": D.build(S, T, {"gear": 0.0, "plume": 1.0})

func _init() -> void:
	var out := ""
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--out="): out = s.trim_prefix("--out=")
	B.fine = true
	var T := M.pose(Vector2.ZERO, 0.0)
	var f := FileAccess.open(out + "/units.mesh", FileAccess.WRITE)
	var info := {}
	var names := ["wisp", "seeker", "picker", "mechanic", "blackline", "sightline", "deadline", "pod", "transport", "lifeline", "nightline", "mastodon", "truck", "dropship"]
	f.store_32(names.size())
	for nm: String in names:
		B.rng.seed = 41
		B.lit = 1.0
		var S: Array = []
		make(nm, S, T)
		var b := PackedFloat32Array()
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		var nf := 0
		var nd := 0
		for p in S:
			for fc in p.f:
				var id = pal.get(fc.rp)
				if id == null:
					id = pals.size()
					pal[fc.rp] = id
					pals.append(fc.rp)
				b.append_array([(1 if fc.team else 0) + (2 if fc.edge else 0) + (4 if fc.glass else 0), id, fc.dt, fc.n.x, fc.n.y, fc.n.z, fc.w.size()])
				for q in fc.w:
					b.append_array([q.x, q.y, q.z])
					lo = lo.min(q)
					hi = hi.max(q)
				nf += 1
		for p in S:
			for d in p.dec:
				var k: int = {"line": 0, "px": 1, "poly": 2, "puff": 3}[d.k]
				b.append_array([k, 1 if d.get("team", false) else 0, d.col.r, d.col.g, d.col.b, d.col.a, d.n.x, d.n.y, d.n.z, d.get("r", 0.0)])
				var w: Array = [d.a, d.b] if k == 0 else ([d.a] if k in [1, 3] else Array(d.w))
				b.append(w.size())
				for q in w: b.append_array([q.x, q.y, q.z])
				nd += 1
		f.store_32(nf)
		f.store_32(nd)
		f.store_32(b.size())
		f.store_buffer(b.to_byte_array())
		info[nm] = {"lo": [lo.x, lo.y, lo.z], "hi": [hi.x, hi.y, hi.z], "faces": nf, "marks": nd}
		print("UNIT %-10s size %.2f x %.2f x %.2f  z from %.2f  faces %d marks %d" % [nm, hi.x - lo.x, hi.y - lo.y, hi.z - lo.z, lo.z, nf, nd])
	f.close()
	var pb := PackedFloat32Array()
	for rp in pals:
		for i in 6:
			var c: Color = rp[mini(i, rp.size() - 1)]
			pb.append_array([c.r, c.g, c.b])
	var g := FileAccess.open(out + "/units.pal", FileAccess.WRITE)
	g.store_buffer(pb.to_byte_array())
	g.close()
	g = FileAccess.open(out + "/units.json", FileAccess.WRITE)
	g.store_string(JSON.stringify({"names": names, "units": info}))
	g.close()
	quit(0)
