extends RefCounted
## G13 slice 5: the underground air wing on the command card, in the bunker and on the surface. One card a thing: the wing (every aircraft), an aircraft, its
## hangar orders, its cabin, the launch tube, the pad, launch control (the bookings), each of the seven floors, a drone type, and the floors that can be built.
## card() is pure: {title, lines, buttons, hp, back, icon}; a button is {title, sub, tip, icon} and one of cmd (an order, checked by the simulation's own preview),
## pick (an order that needs a click on the map), go (another card), jump (a floor to look at) or why (the reason it cannot be used, said here).
## The pages of the simulation keep notes in w.cache: they are asked only between two steps (readable), once a tick, never while drawing.

const HT = preload("res://presentation/hud/hud_theme.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const U = preload("res://sim/systems/understrike11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")
const Craft13 = preload("res://sim/systems/air_craft13.gd")
const Network13 = preload("res://sim/systems/network13.gd")

const PAGE := "air"
const META := "air13_card"        # the card open in the bunker: {view, id, ids, page, at (the floor it was opened on), ...}
const META_S := "air13_surface"   # and on the surface: the same with `of` (what is selected)
const META_PLAIN := "air13_plain" # the air floor whose general floor controls are shown instead of its own card
const META_HIT := "air13_hit"     # [key, card]: the card of this tick
const META_SAID := "air13_said"   # {tick, waits {reason: tick}, names {aircraft: name}, lost {key: count}}
const KEYS := ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "G", "N"]
const KEYS_S := ["Q", "E", "R", "T", "Y", "U", "I", "O", "G", "N", "J", "V", "X", "C"]   # on the surface W A S D move the camera, H holds, P pauses, B opens the bunker
const PER_PAGE := 8
const PICK_NEAR := 6.0            # tiles round the click in which soldiers are picked up
const LAID := {"a_g13_air_portal": "tube", "a_g13_air_pad": "pad", "a_g13_air_ramp": "floor", "a_g13_air_cradle": "floor"}
const FLOOR_VIEW := {"air_furies": "furies", "air_hospital": "hospital", "air_stores": "stores"}
const CREW := {"wyvern": "1 pilot", "gryphon": "2 crew, 2 door gunners", "basilisk": "none, it flies itself", "seraph": "4 crew, 6 medics, 2 guards"}
const LOADS := {"missiles": "missiles", "cannon": "cannon", "launchers": "launcher missiles", "minigun": "nose gun", "doors": "door guns", "flares": "flares", "gun": "gun"}
const BELOW := {"stowed": "in its hangar", "service": "being serviced", "repair": "in the repair bay", "deck": "on the launch deck", "launch": "going up the tube",
	"sink": "coming down the tube", "lift_up": "going up on the pad lift", "lift_down": "going down on the pad lift"}
const DOING := {"strike": "attacking", "patrol": "on patrol", "move": "flying to its place", "drop": "dropping its troops", "extract": "picking up troops", "deliver": "taking wounded to a hospital",
	"land": "landing where you said", "pad": "flying to the pad", "guard": "guarding the bunker", "intercept": "chasing an aircraft", "medevac": "fetching wounded"}
## What the floor does by itself, where it is more than bringing aircraft to the deck.
const DARK := "No power: everything here runs at half speed."
const CARRIED := "Power is short: the energy bank runs the air floors."
const POWER_FIX := "Build a Power room or restore surface power."
const AUTO := {"basilisk": ["Defence", "Auto: when a threat comes near, ready Basilisks are shot up by themselves and come home when it is gone."],
	"seraph": ["Rescue", "Auto: a Seraph flies out by itself for wounded soldiers. By hand: only on your order."]}
const LEVELS := {"stowed": "stowed", "ready": "ready on deck", "alert": "on alert"}
const TURNS := {"": "as needed", "pit": "refuel and rearm", "service": "full service", "repair": "repair"}
const PARTS := {"": "worst first", "tube": "tube first", "portal": "portal first", "lift": "pad lift first", "pad": "pad first"}
const NOSES := {"warhead": "warhead", "bomblet": "bomblets", "grenade": "grenades", "dive": "dive charge", "charge": "charge", "jammer": "jammer"}
## Reasons that hang on the place or the target: they are said after the click, they do not switch the button off.
const AT_TARGET := ["Choose the troops it shall pick up.", "There is no open, level ground for it to land there.", "No wounded of yours wait there.", "Target not visible.",
	"The target is out of range of its launchers.", "Choose where it shall go.", "That is outside the map."]
const CAUSES := {"crashed": "it ran out of fuel and crashed", "launch_tube_lost": "the launch tube was destroyed round it", "pad_lift_lost": "the pad lift was destroyed under it",
	"shot_down": "shot down", "bunker_lost": "its bunker was destroyed", "raid": "destroyed by raiders"}


static func on(w) -> bool:
	return w != null and AirTube13.on(w) and AirWing13.on(w)


static func plays(w, fid: int) -> bool:
	return on(w) and Network13.plays(w, fid)


# ---------------------------------------------------------------- words
static func secs(ticks: int) -> String:
	return "%d s" % ceili(float(maxi(0, ticks)) / SimWorld.TICK_RATE)


static func cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


static func short(s: String, n := 34) -> String:
	if s.length() <= n:
		return s.trim_suffix(".")
	var cut := s.substr(0, n).rfind(" ")
	return s.substr(0, cut if cut > 12 else n).trim_suffix(",").trim_suffix(":").trim_suffix(".") + "..."


static func percent(n: float, of: float) -> int:
	return clampi(roundi(n * 100.0 / maxf(1.0, of)), 0, 100)


static func plural(n: int, one: String, many := "") -> String:
	return "%d %s" % [n, one if n == 1 else many if many != "" else one + "s"]


static func bunker_name(w: SimWorld, id: int) -> String:
	return Network13.bunker_name(w, id)


## "B6" of a floor.
static func depth(w: SimWorld, bunker: int, floor_id: int) -> String:
	var i := Floor11.floor_index(w.entities.get(bunker, {}), floor_id) if w.entities.has(bunker) else -1
	return "B%d" % (i + 1) if i >= 0 else "no floor"


static func craft_name(p: Dictionary) -> String:
	return "%s %d" % [p.name, int(p.place) + 1]


static func unit_name(def: String) -> String:
	return String(Content.unit(def).get("name", def))


static func names_of(defs: Array) -> String:
	var out: Array = []
	var seen: Array = []
	for d in defs:
		if not seen.has(d):
			seen.append(d)
			out.append(("%d x " % defs.count(d) if defs.count(d) > 1 else "") + unit_name(String(d)))
	return ", ".join(out)


## Where an aircraft is and what it does there.
static func state_words(p: Dictionary) -> String:
	if not bool(p.outside):
		if String(p.state) == "tow":
			return "towed to the %s" % {"deck": "launch deck", "repair": "repair bay"}.get(String(p.to), "hangar")
		return String(BELOW.get(String(p.state), p.state))
	match String(p.state):
		"pad":
			return "standing on a pad"
		"field":
			return "standing in the open"
	match String(p.act):
		"rise":
			return "taking off"
		"home":
			return "flying home"
		"land":
			return "landing"
	return String(DOING.get(String(p.mission.get("kind", "")), "in the air"))


static func load_words(p: Dictionary) -> String:
	var out: Array = []
	for k in p.loads:
		var n: Array = p.loads[k]
		out.append("%s %s" % [LOADS.get(k, k), "%d/%d" % [int(n[0]), int(n[1])] if int(n[1]) <= 16 else "%d%%" % percent(int(n[0]), int(n[1]))])
	return cap(", ".join(out)) if not out.is_empty() else "Unarmed"


static func fuel_words(p: Dictionary) -> String:
	return "%s %d%%" % ["Charge" if bool(C5.craft(String(p.type)).get("electric", false)) else "Fuel", percent(int(p.fuel), int(p.fuel_max))]


## Why it stands still, or "".
static func waits(p: Dictionary) -> String:
	if String(p.why) != "":
		return String(p.why)
	if String(p.get("note", "")) != "":
		return String(p.note)
	if int(p.hold) > 0 and not bool(p.outside):
		return "Its people are boarding: %s." % secs(int(p.hold))
	return ""


static func craft_lines(w: SimWorld, p: Dictionary) -> Array:
	var out: Array = ["%s %s  ·  %s" % [bunker_name(w, int(p.building_id)), depth(w, int(p.building_id), int(p.floor_id)), state_words(p)]]
	var why := waits(p)
	if why != "":
		out.append(why)
	out.append("%s  ·  %s" % [fuel_words(p), load_words(p)])
	var hurt := 100 - percent(float(p.hp), float(p.max_hp))
	var ready: String = LEVELS.get(String(p.level), "stowed") + (", your order" if bool(p.lock) else "")
	var harm := "no damage" if hurt == 0 else "damage %d%%%s" % [hurt, ", being repaired" if bool(p.repair) else ""]
	out.append(cap(harm) if bool(p.outside) else "Readiness: %s  ·  %s" % [ready, harm])   # readiness is a word for the hangar
	if p.has("stretchers") and not (p.stretchers as Array).is_empty():
		out.append("Wounded aboard: %d%s" % [p.stretchers.size(), " of %d" % int(p.slots) if p.has("slots") else ""])
	var able: Array = (p.get("cargo", []) as Array).filter(func(u): return not (p.get("stretchers", []) as Array).any(func(s): return int(s.id) == int(u.id)))
	if not able.is_empty():
		out.append("Aboard: " + names_of(able.map(func(u): return u.def)))
	out.append("Crew: %s" % CREW.get(String(p.type), "-"))
	if String(p.turn) != "":
		out.append("After landing: %s" % TURNS.get(String(p.turn), ""))
	return out


# ---------------------------------------------------------------- the cards
static func _b(title: String, sub: String, tip: String, icon: String, extra := {}) -> Dictionary:
	return {"title": title, "sub": sub, "tip": tip, "icon": icon}.merged(extra)


static func _go(view: String, id: int, extra := {}) -> Dictionary:
	return {"go": {"view": view, "id": id, "page": 0}.merged(extra)}


static func _mine(w: SimWorld, fid: int, bunker: int) -> bool:
	return w.entities.has(bunker) and int(w.entities[bunker].owner) == fid


static func _floor(w: SimWorld, floor_id: int) -> Dictionary:
	for id in w.sys_state.network13.bunkers:
		for f in w.entities.get(id, {}).get("understrike_floors", []):
			if int(f.id) == floor_id:
				return {"bunker": int(id), "floor": f, "type": String(f.get("room", {}).get("full13", ""))}
	return {}


## One card. st: {view, id, ids, page, ...}; sel: what is selected with it (soldiers in the bunker for the cabin).
static func card(w: SimWorld, fid: int, st: Dictionary, sel: Array = []) -> Dictionary:
	if not plays(w, fid):
		return {"title": "AIR WING", "lines": [AirTube13.NOT_ON], "buttons": []}
	var id := int(st.get("id", -1))
	var out := {}
	var view := String(st.get("view", "wing"))
	match view:
		"craft", "hangar", "cabin":
			var ps: Array = (st.get("ids", [id]) as Array).map(func(i): return AirWing13.craft_page(w, int(i), fid)).filter(func(p): return not p.is_empty())
			if not ps.is_empty():
				out = _craft_card(w, ps) if view == "craft" else _hangar_card(w, fid, ps) if view == "hangar" else _cabin_card(w, ps[0], sel)
		"swarm":
			out = _swarm_card(w, fid, st.get("ids", []))
		"tube", "pad", "times":
			if _mine(w, fid, id):
				out = _tube_card(w, fid, id, int(st.get("at", -1))) if view == "tube" else _pad_card(w, fid, id) if view == "pad" else _times_card(w, fid, id, int(st.get("page", 0)))
		"fit":
			var f := _floor(w, id)
			if not f.is_empty() and _mine(w, fid, int(f.bunker)) and (f.floor.get("room", {}) as Dictionary).is_empty():
				out = _fit_card(w, fid, f)
		"floor", "drone":
			var f := _floor(w, id)
			if not f.is_empty() and _mine(w, fid, int(f.bunker)):
				out = _floor_card(w, fid, f, st)
				var short_of := power_words(w, w.entities[int(f.bunker)]) if not out.is_empty() else ""
				if short_of != "":
					out.lines = [short_of, POWER_FIX] + (out.lines as Array)
	if out.is_empty():   # the wing, also when what the card was about is gone
		out = _wing_card(w, fid, int(st.get("page", 0)))
	return out


static func rows(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	var list := AirWing13.list(w, fid)
	var many := list.any(func(p): return int(p.building_id) != int(list[0].building_id))
	for p in list:
		var why := waits(p)
		var hurt := 100 - percent(float(p.hp), float(p.max_hp))
		var sub := why if why != "" else state_words(p) + (", damage %d%%" % hurt if hurt > 0 and String(p.state) != "repair" else "")
		out.append(_b(craft_name(p) + ("  ·  " + bunker_name(w, int(p.building_id)).replace("Bunker ", "Bk ") if many else ""), short(sub), "\n".join(craft_lines(w, p)), String(p.unit), _go("craft", int(p.id), {"ids": [int(p.id)]})))
	return out


static func paged(all: Array, page: int, go: Callable, per := PER_PAGE) -> Array:
	var pages := maxi(1, ceili(float(all.size()) / per))
	page = clampi(page, 0, pages - 1)
	var out: Array = all.slice(page * per, (page + 1) * per)
	if pages > 1:
		for step in [-1, 1]:
			var b := _b("<" if step < 0 else ">", "page %d of %d" % [page + 1, pages], "The rows before these." if step < 0 else "The rows after these.", "", {"key": "," if step < 0 else "."})
			if page + step < 0 or page + step >= pages:
				b.why = "There are no more rows."
			else:
				b.go = go.call(page + step)
			out.append(b)
	return out


static func _wing_card(w: SimWorld, fid: int, page: int) -> Dictionary:
	var all := rows(w, fid)
	var out := paged(all, page, func(n): return {"view": "wing", "id": -1, "page": n})
	var list := AirWing13.list(w, fid)
	var away := list.filter(func(p): return bool(p.outside)).size()
	var kinds: Array = []
	for type in CREW:
		var n := list.filter(func(p): return String(p.type) == type).size()
		if n > 0:
			kinds.append("%d %s" % [n, C5.craft(type).name])
	var held := list.filter(func(p): return waits(p) != "")
	var lines: Array = [", ".join(kinds)] + held.slice(0, 4).map(func(p): return "%s: %s" % [craft_name(p), short(waits(p), 60)])
	return {"title": "AIR WING  ·  %d aircraft  ·  %d outside" % [all.size(), away], "icon": "us_air_wyvern", "lines": lines if not all.is_empty() else ["No aircraft yet: dig a floor, bring the launch tube down to it and fit it out as an air floor."], "buttons": out, "top": true}


## A mission that needs a click on the map. want: point, strike, air, enemy, troops, wounded, salvo, site.
static func _mission(w: SimWorld, ps: Array, kind: String, title: String, sub: String, tip: String, icon: String, want: String, words: String, extra := {}) -> Dictionary:
	var ids: Array = ps.map(func(p): return int(p.id))
	var cmd := {"type": "air_mission", "craft_ids": ids, "kind": kind}.merged(extra)
	var out := _b(title, sub, tip, icon, {"pick": {"cmd": cmd, "want": want, "words": words}})
	var why := probe(w, int(Craft13.craft(w, ids[0]).owner), cmd)
	if why != "":
		out.why = why
	return out


## Why this order is refused wherever it is sent, or "".
static func probe(w: SimWorld, fid: int, cmd: Dictionary) -> String:
	var at: Vector2 = Vector2(w.map.w, w.map.h) / 2.0
	var why := w.preview_command(cmd.merged({"issuer": fid, "target": at}, true))
	return "" if AT_TARGET.has(why) or why.contains("hospital") else why


static func _one(ps: Array, type: String, extra := {}) -> Dictionary:
	return {"cmd": {"type": type, "craft_ids": ps.map(func(p): return int(p.id))}.merged(extra)}


static func _craft_card(w: SimWorld, all: Array) -> Dictionary:
	var type := String(all[0].type)
	var ps: Array = all.filter(func(p): return String(p.type) == type)
	var p: Dictionary = ps[0]
	var mixed := ps.size() < all.size()
	var out: Array = []
	var it: String = "It" if all.size() == 1 else "They"
	if not mixed:
		out = _missions(w, ps)
	out.append(_mission(w, all, "move", "Fly To", "click the map", "%s fl%s there and wait%s over the place." % [it, "ies" if all.size() == 1 else "y", "s" if all.size() == 1 else ""], "air_o_move", "point", "FLY TO: click the place. Esc cancels."))
	var outside: Array = all.filter(func(q): return bool(q.outside))
	if not outside.is_empty():
		out.append(_b("Stop", "hover here", "Breaks the mission off: %s wait%s where %s now." % ["it" if all.size() == 1 else "they", "s" if all.size() == 1 else "", "it is" if all.size() == 1 else "they are"], "air_o_stop", {"cmd": {"type": "stop", "unit_ids": outside.map(func(q): return int(q.id))}}))
		out.append(_b("Go Home", "shorter way", "Back to the hangar, by its own way or, when that is shut, by the other one.", "air_o_home", _one(all, "air_home", {"way": ""})))
		if not mixed and String(C5.craft(type).home) == "tube" and type != "basilisk":
			out.append(_b("Home by Pad", "by the pad lift", "It lands on the pad and rides the lift down.", "air_o_pad", _one(ps, "air_home", {"way": "pad"})))
		elif not mixed and type == "gryphon":
			out.append(_b("Home by Tube", "launch tube", "It sinks down the launch tube to its deck.", "air_o_home", _one(ps, "air_home", {"way": "tube"})))
	else:
		out.append(_b("Call Off", "stay below", "Takes the launch back: it stays on its deck.", "air_o_stop", _one(all, "air_home", {"way": ""})))
	if not mixed:
		out.append(_b("Hangar Orders", "after landing" if bool(p.outside) else String(LEVELS.get(String(p.level), "")), "Readiness, what is done after landing, and its hangar.", "air_o_ready", _go("hangar", int(p.id), {"ids": ps.map(func(q): return int(q.id))})))
	if all.size() > 1:
		var lines: Array = all.slice(0, 6).map(func(q): return "%s: %s" % [craft_name(q), short(waits(q) if waits(q) != "" else state_words(q), 44)])
		return {"title": "AIRCRAFT  ·  %d selected" % all.size(), "lines": lines, "icon": String(p.unit), "buttons": out}
	return {"title": "%s  ·  HP %d / %d" % [craft_name(p).to_upper(), int(p.hp), int(p.max_hp)], "lines": craft_lines(w, p), "hp": [float(p.hp), float(p.max_hp)], "icon": String(p.unit), "buttons": out,
		"floor": [int(p.building_id), int(p.floor_id)]}


## The missions of its kind, each only when the simulation knows it for this type.
static func _missions(w: SimWorld, ps: Array) -> Array:
	var p: Dictionary = ps[0]
	var out: Array = []
	for kind in p.missions:
		match String(kind):
			"strike":
				out.append(_mission(w, ps, kind, "Strike", "click a target", "Missiles first, then the cannon, on what you click or on what stands near that point.", "air_o_strike", "strike", "STRIKE: click an enemy or a place. Esc cancels."))
				out.append(_mission(w, ps, kind, "Strafe", "gun runs", "Fast passes with the cannon over the target.", "air_o_strafe", "strike", "STRAFE: click an enemy or a place. Esc cancels.", {"mode": "strafe"}))
				out.append(_mission(w, ps, kind, "Hover Strike", "steady fire", "It stands off, hovers and fires until the target is gone.", "air_o_strike", "strike", "HOVER STRIKE: click an enemy or a place. Esc cancels.", {"mode": "hover"}))
			"patrol":
				out.append(_mission(w, ps, kind, "Patrol", "click a place", "It circles there and attacks what it finds.", "air_o_patrol", "point", "PATROL: click the middle of the patrol. Esc cancels."))
			"guard":
				out.append(_b("Guard Bunker", "", "It circles over its bunker and meets what comes.", "air_o_guard", _one(ps, "air_mission", {"kind": "guard"})))
			"intercept":
				out.append(_mission(w, ps, kind, "Intercept", "click a target", "It chases the enemy aircraft you click.", "air_o_air", "air", "INTERCEPT: click an enemy aircraft. Esc cancels.", {"target_id": -1}))
			"drop":
				out.append(_mission(w, ps, kind, "Drop Troops", "they jump", "The troops aboard get off there: soldiers jump from a low hover, a vehicle drives off its ramp.", "air_o_drop", "point", "DROP: click the landing zone. Esc cancels."))
				out.append(_mission(w, ps, kind, "Land and Drop", "all walk off", "It touches down there, also with soldiers only: they walk off down its ramp, then it flies home.", "air_o_land", "point", "LAND AND DROP: click open, level ground. Esc cancels.", {"mode": "land"}))
			"extract":
				out.append(_mission(w, ps, kind, "Pick Up", "click near them", "It fetches your soldiers within %d tiles of the click, and the wounded who lie there." % int(PICK_NEAR), "air_o_extract", "troops", "PICK UP: click beside the troops. Esc cancels."))
			"medevac":
				out.append(_b("Fetch Wounded", "nearest first", "It fetches wounded soldiers wherever they lie and brings them to the hospital.", "air_o_medevac", _one(ps, "air_mission", {"kind": "medevac"})))
				out.append(_mission(w, ps, kind, "Fetch There", "click near them", "It fetches the wounded who lie near the place you click.", "air_o_extract", "wounded", "FETCH WOUNDED: click beside them. Esc cancels."))
			"deliver":
				out.append(_b("To a Hospital", "with wounded", "It flies the wounded aboard to a hospital on the surface.", "air_o_medevac", _one(ps, "air_mission", {"kind": "deliver"})))
			"land":
				out.append(_mission(w, ps, kind, "Land", "click a place", "It sets down there and stays, with its ramp open.", "air_o_land", "point", "LAND: click open, level ground. Esc cancels."))
			"pad":
				out.append(_b("To the Pad", "and stay there", "It lands on the pad of its bunker and stays there.", "air_o_pad", _one(ps, "air_mission", {"kind": "pad"})))
	if String(p.type) == "gryphon":
		if bool(p.outside):
			for m in [["at", "Fire Missile", "against armour"], ["frag", "Fire Frag", "against soldiers"]]:
				var b := _b(m[1], m[2], "Four missiles from its launchers at the enemy you click.", "air_o_strike" if m[0] == "at" else "air_o_strafe",
					{"pick": {"cmd": {"type": "air_fire", "craft_ids": ps.map(func(q): return int(q.id)), "missile": m[0]}, "want": "enemy", "words": "%s: click an enemy. Esc cancels." % String(m[1]).to_upper()}})
				if ps.all(func(q): return int(q.loads.launchers[0]) <= 0):
					b.why = "Its launchers are empty: only its hangar reloads them."
				out.append(b)
		out.append(_b("Cabin", "%d aboard" % (p.cargo as Array).size(), "Who boards, who gets off, and whether it takes a vehicle.", "air_o_load", _go("cabin", int(p.id), {"ids": [int(p.id)]})))
	return out


static func _hangar_card(w: SimWorld, fid: int, ps: Array) -> Dictionary:
	var p: Dictionary = ps[0]
	var back := {"view": "craft", "id": int(p.id), "ids": ps.map(func(q): return int(q.id)), "page": 0}
	var out: Array = []
	for l in [["stowed", "Keep Stowed", "It stays in its hangar until you send it.", "air_o_stow"], ["ready", "Stand Ready", "It stands on the launch deck, fuelled and armed.", "air_o_ready"],
			["alert", "On Alert", "On deck with its engines running: it leaves at once and burns fuel. One of a floor.", "air_o_alert"]]:
		out.append(_now(_b(l[1], "readiness", l[2], l[3], _one(ps, "air_ready", {"level": l[0], "lock": true})), ps.all(func(q): return bool(q.lock) and q.level == l[0]), "It has this order already."))
	out.append(_now(_b("Floor Decides", "readiness", "Its floor brings it up and down by itself, as the danger asks.", "air_o_auto", _one(ps, "air_ready", {"level": String(p.level), "lock": false})), ps.all(func(q): return not bool(q.lock)), "Its floor decides already."))
	for t in [["", "After Landing: Auto", "It is refuelled, serviced or repaired as it needs."], ["pit", "Refuel and Rearm", "After landing it is refuelled and rearmed with its engines running, and can leave again at once."],
			["service", "Full Service", "After landing it goes to its hangar for a full service."], ["repair", "Repair", "It goes to the repair bay: now, if it stands in the bunker and is damaged, else after landing."]]:
		out.append(_now(_b(t[1], "after landing", t[2], "air_o_repair" if t[0] == "repair" else "air_o_auto" if t[0] == "" else "air_o_service", _one(ps, "air_turn", {"turn": t[0]})), ps.all(func(q): return String(q.turn) == t[0]), "It has this order already."))
	if p.type == "wyvern":
		var frag: bool = p.pack == "cluster"
		out.append(_b("Load: %s" % ("Fragments" if frag else "Missiles"), "next: %s" % ("missiles" if frag else "fragments"), "Missiles: hard hits against vehicles and buildings.\nFragments: weaker, but they strike everybody within two tiles. The load is changed in the bunker.", "air_o_nose", _one(ps, "air_pack", {"pack": "" if frag else "cluster"})))
	var floors: Dictionary = w.sys_state[AirWing13.KEY].floors
	for id in AirWing13._ids(floors):
		var f: Dictionary = floors[id]
		if int(f.owner) == fid and String(f.type) == String(C5.craft(String(p.type)).floor) and int(id) != int(p.floor_id) and out.size() < 10:
			out.append(_b("Move to %s" % bunker_name(w, int(f.bunker)), "%s, new hangar" % depth(w, int(f.bunker), int(id)), "From now on it comes home to this hangar.", "us_" + String(f.type), _one(ps, "air_rebase", {"building_id": int(f.bunker), "floor_id": int(id)})))
	return {"title": "%s  ·  HANGAR ORDERS" % (craft_name(p).to_upper() if ps.size() == 1 else "%d %sS" % [ps.size(), String(p.name).to_upper()]), "lines": craft_lines(w, p), "icon": String(p.unit), "buttons": out, "back": back}


## A choice that stands: it says so and cannot be pressed again.
static func _now(b: Dictionary, stands: bool, why: String) -> Dictionary:
	if stands:
		b.sub = "chosen"
		b.erase("cmd")
		b.why = why
		b.on = true
	return b


## Soldiers of the bunker for its cabin: the selected ones, else all in reserve, nearest floor first, as many as there are seats.
static func boarders(w: SimWorld, p: Dictionary, sel: Array, def := "") -> Array:
	var e: Dictionary = w.entities.get(int(p.building_id), {})
	var here := Floor11.floor_index(e, int(p.floor_id))
	var list: Array = U.bunked_infantry(e).filter(func(u): return not u.has("force13") and (def == "" or String(u.def) == def) and AirWing13.way_error(e, U.infantry_floor(e, u), int(p.floor_id)) == "")
	var picked: Array = list.filter(func(u): return sel.has(int(u.id)))
	if not picked.is_empty():
		list = picked
	var far := func(u): return absi(here - Floor11.floor_index(e, U.infantry_floor(e, u)))
	list.sort_custom(func(a, b): return far.call(a) < far.call(b) or far.call(a) == far.call(b) and int(a.id) < int(b.id))
	var used: int = int(SimWorld.Transport.group_load(Craft13.craft(w, int(p.id)).unit).get("foot", 0)) if not bool(p.outside) else 0
	return list.slice(0, maxi(0, int(p.cap.foot) - used)).map(func(u): return int(u.id))


static func _cabin_card(w: SimWorld, p: Dictionary, sel: Array) -> Dictionary:
	var out: Array = []
	var ps := [p]
	var e: Dictionary = w.entities.get(int(p.building_id), {})
	var ids := boarders(w, p, sel)
	var by_hand: bool = ids.any(func(i): return sel.has(int(i)))
	out.append(_b("Board Troops", "%s %s" % ["selected:" if by_hand else "in reserve:", ids.size()], "Soldiers in this bunker walk to it and board, the nearest first. Select soldiers on the floor to choose them.", "air_o_load", _one(ps, "air_load", {"troop_ids": ids})))
	var kinds: Array = []
	for u in U.bunked_infantry(e):
		if not kinds.has(String(u.def)):
			kinds.append(String(u.def))
	if kinds.size() > 1 and not by_hand:
		for d in kinds.slice(0, 3):
			var some := boarders(w, p, [], d)
			out.append(_b("Board %s" % unit_name(d), "in reserve: %d" % some.size(), "Only these board.", d, _one(ps, "air_load", {"troop_ids": some})))
	var cars: Array = []
	for f in e.get("understrike_floors", []):
		for u in f.get("vehicles", []):
			if AirWing13.Lift13.light(String(u.def)) and not u.has("refit13"):   # slice 7: one that is being refitted stays
				cars.append([u, f])
	for c in cars.slice(0, 3):
		out.append(_b("Board %s" % unit_name(String(c[0].def)), "from %s" % depth(w, int(e.id), int(c[1].id)), "This light vehicle is towed into the cabin.", String(c[0].def), _one(ps, "air_load", {"vehicle_id": int(c[0].id)})))
	if int(p.squad) > 0:
		out.append(_b("Dismiss Squad", "%d soldiers" % int(p.squad), "This aircraft no longer has a squad of its own.", "air_o_stop", _one(ps, "air_squad", {"troop_ids": []})))
	else:
		out.append(_b("Make It Their Squad", "%d soldiers" % ids.size(), "These soldiers belong to this aircraft: whenever it stands on alert they sit aboard, ready to go.", "air_o_ready", _one(ps, "air_squad", {"troop_ids": ids})))
	out.append(_b("Everybody Off", "%d aboard" % (p.cargo as Array).size(), "Those aboard get off: into the bunker's reserve, or onto the ground where it stands.", "air_o_drop", _one(ps, "air_unload")))
	var troops := int(p.cap.vehicle) == 0
	var other: Dictionary = C5.craft("gryphon").caps["vehicle" if troops else "troops"]
	out.append(_b("Fit for a Vehicle" if troops else "Fit for Troops", "%d seats%s" % [int(other.foot), " + 1 vehicle" if troops else ""], "The cabin is changed over in the hangar: %s." % secs(int(C5.craft("gryphon").swap)), "air_o_cabin", _one(ps, "air_setup", {"setup": "vehicle" if troops else "troops"})))
	return {"title": "%s  ·  CABIN  ·  %d SEATS%s" % [craft_name(p).to_upper(), int(p.cap.foot), "" if troops else " + 1 VEHICLE"], "lines": craft_lines(w, p), "icon": String(p.unit), "buttons": out,
		"back": {"view": "craft", "id": int(p.id), "ids": [int(p.id)], "page": 0}}


## Drones in the air, selected on the map.
static func _swarm_card(w: SimWorld, fid: int, ids: Array) -> Dictionary:
	var by := {}
	for id in ids:
		var r: Dictionary = AirWing13.Furies13.state(w).flights.get(int(id), {})
		if not r.is_empty() and int(w.entities.get(int(id), {}).get("owner", -1)) == fid:
			var key := [int(r.floor), String(r.type)]
			by[key] = int(by.get(key, 0)) + 1
	if by.is_empty():
		return {}
	var out: Array = []
	var lines: Array = []
	for key in by:
		var at := _floor(w, key[0])
		if at.is_empty():
			continue
		var name := String(AirWing13.Furies13.NAMES[key[1]])
		lines.append("%d x %s, from %s %s" % [by[key], name, bunker_name(w, int(at.bunker)), depth(w, int(at.bunker), key[0])])
		out.append(_b("Call %s Home" % name, "all of this floor", "Every %s of its floor that is outside comes back to the store." % name, "air_o_home", {"cmd": {"type": "air_drone_home", "building_id": int(at.bunker), "floor_id": key[0], "drone": key[1]}}))
		out.append(_b("%s Orders" % name, "launch, build, nose", "The orders of its floor for this drone.", "a_ua05_" + key[1], _go("drone", key[0], {"drone": key[1]})))
	lines.append("Drones find their targets themselves.")
	return {"title": "DRONES  ·  %d selected" % ids.size(), "lines": lines, "buttons": out.slice(0, 8), "icon": "a_ua05_strix"}


# ---------------------------------------------------------------- the launch tube, the pad, launch control
static func _tube_card(w: SimWorld, fid: int, bunker: int, at := -1) -> Dictionary:
	var p := AirTube13.page(w, bunker, fid)
	var e: Dictionary = w.entities[bunker]
	var lines: Array = _job_lines(p)
	var out: Array = []
	var name := bunker_name(w, bunker)
	var deepest: Dictionary = e.understrike_floors[-1]
	if int(p.bottom) >= 0:
		if int(p.portal) >= 0 and w.entities.has(int(p.portal)):
			lines.append("Portal %d%%  ·  iris %s  ·  %s" % [int(p.portal_percent), iris_words(int(p.iris)), "guns up" if int(p.guns_up) >= 100 else "%s below" % plural(int(p.guns_left), "gun")])
		lines.append_array(p.stops)
		lines.append("The tube reaches B%d%s" % [int(p.bottom) + 1, "  ·  crews repair the %s" % {"tube": "tube", "portal": "portal", "lift": "pad lift", "pad": "pad"}[p.repair] if String(p.repair) != "" else ""])
		var next: Array = (p.bookings as Array).filter(func(b): return b.state != "past")
		lines.append("%s booked%s" % [plural(next.size(), "trip"), "" if next.is_empty() else ", next at %s" % HT.clock_text(maxi(int(next[0].start), 0))])
		for m in [["auto", "Portal: Auto", "It opens for each trip and shuts behind it: hidden the rest of the time.", "air_o_auto"], ["open", "Hold Open", "The portal stays open: aircraft leave sooner, but the enemy sees it.", "air_o_open"],
				["shut", "Hold Shut", "The portal stays shut and hidden: nothing leaves or returns by the tube.", "air_o_shut"]]:
			out.append(_now(_b(m[1], "portal", m[2], m[3], {"cmd": {"type": "air_portal", "building_id": bunker, "mode": m[0]}}), String(p.mode) == m[0], "This order already stands."))
		var hold := String(p.guns) == "hold"
		out.append(_b("Guns: %s" % ("Hold Fire" if hold else "Free"), "", "The portal's guns come up and fire at what they can reach. On hold they stay below and do not give the portal away.", "air_o_guns", {"cmd": {"type": "air_guns", "building_id": bunker, "mode": "auto" if hold else "hold"}}))
		out.append(_first(p, bunker))
	else:
		lines.append("No launch tube yet: it is dug from the surface down, with its portal on top.")
	var goals: Array = [deepest]
	var here := Floor11.floor_index(e, at)
	if here > int(p.bottom) and int(deepest.id) != at:
		goals.push_front(e.understrike_floors[here])
	for f in goals:
		var i := Floor11.floor_index(e, int(f.id))
		if i > int(p.bottom) or int(p.get("portal", -1)) < 0 or not w.entities.has(int(p.get("portal", -1))):
			var cost: Dictionary = AirTube13.tube_cost(w, bunker, int(f.id))
			var cmd := {"type": "air_tube", "building_id": bunker, "floor_id": int(f.id)}
			var what: String = "Build Tube to B%d" % (i + 1) if int(p.bottom) < 0 else "Rebuild Portal" if i <= int(p.bottom) else "Extend to B%d" % (i + 1)
			out.append(_b(what, HT.cost_text(cost), "The launch tube down to B%d, 50 m wide%s.\nCost: %s" % [i + 1, ", with its armoured portal" if int(p.bottom) < 0 else "", HT.cost_text_long(cost)], "air_tube", {"cmd": cmd}))
			if f == goals[-1] and (int(p.bottom) < 0 or i <= int(p.bottom)):
				out.append(_site(w, fid, "Pick Portal Site", cmd))
	if not (p.job as Dictionary).is_empty():
		out.append(_b("Stop Building", "what is not built is paid back", "Crews stop: the sections that are done stay. The part in work pays half back, what has not begun pays all.", "air_o_stop", {"cmd": {"type": "air_cancel", "building_id": bunker}}))
	if int(p.bottom) >= 0:
		out.append(_b("Aircraft Pad", "pad and lift", "The landing pad on the surface and its lift.", "a_g13_air_pad", _go("pad", bunker)))
		out.append(_b("Launch Control", "who flies when", "Every booked launch and return, and what the others wait for.", "air_o_times", _go("times", bunker)))
	return {"title": "LAUNCH TUBE  ·  %s" % name, "lines": lines, "buttons": out, "icon": "a_g13_air_portal"}


static func iris_words(n: int) -> String:
	return "shut" if n <= 0 else "open" if n >= 100 else "%d%% open" % n


static func _job_lines(p: Dictionary) -> Array:
	var j: Dictionary = p.job
	if j.is_empty():
		return []
	var what: String = "Building the pad" if String(j.get("what", "")) == "pad" else "Building the portal" if String(j.get("step", "")) == "portal" else "Digging the tube"
	return [("%s: %s" % [what, j.pause]) if String(j.get("pause", "")) != "" else "%s  %d%%" % [what, 100 - percent(int(j.ticks), int(j.total))]]


## The crews' first part: each press names the next.
static func _first(p: Dictionary, bunker: int) -> Dictionary:
	var all: Array = PARTS.keys()
	var next: String = all[(all.find(String(p.first)) + 1) % all.size()]
	return _b("Repairs", PARTS[String(p.first)], "Which part of the tube works the crews mend first.\nPress for: %s." % PARTS[next], "air_o_repair", {"cmd": {"type": "air_repair", "building_id": bunker, "part": next}})


static func _site(w: SimWorld, fid: int, title: String, cmd: Dictionary) -> Dictionary:
	var b := _b(title, "click the ground", "You choose where it stands, near the bunker's entrance.", "air_o_site", {"pick": {"cmd": cmd, "want": "site", "words": "%s: click open ground near the bunker. Esc cancels." % title.to_upper()}})
	var why := w.preview_command(cmd.merged({"issuer": fid}))
	if why != "":
		b.why = why
	return b


static func _pad_card(w: SimWorld, fid: int, bunker: int) -> Dictionary:
	var p := AirTube13.page(w, bunker, fid)
	var lines: Array = _job_lines(p)
	var out: Array = []
	var stands := int(p.get("pad", -1)) >= 0 and w.entities.has(int(p.get("pad", -1)))
	if stands:
		var e: Dictionary = w.entities[int(p.pad)]
		lines.append("Pad %d%%  ·  lift %d%%" % [percent(float(e.hp), float(e.max_hp)), percent(int(p.lift), int(C5.part("pad").lift_hp))])
		for err in [AirTube13.lift_error(w, bunker)]:
			lines.append(err if err != "" else "Pad and lift work.")
		var top := AirWing13.craft_page(w, int(p.on), fid)
		lines.append("On the pad: %s" % (craft_name(top) if not top.is_empty() else "nobody"))
		for b in p.bookings:
			if String(b.lane) == AirTube13.PAD_LANE and b.state != "past":
				lines.append("Lift: %s" % _who(w, fid, b))
				break
		for part in [["pad", "Repair Pad First"], ["lift", "Repair Lift First"]]:
			out.append(_now(_b(part[1], "crews", "Crews mend this before anything else on the tube works.", "air_o_repair", {"cmd": {"type": "air_repair", "building_id": bunker, "part": part[0]}}), String(p.first) == part[0], "This order already stands."))
	else:
		var cmd := {"type": "air_pad", "building_id": bunker}
		lines.append("No pad: Gryphons land here, and every aircraft when the tube is shut.")
		out.append(_b("Build Pad", HT.cost_text(p.pad_cost), "A pad of 32 m with a lift down to the hangar floors.\nCost: %s" % HT.cost_text_long(p.pad_cost), "a_g13_air_pad", {"cmd": cmd}))
		out.append(_site(w, fid, "Pick Pad Site", cmd))
	if not (p.job as Dictionary).is_empty():
		out.append(_b("Stop Building", "half paid back", "Crews stop. Half of the price comes back.", "air_o_stop", {"cmd": {"type": "air_cancel", "building_id": bunker}}))
	out.append(_b("Launch Tube", "portal, guns", "The launch tube and its portal.", "air_tube", _go("tube", bunker)))
	return {"title": "AIRCRAFT PAD  ·  %s" % bunker_name(w, bunker), "lines": lines, "buttons": out, "icon": "a_g13_air_pad", "back": {"view": "tube", "id": bunker, "page": 0}}


static func _who(w: SimWorld, fid: int, b: Dictionary) -> String:
	var p := AirWing13.craft_page(w, int(b.who), fid)
	var name := craft_name(p) if not p.is_empty() else "Drones" if String(b.kind) == "eject" or String(b.lane).begins_with("drone") else "Aircraft"
	return "%s, %s" % [name, {"launch": "launch", "return": "return", "eject": "salvo", "pad": "pad lift"}.get(String(b.kind), "trip")]


static func _times_card(w: SimWorld, fid: int, bunker: int, page: int) -> Dictionary:
	var p := AirTube13.page(w, bunker, fid)
	var out: Array = []
	var booked: Array = []
	var list: Array = (p.bookings as Array).filter(func(b): return b.state != "past")
	list.sort_custom(func(a, b): return int(a.start) < int(b.start) or int(a.start) == int(b.start) and int(a.id) < int(b.id))
	for b in list:
		booked.append(int(b.who))
		var sub: String = "under way" if b.state == "run" else String(b.error) if String(b.error) != "" else "at %s" % HT.clock_text(maxi(0, int(b.start)))
		var row := _b(_who(w, fid, b), short(sub), "%s\nFloor B%d.%s" % [_who(w, fid, b), int(b.floor) + 1, "\n" + String(b.error) if String(b.error) != "" else ""], "air_o_times")
		var c := AirWing13.craft_page(w, int(b.who), fid)
		if not c.is_empty():
			row.merge(_go("craft", int(b.who), {"ids": [int(b.who)]}))
			row.icon = String(c.unit)
		else:
			row.merge(_go("tube", bunker))
		out.append(row)
	for c in AirWing13.list(w, fid):
		if int(c.building_id) == bunker and not booked.has(int(c.id)) and (bool(c.go) or bool(c.outside) and String(c.act) == "home"):
			var why := waits(c)
			out.append(_b(craft_name(c) + ", waits", short(why if why != "" else state_words(c)), "\n".join(craft_lines(w, c)), String(c.unit), _go("craft", int(c.id), {"ids": [int(c.id)]})))
	var lines: Array = ["Match clock %s. Each trip has the tube, floor by floor, for itself." % HT.clock_text(w.tick)]
	lines.append_array((p.stops as Array).slice(0, 3))
	return {"title": "LAUNCH CONTROL  ·  %s  ·  %d booked" % [bunker_name(w, bunker), list.size()], "lines": lines if not out.is_empty() else ["Nobody waits to leave or to come home."] + p.stops, "icon": "air_o_times",
		"buttons": paged(out, page, func(n): return {"view": "times", "id": bunker, "page": n}), "back": {"view": "tube", "id": bunker, "page": 0}}


# ---------------------------------------------------------------- the floors
static func _fit_card(w: SimWorld, fid: int, at: Dictionary) -> Dictionary:
	var out: Array = []
	var id := int(at.floor.id)
	for type in C5.ORDER:
		var def: Dictionary = C5.FLOORS[type]
		out.append(_b(String(U.room_def(type).name), HT.cost_text(def.cost), "%s\nCost: %s, %s" % [U.room_def(type).function, HT.cost_text_long(def.cost), secs(int(def.ticks))], "us_" + type,
			{"cmd": {"type": "air_floor", "building_id": int(at.bunker), "floor_id": id, "floor_type": type}, "leave": true}))
	return {"title": "AIR FLOORS  ·  %s" % depth(w, int(at.bunker), id), "lines": ["Each takes a whole floor. From the top: Basilisk, Seraph, hospital, Gryphon, Wyvern, Furies, stores.", "Flying floors need the launch tube down to them."], "buttons": out, "icon": "air_tube"}


static func _floor_card(w: SimWorld, fid: int, at: Dictionary, st: Dictionary) -> Dictionary:
	match String(at.type):
		"air_furies":
			return _drone_card(w, fid, at, String(st.drone)) if String(st.get("view", "")) == "drone" and AirWing13.Furies13.TYPES.has(st.get("drone", "")) else _furies_card(w, fid, at)
		"air_hospital":
			return _hospital_card(w, fid, at)
		"air_stores":
			return _stores_card(w, fid, at)
		"air_wyvern", "air_gryphon", "air_basilisk", "air_seraph":
			return _factory_card(w, fid, at)
	return {}


static func _title(w: SimWorld, at: Dictionary) -> String:
	return "%s  ·  %s" % [depth(w, int(at.bunker), int(at.floor.id)), String(U.room_def(at.type).name).to_upper()]


static func _cmd(at: Dictionary, type: String, extra := {}) -> Dictionary:
	return {"cmd": {"type": type, "building_id": int(at.bunker), "floor_id": int(at.floor.id)}.merged(extra, true)}


static func rack_line(w: SimWorld, fid: int, at: Dictionary) -> String:
	for r in AirWing13.Stores13.page(w, int(at.bunker), fid).get("racks", []):
		if int(r.floor_id) == int(at.floor.id):
			return "Weapons rack %d/%d%s" % [int(r.ammo), int(r.cap), "  ·  " + short(String(r.wait), 60) if String(r.wait) != "" and int(r.ammo) < int(r.cap) else ""]
	return ""


## Why its air floors are slow or on the bank, or "". Also when the bunker's own grid serves the lights but has cut off an air floor (power13.gd).
static func power_words(w: SimWorld, entrance: Dictionary) -> String:
	if AirWing13.Stores13.Bank13.grid_power(w, entrance):
		return ""
	return CARRIED if AirWing13.Stores13.Bank13.carries(w, int(entrance.id)) else DARK


## Ticks until the next aircraft leaves the line, -1 when it is empty.
static func line_left(p: Dictionary) -> int:
	for i in range((p.line as Array).size() - 1, -1, -1):
		if int(p.line[i]) >= 0:
			return int(p.line[i]) + (p.line.size() - 1 - i) * int(p.cell_ticks)
	return -1


static func _factory_card(w: SimWorld, fid: int, at: Dictionary) -> Dictionary:
	var p := AirWing13.page(w, int(at.bunker), int(at.floor.id), fid)
	if p.is_empty():
		return {}
	var type := String(p.craft)
	var T := C5.craft(type)
	var name := String(T.name)
	var lines: Array = []
	if String(p.off) != "" or String(p.why) != "":
		lines.append(String(p.off) if String(p.off) != "" else String(p.why))
	elif String(p.alarm) != "":
		lines.append("Danger near: %s" % ("on alert" if p.alarm == "alert" else "getting ready"))
	var busy: int = (p.line as Array).filter(func(t): return int(t) >= 0).size()
	if bool(p.locked):
		lines.append("Two Seraphs belong to this floor. A lost one is built in the module only.")
	else:
		lines.append("Build line empty" if busy == 0 and int(p.queue) == 0 else "Building %d, next in %s%s" % [busy, secs(line_left(p)), "  ·  %d waiting" % int(p.queue) if int(p.queue) > 0 else ""])
	if int(p.crew) < 100:
		lines.append("Crew %d%% after a raid%s" % [int(p.crew), ": half speed" if int(p.crew) < C5.wing_rule("crew_half") else ""])
	lines.append("Hangar %d of %d  ·  deck %d of %d" % [(p.crafts as Array).size(), int(p.places), (p.deck as Array).filter(func(i): return int(i) >= 0).size(), (p.deck as Array).size()])
	if int(p.store) > 0:   # the approved hall has a bay more than it parks in
		var wings := int(p.places) - int(p.bays) - int(p.store)
		lines.append("%d bays, one kept clear as the exit, %d below%s" % [int(p.bays) + 1, int(p.store), ", %d in the new wing" % wings if wings > 0 else ""])
	if int(p.hall_ticks) > 0:
		lines.append("%s: %s left" % ["Build module" if type == "seraph" else "New hangar wing", secs(int(p.hall_ticks))])
	var rack := rack_line(w, fid, at)
	if rack != "":
		lines.append(rack)
	var out: Array = []
	out.append(_b("Build %s" % name, HT.cost_text(T.cost), "One %s, built on this floor's line.\nCost: %s" % [name, HT.cost_text_long(T.cost)], String(T.unit), _cmd(at, "air_build", {"count": 1})))
	if int(p.queue) > 0:
		out.append(_b("Take One Back", "paid back", "Takes back an aircraft that waits for the line.", "air_o_stop", _cmd(at, "air_unbuild")))
	if not bool(p.locked):
		out.append_array(_keep(at, "air_keep", int(p.keep), 1, "aircraft", {}))
	var auto: Array = AUTO.get(type, ["Ready", "Auto: when the enemy comes near, aircraft are brought to the deck by themselves."])
	out.append(_b("%s: %s" % [auto[0], "Auto" if bool(p.auto) else "By Hand"], "", auto[1], "air_o_auto", _cmd(at, "air_auto", {"on": not bool(p.auto)})))
	if type == "basilisk":
		_ramp_part(w, fid, at, lines, out)
	if type == "seraph":
		_seraph_part(w, fid, at, lines, out, p)
	elif int(p.halls) < int(p.halls_most):
		out.append(_b("Bigger Hangar", HT.cost_text(p.hall_cost), "Room for %d more.\nCost: %s" % [int(C5.factory(String(p.type)).hangar.bays), HT.cost_text_long(p.hall_cost)], "air_o_wing", _cmd(at, "air_hangar")))
	if (p.crafts as Array).size() == 1:
		var c: Dictionary = p.crafts[0]
		out.append(_b(craft_name(c), short(state_words(c)), "\n".join(craft_lines(w, c)), String(c.unit), _go("craft", int(c.id), {"ids": [int(c.id)]})))
	elif not (p.crafts as Array).is_empty():
		out.append(_b("All %ss" % name, "%d aircraft" % (p.crafts as Array).size(), "Orders for every %s of this floor at once." % name, String(T.unit), _go("craft", int(p.crafts[0].id), {"ids": (p.crafts as Array).map(func(c): return int(c.id))})))
	return {"title": _title(w, at), "lines": lines, "buttons": out, "icon": "us_" + String(at.type), "own": true}


## Fewer and more of what a floor holds by itself.
static func _keep(at: Dictionary, order: String, now: int, step: int, what: String, extra: Dictionary, key := "keep") -> Array:
	var less := _b("Keep Fewer", "keeps %d" % now, "The floor makes %s by itself until it has this many. 0: only on your order." % what, "air_o_less", _cmd(at, order, {key: maxi(0, now - step)}.merged(extra)))
	if now <= 0:
		less.erase("cmd")
		less.why = "It keeps none already."
	return [less, _b("Keep More", "keeps %d" % now, "The floor makes %s by itself until it has this many." % what, "air_o_more", _cmd(at, order, {key: now + step}.merged(extra)))]


static func _portal_line(name: String, r: Dictionary) -> String:
	if not (r.job as Dictionary).is_empty():
		return "%s: being built" % name
	if int(r.portal_percent) <= 0:
		return "%s: destroyed" % name
	return "%s %d%%, %s" % [name, int(r.portal_percent), iris_words(int(r.iris))]


static func _ramp_part(w: SimWorld, fid: int, at: Dictionary, lines: Array, out: Array) -> void:
	var r := AirWing13.Basilisk13.ramp_page(w, int(at.bunker), int(at.floor.id), fid)
	if r.is_empty():
		return
	lines.append(_portal_line("Portal", r) + "  ·  %d can fly  ·  %s near" % [int(r.ready), plural(int(r.threats), "threat")])
	if String(r.why) != "":
		lines.append(String(r.why))
	var go := _b("Scramble", "all ready ones", "Every Basilisk that is ready is shot up the ramp, one each 4 s, to guard the bunker.", "air_o_scramble", _cmd(at, "air_scramble", {"count": 0}))
	out.append(go)
	var to := _b("Scramble There", "click a target", "They fly to the place, or at the aircraft, that you click.", "air_o_air", {"pick": {"cmd": _cmd(at, "air_scramble", {"count": 0}).cmd, "want": "scramble", "words": "SCRAMBLE: click an enemy aircraft or a place. Esc cancels."}})
	if String(r.orders.scramble) != "":
		to.why = String(r.orders.scramble)
	out.append(to)
	var one := String(r.rule) == "match"
	out.append(_b("Send: %s" % ("One Each" if one else "All"), "", "By itself the floor sends one Basilisk for each threat, or all it has.", "air_o_rule", _cmd(at, "air_rule", {"rule": "all" if one else "match"})))
	if int(r.portal_percent) <= 0:
		out.append(_b("Rebuild Portal", HT.cost_text(r.ramp_cost), "The ramp's own portal.\nCost: %s" % HT.cost_text_long(r.ramp_cost), "a_g13_air_ramp", _cmd(at, "air_ramp")))


static func _seraph_part(w: SimWorld, fid: int, at: Dictionary, lines: Array, out: Array, p: Dictionary) -> void:
	var r := AirWing13.Seraph13.floor_page(w, int(at.bunker), int(at.floor.id), fid)
	if r.is_empty():
		return
	lines.append(_portal_line("Cradle portal", r) + ("  ·  %d Seraphs still to come" % int(r.owed) if int(r.owed) > 0 else ""))
	lines.append("%d wounded outside%s" % [int(r.waiting), ", %d under enemy anti-air" % int(r.covered) if int(r.covered) > 0 else ""])
	for why in [String(r.why), String(r.hospital)]:
		if why != "":
			lines.append(why)
	if String(r.module) == "locked":
		out.push_front(_b("Buy Module", HT.cost_text(r.module_cost), "Opens the locked roll door: a hall that builds one Seraph and stores two.\nCost: %s, %s" % [HT.cost_text_long(r.module_cost), secs(int(C5.factory("air_seraph").hangar.ticks))], "air_o_module", _cmd(at, "air_hangar")))
	elif String(r.module) == "building":
		out.push_front(_b("Build Module", "being built", "", "air_o_module", {"why": "Crews are building it: %s left." % secs(int(r.module_ticks))}))
	if int(r.portal_percent) <= 0:
		out.append(_b("Rebuild Portal", HT.cost_text(r.portal_cost), "The cradle tube's own portal.\nCost: %s" % HT.cost_text_long(r.portal_cost), "a_g13_air_cradle", _cmd(at, "air_ramp")))


static func _mag_words(p: Dictionary) -> String:
	var m: Dictionary = p.magazine
	match String(m.state):
		"fire":
			return "Magazine: firing, %d left" % int(m.get("left", 0))
		"cool":
			return "Magazine: gas recharging, %s" % secs(int(m.t))
	var n := 0
	for t in AirWing13.Furies13.TYPES:
		n += int(p.chain[t])
	return "Magazine: %d of %d canisters on the chain" % [n, int(p.chain_places)]


static func _furies_card(w: SimWorld, fid: int, at: Dictionary) -> Dictionary:
	var p := AirWing13.Furies13.page(w, int(at.bunker), int(at.floor.id), fid)
	if p.is_empty():
		return {}
	var F := AirWing13.Furies13
	var lines: Array = []
	if String(p.off) != "" or String(p.why) != "":
		lines.append(String(p.off) if String(p.off) != "" else String(p.why))
	var flying := 0
	for t in F.TYPES:
		flying += int(p.out[t])
	lines.append("Store %d of %d  ·  %d in the air" % [int(p.held), int(p.places), flying])
	lines.append(_mag_words(p) + ("  ·  %s waiting" % plural((p.orders as Array).size(), "salvo") if not (p.orders as Array).is_empty() else ""))
	var made: Array = (p.lines as Array).filter(func(l): return String(l.get("type", "")) != "")
	lines.append("Lines: %s%s" % ["idle" if made.is_empty() else ", ".join(made.map(func(l): return F.NAMES[l.type])), "  ·  %d batches waiting" % (p.queue as Array).size() if not (p.queue as Array).is_empty() else ""])
	var rack := rack_line(w, fid, at)
	if rack != "":
		lines.append(rack)
	var out: Array = []
	for t in F.TYPES:
		out.append(_b(F.NAMES[t], "%d in, %d out" % [int(p.stock[t]) + int(p.worn[t]), int(p.out[t])], {"strix": "Flies far and dives on a target. Only on your order.", "harpy": "Hovers and drops grenades: goes up by itself against ground troops.", "halo": "Hunts drones and helicopters: goes up by itself."}[t], "a_ua05_" + t,
			_go("drone", int(at.floor.id), {"drone": t})))
	var mix: Array = F.TYPES.filter(func(t): return int(p.recipe[t]) > 0).map(func(t): return "%d %s" % [int(p.recipe[t]), F.NAMES[t]])
	var pick := {"cmd": _cmd(at, "air_drone_launch", {"drone": "mix", "count": 1}).cmd, "want": "salvo", "words": "MIXED SALVO: click an enemy or a place. Esc cancels."}
	var go := _b("Mixed Salvo", ", ".join(mix) if not mix.is_empty() else "nothing chosen", "One salvo with several types. Open a type to choose how many of it go along.\nA type that cannot attack what you click flies there and looks for a target of its own.", "air_o_salvo", {"pick": pick})
	var no := probe(w, fid, pick.cmd)
	if no != "":
		go.why = no
	out.append(go)
	out.append(_b("Call All Home", "%d in the air" % flying, "Every drone of this floor comes back to the store.", "air_o_home", _cmd(at, "air_drone_home")))
	out.append(_b("Cancel Salvos", "%d waiting" % (p.orders as Array).size(), "Salvos that have not left the magazine are taken back.", "air_o_stop", _cmd(at, "air_drone_cancel", {"order_id": -1})))
	return {"title": _title(w, at), "lines": lines, "buttons": out, "icon": "us_air_furies", "own": true}


static func _drone_card(w: SimWorld, fid: int, at: Dictionary, t: String) -> Dictionary:
	var p := AirWing13.Furies13.page(w, int(at.bunker), int(at.floor.id), fid)
	if p.is_empty():
		return {}
	var name := String(AirWing13.Furies13.NAMES[t])
	var noses: Array = AirWing13.Furies13.T(t).noses
	var nose := String(p.nose[t])
	var next: String = noses[(noses.find(nose) + 1) % noses.size()]
	var batch := int(p.batch)
	var lines: Array = ["%d ready, %d being rearmed, %d in the air" % [int(p.stock[t]), int(p.worn[t]), int(p.out[t])], _mag_words(p)]
	if String(p.off) != "" or String(p.why) != "":
		lines.push_front(String(p.off) if String(p.off) != "" else String(p.why))
	lines.append("Nose: %s  ·  %d on the chain" % [NOSES.get(nose, nose), int(p.chain[t])])
	if int(p.broken[t]) > 0 or p.bench == t:
		lines.append("Strip-down bench: %s" % ("making one out of two" if p.bench == t else "%d damaged, two make one" % int(p.broken[t])))
	var out: Array = []
	var pick := {"cmd": _cmd(at, "air_drone_launch", {"drone": t, "nose": nose, "count": 6}).cmd, "want": "air" if t == "halo" else "salvo", "words": "LAUNCH %s: click %s. Esc cancels." % [name.to_upper(), "an enemy aircraft or drone" if t == "halo" else "an enemy or a place"]}
	if t == "halo":
		pick.want = "salvo"
		pick.words = "LAUNCH HALO: click an enemy aircraft or a place. Esc cancels."
	var go := _b("Launch Six", "click a target", "The magazine throws six out, one a second. They attack what you click, or what they find there.", "air_o_salvo", {"pick": pick})
	var why := probe(w, fid, pick.cmd)
	if why != "":
		go.why = why
	out.append(go)
	out.append(_b("Nose: %s" % cap(NOSES.get(nose, nose)), "next: %s" % NOSES.get(next, next), "What the next ones carry.", "air_o_nose", _cmd(at, "air_drone_nose", {"drone": t, "nose": next})))
	out.append(_b("Build Six", HT.cost_text(p.costs[t]), "A batch of six.\nCost: %s" % HT.cost_text_long(p.costs[t]), "a_ua05_" + t, _cmd(at, "air_drone_build", {"drone": t, "count": 1})))
	out.append_array(_keep(at, "air_drone_keep", int(p.keep[t]), batch * 2, "drones", {"drone": t}))
	var mine := int(p.recipe[t])
	for step in [-1, 1]:
		var b := _b("Mix: One %s" % ("Fewer" if step < 0 else "More"), "%d of six" % mine, "How many of these go up in a Mixed Salvo.", "air_o_less" if step < 0 else "air_o_more", _cmd(at, "air_drone_mix", {"drone": t, "count": maxi(0, mine + step)}))
		var err := "None of them is in the mix." if mine + step < 0 else probe(w, fid, b.cmd)
		if err != "":
			b.erase("cmd")
			b.why = err
		out.append(b)
	if (p.auto as Dictionary).has(t):
		out.append(_b("Launch: %s" % ("Auto" if bool(p.auto[t]) else "On Order"), "", "Auto: they go up by themselves when a threat comes in range.", "air_o_auto", _cmd(at, "air_drone_auto", {"drone": t, "on": not bool(p.auto[t])})))
	out.append(_b("Call Home", "%d in the air" % int(p.out[t]), "These drones come back to the store.", "air_o_home", _cmd(at, "air_drone_home", {"drone": t})))
	return {"title": "%s  ·  %s" % [depth(w, int(at.bunker), int(at.floor.id)), name.to_upper()], "lines": lines, "buttons": out, "icon": "a_ua05_" + t, "back": {"view": "floor", "id": int(at.floor.id), "page": 0}}


static func _hospital_card(w: SimWorld, fid: int, at: Dictionary) -> Dictionary:
	var p := AirWing13.Hospital13.page(w, int(at.bunker), fid)
	if p.is_empty():
		return {}
	var lines: Array = []
	for why in [String(p.off), String(p.why)]:
		if why != "" and not lines.has(why):
			lines.append(why)
	var ward := func(k: String) -> String: return "%d/%d" % [int(p.wards[k].taken), int(p.wards[k].beds)]
	lines.append("Theatres %s  ·  intensive care %s  ·  recovery %s" % [ward.call("theatre"), ward.call("icu"), ward.call("ward")])
	lines.append("Quarantine %s  ·  prosthetics %s  ·  morgue %d" % [ward.call("quarantine"), ward.call("fitting"), int(p.dead)])
	lines.append("%s, %d beds free" % [plural((p.patients as Array).size(), "patient"), int(p.free)])
	var stuck: Array = (p.patients as Array).filter(func(x): return String(x.why) != "")
	if not stuck.is_empty():
		lines.append("%s: %s" % [plural(stuck.size(), "waits", "wait"), stuck[0].why])
	lines.append("Treatments %d  ·  blood %d bags%s" % [int(p.doses), int(p.blood), "" if int(p.blood) >= 2 else ": operations take twice as long"])
	var l: Dictionary = p.lift
	var doing := func(x: Dictionary) -> String: return "damaged" if bool(x.down) else {"idle": "free", "load": "loading", "ride": "moving", "unload": "unloading", "back": "going back"}[String(x.state)]
	lines.append(String(l.why) if String(l.why) != "" else "Casualty lifts: %s  ·  stores lift: %s" % [", ".join((p.cars as Array).map(doing)), doing.call(l)])
	var out: Array = []
	out.append(_b("Extra Beds: %s" % ("On" if bool(p.mass) else "Off"), "", "For many wounded at once: six more recovery beds, but each takes a quarter longer.\nLightly wounded walk back to duty at once at 60% health. The dying wait until last and may not live.", "air_o_beds", _cmd(at, "air_mass", {"on": not bool(p.mass)})))
	out.append(_b("Medical Lifts: %s" % ("On" if bool(l.on) else "Off"), "", "Two casualty lifts bring the wounded down from the aircraft, a third lift brings medical crates.", "air_o_lift", _cmd(at, "air_medlift", {"on": not bool(l.on)})))
	for b in _keep(at, "air_medstock", int(p.want), 20, "treatments", {}, "amount"):
		b.title = "Medicine: " + ("Less" if b.icon == "air_o_less" else "More")
		b.tip = "How many treatments the shelves are kept at. A crate of eight costs %s." % HT.cost_text_long(p.crate)
		out.append(b)
	for b in _keep(at, "air_blood", int(p.blood_want), 10, "bags", {}, "amount"):
		b.title = "Blood: " + ("Less" if b.icon == "air_o_less" else "More")
		b.tip = "How many bags the blood bank is kept at. An operation takes two. A bag costs %s." % HT.cost_text_long(C5.hospital("depth").blood_cost)
		out.append(b)
	out.append(_b("Quarantine: %s" % ("On" if bool(p.isolate) else "Off"), "", "On: infected soldiers are cleaned behind the airlock first, two at a time.\nOff: they go straight to a bed, and each makes another patient ill, who stays longer.", "air_o_rule", _cmd(at, "air_quarantine", {"on": not bool(p.isolate)})))
	var why_not := String(p.off)
	for id in w.sys_state[AirWing13.KEY].floors:
		var f: Dictionary = w.sys_state[AirWing13.KEY].floors[id]
		if int(f.bunker) == int(at.bunker) and String(f.type) == "air_seraph" and int(f.owner) == fid and why_not == "":
			out.append(_b("Seraph Floor", depth(w, int(at.bunker), int(id)), "The aircraft that bring the wounded.", "us_air_seraph", {"jump": [int(at.bunker), int(id)]}))
	return {"title": _title(w, at), "lines": lines, "buttons": out, "icon": "us_air_hospital", "own": true}


static func _stores_card(w: SimWorld, fid: int, at: Dictionary) -> Dictionary:
	var p := AirWing13.Stores13.page(w, int(at.bunker), fid)
	if p.is_empty():
		return {}
	var lines: Array = []
	if String(p.why) != "":
		lines.append(String(p.why))
	lines.append("Shelves %d of %d ammo, kept at %d" % [int(p.shelf), int(p.shelf_cap), int(p.want)])
	if p.has("energy"):
		lines.append("Energy bank %d%%, enough for %s%s" % [percent(int(p.energy), int(p.full)), plural(int(p.launches), "launch", "launches"), "  ·  running the air floors" if bool(p.carry) else ""])
		lines.append("Fuel tanks %d of %d, kept at %d" % [int(p.fuel), int(p.fuel_most), int(p.fuel_want)])
	for r in p.racks:
		lines.append("%s rack %d/%d%s" % [_floor_name(r.type), int(r.ammo), int(r.cap), "  ·  " + short(String(r.wait), 50) if String(r.wait) != "" and int(r.ammo) < int(r.cap) else ""])
	var out: Array = []
	for l in p.lifts:
		var state: String = String(l.why) if String(l.why) != "" else {"idle": "free", "load": "loading", "up": "going up", "unload": "unloading", "back": "coming back"}.get(String(l.state), l.state)
		out.append(_b("%s Lift: %s" % [{"wyvern": "Wyvern", "basilisk": "Basilisk"}.get(String(l.name), "Main"), "On" if bool(l.on) else "Off"], short(state), "It carries packed weapons up to the floors and empty frames down.\n%s\nPress to %s it." % [cap(state), "stop" if bool(l.on) else "start"], "air_o_lift", _cmd(at, "air_lift", {"lift": String(l.name), "on": not bool(l.on)})))
	var order: Array = [-1] + (p.racks as Array).map(func(r): return int(r.floor_id))
	var next: int = order[(order.find(int(p.first)) + 1) % order.size()]
	var word := func(id: int) -> String:
		for r in p.racks:
			if int(r.floor_id) == id:
				return _floor_name(r.type)
		return "emptiest"
	out.append(_b("First: %s" % cap(word.call(int(p.first))), "next: %s" % word.call(next), "Which floor's rack the lifts fill first.", "air_o_rule", _cmd(at, "air_first", {"floor_id": next})))
	for b in _keep(at, "air_shelf", int(p.want), 200, "ammo", {}, "amount"):
		b.title = "Ammo: " + ("Less" if b.icon == "air_o_less" else "More")
		b.tip = "How much ammo is brought down from the bunker's stock onto these shelves."
		out.append(b)
	if p.has("energy"):
		for b in _keep(at, "air_fuel", int(p.fuel_want), 100, "fuel", {}, "amount"):
			b.title = "Fuel: " + ("Less" if b.icon == "air_o_less" else "More")
			b.tip = "How much fuel the tanks are kept at. The aircraft of this bunker fill up from them first."
			out.append(b)
		out.append(_b("Bank: %s" % ("Launches Only" if bool(p.hold) else "Launches and Floors"), "", "The energy bank pays for every launch. Empty, launches take longer.\nLaunches and Floors: in a power shortage it also keeps the air floors at full speed for a while.", "air_o_auto", _cmd(at, "air_bank", {"on": not bool(p.hold)})))
	return {"title": _title(w, at), "lines": lines, "buttons": out, "icon": "us_air_stores", "own": true}


static func _floor_name(type: String) -> String:
	return {"air_furies": "Furies", "air_hospital": "hospital", "air_stores": "stores"}.get(type, String(C5.craft(String(C5.factory(type).get("craft", ""))).get("name", type)) if type in ["air_wyvern", "air_gryphon", "air_basilisk", "air_seraph"] else type)


# ---------------------------------------------------------------- a click on the map
## The order of a pick button for a click at p on entity t (or null); {why} when the click does not fit.
static func order_at(w: SimWorld, fid: int, pick: Dictionary, p: Vector2, t) -> Dictionary:
	var cmd: Dictionary = (pick.cmd as Dictionary).duplicate(true)
	cmd.issuer = fid
	var foe: bool = t != null and t.kind in ["unit", "building"] and w.is_enemy(fid, int(t.owner))
	match String(pick.want):
		"site":
			var size := int(Content.building(C5.PAD if cmd.type == "air_pad" else C5.PORTAL).size)
			cmd.cell = Vector2i(floori(p.x), floori(p.y)) - Vector2i(size / 2, size / 2)
			return cmd
		"air", "enemy":
			if not foe:
				return {"why": "Click an enemy aircraft." if pick.want == "air" else "Click an enemy."}
			cmd.target_id = int(t.id)
			return cmd
		"strike", "salvo", "scramble":
			if foe and (pick.want != "scramble" or bool(Content.unit(String(t.def)).get("is_air", false))):
				cmd.target_id = int(t.id)
				return cmd
		"troops":
			var ids := near_troops(w, fid, p, int((cmd.craft_ids as Array)[0]))
			if not ids.is_empty():
				cmd.unit_ids = ids   # for wounded alone the key stays out: the world refuses an empty list
	cmd.target = p
	return cmd


## Own soldiers on their feet near p, nearest first, as many as the Gryphon has seats; with room for a vehicle also one light vehicle.
static func near_troops(w: SimWorld, fid: int, p: Vector2, craft_id: int) -> Array:
	var c := Craft13.craft(w, craft_id)
	var room: Dictionary = C5.craft(String(c.type)).caps[String(c.setup)]
	var used: Dictionary = SimWorld.Transport.group_load(Craft13.unit_of(w, c))
	var foot := int(room.foot) - int(used.get("foot", 0))
	var cars := int(room.vehicle) - int(used.get("vehicle", 0))
	var list: Array = w.units_of(fid).filter(func(u): return (u.pos as Vector2).distance_to(p) <= PICK_NEAR and not u.has("garrisoned_in") and not u.has("wing13") and not u.has("fury13") and not bool(u.get("wounded", false)))
	list.sort_custom(func(a, b):
		var x: float = (a.pos as Vector2).distance_squared_to(p)
		var y: float = (b.pos as Vector2).distance_squared_to(p)
		return x < y or x == y and int(a.id) < int(b.id))
	var out: Array = []
	for u in list:
		if String(Content.unit(String(u.def)).get("move_class", "foot")) == "foot":
			var n: int = SimWorld.Transport._count_of(String(u.def))
			if n <= foot:
				foot -= n
				out.append(int(u.id))
		elif cars > 0 and AirWing13.Lift13.light(String(u.def)):
			cars -= 1
			out.append(int(u.id))
	return out


## Ask for the click: the bunker view closes, the next left click on the map gives the order, a refused one says why and may be tried again.
static func arm(hud, pick: Dictionary) -> void:
	var sw = hud._bunker_switch()
	if sw != null and hud.bunker.active:
		sw.leave()
	hud.mv.g2.arm("cell_cmd", {"status": String(pick.words), "on_cell": func(p): return place(hud, pick, p), "preview": func(ci, p): _mark(hud, ci, p)})


static func place(hud, pick: Dictionary, p: Vector2) -> bool:
	var w: SimWorld = hud._world()
	if w == null:
		return true
	var cmd := order_at(w, hud._pf(), pick, p, hud.mv.entity_at(p, true))
	var why := String(cmd.why) if cmd.has("why") else w.preview_command(cmd)
	if why != "":
		hud._push_alert(why, HT.RED, null, "air13_no")
		return false
	hud._issue(cmd)
	return true


static func _mark(hud, ci: CanvasItem, p: Vector2) -> void:
	var s: Vector2 = hud.mv.world_to_screen(p)
	ci.draw_arc(s, 10.0, 0.0, TAU, 20, HT.AMBER, 2.0)
	ci.draw_line(s - Vector2(14, 0), s + Vector2(14, 0), HT.AMBER, 1.0)
	ci.draw_line(s - Vector2(0, 14), s + Vector2(0, 14), HT.AMBER, 1.0)


# ---------------------------------------------------------------- the card on screen
static func readable(hud) -> bool:
	return hud.mv == null or not hud.mv.has_method("world_readable") or hud.mv.world_readable()


static func _here(hud) -> Dictionary:
	return hud.bunker.current_floor()


static func _air_floor(floor: Dictionary) -> bool:
	return C5.FLOORS.has(String(floor.get("room", {}).get("full13", "")))


## What the card shows now, {} when it is not the air wing's.
static func state_of(hud) -> Dictionary:
	if hud.bunker.active:
		var floor := _here(hud)
		var here := int(floor.get("id", -1))
		if String(hud.bunker.page) == PAGE:
			var st: Dictionary = hud.get_meta(META, {"view": "wing", "id": -1, "page": 0, "at": here})
			if int(st.get("at", here)) == here:
				return st
			hud.bunker.page = "floor"   # another floor is looked at: its own controls
		if String(hud.bunker.page) == "floor" and _air_floor(floor) and int(hud.get_meta(META_PLAIN, -1)) != here and hud.bunker.selected_ids().is_empty():
			return {"view": "floor", "id": here, "page": 0, "at": here}
		return {}
	var s: Dictionary = hud.get_meta(META_S, {})
	return s if not s.is_empty() and String(s.of) == _of(hud) else {}


static func _of(hud) -> String:
	var sel = hud.mv.get("selection") if hud.mv != null else null
	return str(sel) if sel != null else ""


static func open(hud, st: Dictionary) -> void:
	if hud.bunker.active:
		hud.set_meta(META, {"page": 0}.merged(st, true).merged({"at": int(_here(hud).get("id", -1))}, true))
		if String(hud.bunker.page) == PAGE:
			_redraw(hud)
		else:
			hud.bunker.set_page(hud, PAGE)
	else:
		hud.set_meta(META_S, {"page": 0}.merged(st, true).merged({"of": _of(hud)}, true))
		_redraw(hud)


static func _redraw(hud) -> void:
	hud._card_sig = "?"
	hud._refresh()


## The card of this tick: worked out once, however often it is asked for.
static func now(hud, w: SimWorld, st: Dictionary) -> Dictionary:
	var sel: Array = hud.bunker.selected_ids() if hud.bunker.active else []
	var key := "%d|%d|%s|%s" % [w.get_instance_id(), w.tick, st, sel]
	var hit: Array = hud.get_meta(META_HIT, ["", {}])
	if hit[0] == key or not readable(hud):
		return hit[1]
	var c := card(w, hud._pf(), st, sel)
	hud.set_meta(META_HIT, [key, c])
	return c


## Added to the card's signature: it is built anew when a button changes. Tooltips are kept up to date in place.
static func sig(hud, w: SimWorld) -> String:
	if not plays(w, hud._pf()):
		return ""
	var st := state_of(hud)
	if st.is_empty():
		return ""
	var c := now(hud, w, st)
	var i := 0
	for rec in hud._card_buttons:
		if rec.has("air") and i < (c.get("buttons", []) as Array).size():
			rec.tip = String(c.buttons[i].tip)
			i += 1
	return "|air" + str(c.get("title", "")) + str((c.get("buttons", []) as Array).map(func(b): return [b.title, b.sub, b.get("why", ""), b.get("cmd", {}), b.get("pick", {}).get("cmd", {})]))


static func _button(hud, b: Dictionary, key: String) -> void:
	var act := func():
		if b.has("jump"):
			hud._bunker_switch().jump_to(int(b.jump[0]), int(b.jump[1]))
		elif b.has("pick"):
			arm(hud, b.pick)
		elif b.has("go"):
			open(hud, b.go)
		elif b.has("leave"):
			hud.bunker.set_page(hud, "floor")
		else:
			_redraw(hud)
	var btn: Button = FreightPage13._btn(hud, String(b.title), key, key, String(b.tip), act, (b.get("cmd", {}) as Dictionary).duplicate(true), String(b.get("why", "")), "", String(b.sub))
	hud._card_buttons[-1]["air"] = true
	if String(b.icon) != "":
		btn.icon = ArtCatalog.icon(String(b.icon))
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 26)
	if b.has("on"):
		btn.modulate = Color(2.4, 1.9, 0.9)   # grey, for it cannot be pressed again, and lit, for it stands


static func _fill(hud, w: SimWorld, st: Dictionary) -> void:
	var c := now(hud, w, st)
	hud._card_title.text = String(c.get("title", ""))
	var keys: Array = KEYS if hud.bunker.active else KEYS_S
	var i := 0
	for b in c.get("buttons", []):
		var key := String(b.get("key", keys[i] if i < keys.size() else ""))
		_button(hud, b, key)
		if not b.has("key"):
			i += 1


## The bunker card. True when the air wing's card was built.
static func build(hud, _e: Dictionary) -> bool:
	var w: SimWorld = hud._world()
	if not plays(w, hud._pf()):
		return false
	var st := state_of(hud)
	if st.is_empty():
		return false
	_fill(hud, w, st)
	var c := now(hud, w, st)
	var here := int(_here(hud).get("id", -1))
	if bool(c.get("own", false)):
		FreightPage13._btn(hud, "Launch Tube", "K", "K", "The launch tube, its portal and the pad.", func(): open(hud, {"view": "tube", "id": int(hud.bunker.entrance().id)}), {}, "", "", "portal, pad")
		FreightPage13._btn(hud, "Air Wing", "J", "J", "Every aircraft of your side.", func(): open(hud, {"view": "wing", "id": -1}), {}, "", "", "all aircraft")
		FreightPage13._btn(hud, "Floor Controls", "L", "L", "Lift, troops, digging and defence of this floor.", func():
			hud.set_meta(META_PLAIN, here)
			hud.bunker.set_page(hud, "floor"), {}, "", "", "lift, troops, digging")
		return true
	var back: Dictionary = c.get("back", {})
	FreightPage13._btn(hud, "Back", "L", "L", "The floor's own card." if back.is_empty() else "One card back.", func():
		if back.is_empty():
			hud.bunker.set_page(hud, "floor")
		else:
			open(hud, back))
	return true


## On the general card of a floor: the way to the air wing.
static func add_floor_buttons(hud, e: Dictionary, floor: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if not plays(w, hud._pf()) or floor.is_empty():
		return
	var here := int(floor.id)
	if _air_floor(floor):
		FreightPage13._btn(hud, "Air Floor", "", "", "This floor's own orders.", func():
			hud.set_meta(META_PLAIN, -1)
			open(hud, {"view": "floor", "id": here}), {}, "", "", "its own orders")
	elif (floor.get("room", {}) as Dictionary).is_empty():
		FreightPage13._btn(hud, "Air Floors", "", "", "Fit this floor out for aircraft, drones, a hospital or weapons stores.", func(): open(hud, {"view": "fit", "id": here}), {}, "", "", "aircraft, hospital")
	FreightPage13._btn(hud, "Launch Tube", "", "", "The launch tube, its portal and the pad.", func(): open(hud, {"view": "tube", "id": int(e.id)}), {}, "", "", "portal, pad")
	FreightPage13._btn(hud, "Air Wing", "", "", "Every aircraft of your side.", func(): open(hud, {"view": "wing", "id": -1}), {}, "", "", "all aircraft")


## The card of aircraft or drones selected on the map. False when something else is among them: they then get the ordinary orders of units.
static func unit_card(hud, ids: Array) -> bool:
	var w: SimWorld = hud._world()
	if not plays(w, hud._pf()) or ids.is_empty():
		return false
	var view := "craft" if ids.all(func(i): return not Craft13.craft(w, int(i)).is_empty()) else "swarm" if ids.all(func(i): return w.entities.get(int(i), {}).has("fury13")) else ""
	return view != "" and _surface(hud, w, {"view": view, "id": int(ids[0]), "ids": ids.duplicate()})


## The card of a portal or a pad selected on the map.
static func building_card(hud, b: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if not plays(w, hud._pf()) or not LAID.has(String(b.def)) or int(b.owner) != hud._pf():
		return
	var view := String(LAID[String(b.def)])
	var id := int(AirTube13.tube_with(w, int(b.id)).get("bunker", -1))
	if view == "floor":
		id = -1
		var own: Dictionary = w.sys_state.get("air_basilisk13", {})
		for r in own.get("ramps", {}).values() + own.get("cradles", {}).values():
			if int(r.portal) == int(b.id):
				id = int(r.id)
	if id >= 0:
		_surface(hud, w, {"view": view, "id": id})


static func _surface(hud, w: SimWorld, first: Dictionary) -> bool:
	if state_of(hud).is_empty():
		hud.set_meta(META_S, {"page": 0}.merged(first, true).merged({"of": _of(hud)}, true))
	var st := state_of(hud)
	_fill(hud, w, st)
	var c := now(hud, w, st)
	var go: Array = c.get("floor", [])
	if String(st.view) == "floor":
		go = [int(_floor(w, int(st.id)).get("bunker", -1)), int(st.id)]
	if go.size() == 2:
		FreightPage13._btn(hud, "Show Floor", "K", "K", "Opens the bunker at its floor.", func(): hud._bunker_switch().jump_to(int(go[0]), int(go[1])), {}, "", "", "in the bunker")
	if String(st.view) != String(first.view) or int(st.id) != int(first.id):
		var back: Dictionary = c.get("back", first)
		FreightPage13._btn(hud, "Back", "L", "L", "One card back.", func(): open(hud, back))
	return true


## The inspector beside the card in the bunker. True when it was filled.
static func inspect(hud, w: SimWorld) -> bool:
	if not plays(w, hud._pf()):
		return false
	var st := state_of(hud)
	if st.is_empty():
		return false
	_say(hud, now(hud, w, st))
	hud.bunker.fit_info(hud)
	return true


static func _say(hud, c: Dictionary) -> void:
	var parts: PackedStringArray = String(c.get("title", "")).split("  ·  ")
	var words := func(t: String) -> String: return t if t.length() < 4 else t.capitalize()   # "B10" stays
	hud._insp_name.text = words.call(parts[0]) if parts.size() < 2 or c.has("hp") else "%s  ·  %s" % [words.call(parts[0]), words.call(parts[1])]
	hud._insp_info.text = "\n".join(c.get("lines", []))
	if String(c.get("icon", "")) != "":
		hud._insp_icon.texture = ArtCatalog.icon(String(c.icon))
	hud._insp_hp.visible = c.has("hp")
	if c.has("hp"):
		hud._insp_hp.max_value = maxf(1.0, float(c.hp[1]))
		hud._insp_hp.value = float(c.hp[0])


## The inspector on the surface, after the ordinary lines were set: an aircraft, a portal or a pad says its own.
static func surface_lines(hud, w: SimWorld, e: Dictionary) -> void:
	if not plays(w, hud._pf()) or int(e.owner) != hud._pf() or not (LAID.has(String(e.def)) or e.has("wing13") or e.has("fury13")):
		return
	var st := state_of(hud)
	if st.is_empty():
		return
	var lines: Array = now(hud, w, st).get("lines", [])
	if not lines.is_empty():
		hud._insp_info.text = ("HP %d / %d\n" % [int(e.hp), int(e.max_hp)] if not e.has("wing13") else "") + "\n".join(lines)
		hud.bunker.fit_info(hud)


# ---------------------------------------------------------------- alerts
static func _said(hud) -> Dictionary:
	if not hud.has_meta(META_SAID):
		hud.set_meta(META_SAID, {"tick": -1000, "waits": {}, "names": {}, "lost": {}})
	return hud.get_meta(META_SAID)


## Once a second: aircraft that cannot leave or cannot come home, with the reason. The same reason is said again after a minute at the earliest.
static func watch(hud, w: SimWorld) -> void:
	if not plays(w, hud._pf()) or not readable(hud):
		return
	var S := _said(hud)
	if w.tick >= int(S.tick) and w.tick < int(S.tick) + SimWorld.TICK_RATE:
		return
	S.tick = w.tick
	for a in stuck(w, hud._pf(), S.names):
		if w.tick - int(S.waits.get(a.key, -100000)) >= 60 * SimWorld.TICK_RATE:
			S.waits[a.key] = w.tick
			hud._push_alert(String(a.text), HT.YELLOW if not bool(a.bad) else HT.RED, null, "air13:" + String(a.key))
			hud._bunker_jump = {"building_id": int(a.at[0]), "floor_id": int(a.at[1]), "at": Time.get_ticks_msec()}


## [{key, text, bad, at}] of those that wait for longer than ten seconds, one line a reason; fills names {aircraft: its name}.
static func stuck(w: SimWorld, fid: int, names := {}) -> Array:
	var by := {}
	var all: Dictionary = Craft13.state(w).crafts
	for id in AirWing13._ids(all):
		var c: Dictionary = all[id]
		if int(c.owner) != fid:
			continue
		names[id] = "%s %d" % [Craft13.kind(c).name, int(c.place) + 1]
		var home: bool = String(c.state) == "out" and String(c.act) == "home" and c.has("aim") and String(c.aim.way) == ""
		var late: bool = Craft13.below(c) and bool(c.go) and w.tick - int(c.get("asked", w.tick)) > 10 * SimWorld.TICK_RATE and String(c.state) in ["stowed", "deck", "service"]
		if String(c.why) == "" or not (home or late):
			continue
		var key := ("home|" if home else "go|") + String(c.why)
		if not by.has(key):
			by[key] = {"key": key, "bad": home, "at": [int(c.bunker), int(c.floor)], "who": [], "why": String(c.why)}
		by[key].who.append(names[id])
	var out: Array = by.values()
	for a in out:
		var who: String = a.who[0] if a.who.size() == 1 else "%d aircraft" % a.who.size()
		a.text = "%s cannot %s: %s" % [who, "come home" if a.bad else "leave", a.why]
	var tubes: Dictionary = AirTube13.state(w).tubes
	for id in AirWing13._ids(tubes):
		var e: Dictionary = w.entities.get(id, {})
		var floors: Array = [] if int(e.get("owner", -1)) != fid or int(tubes[id].owner) != fid else (e.understrike_floors as Array).filter(func(x): return C5.FLOORS.has(String(x.get("room", {}).get("type", ""))))
		var why := power_words(w, e) if not floors.is_empty() else ""
		if why != "":
			out.append({"key": "power|%d|%s" % [id, why], "bad": why == DARK, "at": [id, int(floors[0].id)], "who": [], "why": why, "text": "%s: %s %s" % [bunker_name(w, id), "air floors run at half speed." if why == DARK else "the energy bank runs the air floors.", POWER_FIX]})
	return out


## An event of the air wing: true when it is one (also when nothing is said about it).
static func event(hud, w: SimWorld, ev: Dictionary) -> bool:
	if not String(ev.get("type", "")).begins_with("Air") or not ev.has("owners") or not on(w):
		return false
	var S := _said(hud)
	var a := alert(w, ev, hud._pf(), S.names, S.lost)
	if a.is_empty():
		return true
	hud._push_alert(String(a.text), {"red": HT.RED, "green": HT.GREEN}.get(String(a.color), HT.YELLOW), null, String(a.key))
	if int(a.floor_id) >= 0:
		hud._bunker_jump = {"building_id": int(ev.get("building_id", -1)), "floor_id": int(a.floor_id), "at": Time.get_ticks_msec()}
	return true


## {key, text, color, floor_id} of an event worth a line, else {}. The same key replaces its line, so many of a kind stay one line.
static func alert(w: SimWorld, ev: Dictionary, fid: int, names := {}, lost := {}) -> Dictionary:
	var mine: bool = (ev.owners as Array).has(fid)
	var type := String(ev.type)
	var b := int(ev.get("building_id", -1))
	if type == "AirPortalFound":
		if int(ev.get("by", -1)) == fid:
			return _line("found", "Enemy launch portal found.", "green")
		return _line("found:%d" % b, "The enemy has found your %s portal (%s)." % ["ramp" if bool(ev.get("ramp", false)) else "launch", bunker_name(w, b)], "red") if mine else {}
	if not mine:
		return {}
	var at := bunker_name(w, b) if w.entities.has(b) else "The bunker"
	var f := int(ev.get("floor_id", -1))
	var where := "%s, %s" % [at, depth(w, b, f)] if f >= 0 and w.entities.has(b) else at
	var who := String(names.get(int(ev.get("id", -1)), C5.craft(String(ev.craft)).name if ev.has("craft") else "An aircraft"))
	match type:
		"AirCraftLost":
			var key := "lost:%s:%d" % [ev.craft, w.tick / 100]
			lost[key] = int(lost.get(key, 0)) + 1
			var name := String(C5.craft(String(ev.craft)).name)
			return _line(key, "%s was lost: %s." % [who, CAUSES.get(String(ev.get("cause", "")), "destroyed")] if int(lost[key]) == 1 else "%d %ss were lost." % [int(lost[key]), name], "red", f)
		"AirLowFuel":
			return _line("fuel:%d" % int(ev.id), "%s is low on fuel and flies home." % who)
		"AirHospitalFull":
			return _line("hospital:%d" % int(ev.id), "%s: %s" % [who, String(ev.get("why", "")) if String(ev.get("why", "")) != "" else "no hospital can take its wounded."], "red", f)
		"AirCraftBuilt":
			return _line("built:%d" % f, "%s: a new %s is ready." % [where, C5.craft(String(ev.craft)).name], "green", f)
		"AirTubeBuilt":
			return _line("tube:%d" % b, "%s: the launch tube is finished." % at, "green")
		"AirPadBuilt":
			return _line("pad:%d" % b, "%s: the aircraft pad is finished." % at, "green")
		"AirFloorBuilt":
			return _line("floor:%d" % f, "%s: the %s is finished." % [where, U.room_def(String(ev.floor_type)).name], "green", f)
		"AirRampBuilt":
			return _line("ramp:%d" % f, "%s: its portal is finished." % where, "green", f)
		"AirTubePaused":
			return _line("tube:%d" % b, "%s: building stopped. %s" % [at, String(ev.get("reason", ev.get("pause", "")))])
		"AirBuildLost":
			return _line("tube:%d" % b, "%s: the building site was destroyed." % at, "red")
		"AirPortalLost":
			return _line("portal:%d" % b, "%s: the launch portal was destroyed." % at, "red")
		"AirPortalJammed":
			return _line("portal:%d" % b, "%s: the launch portal is jammed. Crews are freeing it." % at, "red")
		"AirRampLost", "AirRampJammed", "AirRampBroken":
			return _line("ramp:%d" % f, "%s: its portal %s." % [where, {"AirRampLost": "was destroyed", "AirRampJammed": "is jammed", "AirRampBroken": "tube is broken"}[type]], "red", f)
		"AirPadLost":
			return _line("pad:%d" % b, "%s: the aircraft pad was destroyed." % at, "red")
		"AirPadShut":
			return _line("pad:%d" % b, "%s: the pad is too damaged to land on." % at)
		"AirLiftLost":
			return _line("lift:%d" % b, "%s: the pad lift is out." % at)
		"AirSectionLost":
			return _line("tube:%d" % b, "%s: the launch tube is broken. Lower floors cannot launch." % at, "red")
		"AirWeaponsLiftDown":
			return _line("arms:%d" % b, "%s: a weapons lift is out. Rearming stops." % at)
		"AirMedLiftDown":
			return _line("med:%d" % b, "%s: a medical lift is out." % at)
		"AirScramble":
			return _line("scramble:%d" % f, "%s: %s up against %s." % [at, plural(int(ev.count), "Basilisk"), plural(int(ev.threats), "threat")], "yellow", f) if bool(ev.get("auto", false)) else {}
		"AirSiteRaided":
			return _line("raid:%d" % b, "%s: raiders are at the launch works." % at, "red")
		"AirFloorHeld":
			return _line("raid:%d" % f, "%s: the enemy holds this air floor." % where, "red", f)
		"AirFloorLooted":
			return _line("raid:%d" % f, "%s: raiders take weapons and stores." % where, "red", f)
		"AirFloorWrecked":
			return _line("raid:%d" % f, "%s: the air floor was wrecked." % where, "red", f)
		"AirHospitalLost":
			return _line("hosp:%d" % f, "%s: the hospital was lost with %s." % [at, plural(int(ev.patients), "patient")], "red", f)
	return {}


static func _line(key: String, text: String, color := "yellow", floor_id := -1) -> Dictionary:
	return {"key": "air13:" + key, "text": text, "color": color, "floor_id": floor_id}
