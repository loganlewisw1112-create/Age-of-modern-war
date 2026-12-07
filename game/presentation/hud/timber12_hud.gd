extends RefCounted
## G12 close-out (wood12u): what the player sees of timber (land use on; docs/g12/close12/wood12u.md).
##   Resource bar   "TMB n" beside the other stocks, only for a side that uses timber (hud.gd _refresh).
##   Build card     costs and tooltips come from w.cost_of (timber included); the wood buildings are left off the card
##                  while land use is off (hud.gd). hud_theme.cost_text shows timber as "tb".
##   Wood building  the card title names the driver and the yard worker, the logs on the deck and what the vehicle is
##                  doing; Unassign driver / Unassign yard worker buttons, greyed with the sim's reason when nobody is
##                  there. The vehicle rebuild button is the building's own train button.
##   Right-click    work crews selected + right-click an own finished wood building = assign12 (presentation/view/
##                  g2_input.gd smart calls smart() here). A refusal shows as a flash, like other orders.
##   Info card      the building's and the vehicle's own lines come from Timber12.info (realism_info via Land12.info).
##   Farms (farm12s) the same for the four Human A farm buildings: hidden on the build card with land use off; card
##                  title with workers, speed, stage and bins or crates made; one Unassign button (the last worker);
##                  Work Crews + right-click an own finished farm = assign12 (they fill the places one by one).

const Timber12 = preload("res://sim/systems/timber12.gd")
const Farm12 = preload("res://sim/systems/farm12.gd")   # G12 farms (farm12s): the four Human A farm buildings

const C_TIMBER := Color("c89a5a")
const STATE_WORDS := {"park": "parked", "drive": "driving out", "cut": "cutting", "haul": "hauling logs home",
	"unload": "unloading", "saw": "parked, sawing"}
const ROLE_WORDS := {"driver": "driver", "yard": "yard worker"}


## The timber stock shows in the resource bar.
static func shows(w, pf: int) -> bool:
	return w != null and Timber12.uses_timber(w, pf)


static func bar_text(w, pf: int) -> String:
	return "TMB %d" % Timber12.timber(w, pf)


## A wood building is not offered on the build card while land use is off (the sim refuses it).
static func hide_build(w, def_id: String) -> bool:
	if Farm12.is_farm_building(def_id):
		return w == null or not Farm12.on(w)
	return Timber12.is_wood_building(def_id) and (w == null or not Timber12.on(w))


static func unit_name(w, uid: int) -> String:
	if uid < 0:
		return "none"
	var e = w.entities.get(uid)
	if e == null:
		return "none"
	return "%s %d" % [String(Content.unit(String(e.def)).get("name", e.def)), uid]


static func is_yard(w, b) -> bool:
	return w != null and b is Dictionary and Timber12.on(w) and String(b.get("kind", "")) == "building" \
		and Timber12.is_wood_building(String(b.get("def", ""))) and bool(b.get("built", false)) \
		and not Timber12.yard(w, int(b.id)).is_empty()


## Card title of a finished wood building: who works there, the deck and the vehicle.
static func title(w, b: Dictionary) -> String:
	var nm := String(Content.building(String(b.def)).get("name", b.def)).to_upper()
	var y: Dictionary = Timber12.yard(w, int(b.id))
	if y.is_empty():
		return nm
	var veh := "none, rebuild it here" if int(y.vehicle) < 0 else String(STATE_WORDS.get(String(y.state), String(y.state)))
	var walking := (y.walking as Array).size()
	return "%s   Driver: %s   Yard: %s%s   Logs %d/%d   Vehicle: %s" % [nm, unit_name(w, int(y.driver)),
		unit_name(w, int(y.yard)), ("   %d on the way" % walking) if walking > 0 else "", int(y.logs), int(y.max), veh]


static func is_farm(w, b) -> bool:
	return w != null and b is Dictionary and Farm12.on(w) and String(b.get("kind", "")) == "building" 		and Farm12.is_farm_building(String(b.get("def", ""))) and not Farm12.farm(w, int(b.id)).is_empty()


const FARM_WHY := {"crew": "no workers", "power": "no power", "winter": "winter", "enemy": "enemies close"}
const FARM_STAGE := ["planting", "young", "growing", "harvest"]


## Card title of a finished farm building: workers, speed or why it stopped, the crop stage, bins or crates made.
static func farm_title(w, b: Dictionary) -> String:
	var nm := String(Content.building(String(b.def)).get("name", b.def)).to_upper()
	var fm: Dictionary = Farm12.farm(w, int(b.id))
	if fm.is_empty():
		return nm
	var f: Dictionary = b.f12
	var walking := (fm.walking as Array).size()
	var why := String(FARM_WHY.get(String(fm.why), fm.why))
	if String(fm.why) == "crew" and bool(Farm12.brule(String(b.def)).get("need2", false)) and int(fm.workers) == 1:
		why = "needs 2 workers"   # G12 review (rev12b): the Grow Tower with one worker, same words as Farm12.info
	var state := ("speed %d%%" % int(round(float(fm.sp) * 100.0))) if String(fm.why) == "" else "stopped: " + why
	return "%s   Workers %d/%d%s   %s   %s   %s %d" % [nm, int(fm.workers), int(fm.slots),
		("   %d on the way" % walking) if walking > 0 else "", state, String(FARM_STAGE[int(f.bd[0].stage)]),
		"Bins" if String(b.def) == "a_field_farm" else "Crates", int(fm.made)]


## Adds the Unassign buttons to the card of an own finished wood building (hud.gd _rebuild_card, mode "building").
static func add_card(hud, b: Dictionary) -> void:
	var w = hud._world()
	if int(b.owner) == int(hud._pf()) and is_farm(w, b):
		hud._card_title.text = farm_title(w, b)
		var fcmd := {"type": "unassign12", "issuer": int(hud._pf()), "building_id": int(b.id), "slot": -1}
		var fbtn: Button = hud._card_button("Unassign worker", "steps out", "", "")
		fbtn.name = "F12Unassign"
		fbtn.pressed.connect(hud._issue.bind(fcmd))
		hud._card_buttons.append({"btn": fbtn, "kind": "timber12", "cmd": fcmd, "tip": "The last worker assigned walks out and stands beside the building."})
		return
	if int(b.owner) != int(hud._pf()) or not is_yard(w, b):
		return
	hud._card_title.text = title(w, b)
	for role in ["driver", "yard"]:
		var cmd := {"type": "unassign12", "issuer": int(hud._pf()), "building_id": int(b.id), "role": role}
		var btn: Button = hud._card_button("Unassign " + String(ROLE_WORDS[role]), "steps out", "", "")
		btn.name = "T12Unassign_" + role
		btn.pressed.connect(hud._issue.bind(cmd))
		var tip := "The %s walks out and stands beside the building; the vehicle stays parked." % String(ROLE_WORDS[role])
		hud._card_buttons.append({"btn": btn, "kind": "timber12", "cmd": cmd, "tip": tip})


## Keeps the title of a selected wood building current (hud.gd _update_card_state, mode "building").
static func refresh(hud, b: Dictionary, w) -> void:
	if is_farm(w, b) and int(b.owner) == int(hud._pf()):
		var ft := farm_title(w, b)
		if hud._card_title.text != ft:
			hud._card_title.text = ft
		return
	if is_yard(w, b) and int(b.owner) == int(hud._pf()):
		var t := title(w, b)
		if hud._card_title.text != t:
			hud._card_title.text = t


## Work crews selected + right-click an own wood building: they go to work there (driver first, then yard worker).
## True when the click was used. A refused order flashes the sim's reason; the crews then stay put. On a damaged
## building a refused order falls through, so the crews repair it as on any building.
static func smart(mv, w, pf: int, t, units: Array) -> bool:
	if w == null or t == null or not Timber12.on(w) or String(t.get("kind", "")) != "building" or int(t.owner) != pf:
		return false
	var farm := Farm12.is_farm_building(String(t.def))
	if (not farm and not Timber12.is_wood_building(String(t.def))) or not bool(t.get("built", false)):
		return false   # a foundation: the crews help build it (assist_build)
	var crews: Array = []
	var rest: Array = []
	for id in units:
		var u = w.entities.get(int(id))
		if u != null and (Farm12.is_worker_def(String(u.def)) if farm else Timber12.is_worker_def(String(u.def))):
			crews.append(int(id))
		else:
			rest.append(int(id))
	if crews.is_empty():
		return false
	var cmd := {"type": "assign12", "issuer": pf, "unit_ids": crews, "building_id": int(t.id)}
	var why := String(w.preview_command(cmd))
	if why != "":
		if float(t.get("hp", 0.0)) < float(t.get("max_hp", 0.0)):
			return false
		if mv.get("g2") != null:
			mv.g2.flash(why)
		return true
	mv.issue(cmd)
	if not rest.is_empty():
		mv.issue({"type": "move", "unit_ids": rest, "target": Vector2(t.pos)})
	if mv.get("fx_layer") != null:
		mv.fx_layer.add_marker(Vector2(t.pos), C_TIMBER)
	return true
