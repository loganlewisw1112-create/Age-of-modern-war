extends RefCounted
## Air (owner: AIRSYS). CONTRACTS_G5 sections 3.2, 3.6, 4, 5, 6, 7. Commands: sortie, rebase, land_at, take_off.
## Flight model for G5 aircraft (unit defs with `aircraft`: jet | heli | vtol | micro). Ground nav is never
## used for take-off / landing: Air pins and moves aircraft itself in every controlled phase (Movement
## only flies an aircraft in the free "air" phase, as for any air-class unit).
## Phases (w.sys_state.air.flights[id].phase):
##   parked   on the ground at its home hangar / pad (rotorcraft: also "landed" anywhere)
##   taxi     jet: hangar -> strip lane (t)          hold   jet: waits for a free strip ("hold short")
##   roll     jet: along the strip axis (t, strip busy)
##   air      airborne, free (Movement may fly it; idle jets loiter: they cannot hover)
##   sortie   jet: flying to its strike point        ret    flying back to its field / a pad
##   holding  jet: circling the field, queued in holding[field] (lowest fuel lands first, ties by id)
##   approach jet: on the strip axis (t, strip busy) taxi_in  jet: strip -> hangar (t)
##   landed   rotorcraft on open ground or a pad / service point
## State (saved, hashed): w.sys_state.air = {flights: {id: {phase, field, strip, t, ...}}, holding:
##   {field_id: [ids]}, ver}. Extra flight keys: mission {target_id, area, pos}, goal, land_cell, dest,
##   loiter, ang, svc (service progress 0..1), mt (micro-drone timer).
## G5 entity fields (AIRSYS, saved): unit.air_landed (bool), unit.air_home (home hangar / pad field id),
##   unit.air_slot, unit.air_at (building the aircraft is parked / landed at, -1 none), unit.air_life (s,
##   micro drones), unit.air_parent (micro drone -> carrier id).
## Created lazily (no aircraft = no sys_state.air: G4 hashes unchanged). Iteration: ascending ids.
## No randomness. Does not preload combat.gd or transport.gd (both may preload this file).

const Airfield = preload("res://sim/systems/airfield.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Damage = preload("res://sim/systems/damage.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")
const Construction = preload("res://sim/systems/construction.gd")
const HotState = preload("res://sim/hot_state.gd")  # core.hot_writer_rule: touch after direct dict writes
const Pads71 = preload("res://sim/systems/pads71.gd")  # AIRFIX71 (G7.1 A1): the shared home-pad registry
const STRIP_FIELDS71 := ["airfield", "airstrip", "rail", "forward_strip", "carrier"]   # pads on a strip field are not helipads

const GROUND := ["parked", "landed", "taxi", "hold", "taxi_in"]
const NO_LAND_TERRAIN := [3, 4, 5, 7, 8, 9, 10, 12]   # forest, water, bridge, ridge, building, shallow, deep, cliff


static func rf(key: String, dflt: float) -> float:
	return Airfield.rf(key, dflt)


static func adef(e) -> Dictionary:
	return Content.unit(String(e.def)) if e != null else {}


static func is_aircraft(e) -> bool:
	return e != null and e.kind == "unit" and adef(e).has("aircraft")


static func is_jet(e) -> bool:
	return String(adef(e).get("aircraft", "")) == "jet"


# ================================================================ state
static func _st(w: SimWorld) -> Dictionary:
	if not w.sys_state.has("air"):
		w.sys_state["air"] = {"flights": {}, "holding": {}, "ver": 1}
	return w.sys_state.air


static func flights(w: SimWorld) -> Dictionary:
	var s = w.sys_state.get("air")
	return s.flights if s != null else {}


static func flight(w: SimWorld, id: int) -> Dictionary:
	return flights(w).get(id, {})


static func phase(w: SimWorld, id: int) -> String:
	return String(flight(w, id).get("phase", ""))


static func _sorted(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k


# ================================================================ public rules (CONTRACTS_G5 section 5)
## Targeting rule (wired into combat by CORE10K). weapon = weapon def or combat stats dict.
## Non-air target: anything but `air_only` weapons. Landed aircraft: anything. air_high: anti_air_high, or
## anti_air with a class other than small_arms. air / air_low: anti_air or anti_air_low.
static func can_target(weapon: Dictionary, target: Dictionary) -> bool:
	var t_air := false
	var mc := ""
	if target.get("kind", "") == "unit":
		var d := Content.unit(String(target.get("def", "")))
		mc = String(d.get("move_class", ""))
		t_air = bool(d.get("is_air", false)) or mc.begins_with("air")
		mc = String(target.get("band13", mc))   # G13 slice 5: the height an aircraft of the air wing flies at now
	if not t_air:
		return not bool(weapon.get("air_only", false))
	if bool(target.get("air_landed", false)):
		return true
	var aa := bool(weapon.get("anti_air", weapon.get("aa", false)))
	if mc == "air_high":   # only real AA reaches jets: anti_air_high, or a non-small-arms anti_air weapon
		var cls := String(weapon.get("class", weapon.get("cls", "")))
		var hi := bool(weapon.get("anti_air_high", weapon.get("aah", weapon.get("aa_high", false))))
		return hi or (aa and cls != "small_arms")
	var lo := aa or bool(weapon.get("anti_air_low", weapon.get("aal", weapon.get("aa_low", false))))
	if mc == "air_mid" and String(weapon.get("class", weapon.get("cls", ""))) == "small_arms":
		return false   # G13 slice 5: the middle band is above rifle fire
	if bool(Content.unit(String(target.get("def", ""))).get("launched_drone", false)):   # UNITS5 CR: launched drones
		return lo or bool(weapon.get("anti_drone", false))
	return lo


## True when e is on the ground: any non-aircraft, or an aircraft landed / parked.
static func is_landed(e: Dictionary) -> bool:
	if e.get("kind", "") != "unit":
		return true
	var d := Content.unit(String(e.get("def", "")))
	if not (bool(d.get("is_air", false)) or String(d.get("move_class", "")).begins_with("air")):
		return true
	return bool(e.get("air_landed", false))


## Off-field landing-zone check (CONTRACTS_G5 section 7, owner note): the clear square of def.lz_size
## (helicopters / lifters 2, heavy-lift / VTOLs 3) around cell: every cell in bounds, open flat dry terrain
## (no forest / water / shallow / deep / ridge / cliff / building terrain), no building footprint and no
## landed aircraft. Square offsets: -(n/2) .. n-1-(n/2). Jets never land off-field. Own pads are landed
## on through land_at on the pad (or rebase), not through this check.
const LZ_REASON := "Not enough open ground to land."


static func lz_size(def: Dictionary) -> int:
	return maxi(1, int(def.get("lz_size", 2)))


static func landing_ok(w: SimWorld, cell: Vector2i, def: Dictionary, ignore_id: int = -1) -> bool:
	if String(def.get("aircraft", "heli")) == "jet":
		return false
	var n := lz_size(def)
	var lo := -(n / 2)
	var cells := {}
	for dy in range(lo, lo + n):
		for dx in range(lo, lo + n):
			var c := cell + Vector2i(dx, dy)
			if not w.in_bounds(c) or NO_LAND_TERRAIN.has(w.terrain_at(c)) or (Construction.building_at_cell(w, c) and vtol_pad_at(w, c) < 0):
				return false   # VTOL8: the flat dropship landing pad (content vtol_pad) is a landing zone, not an obstacle
			cells[c] = true
	for fid in _sorted(flights(w)):
		var o = w.entities.get(int(fid))
		if o != null and int(o.id) != ignore_id and bool(o.get("air_landed", false)) and cells.has(w.cell_of(o.pos)):
			return false
	return true


# ================================================================ VTOL8 (13.9c-42): regular dropship landing sites
## The regular (non counter-nanite) VTOL dropship lands only on open ground that fits its lz square or on a dropship
## landing pad (a building with content `vtol_pad`, e.g. a_g7_vtol_pad 6x6); never on a 2x2 helicopter helipad
## (Airfield.pad_fits). A land order anywhere else redirects to the nearest valid spot (landing_spot). The stealth
## dropship (cn_dropship) keeps its own facility-helipad rules; every other aircraft is unchanged.
const SPOT_R := 12          # open-ground search radius (tiles) around a refused landing cell
const SPOT_PAD_R := 24.0    # a dropship pad this close to the clicked cell is a candidate too


static func regular_dropship(def: Dictionary) -> bool:
	return String(def.get("aircraft", "")) == "vtol" and not bool(def.get("cn_dropship", false))


## [{id, owner, r: Rect2i}] of every live dropship landing pad (runtime cache, rebuilt like Construction occupancy).
static func _vtol_pads(w: SimWorld) -> Array:
	var key := [w.tick, int(w.next_id), w.entities.size()]
	var c = w.cache.get("vtol_pads")
	if c != null and c.key == key:
		return c.pads
	var out := []
	for b in SimIndex.of_test(w, "vtol_pad", func(d): return bool(Content.building(d).get("vtol_pad", false))):
		if SimIndex.alive(w, b):
			out.append({"id": int(b.id), "owner": int(b.owner), "r": Rect2i(Vector2i(b.cell), Vector2i(int(b.size), int(b.size)))})
	w.cache["vtol_pads"] = {"key": key, "pads": out}
	return out


## Id of the dropship landing pad covering cell (fid >= 0: owned by fid), or -1.
static func vtol_pad_at(w: SimWorld, cell: Vector2i, fid: int = -1) -> int:
	for p in _vtol_pads(w):
		if (p.r as Rect2i).has_point(cell) and (fid < 0 or int(p.owner) == fid):
			return int(p.id)
	return -1


## Landing cell of pad pid: its centre (the craft pivot sits on the pad centre, art.dropship_sizes).
static func pad_cell(w: SimWorld, pid: int) -> Vector2i:
	return w.cell_of(Vector2(w.entities[pid].pos))


## Where regular dropship e lands when ordered to land at cell: the pad centre when cell is on a dropship pad, cell
## itself when it is valid open ground, else the nearest valid open ground (within SPOT_R) or free dropship pad
## (within SPOT_PAD_R), whichever is closer. Vector2i(-1, -1) = nowhere.
static func landing_spot(w: SimWorld, e: Dictionary, cell: Vector2i) -> Vector2i:
	var d := adef(e)
	var id := int(e.id)
	var pid := vtol_pad_at(w, cell)
	if pid >= 0 and landing_ok(w, pad_cell(w, pid), d, id):
		return pad_cell(w, pid)
	if pid < 0 and landing_ok(w, cell, d, id):
		return cell
	var best := Vector2i(-1, -1)
	var bd := INF
	for p in _vtol_pads(w):
		if int(p.owner) != int(e.owner):
			continue
		var pc := pad_cell(w, int(p.id))
		var dd := Vector2(pc).distance_to(Vector2(cell))
		if dd <= SPOT_PAD_R and dd < bd and landing_ok(w, pc, d, id):
			bd = dd
			best = pc
	for r in range(1, SPOT_R + 1):
		if float(r) > bd:
			break
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := cell + Vector2i(dx, dy)
				var dd := Vector2(c).distance_to(Vector2(cell))
				if dd < bd and vtol_pad_at(w, c) < 0 and landing_ok(w, c, d, id):
					bd = dd
					best = c
	return best


## 13.9c-45: pad field rotorcraft e returns to on its own (dry / low fuel / no destination): its own home pad while it
## has a free slot (or holds e), else the nearest free pad that fits it. {bid, slot} or {}.
static func _return_pad(w: SimWorld, e: Dictionary) -> Dictionary:
	var home := int(e.get("air_home", -1))
	var hb = w.entities.get(home)
	var fr := Airfield.field(w, home)
	if hb != null and not fr.is_empty() and bool(hb.get("built", true)) and Airfield.pad_fits(w, home, adef(e)):
		for i in (fr.pads as Array).size():
			if int(fr.pads[i].landed) < 0 or int(fr.pads[i].landed) == int(e.id):
				return {"bid": home, "slot": i}
	return Airfield.free_pad_near(w, int(e.owner), Vector2(e.pos), adef(e))


## Free own dropship landing pad for e: its own pad (e.vpad, the pad it was based on) when free, else the nearest
## free one to pos: its landing cell, or Vector2i(-1, -1).
static func _free_vtol_pad_near(w: SimWorld, e: Dictionary, pos: Vector2) -> Vector2i:
	var own := int(e.get("vpad", -1))
	if w.entities.has(own) and vtol_pad_at(w, pad_cell(w, own)) == own and landing_ok(w, pad_cell(w, own), adef(e), int(e.id)):
		return pad_cell(w, own)
	var best := Vector2i(-1, -1)
	var bd := INF
	for p in _vtol_pads(w):
		if int(p.owner) != int(e.owner):
			continue
		var pc := pad_cell(w, int(p.id))
		var dd := Vector2(pc).distance_to(pos)
		if dd < bd and landing_ok(w, pc, adef(e), int(e.id)):
			bd = dd
			best = pc
	return best


## Own pad field whose footprint contains cell (land_at onto a pad = land on that pad), or -1. def: only pads that
## fit it (VTOL8: a regular dropship never takes a 2x2 helipad).
static func _own_pad_at(w: SimWorld, fid: int, cell: Vector2i, def: Dictionary = {}) -> int:
	for fb in _sorted(Airfield.fields(w)):
		var b = w.entities.get(int(fb))
		if b == null or int(b.owner) != fid or not bool(b.get("built", true)) or (Airfield.field(w, int(fb)).pads as Array).is_empty():
			continue
		if not def.is_empty() and not Airfield.pad_fits(w, int(fb), def):
			continue
		var o: Vector2i = b.cell
		if cell.x >= o.x and cell.y >= o.y and cell.x < o.x + int(b.size) and cell.y < o.y + int(b.size):
			return int(fb)
	return -1


# ================================================================ commands
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	var air := []
	for raw in cmd.get("unit_ids", []):
		var e = w.entities.get(int(raw))
		if is_aircraft(e) and String(adef(e).aircraft) != "micro":
			air.append(e)
	if air.is_empty():
		return "Select aircraft."
	if String(cmd.type) == "air_patrol":   # AIRFIX71 A2: {points: [[x, y], ...] (>= 2), min_on_station (optional)}
		var pts: Array = cmd.get("points", [])
		if pts.size() < 2:
			return "Draw at least two patrol points."
		for q in pts:
			if typeof(q) != TYPE_ARRAY or (q as Array).size() < 2 or not w.in_bounds(w.cell_of(Vector2(float(q[0]), float(q[1])))):
				return "A patrol point is outside the map."
		for e in air:
			if not is_jet(e):
				return ""
		return "Only helicopters and VTOLs fly patrol routes."
	match String(cmd.type):
		"sortie":
			if cmd.has("target_id"):
				var t = w.entities.get(int(cmd.target_id))
				if t == null or not w.is_enemy(int(cmd.issuer), int(t.owner)):
					return "Pick an enemy target."
			elif cmd.has("area"):
				var a: Array = cmd.area
				if a.size() < 2 or not w.in_bounds(w.cell_of(Vector2(float(a[0]), float(a[1])))):
					return "The strike area is outside the map."
			else:
				return "Pick a target or an area."
			for e in air:
				if adef(e).has("payload") and int(e.get("ammo", 1)) > 0:
					return ""
			return "These aircraft cannot fly a strike sortie."
		"rebase":
			var bid := int(cmd.building_id)
			var free := Airfield.free_slots(w, bid)
			for e in air:
				var hc := String(adef(e).get("hangar", ""))
				var home := int(e.get("air_home", -1))
				if hc == "pad" and home != bid and Airfield.homes_free(w, bid, String(e.def)) <= 0:
					continue   # HELI12: a pad is home only to craft that fit on it beside the craft homed there
				if home == bid or Airfield.field_of(w, home) == bid or int(free.get(hc, 0)) > 0 or (hc == "light" and int(free.heavy) > 0) or (hc == "bay" and int(free.light) + int(free.heavy) > 0):
					return ""
			return "No free hangar or pad there."
		"land_at":
			var c = cmd.get("cell")
			if typeof(c) != TYPE_VECTOR2I and typeof(c) != TYPE_ARRAY and typeof(c) != TYPE_VECTOR2:
				return "Pick a landing spot."
			var cell := _cell_arg(c)
			for e in air:
				if is_jet(e):
					continue
				if regular_dropship(adef(e)):   # VTOL8: open ground or its big pad, redirected when needed
					if landing_spot(w, e, cell).x >= 0:
						return ""
					return LZ_REASON
				if landing_ok(w, cell, adef(e)) or _own_pad_at(w, int(cmd.issuer), cell) >= 0:
					return ""
				return LZ_REASON
			return "Jets can only land at an airfield."
		"take_off":
			for e in air:
				if bool(e.get("air_landed", false)):
					return ""
			return "Already airborne."
	return "Unknown air command."


static func _cell_arg(c) -> Vector2i:
	if typeof(c) == TYPE_VECTOR2I:
		return c
	if typeof(c) == TYPE_VECTOR2:
		return Vector2i(floori(c.x), floori(c.y))
	return Vector2i(int(c[0]), int(c[1]))


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	scan_new(w)
	var ids := []
	for raw in cmd.get("unit_ids", []):
		if not ids.has(int(raw)):
			ids.append(int(raw))
	ids.sort()
	if String(cmd.type) == "air_patrol":
		_apply_patrol71(w, cmd, ids)
		return
	for id in ids:
		var e = w.entities.get(id)
		if not is_aircraft(e) or String(adef(e).aircraft) == "micro":
			continue
		var f := _ensure(w, e)
		match String(cmd.type):
			"sortie":
				if not adef(e).has("payload") or int(e.get("ammo", 1)) <= 0:
					continue
				var m := {}
				if cmd.has("target_id"):
					var t = w.entities.get(int(cmd.target_id))
					m.target_id = int(cmd.target_id)
					m.pos = Vector2(t.pos) if t != null else Vector2(e.pos)
				else:
					var a: Array = cmd.area
					m.target_id = -1
					m.pos = Vector2(float(a[0]), float(a[1]))
				f.mission = m
				_drop12(f)   # smallfix12: a new order ends the wait for its pad
				_depart(w, e, f)
			"rebase":
				var bid := int(cmd.building_id)
				var old := int(e.get("air_home", -1))
				if old != bid and Airfield.field_of(w, old) != bid:
					if old >= 0:
						Airfield.release_home(w, id, old)
					var b = w.entities.get(bid)
					if Airfield.bind_home(w, e, Vector2(b.pos), INF, bid) < 0:
						if old >= 0:
							Airfield.bind_home(w, e, Vector2(e.pos), INF, old)
						continue
				f.field = Airfield.field_of(w, int(e.air_home))
				if Pads71.home(w, id) != "" and Pads71.home(w, id) != "af:%d" % int(e.air_home):
					Pads71.set_home(w, id, "")
				_go_home(w, e, f)
			"land_at":
				if is_jet(e):
					continue
				var cell := _cell_arg(cmd.cell)
				var rd := regular_dropship(adef(e))
				if rd:   # VTOL8: never a small helipad; a refused spot redirects to open ground or the big pad
					cell = landing_spot(w, e, cell)
					if cell.x < 0:
						continue
				var pad := -1 if rd else _own_pad_at(w, int(e.owner), cell)
				if pad >= 0:
					if GROUND.has(String(f.phase)):
						_lift(w, e, f)
					_drop12(f)   # smallfix12: the player's landing order ends the wait for its home pad
					f.erase("land_cell")
					f.dest = pad
					f.phase = "ret"
					e.order = {"type": "move", "target": Vector2(w.entities[pad].pos)}
					Movement.order_path(w, e, w.entities[pad].pos)
					HotState.touch(w, id)
					continue
				if not rd and not landing_ok(w, cell, adef(e)):
					continue
				f.land_cell = cell
				f.erase("dest")
				_drop12(f)   # smallfix12: the player's landing order ends the wait for its home pad
				if bool(e.get("air_landed", false)):
					_lift(w, e, f)
				var goal := Vector2(cell) + Vector2(0.5, 0.5)
				e.order = {"type": "move", "target": goal}
				Movement.order_path(w, e, goal)
			"take_off":
				f.erase("land_cell")
				_drop12(f)
				_depart(w, e, f)
		HotState.touch(w, id)


## Flight record for aircraft e (created on first use).
static func _ensure(w: SimWorld, e: Dictionary) -> Dictionary:
	var fl: Dictionary = _st(w).flights
	var id := int(e.id)
	if not fl.has(id):
		fl[id] = {"phase": "air" if not bool(e.get("air_landed", false)) else "landed", "field": -1, "strip": -1, "t": 0.0}
	return fl[id]


## Leave the ground (or turn an airborne jet onto its mission).
static func _depart(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	var ph := String(f.phase)
	if not is_jet(e):
		if GROUND.has(ph):
			_lift(w, e, f)
		return
	match ph:
		"parked", "landed":
			var fb := Airfield.field_of(w, int(e.get("air_at", e.get("air_home", -1))))
			if fb < 0 or Airfield.open_strips(w, fb) <= 0 or not Airfield.usable(w, fb):
				w.emit("TakeoffBlocked", {"id": int(e.id), "reason": "no_open_strip", "owner": int(e.owner)})
				return
			f.field = fb
			f.phase = "taxi"
			f.t = rf("taxi_s", 3.0)
			f.from = Vector2(e.pos)
			w.emit("AircraftTaxi", {"id": int(e.id), "field": fb, "owner": int(e.owner)})
		"holding", "ret", "air":
			_leave_holding(w, int(e.id))
			if f.has("mission"):
				f.phase = "sortie"
				Movement.stop_path(e)


## smallfix12: craft e, on its way to open ground beside its home pad, found its landing cell taken (two craft that
## gave up on one pad pick the same nearest cell). It flies to the next open cell beside the pad instead of hovering
## there with no order. False when there is none.
static func _reland12(w: SimWorld, e: Dictionary, f: Dictionary, d: Dictionary) -> bool:
	var key := String(f.pad12)
	if not Pads71.alive(w, key):
		return false
	var c := _ground71(w, e, Pads71.pos_of(w, key))
	if c == Vector2i(f.land_cell) or not landing_ok(w, c, d, int(e.id)):
		return false
	f.land_cell = c
	var g := Vector2(c) + Vector2(0.5, 0.5)
	e.order = {"type": "move", "target": g}
	Movement.order_path(w, e, g)
	return true


## smallfix12: craft e no longer waits for its home pad (a new order): no hop back, no service from beside the pad.
static func _drop12(f: Dictionary) -> void:
	f.erase("pad12")
	f.erase("beside71")


static func _lift(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	f.erase("beside71")   # fix12: no longer standing beside its pad
	f.erase("pad12")   # small12z: nor waiting there for its pad
	f.erase("spot12")   # HELI12: off its landing spot
	e.air_landed = false
	e.air_at = -1
	f.phase = "air"
	f.t = 0.0
	w.emit("AircraftTookOff", {"id": int(e.id), "owner": int(e.owner)})


## Head back to the home field (jets) or the home / nearest free pad (rotorcraft).
static func _go_home(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	if is_jet(e):
		if GROUND.has(String(f.phase)):
			f.next = "ret"
			_depart(w, e, f)
		else:
			f.erase("mission")
			f.phase = "ret"
			Movement.stop_path(e)
		return
	rtb71(w, e, f)   # AIRFIX71 (G7.1 A1): the shared return path (was: fly to the home building centre)


static func _leave_holding(w: SimWorld, id: int) -> void:
	var hold: Dictionary = _st(w).holding
	for k in _sorted(hold):
		(hold[k] as Array).erase(id)
		if (hold[k] as Array).is_empty():
			hold.erase(k)


# ================================================================ registration
## Registers aircraft created since the last scan (only new ids). Production-built aircraft bind to the
## nearest free home slot of their class around the producer and start parked there.
static func scan_new(w: SimWorld) -> void:
	Airfield.scan_new(w)
	var from := int(w.cache.get("air_next", 1))
	if from >= w.next_id:
		return
	var prod := {}
	for ev in w.events:
		if String(ev.type) == "ProductionCompleted":
			for uid in ev.get("unit_ids", []):
				prod[int(uid)] = int(ev.building_id)
	for id in range(from, w.next_id):
		var e = w.entities.get(id)
		if is_aircraft(e) and not flights(w).has(id):
			_register(w, e, int(prod.get(id, -1)))
	w.cache["air_next"] = w.next_id


static func _register(w: SimWorld, e: Dictionary, producer: int) -> void:
	var d := adef(e)
	var f := {"phase": "air", "field": -1, "strip": -1, "t": 0.0}
	_st(w).flights[int(e.id)] = f
	e.air_landed = false
	e.air_at = -1
	if String(d.aircraft) == "micro":
		e.air_life = float(d.get("life_s", 30.0))
		return
	var near: Vector2 = e.pos
	var pb = w.entities.get(producer)
	if pb != null:
		near = pb.pos
	var home := Airfield.bind_home(w, e, near, 16.0 if pb != null else 8.0)
	if home < 0:
		e.air_home = -1
		return
	# HELI12: bind_home gives a pad slot only when the craft fits beside the craft homed on that pad (Airfield.home_fits),
	# so a new craft never shares a pad it cannot stand on (was AIR12d's home_room check here: land beside such a pad)
	_park(w, e, f, home)


## Puts e on the ground at building `at` (its home hangar / pad, another pad or a field apron).
static func _park(w: SimWorld, e: Dictionary, f: Dictionary, at: int) -> void:
	var sfb := Airfield.spot_field(w, e, at)   # HELI12: a craft wider than its airfield's base stands on the field's spot
	if sfb >= 0 and _spot_taken(w, e, sfb):
		sfb = -1   # another craft already stands there: the old place (the field / hangar), as before HELI12
	if sfb < 0 and not pad_room(w, at, e):
		_land_beside(w, e, f, at)   # AIR12: no room beside the craft already on that pad
		return
	e.air_landed = true
	e.air_at = at
	Movement.stop_path(e)
	e.order = {"type": "idle"}
	e.target = -1
	f.phase = "parked" if at == int(e.get("air_home", -1)) else "landed"
	for k in ["mission", "goal", "dest", "land_cell", "next", "loiter"]:
		f.erase(k)
	f.svc = 0.0
	f.erase("pad_slot")
	f.erase("spot12")
	f.erase("land_spot")
	var fr := Airfield.field(w, at)
	if sfb >= 0:
		f.spot12 = sfb   # HELI12: on the landing spot of field sfb (no pad slot of the field's base)
	elif not fr.is_empty():
		var slot := -1
		for i in (fr.pads as Array).size():
			if int(fr.pads[i].landed) < 0 and (slot < 0 or int(fr.pads[i].occupant) == int(e.id)):
				slot = i
		if slot >= 0:
			fr.pads[slot].landed = int(e.id)
			f.pad_slot = slot
	_pin_ground(w, e, f)
	var ab = w.entities.get(at)
	if ab != null and ab.has("facing_i") and String(fr.get("kind", "")) == "helipad":
		e.facing = [PI, -PI / 2.0, 0.0, PI / 2.0][posmod(int(ab.facing_i), 4)]   # 13.9c-45: the pad's set heading
	w.emit("AircraftLanded", {"id": int(e.id), "at": at, "owner": int(e.owner)})


## Rotorcraft lands on the open cell under it (land_at / forced landing).
static func _land_here(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	var c := w.cell_of(e.pos)
	e.pos = Vector2(c) + Vector2(0.5, 0.5)
	var lsf := int(f.get("land_spot", -1))   # HELI12: back on its airfield's landing spot (pick71 mode "spot")
	f.erase("land_spot")
	if lsf >= 0 and Airfield.usable(w, lsf) and c == w.cell_of(Airfield.spot(w, lsf).get_center()):
		var home := int(e.get("air_home", -1))
		_park(w, e, f, home if Airfield.field_of(w, home) == lsf else lsf)
		f.erase("land_cell")
		return
	var sp := Airfield.service_point_at(w, int(e.owner), Vector2(e.pos))
	var d := adef(e)
	if regular_dropship(d):
		# VTOL8 (13.9c-42): never parked onto (or pinned to) a helipad it does not fit; on a dropship pad it sits on
		# the pad centre, nose away from the pad's approach lane (the rear ramp opens onto the lane)
		if sp >= 0 and not Airfield.pad_fits(w, sp, d) and not _own_field(w, e, sp):   # AIR12b: own home field always
			sp = -1
		var pid := vtol_pad_at(w, c)
		if pid >= 0:
			var pb: Dictionary = w.entities[pid]
			e.pos = Vector2(pb.pos)
			if not w.entities.has(int(e.get("vpad", -1))):
				e.vpad = pid   # 13.9c-45: the first dropship pad it is based on is its own (saved, plain int)
			if pb.has("facing_i"):
				e.facing = [PI, -PI / 2.0, 0.0, PI / 2.0][posmod(int(pb.facing_i), 4)]
	if sp >= 0 and not (Airfield.field(w, sp).pads as Array).is_empty():
		if pad_room(w, sp, e):
			_park(w, e, f, sp)
			return
		if sp == int(e.get("air_home", -1)):
			f.pad12 = home71(w, e)   # small12z: its own pad: moves onto it once there is room (_hop12)
			f.beside71 = sp   # smallfix12: and is serviced from it meanwhile (_service)
		sp = -1   # AIR12: no room on that pad beside the craft already there: it stays on the open ground it landed on
	e.air_landed = true
	e.air_at = sp
	Movement.stop_path(e)
	e.order = {"type": "idle"}
	f.phase = "landed"
	f.erase("land_cell")
	f.svc = 0.0
	f.pin = Vector2(e.pos)
	w.emit("AircraftLanded", {"id": int(e.id), "at": sp, "owner": int(e.owner)})


const STAND_REACH := 60.0


static func _pin_ground(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	var b = w.entities.get(int(e.get("air_at", -1)))
	var p: Vector2 = e.pos
	if b != null:
		p = Vector2(b.pos)
		if f.has("spot12") and w.entities.has(int(f.spot12)):
			p = Airfield.spot(w, int(f.spot12)).get_center()   # HELI12: on its airfield's landing spot
		elif f.has("pad_slot"):
			# LPFIN7: side by side across the craft actually landed on the pad (a lone craft sits centred on it; was
			# spread over every pad slot, so a lone helicopter stood 0.45 tiles off-centre at slot 0)
			# AIR12: neighbours stand row_gap apart (the larger craft's size, never under the old 0.9 tile)
			var pads: Array = Airfield.field(w, int(b.id)).get("pads", [])
			var row := []
			var k := 0
			for i in pads.size():
				if int(pads[i].landed) >= 0:
					if i < int(f.pad_slot):
						k += 1
					row.append(_size_tiles(w, int(pads[i].landed)))
			p += Vector2(_row_x(row, k), 0.0)
		elif f.has("stand14") and p.distance_to(f.stand14) <= STAND_REACH and Airfield.field_of(w, int(b.id)) == int(b.id):
			p = f.stand14   # G14: its own parking place by the field, instead of the field's middle with every other jet
		f.erase("pin")
	elif f.has("pin"):
		p = f.pin
	p = Airfield.clamp_in(w, p)
	if e.pos != p:
		e.pos = p


# ================================================================ AIR12 (G12 close-out 2026-12-06): no overlap on a shared pad
## Craft side by side on one pad stand at least the larger one's size apart (Airfield.size_m: its rotor / wing span or
## length as drawn, whichever is wider), never closer than the old 0.9 tile. A pad takes a second craft only when that
## row, centred on the pad, stays inside the pad's footprint; otherwise the pad takes one. Rows of small craft (every gap
## 0.9 tile) keep the old positions exactly, so matches with no wide pair on a pad keep their state hashes.
const PARK_MIN := 0.9


## Size (tiles) of aircraft aid as drawn; a missing entity counts as small (old 0.9 tile gap).
static func _size_tiles(w: SimWorld, aid: int) -> float:
	return Airfield.size_tiles(w, aid)


## x offset (tiles) of the k-th craft of a row whose sizes (tiles) are `row`, the row centred on the pad.
## HELI12: the row math lives in Airfield (row_x / row_fits) so homes and the production gate use the same rule.
static func _row_x(row: Array, k: int) -> float:
	return Airfield.row_x(row, k)


## True when rotorcraft / VTOL e can stand on pad field bid beside the craft already landed there (see above). A lone
## craft always has room (its size against the pad is Airfield.pad_fits' rule). Jets, hangars, fields without pads: true.
static func pad_room(w: SimWorld, bid: int, e: Dictionary) -> bool:
	var fr := Airfield.field(w, bid)
	var b = w.entities.get(bid)
	if b == null or fr.is_empty() or (fr.pads as Array).is_empty() or is_jet(e):
		return true
	var id := int(e.id)
	var slot := -1
	for i in (fr.pads as Array).size():   # the slot _park would give e
		if int(fr.pads[i].landed) < 0 and (slot < 0 or int(fr.pads[i].occupant) == id):
			slot = i
	var row := []
	var k := -1
	for i in (fr.pads as Array).size():
		var lid := int(fr.pads[i].landed)
		if i == slot:
			k = row.size()
			row.append(Airfield.size_m_of(String(e.def)) / 4.0)
		elif lid >= 0 and lid != id:
			row.append(_size_tiles(w, lid))
	if row.size() <= 1:
		return k >= 0 or row.is_empty()
	if k < 0:
		return false   # every slot taken by other craft
	return _row_fits(row, float(b.size))


## True when every craft of a row (sizes in tiles, slot order), centred on a pad `size` tiles wide, stays inside it.
static func _row_fits(row: Array, size: float) -> bool:
	return Airfield.row_fits(row, size)


## HELI12: true when a craft other than e already stands on (or is landing on) the landing spot of field fb.
static func _spot_taken(w: SimWorld, e: Dictionary, fb: int) -> bool:
	var fl: Dictionary = flights(w)
	for id in _sorted(fl):
		if int(id) != int(e.id) and int((fl[id] as Dictionary).get("spot12", -1)) == fb and w.entities.has(int(id)):
			return true
	return false


## HELI12: field whose landing spot e returns to: the spot of its home hangar's field when e is wider than that field's
## base (Airfield.spot_field) and the field is usable; else -1.
static func _spot_home(w: SimWorld, e: Dictionary) -> int:
	var home := int(e.get("air_home", -1))
	if home < 0 or not w.entities.has(home):
		return -1
	var fb := Airfield.spot_field(w, e, home)
	return fb if fb >= 0 and Airfield.usable(w, fb) else -1


## e has no room on pad `at`: it sets down on the nearest open ground beside the pad (the no-pad search of AIRFIX71),
## not on the pad. Serviced there only while inside a service radius, like any open-ground landing.
static func _land_beside(w: SimWorld, e: Dictionary, f: Dictionary, at: int) -> void:
	var b = w.entities.get(at)
	var c := _ground71(w, e, Vector2(b.pos) if b != null else Vector2(e.pos))
	e.pos = Vector2(c) + Vector2(0.5, 0.5)
	e.air_landed = true
	e.air_at = -1
	Movement.stop_path(e)
	e.order = {"type": "idle"}
	e.target = -1
	f.phase = "landed"
	for k in ["mission", "goal", "dest", "land_cell", "next", "loiter"]:
		f.erase(k)
	f.svc = 0.0
	f.erase("pad_slot")
	f.erase("spot12")
	f.pin = Vector2(e.pos)
	if at == int(e.get("air_home", -1)):
		f.pad12 = home71(w, e)   # small12z: beside its own pad: moves onto it once there is room (_hop12)
		f.beside71 = at   # smallfix12: and is serviced from it meanwhile (_service)
	w.emit("AircraftLanded", {"id": int(e.id), "at": -1, "owner": int(e.owner), "beside": at})


## Airfield.free_pad_near for e, skipping pads with no room for it ({bid, slot} or {}). Same pick when the nearest has room.
static func _free_pad_room(w: SimWorld, e: Dictionary) -> Dictionary:
	var p := Airfield.free_pad_near(w, int(e.owner), Vector2(e.pos), adef(e))
	if p.is_empty() or pad_room(w, int(p.bid), e):
		return p
	var best := {}
	var bd := INF
	for fb in _sorted(Airfield.fields(w)):
		var fr: Dictionary = Airfield.fields(w)[fb]
		var fe = w.entities.get(int(fb))
		if fe == null or int(fr.owner) != int(e.owner) or not bool(fe.get("built", true)):
			continue
		if not Airfield.pad_fits(w, int(fb), adef(e)) or not pad_room(w, int(fb), e):
			continue
		for i in (fr.pads as Array).size():
			var dd: float = Vector2(fe.pos).distance_to(e.pos)
			if int(fr.pads[i].landed) < 0 and dd < bd:
				bd = dd
				best = {"bid": int(fb), "slot": i}
	return best


## True when field bid is e's own home: its home building, or the field whose hangar is its home. Airfield.pad_fits'
## size rule never turns a craft away from its own home (the 19.6 m Overlord still lands at the 8 m airfield whose
## heavy hangar it was built into, as before AIR12; the size mismatch is open in docs/g12/BUILDING_SIZES.md).
static func _own_field(w: SimWorld, e: Dictionary, bid: int) -> bool:
	var home := int(e.get("air_home", -1))
	if home < 0:
		return false
	if bid == home:
		return true
	for h in Airfield.field(w, bid).get("hangars", []):
		if int(h.bid) == home:
			return true
	return false


## Pads71 pad key has room for e (helipad / FARP fields: pad_room; other pad kinds hold one craft by their cap).
static func _room71(w: SimWorld, key: String, e: Dictionary) -> bool:
	var p := Pads71.pad(w, key)
	if p.is_empty() or not ["helipad", "farp"].has(String(p.k)) or Airfield.field(w, int(p.ref)).is_empty():
		return true
	return pad_room(w, int(p.ref), e)


static func _free71(w: SimWorld, key: String, ids: Array, e: Dictionary) -> bool:
	return Pads71.is_free(w, key, ids, int(e.id)) and _room71(w, key, e)


## Pads71.nearest_free with room for e (same pick when the nearest free pad has room).
static func _nearest71(w: SimWorld, e: Dictionary, kinds: Array, ids: Array, ms: float) -> String:
	var id := int(e.id)
	var alt := Pads71.nearest_free(w, int(e.owner), kinds, Vector2(e.pos), ids, id, ms)
	if alt == "" or _room71(w, alt, e):
		return alt
	var best := ""
	var bd := INF
	var ks: Array = Pads71.pads(w).keys()
	ks.sort()
	for k in ks:
		var p: Dictionary = Pads71.pads(w)[k]
		if int(p.o) != int(e.owner) or not kinds.has(String(p.k)) or float(p.s) < ms:
			continue
		var dd := Vector2(float(p.x), float(p.y)).distance_to(e.pos)
		if dd < bd and _free71(w, String(k), ids, e):
			bd = dd
			best = String(k)
	return best


# ================================================================ tick
static func tick(w: SimWorld) -> void:
	scan_new(w)
	if not w.sys_state.has("air"):
		return
	var fl := flights(w)
	for raw in _sorted(fl):
		var id := int(raw)
		var e = w.entities.get(id)
		if e == null:
			_leave_holding(w, id)
			fl.erase(raw)
			continue
		_tick_one(w, e, fl[raw])
		if w.entities.has(id):
			var q := Airfield.clamp_in(w, e.pos)   # backstop: no aircraft leaves the map (CR air_out_of_bounds)
			if q != Vector2(e.pos):
				e.pos = q
			HotState.touch(w, id)   # Air writes pos / moving / hp / cooldown of its aircraft directly
	_tick_holding(w)


static func _tick_one(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	var d := adef(e)
	if String(d.aircraft) == "micro":
		_tick_micro(w, e, f)
		return
	var ph := String(f.phase)
	if ph == "parked" or ph == "landed":
		if bool(e.moving):
			if is_jet(e):
				var path: Array = e.path
				f.goal = path[path.size() - 1] if not path.is_empty() else Vector2(e.pos)
				Movement.stop_path(e)
				_depart(w, e, f)
			else:
				f.erase("land_cell")
				_lift(w, e, f)
			return
		if is_jet(e) and String(e.order.get("type", "")) == "attack" and d.has("payload"):
			var t = w.entities.get(int(e.order.get("target_id", -1)))
			if t != null:
				f.mission = {"target_id": int(t.id), "pos": Vector2(t.pos)}
				_depart(w, e, f)
				return
		if f.has("pad12") and ph == "landed" and (w.tick + int(e.id)) % HOLD_RECHECK == 0 and _hop12(w, e, f):
			return   # small12z: its home pad is free again: it lifts and lands on it
		_pin_ground(w, e, f)
		var at = w.entities.get(int(e.get("air_at", -1)))
		if at != null and Airfield.kind_of(String(at.def)) == "hangar":
			e.cooldown = maxf(float(e.get("cooldown", 0.0)), 0.2)   # no firing from inside a hangar
		_service(w, e, f)
		return
	_tick_flying(w, e, f, ph)


# ================================================================ flying phases
static func _tick_flying(w: SimWorld, e: Dictionary, f: Dictionary, ph: String) -> void:
	var d := adef(e)
	if _burn(w, e, f):
		return
	var dt := SimWorld.DT
	match ph:
		"taxi":
			f.t = float(f.t) - dt
			var pts := Airfield.strip_points(w, int(f.field), 0)
			e.pos = Vector2(f.get("from", e.pos)).lerp(pts[0], clampf(1.0 - float(f.t) / maxf(rf("taxi_s", 3.0), 0.001), 0.0, 1.0))
			if float(f.t) <= 0.0:
				f.phase = "hold"
		"hold":
			if not _field_ok(w, int(f.field), e):
				_park(w, e, f, int(e.get("air_home", f.field)) if w.entities.has(int(e.get("air_home", -1))) else int(f.field))
				return
			var k := _free_strip(w, int(f.field))
			if k >= 0:
				Airfield.field(w, int(f.field)).strips[k].busy_id = int(e.id)
				f.strip = k
				f.phase = "roll"
				f.t = rf("roll_s", 2.0)
		"roll":
			f.t = float(f.t) - dt
			var rp := Airfield.strip_points(w, int(f.field), int(f.strip))
			e.pos = (rp[0] as Vector2).lerp(rp[1], clampf(1.0 - float(f.t) / maxf(rf("roll_s", 2.0), 0.001), 0.0, 1.0))
			e.facing = ((rp[1] as Vector2) - (rp[0] as Vector2)).angle()
			if float(f.t) <= 0.0:
				_release_strip(w, e, f)
				_airborne(w, e, f, rp)
		"air":
			_tick_air(w, e, f, d)
		"sortie":
			var m: Dictionary = f.mission
			var t = w.entities.get(int(m.get("target_id", -1)))
			if t != null:
				m.pos = Vector2(t.pos)
			if _fly(e, m.pos, float(d.speed)):
				_strike(w, e, f, d)
		"ret":
			if is_jet(e):
				if not _field_ok(w, int(f.field), e):
					var nf := _divert_field(w, e)
					if nf < 0:
						f.phase = "air"
						f.loiter = Vector2(e.pos)
						f.stranded = true
						return
					f.field = nf
					w.emit("AircraftDiverted", {"id": int(e.id), "field": nf, "owner": int(e.owner)})
				var fp := _hold_centre(w, int(f.field))
				if Vector2(e.pos).distance_to(fp) <= rf("hold_radius", 7.0) + 0.5:
					var hold: Dictionary = _st(w).holding
					if not hold.has(int(f.field)):
						hold[int(f.field)] = []
					if not (hold[int(f.field)] as Array).has(int(e.id)):
						hold[int(f.field)].append(int(e.id))
					f.phase = "holding"
					f.ang = (Vector2(e.pos) - fp).angle()
				else:
					_fly(e, fp, float(d.speed))
			elif f.has("pad71"):
				_tick_ret71(w, e, f)
			else:
				_tick_rotor_return(w, e, f)
		"holding":
			if not _field_ok(w, int(f.field), e):
				_leave_holding(w, int(e.id))
				f.phase = "ret"
				return
			var hr := rf("hold_radius", 7.0)
			var c := _hold_centre(w, int(f.field))
			f.ang = fmod(float(f.ang) + float(d.speed) / hr * dt, TAU)
			e.pos = c + Vector2(cos(float(f.ang)), sin(float(f.ang))) * hr
			e.facing = float(f.ang) + PI * 0.5
		"approach":
			f.t = float(f.t) - dt
			var ap := Airfield.strip_points(w, int(f.field), int(f.strip))
			var axis: Vector2 = ((ap[1] as Vector2) - (ap[0] as Vector2)).normalized()
			var p0: Vector2 = Airfield.clamp_in(w, (ap[0] as Vector2) - axis * 8.0)
			e.pos = p0.lerp(ap[0], clampf(1.0 - float(f.t) / maxf(rf("approach_s", 4.0), 0.001), 0.0, 1.0))
			e.facing = axis.angle()
			if float(f.t) <= 0.0:
				_release_strip(w, e, f)
				e.air_landed = true
				f.phase = "taxi_in"
				f.t = rf("taxi_in_s", 3.0)
				f.from = Vector2(e.pos)
		"taxi_in":
			f.t = float(f.t) - dt
			var home := int(e.get("air_home", -1))
			if Airfield.field_of(w, home) != int(f.field):
				Airfield.release_home(w, int(e.id), home)
				e.air_home = -1
				home = Airfield.bind_home(w, e, Vector2(e.pos), INF, int(f.field))
			var dest: int = home if home >= 0 else int(f.field)
			var hp: Vector2 = w.entities[dest].pos if w.entities.has(dest) else Vector2(e.pos)
			e.pos = Vector2(f.from).lerp(hp, clampf(1.0 - float(f.t) / maxf(rf("taxi_in_s", 3.0), 0.001), 0.0, 1.0))
			if float(f.t) <= 0.0:
				_park(w, e, f, dest)


static func _airborne(w: SimWorld, e: Dictionary, f: Dictionary, rp: Array) -> void:
	e.air_landed = false
	e.air_at = -1
	w.emit("AircraftTookOff", {"id": int(e.id), "owner": int(e.owner)})
	if f.has("mission"):
		f.phase = "sortie"
	elif String(f.get("next", "")) == "ret":
		f.erase("next")
		f.phase = "ret"
	else:
		f.phase = "air"
		f.loiter = (rp[1] as Vector2) + ((rp[1] as Vector2) - (rp[0] as Vector2)).normalized() * 6.0
		if f.has("goal"):
			var g: Vector2 = f.goal
			f.erase("goal")
			f.loiter = g
			e.order = {"type": "move", "target": g}
			Movement.order_path(w, e, g)


static func _tick_air(w: SimWorld, e: Dictionary, f: Dictionary, d: Dictionary) -> void:
	var low := float(e.get("fuel", 1.0)) <= rf("low_fuel_frac", 0.25) * float(d.get("fuel_max", 1.0))
	var dry := int(d.get("ammo_max", 0)) > 0 and int(e.get("ammo", 1)) <= 0
	if is_jet(e):
		if (low or dry) and not bool(f.get("stranded", false)):
			_go_home(w, e, f)
			return
		var ot := String(e.order.get("type", "idle"))
		if ot == "attack" and d.has("payload") and int(e.get("ammo", 0)) > 0:
			var t = w.entities.get(int(e.order.get("target_id", -1)))
			if t != null:
				f.mission = {"target_id": int(t.id), "pos": Vector2(t.pos)}
				f.phase = "sortie"
				Movement.stop_path(e)
				e.order = {"type": "idle"}
				return
		if bool(d.get("auto_engage_air", false)):
			_auto_engage(w, e, d)
		if not bool(e.moving) and String(e.order.get("type", "idle")) != "attack":
			if not f.has("loiter"):
				f.loiter = Vector2(e.pos)
			f.ang = fmod(float(f.get("ang", 0.0)) + float(d.speed) / 3.0 * SimWorld.DT, TAU)
			var lp: Vector2 = _inset(w, Vector2(f.loiter), 3.0) + Vector2(cos(float(f.ang)), sin(float(f.ang))) * 3.0
			e.facing = (lp - Vector2(e.pos)).angle()
			e.pos = lp
		return
	if f.has("pad12"):
		# smallfix12: on its way to open ground beside its home pad; a fresh player / AI order (attack, or a move
		# anywhere but that landing cell) ends the wait, so it does not hop back to the pad later on its own
		var ot12 := String(e.order.get("type", "idle"))
		var lc12 := Vector2(f.get("land_cell", Vector2i(-99, -99))) + Vector2(0.5, 0.5)
		if not f.has("land_cell") or ot12 == "attack" or (ot12 == "move" and Vector2(e.order.get("target", lc12)).distance_to(lc12) > 0.01):
			_drop12(f)
	if craft71(d) == "vanta":
		dry = false   # the Vanta fires from its own mags (Vanta7); its ammo field stays 0
	if f.has("pat71") and float(e.get("fuel", 1.0)) > 0.5 * rf("low_fuel_frac", 0.25) * float(d.get("fuel_max", 1.0)):
		low = false   # AIRFIX71 A2: a patrolling craft is serviced at the lap end (keeps the minimum on station); only critical fuel breaks the route
		dry = false
	if (low or dry) and not f.has("land_cell"):
		rtb71(w, e, f)   # AIRFIX71 (G7.1 A1): home pad / hold beside it / next pad / open ground, never a building centre
		return
	if f.has("pat71"):
		_tick_patrol71(w, e, f)   # AIRFIX71 A2: auto patrol route
	if bool(d.get("auto_engage_air", false)):
		_auto_engage(w, e, d)
	if bool(d.has("micro_drones")):
		_spawn_micro(w, e, f, d)
	if f.has("land_cell"):
		var lc: Vector2 = Vector2(f.land_cell) + Vector2(0.5, 0.5)
		var dist := Vector2(e.pos).distance_to(lc)
		if dist <= 0.6 or (not bool(e.moving) and dist <= 1.6):
			e.pos = lc
			if landing_ok(w, f.land_cell, d):
				_land_here(w, e, f)
			elif f.has("pad12") and _reland12(w, e, f, d):
				pass   # smallfix12: another craft set down on that cell first: the next open cell beside its pad
			else:
				f.erase("land_cell")


static func _tick_rotor_return(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	var dest := int(f.get("dest", -1))
	var b = w.entities.get(dest)
	if b == null:
		var p := _free_pad_room(w, e)   # AIR12: a pad with room for it
		if p.is_empty():
			f.phase = "air"
			return
		dest = int(p.bid)
		f.dest = dest
		b = w.entities[dest]
		e.order = {"type": "move", "target": Vector2(b.pos)}
		Movement.order_path(w, e, b.pos)
	var dist := Vector2(e.pos).distance_to(b.pos)
	if dist <= 1.0 or (not bool(e.moving) and dist <= 2.5):
		if not pad_room(w, dest, e):   # AIR12: no room beside the craft on it: land on open ground beside the pad
			var cell := _ground71(w, e, Vector2(b.pos))
			f.erase("dest")
			f.phase = "air"
			f.land_cell = cell
			if dest == int(e.get("air_home", -1)):
				f.pad12 = home71(w, e)   # small12z: its own pad: moves onto it once there is room (_hop12)
				f.beside71 = dest   # smallfix12: and is serviced from it meanwhile (_service)
			var g := Vector2(cell) + Vector2(0.5, 0.5)
			e.order = {"type": "move", "target": g}
			Movement.order_path(w, e, g)
			return
		_park(w, e, f, dest)
	elif not bool(e.moving):
		e.order = {"type": "move", "target": Vector2(b.pos)}
		Movement.order_path(w, e, b.pos)


# ================================================================ flight helpers
## Fuel use while airborne. Returns true when the aircraft crashed / force-landed this tick.
static func _burn(w: SimWorld, e: Dictionary, f: Dictionary) -> bool:
	if bool(e.get("air_landed", false)) or not e.has("fuel"):
		return false
	e.fuel = maxf(0.0, snappedf(float(e.fuel) - burn71(w, e, f) * SimWorld.DT, 1.0 / 1024.0))   # AIRFIX71 A2: endurance rules
	if float(e.fuel) > 0.0:
		return false
	if not is_jet(e) and landing_ok(w, w.cell_of(e.pos), adef(e)):
		_leave_holding(w, int(e.id))
		_land_here(w, e, f)
		return true
	_leave_holding(w, int(e.id))
	_release_strip(w, e, f)
	w.emit("AircraftCrashed", {"id": int(e.id), "owner": int(e.owner), "pos": e.pos})
	w.destroy(int(e.id), "crashed")
	return true


## Centre of field fb's holding circle: the field itself, moved inward just enough that the circle stays
## inside the map when the field stands near the border (CR air_out_of_bounds).
static func _hold_centre(w: SimWorld, fb: int) -> Vector2:
	return _inset(w, Vector2(w.entities[fb].pos), rf("hold_radius", 7.0))


## c unchanged when a circle of radius r around it fits in the map; else c moved inward on each axis
## that is wide enough (narrower axes: the map's middle).
static func _inset(w: SimWorld, c: Vector2, r: float) -> Vector2:
	var mw := float(w.map.get("w", 0))
	var mh := float(w.map.get("h", 0))
	var x := c.x
	var y := c.y
	if mw > 0.0:
		x = clampf(x, r, mw - r - 0.01) if mw > 2.0 * r + 0.01 else mw * 0.5
	if mh > 0.0:
		y = clampf(y, r, mh - r - 0.01) if mh > 2.0 * r + 0.01 else mh * 0.5
	if x == c.x and y == c.y:
		return c
	return Vector2(x, y)


## Moves e straight toward goal at speed (Air's own flight model). True on arrival.
static func _fly(e: Dictionary, goal: Vector2, speed: float) -> bool:
	if bool(e.moving):
		Movement.stop_path(e)
	var p: Vector2 = e.pos
	var step := speed * SimWorld.DT
	var to := goal - p
	if to.length() <= maxf(step, Airfield.rf("strike_range", 1.5) * 0.5):
		e.pos = goal
		return true
	e.facing = to.angle()
	e.pos = p + to.normalized() * step
	return false


static func _free_strip(w: SimWorld, fb: int) -> int:
	var s: Array = Airfield.field(w, fb).get("strips", [])
	for k in s.size():
		if bool(s[k].open) and int(s[k].busy_id) < 0:
			return k
	return -1


static func _release_strip(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	var s: Array = Airfield.field(w, int(f.get("field", -1))).get("strips", [])
	var k := int(f.get("strip", -1))
	if k >= 0 and k < s.size() and int(s[k].busy_id) == int(e.id):
		s[k].busy_id = -1
	f.strip = -1


## A field e may land on: built, own, an open strip, and the right hangar class (airstrips: light only).
static func _field_ok(w: SimWorld, fb: int, e: Dictionary) -> bool:
	if not Airfield.usable(w, fb) or int(w.entities[fb].owner) != int(e.owner):
		return false
	if not Airfield.STRIP_KINDS.has(String(Airfield.field(w, fb).kind)) or Airfield.open_strips(w, fb) <= 0:
		return false
	var hc := String(adef(e).get("hangar", "light"))
	return hc != "heavy" or not bool(Content.building(String(w.entities[fb].def)).get("light_only", false))


static func _divert_field(w: SimWorld, e: Dictionary) -> int:
	var best := -1
	var bd := INF
	for fb in _sorted(Airfield.fields(w)):
		if not _field_ok(w, int(fb), e):
			continue
		var dd: float = Vector2(w.entities[int(fb)].pos).distance_to(e.pos)
		if dd < bd:
			bd = dd
			best = int(fb)
	return best


## Sortie strike: payload on the target and every enemy ground unit / building within splash
## (linear falloff to 50% at the edge); cratering payloads also close strips (Airfield.on_impact).
static func _strike(w: SimWorld, e: Dictionary, f: Dictionary, d: Dictionary) -> void:
	var pl: Dictionary = d.payload
	var m: Dictionary = f.mission
	var c: Vector2 = m.pos
	var tid := int(m.get("target_id", -1))
	var spl := float(pl.get("splash", 0.0))
	var hit := []
	if tid >= 0 and w.entities.has(tid):
		hit.append(tid)
	for kind in ["unit", "building"]:
		for t in SimIndex.of(w, kind):
			if int(t.id) == tid or not SimIndex.alive(w, t) or not w.is_enemy(int(e.owner), int(t.owner)):
				continue
			if kind == "unit" and not is_landed(t):
				continue
			var reach := spl + (float(t.get("size", 0)) * 0.5 if kind == "building" else 0.0)
			if Vector2(t.pos).distance_to(c) <= reach:
				hit.append(int(t.id))
	for id in hit:
		var t = w.entities.get(id)
		if t == null:
			continue
		var s := {"cls": String(pl.get("class", "artillery")), "damage": float(pl.get("damage", 0)), "weapon": ""}
		if id != tid and spl > 0.0:
			s.damage = float(s.damage) * (1.0 - 0.5 * clampf(Vector2(t.pos).distance_to(c) / spl, 0.0, 1.0))
		Damage.apply_hit(w, e, t, SimWorld.Design13.hit(w, e, s, t), true)   # G13 slice 7: packages of a design
	e.ammo = maxi(0, int(e.get("ammo", 1)) - 1)
	Airfield.on_impact(w, pl, c)
	w.emit("AirStrike", {"id": int(e.id), "owner": int(e.owner), "pos": c, "hits": hit.size()})
	f.erase("mission")
	_go_home(w, e, f)


## Interceptors / VTOLs: attack the nearest visible enemy aircraft in sight (every 5 ticks, by id).
static func _auto_engage(w: SimWorld, e: Dictionary, d: Dictionary) -> void:
	if (w.tick + int(e.id)) % 5 != 0:
		return
	var ot := String(e.order.get("type", "idle"))
	if ot == "attack" and w.entities.has(int(e.order.get("target_id", -1))):
		return
	if ot != "idle" and bool(e.moving):
		return
	var best = null
	var bd := float(d.get("sight", 10))
	for raw in _sorted(flights(w)) + SimWorld.Network13.AirWing13.flying(w):   # G13 slice 5: aircraft of the air wing too
		var o = w.entities.get(int(raw))
		if o == null or bool(o.get("air_landed", false)) or not w.is_enemy(int(e.owner), int(o.owner)):
			continue
		var dd: float = Vector2(o.pos).distance_to(e.pos)
		if dd <= bd and w.is_visible(int(e.owner), o.pos):
			bd = dd
			best = o
	if best != null:
		e.order = {"type": "attack", "target_id": int(best.id), "last_pos": Vector2(best.pos), "lost": false}
		e.target = int(best.id)
		w.emit("AirEngage", {"id": int(e.id), "target": int(best.id), "owner": int(e.owner)})


static func _spawn_micro(w: SimWorld, e: Dictionary, f: Dictionary, d: Dictionary) -> void:
	var md: Dictionary = d.micro_drones
	f.mt = float(f.get("mt", 0.0)) + SimWorld.DT
	if float(f.mt) < float(md.get("interval_s", 8.0)):
		return
	f.mt = 0.0
	var n := 0
	for raw in _sorted(flights(w)):
		var o = w.entities.get(int(raw))
		if o != null and int(o.get("air_parent", -1)) == int(e.id):
			n += 1
	if n >= int(md.get("max", 4)):
		return
	var mid := w.spawn_unit(String(md.get("unit", "m_micro_drone")), int(e.owner), Airfield.clamp_in(w, Vector2(e.pos) + Vector2(0.6, 0.0)))
	w.entities[mid].air_parent = int(e.id)
	HotState.touch(w, mid)


static func _tick_micro(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	e.air_life = float(e.get("air_life", 30.0)) - SimWorld.DT
	if float(e.air_life) <= 0.0:
		w.destroy(int(e.id), "expired")
		return
	if (w.tick + int(e.id)) % 10 != 0 or String(e.order.get("type", "idle")) == "attack":
		return
	var best = null
	var bd := float(adef(e).get("sight", 7)) + 2.0
	for t in SimIndex.of(w, "unit"):
		if not SimIndex.alive(w, t) or not w.is_enemy(int(e.owner), int(t.owner)) or not is_landed(t):
			continue
		var dd: float = Vector2(t.pos).distance_to(e.pos)
		if dd < bd:
			bd = dd
			best = t
	if best != null:
		e.order = {"type": "attack", "target_id": int(best.id), "last_pos": Vector2(best.pos), "lost": false}
		e.target = int(best.id)


# ================================================================ service (rearm / refuel / repair)
static func _service(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	if f.has("hp71") and _hot_pit71(w, e, f):   # AIRFIX71 A2: hot-pit on a registered pad
		return
	var d := adef(e)
	if float(f.get("svc", -1.0)) == 0.0 and float(e.hp) >= float(e.max_hp) and int(e.get("ammo", 0)) >= int(d.get("ammo_max", 0)) and float(e.get("fuel", 0.0)) >= float(d.get("fuel_max", 0.0)):
		return   # nothing to do and nothing started: all that follows would leave it as it is
	var at := int(e.get("air_at", -1))
	var fb := Airfield.field_of(w, at)
	var sp := at if fb >= 0 else Airfield.service_point_at(w, int(e.owner), Vector2(e.pos))
	if sp < 0 and at < 0 and f.has("beside71") and int(f.beside71) == int(e.get("air_home", -1)) and w.entities.has(int(f.beside71)) \
			and Vector2(e.pos).distance_to(Vector2(w.entities[int(f.beside71)].pos)) <= 21.0:
		sp = int(f.beside71)   # fix12: landed beside its own pad (within the open-ground search, 20 tiles) because its pad-mate holds it
	fb = Airfield.field_of(w, sp) if sp >= 0 else -1
	var eng := fb >= 0 and not Airfield.engineers_at(w, fb).is_empty()
	if fb < 0 and not is_jet(e):
		eng = _engineer_near(w, e)
		if not eng:
			return
	elif fb < 0:
		return
	var atb = w.entities.get(at)
	var lvl := Airfield.hangar_level(w, at) if atb != null and Airfield.kind_of(String(atb.def)) == "hangar" else 0
	if lvl >= 2 and float(e.hp) < float(e.max_hp):
		e.hp = minf(float(e.max_hp), snappedf(float(e.hp) + rf("hangar_l2_repair_hp_s", 10.0) * SimWorld.DT, 0.001))
	var rotor := not is_jet(e)
	var need: bool = int(e.get("ammo", 0)) < int(d.get("ammo_max", 0)) or float(e.get("fuel", 0.0)) < float(d.get("fuel_max", 0.0))
	need = need or (rotor and float(e.hp) < float(e.max_hp))
	if not need:
		f.svc = 0.0
		return
	var total := rf("heli_service_s", 12.0) if rotor else rf("rearm_s", 20.0)
	var mults: Array = Airfield.R().get("hangar_level_rearm_mult", [1.0, 0.6, 0.6, 0.6])
	if lvl > 0 and lvl < mults.size():
		total *= float(mults[lvl])
	var speed := rf("engineer_speed", 1.5) if eng else 1.0
	f.svc = float(f.get("svc", 0.0)) + SimWorld.DT * speed / maxf(total, 0.001)
	if float(f.svc) < 1.0 - 0.000001:
		return
	f.svc = 0.0
	var fid := int(e.owner)
	if d.has("ammo_max"):
		e.ammo = int(e.get("ammo", 0)) + _draw(w, fid, "ammo", int(d.ammo_max) - int(e.get("ammo", 0)))
	if d.has("fuel_max"):
		e.fuel = minf(float(d.fuel_max), float(e.get("fuel", 0.0)) + float(_draw(w, fid, "fuel", int(ceil(float(d.fuel_max) - float(e.get("fuel", 0.0)))))))
	if rotor:
		e.hp = float(e.max_hp)
	w.emit("AircraftServiced", {"id": int(e.id), "at": sp, "engineers": eng, "owner": fid})


static func _engineer_near(w: SimWorld, e: Dictionary) -> bool:
	var r := rf("field_rearm_range", 4.0)
	var all: Array = SimIndex.of(w, "unit")
	var c = w.cache.get("air_engineers")   # [tick, units looked at, the engineers among them]
	if c == null or int(c[0]) != w.tick or int(c[1]) != all.size():
		c = [w.tick, all.size(), all.filter(func(u): return Airfield.is_engineer(u))]
		w.cache["air_engineers"] = c
	for t in c[2]:
		if int(t.owner) == int(e.owner) and SimIndex.alive(w, t) and Vector2(t.pos).distance_to(e.pos) <= r:
			return true
	return false


## Takes up to want of res from fid's stock (what is left if short).
static func _draw(w: SimWorld, fid: int, res: String, want: int) -> int:
	if want <= 0 or not w.factions.has(fid):
		return 0
	var take := mini(want, maxi(0, w._balance(w.factions[fid], res)))
	if take > 0 and w.spend(fid, {res: take}, "air_service"):
		return take
	return 0


# ================================================================ holding -> strips
static func _tick_holding(w: SimWorld) -> void:
	var hold: Dictionary = _st(w).holding
	for raw in _sorted(hold):
		var fb := int(raw)
		var q: Array = hold[raw]
		var alive := []
		for id in q:
			if w.entities.has(int(id)):
				alive.append(int(id))
		hold[raw] = alive
		q = alive
		if q.is_empty():
			hold.erase(raw)
			continue
		var k := _free_strip(w, fb)
		while k >= 0 and not q.is_empty():
			var best := -1
			var bf := INF
			for id in q:
				var fu := float(w.entities[int(id)].get("fuel", 0.0))
				if fu < bf or (fu == bf and int(id) < best):
					bf = fu
					best = int(id)
			q.erase(best)
			var f := flight(w, best)
			Airfield.field(w, fb).strips[k].busy_id = best
			f.strip = k
			f.field = fb
			f.phase = "approach"
			f.t = rf("approach_s", 4.0)
			w.emit("AircraftApproach", {"id": best, "field": fb, "strip": k})
			k = _free_strip(w, fb)
		if q.is_empty():
			hold.erase(raw)


## Lands rotorcraft e where it is now if the cell is a valid landing zone (Transport unload). True when on the ground.
static func land_now(w: SimWorld, e: Dictionary) -> bool:
	if bool(e.get("air_landed", false)):
		return true
	if not is_aircraft(e) or is_jet(e) or not landing_ok(w, w.cell_of(e.pos), adef(e)):
		return false
	_land_here(w, e, _ensure(w, e))
	HotState.touch(w, int(e.id))
	return true


# ================================================================ AIRFIX71 (G7.1 A1): every rotorcraft comes home to a pad
## One return path for helicopters, regular VTOL dropships, CN stealth dropships and CN Vantas (low fuel, dry / mission
## done, the player's return): its home pad in the Pads71 registry when free (fly to the exact landing point, land
## there); taken -> holding orbit beside it + AirPadBusy, landing once it frees; destroyed -> the nearest free pad of its
## kinds + AirPadLost; none -> open ground beside its base + AirNoPad. Never a building centre. Lookups only on these
## events (and every HOLD_RECHECK ticks while holding): no per-tick scan.
const HOLD_RECHECK := 20
const HOLD_R := 2.0
const PAD_KINDS71 := {"heli": ["helipad", "farp"], "vtol": ["vtol_pad", "farp"], "cn": ["cn_helipad", "vtol_pad", "farp"],
	"vanta": ["roof_pad", "farp"]}


static func craft71(d: Dictionary) -> String:
	if bool(d.get("cn_vanta", false)):
		return "vanta"
	if bool(d.get("cn_dropship", false)):
		return "cn"
	return "vtol" if String(d.get("aircraft", "")) == "vtol" else "heli"


## Registers pads of buildings created since the last sync (Airfield pad fields, dropship pads) and any CN facility's
## pads an older save lacks. Event-driven: only new ids are looked at.
static func sync71(w: SimWorld) -> void:
	Airfield.scan_new(w)
	var from := int(w.cache.get("pads71_next", 1))
	if from < w.next_id:
		for id in range(from, w.next_id):
			var b = w.entities.get(id)
			if b == null or String(b.kind) != "building":
				continue
			var fr := Airfield.field(w, id)
			var hd := float([180.0, -90.0, 0.0, 90.0][posmod(int(b.facing_i), 4)]) if b.has("facing_i") else 0.0
			if bool(Content.building(String(b.def)).get("farp", false)):   # before the helipad test: a FARP is a helipad field too
				Pads71.register(w, "farp:%d" % id, "farp", int(b.owner), Vector2(b.pos), float(b.size), id, hd,
					int(Content.building(String(b.def)).get("pad_slots", 1)))
			elif not fr.is_empty() and not (fr.pads as Array).is_empty() and not STRIP_FIELDS71.has(String(fr.kind)):
				Pads71.register(w, "af:%d" % id, "helipad", int(b.owner), Vector2(b.pos), float(b.size), id, hd, (fr.pads as Array).size())
			elif bool(Content.building(String(b.def)).get("vtol_pad", false)):
				Pads71.register(w, "vp:%d" % id, "vtol_pad", int(b.owner), Vector2(b.pos), float(b.size), id, hd)
		w.cache["pads71_next"] = w.next_id
	var cs = w.sys_state.get("cn_facility")
	if cs != null:
		var ks: Array = (cs.get("facs", {}) as Dictionary).keys()
		ks.sort_custom(func(a, b): return int(a) < int(b))
		for k in ks:
			if not Pads71.has_pad(w, "cnh:%d" % int(k)):
				SimWorld.CnFacility.pads71_register(w, cs.facs[k])


## Home pad key of e (Pads71 home, else derived from what each system calls home, then remembered): "" none.
static func home71(w: SimWorld, e: Dictionary) -> String:
	var id := int(e.id)
	var k := Pads71.home(w, id)
	if k != "" and Pads71.has_pad(w, k):
		return k
	var c := ""
	match craft71(adef(e)):
		"vanta":
			var vs = w.sys_state.get("vanta7")
			var r = (vs.get("v", {}) as Dictionary).get(str(id)) if vs != null else null
			if r != null and int(r.get("fac", 0)) > 0:
				c = "roof:%d" % int(r.fac)
		"cn":
			var cs = w.sys_state.get("cn_facility")
			if cs != null:
				for fk in _sorted(cs.get("facs", {})):
					if int(cs.facs[fk].get("heli", 0)) == id:
						c = "cnh:%d" % int(fk)
						break
		"vtol":
			if int(e.get("vpad", -1)) > 0:
				c = "vp:%d" % int(e.vpad)
		_:
			if int(e.get("air_home", -1)) > 0:
				c = "af:%d" % int(e.air_home)
	if c != "" and Pads71.has_pad(w, c):
		Pads71.set_home(w, id, c)
		return c
	return k


## Where e returns to: {mode: home|alt|busy|ground, key, pos} (pos: landing point / holding centre / ground cell centre).
static func pick71(w: SimWorld, e: Dictionary) -> Dictionary:
	sync71(w)
	var ids: Array = _sorted(flights(w))
	var id := int(e.id)
	var d := adef(e)
	var kinds: Array = PAD_KINDS71[craft71(d)]
	var sfb := _spot_home(w, e)   # HELI12: a craft wider than its airfield's base returns to the field's landing spot
	if sfb >= 0 and not _spot_taken(w, e, sfb):
		var sc := w.cell_of(Airfield.spot(w, sfb).get_center())
		if landing_ok(w, sc, d, id):
			return {"mode": "spot", "key": "", "pos": Vector2(sc) + Vector2(0.5, 0.5), "cell": sc, "field": sfb}
	var home := home71(w, e)
	if home != "" and Pads71.alive(w, home):
		if _free71(w, home, ids, e):   # AIR12: and room beside the craft already on it
			return {"mode": "home", "key": home, "pos": Pads71.pos_of(w, home)}
		return {"mode": "busy", "key": home, "pos": _hold_spot71(w, home)}
	var ms := float(lz_size(d)) if craft71(d) == "vtol" else 0.0
	var alt := _nearest71(w, e, kinds, ids, ms)   # AIR12: Pads71.nearest_free with room for e
	if alt != "":
		return {"mode": "alt", "key": alt, "pos": Pads71.pos_of(w, alt), "lost": home}
	var anchor := Pads71.pos_of(w, home) if home != "" else _base_anchor71(w, e)
	var cell := _ground71(w, e, anchor)
	return {"mode": "ground", "key": home, "pos": Vector2(cell) + Vector2(0.5, 0.5), "cell": cell}


## Nearest own building to e (its base), else where it is.
static func _base_anchor71(w: SimWorld, e: Dictionary) -> Vector2:
	var best := Vector2(e.pos)
	var bd := INF
	for b in w.buildings_of(int(e.owner)):
		var dd := Vector2(b.pos).distance_to(e.pos)
		if dd < bd:
			bd = dd
			best = Vector2(b.pos)
	return best


## Open landing cell for e beside anchor (rings 3..20 tiles out, first valid in ring order), else its own cell.
static func _ground71(w: SimWorld, e: Dictionary, anchor: Vector2) -> Vector2i:
	var d := adef(e)
	var c0 := w.cell_of(anchor)
	for r in range(3, 21):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := c0 + Vector2i(dx, dy)
				if landing_ok(w, c, d, int(e.id)) and vtol_pad_at(w, c) < 0:
					return c
	return w.cell_of(e.pos)


## Holding-orbit centre beside pad key: of 4 spots (half its size + a margin out), the one farthest from any building
## centre (never orbit over a building), kept inside the map.
static func _hold_spot71(w: SimWorld, key: String) -> Vector2:
	var p := Pads71.pad(w, key)
	var c := Pads71.pos_of(w, key)
	var off := float(p.get("s", 2.0)) * 0.5 + HOLD_R + 1.5
	var best := c + Vector2(0.0, -off)
	var bs := -1.0
	for v in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
		var q := _inset(w, c + (v as Vector2) * off, HOLD_R + 0.5)
		var md := INF
		for b in SimIndex.of(w, "building"):
			md = minf(md, Vector2(b.pos).distance_to(q))
		if md > bs + 0.001:
			bs = md
			best = q
	return best


## Starts the return of e (any trigger). Lifts it first when grounded. Emits the alert of its mode.
static func rtb71(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	var p := pick71(w, e)
	if not GROUND.has(String(f.phase)):
		_remember71(e, f)   # A2: back to this task after the hot-pit
	if GROUND.has(String(f.phase)):
		_lift(w, e, f)
	for k in ["land_cell", "dest", "pad71", "hold71", "mission", "loiter", "pat71", "wp71", "land_spot"]:
		f.erase(k)
	var id := int(e.id)
	var goal: Vector2 = p.pos
	match String(p.mode):
		"spot":
			f.land_cell = p.cell   # HELI12: lands on the spot centre (_land_here parks it at its hangar, on the spot)
			f.land_spot = int(p.field)
			f.phase = "air"
		"home", "alt":
			f.pad71 = String(p.key)
			f.phase = "ret"
			if String(p.mode) == "alt":
				w.emit("AirPadLost", {"id": id, "owner": int(e.owner), "pad": String(p.get("lost", "")), "to": String(p.key)})
		"busy":
			f.pad71 = String(p.key)
			f.hold71 = goal
			f.phase = "ret"
			w.emit("AirPadBusy", {"id": id, "owner": int(e.owner), "pad": String(p.key)})
		_:
			f.land_cell = p.cell
			f.phase = "air"
			w.emit("AirNoPad", {"id": id, "owner": int(e.owner), "pad": String(p.key)})
	e.target = -1
	e.order = {"type": "move", "target": goal}
	Movement.order_path(w, e, goal)
	HotState.touch(w, id)


## Lands e exactly on pad key (helipad fields through _park: centred, side by side when shared).
static func land71(w: SimWorld, e: Dictionary, f: Dictionary, key: String) -> void:
	var p := Pads71.pad(w, key)
	var pos := Pads71.pos_of(w, key)
	f.erase("pad71")
	f.erase("hold71")
	var kind := String(p.k)
	if (kind == "helipad" or kind == "farp") and not Airfield.field(w, int(p.ref)).is_empty():
		e.pos = pos
		_park(w, e, f, int(p.ref))
		f.hp71 = key   # A2 hot-pit service
		return
	if kind != "roof_pad":
		f.hp71 = key
	e.pos = pos
	e.facing = deg_to_rad(float(p.get("h", 0.0)))
	if kind == "roof_pad":
		SimWorld.Vanta7._land(w, e, pos)
		return
	if kind == "vtol_pad" and craft71(adef(e)) == "vtol":
		e.vpad = int(p.ref)
	e.air_landed = true
	e.air_at = int(p.ref) if not Airfield.field(w, int(p.ref)).is_empty() else -1
	Movement.stop_path(e)
	e.order = {"type": "idle"}
	e.target = -1
	f.phase = "landed"
	f.erase("land_cell")
	f.erase("dest")
	f.svc = 0.0
	f.pin = pos
	HotState.touch(w, int(e.id))
	w.emit("AircraftLanded", {"id": int(e.id), "at": int(p.ref), "owner": int(e.owner), "pad71": key})


## Phase "ret" with a Pads71 target: fly to the exact point, hold beside it while taken, land when free.
static func _tick_ret71(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	var key := String(f.pad71)
	var id := int(e.id)
	var holding := f.has("hold71")
	var goal: Vector2 = f.hold71 if holding else Pads71.pos_of(w, key)
	var ot := String(e.order.get("type", "idle"))
	if ot == "attack" or (ot == "move" and Vector2(e.order.get("target", goal)).distance_to(goal) > 0.01):
		f.erase("pad71")   # a fresh player / AI order wins
		f.erase("hold71")
		f.phase = "air"
		return
	if not Pads71.alive(w, key):
		rtb71(w, e, f)   # destroyed on the way: the next pad / open ground
		return
	if _mate_holds71(w, e, key):
		_beside71(w, e, f, key)   # fix12: its pad-mate keeps the pad: land beside it, do not circle
		return
	if holding:
		if e.has("fuel") and float(e.fuel) <= burn71(w, e, f) * g71("hold_reserve_s", 6.0):
			# fuel for a few more seconds only: give up the wait, land on open ground beside its base (alerted)
			var cell := _ground71(w, e, Pads71.pos_of(w, key))
			f.erase("pad71")
			f.erase("hold71")
			f.phase = "air"
			f.land_cell = cell
			if key == home71(w, e):
				f.pad12 = key   # small12z: moves onto its pad once the pad is free (_hop12)
				f.beside71 = int(Pads71.pad(w, key).get("ref", -1))   # smallfix12: refuelled beside it meanwhile (_service)
			var g := Vector2(cell) + Vector2(0.5, 0.5)
			e.order = {"type": "move", "target": g}
			Movement.order_path(w, e, g)
			w.emit("AirNoPad", {"id": id, "owner": int(e.owner), "pad": key, "reason": "fuel"})
			return
		if (w.tick + id) % HOLD_RECHECK == 0 and _free71(w, key, _sorted(flights(w)), e):
			f.erase("hold71")
			var pp := Pads71.pos_of(w, key)
			e.order = {"type": "move", "target": pp}
			Movement.order_path(w, e, pp)
			return
		if Vector2(e.pos).distance_to(goal) <= HOLD_R + 0.6:
			if bool(e.moving):
				Movement.stop_path(e)
			var d := adef(e)
			f.ang = fmod(float(f.get("ang", (Vector2(e.pos) - goal).angle())) + float(d.speed) * 0.5 / HOLD_R * SimWorld.DT, TAU)
			var q := goal + Vector2(cos(float(f.ang)), sin(float(f.ang))) * HOLD_R
			if q != Vector2(e.pos):
				e.facing = (q - Vector2(e.pos)).angle()
			e.pos = q
		elif not bool(e.moving):
			Movement.order_path(w, e, goal)
		return
	var dist := Vector2(e.pos).distance_to(goal)
	if dist <= 0.6 or (not bool(e.moving) and dist <= 1.6):
		if _free71(w, key, _sorted(flights(w)), e):
			land71(w, e, f, key)
		else:
			var hs := _hold_spot71(w, key)
			f.hold71 = hs
			e.order = {"type": "move", "target": hs}
			Movement.order_path(w, e, hs)
			w.emit("AirPadBusy", {"id": id, "owner": int(e.owner), "pad": key})
	elif not bool(e.moving):
		Movement.order_path(w, e, goal)


## fix12 (G12 close-out): true when e's own home pad (a helipad / FARP field) has no room for it beside a craft homed on
## the same pad that has landed there. That craft keeps the pad until it flies again, so waiting for it is pointless: the
## 8 m Human A Helipad gives two home slots but holds one 7 m helicopter, and the second one home circled for good.
static func _mate_holds71(w: SimWorld, e: Dictionary, key: String) -> bool:
	var p := Pads71.pad(w, key)
	var bid := int(p.get("ref", -1))
	if bid < 0 or bid != int(e.get("air_home", -1)) or not ["helipad", "farp"].has(String(p.get("k", ""))):
		return false
	var fr := Airfield.field(w, bid)
	if fr.is_empty() or pad_room(w, bid, e):
		return false
	for slot in fr.pads:
		var lid := int(slot.landed)
		if lid >= 0 and lid != int(e.id) and w.entities.has(lid) and int(w.entities[lid].get("air_home", -1)) == bid:
			return true
	return false


## fix12: e flies to the nearest open ground beside pad key (AIRFIX71's open-ground search) and lands there; it is
## serviced from its own pad while it stands there (_service, f.beside71) and takes the pad on its next return.
static func _beside71(w: SimWorld, e: Dictionary, f: Dictionary, key: String) -> void:
	var cell := _ground71(w, e, Pads71.pos_of(w, key))
	f.erase("pad71")
	f.erase("hold71")
	f.phase = "air"
	f.land_cell = cell
	f.beside71 = int(Pads71.pad(w, key).get("ref", -1))
	f.pad12 = key   # small12z: moves onto its pad once the pad-mate has flown (_hop12)
	var g := Vector2(cell) + Vector2(0.5, 0.5)
	e.order = {"type": "move", "target": g}
	Movement.order_path(w, e, g)
	w.emit("AirNoPad", {"id": int(e.id), "owner": int(e.owner), "pad": key, "reason": "pad_mate"})


## small12z (G12 last fixes): a rotorcraft that set down on open ground beside its own home pad because the pad was taken
## or had no room for it (f.pad12 = the pad's key: fix12 pad-mate, AIRFIX71 low-fuel give-up, AIR12 no room) moves onto
## the pad once the pad is free and has room for it. Checked every HOLD_RECHECK ticks (staggered by id) while it stands
## idle within 21 tiles of the pad (the open-ground search reaches 20). It waits while it has too little fuel for the hop
## and a few seconds' reserve (it is refuelled beside its pad meanwhile). The hop is the normal return (rtb71 to its home
## pad: lift, fly, land71). Any order of the player's or a flight ends the wait (_lift clears pad12).
static func _hop12(w: SimWorld, e: Dictionary, f: Dictionary) -> bool:
	var key := String(f.pad12)
	if is_jet(e) or key == "" or not Pads71.alive(w, key) or home71(w, e) != key:
		f.erase("pad12")   # no longer its home pad (lost, rebased)
		return false
	var pp := Pads71.pos_of(w, key)
	var dist := Vector2(e.pos).distance_to(pp)
	if dist > 21.0:
		f.erase("pad12")   # moved off by an order: no longer beside it
		return false
	if String(e.order.get("type", "idle")) != "idle" or bool(e.moving) or not _free71(w, key, _sorted(flights(w)), e):
		return false
	var d := adef(e)
	if e.has("fuel"):
		var rate := float(d.get("fuel_burn", 1.0)) * g71("burn_mult", 0.34)
		if float(e.fuel) < rate * (dist / maxf(float(d.get("speed", 1.0)), 0.1) + g71("hold_reserve_s", 6.0)):
			return false
	rtb71(w, e, f)
	w.emit("AirPadHop", {"id": int(e.id), "owner": int(e.owner), "pad": key})
	return true


# ================================================================ AIRFIX71 (G7.1 A2): air ops (endurance, hot-pit, patrols)
## rules.g71_air (content/g71/defs_g71_air.json).
static func g71(key: String, dflt: float) -> float:
	return float((Content.rules().get("g71_air", {}) as Dictionary).get(key, dflt))


## True while e is inside own airspace: within own_airspace_r of an own registered pad. Re-evaluated every 20 ticks
## (staggered by id) and kept in the flight record (own71, saved), so it costs one short registry pass per craft / s.
static func own_air71(w: SimWorld, e: Dictionary, f: Dictionary) -> bool:
	if not f.has("own71") or (w.tick + int(e.id)) % 20 == 0:
		var r := g71("own_airspace_r", 28.0)
		var yes := false
		sync71(w)
		var pads: Dictionary = Pads71.pads(w)
		for k in pads:
			var p: Dictionary = pads[k]
			if int(p.o) == int(e.owner) and Vector2(float(p.x), float(p.y)).distance_to(e.pos) <= r and Pads71.alive(w, String(k)):
				yes = true
				break
		f.own71 = yes
	return bool(f.own71)


## Fuel burn rate of e this tick (per second): fuel_burn x burn_mult, x idle_burn_mult while not moving in own airspace.
static func burn71(w: SimWorld, e: Dictionary, f: Dictionary) -> float:
	var rate := float(adef(e).get("fuel_burn", 1.0)) * g71("burn_mult", 0.34)
	if not bool(e.moving) and not is_jet(e) and own_air71(w, e, f):
		rate *= g71("idle_burn_mult", 0.05)
	return rate


## The task e was flying when its return started (move / attack order, patrol), resumed after a hot-pit service.
static func _remember71(e: Dictionary, f: Dictionary) -> void:
	var ot := String(e.order.get("type", "idle"))
	if f.has("pat71"):
		f.resume71 = {"pat": int(f.pat71)}
	elif (ot == "move" or ot == "attack") and not f.has("resume71"):
		f.resume71 = {"o": (e.order as Dictionary).duplicate(true)}


## Hot-pit service on a registered pad (farp / helipad / dropship pad / CN helipad): refuel + rearm + patch in hot_pit_s
## with rotors / fans turning (e.air_hot, for the view), then back to the remembered task. True while it handles e.
static func _hot_pit71(w: SimWorld, e: Dictionary, f: Dictionary) -> bool:
	var key := String(f.get("hp71", ""))
	if key == "" or not Pads71.alive(w, key) or Vector2(e.pos).distance_to(Pads71.pos_of(w, key)) > 1.0:
		f.erase("hp71")
		if e.has("air_hot"):
			e.erase("air_hot")
		return false
	var d := adef(e)
	var need: bool = int(e.get("ammo", 0)) < int(d.get("ammo_max", 0)) or float(e.get("fuel", 0.0)) < float(d.get("fuel_max", 0.0)) \
		or float(e.hp) < float(e.max_hp)
	if not need:
		f.erase("hp71")
		if e.has("air_hot"):
			e.erase("air_hot")
		_resume71(w, e, f)
		return true
	e.air_hot = true
	f.svc = float(f.get("svc", 0.0)) + SimWorld.DT / maxf(g71("hot_pit_s", 6.0), 0.001)
	if float(f.svc) < 1.0 - 0.000001:
		return true
	f.svc = 0.0
	var fid := int(e.owner)
	if d.has("ammo_max"):
		e.ammo = int(e.get("ammo", 0)) + _draw(w, fid, "ammo", int(d.ammo_max) - int(e.get("ammo", 0)))
	if d.has("fuel_max"):
		e.fuel = float(d.fuel_max)   # hot-pit: topped up from the pad's bowser
	e.hp = float(e.max_hp)
	w.emit("AircraftServiced", {"id": int(e.id), "at": int(Pads71.pad(w, key).ref), "hot_pit": true, "owner": fid})
	return true


## Lifts e back to its remembered task (patrol / order), if any.
static func _resume71(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	if not f.has("resume71"):
		return
	var rs: Dictionary = f.resume71
	f.erase("resume71")
	if rs.has("pat") and _st(w).get("patrols71", {}).has(str(int(rs.pat))):
		_lift(w, e, f)
		f.pat71 = int(rs.pat)
		_patrol_next71(w, e, f, false)
		w.emit("AircraftResumed", {"id": int(e.id), "owner": int(e.owner), "task": "patrol"})
		return
	if not rs.has("o"):
		return
	var o: Dictionary = rs.o
	var goal = o.get("target")
	if String(o.get("type", "")) == "attack":
		var t = w.entities.get(int(o.get("target_id", -1)))
		if t == null:
			return
		goal = Vector2(t.pos)
		e.target = int(t.id)
	if not (goal is Vector2):
		return
	_lift(w, e, f)
	e.order = o
	Movement.order_path(w, e, goal)
	w.emit("AircraftResumed", {"id": int(e.id), "owner": int(e.owner), "task": String(o.get("type", ""))})


## Patrol route pid's next waypoint for e (advance: step past the current one); a lap end checks service.
static func _patrol_next71(w: SimWorld, e: Dictionary, f: Dictionary, advance: bool) -> void:
	var P: Dictionary = _st(w).patrols71[str(int(f.pat71))]
	var pts: Array = P.pts
	var i := int(f.get("wp71", 0))
	if advance:
		i = (i + 1) % pts.size()
		if i == 0 and _patrol_service_due71(w, e, P):
			_remember71(e, f)
			rtb71(w, e, f)
			return
	f.wp71 = i
	var g := Vector2(float(pts[i][0]), float(pts[i][1]))
	f.phase = "air"
	e.order = {"type": "move", "target": g}
	Movement.order_path(w, e, g)


## Due for service after a lap: fuel < patrol_service_frac or dry, and more than min_on_station others on the route.
static func _patrol_service_due71(w: SimWorld, e: Dictionary, P: Dictionary) -> bool:
	var d := adef(e)
	var low := float(e.get("fuel", 1.0)) < g71("patrol_service_frac", 0.5) * float(d.get("fuel_max", 1.0))
	var dry := int(d.get("ammo_max", 0)) > 0 and int(e.get("ammo", 1)) < int(d.get("ammo_max", 0))
	if not (low or dry):
		return false
	var up := 0
	for raw in P.ids:
		var u = w.entities.get(int(raw))
		var uf := flight(w, int(raw))
		if u != null and int(raw) != int(e.id) and not bool(u.get("air_landed", false)) and int(uf.get("pat71", -1)) == int(P.id):
			up += 1
	return up >= int(P.min)


## Patrolling craft: next waypoint on arrival; a fresh order (target off the route) ends the patrol.
static func _tick_patrol71(w: SimWorld, e: Dictionary, f: Dictionary) -> void:
	var P = (_st(w).get("patrols71", {}) as Dictionary).get(str(int(f.pat71)))
	if P == null:
		f.erase("pat71")
		return
	var pts: Array = P.pts
	var g := Vector2(float(pts[int(f.get("wp71", 0)) % pts.size()][0]), float(pts[int(f.get("wp71", 0)) % pts.size()][1]))
	var ot := String(e.order.get("type", "idle"))
	if ot == "attack" or (ot == "move" and Vector2(e.order.get("target", g)).distance_to(g) > 0.01):
		f.erase("pat71")
		f.erase("wp71")
		return
	if Vector2(e.pos).distance_to(g) <= 1.2 or not bool(e.moving):
		_patrol_next71(w, e, f, Vector2(e.pos).distance_to(g) <= 2.0)


## air_patrol: one route record (saved, hashed) for the selected rotorcraft; each starts at the nearest waypoint.
static func _apply_patrol71(w: SimWorld, cmd: Dictionary, ids: Array) -> void:
	var st := _st(w)
	if not st.has("patrols71"):
		st.patrols71 = {}
	var pid := int(st.get("pat_next71", 1))
	st.pat_next71 = pid + 1
	var pts := []
	for q in cmd.points:
		pts.append([float(q[0]), float(q[1])])
	var mem := []
	for id in ids:
		var e = w.entities.get(int(id))
		if e != null and is_aircraft(e) and not is_jet(e) and String(adef(e).aircraft) != "micro":
			mem.append(int(id))
	var mn := int(cmd.get("min_on_station", maxi(1, mem.size() / 2)))
	st.patrols71[str(pid)] = {"id": pid, "pts": pts, "ids": mem, "min": clampi(mn, 0, mem.size()), "owner": int(cmd.get("issuer", -1))}
	for id in mem:
		var e: Dictionary = w.entities[int(id)]
		var f := _ensure(w, e)
		if GROUND.has(String(f.phase)):
			_lift(w, e, f)
		for k in ["land_cell", "dest", "pad71", "hold71", "resume71", "mission", "loiter"]:
			f.erase(k)
		var bi := 0
		var bd := INF
		for i in pts.size():
			var dd := Vector2(float(pts[i][0]), float(pts[i][1])).distance_to(e.pos)
			if dd < bd:
				bd = dd
				bi = i
		f.pat71 = pid
		f.wp71 = bi
		_patrol_next71(w, e, f, false)
		HotState.touch(w, int(id))
	w.emit("AirPatrolSet", {"id": pid, "owner": int(cmd.get("issuer", -1)), "units": mem.duplicate(), "points": pts.size()})
