extends RefCounted
## G12 slice 8: after-action report for every mode (docs/g12/MAPS_AND_MODES.md).
## Read-only: builds the report from what the match already keeps. It writes nothing, so it cannot change a match.
## report(w, fid) -> {clock, sections: [{title, lines: [String]}]}. A section is left out when it has nothing to say
## (no named soldiers in this match, no missions run, and so on), so a plain skirmish gets a short report.

const Soldiers12 = preload("res://sim/systems/soldiers12.gd")
const Ops12 = preload("res://sim/systems/ops12.gd")
const Env12 = preload("res://sim/systems/env12.gd")
const Depth12 = preload("res://sim/systems/depth12.gd")
const Veterancy = preload("res://sim/systems/veterancy.gd")
const EcoMatch12 = preload("res://sim/systems/eco_match12.gd")   # G12 close-out: ECOLOGY section
const ForgeMatch12 = preload("res://sim/systems/forge_match12.gd")   # G12 close-out: LANGUAGES section, mission names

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
	var eco: Array = EcoMatch12.report_lines(w)   # G12 close-out: populations at start and end, regions stripped bare, species gone
	if not eco.is_empty():
		out.sections.append({"title": "ECOLOGY", "lines": eco})
	var langs: Array = ForgeMatch12.report_lines(w, fid)   # G12 close-out: enemy languages intercepted and learned
	if not langs.is_empty():
		out.sections.append({"title": "LANGUAGES", "lines": langs})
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
	var crews: Array = Soldiers12.crews(w, fid, ROLL_MAX)   # close-out: named vehicle crews
	if not crews.is_empty():
		var lines := []
		for c in crews:
			lines.append("%s and crew (%s): %d kill%s" % [String(c.name), String(c.vehicle), int(c.kills), "" if int(c.kills) == 1 else "s"])
		out.sections.append({"title": "CREWS", "lines": lines})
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
			var opn: String = ForgeMatch12.op_name(w, fid, int(m.id))   # G12 close-out: a Shadow / Machine mission named in its language
			lines.append("%s %s, %s: %s %d of %d came back." % [String(Ops12.KIND_NAME[String(m.kind)]), opn if opn != "" else str(int(m.id)), String(Ops12.PHASE_NAME[String(m.phase)]),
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
	if Soldiers12.enabled(w):
		out["honours"] = honours(w, fid)   # close-out: the roll of honour screen (presentation/menu/roll12_screen.gd)
	return out


## The roll of honour of one side: notable living soldiers (kills, rank, courses, kit), crews, and the fallen.
## A living soldier is listed with a kill, a finished course or the rank of veteran and above.
## {living: [{name, rank, rank_name, kills, courses: [String], kit}], crews: [{name, vehicle, crew: [String],
##  rank, rank_name, kills}], fallen: [{name, rank, rank_name, kills, tick, clock, crew: [String]}]}
static func honours(w: SimWorld, fid: int) -> Dictionary:
	var out := {"living": [], "crews": [], "fallen": []}
	var notable_rank := int(Soldiers12.rules().get("notable_rank", 2))
	var cn: Dictionary = Depth12.rules().get("courses", {})
	var kn: Dictionary = Depth12.rules().get("kits", {})
	var ids: Array = w.entities.keys()
	ids.sort()
	for id in ids:
		var e: Dictionary = w.entities[id]
		if int(e.get("owner", -1)) != fid or not Soldiers12.is_soldier(e):
			continue
		var car := Soldiers12.career(w, e)
		var courses: Array = []
		for c in Depth12.courses_of(w, int(id)):
			courses.append(String(cn.get(c, {}).get("name", c)))
		if int(car.kills) == 0 and courses.is_empty() and int(car.rank) < notable_rank:
			continue
		var kit := Depth12.kit_of(w, int(id))
		out.living.append({"id": int(id), "name": String(car.name), "rank": int(car.rank), "rank_name": _rank(int(car.rank)),
			"kills": int(car.kills), "courses": courses, "kit": String(kn.get(kit, {}).get("name", kit))})
	out.living.sort_custom(func(a, b): return a.kills > b.kills if a.kills != b.kills else (a.rank > b.rank if a.rank != b.rank else a.id < b.id))
	for c in Soldiers12.crews(w, fid, 30):
		var names: Array = []
		for seat in c.crew:
			names.append("%s (%s)" % [String(seat[1]), String(seat[0])])
		out.crews.append({"name": String(c.name), "vehicle": String(c.vehicle), "crew": names, "rank": int(c.rank),
			"rank_name": _rank(int(c.rank)), "kills": int(c.kills)})
	var fl: Array = Soldiers12.fallen(w, fid)
	for i in range(fl.size() - 1, -1, -1):   # newest first
		var f: Dictionary = fl[i]
		out.fallen.append({"name": String(f.name), "rank": int(f.rank), "rank_name": _rank(int(f.rank)), "kills": int(f.kills),
			"tick": int(f.tick), "clock": clock(int(f.tick)), "crew": f.get("crew", [])})
	return out


static func _rank(r: int) -> String:
	return String(Veterancy.rank_name(r)).capitalize()


## The whole report as plain text (for a log or a file).
static func text(w: SimWorld, fid: int) -> String:
	var r := report(w, fid)
	var out := "After-action report, match time %s\n" % String(r.clock)
	for s in r.sections:
		out += "\n%s\n" % String(s.title)
		for l in s.lines:
			out += "  %s\n" % String(l)
	return out
