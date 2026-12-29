extends RefCounted
## G13 slice 7: the one place where hud.gd, bunker_hud.gd and the Forces panel meet the pages of the slice. Each call asks `on` first: without the match rule
## design13 nothing here shows and nothing is read. Pages: design_page13 (Designs), refit_page13 (a vehicle's packages, the Workshop's jobs, all alert lines),
## blueprint_page13, template_page13, reorg_page13. A page without an own part in a call leaves its function empty.

const DesignPage13 = preload("res://presentation/hud/design_page13.gd")
const RefitPage13 = preload("res://presentation/hud/refit_page13.gd")
const BlueprintPage13 = preload("res://presentation/hud/blueprint_page13.gd")
const TemplatePage13 = preload("res://presentation/hud/template_page13.gd")
const ReorgPage13 = preload("res://presentation/hud/reorg_page13.gd")


static func on(w: SimWorld, fid: int) -> bool:
	return w != null and SimWorld.Design13.plays(w, fid)


# ---------------------------------------------------------------- the card
## hud._set_card: what makes the card build itself anew. Never a tick or a percent that runs.
static func sig(hud, mode: String, ents: Array, w: SimWorld) -> String:
	if not on(w, hud._pf()):
		return ""
	match mode:
		"bunker":
			match String(hud.bunker.page):
				DesignPage13.PAGE: return DesignPage13.sig(hud, w)
				RefitPage13.PAGE: return RefitPage13.sig(hud, w, ents[0])
				BlueprintPage13.PAGE: return BlueprintPage13.sig(hud, w, ents[0])
				"floor", "borers": return DesignPage13.list_sig(hud, w) + RefitPage13.floor_sig(hud, w, ents[0]) + BlueprintPage13.floor_sig(hud, w, ents[0])
		"building":
			return DesignPage13.building_sig(hud, w, ents[0]) + BlueprintPage13.surface_sig(hud, w, ents[0])
		"units", "engineer":
			return RefitPage13.unit_sig(hud, w, ents) + TemplatePage13.unit_sig(hud, w, ents) + ReorgPage13.unit_sig(hud, w, ents)
	return ""


## hud._rebuild_card, units and work crews: an open page of the slice takes the whole card. True = it is built.
static func build_units(hud, mode: String, ids: Array) -> bool:
	if not mode in ["units", "engineer"] or not on(hud._world(), hud._pf()):
		return false
	return TemplatePage13.build_units(hud, ids) or ReorgPage13.build_units(hud, ids) or RefitPage13.build_units(hud, ids)


## The buttons that open those pages, at the end of the unit card.
static func add_units(hud, ids: Array) -> void:
	if on(hud._world(), hud._pf()):
		TemplatePage13.add_unit_buttons(hud, ids)
		ReorgPage13.add_unit_buttons(hud, ids)
		RefitPage13.add_unit_buttons(hud, ids)


## hud._rebuild_card, a building on the surface: true = the Designs page took the card.
static func build_building(hud, b: Dictionary) -> bool:
	return on(hud._world(), hud._pf()) and DesignPage13.build_building(hud, b)


static func add_building(hud, b: Dictionary) -> void:
	if on(hud._world(), hud._pf()):
		DesignPage13.add_building_button(hud, b)
		BlueprintPage13.add_surface_buttons(hud, b)


## hud._build_bunker_card: true = one of the slice's pages is open and built.
static func build_bunker(hud, e: Dictionary) -> bool:
	if not on(hud._world(), hud._pf()):
		return false
	match String(hud.bunker.page):
		DesignPage13.PAGE: DesignPage13.build(hud)
		RefitPage13.PAGE: RefitPage13.build(hud, e)
		BlueprintPage13.PAGE: BlueprintPage13.build(hud, e)
		_: return false
	return true


## With something selected only the vehicle's Refit: at 125 % the card has no room for the floor's own pages as well.
static func add_floor_buttons(hud, e: Dictionary) -> void:
	if on(hud._world(), hud._pf()):
		if hud.bunker.selected_units().is_empty():
			DesignPage13.add_floor_button(hud)
			BlueprintPage13.add_floor_buttons(hud, e)
		RefitPage13.add_floor_button(hud, e)


## The saved designs beneath a recipe of a build list (hud.gd: a building's card and the Borers page).
static func add_designs(hud, bid: int, item: String) -> void:
	if on(hud._world(), hud._pf()):
		DesignPage13.add_designs(hud, bid, item)


## The last button of a build list: the next eight designs.
static func add_more(hud, bid: int, items: Array) -> void:
	if on(hud._world(), hud._pf()):
		DesignPage13.add_more(hud, bid, items)


## The Forces panel's card of a company (ui6/a/company_card.gd: {box, refill, select, pick, buttons}) of side fid.
static func add_company_card(hud, card: Dictionary, model: Dictionary) -> void:
	if on(hud._world(), hud._pf()):
		ReorgPage13.add_company_button(hud, card, model)


# ---------------------------------------------------------------- inspector, panels, input
## bunker_hud.inspect: true = an open page wrote the inspector.
static func inspect(hud, w: SimWorld) -> bool:
	if not hud.bunker.active or not on(w, hud._pf()):
		return false
	match String(hud.bunker.page):
		DesignPage13.PAGE: return DesignPage13.inspect(hud, w)
		RefitPage13.PAGE: return RefitPage13.inspect(hud, w)
		BlueprintPage13.PAGE: return BlueprintPage13.inspect(hud, w)
	return false


## hud._refresh, last line, on the map and in the bunker: every page shows, fills or hides its own panel.
static func sync(hud) -> void:
	if on(hud._world(), hud._pf()):
		for page in [DesignPage13, BlueprintPage13, TemplatePage13, ReorgPage13]:
			page.sync(hud)


## hud._process, every frame without a step in flight: the ghosts of a template follow the mouse.
static func frame(hud) -> void:
	if on(hud._world(), hud._pf()):
		TemplatePage13.frame(hud)


## hud._unhandled_input before anything else, all events, also the mouse on the map (a click on a panel or a button never comes here). True = used up: the map,
## the card's keys and the pause menu do not see it.
static func input(hud, event: InputEvent) -> bool:
	if not on(hud._world(), hud._pf()):
		return false
	for page in [TemplatePage13, DesignPage13, RefitPage13, BlueprintPage13, ReorgPage13]:
		if page.input(hud, event):
			return true
	return false


static func is_escape(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE


## hud._on_events: true = an event of slice 7. The pages see it first, then its alert line is written.
static func on_event(hud, w: SimWorld, ev: Dictionary) -> bool:
	var type := String(ev.get("type", ""))
	if not ["Design13", "Retrofit13", "Blueprint13", "Template13", "Reorg13"].any(func(k): return type.begins_with(k)):
		return false
	if on(w, hud._pf()) and (ev.get("owners", []) as Array).has(hud._pf()):
		for page in [BlueprintPage13, TemplatePage13, ReorgPage13]:
			page.event(hud, w, ev)
		RefitPage13.tell(hud, w, ev)
	return true
