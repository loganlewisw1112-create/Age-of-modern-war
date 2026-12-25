extends SceneTree
## Run by test_topbar13 in its own headless Godot (tests run inside _init, where nothing is laid out). The real Hud on a
## stub view, sized to each window: one "BAR" line per case with the readouts that end past the strip.
const Orders = preload("res://tests/test_orders13s2.gd")
const Base = preload("res://tests/test_base.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const SIZES := [Vector2i(1280, 720), Vector2i(1920, 1080)]
const G13 := {"network13": true, "civil13": true, "land": true, "practice13": true, "practice13_s3": true}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	for match_name in ["practice", "normal"]:
		var w: SimWorld = Base.new().make_world(G13 if match_name == "practice" else {"land": true})
		w.step()
		w.factions[0].stage = 10
		var o = Orders.new()
		var shown := _bunker(w)
		var hud = o._hud(w, shown, "civil", [], 0, 0)
		for size in SIZES:
			root.size = size
			for longest in [false, true]:
				await _case(hud, w, match_name, size, longest)
		o._free(hud)
	quit()


## The match's first bunker; a normal match has none yet, so one is stood beside the HQ (the stub view needs one).
func _bunker(w: SimWorld) -> Dictionary:
	var mine: Array = w.buildings_of(0, U.ENTRANCE)
	if not mine.is_empty():
		return mine[0]
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	for ring in [4, 6, 8]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, 0, U.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(U.ENTRANCE, 0, cell, true)]
	return {}


func _case(hud, w: SimWorld, match_name: String, size: Vector2i, longest: bool) -> void:
	var f: Dictionary = w.factions[0]
	f.credits = 999999 if longest else 22512
	for k in ["salvage", "ore", "timber", "fuel", "ammo"]:
		f.stock[k] = 99999 if longest else 3400
	f.power_prod = 9999 if longest else 120
	f.power_use = 99999 if longest else 80
	f.pop = 999 if longest else 40
	f.pop_cap = 9999 if longest else 200
	if w.sys_state.has("food12"):
		w.sys_state.food12.sides[0].food = 99999 if longest else 600
	hud._refresh()
	for i in 4:
		await process_frame
	if longest:
		hud._food12.lbl.text = "FOOD 99999  +999/-999 a min"
		hud._clock.text = "10:00:00   Storm season - STORM, aircraft grounded, 999 s - Night"
		for i in 2:
			await process_frame
	var top: Control = hud.layer.root.get_node("TopBar")
	var strip: Control = top.find_child("ResStrip", true, false)
	var seen: Array = []
	var cut: Array = []
	for c in strip.find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and (c is Label or c is Button):
			var r: Rect2 = c.get_global_rect()
			seen.append(c.text)
			if not strip.get_global_rect().grow(0.5).encloses(r):
				cut.append(c.text)
	for c in [hud._power, hud._pop, hud._stage, hud._clock]:
		if not seen.has(c.text):
			cut.append("missing " + c.text)
	print("BAR %s %dx%d %s canvas=%d height=%d readouts=%d food=%s cut=%s" % [match_name, size.x, size.y,
		"longest" if longest else "usual", int(hud.layer.root.size.x), int(top.size.y), seen.size(),
		str(seen.has("Sell 50")), str(cut)])
