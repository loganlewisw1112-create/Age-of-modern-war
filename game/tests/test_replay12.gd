extends "res://tests/test_base.gd"
## G12 slice 9: replay recording (sim/replay12.gd).

const R = preload("res://sim/replay12.gd")
const TMP := "user://test_replay12.rep"
const T := 20


func _play_a_match(ticks: int) -> Array:
	var c := SimWorld.default_config()
	var w := SimWorld.new_match(c)
	var rec := R.start(w, 100)
	var mine := []
	for e in w.units_of(0):
		mine.append(int(e.id))
	var mid := Vector2(w.map.w, w.map.h) * 0.5
	for i in ticks:
		if i == 5:
			w.submit({"type": "move", "issuer": 0, "unit_ids": mine, "target": mid})
		if i == 150:
			w.submit({"type": "stop", "issuer": 0, "unit_ids": mine})
		if i == 160:
			w.submit({"type": "move", "issuer": 0, "unit_ids": mine, "target": mid + Vector2(-6.0, 4.0)})
		w.step()
	R.finish(w)
	return [w, rec]


func test_recording_does_not_change_the_match() -> void:
	var a := SimWorld.new_match(SimWorld.default_config())
	var b := SimWorld.new_match(SimWorld.default_config())
	R.start(b, 50)
	for i in 120:
		a.step()
		b.step()
	check_eq(b.state_hash(), a.state_hash(), "a recorded match hashes the same as an unrecorded one")
	check(R.recording(b) and not R.recording(a), "only one is recording")


func test_rerun_matches_the_recording() -> void:
	var r := _play_a_match(400)
	var w: SimWorld = r[0]
	var rec: Dictionary = r[1]
	check_eq((rec.cmds as Array).size(), 3, "only the player's three orders are recorded, not the AI's")
	check_eq((rec.marks as Array).size(), 4, "a hash checkpoint every 100 ticks")
	check_eq(int(rec.trailer.tick), 400, "the trailer has the last tick")
	var out := R.play(rec)
	check(bool(out.ok), "the rerun matches: %s" % String(out.why))
	check_eq(int(out.tick), 400, "it runs to the same tick")
	check_eq(int(out.checked), 5, "four checkpoints and the final hash were compared")
	check_eq((out.world as SimWorld).state_hash(), w.state_hash(), "and ends in the same state")
	var part := R.play(rec, 150)
	check_eq(int(part.tick), 150, "seek: a rerun can stop at any tick")
	check(bool(part.ok), "and still matches up to there")


func test_a_changed_replay_is_caught() -> void:
	var r := _play_a_match(300)
	var rec: Dictionary = (r[1] as Dictionary).duplicate(true)
	rec.cmds[0].cmd.target = Vector2(10.0, 10.0)
	var out := R.play(rec)
	check(not bool(out.ok) and int(out.bad_tick) > 0, "an edited order makes the rerun stop matching")
	var other: Dictionary = (r[1] as Dictionary).duplicate(true)
	other.header.content_hash = "x"
	check(R.check(other).contains("different game data"), "a replay from other game data is refused")
	check_eq(R.check({"a": 1}), "Not a replay.", "junk is refused")


func test_file_round_trip_and_summary() -> void:
	var r := _play_a_match(200)
	var rec: Dictionary = r[1]
	check_eq(R.save(rec, TMP), "", "saved")
	var back := R.load_file(TMP)
	check(not back.is_empty(), "loaded")
	check(bool(R.play(back).ok), "the loaded replay reruns and matches")
	check(R.load_file("user://no_such.rep").is_empty(), "a missing file gives nothing")
	check(R.summary(rec).contains("0:10") and R.summary(rec).contains("3 orders"), "the summary line: %s" % R.summary(rec))
