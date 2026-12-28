extends SceneTree
## Which things in the detailed hangar touch each other: every face is sampled into 10 cm cells, group by group.
const C := 0.10
func _init():
	var H = load(OS.get_environment("HG"))
	var M = load("res://tools/art/g7_cn_mesh.gd")
	for sc in [OS.get_environment("SC")]:
		var S: Array = []
		H.build(S, H.K.R._T(), {"scene": sc})
		var mk: Array = H.MARK
		var G := {}
		for i in mk.size():
			var e: int = mk[i + 1][1] if i + 1 < mk.size() else S.size()
			var d: Dictionary = G.get(mk[i][0], {})      # groups with the same name count as one
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for k in range(int(mk[i][1]), e):
				for f in S[k].f:
					var p: Array = Array(f.w)
					if p.is_empty(): print(f.keys()); quit(); return
					for j in range(1, p.size() - 1):
						var u: Vector3 = p[j] - p[0]
						var w: Vector3 = p[j + 1] - p[0]
						var n := int(maxf(u.length(), w.length()) / (C * 0.8)) + 1
						for a in n + 1:
							for b in n + 1 - a:
								var q: Vector3 = p[0] + u * a / n + w * b / n
								lo = lo.min(q); hi = hi.max(q)
								if q.z > float(OS.get_environment("ZMIN") if OS.has_environment("ZMIN") else "18.36"): d[Vector3i((q / C).floor())] = true
			G[mk[i][0]] = d
			print("%s | %s | x %.2f..%.2f v %.2f..%.2f z %.2f..%.2f" % [sc, mk[i][0], lo.x, hi.x, -hi.y, -lo.y, lo.z, hi.z])
		var ks := G.keys()
		for i in ks.size():
			for j in range(i + 1, ks.size()):
				var a: Dictionary = G[ks[i]] if G[ks[i]].size() < G[ks[j]].size() else G[ks[j]]
				var b: Dictionary = G[ks[j]] if G[ks[i]].size() < G[ks[j]].size() else G[ks[i]]
				var hit: Array = []
				for c in a: if b.has(c): hit.append(Vector3(c) * C)
				if hit.size(): print("   TOUCH %s x %s: %d cells, first %s last %s" % [ks[i], ks[j], hit.size(), hit[0], hit[-1]])
	quit()
