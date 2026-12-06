extends "res://tests/test_base.gd"
## G10 Task 1+3: Shadow Coalition registry, 61-core seed, doctrine facade.

const Coalition10 = preload("res://sim/systems/coalition10.gd")
const CoalitionCommand = preload("res://presentation/ui10/coalition_command.gd")
const RenderSnap = preload("res://sim/render_snap.gd")

const G10_CORE_IDS := [
	"x_cell_rifle", "x_cell_at", "x_cell_sapper", "x_cell_medic", "x_ambush_cell", "x_sleeper_cell",
	"x_backdoor_hacker", "x_broker", "x_pmc_rifle", "x_pmc_assault", "x_pmc_sniper", "x_pmc_ew", "x_officer",
	"x_ghost_infiltrator",
	"x_technical_mg", "x_technical_rocket", "x_technical_aa", "x_technical_mortar", "x_technical_recoilless",
	"x_captured_tank", "x_refit_ifv", "x_shock_truck", "x_stealth_apc", "x_ghost_runner", "x_exo_mule",
	"x_recovery_truck", "x_ghost_drone_carrier", "x_prototype_walker",
	"x_stealth_drone", "x_shock_drone", "x_recon_drone", "x_silent_rotor", "x_stealth_transport", "x_patron_cas",
	"x_river_ghost", "x_mini_sub", "x_smuggler_boat", "x_patrol_boat",
	"x_death_strike", "x_death_assault", "x_death_recon", "x_shadow_pathfinder", "x_shadow_ew",
	"x_shadow_signal", "x_shadow_decoy", "x_anchor_tech", "x_anchor_medic",
	"x_safehouse", "x_tunnel_entrance", "x_cache", "x_weld_shop", "x_black_market", "x_broker_exchange",
	"x_patron_office", "x_disguised_workshop", "x_bunker_hatch", "x_underground_barracks",
	"x_underground_factory", "x_ghost_complex", "x_forward_repair", "x_vault_core",
]

const ROLE_KEYS := [
	"hq", "power", "depot", "barracks", "factory", "refinery", "defense",
	"builder", "gatherer", "infantry", "antitank", "recon", "light", "heavy",
	"artillery", "officer", "supply", "air",
]


func test_shadow_coalition_registered() -> void:
	Content.load_all()
	var f: Dictionary = Content.faction("shadow_coalition")
	check(not f.is_empty(), "shadow_coalition faction missing")
	check_eq(String(f.get("archetype", "")), "Coalition", "archetype")
	check(Content.faction_ids().has("shadow_coalition"), "faction_ids includes shadow_coalition")


func test_shadow_roles_and_start_units_resolve() -> void:
	Content.load_all()
	for role in ROLE_KEYS:
		var rid := Content.role("shadow_coalition", role)
		check(rid != "", "role %s empty" % role)
		var is_bld: bool = role in ["hq", "power", "depot", "barracks", "factory", "refinery", "defense"]
		var d: Dictionary = Content.building(rid) if is_bld else Content.unit(rid)
		check(not d.is_empty(), "role %s def %s missing" % [role, rid])
		check_eq(String(d.get("faction", "")), "shadow_coalition", "role %s faction" % role)
	var fac: Dictionary = Content.faction("shadow_coalition")
	var starts: Array = fac.get("start_units", [])
	check(starts.size() > 0, "start_units empty")
	for sid in starts:
		var u: Dictionary = Content.unit(String(sid))
		check(not u.is_empty(), "start unit %s missing" % sid)
	var c := SimWorld.default_config()
	c.sides = [
		{"faction": "shadow_coalition", "stage": 8, "credits": 5000, "ai": false, "name": "X", "team": 0},
		{"faction": "human_a", "stage": 8, "credits": 5000, "ai": false, "name": "A", "team": 1},
	]
	var w := SimWorld.new_match(c)
	var hq_def := Content.role("shadow_coalition", "hq")
	check_eq(w.buildings_of(0, hq_def).size(), 1, "Coalition HQ placed")
	check(w.units_of(0).size() >= 1, "Coalition start units spawned")


func test_g10_fragments_load_after_g71() -> void:
	Content.load_all()
	var dirs: Array = Content.FRAGMENT_DIRS
	var i71 := dirs.find("res://content/g71")
	var i10 := dirs.find("res://content/g10")
	check(i71 >= 0 and i10 >= 0, "g71 and g10 fragment dirs present")
	check(i10 > i71, "g10 must merge after g71")
	check(not Content.unit("x_cell_rifle").is_empty(), "x_cell_rifle from g10 fragment")
	check(not Content.building("x_safehouse").is_empty(), "x_safehouse from g10 fragment")
	check(not Content.production("x_cell_rifle").is_empty(), "x_cell_rifle production from g10")


func test_core_manifest_has_at_least_60_gameplay_defs() -> void:
	Content.load_all()
	check_eq(G10_CORE_IDS.size(), 61, "manifest size")
	var seen := {}
	var units_n := 0
	var blds_n := 0
	for id in G10_CORE_IDS:
		check(not seen.has(id), "duplicate core id %s" % id)
		seen[id] = true
		var u: Dictionary = Content.unit(id)
		var b: Dictionary = Content.building(id)
		check(u.is_empty() != b.is_empty(), "id %s must be unit XOR building" % id)
		if not u.is_empty():
			units_n += 1
			check_eq(String(u.get("faction", "")), "shadow_coalition", "%s faction" % id)
			var prod: Dictionary = Content.production(id)
			check(not prod.is_empty(), "%s missing production" % id)
			var fac := String(prod.get("facility", ""))
			check(not Content.building(fac).is_empty(), "%s facility %s missing" % [id, fac])
		else:
			blds_n += 1
			check_eq(String(b.get("faction", "")), "shadow_coalition", "%s faction" % id)
	check(units_n + blds_n >= 60, "core gameplay defs >= 60 (got %d)" % (units_n + blds_n))
	check_eq(units_n, 47, "unit count")
	check_eq(blds_n, 14, "building count")


func _coalition_world() -> SimWorld:
	var c := SimWorld.default_config()
	c.sides = [
		{"faction": "shadow_coalition", "stage": 8, "credits": 5000, "ai": false, "name": "X", "team": 0},
		{"faction": "human_a", "stage": 8, "credits": 5000, "ai": false, "name": "A", "team": 1},
	]
	return SimWorld.new_match(c)


func test_coalition_doctrine_default_and_board_schema() -> void:
	Content.load_all()
	var w := _coalition_world()
	check(Coalition10.active(w, 0), "fid0 active")
	check(not Coalition10.active(w, 1), "fid1 not Coalition")
	check_eq(Coalition10.layer(w, 0), "cells", "default layer")
	var b: Dictionary = Coalition10.board(w, 0)
	check_eq(String(b.get("intent", "")), "harry", "default intent harry")
	for k in ["cells", "contracts", "patron_favour", "intel_grade", "ghost_ready", "tech_sources"]:
		check(b.has(k), "board missing %s" % k)
	# Without evidence, bleed/flex/strike/exfil are rejected
	Coalition10.set_intent(w, 0, "bleed")
	check_eq(String(Coalition10.board(w, 0).get("intent", "")), "harry", "bleed blocked without evidence")
	Coalition10.note_evidence(w, 0, "probes", 1)
	Coalition10.set_intent(w, 0, "bleed")
	check_eq(String(Coalition10.board(w, 0).get("intent", "")), "bleed", "bleed after probes")
	Coalition10.note_evidence(w, 0, "gap", 1)
	Coalition10.set_intent(w, 0, "flex")
	check_eq(String(Coalition10.board(w, 0).get("intent", "")), "flex", "flex after gap")
	check(w.sys_state.has("coalition10"), "lazy state created for Coalition match")


func test_coalition_command_surface_and_advanced_closed() -> void:
	Content.load_all()
	var w := _coalition_world()
	var host := Node.new()
	var ui = CoalitionCommand.new()
	host.add_child(ui)
	ui.world_override = w
	ui.fid_override = 0
	ui.refresh()
	check(ui.visible, "command visible for Coalition")
	check(not ui.advanced_open, "Advanced closed by default")
	check(not ui._adv_box.visible, "Advanced drawer hidden")
	host.free()


func test_non_coalition_match_creates_no_g10_state() -> void:
	Content.load_all()
	var c := SimWorld.default_config()
	c.sides = [
		{"faction": "human_a", "stage": 8, "credits": 2000, "ai": false, "name": "A", "team": 0},
		{"faction": "machine", "stage": 8, "credits": 2000, "ai": false, "name": "M", "team": 1},
	]
	var w := SimWorld.new_match(c)
	Coalition10.tick(w)
	check(not w.sys_state.has("coalition10"), "no coalition10 state without Coalition side")
	RenderSnap.build(w)
	var snap: Dictionary = RenderSnap.latest(w)
	check(not snap.has("coalition10"), "render snap omits coalition10 when unused")
	for _i in 30:
		w.step()
	var mid := w.state_hash()
	var w2 := SimWorld.new_match(c)
	for _j in 30:
		w2.step()
	check_eq(mid, w2.state_hash(), "non-Coalition two-run hash")


const MOVE_OK := {
	"foot": true, "vehicle": true, "amphibious": true, "naval_small": true, "naval": true,
	"air": true, "air_low": true, "air_high": true,
}


func test_core_roster_unique_ids_and_faction_ownership() -> void:
	Content.load_all()
	var seen := {}
	for id in G10_CORE_IDS:
		check(not seen.has(id), "duplicate core id %s" % id)
		seen[id] = true
		var u: Dictionary = Content.unit(id)
		var b: Dictionary = Content.building(id)
		check(u.is_empty() != b.is_empty(), "%s must be unit XOR building" % id)
		var d: Dictionary = u if not u.is_empty() else b
		check_eq(String(d.get("faction", "")), "shadow_coalition", "%s faction" % id)
		check(d.has("stage_min") and d.has("stage_max"), "%s stage_min/max" % id)
		check(int(d.get("stage_min", 99)) <= int(d.get("stage_max", 0)), "%s stage band" % id)


func test_core_producer_closure_and_costs() -> void:
	Content.load_all()
	for id in G10_CORE_IDS:
		var u: Dictionary = Content.unit(id)
		if u.is_empty():
			var b: Dictionary = Content.building(id)
			check(b.has("cost"), "%s building cost" % id)
			continue
		check(int(u.get("pop", 0)) > 0, "%s pop" % id)
		check(u.has("cost") and int(u.cost.get("credits", -1)) >= 0, "%s unit cost" % id)
		var mc := String(u.get("move_class", ""))
		check(MOVE_OK.has(mc), "%s move_class %s" % [id, mc])
		var wpn := String(u.get("weapon", ""))
		check(not Content.weapon(wpn).is_empty(), "%s weapon %s" % [id, wpn])
		var prod: Dictionary = Content.production(id)
		check(not prod.is_empty(), "%s production row" % id)
		check_eq(String(prod.get("faction", "")), "shadow_coalition", "%s prod faction" % id)
		var fac := String(prod.get("facility", ""))
		var fb: Dictionary = Content.building(fac)
		check(not fb.is_empty(), "%s facility %s missing" % [id, fac])
		check_eq(String(fb.get("faction", "")), "shadow_coalition", "%s facility faction" % id)
		check(prod.has("cost") and int(prod.cost.get("credits", -1)) >= 0, "%s prod cost" % id)


func test_core_roles_closed_at_stages_7_to_10() -> void:
	Content.load_all()
	for stage in [7, 8, 9, 10]:
		for role in ROLE_KEYS:
			var rid := Content.role("shadow_coalition", role, stage)
			# Empty stage_roles overrides (e.g. air@7 in factions.json) are intentional faction policy.
			if rid == "":
				continue
			var is_bld: bool = role in ["hq", "power", "depot", "barracks", "factory", "refinery", "defense"]
			var d: Dictionary = Content.building(rid) if is_bld else Content.unit(rid)
			check(not d.is_empty(), "role %s@%d def %s missing" % [role, stage, rid])
			check_eq(String(d.get("faction", "")), "shadow_coalition", "role %s@%d faction" % [role, stage])
			check(Content.available(d, stage), "role %s@%d stage gate %s" % [role, stage, rid])


func test_core_stage_progression_bands() -> void:
	Content.load_all()
	# Stage 7 cells/technicals
	for id in ["x_sleeper_cell", "x_technical_mg", "x_technical_mortar", "x_shock_truck", "x_underground_factory"]:
		var d: Dictionary = Content.unit(id) if not Content.unit(id).is_empty() else Content.building(id)
		check(int(d.get("stage_min", 99)) <= 7, "%s should unlock by stage 7" % id)
	# Stage 8 contracts/naval/Mk I
	for id in ["x_pmc_rifle", "x_river_ghost", "x_death_strike", "x_broker_exchange", "x_ghost_complex"]:
		var d2: Dictionary = Content.unit(id) if not Content.unit(id).is_empty() else Content.building(id)
		check_eq(int(d2.get("stage_min", -1)), 8, "%s stage_min 8" % id)
	# Stage 9 EW/Mk II/advanced patron
	for id in ["x_pmc_ew", "x_shadow_ew", "x_patron_cas", "x_stealth_drone"]:
		check_eq(int(Content.unit(id).get("stage_min", -1)), 9, "%s stage_min 9" % id)
	# Stage 10 prototypes/apex
	check_eq(int(Content.unit("x_prototype_walker").get("stage_max", 0)), 13, "walker stage_max")
	check_eq(int(Content.unit("x_prototype_walker").get("stage_min", -1)), 10, "walker stage_min 10")
	check_eq(int(Content.building("x_vault_core").get("stage_min", -1)), 10, "vault stage_min 10")
	check(bool(Content.unit("x_prototype_walker").get("apex", false)) or int(Content.unit("x_prototype_walker").get("mk", 0)) >= 2, "walker apex/mk mark")


## Task 8 Step 4 — approved-core art coverage (deferred TECHNICAL/SAFEHOUSE allowed as placeholders).
const G10_APPROVED_ART_IDS := [
	"x_cell_rifle", "x_cell_at", "x_cell_sapper", "x_cell_medic", "x_ambush_cell", "x_sleeper_cell",
	"x_backdoor_hacker", "x_broker", "x_pmc_rifle", "x_pmc_assault", "x_pmc_sniper", "x_pmc_ew", "x_officer",
	"x_ghost_infiltrator",
	"x_death_strike", "x_death_assault", "x_death_recon", "x_shadow_pathfinder", "x_shadow_ew",
	"x_shadow_signal", "x_shadow_decoy", "x_anchor_tech", "x_anchor_medic",
	"x_prototype_walker",
	"x_patron_cas", "x_silent_rotor", "x_stealth_transport", "x_stealth_drone", "x_shock_drone", "x_recon_drone",
]

const G10_DEFERRED_ART_IDS := [
	"x_technical_mg", "x_technical_rocket", "x_technical_aa", "x_technical_mortar", "x_technical_recoilless",
	"x_captured_tank", "x_refit_ifv", "x_shock_truck", "x_stealth_apc", "x_ghost_runner", "x_exo_mule",
	"x_recovery_truck", "x_ghost_drone_carrier",
	"x_river_ghost", "x_mini_sub", "x_smuggler_boat", "x_patrol_boat",
	"x_safehouse", "x_tunnel_entrance", "x_cache", "x_weld_shop", "x_black_market", "x_broker_exchange",
	"x_patron_office", "x_disguised_workshop", "x_bunker_hatch", "x_underground_barracks",
	"x_underground_factory", "x_ghost_complex", "x_forward_repair", "x_vault_core",
]


func _g10_art_spec(id: String) -> Dictionary:
	var man: Dictionary = ArtCatalog.manifest()
	for sec in ["infantry", "vehicles", "buildings", "air", "naval", "units"]:
		var bucket = man.get(sec, {})
		if bucket is Dictionary and bucket.has(id):
			return bucket[id]
	return {}


## REBUILD12 (owner decision 2026-12-04, "Yes, eight facings", docs/g12/REBUILD12_CONTRACT.md): a Shadow Coalition
## unit rebuilt as a model has eight facing rows; the pictures that were not rebuilt (buildings) keep four.
func _g10_rows(spec: Dictionary) -> int:
	return 8 if spec.get("rebuilt12") is Dictionary else 4


func test_g10_approved_art_catalog_coverage() -> void:
	ArtCatalog.load_all()
	check((ArtCatalog.manifest().get("g5_groups", []) as Array).has("g10_coalition"), "g10_coalition group merged")
	check_eq(G10_APPROVED_ART_IDS.size(), 30, "approved art id count")
	for id in G10_APPROVED_ART_IDS:
		var spec := _g10_art_spec(id)
		check(not spec.is_empty(), "approved art missing for %s" % id)
		check_eq(int(spec.get("facings", 0)), _g10_rows(spec), "%s facings" % id)
		check(int(spec.get("fw", 0)) > 0 and int(spec.get("fh", 0)) > 0, "%s dimensions" % id)
		var frames: Array = spec.get("frames", [])
		check(frames.size() >= 4, "%s has anim frames (>=4)" % id)
		check(frames.has("idle"), "%s has idle" % id)
		var img: Image = ArtCatalog._image(String(spec.get("file", "")))
		check(img != null and img.get_width() > 0 and img.get_height() > 0, "%s sheet loads" % id)
		check(img.get_width() >= int(spec.get("fw", 80)) * frames.size(), "%s sheet width matches frames" % id)
		var mask_path := String(spec.get("mask", ""))
		check(mask_path != "", "%s mask path" % id)
		var msk: Image = ArtCatalog._image(mask_path)
		check(msk != null and msk.get_width() == img.get_width() and msk.get_height() == img.get_height(), "%s mask dims" % id)
		var icons: Dictionary = ArtCatalog.manifest().get("icons", {})
		check(icons.has(id), "%s icon present" % id)


func test_g10_approved_art_is_drawable() -> void:
	var BatchArt = preload("res://presentation/view/batch_art.gd")
	var art = BatchArt.new()
	var man := ArtCatalog.manifest()
	check_eq(G10_DEFERRED_ART_IDS.size(), 31, "deferred art id count")
	for i in G10_DEFERRED_ART_IDS.size():
		var id: String = G10_DEFERRED_ART_IDS[i]
		var spec := _g10_art_spec(id)
		var style: Dictionary = spec.get("g10", {})
		check(bool(style.get("owner_look_approved", false)) and not bool(style.get("approved_core", false)),
			"%s has owner-approved art" % id)
		check(ArtCatalog.icon(id) != ArtCatalog._ph(), "%s has a drawable icon" % id)
		if man.buildings.has(id):
			check_eq(int(spec.get("size", 0)), int(Content.building(id).size), "%s art footprint" % id)
			for facing in 4:
				for state in ["", "_hidden", "_damaged", "_build_0", "_build_1", "_build_2"]:
					var name := "rot_%d%s" % [facing, state]
					var entry: Dictionary = spec.states.get(name, {})
					check(not entry.is_empty(), "%s has %s" % [id, name])
			var b := {"kind": "building", "owner": 0, "id": i, "def": id, "built": true}
			art.resolve_static(b, Color.WHITE, "test", "hidden")
			check(art.out_page >= 0, "%s cover sprite resolves" % id)
		else:
			var u := {"kind": "unit", "owner": 0, "id": i, "def": id}
			var cached: Array = art.cache_unit(u, Color.WHITE, "test")
			check(int(cached[2]) >= 0 and int(cached[41]) == _g10_rows(_g10_art_spec(id)), "%s uses its own facing rows in the atlas" % id)
			check(int(cached[7]) >= 0 and int(cached[11]) >= 0, "%s has motion and fire frames" % id)


## Post-lock anim/air overhaul — Ghost Wing real poses + unique air fleet.
const G10_GHOST_SET_IDS := [
	"x_ghost_base", "x_ghost_judge", "x_ghost_warden", "x_ghost_shade", "x_ghost_sergeant",
	"x_ghost_mk1", "x_ghost_mk2", "x_ghost_mk3",
	"x_ghost_ace_01", "x_ghost_ace_02", "x_ghost_ace_03", "x_ghost_ace_04", "x_ghost_ace_05",
	"x_ghost_ace_06", "x_ghost_ace_07", "x_ghost_ace_08", "x_ghost_ace_09",
]

const G10_CAMO_STATES := ["rest", "walk", "sprint", "fire", "hit", "battery", "shield"]
const G10_ANIM_FRAMES_INF := ["idle", "walk_a", "walk_b", "run_0", "fire", "hit", "die_0"]
const G10_ANIM_FRAMES_AIR := ["idle", "flight", "fire", "hit"]

const G10_AIR_STATE_IDS := [
	"x_patron_cas", "x_silent_rotor", "x_stealth_transport",
	"x_stealth_drone", "x_shock_drone", "x_recon_drone",
]


func test_g10_ghost_wing_set_coverage() -> void:
	ArtCatalog.load_all()
	check_eq(G10_GHOST_SET_IDS.size(), 17, "ghost wing set id count")
	for id in G10_GHOST_SET_IDS:
		var spec := _g10_art_spec(id)
		check(not spec.is_empty(), "ghost set missing %s" % id)
		check_eq(int(spec.get("facings", 0)), _g10_rows(spec), "%s facings" % id)
		var g10 = spec.get("g10", {})
		check(g10 is Dictionary and bool(g10.get("ghost_wing", false)), "%s ghost_wing flag" % id)
		check(bool(g10.get("approved_core", false)), "%s approved_core" % id)
		check(bool(g10.get("anim_board", false)), "%s anim_board flag" % id)
		var frames: Array = spec.get("frames", [])
		check(frames.size() >= G10_ANIM_FRAMES_INF.size(), "%s real anim frames" % id)
		for fname in G10_ANIM_FRAMES_INF:
			check(frames.has(fname), "%s missing anim frame %s" % [id, fname])
		var img: Image = ArtCatalog._image(String(spec.get("file", "")))
		check(img != null and img.get_width() >= 80 * G10_ANIM_FRAMES_INF.size(), "%s multi-frame sheet" % id)
		var states = spec.get("states", {})
		check(states is Dictionary and states.size() >= G10_CAMO_STATES.size(), "%s pose-state crops" % id)
		for st in G10_CAMO_STATES:
			check(states.has(st), "%s missing state %s" % [id, st])
			var sspec: Dictionary = states[st]
			var simg: Image = ArtCatalog._image(String(sspec.get("file", "")))
			check(simg != null and simg.get_width() > 0, "%s state %s loads" % [id, st])
			check(String(sspec.get("pose", "")) != "", "%s state %s has pose" % [id, st])


func test_g10_close_air_state_polish() -> void:
	ArtCatalog.load_all()
	var sil_hashes := {}
	for id in G10_AIR_STATE_IDS:
		var spec := _g10_art_spec(id)
		check(not spec.is_empty(), "air state missing %s" % id)
		var frames: Array = spec.get("frames", [])
		check(frames.size() >= G10_ANIM_FRAMES_AIR.size(), "%s has air anim frames" % id)
		for fname in G10_ANIM_FRAMES_AIR:
			check(frames.has(fname), "%s missing air frame %s" % [id, fname])
		var img: Image = ArtCatalog._image(String(spec.get("file", "")))
		check(img != null and img.get_width() >= 80 * G10_ANIM_FRAMES_AIR.size(), "%s multi-frame air sheet" % id)
		var g10 = spec.get("g10", {})
		check(g10 is Dictionary and (g10.get("air_states") is Array), "%s air_states meta" % id)
		check(bool(g10.get("unique_air", false)), "%s unique_air flag" % id)
		## Idle E-facing crop must differ across air ids (no shared silhouette).
		var idle := img.get_region(Rect2i(0, 64, 80, 64))
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_MD5)
		ctx.update(idle.get_data())
		var h := ctx.finish().hex_encode()
		check(not sil_hashes.has(h), "%s silhouette must be unique vs %s" % [id, sil_hashes.get(h, "")])
		sil_hashes[h] = id


func test_g10_four_facing_sheets_resolve_at_runtime() -> void:
	var BatchArt = preload("res://presentation/view/batch_art.gd")
	var ViewUtil = preload("res://presentation/view/view_util.gd")
	var batch = BatchArt.new()
	var saved: int = ViewUtil.view_facing
	var ids := ["x_death_strike", "x_stealth_transport", "x_patron_cas", "x_silent_rotor",
		"x_stealth_drone", "x_shock_drone", "x_recon_drone"]
	for i in ids.size():
		var e := {"id": i, "def": ids[i], "kind": "unit", "owner": 0, "facing": PI * 0.5, "firing": 1}
		var cached: Array = batch.cache_unit(e, Color.WHITE, "test")
		check(int(cached[2]) >= 0 and int(cached[41]) == _g10_rows(_g10_art_spec(ids[i])), "%s uses its own facing rows in the atlas" % ids[i])
		if int(cached[2]) < 0:
			continue
		var size := Vector2(cached[4], cached[5])
		var rows := _g10_rows(_g10_art_spec(ids[i]))
		var seen := {}
		for camera in 4:
			ViewUtil.view_facing = camera
			batch.resolve_unit(e, Color.WHITE, "test", 0.0)
			var sprite := ArtCatalog.entity_sprite(e, Color.WHITE, 0.0)
			var pixels: Image = sprite.texture.get_image()
			if rows == 4:
				var row := posmod(1 - camera, 4)
				var expected := Rect2(Vector2(cached[3]) + Vector2(cached[7], row) * size, size)
				check_eq(batch.out_src, expected, "%s firing region at camera %d" % [ids[i], camera])
				check(pixels != null and pixels.get_size() == Vector2i(size) and pixels.get_used_rect().has_area(),
					"%s has visible pixels at camera %d" % [ids[i], camera])
			else:
				# REBUILD12: an eight-row sheet is packed (each cell trimmed to its picture), so the region is the
				# packed cell of the facing this camera shows, not a whole cell of a four-row grid
				check(batch.out_src.has_area() and batch.out_src.size.x <= size.x and batch.out_src.size.y <= size.y,
					"%s firing region at camera %d is a packed cell" % [ids[i], camera])
				seen[batch.out_src] = true
				check(pixels != null and pixels.get_used_rect().has_area(), "%s has visible pixels at camera %d" % [ids[i], camera])
		if rows == 8:
			check_eq(seen.size(), 4, "%s shows a different facing at each of the four cameras" % ids[i])
	ViewUtil.view_facing = saved


static func _laser_green(c: Color) -> bool:
	return c.a > 0.5 and c.g8 >= 215 and c.r8 <= 110 and c.b8 <= 135


func test_g10_runtime_poses_follow_snapshot_state() -> void:
	var BatchArt = preload("res://presentation/view/batch_art.gd")
	var batch = BatchArt.new()
	var w := _coalition_world()
	var uid := w.spawn_unit("x_death_strike", 0, Vector2(12, 12))
	var e: Dictionary = w.entities[uid]
	var cache: Array = batch.cache_unit(e, Color.WHITE, "test")
	check(int(cache[2]) >= 0 and not (cache[42] as Dictionary).is_empty(), "Death squad pose sheet loads")
	if (cache[42] as Dictionary).is_empty():
		return
	var day := BatchArt.coalition_pose(cache, 0, false, false, 0.0, uid)
	var art_spec := _g10_art_spec("x_death_strike")
	var frames: Array = art_spec.frames
	var image: Image = ArtCatalog._image(art_spec.file)
	var size := Vector2i(cache[4], cache[5])
	var day_pixels := image.get_region(Rect2i(Vector2i(day * size.x, size.y), size))
	for phase in ["day", "dusk", "night", "dawn"]:
		w.sys_state["tod71"] = {"phase": phase}
		RenderSnap.build(w)
		var down: bool = RenderSnap.latest(w).get("nvg_down", false)
		check_eq(down, phase in ["dusk", "night"], "%s NVG state" % phase)
		var fi := BatchArt.coalition_pose(cache, 0, down, false, 0.0, uid)
		check_eq(frames[fi], "idle_nvg_down" if down else "idle", "%s selects the right NVG frame" % phase)
		var pixels := image.get_region(Rect2i(Vector2i(fi * size.x, size.y), size))
		check_eq(pixels.get_data() == day_pixels.get_data(), not down, "%s sprite pixels match the NVG state" % phase)
	e.last_hit_tick = w.tick
	RenderSnap.build(w)
	var sn := RenderSnap.latest(w)
	var flags: int = sn.flags[sn.ids.find(uid)]
	var hit := BatchArt.coalition_pose(cache, flags, false, false, 0.0, uid)
	check_eq(frames[hit], "hit", "recent damage selects the hit reaction")
	var run := BatchArt.coalition_pose(cache, RenderSnap.FLAG_MOVING, false, true, 0.0, 0)
	check_eq(frames[run], "run_0", "sprint uses its own pose")
	check_eq(cache[42].die.size(), 3, "death has three stages")
	var fire := BatchArt.coalition_pose(cache, RenderSnap.FLAG_FIRING, false, false, 0.0, uid)
	check_eq(frames[fire], "fire", "firing selects the shouldered weapon pose")
	# REBUILD12: the rebuilt figure has a green helmet lens in every pose, so the beam is told by how much bright
	# laser green the firing pose adds over the pose at rest (the old picture used two exact beam colours)
	var fire_green := 0
	var idle_green := 0
	for row in image.get_height() / size.y:
		for y in size.y:
			for x in size.x:
				fire_green += int(_laser_green(image.get_pixel(fire * size.x + x, row * size.y + y)))
				idle_green += int(_laser_green(image.get_pixel(day * size.x + x, row * size.y + y)))
	check(fire_green >= idle_green + 20, "green beam appears only in the firing pose (%d bright green pixels firing, %d at rest)" % [fire_green, idle_green])
	var t := {"id": -2, "kind": "unit", "owner": 0, "def": "x_stealth_transport"}
	var tc: Array = batch.cache_unit(t, Color.WHITE, "test")
	var air_frames: Array = _g10_art_spec(t.def).frames
	if (tc[42] as Dictionary).is_empty():
		check(false, "transport pose sheet loads")
		return
	check_eq(air_frames[BatchArt.coalition_pose(tc, 0, false, false, 0.0, 0)], "flight", "airborne transport")
	check_eq(air_frames[BatchArt.coalition_pose(tc, RenderSnap.FLAG_LANDED, false, false, 0.0, 0)], "idle", "landed ramp closed")
	check_eq(air_frames[BatchArt.coalition_pose(tc, RenderSnap.FLAG_LANDED | RenderSnap.FLAG_UNLOAD, false, false, 0.0, 0)],
		"unload", "deployment opens the transport ramp")


func test_g10_ghost_cloak_reacts_to_observers_and_fire() -> void:
	var w := _coalition_world()
	var GhostVis = preload("res://presentation/art/g6_vis.gd")
	var GhostCloak = preload("res://sim/systems/machine_g6.gd")
	var p := Vector2(17.5, 22.5)
	var id := w.spawn_unit("x_ghost_infiltrator", 0, p)
	var ghost: Dictionary = w.entities[id]
	check(w.submit({"type": "cloak", "issuer": 0, "unit_ids": [id]}).ok, "Ghost can activate cloak")
	for i in 28:
		w.step()
	var hidden := not GhostCloak.cloak_visible(w, 1, ghost)
	check(hidden, "stationary Ghost hides from an observer")
	RenderSnap.build(w)
	var sn := RenderSnap.latest(w)
	var cloaked: Dictionary = sn.g6u.get(id, {})
	check_eq(int(cloaked.get("cloak", 0)), 2, "hidden state reaches the renderer")
	check(GhostVis.modulate(cloaked, true).a < 1.0, "hidden Ghost has translucent shimmer")
	var detector := w.spawn_unit("a_cg_tracker", 1, p + Vector2(3, 0))
	for i in 3:
		w.step()
	check(GhostCloak.cloak_visible(w, 1, ghost), "Counter-Ghost tracker reveals beyond ordinary proximity")
	check(GhostVis.modulate(cloaked, false) != Color.WHITE, "detected Ghost has a reveal tint")
	w.entities.erase(detector)
	ghost.last_fired_tick = w.tick
	w.step()
	RenderSnap.build(w)
	var revealed: Dictionary = RenderSnap.latest(w).g6u.get(id, {})
	check_eq(int(revealed.get("cloak", 0)), 1, "firing disrupts cloak")
	check_eq(GhostVis.modulate(revealed, true), Color.WHITE, "disrupted cloak restores full opacity")
	var rid := w.spawn_unit("x_silent_rotor", 0, p + Vector2(2, 3))
	var rotor: Dictionary = w.entities[rid]
	var BatchArt = preload("res://presentation/view/batch_art.gd")
	var cache: Array = BatchArt.new().cache_unit(rotor, Color.WHITE, "test")
	var frames: Array = _g10_art_spec("x_silent_rotor").frames
	check_eq(frames[BatchArt.coalition_pose(cache, 0, false, false, 0.0, rid)], "flight", "rotor starts quiet")
	rotor.last_fired_tick = w.tick
	RenderSnap.build(w)
	sn = RenderSnap.latest(w)
	var flags: int = sn.flags[sn.ids.find(rid)]
	check_eq(frames[BatchArt.coalition_pose(cache, flags, false, false, 0.0, rid)], "gunship",
		"the weapons-open silhouette persists after firing")
