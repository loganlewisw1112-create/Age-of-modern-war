extends SceneTree
## G13 sprite stage for the Anvil Dropship family (owner go, 2026-12-09). Game sprite sets drawn from the approved
## design models (tools/art/g13_anvil_dropship_model.gd) with the same pipeline calls as tools/art/g12_roster.gd:
##   units      8 facings, team mask, @2x sheet (HD12), wreck, 32x32 icon; G7Anim adds the G6.1 set (damaged, bank /
##              track phases, muzzle and smoke points); the Anvil also gets its ground-shadow sheets
##   buildings  4 rotations x built / damaged / build_0..2 with team masks and an icon
##   composite  the one-piece 16 x 11 Anvil Drop Facility with both Anvils landed, plus empty-pad variants
## Writes res://assets/art/g13_anvil/ (a new art group: manifest.json + units/ wrecks/ icons/ buildings/). Nothing
## else under assets/ is touched. Deterministic.
##   godot --headless --path . -s tools/art/g13_anvil_sprites.gd [-- --only=<id,...>] [--out=<res dir>]
const P = preload("res://tools/art/pix.gd")
const P2 = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const G7Anim = preload("res://tools/art/g7_anim.gd")
const GEN = preload("res://tools/gen_art.gd")
const K = preload("res://tools/art/g5_bld_lib.gd")
const H = preload("res://tools/art/g6_lib.gd")
const R = preload("res://tools/art/g12_roster.gd")
const A = preload("res://tools/art/g13_anvil_dropship_model.gd")

var OUT := "res://assets/art/g13_anvil/"

## Anvil base frames (drawn from the model, then G7Anim adds bank_l / bank_r / damaged): the standard aircraft set,
## the ground frames, then the Anvil's own states. Owner 2026-12-09: every state and phase in the game sheet.
const ANVIL_FRAMES := ["idle", "move", "fire", "idle_b", "move_b", "landed", "parked", "carry_tank", "carry_mech", "smoke",
	"recovery", "dmg1", "critical", "lights"]
## Appended after the HD pass (names carry "12", the ANIM12 convention): the standard cycles plus the Anvil's sequences.
##   idle12 / move12 / fire12 / reload12  as every G12 unit (fire12 = the turrets' burst, FIRE12 "mg" key frames)
##   gear12   lift-off: gear folding and doors closing (play 0..3 after "landed", end on "idle"; landing plays it back)
##   bay12    roof missile bay: rising, up, firing (retract plays the rising frames back)
##   drop12   low-hover release of a standard vehicle: doors open, clamps opening, dust
##   dropm12  the same for a mech (heavy grip)
const ANVIL_SETS := ["idle12", "move12", "fire12", "reload12", "gear12", "bay12", "drop12", "dropm12"]
const ZS_AIR := 5.7   # spine height of every flying frame: the runtime adds the altitude


## Pose of every Anvil frame, base and appended: [model pose, drawing options].
static func _anvil_poses(ship: int) -> Dictionary:
	var base := {"cargo": "", "ship": ship, "fx_short": 1.0, "zs": ZS_AIR}   # effects kept short: the 256 px frame limit
	var PS := {}
	var put := func(nm: String, a: Dictionary, opt := {}):
		var aa := base.duplicate()
		aa.merge(a, true)
		PS[nm] = [aa, opt]
	put.call("idle", {})
	put.call("move", {"move": 1.0})
	put.call("fire", {"fire": 1.0})
	put.call("idle_b", {}, {"lift": 0.06})
	put.call("move_b", {"move": 1.0}, {"lift": 0.06})
	put.call("landed", {"zs": 3.2, "legs": 1.0})
	put.call("parked", {"zs": 3.2, "legs": 1.0, "doors": 1.0})
	put.call("carry_tank", {"cargo": "tank", "hide_cargo": 1.0})
	put.call("carry_mech", {"cargo": "mech", "hide_cargo": 1.0})
	put.call("smoke", {"smoke": 1.0})
	put.call("recovery", {"cargo": "wreck", "hide_cargo": 1.0, "chains": 1.0})
	put.call("dmg1", {"dmg": 1.0})
	put.call("critical", {"dmg": 2.0, "move": 0.4}, {"roll": 0.07})
	put.call("lights", {"lights": 1.0})
	for i in [1, 2]:   # idle12: plume flicker and a slow bob
		var w := TAU * float(i) / 3.0
		put.call("idle12_%d" % i, {"plume": 1.0 + 0.15 * sin(w)}, {"lift": 0.03 * sin(w)})
	for i in 4:   # move12: thrusters tilted, plumes flicker, the hull rolls a little
		var t := float(i) / 4.0
		put.call("move12_%d" % i, {"move": 1.0, "plume": 1.0 + 0.12 * sin(TAU * t * 2.0)}, {"roll": 0.02 * sin(TAU * t), "lift": 0.03 * cos(TAU * t)})
	var fk: Array = R.FIRE12["mg"]
	for i in fk.size():   # fire12: nose and rear turrets, burst of two with recoil and kick
		var e: Array = fk[i]
		put.call("fire12_%d" % i, {"gun_rec": e[0], "gun_flash": e[1]}, {"pitch": 0.006 * float(e[2])})   # kick as the QRF VTOL (rig 0.01)
	for i in 2:   # reload12: the hull settles as the feed cycles
		var ld := (float(i) + 0.75) / 2.5
		put.call("reload12_%d" % i, {}, {"lift": 0.05 * sin(TAU * ld), "roll": 0.02 * sin(TAU * ld)})
	var gs := [[0.8, 3.6], [0.55, 4.2], [0.3, 4.8], [0.1, 5.4]]
	for i in gs.size():   # gear12: lift-off, legs folding forward, doors closing
		put.call("gear12_%d" % i, {"gear": gs[i][0], "zs": gs[i][1], "legs": 0.0})
	var bs := [[0.35, 0.0], [0.7, 0.0], [1.0, 0.0], [1.0, 1.0]]
	for i in bs.size():   # bay12: rising, up, firing
		put.call("bay12_%d" % i, {"aa": bs[i][0], "aa_fire": bs[i][1]})
	var rs := [[0.0, 0.0], [0.45, 0.0], [0.85, 0.0], [1.0, 1.0]]
	for i in rs.size():   # drop12 / dropm12: low hover, doors open, clamps opening, dust when it lands
		put.call("drop12_%d" % i, {"cargo": "tank", "hide_cargo": 1.0, "zs": 4.3, "doors": 1.0, "rel": rs[i][0], "dust": rs[i][1]})
		put.call("dropm12_%d" % i, {"cargo": "mech", "hide_cargo": 1.0, "zs": 1.5 + float(A.LOAD.mech.hang), "doors": 1.0, "rel": rs[i][0], "dust": rs[i][1]})
	return PS


static func _set_names(PS: Dictionary, s: String) -> Array:
	var out: Array = ["idle"] if s == "idle12" else []
	for k in PS:
		if String(k).begins_with(s + "_"):
			out.append(String(k))
	return out


const ROBOT_FRAMES := ["idle", "move", "fire", "track_1", "track_2"]   # fire = working pose (hose arm up / welding)
const UNITS := ["a_anvil_dropship", "a_anvil_dropship_2", "a_anvil_fuel_robot", "a_anvil_repair_mite"]
const BUILDINGS := [["a_anvil_launch_pad", 8], ["a_anvil_fuel_station", 5], ["a_anvil_vehicle_apron", 7]]


func _init() -> void:
	var only := PackedStringArray()
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("--only="):
			only = String(x).substr(7).split(",")
		elif String(x).begins_with("--out="):
			OUT = String(x).substr(6)
	var out := {"images": {}, "manifest": {"version": 2, "tile": [64, 32], "group": "g13_anvil",
		"_note": "G13: Anvil Dropship family sprite sets. Generated by tools/art/g13_anvil_sprites.gd from the approved design models.",
		"g7_detail_level": C.DL.duplicate(true)}}
	for id in UNITS:
		if only.is_empty() or only.has(id):
			if String(id).begins_with("a_anvil_dropship"):
				_anvil(out, id, 2 if String(id).ends_with("_2") else 1)
			else:
				_robot(out, id)
	for e in BUILDINGS:
		if only.is_empty() or only.has(String(e[0])):
			_building(out, String(e[0]), int(e[1]))
	if only.is_empty() or only.has("a_anvil_drop_facility"):   # one-piece facility (owner approved 2026-12-09)
		_composite(out)
	G7Anim.apply(out)
	G7Anim.remeasure(out)
	for id in R.HD_IDS:
		R._hd(out, String(id))
	for q in A12Q:
		_anvil12(out, q)
	A12Q.clear()
	G7Anim.remeasure(out)   # byte counts again, now with the appended frames
	var dir := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(dir)
	var old_man = null
	if not only.is_empty() and FileAccess.file_exists(dir.path_join("manifest.json")):
		old_man = str_to_var(FileAccess.get_file_as_string(dir.path_join("manifest.json")))
	var files := int(GEN.save(out, OUT))
	if old_man is Dictionary:   # partial run: merge into the group manifest
		var man: Dictionary = (old_man as Dictionary).duplicate(true)
		var new_man = str_to_var(FileAccess.get_file_as_string(dir.path_join("manifest.json")))
		for k in (new_man as Dictionary):
			if man.get(k) is Dictionary and new_man[k] is Dictionary and k != "g7_detail_level":
				(man[k] as Dictionary).merge(new_man[k] as Dictionary, true)
			else:
				man[k] = new_man[k]
		var mf := FileAccess.open(dir.path_join("manifest.json"), FileAccess.WRITE)
		mf.store_string(JSON.stringify(man, "  ", true))
		mf.close()
	print("G13_ANVIL group=g13_anvil files=%d" % files)
	R.HDQ.clear()   # drop the queued draw closures before the engine tears down
	R.HD_IDS.clear()
	quit(0)


static var A12Q: Array = []   # Anvils waiting for their appended frames (after the HD pass)


static func _anvil(out: Dictionary, id: String, ship: int) -> void:
	var PS := _anvil_poses(ship)
	var frames: Array = ANVIL_FRAMES.duplicate()
	var draw := func(cv, k, f, o):
		var e: Array = PS[String(f)]
		var opt: Dictionary = (e[1] as Dictionary).duplicate()
		opt["seed"] = 520 + ship
		opt["shadow"] = false
		R._model(cv, R._hfn(id, func(S, T): A.anvil(S, T, e[0])), k, o, opt)
	var wreck := func(cv, k, o):
		R._model(cv, func(S, T): A.anvil(S, T, {"cargo": "", "zs": 0.6, "legs": 0.0, "dmg": 2.0, "ship": ship, "fx_short": 1.0}), k, o, {"roll": 0.18, "pitch": 0.08, "seed": 79})
		R._burn(cv, 960 + k)
	var fit := R._fit(PS.keys(), draw)   # the cell holds every frame, base and appended
	var fw := int(fit[0])
	var fh := int(fit[1])
	var pv: Vector2i = fit[2]
	C.unit_sheet(out, id, "vehicles", "air", fw, fh, pv, frames, draw,
		{"art": "G13 ANVIL", "scale": "4 m/tile, 9.8 px/m (fact art.scale)", "key_frames": frames.duplicate()}, wreck)
	var sp: Dictionary = out.manifest.vehicles[id]
	sp["air"] = true
	sp["altitude"] = 20
	sp["bob"] = 2
	sp["aircraft"] = "heli"
	sp["alt_scale"] = {}
	sp["anim"] = {"air": ["idle", "idle_b"], "move": ["move", "move_b"]}
	sp["anim_fps"] = 10
	sp["ground_frames"] = ["landed", "parked"]
	sp["anvil13"] = {"ship": ship,
		"carry": {"tank": "carry_tank", "mech": "carry_mech", "offset_m": {"tank": -2.5, "mech": -5.95}},
		"drop": {"tank": "drop12", "mech": "dropm12"}, "gear": "gear12", "bay": "bay12",
		"smoke": "smoke", "recovery": "recovery", "damage": {"light": "dmg1", "critical": "critical"}, "night": "lights",
		"note": "Carried vehicles, the fast-roping squad, flares, the smoke screen cloud and long missile trails are drawn by the game (own units / runtime effects). gear12: play after landed for lift-off, back for landing. bay12: rise 0..2, fire 3, retract 1..0. Reload and gear timing are code rules."}
	var sh8 := Image.create(fw, fh * 8, false, Image.FORMAT_RGBA8)
	var first: Image = null
	for k in 8:
		var cv = P2.Canvas.new(fw, fh)
		R._shadow_only(cv, func(S, T): A.anvil(S, T, {"cargo": "", "zs": 0.0, "ship": ship}), k, Vector2(pv))
		sh8.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i(0, k * fh))
		if k == 0:
			first = cv.img
	out.images["units/%s_shadow8.png" % id] = sh8
	sp["shadow_sheet"] = {"file": "units/%s_shadow8.png" % id, "fw": fw, "fh": fh, "pivot": [pv.x, pv.y], "facings": 8}
	var u := first.get_used_rect()
	if u.size.x > 0:
		out.images["units/%s_shadow.png" % id] = first.get_region(u)
		sp["shadow"] = {"file": "units/%s_shadow.png" % id, "fw": u.size.x, "fh": u.size.y, "pivot": [pv.x - u.position.x, pv.y - u.position.y]}
	print("G13_ANVIL %s cell=%dx%d frames=%d" % [id, fw, fh, frames.size()])
	R._hd_q(id, {"draw": draw, "base": frames.duplicate()})
	A12Q.append({"id": id, "draw": draw, "poses": PS})


## After the HD pass: append the ANIM12 cycles and the Anvil sequences to the normal and the @2x sheet (same draw, the
## @2x one at HDK 2 with the HD selection outline), and write their anim61 keys.
static func _anvil12(out: Dictionary, q: Dictionary) -> void:
	var id := String(q.id)
	var sp: Dictionary = out.manifest.vehicles[id]
	var PS: Dictionary = q.poses
	var draw: Callable = q.draw
	var a61: Dictionary = sp.anim61
	var add: Array = []
	for st in ANVIL_SETS:
		var names := _set_names(PS, st)
		a61[st] = names
		for nm in names:
			if nm != "idle":
				add.append(nm)
	a61["kick12"] = 0.02
	a61["motion12"] = {"kinds": ["hover"]}
	var frames: Array = sp.frames
	for pass_k: int in [1, 2]:
		var K: int = pass_k
		var fw := int(sp.fw) * K
		var fh := int(sp.fh) * K
		var o := Vector2(float(sp.pivot[0]) * K, float(sp.pivot[1]) * K)
		var fk := String(sp.file) if K == 1 else String(sp.hd.file)
		var mk := String(sp.mask) if K == 1 else String(sp.hd.mask)
		var src: Image = out.images[fk]
		var msrc: Image = out.images[mk]
		var n0 := frames.size()
		var img := Image.create(fw * (n0 + add.size()), fh * 8, false, Image.FORMAT_RGBA8)
		var msk := Image.create(img.get_width(), fh * 8, false, Image.FORMAT_RGBA8)
		img.blit_rect(src, Rect2i(0, 0, fw * n0, fh * 8), Vector2i.ZERO)
		msk.blit_rect(msrc, Rect2i(0, 0, fw * n0, fh * 8), Vector2i.ZERO)
		R.HDK = float(K)
		for k in 8:
			for j in add.size():
				var cv = P2.Canvas.new(fw, fh)
				draw.call(cv, k, add[j], o)
				if K == 1:
					C.selout(cv)
				else:
					R._hd_selout(cv)
				img.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i((n0 + j) * fw, k * fh))
				msk.blit_rect(cv.mask, Rect2i(0, 0, fw, fh), Vector2i((n0 + j) * fw, k * fh))
		R.HDK = 1.0
		out.images[fk] = img
		out.images[mk] = msk
	for nm in add:
		frames.append(nm)
	print("G13_ANVIL %s anim12 +%d frames -> %d" % [id, add.size(), frames.size()])


static func _robot(out: Dictionary, id: String) -> void:
	var frames: Array = ROBOT_FRAMES.duplicate()
	var mite := id == "a_anvil_repair_mite"
	var build := func(S, T, f: String):
		var a := {}
		if f == "fire":
			a = {"work": Vector3(0.8, 0.0, 1.4)} if mite else {"hose": Vector3(-0.4, 3.0, 3.6)}
		elif not mite:
			a = {"charging": 1.0} if f == "idle" else {}
		if mite:
			A.repair_mite(S, T, a)
		else:
			A.fuel_robot(S, T, a)
	var draw := func(cv, k, f, o):
		var opt := {"seed": 330 + absi(id.hash()) % 97}
		match String(f):
			"move": opt["lift"] = 0.02
			"track_1": opt["pitch"] = 0.012
			"track_2": opt["lift"] = 0.03
		R._model(cv, R._hfn(id, func(S, T): build.call(S, T, String(f))), k, o, opt)
	var wreck := func(cv, k, o):
		R._model(cv, func(S, T): build.call(S, T, "idle"), k, o, {"roll": 0.1, "pitch": 0.05, "lift": -0.04, "seed": 77})
		R._burn(cv, 900 + k)
	var fit := R._fit(frames, draw)
	C.unit_sheet(out, id, "vehicles", "vehicle", int(fit[0]), int(fit[1]), fit[2], frames, draw,
		{"art": "G13 ANVIL", "scale": "4 m/tile, 9.8 px/m (fact art.scale)", "key_frames": frames.duplicate()}, wreck)
	print("G13_ANVIL %s cell=%dx%d frames=%d" % [id, int(fit[0]), int(fit[1]), frames.size()])
	R._hd_q(id, {"draw": draw, "base": frames.duplicate()})


static func _bmodel(id: String) -> Callable:
	match id:
		"a_anvil_launch_pad": return func(S, T): A.launch_pad_module(S, T)
		"a_anvil_fuel_station": return func(S, T): A.fuel_station_module(S, T)
	return func(S, T): A.apron_module(S, T)


static func _bdraw(cv, o: Vector2, f: int, id: String) -> void:
	var S: Array = []
	var T := M.pose(o, float(f) * PI / 2.0)
	_bmodel(id).call(S, T)
	M.shadow(cv, S, o)
	M.render_z(cv, S, o, 700 + absi(id.hash()) % 89 + f)


## Same layout and states as g12_roster._building: 4 rotations x built / damaged / build_0..2, masks, icon.
static func _building(out: Dictionary, id: String, size: int) -> void:
	var o := Vector2(900, 900)
	var top := 0
	var spill := 0
	var half := size * 32 + 6
	for f in 4:
		var cv = P.Canvas.new(1800, 1400)
		_bdraw(cv, o, f, id)
		var u: Rect2i = (cv.img as Image).get_used_rect()
		top = maxi(top, int(o.y) - size * 16 - u.position.y)
		spill = maxi(spill, maxi(int(o.x) - half - u.position.x, u.end.x - (int(o.x) + half)))
		spill = maxi(spill, u.end.y - (int(o.y) + size * 16 + 6))
	top += 3
	var pad := maxi(0, spill) + 2
	var w := size * 64 + 12 + pad * 2
	var po := Vector2(w / 2, top + size * 16)
	var h := int(po.y) + size * 16 + 6 + pad
	var man: Dictionary = out.manifest.get("buildings", {})
	var entry := {"size": size, "pivot": [int(po.x), int(po.y)], "fw": w, "fh": h, "states": {}, "g6": {"variants": "rot", "faction": "a"}}
	var seed := 7100 + absi(id.hash()) % 7919
	var bytes := 0
	for f in 4:
		var cv = P.Canvas.new(w, h)
		_bdraw(cv, po, f, id)
		var base = H.copy(cv)
		C.selout(cv)
		bytes += C._bput(out, entry, id, "rot_%d" % f, cv)
		var dm = H.copy(base)
		K.damage(dm, po, size, seed + f * 13)
		C.selout(dm)
		bytes += C._bput(out, entry, id, "rot_%d_damaged" % f, dm)
		for st in 3:
			bytes += C._bput(out, entry, id, "rot_%d_build_%d" % [f, st], H.stage(base, po, f, size, "a", st, seed + f))
	for nm in ["built:rot_0", "damaged:rot_0_damaged", "build_0:rot_0_build_0", "build_1:rot_0_build_1", "build_2:rot_0_build_2"]:
		var pr: PackedStringArray = nm.split(":")
		entry.states[pr[0]] = (entry.states[pr[1]] as Dictionary).duplicate()
	entry["g7"] = {"detail_level": C.VERSION, "class": "building", "bytes": bytes, "budget": int(C.BUDGET.get("building", 1 << 30)), "art": "G13 ANVIL"}
	man[id] = entry
	out.manifest["buildings"] = man
	var sheet: Image = out.images["buildings/%s_rot_0.png" % id]
	var ic := Image.create(sheet.get_width(), sheet.get_height() * 2, false, Image.FORMAT_RGBA8)
	ic.blit_rect(sheet, Rect2i(Vector2i.ZERO, sheet.get_size()), Vector2i(0, sheet.get_height()))
	C.icon(out, id, ic, sheet.get_width(), sheet.get_height(), 1)
	print("G13_ANVIL %s size=%d cell=%dx%d" % [id, size, w, h])



## One-piece Anvil Drop Facility, 16 x 11 tiles (owner approved 2026-12-09): both launch pads with their maintenance
## bays and parked Service Gantries, blast wall, taxi lane, apron and joined twin fuel station. The player buys the
## facility and it comes with both Anvil Dropships landed on their pads (Anvil 1 on pad 1, Anvil 2 on pad 2). Pad
## variants so a pad shows empty while its ship is away:
##   (none)  both ships home      away1  Anvil 1 away      away2  Anvil 2 away      empty  both away
## 4 rotations (rot_1 / rot_3 lie 11 x 16) x 4 pad variants x built / damaged, team masks, icon; written to
## manifest.composites (the game's building loader expects square footprints). Fuel robots and Repair Mites are units.
const FAC_W := 16
const FAC_H := 11
const PAD_VARIANTS := [["", ["parked", "parked"]], ["_away1", ["", "parked"]], ["_away2", ["parked", ""]], ["_empty", ["", ""]]]


static func _fdraw(cv, o: Vector2, f: int, ships: Array) -> void:
	var S: Array = []
	var T := M.pose(o, float(f) * PI / 2.0)
	A.complex(S, M.sub(T, Vector3(0.0, 2.5, 0.0)), {"units": false, "ships": ships})   # plot r -24.85..19.85, centred
	M.shadow(cv, S, o)
	M.render_z(cv, S, o, 760 + f)


static func _composite(out: Dictionary) -> void:
	var id := "a_anvil_drop_facility"
	var o := Vector2(1100, 900)
	var u := Rect2i()
	for f in 4:
		var cv = P.Canvas.new(2200, 1500)
		_fdraw(cv, o, f, ["parked", "parked"])
		var r: Rect2i = (cv.img as Image).get_used_rect()
		u = r if u.size.x == 0 else u.merge(r)
	u = u.grow(4)
	var w := u.size.x + (u.size.x & 1)
	var h := u.size.y + (u.size.y & 1)
	var po := Vector2(int(o.x) - u.position.x, int(o.y) - u.position.y)
	var entry := {"footprint": [FAC_W, FAC_H], "pivot": [int(po.x), int(po.y)], "fw": w, "fh": h, "states": {},
		"g6": {"variants": "rot", "faction": "a"},
		"pad_variants": {"both_home": "", "anvil1_away": "_away1", "anvil2_away": "_away2", "both_away": "_empty"},
		"comes_with": [{"unit": "a_anvil_dropship", "pad": 1}, {"unit": "a_anvil_dropship_2", "pad": 2}],
		"note": "One-piece facility, owner approved 2026-12-09. rot_0 / rot_2 footprint 16 x 11 tiles, rot_1 / rot_3 11 x 16. Building it delivers both Anvils landed on their pads; show the pad variant that matches which ships are home. State name: rot_<r><variant>[_damaged]."}
	var bytes := 0
	for f in 4:
		for pv: Array in PAD_VARIANTS:
			var cv = P.Canvas.new(w, h)
			_fdraw(cv, po, f, pv[1])
			var base = H.copy(cv)
			C.selout(cv)
			bytes += C._bput(out, entry, id, "rot_%d%s" % [f, pv[0]], cv)
			var dm = H.copy(base)
			K.damage(dm, po, FAC_H, 7300 + f * 13)
			C.selout(dm)
			bytes += C._bput(out, entry, id, "rot_%d%s_damaged" % [f, pv[0]], dm)
	entry.states["built"] = (entry.states["rot_0"] as Dictionary).duplicate()
	entry.states["damaged"] = (entry.states["rot_0_damaged"] as Dictionary).duplicate()
	entry["g7"] = {"detail_level": C.VERSION, "class": "building", "bytes": bytes, "art": "G13 ANVIL"}
	var man: Dictionary = out.manifest.get("composites", {})
	man[id] = entry
	out.manifest["composites"] = man
	var sheet: Image = out.images["buildings/%s_rot_0.png" % id]
	var ic := Image.create(sheet.get_width(), sheet.get_height() * 2, false, Image.FORMAT_RGBA8)
	ic.blit_rect(sheet, Rect2i(Vector2i.ZERO, sheet.get_size()), Vector2i(0, sheet.get_height()))
	C.icon(out, id, ic, sheet.get_width(), sheet.get_height(), 1)
	print("G13_ANVIL %s footprint=%dx%d cell=%dx%d variants=%d" % [id, FAC_W, FAC_H, w, h, PAD_VARIANTS.size()])
