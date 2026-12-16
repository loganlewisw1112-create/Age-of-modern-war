extends "res://tests/test_base.gd"
## G13 B-026, B-027, B-028: motion at the link portal. A vehicle leaves a link nose first along the tunnel's axis, hidden behind the
## ring until it clears it, and drives into the mouth the same way; vehicles turn at a rate; the portal's moving parts play by game
## time from the moment the state changed. Sim: Trips13 holds the drive in the ring (trip.emerge, trip.pend, trip.enter_at);
## view: PortalView13 (pure helpers) draws it.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const PortalView13 = preload("res://presentation/view/portal_view13.gd")

const LENGTH := 20


func _world() -> SimWorld:
	return make_world({"network13": true})


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
	return {}


## A three-floor bunker with its own power room on B3. `keep_ifv`: the practice IFV stays parked on B1.
func _bunker(w: SimWorld, keep_ifv: bool) -> Dictionary:
	var e := _entrance(w, 0)
	if e.is_empty():
		return e
	Understrike.setup_practice(w, e)
	e.understrike_floors[2].room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
	if not keep_ifv:
		e.understrike_floors[0].vehicles = []
	return e


## An open link between two portals, written as C3 shows (route of LENGTH + 1 cells, hp 800).
func _link(w: SimWorld, pa: int, pb: int, length := LENGTH) -> int:
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	var cells: Array = []
	for i in length + 1:
		cells.append(Vector2i(i, 0))
	net.links[lid] = {"id": lid, "a": mini(pa, pb), "b": maxi(pa, pb), "route": cells, "length": length, "state": "open",
		"hp": 800, "max_hp": 800, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	return lid


## A (practice IFV on B1) and B (empty), portals on both B1 at x = 3, one open link. {a, b, pa, pb, lid, ifv}
func _pair(w: SimWorld) -> Dictionary:
	var a := _bunker(w, true)
	var b := _bunker(w, false)
	if a.is_empty() or b.is_empty():
		return {}
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	if pa < 0 or pb < 0:
		return {}
	return {"a": a, "b": b, "pa": pa, "pb": pb, "lid": _link(w, pa, pb), "ifv": a.understrike_floors[0].vehicles[0]}


func _send(w: SimWorld, entrance: Dictionary, unit: Dictionary, to: Dictionary) -> Dictionary:
	return {"type": "network13_send_vehicle", "issuer": 0, "building_id": int(entrance.id), "vehicle_id": int(unit.get("id", -1)),
		"to_bunker": int(to.id)}



func check_near(a: float, b: float, eps: float, msg: String) -> bool:
	return check(absf(a - b) <= eps, "%s (got %f, want %f)" % [msg, a, b])


func _trip(w: SimWorld) -> Dictionary:
	var trips: Dictionary = w.sys_state.network13.trips
	return trips[trips.keys()[0]] if trips.size() == 1 else {}


## Steps until `cond` holds (at most `limit` ticks); false when it never does.
func _until(w: SimWorld, limit: int, cond: Callable) -> bool:
	for i in limit:
		if cond.call():
			return true
		w.step()
	return cond.call()


func _unit_of(e: Dictionary, id: int) -> Dictionary:
	return Floor11.find_unit(e, id)


# ---------------------------------------------------------------- B-026: leaving a link
func test_a_vehicle_leaves_the_mouth_nose_first_and_drives_out_of_the_ring() -> void:
	var w := _world()
	var p := _pair(w)
	if not check(not p.is_empty(), "a linked pair"):
		return
	var ifv: Dictionary = p.ifv
	do_cmd(w, 0, _send(w, p.a, ifv, p.b))
	var eye_b := Links13.eye(w, int(p.pb))
	check(_until(w, 4000, func(): return _trip(w).get("phase", "") == "to_bay" or _trip(w).is_empty()), "it comes out the far end")
	var trip := _trip(w)
	if not check(not trip.is_empty() and trip.has("emerge"), "the far end holds it in the ring (trip.emerge)"):
		return
	var u := _unit_of(p.b, int(ifv.id))
	check_eq(u.ufp, eye_b, "it starts at the eye")
	check_near(float(u.ufacing), PI * 0.5, 0.0001, "facing out of the mouth, along the tunnel's axis")
	check(not u.has("uorder"), "no order while it drives out of the ring")
	var drive := Trips13.drive_ticks(u)
	check(drive >= 8, "the drive takes real time (%d ticks)" % drive)
	var start := w.tick
	for i in drive - 1:
		w.step()
	u = _unit_of(p.b, int(ifv.id))
	check_eq(u.ufp, eye_b, "it has not moved in the sim while the view slides it out (no jump)")
	check_near(float(u.ufacing), PI * 0.5, 0.0001, "and still faces along the axis")
	_until(w, 3, func(): return u.has("uorder"))
	check(u.has("uorder") and int(u.uorder.net13_trip) == int(trip.id), "then its order to the bay starts")
	check(not _trip(w).has("pend") and not _trip(w).has("emerge"), "and the hold is gone")
	check(w.tick - start <= drive + 2, "after exactly the drive's ticks")
	w.step()
	w.step()
	var moved: float = ((_unit_of(p.b, int(ifv.id)).ufp) as Vector2).distance_to(eye_b)
	check(moved > 0.0 and moved < 0.5, "and it drives off from the eye at its own speed (%f)" % moved)


func test_new_orders_in_the_ring_end_the_trip_without_leaving_a_hold() -> void:
	var w := _world()
	var p := _pair(w)
	if not check(not p.is_empty(), "a linked pair"):
		return
	do_cmd(w, 0, _send(w, p.a, p.ifv, p.b))
	_until(w, 4000, func(): return _trip(w).has("emerge") or _trip(w).is_empty())
	var u := _unit_of(p.b, int(p.ifv.id))
	if not check(not u.is_empty() and _trip(w).has("emerge"), "in the ring"):
		return
	u.uorder = {"type": "move", "floor_id": int(p.b.understrike_floors[0].id), "target": Vector2(10, 10), "path": [], "phase": "plan"}
	w.step()
	w.step()
	check(_trip(w).is_empty(), "the owner's order ends the trip as arrived")
	check(not u.get("uorder", {}).has("net13_trip"), "and the stashed order never overwrites it")


# ---------------------------------------------------------------- B-026: entering a link
func test_a_vehicle_enters_the_mouth_from_the_eye_nose_first_and_the_view_has_time_to_drive_it_in() -> void:
	var w := _world()
	var p := _pair(w)
	if not check(not p.is_empty(), "a linked pair"):
		return
	var ifv: Dictionary = p.ifv
	do_cmd(w, 0, _send(w, p.a, ifv, p.b))
	var eye_a := Links13.eye(w, int(p.pa))
	check(_until(w, 4000, func(): return _trip(w).has("entered")), "it reaches the eye and goes in")
	var trip := _trip(w)
	if not check(not trip.is_empty(), "the trip"):
		return
	check_eq(String(trip.phase), "in_link", "in the link")
	check_eq(int(trip.entered.portal), int(p.pa), "it records the mouth it went into")
	var u: Dictionary = trip.unit
	check_near(float(u.ufacing), -PI * 0.5, 0.0001, "nose to the mouth")
	check_eq(u.ufp, eye_a, "it went in from the eye itself, not from short of it (no jump)")
	var drive := Trips13.drive_ticks(u)
	check(drive >= 8, "the drive in takes real time (%d ticks)" % drive)
	check(not _in_vehicles(p.a, int(ifv.id)), "off the floor's list")
	var at := int(trip.entered.at)
	var turn := int(trip.entered.turn)
	_until(w, drive + turn + 4, func(): return not _trip(w).has("entered"))
	check(w.tick >= at + drive + turn, "the record stays for the whole drive (%d ticks)" % (w.tick - at))
	check(not _trip(w).has("entered"), "and is gone after it")


func _in_vehicles(entrance: Dictionary, id: int) -> bool:
	for floor in entrance.understrike_floors:
		for u in floor.get("vehicles", []):
			if int(u.id) == id:
				return true
	return false


func test_the_drive_through_the_ring_is_continuous_and_ends_behind_the_plane() -> void:
	var eye := Vector2(5.5, -5.2)
	var run := 2.7
	var plane := eye.y - 0.8
	var last := {}
	for k in 41:
		var r := PortalView13.ring_drive("emerge", "n", 100 + k, 100, 40, run, eye)
		if k == 0:
			check_near((r.cell as Vector2).y, plane + 0.8 - run, 0.0001, "starts run tiles behind the eye, inside the rock")
			check_near(float(r.plane), plane, 0.0001, "the plane is the ring's wall")
		if not last.is_empty():
			var step := ((r.cell as Vector2) - (last.cell as Vector2))
			check_near(step.x, 0.0, 0.0001, "along the axis only")
			check_near(step.y, run / 40.0, 0.0001, "at the same speed every tick (no pop)")
		last = r
	check_eq(last.cell, eye, "ends at the eye, where the sim's order takes over")
	var into := PortalView13.ring_drive("enter", "n", 100, 100, 40, run, eye)
	check_eq(into.cell, eye, "entering starts at the eye")
	var inside := PortalView13.ring_drive("enter", "n", 140, 100, 40, run, eye)
	check_near((inside.cell as Vector2).y, plane + 0.8 - run, 0.0001, "and ends run tiles into the dark")
	check(run - Trips13.EMERGE_CLEAR >= 0.5 * (1.2 + 1.0) + 0.3 - 0.0001, "the run clears the whole body of a 1-bay vehicle (%f)" % run)
	var west := PortalView13.ring_drive("emerge", "w", 100, 100, 40, run, Vector2(-5.2, 6.5))
	check_near((west.cell as Vector2).x, -5.2 - run, 0.0001, "a west wing drives along x")
	check_near((west.cell as Vector2).y, 6.5, 0.0001, "and stays on its row")


## Screen point of a point of the world next to a north wing: `c` tiles across the tunnel's line, `a` tiles along it from the wall's plane
## (positive = out in the room), `z` px up. Plane at y = 0, opening centred on x = 0.
func _scr_n(c: float, a: float, z: float) -> Vector2:
	return Vector2((c - a) * 32.0, (c + a) * 16.0 - z)


func _kept(region, p: Vector2) -> bool:
	if region is PackedVector2Array:
		return region.size() >= 3 and Geometry2D.is_point_in_polygon(p, region)
	for poly in region:
		if poly.size() >= 3 and Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false


func test_the_cut_is_the_walls_cross_section_not_the_floor_line() -> void:
	var rect := Rect2(Vector2(-300, -300), Vector2(600, 400))
	var plane := 0.0
	var full := PortalView13.clip_hull(rect, "n", plane, Vector2(0, 4), 1.2, 0.5, 36.0)
	check_eq(full.size(), 4, "wholly in front of the wall: the whole picture")
	check_eq(PortalView13.clip_hull(rect, "n", plane, Vector2(0, -3), 1.2, 0.5, 36.0).size(), 0, "wholly behind: nothing")
	var cut := PortalView13.clip_hull(rect, "n", plane, Vector2(0, 0.6), 1.2, 0.5, 36.0)   # 0.6 tiles of box are in front of the wall
	check(cut.size() >= 3, "half through: a polygon (%d points)" % cut.size())
	check(_kept(cut, _scr_n(0.5, 0.0, 35.0)), "the roof stays visible right up to the wall")
	check(Geometry2D.is_point_in_polygon(Vector2((0.5 - 0.0) * 32.0 - 10.0, (0.5 + 0.0) * 16.0 - 30.0), cut), "and so does the upper part near the wall, which a floor-line cut would remove")
	# a point of the roof 0.6 tiles inside the tunnel that lands on the ring's rim (1.25 tiles across, 45 px up on the plane): hidden
	var behind_on_rim := _scr_n(0.65, -0.6, 25.8)
	check(behind_on_rim.distance_to(_scr_n(1.25, 0.0, 45.0)) < 0.5, "(the test point does land on the rim)")
	check(not _kept(cut, behind_on_rim), "the part inside the tunnel is cut away where it would show over the ring")
	check(not _kept(cut, _scr_n(3.0, -0.6, 30.0)), "and over the wall beside it")
	var west := PortalView13.clip_hull(rect, "w", plane, Vector2(0.6, 0), 1.2, 0.5, 36.0)
	check(west.size() >= 3, "a west wing cuts along x too")
	for pt in cut:
		check(rect.grow(0.01).has_point(pt), "the hull stays inside the picture")


## B-026 fault 1: only the wall hides anything. Every point of a vehicle in front of the wall's plane is kept, whatever size the vehicle
## is reckoned to be (the picture is always bigger than the estimate): sides, roof, floor corners, the outer end and the shadow.
func test_nothing_in_front_of_the_wall_is_cut_and_the_cut_follows_the_round_opening() -> void:
	var rect := Rect2(Vector2(-400, -400), Vector2(800, 600))
	var cut = PortalView13.clip_hull(rect, "n", 0.0, Vector2(0, 0.3), 1.1, 0.8, 36.0)   # 0.8 tiles half width, 0.4 of the body in front
	# the body is inside the 1.05 opening but taller than the estimate: up to 70 px high, and out beyond the estimated end
	for c in [-0.8, -0.4, 0.0, 0.4, 0.8]:
		for a in [0.0, 0.2, 0.9, 1.4, 3.0]:
			for z in [0.0, 1.0, 35.0, 60.0]:
				check(_kept(cut, _scr_n(c, a, z)), "kept: across %.2f, %.1f out, %.0f px up" % [c, a, z])
	# the floor corners of the vehicle: a round cut would hide them (the circle is tangent to the floor)
	check(_kept(cut, _scr_n(0.8, 0.1, 1.0)), "the floor corner beside the mouth is kept (a vehicle stands on the floor, not on the circle's foot)")
	check(_kept(cut, _scr_n(-0.8, 0.1, 1.0)), "on both sides")
	# the shadow on the floor in front of the wall
	check(_kept(cut, _scr_n(0.9, 2.0, 0.0)), "the shadow on the room's floor is kept")
	# the cut follows the circle: a point on the plane just outside the opening's lower right, between the arc and the floor corner, is not kept
	check(not _kept(cut, _scr_n(1.0, 0.0, 6.0)), "the wall's rim below the arc, beyond the floor corner, is not covered")
	# behind the plane: hidden wherever it would land on the ring or wall, not only below the floor line
	for p in [_scr_n(1.4, 0.0, 45.0), _scr_n(0.0, 0.0, 45.0 + 41.16 + 12.0), _scr_n(2.2, 0.0, 20.0), _scr_n(1.3, 0.0, 70.0)]:
		check(not _kept(cut, p), "ring and wall pixels are not covered (%s)" % str(p))
	# a vehicle wider and taller than the opening (Leviathan): fx6 film showed its cutter head floating over the wall beside the ring when the
	# cut was a plain box. It now shows only through the round opening (and whole once wholly in front), never over the ring or the wall.
	var big = PortalView13.clip_hull(rect, "n", 0.0, Vector2(0, 0.2), 3.6, 1.6, 150.0)
	check(_kept(big, _scr_n(0.0, 0.5, 40.0)), "wide vehicle: the middle of the opening in front of the wall is kept")
	for p in [_scr_n(1.4, 0.0, 45.0), _scr_n(1.0, 0.0, 100.0), _scr_n(0.0, 0.0, 45.0 + 41.16 + 12.0), _scr_n(1.6, 0.0, 80.0), _scr_n(-1.6, 0.0, 120.0)]:
		check(not _kept(big, p), "wide vehicle: ring and wall pixels beside the opening are not covered (%s)" % str(p))
	check(PortalView13.clip_hull(rect, "n", 0.0, Vector2(0, 4.0), 3.6, 1.6, 150.0).size() == 4, "wide vehicle wholly in front: the whole picture")
	check(PortalView13.clip_hull(rect, "n", 0.0, Vector2(0, -4.0), 3.6, 1.6, 150.0).is_empty(), "wide vehicle wholly behind: nothing")
	# the cut is on the plane's own line: pixels the opening sweeps in front of the wall, far out, are kept
	check(_kept(cut, _scr_n(0.0, 8.0, 10.0)), "far out in the room")
	# a west wing: same behaviour along x
	var wcut = PortalView13.clip_hull(rect, "w", 0.0, Vector2(0.3, 0), 1.1, 0.5, 36.0)
	for c in [-0.9, 0.0, 0.9]:
		check(_kept(wcut, Vector2((1.0 - c) * 32.0, (1.0 + c) * 16.0 - 60.0)), "west wing: kept in front of its wall (across %.1f)" % c)


## B-026 fault 2: a vehicle goes to the mouth along the tunnel's axis, finishes its turn before its nose is within half a length of the
## ring, and does not slide sideways: for every tick the nose is that close, its facing is within 3 degrees of the axis and it is on the axis.
func test_a_vehicle_reaches_the_mouth_along_the_axis_and_turns_before_the_nose_is_near_the_ring() -> void:
	var w := _world()
	var p := _pair(w)
	if not check(not p.is_empty(), "a linked pair"):
		return
	var ifv: Dictionary = p.ifv
	var pid := int(p.pa)
	var eye := Links13.eye(w, pid)
	var axis := Vector2.from_angle(Trips13.exit_angle(w, pid) + PI)   # into the mouth
	var half_len := 0.5 * (1.2 + 1.0)
	var plane := eye + axis * 0.8   # the ring's wall: 0.8 tiles beyond the eye
	var near := 0
	var worst_turn := 0.0
	var worst_slide := 0.0
	var moves := 0
	var last_ufp := Vector2(-99, -99)
	var stand := 0
	var longest_stand := 0
	var heading_before := 0.0
	var stand_heading := 0.0
	do_cmd(w, 0, _send(w, p.a, ifv, p.b))
	for i in 3000:
		var u := _unit_of(p.a, int(ifv.id))
		var trip := _trip(w)
		if u.is_empty() or trip.is_empty() or String(trip.phase) != "to_portal":
			break
		var at: Vector2 = u.ufp
		if Floor11.floor_of(p.a, u) == p.a.understrike_floors[0]:
			if at.distance_to(last_ufp) > 0.0001:
				if stand > longest_stand:
					longest_stand = stand
					stand_heading = heading_before
				stand = 0
				heading_before = float(u.ufacing)
				moves += 1
			else:
				stand += 1
			last_ufp = at
			var nose := at + Vector2.from_angle(float(u.ufacing)) * half_len
			if (plane - nose).dot(axis) <= half_len:   # the nose is within half a length of the ring (or past it)
				near += 1
				worst_turn = maxf(worst_turn, absf(rad_to_deg(angle_difference(float(u.ufacing), axis.angle()))))
				var off := at - eye
				worst_slide = maxf(worst_slide, absf(off.dot(Vector2(-axis.y, axis.x))))
		w.step()
	check(moves > 5, "it drove (%d moves)" % moves)
	check(near > 5, "and the nose was near the ring for a while (%d ticks)" % near)
	check(worst_turn <= 3.0, "facing within 3 degrees of the axis whenever the nose is within half a length of the ring (worst %.1f)" % worst_turn)
	check(worst_slide <= 0.05, "and on the axis: no sideways slide in that stretch (worst %.3f tiles)" % worst_slide)
	check(longest_stand >= 1, "the turn is made standing still, before the run in (%d ticks)" % longest_stand)
	var need := ceili(absf(angle_difference(stand_heading, axis.angle())) / (Trips13.turn_rate(ifv) * SimWorld.DT))
	check(longest_stand >= need, "and it stands for as long as the turn takes at the vehicle's turn rate (%d >= %d)" % [longest_stand, need])


## How far the drawn picture of each vehicle reaches from its centre to its outer end along the tunnel, in tiles: the widest opaque extent
## beside the sprite's anchor over the four facings (ArtCatalog sprites, measured by RUN/tmp/fx5/size.gd).
const ART_REACH := {"ifv": 0.94, "a_mb_atlas": 2.33, "a_mb_leviathan": 3.69}


## B-026: the drive in and out of the ring is long enough for the whole picture. Coming out, the first drawn frame shows nothing in front
## of the wall's plane; going in, the last drawn frame shows nothing in front of it, because the vehicle has gone wholly behind it before
## the record of the drive ends. A frame is drawn every `speed` game ticks (1x, 2x, 3x), at any offset.
func test_the_whole_machine_is_behind_the_wall_in_the_first_and_last_drawn_frame_at_every_speed() -> void:
	var eye := Vector2(5.5, -5.2)
	var plane := eye.y - 0.8
	var rect := Rect2(Vector2(-400, -400), Vector2(800, 600))
	for def: String in ART_REACH.keys():
		var u := {"def": def}
		var reach: float = ART_REACH[def]
		var run := Trips13.run_tiles(u)
		var drive := Trips13.drive_ticks(u)
		var turn := ceili(PI / (Trips13.turn_rate(u) * SimWorld.DT))
		var at := 1000
		for speed: int in [1, 2, 3]:
			for offset in speed:
				var first := at + offset
				# emerge: the nose (outer end) is the +y end, it comes out of the mouth last-to-first
				var e := PortalView13.ring_drive("emerge", "n", first, at, drive, run, eye)
				check((e.cell as Vector2).y + reach <= plane + 0.0001, "%s %dx: the first drawn frame coming out is wholly behind the wall (%.2f tiles past it)" % [def, speed, (e.cell as Vector2).y + reach - plane])
				check(PortalView13.clip_hull(rect, "n", plane, e.cell, reach, 0.6, 40.0).size() == 0, "%s %dx: and nothing of it is drawn" % [def, speed])
				# enter: the view starts the drive at the first drawn tick; the record is erased at at + turn + drive
				var end := at + turn + drive
				var last: int = first + speed * ((end - 1 - first) / speed)
				var r := PortalView13.ring_drive("enter", "n", last, first, drive, run, eye)
				check((r.cell as Vector2).y + reach <= plane + 0.0001, "%s %dx: the last drawn frame going in is wholly behind the wall (%.2f tiles past it)" % [def, speed, (r.cell as Vector2).y + reach - plane])
				check(PortalView13.clip_hull(rect, "n", plane, r.cell, reach, 0.6, 40.0).size() == 0, "%s %dx: and nothing of it is drawn" % [def, speed])
				# and it was drawn going in for the whole drive: every frame between is at least partly outside until it is gone
				var prev := 1.0e9
				for t in range(first, last + 1, speed):
					var c := (PortalView13.ring_drive("enter", "n", t, first, drive, run, eye).cell as Vector2).y
					check(c <= prev + 0.0001, "%s %dx: it only ever moves into the mouth" % [def, speed])
					prev = c


# ---------------------------------------------------------------- turning
func test_vehicles_turn_at_a_rate_that_suits_their_size() -> void:
	var small := {"def": "ifv"}
	var big := {"def": "a_mb_leviathan"}
	check(Trips13.turn_rate(big) < Trips13.turn_rate(small) or Trips13.turn_rate(big) == Trips13.turn_rate(small) / 1.0, "bigger machines never turn faster")
	check(Trips13.turn_rate(small) <= deg_to_rad(Trips13.TURN_DEG) + 0.0001, "a one-bay vehicle turns at most the base rate")
	var f := 0.0
	var steps := 0
	var rate := Trips13.turn_rate(small) * SimWorld.DT
	var prev := 0.0
	while absf(angle_difference(f, PI * 0.5)) > 0.0001 and steps < 1000:
		f = PortalView13.turn_toward(f, PI * 0.5, rate)
		check(absf(angle_difference(prev, f)) <= rate + 0.0001, "never more than the rate in one frame")
		prev = f
		steps += 1
	check(steps > 4, "a quarter turn is not one frame (%d steps)" % steps)
	check_near(float(steps) * SimWorld.DT, (PI * 0.5) / Trips13.turn_rate(small), SimWorld.DT * 1.5, "and takes the time the rate says")
	check_near(PortalView13.turn_toward(3.0, -3.0, 0.1), wrapf(3.1, -PI, PI), 0.0001, "the short way round across pi")


# ---------------------------------------------------------------- B-028: moving parts
func _info(look: String) -> Dictionary:
	return {"pid": 7, "look": look, "rubble": false, "green": look == "service", "zone": "n", "origin": Vector2(3, -6)}


func test_doors_close_over_three_seconds_and_open_again_by_game_time() -> void:
	var anim := {}
	var rate := Vector2(3.0, 4.0)
	var tick := 1000
	var frame := 10
	PortalView13.step_anim(anim, [_info("service")], tick, frame, rate)
	check_eq(float(anim[7].leaf), 0.0, "first sight in service: open")
	check_eq(float(anim[7].boom), 7.0, "and the booms up")
	var seen := []
	var shut_at := -1
	for k in 200:   # the link is cut: look blocked
		tick += 1
		frame += 1
		PortalView13.step_anim(anim, [_info("blocked")], tick, frame, rate)
		if shut_at < 0 and float(anim[7].leaf) >= 8.0:
			shut_at = k + 1
		if k % 20 == 0:
			seen.append(snappedf(float(anim[7].leaf), 0.01))
	check(shut_at > 0, "the leaves shut")
	check_near(float(shut_at) * SimWorld.DT, 3.0, 0.4, "over about 3 seconds of game time (9 frames at 3 a second, %d ticks)" % shut_at)
	check(float(seen[1]) > 0.0 and float(seen[1]) < 8.0, "seen part-way, not jumping")
	check_eq(float(anim[7].boom), 0.0, "the booms are down")
	var before := float(anim[7].leaf)
	PortalView13.step_anim(anim, [_info("blocked")], tick, frame + 1, rate)
	check_eq(float(anim[7].leaf), before, "a paused game (same tick) moves nothing")
	for k in 200:   # reopened
		tick += 1
		frame += 1
		PortalView13.step_anim(anim, [_info("service")], tick, frame, rate)
	check_eq(float(anim[7].leaf), 0.0, "reopened: the leaves are open again")
	check_eq(float(anim[7].boom), 7.0, "and the booms are up again")


func test_a_portal_not_being_watched_shows_the_finished_position_and_never_replays() -> void:
	var anim := {}
	PortalView13.step_anim(anim, [_info("service")], 100, 5, Vector2(3, 4))
	# the floor was not drawn for 40 frames and the link was cut meanwhile
	PortalView13.step_anim(anim, [_info("blocked")], 400, 45, Vector2(3, 4))
	check_eq(float(anim[7].leaf), 8.0, "coming back: shut already")
	check_eq(float(anim[7].boom), 0.0, "booms already down")
	var loaded := {}
	PortalView13.step_anim(loaded, [_info("blocked")], 5000, 1, Vector2(3, 4))
	check_eq(float(loaded[7].leaf), 8.0, "a loaded game starts at the finished position")
	var back := {}
	PortalView13.step_anim(back, [_info("blocked")], 900, 50, Vector2(3, 4))
	PortalView13.step_anim(back, [_info("service")], 800, 51, Vector2(3, 4))
	check_eq(float(back[7].leaf), 0.0, "a clock that went back (load) resets instead of playing")


func test_every_moving_part_is_listed_for_its_states_and_plays() -> void:
	var launch: Array = PortalView13.parts(_info("launch")).sorted
	var blocked: Array = PortalView13.parts(_info("blocked")).sorted
	var service: Array = PortalView13.parts(_info("service")).sorted
	var by := func(list: Array) -> Dictionary:
		var m := {}
		for p in list:
			m[String(p.name).trim_suffix("_n")] = String(p.mode)
		return m
	var l: Dictionary = by.call(launch)
	var b: Dictionary = by.call(blocked)
	var s: Dictionary = by.call(service)
	for part in ["belt", "fan_blades", "beacon", "booth_launch", "cab_ok"]:
		check_eq(l.get(part, ""), "anim", "launch plays " + part)
	check_eq(l.get("leaf_w", ""), "leaf", "launch has door leaves")
	check_eq(l.get("boom_a", ""), "boom", "and booms")
	check_eq(s.get("booth_service", ""), "anim", "service: booth operators")
	check_eq(s.get("cab_ok", ""), "anim", "service: cab lamp")
	check_eq(b.get("cab_alarm", ""), "anim", "blocked: the cab alarm blinks")
	check_eq(b.get("sig_out_red", ""), "blink", "blocked: the outer lane lamp blinks")
	check_eq(b.get("sig_inn_red", ""), "blink", "blocked: the inner lane lamp blinks")
	check_eq(s.get("sig_out_green", ""), "still", "service: lamps steady green")
	var rec := {"frames": 3, "hz": 4.0}
	var frames := {}
	for k in 60:
		frames[PortalView13.frame_of(rec, "anim", float(k) / 30.0, {})] = true
	check_eq(frames.size(), 3, "a 3-frame sheet shows all 3 frames over 2 s")
	var lit := 0
	var dark := 0
	for k in 60:
		if PortalView13.frame_of({"frames": 1}, "blink", float(k) / 30.0, {}) < 0:
			dark += 1
		else:
			lit += 1
	check(lit > 10 and dark > 10, "a blinking lamp is lit and dark (%d lit, %d dark)" % [lit, dark])
	check_eq(PortalView13.frame_of({"frames": 9}, "leaf", 0.0, {"leaf": 3.4}), 3, "a leaf shows the whole frame nearest")


# ---------------------------------------------------------------- B-027: words
func test_shell_and_fit_say_different_things() -> void:
	check(PortalView13.stage_words("shell") != PortalView13.stage_words("fit"), "two stages, two labels")
	check(PortalView13.stage_words("shell").contains("LINING"), "the shell is the lining")


func test_cancel_of_a_trip_driving_to_its_bay_says_so() -> void:
	var w := _world()
	var p := _pair(w)
	if not check(not p.is_empty(), "a linked pair"):
		return
	do_cmd(w, 0, _send(w, p.a, p.ifv, p.b))
	_until(w, 4000, func(): return _trip(w).get("phase", "") == "to_bay")
	var t := _trip(w)
	if not check(not t.is_empty(), "driving to its bay"):
		return
	var why: String = w.preview_command({"type": "network13_cancel_trip", "issuer": 0, "building_id": int(p.b.id), "trip_id": int(t.id)})
	check(why.contains("driving to its bay"), "the refusal says where it is (%s)" % why)
	check(not why.contains("already arrived"), "it has not arrived")


# ---------------------------------------------------------------- B-029 (portal part, words only)
func test_a_lined_link_says_so_at_its_portal() -> void:
	var w := _world()
	var p := _pair(w)
	if not check(not p.is_empty(), "a linked pair"):
		return
	var floor: Dictionary = p.a.understrike_floors[0]
	var work := {}
	for x in floor.works:
		if String(x.get("template", "")) == "portal":
			work = x
	if not check(not work.is_empty(), "a portal wing"):
		return
	var open := PortalView13.info(w, floor, work)
	check(not bool(open.lined) and String(open.label) == "", "an open unlined link: no label")
	w.sys_state.network13.links[int(p.lid)].lined = true
	var lined := PortalView13.info(w, floor, work)
	check(bool(lined.lined) and String(lined.label) == "LINED LINK", "a lined link is labelled (%s)" % String(lined.label))
