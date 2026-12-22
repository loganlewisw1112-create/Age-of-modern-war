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
const Works = preload("res://sim/systems/understrike_works11.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const PortalView13 = preload("res://presentation/view/portal_view13.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")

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
	# a point of the roof 0.6 tiles inside the tunnel that lands on the ring's rim (1.4 tiles across, 34.3 px up on the plane): hidden
	var behind_on_rim := _scr_n(0.8, -0.6, 15.1)
	check(behind_on_rim.distance_to(_scr_n(1.4, 0.0, 34.3)) < 0.5, "(the test point does land on the rim)")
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
	# the body is inside the opening but taller than the estimate: up to 60 px high, and out beyond the estimated end
	for c in [-0.8, -0.4, 0.0, 0.4, 0.8]:
		for a in [0.0, 0.2, 0.9, 1.4, 3.0]:
			for z in [0.0, 1.0, 35.0, 60.0]:
				check(_kept(cut, _scr_n(c, a, z)), "kept: across %.2f, %.1f out, %.0f px up" % [c, a, z])
	# the floor corners of the vehicle: the opening has a flat floor now, so they lie inside it
	check(_kept(cut, _scr_n(0.8, 0.1, 1.0)), "the floor corner beside the mouth is kept (a vehicle stands on the opening's flat floor)")
	check(_kept(cut, _scr_n(-0.8, 0.1, 1.0)), "on both sides")
	# the shadow on the floor in front of the wall
	check(_kept(cut, _scr_n(0.9, 2.0, 0.0)), "the shadow on the room's floor is kept")
	# the cut follows the opening: a point on the plane just outside its lower right, beyond the floor chord (1.09 tiles), is not kept
	check(not _kept(cut, _scr_n(1.25, 0.0, 2.0)), "the wall's rim below the arc, beyond the floor corner, is not covered")
	# behind the plane: hidden wherever it would land on the ring or wall, not only below the floor line
	for p in [_scr_n(1.45, 0.0, 34.3), _scr_n(0.0, 0.0, 34.3 + 54.88 + 12.0), _scr_n(2.2, 0.0, 20.0), _scr_n(1.3, 0.0, 70.0)]:
		check(not _kept(cut, p), "ring and wall pixels are not covered (%s)" % str(p))
	# the Leviathan (measured body, B-031): everything of it in front of the wall's plane is kept whole (tracks, sides, cutter head, shadow), and nothing behind
	# the plane is drawn outside the opening (never a head floating over the wall beside the ring). Both halves hold for every usable vehicle in
	# test_every_usable_vehicle_including_the_leviathan_is_whole_in_front_and_cut_only_by_the_opening.
	var lb := PortalView13.body("a_mb_leviathan")
	var big = PortalView13.clip_hull(rect, "n", 0.0, Vector2(0, 0.2), 3.7, float(lb.hw), float(lb.h))
	for c in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for z in [0.0, 1.0, 30.0, 60.0, 84.0 if c == 0.0 else 60.0]:
			check(_kept(big, _scr_n(c, 0.0, z)), "Leviathan: in front of the wall kept: across %.1f, %.0f px up" % [c, z])
	check(_kept(big, _scr_n(1.1, 2.0, 0.0)), "Leviathan: its shadow in front of the wall is kept")
	for p in [_scr_n(1.45, 0.0, 34.3), _scr_n(1.0, 0.0, 100.0), _scr_n(0.0, 0.0, 34.3 + 54.88 + 12.0), _scr_n(1.6, 0.0, 80.0), _scr_n(-1.6, 0.0, 120.0)]:
		check(not _kept(big, p), "Leviathan: ring and wall pixels beside the opening are not covered (%s)" % str(p))
	check(PortalView13.clip_hull(rect, "n", 0.0, Vector2(0, 4.0), 3.6, 1.6, 150.0).size() == 4, "an oversize box wholly in front: the whole picture")
	check(PortalView13.clip_hull(rect, "n", 0.0, Vector2(0, -4.0), 3.6, 1.6, 150.0).is_empty(), "an oversize box wholly behind: nothing")
	# the cut is on the plane's own line: pixels the opening sweeps in front of the wall, far out, are kept
	check(_kept(cut, _scr_n(0.0, 8.0, 10.0)), "far out in the room")
	# a west wing: same behaviour along x
	var wcut = PortalView13.clip_hull(rect, "w", 0.0, Vector2(0.3, 0), 1.1, 0.5, 36.0)
	for c in [-0.9, 0.0, 0.9]:
		check(_kept(wcut, Vector2((1.0 - c) * 32.0, (1.0 + c) * 16.0 - 60.0)), "west wing: kept in front of its wall (across %.1f)" % c)


## B-031 (owner decision 2026-12-16): the ring is bigger so the whole Leviathan passes. The view's opening is the art's opening (5.6 m round, centre 3.5 m
## up, cut by the floor), and the measured model bounds of the Leviathan lie inside it with room to spare.
func test_the_view_opening_is_the_art_ring_and_the_leviathan_fits_it() -> void:
	var po = load("res://tools/art/g13_floor_portal.gd")
	check_eq(PortalView13.OPEN_R * 4.0, float(po.EYE_R), "the view's radius is the art's ring radius (m)")
	check(absf(PortalView13.OPEN_RZ - float(po.EYE_R) * 9.8) < 0.01, "the same radius upright, 9.8 px a metre")
	check(absf(PortalView13.OPEN_ZC - float(po.EYE_Z) * 9.8) < 0.01, "the centre's height")
	var chord := sqrt(float(po.EYE_R) * float(po.EYE_R) - float(po.EYE_Z) * float(po.EYE_Z)) / 4.0
	check(absf(PortalView13.OPEN_CHORD - chord) < 0.001, "half the floor chord: %.4f tiles" % chord)
	# measured MB-10: crawler outer corner 4.06 m across at the floor, cutter r 4.1 m centred 4.6 m up (tools/art/g12_borer_models.gd mb10)
	var ez := float(po.EYE_Z)
	var er := float(po.EYE_R)
	check(er - sqrt(4.06 * 4.06 + ez * ez) >= 0.2, "the crawler corner is at least 0.2 m inside the ring (%.2f m)" % (er - sqrt(4.06 * 4.06 + ez * ez)))
	check(er - (absf(4.6 - ez) + 4.1) >= 0.3, "the cutter head is at least 0.3 m inside the ring (%.2f m)" % (er - (absf(4.6 - ez) + 4.1)))
	check(4.06 * 2.0 < 2.0 * PortalView13.OPEN_CHORD * 4.0, "its width is less than the opening's width at the floor")
	var lev := PortalView13.body("a_mb_leviathan")
	check(float(lev.hw) <= PortalView13.OPEN_CHORD and float(lev.h) <= PortalView13.OPEN_ZC + PortalView13.OPEN_RZ, "the Leviathan fits the opening by the measured table")
	check(float(lev.hw) < 1.2 and float(lev.hw) > 0.9, "and its measured half width is about one tile, not the bay guess of 2.2 (%.3f)" % float(lev.hw))


## B-031: every vehicle that can use a link is measured (not guessed from its bay count), fits the opening, is whole in front of the wall and is cut only by
## the opening behind it; the Leviathan too. A def with no measurement falls back to a size the opening takes, so it is never shaved by a guess.
func test_every_usable_vehicle_including_the_leviathan_is_whole_in_front_and_cut_only_by_the_opening() -> void:
	for def in Trips13.HALF_LEN.keys():
		check(PortalView13.BODY.has(def), "%s has a measured body" % def)
	var rect := Rect2(Vector2(-500, -500), Vector2(1000, 800))
	var defs: Array = Trips13.HALF_LEN.keys() + ["a_def_with_no_measurement"]
	for def in defs:
		var b := PortalView13.body(def)
		var hw := float(b.hw)
		var h := float(b.h)
		check(hw <= PortalView13.OPEN_CHORD and h <= PortalView13.OPEN_ZC + PortalView13.OPEN_RZ, "%s fits the opening (hw %.3f, h %.1f)" % [def, hw, h])
		var half := 1.0 + hw   # a half length; the cut must not depend on the guess
		var cut := PortalView13.clip_hull(rect, "n", 0.0, Vector2(0.0, 0.2), half, hw, h)   # straddling the wall: nose behind it
		# every point of the vehicle in front of the plane is kept (sides, roof, floor corners, shadow)
		for c in [-hw, -hw * 0.5, 0.0, hw * 0.5, hw]:
			for a in [0.0, 0.5, 2.0]:
				for z in [0.0, h * 0.5, h if absf(c) < 0.01 else h * 0.5]:   # the top is on the centre line (a round cutter head has no top corner)
					check(_kept(cut, _scr_n(c, a, z)), "%s: in front kept: across %.2f, %.1f out, %.0f px up" % [def, c, a, z])
		check(_kept(cut, _scr_n(hw + 0.1, 3.0, 0.0)), "%s: its shadow beside it is kept" % def)
		# nothing over the ring or the wall: points just outside the opening on the plane, and well above and beside it
		for p in [_scr_n(1.45, 0.0, 34.3), _scr_n(0.0, 0.0, 34.3 + 54.88 + 8.0), _scr_n(2.0, 0.0, 30.0), _scr_n(1.25, 0.0, 2.0)]:   # (the left side is the sweep of the opening toward the room, where the picture is kept)
			check(not _kept(cut, p), "%s: wall and ring pixels are not covered (%s)" % [def, str(p)])
		check(PortalView13.clip_hull(rect, "n", 0.0, Vector2(0.0, 2.0 * half + 0.1), half, hw, h).size() == 4, "%s: wholly in front: the whole picture" % def)
		check(PortalView13.clip_hull(rect, "n", 0.0, Vector2(0.0, -2.0 * half), half, hw, h).is_empty(), "%s: wholly behind: nothing" % def)
	# the Leviathan's own corners: the lower outer corner of a crawler stands in the opening at the plane, never outside it
	var lev := PortalView13.body("a_mb_leviathan")
	var lcut := PortalView13.clip_hull(rect, "n", 0.0, Vector2(0.0, 0.2), 3.7, float(lev.hw), float(lev.h))
	check(_kept(lcut, _scr_n(float(lev.hw), 0.0, 1.0)), "Leviathan: the crawler's lower outer corner on the plane is kept")
	check(_kept(lcut, _scr_n(-float(lev.hw), 0.0, 1.0)), "and the other one")
	check(_kept(lcut, _scr_n(0.0, 0.0, 84.0)), "and the top of the cutter head")
	check(_kept(lcut, _scr_n(0.7, 0.0, 70.0)), "and the shoulder of the head")


## B-034: the last sliver does not pop. A vehicle driving into the ring (the game's own drive) is drawn through the opening after its body is inside; the
## picture used to be dropped whole at the end, a bright sliver gone in one step. What is drawn (area of the cut picture x how lit) now falls in small
## steps, and the last step that draws anything is nearly black.
func test_the_last_sliver_of_a_vehicle_entering_the_ring_does_not_pop() -> void:
	var eye := Vector2(9.5, -6.0)
	for def in Trips13.HALF_LEN.keys():
		var b := PortalView13.body(def)
		var half := float(Trips13.HALF_LEN[def])
		var u := {"def": def}
		var run := Trips13.run_tiles(u)
		var drive := Trips13.drive_ticks(u)
		var plane := eye.y - 0.8
		var masses: Array = []
		for t in drive + 1:
			var r := PortalView13.ring_drive("enter", "n", t, 0, drive, run, eye)
			var cell: Vector2 = r.cell
			var at := Vector2((cell.x - cell.y) * 32.0 - half * 32.0, (cell.x + cell.y) * 16.0 - 130.0)
			var mass := 0.0
			for pc in PortalView13.ring_pieces(Rect2(at, Vector2(half * 64.0, 150.0)), "n", plane, cell, half, float(b.hw), float(b.h), eye.x, run - Trips13.EMERGE_CLEAR - half):
				var lit := 0.0
				for cc in pc.cols:
					lit += (cc as Color).r * (cc as Color).a
				mass += _area(pc.pts) * lit / float(pc.cols.size())
			masses.append(mass)
		var peak := 0.0
		for m in masses:
			peak = maxf(peak, m)
		var peak_at := masses.find(peak)
		var rising := 0
		var last := 0.0
		for k in masses.size():
			if k > peak_at + 1 and masses[k] > masses[k - 1] + 0.5:
				rising += 1
			if masses[k] > 0.0:
				last = masses[k]
		check(peak > 0.0, "%s: something is drawn while it enters" % def)
		check(last <= 0.02 * peak, "%s: the last thing drawn is nearly dark: %.0f of a peak %.0f" % [def, last, peak])
		check(rising == 0, "%s: once it is going in, what is drawn only falls (no step back up)" % def)


## The light of one drawn pixel: the piece that holds the screen point `p`, its vertex colours interpolated; null when nothing is drawn there.
func _colour_at(pieces: Array, p: Vector2):
	for pc in pieces:
		var pts: PackedVector2Array = pc.pts
		for k in range(1, pts.size() - 1):
			var a := pts[0]
			var b := pts[k]
			var c := pts[k + 1]
			var d := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
			if absf(d) < 0.000001:
				continue
			var u := ((b.y - c.y) * (p.x - c.x) + (c.x - b.x) * (p.y - c.y)) / d
			var v := ((c.y - a.y) * (p.x - c.x) + (a.x - c.x) * (p.y - c.y)) / d
			if u >= -0.0001 and v >= -0.0001 and u + v <= 1.0001:
				var cols: PackedColorArray = pc.cols
				return cols[0] * u + cols[k] * v + cols[k + 1] * (1.0 - u - v)
	return null


## The owner's rule for the fade into a link: what is in front of the wall plane keeps full light and full opacity at every drive position; only what has gone
## behind the plane darkens, the deeper the darker. Every vehicle in the table, both tunnel directions, in and out. A point of the body is a (across, along, up)
## triple projected to the screen; "in front" is its true along-the-tunnel position, nothing estimated.
func test_the_part_in_front_of_the_plane_is_drawn_at_full_light_and_alpha_at_every_drive_position() -> void:
	var zones := {"n": Vector2(9.5, -6.0), "w": Vector2(-5.2, 6.5)}
	var rect := Rect2(Vector2(-1500, -1500), Vector2(3000, 3000))
	var tested := 0
	for zone in zones:
		var eye: Vector2 = zones[zone]
		var west: bool = zone == "w"
		var plane := (eye.x if west else eye.y) - 0.8
		for def in Trips13.HALF_LEN.keys():
			var b := PortalView13.body(def)
			var hw := float(b.hw)
			var h := float(b.h)
			var half := float(Trips13.HALF_LEN[def])
			var body_half := maxf(half - hw, 0.3)   # the body is shorter than its picture
			var u := {"def": def}
			var run := Trips13.run_tiles(u)
			var drive := Trips13.drive_ticks(u)
			var lead := run - Trips13.EMERGE_CLEAR - half
			for kind in ["enter", "emerge"]:
				for t in range(0, drive + 1, maxi(1, drive / 40)):
					var r := PortalView13.ring_drive(kind, zone, t, 0, drive, run, eye)
					var cell: Vector2 = r.cell
					var across_c := cell.y if west else cell.x
					var pieces := PortalView13.ring_pieces(rect, zone, plane, cell, half, hw, h, across_c, lead)
					for da in [-1.0, -0.5, 0.0, 0.5, 1.0]:
						var along: float = (cell.x if west else cell.y) + da * body_half
						if along < plane:
							continue
						for c in [-hw, 0.0, hw]:
							for z in [0.0, h * 0.5, h if absf(c) < 0.01 else h * 0.5]:
								var wx: float = along if west else across_c + c
								var wy: float = across_c + c if west else along
								var p := Vector2((wx - wy) * 32.0, (wx + wy) * 16.0 - z)
								var col = _colour_at(pieces, p)
								tested += 1
								if col == null:
									check(false, "%s %s %s t%d: a point in front of the plane is not drawn (along %.2f, plane %.2f)" % [zone, kind, def, t, along, plane])
								else:
									var cc: Color = col
									check(cc.r > 0.999 and cc.g > 0.999 and cc.b > 0.999 and cc.a > 0.999, "%s %s %s t%d: a point in front of the plane is at full light and alpha, not %s (along %.2f, plane %.2f)" % [zone, kind, def, t, str(cc), along, plane])
	check(tested > 5000, "enough points were tested: %d" % tested)


## Behind the plane it darkens with depth: on the widest side of the body (where the depth is known exactly) the light is 1 at the plane and falls strictly
## to black and clear; the lane's centre line, which a sideways offset of up to hw could put in front, keeps its light that much longer; far inside nothing is left.
func test_behind_the_plane_the_light_falls_with_depth_to_nothing() -> void:
	var plane := 0.0
	for def in ["a_mb_leviathan", "a_mb_atlas", "ifv"]:
		var b := PortalView13.body(def)
		var hw := float(b.hw)
		var half := float(Trips13.HALF_LEN[def])
		var cell := Vector2(0.0, -half * 0.6)   # more than half is behind the plane
		var rect := Rect2(Vector2((cell.x - cell.y) * 32.0 - half * 32.0, (cell.x + cell.y) * 16.0 - 130.0), Vector2(half * 64.0, 190.0))
		var pieces := PortalView13.ring_pieces(rect, "n", plane, cell, half, hw, float(b.h), 0.0)
		var last := 2.0
		var seen := 0
		for d in [0.0, 0.2, 0.5, 0.9, 1.4, 1.9]:
			var col = _colour_at(pieces, _scr_n(hw, -d, float(b.h) * 0.3))   # x = hw: the widest side, so its along-the-tunnel place is exactly -d
			if col == null:
				continue
			seen += 1
			var cc: Color = col
			check(cc.r <= last + 0.0001, "%s: %.1f tiles behind is no lighter than before (%.3f after %.3f)" % [def, d, cc.r, last])
			check(d == 0.0 or absf(cc.r - PortalView13.fade_at(d).r) < 0.08, "%s: %.1f tiles behind has the fade's light (%.3f, wanted %.3f)" % [def, d, cc.r, PortalView13.fade_at(d).r])
			if d >= 0.5:
				check(cc.r < 0.4, "%s: %.1f tiles behind is clearly darker (%.3f)" % [def, d, cc.r])
			if d >= PortalView13.FADE_DEPTH:
				check(cc.a < 0.01, "%s: and clear at the end" % def)
			last = cc.r
		check(seen >= 2, "%s: the part behind the plane is drawn through the opening (%d points)" % [def, seen])
		var deep := Vector2(0.0, -8.0)
		var rect2 := Rect2(Vector2((deep.x - deep.y) * 32.0 - half * 32.0, (deep.x + deep.y) * 16.0 - 130.0), Vector2(half * 64.0, 150.0))
		check(PortalView13.ring_pieces(rect2, "n", plane, deep, half, hw, float(b.h), 0.0).is_empty(), "%s: far inside, nothing is drawn" % def)


## A machine working a link (the Leviathan boring, the Atlas lining) stands at the mouth's eye with its cutter past the wall plane. Nothing of it may be drawn over
## the ring or the wall beside the opening: it is cut by the same region, and what is behind the plane darkens with depth.
func test_a_machine_working_at_the_mouth_is_cut_by_the_ring_and_not_painted_over_the_wall() -> void:
	var eye := Vector2(9.5, -6.0)
	var plane := eye.y - 0.8
	for def in ["a_mb_leviathan", "a_mb_atlas"]:
		var b := PortalView13.body(def)
		var half := float(Trips13.HALF_LEN[def])
		var ring := PortalView13.cut_for("n", eye, eye, half)
		check(not ring.is_empty(), "%s at the eye is cut by the ring" % def)
		if ring.is_empty():
			continue
		var cell := eye
		var rect := Rect2(Vector2((cell.x - cell.y) * 32.0 - half * 32.0, (cell.x + cell.y) * 16.0 - 130.0), Vector2(half * 64.0, 190.0))
		var pieces := PortalView13.ring_pieces(rect, "n", float(ring.plane), cell, half, float(b.hw), float(b.h), (ring.key_cell as Vector2).x, float(ring.lead))
		check(not pieces.is_empty(), "%s: something is drawn" % def)
		for q in [[1.45, 0.0, 34.3], [0.0, 0.0, 34.3 + 54.88 + 8.0], [2.0, 0.0, 30.0], [1.25, 0.0, 2.0]]:   # (the left side is the sweep of the opening toward the room, where the picture is kept)
			var p := Vector2((eye.x + q[0] - plane - q[1]) * 32.0, (eye.x + q[0] + plane + q[1]) * 16.0 - q[2])
			check(_colour_at(pieces, p) == null, "%s: the wall or ring at %s is not painted over" % [def, str(q)])
		# its cutter is past the plane: that part is dark, the part in front is lit
		var front = _colour_at(pieces, Vector2((eye.x - plane - 0.5) * 32.0, (eye.x + plane + 0.5) * 16.0 - float(b.h) * 0.3))
		check(front != null and (front as Color).r > 0.999, "%s: the part in front of the wall is fully lit" % def)


func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[(i + 1) % poly.size()]
		a += p.x * q.y - q.x * p.y
	return absf(a) * 0.5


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


# ---------------------------------------------------------------- B-061: the alarm beacon on the door header
func test_the_blocked_alarm_beacon_sits_on_the_header_and_shows_only_when_blocked() -> void:
	for look in ["dig", "shell", "fit", "launch", "service"]:
		var names := []
		for p in PortalView13.parts(_info(look)).sorted:
			names.append(String(p.name))
		check(not ("beacon_red_n" in names), "%s: no red alarm beacon" % look)
	var modes := {}
	for p in PortalView13.parts(_info("blocked")).sorted:
		modes[String(p.name)] = String(p.mode)
	check_eq(modes.get("beacon_red_n", ""), "flash", "blocked: the red beacon flashes between its two drawn frames")
	for zone in ["n", "w"]:
		var info := _info("blocked")
		info.zone = zone
		var boxes: Array = PortalView13.part_boxes(info, "beacon_red_" + zone, {})
		var gantry: Array = PortalView13.part_boxes(info, "leaf_w_" + zone, {})   # the door leaves stand 10 m tall
		check_eq(boxes.size(), 1, "%s: one ground box for the beacon" % zone)
		if boxes.size() != 1 or gantry.size() != 1:
			continue
		var bx: Rect2 = boxes[0].rect
		var gx: Rect2 = Rect2(Vector2(0.75, 4.17), Vector2(3.5, 0.22))   # the door header: the top of the shut leaves (hinge line y 4.28), north frame, tiles from the origin (B-074)
		if zone == "w":
			gx = Rect2(Vector2(gx.position.y, gx.position.x), Vector2(gx.size.y, gx.size.x))
		gx.position += (info.origin as Vector2)
		check(gx.encloses(bx), "%s: the beacon's box %s sits on the header %s" % [zone, bx, gx])
		check(float(boxes[0].h) > float(gantry[0].h), "%s: and stands above the header (%.1f m over %.1f m)" % [zone, float(boxes[0].h), float(gantry[0].h)])


## B-074: the drawn housing stands on the door header, 10 m up, mid-door, in both views: the foot of its opaque pixels (unlit frame) is on the screen point of
## the header's top centre, and well clear of the gantry beam over the lanes, where it was baked and where it read as a lamp at the wall foot behind a rail.
func test_the_blocked_beacon_is_drawn_on_the_door_header_in_both_views() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_portal/manifest.json"))
	for zone in ["n", "w"]:
		var info := _info("blocked")
		info.zone = zone
		var name: String = "beacon_red_" + zone
		var rec: Dictionary = man.props[name]
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/art/g13_portal/" + String(rec.file)))
		var w := int(rec.w)
		var foot := -1
		var xs := 0.0
		var n := 0
		for y in img.get_height():
			for x in range(w, 2 * w):
				if img.get_pixel(x, y).a > 0.99:
					foot = maxi(foot, y)
					xs += float(x - w)
					n += 1
		check(n > 30, "%s: the unlit housing has solid pixels (%d)" % [zone, n])
		if n == 0:
			continue
		var at := PortalView13.part_at(info, name, rec)
		var drawn := at + Vector2(xs / float(n), float(foot) + 1.0)
		var o: Vector2 = info.origin
		var hd := Vector2(2.5, 4.28) if zone == "n" else Vector2(4.28, 2.5)
		var gd := Vector2(2.5, 9.0) if zone == "n" else Vector2(9.0, 2.5)
		var header := Vector2((o.x + hd.x - o.y - hd.y) * 32.0, (o.x + hd.x + o.y + hd.y) * 16.0 - 10.0 * 9.8)
		var beam := Vector2((o.x + gd.x - o.y - gd.y) * 32.0, (o.x + gd.x + o.y + gd.y) * 16.0 - 10.0 * 9.8)
		check(absf(drawn.x - header.x) <= 4.0 and absf(drawn.y - header.y) <= 6.0, "%s: the housing's foot %s is on the door header's top %s" % [zone, drawn, header])
		check(drawn.distance_to(beam) > 60.0, "%s: and not on the gantry beam over the lanes %s" % [zone, beam])
	check_eq(PortalView13.mount_shift("n", "gantry_2_n"), Vector2.ZERO, "a part with no MOUNT is drawn where it was baked")


## B-077: a vehicle on the floor is the hi-def frame, opaque on screen and drawn once: tests/test_floor_hd13.gd (A34).


## B-076: every vehicle class the unit data has (move_class vehicle: any of them can be parked on a floor and sent through a link) darkens into the mouth
## like the Leviathan and the IFV: the last drawn tick of its carried drive is nearly black, so nothing lit is left to pop, in both views.
func _vehicle_defs() -> Array:
	var out: Array = []
	for id in Content.ids("units"):
		if String(Content.unit(String(id)).get("move_class", "")) == "vehicle":
			out.append(String(id))
	out.sort()
	return out


func test_every_vehicle_class_darkens_into_the_mouth_and_never_pops_lit() -> void:
	var rect := Rect2(Vector2(-1500, -1500), Vector2(3000, 3000))
	var looked := 0
	var bad: Array = []
	for def in _vehicle_defs():
		var u := {"def": def}
		var b := PortalView13.body(def)
		var half := Trips13.half_len(u)
		var run := Trips13.run_tiles(u)
		var run_v := maxf(run, PortalView13.carry_run(half, float(b.h)))
		var ticks := ceili(float(Trips13.drive_ticks(u)) * run_v / run)
		for zone in ["n", "w"]:
			var eye := Vector2(9.5, -6.0) if zone == "n" else Vector2(-5.2, 6.5)
			var plane := (eye.x if zone == "w" else eye.y) - 0.8
			for t in range(ticks, -1, -1):   # back from the end to the last tick anything is drawn
				var r := PortalView13.ring_drive("enter", zone, t, 0, ticks, run_v, eye)
				var cell: Vector2 = r.cell
				var pieces := PortalView13.ring_pieces(rect, zone, plane, cell, half, float(b.hw), float(b.h), cell.y if zone == "w" else cell.x, 0.0)
				if pieces.is_empty():
					continue
				var lit := 0.0
				var bl := maxf(half - float(b.hw), 0.3)
				var lane: float = cell.y if zone == "w" else cell.x
				for da in [-1.0, 0.0, 1.0]:   # the body's roof on its centre line at both ends and the middle, and the middle of its end toward the camera
					for zz in [float(b.h), float(b.h) * 0.5]:
						var along: float = (cell.x if zone == "w" else cell.y) + (da if zz == float(b.h) else 1.0) * bl
						var wx: float = along if zone == "w" else lane
						var wy: float = lane if zone == "w" else along
						var col = _colour_at(pieces, Vector2((wx - wy) * 32.0, (wx + wy) * 16.0 - zz))
						if col != null:
							lit = maxf(lit, (col as Color).r)
				looked += 1
				if lit > 0.06 or t == ticks:
					bad.append("%s %s t%d/%d light %.3f" % [def, zone, t, ticks, lit])
				break
	check(looked > 20, "vehicle classes looked at: %d" % (looked / 2))
	check(bad.is_empty(), "the last drawn picture of every class is nearly black, never a lit body that then vanishes: %s" % [bad.slice(0, 8)])


func test_the_red_beacon_sprite_has_a_lit_and_an_unlit_frame_with_the_housing_in_both() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_portal/manifest.json"))
	for o in ["n", "w"]:
		var rec: Dictionary = man.props["beacon_red_" + o]
		check_eq(int(rec.frames), 2, "%s: the sheet holds two frames" % o)
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/art/g13_portal/" + String(rec.file)))
		var w := int(rec.w)
		var stat := []
		for f in 2:
			var solid := 0
			var soft := 0
			var red := 0
			for y in img.get_height():
				for x in range(f * w, f * w + w):
					var c := img.get_pixel(x, y)
					if c.a > 0.99:
						solid += 1
						if c.r > 0.75 and c.g < 0.3 and c.b < 0.3:
							red += 1
					elif c.a > 0.0 and c.r > c.g + 0.15:   # a red see-through pixel is glow (a grey one is a steel edge)
						soft += 1
			stat.append([solid, soft, red])
		check(int(stat[0][0]) > 60 and int(stat[1][0]) > 60, "%s: the housing is drawn in both frames (%s)" % [o, stat])
		check(int(stat[0][1]) > 40 and int(stat[0][2]) > 8, "%s: lit: a red lens and a glow (%s)" % [o, stat[0]])
		check(int(stat[1][1]) == 0 and int(stat[1][2]) == 0, "%s: unlit: a dark lens and no glow (%s)" % [o, stat[1]])
	var seen := {}
	for k in 60:
		seen[PortalView13.frame_of({"frames": 2}, "flash", float(k) / 30.0, {})] = true
	check(seen.has(0) and seen.has(1) and not seen.has(-1), "the flash shows frame 0 and frame 1 and never draws nothing (%s)" % [seen.keys()])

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


# ---------------------------------------------------------------- B-042: draw order of the portal's parts against a machine
## The oracle does not use the code under test: every solid (a part's box, a machine's oriented box) is sampled in 3D, projected with the floor's own
## projection ((x - y) * 32, (x + y) * 16 - 9.8 z), and per screen bucket the point nearest the camera (largest x + y along the view ray) is kept. Where two
## solids share buckets and one is nearer in all of them, that one must be drawn second.
func _solid(corner_pts: Array, z_m: float) -> Dictionary:
	var b := {}
	var zs: Array = []
	var zn := maxi(1, int(ceil(z_m / 0.5)))
	for k in zn + 1:
		zs.append(z_m * float(k) / float(zn))
	for p in corner_pts:
		for z in zs:
			var key := Vector2i(floori((p.x - p.y) * 32.0 / 8.0), floori(((p.x + p.y) * 16.0 - 9.8 * float(z)) / 8.0))
			var d: float = p.x + p.y
			if not b.has(key) or float(b[key]) < d:
				b[key] = d
	return b


func _box_points(r: Rect2) -> Array:
	var pts: Array = []
	var nx := maxi(1, int(ceil(r.size.x / 0.2)))
	var ny := maxi(1, int(ceil(r.size.y / 0.2)))
	for a in nx + 1:
		for c in ny + 1:
			pts.append(r.position + Vector2(r.size.x * float(a) / float(nx), r.size.y * float(c) / float(ny)))
	return pts


func _oriented_points(cell: Vector2, facing: float, half_len: float, hw: float) -> Array:
	var pts: Array = []
	var dir := Vector2.from_angle(facing)
	var side := Vector2(-dir.y, dir.x)
	var nl := maxi(1, int(ceil(half_len * 2.0 / 0.2)))
	var nw := maxi(1, int(ceil(hw * 2.0 / 0.2)))
	for a in nl + 1:
		for c in nw + 1:
			pts.append(cell + dir * (-half_len + 2.0 * half_len * float(a) / float(nl)) + side * (-hw + 2.0 * hw * float(c) / float(nw)))
	return pts


## +1: `u` must be drawn after `p`; -1: before; 0: no requirement (no shared pixels, or each is nearer somewhere).
func _must(u: Dictionary, p: Dictionary) -> int:
	var shared := 0
	var u_front := 0
	var p_front := 0
	for k in u:
		if p.has(k):
			shared += 1
			if float(u[k]) > float(p[k]) + 0.02:
				u_front += 1
			elif float(p[k]) > float(u[k]) + 0.02:
				p_front += 1
	if shared < 12 or (u_front > 0 and p_front > 0):
		return 0
	return 1 if u_front > 0 else (-1 if p_front > 0 else 0)


## Screen area (px squared) the outlines of a unit's box and a part's boxes share: boxes that only touch share none, however many 8 px buckets their common edge crosses.
func _share_area(ubox: Dictionary, boxes: Array) -> float:
	var total := 0.0
	var us := PortalView13._screen_of(ubox.rect, float(ubox.h))
	for bx in boxes:
		for poly in Geometry2D.intersect_polygons(us, PortalView13._screen_of(bx.rect, float(bx.h))):
			var area := 0.0
			for k in poly.size():
				area += (poly[k] as Vector2).x * (poly[(k + 1) % poly.size()] as Vector2).y - (poly[(k + 1) % poly.size()] as Vector2).x * (poly[k] as Vector2).y
			total += absf(area) * 0.5
	return total


func _order_case(v, info: Dictionary, anim: Dictionary, def: String, cell: Vector2, facing: float, key_cell: Vector2, use_boxes: bool, stats: Dictionary) -> void:
	var items: Array = []
	var solids: Array = []
	var areas: Array = []
	for part in PortalView13.parts(info).sorted:
		if not v.man.has(part.name):
			continue
		var boxes := PortalView13.part_boxes(info, String(part.name), anim)
		areas.append(boxes)
		items.append([v.key_of(info, String(part.name)), part.name, boxes, "p"])
		var pb := {}
		for bx in boxes:
			var sol := _solid(_box_points(bx.rect), float(bx.h))
			for k in sol:
				pb[k] = maxf(float(pb.get(k, -1.0e9)), float(sol[k]))
		solids.append(pb)
	var slot := {"unit": {"def": def, "id": 1, "bays": 2}, "cell": cell, "facing": facing}
	var ubox := PortalView13.slot_box(slot)
	var body := PortalView13.body(def)
	var inside: Dictionary = {}   # parts whose ground box the machine's box overlaps: no box order exists, the keys decide, and the oracle is not asked
	var bi := 0
	for part in PortalView13.parts(info).sorted:
		if v.man.has(part.name):
			for bx in PortalView13.part_boxes(info, String(part.name), anim):
				if (bx.rect as Rect2).intersects(ubox.rect):
					inside[bi] = true
			bi += 1
	var usolid := _solid(_oriented_points(cell, facing, Trips13.half_len(slot.unit), float(body.hw)), float(body.h) / 9.8)
	items.append([key_cell.x + key_cell.y, "UNIT", ubox, "u"])
	items.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var out: Array = PortalView13.order_items(items) if use_boxes else items
	var at := {}
	for k in out.size():
		at[String(out[k][1])] = k
	# the solids are listed in the order the parts were appended: rebuild the pairing by name
	var names: Array = []
	for part in PortalView13.parts(info).sorted:
		if v.man.has(part.name):
			names.append(String(part.name))
	for n in names.size():
		var need := _must(usolid, solids[n])
		if need == 0 or _share_area(ubox, areas[n]) < 40.0:
			continue
		if inside.has(n):
			stats.overlap += 1
			continue
		stats.pairs += 1
		var ok := (int(at["UNIT"]) > int(at[names[n]])) == (need > 0)
		if not ok:
			stats.bad += 1
			var tag := "%s/%s/%s" % [names[n], def, info.look]
			stats.by[tag] = int(stats.by.get(tag, 0)) + 1
			if stats.first.is_empty():
				stats.first = "%s %s at %s facing %.2f key %s: %s must be drawn %s the unit" % [def, info.zone, str(cell), facing, str(key_cell), names[n], "before" if need > 0 else "after"]


func _order_run(use_boxes: bool) -> Dictionary:
	var v := PortalView13.new()
	v.load_art()
	var stats := {"pairs": 0, "bad": 0, "first": "", "cases": 0, "overlap": 0, "by": {}}
	for zone in ["n", "w"]:
		var o := Vector2(20, 30)
		var west: bool = zone == "w"
		for look in ["launch", "service", "blocked"]:
			var info := {"zone": zone, "origin": o, "look": look, "green": look == "service", "rubble": false, "pid": 1}
			var anim := {"leaf": PortalView13.LEAF_SHUT if look == "blocked" else 0.0, "boom": PortalView13.BOOM_UP if look == "service" else 0.0}
			var eye := o + (Vector2(0.8, 2.5) if west else Vector2(2.5, 0.8))
			for def in (["a_mb_leviathan", "ifv"] if west or look != "launch" else ["a_mb_leviathan", "a_mb_atlas", "ifv", "a_cg_apc", "a_mb_delver"]):
				for dir_s in [-1.0, 1.0]:
					for t in 33:
						var along := -3.0 + 0.5 * float(t)
						var cell := o + (Vector2(along, 2.5) if west else Vector2(2.5, along))
						var facing: float = (0.0 if dir_s > 0.0 else PI) if west else PI * 0.5 * dir_s
						for kc in [cell, eye]:
							stats.cases += 1
							_order_case(v, info, anim, def, cell, facing, kc, use_boxes, stats)
	return stats


func test_a_machine_is_drawn_over_every_part_that_is_behind_it_and_under_every_part_in_front_at_all_drive_positions() -> void:
	var by_key := _order_run(false)
	check(int(by_key.pairs) > 1000, "the oracle finds many ordered pairs (%d over %d cases, %d more skipped where the boxes overlap)" % [by_key.pairs, by_key.cases, by_key.overlap])
	check(int(by_key.bad) > 0, "the one-key order is wrong somewhere (it is the bug): %d bad pairs, first: %s" % [by_key.bad, by_key.first])
	var fixed := _order_run(true)
	check(int(fixed.bad) == 0, "with the boxes: %d of %d ordered pairs wrong, first: %s; by part %s" % [fixed.bad, fixed.pairs, fixed.first, str(fixed.by)])


## ---------------------------------------------------------------- B-045 / B-046: solid darkening by the true depth of every part
## A body point `(c across, a along, z up)` of a vehicle whose centre is `cell`, as a screen point (the view's projection, 9.8 px a metre already in `z`).
func _body_pt(zone: String, cell: Vector2, c: float, a: float, z: float) -> Vector2:
	var west := zone == "w"
	var wx: float = cell.x + (a if west else c)
	var wy: float = cell.y + (c if west else a)
	return Vector2((wx - wy) * 32.0, (wx + wy) * 16.0 - z)


## The body box as the view sees it: half length of the box (the picture's half length less the half width), the sample points of its faces.
func _box_samples(zone: String, cell: Vector2, half: float, hw: float, h: float) -> Array:
	var bl := maxf(half - hw, 0.3)
	var out: Array = []
	for fa in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for c in [-hw, 0.0, hw]:
			for z in [0.0, h * 0.5, h]:
				if not (z == h or c == hw or fa == 1.0):
					continue   # only the faces the camera sees: the top, the side toward it, the end toward it (the others are hidden behind them)
				# a hair inside the face: a point exactly on an edge belongs to two faces whose depths agree there only up to rounding
				var cc: float = c if c == hw else c * 0.97
				var ff: float = fa if fa == 1.0 else fa * 0.97
				var zz: float = lerpf(z, h * 0.5, 0.04)
				if z == h and c != hw and fa != 1.0:
					zz = h
				var ex := cc / (PortalView13.OPEN_R - 0.06)
				var ez := (zz - PortalView13.OPEN_ZC) / (PortalView13.OPEN_RZ - 2.0)
				if ex * ex + ez * ez > 1.0:
					continue   # a corner of the box outside the round opening (the Leviathan's top corner): its picture is round there and the wall's sweep cuts it, in front too
				out.append({"along": ff * bl, "p": _body_pt(zone, cell, cc, ff * bl, zz), "z": zz, "c": cc})
	return out


## Every vehicle in the table, both tunnel directions: the light of the sampled body points of the drive, `kind` in or out, tick by tick as the game drives it
## (the same call the floor view makes: ring_pieces with the drive's own slack).
func _drive_samples(def: String, zone: String, kind: String, t: int) -> Dictionary:
	var eye: Vector2 = Vector2(-5.2, 6.5) if zone == "w" else Vector2(9.5, -6.0)
	var plane := (eye.x if zone == "w" else eye.y) - 0.8
	var b := PortalView13.body(def)
	var half := float(Trips13.HALF_LEN[def])
	var u := {"def": def}
	var run := Trips13.run_tiles(u)
	var drive := Trips13.drive_ticks(u)
	var r := PortalView13.ring_drive(kind, zone, t, 0, drive, run, eye)
	var cell: Vector2 = r.cell
	var rect := Rect2(Vector2(-3000, -3000), Vector2(6000, 6000))
	var across_c := cell.y if zone == "w" else cell.x
	var pieces := PortalView13.ring_pieces(rect, zone, plane, cell, half, float(b.hw), float(b.h), across_c, run - Trips13.EMERGE_CLEAR - half)
	return {"pieces": pieces, "cell": cell, "plane": plane, "half": half, "hw": float(b.hw), "h": float(b.h), "drive": drive, "run": run}


func test_the_vehicle_stays_opaque_while_it_darkens() -> void:
	var seen := 0
	var bad := 0
	var first := ""
	for zone in ["n", "w"]:
		for def in Trips13.HALF_LEN.keys():
			var drive := Trips13.drive_ticks({"def": def})
			for kind in ["enter", "emerge"]:
				for t in range(0, drive + 1, maxi(1, drive / 60)):
					var d := _drive_samples(def, zone, kind, t)
					for pc in d.pieces:
						for cc in pc.cols:
							seen += 1
							if (cc as Color).a < 0.999:
								bad += 1
								if first == "":
									first = "%s %s %s t%d alpha %.3f" % [zone, kind, def, t, (cc as Color).a]
	check(seen > 5000, "enough vertices looked at: %d" % seen)
	check(bad == 0, "every vertex of every drawn piece is opaque (the tunnel behind never shows through): %d of %d are not, first: %s" % [bad, seen, first])


## A point of the body that is truly deeper than 0.4 tiles behind the plane is visibly darker than one at the plane, for every vehicle, every drive position,
## including the Leviathan's rear (its depth was read from the screen x with a lateral bound, so its rear stayed lit while inside the hole). Not drawn is allowed
## only where the light is nearly gone anyway.
## Whether a body point `depth` tiles behind the wall plane is seen through the opening: its line of sight toward the camera (+x and +y alike, 32 px up for every tile)
## meets the wall's plane inside the round opening (with a margin of a few pixels). A point outside it is hidden by the wall and must not be drawn.
func _seen_through_hole(cell: Vector2, zone: String, s: Dictionary, depth: float) -> bool:
	var across_c: float = cell.y if zone == "w" else cell.x
	var hit_x: float = across_c + float(s.c) + depth - across_c
	var hit_z: float = float(s.z) + 32.0 * depth
	var ex := hit_x / (PortalView13.OPEN_R - 0.06)
	var ez := (hit_z - PortalView13.OPEN_ZC) / (PortalView13.OPEN_RZ - 2.0)
	return ex * ex + ez * ez <= 1.0 and hit_z >= 2.0


func test_every_part_deeper_than_a_third_of_a_tile_is_visibly_darker_by_its_own_depth() -> void:
	var tested := 0
	var bad := 0
	var first := ""
	for zone in ["n", "w"]:
		for def in Trips13.HALF_LEN.keys():
			var drive := Trips13.drive_ticks({"def": def})
			for kind in ["enter", "emerge"]:
				for t in range(0, drive + 1, maxi(1, drive / 50)):
					var d := _drive_samples(def, zone, kind, t)
					var west: bool = zone == "w"
					for s in _box_samples(zone, d.cell, d.half, d.hw, d.h):
						var along_w: float = (d.cell.x if west else d.cell.y) + float(s.along)
						var depth: float = d.plane - along_w
						if depth <= 0.4:
							continue
						tested += 1
						var col = _colour_at(d.pieces, s.p)
						var want := PortalView13.fade_at(depth).r
						if col != null and (col as Color).r > want + 0.05:
							bad += 1
							if first == "":
								first = "%s %s %s t%d: a point (across %.2f, along %.2f, up %.0f) %.2f tiles behind the plane has light %.2f (the fade says %.2f)" % [zone, kind, def, t, s.c, s.along, s.z, depth, (col as Color).r, want]
						if col == null and depth < 0.5 and _seen_through_hole(d.cell, zone, s, depth):
							bad += 1
							if first == "":
								first = "%s %s %s t%d: a point %.2f tiles behind is not drawn" % [zone, kind, def, t, depth]
	check(tested > 3000, "enough points tested: %d" % tested)
	check(bad == 0, "no deep point is lit: %d of %d are, first: %s" % [bad, tested, first])


## Entering and emerging are mirror images: at the same place along the tunnel the same body point has the same light.
func test_enter_and_emerge_are_lit_the_same_at_the_same_place() -> void:
	var tested := 0
	var bad := 0
	var first := ""
	for zone in ["n", "w"]:
		for def in Trips13.HALF_LEN.keys():
			var drive := Trips13.drive_ticks({"def": def})
			for t in range(0, drive + 1, maxi(1, drive / 30)):
				var a := _drive_samples(def, zone, "enter", t)
				var e := _drive_samples(def, zone, "emerge", drive - t)
				for s in _box_samples(zone, a.cell, a.half, a.hw, a.h):
					var p2: Vector2 = s.p + (_body_pt(zone, e.cell, 0.0, 0.0, 0.0) - _body_pt(zone, a.cell, 0.0, 0.0, 0.0))
					var ca = _colour_at(a.pieces, s.p)
					var ce = _colour_at(e.pieces, p2)
					tested += 1
					var la: float = -1.0 if ca == null else (ca as Color).r
					var le: float = -1.0 if ce == null else (ce as Color).r
					if absf(la - le) > 0.02:
						bad += 1
						if first == "":
							first = "%s %s t%d: enter %.3f, emerge %.3f" % [zone, def, t, la, le]
	check(tested > 3000, "enough points tested: %d" % tested)
	check(bad == 0, "enter and emerge are lit alike at the same place: %d of %d differ, first: %s" % [bad, tested, first])


## Between two neighbouring ticks of the drive no part of the vehicle changes its light by more than a small step, and none appears or vanishes while still lit.
func test_no_part_jumps_in_light_between_neighbouring_ticks() -> void:
	var tested := 0
	var bad := 0
	var first := ""
	var worst := 0.0
	for zone in ["n", "w"]:
		for def in Trips13.HALF_LEN.keys():
			var drive := Trips13.drive_ticks({"def": def})
			for kind in ["enter", "emerge"]:
				var last := {}
				var last_cell := Vector2.ZERO
				for t in drive + 1:
					var d := _drive_samples(def, zone, kind, t)
					var now := {}
					var k := 0
					for s in _box_samples(zone, d.cell, d.half, d.hw, d.h):
						var col = _colour_at(d.pieces, s.p)
						now[k] = -1.0 if col == null else (col as Color).r
						if last.has(k):
							var a: float = last[k]
							var b: float = now[k]
							tested += 1
							var step := absf(maxf(a, 0.0) - maxf(b, 0.0))
							# the fall's own slope: a cubic to black over at least 0.9 tiles (the drive's shortest slack) moves 3.3 / 0.9 of the light a tile
							var allowed := 3.7 * float(d.run) / float(d.drive) + 0.02
							worst = maxf(worst, step / allowed)
							var depth: float = d.plane - ((d.cell.x if zone == "w" else d.cell.y) + float(s.along))
							var depth0: float = d.plane - ((last_cell.x if zone == "w" else last_cell.y) + float(s.along))
							var hidden_by_wall: bool = (depth > 0.0 and not _seen_through_hole(d.cell, zone, s, depth)) or (depth0 > 0.0 and not _seen_through_hole(last_cell, zone, s, depth0))   # the wall's own edge takes a point away: not a pop of light
							if not hidden_by_wall and (step > allowed or (minf(a, b) < 0.0 and maxf(a, b) > 0.08)):
								bad += 1
								if first == "":
									first = "%s %s %s t%d (c %.2f al %.2f z %.0f dep %.2f): %.2f to %.2f" % [zone, kind, def, t, s.c, s.along, s.z, depth, a, b]
						k += 1
					last = now
					last_cell = d.cell
	check(tested > 20000, "enough point steps looked at: %d" % tested)
	check(bad == 0, "first %s; %d of %d; worst %.2f; no light step beyond the fall's own slope, nothing appears or vanishes lit" % [first, bad, tested, worst])


## B-052: the picture of a vehicle's drive goes on past the sim's own end (the sim's run leaves it a few hundredths of a tile behind the plane) until it is as
## dark as the tunnel floor there, and comes out of the dark by the same path, so the vehicle is never darker than the floor under it.
func _carried(def: String) -> Dictionary:
	var u := {"def": def}
	var b := PortalView13.body(def)
	var run := Trips13.run_tiles(u)
	var run_v := maxf(run, PortalView13.carry_run(float(Trips13.HALF_LEN[def]), float(b.h)))
	var base := Trips13.drive_ticks(u)
	return {"run": run_v, "ticks": ceili(float(base) * run_v / run), "base": base, "b": b, "half": float(Trips13.HALF_LEN[def])}


func test_the_carried_drive_ends_in_the_dark_and_enter_and_emerge_are_the_same_path() -> void:
	var rect := Rect2(Vector2(-1500, -1500), Vector2(3000, 3000))
	var ended := 0
	for zone in ["n", "w"]:
		var eye := Vector2(9.5, -6.0) if zone == "n" else Vector2(-5.2, 6.5)
		var plane := (eye.x if zone == "w" else eye.y) - 0.8
		for def in Trips13.HALF_LEN.keys():
			var c := _carried(def)
			check(int(c.ticks) >= int(c.base), "%s: the picture's drive is never shorter than the sim's" % def)
			var end := PortalView13.ring_drive("enter", zone, int(c.ticks), 0, int(c.ticks), float(c.run), eye)
			var cell: Vector2 = end.cell
			var across := cell.y if zone == "w" else cell.x
			check(PortalView13.ring_pieces(rect, zone, plane, cell, float(c.half), float(c.b.hw), float(c.b.h), across, 0.0).is_empty(), "%s %s: nothing of it is left at the end of the carried drive" % [def, zone])
			var last := PortalView13.ring_drive("enter", zone, int(c.ticks) - 1, 0, int(c.ticks), float(c.run), eye)
			var lc: Vector2 = last.cell
			var lit := 0.0
			var bl := maxf(float(c.half) - float(c.b.hw), 0.3)
			var lane := lc.y if zone == "w" else lc.x
			var pieces := PortalView13.ring_pieces(rect, zone, plane, lc, float(c.half), float(c.b.hw), float(c.b.h), lane, 0.0)
			for da in [-1.0, 0.0, 1.0]:   # the body's roof, centre line, at both ends and the middle
				var along: float = (lc.x if zone == "w" else lc.y) + da * bl
				var wx: float = along if zone == "w" else lane
				var wy: float = lane if zone == "w" else along
				var col = _colour_at(pieces, Vector2((wx - wy) * 32.0, (wx + wy) * 16.0 - float(c.b.h)))
				if col != null:
					lit = maxf(lit, (col as Color).r)
			check(lit < 0.03, "%s %s: one tick before the end the last of it is nearly black (%.3f)" % [def, zone, lit])
			for t in range(0, int(c.ticks) + 1, maxi(1, int(c.ticks) / 23)):
				var en := PortalView13.ring_drive("enter", zone, t, 0, int(c.ticks), float(c.run), eye)
				var em := PortalView13.ring_drive("emerge", zone, int(c.ticks) - t, 0, int(c.ticks), float(c.run), eye)
				ended += 1
				check((en.cell as Vector2).distance_to(em.cell) < 0.0001, "%s %s: tick %d of enter and of emerge are one place" % [def, zone, t])
	check(ended > 100, "the paths were compared (%d)" % ended)


func test_a_vehicle_is_never_darker_than_the_tunnel_floor_at_its_own_depth() -> void:
	var rect := Rect2(Vector2(-1500, -1500), Vector2(3000, 3000))
	var tested := 0
	var worst := 0.0
	for zone in ["n", "w"]:
		var west: bool = zone == "w"
		var eye := Vector2(9.5, -6.0) if not west else Vector2(-5.2, 6.5)
		var plane := (eye.x if west else eye.y) - 0.8
		for def in Trips13.HALF_LEN.keys():
			var c := _carried(def)
			var bl := maxf(float(c.half) - float(c.b.hw), 0.3)
			for t in range(0, int(c.ticks) + 1, maxi(1, int(c.ticks) / 30)):
				var r := PortalView13.ring_drive("enter", zone, t, 0, int(c.ticks), float(c.run), eye)
				var cell: Vector2 = r.cell
				var lane := cell.y if west else cell.x
				var pieces := PortalView13.ring_pieces(rect, zone, plane, cell, float(c.half), float(c.b.hw), float(c.b.h), lane, 0.0)
				for da in [-0.9, 0.0, 0.9]:
					var along: float = (cell.x if west else cell.y) + da * bl
					var depth := plane - along
					var wx: float = along if west else lane
					var wy: float = lane if west else along
					var col = _colour_at(pieces, Vector2((wx - wy) * 32.0, (wx + wy) * 16.0 - float(c.b.h)))   # the top of the body
					if col == null:
						continue
					var floor_lit := PortalView13.fade_at(depth).r   # the tunnel floor's light at that depth (FADE_DEPTH)
					tested += 1
					worst = maxf(worst, floor_lit - (col as Color).r)
					check((col as Color).r >= floor_lit - 0.02, "%s %s tick %d: the roof at depth %.2f is %.3f, the floor there %.3f" % [def, zone, t, depth, (col as Color).r, floor_lit])
	check(tested > 200, "points compared (%d)" % tested)


# ---------------------------------------------------------------- B-052 (fx20): a vehicle the sim holds in its last second
const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")


## A bare view on `w` showing floor 0 of `e`: enough for _update_ring, which only reads the world (A27: it asks Trips13.emerge_block, a pure query, and nothing else from the sim's gates).
func _view_on(w: SimWorld, e: Dictionary) -> Node2D:
	var v: Node2D = UnderFloorView.new()
	v.mv = {"_world": w}
	v.entrance_id = int(e.id)
	v.floor_index = 0
	return v


func _picture_of(v: Node2D, id: int) -> bool:
	for s in v._entering:
		if int(s.unit.id) == id:
			return true
	return false


## Puts a hold on the far floor (kind "raid": the floor is raided; "hall": another trip vehicle's drive crosses the one to the bay) and lifts it again.
func _hold_on(w: SimWorld, p: Dictionary, kind: String, on: bool) -> void:
	var fb: Dictionary = p.b.understrike_floors[0]
	if kind == "raid":
		if on:
			fb.raid = {"owner": 1, "strength": 2, "pressure": 0}
		else:
			fb.erase("raid")
		return
	var blockers: Array = (fb.vehicles as Array).filter(func(v): return int(v.get("id", 0)) == HALL_BLOCKER_ID)
	if not on:
		for v in blockers:
			(fb.vehicles as Array).erase(v)
		return
	Floor11._ensure_positions(p.b)
	var target: Vector2 = Floor11.BAYS[(fb.vehicles as Array).size() % Floor11.BAYS.size()]
	var other: Dictionary = (p.ifv as Dictionary).duplicate(true)
	other.id = HALL_BLOCKER_ID
	other.ufp = target
	other.uorder = {"type": "hold", "net13_clear": -2, "target": target + Vector2(0.5, 0), "floor_id": int(fb.id), "path": []}   # a lane-clearing order: its drive is a claim on the hall (A25); "hold" keeps it standing
	(fb.vehicles as Array).append(other)


const HALL_BLOCKER_ID := 987654


## Runs the trip to the second before it would come out of B, with the far floor held by `kind` for `hold_ticks` (-1: no hold), and returns
## {pictures_total, pictures_while_held: ticks at which the emerge picture was drawn, held_by_sim: the sim kept the vehicle in the link or at the portal
## while the hold was on, emerged, released_at}.
func _held_run(w: SimWorld, p: Dictionary, v: Node2D, hold_ticks: int, kind := "raid") -> Dictionary:
	var ifv: Dictionary = p.ifv
	var out := {"pictures_while_held": 0, "pictures_total": 0, "emerged": false, "released_at": -1, "held_by_sim": false, "ring_ticks": 0}
	var held := false
	var after := 0
	do_cmd(w, 0, _send(w, p.a, ifv, p.b))
	var window := 0
	for i in 6000:
		var trip := _trip(w)
		if trip.is_empty():
			break
		var near := String(trip.phase) in ["in_link", "at_portal", "held"] and int(trip.dir) > 0
		if hold_ticks >= 0 and near and window == 0:
			var left := ceili(float(int(w.sys_state.network13.links[int(p.lid)].length) * 1000 - int(trip.pos)) / float(maxi(1, int(trip.step))))
			if left <= v._carry(trip.unit).ext + 20:
				_hold_on(w, p, kind, true)   # the far floor is held just before the last second
				held = true
				window = w.tick
		if window > 0 and held and w.tick - window >= hold_ticks:
			_hold_on(w, p, kind, false)
			held = false
			out.released_at = w.tick
		w.step()
		v._update_ring(w)
		var t2 := _trip(w)
		if held and not t2.is_empty() and (String(t2.phase) in ["at_portal", "held"] or t2.has("arriving")) and not t2.has("emerge"):
			out.held_by_sim = true
		if v._ring.has(int(ifv.id)):
			out.ring_ticks += 1   # the sim's own emerge (trip.emerge) is drawn through the ring record
		if _picture_of(v, int(ifv.id)):
			out.pictures_total += 1
			if held:
				out.pictures_while_held += 1
		if _trip(w).is_empty() or _trip(w).has("emerge"):
			out.emerged = true
		if out.emerged and (out.released_at >= 0 or hold_ticks < 0):
			after += 1
			if after >= 6:
				break   # a few ticks of the sim's own drive out of the ring are drawn too
	return out


func test_without_a_hold_the_emerge_picture_is_drawn_before_the_sim_brings_the_vehicle_out() -> void:
	var w := _world()
	var p := _pair(w)
	if not check(not p.is_empty(), "a linked pair"):
		return
	var v := _view_on(w, p.b)
	var r := _held_run(w, p, v, -1)
	check(int(r.pictures_total) >= 3, "the picture is drawn for the ticks before it comes out (%s)" % str(r))
	check(bool(r.emerged), "and the sim does bring it out (%s)" % str(r))
	v.free()


func test_no_emerge_picture_starts_while_the_sim_holds_the_vehicle_at_a_raided_floor() -> void:
	var w := _world()
	var p := _pair(w)
	if not check(not p.is_empty(), "a linked pair"):
		return
	var v := _view_on(w, p.b)
	var r := _held_run(w, p, v, 120, "raid")
	check(r.released_at >= 0, "the hold was made in the last second and then lifted (%s)" % str(r))
	check(bool(r.held_by_sim), "the sim really kept the vehicle back while the floor was raided (else this test proves nothing) (%s)" % str(r))
	check_eq(int(r.pictures_while_held), 0, "no picture of it driving out while the far floor is raided (the sim keeps it in the link)")
	check(bool(r.emerged) and int(r.ring_ticks) >= 3, "and once the raid is over the sim brings it out and the drive is drawn (%s)" % str(r))
	v.free()


func test_no_emerge_picture_starts_while_the_sim_holds_the_vehicle_for_another_vehicles_drive_in_the_hall() -> void:
	var w := _world()
	var p := _pair(w)
	if not check(not p.is_empty(), "a linked pair"):
		return
	var v := _view_on(w, p.b)
	var r := _held_run(w, p, v, 120, "hall")
	check(r.released_at >= 0, "the hold was made in the last second and then lifted (%s)" % str(r))
	check(bool(r.held_by_sim), "the sim really kept the vehicle back for the other vehicle's drive (A25) (%s)" % str(r))
	check_eq(int(r.pictures_while_held), 0, "no picture of it driving out while the sim holds it (A25 hall gate)")
	check(bool(r.emerged) and int(r.ring_ticks) >= 3, "and once the way is clear the sim brings it out and the drive is drawn (%s)" % str(r))
	v.free()


## A27: the by-name mirror of the sim's gates (SIM_GATES, sim.call) is gone; _pre_emerge asks Trips13.emerge_block, which is a plain call, so a rename fails to parse.
func test_the_view_asks_emerge_block_and_mirrors_no_sim_gate_by_name() -> void:
	var src := FileAccess.get_file_as_string("res://presentation/view/under_floor_view.gd")
	check(src.contains("Trips13.emerge_block(w, trip, _asked)"), "_pre_emerge asks Trips13.emerge_block")
	for gate in ["_lane_busy", "_hall_busy", "_floor_closed", "SIM_GATES", "sim.call("]:
		check(not src.contains(gate), "the view no longer mentions %s" % gate)


# ---------------------------------------------------------------- A26 (fx22): the eye of a west portal
func _west_work(w: SimWorld, e: Dictionary) -> Dictionary:
	var floor: Dictionary = e.understrike_floors[0]
	var work := {"id": w._new_id(), "kind": "wing", "template": Links13.PORTAL, "origin": Vector2i(-6, 4), "size": Vector2i(5, 6),
		"cells": [], "doors": [], "done": 0, "state": "done", "shored": []}
	if not floor.has("works"):
		floor.works = []
	floor.works.append(work)
	Links13.on_portal_built(w, e, floor, work)
	return work


func test_a_west_portals_eye_in_the_view_is_the_swapped_bay_and_is_the_sims_eye() -> void:
	var w := _world()
	var e := _bunker(w, false)
	if not check(not e.is_empty(), "a bunker"):
		return
	var work := _west_work(w, e)
	var info := PortalView13.info(w, e.understrike_floors[0], work)
	check_eq(String(info.zone), "w", "a wing with its origin below the wall line is a west wing")
	var bay: Vector2 = Content13.template(Links13.PORTAL).bay
	check_eq(info.eye as Vector2, Vector2(work.origin) + Vector2(bay.y, bay.x), "the view's eye is origin + (bay.y, bay.x) (A26)")
	check_eq(info.eye as Vector2, Links13.eye(w, int(work.id)), "and it is the sim's own eye (Links13.eye), so the picture meets the art's mouth")
	var n := Links13.build_portal_now(w, e, e.understrike_floors[0], 3)
	var ni := PortalView13.info(w, e.understrike_floors[0], Works.find_work(e.understrike_floors[0], n))
	check_eq(ni.eye as Vector2, Links13.eye(w, n), "a north portal's eye is unchanged")


# ---------------------------------------------------------------- A27 (B-066): the view only reads the sim
## Every Trips13, Links13 and Network13 function the bunker view, the portal view and the Network page call. Each was read in full (with what it
## calls) by fx27 on 2026-12-17: none writes the world, an entity, a floor, a trip, a link or an order. Not on this list = the view must not call it.
const PURE_SIM_CALLS := {
	"Trips13": ["emerge_block", "half_len", "run_tiles", "drive_ticks", "turn_rate", "exit_angle", "portal_zone", "find_route", "_bays", "_end_at",
		"_lane_count", "_last_portal", "_lift_ok",
		"is_carrier", "goods_of", "passenger_of", "portal_view"],   # fx68: each read in full with _def, _where, _net, _sorted, _goods_total, carrier_unit, Floor11.find_unit, Freight13.load_max / carrier_data / pallet_size: reads only (B-144 deck art)
	"Links13": ["arriving", "eye", "route", "usable"],
	"Network13": ["_unit_name", "bay_refusal", "bunker_list", "bunker_name", "busy", "cancel_via", "page_data", "plays", "portal_on", "trip_of"],
}
const VIEW_SOURCES := ["res://presentation/view/portal_view13.gd", "res://presentation/view/under_floor_view.gd", "res://presentation/hud/network_page13.gd"]


func test_the_views_call_only_pure_sim_functions() -> void:
	var calls := {}
	var rx := RegEx.new()
	rx.compile("\\b(Trips13|Links13|Network13)\\.([A-Za-z_0-9]+)\\s*\\(")
	var by_name := RegEx.new()
	by_name.compile("\\.(call|callv|call_deferred)\\(\\s*\"(_?[a-z_0-9]+)\"")
	for path in VIEW_SOURCES:
		var f := FileAccess.open(path, FileAccess.READ)
		if not check(f != null, "can read %s" % path):
			continue
		var src := f.get_as_text()
		for line in src.split("\n"):
			var code := String(line).split("#")[0]   # comments mention functions by name
			for m in rx.search_all(code):
				calls["%s.%s" % [m.get_string(1), m.get_string(2)]] = path
			for m in by_name.search_all(code):
				calls["call:" + m.get_string(2)] = path   # a function called by its name: the audit cannot see what it is
	check(calls.size() >= 20, "the scan found the calls (%d)" % calls.size())
	for key in calls:
		var parts: PackedStringArray = String(key).split(".")
		check(parts.size() == 2 and (PURE_SIM_CALLS.get(parts[0], []) as Array).has(parts[1]),
			"%s (%s) is not on the list of pure functions: a view must not call it (read it, and if it writes nothing add it to PURE_SIM_CALLS)" % [key, str(calls[key]).get_file()])
	var scripts := {"Trips13": load("res://sim/systems/trips13.gd"), "Links13": load("res://sim/systems/links13.gd"), "Network13": load("res://sim/systems/network13.gd")}
	for cls in PURE_SIM_CALLS:
		var have: Array = (scripts[cls] as GDScript).get_script_method_list().map(func(m): return String(m.name))
		for fn in PURE_SIM_CALLS[cls]:
			check(have.has(fn), "%s.%s is on the pure list and exists" % [cls, fn])


## A27 (B-066): the open bunker view changes nothing in the sim. The same match, with an idle vehicle standing in the arrival lane, once with the view
## updating every step and once without: equal hashes at every step (before the fix the view's lane check sent the idle vehicle away early).
func _lane_run(with_view: bool) -> Array:
	var w := _world()
	var p := _pair(w)
	if p.is_empty():
		return []
	var fb: Dictionary = p.b.understrike_floors[0]
	var eye: Vector2 = Links13.eye(w, int(p.pb))
	var idle: Dictionary = (p.ifv as Dictionary).duplicate(true)   # the probe of reva5 (B-066): an idle vehicle two tiles inside the chamber
	idle.id = w._new_id()
	idle.erase("uorder")
	idle.ufp = Vector2(eye.x, minf(eye.y + 2.0, 0.0))
	idle.ufloor = int(fb.id)
	(fb.vehicles as Array).append(idle)
	var v := _view_on(w, p.b)
	do_cmd(w, 0, _send(w, p.a, p.ifv, p.b))
	var hashes: Array = []
	for i in 2500:
		w.step()
		if with_view:
			v._update_ring(w)
		hashes.append(w.state_hash())
	v.free()
	return hashes


func test_the_open_view_does_not_change_the_sim_with_an_idle_vehicle_in_the_lane() -> void:
	var off := _lane_run(false)
	var on := _lane_run(true)
	if not check(off.size() == 2500 and on.size() == 2500, "both runs happened"):
		return
	var first := -1
	for i in 2500:
		if off[i] != on[i]:
			first = i
			break
	check_eq(first, -1, "equal hashes with and without the view (first difference at step %d)" % first)


## ---------------------------------------------------------------- B-078: the open leaves and a vehicle passing them
## The sim drives a borer to its eye along a door column a tile off the eye (1.5 or 3.5 tiles across from the wing's origin, not the eye's 2.5:
## fx36 probe and fixture), so the Leviathan's box (1.0 tile half width) reaches over an open leaf (west 0.75-0.97, east 4.03-4.25 across): the
## ground boxes overlap, the keys decided, and the west leaf (key 6.0) was drawn over the drum once the machine's centre had driven past y 3.
## A leaf is a thin plane on its side of the door: a vehicle whose body reaches half a tile or more along it is in front of the west leaf (its centre is east of it;
## in the west view south of it) and behind the east one, in both views, at every place the two share pixels.
func test_the_open_leaves_sort_against_a_vehicle_passing_them_in_both_views() -> void:
	var v := PortalView13.new()
	v.load_art()
	var o := Vector2(20, 30)
	for zone in ["n", "w"]:
		var west: bool = zone == "w"
		var seen := {}
		var bad := 0
		var first := ""
		for look in ["launch", "service"]:
			var info := {"zone": zone, "origin": o, "look": look, "green": look == "service", "rubble": false, "pid": 1}
			var anim := {"leaf": 0.0, "boom": PortalView13.BOOM_UP if look == "service" else 0.0}
			var items: Array = []
			for part in PortalView13.parts(info).sorted:
				if v.man.has(part.name):
					items.append([v.key_of(info, String(part.name)), String(part.name), PortalView13.part_boxes(info, String(part.name), anim), "p"])
			for leaf_side in ["w", "e"]:
				var leaf: String = "leaf_%s_%s" % [leaf_side, zone]
				if not check(v.man.has(leaf), "%s: the leaf's sprite is in the manifest" % leaf):
					continue
				var leaf_boxes := PortalView13.part_boxes(info, leaf, anim)
				var lr: Rect2 = leaf_boxes[0].rect
				for def in ["a_mb_leviathan", "a_mb_atlas", "ifv"]:
					for across in [1.5, 2.0, 2.5, 3.0, 3.5]:   # the sim's lanes, the eye's and between: every centre is between the leaves' faces (0.97, 4.03)
						for t in 41:
							var along := -1.0 + 0.25 * float(t)
							var rel := Vector2(across, along)
							var cell: Vector2 = o + (Vector2(rel.y, rel.x) if west else rel)
							for facing in [PI * 0.5, -PI * 0.5, -0.611, -2.531]:   # in, out, the sim's sideways steps onto the eye (fx36 probe and fixture)
								var dn := Vector2.from_angle(facing)
								var f: float = Vector2(dn.y, dn.x).angle() if west else facing   # the west frame swaps x and y
								var ubox := PortalView13.slot_box({"unit": {"def": def, "id": 1, "bays": 2}, "cell": cell, "facing": f})
								if _share_area(ubox, leaf_boxes) < 40.0:
									continue
								var reach: float = (minf(ubox.rect.end.x, lr.end.x) - maxf(ubox.rect.position.x, lr.position.x)) if west \
										else (minf(ubox.rect.end.y, lr.end.y) - maxf(ubox.rect.position.y, lr.position.y))
								if reach < 0.5:
									continue   # not alongside: past the leaf's end, or touching its end corner (each is nearer somewhere)
								seen[leaf_side] = int(seen.get(leaf_side, 0)) + 1
								var list: Array = items.duplicate()
								list.append([cell.x + cell.y, "UNIT", ubox, "u"])
								list.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
								var out: Array = PortalView13.order_items(list)
								var at := {}
								for k in out.size():
									at[String(out[k][1])] = k
								var unit_after := int(at["UNIT"]) > int(at[leaf])
								if unit_after != (leaf_side == "w"):
									bad += 1
									if first == "":
										first = "%s %s lane %.1f along %.2f facing %.2f (%s): drawn %s the %s leaf" % [def, zone, across, along, f, look, "after" if unit_after else "before", leaf_side]
		check(int(seen.get("w", 0)) > 100 and int(seen.get("e", 0)) > 100, "%s view: vehicles alongside the open leaves share pixels with them (%s)" % [zone, str(seen)])
		check_eq(bad, 0, "%s view: vehicles alongside an open leaf drawn on the wrong side of it, first: %s" % [zone, first])


## ---------------------------------------------------------------- B-079: a borer driving to its eye faces the eye through the last sideways step
## The sim's path to the eye runs a tile off it and ends in a sideways step (heading -0.61 on the north wing). The view turned the drawn machine
## toward that step's heading, then, once the post took the machine, back toward the post's: one film frame showed the Leviathan side-on (sheet
## row 7, the flat elevation) at the eye. Inside the chamber a machine that works the portal now turns only toward the eye. `force_jog`: the sim's
## heading is set to the side step every tick in the chamber, so the rule is checked even if the sim's path changes.
func _drive_to_eye(def: String, force_jog: bool) -> Dictionary:
	var w := _world()
	var a := _bunker(w, false)
	var b := _bunker(w, false)
	var out := {"rows": {}, "ticks": 0, "worst": 0.0, "jog": false, "post": false, "err": ""}
	if a.is_empty() or b.is_empty():
		out.err = "no bunkers"
		return out
	var fl := {}
	var unit := {}
	for f in a.understrike_floors:
		if unit.is_empty():
			unit = Understrike.park_practice_vehicle(w, a, f, def)
			fl = f if not unit.is_empty() else {}
	if unit.is_empty():
		out.err = "no floor takes the %s" % def
		return out
	var pa := Links13.build_portal_now(w, a, fl, 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	if pa < 0 or pb < 0:
		out.err = "no portals"
		return out
	var link := Links13._new_link(w, a, pa, pb)   # what network13_connect does (the fixture's two bunkers are too close to pass its range check)
	link.bore.borer = int(unit.id)
	Links13._send_to_eye(w, a, pa, int(unit.id), "net13_bore", int(link.id))
	var v := _view_on(w, a)
	v.floor_index = (a.understrike_floors as Array).find(fl)
	var eye := Links13.eye(w, pa)
	var post_facing := -PI * 0.5
	var origin := Vector2(-99, -99)
	for k in fl.get("works", []):
		if int(k.id) == pa:
			origin = Vector2(k.origin)
	var last := -1.0
	var post_row := ArtCatalog.facing_index(post_facing)
	for t in 900:
		w.step()
		var u := _unit_of(a, int(unit.id))
		if u.is_empty():
			break
		var rel: Vector2 = Vector2(u.ufp) - origin
		var inside := rel.x >= 0.0 and rel.x <= 5.0 and rel.y >= 0.0 and rel.y <= 4.3
		if force_jog and inside and (u.ufp as Vector2).distance_to(eye) > 0.05:
			u.ufacing = -0.611
		v._update_portals(0.0)
		if not inside:
			continue
		out.ticks += 1
		if absf(angle_difference(float(u.get("ufacing", 0.0)), post_facing)) > 0.3:
			out.jog = true
		for s in v._unit_slots(fl):
			if int(s.unit.id) == int(unit.id):
				var row := ArtCatalog.facing_index(float(s.facing))
				out.rows[row] = int(out.rows.get(row, 0)) + 1
				var err := absf(angle_difference(float(s.facing), post_facing))
				if last >= 0.0:
					out.worst = maxf(float(out.worst), err - last)   # how far the drawn facing turned away from the eye in one tick
				last = err
				out.left = bool(out.get("left", false)) or (bool(out.get("on", false)) and row != post_row)
				out.on = bool(out.get("on", false)) or row == post_row
				out.post = out.post or String(s.get("boring", "")) != ""
		if bool(out.post) and int(out.ticks) > 40:
			break
	v.free()
	return out


func test_a_machine_driving_to_its_eye_faces_the_eye_through_the_last_sideways_step() -> void:
	for def in ["a_mb_leviathan"]:
		for force in [false, true]:
			var r := _drive_to_eye(def, force)
			if not check(String(r.err) == "", "%s: fixture (%s)" % [def, r.err]):
				continue
			check(int(r.ticks) > 10 and bool(r.post), "%s%s: drove inside the chamber (%d ticks) and took its post at the eye" % [def, " (forced step)" if force else "", r.ticks])
			if force:
				check(bool(r.jog), "%s: the forced sideways heading is in the sim while the machine is in the chamber" % def)
			var tag: String = def + (" (forced step)" if force else "")
			check(float(r.worst) <= 0.0001, "%s: in the chamber the drawn facing never turns away from the eye (worst %.3f rad in a tick, rows %s)" % [tag, r.worst, str(r.rows)])
			check(bool(r.get("on", false)) and not bool(r.get("left", false)), "%s: once drawn on the eye's sheet row it stays on it (rows %s)" % [tag, str(r.rows)])


# ---------------------------------------------------------------- B-322 / B-323: the overhead lines (mains with the sign, gantry with its lamps) against a vehicle
## Where each overhead piece really is, from the generators, not from the view's table: g13_floor_kit.gd wall_services (mains 0.14 tiles off the wall, 6.6 and
## 6.95 m up), g13_floor_portal.gd _hall_build (beam 9.6 to 10.0 m, lamp housings 8.9 to 9.55 m, sign 6.4 to 7.2 m, posts at the beam's ends). Footprint tiles,
## north frame: [x0, y0, x1, y1, z0, z1, line]. A line is one built thing: its lowest piece says what fits under it.
const OVERHEAD := {
	"wall_pipes_0": [0.3, 6.11, 1.0, 6.17, 6.5, 7.05, "mains"], "wall_pipes_1": [1.0, 6.11, 2.0, 6.17, 6.5, 7.05, "mains"],
	"wall_pipes_2": [2.0, 6.11, 3.0, 6.17, 6.5, 7.05, "mains"], "wall_pipes_3": [3.0, 6.11, 4.0, 6.17, 6.5, 7.05, "mains"],
	"wall_pipes_4": [4.0, 6.11, 4.8, 6.17, 6.5, 7.05, "mains"], "sign": [4.2, 6.0, 5.4, 6.05, 6.4, 7.2, "mains"],
	"gantry_0": [0.6, 8.95, 1.0, 9.05, 9.6, 10.0, "gantry"], "gantry_1": [1.0, 8.95, 2.0, 9.05, 9.6, 10.0, "gantry"],
	"gantry_2": [2.0, 8.95, 3.0, 9.05, 9.6, 10.0, "gantry"], "gantry_3": [3.0, 8.95, 4.0, 9.05, 9.6, 10.0, "gantry"],
	"gantry_4": [4.0, 8.95, 4.4, 9.05, 9.6, 10.0, "gantry"],
	"sig_out_red": [1.82, 9.06, 2.18, 9.15, 8.9, 9.55, "gantry"], "sig_out_green": [1.82, 9.06, 2.18, 9.15, 8.9, 9.55, "gantry"],
	"sig_inn_red": [2.82, 9.06, 3.18, 9.15, 8.9, 9.55, "gantry"], "sig_inn_green": [2.82, 9.06, 3.18, 9.15, 8.9, 9.55, "gantry"]}
const LINE_SPAN := {"mains": [0.0, 6.0, 5.4, 6.17, 6.4], "gantry": [0.35, 8.95, 4.65, 9.15, 8.9]}   # x0, y0, x1, y1, underside
const LINE_ROOM := 0.5   # m: a hull whose roof is this near a line's underside fills the space under it and hides it (B-289: the Leviathan, 8.66 m, under the lamps at 8.9 m)
const POSTS := {"gantry_post_a": 0.4, "gantry_post_b": 4.6}


func _outline(o: Vector2, west: bool, x0: float, y0: float, x1: float, y1: float, z0: float, z1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for c in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]:
		var p: Vector2 = o + (Vector2(c.y, c.x) if west else c)
		for z in [z0, z1]:
			pts.append(Vector2((p.x - p.y) * 32.0, (p.x + p.y) * 16.0 - 9.8 * float(z)))
	return Geometry2D.convex_hull(pts)


func _outlines_meet(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for poly in Geometry2D.intersect_polygons(a, b):
		var area := 0.0
		for k in poly.size():
			area += (poly[k] as Vector2).cross(poly[(k + 1) % poly.size()])
		if absf(area) * 0.5 >= 4.0:
			return true
	return false


func test_b322_b323_overhead_parts_and_vehicles_are_ordered_by_their_real_heights() -> void:
	var v := PortalView13.new()
	v.load_art()
	var o := Vector2(20, 30)
	var seen := {}   # "part/def" -> true once a pair was judged
	var bad := {}
	var pairs := 0
	var wrong := 0
	var first := ""
	for zone in ["n", "w"]:
		var west: bool = zone == "w"
		for state in ["launch", "service", "service_green", "blocked", "collapsed"]:
			var look: String = "service" if state == "service_green" else ("blocked" if state == "collapsed" else state)
			var info := {"zone": zone, "origin": o, "look": look, "green": state == "service_green", "rubble": state == "collapsed", "pid": 1}
			var anim := {"leaf": PortalView13.LEAF_SHUT if look == "blocked" else 0.0, "boom": PortalView13.BOOM_UP if look == "service" else 0.0}
			var names: Array = []
			for part in PortalView13.parts(info).sorted:
				names.append(String(part.name))
			for want in OVERHEAD:
				if not String(want).begins_with("sig_") or String(want).ends_with("green" if info.green else "red"):
					check(names.has(want + "_" + zone), "%s is drawn in the %s portal's state %s" % [want, zone, state])
			var poses: Array = []   # [cell in the north frame, along the lane?]
			for t in 61:
				poses.append([Vector2(2.5, -3.0 + 0.25 * float(t)), true])
			for t in 13:
				poses.append([Vector2(-1.0 + 0.5 * float(t), 8.6), false])   # lying along the gantry, under it
			poses.append([Vector2(-1.1, 8.6), true])   # standing across the gantry line, just short of its far end: the beam is nearer
			for def in ["a_mb_leviathan", "a_mb_atlas", "a_cg_apc", "ifv"]:
				var unit := {"def": def, "id": 1, "bays": 2}
				var body := PortalView13.body(def)
				var roof := float(body.h) / 9.8
				for pose in poses:
					var at: Vector2 = pose[0]
					var ext := Vector2(float(body.hw), Trips13.half_len(unit)) if pose[1] else Vector2(Trips13.half_len(unit), float(body.hw))
					var lo := at - ext
					var hi := at + ext
					var cell := o + (Vector2(at.y, at.x) if west else at)
					var facing := (PI if west else -PI * 0.5) if pose[1] else (-PI * 0.5 if west else PI)
					var items: Array = []
					for n in names:
						if v.man.has(n):
							items.append([v.key_of(info, n), n, PortalView13.part_boxes(info, n, anim), "p"])
					items.append([cell.x + cell.y, "UNIT", PortalView13.slot_box({"unit": unit, "cell": cell, "facing": facing}), "u"])
					items.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
					var order := {}
					var out: Array = PortalView13.order_items(items)
					for k in out.size():
						var piece := String(out[k][1])
						if piece.begins_with("gantry_") and out[k][3] == "p" and out[k][2].size() == 1 and float(out[k][2][0].get("z0", -1.0)) == 0.0:
							piece = piece.replace("gantry_0", "gantry_post_a").replace("gantry_4", "gantry_post_b")
						order[piece] = k
					var hull := _outline(o, west, lo.x, lo.y, hi.x, hi.y, 0.0, roof)
					for n in names + ["gantry_post_a_" + zone, "gantry_post_b_" + zone]:
						var base: String = String(n).substr(0, String(n).length() - 2)
						var over := false   # the part is drawn over the vehicle
						if OVERHEAD.has(base):
							var b: Array = OVERHEAD[base]
							if not _outlines_meet(hull, _outline(o, west, b[0], b[1], b[2], b[3], b[4], b[5])):
								continue
							var span: Array = LINE_SPAN[b[6]]
							if hi.y <= float(span[1]) or hi.x <= float(span[0]):
								over = true    # the vehicle is wholly behind the line
							elif lo.y >= float(span[3]) or lo.x >= float(span[2]):
								over = false   # wholly in front of it
							else:
								over = roof + LINE_ROOM <= float(span[4])   # under it: only a vehicle with room to spare is passed over
							if not pose[1] and hi.x <= float(b[0]) and hi.x > float(b[0]) - PortalView13.RAIL_REACH and roof + LINE_ROOM > float(span[4]):
								over = false   # B-289: the beam just past a tall hull's end stays behind it
						elif POSTS.has(base) and pose[1]:
							var px: float = POSTS[base]
							if not _outlines_meet(hull, _outline(o, west, px - 0.03, 8.97, px + 0.03, 9.03, 0.0, 10.0)):
								continue
							over = hi.x <= px   # a post stands on the floor beside the lane: the near one is in front of the vehicle, the far one behind
						else:
							continue
						pairs += 1
						seen[base + "/" + def] = true
						if not order.has(n) or (int(order[n]) > int(order["UNIT"])) != over:
							wrong += 1
							bad["%s/%s" % [base, def]] = int(bad.get("%s/%s" % [base, def], 0)) + 1
							if first.is_empty():
								first = "%s %s %s at %s: %s must be drawn %s it" % [zone, state, def, str(at), base, "over" if over else "under"]
	check(pairs > 5000, "many pairs judged (%d)" % pairs)
	for want in OVERHEAD:
		for def in ["a_mb_leviathan", "a_mb_atlas", "a_cg_apc", "ifv"]:
			if def == "a_mb_leviathan":
				check(seen.has(want + "/" + def), "%s met the Leviathan on screen somewhere" % want)
	for met in ["wall_pipes_3/ifv", "wall_pipes_3/a_mb_atlas", "wall_pipes_3/a_cg_apc", "gantry_3/a_mb_atlas", "gantry_4/a_mb_atlas", "gantry_4/a_cg_apc"]:   # an IFV is too low for its picture to reach the beam's
		check(seen.has(met), "%s met on screen somewhere (met: %s)" % [met, str(seen.keys())])
	check(wrong == 0, "%d of %d overhead pairs drawn in the wrong order, first: %s; by part %s" % [wrong, pairs, first, str(bad)])


## The heights the test above uses are those of the art: back-projected on its line, each picture's middle pixel lies within its piece.
func test_b322_the_overhead_pictures_hang_where_the_test_says() -> void:
	var v := PortalView13.new()
	v.load_art()
	for base in OVERHEAD:
		for zone in ["n", "w"]:
			var name := "%s_%s" % [base, zone]
			var b: Array = OVERHEAD[base]
			var line_y := (float(b[1]) + float(b[3])) * 0.5
			var im: Image = v.tex[name].get_image()
			var zs: Array = []
			var cuts: Array = PortalView13.CUTS.get(name, [Vector2i.ZERO])
			var span := PortalView13.piece_span(cuts[0], im.get_width())   # of a strip with a post, the beam's end alone
			for px in range(span.x, span.x + span.y):
				for py in im.get_height():
					if im.get_pixel(px, py).a > 0.2:
						var sx := float(px) + 0.5 - float(v.man[name].pivot[0])
						var sy := float(py) + 0.5 - float(v.man[name].pivot[1])
						var x := line_y + (sx if zone == "n" else -sx) / 32.0
						zs.append(((x + line_y) * 16.0 - sy) / 9.8)
			zs.sort()
			var mid := float(zs[zs.size() / 2]) if not zs.is_empty() else -1.0
			check(mid >= float(b[4]) - 0.4 and mid <= float(b[5]) + 0.4, "%s hangs at %.2f m (built at %.2f to %.2f)" % [name, mid, b[4], b[5]])


class Pen:
	var _cols := Vector2i.ZERO
	var seen: Array = []
	func paint(name: String) -> void:
		seen.append([name, _cols])


## B-323: the gantry's end strips are drawn as a post and a beam end; the two pieces make up the approved picture, each column once.
func test_b323_the_cut_gantry_strips_are_the_approved_pictures() -> void:
	var v := PortalView13.new()
	v.load_art()
	for zone in ["n", "w"]:
		for name in ["gantry_0_" + zone, "gantry_4_" + zone]:
			var width: int = (v.tex[name] as Texture2D).get_width()
			var info := {"zone": zone, "origin": Vector2(20, 30)}
			var pen := Pen.new()
			var far := PortalView13.unit_box(Vector2(5, 5), 0.0, 0.3, 0.3, 18.0)
			var out: Array = PortalView13.order_items([[1.0, pen.paint.bind("far"), far, "u"], [2.0, pen.paint.bind(name), PortalView13.part_boxes(info, name, {}), "p"]])
			for it in out:
				(it[1] as Callable).call()
			var hits := PackedInt32Array()
			hits.resize(width)
			var pieces := 0
			for s in pen.seen:
				if s[0] == name:
					pieces += 1
					var span := PortalView13.piece_span(s[1], width)
					for x in span.y:
						hits[span.x + x] += 1
			check_eq(pieces, 2, "%s is drawn as a post and a beam end" % name)
			check_eq(hits.count(1), width, "%s: every column of the approved picture is drawn once" % name)
			check_eq(pen._cols, Vector2i.ZERO, "the next picture is drawn whole")
			# the post's columns are the only ones that reach the floor
			var im: Image = v.tex[name].get_image()
			for b in PortalView13.part_boxes(info, name, {}):
				var span := PortalView13.piece_span(b.cols, width)
				var low := im.get_region(Rect2i(span.x, im.get_height() - 40, span.y, 40)).get_used_rect().has_area()
				check_eq(low, float(b.z0) == 0.0, "%s: only the post's piece reaches the floor" % name)
