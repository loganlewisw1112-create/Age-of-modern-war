extends SceneTree
## REGRESS7-4 debug: test_ai::test_g3_ffa_three_factions, why side 0 (human_a) never attacks (not a test).
const MatchCfg = preload("res://sim/ai/tools/match_cfg.gd")

func _init() -> void:
	var nw := OS.get_cmdline_user_args().has("--nowounds")
	if nw:
		pass
	var c := MatchCfg.from_args(["--factions=human_a,human_b,machine"], 1)
	c.ai_difficulty = "normal"
	var w := SimWorld.new_match(c)
	var ev := {}
	var cmds := {}
	var deaths := {}
	var seen := {}
	while w.tick < 9000 and not w.match_state.ended:
		w.step()
		for e in w.events:
			var ty := String(e.type)
			if ty == "Wound" and int(e.owner) == 0:
				var k := "W:%s:%s" % [String(e.zone).get_slice("_", 0), String(e.result)]
				ev[k] = int(ev.get(k, 0)) + 1
			elif ty == "Damage":
				var tg = w.entities.get(int(e.get("target", -1)))
				var sh = w.entities.get(int(e.get("shooter", -1)))
				if tg != null and int(tg.owner) == 0 and sh != null:
					var k3 := "hitby%d:%s" % [int(sh.owner), String(sh.def)]
					deaths[k3] = int(deaths.get(k3, 0)) + 1
			elif ty == "Unconscious" and int(e.owner) == 0:
				ev["unc"] = int(ev.get("unc", 0)) + 1
			elif ty == "EntityDestroyed" and int(e.get("owner", -1)) == 0 and String(e.get("kind", "unit")) == "unit":
				var k2 := "%s/by%s" % [String(e.get("cause", "?")), str(e.get("by", e.get("killer", "?")))]
				deaths[k2] = int(deaths.get(k2, 0)) + 1
		for cmd in w.pending:
			if seen.has(int(cmd.id)) or int(cmd.issuer) != 0:
				continue
			seen[int(cmd.id)] = true
			cmds[String(cmd.type)] = int(cmds.get(String(cmd.type), 0)) + 1
			if (String(cmd.type) == "attack_move" or String(cmd.type) == "set_mission") and cmd.has("target") and typeof(cmd.target) == TYPE_VECTOR2:
				var sp: Array = w.map.spawns
				var tp: Vector2 = cmd.target
				var mine := tp.distance_to(Vector2(sp[0]) + Vector2(0.5, 0.5))
				var off := false
				for s2 in [1, 2]:
					if tp.distance_to(Vector2(sp[s2]) + Vector2(0.5, 0.5)) < mine:
						off = true
				print("  CMD t=%d %s target=%s offensive=%s n=%d" % [w.tick, String(cmd.type), str(tp), str(off), (cmd.get("unit_ids", []) as Array).size()])
		if w.tick % 600 == 0:
			var n := {0: 0, 1: 0, 2: 0}
			var dn := 0
			for id in w.entities:
				var x: Dictionary = w.entities[id]
				if x.kind == "unit" and n.has(int(x.owner)):
					n[int(x.owner)] += 1
					if int(x.owner) == 0 and (bool(x.get("wunc", false)) or bool(x.get("wounded", false))):
						dn += 1
			var g3: Dictionary = w.ai_state[0].get("g3", {})
			print("t=%d units=%s side0_down=%d g3.target=%s probe=%s phase=%s | ev=%s | deaths=%s | cmds=%s" % [w.tick, str(n), dn, str(g3.get("target_side")), str(g3.get("probe", "")), str(w.ai_state[0].get("phase", w.ai_state[0].get("mode", ""))), str(ev), str(deaths), str(cmds)])
	quit()
