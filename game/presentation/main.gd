extends Node
## App root (owner: agent E / hud-menus). Main menu -> match (MatchView + HUD) -> pause / end screen.
## Build UI in code; keep .tscn files minimal. Contract: docs/CONTRACTS.md section 7.
##
## Command line (after `--`):
##   --autostart [--autostart-seed=N]    skip the menu and start the default match
##   --autostart-factions=human_b,machine[,human_a]   (G3a) one side per faction, side 0 = you
##   --autostart-teams=0,1,1             (G3a) team per side;  --autostart-victory=territory
##   --autostart-map=industrial_heartland_m   (G3b) map id (alias --map=<id>)
##   --autostart-stages=7,8,9            (G3b) stage per side (adds AI sides if there are more stages)
##   --autostart-advancement=free|standard|simulation   (G3b)
##   --autostart-options=languages,ecology   (G12) match options switched on (with --autostart)
##   --player-ai                         (with --autostart) the AI plays side 0 too (demo)
##   --autoshot=ABS.png --autoshot-delay=4   save the viewport after N seconds, then quit (KEEP)
##   --debug-end=win|lose                force the end screen (debug)
##   --debug-select=engineers|barracks|hq   select entities / add a barracks (debug)
##   --debug-pause                       open the pause menu (debug)
##   --debug-menu-howto                  open the How to Play panel (debug)
##   --debug-scenario-writer[=objectives]   (G12) open Scenarios, then the scenario writer with a sample (debug)
##   --editor [--editor-open=user://maps/x.rtsmap]   (G4e) open the map editor directly
##   --editor-demo=ABS_DIR               (G4e) scripted editor tour: one screenshot per tab, then quit
##   --tutorial                          (G5 ED5) start the tutorial match (content/scenarios/tutorial.rtsmap)
##   --load=<path>                       (G6 ED6) open a SaveSystem save (user:// or absolute) in the match view
##   --load-options=network13            (G13 D1) with --load: switch the bunker network on for an old save (Network13.adopt)
##                                       (with --speed=N; replays / doctrine demos start from a real save)

const MatchViewScript = preload("res://presentation/match_view.gd")
const HudScript = preload("res://presentation/hud/hud.gd")
const HT = preload("res://presentation/hud/hud_theme.gd")
const ScaledLayer = preload("res://presentation/hud/scaled_layer.gd")
const MainMenuScript = preload("res://presentation/menu/main_menu.gd")
const PauseMenuScript = preload("res://presentation/menu/pause_menu.gd")
const EndScreenScript = preload("res://presentation/menu/end_screen.gd")
const ScenarioMenu = preload("res://presentation/menu/scenario_menu.gd")   # G12 slice 9: scenario creator screen, local records
const REPLAY_PATH := "user://replays/last.rep"   # G12 slice 9: the last recorded match
const G3 = preload("res://presentation/hud/g3_faction.gd")
const G3Score = preload("res://presentation/hud/g3_score.gd")
const MapEditorScene = preload("res://presentation/editor/editor_scene.gd")
const TutorialPrompt = preload("res://presentation/editor/tutorial_prompt.gd")   # G5 (ED5)
const MapIO = preload("res://sim/map_io.gd")
const TUTORIAL_PATH := "res://content/scenarios/tutorial.rtsmap"
const SAVE_SYSTEM := "res://sim/save_system.gd"
const QUICK_SAVE := "user://saves/quick.sav"
const Understrike11 = preload("res://sim/systems/understrike11.gd")  # G11.1: bunker systems
const Practice12 = preload("res://sim/systems/practice12.gd")       # G12: Tunnel Fleet practice setup

var match_view: Node = null
var hud: Node = null
var _menu_layer: Node = null
var _menu: Control = null
var _overlay_layer: Node = null
var _pause: Control = null
var _end: Control = null
var _end_shown: bool = false
var _end_dismissed: bool = false
var _prev_paused: bool = false
var _ui_scale: float = 1.0
var _esc_had_state: bool = false
var _end_check_acc: float = 0.0
var _args: Dictionary = {}
var _editor: Node = null          # G4e map editor (ED1); kept alive (hidden) during a test play
var _editor_test := false
signal booted   # G5 (ED5 polish: first-launch playtest flake): first screen drawn, input is live
var boot_ready := false           # set with `booted`; playtests wait on it instead of a fixed sleep
var tutorial_prompt: Node = null  # G5 (ED5): step prompts over a match whose map has tutorial steps


func _exit_tree() -> void:   # B-101: quit or scene change waits for the hi-def builds running on the worker pool
	preload("res://presentation/art/art_catalog.gd").hd_flush()


func _ready() -> void:
	_parse_args()
	preload("res://presentation/menu/settings.gd").apply_graphics()   # G5 (UI5b): window / vsync / frame cap
	_overlay_layer = ScaledLayer.new()
	_overlay_layer.layer = 30
	add_child(_overlay_layer)
	_overlay_layer.root.theme = HT.make_theme()
	_menu_layer = ScaledLayer.new()
	_menu_layer.layer = 20
	add_child(_menu_layer)
	_menu_layer.root.theme = HT.make_theme()
	if _args.has("autostart"):
		var cfg := SimWorld.default_config()
		if _args.has("autostart-seed"):
			cfg.seed = int(_args["autostart-seed"])
		_apply_autostart_g3(cfg)
		if _args.has("player-ai"):
			# Debug/demo: the AI also plays the player's side (rendered AI-vs-AI match).
			cfg.sides[0].ai = true
		start_match(cfg)
		if _args.has("speed") and match_view != null:
			match_view.speed = clampf(float(_args["speed"]), 0.25, 12.0)  # demo/debug only
	elif _args.has("load"):
		var lmsg := load_from(String(_args["load"]))
		if lmsg != "":
			push_warning("--load: " + lmsg)
			show_menu()
		elif _args.has("speed") and match_view != null:
			match_view.speed = clampf(float(_args["speed"]), 0.25, 12.0)  # demo/debug only
	elif _args.has("tutorial"):
		if not start_tutorial():
			show_menu()
	elif _args.has("editor") or _args.has("editor-demo"):
		open_editor()
		if _args.has("editor-open"):
			_editor.open_path(String(_args["editor-open"]))
		if _args.has("editor-demo"):
			var demo = load("res://presentation/editor/editor_demo.gd").new()
			demo.editor = _editor
			demo.shot_dir = String(_args["editor-demo"])
			add_child(demo)
	else:
		show_menu()
	_setup_debug()
	_mark_booted()
	_setup_autoshot()
	if _args.has("ui-playtest"):
		# UI-01 playtest: synthetic input events through the real viewport (tools/ui_playtest.gd).
		var pt = load("res://tools/ui_playtest.gd").new()
		pt.main = self
		pt.shot_dir = String(_args["ui-playtest"])
		pt.faction = String(_args.get("ui-playtest-faction", ""))  # G3a: human_b | machine
		pt.stages_flow = _args.has("ui-playtest-stages")  # G3b: map + stage pick, research, gates
		add_child(pt)


## G3a debug: --autostart-factions / --autostart-teams / --autostart-victory.
func _apply_autostart_g3(cfg: Dictionary) -> void:
	if _args.has("autostart-factions"):
		var facs: PackedStringArray = String(_args["autostart-factions"]).split(",", false)
		var proto: Dictionary = cfg.sides[0]
		var sides: Array = []
		for i in facs.size():
			var s: Dictionary = proto.duplicate(true)
			s.faction = facs[i]
			s.ai = i != 0
			s.team = i
			s.name = "You" if i == 0 else "%s AI" % String(Content.faction(facs[i]).get("name", facs[i])).get_slice(" ", 0)
			sides.append(s)
		cfg.sides = sides
	if _args.has("autostart-teams"):
		var ts: PackedStringArray = String(_args["autostart-teams"]).split(",", false)
		for i in mini(ts.size(), cfg.sides.size()):
			cfg.sides[i].team = int(ts[i])
	if _args.has("autostart-victory"):
		cfg.victory = String(_args["autostart-victory"])
	# G3b (UI4): map, per-side stages, advancement rules
	var map_id := String(_args.get("autostart-map", _args.get("map", "")))
	if map_id != "":
		cfg.map = map_id
		cfg.dev_map = true  # G7 (LPMAP7-2 CR): --autostart is a dev/bench path; it may start mode-only maps (menus never can)
	if _args.has("autostart-stages"):
		var st: PackedStringArray = String(_args["autostart-stages"]).split(",", false)
		while cfg.sides.size() < st.size():
			var extra: Dictionary = (cfg.sides[cfg.sides.size() - 1] as Dictionary).duplicate(true)
			extra.ai = true
			extra.team = cfg.sides.size()
			extra.name = "AI (%d)" % (cfg.sides.size() + 1)
			cfg.sides.append(extra)
		for i in mini(st.size(), cfg.sides.size()):
			cfg.sides[i].stage = int(st[i])
	if _args.has("autostart-advancement"):
		cfg.advancement = String(_args["autostart-advancement"])
	if _args.has("autostart-options"):   # G12 close-out: switch match options on for a dev start, e.g. languages,ecology,land
		for k in String(_args["autostart-options"]).split(",", false):
			cfg[k] = true
	if _args.has("autostart-unlimited"):   # G12 owner test start: side 0 never runs short (the map editor's "Unlimited" player)
		cfg.sides[0].unlimited = true


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		var s: String = a
		if s.begins_with("--"):
			s = s.substr(2)
		var eq := s.find("=")
		if eq >= 0:
			_args[s.substr(0, eq)] = s.substr(eq + 1)
		else:
			_args[s] = "1"


# ------------------------------------------------------------------ flow
func show_menu() -> void:
	_teardown_match()
	_clear_overlays()
	if _editor != null and _editor_test:
		# G4e: leaving a test play (pause menu / end screen "Main menu") goes back to the editor
		_editor_test = false
		_editor.set_active(true)
		_menu_layer.visible = false
		return
	if _menu != null:
		_menu.queue_free()
	_menu = MainMenuScript.new()
	_menu_layer.root.add_child(_menu)
	_menu.set_save_system_available(_save_system() != null)
	_menu.set_scale_index(_ui_scale)
	_menu.start_requested.connect(_on_menu_start)
	_menu.load_requested.connect(_on_load_requested)
	_menu.quit_requested.connect(func(): get_tree().quit())
	_menu.ui_scale_changed.connect(_set_ui_scale)
	if _menu.has_signal("editor_requested"):
		_menu.editor_requested.connect(open_editor)
	if _menu.has_signal("replay_requested"):   # G12 slice 9: Scenarios screen, "Watch last replay"
		_menu.replay_requested.connect(func(path):
			var why := watch_replay(path)
			if why != "" and _menu != null:
				_menu.show_error(why))
	if _menu.has_signal("tutorial_requested"):   # G5 (ED5): main menu "Tutorial" (CR to ORCH for the button)
		_menu.tutorial_requested.connect(_on_menu_tutorial)
	_menu_layer.visible = true


# ------------------------------------------------------------------ G4e map editor (ED1)
func open_editor() -> void:
	_teardown_match()
	_clear_overlays()
	if _menu != null:
		_menu.queue_free()
		_menu = null
	_menu_layer.visible = false
	if _editor != null:
		_editor.queue_free()
	_editor = MapEditorScene.new()
	_editor.ui_scale = _ui_scale
	add_child(_editor)
	_editor.exit_requested.connect(_close_editor)
	_editor.test_play_requested.connect(_editor_test_play)
	_editor_test = false


func _close_editor() -> void:
	if _editor != null:
		_editor.queue_free()
		_editor = null
	_editor_test = false
	show_menu()


## Test Play (hook for ED2): start cfg, hide the editor, come back to it when the match is left.
func _editor_test_play(cfg: Dictionary) -> void:
	if _editor == null:
		return
	if start_match(cfg):
		_editor.set_active(false)
		_editor_test = true
	else:
		_editor.status("Test Play could not start the match (see the debugger output).", HT.RED)


# ------------------------------------------------------------------ G5 tutorial (ED5)
## Match config of the tutorial scenario (side 0 = the player, side 1 inert). {error} if unreadable.
static func tutorial_config() -> Dictionary:
	var c := MapIO.config_for(TUTORIAL_PATH)
	if c.has("error"):
		return c
	for s in c.sides:
		s.ai = false
	return c


func start_tutorial() -> bool:
	var c := tutorial_config()
	if c.has("error"):
		push_warning("tutorial: " + String(c.error))
		return false
	return start_match(c)


func _on_menu_tutorial() -> void:
	if not start_tutorial() and _menu != null:
		_menu.show_error("The tutorial could not be started. See the debugger output.")


func _on_menu_start(cfg: Dictionary) -> void:
	if not start_match(cfg) and _menu != null:
		_menu.show_error("The match could not be created. See the debugger output.")


## Starts a fresh match from a config. Returns false if the config is invalid.
func start_match(cfg: Dictionary) -> bool:
	var reason := SimWorld.validate_config(cfg)
	if reason != "":
		push_warning("start_match: " + reason)
		return false
	var w := SimWorld.new_match(cfg)
	if w == null:
		return false
	SimWorld.Replay12.start(w, 2400)   # G12: every new match is recorded; the last one is kept (user://replays/last.rep)
	_begin_world(w)
	return true


## G12 slice 9: reruns a recorded match for viewing. Orders are not taken while it plays.
func watch_replay(path: String) -> String:
	var rec: Dictionary = SimWorld.Replay12.load_file(path)
	if rec.is_empty():
		return "There is no replay to watch."
	var why: String = SimWorld.Replay12.check(rec)
	if why != "":
		return why
	var w := SimWorld.new_match((rec.header.cfg as Dictionary).duplicate(true))
	if w == null:
		return "The replay's match could not be created."
	w.play12 = SimWorld.Replay12.player(rec)
	_begin_world(w)
	return ""


## G12: closes the recording of the match on screen and keeps it as the last replay. A replay being watched, a
## loaded save and a match that never ran are not written.
func _save_replay(w: SimWorld) -> void:
	if w == null or w.rec12 == null or w.play12 != null or w.tick < SimWorld.TICK_RATE:
		return
	var rec: Dictionary = SimWorld.Replay12.finish(w)
	SimWorld.Replay12.save(rec, REPLAY_PATH)
	w.rec12 = null


## G12: a finished scenario goes into the local records file if it is the best so far.
func _record_scenario(w: SimWorld, pf: int) -> void:
	if not SimWorld.Scenario12.on(w) or w.play12 != null or String(w.sys_state.scn12.result) == "":
		return
	var d: Dictionary = w.cfg.scenario
	ScenarioMenu.record_result(ScenarioMenu.RECORDS_PATH, String(d.id), String((d.get("difficulty", {}) as Dictionary).get("preset", "normal")),
		int(w.sys_state.scn12.score), String(w.sys_state.scn12.result) == "won", int(d.get("seed", 0)), int(w.tick / SimWorld.TICK_RATE))


func _begin_world(w: SimWorld) -> void:
	_teardown_match()
	_clear_overlays()
	_end_shown = false
	_end_dismissed = false
	match_view = MatchViewScript.new()
	match_view.world = w
	add_child(match_view)
	hud = HudScript.new()
	add_child(hud)
	hud.setup(match_view, _ui_scale)
	hud.menu_requested.connect(open_pause)
	preload("res://presentation/hud/world12_view.gd").attach(match_view, hud)   # G12 close-out: barks, intercepts, ecology map (only when those options are on)
	preload("res://presentation/view/tunnel_holo13.gd").attach(match_view, hud)   # G13: the tunnel map, a hologram that is off until the player asks for it (only when the network is on)
	preload("res://presentation/view/rail_surface13.gd").attach(match_view, hud)   # G13 slice 4: the freight lift's hatch on the surface map (only with rail on)
	preload("res://presentation/view/air_surface13.gd").attach(match_view, hud)   # G13 slice 5: portals, pads and aircraft on the surface map (only with the air wing on)
	preload("res://presentation/view/blackline14_view.gd").attach(match_view)   # G14 Blackline effects (draws nothing without Blackline units)
	preload("res://presentation/view/see_inside14.gd").attach(match_view, hud)   # G14: TAB = see inside the Blackline building
	if (_args.has("understrike-practice") or _args.has("tunnel-fleet")) and not bool(w.cfg.get("practice13", false)):   # G11.1: PLAY_G11_1.bat practice skirmish (three-floor bunker)
		_setup_understrike_practice(w)
	if _args.has("tunnel-fleet"):   # G12: PLAY_G12_1.bat (borers to build, two parked, the Counter-Ghost corps on show)
		_setup_tunnel_fleet(w)
	if TutorialPrompt.has_steps(w):
		tutorial_prompt = TutorialPrompt.new()
		add_child(tutorial_prompt)
		tutorial_prompt.setup(match_view, _ui_scale)
	if _menu != null:
		_menu.queue_free()
		_menu = null
	_menu_layer.visible = false


func _teardown_match() -> void:
	if match_view != null and match_view.world != null:
		_save_replay(match_view.world)   # G12: leaving a match mid-way still keeps what was played
	if tutorial_prompt != null:
		tutorial_prompt.queue_free()
		tutorial_prompt = null
	if hud != null:
		hud.queue_free()
		hud = null
	if match_view != null:
		var old_switch = match_view.get("under_switch")   # B-017: it is a sibling of the match view under Main, so it is freed here
		if old_switch != null and is_instance_valid(old_switch):
			old_switch.queue_free()
			match_view.set("under_switch", null)
		match_view.queue_free()
		match_view = null


func _clear_overlays() -> void:
	if _pause != null:
		_pause.queue_free()
		_pause = null
	if _end != null:
		_end.queue_free()
		_end = null


func _set_ui_scale(s: float) -> void:
	_ui_scale = s
	_overlay_layer.set_ui_scale(s)
	_menu_layer.set_ui_scale(s)
	if hud != null:
		hud.set_ui_scale(s)
	if tutorial_prompt != null and tutorial_prompt.layer != null:
		tutorial_prompt.layer.set_ui_scale(s)


# ------------------------------------------------------------------ pause
func open_pause() -> void:
	if match_view == null or _pause != null or _end != null:
		return
	_prev_paused = bool(match_view.get("paused"))
	match_view.set("paused", true)
	if hud != null:
		hud.suppress_banner = true
	_pause = PauseMenuScript.new()
	_pause.editor_test = _editor_test and _editor != null
	_overlay_layer.root.add_child(_pause)
	_pause.set_save_system_available(_save_system() != null)
	_pause.set_scale_index(_ui_scale)
	_pause.resume_requested.connect(close_pause)
	_pause.save_requested.connect(_on_save_requested)
	_pause.load_requested.connect(_on_load_requested)
	_pause.menu_requested.connect(show_menu)
	_pause.ui_scale_changed.connect(_set_ui_scale)


func close_pause() -> void:
	if _pause != null:
		_pause.queue_free()
		_pause = null
	if hud != null:
		hud.suppress_banner = false
	if match_view != null:
		match_view.set("paused", _prev_paused)


# ------------------------------------------------------------------ save / load
func _save_system() -> Variant:
	if ResourceLoader.exists(SAVE_SYSTEM):
		return load(SAVE_SYSTEM)
	return null


func _on_save_requested(path: String) -> void:
	var msg := save_to(path)
	if _pause != null:
		_pause.set_status("Saved." if msg == "" else "Save failed: " + msg, msg == "")


## Returns "" on success, else a reason.
func save_to(path: String) -> String:
	var S = _save_system()
	if S == null:
		return "Save system pending."
	if match_view == null:
		return "No match running."
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var r = S.save(match_view.world, path)
	return String(r) if r != null else ""


func _on_load_requested(path: String) -> void:
	var msg := load_from(path)
	if msg != "":
		if _pause != null:
			_pause.set_status("Load failed: " + msg, false)
		elif _menu != null:
			_menu.show_error("Load failed: " + msg)


## Returns "" on success, else a reason. Rebuilds the MatchView around the loaded world.
func load_from(path: String) -> String:
	var S = _save_system()
	if S == null:
		return "Save system pending."
	if not FileAccess.file_exists(path):
		return "No save file at %s." % path
	var w = S.load(path)
	if w == null or not (w is SimWorld):
		return "The save file is missing, corrupt or from an unsupported version."
	if _args.has("load-options") and String(_args["load-options"]).split(",", false).has("network13"):
		SimWorld.Network13.adopt(w)   # G13 (D1, U3-35): an old save joins the bunker network only by this explicit option
	_begin_world(w)
	return ""


# ------------------------------------------------------------------ end of match
func _process(delta: float) -> void:
	if match_view == null or _end_shown:
		return
	_end_check_acc += delta
	if _end_check_acc < 0.25:
		return
	_end_check_acc = 0.0
	if match_view.has_method("sim_busy") and match_view.sim_busy():
		return   # G4 THREAD CR 1462: never read the world while a worker step is in flight
	var w := match_view.get("world") as SimWorld
	if w != null and bool(w.match_state.get("ended", false)):
		var pf := int(match_view.get("player_fid"))
		_show_end(bool(G3Score.end_info(w, pf).won), w)


func _show_end(won: bool, w: SimWorld) -> void:
	_end_shown = true
	if _end != null:
		_end.queue_free()
	var pf := int(match_view.get("player_fid"))
	var st: Dictionary = w.factions[pf].stats if w.factions.has(pf) else {}
	var info: Dictionary = G3Score.end_info(w, pf)
	_save_replay(w)          # G12: keep this match as the last replay
	_record_scenario(w, pf)  # G12: local scenario records
	_end = EndScreenScript.new()
	_overlay_layer.root.add_child(_end)
	_end.setup({
		"won": won, "clock": HT.clock_text(w.tick),
		"trained": int(st.get("trained", 0)), "built": int(st.get("built", 0)),
		"lost": int(st.get("lost", 0)), "killed": int(st.get("killed", 0)),
		"subtitle": String(info.subtitle) if bool(w.match_state.get("ended", false)) else ("Debug end screen."),
		"teams": info.teams,
		"report": SimWorld.Aar12.report(w, pf),   # G12: after-action report (soldier roll, the fallen, missions)
	})
	_end.continue_requested.connect(_on_end_continue)
	_end.menu_requested.connect(show_menu)


func _on_end_continue() -> void:
	if _end != null:
		_end.queue_free()
		_end = null
	_end_dismissed = true


# ------------------------------------------------------------------ input
func _placing() -> bool:
	if match_view == null:
		return false
	if match_view.has_method("is_placing"):
		return bool(match_view.is_placing())
	for p in ["placing", "placement_def", "placing_def", "build_def"]:
		var v = match_view.get(p)
		if v != null and (typeof(v) != TYPE_STRING or v != "") and (typeof(v) != TYPE_BOOL or v):
			return true
	return false


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _pause != null:
			close_pause()
			get_viewport().set_input_as_handled()
			return
		# Remember whether Esc has a job in the match itself (cancel placement / deselect).
		var sel = match_view.get("selection") if match_view != null else null
		_esc_had_state = _placing() or (sel != null and not sel.is_empty())


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if match_view == null:
		return
	match event.keycode:
		KEY_ESCAPE:
			if _end == null and not _esc_had_state:
				open_pause()
		KEY_F5:
			var msg := save_to(QUICK_SAVE)
			_notify("Quick-saved." if msg == "" else "Quick-save failed: " + msg, HT.GREEN if msg == "" else HT.RED)
		KEY_F9:
			var msg2 := load_from(QUICK_SAVE)
			if msg2 != "":
				_notify("Quick-load failed: " + msg2, HT.RED)
			else:
				_notify("Quick-loaded.", HT.GREEN)


func _notify(text: String, color: Color) -> void:
	if hud != null and hud.has_method("notify"):
		hud.notify(text, color)


## G11.1 (--understrike-practice): a finished bunker entrance beside the player's HQ with a three-floor practice
## bunker (Understrike11.setup_practice). Human A Stage 8+ only; other matches are untouched.
func _setup_understrike_practice(w: SimWorld) -> void:
	var pf := int(match_view.get("player_fid"))
	var hq_def := G3.role_def(w, pf, "hq")
	var hqs := w.buildings_of(pf, hq_def)
	if hqs.is_empty() or not w.buildings_of(pf, Understrike11.ENTRANCE).is_empty():
		return
	var hq: Dictionary = hqs[0]
	for off in [Vector2i(9, 3), Vector2i(-7, 6), Vector2i(6, -7), Vector2i(-6, -6), Vector2i(10, -2)]:
		var cell: Vector2i = hq.cell + off
		if not w.in_bounds(cell) or not w.in_bounds(cell + Vector2i(3, 3)):
			continue
		var bid := w.spawn_building(Understrike11.ENTRANCE, pf, cell, true)
		if bid >= 0:
			Understrike11.setup_practice(w, w.entities[bid])
		return


## G12 (--tunnel-fleet, PLAY-01): on top of the practice bunker, the player is at Stage 10 with the resources to
## build every borer in the B1 workshop; a works borer and a pick-the-site borer are already parked on B3; and one of
## every Counter-Ghost unit and building and every G12 catalog unit stands beside the base so the art can be looked at.
func _setup_tunnel_fleet(w: SimWorld) -> void:
	var pf := int(match_view.get("player_fid"))
	var bunkers := w.buildings_of(pf, Understrike11.ENTRANCE)
	if bunkers.is_empty():
		return
	var show_b: Array = []
	var show_u: Array = []
	for id in Content.ids("buildings"):
		if String(id).begins_with("a_cg_"):
			show_b.append(String(id))
	for id in Content.ids("units"):
		if String(id).begins_with("a_cg_") or bool(Content.unit(id).get("g12", false)):   # + the 26 G12 catalog units
			show_u.append(String(id))
	if _args.has("show-own"):   # G12 owner test start: only the player's own faction, plus its G12 timber and farm kit
		var pfac := String(w.factions[pf].faction_def)
		show_u = show_u.filter(func(u): return String(Content.unit(u).get("faction", "")) == pfac)
		for id in Content.ids("buildings"):
			var bd: Dictionary = Content.building(id)
			var k := String(id)
			if String(bd.get("faction", "")) == pfac and not show_b.has(k) and (k.contains("timber") or k.contains("sawmill") or k.contains("cutters") or k.contains("farm") or k.contains("greenhouse") or k.contains("container_lab") or k.contains("grow_tower")):
				show_b.append(k)
		for id in Content.ids("units"):
			var k := String(id)
			if String(Content.unit(id).get("faction", "")) == pfac and not show_u.has(k) and (k.contains("timber") or k.contains("skidder") or k.contains("log_truck")):
				show_u.append(k)
	show_b.sort()
	show_u.sort()
	var placed: Dictionary = Practice12.setup(w, pf, bunkers[0], show_b, show_u, G3.role_def(w, pf, "power"))
	for fault in Practice12.placement_errors(w):
		push_warning("PLACEMENT: " + String(fault))
	if not (placed.skipped as Array).is_empty():
		push_warning("PLACEMENT: no clear ground for %s" % str(placed.skipped))


# ------------------------------------------------------------------ debug + autoshot
func _setup_debug() -> void:
	if _args.has("debug-menu-howto") and _menu != null:
		_menu._toggle_howto()
	if _args.has("debug-scenario-writer") and _menu != null and _menu.has_method("open_scenarios"):   # G12 close-out: the scenario writer screen (screenshot evidence)
		_menu.open_scenarios()
		var sw = _menu.get_node_or_null("ScenarioMenu")
		if sw != null and sw.has_method("debug_open_writer"):
			sw.debug_open_writer(String(_args["debug-scenario-writer"]))
	if match_view == null:
		return
	if _args.has("debug-select"):
		_debug_select(String(_args["debug-select"]))
	if _args.has("debug-pause"):
		await get_tree().create_timer(1.5).timeout
		open_pause()
	if _args.has("debug-end"):
		await get_tree().create_timer(1.5).timeout
		if match_view != null:
			_show_end(String(_args["debug-end"]) == "win", match_view.world)


func _debug_select(what: String) -> void:
	await get_tree().create_timer(0.6).timeout
	if match_view == null:
		return
	var w: SimWorld = match_view.world
	var pf := int(match_view.get("player_fid"))
	var ids: Array = []
	if what.begins_with("bl14"):   # G14: Blackline picture check and the practice camera
		var bl14_run = load("res://presentation/debug/bl14_shots.gd").new()
		await bl14_run.run(self, match_view, what)
		return
	# G3a: role-based (no def names): builders = can_build units, barracks/hq = faction roles
	var hq_def := G3.role_def(w, pf, "hq")
	if what.begins_with("look:"):   # G12 owner test start: --debug-select=look:<building def> puts the camera on the player's first one
		for b in w.buildings_of(pf, what.substr(5)):
			match_view.center_camera_on(Vector2(b.pos))
			break
		return
	if what == "engineers":
		for u in w.units_of(pf):
			if bool(Content.unit(String(u.def)).get("can_build", false)):
				ids.append(int(u.id))
	elif what == "town12":
		# G12 playtest evidence (use with --map=proc_city_m): a squad walks into a town house, a depot beside it is a
		# farmstead with its plot and two soldiers cut timber in the nearest wood; the camera sits on the house.
		var H12 = SimWorld.Houses12
		var L12 = SimWorld.Land12
		w.cfg["land"] = true
		L12.setup(w)
		w.factions[pf].credits = int(w.factions[pf].credits) + 5000
		var hcell := Vector2i(-1, -1)
		var hq: Dictionary = w.buildings_of(pf)[0]
		var bd := INF
		for d in w.map.get("decor", []):
			if String(d.id) == "town_house" and Vector2(d.cell).distance_to(hq.pos) < bd:
				bd = Vector2(d.cell).distance_to(hq.pos)
				hcell = Vector2i(d.cell)
		if hcell.x < 0:
			return
		var hcell_view := Vector2(hcell)
		var squad: Array = []
		for i in 4:
			squad.append(w.spawn_unit("rifleman", pf, Vector2(hcell) + Vector2(-1.5 - 0.4 * i, 3.5)))
		match_view.issue({"type": "occupy12", "issuer": pf, "unit_ids": squad, "cell": [hcell.x, hcell.y]})
		for dn in Content.ids("buildings"):
			var bdf: Dictionary = Content.building(String(dn))
			if String(dn).contains("depot") and String(bdf.get("faction", "")) in [String(w.factions[pf].faction_def), "shared"] and int(bdf.get("size", 9)) <= 2:
				# the nearest free ground to the house that takes the depot and leaves room for its plot
				var at := Vector2i(-1, -1)
				var ad := INF
				for y in range(hcell.y - 14, hcell.y + 15):
					for x in range(hcell.x - 14, hcell.x + 15):
						var dd := Vector2(x, y).distance_to(Vector2(hcell))
						if dd < ad and L12.ground_free(w, Vector2i(x, y), 2) and L12.ground_free(w, Vector2i(x + 2, y), 2) 								and not L12._crowded(w, Vector2i(x, y), 2, -1) and not L12._crowded(w, Vector2i(x + 2, y), 2, -1):
							ad = dd
							at = Vector2i(x, y)
				var bid := w.spawn_building(String(dn), pf, at, true) if at.x >= 0 else -1
				if bid >= 0:
					match_view.issue({"type": "farm12", "issuer": pf, "building_id": bid})
					print("TOWN12 depot=%s" % str(at))
					hcell_view = (Vector2(hcell) + Vector2(at)) * 0.5
				break
		var best := Vector2(-1, -1)
		var fd := INF
		for y in int(w.map.h):
			for x in int(w.map.w):
				if w.terrain_at(Vector2i(x, y)) == Terrain.FOREST and Vector2(x, y).distance_to(Vector2(hcell)) < fd:
					fd = Vector2(x, y).distance_to(Vector2(hcell))
					best = Vector2(x, y)
		var wdef := String(SimWorld.Timber12.wood_building_for(w, pf))
		var wid := -1
		var crew: Array = []
		if best.x >= 0 and wdef != "":
			# G12 timber (wood12u): a finished wood building near the woodland and two work crews; assigned below once it counts as a yard
			var wsz := int(Content.building(wdef).get("size", 4))
			var wat := Vector2i(-1, -1)
			var wd := INF
			for y in range(int(best.y) - 12, int(best.y) + 13):
				for x in range(int(best.x) - 12, int(best.x) + 13):
					var dd := Vector2(x, y).distance_to(best)
					if dd < wd and dd >= 3.0 and L12.ground_free(w, Vector2i(x, y), wsz):
						wd = dd
						wat = Vector2i(x, y)
			wid = w.spawn_building(wdef, pf, wat, true) if wat.x >= 0 else -1
			var wk := ""
			for wdn in SimWorld.Timber12.rules().get("workers", []):
				if String(Content.unit(String(wdn)).get("faction", "")) == String(w.factions[pf].faction_def):
					wk = String(wdn)
			if wid >= 0 and wk != "":
				for i in 2:
					crew.append(w.spawn_unit(wk, pf, Vector2(wat) + Vector2(-1.0, 0.5 + 0.9 * i)))
			print("TOWN12 house=%s wood=%s yard=%s" % [str(hcell), str(best), str(wat)])
		match_view.center_camera_on(hcell_view + Vector2(1.0, 1.0))
		await get_tree().create_timer(5.0).timeout
		if wid >= 0 and not crew.is_empty():
			match_view.issue({"type": "assign12", "issuer": pf, "unit_ids": crew, "building_id": wid})
		var l12 = w.sys_state.get("land12", {})
		print("TOWN12 farms=%d plots=%d yards=%d walking=%d held=%d" % [(l12.get("farms", []) as Array).size(), (l12.get("plots", {}) as Dictionary).size(),
			(SimWorld.Timber12.yards_of(w, pf)).size(), (w.sys_state.get("timber12", {}).get("go", []) as Array).size(), (w.sys_state.get("houses12", {}).get("held", []) as Array).size()])
		# placement audit in the running match: every G12 placed object stands on its own ground
		var bad := 0
		for id in w.entities:
			var b: Dictionary = w.entities[id]
			if String(b.kind) != "building" or not String(b.def) in ["s_farm_plot12", "s_cut_site12", "s_town_house12"]:
				continue
			var lo := Vector2(b.cell)
			var hi := lo + Vector2(int(b.size), int(b.size))
			var note := ""
			for dy in int(b.size):
				for dx in int(b.size):
					var tc := Vector2i(b.cell) + Vector2i(dx, dy)
					if String(b.def) != "s_town_house12" and not Terrain.buildable(w.terrain_at(tc)):
						note += " terrain@%s" % str(tc)
			for id2 in w.entities:
				var o2: Dictionary = w.entities[id2]
				if int(id2) == int(id):
					continue
				if String(o2.kind) == "building":
					var c2 := Vector2(o2.cell)
					if lo.x < c2.x + int(o2.size) and hi.x > c2.x and lo.y < c2.y + int(o2.size) and hi.y > c2.y:
						note += " overlaps:%s" % String(o2.def)
				elif o2.has("pos") and not o2.has("garrisoned_in"):
					var p2: Vector2 = o2.pos
					if p2.x > lo.x and p2.x < hi.x and p2.y > lo.y and p2.y < hi.y:
						note += " on_it:%s" % String(o2.get("def", o2.kind))
			if note != "":
				bad += 1
			print("TOWN12 placed %s cell=%s size=%d%s" % [String(b.def), str(b.cell), int(b.size), note if note != "" else " clear"])
		print("TOWN12 placement_problems=%d" % bad)
		return
	elif what == "pads12":
		# G12 slice 11 playtest evidence: the six resized Counter-Ghost buildings stand in a row on free ground with
		# the unit each one keeps beside it (aircraft over their pad), then the same placement audit as town12.
		var LP = SimWorld.Land12
		var hq12: Dictionary = w.buildings_of(pf)[0]
		var pairs := [["a_cg_cage_dock", "a_cg_suit_cage_truck"], ["a_cg_seismic_bay", "a_cg_seismic_crawler"],
			["a_cg_watch_helipad", "a_cg_watch_rotor"], ["a_cg_insert_vtol_pad", "a_cg_qrf_vtol"],
			["a_cg_medevac_helipad", "a_cg_medevac_hook"], ["a_cg_shade_dart_pad", "a_cg_shade_dart"]]
		var row := Vector2i(-1, -1)      # a free 23 x 6 strip: the six footprints (3,3,3,4,3,3) with one clear cell between
		var rd := INF
		for y in range(2, int(w.map.h) - 8):
			for x in range(2, int(w.map.w) - 26):
				var dd := Vector2(x + 12, y + 2).distance_to(hq12.pos)
				if dd >= rd or dd < 8.0:
					continue
				var ok := true
				for k in 5:
					if not LP.ground_free(w, Vector2i(x + k * 5 - 1, y - 1), 6):
						ok = false
						break
				if ok:
					rd = dd
					row = Vector2i(x, y)
		if row.x < 0:
			print("PADS12 no free strip")
			return
		var placed: Array = []
		var cx := row.x
		for pr in pairs:
			var sz := int(Content.building(String(pr[0])).size)
			var bid12 := w.spawn_building(String(pr[0]), pf, Vector2i(cx, row.y), true)
			var air := bool(Content.unit(String(pr[1])).get("is_air", false))
			var up := Vector2(cx, row.y) + (Vector2(sz, sz) * 0.5 if air else Vector2(sz * 0.5, sz + 1.2))
			var uid12 := w.spawn_unit(String(pr[1]), pf, up)
			placed.append(bid12)
			print("PADS12 %s cell=%s size=%d id=%d unit=%s id=%d at=%s" % [pr[0], str(Vector2i(cx, row.y)), sz, bid12, pr[1], uid12, str(up)])
			cx += sz + 1
		match_view.center_camera_on(Vector2(row.x + 11.5, row.y + 2.0))
		await get_tree().create_timer(4.0).timeout
		var bad12 := 0
		for bid12 in placed:
			var b12 = w.entities.get(int(bid12))
			if b12 == null:
				bad12 += 1
				print("PADS12 building %d was not placed" % int(bid12))
				continue
			var lo12 := Vector2(b12.cell)
			var hi12 := lo12 + Vector2(int(b12.size), int(b12.size))
			var note12 := ""
			for dy in int(b12.size):
				for dx in int(b12.size):
					var tc12 := Vector2i(b12.cell) + Vector2i(dx, dy)
					if not Terrain.buildable(w.terrain_at(tc12)):
						note12 += " terrain@%s" % str(tc12)
					if SimWorld.Movement.is_passable(w, tc12, "vehicle"):
						note12 += " passable@%s" % str(tc12)
			for id2 in w.entities:
				var o12: Dictionary = w.entities[id2]
				if int(id2) == int(bid12):
					continue
				if String(o12.kind) == "building":
					var c12 := Vector2(o12.cell)
					if lo12.x < c12.x + int(o12.size) and hi12.x > c12.x and lo12.y < c12.y + int(o12.size) and hi12.y > c12.y:
						note12 += " overlaps:%s" % String(o12.def)
				elif o12.has("pos") and not bool(Content.unit(String(o12.get("def", ""))).get("is_air", false)):
					var p12: Vector2 = o12.pos
					if p12.x > lo12.x and p12.x < hi12.x and p12.y > lo12.y and p12.y < hi12.y:
						note12 += " on_it:%s" % String(o12.get("def", o12.kind))
			if note12 != "":
				bad12 += 1
			print("PADS12 placed %s cell=%s size=%d%s" % [String(b12.def), str(b12.cell), int(b12.size), note12 if note12 != "" else " clear"])
		print("PADS12 placement_problems=%d" % bad12)
		return
	elif what == "anim12":
		# G12 slice 12 playtest evidence (ANIM12): G12 vehicles near the HQ in three groups, standing (idle12, damaged on
		# one), driving a patrol loop (move12, turn_l12 / turn_r12) and firing at a target (fire12, reload12). Units with
		# an ANIM12 set come first; the others fill the groups so the scene also runs while the art is half done.
		var hq12a: Dictionary = w.buildings_of(pf)[0]
		var man12: Dictionary = ArtCatalog.manifest().get("vehicles", {})
		var with12: Array = []
		var without12: Array = []
		for d12 in man12:
			var sp12: Dictionary = man12[d12]
			if not String(sp12.get("file", "")).contains("g12_") or Content.unit(String(d12)).is_empty():
				continue
			var an12 = sp12.get("anim61")
			if an12 is Dictionary and (an12 as Dictionary).has("idle12"):
				with12.append(String(d12))
			else:
				without12.append(String(d12))
		with12.sort()
		without12.sort()
		var pool12: Array = with12 + without12
		if _args.has("anim12-defs"):   # --anim12-defs=a,b,c: look at these units instead of the first twelve
			var pick12: Array = []
			for p12 in String(_args["anim12-defs"]).split(",", false):
				if (man12.has(p12) or (ArtCatalog.manifest().get("infantry", {}) as Dictionary).has(p12)) \
						and not Content.unit(String(p12)).is_empty():
					pick12.append(String(p12))
			if not pick12.is_empty():
				pool12 = pick12
		if pool12.is_empty():
			print("ANIM12 scene units=0 (no G12 vehicle art)")
			return
		var foe12 := -1
		for e12 in w.entities.values():
			if String(e12.get("kind", "")) == "building" and int(e12.get("owner", pf)) != pf and int(e12.get("owner", -1)) >= 0:
				foe12 = int(e12.owner)
				break
		if foe12 < 0:
			foe12 = 1 if pf == 0 else 0
		var base12: Vector2 = Vector2(hq12a.pos) + Vector2(7.0, 0.0)
		var n12 := 0
		var n12a := 0
		var k12 := 0
		var stand12: Array = []
		var drive12: Array = []
		var fire12: Array = []
		for g12 in 3:
			for j12 in 4:
				var d12: String = pool12[k12 % pool12.size()]
				k12 += 1
				var gap12 := maxf(1.0, float(_args.get("anim12-gap", 3.0)))   # --anim12-gap=<tiles> for large units
				var at12: Vector2 = base12 + Vector2(float(j12) * gap12, float(g12) * (gap12 + 1.0))
				var uid12a := int(w.spawn_unit(d12, pf, at12))
				if uid12a < 0 or not w.entities.has(uid12a):
					continue
				n12 += 1
				n12a += int(with12.has(d12))
				[stand12, drive12, fire12][g12].append(uid12a)
				print("ANIM12 unit group=%s def=%s id=%d anim12=%s at=%s" % [["stand", "drive", "fire"][g12], d12, uid12a,
					str(with12.has(d12)), str(at12)])
		if not stand12.is_empty():   # one standing unit wounded: its damaged frame shows part of the time
			var ws12: Dictionary = w.entities[int(stand12[0])]
			ws12.hp = maxf(1.0, float(ws12.get("max_hp", ws12.get("hp", 100.0))) * 0.35)
		if not drive12.is_empty():
			var o12 := base12 + Vector2(0.0, 4.0)
			w.submit({"type": "patrol", "issuer": pf, "unit_ids": drive12, "points": [o12 + Vector2(-2, -1), o12 + Vector2(12, -1),
				o12 + Vector2(12, 3), o12 + Vector2(-2, 3)]})
		if not fire12.is_empty():
			var tgt12 := int(w.spawn_unit(String(pool12[0]), foe12, base12 + Vector2(5.0, 14.0)))
			if w.entities.has(tgt12):
				var te12: Dictionary = w.entities[tgt12]
				te12.max_hp = 1.0e6   # a target that lasts the whole look
				te12.hp = 1.0e6
				w.submit({"type": "attack", "issuer": pf, "unit_ids": fire12, "target_id": tgt12})
				print("ANIM12 target def=%s id=%d owner=%d" % [String(pool12[0]), tgt12, foe12])
		print("ANIM12 scene units=%d with_anim12=%d defs_with_anim12=%d" % [n12, n12a, with12.size()])
		match_view.center_camera_on(base12 + Vector2(5.0, 5.0))
		return
	elif what == "hill12":
		# G12 playtest evidence (use with a proc_* map): the hill nearest the player's HQ, with a squad on top and a
		# squad at its foot, so the raised ground and its slopes can be seen in the running game.
		var hq13: Dictionary = w.buildings_of(pf)[0]
		var hg13: PackedByteArray = w.map.get("height", PackedByteArray())
		var top13 := Vector2i(-1, -1)
		var td13 := INF
		for i in hg13.size():
			if int(hg13[i]) == 2:
				var c13 := Vector2i(i % int(w.map.w), i / int(w.map.w))
				var ring := 0
				for d13 in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
					var q13: Vector2i = c13 + d13
					if w.in_bounds(q13) and int(hg13[q13.y * int(w.map.w) + q13.x]) == 2:
						ring += 1
				if ring == 4 and Vector2(c13).distance_to(hq13.pos) < td13:
					td13 = Vector2(c13).distance_to(hq13.pos)
					top13 = c13
		if top13.x < 0:
			print("HILL12 no hill on this map")
			return
		var foot13 := top13
		for step in 12:
			foot13 += Vector2i(1, 0)
			if not w.in_bounds(foot13) or int(hg13[foot13.y * int(w.map.w) + foot13.x]) == 1:
				break
		foot13 += Vector2i(2, 0)
		for i in 3:
			w.spawn_unit("rifleman", pf, Vector2(top13) + Vector2(0.5 + 0.5 * i, 0.5))
			w.spawn_unit("rifleman", pf, Vector2(foot13) + Vector2(0.5 + 0.5 * i, 0.5))
		print("HILL12 top=%s level=%d foot=%s level=%d" % [str(top13), int(hg13[top13.y * int(w.map.w) + top13.x]), str(foot13),
			int(hg13[foot13.y * int(w.map.w) + foot13.x]) if w.in_bounds(foot13) else -1])
		match_view.center_camera_on(Vector2(top13) + Vector2(1.5, 0.5))
		return
	elif what == "bunker_lock":
		# G11.1 playtest evidence: B2 (Barracks, squad inside) under raid with the blast doors sealed
		for e in w.buildings_of(pf, Understrike11.ENTRANCE):
			var fl: Array = e.understrike_floors
			fl[1].raid = {"owner": 1, "strength": 4, "pressure": 8, "approach": e.cell, "opens_at": w.tick + 100000}
			match_view.issue({"type": "understrike_lockdown", "issuer": pf, "building_id": int(e.id), "floor_id": int(fl[1].id)})
			var sw2 = match_view.get("under_switch")
			if sw2 != null:
				sw2.enter(int(e.id), 1)
			return
	elif what == "bunker_demo":
		# G11.1 playtest evidence: a raid holds B1's lift landing; B1 has a finished rear stairway; the B2 squad is
		# ordered to B1 (it routes up the rear stairs) and the bunker screen opens on B1 with the squad selected.
		for e in w.buildings_of(pf, Understrike11.ENTRANCE):
			var floors: Array = e.understrike_floors
			floors[0].rear_stair = {"remaining_ticks": 0}
			floors[0].raid = {"owner": 1, "strength": 3, "pressure": 6, "approach": e.cell}
			var squad: Array = []
			for u in Understrike11.infantry_on_floor(e, int(floors[1].id)):
				squad.append(int(u.id))
			match_view.issue({"type": "understrike_order", "issuer": pf, "building_id": int(e.id), "bunker_unit_ids": squad,
				"order": "attack_move", "floor_id": int(floors[0].id), "target_x": 9.0, "target_y": 5.0})
			var sw = match_view.get("under_switch")
			if sw != null:
				sw.enter(int(e.id), 0)
				sw.floor_view.selection = squad
				sw.floor_view.selection_changed.emit(squad)
			return
	elif what == "bunker_ui_test":
		await _bunker_ui_test(w, pf)
		return
	elif what == "borer_ui_test":
		await _borer_ui_test(w, pf)
		return
	elif what in ["bunker_wing", "bunker_block", "bunker_plan", "bunker_rear", "bunker_rear2"]:
		# G11.1 playtest evidence: bunker_wing = B1 with a finished Workshop Wing, a Barracks Wing off a corridor, a
		# corridor being dug and a stairway stopped at a fault; bunker_block = collapsed main stairs with a bypass under
		# way; bunker_plan = the dig page with the Workshop Wing tool armed over the north zone; bunker_rear = B2 with
	# the rear stairway from B1 coming up; bunker_rear2 = the same with B2's own rear stairway down to B3
		var W11 = SimWorld.UnderstrikeWorks11
		for e in w.buildings_of(pf, Understrike11.ENTRANCE):
			var fl2: Array = e.understrike_floors
			var b1: Dictionary = fl2[0]
			var sw3 = match_view.get("under_switch")
			if what == "bunker_wing":
				for spec in [{"kind": "wing", "template": "workshop", "x": 6, "y": -4},
						{"kind": "corridor", "cells": [Vector2i(-1, 6), Vector2i(-2, 6), Vector2i(-2, 5), Vector2i(-2, 4)], "from_hall": true},
						{"kind": "wing", "template": "barracks", "x": -6, "y": 7},
						{"kind": "corridor", "cells": [Vector2i(-2, 7)]},
						{"kind": "corridor", "cells": [Vector2i(1, -1), Vector2i(1, -2), Vector2i(2, -2), Vector2i(3, -2), Vector2i(3, -3)], "from_hall": true},
						{"kind": "stair", "x": -5, "y": 12 - 1}]:
					var p: Dictionary = W11.plan(w, e, b1, spec)
					if String(p.error) == "":
						W11._start(w, e, b1, p)
					else:
						push_warning("bunker_wing: %s -> %s" % [str(spec), String(p.error)])
				var works: Array = b1.get("works", [])
				for i in works.size():
					var work: Dictionary = works[i]
					work.shored = (work.cells as Array).duplicate()
					if i < 4:
						work.done = (work.cells as Array).size()
						work.state = "done"
					elif i == 4:
						work.done = 3
					else:
						work.done = 4
						work.state = "fault"
						work.fault = work.cells[4]
						b1.faults = [work.cells[4]]
			elif what == "bunker_block":
				b1.blockage = {"since": w.tick}
				match_view.issue({"type": "understrike_blockage", "issuer": pf, "building_id": int(e.id), "floor_id": int(b1.id), "choice": "bypass"})
			if what.begins_with("bunker_rear"):
				fl2[0].rear_stair = {"remaining_ticks": 0}
				if what == "bunker_rear2":
					fl2[1].rear_stair = {"remaining_ticks": 0}
			if sw3 != null:
				sw3.enter(int(e.id), 1 if what.begins_with("bunker_rear") else 0)
				if what == "bunker_plan":
					hud.bunker.set_page(hud, "dig")
					hud.bunker.begin_plan(hud, "wing", "workshop")
					get_viewport().warp_mouse(sw3.floor_view.to_screen(Vector2(8.5, -2.0)))
			return
	elif what.begins_with("bunker"):
		# G11.1: bunker = select the player's bunker entrance (its card); bunker_view[N] = open the bunker screen on BN
		var skip := 1 if what.begins_with("bunker2_view") else 0   # G13: bunker2_view[N] opens the second bunker (practice13)
		for e in w.buildings_of(pf, Understrike11.ENTRANCE):
			if skip > 0:
				skip -= 1
				continue
			if what == "bunker":
				ids.append(int(e.id))
			else:
				var sw = match_view.get("under_switch")
				if sw != null:
					var n := what.trim_prefix("bunker2_view" if what.begins_with("bunker2_view") else "bunker_view")
					sw.enter(int(e.id), maxi(0, int(n) - 1) if n.is_valid_int() else 0)
				return
			break
	elif (what == "barracks" or what == "hq") and not w.buildings_of(pf, hq_def).is_empty():
		var hq: Dictionary = w.buildings_of(pf, hq_def)[0]
		if what == "barracks":
			var origin: Vector2i = hq.cell + Vector2i(6, -1)
			var bdef := G3.role_def(w, pf, "barracks")
			var bid := w.spawn_building(bdef, pf, origin, true)
			ids.append(bid)
			for item in Content.building(bdef).get("produces", []):
				match_view.issue({"type": "queue_unit", "building_id": bid, "item": String(item)})
		else:
			ids.append(int(hq.id))
	_select(ids)


# ------------------------------------------------------------------ G11.1 scripted bunker-screen click test
## --debug-select=bunker_ui_test: drive the bunker screen through the real input path (synthetic mouse and key
## events into the viewport) and print one "UI-TEST PASS/FAIL" line per step. Run windowed, with --understrike-practice.
func _ui_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ui_move(pos: Vector2) -> void:
	get_viewport().warp_mouse(pos)
	var mm := InputEventMouseMotion.new()
	mm.position = pos
	mm.global_position = pos
	Input.parse_input_event(mm)
	await _ui_frames(2)


func _ui_button(pos: Vector2, button: MouseButton, pressed: bool) -> void:
	var mb := InputEventMouseButton.new()
	mb.position = pos
	mb.global_position = pos
	mb.button_index = button
	mb.pressed = pressed
	mb.button_mask = (MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if pressed else 0
	Input.parse_input_event(mb)
	await _ui_frames(2)


func _ui_click(pos: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await _ui_move(pos)
	await _ui_button(pos, button, true)
	await _ui_button(pos, button, false)


func _ui_drag(from: Vector2, to: Vector2) -> void:
	await _ui_move(from)
	await _ui_button(from, MOUSE_BUTTON_LEFT, true)
	for i in 5:
		await _ui_move(from.lerp(to, float(i + 1) / 5.0))
	await _ui_button(to, MOUSE_BUTTON_LEFT, false)


func _ui_key(code: Key) -> void:
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = down
		Input.parse_input_event(k)
		await _ui_frames(2)


func _ui_check(ok: bool, what: String) -> void:
	print("UI-TEST %s: %s" % ["PASS" if ok else "FAIL", what])


func _bunker_ui_test(w: SimWorld, pf: int) -> void:
	var bunkers := w.buildings_of(pf, Understrike11.ENTRANCE)
	var sw = match_view.get("under_switch")
	if bunkers.is_empty() or sw == null:
		_ui_check(false, "a practice bunker and the bunker screen exist")
		return
	var e: Dictionary = bunkers[0]
	var floors: Array = e.understrike_floors
	var b2: Dictionary = floors[1]
	sw.enter(int(e.id), 1)
	await _ui_frames(20)
	var fv = sw.floor_view
	_ui_check(fv.visible and int(fv.floor_index) == 1, "the bunker screen opens on B2")
	# select the rifle squad with a drag box
	var squad: Array = Understrike11.infantry_on_floor(e, int(b2.id))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for u in squad:
		var p: Vector2 = fv.to_screen(u.ufp)
		lo = lo.min(p)
		hi = hi.max(p)
	await _ui_drag(lo - Vector2(30, 50), hi + Vector2(30, 14))
	_ui_check((fv.selection as Array).size() == squad.size(), "a drag box selects the squad (%d of %d)" % [(fv.selection as Array).size(), squad.size()])
	# right-click orders a move on the floor map
	await _ui_click(fv.to_screen(Vector2(5.5, 6.5)), MOUSE_BUTTON_RIGHT)
	await _ui_frames(8)
	_ui_check(squad.all(func(u): return u.has("uorder") or (u.ufp as Vector2).distance_to(Vector2(5.5, 6.5)) < 3.0), "a right-click on the floor orders the squad to move")
	# Esc clears the selection; G opens the dig page; Q arms the corridor tool
	await _ui_key(KEY_ESCAPE)
	_ui_check((fv.selection as Array).is_empty() and fv.visible, "Esc clears the selection and stays in the bunker")
	await _ui_key(KEY_G)
	await _ui_frames(6)
	_ui_check(String(hud.bunker.page) == "dig", "G opens the dig page of the command card")
	await _ui_key(KEY_Q)
	await _ui_frames(4)
	_ui_check(String(fv.plan_mode.get("kind", "")) == "corridor", "Q arms the corridor tool")
	# drag a corridor from the north wall into the rock
	await _ui_drag(fv.to_screen(Vector2(6.5, 0.5)), fv.to_screen(Vector2(6.5, -2.5)))
	await _ui_frames(8)
	var works: Array = b2.get("works", [])
	_ui_check(works.size() == 1 and (works[0].cells as Array).size() == 3 and (works[0].doors as Array) == [Vector2i(6, -1)],
		"dragging from the wall into the rock plans a three-tile corridor with a door (%d works)" % works.size())
	_ui_check(String(fv.plan_mode.get("kind", "")) == "corridor", "the corridor tool stays armed for the next stretch")
	# W arms the Workshop Wing; pointing inside the hall near the north wall snaps it against the wall; a click places it
	await _ui_key(KEY_W)
	await _ui_frames(4)
	_ui_check(String(fv.plan_mode.get("template", "")) == "workshop", "W arms the Workshop Wing")
	await _ui_move(fv.to_screen(Vector2(11.5, 0.5)))
	await _ui_frames(4)
	_ui_check(String(fv._plan.get("error", "x")) == "", "the ghost near the north wall is a valid plan (%s)" % String(fv._plan.get("error", "none")))
	await _ui_click(fv.to_screen(Vector2(11.5, 0.5)))
	await _ui_frames(8)
	works = b2.get("works", [])
	_ui_check(works.size() == 2 and String(works[1].get("template", "")) == "workshop", "a click places the wing (%d works)" % works.size())
	_ui_check(fv.plan_mode.is_empty(), "placing a wing puts the tool away")
	# a tool can be put away with the right mouse button; the Back button returns to the floor page
	await _ui_key(KEY_E)
	await _ui_frames(4)
	await _ui_click(fv.to_screen(Vector2(9.5, 4.5)), MOUSE_BUTTON_RIGHT)
	_ui_check(fv.plan_mode.is_empty(), "right-click puts an armed tool away")
	await _ui_frames(6)   # the card was rebuilt: let its grid lay the new buttons out
	var back: Button = null
	for rec in hud._card_buttons:
		if (rec.btn as Button).text.begins_with("Back"):
			back = rec.btn
	var found := back != null   # the click rebuilds the card and frees this button
	if found:
		await _ui_click(back.get_global_rect().get_center() * hud.layer.scale.x)
		await _ui_frames(6)
	_ui_check(found and String(hud.bunker.page) == "floor", "clicking Back on the card returns to the floor controls")
	# floor stack: click B1's row; PageDown goes back down
	var stack = hud.bunker.stack
	var row := Vector2.ZERO
	for hit in stack._hits:
		if int(hit.index) == 0:
			row = stack.get_global_rect().position + (hit.rect as Rect2).get_center()
	await _ui_click(row * hud.layer.scale.x)
	await _ui_frames(6)
	_ui_check(int(fv.floor_index) == 0, "clicking B1 in the floor stack switches floor")
	await _ui_key(KEY_PAGEDOWN)
	await _ui_frames(4)
	_ui_check(int(fv.floor_index) == 1, "PageDown goes down a floor")
	await _ui_key(KEY_V)
	await _ui_frames(6)
	_ui_check(not fv.visible, "V returns to the surface")
	print("UI-TEST DONE")


## G12 BOR-06 (--debug-select=borer_ui_test, with --tunnel-fleet, windowed): the Borers page opens from the card and
## lists every borer; a corridor dug with a works borer on the floor shows that borer at the rock face; an exit bored
## where the player picks shows the borer in the tunnel mouth on the floor map and breaking through on the surface.
## --borer-shots=ABS_DIR saves a picture of each stage.
func _borer_ui_test(w: SimWorld, pf: int) -> void:
	var bunkers := w.buildings_of(pf, Understrike11.ENTRANCE)
	var sw = match_view.get("under_switch")
	if bunkers.is_empty() or sw == null:
		_ui_check(false, "a practice bunker and the bunker screen exist")
		return
	var shots := String(_args.get("borer-shots", ""))
	var e: Dictionary = bunkers[0]
	var floors: Array = e.understrike_floors
	var b3: Dictionary = floors[2]
	sw.enter(int(e.id), 0)
	await _ui_frames(20)
	var fv = sw.floor_view
	await _ui_key(KEY_N)
	await _ui_frames(6)
	var listed := 0
	for rec in hud._card_buttons:
		if String(rec.get("kind", "")) == "understrike_action" and Understrike11.is_borer_recipe(String(rec.get("cmd", {}).get("item", ""))):
			listed += 1
	_ui_check(String(hud.bunker.page) == "borers", "N opens the Borers page of the command card")
	_ui_check(listed == 12, "the Borers page lists all twelve borers (%d)" % listed)
	await _borer_shot(shots, "1_borers_page")
	await _ui_key(KEY_N)
	sw.enter(int(e.id), 2)
	await _ui_frames(10)
	_ui_check((b3.get("vehicles", []) as Array).size() == 2, "two borers are parked on B3")
	# which borer bores: none selected leaves the choice to the sim; a selected parked borer is named in the order
	var bore_cmd := {"type": "understrike_bore_exit", "building_id": int(e.id), "issuer": pf}
	var unpicked: Dictionary = hud._understrike_command(bore_cmd, e)
	var picked_ok := not unpicked.has("vehicle_id")
	for unit in b3.get("vehicles", []):
		if Content.unit(String(unit.def)).has("understrike_bore_ticks"):
			fv.selection = [int(unit.id)]
			await _ui_frames(4)
			picked_ok = picked_ok and int(hud._understrike_command(bore_cmd, e).get("vehicle_id", -1)) == int(unit.id)
	fv.selection = []
	await _ui_frames(2)
	_ui_check(picked_ok, "a borer selected on the floor map is the one ordered to bore the exit")
	match_view.issue({"type": "understrike_plan", "issuer": pf, "building_id": int(e.id), "floor_id": int(b3.id), "kind": "corridor",
		"from_hall": true, "cells": [Vector2i(6, -1), Vector2i(6, -2), Vector2i(6, -3), Vector2i(6, -4), Vector2i(6, -5), Vector2i(6, -6)]})
	var site: Vector2i = e.cell + Vector2i(-5, 5)
	for off in [Vector2i(-5, 5), Vector2i(-6, 0), Vector2i(0, 8), Vector2i(-5, -5), Vector2i(4, 9)]:
		site = e.cell + off
		if w.preview_command({"type": "understrike_bore_exit", "issuer": pf, "building_id": int(e.id), "floor_id": int(b3.id), "cell": site}) == "":
			break
	match_view.issue({"type": "understrike_bore_exit", "issuer": pf, "building_id": int(e.id), "floor_id": int(b3.id), "cell": site})
	var level_seen := {}
	var up_seen := false
	var shot_floor := false
	for i in 900:
		await _ui_frames(2)
		var posts: Dictionary = fv.borer_posts(b3)
		for id in posts:
			if String(posts[id].boring) == "level":
				level_seen[posts[id].cell] = true
			else:
				up_seen = true
		if not shot_floor and level_seen.size() >= 2 and up_seen and (not b3.has("boring") or float(b3.boring.ticks) < 0.8 * float(b3.boring.get("total", 1))):
			shot_floor = true
			await _borer_shot(shots, "2_floor_map_cutting")
		if shot_floor and (not b3.has("boring") or float(b3.boring.ticks) / maxf(1.0, float(b3.boring.get("total", 1))) < 0.12):
			break
	_ui_check(level_seen.size() >= 2, "the works borer stands at the rock face and steps forward as cells are cut (%d places)" % level_seen.size())
	_ui_check(up_seen, "the exit borer is shown in the tunnel mouth, boring upward")
	sw.leave()
	match_view.center_camera_on(Vector2(site) + Vector2(0.5, 0.5))
	await _ui_frames(12)
	var exits: Array = match_view.snap.get("understrike_exits", [])
	var rising := exits.any(func(x): return bool(x.get("boring", false)) and x.has("def") and float(x.get("done", 0.0)) > 0.66)
	_ui_check(rising, "on the surface the snapshot shows the machine close to breaking through")
	await _borer_shot(shots, "3_surface_breakthrough")
	for i in 600:
		await _ui_frames(2)
		if b3.has("surface_exit"):
			break
	_ui_check(b3.has("surface_exit") and b3.surface_exit == site, "the exit opens where it was picked")
	await _ui_frames(10)
	await _borer_shot(shots, "4_exit_open")
	var corps_b := 0
	var corps_u := 0
	for b in w.buildings_of(pf):
		corps_b += 1 if String(b.def).begins_with("a_cg_") else 0
	for u in w.units_of(pf):
		corps_u += 1 if String(u.def).begins_with("a_cg_") else 0
	_ui_check(corps_b == 18 and corps_u == 26, "every Counter-Ghost building and unit stands by the base (%d buildings, %d units)" % [corps_b, corps_u])
	match_view.center_camera_on(Vector2(e.cell) + Vector2(11, 2))
	await _ui_frames(20)
	await _borer_shot(shots, "5_counter_ghost_corps")
	# a Titan sinking the next floor: seen at the cut beside the lift on the deepest floor
	for unit in (b3.get("vehicles", []) as Array).duplicate():
		if int(Content.unit(String(unit.def)).get("understrike_support", {}).get("dig_work", 0)) > 0:
			b3.vehicles.erase(unit)   # its corridor is finished: free the bay for the Titan
	var titan: Dictionary = Understrike11.park_practice_vehicle(w, e, b3, "a_mb_titan")
	if not b3.has("next_stratum"):
		b3.next_stratum = Understrike11.rock_at(w, e.cell, floors.size() + 1)
	match_view.issue({"type": "understrike_expand_floor", "issuer": pf, "building_id": int(e.id)})
	sw.enter(int(e.id), 2)
	var at_cut := false
	var sink_done := 0.0
	for i in 400:
		await _ui_frames(2)
		var sink: Dictionary = fv.deepening(b3)
		if sink.is_empty():
			continue
		sink_done = float(sink.done)
		var post: Dictionary = fv.borer_posts(b3).get(int(titan.get("id", -1)), {})
		at_cut = at_cut or (not post.is_empty() and String(post.boring) == "level")
		if sink_done >= 0.5:
			break
	_ui_check(not titan.is_empty() and at_cut and sink_done >= 0.5, "a Titan digging the next floor is shown working at the cut beside the lift (%d%% dug)" % int(sink_done * 100.0))
	await _borer_shot(shots, "7_titan_deepening")
	sw.leave()
	await _ui_frames(6)
	var catalog := 0
	var catalog_at := Vector2.ZERO
	for u in w.units_of(pf):
		if bool(Content.unit(String(u.def)).get("g12", false)):
			catalog += 1
			catalog_at += Vector2(u.pos)
	_ui_check(catalog == 26, "all 26 catalog units stand by the base (%d)" % catalog)
	if catalog > 0:
		match_view.center_camera_on(catalog_at / float(catalog))
		await _ui_frames(20)
		await _borer_shot(shots, "6_catalog_units")
	print("UI-TEST DONE")
	if shots != "":
		get_tree().quit()


func _borer_shot(dir: String, name: String) -> void:
	if dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join("g12_borer_%s.png" % name))


func _select(ids: Array) -> void:
	if match_view.has_method("select_ids"):
		match_view.select_ids(ids)
	else:
		var typed: Array[int] = []
		for i in ids:
			typed.append(int(i))
		match_view.selection = typed
		if match_view.has_signal("selection_changed"):
			match_view.selection_changed.emit()


## Debug hook (KEEP: used by every visual agent and the orchestrator):
##   godot --path game -- --autoshot=C:/abs/out.png --autoshot-delay=4 [--autostart]
## Saves the viewport after N seconds of real time, then quits.
## G5 (ED5): a cold first launch (shader / font / atlas caches) can take > 10 s before the first frame;
## `booted` fires after the first two drawn frames, so timers below start from a live screen.
func _mark_booted() -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	boot_ready = true
	booted.emit()


func _setup_autoshot() -> void:
	var shot := String(_args.get("autoshot", ""))
	var delay := float(_args.get("autoshot-delay", 4.0))
	if shot == "":
		return
	if not boot_ready:
		await booted
	await get_tree().create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	var seq := int(_args.get("autoshot-seq", 0))   # G12 slice 12: --autoshot-seq=N saves N frames first, <name>_00.png ...,
	if seq > 0:                                     # --autoshot-step seconds apart (motion evidence: gait, spin, recoil)
		var step := float(_args.get("autoshot-step", 0.1))
		for i in seq:
			get_viewport().get_texture().get_image().save_png("%s_%02d.png" % [shot.get_basename(), i])
			await get_tree().create_timer(step).timeout
			await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(shot)
	print("AUTOSHOT saved ", shot)
	get_tree().quit()
