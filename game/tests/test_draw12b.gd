extends "res://tests/test_base.gd"
## G12 "Still not done" round, lane draw12b: (1) unit types a side gets from its spawn systems (no production queue)
## have their sheets built ahead on low-priority worker threads, keeping only the atlas copy; (2) the facility-sign and
## effect pictures (fac_atmo7, fx_layer) are read on a worker thread at view setup in a window, not on the main thread.

const AC = preload("res://presentation/art/art_catalog.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const EntityLayer = preload("res://presentation/view/entity_layer.gd")
const Atmo = preload("res://presentation/view/fac_atmo7.gd")
const FxLayer = preload("res://presentation/view/fx_layer.gd")
const G5Art = preload("res://presentation/art/g5_art.gd")

const TEAM := Color(0.85, 0.25, 0.2)


class FakeMV extends RefCounted:
	var _world = null
	var snap: Dictionary = {}
	func team_color(_f: int) -> Color:
		return Color(0.2, 0.5, 1.0)


func _machine_world() -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].stage = 10
	c.sides[1].ai = false
	return SimWorld.new_match(c)


func test_spawn_defs_are_spawn_only_types() -> void:
	var defs: Array = EntityLayer.spawn_defs("machine", 10, "skirm9")
	check(defs.size() >= 3, "the Machine skirmish waves name several unit types (%d)" % defs.size())
	check(defs.has("g71_m_brute"), "the brute comes from the skirmish waves")
	var made := {}
	for pid in Content.table("production"):
		for u in (Content.table("production")[pid] as Dictionary).get("spawns", []):
			made[String(u)] = true
	for d in defs:
		check(not made.has(String(d)), "%s: no production item makes it" % d)
		var uf := String(Content.unit(String(d)).get("faction", ""))
		check(uf == "machine" or uf == "shared", "%s: a Machine or shared unit (%s)" % [d, uf])
	check(EntityLayer.spawn_defs("machine", 10, "no_such_system").is_empty(), "an unknown system names nothing")


func test_running_spawn_system_prefetches_its_types_once() -> void:
	var w := _machine_world()
	w.sys_state["skirm9"] = w.sys_state.get("skirm9", {})
	for src in EntityLayer.SPAWN_SRC:
		if src != "skirm9":
			w.sys_state.erase(src)   # only the skirmish waves run here
	var mv := FakeMV.new()
	mv._world = w
	var el = EntityLayer.new()
	el.mv = mv
	el.art.hd = false
	el.art.norm_async = true
	el._team = {0: TEAM, 1: Color(0.2, 0.5, 1.0)}
	el._ck = {0: "t0", 1: "t1"}
	var want: Array = EntityLayer.spawn_defs(String(w.factions[1].get("faction_def", "")), int(w.factions[1].get("stage", 8)), "skirm9")
	el._prefetch_spawns(Color.GRAY)
	check(want.size() > 0 and el.spawn_prefetches >= want.size(), "every Machine skirmish type handed to the prefetch (%d of %d)" % [el.spawn_prefetches, want.size()])
	var n0: int = el.spawn_prefetches
	el._prefetch_spawns(Color.GRAY)
	check_eq(el.spawn_prefetches, n0, "a running system is passed once per side")
	var queued := 0
	for key in el.art._nm_jobs:
		queued += 1 if bool(el.art._nm_jobs[key].get("lo", false)) else 0
	check(queued + el.art._lo.size() >= want.size(), "their builds are queued (%d)" % (queued + el.art._lo.size()))
	_drain(el.art)
	el.free()


## draw12br: the frame's prefetch pass (the line a match runs) hands the spawn types on, and a stage-8 Machine side
## gets its skirmish wave types too (the waves do not check stage_min: they send stage-10 brutes at stage 8).
func test_frame_prefetch_pass_hands_spawn_types_for_a_stage8_machine() -> void:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].stage = 8
	c.sides[1].ai = false
	var w := SimWorld.new_match(c)
	check_eq(int(w.factions[1].get("stage", 0)), 8, "the Machine side is at stage 8")
	w.sys_state["skirm9"] = w.sys_state.get("skirm9", {})
	for src in EntityLayer.SPAWN_SRC:
		if src != "skirm9":
			w.sys_state.erase(src)
	var mv := FakeMV.new()
	mv._world = w
	var el = EntityLayer.new()
	el.mv = mv
	el.art.hd = false
	el.art.norm_async = true
	el._team = {0: TEAM, 1: Color(0.2, 0.5, 1.0)}
	el._ck = {0: "t0", 1: "t1"}
	var e := PackedInt32Array()
	# a pass frame (a multiple of PREFETCH_EVERY) where a busy sim thread left the world unreadable: the live part
	# runs on the next frame the world can be read
	var pf: int = EntityLayer.PREFETCH_EVERY
	el._prefetch_pass(pf, 0, e, {}, e, e, PackedStringArray(), false, {}, {}, Color.GRAY)
	check_eq(el.spawn_prefetches, 0, "world not readable: nothing handed on")
	el._prefetch_pass(pf + 1, 0, e, {}, e, e, PackedStringArray(), true, {}, {}, Color.GRAY)
	check(el.spawn_prefetches >= 2, "the frame pass handed the skirmish types on (%d)" % el.spawn_prefetches)
	var keys := ""
	for key in el.art._nm_jobs:
		keys += String(key) + " "
	for k in el.art._lo:
		keys += str(k) + " "
	check(keys.contains("brute"), "the brute (stage_min 10) is among the stage-8 side's builds")
	_drain(el.art)
	el.free()


## draw12br: the LP director, Hive replication, Patron mercs, robot fleet and supply carriers name their types.
func test_more_spawn_systems_name_their_types() -> void:
	check(EntityLayer.spawn_defs("machine", 8, "skirm9").has("g71_m_brute"), "stage 8: the skirmish brute")
	check(EntityLayer.spawn_defs("machine", 8, "lp").has("g71_m_lazarus"), "the LP director's Lazarus")
	check(EntityLayer.spawn_defs("human_a", 8, "fleet71").has("g71_robot_dog"), "the fleet's robot dog")
	check(EntityLayer.spawn_defs("human_a", 8, "fleet71").has("g71_hunter_tank"), "the fleet's hunter tank")
	check(EntityLayer.spawn_defs("human_a", 8, "supply8").has("g8_cargo_carrier"), "the supply carrier")
	check(EntityLayer.spawn_defs("human_b", 8, "supply8").has("g8_b_cargo_carrier"), "the Human B supply carrier")
	check(not EntityLayer.spawn_defs("human_a", 8, "patron10").is_empty(), "the Patron mercs (%s)" % str(EntityLayer.spawn_defs("human_a", 8, "patron10")))
	check(not EntityLayer.spawn_defs("machine", 8, "hive9").is_empty(), "the Hive replicas")


## Waits for every started worker build of ba (no task left running when the test ends).
static func _drain(ba) -> void:
	for key in ba._nm_jobs:
		if int(ba._nm_jobs[key].id) >= 0:
			WorkerThreadPool.wait_for_task_completion(int(ba._nm_jobs[key].id))
			ba._nm_jobs[key].id = -2
	ba._lo.clear()


func test_spawn_prefetch_builds_behind_on_low_threads_and_keeps_only_the_atlas_copy() -> void:
	var defs: Array = EntityLayer.spawn_defs("machine", 10, "skirm9")
	if not check(defs.size() >= 3, "spawn types to build"):
		return
	var ba = BatchArt.new()
	ba.hd = false
	ba.norm_async = true
	var keys: Array = []
	var had := {}
	for d in defs:
		var s: Dictionary = ba._unit_spec(String(d))
		if s.is_empty():
			continue
		var file := String(G5Art.squad_sheet(s.spec, 0).file)
		had[file] = AC._imgs.has(file)
		keys.append([file + "|t9", file])
		ba.prefetch_spawn(String(d), TEAM, "t9")
	if not check(keys.size() >= 3, "sheets to build (%d)" % keys.size()):
		return
	var lo_run := 0
	for key in ba._nm_jobs:
		if bool(ba._nm_jobs[key].get("lo", false)) and int(ba._nm_jobs[key].id) >= 0:
			lo_run += 1
	check(lo_run >= 1 and lo_run <= BatchArt.LO_JOBS, "at most LO_JOBS spawn builds at once (%d)" % lo_run)
	check(lo_run < BatchArt.JOBS, "a slot stays free for a unit on screen")
	check(ba._lo.size() + lo_run >= keys.size(), "the rest wait their turn (%d waiting)" % ba._lo.size())
	ba.prefetch_spawn(String(defs[0]), TEAM, "t9")
	check(ba._lo.size() + lo_run <= keys.size(), "asked again: not queued twice")
	var t0 := Time.get_ticks_msec()
	while ba.lo_built < keys.size() and Time.get_ticks_msec() - t0 < 60000:
		ba.flush_frame()
		OS.delay_msec(5)
	check_eq(ba.lo_built, keys.size(), "every spawn sheet built and landed")
	for k in keys:
		check(ba.atlas.page_of(String(k[0])) >= 0, "%s is in the atlas" % k[0])
		if not bool(had[k[1]]):
			check(not AC._imgs.has(String(k[1])), "%s: the decoded file is not kept (memory)" % k[1])
	ba.prefetch_spawn(String(defs[0]), TEAM, "t9")
	check(ba._lo.is_empty(), "a built sheet is not queued again")


func test_atmo7_pictures_read_on_a_worker_thread() -> void:
	var man = JSON.parse_string(FileAccess.get_file_as_string(Atmo.ART_DIR + "manifest.json"))
	var a: Dictionary = (man as Dictionary).get("atmo7", {})
	if not check(a.size() >= 50, "atmo7 pictures in the manifest (%d)" % a.size()):
		return
	# in line first (the reference atlas), then forget the pictures and set up again on the worker path
	var ref = Atmo.new()
	ref.set("art_async", false)
	ref.setup(FakeMV.new())
	check(ref._atlas != null, "in-line setup packs the atlas")
	var ref_px: PackedByteArray = ref._atlas.get_image().get_data()
	var ref_n: int = ref._spr.size()
	ref.free()
	for k in a:
		AC._imgs.erase(Atmo.ART_DIR + String(a[k].file))
		AC._texs.erase(Atmo.ART_DIR + String(a[k].file))
	var d0 := AC.main_decodes
	var L = Atmo.new()
	L.set("art_async", true)
	L.setup(FakeMV.new())
	check_eq(AC.main_decodes - d0, 0, "no atmo7 picture read on the main thread at setup")
	check(L._spr.is_empty() and L._atlas == null, "nothing drawn from a picture until it lands")
	check(int(L.get("_art_task")) >= 0, "the read runs on a worker thread")
	var t0 := Time.get_ticks_msec()
	while not WorkerThreadPool.is_task_completed(int(L._art_task)) and Time.get_ticks_msec() - t0 < 20000:
		OS.delay_msec(5)
	L._art_poll()
	check_eq(AC.main_decodes - d0, 0, "landing reads nothing on the main thread")
	check_eq(L._spr.size(), ref_n, "every sprite after the landing")
	check(L._atlas != null and L._atlas.get_image().get_data() == ref_px, "same atlas pixels as the in-line read")
	check(L.art_landed_frames >= 0, "the landing is recorded")
	for k in a:
		check(AC._imgs.has(Atmo.ART_DIR + String(a[k].file)), "%s cached for the next setup" % k)
		break
	L.free()


func test_effect_pictures_read_on_a_worker_thread() -> void:
	AC.load_all()
	var names: Array = ["muzzle", "explosion_small", "explosion_large", "smoke", "flame_jet"] + FxLayer.AIR_FX
	var files := {}
	for n in names:
		var f := String(AC._man.get("effects", {}).get(n, {}).get("file", ""))
		if f != "":
			files[n] = f
	if not check(files.size() >= 5, "effect pictures in the manifest (%d)" % files.size()):
		return
	var ref := {}
	var fx0 = FxLayer.new()
	fx0.setup(null)   # not in the tree: the in-line read (the reference)
	for n in files:
		ref[n] = (fx0._frames.get(n, []) as Array).size()
	fx0.free()
	for n in files:
		AC._fx.erase(n)
		AC._imgs.erase(files[n])
	var fx = FxLayer.new()
	fx.set("fx_async_on", true)   # as in a window
	var d0 := AC.main_decodes
	fx.setup(null)
	check_eq(AC.main_decodes - d0, 0, "no effect picture read on the main thread at setup")
	check(int(fx.get("_fx_task")) >= 0, "the read runs on a worker thread")
	check(not fx.fx_landed, "not landed yet")
	var t0 := Time.get_ticks_msec()
	while not WorkerThreadPool.is_task_completed(int(fx._fx_task)) and Time.get_ticks_msec() - t0 < 20000:
		OS.delay_msec(5)
	fx._fx_poll()   # in a match: the process_frame poll, or tick() when set up outside the tree
	check(fx.fx_landed, "landed")
	check_eq(AC.main_decodes - d0, 0, "landing reads nothing on the main thread")
	for n in files:
		check_eq((fx._frames.get(n, []) as Array).size(), int(ref[n]), "%s: same frames as the in-line read" % n)
	fx.free()
