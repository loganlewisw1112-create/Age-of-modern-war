extends SceneTree
## ai12 measured runs: computer against computer, each G12 option on and off, several seeds.
##   godot --headless --path . -s res://.plan/s12/tmp/ai12/runs.gd -- --seeds=1,2,3 --ticks=18000 \
##       --map=river_crossing_s --cfgs=base,tac,depth,ops,all [--det] [--fa=human_a --fb=human_b]
## Prints one RUN line per match and, with --det, runs each match twice and compares the final state hash.
## This is a measuring tool: it reads both sides, so it is not AI code.

const Tac = preload("res://sim/ai/tactical12.gd")

var seeds: Array = [1, 2, 3]
var ticks := 18000
var map := "river_crossing_s"
var cfgs: Array = ["base", "tac", "depth", "ops", "all"]
var det := false
var fa := "human_a"
var fb := "human_b"
var noai := false
var trace := false
const G12_TYPES := ["train12", "kit12", "upgrade12", "team12", "breach12", "harden12", "ops12_start", "set_formation"]
## Refusal reasons the G12 layer's own orders could get (the rejection event does not carry the order type).
const MINE := ["No soldier here", "Already hardened", "Not a finished building", "No trained breacher", "A team is",
	"One of them is already", "Already bought", "Needs a barracks", "A mission", "Too many missions",
	"Pick an enemy building", "Sabotage needs", "Pick a point", "That point is off", "No selected unit can reach",
	"No valid units selected", "Unknown", "Group pace", "Units can only guard"]
const EVS := ["TrainingStarted", "CourseLearned", "TrainingCancelled", "KitIssued", "UpgradeBought", "TeamFormed",
	"TargetMarked", "Breach", "BuildingHardened", "ThreatState", "OpsStarted", "Sabotaged", "RaidCharge", "ReconReport"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = []
			for s in a.substr(8).split(","):
				seeds.append(int(s))
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a.begins_with("--map="):
			map = a.substr(6)
		elif a.begins_with("--cfgs="):
			cfgs = Array(a.substr(7).split(","))
		elif a == "--noai12":
			noai = true
		elif a == "--trace":
			trace = true
		elif a == "--det":
			det = true
		elif a.begins_with("--fa="):
			fa = a.substr(5)
		elif a.begins_with("--fb="):
			fb = a.substr(5)
	for c in cfgs:
		for s in seeds:
			var r := _run(String(c), int(s))
			print(r.line)
			if det:
				var r2 := _run(String(c), int(s))
				print("DET %s seed=%d %s" % [c, s, "same" if r2.hash == r.hash else "DIFFERENT %s %s" % [r.hash.substr(0, 12), r2.hash.substr(0, 12)]])
	quit(0)


func _config(c: String, s: int) -> Dictionary:
	var cf := SimWorld.default_config()
	cf.seed = s
	cf.map = map
	cf.sides[0].ai = true
	cf.sides[0].faction = fa
	cf.sides[1].faction = fb
	if c == "tac" or c == "all":
		cf.tactical_ai = true
	if c == "depth" or c == "all":
		cf.depth = true
	if c == "ops" or c == "all":
		cf.ops = true
	return cf


func _run(c: String, s: int) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var w := SimWorld.new_match(_config(c, s))
	if noai:
		w.sys_state.erase("tac12")
	var rej := {0: 0, 1: 0}
	var rej12 := {0: 0, 1: 0}
	var why12 := {}
	var applied := {0: 0, 1: 0}
	var last_cmd := {0: 0, 1: 0}
	var ev := {}
	var waves := {0: [], 1: []}
	var seen_l := {0: 0, 1: 0}
	var coh := {0: [], 1: []}
	var surv := {0: [], 1: []}
	var cov := {0: [0, 0], 1: [0, 0]}
	var types := {}
	var prev_obj := {0: "", 1: ""}
	var last_log := {0: "", 1: ""}
	var recall := {0: {}, 1: {}}
	var last_ag := {0: [], 1: []}
	var tr_prev := {0: "", 1: ""}
	var home_acc := {0: [0, 0.0, 0.0, 0.0, 0.0], 1: [0, 0.0, 0.0, 0.0, 0.0]}
	while w.tick < ticks and not w.match_state.ended:
		w.step()
		# ai12c: why each wave left "attack", and which strike12 phase it was in at that moment
		for fid0 in [0, 1]:
			if not w.ai_state.has(fid0):
				continue
			var ai0: Dictionary = w.ai_state[fid0]
			var lg: Array = ai0.get("log", [])
			var lastl := String(lg[lg.size() - 1]) if not lg.is_empty() else ""
			if lastl != String(last_log[fid0]):
				var i0 := lg.size() - 1
				while i0 >= 0 and String(lg[i0]) != String(last_log[fid0]):
					var ln := String(lg[i0])
					if ln.contains("stalled; direct control") or ln.contains("wave stalled; direct"):
						recall[fid0]["officer_stall"] = int(recall[fid0].get("officer_stall", 0)) + 1
					if ln.contains("Only Drone"):
						# "refused g6:tac:<id>: ..." -> which order, which unit def
						var m0 := ln.substr(ln.find("refused ") + 8)
						var key1 := m0.substr(0, m0.find(": "))
						var parts0 := key1.split(":")
						var ue = w.entities.get(int(parts0[parts0.size() - 1]))
						var kd := "drone_refused_%s_%s" % [parts0[1] if parts0.size() > 1 else "?", String(ue.def) if ue != null else "gone"]
						recall[fid0][kd] = int(recall[fid0].get(kd, 0)) + 1
					i0 -= 1
				last_log[fid0] = lastl
			var ob := String(ai0.get("objective", ""))
			if String(prev_obj[fid0]) == "attack" and ob != "attack":
				var why := "other"
				for j in range(lg.size() - 1, -1, -1):
					var ln2 := String(lg[j])
					if ln2.contains("objective -> "):
						for k0 in [["wave stalled", "stalled"], ["attack group down", "weak"], ["base under threat", "threat"], ["officer withdrew", "officer"], ["enemies at the base", "enemies_home"]]:
							if ln2.contains(String(k0[0])):
								why = String(k0[1])
						break
				var ph := "none"
				if w.sys_state.has("tac12") and (w.sys_state.tac12 as Dictionary).has("wave"):
					var wv0 = (w.sys_state.tac12.wave as Dictionary).get(fid0)
					if wv0 != null and String(wv0.phase) != "":
						ph = String(wv0.phase)
				var key0 := "%s:%s" % [ph, why]
				recall[fid0][key0] = int(recall[fid0].get(key0, 0)) + 1
				# member breakdown of the wave as it was last seen
				var cls := {}
				for id0 in last_ag[fid0]:
					var u0 = w.entities.get(int(id0))
					var c0 := "dead"
					if u0 != null:
						if bool(u0.get("wounded", false)):
							c0 = "wounded"
						elif bool(u0.get("broken", false)):
							c0 = "broken"
						elif u0.has("ai_cmd"):
							c0 = "ai_cmd"
						elif int(u0.get("garrisoned_in", -1)) >= 0:
							c0 = "garrison"
						else:
							c0 = "ok"
					cls[c0] = int(cls.get(c0, 0)) + 1
				var lastobj := ""
				for j2 in range(lg.size() - 1, -1, -1):
					if String(lg[j2]).contains("objective -> "):
						lastobj = String(lg[j2]).substr(0, 70)
						break
				print("RECALL s%d t=%d %s %s %s" % [fid0, w.tick / SimWorld.TICK_RATE, key0, str(cls), lastobj])
			if ob == "attack" and not (ai0.get("attack_group", []) as Array).is_empty():
				last_ag[fid0] = (ai0.attack_group as Array).duplicate()
			prev_obj[fid0] = ob
		for e in w.events:
			var ty := String(e.type)
			if ty == "CommandApplied":
				var f := int(e.get("issuer", -1))
				if applied.has(f):
					applied[f] += 1
					last_cmd[f] = w.tick
				types[String(e.get("cmd_type", ""))] = true
			elif ty == "CommandRejected":
				var f2 := int(e.get("issuer", -1))
				if rej.has(f2):
					rej[f2] += 1
					var why := String(e.get("reason", ""))
					var k := "s%d:%s" % [f2, why.substr(0, 44)]
					why12[k] = int(why12.get(k, 0)) + 1
					for m in MINE:
						if why.begins_with(String(m)):
							rej12[f2] += 1
							break
			elif EVS.has(ty):
				var o := int(e.get("owner", -1))
				var key := "%s%d" % [ty, o]
				ev[key] = int(ev.get(key, 0)) + 1
				if ty == "OpsStarted":
					var k2 := "ops_%s%d" % [String(e.get("kind", "")), o]
					ev[k2] = int(ev.get(k2, 0)) + 1
		if w.tick % SimWorld.TICK_RATE != 0:
			continue
		for fid in [0, 1]:
			if not w.ai_state.has(fid):
				continue
			var ai: Dictionary = w.ai_state[fid]
			# ai12c: per-wave phase trace (only on a change)
			if trace and w.sys_state.has("tac12") and (w.sys_state.tac12 as Dictionary).has("wave"):
				var wv1 = (w.sys_state.tac12.wave as Dictionary).get(fid)
				if wv1 != null:
					var k1 := String(wv1.phase) + ("F" if wv1.has("fight") else "") + ("#" + str(int(wv1.get("leg", 0))) if String(wv1.phase) == "flank" else "")
					if k1 != String(tr_prev[fid]):
						var alive := 0
						var cc := Vector2.ZERO
						for id1 in wv1.get("ids", []):
							var u1 = w.entities.get(int(id1))
							if u1 != null:
								alive += 1
								cc += u1.pos as Vector2
						cc /= maxf(1.0, float(alive))
						print("WAVE s%d t=%d %s -> %s alive=%d/%d ag=%d ls=%d d=%.0f obj=%s" % [fid, w.tick / SimWorld.TICK_RATE, tr_prev[fid], k1, alive,
							(wv1.get("ids", []) as Array).size(), (ai.get("attack_group", []) as Array).size(), int(ai.get("launch_size", 0)),
							cc.distance_to(Vector2(wv1.get("tgt", Vector2.ZERO))), String(ai.get("objective", ""))])
						tr_prev[fid] = k1
			if int(ai.get("launches", 0)) > int(seen_l[fid]):
				seen_l[fid] = int(ai.launches)
				(waves[fid] as Array).append({"ids": (ai.attack_group as Array).duplicate(), "tgt": Vector2(ai.attack_target), "t": w.tick, "done": false})
			var foes: Array = []
			for id in w.entities:
				var x: Dictionary = w.entities[id]
				if int(x.get("owner", -1)) == 1 - fid and (String(x.kind) == "building" or (String(x.kind) == "unit" and String(Content.unit(String(x.def)).get("weapon", "")) != "")):
					foes.append(x.pos as Vector2)
			for wv in waves[fid]:
				if bool(wv.done):
					continue
				var live: Array = []
				for id in wv.ids:
					var u = w.entities.get(int(id))
					if u != null:
						live.append(u)
				if wv.has("c_t"):
					if w.tick - int(wv.c_t) >= 60 * SimWorld.TICK_RATE:
						(surv[fid] as Array).append(float(live.size()) / float(maxi(1, int(wv.c_n))))
						wv.done = true
					continue
				if w.tick - int(wv.t) > 400 * SimWorld.TICK_RATE or live.size() < 2:
					wv.done = true
					continue
				var lead = null
				for u in live:
					for q in foes:
						if (u.pos as Vector2).distance_to(q) <= 9.0:
							lead = u
							break
					if lead != null:
						break
				if lead == null:
					continue
				var n := 0
				for u in live:
					if (u.pos as Vector2).distance_to(lead.pos) <= 14.0:
						n += 1
				(coh[fid] as Array).append(float(n) / float(live.size()))
				wv.c_t = w.tick
				wv.c_n = live.size()
			# ai12c: army size against the launch threshold while the army is home, units the layer holds, money
			if String(ai.get("objective", "")) != "attack":
				var hm: Array = home_acc[fid]
				hm[0] += 1
				hm[1] += int(ai.get("army_pop_eff", 0))
				hm[2] += int(ai.get("thr_eff", 0))
				var nh := 0
				if w.sys_state.has("tac12"):
					for hid in (w.sys_state.tac12.get("hold", {}) as Dictionary):
						var hv = w.sys_state.tac12.hold[hid]
						if hv is Array and int(hv[0]) == fid:
							nh += 1
				hm[3] += nh
				hm[4] += int(w.factions[fid].credits)
			var rally := Vector2(ai.get("rally", Vector2.ZERO))
			for u in w.units_of(fid):
				if not u.has("morale") or String((u.get("order", {}) as Dictionary).get("type", "idle")) != "idle" or bool(u.get("moving", false)):
					continue
				if (u.pos as Vector2).distance_to(rally) > 8.0:
					continue
				cov[fid][1] += 1
				var tc: int = w.terrain_at(w.cell_of(u.pos))
				if bool(u.get("in_cover", false)) or tc == 3 or tc == 13:
					cov[fid][0] += 1
	var ms := (Time.get_ticks_msec() - t0) / 1000.0
	var out := "RUN %-5s seed=%d map=%s end=%s t=%d (%.0fs real)" % [c, s, map,
		("side%d" % int(w.match_state.winner)) if w.match_state.ended else "none", w.tick / SimWorld.TICK_RATE, ms]
	for fid in [0, 1]:
		var st: Dictionary = w.factions[fid].stats
		var c_avg := 0.0
		for x in coh[fid]:
			c_avg += float(x)
		c_avg = c_avg / float(maxi(1, (coh[fid] as Array).size()))
		var s_avg := 0.0
		for x in surv[fid]:
			s_avg += float(x)
		s_avg = s_avg / float(maxi(1, (surv[fid] as Array).size()))
		out += " | s%d %s kill=%d lost=%d waves=%d coh=%.2f(n%d) surv60=%.2f cover=%d%% rej=%d rej12=%d cmds=%d quiet=%ds" % [fid, String(w.factions[fid].faction_def),
			int(st.killed), int(st.lost), int(seen_l[fid]), c_avg, (coh[fid] as Array).size(), s_avg,
			int(100.0 * float(cov[fid][0]) / float(maxi(1, int(cov[fid][1])))), int(rej[fid]), int(rej12[fid]), int(applied[fid]),
			(w.tick - int(last_cmd[fid])) / SimWorld.TICK_RATE]
		var ts := Tac.stats(w, fid)
		if not ts.is_empty():
			var keys: Array = ts.keys()
			keys.sort()
			var parts: Array = []
			for k in keys:
				if int(ts[k]) != 0:
					parts.append("%s=%d" % [k, int(ts[k])])
			out += " tac{" + ",".join(parts) + "}"
		var rparts: Array = []
		var rkeys: Array = (recall[fid] as Dictionary).keys()
		rkeys.sort()
		for k in rkeys:
			rparts.append("%s=%d" % [k, int(recall[fid][k])])
		out += " recall{" + ",".join(rparts) + "}"
		var hm2: Array = home_acc[fid]
		var nn := float(maxi(1, int(hm2[0])))
		out += " home{s=%d,pop=%.1f,thr=%.1f,held=%.1f,cred=%.0f}" % [int(hm2[0]), hm2[1] / nn, hm2[2] / nn, hm2[3] / nn, hm2[4] / nn]
		var eparts: Array = []
		var ekeys: Array = ev.keys()
		ekeys.sort()
		for k in ekeys:
			if String(k).ends_with(str(fid)):
				eparts.append("%s=%d" % [String(k).left(-1), int(ev[k])])
		if not eparts.is_empty():
			out += " ev{" + ",".join(eparts) + "}"
	var top: Array = []
	for k in why12:
		top.append([int(why12[k]), String(k)])
	top.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	var tops: Array = []
	for i in mini(4, top.size()):
		tops.append("%s x%d" % [top[i][1], top[i][0]])
	out += " | rejects: " + "; ".join(tops)
	var h := w.state_hash()
	out += " | hash=" + h.substr(0, 12)
	return {"line": out, "hash": h}
