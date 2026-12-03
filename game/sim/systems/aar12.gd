extends RefCounted
## G12 slice 8: after-action report for every mode (docs/g12/MAPS_AND_MODES.md).
## Read-only: builds the report from what the match already keeps. It writes nothing, so it cannot change a match.
## report(w, fid) -> {clock, sections: [{title, lines: [String]}]}. A section is left out when it has nothing to say
## (no named soldiers in this match, no missions run, and so on), so a plain skirmish gets a short report.

const Soldiers12 = preload("res://sim/systems/soldiers12.gd")
const Ops12 = preload("res://sim/systems/ops12.gd")
const Env12 = preload("res://sim/systems/env12.gd")
const Depth12 = preload("res://sim/systems/depth12.gd")

const ROLL_MAX := 8
const FALLEN_MAX := 10
const MISSION_MAX := 10


static func clock(tick: int) -> String:
	var s := int(tick / SimWorld.TICK_RATE)
	return "%d:%02d" % [int(s / 60), s % 60]


static func report(w: SimWorld, fid: int) -> Dictionary:
	var out := {"clock": clock(w.tick), "sections": []}
	if not w.factions.has(fid):
		return out
	var st: Dictionary = w.factions[fid].get("stats", {})
	var units := 0
	var soldiers := 0
	var blds := 0
	for id in w.entities:
		var e: Dictionary = w.entities[id]
		if int(e.owner) != fid:
			continue
		if String(e.kind) == "unit":
			units += 1
			if Soldiers12.is_soldier(e):
				soldiers += 1
		elif String(e.kind) == "building":
			blds += 1
	var lost := int(st.get("lost", 0))
	var killed := int(st.get("killed", 0))
	var forces := [
		"Trained %d, built %d structures." % [int(st.get("trained", 0)), int(st.get("built", 0))],
		"Destroyed %d of the enemy's units and structures, lost %d." % [killed, lost],
		"Still standing: %d units (%d foot soldiers), %d structures." % [units, soldiers, blds],
	]
	out.sections.append({"title": "FORCES", "lines": forces})
	var scn: Array = SimWorld.Scenario12.report_lines(w, fid)
	if not scn.is_empty():
		out.sections.append({"title": "SCENARIO", "lines": scn})
	var land: Array = SimWorld.Land12.report_lines(w, fid)
	if not land.is_empty():
		out.sections.append({"title": "LAND", "lines": land})
	var form: Array = SimWorld.Doctrine12.report_lines(w, fid)
	if not form.is_empty():
		out.sections.append({"title": "FORMATION", "lines": form})
	# the soldier roll: living soldiers with kills, best first
	var roll: Array = Soldiers12.roll(w, fid, ROLL_MAX)
	if not roll.is_empty():
		var lines := []
		for r in roll:
			lines.append("%s: %d kill%s" % [String(r.name), int(r.kills), "" if int(r.kills) == 1 else "s"])
		out.sections.append({"title": "SOLDIER ROLL", "lines": lines})
	var fallen: Array = Soldiers12.fallen(w, fid)
	if not fallen.is_empty():
		var lines := []
		for f in fallen.slice(maxi(0, fallen.size() - FALLEN_MAX)):
			lines.append("%s: %d kill%s, fell at %s" % [String(f.name), int(f.kills), "" if int(f.kills) == 1 else "s", clock(int(f.tick))])
		out.sections.append({"title": "THE FALLEN", "lines": lines})
	var rec: Array = Ops12.record(w, fid)
	var running: Array = Ops12.missions(w, fid)
	if not rec.is_empty() or not running.is_empty():
		var lines := []
		var done := 0
		for m in rec:
			if String(m.phase) == "done":
				done += 1
		lines.append("%d missions sent, %d done, %d still out." % [rec.size() + running.size(), done, running.size()])
		for m in rec.slice(maxi(0, rec.size() - MISSION_MAX)):
			lines.append("%s %d, %s: %s %d of %d came back." % [String(Ops12.KIND_NAME[String(m.kind)]), int(m.id), String(Ops12.PHASE_NAME[String(m.phase)]),
				String(m.result), int(m.get("back", 0)), int(m.get("size", 0))])
		out.sections.append({"title": "SPECIAL OPERATIONS", "lines": lines})
	if Depth12.on(w):
		var trained := 0
		for id in w.entities:
			var e: Dictionary = w.entities[id]
			if int(e.owner) == fid and Soldiers12.is_soldier(e) and not Depth12.courses_of(w, int(e.id)).is_empty():
				trained += 1
		out.sections.append({"title": "TRAINING", "lines": ["%d of %d soldiers finished at least one course." % [trained, soldiers],
			"Base threat state at the end: %s." % Depth12.threat_name(w, fid)]})
	var env := Env12.line(w)
	if env != "":
		out.sections.append({"title": "CONDITIONS", "lines": [env]})
	return out


## The whole report as plain text (for a log or a file).
static func text(w: SimWorld, fid: int) -> String:
	var r := report(w, fid)
	var out := "After-action report, match time %s\n" % String(r.clock)
	for s in r.sections:
		out += "\n%s\n" % String(s.title)
		for l in s.lines:
			out += "  %s\n" % String(l)
	return out
