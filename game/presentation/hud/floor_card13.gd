extends RefCounted
## G13 slice 2: the full-floor part of the floor card. hud.gd calls `build(hud, e, floor)` once; the Stock, carrier and upgrade buttons are
## FreightPage13's. WP11b: the Back Rooms / Hall button (SHIFT+R, D14: changes UnderFloorView.view_mode only, no sim command) and the inspect lines
## of a full floor, an upgrading floor and a carrier (bunker_hud.gd calls `floor_lines`, `carrier_line`, `queue_line`). Every number comes from the sim's constants.

const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const FFV = preload("res://presentation/view/full_floor_view13.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")

const KEY := "SHIFT+R"
const WAIT_FIT := "The rooms behind the walls are drawn once the fit-out is done."


## Shown on a full floor, or one being upgraded (D14).
static func has_rooms_button(floor: Dictionary) -> bool:
	var room: Dictionary = floor.get("room", {})
	return (room.has("full13") or room.has("up13")) and String(room.get("full13", "")) != "hub"   # slice 4: a hub has no back rooms


## B-145: during an upgrade the button works once the stage art is drawn, so the stage's back rooms can be looked at; otherwise only on a finished floor.
static func rooms_enabled(floor: Dictionary) -> bool:
	return (floor.get("room", {}) as Dictionary).has("full13") or FFV.stage_art(floor, "hall") != ""


static func rooms_title(view_mode: String, strip := false) -> String:
	return {"rooms": "Back Rooms", "strip": "Add-on Labs"}.get(next_mode(view_mode, strip), "Hall")


static func rooms_tip(view_mode: String, strip := false) -> String:
	return {"rooms": "Show the rooms behind the walls.", "strip": "Show the tunnel and the add-on labs. Drag, the arrow keys or the edge of the screen move along it."}.get(
		next_mode(view_mode, strip), "Back to the hall.")


## Slice 6: the modes in the order of the button: hall, back rooms, on a lab floor its strip, hall again.
static func next_mode(view_mode: String, strip := false) -> String:
	return "rooms" if view_mode == "hall" else "strip" if view_mode == "rooms" and strip else "hall"


## True on a lab floor whose strip can be shown.
static func has_strip(w: SimWorld, fid: int, floor: Dictionary) -> bool:
	return w != null and Lab13.on(w) and not Lab13.strip(w, fid, int(floor.get("id", -1))).is_empty()


## The view's mode ("hall" for anything without one).
static func mode_of(fv) -> String:
	var m = fv.get("view_mode") if fv != null else null
	return "hall" if m == null else String(m)


static func build(hud, _e: Dictionary, floor: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if w == null or not Network13.plays(w, hud._pf()) or not has_rooms_button(floor):
		return
	var fv = hud.bunker.floor_view() if hud.bunker.active else null
	var mode := mode_of(fv)
	var finished: bool = rooms_enabled(floor)
	var strip := has_strip(w, hud._pf(), floor)
	FreightPage13._btn(hud, rooms_title(mode, strip), "Sh+R", KEY, rooms_tip(mode, strip), func():
		if fv != null and fv.get("view_mode") != null:   # a view without the mode (a test stub) has nothing to switch
			fv.view_mode = next_mode(mode_of(fv), strip)
		FreightPage13._refresh(hud), {}, "" if finished else WAIT_FIT)


## Inspector lines of the viewed floor when it is a full floor or being upgraded; [] for a G12 floor or with G13 off.
static func floor_lines(w: SimWorld, e: Dictionary, floor: Dictionary) -> Array:
	var out: Array = []
	if w == null or not Network13.plays(w, int(e.get("owner", -1))):
		return out
	var room: Dictionary = floor.get("room", {})
	var type := String(room.get("full13", ""))
	if type != "":
		var name := String(FloorTypes13.TYPES[type].get("name", type)) if FloorTypes13.TYPES.has(type) else type
		var state := FullFloor13.look_state(floor, w, e)
		var words := state_words(state)
		if state == "running" and not bool(room.get("enabled", true)):
			words = "disabled"   # B-230: the G12 module flag, said in the same words as the status line
		out.append("Full %s  ·  %s" % [name, words])
		if type == "workshop":
			var waiting := (room.get("queue13", []) as Array).size()
			out.append("%d repair bays  ·  repairs at %d %%%s" % [FullFloor13.bays(floor), FullFloor13.repair_mult(floor), "  ·  %d waiting" % waiting if waiting > 0 else ""])
			var refits: String = load("res://presentation/hud/refit_page13.gd").floor_line(w, e, floor)   # G13 slice 7
			if refits != "":
				out.append(refits)
		elif type == "storage":
			out.append("Holds up to %d of each good" % Stock13.CAP_FULL)
		var rooms := room_count(type)
		if rooms > 0:
			out.append("%d back rooms  ·  %s shows them" % [rooms, KEY.replace("SHIFT+", "Shift+")])
	var up: Dictionary = room.get("up13", {})
	if not up.is_empty():
		var phase := FullFloor13.stage_name(floor)
		out.append("Upgrade to a full %s: %s %d %%%s" % [String((FloorTypes13.TYPES.get(String(up.get("type", "")), {}) as Dictionary).get("name", up.get("type", ""))), "digging the back rooms" if phase == "dig" else "fitting it out",
			FullFloor13.progress(floor), "  ·  " + String(up.reason) if String(up.get("reason", "")) != "" else ""])
	return out


## B-339: the rooms behind the walls of a full floor type, without the corridors and tunnels that lead to them (FloorTypes13 lists both).
static func room_count(type: String) -> int:
	return (FloorTypes13.TYPES.get(type, {}).get("back_rooms", []) as Array).filter(func(r): return not is_passage(String(r.name))).size()


static func is_passage(name: String) -> bool:
	return name.ends_with("corridor") or name.ends_with("tunnel")


static func state_words(state: String) -> String:
	match state:
		"emergency":
			return "emergency (raid or repairs under way)"
		"shutdown":
			return "shut down"
	return "running"


## Goods or a vehicle on the carrier `unit`.
static func carries(unit: Dictionary) -> bool:
	return Trips13.is_carrier(unit) and not (Trips13.goods_of(unit).is_empty() and Trips13.passenger_of(unit).is_empty())


## "Dray · 6 pallets fuel · to Bunker 2 · <reason>" / "Dray · carrying MB APC" (D14); "" for a unit that is not a carrier.
static func carrier_line(w: SimWorld, unit: Dictionary) -> String:
	if w == null or not Trips13.is_carrier(unit):
		return ""
	var name := String(Content.unit(String(unit.def)).get("name", unit.def))
	var parts: Array = [name]
	var passenger := Trips13.passenger_of(unit)
	if not passenger.is_empty():
		parts.append("carrying %s" % String(Content.unit(String(passenger.def)).get("name", passenger.def)))
	var goods := Trips13.goods_of(unit)
	if not goods.is_empty():
		var keys: Array = goods.keys()
		keys.sort()
		parts.append(", ".join(keys.map(func(k): return "%d %s" % [int(goods[k]), String(k).replace("_", " ")])))
	var trip := Network13.trip_of(w, int(unit.id))
	if not trip.is_empty():
		parts.append("to %s" % Network13.bunker_name(w, int(trip.get("to", -1))))   # B-256: the trip's reason is on the activity line above, once
	return "  ·  ".join(parts)


## The repair queue line of a vehicle waiting for a bay ("" when it is not queued).
static func queue_line(floors: Array, unit_id: int) -> String:
	for floor in floors:
		var t := FullFloor13.queue_text(floor, unit_id)
		if t != "":
			return t
	return ""
