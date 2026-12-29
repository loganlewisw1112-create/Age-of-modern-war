extends RefCounted
## G13 slice 2 (WP11a): the Stock page of the bunker card (key D), the carrier buttons and the full-floor upgrade buttons of the
## floor card (s2-contracts D14). `rows` and the text helpers are pure; `build` and `add_floor_buttons` turn them into card buttons.
## Every button with a command keeps it in its card record (kind ui6a): the card previews it each refresh, so a refused order greys
## the button and the tooltip carries the validator's own words. A button that only changes the view carries `why` for its own reason.
## Keys: the plan's strings. A shifted key is registered as "SHIFT+X" (hotkeys.event_key); "," and "." are COMMA and PERIOD.

const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const Switcher13 = preload("res://presentation/hud/bunker_switcher13.gd")

const ROW_KEYS := ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "A", "S"]   # salvage ore fuel ammo rare metals timber food water medicine quartz exotics
const STEP := 100                 # one Keep press (D14)
const LOAD_SHOWN := 3             # Load buttons before More (D14)
const NAMES := {"salvage": "Salvage", "ore": "Ore", "fuel": "Fuel", "ammo": "Ammo", "rare_metals": "Rare metals", "timber": "Timber", "food": "Food",
	"quartz": "Quartz", "exotics": "Unclassified material"}
const USE_WORDS := {   # G13 slice 6: what the two goods from the rock are for
	"quartz": "Refined quartz. It pays for a few lab projects that help you underground.",
	"exotics": "Opened casks from rare finds. They pay for one lab project that speeds up your labs.",
}
const META_KEY := "stock13_key"       # the picked good
const META_TO := "stock13_to"         # the Ship To bunker (entrance id)
const META_SRC := "stock13_src"       # {"<bunker>:<key>": source} chosen before the order exists
const META_LOAD := "freight13_load_page"
const NO_FOOD_WHY := "There is no Food row: it shows only while your side has food (build a farm)."
const Q2_LINE := "A full Storage no longer parks vehicles: the ones parked here move to other floors first."


static func key_name(key: String) -> String:
	return String(NAMES.get(key, key.capitalize()))


static func key_words(key: String) -> String:
	return "unclassified material" if key == "exotics" else key.replace("_", " ")   # G13 slice 6


## "Surface" or the bunker's name for an order source ("surface" or an entrance id).
static func source_name(w: SimWorld, source) -> String:
	if typeof(source) == TYPE_STRING:
		return "Surface"
	return Network13.bunker_name(w, int(source))


## The bunker's own order for `key`, or {}.
static func order_of(w: SimWorld, e: Dictionary, key: String) -> Dictionary:
	return Freight13.order_at(w, int(e.id), key)


static func _pending(hud, e: Dictionary, key: String):
	var map: Dictionary = hud.get_meta(META_SRC, {})
	return map.get("%d:%s" % [int(e.id), key], Freight13.SURFACE)


## The source the next Keep order uses: the order's own, else the one picked with Source, else the surface.
static func source_of(hud, w: SimWorld, e: Dictionary, key: String):
	var order := order_of(w, e, key)
	return order.source if not order.is_empty() else _pending(hud, e, key)


## Sources Source can cycle to: the surface, then own bunkers a link ever joined to this one, by id.
static func source_choices(w: SimWorld, e: Dictionary) -> Array:
	var out: Array = [Freight13.SURFACE]
	for b in Network13.bunker_list(w, int(e.owner)):
		if int(b.id) != int(e.id) and Freight13.ever_joined(w, int(b.id), int(e.id)):
			out.append(int(b.id))
	return out


## Bunkers a load can go to: every other own bunker, by id.
static func ship_targets(w: SimWorld, e: Dictionary) -> Array:
	var out: Array = []
	for b in Network13.bunker_list(w, int(e.owner)):
		if int(b.id) != int(e.id):
			out.append(int(b.id))
	return out


static func _next_of(list: Array, current):
	var i := list.find(current)
	return list[(i + 1) % list.size()] if not list.is_empty() else current


## "Fuel 180 / 400 · keep 200 · from Bunker 1": the good, what is here, and its order when there is one.
static func row_text(w: SimWorld, e: Dictionary, key: String) -> String:
	var text := "%s %d / %d" % [key_name(key), Stock13.stock_of(w, e, key), Stock13.capacity(w, e, key)]
	var order := order_of(w, e, key)
	if not order.is_empty():
		text += " · keep %d · from %s" % [int(order.amount), source_name(w, order.source)]
	return text


## The Stock row's button text (B-126), one line: "Fuel 180/400". The keep level and the source are in the tooltip.
static func row_title(w: SimWorld, e: Dictionary, key: String) -> String:
	return "%s %d/%d" % [short_name(key), Stock13.stock_of(w, e, key), Stock13.capacity(w, e, key)]


## A good's name at button width ("Rare metals" is "Rare" there).
static func short_name(key: String) -> String:
	return "Rare" if key == "rare_metals" else "Unclassified" if key == "exotics" else key_name(key)


## A place at button width: "Surface", or "B2" for "Bunker 2".
static func place_short(name: String) -> String:
	return name if name == "Surface" else "B" + Switcher13.label_of(name)


## B-281: a shipment's state in plain words, the one table of the Stock page and the Network page (NetworkPage13 reads it): "assigned"
## already has its carrier and trip (B-274), so no state says it waits for one. B-287 (orch ruling): every phrase is full and plain, it says who or
## what is held, loading or moving (the Stock page shows it alone: "Goods on the way: carrier held in the link."); SHIP_SHORT keeps the row form.
const SHIP_WORDS := {"assigned": "carrier on its way", "to_source": "carrier on its way", "loading": "carrier loading", "moving": "carrier moving",
	"held": "carrier held in the link", "unloading": "carrier unloading", "returning": "delivered", "hold": "carrier on Hold"}
const SHIP_SHORT := {"assigned": "carrier coming", "to_source": "carrier coming", "loading": "loading", "moving": "moving",
	"held": "held", "unloading": "unloading", "returning": "delivered", "hold": "on Hold"}
const SHIP_LIVE := ["assigned", "to_source", "loading", "moving", "held"]   # the states of a shipment still on its way to this bunker
const LOAD_HINT := "A carrier loads goods on the portal floor."   # B-282: the last line of every Stock row's tooltip


## B-339: the state the player is told: "hold" while the shipment's carrier stands on Hold (the job then waits for the player), else the shipment's own.
static func ship_state(w: SimWorld, ship: Dictionary) -> String:
	var state := String(ship.get("state", ""))
	var trip: Dictionary = w.sys_state[Network13.KEY].trips.get(int(ship.get("trip", -1)), {})
	if not SHIP_LIVE.has(state) or trip.is_empty():
		return state
	var carrier: Dictionary = trip.get("unit", {})   # in the link; else it stands in the bunker of the trip's portal
	if carrier.is_empty():
		var portal: Dictionary = w.sys_state[Network13.KEY].portals.get(int(trip.portal), {})
		carrier = Trips13.Floor11.find_unit(w.entities.get(int(portal.get("bunker", -1)), {}), int(trip.unit_id))
	if carrier.is_empty():   # a trip just given has no portal yet: the carrier stands in its own bunker
		carrier = Trips13.Floor11.find_unit(w.entities.get(int(trip.get("home", ship.get("from", -1))), {}), int(trip.unit_id))
	return "hold" if String((carrier.get("uorder", {}) as Dictionary).get("type", "")) == "hold" else state


## B-338: why goods that come into this bunker now go to the surface stock instead of its Storage, "" while there is room.
static func no_room_why(w: SimWorld, e: Dictionary, key: String) -> String:
	var cap := Stock13.capacity(w, e, key)
	if Stock13.stock_of(w, e, key) < cap:
		return ""
	if (e.get("understrike_floors", []) as Array).any(func(f):
			var room: Dictionary = f.get("room", {})
			return String(room.get("type", "")) == "storage" and String(room.get("up13", {}).get("phase", "")) == "fit"):
		return "its Storage is being fitted out"
	if cap > 0:
		return "its Storage is full"
	if (e.get("understrike_floors", []) as Array).any(func(f): return String(f.get("room", {}).get("type", "")) == "storage" and Stock13.floor_off(f.room)):   # B-344
		return "its Storage is switched off"
	return "it has no working Storage"


## B-338: the Stock page's sentence about goods that find no room here: "Goods coming in now go to the surface stock: its Storage is being fitted out."
static func room_line(w: SimWorld, e: Dictionary, key: String) -> String:
	var why := no_room_why(w, e, key)
	return "" if why == "" else "Goods coming in now go to the surface stock: %s." % why


## Where the rest of a good is: "On the surface: 1075."
static func surface_line(w: SimWorld, e: Dictionary, key: String) -> String:
	return "On the surface: %d." % maxi(0, Stock13.surface_pool(w, int(e.owner), key))


## The shipment now serving the order, or {}.
static func _shipment_of(w: SimWorld, order: Dictionary) -> Dictionary:
	var ships: Dictionary = w.sys_state.get(Network13.KEY, {}).get("shipments", {})
	var ids: Array = ships.keys()
	ids.sort()
	for sid in ids:
		var ship: Dictionary = ships[sid]
		if int(ship.get("order", -1)) == int(order.id) and SHIP_LIVE.has(String(ship.get("state", ""))) and not bool(ship.get("delivered", false)):
			return ship
	return {}


## The one plain line about the picked good's order: what happens next (B-143).
static func plan_line(w: SimWorld, e: Dictionary, key: String) -> String:
	var order := order_of(w, e, key)
	if order.is_empty():
		return "No keep level: press . to set one."
	if String(order.get("plan", "")) != "":
		return String(order.plan)
	if Stock13.stock_of(w, e, key) >= int(order.amount):
		return "Keep level met."
	var ship := _shipment_of(w, order)
	if not ship.is_empty():
		if ship_state(w, ship) == "hold":
			return "The carrier is on Hold: take it off Hold."
		return "Goods on the way: %s." % String(SHIP_WORDS[String(ship.state)])
	if Stock13.stock_of(w, e, key) + Freight13.inbound(w, int(e.id), key) >= int(order.amount):
		return "Goods are on the way."
	if typeof(order.source) == TYPE_STRING:
		return "Next: goods come down from the surface."
	return "Next: waiting for a carrier."


## The tooltip's lines on a good: its plan, where the rest is and, while there is no room here, where goods coming in go.
static func stock_words(w: SimWorld, e: Dictionary, key: String) -> String:
	var room := room_line(w, e, key)
	return "%s\n%s%s" % [plan_line(w, e, key), surface_line(w, e, key), "\n" + room if room != "" else ""]


## The Stock page's heading on the picked good: what is here, then the no-room sentence while the Storage is being fitted out or is off, or is full with a
## load on its way (B-344), else the plan.
static func head_line(w: SimWorld, e: Dictionary, key: String) -> String:
	var why := no_room_why(w, e, key)
	var shut := why.contains("fitted out") or why.contains("switched off") or (why != "" and load_near(w, e, key))
	return "%s  ·  %s" % [row_text(w, e, key), room_line(w, e, key) if shut else plan_line(w, e, key)]


## A load of `key` is on its way to this bunker, or an own carrier stands in it with one aboard (a turned-back trip).
static func load_near(w: SimWorld, e: Dictionary, key: String) -> bool:
	if Freight13.inbound(w, int(e.id), key) > 0:
		return true
	return (e.get("understrike_floors", []) as Array).any(func(f):
		return (f.get("vehicles", []) as Array).any(func(u): return Trips13.is_carrier(u) and bool(Network13.trip_of(w, int(u.id)).get("returned", false)) and int(Trips13.goods_of(u).get(key, 0)) > 0))


## Rows for the Stock page: [{key, text, tip}].
static func rows(w: SimWorld, e: Dictionary) -> Array:
	var out: Array = []
	if w == null or not Network13.plays(w, int(e.get("owner", -1))):
		return out
	for key in Stock13.keys_of(w, int(e.owner)):
		out.append({"key": String(key), "text": row_text(w, e, String(key)), "tip": "Pick this good.\n%s\n%s" % [stock_words(w, e, String(key)), LOAD_HINT]})
	return out


static func _picked(hud, w: SimWorld, fid: int) -> String:
	var key := String(hud.get_meta(META_KEY, ""))
	return key if Stock13.keys_of(w, fid).has(key) else ""


static func _ship_to(hud, w: SimWorld, e: Dictionary) -> int:
	var list := ship_targets(w, e)
	var to := int(hud.get_meta(META_TO, -1))
	return to if list.has(to) else (int(list[0]) if not list.is_empty() else -1)


## Card signature part of the Stock page: changes when a row, the pick or a choice changes.
static func stock_sig(hud, w: SimWorld, e: Dictionary) -> String:
	if w == null or not Network13.plays(w, int(e.get("owner", -1))):
		return ""
	var parts: Array = [_picked(hud, w, int(e.owner)), str(_ship_to(hud, w, e)), str(hud.get_meta(META_SRC, {}))]
	for r in rows(w, e):
		parts.append(head_line(w, e, String(r.key)) + stock_words(w, e, String(r.key)))
	return "|".join(parts)


# ------------------------------------------------------------------ buttons
## A card button: the name on one line (and `sub`, lines of its own: B-126 every line fits the button, the long words are in the tooltip), a key (`badge` is shown, `hk` is registered), a tooltip and an optional order.
## `action` runs on press; with a `cmd` the press previews it first and says the validator's reason when refused.
static func _btn(hud, title: String, badge: String, hk: String, tip: String, action: Callable, cmd: Dictionary = {}, why := "", note := "", sub := "") -> Button:
	var btn: Button = hud._card_button(title, sub, badge, "")
	var rec := {"btn": btn, "kind": "ui6a", "tip": tip, "hk": badge, "s2": true}   # s2: a slice 2 button, one text line (B-126)
	if why != "":
		rec["why"] = why
	if note != "":
		rec["note"] = note
	if not cmd.is_empty():
		cmd["issuer"] = hud._pf()
		rec["cmd"] = cmd
	btn.pressed.connect(func():
		var w: SimWorld = hud._world()
		if w == null:
			return
		if why != "":
			hud._hint.text = why
			hud._hint.show()
			return
		if cmd.is_empty():
			action.call()
			return
		var reason := w.preview_command(cmd)
		if reason != "":
			hud._hint.text = reason
			hud._hint.show()
			return
		hud._issue(cmd)
		action.call()
	)
	hud._register_hotkey(hk, btn)
	hud._card_buttons.append(rec)
	return btn


static func _refresh(hud) -> void:
	hud._card_sig = "?"
	hud._refresh()


## The Stock page of the bunker card (hud.gd _build_bunker_card, page "stock").
static func build(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if w == null or not Network13.plays(w, hud._pf()):
		return
	var bid := int(e.id)
	var picked := _picked(hud, w, hud._pf())
	var keys: Array = Stock13.keys_of(w, hud._pf())
	var line := ("pick a good (Q to %s)" % ROW_KEYS[maxi(0, keys.size() - 1)] if keys.size() <= 9 else "pick a good") if picked == "" else head_line(w, e, picked)
	hud._card_title.text = "STOCK  ·  %s  ·  %s" % [Network13.bunker_name(w, bid), line]
	for i in keys.size():
		var key := String(keys[i])
		var pick := func():
			hud.set_meta(META_KEY, key)
			_refresh(hud)
		var btn := _btn(hud, row_title(w, e, key), ROW_KEYS[i], ROW_KEYS[i], "Pick this good.\n%s%s\n%s\n%s" % [USE_WORDS[key] + "\n" if USE_WORDS.has(key) else "", row_text(w, e, key), stock_words(w, e, key), LOAD_HINT], pick)
		btn.toggle_mode = true
		btn.button_pressed = key == picked
		btn.add_theme_font_size_override("font_size", 12)
	if picked != "":
		_picked_buttons(hud, w, e, picked)
	_btn(hud, "Network", "J", "J", "Bunkers, links and trips.", func():   # B-227: J works from the Stock page too
		hud.set_meta("net13_page", 0)
		hud.bunker.set_page(hud, "network"))
	_btn(hud, "Back", "D", "D", "Floor controls.", func(): hud.bunker.set_page(hud, "floor"))


static func _keep_cmd(w: SimWorld, hud, e: Dictionary, key: String, amount: int, source) -> Dictionary:
	var cmd := {"type": "network13_keep", "building_id": int(e.id), "key": key, "amount": amount, "source": source}
	if amount == 0:
		cmd.source = null   # Keep 0 removes the order
	return cmd


## The buttons that need a picked good: Keep + / -, Source, Ship To, Ship 1 Load.
static func _picked_buttons(hud, w: SimWorld, e: Dictionary, key: String) -> void:
	var order := order_of(w, e, key)
	var keep := int(order.get("amount", 0))
	var src = source_of(hud, w, e, key)
	var words := key_words(key)
	var step := 10 if key == "medicine" else STEP   # G13 civil13: a medicine store holds under 100
	var up := keep + step
	var again := func(): hud._card_sig = "?"
	_btn(hud, "Keep +%d" % step, ".", "PERIOD", "Keep %d %s here." % [up, words], again, _keep_cmd(w, hud, e, key, up, src))
	var down := maxi(0, keep - step)
	_btn(hud, "Keep -%d" % step, ",", "COMMA", "Keep %d %s here." % [down, words], again, _keep_cmd(w, hud, e, key, down, src),
		"" if keep > 0 else "There is no keep level to lower.")
	var choices := source_choices(w, e)
	var next = _next_of(choices, src)
	var src_why := "" if choices.size() > 1 else "No other bunker is linked to this one: goods come from the surface."
	var src_cmd := _keep_cmd(w, hud, e, key, keep, next) if keep > 0 and choices.size() > 1 else {}
	var pick_source := func():
		if keep > 0:
			return   # the order was changed by the command
		var map: Dictionary = hud.get_meta(META_SRC, {}).duplicate()
		map["%d:%s" % [int(e.id), key]] = next
		hud.set_meta(META_SRC, map)
		_refresh(hud)
	_btn(hud, "From " + source_name(w, src), "F", "F", "Where the goods come from: %s. Press to change it." % source_name(w, src), pick_source, src_cmd, src_why)
	var targets := ship_targets(w, e)
	var to := _ship_to(hud, w, e)
	var to_why := "" if not targets.is_empty() else "You have no other bunker."
	var pick_to := func():
		hud.set_meta(META_TO, _next_of(targets, to))
		_refresh(hud)
	var to_name := Network13.bunker_name(w, to) if to >= 0 else "none"
	_btn(hud, "To " + to_name if to >= 0 else "To: none", "G", "G", "Where the next load goes: %s. Press to change it." % to_name, pick_to, {}, to_why)
	if Stock13.stock_of(w, e, key) > 0:
		var carrier := Freight13.carrier_data()
		var pallets := int(carrier.get("pallets", Freight13.PALLETS_MAX))
		var cmd := {"type": "network13_ship", "building_id": int(e.id), "to_bunker": to, "key": key, "pallets": pallets}
		_btn(hud, "Ship 1 Load", "Z", "Z", "A carrier takes up to %d pallets (%d each) to %s. Always a whole load: a smaller amount cannot be chosen." % [pallets, Freight13.pallet_size(),
			Network13.bunker_name(w, to) if to >= 0 else "the bunker you pick"], func(): pass, cmd)


# ------------------------------------------------------------------ the floor card
## The buttons of the floor card: Stock, a selected carrier's, and the viewed floor's upgrade orders.
static func add_floor_buttons(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	var floors: Array = e.get("understrike_floors", [])
	if w == null or not Network13.plays(w, hud._pf()) or floors.is_empty():
		return
	_btn(hud, "Stock", "D", "D", "Goods in this bunker, and what to keep here.", func():
		hud.bunker.set_page(hud, "stock"))
	var floor: Dictionary = floors[hud._us_index(floors)]
	var picked: int = hud.bunker.selected_vehicle() if hud.bunker.active else -1
	var unit := Floor11.find_unit(e, picked) if picked >= 0 else {}
	if Trips13.is_carrier(unit):
		_carrier_buttons(hud, w, e, floor, unit)
	_upgrade_buttons(hud, w, e, floor)


## The vehicles on the carrier's floor that fit it, by id.
static func loadable(e: Dictionary, floor: Dictionary, carrier: Dictionary) -> Array:
	var out: Array = []
	for u in floor.get("vehicles", []):
		if int(u.id) != int(carrier.id) and Floor11.is_vehicle(e, u) and SimWorld.Design13.fits_carrier(u):   # G13 slice 7: with its packages
			out.append(u)
	out.sort_custom(func(a, b): return int(a.id) < int(b.id))
	return out


## The vehicle's name at button width (B-126): without its bracket, a few long ones shortened. The tooltip has the full name.
const LOAD_SHORT := {"Tracked Cargo Carrier": "Cargo Carrier", "Mine-Clearing Vehicle": "Mine Clearer", "Armored Recon Car": "Recon Car",
	"Command Vehicle": "Command", "Breacher Dozer": "Dozer", "Drone Ambulance": "Ambulance", "Guided Artillery": "Guided Arty", "Cold-War Tank": "Cold-War", "Logistics Truck": "Truck"}


static func load_text(def: String) -> String:
	return "Load " + load_name(def)


static func load_name(def: String) -> String:
	var name := _unit_name(def)
	var i := name.find(" (")
	if i > 0:
		name = name.left(i)
	return String(LOAD_SHORT.get(name, name))


static func _unit_name(def: String) -> String:
	return String(Content.unit(def).get("name", def))


static func _carrier_buttons(hud, w: SimWorld, e: Dictionary, floor: Dictionary, carrier: Dictionary) -> void:
	var bid := int(e.id)
	var cid := int(carrier.id)
	var passenger := Trips13.passenger_of(carrier)
	if not passenger.is_empty():
		_btn(hud, "Unload", "Sh+L", "SHIFT+L", "Drive it off into a free bay.", func(): pass,
			{"type": "network13_unload_vehicle", "building_id": bid, "carrier_id": cid})
	elif Trips13.goods_of(carrier).is_empty():
		var list := loadable(e, floor, carrier)
		var pages := maxi(1, ceili(float(list.size()) / LOAD_SHOWN))
		var page := clampi(int(hud.get_meta(META_LOAD, 0)), 0, pages - 1)
		var first := true
		for u in list.slice(page * LOAD_SHOWN, (page + 1) * LOAD_SHOWN):
			var name := _unit_name(String(u.def))
			_btn(hud, load_text(String(u.def)), "Sh+L" if first else "", "SHIFT+L" if first else "", "Drive %s onto the carrier." % name, func(): pass,
				{"type": "network13_load_vehicle", "building_id": bid, "carrier_id": cid, "vehicle_id": int(u.id)})
			first = false
		if pages > 1:
			_btn(hud, "More", "Sh+M", "SHIFT+M", "Show the next vehicles.", func():
				hud.set_meta(META_LOAD, (page + 1) % pages)
				_refresh(hud))
	if Trips13.home_of(w, carrier, bid) != bid:
		_btn(hud, "Home: here", "Sh+E", "SHIFT+E", "Come back here after each job.", func(): pass,
			{"type": "network13_set_home", "building_id": bid, "carrier_id": cid})


## "Storage: 1000 credits, 240 ore, 250 timber, about 80 s. The module works until the fit-out." (numbers from FloorTypes13).
static func upgrade_tip(type: String) -> String:
	var t: Dictionary = FloorTypes13.TYPES[type]
	var cost: Dictionary = t.cost
	var tip := "%s: %d credits, %d ore, %d timber, about %d s. The module works until the fit-out." % [t.name, int(cost.get("credits", 0)),
		int(cost.get("ore", 0)), int(cost.get("timber", 0)), ceili(int(t.ticks) * SimWorld.DT)]
	return tip + "\n" + Q2_LINE if type == "storage" else tip + load("res://presentation/hud/command_page13.gd").upgrade_words(type)


## B-326 (orch round26): said before the player pays: a vehicle on Hold on this floor keeps the upgrade waiting.
static func hold_tip(floor: Dictionary) -> String:
	var note := FullFloor13.hold_note(floor.get("vehicles", []))
	return "" if note == "" else "\nThe upgrade will wait: " + note


static func _upgrade_buttons(hud, w: SimWorld, e: Dictionary, floor: Dictionary) -> void:
	var room: Dictionary = floor.get("room", {})
	var bid := int(e.id)
	var fid := int(floor.id)
	var base := {"building_id": bid, "floor_id": fid}
	var type := String(room.get("type", ""))
	var finished := not room.is_empty() and int(room.get("remaining_ticks", 0)) == 0
	if FullFloor13.upgradable(w, type) and finished and not room.has("full13") and not room.has("up13"):
		_btn(hud, "Upgrade", "Sh+F", "SHIFT+F", "Upgrade to a full floor. " + upgrade_tip(type) + hold_tip(floor), func(): pass,
			base.merged({"type": "network13_upgrade_floor"}), "", hold_tip(floor).strip_edges() if hold_tip(floor) != "" else (Q2_LINE if type == "storage" else ""))
		var fills := FullFloor13.blocking_works(floor, type).filter(func(x): return FullFloor13.fillable(x))
		for i in mini(2, fills.size()):
			_btn(hud, ("Fill In %d" % (i + 1) if fills.size() > 1 else "Fill In"), "Sh+N" if i == 0 else "", "SHIFT+N" if i == 0 else "",
				"Fill in the %s for half its price back." % FullFloor13.work_name(fills[i]), func(): pass, base.merged({"type": "network13_fill_work", "work_id": int(fills[i].id)}))
	var up: Dictionary = room.get("up13", {})
	if not up.is_empty() and String(up.phase) == "dig":
		_btn(hud, "Cancel Dig", "Sh+C", "SHIFT+C", "Stop and get back what is not dug yet.", func(): pass, base.merged({"type": "network13_cancel_upgrade"}))
	if finished:
		_btn(hud, "Clear Module", "Sh+X", "SHIFT+X", "Remove the module for half its price back." + SimWorld.Network13.Maglev13.clear_loss(w, e, floor), func(): pass, base.merged({"type": "network13_clear_module"}))
	if room.has("full13"):
		var off := Stock13.floor_off(room)   # B-232: enabled=false counts as off on a full floor
		_btn(hud, "Switch On" if off else "Switch Off", "Sh+O", "SHIFT+O", "Start it again." if off else "Shut this floor down.", func(): pass,
			base.merged({"type": "network13_floor_switch", "on": off}))


## Card signature part of the floor card: the viewed floor's module state and every carrier on it.
static func floor_sig(w: SimWorld, e: Dictionary, floor: Dictionary) -> String:
	if w == null or not Network13.plays(w, int(e.get("owner", -1))):
		return ""
	var room: Dictionary = floor.get("room", {})
	var parts: Array = [String(room.get("type", "")), str(room.has("full13")), String(room.get("up13", {}).get("phase", "-")),
		str(room.get("off13", false)), str(Stock13.floor_off(room)), str(int(room.get("remaining_ticks", 0)) > 0), hold_tip(floor)]
	for work in FullFloor13.blocking_works(floor, String(room.get("type", ""))):
		parts.append(str(int(work.id)))
	var loads: Dictionary = w.sys_state[Network13.KEY].get("loads", {})
	for u in floor.get("vehicles", []):
		if Trips13.is_carrier(u):
			parts.append("%d:%s:%s:%d:%s" % [int(u.id), str(Trips13.goods_of(u)), str(int(Trips13.passenger_of(u).get("id", -1))), Trips13.home_of(w, u, int(e.id)),
				str(loads.has(int(u.id)))])
	return "|".join(parts)
