extends RefCounted
## G13 slice 4 DEF-05 and DEF-06: how a borer bores and what its parts are worth, on its own card. The Borer page of the bunker card for the one borer
## selected on a floor (four ways to bore, one row for each part: press it and the workshop repairs it first), the four ways on the card of a borer on
## the surface, one line of words for the inspector, and the two alerts. card() is pure and shaped as command_page13's. It never says whether the enemy
## heard the borer: the simulation does not tell its owner.

const RailPage13 = preload("res://presentation/hud/rail_page13.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const BorerParts13 = preload("res://sim/systems/borer_parts13.gd")
const Signature13 = preload("res://sim/systems/signature13.gd")
const PAGE := "borer"
const MODE_KEYS := ["Q", "W", "E", "R"]
const SURFACE_KEYS := ["Z", "X", "C", "V"]   # with Shift, on the card of a borer on the surface: the plain letters belong to the unit orders
const PART_KEYS := ["T", "Y", "U", "I", "O", "J", "K"]
const TIPS := {"silent": "The cutter turns slowly behind closed shutters: hardly heard, very slow. Wraith and Phantom only.",
	"quiet": "Half the speed, and heard from half as far.",
	"normal": "The usual speed and noise.",
	"fast": "Half as fast again, heard from farther away, and it wears the cutter head. It stops by itself when the cutter head is worn."}
const NONE := "Select one borer on a floor of this bunker."


static func has_card(w: SimWorld, unit: Dictionary) -> bool:
	return w != null and not unit.is_empty() and not (BorerParts13.card(w, unit).is_empty() and Signature13.card(w, unit).is_empty())


static func _b(title: String, sub: String, tip: String, extra := {}) -> Dictionary:
	return {"title": title, "sub": sub, "tip": tip}.merged(extra)


static func _tiles(reach: float) -> String:
	return "%s tile%s" % [String.num(reach, 1).trim_suffix(".0"), "" if is_equal_approx(reach, 1.0) else "s"]


## The four ways to bore: what each costs in speed and how far away it is heard.
static func mode_buttons(w: SimWorld, unit: Dictionary) -> Array:
	var out: Array = []
	var can := BorerParts13.bore_error(unit) == ""
	for m in Signature13.card(w, unit).get("modes", []):
		var b := _b("Bore %s" % m.name, "ON" if m.on else "%d %% speed" % int(m.speed) if can else "after the repair", "%s\nSpeed %d %%, heard within %s. Free, at once." % [TIPS[m.mode], int(m.speed), _tiles(float(m.reach))])
		if m.error != "":
			b["why"] = String(m.error)
		else:
			b["cmd"] = {"type": "borer13_mode", "vehicle_id": int(unit.id), "mode": String(m.mode)}
		out.append(b)
	return out


static func _part_buttons(parts: Array, unit: Dictionary) -> Array:
	var out: Array = []
	for i in parts.size():
		var p: Dictionary = parts[i]
		var b := _b("%s %d %%" % [p.name, int(p.percent)], ("waits" if p.hold != "" else "repaired first") if p.next else String(p.state),
			"%sPress it and the Vehicle Workshop repairs this part before the others." % (String(p.effect) + "\n" if p.effect != "" else ""), {"key": PART_KEYS[i] if i < PART_KEYS.size() else ""})
		if p.error != "":
			b["why"] = String(p.error)
		else:
			b["cmd"] = {"type": "borer13_repair", "vehicle_id": int(unit.id), "part": String(p.part)}
		out.append(b)
	return out


## What is wrong and how it bores, worst first; [] for anything but a borer.
static func lines(w: SimWorld, unit: Dictionary) -> Array:
	var out: Array = []
	var s := Signature13.card(w, unit)
	var can := BorerParts13.bore_error(unit) == ""
	for m in s.get("modes", []):
		if m.on:
			out.append(("%s: %s" % ["Boring now" if s.working else "Set to bore", String(m.name).to_lower()]) + (", %d %% speed, heard within %s" % [int(m.speed), _tiles(float(m.reach))] if can else ""))
	var parts := BorerParts13.card(w, unit)
	for state in ["broken", "worn"]:
		for p in parts:
			if p.state == state:
				out.append("%s %s. %s" % [p.name, state, p.effect])
	out.append_array(branch_lines(w, unit))
	if String(s.get("repair", "")) != "":
		out.append(String(s.repair))   # why a workshop leaves it alone now
	if not parts.is_empty() and parts.all(func(p): return p.state in ["whole", "scratched"]):
		out.append("All parts work")
	return out


## G13 slice 7: the borer's branch, the new value and the old one, and why it does not work now; [] without one.
static func branch_lines(w: SimWorld, unit: Dictionary) -> Array:
	if not SimWorld.Design13.on(w):
		return []
	var b: Dictionary = SimWorld.Design13.branch_card(w, unit)
	if b.is_empty():
		return []
	return ["Branch  ·  " + String(b.words)] + ([] if String(b.why) == "" else ["Branch lost for now, the old value counts. " + String(b.why)])


## The card's one word of state: the worst part, else the way it bores.
static func words(w: SimWorld, unit: Dictionary) -> String:
	for state in ["broken", "worn"]:
		for p in BorerParts13.card(w, unit):
			if p.state == state:
				return "%s %s" % [String(p.name).to_lower(), state]
	for m in Signature13.card(w, unit).get("modes", []):
		if m.on:
			return "bores: %s" % String(m.name).to_lower()
	return "all parts work"


static func card(w: SimWorld, unit: Dictionary) -> Dictionary:
	if not has_card(w, unit):
		return {"title": "BORER", "lines": [NONE], "buttons": []}
	var out := mode_buttons(w, unit)
	for i in out.size():
		out[i]["key"] = MODE_KEYS[i]
	return {"title": "BORER  ·  %s" % BorerParts13.name_of(unit), "lines": ["HP %d / %d" % [int(unit.hp), int(unit.max_hp)]] + lines(w, unit),
		"buttons": out + _part_buttons(BorerParts13.card(w, unit), unit)}


# ---------------------------------------------------------------- on screen
## The one borer among `units`, or {}.
static func _one(w: SimWorld, units: Array) -> Dictionary:
	return units[0] if units.size() == 1 and has_card(w, units[0]) else {}


static func sig(w: SimWorld, units: Array) -> String:
	if w == null:
		return ""
	var c := card(w, _one(w, units))
	return RailPage13.card_sig(c) + str((c.buttons as Array).map(func(b): return b.get("why", "")))


## What changes the Borer button on the floor card.
static func floor_sig(w: SimWorld, units: Array) -> String:
	if w == null:
		return ""
	var unit := _one(w, units)
	return "" if unit.is_empty() else "|bo" + words(w, unit)


static func build(hud) -> void:
	var c := card(hud._world(), _one(hud._world(), hud.bunker.selected_units()))
	hud._card_title.text = String(c.title)
	_put(hud, c.buttons)
	FreightPage13._btn(hud, "Back", "L", "L", "The floor's own card.", func(): hud.bunker.set_page(hud, "floor"))


static func _put(hud, list: Array) -> void:
	for b in list:
		var key := String(b.get("key", ""))
		FreightPage13._btn(hud, String(b.title), key.replace("SHIFT+", "Sh+"), key, String(b.tip), func(): FreightPage13._refresh(hud), b.get("cmd", {}), String(b.get("why", "")), "", String(b.sub))


static func inspect(hud, w: SimWorld) -> bool:
	if not hud.bunker.active or String(hud.bunker.page) != PAGE:
		return false
	var c := card(w, _one(w, hud.bunker.selected_units()))
	var parts: PackedStringArray = String(c.title).split("  ·  ")
	hud._insp_name.text = parts[1] if parts.size() > 1 else "Borer"
	var unit := _one(w, hud.bunker.selected_units())
	hud._insp_icon.texture = load("res://presentation/art/art_catalog.gd").icon_of(unit) if not unit.is_empty() else null   # G13 slice 7: it kept the picture of the last thing selected
	hud._insp_info.text = "\n".join(c.lines)
	hud._insp_hp.visible = false
	return true


## The floor card's button while one borer is selected.
static func add_floor_button(hud) -> void:
	var w: SimWorld = hud._world()
	var unit := _one(w, hud.bunker.selected_units())
	if not unit.is_empty():
		FreightPage13._btn(hud, "Borer", "Sh+T", "SHIFT+T", "How it bores and how loud, what each of its parts is worth, and which one the workshop repairs first.",
			func(): hud.bunker.set_page(hud, PAGE), {}, "", "", words(w, unit))


## The card of a borer on the surface: the four ways to bore.
static func add_surface_buttons(hud, ids: Array) -> void:
	var w: SimWorld = hud._world()
	if w != null and ids.size() == 1 and int(w.entities.get(int(ids[0]), {}).get("owner", -1)) == hud._pf() and has_card(w, w.entities[int(ids[0])]):
		var list := mode_buttons(w, w.entities[int(ids[0])])
		for i in list.size():
			list[i]["key"] = "SHIFT+" + String(SURFACE_KEYS[i])
		_put(hud, list)


static func surface_sig(w: SimWorld, ents: Array) -> String:
	var unit := _one(w, ents)
	return "" if unit.is_empty() else "|bo" + BorerParts13.bore_error(unit) + str(Signature13.card(w, unit).get("modes", []).map(func(m): return [m.on, m.speed, m.error]))   # a cutter that goes from worn to broken keeps its speed


## The inspector's words for one borer, "" for anything else and for another side's.
static func insp_words(w: SimWorld, unit: Dictionary, fid: int) -> String:
	return "\n" + "\n".join(lines(w, unit)) if int(unit.get("owner", -1)) == fid and has_card(w, unit) else ""


# ---------------------------------------------------------------- alerts
## In NetworkPage13.alert's shape: one line for each borer, replaced by its next one.
static func alert(ev: Dictionary, fid: int) -> Dictionary:
	if not (ev.get("owners", []) as Array).has(fid):
		return {}
	var text := ""
	match String(ev.type):
		"Borer13PartBroken":
			text = "%s: its %s %s broken. %s" % [ev.name, ev.part_name, "are" if String(ev.part) == "sensors" else "is", ev.effect]
		"Borer13Eased":
			text = "%s: %s" % [ev.name, String(ev.reason).left(1).to_lower() + String(ev.reason).substr(1)]
	return {} if text == "" else {"key": "borer:%d" % int(ev.unit_id), "text": text, "color": "red" if String(ev.type) == "Borer13PartBroken" else "yellow",
		"building_id": int(ev.get("building_id", -1)), "floor_id": int(ev.get("floor_id", -1))}
