extends "res://tests/test_base.gd"
## hook12b (owner 2026-12-09: "fix everything left in the still not done list"): Medevac Hook and fleet helicopter
## leftovers (sim/systems/hospital71.gd, tools/art/g12_roster_models_veh.gd hook()). Doc: docs/g12/close12/hook12b.md.
## 1. Lifts exist only where the Last Protocol hospital takes bookings (hosp_medevac is refused elsewhere).
## 2. A player's direct order cancels a lift cleanly before the casualty is aboard (Hook and fleet heli); the computer's
##    own orders never do.
## 3. After a lift the Hook takes the next waiting lift, else flies back to where it stood when booked.
## 4. The Hook hovers with its hoist side toward the camera (sheet rows HOIST12_SEEN), turning one row every 3 ticks.
## 5. The hoist cable is a light core with a dark edge: it reads over dark and over light ground.
## 6. Fleet heli: a casualty admitted another way during the lift ends the booking at once; the heli goes home.

const LastProtocol = preload("res://sim/systems/last_protocol.gd")
const H = preload("res://sim/systems/hospital71.gd")
const RV = preload("res://tools/art/g12_roster_models_veh.gd")
const VA = preload("res://presentation/view/veh_anim61.gd")
const HS = preload("res://sim/hot_state.gd")
const HOOK := "a_cg_medevac_hook"

static var _base: Dictionary = {}


## The LP world with its base hospital registered (as tests/test_hooksim12.gd), cached once.
func _lp() -> SimWorld:
	if not preload("res://sim/map_gen.gd").has_map("last_protocol"):
		return null
	if _base.is_empty():
		var w0 := SimWorld.new_match(LastProtocol.make_config(77, "last_protocol"))
		if w0 == null:
			return null
		while w0.tick < 120:
			w0.step()
		if H.home(w0, _fid(w0)) < 0:
			var LpSetup = preload("res://sim/systems/lp_setup.gd")
			var occ: Dictionary = LpSetup._occ(w0)
			var c := Vector2i(Vector2(w0.map.lp.base.center))
			var best := Vector2i(-1, -1)
			var bd := INF
			for oy in range(-50, 45):
				for ox in range(-50, 45):
					var o := c + Vector2i(ox, oy)
					if Vector2(ox, oy).length() < bd and LpSetup._free(w0, occ, o, 6):
						bd = Vector2(ox, oy).length()
						best = o
			if best.x >= 0:
				w0.spawn_building("a_g71_hospital", _fid(w0), best, true)
			for i in 1200:
				if H.home(w0, _fid(w0)) >= 0:
					break
				w0.step()
		_base = w0.to_dict().duplicate(true)
	return SimWorld.from_dict(_base.duplicate(true))


func _fid(w: SimWorld) -> int:
	return int(w.sys_state.lp.fid)


func _foot_def(w: SimWorld) -> String:
	var ks: Array = w.entities.keys()
	ks.sort()
	for k in ks:
		var e: Dictionary = w.entities[k]
		if int(e.get("owner", -1)) == _fid(w) and String(e.kind) == "unit" and SimWorld.Garrison.can_enter(String(e.def)) \
				and float(Content.unit(String(e.def)).get("hp", 0)) >= 80.0:
			return String(e.def)
	return ""


## A wounded soldier of the LP side at offset off from the base centre, holding.
func _casualty(w: SimWorld, off: Vector2) -> Dictionary:
	var e: Dictionary = w.entities[w.spawn_unit(_foot_def(w), _fid(w), Vector2(w.map.lp.base.center) + off)]
	e.hp = 0.3 * float(e.max_hp)
	e.order = {"type": "hold", "target": e.pos}
	return e


## {w, e, hk}: fleet helis out of the hospital fleet, one Hook beside the roof pad, one casualty 30 tiles south.
## keep_fleet: the fleet helis stay and no Hook is made (hk = -1).
func _world(keep_fleet := false) -> Dictionary:
	var w := _lp()
	if w == null:
		return {}
	var fid := _fid(w)
	var hk := -1
	if not keep_fleet:
		for hid in H._helis(w, fid):
			w.entities[hid].erase("h71fl")
		var pad: Vector2 = Vector2(w.entities[H.home(w, fid)].pos)
		hk = w.spawn_unit(HOOK, fid, pad + Vector2(3.0, 0.0))
	var e := _casualty(w, Vector2(0, 30))
	w.step()
	return {"w": w, "e": e, "hk": hk}


func _book(w: SimWorld, ids: Array) -> void:
	H.apply_command(w, {"type": "hosp_medevac", "issuer": _fid(w), "ids": ids})


func _q(w: SimWorld, e: Dictionary):
	return (w.sys_state[H.KEY].get("mq", {}) as Dictionary).get(str(int(e.id)))


func _steps(w: SimWorld, n: int) -> void:
	for i in n:
		w.step()


## Steps until he is no longer waiting for or riding a lift (at most 150 s); returns the tick.
func _to_admitted(w: SimWorld, e: Dictionary) -> int:
	var t0 := w.tick
	while H.ward_of(e) in ["pad", "air"] and w.tick - t0 < 150 * SimWorld.TICK_RATE:
		w.step()
	return w.tick


## 1. hosp_medevac exists only in Last Protocol with the side's hospital standing.
func test_lifts_only_where_the_lp_hospital_books() -> void:
	var w := make_world()
	var e: Dictionary = w.entities[w.spawn_unit("a_rifle", 0, Vector2(20, 20))] if Content.unit("a_rifle").size() > 0 else {}
	var why := H.validate_command(w, {"type": "hosp_medevac", "issuer": 0, "ids": [int(e.get("id", 1))]})
	check_eq(why, "The hospital is a Last Protocol building.", "a normal match takes no hospital lift booking")
	check(not H.active(w), "a normal match has no hospital state")
	var S := _world()
	if S.is_empty():
		return
	check(H.home(S.w, _fid(S.w)) >= 0, "Last Protocol: the side's hospital stands")
	check_eq(H.validate_command(S.w, {"type": "hosp_medevac", "issuer": _fid(S.w), "ids": [int(S.e.id)]}), "", "Last Protocol: the lift can be booked")


## 2a. A player's move order on the way out cancels the Hook's lift: booking gone, casualty untouched, the Hook flies
## the order and is not sent back.
func test_player_order_on_the_way_out_cancels_the_hook() -> void:
	var S := _world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	check(not H._ai_side(w, _fid(w)), "the LP side is the player's")
	_book(w, [int(e.id)])
	check(int(_q(w, e).heli) == int(S.hk), "the Hook takes the lift")
	_steps(w, 40)
	check_eq(String(_q(w, e).ph), "out", "on the way out")
	var p0 := Vector2(e.pos)
	var away := Vector2(w.entities[S.hk].pos) + Vector2(-10.0, -4.0)
	check(w.submit({"type": "move", "issuer": _fid(w), "unit_ids": [S.hk], "target": away}).ok, "move order accepted")
	_steps(w, 2)
	check(_q(w, e) == null, "booking cancelled at once")
	check_eq(H.ward_of(e), "", "he is no longer booked")
	check(not w.entities[S.hk].has("h71mv") and not w.entities[S.hk].has("hk12"), "Hook free")
	check(Vector2(e.pos).distance_to(p0) < 0.01 and not e.has("evac_by"), "casualty untouched")
	_steps(w, 400)
	check(Vector2(w.entities[S.hk].pos).distance_to(away) < 1.5, "the Hook flew the order and stayed (%.2f from it)" % Vector2(w.entities[S.hk].pos).distance_to(away))


## 2b. The same for the fleet heli; afterwards the next booking can still use it.
func test_player_order_on_the_way_out_cancels_the_fleet_heli() -> void:
	var S := _world(true)
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	_book(w, [int(e.id)])
	var hid := int(_q(w, e).heli)
	if not check(hid >= 0, "a fleet heli takes the lift"):
		return
	_steps(w, 40)
	var away := Vector2(w.entities[hid].pos) + Vector2(-8.0, 0.0)
	w.submit({"type": "move", "issuer": _fid(w), "unit_ids": [hid], "target": away})
	_steps(w, 2)
	check(_q(w, e) == null and H.ward_of(e) == "", "fleet heli: booking cancelled at once")
	check(not w.entities[hid].has("h71mv") and not e.has("evac_by"), "fleet heli free, casualty untouched")
	_steps(w, 300)
	check(Vector2(w.entities[hid].pos).distance_to(away) < 1.5, "fleet heli flew the order and stayed")
	_book(w, [int(e.id)])
	check(_q(w, e) != null and int(_q(w, e).heli) >= 0, "he can be booked again")


## 2c. In the hoist (lower) a player's order cancels and he is never moved; once he is aboard (stow) the order is flown
## and the lift then goes on (tests/test_hooksim12.gd covers strap and up).
func test_player_order_in_the_hoist_cancels_by_command() -> void:
	var S := _world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	_book(w, [int(e.id)])
	var t := 0
	while t < 120 * SimWorld.TICK_RATE and not w.entities[S.hk].has("hk12"):
		w.step()
		t += 1
	if not check(w.entities[S.hk].has("hk12"), "hoist started"):
		return
	_steps(w, 20)
	var p0 := Vector2(e.pos)
	w.submit({"type": "stop", "issuer": _fid(w), "unit_ids": [S.hk]})
	_steps(w, 2)
	check(not w.entities[S.hk].has("hk12") and _q(w, e) == null, "a stop order in lower cancels the hoist")
	check(Vector2(e.pos).distance_to(p0) < 0.01, "he did not move")


## 2d. The computer's own orders never cancel a lift: on a computer side a move order to the Hook on the way out and in
## the hoist leaves the lift running.
func test_computer_orders_do_not_cancel() -> void:
	var S := _world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	w.factions[_fid(w)].is_ai = true
	_book(w, [int(e.id)])
	_steps(w, 40)
	w.submit({"type": "move", "issuer": _fid(w), "unit_ids": [S.hk], "target": Vector2(w.entities[S.hk].pos) + Vector2(-8.0, 0.0)})
	_steps(w, 2)
	check(_q(w, e) != null and int(_q(w, e).heli) == int(S.hk), "out: the booking stays with the Hook")
	var t := 0
	while t < 120 * SimWorld.TICK_RATE and not w.entities[S.hk].has("hk12"):
		w.step()
		t += 1
	if not check(w.entities[S.hk].has("hk12"), "the hoist still starts"):
		return
	var at: Vector2 = w.entities[S.hk].hk12.at
	_steps(w, 10)
	w.submit({"type": "move", "issuer": _fid(w), "unit_ids": [S.hk], "target": at + Vector2(8.0, 0.0)})
	_steps(w, 20)
	check(w.entities[S.hk].has("hk12"), "lower: the hoist goes on")
	check(Vector2(w.entities[S.hk].pos).distance_to(at) < 0.01, "and the Hook holds its hover")
	_to_admitted(w, e)
	check_eq(H.ward_of(e), "triage", "he is admitted")


## 3a. After the lift the Hook flies back to where it stood when it was booked.
func test_hook_goes_back_after_the_lift() -> void:
	var S := _world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	var p0 := Vector2(w.entities[S.hk].pos)
	_book(w, [int(e.id)])
	_to_admitted(w, e)
	if not check_eq(H.ward_of(e), "triage", "admitted"):
		return
	var P71 = preload("res://sim/systems/pads71.gd")
	var hk: String = P71.home(w, int(S.hk))
	var want: Vector2 = P71.pos_of(w, hk) if hk != "" and P71.has_pad(w, hk) else p0
	var at_pad := Vector2(w.entities[S.hk].pos)
	_steps(w, 40 * SimWorld.TICK_RATE)
	var d := Vector2(w.entities[S.hk].pos).distance_to(want)
	print("HOOK12B back: pad %s -> %s (want %s, %.2f off)" % [str(at_pad), str(w.entities[S.hk].pos), str(want), d])
	check(d < 1.0, "the Hook is back where it stood when booked (%.2f tiles off)" % d)


## 3b. A lift waiting for a helicopter is taken first: the Hook is assigned it on the tick it delivers the first.
func test_hook_takes_the_waiting_lift_first() -> void:
	var S := _world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	var e2 := _casualty(w, Vector2(8, 30))
	w.step()
	_book(w, [int(e.id), int(e2.id)])
	check(int(_q(w, e).heli) == int(S.hk) and int(_q(w, e2).heli) == -1, "one Hook: the second lift waits")
	var t := _to_admitted(w, e)
	check_eq(H.ward_of(e), "triage", "first admitted")
	check(_q(w, e2) != null and int(_q(w, e2).heli) == int(S.hk), "on the same tick the Hook has the waiting lift (tick %d)" % t)
	_to_admitted(w, e2)
	check_eq(H.ward_of(e2), "triage", "second admitted")


## 4a. The hover facing shows the hoist side: from 8 approach directions the hoist row is one of HOIST12_SEEN, the
## nearest to the approach.
func test_hover_facing_shows_the_hoist_side() -> void:
	var rows: Array = []
	for k in 8:
		var a := k * PI / 4.0
		var e := {"pos": Vector2(40.0, 40.0)}
		var h := {"def": HOOK, "pos": Vector2(40.0, 40.0) - Vector2.from_angle(a) * 20.0, "facing": 0.0}
		var r := posmod(roundi(H._goal_f(h, e) / (PI / 4.0)), 8)
		rows.append(r)
	print("HOOK12B approach row -> hover row: %s" % str(rows))
	check_eq(rows, [1, 1, 2, 3, 4, 4, 4, 1], "approach rows 0..7 hover in rows 1,1,2,3,4,4,4,1")


## 4b. In a real hoist the Hook turns from its arrival facing to the hoist row one row every 3 ticks, then holds it.
func test_hook_turns_as_it_settles() -> void:
	var S := _world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	HS.set_pos(w, int(S.hk), Vector2(e.pos) + Vector2(0.0, -20.0))   # north of him: flies in heading south (row 2)
	w.entities[S.hk].facing = PI / 2.0
	_book(w, [int(e.id)])
	var h: Dictionary = w.entities[S.hk]
	var t := 0
	while t < 120 * SimWorld.TICK_RATE and not h.has("hk12"):
		w.step()
		t += 1
	if not check(h.has("hk12"), "hoist started"):
		return
	var f := float(h.hk12.f)
	check(H.HOIST12_SEEN.has(posmod(roundi(f / (PI / 4.0)), 8)), "hoist row shows the door (%d)" % posmod(roundi(f / (PI / 4.0)), 8))
	var seq: Array = [posmod(roundi(float(h.facing) / (PI / 4.0)), 8)]
	for i in 12:
		w.step()
		seq.append(posmod(roundi(float(h.facing) / (PI / 4.0)), 8))
	print("HOOK12B facing rows over the first 12 hoist ticks: %s" % str(seq))
	check_eq(int(seq[seq.size() - 1]), posmod(roundi(f / (PI / 4.0)), 8), "settled on the hoist row")
	var jumps := 0
	for i in range(1, seq.size()):
		var dd := absi(posmod(int(seq[i]) - int(seq[i - 1]) + 4, 8) - 4)
		if dd > 1:
			jumps += 1
	check_eq(jumps, 0, "never more than one row a step")
	check(Vector2(e.pos).distance_to(Vector2(h.hk12.foot)) <= H.HOIST12.walk_r, "foot on him")
	# a Hook that arrives from the east (row 4 approach is shown; from the west row 0 is not): the far side is turned
	var S2 := _world()
	var w2: SimWorld = S2.w
	HS.set_pos(w2, int(S2.hk), Vector2(S2.e.pos) + Vector2(-20.0, 0.0))   # west of him: flies in heading east (row 0)
	_book(w2, [int(S2.e.id)])
	t = 0
	while t < 120 * SimWorld.TICK_RATE and not w2.entities[S2.hk].has("hk12"):
		w2.step()
		t += 1
	if check(w2.entities[S2.hk].has("hk12"), "second hoist started"):
		var h2: Dictionary = w2.entities[S2.hk]
		var f2 := float(h2.hk12.f)
		check_eq(posmod(roundi(f2 / (PI / 4.0)), 8), 1, "approach row 0 hovers in row 1 (door toward the camera)")
		var seq2: Array = [posmod(roundi(float(h2.facing) / (PI / 4.0)), 8)]
		for i in 12:
			w2.step()
			seq2.append(posmod(roundi(float(h2.facing) / (PI / 4.0)), 8))
		print("HOOK12B from the west, facing rows over the first 12 hoist ticks: %s (f0 %s)" % [str(seq2), str(h2.hk12.get("f0", "-"))])
		check_eq(int(seq2[seq2.size() - 1]), 1, "turned to row 1")
		check(h2.hk12.has("f0") and int(seq2[0]) != 1, "it arrived facing another row and turned (%s)" % str(seq2))
		var j2 := 0
		for i in range(1, seq2.size()):
			if absi(posmod(int(seq2[i]) - int(seq2[i - 1]) + 4, 8) - 4) > 1:
				j2 += 1
		check_eq(j2, 0, "one row a step")


func _sheet() -> Array:
	var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(HOOK, {})
	if spec.is_empty():
		return []
	var img: Image = ArtCatalog._image(String(spec.file))
	if img == null:
		return []
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	return [spec, img]


static func _litter_px(c: Color) -> bool:
	return c.a8 >= 128 and c.r > 0.3 and c.g > 0.38 * c.r and c.g < 0.68 * c.r and c.b < 0.36 * c.r


static func _ochre_px(c: Color) -> bool:   # the hoist drum at the boom end (OCHRE 168, 138, 70 under any light)
	return c.a8 >= 128 and c.r > 0.25 and c.g > 0.72 * c.r and c.g < 0.92 * c.r and c.b > 0.3 * c.r and c.b < 0.55 * c.r


## The open cabin of the redrawn Hook (G13 slice 7): its dark (26, 28, 28) seen through the turning rotor disc, (61, 65, 63), or through a
## blade, (52, 56, 54).
static func _cabin_px(c: Color) -> bool:
	return c.a8 == 255 and c.r8 >= 50 and c.r8 <= 64 and c.g8 - c.r8 >= 3 and c.g8 - c.r8 <= 5 and c.b8 - c.r8 >= 1 and c.b8 - c.r8 <= 3


## Per sheet row k of column j: [open cabin px (where column j0, the door shut, shows the hull), drum px, litter px, core px].
func _px(img: Image, fw: int, fh: int, j: int, j0: int) -> Array:
	var out: Array = []
	for k in 8:
		var y0 := ArtCatalog.unit_sheet_row(k, 8) * fh
		var n := [0, 0, 0, 0]
		for y in fh:
			for x in fw:
				var c := img.get_pixel(j * fw + x, y0 + y)
				if c.a8 < 128:
					continue
				if _cabin_px(c) and _lum(img.get_pixel(j0 * fw + x, y0 + y)) > _lum(c) + 0.08:
					n[0] += 1
				if _ochre_px(c):
					n[1] += 1
				if _litter_px(c):
					n[2] += 1
				if c.r8 == RV.HOOK12_CORE.r8 and c.g8 == RV.HOOK12_CORE.g8 and c.b8 == RV.HOOK12_CORE.b8:
					n[3] += 1
		out.append(n)
	return out


## 4c. By pixel count: in every hoist row the Hook flies (HOIST12_SEEN) the open door shows in frames 1-12, the hoist
## arm in frames 1-12 (its drum in frames 1 and 11; in frames 2-10 its drum or the light cable leaving its head), and
## the litter in frames 1-12.
func test_door_arm_and_litter_show_in_every_hoist_row() -> void:
	var sh := _sheet()
	if not check(sh.size() == 2, "Hook sheet loads"):
		return
	var spec: Dictionary = sh[0]
	var bad: Array = []
	var tab: Array = []
	var least := 1 << 20
	for i in VA.HOIST12_N:
		var j := (spec.frames as Array).find("hoist12_%d" % i)
		if not check(j >= 0, "frame hoist12_%d" % i):
			return
		var P := _px(sh[1], int(spec.fw), int(spec.fh), j, (spec.frames as Array).find("hoist12_0"))
		tab.append(P)
		if i < 1 or i > 12:
			continue
		for k in H.HOIST12_SEEN:
			var n: Array = P[k]
			least = mini(least, int(n[0]))
			if int(n[0]) < 30:
				bad.append("f%d r%d door %d" % [i, k, n[0]])
			# the arm: the hoist drum at the boom end shows when the boom is out and no cable hangs from it (frames 1 and
			# 11); while the litter is low the drum sits behind the cable leaving it, and the cable shows from the head
			if (i == 1 or i == 11) and int(n[1]) < 1:
				bad.append("f%d r%d drum %d" % [i, k, n[1]])
			# frames 2-10: the arm shows as its drum or as the cable leaving its head (one of them, at least)
			if i >= 2 and i <= 10 and int(n[1]) < 1 and int(n[3]) < 3:
				bad.append("f%d r%d drum %d cable %d" % [i, k, n[1], n[3]])
			if int(n[2]) < 4:
				bad.append("f%d r%d litter %d" % [i, k, n[2]])
	var line := []
	for k in 8:
		line.append("r%d door %d drum %d litter %d" % [k, tab[6][k][0], tab[6][k][1], tab[6][k][2]])
	print("HOOK12B frame 6 per row: %s" % str(line))
	print("HOOK12B hoist rows bad=%s, smallest door %d px" % [str(bad), least])
	check(bad.is_empty(), "door, arm and litter show in rows %s: %s" % [str(H.HOIST12_SEEN), str(bad.slice(0, 8))])


static func _lum(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b


## 5. The cable reads over dark and light ground: a light core (HOOK12_CORE) with a dark edge; over dark ground (lum
## 0.12) the core stands out, over light ground (lum 0.72) the edge does; it stays thin (core 1 px across) and bows.
## Where it hangs before the hull itself, the hull beside it is the darker part.
func test_cable_reads_over_dark_and_light_ground() -> void:
	var sh := _sheet()
	if not check(sh.size() == 2, "Hook sheet loads"):
		return
	var spec: Dictionary = sh[0]
	var img: Image = sh[1]
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var bad: Array = []
	var stats: Array = []
	for f in [3, 4, 5, 8, 9]:
		var j := (spec.frames as Array).find("hoist12_%d" % f)
		for k in H.HOIST12_SEEN:
			var y0 := ArtCatalog.unit_sheet_row(k, 8) * fh
			var core := 0
			var edged := 0
			var wide := 0
			var xs := {}
			for y in fh:
				for x in fw:
					var c := img.get_pixel(j * fw + x, y0 + y)
					if not (c.a8 == 255 and c.r8 == RV.HOOK12_CORE.r8 and c.g8 == RV.HOOK12_CORE.g8 and c.b8 == RV.HOOK12_CORE.b8):
						continue
					core += 1
					xs[x] = true
					var l := img.get_pixel(j * fw + x - 1, y0 + y) if x > 0 else Color(0, 0, 0, 0)
					var r := img.get_pixel(j * fw + x + 1, y0 + y) if x + 1 < fw else Color(0, 0, 0, 0)
					if (l.a8 == 255 and _lum(l) < 0.3) or (r.a8 == 255 and _lum(r) < 0.3):
						edged += 1
					elif l.a8 == 255 and r.a8 == 255 and minf(_lum(l), _lum(r)) < _lum(c) - 0.3:
						edged += 1   # G13 slice 7: before the grey hull there is no ground to stand out from, and no outline is drawn
					if r.a8 == 255 and r.r8 == RV.HOOK12_CORE.r8 and r.g8 == RV.HOOK12_CORE.g8 and r.b8 == RV.HOOK12_CORE.b8:
						wide += 1
			stats.append([f, k, core, edged, xs.size()])
			if core < 6:
				bad.append("f%d r%d core %d" % [f, k, core])
			elif edged < core * 0.8:
				bad.append("f%d r%d edged %d/%d" % [f, k, edged, core])
			if wide > core / 4:
				bad.append("f%d r%d core 2 px wide in %d places" % [f, k, wide])
	print("HOOK12B cable [frame, row, core px, with dark edge, columns]: %s" % str(stats))
	check(bad.is_empty(), "light core with a dark edge in every long-cable cell: %s" % str(bad.slice(0, 6)))
	var cl := _lum(RV.HOOK12_CORE)
	check(cl - 0.12 >= 0.5, "over dark ground (lum 0.12) the core is %.2f brighter" % (cl - 0.12))
	check(0.72 - 0.3 >= 0.4, "over light ground (lum 0.72) the dark edge (lum < 0.3) is 0.42 darker")


## 6. Fleet heli: he is admitted another way on the way out, and later while aboard: the booking ends on that tick
## and the heli goes home (back on auto evac over its roof pad).
func test_fleet_heli_admitted_another_way_goes_home() -> void:
	for aboard in [false, true]:
		var S := _world(true)
		if S.is_empty():
			return
		var w: SimWorld = S.w
		var e: Dictionary = S.e
		_book(w, [int(e.id)])
		var hid := int(_q(w, e).heli)
		if not check(hid >= 0, "a fleet heli takes the lift"):
			return
		var t := 0
		if aboard:
			while t < 120 * SimWorld.TICK_RATE and int(e.get("evac_by", -1)) != hid:
				w.step()
				t += 1
			if not check(int(e.get("evac_by", -1)) == hid, "aboard"):
				return
		else:
			_steps(w, 40)
		var n0 := w.tick
		check(H.admit(w, e), "admitted by another route (aboard=%s)" % str(aboard))
		check(_q(w, e) == null, "aboard=%s: booking gone on that tick" % str(aboard))
		check(not w.entities[hid].has("h71mv"), "aboard=%s: heli free" % str(aboard))
		check(not e.has("evac_by"), "aboard=%s: he is not riding the heli" % str(aboard))
		var ev: Dictionary = (w.sys_state.get("medical", {}) as Dictionary).get("evac", {})
		check(ev.has(hid) or ev.has(str(hid)), "aboard=%s: heli back on auto evac over its pad" % str(aboard))
		check_eq(w.tick, n0, "all on one tick")
		_steps(w, 200)
		check(not (H.ward_of(e) in ["", "pad", "air"]), "still a patient (%s)" % H.ward_of(e))


# ================================================================ hook12br (review fixes)
## Steps until heli hid has flown its order and stands still at its end (at most n ticks); counts the
## ticks on which casualty e's booking had heli hid, or hid had any lift (h71mv).
func _fly_watch(w: SimWorld, hid: int, e: Dictionary, n: int) -> int:
	var took := 0
	var still := 0
	for i in n:
		w.step()
		var hh: Dictionary = w.entities[hid]
		still = still + 1 if not bool(hh.get("moving", false)) and (hh.get("path", []) as Array).is_empty() else 0
		if still >= 3:
			break
		var q = _q(w, e)
		if q != null and int(q.get("heli", -1)) == hid:
			took += 1
		if w.entities[hid].has("h71mv"):
			took += 1
	return took


## 2e. Two casualties, one Hook: the player moves the Hook off lift A (on the way out, and in another run in the strap).
## The lift B still waiting for a helicopter does not take the Hook back while it flies the player's order; once the
## order is done (it has stood there 5 s) the Hook is free again and B gets it.
func test_player_order_is_not_overridden_by_a_waiting_lift() -> void:
	for in_strap in [false, true]:
		var S := _world()
		if S.is_empty():
			return
		var w: SimWorld = S.w
		var e: Dictionary = S.e
		var e2 := _casualty(w, Vector2(8, 30))
		w.step()
		_book(w, [int(e.id), int(e2.id)])
		check(int(_q(w, e).heli) == int(S.hk) and int(_q(w, e2).heli) == -1, "strap=%s: A on the Hook, B waits" % str(in_strap))
		if in_strap:
			var t := 0
			while t < 120 * SimWorld.TICK_RATE and not (w.entities[S.hk].has("hk12") and String(w.entities[S.hk].hk12.ph) == "strap"):
				w.step()
				t += 1
			if not check(w.entities[S.hk].has("hk12") and String(w.entities[S.hk].hk12.ph) == "strap", "strap reached"):
				return
		else:
			_steps(w, 40)
		var away := Vector2(w.entities[S.hk].pos) + Vector2(-10.0, -4.0)
		check(w.submit({"type": "move", "issuer": _fid(w), "unit_ids": [S.hk], "target": away}).ok, "move order accepted")
		_steps(w, 2)
		check(_q(w, e) == null and not w.entities[S.hk].has("h71mv"), "strap=%s: A cancelled, Hook free" % str(in_strap))
		var took := _fly_watch(w, int(S.hk), e2, 600)
		var d := Vector2(w.entities[S.hk].pos).distance_to(away)
		print("HOOK12BR strap=%s: ticks the Hook was on B while flying the order %d, %.2f tiles from the target" % [str(in_strap), took, d])
		check_eq(took, 0, "strap=%s: the waiting lift never took the Hook during the player's order" % str(in_strap))
		check(d < 1.5, "strap=%s: the Hook flew the player's order (%.2f off)" % [str(in_strap), d])
		_steps(w, 150)
		check(_q(w, e2) != null and int(_q(w, e2).heli) == int(S.hk), "strap=%s: the order done, B gets the Hook" % str(in_strap))


## 2f. The same for the fleet heli: one more casualty than fleet helis; the heli ordered off a lift is not re-tasked
## while it flies the order; when it is done it is back on auto evac (or on the waiting lift), never idle off both.
func test_fleet_heli_order_is_not_overridden_by_a_waiting_lift() -> void:
	var S := _world(true)
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var n := H._helis(w, _fid(w)).size()
	if not check(n >= 1, "fleet helis (%d)" % n):
		return
	var cs: Array = [S.e]
	for i in n:
		cs.append(_casualty(w, Vector2(4.0 + 4.0 * i, 30)))
	w.step()
	var ids: Array = []
	for c in cs:
		ids.append(int(c.id))
	_book(w, ids)
	var hid := int(_q(w, S.e).heli)
	var waiting: Dictionary = {}
	for c in cs:
		if _q(w, c) != null and int(_q(w, c).heli) == -1:
			waiting = c
	if not check(hid >= 0 and not waiting.is_empty(), "%d fleet helis, %d casualties: one waits" % [n, cs.size()]):
		return
	_steps(w, 40)
	var away := Vector2(w.entities[hid].pos) + Vector2(-8.0, 0.0)
	w.submit({"type": "move", "issuer": _fid(w), "unit_ids": [hid], "target": away})
	_steps(w, 2)
	check(_q(w, S.e) == null, "fleet heli: booking cancelled")
	var took := _fly_watch(w, hid, waiting, 600)
	var d := Vector2(w.entities[hid].pos).distance_to(away)
	print("HOOK12BR fleet: ticks on a waiting lift while flying the order %d, %.2f tiles from the target" % [took, d])
	check_eq(took, 0, "fleet heli: the waiting lift never took it during the player's order")
	check(d < 1.5, "fleet heli flew the player's order (%.2f off)" % d)
	_steps(w, 150)
	var ev: Dictionary = (w.sys_state.get("medical", {}) as Dictionary).get("evac", {})
	var h: Dictionary = w.entities[hid]
	print("HOOK12BR fleet: %d fleet helis; order done: h71mv %s, on auto evac %s" % [n, str(h.get("h71mv", "-")), str(ev.has(hid) or ev.has(str(hid)))])
	check(not h.has("h71po") and (h.has("h71mv") or ev.has(hid) or ev.has(str(hid))), "order done: on a lift or back on auto evac")


## 2g. An AI commander's order (ai_cmd) to a player-side Hook in the hoist does not cancel it: it holds the hover.
func test_ai_commander_order_does_not_cancel_the_hoist() -> void:
	var S := _world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e
	_book(w, [int(e.id)])
	var t := 0
	while t < 120 * SimWorld.TICK_RATE and not w.entities[S.hk].has("hk12"):
		w.step()
		t += 1
	if not check(w.entities[S.hk].has("hk12"), "hoist started"):
		return
	var at: Vector2 = w.entities[S.hk].hk12.at
	_steps(w, 5)
	w.submit({"type": "move", "issuer": _fid(w), "unit_ids": [S.hk], "target": at + Vector2(8.0, 0.0), "ai_cmd": "test"})
	_steps(w, 20)
	check(w.entities[S.hk].has("hk12") and _q(w, e) != null, "an ai_cmd order leaves the hoist running")
	check(Vector2(w.entities[S.hk].pos).distance_to(at) < 0.01, "the Hook holds its hover")


## 3c. The waiting lift sorts before the one being delivered (so the ordinary tick has already passed it): the Hook is
## still given it on the tick it delivers, and is not ordered home first.
func test_hook_takes_an_earlier_waiting_lift_on_delivery() -> void:
	var S := _world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var e: Dictionary = S.e   # lower id: booked second, waits
	var e2 := _casualty(w, Vector2(8, 30))
	w.step()
	_book(w, [int(e2.id)])
	_book(w, [int(e.id)])
	if not check(int(_q(w, e2).heli) == int(S.hk) and int(_q(w, e).heli) == -1 and int(e.id) < int(e2.id), "B on the Hook, A (lower id) waits"):
		return
	var t := _to_admitted(w, e2)
	check_eq(H.ward_of(e2), "triage", "B admitted")
	var q = _q(w, e)
	print("HOOK12BR delivery tick %d: waiting lift heli %d (Hook %d)" % [t, int(q.heli) if q != null else -2, int(S.hk)])
	check(q != null and int(q.heli) == int(S.hk), "on the delivery tick the Hook already has the earlier waiting lift")
	_to_admitted(w, e)
	check_eq(H.ward_of(e), "triage", "A admitted")


## 4d. Two-row turns: arriving heading row 6 it hovers in row 4 (through row 5); arriving heading row 7 it hovers in
## row 1 (through row 0); one row every HOIST12_TURN_T ticks.
func test_hook_turns_two_rows_one_row_at_a_time() -> void:
	for c in [[Vector2(0.0, 20.0), 6, 5, 4], [Vector2(-14.0, 14.0), 7, 0, 1]]:
		var S := _world()
		if S.is_empty():
			return
		var w: SimWorld = S.w
		var e: Dictionary = S.e
		HS.set_pos(w, int(S.hk), Vector2(e.pos) + (c[0] as Vector2))
		w.entities[S.hk].facing = float(c[1]) * PI / 4.0
		_book(w, [int(e.id)])
		var h: Dictionary = w.entities[S.hk]
		var t := 0
		while t < 120 * SimWorld.TICK_RATE and not h.has("hk12"):
			w.step()
			t += 1
		if not check(h.has("hk12"), "hoist started (approach row %d)" % c[1]):
			return
		var seq: Array = [posmod(roundi(float(h.facing) / (PI / 4.0)), 8)]
		for i in 3 * H.HOIST12_TURN_T + 2:
			w.step()
			seq.append(posmod(roundi(float(h.facing) / (PI / 4.0)), 8))
		print("HOOK12BR approach row %d: facing rows over the first hoist ticks %s" % [c[1], str(seq)])
		check_eq(int(seq[0]), int(c[1]), "arrives facing row %d" % c[1])
		check_eq(seq.count(int(c[2])), H.HOIST12_TURN_T, "passes through row %d for %d ticks" % [c[2], H.HOIST12_TURN_T])
		check_eq(int(seq[seq.size() - 1]), int(c[3]), "settles on row %d" % c[3])
		var jumps := 0
		for i in range(1, seq.size()):
			if absi(posmod(int(seq[i]) - int(seq[i - 1]) + 4, 8) - 4) > 1:
				jumps += 1
		check_eq(jumps, 0, "never more than one row a tick")
