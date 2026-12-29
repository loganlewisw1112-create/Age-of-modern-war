extends SceneTree
## Art upgrade import (owner 2026-12-11): builds full game sprite sets for the upgraded Human A vehicles with the
## game's own REBUILD12 pipeline (res://tools/art/g12_rb.gd) from the lane file in this folder (up14_models.gd, made
## by gen_lane.py). Each unit's LIVE manifest entry in the older art groups is its baseline, so the new picture stands
## where the old one stood. Writes only to --out, which must be an absolute folder outside assets/.
##   godot --headless --path . -s tools/art/g14_upgrade/up14_run.gd -- --ids=mbt,ifv "--out=<abs dir>"
## Prints "UP14 <id> ok ..." or "UP14_FAIL <id>: <why>" per unit. Then install with g14_up_install.gd.
const RB = preload("res://tools/art/g12_rb.gd")
const MESH = preload("res://tools/art/g7_cn_mesh.gd")
const A12 := ["idle12_", "move12_", "fire12_", "reload12_", "turn_l12", "turn_r12", "turnstep12"]
const A61_DROP := ["idle12", "move12", "fire12", "reload12", "turn_l12", "turn_r12", "turnstep12", "motion12", "move12_tile", "kick12"]
const GROUPS := ["g12_anim", "g12_fit", "g12_machine", "g12_catalog", "g12_borers", "g12_roster", "g71_fleet", "g71_special", "g71_siege",
	"g71_cn", "g71_army", "g71_defences", "g71_fires", "g8_supply", "g7_vanta", "g7_cn", "drone7", "g61_bearer", "g6_units", "g5_air", "g5_units"]


func _init() -> void:
	var dir := ""
	var lane := ""
	var ids: Array = []
	var outn := "out14"
	for x in OS.get_cmdline_user_args():
		var s := String(x)
		if s.begins_with("--dir="):
			dir = s.substr(6)
		elif s.begins_with("--lane="):
			lane = s.substr(7)
		elif s.begins_with("--out="):
			outn = s.substr(6)
		elif s == "--near":
			load("res://tools/art/g14_upgrade/upg_work14.gd").other_side = true
		elif s.begins_with("--ids="):
			ids = Array(s.substr(6).split(",", false))
	if dir == "":
		dir = "res://tools/art/g14_upgrade"
	if lane == "":
		lane = "up14_models.gd"
	if ids.is_empty() or outn.contains("/assets/"):
		print("UP14 needs --ids=<a,b> and --out=<abs dir> outside assets/")
		quit(1)
		return
	RB.libs()
	var scr: GDScript = load(dir.path_join(lane))
	var cm: Dictionary = scr.get_script_constant_map()
	var DR: GDScript = load(dir.path_join("upg_drop14.gd"))
	var PT: GDScript = load(dir.path_join("up14_parts.gd"))
	for id in cm.UNITS:
		var u: Dictionary = cm.UNITS[id]
		if DR.LIFTS.has(id):   # the troop drop and the rescue hoist: their frames' poses fit this model
			u = u.duplicate(true)
			(u.frames as Dictionary).merge(DR.frames(id, u, Vector2(float(u.off[0]), float(u.off[1]))), true)
		RB._libs[String(id)] = {"lib": scr, "u": u, "file": dir.path_join(lane)}
	var units := {}
	for id in ids:
		for g in GROUPS + ["BASE"]:
			var gd := "res://assets/art/%s/" % g
			if g == "BASE":
				gd = "res://assets/generated/"
			if not FileAccess.file_exists(gd + "manifest.json"):
				continue
			var man = JSON.parse_string(FileAccess.get_file_as_string(gd + "manifest.json"))
			var sp = (man.get("vehicles", {}) as Dictionary).get(id) if man is Dictionary else null
			if not (sp is Dictionary):
				continue
			var b := {"sp": sp, "dir": ProjectSettings.globalize_path(gd)}
			var used := {}
			var rs: Array = []
			for r in 8:
				var oc: Image = RB.old_cell(b, "idle", r)
				var ur := oc.get_used_rect() if oc != null else Rect2i()
				rs.append([ur.position.x, ur.position.y, ur.size.x, ur.size.y])
			used["idle"] = rs
			var e: Dictionary = (sp as Dictionary).duplicate(true)
			var fr: Array = []
			for nm in e.frames:
				var keep := true
				for pre in A12:
					if String(nm).begins_with(pre):
						keep = false
				if keep:
					fr.append(nm)
			e.frames = fr
			var a61: Dictionary = e.get("anim61", {})
			for k in A61_DROP:
				a61.erase(k)
			for k in ["hd", "spin12", "anim12", "rebuilt12", "anim12_unarmed"]:
				e.erase(k)
			units[id] = {"group": g, "sec": "vehicles", "entry": e, "used": used}
			print("UP14 %s baseline from %s cell=%dx%d frames=%s" % [id, g, int(e.fw), int(e.fh), str(fr)])
			break
	for id in ids:      # not in the game yet: a blank baseline, frames by kind
		if units.has(id) or not cm.UNITS.has(id):
			continue
		var uk := String(cm.UNITS[id].kind)
		var fr: Array = ["idle", "move", "fire", "track_1", "track_2", "recoil", "damaged"]
		if ["heli", "tilt", "quad", "fan", "prop", "jet"].has(uk):
			fr = ["idle", "move", "fire", "idle_b", "move_b", "landed", "parked", "bank_l", "bank_r", "damaged"]
		var e := {"file": "units/%s.png" % id, "mask": "units/%s_mask.png" % id, "fw": 64, "fh": 64, "pivot": [32, 40], "facings": 8, "frames": fr}
		units[id] = {"group": "staged", "sec": "vehicles", "entry": e, "used": {}}
		print("UP14 %s staged: no old picture" % id)
	RB._snap = {"units": units}
	var out := outn.replace("\\", "/") if (outn.contains(":") or outn.begins_with("/")) else dir.path_join(outn)
	DirAccess.make_dir_recursive_absolute(out.path_join("units"))
	DirAccess.make_dir_recursive_absolute(out.path_join("icons"))
	var man_out := {}
	if FileAccess.file_exists(out.path_join("manifest.json")):
		var pm = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("manifest.json")))
		if pm is Dictionary and pm.get("vehicles") is Dictionary:
			man_out = pm.vehicles
	for id in ids:
		var t0 := Time.get_ticks_msec()
		MESH.keep_team = bool(cm.UNITS.get(id, {}).get("keep_team", false))
		if units.has(id):
			PT.prepare(RB, String(id), units[id])
		var res: Dictionary = RB.build(String(id))
		var tries := 0
		var was: Array = [int(units[id].entry.fw), int(units[id].entry.fh), int(units[id].entry.pivot[0]), int(units[id].entry.pivot[1])] if units.has(id) else []
		while not bool(res.ok) and String(res.err).contains("measuring canvas") and tries < 14:
			# the old cell is too small to measure the new picture in: widen the baseline cell about its pivot
			tries += 1
			var ue: Dictionary = units[id].entry
			var g := 60
			ue.fw = int(ue.fw) + 2 * g
			ue.fh = int(ue.fh) + 2 * g
			ue.pivot = [float(ue.pivot[0]) + g, float(ue.pivot[1]) + g]
			for fk in units[id].used:
				for q in units[id].used[fk]:
					q[0] = int(q[0]) + g
					q[1] = int(q[1]) + g
			print("UP14 %s baseline cell widened to %dx%d (try %d)" % [id, int(ue.fw), int(ue.fh), tries])
			PT.prepare(RB, String(id), units[id])
			res = RB.build(String(id))
		if bool(res.ok) and tries > 0 and res.entry.get("rebuilt12") is Dictionary and res.entry.rebuilt12.get("cell") is Dictionary:
			res.entry.rebuilt12.cell["was"] = was   # the real old cell, not the widened measuring cell
		for line in res.log:
			print(line)
		if not bool(res.ok):
			print("UP14_FAIL %s: %s" % [id, String(res.err)])
			continue
		PT.finish(RB, String(id), units[id], res, man_out)
		for f in res.images:
			(res.images[f] as Image).save_png(out.path_join(String(f)))
		man_out[id] = res.entry
		print("UP14 %s ok files=%d cell=%dx%d frames=%d %.0fs" % [id, (res.images as Dictionary).size(), int(res.entry.fw), int(res.entry.fh),
			(res.entry.frames as Array).size(), (Time.get_ticks_msec() - t0) / 1000.0])
	var f := FileAccess.open(out.path_join("manifest.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"vehicles": man_out}, "	"))
	f.close()
	quit(0)
