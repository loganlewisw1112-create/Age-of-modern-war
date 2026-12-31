extends RefCounted
## G14 Blackline command cards: every robot, vehicle, the dropship and the building get their own buttons.
## A button that needs a place arms the next map click (g2 "cell_cmd"); a refused order flashes the sim's own reason.

const HT = preload("res://presentation/hud/hud_theme.gd")
const BL = SimWorld.Blackline14

const CHARGE_TIP := {
	"frag": "Throws a frag grenade up to 7 tiles.",
	"breach": "One robot runs up, sticks a breaching charge on the building or vehicle and moves off. It goes off after 2.5 seconds.",
	"emp": "Stuns machines, vehicles, robots and turrets within 3 tiles for 8 seconds.",
	"smoke": "A smoke cloud for 20 seconds. Units inside it cannot be seen from farther than 2 tiles.",
	"seeker": "A small ball rolls up to 12 tiles to the enemy on its own and blows up against it.",
	"thermite": "Burns through armor and walls for 6 seconds. The robot has to reach the target.",
}


static func _units(w, ids: Array, defs: Array) -> Array:
	var out := []
	for id in ids:
		var e = w.entities.get(int(id))
		if e != null and e.has("bl") and defs.has(String(e.def)):
			out.append(int(id))
	return out


static func _btn(hud, title: String, sub: String, icon: String, cmd: Dictionary, tip: String, label = null) -> Dictionary:
	cmd["issuer"] = hud._pf()
	var b: Button = hud._card_button(title, sub, "", icon)
	b.name = "Bl14_" + title.replace(" ", "")
	b.pressed.connect(hud._issue.bind(cmd))
	var rec := {"btn": b, "kind": "ui6a", "cmd": cmd, "tip": tip}
	if label != null:
		rec["bl14"] = label
	hud._card_buttons.append(rec)
	return rec


## A button whose order takes the next click on the map.
static func _aim(hud, title: String, sub: String, icon: String, cmd: Dictionary, tip: String, status: String, label = null) -> Dictionary:
	cmd["issuer"] = hud._pf()
	var b: Button = hud._card_button(title, sub, "", icon)
	b.name = "Bl14_" + title.replace(" ", "")
	b.pressed.connect(func():
		hud.mv.g2.arm("cell_cmd", {"unit_ids": cmd.get("unit_ids", []), "status": status + "  Esc cancels.",
			"on_cell": func(p: Vector2) -> bool: return click(hud, cmd, p)}))
	var rec := {"btn": b, "kind": "ui6a", "cmd": cmd, "tip": tip}
	if label != null:
		rec["bl14"] = label
	hud._card_buttons.append(rec)
	return rec


static func click(hud, cmd: Dictionary, p: Vector2) -> bool:
	var c := cmd.duplicate(true)
	c["target"] = p
	var why: String = hud._world().preview_command(c)
	if why != "":
		hud.mv.g2.flash(why)
		return false
	hud._issue(c)
	if hud.mv.get("fx_layer") != null:
		hud.mv.fx_layer.add_marker(p, Color(0.85, 0.92, 1.0))
	return true


static func _sum(w, ids: Array, f: Callable) -> int:
	var n := 0
	for id in ids:
		var e = w.entities.get(int(id))
		if e != null and e.has("bl"):
			n += int(f.call(e))
	return n


static func _first(w, ids: Array):
	for id in ids:
		var e = w.entities.get(int(id))
		if e != null:
			return e
	return null


## Buttons for the selected units (hud.gd _add_unit_buttons).
static func add_units(hud, ids: Array) -> void:
	var w = hud._world()
	if w == null:
		return
	var carry := []
	for id in ids:
		var e = w.entities.get(int(id))
		if e != null and int(Content.unit(String(e.def)).get("carry_capacity", 0)) > 0 and int(e.owner) == int(hud._pf()):
			carry.append(int(id))
	if not w.sys_state.has("blackline14"):
		return
	var robots := _units(w, ids, BL.ROBOTS)
	var squad := _units(w, ids, ["a_blackline"])
	var dead := _units(w, ids, ["a_deadline"])
	var sight := _units(w, ids, ["a_sightline"])
	if not robots.is_empty():
		for m in [["run", "Run", "full speed", "Fastest. Robots stop to shoot."], ["advance", "Aimed Walk", "shoots while moving", "Half speed, guns up: they fire on the move."],
				["creep", "Creep", "hard to notice", "Slow and low. Enemies only see them within 3 tiles, until they fire."]]:
			var mode := String(m[0])
			_btn(hud, String(m[1]), String(m[2]), "", {"type": "bl_mode", "unit_ids": robots, "mode": mode}, String(m[3]), func():
				var e = _first(w, robots)
				return [("▶ " if e != null and String(e.bl.get("mode", "")) == mode else "") + String(m[1]), String(m[2])])
	for k in (BL.KINDS if not squad.is_empty() else []):
		var kind := String(k)
		_aim(hud, String(BL.CHARGE_NAME[kind]), "", "", {"type": "bl_throw", "unit_ids": squad, "kind": kind}, String(CHARGE_TIP[kind]) + " One robot throws one for each click.",
			"%s: click the target." % String(BL.CHARGE_NAME[kind]).to_upper(), func():
				return [String(BL.CHARGE_NAME[kind]), "%d left" % _sum(w, squad, func(e): return e.bl.ch.get(kind, 0))])
	if not squad.is_empty():
		var lb: Button = hud._card_button("Charge Mix", "", "", "")
		lb.name = "Bl14_ChargeMix"
		lb.pressed.connect(func():
			var e = _first(w, squad)
			var i: int = BL.LOADOUT_ORDER.find(String(e.bl.lo)) if e != null else 0
			hud._issue({"type": "bl_loadout", "issuer": hud._pf(), "unit_ids": squad, "mix": BL.LOADOUT_ORDER[(i + 1) % 4]}))
		hud._card_buttons.append({"btn": lb, "kind": "ui6a", "tip": "Which three charges each robot takes. They swap at the next refill: the building, the rack tower, a Nightline, a Mastodon or a parked truck.",
			"bl14": func():
				var e = _first(w, squad)
				return ["Charge Mix", String(e.bl.lo) if e != null else ""]})
	if not dead.is_empty():
		var ab: Button = hud._card_button("Aim At", "", "", "")
		ab.name = "Bl14_AimAt"
		ab.pressed.connect(func():
			var e = _first(w, dead)
			hud._issue({"type": "bl_aim", "issuer": hud._pf(), "unit_ids": dead, "part": (int(e.bl.aim) + 1) % 4 if e != null else 0}))
		hud._card_buttons.append({"btn": ab, "kind": "ui6a", "tip": "The part of a vehicle the 60 mm gun breaks: tracks stop it, the weapon silences it, sensors blind it.",
			"bl14": func():
				var e = _first(w, dead)
				return ["Aim At", ["anywhere", "tracks / wheels", "its weapon", "its sensors"][int(e.bl.aim)] if e != null else ""]})
	if not sight.is_empty():
		for r in [["mark", "Mark Targets", "for the gun", "The Sightline finds and marks targets out to 14 tiles. The gun hits marked targets harder. It does not shoot."],
				["guard", "Guard Gun", "carbine out", "The Sightline shoots anything that comes close to the pair. It does not mark."]]:
			var role := String(r[0])
			_btn(hud, String(r[1]), String(r[2]), "", {"type": "bl_pair", "unit_ids": sight, "role": role}, String(r[3]), func():
				var e = _first(w, sight)
				return [("▶ " if e != null and String(e.bl.get("role", "")) == role else "") + String(r[1]), String(r[2])])
	if not robots.is_empty():
		_btn(hud, "Into Racks", "store, repair", "a_blacksite", {"type": "bl_store", "unit_ids": robots}, "They walk back into the building. The racks repair and charge them until you deploy them again.")
	# --- vehicles
	var cars := _units(w, ids, BL.CARRIERS)
	if not cars.is_empty():
		_btn(hud, "Smoke", "", "", {"type": "bl_smoke", "unit_ids": cars}, "Smoke around the vehicle and ahead of it.", func(): return ["Smoke", "%d left" % _sum(w, cars, func(e): return e.bl.smk)])
	var night := _units(w, ids, ["a_nightline"])
	if not night.is_empty():
		_btn(hud, "Silent Running", "", "", {"type": "bl_silent", "unit_ids": night}, "Slower, but enemies only notice it within 4 tiles, until its gun fires.", func():
			var e = _first(w, night)
			return ["Silent Running", "on" if e != null and bool(e.bl.sil) else "off"])
	var truck := _units(w, ids, ["a_bl_truck"])
	if not truck.is_empty():
		_btn(hud, "Weapons Free", "", "", {"type": "bl_open", "unit_ids": truck}, "Off: it passes for a cargo truck and holds fire until an enemy comes within 3 tiles, a door opens or it shoots. On: the roof gun fires at will.", func():
			var e = _first(w, truck)
			return ["Weapons Free", "on" if e != null and bool(e.bl.open) else "off, disguised"])
		_btn(hud, "Park", "", "", {"type": "bl_park", "unit_ids": truck}, "Parked, the ramp comes down and its docks recharge, rearm and repair robots within 5 tiles.", func():
			var e = _first(w, truck)
			var p := int(e.bl.park) if e != null else 0
			return ["Drive Off" if p > 0 else "Park", ["open the docks", "opening...", "docks open"][p]])
		_btn(hud, "Unhitch", "tractor leaves", "a_bl_tractor", {"type": "bl_unhitch", "unit_ids": truck}, "The tractor drives away on its own. The trailer stays, works on and keeps its robots.")
	var tract := _units(w, ids, ["a_bl_tractor"])
	if not tract.is_empty():
		_btn(hud, "Hitch Up", "nearest trailer", "a_bl_truck", {"type": "bl_hitch", "unit_ids": tract}, "Backs up to the nearest parked trailer and couples to it.")
	var mis := _units(w, ids, ["a_mastodon", "a_bl_lifeline", "a_bl_dropship"])
	if not mis.is_empty():
		_btn(hud, "Missile Salvo", "", "", {"type": "bl_fire", "unit_ids": mis}, "Fires up to four missiles now at vehicles or buildings within 13 tiles. It also fires them on its own, one at a time.", func(): return ["Missile Salvo", "%d missiles" % _sum(w, mis, func(e): return e.bl.mis)])
	var life := _units(w, ids, ["a_bl_lifeline"])
	if not life.is_empty():
		_btn(hud, "Recover Nearest", "one robot", "", {"type": "bl_recover", "unit_ids": life}, "Drives to the nearest crippled or fallen robot. Crippled ones are repaired on the spot; fallen ones go on its four racks and are rebuilt for part of the price.")
		_aim(hud, "Sweep Area", "all of them", "", {"type": "bl_sweep", "unit_ids": life}, "Works through every crippled or fallen robot within 9 tiles of the point.", "SWEEP: click the area.")
		_aim(hud, "Follow", "a squad", "", {"type": "bl_follow", "unit_ids": life}, "Stays with the unit you click and recovers what falls nearby.", "FOLLOW: click one of your Blackline units.")
		_btn(hud, "Return", "deliver bodies", "a_blacksite", {"type": "bl_return", "unit_ids": life}, "Takes the bodies and parts to the building, which makes rebuilding cheaper.")
	var ship := _units(w, ids, ["a_bl_dropship"])
	if not ship.is_empty():
		_aim(hud, "Land and Storm", "ramp down", "", {"type": "bl_drop", "unit_ids": [ship[0]], "how": "land"}, "Lands on open ground, drops the ramp and everyone storms out. Then it lifts off.", "LAND: click open ground.")
		_aim(hud, "Jetpack Drop", "hover", "", {"type": "bl_drop", "unit_ids": [ship[0]], "how": "jet"}, "Hovers over the spot. The robots jump and brake with their jets.", "JETPACK DROP: click the spot.")
		_aim(hud, "Fire Pods", "", "a_bl_pod", {"type": "bl_drop", "unit_ids": [ship[0]], "how": "pods"}, "Fires six pods with two robots each at the spot, from 11 tiles away. The impact hurts enemies under them.", "PODS: click where they should land.", func(): return ["Fire Pods", "%d pods" % _sum(w, [ship[0]], func(e): return e.bl.pods)])
		_btn(hud, "Land Here", "", "", {"type": "bl_land", "unit_ids": ship}, "Lands so robots can board, or takes off again.", func():
			var e = _first(w, ship)
			return ["Take Off", ""] if e != null and String(e.bl.st) == "land" else ["Land Here", "wait for robots"])
		_btn(hud, "Flares", "", "", {"type": "bl_flares", "unit_ids": [ship[0]]}, "For 5 seconds missiles almost never hit it.", func(): return ["Flares", "%d left" % _sum(w, [ship[0]], func(e): return e.bl.flr)])
		_btn(hud, "Into Building", "roof lift", "a_blacksite", {"type": "bl_drop", "unit_ids": [ship[0]], "how": "home"}, "Lands on the roof lift and goes inside: repaired, rearmed, new pods. Robots aboard go into the racks.")
	# --- ore for the weapons works
	if not carry.is_empty() and not w.sys_state.blackline14.sites.is_empty():
		var gather := []
		for id in carry:
			if bool(Content.unit(String(w.entities[id].def)).get("can_gather", false)):
				gather.append(id)
		if not gather.is_empty():
			_btn(hud, "Mine for Works", "ore field to works", "a_blacksite", {"type": "bl_station", "unit_ids": gather}, "Stationed: digs at the nearest ore and brings it straight to the weapons works, again and again.")
			_btn(hud, "Fill Trailer", "at the ore field", "a_bl_oretrailer", {"type": "bl_fill", "unit_ids": gather}, "Digs and loads the Atlas ore trailer beside the field with its belt. The full trailer drives to the weapons works and comes back.")
		_btn(hud, "Haul Stored Ore", "base to works", "a_bl_orebin", {"type": "bl_haul", "unit_ids": carry}, "Takes ore you already have from the ore bin, depot or Headquarters to the weapons works, again and again.")


static func unit_title(w, ids: Array) -> String:
	var sq := _units(w, ids, BL.ROBOTS)
	if sq.size() == ids.size() and not sq.is_empty():
		var pw := 0.0
		var am := 0
		var cr := 0
		for id in sq:
			var e: Dictionary = w.entities[id]
			pw += float(e.bl.pw)
			am += int(e.ammo)
			cr += 1 if bool(e.bl.crip) else 0
		return "ORDERS   %d robot%s   Power %d%%   Rounds %d%s" % [sq.size(), "s" if sq.size() > 1 else "", roundi(pw / sq.size()), am, ("   Crippled %d" % cr) if cr > 0 else ""]
	if ids.size() == 1 and w.entities.has(int(ids[0])) and w.entities[int(ids[0])].has("bl"):
		var e: Dictionary = w.entities[int(ids[0])]
		var b: Dictionary = e.bl
		var s := "ORDERS"
		if int(Content.unit(String(e.def)).get("cargo_slots", 0)) > 0:
			s += "   Aboard %d/%d" % [(e.get("cargo", []) as Array).size(), int(Content.unit(String(e.def)).cargo_slots)]
		if b.has("stk"):
			s += "   Refills %d" % int(b.stk)
		if b.has("rk"):
			s += "   Bodies %d/4   Parts %d" % [(b.rk as Array).size(), int(b.pcs)]
		if int(Content.unit(String(e.def)).get("carry_capacity", 0)) > 0:
			s += "   Ore %d/%d" % [int(e.carry.amt), int(Content.unit(String(e.def)).carry_capacity)]
		return s
	return ""


# ---------------------------------------------------------------- the building
static func add_building(hud, b: Dictionary) -> void:
	if not b.has("bl") or int(b.owner) != int(hud._pf()) or not bool(b.built):
		return
	var w = hud._world()
	var id := int(b.id)
	var e := func(): return w.entities.get(id)
	var tab: Button = hud._card_button("Vehicles, Aircraft" if page == 0 else "Robots, Building", "show", "V", "a_nightline" if page == 0 else "a_blackline")
	tab.name = "Bl14_Page"
	tab.pressed.connect(func():
		page = 1 - page
		hud._rebuild_card("building", [w.entities[id]]))
	hud._register_hotkey("V", tab)
	hud._card_buttons.append({"btn": tab, "kind": "ui6a", "tip": "The other half of this building's orders."})
	for it in (ITEMS_ROBOTS if page == 0 else ITEMS_CARS):
		var item := String(it[0])
		var p: Dictionary = Content.production(item)
		var tb: Button = hud._card_button(String(it[1]), HT.cost_text(p.cost), "", item if item != "a_bl_squad" and item != "a_bl_pair" else ("a_blackline" if item == "a_bl_squad" else "a_deadline"))
		tb.name = "Bl14_Train_" + item
		tb.pressed.connect(hud._on_train_pressed.bind(id, item))
		hud._card_buttons.append({"btn": tb, "kind": "train", "item": item, "building": id, "hk": ""})
	if page == 1:
		_btn(hud, "Load Dropship", "", "a_bl_dropship", {"type": "bl_ship", "building_id": id, "act": "load"}, "Six robots from the racks board the dropship inside the building.", func():
			var s = e.call().bl.ship
			return ["Load Dropship", "not inside" if s == null else "%d/24 aboard" % (s.get("cargo", []) as Array).size()])
		_btn(hud, "Launch Dropship", "through the roof", "a_bl_dropship", {"type": "bl_ship", "building_id": id, "act": "launch"}, "The roof doors open and the lift brings it up.")
		return
	_btn(hud, "Deploy Squad", "", "a_blackline", {"type": "bl_deploy", "building_id": id, "n": 6}, "Six ready robots walk out of the racks.", func():
		return ["Deploy Squad", "%d in racks" % (e.call().bl.racks as Array).size()])
	_btn(hud, "Keep New Robots", "", "", {"type": "bl_keep", "building_id": id}, "On: new robots go into the racks instead of walking out.", func():
		return ["Keep New Robots", "in the racks: on" if bool(e.call().bl.keep) else "off"])
	_btn(hud, "Guard +1", "", "a_blackline", {"type": "bl_guards", "building_id": id, "n": 1}, "A robot from the racks stands guard outside. Up to ten.", func():
		return ["Guard +1", "%d of 10" % int(e.call().bl.gw)])
	_btn(hud, "Guard -1", "back inside", "", {"type": "bl_guards", "building_id": id, "n": -1}, "One guard goes back into the racks.")
	_btn(hud, "Rebuild Lost", "", "", {"type": "bl_rebuild", "building_id": id}, "Builds up to six lost robots again on the line. Bodies a Lifeline brings back make it cheaper.", func():
		return ["Rebuild Lost %d" % (e.call().bl.lost as Array).size(), HT.cost_text(BL.Base14.rebuild_cost(e.call()))])
	_btn(hud, "Rack Tower", HT.cost_text(Content.building("a_bl_racktower").cost), "a_bl_racktower", {"type": "bl_tower", "building_id": id}, "Adds a tower beside the building: 192 more racks, and it charges and repairs robots near it.")


const ITEMS_ROBOTS := [["a_bl_squad", "Squad of 6"], ["a_bl_pair", "Gun Pair"]]
const ITEMS_CARS := [["a_nightline", "Nightline"], ["a_mastodon", "Mastodon"], ["a_bl_lifeline", "Lifeline"], ["a_bl_truck", "Atlas Truck"], ["a_bl_dropship", "Dropship"], ["a_bl_oretruck", "Ore Truck"], ["a_bl_oretrailer", "Ore Trailer"]]
static var page := 0


static func building_title(b: Dictionary) -> String:
	var l: Dictionary = b.bl
	return "BLACKLINE BUILDING   Ore %d   Weapons %d   Waiting %d/36   Racks %d   Lost %d" % [int(l.ore), int(l.wp), (l.wait as Array).size(), (l.racks as Array).size(), (l.lost as Array).size()]


## Keeps counts and switches on the buttons current (hud.gd _update_card_state).
static func refresh(hud, mode: String, ents: Array, w) -> void:
	if w == null or ents.is_empty() or not w.sys_state.has("blackline14"):
		return
	for rec in hud._card_buttons:
		if rec.has("bl14"):
			if mode == "building" and w.entities.get(int(ents[0].id)) == null:
				return
			var l: Array = (rec.bl14 as Callable).call()
			var t := String(l[0]) + ("\n" + String(l[1]) if String(l[1]) != "" else "")
			if (rec.btn as Button).text != t:
				(rec.btn as Button).text = t
	var title := ""
	if mode == "building" and ents[0].has("bl") and int(ents[0].owner) == int(hud._pf()) and bool(ents[0].built):
		title = building_title(ents[0])
	elif mode == "units":
		title = unit_title(w, ents.map(func(e): return int(e.id)))
	if title != "" and hud._card_title.text != title:
		hud._card_title.text = title
