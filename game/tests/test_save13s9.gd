extends "res://tests/test_base.gd"
## G13 slice 9: a match saved in every state of the slice goes on exactly as the one that was never saved. The live match is the witness, never another loaded one
## (fault F2 of slice 4): it plays on and writes its hash down each tick; then every save is loaded and played beside those hashes. The first save in each state is
## played to the end of the run, past the end of its job. And saves made by the builds of slices 3 to 8 load and play here as they did there.

const F = preload("res://tests/test_fct13s9.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const OLD := "res://tests/fixtures/s%d_save13"
const EVERY := 60      # ticks between two saves
const ON := 240        # ticks a save is played when an earlier one had the same states

var Mag: GDScript = Network13.Maglev13


func _errors(w: SimWorld) -> Array:
	return Network13.count_check(w) + Stock13.check(w) + Mag.check(w) + Network13.Grid13.check(w)


## Plays `w` for `n` ticks with a save every EVERY; `at` {tick: Callable(world)} is an order or a blow, given to the live match and to every
## loaded one alike. `states` names what goes on: [words]. Every word of `want` must be met in a save.
func _witness(w: SimWorld, n: int, states: Callable, want: Array, at := {}) -> void:
	var hashes := {}
	var saves: Array = []
	var met := {}
	var from := w.tick
	while w.tick < from + n:
		var t := w.tick - from
		if at.has(t):
			at[t].call(w)
		if t % EVERY == 0:
			var now: Array = states.call(w)
			var fresh: Array = now.filter(func(s): return not met.has(s))
			for s in fresh:
				met[s] = true
			saves.append([SaveSystem.encode_dict(w.to_dict()), w.tick, not fresh.is_empty(), now, w.state_hash()])   # its own hash: an order of this very tick is in the save
		w.step()
		if w.tick % 20 == 0:
			hashes[w.tick] = w.state_hash()
	check_eq(_errors(w), [], "the live match's books balance")
	for s in want:
		check(met.has(s), "saved while: %s (met: %s)" % [s, str(met.keys())])
	var end := w.tick
	for row in saves:
		var dec: Dictionary = SaveSystem.decode_bytes(row[0])
		if not check(dec.ok, "the save of tick %d reads: %s" % [row[1], dec.reason]):
			continue
		var again := SimWorld.from_dict(dec.dict)
		var what := "tick %d %s" % [row[1], str(row[3])]
		if not check_eq(again.state_hash(), row[4], "%s: loads equal" % what):
			continue
		var last: int = end if row[2] else mini(end, int(row[1]) + ON)
		while again.tick < last:
			if at.has(again.tick - from) and again.tick != int(row[1]):   # one of the save's own tick is in the save
				at[again.tick - from].call(again)
			again.step()
			if hashes.has(again.tick) and again.tick != int(row[1]) and again.state_hash() != hashes[again.tick]:
				check(false, "%s: plays on differently from tick %d" % [what, again.tick])
				break
		check_eq(_errors(again), [], "%s: its books balance" % what)


func _train_states(w: SimWorld) -> Array:
	var out: Array = []
	for t in w.sys_state.rail13.trains.values():
		if String(t.get("kind", "")) == "maglev":
			var s := "train %s %s" % [t.state, t.mag.get("phase", "")]
			if not out.has(s):
				out.append(s)
	return out


func _half(w: SimWorld, lid: int) -> bool:
	var k: Dictionary = w.sys_state.rail13.tracks.get(lid, {})
	return not k.is_empty() and int(k.done) > 0 and int(k.done) < int(k.length)


# ---------------------------------------------------------------- the slice at work
## Everything the hall and the rails do at once: a train at every stage of its trip, a track half laid, a table turning, modules and a terminal under construction,
## a Juggernaut half way down, an evacuation under way.
func test_trains_tracks_tables_modules_and_big_ships() -> void:
	var w := F.scene()
	var lid := F.link(w, "e", "h")
	var A: Dictionary = Mag.terminal(w, int(F.b(w, "a").id))
	var home := int(F.b(w, "d").id)
	var skip := ["maglev13_build", "maglev13_order", "maglev13_on", "maglev13_layout", "grid13_set", "grid13_line", "network13_send_vehicle"]
	var all: Variant = F.orders(w)
	if not check(all is Array and all.size() == F.ORDERS, "every order of the slice is there"):
		return
	for cmd in all:
		if not skip.has(String(cmd.type)):
			w.submit(cmd)
	var j := F.b(w, "j")
	var states := func(m: SimWorld) -> Array:
		var out := _train_states(m)
		if _half(m, lid):
			out.append("track half laid")
		var T: Dictionary = Mag.terminal(m, int(A.bunker))
		if T.tables.values().any(func(x): return String(x.st) != "idle"):
			out.append("table turning")
		if not (T.heavy as Dictionary).is_empty() and not (T.heavy.lift as Dictionary).is_empty():
			out.append("heavy lift %s" % str(T.heavy.lift.get("st", "")))
		if not (Mag.terminal(m, home).get("jobs", []) as Array).is_empty() or not Mag.MagModules13._job(Mag.terminal(m, home)).is_empty():
			out.append("module under construction")
		if (m.sys_state.get("evac13", {}) as Dictionary).values().any(func(v): return v is Dictionary and not v.is_empty()):
			out.append("evacuation")
		return out
	_witness(w, 2700, states, ["track half laid", "table turning", "module under construction", "evacuation"],
		{120: func(m): m.submit(F.order("maglev13_build", j, {"floor_id": int(j.understrike_floors[-1].id)}))})


## Bunker 4's line cut as charge and trough: no power, crews at work, the line cold for a minute, power again; a substation wrecked and mended; the reserve changed.
func test_the_grid_short_cut_and_cooling() -> void:
	var w := F.scene()
	var lid := F.link(w, "a", "c")
	var c := int(F.b(w, "c").id)
	var g := int(F.b(w, "g").id)
	var states := func(m: SimWorld) -> Array:
		var out: Array = []
		var track: Dictionary = m.sys_state.rail13.tracks[lid]
		var line: Dictionary = m.sys_state.grid13.lines.get(lid, {})
		if not Mag.MagAttacks13.cuts(track).is_empty():
			out.append("line cut")
		if not bool(line.get("live", true)):
			out.append("line cooling" if int(line.cool_until) > m.tick and Mag.MagAttacks13.cuts(track).is_empty() else "line dead")
		if _half(m, lid) or not (track.get("cut", []) as Array).is_empty():
			out.append("trough cut")
		if m.sys_state.grid13.bunkers.get(c, {}).get("short", {}).values().any(func(n): return int(n) > 0):
			out.append("shortage")
		if int(Mag.terminal(m, g).sub.hp) < C9.SUB_HP:
			out.append("substation hurt")
		return out
	_witness(w, 3700, states, ["line cut", "line cooling", "trough cut", "shortage", "substation hurt"], {
		20: func(m): Mag.MagAttacks13.hit_sub(m, Mag.terminal(m, g), C9.SUB_HP),
		100: func(m): Mag.MagAttacks13.cut_line(m, lid, 5, C9.LINE_HP, 1),
		140: func(m): m.submit(F.order("grid13_set", F.b(m, "d"), {"share": true, "reserve": 90})),
		160: func(m): Network13.Rail13.cut_track(m, lid, [6], "test", 1)})
	check(bool(w.sys_state.grid13.lines[lid].live), "the line is live again at the end")


## The practice match's own script: the Machine's scouts on their way, at the line, gone.
func test_the_scripted_raid() -> void:
	var w := F.practice()
	w.sys_state.network13.practice.s9.sub = "done"
	w.run_ticks(7140)
	_witness(w, 1100, func(m): return ["raid " + String(m.sys_state.network13.practice.s9.raid)], ["raid armed", "raid sent", "raid done"])
	check(w.sys_state.network13.practice.s9.has("down"), "the scouts themselves cut the line")


# ---------------------------------------------------------------- old saves
## The saves were made by clean exports of the merge commits of slices 3, 4, 5, 6 and 8 (make_s38_save13.gd.txt): their practice match at tick 1000. The numbers beside them are
## the state of that same save, loaded and played 300 ticks on by the build of that slice.
func test_saves_of_slices_3_to_8_load_and_play() -> void:
	for n in [3, 4, 5, 6, 8]:
		var path: String = OLD % n
		var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
		var w: SimWorld = SaveSystem.load(path + ".sav")
		if not check(meta is Dictionary and w != null, "the slice %d save loads" % n):
			continue
		check_eq(w.tick, int(meta.tick), "slice %d: its tick" % n)
		check_eq(w.state_hash(), String(meta.hash), "slice %d: the state that was saved" % n)
		w.run_ticks(300)
		print("  slice %d: 300 ticks on the state is %s as in that slice's build" % [n, "the same" if w.state_hash() == String(meta.hash_300) else "NOT the same"])
		for key in ["maglev13", "grid13", "far13"]:
			check(not w.sys_state.has(key), "slice %d: no %s appears" % [n, key])
		check_eq(Network13.count_check(w) + Stock13.check(w) if w.sys_state.has("network13") else [], [], "slice %d: the books balance" % n)
		check_eq(w.preview_command({"type": "maglev13_layout", "issuer": 0, "name": "x", "cars": ["mag_supply"]}), Mag.NOT_ON, "slice %d: no maglev" % n)
		var bytes: PackedByteArray = SaveSystem.encode_dict(w.to_dict())
		var again := SimWorld.from_dict(SaveSystem.decode_bytes(bytes).dict)
		w.run_ticks(300)
		again.run_ticks(300)
		check_eq(again.state_hash(), w.state_hash(), "slice %d: saved again here it plays on the same" % n)
