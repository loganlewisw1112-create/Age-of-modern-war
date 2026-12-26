extends RefCounted
## G13 slice 8 (ANV-01 to ANV-03, JUG-01 to JUG-03): what the player sees and presses for the Anvil Drop Facility and its two Anvil
## Dropships, and for the Juggernaut and its R&D Hangar. The buttons are the live records of ugv13_hud.gd (text, tip, order or reason, read at
## every refresh; the reason is always the sim's own, through preview_command).
##   Drop Facility   one button a ship: select it, order a lost one again, or cancel that order. Title: apron bays taken, why it stands still.
##                   A third button selects its fuel robots and Repair Mites.
##   Pad robots      refuel (fuel robots), back to the facility; a Mite repairs with the ordinary Repair button and right click.
##   Anvil           carry, set down, return, land, smoke, floodlights, roof missiles. Carry asks for the vehicle and then for the place.
##   R&D Hangar      build, cancel, send out what is inside, the three tiers, cancel research. Title: what it does and why it waits.
##   Juggernaut      brace, crouch, hatch, stomp, smoke, launchers, flank pods, repair. Boarding is the ordinary Unload and right click.
##   Right click     Anvils on an own vehicle: lift it; on the Drop Facility: bring the load, or go home; on the Hangar: a carried Juggernaut
##                   on its pad. Vehicles on the Drop Facility: park on the apron. A Juggernaut on the Hangar: repair.
## A key that another button of the same card already has is left out (mixed selections).
## Static functions only.

const HT = preload("res://presentation/hud/hud_theme.gd")
const UHud = preload("res://presentation/hud/ugv13_hud.gd")
const Strike13 = preload("res://sim/systems/strike13.gd")

## Click modes (presentation/view/g4b_input.gd asks here): mode -> status line.
const MODES := {
	"anvil_carry": "CARRY: click one of your tanks, mechs or other ground vehicles. Esc cancels.",
	"anvil_to": "CARRY: the Anvil is on its way. Click where to set the load down: ground, Drop Facility or Hangar. Esc: it hovers with it.",
	"anvil_drop": "SET DOWN: click open ground, the Drop Facility's apron or the R&D Hangar's pad. Esc cancels.",
	"anvil_land": "LAND: click 5 x 5 tiles of open ground. Esc cancels.",
	"anvil_refuel": "REFUEL: click one of your vehicles, or an Anvil that landed away from its pad. Esc cancels.",
}
const C_SHIP := Color(0.45, 0.85, 1.0)
const ASK := ["Click one of your own vehicles, or an Anvil that landed away from its pad.", "Say where to set it down.", "Say where to land.", "Select one of your own tanks or mechs to lift."]   # the sim's questions: the click answers them


static func _cmd(hud, type: String, extra := {}) -> Dictionary:
	return {"type": type, "issuer": int(hud._pf())}.merged(extra)


static func _yes(on: bool) -> String:
	return "on" if on else "off"


## Own units of the selection with this state key ("anvil13" or "jugg13").
static func mine(w, ids: Array, pf: int, key: String) -> Array:
	return ids.map(func(i): return w.entities.get(int(i))).filter(func(e): return e != null and e.kind == "unit" and int(e.owner) == pf and e.has(key))


static func _is_ours(hud, w, b, def: String) -> bool:
	return w != null and Strike13.on(w) and b is Dictionary and String(b.get("def", "")) == def and int(b.owner) == int(hud._pf()) and bool(b.get("built", false))


## A button that asks for a click on the map: `ask` is the order without its place.
static func _arm(hud, w, name: String, key: String, mode: String, ask: Dictionary, live: Callable) -> void:
	UHud._btn(hud, w, "ui6a", name, func(v):
		var r: Dictionary = live.call(v)
		if not r.has("why"):
			var why := String(v.preview_command(ask))
			if not ASK.has(why):
				r.why = why
		return r, func(): hud.mv.g4b.arm(mode, {"unit_ids": ask.unit_ids}), "", key)


# ================================================================ buildings
## hud.gd _rebuild_card, mode "building".
static func add_card(hud, b: Dictionary) -> void:
	var w = hud._world()
	if _is_ours(hud, w, b, SimWorld.Anvil13.YARD):
		for k in 2:
			_ship_button(hud, w, int(b.id), k)
		_crew_button(hud, w, int(b.id))
	elif _is_ours(hud, w, b, SimWorld.Jugg13.HANGAR):
		_hangar_card(hud, w, int(b.id))


static func _yard(v, bid: int) -> Dictionary:
	return SimWorld.Anvil13.yard_info(v, v.entities[bid]) if v.entities.has(bid) else {}


static func _ship_button(hud, w, bid: int, k: int) -> void:
	UHud._btn(hud, w, "ui6a", "AnvilShip_%d" % (k + 1), func(v): return _ship_live(hud, v, bid, k), func():
		var v = hud._world()
		var r := _ship_live(hud, v, bid, k)
		if r.has("cmd"):
			hud._issue(r.cmd)
		elif r.has("pick"):
			hud.mv.select_ids([int(r.pick)])
			hud.mv.center_camera_on(Vector2(v.entities[int(r.pick)].pos)), "", ["Q", "W"][k])


static func _ship_live(hud, v, bid: int, k: int) -> Dictionary:
	var info := _yard(v, bid)
	if info.is_empty():
		return {"text": "Anvil %d" % (k + 1), "why": "The building is gone."}
	var s: Dictionary = info.ships[k]
	var at := {"building_id": bid, "ship": k + 1}
	var p: Dictionary = Content.production(String(s.def))
	if s.has("progress"):
		return {"text": "Cancel Anvil %d\n%d%% built" % [k + 1, int(100.0 * float(s.progress))], "tip": "%s\nCancelling gives the whole price back." % String(s.text), "cmd": _cmd(hud, "anvil_cancel", at)}
	if int(s.id) >= 0 and v.entities.has(int(s.id)):
		return {"text": "Select Anvil %d\n%s" % [k + 1, String(s.text)], "tip": "Selects the ship and shows it.", "pick": int(s.id)}
	return {"text": "Order Anvil %d\n%s" % [k + 1, HT.cost_text(p.cost)], "tip": "Replaces the lost ship.\nCost: %s\nBuild time: %d s   Population: %d" % [HT.cost_text_long(p.cost), int(p.train_time), int(Content.unit(String(s.def)).pop)],
		"cmd": _cmd(hud, "anvil_order", at)}


## Selects the fuel robots and Repair Mites of the facility.
static func _crew_button(hud, w, bid: int) -> void:
	var list := func(v): return _yard(v, bid).get("crew", []).filter(func(i): return v.entities.has(int(i)))
	UHud._btn(hud, w, "ui6a", "AnvilCrew", func(v):
		var n: int = list.call(v).size()
		var r := {"text": "Pad robots\n%d of %d" % [n, SimWorld.AnvilPad13.CREW.size()], "tip": "Selects the two fuel robots and the four Repair Mites. By themselves they fuel and repair vehicles on and beside the apron. A lost one is built again for %s." % HT.cost_text_long(SimWorld.AnvilPad13.rule().crew_cost)}
		if n == 0:
			r.why = "All its robots are lost: new ones are being built."
		return r, func(): hud.mv.select_ids(list.call(hud._world())), "", "E")


static func _hangar_card(hud, w, bid: int) -> void:
	var p: Dictionary = Content.production(SimWorld.Jugg13.UNIT)
	var u: Dictionary = Content.unit(SimWorld.Jugg13.UNIT)
	UHud._btn(hud, w, "ui6a", "JuggBuild", func(_v): return {"text": "Juggernaut\n%s" % HT.cost_text(p.cost),
		"tip": "Siege walker, built here and nowhere else.\nCost: %s\nBuild time: %d s   Population: %d   Health: %d" % [HT.cost_text_long(p.cost), int(p.train_time), int(u.pop), int(u.hp)],
		"cmd": _cmd(hud, "jugg_build", {"building_id": bid})}, null, "", "Q")
	UHud._btn(hud, w, "ui6a", "JuggCancel", func(v):
		var k := float(_hangar(v, bid).get("progress", -1.0))
		return {"text": "Cancel assembly\n%s" % ("full refund" if k < 0.0 else "%d%% built" % int(100.0 * k)), "tip": "Stops the assembly; the whole price comes back.", "cmd": _cmd(hud, "jugg_cancel", {"building_id": bid})}, null, "", "C")
	UHud._btn(hud, w, "ui6a", "JuggOut", func(v):
		var h := _hangar(v, bid)
		return {"text": "Send it out\n%s" % ("nobody inside" if int(h.get("inside", -1)) < 0 else "health %d%%" % int(100.0 * float(h.inside_hp))), "tip": "The Juggernaut under repair walks out now, as it is.", "cmd": _cmd(hud, "jugg_out", {"building_id": bid})}, null, "", "O")
	for i in SimWorld.Jugg13.TIERS.size():
		var id: String = SimWorld.Jugg13.TIERS[i]
		UHud._btn(hud, w, "ui6a", "Research_" + id, func(v): return UHud._tech_live(hud, v, bid, id), null, "", ["E", "R", "T"][i])
	UHud._btn(hud, w, "ui6a", "JuggTechCancel", func(v):
		var r := {"text": "Cancel research\nfull refund", "tip": "Stops the running project."}
		if SimWorld.Jugg13.TIERS.has(String(v.factions[int(hud._pf())].research.active)):
			r.cmd = _cmd(hud, "research", {"project": "", "cancel": true, "building_id": bid})
		else:
			r.why = "No tier is being researched."
		return r, null, "", "X")


static func _hangar(v, bid: int) -> Dictionary:
	return SimWorld.Jugg13.hangar_info(v, v.entities[bid]) if v.entities.has(bid) else {}


# ================================================================ units
## hud.gd _add_unit_buttons.
static func add_units(hud, ids: Array) -> void:
	var w = hud._world()
	if w == null or not Strike13.on(w):
		return
	var pf := int(hud._pf())
	var ships := mine(w, ids, pf, "anvil13").map(func(e): return int(e.id))
	if not ships.is_empty():
		_ship_units(hud, w, pf, ships)
	var crew := mine(w, ids, pf, "pad13")
	if not crew.is_empty():
		_crew_units(hud, w, crew)
	var juggs := mine(w, ids, pf, "jugg13").map(func(e): return int(e.id))
	if not juggs.is_empty():
		_jugg_units(hud, w, pf, juggs)


static func _crew_units(hud, w, crew: Array) -> void:
	var bots := crew.filter(func(e): return e.def == SimWorld.AnvilPad13.ROBOT).map(func(e): return int(e.id))
	if not bots.is_empty():
		_arm(hud, w, "AnvilRefuel", "V", "anvil_refuel", _cmd(hud, "anvil_refuel", {"unit_ids": bots}), func(_v): return {"text": "Refuel\na vehicle", "tip": "Click one of your vehicles, or an Anvil that landed away from its pad. The fuel comes out of your stock.\nA right click on the vehicle does the same."})
	UHud._btn(hud, w, "ui6a", "AnvilCrewHome", func(_v): return {"text": "Back to\nthe facility", "tip": "They wait before the apron and work there by themselves.", "cmd": _cmd(hud, "anvil_crew_home", {"unit_ids": crew.map(func(e): return int(e.id))})}, null, "", "B")


static func _ship_units(hud, w, pf: int, ids: Array) -> void:
	var u := {"unit_ids": ids}
	var sum := func(v, key: String) -> int:
		var n := 0
		for e in mine(v, ids, pf, "anvil13"):
			n += int(e.anvil13[key])
		return n
	_arm(hud, w, "AnvilCarry", "C", "anvil_carry", _cmd(hud, "anvil_carry", u), func(v):
		var r := {"text": "Carry\na vehicle", "tip": "Click a tank, a mech or another ground vehicle, then the place to set it down. A vehicle that cannot move is lifted with the recovery chains.\nA right click on the vehicle does the same."}
		var list := mine(v, ids, pf, "anvil13")
		if not list.is_empty() and list.all(func(e): return SimWorld.Anvil13.load_of(e) != null):
			r.why = "Set the load down first."
		return r)
	_arm(hud, w, "AnvilDrop", "V", "anvil_drop", _cmd(hud, "anvil_drop", u), func(_v): return {"text": "Set down\nthe load", "tip": "Click open ground, the Drop Facility (a free apron bay) or the R&D Hangar (its pad, Juggernaut only)."})
	UHud._btn(hud, w, "ui6a", "AnvilHome", func(_v): return {"text": "Return\nto its pad", "tip": "Lands on its own pad: repair, fuel and missiles.", "cmd": _cmd(hud, "anvil_home", u)}, null, "", "R")
	_arm(hud, w, "AnvilLand", "M", "anvil_land", _cmd(hud, "anvil_land", u), func(v):
		var r := {"text": "Land\nopen ground", "tip": "Click 5 x 5 tiles of open ground. Any other order makes it take off again."}
		var list := mine(v, ids, pf, "anvil13")
		if not list.is_empty() and SimWorld.Anvil13.load_of(list[0]) != null:
			r.why = "Set the load down first."
		return r)
	UHud._btn(hud, w, "ui6a", "AnvilSmoke", func(v): return {"text": "Smoke\n%d left" % sum.call(v, "sm"), "tip": "A smoke cloud round the ship: shots at what is inside miss more often.", "cmd": _cmd(hud, "anvil_smoke", u)}, null, "", "K")
	UHud._btn(hud, w, "ui6a", "AnvilLights", func(v):
		var list := mine(v, ids, pf, "anvil13")
		var on := not list.is_empty() and list.all(func(e): return int(e.anvil13.get("li", 0)) == 1)
		return {"text": "Floodlights\n%s" % ("automatic" if list.all(func(e): return not e.anvil13.has("li")) else _yes(on)), "tip": "Belly lights. By themselves they come on at night, near the ground.", "cmd": _cmd(hud, "anvil_lights", u.merged({"on": not on}))}, null, "", "Y")
	UHud._btn(hud, w, "ui6a", "AnvilBay", func(v):
		var on := mine(v, ids, pf, "anvil13").all(func(e): return not e.anvil13.has("off"))
		return {"text": "Roof missiles\n%s, %d" % ["free" if on else "held", sum.call(v, "m")], "tip": "Free: the roof bay rises and fires by itself at targets in reach. Held: it stays shut.", "cmd": _cmd(hud, "anvil_bay", u.merged({"on": not on}))}, null, "", "O")


## One Juggernaut's numbers, or the first of several.
static func _info(v, ids: Array, pf: int) -> Dictionary:
	var list := mine(v, ids, pf, "jugg13")
	return SimWorld.Jugg13.unit_info(v, list[0]) if not list.is_empty() else {}


static func _all(v, ids: Array, pf: int, key: String) -> bool:
	return mine(v, ids, pf, "jugg13").all(func(e): return bool(SimWorld.Jugg13.unit_info(v, e).get(key, false)))


## A pose or a weapon that is switched: `key` in unit_info says whether it is on.
static func _toggle(hud, w, pf: int, ids: Array, name: String, hk: String, order: String, key: String, words: Array, tip: String) -> void:
	UHud._btn(hud, w, "ui6a", name, func(v):
		var on := _all(v, ids, pf, key)
		return {"text": String(words[1] if on else words[0]), "tip": tip, "cmd": _cmd(hud, order, {"unit_ids": ids, "on": not on})}, null, "", hk)


static func _jugg_units(hud, w, pf: int, ids: Array) -> void:
	var u := {"unit_ids": ids}
	_toggle(hud, w, pf, ids, "JuggBrace", "E", "jugg_brace", "brace", ["Siege brace\nplant the legs", "Stand up\nend the brace"], "Braced the twin cannon reaches 25 % further and hits more often, and it takes less damage, but it cannot walk.")
	_toggle(hud, w, pf, ids, "JuggCrouch", "X", "jugg_crouch", "crouch", ["Crouch\nlie low", "Stand up\nend the crouch"], "Low on the ground it takes less damage. The cannon and the launchers are silent, the leg guns fire.")
	_toggle(hud, w, pf, ids, "JuggHatch", "J", "jugg_hatch", "hatch", ["Open hatch\nlower the stair", "Close hatch\nraise the stair"], "The rear stair for two soldiers. It also opens by itself when soldiers board (right click with them on the walker) or leave.")
	UHud._btn(hud, w, "ui6a", "JuggStomp", func(v):
		var s := int(_info(v, ids, pf).get("stomp", 0))
		return {"text": "Stomp\n%s" % ("ready" if s <= 0 else "%d s" % s), "tip": "Crushes enemy vehicles and soldiers under the legs. Friends are spared.", "cmd": _cmd(hud, "jugg_stomp", u)}, null, "", "Z")
	UHud._btn(hud, w, "ui6a", "JuggSmoke", func(v): return {"text": "Smoke\n%d left" % int(_info(v, ids, pf).get("smoke", [0])[0]), "tip": "A smoke cloud round the walker. It also fires one by itself below 40 % health.", "cmd": _cmd(hud, "jugg_smoke", u)}, null, "", "K")
	_toggle(hud, w, pf, ids, "JuggLaunchers", "U", "jugg_launchers", "launchers_on", ["Launchers\nheld", "Launchers\nfree"], "The two missile launchers beside the turret. Held: they keep their missiles.")
	_toggle(hud, w, pf, ids, "JuggPods", "T", "jugg_pods", "pods_on", ["Flank pods\nheld", "Flank pods\nfree"], "The rocket pods in the flanks rise and fire by themselves. Held: they stay down.")
	UHud._btn(hud, w, "ui6a", "JuggRepair", func(_v): return {"text": "Repair\nat the Hangar", "tip": "Walks into the R&D Hangar for repair and rearming, for salvage, fuel and ammunition. A right click on the Hangar does the same.", "cmd": _cmd(hud, "jugg_repair", u)}, null, "", "N")


# ================================================================ titles
## hud.gd _update_card_state, after the drones' refresh.
static func refresh(hud, mode: String, ents: Array, w) -> void:
	if w == null or ents.is_empty() or not Strike13.on(w):
		return
	var t := ""
	if mode == "building":
		if _is_ours(hud, w, ents[0], SimWorld.Anvil13.YARD):
			t = yard_title(w, ents[0])
		elif _is_ours(hud, w, ents[0], SimWorld.Jugg13.HANGAR):
			t = hangar_title(w, ents[0])
	elif mode == "units":
		t = unit_title(w, ents.map(func(e): return int(e.id)), int(hud._pf()))
	if t != "" and hud._card_title.text != t:
		hud._card_title.text = t


static func yard_title(w, b: Dictionary) -> String:
	var y := _yard(w, int(b.id))
	if y.is_empty():
		return ""
	var n: int = y.apron.filter(func(id): return int(id) >= 0).size()
	return "ANVIL DROP FACILITY   Apron %d/%d taken%s" % [n, y.apron.size(), "   " + String(y.status) if String(y.status) != "" else ""]


static func hangar_title(w, b: Dictionary) -> String:
	var h := _hangar(w, int(b.id))
	if h.is_empty():
		return ""
	var s: String = {"idle": "Idle", "research": "Researching", "doors": "Doors open", "repair": "Repairing", "asm1": "Hull", "asm2": "Legs", "asm3": "Turret"}[h.state]
	if float(h.progress) >= 0.0:
		s = "Assembly %d%%" % int(100.0 * float(h.progress))
	var r: Dictionary = w.factions[int(b.owner)].research
	if SimWorld.Jugg13.TIERS.has(String(r.active)):
		s += "   %s %d%%" % [String(Strike13.def("research", String(r.active)).short), UHud.progress(w, int(b.owner))]
	return "R&D HANGAR   Tier %d   %s%s" % [int(h.tier), s, "   " + String(h.text) if String(h.text) != "" else ""]


static func unit_title(w, ids: Array, pf: int) -> String:
	var parts := []
	var ships := mine(w, ids, pf, "anvil13")
	for e in ships:
		var u = SimWorld.Anvil13.load_of(e)
		parts.append("Anvil %d: %s%s" % [int(e.anvil13.k) + 1, SimWorld.Anvil13.ship_text(e), " (%s)" % String(Content.unit(u.def).name) if u != null else ""])
	var juggs := mine(w, ids, pf, "jugg13")
	if juggs.size() == 1:
		var i: Dictionary = SimWorld.Jugg13.unit_info(w, juggs[0])
		parts.append("%s   Tiles %d/%d   Launchers %s   Pods %d/%d   Seats %d/%d" % [i.text, i.tiles[0], i.tiles[1], "%d s" % int(i.refresh) if int(i.refresh) > 0 else "%d/%d" % i.launchers, i.pods[0], i.pods[1], i.seats[0], i.seats[1]])
	elif not juggs.is_empty():
		parts.append("%d Juggernauts" % juggs.size())
	return "ORDERS   " + "   ".join(parts) if not parts.is_empty() else ""


# ================================================================ orders on the map
## The place under the cursor: an own Drop Facility or R&D Hangar, or the ground.
static func _place(mv, w, pf: int, p: Vector2) -> Dictionary:
	var t = mv.entity_at(p, true)
	if t != null and t.kind == "building" and int(t.owner) == pf and bool(t.built) and String(t.def) in [SimWorld.Anvil13.YARD, SimWorld.Jugg13.HANGAR]:
		return {"building_id": int(t.id)}
	return {"target": p}


## Another selection (a control group, an alert, the loss of the ship) ends a click we still wait for: it was for the units before.
static func on_selection(mv) -> void:
	var g = mv.get("g4b")
	if g != null and (MODES.has(g.mode) or g.mode == "ugv_loiter") and not g.unit_ids.any(func(i): return mv.selection.has(int(i))):
		g.cancel()


## A left click in one of our modes (g4b_input.gd on_left). A refused click says why and keeps the cursor armed.
static func click(g, p: Vector2) -> void:
	var mv = g.mv
	var w = mv.world
	var pf := int(mv.player_fid)
	var cmd := {"type": g.mode, "issuer": pf, "unit_ids": g.unit_ids.duplicate()}
	var next := {}
	match String(g.mode):
		"anvil_carry":
			var t = mv.entity_at(p, true)
			cmd.target_id = int(t.id) if t != null else -1
			next = {"unit_ids": cmd.unit_ids, "target_id": cmd.target_id}
		"anvil_to":   # still flying to it, or already on the hook
			var lifted := mine(w, cmd.unit_ids, pf, "anvil13").any(func(e): return SimWorld.Anvil13.load_of(e) != null and int(SimWorld.Anvil13.load_of(e).id) == int(g.g5p.target_id))
			cmd.type = "anvil_drop" if lifted else "anvil_carry"
			if not lifted:
				cmd.target_id = int(g.g5p.target_id)
			cmd.merge(_place(mv, w, pf, p))
		"anvil_drop":
			cmd.merge(_place(mv, w, pf, p))
		"anvil_land":
			cmd.target = p
		"anvil_refuel":
			var car = mv.entity_at(p, true)
			cmd.target_id = int(car.id) if car != null else -1
	var why := String(w.preview_command(cmd))
	if why != "":
		g.flash(why)
		return
	g._send(cmd, p, C_SHIP)
	if next.is_empty():
		g.cancel()
	else:
		g.arm("anvil_to", next)


## Right click (match_view.gd smart_command). True when it was one of our orders; the units it does not concern move there.
static func smart(mv, w, pf: int, t, units: Array) -> bool:
	if w == null or t == null or not Strike13.on(w) or int(t.get("owner", -1)) != pf or not mv._own_engineers_in_selection().is_empty():
		return false
	var ships := mine(w, units, pf, "anvil13")
	var cmds := []
	var crew := mine(w, units, pf, "pad13")
	if t.kind == "unit" and not crew.is_empty() and crew.size() == units.size() and not units.has(int(t.id)):
		var kinds := [[], []]
		for e in crew:
			kinds[0 if e.def == SimWorld.AnvilPad13.ROBOT else 1].append(int(e.id))
		cmds = [{"type": "anvil_refuel", "unit_ids": kinds[0], "target_id": int(t.id)}, {"type": "repair", "unit_ids": kinds[1], "target_id": int(t.id)}]
	elif t.kind == "unit":
		if ships.is_empty() or ships.size() != units.size() or t.has("anvil13") or units.has(int(t.id)):
			return false
		cmds = [{"type": "anvil_carry", "unit_ids": units.duplicate(), "target_id": int(t.id)}]
	elif t.kind == "building" and bool(t.get("built", false)):
		var bid := int(t.id)
		var full := ships.filter(func(e): return SimWorld.Anvil13.load_of(e) != null).map(func(e): return int(e.id))
		if String(t.def) == SimWorld.Anvil13.YARD:
			var free := ships.filter(func(e): return SimWorld.Anvil13.load_of(e) == null).map(func(e): return int(e.id))
			var cars := units.filter(func(i): return w.entities.has(i) and not SimWorld.Anvil13.carry_of(w.entities[i].def).is_empty())
			cmds = [{"type": "anvil_drop", "unit_ids": full, "building_id": bid}, {"type": "anvil_home", "unit_ids": free}, {"type": "anvil_park", "unit_ids": cars, "building_id": bid}]
		elif String(t.def) == SimWorld.Jugg13.HANGAR:
			var walkers := mine(w, units, pf, "jugg13").filter(func(e): return SimWorld.Jugg13.needs(w, e)).map(func(e): return int(e.id))
			cmds = [{"type": "anvil_drop", "unit_ids": full, "building_id": bid}, {"type": "jugg_repair", "unit_ids": walkers, "building_id": bid}]
	cmds = cmds.filter(func(c): return not c.unit_ids.is_empty())
	if cmds.is_empty():
		return false
	var rest := units.duplicate()
	for c in cmds:
		c.issuer = pf
		var why := String(w.preview_command(c))
		if why == "":
			mv.issue(c)
		else:
			mv.g2.flash(why)
		for i in c.unit_ids:
			rest.erase(i)
	if not rest.is_empty():
		mv.issue({"type": "move", "unit_ids": rest, "target": Vector2(t.pos)})
	mv.fx_layer.add_marker(Vector2(t.pos), C_SHIP)
	return true


# ================================================================ alerts
## True when the event is one of ours (hud.gd _on_events).
static func on_event(hud, w, pf: int, ev: Dictionary) -> bool:
	var type := String(ev.get("type", ""))
	if not type.begins_with("Anvil") and not type.begins_with("Jugg"):
		return false
	if int(ev.get("owner", -1)) != pf:
		return true
	var e = w.entities.get(int(ev.get("id", -1)))
	var at = Vector2(e.pos) if e != null else null
	var who := "Anvil %d" % (int(e.anvil13.k) + 1) if e != null and e.has("anvil13") else "Anvil" if e == null else String(Content.unit(e.def).name)
	match type:
		"AnvilDelivered":
			hud._push_alert("%s stands on its pad." % who, HT.GREEN, at)
		"AnvilLowFuel":
			var how: String = "flies home" if String(ev.get("to", "home")) == "home" else "lands on open ground: send a fuel robot or a supply truck"
			hud._push_alert("%s is low on fuel%s and %s." % [who, ", sets its load down" if bool(ev.get("load", false)) else "", how], HT.YELLOW, at)
		"AnvilOrderFailed":
			hud._push_alert("%s: %s" % [who, String(ev.reason)], HT.YELLOW, at)
		"AnvilRepaired":
			hud._push_alert("%s is repaired." % who, HT.GREEN, at)
		"JuggRepaired":
			hud._push_alert("Juggernaut repaired and rearmed.", HT.GREEN, at)
		"JuggHangarLost":
			hud._push_alert("The R&D Hangar is gone: the Juggernaut inside got out, badly damaged.", HT.RED, at)
	return true
