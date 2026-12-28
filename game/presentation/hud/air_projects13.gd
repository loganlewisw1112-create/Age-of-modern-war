extends RefCounted
## G13 slice 5 (AIR-10): the air wing's research projects as the research card and the stage panel read them (name, cost, time, for_stage). They are content13's, not
## research.json's; which of them a side sees is the simulation's business (Progression.research_list).

const C5 = preload("res://sim/systems/content13_s5.gd")
static var _shown := {}


static func projects_shown() -> Dictionary:
	if _shown.is_empty():
		var all := C5.research()
		for id in all:
			if not String(id).begins_with("_"):
				_shown[String(id)] = (all[id] as Dictionary).merged({"for_stage": int(all[id].get("stage_min", 10))})
	return _shown
