extends SceneTree
## G12 ART-03: game sprite sets for the roster entries that used to borrow another unit's art
## (assets/art/shared_roster.json). Every sprite is rendered from the owner-approved round-six design models
## (tools/art/g12_roster_models_*.gd) on the project mesh kit, to the standard of the sheet it replaces:
##   vehicles  8 facings x idle / move / fire (walkers: idle / walk_a / walk_b / fire), team mask, 8-facing burnt
##             wreck, 32x32 icon; g7_anim then adds the G6.1 set (track phases or walk cycle, recoil, damaged,
##             muzzle and smoke points) exactly as it does for every other kit-built group
##   aircraft  8 facings x idle / move / fire / idle_b / move_b (+ landed / parked for rotorcraft), no baked shadow,
##             a separate ground shadow image and 8-facing shadow sheet, wreck, icon; g7_anim adds bank and damaged
##   infantry  8 facings x the full soldier frame set (C.FRAMES_INF: idle, walk, run, fire standing / kneeling / prone,
##             reload, crawl, wounded, die, act) on the shared figure rig with each figure's own kit and gear; icon.
##             The spider-killer is a machine: a walker sheet like the mechs.
##   buildings 4 rotations x built / damaged / build_0..2 (the same damage and construction-stage passes every kit-built facility uses),
##             team mask, icon
## Writes assets/art/g12_roster/ (manifest.json + units/ wrecks/ icons/). Deterministic.
##   godot --headless --path . -s tools/art/g12_roster.gd [-- --only=vehicles,aircraft,infantry,buildings]
## Prints "G12_ROSTER <id> cell=<fw>x<fh> frames=<n>" per sheet and "G12_ROSTER group=g12_roster files=<n>".
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const G7Anim = preload("res://tools/art/g7_anim.gd")
const GEN = preload("res://tools/gen_art.gd")
const RV = preload("res://tools/art/g12_roster_models_veh.gd")
const RI = preload("res://tools/art/g12_roster_models_inf.gd")
const RB = preload("res://tools/art/g12_roster_models_bld.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")
const K = preload("res://tools/art/g5_bld_lib.gd")
const H = preload("res://tools/art/g6_lib.gd")
const G61 = preload("res://tools/art/g61_anim.gd")
const V61 = preload("res://tools/art/g61_anim_veh.gd")

const OUT := "res://assets/art/g12_roster/"
const WALKERS := ["a_cg_exo_mule", "a_cg_tracker", "a_g71_heavy_mech", "a_g71_light_mech"]
const VEH_FRAMES := ["idle", "move", "fire", "track_1", "track_2"]   # running-gear phases drawn by the model, not the image pass
const WALK_FRAMES := ["idle", "walk_a", "walk_b", "fire"]
## aircraft: [id, kind (heli / jet / drone), altitude px, bob px]
const AIR := [["a_cg_cap_knife", "jet", 20, 1], ["a_cg_decoy_flare", "drone", 12, 1], ["a_cg_medevac_hook", "heli", 20, 2],
	["a_cg_qrf_vtol", "vtol", 20, 2], ["a_cg_sensor_drone", "drone", 12, 1], ["a_cg_shade_dart", "drone", 16, 1],
	["a_cg_watch_rotor", "heli", 20, 2]]
const AIR_FRAMES := ["idle", "move", "fire", "idle_b", "move_b"]
const GROUND_FRAMES := ["landed", "parked"]
## Buildings whose approved design is drawn on a bigger plot than the definition gives them: [definition size, model scale].
## The sprite is the same design scaled to the definition's footprint; changing a footprint is a definition change.
const FOOT := {}   # G12 slice 11: the Cage Dock is a 3 x 3 building now and is drawn at true scale
## ANIM12 (G12 slice 12): [rig kind, metres travelled per move cycle, armed, hull kick on a shot (rad of pitch)].
## The move cycle is one track-link pitch, a quarter turn of the wheels or two steps, so feet and links do not slide
## (anim61.move12_tile = 4 / metres). Each frame is drawn from the model with its parts moved (see the pose keys in
## tools/art/g12_roster_models_veh.gd); docs/g12/anim12/roster.md lists what moves and what it is modelled on.
## MOTION12 (third wave): wheels turn half a turn per move cycle (D = pi * wheel radius; they carry two opposite
## bead-lock bolts, so the picture repeats every half turn), tracks move a whole number of links per cycle, walkers
## travel one stride per cycle (RV.GAIT12).
const RIG := {
	"a_cg_apc": ["tracked", 0.64, true, 0.012],
	"a_cg_seismic_crawler": ["tracked", 0.6, false, 0.0],
	"a_cg_ghost_runner": ["wheeled", 0.48 * PI, true, 0.015],
	"a_cg_net_ugv": ["wheeled", 0.36 * PI, true, 0.05],
	"a_cg_suit_cage_truck": ["wheeled", 0.5 * PI, false, 0.0],
	"a_cg_ward_coach": ["wheeled", 0.66 * PI, true, 0.01],
	"a_cg_exo_mule": ["quad_trot", 1.2, false, 0.0],
	"a_cg_tracker": ["dog", 0.45, true, 0.0],
	"a_cg_spider_killer": ["hexa", 0.8, true, 0.05],
	"a_g71_heavy_mech": ["quad_walk", 2.4, true, 0.02],
	"a_g71_light_mech": ["biped", 1.6, true, 0.03],
	"a_cg_cap_knife": ["jet", 4.0, true, 0.015],
	"a_cg_decoy_flare": ["drone", 4.0, false, 0.0],
	"a_cg_medevac_hook": ["heli", 4.0, false, 0.0],
	"a_cg_qrf_vtol": ["vtol", 4.0, true, 0.01],
	"a_cg_sensor_drone": ["drone", 4.0, false, 0.0],
	"a_cg_shade_dart": ["jet", 4.0, false, 0.0],
	"a_cg_watch_rotor": ["heli", 4.0, true, 0.02]}
## MOTION12 per unit: [kinds, weapon class for fire12 (FIRE12 key, "" unarmed), anim61.kick12 (m), extra].
## extra: gait (RV.GAIT12 key), pitch_m (track link pitch), spin [part, blades shown, hz idle, move, work, ramp_s, skip].
## kick12 sizes (how far the whole unit is knocked back by one shot): tank gun on a ~60 t walker 0.15 m; 30 mm RWS
## on a 60 t carrier 0.05; MGs on light trucks 0.03; aircraft guns 0.02-0.04.
const MOTION := {
	"a_cg_apc": [["tracked"], "auto", 0.05, {"pitch_m": 0.16}],
	"a_cg_seismic_crawler": [["tracked"], "", 0.0, {"pitch_m": 0.15}],
	"a_cg_ghost_runner": [["wheeled"], "mg", 0.03, {}],
	"a_cg_net_ugv": [["wheeled"], "cannon", 0.06, {}],
	"a_cg_suit_cage_truck": [["wheeled"], "", 0.0, {}],
	"a_cg_ward_coach": [["wheeled"], "mg", 0.03, {}],
	"a_cg_exo_mule": [["walker"], "", 0.0, {"gait": "mule"}],
	"a_cg_tracker": [["walker"], "bite", 0.03, {"gait": "dog"}],
	"a_cg_spider_killer": [["walker"], "cannon", 0.04, {"gait": "spider"}],
	"a_g71_heavy_mech": [["walker"], "cannon", 0.15, {"gait": "heavy"}],
	"a_g71_light_mech": [["walker"], "auto", 0.06, {"gait": "light"}],
	"a_cg_cap_knife": [["jet"], "auto", 0.02, {}],
	"a_cg_decoy_flare": [["spin", "hover"], "", 0.0, {"spin": ["prop", 2, 32.0, 32.0, 32.0, 0.4, []]}],
	"a_cg_medevac_hook": [["spin"], "", 0.0, {"spin": ["rotor", 4, 24.0, 28.0, 28.0, 3.0, ["parked"]]}],
	"a_cg_qrf_vtol": [["spin"], "mg", 0.02, {"spin": ["rotor", 3, 24.0, 28.0, 28.0, 3.0, ["parked"]]}],
	"a_cg_sensor_drone": [["spin"], "", 0.0, {"spin": ["fan", 3, 20.0, 24.0, 24.0, 0.8, []]}],
	"a_cg_shade_dart": [["jet", "hover", "spin"], "", 0.0, {"spin": ["fan", 3, 20.0, 16.0, 16.0, 1.5, ["move"]]}],
	"a_cg_watch_rotor": [["spin"], "auto", 0.04, {"spin": ["rotor", 4, 24.0, 28.0, 28.0, 3.0, ["parked"]]}]}
const GAIT_OF := {"quad_walk": "heavy", "quad_trot": "mule", "dog": "dog", "hexa": "spider", "biped": "light"}
const SPIN_N := 8
## fire12 key frames per weapon class: [recoil 0..1 of the bore travel, flash, hull / body kick (share of the rig's
## pitch), smoke]. A gun: shot at full recoil travel, the mount at its furthest, return with a small overshoot,
## settled. Automatic weapons fire a second round before they settle (the shudder of a burst).
const FIRE12 := {
	"cannon": [[1.0, 2.0, 0.5, 0.15], [0.8, 0.3, 1.0, 0.4], [0.25, 0.0, -0.3, 0.7], [0.0, 0.0, 0.04, 0.0]],
	"bite": [[1.0, 2.0, 1.0, 0.15], [0.6, 1.0, 0.55, 0.45], [0.25, 0.0, -0.25, 0.0], [0.0, 0.0, 0.05, 0.0]],
	"auto": [[1.0, 1.6, 0.6, 0.15], [0.3, 0.0, 1.0, 0.35], [1.0, 1.4, 0.7, 0.5], [0.2, 0.0, -0.3, 0.7], [0.0, 0.0, 0.04, 0.0]],
	"mg": [[1.0, 1.2, 0.5, 0.1], [0.25, 0.0, 0.8, 0.25], [1.0, 1.0, 0.6, 0.4], [0.15, 0.0, -0.25, 0.55], [0.0, 0.0, 0.03, 0.0]]}
const AIR_KINDS := ["heli", "vtol", "jet", "drone"]
const LEG_KINDS := ["quad_trot", "quad_walk", "dog", "hexa", "biped"]
## HD12 (docs/g12/HD12_CONTRACT.md): pixel density the models are drawn at. 1 for every normal sheet, wreck, icon
## and shadow; 2 only while _hd draws a unit's @2x sheet.
static var HDK := 1.0
## HD12: per unit, how its normal sheet was drawn ({draw, base} or {inf: true}), in generation order.
static var HDQ := {}
static var HD_IDS: Array = []
## CLOSE12: true while the aircraft draw keeps its still rotor blades (cell fit, muzzle / smoke points, icon)
static var BLADED12 := false
## CLOSE12: id -> [muzzle[8], smoke[8]] measured on the bladed cells; only smoke replaces what G7Anim measured on the
## blade-less sheet (the muzzle is taken from the body, see _init)
static var NBMZ := {}
const BURNT_LO := Color(0.09, 0.085, 0.08)
const BURNT_HI := Color(0.34, 0.31, 0.28)


func _init() -> void:
	var only := PackedStringArray()
	var hd_only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--only="):
			only = String(a).substr(7).split(",")
		if String(a).begins_with("--hd_only="):   # trial runs: hi-def sheets for these units only
			hd_only = String(a).substr(10).split(",")
	var out := {"images": {}, "manifest": {"version": 2, "tile": [64, 32], "group": "g12_roster",
		"_note": "G12 ART-03: own sprite sets for the roster entries that borrowed art. Generated by tools/art/g12_roster.gd from the approved design models.",
		"g7_detail_level": C.DL.duplicate(true)}}
	# --only= takes section names (vehicles, aircraft, infantry, buildings) and / or unit ids
	var pick := func(sec: String, id: String) -> bool:
		return only.is_empty() or only.has(sec) or only.has(id)
	for e in RV.VEHICLES:
		if pick.call("vehicles", String(e[0])):
			_vehicle(out, String(e[0]))
	for e in AIR:
		if pick.call("aircraft", String(e[0])):
			_aircraft(out, String(e[0]), String(e[1]), int(e[2]), int(e[3]))
	for e in RI.LIST:
		if pick.call("infantry", String(e[0])):
			_infantry(out, String(e[0]))
	for e in RB.LIST:
		if pick.call("buildings", String(e[0])):
			_building(out, String(e[0]), int(e[3]))
	G7Anim.apply(out)
	for id in NBMZ:   # CLOSE12: smoke points from the bladed cells (see _aircraft); the muzzle stays G7Anim's own,
		# measured on the sheet's blade-less body fire frame, so the shot flash starts at the nose and not on a blade tip
		var b61: Dictionary = out.manifest.vehicles[id].anim61
		b61["smoke"] = NBMZ[id][1]
	for e in (out.get("_a12", []) as Array):
		_anim12(out, e)
	out.erase("_a12")
	G7Anim.remeasure(out)
	for id in HD_IDS:   # HD12: the @2x sheets, after every normal sheet is final (nothing normal changes)
		if hd_only.is_empty() or hd_only.has(String(id)):
			_hd(out, String(id))
	var dir := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(dir)
	if only.is_empty():
		for sub in ["units", "wrecks", "icons", "buildings"]:
			var d := DirAccess.open(dir.path_join(sub))
			if d != null:
				for fn in d.get_files():
					if fn.ends_with(".png"):
						d.remove(fn)
	var old_man = null
	if not only.is_empty():   # a partial run keeps every other unit's manifest entry and file hash
		# str_to_var keeps whole numbers as int (JSON.parse_string turns them into floats), so untouched entries
		# are written back with exactly the text they had
		old_man = str_to_var(FileAccess.get_file_as_string(dir.path_join("manifest.json")))
	var files := int(GEN.save(out, OUT))
	if old_man is Dictionary:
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
		print("G12_ROSTER partial run (%s) merged into the group manifest" % ",".join(only))
	print("G12_ROSTER group=g12_roster files=%d" % files)
	quit(0)


# ------------------------------------------------------------------ model drawing
## Draws the design model `fn(S, T)` at facing row k. opt: lift (m), pitch, roll (rad), shadow (bool), seed.
static func _model(cv, fn: Callable, k: int, o: Vector2, opt := {}) -> void:
	var S: Array = []
	var T := M.pose(o, V7.row_yaw(k), Vector3(0, 0, float(opt.get("lift", 0.0))), float(opt.get("pitch", 0.0)),
		float(opt.get("roll", 0.0)))
	fn.call(S, T)
	if bool(opt.get("shadow", true)):
		M.shadow(cv, S, o)
	M.render_z(cv, S, o, int(opt.get("seed", 12)))


## Ground shadow only (aircraft): the model's footprint straight under it.
static func _shadow_only(cv, fn: Callable, k: int, o: Vector2) -> void:
	var S: Array = []
	fn.call(S, M.pose(o, V7.row_yaw(k)))
	M.shadow(cv, S, o, M.SHADOW.a, Vector2.ZERO)


## Turns a rendered cell into a burnt-out hulk: every pixel becomes a soot tone by its brightness, with a scatter
## of darker scorch, and the team mask is cleared.
static func _burn(cv, seed: int) -> void:
	var img: Image = cv.img
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var l := clampf(c.get_luminance() * 1.1, 0.0, 1.0)
			var b := BURNT_LO.lerp(BURNT_HI, l)
			if rng.randf() < 0.14:
				b = b.darkened(0.45)
			img.set_pixel(x, y, Color(b.r, b.g, b.b, c.a))
	(cv.mask as Image).fill(Color(0, 0, 0, 0))


## Cell size and pivot that fit `draw(cv, k, frame, o)` over all 8 facings and frames, with a 2 px margin.
static func _fit(frames: Array, draw: Callable) -> Array:
	var o := Vector2(200, 260)
	var u := Rect2i()
	for k in 8:
		for f in frames:
			var cv = P.Canvas.new(400, 400)
			draw.call(cv, k, String(f), o)
			var r: Rect2i = (cv.img as Image).get_used_rect()
			if r.size.x > 0:
				u = r if u.size.x == 0 else u.merge(r)
	u = u.grow(3)
	var fw := u.size.x + (u.size.x & 1)
	var fh := u.size.y + (u.size.y & 1)
	return [fw, fh, Vector2i(int(o.x) - u.position.x, int(o.y) - u.position.y)]


# ------------------------------------------------------------------ ground vehicles
static func _vehicle(out: Dictionary, id: String) -> void:
	var walker := WALKERS.has(id)
	var frames: Array = WALK_FRAMES if walker else VEH_FRAMES
	var fn := _hfn(id, func(S, T): RV.build(id, S, T))
	var draw := func(cv, k, f, o):
		var opt := {"seed": 300 + absi(id.hash()) % 97}
		match String(f):
			"move": opt["lift"] = 0.02
			"track_1": opt["pitch"] = 0.012
			"track_2": opt["lift"] = 0.03
			"walk_a":
				opt["lift"] = 0.03
				opt["roll"] = 0.035
			"walk_b": opt["roll"] = -0.035
			"fire": opt["pitch"] = -0.03
		_model(cv, fn, k, o, opt)
	var wreck := func(cv, k, o):
		_model(cv, fn, k, o, {"roll": 0.1, "pitch": 0.05, "lift": -0.06, "seed": 77})
		_burn(cv, 900 + k)
	var fit := _fit(frames, draw)
	C.unit_sheet(out, id, "vehicles", "vehicle", int(fit[0]), int(fit[1]), fit[2], frames.duplicate(), draw,
		{"art": "G12 ART-03", "scale": "4 m/tile, 9.8 px/m (fact art.scale)", "key_frames": frames.duplicate()}, wreck)
	print("G12_ROSTER %s cell=%dx%d frames=%d" % [id, int(fit[0]), int(fit[1]), frames.size()])
	_hd_q(id, {"draw": draw, "base": frames.duplicate()})
	_queue(out, id, func(cv, k, a, o):
		_model(cv, _hfn(id, func(S, T): RV.build(id, S, T, a)), k, o, {"seed": 300 + absi(id.hash()) % 97}))


# ------------------------------------------------------------------ aircraft
static func _air_fn(id: String) -> Callable:
	match id:
		"a_cg_cap_knife": return func(S, T): RV.knife(S, T)
		"a_cg_decoy_flare": return func(S, T): RV.decoy(S, T)
		"a_cg_medevac_hook": return func(S, T): RV.hook(S, T)
		"a_cg_qrf_vtol": return func(S, T): RV.vtol(S, T)
		"a_cg_sensor_drone": return func(S, T): RV.sensor_drone(S, T)
		"a_cg_shade_dart": return func(S, T): RV.dart(S, T)
	return func(S, T): RV.watch(S, T)


static func _aircraft(out: Dictionary, id: String, kind: String, alt: int, bob: int) -> void:
	var rotor := kind == "heli" or kind == "vtol"
	var frames: Array = AIR_FRAMES.duplicate()
	if rotor:
		frames.append_array(GROUND_FRAMES)
	var fn := _hfn(id, _air_fn(id))
	var draw := func(cv, k, f, o):
		var opt := {"seed": 500 + absi(id.hash()) % 97, "shadow": false}
		if String(f).begins_with("_rope12_"):   # vtolrope12: cell fit only, so the deployment frames (rope to the ground) fit the cell
			var ps: Dictionary = RV.vtol_deploy12()[int(String(f).substr(8))]
			_model(cv, _hfn(id, func(S, T): RV.vtol(S, T, ps)), k, o, opt)
			return
		if String(f).begins_with("_hoist12_"):   # hookhoist12: cell fit only, so the hoist frames (litter on the ground) fit the cell
			var hp: Dictionary = RV.hook_hoist12()[int(String(f).substr(9))]
			_model(cv, _hfn(id, func(S, T): RV.hook(S, T, hp)), k, o, opt)
			return
		match String(f):
			"move", "move_b": opt["pitch"] = 0.07 if rotor else 0.0     # nose down under way
			"fire": opt["pitch"] = 0.03
		if String(f) == "fire" and DEPLOY12.has(id):
			# vtol12b: the VTOL's fire frame shows its door gun's burst (flash 1, no recoil), as the fire12 columns do.
			# muzzle7 takes the muzzle point from this frame and snaps it to a gun pixel beside the flash; with no flash
			# drawn it snapped to the outline, 1.4 px off the gun end in rows 2 and 5. Now 0 to 1 px in every row.
			RV.NOBLADE = (not BLADED12) and _noblade(id, "fire", {})
			_model(cv, _hfn(id, func(S, T): RV.vtol(S, T, {"flash": 1.0, "rec": 0.0, "fire": 0.0})), k, o, {"seed": opt.seed, "shadow": false, "pitch": 0.03})
			RV.NOBLADE = false
			return
		if String(f) == "idle_b" or String(f) == "move_b":
			opt["lift"] = 0.04                                          # second rotor / hover phase
		RV.NOBLADE = (not BLADED12) and _noblade(id, String(f), {})
		_model(cv, fn, k, o, opt)
		RV.NOBLADE = false
	var wreck := func(cv, k, o):
		_model(cv, fn, k, o, {"roll": 0.22, "pitch": 0.1, "seed": 78})
		_burn(cv, 950 + k)
	BLADED12 = true   # CLOSE12: the cell is fitted to the bladed drawing, so cell size and pivot do not move
	var fitf: Array = frames.duplicate()
	if DEPLOY12.has(id):   # vtolrope12: the base frames carry no rope; the cell must still hold the deployment frames
		for i in RV.vtol_deploy12().size():
			fitf.append("_rope12_%d" % i)
	if HOIST12.has(id):   # hookhoist12: the base frames carry no hoist cable; the cell must still hold the hoist frames
		for i in RV.hook_hoist12().size():
			fitf.append("_hoist12_%d" % i)
	var fit := _fit(fitf, draw)
	BLADED12 = false
	var fw := int(fit[0])
	var fh := int(fit[1])
	var pv: Vector2i = fit[2]
	if fw < MINCELL or fh < MINCELL:   # CLOSE12: grow a small cell (decoy flare 28x20) with an empty margin; the pivot moves with it
		var gx := maxi(0, MINCELL - fw)
		var gy := maxi(0, MINCELL - fh)
		pv += Vector2i(gx / 2, gy / 2)
		fw += gx
		fh += gy
	C.unit_sheet(out, id, "vehicles", "air", fw, fh, pv, frames, draw,
		{"art": "G12 ART-03", "scale": "4 m/tile, 9.8 px/m (fact art.scale)", "key_frames": frames.duplicate()}, wreck)
	if _noblade(id, "idle", {}) or _noblade(id, "fire", {}):
		# CLOSE12: the spin layer still draws the blades, so the smoke point is measured on the bladed idle cell as
		# before (the muzzle is not: see _init), and the command icon (no spin layer) keeps the approved blades
		BLADED12 = true
		var mf: Array = ["idle", "fire"] if frames.has("fire") else ["idle"]
		var mi := Image.create(fw * mf.size(), fh * 8, false, Image.FORMAT_RGBA8)
		for k in 8:
			for i in mf.size():
				var cvm = P.Canvas.new(fw, fh)
				draw.call(cvm, k, String(mf[i]), Vector2(pv))
				C.selout(cvm)
				mi.blit_rect(cvm.img, Rect2i(0, 0, fw, fh), Vector2i(i * fw, k * fh))
		BLADED12 = false
		var res: Array = V61.extend({"pivot": [pv.x, pv.y]}, mi, null, fw, fh, mf, [])
		NBMZ[id] = [res[2], res[3]]
		if _noblade(id, "idle", {}):
			C.icon(out, id, mi, fw, fh, 1)
	var sp: Dictionary = out.manifest.vehicles[id]
	sp["air"] = true
	sp["altitude"] = alt
	sp["bob"] = bob
	if kind != "drone":
		sp["aircraft"] = "jet" if kind == "jet" else "heli"
		sp["alt_scale"] = {}
		sp["anim"] = {"air": ["idle", "idle_b"], "move": ["move", "move_b"]}
		sp["anim_fps"] = 10
	if rotor:
		sp["ground_frames"] = GROUND_FRAMES.duplicate()
	# ground shadow: 8-facing sheet in the unit's own cell, and the facing-0 shadow cropped for the simple path
	var sh8 := Image.create(fw, fh * 8, false, Image.FORMAT_RGBA8)
	var first: Image = null
	for k in 8:
		var cv = P.Canvas.new(fw, fh)
		_shadow_only(cv, fn, k, Vector2(pv))
		sh8.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i(0, k * fh))
		if k == 0:
			first = cv.img
	out.images["units/%s_shadow8.png" % id] = sh8
	sp["shadow_sheet"] = {"file": "units/%s_shadow8.png" % id, "fw": fw, "fh": fh, "pivot": [pv.x, pv.y], "facings": 8}
	var u := first.get_used_rect()
	if u.size.x > 0:
		out.images["units/%s_shadow.png" % id] = first.get_region(u)
		sp["shadow"] = {"file": "units/%s_shadow.png" % id, "fw": u.size.x, "fh": u.size.y,
			"pivot": [pv.x - u.position.x, pv.y - u.position.y]}
	print("G12_ROSTER %s cell=%dx%d frames=%d air=%s" % [id, fw, fh, frames.size(), kind])
	_hd_q(id, {"draw": draw, "base": frames.duplicate()})
	_queue(out, id, func(cv, k, a, o):
		RV.NOBLADE = _noblade(id, "", a)
		_model(cv, _hfn(id, func(S, T): RV.build(id, S, M.sub(T, Vector3(0, 0, -_air_alt(id))), a)), k, o,
			{"seed": 500 + absi(id.hash()) % 97, "shadow": false, "pitch": float(a.get("bpitch", 0.0)),
			"roll": float(a.get("broll", 0.0)), "lift": float(a.get("blift", 0.0))})
		RV.NOBLADE = false)


## Smallest cell side in px (tests/test_art_g3b: frames are 24 to 256 px each way); see _aircraft.
const MINCELL := 24
## vtolrope12 (owner 2026-12-08): units whose deployment is drawn as its own frame set (deploy12, from the model's
## pose list RV.vtol_deploy12) instead of being baked into every frame.
const DEPLOY12 := {"a_cg_qrf_vtol": true}
## hookhoist12 (owner 2026-12-09): units whose rescue hoist is drawn as its own frame set (hoist12, from the model's
## pose list RV.hook_hoist12) instead of being baked into every frame.
const HOIST12 := {"a_cg_medevac_hook": true}


## CLOSE12 (owner 2026-12-06, "still rotor blades under the spin layer"): true when the unit's spin layer is drawn
## over this body frame (base frame name f, or ANIM12 pose a), so the body leaves its still blades out. Frames in the
## layer's skip list (a parked rotorcraft, the Shade Dart's cruise frames) keep them.
static func _noblade(id: String, f: String, a: Dictionary) -> bool:
	if not MOTION.has(id) or not (MOTION[id][3] as Dictionary).has("spin"):
		return false
	var skip: Array = MOTION[id][3].spin[6]
	if f != "":
		return not (skip.has(f) or (skip.has("move") and f.begins_with("move")))
	return not (skip.has("move") and a.has("move"))


# ------------------------------------------------------------------ infantry
static func _infantry(out: Dictionary, id: String) -> void:
	if id == "a_cg_spider_killer":
		var fn := _hfn(id, func(S, T): RI._spider(S, T))
		var draw := func(cv, k, f, o):
			var opt := {"seed": 61}
			match String(f):
				"walk_a":
					opt["lift"] = 0.03
					opt["roll"] = 0.05
				"walk_b": opt["roll"] = -0.05
				"fire": opt["pitch"] = -0.04
			_model(cv, fn, k, o, opt)
		var wreck := func(cv, k, o):
			_model(cv, fn, k, o, {"roll": 0.3, "lift": -0.2, "seed": 62})
			_burn(cv, 990 + k)
		var fit := _fit(WALK_FRAMES, draw)
		C.unit_sheet(out, id, "vehicles", "vehicle", int(fit[0]), int(fit[1]), fit[2], WALK_FRAMES.duplicate(), draw,
			{"art": "G12 ART-03", "key_frames": WALK_FRAMES.duplicate()}, wreck)
		print("G12_ROSTER %s cell=%dx%d frames=%d machine" % [id, int(fit[0]), int(fit[1]), WALK_FRAMES.size()])
		_hd_q(id, {"draw": draw, "base": WALK_FRAMES.duplicate()})
		_queue(out, id, func(cv, k, a, o): _model(cv, _hfn(id, func(S, T): RV.spider(S, T, a)), k, o, {"seed": 61}))
		return
	C.unit_sheet(out, id, "infantry", "infantry", RI.W, RI.HT, Vector2i(RI.O), C.FRAMES_INF.duplicate(),
		func(cv, k, f, _o): RI.draw(cv, id, k, String(f)), {"art": "G12 ART-03", "key_frames": ["idle", "walk_a", "walk_b", "fire"]})
	print("G12_ROSTER %s cell=%dx%d frames=%d" % [id, RI.W, RI.HT, C.FRAMES_INF.size()])
	_hd_q(id, {"inf": true})


# ------------------------------------------------------------------ buildings
static func _bdraw(cv, o: Vector2, f: int, id: String) -> void:
	var S: Array = []
	var T := M.pose(o, float(f) * PI / 2.0)
	if FOOT.has(id):
		CM._place(func(S2, T2): RB.build(id, S2, T2), S, T, float(FOOT[id][1]), Vector3.ZERO)
	else:
		RB.build(id, S, T)
	M.shadow(cv, S, o)
	M.render_z(cv, S, o, 700 + absi(id.hash()) % 89 + f)


static func _building(out: Dictionary, id: String, size: int) -> void:
	if FOOT.has(id):
		size = int(FOOT[id][0])
	# headroom above the footprint diamond, and how far the model spills past the standard canvas, over 4 rotations
	var o := Vector2(400, 500)
	var top := 0
	var spill := 0
	var half := size * 32 + 6
	for f in 4:
		var cv = P.Canvas.new(800, 700)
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
	var entry := {"size": size, "pivot": [int(po.x), int(po.y)], "fw": w, "fh": h, "states": {},
		"g6": {"variants": "rot", "faction": "a"}}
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
	entry["g7"] = {"detail_level": C.VERSION, "class": "building", "bytes": bytes, "budget": int(C.BUDGET.get("building", 1 << 30)),
		"art": "G12 ART-03"}
	man[id] = entry
	out.manifest["buildings"] = man
	var sheet: Image = out.images["buildings/%s_rot_0.png" % id]
	var ic := Image.create(sheet.get_width(), sheet.get_height() * 2, false, Image.FORMAT_RGBA8)
	ic.blit_rect(sheet, Rect2i(Vector2i.ZERO, sheet.get_size()), Vector2i(0, sheet.get_height()))
	C.icon(out, id, ic, sheet.get_width(), sheet.get_height(), 1)
	print("G12_ROSTER %s size=%d top=%d spill=%d" % [id, size, top, spill])


# ------------------------------------------------------------------ ANIM12 (G12 slice 12)
## Height the aircraft builders add over the drawing pose (RV.build lifts them; the old sheets drew them unlifted).
static func _air_alt(id: String) -> float:
	return 2.0 if id == "a_cg_decoy_flare" or id == "a_cg_sensor_drone" else RV.ALT


static func _queue(out: Dictionary, id: String, draw: Callable) -> void:
	if not RIG.has(id):
		return
	var q: Array = out.get("_a12", [])
	q.append({"id": id, "draw": draw})
	out["_a12"] = q
	if HDQ.has(id):
		HDQ[id]["a12"] = draw


## Most frames a unit may add per set, by cell width (ANIM12 contract): [idle12 incl. idle, move12, fire12, reload12].
static func _budget(fw: int) -> Array:
	if fw <= 70:
		return [4, 8, 4, 3]
	if fw <= 135:
		return [3, 6, 3, 3]
	return [3, 4, 3, 2]


## The frame poses of each set for a rig: {set: [[frame name, pose], ...]}.
static func _plan(rig: Array, nb: Array, id := "") -> Dictionary:
	var kind := String(rig[0])
	nb = nb.duplicate()
	if LEG_KINDS.has(kind):   # MOTION12: a walker's move12 is one whole gait cycle of 8 (the heavy mech 12) frames
		nb[1] = 12 if kind == "quad_walk" else 8
	elif not AIR_KINDS.has(kind):
		nb[1] = maxi(6, int(nb[1]))
	var D := float(rig[1])
	var kick := float(rig[3])
	var air := AIR_KINDS.has(kind)
	var legs := LEG_KINDS.has(kind)
	var p := {}
	var idle: Array = [["idle", {}]]
	for i in range(1, int(nb[0])):
		var w := TAU * float(i) / float(nb[0])
		var a := {"idle": 1.0, "sway": sin(w), "scan": 0.16 * sin(w), "exh": float(i) / float(int(nb[0]) - 1), "t": float(i) / float(nb[0])}
		if legs:
			a["shift"] = sin(w)
		if air:
			a["rot"] = float(i) / float(nb[0])
			a["blift"] = 0.05 * sin(w)
		idle.append(["idle12_%d" % i, a])
	p["idle12"] = idle
	var mv: Array = []
	for i in int(nb[1]):
		var t := float(i) / float(nb[1])
		var a := {"t": t, "D": D, "exh": fposmod(t * 2.0, 1.0), "sway": -0.7 + 0.3 * sin(TAU * t)}
		if legs:
			a["gait"] = (float(i) + 0.5) / float(nb[1])   # mid-frame times, the same RV.gait12_data samples
		elif air:
			a["rot"] = t
			a["move"] = 1.0
			a["bpitch"] = 0.07 if kind == "heli" or kind == "vtol" else (0.06 if kind == "drone" else 0.0)
			a["broll"] = 0.035 * sin(TAU * t)
			a["blift"] = 0.05 * cos(TAU * t)
		else:
			a["ph"] = t * D
			a["bump"] = 0.05
			a["pitch"] = 0.01 * sin(TAU * t)
			a["lift"] = 0.03 * sin(2.0 * TAU * t)
			a["roll"] = 0.008 * sin(TAU * t + 1.3)   # MOTION12: a little roll on the suspension too
		mv.append(["move12_%d" % i, a])
	p["move12"] = mv
	if bool(rig[2]):
		var fk: Array = FIRE12[String(MOTION[id][1])] if MOTION.has(id) and String(MOTION[id][1]) != "" else FIRE12.cannon
		var fr: Array = []
		for i in fk.size():   # MOTION12: 4 or 5 frames by weapon class
			var e: Array = fk[i]
			var a := {"rec": e[0], "flash": e[1], "smoke": e[3], "kick": e[2], "fire": float(i) / float(fk.size()), "sway": 0.9 * float(e[2])}
			if air:
				a["bpitch"] = kick * float(e[2])
				a["rot"] = 0.1 + 0.2 * i
			else:
				a["pitch"] = kick * float(e[2])
				a["lift"] = -absf(kick) * 1.5 * maxf(0.0, float(e[2]))
			fr.append(["fire12_%d" % i, a])
		p["fire12"] = fr
		var rl: Array = []
		var n := int(nb[3])
		for i in n:
			var ld := (float(i) + 0.75) / (float(n) + 0.5)
			var a := {"ld": ld, "elev": 0.4 * sin(PI * sqrt(ld)), "reload": 1.0}
			if air:
				a["rot"] = 0.5 + 0.25 * i
			if kind == "heli" or kind == "vtol":
				# CLOSE12: the still blades are left out under the spin layer, and from some facings the door gun or
				# ammo door is hidden, so the hover shows the reload: the body rises and sinks a little and rolls as
				# the load shifts (about 1 px each way at 1x)
				a["blift"] = 0.1 * sin(TAU * ld)
				a["broll"] = 0.03 * sin(TAU * ld)
			rl.append(["reload12_%d" % i, a])
		p["reload12"] = rl
	if not air:
		for e: Array in [["turn_l12", 1.0], ["turn_r12", -1.0]]:
			var s: float = e[1]
			var a := {"turn": s, "steer": 0.38 * s, "roll": 0.05 * s, "ph": D * 0.5, "D": D, "t": 0.5}
			if legs:
				a["gait"] = 0.25
				a["yaw"] = 0.07 * s
				a["roll"] = 0.04 * s
			p[e[0]] = [[e[0], a]]
	if legs:   # MOTION12: stepping round on the spot, 4 frames each way
		for e: Array in [["turnstep12_l", 1.0], ["turnstep12_r", -1.0]]:
			var ts: Array = []
			for i in 4:
				ts.append(["%s_%d" % [e[0], i], {"tstep": (float(i) + 0.5) / 4.0, "turn_s": e[1], "D": D}])
			p[e[0]] = ts
	if DEPLOY12.has(id):   # vtolrope12: the troop deployment set (fast-rope in the air, out of the door when landed)
		var dp: Array = []
		var ps: Array = RV.vtol_deploy12()
		for i in ps.size():
			var a: Dictionary = (ps[i] as Dictionary).duplicate(true)
			a["rot"] = 0.13 * i
			dp.append(["deploy12_%d" % i, a])
		p["deploy12"] = dp
	if HOIST12.has(id):   # hookhoist12: the rescue hoist set (door, boom, litter down and up, stow)
		var hs: Array = []
		var hps: Array = RV.hook_hoist12()
		for i in hps.size():
			var a: Dictionary = (hps[i] as Dictionary).duplicate(true)
			a["rot"] = 0.13 * i
			hs.append(["hoist12_%d" % i, a])
		p["hoist12"] = hs
	return p


## Draws the ANIM12 frames of one queued unit after every existing column and writes its anim61 keys.
static func _anim12(out: Dictionary, e: Dictionary) -> void:
	var id := String(e.id)
	var sp: Dictionary = out.manifest.vehicles[id]
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var o := Vector2(float(sp.pivot[0]), float(sp.pivot[1]))
	var rig: Array = RIG[id]
	var plan := _plan(rig, _budget(fw), id)
	var a61: Dictionary = sp.anim61
	var add: Array = []
	for k in plan:
		var names: Array = []
		for fr in plan[k]:
			names.append(fr[0])
			if String(fr[0]) != "idle":
				add.append(fr)
		if String(k).begins_with("turn_"):
			a61[k] = names[0]
		else:
			a61[k] = names
	var frames: Array = sp.frames
	var n0 := frames.size()
	var src: Image = out.images[String(sp.file)]
	var msrc: Image = out.images.get(String(sp.get("mask", "")))
	var img := Image.create(fw * (n0 + add.size()), fh * 8, false, Image.FORMAT_RGBA8)
	img.blit_rect(src, Rect2i(0, 0, mini(src.get_width(), fw * n0), fh * 8), Vector2i.ZERO)
	var msk := Image.create(img.get_width(), fh * 8, false, Image.FORMAT_RGBA8)
	if msrc != null:
		msk.blit_rect(msrc, Rect2i(0, 0, mini(msrc.get_width(), fw * n0), fh * 8), Vector2i.ZERO)
	var draw: Callable = e.draw
	for k in 8:
		for j in add.size():
			var cv = P.Canvas.new(fw, fh)
			draw.call(cv, k, add[j][1], o)
			C.selout(cv)
			img.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i((n0 + j) * fw, k * fh))
			msk.blit_rect(cv.mask, Rect2i(0, 0, fw, fh), Vector2i((n0 + j) * fw, k * fh))
	for fr in add:
		frames.append(fr[0])
	out.images[String(sp.file)] = img
	if sp.has("mask"):
		out.images[String(sp.mask)] = msk
	if not AIR_KINDS.has(String(rig[0])):
		a61["move12_tile"] = snappedf(4.0 / float(rig[1]), 0.01)
	if not bool(rig[2]):
		sp["anim12_unarmed"] = true
	_motion12(out, id, sp, a61, plan, draw, o)
	print("G12_ROSTER %s anim12 +%d frames (%s)" % [id, add.size(), String(rig[0])])


## MOTION12: anim61.motion12 (kinds and the gait / roll / track data, from the same numbers that drew the frames),
## anim61.kick12, and for spinning parts the layer sheet units/<id>_spin.png with sprite entry spin12.
static func _motion12(out: Dictionary, id: String, sp: Dictionary, a61: Dictionary, plan: Dictionary, draw: Callable, o: Vector2) -> void:
	if not MOTION.has(id):
		return
	var mo: Array = MOTION[id]
	var rig: Array = RIG[id]
	var D := float(rig[1])
	var ex: Dictionary = mo[3]
	var m := {"kinds": (mo[0] as Array).duplicate()}
	var nmv := (plan.get("move12", []) as Array).size()
	if ex.has("gait"):
		m["gait"] = RV.gait12_data(String(ex.gait), nmv, D)
	if (mo[0] as Array).has("wheeled"):
		m["roll"] = {"wheel_r_m": snappedf(D / PI, 0.001), "deg_per_frame": snappedf(180.0 / float(nmv), 0.001), "sym": 2,
			"marks": "two pale bead-lock blocks on the tyre wall joined by a dark bar across the hub, on the move and turn frames (CLOSE12)"}
	if ex.has("pitch_m"):
		m["track"] = {"pitch_m": float(ex.pitch_m), "links_per_cycle": int(round(D / float(ex.pitch_m)))}
	a61["motion12"] = m
	if String(mo[1]) != "":
		a61["kick12"] = float(mo[2])
	if ex.has("spin"):
		var s: Array = ex.spin
		var f := "units/%s_spin.png" % id
		out.images[f] = _spin_img(draw, int(sp.fw), int(sp.fh), o, SPIN_N)
		var skip: Array = []
		for nm in sp.frames:
			for k in (s[6] as Array):
				if String(nm) == String(k) or (String(k) == "move" and String(nm).begins_with("move")):
					skip.append(String(nm))
		sp["spin12"] = {"file": f, "hd_file": "units/%s_spin@2x.png" % id, "n": SPIN_N, "part": s[0], "blades": s[1],
			"turn_per_loop_deg": 360.0 / float(s[1]), "hz": {"idle": s[2], "move": s[3], "work": s[4]}, "ramp_s": s[5], "skip": skip}


## The spin layer of one unit: per facing row, n phases of the spinning part alone. Each phase is the model drawn
## with the part at that phase against the model drawn without it; only the pixels the part changes are kept, so
## what the body hides stays hidden. Where the part passes in front of the body the pixel is kept nearly opaque.
static func _spin_img(draw: Callable, fw: int, fh: int, o: Vector2, n: int) -> Image:
	var img := Image.create(fw * n, fh * 8, false, Image.FORMAT_RGBA8)
	for k in 8:
		var cb = P.Canvas.new(fw, fh)
		draw.call(cb, k, {"spin_off": true}, o)
		var bi: Image = cb.img
		bi.convert(Image.FORMAT_RGBA8)
		var bd := bi.get_data()
		for p in n:
			var ca = P.Canvas.new(fw, fh)
			draw.call(ca, k, {"spin_off": true, "spin": float(p) / float(n)}, o)
			var ai: Image = ca.img
			ai.convert(Image.FORMAT_RGBA8)
			var ad := ai.get_data()
			var cc = P.Canvas.new(fw, fh)   # the blades alone, without the disc
			RV.SPIN_NODISC = true
			draw.call(cc, k, {"spin_off": true, "spin": float(p) / float(n)}, o)
			RV.SPIN_NODISC = false
			var ci: Image = cc.img
			ci.convert(Image.FORMAT_RGBA8)
			var cd := ci.get_data()
			var od := PackedByteArray()
			od.resize(ad.size())
			for i in range(0, ad.size(), 4):
				var d := absi(ad[i] - bd[i]) + absi(ad[i + 1] - bd[i + 1]) + absi(ad[i + 2] - bd[i + 2]) + absi(ad[i + 3] - bd[i + 3])
				if d <= 6:
					continue
				if bd[i + 3] >= 128:
					# over the body only the blade streaks are kept; the faint disc tint is left out, so no body pixel
					# is baked into the layer and the layer fits every body frame
					var dc := absi(cd[i] - bd[i]) + absi(cd[i + 1] - bd[i + 1]) + absi(cd[i + 2] - bd[i + 2])
					if dc <= 12:
						continue
					od[i] = cd[i]
					od[i + 1] = cd[i + 1]
					od[i + 2] = cd[i + 2]
					od[i + 3] = 225
				else:
					od[i] = ad[i]
					od[i + 1] = ad[i + 1]
					od[i + 2] = ad[i + 2]
					od[i + 3] = ad[i + 3]
			img.blit_rect(Image.create_from_data(fw, fh, false, Image.FORMAT_RGBA8, od), Rect2i(0, 0, fw, fh), Vector2i(p * fw, k * fh))
	return img


# ------------------------------------------------------------------ HD12 (G12 slice 12, second wave; docs/g12/HD12_CONTRACT.md)
## The model callable at the current density. At HDK 1 it is exactly the normal model. At HDK 2 the model gets its
## hi-def surface detail (RV.hd_detail, in the model's own metres) and is then placed at twice the size about the
## ground point, so with the pivot doubled every metre lands on twice the pixels.
static func _hfn(id: String, f: Callable) -> Callable:
	return func(S, T):
		if HDK == 1.0:
			f.call(S, T)
			return
		var g := func(S3, T3):
			f.call(S3, T3)
			RV.hd_detail(S3, id, HDK)
		CM._place(g, S, T, HDK, Vector3.ZERO)


static func _hd_q(id: String, d: Dictionary) -> void:
	HDQ[id] = d
	HD_IDS.append(id)


## The unit's @2x sheet: the same frames in the same order, cell 2 fw x 2 fh, pivot doubled.
## Vehicles: the base columns and every ANIM12 frame are drawn again from the model (same draw, same poses) at twice
## the size with hi-def detail; the columns G7Anim derives in image space (walk_0..5, recoil, damaged, bank_*,
## burner) are derived again from the hi-def cells by the same operations with every pixel length doubled.
## Soldiers: every frame is drawn again by the figure rig at twice the scale (RI.HDK), then lit (_hd_relief).
## Manifest: entry.hd = {k: 2, file, mask}; nothing else in the entry changes.
static func _hd(out: Dictionary, id: String) -> void:
	var q: Dictionary = HDQ[id]
	var inf := bool(q.get("inf", false))
	var sp: Dictionary = (out.manifest.infantry if inf else out.manifest.vehicles)[id]
	var K := 2
	var fw := int(sp.fw) * K
	var fh := int(sp.fh) * K
	var o := Vector2(float(sp.pivot[0]) * K, float(sp.pivot[1]) * K)
	var frames: Array = sp.frames
	HDK = float(K)
	RI.HDK = float(K)
	var ni := Image.create(fw * frames.size(), fh * 8, false, Image.FORMAT_RGBA8)
	var nm := Image.create(fw * frames.size(), fh * 8, false, Image.FORMAT_RGBA8)
	if inf:
		for k in 8:
			for j in frames.size():
				var cv = P.Canvas.new(fw, fh)
				RI.draw(cv, id, k, String(frames[j]))
				_hd_relief(cv)
				_hd_selout(cv)
				ni.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i(j * fw, k * fh))
				nm.blit_rect(cv.mask, Rect2i(0, 0, fw, fh), Vector2i(j * fw, k * fh))
	else:
		var base: Array = q.base
		var n0 := frames.size()
		for j in frames.size():
			if String(frames[j]).contains("12"):
				n0 = j
				break
		var draw: Callable = q.draw
		var img := Image.create(fw * base.size(), fh * 8, false, Image.FORMAT_RGBA8)
		var msk := Image.create(fw * base.size(), fh * 8, false, Image.FORMAT_RGBA8)
		for k in 8:
			for i in base.size():
				var cv = P.Canvas.new(fw, fh)
				draw.call(cv, k, String(base[i]), o)
				_hd_selout(cv)
				img.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i(i * fw, k * fh))
				msk.blit_rect(cv.mask, Rect2i(0, 0, fw, fh), Vector2i(i * fw, k * fh))
		var cur: Array = base.duplicate()
		var walk: Array = []
		var rest: Array = []
		for nm2 in frames.slice(base.size(), n0):
			(walk if V61.WALK.has(nm2) else rest).append(nm2)
		if not walk.is_empty():   # the ANIMA61 rig; its body bob is counted in pixels, so it doubles
			var poses := {}
			for w in walk:
				var pz: Array = (G61.POSE[w] as Array).duplicate()
				pz[5] = int(pz[5]) * K
				poses[w] = pz
			var rw: Array = G61.extend(img, msk, fw, fh, cur, walk, poses)
			img = rw[0]
			msk = rw[1]
			cur = cur + walk
		if not rest.is_empty():
			var rs := _hd_extend(sp, img, msk, fw, fh, cur, rest, K, o)
			img = rs[0]
			msk = rs[1]
			cur = cur + rest
		if cur != frames.slice(0, n0):
			push_error("HD12 %s: derived frame order %s is not the normal order %s" % [id, str(cur), str(frames.slice(0, n0))])
		ni.blit_rect(img, Rect2i(0, 0, fw * n0, fh * 8), Vector2i.ZERO)
		nm.blit_rect(msk, Rect2i(0, 0, fw * n0, fh * 8), Vector2i.ZERO)
		if n0 < frames.size():
			var plan := _plan(RIG[id], _budget(int(sp.fw)), id)
			var pose := {}
			for s in plan:
				for fr in plan[s]:
					pose[String(fr[0])] = fr[1]
			var a12: Callable = q.a12
			for j in range(n0, frames.size()):
				for k in 8:
					var cv = P.Canvas.new(fw, fh)
					a12.call(cv, k, pose[String(frames[j])], o)
					_hd_selout(cv)
					ni.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i(j * fw, k * fh))
					nm.blit_rect(cv.mask, Rect2i(0, 0, fw, fh), Vector2i(j * fw, k * fh))
		if sp.get("spin12") is Dictionary and q.has("a12"):   # MOTION12: the spin layer at hi-def, same phases
			out.images[String(sp.spin12.hd_file)] = _spin_img(q.a12, fw, fh, o, int(sp.spin12.n))
	HDK = 1.0
	RI.HDK = 1.0
	var f := "units/%s@2x.png" % id
	var fm := "units/%s@2x_mask.png" % id
	out.images[f] = ni
	out.images[fm] = nm
	sp["hd"] = {"k": K, "file": f, "mask": fm}
	print("G12_ROSTER hd %s cell=%dx%d frames=%d detail=%s" % [id, fw, fh, frames.size(), str(RV.HD_STATS.get(id, "figure"))])


## Soldiers at hi-def: light from the upper left. A lit rim where the figure meets the air above-left, a shaded
## lower edge, and a crease under every overhang (helmet brim over the face, plate over the belt, pouch flaps,
## the thigh over the knee), so the parts read as separate solids. Opaque pixels only; the mask is not touched.
## The selection outline is one pixel on the normal sheet; it is sized in pixels, so at hi-def it is two (two passes),
## the same width in the world.
static func _hd_selout(cv) -> void:
	C.selout(cv)
	C.selout(cv)


static func _hd_relief(cv) -> void:
	var img: Image = cv.img
	var src := img.duplicate() as Image
	for y in range(1, img.get_height() - 1):
		for x in range(1, img.get_width() - 1):
			var c := src.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var up := src.get_pixel(x, y - 1)
			if src.get_pixel(x - 1, y - 1).a < 0.5 and (up.a < 0.5 or src.get_pixel(x - 1, y).a < 0.5):
				c = c.lightened(0.16)
			elif up.a >= 0.5 and up.get_luminance() - c.get_luminance() > 0.08:
				c = c.darkened(0.2)
			elif src.get_pixel(x, y + 1).a < 0.5 or src.get_pixel(x + 1, y + 1).a < 0.5:
				c = c.darkened(0.12)
			img.set_pixel(x, y, c)


## tools/art/g61_anim_veh.gd extend() for a sheet drawn at K times the density: the same operations on the same
## cells, with every length that is counted in pixels (track band, recoil shift, hatch, scorch grain, flame) times K.
## Returns [sheet, mask].
static func _hd_extend(sp: Dictionary, img: Image, mask: Image, fw: int, fh: int, frames: Array, add: Array, K: int,
		piv: Vector2) -> Array:
	var n0 := frames.size()
	var nw := fw * (n0 + add.size())
	var hh := fh * 8
	var dst := Image.create(nw, hh, false, Image.FORMAT_RGBA8)
	dst.blit_rect(img, Rect2i(0, 0, fw * n0, hh), Vector2i.ZERO)
	var dm := Image.create(nw, hh, false, Image.FORMAT_RGBA8)
	dm.blit_rect(mask, Rect2i(0, 0, fw * n0, hh), Vector2i.ZERO)
	var dd := dst.get_data()
	var sd := dd.duplicate()
	var md := dm.get_data()
	var smd := md.duplicate()
	var air := bool(sp.get("air", false)) or sp.has("aircraft")
	var ci := frames.find("idle")
	var cm := frames.find("move") if frames.has("move") else ci
	var cb := frames.find("move_b") if frames.has("move_b") else cm
	for r in 8:
		var dir := V61.screen_dir(r)
		var bb := V61._bbox(sd, nw, ci * fw, r * fh, fw, fh)
		var top := Vector2(bb.position.x + bb.size.x * 0.5, bb.position.y + 2 * K)
		var mb := V61._bbox(sd, nw, cm * fw, r * fh, fw, fh)
		var midy := mb.position.y + mb.size.y * 0.45
		if add.has("track_1"):
			_hd_cell(sd, dd, smd, md, nw, fw, fh, cm, cm, r, "track", [dir, 0, midy], K)
		for k in add.size():
			var dc := n0 + k
			match String(add[k]):
				"track_1": _hd_cell(sd, dd, smd, md, nw, fw, fh, cm, dc, r, "track", [dir, 1, midy], K)
				"track_2": _hd_cell(sd, dd, smd, md, nw, fw, fh, cm, dc, r, "track", [dir, 2, midy], K)
				"recoil": _hd_cell(sd, dd, smd, md, nw, fw, fh, ci, dc, r, "shift", [Vector2(-dir.x * 2.0, -dir.y * 2.0 + 1.0) * K], K)
				"bank_l": _hd_cell(sd, dd, smd, md, nw, fw, fh, cm, dc, r, "rot", [V61._cen(mb), -(V61.BANK_AIR if air else V61.BANK_SEA)], K)
				"bank_r": _hd_cell(sd, dd, smd, md, nw, fw, fh, cm, dc, r, "rot", [V61._cen(mb), (V61.BANK_AIR if air else V61.BANK_SEA)], K)
				"damaged": _hd_cell(sd, dd, smd, md, nw, fw, fh, ci, dc, r, "scorch", [top, r], K)
				"burner": _hd_cell(sd, dd, smd, md, nw, fw, fh, cb, dc, r, "copy", [], K)
				"pulse": _hd_cell(sd, dd, smd, md, nw, fw, fh, ci, dc, r, "pulse", [], K)
				_: push_error("HD12: no hi-def rule for derived frame %s" % String(add[k]))
			if String(add[k]) == "burner":
				_hd_flame(dd, nw, dc * fw, r * fh, fw, fh, V61._extreme(sd, nw, cb * fw, r * fh, fw, fh, -dir), -dir, K)
	return [Image.create_from_data(nw, hh, false, Image.FORMAT_RGBA8, dd), Image.create_from_data(nw, hh, false, Image.FORMAT_RGBA8, md)]


## g61_anim_veh _cell with pixel lengths times K (track band 2K px, hatch 4K x 2K + 1, scorch grain 2K px).
static func _hd_cell(sd: PackedByteArray, dd: PackedByteArray, smd: PackedByteArray, md: PackedByteArray, w: int,
		fw: int, fh: int, sc: int, dc: int, r: int, op: String, a: Array, K: int) -> void:
	var sx0 := sc * fw
	var dx0 := dc * fw
	var y0 := r * fh
	var ca := 1.0
	var sa := 0.0
	var cen := Vector2.ZERO
	var t := Vector2.ZERO
	if op == "rot":
		cen = a[0]
		ca = cos(-float(a[1]))
		sa = sin(-float(a[1]))
	elif op == "shift":
		t = a[0]
	for y in fh:
		for x in fw:
			var sx := x
			var sy := y
			if op == "shift":
				sx = x - int(round(t.x))
				sy = y - int(round(t.y))
			elif op == "rot":
				var q := Vector2(x, y) - cen
				sx = int(round(cen.x + q.x * ca - q.y * sa))
				sy = int(round(cen.y + q.x * sa + q.y * ca))
			var di := ((y0 + y) * w + dx0 + x) * 4
			if sx < 0 or sy < 0 or sx >= fw or sy >= fh:
				for c in 4:
					dd[di + c] = 0
					md[di + c] = 0
				continue
			var si := ((y0 + sy) * w + sx0 + sx) * 4
			var cr: int = sd[si]
			var cg: int = sd[si + 1]
			var cb: int = sd[si + 2]
			var al: int = sd[si + 3]
			var mclear := false
			var team: bool = smd[si + 3] > 40
			if al > V61.OPAQUE:
				if op == "track":
					var lum := (cr * 3 + cg * 6 + cb) / 10
					if y >= float(a[2]) and lum < 90 and not team:
						var dv: Vector2 = a[0]
						var band := posmod(int(floor((x * dv.x + y * dv.y) / (2.0 * K))) - int(a[1]), 3)
						if band == 0:
							cr = mini(255, cr + 42)
							cg = mini(255, cg + 42)
							cb = mini(255, cb + 40)
						elif band == 1:
							cr = cr * 3 / 4
							cg = cg * 3 / 4
							cb = cb * 3 / 4
				elif op == "scorch":
					var hp: Vector2 = a[0]
					var gx := x / (2 * K)
					var gy := y / (2 * K)
					var h := (gx * 73856093) ^ (gy * 19349663) ^ (int(a[1]) * 83492791)
					h = (h ^ (h >> 13)) & 255
					if absf(x - hp.x) <= 2.0 * K and absf(y - hp.y) <= 1.0 * K:
						cr = 30
						cg = 26
						cb = 24
						mclear = true
					elif h < 60:
						cr = cr * 2 / 5 + 14
						cg = cg * 2 / 5 + 9
						cb = cb * 2 / 5 + 5
						mclear = true
				elif op == "pulse":
					if cb > 140 and cb > cr + 30 and cg > cr:
						cr = mini(255, cr * 4 / 3 + 30)
						cg = mini(255, cg * 4 / 3 + 30)
						cb = mini(255, cb * 4 / 3 + 30)
			dd[di] = cr
			dd[di + 1] = cg
			dd[di + 2] = cb
			dd[di + 3] = al
			for c in 4:
				md[di + c] = 0 if mclear else smd[si + c]


## Afterburner flame (g61_anim_veh _flame), K times as long and as wide.
static func _hd_flame(dd: PackedByteArray, w: int, x0: int, y0: int, fw: int, fh: int, tail: Vector2, v: Vector2, K: int) -> void:
	for i in range(1, 6 * K + 1):
		var p := tail + v * float(i)
		var k := float(i) / float(6 * K)
		var col := Color(1.0, 0.96, 0.8).lerp(Color(1.0, 0.5, 0.15), k)
		var al := int(255.0 * (1.0 - 0.55 * k))
		var lo := -K if i <= 3 * K else -(K / 2)
		var hi := K if i <= 3 * K else K / 2
		for oy in range(lo, hi + 1):
			for ox in range(lo, hi + 1):
				if i <= 3 * K and absi(ox) + absi(oy) > K + K / 2:
					continue
				var x := int(round(p.x)) + ox
				var y := int(round(p.y)) + oy
				if x < 0 or y < 0 or x >= fw or y >= fh:
					continue
				var di := ((y0 + y) * w + x0 + x) * 4
				if dd[di + 3] > V61.OPAQUE:
					continue
				dd[di] = int(col.r * 255.0)
				dd[di + 1] = int(col.g * 255.0)
				dd[di + 2] = int(col.b * 255.0)
				dd[di + 3] = maxi(dd[di + 3], al)
