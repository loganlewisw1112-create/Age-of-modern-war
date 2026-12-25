extends RefCounted
## Test only: what crosses the plane of each side door in night_unload, against the opening.
const U = preload("night_unload.gd")
const R = U.R
const P = U.P
const M = R.M
static func dbg() -> void:
	for side: float in [-1.0, 1.0]:
		var lo := Vector2(99, 99)
		var hi := Vector2(-99, -99)
		var tl := [0.0, 0.0, 0.0]
		var t := 2.6
		while t < 5.2:
			var S: Array = []
			var T := M.pose(Vector2.ZERO, 0.0)
			if side < 0.0:
				var h := U.heavy(t)
				P.heavy(S, T, h, U.heavy_o(t))
				var n: int = S.size()
				U.H.rifle(S, U.B.fx(T, h._bar.p, h._bar.x, h._bar.z), {"only": "barrel"})
				R._move(S, n, S.size(), h.root)
			else:
				P.spotter(S, T, U.spotter(t), U.spot_o(t))
			var a := Vector2(99, 99)
			var b := Vector2(-99, -99)
			for pt: Dictionary in S:
				for fc: Dictionary in pt.f:
					var w: PackedVector3Array = fc.w
					for i in w.size():      # edges cut by the plane of the outer skin
						var p := w[i]
						var q := w[(i + 1) % w.size()]
						for pl: float in [0.90, 1.00, 1.08]:
							var dp := p.y * side - pl
							var dq := q.y * side - pl
							if (dp <= 0.0) != (dq <= 0.0):
								var c := p.lerp(q, dp / (dp - dq))
								a = Vector2(minf(a.x, c.x), minf(a.y, c.z))
								b = Vector2(maxf(b.x, c.x), maxf(b.y, c.z))
			if a.x < 90.0:
				if a.x < lo.x: tl[0] = t
				if b.x > hi.x: tl[1] = t
				if b.y > hi.y: tl[2] = t
				lo = Vector2(minf(lo.x, a.x), minf(lo.y, a.y))
				hi = Vector2(maxf(hi.x, b.x), maxf(hi.y, b.y))
			t += 0.05
		print("CHK %s in the door plane: x %.2f..%.2f, z %.2f..%.2f, at %s (opening x %.2f..%.2f, z %.2f..2.44)" % ["heavy" if side < 0.0 else "spotter", lo.x, hi.x, lo.y, hi.y, tl, U.N.DX0, U.N.DX1, U.N.FLOOR])
