extends RefCounted
## G14 debug: --debug-select=bl14:see --bl14-dir=ABS_DIR plays the see-inside circle with real key and mouse events sent
## into the game window (never the real pointer) and saves pictures. --see-set=a,b limits the scenes.

const ViewUtil = preload("res://presentation/view/view_util.gd")
var s        # bl14_shots
var mv
var w
var see
var b: Dictionary


func ev(e: InputEvent) -> void:
	s.main.get_viewport().push_input(e, false)


func key(code: int) -> void:
	for p in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = p
		ev(k)


func move(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	ev(m)


func wheel(up: bool, shift: bool) -> void:
	for p in [true, false]:
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
		m.position = see._mouse
		m.pressed = p
		m.shift_pressed = shift
		ev(m)


## Puts the mouse over a spot of the model (metres).
func over(p: Vector3, id := -1) -> void:
	var f := posmod(int(ViewUtil.view_facing), 4)
	var i := int(b.id) if id < 0 else id
	if see._seen.has(i):
		var c: Vector2 = see._origin(i) + See.proj(p, f)
		move(s.main.get_viewport().get_canvas_transform() * c)


const See = preload("res://presentation/view/see_inside14.gd")


func shot(n: String) -> void:
	await s._shot(n)
	print("SEE14 %s label='%s' open=%.2f" % [n, see.label_text, see.open])


func fps(n: String) -> void:
	var t0 := Time.get_ticks_usec()
	var c := 0.0
	var vp: RID = s.main.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for sl in see._slots:
		RenderingServer.viewport_set_measure_render_time(sl.vp.get_viewport_rid(), true)
	for i in 120:
		await s.main.get_tree().process_frame
		c += Performance.get_monitor(Performance.TIME_PROCESS)
	print("SEE14 cost %s frame=%.3f ms process=%.3f ms draw_cpu=%.3f gpu=%.3f circle_gpu=%.3f" % [n, (Time.get_ticks_usec() - t0) / 120000.0, c * 1000.0 / 120.0,
		RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(see._slots[0].vp.get_viewport_rid())])


func run(shots) -> void:
	s = shots
	mv = s.mv
	w = s.w
	b = s._building()
	see = mv.get_node("SeeInside14")
	var want := String(s.main._args.get("see-set", "idle,build,ore,ship,tower,zoom,face,hurt,night,strip,keys,other,cost,stage")).split(",")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	mv.center_camera_on(b.pos)
	mv.camera.set_zoom_level(1.0)
	var l: Dictionary = b.bl
	for i in 14:
		l.racks.append({"d": "a_blackline", "sq": 1, "hp": 1.0})
	l.keep = true
	key(KEY_TAB)
	await s._wait(1.5)
	over(Vector3(-4, 16, 6.8))
	await s._wait(2.5)
	if "idle" in want:
		await shot("01_idle_line")
		over(Vector3(2, -4, 0.5))
		await s._wait(0.4)
		await shot("02_idle_hall")
	if "build" in want:
		mv.world
		b.queue.append({"item": "a_bl_squad", "progress": 0.55})
		l.wait = []
		for i in 6:
			l.wait.append({"d": "a_blackline", "sq": 90, "hp": 1.0})
		l.wp = 0
		over(Vector3(-6, 15, 6.8))
		await s._wait(0.6)
		await shot("03_building_robots")
		over(Vector3(-25, 16, 6.8))
		await s._wait(0.4)
		await shot("04_waiting")
		mv.world
		b.queue[0] = {"item": "a_mastodon", "progress": 0.7}
		over(Vector3(-34, 17, 0.5))
		await s._wait(0.5)
		await shot("05_mastodon")
		mv.world
		b.queue.clear()
	if "ore" in want:
		mv.world
		var un = w.factions[0].get("unlimited")
		w.factions[0].erase("unlimited")
		l.ore = 0
		l.wp = 5
		over(Vector3(-56, 6, 0.5))
		await s._wait(0.5)
		await shot("06_out_of_ore")
		mv.world
		l.ore = 420
		await s._wait(0.6)
		over(Vector3(-70, 6, 1.0))
		await s._wait(0.4)
		await shot("07_ore")
		w.factions[0]["unlimited"] = un
	if "ship" in want:
		mv.world
		l.roof = {"ph": "open", "t": w.tick, "new": true}
		over(Vector3(-2, 0, 7.0))
		await s._wait(1.2)
		await shot("08_ship_rising")
		await s._wait(4.0)
		await shot("09_ship_out")
		mv.world
		var sh = null
		for e in w.entities.values():
			if String(e.def) == "a_bl_dropship":
				sh = e
		if sh != null:
			mv.issue({"type": "bl_drop", "unit_ids": [int(sh.id)], "how": "home"})
			for i in 60:
				await s._wait(0.5)
				mv.world
				if l.ship != null and l.roof.is_empty():
					break
			await s._wait(0.4)
			await shot("10_ship_home")
	if "tower" in want:
		mv.world
		var t: Dictionary = w.entities[w.spawn_building("a_bl_racktower", 0, SimWorld.Blackline14.Base14.tower_spot(w, b), true)]
		l.tower = int(t.id)
		while l.racks.size() < 48 + 77:
			l.racks.append({"d": "a_blackline", "sq": 1, "hp": 1.0})
		mv.center_camera_on(t.pos)
		await s._wait(1.0)
		over(Vector3(0, 0, 8), int(t.id))
		await s._wait(1.5)
		await shot("11_tower")
		mv.center_camera_on(b.pos)
	if "zoom" in want:
		for z in [2.0, 0.6]:
			mv.camera.set_zoom_level(z)
			await s._wait(0.3)
			over(Vector3(-4, 16, 6.8))
			await s._wait(0.5)
			await shot("12_zoom_%d" % int(z * 10))
		mv.camera.set_zoom_level(1.0)
		await s._wait(0.3)
		over(Vector3(-4, 10, 6.8))
		for i in 5:
			wheel(true, true)
		await s._wait(0.5)
		await shot("13_bigger")
		for i in 5:
			wheel(false, true)
	if "face" in want:
		for f in [1, 2, 3, 0]:
			mv.world
			mv.set_view_facing(f)
			mv.center_camera_on(b.pos)
			await s._wait(0.4)
			over(Vector3(-6, 0, 6.8))
			await s._wait(2.5)
			over(Vector3(-6, 0, 6.8))
			await s._wait(0.4)
			await shot("14_side_%d" % f)
	if "hurt" in want:
		mv.world
		b.hp = float(b.max_hp) * 0.25
		over(Vector3(0, 8, 6.8))
		await s._wait(0.6)
		await shot("15_damaged")
		mv.world
		b.hp = b.max_hp
	if "strip" in want:
		for i in 12:
			over(Vector3(-60 + i * 6.2, 9 - i, 4.0))
			await s._wait(0.3)
			await shot("strip_%02d" % i)
	if "robots" in want:      # the line filled at several moments, close up
		mv.camera.set_zoom_level(2.0)
		for i in 6:
			mv.world
			b.queue.clear()
			b.queue.append({"item": "a_bl_squad", "progress": 0.15 + i * 0.15})
			await s._wait(0.2)
			over(Vector3(6 - i * 3, 14, 6.8))
			await s._wait(0.3)
			await shot("16_robots_%d" % i)
		mv.world
		b.queue.clear()
		mv.camera.set_zoom_level(1.0)
	if "lift" in want:      # the dropship going up, picture by picture
		mv.world
		l.roof = {"ph": "open", "t": w.tick, "new": true}
		over(Vector3(-2, 0, 7.0))
		for i in 10:
			await s._wait(0.18)
			await shot("17_lift_%02d" % i)
		await s._wait(3.0)
	if "night" in want:
		mv.fac_atmo7.set_time_of_day("night")
		over(Vector3(-4, 14, 6.8))
		await s._wait(4.0)
		await shot("18_night")
		mv.fac_atmo7.set_time_of_day("day")
		await s._wait(4.0)
	if "keys" in want:
		over(Vector3(-4, 14, 6.8))
		await s._wait(0.4)
		var was: bool = see.on
		mv.select_ids([int(b.id)])
		await s._wait(0.8)
		var has_tab: bool = see.hud._hotkeys.has("TAB")
		key(KEY_TAB)
		await s._wait(0.4)
		await shot("19_card_tab")
		print("SEE14 keys card has TAB=%s mode kept=%s" % [has_tab, see.on == was])
		if see.on != was:
			key(KEY_F6)
		key(KEY_F6)
		await s._wait(0.4)
		print("SEE14 keys F6 with card open closes=%s open=%.2f" % [not see.on, see.open])
		key(KEY_F6)
		mv.select_ids([])
		await s._wait(0.4)
		var z0: float = mv.camera.zoom.x
		var r0: float = see.radius
		wheel(true, true)
		await s._wait(0.3)
		print("SEE14 keys shift+wheel radius %.0f>%.0f zoom kept=%s" % [r0, see.radius, is_equal_approx(z0, mv.camera.zoom.x)])
		wheel(false, true)
		r0 = see.radius
		wheel(true, false)
		await s._wait(0.6)
		print("SEE14 keys plain wheel zoom %.2f>%.2f radius kept=%s" % [z0, mv.camera.zoom.x, r0 == see.radius])
		wheel(false, false)
		await s._wait(0.6)
		mv.camera.set_zoom_level(1.0)
	if "tabs" in want:      # a card with tabs keeps TAB (its tab button is bound as cardbar8.gd does it)
		var bt := Button.new()
		see.hud.add_child(bt)
		var hits := [0]
		bt.pressed.connect(func(): hits[0] += 1)
		see.hud._register_hotkey("Tab", bt)
		var o0: bool = see.on
		key(KEY_TAB)
		await s.main.get_tree().process_frame
		print("SEE14 tabs TAB with a tab card: button pressed %d, mode kept=%s" % [hits[0], see.on == o0])
		see.hud._hotkeys.erase("TAB")
		key(KEY_TAB)
		print("SEE14 tabs TAB without one: mode toggled=%s" % (see.on != o0))
		key(KEY_TAB)
		bt.queue_free()
		await s._wait(0.5)
	if "mist" in want:      # the same standing picture: circle here, circle further on, no circle
		mv.paused = true
		await s._wait(0.5)
		over(Vector3(-4, 0, 6.8))
		await s._wait(0.8)
		await shot("25_mist_a")
		print("SEE14 mist circle a %s r %.1f" % [s.main.get_viewport().get_canvas_transform() * see._at, see._r])
		move(see._mouse + Vector2(150, 40))
		await s._wait(0.8)
		await shot("25_mist_b")
		print("SEE14 mist circle b %s r %.1f" % [s.main.get_viewport().get_canvas_transform() * see._at, see._r])
		key(KEY_F6)
		await s._wait(0.8)
		await shot("25_mist_off")
		key(KEY_F6)
		mv.paused = false
		await s._wait(0.4)
	if "other" in want:      # my other buildings and the same building in enemy hands stay shut
		mv.world
		var o := {}
		for e in w.entities.values():
			if e.has("built") and int(e.owner) == 0 and String(e.def) == "a_barracks":
				o = e
		if not o.is_empty():
			mv.center_camera_on(o.pos)
			await s._wait(0.4)
			move(s.main.get_viewport().get_canvas_transform() * ViewUtil.iso(o.pos))
			await s._wait(0.5)
			await shot("20_my_barracks")
		mv.center_camera_on(b.pos)
		mv.world
		for i in 4:      # four of my soldiers see it, so the fog does not hide it
			s._put("a_blackline", Vector2(b.pos) + Vector2(9 - i * 6, 9))
		b.owner = 1
		await s._wait(0.5)
		over(Vector3(-4, 14, 6.8))
		await s._wait(0.8)
		await shot("21_enemy_owned")
		mv.world
		b.owner = 0
		await s._wait(0.5)
	if "hitch" in want:      # longest single frame while the circle opens for the first time on each side
		for f0 in 12:
			var f := f0 % 4
			if (f0 / 4 == 0) == see.on:      # the first four turns with the mode off, to compare
				key(KEY_F6)
			mv.world
			mv.set_view_facing(f)
			mv.center_camera_on(b.pos)
			move(Vector2(4, 300))
			await s._wait(1.0)
			over(Vector3(-6, 0, 6.8))
			var worst := 0
			var t := Time.get_ticks_usec()
			for i in 150:
				await s.main.get_tree().process_frame
				worst = maxi(worst, Time.get_ticks_usec() - t)
				t = Time.get_ticks_usec()
			print("SEE14 hitch %02d mode %s side %d worst frame %.1f ms, open=%.2f" % [f0, "on" if see.on else "off", f, worst / 1000.0, see.open])
		mv.set_view_facing(0)
		mv.center_camera_on(b.pos)
	if "cost" in want:      # on and off in turn, so that other work on the machine hits both the same
		if see.on:
			key(KEY_F6)
		for i in 16:
			key(KEY_F6)
			await s._wait(0.6)
			over(Vector3(-4, 12, 6.8))
			await s._wait(0.3)
			await fps("on " if see.on else "off")
		if not see.on:
			key(KEY_F6)
	if "stage" in want:      # being built, then a ruin: no inside. Last, because the building is gone afterwards.
		if not see.on:
			key(KEY_F6)
		mv.world
		b.built = false
		b.progress = 0.6
		over(Vector3(-4, 14, 6.8))
		await s._wait(0.8)
		await shot("22_under_construction")
		mv.world
		b.built = true
		await s._wait(0.8)
		over(Vector3(-4, 14, 6.8))
		await s._wait(0.4)
		mv.world
		w.destroy(int(b.id), "test", 1)
		await s._wait(1.5)
		await shot("23_ruin")
