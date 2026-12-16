extends RefCounted
## G13 LOG-01a: the link portal on the bunker floor (CONTRACTS C13, R13). Every size, pivot, frame count, frame rate,
## draw class and sort key comes from assets/art/g13_portal/manifest.json, so new pictures drop in without code changes.
## Draw order per state: docs/g13/portal/SPRITES.md. Reads the world, never writes it.
##   info()   -> what one portal wing looks like now (a plain Dictionary, no drawing)
##   parts()  -> the sprite names that look needs, in two lists (ground, sorted)
##   draw_ground / draw_part -> the pictures; the floor view sorts the `sorted` parts with its units.

const Content13 = preload("res://sim/systems/content13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const DIR := "res://assets/art/g13_portal/"
const KEY := "network13"
const PORTAL := "portal"
const LEAF_SHUT := 8.0       # leaf frames 0 open .. 8 shut
const BOOM_UP := 7.0         # boom frames 0 down .. 7 up
const SWING_HZ := 6.0        # frames a second for the closing and raising sheets (the manifest gives them no rate)
const RED := Color("e0605a")
const AMBER := Color("e3a83a")

var man: Dictionary = {}     # name -> manifest record
var tex: Dictionary = {}     # name -> Texture2D
var loaded := false


func load_art() -> void:
	if loaded:
		return
	loaded = true
	var p := DIR + "manifest.json"
	if not FileAccess.file_exists(p):
		return
	var m = JSON.parse_string(FileAccess.get_file_as_string(p))
	if not (m is Dictionary):
		return
	man = m.get("props", {})
	for name in man:
		var t := _load_tex(DIR + String(man[name].file))
		if t != null:
			tex[name] = t


static func _load_tex(path: String) -> Texture2D:
	if FileAccess.file_exists(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		var im := Image.new()
		if not bytes.is_empty() and im.load_png_from_buffer(bytes) == OK:
			return ImageTexture.create_from_image(im)
	return null


static func on(w) -> bool:
	return w != null and w.sys_state.has(KEY)


static func zone(work: Dictionary) -> String:
	return "w" if Vector2i(work.origin).y >= 0 else "n"


## What the portal wing `work` on `floor` looks like. look: dig | shell | fit | launch | service | blocked.
## {pid, look, rubble, green, label, color, zone, origin, eye, link, boring}
static func info(w, floor: Dictionary, work: Dictionary) -> Dictionary:
	var def := Content13.template(PORTAL)
	var out := {"pid": int(work.id), "look": "dig", "rubble": false, "green": false, "label": "", "color": AMBER,
		"zone": zone(work), "origin": Vector2(work.origin), "link": {}, "boring": false}
	out.eye = (out.origin as Vector2) + (def.get("bay", Vector2(2.5, 0.8)) as Vector2)
	match String(work.state):
		"digging", "fault":
			return out
		"fitting":
			out.look = "shell" if float(work.get("fit_ticks", 0)) > float(def.get("fit_ticks", 1)) * 0.5 else "fit"
			return out
	out.look = "service"
	var net: Dictionary = w.sys_state[KEY]
	var pid := int(work.id)
	var link: Dictionary = net.links.get(int((net.portals.get(pid, {}) as Dictionary).get("link", -1)), {})
	out.link = link
	var state := String(link.get("state", ""))
	var raid := floor.has("raid") or floor.has("occupied_by")
	var bore: Dictionary = link.get("bore", {})
	var lining: Dictionary = link.get("lining", {})
	if state in ["blocked", "collapsed", "severed"] or raid:
		out.look = "blocked"
		out.rubble = state == "collapsed"
		out.color = RED
		out.label = "LINK COLLAPSED" if state == "collapsed" else "LINK SEVERED" if state == "severed" else "LINK BLOCKED" if state == "blocked" else "SEALED: RAID"
		return out
	if state == "boring" and not bore.is_empty() and int(bore.get("from", -1)) == pid:
		out.look = "launch"
		out.boring = true
		var span: Array = bore.get("span", [])
		var re := span.size() == 2
		var done := int(bore.done) - (int(span[0]) if re else 0)
		var length := (int(span[1]) - int(span[0]) + 1) if re else int(link.length)
		out.label = "%s %d/%d tiles" % ["Re-boring" if re else "Boring", done, length]
		if String(bore.get("pause", "")) != "":
			out.label += "  ·  " + String(bore.pause)
			out.color = RED
		elif Links13.arriving(w, link):
			out.label += "  ·  the Leviathan is moving into place"
	elif not lining.is_empty() and int(lining.get("from", -1)) == pid and state == "open" and not bool(link.get("lined", false)):
		out.look = "launch"
		out.boring = true
		out.label = "Lining %d/%d tiles" % [int(lining.done), int(link.length)]
		if String(lining.get("pause", "")) != "":
			out.label += "  ·  " + String(lining.pause)
			out.color = RED
		elif Links13.arriving(w, link):
			out.label += "  ·  the Atlas is moving into place"
	elif state == "boring":
		out.label = "Boring from the far end"
	out.green = not link.is_empty() and Links13.usable(w, link)
	return out


## Every portal wing on this floor, as info() records. [] when G13 is off.
static func scan(w, floor: Dictionary) -> Array:
	var out: Array = []
	if not on(w) or floor.is_empty():
		return out
	for work in floor.get("works", []):
		if String(work.get("template", "")) == PORTAL:
			out.append(info(w, floor, work))
	return out


## Vehicles that came back from a link and stand at this floor's portal because nothing fits: [{unit, cell, reason, trip}].
static func waiting(w, entrance: Dictionary, floor: Dictionary) -> Array:
	var out: Array = []
	if not on(w) or floor.is_empty():
		return out
	var net: Dictionary = w.sys_state[KEY]
	var ids: Array = net.trips.keys()
	ids.sort()
	for id in ids:
		var t: Dictionary = net.trips[id]
		if String(t.phase) != "at_portal" or int(t.from) != int(entrance.id) or (t.get("unit", {}) as Dictionary).is_empty():
			continue
		var portal: Dictionary = net.portals.get(int(t.portal), {})
		if int(portal.get("floor_id", -1)) != int(floor.id):
			continue
		out.append({"unit": t.unit, "cell": Links13.eye(w, int(t.portal)), "reason": String(t.get("reason", "")), "trip": int(id)})
	return out


## Sprite names a look needs: {ground: [names], sorted: [{name, mode}]}. mode: still | anim | leaf | boom.
static func parts(i: Dictionary) -> Dictionary:
	var z := "_" + String(i.zone)
	var look := String(i.look)
	var ground: Array = []
	var sorted: Array = []
	match look:
		"dig": ground = ["build_dig"]
		"shell": ground = ["build_shell"]
		"fit": ground = ["build_fit"]
		"launch": ground = ["apron_launch", "back_launch"]
		"service": ground = ["apron_service", "back_service"]
		_: ground = ["apron_blocked", "back_service"]
	if look in ["dig", "shell", "fit"]:
		return {"ground": _named(ground, z), "sorted": []}
	for s in ["wall_far", "wall_near", "sign"]:
		sorted.append({"name": s, "mode": "still"})
	for k in 5:
		sorted.append({"name": "wall_pipes_%d" % k, "mode": "still"})
	sorted.append({"name": "leaf_w", "mode": "leaf"})
	sorted.append({"name": "leaf_e", "mode": "leaf"})
	sorted.append({"name": "boom_a", "mode": "boom"})
	sorted.append({"name": "boom_b", "mode": "boom"})
	sorted.append({"name": "cab_alarm" if look == "blocked" else "cab_ok", "mode": "anim"})
	sorted.append({"name": "booth_launch" if look == "launch" else "booth_service", "mode": "anim"})
	for k in 5:
		sorted.append({"name": "front_east_%d" % k, "mode": "still"})
		sorted.append({"name": "gantry_%d" % k, "mode": "still"})
	var lamp := "green" if bool(i.green) else "red"
	sorted.append({"name": "sig_out_" + lamp, "mode": "still"})
	sorted.append({"name": "sig_inn_" + lamp, "mode": "still"})
	if look == "launch":
		for n in ["fan_stand", "skip", "duct"]:
			sorted.append({"name": n, "mode": "still"})
		for n in ["fan_blades", "belt", "beacon"]:
			sorted.append({"name": n, "mode": "anim"})
	if bool(i.rubble):
		sorted.append({"name": "rubble", "mode": "still"})
	for s in sorted:
		s.name = String(s.name) + z
	return {"ground": _named(ground, z), "sorted": sorted}


static func _named(list: Array, z: String) -> Array:
	var out: Array = []
	for n in list:
		out.append(String(n) + z)
	return out


## Where the leaves and booms belong: shut when sealed, booms up only in service (down while launching).
static func targets(i: Dictionary) -> Vector2:
	var look := String(i.look)
	return Vector2(LEAF_SHUT if look == "blocked" else 0.0, BOOM_UP if look == "service" else 0.0)


## Moves each portal's leaf and boom frames toward their targets (a closing or raising play). A new portal starts there.
static func step_anim(anim: Dictionary, infos: Array, dt: float) -> void:
	var live := {}
	for i in infos:
		var pid := int(i.pid)
		live[pid] = true
		var t := targets(i)
		if not anim.has(pid):
			anim[pid] = {"leaf": t.x, "boom": t.y}
			continue
		var a: Dictionary = anim[pid]
		a.leaf = move_toward(float(a.leaf), t.x, SWING_HZ * dt)
		a.boom = move_toward(float(a.boom), t.y, SWING_HZ * dt)
	for pid in anim.keys():
		if not live.has(pid):
			anim.erase(pid)


## One picture at the portal's origin. `clock` seconds drive the sheets that play on their own.
func draw_part(canvas: CanvasItem, i: Dictionary, name: String, mode: String, clock: float, a: Dictionary, mod: Color) -> void:
	var t: Texture2D = tex.get(name)
	if t == null:
		return
	var rec: Dictionary = man[name]
	var frames := maxi(1, int(rec.frames))
	var frame := 0
	match mode:
		"anim":
			frame = int(clock * float(rec.get("hz", 4.0))) % frames
		"leaf", "boom":
			frame = clampi(int(roundf(float(a.get(mode, 0.0)))), 0, frames - 1)
	var o: Vector2 = i.origin
	var at := Vector2((o.x - o.y) * 32.0, (o.x + o.y) * 16.0) - Vector2(float(rec.pivot[0]), float(rec.pivot[1]))
	var cw := float(rec.w)
	if frames == 1:
		canvas.draw_texture(t, at, mod)
	else:
		canvas.draw_texture_rect_region(t, Rect2(at, Vector2(cw, float(rec.h))), Rect2(cw * frame, 0.0, cw, float(rec.h)), mod)


## Sort key of a part in the floor view's item list: origin.x + origin.y + the manifest key.
func key_of(i: Dictionary, name: String) -> float:
	var o: Vector2 = i.origin
	return o.x + o.y + float(man.get(name, {}).get("key", 0.0))


func draw_ground(canvas: CanvasItem, i: Dictionary, mod: Color) -> void:
	var order: Array = []
	for n in parts(i).ground:
		order.append([float(man.get(n, {}).get("order", 0.0)), n])
	order.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	for o in order:
		draw_part(canvas, i, String(o[1]), "still", 0.0, {}, mod)
