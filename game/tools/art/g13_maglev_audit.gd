extends SceneTree
## G13 LOG-05: overlap audit of the maglev terminal floor art loop (owner 2026-12-11: "no overlapping at all").
## For every one of the 48 loop frames it takes the footprint (plan, metres) of every moving thing - vehicles (true
## model bounding boxes), the airframe cart and its Wyvern, the troops - and tests it against every fixed thing on the
## floor and against every other moving thing. Allowed contacts are listed (a vehicle on its own ramp, on the lift deck,
## on its swap tray; the cart on the crossing and turntable).
##   godot --headless --path . -s tools/art/g13_maglev_audit.gd
const F = preload("res://tools/art/g13_floor_maglev.gd")
const VEH = preload("res://tools/art/g12_roster_models_veh.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")

var boxes = {}


func vbox(id: String) -> Rect2:
	if boxes.has(id):
		return boxes[id]
	var S: Array = []
	VEH.build(id, S, M.pose(Vector2.ZERO, 0.0), {})
	var lo = Vector2(1e9, 1e9)
	var hi = Vector2(-1e9, -1e9)
	for p in S:
		for fc in p.get("f", []):
			for q in fc.w:
				lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
				hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	boxes[id] = Rect2(lo, hi - lo)
	return boxes[id]


static func corners(local: Rect2, c: Vector2, yaw: float, shrink := 0.05) -> PackedVector2Array:
	var a = local.grow(-shrink)
	var out = PackedVector2Array()
	for p in [a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y)]:
		out.append(c + p.rotated(yaw))
	return out


static func rect_poly(r: Array) -> PackedVector2Array:
	return PackedVector2Array([Vector2(r[0], r[2]), Vector2(r[1], r[2]), Vector2(r[1], r[3]), Vector2(r[0], r[3])])


static func overlap(a: PackedVector2Array, b: PackedVector2Array) -> bool:   # SAT for convex quads
	for poly in [a, b]:
		for i in poly.size():
			var e: Vector2 = poly[(i + 1) % poly.size()] - poly[i]
			var ax = Vector2(-e.y, e.x)
			var amin = 1e9
			var amax = -1e9
			for p in a:
				var d = ax.dot(p)
				amin = minf(amin, d)
				amax = maxf(amax, d)
			var bmin = 1e9
			var bmax = -1e9
			for p in b:
				var d2 = ax.dot(p)
				bmin = minf(bmin, d2)
				bmax = maxf(bmax, d2)
			if amax <= bmin or bmax <= amin:
				return false
	return true


func statics() -> Array:   # [name, poly, kind]
	var out: Array = []
	var it = func(n: String) -> Array: return F.item(n)
	for q in [["A1 trough", F.A1], ["A2 trough", F.A2], ["BY trough", F.BY]]:
		out.append([q[0], rect_poly([0.0, 192.0, float(q[1]) - G.TW, float(q[1]) + G.TW]), "trough"])
	for q in [["H1 siding", F.H1], ["H2 siding", F.H2]]:
		out.append([q[0], rect_poly([152.0, 190.0, float(q[1]) - G.TW, float(q[1]) + G.TW]), "trough"])
	for n in ["T1 transfer table", "T2 transfer table", "terminal lift", "main lift", "main stairs", "station control booth",
			"bridge support N", "bridge support island N", "bridge support island S", "bridge support S",
			"W ramp N", "W ramp island", "W ramp S", "E ramp N", "E ramp island", "E ramp S",
			"vehicle service point", "power substation"]:
		out.append([n, rect_poly(it.call(n)), "ramp" if n.contains("ramp") else ("lift" if n == "terminal lift" else "fixed")])
	for n in ["inspection arch module lane", "inspection arch S bay lane"]:
		var a: Array = it.call(n)
		out.append([n + " post", rect_poly([a[0], a[1], a[2], a[2] + 0.5]), "fixed"])
		out.append([n + " post", rect_poly([a[0], a[1], a[3] - 0.5, a[3]]), "fixed"])
	for f in [F.B0 - G.PITCH - 3.0, 126.0]:   # signal posts
		for r in [F.A1, F.A2, F.BY]:
			var e: float = r - G.TW - 1.3
			out.append(["signal", rect_poly([f - 0.3, f + 0.3, e - 0.25, e + 0.25]), "fixed"])
	for q in [[124.6, 4.9], [147.4, 4.9], [124.6, 25.6], [147.4, 25.6]]:   # crossing gate posts
		out.append(["gate post", rect_poly([q[0] - 0.25, q[0] + 0.25, q[1] - 0.25, q[1] + 0.25]), "fixed"])
	for e in [-4.5, 4.5]:   # gantry legs and bogies
		for r in [2.5, 37.5]:
			out.append(["gantry leg", rect_poly([F.C5 + e - 1.4, F.C5 + e + 1.4, r - 0.45, r + 0.45]), "fixed"])
	var b2 = F.bay(1)
	for q in [[F.A1, -1.0], [F.A1, 1.0], [F.A2, 1.0], [F.A2, -1.0]]:   # dock lines
		var ra: float = float(q[0]) + float(q[1]) * G.TW
		var rb: float = float(q[0]) + float(q[1]) * (G.TW + 2.4)
		out.append(["B2 dock", rect_poly([b2.x + 0.3, b2.y - 0.3, minf(ra, rb), maxf(ra, rb)]), "fixed"])
	var b4 = F.bay(3)
	out.append(["A1 troop platform", rect_poly([b4.x + 0.3, b4.y - 0.3, F.A1 + G.TW, F.A1 + G.TW + 4.0]), "fixed"])
	out.append(["A2 troop platform", rect_poly([b4.x + 0.3, b4.y - 0.3, F.A2 - G.TW - 4.0, F.A2 - G.TW]), "fixed"])
	var b3c = F.bay(2).x + G.PITCH * 0.5
	out.append(["A1 fuel rack", rect_poly([b3c - 3.0, b3c + 3.0, F.A1 + G.TW + 0.5, F.A1 + G.TW + 4.5]), "fixed"])
	out.append(["A2 fuel rack", rect_poly([b3c - 3.0, b3c + 3.0, F.A2 - G.TW - 4.5, F.A2 - G.TW - 0.5]), "fixed"])
	# staged vehicles on the A1-B0 outer trays and on the A2-B1 east tray (aboard: inside the trough's car)
	var c0 = F.bay(-1).x + G.PITCH * 0.5
	for k in 2:
		out.append(["A1-B0 staged vehicle", corners(vbox(["a_cg_ward_coach", "a_cg_seismic_crawler"][k]), Vector2(c0 + float(G.TRAY_F[k]), F.A1 - 4.4), PI), "fixed"])
	# the hangar vestibule walls and the north wall either side of the door
	var vb: Array = it.call("hangar vestibule")
	out.append(["vestibule west wall", rect_poly([vb[0] - 0.4, vb[0], vb[2], 0.0]), "fixed"])
	out.append(["vestibule east wall", rect_poly([vb[1], vb[1] + 0.4, vb[2], 0.0]), "fixed"])
	out.append(["vestibule back wall", rect_poly([vb[0], 130.0, vb[2] - 0.4, vb[2]]), "fixed"])
	out.append(["vestibule back wall", rect_poly([142.0, vb[1], vb[2] - 0.4, vb[2]]), "fixed"])
	var edges = [0.0, 20.0, 28.0, 50.0, 58.0, 70.0, 78.0, 126.0, 146.0, 192.0]   # doors: weapons, stacker, pallet, hangar
	for i in range(0, edges.size(), 2):
		out.append(["north wall", rect_poly([edges[i], edges[i + 1], -0.4, 0.0]), "wall"])
	return out


func movers() -> Array:   # [name, poly, info]
	var out: Array = []
	var ramps = ["W ramp N", "W ramp island", "W ramp S", "E ramp N", "E ramp island", "E ramp S"]
	for v in F.vehicles():
		var on = ""
		for n in ramps:
			var r: Array = F.item(n)
			if float(v.f) >= r[0] - 0.5 and float(v.f) <= r[1] + 0.5 and float(v.r) > r[2] and float(v.r) < r[3]:
				on = n
		var tl: Array = F.item("terminal lift")
		var on_lift = float(v.f) > tl[0] and float(v.f) < tl[1] and float(v.r) > tl[2] and float(v.r) < tl[3]
		var on_tray = absf(float(v.f) - F.SLOT) < 0.01
		out.append(["vehicle " + String(v.id), corners(vbox(String(v.id)), Vector2(v.f, v.r), float(v.yaw)),
			{"allow": v.get("allow", [])}])
	var c = F.cart()
	if not bool(c.hidden) and float(c.r) >= -24.0:
		out.append(["airframe cart", corners(Rect2(-3.0, -0.8, 6.0, 1.6), Vector2(c.f, c.r), float(c.yaw)), {"cart": true}])
		if bool(c.loaded):
			out.append(["Wyvern on cart", corners(Rect2(-8.15, -2.6, 16.3, 5.2), Vector2(c.f, c.r), float(c.yaw)), {"cart": true}])
	var b4 = F.bay(3)
	for k in 18:
		var fk = b4.x + G.PITCH * 0.5 - (float(k) + F.PH) * 5.0
		if fk > 12.5:
			out.append(["soldier", corners(Rect2(-0.3, -0.3, 0.6, 0.6), Vector2(fk, 42.2 + (k % 2) * 0.9), 0.0), {}])
	return out


func allowed(m: Array, s: Array) -> bool:   # a vehicle on its own ramp / the lift deck / sliding into its car
	var info: Dictionary = m[2]
	return (info.get("allow", []) as Array).has(String(s[0]))


func _init() -> void:
	var st = statics()
	var bad: Array = []
	var pairs_checked = 0
	for k in 48:
		F.PH = float(k) / 48.0
		var mv = movers()
		for m in mv:
			for s in st:
				pairs_checked += 1
				if overlap(m[1], s[1]) and not allowed(m, s):
					bad.append("frame %d: %s over %s" % [k, m[0], s[0]])
		for i in mv.size():
			for j in range(i + 1, mv.size()):
				pairs_checked += 1
				var a: Array = mv[i]
				var b: Array = mv[j]
				if String(a[0]).begins_with("airframe") and String(b[0]).begins_with("Wyvern"):
					continue
				if overlap(a[1], b[1]):
					bad.append("frame %d: %s touches %s" % [k, a[0], b[0]])
	for id in boxes:
		print("bbox %s %.1f x %.1f m" % [id, (boxes[id] as Rect2).size.x, (boxes[id] as Rect2).size.y])
	print("AUDIT pairs checked %d, problems %d" % [pairs_checked, bad.size()])
	for b in bad.slice(0, 60):
		print("  " + String(b))
	if not bad.is_empty():   # detail for the first few: every mover's pose
		for k in []:
			F.PH = float(k) / 48.0
			for v in F.vehicles():
				print("  f%d %s f %.1f r %.1f z %.1f yaw %.2f" % [k, v.id, v.f, v.r, v.z, v.yaw])
	quit()
