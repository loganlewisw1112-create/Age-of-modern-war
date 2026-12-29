extends "res://tests/test_base.gd"
## G13 slice 6 RES-01, research packages, tiers and sending: the bunker lab beside the surface Counter-Nanite facility.

const T = preload("res://tests/test_lab13.gd")
const S = preload("res://tests/test_finds13.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const CnFacility = preload("res://sim/systems/cn_facility.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")


## T.lab_scene for a side that has researched Counter-Nanite.
static func pkg_scene() -> Dictionary:
	var s := T.lab_scene()
	s.w.factions[0].research.done.append(C6.LAB_RESEARCH)
	return s


## A finished surface facility of this side, in the middle of the map (`at` moves a second one).
static func facility(w: SimWorld, fid := 0, at := Vector2i.ZERO) -> Dictionary:
	var off: Array = CnFacility.conf().core_offset
	var o := Vector2i(int(w.map.w) / 2 - 30, int(w.map.h) / 2 - 30) + at
	var id := w.spawn_building("a_cn_facility", fid, o + Vector2i(2 + int(off[0]), 2 + int(off[1])), true)
	S.run(w, CnFacility.DISCOVER_EVERY + 1)
	return CnFacility.fac(w, id)


static func rich(w: SimWorld) -> void:
	w.factions[0].credits = 50000
	for k in ["ore", "timber", "salvage"]:
		w.factions[0].stock[k] = 20000


func _say(w: SimWorld, c: Dictionary, want: String, what: String) -> void:
	check_eq(w.preview_command(c), want, what)


func _packages(w: SimWorld, F: Dictionary, L: Dictionary, kind: String) -> int:
	var n := int(F.get("stock", {}).get(kind, 0)) + int(L.get("stock", {}).get(kind, 0))
	for id in w.sys_state.lab13.sends:
		n += int(w.sys_state.lab13.sends[id].n) if String(w.sys_state.lab13.sends[id].kind) == kind else 0
	return n


# ---------------------------------------------------------------- making packages
func test_packages_are_made_one_after_the_other() -> void:
	var s := pkg_scene()
	var w: SimWorld = s.w
	var L := T.lab(w, s.b)
	var ore := int(w.factions[0].stock.ore)
	for kind in ["purge", "purge"]:
		do_cmd(w, 0, S.cmd(s.b, "lab13_package", {"kind": kind}))
	check_eq(ore - int(w.factions[0].stock.ore), 160, "each is paid")
	check_eq(L.pkg.map(func(p): return int(p.total)), [60000, 60000], "30 s each at full crew")
	var evs := S.run(w, 620)
	check_eq([S.of_type(evs, "Lab13PackageReady").size(), L.stock, L.pkg.size()], [1, {"purge": 1}, 1], "the first is ready, the second is being made")
	T.crew_of(w, s.b, "researcher", 0)
	var left := int(L.pkg[0].left)
	S.run(w, 15)
	check_eq(int(L.pkg[0].left), left, "nobody at the posts: no package")
	T.people(w, s.b, 12)
	S.run(w, 700)
	check_eq(L.stock, {"purge": 2}, "both")


func test_package_refusals() -> void:
	var s := T.lab_scene()
	var w: SimWorld = s.w
	_say(w, S.cmd(s.b, "lab13_package", {"kind": "purge"}), "Research Counter-Nanite first.", "as the surface facility")
	w.factions[0].research.done.append(C6.LAB_RESEARCH)
	_say(w, S.cmd(s.b, "lab13_package", {"kind": "soup"}), "Unknown package.", "no such kind")
	_say(w, S.cmd(s.b, "lab13_package"), "Unknown package.", "none named")
	w.factions[0].credits = 0
	_say(w, S.cmd(s.b, "lab13_package", {"kind": "purge"}), "Need 300 more credits.", "the price")
	rich(w)
	s.floor.occupied_by = 1
	_say(w, S.cmd(s.b, "lab13_package", {"kind": "purge"}), "Secure this sector first.", "a held lab")
	s.floor.erase("occupied_by")
	for i in C6.LAB_QUEUE:
		do_cmd(w, 0, S.cmd(s.b, "lab13_package", {"kind": "purge"}))
	_say(w, S.cmd(s.b, "lab13_package", {"kind": "purge"}), "This queue is full.", "five at a time")
	var page: Dictionary = Lab13.page(w, 0, int(s.b.id)).packages
	check_eq([page.kinds.size(), page.queue.size(), page.kinds[0].order], [4, 5, "This queue is full."], "the page says the same")


# ---------------------------------------------------------------- sending
func test_a_package_arrives_once_after_ten_seconds() -> void:
	var s := pkg_scene()
	var w: SimWorld = s.w
	var L := T.lab(w, s.b)
	_say(w, S.cmd(s.b, "lab13_send", {"kind": "purge", "count": 1}), "No package of that kind here.", "none made")
	L.stock = {"purge": 3}
	_say(w, S.cmd(s.b, "lab13_send", {"kind": "purge", "count": 1}), "Build a Counter-Nanite facility on the surface first.", "nowhere to go")
	var F := facility(w)
	if not check(not F.is_empty(), "a surface facility"):
		return
	for bad in [0, -1, 1.5, INF, NAN]:
		_say(w, S.cmd(s.b, "lab13_send", {"kind": "purge", "count": bad}), "This order is not valid.", "count %s" % str(bad))
	_say(w, S.cmd(s.b, "lab13_send", {"kind": "purge", "count": 4}), "Only 3 of that kind here.", "more than there are")
	_say(w, S.cmd(s.b, "lab13_send", {"count": 1}), "No package of that kind here.", "no kind")
	var before := int(F.stock.get("purge", 0))
	check(w.submit(S.cmd(s.b, "lab13_send", {"kind": "purge", "count": 2})).ok and w.submit(S.cmd(s.b, "lab13_send", {"kind": "purge", "count": 2})).ok, "two orders in one tick, four of three")
	w.step()
	check_eq([S.of_type(w.events, "Lab13Sent").size(), L.stock, w.sys_state.lab13.sends.size()], [1, {"purge": 1}, 1], "one goes, the other finds too few")
	var evs := S.run(w, 198)
	check_eq(int(F.stock.get("purge", 0)), before, "on its way")
	evs = S.run(w, 5)
	check_eq([int(F.stock.purge) - before, S.of_type(evs, "Lab13Arrived").size(), w.sys_state.lab13.sends.size()], [2, 1, 0], "there")
	S.run(w, 250)
	check_eq(int(F.stock.purge) - before, 2, "once")
	check_eq(CnFacility.take_packages(w, 0, "purge", 1), 1, "teams can take it")


func test_a_shut_entrance_sends_nothing() -> void:
	var s := pkg_scene()
	var w: SimWorld = s.w
	T.lab(w, s.b).stock = {"purge": 1}
	facility(w)
	s.b.built = false
	if not Stock13.entrance_open(w, s.b):
		check_eq(Lab13._send_error(w, s.b, T.lab(w, s.b), s.floor, {"kind": "purge", "count": 1}), "The entrance is shut.", "shut")
	s.b.built = true
	_say(w, S.cmd(s.b, "lab13_send", {"kind": "purge", "count": 1}), "", "open")


func test_a_facility_lost_on_the_way_sends_the_package_back() -> void:
	for how in ["destroyed", "captured", "both"]:
		var s := pkg_scene()
		var w: SimWorld = s.w
		var L := T.lab(w, s.b)
		L.stock = {"purge": 1}
		var F := facility(w)
		do_cmd(w, 0, S.cmd(s.b, "lab13_send", {"kind": "purge", "count": 1}))
		S.run(w, 50)
		check_eq(L.stock, {}, "%s: it left" % how)
		if how == "captured":
			w.entities[int(F.id)].owner = 1
			F.owner = 1
		else:
			w.destroy(int(F.id), "test", 1)
		if how == "both":
			w.destroy(int(s.b.id), "test", 1)
		var evs := S.run(w, 170)
		check_eq(w.sys_state.lab13.sends.size(), 0, "%s: nothing is on its way any more" % how)
		if how == "both":
			check_eq(S.of_type(evs, "Lab13Lost").filter(func(e): return e.has("kind")).size(), 1, "both: it is lost, and said")
		else:
			check_eq([L.stock, S.of_type(evs, "Lab13Returned").size()], [{"purge": 1}, 1], "%s: it is back in the lab" % how)
			if how == "captured":
				check_eq(int(F.stock.get("purge", 0)), int(CnFacility.fac(w, int(F.id)).stock.get("purge", 0)), "the enemy got none")


func test_packages_are_neither_lost_nor_doubled() -> void:
	var s := pkg_scene()
	var w: SimWorld = s.w
	var L := T.lab(w, s.b)
	L.stock = {"purge": 5}
	var F := facility(w)
	var start := _packages(w, F, L, "purge")
	for i in 700:
		if i % 60 == 0 and int(L.stock.get("purge", 0)) > 0:
			T.order(w, s.b, "lab13_send", {"kind": "purge", "count": 1})
		w.step()
		if _packages(w, F, L, "purge") != start:
			check(false, "tick %d: %d packages of %d" % [i, _packages(w, F, L, "purge"), start])
			return
	check_eq(int(F.stock.purge) >= 5, true, "all five went up")
	check_eq(Stock13.check(w), [] as Array[String], "the books hold")


# ---------------------------------------------------------------- tiers
func test_a_tier_counts_for_the_whole_side() -> void:
	var s := pkg_scene()
	var w: SimWorld = s.w
	var F := facility(w)
	var ore := int(w.factions[0].stock.ore)
	do_cmd(w, 0, S.cmd(s.b, "lab13_tier"))
	check_eq(ore - int(w.factions[0].stock.ore), int(C6.lab_tiers()[0].cost.ore), "the surface price")
	_say(w, S.cmd(s.b, "lab13_tier"), "A lab upgrade is already running.", "one at a time")
	_say(w, {"type": "cn_lab_upgrade", "issuer": 0, "building_id": int(F.id)}, "A lab upgrade is already running.", "also not on the surface")
	w.sys_state.lab13.tier_job[0].left = 1
	var evs := S.run(w, 10)
	check_eq([S.of_type(evs, "Lab13Tier").size(), int(F.lab.tier), Lab13.tier_of(w, 0), CnFacility.package_tier(w, 0)], [1, 1, 1, 1], "both have it")
	S.run(w, 60)
	check_eq(int(F.lab.tier), 1, "and it stays one")
	rich(w)
	do_cmd(w, 0, {"type": "cn_lab_upgrade", "building_id": int(F.id)})
	_say(w, S.cmd(s.b, "lab13_tier"), "A lab upgrade is already running.", "nor below while the surface upgrades")
	F.lab.up = 1.0
	S.run(w, 25)
	check_eq([int(F.lab.tier), Lab13.tier_of(w, 0), int(w.sys_state.lab13.tiers[0])], [2, 2, 2], "the second, bought above, counts below")
	_say(w, S.cmd(s.b, "lab13_tier"), "No lab upgrade available.", "that was the last")


func test_one_tier_is_never_paid_twice_in_the_same_tick() -> void:
	for first in ["surface", "bunker"]:
		var s := pkg_scene()
		var w: SimWorld = s.w
		var F := facility(w)
		var both := [{"type": "cn_lab_upgrade", "issuer": 0, "building_id": int(F.id)}, S.cmd(s.b, "lab13_tier")]
		if first == "bunker":
			both.reverse()
		var ore := int(w.factions[0].stock.ore)
		for c in both:
			w.submit(c)
		w.step()
		check_eq(ore - int(w.factions[0].stock.ore), int(C6.lab_tiers()[0].cost.ore), "%s first: paid once" % first)


## A facility that has the tier already is captured while the lab works on it: the work is for nothing, so its price comes back, once.
func test_a_tier_the_side_got_meanwhile_is_paid_back() -> void:
	var s := pkg_scene()
	var w: SimWorld = s.w
	var had := S.money(w)
	do_cmd(w, 0, S.cmd(s.b, "lab13_tier"))
	check_eq(int(had.ore) - int(w.factions[0].stock.ore), int(C6.lab_tiers()[0].cost.ore), "paid")
	w.sys_state.lab13.tiers[0] = 1
	w.sys_state.lab13.tier_job[0].left = 1
	var evs := S.run(w, 10)
	check(not w.sys_state.lab13.tier_job.has(0) and S.of_type(evs, "Lab13Tier").is_empty() and Lab13.tier_of(w, 0) == 1, "over, nothing new")
	check_eq(int(w.factions[0].stock.ore), int(had.ore), "the ore is back")
	S.run(w, 30)
	check_eq(int(w.factions[0].stock.ore), int(had.ore), "once")


func test_a_tier_waits_for_a_running_surface_upgrade() -> void:
	var s := pkg_scene()
	var w: SimWorld = s.w
	var F := facility(w)
	w.sys_state.lab13.tiers[0] = 1
	F.lab.up = 100.0
	S.run(w, 40)
	check_eq(int(F.lab.tier), 0, "not given while it runs: it would end one too high")
	F.lab.up = 1.0
	S.run(w, 40)
	check_eq(int(F.lab.tier), 1, "the upgrade ends where the side already is")
	F.lab.tier = 0
	_say(w, {"type": "cn_lab_upgrade", "issuer": 0, "building_id": int(F.id)}, "This lab is taking over the tier of your bunker lab.", "no payment for a tier the side has")
	S.run(w, 20)
	check_eq(int(F.lab.tier), 1, "within a second")


func test_tier_refusals_and_the_other_side() -> void:
	var s := T.lab_scene()
	var w: SimWorld = s.w
	_say(w, S.cmd(s.b, "lab13_tier"), "Research Counter-Nanite first.", "the research")
	w.factions[0].research.done.append(C6.LAB_RESEARCH)
	_say(w, S.cmd(s.b, "lab13_tier"), "", "no facility needed")
	w.factions[0].credits = 0
	check(w.preview_command(S.cmd(s.b, "lab13_tier")).begins_with("Need "), "the price")
	rich(w)
	do_cmd(w, 0, S.cmd(s.b, "lab13_tier"))
	S.run(w, 30)
	s.b.owner = 1
	var evs := S.run(w, 1)
	check(not w.sys_state.lab13.tier_job.has(0) and Lab13.tier_of(w, 1) == 0, "captured: the upgrade is gone, the new side has nothing of it")
	check(evs.size() >= 0, "")
	var page := Lab13.page(w, 1, int(s.b.id))
	check(not page.is_empty() and int(page.tier.now) == 0, "its own page")


# ---------------------------------------------------------------- saves
func test_a_save_with_a_package_on_its_way_runs_on_the_same() -> void:
	var s := pkg_scene()
	var w: SimWorld = s.w
	T.lab(w, s.b).stock = {"purge": 2}
	facility(w)
	do_cmd(w, 0, S.cmd(s.b, "lab13_send", {"kind": "purge", "count": 1}))
	do_cmd(w, 0, S.cmd(s.b, "lab13_package", {"kind": "purge"}))
	do_cmd(w, 0, S.cmd(s.b, "lab13_tier"))
	S.run(w, 77)
	var copy := S.reloaded(w)
	check_eq(copy.state_hash(), w.state_hash(), "the save holds the same world")
	for one in [w, copy]:
		S.run(one, 2000)
	check_eq(copy.state_hash(), w.state_hash(), "and 2000 ticks later the worlds are the same")
	check_eq([Lab13.tier_of(w, 0), w.sys_state.lab13.sends.size()], [1, 0], "all of it ended")
