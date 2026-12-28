extends SceneTree
## Art upgrade, G13 slice 7: the ramp and loading pictures of the Human A dropship (a_vtol_dropship), from its approved model
## (upg_models3.gd vtol) with the rear door open. The map plays them while the craft stands on the ground (entity_layer._push_bay),
## in the column order of the older dropship sheets:
##   a_vtol_dropship_bay              hover flight transition landed ramp_down apc_ramp bay_open squad_in drones
##   a_vtol_dropship_bay_apcload      a vehicle drives up to the ramp and in (backwards: out)
##   a_vtol_dropship_bay_squadload    soldiers walk up the ramp, one 1.2 m spacing per loop of four; _squadunload: down
##   godot --headless --path . -s tools/art/g14_upgrade/up14_bay.gd                        all four, into assets/art/g14_upgrade
##   ... -- --preview=<abs png> [--sheet=_apcload] [--frames=0,3] [--rows=0,3,5]           a contact sheet, writes nothing else
## Afterwards run tools/art/cut_units13.gd with the four ids. A full g14_up_install.gd rewrites the folder: run this again after it.
## The cabin is 2.0 m wide, the strike APC 3.5 m: it is drawn at true size up to the door and not beyond it.
const RB = preload("res://tools/art/g12_rb.gd")
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const L = preload("res://tools/art/g12_lib.gd")
const CNA = preload("res://tools/art/g7_cn_air.gd")
const U = preload("upg_models.gd")
const U3 = preload("upg_models3.gd")

const ID := "a_vtol_dropship"
const CARGO := "g7_cn_strike_apc"
const OUT := "res://assets/art/g14_upgrade/"
const SHEETS := {
	"_bay": ["hover", "flight", "transition", "landed", "ramp_down", "apc_ramp", "bay_open", "squad_in", "drones"],
	"_bay_apcload": ["apc_load_0", "apc_load_1", "apc_load_2", "apc_load_3", "apc_load_4", "apc_load_5"],
	"_bay_squadload": ["squad_load_0", "squad_load_1", "squad_load_2", "squad_load_3"],
	"_bay_squadunload": ["squad_unload_0", "squad_unload_1", "squad_unload_2", "squad_unload_3"]}
const FLY_POSE := {"hover": "hover", "flight": "move", "transition": "landing", "drones": "hover"}
const DRONES_UP := 1.1                     # metres the craft hovers while its drones start
## The door, in model metres (the map scale of the craft is 0.826): the hull's underside between these two sections opens.
const HINGE := -3.3
const TAIL := -8.7
const DOOR_FACES := [28, 29, 30, 36, 37, 38]   # vtol()'s first part: the three lower faces of its last two sections
const DECK := -1.0
const RAMP_L := 3.5
const RAMP_W := 0.98
## Real metres along the craft's axis (nose +): the vehicle's centre per picture, the plane it vanishes at, the soldiers' file.
const CARGO_AT := [-12.36, -10.7, -8.9, -6.9, -4.6, 3.2]   # the first is where the simulation hides it (Transport, apc_u)
const CARGO_END := -5.6
const FILE_SP := 1.2
const FILE_F0 := -10.4                     # Transport.SEQ_DEF foot_u: the soldier leaves / enters the map here
const FILE_F1 := -1.6
const WALK := ["walk_a", "walk_2", "walk_b", "walk_5"]

static var _man := {}


func _init() -> void:
	RB.libs()
	var lane: GDScript = load("res://tools/art/g14_upgrade/up14_models.gd")
	for id in [ID, CARGO]:
		RB._libs[id] = {"lib": lane, "u": lane.get_script_constant_map().UNITS[id], "file": "res://tools/art/g14_upgrade/up14_models.gd"}
	_man = JSON.parse_string(FileAccess.get_file_as_string(OUT + "manifest.json"))
	var a := {}
	for x in OS.get_cmdline_user_args():
		var kv := String(x).trim_prefix("--").split("=")
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	if a.has("preview"):
		_preview(a)
	else:
		_build()
	quit()


# ---------------------------------------------------------------- one picture
static func _ctx() -> Dictionary:
	return RB._ctx(ID, {"sp": _man.vehicles[ID]}, RB._libs[ID])


## Row r of frame fname, hk times map size, on a w x h canvas with the ground point at o.
static func cell(fname: String, r: int, hk: float, w: int, h: int, o: Vector2):
	var ctx := _ctx()
	var n := int(fname.get_slice("_", 2)) if fname.contains("load_") else 0
	var open := not fname in ["hover", "flight", "transition", "landed"]
	var pose: Dictionary = RB.old_pose(ctx, FLY_POSE.get(fname, "landed"), 1.0)
	if fname == "drones":
		pose["lift"] = DRONES_UP
	var k := hk * float(ctx.scale)
	var yaw := V7.row_yaw(r)
	var T := M.pose(o, yaw, Vector3(0, 0, float(pose.get("lift", 0.0)) / float(ctx.scale)), float(pose.get("pitch", 0.0)))
	var S: Array = []
	(ctx.lib as Script).call(String(ctx.fn), S, T, pose.merged({"hk": hk, "id": ID}))
	if open:
		_open_door(S, M.sub(T, Vector3(0, 0, float(ctx.u.up))), yaw, float(T.pos.z) + float(ctx.u.up), 0.5 if fname == "drones" else -1.0)
	RB._scale(S, k)
	if fname == "apc_ramp":
		_cargo(S, o, yaw, float(CARGO_AT[3]), 3, hk)
	elif fname == "bay_open":
		_cargo(S, o, yaw, float(CARGO_AT[-1]), 0, hk)
	elif fname.begins_with("apc_load_"):
		_cargo(S, o, yaw, float(CARGO_AT[n]), n, hk)
	elif fname == "squad_in" or fname.begins_with("squad_"):
		_file(S, o, r, yaw, n, fname.begins_with("squad_unload"), hk, float(ctx.scale) * float(ctx.u.up))
	elif fname == "drones":
		var D: Array = []
		CNA.drones(D, M.pose(o, yaw, Vector3(0, 0, DRONES_UP)))
		RB._scale(D, hk)
		S.append_array(D)
	var cv = P.Canvas.new(w, h)
	if not FLY_POSE.has(fname):
		M.shadow(cv, S, o, M.SHADOW.a, Vector2.ZERO)
	M.render_z(cv, S, o, int(ctx.seed))
	C.selout(cv)
	if hk >= 2.0:
		C.selout(cv)
	return cv


## Takes the door out of the hull and puts the lit bay and the lowered ramp in. T = the model's own frame, z0 = its height above the
## ground; drop = how far the ramp hangs in flight (radians), below 0: down to the ground.
static func _open_door(S: Array, T: Dictionary, yaw: float, z0: float, drop: float) -> void:
	var hull: Dictionary = S[0]
	var left: Array = []
	for i in hull.f.size():
		if not DOOR_FACES.has(i):
			left.append(hull.f[i])
	hull.f = left
	hull.dec = (hull.dec as Array).filter(func(d): return not _on_door(d, yaw, z0))
	var vt: Array = U3.VT
	var secs: Array = []
	for e in [[0.0, 1.22, 0.2, 1.3], vt[4], vt[5], vt[6]]:
		secs.append([float(e[0]) + (0.1 if float(e[0]) < -8.0 else 0.0), _ring(float(e[1]) * 0.88, float(e[2]), float(e[3]) * 0.88)])
	var wall: Array = C.ramp(CNA.INTERIOR)
	var bay := M.part(S, 0.4)
	var skip: Array = []
	for sg in [1, 2]:
		for j in [4, 5, 6]:
			skip.append([sg, j])
	M.loft(bay, T, secs, wall, {"flip": true, "skip": skip, "edge": false})
	for s: float in [-1.0, 1.0]:
		M.dline(bay, T, Vector3(-0.4, s * 0.85, 0.65), Vector3(-5.4, s * 0.75, 1.0), CNA.BAY_LIT, Vector3(0, -s, 0))
		for f: float in [-0.8, -1.6, -2.4]:
			M.dline(bay, T, Vector3(f, s * 0.98, -0.6), Vector3(f, s * 0.95, 0.6), C.ca(wall[0], 0.6), Vector3(0, -s, 0))
	var dk := M.part(S, 0.45)
	L.bx(dk, T, HINGE, 0.0, -0.95, 0.95, DECK - 0.1, DECK, C.ramp(CNA.DECK), Vector3.ZERO, {"edge": false})
	for y: float in [-0.6, 0.0, 0.6]:
		M.dline(dk, T, Vector3(-0.1, y, DECK + 0.01), Vector3(HINGE + 0.05, y, DECK + 0.01), C.ca(C.ramp(CNA.DECK)[3], 0.6), Vector3(0, 0, 1))
	M.dpoly(dk, T, [Vector3(-0.5, -0.9, DECK + 0.01), Vector3(-0.5, 0.9, DECK + 0.01), Vector3(HINGE, 0.9, DECK + 0.01), Vector3(HINGE, -0.9, DECK + 0.01)], CNA.GLOW, Vector3(0, 0, 1))
	# the ramp: the lower half of the door, hinged at the deck
	var pitch := asin(clampf((z0 + DECK - 0.05) / RAMP_L, 0.0, 1.0)) if drop < 0.0 else drop
	var rp := M.part(S, 1, 0.3)
	var Tr := M.sub(T, Vector3(HINGE, 0, DECK), PI, -pitch)
	var sk: Array = L.rp(U.HULL)
	L.bx(rp, Tr, 0.0, RAMP_L, -RAMP_W, RAMP_W, -0.1, 0.0, sk)
	for i in 7:
		M.dline(rp, Tr, Vector3(0.35 + i * 0.45, -0.8, 0.01), Vector3(0.35 + i * 0.45, 0.8, 0.01), U.SEAM, Vector3(0, 0, 1))
	M.dline(rp, Tr, Vector3(RAMP_L - 0.06, -0.95, 0.01), Vector3(RAMP_L - 0.06, 0.95, 0.01), U.HAZ, Vector3(0, 0, 1))
	M.dpoly(rp, Tr, [Vector3(0.05, -0.85, 0.012), Vector3(0.05, 0.85, 0.012), Vector3(1.3, 0.7, 0.012), Vector3(1.3, -0.7, 0.012)], CNA.GLOW, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		L.bx(rp, Tr, 0.0, RAMP_L - 0.1, minf(s * RAMP_W, s * (RAMP_W - 0.08)), maxf(s * RAMP_W, s * (RAMP_W - 0.08)), 0.0, 0.09, L.rp(U.HULL_D))
		L.rod(rp, T, Vector3(HINGE - 1.5 * cos(pitch), s * RAMP_W, DECK - 1.5 * sin(pitch) + 0.05), Vector3(HINGE - 0.6, s * 1.05, 0.1), 0.045, L.rp(U.STEEL), 5)


static func _ring(rw: float, zc: float, rh: float) -> PackedVector2Array:   # as g12_roster_models_veh._ell, the hull's own rings
	var o := PackedVector2Array()
	for i in 8:
		var a := TAU * (i + 0.5) / 8
		o.append(Vector2(cos(a) * rw, zc + sin(a) * rh))
	return o


## A seam, rivet or line of the closed door (its middle lies on the lower faces behind the hinge).
static func _on_door(d: Dictionary, yaw: float, z0: float) -> bool:
	var w := Vector3.ZERO
	if d.has("w"):
		for q in d.w:
			w += q / float((d.w as PackedVector3Array).size())
	else:
		w = ((d.a as Vector3) + (d.b as Vector3)) * 0.5 if d.has("b") else d.a
	var x := w.x * cos(yaw) + w.y * sin(yaw)
	var y := absf(w.y * cos(yaw) - w.x * sin(yaw))
	var z := w.z - z0
	if x > HINGE + 0.02 or x < TAIL - 0.05 or y > 1.3:
		return false
	var a: Array = U3.VT[4] if x > -6.6 else U3.VT[5]
	var b: Array = U3.VT[5] if x > -6.6 else U3.VT[6]
	var t := (x - float(a[0])) / (float(b[0]) - float(a[0]))
	return z < lerpf(float(a[2]), float(b[2]), t) - 0.36 * lerpf(float(a[3]), float(b[3]), t)


# ---------------------------------------------------------------- what goes in
## The strike APC with its centre at x metres along the axis, facing the nose, at true size. Nothing of it is drawn past CARGO_END
## (it is inside); once in, its tail shows in the bay.
static func _cargo(S: Array, o: Vector2, yaw: float, x: float, i: int, hk: float) -> void:
	var n := Vector3(cos(yaw), sin(yaw), 0)
	var side := Vector3(-sin(yaw), cos(yaw), 0)
	var inside := x > 0.0
	var sc := float(RB._libs[ID].u.scale)
	var S2: Array = []
	var z := (float(RB._libs[ID].u.up) + DECK) * sc if inside else 0.0
	(RB._libs[CARGO].lib as Script).call(CARGO, S2, M.pose(o, yaw, n * x + Vector3(0, 0, z)), {} if inside else {"move": 1.0, "D": x, "t": i / 4.0, "hk": hk, "id": CARGO})
	if inside:   # only what the cabin holds of it
		for p in [[side, 0.9 * sc], [-side, 0.9 * sc], [n, 0.0], [Vector3(0, 0, 1), (float(RB._libs[ID].u.up) + 0.9) * sc]]:
			_clip(S2, p[0], p[1])
	elif x + 4.2 > CARGO_END:
		_clip(S2, n, CARGO_END)
		var cap := M.part(S2, 1)
		var G := M.pose(o, yaw)
		M.face(cap, G, [Vector3(CARGO_END, -1.45, 0.6), Vector3(CARGO_END, 1.45, 0.6), Vector3(CARGO_END, 1.2, 2.5), Vector3(CARGO_END, -1.2, 2.5)],
			Vector3(CARGO_END - 1.0, 0, 1.5), C.ramp(Color8(30, 32, 32)), {"edge": false})
	RB._scale(S2, hk)
	M.merge(S, S2, 0.6, 0.0, 1)


## Cuts scene S off at the plane dot(p, n) = d (world metres): faces are clipped, decals behind it go.
static func _clip(S: Array, n: Vector3, d: float) -> void:
	for p in S:
		var keep: Array = []
		for fc in p.f:
			var w := _cut(fc.w, n, d)
			if w.size() < 3:
				continue
			fc.w = w
			var c := Vector3.ZERO
			for q in w:
				c += q
			fc.c = c / float(w.size())
			keep.append(fc)
		p.f = keep
		var dec: Array = []
		for e in p.dec:
			if e.has("w"):
				e.w = _cut(e.w, n, d)
				if (e.w as PackedVector3Array).size() >= 3:
					dec.append(e)
			elif e.has("b"):
				var a := (e.a as Vector3).dot(n) - d
				var b := (e.b as Vector3).dot(n) - d
				if a > 0.0 and b > 0.0:
					continue
				if a > 0.0:
					e.a = (e.b as Vector3).lerp(e.a, b / (b - a))
				elif b > 0.0:
					e.b = (e.a as Vector3).lerp(e.b, a / (a - b))
				dec.append(e)
			elif (e.a as Vector3).dot(n) <= d:
				dec.append(e)
		p.dec = dec


static func _cut(w: PackedVector3Array, n: Vector3, d: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in w.size():
		var a := w[i]
		var b := w[(i + 1) % w.size()]
		var da := a.dot(n) - d
		var db := b.dot(n) - d
		if da <= 0.0:
			out.append(a)
		if (da < 0.0) != (db < 0.0) and da != 0.0 and db != 0.0:
			out.append(a.lerp(b, da / (da - db)))
	return out


## The file of soldiers in loop picture i: from the point where the map hides them (FILE_F0) over the ground and up the ramp into the
## bay; out = coming down. up = height of the model's zero above the ground, real metres.
static func _file(S: Array, o: Vector2, r: int, yaw: float, i: int, out: bool, hk: float, up: float) -> void:
	var sc := float(RB._libs[ID].u.scale)
	var hz := up + DECK * sc
	var x_h := HINGE * sc
	var x_f := x_h - RAMP_L * sc * cos(asin(clampf(hz / (RAMP_L * sc), 0.0, 1.0)))
	var j := 0
	while true:
		var d := (float(j) + float(i) / 4.0) * FILE_SP
		var f := FILE_F1 - d if out else FILE_F0 + d
		if f < FILE_F0 or f > FILE_F1:
			break
		var z := hz * clampf((f - x_f) / (x_h - x_f), 0.0, 1.0)
		var w := Vector3(f * cos(yaw), f * sin(yaw), z) * hk
		M.sprite(S, w, _soldier.bind(posmod(r + 4, 8) if out else r, String(WALK[i % 4]), M.scr_w(o, w).floor(), int(hk)), 1.0)
		j += 1


## The rifleman as the map shows him (his normal sheet; at hk 2 every pixel doubled).
static func _soldier(cv, row: int, frame: String, at: Vector2, hk: int) -> void:
	if not _man.has("rifle"):
		var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/manifest.json")).infantry.rifleman
		_man["rifle"] = {"m": m, "img": Image.load_from_file("res://assets/generated/" + String(m.file)), "mask": Image.load_from_file("res://assets/generated/" + String(m.mask))}
	var m2: Dictionary = _man.rifle.m
	var x0 := int(m2.fw) * (m2.frames as Array).find(frame)
	var y0 := int(m2.fh) * row
	for y in int(m2.fh):
		for x in int(m2.fw):
			var c: Color = (_man.rifle.img as Image).get_pixel(x0 + x, y0 + y)
			if c.a <= 0.0:
				continue
			cv.team = (_man.rifle.mask as Image).get_pixel(x0 + x, y0 + y).a > 0.0
			for q in hk * hk:
				cv.px(int(at.x) + (x - int(m2.pivot[0])) * hk + q % hk, int(at.y) + (y - int(m2.pivot[1])) * hk + q / hk, c)
	cv.team = false


# ---------------------------------------------------------------- sheets
func _preview(a: Dictionary) -> void:
	var fr: Array = SHEETS["_bay" + String(a.get("sheet", ""))]
	var cols: Array = Array(String(a.frames).split(",")).map(func(x): return int(x)) if a.has("frames") else range(fr.size())
	var rows: Array = Array(String(a.rows).split(",")).map(func(x): return int(x)) if a.has("rows") else range(8)
	var hk := float(a.get("k", "2"))
	var w := int(420 * hk) / 2 * 2
	var h := int(250 * hk) / 2 * 2
	var out := Image.create(w * cols.size(), h * rows.size(), false, Image.FORMAT_RGBA8)
	out.fill(Color8(96, 104, 88))
	for i in cols.size():
		for j in rows.size():
			var t0 := Time.get_ticks_msec()
			var cv = cell(String(fr[cols[i]]), int(rows[j]), hk, w, h, Vector2(w / 2, h * 0.55).floor())
			var im: Image = cv.img
			for y in h:       # the team marks in blue, as on the map
				for x in w:
					if cv.mask.get_pixel(x, y).a > 0.0:
						im.set_pixel(x, y, im.get_pixel(x, y) * Color(0.35, 0.6, 1.5))
			out.blend_rect(im, Rect2i(0, 0, w, h), Vector2i(i * w, j * h))
			print("BAY %s row %d %d ms" % [fr[cols[i]], rows[j], Time.get_ticks_msec() - t0])
	out.save_png(String(a.preview))


func _build() -> void:
	var files: Dictionary = _man.files
	for sfx in SHEETS:
		var fr: Array = SHEETS[sfx]
		var id: String = ID + sfx
		var wide := Vector2i(520, 420)
		var o := Vector2(260, 220)
		var box := Rect2i()
		for f in fr:
			for r in 8:
				var ur: Rect2i = cell(String(f), r, 1.0, wide.x, wide.y, o).img.get_used_rect()
				box = ur if box.size.x == 0 else box.merge(ur)
		var p0 := (box.position - Vector2i(3, 3)) / 2 * 2
		var fw := (box.end.x + 3 - p0.x + 1) / 2 * 2
		var fh := (box.end.y + 3 - p0.y + 1) / 2 * 2
		var piv := Vector2i(o) - p0
		for k: int in [1, 2]:
			var img := Image.create(fw * k * fr.size(), fh * k * 8, false, Image.FORMAT_RGBA8)
			var msk := img.duplicate()
			for i in fr.size():
				for r in 8:
					var cv = cell(String(fr[i]), r, float(k), fw * k, fh * k, Vector2(piv * k))
					img.blit_rect(cv.img, Rect2i(0, 0, fw * k, fh * k), Vector2i(i * fw * k, r * fh * k))
					msk.blit_rect(cv.mask, Rect2i(0, 0, fw * k, fh * k), Vector2i(i * fw * k, r * fh * k))
			for q in [[img, ""], [msk, "_mask"]]:
				var rel := "units/%s%s%s.png" % [id, "" if k == 1 else "@2x", q[1]]
				(q[0] as Image).save_png(ProjectSettings.globalize_path(OUT + rel))
				files[rel] = FileAccess.get_md5(OUT + rel)
		_man.vehicles[id] = {"aux": "ramp and loading pictures of %s (entity_layer._push_bay); not a unit" % ID, "cut": true, "facings": 8, "fw": fw, "fh": fh,
			"pivot": [piv.x, piv.y], "frames": fr, "file": "units/%s.png" % id, "mask": "units/%s_mask.png" % id,
			"hd": {"k": 2, "file": "units/%s@2x.png" % id, "mask": "units/%s@2x_mask.png" % id}, "of": ID, "model": "tools/art/g14_upgrade/up14_bay.gd"}
		print("UP14_BAY %s cell=%dx%d pivot=%s" % [id, fw, fh, str(piv)])
	_man.erase("rifle")
	var f := FileAccess.open(ProjectSettings.globalize_path(OUT + "manifest.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(_man, "  ", true))
	f.close()
