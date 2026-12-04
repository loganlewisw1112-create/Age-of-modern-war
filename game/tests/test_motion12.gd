extends "res://tests/test_base.gd"
## G12 slice 12, third wave (MOTION12, docs/g12/MOTION12_CONTRACT.md section 5): the runtime for real motion.
## Built on synthetic sheets and manifest entries (the art lanes' real sheets arrive separately):
##   spin layer: manifest parse, phase speed per state with the ramp, skip frames, hi-def / normal atlas cells, untinted,
##     batch push (same depth key and modulate as the body), non-batch entity_sprite "spin" key, kernel exclusion
##   borers: a boring proxy spins at work speed (spools up over ramp_s)
##   recoil: damped spring sized by kick12 or by weapon class, soldier muzzle climb, settled after KICK12_S
##   walkers: turnstep12_l / _r while turning on the spot
##   ground vehicles: one damped bob of at most a pixel on start / stop
##   determinism, and a real battle with all of it running leaves the sim state hash unchanged.

const RenderSnap = preload("res://sim/render_snap.gd")
const AC = preload("res://presentation/art/art_catalog.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const VA = preload("res://presentation/view/veh_anim61.gd")
const Motion = preload("res://presentation/view/motion.gd")
const EL = preload("res://presentation/view/entity_layer.gd")
const T12 = preload("res://tests/test_anim12_runtime.gd")
const H = preload("res://tests/test_machine_g6.gd")

const DEF := "t_m12_borer"
const HELI := "t_m12_heli"
const WALK := "t_m12_walker"
const FW := 40
const FH := 30
const N := 6
const TEAM := Color(0.9, 0.1, 0.1)


static func _frames() -> Array:
	return ["idle", "move", "fire", "landed", "idle12_1", "move12_0", "move12_1", "move12_2", "move12_3",
		"ts_l0", "ts_l1", "ts_l2", "ts_l3", "ts_r0", "ts_r1", "ts_r2", "ts_r3"]


static func _spin_src() -> Dictionary:
	return {"file": "t_m12_spin.png", "hd_file": "t_m12_spin@2x.png", "n": N, "part": "cutter",
		"hz": {"idle": 2.0, "move": 6.0, "work": 14.0}, "ramp_s": 1.0, "skip": ["landed", "fire"]}


static func _spec(def: String) -> Dictionary:
	var an := {"idle12": ["idle", "idle12_1"], "move12": ["move12_0", "move12_1", "move12_2", "move12_3"],
		"turnstep12_l": ["ts_l0", "ts_l1", "ts_l2", "ts_l3"], "turnstep12_r": ["ts_r0", "ts_r1", "ts_r2", "ts_r3"],
		"kick12": 0.2, "motion12": {"kinds": ["tracked", "spin"] if def == DEF else (["walker"] if def == WALK else ["spin"])}}
	var s := {"file": "t_m12_body.png", "mask": "t_m12_mask.png", "fw": FW, "fh": FH, "pivot": [20, 24], "frames": _frames(),
		"anim61": an, "hd": {"k": 2, "file": "t_m12_body@2x.png"}}
	if def != WALK:
		s["spin12"] = _spin_src()
	return s


## Body sheet: grey blocks; mask covers everything (so a tinted pixel is obvious). Spin sheet: column c is a bar whose
## x position depends on c, in pure green (untinted), at k times the size on the hi-def sheet.
static func _body(n: int, k: int) -> Image:
	var img := Image.create(FW * n * k, FH * 8 * k, false, Image.FORMAT_RGBA8)
	for c in n:
		for r in 8:
			img.fill_rect(Rect2i((c * FW + 4) * k, (r * FH + 6) * k, 24 * k, 18 * k), Color8(120, 120, 120 + c, 255))
	return img


static func _spin(k: int) -> Image:
	var img := Image.create(FW * N * k, FH * 8 * k, false, Image.FORMAT_RGBA8)
	for c in N:
		for r in 8:
			img.fill_rect(Rect2i((c * FW + 6 + c * 4) * k, (r * FH + 4) * k, 3 * k, 8 * k), Color8(0, 200, 10 * r, 255))
	return img


func _install() -> void:
	AC.load_all()
	for d in [DEF, HELI, WALK]:
		(AC._man["vehicles"] as Dictionary)[d] = _spec(d)
		AC._v12.erase(d)
		AC._sp12.erase(d)
	var nf := _frames().size()
	AC._imgs["t_m12_body.png"] = _body(nf, 1)
	AC._imgs["t_m12_mask.png"] = _body(nf, 1)
	AC._imgs["t_m12_body@2x.png"] = _body(nf, 2)
	AC._imgs["t_m12_spin.png"] = _spin(1)
	AC._imgs["t_m12_spin@2x.png"] = _spin(2)


func _uninstall() -> void:
	for d in [DEF, HELI, WALK]:
		(AC._man["vehicles"] as Dictionary).erase(d)
		AC._v12.erase(d)
		AC._sp12.erase(d)
	for f in ["t_m12_body.png", "t_m12_mask.png", "t_m12_body@2x.png", "t_m12_spin.png", "t_m12_spin@2x.png"]:
		AC._imgs.erase(f)
	for dct in [AC._spt, AC._hdf, AC._frames, AC._sheets]:
		for k in (dct as Dictionary).keys():
			if String(k).begins_with("t_m12_"):
				(dct as Dictionary).erase(k)
	for id in [901, 902, 903, 904, 905, 906, 907]:
		VA.forget(id)


# ------------------------------------------------------------------ manifest
func test_manifest_parse() -> void:
	var f := _frames()
	var v := BatchArt.veh_cols(_spec(DEF), f)
	var s12 := BatchArt.spin12_of(_spec(DEF), f)
	check(not s12.is_empty(), "spin12 read from the entry")
	check(not v.has("spin12"), "spin12 is not in the column selectors (they stay ints / floats / column lists)")
	check_eq(s12.hz, [2.0, 6.0, 14.0], "hz idle / move / work")
	check_eq(int(s12.n), N, "phases")
	check_eq(s12.skip_cols, [f.find("landed"), f.find("fire")], "skip frames resolved to columns")
	check_eq(int(s12.fw), FW, "spin cell = unit cell")
	check(absf(float(v.kick12) - 0.2) < 1e-6, "kick12 read")
	check_eq(v.turnstep12_l, [9, 10, 11, 12], "turnstep12_l columns")
	check_eq(v.turnstep12_r, [13, 14, 15, 16], "turnstep12_r columns")
	# spin12 under anim61.motion12 is read too; a picture-only unit (no anim61) still gets its layer
	var sp2 := _spec(WALK)
	(sp2.anim61.motion12 as Dictionary)["spin12"] = _spin_src()
	check(not BatchArt.spin12_of(sp2, f).is_empty(), "spin12 under anim61.motion12")
	var pic := {"file": "x.png", "fw": FW, "fh": FH, "pivot": [1, 2], "frames": ["idle"], "spin12": _spin_src()}
	check(not BatchArt.spin12_of(pic, ["idle"]).is_empty(), "picture-only unit: spin12 read")
	for k in v:
		check(v[k] is int or v[k] is float or v[k] is Array, "selector %s is a column, list or number" % k)
	# kick12 is clamped to the contract range; the block packer never takes spin12 / kinds12 / kick12 as columns
	var sp3 := _spec(DEF)
	sp3.anim61["kick12"] = 3.0
	check(absf(float(BatchArt.veh_cols(sp3, f).kick12) - 0.6) < 1e-6, "kick12 clamped to 0.6")
	var s := {"v61": v}
	var blk := BatchArt._v61_block(s, f)
	check(not blk.is_empty() and int(blk.b) == 4, "packing block starts at the first ANIM12 column (b=%s)" % str(blk.get("b")))


# ------------------------------------------------------------------ spin phase
func test_spin_speed_ramp_and_phase() -> void:
	var s12 := BatchArt.spin12_of(_spec(DEF), _frames())
	var id := 901
	VA.forget(id)
	var dt := 1.0 / 60.0
	var t := 10.0
	var p0 := VA.spin_phase(s12, id, 2.0, t)
	for i in 120:   # 2 s idle
		t += dt
		VA.spin_phase(s12, id, 2.0, t)
	check(absf(VA.spin_speed(id) - 2.0) < 1e-6, "idle speed held")
	var pa := VA.spin_phase(s12, id, 2.0, t)
	check(absf((pa - p0) - 4.0) < 0.05, "phase advanced 2 hz x 2 s = 4 phases (%.3f)" % (pa - p0))
	# boring starts: the cutter spools up over ramp_s (12 hz span in 1 s), not at once
	t += 0.25
	VA.spin_phase(s12, id, 14.0, t)
	var mid := VA.spin_speed(id)
	check(mid > 2.5 and mid < 13.5, "quarter way through the ramp the speed is between idle and work (%.2f)" % mid)
	for i in 60:
		t += dt
		VA.spin_phase(s12, id, 14.0, t)
	check(absf(VA.spin_speed(id) - 14.0) < 1e-6, "work speed reached after ramp_s")
	var pb := VA.spin_phase(s12, id, 14.0, t)
	for i in 60:
		t += dt
		VA.spin_phase(s12, id, 14.0, t)
	check(absf((VA.spin_phase(s12, id, 14.0, t) - pb) - 14.0) < 0.05, "14 phases per second at work speed")
	# skip frames: no layer
	check_eq(VA.spin_col(s12, id, "idle", t, _frames().find("landed")), -1, "landed frame: no layer")
	var col := VA.spin_col(s12, id, "work", t, 0)
	check(col >= 0 and col < N, "column inside the loop")
	# deterministic: the same call sequence gives the same phase for another id with the same seed path
	VA.forget(id)
	var q := []
	for run in 2:
		VA.forget(902)
		var tt := 5.0
		var ph := 0.0
		for i in 90:
			tt += dt
			ph = VA.spin_phase(s12, 902, 14.0 if i > 30 else 6.0, tt)
		q.append(ph)
	check_eq(q[0], q[1], "same times -> same phase")
	check_eq(VA.spin_hz(s12, "move"), 6.0, "move speed")


# ------------------------------------------------------------------ atlas cells
func test_resolve_spin_normal_and_hd() -> void:
	_install()
	var s12 := BatchArt.spin12_of(_spec(DEF), _frames())
	for hd in [false, true]:
		var ba = BatchArt.new()
		ba.hd = hd
		check(ba.resolve_spin(s12, 3, 5, hd), "resolve_spin hd=%s" % str(hd))
		check((ba.out_page >= BatchArt.HD_BASE) == hd, "hi-def page only for a hi-def body (page %d)" % ba.out_page)
		check_eq(ba.out_src.size, Vector2(FW, FH), "source rect in normal pixels")
		check_eq(ba.out_off, -Vector2(20, 24), "same pivot as the body")
		if hd:
			ba.hd_flush()
		var src := BatchArt.page_src(ba.out_page, ba.out_src)
		var img: Image = (ba.hd_atlas.pages[ba.out_page - BatchArt.HD_BASE].img if hd else ba.atlas.pages[ba.out_page].img) as Image
		var reg := img.get_region(Rect2i(src))
		var ur := reg.get_used_rect()
		var k := 2 if hd else 1
		check_eq(ur.position, Vector2i((6 + 3 * 4) * k, 4 * k), "cell (3, 5): the bar of column 3")
		var px := reg.get_pixel(ur.position.x, ur.position.y)
		check(px.g8 == 200 and px.r8 == 0 and px.b8 == 50, "untinted (team tint off): %s" % str(px))
		# column wraps inside n
		ba.resolve_spin(s12, N + 3, 5, hd)
		check_eq(BatchArt.page_src(ba.out_page, ba.out_src), src, "column wraps modulo n")
	# missing sheet: nothing drawn
	var bad := s12.duplicate()
	bad.file = "t_m12_missing.png"
	bad.hd_file = ""
	check(not BatchArt.new().resolve_spin(bad, 0, 0, false), "missing sheet: no layer")
	_uninstall()


## The batch path: the layer goes over the body with the body's depth key and modulate; skip frames push nothing.
func test_batch_push_and_kernel_exclusion() -> void:
	_install()
	var el = EL.new()
	var ba = BatchArt.new()
	ba.hd = true
	el.art = ba
	var e := {"id": 903, "def": DEF, "owner": 0, "kind": "unit"}
	var c: Array = ba.cache_unit(e, TEAM, "k")
	var s12: Dictionary = c[45]
	check(not s12.is_empty(), "cache entry carries spin12 (slot 45)")
	check(int(c[44]) == BatchArt.HD_K, "body drawn from the hi-def sheet")
	var n0: int = el._n
	var mod := Color(1, 1, 1, 0.5)
	el._push_spin12(903, c, s12, 0, 2, RenderSnap.FLAG_WORK, false, 0, 100.0, Vector2(50, 60), 1.0, mod)
	check_eq(el._n, n0 + 1, "one spin sprite pushed")
	check(int(el._page[n0]) >= BatchArt.HD_BASE, "hi-def spin cell for a hi-def body")
	check_eq(el._mod[n0], mod, "same modulate as the body (fog fade / cloak / flash)")
	check_eq(el._dst[n0], Vector2(50, 60) - Vector2(20, 24), "same ground point and pivot")
	el._push_spin12(903, c, s12, _frames().find("landed"), 2, 0, false, 0, 100.0, Vector2(50, 60), 1.1, mod)
	check_eq(el._n, n0 + 1, "landed frame: no layer")
	check(VA.spin_speed(903) > 0.0, "spin state advanced")
	# the native kernel cannot draw the layer: a spin12 unit stays on the GDScript path
	var sw = T12.FakeSW.new()
	el._sw = sw
	el._sw65 = false
	el._dfl = PackedInt32Array([0])
	var cc: Array = ["t12k", 0, 0, Vector2.ZERO, 64, 64, Vector2(-32, -40), 2, false, 0, 0, 1, false, -1, -1, -1,
		0, -1, -1, -1, -1, -1, -1, [], [], 8.0, {}, -1, -1, -1, -1, {}, {},
		-1, Vector2.ZERO, BatchArt.NO_BLK, PackedInt32Array(), 1, PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), 8, {},
		PackedInt32Array()]
	el._sw_reg_unit(1, cc, 0, 0, Motion.CLS_VEH, {"track": [1, 1]}, "t12k", "t12k")
	check(sw.regs.has(1), "control: plain vehicle registers with the kernel")
	var cs := cc.duplicate()
	cs.append(1)
	cs.append(s12)
	el._sw_reg_unit(2, cs, 0, 0, Motion.CLS_VEH, {"track": [1, 1]}, "t12k", "t12k")
	check(not sw.regs.has(2) and sw.forgets.has(2), "spin12 vehicle is not registered (forgotten)")
	el.free()
	_uninstall()


## The non-batch path (under-floor view, surface breakthrough, lift): entity_sprite attaches "spin"; a boring proxy
## spins at work speed; a skip frame has none.
func test_entity_sprite_spin_and_borer_work_speed() -> void:
	_install()
	for hd in [true, false]:
		AC.hd_on = hd
		VA.forget(904)
		var t := 3.0
		var spr: Dictionary = {}
		for i in 90:   # 1.5 s boring (ramp 1 s)
			t += 1.0 / 60.0
			spr = AC.entity_sprite({"id": 904, "def": DEF, "kind": "unit", "facing": 0.3, "boring": "level"}, TEAM, t)
		check(spr.get("spin") is Dictionary, "hd=%s: entity_sprite carries the spin layer" % str(hd))
		var tex: Texture2D = (spr.spin as Dictionary).texture
		check_eq(tex.get_size(), Vector2(FW, FH), "spin texture reports the normal cell size")
		check_eq((spr.spin as Dictionary).offset, -Vector2(20, 24), "spin offset = body offset")
		check(absf(VA.spin_speed(904) - 14.0) < 1e-6, "boring borer turns its cutter at work speed (%.2f)" % VA.spin_speed(904))
		# stops boring and drives: runs down toward move speed
		for i in 30:
			t += 1.0 / 60.0
			AC.entity_sprite({"id": 904, "def": DEF, "kind": "unit", "facing": 0.3, "moving": true}, TEAM, t)
		var s := VA.spin_speed(904)
		check(s < 14.0 and s > 6.0, "after boring the cutter runs down over the ramp (%.2f)" % s)
		# a unit whose rest frames are skip frames (a parked rotor stops): no layer at rest, a layer on the move
		var hs := _spec(HELI)
		(hs.spin12 as Dictionary)["skip"] = ["idle", "idle12_1"]
		(AC._man["vehicles"] as Dictionary)[HELI] = hs
		AC._sp12.erase(HELI)
		AC._v12.erase(HELI)
		var f: Dictionary = AC.entity_sprite({"id": 906, "def": HELI, "kind": "unit", "facing": 0.3}, TEAM, t + 0.01)
		check(not f.has("spin"), "skip frame (parked at rest): no layer")
		var fm: Dictionary = AC.entity_sprite({"id": 906, "def": HELI, "kind": "unit", "facing": 0.3, "moving": true}, TEAM, t + 0.02)
		check(fm.has("spin"), "same unit moving: layer drawn")
		var w: Dictionary = AC.entity_sprite({"id": 905, "def": WALK, "kind": "unit", "facing": 0.3}, TEAM, t)
		check(not w.has("spin"), "unit without spin12: no layer")
	AC.hd_on = BatchArt.hd_default()
	_uninstall()


# ------------------------------------------------------------------ recoil
func test_recoil_spring() -> void:
	var dir := Vector2(1, 0)
	var k0 := VA.kick_px(0.2, 0.0, dir, false)
	check(absf(k0.x + 2.0) < 1e-4 and absf(k0.y) < 1e-4, "at the shot: 0.2 m = 2 px back against the line of fire (%s)" % str(k0))
	var over := 0.0
	var a := 0.0
	while a < VA.KICK12_S:
		over = maxf(over, VA.kick_px(0.2, a, dir, false).x)
		a += 0.005
	check(over > 0.05 and over < 1.0, "small overshoot forward (%.3f px)" % over)
	check(VA.kick_px(0.2, VA.KICK12_S - 0.01, dir, false).length() < 0.05, "settled by KICK12_S")
	check(VA.kick_px(0.2, VA.KICK12_S, dir, false) == Vector2.ZERO, "nothing after KICK12_S")
	check(VA.kick_px(0.2, -1.0, dir, false) == Vector2.ZERO, "no shot: nothing")
	# soldier: smaller kick plus muzzle climb (sprite rises)
	var km := VA.kick_m(null, "rifle", true)
	check(km > 0.0 and km < VA.kick_m(null, "cannon", false), "rifle soldier kick smaller than a tank gun (%.2f)" % km)
	var climb := 0.0
	a = 0.0
	while a < 0.3:
		climb = minf(climb, VA.kick_px(km, a, Vector2(0, 0), true).y)
		a += 0.005
	check(climb < -0.3, "soldier muzzle climb (%.2f px up)" % climb)
	check(absf(VA.kick_m(0.33, "rifle", false) - 0.33) < 1e-6, "kick12 wins over the class default")
	check(VA.kick_m(5.0, "", false) <= 0.6 and VA.kick_m(0.0, "", false) >= 0.01, "kick12 clamped 0.01..0.6")
	check(VA.kick_hz(0.4) < VA.kick_hz(0.03), "heavy gun springs slower than a machine gun")


## The layer: on_shot -> spring offset against the line of fire toward the target; the motion state no longer adds the
## old linear push.
func test_layer_kick_toward_target() -> void:
	var el = EL.new()
	var m = el.motion
	check(m.kick12 and m.susp12, "entity layer turns MOTION12 on")
	var t := 20.0
	for i in 5:
		t += 0.02
		m.step(906, Motion.CLS_VEH, Vector2(10, 10), 0.0, 0, t)
		m.step(907, Motion.CLS_INF, Vector2(14, 10), 0.0, 0, t)
		m.out_s[Motion.S_SX] = 300.0
		m.out_s[Motion.S_SY] = 100.0
	m.on_shot(906, 907)
	t += 0.001
	m.step(906, Motion.CLS_VEH, Vector2(10, 10), 0.0, 0, t)
	check(m.out_px.length() < 0.01, "no linear kick in out_px with kick12 on (%s)" % str(m.out_px))
	var k: Vector2 = el._kick12(906, "mbt", {"kick12": 0.3}, Vector2(100, 100), t, false)
	check(k.x < -2.5 and absf(k.y) < 0.01, "kicked back away from the target to the right (%s)" % str(k))
	VA.forget(906)
	VA.forget(907)
	el.free()


# ------------------------------------------------------------------ walkers / suspension
func test_walker_turnstep() -> void:
	var v := BatchArt.veh_cols(_spec(WALK), _frames())
	var l := VA.pick12(v, 0, true, false, false, -1.0, -1.0, 0.0, 1, 1.0, 2.0)
	var r := VA.pick12(v, 0, true, false, false, -1.0, 1.0, 0.0, 1, 1.0, 2.0)
	check((v.turnstep12_l as Array).has(l), "turning left on the spot: turnstep12_l (%d)" % l)
	check((v.turnstep12_r as Array).has(r), "turning right on the spot: turnstep12_r (%d)" % r)
	var seen := {}
	for i in 20:
		seen[VA.pick12(v, 0, true, false, false, -1.0, 1.0, 0.0, 1, 1.0, 2.0 + i * 0.05)] = true
	check(seen.size() == 4, "the step frames cycle (%d)" % seen.size())
	check((v.idle12 as Array).has(VA.pick12(v, 0, true, false, false, -1.0, 0.05, 0.0, 1, 1.0, 2.0)), "standing still: idle12")
	check((v.move12 as Array).has(VA.pick12(v, 1, false, true, false, -1.0, 1.0, 0.3, 1, 1.0, 2.0)), "turning while travelling: not turnstep")


func test_suspension_bob() -> void:
	for on in [true, false]:
		var m = Motion.new()
		m.susp12 = on
		var t := 1.0
		var p := Vector2(5, 5)
		for i in 60:
			t += 1.0 / 60.0
			p += Vector2(1.0 / 60.0, 0)
			m.step(1, Motion.CLS_VEH, p, 0.0, Motion.P_MOVING, t)
		var peak := 0.0
		var ys: Array = []
		for i in 60:
			t += 1.0 / 60.0
			m.step(1, Motion.CLS_VEH, p, 0.0, 0, t)
			peak = maxf(peak, absf(m.out_px.y))
			ys.append(m.out_px.y)
		if on:
			check(peak > 0.3 and peak <= 1.0 + 1e-6, "stop: one bob of at most a pixel (%.3f)" % peak)
			check(float(ys[ys.size() - 1]) == 0.0, "settled within BOB12_S")
			var crossed := false
			for i in range(1, ys.size()):
				if float(ys[i - 1]) > 0.0 and float(ys[i]) < 0.0:
					crossed = true
			check(crossed, "damped swing: dips then rebounds")
		else:
			check(peak > 0.9, "susp12 off: the older brake squat stays (%.3f)" % peak)
	check(absf(Motion.bob12(0.1, -1.0)) <= 1.0 and Motion.bob12(0.1, -1.0) < 0.0, "start: sits back the other way")
	check(Motion.bob12(Motion.BOB12_S, 1.0) == 0.0, "bob over after BOB12_S")


# ------------------------------------------------------------------ sim untouched
## A real battle with the MOTION12 runtime driven every tick (motion step + on_shot, spring kicks, spin phases,
## entity_sprite with its spin layer, frame picks) leaves the state hash unchanged.
func _battle(with_view: bool) -> Array:
	var h = H.new()
	var w := make_world()
	var c: Vector2i = h._open(w, 6)
	for i in 3:
		h._unit(w, "mbt", 0, Vector2(c) + Vector2(-3.5, i - 1.0))
		h._unit(w, "rifleman", 1, Vector2(c) + Vector2(2.5, i - 1.0))
	h._unit(w, "mbt", 1, Vector2(c) + Vector2(3.5, 0.5))
	var el = EL.new() if with_view else null
	var kicks := 0
	var spins := 0
	var s12 := BatchArt.spin12_of(_spec(DEF), _frames())
	for tk in 160:
		w.step()
		RenderSnap.build(w)
		if el == null:
			continue
		var t := tk * 0.05
		var sn: Dictionary = RenderSnap.latest(w)
		for ev in w.events:
			if String(ev.type) == "ShotFired":
				el.motion.on_shot(int(ev.get("shooter", -1)), int(ev.get("target", -1)))
		var ids: PackedInt32Array = sn.get("ids", PackedInt32Array())
		for k in ids.size():
			var id := ids[k]
			var u: Dictionary = w.units.get(id, {}) if w.get("units") is Dictionary else {}
			var pos: Vector2 = u.get("pos", Vector2.ZERO)
			var dn := String(u.get("def", "mbt"))
			var cls := Motion.CLS_INF if dn == "rifleman" else Motion.CLS_HEAVY
			el.motion.step(id, cls, pos, float(u.get("facing", 0.0)), Motion.P_MOVING if bool(u.get("moving", false)) else 0, t)
			if el._kick12(id, dn, {}, Vector2(pos * 32.0), t, cls == Motion.CLS_INF) != Vector2.ZERO:
				kicks += 1
			if VA.spin_col(s12, id, "work", t, 0) >= 0:
				spins += 1
			AC.entity_sprite({"id": id, "def": dn, "kind": "unit", "facing": float(u.get("facing", 0.0)), "boring": "level"}, TEAM, t)
	if el != null:
		el.free()
	return [w.state_hash(), kicks, spins]


func test_view_never_writes_the_sim() -> void:
	var a: Array = _battle(true)
	var b: Array = _battle(false)
	check_eq(String(a[0]), String(b[0]), "state hash identical with the MOTION12 runtime on / off")
	check(int(a[1]) > 0, "the battle produced recoil kicks (%d)" % int(a[1]))
	check(int(a[2]) > 0, "spin phases advanced (%d)" % int(a[2]))
