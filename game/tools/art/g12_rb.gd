## REBUILD12 pipeline (docs/g12/REBUILD12_CONTRACT.md, lane rb_core). Builds the whole sprite entry of one rebuilt
## unit from a lane's model: every old frame of the baseline entry (same cell, pivot, frame names and order), the
## ANIM12 / MOTION12 columns after them, team mask, a real @2x sheet and mask (the model at twice the size), spin
## layers, muzzle points, `rebuilt12`. Eight facing rows always (owner, 2026-12-04, fact rb.rows8).
##
## Lane files are found at run time: every tools/art/g12_rb_*_models.gd (mesh models) and tools/art/g12_rb_inf.gd /
## g12_rb_crew.gd (figures). Each has `const UNITS := {id: {...}}`. A file that is missing or does not parse is
## skipped and named in the output.
##
## Used by tools/art/g12_rb_run.gd (scratch builds) and, for ids in LIVE, by tools/art/g12_fit.gd and g12_anim.gd.
##   build(id) -> {"ok", "err", "group", "sec", "entry", "images": {relative path: Image}, "log": [lines]}
##   put(out, id) -> bool: build(id) into a generator's out {images, manifest}; false (and nothing written) on error.
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")

## Ids built from their model by g12_fit.gd / g12_anim.gd (REBUILD12 integration, 2026-12-05: all 81).
const LIVE: Array = [
	# g12_fit vehicles (12)
	"a_g71_conductor", "a_laser_tank", "a_mlrs", "a_transport_gunship", "a_ugv", "cn_vanta_b", "g71_hunter_tank",
	"g71_robot_mule", "g71_ugv_mg", "g7_a_strike_drone", "g8_b_cargo_carrier", "m_colossus",
	# g12_fit infantry (19)
	"a_g71_mg_crew", "a_hmg_team", "b_at_rocket_team", "b_commander", "b_grenadiers", "x_ambush_cell",
	"x_anchor_tech", "x_broker", "x_cell_at", "x_cell_sapper", "x_death_assault", "x_ghost_infiltrator",
	"x_pmc_assault", "x_pmc_rifle", "x_pmc_sniper", "x_shadow_decoy", "x_shadow_pathfinder", "x_shadow_signal",
	"x_sleeper_cell",
	# g12_anim vehicles (24)
	"a_g71_maint_drone", "x_captured_tank", "x_exo_mule", "x_ghost_drone_carrier", "x_ghost_runner", "x_mini_sub",
	"x_patrol_boat", "x_patron_cas", "x_recon_drone", "x_recovery_truck", "x_refit_ifv", "x_river_ghost",
	"x_shock_drone", "x_shock_truck", "x_silent_rotor", "x_smuggler_boat", "x_stealth_apc", "x_stealth_drone",
	"x_stealth_transport", "x_technical_aa", "x_technical_mg", "x_technical_mortar", "x_technical_recoilless",
	"x_technical_rocket",
	# g10_coalition infantry (26)
	"x_anchor_medic", "x_backdoor_hacker", "x_cell_medic", "x_cell_rifle", "x_death_recon", "x_death_strike",
	"x_ghost_ace_01", "x_ghost_ace_02", "x_ghost_ace_03", "x_ghost_ace_04", "x_ghost_ace_05", "x_ghost_ace_06",
	"x_ghost_ace_07", "x_ghost_ace_08", "x_ghost_ace_09", "x_ghost_base", "x_ghost_judge", "x_ghost_mk1",
	"x_ghost_mk2", "x_ghost_mk3", "x_ghost_sergeant", "x_ghost_shade", "x_ghost_warden", "x_officer", "x_pmc_ew",
	"x_shadow_ew",
]

const BASE := "res://.plan/s12/base/"
const GROUPS := ["g12_fit", "g12_anim", "g10_coalition"]   # baseline snapshots searched in this order
## A unit whose baseline is in a group that is not itself rebuilt is written to another group: the 26 Shadow
## Coalition soldiers of g10_coalition (not in g12_fit) go to g12_fit, section infantry (g12_fit replaces older entries).
const OUT_GROUP := {"g10_coalition": "g12_fit"}
const ROWS := 8
const FLY := ["heli", "tilt", "quad", "fan", "prop", "jet"]
const SPIN_KINDS := {"heli": "rotor", "tilt": "rotor", "quad": "rotor", "fan": "fan", "prop": "prop"}
const LEGS := {"walker4": "mule", "walker2": "light", "walker6": "spider"}
const SPIN_N := 8
## Gaits (copied from tools/art/g12_roster_models_veh.gd GAIT12; a unit may give its own dict with the same keys).
## phase: swing start per leg; duty: share of the cycle a foot is down; lift (m); fx: rest foot along travel (m);
## side +1 left / -1 right; fore; turn: sweep of a step-turn (rad); load [sink m, roll rad, pitch rad]; win.
const GAITS := {
	"heavy": {"phase": [0.0, 0.25, 0.5, 0.75], "duty": 0.75, "lift": 0.6, "fx": [-3.5, 3.5, -3.5, 3.5], "side": [1, 1, -1, -1],
		"fore": [false, true, false, true], "turn": 0.2, "load": [0.07, 0.022, 0.012], "win": 0.3, "stride": 2.4},
	"mule": {"phase": [0.0, 0.25, 0.5, 0.75], "duty": 0.75, "lift": 0.22, "fx": [-0.8, 0.9, -0.8, 0.9], "side": [1, 1, -1, -1],
		"fore": [false, true, false, true], "turn": 0.3, "load": [0.035, 0.03, 0.02], "win": 0.3, "stride": 1.2},
	"dog": {"phase": [0.0, 0.25, 0.5, 0.75], "duty": 0.7, "lift": 0.1, "fx": [-0.28, 0.32, -0.28, 0.32], "side": [1, 1, -1, -1],
		"fore": [false, true, false, true], "turn": 0.45, "load": [0.02, 0.05, 0.04], "win": 0.3, "stride": 0.45},
	"spider": {"phase": [0.0, 0.5, 0.0, 0.5, 0.0, 0.5], "duty": 0.55, "lift": 0.16, "fx": [-0.798, 0.0, 0.798, -0.798, 0.0, 0.798],
		"side": [1, 1, 1, -1, -1, -1], "fore": [false, false, true, false, false, true], "turn": 0.4, "load": [0.02, 0.03, 0.02], "win": 0.25, "stride": 0.8},
	"light": {"phase": [0.0, 0.5], "duty": 0.6, "lift": 0.32, "fx": [0.15, 0.15], "side": [1, -1], "fore": [true, true],
		"turn": 0.5, "load": [0.07, 0.045, 0.02], "win": 0.35, "stride": 1.6}}
## fire12 key frames per weapon class (as tools/art/g12_roster.gd FIRE12): [rec, flash, body kick share, smoke].
const FIRE12 := {
	"cannon": [[1.0, 2.0, 0.5, 0.15], [0.8, 0.3, 1.0, 0.4], [0.25, 0.0, -0.3, 0.7], [0.0, 0.0, 0.04, 0.0]],
	"auto": [[1.0, 1.6, 0.6, 0.15], [0.3, 0.0, 1.0, 0.35], [1.0, 1.4, 0.7, 0.5], [0.2, 0.0, -0.3, 0.7], [0.0, 0.0, 0.04, 0.0]],
	"mg": [[1.0, 1.2, 0.5, 0.1], [0.25, 0.0, 0.8, 0.25], [1.0, 1.0, 0.6, 0.4], [0.15, 0.0, -0.25, 0.55], [0.0, 0.0, 0.03, 0.0]]}
const FIRE_CLASS := {"gun": "cannon", "rail": "cannon", "mortar": "cannon", "recoilless": "cannon", "rocket": "cannon",
	"hull": "cannon", "beam": "cannon", "ac": "auto", "auto": "auto", "mg": "mg"}
## anim61.kick12 (m) by weapon (tools/art/g12_anim.gd KICK12) and body pitch per shot (rad).
const KICK12 := {"gun": 0.25, "ac": 0.08, "mg": 0.03, "rocket": 0.06, "mortar": 0.12, "recoilless": 0.04, "beam": 0.02,
	"rail": 0.3, "hull": 0.05, "auto": 0.08}
const KICK_PITCH := {"gun": 0.03, "rail": 0.03, "mortar": 0.02, "recoilless": 0.015, "rocket": 0.012, "hull": 0.012,
	"beam": 0.005, "ac": 0.015, "auto": 0.015, "mg": 0.01}
const SPIN_HZ := {"rotor": {"idle": 24.0, "move": 28.0, "work": 28.0}, "prop": {"idle": 20.0, "move": 26.0, "work": 26.0},
	"fan": {"idle": 12.0, "move": 16.0, "work": 16.0}, "cutter": {"idle": 4.0, "move": 8.0, "work": 16.0}}
const SPIN_RAMP := {"rotor": 3.0, "prop": 0.4, "fan": 0.8, "cutter": 1.5}
## Soldier frames the ANIM12 sets need, added after the old columns when the baseline lacks them (as
## tools/art/g12_fit_figures.gd NEW12; Shadow Coalition sheets also get each with "_nvg_down").
const NEW12 := ["walk_0", "walk_1", "walk_2", "walk_3", "walk_4", "walk_5", "run_1", "run_2", "run_4", "run_5",
	"idle_0", "idle_1", "fire_s", "reload_0", "reload_1", "throw_0", "throw_1", "crawl_0", "crawl_1"]
const C_FLASH := Color8(255, 250, 214)
const C_FIRE := Color8(255, 172, 62)
const C_SMOKE := Color8(150, 150, 142)
const FIT_PAD := 48
const GROW_PAD := 128   # canvas margin (px at 1x) when a larger cell is measured (UNITS "cell")
const CELL_PAD := 3     # empty px kept around the measured pictures in a larger cell

static var _libs := {}      # id -> {"lib": Script, "u": Dictionary, "file": String}
static var _loaded := false
static var load_log: Array = []


# ------------------------------------------------------------------ lane files and the baseline
static func libs() -> Dictionary:
	if _loaded:
		return _libs
	_loaded = true
	var d := DirAccess.open("res://tools/art")
	var names: Array = []
	if d != null:
		for f in d.get_files():
			var s := String(f)
			if s.begins_with("g12_rb_") and s.ends_with(".gd") and (s.ends_with("_models.gd") or s == "g12_rb_inf.gd" or s == "g12_rb_crew.gd"):
				names.append(s)
	names.sort()
	for s in names:
		var path := "res://tools/art/" + String(s)
		var scr = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REUSE)
		if scr == null or not (scr is GDScript) or not (scr as GDScript).can_instantiate():
			load_log.append("RB_LIB skip %s (does not load or parse)" % s)
			continue
		var cm: Dictionary = (scr as GDScript).get_script_constant_map()
		if not (cm.get("UNITS") is Dictionary):
			load_log.append("RB_LIB skip %s (no const UNITS)" % s)
			continue
		var n := 0
		for id in cm.UNITS:
			_libs[String(id)] = {"lib": scr, "u": cm.UNITS[id], "file": path}
			n += 1
		load_log.append("RB_LIB %s units=%d" % [s, n])
	for line in load_log:
		print(line)
	return _libs


## The baseline of the rebuilt units lives in the TRACKED file SNAP (tools/art/g12_rb_base.json), written by
## `g12_rb_run.gd -- --snapshot` from the scratch snapshot .plan/s12/base/<group>/: per id {group, sec, entry (the whole
## old manifest entry), used: {frame: [8 rects [x, y, w, h] of the old picture's opaque pixels, one per new row]}}.
## build() / put() read only SNAP; old PNGs are read only by the run tool (strips, and --snapshot itself).
const SNAP := "res://tools/art/g12_rb_base.json"
static var _snap = null
static var _bman := {}


static func _snapshot() -> Dictionary:
	if _snap == null:
		var v = JSON.parse_string(FileAccess.get_file_as_string(SNAP)) if FileAccess.file_exists(SNAP) else null
		_snap = v if v is Dictionary else {}
	return (_snap as Dictionary).get("units", {})


## The baseline of `id` from SNAP: {group, sec, sp, used, dir} or {}. dir = the .plan snapshot folder (strips only).
static func base(id: String) -> Dictionary:
	var u = _snapshot().get(id)
	if not (u is Dictionary):
		return {}
	return {"group": String(u.group), "sec": String(u.sec), "sp": (u.entry as Dictionary).duplicate(true),
		"used": u.get("used", {}), "dir": ProjectSettings.globalize_path(BASE + String(u.group) + "/")}


## The baseline of `id` read from the scratch snapshot .plan/s12/base/ (only for --snapshot and strips).
static func base_plan(id: String) -> Dictionary:
	for g in GROUPS:
		var dir := ProjectSettings.globalize_path(BASE + String(g) + "/")
		if not _bman.has(g):
			_bman[g] = JSON.parse_string(FileAccess.get_file_as_string(dir + "manifest.json")) if FileAccess.file_exists(dir + "manifest.json") else null
		var man = _bman[g]
		if not (man is Dictionary):
			continue
		for sec in ["vehicles", "infantry"]:
			var dd = man.get(sec)
			if dd is Dictionary and (dd as Dictionary).has(id):
				return {"group": g, "sec": sec, "sp": (dd[id] as Dictionary).duplicate(true), "dir": dir}
	return {}


## Ids SNAP must hold: every lane's UNITS id plus the g10_coalition soldiers that are not in g12_fit.
static func snapshot_ids() -> Array:
	var ids: Array = libs().keys()
	var gc = JSON.parse_string(FileAccess.get_file_as_string(BASE + "g10_coalition/manifest.json"))
	var gf = JSON.parse_string(FileAccess.get_file_as_string(BASE + "g12_fit/manifest.json"))
	if gc is Dictionary and gf is Dictionary:
		for id in (gc.get("infantry", {}) as Dictionary):
			if not (gf.get("infantry", {}) as Dictionary).has(id) and not (gf.get("vehicles", {}) as Dictionary).has(id):
				ids.append(String(id))
	var out: Array = []
	for id in ids:
		if not out.has(String(id)):
			out.append(String(id))
	out.sort()
	return out


## Writes SNAP from .plan/s12/base/. Returns [written, missing ids].
static func write_snapshot() -> Array:
	var units := {}
	var missing: Array = []
	for id in snapshot_ids():
		var b := base_plan(String(id))
		if b.is_empty():
			missing.append(id)
			continue
		var sp: Dictionary = b.sp
		var used := {}
		var fr: Array = sp.frames
		for nm in ["idle", String(fr[0])]:
			if used.has(nm) or not fr.has(nm):
				continue
			var rs: Array = []
			for r in ROWS:
				var oc := old_cell(b, nm, r)
				var ur := oc.get_used_rect() if oc != null else Rect2i()
				rs.append([ur.position.x, ur.position.y, ur.size.x, ur.size.y])
			used[nm] = rs
		units[id] = {"group": b.group, "sec": b.sec, "entry": sp, "used": used}
	var doc := {"_note": "REBUILD12 baseline of the rebuilt units (tools/art/g12_rb.gd reads only this). Written by g12_rb_run.gd -- --snapshot from .plan/s12/base/ (pre-ANIM12 snapshot of g12_fit, g12_anim, g10_coalition). Do not edit by hand.",
		"units": units}
	var f := FileAccess.open(SNAP, FileAccess.WRITE)
	f.store_string(JSON.stringify(doc, "	", false, true) + "
")
	f.close()
	_snap = null
	return [units.size(), missing]


## Old picture's opaque rect for new row r (from SNAP); Rect2i() when the frame was not snapshotted.
static func old_rect(b: Dictionary, frame: String, r: int) -> Rect2i:
	var rs = (b.get("used", {}) as Dictionary).get(frame)
	if not (rs is Array) or r >= (rs as Array).size():
		return Rect2i()
	var q: Array = rs[r]
	return Rect2i(int(q[0]), int(q[1]), int(q[2]), int(q[3]))


static func _img(path: String) -> Image:
	var p := path
	if p.begins_with("res://"):
		p = ProjectSettings.globalize_path(p)
	var im := Image.load_from_file(p)
	if im != null and im.get_format() != Image.FORMAT_RGBA8:
		im.convert(Image.FORMAT_RGBA8)
	return im


## Old picture cell of baseline row q for new row r (four-row sheets: row ((r+1)>>1)&3 served heading r).
static func old_cell(b: Dictionary, frame: String, r: int) -> Image:
	var sp: Dictionary = b.sp
	var im := _img(String(b.dir) + String(sp.file))
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var c := (sp.frames as Array).find(frame)
	if im == null or c < 0:
		return null
	var q := r if int(sp.get("facings", 8)) == 8 else (((r + 1) >> 1) & 3)
	return im.get_region(Rect2i(c * fw, q * fh, fw, fh))


# ------------------------------------------------------------------ entry points
static func put(out: Dictionary, id: String) -> bool:
	var res := build(id)
	for line in res.log:
		print(line)
	if not bool(res.ok):
		push_error("RB %s: %s" % [id, String(res.err)])
		return false
	for f in res.images:
		out.images[f] = res.images[f]
	var man: Dictionary = out.manifest
	if not (man.get(res.sec) is Dictionary):
		man[res.sec] = {}
	man[res.sec][id] = res.entry
	var e: Dictionary = res.entry
	C.icon(out, id, res.images[String(e.file)], int(e.fw), int(e.fh), 1)
	return true


## LIVE ids that `group`'s generator does not list itself (baseline in another group, OUT_GROUP sends them here):
## g12_fit.gd must put these after its own lists, e.g. `for id in RB.extra_ids("g12_fit"): RB.put(out, id)`.
static func extra_ids(group: String) -> Array:
	var ids: Array = []
	for id in LIVE:
		var b := base(String(id))
		if not b.is_empty() and OUT_GROUP.has(b.group) and String(OUT_GROUP[b.group]) == group:
			ids.append(String(id))
	return ids


static func build(id: String) -> Dictionary:
	var res := {"ok": false, "err": "", "group": "", "sec": "", "entry": {}, "images": {}, "log": []}
	var b := base(id)
	if b.is_empty():
		res.err = "not in the baseline (.plan/s12/base/g12_fit or g12_anim)"
		return res
	var lb: Dictionary = libs().get(id, {})
	if lb.is_empty():
		res.err = "no lane file has it in UNITS"
		return res
	res.group = String(OUT_GROUP.get(b.group, b.group))
	res.sec = b.sec
	var u: Dictionary = lb.u
	if bool(u.get("figure", false)):
		_figure(res, id, b, lb)
	else:
		_mesh(res, id, b, lb)
	return res


# ------------------------------------------------------------------ mesh mode
## Context of one unit while it is drawn.
static func _ctx(id: String, b: Dictionary, lb: Dictionary) -> Dictionary:
	var u: Dictionary = lb.u
	var sp: Dictionary = b.sp
	var kind := String(u.get("kind", "track"))
	var wpn := String(u.get("weapon", "none"))
	var armed := wpn != "none" and u.get("muzzle") is Vector3
	var g := {}
	if LEGS.has(kind):
		var gv = u.get("gait", LEGS[kind])
		g = (GAITS[String(gv)] as Dictionary).duplicate(true) if gv is String else (gv as Dictionary).duplicate(true)
	# Shadow Coalition aircraft (g12_anim kind air) carried their ground shadow inside the old cell and have no shadow
	# sheet: the pipeline draws it in the cell (straight below, as _air_shadow does) and marks the entry air.
	# A unit may ask for a ground shadow sheet instead (UNITS "shadow_sheet": true): the game lifts every aircraft off
	# the ground and draws its shadow there, so a shadow inside the cell is lifted with the sprite and hangs in the
	# air above the game's own shadow (seen in the running game, 2026-12-05).
	var fly := FLY.has(kind)
	var s_out := fly and bool(u.get("shadow_sheet", false))
	var s_in := fly and not s_out and bool(u.get("shadow_in_cell", not sp.has("shadow_sheet") and not sp.has("shadow")
		and String((sp.get("g12_anim", {}) as Dictionary).get("kind", "")) == "air"))
	return {"id": id, "lib": lb.lib, "fn": String(u.get("fn", "")), "u": u, "kind": kind, "wpn": wpn, "armed": armed,
		"shadow_in": s_in, "shadow_out": s_out, "fly": fly, "legs": LEGS.has(kind), "gait": g, "scale": float(u.get("scale", 1.0)),
		"fw": int(sp.fw), "fh": int(sp.fh), "piv": Vector2(float(sp.pivot[0]), float(sp.pivot[1])), "off": Vector2.ZERO,
		"seed": 300 + absi(id.hash()) % 97, "rec_m": float(u.get("rec_m", 0.0)),
		"file": String(lb.file).get_file()}


## tools/art/g12_fit_models.gd (the g12_fit equipment: FM.fit(id, S, T)), loaded when a unit asks for it
## (UNITS "fitting": true), so this file does not depend on it.
static func fitting_lib() -> Script:
	return load("res://tools/art/g12_fit_models.gd")


## The fitting alone at row r, density hk, origin o, on a w x h canvas (figures: laid over the figure frame).
static func fitting_cv(id: String, r: int, hk: float, w: int, h: int, o: Vector2):
	var cv = P.Canvas.new(w, h)
	var S: Array = []
	var T := M.pose(o, V7.row_yaw(r))
	fitting_lib().call("fit", id, S, T)
	if hk != 1.0:
		_scale(S, hk)
	M.render_z(cv, S, o, 300 + r)
	return cv


## The model built for pose a at facing row r, density hk (1 or 2), drawing origin o. Returns [S, T, k].
## The pipeline applies the body keys itself: lift (m), pitch, roll, yaw (rad). Models never apply them.
static func _scene(ctx: Dictionary, r: int, a: Dictionary, hk: float, o: Vector2) -> Array:
	var aa := a.duplicate()
	aa["hk"] = hk
	aa["id"] = ctx.id
	if ctx.legs:
		aa["gait_def"] = ctx.gait
	var T := M.pose(o, V7.row_yaw(r) + float(a.get("yaw", 0.0)), Vector3(0, 0, float(a.get("lift", 0.0))),
		float(a.get("pitch", 0.0)), float(a.get("roll", 0.0)))
	var k := hk * float(ctx.scale)
	var S: Array = []
	if k == 1.0:
		(ctx.lib as Script).call(String(ctx.fn), S, T, aa)
	else:
		var S2: Array = []
		(ctx.lib as Script).call(String(ctx.fn), S2, T, aa)
		_scale(S2, k)
		S = S2
	if bool((ctx.u as Dictionary).get("fitting", false)) and not bool(a.get("spin_only", false)):
		var SF: Array = []
		fitting_lib().call("fit", String(ctx.id), SF, T)   # the unit's g12_fit equipment, true scale
		if hk != 1.0:
			_scale(SF, hk)
		S.append_array(SF)
	return [S, T, k]


## Every face and decal of a built model scaled k times about the ground origin (as g12_catalog_models.gd _place).
static func _scale(S: Array, k: float) -> void:
	for p in S:
		p.sum = p.sum * k
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = w[i] * k
			fc.w = w
			fc.c = fc.c * k
		for d in p.dec:
			if d.has("a"):
				d.a = d.a * k
			if d.has("b"):
				d.b = d.b * k
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = dw[i] * k
				d.w = dw


## One finished cell: model, ground shadow (not for flying kinds), muzzle flash and smoke, selection outline.
static func _cell(ctx: Dictionary, r: int, a: Dictionary, hk: float, w := 0, h := 0, o0 := Vector2(-1, -1), fx := true, sel := true):
	if w == 0:
		w = int(ctx.fw * hk)
		h = int(ctx.fh * hk)
	var o: Vector2 = ((ctx.piv as Vector2) + (ctx.off as Vector2)) * hk if o0.x < 0 else o0
	var cv = P.Canvas.new(w, h)
	var sc := _scene(ctx, r, a, hk, o)
	var S: Array = sc[0]
	if not bool(a.get("no_shadow", false)):
		if not bool(ctx.fly):
			M.shadow(cv, S, o)
		elif bool(ctx.shadow_in):
			M.shadow(cv, S, o, M.SHADOW.a, Vector2.ZERO)
	M.render_z(cv, S, o, int(ctx.seed))
	if fx and bool(ctx.armed) and not bool((ctx.u as Dictionary).get("own_fx", false)):
		_fx(ctx, cv, sc[1], float(sc[2]), a, hk, o)
	if sel:
		C.selout(cv)
		if hk >= 2.0:
			C.selout(cv)
	return cv


## Screen point of a model point (metres) for pose T scaled k, drawing origin o.
static func _pt(T: Dictionary, k: float, o: Vector2, p: Vector3) -> Vector2:
	return M.scr_w(o, M.wm(T, p) * k)


## Muzzle flash (a.flash 0..2) and smoke (a.smoke 0..1) at the projected muzzle point, in front of the barrel.
static func _fx(ctx: Dictionary, cv, T: Dictionary, k: float, a: Dictionary, hk: float, o: Vector2) -> void:
	var fl := float(a.get("flash", 0.0))
	var sm := float(a.get("smoke", 0.0))
	if fl <= 0.0 and sm <= 0.0:
		return
	var mz3: Vector3 = ctx.u.muzzle - Vector3(float(a.get("rec", 0.0)) * float(ctx.rec_m), 0, 0)
	var mz := _pt(T, k, o, mz3)
	var dv := _pt(T, k, o, mz3 + Vector3(0.5, 0, 0)) - mz
	dv = dv.normalized() if dv.length() > 0.01 else Vector2(0, -1)
	var img: Image = cv.img
	var msk: Image = cv.mask
	if sm > 0.0:
		for j in 3:
			var c := mz + dv * (0.8 + 1.0 * j) * hk + Vector2(0, -(1.0 + 2.0 * j) * (0.4 + sm) * hk)
			_disc(img, msk, c, (0.8 + 0.5 * j) * hk * (0.5 + sm), Color(C_SMOKE.r, C_SMOKE.g, C_SMOKE.b, 0.8 - 0.15 * j), Color(0, 0, 0, 0))
	if fl > 0.0:
		var c := mz + dv * (0.6 + 0.6 * fl) * hk
		_disc(img, msk, c, (0.7 + 0.6 * fl) * hk, C_FIRE, C_FLASH)


static func _disc(img: Image, msk: Image, c: Vector2, rr: float, col: Color, core: Color) -> void:
	var x0 := int(floor(c.x - rr))
	var y0 := int(floor(c.y - rr))
	for y in range(y0, int(ceil(c.y + rr)) + 1):
		for x in range(x0, int(ceil(c.x + rr)) + 1):
			if x < 2 or y < 2 or x >= img.get_width() - 2 or y >= img.get_height() - 2:   # effects (and their outline) never reach the cell edge
				continue
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d > rr:
				continue
			var cc := core if core.a > 0.0 and d < rr * 0.55 else col
			if cc.a >= 0.99:
				img.set_pixel(x, y, cc)
			else:
				img.set_pixel(x, y, img.get_pixel(x, y).blend(cc))
			msk.set_pixel(x, y, Color(0, 0, 0, 0))


## Shift of the drawing origin (px at 1x) that puts the model's idle picture where the old idle picture stood:
## the median over the rows of the centre difference and of the ground-line difference (centre for flying kinds).
static func _fit(ctx: Dictionary, b: Dictionary, idle_pose: Dictionary) -> Dictionary:
	var u: Dictionary = ctx.u
	var fw: int = ctx.fw
	var fh: int = ctx.fh
	var dxs: Array = []
	var dys: Array = []
	var ratios: Array = []
	var fp := GROW_PAD if u.has("cell") else FIT_PAD   # a unit that asks for a larger cell may be far wider than the old one
	for r in ROWS:
		var ob := old_rect(b, "idle", r)
		var cv = _cell(ctx, r, idle_pose, 1.0, fw + 2 * fp, fh + 2 * fp, ctx.piv + Vector2(fp, fp), false)
		var nb: Rect2i = (cv.img as Image).get_used_rect()
		if nb.size.x == 0:
			continue
		if ob.size.x == 0:
			continue
		nb.position -= Vector2i(fp, fp)
		dxs.append((ob.position.x + ob.size.x * 0.5) - (nb.position.x + nb.size.x * 0.5))
		if bool(ctx.fly):
			dys.append((ob.position.y + ob.size.y * 0.5) - (nb.position.y + nb.size.y * 0.5))
		else:
			dys.append(float(ob.end.y - nb.end.y))
		ratios.append([float(nb.size.x) / ob.size.x, float(nb.size.y) / ob.size.y])
	var off := Vector2.ZERO
	if u.get("off") is Array:
		off = Vector2(float(u.off[0]), float(u.off[1]))
	elif bool(u.get("fit", true)) and not dxs.is_empty():
		dxs.sort()
		dys.sort()
		off = Vector2(roundf(float(dxs[dxs.size() / 2])), roundf(float(dys[dys.size() / 2])))
	return {"off": off, "ratios": ratios}


## Pose of one old frame: the default table, then the unit's own `frames` table on top.
static func old_pose(ctx: Dictionary, nm: String, cyc: float) -> Dictionary:
	var a := {}
	var fly: bool = ctx.fly
	var kick := float(KICK_PITCH.get(String(ctx.wpn), 0.01))
	match nm:
		"idle":
			pass
		"move":
			a = {"move": 1.0, "D": 0.0, "t": 0.0, "lift": 0.02} if not fly else {"move": 1.0, "rot": 0.25, "pitch": 0.06, "t": 0.0}
		"track_1", "track_2":
			var i := 1 if nm == "track_1" else 2
			a = {"move": 1.0, "D": cyc * i / 3.0, "t": i / 3.0, "lift": 0.03 if i == 2 else 0.0, "pitch": 0.012 if i == 1 else 0.0}
		"move_b":
			a = {"move": 1.0, "rot": 0.75, "pitch": 0.06, "lift": 0.04, "t": 0.5}
		"idle_b":
			a = {"rot": 0.5, "lift": 0.04, "t": 0.5}
		"flight":
			a = {"move": 1.0, "rot": 0.25, "pitch": 0.06, "t": 0.25}
		"dive":
			a = {"move": 1.0, "rot": 0.5, "pitch": 0.35}
		"fire":
			a = {"fire": 0.1, "rec": 0.5, "flash": 1.0, "smoke": 0.1}
		"recoil":
			a = {"fire": 0.4, "rec": 1.0, "smoke": 0.4, "pitch": kick}
		"damaged":
			a = {"damaged": 1.0}
		"hit":
			a = {"damaged": 0.5, "pitch": 0.08, "roll": 0.1}
		"bank_l", "bank_r":
			var s := 1.0 if nm == "bank_l" else -1.0
			a = {"turn": s, "steer": s, "roll": (-0.3 if fly else -0.08) * s, "move": 1.0}
		"landed":
			a = {"landed": 1.0}
		"parked":
			a = {"landed": 1.0, "parked": 1.0}
		"unload", "release":
			a = {"bay": 1.0}
		"trail":
			a = {"move": 1.0, "smoke": 0.0, "trail": 1.0}
		"walk_a", "walk_b":
			a = {"gait": 0.25 if nm == "walk_a" else 0.75}
		_:
			if nm.begins_with("walk_") and nm.substr(5).is_valid_int():
				a = {"gait": float(int(nm.substr(5))) / 6.0}
	if a.has("gait"):
		a["move"] = 1.0
		a["stride"] = cyc
		a["D"] = float(a.gait) * cyc
	var fr = (ctx.u as Dictionary).get("frames", {})
	if fr is Dictionary and (fr as Dictionary).has(nm):
		a.merge(fr[nm], true)
	return _gait_body(ctx, a)


## Most frames a unit may add per set, by cell width (tools/art/g12_roster.gd _budget).
static func budget(fw: int) -> Array:
	if fw <= 70:
		return [4, 8, 4, 3]
	if fw <= 135:
		return [3, 6, 3, 3]
	return [3, 4, 3, 2]


## Metres per move12 cycle and the MOTION12 record: [cycle m, motion12 dict without kinds' extra data].
## The cycle is in the model's own metres (the D the model is posed with: wheels turn by D / r, links move by D).
## The record is in metres as drawn: a unit drawn `scale` times its model (UNITS "scale") has wheels, links and a
## stride `scale` times as long on the screen, so it travels cycle * scale per cycle (rbfix12, 2026-12-06: before,
## a truck at 0.82 turned its wheels by the unscaled distance and slid; move12_tile in _mesh uses the same length).
static func motion(ctx: Dictionary, nmv: int) -> Array:
	var u: Dictionary = ctx.u
	var kind := String(ctx.kind)
	var sc := float(ctx.scale)
	var m := {}
	var cyc := 4.0
	match kind:
		"track":
			var pitch := float(u.get("pitch_m", 0.16))
			var links := maxi(1, int(round(float(u.get("cycle_m", 0.64)) / pitch)))
			cyc = pitch * links
			m = {"kinds": ["tracked"], "track": {"pitch_m": snappedf(pitch * sc, 0.0001), "links_per_cycle": links}}
		"wheel":
			var wr := float(u.get("wheel_r", 0.45))
			var sym := int(u.get("wheel_sym", 2))
			cyc = TAU * wr / sym
			m = {"kinds": ["wheeled"], "roll": {"wheel_r_m": snappedf(wr * sc, 0.0001), "deg_per_frame": snappedf(360.0 / sym / nmv, 0.0001), "sym": sym}}
		"walker4", "walker2", "walker6":
			cyc = float(u.get("stride_m", ctx.gait.get("stride", 1.2)))
			var gd := gait_data(ctx.gait, nmv, cyc)
			if sc != 1.0:
				gd.stride_m = snappedf(cyc * sc, 0.0001)
				for fx in gd.feet_x:
					for l in (fx as Array).size():
						fx[l] = snappedf(float(fx[l]) * sc, 0.0001)
				for fz in gd.feet_z:
					for l in (fz as Array).size():
						fz[l] = snappedf(float(fz[l]) * sc, 0.0001)
			m = {"kinds": ["walker"], "gait": gd}
		"heli", "tilt", "quad", "fan", "prop":
			m = {"kinds": ["spin"]}
		"jet":
			m = {"kinds": ["jet"]}
		"hover":
			m = {"kinds": ["hover"]}
		_:
			m = {"kinds": ["static"]}
	if u.get("spin") is Dictionary and not (m.kinds as Array).has("spin"):
		(m.kinds as Array).append("spin")
	if sc != 1.0:
		m["drawn_scale"] = sc
	m["from"] = "model: %s::%s (tools/art/g12_rb.gd)" % [String(ctx.file), String(ctx.fn)]
	return [cyc, m]


## Hull rock of a tracked unit in move12 (rbfix12, 2026-12-06; MOTION12 "the hull rides on its suspension"): the
## hull end moves ROCK_PX px at 1x at the peak (it was 1 px or less). Peak hull pitch for the unit: the end
## displacement less the bounce (ROCK_BOUNCE m), over the hull's half length as drawn (its rear overhang, so the
## gun does not count). Models apply the pose keys hp (hull pitch, rad), hr (hull roll, rad) and hb (bounce, model
## metres): on the suspension (g12_rb_armor_models.gd::_hull) or, without one, about the track end that stays on
## the ground (g12_rb_core_models.gd). The whole-body pitch and lift stay at zero, so the tracks keep the ground.
const ROCK_PX := 2.4
const ROCK_BOUNCE := 0.07
const ROCK_ROLL := 0.012


static func rock_amp(ctx: Dictionary) -> float:
	var S: Array = _scene(ctx, 0, {}, 1.0, Vector2.ZERO)[0]   # row 0: yaw 0, so world x is the model's x, drawn metres
	var lo := 0.0
	for p in S:
		for fc in p.f:
			for v: Vector3 in fc.w:
				lo = minf(lo, v.x)
	var hl := maxf(0.8, -lo)
	var rk := float((ctx.u as Dictionary).get("rock", 1.0))   # a model whose pivot is the far track end needs less
	return clampf((ROCK_PX / 9.8 - ROCK_BOUNCE) / hl * rk, 0.01, 0.12)


## The ANIM12 / MOTION12 frames: {set: [[name, pose], ...]} (mirrors tools/art/g12_roster.gd _plan).
static func plan(ctx: Dictionary, nb: Array, cyc: float, turns: bool) -> Dictionary:
	var fly: bool = ctx.fly
	var legs: bool = ctx.legs
	var kind := String(ctx.kind)
	var boat := kind == "boat" or kind == "sub"
	var p := {}
	var idle: Array = [["idle", {}]]
	for i in range(1, int(nb[0])):
		var w := TAU * float(i) / float(nb[0])
		var a := {"idle": 1.0, "sway": sin(w), "scan": 0.16 * sin(w), "exh": float(i) / float(int(nb[0]) - 1), "t": float(i) / float(nb[0])}
		if legs:
			a["shift"] = sin(w)
		if fly:
			a["rot"] = float(i) / float(nb[0])
			a["lift"] = 0.05 * sin(w)
		if boat:
			a["roll"] = 0.02 * sin(w)
			a["pitch"] = 0.01 * cos(w)
		idle.append(["idle12_%d" % i, a])
	p["idle12"] = idle
	var nmv := int(nb[1])
	var mv: Array = []
	for i in nmv:
		var t := float(i) / float(nmv)
		var a := {"move": 1.0, "t": t, "D": t * cyc, "cyc": cyc, "exh": fposmod(t * 2.0, 1.0), "sway": -0.7 + 0.3 * sin(TAU * t)}
		if legs:
			a["gait"] = (float(i) + 0.5) / float(nmv)
			a["stride"] = cyc
			a["D"] = float(a.gait) * cyc
		elif fly:
			a["rot"] = t
			a["pitch"] = 0.07 if kind == "heli" or kind == "tilt" else (0.06 if kind == "quad" or kind == "fan" else 0.0)
			a["roll"] = 0.035 * sin(TAU * t)
			a["lift"] = 0.05 * cos(TAU * t)
		elif boat:
			a["wake"] = 1.0
			a["pitch"] = 0.02 * sin(TAU * t)
			a["roll"] = 0.015 * sin(TAU * t + 1.3)
		elif kind == "track":
			# the hull rocks on its suspension (see rock_amp): nose up, then down, with a bounce in step and a little
			# roll; the tracks stay on the ground
			var ra := float(ctx.get("rock", 0.0))
			a["bump"] = 0.05
			a["hp"] = ra * sin(TAU * t)
			a["hb"] = ROCK_BOUNCE / float(ctx.scale) * sin(TAU * t)
			a["hr"] = ROCK_ROLL * sin(TAU * t + 1.3)
		else:
			a["bump"] = 0.05
			a["pitch"] = 0.01 * sin(TAU * t)
			a["lift"] = 0.03 * sin(2.0 * TAU * t)
			a["roll"] = 0.008 * sin(TAU * t + 1.3)
		mv.append(["move12_%d" % i, a])
	p["move12"] = mv
	if bool(ctx.armed):
		var fk: Array = FIRE12[String(FIRE_CLASS.get(String(ctx.wpn), "cannon"))]
		var kp := float((ctx.u as Dictionary).get("kick_pitch", KICK_PITCH.get(String(ctx.wpn), 0.01)))
		var fr: Array = []
		for i in fk.size():
			var e: Array = fk[i]
			var a := {"rec": e[0], "flash": e[1], "smoke": e[3], "kick": e[2], "fire": float(i) / float(fk.size()), "sway": 0.9 * float(e[2]),
				"pitch": kp * float(e[2])}
			if fly:
				a["rot"] = 0.1 + 0.2 * i
			else:
				a["lift"] = -absf(kp) * 1.5 * maxf(0.0, float(e[2]))
			fr.append(["fire12_%d" % i, a])
		p["fire12"] = fr
		var rl: Array = []
		var n := maxi(2, int(nb[3]))
		for i in n:
			var ld := (float(i) + 0.75) / (float(n) + 0.5)
			var a := {"ld": ld, "elev": 0.4 * sin(PI * sqrt(ld)), "reload": 1.0}
			if fly:
				a["rot"] = 0.5 + 0.25 * i
			rl.append(["reload12_%d" % i, a])
		p["reload12"] = rl
	if turns:
		for e: Array in [["turn_l12", 1.0], ["turn_r12", -1.0]]:
			var s: float = e[1]
			var a := {"turn": s, "steer": 0.38 * s, "roll": 0.05 * s, "yaw": 0.06 * s, "D": cyc * 0.5, "cyc": cyc, "t": 0.5, "move": 1.0}
			if legs:
				a["gait"] = 0.25
				a["stride"] = cyc
				a["yaw"] = 0.07 * s
				a["roll"] = 0.04 * s
			elif fly:
				a["roll"] = -0.25 * s
				a["rot"] = 0.5
			p[e[0]] = [[e[0], a]]
	if legs:
		for e: Array in [["turnstep12_l", 1.0], ["turnstep12_r", -1.0]]:
			var ts: Array = []
			for i in 4:
				ts.append(["%s_%d" % [e[0], i], {"tstep": (float(i) + 0.5) / 4.0, "turn_s": e[1], "stride": cyc, "D": 0.0}])
			p[e[0]] = ts
	for k in p:
		for fr in p[k]:
			fr[1] = _gait_body(ctx, fr[1])
	return p


# ------------------------------------------------------------------ gaits (for lane models: RB.foot(a, l, f0))
## Foot offset at cycle time t: swing from s for 1 - duty on a smooth arc, then planted, going back at body speed.
static func gait_foot(t: float, s: float, duty: float, stride: float, lift: float) -> Vector3:
	var tau := fposmod(t - s, 1.0)
	var sw := 1.0 - duty
	var ln := stride * duty
	if tau < sw:
		var u := tau / sw
		var e := u * u * (3.0 - 2.0 * u)
		return Vector3(ln * (-0.5 + e), 0, lift * sin(PI * u))
	return Vector3(ln * (0.5 - (tau - sw) / duty), 0, 0)


## Posed foot of leg l from its rest point f0 (model metres), for the pose a the pipeline passes: walking
## (a.gait, a.stride), stepping round on the spot (a.tstep, a.turn_s), otherwise f0.
static func foot(a: Dictionary, l: int, f0: Vector3) -> Vector3:
	var g = a.get("gait_def")
	if not (g is Dictionary):
		return f0
	if a.has("tstep"):
		var o := gait_foot(float(a.tstep), float(g.phase[l]), float(g.duty), float(g.turn) / float(g.duty), float(g.lift) * 0.8)
		var w := float(a.get("turn_s", 1.0)) * o.x
		return Vector3(f0.x * cos(w) - f0.y * sin(w), f0.x * sin(w) + f0.y * cos(w), f0.z + o.z)
	if a.has("gait"):
		return f0 + gait_foot(float(a.gait), float(g.phase[l]), float(g.duty), float(a.get("stride", g.get("stride", 1.0))), float(g.lift))
	return f0


## The body's answer to the legs (sink as a foot takes the weight, roll to the carrying side, nose dip on a fore
## plant), added to the pose's lift / roll / pitch. Non-walkers and poses without gait / tstep pass through.
static func _gait_body(ctx: Dictionary, a: Dictionary) -> Dictionary:
	if not bool(ctx.legs) or bool(a.get("_body", false)):
		return a
	var key := "gait" if a.has("gait") else ("tstep" if a.has("tstep") else "")
	if key == "":
		return a
	var g: Dictionary = ctx.gait
	var t := float(a[key])
	var duty := float(g.duty)
	var sw := 1.0 - duty
	var win := float(g.win)
	var sink := 0.0
	var roll := 0.0
	var pitch := 0.0
	for l in (g.phase as Array).size():
		var tau := fposmod(t - float(g.phase[l]), 1.0)
		if tau < sw:
			roll += float(g.side[l]) * sin(PI * tau / sw)
		else:
			var v := (tau - sw) / duty
			if v < win:
				var im := sin(PI * v / win)
				sink += im
				pitch += (-1.0 if bool(g.fore[l]) else 0.5) * im
	var ld: Array = g.load
	var b := a.duplicate()
	b["lift"] = float(a.get("lift", 0.0)) - float(ld[0]) * sink
	b["roll"] = float(a.get("roll", 0.0)) + float(ld[1]) * roll
	b["pitch"] = float(a.get("pitch", 0.0)) + float(ld[2]) * pitch
	b["_body"] = true
	return b


## motion12.gait from the same function that poses the feet (frames at cycle times (i + 0.5) / n).
static func gait_data(g: Dictionary, n: int, stride: float) -> Dictionary:
	var nl := (g.phase as Array).size()
	var fx: Array = []
	var fz: Array = []
	for i in n:
		var a := {"gait": (float(i) + 0.5) / float(n), "stride": stride, "gait_def": g}
		var rx: Array = []
		var rz: Array = []
		for l in nl:
			var p := foot(a, l, Vector3(float(g.fx[l]), 0, 0))
			rx.append(snappedf(p.x, 0.0001))
			rz.append(snappedf(p.z, 0.0001))
		fx.append(rx)
		fz.append(rz)
	return {"legs": nl, "duty": float(g.duty), "stride_m": stride, "phase": (g.phase as Array).duplicate(), "feet_x": fx, "feet_z": fz}


# ------------------------------------------------------------------ the mesh entry
static func _mesh(res: Dictionary, id: String, b: Dictionary, lb: Dictionary) -> void:
	var ctx := _ctx(id, b, lb)
	var bs: Dictionary = b.sp
	var u: Dictionary = ctx.u
	if String(ctx.fn) == "" or not (ctx.lib as Script).has_method(String(ctx.fn)):
		res.err = "model function '%s' not found in %s" % [String(ctx.fn), String(lb.file)]
		return
	var fw: int = ctx.fw
	var fh: int = ctx.fh
	var air := bool(bs.get("air", false)) or bs.has("aircraft")
	var nb := budget(fw)   # by the old cell width, so a larger cell does not change the frame list
	if bool(ctx.legs):
		nb[1] = int(u.get("move_n", 8))
	elif not bool(ctx.fly):
		nb[1] = maxi(6, int(nb[1]))
	var mo := motion(ctx, int(nb[1]))
	var cyc: float = mo[0]
	var m12: Dictionary = mo[1]
	if String(ctx.kind) == "track":
		ctx["rock"] = rock_amp(ctx)
	var pl := plan(ctx, nb, cyc, not air)
	var fit := _fit(ctx, b, old_pose(ctx, "idle", cyc))
	ctx.off = fit.off
	# frame list and poses
	var old: Array = bs.frames
	var names: Array = old.duplicate()
	var poses: Array = []
	for nm in old:
		poses.append(old_pose(ctx, String(nm), cyc))
	var a61: Dictionary = (bs.get("anim61", {}) as Dictionary).duplicate(true)
	a61["v"] = a61.get("v", 1.0)
	for k in pl:
		var nl: Array = []
		for fr in pl[k]:
			nl.append(fr[0])
			if String(fr[0]) != "idle":
				names.append(fr[0])
				poses.append(fr[1])
		a61[k] = nl[0] if String(k).begins_with("turn_") else nl
	if not bool(ctx.fly):
		a61["move12_tile"] = snappedf(4.0 / (cyc * float(ctx.scale)), 0.0001)   # cycle as drawn (see motion)
	a61["motion12"] = m12
	var was: Array = [fw, fh, int(ctx.piv.x), int(ctx.piv.y)]
	if u.has("cell"):
		var ge := _grow(ctx, poses, bs.has("shadow_sheet") or bs.has("shadow") or bool(ctx.shadow_out))
		if ge != "":
			res.err = ge
			return
		fw = ctx.fw
		fh = ctx.fh
	if bool(ctx.armed):
		a61["kick12"] = float(u.get("kick12", KICK12.get(String(ctx.wpn), 0.05)))
		var mzl: Array = []
		for h in 8:
			var sc := _scene(ctx, h, {}, 1.0, ctx.piv + ctx.off)
			var q: Vector2 = _pt(sc[1], float(sc[2]), ctx.piv + ctx.off, u.muzzle) - ctx.piv
			mzl.append([roundf(q.x), roundf(q.y)])
		a61["muzzle"] = mzl
		if u.get("smoke_pt") is Vector3:
			var sml: Array = []
			for h in 8:
				var sc := _scene(ctx, h, {}, 1.0, ctx.piv + ctx.off)
				var q: Vector2 = _pt(sc[1], float(sc[2]), ctx.piv + ctx.off, u.smoke_pt) - ctx.piv
				sml.append([roundf(q.x), roundf(q.y)])
			a61["smoke"] = sml
	# sheets: 1x and 2x, sheet and mask
	var nf := names.size()
	var e := bs.duplicate(true)
	var edge: Array = []
	for hk: float in [1.0, 2.0]:
		var cw := int(fw * hk)
		var ch := int(fh * hk)
		var img := Image.create(cw * nf, ch * ROWS, false, Image.FORMAT_RGBA8)
		var msk := Image.create(cw * nf, ch * ROWS, false, Image.FORMAT_RGBA8)
		for r in ROWS:
			for j in nf:
				var cv = _cell(ctx, r, poses[j], hk)
				if hk == 1.0:
					edge.append([r, j, border_px(cv.img)])
				img.blit_rect(cv.img, Rect2i(0, 0, cw, ch), Vector2i(j * cw, r * ch))
				msk.blit_rect(cv.mask, Rect2i(0, 0, cw, ch), Vector2i(j * cw, r * ch))
		var stem := "units/%s%s" % [id, "" if hk == 1.0 else "@2x"]
		res.images[stem + ".png"] = img
		res.images[stem + "_mask.png"] = msk
	e["file"] = "units/%s.png" % id
	e["mask"] = "units/%s_mask.png" % id
	e["fw"] = fw
	e["fh"] = fh
	e["pivot"] = [int(ctx.piv.x), int(ctx.piv.y)]
	e["hd"] = {"k": 2, "file": "units/%s@2x.png" % id, "mask": "units/%s@2x_mask.png" % id,
		"how": "the model rendered at twice the size on a canvas twice the size (tools/art/g12_rb.gd)"}
	e["facings"] = ROWS
	e["frames"] = names
	e["anim61"] = a61
	if bool(ctx.shadow_in) or bool(ctx.shadow_out):
		e["air"] = true   # the check's air rules (no bottom-line rule), fx12 rotor / jet effects, g12_wrecks air hulk
	e.erase("anim12_unarmed")
	if not bool(ctx.armed):
		e["anim12_unarmed"] = true
	e["anim12"] = {"kind": String(ctx.kind), "weapon": String(ctx.wpn), "added": nf - old.size(), "motion12": 1, "rebuilt12": 1}
	e["rebuilt12"] = {"model": "%s::%s" % [String(lb.file), String(ctx.fn)], "refs": (u.get("refs", []) as Array).duplicate(),
		"scale_note": String(u.get("scale_note", ""))}
	if u.has("cell"):
		e["rebuilt12"]["cell"] = {"was": was, "by": "owner decision 2026-12-05: \"Yes, larger cells\" (docs/g12/REBUILD12_CONTRACT.md)"}
	# spin layer
	var sp_part := ""
	if SPIN_KINDS.has(String(ctx.kind)):
		sp_part = String(SPIN_KINDS[String(ctx.kind)])
	var sd = u.get("spin")
	if sd is Dictionary:
		sp_part = String(sd.get("part", sp_part if sp_part != "" else "rotor"))
	if sp_part != "":
		var sdd: Dictionary = sd if sd is Dictionary else {}
		var n := int(sdd.get("n", SPIN_N))
		res.images["units/%s_spin.png" % id] = spin_img(ctx, n, 1.0)
		res.images["units/%s_spin@2x.png" % id] = spin_img(ctx, n, 2.0)
		var skip: Array = []
		for nm in names:
			for s in sdd.get("skip", ["landed", "parked"] if sp_part == "rotor" else []):
				if String(nm) == String(s):
					skip.append(String(nm))
		var blades := int(sdd.get("blades", 4 if sp_part == "rotor" else 3))
		e["spin12"] = {"file": "units/%s_spin.png" % id, "hd_file": "units/%s_spin@2x.png" % id, "n": n, "part": sp_part,
			"blades": blades, "turn_per_loop_deg": 360.0 / blades, "hz": (sdd.get("hz", SPIN_HZ[sp_part]) as Dictionary).duplicate(),
			"ramp_s": float(sdd.get("ramp_s", SPIN_RAMP[sp_part])), "skip": skip}
	else:
		e.erase("spin12")
	# ground shadow of aircraft entries that had one
	if bs.has("shadow_sheet") or bs.has("shadow") or bool(ctx.shadow_out):
		_air_shadow(res, e, ctx, id)
	res.entry = e
	res.ok = true
	var rr: Array = fit.ratios
	var rs := ""
	var lo := 9.0
	var hi := 0.0
	for q in rr:
		lo = minf(lo, minf(float(q[0]), float(q[1])))
		hi = maxf(hi, maxf(float(q[0]), float(q[1])))
	if not rr.is_empty():
		rs = "size %.2f..%.2f of the old picture (0.6..1.5 allowed)" % [lo, hi]
	res.log.append("RB %s mesh %s kind=%s weapon=%s cell=%dx%d%s frames=%d (old %d) off=%s %s" % [id, String(lb.file).get_file(),
		String(ctx.kind), String(ctx.wpn), fw, fh, (" (was %dx%d, pivot %d,%d now %d,%d)" % [int(was[0]), int(was[1]), int(was[2]),
		int(was[3]), int(ctx.piv.x), int(ctx.piv.y)]) if u.has("cell") else "", nf, old.size(), str(ctx.off), rs])
	var el := edge_line(id, names, edge)
	if el != "":
		res.log.append(el)


## Owner decision 2026-12-05 ("Yes, larger cells", docs/g12/REBUILD12_CONTRACT.md): a unit whose UNITS entry has
## "cell" gets a cell sized to its pictures. Every frame on every facing, the spin layer and the aircraft ground
## shadow are measured on a wide canvas; the new cell is their bounding box plus CELL_PAD px, never smaller than the
## old cell, and even in both sizes. The pivot moves with the cell, so the model keeps its place relative to the
## pivot (ctx.off is not changed). "cell": "auto", or [min w, min h] to ask for at least that size. Returns "" or
## the error; sets ctx.fw, ctx.fh, ctx.piv.
static func _grow(ctx: Dictionary, poses: Array, air_shadow: bool) -> String:
	var u: Dictionary = ctx.u
	var ofw: int = ctx.fw
	var ofh: int = ctx.fh
	var w := ofw + 2 * GROW_PAD
	var h := ofh + 2 * GROW_PAD
	var pad := Vector2(GROW_PAD, GROW_PAD)
	var o: Vector2 = (ctx.piv as Vector2) + (ctx.off as Vector2) + pad
	var box := Rect2i()
	var spins := SPIN_KINDS.has(String(ctx.kind)) or u.get("spin") is Dictionary
	var sn := int((u.get("spin", {}) as Dictionary).get("n", SPIN_N)) if u.get("spin") is Dictionary else SPIN_N
	for r in ROWS:
		var cells: Array = []
		for a in poses:
			cells.append(_cell(ctx, r, a, 1.0, w, h, o).img)
		if spins:
			for p in sn:
				cells.append(_cell(ctx, r, {"spin": float(p) / float(sn)}, 1.0, w, h, o, false, false).img)
		if air_shadow:
			var cv = P.Canvas.new(w, h)
			M.shadow(cv, _scene(ctx, r, {}, 1.0, o)[0], o, M.SHADOW.a, Vector2.ZERO)
			cells.append(cv.img)
		for im in cells:
			var ur: Rect2i = (im as Image).get_used_rect()
			if ur.size.x > 0:
				box = ur if box.size.x == 0 else box.merge(ur)
	if box.size.x == 0:
		return "nothing was drawn"
	if box.position.x <= 0 or box.position.y <= 0 or box.end.x >= w or box.end.y >= h:
		return "the unit is larger than the measuring canvas (%dx%d): lower its scale or raise GROW_PAD" % [w, h]
	box = box.grow(CELL_PAD).merge(Rect2i(GROW_PAD, GROW_PAD, ofw, ofh))
	var c = u.get("cell")
	var nw := box.size.x
	var nh := box.size.y
	if c is Array and (c as Array).size() >= 2:
		nw = maxi(nw, int(c[0]))
		nh = maxi(nh, int(c[1]))
	nw += nw & 1
	nh += nh & 1
	var x0 := box.position.x - (nw - box.size.x) / 2
	var y0 := box.position.y - (nh - box.size.y) / 2
	ctx.piv = (ctx.piv as Vector2) + pad - Vector2(x0, y0)
	ctx.fw = nw
	ctx.fh = nh
	return ""


## Opaque pixels (alpha > 0.5, the check's OPAQUE) on the outermost column and row of a cell: the picture is cut there.
static func border_px(img: Image) -> int:
	var w := img.get_width()
	var h := img.get_height()
	var n := 0
	for x in w:
		n += int(img.get_pixel(x, 0).a > 0.5) + int(img.get_pixel(x, h - 1).a > 0.5)
	for y in h:   # corners count twice, as in anim12_check._edge
		n += int(img.get_pixel(0, y).a > 0.5) + int(img.get_pixel(w - 1, y).a > 0.5)
	return n


## One line per unit, only when some frame is really cut by the cell edge (opaque pixels on the border). Frames are
## ranked by cut pixels; "FAILS" lists the ones anim12_check rejects (more than the idle frame of that row + 2).
static func edge_line(id: String, names: Array, edge: Array) -> String:
	var idle := names.find("idle")
	var idle_px := {}
	for q in edge:
		if int(q[1]) == idle:
			idle_px[int(q[0])] = int(q[2])
	var worst := {}   # frame name -> [px, row]
	var fails: Array = []
	for q in edge:
		var px := int(q[2])
		if px <= 0:
			continue
		var nm := String(names[int(q[1])])
		if not worst.has(nm) or px > int(worst[nm][0]):
			worst[nm] = [px, int(q[0])]
		var checked := false   # anim12_check tests the edge only on these ANIM12 columns (not old frames, not turnstep12)
		for pre in ["idle12", "move12", "fire12", "reload12", "turn_l12", "turn_r12"]:
			if nm.begins_with(pre):
				checked = true
		if checked and int(q[1]) != idle and px > int(idle_px.get(int(q[0]), 0)) + 2 and not fails.has(nm):
			fails.append(nm)
	if worst.is_empty():
		return ""
	var ks: Array = worst.keys()
	ks.sort_custom(func(x, y): return int(worst[x][0]) > int(worst[y][0]))
	var top: Array = []
	for i in mini(6, ks.size()):
		top.append("%s r%d %dpx" % [ks[i], int(worst[ks[i]][1]), int(worst[ks[i]][0])])
	return "RB_EDGE %s cut by the cell edge in %d frames, worst: %s; check FAILS: %s" % [id, ks.size(), ", ".join(top),
		"none" if fails.is_empty() else ", ".join(fails.slice(0, 8)) + (" (+%d)" % (fails.size() - 8) if fails.size() > 8 else "")]


static func _air_shadow(res: Dictionary, e: Dictionary, ctx: Dictionary, id: String) -> void:
	var fw: int = ctx.fw
	var fh: int = ctx.fh
	var o: Vector2 = ctx.piv + ctx.off
	var sh8 := Image.create(fw, fh * ROWS, false, Image.FORMAT_RGBA8)
	var first: Image = null
	for r in ROWS:
		var cv = P.Canvas.new(fw, fh)
		var sc := _scene(ctx, r, {}, 1.0, o)
		M.shadow(cv, sc[0], o, M.SHADOW.a, Vector2.ZERO)
		sh8.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i(0, r * fh))
		if r == 0:
			first = cv.img
	res.images["units/%s_shadow8.png" % id] = sh8
	e["shadow_sheet"] = {"file": "units/%s_shadow8.png" % id, "fw": fw, "fh": fh, "pivot": [int(ctx.piv.x), int(ctx.piv.y)], "facings": ROWS}
	var u := first.get_used_rect()
	if u.size.x > 0:
		res.images["units/%s_shadow.png" % id] = first.get_region(u)
		e["shadow"] = {"file": "units/%s_shadow.png" % id, "fw": u.size.x, "fh": u.size.y,
			"pivot": [int(ctx.piv.x) - u.position.x, int(ctx.piv.y) - u.position.y]}


## The spin layer: per facing row, n phases of the spinning part alone. A = the model with the part drawn as the
## layer look at phase p (a.spin), B = the model without the part (a.spin_off), O = the part alone (a.spin_only).
## Where A differs from B over empty ground A's pixel is kept; over the body only O's pixel (nearly opaque), so no
## body pixel is baked into the layer and the parts the body hides stay hidden.
static func spin_img(ctx: Dictionary, n: int, hk: float) -> Image:
	var fw := int(ctx.fw * hk)
	var fh := int(ctx.fh * hk)
	var img := Image.create(fw * n, fh * ROWS, false, Image.FORMAT_RGBA8)
	for r in ROWS:
		var bd: PackedByteArray = (_cell(ctx, r, {"spin_off": true}, hk, 0, 0, Vector2(-1, -1), false, false).img as Image).get_data()
		for p in n:
			var ph := float(p) / float(n)
			# A and O never carry spin_off: a model that tests spin_off before spin would otherwise draw no
			# spinning part at all and the layer comes out empty (rb_air8 hit this: "shows on 0 of 8 facing rows").
			var ad: PackedByteArray = (_cell(ctx, r, {"spin": ph}, hk, 0, 0, Vector2(-1, -1), false, false).img as Image).get_data()
			var cd: PackedByteArray = (_cell(ctx, r, {"spin": ph, "spin_only": true, "no_shadow": true}, hk, 0, 0, Vector2(-1, -1), false, false).img as Image).get_data()
			var od := PackedByteArray()
			od.resize(ad.size())
			for i in range(0, ad.size(), 4):
				var d := absi(ad[i] - bd[i]) + absi(ad[i + 1] - bd[i + 1]) + absi(ad[i + 2] - bd[i + 2]) + absi(ad[i + 3] - bd[i + 3])
				if d <= 6:
					continue
				if bd[i + 3] >= 128:
					# over the body only the solid blades and hub are kept: the faint disc tint is left out (as in
					# g12_roster.gd), or it is baked at alpha 225 and paints a pale copy of the body over the aircraft
					if cd[i + 3] < 200:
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
			img.blit_rect(Image.create_from_data(fw, fh, false, Image.FORMAT_RGBA8, od), Rect2i(0, 0, fw, fh), Vector2i(p * fw, r * fh))
	return img


# ------------------------------------------------------------------ figure mode
## A lane's `static func draw(cv, id, k, frame, o, opt)` is called for every frame and row at 1x and 2x
## (opt: {"hk": 1.0 | 2.0, "rows": 8, "yaw": V7.row_yaw(k), "alive": men standing}).
static func _figure(res: Dictionary, id: String, b: Dictionary, lb: Dictionary) -> void:
	var bs: Dictionary = b.sp
	var u: Dictionary = lb.u
	var lib: Script = lb.lib
	if not lib.has_method("draw"):
		res.err = "%s has no static func draw(cv, id, k, frame, o, opt)" % String(lb.file)
		return
	var fw := int(bs.fw)
	var fh := int(bs.fh)
	var piv := Vector2(float(bs.pivot[0]), float(bs.pivot[1]))
	var old: Array = bs.frames
	var names: Array = old.duplicate()
	var added := 0
	if not old.has("walk_5"):
		names.append_array(NEW12)
		added += NEW12.size()
		if old.has("idle_nvg_down"):
			for n in NEW12:
				names.append(String(n) + "_nvg_down")
			added += NEW12.size()
	var squad := int(bs.get("squad_size", 1))
	# fit: the idle frame where the old one stood
	var off := Vector2.ZERO
	if u.get("off") is Array:
		off = Vector2(float(u.off[0]), float(u.off[1]))
	elif bool(u.get("fit", true)):
		var dxs: Array = []
		var dys: Array = []
		for r in ROWS:
			var ob := old_rect(b, String(old[0]), r)
			var cv = P.Canvas.new(fw + 2 * FIT_PAD, fh + 2 * FIT_PAD)
			lib.call("draw", cv, id, r, String(old[0]), piv + Vector2(FIT_PAD, FIT_PAD), {"hk": 1.0, "rows": ROWS, "yaw": V7.row_yaw(r), "alive": squad})
			if bool(u.get("fitting", false)):
				_over(cv, fitting_cv(id, r, 1.0, fw + 2 * FIT_PAD, fh + 2 * FIT_PAD, piv + Vector2(FIT_PAD, FIT_PAD)))
			var nb: Rect2i = (cv.img as Image).get_used_rect()
			if nb.size.x == 0 or ob.size.x == 0:
				continue
			nb.position -= Vector2i(FIT_PAD, FIT_PAD)
			dxs.append((ob.position.x + ob.size.x * 0.5) - (nb.position.x + nb.size.x * 0.5))
			dys.append(float(ob.end.y - nb.end.y))
		if not dxs.is_empty():
			dxs.sort()
			dys.sort()
			off = Vector2(roundf(float(dxs[dxs.size() / 2])), roundf(float(dys[dys.size() / 2])))
	var e := bs.duplicate(true)
	var sheets: Array = [["", squad]]
	var alive = bs.get("alive_sheets")
	if alive is Dictionary:
		for a in alive:
			sheets.append(["_a%s" % String(a), int(String(a))])
	for sh in sheets:
		for hk: float in [1.0, 2.0]:   # crew12 (need seq 835): every alive-count sheet gets its own @2x render too
			var cw := int(fw * hk)
			var ch := int(fh * hk)
			var img := Image.create(cw * names.size(), ch * ROWS, false, Image.FORMAT_RGBA8)
			var msk := Image.create(cw * names.size(), ch * ROWS, false, Image.FORMAT_RGBA8)
			for r in ROWS:
				var fcv = fitting_cv(id, r, hk, cw, ch, piv * hk) if bool(u.get("fitting", false)) else null
				for j in names.size():
					var cv = P.Canvas.new(cw, ch)
					lib.call("draw", cv, id, r, String(names[j]), (piv + off) * hk, {"hk": hk, "rows": ROWS, "yaw": V7.row_yaw(r), "alive": int(sh[1])})
					if fcv != null:
						_over(cv, fcv)
					if hk >= 2.0:
						_relief(cv)
						C.selout(cv)
					C.selout(cv)
					img.blit_rect(cv.img, Rect2i(0, 0, cw, ch), Vector2i(j * cw, r * ch))
					msk.blit_rect(cv.mask, Rect2i(0, 0, cw, ch), Vector2i(j * cw, r * ch))
			var stem := "units/%s%s%s" % [id, String(sh[0]), "" if hk == 1.0 else "@2x"]
			res.images[stem + ".png"] = img
			res.images[stem + "_mask.png"] = msk
			if String(sh[0]) != "":
				var ak := String(sh[0]).substr(2)
				if hk == 1.0:
					e.alive_sheets[ak] = {"file": stem + ".png", "mask": stem + "_mask.png"}
				else:
					e.alive_sheets[ak]["hd"] = {"k": 2, "file": stem + ".png", "mask": stem + "_mask.png",
						"how": "the figure drawn again at twice the scale (opt.hk 2), lit (tools/art/g12_rb.gd)"}
	# G10 camouflage state sheets (Ghost Wing: rest, walk, sprint, fire, hit, battery, shield): one frame, the state's
	# pose, drawn again by the lane with opt.state = the state name; 8 rows, 1x and 2x, the other keys kept.
	var sts = bs.get("states")
	var nst := 0
	if sts is Dictionary:
		var ns := {}
		for st in sts:
			var ss: Dictionary = (sts[st] as Dictionary).duplicate(true)
			var pose := String(ss.get("pose", ss.get("anim_frame", "idle")))
			var sfw := int(ss.get("fw", fw))
			var sfh := int(ss.get("fh", fh))
			for hk: float in [1.0, 2.0]:
				var cw := int(sfw * hk)
				var ch := int(sfh * hk)
				var img := Image.create(cw, ch * ROWS, false, Image.FORMAT_RGBA8)
				var msk := Image.create(cw, ch * ROWS, false, Image.FORMAT_RGBA8)
				for r in ROWS:
					var cv = P.Canvas.new(cw, ch)
					lib.call("draw", cv, id, r, pose, (piv + off) * hk, {"hk": hk, "rows": ROWS, "yaw": V7.row_yaw(r), "alive": squad, "state": String(st)})
					if bool(u.get("fitting", false)):
						_over(cv, fitting_cv(id, r, hk, cw, ch, piv * hk))
					if hk >= 2.0:
						_relief(cv)
						C.selout(cv)
					C.selout(cv)
					img.blit_rect(cv.img, Rect2i(0, 0, cw, ch), Vector2i(0, r * ch))
					msk.blit_rect(cv.mask, Rect2i(0, 0, cw, ch), Vector2i(0, r * ch))
				var stem := "units/%s_camo_%s%s" % [id, String(st), "" if hk == 1.0 else "@2x"]
				res.images[stem + ".png"] = img
				res.images[stem + "_mask.png"] = msk
			ss["file"] = "units/%s_camo_%s.png" % [id, String(st)]
			ss["mask"] = "units/%s_camo_%s_mask.png" % [id, String(st)]
			ss["facings"] = ROWS
			ss["hd"] = {"k": 2, "file": "units/%s_camo_%s@2x.png" % [id, String(st)], "mask": "units/%s_camo_%s@2x_mask.png" % [id, String(st)]}
			ns[st] = ss
			nst += 1
		e["states"] = ns
	e["file"] = "units/%s.png" % id
	e["mask"] = "units/%s_mask.png" % id
	e["hd"] = {"k": 2, "file": "units/%s@2x.png" % id, "mask": "units/%s@2x_mask.png" % id,
		"how": "the figure drawn again at twice the scale (opt.hk 2), lit (tools/art/g12_rb.gd)"}
	e["facings"] = ROWS
	e["frames"] = names
	if added > 0:
		e["anim12_inf"] = {"v": 1, "base": old.size(), "nvg12": NEW12.size() if added > NEW12.size() else 0,
			"note": "rebuilt figure: the ANIM12 soldier frames follow the old columns; <name>_nvg_down follows them"}
	e["rebuilt12"] = {"model": "%s::draw" % String(lb.file), "refs": (u.get("refs", []) as Array).duplicate(),
		"scale_note": String(u.get("scale_note", "")), "base": String(b.group)}
	# The label says what is drawn now, not what the old picture carried (crews lost their fieldworks).
	if e.get("g12_fit") is Dictionary:
		for le in fitting_lib().get("LIST"):
			if String(le[0]) == id:
				e["g12_fit"]["fitting"] = String(le[1])
	res.entry = e
	res.ok = true
	res.log.append("RB %s figure %s cell=%dx%d frames=%d (old %d) sheets=%d states=%d off=%s base=%s" % [id, String(lb.file).get_file(), fw, fh,
		names.size(), old.size(), sheets.size(), nst, str(off), String(b.group)])


## Lays canvas f over canvas cv (as g12_fit.gd lays a fitting): its opaque pixels win and clear the team mask.
static func _over(cv, f) -> void:
	var a: Image = cv.img
	var m: Image = cv.mask
	var s: Image = f.img
	var fm: Image = f.mask
	for y in mini(a.get_height(), s.get_height()):
		for x in mini(a.get_width(), s.get_width()):
			var c := s.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			a.set_pixel(x, y, a.get_pixel(x, y).blend(c))
			m.set_pixel(x, y, fm.get_pixel(x, y) if c.a > 0.5 else m.get_pixel(x, y))


## Hi-def soldiers: light from the upper left, a shaded lower edge and a crease under every overhang
## (tools/art/g12_roster.gd _hd_relief).
static func _relief(cv) -> void:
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
