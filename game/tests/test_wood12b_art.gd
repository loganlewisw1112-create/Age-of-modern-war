extends "res://tests/test_base.gd"
## G12 timber (wood12b; layered yard work wood12pb, rewritten wood12pb4 2026-12-06): game art for the three wood
## buildings (assets/art/g12_wood_bld, tools/art/g12_wood_buildings.gd, models tools/art/g12_wood_bld_models.gd) and the
## picker (presentation/view/wood12_bld_view.gd). The buildings are now a fixed scene plus layered parts (pile, saw,
## workers, sawn bundles, transfer device) instead of baked deck/sawing pictures, so the expectations changed with the
## owner's notes (verbatim, .plan/s12/close12_briefs.md):
##   17:40Z "need to have a small fixed crane (automated - unmanned ) on the human faction a lumber yard to transfer
##          collected and delivered wood from trucks to the cutting station efficiently" ... "no overlapping // smooth
##          animations showing all the work going on as lumber is collected /// realistic stacking animation for the
##          lumber for all factions in full"
##   17:40Z "make sure ALL lumber crane animations are smoooth as fuck no errors/ no running into lumber buildings or
##          roofs or etc"
##   17:45Z "the unmanned pedestal crane lifts each log from truck and/or stacking pile at lumber yard TO the saw/cutting
##          table(s)"
##   17:55Z "i want 5-7 timber per log"
const BASE := "res://assets/art/g12_wood_bld/"
const View = preload("res://presentation/view/wood12_bld_view.gd")
const WB = preload("res://tools/art/g12_wood_bld_models.gd")
const G5Art = preload("res://presentation/art/g5_art.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const T12 = preload("res://sim/systems/timber12.gd")
const SIZES := {"a_timber_yard": 4, "b_sawmill": 4, "x_cutters_camp": 3}


func _man() -> Dictionary:
	var p := BASE + "manifest.json"
	if not FileAccess.file_exists(p):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}


func _img(rel: String) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(BASE + rel))


## Every overlay part name of building id (no rot_<f>_ prefix), as the generator makes them.
func _parts(id: String, e: Dictionary) -> Array:
	var w: Dictionary = e.get("w12", {})
	var out: Array = []
	for n in range(1, int(w.get("pile", 0)) + 1):
		out.append("p%d" % n)
	out.append("s0")
	for bd in [5, 6, 7]:   # 17:55Z "i want 5-7 timber per log": one saw state set per board count
		for j in bd:
			for k in View.KS:
				out.append("s%d_%d_%d" % [bd, j, k])
	for k in View.KS:
		out.append_array(["w1_%d" % k, "w2_%d" % k])
	for u in 2:
		for m in int(w.get("bundle_cap", 0)):
			out.append("n%d_%d" % [m, u])
	out.append("dr")
	var srcs: Array = ["pile"] if id == "x_cutters_camp" else ["pile", "truck"]
	for src: String in srcs:
		var ns := WB._src_slots(id, src).size()
		for fr in 30:
			if fr >= View.SLOT0 and fr <= View.SLOT1:
				for k in ns:
					out.append(View.dev_name(src, k, fr))
			else:
				out.append(View.dev_name(src, 0, fr))
	for fr in range(30, View.NF):
		out.append(View.dev_name("pile", 0, fr))
	return out


func test_wood12b_every_state_on_disk() -> void:
	var man := _man()
	if not check(not man.is_empty(), "assets/art/g12_wood_bld/manifest.json exists (run tools/art/g12_wood_buildings.gd)"):
		return
	var bl: Dictionary = man.get("buildings", {})
	for id in SIZES:
		if not check(bl.has(id), "%s has art" % id):
			continue
		var e: Dictionary = bl[id]
		check_eq(int(e.get("size", 0)), int(SIZES[id]), "%s footprint" % id)
		check_eq(String((e.get("g6", {}) as Dictionary).get("variants", "")), "rot", "%s uses the rot variants" % id)
		var w: Dictionary = e.get("w12", {})
		check_eq(int(w.get("nf", 0)), View.NF, "%s: device frames per cycle as the picker" % id)
		check_eq(int(w.get("bundle_cap", 0)), int(View.BCAP[id]), "%s: bundle size as the picker" % id)
		check_eq(int(w.get("pile", 0)), WB.size_of(id), "%s: pile size" % id)
		var st: Dictionary = e.get("states", {})
		var missing: Array = []
		var bad := 0
		var nv := 0
		for f in 4:
			for nm in ["rot_%d" % f, "rot_%d_damaged" % f, "rot_%d_build_0" % f, "rot_%d_build_1" % f, "rot_%d_build_2" % f, "rot_%d_b" % f, "rot_%d_fr" % f]:
				if not st.has(nm):
					missing.append(nm)
			for p: String in _parts(id, e):
				var nm := "rot_%d_%s" % [f, p]
				if not st.has(nm):
					missing.append(nm)
					continue
				var s: Dictionary = st[nm]
				if String(s.get("mask", "x")) != "" or not (s.get("pivot") is Array) or not s.has("dy") \
						or not FileAccess.file_exists(BASE + String(s.get("file", ""))):
					bad += 1
			check(w.get("lane_dy", {}).has(str(f)), "%s side %d: lane depth listed" % [id, f])
		for nm: String in st:   # the parts' layers drawn again after the parked vehicle
			if nm.ends_with("_v"):
				nv += 1
				if int((st[nm] as Dictionary).get("front", 0)) != 1 or not st.has(nm.substr(0, nm.length() - 2)):
					bad += 1
		check(missing.is_empty(), "%s: every state listed (missing %d, first %s)" % [id, missing.size(), str(missing.slice(0, 3))])
		check_eq(bad, 0, "%s: every overlay has its file, pivot, dy, no mask; every _v layer is front and has its part" % id)
		check(st.has("built") and st.has("damaged") and st.has("build_0"), "%s keeps built / damaged / build_0" % id)
		var b := _img(String(st["rot_0_b"].file))
		check(b != null and b.get_width() == int(e.fw) and b.get_height() == int(e.fh), "%s: fixed scene fills the cell" % id)
		print("WOOD12B_ART %s states=%d vehicle_front_layers=%d" % [id, st.size(), nv])


func _changed(a: Image, b: Image) -> int:
	if a == null or b == null:
		return -1
	if a.get_size() != b.get_size():
		return a.get_width() * a.get_height()
	var da := a.get_data()
	var db := b.get_data()
	var c := 0
	for i in range(0, da.size(), 4):
		if da[i] != db[i] or da[i + 1] != db[i + 1] or da[i + 2] != db[i + 2] or da[i + 3] != db[i + 3]:
			c += 1
	return c


## 17:40Z "smooth animations showing all the work going on": every board pass frame and every device frame moves.
func test_wood12b_saw_and_device_move() -> void:
	var man := _man()
	if not check(not man.is_empty(), "manifest exists"):
		return
	for id in SIZES:
		var st: Dictionary = (man.buildings[id] as Dictionary).states
		var least := 1 << 30
		for k in View.KS - 1:
			least = mini(least, _changed(_img(String(st["rot_0_s6_2_%d" % k].file)), _img(String(st["rot_0_s6_2_%d" % (k + 1)].file))))
		check(least > 0, "%s: every board pass frame changes the saw (least %d px)" % [id, least])
		var still := 0
		for fr in range(30, View.NF - 1):
			if _changed(_img(String(st["rot_0_dc_%d" % fr].file)), _img(String(st["rot_0_dc_%d" % (fr + 1)].file))) == 0:
				still += 1
		check_eq(still, 0, "%s: the device moves every frame from the hold to rest" % id)
		check(_changed(_img(String(st["rot_0_p1"].file)), _img(String(st["rot_0_p%d" % WB.size_of(id)].file))) > 0, "%s: one log and a full pile differ" % id)


## 17:40Z "no running into lumber buildings or roofs", "smooth": the generator's clearance and step checks pass.
func test_wood12b_device_clear_and_smooth() -> void:
	for id in SIZES:
		var c := WB.dev_clear(id)
		check_eq(int(c.fail), 0, "%s: device clearance (worst %.3f m at %s)" % [id, float(c.worst), str(c.at)])
		var m := WB.dev_motion(id)
		check_eq(int(m.fail), 0, "%s: device steps within limits (grip %.2f m)" % [id, float(m.grip)])


## The carried log keeps one size from the pile or the truck onto the saw table (wood12pb4 fix: it used to change
## size as it landed).
func test_wood12b_one_log_size() -> void:
	for id in SIZES:
		var rl := WB.log_rl(id)
		var srcs: Array = ["pile"] if id == "x_cutters_camp" else ["pile", "truck"]
		for src: String in srcs:
			var nom := WB._nominal(WB._src_slots(id, src))
			check(absf(nom.x - rl.x) < 0.02 and absf(nom.y - rl.y) < 0.4, "%s %s logs %.3f x %.2f m match the yard's log %.3f x %.2f m" % [id, src, nom.x, nom.y, rl.x, rl.y])
			var worst := 0.0
			for fr in range(18, 35):
				var p := WB.dev_pose(id, src, 0, fr)
				worst = maxf(worst, absf(float(p.r) - rl.x) + absf(float(p.len) - rl.y))
			check(worst < 0.001, "%s %s: the carried log is the table's log from the swing to the table" % [id, src])


## 17:45Z "lifts each log from truck and/or stacking pile ... TO the saw": the sim's phase points land on the device's
## pick, hold and drop frames; the picker turns w12 into states that exist.
func test_wood12b_picker() -> void:
	var R: Dictionary = T12.rules()
	var pick := float(R.get("pick", 0.35))
	var drop := float(R.get("drop", 0.75))
	var hold := float(R.get("hold", drop))
	check_eq(View.dev_frame(-1.0, pick, hold, drop), -1, "idle: rest")
	check_eq(View.dev_frame(0.0, pick, hold, drop), 0, "start of a cycle: frame 0")
	check_eq(View.dev_frame(pick, pick, hold, drop), 16, "pick: frame 16 (log lifted out)")
	check_eq(View.dev_frame(hold, pick, hold, drop), 30, "hold: frame 30 (beside the table)")
	check_eq(View.dev_frame(drop, pick, hold, drop), 35, "drop: frame 35 (grapple opens on the table)")
	check_eq(View.dev_frame(0.9999, pick, hold, drop), View.NF - 1, "end of a cycle: last frame")
	check_eq(View.dev_name("truck", 3, 12), "dt3_12", "slot frame name")
	check_eq(View.dev_name("pile", 0, 40), "dc_40", "frames from the hold on are shared")
	var man := _man()
	if not check(not man.is_empty(), "manifest exists"):
		return
	var cases := [["a_timber_yard", [5, 20, 2, 500, 400, 1, 6, 1, 13, 20, 0]], ["b_sawmill", [3, 10, 1, 250, 200, 1, 7, 1, 30, 12, 3]],
		["x_cutters_camp", [15, 15, 2, 0, 800, 1, 5, 0, 7, 40, 0]], ["a_timber_yard", [0, 20, 0, 0, -1000, 0, 0, 0, 0, -1, 0]]]
	for c: Array in cases:
		var id := String(c[0])
		var st: Dictionary = (man.buildings[id] as Dictionary).states
		var sn := {"tick": 40, "g71": {View.KEY: {7: PackedInt32Array(c[1])}}}
		var e := {"id": 7, "def": id, "built": true, "hp": 1.0, "facing_i": 0}
		var ps := View.parts(7, e, sn)
		var miss: Array = []
		for pr: Array in ps:
			if not st.has("rot_0_%s" % pr[0]):
				miss.append(pr[0])
		check(ps.size() >= 4 and miss.is_empty(), "%s %s: parts %s all exist (missing %s)" % [id, str(c[1]), str(ps), str(miss)])
	RenderSnap.unregister_g71(View.KEY)
	View._registered = false


func test_wood12b_snapshot_provider_reads_w12() -> void:
	var statics := {4: {"def": "a_timber_yard"}, 5: {"def": "x_cutters_camp"}, 6: {"def": "a_barracks"}, 9: {"def": "b_sawmill"}}
	var ents := {4: {"w12": {"logs": 20, "max": 20, "driver": 11, "yard": 12, "saw": 2, "sp": 0.5, "xf": -1.0, "bd": 6, "src": "", "sawn": 0}},
		5: {"w12": {"logs": 3, "max": 15, "driver": -1, "yard": 13, "saw": 1, "sp": 0.0, "xf": 0.2, "bd": 0, "src": "pile", "sawn": 0}}, 6: {}, 9: {}}
	var on := View.snap({"cfg": {"land": true}, "entities": ents}, {"statics": statics})
	check_eq(on.size(), 2, "only wood buildings with timber state")
	var a: Array = Array(on.get(4, []))
	check(a.size() == 11 and a[0] == 20 and a[2] == 2 and a[3] == 500 and a[5] == 0 and a[6] == 6 and a[7] == 1 and a[9] == -1,
		"full deck, two sawing, a 6-board log half sawn, device idle: %s" % str(a))
	var x: Array = Array(on.get(5, []))
	check(x.size() == 11 and x[0] == 3 and x[4] == 200 and x[5] == 1 and x[9] >= 0, "part pile, device moving a log from the pile: %s" % str(x))
	check(View.snap({"cfg": {}, "entities": ents}, {"statics": statics}).is_empty(), "Land use off: nothing")


func test_wood12b_picker_through_building_state() -> void:
	var man := _man()
	if not check(not man.is_empty(), "manifest exists"):
		return
	var st: Dictionary = (man.buildings["b_sawmill"] as Dictionary).states
	var sn := {"tick": 40, "g71": {View.KEY: {7: PackedInt32Array([2, 10, 1, 0, -1000, 0, 0, 0, 0, -1, 0])}}}
	var e := {"id": 7, "def": "b_sawmill", "built": true, "hp": 1.0, "facing_i": 0}
	var ap := View.appearance(7, e, sn)
	check_eq(ap, "b", "timber state shown: the fixed scene")
	var nm := G5Art.building_state(st, e, "rot", ap)
	check(nm.ends_with("_b") and st.has(nm), "building_state picks %s" % nm)
	var hurt := e.duplicate()
	hurt["hp"] = 0.3
	check_eq(View.appearance(7, hurt, sn), "", "under half health: no appearance")
	check(View.parts(7, hurt, sn).is_empty(), "under half health: no parts")
	check(G5Art.building_state(st, hurt, "rot", "").ends_with("_damaged"), "under half health: damaged picture")
	var site := e.duplicate()
	site["built"] = false
	site["progress"] = 0.5
	check(G5Art.building_state(st, site, "rot", View.appearance(7, site, sn)).contains("_build_"), "being built: build stage")
	check_eq(View.appearance(8, e, sn), "", "no timber state: no appearance (plain built picture)")
	check_eq(View.appearance(7, {"def": "a_barracks", "built": true, "hp": 1.0}, sn), "", "other buildings untouched")
	check(RenderSnap.g71_keys().has(View.KEY), "provider registered on first use")
	RenderSnap.unregister_g71(View.KEY)   # leave the snapshot hook as the other tests expect it
	View._registered = false


## fall12 (owner 2026-12-07 "fix everything that looks off"): the log the vehicle lets go drops straight down under
## real gravity from the release point (no sideways drift in the air), keeps the vehicle's log size from the grapple
## to its slot, and has settled before the vehicle lets the next log go.
func test_fall12_drop_straight_real_gravity() -> void:
	var R: Dictionary = T12.rules()
	for id: String in ["a_timber_yard", "x_cutters_camp"]:
		var rel: Array = WB.REL[id]
		var rp: Vector3 = rel[0]
		var nom := WB._nominal(WB.pile_slots(id))
		check(absf(nom.x - float(rel[2])) < 0.001 and absf(nom.y - float(rel[1])) < 0.01, "%s: pile logs %.3f x %.2f m are the vehicle's log %.3f x %.2f m" % [id, nom.x, nom.y, float(rel[2]), float(rel[1])])
		var veh := String((R.buildings[id] as Dictionary).vehicle)
		var step := snappedf(1.0 / (float((R.vehicles[veh] as Dictionary).unload) * 20.0), 0.001)
		var gap := ceilf(1.0 / step) / 20.0   # seconds between two releases while the vehicle unloads
		var drift := 0.0
		var grow := 0.0
		var bad_t := 0.0
		var late := -99.0
		for k in WB.size_of(id):
			var p := WB._fall_path(id, k)
			var tf := float(p["tf"])
			bad_t = maxf(bad_t, absf(tf - sqrt(2.0 * (rp.z - (p["L"] as Vector3).z) / 9.81)))
			var t := 0.0
			while t < WB.fall_time(id, k) + 0.05:
				var e := WB.fall_at(id, k, t)
				var c: Vector3 = ((e[0] as Vector3) + (e[1] as Vector3)) * 0.5
				if t < tf:
					drift = maxf(drift, Vector2(c.x - rp.x, c.y - rp.y).length())
				grow = maxf(grow, absf(float(e[2]) - float(rel[2])) + absf((e[1] as Vector3).distance_to(e[0]) - float(rel[1])))
				t += 0.025
			late = maxf(late, WB.fall_time(id, k) - gap)
			check_eq(WB.fall_n(id, k), int((View.FALL_N[id] as Array)[k]), "%s slot %d: the picker's frame count" % [id, k])
		check(bad_t < 0.0001, "%s: free fall takes sqrt(2h/g) (worst off %.5f s)" % [id, bad_t])
		check(drift < 0.0001, "%s: no sideways motion in free fall (worst %.4f m)" % [id, drift])
		check(grow < 0.002, "%s: one log size from the grapple to the slot (worst %.4f)" % [id, grow])
		check(late < 0.0, "%s: every log rests before the next is let go (%.2f s between releases, longest fall ends %.2f s before the next release)" % [id, gap, -late])


## fall12: every fall frame the picker can name exists, also while the yard device works (its slot and the fall frame
## share snapshot field 10: slot + 1000 x (1 + fall frame)).
func test_fall12_fall_states_exist() -> void:
	var man := _man()
	if not check(not man.is_empty(), "manifest exists"):
		return
	for id: String in ["a_timber_yard", "x_cutters_camp"]:
		var st: Dictionary = (man.buildings[id] as Dictionary).states
		var miss: Array = []
		var n: Array = View.FALL_N[id]
		for k in n.size():
			for j in int(n[k]):
				if not st.has("rot_0_fl%d_%d" % [k, j]):
					miss.append("fl%d_%d" % [k, j])
		check(miss.is_empty(), "%s: every fall frame exists (missing %s)" % [id, str(miss.slice(0, 6))])
		var e := {"id": 7, "def": id, "built": true, "hp": 1.0, "facing_i": 0}
		var last := int(n[2]) - 1
		var rest := View.parts(7, e, {"g71": {View.KEY: {7: PackedInt32Array([3, 15, 0, 0, -1000, 0, 0, 0, 0, -1, 1 + last])}}})
		var busy := View.parts(7, e, {"g71": {View.KEY: {7: PackedInt32Array([3, 15, 0, 0, 200, 1, 6, 0, 0, 12, 2 + 1000 * 3])}}})
		var names: Array = []
		for ps: Array in [rest, busy]:
			for pr: Array in ps:
				names.append(String(pr[0]))
				if not st.has("rot_0_%s" % pr[0]):
					miss.append(pr[0])
		check(names.has("fl2_%d" % last) and names.has("fl2_2") and names.has(View.dev_name("pile", 2, 12)) and miss.is_empty(),
			"%s: fall frames with the device at rest and at work (%s, missing %s)" % [id, str(names), str(miss)])
