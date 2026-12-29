extends RefCounted
## G13 LOG-01a: the link portal on the bunker floor (CONTRACTS C13, R13). Every size, pivot, frame count, frame rate,
## draw class and sort key comes from assets/art/g13_portal/manifest.json, so new pictures drop in without code changes.
## Draw order per state: docs/g13/portal/SPRITES.md. Reads the world, never writes it.
##   info()   -> what one portal wing looks like now (a plain Dictionary, no drawing)
##   parts()  -> the sprite names that look needs, in two lists (ground, sorted)
##   draw_ground / draw_part -> the pictures; the floor view sorts the `sorted` parts with its units.

const Content13 = preload("res://sim/systems/content13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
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
	var bay: Vector2 = def.get("bay", Vector2(2.5, 0.8))
	if String(out.zone) == "w":
		bay = Vector2(bay.y, bay.x)   # A26: a west wing is the north wing with x and y swapped, and so is its eye
	out.eye = (out.origin as Vector2) + bay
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
	if look == "blocked":   # the red alarm beacon on the door header, flashing, seen from the hall (B-061)
		sorted.append({"name": "beacon_red", "mode": "flash"})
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
		"flash":   # a two-frame lamp: lit, then its own unlit frame (the housing stays drawn)
			return 0 if int(clock * BLINK_HZ * 2.0) % 2 == 0 else mini(1, frames - 1)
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


## The ring's opening, from the portal art (tools/art/g13_floor_portal.gd EYE_R, EYE_Z; 4 m a tile, 9.8 px a metre of height; ring enlarged 2026-12-16, B-031):
## a circle of 5.6 m radius on the wall's plane, its centre 3.5 m up, cut off by the floor (the floor runs level into it): an arch whose floor chord is
## 8.74 m wide. The MB-10 Leviathan (cutter r 4.1 m centred 4.6 m up, crawler corners at 4.06 m across) passes it whole, 0.24 m clear at the crawler corner.
const OPEN_R := 1.4           # tiles: the opening's radius across the tunnel
const OPEN_RZ := 54.88        # px: the same radius upright
const OPEN_ZC := 34.3         # px: height of its centre
const OPEN_CHORD := 1.0928    # tiles: half the width of the opening at the floor (sqrt(1.4^2 - 0.875^2))
const OPEN_REACH := 12.0      # tiles the visible region runs out of the wall, far past any vehicle
const SHADOW := 0.15          # tiles of floor shadow kept beside the vehicle

## Half width across the tunnel (tiles) and height (px) of every vehicle that can use a link, all measured. Borers and the Bulwark APC: the bounds of the
## model's own faces (tools/art/g12_borer_models.gd, g12_roster_models_veh.gd, built at yaw 0, RUN/tmp/fx7/probe.gd and RUN/tmp/fx10/probe2.gd: widest |r|, highest z;
## metres, 4 m a tile, 9.8 px a metre). The other six are boxes in their sprite sources, taken from the box constants (tiles across, px up; the width is the
## widest of hull, tracks or wheels and the ground shadow; the height is the highest box, barrel or antenna):
##   ifv  tools/art/vehicles.gd: hull hy .27, wheels at .27, shadow .30; turret 12 + 4 = 16 px
##   mbt  vehicles.gd: tracks .245 + .095 = .34, hull .34; turret 11 + 5 = 16 px
##   logistics_truck  tools/art/truck.gd: cab .22, bed .23, wheels .21; cab 4.5 + 9.5 = 14, antenna 4.5 + 12 = 16.5 px
##   a_old_tank  tools/art/g3b_human_a.gd: tracks .235 + .09 = .325, hull .30, shadow .30; antenna 15 + 10 = 25 px
##   a_apc  tools/art/g4_units_a.gd: hull .19, wheels .20, shadow .21; sight 18 px
## The three machines of slice 6: measured in their hi-def sheets (the solid pixels of the two headings across the picture): the widest reach
## from the middle line, wheels and bumpers in it, and the highest pixel over it, aerials in it.
const BODY := {
	"a_mb_wraith": [0.235, 28.4], "a_mb_needle": [0.2, 33.6], "a_mb_viper": [0.185, 19.4], "a_mb_delver": [0.69, 26.5], "a_mb_badger": [0.375, 36.8],
	"a_mb_striker": [0.32, 40.2], "a_mb_watchdog": [0.8, 43.1], "a_mb_ironclad": [0.39, 29.7], "a_mb_titan": [0.53, 50.2], "a_mb_leviathan": [1.015, 84.9],
	"a_mb_phantom": [0.32, 42.7], "a_mb_atlas": [0.49, 48.8],
	"ifv": [0.30, 16.0], "mbt": [0.34, 16.0], "logistics_truck": [0.23, 16.5], "a_old_tank": [0.33, 25.0], "a_apc": [0.21, 18.0], "a_cg_apc": [0.75, 39.2],
	"a_g13_splitter": [0.275, 33.0], "a_g13_cask": [0.34, 39.5], "a_g13_ejector": [0.375, 38.0]}
const BODY_FALLBACK := [0.9, 88.0]   # a def with no measurement: as wide and tall as the opening takes (it is never shaved by a guess)


## {hw, h}: half width in tiles and height in px of a vehicle def.
static func body(def: String) -> Dictionary:
	var b: Array = BODY.get(def, BODY_FALLBACK)
	return {"hw": float(b[0]), "h": float(b[1])}


## How the light falls behind the wall plane (owner's rule 2026-12-16): what is in front of the plane keeps full light and full opacity; only what has gone
## behind it darkens, the deeper the darker. FADE_DEPTH tiles in, a part is black and clear (the lined bore has no lamp that far in), so the last of a
## vehicle fades out without a step and is never a dark opaque patch over the bore (B-034). FADE_STRIPS pieces carry the fall as vertex colours.
const FADE_DEPTH := 1.6
const FADE_STRIPS := 6
const FADE_SEEN := 0.85   # share of FADE_DEPTH after which what is left of a part is under 1/255 of its light: not drawn, so the picture ends there
const FADE_MIN := 0.9      # tiles: the light never falls to black over less than this, however short a slow, narrow vehicle's slack is (the splitter: 0.6)
const PLANE_GAP := 0.8    # tiles from the eye to the ring's plane (Trips13.EMERGE_CLEAR)


## Tiles the CENTRE of a vehicle of half length `half_len` tiles and height `h` px must be carried from the eye until the last of it (its top at the rear end)
## is as dark as the tunnel floor is at that depth: the picture's own run (the sim's run, Trips13.run_tiles, ends with the vehicle only a few
## hundredths of a tile behind the plane, long before the floor is black, so a vehicle would look darker than the floor under it; B-052). A sim run
## shorter than this is carried on by the view, at the vehicle's own speed, after it has gone into the link and before it comes out.
static func carry_run(half_len: float, h: float) -> float:
	return PLANE_GAP + half_len + FADE_SEEN * FADE_DEPTH + h / 32.0 + 0.15


## Light of a point `depth` tiles behind the plane (<= 0: in front, full), reaching black `dmax` tiles in. Always opaque (alpha 1): a vehicle going in is a picture
## blended toward the eye's black by vertex colour, never faded by alpha, so the tunnel behind cannot show through it (B-045).
static func fade_at(depth: float, dmax := FADE_DEPTH) -> Color:
	var t := clampf(depth / maxf(dmax, 0.01), 0.0, 1.0)
	var lit := (1.0 - t) * (1.0 - t) * (1.0 - t)   # cubed: the last strip a step can leave is already nearly black
	return Color(lit, lit, lit, 1.0)


## The opening's section across the tunnel, (across tiles, px up): the round from the floor on one side over the top to the floor on the other.
static func open_section(n := 48) -> Array:
	var out: Array = []
	var lo := asin(-OPEN_ZC / OPEN_RZ)
	for k in n + 1:
		var a := lo + (PI - 2.0 * lo) * float(k) / float(n)
		out.append(Vector2(OPEN_R * cos(a), maxf(OPEN_ZC + OPEN_RZ * sin(a), 0.0)))
	return out


## What shows of a vehicle driving through a ring (B-026): the area the opening sweeps from the wall's plane out along the tunnel's
## axis into the room, far past the vehicle. A point in front of the wall is only ever hidden by the wall, so the nose, sides, roof and
## shadow in front of the plane are all kept; what is inside the tunnel shows only through the hole and never over the ring or the wall.
## The section is the real opening, the round with its flat floor (open_section): every vehicle that can use a link fits it (BODY), so none is shaved while
## it straddles the wall except by the opening itself. A vehicle that fits keeps its floor shadow either side; one bigger than the opening gets the opening alone.
## `centre` is the vehicle's centre cell, `half_len` its half length along the tunnel; `open_across` is the opening's centre across the tunnel
## (default: the vehicle's own line). `rect` (the picture, view pixels) is cut to the region. Empty when the vehicle is wholly behind the plane; the whole
## picture when it is wholly in front.
static func clip_hull(rect: Rect2, zone: String, plane: float, centre: Vector2, half_len: float, hw: float, h: float, open_across := INF) -> PackedVector2Array:
	var west := zone == "w"
	var along := centre.x if west else centre.y
	var across := (centre.y if west else centre.x) if open_across == INF else open_across
	var full := PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)])
	if along - half_len >= plane:
		return full
	if along + half_len <= plane:
		return PackedVector2Array()
	return _region(rect, zone, plane, centre, hw, h, open_across)


## The picture's rect cut to the region the opening sweeps from the plane out into the room (no test of where the vehicle is).
static func _region(rect: Rect2, zone: String, plane: float, centre: Vector2, hw: float, h: float, open_across := INF) -> PackedVector2Array:
	var west := zone == "w"
	var across := (centre.y if west else centre.x) if open_across == INF else open_across
	var section: Array = open_section()
	if hw <= OPEN_CHORD and h <= OPEN_ZC + OPEN_RZ:   # it fits: keep its floor shadow beside it
		var wide := minf(hw + SHADOW, OPEN_CHORD + SHADOW)
		section.append_array([Vector2(-wide, 0.0), Vector2(wide, 0.0)])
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


## A convex polygon kept between two screen x values.
static func _between_x(poly: PackedVector2Array, lo: float, hi: float) -> PackedVector2Array:
	var out := cut_half(poly, 1.0, 0.0, -lo)
	if out.size() >= 3:
		out = cut_half(out, -1.0, 0.0, hi)
	return out


## Screen point of a world point (x, y tiles, z px up): the floor view's projection.
static func _proj(x: float, y: float, z: float) -> Vector2:
	return Vector2((x - y) * 32.0, (x + y) * 16.0 - z)


static func _signed_area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for k in poly.size():
		var p: Vector2 = poly[k]
		var q: Vector2 = poly[(k + 1) % poly.size()]
		a += p.x * q.y - q.x * p.y
	return a * 0.5


## The half-plane (a, b, c: a*x + b*y + c >= 0) on the inner side of the edge p -> q of a polygon whose signed area has the sign `sg`.
static func _inner(p: Vector2, q: Vector2, sg: float) -> Array:
	var e := q - p
	return [-e.y * sg, e.x * sg, (e.y * p.x - e.x * p.y) * sg]


## `subject` cut to the convex polygon `clip`.
static func _clip_convex(subject: PackedVector2Array, clip: PackedVector2Array) -> PackedVector2Array:
	var sg := 1.0 if _signed_area(clip) >= 0.0 else -1.0
	var out := subject
	for k in clip.size():
		var h := _inner(clip[k], clip[(k + 1) % clip.size()], sg)
		out = cut_half(out, h[0], h[1], h[2])
		if out.size() < 3:
			return PackedVector2Array()
	return out


## Depth (tiles behind the wall plane) is the point's true place along the tunnel, `plane - along`. On a face of the body box it is an affine function of the
## screen point, d = a*x + b*y + c, so every face gets exact depth at every vertex (B-046). {a, b, c} of the horizontal plane at `z` px up (top, or the ground a
## shadow lies on):
static func _depth_flat(zone: String, plane: float, z: float) -> Array:
	return [-1.0 / 64.0 if zone == "w" else 1.0 / 64.0, -1.0 / 32.0, plane - z / 32.0]


## What shows of a vehicle driving through a ring, as convex pieces {pts, cols} with a colour at each vertex, always opaque. The body is its measured box (half
## width `hw`, height `h` px, half length from `half_len`: the picture's half length less the half width, BODY and Trips13.HALF_LEN). Its three faces that the
## camera sees (the top, the side toward the camera, the end toward the camera) tile the silhouette, and on each the depth behind the wall plane is exact at
## every vertex: a part in front of the plane is one piece at full light, a part behind darkens with its own depth, cubed to black `dmax` tiles in (the
## drive's own slack lets the last of the vehicle be dark when the drive ends: FADE_DEPTH at most), and what is deeper than that is not drawn. Picture outside
## the box (the shadow, a cutter past the hull) takes the depth of the plane it is nearest to (the top above the box, the ground below). Everything is cut to the
## opening's region (_region), so nothing is drawn over the ring or the wall. `lead` is the drive's slack in tiles (Trips13.run_tiles less the eye-to-plane
## distance and the half length); 0 = a vehicle that does not drive out of sight (the full FADE_DEPTH).
static func ring_pieces(rect: Rect2, zone: String, plane: float, centre: Vector2, half_len: float, hw: float, h: float, open_across := INF, lead := 0.0) -> Array:
	var west := zone == "w"
	var along := centre.x if west else centre.y
	var lane := centre.y if west else centre.x
	var white := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	if along - half_len >= plane:
		return [{"pts": PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)]), "cols": white}]
	var bl := maxf(half_len - hw, 0.3)
	var dmax := FADE_DEPTH if lead <= 0.0 else clampf(lead + half_len - bl, FADE_MIN, FADE_DEPTH)
	if along + half_len + h / 32.0 + 0.1 <= plane - dmax * FADE_SEEN:
		return []
	var region := _region(rect, zone, plane, centre, hw, h, open_across)
	if region.size() < 3:
		return []
	var out: Array = []
	var front := along + bl   # the box's end toward the camera
	var side := lane + hw
	var cs := PackedVector2Array()   # the eight corners
	var top := PackedVector2Array()
	var sd := PackedVector2Array()
	var en := PackedVector2Array()
	for ao in [-bl, bl]:
		for lo in [-hw, hw]:
			for z in [0.0, h]:
				var wx: float = along + ao if west else lane + lo
				var wy: float = lane + lo if west else along + ao
				var pt := _proj(wx, wy, z)
				cs.append(pt)
				if z == h:
					top.append(pt)
				if lo == hw:
					sd.append(pt)
				if ao == bl:
					en.append(pt)
	var faces := [
		{"pts": hull(Array(top)), "dep": _depth_flat(zone, plane, h)},
		{"pts": hull(Array(sd)), "dep": [-1.0 / 32.0 if west else 1.0 / 32.0, 0.0, plane - side]},
		{"pts": hull(Array(en)), "dep": [0.0, 0.0, plane - front]}]
	for f in faces:
		_shade(_clip_convex(f.pts, region), f.dep, dmax, out)
	# What the picture holds outside the box: the region less the silhouette, in convex pieces (each hexagon edge's outer side, inside the edges before it).
	var hex := hull(Array(cs))
	var sg := 1.0 if _signed_area(hex) >= 0.0 else -1.0
	var mid := Vector2.ZERO
	for p in hex:
		mid += p / float(hex.size())
	var keep := region
	for k in hex.size():
		var hf := _inner(hex[k], hex[(k + 1) % hex.size()], sg)
		var beyond := cut_half(keep, -hf[0], -hf[1], -hf[2])
		if beyond.size() >= 3:
			var c := Vector2.ZERO
			for p in beyond:
				c += p / float(beyond.size())
			_shade(beyond, _depth_flat(zone, plane, h if c.y < mid.y else 0.0), dmax, out)
		keep = cut_half(keep, hf[0], hf[1], hf[2])
		if keep.size() < 3:
			break
	return out


## `poly` (convex) split by its depth d = a*x + b*y + c (`dep`): the part in front of the plane (d <= 0) as one white piece, the part behind in FADE_STRIPS bands of
## depth to `dmax` with the light of fade_at at each vertex; deeper than `dmax` is dropped. Pieces are appended to `out`.
static func _shade(poly: PackedVector2Array, dep: Array, dmax: float, out: Array) -> void:
	if poly.size() < 3:
		return
	var a: float = dep[0]
	var b: float = dep[1]
	var c: float = dep[2]
	var lo := INF
	var hi := -INF
	for p in poly:
		var d: float = a * p.x + b * p.y + c
		lo = minf(lo, d)
		hi = maxf(hi, d)
	if lo >= dmax - 0.0005:
		return
	if hi <= 0.0:
		out.append({"pts": poly, "cols": PackedColorArray(_fill(poly.size(), Color.WHITE))})
		return
	if lo < 0.0:
		var near := cut_half(poly, -a, -b, -c)
		if near.size() >= 3:
			out.append({"pts": near, "cols": PackedColorArray(_fill(near.size(), Color.WHITE))})
	var step := dmax / float(FADE_STRIPS)
	for k in FADE_STRIPS:
		var d0 := step * float(k)
		var d1 := d0 + step
		if d1 <= lo or d0 >= hi:
			continue
		var piece := cut_half(poly, a, b, c - d0)
		if piece.size() >= 3:
			piece = cut_half(piece, -a, -b, d1 - c)
		if piece.size() < 3:
			continue
		var cols := PackedColorArray()
		for q in piece:
			cols.append(fade_at(a * q.x + b * q.y + c, dmax))
		out.append({"pts": piece, "cols": cols})


static func _fill(n: int, col: Color) -> Array:
	var out: Array = []
	out.resize(n)
	out.fill(col)
	return out


## The cut record for a vehicle that stands near a mouth rather than driving through it (a borer or liner working the link, one waiting at the eye): {} when
## it is clear of the wall, else what ring_pieces needs (zone, plane, cell, key_cell, lead). Only a vehicle on the mouth's own line is cut.
static func cut_for(zone: String, eye: Vector2, cell: Vector2, half_len: float) -> Dictionary:
	var west := zone == "w"
	var plane := (eye.x if west else eye.y) - 0.8
	var along := cell.x if west else cell.y
	var lane := cell.y if west else cell.x
	if absf(lane - (eye.y if west else eye.x)) > 0.5 or along - half_len >= plane or along + half_len <= plane:
		return {}
	return {"zone": zone, "plane": plane, "cell": cell, "key_cell": eye, "lead": 0.0}


## B-330: how much of a point `ahead` tiles in front of the middle of the vehicle cut by `ring` is out in the room: 1 in front of the wall plane, falling to 0
## over OUT_FADE tiles behind it (so a plume does not switch from whole to cut in one picture).
const OUT_FADE := 0.4
static func out_share(ring: Dictionary, facing: float, ahead: float) -> float:
	var at := (ring.cell as Vector2) + Vector2.from_angle(facing) * ahead
	return clampf(1.0 - (float(ring.plane) - (at.x if String(ring.zone) == "w" else at.y)) / OUT_FADE, 0.0, 1.0)


## B-334: a straight line (a chain from a carrier's deck to its load) cut and darkened like the picture whose ring_pieces are `pieces`: [[from, to, light]].
static func line_pieces(pieces: Array, a: Vector2, b: Vector2) -> Array:
	var out: Array = []
	for pc in pieces:
		var pts: PackedVector2Array = pc.pts
		var sg := 1.0 if _signed_area(pts) >= 0.0 else -1.0
		var t0 := 0.0
		var t1 := 1.0
		for k in pts.size():
			var h := _inner(pts[k], pts[(k + 1) % pts.size()], sg)
			var da: float = h[0] * a.x + h[1] * a.y + h[2]
			var db: float = h[0] * b.x + h[1] * b.y + h[2]
			if da < 0.0 and db < 0.0:
				t1 = -1.0
				break
			if da < 0.0:
				t0 = maxf(t0, da / (da - db))
			elif db < 0.0:
				t1 = minf(t1, da / (da - db))
		if t1 - t0 > 0.0001:
			var light := Color(0, 0, 0, 0)
			for c in pc.cols:
				light += (c as Color) / float(pc.cols.size())
			out.append([a.lerp(b, t0), a.lerp(b, t1), light])
	return out


## `from` turned toward `to` by at most `step` radians (the shorter way round).
static func turn_toward(from: float, to: float, step: float) -> float:
	var d := angle_difference(from, to)
	return to if absf(d) <= step else wrapf(from + signf(d) * step, -PI, PI)


var _cols := Vector2i.ZERO   # set while one piece of a cut picture is drawn (_piece): its first column and the one after its last


## The columns `cols` of a picture `w` px wide (all of it for ZERO): [first column, width].
static func piece_span(cols: Vector2i, w: int) -> Vector2i:
	return Vector2i(0, w) if cols == Vector2i.ZERO else Vector2i(cols.x, mini(cols.y, w) - cols.x)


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
	var at := part_at(i, name, rec)
	var cw := float(rec.w)
	if frames == 1 and _cols != Vector2i.ZERO:
		var span := piece_span(_cols, int(rec.w))
		canvas.draw_texture_rect_region(t, Rect2(at + Vector2(span.x, 0.0), Vector2(span.y, float(rec.h))), Rect2(span.x, 0.0, span.y, float(rec.h)), mod)
	elif frames == 1:
		canvas.draw_texture(t, at, mod)
	else:
		canvas.draw_texture_rect_region(t, Rect2(at, Vector2(cw, float(rec.h))), Rect2(cw * frame, 0.0, cw, float(rec.h)), mod)


## Where part `name` (with its _n / _w suffix) of wing `i` is drawn: the footprint origin's screen point less the sprite's pivot, moved to its MOUNT.
static func part_at(i: Dictionary, name: String, rec: Dictionary) -> Vector2:
	var o: Vector2 = i.origin
	return Vector2((o.x - o.y) * 32.0, (o.x + o.y) * 16.0) - Vector2(float(rec.pivot[0]), float(rec.pivot[1])) + mount_shift(String(i.zone), name)


## Sprites baked at one spot but standing at another: [tiles along x, tiles along y, metres up] from the baked spot to where the part stands, north frame
## (the west frame swaps x and y), 9.8 px a metre as in _screen_of. beacon_red was baked on the gantry beam over the lanes (y 9.0), which from the hall reads
## as a rail at the wall foot (B-074); it stands on the door header instead: the top of the shut leaves (hinge line y 4.28, 10.0 m), mid-door, where FOOT has it.
const MOUNT := {"beacon_red": [0.0, -4.72, 0.0]}
static func mount_shift(zone: String, name: String) -> Vector2:
	var m: Array = MOUNT.get(name.substr(0, name.length() - 2), [])
	if m.is_empty():
		return Vector2.ZERO
	var dx: float = m[1] if zone == "w" else m[0]
	var dy: float = m[0] if zone == "w" else m[1]
	return Vector2((dx - dy) * 32.0, (dx + dy) * 16.0 - float(m[2]) * 9.8)


## ---------------------------------------------------------------- draw order of the parts against the units (B-042)
## A unit sorts by one key, the sum of its centre cell. A 14 m machine is 3.5 tiles long, so that one key is wrong for the parts beside it: the open west
## door leaf stands on the west side (x 0.75-0.97 from the origin) and is behind the machine at every y, but its key (6.0) is larger than the key of a machine
## whose centre has driven in to y 3. Parts that stand beside the lane or across it are therefore ordered by where their ground boxes are:
## the one with the larger x (or y) than the other's whole box is nearer the camera. FOOT holds each sorted part's boxes in tiles from the footprint origin
## in the north frame (the west frame swaps x and y): {x0, y0, x1, y1, height in m}. Measured with `g13_portal_sprites.gd -- --boxes=<file>` (the faces of each
## group); strips are the group's box cut at the strip's edges; the leaves and booms keep a second table for their swung positions.
##
## Overhead parts (B-322, B-323) hang across the lane with nothing under them. The mains run on over the open door as in the approved view (6.6 and 6.95 m, elbows
## included) with the sign on the same line, and the gantry's beam (9.6 to 10.0 m) carries the lane lamps (from 8.9 m). Every piece of a line has the box of the whole
## line, so a vehicle is ordered the same against all of them and no piece is left over a hull that hides the rest. A sixth number is the line's underside in m.
const MAINS_LINE := [0.0, 6.0, 5.4, 6.3, 7.2, 6.4]
const GANTRY_LINE := [0.35, 8.95, 4.65, 9.15, 10.4, 8.9]
const FOOT := {
	"wall_far": [[-1.0, 4.3, 1.0, 6.0, 6.0]],
	"wall_near": [[-1.0, 4.3, 1.0, 5.0, 1.1], [4.0, 4.3, 6.0, 5.0, 1.1]],
	"sign": [MAINS_LINE],
	"leaf_w": [[0.75, 2.85, 0.97, 4.28, 10.0]], "leaf_e": [[4.03, 2.85, 4.25, 4.28, 1.1]],
	"cab_ok": [[0.05, 4.22, 0.5, 4.36, 2.0]], "cab_alarm": [[0.05, 4.22, 0.5, 4.36, 2.0]],
	"booth_launch": [[0.05, 0.25, 0.9, 1.45, 2.4]], "booth_service": [[0.05, 0.25, 0.9, 1.45, 2.4]],
	"front_east_0": [[5.0, 0.0, 6.0, 1.0, 1.1]], "front_east_1": [[5.0, 1.0, 6.0, 2.0, 1.1]], "front_east_2": [[5.0, 2.0, 6.0, 3.0, 1.1]],
	"front_east_3": [[5.0, 3.0, 6.0, 4.0, 1.1]], "front_east_4": [[5.0, 4.0, 6.0, 4.4, 1.1]],
	"gantry_0": [GANTRY_LINE, [0.34, 8.9, 0.5, 9.14, 10.4]], "gantry_1": [GANTRY_LINE], "gantry_2": [GANTRY_LINE], "gantry_3": [GANTRY_LINE], "gantry_4": [GANTRY_LINE, [4.5, 8.9, 4.66, 9.14, 10.4]],
	"wall_pipes_0": [MAINS_LINE], "wall_pipes_1": [MAINS_LINE], "wall_pipes_2": [MAINS_LINE], "wall_pipes_3": [MAINS_LINE], "wall_pipes_4": [MAINS_LINE],
	"sig_out_green": [GANTRY_LINE], "sig_out_red": [GANTRY_LINE], "sig_inn_green": [GANTRY_LINE], "sig_inn_red": [GANTRY_LINE],
	"boom_a": [[0.43, 8.25, 2.4, 8.55, 1.1]], "boom_b": [[2.6, 8.25, 4.57, 8.55, 1.1]],
	"fan_stand": [[0.91, 9.33, 1.59, 10.5, 1.6]], "fan_blades": [[0.91, 9.33, 1.59, 10.5, 1.6]],
	"skip": [[3.45, 9.4, 4.55, 10.6, 1.6]], "duct": [[1.02, 3.73, 1.48, 9.73, 6.1]], "belt": [[3.8, 3.6, 4.1, 9.7, 2.55]],
	"beacon": [[4.35, 8.69, 5.45, 9.31, 10.1]], "beacon_red": [[2.36, 4.2, 2.64, 4.36, 11.1]]}   # bolted to the door header: on the shut leaves' top (hinge line y 4.28, 10.0 m), mid-door (MOUNT)
## B-323: the end strips of the gantry show a post that stands on the floor and the end of the beam it carries. A hull in the lane is behind the near post but
## hides the beam, so order_items cuts such a picture into pieces, one a box of FOOT: name -> the columns of each piece (first, one past the last; past the edge = the rest).
const CUTS := {"gantry_0_n": [Vector2i(9, 99), Vector2i(0, 9)], "gantry_0_w": [Vector2i(0, 17), Vector2i(17, 99)],
	"gantry_4_n": [Vector2i(0, 12), Vector2i(12, 99)], "gantry_4_w": [Vector2i(13, 99), Vector2i(0, 13)]}
const FOOT_LEAF_SWEPT := {"leaf_w": [[0.75, 2.85, 2.5, 4.75, 10.0]], "leaf_e": [[2.5, 2.85, 4.25, 4.75, 10.0]]}   # a leaf not standing open sweeps across the door
const FOOT_BOOM_UP := {"boom_a": [[0.43, 8.25, 0.67, 8.55, 8.5]], "boom_b": [[4.33, 8.25, 4.57, 8.55, 8.5]]}   # raised: the post alone
const SMALL_BODY := [0.3, 0.3]   # half length and half width of a unit with no vehicle measurement (a soldier)


## The ground boxes of one sorted part `name` (with its _n / _w suffix) of portal wing `i`, in floor tiles: [{rect, h, z0}] (z0: the underside of an overhead part, else 0; cols: the box is one piece of a cut picture, CUTS). `a` is the wing's leaf and boom frames in play.
static func part_boxes(i: Dictionary, name: String, a: Dictionary) -> Array:
	var base := name.substr(0, name.length() - 2)
	var rows: Array = FOOT.get(base, [])
	if FOOT_LEAF_SWEPT.has(base) and int(roundf(float(a.get("leaf", 0.0)))) > 0:
		rows = FOOT_LEAF_SWEPT[base]
	elif FOOT_BOOM_UP.has(base) and int(roundf(float(a.get("boom", 0.0)))) >= int(BOOM_UP):
		rows = FOOT_BOOM_UP[base]
	var west := String(i.zone) == "w"
	var o: Vector2 = i.origin
	var out: Array = []
	for r in rows:
		var p0 := Vector2(r[0], r[1])
		var p1 := Vector2(r[2], r[3])
		if west:
			p0 = Vector2(p0.y, p0.x)
			p1 = Vector2(p1.y, p1.x)
		out.append({"rect": Rect2(o + p0, p1 - p0), "h": float(r[4]), "z0": float(r[5]) if r.size() > 5 else 0.0})
	if CUTS.has(name):
		for k in out.size():
			out[k]["cols"] = CUTS[name][k]
	return out


## The ground box of a unit that stands at `cell` facing `facing`: the bounds of its oriented rectangle, half length `half_len` along the facing and `hw` across;
## {rect, h} with the height in metres.
static func unit_box(cell: Vector2, facing: float, half_len: float, hw: float, h_px: float) -> Dictionary:
	var c := absf(cos(facing))
	var s := absf(sin(facing))
	var ext := Vector2(c * half_len + s * hw, s * half_len + c * hw)
	return {"rect": Rect2(cell - ext, ext * 2.0), "h": h_px / 9.8}


## The box of a view slot ({unit, cell, facing}): a vehicle takes its measured width and height (BODY) and length (Trips13.half_len), anything else is a soldier's.
static func slot_box(slot: Dictionary) -> Dictionary:
	var unit: Dictionary = slot.unit
	var def := String(unit.get("def", ""))
	var cell := Vector2(slot.cell)
	if not BODY.has(def):
		return unit_box(cell, 0.0, SMALL_BODY[0], SMALL_BODY[1], 18.0)
	return unit_box(cell, float(slot.get("facing", PI * 0.5)), Trips13.half_len(unit), float(BODY[def][0]), float(BODY[def][1]))


## The screen outline of a ground box `r` standing `h` metres high (the floor's projection: (x - y) * 32, (x + y) * 16 - 9.8 z): the hull of its eight corners.
static func _screen_of(r: Rect2, h: float) -> PackedVector2Array:
	var pts: Array = []
	for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		for z in [0.0, h]:
			pts.append(Vector2((c.x - c.y) * 32.0, (c.x + c.y) * 16.0 - z * 9.8))
	return hull(pts)


## The bounds of _screen_of(r, h), straight from the box (no hull): the cheap test that lets most unit/part pairs go without the polygon work.
static func _screen_rect(r: Rect2, h: float) -> Rect2:
	var x0 := (r.position.x - r.end.y) * 32.0
	var x1 := (r.end.x - r.position.y) * 32.0
	var y0 := (r.position.x + r.position.y) * 16.0 - h * 9.8
	var y1 := (r.end.x + r.end.y) * 16.0
	return Rect2(x0, y0, x1 - x0, y1 - y0)


## Whether two screen outlines share more than a few pixels.
static func _share_pixels(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for poly in Geometry2D.intersect_polygons(a, b):
		var area := 0.0
		for k in poly.size():
			var p: Vector2 = poly[k]
			var q: Vector2 = poly[(k + 1) % poly.size()]
			area += p.x * q.y - q.x * p.y
		if absf(area) * 0.5 >= 1.0:
			return true
	return false


## -1: the unit is behind the part (draw it first), 1: in front (draw it second), 0: no answer from the boxes (they overlap on the ground, or the pieces of
## the part disagree): the keys decide. x and y both grow toward the camera, so a box that lies wholly past the other's x or y edge is nearer it. A piece of
## the part whose outline shares no pixels with the unit's has no say. Two boxes separated on both axes the opposite ways lie side by side on screen and need no order.
static func unit_vs_part(unit: Dictionary, part_boxes_: Array) -> int:
	var u: Rect2 = unit.rect
	var ub := _screen_rect(u, float(unit.h))
	var us := PackedVector2Array()
	var verdict := 2
	for pb in part_boxes_:
		var r: Rect2 = pb.rect
		if not ub.grow(1.0).intersects(_screen_rect(r, float(pb.h))):
			continue   # their bounds are apart on screen: no shared pixels
		if us.is_empty():
			us = _screen_of(u, float(unit.h))
		if not _share_pixels(us, _screen_of(r, float(pb.h))):
			continue
		var behind := u.end.x <= r.position.x or u.end.y <= r.position.y
		var front := r.end.x <= u.position.x or r.end.y <= u.position.y
		var v := 0
		if behind and not front:
			v = -1
		elif front and not behind:
			v = 1
		elif not behind and not front:
			var z0 := float(pb.get("z0", 0.0))
			v = _through(u, r) if z0 <= 0.0 else (1 if hides_overhead(unit, z0) else -1)
		if verdict == 2:
			verdict = v
		elif verdict != v:
			return 0
	return 0 if verdict == 2 else verdict


## B-322, B-323: whether a unit under an overhead part whose underside is `z0` metres up hides it: its roof is higher, or within HEADROOM of it. Lower ones pass under
## and the part is drawn over them. The Leviathan (8.7 m) hides the mains (6.4 m) and, 0.2 m under the lane lamps, the gantry (B-289); the Atlas (5.0 m) neither.
const HEADROOM := 0.5
static func hides_overhead(unit: Dictionary, z0: float) -> bool:
	return float(unit.h) + HEADROOM > z0


## B-078: the order of a unit box `u` and a part box `r` that overlap on the ground: a thin part the unit's box reaches through (the open west leaf, 0.22
## tiles thick, beside a machine whose sim lane is a tile off the eye) is a plane across the axis where the two overlap least, and the unit is on the side
## of it where its centre is: -1 behind, 1 in front. 0 when the centre is within the part on that axis (the keys decide, as before).
static func _through(u: Rect2, r: Rect2) -> int:
	var ox := minf(u.end.x, r.end.x) - maxf(u.position.x, r.position.x)
	var oy := minf(u.end.y, r.end.y) - maxf(u.position.y, r.position.y)
	var c := u.get_center()
	if _post_inside(u, r):   # B-257: a post standing inside the hull box: the hull's centre line across its long side says which side of it the post is
		var long_x := u.size.x >= u.size.y
		var lat_lo := r.position.y if long_x else r.position.x
		var lat_hi := r.end.y if long_x else r.end.x
		var at_lat := c.y if long_x else c.x
		return 1 if at_lat >= lat_hi else (-1 if at_lat <= lat_lo else 0)
	var lo := r.position.x if ox <= oy else r.position.y
	var hi := r.end.x if ox <= oy else r.end.y
	var at := c.x if ox <= oy else c.y
	if at >= hi:
		return 1
	if at <= lo:
		return -1
	return 0


## B-257: a small part (a gate post, 0.5 tiles or less each way) wholly inside the unit's ground box: the box cannot place it, the hull's axis does.
static func _post_inside(u: Rect2, r: Rect2) -> bool:
	return maxf(r.size.x, r.size.y) <= 0.5 and r.position.x >= u.position.x and r.end.x <= u.end.x and r.position.y >= u.position.y and r.end.y <= u.end.y


const GANTRY_H := 10.4   # the overhead rail's box height (FOOT gantry_k)
const RAIL_REACH := 1.0   # B-289 (fx102): the rail segment past the hull's end has its baked pixels lower on screen, across the hull's rear flank: a hull lying along the rail counts as under a segment within this many tiles of its end


## B-289: true when `part_boxes_` are an overhead rail (every box GANTRY_H or higher) and the unit's ground box lies under any of them. The reach is
## only past the end of a hull that lies along the rail line: a hull driving through the gate is short of the rail or beside a segment, and the boxes order those.
static func passes_under(unit: Dictionary, part_boxes_: Array) -> bool:
	if part_boxes_.is_empty():
		return false
	for pb in part_boxes_:
		if float(pb.h) < GANTRY_H - 0.01:
			return false
	var u: Rect2 = unit.rect
	for pb in part_boxes_:
		var r: Rect2 = pb.rect
		var reach := Vector2.ZERO
		if r.size.x >= r.size.y and u.size.x > u.size.y:
			reach.x = RAIL_REACH
		elif r.size.y > r.size.x and u.size.y > u.size.x:
			reach.y = RAIL_REACH
		if Rect2(u.position - reach, u.size + reach * 2.0).intersects(r):
			return true
	return false


## `items` with every cut picture (CUTS) as one item a piece, each with its own box and, fifth, the boxes of the whole picture (_piece_order).
static func _split(items: Array) -> Array:
	var out: Array = []
	for it in items:
		if it.size() > 3 and String(it[3]) == "p" and it[2].size() > 1 and (it[2][0] as Dictionary).has("cols"):
			for b in it[2]:
				out.append([it[0], _piece(it[1], b.cols) if it[1] is Callable else it[1], [b], "p", it[2]])
		else:
			out.append(it)
	return out


## `draw` (a bound draw_part) for the columns `cols` alone.
static func _piece(draw: Callable, cols: Vector2i) -> Callable:
	return func():
		var v = draw.get_object()
		v._cols = cols
		draw.call()
		v._cols = Vector2i.ZERO


## unit_vs_part with B-289's rule for the gantry.
static func _hull_order(unit: Dictionary, boxes: Array) -> int:
	var v := unit_vs_part(unit, boxes)
	if v != 1 and hides_overhead(unit, float(GANTRY_LINE[5])) and passes_under(unit, boxes):
		return 1   # B-289: a tall hull standing under the gantry rail draws over it: the rail's baked pixels sit lower than its 10.4 m box
	return v


## The order of a unit and a part's item. A piece of a cut picture that has no order of its own (it lies beside the hull on screen) goes with the rest of its
## picture: the picture comes apart only round a hull that is between its pieces, never because the keys put the free piece on the other side.
static func _piece_order(unit: Dictionary, part: Array) -> int:
	var v := _hull_order(unit, part[2])
	return _hull_order(unit, part[4]) if v == 0 and part.size() > 4 else v


## `items` ([key, callable, ...]) sorted by key, with the units that stand near a portal as [key, callable, unit box, "u"] and the portal's parts as
## [key, callable, boxes, "p"]: the same list with every unit moved only as far as the boxes need (unit_vs_part), the rest still in key order, cut pictures in pieces.
static func order_items(whole: Array) -> Array:
	var items := _split(whole)
	var units: Array = []
	var parts: Array = []
	for k in items.size():
		var it: Array = items[k]
		if it.size() > 3:
			(units if String(it[3]) == "u" else parts).append(k)
	if units.is_empty() or parts.is_empty():
		return whole
	var after := {}    # index -> [indices that must be drawn after it]
	var wait := {}     # index -> number of indices that must come first
	var broken := false
	var part_bounds := {}   # the cheap broad phase: a unit whose screen bounds miss a part's has no say about it
	for p in parts:
		var pr := Rect2()
		var first_box := true
		for pb in (items[p][4] if items[p].size() > 4 else items[p][2]):
			var br := _screen_rect(pb.rect, float(pb.h))
			pr = br if first_box else pr.merge(br)
			first_box = false
		part_bounds[p] = pr.grow(1.0)
	for u in units:
		var ub := _screen_rect((items[u][2] as Dictionary).rect, float((items[u][2] as Dictionary).h))
		for p in parts:
			if not ub.intersects(part_bounds[p]):
				continue
			var v := _piece_order(items[u][2], items[p])
			if v == 0:
				continue
			var first: int = u if v < 0 else p
			var second: int = p if v < 0 else u
			if not after.has(first):
				after[first] = []
			after[first].append(second)
			wait[second] = int(wait.get(second, 0)) + 1
			broken = broken or first > second
	if not broken:
		return items
	var ready: Array = []
	for k in items.size():
		if not wait.has(k):
			ready.append(k)
	var done := PackedByteArray()
	done.resize(items.size())
	var out: Array = []
	var scan := 0
	while out.size() < items.size():
		var k := -1
		if not ready.is_empty():
			k = ready.pop_front()
		else:   # a cycle of constraints (three boxes round each other): the lowest key left goes
			while done[scan] == 1:
				scan += 1
			k = scan
		if done[k] == 1:
			continue
		done[k] = 1
		out.append(items[k])
		for b in after.get(k, []):
			wait[b] = int(wait[b]) - 1
			if int(wait[b]) <= 0 and done[b] == 0:
				ready.insert(ready.bsearch(b), b)
	return out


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
