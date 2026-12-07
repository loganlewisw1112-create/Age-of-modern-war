extends SceneTree
## G12 catalog units: game sprite sets for the 26 owner-approved catalog designs (16 Machine AI, 10 Modern Human),
## rendered from the design models in tools/art/g12_catalog_models.gd at true size.
##   Ground vehicles: 8 facings x idle / move / fire / track_1 / track_2. Walkers: idle / walk_a / walk_b / fire.
##   Aircraft: idle / move / fire / idle_b / move_b, plus landed / parked for rotor craft, ground shadow sheets.
##   Every set has a team mask, an 8-facing burnt wreck and a 32x32 command icon.
## Team colour: the design models carry almost none, so each unit gets a team panel on its largest upward faces
## (wing tops, hull decks, turret roofs). The three tiny units (Watcher, Phantom, Paladin) are drawn 2.5 times true
## size and carry a team disc under them (owner decision 6, 2026-12-03).
## Writes assets/art/g12_catalog/. Deterministic.
##   godot --headless --path . -s tools/art/g12_catalog.gd [-- --contact=<dir>]
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const G7Anim = preload("res://tools/art/g7_anim.gd")
const GEN = preload("res://tools/gen_art.gd")
const L = preload("res://tools/art/g12_lib.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")
const R = preload("res://tools/art/g12_roster.gd")
const G61 = preload("res://tools/art/g61_anim.gd")
const V61 = preload("res://tools/art/g61_anim_veh.gd")

## HD12 (docs/g12/HD12_CONTRACT.md): pixel density the models are drawn at. 1 for every normal sheet; 2 only while
## _hd draws a unit's @2x sheet.
static var HDK := 1.0
## Small rotor drones: mostly blades, struts and outline. Their hi-def lines and outline are two pixels wide, the
## weight they have on the normal sheet, so the thin parts do not fade away at half size (hd_detail thick, _hd_out).
const THICK := ["m_stinger", "m_phantom", "m_watcher", "m_eclipse", "a_outrider"]
static var BASE := {}     # unit id -> the frames its sheet was drawn with (before G7Anim added any)
static var N0 := {}       # unit id -> frame count before the ANIM12 frames
static var POSE12 := {}   # "<id>/<frame>" -> [set, t, n, amp, fx] the ANIM12 frame was drawn with

const OUT := "res://assets/art/g12_catalog/"
const TINY := 2.5
## [unit id, model, scale to true size, kind, altitude px, bob px, team disc radius m (0 = none), label]
## kind: vehicle / walker / drone / jet / heli / vtol
const LIST := [
	["m_stinger", "wasp", 0.9, "drone", 14, 1, 0.0, "M-01 STINGER"],
	["m_hornet", "hornet", 1.0, "jet", 20, 1, 0.0, "M-02 HORNET"],
	["m_harrier", "reaper", 1.0, "heli", 20, 2, 0.0, "M-03 HARRIER"],
	["m_dreadwing", "dreadwing", 1.0, "jet", 24, 1, 0.0, "M-04 DREADWING"],
	["m_phantom", "wraith", 0.2 * TINY, "drone", 12, 1, 0.34, "M-05 PHANTOM"],
	["m_raptor", "raptor", 1.0, "jet", 22, 1, 0.0, "M-06 RAPTOR"],
	["m_watcher", "watcher", 0.3 * TINY, "drone", 12, 1, 0.3, "M-07 WATCHER"],
	["m_eclipse", "eclipse", 0.5, "drone", 14, 1, 0.0, "M-17 ECLIPSE"],
	["m_mauler", "mauler", 0.38, "walker", 0, 0, 0.0, "M-09 MAULER"],
	["m_jackal", "jackal", 0.75, "vehicle", 0, 0, 0.0, "M-10 JACKAL"],
	["m_juggernaut", "leviathan", 1.0, "vehicle", 0, 0, 0.0, "M-11 JUGGERNAUT"],
	["m_rover", "crawler", 1.0, "vehicle", 0, 0, 0.0, "M-12 ROVER"],
	["m_arachnid", "arachnid", 1.0, "walker", 0, 0, 0.0, "M-13 ARACHNID"],
	["m_enforcer", "enforcer", 1.0, "walker", 0, 0, 0.0, "M-14 ENFORCER"],
	["m_goliath", "colossus", 1.0, "walker", 0, 0, 0.0, "M-15 GOLIATH"],
	["m_salvor", "harvester", 1.0, "vehicle", 0, 0, 0.0, "M-16 SALVOR"],
	["a_outrider", "sentinel", 4.0, "drone", 14, 1, 0.0, "AH-01 OUTRIDER"],
	["a_overlord", "overlord", 0.97, "vtol", 24, 2, 0.0, "AH-02 OVERLORD"],
	["a_falcon", "falcon", 1.0, "jet", 22, 1, 0.0, "AH-03 FALCON"],
	["a_stormwing", "tempest", 0.7, "jet", 22, 1, 0.0, "AH-04 STORMWING"],
	["a_panthera", "panthera", 1.0, "walker", 0, 0, 0.0, "AH-05 PANTHERA"],
	["a_rampart", "bastion", 1.0, "vehicle", 0, 0, 0.0, "AH-06 RAMPART"],
	["a_vanguard", "aegis_small", 1.0, "walker", 0, 0, 0.0, "AH-07 VANGUARD"],
	["a_packhorse", "mule_rover", 2.0, "vehicle", 0, 0, 0.0, "AH-08 PACKHORSE"],
	["a_lifeline", "lifeline", 1.0, "heli", 20, 2, 0.0, "AH-09 LIFELINE"],
	["a_paladin", "guardian", TINY, "vehicle", 0, 0, 0.26, "AH-10 PALADIN"]]
const VEH_FRAMES := ["idle", "move", "fire", "track_1", "track_2"]
const WALK_FRAMES := ["idle", "walk_a", "walk_b", "fire"]
const AIR_FRAMES := ["idle", "move", "fire", "idle_b", "move_b"]
const GROUND_FRAMES := ["landed", "parked"]
const TEAMG := Color8(152, 152, 152)
const PANELS := {"m_stinger": 8, "m_salvor": 8}   # hulls whose two largest decks are hidden under other parts


func _init() -> void:
	var contact := ""
	var only: Array = []   # --only=id,id: those units alone, written to --out (a scratch folder), with review strips
	var out_dir := OUT
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--contact="):
			contact = String(a).substr(10)
		elif String(a).begins_with("--only="):
			only = Array(String(a).substr(7).split(","))
		elif String(a).begins_with("--out="):
			out_dir = String(a).substr(6)
	if not only.is_empty() and out_dir == OUT:
		push_error("--only needs --out=<scratch dir>: it must not overwrite the group")
		quit(1)
		return
	var out := {"images": {}, "manifest": {"version": 2, "tile": [64, 32], "group": "g12_catalog",
		"_note": "G12 catalog units. Generated by tools/art/g12_catalog.gd from the approved design models.",
		"g7_detail_level": C.DL.duplicate(true)}}
	var units: Array = []
	for e in LIST:
		if only.is_empty() or only.has(String(e[0])):
			units.append(e)
	for e in units:
		_unit(out, e)
	G7Anim.apply(out)
	for e in units:   # ANIM12 frames go after every column G7Anim added, so no old column moves
		_anim12(out, e)
	G7Anim.remeasure(out)
	for e in units:   # HD12: the @2x sheets, after every normal sheet is final (nothing normal changes)
		_hd(out, e)
	for e in units:   # MOTION12: spin layers, over the final normal and @2x sheets
		if SPIN12.has(String(e[0])):
			_spin12(out, e)
	if not only.is_empty():
		_strips(out, units, out_dir)
	var dir := ProjectSettings.globalize_path(out_dir)
	DirAccess.make_dir_recursive_absolute(dir)
	for sub in ["units", "wrecks", "icons"]:
		var d := DirAccess.open(dir.path_join(sub))
		if d != null:
			for fn in d.get_files():
				if fn.ends_with(".png"):
					d.remove(fn)
	var files := int(GEN.save(out, out_dir))
	print("G12_CATALOG group=g12_catalog files=%d" % files)
	if contact != "":
		_contact(contact)
	quit(0)


## The design model for `e` at true size, with its team marks. `fire` picks the firing pose where a model has one.
static func build(e: Array, S: Array, T: Dictionary, fire := false) -> void:
	var name := String(e[1])
	var fn: Callable
	match name:
		"wasp": fn = CM.wasp
		"hornet": fn = CM.hornet
		"reaper": fn = CM.reaper
		"dreadwing": fn = CM.dreadwing
		"wraith": fn = CM.wraith
		"raptor": fn = CM.raptor
		"watcher": fn = CM.watcher
		"eclipse": fn = CM.eclipse
		"mauler": fn = CM.mauler
		"jackal": fn = CM.jackal
		"leviathan": fn = CM.leviathan
		"crawler": fn = CM.crawler
		"arachnid": fn = CM.arachnid
		"enforcer": fn = CM.enforcer
		"colossus": fn = CM.colossus
		"harvester": fn = CM.harvester
		"sentinel": fn = CM.sentinel
		"overlord": fn = CM.overlord
		"falcon": fn = CM.falcon
		"tempest": fn = CM.tempest
		"panthera": fn = CM.panthera
		"bastion": fn = CM.bastion
		"aegis_small": fn = func(S2, T2): CM.aegis_small(S2, T2, fire)
		"mule_rover": fn = CM.mule_rover
		"lifeline": fn = CM.lifeline
		_: fn = CM.guardian
	var S2: Array = []
	CM._place(fn, S2, T, float(e[2]), Vector3.ZERO)
	_team_panels(S2, int(PANELS.get(String(e[0]), 2)))
	if HDK != 1.0:   # hi-def sheet only: surface detail the doubled density can show
		CM.hd_detail(S2, String(e[0]).begins_with("m_"), 9100 + absi(String(e[0]).hash()) % 997, HDK, THICK.has(String(e[0])))
	S.append_array(S2)
	var disc := float(e[6])
	if disc > 0.0:   # tiny unit: a team disc under it
		var pt := M.part(S, 0)
		var z := 0.02 if String(e[3]) in ["vehicle", "walker"] else -0.12
		var ring: Array = []
		for i in 12:
			ring.append(Vector3(cos(TAU * i / 12.0) * disc, sin(TAU * i / 12.0) * disc, z))
		M.dpoly(pt, T, ring, TEAMG, Vector3(0, 0, 1), true)


## Paints a team panel on the two largest upward faces of a model: a half-size copy of each face, lifted just clear.
## Team-colour panels on the `count` largest upward faces. Two is enough on most hulls; a hull whose biggest decks
## are covered by other parts (PANELS) takes more so that some always show.
static func _team_panels(S: Array, count: int = 2) -> void:
	var best: Array = []   # [area, part, face]
	for p in S:
		for fc in p.f:
			var n: Vector3 = fc.n
			if n.z < 0.8 or bool(fc.get("glass", false)):
				continue
			var w: PackedVector3Array = fc.w
			var a := Vector3.ZERO
			for i in w.size():
				a += w[i].cross(w[(i + 1) % w.size()])
			best.append([a.length() * 0.5, p, fc])
	best.sort_custom(func(x, y): return float(x[0]) > float(y[0]))
	for rec in best.slice(0, count):
		var fc: Dictionary = rec[2]
		var w2 := PackedVector3Array()
		for q in fc.w:
			w2.append((fc.c as Vector3) + ((q as Vector3) - (fc.c as Vector3)) * 0.55 + (fc.n as Vector3) * 0.02)
		(rec[1].dec as Array).append({"k": "poly", "w": w2, "col": TEAMG, "team": true, "n": fc.n})


static func _draw(cv, e: Array, k: int, f: String, o: Vector2) -> void:
	var kind := String(e[3])
	var air := not (kind in ["vehicle", "walker"])
	var rotor := kind == "heli" or kind == "vtol"
	var opt := {"seed": 700 + absi(String(e[0]).hash()) % 97, "shadow": not air}
	match f:
		"move":
			if air:
				opt["pitch"] = 0.07 if rotor else 0.0
			else:
				opt["lift"] = 0.02
		"move_b":
			opt["pitch"] = 0.07 if rotor else 0.0
			opt["lift"] = 0.04
		"idle_b": opt["lift"] = 0.04
		"track_1": opt["pitch"] = 0.012
		"track_2": opt["lift"] = 0.03
		"walk_a":
			opt["lift"] = 0.03
			opt["roll"] = 0.035
		"walk_b": opt["roll"] = -0.035
		"fire": opt["pitch"] = 0.03 if air else -0.03
	R._model(cv, _fn(e, f == "fire"), k, o, opt)


## The model callable: at hi-def (HDK = 2) the whole built model, team marks and detail included, is placed at twice
## the size about the ground point, so with the pivot doubled every metre lands on twice the pixels.
static func _fn(e: Array, fire: bool) -> Callable:
	if HDK == 1.0:
		return func(S, T): build(e, S, T, fire)
	return func(S, T): CM._place(func(S3, T3): build(e, S3, T3, fire), S, T, HDK, Vector3.ZERO)


## Smallest cell side in px (tests/test_art_g3b: frames are 24 to 256 px each way). The fitted cell of a very small
## unit (a_paladin 18x18, m_eclipse 24x16) is padded to it with empty pixels; the drawing does not change.
const MINCELL := 24


static func _unit(out: Dictionary, e: Array) -> void:
	var id := String(e[0])
	var kind := String(e[3])
	var air := not (kind in ["vehicle", "walker"])
	var rotor := kind == "heli" or kind == "vtol"
	var frames: Array = (AIR_FRAMES if air else (WALK_FRAMES if kind == "walker" else VEH_FRAMES)).duplicate()
	if rotor:
		frames.append_array(GROUND_FRAMES)
	BASE[id] = frames.duplicate()
	var draw := func(cv, k, f, o): _draw(cv, e, k, String(f), o)
	var wreck := func(cv, k, o):
		R._model(cv, func(S, T): build(e, S, T), k, o, {"roll": 0.22 if air else 0.1, "pitch": 0.08, "lift": -0.04, "seed": 79})
		R._burn(cv, 1200 + k)
	var fit := R._fit(frames, draw)
	var fw := int(fit[0])
	var fh := int(fit[1])
	var pv: Vector2i = fit[2]
	if fw < MINCELL or fh < MINCELL:   # close-out: grow a small cell with an empty margin; the pivot moves with it
		var gx := maxi(0, MINCELL - fw)
		var gy := maxi(0, MINCELL - fh)
		pv += Vector2i(gx / 2, gy / 2)
		fw += gx
		fh += gy
	C.unit_sheet(out, id, "vehicles", "air" if air else "vehicle", fw, fh, pv, frames, draw,
		{"art": "G12 catalog", "scale": "4 m/tile, 9.8 px/m (fact art.scale)", "key_frames": frames.duplicate()}, wreck)
	var sp: Dictionary = out.manifest.vehicles[id]
	if air:
		sp["air"] = true
		sp["altitude"] = int(e[4])
		sp["bob"] = int(e[5])
		if kind != "drone":
			sp["aircraft"] = "jet" if kind == "jet" else "heli"
			sp["alt_scale"] = {}
			sp["anim"] = {"air": ["idle", "idle_b"], "move": ["move", "move_b"]}
			sp["anim_fps"] = 10
		if rotor:
			sp["ground_frames"] = GROUND_FRAMES.duplicate()
		var fn := func(S, T): build(e, S, T)
		var sh8 := Image.create(fw, fh * 8, false, Image.FORMAT_RGBA8)
		var first: Image = null
		for k in 8:
			var cv = P.Canvas.new(fw, fh)
			R._shadow_only(cv, fn, k, Vector2(pv))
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
	print("G12_CATALOG %s cell=%dx%d frames=%d kind=%s" % [id, fw, fh, frames.size(), kind])


# ------------------------------------------------------------------ ANIM12 (G12 slice 12, docs/g12/ANIM12_CONTRACT.md)
## Units with no weapon: no fire12 / reload12 (contract: "anim12_unarmed").
const UNARMED := ["m_phantom", "m_watcher", "m_salvor", "a_packhorse", "a_lifeline", "a_paladin"]
## Most frames per set by cell width: [widest cell, idle12, move12, fire12, reload12].
const BUDGET12 := [[70, 4, 8, 4, 3], [135, 3, 6, 3, 3], [1 << 20, 3, 4, 3, 2]]
## move12_tile: move cycles per 4 m tile so feet, wheels and tracks do not slide over the ground. Worked out from
## the distance one cycle carries the unit at its drawn scale (stride / duty for legs, wheel or track travel for
## running gear); aircraft fly, nothing touches the ground, so they keep a steady rotor / plume rate.
const TILE12 := {"m_mauler": 5.3, "m_jackal": 2.2, "m_juggernaut": 9.7, "m_rover": 4.1, "m_arachnid": 1.6,
	"m_enforcer": 4.4, "m_goliath": 1.4, "m_salvor": 3.4, "a_panthera": 4.3, "a_rampart": 5.3, "a_vanguard": 4.0,
	"a_packhorse": 2.1, "a_paladin": 2.7}

# ------------------------------------------------------------------ MOTION12 (docs/g12/MOTION12_CONTRACT.md)
## What each unit is (anim61.motion12.kinds).
const KINDS12 := {"m_stinger": ["spin"], "m_hornet": ["jet"], "m_harrier": ["spin"], "m_dreadwing": ["jet"],
	"m_phantom": ["spin"], "m_raptor": ["jet"], "m_watcher": ["spin"], "m_eclipse": ["spin"], "m_mauler": ["walker"],
	"m_jackal": ["wheeled"], "m_juggernaut": ["tracked"], "m_rover": ["wheeled"], "m_arachnid": ["walker"],
	"m_enforcer": ["walker"], "m_goliath": ["walker"], "m_salvor": ["wheeled"], "a_outrider": ["spin"],
	"a_overlord": ["spin"], "a_falcon": ["jet"], "a_stormwing": ["jet"], "a_panthera": ["walker"],
	"a_rampart": ["wheeled"], "a_vanguard": ["walker"], "a_packhorse": ["wheeled"], "a_lifeline": ["spin"],
	"a_paladin": ["walker"]}
## Wheels: [radius in model metres, how many times the tyre pattern (lugs or tread marks) repeats in a turn]. The
## models turn them with CM._roll12 by the same spacing (TAU / sym).
## CLOSE12 (owner 2026-12-06): the small wheels (3 to 6 px) turn by bold hub marks on the move frames; a third value
## is how many times that picture repeats in a turn (motion12.roll.sym). The rampart now turns half a turn per cycle
## (6-fold spacing, 3 of them on 8 frames) so its two marks close the cycle.
const WHEEL12 := {"m_jackal": [0.58, 6, 2], "m_rover": [0.72, 14], "m_salvor": [0.75, 12], "a_rampart": [0.3, 6, 2],
	"a_packhorse": [0.3, 6, 3]}
## Tracks: link pitch in model metres (the spacing leviathan() draws its links at, run by CM._roll12).
const TRACK12 := {"m_juggernaut": 2.9 / 7.0}
## How far one shot knocks the whole unit back (m): a tank gun shoves the hull, an autocannon or rifle barely.
const KICK12 := {"m_stinger": 0.03, "m_hornet": 0.015, "m_harrier": 0.04, "m_dreadwing": 0.01, "m_raptor": 0.015,
	"m_eclipse": 0.02, "m_mauler": 0.05, "m_jackal": 0.04, "m_juggernaut": 0.14, "m_rover": 0.08, "m_arachnid": 0.1,
	"m_enforcer": 0.02, "m_goliath": 0.09, "a_outrider": 0.03, "a_overlord": 0.06, "a_falcon": 0.015,
	"a_stormwing": 0.015, "a_panthera": 0.04, "a_rampart": 0.025, "a_vanguard": 0.02}
## Spinning parts: [part, phases in the loop, hz idle, hz move]. hz = phases a second.
const SPIN12 := {"m_stinger": ["rotor", 8, 24.0, 32.0], "m_harrier": ["rotor", 8, 18.0, 22.0],
	"m_phantom": ["fan", 4, 16.0, 20.0], "m_watcher": ["fan", 4, 16.0, 20.0], "m_eclipse": ["fan", 8, 16.0, 20.0],
	"a_outrider": ["rotor", 8, 24.0, 32.0], "a_overlord": ["rotor", 8, 18.0, 22.0], "a_lifeline": ["fan", 8, 16.0, 20.0]}
## turnstep12_l / _r frames for walkers.
const TURNSTEP12 := 4


## Appends the ANIM12 sets to one unit's sheet and mask, each frame drawn from the model with its parts moved
## (CM.A carries the pose into the model functions), and writes the anim61 keys.
static func _anim12(out: Dictionary, e: Array) -> void:
	var id := String(e[0])
	var kind := String(e[3])
	var air := not (kind in ["vehicle", "walker"])
	var sp: Dictionary = out.manifest.vehicles[id]
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var o := Vector2(float(sp.pivot[0]), float(sp.pivot[1]))
	var b: Array = BUDGET12[0]
	for row in BUDGET12:
		if fw <= int(row[0]):
			b = row
			break
	var kinds: Array = KINDS12.get(id, ["static"])
	var walker := kinds.has("walker")
	var nmove := int(b[2])   # MOTION12: a gait cycle has 8 frames, running gear 6 or more
	if walker:
		nmove = 8
	elif kinds.has("wheeled") or kinds.has("tracked"):
		nmove = 8 if nmove >= 8 else 6
	var nfire := maxi(int(b[3]), 4)   # MOTION12: shot, mount furthest, return, settled
	var plan: Array = []   # [anim61 key, pose set, frame name, t, frames in the set]
	for i in range(1, int(b[1])):
		plan.append(["idle12", "idle", "idle12_%d" % i, float(i) / float(b[1]), int(b[1])])
	for i in nmove:
		plan.append(["move12", "move", "move12_%d" % i, float(i) / float(nmove), nmove])
	if not UNARMED.has(id):
		for i in nfire:
			plan.append(["fire12", "fire", "fire12_%d" % i, float(i) / float(nfire), nfire])
		for i in int(b[4]):
			plan.append(["reload12", "reload", "reload12_%d" % i, float(i) / float(b[4]), int(b[4])])
	if not air:
		plan.append(["turn_l12", "turn_l", "turn_l12", 0.0, 1])
		plan.append(["turn_r12", "turn_r", "turn_r12", 0.0, 1])
	if walker:
		for sd in ["l", "r"]:
			for i in TURNSTEP12:
				plan.append(["turnstep12_" + sd, "turnstep_" + sd, "turnstep12_%s_%d" % [sd, i], float(i) / float(TURNSTEP12), TURNSTEP12])
	var glogs: Array = []   # the gait log of each move12 frame, in order
	var frames: Array = sp.frames
	var n0 := frames.size()
	N0[id] = n0
	var img: Image = out.images[String(sp.file)]
	var msk: Image = out.images[String(sp.mask)]
	var ni := Image.create(fw * (n0 + plan.size()), fh * 8, false, Image.FORMAT_RGBA8)
	var nm := Image.create(fw * (n0 + plan.size()), fh * 8, false, Image.FORMAT_RGBA8)
	ni.blit_rect(img, Rect2i(0, 0, fw * n0, fh * 8), Vector2i.ZERO)
	nm.blit_rect(msk, Rect2i(0, 0, mini(msk.get_width(), fw * n0), fh * 8), Vector2i.ZERO)
	var ic := frames.find("idle")
	var edge0: Array = []
	for r in 8:
		edge0.append(_edge(img, ic * fw, r * fh, fw, fh))
	var sets := {"idle12": ["idle"]}
	for j in plan.size():
		var p: Array = plan[j]
		var amp := 1.0
		var fx := 1.0
		var cells: Array = []
		var glog: Array = []
		# a frame that would leave its cell is drawn again: flash, smoke and plume smaller first, then every movement
		for sc: Array in [[1.0, 1.0], [1.0, 0.75], [1.0, 0.55], [1.0, 0.4], [1.0, 0.25], [1.0, 0.12], [0.8, 0.12], [0.64, 0.1], [0.5, 0.1], [0.4, 0.1]]:
			amp = float(sc[0])
			fx = float(sc[1])
			cells.clear()
			var over := false
			for k in 8:
				var cv = P.Canvas.new(fw, fh)
				CM.GLOG.clear()
				_draw12(cv, e, k, String(p[1]), float(p[3]), int(p[4]), amp, fx, o)
				if k == 0:
					glog = CM.GLOG.duplicate(true)
				C.selout(cv)
				cells.append(cv)
				over = over or _edge(cv.img, 0, 0, fw, fh) > int(edge0[k]) + 2
			if not over:
				break
		POSE12["%s/%s" % [id, String(p[2])]] = [String(p[1]), float(p[3]), int(p[4]), amp, fx]
		if String(p[0]) == "move12":
			glogs.append(glog)
		if amp < 1.0 or fx < 1.0:
			print("G12_CATALOG %s %s drawn at %.2f movement, %.2f flash size to stay inside the cell" % [id, String(p[2]), amp, fx])
		for k in 8:
			ni.blit_rect(cells[k].img, Rect2i(0, 0, fw, fh), Vector2i((n0 + j) * fw, k * fh))
			nm.blit_rect(cells[k].mask, Rect2i(0, 0, fw, fh), Vector2i((n0 + j) * fw, k * fh))
		frames.append(String(p[2]))
		if not sets.has(String(p[0])):
			sets[String(p[0])] = []
		(sets[String(p[0])] as Array).append(String(p[2]))
	out.images[String(sp.file)] = ni
	out.images[String(sp.mask)] = nm
	sp["frames"] = frames
	var a: Dictionary = sp.anim61
	for k in sets:
		a[k] = String(sets[k][0]) if String(k).begins_with("turn_") else sets[k]
	a["move12_tile"] = float(TILE12.get(id, 1.5))
	_motion12(e, a, kinds, nmove, glogs)
	if UNARMED.has(id):
		sp["anim12_unarmed"] = true
	_self_check(id, ni, fw, fh, frames, sets)


## anim61.motion12 (kinds, and the gait, roll or track data), anim61.kick12, and move12_tile from that data.
##   Walkers: the gait log of each move12 frame (CM._gait12, the function that posed the legs): one entry per leg
##   [phase, duty, stride, lift, foot offset] in model metres, times the unit's drawn scale. The body travels
##   stride / duty per cycle; move12_tile = 4 m / that.
##   Wheels: CM._roll12 turns a wheel roll_c(n) pattern spacings per cycle; tile from the distance rolled.
##   Tracks: the same, in link pitches.
static func _motion12(e: Array, a: Dictionary, kinds: Array, nmove: int, glogs: Array) -> void:
	var id := String(e[0])
	var sc := float(e[2])
	var m := {"kinds": kinds.duplicate()}
	if kinds.has("walker") and glogs.size() == nmove and not (glogs[0] as Array).is_empty():
		var g0: Array = glogs[0]
		var legs := g0.size()
		var duty := float(g0[0][1])
		var stride_m := float(g0[0][2]) / duty * sc
		var ph: Array = []
		for l in legs:
			ph.append(snappedf(fposmod(duty - float(g0[l][0]), 1.0), 0.0001))
		var fx: Array = []
		var fz: Array = []
		for f in nmove:
			var gl: Array = glogs[f]
			var rx: Array = []
			var rz: Array = []
			for l in mini(legs, gl.size()):
				var o: Vector3 = gl[l][4]
				rx.append(snappedf(o.x * sc, 0.0001))
				rz.append(snappedf(o.z * sc, 0.0001))
			fx.append(rx)
			fz.append(rz)
		m["gait"] = {"legs": legs, "duty": duty, "stride_m": snappedf(stride_m, 0.0001), "phase": ph, "feet_x": fx, "feet_z": fz,
			"lift_m": snappedf(float(g0[0][3]) * sc, 0.0001), "turn_rad": CM.TURN12}
		a["move12_tile"] = snappedf(4.0 / stride_m, 0.001)
	elif kinds.has("walker"):
		push_error("MOTION12 %s: no gait log (%d of %d move frames)" % [id, glogs.size(), nmove])
	var c := CM.roll_c(nmove)
	if WHEEL12.has(id):
		var r := float(WHEEL12[id][0]) * sc
		var sym := int(WHEEL12[id][1])
		var deg := 360.0 / float(sym) * float(c) / float(nmove)
		m["roll"] = {"wheel_r_m": snappedf(r, 0.0001), "deg_per_frame": snappedf(deg, 0.0001), "sym": sym}
		if (WHEEL12[id] as Array).size() > 2:
			m.roll["sym"] = int(WHEEL12[id][2])
			m.roll["marks"] = "%d pale blocks on the tyre wall joined by dark spokes across the hub, on the move and turn frames (CLOSE12)" % int(WHEEL12[id][2])
		a["move12_tile"] = snappedf(4.0 / (float(nmove) * deg_to_rad(deg) * r), 0.001)
	if TRACK12.has(id):
		var pitch := float(TRACK12[id]) * sc
		m["track"] = {"pitch_m": snappedf(pitch, 0.0001), "links_per_cycle": c}
		a["move12_tile"] = snappedf(4.0 / (float(c) * pitch), 0.001)
	a["motion12"] = m
	if not UNARMED.has(id):
		a["kick12"] = float(KICK12.get(id, 0.03))


## The pose and body motion of one ANIM12 frame. Aircraft move as a whole (hover bob, nose down in forward flight,
## a kick from the gun); ground units move their parts and hull inside the model (tools/art/g12_catalog_models.gd).
static func _draw12(cv, e: Array, k: int, set: String, t: float, n: int, amp: float, fx: float, o: Vector2) -> void:
	var kind := String(e[3])
	var air := not (kind in ["vehicle", "walker"])
	var rotor := kind == "heli" or kind == "vtol" or kind == "drone"
	var opt := {"seed": 700 + absi(String(e[0]).hash()) % 97, "shadow": not air}
	if air:
		match set:
			"idle":
				opt["lift"] = 0.05 * sin(TAU * t) * amp
				opt["roll"] = 0.012 * sin(TAU * t + 1.0) * amp if rotor else 0.0
			"move":
				opt["pitch"] = 0.07 if rotor else 0.0
				opt["lift"] = 0.04 * sin(TAU * t) * amp
			"fire":
				opt["pitch"] = (0.035 if rotor else 0.012) * pow(1.0 - t, 2.0) * amp
			"reload":
				opt["lift"] = 0.03 * amp * (1.0 if t < 0.5 else -0.5)
	CM.A = {"set": set, "t": t, "n": n, "amp": amp, "fx": fx, "air": air}
	R._model(cv, _fn(e, set == "fire"), k, o, opt)
	CM.A = {}


## The acceptance check's own measures (tools/art/anim12_check.gd), run here so a weak frame shows in the log.
static func _self_check(id: String, img: Image, fw: int, fh: int, frames: Array, sets: Dictionary) -> void:
	var idle := frames.find("idle")
	var opq := 0
	for r in 8:
		opq += _count(img, idle * fw, r * fh, fw, fh)
	var per := maxi(1, opq / 8)
	var lim := {"idle12": 3, "move12": maxi(8, per / 120), "fire12": maxi(10, per / 80), "reload12": maxi(8, per / 120),
		"turn_l12": maxi(10, per / 60), "turn_r12": maxi(10, per / 60), "turnstep12_l": 3, "turnstep12_r": 3}
	var line := ""
	for k in sets:
		var names: Array = [sets[k]] if sets[k] is String else sets[k]
		var cc: Array = []
		for nm in names:
			cc.append(frames.find(String(nm)))
		var mins: Array = []
		for j in cc.size():
			var prev := int(cc[(j + cc.size() - 1) % cc.size()]) if cc.size() > 1 else idle
			var worst := 1 << 30
			for r in 8:
				worst = mini(worst, _diff(img, int(cc[j]) * fw, r * fh, prev * fw, r * fh, fw, fh))
			mins.append(worst)
			if worst < int(lim[k]):
				print("ANIM12_WEAK %s %s frame %s: %d px on its weakest facing (needs %d)" % [id, k, String(names[j]), worst, int(lim[k])])
		if k != "idle12" and k != "move12":
			var w0 := 1 << 30
			for r in 8:
				w0 = mini(w0, _diff(img, int(cc[0]) * fw, r * fh, idle * fw, r * fh, fw, fh))
			if w0 < int(lim[k]):
				print("ANIM12_WEAK %s %s first frame vs idle: %d px (needs %d)" % [id, k, w0, int(lim[k])])
		line += " %s=%s/%d" % [k, str(mins), int(lim[k])]
	print("G12_CATALOG anim12 %s per=%d%s" % [id, per, line])


static func _count(img: Image, x0: int, y0: int, w: int, h: int) -> int:
	var n := 0
	for y in h:
		for x in w:
			if img.get_pixel(x0 + x, y0 + y).a > 0.5:
				n += 1
	return n


static func _edge(img: Image, x0: int, y0: int, w: int, h: int) -> int:
	var n := 0
	for x in w:
		n += int(img.get_pixel(x0 + x, y0).a > 0.5) + int(img.get_pixel(x0 + x, y0 + h - 1).a > 0.5)
	for y in h:
		n += int(img.get_pixel(x0, y0 + y).a > 0.5) + int(img.get_pixel(x0 + w - 1, y0 + y).a > 0.5)
	return n


static func _diff(img: Image, ax: int, ay: int, bx: int, by: int, w: int, h: int) -> int:
	var n := 0
	for y in h:
		for x in w:
			var p := img.get_pixel(ax + x, ay + y)
			var q := img.get_pixel(bx + x, by + y)
			if (p.a > 0.5) != (q.a > 0.5) or (p.a > 0.5 and (absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)) > 0.06):
				n += 1
	return n


## Review strips for --only runs: facing rows 1 and 3, the idle frame then every ANIM12 frame, enlarged.
static func _strips(out: Dictionary, units: Array, dir: String) -> void:
	for e in units:
		var sp: Dictionary = out.manifest.vehicles[String(e[0])]
		var fw := int(sp.fw)
		var fh := int(sp.fh)
		var fr: Array = sp.frames
		var cols: Array = [fr.find("idle")]
		for i in fr.size():
			if String(fr[i]).contains("12"):
				cols.append(i)
		var z := 3 if fw <= 60 else (2 if fw <= 130 else 1)
		var img: Image = out.images[String(sp.file)]
		var st := Image.create(cols.size() * (fw * z + 2), 2 * (fh * z + 2), false, Image.FORMAT_RGBA8)
		st.fill(Color8(96, 104, 92))
		for ri in 2:
			for ci in cols.size():
				var cell := img.get_region(Rect2i(int(cols[ci]) * fw, (1 + 2 * ri) * fh, fw, fh))
				cell.resize(fw * z, fh * z, Image.INTERPOLATE_NEAREST)
				st.blend_rect(cell, Rect2i(0, 0, fw * z, fh * z), Vector2i(ci * (fw * z + 2), ri * (fh * z + 2)))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		st.save_png(ProjectSettings.globalize_path(dir).path_join("strip_%s.png" % String(e[0])))


## Review sheets: every unit at game size, two facings, beside a soldier for scale.
static func _contact(dir: String) -> void:
	for half in [["machine", 0, 16], ["human", 16, 26]]:
		var cells: Array = []
		for i in range(int(half[1]), int(half[2])):
			var e: Array = LIST[i]
			for k in [0, 2]:
				var cv = P.Canvas.new(420, 320)
				_draw(cv, e, k, "idle", Vector2(210, 230))
				cells.append({"img": cv.img, "pivot": Vector2(210, 230), "label": String(e[7]), "sub": "GAME SIZE" if k == 0 else "SECOND FACING",
					"figure": k == 0})
		L.sheet(cells, 8, 2, "G12 CATALOG UNITS - %s - GAME SPRITES AT GAME SIZE, TWO FACINGS, SOLDIER FOR SCALE" % String(half[0]).to_upper(),
			dir.path_join("catalog_game_%s.png" % half[0]))


# ------------------------------------------------------------------ HD12 (G12 slice 12, docs/g12/HD12_CONTRACT.md)
## The unit's @2x sheet: the same frames in the same order, cell 2 fw x 2 fh, pivot doubled. Columns the models draw
## (the base frames and every ANIM12 frame, with the same pose, movement and flash scale the normal frame used) are
## rendered again from the model at twice the size with hi-def surface detail. Columns G7Anim derives in image space
## (walk_0..5, track_*, recoil, bank_*, damaged, pulse, burner) are derived again from the hi-def cells by the same
## operations with every pixel size doubled. Manifest: entry.hd = {k: 2, file, mask}; nothing else in it changes.
static func _hd(out: Dictionary, e: Array) -> void:
	var id := String(e[0])
	var sp: Dictionary = out.manifest.vehicles[id]
	var K := 2
	var fw := int(sp.fw) * K
	var fh := int(sp.fh) * K
	var o := Vector2(float(sp.pivot[0]) * K, float(sp.pivot[1]) * K)
	var frames: Array = sp.frames
	var base: Array = BASE[id]
	var n0 := int(N0[id])
	var g7: Array = frames.slice(base.size(), n0)
	HDK = float(K)
	var img := Image.create(fw * base.size(), fh * 8, false, Image.FORMAT_RGBA8)
	var msk := Image.create(fw * base.size(), fh * 8, false, Image.FORMAT_RGBA8)
	for k in 8:
		for i in base.size():
			var cv = P.Canvas.new(fw, fh)
			_draw(cv, e, k, String(base[i]), o)
			_hd_out(cv, id)
			img.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i(i * fw, k * fh))
			msk.blit_rect(cv.mask, Rect2i(0, 0, fw, fh), Vector2i(i * fw, k * fh))
	var cur: Array = base.duplicate()
	var walk: Array = []
	var rest: Array = []
	for nm in g7:
		(walk if V61.WALK.has(nm) else rest).append(nm)
	if not walk.is_empty():   # the ANIMA61 rig; its stretch is in pixels, so it doubles
		var poses := {}
		for nm in walk:
			var pz: Array = (G61.POSE[nm] as Array).duplicate()
			pz[5] = int(pz[5]) * K
			poses[nm] = pz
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
	var ni := Image.create(fw * frames.size(), fh * 8, false, Image.FORMAT_RGBA8)
	var nm2 := Image.create(fw * frames.size(), fh * 8, false, Image.FORMAT_RGBA8)
	ni.blit_rect(img, Rect2i(0, 0, fw * n0, fh * 8), Vector2i.ZERO)
	nm2.blit_rect(msk, Rect2i(0, 0, fw * n0, fh * 8), Vector2i.ZERO)
	for j in range(n0, frames.size()):
		var q: Array = POSE12["%s/%s" % [id, String(frames[j])]]
		for k in 8:
			var cv = P.Canvas.new(fw, fh)
			_draw12(cv, e, k, String(q[0]), float(q[1]), int(q[2]), float(q[3]), float(q[4]), o)
			_hd_out(cv, id)
			ni.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i(j * fw, k * fh))
			nm2.blit_rect(cv.mask, Rect2i(0, 0, fw, fh), Vector2i(j * fw, k * fh))
	HDK = 1.0
	var f := "units/%s@2x.png" % id
	var fm := "units/%s@2x_mask.png" % id
	out.images[f] = ni
	out.images[fm] = nm2
	sp["hd"] = {"k": K, "file": f, "mask": fm}
	print("G12_CATALOG hd %s cell=%dx%d frames=%d" % [id, fw, fh, frames.size()])


## MOTION12 spin layer: units/<id>_spin.png and _spin@2x.png, n phases of one seamless loop on the unit's own cell,
## pivot and facing rows. Each cell is the model drawn twice in its rest pose: once with every spinning part left out
## and once with only the parts drawn, at that phase, as motion-blurred blades (CM._sl). The pixels where the two
## differ are the part as seen in that facing, with whatever the body hides left out. Where the part lies over empty
## background, the cell is at least as opaque as the approved still rotor under it on the body sheet, so the still
## blades do not show through the moving ones.
static func _spin12(out: Dictionary, e: Array) -> void:
	var id := String(e[0])
	var sp: Dictionary = out.manifest.vehicles[id]
	var cfg: Array = SPIN12[id]
	var n := int(cfg[1])
	var frames: Array = sp.frames
	var ic := frames.find("idle")
	for K: int in [1, 2]:
		HDK = float(K)
		var fw := int(sp.fw) * K
		var fh := int(sp.fh) * K
		var o := Vector2(float(sp.pivot[0]) * K, float(sp.pivot[1]) * K)
		var sheet: Image = out.images[String(sp.file) if K == 1 else String(sp.hd.file)]
		var sw := sheet.get_width()
		var sd := sheet.get_data()
		var lay := Image.create(fw * n, fh * 8, false, Image.FORMAT_RGBA8)
		var ld := lay.get_data()
		var lw := fw * n
		for k in 8:
			var cb = P.Canvas.new(fw, fh)
			CM.A = {"set": "spinl", "t": 0.0, "n": 1, "amp": 0.0, "fx": 1.0, "spin": -1.0}
			_draw(cb, e, k, "idle", o)
			_hd_out(cb, id) if K == 2 else C.selout(cb)
			var bd: PackedByteArray = cb.img.get_data()
			for p in n:
				var ca = P.Canvas.new(fw, fh)
				CM.A = {"set": "spinl", "t": 0.0, "n": 1, "amp": 0.0, "fx": 1.0, "spin": float(p) / float(n)}
				_draw(ca, e, k, "idle", o)
				_hd_out(ca, id) if K == 2 else C.selout(ca)
				var ad: PackedByteArray = ca.img.get_data()
				for y in fh:
					for x in fw:
						var i := (y * fw + x) * 4
						if absi(ad[i] - bd[i]) + absi(ad[i + 1] - bd[i + 1]) + absi(ad[i + 2] - bd[i + 2]) + absi(ad[i + 3] - bd[i + 3]) <= 6:
							continue
						var j := ((k * fh + y) * lw + p * fw + x) * 4
						var si := ((k * fh + y) * sw + ic * fw + x) * 4
						var al: int = ad[i + 3]
						if bd[i + 3] < 128 and sd[si + 3] > al:
							al = sd[si + 3]
						ld[j] = ad[i]
						ld[j + 1] = ad[i + 1]
						ld[j + 2] = ad[i + 2]
						ld[j + 3] = al
		CM.A = {}
		var f := "units/%s_spin%s.png" % [id, "" if K == 1 else "@2x"]
		out.images[f] = Image.create_from_data(lw, fh * 8, false, Image.FORMAT_RGBA8, ld)
	HDK = 1.0
	var skip: Array = []
	for nm in ["landed", "parked", "bank_l", "bank_r"]:
		if frames.has(nm):
			skip.append(nm)
	sp["spin12"] = {"file": "units/%s_spin.png" % id, "hd_file": "units/%s_spin@2x.png" % id, "n": n, "part": String(cfg[0]),
		"hz": {"idle": float(cfg[2]), "move": float(cfg[3]), "work": float(cfg[3])}, "ramp_s": 0.6, "skip": skip}
	print("G12_CATALOG spin %s n=%d part=%s" % [id, n, String(cfg[0])])


## The sel-out outline of a hi-def cell: one hi-def pixel, two for the small drones (THICK).
static func _hd_out(cv, id: String) -> void:
	C.selout(cv)
	if THICK.has(id):
		C.selout(cv)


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
