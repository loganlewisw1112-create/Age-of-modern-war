extends RefCounted
## G13 slice 7: what the upgraded units need beside their main sheet (called by up14_run.gd): the working states of upg_work14.gd put into
## the plan, the hull without its turret or roof gun ("bare_" columns), and that part alone as a sheet of its own, drawn on its ring.
##   main entry  anim61.turret13 = {sheet, bare {column: bare column}, ring {bare column: [8 rows of [x, y] px from the pivot]}}
##   part entry  <id>_tur  frames turret, fire12_i, reload12_i; 8 rows; pivot = the ring; tips = muzzle px from the pivot, 8 rows
## Ring points are whole pixels of the 2x picture, so hull and turret meet in both sizes.
const W14 = preload("upg_work14.gd")
const MESH = preload("res://tools/art/g7_cn_mesh.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const TANKS := ["mbt", "ifv"]
const SHOTS := ["fire", "recoil"]
const PAD := 3
static var _fr := {}


static func _plan(RB, id: String, b: Dictionary) -> Array:
	var ctx: Dictionary = RB._ctx(id, b, RB._libs[id])
	var nb: Array = RB.budget(int(ctx.fw))
	if not bool(ctx.fly):
		nb[1] = maxi(6, int(nb[1]))
	var mo: Array = RB.motion(ctx, int(nb[1]))
	if String(ctx.kind) == "track":
		ctx["rock"] = RB.rock_amp(ctx)
	return [ctx, RB.plan(ctx, nb, float(mo[0]), true), float(mo[0])]


static func prepare(RB, id: String, b: Dictionary) -> void:
	var sp: Dictionary = b.sp if b.has("sp") else b.entry
	var lb: Dictionary = RB._libs[id]
	if not _fr.has(id):
		_fr[id] = [(sp.frames as Array).duplicate(), (lb.u as Dictionary).duplicate(true)]
	var u: Dictionary = (_fr[id][1] as Dictionary).duplicate(true)
	var fr: Dictionary = u.get("frames", {})
	fr.merge(W14.frames(id), true)
	u["frames"] = fr
	var mz = W14.muzzle(id)
	if mz is Vector3:
		u["muzzle"] = mz
	lb["u"] = u
	var names: Array = (_fr[id][0] as Array).duplicate()
	for nm in W14.NEW:
		if fr.has(nm):
			names.append(nm)
	if W14.RING.has(id):
		var pl := _plan(RB, id, {"sp": sp})
		var ps := {}
		for nm in names:
			if not SHOTS.has(String(nm)) and not fr.has(nm) and not String(nm).begins_with("hull"):
				ps[nm] = RB.old_pose(pl[0], String(nm), pl[2])
		for k in ["idle12", "move12", "turn_l12", "turn_r12"]:
			for e in (pl[1] as Dictionary).get(k, []):
				ps[e[0]] = e[1]
		for nm in ps:
			var p: Dictionary = (ps[nm] as Dictionary).duplicate()
			p["bare"] = 1.0
			fr["bare_" + String(nm)] = p
			names.append("bare_" + String(nm))
		if TANKS.has(id):
			for e in [["hull", "idle"], ["hull_move", "move"]]:
				fr[e[0]] = (fr["bare_" + String(e[1])] as Dictionary).duplicate()
				if not names.has(e[0]):
					names.append(e[0])
	sp["frames"] = names


static func finish(RB, id: String, b: Dictionary, res: Dictionary, man: Dictionary) -> void:
	_icon(RB, id, b, res)
	if not W14.RING.has(id):
		return
	var sp: Dictionary = b.sp if b.has("sp") else b.entry
	var pl := _plan(RB, id, {"sp": sp})
	var ctx: Dictionary = pl[0]
	ctx.off = RB._fit(ctx, RB.base(id), RB.old_pose(ctx, "idle", pl[2])).off
	var e: Dictionary = res.entry
	var ring := {}
	var bare := {}
	var fr: Dictionary = ctx.u.frames
	for nm in e.frames:
		var s := String(nm)
		if not (fr.get(s, {}) as Dictionary).has("bare"):
			continue
		if s.begins_with("bare_"):
			bare[s.substr(5)] = s
		var rows: Array = []
		for r in 8:
			var sc: Array = RB._scene(ctx, r, fr[s], 1.0, ctx.off)
			var q: Vector2 = RB._pt(sc[1], float(sc[2]), ctx.off, W14.RING[id])
			rows.append([snappedf(q.x, 0.5), snappedf(q.y, 0.5)])
		ring[s] = rows
	for s in ["fire", "recoil"]:
		bare[s] = "bare_idle"
	for k in ["fire12", "reload12"]:
		for x in e.anim61.get(k, []):
			bare[x] = "bare_idle"
	e.anim61["turret13"] = {"sheet": id + "_tur", "bare": bare, "ring": ring}
	if W14.APC.has(id):
		_apc(RB, id, ctx, res, man, e, ring["bare_idle"])
		return
	# the part alone
	var c2: Dictionary = ctx.duplicate()
	c2["u"] = (ctx.u as Dictionary).duplicate()
	c2.u["muzzle"] = (ctx.u.muzzle as Vector3) - (W14.RING[id] as Vector3)
	c2.off = Vector2.ZERO
	var fs: Array = [["turret", {}]]
	for k in ["fire12", "reload12"]:
		for x in pl[1][k]:
			var p: Dictionary = (x[1] as Dictionary).duplicate()
			for q in ["pitch", "lift", "roll", "sway", "elev"]:
				p.erase(q)
			fs.append([x[0], p])
	for x in fs:
		x[1]["only"] = 1.0
		x[1]["no_shadow"] = true
	var cell := sheet(RB, c2, id + "_tur", fs, res)
	var tips: Array = []
	for r in 8:
		var sc: Array = RB._scene(c2, r, {"only": 1.0}, 1.0, Vector2.ZERO)
		var q: Vector2 = RB._pt(sc[1], float(sc[2]), Vector2.ZERO, c2.u.muzzle)
		tips.append([snappedf(q.x, 0.5), snappedf(q.y, 0.5)])
	cell["tips"] = tips
	man[id + "_tur"] = cell
	if TANKS.has(id):      # the older three-picture turret sheet (1x), for the tools and as the fallback of the view
		var f3: Array = [["turret", fs[0][1]], ["turret_fire", fs[2][1]], ["turret_recoil", fs[mini(3, fs.size() - 1)][1]]]
		var c3 := sheet(RB, c2, id + "_turret", f3, res, false)
		c3.erase("hd")
		c3.erase("aux")
		c3["hull"] = {"idle": "hull", "move": "hull_move"}
		c3["offset"] = [0, 0]
		_on_main_cell(c3, e, res)
		e.anim61["turret"] = c3


## The three-picture turret sheet has the cell and the pivot of the unit's own sheet, as the other separate turrets have.
static func _on_main_cell(c: Dictionary, e: Dictionary, res: Dictionary) -> void:
	var cs := Vector2i(int(c.fw), int(c.fh))
	var to := Vector2i(int(e.fw), int(e.fh))
	var at := Vector2i(int(e.pivot[0]) - int(c.pivot[0]), int(e.pivot[1]) - int(c.pivot[1]))
	if at.x < 0 or at.y < 0 or at.x + cs.x > to.x or at.y + cs.y > to.y:
		push_error("up14_parts: a turret picture is larger than its unit's cell")
		return
	for f in [c.file, c.mask]:
		var img: Image = res.images[f]
		var out := Image.create(to.x * (c.frames as Array).size(), to.y * 8, false, Image.FORMAT_RGBA8)
		for r in 8:
			for j in (c.frames as Array).size():
				out.blit_rect(img, Rect2i(Vector2i(j, r) * cs, cs), Vector2i(j, r) * to + at)
		res.images[f] = out
	c["fw"] = to.x
	c["fh"] = to.y
	c["pivot"] = [int(e.pivot[0]), int(e.pivot[1])]


## A picture for the command icon drawn at the icon's own size: of units too small to be enlarged, and of those with an icon pose.
static func _icon(RB, id: String, b: Dictionary, res: Dictionary) -> void:
	var e: Dictionary = res.entry
	var img: Image = res.images["units/%s.png" % id]
	var pose: Dictionary = W14.icon_pose(id)
	var ur := img.get_region(Rect2i(0, int(e.fh), int(e.fw), int(e.fh))).get_used_rect()
	if pose.is_empty() and maxi(ur.size.x, ur.size.y) >= 24:
		return
	var ctx: Dictionary = RB._ctx(id, {"sp": b.sp if b.has("sp") else b.entry}, RB._libs[id])
	var hk := 27.0 / maxf(maxi(ur.size.x, ur.size.y), 1.0)
	for i in 3:      # the outline does not grow with the picture: fit it in steps
		var im: Image = RB._cell(ctx, 1, pose, hk, 240, 240, Vector2(120, 140), false).img
		ur = im.get_used_rect()
		if ur.size.x > 0 and i < 2:
			hk *= 27.5 / float(maxi(ur.size.x, ur.size.y))
		elif ur.size.x > 0:
			res.images["icons/%s_src.png" % id] = im.get_region(ur)


## The carriers: the roof gun in 16 aim steps (the sheet apc_gun7.gd reads) and the rocket launcher coming out of the roof.
static func _apc(RB, id: String, ctx: Dictionary, res: Dictionary, man: Dictionary, e: Dictionary, anchor: Array) -> void:
	var gun := id + ("_pod" if id.contains("strike") else "_rws")
	var c2: Dictionary = ctx.duplicate()
	c2["u"] = (ctx.u as Dictionary).duplicate()
	c2.u["muzzle"] = (ctx.u.muzzle as Vector3) - (W14.RING[id] as Vector3)
	c2.off = Vector2.ZERO
	var fs: Array = [["rest", {}], ["fire_0", {"flash": 1.0, "smoke": 0.1}], ["fire_1", {"flash": 0.7, "smoke": 0.25}], ["fire_t", {"smoke": 0.5}],
		["reload_0", {"reload": 1.0, "ld": 0.15}], ["reload_1", {"reload": 1.0, "ld": 0.5}], ["reload_2", {"reload": 1.0, "ld": 0.85}]]
	for i in 4:
		var p: Dictionary = (fs[i][1] as Dictionary).duplicate()
		p["yaw"] = PI / 8.0
		fs.append([String(fs[i][0]) + "_h", p])
	for x in fs:
		x[1]["only"] = 1.0
		x[1]["no_shadow"] = true
		x[1]["true_row"] = true
	var g := sheet(RB, c2, gun, fs, res)
	var tips: Array = []
	for j in 16:
		var T: Dictionary = MESH.pose(Vector2.ZERO, j * PI / 8.0)
		var q: Vector2 = RB._pt(T, float(c2.scale), Vector2.ZERO, c2.u.muzzle)
		tips.append([[snappedf(q.x, 0.01), snappedf(q.y, 0.01)]])
	g["g7"] = {"tips16": tips, "aim_steps": 16, "gun_overlay_of": id, "class": "vehicle"}
	man[gun] = g
	var gm: Dictionary = e.get("g7", {})
	gm["gun_mounts"] = [{"anchor": anchor.duplicate(true), "blind": 0.0, "blind_w": 0.0, "sheet": gun, "travel": 0.0}]
	e["g7"] = gm
	e.anim61["turret13"]["sheet"] = gun
	var rk := sheet(RB, ctx, id + "_rkt", W14.rocket_frames(), res)
	rk["g7"] = {"frame_alias": {"rk_aim": "rk_raise_1", "rk_stow_0": "rk_raise_1", "rk_stow_1": "rk_raise_0"}, "class": "vehicle"}
	man[id + "_rkt"] = rk


## Draws frames fs ([name, pose]) in 8 rows on the smallest even cell that holds them; returns the manifest entry.
static func sheet(RB, ctx: Dictionary, name: String, fs: Array, res: Dictionary, two := true) -> Dictionary:
	var w := 420
	var h := 420
	var o := Vector2(210, 230)
	var box := Rect2i(210, 230, 1, 1)
	for r in 8:
		for x in fs:
			var ur: Rect2i = RB._cell(ctx, r, _row(x[1], r), 1.0, w, h, o).img.get_used_rect()
			if ur.size.x > 0:
				box = box.merge(ur)
	box = box.grow(PAD)
	box.size += Vector2i(box.size.x % 2, box.size.y % 2)
	var piv := Vector2i(o) - box.position
	var e := {"file": "units/%s.png" % name, "mask": "units/%s_mask.png" % name, "fw": box.size.x, "fh": box.size.y, "pivot": [piv.x, piv.y],
		"facings": 8, "frames": fs.map(func(x): return x[0]), "aux": true,
		"hd": {"k": 2, "file": "units/%s@2x.png" % name, "mask": "units/%s@2x_mask.png" % name, "how": "the model rendered at twice the size (tools/art/g14_upgrade/up14_parts.gd)"}}
	for hk: float in ([1.0, 2.0] if two else [1.0]):
		var cs := Vector2i(Vector2(box.size) * hk)
		var img := Image.create(cs.x * fs.size(), cs.y * 8, false, Image.FORMAT_RGBA8)
		var msk := Image.create(cs.x * fs.size(), cs.y * 8, false, Image.FORMAT_RGBA8)
		for r in 8:
			for j in fs.size():
				var cv = RB._cell(ctx, r, _row(fs[j][1], r), hk, cs.x, cs.y, Vector2(piv) * hk)
				img.blit_rect(cv.img, Rect2i(Vector2i.ZERO, cs), Vector2i(j * cs.x, r * cs.y))
				msk.blit_rect(cv.mask, Rect2i(Vector2i.ZERO, cs), Vector2i(j * cs.x, r * cs.y))
		var stem := "units/%s%s" % [name, "" if hk == 1.0 else "@2x"]
		res.images[stem + ".png"] = img
		res.images[stem + "_mask.png"] = msk
	return e


## Roof guns stand at their true bearing; the hull rows 1 and 5 are drawn turned a little further.
static func _row(p: Dictionary, r: int) -> Dictionary:
	if not p.has("true_row"):
		return p
	var q := p.duplicate()
	q["yaw"] = float(p.get("yaw", 0.0)) + r * PI / 4.0 - V7.row_yaw(r)
	return q
