extends "res://tests/test_base.gd"
## G12 close-out (ai12): with tactical_ai the computer's waves form up short of the target, come in from a side the
## target does not face, strike together, and soldiers waiting at a halt stand in cover (sim/ai/strike12.gd).
## Side 1 is the computer, side 0 the player.

const Tac = preload("res://sim/ai/tactical12.gd")
const Strike = preload("res://sim/ai/strike12.gd")
const L = preload("res://sim/ai/ai12_lib.gd")
const U = preload("res://sim/ai/ai_util.gd")
const T := 20


func _match(seed_value := 3) -> SimWorld:
	var c := SimWorld.default_config()
	c.tactical_ai = true
	c.seed = seed_value
	return SimWorld.new_match(c)


## Hands side 1's army module a launched wave of n soldiers at its rally point, aimed at the player's start.
func _launch(w: SimWorld, n: int) -> Array:
	var ai: Dictionary = w.ai_state[1]
	var rally := Vector2(ai.rally)
	var ids: Array = []
	for i in n:
		var id := w.spawn_unit("rifleman", 1, rally + Vector2(float(i % 4) * 1.1, float(i / 4) * 1.1))
		w.entities[id].max_hp = 1.0e5
		w.entities[id].hp = 1.0e5
		ids.append(id)
	var tgt := U.enemy_spawn(w, 1) + Vector2(0.5, 0.5)
	ai.objective = "attack"
	ai.attack_group = ids.duplicate()
	ai.attack_target = tgt
	ai.goal_pos = tgt
	ai.launch_size = ids.size()
	ai.launches = int(ai.launches) + 1
	ai.army_mode = "push"
	ai.attack_via = Vector2(-1, -1)
	ai.prog_best = 1.0e9
	ai.prog_tick = w.tick
	ai.staged = true
	ai.stage_t = -1
	return ids


func test_off_without_tactical_ai() -> void:
	var c := SimWorld.default_config()
	c.depth = true
	var w := SimWorld.new_match(c)
	for i in 2 * T:
		w.step()
	_launch(w, 6)
	for i in 3 * T:
		w.step()
	check(not Tac.drives_wave(w, 1), "only tactical_ai takes waves")
	check_eq(int(Tac.stats(w, 1).get("waves", 0)), 0, "no wave planned")


func test_wave_forms_up_flanks_and_strikes_together() -> void:
	var w := _match()
	for i in 2 * T:
		w.step()   # the layer notes the side's wave count once a second; this wave comes after that
	var ids := _launch(w, 8)
	var tgt := Vector2(w.ai_state[1].attack_target)
	for i in 2 * T:
		w.step()
	check(Tac.drives_wave(w, 1), "the layer takes the wave to form it up")
	var wv: Dictionary = w.sys_state.tac12.wave[1]
	check(absf(Vector2(wv.form).distance_to(tgt) - Strike.FORM_DIST) <= 6.0, "the form-up point is about %d tiles short of the target (%.1f)" % [int(Strike.FORM_DIST), Vector2(wv.form).distance_to(tgt)])
	if check(not (wv.legs as Array).is_empty(), "a flank is planned"):
		var fp := Vector2(wv.legs[(wv.legs as Array).size() - 1])
		var ang := rad_to_deg(absf((fp - tgt).angle_to(Vector2(wv.front))))
		check(ang >= 60.0, "the flank point is %.0f degrees off the way the target faces" % ang)
		check(absf(fp.distance_to(tgt) - Strike.FLANK_DIST) <= 4.0, "and close to the target (%.1f)" % fp.distance_to(tgt))
	var paced := false
	var struck_at := -1
	var coh := 0.0
	for i in 240 * T:
		w.step()
		if w.tick % T != 6:
			continue
		var live := L.own_list(w, 1, ids)
		for e in live:
			paced = paced or e.has("pace_grp")
		if struck_at < 0 and String(wv.phase) in ["strike", ""] and int(Tac.stats(w, 1).get("strikes", 0)) > 0:
			struck_at = w.tick
			var c := L.centroid(live)
			var n := 0
			for e in live:
				if (e.pos as Vector2).distance_to(c) <= 8.0:
					n += 1
			coh = float(n) / float(maxi(1, live.size()))
			break
	var st := Tac.stats(w, 1)
	check(int(st.get("formed", 0)) + int(st.get("form_late", 0)) + int(st.get("form_contact", 0)) >= 1, "the wave formed up: %s" % str(st))
	check(int(st.get("strikes", 0)) >= 1, "and struck: %s" % str(st))
	check(int(st.get("flanks", 0)) >= 1 or int(st.get("form_contact", 0)) >= 1, "going round a flank unless it met the enemy first")
	check(coh >= 0.7, "the wave is together when it strikes (%.2f within 8 tiles of its centre)" % coh)
	check(paced, "the wave is kept to its slowest member's pace on the way in")


func test_front_and_flank_follow_the_guns_it_has_seen() -> void:
	var w := _match()
	var tgt := U.enemy_spawn(w, 1) + Vector2(0.5, 0.5)
	var c := Vector2(w.ai_state[1].rally)
	var approach := (c - tgt).normalized()
	check_eq(Strike._front(w, 1, tgt, approach), approach, "nothing seen: the target faces the way the wave comes from")
	var side := Vector2(-approach.y, approach.x)
	var cell := Vector2i((tgt + side * 8.0).round())
	var tw := w.spawn_building("guard_tower", 0, cell, true)
	w.memory[1][tw] = {"def": "guard_tower", "kind": "building", "owner": 0, "pos": w.entities[tw].pos, "tick": w.tick}
	var front := Strike._front(w, 1, tgt, approach)
	check(front.dot(side) > 0.9, "a gun tower seen on one side turns the front toward it (%s)" % str(front))
	var form := tgt + approach * Strike.FORM_DIST
	var legs := Strike._flank_legs(w, 1, [], tgt, front, form, approach)
	check(legs.is_empty(), "no units: nothing is reachable, no flank")


func test_soldiers_at_the_rally_stand_in_cover() -> void:
	var w := _match()
	var ai: Dictionary = w.ai_state[1]
	var rally := Vector2(ai.rally)
	w.spawn_building("depot", 1, Vector2i(rally.round()) + Vector2i(2, -1), true)
	var ids: Array = []
	for i in 5:
		ids.append(w.spawn_unit("rifleman", 1, rally + Vector2(-1.0 + float(i) * 0.6, 1.5)))
	for i in 26 * T:
		w.step()
	var covered := 0
	var near := 0
	for id in ids:
		var e = w.entities.get(int(id))
		if e == null or (e.pos as Vector2).distance_to(rally) > 6.0:
			continue
		near += 1
		if L.in_cover(w, e):
			covered += 1
	check(near >= 4, "they stay at the rally point (%d of 5)" % near)
	check(covered >= 4, "and stand in cover (%d of %d): %s" % [covered, near, str(Tac.stats(w, 1))])
