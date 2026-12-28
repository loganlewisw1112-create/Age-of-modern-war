extends RefCounted
## G13 slice 4 FLR-04: the screens of the full Security + command floor. The Command Post page of the bunker card (three standing orders, the reaction
## force, the guard posts, what goes on), the same orders on floor 1's own card, one button on every other floor and on the surface card, and the
## alerts. card() is pure and shaped as rail_page13's: {title, lines, buttons}; what stands there is Command13.page's.

const RailPage13 = preload("res://presentation/hud/rail_page13.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const Command13 = preload("res://sim/systems/command13.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const PAGE := "command"
const META := "command13_card"   # {view: post | force}
const KEYS := ["Q", "W", "E", "R", "T", "Y", "U", "I"]
const CARD_KEYS := ["A", "D", "K"]   # Shift chords of the three orders outside the page: Auto-Defend, Dispatch, locK
const MEMBERS := 6               # Take Off buttons: two vehicles and two squads, or four of each half and half
const NAMES := {"auto": "Auto-Defend Bunker", "send": "Send Reaction Force", "lock": "Lock Down Bunker"}
const TIPS := {"auto": "Every floor of this bunker defends itself, new floors too. The floors' own settings stay as they are.",
	"send": "When a floor is raided the reaction force goes there and comes back when it is safe. Soldiers take the stairs, vehicles the lift.",
	"lock": "Shuts the blast doors of every floor with one press, and opens them with the next. A floor you had locked yourself stays locked."}
const GUARD_WORDS := "Eight guard positions, a blast lock and the command post"   # the full floor's line; the small module has four
const STATE_WORDS := {"ready": "ready", "on its way": "on its way", "fighting": "fighting", "coming back": "coming back", "under orders": "under your orders", "hold": "on Hold"}


static func on(w, bunker: int) -> bool:
	return w != null and not Command13.page(w, bunker).is_empty()


static func _b(title: String, sub: String, tip: String, extra := {}) -> Dictionary:
	return {"title": title, "sub": sub, "tip": tip}.merged(extra)


## The three standing orders as buttons: each says whether it stands, that it is free, and (greyed) why it cannot be given.
static func order_buttons(p: Dictionary, bunker: int) -> Array:
	var out: Array = []
	for order in ["auto", "send", "lock"]:
		var stands: bool = p.orders[order].on
		var title := String(NAMES[order])
		var sub := "ON · press to end" if stands else "off · free, at once"
		if order == "lock" and stands:
			title = "Open Bunker"
			sub = "%d floor%s sealed · free" % [(p.sealed as Array).size(), "" if (p.sealed as Array).size() == 1 else "s"]
		if stands and p.shut != "" and order != "lock":
			sub = "ON · resting"
		out.append(_b(title, sub, String(TIPS[order]) + ("\nIt rests: " + String(p.shut) if stands and p.shut != "" else ""),
			{"cmd": {"type": "command13_set", "bunker_id": bunker, "order": order, "on": not stands}}))
	return out


static func force_words(p: Dictionary) -> String:
	return "%d of %d vehicles, %d of %d squads" % [int(p.vehicles), int(p.vehicle_max), int(p.squads), int(p.squad_max)]


static func _floor_name(e: Dictionary, floor_id: int) -> String:
	return "B%d" % (Floor11.floor_index(e, floor_id) + 1)


## What goes on, in the order the player needs it.
static func lines(w: SimWorld, bunker: int, p: Dictionary) -> Array:
	var e: Dictionary = w.entities[bunker]
	var out: Array = []
	if p.shut != "":
		out.append(String(p.shut) + (" The standing orders rest." if p.orders.values().any(func(o): return o.on) else ""))
	if int(p.breach) >= 0 and int(p.breach) < 100:
		out.append("Raiders at the blast lock of B1: %d%% through" % int(p.breach))
	elif int(p.breach) >= 100:
		out.append("The blast lock of B1 is breached")
	if int(p.target) >= 0:
		out.append("The reaction force answers the raid on %s" % p.target_name)
	for text in p.blocked:
		out.append(String(text))
	out.append("Reaction force: %s" % force_words(p))
	out.append("Guards %d of %d: %s" % [int(p.guards), int(p.guard_max), ", ".join((p.posts as Array).map(func(q): return "%s %d" % [q.name, int(q.guards)]))])
	var raided: Array = (e.understrike_floors as Array).filter(func(f): return f.has("raid") or f.has("occupied_by")).map(func(f): return _floor_name(e, int(f.id)))
	if int(p.target) < 0 and not raided.is_empty():
		out.append("Raiders on %s" % ", ".join(raided))
	return out


## The force's members as the player picked them: each vehicle, and the soldiers squad by squad (loose ones together).
static func groups(w: SimWorld, bunker: int, p: Dictionary) -> Array:
	var e: Dictionary = w.entities[bunker]
	var out: Array = []
	var squads := {}
	for m in p.force:
		var where := _floor_name(e, int(m.floor))
		if m.vehicle:
			out.append({"name": String(m.name), "ids": [int(m.id)], "words": "%s · %s" % [where, STATE_WORDS.get(m.state, m.state)]})
			continue
		var key := int(Floor11.find_unit(e, int(m.id)).get("squad", -1))
		if not squads.has(key):
			squads[key] = {"name": String(m.name), "ids": [], "words": "%s · %s" % [where, STATE_WORDS.get(m.state, m.state)]}
			out.append(squads[key])
		squads[key].ids.append(int(m.id))
	for g in out:
		if g.ids.size() > 1:
			g.name = "%s x%d" % [g.name, g.ids.size()]
	return out


## The card. picked: ids of the units selected on the bunker screen.
static func card(w: SimWorld, bunker: int, view := "post", picked: Array = []) -> Dictionary:
	var p := Command13.page(w, bunker)
	var place: String = RailPage13.Rail13.name_of(w, bunker)
	if p.is_empty():
		return {"title": "COMMAND POST  ·  %s" % place, "lines": [Command13.NO_POST], "buttons": []}
	var c := _force_card(w, bunker, p, place) if view == "force" else _post_card(w, bunker, p, place, picked)
	for i in c.buttons.size():
		c.buttons[i]["key"] = KEYS[i] if i < KEYS.size() else ""
	return c


static func _post_card(w: SimWorld, bunker: int, p: Dictionary, place: String, picked: Array) -> Dictionary:
	var e: Dictionary = w.entities[bunker]
	var out := order_buttons(p, bunker)
	var known: Array = (p.force as Array).map(func(m): return int(m.id))
	var fresh: Array = picked.map(func(i): return int(i)).filter(func(i): return not known.has(i))
	var add := _b("Add Selected", "free · they go to B1", "The units you selected wait on floor 1 and answer raids. They take no other orders until you take them off. Two vehicles and two squads at most.")
	if fresh.is_empty():
		add["why"] = "Select units on a floor of this bunker first." if picked.is_empty() else "These units are already in the reaction force."
	else:
		add["cmd"] = {"type": "command13_force", "bunker_id": bunker, "bunker_unit_ids": fresh, "on": true}
	out.append(add)
	var see := _b("Reaction Force", "%d/%d vehicles, %d/%d squads" % [int(p.vehicles), int(p.vehicle_max), int(p.squads), int(p.squad_max)], "Who is in it, where each one is, and how to take one off.")
	if known.is_empty():
		see["why"] = "Nobody is in it yet: select units and press Add Selected."
	else:
		see["go"] = {"view": "force"}
	out.append(see)
	for f in e.understrike_floors:
		if (f.has("raid") or f.has("occupied_by")) and (int(p.target) < 0 or int(p.target) == int(f.id)):
			out.append(_b("Show %s" % _floor_name(e, int(f.id)), "raiders there", "Go to the raided floor.", {"floor": int(f.id)}))
			break
	return {"title": "COMMAND POST  ·  %s" % place, "lines": lines(w, bunker, p), "buttons": out}


static func _force_card(w: SimWorld, bunker: int, p: Dictionary, place: String) -> Dictionary:
	var out: Array = []
	var all := groups(w, bunker, p)
	for g in all.slice(0, MEMBERS):
		out.append(_b("Take Off", "%s\n%s" % [g.name, g.words], "It leaves the reaction force and takes your orders again. Free, at once.",
			{"cmd": {"type": "command13_force", "bunker_id": bunker, "bunker_unit_ids": g.ids, "on": false}}))
	if all.size() > 1:
		out.append(_b("Stand Down All", "free · at once", "Everybody leaves the reaction force.",
			{"cmd": {"type": "command13_force", "bunker_id": bunker, "bunker_unit_ids": (p.force as Array).map(func(m): return int(m.id)), "on": false}, "then": {"view": "post"}}))
	return {"title": "REACTION FORCE  ·  %s" % place, "lines": lines(w, bunker, p) if not all.is_empty() else ["Nobody is in the reaction force."], "buttons": out, "back": {"view": "post"}}


# ---------------------------------------------------------------- on screen
static func view_of(hud) -> String:
	return String(hud.get_meta(META, {}).get("view", "post"))


static func open(hud, view := "post") -> void:
	hud.set_meta(META, {"view": view})
	hud.bunker.set_page(hud, PAGE)


static func sig(hud, w: SimWorld, bunker: int, picked: Array) -> String:
	if w == null or hud == null:
		return ""
	return RailPage13.card_sig(card(w, bunker, view_of(hud), picked))


static func build(hud, e: Dictionary) -> void:
	var c := card(hud._world(), int(e.id), view_of(hud), hud.bunker.selected_ids())
	hud._card_title.text = String(c.title)
	_put(hud, c.buttons, int(e.id), true)
	var back: Dictionary = c.get("back", {})
	FreightPage13._btn(hud, "Back", "L", "L", "The Command Post." if not back.is_empty() else "The floor's own card.", func():
		if back.is_empty():
			hud.bunker.set_page(hud, "floor")
		else:
			hud.set_meta(META, back)
			FreightPage13._refresh(hud))


## `keys`: the page's own letters; else the Shift chords of the floor's and the entrance's card.
static func _put(hud, list: Array, bunker: int, keys: bool) -> void:
	for i in list.size():
		var b: Dictionary = list[i]
		var key := String(b.get("key", "")) if keys else "SHIFT+" + String(CARD_KEYS[i])
		var next: Dictionary = b.get("then", b.get("go", {}))
		FreightPage13._btn(hud, String(b.title), key if keys else "", key, String(b.tip) + ("" if keys else " Key: Shift+%s." % CARD_KEYS[i]), func():   # no letters in the corner of a small card: they would lie on the name
			if b.has("floor"):
				show_floor(hud, bunker, int(b.floor))
				return
			if not next.is_empty():
				hud.set_meta(META, next)
			FreightPage13._refresh(hud), b.get("cmd", {}), String(b.get("why", "")), "", String(b.sub))


static func show_floor(hud, bunker: int, floor_id: int) -> void:
	var sw = hud._bunker_switch()
	if sw != null:
		sw.jump_to(bunker, floor_id)
	hud.bunker.set_page(hud, "floor")


static func inspect(hud, w: SimWorld) -> bool:
	if not hud.bunker.active or String(hud.bunker.page) != PAGE:
		return false
	var c := card(w, int(hud.bunker.entrance().get("id", -1)), view_of(hud), hud.bunker.selected_ids())
	var parts: PackedStringArray = String(c.title).split("  ·  ")
	hud._insp_name.text = String(parts[0]).capitalize() + ("  (%s)" % parts[1] if parts.size() > 1 else "")
	hud._insp_info.text = "\n".join(c.lines)
	hud._insp_hp.visible = false
	return true


# ---------------------------------------------------------------- buttons on other cards
## Floor 1 with the post: the standing orders themselves and the page. Another floor, and the surface card: the page.
static func add_floor_buttons(hud, e: Dictionary, floor: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if w == null or not on(w, int(e.id)):
		return
	var p := Command13.page(w, int(e.id))
	if int(floor.get("id", -1)) == int(p.floor_id):
		_put(hud, order_buttons(p, int(e.id)), int(e.id), false)
	FreightPage13._btn(hud, "Command", "Sh+P", "SHIFT+P", "Standing orders, reaction force and guard posts of this bunker.", func(): open(hud), {}, "", "", state_words(p))


static func add_surface_button(hud, bunker: int) -> void:
	var w: SimWorld = hud._world()
	if w == null or not on(w, bunker):
		return
	var p := Command13.page(w, bunker)
	_put(hud, order_buttons(p, bunker), bunker, false)


## One word on the buttons: what matters most now.
static func state_words(p: Dictionary) -> String:
	if p.shut != "":
		return "resting"
	if int(p.breach) >= 0 and int(p.breach) < 100:
		return "raiders at the lock"
	if int(p.target) >= 0:
		return "force on %s" % p.target_name
	var n: int = p.orders.values().filter(func(o): return o.on).size()
	return "%d of 3 orders on" % n


## What changes the buttons above (bunker_hud.sig, and the surface card's signature).
static func floor_sig(w: SimWorld, bunker: int) -> String:
	if w == null or not w.sys_state.has(Command13.KEY):
		return ""
	var p := Command13.page(w, bunker)
	return "" if p.is_empty() else "|cp%s%s%d" % [str(p.orders.values().map(func(o): return o.on)), state_words(p), (p.sealed as Array).size()]


## Said before the player pays (freight_page13's Upgrade button).
static func upgrade_words(type: String) -> String:
	return "\nEight guards, a blast lock, a reaction force and three standing orders for the whole bunker." if type == Command13.ROOM else ""


# ---------------------------------------------------------------- alerts
## One line per bunker for what the force does: going, held up and coming back replace each other. In NetworkPage13.alert's shape.
static func alert(w: SimWorld, ev: Dictionary, fid: int) -> Dictionary:
	if not (ev.get("owners", []) as Array).has(fid):
		return {}
	var bunker := int(ev.get("building_id", -1))
	var e: Dictionary = w.entities.get(bunker, {})
	var at: String = RailPage13.Rail13.name_of(w, bunker)
	var floor_id := int(ev.get("floor_id", -1))
	var text := ""
	var color := "yellow"
	var key := "cmd"
	match String(ev.type):
		"Command13Sent":
			text = "%s: the reaction force goes to %s." % [at, _floor_name(e, floor_id) if not e.is_empty() else "the raid"]
		"Command13Recalled":
			text = "%s: the raid is over, the reaction force comes back." % at
			color = "green"
		"Command13Blocked":
			text = "%s: the reaction force is held up. %s" % [at, " ".join(ev.reasons)]
		"Command13Lost":
			text = "%s: the command post is lost. Its orders have ended: %s." % [at, ", ".join((ev.orders as Array).map(func(o): return String(NAMES[o]).to_lower()))]
			color = "red"
			key = "cmdlost"
		"Command13LockBreached":
			text = "%s: raiders broke through the blast lock of B1." % at
			color = "red"
			key = "cmdlock"
		"Command13VehicleLost":
			text = "%s: the reaction force lost %s." % [at, String(Content.unit(String(ev.def)).get("name", ev.def))]
			color = "red"
			key = "cmdveh"
	return {} if text == "" else {"key": "%s:%d" % [key, bunker], "text": text, "color": color, "building_id": bunker, "floor_id": floor_id}
