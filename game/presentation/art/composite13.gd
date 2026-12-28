extends RefCounted
## G13 slice 8 (STK-01): the pictures of the Surface strike group.
##
## Two kinds of art come from the approved packages:
##   1. The `composites` sections of g13_anvil and g13_juggernaut_hangar and the two building manifests of g13_ugv:
##      facilities on footprints that are not square (16 x 11, 12 x 9, 8 x 5, 4 x 5).
##   2. The nine drones of g13_ugv: one sheet per state, each with its own cell and pivot, and tier 3 overlay sheets.
## The Anvils, the robots of its facility and the Juggernaut use the normal unit format; open() adds their entries to
## ArtCatalog. Nothing here runs, and no file is read, in a match without the rule `strike13`.
##
## Sheets are read and tinted on worker threads when they are first needed and kept as textures up to CACHE_BYTES;
## the sheets not drawn for the longest time go first. entity_layer draws them through page numbers from PAGE up.
##
## What the simulation tells this file: snap.g71["strike13"] = {"b": {building id: {...}}, "u": {unit id: {...}}}, see
## building_picks() and unit_pick(). Every key is optional.

const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const ViewFacing = preload("res://presentation/view/view_facing.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")

const PAGE := 1 << 15                 # above BatchArt.HURT_BASE
const CACHE_BYTES := 160 * 1024 * 1024  # PROVISIONAL: texture bytes kept
const KEEP_FRAMES := 90               # a sheet drawn this recently is never dropped
const MAX_JOBS := 4
const HD_FROM := 1.05                 # PROVISIONAL: camera zoom from which the @2x sheets are used
const STRIP := 32.0                   # width of a depth strip (half a tile on the screen)
const NIGHT_FROM := 0.5
const ICON_TEAM := Color(0.35, 0.55, 0.85)
const UNIT_GROUPS := ["g13_anvil", "g13_juggernaut"]
const COMPOSITE_GROUPS := ["g13_anvil", "g13_juggernaut_hangar"]
const HANGAR := "a_juggernaut_hangar"
## Where a Skyward's laser leaves its emitter, per sheet row, from the pivot (measured from frame 0 of the "ow" sheets). The first two
## frames there hold a short beam of their own, fixed to the row; the real beam goes to the target (ugv13_fx.gd), so only 2 and 3 are shown.
const LASER_TIP := {
	"a_ugv_l_skyward": [[2.2, -10.8], [-1.2, -10.8], [-2.2, -10.8], [-2.8, -11.8], [-2.2, -12.8], [1.2, -13.2], [2.2, -12.8], [2.8, -11.8]],
	"a_ugv_m_skyward": [[-4.8, -12.2], [-4.2, -15.2], [-2.3, -15.9], [1.8, -15.8], [4.8, -14.8], [4.2, -11.8], [2.2, -11.2], [-1.8, -11.2]],
	"a_ugv_h_skyward": [[-9.2, -16.8], [-3.8, -20.8], [0.1, -21.3], [6.8, -19.8], [9.2, -16.2], [3.8, -12.2], [-0.2, -11.8], [-6.8, -13.2]],
}
const UGV := "res://assets/art/g13_ugv/"
const UGV_BUILDINGS := ["ugv_works", "ugv_bay"]
const SITE_DARK := 0.5                # the drop facility has no construction pictures yet (ANV-R1): its empty yard, darkened

static var is_open := false
static var blds: Dictionary = {}      # def -> {foot, kind "rot" | "level", cells {name: cell}, ...}
static var units: Dictionary = {}     # def -> {cells {state: cell}, muzzle}
static var fx: Dictionary = {}        # name -> cell
static var open_us := 0

var recs: Dictionary = {}             # "file|colour" -> sheet record
var pages: Array = []                 # page index -> sheet record or null
var bytes := 0
var peak_bytes := 0
var dropped := 0
var frame := 0
var waits := 0                        # pictures asked for this frame that were not ready
var _jobs := 0
var _walker: Dictionary = {}          # sides whose Juggernaut pictures were asked for
var _last: Dictionary = {}            # entity id -> the last picks that were ready
var _since: Dictionary = {}           # entity id -> [state, start time]


# ------------------------------------------------------------------ manifests

## Reads the four art groups (once per program run).
static func open() -> void:
	if is_open:
		return
	var t0 := Time.get_ticks_usec()
	is_open = true
	for grp in UNIT_GROUPS:
		ArtCatalog.merge_group(grp)
	for grp in COMPOSITE_GROUPS:
		var root := "res://assets/art/%s/" % grp
		var comps: Dictionary = _json(root + "manifest.json").get("composites", {})
		for def in comps:
			blds[def] = _composite(comps[def], root)
	for b in UGV_BUILDINGS:
		var m := _json(UGV + "buildings/%s_manifest.json" % b)
		if not m.is_empty():
			blds[String(m.id)] = _levels(m)
	var ud := UGV + "units/"
	for def in DirAccess.get_directories_at(ud):
		var m := _json(ud + "%s/%s_manifest.json" % [def, def])
		var cells := {}
		for st in m.get("states", {}):
			cells[st] = _cell(m.states[st], ud + def + "/")
		if not cells.is_empty():
			units[def] = {"cells": cells, "muzzle": m.get("muzzle", [])}
	var fm: Dictionary = _json(UGV + "fx/ugv_fx_manifest.json").get("fx", {})
	for n in fm:
		fx[n] = _cell(fm[n], UGV + "fx/")
	ArtCatalog.icon13 = icon_image
	open_us = Time.get_ticks_usec() - t0


static func _json(path: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if d is Dictionary:
		return d
	push_warning("Composite13: %s is missing or unreadable" % path)
	return {}


## Footprint of a composite in tiles. The key is `footprint: [w, h]`; the two UGV building manifests carry the same
## pair as `footprint_tiles` (their `footprint_m` is the size in metres and is not read).
static func foot_of(m: Dictionary) -> Vector2i:
	var f: Array = m.get("footprint", m.get("footprint_tiles", [1, 1]))
	return Vector2i(int(f[0]), int(f[1]))


static func _v2(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


## One sheet: frames side by side, `rows` below each other. size / pivot in normal pixels, the @2x values beside them.
static func _cell(a: Dictionary, root: String) -> Dictionary:
	var c := {"file": root + String(a.file), "frames": int(a.get("frames", 1)), "fps": float(a.get("fps", 6)), "loop": bool(a.get("loop", true)),
		"size": _v2(a.cell), "pivot": _v2(a.pivot), "rows": a.get("rows", [0]), "over": {}}
	if a.has("cell@2x"):
		c["size2"] = _v2(a["cell@2x"])
		c["pivot2"] = _v2(a["pivot@2x"])
	for o in a.get("overlays", {}):
		c.over[o] = root + String(a.overlays[o])
	return c


static func _composite(m: Dictionary, root: String) -> Dictionary:
	var size := Vector2(float(m.fw), float(m.fh))
	var cells := {}
	for st in m.states:
		var s: Dictionary = m.states[st]
		if String(st).begins_with("rot_"):
			cells[st] = {"file": root + String(s.file), "frames": int(s.get("frames", 1)), "fps": float(m.get("fps", 8)), "loop": true,
				"size": size, "pivot": _v2(m.pivot), "rows": [0], "over": {}}
	var out := {"foot": foot_of(m), "kind": "rot", "cells": cells}
	for k in ["pad_variants", "comes_with", "state_names", "pad"]:
		if m.has(k):
			out[k] = m[k]
	return out


static func _levels(m: Dictionary) -> Dictionary:
	var cells := {}
	for a in m.anims:
		cells[a] = _cell(m.anims[a], UGV + "buildings/")
	return {"foot": foot_of(m), "kind": "level", "cells": cells}


static func has_building(def: String) -> bool:
	return is_open and blds.has(def)


static func has_unit(def: String) -> bool:
	return is_open and units.has(def)


## The packages have no icon files for the UGV buildings, the drones and the hangar: their idle picture, cut for the
## command card (ArtCatalog.icon fits it into the tile). null for every other definition.
static func icon_image(def: String) -> Variant:
	var c: Dictionary = {}
	var ri := 0
	if units.has(def):
		c = units[def].cells.idle
		ri = 1
	elif blds.has(def):
		c = blds[def].cells.get("idle_l1", blds[def].cells.get("rot_0_idle_t1", blds[def].cells.get("rot_0", {})))
	if c.is_empty():
		return null
	var cs: Vector2 = c.get("size2", c.size)
	var r := {"img": null, "done": false}
	_load(r, String(c.file).get_basename() + "@2x.png" if c.has("size2") else String(c.file), ArtCatalog.tint_lut(ICON_TEAM))
	return (r.img as Image).get_region(Rect2i(Vector2i(0, int(cs.y) * ri), Vector2i(cs))) if r.img != null else null


# ------------------------------------------------------------------ which picture

## Pictures of a building, back to front: [[cell name, frame], ...]. `x` = snap.g71.strike13.b[id]:
##   drop facility: pads = bit 1 (Anvil 1 is home) + bit 2 (Anvil 2 is home); default both home
##   hangar: st = one of state_names, tier = Juggernaut research level 1..3
##   works and bay: up = 0..1 while the next level is being built, st = doors / ramp / lift / hatch / service with k = 0..1,
##   lines = [[line number, role, 0..1], ...]
static func building_picks(def: String, e: Dictionary, x: Dictionary, side: int, night: bool, t: float) -> Array:
	var b: Dictionary = blds[def]
	var built := bool(e.get("built", true))
	var hp := float(e.get("hp", 1.0))
	var cells: Dictionary = b.cells
	if b.kind == "rot":
		var r := "rot_%d" % side
		if b.has("pad_variants"):
			if not built:
				return [[r + String(b.pad_variants.both_away), 0]]
			var v: String = b.pad_variants[["both_away", "anvil2_away", "anvil1_away", "both_home"][int(x.get("pads", 3)) & 3]]
			return [[r + v + ("_damaged" if hp < 0.5 else ""), 0]]
		if not built:
			return [["%s_build_%d" % [r, clampi(int(float(e.get("progress", 0.0)) * 3.0), 0, 2)], 0]]
		var st := "damaged" if hp < 0.5 else String(x.get("st", "idle"))
		var n := "%s_%s_t%d%s" % [r, st, clampi(int(x.get("tier", 1)), 1, 3), "_night" if night else ""]
		return [[n, _loop_frame(cells.get(n, {}), t)]]
	if not built:
		return [["construct", _k_frame(cells.construct, float(e.get("progress", 0.0)))]]
	var lv := clampi(int(e.get("level", x.get("lvl", 1))), 1, 3 if cells.has("idle_l3") else 2)
	if x.has("up") and cells.has("up_l%d_l%d" % [lv, lv + 1]):
		var u := "up_l%d_l%d" % [lv, lv + 1]
		return [[u, _k_frame(cells[u], float(x.up))]]
	if hp < 0.5:
		var d := ("burning_l%d" if hp < 0.25 else "damaged_l%d") % lv
		return [[d, _loop_frame(cells[d], t)]]
	var act := "%s_l%d" % [String(x.get("st", "")), lv]
	if cells.has(act):
		return [[act, _k_frame(cells[act], float(x.k)) if x.has("k") else _loop_frame(cells[act], t)]]
	var lines: Array = x.get("lines", [])
	var out := [["idle_l%d" % lv, 0 if not lines.is_empty() else _loop_frame(cells["idle_l%d" % lv], t)]]
	for l in lines:
		var ln := "line%d_%s" % [int(l[0]), String(l[1])]
		if cells.has(ln):
			out.append([ln, _k_frame(cells[ln], float(l[2]))])
	return out


static func _loop_frame(c: Dictionary, t: float) -> int:
	return int(t * float(c.get("fps", 1.0))) % maxi(1, int(c.get("frames", 1)))


static func _k_frame(c: Dictionary, k: float) -> int:
	return clampi(int(k * float(c.frames)), 0, int(c.frames) - 1)


## Side of the art for the camera turn: "rot" art has four pictures; the UGV buildings have one, see mirrored().
static func side_of(e: Dictionary) -> int:
	return ViewFacing.art_side(posmod(int(e.get("facing_i", 0)), 4), int(ViewUtil.view_facing))


## The UGV buildings are drawn from one side only (long side down-right). On a quarter turn of the camera the picture is
## mirrored, which gives the right footprint; from the two far sides the doors are on the wrong end (no art for them).
static func mirrored() -> bool:
	return (int(ViewUtil.view_facing) & 1) == 1


## State of a drone. x = snap.g71.strike13.u[id]: st = brace / jam / launch / repair / fire_aux, k = 0..1 through it.
static func unit_state(def: String, fl: int, x: Dictionary) -> String:
	var cells: Dictionary = units[def].cells
	var st := String(x.get("st", ""))
	if st != "" and cells.has(st) and not (st == "brace" and fl & 2):
		return st
	if fl & 2:      # RenderSnap.FLAG_FIRING
		return "fire"
	if fl & 1:      # RenderSnap.FLAG_MOVING
		return "move"
	if fl & 32:     # RenderSnap.FLAG_DEPLOYED
		return "brace"
	return "idle"


## Sheet row for a view row; sheets with fewer rows (repair: 0 and 4) give the nearest one.
static func row_index(rows: Array, row: int) -> int:
	var best := 0
	var bd := 99
	for i in rows.size():
		var d := absi(posmod(int(rows[i]) - row + 4, 8) - 4)
		if d < bd:
			bd = d
			best = i
	return best


# ------------------------------------------------------------------ sheets

func begin_frame() -> void:
	frame += 1
	waits = 0
	if bytes > CACHE_BYTES:
		_trim()


## Texture record of a sheet in a team colour, or null while it loads.
func sheet(file: String, col: Color, now := false) -> Variant:
	var key := file + "|" + col.to_html(false)
	var r = recs.get(key)
	if r == null:
		if _jobs >= MAX_JOBS and not now:
			waits += 1
			return null
		r = {"key": key, "tex": null, "page": -1, "used": frame, "bytes": 0, "img": null, "done": false}
		recs[key] = r
		if now:
			_load(r, file, ArtCatalog.tint_lut(col))
		else:
			_jobs += 1
			r["task"] = WorkerThreadPool.add_task(_load.bind(r, file, ArtCatalog.tint_lut(col)), false, "Composite13")
	r.used = frame
	if r.tex != null:
		return r
	if not r.done:
		waits += 1
		return null
	if r.has("task"):      # collected, or the pool keeps the record (and its texture) for the whole run
		WorkerThreadPool.wait_for_task_completion(int(r.task))
		r.erase("task")
		_jobs -= 1
	if r.img == null:
		push_warning("Composite13: cannot read " + file)
		r.img = Image.create(1, 1, false, Image.FORMAT_RGBA8)
	r.tex = ImageTexture.create_from_image(r.img)
	r.bytes = r.img.get_width() * r.img.get_height() * 4
	r.img = null
	bytes += int(r.bytes)
	peak_bytes = maxi(peak_bytes, bytes)
	r.page = pages.find(null)
	if r.page < 0:
		r.page = pages.size()
		pages.append(null)
	pages[r.page] = r
	return r


## Worker thread: only this record is written; `done` last.
static func _load(r: Dictionary, file: String, lut: PackedByteArray) -> void:
	var img := ArtCatalog.decode(file)
	if img != null:
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
		var mf := file.get_basename() + "_mask.png"
		if FileAccess.file_exists(mf) or ResourceLoader.exists(mf):   # an exported game holds only the imported texture
			ArtCatalog.tint_bytes(img, ArtCatalog.decode(mf), lut)
	r.img = img
	r.done = true


func _trim() -> void:
	var old: Array = []
	for r in recs.values():
		if r.tex != null and int(r.used) < frame - KEEP_FRAMES:
			old.append(r)
	old.sort_custom(func(a, b): return int(a.used) < int(b.used))
	for r in old:
		if bytes <= CACHE_BYTES:
			return
		bytes -= int(r.bytes)
		pages[r.page] = null
		recs.erase(r.key)
		dropped += 1


## One picture of a cell: {rec, src, off, size} or {} while its sheet loads. off = top left from the pivot.
func pick(c: Dictionary, fr: int, ri: int, col: Color, hd: bool, over := "", now := false) -> Dictionary:
	var file: String = c.file if over == "" else String(c.over[over])
	var two: bool = hd and c.has("size2")
	if two:
		file = file.get_basename() + "@2x.png"
	var r = sheet(file, col, now)
	if r == null:
		return {}
	var cs: Vector2 = c.size2 if two else c.size
	var k := 0.5 if two else 1.0
	return {"rec": r, "src": Rect2(cs * Vector2(fr, ri), cs), "off": -(c.pivot2 if two else c.pivot) * k, "size": cs * k}


## Picture of an effect at an age in seconds, {} when it is over or still loading. Same keys as pick(), plus page.
func fx_pick(effect: String, age: float, hd := false) -> Dictionary:
	var c: Dictionary = fx.get(effect, {})
	if c.is_empty() or (not bool(c.loop) and age * float(c.fps) >= float(c.frames)):
		return {}
	var p := pick(c, int(age * float(c.fps)) % int(c.frames), 0, Color.WHITE, hd)
	if not p.is_empty():
		p["page"] = PAGE + int(p.rec.page)
	return p


# ------------------------------------------------------------------ drawing (called by entity_layer)

## Is a static outside the normal cull rectangle still partly on the screen?
func near(e: Dictionary, vr: Rect2, gs: Vector2) -> bool:
	var b = blds.get(String(e.get("def", "")))
	return b != null and vr.grow(float((b.foot as Vector2i).x + (b.foot as Vector2i).y) * 32.0).has_point(gs)


static func _x(sn: Dictionary, part: String, id: int) -> Dictionary:
	var s = (sn.get("g71", {}) as Dictionary).get("strike13")
	return (s as Dictionary).get(part, {}).get(id, {}) if s is Dictionary else {}


## Draws a building of this file. True when it is one (also while its first sheet still loads).
func building(el, e: Dictionary, id: int, gs: Vector2, gd: Vector2, col: Color, mod: Color, t: float, sn: Dictionary) -> bool:
	var def := String(e.get("def", ""))
	if not has_building(def):
		return false
	var b: Dictionary = blds[def]
	var night: bool = el.mv != null and "fac_atmo7" in el.mv and el.mv.fac_atmo7 != null and el.mv.fac_atmo7.night_amount() > NIGHT_FROM
	var picks := building_picks(def, e, _x(sn, "b", id), side_of(e), night, t)
	if def == HANGAR and not _walker.has(int(e.owner)):   # what walks out of it is read before the door opens
		_walker[int(e.owner)] = true
		el.art.prefetch("a_juggernaut", int(e.owner), 0, col, String(el._ck.get(int(e.owner), "x")))
	if b.has("pad_variants") and not bool(e.get("built", true)):
		mod = Color(mod.r * SITE_DARK, mod.g * SITE_DARK, mod.b * SITE_DARK, mod.a)
	if night and String(picks[0][0]).ends_with("_night"):
		# these pictures are painted at night already: take the match's night tint out, or they would be darkened twice
		var nt: Color = el.mv.fac_atmo7._tint()
		mod = Color(mod.r / maxf(nt.r, 0.05), mod.g / maxf(nt.g, 0.05), mod.b / maxf(nt.b, 0.05), mod.a)
	_draw_picks(el, id, b, picks, gs, gd, col, mod)
	return true


## Draws the remains of a building or drone of this file. True when it is one.
func wreck(el, e: Dictionary, id: int, gs: Vector2, gd: Vector2, col: Color, mod: Color, tick: int, hz: float) -> bool:
	var def := String(e.get("def", ""))
	if has_unit(def):
		var cells: Dictionary = units[def].cells
		var row := ViewFacing.sheet_row(posmod(roundi(float(e.get("facing", 0.0)) / ArtCatalog.FACING_STEP), 8))
		var fr := int(float(tick - int(e.get("tick", 0))) / hz * float(cells.death.fps))
		var c: Dictionary = cells.death if fr < int(cells.death.frames) else cells.wreck
		var p := pick(c, clampi(fr, 0, int(c.frames) - 1), row_index(c.rows, row), col, _hd(el))
		if not p.is_empty():
			el._push(0, gs.y, PAGE + int(p.rec.page), p.src, gd + p.off, p.size, mod)
		return true
	if has_building(def) and blds[def].kind == "level":
		_draw_picks(el, id, blds[def], [["ruin_l%d" % clampi(int(e.get("level", 1)), 1, 3 if def == "a_ugv_works" else 2), 0]], gs, gd, col, mod)
		return true
	return false


func _hd(el) -> bool:
	return el.mv != null and el.mv.camera != null and float(el.mv.camera.zoom.x) >= HD_FROM


func _draw_picks(el, id: int, b: Dictionary, picks: Array, gs: Vector2, gd: Vector2, col: Color, mod: Color) -> void:
	var hd := _hd(el)
	var got := _ready(b, picks, col, hd)
	if got.is_empty():      # the previous picture of the same building until the new sheet is ready
		el._far_pend = true
		if _last.has(id):
			got = _ready(b, _last[id], col, hd)
		if got.is_empty():
			return
	else:
		_last[id] = picks
	var flip: bool = b.kind == "level" and mirrored()
	var wh: Vector2i = b.foot
	if int(ViewUtil.view_facing) & 1:
		wh = Vector2i(wh.y, wh.x)
	for p in got:
		_strips(el, p, wh, flip, gs, gd, mod, b.has("pad_variants") or b.has("state_names"))
		if b.has("state_names"):
			_hall(el, p, gs, gd, mod)


func _ready(b: Dictionary, picks: Array, col: Color, hd: bool) -> Array:
	var out := []
	for q in picks:
		var c = b.cells.get(q[0])
		if c == null:
			continue
		var p := pick(c, int(q[1]), 0, col, hd)
		if p.is_empty():
			return []
		out.append(p)
	return out


## Depth of the building in the screen column dx pixels from its centre, relative to the centre: half way between the
## back and front edge of the footprint there. 0 everywhere for a square.
## back = its back edge there: for a building that vehicles drive onto (the Drop Facility's apron), they stand on the picture.
static func strip_depth(wh: Vector2i, dx: float, back := false) -> float:
	var hw := float(wh.x) * 0.5
	var hh := float(wh.y) * 0.5
	var d := clampf(dx / 32.0, -(hw + hh), hw + hh)
	if back:
		return 16.0 * (2.0 * maxf(-hh, -hw - d) + d)
	return 16.0 * (maxf(-hh, -hw - d) + minf(hh, hw - d) + d)


## A unit beside a long wall must sort against the part of the building it stands at, so the picture is cut into
## columns that carry their own depth. Neighbours with the same depth stay one piece.
func _strips(el, p: Dictionary, wh: Vector2i, flip: bool, gs: Vector2, gd: Vector2, mod: Color, back := false) -> void:
	var sz: Vector2 = p.size
	var left: float = -(p.off.x + sz.x) if flip else p.off.x
	var k: float = p.src.size.x / sz.x
	var page := PAGE + int(p.rec.page)
	var x := left
	var end := left + sz.x
	while x < end:
		var dep := int(strip_depth(wh, (floorf(x / STRIP) + 0.5) * STRIP, back))
		var x2 := minf((floorf(x / STRIP) + 1.0) * STRIP, end)
		while x2 < end and int(strip_depth(wh, x2 + STRIP * 0.5, back)) == dep:
			x2 = minf(x2 + STRIP, end)
		var sx := (end - x2 if flip else x - left) * k
		el._push(0, gs.y + float(dep), page, Rect2(p.src.position + Vector2(sx, 0.0), Vector2((x2 - x) * k, p.src.size.y)),
			gd + Vector2(x, p.off.y), Vector2((x - x2) if flip else (x2 - x), sz.y), mod)
		x = x2


## Where the wall of the R&D Hangar's hall that looks at the apron meets the ground, on the screen from the building's centre, left to
## right, going on along the hall's side; empty when the apron lies in front of the hall.
static func hall_line() -> PackedVector2Array:
	var o := ViewUtil.iso(Vector2.ZERO)
	var a := ViewUtil.iso(Vector2(1.0, -2.0)) - o
	var b := ViewUtil.iso(Vector2(1.0, 1.9)) - o
	var in_ward := ViewUtil.iso(Vector2(-3.6, 0.0)) - o
	if in_ward.y < 0.0:
		return PackedVector2Array()
	var far := a if a.y < b.y else b
	var pts := [a, b, far + in_ward]
	pts.sort_custom(func(p, q): return p.x < q.x)
	return PackedVector2Array(pts)


const HALL_H := 112.0   # height of that wall in the picture


## Seen from behind, the hall hides what stands on the apron: its part of the picture is drawn once more, in front of it.
func _hall(el, p: Dictionary, gs: Vector2, gd: Vector2, mod: Color) -> void:
	var l := hall_line()
	if l.is_empty():
		return
	var k: float = p.src.size.x / p.size.x
	var x := ceilf(l[0].x / 4.0) * 4.0
	while x < l[2].x:
		var i := 0 if x < l[1].x else 1
		var y := lerpf(l[i].y, l[i + 1].y, (x - l[i].x) / (l[i + 1].x - l[i].x))
		var top := roundf(y - HALL_H)
		var sy: float = top - p.off.y
		el._push(0, gs.y + y, PAGE + int(p.rec.page), Rect2(p.src.position + Vector2(x - p.off.x, sy) * k, Vector2(4.0, p.size.y - sy) * k),
			gd + Vector2(x, top), Vector2(4.0, p.size.y - sy), mod)
		x += 4.0


## Draws a drone. True when it is one. y = its depth.
func unit(el, id: int, def: String, fl: int, row: int, sp: Vector2, y: float, layer: int, col: Color, mod: Color, t: float, sn: Dictionary) -> bool:
	if not has_unit(def):
		return false
	var x := _x(sn, "u", id)
	var st := unit_state(def, fl, x)
	var s = _since.get(id)
	if s == null or s[0] != st:
		s = [st, t]
		_since[id] = s
	var hd := _hd(el)
	var c: Dictionary = units[def].cells[st]
	var fr: int
	if x.has("k") and st == String(x.get("st", "")):
		fr = _k_frame(c, float(x.k))
	elif bool(c.loop) or st.begins_with("fire"):
		fr = int((t - float(s[1])) * float(c.fps) + (float(id) * 0.37 if st == "idle" or st == "move" else 0.0)) % int(c.frames)
	else:
		fr = mini(int((t - float(s[1])) * float(c.fps)), int(c.frames) - 1)
	var ri := row_index(c.rows, row)
	var p := pick(c, fr, ri, col, hd)
	if p.is_empty() and _last.has(id):      # the state before, until this one is loaded
		c = units[def].cells[_last[id]]
		fr = 0
		ri = row_index(c.rows, row)
		p = pick(c, fr, ri, col, hd)
	elif not p.is_empty():
		_last[id] = st
	if p.is_empty():
		return true
	el._push(layer, y, PAGE + int(p.rec.page), p.src, sp + p.off, p.size, mod)
	for o in [["w3", "ow"], ["a3", "oa"]]:
		if bool(x.get(o[0], false)) and c.over.has(o[1]):
			var q := pick(c, (fr | 2) if o[1] == "ow" and st.begins_with("fire") and LASER_TIP.has(def) else fr, ri, col, hd, o[1])
			if not q.is_empty():
				el._push(layer, y, PAGE + int(q.rec.page), q.src, sp + q.off, q.size, mod)
	return true


## entity_layer's draw loop: one item whose page is one of ours.
func draw(ci: CanvasItem, page: int, dst: Rect2, src: Rect2, mod: Color) -> void:
	var r = pages[page - PAGE] if page - PAGE < pages.size() else null
	if r != null:
		ci.draw_texture_rect_region(r.tex, dst, src, mod)
