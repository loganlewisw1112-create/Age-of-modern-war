extends RefCounted
## "Hours In" (hours_in14.gd), the forces on the map: the player's companies and aircraft in their cities, the Blackline, the army on its way home from the
## battle with its wrecks and wounded, and the Machine's base and army. Every block stands on open ground nearest to its anchor, off the roads and gates.
## All numbers are PROVISIONAL. What found no room is listed in `missing`.

const Terrain = preload("res://sim/terrain.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")
const Companies = preload("res://sim/systems/companies.gd")
const Veterancy = preload("res://sim/systems/veterancy.gd")
const Construction = preload("res://sim/systems/construction.gd")

## [name, anchor, columns, gap in tiles, [[unit, how many] ...], company name or ""]: at home, whole and ready.
const HOME := [
	["armour", [70, 128], 6, 2.0, [["mbt", 14], ["a_laser_tank", 4]], "1st Armoured Company"],
	["mech", [52, 146], 6, 2.0, [["ifv", 10], ["a_apc", 2]], "2nd Mechanised Company"],
	["rifles", [58, 124], 8, 1.0, [["rifleman", 24], ["a_hmg_team", 3], ["a_g71_at_team", 3], ["a_medic_team", 2]], "3rd Rifle Company"],
	["mechs", [84, 126], 4, 3.0, [["a_g71_heavy_mech", 2], ["a_g71_light_mech", 6]], ""],
	["exo", [50, 124], 6, 1.5, [["a_exo_rifle", 6], ["a_exo_missile", 3], ["a_exo_aa", 3]], "Exo Suit Company"],
	["guns", [92, 128], 4, 2.0, [["a_sp_howitzer", 8], ["a_mlrs", 4]], ""],
	["guns2", [128, 164], 4, 2.0, [["a_sp_howitzer", 4], ["a_mlrs", 2], ["a_loiter_truck", 2]], ""],
	["east", [116, 164], 6, 1.0, [["a_marines", 10], ["a_g71_at_team", 4], ["a_manpads", 4], ["a_sniper", 3], ["a_mortar", 3]], "East Gate Company"],
	["fort", [150, 172], 6, 1.0, [["rifleman", 12], ["a_g71_at_team", 4], ["a_hmg_team", 2]], ""],
	["north", [76, 100], 6, 1.0, [["rifleman", 12], ["a_g71_at_team", 3], ["a_manpads", 2], ["a_sniper", 2]], ""],
	["aa1", [64, 172], 3, 2.0, [["a_spaag", 3]], ""], ["aa2", [30, 212], 3, 2.0, [["a_spaag", 3]], ""], ["aa3", [100, 150], 3, 2.0, [["a_spaag", 4]], ""],
	["support", [84, 172], 6, 2.0, [["logistics_truck", 6], ["a_ambulance", 3], ["a_mine_clearer", 1], ["a_bridge_layer", 1], ["a_command_vehicle", 1]], ""],
	["dozers", [96, 160], 3, 2.0, [["a_g71_breacher", 2], ["a_g71_flame_tank", 2], ["g71_hunter_tank", 3]], ""],
	["special", [66, 188], 5, 1.0, [["a_special_forces", 6], ["a_exo_trooper", 4]], ""],
	["works", [58, 236], 5, 1.0, [["engineer", 14]], ""], ["wood", [40, 240], 2, 2.0, [["a_timber_harwarder", 1]], ""],
	["fixers", [92, 150], 4, 1.0, [["engineer", 6], ["a_combat_engineer", 4]], ""],
]
## Aircraft on the ground: [unit, how many, anchor, tiles from one to the next]. The jets by the runways in the west, the rotorcraft in every city.
const AIR := [["a_strike_jet", 6, [10, 186], 4.0], ["a_awacs", 1, [10, 168], 7.0], ["a_airlift", 1, [10, 160], 7.0], ["a_interceptor", 6, [31, 162], 4.0], ["a_falcon", 4, [12, 180], 4.0], ["a_stormwing", 3, [20, 186], 4.0],
	["a_vtol_dropship", 2, [86, 186], 5.0], ["a_attack_heli", 6, [21, 207], 4.0], ["a_overlord", 2, [36, 243], 5.0], ["a_transport_gunship", 4, [80, 246], 5.0], ["a_outrider", 4, [34, 206], 2.0],
	["a_g71_medevac_heli", 2, [22, 226], 4.0], ["g71_ucav", 4, [50, 190], 3.0], ["a_g71_wingman", 4, [48, 205], 3.0], ["a_g71_conductor", 1, [62, 166], 5.0]]
const AIR_REACH := 16   # tiles from the anchor to a stand; a rotorcraft looks further when there is none, a jet flies patrol
const HOME_REACH := 28.0   # ... to a free hangar or helipad
## The army coming home: [name, where it is, columns, gap, units, home anchor, company name].
const RETURN := [
	["r_van", [150, 120], 4, 2.0, [["mbt", 8], ["ifv", 4]], [88, 162], "Iron Company"],
	["r_mech", [163, 108], 5, 1.6, [["ifv", 6], ["a_apc", 3], ["a_spaag", 2]], [76, 138], "Hammer Company"],
	["r_foot", [156, 128], 7, 1.0, [["rifleman", 26], ["a_medic_team", 2], ["a_g71_at_team", 4]], [104, 160], "Grey Company"],
	["r_mechs", [172, 116], 3, 3.0, [["a_g71_heavy_mech", 1], ["a_g71_light_mech", 3], ["a_laser_tank", 3]], [84, 140], ""],
	["r_guns", [140, 104], 4, 2.0, [["a_sp_howitzer", 3], ["a_mlrs", 2], ["logistics_truck", 3], ["a_ambulance", 3]], [60, 140], ""],
	["r_rear", [180, 124], 4, 2.0, [["mbt", 5], ["ifv", 3], ["a_recon_car", 2]], [96, 154], "Rear Guard"],
]
const UGV := {"a_ugv_l_picket": 8, "a_ugv_l_skyward": 4, "a_ugv_l_breaker": 4, "a_ugv_m_picket": 4, "a_ugv_m_breaker": 2, "a_ugv_m_skyward": 2, "a_ugv_h_picket": 1, "a_ugv_h_breaker": 1}
const FIELD := Rect2i(128, 92, 46, 44)        # where the battle was
const WRECKS := {"mbt": 7, "ifv": 6, "a_apc": 3, "a_sp_howitzer": 1, "m_tracked": 12, "m_walker": 10, "m_jackal": 7, "m_rover": 5, "m_juggernaut": 4, "m_artillery_node": 3, "m_hover_tank": 4, "m_colossus": 1}
const CRATERS := 70
const WOUNDED := 12
const WOUNDED_AT := [108, 150]

## The Machine: [building, how many, anchor], nearest legal place each.
const FOE_BUILD := [["m_charging_hub", 20, [206, 44]], ["m_reprocessor", 3, [206, 60]], ["m_assembler", 4, [196, 50]], ["m_crawler_works", 4, [200, 66]], ["m_compute_node", 3, [212, 52]],
	["m_nanite_forge", 2, [216, 60]], ["m_overmind", 1, [214, 44]], ["m_company_hq", 1, [204, 54]], ["m_hive_node", 2, [220, 50]], ["m_launch_rail", 2, [214, 32]], ["m_drone_bay", 6, [216, 38]],
	["m_sensor_relay", 6, [198, 56]], ["m_jammer_obelisk", 3, [196, 64]], ["m_relay_lattice", 4, [204, 48]], ["m_charging_hub", 10, [224, 40]]]
const FOE_RING := [["m_pulse_spire2", 16, 27.0], ["m_arc_pylon", 14, 24.0], ["m_sentry", 26, 30.0], ["m_mass_driver", 6, 17.0], ["m_spire", 14, 21.0], ["m_sentry_mine", 16, 34.0]]
const FOE_CENTRE := [204, 52]
const FOE_POSTS := [[172, 78], [222, 92], [166, 44]]       # outposts, each with the things of FOE_POST
const FOE_POST := [["m_charging_hub", 1], ["m_pulse_spire2", 2], ["m_arc_pylon", 2], ["m_sentry", 4], ["m_sensor_relay", 1]]
const FOE_ARMY := [
	[[182, 70], 8, 1.5, [["m_walker", 24], ["m_lancer", 24]]], [[196, 78], 8, 1.7, [["m_tracked", 26], ["m_jackal", 14]]], [[216, 74], 8, 1.7, [["m_rover", 12], ["m_enforcer", 20], ["m_mauler", 12]]],
	[[180, 54], 6, 2.2, [["m_juggernaut", 8], ["m_hover_tank", 12]]], [[204, 84], 6, 2.4, [["m_goliath", 5], ["m_arachnid", 7], ["m_colossus", 2]]], [[228, 66], 6, 2.0, [["m_artillery_node", 12], ["m_ew_node", 3]]],
	[[186, 40], 10, 1.0, [["m_scout_crawler", 30], ["m_breacher_crawler", 12]]], [[212, 68], 6, 1.4, [["g7_m_packhunter", 14], ["g71_m_brute", 6], ["m_stalker_synth", 8]]],
	[[230, 50], 6, 2.2, [["g71_m_siege_walker", 5], ["g71_m_gravity_mortar", 5], ["g71_m_nanite_ram", 5]]], [[206, 38], 8, 1.0, [["m_repair_bot", 14], ["m_munitions_drone", 6], ["m_shield_drone", 6]]],
	[[196, 60], 6, 1.6, [["m_hauler", 14], ["m_salvor", 3]]], [[172, 80], 6, 1.6, [["m_walker", 8], ["m_lancer", 8]]], [[222, 94], 6, 1.6, [["m_tracked", 7], ["m_scout_crawler", 8]]], [[166, 46], 6, 1.6, [["m_jackal", 6], ["m_enforcer", 6]]],
	[[208, 54], 4, 1.4, [["m_commander", 1], ["m_captain", 3], ["m_lieutenant", 6]]]]
const FOE_AIR := [["m_stinger", 16, [218, 36]], ["m_hornet", 10, [212, 28]], ["m_harrier", 8, [222, 30]], ["m_dreadwing", 3, [226, 34]], ["m_raptor", 6, [208, 30]], ["m_drone", 14, [214, 46]], ["m_interceptor_swarm", 4, [220, 44]], ["m_swarm_queen", 1, [210, 42]]]
const FOE_HURT := 0.35         # this part of its army came out of the battle damaged


# ================================================================ open ground
## A picture of what stands where: 1 = taken. Buildings with a tile round them, gates with three, roads and rough ground.
class Ground extends RefCounted:
	var w: SimWorld
	var W := 0
	var H := 0
	var taken := PackedByteArray()
	var missing := []

	func _init(world: SimWorld) -> void:
		w = world
		W = int(w.map.w)
		H = int(w.map.h)
		taken.resize(W * H)
		var t: PackedByteArray = w.map.terrain
		for i in W * H:
			if not Terrain.buildable(t[i]):
				taken[i] = 1
		for e in w.entities.values():
			if e.kind == "building":
				building(e)
			elif e.kind in ["resource", "wreck"]:
				mark(Rect2i(Vector2i(Vector2(e.pos).floor()), Vector2i.ONE))

	func building(e: Dictionary) -> void:
		var room := 3 if String(e.def) in ["a_gate", "a_understrike_entrance"] else 1
		mark(Rect2i(Foot13.rect(e)).grow(room))
		for q in Content.rects(String(e.def), e.cell, int(e.size)):
			mark(Rect2i(q[0], Vector2i(int(q[1]), int(q[1]))).grow(room))

	func mark(r: Rect2i) -> void:
		var c := r.intersection(Rect2i(0, 0, W, H))
		for y in range(c.position.y, c.end.y):
			for x in range(c.position.x, c.end.x):
				taken[y * W + x] = 1

	func open(r: Rect2i) -> bool:
		if r.position.x < 1 or r.position.y < 1 or r.end.x >= W or r.end.y >= H:
			return false
		for y in range(r.position.y, r.end.y):
			if taken.slice(y * W + r.position.x, y * W + r.end.x).has(1):
				return false
		return true

	## The place nearest to `at` (its middle) for a block of this size, (-1, -1) when none lies within `reach`.
	func near(at: Vector2i, size: Vector2i, reach := 40) -> Vector2i:
		var o := at - size / 2
		for ring in reach + 1:
			var best := Vector2i(-1, -1)
			var far := INF
			for dy in range(-ring, ring + 1):
				for dx in ([-ring, ring] if absi(dy) < ring else range(-ring, ring + 1)):
					var c := o + Vector2i(dx, dy)
					var d := Vector2(dx, dy).length()
					if d < far and open(Rect2i(c, size)):
						best = c
						far = d
			if best.x >= 0:
				return best
		return Vector2i(-1, -1)


## Stands `list` in rows on the open ground nearest to `at`. Too big for it: in halves. Returns the unit ids.
static func block(g: Ground, fid: int, at: Vector2i, cols: int, gap: float, list: Array) -> Array:
	var defs := []
	for row in list:
		for i in int(row[1]):
			defs.append(String(row[0]))
	return _rows(g, fid, at, cols, gap, defs)


static func _rows(g: Ground, fid: int, at: Vector2i, cols: int, gap: float, defs: Array) -> Array:
	if defs.is_empty():
		return []
	var c := mini(cols, defs.size())
	var rows := ceili(float(defs.size()) / float(c))
	var size := Vector2i(ceili(c * gap), ceili(rows * gap))
	var o := g.near(at, size, 14 if defs.size() > 2 else 40)
	if o.x < 0:
		if defs.size() == 1:
			g.missing.append(defs[0])
			return []
		var half := ceili(defs.size() / 2.0)
		return _rows(g, fid, at, maxi(2, cols / 2), gap, defs.slice(0, half)) + _rows(g, fid, at, maxi(2, cols / 2), gap, defs.slice(half))
	g.mark(Rect2i(o, size))
	var out := []
	for i in defs.size():
		out.append(g.w.spawn_unit(defs[i], fid, Vector2(o) + Vector2(float(i % c) + 0.5, float(i / c) + 0.5) * gap))
	return out


static func _name(w: SimWorld, fid: int, faction: String, title: String, ids: Array) -> void:
	if title == "" or ids.is_empty():
		return
	var cid := Companies.form_from_units(w, fid, title, ids)
	if cid < 0:
		push_warning("hours_in14: no company %s for %s" % [title, faction])


## Hours of fighting show: most have won a rank, few are heroes. No random source: by place in the list.
static func _veterans(w: SimWorld, ids: Array, base: int) -> void:
	for i in ids.size():
		var e = w.entities.get(int(ids[i]))
		if e == null:
			continue
		var r := clampi(base + [0, 1, 0, 2, 1, 0, 1, 3][i % 8], 0, 4)
		if r > 0:
			Veterancy._sync()
			Veterancy.add_xp(w, e, float(Veterancy._thr[r]) + 1.0)


# ================================================================ the player's side
static func player(w: SimWorld, fid: int, st: Dictionary) -> Array:
	var g := Ground.new(w)
	for row in HOME:
		var ids := block(g, fid, Vector2i(int(row[1][0]), int(row[1][1])), int(row[2]), float(row[3]), row[4])
		_veterans(w, ids, 0)
		_name(w, fid, "human_a", String(row[5]), ids)
		if String(row[0]) == "works":
			st.gather = ids
	_air(w, g, fid)
	_blackline(w, g, fid)
	_strike(w, g, fid)
	st.back = []
	for row in RETURN:
		var ids := block(g, fid, Vector2i(int(row[1][0]), int(row[1][1])), int(row[2]), float(row[3]), row[4])
		_tired(w, ids)
		_veterans(w, ids, 1)
		_name(w, fid, "human_a", String(row[6]), ids)
		st.back.append([ids, row[5]])
	_wounded(w, g, fid)
	return g.missing


## The aircraft: first come, first served in the hangars and on the helipads; every other one on a stand of its own, on the ground, as far apart as it is drawn wide.
## Jets come back to their stand (Air: stand14). The runways stay clear.
static func _air(w: SimWorld, g: Ground, fid: int) -> void:
	var Air: GDScript = load("res://sim/systems/air.gd")
	var Airfield: GDScript = load("res://sim/systems/airfield.gd")
	Air.scan_new(w)
	var field := -1
	for fb in Air._sorted(Airfield.fields(w)):
		if int(w.entities[fb].owner) != fid:
			continue
		for k in (Airfield.field(w, fb).get("strips", []) as Array).size():
			var ends: Array = Airfield.strip_points(w, fb, k)
			g.mark(Rect2i(Vector2i(ends[0]), Vector2i.ONE).merge(Rect2i(Vector2i(ends[1]), Vector2i.ONE)).grow(2))
		if field < 0 and Airfield.open_strips(w, fb) > 0:
			field = fb
	g.mark(Rect2i(0, 100, 36, 50))   # nobody parks north of the west city's wall
	g.mark(Rect2i(107, 153, 36, 58))   # ... nor in the east city: the Counter-Ghost compound with its own yards
	for row in AIR:
		var at := Vector2(float(row[2][0]), float(row[2][1]))
		var n := ceili(float(row[3]))
		var ids := []
		for i in int(row[1]):
			var id := w.spawn_unit(String(row[0]), fid, at + Vector2(i % 3, i / 3) * float(n))
			ids.append(id)
			Air.scan_new(w)
			var e: Dictionary = w.entities[id]
			var f: Dictionary = Air.flight(w, id)
			if f.is_empty():   # not run by Air: it stands or hovers over open ground like any unit
				var u := g.near(Vector2i(at), Vector2i(n, n), 60)
				if u.x < 0:
					g.missing.append("place for " + String(row[0]))
					continue
				g.mark(Rect2i(u, Vector2i(n, n)))
				e.pos = Vector2(u) + Vector2(n, n) * 0.5
				continue
			if Air.GROUND.has(String(f.phase)):
				continue
			var home := int(Airfield.bind_home(w, e, at, HOME_REACH))
			if home >= 0 and Air.pad_room(w, home, e):
				Air._park(w, e, f, home)
				continue
			var jet: bool = Air.is_jet(e)
			var o := g.near(Vector2i(at), Vector2i(n, n), AIR_REACH)
			if o.x < 0 and not jet:
				o = g.near(Vector2i(at), Vector2i(n, n), 60)
			if o.x < 0 or jet and field < 0:
				g.missing.append("stand for " + String(row[0]))
				continue
			g.mark(Rect2i(o, Vector2i(n, n)))
			e.pos = Vector2(o) + Vector2(n, n) * 0.5
			if jet:
				f.stand14 = Vector2(e.pos)
				Air._park(w, e, f, field)
			else:
				Air._land_here(w, e, f)
		_veterans(w, ids, 0)


## Out of the battle: damaged and nearly out of ammunition and fuel, enough of it to get home.
static func _tired(w: SimWorld, ids: Array) -> void:
	for i in ids.size():
		var e: Dictionary = w.entities[int(ids[i])]
		e.hp = snappedf(float(e.max_hp) * [0.62, 0.38, 0.81, 0.47, 0.55, 0.9, 0.34, 0.7][i % 8], 1.0 / 1024.0)
		if e.has("ammo"):
			e.ammo = maxi(1, int(float(e.ammo) * [0.1, 0.3, 0.18, 0.06, 0.25][i % 5]))
		if e.has("fuel"):
			e.fuel = snappedf(float(e.fuel) * [0.45, 0.6, 0.5][i % 3], 1.0 / 1024.0)


static func _wounded(w: SimWorld, g: Ground, fid: int) -> void:
	for id in block(g, fid, Vector2i(int(WOUNDED_AT[0]), int(WOUNDED_AT[1])), 6, 1.5, [["rifleman", WOUNDED]]):
		SimWorld.Medical.wound(w, w.entities[id])
		w.sys_state.medical.wounded[id] = 6000   # stretcher cases by the aid post: the ambulances have five minutes
	block(g, fid, Vector2i(int(WOUNDED_AT[0]), int(WOUNDED_AT[1])), 3, 2.0, [["a_ambulance", 2], ["a_medic_team", 3]])


## The Blackline building at work: robots in the racks, squads by the door, two pairs, every vehicle it may have, the ship under the roof.
static func _blackline(w: SimWorld, g: Ground, fid: int) -> void:
	var Bl: GDScript = SimWorld.Blackline14
	var sites := w.buildings_of(fid, "a_blacksite")
	if sites.is_empty():
		g.missing.append("a_blacksite")
		return
	var b: Dictionary = sites[0]
	b.bl.ore = 600
	b.bl.wp = 48
	for t in w.buildings_of(fid, "a_bl_racktower"):
		b.bl.tower = int(t.id)
	for k in 4:
		var sq: int = Bl.new_squad(w)
		for i in 6:
			b.bl.racks.append({"d": "a_blackline", "sq": sq, "hp": 1.0})
	var door := Vector2i(Bl.Base14.door_pos(b)) + Vector2i(6, 0)
	for k in 5:
		var sq: int = Bl.new_squad(w)
		var ids := block(g, fid, door + Vector2i(0, k * 3 - 6), 6, 1.0, [["a_blackline", 6]])
		_own(w, b, ids, sq)
	for k in 2:
		var ids := block(g, fid, door + Vector2i(0, 10), 2, 1.5, [["a_deadline", 1], ["a_sightline", 1]])
		_own(w, b, ids, Bl.new_squad(w))
		if ids.size() == 2:
			w.entities[ids[0]].bl.mate = ids[1]
			w.entities[ids[1]].bl.mate = ids[0]
	_own(w, b, block(g, fid, door + Vector2i(6, 6), 3, 3.0, [["a_mastodon", 1], ["a_nightline", 2], ["a_bl_lifeline", 1], ["a_bl_truck", 2], ["a_bl_oretruck", 2], ["a_bl_oretrailer", 1]]), -1)
	var ship: Dictionary = w.entities[w.spawn_unit("a_bl_dropship", fid, Bl.Base14.roof_pos(b))]
	ship.bl.home = int(b.id)
	ship.bl.alt = 0.0
	ship.bl.st = "ground"
	ship.air_landed = true
	Bl.state(w).ids.erase(int(ship.id))
	Bl.stow(w, ship)
	b.bl.ship = ship


static func _own(w: SimWorld, b: Dictionary, ids: Array, sq: int) -> void:
	for i in ids.size():
		var u: Dictionary = w.entities[int(ids[i])]
		u.bl.home = int(b.id)
		if sq >= 0:
			u.squad = sq
		if u.bl.has("slot"):
			u.bl.slot = i
			u.bl.ch = SimWorld.Blackline14._mix(u.bl)


static func _strike(w: SimWorld, g: Ground, fid: int) -> void:
	var hs := w.buildings_of(fid, "a_juggernaut_hangar")
	if not hs.is_empty():
		block(g, fid, Vector2i(hs[0].pos) + Vector2i(0, 14), 1, 5.0, [["a_juggernaut", 1]])


## Once the Drone Bay has its row (practice13_s8.READY): the drone fleet stands in it.
static func fleet(w: SimWorld, fid: int) -> void:
	for b in w.buildings_of(fid, "a_ugv_bay"):
		var bay = w.sys_state.get("ugv13", {}).get("bays", {}).get(int(b.id))
		if bay == null:
			continue
		bay.lvl = 2
		var works = SimWorld.Ugv13.Bay13.works_of(w, b)
		if works != null:
			w.sys_state.ugv13.works[int(works.id)].lvl = 2
		for def in UGV:
			for i in int(UGV[def]):
				var e: Dictionary = w.entities[w.spawn_unit(def, fid, b.pos)]
				e.ugv13 = {"home": -1, "ln": true}
				SimWorld.Ugv13.Bay13.store(w, b, bay, e)


# ================================================================ the battlefield
static func field(w: SimWorld, fid: int, foe: int) -> void:
	var rng := SimRng.new(int(w.seed_value) * 7919 + 1414)
	var g := Ground.new(w)
	for def in WRECKS:
		for i in int(WRECKS[def]):
			var at := FIELD.position + Vector2i(rng.randi_range(0, FIELD.size.x - 1), rng.randi_range(0, FIELD.size.y - 1))
			var c := g.near(at, Vector2i(2, 2), 6)
			if c.x < 0:
				continue
			g.mark(Rect2i(c, Vector2i(2, 2)))
			var id := w._new_id()
			w.entities[id] = {"id": id, "kind": "wreck", "def": def, "owner": SimWorld.NEUTRAL, "pos": Vector2(c) + Vector2.ONE, "hp": 1.0, "max_hp": 1.0,
				"from_owner": foe if String(def).begins_with("m_") else fid, "size": 1, "facing": snappedf(rng.randf_range(-PI, PI), 1.0 / 1024.0), "tick": 0}
	var t: PackedByteArray = w.map.terrain
	for i in CRATERS:
		var c := FIELD.position + Vector2i(rng.randi_range(-6, FIELD.size.x + 5), rng.randi_range(-6, FIELD.size.y + 5))
		if w.in_bounds(c) and g.taken[c.y * g.W + c.x] == 0:
			t[c.y * g.W + c.x] = Terrain.CRATER
	w.map.terrain = t


# ================================================================ the Machine
static func machine(w: SimWorld, foe: int) -> Array:
	var g := Ground.new(w)
	for row in FOE_BUILD:
		for i in int(row[1]):
			_build(w, g, foe, String(row[0]), Vector2i(int(row[2][0]), int(row[2][1])))
	var mid := Vector2(FOE_CENTRE[0], FOE_CENTRE[1])
	for row in FOE_RING:
		for i in int(row[1]):
			var at := mid + Vector2.from_angle(TAU * float(i) / float(row[1]) + 0.3) * float(row[2])
			if Rect2(4, 4, 248, 248).has_point(at):
				_build(w, g, foe, String(row[0]), Vector2i(at))
	for post in FOE_POSTS:
		for row in FOE_POST:
			for i in int(row[1]):
				_build(w, g, foe, String(row[0]), Vector2i(int(post[0]), int(post[1])))
	var n := 0
	for row in FOE_ARMY:
		for id in block(g, foe, Vector2i(int(row[0][0]), int(row[0][1])), int(row[1]), float(row[2]), row[3]):
			n += 1
			if n % 20 < int(FOE_HURT * 20.0):
				var e: Dictionary = w.entities[id]
				e.hp = snappedf(float(e.max_hp) * [0.45, 0.6, 0.75][n % 3], 1.0 / 1024.0)
	for row in FOE_AIR:
		block(g, foe, Vector2i(int(row[2][0]), int(row[2][1])), 4, 1.5, [[row[0], row[1]]])
	return g.missing


static func _build(w: SimWorld, g: Ground, foe: int, def: String, at: Vector2i) -> void:
	var size := int(Content.building(def).size)
	var o := g.near(at, Vector2i(size, size), 24)
	var id := -1 if o.x < 0 else w.spawn_building(def, foe, o, true)
	if id < 0:
		g.missing.append(def)
	else:
		g.building(w.entities[id])
