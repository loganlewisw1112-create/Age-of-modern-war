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
const LEAF_HZ := 3.0         # frames a second when the manifest gives a leaf no rate: 9 frames, a 3 s close
const BOOM_HZ := 4.0         # the same for a boom: 8 frames, a 2 s lower or raise
const BLINK_HZ := 2.0        # alarm lamps: lit and dark this many times a second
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
		"zone": zone(work), "origin": Vector2(work.origin), "link": {}, "boring": false, "lined": false}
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
	out.lined = state == "open" and bool(link.get("lined", false))
	if bool(out.lined) and out.label == "":
		out.label = "LINED LINK"   # words only: the mouth's own art has no unlined version yet (B-029, needs an art pass)
		out.color = Color("86c85e")
	return out


## What the crews are doing while a portal wing is fitted out: the shell (first half of the fit-out) and the fit are different jobs.
static func stage_words(look: String) -> String:
	return "SPRAYING THE LINING" if look == "shell" else "FITTING OUT THE GATE"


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
	var lamp_mode := "blink" if look == "blocked" else "still"   # the lane lamps flash red while the link is shut
	sorted.append({"name": "sig_out_" + lamp, "mode": lamp_mode})
	sorted.append({"name": "sig_inn_" + lamp, "mode": lamp_mode})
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


## Frames a second the leaves and booms swing at, from the manifest (x leaf, y boom).
func swing_rates(zone: String) -> Vector2:
	return Vector2(float(man.get("leaf_w_" + zone, {}).get("hz", LEAF_HZ)), float(man.get("boom_a_" + zone, {}).get("hz", BOOM_HZ)))


## Moves each portal's leaf and boom frames toward their targets, by game time (`tick`): a closing or raising play that
## stops when the game is paused. A portal the view has not been looking at (first sight, another floor, a hidden bunker view,
## a loaded game) starts at the finished position, so nothing replays; only a change seen happening plays.
static func step_anim(anim: Dictionary, infos: Array, tick: int, frame: int, rates := Vector2(LEAF_HZ, BOOM_HZ)) -> void:
	var live := {}
	for i in infos:
		var pid := int(i.pid)
		live[pid] = true
		var t := targets(i)
		var a: Dictionary = anim.get(pid, {})
		if a.is_empty() or frame - int(a.frame) > 1 or tick < int(a.tick):
			anim[pid] = {"leaf": t.x, "boom": t.y, "tick": tick, "frame": frame}
			continue
		var dt := float(tick - int(a.tick)) * SimWorld.DT
		a.leaf = move_toward(float(a.leaf), t.x, rates.x * dt)
		a.boom = move_toward(float(a.boom), t.y, rates.y * dt)
		a.tick = tick
		a.frame = frame
	for pid in anim.keys():
		if not live.has(pid):
			anim.erase(pid)


## Which frame of a part shows now: -1 = not drawn this instant (a blinking lamp that is dark).
static func frame_of(rec: Dictionary, mode: String, clock: float, a: Dictionary) -> int:
	var frames := maxi(1, int(rec.get("frames", 1)))
	match mode:
		"anim":
			return int(clock * float(rec.get("hz", 4.0))) % frames
		"leaf", "boom":
			return clampi(int(roundf(float(a.get(mode, 0.0)))), 0, frames - 1)
		"blink":
			return 0 if int(clock * BLINK_HZ * 2.0) % 2 == 0 else -1
	return 0


## A vehicle driving through the ring of a portal wing (B-026), from the trip's own hold: {cell, plane, zone, key_cell}.
## kind "emerge": out of the mouth to the eye over `drive` ticks from `start`; "enter": from the eye into the dark, ending at `start + drive`.
static func ring_drive(kind: String, zone: String, tick: int, start: int, drive: int, run: float, eye: Vector2) -> Dictionary:
	var dir := Vector2(1, 0) if zone == "w" else Vector2(0, 1)
	var d := float(maxi(1, drive))
	var p := clampf(float(tick - start) / d, 0.0, 1.0)
	var back := run * (1.0 - p) if kind == "emerge" else run * p
	var plane := (eye.x if zone == "w" else eye.y) - 0.8
	return {"cell": eye - dir * back, "plane": plane, "zone": zone, "key_cell": eye}


## A convex polygon cut by the half-plane a*x + b*y + c >= 0 (Sutherland-Hodgman).
static func cut_half(poly: PackedVector2Array, a: float, b: float, c: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := poly.size()
	for k in n:
		var p: Vector2 = poly[k]
		var q: Vector2 = poly[(k + 1) % n]
		var fp := a * p.x + b * p.y + c
		var fq := a * q.x + b * q.y + c
		if fp >= 0.0:
			out.append(p)
		if (fp >= 0.0) != (fq >= 0.0):
			out.append(p.lerp(q, fp / (fp - fq)))
	return out


## Convex hull of points (monotone chain).
static func hull(pts: Array) -> PackedVector2Array:
	var p: Array = pts.duplicate()
	p.sort_custom(func(u, v): return u.x < v.x or (u.x == v.x and u.y < v.y))
	var h: Array = []
	for pass_n in 2:
		var start := h.size()
		for q in p:
			while h.size() >= start + 2 and ((h[-1] - h[-2]) as Vector2).cross((q - h[-2]) as Vector2) <= 0.0:
				h.pop_back()
			h.append(q)
		h.pop_back()
		p.reverse()
	return PackedVector2Array(h)


## The ring's opening, from the portal art (tools/art/g13_floor_portal.gd EYE_R, EYE_Z; 4 m a tile, 9.8 px a metre of height):
## a circle of 4.2 m radius on the wall's plane, its centre 4.6 m up, so its lowest point is at the floor.
const OPEN_R := 1.05          # tiles: the opening's radius across the tunnel
const OPEN_RZ := 41.16        # px: the same radius upright
const OPEN_ZC := 45.08        # px: height of its centre
const OPEN_REACH := 12.0      # tiles the visible region runs out of the wall, far past any vehicle
const SHADOW := 0.15          # tiles of floor shadow kept beside the vehicle


## What shows of a vehicle driving through a ring (B-026): the area the opening sweeps from the wall's plane out along the tunnel's
## axis into the room, far past the vehicle. A point in front of the wall is only ever hidden by the wall, so the nose, sides, roof and
## shadow in front of the plane are all kept; what is inside the tunnel shows only through the hole and never over the ring or the wall.
## The section is the round opening joined to the vehicle's floor corners (so the cut follows the circle, with a bevel at the floor); a vehicle bigger than the opening (Leviathan) gets the circle alone (it
## shows only through the opening, shaved to it, and is whole once it is wholly in front). `centre` is the vehicle's centre cell, `half_len` its half length along the tunnel;
## `open_across` is the opening's centre across the tunnel (default: the vehicle's own line). `rect` (the picture, view pixels) is cut
## to the region. Empty when the vehicle is wholly behind the plane; the whole picture when it is wholly in front.
static func clip_hull(rect: Rect2, zone: String, plane: float, centre: Vector2, half_len: float, hw: float, h: float, open_across := INF) -> PackedVector2Array:
	var west := zone == "w"
	var along := centre.x if west else centre.y
	var across := (centre.y if west else centre.x) if open_across == INF else open_across
	var full := PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)])
	if along - half_len >= plane:
		return full
	if along + half_len <= plane:
		return PackedVector2Array()
	var wide := hw + SHADOW
	var section: Array = []
	if hw <= OPEN_R and h <= OPEN_ZC + OPEN_RZ:   # the vehicle stands on the floor, the circle only touches it: keep its floor corners
		section.append_array([Vector2(-wide, 0.0), Vector2(wide, 0.0)])
	for k in 48:   # a vehicle bigger than the opening (Leviathan) shows only through it: the round cut, never a box over the wall (fx6)
		var a := TAU * float(k) / 48.0
		section.append(Vector2(OPEN_R * cos(a), OPEN_ZC + OPEN_RZ * sin(a)))
	var pts: Array = []
	for t in [0.0, OPEN_REACH]:
		for q in section:
			var c: float = across + q.x
			var x: float = plane + t if west else c
			var y: float = c if west else plane + t
			pts.append(Vector2((x - y) * 32.0, (x + y) * 16.0 - q.y))
	var poly := hull(pts)
	for e in [[1.0, 0.0, -rect.position.x], [-1.0, 0.0, rect.end.x], [0.0, 1.0, -rect.position.y], [0.0, -1.0, rect.end.y]]:
		if poly.size() < 3:
			break
		poly = cut_half(poly, e[0], e[1], e[2])
	return poly


## `from` turned toward `to` by at most `step` radians (the shorter way round).
static func turn_toward(from: float, to: float, step: float) -> float:
	var d := angle_difference(from, to)
	return to if absf(d) <= step else wrapf(from + signf(d) * step, -PI, PI)


## One picture at the portal's origin. `clock` seconds drive the sheets that play on their own.
func draw_part(canvas: CanvasItem, i: Dictionary, name: String, mode: String, clock: float, a: Dictionary, mod: Color) -> void:
	var t: Texture2D = tex.get(name)
	if t == null:
		return
	var rec: Dictionary = man[name]
	var frames := maxi(1, int(rec.frames))
	var frame := frame_of(rec, mode, clock, a)
	if frame < 0:
		return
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
