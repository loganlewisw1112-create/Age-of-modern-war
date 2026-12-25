extends SceneTree
## Motion check of the pair clips: jumps between frames, sliding feet, loop gap. --clip=<name>[,<name>]
const P = preload("pairmove.gd")
const R = P.R
var reach := {}
var over := {}
func pts(tag: String, p0: Dictionary, k: float) -> Dictionary:
	var p := R.full(p0)
	var X: Transform3D = p.get("root", Transform3D.IDENTITY)
	var f := R.frames(p)
	var o := {}
	for s in ["l", "r"]:
		o[tag + " foot " + s] = X * ((p["f" + s] as Vector3) * k)
		o[tag + " knee " + s] = X * ((f["knee_" + s] as Vector3) * k)
		o[tag + " hand " + s] = X * ((R.grip(p, p[s + "h"], s).p as Vector3) * k)
	var w := 0.0
	for s in ["l", "r"]:
		var sh: Vector3 = f["shoulder_" + s] if tag == "spotter" else P.B.bp(P.U.at(f.chest, Vector3(0, (-0.062 if s == "l" else 0.062), 0.006)), Vector3(-0.005, (-0.222 if s == "l" else 0.222), 0.300))
		reach[tag + " arm " + s] = sh.distance_to(R.grip(p, p[s + "h"], s).p) / 0.61
		reach[tag + " leg " + s] = (f["hip_" + s] as Vector3).distance_to(f["ankle_goal_" + s]) / 1.03
	o[tag + " hips"] = X * ((p.pel as Vector3) * k)
	o[tag + " head"] = X * (P.B.bp(f.head, Vector3(0.1, 0, 0.1)) * k)
	for g: Array in [["hr", 2.7], ["sg", 0.6]]:
		if p.has(g[0]) and p[g[0]] is Dictionary:
			o[tag + " " + g[0]] = X * (p[g[0]].p as Vector3)
			o[tag + " " + g[0] + " muzzle"] = X * (P.B.bp(P.fr(p[g[0]]), Vector3(g[1], 0, 0)))
	if tag == "spotter" and p.rifle:
		o["spotter rifle"] = X * (p.rp as Vector3)
		o["spotter rifle muzzle"] = X * (P.B.bp(f.rifle, Vector3(1, 0, 0)))
	return o
func _init() -> void:
	var c := ""
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--clip="):
			c = s.trim_prefix("--clip=")
	for nm in c.split(","):
		var A = load((get_script() as Script).resource_path.get_base_dir() + "/clips/" + nm + ".gd")
		var L: float = A.info().len
		var G := {}
		for m in A.get_script_method_list():
			G[m.name] = 1
		if G.has("dbg"):
			A.dbg()
		var dt := 0.02
		var pr := {}
		var v0 := {}
		var bad := {}
		var p0 := {}
		for i in int(round(L / dt)) + 1:
			var t := i * dt
			var o := pts("heavy", A.heavy(t), P.KH)
			o.merge(pts("spotter", A.spotter(t), 1.0))
			if G.has("extra"):
				o.merge(A.extra(t))
			var g: Vector2 = A.ground(t)
			for k in reach:
				if reach[k] > 0.995:
					var q0: Array = over.get(k, [])
					if q0.is_empty() or t - float(q0[-1][1]) > 0.03:
						q0.append([t, t, reach[k]])
					q0[-1][1] = t
					q0[-1][2] = maxf(q0[-1][2], reach[k])
					over[k] = q0
			if i == 0:
				p0 = o
			for k in o:
				var q: Vector3 = o[k] + Vector3(g.x, g.y, 0)
				if pr.has(k):
					var v: Vector3 = (q - pr[k]) / dt
					if v0.has(k):
						var j: float = (v - v0[k]).length()
						if j > float(bad.get(k, [0.0])[0]):
							bad[k] = [j, t, v.length()]
					v0[k] = v
					if k.contains("foot") and q.z < 0.004 and (pr[k] as Vector3).z < 0.004 and v.length() > 0.25:
						print("SLIDE %s t=%.2f %.2f m/s" % [k, t, v.length()])
				pr[k] = q
			if i == int(round(L / dt)):
				var gap := 0.0
				for k in o:
					if p0.has(k):
						gap = maxf(gap, (o[k] as Vector3).distance_to(p0[k]))
				print("%s end-to-start gap %.3f m" % [nm, gap])
		for k in over:
			print("REACH ", k, " ", (over[k] as Array).map(func(q): return "%.2f-%.2f max %.2f" % [q[0], q[1], q[2]]))
		over = {}
		var ks := bad.keys()
		ks.sort_custom(func(a, b): return bad[a][0] > bad[b][0])
		for k in ks.slice(0, 9):
			print("%s jump %s %.2f m/s in one step at t=%.2f (speed %.2f)" % [nm, k, bad[k][0], bad[k][1], bad[k][2]])
	quit()
